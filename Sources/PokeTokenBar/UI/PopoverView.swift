import AppKit
import SwiftUI

enum PopoverTab { case home, shop, bag, collection }

/// 팝오버 치수의 단일 소스. 자식이 쓸 수 있는 폭을 알아야 할 때 이 값을 쓴다 — 넘치는 자식이
/// 부모 폭을 부풀리므로 GeometryReader 로 재면 순환한다.
enum PopoverMetrics {
    static let width: CGFloat = 360
    static let padding: CGFloat = 14
    /// 이 폭을 넘는 자식은 팝오버 창에 좌우로 잘린다.
    static let contentWidth: CGFloat = width - padding * 2
    /// 세로 스크롤 영역 오른쪽에 비워 두는 스크롤러 레인. 얇은 오버레이 스크롤러(휴지 ~6pt, 가장자리
    /// 안쪽)가 우측 정렬 수치·버튼 위에 뜨지 않게 한다. 스크롤이 필요 없어도 항상 비워 탭 간 폭이 같다.
    static let scrollerInset: CGFloat = 12
    /// 세로 스크롤 영역 안의 자식이 쓸 수 있는 폭. 스크롤 안에서 폭을 고정하는 자식(진화 라인 등)은
    /// `contentWidth` 대신 이 값을 써야 한다 — 제안 폭보다 넓은 자식 하나가 열 전체를 다시 넓혀 레인이 사라진다.
    static let scrollContentWidth: CGFloat = contentWidth - scrollerInset
}

extension View {
    /// 팝오버 세로 `ScrollView` 의 콘텐츠에 스크롤러 레인을 비운다. `.contentMargins` 는 쓰지 않는다 —
    /// AppKit 이 오버레이 스크롤러를 콘텐츠 인셋만큼 안쪽으로 옮겨 레인이 생기지 않는다(실측).
    func reservesScrollerLane() -> some View {
        padding(.trailing, PopoverMetrics.scrollerInset)
    }

    /// Fits a full-width segmented `Picker` to the popover column on macOS 26+.
    ///
    /// There a segmented picker is laid out at its intrinsic width (equal segments × the widest
    /// label) instead of the proposed width. Short labels shrink it against the leading edge
    /// (Korean 232pt). Long labels never compress: the Japanese tabs (386pt) widen the whole
    /// column past `contentWidth`, `PopoverView`'s fixed frame centres it, and every row shifts left
    /// with both edges clipped. `.small` brings every language under the column (Japanese 324pt) and
    /// `.flexible` stretches the segments to fill it. Neither `.frame(width:)` nor `.fitted` does:
    /// the control keeps its intrinsic width inside any frame. `PopoverSegmentedPickerWidthTests`
    /// checks every language.
    ///
    /// `buttonSizing` needs the macOS 26 SDK. Older toolchains (CI's Xcode 16) build without it,
    /// and older systems already fill the proposed width.
    @ViewBuilder
    func fitsPopoverColumn() -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            controlSize(.small).buttonSizing(.flexible)
        } else {
            self
        }
        #else
        self
        #endif
    }
}

/// 팝오버 내부 내비게이션 상태(현재 탭 / 컬렉션 세그먼트 / 설정 표시 여부).
/// NSHostingController 는 팝오버를 닫아도 재사용되어 @State 가 유지되므로, 화면 상태를 이
/// Observable 로 분리해 AppDelegate 가 팝오버를 열 때마다 reset() 한다 — 닫혔다 열리면 항상 Home.
@MainActor
@Observable
final class PopoverNavigation {
    var showSettings = false { didSet { if showSettings { dexDetailCollectionID = nil } } }
    var tab: PopoverTab = .home { didSet { if tab != .collection { dexDetailCollectionID = nil } } }
    /// 일반적인 컬렉션 재진입에는 마지막 세그먼트를 유지하되, 대표 포켓몬 선택 진입점은 도감으로 강제한다.
    var showingCollectionLog = false {
        didSet { if showingCollectionLog != oldValue { dexDetailCollectionID = nil } }
    }
    /// The usage recap takes over the popover like Settings does; closing the popover drops it.
    var showingRecap = false { didSet { if showingRecap { dexDetailCollectionID = nil } } }
    /// The Collection tab's open Pokédex detail page (`DexSpecies.collectionID`); nil = grid or log.
    /// It lives here so Home sprites can open it, but it only lasts while the collection content is
    /// on screen: leaving the tab, switching segment, or covering it with Settings/Recap drops it —
    /// the same lifetime it had as `CollectionView`'s own `@State`.
    var dexDetailCollectionID: String?
    /// 프로바이더 탭 선택 — reset() 대상이 아님(팝오버를 다시 열어도 보던 서비스 유지).
    var providerID: String?
    /// Claude account tab in the limits section. Kept across openings, like `providerID`.
    var claudeAccountID: String?
    /// 설정을 열 때 고급 섹션을 펼친 채로 시작할지. 세션 키 행이 접힌 disclosure 안에 살아서,
    /// 그냥 설정만 열면 "만료됐다"를 보고 들어온 사용자가 고칠 입력란을 못 찾는다.
    var expandAdvancedOnOpen = false

    func reset() {
        showSettings = false
        expandAdvancedOnOpen = false
        showingRecap = false
        tab = .home
    }

    /// 세션 키 만료 안내 → 그 키를 고칠 수 있는 유일한 화면으로 바로 보낸다.
    func openSessionKeySettings() {
        showSettings = true
        expandAdvancedOnOpen = true
    }

    /// Clicking a Pokémon sprite on Home opens that species' Pokédex detail page. The segment is left
    /// as it was, so Back lands where the Collection tab would normally reopen.
    func openDexEntry(collectionID: String) {
        showSettings = false
        tab = .collection
        dexDetailCollectionID = collectionID   // last: the didSets above clear it
    }

    /// 설정의 대표 포켓몬 행에서 기존 도감으로 이동한다. 별도 선택 화면을 만들지 않고
    /// 컬렉션 세그먼트를 도감으로 명시해, 직전에 포획 로그를 봤어도 선택 액션이 있는 화면을 연다.
    func openRepresentativeDex() {
        showSettings = false
        showingCollectionLog = false
        tab = .collection
    }
}

@MainActor
struct PopoverView: View {
    @Environment(UsageStore.self) private var store
    @Environment(CompanionStore.self) private var companion
    @Environment(UpdateChecker.self) private var updater
    @Environment(PopoverNavigation.self) private var nav

    private var l: L { companion.l }
    @State private var showingClaudeKeychainHelp = false

    var body: some View {
        // NOTE: 설정을 .sheet 로 띄우면 transient 팝오버가 닫힐 때 시트가 고아로 남아
        // 이후 팝오버의 모든 버튼 클릭을 차단할 수 있음 — 팝오버 내부 화면 전환으로 처리
        @Bindable var nav = nav
        Group {
            if nav.showSettings {
                SettingsView(
                    onClose: {
                        nav.showSettings = false
                        nav.expandAdvancedOnOpen = false
                    },
                    onChooseRepresentative: { nav.openRepresentativeDex() },
                    startExpanded: nav.expandAdvancedOnOpen
                )
                    .environment(store)
                    .environment(companion)
                    .environment(updater)
            } else if nav.showingRecap {
                RecapScreen(store: store, companion: companion) { nav.showingRecap = false }
            } else {
                mainContent
            }
        }
        .frame(width: PopoverMetrics.width)
        .environment(\.locale, companion.language.displayLocale)
    }

    @ViewBuilder
    private var updateBanner: some View {
        if let update = updater.available, store.updateNotificationsEnabled {
            VStack(alignment: .leading, spacing: 6) {
                Text(l.updateAvailable(update.version, current: updater.currentVersion))
                    .font(.caption)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Spacer()
                    if updater.isUpdating {
                        Text(l.updating).font(.caption2).foregroundStyle(.secondary)
                        ProgressView().controlSize(.small)
                    } else {
                        Button(l.skipThisVersion) { updater.skipCurrent() }
                            .buttonStyle(.borderless).controlSize(.small).foregroundStyle(.secondary)
                        Button(l.updateButton) { updater.applyUpdate() }
                            .buttonStyle(.borderedProminent).controlSize(.small)
                    }
                }
            }
            .padding(8)
            .background(Color.accentColor.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private var mainContent: some View {
        @Bindable var nav = nav
        return VStack(alignment: .leading, spacing: 12) {
            updateBanner
            Picker("", selection: $nav.tab) {
                Text(l.home).tag(PopoverTab.home)
                Text(l.shop).tag(PopoverTab.shop)
                Text(l.bag).tag(PopoverTab.bag)
                Text(l.collection).tag(PopoverTab.collection)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fitsPopoverColumn()

            if nav.tab == .collection {
                CollectionView(store: companion, navigation: nav)
            } else if nav.tab == .bag {
                BagView(store: companion, nav: nav)
            } else if nav.tab == .shop {
                ShopView(store: companion, nav: nav)
            } else {
                // 고정 높이 — 상점/가방/컬렉션과 동일(팝오버가 화면을 넘어가는 것을 방지).
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        CompanionHeader(store: companion) { nav.openDexEntry(collectionID: $0) }
                        Divider()
                        header
                        Divider()
                        providerStatusBanner   // 인시던트 있을 때만 — 한도 가용 여부와 무관(API 다운=한도 nil 케이스에도)
                        if selectedProviderHasLimits {
                            limitsSection
                            Divider()
                        }
                    }
                    .reservesScrollerLane()
                }
                .frame(height: 520)
            }
            footer
        }
        .padding(PopoverMetrics.padding)
    }

    // MARK: 헤더 — 오늘 합계 + provider/토큰타입 분해

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(l.todayTokens)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline) {
                Text(TokenFormatter.compact(store.todayTotalTokens))
                    .font(.system(size: 28, weight: .bold))
                    .monospacedDigit()
                if store.todayTotalTokens >= 1_000 {
                    Text(TokenFormatter.grouped(store.todayTotalTokens))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer()
                if store.showsCost {
                    UsageCostText(cost: store.todayUsageCost, l: l)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            // Keep period totals and saved-history navigation visible on quiet days too.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) {
                    periodTotals.fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 0)
                    StreakBadge(streak: store.currentStreak, l: l)
                    recapButton
                }
                VStack(alignment: .trailing, spacing: 6) {
                    periodTotals.frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 14) {
                        StreakBadge(streak: store.currentStreak, l: l)
                        recapButton
                    }
                }
            }
            .padding(.top, 2)

            ActivityPanel(visualization: store.activityVisualization,
                          series: store.dailyTrendTotals,
                          heatmapSeries: store.monthDailyTotals,
                          providers: store.trendProviders,
                          providerOrder: store.registeredProviderIDs,
                          history: store.dailyLedger,
                          showsCost: store.showsCost,
                          window: Binding(get: { store.dailyTrendWindow }, set: { store.dailyTrendWindow = $0 }),
                          hasAvailableHistory: store.hasDailyTrendHistory,
                          today: LocalUsageReader.todayKey(),
                          l: l,
                          onCycle: { store.activityVisualization = store.activityVisualization.next })

            // 연결된 서비스가 2개 이상이면 작은 탭으로 서비스별 상세를 넘나든다
            // (합계는 위에 유지 — 상세·한도만 탭 스코프).
            if store.snapshots.count > 1 {
                providerTabBar
                    .padding(.top, 6)
            }
            if let snap = selectedSnapshot, let today = snap.today {
                providerRow(snapshot: snap, today: today)
            }
        }
    }

    /// 현재 선택된 프로바이더 스냅샷 — 선택이 없거나 연결 해제됐으면 첫 번째로 폴백.
    private var selectedSnapshot: ProviderSnapshot? {
        store.snapshot(preferring: nav.providerID)
    }

    private var periodTotals: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { periodLabels }
                .fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 4) { periodLabels }
        }
    }

    private var periodLabels: some View {
        Group {
            periodLabel(l.thisWeek, tokens: store.weekTotalTokens, cost: store.showsCost ? store.weekUsageCost : nil)
                .fixedSize(horizontal: true, vertical: false)
            periodLabel(l.thisMonth, tokens: store.monthTotalTokens, cost: store.showsCost ? store.monthUsageCost : nil)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var recapButton: some View {
        Button { nav.showingRecap = true } label: {
            HStack(spacing: 3) {
                Image(systemName: "chart.bar.xaxis")
                Text(l.recapDetails).font(.caption)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.primary.opacity(0.08), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(l.recapOpen)
        .accessibilityLabel(l.recapOpen)
    }

    private var providerTabBar: some View {
        ProviderTabBar(
            snapshots: store.snapshots,
            selectedID: selectedSnapshot?.providerID,
            onSelect: { nav.providerID = $0 })
    }

    private func periodLabel(_ name: String, tokens: Int, cost: UsageCost?) -> some View {
        HStack(spacing: 4) {
            Text(name)
                .font(.caption)
                .foregroundStyle(.tertiary)
            Text(TokenFormatter.compact(tokens))
                .font(.caption.weight(.semibold))
                .monospacedDigit()
            if let cost {
                UsageCostText(cost: cost, l: l)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func providerRow(snapshot: ProviderSnapshot, today: DailyUsage) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(snapshot.displayName)
                    .font(.callout.weight(.semibold))
                Spacer()
                Text(TokenFormatter.compact(today.totalTokens))
                    .font(.callout)
                    .monospacedDigit()
                if snapshot.reportsCost {
                    UsageCostText(cost: today.usageCost, l: l)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 10) {
                    tokenTypeLabel(l.tokenInput, today.inputTokens)
                    tokenTypeLabel(l.tokenOutput, today.outputTokens)
                }
                HStack(spacing: 10) {
                    tokenTypeLabel(l.tokenCacheWrite, today.cacheCreationTokens)
                    tokenTypeLabel(l.tokenCacheRead, today.cacheReadTokens)
                }
            }
            if let models = today.models, models.count > 1 {
                ForEach(models.sorted(by: { $0.value > $1.value }), id: \.key) { model, tokens in
                    HStack(spacing: 6) {
                        Text(model.split(separator: "/").last.map(String.init) ?? model)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Text(TokenFormatter.compact(tokens))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .monospacedDigit()
                    }
                }
            }
        }
        .padding(.top, 2)
    }

    private func tokenTypeLabel(_ name: String, _ value: Int) -> some View {
        HStack(spacing: 3) {
            Text(name)
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Text(TokenFormatter.compact(value))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    // MARK: 한도 섹션 — 공식 5h/주간 % + 리셋 카운트다운

    /// 선택된 프로바이더에 표시할 공식 한도가 있는가 (Gemini 는 공식 한도 API 없음 → 섹션 생략).
    private var selectedProviderHasLimits: Bool {
        switch selectedSnapshot?.providerID {
        // Keychain 이 꺼져있지 않으면 한도가 아직 없어도 섹션을 노출한다 — 그래야 최초 실행에
        // claudeLimitsRefreshRow("탭해서 로드")가 보여, 설정까지 안 들어가도 원탭으로 켤 수 있다.
        // (자동 Keychain 읽기는 팝업 방지로 여전히 안 함 — 발견성만 살린다.)
        case "claude_code": return !store.disableKeychainAccess || store.limits != nil || store.limitsAuthExpired
            || !store.additionalLimits.isEmpty
        case "codex": return store.codexLimits?.hasVisibleLimit == true
        case "antigravity": return !store.disableKeychainAccess || store.antigravityHasTokenFile || store.antigravityLimits?.hasVisibleLimit == true || store.antigravityLimitsAuthExpired
        case "cursor": return store.cursorLimits?.hasVisibleLimit == true || store.cursorLimitsAuthExpired
        case "opencode": return store.openCodeGoLimits?.hasVisibleLimit == true || store.openCodeGoLimitsAuthExpired
        case "grok": return store.grokLimits?.hasVisibleLimit == true || store.grokLimitsAuthExpired
        // Like Antigravity: the key usually sits in the Keychain, which only a tap may read.
        case "mistral": return !store.disableKeychainAccess || store.mistralLimits?.hasVisibleLimit == true
            || store.mistralLimitsAuthExpired
        default: return false
        }
    }

    /// 선택 프로바이더의 상태 페이지 인시던트(있을 때만) — Claude/OpenAI API 장애를 앱 고장으로
    /// 오인하지 않게. 표시 전용(알림 아님). 인시던트 없거나 상태조회 꺼짐이면 아무것도 안 그림.
    /// 범위(v1): 선택된 provider 탭 한정. 오늘 안 쓴 provider 는 탭/스냅샷이 없어 배너도 안 뜬다 —
    /// 오인이 실제로 생기는 케이스(오늘 써서 이상 수치를 보는데 한도는 nil)는 로컬 사용 스냅샷이 있어
    /// 탭이 존재하므로 커버된다. 전 provider 전역 인시던트 행은 추후.
    @ViewBuilder
    private var providerStatusBanner: some View {
        if let id = selectedSnapshot?.providerID,
           let status = store.providerStatus(for: id), status.indicator.hasIssue {
            HStack(spacing: 6) {
                Circle().fill(statusColor(status.indicator)).frame(width: 7, height: 7)
                Text(l.providerStatusLabel(status.indicator))
                    .font(.caption).fontWeight(.medium)
                if !status.description.isEmpty {
                    Text(status.description)
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
            }
        }
    }

    private func statusColor(_ indicator: ProviderStatusIndicator) -> Color {
        switch indicator {
        case .operational:         return .green
        case .minor, .maintenance: return .yellow
        case .major:               return .orange
        case .critical:            return .red
        case .unknown:             return .gray
        }
    }

    @ViewBuilder
    private var limitsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Text(l.limitsOfficial)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if selectedSnapshot?.providerID == "claude_code", !store.sessionKeyConfigured {
                    claudeKeychainHelpButton
                }
            }
            if selectedSnapshot?.providerID == "claude_code", store.limitsAuthExpiry == .sessionKey {
                sessionKeyExpiredNotice
            } else if selectedSnapshot?.providerID == "claude_code", store.limitsAuthExpired {
                claudeAuthExpiredNotice
            } else if selectedSnapshot?.providerID == "claude_code",
                      !store.disableKeychainAccess,
                      store.claudeLimitsMissing || store.claudeLimitsStale || store.additionalLimitsPending
                        || store.additionalLimitsStale {
                // 자동 폴링은 Keychain 을 안 읽으므로(팝업 방지), 최초/만료 후 공식 한도는 이 원탭으로
                // 사용자가 직접 갱신한다. 프롬프트가 뜨더라도 사용자 행동에 의한 것이라 예상 가능하다.
                claudeLimitsRefreshRow
            }
            if selectedSnapshot?.providerID == "claude_code" {
                claudeAccountsContent
            }
            if selectedSnapshot?.providerID == "codex",
               let codexStatus = store.codexLimits, codexStatus.hasVisibleLimit {
                let buckets = codexStatus.visibleSnapshots
                codexMetaRow(codexStatus)
                // id 는 offset — limitId 가 nil 인 bucket 이 2개 이상이면 \.limitId 는 충돌(행 누락)한다.
                // snapshots 순서는 결정적(sorted)이라 offset 안정. (scopedLimitEntries 와 동일 방식)
                ForEach(Array(buckets.enumerated()), id: \.offset) { _, bucket in
                    // bucket 이 여럿일 때만 구분 라벨 (단일 bucket 사용자는 기존 UI 그대로)
                    if buckets.count > 1 {
                        Text(bucket.bucketDisplayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 2)
                    }
                    codexLimitRow(name: l.codexWindow(bucket.primary?.windowDurationMins), window: bucket.primary)
                    codexLimitRow(name: l.codexWindow(bucket.secondary?.windowDurationMins), window: bucket.secondary)
                    codexSpendLimitRow(bucket.individualLimit)
                }
            }
            if selectedSnapshot?.providerID == "antigravity" {
                antigravityLimitsContent
            }
            if selectedSnapshot?.providerID == "cursor" {
                cursorLimitsContent
            }
            if selectedSnapshot?.providerID == "opencode" {
                openCodeGoLimitsContent
            }
            if selectedSnapshot?.providerID == "grok" {
                grokLimitsContent
            }
            if selectedSnapshot?.providerID == "mistral" {
                mistralLimitsContent
            }
        }
    }

    @ViewBuilder
    private var cursorLimitsContent: some View {
        if store.cursorLimitsAuthExpired {
            cursorAuthExpiredNotice
        }
        if let status = store.cursorLimits, status.hasVisibleLimit {
            if store.cursorLimitsStale {
                staleBadge(updatedAt: store.cursorLimitsUpdatedAt)
            }
            if let message = status.displayMessage, !message.isEmpty {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 8) {
                if let usage = status.planUsage, let used = usage.usedPercent {
                    cursorLimitRow(name: l.cursorMonthlyIncluded, utilization: used, reset: status.billingCycleEndDate)
                    if let remaining = usage.remainingDollars {
                        Text(l.cursorRemainingSpend(TokenFormatter.cost(remaining)))
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                if let auto = status.planUsage?.autoPercentUsed {
                    cursorLimitRow(name: l.cursorAutoUsage, utilization: auto, reset: nil)
                }
                if let api = status.planUsage?.apiPercentUsed {
                    cursorLimitRow(name: l.cursorApiUsage, utilization: api, reset: nil)
                }
            }
            .opacity(store.cursorLimitsAuthExpired ? 0.5 : 1)
        }
    }

    /// Same row as every other limit, so the bar follows the used/remaining display mode and
    /// the colors follow the pace gauge. The billing cycle has no fixed span, so no pace marker.
    private func cursorLimitRow(name: String, utilization: Double, reset: Date?) -> some View {
        quotaRow(name: name, utilization: utilization, reset: reset)
    }

    @ViewBuilder
    private var openCodeGoLimitsContent: some View {
        if store.openCodeGoLimitsAuthExpired {
            authExpiredNotice(title: l.openCodeGoAuthExpiredTitle, hint: l.openCodeGoAuthExpiredHint)
        }
        if let status = store.openCodeGoLimits, status.hasVisibleLimit {
            if store.openCodeGoLimitsStale {
                staleBadge(updatedAt: store.openCodeGoLimitsUpdatedAt)
            }
            VStack(alignment: .leading, spacing: 8) {
                openCodeGoLimitRow(name: l.fiveHourSession, window: status.rolling,
                                   span: LimitWindowSpan.fiveHour, notStartedHint: l.fiveHourNotStarted)
                openCodeGoLimitRow(name: l.weekly, window: status.weekly, span: LimitWindowSpan.sevenDay)
                // The monthly window follows the subscription date, not a fixed span: no pace marker.
                openCodeGoLimitRow(name: l.openCodeGoMonthly, window: status.monthly, span: nil)
            }
            .opacity(store.openCodeGoLimitsAuthExpired ? 0.5 : 1)
        }
    }

    @ViewBuilder
    private func openCodeGoLimitRow(name: String, window: OpenCodeGoWindow?, span: TimeInterval?,
                                    notStartedHint: String? = nil) -> some View {
        let now = Date()
        if let window, let utilization = window.utilization(now: now) {
            quotaRow(name: name, utilization: utilization, reset: window.activeReset(now: now), span: span,
                     idleHint: window.hasEnded(now: now) ? notStartedHint : nil)
        }
    }

    @ViewBuilder
    private var grokLimitsContent: some View {
        if store.grokLimitsAuthExpired {
            authExpiredNotice(title: l.grokAuthExpiredTitle, hint: l.grokAuthExpiredHint)
        }
        if let status = store.grokLimits, status.hasVisibleLimit {
            if store.grokLimitsStale {
                staleBadge(updatedAt: store.grokLimitsUpdatedAt)
            }
            let now = Date()
            VStack(alignment: .leading, spacing: 4) {
                if let utilization = status.utilization(now: now) {
                    quotaRow(name: l.grokCreditPeriod(weekly: status.isWeekly, monthly: status.isMonthly),
                             utilization: utilization, reset: status.activeReset(now: now), span: status.periodSpan)
                }
                let products = status.usedProducts(now: now)
                if !products.isEmpty {
                    Text(products.map { "\(grokProductName($0.product)) \(TokenFormatter.percent($0.usagePercent ?? 0))" }
                        .joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .opacity(store.grokLimitsAuthExpired ? 0.5 : 1)
        }
    }

    @ViewBuilder
    private var mistralLimitsContent: some View {
        if store.mistralLimitsAuthExpired {
            authExpiredNotice(title: l.mistralKeyRejectedTitle, hint: l.mistralKeyRejectedHint)
        }
        if !store.disableKeychainAccess
            && (store.mistralLimits == nil || store.mistralLimitsStale || store.mistralLimitsAuthExpired) {
            mistralRefreshRow
        }
        if let status = store.mistralLimits, status.hasVisibleLimit {
            let now = Date()
            VStack(alignment: .leading, spacing: 4) {
                // The plan sets both allowances, so it heads them instead of a per-row label.
                Text([status.plan?.displayName.map(l.plan), l.mistralMonthlyIncluded]
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                // Product names, not translated.
                if let budget = status.vibe, let utilization = budget.utilization(now: now) {
                    quotaRow(name: "Vibe", utilization: utilization,
                             reset: budget.activeReset(now: now), span: budget.periodSpan,
                             detail: budget.amountText(now: now))
                }
                if let budget = status.api, let utilization = budget.utilization(now: now) {
                    quotaRow(name: "API", utilization: utilization,
                             reset: budget.activeReset(now: now), span: budget.periodSpan,
                             detail: budget.amountText(now: now))
                }
            }
            .opacity(store.mistralLimitsAuthExpired ? 0.5 : 1)
        }
    }

    @ViewBuilder
    private var mistralRefreshRow: some View {
        HStack(spacing: 6) {
            if store.mistralLimits == nil {
                Text(l.limitsTapToLoad)
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                (Text(l.staleLimits) + Text(" · ") + Text(store.mistralLimitsUpdatedAt ?? Date(), style: .relative))
                    .font(.caption).foregroundStyle(.orange)
            }
            Spacer()
            Button {
                Task { await store.refreshMistralLimitsFromKeychain() }
            } label: {
                if store.isRefreshingMistralLimits {
                    ProgressView().controlSize(.small)
                } else {
                    Text(l.refresh)
                }
            }
            .controlSize(.small)
            .disabled(store.isRefreshingMistralLimits)
        }
    }

    /// Billing product ids → the names grok.com shows.
    private func grokProductName(_ product: String?) -> String {
        switch product {
        case "GrokBot": return "Grok"
        case "GrokBuild": return "Grok Build"
        case "Api": return "API"
        default: return product ?? ""
        }
    }

    private func authExpiredNotice(title: String, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(title)
                    .font(.caption).fontWeight(.medium)
            }
            Text(hint)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(8)
        .background(Color.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var cursorAuthExpiredNotice: some View {
        authExpiredNotice(title: l.cursorAuthExpiredTitle, hint: l.cursorAuthExpiredHint)
    }

    @ViewBuilder
    private var antigravityLimitsContent: some View {
        if store.antigravityLimitsAuthExpired {
            antigravityAuthExpiredNotice
        } else if !store.disableKeychainAccess && (store.antigravityLimits == nil || store.antigravityLimitsStale) {
            antigravityRefreshRow
        }
        if let status = store.antigravityLimits, status.hasVisibleLimit {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(status.groups.enumerated()), id: \.offset) { _, group in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(l.antigravityGroupTitle(group.displayName))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ForEach(group.buckets, id: \.bucketId) { bucket in
                            antigravityBucketRow(bucket)
                        }
                    }
                }
            }
            .opacity(store.antigravityLimitsAuthExpired ? 0.5 : 1)
        }
    }

    private func antigravityBucketRow(_ bucket: AntigravityQuotaBucket) -> some View {
        quotaRow(name: l.antigravityWindow(window: bucket.window, bucketId: bucket.bucketId),
                 utilization: bucket.usedPercent, reset: bucket.resetDate,
                 span: bucket.windowSpan)
    }

    @ViewBuilder
    private var antigravityRefreshRow: some View {
        HStack(spacing: 6) {
            if store.antigravityLimits == nil {
                Text(l.limitsTapToLoad)
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                (Text(l.staleLimits) + Text(" · ") + Text(store.antigravityLimitsUpdatedAt ?? Date(), style: .relative))
                    .font(.caption).foregroundStyle(.orange)
            }
            Spacer()
            Button {
                Task { await store.refreshAntigravityLimitsFromKeychain() }
            } label: {
                if store.isRefreshingAntigravityLimits {
                    ProgressView().controlSize(.small)
                } else {
                    Text(l.refresh)
                }
            }
            .controlSize(.small)
            .disabled(store.isRefreshingAntigravityLimits)
        }
    }

    @ViewBuilder
    private var antigravityAuthExpiredNotice: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(l.antigravityAuthExpiredTitle)
                    .font(.caption).fontWeight(.medium)
            }
            Text(l.antigravityAuthExpiredHint)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Button(l.retry) {
                Task { await store.refreshAntigravityLimitsFromKeychain() }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.mini)
            .padding(.top, 2)
        }
        .padding(8)
        .background(Color.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }


    /// 한도 % 표시 문자열 — remaining 모드면 남은 %에 자기설명 접미사("남음/left/残り").
    /// 게이지 채움도 같은 표시 모드를 따르며, 경고색은 실제 사용률로 판단한다.
    private func limitPercentText(_ utilization: Double) -> String {
        let text = TokenFormatter.percent(store.limitDisplayPercent(utilization))
        return store.limitDisplayMode == .remaining ? l.percentRemaining(text) : text
    }

    /// 리셋이 이 창 안(≤ 6h)이거나 오늘이면 벽시계 접미사를 "HH:mm" 만으로 짧게 낸다.
    /// 그 밖(주간 한도 등 며칠 뒤)이면 요일·일자를 붙여 "HH:mm" 만으로 생기는 오해를 막는다.
    /// 어느 쪽이든 접미사는 항상 붙는다 — 프로바이더 리터럴 분기 없이 리셋 근접도만 본다
    /// (확장 규약: 플랫폼 종속 분기 금지).
    private static let resetClockWindow: TimeInterval = 6 * 3600

    /// 카운트다운 뒤에 붙는 절대 리셋 시각 " (…)". 오늘 안이거나 ≤ 6h 면 시:분만,
    /// 며칠 뒤(주간 한도 등)면 요일·일자까지 — "in 2 days, 9 hr" 만으론 언제 풀리는지 감이 안 와서다.
    /// 요일명은 팝오버 로케일(companion.language)로 현지화하고, 시각은 항상 24시간 표기.
    private func resetClockSuffix(_ reset: Date) -> Text {
        let f = DateFormatter()
        f.locale = companion.language.displayLocale
        let nearby = Calendar.current.isDateInToday(reset)
            || reset.timeIntervalSinceNow <= Self.resetClockWindow
        f.setLocalizedDateFormatFromTemplate(nearby ? "HHmm" : "EEEEdHHmm")
        return Text(" (\(f.string(from: reset)))")
    }
    private func resetLabel(_ reset: Date) -> Text {
        Text("\(reset, style: .relative)") + resetClockSuffix(reset)
    }

    /// 페이스 기준선 — 리셋 시각과 창 길이가 **둘 다** 있어야 그린다. 창 길이를 모르는 행
    /// (Codex 개인 지출 한도)은 자연히 nil 이 되어 마커가 빠진다.
    /// `Date()` 를 body 평가 시점에 읽으므로 갱신 주기·팝오버 재오픈마다 눈금이 이동한다.
    private func paceFraction(reset: Date?, span: TimeInterval?) -> Double? {
        guard let reset, let span else { return nil }
        return UsageStore.paceFraction(resetsAt: reset, span: span, now: Date())
    }

    /// 툴팁 문구. 숫자도 `limitDisplayPercent` 를 거쳐 눈금 위치와 같은 방향을 말한다.
    /// 단계가 있으면 이름과 차이를 첫 줄에 둔다 — 행에는 색만 있으므로 글로 된 단계는 여기서 준다.
    private func paceHelp(_ pace: Double?, tier: PaceTier?, utilization: Double) -> String? {
        guard let pace else { return nil }
        let hint = l.paceHint(TokenFormatter.percent(store.limitDisplayPercent(pace * 100)))
        guard let tier else { return hint }
        var head = l.paceTier(tier)
        if let delta = l.paceDelta(PaceTier.roundedDelta(utilization: utilization, pace: pace)) {
            head += " · " + delta
        }
        return head + "\n" + hint
    }

    @ViewBuilder
    private func limitRow(name: String, window: LimitWindow?, span: TimeInterval?,
                          notStartedHint: String? = nil) -> some View {
        if let window, let utilization = window.utilization {
            quotaRow(name: name, utilization: utilization, reset: window.resetDate, span: span,
                     idleHint: window.hasNotStarted ? notStartedHint : nil)
        }
    }

    /// All quota types share the same trailing percentage alignment.
    /// `span` 은 창 길이 — 리셋 시각과 함께 주어질 때만 페이스 눈금을 그린다. 기본 nil 이라
    /// 창 길이를 모르는 행(Codex 개인 지출 한도)은 호출을 바꾸지 않아도 눈금 없이 남는다.
    private func quotaRow(name: String, utilization: Double, reset: Date?,
                          span: TimeInterval? = nil, detail: String? = nil,
                          idleHint: String? = nil) -> some View {
        let pace = paceFraction(reset: reset, span: span)
        // 페이스가 있으면 페이스 대비 단계색, 없거나 창 초반 보류 중이면 기존 절대 임계색.
        let tier = PaceTier.tier(utilization: utilization, pace: pace, critThreshold: store.critThreshold)
        // Same rule as the menu bar items (`UsageStore.menuLimitColorRuns`).
        let gauge = PaceTier.gauge(utilization: utilization, pace: pace,
                                   warnThreshold: store.warnThreshold, critThreshold: store.critThreshold)
        let tint = gauge.color
        let percentTint = gauge.percentColor
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(name).font(.callout)
                Spacer()
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                if let reset {
                    resetLabel(reset)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                } else if let idleHint {
                    Text(idleHint)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                Text(limitPercentText(utilization))
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(percentTint)
            }
            LimitProgressBar(usedPercent: utilization, tint: tint, pace: pace)
        }
        .helpIfPresent(paceHelp(pace, tier: tier, utilization: utilization))
    }

    @ViewBuilder
    private func codexMetaRow(_ status: CodexRateLimitStatus) -> some View {
        // plan 은 계정 속성 — bucket 필터와 무관하게 top-level 에서 읽는다 (로그와 동일 소스)
        let planType = status.rateLimits.planType ?? status.visibleSnapshots.first?.planType
        let reached = status.visibleSnapshots.contains { $0.rateLimitReachedType != nil }
        if planType != nil || reached || store.codexLimitsStale {
            HStack(spacing: 8) {
                if let plan = planType {
                    Text(l.plan(plan))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                if reached {
                    Text(l.limitReached)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                // 갱신 실패가 15분+ 이어지면 이전 스냅샷임을 노출 (codex TUI stale 임계와 동일)
                if store.codexLimitsStale {
                    staleBadge(updatedAt: store.codexLimitsUpdatedAt)
                }
            }
        }
    }

    /// Claude 세션 만료(401) 안내 — 자동 폴링은 만료 토큰을 스스로 못 고치므로,
    /// "왜 어제 값에 멈췄는지 + 원탭 재시도 + Claude Code 실행 시 자동 갱신" 을 눈에 띄게 노출.
    @ViewBuilder
    /// 세션 키 만료 — OAuth 안내와 달리 재시도가 의미 없다(죽은 쿠키는 재조회로 안 살아난다).
    /// 그래서 버튼이 Keychain 을 읽지 않고, 키를 다시 넣을 수 있는 화면으로 보낸다.
    private var sessionKeyExpiredNotice: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: "key.slash.fill")
                    .foregroundStyle(.orange)
                Text(l.sessionKeyExpiredTitle)
                    .font(.caption).fontWeight(.semibold)
                Spacer()
                Button(l.settings) { nav.openSessionKeySettings() }
                    .controlSize(.small)
            }
            Text(l.sessionKeyExpiredNoticeHint)
                .font(.caption2).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(8)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }

    private var claudeAuthExpiredNotice: some View {
        authExpiredNotice(hint: l.claudeAuthExpiredHint)
    }

    /// Expired session banner with a retry: the default account above the tabs, an additional
    /// account inside its tab (retry reads its renewed token once Claude Code ran on that folder).
    private func authExpiredNotice(hint: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(l.claudeAuthExpiredTitle)
                    .font(.caption).fontWeight(.semibold)
                Spacer()
                Button {
                    Task { await store.refreshLimitTokenFromKeychain() }
                } label: {
                    if store.isRefreshingLimitToken {
                        ProgressView().controlSize(.small)
                    } else {
                        Text(l.retry)
                    }
                }
                .controlSize(.small)
                .disabled(store.isRefreshingLimitToken)
            }
            Text(hint)
                .font(.caption2).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(8)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }

    /// Claude 공식 한도 — 최초 로드/만료(stale) 시 사용자가 원탭으로 Keychain 을 읽어 갱신.
    /// 자동 폴링이 Keychain 을 안 읽는 대신 여기서 명시적 사용자 동작으로만 재취득한다.
    private var claudeKeychainHelpButton: some View {
        Button {
            showingClaudeKeychainHelp.toggle()
        } label: {
            Image(systemName: "questionmark.circle")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .help(l.claudeKeychainHelpTooltip)
        .popover(isPresented: $showingClaudeKeychainHelp) {
            VStack(alignment: .leading, spacing: 8) {
                Text(l.claudeKeychainHelpTitle)
                    .font(.caption).fontWeight(.semibold)
                Text(l.claudeKeychainHelpBody)
                    .font(.caption2).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Spacer()
                    Button(l.registerSessionKey) {
                        showingClaudeKeychainHelp = false
                        nav.openSessionKeySettings()
                    }
                    .controlSize(.small)
                }
            }
            .padding(12)
            .frame(width: 250)
        }
    }

    /// Claude official limits, one tab per account when there are several (default login first).
    @ViewBuilder
    private var claudeAccountsContent: some View {
        let accounts = store.claudeAccounts
        if accounts.count > 1 {
            let trackedID = store.trackedClaudeAccount?.id
            CapsuleTabBar(
                items: accounts.map {
                    CapsuleTabBar.Item(id: $0.id, title: $0.title, help: $0.status.accountDisplay,
                                       marked: $0.id == trackedID)
                },
                selectedID: selectedClaudeAccount(in: accounts)?.id,
                onSelect: { nav.claudeAccountID = $0 })
        }
        if let account = selectedClaudeAccount(in: accounts) {
            claudeAccountLimits(account, showsUsage: accounts.count > 1)
        }
        // Tab totals do not add up to the header when some sessions belong to no login's history.
        if accounts.count > 1, store.unattributedClaudeUsage.monthTokens > 0 {
            Text(l.unattributedClaudeUsage(TokenFormatter.compact(store.unattributedClaudeUsage.monthTokens)))
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private func selectedClaudeAccount(in accounts: [ClaudeAccountLimits]) -> ClaudeAccountLimits? {
        accounts.first { $0.id == nav.claudeAccountID } ?? accounts.first
    }

    @ViewBuilder
    private func claudeAccountLimits(_ account: ClaudeAccountLimits, showsUsage: Bool) -> some View {
        let limits = account.status
        if account.isExpired, !account.isDefault {
            // A dead session key is fixed in Settings; the retry banner would only read the Keychain.
            if account.sessionKeyExpired {
                sessionKeyExpiredNotice
            } else {
                authExpiredNotice(hint: l.additionalAccountExpiredHint(account.fallbackTitle))
            }
        } else if !account.isDefault, account.isStale() {
            // The default account's stale label lives in the refresh row above the tabs.
            staleBadge(updatedAt: account.updatedAt)
        }
        // 플랜(계정 속성) — Codex codexMetaRow 와 동일 스타일. 구독 정보 있을 때만 노출.
        if let plan = limits.planDisplay {
            Text(l.plan(plan))
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        // 계정 라벨 — 두 계정이 한 Keychain 항목을 번갈아 쓰는 기기에서 이 한도가
        // 어느 계정 것인지 알려준다 (없으면 라벨 없이 종전과 동일).
        if let accountLabel = limits.accountDisplay {
            Text(l.limitsAccount(accountLabel))
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        // This account's share of the local usage (the header keeps the machine-wide totals).
        if showsUsage, let usage = store.claudeAccountUsage[account.id], !usage.isEmpty {
            HStack(spacing: 14) {
                periodLabel(l.today, tokens: usage.todayTokens, cost: store.showsCost ? usage.todayCost : nil)
                periodLabel(l.thisMonth, tokens: usage.monthTokens, cost: store.showsCost ? usage.monthCost : nil)
                Spacer()
            }
        }
        // 세션 만료 시 표시값은 만료 전 기준 → 흐리게 처리해 "현재 값 아님"을 시각적으로 전달
        VStack(alignment: .leading, spacing: 8) {
            limitRow(name: l.fiveHourSession, window: limits.fiveHour,
                     span: LimitWindowSpan.fiveHour, notStartedHint: l.fiveHourNotStarted)
            // The forecast follows the tracked account (it combines that account's utilization with local usage).
            if account.id == store.trackedClaudeAccount?.id { forecastRow }
            limitRow(name: l.weekly, window: limits.sevenDay,
                     span: LimitWindowSpan.sevenDay)
            limitRow(name: l.weeklyOpus, window: limits.sevenDayOpus,
                     span: LimitWindowSpan.sevenDay)
            limitRow(name: l.weeklySonnet, window: limits.sevenDaySonnet,
                     span: LimitWindowSpan.sevenDay)
            // 신형 limits[] — 모델별 주간(weekly_scoped) 등 레거시 필드 밖 윈도우
            ForEach(Array(limits.scopedLimitEntries.enumerated()), id: \.offset) { _, entry in
                limitRow(
                    name: l.claudeLimitEntry(kind: entry.kind, model: entry.scope?.model?.displayName),
                    window: LimitWindow(utilization: entry.percent, resetsAt: entry.resetsAt),
                    span: entry.windowSpan)
            }
            // 전 프로바이더가 블록을 갖게 됨 — "Claude 현재 5h 블록" 행은 명시 조회
            if let block = store.claudeCurrentBlock(for: account), let end = block.endDate {
                HStack {
                    Text(l.claudeCurrentBlock)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(TokenFormatter.compact(block.totalTokens))
                        .font(.caption)
                        .monospacedDigit()
                    Spacer()
                    (Text("\(l.reset) ") + Text(end, style: .relative) + resetClockSuffix(end))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .opacity(account.isExpired ? 0.5 : 1)
    }

    /// 자동 폴링이 Keychain 을 안 읽는 대신 여기서 명시적 사용자 동작으로만 재취득한다.
    @ViewBuilder
    private var claudeLimitsRefreshRow: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                // The row also shows for another account's pending refresh: only call the values
                // stale when the default account's own values are.
                if store.limits != nil, store.claudeLimitsStale {
                    (Text(l.staleLimits) + Text(" · ") + Text(store.limitsUpdatedAt ?? Date(), style: .relative))
                        .font(.caption).foregroundStyle(.orange)
                } else {
                    Text(l.limitsTapToLoad)
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    Task { await store.refreshLimitTokenFromKeychain() }
                } label: {
                    if store.isRefreshingLimitToken {
                        ProgressView().controlSize(.small)
                    } else {
                        Text(l.refresh)
                    }
                }
                .controlSize(.small)
                .disabled(store.isRefreshingLimitToken)
            }
            // Without this the button looks inert when the refresh fails (e.g. rate limited):
            // the reason was only shown in Settings.
            if let error = store.limitTokenRefreshMessage, !store.isRefreshingLimitToken {
                Text(error)
                    .font(.caption2).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// 한도 스냅샷 갱신 지연 배지 — Claude/Codex 공용 (마지막 성공 시각 상대 표시).
    @ViewBuilder
    private func staleBadge(updatedAt: Date?) -> some View {
        if let updatedAt {
            (Text(l.staleLimits) + Text(" · ") + Text(updatedAt, style: .relative))
                .font(.caption)
                .foregroundStyle(.orange)
        }
    }

    @ViewBuilder
    private func codexLimitRow(name: String, window: CodexRateLimitWindow?) -> some View {
        if let window {
            quotaRow(name: name, utilization: Double(window.usedPercent), reset: window.resetDate,
                     span: window.windowSpan)
        }
    }

    @ViewBuilder
    private func codexSpendLimitRow(_ limit: CodexSpendControlLimit?) -> some View {
        if let limit {
            quotaRow(name: l.personalSpendLimit, utilization: Double(limit.usedPercent),
                     reset: limit.resetDate, detail: "\(limit.used) / \(limit.limit)")
        }
    }

    /// 한도 소진 예측 — 현재 burn rate 로 5h 한도 100% 도달 시각 외삽
    @ViewBuilder
    private var forecastRow: some View {
        if let forecast = store.fiveHourForecast {
            HStack(spacing: 4) {
                Image(systemName: forecast.beforeReset
                    ? "exclamationmark.triangle.fill" : "checkmark.circle")
                    .font(.caption2)
                Text(forecast.beforeReset
                    ? l.forecastReach(Self.timeFormatter.string(from: forecast.depletionDate))
                    : l.forecastNoReach)
                    .font(.caption)
            }
            .foregroundStyle(forecast.beforeReset ? AnyShapeStyle(.orange) : AnyShapeStyle(.tertiary))
            .padding(.leading, 2)
        }
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    // MARK: 푸터

    private var footer: some View {
        HStack(spacing: 10) {
            // 갱신·"Updated" 시각·에러 삼각형은 사용량 신선도 UI — 사용량을 표시하지 않는 탭(도감/가방/상점)에선
            // "뭘 갱신하라는 건지" 혼란만 줘서 홈 탭에서만 노출한다. 설정/종료는 전역이라 아래에 그대로 둔다.
            if nav.tab == .home {
                // 스피너 스왑을 두지 않는다 — 로컬 파싱이 보이는 오늘 숫자를 즉시 갱신하는데
                // enrichment/한도(네트워크)까지 기다리는 스피너가 데이터보다 오래 돌아 불필요해 보였다.
                // 중복 클릭은 refresh() 의 재진입 guard 가 무시하고, 피드백은 아래 "Updated" 시각이 준다.
                Button {
                    Task { await store.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help(l.refreshNow)
                if let updated = store.lastUpdated {
                    (Text("\(l.updated) ") + Text(updated, style: .relative))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                if store.lastErrorDescription != nil {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                        .help(store.lastErrorMessage(l) ?? "")
                }
            }
            Spacer()
            // 끄기는 펫 우클릭. 켜기는 여기 — 숨기면 우클릭할 대상이 없다(#301).
            // Settings 체크박스와 같은 `floatingPetEnabled`. 홈 탭에만 두면 도감에서 못 켠다.
            Button {
                store.floatingPetEnabled.toggle()
            } label: {
                Image(systemName: store.floatingPetEnabled ? "eye" : "eye.slash")
            }
            .buttonStyle(.borderless)
            .help(store.floatingPetEnabled ? l.floatingPetHideLabel : l.floatingPetEnableLabel)
            .accessibilityLabel(store.floatingPetEnabled ? l.floatingPetHideLabel : l.floatingPetEnableLabel)
            Button {
                nav.showSettings = true
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.borderless)
            .help(l.settings)
            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Image(systemName: "power")
            }
            .buttonStyle(.borderless)
            .help(l.quit)
        }
    }
}

/// 이번 달 일별 추이 — 주/월 스칼라 두 개로는 답할 수 없는 "지난 며칠 어땠나"를 채운다.
///
/// 데이터는 이미 메모리에 있다(`ProviderEnrichment.monthDaily` — enrichment 스캔이 월 전체를
/// 읽고 있었고, 지금까지 합계만 남기고 버렸다). 새 창을 만들지 않고 기존 헤더 결을 따라 캡션 한 줄
/// + 막대 한 줄로 접는다.
///
/// 표시 게이트는 **의미값**이다(`peak > 0`). `series.isEmpty` 나 `!= nil` 로 게이트하면 안 된다 —
/// 생산자가 사용 없는 날도 0 으로 채우므로 이번 달을 한 번도 안 쓴 사용자에게도 배열은 non-empty 라
/// #56 계열(옵셔널 tautology)의 "안 썼는데 왜 뜨지"가 재현된다.
@MainActor
struct MonthDailyTrend: View {
    let series: [DailyUsage]
    /// Each provider's own month series. With two or more providers used this month the bars
    /// stack by provider and a legend under the axis names each provider's color; otherwise the
    /// row is unchanged.
    var providers: [DailyTrendStack.ProviderSeries] = []
    /// `UsageStore.registeredProviderIDs` — what keeps a provider's color fixed (see `DailyTrendStack.colorIndices`).
    var providerOrder: [String] = []
    let showsCost: Bool
    var window: Binding<DailyTrendWindow>? = nil
    var currentWindow: DailyTrendWindow = .month
    var hasAvailableHistory = false
    /// 오늘의 `localDay` 키 — 강조할 막대를 뷰가 시계를 다시 읽어 고르지 않게 주입한다.
    let today: String
    let l: L
    /// What sits at the caption's right end — the visualization switch dots (`PageDots`). A slot
    /// rather than a reference to `ActivityVisualization`, so visualizations do not know each other.
    var trailing = AnyView(EmptyView())

    var activeWindow: DailyTrendWindow {
        window?.wrappedValue ?? currentWindow
    }

    /// The hovered bar. Its day's numbers show in a tooltip above the bars, without the `.help` delay.
    /// The caption keeps today's combined readout either way — opening the popover shows today's
    /// total without hovering anything.
    @State private var hovered: String?

    /// Segment colors, indexed by `DailyTrendStack.colorIndices`. At least one per registered
    /// provider, so no two of them share a color (a test pins this). A provider registered past
    /// the palette wraps around; the legend and the tooltip still name it. Muted enough to sit next to
    /// the accent-colored today bar of the single-provider row without competing with it.
    static let providerPalette: [Color] = [
        Color(red: 0.85, green: 0.47, blue: 0.34),
        Color(red: 0.36, green: 0.62, blue: 0.95),
        Color(red: 0.45, green: 0.78, blue: 0.52),
        Color(red: 0.78, green: 0.55, blue: 0.92),
        Color(red: 0.95, green: 0.76, blue: 0.32),
        Color(red: 0.35, green: 0.78, blue: 0.80),
        Color(red: 0.93, green: 0.51, blue: 0.68),
        Color(red: 0.62, green: 0.64, blue: 0.70),
        Color(red: 0.88, green: 0.80, blue: 0.60),
        Color(red: 0.70, green: 0.82, blue: 0.38),
        Color(red: 0.60, green: 0.42, blue: 0.30),
        Color(red: 0.30, green: 0.60, blue: 0.55),
        Color(red: 0.80, green: 0.35, blue: 0.40),
        Color(red: 0.40, green: 0.48, blue: 0.80),
        Color(red: 0.96, green: 0.58, blue: 0.22),
        Color(red: 0.76, green: 0.58, blue: 0.38),
        Color(red: 0.62, green: 0.40, blue: 0.66),
    ]

    var body: some View {
        let columns = DailyTrendMetrics.columns(series: series, today: today, window: activeWindow)
        let peak = columns.map(\.tokens).max() ?? 0
        if peak > 0 {
            let stack = DailyTrendStack.ordered(providers)
            let colors = DailyTrendStack.colorIndices(for: stack.map(\.id), registry: providerOrder,
                                                      paletteCount: Self.providerPalette.count)
            VStack(alignment: .leading, spacing: 3) {
                captionRow(peak: peak, showsPeak: DailyTrendMetrics.showsPeak(columns))
                barRow(columns, peak: peak, stack: stack, colors: colors)
                    .overlay(alignment: .bottomLeading) { hoverTooltip(columns, stack: stack, colors: colors) }
                    .zIndex(1)   // the tooltip rises over the caption and the rows above
                weekendTickRow(columns)
                axisRow(columns, window: activeWindow)
                if DailyTrendStack.isStacked(stack) {
                    legend(stack, colors: colors)
                        .padding(.top, 2)
                }
            }
            .padding(.top, 4)
        } else if Self.shouldShowSurface(peak: peak, hasAvailableHistory: hasAvailableHistory,
                                         isSelectable: window != nil) {
            captionRow(peak: 0, showsPeak: false)
                .padding(.top, 4)
        }
    }

    nonisolated static func shouldShowSurface(peak: Int, hasAvailableHistory: Bool,
                                              isSelectable: Bool) -> Bool {
        peak > 0 || (isSelectable && hasAvailableHistory)
    }

    /// 캡션 + 오늘의 합산 리드아웃 + 최댓값. 리드아웃은 호버를 따라가지 않는다 — 다른 날은
    /// 툴팁이 보여주고, 여기는 팝오버를 열자마자 오늘 합계(모든 프로바이더)가 보이는 자리다.
    /// 최댓값을 남기는 이유: 막대 높이가 상대값이라 어딘가 한 곳은 절대 스케일을 적어야 한다.
    /// 쓴 날이 하루뿐이면 최댓값이 리드아웃과 같은 숫자라 생략한다.
    private func captionRow(peak: Int, showsPeak: Bool) -> some View {
        HStack(spacing: 5) {
            if let windowBinding = window {
                Menu {
                    ForEach(DailyTrendWindow.allCases) { win in
                        Button {
                            windowBinding.wrappedValue = win
                        } label: {
                            HStack {
                                Text(l.title(for: win))
                                if activeWindow == win {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Text(l.title(for: activeWindow))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            } else {
                Text(l.title(for: activeWindow))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            Text(Self.readout(series: series, today: today, showsCost: showsCost, l: l))
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Spacer()
            if showsPeak {
                Text(l.peakDay)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Text(TokenFormatter.compact(peak))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            trailing
        }
    }

    /// Today's "8/24 (Mon) 5.2M $3.10", summed across providers. Empty for a day outside the
    /// series — in production the series always ends today, so the lookup cannot miss.
    nonisolated static func readout(series: [DailyUsage], today: String, showsCost: Bool, l: L) -> String {
        guard let day = series.first(where: { $0.date == today }) else { return "" }
        let stamp = DailyTrendMetrics.dayStamp(day.date, language: l.lang)
        let tokens = TokenFormatter.compact(day.totalTokens)
        guard showsCost else { return "\(stamp) \(tokens)" }
        return "\(stamp) \(tokens) \(day.usageCost.text(l))"
    }

    /// Swatch + name per provider, wrapping onto more lines rather than truncating — names are
    /// what tells providers apart once colors repeat.
    private func legend(_ stack: [DailyTrendStack.ProviderSeries], colors: [String: Int]) -> some View {
        WrappingHStack(spacing: 8, lineSpacing: 2) {
            ForEach(stack, id: \.id) { provider in
                HStack(spacing: 3) {
                    swatch(provider.id, colors)
                    Text(provider.name).font(.caption2).foregroundStyle(.tertiary)
                }
                .lineLimit(1)
                .fixedSize()
            }
        }
    }

    private func swatch(_ providerID: String, _ colors: [String: Int]) -> some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(color(for: providerID, in: colors))
            .frame(width: 6, height: 6)
    }

    /// The hovered day's date, total and (when stacked) per-provider split, floating just above
    /// the bars and centered on the column, clamped to the row's edges.
    @ViewBuilder
    private func hoverTooltip(_ columns: [DailyTrendColumn], stack: [DailyTrendStack.ProviderSeries], colors: [String: Int]) -> some View {
        if let hovered, let index = columns.firstIndex(where: { $0.date == hovered }),
           let info = DailyTrendHover.info(day: hovered, series: series, stack: stack, showsCost: showsCost, l: l) {
            GeometryReader { geometry in
                let width = geometry.size.width
                let column = (width + DailyTrendMetrics.spacing) / CGFloat(columns.count)
                let center = column * (CGFloat(index) + 0.5)
                tooltipCard(info, colors: colors)
                    .fixedSize()
                    .alignmentGuide(.leading) { d in -min(max(center - d.width / 2, 0), max(0, width - d.width)) }
                    .alignmentGuide(.bottom) { d in d.height + geometry.size.height + 4 }
                    .frame(width: width, height: geometry.size.height, alignment: .bottomLeading)
            }
            .allowsHitTesting(false)
        }
    }

    private func tooltipCard(_ info: DailyTrendHover.Info, colors: [String: Int]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Text(info.stamp).fontWeight(.semibold)
                Text(info.tokens)
                if let cost = info.cost { Text(cost).foregroundStyle(.secondary) }
            }
            .font(.caption)
            ForEach(info.providers, id: \.id) { row in
                HStack(spacing: 4) {
                    swatch(row.id, colors)
                    Text(row.name).foregroundStyle(.secondary)
                    Spacer(minLength: 8)
                    Text(row.tokens)
                    if let cost = row.cost { Text(cost).foregroundStyle(.secondary) }
                }
                .font(.caption2)
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(Color(nsColor: .windowBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous)
            .strokeBorder(Color.secondary.opacity(0.35), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.25), radius: 4, y: 1)
    }

    private func barRow(_ columns: [DailyTrendColumn], peak: Int, stack: [DailyTrendStack.ProviderSeries],
                        colors: [String: Int]) -> some View {
        HStack(alignment: .bottom, spacing: DailyTrendMetrics.spacing) {
            ForEach(columns) { column in
                if column.isFuture {
                    // 아직 오지 않은 날 — 막대도 바닥 눈금도 주말 밑줄도 없이 자리만 지킨다. 0 과 달리
                    // "안 쓴 날"이 아니라 "아직 없는 날"이라 호버 대상도 아니다.
                    Color.clear.frame(maxWidth: .infinity)
                } else {
                    let isToday = column.date == today
                    // 사용 0 인 날은 바닥 눈금만 남으므로, 아주 조금 쓴 날과 높이로는 구분되지
                    // 않는다 — 색을 한 단계 흐리게 해 "안 쓴 날"과 "조금 쓴 날"을 갈라준다.
                    let isEmptyDay = column.tokens == 0
                    let height = DailyTrendMetrics.barHeight(tokens: column.tokens, peak: peak)
                    let segments = DailyTrendStack.isStacked(stack) && !isEmptyDay
                        ? DailyTrendStack.segments(on: column.date, stack: stack, barHeight: height) : []
                    Group {
                        if segments.isEmpty {
                            RoundedRectangle(cornerRadius: 1, style: .continuous)
                                .fill(isToday ? Color.accentColor
                                              : Color.secondary.opacity(hovered == column.date ? 0.8
                                                                        : isEmptyDay ? 0.18 : 0.45))
                                .frame(height: height)
                        } else {
                            stackedBar(segments, height: height, colors: colors,
                                       highlighted: isToday || hovered == column.date)
                        }
                    }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())   // 낮은 막대도 칼럼 전체가 호버 대상이 되게
                        .onHover { inside in hovered = inside ? column.date : nil }
                }
            }
        }
        .frame(height: DailyTrendMetrics.track, alignment: .bottom)
    }

    /// One bar split into provider segments. `segments` runs bottom → top; a `VStack` lays out
    /// top → bottom, hence the reversal. Days other than today/hovered are dimmed — in the stacked
    /// row the accent color no longer marks today, so brightness does.
    private func stackedBar(_ segments: [DailyTrendStack.Segment], height: CGFloat,
                            colors: [String: Int], highlighted: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(segments.reversed(), id: \.providerID) { segment in
                color(for: segment.providerID, in: colors)
                    .opacity(highlighted ? 1 : 0.55)
                    .frame(height: segment.height)
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 1, style: .continuous))
    }

    private func color(for providerID: String, in colors: [String: Int]) -> Color {
        Self.providerPalette[(colors[providerID] ?? 0) % Self.providerPalette.count]
    }

    /// 주말 칼럼에 짧은 밑줄. **전체 높이 음영으로 하면 안 된다** — 다크 배경에서 그 음영이
    /// 막대로 읽혀 주말이 큰 사용량인 것처럼 보인다(후보 B 를 렌더해서 확인하고 버렸다).
    private func weekendTickRow(_ columns: [DailyTrendColumn]) -> some View {
        HStack(spacing: DailyTrendMetrics.spacing) {
            ForEach(columns) { column in
                Rectangle()
                    .fill(DailyTrendMetrics.showsWeekendTick(column)
                          ? Color.secondary.opacity(0.5) : Color.clear)
                    .frame(height: DailyTrendMetrics.tickHeight)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    /// 날짜 축. 막대 폭이 한 달 기준 약 9pt 라 두 자리 숫자가 다 안 들어가므로 **전부 붙이면
    /// 서로 겹친다** — 1일·7일 간격·오늘에만 붙이고 나머지 칼럼은 빈 자리로 폭을 맞춘다
    /// (빈 자리를 빼면 라벨이 막대와 어긋난다).
    private func axisRow(_ columns: [DailyTrendColumn], window: DailyTrendWindow = .month) -> some View {
        HStack(spacing: DailyTrendMetrics.spacing) {
            ForEach(columns) { column in
                Group {
                    if let label = DailyTrendMetrics.axisLabel(for: column.date, today: today, window: window) {
                        Text(label)
                            .font(.caption2)
                            .monospacedDigit()
                            .foregroundStyle(column.date == today ? AnyShapeStyle(Color.accentColor)
                                             : column.isFuture ? AnyShapeStyle(.tertiary)
                                             : AnyShapeStyle(.secondary))
                            .fixedSize(horizontal: true, vertical: false)
                    } else {
                        Color.clear.frame(height: 1)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

/// 일별 추이 축의 한 칸. `isFuture` 는 이번 달 중 아직 오지 않은 날이다.
struct DailyTrendColumn: Identifiable, Equatable {
    let date: String
    let tokens: Int
    let isFuture: Bool
    var id: String { date }
}

/// 추이 막대의 기하 — 뷰 밖의 순수 함수로 둔다. SwiftUI 안에 두면 헤드리스로 검증할 수 없고,
/// 이 계산은 0 과 최댓값 경계에서 조용히 틀리기 쉽다(0 을 0pt 로 그리면 "그날이 없는" 것처럼 보인다).
enum DailyTrendMetrics {
    /// 막대 트랙 높이. 헤더가 이미 촘촘하므로 스파크라인 수준으로 낮게 잡는다.
    static let track: CGFloat = 26
    static let spacing: CGFloat = 1.5
    /// 사용 없는 날에 남기는 바닥 눈금. 0pt 로 그리면 그 날짜 칸이 사라진 것처럼 보이고, 축이
    /// 밀리지 않았다는 사실(=0 을 명시적으로 채웠다)이 화면에서 안 읽힌다.
    static let baseline: CGFloat = 1.5
    /// 주말 표시 밑줄 두께.
    static let tickHeight: CGFloat = 1.5

    /// `tokens` 를 `peak` 대비 비율로 트랙 안에 눕힌다.
    /// - `peak <= 0`: 스케일이 없다 → 전부 바닥 눈금 (호출부가 이미 게이트하지만 0 나눗셈은 막는다).
    /// - `tokens <= 0`: 바닥 눈금.
    /// - 그 외: 최소 `baseline` 을 보장해 아주 작은 날도 사라지지 않는다.
    static func barHeight(tokens: Int, peak: Int) -> CGFloat {
        guard peak > 0, tokens > 0 else { return baseline }
        let ratio = min(1, Double(tokens) / Double(peak))
        return max(baseline, CGFloat(ratio) * track)
    }

    /// 설정된 윈도우(7일/14일/21일/이번 달)에 따른 칼럼 목록 생성.
    static func columns(series: [DailyUsage], today: String, window: DailyTrendWindow = .month) -> [DailyTrendColumn] {
        switch window {
        case .month:
            return monthColumns(series: series, today: today)
        case .d7, .d14, .d21:
            guard let days = window.dayCount else { return monthColumns(series: series, today: today) }
            return rollingColumns(series: series, today: today, count: days)
        }
    }

    /// 롤링 윈도우 칼럼 (과거 N일 ~ 오늘). 모든 칼럼이 이미 도달한 날이므로 `isFuture: false`.
    static func rollingColumns(series: [DailyUsage], today: String, count: Int) -> [DailyTrendColumn] {
        guard let todayDate = LocalUsageReader.localDayFormatter().date(from: today) else {
            return series.map { DailyTrendColumn(date: $0.date, tokens: $0.totalTokens, isFuture: false) }
        }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .current
        let fmt = LocalUsageReader.localDayFormatter()
        let tokensByDay = Dictionary(series.map { ($0.date, $0.totalTokens) }, uniquingKeysWith: +)

        return (0..<count).reversed().map { offset in
            let dateObj = cal.date(byAdding: .day, value: -offset, to: todayDate) ?? todayDate
            let dateStr = fmt.string(from: dateObj)
            return DailyTrendColumn(date: dateStr, tokens: tokensByDay[dateStr] ?? 0, isFuture: false)
        }
    }

    /// 이번 달 전체(1일~말일)의 칼럼. 시리즈에 있는 날은 그 토큰을, 오늘까지인데 시리즈에 없는 날은
    /// 0 을, 오늘 이후는 `isFuture` 로 채운다.
    ///
    /// 데이터 쪽(`monthDailySeries`)은 그대로 오늘에서 끝난다. 미래 날짜를 데이터에 넣으면 회고 원장
    /// (`UsageLedger.merge`)이 "시리즈의 0 은 진짜 0"이라고 믿는 계약이 깨지므로, 채우기는 뷰 경계에서만 한다.
    /// 다른 달의 날짜(자정을 넘긴 직후 아직 지난달 시리즈를 들고 있는 프로바이더)는 축에 들어오지 않는다.
    /// `today` 를 해석할 수 없으면 시리즈를 그대로 칼럼으로 쓴다(테스트할 분기가 아니라 API 강제다).
    static func monthColumns(series: [DailyUsage], today: String) -> [DailyTrendColumn] {
        let month = String(today.prefix(7))   // "yyyy-MM"
        guard let year = Int(today.prefix(4)), let monthNumber = Int(month.suffix(2)),
              let todayOfMonth = Int(today.suffix(2)),
              let length = daysInMonth(year: year, month: monthNumber)
        else {
            return series.map { DailyTrendColumn(date: $0.date, tokens: $0.totalTokens, isFuture: false) }
        }
        let tokensByDay = Dictionary(series.map { ($0.date, $0.totalTokens) }, uniquingKeysWith: +)
        return (1...length).map { day in
            let date = String(format: "%@-%02d", month, day)
            return DailyTrendColumn(date: date, tokens: tokensByDay[date] ?? 0, isFuture: day > todayOfMonth)
        }
    }

    /// 주말 밑줄은 지난날과 오늘에만 긋는다. 막대가 없는 미래 칸 아래에 밑줄만 남으면 의미 없는
    /// 기호("__ __")로 읽힌다.
    static func showsWeekendTick(_ column: DailyTrendColumn, calendar: Calendar = .current) -> Bool {
        !column.isFuture && isWeekend(column.date, calendar: calendar)
    }

    /// 쓴 날이 둘 이상일 때만 캡션에 최댓값을 적는다. 하루뿐이면 리드아웃(오늘)과 같은 숫자다.
    static func showsPeak(_ columns: [DailyTrendColumn]) -> Bool {
        columns.filter { $0.tokens > 0 }.count > 1
    }

    /// 그레고리력 기준 그 달의 일수. 날짜 키가 `en_US_POSIX` 그레고리력이므로 같은 달력을 쓴다.
    /// 시각을 다루지 않으므로 서머타임과 무관하게 UTC 로 계산한다.
    private static func daysInMonth(year: Int, month: Int) -> Int? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        guard let first = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
              let range = calendar.range(of: .day, in: .month, for: first) else { return nil }
        return range.count
    }

    /// 축에 숫자를 붙일 날인가 — 1일, 7일 간격, 그리고 오늘.
    ///
    /// 오늘을 항상 붙이는 이유: 오늘 사용량이 적으면 막대가 바닥 눈금 한 줄이라 강조색만으로는
    /// 위치를 못 찾는다(31일 렌더에서 실제로 안 보였다). 축의 숫자가 그때 유일한 단서다.
    ///
    /// **오늘 옆의 정기 라벨은 지운다.** 한 달이 다 찬 축은 칼럼이 약 9pt 인데 두 자리 숫자는
    /// 약 11pt 라, 오늘이 7의 배수 바로 옆이면(22일·29일 등) `21 22` 가 간격 없이 붙어 한 숫자로
    /// 읽힌다(8월 실데이터로 렌더해서 확인했다). 오늘은 절대 지우지 않으므로 라벨이 0개가 되는
    /// 상태는 없고, 인접한 정기 라벨 하나를 잃는 대가는 없다 — 오늘 위치를 알면 그 옆도 안다.
    static func axisLabel(for date: String, today: String, window: DailyTrendWindow = .month,
                          labelInterval: Int = 7, minimumSeparation: Int = 3) -> String?
    {
        // `Int(...)` 옵셔널 해제는 API 강제다 — 시리즈의 날짜는 항상 "yyyy-MM-dd" 라 실패하지
        // 않는다(테스트할 분기가 아니다).
        guard let dayOfMonth = Int(date.suffix(2)) else { return nil }
        if date == today { return "\(dayOfMonth)" }

        switch window {
        case .month:
            let isRegular = dayOfMonth == 1 || (labelInterval > 0 && dayOfMonth % labelInterval == 0)
            guard isRegular else { return nil }
            if let todayOfMonth = Int(today.suffix(2)),
               abs(dayOfMonth - todayOfMonth) < minimumSeparation { return nil }
            return "\(dayOfMonth)"
        case .d7:
            guard let diff = LocalUsageReader.dayDifference(from: date, to: today), diff > 0 else { return nil }
            if dayOfMonth == 1 {
                // In a 7-day window, midpoint is diff == 3. Label "1" only if it is far enough
                // from both today and the midpoint to avoid visual collision.
                guard diff >= minimumSeparation && (diff == 3 || abs(diff - 3) >= minimumSeparation) else {
                    return nil
                }
                return "\(dayOfMonth)"
            }
            if diff == 3 && diff >= minimumSeparation {
                return "\(dayOfMonth)"
            }
            return nil
        case .d14, .d21:
            guard let diff = LocalUsageReader.dayDifference(from: date, to: today), diff > 0 else { return nil }
            if dayOfMonth == 1 {
                return diff >= minimumSeparation ? "\(dayOfMonth)" : nil
            }
            if diff % 7 == 0 && diff >= minimumSeparation {
                // If the 1st of this month is in the window and separated from today,
                // it takes precedence as a landmark. Suppress regular marks that sit
                // within minimumSeparation of the 1st of the month to avoid visual collision.
                let diffToFirst = diff - (dayOfMonth - 1)
                if diffToFirst >= minimumSeparation && abs(dayOfMonth - 1) < minimumSeparation {
                    return nil
                }
                if let year = Int(date.prefix(4)), let month = Int(date.dropFirst(5).prefix(2)),
                   let daysInCurMonth = daysInMonth(year: year, month: month) {
                    let daysToNextFirst = daysInCurMonth - dayOfMonth + 1
                    let diffToNextFirst = diff - daysToNextFirst
                    if diffToNextFirst >= minimumSeparation && daysToNextFirst < minimumSeparation {
                        return nil
                    }
                }
                return "\(dayOfMonth)"
            }
            return nil
        }
    }

    /// `calendar` 는 테스트 주입 구멍 — 주말이 어느 요일인지는 로케일이 정한다(금·토인 지역도
    /// 있다). 프로덕션은 사용자 달력을 그대로 따라야 하므로 기본값을 쓴다.
    static func isWeekend(_ date: String, calendar: Calendar = .current) -> Bool {
        guard let parsed = LocalUsageReader.localDayFormatter().date(from: date) else { return false }
        return calendar.isDateInWeekend(parsed)
    }

    /// 월·일 + 요일을 **그 언어가 쓰는 순서로** — ko "8. 24. (월)", en "Mon, 8/24", fr "lun. 24/08".
    ///
    /// 두 가지를 로케일 템플릿(`MdE`)에 맡긴다.
    /// ① **요일 이름**: 6개 언어 × 7요일을 `Localization.swift` 에 손으로 적으면 OS 가 이미 가진 것을
    ///    다시 적는 셈이다.
    /// ② **월·일 순서**: `"\(month)/\(day)"` 로 조립하면 프랑스어·스페인어·포르투갈어에서도 미국식
    ///    순서(8/24)가 강제된다 — 그 언어들은 24/08 이 맞다.
    ///
    /// 로케일은 반드시 `AppLanguage` 에서 온다. `DateFormatter` 를 기본값으로 만들면 시스템 로케일을
    /// 따라, 앱 언어를 바꾼 사용자에게 한 화면 두 언어가 된다(defect-log §표시·UI 의 `.relative` 부류).
    static func dayStamp(_ date: String, language: AppLanguage) -> String {
        guard let parsed = LocalUsageReader.localDayFormatter().date(from: date) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = language.displayLocale
        formatter.setLocalizedDateFormatFromTemplate("MdE")
        return formatter.string(from: parsed)
    }
}

/// What the trend tooltip says for one day — pure, so the wording rules can be checked without hovering.
enum DailyTrendHover {
    struct Row: Equatable {
        var id: String
        var name: String
        var tokens: String
        var cost: String?
    }

    struct Info: Equatable {
        var stamp: String
        var tokens: String
        var cost: String?
        /// Per-provider split, in stack order; only when the bars stack, and only providers that used
        /// something that day.
        var providers: [Row]
    }

    /// Cost follows the totals' rule: shown only with `showsCost`, and per provider only for those that
    /// bill (`reportsCost`). Nil for a day outside the series.
    static func info(day: String, series: [DailyUsage], stack: [DailyTrendStack.ProviderSeries],
                     showsCost: Bool, l: L) -> Info? {
        let total = series.first(where: { $0.date == day }) ?? DailyUsage(
            date: day, inputTokens: 0, outputTokens: 0,
            cacheCreationTokens: 0, cacheReadTokens: 0, totalTokens: 0, totalCost: 0, costCoverage: .empty)
        let rows: [Row] = DailyTrendStack.isStacked(stack) ? stack.compactMap { provider in
            guard let usage = provider.days.first(where: { $0.date == day }), usage.totalTokens > 0 else { return nil }
            return Row(id: provider.id, name: provider.name, tokens: TokenFormatter.compact(usage.totalTokens),
                       cost: showsCost && provider.reportsCost ? usage.usageCost.text(l) : nil)
        } : []
        return Info(stamp: DailyTrendMetrics.dayStamp(day, language: l.lang),
                    tokens: TokenFormatter.compact(total.totalTokens),
                    cost: showsCost ? total.usageCost.text(l) : nil,
                    providers: rows)
    }
}

/// Per-provider stacking of the daily trend bars — pure, like `DailyTrendMetrics`, so the
/// ordering and the height split can be checked headlessly. The split is where a view-local
/// version goes quietly wrong: independently scaled segments do not sum to the bar, and the
/// stacked bar then disagrees with the single-color bar's height for the same day.
enum DailyTrendStack {
    struct ProviderSeries {
        var id: String
        var name: String
        var days: [DailyUsage]
        var reportsCost: Bool
    }

    struct Segment: Equatable {
        var providerID: String
        var tokens: Int
        var height: CGFloat
    }

    /// Providers that used anything this month, largest month total first (bottom of the stack).
    /// Ties break on id so the order cannot flip between refreshes.
    static func ordered(_ providers: [ProviderSeries]) -> [ProviderSeries] {
        let totals: [(provider: ProviderSeries, tokens: Int)] = providers.map { provider in
            (provider, provider.days.reduce(0) { $0 + $1.totalTokens })
        }
        return totals
            .filter { $0.tokens > 0 }
            .sorted { lhs, rhs in
                lhs.tokens != rhs.tokens ? lhs.tokens > rhs.tokens : lhs.provider.id < rhs.provider.id
            }
            .map(\.provider)
    }

    /// Whether the row stacks at all. With one provider (or none) the row stays the plain
    /// single-color bar with today in the accent color.
    static func isStacked(_ ordered: [ProviderSeries]) -> Bool { ordered.count > 1 }

    /// Segments of `date`'s bar, bottom → top in `ordered` order. Zero-token providers are left
    /// out. Heights come from cumulative shares, so they add up to exactly `barHeight` with no
    /// rounding drift. Empty when nobody used anything that day.
    static func segments(on date: String, stack ordered: [ProviderSeries],
                         barHeight: CGFloat) -> [Segment] {
        let parts = ordered.compactMap { provider -> (String, Int)? in
            let tokens = provider.days.first { $0.date == date }?.totalTokens ?? 0
            return tokens > 0 ? (provider.id, tokens) : nil
        }
        let total = parts.reduce(0) { $0 + $1.1 }
        guard total > 0 else { return [] }

        var segments: [Segment] = []
        var running = 0
        var placed: CGFloat = 0
        for (index, part) in parts.enumerated() {
            running += part.1
            let top = index == parts.count - 1
                ? barHeight
                : barHeight * CGFloat(running) / CGFloat(total)
            segments.append(Segment(providerID: part.0, tokens: part.1, height: top - placed))
            placed = top
        }
        return segments
    }

    /// Palette slot per provider id: its registration index (`UsageStore.registeredProviderIDs`) modulo the
    /// palette. It depends on nothing but that index, so a provider keeps its color as others become
    /// active or idle and as usage rank shifts during the month. Past the palette size colors repeat;
    /// the legend and tooltip name the providers, so a shared color stays readable.
    static func colorIndices(for ids: [String], registry: [String],
                             paletteCount: Int) -> [String: Int] {
        var slots: [String: Int] = [:]
        for id in ids {
            slots[id] = (registry.firstIndex(of: id) ?? 0) % paletteCount
        }
        return slots
    }
}

/// Lays children left to right, starting a new line when the next one would not fit the width.
struct WrappingHStack: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let frames = arrange(subviews, width: proposal.width ?? .infinity)
        let width = frames.map(\.maxX).max() ?? 0
        let height = frames.map(\.maxY).max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, arrange(subviews, width: bounds.width)) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [CGRect] {
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return frames
    }
}

/// 서비스 전환 탭. 프로바이더가 늘면 캡슐 합계 폭이 `PopoverMetrics.contentWidth` 를 넘는다
/// (6개 기준 439pt vs 332pt). 폭 제한만 있고 줄바꿈을 막지 않으면 SwiftUI 가 캡슐 텍스트를 눌러
/// "Curso/r"·"Code/x" 처럼 **단어 중간에서** 접고 탭 바가 2~3줄이 된다.
/// 가로 스크롤 + `lineLimit(1)`/`fixedSize` 로 각 탭이 항상 자연 폭 한 줄을 유지한다.
/// (`Spacer()` 는 가로 ScrollView 안에서 무한 확장하므로 쓰지 않는다.)
@MainActor
struct ProviderTabBar: View {
    let snapshots: [ProviderSnapshot]
    let selectedID: String?
    let onSelect: (String) -> Void

    var body: some View {
        CapsuleTabBar(
            items: snapshots.map { CapsuleTabBar.Item(id: $0.providerID, title: $0.displayName) },
            selectedID: selectedID,
            onSelect: onSelect)
    }
}

/// Capsule tabs shared by the service tabs and the Claude account tabs (layout notes on `ProviderTabBar`).
@MainActor
struct CapsuleTabBar: View {
    struct Item: Identifiable {
        let id: String
        let title: String
        var help: String? = nil
        /// A small dot before the title (the Claude account the menu bar follows).
        var marked = false
    }

    let items: [Item]
    let selectedID: String?
    let onSelect: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(items) { item in
                    let isSelected = item.id == selectedID
                    Button { onSelect(item.id) } label: {
                        HStack(spacing: 4) {
                            if item.marked {
                                Circle().frame(width: 5, height: 5)
                            }
                            Text(item.title)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .font(.caption.weight(isSelected ? .semibold : .regular))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(isSelected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.08))
                        .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help(item.help ?? "")
                }
            }
        }
        // 탭이 적으면(대부분의 사용자) 스크롤·바운스가 생기지 않아 기존과 동일하게 보인다.
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }
}

private extension View {
    /// 문구가 있을 때만 툴팁을 단다 — `.help("")` 는 빈 툴팁 상자를 띄운다.
    @ViewBuilder
    func helpIfPresent(_ text: String?) -> some View {
        if let text { help(text) } else { self }
    }
}

/// Text and fill describe the same quantity; warning colors still represent actual usage.
@MainActor
struct LimitProgressBar: View {
    let usedPercent: Double
    let tint: Color
    /// 창이 지난 비율(0…1) — 균등하게 썼다면 채움이 여기 있어야 한다. nil 이면 마커 없음.
    var pace: Double?
    @Environment(UsageStore.self) private var store

    /// 마커 가로 위치(0…1). 채움과 **같은 변환**(`displayPercent`)을 거치게 해서, 잔량 모드에서
    /// 채움만 뒤집히고 마커는 그대로 남는 어긋남(#286 부류)이 구조적으로 생길 수 없게 한다.
    nonisolated static func markerFraction(pace: Double?, mode: UsageStore.LimitDisplayMode) -> Double? {
        guard let pace else { return nil }
        return UsageStore.displayPercent(pace * 100, mode: mode) / 100
    }

    var body: some View {
        ProgressView(value: min(100, max(0, store.limitDisplayPercent(usedPercent))), total: 100)
            .tint(tint)
            .controlSize(.small)
            .overlay { paceMarker }
    }

    /// 짧고 통통한 세로 눈금. 새 타이머를 두지 않는다 — 5시간 창에서 분당 0.33%p 라 갱신 주기
    /// (refreshInterval, 기본 120초)와 팝오버 재오픈만으로 충분히 "시간 따라 이동"한다.
    @ViewBuilder
    private var paceMarker: some View {
        if let fraction = Self.markerFraction(pace: pace, mode: store.limitDisplayMode) {
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: Self.markerWidth / 2, style: .continuous)
                    .fill(.primary.opacity(0.55))
                    .frame(width: Self.markerWidth, height: Self.markerHeight)
                    // 양 끝에서도 선이 막대 밖으로 반쯤 걸치지 않도록 폭을 빼고 배분한다.
                    .offset(x: (geo.size.width - Self.markerWidth) * fraction,
                            y: (geo.size.height - Self.markerHeight) / 2)
            }
            .allowsHitTesting(false)
        }
    }

    /// 2.5pt = 2배 화면에서 딱 5px — 반픽셀에 걸려 흐려지지 않는 가장 얇은 "선 아닌 눈금" 굵기.
    private static let markerWidth: CGFloat = 2.5
    /// 눈금 길이는 `geo.size.height`(=12pt 레이아웃 칸)가 아니라 **실제로 칠해지는 트랙**(6pt)에
    /// 맞춘다. 칸 기준으로 잡았더니 6pt 막대에 16pt 눈금이 붙어 막대보다 눈금이 커 보였다.
    /// 위아래 2pt 씩만 물려 막대 위에 얹힌 눈금으로 읽히게 한다.
    private static let trackHeight: CGFloat = 6
    private static let markerOverhang: CGFloat = 2
    private static let markerHeight: CGFloat = trackHeight + markerOverhang * 2
}

/// 단계색은 시스템 색 — 라이트/다크에서 각각 조정된 값으로 바뀌고, 최상위(.red)는
/// `limitColor` 의 crit 색과 같아 "crit 이면 항상 빨강"이 두 경로에서 같은 색으로 보인다.
extension PaceTier {
    var color: Color {
        switch self {
        case .wayUnder: return .blue
        case .under: return .teal
        case .onPace: return .green
        case .slightlyOver: return .yellow
        case .over: return .orange
        case .wayOver: return .red
        }
    }

    /// % 숫자색. 노랑 글자는 라이트 모드 배경에서 거의 안 읽혀 그 단계만 기본 글자색으로 둔다 —
    /// 단계는 채움 색과 툴팁이 여전히 말해 준다.
    var percentColor: Color { self == .slightlyOver ? .primary : color }
}
