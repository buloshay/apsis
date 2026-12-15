import Foundation

/// 【职责说明】：描述桌面小组件“每日费曼直觉挑战”卡片所需的轻量级纯值模型。
/// 【设计模式】：跨扩展边界共享值对象（Widget Boundary DTO）。
/// 【设计原则】：遵循接口隔离原则(ISP)与模块独立编译原则，仅依赖 `Foundation` 以保证 `ApsisWidgetExtension` 独立构建成功。
public struct WidgetDailyChallenge: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 关联课程唯一标识（如 `"ORB-01"`）。
    public let id: String
    /// 所属模块英文标题。
    public let moduleTitle: String
    /// 每日挑战英文题目标题。
    public let promptTitle: String
    /// 简短费曼式直观物理学引语。
    public let feynmanHook: String
    /// 点击小组件后拉起应用直达对应工作区的深度链接路径。
    public let deepLinkURLString: String

    /// 【业务意图】：构造桌面小组件每日物理挑战条目的快照。
    /// 【边界条件】：无外部模块类型依赖。
    /// 【副作用说明】：无。
    public init(
        id: String,
        moduleTitle: String,
        promptTitle: String,
        feynmanHook: String,
        deepLinkURLString: String = "apsis://feynman/ORB-01"
    ) {
        self.id = id
        self.moduleTitle = moduleTitle
        self.promptTitle = promptTitle
        self.feynmanHook = feynmanHook
        self.deepLinkURLString = deepLinkURLString
    }

    /// 预置占位展示样本，供 WidgetKit 图库与首次冷启动渲染使用。
    public static let placeholder = WidgetDailyChallenge(
        id: "ORB-02",
        moduleTitle: "Keplerian Orbits & Energy",
        promptTitle: "Why do spacecraft speed up near periapsis?",
        feynmanHook: "Gravity pulls slightly forward on the way down, trading gravitational altitude for kinetic speed.",
        deepLinkURLString: "apsis://feynman/ORB-02"
    )
}

/// 【职责说明】：聚合主应用通过 App Group 共享容器同步给桌面及锁屏小组件的实时学习与复习快照。
/// 【设计模式】：轻量级跨进程快照模型（Cross-Target Snapshot DTO）。
/// 【设计原则】：遵循接口隔离原则(ISP)与最小知识原则(LoD)，严格不引入主应用复杂领域对象。
public struct ApsisWidgetSnapshot: Sendable, Codable, Equatable, Hashable {
    /// 快照结构版本号，用于主应用与 Widget Extension 之间平滑兼容演进。
    public let schemaVersion: Int
    /// 最近一次快照刷新时间戳。
    public let updatedAt: Date
    /// 已完全掌握（通过 5 阶段流转）的课程数。
    public let masteredLessonsCount: Int
    /// 课程总数量（标称 36 节）。
    public let totalLessonsCount: Int
    /// 当前到期亟待主动回忆的 FSRS 卡片数。
    public let dueRecallCount: Int
    /// 连续学习打卡天数。
    public let studyStreakDays: Int
    /// 费曼复述平均清晰度评分（0 ~ 100）。
    public let averageClarityScore: Double
    /// 元认知自信校准准确度百分比（0 ~ 100）。
    public let calibrationAccuracyPercent: Int
    /// 下一条即将到期或推荐复习的课程英文名。
    public let nextReviewLessonTitle: String
    /// 下一条 FSRS 复习卡片计划到期时间。
    public let nextReviewDueAt: Date?
    /// 当前展示的每日直觉挑战条目。
    public let dailyChallenge: WidgetDailyChallenge
    /// 同步时生效的主题偏好原始字符串（`"system"`, `"dark"`, `"light"`）。
    public let activeThemePreferenceRaw: String

    /// 计算整体课程掌握进度比例（`0.0 ~ 1.0`）。
    public var masteryProgressFraction: Double {
        guard totalLessonsCount > 0 else { return 0.0 }
        return min(1.0, max(0.0, Double(masteredLessonsCount) / Double(totalLessonsCount)))
    }

    /// 【业务意图】：构建同步给桌面小组件的实时仪表快照。
    /// 【边界条件】：课程总数至少为 1，评分与校准百分比钳制至合法区间。
    /// 【副作用说明】：无。
    public init(
        schemaVersion: Int = 1,
        updatedAt: Date = Date(timeIntervalSince1970: 1_767_268_800),
        masteredLessonsCount: Int,
        totalLessonsCount: Int = 36,
        dueRecallCount: Int,
        studyStreakDays: Int,
        averageClarityScore: Double,
        calibrationAccuracyPercent: Int,
        nextReviewLessonTitle: String,
        nextReviewDueAt: Date? = nil,
        dailyChallenge: WidgetDailyChallenge,
        activeThemePreferenceRaw: String = "dark"
    ) {
        self.schemaVersion = max(1, schemaVersion)
        self.updatedAt = updatedAt
        self.totalLessonsCount = max(1, totalLessonsCount)
        self.masteredLessonsCount = min(self.totalLessonsCount, max(0, masteredLessonsCount))
        self.dueRecallCount = max(0, dueRecallCount)
        self.studyStreakDays = max(0, studyStreakDays)
        self.averageClarityScore = min(100.0, max(0.0, averageClarityScore))
        self.calibrationAccuracyPercent = min(100, max(0, calibrationAccuracyPercent))
        self.nextReviewLessonTitle = nextReviewLessonTitle
        self.nextReviewDueAt = nextReviewDueAt
        self.dailyChallenge = dailyChallenge
        self.activeThemePreferenceRaw = activeThemePreferenceRaw
    }

    /// WidgetKit Gallery 预览与无缓存空状态使用的标准英文占位快照。
    public static let placeholder = ApsisWidgetSnapshot(
        schemaVersion: 1,
        updatedAt: Date(timeIntervalSince1970: 1_767_268_800),
        masteredLessonsCount: 8,
        totalLessonsCount: 36,
        dueRecallCount: 5,
        studyStreakDays: 7,
        averageClarityScore: 84.5,
        calibrationAccuracyPercent: 88,
        nextReviewLessonTitle: "Equal Areas & Angular Momentum",
        nextReviewDueAt: Date(timeIntervalSince1970: 1_767_272_400),
        dailyChallenge: .placeholder,
        activeThemePreferenceRaw: "dark"
    )
}
