import Foundation

/// 【职责说明】：定义主动回忆作答前四档元认知自信度押注选项（25% / 50% / 75% / 95%），用于采集布莱尔校准样本。
/// 【设计模式】：枚举选项值对象（Confidence Bet Preset）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文科普校准语义规范。
public enum ConfidenceBetPreset: Int, CaseIterable, Sendable, Hashable, Codable, Identifiable {
    /// 纯猜测级把握度（25%）。
    case lowGuess = 25
    /// 模棱两可、刚有印象（50%）。
    case uncertainCoinFlip = 50
    /// 较有把握能讲出核心因果（75%）。
    case solidGrasp = 75
    /// 极高把握脱口而出无误（95%）。
    case nearCertain = 95

    /// 遵循 `Identifiable` 协议的百分比值。
    public var id: Int { rawValue }

    /// 面向 UI 按钮主文本的百分比串（如 `"75%"`）。
    public var percentLabel: String {
        "\(rawValue)%"
    }

    /// 面向按钮副标题的短英文定性说明。
    public var qualifierLabel: String {
        switch self {
        case .lowGuess: return "Guess"
        case .uncertainCoinFlip: return "Uncertain"
        case .solidGrasp: return "Likely"
        case .nearCertain: return "Certain"
        }
    }
}

/// 【职责说明】：标识六模块掌握度可视化图表模式（六维蛛网雷达图或横向精密遥测条形图）。
/// 【设计模式】：视图模式策略枚举（Chart Mode Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum ModuleAnalyticsChartMode: String, CaseIterable, Sendable, Hashable, Codable, Identifiable {
    /// 六轴极坐标雷达蛛网图。
    case radar
    /// 模块横向遥测进度条矩阵。
    case bars

    /// 唯一标识。
    public var id: String { rawValue }

    /// 英文可读名称。
    public var displayTitle: String {
        switch self {
        case .radar: return "Radar Web"
        case .bars: return "Module Bars"
        }
    }

    /// 对应 SF Symbols 图标名。
    public var systemImage: String {
        switch self {
        case .radar: return "pentagon"
        case .bars: return "chart.bar.xaxis"
        }
    }
}

/// 【职责说明】：筛选即将到来与当前到期 FSRS 间隔复习调度列表的状态过滤器。
/// 【设计模式】：过滤策略枚举（Schedule Filter Key）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum RecallScheduleFilter: String, CaseIterable, Sendable, Hashable, Codable, Identifiable {
    /// 显示全部已入库记忆卡片。
    case all
    /// 仅显示当前已到期亟待回忆的卡片。
    case dueNow
    /// 仅显示未来安排的巩固复习卡片。
    case upcoming

    /// 唯一标识。
    public var id: String { rawValue }

    /// 英文过滤标签名。
    public var displayTitle: String {
        switch self {
        case .all: return "All Cards"
        case .dueNow: return "Due Now"
        case .upcoming: return "Scheduled"
        }
    }
}

/// 【职责说明】：汇总单个物理模块在课程掌握、费曼明晰度与 FSRS 记忆稳定性维度的聚合遥测指标。
/// 【设计模式】：分析聚合投影 DTO（Module Analytics Projection）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义不可变原则。
public struct ModuleMasteryAnalyticsItem: Identifiable, Sendable, Equatable {
    /// 唯一标识，等于模块枚举。
    public var id: FeynmanModuleKind { module }
    /// 关联模块。
    public let module: FeynmanModuleKind
    /// 该模块总课数（通常为 6）。
    public let totalLessons: Int
    /// 已彻底掌握课数。
    public let masteredLessons: Int
    /// 正在学习推进中的课数。
    public let inProgressLessons: Int
    /// 该模块已评测课程的平均最佳明晰度分值（0 ~ 100）。
    public let meanClarityScore: Double
    /// 已入库的记忆卡片总数。
    public let totalRecallCards: Int
    /// 当前到期待复习卡片数。
    public let dueRecallCards: Int
    /// 非新卡平均 FSRS 稳定性天数。
    public let meanStabilityDays: Double
    /// 卡片平均瞬时可回忆率（`0.0 ~ 1.0`）。
    public let meanRetrievabilityFraction: Double
    /// 模块中推荐下一节待学习或待精进课程 ID。
    public let recommendedLessonID: String

    /// 掌握度归一化比例（`0.0 ~ 1.0`）。
    public var masteredFraction: Double {
        guard totalLessons > 0 else { return 0.0 }
        return min(1.0, max(0.0, Double(masteredLessons) / Double(totalLessons)))
    }

    /// 清晰度归一化比例（`0.0 ~ 1.0`）。
    public var clarityFraction: Double {
        min(1.0, max(0.0, meanClarityScore / 100.0))
    }

    /// 简短模块坐标轴代码（如 `"M1 Orbits"`）。
    public var shortAxisLabel: String {
        switch module {
        case .keplerianOrbits: return "M1 Orbits"
        case .spaceflightManeuvers: return "M2 Burns"
        case .seasonsGeometry: return "M3 Tilt"
        case .moonTidesEclipses: return "M4 Tides"
        case .apparentSky: return "M5 Sky"
        case .telescopesOptics: return "M6 Optics"
        }
    }

    /// 【业务意图】：构建单个物理模块的综合掌握与 FSRS 稳定度统计条目。
    /// 【边界条件】：所有比值自动钳制至 `[0.0, 1.0]`，天数非负。
    /// 【副作用说明】：无。
    public init(
        module: FeynmanModuleKind,
        totalLessons: Int,
        masteredLessons: Int,
        inProgressLessons: Int,
        meanClarityScore: Double,
        totalRecallCards: Int,
        dueRecallCards: Int,
        meanStabilityDays: Double,
        meanRetrievabilityFraction: Double,
        recommendedLessonID: String
    ) {
        self.module = module
        self.totalLessons = max(1, totalLessons)
        self.masteredLessons = min(self.totalLessons, max(0, masteredLessons))
        self.inProgressLessons = max(0, inProgressLessons)
        self.meanClarityScore = min(100.0, max(0.0, meanClarityScore))
        self.totalRecallCards = max(0, totalRecallCards)
        self.dueRecallCards = max(0, dueRecallCards)
        self.meanStabilityDays = max(0.0, meanStabilityDays)
        self.meanRetrievabilityFraction = min(1.0, max(0.0, meanRetrievabilityFraction))
        self.recommendedLessonID = recommendedLessonID
    }
}

/// 【职责说明】：封装最近一次提交 FSRS 主动回忆评分后的即时反馈横幅内容。
/// 【设计模式】：瞬态反馈通知 DTO（Transient Feedback Banner DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RecallLastReviewBanner: Sendable, Equatable, Identifiable {
    /// 横幅标识。
    public let id: UUID
    /// 关联课程编号。
    public let lessonID: String
    /// 提交的 FSRS 评级。
    public let grade: RecallGrade
    /// 格式化排期后的下次间隔文本（如 `"3.7d"`）。
    public let scheduledIntervalText: String
    /// 最新校准精度百分比。
    public let calibrationAccuracyPercent: Int
    /// 剩余到期卡片数量。
    public let dueRemainingCount: Int

    /// 【业务意图】：构建复习反馈横幅信息。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        lessonID: String,
        grade: RecallGrade,
        scheduledIntervalText: String,
        calibrationAccuracyPercent: Int,
        dueRemainingCount: Int
    ) {
        self.id = id
        self.lessonID = lessonID
        self.grade = grade
        self.scheduledIntervalText = scheduledIntervalText
        self.calibrationAccuracyPercent = calibrationAccuracyPercent
        self.dueRemainingCount = dueRemainingCount
    }
}

/// 【职责说明】：提供面向 FSRS 记忆调度日期与记忆状态的纯函数格式化工具，禁止在 `View.body` 中直接调用实时系统时钟 `Date()`。
/// 【设计模式】：无状态格式化工具命名空间（Deterministic Date Formatter Utility）。
/// 【设计原则】：遵循单一职责原则(SRP)与可测试确定性时钟规范。
public enum RecallScheduleDisplayFormatter {
    /// 【业务意图】：将 FSRS 浮点间隔天数格式化为面向英文界面的简洁时间尺度字符串（如 `14m`、`3.7d`、`2.1mo`），统一收口于表现层格式化器。
    /// 【边界条件】：负值及极小间隔由核心门面安全钳制至 `1m`。
    /// 【副作用说明】：纯函数，无外部副作用。
    public static func formatIntervalDays(_ days: Double) -> String {
        ObservatoryRecallFacade.formatIntervalDays(days)
    }

    /// 【业务意图】：相对给定参考时间戳计算记忆卡片距离到期的可读英文倒计时或逾期标签。
    /// 【边界条件】：严禁内部读取 `Date()`；当 `dueDate <= referenceDate` 时明确返回 `"Due now"` 或逾期描述。
    /// 【副作用说明】：纯函数，无外部副作用。
    public static func relativeDueLabel(
        dueDate: Date,
        referenceDate: Date
    ) -> String {
        let deltaSeconds = dueDate.timeIntervalSince(referenceDate)
        if deltaSeconds <= 0.0 {
            let overdueMinutes = Int((abs(deltaSeconds) / 60.0).rounded())
            if overdueMinutes < 5 {
                return "Due now"
            } else if overdueMinutes < 60 {
                return "Overdue \(overdueMinutes)m"
            } else if overdueMinutes < 1_440 {
                return "Overdue \(overdueMinutes / 60)h"
            } else {
                let days = abs(deltaSeconds) / 86_400.0
                return String(format: "Overdue %.1fd", days)
            }
        }
        let formatted = formatIntervalDays(deltaSeconds / 86_400.0)
        return "In \(formatted)"
    }

    /// 【业务意图】：将 `RecallCardMemoryState` 转换为面向英文界面徽章的清晰状态标签。
    /// 【边界条件】：覆盖全枚举值。
    /// 【副作用说明】：纯函数。
    public static func memoryStateLabel(_ state: RecallCardMemoryState) -> String {
        switch state {
        case .newCard: return "New"
        case .learning: return "Learning"
        case .review: return "Review"
        case .relearning: return "Relearning"
        }
    }
}

/// 【职责说明】：为 `RecallCardPresentation` 提供面向视图层的预派生实验台图标名，避免 SwiftUI 视图内部发生跨层链式属性访问。
/// 【设计模式】：视图展示模型扩展（Presentation Projection Extension）。
/// 【设计原则】：遵循迪米特法则(LoD)与单一职责原则(SRP)。
public extension RecallCardPresentation {
    /// 与卡片所属物理模块匹配的 SF Symbols 图标名。
    var workbenchSystemSymbolName: String {
        switch card.module {
        case .keplerianOrbits, .spaceflightManeuvers:
            return ObservatorySectionRoute.orbitalWorkbench.systemSymbolName
        case .seasonsGeometry, .moonTidesEclipses, .apparentSky:
            return ObservatorySectionRoute.celestialLab.systemSymbolName
        case .telescopesOptics:
            return ObservatorySectionRoute.opticsLab.systemSymbolName
        }
    }
}
