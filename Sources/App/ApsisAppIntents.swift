import AppIntents
import Foundation

/// 【职责说明】：以 Swift 6 `actor` 隔离 AppIntents 后台唤醒信号与主线程应用导航协调器之间的深链接队列。
/// 【设计模式】：异步邮箱与流发布器（Actor Mailbox + AsyncStream Bridge）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 严格并发安全契约，杜绝非 Sendable 状态跨隔离域传递。
public actor ApsisIntentRouteBridge {
    /// 全局共享的捷径路由桥接实例。
    public static let shared = ApsisIntentRouteBridge()

    private var pendingURL: URL?
    private var continuations: [UUID: AsyncStream<URL>.Continuation] = [:]

    /// 【业务意图】：初始化捷径路由桥接器。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：投递来自系统 Shortcuts 或 Siri AppIntent 的观测台深链接地址。
    /// 【边界条件】：若当前尚无活跃流订阅者（例如冷启动），缓存为 `pendingURL` 等待协调器上线提取。
    /// 【副作用说明】：更新待处理 URL 并向所有活跃订阅者推送信号。
    public func enqueue(url: URL) {
        if continuations.isEmpty {
            pendingURL = url
        } else {
            for continuation in continuations.values {
                continuation.yield(url)
            }
        }
    }

    /// 【业务意图】：提取并清空冷启动期间尚未被消费的挂起深链接 URL。
    /// 【边界条件】：单次提取后立即清空，防止重复跳转。
    /// 【副作用说明】：置空 `pendingURL`。
    public func drainPendingURL() -> URL? {
        defer { pendingURL = nil }
        return pendingURL
    }

    /// 【业务意图】：订阅 AppIntent 实时路由触发的深链接异步流。
    /// 【边界条件】：消费方任务取消时自动从内部映射表中注销回调，杜绝内存泄漏。
    /// 【副作用说明】：注册流续体。
    public func urlStream() -> AsyncStream<URL> {
        let subscriptionID = UUID()
        return AsyncStream { continuation in
            self.continuations[subscriptionID] = continuation
            continuation.onTermination = { @Sendable _ in
                Task {
                    await self.removeContinuation(id: subscriptionID)
                }
            }
        }
    }

    private func removeContinuation(id: UUID) {
        continuations.removeValue(forKey: id)
    }
}

/// 【职责说明】：为苹果捷径（Shortcuts）与 Siri 语音指令暴露可参数化的 Apsis 六大工作区枚举选项。
/// 【设计模式】：强类型 AppEnum 策略标签。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文界面文案规范。
public enum ObservatoryAppIntentSection: String, AppEnum, Sendable, CaseIterable {
    /// 天文台总览与 36 课星图图谱。
    case atlas
    /// 轨道与航天动力学实验台。
    case orbitalWorkbench
    /// 天球几何、季节与日月食实验室。
    case celestialLab
    /// 二次曲面望远镜与色散光学实验室。
    case opticsLab
    /// 费曼五步交互工作坊。
    case feynmanStudio
    /// FSRS 间隔回忆与校准分析中心。
    case recallAnalytics

    /// 系统 Shortcuts 参数选择器显示名称。
    public static let typeDisplayRepresentation: TypeDisplayRepresentation = "Observatory Section"

    /// 各分区在 Shortcuts 中展示的纯英文标题与说明。
    public static let caseDisplayRepresentations: [ObservatoryAppIntentSection: DisplayRepresentation] = [
        .atlas: DisplayRepresentation(
            title: "Observatory Atlas",
            subtitle: "36-lesson curriculum & mastery constellation"
        ),
        .orbitalWorkbench: DisplayRepresentation(
            title: "Orbital Workbench",
            subtitle: "Keplerian & symplectic maneuver lab"
        ),
        .celestialLab: DisplayRepresentation(
            title: "Celestial Lab",
            subtitle: "Sky dome, seasons, eclipses & tides"
        ),
        .opticsLab: DisplayRepresentation(
            title: "Optics Lab",
            subtitle: "Sellmeier glass dispersion & ray-trace bench"
        ),
        .feynmanStudio: DisplayRepresentation(
            title: "Feynman Studio",
            subtitle: "5-stage clarity coaching & teach-back"
        ),
        .recallAnalytics: DisplayRepresentation(
            title: "Spaced Recall",
            subtitle: "FSRS v4.5 recall queue & calibration"
        )
    ]

    /// 对应的 `apsis://` 深链接主机路径片段。
    public var deepLinkURL: URL? {
        let host: String
        switch self {
        case .atlas: host = "atlas"
        case .orbitalWorkbench: host = "orbital"
        case .celestialLab: host = "celestial"
        case .opticsLab: host = "optics"
        case .feynmanStudio: host = "feynman"
        case .recallAnalytics: host = "recall"
        }
        return URL(string: "apsis://\(host)")
    }
}

/// 【职责说明】：支持通过 Siri 或 Shortcuts 将应用直接打开到用户选定的六大物理观测台分区之一。
/// 【设计模式】：系统捷径意图命令（AppIntent Command）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 并发安全规范。
public struct OpenObservatorySectionIntent: AppIntent {
    /// 系统捷径标题。
    public static let title: LocalizedStringResource = "Open Observatory Section"
    /// 捷径功能描述。
    public static let description = IntentDescription(
        "Launch Apsis directly to a selected orbital, celestial, optics, or Feynman studio workbench."
    )
    /// 运行意图时自动拉起前台主应用窗口。
    public static let openAppWhenRun: Bool = true

    /// 目标观测台工作区枚举参数。
    @Parameter(title: "Section", default: .atlas)
    public var section: ObservatoryAppIntentSection

    /// 【业务意图】：提供 AppIntents 框架所需的无参构造器。
    /// 【边界条件】：默认指向 `.atlas`。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：以指定工作区参数构造意图实例（便于代码预设与快捷方式调用）。
    /// 【边界条件】：支持全部 6 个枚举分支。
    /// 【副作用说明】：无。
    public init(section: ObservatoryAppIntentSection) {
        self.section = section
    }

    /// 【业务意图】：将对应工作区的 `apsis://` 深链接投递给 `ApsisIntentRouteBridge` 以在主窗口打开目标分区。
    /// 【边界条件】：若 URL 构造失败（理论上不可达）安全回退至 `apsis://atlas`。
    /// 【副作用说明】：向路由桥接 Actor 写入挂起深链接。
    public func perform() async throws -> some IntentResult {
        if let url = section.deepLinkURL ?? URL(string: "apsis://atlas") {
            await ApsisIntentRouteBridge.shared.enqueue(url: url)
        }
        return .result()
    }
}

/// 【职责说明】：一键直达当日宇宙直觉费曼挑战课程的原生 AppIntent。
/// 【设计模式】：系统捷径意图命令（AppIntent Command）。
/// 【设计原则】：遵循单一职责原则(SRP)与确定性时钟使用规范（通过 `SystemClock()` 解析当日课程）。
public struct OpenDailyIntuitionChallengeIntent: AppIntent {
    /// 系统捷径标题。
    public static let title: LocalizedStringResource = "Open Daily Cosmic Intuition"
    /// 捷径功能描述。
    public static let description = IntentDescription(
        "Jump straight into today's Feynman physics intuition challenge in Apsis."
    )
    /// 运行意图时打开前台主应用。
    public static let openAppWhenRun: Bool = true

    /// 【业务意图】：初始化当日宇宙直觉挑战意图。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：依据 `SystemClock()` 确定当日挑战课程编号，并发送 `apsis://feynman/<lessonID>` 深链接打开费曼工作坊。
    /// 【边界条件】：无外部磁盘 I/O 依赖，冷启动即可安全执行。
    /// 【副作用说明】：向 `ApsisIntentRouteBridge` 发送课程深链接。
    public func perform() async throws -> some IntentResult {
        let challengeLesson = ApsisCurriculumCatalog.dailyChallengeLesson(for: SystemClock().now)
        if let url = URL(string: "apsis://feynman/\(challengeLesson.id)") {
            await ApsisIntentRouteBridge.shared.enqueue(url: url)
        }
        return .result()
    }
}

/// 【职责说明】：一键打开 FSRS 间隔重复复习队列与元认知校准面板的原生 AppIntent。
/// 【设计模式】：系统捷径意图命令（AppIntent Command）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpenRecallQueueIntent: AppIntent {
    /// 系统捷径标题。
    public static let title: LocalizedStringResource = "Open Spaced Recall Queue"
    /// 捷径功能描述。
    public static let description = IntentDescription(
        "Open your due FSRS spaced recall flashcards and calibration curve in Apsis."
    )
    /// 运行意图时拉起主应用。
    public static let openAppWhenRun: Bool = true

    /// 【业务意图】：初始化打开复习队列意图。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：投递 `apsis://recall` 深链接将应用切至主动回忆分析中心。
    /// 【边界条件】：URL 静态有效。
    /// 【副作用说明】：向 `ApsisIntentRouteBridge` 写入深链接。
    public func perform() async throws -> some IntentResult {
        if let url = URL(string: "apsis://recall") {
            await ApsisIntentRouteBridge.shared.enqueue(url: url)
        }
        return .result()
    }
}

/// 【职责说明】：向 iOS / iPadOS Spotlight、Siri 与快捷指令库自动注册 Apsis 核心物理观测台捷径短语。
/// 【设计模式】：系统捷径目录提供者（AppShortcutsProvider）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英语语音短语规范。
public struct ApsisObservatoryShortcuts: AppShortcutsProvider {
    /// 注册到系统 Spotlight 与 Siri 的精选快捷指令数组。
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenDailyIntuitionChallengeIntent(),
            phrases: [
                "Open \(.applicationName) daily intuition",
                "Launch today's physics challenge in \(.applicationName)"
            ],
            shortTitle: "Daily Intuition",
            systemImageName: "sparkles"
        )

        AppShortcut(
            intent: OpenRecallQueueIntent(),
            phrases: [
                "Open spaced recall in \(.applicationName)",
                "Review FSRS queue in \(.applicationName)"
            ],
            shortTitle: "Spaced Recall",
            systemImageName: "chart.xyaxis.line"
        )

        AppShortcut(
            intent: OpenObservatorySectionIntent(),
            phrases: [
                "Open \(\.$section) in \(.applicationName)"
            ],
            shortTitle: "Open Workbench",
            systemImageName: "globe.europe.africa.fill"
        )
    }
}
