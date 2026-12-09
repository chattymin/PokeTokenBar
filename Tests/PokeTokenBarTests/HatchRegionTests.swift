import XCTest
@testable import PokeTokenBar

private func evoLine(_ base: Int, _ children: [EvoNode] = []) -> EvoLine {
    EvoLine(baseID: base, tree: EvoNode(speciesID: base, children: children), rarity: .common,
            names: [base: ["en": "Mon"]])
}

/// Index-path provider: every listed id is a hatchable base with one form unless `lines` says otherwise.
private struct RegionIndexProvider: PokeProviding {
    let bases: [Int]
    var lines: [Int: EvoLine] = [:]
    func line(baseSpeciesID: Int) async throws -> EvoLine { lines[baseSpeciesID] ?? evoLine(baseSpeciesID) }
    func baseSpeciesIndex() async throws -> [BaseSpecies] { bases.map { BaseSpecies(id: $0, captureRate: 255) } }
}

private enum Offline: Error { case index }

/// REST-fallback provider: the GraphQL index is down and every id is a base.
private struct RegionRESTProvider: PokeProviding {
    func line(baseSpeciesID: Int) async throws -> EvoLine { evoLine(baseSpeciesID) }
    func baseSpeciesIndex() async throws -> [BaseSpecies] { throw Offline.index }
    func baseSpecies(id: Int) async throws -> BaseSpecies? { BaseSpecies(id: id, captureRate: 255) }
}

@MainActor
final class HatchRegionTests: XCTestCase {
    nonisolated(unsafe) private var defaults: UserDefaults!
    nonisolated(unsafe) private var suiteName = ""

    override func setUp() {
        suiteName = "ptb-hatch-regions-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func store(_ provider: any PokeProviding, seed: UInt64 = 7, url: URL? = nil) -> CompanionStore {
        CompanionStore(provider: provider, clock: { Date(timeIntervalSince1970: 1_700_000_000) },
                       fileURL: url ?? FileManager.default.temporaryDirectory
                           .appendingPathComponent("ptb-regions-\(UUID().uuidString).json"),
                       rng: SeededRNG(seed: seed), defaults: defaults)
    }

    private func select(_ regions: Set<PokedexRegion>) {
        defaults.set(regions.map(\.rawValue), forKey: CompanionStore.hatchRegionsKey)
    }

    private func hatch(_ s: CompanionStore) async {
        for today in [0, PokemonBalance.eggHatchThreshold] {
            s.update(todayTokensByProvider: ["test": today], todayDate: "d1", monthTotal: 0,
                     burnTier: .idle, limitWarning: false, hasUsageData: true)
        }
        await s.hatchIfNeeded()
    }

    // MARK: setting

    func testDefaultsToGenOneThroughFiveAndPersistsChanges() {
        let s = store(RegionIndexProvider(bases: [1]))
        XCTAssertEqual(s.hatchRegions, PokedexRegion.defaultHatchRegions)

        s.setHatchRegion(.paldea, enabled: true)
        s.setHatchRegion(.kanto, enabled: false)
        XCTAssertEqual(store(RegionIndexProvider(bases: [1])).hatchRegions,
                       [.johto, .hoenn, .sinnoh, .unova, .paldea])
    }

    func testUnreadableStoredSelectionFallsBackToDefault() {
        defaults.set(["bogus"], forKey: CompanionStore.hatchRegionsKey)
        XCTAssertEqual(store(RegionIndexProvider(bases: [1])).hatchRegions, PokedexRegion.defaultHatchRegions)
    }

    func testLastRegionCannotBeTurnedOff() {
        select([.kanto])
        let s = store(RegionIndexProvider(bases: [1]))
        s.setHatchRegion(.kanto, enabled: false)
        XCTAssertEqual(s.hatchRegions, [.kanto])
    }

    // MARK: hatch pool

    func testIndexPathHatchesOnlySelectedGenerations() async {
        for seed in UInt64(0)..<8 {
            let byDefault = store(RegionIndexProvider(bases: [1, 700]), seed: seed)
            await hatch(byDefault)
            XCTAssertEqual(byDefault.state.active?.baseID, 1, "seed \(seed): Gen 6 must not hatch by default")
        }
        select([.kalos])
        let kalosOnly = store(RegionIndexProvider(bases: [1, 700]))
        await hatch(kalosOnly)
        XCTAssertEqual(kalosOnly.state.active?.baseID, 700)
    }

    func testRESTFallbackHatchesOnlySelectedGenerations() async throws {
        for seed in UInt64(0)..<8 {
            let byDefault = store(RegionRESTProvider(), seed: seed)
            await hatch(byDefault)
            XCTAssertTrue((1...649).contains(try XCTUnwrap(byDefault.state.active?.baseID)), "seed \(seed)")
        }
        select([.paldea])
        for seed in UInt64(0)..<8 {
            let paldea = store(RegionRESTProvider(), seed: seed)
            await hatch(paldea)
            XCTAssertTrue((906...1025).contains(try XCTUnwrap(paldea.state.active?.baseID)), "seed \(seed)")
        }
    }

    /// The REST fallback indexes the selected ranges back to back; the last slot must be #1025.
    func testRESTFallbackReachesTheLastPaldeaSpecies() async throws {
        select([.paldea])
        let seed = try XCTUnwrap((UInt64(0)..<10_000).first { candidate in
            var rng = SeededRNG(seed: candidate)
            return rng.next() % 120 == 119
        })
        let s = store(RegionRESTProvider(), seed: seed)
        await hatch(s)
        XCTAssertEqual(s.state.active?.baseID, 1025)
    }

    // MARK: evolutions

    /// Eevee (#133) → Vaporeon (#134) / Sylveon (#700): Sylveon needs Kalos selected.
    func testLaterGenerationEvolutionsNeedTheirGenerationSelected() async throws {
        let eevee = evoLine(133, [EvoNode(speciesID: 134, children: []), EvoNode(speciesID: 700, children: [])])
        let byDefault = store(RegionIndexProvider(bases: [133], lines: [133: eevee]))
        await hatch(byDefault)
        XCTAssertNil(try XCTUnwrap(byDefault.currentLine).tree.node(withID: 700))

        select(PokedexRegion.defaultHatchRegions.union([.kalos]))
        let withKalos = store(RegionIndexProvider(bases: [133], lines: [133: eevee]))
        await hatch(withKalos)
        XCTAssertNotNil(try XCTUnwrap(withKalos.currentLine).tree.node(withID: 700))
    }

    /// Turning a generation off never re-plans or devolves the Pokémon being raised.
    func testReloadKeepsAnAlreadyPlannedLaterEvolution() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ptb-regions-\(UUID().uuidString).json")
        let json = #"{"installBaselineSet":true,"lastDate":"d1","active":{"baseID":56,"pathIDs":[56,57],"plannedPathIDs":[56,57,979],"stageIndex":1,"usedAtStage":0,"rarity":"common","totalForms":3},"dex":[]}"#
        try Data(json.utf8).write(to: url)
        let primeape = evoLine(56, [EvoNode(speciesID: 57, children: [EvoNode(speciesID: 979, children: [])])])
        let s = store(RegionIndexProvider(bases: [56], lines: [56: primeape]), url: url)

        s.update(todayTokensByProvider: ["test": 0], todayDate: "d1", monthTotal: 0,
                 burnTier: .idle, limitWarning: false, hasUsageData: true)
        for _ in 0..<50 where s.currentLine == nil { await Task.yield() }

        XCTAssertNotNil(s.currentLine)
        XCTAssertEqual(s.state.active?.plannedPathIDs, [56, 57, 979])
        XCTAssertEqual(s.state.active?.totalForms, 3)
    }

    // MARK: pre-rolled egg

    func testDeselectingARegionDiscardsAPreRolledEggFromIt() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ptb-regions-\(UUID().uuidString).json")
        var state = CompanionState()
        state.pendingHatchID = 700
        try JSONEncoder().encode(state).write(to: url)
        select(PokedexRegion.defaultHatchRegions.union([.kalos]))
        let s = store(RegionIndexProvider(bases: [1, 700]), url: url)
        XCTAssertEqual(s.state.pendingHatchID, 700)

        s.setHatchRegion(.johto, enabled: false)
        XCTAssertEqual(s.state.pendingHatchID, 700, "a roll still inside the selection is kept")
        s.setHatchRegion(.kalos, enabled: false)
        XCTAssertNil(s.state.pendingHatchID)
    }
}
