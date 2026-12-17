import SwiftUI

func rarityColor(_ r: Rarity?) -> Color {
    switch r {
    case .uncommon: return .green
    case .rare: return .blue
    case .legendary: return .orange
    default: return .gray
    }
}

/// 희귀도 캡슐을 늘어놓는 순서(귀한 것부터) — 포획 로그 요약 헤더와 도감 헤더가 공유한다.
/// 순수 표시 순서다. 목록 정렬에는 쓰지 않는다.
let rarityDisplayOrder: [Rarity] = [.legendary, .rare, .uncommon, .common]

/// 아이템 아이콘 — 실제 스프라이트(런타임 로드+캐시) 우선, 로딩 전/미제공/실패 시 이모지 폴백.
@MainActor
struct ItemIconView: View {
    let kind: ItemKind
    var size: CGFloat = 30
    @State private var img: NSImage?

    init(kind: ItemKind, size: CGFloat = 30) {
        self.kind = kind
        self.size = size
        // 캐시에 있으면 즉시(동기) 표시 — 재렌더 플래시 방지.
        _img = State(initialValue: kind.spriteName.flatMap { SpriteLoader.cachedItemImage(name: $0) })
    }

    var body: some View {
        Group {
            if let img {
                // 아이템 PNG 는 대체로 정사각(30×30)이라 늘려도 티가 안 났지만, 소스가 외부(PokeAPI
                // items)라 비정사각이 섞이면 그대로 왜곡된다 — 스프라이트와 같은 SpriteFit 규율.
                let fit = SpriteFit.size(for: img.size, box: size)
                Image(nsImage: img).resizable().interpolation(.none)
                    .frame(width: fit.width, height: fit.height)
                    .frame(width: size, height: size)
            } else {
                Text(kind.fallbackEmoji).font(.system(size: size))
                    .frame(width: size, height: size)
            }
        }
        .task(id: kind.spriteName ?? "") {
            guard img == nil, let name = kind.spriteName else { return }
            img = await SpriteLoader.itemImage(name: name)
        }
    }
}

/// SpriteView 가 그리는 주체(정적 이미지 + 그 이미지가 어느 종의 것인지)의 전이 규칙.
///
/// SwiftUI `.task` 는 호스트 없이 돌릴 수 없어 규칙만 순수 값 전이로 빼 둔다(`GIFDecoder.capFrameRate` 와 같은 방식).
/// 여기 담긴 규칙은 둘 다 "화면에 남은 픽셀이 지금 주체의 것인가"를 지킨다.
struct SpriteSubject: Equatable {
    var image: NSImage?
    /// image 가 어느 speciesID 것인지. nil = 알(또는 로드된 개체 없음).
    var loadedID: Int?
    var loadedShiny = false
    var loadedForm: PokemonForm? = nil
    /// True when `image` was requested as the back sprite (it may still be the front one if no back exists).
    var loadedBack = false
    /// `image` is the Pokémon this view showed before, drawn as a white silhouette while the new
    /// species loads (an evolution whose sprites were not cached yet). `loadedID` stays nil.
    var isPlaceholder = false

    /// Keep the cached pixels and their identity together, including when a pending load is cancelled.
    /// With nothing cached, `outgoing` (a different Pokémon still on screen) stays as a silhouette
    /// instead of the egg glyph, which read as "the evolution turned it back into an egg".
    func startingLoad(cachedImage: NSImage?, outgoing: NSImage? = nil, for id: Int, shiny: Bool,
                      form: PokemonForm?, back: Bool = false) -> SpriteSubject {
        if cachedImage == nil, let outgoing {
            return SpriteSubject(image: outgoing, loadedID: nil, isPlaceholder: true)
        }
        return SpriteSubject(image: cachedImage, loadedID: cachedImage == nil ? nil : id,
                             loadedShiny: shiny, loadedForm: PokemonForm.resolved(speciesID: id, form: form),
                             loadedBack: back)
    }

    /// 주체가 알로 바뀌었다(졸업·새 알). 이전 **개체**의 이미지는 다른 주체의 픽셀이라 버린다.
    /// 이미 알이던 경우(loadedID == nil)엔 손대지 않는다 — 시드된 알 이미지를 지워 🥚 글리프로 깜빡이게 하지 않기 위해.
    /// A silhouette is also a previous Pokémon's pixels, so it goes too.
    func becomingEgg(cachedEgg: NSImage?) -> SpriteSubject {
        guard loadedID != nil || isPlaceholder else { return self }
        return SpriteSubject(image: cachedEgg, loadedID: nil)
    }

    /// 로드된 정적 스프라이트를 반영한 결과. **취소된 로드는 nil — 상태를 아예 건드리지 않는다.**
    /// 취소는 곧 주체가 바뀌었다는 뜻이고, 협조적 취소라 continuation 은 그대로 실행되므로 후속 `.task`
    /// 가 이미 새 주체로 잡아 둔 상태를 뒤늦게 덮어쓸 수 있다. 그러면 알 위에 옛 개체가 되살아나고
    /// (#135 와 같은 증상), 실패한 로드가 `loadedID` 만 남기면 다음에 그 종이 다시 활성일 때
    /// "이미 로드됨"으로 판단해 🥚 글리프가 고정된다.
    /// (nil 로 돌려주는 이유: 같은 값을 되쓰면 @State 무효화가 한 번 더 돌아 항상 떠 있는 펫에 불필요한 재렌더가 생긴다.)
    /// A failed load keeps a silhouette rather than dropping to an empty box; the GIF retry loop
    /// (or the next task run, since `loadedID` stays nil) replaces it once a sprite arrives.
    func applyingLoad(_ image: NSImage?, for id: Int, cancelled: Bool,
                      shiny: Bool = false, form: PokemonForm? = nil, back: Bool = false) -> SpriteSubject? {
        if cancelled || (image == nil && isPlaceholder) { return nil }
        return SpriteSubject(image: image, loadedID: id, loadedShiny: shiny,
                             loadedForm: PokemonForm.resolved(speciesID: id, form: form),
                             loadedBack: back)
    }

    /// 로드된 알 스프라이트를 반영한 결과(같은 이유로 취소면 nil). 알은 종이 없으므로 loadedID 는 그대로.
    func applyingEgg(_ image: NSImage?, cancelled: Bool) -> SpriteSubject? {
        cancelled ? nil : SpriteSubject(image: image, loadedID: loadedID)
    }
}

/// Distance from a `SpriteView` box top to the sprite's visible top; emitted only on request.
struct SpriteVisibleTopKey: PreferenceKey {
    static let defaultValue: CGFloat? = nil
    static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) { value = nextValue() ?? value }
}

/// 스프라이트 1개(런타임 로드 + 캐시). 없으면 알 글리프. bob 으로 가벼운 상하 움직임.
/// animated=true 면 Gen-V GIF 프레임을 순환(미지원/오프라인이면 정적+bob 으로 폴백).
@MainActor
struct SpriteView: View {
    let speciesID: Int?
    var size: CGFloat = 84
    var bob: Bool = false
    var animated: Bool = false
    var shiny: Bool = false
    /// GIF 프레임 지속의 하한(초). 0=원본 delay 그대로. >0 이면 fps 상한 + wakeup 코얼레싱을 적용해
    /// idle 배터리를 통제한다 — 항상 떠 있는 플로팅 펫과 메뉴바 GIF 가 **같은 규율**을 쓰게.
    /// 규율 = "캡이 존재한다(>0)"이며, 두 표면은 지금 같은 사용자 설정
    /// (`UsageStore.AnimationQuality.frameFloor`)을 읽는다. 값이 표면별로 갈릴 수는 있다 —
    /// 22px 메뉴바보다 큰 펫은 같은 fps 에서도 끊김이 더 보인다.
    /// 팝오버 등 일시적 표시는 0(기본)으로 두어 네이티브 fps 유지.
    var minFrameDelay: TimeInterval = 0
    var form: PokemonForm? = nil
    /// Show the back sprite (the companion turned away); missing back sprites fall back to the front one.
    var back: Bool = false
    /// Emit `SpriteVisibleTopKey` so an overlay can sit on the visible sprite instead of its box.
    var reportsVisibleTop = false
    /// The companion's last evolution. A view that sees its species change into `toID` plays the
    /// old ⇄ new silhouette sequence; nil (the default) never plays it.
    var evolution: CompanionStore.EvolutionCue? = nil
    private let spriteStore: SpriteStore
    @State private var subject: SpriteSubject
    @State private var up = false
    @State private var frames: [(image: NSImage, delay: TimeInterval)] = []
    @State private var frameIndex = 0
    /// Species the playing `frames` belong to, so a species change can tell what is leaving the screen.
    @State private var framesID: Int?
    /// Silhouette pulse while a new species loads, and the white that fades off once it arrives.
    @State private var silhouetteGlow = false
    @State private var revealWhite: Double = 0
    /// The white overlay stays in the tree until its fade completes. Gating it on `revealWhite > 0`
    /// removed it the moment the fade began, and SwiftUI faded out a frozen copy instead: a ghost of an
    /// earlier GIF pose beside the sprite. The token ignores the completion of a superseded fade.
    @State private var revealing = false
    @State private var revealToken = 0
    /// Evolution sequence: the previous Pokémon as drawn when the species changed (nil = not playing),
    /// which silhouette is up, a counter that restarts the sequence task, and the cue already played.
    @State private var evolutionOld: NSImage?
    @State private var evolutionShowsNew = false
    @State private var evolutionRun = 0
    @State private var playedEvolutionSeq: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(speciesID: Int?, size: CGFloat = 84, bob: Bool = false, animated: Bool = false,
         shiny: Bool = false, minFrameDelay: TimeInterval = 0, spriteStore: SpriteStore = .shared,
         form: PokemonForm? = nil, back: Bool = false,
         reportsVisibleTop: Bool = false, evolution: CompanionStore.EvolutionCue? = nil) {
        self.reportsVisibleTop = reportsVisibleTop
        self.evolution = evolution
        self.speciesID = speciesID
        self.spriteStore = spriteStore
        self.back = back
        self.size = size
        self.bob = bob
        self.animated = animated
        self.shiny = shiny
        self.minFrameDelay = minFrameDelay
        self.form = form
        // 캐시에 있으면 즉시(동기) 표시 — 재렌더 플래시 방지 + 정적 스냅샷에서도 보임.
        // speciesID==nil(알 상태)이면 알 스프라이트를 시드(없으면 body 가 🥚 폴백).
        let resolvedForm = speciesID.flatMap { PokemonForm.resolved(speciesID: $0, form: form) }
        let cached = speciesID.map { SpriteLoader.cachedImage(speciesID: $0, shiny: shiny, directory: spriteStore.directory,
                                                            form: resolvedForm, back: back) } ?? SpriteLoader.cachedEggImage()
        let cachedFrames = animated ? speciesID.map {
            SpriteLoader.cachedFrames(speciesID: $0, shiny: shiny, directory: spriteStore.directory,
                                      form: resolvedForm, back: back)
        } ?? [] : []
        _frames = State(initialValue: GIFDecoder.capFrameRate(cachedFrames, floor: minFrameDelay))
        _framesID = State(initialValue: cachedFrames.isEmpty ? nil : speciesID)
        _subject = State(initialValue: SpriteSubject(image: cached,
                                                    loadedID: (speciesID != nil && cached != nil) ? speciesID : nil,
                                                    loadedShiny: shiny, loadedForm: resolvedForm,
                                                    loadedBack: back))
    }

    private var resolvedForm: PokemonForm? {
        speciesID.flatMap { PokemonForm.resolved(speciesID: $0, form: form) }
    }

    /// GIF 프레임 로드 task 의 정체성 — 바뀌면 재디코드·재솎아내기. **하한을 포함한다**:
    /// 프레임은 하한에 맞춰 솎아낸 결과물이라, 빠지면 fps 설정 변경이 종 교체까지 안 먹는다
    /// (`AppDelegate.menuSpriteKey` 와 같은 이유). 순수·테스트용.
    static func frameTaskID(speciesID: Int?, shiny: Bool, floor: TimeInterval, animated: Bool = true,
                            form: PokemonForm? = nil, back: Bool = false) -> String {
        let resolved = speciesID.flatMap { PokemonForm.resolved(speciesID: $0, form: form) }
        let id = "\(speciesID.map(String.init) ?? "nil")-\(shiny)-\(floor)-\(animated)-\(resolved?.rawValue ?? "")"
        return back ? id + "-back" : id
    }

    /// 디코드된 GIF 프레임 중 실제로 재생할 것 — 취소됐거나 2프레임 미만이면 빈 배열(정적 폴백).
    /// 취소 검사가 여기 있는 이유: `frames` 는 body 에서 `img` 보다 먼저 그려지므로, 취소된 로드가
    /// 뒤늦게 대입되면 새 주체(알) 위에 옛 개체의 GIF 가 정지 상태로 올라온다.
    static func framesToApply(_ decoded: [(image: NSImage, delay: TimeInterval)],
                              cancelled: Bool) -> [(image: NSImage, delay: TimeInterval)] {
        (cancelled || decoded.count < 2) ? [] : decoded
    }

    /// A different Pokémon's pixels still on screen when this view switches to `incoming`: the GIF
    /// frame being shown, or the static image (or an earlier silhouette). Nil for an egg, for the same
    /// species (shiny, form or facing changed) and when nothing is shown. Pure, for tests.
    static func outgoingImage(subject: SpriteSubject, frame: NSImage?, framesID: Int?,
                              incoming: Int?) -> NSImage? {
        guard let incoming else { return nil }
        if let frame, let framesID, framesID != incoming { return frame }
        if subject.isPlaceholder { return subject.image }
        if let loaded = subject.loadedID, loaded != incoming { return subject.image }
        return nil
    }

    /// How long after an evolution a view may still start its sequence. Covers a floating pet whose
    /// subject follows the companion a moment later; a much later switch to the same species is not it.
    static let evolutionCueLifetime: TimeInterval = 5

    /// Whether a species change into `incoming` is the evolution in `cue`, still to be played here.
    /// Reduce Motion skips it: the sprite then changes with the white fade only. Pure, for tests.
    static func playsEvolution(cue: CompanionStore.EvolutionCue?, incoming: Int, played: Int?,
                               now: Date, reduceMotion: Bool) -> Bool {
        guard let cue, !reduceMotion, cue.toID == incoming, cue.seq != played else { return false }
        return now.timeIntervalSince(cue.at) <= evolutionCueLifetime
    }

    /// The previous Pokémon stays a white silhouette this long before the swapping starts.
    static let evolutionHold: TimeInterval = 0.5

    /// The swapping, like the games: new, old, new… each shown a little shorter than the last, ending
    /// on the new form held for a beat before its colors come in.
    static let evolutionFlips: [(showsNew: Bool, duration: TimeInterval)] =
        [0.45, 0.4, 0.35, 0.3, 0.26, 0.22, 0.18, 0.15, 0.12, 0.1, 0.08, 0.07, 0.2]
            .enumerated().map { (showsNew: $0.offset.isMultiple(of: 2), duration: $0.element) }

    /// The silhouette shows only while no frame of the new species can be drawn.
    private var showsSilhouette: Bool { frames.isEmpty && subject.isPlaceholder && subject.image != nil }

    /// The new species can be drawn: its GIF frames or its own static image.
    private var evolutionNewReady: Bool {
        !frames.isEmpty || (!subject.isPlaceholder && subject.loadedID == speciesID && subject.image != nil)
    }

    /// The image currently drawn, for the white that fades off it when the new species arrives.
    private var drawnImage: NSImage? {
        if !frames.isEmpty { return frames[frameIndex % frames.count].image }
        guard let img = subject.image else { return nil }
        return animated ? SpriteLoader.animationPlaceholder(img) : img
    }

    /// Silhouette colors, chosen by rendering candidates on white, light, gray, dark, colorful and text
    /// backgrounds (2026-11-11). Pure white with a white glow showed only an outline on white; a
    /// blue-tinted white with a light blue glow reads as glowing on every one of them.
    static let silhouetteFill = Color(red: 0.93, green: 0.97, blue: 1.0)
    static let silhouetteHalo = Color(red: 0.55, green: 0.85, blue: 1.0)

    /// The sprite as a glowing white shape, like an evolution in the games: a blurred halo behind it
    /// (scaled with the box, so a large pet glows as much as a small one) and a faint dark edge that
    /// keeps the shape readable on light popovers and desktops.
    ///
    /// `halo` scales the glow alone: the waiting pulse breathes it while the shape stays opaque (dimming
    /// the whole silhouette let the dark edge show through as a dull gray). `edge: false` is for the
    /// white fading off a colored sprite, which has its own outline; a fading halo smudged it gray.
    static func whiteSilhouette(_ image: NSImage, box: CGFloat, halo: Double = 1, edge: Bool = true) -> some View {
        let fit = imageSize(for: image, box: box)
        let shape = Image(nsImage: image).renderingMode(.template).resizable().interpolation(.none)
            .frame(width: fit.width, height: fit.height)
        return ZStack {
            if halo > 0 {
                shape.foregroundStyle(silhouetteHalo).blur(radius: box * 0.06).opacity(0.95 * halo)
                shape.foregroundStyle(silhouetteHalo).blur(radius: box * 0.025).opacity(halo)
            }
            shape.foregroundStyle(silhouetteFill)
                .shadow(color: .black.opacity(edge ? 0.45 : 0), radius: 0.6)
                .shadow(color: .black.opacity(edge ? 0.45 : 0), radius: 0.6)
        }
        .frame(width: box, height: box)
    }

    private func whiteSilhouette(_ image: NSImage, halo: Double = 1, edge: Bool = true) -> some View {
        Self.whiteSilhouette(image, box: size, halo: halo, edge: edge)
    }

    /// Glow strength of a silhouette waiting for its sprite: it breathes between dim and full.
    private var waitingHalo: Double { reduceMotion ? 1 : (silhouetteGlow ? 1 : 0.3) }

    /// Runs the evolution sequence started in the frame task. Waits for the new sprite if it is still
    /// downloading; a species change in the meantime clears `evolutionOld` and ends it.
    private func playEvolution() async {
        guard evolutionOld != nil else { return }
        try? await Task.sleep(for: .seconds(Self.evolutionHold))
        while !evolutionNewReady {
            guard !Task.isCancelled, evolutionOld != nil else { return }
            try? await Task.sleep(for: .milliseconds(100))
        }
        for flip in Self.evolutionFlips {
            guard !Task.isCancelled, evolutionOld != nil else { return }
            evolutionShowsNew = flip.showsNew
            try? await Task.sleep(for: .seconds(flip.duration))
        }
        guard !Task.isCancelled, evolutionOld != nil else { return }
        evolutionOld = nil
        evolutionShowsNew = false
        startReveal()
    }

    /// The new sprite starts white and its colors come in.
    private func startReveal() {
        revealToken += 1
        let token = revealToken
        revealWhite = 1
        revealing = true
        withAnimation(.easeOut(duration: 0.6)) {
            revealWhite = 0
        } completion: {
            guard revealToken == token else { return }
            var instant = Transaction()
            instant.disablesAnimations = true
            withTransaction(instant) { revealing = false }
        }
    }

    /// 전이 결과를 @State 로 되돌린다(State 세터는 nonmutating). 값이 그대로면 쓰지 않는다 —
    /// @State 는 같은 값을 써도 무효화가 돌아, 항상 떠 있는 펫에 불필요한 재렌더가 생긴다.
    private func apply(_ next: SpriteSubject) {
        guard next != subject else { return }
        subject = next
    }
    private func loadStaticImage(for id: Int) async {
        let loaded = await SpriteLoader.image(speciesID: id, animated: false, shiny: shiny, store: spriteStore,
                                              form: resolvedForm, back: back)
        if let next = subject.applyingLoad(loaded, for: id, cancelled: Task.isCancelled,
                                           shiny: shiny, form: resolvedForm, back: back) {
            apply(next)
        }
    }

    /// 정적 스프라이트를 다시 불러야 하는가 — 종이 바뀌었거나 **이로치 여부가 뒤집혔을 때**.
    /// 순수·테스트용(`GIFDecoder.capFrameRate` 와 같은 이유). 종만 비교하던 과거 판정은 도감의 이로치 토글에서
    /// .task 가 다시 돌아도 "이미 그 종을 로드했다"로 판정해 색이 안 바뀌는 회귀를 낳았다.
    static func needsReload(loadedID: Int?, loadedShiny: Bool, id: Int, shiny: Bool,
                            loadedForm: PokemonForm? = nil, form: PokemonForm? = nil,
                            loadedBack: Bool = false, back: Bool = false) -> Bool {
        loadedID != id || loadedShiny != shiny || loadedBack != back
            || PokemonForm.resolved(speciesID: id, form: loadedForm)
                != PokemonForm.resolved(speciesID: id, form: form)
    }

    /// size×size 슬롯 안에서 이 이미지가 실제로 차지할 크기 — 원본 비율 유지(SpriteFit).
    /// 순수·테스트용. `.resizable()` 은 프레임을 그대로 채우므로(늘어남) 프레임을 미리 재서 넘긴다.
    /// 정사각 원본(정적 96×96·아이템 30×30)은 size×size 그대로라 기존 레이아웃과 동일하다.
    static func imageSize(for image: NSImage, box: CGFloat) -> CGSize {
        SpriteFit.size(for: image.size, box: box)
    }

    /// 비율 유지로 잰 이미지 프레임 + 바깥 size×size 슬롯. 바깥 슬롯을 유지하는 이유: 진화 라인·도감
    /// 그리드의 폭 계산(EvoLineView.rowWidth 등)이 칸을 정사각으로 전제한다 — 안쪽만 줄여야 안 흔들린다.
    @ViewBuilder
    private func fitted(_ image: NSImage) -> some View {
        let fit = Self.imageSize(for: image, box: size)
        Image(nsImage: image).resizable().interpolation(.none)
            .frame(width: fit.width, height: fit.height)
            .frame(width: size, height: size)
    }

    /// One anchor for the whole animation (see `SpriteVisibleTop.anchorFraction`), so it does not jitter per frame.
    private var visibleTop: CGFloat? {
        guard reportsVisibleTop else { return nil }
        let images = frames.isEmpty ? (subject.image.map { [$0] } ?? []) : frames.map(\.image)
        guard let first = images.first else { return nil }
        let fraction = SpriteVisibleTop.anchorFraction(of: images.map(SpriteVisibleTop.opaqueTopFraction))
        return SpriteVisibleTop.inset(box: size, imageSize: first.size, opaqueTopFraction: fraction)
    }

    var body: some View {
        Group {
            if let old = evolutionOld {
                // Evolution sequence: the old and new silhouettes take turns, then the new one colors in.
                if evolutionShowsNew, evolutionNewReady, let drawn = drawnImage {
                    whiteSilhouette(drawn)
                } else {
                    // Before the swapping, and while the new sprite is still downloading (it pulses then).
                    whiteSilhouette(old, halo: evolutionNewReady ? 1 : waitingHalo)
                }
            } else if !frames.isEmpty {
                // GIF 애니메이션 경로 — 현재 프레임만 렌더. Gen-V GIF 캔버스는 종마다 비정사각이라
                // (잭키 36×66) 정사각으로 늘리면 뚱뚱해진다 → fitted 로 비율 유지.
                fitted(frames[frameIndex % frames.count].image)
            } else if let img = subject.image, subject.isPlaceholder {
                whiteSilhouette(animated ? SpriteLoader.animationPlaceholder(img) : img, halo: waitingHalo)
            } else if let img = subject.image {
                fitted(animated && speciesID != nil ? SpriteLoader.animationPlaceholder(img) : img)
            } else if speciesID != nil {
                // A Pokémon whose sprite is still on its way: an empty slot, never the egg glyph.
                Color.clear.frame(width: size, height: size)
            } else {
                Text("🥚").font(.system(size: size * 0.62)).frame(width: size, height: size)
            }
        }
        .overlay {
            if revealing, let drawn = drawnImage {
                whiteSilhouette(drawn, halo: 0, edge: false).opacity(revealWhite).allowsHitTesting(false)
            }
        }
        // GIF 재생 중엔 bob 정지(프레임 자체가 움직임) — 폴백/정적일 때만 상하 움직임
        .offset(y: bob && frames.isEmpty && up ? -3 : 0)
        .onChange(of: showsSilhouette, initial: true) { was, now in
            if now {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { silhouetteGlow = true }
            } else {
                withAnimation(nil) { silhouetteGlow = false }
                // The new species arrived: it starts white and its colors come in. An evolution
                // sequence does this itself after the swapping.
                guard was, speciesID != nil, !reduceMotion, evolutionOld == nil else { return }
                startReveal()
            }
        }
        .task(id: Self.frameTaskID(speciesID: speciesID, shiny: shiny, floor: minFrameDelay,
                                  animated: animated, form: resolvedForm, back: back)) {
            // Taken before the frames reset below: what leaves the screen if the new species is not cached.
            let outgoing = Self.outgoingImage(subject: subject,
                                              frame: frames.isEmpty ? nil : frames[frameIndex % frames.count].image,
                                              framesID: framesID, incoming: speciesID)
            // The previous Pokémon exactly as drawn, so its silhouette matches what was on screen.
            let outgoingDrawn = outgoing == nil ? nil : drawnImage
            if evolutionOld != nil { evolutionOld = nil }   // a later change ends an unfinished sequence
            // animated 프레임은 id/shiny 변경 시 항상 초기화(이전 개체 프레임 잔상 방지)
            frames = animated ? GIFDecoder.capFrameRate(
                speciesID.map { SpriteLoader.cachedFrames(speciesID: $0, shiny: shiny, directory: spriteStore.directory,
                                                          form: resolvedForm, back: back) } ?? [],
                floor: minFrameDelay) : []
            framesID = frames.isEmpty ? nil : speciesID
            frameIndex = 0
            guard let id = speciesID else {
                // 알 상태 — 정적 알 스프라이트 로드(애니메이션 알은 없음). 실패/오프라인이면 body 가 🥚 폴백.
                // 종 → 알(졸업·새 알)이면 이전 개체 이미지를 버려야 한다 — img 는 뷰 identity 가 살아있는 동안
                // 유지되고 플로팅 펫 패널은 졸업 때 재생성되지 않아, 안 버리면 옛 포켓몬이 계속 떠 있다.
                apply(subject.becomingEgg(cachedEgg: SpriteLoader.cachedEggImage()))
                if subject.image == nil {
                    let egg = await SpriteLoader.eggImage()
                    if let next = subject.applyingEgg(egg, cancelled: Task.isCancelled) { apply(next) }
                }
                return
            }
            // Drop the previous form before any await; cached pixels and metadata change atomically.
            let reloadNeeded = Self.needsReload(loadedID: subject.loadedID, loadedShiny: subject.loadedShiny,
                                                id: id, shiny: shiny, loadedForm: subject.loadedForm,
                                                form: resolvedForm, loadedBack: subject.loadedBack, back: back)
            if reloadNeeded {
                let cached = SpriteLoader.cachedImage(speciesID: id, shiny: shiny, directory: spriteStore.directory,
                                                       form: resolvedForm, back: back)
                // Cached frames already draw the new species; a silhouette is only for an empty slot.
                apply(subject.startingLoad(cachedImage: cached, outgoing: frames.isEmpty ? outgoing : nil,
                                           for: id, shiny: shiny, form: resolvedForm, back: back))
            }
            if let outgoingDrawn, Self.playsEvolution(cue: evolution, incoming: id, played: playedEvolutionSeq,
                                                      now: Date(), reduceMotion: reduceMotion) {
                playedEvolutionSeq = evolution?.seq
                evolutionShowsNew = false
                evolutionOld = outgoingDrawn
                evolutionRun += 1
            }
            // Request animation before a missing static PNG can hold playback behind a network fetch.
            if animated && frames.isEmpty {
                let decoded = await SpriteLoader.recoveringAnimationFrames(
                    speciesID: id, shiny: shiny, store: spriteStore, form: resolvedForm, back: back,
                    onUnavailable: { await loadStaticImage(for: id) })
                guard !Task.isCancelled else { return }
                frames = GIFDecoder.capFrameRate(Self.framesToApply(decoded, cancelled: false), floor: minFrameDelay)
                framesID = frames.isEmpty ? nil : id
            } else if frames.isEmpty {
                // Nonanimated views still fetch the exact PNG variant once.
                await loadStaticImage(for: id)
            }
            guard !frames.isEmpty, !Task.isCancelled else { return }
            // delay 기반 프레임 advance. .task 취소 시(speciesID 변경/뷰 소멸) 루프 종료 — 누수 없음
            while !Task.isCancelled {
                let delay = frames[frameIndex % frames.count].delay
                // minFrameDelay>0(플로팅 펫): tolerance 로 wakeup 코얼레싱 — 메뉴바 `Timer.tolerance`
                // 와 같은 규율(항상 뜬 표면의 idle 배터리 통제). 0 이면 코얼레싱 없이 네이티브.
                // 코얼레싱 배수는 메뉴바와 공유한다 — 늦게만 발화하므로 크게 두면 재생이 늘어진다
                // (`AppDelegate.menuFrameTolerance` 주석).
                try? await Task.sleep(
                    for: .seconds(delay),
                    tolerance: minFrameDelay > 0 ? .seconds(delay * AppDelegate.menuFrameTolerance) : .zero)
                if Task.isCancelled { break }
                frameIndex = (frameIndex + 1) % frames.count
            }
        }
        .task(id: evolutionRun) { await playEvolution() }
        .onAppear {
            guard bob else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { up = true }
        }
        .preference(key: SpriteVisibleTopKey.self, value: visibleTop)
    }
}

/// 진화 라인(초기→최종, 다음 후보 미리보기). done/cur/future.
///
/// 분기 라인은 "현재 경로 + 다음 후보 전부"라 길다(이브이 = 본체 1 + 후보 8 → 40pt 기준 472pt).
/// 폭 제한 없는 HStack 은 팝오버 콘텐츠 폭(332pt)을 넘고, **넘친 자식이 부모 VStack 폭을 부풀려
/// 팝오버 전체가 좌우로 잘린다**(진화줄뿐 아니라 탭바·합계까지). `maxWidth` 를 주면 그 폭 안에서
/// 가로 스크롤한다 — 썸네일 크기는 유지하고, 가장자리 페이드 + 셰브론으로 스크롤 가능함을 알린다.
@MainActor
struct EvoLineView: View {
    let nodes: [EvoLineItem]
    let mysteryLabel: String
    var language: AppLanguage = .systemDefault
    var thumb: CGFloat = 40
    var shiny: Bool = false     // 개체가 shiny 면 라인 전체를 shiny 스프라이트로
    var names: [Int: String]? = nil   // 제공되면 각 스프라이트 밑에 작은 이름 라벨(도감 단계별 이름)
    /// 한 줄이 쓸 수 있는 가로 폭. 기본 .infinity = 제한 없음(스크롤 없이 나열).
    var maxWidth: CGFloat = .infinity
    var form: PokemonForm? = nil
    var nameFontSize: CGFloat = 8
    var nameLineLimit: Int = 1
    var nameMinimumScaleFactor: CGFloat = 0.7
    /// Species number → dex `collectionID` (`CompanionStore.dexLinkTargets`). Together with
    /// `onOpenDexEntry` it makes the sprites of species in the dex open their Pokédex page.
    var dexLinks: [Int: String] = [:]
    var onOpenDexEntry: ((String) -> Void)? = nil
    /// Injectable so render tests stay offline and away from the real sprite cache.
    var spriteStore: SpriteStore = .shared

    private static let spacing: CGFloat = 2
    /// 화살표 칸 폭 = 썸네일 × 이 비율. 고정 frame 을 줘 SF Symbol 글리프 폭에 의존하지 않게 한다 —
    /// rowWidth 가 실제 렌더 폭과 어긋나면 스크롤 판정이 틀어진다.
    private static let arrowRatio: CGFloat = 0.25
    /// 이름 라벨이 썸네일보다 넓어질 수 있는 최대치.
    private static let nameSlack: CGFloat = 6
    private static let fadeWidth: CGFloat = 24

    @State private var scrollX: CGFloat = 0        // 현재 가로 스크롤 오프셋
    @State private var contentWidth: CGFloat = 0   // 실제 렌더된 한 줄 폭(측정값)

    /// 한 줄이 차지하는 가로 폭. 레이아웃과 같은 식을 쓰는 순수 함수 — 이름 라벨은 상한만 알 수
    /// 있어(`.frame(maxWidth:)`) names 가 있으면 실제 폭이 이 값 이하일 수 있다.
    static func rowWidth(count: Int, thumb: CGFloat, hasNames: Bool) -> CGFloat {
        guard count > 0 else { return 0 }
        let column = thumb + (hasNames ? nameSlack : 0)
        let arrows = CGFloat(count - 1) * thumb * arrowRatio
        // 아이템 수 = 썸네일 count + 화살표 (count-1) → 사이 간격은 (2*count - 2)개
        let gaps = CGFloat(2 * count - 2) * spacing
        return CGFloat(count) * column + arrows + gaps
    }

    /// 스크롤 컨테이너가 필요한가 — 한 줄이 `maxWidth` 를 넘는가. 순수 함수(오버플로 회귀 테스트 대상).
    /// 안 넘으면 기존과 완전히 동일한 평범한 HStack 을 그린다(대부분의 2~3단계 라인).
    static func needsScroll(count: Int, thumb: CGFloat, hasNames: Bool, maxWidth: CGFloat) -> Bool {
        guard maxWidth.isFinite, maxWidth > 0 else { return false }
        return rowWidth(count: count, thumb: thumb, hasNames: hasNames) > maxWidth
    }

    var body: some View {
        if Self.needsScroll(count: nodes.count, thumb: thumb,
                            hasNames: names != nil, maxWidth: maxWidth) {
            scrollableRow
        } else {
            row
        }
    }

    // MARK: 스크롤 라인 + 스크롤 가능 신호

    /// 어느 쪽에 스크롤 여지가 남았는지 — 페이드와 셰브론이 공유하는 순수 판정.
    /// 남은 쪽에만 띄워야 끝에 도달한 뒤 "눌러도 안 움직이는 셰브론"이 남지 않는다.
    static func scrollAffordance(scrollX: CGFloat, contentWidth: CGFloat,
                                 maxWidth: CGFloat) -> (back: Bool, forward: Bool) {
        guard contentWidth > maxWidth + 0.5 else { return (false, false) }
        return (scrollX > 0.5, scrollX < contentWidth - maxWidth - 0.5)
    }

    /// 페이드/셰브론 판정에 쓸 한 줄 폭. 측정 전(첫 프레임)엔 rowWidth 추정치를 쓴다 — 측정값만
    /// 믿으면 팝오버를 연 직후 한 프레임 동안 "스크롤 가능" 신호가 없어 그냥 잘린 것처럼 보인다.
    private var effectiveContentWidth: CGFloat {
        contentWidth > 0 ? contentWidth
                         : Self.rowWidth(count: nodes.count, thumb: thumb, hasNames: names != nil)
    }
    private var canScrollBack: Bool {
        Self.scrollAffordance(scrollX: scrollX, contentWidth: effectiveContentWidth,
                              maxWidth: maxWidth).back
    }
    private var canScrollForward: Bool {
        Self.scrollAffordance(scrollX: scrollX, contentWidth: effectiveContentWidth,
                              maxWidth: maxWidth).forward
    }

    private var scrollableRow: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                row
                    .background(
                        GeometryReader { geo in
                            let frame = geo.frame(in: .named(Self.scrollSpace))
                            Color.clear
                                .onChange(of: frame.minX, initial: true) { _, minX in scrollX = -minX }
                                .onChange(of: frame.width, initial: true) { _, w in contentWidth = w }
                        }
                    )
            }
            // 페이드+셰브론이 같은 역할을 하고, "스크롤 막대 항상 표시" 설정에선 두꺼운 legacy
            // 스크롤러가 줄 높이까지 먹는다. `.hidden` 은 그 경우를 못 막아 `.never` 여야 한다.
            .scrollIndicators(.never)
            .coordinateSpace(name: Self.scrollSpace)
            .frame(maxWidth: maxWidth, alignment: .leading)
            // 넘치는 쪽 가장자리를 흐리게 — 잘린 게 아니라 "이어진다"는 표시.
            .mask(edgeFade)
            .overlay(alignment: .topLeading) { chevron(forward: false, proxy: proxy) }
            .overlay(alignment: .topTrailing) { chevron(forward: true, proxy: proxy) }
            .animation(.easeInOut(duration: 0.15), value: canScrollBack)
            .animation(.easeInOut(duration: 0.15), value: canScrollForward)
        }
    }

    private static let scrollSpace = "evoLineScroll"

    /// 스크롤 여지가 있는 쪽만 페이드아웃하는 마스크(가운데는 불투명).
    private var edgeFade: some View {
        let f = Self.fadeWidth / maxWidth   // 이 경로는 needsScroll 통과 = maxWidth 유한·양수
        return LinearGradient(
            stops: [
                .init(color: canScrollBack ? .clear : .black, location: 0),
                .init(color: .black, location: f),
                .init(color: .black, location: 1 - f),
                .init(color: canScrollForward ? .clear : .black, location: 1),
            ],
            startPoint: .leading, endPoint: .trailing)
    }

    /// 한 화면씩 넘기는 셰브론. 스크롤 여지가 있는 쪽에만 떠서 신호를 겸한다
    /// (스크롤바를 껐으므로 이게 유일한 시각 단서이자 마우스 사용자의 조작 수단).
    @ViewBuilder
    private func chevron(forward: Bool, proxy: ScrollViewProxy) -> some View {
        if forward ? canScrollForward : canScrollBack {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    // 앵커는 항상 .leading — 콘텐츠 끝을 넘는 요청이 clamp 되어 끝에 정확히 닿는다.
                    // .trailing 은 마지막 칸에서 끝에 못 미쳐 멈췄다(실측).
                    proxy.scrollTo(pageTarget(forward: forward), anchor: .leading)
                }
            } label: {
                Image(systemName: forward ? "chevron.right" : "chevron.left")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 16, height: 16)
                    .background(.regularMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(Color.primary.opacity(0.12)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(forward ? L(language).evolutionScrollNext : L(language).evolutionScrollPrevious)
            .padding(forward ? .trailing : .leading, 1)
            .padding(.top, max(0, thumb / 2 - 8))   // 16pt 버튼의 중심을 스프라이트 중심에
            .transition(.opacity)
        }
    }

    private func pageTarget(forward: Bool) -> Int {
        Self.pageTarget(forward: forward, scrollX: scrollX, count: nodes.count,
                        thumb: thumb, hasNames: names != nil, maxWidth: maxWidth)
    }

    /// 셰브론 한 번에 이동할 칸 인덱스 — 왼쪽 끝 칸에서 "한 화면에 보이는 칸 수"만큼 앞/뒤로.
    /// 현재 위치 기준이라 누를 때마다 목표가 바뀐다(고정 목표는 재클릭 시 제자리 — 겪은 회귀).
    static func pageTarget(forward: Bool, scrollX: CGFloat, count: Int,
                           thumb: CGFloat, hasNames: Bool, maxWidth: CGFloat) -> Int {
        guard count > 0 else { return 0 }
        let stride = thumb + (hasNames ? nameSlack : 0) + thumb * arrowRatio + spacing * 2
        let visible = max(1, Int(maxWidth / stride))
        let first = max(0, Int((scrollX / stride).rounded()))
        return min(max(0, first + (forward ? visible : -visible)), count - 1)
    }

    // MARK: 라인 본체

    /// Which dex page a node opens. Only species already in the dex link — the `?` placeholder and
    /// uncaught species have no page. Pure function (regression-tested).
    static func dexLinkTarget(for node: EvoLineItem, links: [Int: String]) -> String? {
        guard case .species(let id) = node.content else { return nil }
        return links[id]
    }

    private func dexLinkModifier(for node: EvoLineItem) -> DexEntryLink {
        let target = onOpenDexEntry == nil ? nil : Self.dexLinkTarget(for: node, links: dexLinks)
        var name: String?
        if case .species(let id) = node.content, let names, let raw = names[id] {
            name = PokemonForm.displayName(raw, speciesID: id, form: form, label: nil)
        }
        return DexEntryLink(target: target, hint: L(language).dexOpenEntryHint,
                            accessibilityName: name, cornerRadius: 6, open: onOpenDexEntry)
    }

    private var row: some View {
        HStack(alignment: .top, spacing: Self.spacing) {
            ForEach(Array(nodes.enumerated()), id: \.offset) { i, node in
                if i > 0 {
                    Image(systemName: "arrow.right").font(.system(size: thumb * 0.2))
                        .foregroundStyle(.tertiary)
                        .frame(width: thumb * Self.arrowRatio)
                        .padding(.top, thumb * 0.4)   // 스프라이트 세로 중앙에 정렬
                }
                VStack(spacing: 1) {
                    Group {
                        switch node.content {
                        case .species(let id):
                            SpriteView(speciesID: id, size: thumb, shiny: shiny, spriteStore: spriteStore, form: form)
                        case .mystery:
                            Text("?")
                                .font(.system(size: thumb * 0.55, weight: .bold, design: .rounded))
                                .frame(width: thumb, height: thumb)
                                .accessibilityLabel(Text(mysteryLabel))
                        }
                    }
                        .opacity(node.state == .future ? 0.32 : 1)
                        .saturation(node.state == .future ? 0.4 : 1)
                        .overlay(alignment: .bottom) {
                            if node.state == .current {
                                Circle().fill(Color.accentColor).frame(width: 4, height: 4).offset(y: 2)
                            }
                        }
                    if let names, case .species(let id) = node.content {
                        // Labels are one thumbnail wide: only Unown's letter fits, the sprite shows other forms.
                        Text(PokemonForm.displayName(names[id] ?? "…", speciesID: id, form: form, label: nil))
                            .font(.system(size: nameFontSize)).foregroundStyle(.secondary)
                            .lineLimit(nameLineLimit).minimumScaleFactor(nameMinimumScaleFactor)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: thumb + Self.nameSlack)
                    }
                }
                .frame(width: thumb + (names == nil ? 0 : Self.nameSlack))
                // After the fixed frame, so the link only adds a hover background — column widths
                // (and `rowWidth`) stay exactly as measured.
                .modifier(dexLinkModifier(for: node))
                .id(i)   // 셰브론 페이징(ScrollViewProxy.scrollTo) 대상
            }
        }
    }
}

/// Growth bar. Hovering 300 ms grows it with a small spring "plop" and reveals the exact numbers
/// ("X / Y · Z%") inside; leaving shrinks it back. The expanded height is always reserved, so the
/// hover never moves the layout or resizes the popover.
@MainActor
struct LabeledProgressBar: View {
    let value: Double
    let label: String
    @State private var expanded = false
    @State private var hoverTask: Task<Void, Never>?

    private static let collapsedHeight: CGFloat = 6
    private static let expandedHeight: CGFloat = 12

    var body: some View {
        Capsule().fill(Color.secondary.opacity(0.2))
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Capsule().fill(Color.orange).frame(width: geo.size.width * min(1, max(0, value)))
                }
            }
            .overlay {
                Text(label)
                    .font(.system(size: 9, weight: .semibold)).monospacedDigit()
                    .foregroundStyle(.primary)
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .padding(.horizontal, 6)
                    .opacity(expanded ? 1 : 0)
                    // In after the bar has grown; out at once so it never squeezes into the thin bar.
                    .animation(expanded ? .easeIn(duration: 0.12).delay(0.12) : .easeOut(duration: 0.06),
                               value: expanded)
            }
            .clipShape(Capsule())
            .frame(height: expanded ? Self.expandedHeight : Self.collapsedHeight)
            .frame(height: Self.expandedHeight)
            .contentShape(Rectangle())
            .onHover { hovering in
                hoverTask?.cancel()
                if hovering {
                    hoverTask = Task {
                        try? await Task.sleep(for: .milliseconds(300))
                        guard !Task.isCancelled else { return }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { expanded = true }
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.18)) { expanded = false }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityValue(label)
    }
}

/// Makes a sprite open its Pokédex detail page. With no target (egg, uncaught species, `?` node)
/// the content is returned untouched — no button, hover highlight or tooltip — so only real links
/// look clickable. The hover highlight is a background, so it never changes the sprite's layout.
@MainActor
struct DexEntryLink: ViewModifier {
    let target: String?
    let hint: String
    let accessibilityName: String?
    let cornerRadius: CGFloat
    let open: ((String) -> Void)?
    @State private var isHovered = false

    func body(content: Content) -> some View {
        if let target, let open {
            Button { open(target) } label: {
                content
                    .contentShape(RoundedRectangle(cornerRadius: cornerRadius))
                    .background {
                        if isHovered {
                            RoundedRectangle(cornerRadius: cornerRadius).fill(Color.primary.opacity(0.1))
                        }
                    }
                    .animation(.easeOut(duration: 0.12), value: isHovered)
            }
            .buttonStyle(.plain)
            .onContinuousHover { phase in
                isHovered = phase != .ended
                Self.cursor(after: phase == .ended ? .ended : .moved, wasHovered: isHovered)?.nsCursor.set()
            }
            // A click navigates the link away while the pointer is still on it; no `.ended` follows,
            // so without this the hand cursor sticks on the next screen.
            .onDisappear { Self.cursor(after: .disappeared, wasHovered: isHovered)?.nsCursor.set() }
            .help(hint)
            .accessibilityLabel(accessibilityName.map { "\($0), \(hint)" } ?? hint)
        } else {
            content
        }
    }
}

extension DexEntryLink {
    enum HoverEvent { case moved, ended, disappeared }
    enum Cursor {
        case hand, arrow
        var nsCursor: NSCursor { self == .hand ? .pointingHand : .arrow }
    }

    /// The cursor to set after a hover event, or nil to leave it alone. `set()` (not push/pop) so
    /// nothing can stay stacked; disappearing only resets a cursor this link set itself.
    static func cursor(after event: HoverEvent, wasHovered: Bool) -> Cursor? {
        switch event {
        case .moved: .hand
        case .ended: .arrow
        case .disappeared: wasHovered ? .arrow : nil
        }
    }
}

/// 팝오버 상단 — 현재 포켓몬 + 진화 진행 + 부화/진화 연출.
@MainActor
struct CompanionHeader: View {
    let store: CompanionStore
    /// Opens a species' Pokédex detail page (`PopoverNavigation.openDexEntry`). nil = sprites inert.
    var onOpenDexEntry: ((String) -> Void)? = nil
    /// Injectable so render tests stay offline and away from the real sprite cache.
    var spriteStore: SpriteStore = .shared
    // 연출 상태 — 부화/진화 순간 흰 플래시 + 스프링 스케일(본가 진화 신 오마주)
    @State private var flashOpacity: Double = 0
    @State private var celebScale: CGFloat = 1
    @State private var shinyBurst = false
    @State private var dittoBurst = false   // 메타몽 리빌 🎭 버스트
    @State private var seenSeq = -1     // 재생 완료한 celebrationSeq (팝오버 재오픈 시 1회 재생 보장)
    @State private var eggWiggle = false
    // 사탕 "+XP" 순간 표시 (진화 없이 부분 진행일 때도 피드백)
    @State private var seenCandySeq = -1
    @State private var candyXPShown = false
    @State private var candyXPAmount = 0     // 표시 순간 캡처(consume 후에도 텍스트 유지)
    // 민트 사용 시 "반짝" 스파클 (성격 변경 피드백 — 텍스트 없이 짧은 이펙트)
    @State private var seenMintSeq = -1
    @State private var mintSparkle = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Hover tooltip for the growth bars: "X / Y · Z%". Used is clamped to total (egg usage can
    /// overshoot while a hatch retry is pending) and the percent floors, so 100% means done.
    nonisolated static func progressDetail(used: Int, total: Int) -> String {
        let used = min(used, total)
        let percent = total > 0 ? used * 100 / total : 0
        return "\(TokenFormatter.compact(used)) / \(TokenFormatter.compact(total)) · \(percent)%"
    }

    /// 부화 임박(90%+) — 알이 흔들리고 문구가 바뀐다.
    private var eggImminent: Bool { store.isEgg && store.eggProgress >= 0.9 }

    var body: some View {
        // Computed once per render and shared by the big sprite and the evolution line.
        let dexLinks = onOpenDexEntry == nil ? [:] : store.dexLinkTargets
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 12) {
                SpriteView(speciesID: store.currentSpeciesID, size: 76, bob: true, animated: true,
                           shiny: store.currentIsShiny, spriteStore: spriteStore, form: store.currentForm,
                           back: store.facesBack, evolution: store.lastEvolution)
                    .frame(width: 76, height: 76)
                    .background(Color.secondary.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .rotationEffect(.degrees(eggImminent && eggWiggle ? 5 : (eggImminent ? -5 : 0)))
                    .scaleEffect(celebScale)
                    .overlay(RoundedRectangle(cornerRadius: 12).fill(.white).opacity(flashOpacity))
                    .overlay(alignment: .topTrailing) {
                        if shinyBurst {
                            Text("✨").font(.system(size: 22))
                                .transition(.scale.combined(with: .opacity))
                                .offset(x: 6, y: -6)
                        }
                    }
                    .overlay(alignment: .top) {
                        if dittoBurst {
                            Text("🎭").font(.system(size: 26))
                                .transition(.scale.combined(with: .opacity))
                                .offset(y: -12)
                        }
                    }
                    .overlay(alignment: .top) {
                        if candyXPShown {
                            Text("+\(TokenFormatter.compact(candyXPAmount)) XP")
                                .font(.caption.weight(.bold)).foregroundStyle(.orange)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(.regularMaterial, in: Capsule())
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                                .offset(y: -16)
                        }
                    }
                    .overlay {
                        if mintSparkle {
                            ZStack {
                                Text("✨").font(.system(size: 22)).offset(x: -11, y: -9)
                                Text("✨").font(.system(size: 15)).offset(x: 13, y: 5)
                                Text("✨").font(.system(size: 12)).offset(x: 1, y: 13)
                            }
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    // Outermost, so the celebration overlays and animations above stay intact.
                    // An egg has no species (nil) and therefore no link.
                    .modifier(DexEntryLink(
                        target: store.currentSpeciesID.flatMap { dexLinks[$0] },
                        hint: store.l.dexOpenEntryHint, accessibilityName: store.displayName,
                        cornerRadius: 12, open: onOpenDexEntry))
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(store.displayName).font(.callout.weight(.semibold))
                        if store.currentIsShiny { Text("✨").font(.system(size: 11)) }
                        if let r = store.rarity {
                            Badge(store.l.rarityLabel(r).uppercased(), tint: .rarity(r))
                        }
                    }
                    if store.hasActive, let id = store.currentSpeciesID, let details = store.pokemonDetailsByID[id] {
                        TypeBadges(types: details.types, language: store.language)
                        if !PokemonForm.isDefault(store.currentForm, speciesID: id) {
                            Text(store.l.defaultFormDataNote)
                                .font(.caption2).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if store.hasActive {
                        // 단계 + 성격(부화 시 확정된 개체 아이덴티티)
                        let nature = store.currentNature.map { " · \($0.name(store.language))" } ?? ""
                        HStack(spacing: 5) {
                            Text(store.stageText + nature).font(.caption2).foregroundStyle(.secondary)
                            if let multiplier = store.growthMultiplier {
                                Badge(store.l.growthBoost(multiplier), tint: .orange, style: .tinted)
                                    .fixedSize()
                            }
                        }
                        LabeledProgressBar(value: store.progress,
                                           label: Self.progressDetail(used: store.state.active?.usedAtStage ?? 0,
                                                                      total: store.threshold))
                        if store.tokensToNext > 0 {
                            let amount = TokenFormatter.compact(store.tokensToNext)
                            Text(store.isFinalStage ? store.l.toGraduation(amount) : store.l.toNextEvolution(amount))
                                .font(.caption2).foregroundStyle(.tertiary)
                        }
                    } else {
                        // 알 인큐베이션 — 부화까지 진행 (임박 시 문구·색 전환)
                        HStack(spacing: 6) {
                            Text(eggImminent ? store.l.eggImminent : store.l.eggIncubating)
                                .font(.caption2)
                                .foregroundStyle(eggImminent ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                            // 등급 보증 알이면 무엇을 품고 있는지 — 도감 칩과 같은 라벨·색.
                            // 알 스프라이트는 한 장뿐이라 등급 구분은 이 배지가 유일한 신호다.
                            if let guarantee = store.eggGuarantee {
                                Badge(store.l.eggGuaranteeHint(guarantee), tint: .rarity(guarantee))
                            }
                        }
                        LabeledProgressBar(value: store.eggProgress,
                                           label: Self.progressDetail(used: store.state.eggUsage,
                                                                      total: store.eggHatchThreshold))
                        if store.isEgg, store.isHatchRetryDelayed {
                            Text(store.l.eggHatchDelayed)
                                .font(.caption2)
                                .foregroundStyle(.orange)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text(store.l.eggToHatch(TokenFormatter.compact(store.eggTokensToHatch)))
                                .font(.caption2).foregroundStyle(.tertiary)
                        }
                        // 첫 실행(적립 0) — 정적 알 앞에서 "고장났나" 오해 방지용 한 줄 안내
                        if !store.eggStarted {
                            Text(store.l.eggFirstRunHint(TokenFormatter.compact(store.eggHatchThreshold)))
                                .font(.caption2).foregroundStyle(.tertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Text(statusLine).font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
            }
            if store.hasActive, !store.lineNodes.isEmpty {
                // 폭을 안 주면 분기 라인(이브이)이 넘쳐 팝오버 콘텐츠 전체가 좌우로 잘린다.
                EvoLineView(nodes: store.lineNodes, mysteryLabel: store.l.unknownNextEvolution,
                            language: store.language, shiny: store.currentIsShiny,
                            maxWidth: PopoverMetrics.scrollContentWidth, form: store.currentForm,
                            dexLinks: dexLinks, onOpenDexEntry: onOpenDexEntry, spriteStore: spriteStore)
            }
            if let g = store.justGraduated {
                Text(store.l.graduated(g))
                    .font(.caption2).foregroundStyle(.orange)
            }
        }
        // Types come from PokéAPI details; cached after the first fetch. Same ID as the sprite,
        // so a disguised Ditto shows its disguise's types.
        .task(id: store.currentSpeciesID) {
            if store.hasActive, let id = store.currentSpeciesID { await store.loadPokemonDetails(speciesID: id) }
        }
        .onAppear {
            playCelebrationIfNeeded()
            showCandyXPIfNeeded()
            showMintIfNeeded()
            syncEggWiggle()
        }
        .onChange(of: store.celebrationSeq) { playCelebrationIfNeeded(live: true) }
        .onChange(of: store.candyFeedbackSeq) { showCandyXPIfNeeded() }
        .onChange(of: store.mintFeedbackSeq) { showMintIfNeeded() }
        .onChange(of: eggImminent) { syncEggWiggle() }
        .task(id: store.currentForm) { await store.loadActiveFormNames() }   // The title names the form.
    }

    /// 부화/진화 연출 1회 재생 — 흰 플래시 페이드아웃 + 스프링 팝. shiny 부화는 ✨ 버스트 추가.
    /// `live`: the event happened while this header was on screen. A live evolution is shown by the
    /// sprite's own old ⇄ new silhouette sequence, so the flash and pop are skipped for it.
    private func playCelebrationIfNeeded(live: Bool = false) {
        guard let c = store.celebration, store.celebrationSeq != seenSeq else { return }
        seenSeq = store.celebrationSeq
        store.consumeCelebration()
        if Self.spriteShowsEvolution(c, live: live, reduceMotion: reduceMotion) { return }
        flashOpacity = 0.85
        celebScale = 0.6
        withAnimation(.easeOut(duration: 0.8)) { flashOpacity = 0 }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { celebScale = 1 }
        if case .hatch(shiny: true) = c {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.3)) { shinyBurst = true }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 2_600_000_000)
                withAnimation(.easeOut(duration: 0.5)) { shinyBurst = false }
            }
        }
        // 메타몽 리빌 — 위장체→메타몽 스프라이트 교체를 플래시가 덮고, 🎭 버스트(이로치면 ✨ 동반).
        if case .dittoReveal(let shiny) = c {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.25)) { dittoBurst = true }
            if shiny {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.45)) { shinyBurst = true }
            }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 2_600_000_000)
                withAnimation(.easeOut(duration: 0.5)) { dittoBurst = false; shinyBurst = false }
            }
        }
    }

    /// Whether the sprite plays this celebration itself (`SpriteView.playsEvolution`). Pure, for tests.
    nonisolated static func spriteShowsEvolution(_ c: CompanionStore.Celebration, live: Bool,
                                                 reduceMotion: Bool) -> Bool {
        c == .evolve && live && !reduceMotion
    }

    /// 사탕 사용 "+XP" 1회 표시. store 를 consume 해 1회성 보장 — 다른 탭 갔다 홈 재진입해
    /// CompanionHeader 가 재마운트(@State 초기화)돼도 다시 뜨지 않는다(회귀 수정).
    private func showCandyXPIfNeeded() {
        guard store.candyFeedbackAmount > 0, store.candyFeedbackSeq != seenCandySeq else { return }
        seenCandySeq = store.candyFeedbackSeq
        candyXPAmount = store.candyFeedbackAmount
        store.consumeCandyFeedback()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { candyXPShown = true }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_300_000_000)
            withAnimation(.easeOut(duration: 0.4)) { candyXPShown = false }
        }
    }

    /// 민트 사용 "반짝" 스파클 1회 재생 — 사탕과 동일 1회성 계약(consume 로 재마운트 재생 방지). 텍스트 없음.
    private func showMintIfNeeded() {
        guard store.mintFeedbackNature != nil, store.mintFeedbackSeq != seenMintSeq else { return }
        seenMintSeq = store.mintFeedbackSeq
        store.consumeMintFeedback()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { mintSparkle = true }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            withAnimation(.easeOut(duration: 0.4)) { mintSparkle = false }
        }
    }

    private func syncEggWiggle() {
        if eggImminent {
            withAnimation(.easeInOut(duration: 0.35).repeatForever(autoreverses: true)) { eggWiggle = true }
        } else {
            withAnimation(.default) { eggWiggle = false }
        }
    }

    private var statusLine: String {
        let l = store.l
        switch store.displayState {
        case .egg:     return l.statusEgg
        case .idle:    return l.statusIdle
        case .working: return l.statusWorking
        case .focus:   return l.statusFocus
        case .tired:   return l.statusTired
        case .sleep:   return l.statusSleep
        case .sulk:    return l.statusSulk
        case .levelUp: return store.justEvolvedTo.map { l.statusEvolved($0) } ?? l.statusGrew
        }
    }
}

/// 희귀도 1종 캡슐 — 색 점 + 라벨 + 개수. 선택 시 원색 링 + 체크마크로 강조.
/// (solid 채움 대신 링+체크 — green/orange 위 흰 텍스트 대비 문제 회피 + 라이트/다크 양쪽 가독.
///  텍스트는 .primary 라 모드 자동 적응, 색 정체성은 점·링·체크로 유지 → 엔트리 배지와 안 어긋남.)
/// 0이면 흐리게(필터 불가).
@MainActor
struct RarityTally: View {
    let label: String
    let count: Int
    let color: Color
    var isSelected: Bool = false      // 이 희귀도로 필터 활성 → 원색 링 + 체크
    var body: some View {
        HStack(spacing: 3) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label).font(.system(size: 11, weight: isSelected ? .semibold : .medium))
            Text("\(count)").font(.system(size: 11, weight: .bold))
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .bold)).foregroundStyle(color)
            }
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 6).padding(.vertical, 2)
        .background(color.opacity(isSelected ? 0.22 : 0.12))
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(isSelected ? color : color.opacity(0.35),
                                        lineWidth: isSelected ? 1.5 : 0.5))
        .opacity(count == 0 ? 0.4 : 1)
    }
}

/// 세대(지역)별 도감 진행 캡슐 — "관동 87/151". 완성 시 🏅, 이로치 완성 시 ✨ 를 덧붙인다.
/// 희귀도 캡슐(RarityTally)과 같은 시각 언어를 쓰되 색 대신 완성 상태로 강조한다.
@MainActor
struct RegionTally: View {
    let label: String
    let completion: DexCompletion
    var isSelected: Bool = false
    private var accent: Color { completion.isComplete ? .green : .secondary }
    var body: some View {
        HStack(spacing: 3) {
            if completion.isShinyComplete {
                Text("✨").font(.system(size: 10))
            } else if completion.isComplete {
                Text("🏅").font(.system(size: 10))
            }
            Text(label).font(.system(size: 11, weight: isSelected ? .semibold : .medium))
            Text("\(completion.owned)/\(completion.total)")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(completion.isComplete ? accent : .secondary)
            if isSelected {
                Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(accent)
            }
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 6).padding(.vertical, 2)
        .background(accent.opacity(isSelected ? 0.22 : (completion.isComplete ? 0.14 : 0.08)))
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(isSelected ? accent : accent.opacity(0.35),
                                        lineWidth: isSelected ? 1.5 : 0.5))
        .opacity(completion.owned == 0 ? 0.5 : 1)
    }
}

/// 헤더의 완성 메달 — 전국·안농 등 획득한 배지를 이모지 캡슐로 보여준다(순수 장식).
@MainActor
struct DexBadgeMedal: View {
    let emoji: String
    let help: String
    var body: some View {
        Text(emoji)
            .font(.system(size: 12))
            .padding(.horizontal, 5).padding(.vertical, 2)
            .background(Color.yellow.opacity(0.14))
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(Color.yellow.opacity(0.5), lineWidth: 0.5))
            .help(help)
    }
}

/// 포획 로그 요약 헤더 — 총 개체 수 + 희귀도별 개체 수 캡슐.
/// 개수 단위가 개체(store.dexCount)라 종 단위인 도감 헤더와 공유하지 않는다.
@MainActor
struct DexSummaryHeader: View {
    let store: CompanionStore
    let selected: Rarity?                  // nil = 필터 없음(전체)
    let onSelect: (Rarity) -> Void         // 캡슐 탭 → 토글
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(store.l.catchLogTitle).font(.callout.weight(.semibold))
                Text(store.l.dexTotal(store.dexEntries.count))
                    .font(.caption).foregroundStyle(.secondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(rarityDisplayOrder, id: \.self) { r in
                        let count = store.dexCount(r)
                        Button { onSelect(r) } label: {
                            RarityTally(
                                label: store.l.rarityLabel(r), count: count, color: rarityColor(r),
                                isSelected: selected == r)
                        }
                        .buttonStyle(.plain)
                        .disabled(count == 0)          // 0마리 희귀도는 필터 불가
                        .help(store.l.dexFilterHint)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// 컬렉션 탭 — 도감과 포획 로그를 하위 세그먼트로 전환한다.
///
/// 두 화면은 같은 데이터를 다른 축으로 본다:
///  - **도감**: 종 1개 = 1칸. 안농의 28개 글자는 상세 화면에서 모아 본다.
///  - **로그**: 개체 1마리 = 1행. 같은 라인이 여러 행으로 나오는 게 정상 — 성격·획득 시각처럼
///    개체에 딸린 정보는 여기에만 있다.
/// 상위 탭(PopoverTab)은 그대로 4개 — 세그먼트 폭(332/2)이 넉넉해 탭바를 늘릴 필요가 없다.
@MainActor
struct CollectionView: View {
    let store: CompanionStore
    let navigation: PopoverNavigation
    @State private var selectedRarity: Rarity?
    @State private var selectedRegion: PokedexRegion?
    @State private var searchText = ""
    @State private var shinyOnly = false
    @State private var dexSort: CompanionStore.DexSortOption = .numberAsc
    @State private var logSort: CompanionStore.CatchLogSortOption = .recentFirst
    /// The species whose detail page was just closed. The detail page replaces the grid, so Back
    /// rebuilds it; this makes it reopen on that species' page instead of page 1. Used once, and set
    /// only when Back lands on the grid: the grid's appearance is what clears it.
    @State private var dexReturnAnchor: String?
    /// Same for the catch log: the row (`DexEntry.id`) that opened the detail page, scrolled back
    /// into view when Back rebuilds the log. Used once.
    @State private var logReturnAnchor: String?

    /// 도감·로그 공통 높이 — 상점·가방과 같은 520. 세그먼트를 전환할 때도, 탭을 넘나들 때도
    /// 팝오버가 리사이즈되지 않는다.
    private static let contentHeight: CGFloat = 520

    private var visibleEntries: [DexEntry] {
        store.filteredDexEntries(
            query: searchText,
            rarity: selectedRarity,
            shinyOnly: shinyOnly,
            sort: logSort
        )
    }

    private var isCustomSortActive: Bool {
        navigation.showingCollectionLog ? logSort != .recentFirst : dexSort != .numberAsc
    }

    private func resetFilters() {
        searchText = ""
        shinyOnly = false
        selectedRarity = nil
        selectedRegion = nil
        dexSort = .numberAsc
        logSort = .recentFirst
    }

    var body: some View {
        @Bindable var nav = navigation
        if store.dexEntries.isEmpty {
            emptyState
        } else if let id = nav.dexDetailCollectionID,
                  let species = store.dexSpecies.first(where: { $0.collectionID == id }) {
            PokemonDetailView(store: store, species: species) {
                // Back to the log would leave it for the next switch to the grid.
                if !nav.showingCollectionLog { dexReturnAnchor = id }
                nav.dexDetailCollectionID = nil
            }
                .id(species.collectionID)
                .frame(height: Self.contentHeight)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Picker("", selection: $nav.showingCollectionLog) {
                    Text(store.l.dexTitle).tag(false)
                    Text(store.l.catchLogTitle).tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fitsPopoverColumn()

                filterToolbar

                if nav.showingCollectionLog {
                    catchLog
                } else {
                    DexGridView(
                        store: store,
                        searchText: searchText,
                        shinyOnly: shinyOnly,
                        sortOption: dexSort,
                        selectedRarity: $selectedRarity,
                        selectedRegion: $selectedRegion,
                        returnAnchor: dexReturnAnchor,
                        onSelectSpecies: { sp in nav.dexDetailCollectionID = sp.collectionID },
                        onResetFilters: resetFilters
                    )
                    // The grid kept its own copy of the anchor; a later rebuild (segment switch) starts on page 1.
                    .onAppear { dexReturnAnchor = nil }
                }
            }
            .frame(height: Self.contentHeight)
            // Switching segment drops the open detail page — `PopoverNavigation.showingCollectionLog`.
        }
    }

    private var filterToolbar: some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 13))
                TextField(store.l.dexSearchPlaceholder, text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .font(.system(size: 13))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(store.l.clearFilters)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(Color(nsColor: .controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 0.5)
            )

            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    shinyOnly.toggle()
                }
            } label: {
                Image(systemName: shinyOnly ? "sparkles" : "sparkle")
                    .font(.system(size: 13, weight: shinyOnly ? .bold : .regular))
                    .foregroundStyle(shinyOnly ? Color.yellow : Color.secondary)
                    .frame(width: 16, height: 16)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(shinyOnly ? Color.yellow.opacity(0.18) : Color(nsColor: .controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(shinyOnly ? Color.yellow.opacity(0.6) : Color.secondary.opacity(0.2), lineWidth: 0.5)
                    )
            }
            .buttonStyle(.plain)
            .help(store.l.filterShinyOnly)
            .accessibilityLabel(store.l.filterShinyOnly)

            Menu {
                if navigation.showingCollectionLog {
                    ForEach(CompanionStore.CatchLogSortOption.allCases) { option in
                        Button {
                            logSort = option
                        } label: {
                            HStack {
                                Text(store.l.label(for: option))
                                if logSort == option {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } else {
                    ForEach(CompanionStore.DexSortOption.allCases) { option in
                        Button {
                            dexSort = option
                        } label: {
                            HStack {
                                Text(store.l.label(for: option))
                                if dexSort == option {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 13))
                    .foregroundStyle(isCustomSortActive ? Color.accentColor : Color.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(isCustomSortActive ? Color.accentColor.opacity(0.12) : Color(nsColor: .controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(isCustomSortActive ? Color.accentColor.opacity(0.5) : Color.secondary.opacity(0.2), lineWidth: 0.5)
                    )
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help(store.l.sortTitle)
            .accessibilityLabel(store.l.sortTitle)
        }
    }

    /// 포획 로그 — 개체 단위 기록. 필터(요약 헤더)는 고정, 목록만 스크롤한다
    private var catchLog: some View {
        let dexLinks = store.dexLinkTargets   // once for all rows, not per row
        return VStack(alignment: .leading, spacing: 6) {
            DexSummaryHeader(store: store, selected: selectedRarity) { r in
                withAnimation(.easeInOut(duration: 0.15)) {
                    selectedRarity = (selectedRarity == r) ? nil : r
                }
            }
            if visibleEntries.isEmpty {
                emptySearchResults
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 8) {
                            Color.clear.frame(height: 0).id("dexTop")
                            ForEach(visibleEntries) { entry in
                                // Keeps the segment, so Back from the detail page returns to the log.
                                DexEntryRow(store: store, entry: entry, dexLinks: dexLinks) {
                                    logReturnAnchor = entry.id
                                    navigation.dexDetailCollectionID = $0
                                }
                            }
                        }
                        .reservesScrollerLane()
                    }
                    .frame(maxHeight: .infinity)
                    .task {
                        guard let anchor = logReturnAnchor else { return }
                        logReturnAnchor = nil
                        // The first scroll is placed with estimated heights for the lazy rows. The
                        // rows it reveals are measured afterwards and push the target off its spot
                        // (a row short on CI), so scroll again once they have been laid out.
                        proxy.scrollTo(anchor, anchor: .center)
                        try? await Task.sleep(for: .milliseconds(50))
                        proxy.scrollTo(anchor, anchor: .center)
                    }
                    // 필터·검색·정렬 변경 시 새 결과를 처음부터 보여준다.
                    .onChange(of: selectedRarity) {
                        withAnimation(.easeInOut(duration: 0.2)) { proxy.scrollTo("dexTop", anchor: .top) }
                    }
                    .onChange(of: searchText) {
                        withAnimation(.easeInOut(duration: 0.2)) { proxy.scrollTo("dexTop", anchor: .top) }
                    }
                    .onChange(of: shinyOnly) {
                        withAnimation(.easeInOut(duration: 0.2)) { proxy.scrollTo("dexTop", anchor: .top) }
                    }
                    .onChange(of: logSort) {
                        withAnimation(.easeInOut(duration: 0.2)) { proxy.scrollTo("dexTop", anchor: .top) }
                    }
                }
            }
        }
    }

    private var emptySearchResults: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 24))
                .foregroundStyle(.tertiary)
            Text(store.l.noSearchResults)
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)
            Button(store.l.clearFilters) {
                withAnimation(.easeInOut(duration: 0.15)) {
                    resetFilters()
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// 빈 도감 — 안내 마스코트(피카츄, PokéAPI) + 포켓몬을 모으라는 문구.
    private var emptyState: some View {
        VStack(spacing: 10) {
            SpriteView(speciesID: 25, size: 96, animated: true)
            Text(store.l.dexEmptyTitle).font(.callout.weight(.semibold))
            Text(store.l.dexEmptyHint)
                .font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }
}

/// 도감 하단의 대표 설정 액션. 문구는 툴팁·접근성에 유지하되 시각적으로는 아이콘만 써서,
/// 긴 en/es 문구가 선택한 종의 이름·희귀도를 밀어내지 않게 한다.
@MainActor
struct RepresentativeFooterButton: View {
    let localization: L
    let isRepresentative: Bool
    let action: () -> Void

    private var title: String {
        isRepresentative ? localization.representativeFollowCurrent : localization.representativeSet
    }

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: isRepresentative ? "arrow.triangle.2.circlepath" : "star")
        }
        .labelStyle(.iconOnly)
        .help(title)
        .accessibilityLabel(title)
        .buttonStyle(.bordered)
        .controlSize(.mini)
        .fixedSize()
    }
}

/// 도감 페이지 셰브론. `.plain` 버튼은 라벨 프레임만 클릭되는데 13pt 셰브론은 약 7×12pt 라
/// 클릭이 자주 빗나갔다(#379). 글리프는 그대로 두고 히트 영역만 `hitSize` 정사각형으로 넓힌다.
/// 푸터는 18pt 높이로 고정돼 있어 넘치는 부분은 레이아웃을 밀지 않고 위아래로 겹친다.
@MainActor
struct DexPageButton: View {
    static let hitSize: CGFloat = 28
    /// 13pt 셰브론 글리프(약 7pt 폭) 양옆에 생기는 히트 영역 여백.
    static let edgeInset: CGFloat = 10

    let forward: Bool
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: forward ? "chevron.right" : "chevron.left")
                .frame(width: Self.hitSize, height: Self.hitSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Turns scroll-wheel / trackpad events into single page steps for the Dex grid.
/// `scrollingDeltaY` already reflects the natural-scrolling setting, so a negative delta always
/// means "move the content up" (reveal what comes next), exactly like a list would.
struct DexScrollPager {
    /// Accumulated trackpad distance (pt) before a gesture flips the page.
    static let preciseThreshold: CGFloat = 24

    private var accumulated: CGFloat = 0
    private var firedThisGesture = false

    /// +1 = next page, -1 = previous page, 0 = no change.
    mutating func step(deltaY: CGFloat, precise: Bool,
                       phase: NSEvent.Phase, momentumPhase: NSEvent.Phase) -> Int {
        // Wheel notch: one event per notch, one page per notch.
        guard precise else { return Self.direction(deltaY) }
        // The momentum tail belongs to a gesture that has already paged.
        guard momentumPhase.isEmpty else { return 0 }
        if phase.contains(.began) || phase.contains(.mayBegin) {
            accumulated = 0
            firedThisGesture = false
        }
        if phase.contains(.ended) || phase.contains(.cancelled) {
            accumulated = 0
            firedThisGesture = false
            return 0
        }
        guard !firedThisGesture else { return 0 }
        accumulated += deltaY
        guard abs(accumulated) >= Self.preciseThreshold else { return 0 }
        let result = Self.direction(accumulated)
        accumulated = 0
        // Phase-less precise devices have no gesture boundary, so only latch real gestures.
        firedThisGesture = !phase.isEmpty
        return result
    }

    static func pageAfterScroll(current: Int, pageCount: Int, step: Int) -> Int {
        min(max(0, current + step), max(0, pageCount - 1))
    }

    /// The page that shows `id` — where Back from a detail page lands. 0 when `id` is nil or
    /// filtered out, the same page a fresh grid opens on.
    static func page(containing id: String?, in ids: [String], pageSize: Int) -> Int {
        guard let id, let index = ids.firstIndex(of: id) else { return 0 }
        return index / pageSize
    }

    private static func direction(_ deltaY: CGFloat) -> Int {
        deltaY < 0 ? 1 : (deltaY > 0 ? -1 : 0)
    }
}

/// Background view that feeds scroll events over its bounds to `onStep`. A local monitor (not a
/// `scrollWheel(with:)` override) keeps clicks and hover on the cells above it untouched.
private struct ScrollWheelPager: NSViewRepresentable {
    let onStep: (Int) -> Void

    func makeNSView(context: Context) -> PagerView { PagerView() }
    func updateNSView(_ view: PagerView, context: Context) { view.onStep = onStep }

    final class PagerView: NSView {
        var onStep: ((Int) -> Void)?
        private var pager = DexScrollPager()
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor); self.monitor = nil }
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, let window = self.window, event.window === window,
                      self.bounds.contains(self.convert(event.locationInWindow, from: nil))
                else { return event }
                let step = self.pager.step(deltaY: event.scrollingDeltaY,
                                           precise: event.hasPreciseScrollingDeltas,
                                           phase: event.phase, momentumPhase: event.momentumPhase)
                if step != 0 { self.onStep?(step) }
                return nil
            }
        }
    }
}

/// 도감 — 보유 종만 도감 번호순으로, 한 페이지 16칸(4열×4행) 고정 격자.
@MainActor
private struct DexGridView: View {
    let store: CompanionStore
    let searchText: String
    let shinyOnly: Bool
    let sortOption: CompanionStore.DexSortOption
    @Binding var selectedRarity: Rarity?
    @Binding var selectedRegion: PokedexRegion?
    let onSelectSpecies: (CompanionStore.DexSpecies) -> Void
    let onResetFilters: () -> Void

    /// nil = the page that shows `returnAnchor` (Back from a detail page). Paging or filtering sets it.
    @State private var page: Int?
    /// The species whose detail page was just closed. Only picks the page; nothing is selected.
    /// State, not a `let`: the parent clears its copy once the grid appears, which must not move the page.
    @State private var returnAnchor: String?
    /// 선택한 칸 — 하단 줄에 희귀도를 띄우고, 이로치를 잡은 종이면 스프라이트를 그 색으로 바꾼다.
    @State private var selectedID: String?

    private static let columns = 4
    private static let rows = 4
    private static let pageSize = columns * rows      // 16
    private static let spacing: CGFloat = 4

    /// `returnAnchor` = the species whose detail page was just closed. The grid opens on its page,
    /// set here rather than in `onAppear`, which would flash page 1 for a frame first.
    init(store: CompanionStore, searchText: String, shinyOnly: Bool,
         sortOption: CompanionStore.DexSortOption, selectedRarity: Binding<Rarity?>,
         selectedRegion: Binding<PokedexRegion?>,
         returnAnchor: String?,
         onSelectSpecies: @escaping (CompanionStore.DexSpecies) -> Void,
         onResetFilters: @escaping () -> Void) {
        self.store = store
        self.searchText = searchText
        self.shinyOnly = shinyOnly
        self.sortOption = sortOption
        _selectedRarity = selectedRarity
        _selectedRegion = selectedRegion
        self.onSelectSpecies = onSelectSpecies
        self.onResetFilters = onResetFilters
        _returnAnchor = State(initialValue: returnAnchor)
    }

    var body: some View {
        let all = store.dexSpecies
        let visible = store.filteredDexSpecies(
            query: searchText,
            rarity: selectedRarity,
            shinyOnly: shinyOnly,
            region: selectedRegion,
            sort: sortOption
        )
        let pageCount = max(1, (visible.count + Self.pageSize - 1) / Self.pageSize)
        let current = min(page ?? DexScrollPager.page(containing: returnAnchor, in: visible.map(\.collectionID),
                                                      pageSize: Self.pageSize),
                          pageCount - 1)
        let slice = Array(visible.dropFirst(current * Self.pageSize).prefix(Self.pageSize))

        VStack(alignment: .leading, spacing: 6) {
            header(all)
            if visible.isEmpty {
                emptySearchResults
            } else {
                grid(slice)
                    .background(ScrollWheelPager { step in
                        let next = DexScrollPager.pageAfterScroll(current: current, pageCount: pageCount, step: step)
                        if next != current { page = next; selectedID = nil }
                    })
                footer(slice, current: current, pageCount: pageCount)
            }
        }
        .onChange(of: searchText) { page = 0; selectedID = nil }
        .onChange(of: shinyOnly) { page = 0; selectedID = nil }
        .onChange(of: sortOption) { page = 0; selectedID = nil }
        .onChange(of: selectedRarity) { page = 0; selectedID = nil }
        .onChange(of: selectedRegion) { page = 0; selectedID = nil }
        .task { await store.backfillMissingDexNames() }
    }

    private var emptySearchResults: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 24))
                .foregroundStyle(.tertiary)
            Text(store.l.noSearchResults)
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)
            Button(store.l.clearFilters) {
                withAnimation(.easeInOut(duration: 0.15)) {
                    onResetFilters()
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func header(_ all: [CompanionStore.DexSpecies]) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(store.l.dexTitle).font(.callout.weight(.semibold))
                Text(store.l.dexSpeciesTotal(all.count)).font(.caption).foregroundStyle(.secondary)
                Spacer(minLength: 4)
                earnedMedals
            }
            regionChips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(rarityDisplayOrder, id: \.self) { r in
                        let count = all.lazy.filter { $0.rarity == r }.count
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                selectedRarity = (selectedRarity == r) ? nil : r
                                page = 0
                                selectedID = nil
                            }
                        } label: {
                            RarityTally(label: store.l.rarityLabel(r), count: count,
                                        color: rarityColor(r), isSelected: selectedRarity == r)
                        }
                        .buttonStyle(.plain)
                        .disabled(count == 0)
                        .help(store.l.dexFilterHint)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// 세대(지역)별 진행 캡슐 — 탭하면 그 세대만 필터. 아직 한 마리도 없는 세대는 비활성.
    private var regionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(store.dexCompletions) { completion in
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            selectedRegion = (selectedRegion == completion.region) ? nil : completion.region
                            page = 0
                            selectedID = nil
                        }
                    } label: {
                        RegionTally(label: store.l.regionName(completion.region),
                                    completion: completion,
                                    isSelected: selectedRegion == completion.region)
                    }
                    .buttonStyle(.plain)
                    .disabled(completion.owned == 0)
                    .help(store.l.dexRegionProgressLabel(completion.region,
                                                         owned: completion.owned, total: completion.total))
                }
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// 전국·안농 등 획득한 완성 메달 줄. 하나도 없으면 공간을 차지하지 않는다.
    @ViewBuilder private var earnedMedals: some View {
        let badges = store.earnedDexBadges.filter {
            // 지역 메달은 지역 캡슐에서 이미 드러나므로 전국·안농 티어만 헤더에 모은다.
            switch $0 { case .region, .regionShiny: return false; default: return true }
        }
        if !badges.isEmpty {
            HStack(spacing: 3) {
                ForEach(badges, id: \.notificationKey) { badge in
                    DexBadgeMedal(emoji: medalEmoji(badge), help: store.l.dexBadgeLabel(badge))
                }
            }
        }
    }

    private func medalEmoji(_ badge: DexBadge) -> String {
        switch badge {
        case .region: return "🏅"
        case .regionShiny: return "✨"
        case .unown: return "🔤"
        case .national: return "🌍"
        case .nationalShiny: return "✨"
        }
    }

    private func grid(_ slice: [CompanionStore.DexSpecies]) -> some View {
        let formCounts = Dictionary(uniqueKeysWithValues: slice.lazy
            .filter { PokemonForm.hasForms(speciesID: $0.id) }
            .map { ($0.id, store.state.collectedForms(speciesID: $0.id).count) })
        return VStack(spacing: Self.spacing) {
            ForEach(0..<Self.rows, id: \.self) { row in
                HStack(spacing: Self.spacing) {
                    ForEach(0..<Self.columns, id: \.self) { col in
                        let i = row * Self.columns + col
                        if i < slice.count {
                            let sp = slice[i]
                            DexSpeciesCell(store: store, species: sp,
                                           isSelected: selectedID == sp.collectionID,
                                           isRepresentative: store.isRepresentative(sp),
                                           formCount: formCounts[sp.id]) {
                                selectedID = sp.collectionID
                                onSelectSpecies(sp)
                            }
                            .frame(maxWidth: .infinity)
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func footer(_ slice: [CompanionStore.DexSpecies],
                        current: Int, pageCount: Int) -> some View {
        HStack(spacing: 8) {
            if let sel = slice.first(where: { $0.collectionID == selectedID }) {
                // 칸은 번호·스프라이트·이름만 보여주므로 희귀도가 선택으로 얻는 정보다.
                Text("#\(sel.id) \(sel.name) · \(store.l.rarityLabel(sel.rarity))")
                    .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                if !PokemonForm.hasForms(speciesID: sel.id) {
                    let isRepresentative = store.isRepresentative(sel)
                    RepresentativeFooterButton(localization: store.l,
                                               isRepresentative: isRepresentative) {
                        _ = store.setRepresentativeSpeciesID(isRepresentative ? nil : sel.id)
                    }
                }
            }
            Spacer(minLength: 4)
            if pageCount > 1 {
                // 넓힌 히트 영역의 여백이 곧 셰브론↔숫자 간격이다. 바깥 음수 패딩으로 글리프를
                // 원래 자리(우측 끝)에 두고, 넘친 히트 영역은 팝오버 여백 쪽으로 뻗게 한다.
                HStack(spacing: 0) {
                    DexPageButton(forward: false, label: store.l.dexPagePrev) {
                        page = max(0, current - 1); selectedID = nil
                    }
                    .disabled(current == 0)
                    Text("\(current + 1) / \(pageCount)")
                        .font(.system(size: 12, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(store.l.dexPageLabel(current + 1, pageCount))
                    DexPageButton(forward: true, label: store.l.dexPageNext) {
                        page = min(pageCount - 1, current + 1); selectedID = nil
                    }
                    .disabled(current == pageCount - 1)
                }
                .padding(.horizontal, -DexPageButton.edgeInset)
            }
        }
        .font(.system(size: 13, weight: .semibold))
        .frame(height: 18)
    }
}

/// Scrollable species + individual page. A Pokédex species may aggregate several catches, so the
/// picker selects the exact persisted profile while the immutable PokéAPI section stays shared.
@MainActor
struct PokemonDetailView: View {
    let store: CompanionStore
    let species: CompanionStore.DexSpecies
    let onBack: () -> Void
    private let spriteStore: SpriteStore
    @State private var selectedInstanceID = ""
    @State private var selectedForm: PokemonForm?
    @State private var selectedShiny: Bool?

    init(store: CompanionStore, species: CompanionStore.DexSpecies,
         onBack: @escaping () -> Void, selectedShiny: Bool? = nil,
         spriteStore: SpriteStore = .shared) {
        self.store = store
        self.species = species
        self.onBack = onBack
        self.spriteStore = spriteStore
        _selectedShiny = State(initialValue: selectedShiny)
    }

    private var formSpecies: [CompanionStore.DexSpecies] {
        store.formSpecies(speciesID: species.id)
    }

    private var displayedSpecies: CompanionStore.DexSpecies {
        let forms = formSpecies
        return forms.first { $0.form == selectedForm }
            ?? forms.first { store.isRepresentative($0) }
            ?? forms.first ?? species
    }

    private var allIndividuals: [DexEntry] {
        store.pokemonIndividuals(speciesID: species.id, form: displayedSpecies.form)
    }
    private var displayedShiny: Bool {
        if let selectedShiny,
           selectedShiny ? displayedSpecies.isShiny : displayedSpecies.hasNormal { return selectedShiny }
        return allIndividuals.first?.isShiny ?? displayedSpecies.isShiny
    }
    private var individuals: [DexEntry] {
        allIndividuals.filter { $0.isShiny == displayedShiny }
    }
    private var individual: DexEntry? {
        individuals.first { $0.id == selectedInstanceID } ?? individuals.first
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button(action: onBack) {
                    Label(store.l.back, systemImage: "chevron.left")
                }
                .buttonStyle(.borderless)
                Spacer()
                Text("#\(species.id)").font(.callout).foregroundStyle(.secondary)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if PokemonForm.hasForms(speciesID: species.id) { formPicker }
                    if displayedSpecies.hasNormal && displayedSpecies.isShiny { appearancePicker }
                    identityHeader
                    if individuals.count > 1 { individualPicker }
                    if individuals.isEmpty {
                        Text(store.l.dexAppearancePreview).font(.callout).foregroundStyle(.secondary)
                    }
                    if let details = store.pokemonDetailsByID[species.id] {
                        if let individual, let profile = individual.profile {
                            individualSection(entry: individual, profile: profile, details: details)
                        } else {
                            baseStatsSection(details)
                        }
                        speciesSection(details)
                        movesSection(details)
                    } else if store.failedPokemonDetailIDs.contains(species.id) {
                        VStack(spacing: 8) {
                            Text(store.l.pokemonDetailsUnavailable).foregroundStyle(.secondary)
                            Button(store.l.retry) { Task { await store.loadPokemonDetails(speciesID: species.id) } }
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 24)
                    } else {
                        HStack { Spacer(); ProgressView(); Text(store.l.loadingPokemonDetails); Spacer() }
                            .foregroundStyle(.secondary).padding(.vertical, 30)
                    }
                }
                .padding(.bottom, 8)
                .reservesScrollerLane()
            }
        }
        .task {
            if selectedForm == nil { selectedForm = displayedSpecies.form }
            if selectedInstanceID.isEmpty { selectedInstanceID = individuals.first?.id ?? "" }
            await store.loadPokemonDetails(speciesID: species.id)
        }
    }

    /// Unown's 28 letters fill seven columns; named forms get wider cells for their labels.
    static func formPickerColumns(formCount: Int) -> Int {
        formCount > 8 ? (formCount > 20 ? 7 : 6) : min(formCount, 4)
    }

    private var formPicker: some View {
        let forms = formSpecies
        let allForms = PokemonForm.forms(speciesID: species.id)
        let selected = displayedSpecies.form
        let columns = Self.formPickerColumns(formCount: allForms.count)
        return VStack(alignment: .leading, spacing: 6) {
            Text(store.l.formsCollected(forms.count, of: allForms.count)).font(.callout.weight(.semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: columns), spacing: 4) {
                ForEach(allForms, id: \.self) { form in
                    let owned = forms.first { $0.form == form }
                    let label = PokemonForm.label(speciesID: species.id, form: form, language: store.language) ?? ""
                    Button {
                        selectedForm = form
                        selectedInstanceID = ""
                        selectedShiny = nil
                    } label: {
                        VStack(spacing: 0) {
                            SpriteView(speciesID: species.id, size: 36,
                                       shiny: owned?.isShiny == true, form: form)
                                .frame(width: 36, height: 36)
                                .overlay(alignment: .topTrailing) {
                                    if owned?.isShiny == true { Text("✨").font(.system(size: 11)) }
                                }
                            // Wide grids hold short labels (letters, types); longer names wrap on two lines.
                            Text(label).font(.system(size: 11, weight: .semibold))
                                .multilineTextAlignment(.center)
                                .lineLimit(columns > 4 ? 1 : 2, reservesSpace: columns <= 4)
                                .minimumScaleFactor(0.6)
                                .padding(.horizontal, 2)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 3)
                        .opacity(owned == nil ? 0.25 : 1)
                        .background(owned.map { store.isRepresentative($0) } == true
                                    ? Color.accentColor.opacity(0.16) : Color.secondary.opacity(0.06),
                                    in: RoundedRectangle(cornerRadius: 6))
                        .overlay {
                            if selected == form {
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(Color.accentColor, lineWidth: 1.5)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(owned == nil)
                    .accessibilityLabel("\(species.name) [\(label)]")
                    .accessibilityValue(owned == nil ? store.l.formNotCollected
                                        : (owned?.isShiny == true ? store.l.dexShinyLabel : ""))
                    .accessibilityAddTraits(selected == form ? .isSelected : [])
                }
            }
        }
        .task(id: species.id) { await store.loadFormNames(PokemonForm.nameResources(speciesID: species.id)) }
    }

    private var identityHeader: some View {
        let species = displayedSpecies
        return HStack(spacing: 14) {
            SpriteView(speciesID: species.id, size: 104, animated: true,
                       shiny: displayedShiny, spriteStore: spriteStore, form: species.form)
                .frame(width: 104, height: 104)
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    Text(species.name).font(.title3.weight(.bold))
                    Spacer(minLength: 8)
                    Text(store.l.rarityLabel(species.rarity))
                        .font(.callout.weight(.semibold)).foregroundStyle(.secondary)
                }
                if let details = store.pokemonDetailsByID[species.id] {
                    TypeBadges(types: details.types, language: store.language, size: 11,
                               horizontalPadding: 7, verticalPadding: 2)
                    if !PokemonForm.isDefault(species.form, speciesID: species.id) {
                        Text(store.l.defaultFormDataNote)
                            .font(.caption2).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if displayedShiny { Text("✨ \(store.l.dexShinyLabel)").font(.callout) }
                if let individual, store.isActiveDexEntry(individual) { Text(store.l.dexRaising).font(.callout).foregroundStyle(Color.accentColor) }
                let isRepresentative = store.isRepresentative(species)
                RepresentativeFooterButton(localization: store.l,
                                           isRepresentative: isRepresentative) {
                    _ = store.setRepresentativeSpeciesID(isRepresentative ? nil : species.id,
                                                         form: species.form)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var appearancePicker: some View {
        Picker(store.l.dexAppearance, selection: Binding(
            get: { displayedShiny }, set: { selectedShiny = $0; selectedInstanceID = "" })) {
            Text(store.l.dexNormalLabel).tag(false)
            Text("✨ \(store.l.dexShinyLabel)").tag(true)
        }
        .pickerStyle(.segmented)
    }

    private var individualPicker: some View {
        Picker(store.l.pokemonIndividual, selection: Binding(
            get: { individual?.id ?? "" }, set: { selectedInstanceID = $0 })) {
            ForEach(Array(individuals.enumerated()), id: \.element.id) { index, entry in
                Text(individualLabel(entry, index: index)).tag(entry.id)
            }
        }
        .pickerStyle(.menu)
    }

    private func individualLabel(_ entry: DexEntry, index: Int) -> String {
        let appearance = entry.isShiny ? "✨ \(store.l.dexShinyLabel)" : store.l.dexNormalLabel
        let date = entry.caughtAt.map {
            $0.formatted(Date.FormatStyle(date: .numeric, time: .omitted)
                .locale(Locale(identifier: store.language.rawValue)))
        } ?? (store.isActiveDexEntry(entry) ? store.l.dexRaising : "—")
        return "#\(index + 1) · \(appearance) · Lv. \(entry.profile?.level ?? 5) · \(date)"
    }

    private func individualSection(entry: DexEntry, profile: PokemonProfile,
                                   details: PokemonDetails) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            detailTitle(store.l.pokemonIndividual)
            HStack(spacing: 12) {
                valuePair(store.l.level, "\(profile.level)")
                valuePair(store.l.gender, store.l.genderLabel(profile.gender))
                valuePair(store.l.nature, entry.nature?.name(store.language) ?? "—")
            }
            if let prayers = entry.prayers, prayers.count > 0 {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.l.prayerBornWith(prayers.count)).font(.callout)
                    Text(store.l.prayerReachedHeaven)
                        .font(.caption2).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(store.l.ability).font(.system(size: 11)).foregroundStyle(.secondary)
                if let name = profile.abilityName {
                    PokemonNameLabel(.ability, name, language: store.language,
                                     suffix: profile.abilityIsHidden ? " · " + store.l.hiddenAbility : "")
                        .font(.callout.weight(.semibold))
                } else {
                    Text("—").font(.callout.weight(.semibold))
                }
            }
            statsSection(PokemonStatCalculator.stats(details: details, profile: profile, nature: entry.nature))
            detailTitle(store.l.activeMoves)
            if profile.moves.isEmpty {
                Text(store.l.noLevelMoves).font(.callout).foregroundStyle(.secondary)
            } else {
                ForEach(profile.moves) { move in
                    HStack {
                        PokemonNameLabel(.move, move.name, language: store.language)
                        Spacer()
                        Text("Lv. \(move.learnedAtLevel)").foregroundStyle(.secondary)
                    }
                    .font(.callout)
                }
            }
        }
        .detailCard()
    }

    private func baseStatsSection(_ details: PokemonDetails) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            detailTitle(store.l.baseStats)
            ForEach(PokemonStatCalculator.order, id: \.self) { stat in
                if let value = details.baseStats[stat] {
                    statRow(name: stat, value: value, iv: nil, scaleMaximum: 300)
                }
            }
        }
        .detailCard()
    }

    private func statsSection(_ stats: [PokemonComputedStat]) -> some View {
        let scaleMaximum = PokemonStatCalculator.displayScaleMaximum(for: stats.map(\.value))
        return VStack(alignment: .leading, spacing: 5) {
            detailTitle(store.l.actualStats)
            ForEach(stats) { stat in
                statRow(name: stat.name, value: stat.value, iv: stat.iv, scaleMaximum: scaleMaximum)
            }
        }
    }

    private func statRow(name: String, value: Int, iv: Int?, scaleMaximum: Int) -> some View {
        HStack(spacing: 6) {
            Text(store.l.statLabel(name)).frame(width: 74, alignment: .leading)
            ProgressView(value: Double(value), total: Double(scaleMaximum)).tint(Color.accentColor)
            Text("\(value)").monospacedDigit().frame(width: 30, alignment: .trailing)
            if let iv { Text("IV \(iv)").foregroundStyle(.secondary).frame(width: 38, alignment: .trailing) }
        }
        .font(.system(size: 12))
    }

    private func speciesSection(_ details: PokemonDetails) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            detailTitle(store.l.speciesData)
            HStack(spacing: 14) {
                valuePair(store.l.height, String(format: "%.1f m", Double(details.height) / 10))
                valuePair(store.l.weight, String(format: "%.1f kg", Double(details.weight) / 10))
                valuePair(store.l.baseStatTotal, "\(details.baseStatTotal)")
            }
            detailTitle(store.l.possibleAbilities)
            PokemonNameLabel(items: details.abilities.map { option in
                PokemonNameItem(resource: .init(kind: .ability, name: option.name),
                                suffix: option.isHidden ? " (\(store.l.hidden))" : "")
            }, language: store.language)
            .font(.callout).foregroundStyle(.secondary)
        }
        .detailCard()
    }

    private func movesSection(_ details: PokemonDetails) -> some View {
        LazyVStack(alignment: .leading, spacing: 6) {
            detailTitle(store.l.completeMoveList(details.moves.count))
            ForEach(details.moves) { move in
                HStack(alignment: .firstTextBaseline) {
                    PokemonNameLabel(.move, move.name, language: store.language)
                    Spacer()
                    Text(move.learnMethods.map(store.l.moveMethod).uniqued().joined(separator: " · "))
                        .foregroundStyle(.secondary).multilineTextAlignment(.trailing)
                }
                .font(.callout)
                Divider()
            }
        }
        .detailCard()
    }

    private func detailTitle(_ text: String) -> some View {
        Text(text).font(.callout.weight(.semibold)).foregroundStyle(.secondary)
    }

    private func valuePair(_ label: String, _ value: String, suffix: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 11)).foregroundStyle(.secondary)
            Text(value + (suffix.map { " · \($0)" } ?? "")).font(.callout.weight(.semibold))
        }
    }

}

private extension View {
    func detailCard() -> some View {
        self.padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
    }
}

private extension Array where Element == String {
    func uniqued() -> [String] {
        reduce(into: []) { result, value in if !result.contains(value) { result.append(value) } }
    }
}

/// 도감 한 칸 — 도감 번호 + 스프라이트 + 종 이름. 종 정보만 담는다(성격·획득 횟수는 로그의 몫).
/// 정적 스프라이트만 쓴다(animated 생략) — 한 페이지 16칸을 GIF 로 동시 재생하면 CPU 가 안 된다.
@MainActor
private struct DexSpeciesCell: View {
    let store: CompanionStore
    let species: CompanionStore.DexSpecies
    let isSelected: Bool
    let isRepresentative: Bool
    /// Collected forms, nil for species with a single appearance.
    let formCount: Int?
    let onTap: () -> Void
    @State private var isHovered = false

    private var formTotal: Int { PokemonForm.forms(speciesID: species.id).count }

    /// Larger thumbnails remain static so a full page does not animate concurrently.
    private static let thumb: CGFloat = 56

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 1) {
                // 이로치를 잡은 종은 이로치 스프라이트로 표시한다(상세 화면에서 일반/이로치 모습 전환 가능).
                // 폼이 있는 종의 아이콘은 기본 폼 일반색으로 유지하고, 폼별 색은 상세 화면에서 보여준다.
                SpriteView(speciesID: species.id, size: Self.thumb,
                           shiny: formCount == nil && species.isShiny)
                    .frame(width: Self.thumb, height: Self.thumb)
                    // Keep the raising badge over the sprite to leave room for the name.
                    .overlay(alignment: .bottom) {
                        if species.isRaising { raisingBadge.fixedSize() }
                    }
                Text(formCount.map { "\(species.name) \($0)/\(formTotal)" } ?? species.name)
                    .font(.system(size: 12))
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            // Attach number and shiny markers to the full cell width.
            .overlay(alignment: .topLeading) { numberTag }
            .overlay(alignment: .topTrailing) {
                // ✨ = 이 종의 이로치를 잡은 적이 있다는 표식.
                if species.isShiny {
                    Text("✨")
                        .font(.system(size: 10))
                        .padding(.horizontal, 2)
                        .background(.regularMaterial, in: Capsule())
                        .accessibilityLabel(store.l.dexShinyLabel)
                }
            }
            .padding(2)
            // 대표 = 영속적인 accent 배경, 방금 클릭한 칸 = 기존 accent 테두리.
            // 서로 다른 카드여도 같은 강조 두 개가 선택된 것처럼 보이지 않는다.
            .background(isRepresentative ? Color.accentColor.opacity(0.16)
                                         : Color.secondary.opacity(isSelected ? 0.16 : 0.06))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Color.accentColor, lineWidth: 1.5)
                }
            }
            // 호버 = 클릭 가능 피드백. 확대는 격자 간격 안에 머무는 폭으로만.
            // 그림자는 카드 모양에만 — 칸 전체에 `.shadow` 를 걸면 번호·이름·스프라이트 글자마다 그림자가 진다.
            .background {
                if isHovered {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(nsColor: .windowBackgroundColor))
                        .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                }
            }
            .scaleEffect(isHovered ? 1.04 : 1)
            .animation(.easeOut(duration: 0.12), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(tooltip)
        .accessibilityLabel(tooltip)
        .contextMenu {
            if formCount != nil {
                Button(store.l.chooseForm, action: onTap)
            } else {
                Button {
                    _ = store.setRepresentativeSpeciesID(isRepresentative ? nil : species.id)
                } label: {
                    Label(isRepresentative ? store.l.representativeFollowCurrent
                                           : store.l.representativeSet,
                          systemImage: isRepresentative ? "arrow.triangle.2.circlepath" : "star")
                }
            }
        }
    }

    /// material 판 — 어두운 스프라이트 위에서도 읽히게(라이트/다크 자동).
    /// 스프라이트 위 라벨에 이미 쓰는 패턴과 동일.
    private var numberTag: some View {
        HStack(spacing: 2) {
            Text("#\(species.id)")
            // 기존 번호 캡슐에 결합해 이로치(우측 상단)·키우는 중(스프라이트 하단)·이름과
            // 새 자리를 다투지 않는다. 아이콘은 언어에 따라 폭이 달라지지 않고, 의미는 셀의
            // 현지화된 툴팁·접근성 라벨이 보완한다.
            if isRepresentative {
                Image(systemName: "star.fill")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
            }
        }
            // 번호 색 = 희귀도 — "전체" 보기에서도 칸마다 희귀도가 보인다.
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(rarityColor(species.rarity))
            .padding(.horizontal, 2)
            .background(.regularMaterial, in: Capsule())
    }

    /// "키우는 중"은 현재 개체의 현재 형태 한 칸에만 표시한다. accent 틴트는 반투명이라
    /// 스프라이트가 비치므로 material 을 한 겹 깔아 대비를 확보한다(로그는 카드 배경 위라 불필요).
    private var raisingBadge: some View {
        Badge(store.l.dexRaising.uppercased(), tint: .accent, style: .tinted, size: 10)
            .background(.regularMaterial, in: Capsule())
    }

    /// 툴팁과 접근성 라벨이 같은 문장을 쓴다 — 칸이 글자로 못 보여주는 희귀도를 담는다.
    /// ✨ 는 이모지라 스크린리더가 일관되게 읽지 못하므로 명사로 함께 넣는다.
    private var tooltip: String {
        var parts = ["#\(species.id) \(species.name)", store.l.rarityLabel(species.rarity)]
        if let formCount { parts.append(store.l.formsCollected(formCount, of: formTotal)) }
        if species.isShiny { parts.append(store.l.dexShinyLabel) }
        if species.isRaising { parts.append(store.l.dexRaising) }
        if isRepresentative { parts.append(store.l.representativeBadge) }
        return parts.joined(separator: " · ")
    }
}

/// 포획 로그 한 항목 — 희귀도·성격 헤더 + 진화 체인 스프라이트(각 밑에 종 이름) + 잡은 시각.
/// 체인 각 종의 이름은 저장분이 있으면 body 에서 즉시(플래시 없음), 없으면(구버전) .task 로 조회 후 백필.
@MainActor
private struct DexEntryRow: View {
    let store: CompanionStore
    let entry: DexEntry
    let dexLinks: [Int: String]
    let onOpenDexEntry: (String) -> Void
    @State private var resolved: [Int: String] = [:]

    /// 카드 안쪽 여백. 진화 라인이 쓸 수 있는 폭 계산과 단일 소스를 공유한다.
    private static let cardPadding: CGFloat = 8

    var body: some View {
        // 저장분 우선(즉시·언어대응), 없으면 async 로 채운 resolved 사용.
        let names = store.dexStoredChainNames(entry) ?? (resolved.isEmpty ? nil : resolved)
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Badge(store.l.rarityLabel(entry.rarity).uppercased(), tint: .rarity(entry.rarity), size: 10)
                if store.isActiveDexEntry(entry) {
                    Badge(store.l.dexRaising.uppercased(), tint: .accent, style: .tinted, size: 10)
                } else if entry.isReleased {
                    // 놓아준 개체 — 종은 도감에 남지만 이 개체는 끝까지 키우지 않았다.
                    // 중립색(secondary)으로 둔다: 실패가 아니라 다른 종류의 기록이라 경고색은 과하다.
                    Badge(store.l.dexReleased.uppercased(), tint: .secondary, style: .tinted, size: 10)
                }
                if entry.isShiny {
                    // 이모지는 스크린리더가 일관되게 읽지 못해 명사 라벨을 붙인다(도감 칸과 동일 규칙).
                    Text("✨").font(.system(size: 10))
                        .accessibilityLabel(store.l.dexShinyLabel)
                }
                Spacer()
                if let nature = entry.nature {
                    Text(nature.name(store.language))
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            EvoLineView(nodes: entry.chainOrder.map { EvoLineItem(.species($0), .done) },
                        mysteryLabel: store.l.unknownNextEvolution, language: store.language, thumb: 68,
                        shiny: entry.isShiny, names: names,
                        maxWidth: PopoverMetrics.scrollContentWidth - Self.cardPadding * 2, form: entry.form,
                        nameFontSize: 11, nameLineLimit: 2, nameMinimumScaleFactor: 1,
                        dexLinks: dexLinks, onOpenDexEntry: onOpenDexEntry)
            if let caughtAt = entry.caughtAt {
                Text(caughtAt, style: .relative).font(.system(size: 11)).foregroundStyle(.secondary)
            }
        }
        .padding(Self.cardPadding)
        .background(Color.secondary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .task(id: "\(entry.id)-\(store.language.rawValue)") {
            resolved = await store.dexResolveChainNames(entry)
        }
    }
}
