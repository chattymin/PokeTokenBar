import Foundation

/// 앱 전체 UI 문자열 — 언어별. 단일 소스(AppLanguage)에서 파생한다.
/// 뷰는 `companion.l.<key>` 로 접근하며, language 변경 시 @Observable 로 자동 재렌더된다.
/// 포켓몬 이름은 PokéAPI 다국어 데이터(EvoLine.localizedName)에서 별도로 온다.
struct L {
    let lang: AppLanguage
    init(_ lang: AppLanguage) { self.lang = lang }

    func t(_ ko: String, _ en: String, _ ja: String, _ es: String, _ fr: String, _ pt: String, _ de: String, _ ru: String, _ zhHans: String) -> String {
        switch lang {
        case .ko: return ko
        case .en: return en
        case .ja: return ja
        case .es: return es
        case .fr: return fr
        case .pt: return pt
        case .de: return de
        case .ru: return ru
        case .zhHans: return zhHans
        }
    }

    // MARK: 탭
    var home: String { t("홈", "Home", "ホーム", "Inicio", "Accueil", "Início", "Startseite", "Главная", "主页") }
    /// 상위 탭 이름 — 안에서 도감/포획 로그를 세그먼트로 전환하므로 둘을 아우르는 말이어야 한다.
    /// (ko 가 "도감"이면 탭과 세그먼트가 같은 이름이 돼 en/ja 의 Collection/コレクション 과도 어긋난다.)
    var collection: String { t("컬렉션", "Collection", "コレクション", "Colección", "Collection", "Coleção", "Sammlung", "Коллекция", "收藏") }

    var costUnavailable: String { t("계산 불가", "Unavailable", "計算不可", "No disponible", "Indisponible", "Indisponível", "Nicht verfügbar", "Недоступно", "无法计算") }
    var costEstimateHint: String { t("모델 단가로 환산한 추정 비용입니다. 구독료나 실제 청구액이 아닙니다.", "Estimated from model token rates; not a subscription fee or invoice. Service-tier and other unlogged charges are excluded.", "モデル単価による推定です。購読料や実際の請求額ではありません。", "Estimación por tarifas del modelo; no es la cuota ni la factura real.", "Estimation selon les tarifs du modèle, pas un abonnement ni une facture.", "Estimativa pelas tarifas do modelo; não é assinatura nem fatura.", "Schätzung anhand der Modellpreise, keine Abogebühr oder Rechnung.", "Оценка по тарифам моделей за токены — не плата за подписку и не счёт. Наценки за уровень обслуживания и другие незаписанные расходы не учтены.", "按模型的 Token 单价估算，并非订阅费或实际账单。不包含服务等级附加费等未记录的费用。") }
    var costReportedHint: String { t("도구가 기록한 비용입니다. 실제 청구액과 다를 수 있습니다.", "Cost recorded by the tool; it may differ from the actual bill.", "ツールが記録したコストです。実際の請求額とは異なる場合があります。", "Coste registrado por la herramienta; puede diferir de la factura.", "Coût enregistré par l’outil, pouvant différer de la facture.", "Custo registrado pela ferramenta; pode diferir da fatura.", "Vom Tool gemeldete Kosten; die Rechnung kann abweichen.", "Стоимость по данным инструмента; счёт может отличаться.", "由工具记录的费用，可能与实际账单不同。") }
    var costUnavailableHint: String { t("비용 기록이나 확인된 단가·토큰 구분이 없어 계산할 수 없습니다.", "No usable cost record or verified model rate and token breakdown is available.", "コスト記録、確認済み単価、またはトークン内訳がないため計算できません。", "Faltan el coste, la tarifa verificada o el desglose de tokens.", "Coût, tarif vérifié ou détail des tokens indisponible.", "Faltam custo, tarifa verificada ou detalhamento de tokens.", "Kostenangabe, bestätigter Preis oder Token-Aufteilung fehlen.", "Нет записи о стоимости, а также проверенного тарифа модели и разбивки по токенам.", "缺少可用的费用记录，或经确认的模型单价及 Token 明细，无法计算。") }
    var costPartialHint: String { t("일부 사용량은 계산할 수 없어 제외했습니다. 표시 금액은 계산 가능한 부분의 합계이며 청구액이 아닙니다.", "Some usage could not be priced and is excluded. This is the known portion of usage cost, not an invoice.", "計算できない使用量を除いた部分合計です。請求額ではありません。", "Total parcial: excluye uso sin precio; no es una factura.", "Total partiel hors usage non chiffrable, pas une facture.", "Total parcial sem o uso não calculável; não é uma fatura.", "Teilsumme ohne nicht berechenbare Nutzung, keine Rechnung.", "Часть расхода не удалось оценить, она исключена. Показана стоимость только известной части — это не счёт.", "已排除无法估价的用量。此处仅合计可计算的费用，并非实际账单。") }

    // MARK: 헤더 (오늘/주/월)
    var todayTokens: String { t("오늘 사용한 토큰", "Today's tokens", "本日のトークン", "Tokens de hoy", "Tokens du jour", "Tokens de hoje", "Heute verbrauchte Tokens", "Токены за сегодня", "今日 Token 用量") }
    var today: String { t("오늘", "Today", "今日", "Hoy", "Aujourd'hui", "Hoje", "Heute", "Сегодня", "今日") }
    func unattributedClaudeUsage(_ tokens: String) -> String {
        t("이번 달 계정 미확인: \(tokens)", "Not linked to an account this month: \(tokens)", "今月アカウント不明: \(tokens)",
          "Sin cuenta asociada este mes: \(tokens)", "Non rattaché à un compte ce mois-ci : \(tokens)",
          "Sem conta associada neste mês: \(tokens)", "Diesen Monat keinem Konto zugeordnet: \(tokens)", "Без привязки к аккаунту в этом месяце: \(tokens)", "本月未关联账户的用量：\(tokens)")
    }
    var thisWeek: String { t("이번 주", "This week", "今週", "Esta semana", "Cette semaine", "Esta semana", "Diese Woche", "Эта неделя", "本周") }
    var thisMonth: String { t("이번 달", "This month", "今月", "Este mes", "Ce mois-ci", "Este mês", "Dieser Monat", "Этот месяц", "本月") }
    /// 일별 추이 막대 행의 제목. 범위가 "이번 달"임을 문구에 담는다 — 롤링 30일로 읽히면 안 된다.
    /// de 는 "Täglich diesen Monat" 이 캡션 폭을 넘겨 줄바꿈된다(실측 79.5pt vs 66.5pt) →
    /// `weekly` 의 fr "Hebdo" 와 같은 이유로 줄인다. 바로 위 줄이 "Dieser Monat" 이라 문맥은 남는다.
    var dailyTrend: String { t("이번 달 일별", "Daily this month", "今月の日別",
                               "Diario de este mes", "Par jour ce mois-ci", "Diário deste mês",
                               "Täglich",
                               "По дням", "本月每日用量") }
    var dailyTrendPeriod: String { t("일별 추이 기간", "Daily trend period", "日別推移の期間",
                                     "Período de tendencia diaria", "Période de tendance quotidienne", "Período de tendência diária",
                                     "Täglicher Trendzeitraum",
                                     "Период тренда", "每日趋势时段") }
    var dailyTrend7d: String { t("최근 7일", "Last 7 days", "直近7日",
                                 "Últimos 7 días", "7 derniers jours", "Últimos 7 dias",
                                 "Letzte 7 Tage",
                                 "За 7 дней", "最近 7 天") }
    var dailyTrend14d: String { t("최근 14일", "Last 14 days", "直近14日",
                                  "Últimos 14 días", "14 derniers jours", "Últimos 14 dias",
                                  "Letzte 14 Tage",
                                  "За 14 дней", "最近 14 天") }
    var dailyTrend21d: String { t("최근 21일", "Last 21 days", "直近21日",
                                  "Últimos 21 días", "21 derniers jours", "Últimos 21 dias",
                                  "Letzte 21 Tage",
                                  "За 21 день", "最近 21 天") }
    var dailyTrendMonth: String { t("이번 달", "This month", "今月",
                                    "Este mes", "Ce mois-ci", "Este mês",
                                    "Dieser Monat",
                                    "Этот месяц", "本月") }

    func title(for window: DailyTrendWindow) -> String {
        switch window {
        case .d7: return dailyTrend7d
        case .d14: return dailyTrend14d
        case .d21: return dailyTrend21d
        case .month: return dailyTrendMonth
        }
    }
    /// 추이의 최댓값 라벨 — 막대 높이가 상대값이라 절대 스케일을 한 군데는 적어줘야 한다.
    var peakDay: String { t("최다", "Peak", "最多", "Máx.", "Max.", "Máx.", "Max.", "Макс.", "峰值") }
    /// 최근 16주 히트맵의 제목. 막대 제목보다 짧게 둔다 — 캡션 한 줄에 리드아웃(날짜·토큰·비용)과
    /// 최댓값이 같이 들어가야 한다. 숫자는 `ActivityHeatmapMetrics.weeks` 와 맞춘다
    /// (`ActivityVisualizationTests` 가 대조한다).
    var recentHeatmap: String {
        t("최근 16주", "16 weeks", "16週間", "16 semanas", "16 semaines", "16 semanas", "16 Wochen",
          "16 недель", "最近 16 周")
    }
    /// 활동 시각화를 클릭으로 바꿀 수 있다는 안내(툴팁). 클릭 순환은 발견성이 낮아
    /// 점(`PageDots`)과 이 툴팁이 유일한 단서다.
    var activitySwitchHint: String {
        t("클릭해서 다른 표시로 전환", "Click to switch the view", "クリックで表示を切り替え",
          "Haz clic para cambiar la vista", "Cliquez pour changer d'affichage",
          "Clique para alternar a exibição", "Zum Wechseln der Ansicht klicken",
          "Нажмите, чтобы сменить вид", "点击切换视图")
    }

    // MARK: 한도 섹션
    var limitsOfficial: String { t("한도 (공식)", "Limits (official)", "上限（公式）", "Límites (oficial)", "Limites (officiel)", "Limites (oficiais)", "Limits (offiziell)", "Лимиты (официальные)", "额度（官方）") }
    var fiveHourNotStarted: String { t("다음 메시지부터 시작", "Starts with your next message", "次のメッセージから開始", "Empieza con tu próximo mensaje", "Démarre au prochain message", "Começa na próxima mensagem", "Beginnt mit der nächsten Nachricht", "Начнётся со следующего сообщения", "从下一条消息开始") }
    var fiveHourSession: String { t("5시간 세션", "5-hour session", "5時間セッション", "Sesión de 5 horas", "Session de 5 h", "Sessão de 5 horas", "5-Stunden-Sitzung", "5-часовая сессия", "5 小时额度") }
    var weekly: String { t("주간", "Weekly", "週間", "Semanal", "Hebdo", "Semanal", "Wöchentlich", "Неделя", "每周") }
    var weeklyOpus: String { t("주간 Opus", "Weekly Opus", "週間 Opus", "Opus semanal", "Opus hebdo", "Opus semanal", "Opus – wöchentlich", "Opus — неделя", "每周 Opus") }
    var weeklySonnet: String { t("주간 Sonnet", "Weekly Sonnet", "週間 Sonnet", "Sonnet semanal", "Sonnet hebdo", "Sonnet semanal", "Sonnet – wöchentlich", "Sonnet — неделя", "每周 Sonnet") }
    var claudeCurrentBlock: String { t("Claude 현재 5h 블록", "Claude current 5h block", "Claude 現在の5hブロック", "Bloque actual de 5h de Claude", "Bloc 5 h actuel de Claude", "Bloco atual de 5h do Claude", "Aktueller 5-Stunden-Block von Claude", "Текущий 5-часовой блок Claude", "Claude 当前 5 小时时段") }
    var reset: String { t("리셋", "Reset", "リセット", "Reinicio", "Réinit.", "Renovação", "Zurücksetzen", "Сброс", "重置") }
    /// 페이스 눈금 툴팁. "적정 사용량"으로 부르지 않는다 — 덜 쓰라는 권고가 아니라 "이 속도면 리셋
    /// 전에 소진된다"는 기준선이고, 창을 다 채워 쓸 이유가 없는 날에 규범으로 읽히면 안 된다.
    func paceHint(_ percent: String) -> String {
        t("페이스 — 창 시간만큼 균등하게 썼다면 지금 \(percent)입니다.",
          "Pace — an even burn across this window would sit at \(percent) now.",
          "ペース — この枠を均等に使っていれば今は \(percent) です。",
          "Ritmo: un consumo uniforme en esta ventana estaría en \(percent) ahora.",
          "Rythme — une consommation régulière sur cette fenêtre serait à \(percent).",
          "Ritmo — um consumo uniforme nesta janela estaria em \(percent) agora.",
          "Tempo – bei gleichmäßigem Verbrauch in diesem Fenster wären es jetzt \(percent).",
          "Темп — при равномерном расходе в этом окне сейчас было бы \(percent).", "消耗进度：若在此时段内均匀使用，当前应为 \(percent)。")
    }
    /// 페이스 대비 단계 이름. paceHint 와 같은 이유로 "적정"처럼 규범적인 말은 피하고
    /// 소진 속도만 묘사한다.
    func paceTier(_ tier: PaceTier) -> String {
        switch tier {
        case .wayUnder: return t("여유 많음", "Well under pace", "かなり余裕", "Muy por debajo del ritmo", "Bien sous le rythme", "Bem abaixo do ritmo", "Deutlich unter Tempo", "Намного медленнее темпа", "远低于进度")
        case .under: return t("여유", "Under pace", "余裕あり", "Por debajo del ritmo", "Sous le rythme", "Abaixo do ritmo", "Unter Tempo", "Медленнее темпа", "低于进度")
        case .onPace: return t("페이스대로", "On pace", "ペース通り", "Al ritmo", "Dans le rythme", "No ritmo", "Im Tempo", "В темпе", "符合进度")
        case .slightlyOver: return t("조금 빠름", "Slightly fast", "やや速い", "Algo rápido", "Un peu rapide", "Um pouco rápido", "Etwas schnell", "Чуть быстрее", "稍快")
        case .over: return t("빠름", "Fast", "速い", "Rápido", "Rapide", "Rápido", "Schnell", "Быстро", "较快")
        case .wayOver: return t("매우 빠름", "Very fast", "とても速い", "Muy rápido", "Très rapide", "Muito rápido", "Sehr schnell", "Очень быстро", "很快")
        }
    }
    /// 페이스 대비 차이(%p). **쓴 양**으로 말한다 — "앞섬/위" 같은 위치 표현은 잔량 모드에서
    /// 채움이 마커보다 짧게 그려질 때 방향이 반대로 읽힌다(#286 부류). 0 이면 문구 없음.
    /// 유럽어는 단계 이름("Under pace")이 이미 "페이스"를 말하므로 여기선 반복하지 않는다.
    func paceDelta(_ points: Int) -> String? {
        if points > 0 {
            return t("페이스보다 \(points)%p 더 씀", "\(points) pts more used", "ペースより\(points)pt多く使用",
                     "\(points) pts más de uso", "\(points) pts de plus utilisés",
                     "\(points) p.p. a mais de uso", "\(points) Pkt. mehr verbraucht", "потрачено на \(points) п.п. больше", "多用 \(points) 个百分点")
        }
        if points < 0 {
            let n = -points
            return t("페이스보다 \(n)%p 덜 씀", "\(n) pts less used", "ペースより\(n)pt少なく使用",
                     "\(n) pts menos de uso", "\(n) pts de moins utilisés",
                     "\(n) p.p. a menos de uso", "\(n) Pkt. weniger verbraucht", "потрачено на \(n) п.п. меньше", "少用 \(n) 个百分点")
        }
        return nil
    }
    var limitReached: String { t("한도 도달", "Limit reached", "上限到達", "Límite alcanzado", "Limite atteinte", "Limite atingido", "Limit erreicht", "Лимит исчерпан", "已达上限") }
    var personalSpendLimit: String { t("개인 사용 한도", "Personal spend limit", "個人利用上限", "Límite de gasto personal", "Limite de dépense personnelle", "Limite de gasto pessoal", "Persönliches Ausgabenlimit", "Личный лимит расходов", "个人消费上限") }
    var staleLimits: String { t("갱신 지연", "Stale", "更新遅延", "Desactualizado", "Périmé", "Desatualizado", "Nicht aktuell", "Устарело", "数据已过期") }
    var refresh: String { t("갱신", "Refresh", "更新", "Actualizar", "Actualiser", "Atualizar", "Aktualisieren", "Обновить", "刷新") }
    var limitsTapToLoad: String { t("공식 한도 불러오기", "Load official limits", "公式上限を読み込む", "Cargar límites oficiales", "Charger les limites officielles", "Carregar limites oficiais", "Offizielle Limits laden", "Загрузить официальные лимиты", "加载官方额度") }

    /// 프로바이더 상태 페이지 인시던트 지표 → 현지화 라벨(표시 전용).
    func providerStatusLabel(_ indicator: ProviderStatusIndicator) -> String {
        switch indicator {
        case .operational: return t("정상", "Operational", "正常", "Operativo", "Opérationnel", "Operacional", "Betriebsbereit", "Работает штатно", "运行正常")
        case .minor:       return t("일부 장애", "Minor issues", "一部障害", "Problemas menores", "Problèmes mineurs", "Problemas menores", "Kleinere Störungen", "Небольшие сбои", "轻微故障")
        case .major:       return t("장애", "Major outage", "障害", "Interrupción grave", "Panne majeure", "Interrupção grave", "Großer Ausfall", "Серьёзный сбой", "严重故障")
        case .critical:    return t("심각한 장애", "Critical outage", "重大障害", "Interrupción crítica", "Panne critique", "Interrupção crítica", "Kritischer Ausfall", "Критический сбой", "重大故障")
        case .maintenance: return t("점검 중", "Maintenance", "メンテナンス", "Mantenimiento", "Maintenance", "Manutenção", "Wartung", "Техобслуживание", "维护中")
        case .unknown:     return t("상태 불명", "Status unknown", "状態不明", "Estado desconocido", "État inconnu", "Status desconhecido", "Status unbekannt", "Статус неизвестен", "状态未知")
        }
    }
    func plan(_ p: String) -> String { t("플랜 \(p)", "Plan \(p)", "プラン \(p)", "Plan \(p)", "Forfait \(p)", "Plano \(p)", "Tarif \(p)", "Тариф \(p)", "套餐 \(p)") }
    func limitsAccount(_ a: String) -> String { t("계정 \(a)", "Account \(a)", "アカウント \(a)", "Cuenta \(a)", "Compte \(a)", "Conta \(a)", "Konto \(a)", "Аккаунт \(a)", "账户 \(a)") }
    func forecastReach(_ time: String) -> String {
        t("현재 속도면 \(time) 한도 도달", "At current rate, limit hit at \(time)", "現在のペースで \(time) に上限到達", "Al ritmo actual, límite alcanzado a las \(time)", "À ce rythme, limite atteinte à \(time)", "No ritmo atual, limite atingido às \(time)", "Bei diesem Tempo erreichst du das Limit um \(time)", "При текущем темпе лимит будет исчерпан в \(time)", "按当前速度，将于 \(time) 用尽额度")
    }
    var forecastNoReach: String {
        t("현재 속도로는 리셋 전 한도 도달 없음", "Won't hit limit before reset at current rate", "現在のペースではリセット前に上限到達なし", "Al ritmo actual, no alcanzarás el límite antes del reinicio", "À ce rythme, tu n'atteindras pas la limite avant la réinit.", "No ritmo atual, você não vai bater o limite antes da renovação", "Bei diesem Tempo erreichst du das Limit nicht vor dem Zurücksetzen", "При текущем темпе лимита хватит до сброса", "按当前速度，重置前不会用尽额度")
    }

    /// Claude oauth/usage 신형 limits[] 엔트리 이름 — kind + 모델 스코프 기반.
    func claudeLimitEntry(kind: String?, model: String?) -> String {
        switch kind {
        case "session": return fiveHourSession
        case "weekly_all": return weekly
        case "weekly_scoped":
            // 모델명이 없으면 레거시 "주간" 행과 이름이 겹치므로 scoped 임을 구분 표기
            guard let model else { return t("주간 (모델별)", "Weekly (scoped)", "週間（モデル別）", "Semanal (por modelo)", "Hebdo (par modèle)", "Semanal (por modelo)", "Wöchentlich (pro Modell)", "Неделя (по моделям)", "每周（指定范围）") }
            return t("주간 \(model)", "Weekly \(model)", "週間 \(model)", "Semanal \(model)", "Hebdo \(model)", "Semanal \(model)", "\(model) – wöchentlich", "\(model) — неделя", "每周 \(model)")
        default:
            let base = kind ?? "limit"
            let name = model.map { " \($0)" } ?? ""
            return base.replacingOccurrences(of: "_", with: " ") + name
        }
    }

    /// Codex 한도 윈도우 이름 (windowDurationMins 기반). 알림·팝오버 공통.
    func codexWindow(_ mins: Int?) -> String {
        switch mins {
        case 300: return fiveHourSession
        case 10_080: return weekly
        case let m? where m >= 60 && m % 60 == 0:
            let h = m / 60
            return t("\(h)시간", "\(h)h", "\(h)時間", "\(h)h", "\(h) h", "\(h)h", "\(h) Std.", "\(h) ч", "\(h) 小时")
        case let m?: return t("\(m)분", "\(m)m", "\(m)分", "\(m)m", "\(m) min", "\(m) min", "\(m) Min.", "\(m) мин", "\(m) 分钟")
        case nil: return t("한도", "Limit", "上限", "Límite", "Limite", "Limite", "Limit", "Лимит", "额度")
        }
    }

    /// Antigravity 한도 그룹 및 윈도우 이름
    var antigravityGeminiGroup: String { t("Gemini 모델군", "Gemini Models", "Gemini モデル群", "Modelos Gemini", "Modèles Gemini", "Modelos Gemini", "Gemini-Modelle", "Модели Gemini", "Gemini 模型") }
    var antigravityThirdPartyGroup: String { t("Claude & GPT 모델군", "Claude & GPT Models", "Claude & GPT モデル群", "Modelos Claude y GPT", "Modèles Claude et GPT", "Modelos Claude e GPT", "Claude- & GPT-Modelle", "Модели Claude и GPT", "Claude 和 GPT 模型") }
    /// API `displayName` ("Gemini Models", "Claude and GPT models", …) → 앱 언어 라벨.
    /// 팝오버·한도 알림·사탕 알림·펫 버블이 같은 매핑을 써야 한 화면 두 언어가 안 난다(#322).
    /// 판정은 `AntigravityRateLimitStatus.geminiGroup` / `thirdPartyGroup` 과 같은 축(gemini /
    /// claude|gpt|3p). 모르는 이름은 API 문자열을 그대로 둔다.
    func antigravityGroupTitle(_ displayName: String) -> String {
        if displayName.localizedCaseInsensitiveContains("gemini") { return antigravityGeminiGroup }
        if displayName.localizedCaseInsensitiveContains("claude")
            || displayName.localizedCaseInsensitiveContains("gpt")
            || displayName.localizedCaseInsensitiveContains("3p") {
            return antigravityThirdPartyGroup
        }
        return displayName
    }
    func antigravityWindow(window: String?, bucketId: String) -> String {
        if window == "5h" || bucketId.contains("5h") {
            return fiveHourSession
        }
        if window == "weekly" || bucketId.contains("weekly") {
            return weekly
        }
        return t("한도", "Limit", "上限", "Límite", "Limite", "Limite", "Limit", "Лимит", "额度")
    }

    // MARK: 푸터
    var refreshNow: String { t("지금 새로고침", "Refresh now", "今すぐ更新", "Actualizar ahora", "Actualiser maintenant", "Atualizar agora", "Jetzt aktualisieren", "Обновить сейчас", "立即刷新") }
    var updated: String { t("갱신", "Updated", "更新", "Actualizado", "Mis à jour", "Atualizado", "Aktualisiert", "Обновлено", "更新于") }
    var settings: String { t("설정", "Settings", "設定", "Ajustes", "Réglages", "Ajustes", "Einstellungen", "Настройки", "设置") }
    var tokenInput: String { t("입력", "Input", "入力", "Entrada", "Entrée", "Entrada", "Eingabe", "Ввод", "输入") }
    var tokenOutput: String { t("출력", "Output", "出力", "Salida", "Sortie", "Saída", "Ausgabe", "Вывод", "输出") }
    var tokenCacheWrite: String { t("캐시 쓰기", "Cache write", "キャッシュ書込", "Escritura caché", "Écriture cache", "Gravação cache", "Cache schreiben", "Запись в кэш", "缓存写入") }
    var tokenCacheRead: String { t("캐시 읽기", "Cache read", "キャッシュ読込", "Lectura caché", "Lecture cache", "Leitura cache", "Cache lesen", "Чтение кэша", "缓存读取") }
    var website: String { t("웹사이트", "Website", "ウェブサイト", "Sitio web", "Site web", "Site", "Website", "Сайт", "网站") }
    var sponsor: String { t("후원", "Sponsor", "支援", "Apoyar", "Soutenir", "Apoiar", "Unterstützen", "Поддержать", "赞助") }
    var evolutionScrollPrevious: String { t("이전 진화 보기", "Show previous evolutions", "前の進化を見る", "Ver evoluciones anteriores", "Voir les évolutions précédentes", "Ver evoluções anteriores", "Vorherige Entwicklungen anzeigen", "Показать предыдущие эволюции", "显示之前的进化") }
    var evolutionScrollNext: String { t("다음 진화 보기", "Show next evolutions", "次の進化を見る", "Ver evoluciones siguientes", "Voir les évolutions suivantes", "Ver próximas evoluções", "Nächste Entwicklungen anzeigen", "Показать следующие эволюции", "显示之后的进化") }

    var back: String { t("뒤로", "Back", "戻る", "Atrás", "Retour", "Voltar", "Zurück", "Назад", "返回") }

    // MARK: Usage recap
    var recapOpen: String { t("사용량 돌아보기", "Usage recap", "使用量のふりかえり", "Resumen de uso", "Récap d'utilisation", "Resumo de uso", "Nutzungsrückblick", "Итоги расхода", "用量回顾") }
    var recapDetails: String { t("상세", "Details", "詳細", "Detalle", "Détails", "Detalhes", "Details", "Детали", "详情") }
    var recapTokensUnit: String { t("토큰", "tokens", "トークン", "tokens", "tokens", "tokens", "Tokens", "токенов", "Token") }
    func recapScopeName(_ scope: RecapScope) -> String {
        switch scope {
        case .week: t("주간", "Week", "週", "Semana", "Semaine", "Semana", "Woche", "Неделя", "周")
        case .month: t("월간", "Month", "月", "Mes", "Mois", "Mês", "Monat", "Месяц", "月")
        case .year: t("연간", "Year", "年", "Año", "Année", "Ano", "Jahr", "Год", "年")
        }
    }
    /// Shown under a running period, whose chip compares the same number of days.
    func recapCompareSoFar(_ scope: RecapScope) -> String {
        switch scope {
        case .week: t("지난주 같은 기간과 비교", "Compared with the same days last week", "先週の同じ期間と比較",
                      "Comparado con los mismos días de la semana pasada", "Comparé aux mêmes jours de la semaine dernière",
                      "Comparado com os mesmos dias da semana passada", "Verglichen mit denselben Tagen der Vorwoche", "По сравнению с теми же днями прошлой недели", "与上周同期相比")
        case .month: t("지난달 같은 기간과 비교", "Compared with the same days last month", "先月の同じ期間と比較",
                       "Comparado con los mismos días del mes pasado", "Comparé aux mêmes jours du mois dernier",
                       "Comparado com os mesmos dias do mês passado", "Verglichen mit denselben Tagen des Vormonats", "По сравнению с теми же днями прошлого месяца", "与上月同期相比")
        case .year: t("작년 같은 기간과 비교", "Compared with the same days last year", "昨年の同じ期間と比較",
                      "Comparado con los mismos días del año pasado", "Comparé aux mêmes jours de l'an dernier",
                      "Comparado com os mesmos dias do ano passado", "Verglichen mit denselben Tagen des Vorjahres", "По сравнению с теми же днями прошлого года", "与去年同期相比")
        }
    }
    func recapCurrentPeriod(_ scope: RecapScope) -> String {
        switch scope {
        case .week: thisWeek
        case .month: thisMonth
        case .year: t("올해", "This year", "今年", "Este año", "Cette année", "Este ano", "Dieses Jahr", "Этот год", "今年")
        }
    }
    var recapPrevious: String { t("이전", "Previous", "前へ", "Anterior", "Précédent", "Anterior", "Vorherige", "Назад", "上一个") }
    var recapNext: String { t("다음", "Next", "次へ", "Siguiente", "Suivant", "Próximo", "Nächste", "Вперёд", "下一个") }
    var recapBestDay: String { t("최고의 날", "Best day", "最高の日", "Mejor día", "Meilleur jour", "Melhor dia", "Bester Tag", "Лучший день", "用量最高日") }
    var recapActiveDays: String { t("활동한 날", "Active days", "稼働日", "Días activos", "Jours actifs", "Dias ativos", "Aktive Tage", "Активных дней", "活跃天数") }
    var recapBestStreak: String { t("최장 연속", "Best streak", "最長連続", "Mejor racha", "Meilleure série", "Melhor sequência", "Beste Serie", "Лучшая серия", "最长连续天数") }
    /// Current-streak badge tooltip. The number sits inside the sentence, so word order is left to
    /// each language.
    func streakDays(_ count: Int) -> String {
        t("\(count)일 연속 사용", "\(count)-day streak", "\(count)日連続", "Racha de \(count) días",
          "Série de \(count) jours", "\(count) dias seguidos", "\(count) Tage in Folge",
          "\(count) дн. подряд", "连续使用 \(count) 天")
    }
    /// The same while today has no usage yet: the run is intact but ends yesterday. Says what keeps
    /// it going instead of implying it is already lost.
    func streakDaysPending(_ count: Int) -> String {
        t("\(count)일 연속 — 오늘 사용하면 이어집니다", "\(count)-day streak — use it today to keep it going",
          "\(count)日連続 — 今日使えば続きます", "Racha de \(count) días: úsalo hoy para mantenerla",
          "Série de \(count) jours — utilisez-le aujourd'hui pour la garder",
          "\(count) dias seguidos — use hoje para manter",
          "\(count) Tage in Folge – heute nutzen, um sie zu halten",
          "\(count) дн. подряд — используйте сегодня, чтобы не прервать", "已连续使用 \(count) 天，今天使用即可延续")
    }
    var recapGraduates: String { t("졸업", "Graduated", "卒業", "Graduados", "Diplômés", "Formados", "Abschlüsse", "Выпускники", "已毕业") }
    var recapNoData: String { t("기록 없음", "no data", "記録なし", "sin datos", "pas de données", "sem dados", "keine Daten", "нет данных", "无数据") }
    func recapDays(_ count: Int) -> String {
        t("\(count)일", "\(count)d", "\(count)日", "\(count) d", "\(count) j", "\(count) d", "\(count) T", "\(count) дн.", "\(count) 天")
    }
    func recapBestDayLine(_ day: String, _ tokens: String) -> String {
        t("최고의 날은 \(day) — \(tokens) 토큰.",
          "Your best day was \(day) — \(tokens) tokens.",
          "最高の日は \(day)、\(tokens) トークン。",
          "Tu mejor día fue el \(day): \(tokens) tokens.",
          "Ton meilleur jour, c'était \(day) : \(tokens) tokens.",
          "Seu melhor dia foi \(day): \(tokens) tokens.",
          "Dein bester Tag war \(day) — \(tokens) Tokens.",
          "Лучший день — \(day), токенов: \(tokens).", "用量最高的一天是 \(day)，共使用 \(tokens) Token。")
    }
    var recapNoGraduates: String {
        t("이 기간에 졸업한 포켓몬이 없어요.", "No graduation in this period.", "この期間の卒業はありません。",
          "Ninguna graduación en este periodo.", "Aucun diplômé sur cette période.",
          "Nenhuma formatura neste período.", "Kein Abschluss in diesem Zeitraum.", "За этот период выпускников нет.", "此时段内没有宝可梦毕业。")
    }

    var generalSectionTitle: String { t("일반", "General", "一般", "General", "Général", "Geral", "Allgemein", "Основные", "通用") }
    var menuBarSectionTitle: String { t("메뉴바에 표시", "Show in menu bar", "メニューバーに表示", "Mostrar en la barra de menús", "Afficher dans la barre des menus", "Mostrar na barra de menus", "In der Menüleiste anzeigen", "Показывать в строке меню", "菜单栏显示") }
    var advancedSectionTitle: String { t("고급", "Advanced", "詳細", "Avanzado", "Avancé", "Avançado", "Erweitert", "Дополнительно", "高级") }
    var advancedDisclosureLabel: String { t("고급 설정 · 진단", "Advanced · diagnostics", "詳細設定・診断", "Avanzado · diagnóstico", "Avancé · diagnostics", "Avançado · diagnóstico", "Erweitert · Diagnose", "Дополнительно · диагностика", "高级 · 诊断") }
    var aboutSupportSectionTitle: String { t("정보 & 지원", "About & Support", "情報とサポート", "Acerca de y soporte", "À propos et assistance", "Sobre e suporte", "Info & Support", "О приложении и поддержка", "关于与支持") }
    var quit: String { t("종료", "Quit", "終了", "Salir", "Quitter", "Encerrar", "Beenden", "Завершить", "退出") }

    // MARK: 설정
    var refreshInterval: String { t("새로고침 간격", "Refresh interval", "更新間隔", "Intervalo de actualización", "Intervalle d'actualisation", "Intervalo de atualização", "Aktualisierungsintervall", "Интервал обновления", "刷新间隔") }
    var language: String { t("언어", "Language", "言語", "Idioma", "Langue", "Idioma", "Sprache", "Язык", "语言") }
    var menuBarItems: String { t("메뉴바 표시 항목 (복수 선택)", "Menu bar items (multi-select)", "メニューバー表示項目（複数選択）", "Elementos de la barra de menús (selección múltiple)", "Éléments de la barre des menus (sélection multiple)", "Itens da barra de menus (seleção múltipla)", "Elemente der Menüleiste (Mehrfachauswahl)", "Элементы строки меню (можно несколько)", "菜单栏项目（可多选）") }
    var todayTokensShort: String { t("오늘 토큰", "Today's tokens", "本日のトークン", "Tokens de hoy", "Tokens du jour", "Tokens de hoje", "Heutige Tokens", "Токены за сегодня", "今日 Token 用量") }
    var todayCost: String { t("오늘 비용 ($)", "Today's cost ($)", "本日のコスト ($)", "Coste de hoy ($)", "Coût du jour ($)", "Custo de hoje ($)", "Heutige Kosten ($)", "Стоимость за сегодня ($)", "今日费用（$）") }
    var limitPercent: String { t("한도 %", "Limit %", "上限 %", "Límite %", "Limite %", "Limite %", "Limit %", "Лимит, %", "额度百分比") }
    var pokemonGrowthPercent: String {
        t("포켓몬 성장률", "Pokémon growth %", "ポケモンの成長率", "Crecimiento del Pokémon %",
          "Croissance du Pokémon %", "Crescimento do Pokémon %", "Pokémon-Wachstum %", "Рост покемона, %", "宝可梦成长百分比")
    }
    var pokemonGrowthPercentHint: String {
        t("키우는 알의 부화 또는 포켓몬의 다음 진화·졸업 진행률",
          "Progress toward hatching or your companion's next evolution or graduation",
          "育てているタマゴの孵化、またはポケモンの次の進化・卒業までの進捗",
          "Progreso hasta la eclosión o la próxima evolución o graduación de tu compañero",
          "Progression vers l'éclosion ou la prochaine évolution ou le diplôme de ton compagnon",
          "Progresso até a eclosão ou a próxima evolução ou formatura do seu companheiro",
          "Fortschritt bis zum Schlüpfen oder zur nächsten Entwicklung oder zum Abschied deines Begleiters",
          "Прогресс до вылупления, следующей эволюции или выпуска вашего покемона", "孵化、下一次进化或毕业的进度")
    }
    func menuGrowthProgress(_ percent: Int, isEgg: Bool) -> String {
        if isEgg {
            return t("부화 \(percent)%", "Hatch \(percent)%", "孵化 \(percent)%", "Eclosión \(percent)%",
                     "Éclosion \(percent)%", "Eclosão \(percent)%", "Schlüpfen \(percent)%", "Вылупление \(percent)%", "孵化 \(percent)%")
        }
        return t("성장 \(percent)%", "Growth \(percent)%", "成長 \(percent)%", "Crecimiento \(percent)%",
                 "Croissance \(percent)%", "Crescimento \(percent)%", "Wachstum \(percent)%", "Рост \(percent)%", "成长 \(percent)%")
    }
    var menuLimitColor: String {
        t("퍼센트 색상", "Percent color", "パーセントの色", "Color del porcentaje", "Couleur du pourcentage",
          "Cor da porcentagem", "Prozentfarbe", "Цвет процентов", "百分比颜色")
    }
    var menuLimitColorHint: String {
        t("팝오버 한도 게이지와 같은 색", "Same colors as the popover limit gauges",
          "ポップオーバーの上限ゲージと同じ色", "Los mismos colores que los medidores de límite",
          "Les mêmes couleurs que les jauges de limite", "As mesmas cores dos medidores de limite",
          "Dieselben Farben wie die Limit-Balken",
          "Те же цвета, что у шкал лимитов во всплывающем окне", "与弹出窗口的额度条使用相同颜色")
    }
    func menuLimitColorMode(_ mode: UsageStore.MenuLimitColorMode) -> String {
        switch mode {
        case .gauge:
            return t("게이지와 같게", "Match gauges", "ゲージと同じ", "Como los medidores",
                     "Comme les jauges", "Como os medidores", "Wie die Balken", "Как у шкал", "匹配额度条")
        case .attention:
            return t("주의 단계만", "Only when fast", "速いときだけ", "Solo si va rápido",
                     "Seulement si rapide", "Só quando rápido", "Nur wenn schnell", "Только при быстром темпе", "仅消耗较快时")
        case .off:
            return t("끔", "Off", "オフ", "Desactivado", "Désactivé", "Desligado", "Aus", "Выкл.", "关闭")
        }
    }
    var animationQualityLabel: String { t("애니메이션", "Animation", "アニメーション", "Animación", "Animation", "Animação", "Animation", "Анимация", "动画") }
    var animationQualityHint: String {
        t("부드러울수록 배터리를 더 씁니다", "Smoother uses more battery",
          "滑らかにするとバッテリー消費が増えます", "Más fluido consume más batería",
          "Plus fluide consomme plus de batterie", "Mais fluido consome mais bateria",
          "Flüssigere Animationen verbrauchen mehr Batterie",
          "Чем плавнее, тем больше расход батареи", "越流畅，耗电越多")
    }
    var animationPowerSaver: String { t("배터리 절약", "Power saver", "バッテリー優先", "Ahorro de batería", "Économie d'énergie", "Economia de bateria", "Energiesparmodus", "Экономия энергии", "省电") }
    var animationBalanced: String { t("기본", "Balanced", "標準", "Equilibrado", "Équilibré", "Equilibrado", "Ausgewogen", "Баланс", "均衡") }
    var animationSmooth: String { t("부드럽게", "Smooth", "滑らか", "Fluido", "Fluide", "Fluido", "Flüssig", "Плавность", "流畅") }
    var limitDisplayModeLabel: String { t("한도 표시 방식", "Limit display", "上限の表示", "Visualización del límite", "Affichage de la limite", "Exibição do limite", "Limit-Anzeige", "Показ лимитов", "额度显示") }
    var limitDisplayUsed: String { t("사용량", "Used", "使用量", "Usado", "Utilisé", "Usado", "Verbraucht", "Потрачено", "已用") }
    var limitDisplayRemaining: String { t("남은 양", "Remaining", "残量", "Restante", "Restant", "Restante", "Verbleibend", "Осталось", "剩余") }
    /// 팝오버 한도 행의 remaining 모드 표시 — %에 자기설명 접미사를 붙인다.
    func percentRemaining(_ percent: String) -> String {
        t("\(percent) 남음", "\(percent) left", "残り\(percent)", "\(percent) restante", "\(percent) restant", "\(percent) restante", "\(percent) übrig", "осталось \(percent)", "剩余 \(percent)")
    }
    var allOffHint: String { t("전부 끄면 캐릭터만 표시됩니다", "All off shows only the character", "すべてオフにするとキャラクターのみ表示", "Si desactivas todo, solo se mostrará el personaje", "Tout désactiver n'affiche que le personnage", "Se desativar tudo, só o personagem aparece", "Wenn du alles ausschaltest, wird nur das Pokémon angezeigt", "Если всё выключить, будет виден только персонаж", "全部关闭时仅显示角色") }
    // MARK: 대표 포켓몬
    var representativePokemonLabel: String {
        t("대표 포켓몬", "Representative Pokémon", "代表ポケモン", "Pokémon representativo", "Pokémon représentatif", "Pokémon representativo", "Repräsentatives Pokémon", "Основной покемон", "展示宝可梦")
    }
    var representativeFollowCurrent: String {
        t("현재 포켓몬 따라가기", "Follow current companion", "現在のポケモンに合わせる", "Seguir al compañero actual", "Suivre le compagnon actuel", "Seguir o companheiro atual", "Aktuellem Begleiter folgen", "Текущий компаньон", "跟随当前伙伴")
    }
    var representativeChooseFromDex: String {
        t("도감에서 선택…", "Choose in Pokédex…", "図鑑で選ぶ…", "Elegir en la Pokédex…", "Choisir dans le Pokédex…", "Escolher na Pokédex…", "Im Pokédex auswählen…", "Выбрать в Покедексе…", "从图鉴中选择…")
    }
    var representativeSet: String {
        t("대표로 설정", "Set as representative", "代表ポケモンに設定", "Establecer como representante", "Définir comme représentatif", "Definir como representante", "Als repräsentativ festlegen", "Сделать основным", "设为展示宝可梦")
    }
    var representativeBadge: String { t("대표", "Representative", "代表", "Representante", "Représentatif", "Representante", "Repräsentativ", "Основной", "展示中") }
    // MARK: 난이도
    var difficultySectionTitle: String { t("난이도", "Difficulty", "難易度", "Dificultad", "Difficulté", "Dificuldade", "Schwierigkeit", "Сложность", "难度") }
    var difficultyGrowthLabel: String { t("성장", "Growth", "成長", "Crecimiento", "Croissance", "Crescimento", "Wachstum", "Рост", "成长") }
    var difficultyShopLabel: String { t("상점 가격", "Shop prices", "ショップ価格", "Precios de la tienda", "Prix de la boutique", "Preços da loja", "Shop-Preise", "Цены в магазине", "商店价格") }
    var difficultyGrowthLowLabel: String { t("쉬움", "Easy", "やさしい", "Fácil", "Facile", "Fácil", "Leicht", "Легко", "简单") }
    var difficultyGrowthHighLabel: String { t("어려움", "Hard", "難しい", "Difícil", "Difficile", "Difícil", "Schwer", "Сложно", "困难") }
    var difficultyShopLowLabel: String { t("저렴", "Cheap", "安い", "Barato", "Pas cher", "Barato", "Günstig", "Дёшево", "便宜") }
    var difficultyShopHighLabel: String { t("비쌈", "Expensive", "高い", "Caro", "Cher", "Caro", "Teuer", "Дорого", "昂贵") }
    func difficultyScaleHint(low: String, high: String) -> String {
        t("낮추면 \(low), 높이면 \(high)", "Lower: \(low), higher: \(high)", "下げると\(low)、上げると\(high)",
          "Más bajo: \(low); más alto: \(high)", "Plus bas : \(low) ; plus haut : \(high)",
          "Mais baixo: \(low); mais alto: \(high)", "Niedriger: \(low), höher: \(high)", "Ниже: \(low), выше: \(high)", "最低：\(low)，最高：\(high)")
    }
    /// 슬라이더 옆 현재 배율 — 10%~200%, 1.0 = 100%.
    func difficultyValue(_ value: Double) -> String {
        let percent = value * 100
        if percent >= 10 { return String(format: "%.0f%%", percent) }
        if percent >= 1 { return String(format: "%.1f%%", percent) }
        return String(format: "%.2f%%", percent)
    }
    // MARK: 플로팅 펫
    var floatingPetSectionTitle: String { t("플로팅 펫", "Floating Pet", "フローティングペット", "Mascota flotante", "Compagnon flottant", "Mascote flutuante", "Schwebendes Pokémon", "Питомец на экране", "桌面伙伴") }
    var floatingPetEnableLabel: String { t("플로팅 펫 표시", "Show floating pet", "フローティングペットを表示", "Mostrar mascota flotante", "Afficher le compagnon flottant", "Mostrar mascote flutuante", "Schwebendes Pokémon anzeigen", "Показывать питомца на экране", "显示桌面伙伴") }
    var floatingPetHint: String {
        t("포켓몬이 화면 위에 떠 있어요 — 드래그로 위치를 옮길 수 있어요",
          "Your Pokémon floats over the screen — drag to reposition",
          "ポケモンが画面の上に浮かびます — ドラッグで移動できます",
          "Tu Pokémon flota sobre la pantalla — arrástralo para moverlo",
          "Ton Pokémon flotte au-dessus de l'écran — fais-le glisser pour le déplacer",
          "Seu Pokémon flutua sobre a tela — arraste para reposicionar",
          "Dein Pokémon schwebt über dem Bildschirm – zieh es an die gewünschte Stelle",
          "Покемон парит поверх окон — перетащите, чтобы переместить", "让宝可梦浮在桌面上，拖动即可调整位置")
    }
    var floatingPetSizeLabel: String { t("크기", "Size", "サイズ", "Tamaño", "Taille", "Tamanho", "Größe", "Размер", "大小") }
    /// 푸터 눈 아이콘의 툴팁(켜져 있을 때) — 켜는 쪽 문구는 floatingPetEnableLabel 을 그대로 쓴다.
    var floatingPetHideLabel: String {
        t("플로팅 펫 숨기기", "Hide floating pet", "フローティングペットを隠す", "Ocultar mascota flotante",
          "Masquer le compagnon flottant", "Ocultar mascote flutuante", "Schwebendes Pokémon ausblenden", "Скрыть питомца", "隐藏桌面伙伴")
    }
    /// 지금은 한도 알림만 말풍선으로 뜨지만, 알림 종류가 늘어도 이 라벨은 그대로 쓴다.
    var floatingPetBubbleAlertsLabel: String {
        t("말풍선으로 알림 받기", "Show notifications as bubbles", "通知を吹き出しで表示", "Mostrar notificaciones como globos", "Afficher les notifications en bulles", "Mostrar notificações em balões", "Benachrichtigungen als Sprechblasen anzeigen", "Показывать уведомления в облачке", "以气泡显示通知")
    }
    var floatingPetMenuOpen: String { t("토큰 바 열기", "Open Token Bar", "トークンバーを開く", "Abrir Token Bar", "Ouvrir Token Bar", "Abrir o Token Bar", "Token Bar öffnen", "Открыть Token Bar", "打开 Token Bar") }
    var floatingPetMenuHide: String {
        t("플로팅 펫 끄기", "Turn off floating pet", "フローティングペットをオフ", "Desactivar mascota flotante", "Désactiver le compagnon flottant", "Desativar mascote flutuante", "Schwebendes Pokémon ausschalten", "Выключить питомца на экране", "关闭桌面伙伴")
    }
    var floatingPetHeartsLabel: String {
        t("펫이 기분 좋아해요", "Your pet is happy", "ペットが喜んでいます", "Tu mascota está feliz", "Votre compagnon est content", "Seu mascote está feliz", "Dein Pokémon freut sich", "Питомцу приятно", "你的伙伴很开心")
    }
    func floatingPetHoverTokensOnly(_ tokens: String) -> String {
        t("오늘 \(tokens) 토큰", "Today: \(tokens) tokens", "今日: \(tokens) トークン", "Hoy: \(tokens) tokens", "Aujourd'hui : \(tokens) tokens", "Hoje: \(tokens) tokens", "Heute: \(tokens) Tokens", "Токенов сегодня: \(tokens)", "今日：\(tokens) Token")
    }
    /// Sulking for `hours` (3...47) — below that the companion is not sulking yet.
    func floatingPetHoverSulkHours(_ hours: Int) -> String {
        t("\(hours)시간째 삐져 있어요", "Sulking for \(hours) hours", "\(hours)時間ずっと拗ねています", "Enfurruñado desde hace \(hours) horas", "Boude depuis \(hours) heures", "Emburrado há \(hours) horas", "Schmollt seit \(hours) Stunden", "Обижен уже \(hours) ч.", "已闹别扭 \(hours) 小时")
    }
    /// Sulking for `days` (2 or more).
    func floatingPetHoverSulkDays(_ days: Int) -> String {
        t("\(days)일째 삐져 있어요", "Sulking for \(days) days", "\(days)日連続で拗ねています", "Enfurruñado desde hace \(days) días", "Boude depuis \(days) jours", "Emburrado há \(days) dias", "Schmollt seit \(days) Tagen", "Обижен уже \(days) дн.", "已闹别扭 \(days) 天")
    }
    func floatingPetHoverWithLimit(_ tokens: String, _ percent: String) -> String {
        t("오늘 \(tokens) 토큰 (한도 \(percent))",
          "Today: \(tokens) tokens (limit \(percent))",
          "今日: \(tokens) トークン（上限 \(percent)）",
          "Hoy: \(tokens) tokens (límite \(percent))",
          "Aujourd'hui : \(tokens) tokens (limite \(percent))",
          "Hoje: \(tokens) tokens (limite \(percent))",
          "Heute: \(tokens) Tokens (Limit \(percent))",
          "Токенов сегодня: \(tokens) (лимит \(percent))", "今日：\(tokens) Token（额度 \(percent)）")
    }
    var floatingPetAgentActivityLabel: String {
        t("에이전트 활동에 반응", "React to agent activity", "エージェントの動きに反応", "Reaccionar a la actividad del agente",
          "Réagir à l’activité de l’agent", "Reagir à atividade do agente", "Auf Agent-Aktivität reagieren", "Реагировать на работу агента", "响应智能体活动")
    }
    var floatingPetAgentActivityHint: String {
        t("코딩 에이전트가 poketokenbar:// 링크로 펫을 움직여요 — README 참고",
          "Coding agents trigger it with poketokenbar:// links — see the README",
          "コーディングエージェントが poketokenbar:// リンクで動かします — README 参照",
          "Los agentes de código lo activan con enlaces poketokenbar:// — consulta el README",
          "Les agents de code le pilotent via des liens poketokenbar:// — voir le README",
          "Agentes de código o acionam com links poketokenbar:// — veja o README",
          "Coding-Agents steuern es über poketokenbar://-Links – siehe README",
          "Агенты управляют питомцем через ссылки poketokenbar:// — см. README", "编程智能体可通过 poketokenbar:// 链接触发，详见 README")
    }
    var agentWaitingTitle: String {
        t("에이전트가 기다려요", "Your agent needs you", "エージェントが呼んでいます", "Tu agente te necesita",
          "Ton agent a besoin de toi", "Seu agente precisa de você", "Dein Agent braucht dich", "Агент ждёт вас", "智能体需要你")
    }
    var agentWaitingDefaultBody: String {
        t("입력을 기다리고 있어요.", "It's waiting for your input.", "入力を待っています。", "Está esperando tu respuesta.",
          "Il attend ta réponse.", "Está aguardando sua resposta.", "Er wartet auf deine Eingabe.", "Он ждёт вашего ответа.", "正在等待你的输入。")
    }
    var agentDoneTitle: String { t("완료!", "Done!", "完了！", "¡Listo!", "Terminé !", "Pronto!", "Fertig!", "Готово!", "完成！") }
    /// After an agent's label in the bubble title: "<label> · waiting".
    var agentWaitingStatus: String {
        t("대기 중", "waiting", "待機中", "espera", "attend", "aguarda", "wartet", "ждёт", "等待中")
    }
    var agentDoneStatus: String { t("완료", "done", "完了", "listo", "terminé", "pronto", "fertig", "готово", "已完成") }

    var agentDoneDefaultBody: String {
        t("에이전트가 작업을 마쳤어요.", "Your agent finished its task.", "エージェントの作業が終わりました。", "Tu agente terminó su tarea.",
          "Ton agent a terminé sa tâche.", "Seu agente concluiu a tarefa.", "Dein Agent ist fertig.", "Агент завершил задачу.", "智能体已完成任务。")
    }

    var disableKeychain: String { t("Keychain 접근 끄기", "Disable Keychain access", "Keychainアクセスを無効化", "Desactivar acceso a Keychain", "Désactiver l'accès au Keychain", "Desativar acesso ao Keychain", "Keychain-Zugriff deaktivieren", "Отключить доступ к Связке ключей", "禁用钥匙串访问") }
    var disableKeychainHint: String { t("켜면 Keychain 접근 허용 팝업이 더 안 뜹니다 — 공식 한도(%)만 숨겨지고 토큰·비용은 그대로", "When on, no more Keychain permission pop-ups — only official limits (%) are hidden; tokens/cost stay", "オンにするとKeychain許可のポップアップが出なくなります — 公式上限(%)のみ非表示、トークン・費用はそのまま", "Al activarlo, ya no aparecerán los avisos de permiso de Keychain — solo se ocultan los límites oficiales (%), los tokens y el coste se mantienen", "Une fois activé, plus de pop-ups d'autorisation Keychain — seules les limites officielles (%) sont masquées ; les tokens et le coût restent visibles", "Ao ativar, os avisos de permissão do Keychain não aparecem mais — só os limites oficiais (%) ficam ocultos; tokens e custo continuam", "Wenn aktiviert, erscheinen keine Keychain-Berechtigungsfenster mehr – nur offizielle Limits (%) werden ausgeblendet; Tokens und Kosten bleiben sichtbar", "Если включено, запросов доступа к Связке ключей не будет — скрываются только официальные лимиты (%), токены и стоимость остаются", "开启后不再弹出钥匙串授权提示；仅隐藏官方额度（%），Token 用量与费用仍会显示") }
    var refreshLimitToken: String { t("한도 토큰 캐시 갱신", "Refresh limit token cache", "上限トークンキャッシュを更新", "Actualizar caché del token de límite", "Actualiser le cache du token de limite", "Atualizar cache do token de limite", "Limit-Token-Cache aktualisieren", "Обновить токен", "刷新额度凭据缓存") }
    var onlyOnPress: String { t("누를 때만 Keychain 을 읽어요 — 자동 폴링은 안 읽어 팝업이 안 떠요. 토큰 만료 후 이 버튼으로 한도 갱신", "Reads Keychain only when pressed — auto-polling never does, so no pop-ups. Refresh limits here after the token expires", "押した時のみKeychainを読みます — 自動更新では読まずポップアップも出ません。トークン期限切れ後はこのボタンで上限を更新", "Solo lee Keychain al pulsar — el sondeo automático nunca lo hace, así que no aparecen avisos. Usa este botón para actualizar los límites tras la expiración del token", "Lit le Keychain uniquement sur appui — le polling automatique ne le fait jamais, donc pas de pop-up. Actualise les limites ici après l'expiration du token", "Só lê o Keychain quando você clica no botão — a atualização automática nunca lê, então não aparecem avisos. Use este botão para atualizar os limites depois que o token expirar", "Keychain wird nur auf Knopfdruck gelesen – die automatische Abfrage greift nicht darauf zu, daher gibt es keine Pop-ups. Aktualisiere die Limits hier, wenn das Token abgelaufen ist", "Связка ключей читается только по нажатию — автообновление её не трогает, поэтому запросов не будет. Обновите лимиты здесь, когда токен истечёт", "仅在点击时读取钥匙串，自动刷新不会读取，也不会弹出授权提示。凭据过期后可在此刷新额度") }
    var launchAtLogin: String { t("로그인 시 자동 시작", "Launch at login", "ログイン時に自動起動", "Iniciar al arrancar sesión", "Lancer à l'ouverture de session", "Abrir ao iniciar sessão", "Bei der Anmeldung starten", "Запускать при входе в систему", "登录时启动") }
    var launchAtLoginApprovalHint: String {
        t("자동 시작을 켜려면 시스템 설정에서 PokeTokenBar를 허용하세요.",
          "Allow PokeTokenBar in System Settings to launch at login.",
          "ログイン時に起動するには、システム設定で PokeTokenBar を許可してください。",
          "Permite PokeTokenBar en Ajustes del Sistema para abrirlo al iniciar sesión.",
          "Autorisez PokeTokenBar dans Réglages Système pour l’ouvrir à la connexion.",
          "Permita o PokeTokenBar nos Ajustes do Sistema para abri-lo ao iniciar sessão.",
          "Erlaube PokeTokenBar in den Systemeinstellungen, damit es bei der Anmeldung startet.",
          "Разрешите PokeTokenBar в Системных настройках, чтобы запускать его при входе.", "请在系统设置中允许 PokeTokenBar 登录时启动。")
    }
    var bundledOnly: String { t(".app 번들로 설치된 경우에만 사용 가능 (scripts/build-app.sh)", "Available only when installed as an .app bundle (scripts/build-app.sh)", ".appバンドルでインストールした場合のみ利用可能 (scripts/build-app.sh)", "Disponible solo si se instaló como paquete .app (scripts/build-app.sh)", "Disponible uniquement si installé comme paquet .app (scripts/build-app.sh)", "Disponível apenas quando instalado como pacote .app (scripts/build-app.sh)", "Nur verfügbar, wenn die App als .app-Bundle installiert ist (scripts/build-app.sh)", "Доступно только при установке в виде .app (scripts/build-app.sh)", "仅安装为 .app 应用包后可用（scripts/build-app.sh）") }
    var notificationsSection: String { t("알림", "Notifications", "通知", "Notificaciones", "Notifications", "Notificações", "Benachrichtigungen", "Уведомления", "通知") }
    // MARK: claude.ai 세션 키 (Keychain 프롬프트 없는 한도 경로)
    var sessionKeyLabel: String { t("claude.ai 세션 키", "claude.ai session key", "claude.ai セッションキー", "Clave de sesión de claude.ai", "Clé de session claude.ai", "Chave de sessão do claude.ai", "claude.ai-Sitzungsschlüssel", "Ключ сессии claude.ai", "claude.ai 会话密钥") }
    var sessionKeyHint: String {
        t("Keychain 팝업 없이 공식 한도를 조회합니다. 브라우저 개발자도구 → Application → Cookies → claude.ai → sessionKey 값을 붙여넣으세요.",
          "Fetches official limits with no Keychain pop-up. Paste the value from DevTools → Application → Cookies → claude.ai → sessionKey.",
          "Keychain のポップアップなしで公式上限を取得します。開発者ツール → Application → Cookies → claude.ai → sessionKey の値を貼り付けてください。",
          "Obtiene los límites oficiales sin avisos de Keychain. Pega el valor de DevTools → Application → Cookies → claude.ai → sessionKey.",
          "Récupère les limites officielles sans pop-up Keychain. Colle la valeur depuis DevTools → Application → Cookies → claude.ai → sessionKey.",
          "Busca os limites oficiais sem avisos do Keychain. Cole o valor de DevTools → Application → Cookies → claude.ai → sessionKey.",
          "Ruft offizielle Limits ohne Keychain-Pop-up ab. Füge den Wert aus DevTools → Application → Cookies → claude.ai → sessionKey ein.",
          "Загружает официальные лимиты без запросов Связки ключей. Вставьте значение из DevTools → Application → Cookies → claude.ai → sessionKey.", "无需钥匙串弹窗即可获取官方额度。请粘贴开发者工具 → Application → Cookies → claude.ai → sessionKey 中的值。")
    }
    var sessionKeyPerAccountNote: String {
        t("기본 Claude 계정(~/.claude)에 적용됩니다. 다른 계정은 아래에서 각자 키를 넣을 수 있어요.",
          "Applies to the default Claude account (~/.claude). Each other account can have its own key below.",
          "デフォルトの Claude アカウント（~/.claude）に適用されます。ほかのアカウントは下でそれぞれキーを設定できます。",
          "Se aplica a la cuenta de Claude predeterminada (~/.claude). Cada una de las otras cuentas puede tener su propia clave abajo.",
          "Concerne le compte Claude principal (~/.claude). Chaque autre compte peut avoir sa propre clé ci-dessous.",
          "Aplica-se à conta padrão do Claude (~/.claude). Cada uma das outras contas pode ter a própria chave abaixo.",
          "Gilt für das Standard-Claude-Konto (~/.claude). Jedes weitere Konto kann unten einen eigenen Schlüssel haben.",
          "Действует для основного аккаунта Claude (~/.claude). Для остальных аккаунтов ниже можно задать отдельные ключи.", "适用于默认 Claude 账户（~/.claude）。其他账户可在下方分别设置密钥。")
    }
    /// An additional account's own key row: the account's tab title, or its folder before its limits load.
    func accountSessionKeyLabel(_ account: String) -> String {
        t("\(account) 세션 키", "Session key for \(account)", "\(account) のセッションキー",
          "Clave de sesión de \(account)", "Clé de session de \(account)", "Chave de sessão de \(account)",
          "Sitzungsschlüssel für \(account)",
          "Ключ сессии: \(account)", "\(account) 的会话密钥")
    }
    /// 평문 보관을 숨기지 않는다 — 사용자가 무엇을 맡기는지, 어떻게 취소하는지 알아야 한다.
    var sessionKeyStorageNote: String {
        t("키는 이 Mac 의 앱 폴더에 본인만 읽을 수 있는 파일로 저장됩니다(암호화 아님). 브라우저에서 로그아웃하면 즉시 무효화됩니다.",
          "The key is stored in this Mac's app folder as an owner-only file (not encrypted). Logging out in your browser invalidates it immediately.",
          "キーはこの Mac のアプリフォルダに本人のみ読み取り可能なファイルとして保存されます(暗号化なし)。ブラウザでログアウトすると即時無効になります。",
          "La clave se guarda en la carpeta de la app de este Mac como archivo solo para el propietario (sin cifrar). Al cerrar sesión en el navegador se invalida de inmediato.",
          "La clé est enregistrée dans le dossier de l'app sur ce Mac, en fichier lisible par toi seul (non chiffré). Te déconnecter dans le navigateur l'invalide immédiatement.",
          "A chave fica na pasta do app neste Mac, em um arquivo que só você pode ler (sem criptografia). Sair da conta no navegador a invalida na hora.",
          "Der Schlüssel liegt im App-Ordner dieses Macs in einer Datei, die nur du lesen kannst (unverschlüsselt). Meldest du dich im Browser ab, wird er sofort ungültig.",
          "Ключ хранится в папке приложения на этом Mac в файле, доступном только владельцу (без шифрования). Выход из аккаунта в браузере сразу делает его недействительным.", "密钥以未加密文件保存在此 Mac 的应用文件夹中，仅文件所有者可访问。在浏览器中退出登录会立即使其失效。")
    }
    var sessionKeySaved: String { t("설정됨", "Saved", "設定済み", "Guardada", "Enregistrée", "Salva", "Gespeichert", "Сохранено", "已保存") }
    var save: String { t("저장", "Save", "保存", "Guardar", "Enregistrer", "Salvar", "Speichern", "Сохранить", "保存") }
    var delete: String { t("삭제", "Delete", "削除", "Eliminar", "Supprimer", "Excluir", "Löschen", "Удалить", "删除") }
    var sessionKeyOrganizationLabel: String { t("조직", "Organization", "組織", "Organización", "Organisation", "Organização", "Organisation", "Организация", "组织") }
    var sessionKeyMalformedError: String {
        t("세션 키 형식이 아닙니다. sessionKey 쿠키 값 전체를 붙여넣었는지 확인하세요(sk-ant- 로 시작).",
          "That isn't a session key. Check you pasted the whole sessionKey cookie value (starts with sk-ant-).",
          "セッションキーの形式ではありません。sessionKey クッキーの値全体を貼り付けたか確認してください(sk-ant- で始まります)。",
          "Eso no es una clave de sesión. Comprueba que pegaste todo el valor de la cookie sessionKey (empieza por sk-ant-).",
          "Ce n'est pas une clé de session. Vérifie que tu as collé toute la valeur du cookie sessionKey (elle commence par sk-ant-).",
          "Isso não é uma chave de sessão. Confira se você colou todo o valor do cookie sessionKey (começa com sk-ant-).",
          "Das ist kein Sitzungsschlüssel. Prüfe, ob du den vollständigen Wert des sessionKey-Cookies eingefügt hast (beginnt mit sk-ant-).",
          "Это не ключ сессии. Проверьте, что вставили значение cookie sessionKey целиком (начинается с sk-ant-).", "这不是有效的会话密钥。请确认已粘贴完整的 sessionKey Cookie 值（以 sk-ant- 开头）。")
    }
    var sessionKeyExpiredError: String {
        t("세션 키가 만료됐습니다. 브라우저에서 다시 복사해 붙여넣으세요.",
          "The session key expired. Copy a fresh one from your browser and paste it again.",
          "セッションキーの有効期限が切れました。ブラウザから再度コピーして貼り付けてください。",
          "La clave de sesión caducó. Copia una nueva desde el navegador y pégala otra vez.",
          "La clé de session a expiré. Copie-en une nouvelle depuis le navigateur et colle-la à nouveau.",
          "A chave de sessão expirou. Copie uma nova do navegador e cole de novo.",
          "Der Sitzungsschlüssel ist abgelaufen. Kopiere einen neuen aus deinem Browser und füge ihn erneut ein.",
          "Срок действия ключа сессии истёк. Скопируйте новый из браузера и вставьте снова.", "会话密钥已过期。请从浏览器复制新的密钥并重新粘贴。")
    }
    var sessionKeyNoOrgError: String {
        t("이 키로 한도를 볼 수 있는 조직이 없습니다.",
          "No organization on this key can show limits.",
          "このキーで上限を確認できる組織がありません。",
          "Ninguna organización de esta clave puede mostrar límites.",
          "Aucune organisation liée à cette clé ne peut afficher de limites.",
          "Nenhuma organização desta chave pode mostrar limites.",
          "Keine Organisation dieses Schlüssels kann Limits anzeigen.",
          "Ни одна организация с этим ключом не может показать лимиты.", "此密钥关联的组织均无法显示额度。")
    }

    // MARK: 세션 키 만료 안내 — OAuth 만료와 처방이 다르므로 문구·행동을 따로 둔다
    var sessionKeyExpiredTitle: String {
        t("claude.ai 세션 키 만료 — 한도가 갱신 안 돼요",
          "claude.ai session key expired — limits aren't refreshing",
          "claude.ai セッションキーの期限切れ — 上限が更新されません",
          "La clave de sesión de claude.ai caducó: los límites no se actualizan",
          "Clé de session claude.ai expirée — les limites ne s'actualisent plus",
          "A chave de sessão do claude.ai expirou — os limites não estão atualizando",
          "claude.ai-Sitzungsschlüssel abgelaufen – Limits werden nicht aktualisiert",
          "Ключ сессии claude.ai истёк — лимиты не обновляются", "claude.ai 会话密钥已过期，额度无法刷新")
    }
    /// Keychain 재조회를 권하지 않는다 — 세션 키가 죽은 상태에서 그건 아무것도 고치지 못하고,
    /// 하필 세션 키로 피하려던 그 팝업을 띄운다.
    var sessionKeyExpiredNoticeHint: String {
        t("표시된 값은 만료 전 기준이에요. 브라우저에서 sessionKey 를 다시 복사해 설정 → 고급에 붙여넣으세요.",
          "The numbers shown are from before it expired. Copy a fresh sessionKey from your browser and paste it under Settings → Advanced.",
          "表示中の値は期限切れ前のものです。ブラウザから sessionKey を再度コピーし、設定 → 詳細に貼り付けてください。",
          "Los valores mostrados son anteriores a la caducidad. Copia una nueva sessionKey del navegador y pégala en Ajustes → Avanzado.",
          "Les valeurs affichées datent d'avant l'expiration. Copie une nouvelle sessionKey depuis ton navigateur et colle-la dans Réglages → Avancé.",
          "Os valores exibidos são de antes de expirar. Copie uma nova sessionKey do navegador e cole em Ajustes → Avançado.",
          "Die angezeigten Werte stammen von vor dem Ablauf. Kopiere einen neuen sessionKey aus deinem Browser und füge ihn unter Einstellungen → Erweitert ein.",
          "Показаны данные, полученные до истечения ключа. Скопируйте новый sessionKey из браузера и вставьте его в «Настройки → Дополнительно».", "当前显示的是密钥过期前的数据。请从浏览器复制新的 sessionKey，并粘贴到设置 → 高级。")
    }
    var sessionKeyExpiredBadge: String {
        t("만료됨", "Expired", "期限切れ", "Caducada", "Expirée", "Expirada", "Abgelaufen", "Истёк", "已过期")
    }

    // MARK: Claude Keychain 항상 허용 초기화 도움말 (상시 안내)
    var claudeKeychainHelpTitle: String {
        t("왜 주기적으로 암호를 묻나요?",
          "Why does it ask for password periodically?",
          "なぜ定期的にパスワードを求められるのですか？",
          "¿Por qué pide la contraseña periódicamente?",
          "Pourquoi le mot de passe est-il demandé périodiquement ?",
          "Por que pede a senha periodicamente?",
          "Warum wird regelmäßig nach dem Passwort gefragt?",
          "Почему периодически запрашивается пароль?", "为什么会定期要求输入密码？")
    }
    var claudeKeychainHelpBody: String {
        t("Claude CLI가 백그라운드에서 토큰을 교체할 때 macOS 키체인의 '항상 허용' 권한이 초기화됩니다. 세션 키를 등록하면 암호 입력 없이 백그라운드 자동 갱신이 유지됩니다.",
          "When Claude CLI rotates tokens in the background, macOS resets the Keychain 'Always Allow' permission. Registering a session key keeps background limits refreshed without any password prompt.",
          "Claude CLI がバックグラウンドでトークンをローテーションすると、macOS Keychain の「常に許可」権限がリセットされます。セッションキーを登録すると、パスワード入力なしで自動更新が維持されます。",
          "Cuando Claude CLI rota tokens en segundo plano, macOS restablece el permiso 'Permitir siempre' del Llavero. Registrar una clave de sesión mantiene los límites actualizados sin pedir contraseña.",
          "Lorsque Claude CLI renouvelle les jetons en arrière-plan, macOS réinitialise l'autorisation 'Toujours autoriser'. L'enregistrement d'une clé de session permet de maintenir les limites à jour sans mot de passe.",
          "Quando o Claude CLI renova tokens em segundo plano, o macOS redefine a permissão 'Permitir Sempre'. Cadastrar uma chave de sessão mantém a atualização automática sem solicitar senha.",
          "Wenn Claude CLI Tokens im Hintergrund erneuert, setzt macOS die Berechtigung 'Immer erlauben' zurück. Ein registrierter Sitzungsschlüssel hält Limits ohne Passwortabfrage aktuell.",
          "Когда Claude CLI в фоне обновляет токены, macOS сбрасывает разрешение «Разрешать всегда» в Связке ключей. Если добавить ключ сессии, лимиты будут обновляться в фоне без запросов пароля.", "Claude CLI 在后台轮换凭据时，macOS 会重置钥匙串的“始终允许”权限。设置会话密钥后，后台即可刷新额度，无需输入密码。")
    }
    var registerSessionKey: String {
        t("세션 키 등록",
          "Register Session Key",
          "セッションキーを登録",
          "Registrar clave de sesión",
          "Enregistrer la clé de session",
          "Cadastrar chave de sessão",
          "Sitzungsschlüssel registrieren",
          "Добавить ключ сессии", "设置会话密钥")
    }
    var claudeKeychainHelpTooltip: String {
        t("Claude 키체인 인증 안내",
          "Claude Keychain authentication info",
          "Claude Keychain 認証について",
          "Información de autenticación de Keychain de Claude",
          "Info sur l'authentification Keychain Claude",
          "Informações de autenticação do Keychain do Claude",
          "Claude Keychain-Authentifizierungsinformation",
          "Об авторизации Claude через Связку ключей", "Claude 钥匙串认证信息")
    }

    var limitNotificationsLabel: String { t("한도 알림", "Limit alerts", "上限通知", "Alertas de límite", "Alertes de limite", "Alertas de limite", "Limit-Warnungen", "Оповещения о лимитах", "额度提醒") }
    var companionNotificationsLabel: String { t("Companion 이벤트 (부화·진화·졸업)", "Companion events (hatch / evolve / graduate)", "コンパニオンイベント（孵化・進化・卒業）", "Eventos del compañero (eclosión / evolución / graduación)", "Événements du compagnon (éclosion / évolution / diplôme)", "Eventos do companheiro (nascimento / evolução / formatura)", "Begleiter-Ereignisse (Schlüpfen / Entwicklung / Abschied)", "События компаньона (вылупление / эволюция / выпуск)", "伙伴事件（孵化／进化／毕业）") }
    var statusChecksLabel: String { t("프로바이더 상태 확인", "Provider status checks", "プロバイダー状態チェック", "Comprobación de estado de proveedores", "Vérification de l'état des fournisseurs", "Verificação de status dos provedores", "Anbieterstatus prüfen", "Проверка статуса провайдеров", "服务状态检查") }
    var statusChecksHint: String { t("Claude·OpenAI 장애를 팝오버에 표시 (알림 아님)", "Show Claude / OpenAI incidents in the popover (not a notification)", "Claude・OpenAIの障害をポップオーバーに表示（通知ではない）", "Muestra incidentes de Claude/OpenAI en el popover (no es una notificación)", "Affiche les incidents Claude / OpenAI dans le popover (pas une notification)", "Mostra incidentes do Claude/OpenAI no painel (não é uma notificação)", "Störungen bei Claude / OpenAI im Popover anzeigen (keine Benachrichtigung)", "Показывать инциденты Claude / OpenAI во всплывающем окне (не уведомлением)", "在弹出窗口中显示 Claude／OpenAI 故障信息（不发送通知）") }
    var warning: String { t("경고", "Warning", "警告", "Aviso", "Avertissement", "Aviso", "Warnung", "Предупреждение", "警告") }
    var critical: String { t("임박", "Critical", "切迫", "Crítico", "Critique", "Crítico", "Kritisch", "Критично", "严重") }
    var aggregationNote: String { t("토큰 집계 기준: totalTokens (input + output + cache, 로컬 날짜)", "Token basis: totalTokens (input + output + cache, local date)", "集計基準: totalTokens (input + output + cache, ローカル日付)", "Base de cálculo: totalTokens (input + output + cache, fecha local)", "Base de calcul : totalTokens (input + output + cache, date locale)", "Base de cálculo: totalTokens (input + output + cache, data local)", "Token-Grundlage: totalTokens (input + output + cache, lokales Datum)", "Подсчёт токенов: totalTokens (ввод + вывод + кэш, по местной дате)", "Token 统计口径：totalTokens（输入 + 输出 + 缓存，按本地日期）") }
    var trackedProvidersSectionTitle: String { t("추적할 프로바이더", "Tracked providers", "集計するプロバイダー", "Proveedores rastreados", "Fournisseurs suivis", "Provedores monitorados", "Erfasste Anbieter", "Отслеживаемые провайдеры", "跟踪的服务") }
    var trackedProvidersHint: String {
        t("끈 프로바이더는 로그를 읽지 않아요. 탭·합계·포켓몬 성장·한도에서 빠져요.",
          "Turned-off providers are not read. They are excluded from tabs, totals, Pokémon growth, and limits.",
          "オフにしたプロバイダーのログは読みません。タブ・合計・ポケモンの成長・上限から外れます。",
          "Los proveedores desactivados no se leen. Dejan de aparecer en pestañas, totales, crecimiento del Pokémon y límites.",
          "Les fournisseurs désactivés ne sont pas lus. Ils disparaissent des onglets, des totaux, de la croissance du Pokémon et des limites.",
          "Provedores desativados não são lidos. Eles saem das abas, dos totais, do crescimento do Pokémon e dos limites.",
          "Deaktivierte Anbieter werden nicht gelesen. Sie fehlen in Tabs, Summen, Pokémon-Wachstum und Limits.",
          "Отключённые провайдеры не читаются. Они пропадают из вкладок, итогов, роста покемона и лимитов.", "关闭后不再读取该服务，并将其从标签页、总用量、宝可梦成长和额度中排除。")
    }
    var customScanProviderLabel: String { t("프로바이더", "Provider", "プロバイダー", "Proveedor", "Fournisseur", "Provedor", "Anbieter", "Провайдер", "服务") }
    var customScanRootsLabel: String { t("추가 스캔 폴더", "Additional scan folders", "追加スキャンフォルダ", "Carpetas de escaneo adicionales", "Dossiers d'analyse supplémentaires", "Pastas extras para escanear", "Zusätzliche Scan-Ordner", "Дополнительные папки для сканирования", "额外扫描文件夹") }
    var customScanRootsHint: String {
        t("선택한 프로바이더의 로그가 기본 위치 밖에 있을 때만. 콤마·줄바꿈 구분, * 와일드카드. 다른 프로바이더 폴더를 넣지 마세요.",
          "Only for this provider's logs outside the built-in locations. Comma/newline separated, * wildcards. Do not point at another provider's folder.",
          "選択したプロバイダーのログが既定の場所にないときだけ。カンマ・改行区切り、*ワイルドカード。別プロバイダーのフォルダは指定しないでください。",
          "Solo para los registros de este proveedor fuera de las ubicaciones integradas. Separados por coma o salto de línea; comodines *. No indiques la carpeta de otro proveedor.",
          "Uniquement pour les journaux de ce fournisseur en dehors des emplacements intégrés. Séparés par des virgules ou des retours à la ligne ; caractères génériques *. N'indique pas le dossier d'un autre fournisseur.",
          "Só para os logs deste provedor fora dos locais padrão. Separados por vírgula ou quebra de linha; curingas *. Não aponte para a pasta de outro provedor.",
          "Nur für Protokolle dieses Anbieters außerhalb der Standardpfade. Durch Kommas oder Zeilenumbrüche getrennt, * als Platzhalter. Wähle keinen Ordner eines anderen Anbieters.",
          "Только для логов этого провайдера вне стандартных мест. Через запятую или с новой строки, поддерживается подстановка *. Не указывайте папку другого провайдера.", "仅用于该服务在默认位置以外的日志。以逗号或换行分隔，支持 * 通配符。请勿指定其他服务的文件夹。")
    }
    var customScanRootsPlaceholder: String { t("~/path/to/sessions", "~/path/to/sessions", "~/path/to/sessions", "~/path/to/sessions", "~/path/to/sessions", "~/path/to/sessions", "~/path/to/sessions", "~/path/to/sessions", "~/path/to/sessions") }
    func customScanRootsMatches(_ n: Int) -> String {
        t("지금 \(n)개 추가 폴더를 스캔함", "Scans \(n) extra folder(s) now", "現在\(n)個の追加フォルダをスキャン", "Escanea \(n) carpeta(s) extra ahora", "Analyse \(n) dossier(s) supplémentaire(s) maintenant", "Escaneando \(n) pasta(s) extra agora", "Zusätzlich gescannte Ordner: \(n)", "Сканируется дополнительных папок: \(n)", "当前扫描 \(n) 个额外文件夹")
    }
    // MARK: Additional Claude accounts (Settings → Advanced)
    var additionalClaudeAccountsLabel: String { t("추가 Claude 계정", "Additional Claude accounts", "追加のClaudeアカウント", "Cuentas de Claude adicionales", "Comptes Claude supplémentaires", "Contas extras do Claude", "Weitere Claude-Konten", "Дополнительные аккаунты Claude", "其他 Claude 账户") }
    var additionalClaudeAccountsHint: String {
        t("다른 Claude Code 로그인(CLAUDE_CONFIG_DIR)은 ~/.claude-* 폴더와 export 된 CLAUDE_CONFIG_DIR 에서 자동으로 찾습니다. 다른 위치의 설정 폴더만 여기 추가하세요(콤마·줄바꿈 구분). 공식 한도에 계정마다 탭이 생기며, 수동 갱신 때 폴더마다 Keychain 접근을 물을 수 있습니다.",
          "Other Claude Code logins (CLAUDE_CONFIG_DIR) are detected in ~/.claude-* folders and from an exported CLAUDE_CONFIG_DIR. Add config folders stored elsewhere here, comma/newline separated. Each account gets its own tab in the official limits; a manual refresh may ask for Keychain access for each folder.",
          "他のClaude Codeログイン(CLAUDE_CONFIG_DIR)は ~/.claude-* フォルダと、エクスポートされた CLAUDE_CONFIG_DIR から自動検出されます。別の場所にある設定フォルダだけをここに追加してください(カンマ・改行区切り)。公式上限にアカウントごとのタブが追加され、手動更新時にフォルダごとにKeychainへのアクセスを確認することがあります。",
          "Los otros inicios de sesión de Claude Code (CLAUDE_CONFIG_DIR) se detectan en las carpetas ~/.claude-* y en un CLAUDE_CONFIG_DIR exportado. Añade aquí las carpetas de configuración guardadas en otro lugar, separadas por coma o salto de línea. Cada cuenta tiene su pestaña en los límites oficiales; una actualización manual puede pedir acceso a Keychain para cada carpeta.",
          "Les autres connexions Claude Code (CLAUDE_CONFIG_DIR) sont détectées dans les dossiers ~/.claude-* et depuis un CLAUDE_CONFIG_DIR exporté. Ajoute ici les dossiers de config rangés ailleurs, séparés par des virgules ou des retours à la ligne. Chaque compte a son onglet dans les limites officielles ; une actualisation manuelle peut demander l'accès au Keychain pour chaque dossier.",
          "Os outros logins do Claude Code (CLAUDE_CONFIG_DIR) são detectados nas pastas ~/.claude-* e num CLAUDE_CONFIG_DIR exportado. Adicione aqui pastas de configuração guardadas em outro lugar, separadas por vírgula ou quebra de linha. Cada conta ganha sua aba nos limites oficiais; uma atualização manual pode pedir acesso ao Keychain para cada pasta.",
          "Weitere Claude-Code-Anmeldungen (CLAUDE_CONFIG_DIR) werden in ~/.claude-*-Ordnern und über ein exportiertes CLAUDE_CONFIG_DIR erkannt. Füge hier Konfigurationsordner an anderen Orten hinzu, durch Kommas oder Zeilenumbrüche getrennt. Jedes Konto bekommt bei den offiziellen Limits einen eigenen Tab; eine manuelle Aktualisierung kann für jeden Ordner nach Keychain-Zugriff fragen.",
          "Другие входы в Claude Code (CLAUDE_CONFIG_DIR) находятся автоматически в папках ~/.claude-* и по экспортированной переменной CLAUDE_CONFIG_DIR. Папки конфигурации в других местах добавьте здесь — через запятую или с новой строки. У каждого аккаунта своя вкладка в официальных лимитах; при ручном обновлении может запрашиваться доступ к Связке ключей для каждой папки.", "会自动在 ~/.claude-* 文件夹及导出的 CLAUDE_CONFIG_DIR 中检测其他 Claude Code 登录账户。其他位置的配置文件夹可在此添加，以逗号或换行分隔。每个账户都有独立的官方额度标签页；手动刷新时，可能会分别请求各文件夹的钥匙串访问权限。")
    }
    func additionalClaudeAccountsDetected(_ folders: String) -> String {
        t("자동 감지: \(folders)", "Detected: \(folders)", "自動検出: \(folders)", "Detectadas: \(folders)", "Détectés : \(folders)", "Detectadas: \(folders)", "Erkannt: \(folders)", "Найдено: \(folders)", "已检测到：\(folders)")
    }
    var trackedAccountLabel: String { t("추적할 Claude 계정", "Tracked Claude account", "追跡する Claude アカウント", "Cuenta de Claude seguida", "Compte Claude suivi", "Conta do Claude acompanhada", "Verfolgtes Claude-Konto", "Отслеживаемый аккаунт Claude", "跟踪的 Claude 账户") }
    func trackedAccountToolTip(_ title: String) -> String {
        t("추적할 Claude 계정: \(title)", "Tracked Claude account: \(title)", "追跡する Claude アカウント: \(title)",
          "Cuenta de Claude seguida: \(title)", "Compte Claude suivi : \(title)",
          "Conta do Claude acompanhada: \(title)", "Verfolgtes Claude-Konto: \(title)", "Отслеживаемый аккаунт Claude: \(title)", "跟踪的 Claude 账户：\(title)")
    }
    var trackedAccountHint: String {
        t("메뉴바 한도·경고 상태·컴패니언 기분·5시간 예측의 기준이에요.",
          "Drives the menu bar limit, warning state, companion mood and 5h forecast.",
          "メニューバーの上限・警告状態・コンパニオンの様子・5時間予測に使われます。",
          "Define el límite de la barra de menús, el estado de alerta, el ánimo del compañero y la previsión de 5 h.",
          "Pilote la limite de la barre des menus, l'état d'alerte, l'humeur du compagnon et la prévision 5 h.",
          "Define o limite na barra de menus, o estado de alerta, o humor do companheiro e a previsão de 5 h.",
          "Bestimmt das Limit in der Menüleiste, den Warnstatus, die Stimmung des Begleiters und die 5-Stunden-Prognose.",
          "Определяет лимит в строке меню, предупреждения, настроение компаньона и прогноз на 5 ч.", "用于菜单栏额度、警告状态、伙伴心情和 5 小时预测。")
    }
    var trackedAccountAutomatic: String { t("자동 (마지막 사용)", "Automatic (last used)", "自動（最後に使用）", "Automático (último usado)", "Automatique (dernier utilisé)", "Automático (último usado)", "Automatisch (zuletzt verwendet)", "Автоматически (последний активный)", "自动（最近使用）") }
    var trackedAccountHighest: String { t("사용률 최고", "Highest usage", "使用率が最大", "Mayor uso", "Le plus chargé", "Maior uso", "Höchste Auslastung", "Наибольший расход", "用量最高") }
    var additionalClaudeAccountsPlaceholder: String { t("~/.claude-work", "~/.claude-work", "~/.claude-work", "~/.claude-work", "~/.claude-work", "~/.claude-work", "~/.claude-work", "~/.claude-work", "~/.claude-work") }
    func additionalClaudeAccountsFound(_ n: Int) -> String {
        t("계정 폴더 \(n)개 찾음", "\(n) account folder(s) found", "アカウントフォルダが\(n)個見つかりました", "\(n) carpeta(s) de cuenta encontrada(s)", "\(n) dossier(s) de compte trouvé(s)", "\(n) pasta(s) de conta encontrada(s)", "Gefundene Kontoordner: \(n)", "Найдено папок аккаунтов: \(n)", "找到 \(n) 个账户文件夹")
    }
    var close: String { t("닫기", "Close", "閉じる", "Cerrar", "Fermer", "Fechar", "Schließen", "Закрыть", "关闭") }

    // MARK: 세이브 이전 (설정 → 백업 & 이전)
    var transferSectionTitle: String { t("백업 & 이전", "Backup & Transfer", "バックアップと移行", "Copia de seguridad y transferencia", "Sauvegarde et transfert", "Backup e transferência", "Sicherung & Übertragung", "Резервная копия и перенос", "备份与迁移") }
    var exportSaveLabel: String { t("세이브 내보내기", "Export save", "セーブを書き出す", "Exportar partida", "Exporter la sauvegarde", "Exportar save", "Spielstand exportieren", "Экспорт сохранения", "导出存档") }
    var exportSaveHint: String {
        t("도감·누적 토큰·가방·현재 포켓몬을 파일 하나로 저장해요",
          "Saves your Pokédex, lifetime tokens, Bag, and current Pokémon as one file",
          "図鑑・累計トークン・バッグ・現在のポケモンを1つのファイルに保存します",
          "Guarda tu Pokédex, tokens acumulados, Bolsa y Pokémon actual en un solo archivo",
          "Enregistre ton Pokédex, tes tokens cumulés, ton Sac et ton Pokémon actuel dans un seul fichier",
          "Salva sua Pokédex, tokens acumulados, Bolsa e Pokémon atual em um único arquivo",
          "Speichert deinen Pokédex, alle bisherigen Tokens, deinen Beutel und dein aktuelles Pokémon in einer Datei",
          "Сохраняет Покедекс, токены за всё время, сумку и текущего покемона в один файл", "将宝可梦图鉴、累计 Token、背包和当前宝可梦保存为一个文件")
    }
    var exportSaveButton: String { t("내보내기…", "Export…", "書き出す…", "Exportar…", "Exporter…", "Exportar…", "Exportieren…", "Экспортировать…", "导出…") }
    var importSaveLabel: String { t("세이브 불러오기", "Import save", "セーブを読み込む", "Importar partida", "Importer une sauvegarde", "Importar save", "Spielstand importieren", "Импорт сохранения", "导入存档") }
    var importSaveHint: String {
        t("다른 Mac에서 내보낸 파일을 골라 이 Mac으로 이어서 키워요",
          "Pick a file exported from another Mac and continue here",
          "他のMacから書き出したファイルを選んでこのMacで続けます",
          "Elige un archivo exportado desde otro Mac y continúa aquí",
          "Choisis un fichier exporté depuis un autre Mac et continue ici",
          "Escolha um arquivo exportado de outro Mac e continue por aqui",
          "Wähle eine auf einem anderen Mac exportierte Datei aus und mach hier weiter",
          "Выберите файл, экспортированный на другом Mac, и продолжайте здесь", "选择从另一台 Mac 导出的文件，在这里继续")
    }
    var importSaveButton: String { t("불러오기…", "Import…", "読み込む…", "Importar…", "Importer…", "Importar…", "Importieren…", "Импортировать…", "导入…") }
    var importConfirmTitle: String {
        t("이 Mac의 진행을 대체할까요?", "Replace this Mac's progress?", "このMacの進行を置き換えますか？", "¿Reemplazar el progreso de este Mac?", "Remplacer la progression de ce Mac ?", "Substituir o progresso deste Mac?", "Fortschritt auf diesem Mac ersetzen?", "Заменить прогресс на этом Mac?", "替换此 Mac 上的进度？")
    }
    /// 무엇이 사라지는지 수치로 적는다 — 일반적인 "정말 진행할까요?" 보다 판단에 실제로 쓸모 있다.
    /// 내보낸 시각·출처 기기를 함께 보여주는 이유: 도감 수가 같으면 3주 전 세이브도 문구가 똑같아,
    /// 오래된 파일을 되돌리는 상황을 사용자가 알아챌 단서가 없다.
    func importConfirmBody(incomingDex: Int, incomingTokens: String,
                           exportedAt: String, sourceDevice: String,
                           currentDex: Int, currentTokens: String) -> String {
        t("""
          불러올 세이브: 도감 \(incomingDex)마리 · 누적 \(incomingTokens)
          내보낸 시각: \(exportedAt) · \(sourceDevice)
          현재 이 Mac: 도감 \(currentDex)마리 · 누적 \(currentTokens)

          이 Mac의 현재 진행은 대체됩니다. 직전 상태는 상태 폴더에 백업으로 남습니다(최근 5개).
          """,
          """
          Incoming save: \(incomingDex) in Pokédex · \(incomingTokens) lifetime
          Exported: \(exportedAt) · \(sourceDevice)
          This Mac now: \(currentDex) in Pokédex · \(currentTokens) lifetime

          This Mac's current progress is replaced. The previous state is kept as a backup in the state folder (last 5).
          """,
          """
          読み込むセーブ: 図鑑 \(incomingDex)匹 · 累計 \(incomingTokens)
          書き出し日時: \(exportedAt) · \(sourceDevice)
          現在のこのMac: 図鑑 \(currentDex)匹 · 累計 \(currentTokens)

          このMacの現在の進行は置き換えられます。直前の状態は状態フォルダにバックアップとして残ります（最新5件）。
          """,
          """
          Partida a importar: Pokédex \(incomingDex) · \(incomingTokens) acumulados
          Exportada: \(exportedAt) · \(sourceDevice)
          Este Mac ahora: Pokédex \(currentDex) · \(currentTokens) acumulados

          El progreso actual de este Mac será reemplazado. El estado anterior se guarda como copia de seguridad en la carpeta de estado (últimas 5).
          """,
          """
          Sauvegarde à importer : Pokédex \(incomingDex) · \(incomingTokens) cumulés
          Exportée : \(exportedAt) · \(sourceDevice)
          Ce Mac actuellement : Pokédex \(currentDex) · \(currentTokens) cumulés

          La progression actuelle de ce Mac sera remplacée. L'état précédent est conservé en sauvegarde dans le dossier d'état (5 derniers).
          """,
          """
          Save a ser importado: Pokédex \(incomingDex) · \(incomingTokens) acumulados
          Exportado: \(exportedAt) · \(sourceDevice)
          Este Mac agora: Pokédex \(currentDex) · \(currentTokens) acumulados

          O progresso atual deste Mac será substituído. O estado anterior fica guardado como backup na pasta de estado (últimos 5).
          """,
          """
          Zu importierender Spielstand: \(incomingDex) im Pokédex · \(incomingTokens) insgesamt
          Exportiert: \(exportedAt) · \(sourceDevice)
          Dieser Mac jetzt: \(currentDex) im Pokédex · \(currentTokens) insgesamt

          Der aktuelle Fortschritt auf diesem Mac wird ersetzt. Der vorherige Stand bleibt als Sicherung im Statusordner erhalten (die letzten 5).
          """,
          """
          Импортируемое сохранение: Покедекс \(incomingDex) · \(incomingTokens) за всё время
          Экспортировано: \(exportedAt) · \(sourceDevice)
          Сейчас на этом Mac: Покедекс \(currentDex) · \(currentTokens) за всё время

          Текущий прогресс на этом Mac будет заменён. Предыдущее состояние останется резервной копией в папке состояния (последние 5).
          """, "导入的存档：图鉴 \(incomingDex) 只 · 累计 \(incomingTokens)\n导出于：\(exportedAt) · \(sourceDevice)\n此 Mac 当前：图鉴 \(currentDex) 只 · 累计 \(currentTokens)\n\n此 Mac 当前的进度将被替换。原进度会备份到状态文件夹中（保留最近 5 份）。")
    }
    var importConfirmReplace: String { t("대체", "Replace", "置き換える", "Reemplazar", "Remplacer", "Substituir", "Ersetzen", "Заменить", "替换") }
    func importSaveDone(dex: Int, tokens: String) -> String {
        t("불러왔어요 — 도감 \(dex)마리 · 누적 \(tokens)",
          "Imported — \(dex) in Pokédex · \(tokens) lifetime",
          "読み込みました — 図鑑 \(dex)匹 · 累計 \(tokens)",
          "Importado — Pokédex \(dex) · \(tokens) acumulados",
          "Importé — Pokédex \(dex) · \(tokens) cumulés",
          "Importado — Pokédex \(dex) · \(tokens) acumulados",
          "Importiert – \(dex) im Pokédex · \(tokens) insgesamt",
          "Импортировано — Покедекс \(dex) · \(tokens) за всё время", "已导入：图鉴 \(dex) 只 · 累计 \(tokens)")
    }

    // MARK: 스냅샷 백업 (설정 → 자동 백업)
    var snapshotsSectionTitle: String {
        t("자동 백업 (스냅샷)",
          "Automatic Backups (Snapshots)",
          "自動バックアップ（スナップショット）",
          "Copias automáticas (Instantáneas)",
          "Sauvegardes automatiques (Instantanés)",
          "Backups automáticos (Instantâneos)",
          "Automatische Sicherungen (Snapshots)",
          "Автоматические резервные копии (снимки)", "自动备份（快照）")
    }
    var createSnapshotButton: String {
        t("스냅샷 만들기",
          "Create snapshot",
          "スナップショットを作成",
          "Crear instantánea",
          "Créer un instantané",
          "Criar instantâneo",
          "Snapshot erstellen",
          "Создать снимок", "创建快照")
    }
    func snapshotHistoryState(expanded: Bool) -> String {
        expanded
            ? t("펼쳐짐", "Expanded", "展開", "Expandido", "Développé", "Expandido", "Erweitert", "Развёрнуто", "已展开")
            : t("접힘", "Collapsed", "折りたたみ", "Contraído", "Réduit", "Recolhido", "Eingeklappt", "Свёрнуто", "已折叠")
    }
    var createSnapshotHint: String {
        t("진행 상태의 로컬 복원 지점을 즉시 저장해요 (최근 10개 보존)",
          "Saves an instant local restore point of your progress (keeps up to 10)",
          "現在の進行状況の復元ポイントを即座に保存します（最新10件を保持）",
          "Guarda un punto de restauración local de tu progreso (mantiene hasta 10)",
          "Enregistre un point de restauration local de ta progression (jusqu'à 10 conservés)",
          "Salva um ponto de restauração local do seu progresso (mantém até 10)",
          "Speichert einen lokalen Wiederherstellungspunkt deines Fortschritts (behält bis zu 10)",
          "Мгновенно сохраняет локальную точку восстановления прогресса (хранится до 10)", "立即在本地保存当前进度，以便恢复（最多保留 10 份）")
    }
    var snapshotCreatedToast: String {
        t("스냅샷이 생성되었습니다",
          "Snapshot created",
          "スナップショットを作成しました",
          "Instantánea creada",
          "Instantané créé",
          "Instantâneo criado",
          "Snapshot erstellt",
          "Снимок создан", "快照已创建")
    }
    var restoreSnapshotButton: String {
        t("복원",
          "Restore",
          "復元",
          "Restaurar",
          "Restaurer",
          "Restaurar",
          "Wiederherstellen",
          "Восстановить", "恢复")
    }
    var restoreConfirmTitle: String {
        t("이 스냅샷으로 복원할까요?",
          "Restore this snapshot?",
          "このスナップショットに復元しますか？",
          "¿Restaurar esta instantánea?",
          "Restaurer cet instantané ?",
          "Restaurar este instantâneo?",
          "Diesen Snapshot wiederherstellen?",
          "Восстановить этот снимок?", "恢复此快照？")
    }
    func restoreConfirmBody(snapshotDate: String, snapshotDex: Int, snapshotTokens: String,
                            currentDex: Int, currentTokens: String) -> String {
        t("""
          복원할 스냅샷: 도감 \(snapshotDex)마리 · 누적 \(snapshotTokens)
          저장 시각: \(snapshotDate)
          현재 상태: 도감 \(currentDex)마리 · 누적 \(currentTokens)

          현재 상태는 새 스냅샷으로 자동 백업된 뒤 복원됩니다.
          """,
          """
          Target snapshot: \(snapshotDex) in Pokédex · \(snapshotTokens) lifetime
          Created: \(snapshotDate)
          Current state: \(currentDex) in Pokédex · \(currentTokens) lifetime

          Your current state will be backed up as a new snapshot before restoring.
          """,
          """
          復元するスナップショット: 図鑑 \(snapshotDex)匹 · 累計 \(snapshotTokens)
          作成日時: \(snapshotDate)
          現在の状態: 図鑑 \(currentDex)匹 · 累計 \(currentTokens)

          現在の状態は復元前に新しいスナップショットとしてバックアップされます。
          """,
          """
          Instantánea a restaurar: Pokédex \(snapshotDex) · \(snapshotTokens) acumulados
          Creada: \(snapshotDate)
          Estado actual: Pokédex \(currentDex) · \(currentTokens) acumulados

          Tu estado actual se guardará como una nueva instantánea antes de restaurar.
          """,
          """
          Instantané à restaurer : Pokédex \(snapshotDex) · \(snapshotTokens) cumulés
          Créé le : \(snapshotDate)
          État actuel : Pokédex \(currentDex) · \(currentTokens) cumulés

          Ton état actuel sera sauvegardé dans un nouvel instantané avant la restauration.
          """,
          """
          Instantâneo a restaurar: Pokédex \(snapshotDex) · \(snapshotTokens) acumulados
          Criado: \(snapshotDate)
          Estado atual: Pokédex \(currentDex) · \(currentTokens) acumulados

          Seu estado atual será salvo como um novo instantâneo antes de restaurar.
          """,
          """
          Wiederherzustellender Snapshot: \(snapshotDex) im Pokédex · \(snapshotTokens) insgesamt
          Erstellt: \(snapshotDate)
          Aktueller Stand: \(currentDex) im Pokédex · \(currentTokens) insgesamt

          Dein aktueller Stand wird vor der Wiederherstellung als neuer Snapshot gesichert.
          """,
          """
          Выбранный снимок: Покедекс \(snapshotDex) · \(snapshotTokens) за всё время
          Создан: \(snapshotDate)
          Текущее состояние: Покедекс \(currentDex) · \(currentTokens) за всё время

          Перед восстановлением текущее состояние будет сохранено как новый снимок.
          """, "目标快照：图鉴 \(snapshotDex) 只 · 累计 \(snapshotTokens)\n创建于：\(snapshotDate)\n当前状态：图鉴 \(currentDex) 只 · 累计 \(currentTokens)\n\n恢复前会将当前状态备份为新快照。")
    }
    func restoreDoneMessage(dex: Int, tokens: String) -> String {
        t("복원되었습니다 — 도감 \(dex)마리 · 누적 \(tokens)",
          "Restored — \(dex) in Pokédex · \(tokens) lifetime",
          "復元しました — 図鑑 \(dex)匹 · 累計 \(tokens)",
          "Restaurado — Pokédex \(dex) · \(tokens) acumulados",
          "Restauré — Pokédex \(dex) · \(tokens) cumulés",
          "Restaurado — Pokédex \(dex) · \(tokens) acumulados",
          "Wiederhergestellt – \(dex) im Pokédex · \(tokens) insgesamt",
          "Восстановлено — Покедекс \(dex) · \(tokens) за всё время", "已恢复：图鉴 \(dex) 只 · 累计 \(tokens)")
    }
    var noSnapshotsYet: String {
        t("아직 저장된 스냅샷이 없습니다",
          "No snapshots saved yet",
          "保存されたスナップショットはまだありません",
          "Aún no hay instantáneas guardadas",
          "Aucun instantané enregistré pour l'instant",
          "Nenhum instantâneo salvo ainda",
          "Noch keine Snapshots gespeichert",
          "Снимков пока нет", "尚未保存快照")
    }
    func snapshotDexAndTokens(dex: Int, tokens: String) -> String {
        t("도감 \(dex)마리 · 누적 \(tokens)",
          "Pokédex \(dex) · \(tokens) lifetime",
          "図鑑 \(dex)匹 · 累計 \(tokens)",
          "Pokédex \(dex) · \(tokens) acumulados",
          "Pokédex \(dex) · \(tokens) cumulés",
          "Pokédex \(dex) · \(tokens) acumulados",
          "Pokédex \(dex) · \(tokens) insgesamt",
          "Покедекс \(dex) · \(tokens) за всё время", "图鉴 \(dex) 只 · 累计 \(tokens)")
    }
    var importErrorNotSaveFile: String {
        t("PokeTokenBar 세이브 파일이 아니에요.",
          "That isn't a PokeTokenBar save file.",
          "PokeTokenBar のセーブファイルではありません。",
          "Ese no es un archivo de partida de PokeTokenBar.",
          "Ce n'est pas un fichier de sauvegarde PokeTokenBar.",
          "Esse não é um arquivo de save do PokeTokenBar.",
          "Das ist keine PokeTokenBar-Spielstandsdatei.",
          "Это не файл сохранения PokeTokenBar.", "这不是 PokeTokenBar 存档文件。")
    }
    var importErrorNewerSchema: String {
        t("더 새로운 버전에서 만든 세이브예요 — 앱을 업데이트한 뒤 다시 시도해 주세요.",
          "This save was made by a newer version — update the app and try again.",
          "より新しいバージョンで作成されたセーブです — アプリを更新してから再試行してください。",
          "Esta partida se creó con una versión más reciente — actualiza la app e inténtalo de nuevo.",
          "Cette sauvegarde a été créée par une version plus récente — mets l'app à jour et réessaie.",
          "Esse save foi criado por uma versão mais recente — atualize o app e tente de novo.",
          "Dieser Spielstand wurde mit einer neueren Version erstellt – aktualisiere die App und versuche es erneut.",
          "Сохранение создано более новой версией — обновите приложение и попробуйте снова.", "此存档由较新版本创建，请更新应用后重试。")
    }
    /// 불러오기 실패 사유 → 사용자 문구. 뷰가 아니라 여기 두는 이유는 이 매핑이 테스트 가능해야 하기
    /// 때문이다 — 매핑이 어긋나면 `SaveTransferError` 는 LocalizedError 가 아니라서 "The operation
    /// couldn't be completed…" 같은 원문이 그대로 노출된다(조용한 품질 저하).
    func importErrorMessage(_ error: Error) -> String {
        switch error {
        case SaveTransferError.notASaveFile:  return importErrorNotSaveFile
        case SaveTransferError.newerSchema:   return importErrorNewerSchema
        case SaveTransferError.fileTooLarge:  return importErrorTooLarge
        case SaveTransferError.backupFailed:  return importErrorBackupFailed
        default: return userFacingError(error)
        }
    }
    var importErrorTooLarge: String {
        t("세이브 파일이라기엔 너무 커요 — 다른 파일을 고른 것 같아요.",
          "That file is too large to be a save — it looks like the wrong file.",
          "セーブファイルにしては大きすぎます — 別のファイルを選んだようです。",
          "Ese archivo es demasiado grande para ser una partida — parece que elegiste el archivo equivocado.",
          "Ce fichier est trop volumineux pour être une sauvegarde — ce n'est sans doute pas le bon fichier.",
          "Esse arquivo é grande demais para ser um save — parece que você escolheu o arquivo errado.",
          "Diese Datei ist zu groß für einen Spielstand – wahrscheinlich hast du die falsche Datei ausgewählt.",
          "Файл слишком большой для сохранения — похоже, выбран не тот файл.", "此文件过大，不像是存档，请确认选择了正确的文件。")
    }
    /// 백업을 못 남기면 불러오기를 중단한다 — 되돌릴 수단 없이 진행을 대체하지 않기 위해서다.
    var importErrorBackupFailed: String {
        t("현재 상태를 백업하지 못해 불러오기를 중단했어요 — 진행은 그대로예요. 디스크 여유 공간을 확인해 주세요.",
          "Import stopped because the current state couldn't be backed up — your progress is untouched. Check free disk space.",
          "現在の状態をバックアップできなかったため読み込みを中止しました — 進行はそのままです。ディスクの空き容量を確認してください。",
          "Se detuvo la importación porque no se pudo hacer una copia de seguridad del estado actual — tu progreso no se ha tocado. Comprueba el espacio libre en disco.",
          "Import interrompu car l'état actuel n'a pas pu être sauvegardé — ta progression est intacte. Vérifie l'espace disque disponible.",
          "A importação foi interrompida porque não deu para fazer backup do estado atual — seu progresso está intacto. Verifique o espaço livre em disco.",
          "Der Import wurde abgebrochen, weil der aktuelle Stand nicht gesichert werden konnte – dein Fortschritt ist unverändert. Prüfe den freien Speicherplatz.",
          "Импорт остановлен: не удалось сделать резервную копию текущего состояния. Прогресс не изменён. Проверьте свободное место на диске.", "无法备份当前状态，已停止导入，原进度未变动。请检查可用磁盘空间。")
    }

    // MARK: 문제점 알리기 (설정 → 메일 리포트)
    var reportProblem: String { t("문제점 알리기", "Report a problem", "問題を報告", "Reportar un problema", "Signaler un problème", "Relatar um problema", "Problem melden", "Сообщить о сбое", "报告问题") }
    var showLogFile: String { t("로그 파일 보기", "Show log file", "ログファイルを表示", "Mostrar archivo de registro", "Afficher le fichier journal", "Mostrar arquivo de log", "Protokolldatei anzeigen", "Показать файл журнала", "显示日志文件") }
    var reportAttachHint: String {
        t("메일에 로그 파일을 첨부해 주시면 원인 파악에 큰 도움이 돼요.",
          "Attaching the log file to the email helps a lot with diagnosis.",
          "メールにログファイルを添付していただくと原因の特定に役立ちます。",
          "Adjuntar el archivo de registro al correo ayuda mucho a diagnosticar el problema.",
          "Joindre le fichier journal au mail aide beaucoup au diagnostic.",
          "Anexar o arquivo de log ao e-mail ajuda muito no diagnóstico.",
          "Wenn du die Protokolldatei an die E-Mail anhängst, hilft das sehr bei der Fehlersuche.",
          "Файл журнала, приложенный к письму, очень помогает в диагностике.", "在邮件中附上日志文件，有助于诊断问题。")
    }
    func reportMailFallback(_ address: String) -> String {
        t("메일 앱을 열 수 없어요. \(address) 로 직접 보내주세요.",
          "Couldn't open a mail app. Please email \(address) directly.",
          "メールアプリを開けません。\(address) 宛に直接お送りください。",
          "No se pudo abrir una app de correo. Escribe directamente a \(address).",
          "Impossible d'ouvrir une app de messagerie. Écris directement à \(address).",
          "Não foi possível abrir um app de e-mail. Escreva diretamente para \(address).",
          "Es konnte keine Mail-App geöffnet werden. Schreib bitte direkt an \(address).",
          "Не удалось открыть почтовое приложение. Напишите напрямую на \(address).", "无法打开邮件应用。请直接发送邮件至 \(address)。")
    }
    func reportMailSubject(_ version: String) -> String {
        t("[PokeTokenBar] 문제 리포트 (v\(version))",
          "[PokeTokenBar] Problem report (v\(version))",
          "[PokeTokenBar] 問題レポート (v\(version))",
          "[PokeTokenBar] Reporte de problema (v\(version))",
          "[PokeTokenBar] Rapport de problème (v\(version))",
          "[PokeTokenBar] Relato de problema (v\(version))",
          "[PokeTokenBar] Problembericht (v\(version))",
          "[PokeTokenBar] Сообщение о проблеме (v\(version))", "[PokeTokenBar] 问题报告（v\(version)）")
    }
    func reportMailBody(version: String, os: String) -> String {
        t("""
        문제 내용:
        (겪으신 문제를 적어주세요 — 언제, 어떤 화면에서, 어떻게 되었는지)


        ---
        앱 버전: v\(version)
        macOS: \(os)
        로그 파일(첨부 권장): ~/Library/Logs/PokeTokenBar.log
        """,
        """
        What happened:
        (Describe the problem — when, on which screen, and what you saw)


        ---
        App version: v\(version)
        macOS: \(os)
        Log file (please attach): ~/Library/Logs/PokeTokenBar.log
        """,
        """
        問題の内容:
        （いつ・どの画面で・どうなったかをご記入ください）


        ---
        アプリのバージョン: v\(version)
        macOS: \(os)
        ログファイル（添付推奨）: ~/Library/Logs/PokeTokenBar.log
        """,
        """
        Descripción del problema:
        (Describe lo que ocurrió — cuándo, en qué pantalla y qué viste)


        ---
        Versión de la app: v\(version)
        macOS: \(os)
        Archivo de registro (se recomienda adjuntar): ~/Library/Logs/PokeTokenBar.log
        """,
        """
        Ce qui s'est passé :
        (Décris le problème — quand, sur quel écran, et ce que tu as vu)


        ---
        Version de l'app : v\(version)
        macOS: \(os)
        Fichier journal (à joindre de préférence) : ~/Library/Logs/PokeTokenBar.log
        """,
        """
        Descrição do problema:
        (Descreva o que aconteceu — quando, em qual tela e o que você viu)


        ---
        Versão do app: v\(version)
        macOS: \(os)
        Arquivo de log (anexe, por favor): ~/Library/Logs/PokeTokenBar.log
        """,
        """
        Was ist passiert:
        (Beschreibe das Problem – wann, auf welchem Bildschirm und was du gesehen hast)


        ---
        App-Version: v\(version)
        macOS: \(os)
        Protokolldatei (bitte anhängen): ~/Library/Logs/PokeTokenBar.log
        """,
        """
        Что произошло:
        (Опишите проблему — когда, на каком экране и что вы увидели)


        ---
        Версия приложения: v\(version)
        macOS: \(os)
        Файл журнала (приложите, пожалуйста): ~/Library/Logs/PokeTokenBar.log
        """, "问题描述：\n（请说明何时、在哪个界面发生了什么）\n\n\n---\n应用版本：v\(version)\nmacOS：\(os)\n日志文件（请附上）：~/Library/Logs/PokeTokenBar.log")
    }

    /// 새로고침 간격 라벨 (초 단위 값 → 표시). 0 = 수동.
    func intervalLabel(_ seconds: TimeInterval) -> String {
        if seconds == 0 { return t("수동", "Manual", "手動", "Manual", "Manuel", "Manual", "Manuell", "Вручную", "手动") }
        let m = Int(seconds / 60)
        return t("\(m)분", "\(m) min", "\(m)分", "\(m) min", "\(m) min", "\(m) min", "\(m) Min.", "\(m) мин", "\(m) 分钟")
    }

    // MARK: 컴패니언
    var finalForm: String { t("최종 진화체", "Final form", "最終進化", "Forma final", "Forme finale", "Forma final", "Letzte Entwicklungsstufe", "Финальная форма", "最终进化形态") }
    func stage(_ i: Int, _ k: Int) -> String { t("진화 단계 \(i) / \(k)", "Stage \(i) / \(k)", "進化段階 \(i) / \(k)", "Etapa \(i) / \(k)", "Stade \(i) / \(k)", "Estágio \(i) / \(k)", "Entwicklungsstufe \(i) / \(k)", "Стадия \(i) / \(k)", "阶段 \(i)／\(k)") }
    var unknownNextEvolution: String { t("알 수 없는 다음 진화", "Unknown next evolution", "次の進化先は不明", "Próxima evolución desconocida", "Prochaine évolution inconnue", "Próxima evolução desconhecida", "Nächste Entwicklung unbekannt", "Следующая эволюция неизвестна", "下一次进化未知") }
    var eggIncubating: String { t("🥚 부화 준비 중", "🥚 Incubating", "🥚 孵化の準備中", "🥚 Incubando", "🥚 En incubation", "🥚 Incubando", "🥚 Wird ausgebrütet", "🥚 Инкубация", "🥚 孵化中") }
    func eggToHatch(_ amount: String) -> String { t("부화까지 \(amount)", "\(amount) to hatch", "孵化まで \(amount)", "\(amount) para eclosionar", "\(amount) avant l'éclosion", "\(amount) para chocar", "\(amount) bis zum Schlüpfen", "Ещё \(amount) до вылупления", "距离孵化还需 \(amount)") }
    /// 알 부화 임계 도달 후 외부 데이터 요청이 실패한 동안의 다음 새로고침 안내.
    var eggHatchDelayed: String {
        t("⏳ 부화가 지연되고 있어요. 다음 새로고침에서 다시 시도해요",
          "⏳ Hatching is delayed — retrying on the next refresh",
          "⏳ 孵化が遅れています。次回の更新時に再試行します",
          "⏳ La eclosión se retrasa; se reintentará en la próxima actualización",
          "⏳ L’éclosion est retardée — nouvel essai au prochain rafraîchissement",
          "⏳ A eclosão está atrasada — nova tentativa na próxima atualização",
          "⏳ Das Schlüpfen verzögert sich — neuer Versuch bei der nächsten Aktualisierung",
          "⏳ Вылупление задерживается — повторим при следующем обновлении", "⏳ 孵化延迟，将在下次刷新时重试")
    }
    func toNextEvolution(_ amount: String) -> String { t("다음 진화까지 \(amount)", "\(amount) to next evolution", "次の進化まで \(amount)", "\(amount) para la siguiente evolución", "\(amount) avant la prochaine évolution", "\(amount) para a próxima evolução", "\(amount) bis zur nächsten Entwicklung", "Ещё \(amount) до следующей эволюции", "距离下次进化还需 \(amount)") }
    func toGraduation(_ amount: String) -> String { t("졸업까지 \(amount)", "\(amount) to graduation", "卒業まで \(amount)", "\(amount) para graduarse", "\(amount) avant le diplôme", "\(amount) para se formar", "\(amount) bis zum Abschied", "Ещё \(amount) до выпуска", "距离毕业还需 \(amount)") }
    func growthBoost(_ multiplier: Int) -> String { t("\(multiplier)× 성장", "\(multiplier)× growth", "成長 \(multiplier)倍", "Crecimiento ×\(multiplier)", "Croissance ×\(multiplier)", "Crescimento ×\(multiplier)", "\(multiplier)× Wachstum", "Рост ×\(multiplier)", "\(multiplier) 倍成长") }
    func graduated(_ name: String) -> String {
        t("\(name) 졸업 → 도감에 보존. 새 Token Egg가 도착했어요!",
          "\(name) graduated → saved to the dex. A new Token Egg has arrived!",
          "\(name) 卒業 → 図鑑に保存。新しいToken Eggが届きました！",
          "\(name) se graduó → guardado en la Pokédex. ¡Ha llegado un nuevo Token Egg!",
          "\(name) a été diplômé → conservé dans le Pokédex. Un nouveau Token Egg est arrivé !",
          "\(name) se formou → guardado na Pokédex. Chegou um novo Token Egg!",
          "\(name) verabschiedet sich → im Pokédex gespeichert. Ein neues Token Egg ist da!",
          "\(name) выпускается → запись в Покедексе. Появилось новое Token Egg!", "\(name) 毕业了，已收录到图鉴。新的 Token 蛋来了！")
    }
    var dexEmptyTitle: String { t("아직 잡은 포켓몬이 없어요!", "No Pokémon caught yet!", "まだ捕まえたポケモンがいません！", "¡Todavía no has capturado ningún Pokémon!", "Aucun Pokémon capturé pour l'instant !", "Você ainda não capturou nenhum Pokémon!", "Du hast noch kein Pokémon gefangen!", "Пока ни одного покемона!", "还没有捕获宝可梦！") }
    var dexEmptyHint: String { t("토큰을 써서 첫 포켓몬을 부화시켜 보세요.", "Spend tokens to hatch your first Pokémon.", "トークンを使って最初のポケモンを孵化させましょう。", "Usa tokens para eclosionar tu primer Pokémon.", "Dépense des tokens pour faire éclore ton premier Pokémon.", "Use tokens para chocar seu primeiro Pokémon.", "Verwende Tokens, damit dein erstes Pokémon schlüpft.", "Тратьте токены, чтобы вывести первого покемона.", "消耗 Token，孵化你的第一只宝可梦。") }

    // MARK: 도감 요약 헤더
    var dexTitle: String { t("도감", "Pokédex", "図鑑", "Pokédex", "Pokédex", "Pokédex", "Pokédex", "Покедекс", "宝可梦图鉴") }
    func dexTotal(_ n: Int) -> String { t("총 \(n)마리", "\(n) total", "全\(n)匹", "\(n) en total", "\(n) au total", "\(n) no total", "\(n) insgesamt", "Всего: \(n)", "共 \(n) 只") }
    /// 포획 로그 = 개체 단위 기록(같은 라인 중복이 정상). 도감 = 종 단위 집계.
    var catchLogTitle: String { t("포획 로그", "Catch log", "捕獲ログ", "Registro de capturas", "Journal de captures", "Registro de capturas", "Fangprotokoll", "Журнал поимок", "捕获记录") }
    /// 도감 총계는 개체가 아니라 종 수 — 로그의 dexTotal("총 N마리")과 단위가 다르다.
    func dexSpeciesTotal(_ n: Int) -> String { t("\(n)종", "\(n) species", "\(n)種", "\(n) especies", "\(n) espèces", "\(n) espécies", "\(n) Spezies", "Видов: \(n)", "\(n) 种") }
    func formsCollected(_ count: Int, of total: Int) -> String {
        t("폼 \(count)/\(total)", "Forms \(count)/\(total)", "フォルム \(count)/\(total)",
          "Formas \(count)/\(total)", "Formes \(count)/\(total)", "Formas \(count)/\(total)",
          "Formen \(count)/\(total)",
          "Формы: \(count)/\(total)", "形态 \(count)/\(total)")
    }
    var chooseForm: String {
        t("폼 선택", "Choose form", "フォルムを選択", "Elegir forma", "Choisir une forme", "Escolher forma", "Form auswählen", "Выбрать форму", "选择形态")
    }
    /// Usual look of a species whose official data names no form (Castform, Rotom, Kyurem, Genesect).
    var normalForm: String {
        t("노말폼", "Normal Form", "ノーマルフォルム", "Forma Normal", "Forme Normale", "Forma Normal", "Normalform", "Обычная форма", "普通形态")
    }
    var defaultFormDataNote: String {
        t("정보는 기본 폼 기준", "Data uses the default form", "データは基本フォルムに基づきます",
          "Datos de la forma predeterminada", "Données de la forme par défaut", "Dados da forma padrão",
          "Daten der Standardform", "Данные обычной формы", "数据以默认形态为准")
    }
    var formNotCollected: String {
        t("미수집", "Not collected", "未収集", "Sin conseguir", "Non collectionnée", "Não coletada", "Noch nicht gesammelt", "Не собрано", "未收集")
    }
    func dexPageLabel(_ page: Int, _ total: Int) -> String {
        t("\(total)페이지 중 \(page)페이지", "Page \(page) of \(total)", "\(total)ページ中 \(page)ページ", "Página \(page) de \(total)", "Page \(page) sur \(total)", "Página \(page) de \(total)", "Seite \(page) von \(total)", "Страница \(page) из \(total)", "第 \(page)／\(total) 页")
    }
    var dexPagePrev: String { t("이전 페이지", "Previous page", "前のページ", "Página anterior", "Page précédente", "Página anterior", "Vorherige Seite", "Предыдущая страница", "上一页") }
    var dexPageNext: String { t("다음 페이지", "Next page", "次のページ", "Página siguiente", "Page suivante", "Próxima página", "Nächste Seite", "Следующая страница", "下一页") }
    var dexRaising: String { t("키우는 중", "Raising", "育成中", "Criando", "En élevage", "Treinando", "In Aufzucht", "Растёт", "培育中") }
    /// 포획 로그에서 졸업분과 놓아준 개체를 가르는 표식. 종은 도감에 남고 개체 기록만 이 뱃지를 단다.
    var dexReleased: String { t("놓아줌", "Released", "逃がした", "Liberado", "Relâché", "Solto", "Freigelassen", "Отпущен", "已放生") }
    var rarityCommon: String { t("일반", "Common", "ノーマル", "Común", "Commun", "Comum", "Gewöhnlich", "Обычный", "常见") }
    var rarityUncommon: String { t("고급", "Uncommon", "アンコモン", "Poco común", "Peu commun", "Incomum", "Ungewöhnlich", "Необычный", "少见") }
    var rarityRare: String { t("희귀", "Rare", "レア", "Raro", "Rare", "Raro", "Selten", "Редкий", "稀有") }
    var rarityLegendary: String { t("전설", "Legendary", "伝説", "Legendario", "Légendaire", "Lendário", "Legendär", "Легендарный", "传说") }
    var dexFilterHint: String { t("탭하면 이 희귀도만 보기 · 다시 탭하면 전체", "Tap to show only this rarity · tap again to clear", "タップでこの希少度のみ表示・再タップで全体", "Toca para ver solo esta rareza · toca de nuevo para ver todo", "Touche pour n'afficher que cette rareté · touche à nouveau pour tout afficher", "Toque para ver só esta raridade · toque de novo para ver tudo", "Tippe, um nur diese Seltenheit zu sehen · tippe erneut für alle", "Нажмите — только эта редкость · ещё раз — сброс", "点击仅显示此稀有度，再次点击取消筛选") }
    /// 스프라이트 클릭 → 그 종의 도감 상세. 툴팁·접근성 라벨 공용.
    var dexOpenEntryHint: String { t("컬렉션에서 도감 항목 보기", "View entry in collection", "コレクションで図鑑を見る", "Ver entrada en la colección", "Voir la fiche dans la collection", "Ver registro na coleção", "Eintrag in der Sammlung ansehen", "Открыть запись в коллекции", "在收藏中查看") }
    /// 도감 칸의 ✨ 를 읽어주는 명사 — 이모지는 스크린리더가 일관되게 읽지 못한다.
    var dexShinyLabel: String { t("이로치", "Shiny", "色違い", "Variocolor", "Chromatique", "Shiny", "Schillernd", "Шайни", "异色") }
    var dexSearchPlaceholder: String { t("이름 또는 #번호 검색…", "Search name or #…", "名前または#番号で検索…", "Buscar por nombre o #…", "Rechercher par nom ou #…", "Buscar por nome ou #…", "Nach Name oder # suchen…", "Поиск по имени или №…", "搜索名称或编号…") }
    var sortTitle: String { t("정렬", "Sort", "並び替え", "Ordenar", "Trier", "Ordenar", "Sortieren", "Сортировка", "排序") }
    var sortDexNumberAsc: String { t("도감 번호 (낮은 순)", "Number (Low to High)", "図鑑番号（昇順）", "Nº de Pokédex (asc.)", "N° de Pokédex (croissant)", "Nº da Pokédex (crescente)", "Nummer (aufsteigend)", "Номер (по возрастанию)", "编号升序") }
    var sortDexNumberDesc: String { t("도감 번호 (높은 순)", "Number (High to Low)", "図鑑番号（降順）", "Nº de Pokédex (desc.)", "N° de Pokédex (décroissant)", "Nº da Pokédex (decrescente)", "Nummer (absteigend)", "Номер (по убыванию)", "编号降序") }
    var sortNameAsc: String { t("이름 (가나다·A-Z)", "Name (A–Z)", "名前（五十音・A-Z）", "Nombre (A–Z)", "Nom (A–Z)", "Nome (A–Z)", "Name (A–Z)", "Имя (A–Z)", "名称升序") }
    var sortNameDesc: String { t("이름 (역순)", "Name (Z–A)", "名前（逆順）", "Nombre (Z–A)", "Nom (Z–A)", "Nome (Z–A)", "Name (Z–A)", "Имя (Z–A)", "名称降序") }
    var sortRarity: String { t("희귀도 순", "Rarity (High to Low)", "希少度順", "Rareza (mayor a menor)", "Rareté (décroissante)", "Raridade (maior a menor)", "Seltenheit (absteigend)", "Редкость (по убыванию)", "稀有度降序") }
    var sortDateDesc: String { t("최근 잡은 순", "Most Recent", "最近捕獲", "Más recientes", "Plus récents", "Mais recentes", "Neueste zuerst", "Сначала новые", "最新优先") }
    var sortDateAsc: String { t("오래된 순", "Oldest First", "古い順", "Más antiguos", "Plus anciens", "Mais antigos", "Älteste zuerst", "Сначала старые", "最早优先") }
    var filterShinyOnly: String { t("이로치만", "Shiny only", "色違いのみ", "Solo variocolor", "Chromatique uniquement", "Apenas Shiny", "Nur schillernde", "Только шайни", "仅异色") }
    var noSearchResults: String { t("검색 결과가 없어요", "No Pokémon found", "見つかりませんでした", "No se encontraron Pokémon", "Aucun Pokémon trouvé", "Nenhum Pokémon encontrado", "Keine Pokémon gefunden", "Покемоны не найдены", "未找到宝可梦") }
    var clearFilters: String { t("필터 초기화", "Reset filters", "フィルターを解除", "Restablecer filtros", "Réinitialiser les filtres", "Redefinir filtros", "Filter zurücksetzen", "Сбросить фильтры", "重置筛选") }
    func label(for option: CompanionStore.DexSortOption) -> String {
        switch option {
        case .numberAsc: return sortDexNumberAsc
        case .numberDesc: return sortDexNumberDesc
        case .nameAsc: return sortNameAsc
        case .nameDesc: return sortNameDesc
        case .rarityDesc: return sortRarity
        }
    }
    func label(for option: CompanionStore.CatchLogSortOption) -> String {
        switch option {
        case .recentFirst: return sortDateDesc
        case .oldestFirst: return sortDateAsc
        case .numberAsc: return sortDexNumberAsc
        case .numberDesc: return sortDexNumberDesc
        case .nameAsc: return sortNameAsc
        case .nameDesc: return sortNameDesc
        case .rarityDesc: return sortRarity
        }
    }
    var dexNormalLabel: String { t("일반", "Normal", "通常", "Normal", "Normal", "Normal", "Normal", "Обычный", "普通") }
    var dexAppearance: String { t("모습", "Appearance", "姿", "Aspecto", "Apparence", "Aparência", "Aussehen", "Внешний вид", "外观") }
    var dexAppearancePreview: String { t("수집한 모습 · 종 정보", "Collected appearance · species reference", "収集した姿・種情報", "Aspecto coleccionado · datos de especie", "Apparence collectionnée · données de l’espèce", "Aparência coletada · dados da espécie", "Gesammeltes Aussehen · Speziesdaten", "Собранный облик · образец вида", "已收集的外观 · 种类资料") }
    // MARK: Pokémon 상세
    var loadingPokemonDetails: String { t("포켓몬 정보를 불러오는 중…", "Loading Pokémon details…", "ポケモン情報を読み込み中…", "Cargando detalles del Pokémon…", "Chargement des détails du Pokémon…", "Carregando detalhes do Pokémon…", "Pokémon-Details werden geladen…", "Загрузка данных покемона…", "正在加载宝可梦详情…") }
    var pokemonDetailsUnavailable: String { t("포켓몬 정보를 불러오지 못했어요.", "Pokémon details could not be loaded.", "ポケモン情報を読み込めませんでした。", "No se pudieron cargar los detalles.", "Impossible de charger les détails.", "Não foi possível carregar os detalhes.", "Pokémon-Details konnten nicht geladen werden.", "Не удалось загрузить данные покемона.", "无法加载宝可梦详情。") }
    var pokemonIndividual: String { t("개체", "Individual", "個体", "Ejemplar", "Individu", "Indivíduo", "Individuum", "Особь", "个体") }
    var level: String { t("레벨", "Level", "レベル", "Nivel", "Niveau", "Nível", "Level", "Уровень", "等级") }
    var gender: String { t("성별", "Gender", "性別", "Sexo", "Sexe", "Gênero", "Geschlecht", "Пол", "性别") }
    var nature: String { t("성격", "Nature", "性格", "Naturaleza", "Nature", "Natureza", "Wesen", "Характер", "性格") }
    var ability: String { t("특성", "Ability", "特性", "Habilidad", "Talent", "Habilidade", "Fähigkeit", "Способность", "特性") }
    var hiddenAbility: String { t("숨겨진 특성", "Hidden Ability", "隠れ特性", "Habilidad oculta", "Talent caché", "Habilidade oculta", "Versteckte Fähigkeit", "Скрытая способность", "隐藏特性") }
    var hidden: String { t("숨김", "Hidden", "隠れ", "Oculta", "Caché", "Oculta", "Versteckt", "Скрытая", "隐藏") }
    var activeMoves: String { t("배운 기술", "Known moves", "覚えている技", "Movimientos conocidos", "Capacités connues", "Golpes conhecidos", "Erlernte Attacken", "Изученные приёмы", "已学会的招式") }
    var noLevelMoves: String { t("현재 레벨에서 배운 기술이 없어요.", "No level-up moves learned at this level.", "現在のレベルで覚えた技はありません。", "No hay movimientos aprendidos a este nivel.", "Aucune capacité apprise à ce niveau.", "Nenhum golpe aprendido neste nível.", "Auf diesem Level wurden keine Attacken erlernt.", "На этом уровне ещё нет приёмов, изучаемых по уровню.", "当前等级尚未学会升级招式。") }
    var actualStats: String { t("실제 능력치", "Actual stats", "実能力値", "Estadísticas reales", "Stats réelles", "Atributos reais", "Tatsächliche Werte", "Фактические характеристики", "实际能力值") }
    var baseStats: String { t("기본 능력치", "Base stats", "種族値", "Estadísticas base", "Stats de base", "Atributos base", "Basiswerte", "Базовые характеристики", "种族值") }
    var speciesData: String { t("종 정보", "Species data", "種情報", "Datos de especie", "Données de l’espèce", "Dados da espécie", "Speziesdaten", "Данные вида", "种类资料") }
    var height: String { t("키", "Height", "高さ", "Altura", "Taille", "Altura", "Größe", "Рост", "身高") }
    var weight: String { t("몸무게", "Weight", "重さ", "Peso", "Poids", "Peso", "Gewicht", "Вес", "体重") }
    var baseStatTotal: String { t("합계", "Base total", "合計", "Total base", "Total de base", "Total base", "Basiswertsumme", "Сумма базовых", "种族值总和") }
    var possibleAbilities: String { t("가능한 특성", "Possible abilities", "可能な特性", "Habilidades posibles", "Talents possibles", "Habilidades possíveis", "Mögliche Fähigkeiten", "Возможные способности", "可能的特性") }
    func completeMoveList(_ count: Int) -> String { t("전체 기술 목록 \(count)개", "Complete move list · \(count)", "全技リスト・\(count)", "Lista completa · \(count)", "Liste complète · \(count)", "Lista completa · \(count)", "Vollständige Attackenliste · \(count)", "Все приёмы · \(count)", "完整招式列表 · \(count)") }
    func genderLabel(_ gender: PokemonGender?) -> String {
        switch gender {
        case .male: return t("수컷", "Male", "オス", "Macho", "Mâle", "Macho", "Männlich", "Самец", "雄性")
        case .female: return t("암컷", "Female", "メス", "Hembra", "Femelle", "Fêmea", "Weiblich", "Самка", "雌性")
        case .genderless: return t("무성", "Genderless", "性別不明", "Sin género", "Asexué", "Sem gênero", "Geschlechtslos", "Бесполый", "无性别")
        case nil: return "—"
        }
    }
    func statLabel(_ stat: String) -> String {
        switch stat {
        case "hp": return "HP"
        case "attack": return t("공격", "Attack", "こうげき", "Ataque", "Attaque", "Ataque", "Angriff", "Атака", "攻击")
        case "defense": return t("방어", "Defense", "ぼうぎょ", "Defensa", "Défense", "Defesa", "Vert.", "Защита", "防御")
        case "special-attack": return t("특공", "Sp. Atk", "とくこう", "At. Esp.", "Atq. Spé.", "Atq. Esp.", "Sp.-Ang.", "Сп. атака", "特攻")
        case "special-defense": return t("특방", "Sp. Def", "とくぼう", "Def. Esp.", "Déf. Spé.", "Def. Esp.", "Sp.-Vert.", "Сп. защита", "特防")
        case "speed": return t("스피드", "Speed", "すばやさ", "Velocidad", "Vitesse", "Velocidade", "Initiative", "Скорость", "速度")
        default: return stat
        }
    }
    func moveMethod(_ detail: PokemonMoveLearnMethod) -> String {
        switch detail.method {
        case "level-up": return detail.level > 0 ? "Lv. \(detail.level)" : t("시작", "Start", "基本", "Inicio", "Départ", "Inicial", "Start", "Старт", "初始")
        case "machine": return "TM"
        case "egg": return t("교배", "Egg", "タマゴ", "Huevo", "Œuf", "Ovo", "Ei", "Яйцо", "遗传")
        case "light-ball-egg": return t("전기구 교배", "Light Ball breeding", "でんきだま遺伝", "Crianza con Bola Luminosa", "Reproduction avec Balle Lumière", "Cruzamento com Bola de Luz", "Zucht mit Kugelblitz", "Разведение со Световым шаром", "电气球遗传")
        case "form-change": return t("폼 체인지", "Form change", "フォルムチェンジ", "Cambio de forma", "Changement de forme", "Mudança de forma", "Formwechsel", "Смена формы", "形态变化")
        case "tutor": return t("가르침", "Tutor", "教え", "Tutor", "Maître", "Tutor", "Tutor", "Наставник", "传授")
        default: return detail.method.replacingOccurrences(of: "-", with: " ")
        }
    }
    func rarityLabel(_ r: Rarity) -> String {
        switch r {
        case .common:    return rarityCommon
        case .uncommon:  return rarityUncommon
        case .rare:      return rarityRare
        case .legendary: return rarityLegendary
        }
    }

    // 상태 한 줄
    var statusEgg: String { t("곧 깨어나요.", "Hatching soon.", "もうすぐ孵化します。", "Está a punto de eclosionar.", "Bientôt l'éclosion.", "Vai chocar logo.", "Schlüpft bald.", "Скоро вылупится.", "快要孵化了。") }
    var statusIdle: String { t("오늘은 조용히 자리를 지켜요.", "Keeping quiet today.", "今日は静かにしています。", "Hoy se mantiene tranquilo.", "Tranquille aujourd'hui.", "Hoje está quietinho.", "Ist heute ganz ruhig.", "Сегодня затишье.", "今天安安静静的。") }
    var statusWorking: String { t("오늘의 작업 흔적이 쌓이고 있어요.", "Today's work is piling up.", "本日の作業が積み重なっています。", "El trabajo de hoy se va acumulando.", "Le travail du jour s'accumule.", "O trabalho de hoje está se acumulando.", "Heute kommt einiges an Arbeit zusammen.", "Работы сегодня всё больше.", "今天的工作越积越多。") }
    var statusFocus: String { t("지금은 집중 모드예요.", "In focus mode now.", "今は集中モードです。", "Ahora está en modo concentración.", "En mode concentration.", "Agora está em modo foco.", "Gerade voll konzentriert.", "Сейчас в режиме фокуса.", "正在专注中。") }
    var statusTired: String { t("한도에 가까워요. 잠깐 쉬어도 괜찮아요.", "Close to the limit. A short break is fine.", "上限が近いです。少し休んでも大丈夫。", "Está cerca del límite. Un pequeño descanso no vendría mal.", "Proche de la limite. Une petite pause ne fait pas de mal.", "Está perto do limite. Uma pausa cai bem.", "Fast am Limit. Eine kurze Pause tut gut.", "Лимит близко. Короткий перерыв не помешает.", "快到上限了，稍作休息也不错。") }
    var statusSleep: String { t("지금은 자고 있어요.", "Sleeping now.", "今は眠っています。", "Ahora está durmiendo.", "En train de dormir.", "Agora está dormindo.", "Schläft gerade.", "Сейчас спит.", "正在睡觉。") }
    var backViewHint: String { t("메뉴바·플로팅 펫·팝오버에서 항상 뒷모습으로 보여요", "Always shows its back in the menu bar, floating pet and popover", "メニューバー・フローティングペット・ポップオーバーで常に後ろ姿になります", "Siempre se muestra de espaldas en la barra de menús, la mascota flotante y el popover", "Toujours de dos dans la barre des menus, le compagnon flottant et le popover", "Sempre de costas na barra de menus, no mascote flutuante e no popover", "Zeigt in Menüleiste, schwebendem Pokémon und Popover immer den Rücken", "Всегда показывает спину в строке меню, на экране и во всплывающем окне", "始终在菜单栏、桌面伙伴和弹出窗口中显示背面") }
    var backViewLabel: String { t("뒷모습 보기", "Show back view", "後ろ姿を見る", "Ver de espaldas", "Voir de dos", "Ver de costas", "Rückansicht zeigen", "Показывать спину", "显示背面") }
    var statusSulk: String { t("삐져서 등을 돌리고 있어요.", "Sulking with its back turned.", "拗ねて背を向けています。", "Está de espaldas, enfurruñado.", "Boude, le dos tourné.", "Está de costas, emburrado.", "Schmollt mit dem Rücken zu dir.", "Обиделся и отвернулся.", "背过身去闹别扭了。") }
    func statusEvolved(_ name: String) -> String { t("\(KoreanParticle.direction.attach(to: name)) 진화했어요!", "Evolved into \(name)!", "\(name) に進化しました！", "¡Evolucionó a \(name)!", "A évolué en \(name) !", "Evoluiu para \(name)!", "Hat sich zu \(name) entwickelt!", "Эволюционировал в \(name)!", "进化成\(name)了！") }
    var statusGrew: String { t("성장했어요!", "It grew!", "成長しました！", "¡Ha crecido!", "Il a grandi !", "Cresceu!", "Ist gewachsen!", "Подрос!", "长大了！") }

    // MARK: companion 이벤트 시스템 알림
    var notifHatchTitle: String { t("🥚 부화!", "🥚 Hatched!", "🥚 孵化！", "🥚 ¡Eclosionó!", "🥚 Éclosion !", "🥚 Chocou!", "🥚 Geschlüpft!", "🥚 Вылупился!", "🥚 孵化了！") }
    func notifHatchBody(_ name: String) -> String { t("알에서 \(KoreanParticle.subject.attach(to: name)) 나왔어요!", "\(name) hatched from the egg!", "タマゴから \(name) が生まれました！", "¡\(name) salió del huevo!", "\(name) est sorti de l'œuf !", "\(name) saiu do ovo!", "\(name) ist aus dem Ei geschlüpft!", "Из яйца вылупился \(name)!", "\(name)从蛋里孵出来了！") }
    var notifShinyHatchTitle: String { t("✨ 이로치 포켓몬!", "✨ Shiny Pokémon!", "✨ 色違いポケモン！", "✨ ¡Pokémon variocolor!", "✨ Pokémon chromatique !", "✨ Pokémon shiny!", "✨ Schillerndes Pokémon!", "✨ Шайни-покемон!", "✨ 异色宝可梦！") }
    /// 실제 판정에 쓴 분모를 받는다 — 부적이 있으면 64 가 아니다.
    func notifShinyHatchBody(_ name: String, odds: UInt64) -> String { t("이로치 \(KoreanParticle.subject.attach(to: name)) 태어났어요! (1/\(odds))", "A shiny \(name) hatched! (1 in \(odds))", "色違いの \(name) が生まれました！(1/\(odds))", "¡Nació un \(name) variocolor! (1 entre \(odds))", "Un \(name) chromatique est né ! (1 sur \(odds))", "Nasceu um \(name) shiny! (1 em \(odds))", "Ein schillerndes \(name) ist geschlüpft! (1/\(odds))", "Вылупился шайни \(name)! (шанс 1 к \(odds))", "异色\(name)孵出来了！（概率为 \(odds) 分之一）") }
    // MARK: 기도하기 (알 위약 버튼)
    func prayerBornWith(_ n: Int) -> String { t("기도 \(n)번 받고 태어남", "Born after \(n) prayers", "お祈り\(n)回を受けて誕生", "Nació tras \(n) oraciones", "Né après \(n) prières", "Nasceu após \(n) orações", "Geboren nach \(n) Gebeten", "Родился после \(n) молитв", "祈愿 \(n) 次后诞生") }
    var prayerReachedHeaven: String { t("기도가 하늘에 닿았어요. 아마도요.", "Your prayers reached the heavens. Probably.", "祈りは天に届きました。たぶん。", "Tus plegarias llegaron al cielo. Probablemente.", "Tes prières sont montées jusqu'au ciel. Probablement.", "Suas preces chegaram aos céus. Provavelmente.", "Deine Gebete haben den Himmel erreicht. Vermutlich.", "Молитвы дошли до небес. Наверное.", "你的祈愿传到天上了。大概吧。") }

    /// Prayers per quip (and per usage refresh): the joke advances every 30 prayers.
    static let prayersPerQuip = 30
    static let prayerQuipCount = 11

    /// Index into the ordered quip list: `count / 30`, capped at the last one. nil at 0 prayers (nothing to say yet).
    static func prayerQuipIndex(_ prayers: Int) -> Int? {
        guard prayers > 0 else { return nil }
        return min(prayers / prayersPerQuip, prayerQuipCount - 1)
    }

    /// Floating-pet hover line: "{n} prayers · {quip}".
    func prayerHoverLine(_ n: Int) -> String {
        guard n > 0 else { return "" }
        let count = n == 1
            ? t("기도 1회", "1 prayer", "お祈り1回", "1 oración", "1 prière", "1 oração", "1 Gebet", "Молитв: 1", "祈愿 1 次")
            : t("기도 \(n)회", "\(n) prayers", "お祈り\(n)回", "\(n) oraciones", "\(n) prières", "\(n) orações", "\(n) Gebete", "Молитв: \(n)", "祈愿 \(n) 次")
        return count + " · " + prayerQuip(n)
    }

    func prayerQuip(_ n: Int) -> String {
        switch Self.prayerQuipIndex(n) ?? 0 {
        case 0: return t("일단 한번 빌어봄", "just trying it out", "とりあえず祈ってみた", "probando a ver qué pasa", "juste pour essayer", "só para testar", "einfach mal ausprobiert", "просто попробовали", "先试试看")
        case 1: return t("하늘이 아직 확인 안 함", "heaven hasn't checked yet", "天国はまだ確認していない", "el cielo aún no lo ha revisado", "le ciel n'a pas encore regardé", "o céu ainda não conferiu", "der Himmel hat noch nicht nachgesehen", "небеса ещё не проверили", "上天还没查看")
        case 2: return t("알이 살짝 부담스러워함", "the egg feels a little pressured", "タマゴがちょっとプレッシャーを感じてる", "el huevo siente algo de presión", "l'œuf se sent un peu sous pression", "o ovo está sentindo a pressão", "dem Ei wird das langsam zu viel Druck", "яйцу слегка не по себе", "蛋感到了一点压力")
        case 3: return t("손 모으는 자세가 제법 프로", "your praying form is getting pro", "手を合わせるフォームが様になってきた", "ya rezas con técnica de profesional", "ta technique de prière devient pro", "sua pose de oração já está profissional", "deine Gebetshaltung wird professionell", "молитвенная стойка уже как у профи", "你的祈愿姿势越来越专业了")
        case 4: return t("하늘 서버 응답 지연 중", "heaven's servers are lagging", "天国のサーバーが応答遅延中", "los servidores del cielo van con lag", "les serveurs du ciel rament", "os servidores do céu estão com lag", "die Server des Himmels laggen", "серверы небес лагают", "上天的服务器有点卡")
        case 5: return t("하늘 대기열 3,812번째", "you're #3,812 in heaven's queue", "天国の順番待ち3,812番目", "eres el n.º 3.812 en la cola del cielo", "tu es n° 3 812 dans la file du ciel", "você é o nº 3.812 na fila do céu", "du bist Nr. 3.812 in der Warteschlange des Himmels", "вы 3 812-й в очереди небес", "你在上天的队列中排第 3,812 位")
        case 6: return t("손바닥이 닳는 중", "your palms are wearing thin", "手のひらがすり減ってきた", "las palmas de tus manos se desgastan", "tes paumes s'usent", "suas palmas estão se desgastando", "deine Handflächen werden dünn", "ладони понемногу стираются", "手心都快搓薄了")
        case 7: return t("이쯤 되면 알도 같이 빌어줌", "at this point the egg is praying with you", "ここまで来るとタマゴも一緒に祈ってる", "a estas alturas el huevo reza contigo", "à ce stade, l'œuf prie avec toi", "a essa altura o ovo reza junto", "mittlerweile betet das Ei mit", "теперь яйцо молится вместе с вами", "现在连蛋都在陪你一起祈愿了")
        case 8: return t("하늘: \"접수했습니다. 검토 후 답변드릴게요\"", "heaven: \"received, we'll get back to you\"", "天国「受け付けました。確認後ご連絡します」", "el cielo: «recibido, le responderemos»", "le ciel : « bien reçu, nous revenons vers vous »", "o céu: \"recebido, retornaremos o contato\"", "Himmel: „Eingegangen, wir melden uns bei Ihnen“", "небеса: «заявка принята, мы с вами свяжемся»", "上天：“已收到，稍后回复”")
        case 9: return t("알이 방금 \"그만…\"이라고 한 것 같음", "the egg just whispered \"please stop\"", "タマゴが今「やめて…」ってささやいた気がする", "creo que el huevo acaba de susurrar «para…»", "l'œuf vient de murmurer « arrête… »", "o ovo acabou de sussurrar \"para…\"", "das Ei hat gerade „hör auf…“ geflüstert", "яйцо только что прошептало «хватит…»", "蛋小声说：“求你停下吧”")
        default: return t("전설 나오면 이건 실력임", "if a legendary hatches, that's pure skill", "伝説が出たらそれは実力", "si sale un legendario, es pura habilidad", "si un légendaire éclot, c'est du talent pur", "se sair um lendário, é pura habilidade", "schlüpft ein Legendäres, ist das reine Skill", "вылупится легендарный — это чистый скилл", "要是孵出传说的宝可梦，那全凭实力")
        }
    }

    /// Hatch notification body once the egg was prayed over; the joke follows the outcome.
    func notifPrayerHatchBody(_ name: String, prayers n: Int, shiny: Bool, rarity: Rarity) -> String {
        if shiny && rarity == .legendary {
            return t("기도 \(n)번… 하늘이 진심이었다. 이로치 \(name)!", "\(n) prayers… heaven went all in. Shiny \(name)!", "お祈り\(n)回… 天も本気だった。色違いの\(name)！", "¡\(n) oraciones… el cielo fue con todo. \(name) variocolor!", "\(n) prières… le ciel a tout donné. \(name) chromatique !", "\(n) orações… o céu foi com tudo. \(name) shiny!", "\(n) Gebete… der Himmel hat alles gegeben. Schillerndes \(name)!", "\(n) молитв… небеса постарались на все сто. Шайни \(name)!", "祈愿 \(n) 次，上天全力以赴了。是异色\(name)！")
        }
        if rarity == .legendary {
            return t("기도 \(n)번… 통했다?! \(KoreanParticle.subject.attach(to: name)) 나왔어요!", "\(n) prayers… it worked?! \(name) hatched!", "お祈り\(n)回… 通じた？！\(name) が生まれました！", "\(n) oraciones… ¿funcionó?! ¡Salió \(name)!", "\(n) prières… ça a marché ?! \(name) est sorti !", "\(n) orações… funcionou?! Saiu \(name)!", "\(n) Gebete… hat es gewirkt?! \(name) ist geschlüpft!", "\(n) молитв… сработало?! Вылупился \(name)!", "祈愿 \(n) 次，真的灵验了？！\(name)孵出来了！")
        }
        if shiny {
            return t("기도 \(n)번에 이로치까지?! \(KoreanParticle.subject.attach(to: name)) 나왔어요!", "\(n) prayers AND it's shiny?! \(name) hatched!", "お祈り\(n)回で色違いまで？！\(name) が生まれました！", "¿\(n) oraciones Y encima variocolor?! ¡Salió \(name)!", "\(n) prières ET en plus chromatique ?! \(name) est sorti !", "\(n) orações E ainda shiny?! Saiu \(name)!", "\(n) Gebete UND dann noch schillernd?! \(name) ist geschlüpft!", "\(n) молитв И ещё шайни?! Вылупился \(name)!", "祈愿 \(n) 次，居然还是异色？！\(name)孵出来了！")
        }
        if rarity == .common {
            return t("기도 \(n)번 끝에 \(KoreanParticle.subject.attach(to: name)) 나왔어요. 하늘도 오늘 바빴나 봐요.", "\(n) prayers later: \(name). Heaven must be swamped today.", "お祈り\(n)回の末、\(name) が生まれました。天国も今日は忙しかったみたい。", "Tras \(n) oraciones: \(name). El cielo debe de andar saturado hoy.", "Après \(n) prières : \(name). Le ciel doit être débordé aujourd'hui.", "Após \(n) orações: \(name). O céu deve estar lotado hoje.", "Nach \(n) Gebeten: \(name). Der Himmel hat heute wohl viel zu tun.", "После \(n) молитв: \(name). У небес сегодня, видимо, много дел.", "祈愿 \(n) 次后，孵出了\(name)。上天今天大概很忙。")
        }
        return t("기도 \(n)번 끝에 \(KoreanParticle.subject.attach(to: name)) 나왔어요. 반은 통한 걸로 칩시다.", "\(n) prayers later: \(name). Let's call it half a miracle.", "お祈り\(n)回の末、\(name) が生まれました。半分は通じたってことにしよう。", "Tras \(n) oraciones: \(name). Digamos que fue medio milagro.", "Après \(n) prières : \(name). Disons que c'est un demi-miracle.", "Após \(n) orações: \(name). Vamos chamar de meio milagre.", "Nach \(n) Gebeten: \(name). Nennen wir es ein halbes Wunder.", "После \(n) молитв: \(name). Считаем это половиной чуда.", "祈愿 \(n) 次后，孵出了\(name)。也算半个奇迹吧。")
    }
    var eggImminent: String { t("곧 부화해요!", "About to hatch!", "もうすぐ孵化！", "¡Está a punto de eclosionar!", "Sur le point d'éclore !", "Está quase chocando!", "Schlüpft gleich!", "Вот-вот вылупится!", "马上就要孵化了！") }
    /// 첫 실행(아직 토큰 적립 0) 안내 — "왜 아무 일도 안 일어나지"를 방지.
    /// `amount` 는 성장 난이도가 반영된 부화 임계(포맷된 값) — 고정 5M 이 아니다.
    func eggFirstRunHint(_ amount: String) -> String {
        t("로컬 AI 코딩 도구의 사용량으로 자라요. 약 \(amount) 토큰을 쓰면 알이 부화해요.",
          "Grows from your local AI coding usage. Your egg hatches after ~\(amount) tokens.",
          "ローカルの AI コーディング使用量で育ちます。約\(amount)トークンでタマゴが孵化します。",
          "Crece con el uso de tus herramientas locales de programación con IA. Tu huevo eclosiona tras unos \(amount) de tokens.",
          "Il grandit avec l'usage de tes outils de code IA locaux. Ton œuf éclôt après environ \(amount) de tokens.",
          "Cresce com o uso das suas ferramentas locais de programação com IA. O ovo choca depois de uns \(amount) de tokens.",
          "Wächst mit der Nutzung deiner lokalen KI-Coding-Tools. Nach etwa \(amount) Tokens schlüpft dein Ei.",
          "Растёт вместе с вашим локальным использованием ИИ для программирования. Яйцо вылупится примерно через \(amount) токенов.", "通过本地 AI 编程用量成长。使用约 \(amount) Token 后，蛋就会孵化。") }
    var notifEvolveTitle: String { t("✨ 진화!", "✨ Evolved!", "✨ 進化！", "✨ ¡Evolucionó!", "✨ Évolution !", "✨ Evoluiu!", "✨ Entwicklung!", "✨ Эволюция!", "✨ 进化了！") }
    /// Both names, so the notification and the floating pet's hover line say who evolved into what.
    func notifEvolveBody(from old: String, to new: String) -> String { t("\(KoreanParticle.subject.attach(to: old)) \(KoreanParticle.direction.attach(to: new)) 진화했어요!", "\(old) evolved into \(new)!", "\(old) が \(new) に進化しました！", "¡\(old) evolucionó a \(new)!", "\(old) a évolué en \(new) !", "\(old) evoluiu para \(new)!", "\(old) hat sich zu \(new) entwickelt!", "\(old) эволюционировал в \(new)!", "\(old)进化成\(new)了！") }
    // 메타몽 위장 리빌 — 진화 못 하는 메타몽이 첫 진화 순간 정체를 드러낸다.
    var notifDittoRevealTitle: String { t("🎭 어라? 메타몽!", "🎭 Huh? It's Ditto!", "🎭 あれ？メタモン！", "🎭 ¿Eh? ¡Es Ditto!", "🎭 Hein ? C'est Métamorph !", "🎭 Ué? É um Ditto!", "🎭 Huch? Ditto!", "🎭 Что? Это Ditto!", "🎭 咦？是百变怪！") }
    func notifDittoRevealBody(_ disguise: String) -> String { t("\(disguise)인 줄 알았는데 — 사실은 메타몽이었어요!", "You thought it was \(disguise) — it was Ditto all along!", "\(disguise) だと思ってた… 実はメタモンでした！", "Pensabas que era \(disguise) — ¡en realidad era Ditto!", "Tu croyais que c'était \(disguise) — c'était Métamorph depuis le début !", "Você achava que era \(disguise) — era um Ditto o tempo todo!", "Du dachtest, es wäre \(disguise) – dabei war es die ganze Zeit Ditto!", "Думали, это \(disguise)? А это всё время был Ditto!", "你以为是\(disguise)，其实一直都是百变怪！") }
    var notifShinyDittoRevealTitle: String { t("🎭✨ 어라? 이로치 메타몽!", "🎭✨ Huh? A shiny Ditto!", "🎭✨ あれ？色違いメタモン！", "🎭✨ ¿Eh? ¡Un Ditto variocolor!", "🎭✨ Hein ? Un Métamorph chromatique !", "🎭✨ Ué? Um Ditto shiny!", "🎭✨ Huch? Ein schillerndes Ditto!", "🎭✨ Что? Шайни-Ditto!", "🎭✨ 咦？是异色百变怪！") }
    /// 확률을 적지 않는다 — 이로치는 부화 때 굴렸고, 그때의 부적 보유 여부는 저장되지 않는다.
    func notifShinyDittoRevealBody(_ disguise: String) -> String { t("\(disguise)인 줄 알았는데 — 이로치 메타몽이었어요!", "You thought it was \(disguise) — it was a shiny Ditto!", "\(disguise) だと思ってた… 色違いのメタモンでした！", "Pensabas que era \(disguise) — ¡era un Ditto variocolor!", "Tu croyais que c'était \(disguise) — c'était un Métamorph chromatique !", "Você achava que era \(disguise) — era um Ditto shiny!", "Du dachtest, es wäre \(disguise) – dabei war es ein schillerndes Ditto!", "Думали, это \(disguise)? А это шайни-Ditto!", "你以为是\(disguise)，其实是异色百变怪！") }
    var notifGraduateTitle: String { t("🎓 졸업!", "🎓 Graduated!", "🎓 卒業！", "🎓 ¡Graduado!", "🎓 Diplômé !", "🎓 Formatura!", "🎓 Abschied!", "🎓 Выпуск!", "🎓 毕业了！") }
    func notifGraduateBody(_ name: String) -> String { t("\(name) — 도감에 보존! 새 알이 도착했어요.", "\(name) — saved to your Pokédex! A new egg has arrived.", "\(name) — 図鑑に保存！新しいタマゴが届きました。", "\(name) — ¡guardado en tu Pokédex! Ha llegado un nuevo huevo.", "\(name) — conservé dans ton Pokédex ! Un nouvel œuf est arrivé.", "\(name) — guardado na sua Pokédex! Chegou um novo ovo.", "\(name) – in deinem Pokédex gespeichert! Ein neues Ei ist da.", "\(name) — запись в Покедексе! Появилось новое яйцо.", "\(name)已收录到宝可梦图鉴！新的蛋来了。") }

    // MARK: 세대(지역) 도감 완성 — 지역 이름·진행·완성 알림·배지
    func regionName(_ region: PokedexRegion) -> String {
        switch region {
        case .kanto: return t("관동", "Kanto", "カントー", "Kanto", "Kanto", "Kanto", "Kanto", "Канто", "关都")
        case .johto: return t("성도", "Johto", "ジョウト", "Johto", "Johto", "Johto", "Johto", "Джото", "城都")
        case .hoenn: return t("호연", "Hoenn", "ホウエン", "Hoenn", "Hoenn", "Hoenn", "Hoenn", "Хоэнн", "丰缘")
        case .sinnoh: return t("신오", "Sinnoh", "シンオウ", "Sinnoh", "Sinnoh", "Sinnoh", "Sinnoh", "Синно", "神奥")
        case .unova: return t("하나", "Unova", "イッシュ", "Teselia", "Unys", "Unova", "Einall", "Юнова", "合众")
        }
    }

    /// Accessible label for a region filter chip, e.g. "Kanto 87/151".
    func dexRegionProgressLabel(_ region: PokedexRegion, owned: Int, total: Int) -> String {
        "\(regionName(region)) \(owned)/\(total)"
    }

    var dexNationalLabel: String {
        t("전국도감", "National Dex", "全国図鑑", "Pokédex Nacional", "Pokédex national", "Pokédex Nacional", "National-Dex", "Национальный Покедекс", "全国图鉴")
    }

    var dexUnownLabel: String {
        t("안농 도감", "Unown collection", "アンノーン図鑑", "Colección Unown", "Collection Zarbi", "Coleção Unown", "Icognito-Sammlung", "Коллекция Анноун", "未知图腾收集")
    }

    /// Help/tooltip text for an earned completion medal in the header strip.
    func dexBadgeLabel(_ badge: DexBadge) -> String {
        switch badge {
        case .region(let r):
            return t("\(regionName(r)) 도감 완성", "\(regionName(r)) Dex complete", "\(regionName(r))図鑑コンプリート",
                     "Pokédex de \(regionName(r)) completada", "Pokédex de \(regionName(r)) terminé",
                     "Pokédex de \(regionName(r)) completa", "\(regionName(r))-Dex komplett", "Покедекс \(regionName(r)) завершён", "\(regionName(r))图鉴完成")
        case .regionShiny(let r):
            return t("\(regionName(r)) 이로치 도감 완성", "Shiny \(regionName(r)) Dex complete", "\(regionName(r)) 色違い図鑑コンプリート",
                     "Pokédex variocolor de \(regionName(r)) completada", "Pokédex chromatique de \(regionName(r)) terminé",
                     "Pokédex shiny de \(regionName(r)) completa", "Schillernde \(regionName(r))-Dex komplett", "Шайни-Покедекс \(regionName(r)) завершён", "\(regionName(r))异色图鉴完成")
        case .unown:
            return t("안농 도감 완성", "Unown collection complete", "アンノーン図鑑コンプリート", "Colección Unown completada",
                     "Collection Zarbi terminée", "Coleção Unown completa", "Icognito-Sammlung komplett", "Коллекция Анноун завершена", "未知图腾收集完成")
        case .national:
            return t("전국도감 완성", "National Dex complete", "全国図鑑コンプリート", "Pokédex Nacional completada",
                     "Pokédex national terminé", "Pokédex Nacional completa", "National-Dex komplett", "Национальный Покедекс завершён", "全国图鉴完成")
        case .nationalShiny:
            return t("전국 이로치 도감 완성", "Shiny National Dex complete", "色違い全国図鑑コンプリート", "Pokédex Nacional variocolor completada",
                     "Pokédex national chromatique terminé", "Pokédex Nacional shiny completa", "Schillernde National-Dex komplett", "Шайни Национальный Покедекс завершён", "全国异色图鉴完成")
        }
    }

    func notifDexRegionCompleteTitle(_ region: String) -> String {
        t("🏅 \(region) 도감 완성!", "🏅 \(region) Dex complete!", "🏅 \(region)図鑑コンプリート！", "🏅 ¡Pokédex de \(region) completada!",
          "🏅 Pokédex de \(region) terminé !", "🏅 Pokédex de \(region) completa!", "🏅 \(region)-Dex komplett!", "🏅 Покедекс \(region) завершён!", "🏅 \(region)图鉴完成！")
    }
    func notifDexRegionCompleteBody(_ region: String) -> String {
        t("\(region) 지방의 모든 포켓몬을 모았어요!", "You've caught every Pokémon in \(region)!", "\(region)地方のすべてのポケモンを集めました！",
          "¡Has capturado todos los Pokémon de \(region)!", "Tu as capturé tous les Pokémon de \(region) !",
          "Você capturou todos os Pokémon de \(region)!", "Du hast alle Pokémon aus \(region) gefangen!", "Вы поймали всех покемонов региона \(region)!", "你已捕获\(region)的所有宝可梦！")
    }

    func notifDexRegionShinyCompleteTitle(_ region: String) -> String {
        t("✨ \(region) 이로치 도감 완성!", "✨ Shiny \(region) Dex complete!", "✨ \(region) 色違い図鑑コンプリート！", "✨ ¡Pokédex variocolor de \(region) completada!",
          "✨ Pokédex chromatique de \(region) terminé !", "✨ Pokédex shiny de \(region) completa!", "✨ Schillernde \(region)-Dex komplett!", "✨ Шайни-Покедекс \(region) завершён!", "✨ \(region)异色图鉴完成！")
    }
    func notifDexRegionShinyCompleteBody(_ region: String) -> String {
        t("\(region) 지방의 모든 포켓몬을 이로치로 모았어요!", "You've caught a shiny of every Pokémon in \(region)!", "\(region)地方のすべてのポケモンを色違いで集めました！",
          "¡Has capturado un variocolor de cada Pokémon de \(region)!", "Tu as capturé un chromatique de chaque Pokémon de \(region) !",
          "Você capturou um shiny de cada Pokémon de \(region)!", "Du hast ein schillerndes Exemplar jedes Pokémon aus \(region)!", "Вы поймали шайни каждого покемона региона \(region)!", "你已捕获\(region)所有宝可梦的异色个体！")
    }

    var notifDexUnownCompleteTitle: String {
        t("🔤 안농 도감 완성!", "🔤 Unown collection complete!", "🔤 アンノーン図鑑コンプリート！", "🔤 ¡Colección Unown completada!",
          "🔤 Collection Zarbi terminée !", "🔤 Coleção Unown completa!", "🔤 Icognito-Sammlung komplett!", "🔤 Коллекция Анноун завершена!", "🔤 未知图腾收集完成！")
    }
    var notifDexUnownCompleteBody: String {
        t("28가지 안농 형태를 모두 모았어요!", "You've collected all 28 Unown forms!", "28種類のアンノーンをすべて集めました！",
          "¡Has reunido las 28 formas de Unown!", "Tu as réuni les 28 formes de Zarbi !",
          "Você reuniu todas as 28 formas de Unown!", "Du hast alle 28 Icognito-Formen gesammelt!", "Вы собрали все 28 форм Анноуна!", "你已收集全部 28 种形态的未知图腾！")
    }

    var notifDexNationalCompleteTitle: String {
        t("🌍 전국도감 완성!", "🌍 National Dex complete!", "🌍 全国図鑑コンプリート！", "🌍 ¡Pokédex Nacional completada!",
          "🌍 Pokédex national terminé !", "🌍 Pokédex Nacional completa!", "🌍 National-Dex komplett!", "🌍 Национальный Покедекс завершён!", "🌍 全国图鉴完成！")
    }
    var notifDexNationalCompleteBody: String {
        t("1~5세대 모든 포켓몬을 모았어요!", "You've caught every Pokémon from Gen 1–5!", "第1〜5世代のすべてのポケモンを集めました！",
          "¡Has capturado todos los Pokémon de la 1.ª a la 5.ª generación!", "Tu as capturé tous les Pokémon des générations 1 à 5 !",
          "Você capturou todos os Pokémon das gerações 1 a 5!", "Du hast alle Pokémon der Generationen 1–5 gefangen!", "Вы поймали всех покемонов 1–5 поколений!", "你已捕获第 1 至 5 世代的所有宝可梦！")
    }

    var notifDexNationalShinyCompleteTitle: String {
        t("✨ 전국 이로치 도감 완성!", "✨ Shiny National Dex complete!", "✨ 色違い全国図鑑コンプリート！", "✨ ¡Pokédex Nacional variocolor completada!",
          "✨ Pokédex national chromatique terminé !", "✨ Pokédex Nacional shiny completa!", "✨ Schillernde National-Dex komplett!", "✨ Шайни Национальный Покедекс завершён!", "✨ 全国异色图鉴完成！")
    }
    var notifDexNationalShinyCompleteBody: String {
        t("모든 포켓몬의 이로치를 모았어요!", "You've caught a shiny of every Pokémon!", "すべてのポケモンの色違いを集めました！",
          "¡Has capturado un variocolor de cada Pokémon!", "Tu as capturé un chromatique de chaque Pokémon !",
          "Você capturou um shiny de cada Pokémon!", "Du hast ein schillerndes Exemplar jedes Pokémon!", "Вы поймали шайни каждого покемона!", "你已捕获所有宝可梦的异色个体！")
    }

    // MARK: Claude 한도 토큰 갱신 오류 (친절 안내)
    func limitRefreshHTTPError(_ status: Int) -> String {
        if status == 401 || status == 403 {
            return t(
                "Claude 자격증명이 만료됐거나 권한이 없어요 (\(status)). Claude Code 로그인을 확인하세요. Codex만 쓴다면 무시해도 됩니다 — Codex 한도는 따로 표시돼요.",
                "Claude credential is expired or unauthorized (\(status)). Check that you're signed in to Claude Code. If you only use Codex you can ignore this — Codex limits show separately.",
                "Claude の認証情報が期限切れか権限がありません (\(status))。Claude Code にサインインしているか確認してください。Codex のみ使用する場合は無視できます — Codex の上限は別に表示されます。",
                "La credencial de Claude expiró o no tiene permisos (\(status)). Comprueba que has iniciado sesión en Claude Code. Si solo usas Codex, puedes ignorar esto — los límites de Codex se muestran aparte.",
                "L'identifiant Claude a expiré ou n'est pas autorisé (\(status)). Vérifie que tu es connecté à Claude Code. Si tu n'utilises que Codex, ignore ceci — les limites Codex s'affichent séparément.",
                "A credencial do Claude expirou ou não tem permissão (\(status)). Verifique se você fez login no Claude Code. Se você só usa o Codex, pode ignorar — os limites do Codex aparecem à parte.",
                "Deine Claude-Anmeldedaten sind abgelaufen oder nicht berechtigt (\(status)). Prüfe, ob du bei Claude Code angemeldet bist. Wenn du nur Codex verwendest, kannst du das ignorieren – Codex-Limits werden separat angezeigt.",
                "Учётные данные Claude истекли или недействительны (\(status)). Проверьте, что вы вошли в Claude Code. Если вы пользуетесь только Codex, это можно игнорировать — лимиты Codex показываются отдельно.", "Claude 凭据已过期或未获授权（\(status)）。请确认已登录 Claude Code。若只使用 Codex，可忽略此提示，Codex 额度会单独显示。")
        }
        return t("Claude 한도 조회 실패 (\(status)).", "Failed to fetch Claude limits (\(status)).", "Claude の上限取得に失敗しました (\(status))。", "No se pudieron obtener los límites de Claude (\(status)).", "Échec de récupération des limites Claude (\(status)).", "Não foi possível obter os limites do Claude (\(status)).", "Claude-Limits konnten nicht abgerufen werden (\(status)).", "Не удалось получить лимиты Claude (\(status)).", "无法获取 Claude 额度（\(status)）。")
    }
    var limitRefreshNoCredential: String {
        t("Claude 자격증명을 찾지 못했어요. Claude Code 에 로그인하면 한도가 표시됩니다. Codex만 쓴다면 무시해도 돼요.",
          "No Claude credential found. Sign in to Claude Code to see limits. If you only use Codex you can ignore this.",
          "Claude の認証情報が見つかりません。Claude Code にサインインすると上限が表示されます。Codex のみなら無視して構いません。",
          "No se encontró ninguna credencial de Claude. Inicia sesión en Claude Code para ver los límites. Si solo usas Codex, puedes ignorar esto.",
          "Aucun identifiant Claude trouvé. Connecte-toi à Claude Code pour voir les limites. Si tu n'utilises que Codex, ignore ceci.",
          "Nenhuma credencial do Claude encontrada. Faça login no Claude Code para ver os limites. Se você só usa o Codex, pode ignorar.",
          "Keine Claude-Anmeldedaten gefunden. Melde dich bei Claude Code an, um Limits zu sehen. Wenn du nur Codex verwendest, kannst du das ignorieren.",
          "Учётные данные Claude не найдены. Войдите в Claude Code, чтобы видеть лимиты. Если вы пользуетесь только Codex, это можно игнорировать.", "未找到 Claude 凭据。请登录 Claude Code 以查看额度。若只使用 Codex，可忽略此提示。")
    }
    var limitRefreshReauthNeeded: String {
        t("Claude 자격증명에 계정 로그인 정보가 없어요. Claude Code 에서 `/login` 으로 다시 로그인하면 한도가 표시됩니다.",
          "Your Claude credential has no account sign-in. Run `/login` in Claude Code to sign in again and limits will appear.",
          "Claude の認証情報にアカウントのサインインが含まれていません。Claude Code で `/login` を実行して再度サインインすると上限が表示されます。",
          "Tu credencial de Claude no tiene una sesión de cuenta asociada. Ejecuta `/login` en Claude Code para volver a iniciar sesión y ver los límites.",
          "Ton identifiant Claude n'a pas de connexion de compte. Lance `/login` dans Claude Code pour te reconnecter et les limites apparaîtront.",
          "A credencial do Claude não está associada a nenhuma conta. Rode `/login` no Claude Code para fazer login de novo — aí os limites aparecem.",
          "Deine Claude-Anmeldedaten enthalten keine Kontoanmeldung. Führe `/login` in Claude Code aus, um dich erneut anzumelden und die Limits anzuzeigen.",
          "В учётных данных Claude нет входа в аккаунт. Выполните `/login` в Claude Code, чтобы войти снова, — и лимиты появятся.", "Claude 凭据未关联账户登录。请在 Claude Code 中运行 `/login` 重新登录，即可显示额度。")
    }
    var limitRefreshGeneric: String {
        t("Claude 한도 조회에 실패했어요. 잠시 후 다시 시도하세요.",
          "Couldn't fetch Claude limits. Please try again shortly.",
          "Claude の上限取得に失敗しました。しばらくして再試行してください。",
          "No se pudieron obtener los límites de Claude. Inténtalo de nuevo en unos momentos.",
          "Impossible de récupérer les limites Claude. Réessaie dans un instant.",
          "Não foi possível obter os limites do Claude. Tente de novo daqui a pouco.",
          "Claude-Limits konnten nicht abgerufen werden. Versuch es gleich noch einmal.",
          "Не удалось получить лимиты Claude. Попробуйте чуть позже.", "无法获取 Claude 额度，请稍后重试。")
    }
    var limitRefreshRateLimited: String {
        t("Claude 한도 조회가 일시 제한됐어요 (429). 잠시 쉬었다가 자동으로 재시도합니다.",
          "Claude limit checks are temporarily rate-limited (429). Backing off and retrying automatically.",
          "Claude の上限取得が一時的に制限されています (429)。少し待って自動的に再試行します。",
          "Las comprobaciones de límites de Claude están temporalmente limitadas (429). Se reintentará automáticamente en breve.",
          "Les vérifications de limites Claude sont temporairement restreintes (429). Pause puis nouvelle tentative automatique.",
          "As consultas de limite do Claude estão com as requisições restringidas (429). Vamos aguardar e tentar de novo automaticamente.",
          "Claude-Limitabfragen sind vorübergehend eingeschränkt (429). Nach einer kurzen Pause wird es automatisch erneut versucht.",
          "Проверки лимитов Claude временно ограничены по частоте (429). Повторим автоматически с паузой.", "Claude 额度查询暂时受到速率限制（429），正在延后自动重试。")
    }

    // MARK: Claude 세션 만료(401) 안내
    var claudeAuthExpiredTitle: String {
        t("Claude 세션 만료 — 한도가 갱신 안 돼요",
          "Claude session expired — limits can't refresh",
          "Claude セッション期限切れ — 上限を更新できません",
          "Sesión de Claude expirada — los límites no se pueden actualizar",
          "Session Claude expirée — les limites ne s'actualisent pas",
          "Sessão do Claude expirada — não dá para atualizar os limites",
          "Claude-Sitzung abgelaufen – Limits können nicht aktualisiert werden",
          "Сессия Claude истекла — лимиты не обновляются", "Claude 会话已过期，无法刷新额度")
    }
    var claudeAuthExpiredHint: String {
        t("표시된 값은 만료 전 기준이에요. 다시 시도하거나, Claude Code 를 한 번 실행하면 자동 갱신됩니다.",
          "Values shown are from before expiry. Retry, or run Claude Code once to refresh automatically.",
          "表示値は期限切れ前のものです。再試行するか、Claude Code を一度実行すると自動更新されます。",
          "Los valores mostrados son de antes de la expiración. Reinténtalo, o ejecuta Claude Code una vez para actualizarlos automáticamente.",
          "Les valeurs affichées datent d'avant l'expiration. Réessaie, ou lance Claude Code une fois pour actualiser automatiquement.",
          "Os valores exibidos são de antes da expiração. Tente de novo ou rode o Claude Code uma vez para atualizá-los automaticamente.",
          "Die angezeigten Werte stammen von vor dem Ablauf. Versuch es erneut oder starte Claude Code einmal, um sie automatisch zu aktualisieren.",
          "Показаны данные до истечения сессии. Повторите попытку или один раз запустите Claude Code — сессия обновится автоматически.", "当前显示的是过期前的数据。请重试，或运行一次 Claude Code 以自动刷新。")
    }
    func additionalAccountExpiredHint(_ folder: String) -> String {
        t("CLAUDE_CONFIG_DIR=\(folder) 로 Claude Code 를 한 번 실행한 뒤 다시 시도하세요.",
          "Run Claude Code once with CLAUDE_CONFIG_DIR=\(folder), then retry.",
          "CLAUDE_CONFIG_DIR=\(folder) で Claude Code を一度実行してから再試行してください。",
          "Ejecuta Claude Code una vez con CLAUDE_CONFIG_DIR=\(folder) y reinténtalo.",
          "Lance Claude Code une fois avec CLAUDE_CONFIG_DIR=\(folder), puis réessaie.",
          "Rode o Claude Code uma vez com CLAUDE_CONFIG_DIR=\(folder) e tente de novo.",
          "Starte Claude Code einmal mit CLAUDE_CONFIG_DIR=\(folder) und versuch es dann erneut.",
          "Один раз запустите Claude Code с CLAUDE_CONFIG_DIR=\(folder), затем повторите попытку.", "请设置 CLAUDE_CONFIG_DIR=\(folder) 并运行一次 Claude Code，然后重试。")
    }
    var retry: String { t("다시 시도", "Retry", "再試行", "Reintentar", "Réessayer", "Tentar de novo", "Erneut versuchen", "Повторить", "重试") }

    // MARK: Antigravity 세션 만료(401) 안내 — Claude 쪽과 동일 문안 구조로 통일
    var antigravityAuthExpiredTitle: String {
        t("Antigravity 세션 만료 — 한도가 갱신 안 돼요",
          "Antigravity session expired — limits can't refresh",
          "Antigravity セッション期限切れ — 上限を更新できません",
          "Sesión de Antigravity expirada — los límites no se pueden actualizar",
          "Session Antigravity expirée — les limites ne s'actualisent pas",
          "Sessão do Antigravity expirada — não dá para atualizar os limites",
          "Antigravity-Sitzung abgelaufen – Limits können nicht aktualisiert werden",
          "Сессия Antigravity истекла — лимиты не обновляются", "Antigravity 会话已过期，无法刷新额度")
    }
    var antigravityAuthExpiredHint: String {
        t("인증 토큰이 만료됐어요. 다시 시도하거나, Antigravity IDE 를 한 번 실행하면 자동 갱신됩니다.",
          "The auth token expired. Retry, or run Antigravity IDE once to refresh automatically.",
          "認証トークンの期限が切れました。再試行するか、Antigravity IDE を一度実行すると自動更新されます。",
          "El token de autenticación expiró. Reinténtalo, o ejecuta Antigravity IDE una vez para actualizarlo automáticamente.",
          "Le jeton d'authentification a expiré. Réessaie, ou lance Antigravity IDE une fois pour actualiser automatiquement.",
          "O token de autenticação expirou. Tente de novo, ou abra o Antigravity IDE uma vez para atualizar automaticamente.",
          "Das Authentifizierungs-Token ist abgelaufen. Versuch es erneut oder starte Antigravity IDE einmal, um es automatisch zu aktualisieren.",
          "Токен авторизации истёк. Повторите попытку или один раз запустите Antigravity IDE — токен обновится автоматически.", "认证凭据已过期。请重试，或运行一次 Antigravity IDE 以自动刷新。")
    }

    // MARK: OpenCode Go 공식 한도
    var openCodeGoMonthly: String {
        t("월간", "Monthly", "月間", "Mensual", "Mensuel", "Mensal", "Monatlich", "Месяц", "每月")
    }
    var openCodeGoAuthExpiredTitle: String {
        t("OpenCode Go 키 거부 — 한도가 갱신 안 돼요",
          "OpenCode Go key rejected — limits can't refresh",
          "OpenCode Go キーが拒否されました — 上限を更新できません",
          "Clave de OpenCode Go rechazada — los límites no se pueden actualizar",
          "Clé OpenCode Go refusée — les limites ne s'actualisent pas",
          "Chave do OpenCode Go recusada — não dá para atualizar os limites",
          "OpenCode-Go-Schlüssel abgelehnt – Limits können nicht aktualisiert werden",
          "Ключ OpenCode Go отклонён — лимиты не обновляются", "OpenCode Go 密钥被拒绝，无法刷新额度")
    }
    var openCodeGoAuthExpiredHint: String {
        t("OpenCode 에서 /connect 로 OpenCode Go 키를 다시 연결해 주세요.",
          "Reconnect your OpenCode Go key with /connect in OpenCode.",
          "OpenCode で /connect を使って OpenCode Go キーを再接続してください。",
          "Vuelve a conectar tu clave de OpenCode Go con /connect en OpenCode.",
          "Reconnecte ta clé OpenCode Go avec /connect dans OpenCode.",
          "Reconecte sua chave do OpenCode Go com /connect no OpenCode.",
          "Verbinde deinen OpenCode-Go-Schlüssel in OpenCode mit /connect neu.",
          "Подключите ключ OpenCode Go заново командой /connect в OpenCode.", "请在 OpenCode 中使用 /connect 重新连接 OpenCode Go 密钥。")
    }

    // MARK: Grok 공식 한도(크레딧)
    func grokCreditPeriod(weekly: Bool, monthly: Bool) -> String {
        if weekly {
            return t("주간 크레딧", "Weekly credits", "週間クレジット", "Créditos semanales", "Crédits hebdo", "Créditos semanais", "Wöchentliche Credits", "Кредиты на неделю", "每周点数")
        }
        if monthly {
            return t("월간 크레딧", "Monthly credits", "月間クレジット", "Créditos mensuales", "Crédits mensuels", "Créditos mensais", "Monatliche Credits", "Кредиты на месяц", "每月点数")
        }
        return t("크레딧", "Credits", "クレジット", "Créditos", "Crédits", "Créditos", "Credits", "Кредиты", "点数")
    }
    var grokAuthExpiredTitle: String {
        t("Grok 로그인 만료 — 한도가 갱신 안 돼요",
          "Grok login expired — limits can't refresh",
          "Grok のログイン期限切れ — 上限を更新できません",
          "Sesión de Grok expirada — los límites no se pueden actualizar",
          "Connexion Grok expirée — les limites ne s'actualisent pas",
          "Login do Grok expirado — não dá para atualizar os limites",
          "Grok-Anmeldung abgelaufen – Limits können nicht aktualisiert werden",
          "Вход в Grok истёк — лимиты не обновляются", "Grok 登录已过期，无法刷新额度")
    }
    var grokAuthExpiredHint: String {
        t("Grok CLI 를 한 번 실행하면 로그인이 갱신돼요. 안 되면 grok login 을 실행해 주세요.",
          "Run Grok CLI once to refresh the login, or run grok login.",
          "Grok CLI を一度実行するとログインが更新されます。だめなら grok login を実行してください。",
          "Ejecuta Grok CLI una vez para renovar la sesión, o ejecuta grok login.",
          "Lance Grok CLI une fois pour renouveler la connexion, ou lance grok login.",
          "Abra o Grok CLI uma vez para renovar o login, ou rode grok login.",
          "Starte Grok CLI einmal, um die Anmeldung zu erneuern, oder führe grok login aus.",
          "Запустите Grok CLI один раз, чтобы обновить вход, или выполните grok login.", "请运行一次 Grok CLI 以刷新登录，或运行 grok login。")
    }

    // MARK: Cursor 공식 한도(월간 포함 allowance)
    var cursorMonthlyIncluded: String {
        t("월간 포함 allowance", "Monthly included", "月間 included", "Incluido mensual", "Inclus mensuel", "Incluso mensal", "Monatlich inklusive", "Включено в месяц", "每月包含额度")
    }
    var cursorAutoUsage: String {
        t("Auto 사용", "Auto usage", "Auto 使用", "Uso Auto", "Usage Auto", "Uso Auto", "Auto-Nutzung", "Расход Auto", "Auto 用量")
    }
    var cursorApiUsage: String {
        t("API 사용", "API usage", "API 使用", "Uso API", "Usage API", "Uso API", "API-Nutzung", "Расход API", "API 用量")
    }
    func cursorRemainingSpend(_ amount: String) -> String {
        t("\(amount) 남음", "\(amount) left", "残り \(amount)", "Quedan \(amount)", "Reste \(amount)", "Restam \(amount)", "\(amount) übrig", "Осталось \(amount)", "剩余 \(amount)")
    }
    var cursorAuthExpiredTitle: String {
        t("Cursor 세션 만료 — 한도가 갱신 안 돼요",
          "Cursor session expired — limits can't refresh",
          "Cursor セッション期限切れ — 上限を更新できません",
          "Sesión de Cursor expirada — los límites no se pueden actualizar",
          "Session Cursor expirée — les limites ne s'actualisent pas",
          "Sessão do Cursor expirada — não dá para atualizar os limites",
          "Cursor-Sitzung abgelaufen – Limits können nicht aktualisiert werden",
          "Сессия Cursor истекла — лимиты не обновляются", "Cursor 会话已过期，无法刷新额度")
    }
    var cursorAuthExpiredHint: String {
        t("Cursor IDE 에 다시 로그인하거나, 다시 시도해 주세요.",
          "Sign in to Cursor IDE again, or retry.",
          "Cursor IDE に再度サインインするか、再試行してください。",
          "Vuelve a iniciar sesión en Cursor IDE o reinténtalo.",
          "Reconnecte-toi à Cursor IDE ou réessaie.",
          "Entre de novo no Cursor IDE ou tente de novo.",
          "Melde dich erneut in Cursor IDE an oder versuch es noch einmal.",
          "Снова войдите в Cursor IDE или повторите попытку.", "请重新登录 Cursor IDE，或重试。")
    }

    // MARK: 업데이트 알림
    func updateAvailable(_ version: String, current: String) -> String {
        t("🆕 v\(version) 사용 가능 (현재 \(current))",
          "🆕 v\(version) available (you have \(current))",
          "🆕 v\(version) が利用可能（現在 \(current)）",
          "🆕 v\(version) disponible (tienes \(current))",
          "🆕 v\(version) disponible (tu as \(current))",
          "🆕 v\(version) disponível (você tem \(current))",
          "🆕 v\(version) verfügbar (installiert: \(current))",
          "🆕 Доступна v\(version) (у вас \(current))", "🆕 v\(version) 已发布（当前为 \(current)）")
    }
    var updateButton: String { t("업데이트", "Update", "更新", "Actualizar", "Mettre à jour", "Instalar", "Aktualisieren", "Обновить", "更新") }
    var skipThisVersion: String { t("이 버전 건너뛰기", "Skip this version", "このバージョンをスキップ", "Omitir esta versión", "Ignorer cette version", "Ignorar esta versão", "Diese Version überspringen", "Пропустить эту версию", "跳过此版本") }
    func skippedVersion(_ version: String) -> String {
        t("v\(version)을 건너뛰었어요",
          "You skipped v\(version)",
          "v\(version) をスキップしました",
          "Omitiste la v\(version)",
          "Tu as ignoré la v\(version)",
          "Você ignorou a v\(version)",
          "Du hast v\(version) übersprungen",
          "Вы пропустили v\(version)", "已跳过 v\(version)")
    }
    var showSkippedAgain: String { t("다시 알리기", "Show again", "もう一度表示", "Mostrar de nuevo", "Afficher à nouveau", "Mostrar de novo", "Wieder anzeigen", "Показать снова", "重新显示") }
    var updating: String { t("업데이트 중…", "Updating…", "更新中…", "Actualizando…", "Mise à jour…", "Atualizando…", "Wird aktualisiert…", "Обновление…", "更新中…") }
    var updateSectionTitle: String { t("업데이트", "Updates", "アップデート", "Actualizaciones", "Mises à jour", "Atualizações", "Aktualisierungen", "Обновления", "更新") }
    var updateNotificationsLabel: String { t("업데이트 알림", "Update notifications", "アップデート通知", "Notificaciones de actualización", "Notifications de mise à jour", "Notificações de atualização", "Hinweise auf Aktualisierungen", "Уведомления об обновлениях", "更新通知") }
    var checkForUpdatesLabel: String { t("업데이트 확인", "Check for updates", "アップデートを確認", "Buscar actualizaciones", "Rechercher des mises à jour", "Buscar atualizações", "Nach Aktualisierungen suchen", "Проверять обновления", "检查更新") }
    var checkNowButton: String { t("지금 확인", "Check now", "今すぐ確認", "Comprobar ahora", "Vérifier maintenant", "Buscar agora", "Jetzt prüfen", "Проверить сейчас", "立即检查") }
    func updateFound(_ version: String) -> String { t("새 버전 v\(version) 있어요", "Version \(version) is available", "バージョン \(version) が利用可能です", "La versión \(version) está disponible", "La version \(version) est disponible", "A versão \(version) está disponível", "Version \(version) ist verfügbar", "Доступна версия \(version)", "版本 \(version) 已发布") }
    func upToDate(_ version: String) -> String { t("최신 버전이에요 (v\(version))", "You're on the latest (v\(version))", "最新です (v\(version))", "Tienes la última versión (v\(version))", "Tu as la dernière version (v\(version))", "Você está na última versão (v\(version))", "Du hast die neueste Version (v\(version))", "У вас последняя версия (v\(version))", "已是最新版本（v\(version)）") }

    // MARK: 알림
    var notifCritical: String { t("한도 임박", "Limit imminent", "上限切迫", "Límite inminente", "Limite imminente", "Limite iminente", "Limit fast erreicht", "Лимит почти исчерпан", "即将达到上限") }
    var notifWarning: String { t("한도 경고", "Limit warning", "上限警告", "Aviso de límite", "Alerte de limite", "Aviso de limite", "Limit-Warnung", "Лимит близко", "额度警告") }
    func notifBody(_ name: String, _ percent: String) -> String {
        t("\(name) 한도 \(percent) 사용", "\(name) at \(percent)", "\(name) 上限 \(percent) 使用", "\(name) al \(percent)", "\(name) à \(percent)", "\(name) em \(percent)", "\(name): \(percent) verbraucht", "\(name): \(percent)", "\(name)已达 \(percent)")
    }
    var claudeFiveHour: String { t("Claude 5시간 세션", "Claude 5-hour session", "Claude 5時間セッション", "Sesión de 5 horas de Claude", "Session de 5 h de Claude", "Sessão de 5 horas do Claude", "Claude-5-Stunden-Sitzung", "Claude: 5-часовая сессия", "Claude 5 小时额度") }
    var claudeWeekly: String { t("Claude 주간", "Claude weekly", "Claude 週間", "Semanal de Claude", "Claude hebdo", "Semanal do Claude", "Claude – wöchentlich", "Claude: неделя", "Claude 每周额度") }
    var codexPersonalLimit: String { t("Codex 개인 한도", "Codex personal limit", "Codex 個人上限", "Límite personal de Codex", "Limite personnelle Codex", "Limite pessoal do Codex", "Persönliches Codex-Limit", "Личный лимит Codex", "Codex 个人额度") }

    // MARK: 가방 / 아이템
    var bag: String { t("가방", "Bag", "バッグ", "Bolsa", "Sac", "Bolsa", "Beutel", "Сумка", "背包") }
    var bagEmptyTitle: String { t("아직 가방이 비어있어요!", "Your bag is empty!", "バッグはまだ空っぽです！", "¡Tu bolsa todavía está vacía!", "Ton sac est encore vide !", "Sua bolsa ainda está vazia!", "Dein Beutel ist noch leer!", "Сумка пуста!", "背包还是空的！") }
    var useItem: String { t("사용하기", "Use", "つかう", "Usar", "Utiliser", "Usar", "Verwenden", "Применить", "使用") }
    var use: String { t("사용", "Use", "つかう", "Usar", "Utiliser", "Usar", "Verwenden", "Применить", "使用") }
    var cancel: String { t("취소", "Cancel", "キャンセル", "Cancelar", "Annuler", "Cancelar", "Abbrechen", "Отменить", "取消") }
    func useOnCurrent(_ name: String) -> String {
        t("\(name)에게 사용할까요?", "Use on \(name)?", "\(name) に使いますか？", "¿Usar en \(name)?", "Utiliser sur \(name) ?", "Usar em \(name)?", "Bei \(name) verwenden?", "Применить к \(name)?", "对\(name)使用？")
    }
    var useAfterHatch: String { t("부화 후 사용할 수 있어요", "Usable after hatching", "孵化後に使えます", "Se puede usar después de eclosionar", "Utilisable après l'éclosion", "Dá para usar depois que chocar", "Nach dem Schlüpfen verwendbar", "Можно применить после вылупления", "孵化后可用") }
    var useNeedsPokemon: String { t("사용할 포켓몬이 없어요", "No Pokémon to use it on", "使えるポケモンがいません", "No hay ningún Pokémon en quien usarlo", "Aucun Pokémon sur qui l'utiliser", "Nenhum Pokémon para usar o item", "Kein Pokémon, bei dem du es verwenden kannst", "Не к кому применить", "没有可使用道具的宝可梦") }

    /// Rare Candy batch preview, including carryover and graduation waste.
    var candyGraduates: String {
        t("이 포켓몬은 졸업할 것으로 예상돼요.", "Expected to graduate.", "卒業する見込みです。",
          "Se espera que se gradúe.", "Devrait terminer sa croissance.",
          "Deve se formar.", "Schließt voraussichtlich sein Training ab.", "Ожидается выпуск.", "预计将毕业。")
    }
    func candyCarryoverXP(_ xp: String) -> String {
        t("예상 진화 후 이월 경험치: \(xp) XP.",
          "Expected after evolution: \(xp) XP carried over.",
          "進化後の予想繰越経験値：\(xp) XP。",
          "Tras evolucionar: \(xp) XP de remanente previsto.",
          "Après évolution : \(xp) XP de report prévu.",
          "Após evoluir: previsão de \(xp) XP restantes.",
          "Nach der Entwicklung: voraussichtlich \(xp) EP übertragen.",
          "После эволюции ожидается перенос \(xp) XP.", "预计进化后保留 \(xp) 经验值。")
    }
    func candyDiscardedXP(_ xp: String) -> String {
        t("졸업 시 남는 \(xp) XP는 사라져요.", "On graduation, \(xp) leftover XP will be discarded.",
          "卒業時、余った\(xp) XPは失われます。", "Al graduarse, se perderán \(xp) XP sobrantes.",
          "À la fin de la croissance, les \(xp) XP restants seront perdus.",
          "Ao se formar, \(xp) XP restantes serão descartados.",
          "Beim Trainingsabschluss verfallen \(xp) überschüssige EP.",
          "При выпуске сгорит остаток: \(xp) XP.", "毕业时，剩余的 \(xp) 经验值将被舍弃。")
    }

    /// 아이템 표시명 — species 처럼 공식 현지명.
    func itemName(_ kind: ItemKind) -> String {
        switch kind {
        case .rareCandy: return t("이상한 사탕", "Rare Candy", "ふしぎなアメ", "Caramelo Raro", "Super Bonbon", "Doce Raro", "Sonderbonbon", "Редкая конфета", "神奇糖果")
        case .mint:      return t("민트", "Mint", "ミント", "Menta", "Menthe", "Menta", "Minze", "Мята", "薄荷")
        case .shinyCharm: return t("이로치 부적", "Shiny Charm", "ひかるおまもり", "Amuleto Iris", "Charme Chroma", "Amuleto Shiny", "Schillerpin", "Шайни-талисман", "闪耀护符")
        }
    }
    func itemDescription(_ kind: ItemKind) -> String {
        switch kind {
        case .rareCandy:
            let xp = TokenFormatter.compact(RareCandy.xp)   // 상수에서 파생(하드코딩 드리프트 방지)
            return t("현재 포켓몬의 경험치를 \(xp) 올려줘요.",
                     "Raises your Pokémon's EXP by \(xp).",
                     "ポケモンの経験値を\(xp)上げます。",
                     "Aumenta la experiencia de tu Pokémon en \(xp).",
                     "Augmente l'EXP de ton Pokémon de \(xp).",
                     "Aumenta a experiência do seu Pokémon em \(xp).",
                     "Gibt deinem aktuellen Pokémon \(xp) EP.",
                     "Увеличивает опыт покемона на \(xp).", "为宝可梦增加 \(xp) 经验值。")
        case .mint:
            return t("현재 포켓몬의 성격을 랜덤으로 바꿔줘요.",
                     "Randomly changes your Pokémon's nature.",
                     "ポケモンのせいかくをランダムに変えます。",
                     "Cambia aleatoriamente la naturaleza de tu Pokémon.",
                     "Change aléatoirement la nature de ton Pokémon.",
                     "Muda a natureza do seu Pokémon aleatoriamente.",
                     "Ändert das Wesen deines aktuellen Pokémon zufällig.",
                     "Случайно меняет характер покемона.", "随机改变宝可梦的性格。")
        case .shinyCharm:
            return t("보유하면 이로치 포켓몬이 태어날 확률이 올라가요.",
                     "While owned, raises the chance of hatching a shiny.",
                     "持っていると色違いが生まれる確率が上がります。",
                     "Mientras lo tengas, aumenta la probabilidad de que nazca un Pokémon variocolor.",
                     "Tant que tu le possèdes, augmente les chances qu'un Pokémon chromatique éclose.",
                     "Enquanto estiver na sua bolsa, aumenta a chance de nascer um Pokémon shiny.",
                     "Erhöht im Beutel die Chance, dass ein schillerndes Pokémon schlüpft.",
                     "Пока он у вас, повышает шанс, что вылупится шайни.", "持有时，提高孵出异色宝可梦的概率。")
        }
    }
    /// 가방 사용 컨트롤의 효과 힌트 — 민트("성격 랜덤 변경", 사탕의 "+XP" 자리).
    var mintEffectHint: String { t("성격 랜덤 변경", "Random nature", "せいかくランダム変更", "Naturaleza aleatoria", "Nature aléatoire", "Natureza aleatória", "Zufälliges Wesen", "Случайный характер", "随机性格") }

    // MARK: 상점 (재화 = 사용한 토큰)
    var shop: String { t("상점", "Shop", "ショップ", "Tienda", "Boutique", "Loja", "Laden", "Магазин", "商店") }
    var spendableTokens: String { t("쓸 수 있는 토큰", "Spendable tokens", "使えるトークン", "Tokens disponibles", "Tokens disponibles", "Tokens disponíveis", "Verfügbare Tokens", "Доступно токенов", "可用 Token") }
    var shopHint: String { t("사용한 토큰으로 아이템을 살 수 있어요.", "Spend the tokens you've used on items.", "使ったトークンでアイテムを購入できます。", "Usa los tokens que has consumido para comprar objetos.", "Dépense les tokens que tu as consommés pour acheter des objets.", "Compre itens com os tokens que você já usou.", "Mit deinen verbrauchten Tokens kannst du Gegenstände kaufen.", "Тратьте использованные токены на предметы.", "用已消耗的 Token 购买道具。") }
    var buy: String { t("구매", "Buy", "購入", "Comprar", "Acheter", "Comprar", "Kaufen", "Купить", "购买") }
    func buyConfirm(_ name: String) -> String { t("\(name) 구매할까요?", "Buy \(name)?", "\(name) を購入しますか？", "¿Comprar \(name)?", "Acheter \(name) ?", "Comprar \(name)?", "\(name) kaufen?", "Купить «\(name)»?", "购买\(name)？") }
    var notEnoughTokens: String { t("토큰이 부족해요", "Not enough tokens", "トークンが足りません", "No tienes suficientes tokens", "Pas assez de tokens", "Tokens insuficientes", "Nicht genug Tokens", "Недостаточно токенов", "Token 不足") }
    func ownedCount(_ n: Int) -> String { t("보유 ×\(n)", "Owned ×\(n)", "所持 ×\(n)", "En posesión ×\(n)", "Possédés ×\(n)", "Você tem ×\(n)", "Im Beutel ×\(n)", "Есть ×\(n)", "已拥有 ×\(n)") }
    var shopPriceLabel: String { t("가격", "Price", "価格", "Precio", "Prix", "Preço", "Preis", "Цена", "价格") }
    var ownedAlready: String { t("보유 중", "Owned", "所持済み", "En posesión", "Possédé", "Já tem", "Im Beutel", "Уже есть", "已拥有") }
    var shinyCharmEffectHint: String { t("이로치 확률 ↑ · 적용 중", "Shiny rate ↑ · active", "色違い率↑ · 適用中", "Prob. variocolor ↑ · activo", "Taux chromatique ↑ · actif", "Chance shiny ↑ · ativo", "Schillerchance ↑ · aktiv", "Шанс шайни ↑ · активен", "异色概率 ↑ · 生效中") }
    // 알 (리롤) — tier = 보증 등급 하한(nil = 보증 없는 기본 알).
    // 이름은 `rarityLabel(r) + " 알"` 식 조합으로 만들지 않는다: 한국어·영어는 맞아떨어져도 일본어에서
    // 조사가 어긋난다(レアのタマゴ vs 자연스러운 レアなタマゴ). 세 언어를 명시 트리플로 적는다.
    func eggName(_ tier: Rarity?) -> String {
        switch tier {
        case nil, .common?: return t("포켓몬 알", "Pokémon Egg", "ポケモンのタマゴ", "Huevo Pokémon", "Œuf Pokémon", "Ovo Pokémon", "Pokémon-Ei", "Яйцо покемона", "宝可梦的蛋")
        case .uncommon?:  return t("고급 알", "Uncommon Egg", "アンコモンのタマゴ", "Huevo poco común", "Œuf peu commun", "Ovo incomum", "Ungewöhnliches Ei", "Необычное яйцо", "少见的蛋")
        case .rare?:      return t("희귀 알", "Rare Egg", "レアのタマゴ", "Huevo raro", "Œuf rare", "Ovo raro", "Seltenes Ei", "Редкое яйцо", "稀有的蛋")
        case .legendary?: return t("전설 알", "Legendary Egg", "でんせつのタマゴ", "Huevo legendario", "Œuf légendaire", "Ovo lendário", "Legendäres Ei", "Легендарное яйцо", "传说的蛋")   // 미판매(FreshEgg.shopTiers)
        }
    }
    func eggDescription(_ tier: Rarity?) -> String {
        guard let tier, tier != .common else {
            return t("지금 포켓몬을 놓아주고 새 알로 다시 시작해요.",
                     "Send off your current Pokémon and start fresh with a new egg.",
                     "いまのポケモンを手放して新しいタマゴからやり直します。",
                     "Suelta a tu Pokémon actual y empieza de nuevo con un huevo nuevo.",
                     "Laisse partir ton Pokémon actuel et repars de zéro avec un nouvel œuf.",
                     "Solte seu Pokémon atual e recomece com um ovo novo.",
                     "Verabschiede dein aktuelles Pokémon und starte mit einem neuen Ei.",
                     "Отпустите текущего покемона и начните заново с новым яйцом.", "送走当前宝可梦，换一颗新的蛋重新开始。")
        }
        let r = rarityLabel(tier)
        return t("지금 포켓몬을 놓아주고 \(r) 이상이 확정으로 나오는 알을 받아요.",
                 "Send off your current Pokémon for an egg guaranteed to hatch \(r) or better.",
                 "いまのポケモンを手放して \(r) 以上が確定で孵るタマゴをもらいます。",
                 "Suelta a tu Pokémon actual y consigue un huevo garantizado de \(r) o superior.",
                 "Laisse partir ton Pokémon actuel pour un œuf garanti \(r) ou mieux.",
                 "Solte seu Pokémon atual e ganhe um ovo que garante \(r) ou melhor.",
                 "Verabschiede dein aktuelles Pokémon und erhalte ein Ei, aus dem garantiert ein Pokémon der Seltenheitsstufe \(r) oder höher schlüpft.",
                 "Отпустите текущего покемона и получите яйцо с гарантией: \(r) или выше.", "送走当前宝可梦，换一颗保证孵出\(r)或更高稀有度宝可梦的蛋。")
    }
    /// 알 상태의 상점 알 카드 비활성 사유 — 항목은 보이되 구매 버튼 아래에 한 줄로 붙는다(EggCard).
    var eggShopLockedHint: String {
        t("지금 품고 있는 알이 부화하면 살 수 있어요.",
          "Available once your current egg hatches.",
          "いま抱えているタマゴが孵ると購入できます。",
          "Disponible cuando eclosione tu huevo actual.",
          "Disponible une fois ton œuf actuel éclos.",
          "Disponível quando seu ovo atual chocar.",
          "Verfügbar, sobald dein aktuelles Ei geschlüpft ist.",
          "Станет доступно, когда вылупится текущее яйцо.", "当前的蛋孵化后即可购买。")
    }
    /// 놓아주면 무엇이 남는지 — `eggDescription` 바로 아래 줄(EggCard).
    ///
    /// 경고가 아니라 **안심**이 목적이다. `eggDescription` 이 "놓아준다"까지만 말해서 도감까지 잃는다고
    /// 읽히지만, `buyEgg` 는 `releasedDexEntry` 로 도감에 남긴다.
    ///
    /// "같은 확률"은 비유가 아니라 실제 수치다. `chooseBase` 의 가중치는 이미 수집한 base 를 ½ 로
    /// 깎는데(미수집 부스트), 그 판정인 `collectedFinals` 는 졸업에서만 채워지고 놓아줌에선 그대로다
    /// → 놓아준 종의 부화 가중치는 100% 를 유지한다. 재인큐베이션은 말하지 않는다(`eggDescription`
    /// 의 "새 알로 다시 시작해요" 와 중복).
    var eggReleaseNote: String {
        t("놓아준 포켓몬도 도감에 남고, 같은 확률로 다시 만날 수 있어요. 키운 진행도만 사라져요.",
          "A released Pokémon stays in your Pokédex and can hatch again at the same odds — only the growth progress is lost.",
          "手放したポケモンも図鑑に残り、同じ確率でまた出会えます。失われるのは育てた進み具合だけです。",
          "El Pokémon liberado permanece en la Pokédex y puede volver a salir con la misma probabilidad; solo se pierde el progreso de crianza.",
          "Un Pokémon relâché reste dans le Pokédex et peut réapparaître avec la même probabilité ; seule la progression est perdue.",
          "O Pokémon solto continua na Pokédex e pode voltar a aparecer com a mesma chance; só o progresso de criação se perde.",
          "Ein freigelassenes Pokémon bleibt im Pokédex und kann mit gleicher Wahrscheinlichkeit wieder schlüpfen; nur der Aufzuchtfortschritt geht verloren.",
          "Отпущенный покемон остаётся в Покедексе и может вылупиться снова с тем же шансом — теряется только прогресс роста.", "放生的宝可梦会保留在图鉴中，仍可按相同概率再次孵出，仅失去成长进度。")
    }
    /// 인큐베이션 중 표시하는 보증 배지 — 어떤 알을 품고 있는지 한 줄로.
    func eggGuaranteeHint(_ tier: Rarity) -> String {
        let r = rarityLabel(tier)
        return t("\(r) 이상 확정", "\(r) or better", "\(r) 以上確定", "\(r) o superior garantizado", "\(r) ou mieux garanti", "\(r) ou melhor garantido", "Garantiert \(r) oder besser", "\(r) или выше", "\(r)或更高")
    }
    func eggConfirm(_ monName: String, _ eggName: String) -> String {
        t("\(KoreanParticle.object.attach(to: monName)) 놓아주고 \(KoreanParticle.direction.attach(to: eggName)) 바꿀까요?",
          "Send off \(monName) for the \(eggName)?",
          "\(monName) を手放して \(eggName) にしますか？",
          "¿Soltar a \(monName) y cambiarlo por \(eggName)?",
          "Laisser partir \(monName) pour le \(eggName) ?",
          "Soltar \(monName) e trocar pelo \(eggName)?",
          "\(monName) verabschieden und gegen \(eggName) tauschen?",
          "Отпустить \(monName) и взять «\(eggName)»?", "送走\(monName)，换取\(eggName)？")
    }
    var freshEggShinyWarning: String { t("⚠️ 이로치 포켓몬이에요! 정말 놓아줄까요?", "⚠️ This one is shiny! Really send it off?", "⚠️ 色違いです！本当に手放しますか？", "⚠️ ¡Este es variocolor! ¿Seguro que quieres soltarlo?", "⚠️ Celui-ci est chromatique ! Vraiment le laisser partir ?", "⚠️ Esse é shiny! Quer mesmo soltar?", "⚠️ Dieses Pokémon ist schillernd! Wirklich verabschieden?", "⚠️ Это шайни! Точно отпустить?", "⚠️ 这可是异色宝可梦！确定要送走吗？") }
    var freshEggLegendaryWarning: String { t("⚠️ 전설 포켓몬이에요! 정말 놓아줄까요?", "⚠️ This is a Legendary Pokémon! Really send it off?", "⚠️ 伝説のポケモンです！本当に手放しますか？", "⚠️ ¡Es un Pokémon legendario! ¿Seguro que quieres soltarlo?", "⚠️ C'est un Pokémon légendaire ! Vraiment le laisser partir ?", "⚠️ Esse é um Pokémon lendário! Quer mesmo soltar?", "⚠️ Dieses Pokémon ist legendär! Wirklich verabschieden?", "⚠️ Это легендарный покемон! Точно отпустить?", "⚠️ 这可是传说的宝可梦！确定要送走吗？") }
    var freshEggDiscardShiny: String { t("이로치 놓아주기", "Send shiny off", "手放す", "Soltar variocolor", "Laisser partir le chromatique", "Soltar o shiny", "Schillerndes Pokémon verabschieden", "Отпустить шайни", "送走异色宝可梦") }
    var freshEggDiscardValuable: String { t("놓아주기", "Send off", "手放す", "Soltar", "Laisser partir", "Soltar", "Verabschieden", "Отпустить", "送走") }

    // MARK: 사탕 획득 알림 ("왜 받는지" = 토큰 한도를 다 채운 수고에 대한 보상)
    func notifCandyTitle(item: String, count: Int) -> String {
        t("🍬 \(item) \(count)개를 받았어요!",
          "🍬 You got \(count)× \(item)!",
          "🍬 \(item)を\(count)個もらいました！",
          "🍬 ¡Has recibido \(count)× \(item)!",
          "🍬 Tu as reçu \(count)× \(item) !",
          "🍬 Você ganhou \(count)× \(item)!",
          "🍬 Du hast \(count)× \(item) erhalten!",
          "🍬 Вы получили: \(item) ×\(count)!", "🍬 获得 \(count) 个\(item)！")
    }
    func notifCandyBody(window: String) -> String {
        t("\(window) 토큰 한도를 다 채웠어요. 열심히 쓴 만큼 사탕을 드려요 — 포켓몬에게 써서 진화시켜 보세요!",
          "You maxed out your \(window) token limit. A treat for the effort — use it to evolve your Pokémon!",
          "\(window)のトークン上限を使い切りました。がんばったごほうびです — ポケモンに使って進化させよう！",
          "Has agotado tu límite de tokens \(window). Un premio por el esfuerzo — ¡úsalo para evolucionar a tu Pokémon!",
          "Tu as atteint ta limite de tokens \(window). Une récompense pour l'effort — utilise-la pour faire évoluer ton Pokémon !",
          "Você esgotou seu limite de tokens — \(window). Você merece um agrado: use no seu Pokémon para evoluir!",
          "Du hast das Token-Limit für \(window) ausgeschöpft. Eine Belohnung für deinen Einsatz – verwende sie, um dein Pokémon zu entwickeln!",
          "Вы полностью исчерпали лимит токенов (\(window)). Это награда за старания — используйте её, чтобы эволюционировать покемона!", "你已用尽\(window)的 Token 额度。这是努力的奖励，快用它帮助宝可梦进化吧！")
    }

    // MARK: LAN battle
    var battleMenu: String { t("배틀", "Battle", "バトル", "Combate", "Combat", "Batalha", "Kampf", "Битва") }
    var battleTitle: String { t("LAN 배틀", "LAN Battle", "LANバトル", "Combate en red local", "Combat en réseau local", "Batalha em rede local", "LAN-Kampf", "Битва по локальной сети") }
    var battlePickTeam: String { t("배틀에 나갈 포켓몬을 최대 3마리 고르세요. 첫 번째가 선봉입니다.", "Pick up to 3 Pokémon. The first one leads.", "バトルに出すポケモンを3匹まで選んでください。1匹目が先頭です。", "Elige hasta 3 Pokémon. El primero sale en cabeza.", "Choisissez jusqu’à 3 Pokémon. Le premier ouvre le combat.", "Escolha até 3 Pokémon. O primeiro entra na frente.", "Wähle bis zu 3 Pokémon. Das erste kämpft zuerst.", "Выберите до 3 покемонов. Первый выходит в бой первым.") }
    var battleNoPokemon: String { t("배틀에 나갈 포켓몬이 아직 없어요. 먼저 알을 부화시키세요.", "No Pokémon to battle with yet. Hatch an egg first.", "バトルに出せるポケモンがまだいません。まずタマゴをかえしましょう。", "Aún no tienes Pokémon para combatir. Primero eclosiona un huevo.", "Aucun Pokémon pour combattre. Faites d’abord éclore un Œuf.", "Ainda não há Pokémon para batalhar. Choque um ovo primeiro.", "Noch kein Pokémon zum Kämpfen. Brüte zuerst ein Ei aus.", "Пока нет покемонов для битвы. Сначала выведите покемона из яйца.") }
    var battleFindOpponents: String { t("상대 찾기", "Find opponents", "相手を探す", "Buscar rivales", "Chercher des adversaires", "Procurar oponentes", "Gegner suchen", "Найти соперников") }
    var battlePreparing: String { t("배틀 엔진을 준비하는 중…", "Preparing the battle engine…", "バトルエンジンを準備しています…", "Preparando el motor de combate…", "Préparation du moteur de combat…", "Preparando o motor de batalha…", "Kampf-Engine wird vorbereitet …", "Готовим боевой движок…") }
    var battleDownloadFailed: String { t("배틀 엔진을 내려받지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요.", "The battle engine could not be downloaded. Check your internet connection and try again.", "バトルエンジンをダウンロードできませんでした。インターネット接続を確認して、もう一度お試しください。", "No se pudo descargar el motor de combate. Revisa tu conexión a internet e inténtalo de nuevo.", "Impossible de télécharger le moteur de combat. Vérifiez votre connexion internet et réessayez.", "Não foi possível baixar o motor de batalha. Verifique sua internet e tente de novo.", "Die Kampf-Engine konnte nicht geladen werden. Prüfe deine Internetverbindung und versuche es erneut.", "Не удалось загрузить боевой движок. Проверьте подключение к интернету и попробуйте ещё раз.") }
    var battleSearching: String { t("같은 네트워크에서 상대를 찾는 중…", "Looking for opponents on this network…", "同じネットワークで相手を探しています…", "Buscando rivales en esta red…", "Recherche d’adversaires sur ce réseau…", "Procurando oponentes nesta rede…", "Suche Gegner in diesem Netzwerk …", "Ищем соперников в этой сети…") }
    var battleSearchingHint: String { t("상대도 PokeTokenBar에서 배틀 창을 열고 팀을 골라야 보입니다.", "The other player must open Battle in PokeTokenBar and pick a team too.", "相手もPokeTokenBarでバトルを開き、チームを選ぶと表示されます。", "El otro jugador también debe abrir Combate en PokeTokenBar y elegir equipo.", "L’autre joueur doit aussi ouvrir Combat dans PokeTokenBar et choisir une équipe.", "O outro jogador também precisa abrir Batalha no PokeTokenBar e escolher um time.", "Der andere Spieler muss in PokeTokenBar ebenfalls Kampf öffnen und ein Team wählen.", "Соперник тоже должен открыть «Битву» в PokeTokenBar и выбрать команду.") }
    var battleAddressHint: String { t("상대가 보이지 않나요? 네트워크가 검색을 막을 수 있어요. 상대의 주소로 직접 연결하세요.", "Can’t see the other player? Some networks block discovery. Connect with their address instead.", "相手が表示されませんか？ネットワークが検索をブロックしていることがあります。相手のアドレスで直接接続してください。", "¿No ves al otro jugador? Algunas redes bloquean la búsqueda. Conéctate con su dirección.", "L’autre joueur n’apparaît pas ? Certains réseaux bloquent la découverte. Connectez-vous avec son adresse.", "Não vê o outro jogador? Algumas redes bloqueiam a busca. Conecte-se pelo endereço dele.", "Der andere Spieler erscheint nicht? Manche Netzwerke blockieren die Suche. Verbinde dich über seine Adresse.", "Не видите соперника? Некоторые сети блокируют поиск. Подключитесь по его адресу.") }
    func battleYourAddress(_ address: String) -> String {
        t("내 주소: \(address)", "Your address: \(address)", "あなたのアドレス: \(address)", "Tu dirección: \(address)",
          "Votre adresse : \(address)", "Seu endereço: \(address)", "Deine Adresse: \(address)", "Ваш адрес: \(address)")
    }
    var battleAddressPlaceholder: String { t("상대의 주소", "Their address", "相手のアドレス", "Su dirección", "Son adresse", "Endereço dele", "Seine Adresse", "Адрес соперника") }
    var battleScanVPN: String { t("VPN에서 찾기", "Search the VPN", "VPNで探す", "Buscar en la VPN", "Chercher sur le VPN", "Procurar na VPN", "Im VPN suchen", "Искать в VPN") }
    var battleConnect: String { t("연결", "Connect", "接続", "Conectar", "Connexion", "Conectar", "Verbinden", "Подключиться") }
    var battleChatPlaceholder: String { t("메시지 보내기", "Send a message", "メッセージを送る", "Enviar un mensaje", "Envoyer un message", "Enviar uma mensagem", "Nachricht senden", "Написать сообщение") }
    var battleTypes: String { t("타입 상성", "Type matchups", "タイプ相性", "Tabla de tipos", "Table des types", "Tabela de tipos", "Typen-Tabelle", "Типы и урон") }
    var battleTakesDamage: String { t("받는 데미지", "Takes damage from", "受けるダメージ", "Recibe daño de", "Subit des dégâts de", "Recebe dano de", "Erleidet Schaden durch", "Получает урон от") }
    func battleDealsDamage(_ type: String) -> String {
        t("\(type) 기술의 데미지", "\(type) moves hit", "\(type)技のダメージ", "Ataques \(type) contra", "Attaques \(type) contre",
          "Ataques \(type) contra", "\(type)-Attacken gegen", "Атаки типа «\(type)» бьют")
    }
    var battleTypesNote: String { t("타입 상성만 반영합니다. 특성은 계산하지 않습니다.", "Type chart only; abilities are not counted.", "タイプ相性のみ。特性は計算しません。", "Solo tabla de tipos; no se cuentan las habilidades.", "Table des types seule ; les talents ne sont pas pris en compte.", "Só a tabela de tipos; habilidades não contam.", "Nur Typen-Tabelle; Fähigkeiten zählen nicht.", "Только таблица типов, способности не учитываются.") }
    var battlePower: String { t("위력", "Power", "威力", "Potencia", "Puissance", "Poder", "Stärke", "Сила") }
    var battleAccuracy: String { t("명중", "Accuracy", "命中", "Precisión", "Précision", "Precisão", "Genauigkeit", "Точность") }
    var battlePriority: String { t("우선도", "Priority", "優先度", "Prioridad", "Priorité", "Prioridade", "Priorität", "Приоритет") }
    func battleCategory(_ category: String) -> String {
        switch category {
        case "Physical": return t("물리", "Physical", "物理", "Físico", "Physique", "Físico", "Physisch", "Физическая")
        case "Special": return t("특수", "Special", "特殊", "Especial", "Spécial", "Especial", "Spezial", "Специальная")
        case "Status": return t("변화", "Status", "変化", "Estado", "Statut", "Status", "Status", "Статусная")
        default: return category
        }
    }
    /// `type` is the simulator's English type name; an unknown one is shown as-is.
    func battleType(_ type: String) -> String {
        switch type {
        case "Normal": return t("노말", "Normal", "ノーマル", "Normal", "Normal", "Normal", "Normal", "Обычный")
        case "Fire": return t("불꽃", "Fire", "ほのお", "Fuego", "Feu", "Fogo", "Feuer", "Огненный")
        case "Water": return t("물", "Water", "みず", "Agua", "Eau", "Água", "Wasser", "Водный")
        case "Electric": return t("전기", "Electric", "でんき", "Eléctrico", "Électrik", "Elétrico", "Elektro", "Электрический")
        case "Grass": return t("풀", "Grass", "くさ", "Planta", "Plante", "Planta", "Pflanze", "Травяной")
        case "Ice": return t("얼음", "Ice", "こおり", "Hielo", "Glace", "Gelo", "Eis", "Ледяной")
        case "Fighting": return t("격투", "Fighting", "かくとう", "Lucha", "Combat", "Lutador", "Kampf", "Боевой")
        case "Poison": return t("독", "Poison", "どく", "Veneno", "Poison", "Venenoso", "Gift", "Ядовитый")
        case "Ground": return t("땅", "Ground", "じめん", "Tierra", "Sol", "Terrestre", "Boden", "Земляной")
        case "Flying": return t("비행", "Flying", "ひこう", "Volador", "Vol", "Voador", "Flug", "Летающий")
        case "Psychic": return t("에스퍼", "Psychic", "エスパー", "Psíquico", "Psy", "Psíquico", "Psycho", "Психический")
        case "Bug": return t("벌레", "Bug", "むし", "Bicho", "Insecte", "Inseto", "Käfer", "Насекомое")
        case "Rock": return t("바위", "Rock", "いわ", "Roca", "Roche", "Pedra", "Gestein", "Каменный")
        case "Ghost": return t("고스트", "Ghost", "ゴースト", "Fantasma", "Spectre", "Fantasma", "Geist", "Призрачный")
        case "Dragon": return t("드래곤", "Dragon", "ドラゴン", "Dragón", "Dragon", "Dragão", "Drache", "Драконий")
        case "Dark": return t("악", "Dark", "あく", "Siniestro", "Ténèbres", "Sombrio", "Unlicht", "Тёмный")
        case "Steel": return t("강철", "Steel", "はがね", "Acero", "Acier", "Aço", "Stahl", "Стальной")
        default: return type
        }
    }
    var battleChallenge: String { t("도전", "Challenge", "挑戦", "Desafiar", "Défier", "Desafiar", "Herausfordern", "Вызвать") }
    func battleChallenging(_ name: String) -> String {
        t("\(name) 님의 응답을 기다리는 중…", "Waiting for \(name) to answer…", "\(name) さんの返事を待っています…",
          "Esperando la respuesta de \(name)…", "En attente de la réponse de \(name)…", "Aguardando a resposta de \(name)…",
          "Warte auf Antwort von \(name) …", "Ждём ответа от \(name)…")
    }
    func battleIncoming(_ name: String) -> String {
        t("\(name) 님이 배틀을 신청했어요!", "\(name) challenges you to a battle!", "\(name) さんがバトルを申し込みました！",
          "\(name) te desafía a un combate.", "\(name) vous défie en combat !", "\(name) desafiou você para uma batalha!",
          "\(name) fordert dich zum Kampf heraus!", "\(name) вызывает вас на битву!")
    }
    var battleAccept: String { t("수락", "Accept", "受ける", "Aceptar", "Accepter", "Aceitar", "Annehmen", "Принять") }
    var battleDecline: String { t("거절", "Decline", "断る", "Rechazar", "Refuser", "Recusar", "Ablehnen", "Отклонить") }
    var battleChangeTeam: String { t("팀 변경", "Change team", "チーム変更", "Cambiar equipo", "Changer d’équipe", "Trocar time", "Team ändern", "Сменить команду") }
    var battleWaiting: String { t("상대의 선택을 기다리는 중…", "Waiting for the opponent…", "相手の選択を待っています…", "Esperando al rival…", "En attente de l’adversaire…", "Aguardando o oponente…", "Warte auf den Gegner …", "Ждём хода соперника…") }
    var battleSwitch: String { t("교체", "Switch", "交代", "Cambiar", "Changer", "Trocar", "Wechseln", "Замена") }
    var battleChooseNext: String { t("다음에 내보낼 포켓몬을 고르세요.", "Choose your next Pokémon.", "次に出すポケモンを選んでください。", "Elige a tu siguiente Pokémon.", "Choisissez votre prochain Pokémon.", "Escolha seu próximo Pokémon.", "Wähle dein nächstes Pokémon.", "Выберите следующего покемона.") }
    var battleForfeit: String { t("항복", "Forfeit", "降参", "Rendirse", "Abandonner", "Desistir", "Aufgeben", "Сдаться") }
    var battleForfeitConfirm: String { t("정말 항복할까요?", "Forfeit this battle?", "本当に降参しますか？", "¿Rendirte en este combate?", "Abandonner ce combat ?", "Desistir desta batalha?", "Diesen Kampf aufgeben?", "Сдаться в этой битве?") }
    var battleWon: String { t("승리!", "You won!", "勝利！", "¡Has ganado!", "Victoire !", "Você venceu!", "Du hast gewonnen!", "Победа!") }
    var battleLost: String { t("패배…", "You lost…", "敗北…", "Has perdido…", "Défaite…", "Você perdeu…", "Du hast verloren …", "Поражение…") }
    var battleTie: String { t("무승부", "It's a tie", "引き分け", "Empate", "Égalité", "Empate", "Unentschieden", "Ничья") }
    var battleBackToLobby: String { t("로비로 돌아가기", "Back to lobby", "ロビーに戻る", "Volver a la sala", "Retour au salon", "Voltar ao lobby", "Zurück zur Lobby", "Вернуться в лобби") }
    var battleNoticeDeclined: String { t("상대가 도전을 받지 않았어요.", "The opponent did not take the challenge.", "相手は挑戦を受けませんでした。", "El rival no ha aceptado el desafío.", "L’adversaire n’a pas relevé le défi.", "O oponente não aceitou o desafio.", "Der Gegner hat die Herausforderung nicht angenommen.", "Соперник не принял вызов.") }
    var battleNoticeDisconnected: String { t("상대와의 연결이 끊어졌어요.", "The opponent disconnected.", "相手との接続が切れました。", "El rival se ha desconectado.", "L’adversaire s’est déconnecté.", "O oponente se desconectou.", "Die Verbindung zum Gegner wurde getrennt.", "Соперник отключился.") }
    var battleNoticeEngineFailed: String { t("배틀을 시작하지 못했어요.", "The battle could not be started.", "バトルを開始できませんでした。", "No se pudo iniciar el combate.", "Impossible de lancer le combat.", "Não foi possível iniciar a batalha.", "Der Kampf konnte nicht gestartet werden.", "Не удалось начать битву.") }
    var battleNoticeNetworkFailed: String { t("로컬 네트워크를 사용할 수 없어요. 시스템 설정 › 개인정보 보호 및 보안 › 로컬 네트워크에서 PokeTokenBar를 허용해 주세요.", "The local network is unavailable. Allow PokeTokenBar under System Settings › Privacy & Security › Local Network.", "ローカルネットワークを使用できません。システム設定 › プライバシーとセキュリティ › ローカルネットワークでPokeTokenBarを許可してください。", "La red local no está disponible. Permite PokeTokenBar en Ajustes del Sistema › Privacidad y seguridad › Red local.", "Réseau local indisponible. Autorisez PokeTokenBar dans Réglages Système › Confidentialité et sécurité › Réseau local.", "A rede local está indisponível. Permita o PokeTokenBar em Ajustes do Sistema › Privacidade e Segurança › Rede Local.", "Das lokale Netzwerk ist nicht verfügbar. Erlaube PokeTokenBar unter Systemeinstellungen › Datenschutz & Sicherheit › Lokales Netzwerk.", "Локальная сеть недоступна. Разрешите PokeTokenBar в «Системные настройки» › «Конфиденциальность и безопасность» › «Локальная сеть».") }
}
