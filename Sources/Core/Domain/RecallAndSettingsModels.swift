import Foundation

/// 【职责说明】：标识 FSRS 间隔重复记忆调度算法使用的四档回忆质量评分。
/// 【设计模式】：算法评级枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum RecallGrade: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 彻底遗忘，立即重学并重置部分稳定性。
    case again
    /// 费力回忆，需缩短下次复习间隔并微调难度。
    case hard
    /// 顺利回想，按标准 FSRS 稳定性增长曲率安排下次复习。
    case good
    /// 瞬间脱口而出，给予稳定性奖励拉长复习间距。
    case easy

    /// 对应 FSRS v4.5 数学公式的标准数值评级 `1...4`。
    public var fsrsRatingValue: Int {
        switch self {
        case .again: return 1
        case .hard: return 2
        case .good: return 3
        case .easy: return 4
        }
    }

    /// 面向 UI 评分按钮的英文标签。
    public var displayLabel: String {
        switch self {
        case .again: return "Again"
        case .hard: return "Hard"
        case .good: return "Good"
        case .easy: return "Easy"
        }
    }

    /// 对应 iPad 外接键盘快捷按键提示。
    public var keyboardShortcutHint: String {
        switch self {
        case .again: return "1"
        case .hard: return "2"
        case .good: return "3"
        case .easy: return "4"
        }
    }
}

/// 【职责说明】：区分主动回忆卡片的考查题型（微复述、故障征兆识别、定量直觉、第一性原理追问）。
/// 【设计模式】：题型标签枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum RecallPromptKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 用一句话向非专业人士讲清机制。
    case teachBackMicroPrompt
    /// 给出遥测故障征兆，反推哪个物理量失效。
    case faultSymptomIdentification
    /// 基于公式尺度律快速定量直觉估算。
    case quantitativePrediction
    /// 第一性原理为什么追问。
    case firstPrinciplesWhy

    /// 面向 UI 徽章的纯英文分类名。
    public var displayTitle: String {
        switch self {
        case .teachBackMicroPrompt: return "Teach-Back Prompt"
        case .faultSymptomIdentification: return "Fault Autopsy"
        case .quantitativePrediction: return "Order-of-Magnitude"
        case .firstPrinciplesWhy: return "First Principles"
        }
    }
}

/// 【职责说明】：标识 FSRS 记忆卡片当前的调度状态生命周期阶段。
/// 【设计模式】：卡片生命周期状态枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum RecallCardMemoryState: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 尚未进行过首次复习的新卡片。
    case newCard
    /// 处于短期学习步进队列中的卡片。
    case learning
    /// 已进入长期记忆稳定性指数增长阶段的卡片。
    case review
    /// 遗忘后重新进入再学习状态的卡片。
    case relearning
}

/// 【职责说明】：保存单个物理/天文概念主动回忆卡片的内容以及 FSRS v4.5 稳定性、难度与校准状态参数。
/// 【设计模式】：FSRS 记忆状态实体（Memory State Entity）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RecallCard: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 卡片唯一标识。
    public let id: UUID
    /// 关联费曼课程 ID。
    public let lessonID: String
    /// 所属六大模块枚举。
    public let module: FeynmanModuleKind
    /// 题型分类。
    public let promptKind: RecallPromptKind
    /// 正面主动回忆提问（英文）。
    public let frontQuestion: String
    /// 背面精炼物理锚点参考答案（英文）。
    public let backAnchorExplanation: String
    /// 目标回答听众尺度。
    public let targetAudience: AudienceProfile
    /// 下次到期复习时间。
    public var dueDate: Date
    /// 上一次复习完成时间。
    public var lastReviewedAt: Date?
    /// FSRS 记忆稳定性 $S$（表示遗忘至 90% 可回忆率所需天数）。
    public var stabilityDays: Double
    /// FSRS 卡片内在难度 $D \in [1.0, 10.0]$。
    public var difficulty: Double
    /// 距上次复习实际经过的天数。
    public var elapsedDays: Double
    /// 本次排期计划跨越的天数。
    public var scheduledDays: Double
    /// 累计成功复习次数。
    public var repetitions: Int
    /// 累计遗忘复位次数。
    public var lapses: Int
    /// 当前卡片记忆周期状态。
    public var memoryState: RecallCardMemoryState
    /// 最近一次复习前声明的主观信心百分比（0 ~ 100）。
    public var lastConfidencePercent: Int?
    /// 最近一次复习是否成功回忆（`Hard`/`Good`/`Easy` 为真，`Again` 为假）。
    public var lastWasCorrect: Bool?

    /// 【业务意图】：创建或更新主动回忆记忆卡片。
    /// 【边界条件】：难度钳制在 `[1.0, 10.0]`，稳定性至少为非负。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        lessonID: String,
        module: FeynmanModuleKind,
        promptKind: RecallPromptKind,
        frontQuestion: String,
        backAnchorExplanation: String,
        targetAudience: AudienceProfile = .curiousTeen,
        dueDate: Date,
        lastReviewedAt: Date? = nil,
        stabilityDays: Double = 0.0,
        difficulty: Double = 5.0,
        elapsedDays: Double = 0.0,
        scheduledDays: Double = 0.0,
        repetitions: Int = 0,
        lapses: Int = 0,
        memoryState: RecallCardMemoryState = .newCard,
        lastConfidencePercent: Int? = nil,
        lastWasCorrect: Bool? = nil
    ) {
        self.id = id
        self.lessonID = lessonID
        self.module = module
        self.promptKind = promptKind
        self.frontQuestion = frontQuestion
        self.backAnchorExplanation = backAnchorExplanation
        self.targetAudience = targetAudience
        self.dueDate = dueDate
        self.lastReviewedAt = lastReviewedAt
        self.stabilityDays = max(0.0, stabilityDays)
        self.difficulty = min(10.0, max(1.0, difficulty))
        self.elapsedDays = max(0.0, elapsedDays)
        self.scheduledDays = max(0.0, scheduledDays)
        self.repetitions = max(0, repetitions)
        self.lapses = max(0, lapses)
        self.memoryState = memoryState
        self.lastConfidencePercent = lastConfidencePercent.map { min(100, max(0, $0)) }
        self.lastWasCorrect = lastWasCorrect
    }
}

/// 【职责说明】：记录单次直觉押注或回忆测试的主观把握度与客观正确性样本，用于绘制过度自信校准曲线。
/// 【设计模式】：审计样本值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CalibrationSampleRecord: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 样本唯一标识。
    public let id: UUID
    /// 所属课程或卡片关联编号。
    public let sourceIdentifier: String
    /// 事前声明的信心百分比（0 ~ 100）。
    public let confidencePercent: Int
    /// 事后客观验证是否准确。
    public let wasCorrect: Bool
    /// 记录时间戳。
    public let recordedAt: Date

    /// 【业务意图】：构建校准样本记录。
    /// 【边界条件】：百分比自动钳制至 `0...100`。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        sourceIdentifier: String,
        confidencePercent: Int,
        wasCorrect: Bool,
        recordedAt: Date
    ) {
        self.id = id
        self.sourceIdentifier = sourceIdentifier
        self.confidencePercent = min(100, max(0, confidencePercent))
        self.wasCorrect = wasCorrect
        self.recordedAt = recordedAt
    }
}

/// 【职责说明】：汇总单个置信度分桶（例如 70%~79%）内的校准期望准确度与实际观察命中率。
/// 【设计模式】：统计分桶聚合值对象（Calibration Bin DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CalibrationBucketStats: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 分桶唯一标识（如 `"70-80"`）。
    public let id: String
    /// 分桶下限百分比（含）。
    public let confidenceLowerBound: Int
    /// 分桶上限百分比（含）。
    public let confidenceUpperBound: Int
    /// 落入该分桶的样本总数。
    public let sampleCount: Int
    /// 实际命中的样本数量。
    public let correctCount: Int
    /// 观测实际准确率（`0.0 ~ 1.0`）。
    public let observedAccuracyFraction: Double
    /// 分桶标称期望信心均值（`0.0 ~ 1.0`）。
    public let expectedConfidenceFraction: Double

    /// 绝对校准偏差 `|expected - observed|`（越接近 0 表示元认知越精准）。
    public var calibrationGapFraction: Double {
        abs(expectedConfidenceFraction - observedAccuracyFraction)
    }

    /// 英文可读区间标题（如 `"70–89%"`）。
    public var bucketRangeLabel: String {
        "\(confidenceLowerBound)–\(confidenceUpperBound)%"
    }

    /// 【业务意图】：构建校准统计分桶。
    /// 【边界条件】：样本数至少非负。
    /// 【副作用说明】：无。
    public init(
        id: String,
        confidenceLowerBound: Int,
        confidenceUpperBound: Int,
        sampleCount: Int,
        correctCount: Int,
        observedAccuracyFraction: Double,
        expectedConfidenceFraction: Double
    ) {
        self.id = id
        self.confidenceLowerBound = confidenceLowerBound
        self.confidenceUpperBound = confidenceUpperBound
        self.sampleCount = max(0, sampleCount)
        self.correctCount = max(0, correctCount)
        self.observedAccuracyFraction = min(1.0, max(0.0, observedAccuracyFraction))
        self.expectedConfidenceFraction = min(1.0, max(0.0, expectedConfidenceFraction))
    }
}

/// 【职责说明】：标识用户偏好的双主题视觉外观模式（跟随系统、深邃观测夜空、羊皮纸星历浅色）。
/// 【设计模式】：主题偏好枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ThemeAppearancePreference: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 跟随系统浅色/深色外观设置。
    case system
    /// 强制使用深色 Observatory Midnight（Sky Guide 级深空仪表质感）。
    case dark
    /// 强制使用浅色 Ephemeris Ivory（Brilliant 级高清暖白纸面学术质感）。
    case light

    /// 面向 UI 分段选择器的英文名称。
    public var displayTitle: String {
        switch self {
        case .system: return "System"
        case .dark: return "Midnight"
        case .light: return "Ivory"
        }
    }
}

/// 【职责说明】：定义应用内六大工作区的一级导航路由标识（支持命令行调色板、深链接与底部悬浮停靠栏）。
/// 【设计模式】：全局路由枚举（Typed Navigation Route）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ObservatorySectionRoute: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 课程与天文全景图谱总览页。
    case atlas
    /// 实时三维与二维交互轨道力学实验台。
    case orbitalWorkbench
    /// 天球仪、季节日射与日月食实验室。
    case celestialLab
    /// 折射反射光线追迹与像差光学实验室。
    case opticsLab
    /// 费曼五步交互工作坊与清晰度诊断教练室。
    case feynmanStudio
    /// FSRS 间隔复习队列、校准曲线与学习档案导出中心。
    case recallAnalytics

    /// 面向导航栏与工具栏的纯英文标题。
    public var displayTitle: String {
        switch self {
        case .atlas: return "Atlas"
        case .orbitalWorkbench: return "Orbits"
        case .celestialLab: return "Celestial"
        case .opticsLab: return "Optics"
        case .feynmanStudio: return "Feynman"
        case .recallAnalytics: return "Recall"
        }
    }

    /// 完整描述性英文副标题。
    public var subtitle: String {
        switch self {
        case .atlas: return "Curriculum Map & Observatory Overview"
        case .orbitalWorkbench: return "Keplerian & Symplectic Maneuver Workbench"
        case .celestialLab: return "Sky Dome, Seasons, Tides & Eclipses"
        case .opticsLab: return "Sellmeier Dispersion & Ray-Trace Bench"
        case .feynmanStudio: return "5-Stage Mastery & Clarity Diagnostics"
        case .recallAnalytics: return "FSRS Spaced Recall & Calibration Dossier"
        }
    }

    /// 匹配的 SF Symbols 图标名。
    public var systemSymbolName: String {
        switch self {
        case .atlas: return "globe.europe.africa.fill"
        case .orbitalWorkbench: return "atom"
        case .celestialLab: return "sparkles"
        case .opticsLab: return "scope"
        case .feynmanStudio: return "text.bubble.fill"
        case .recallAnalytics: return "chart.xyaxis.line"
        }
    }
}

/// 【职责说明】：保存观测台全部全局用户偏好设置与默认仿真计算精度配置。
/// 【设计模式】：全局配置值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ObservatorySettings: Sendable, Codable, Equatable, Hashable {
    /// 外观主题偏好。
    public var themePreference: ThemeAppearancePreference
    /// 费曼复述默认受众画像。
    public var defaultAudience: AudienceProfile
    /// 是否开启 CoreHaptics 物理触觉波形反馈。
    public var hapticsEnabled: Bool
    /// 是否开启程序化声学合成音效反馈。
    public var acousticsEnabled: Bool
    /// 轨道工作台默认积分策略。
    public var preferredIntegrator: OrbitalIntegratorKind
    /// 天球实验室默认投影策略。
    public var preferredSkyProjection: SkyProjectionKind
    /// 是否在遥测面板展示完整 SI/天文高精度辅助单位。
    public var showAdvancedTelemetryUnits: Bool
    /// 每日期望复习卡片目标数。
    public var dailyRecallGoalCount: Int
    /// 最近停驻的一级分区路由。
    public var activeSectionRoute: ObservatorySectionRoute

    /// 【业务意图】：构建默认观测台偏好设置。
    /// 【边界条件】：每日目标卡片数钳制到 `1...100`。
    /// 【副作用说明】：无。
    public init(
        themePreference: ThemeAppearancePreference = .dark,
        defaultAudience: AudienceProfile = .curiousTeen,
        hapticsEnabled: Bool = true,
        acousticsEnabled: Bool = true,
        preferredIntegrator: OrbitalIntegratorKind = .yoshidaSymplectic4,
        preferredSkyProjection: SkyProjectionKind = .stereographic,
        showAdvancedTelemetryUnits: Bool = true,
        dailyRecallGoalCount: Int = 12,
        activeSectionRoute: ObservatorySectionRoute = .atlas
    ) {
        self.themePreference = themePreference
        self.defaultAudience = defaultAudience
        self.hapticsEnabled = hapticsEnabled
        self.acousticsEnabled = acousticsEnabled
        self.preferredIntegrator = preferredIntegrator
        self.preferredSkyProjection = preferredSkyProjection
        self.showAdvancedTelemetryUnits = showAdvancedTelemetryUnits
        self.dailyRecallGoalCount = min(100, max(1, dailyRecallGoalCount))
        self.activeSectionRoute = activeSectionRoute
    }
}

/// 【职责说明】：汇总单节课在学习档案导出文档中的成绩与掌握轨迹摘要。
/// 【设计模式】：只读报表子项 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DossierLessonSummary: Sendable, Codable, Equatable, Identifiable {
    /// 课程 ID。
    public let id: String
    /// 课程标题。
    public let title: String
    /// 所属模块标题。
    public let moduleTitle: String
    /// 当前阶段名称。
    public let stageTitle: String
    /// 历史最佳明晰度分数。
    public let bestClarityScore: Double
    /// 直觉押注把握度百分比。
    public let predictionConfidencePercent: Int
    /// 直觉押注客观对错结果。
    public let predictionWasCorrect: Bool?
    /// 掌握认证完成日期。
    public let masteredAt: Date?

    /// 【业务意图】：构造导出的单课成绩行。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        moduleTitle: String,
        stageTitle: String,
        bestClarityScore: Double,
        predictionConfidencePercent: Int,
        predictionWasCorrect: Bool?,
        masteredAt: Date?
    ) {
        self.id = id
        self.title = title
        self.moduleTitle = moduleTitle
        self.stageTitle = stageTitle
        self.bestClarityScore = bestClarityScore
        self.predictionConfidencePercent = predictionConfidencePercent
        self.predictionWasCorrect = predictionWasCorrect
        self.masteredAt = masteredAt
    }
}

/// 【职责说明】：封装用于分享、打印和外部归档的完整观测台个人学习档案报告。
/// 【设计模式】：导出聚合数据传输对象（Export Dossier Payload）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StudyDossierPayload: Sendable, Codable, Equatable {
    /// 生成时间戳。
    public let generatedAt: Date
    /// 应用版本号。
    public let appVersion: String
    /// 总课程数量。
    public let totalLessons: Int
    /// 已彻底掌握课程数量。
    public let masteredLessonsCount: Int
    /// 全局平均复述明晰度评分。
    public let averageClarityScore: Double
    /// 当前待复习记忆卡片数。
    public let dueRecallCardsCount: Int
    /// 元认知布莱尔评分（越接近 0 代表越不盲目自信）。
    public let calibrationBrierScore: Double
    /// 各自信区间统计分桶。
    public let calibrationBuckets: [CalibrationBucketStats]
    /// 按模块整理的各课详细表现汇总。
    public let lessonSummaries: [DossierLessonSummary]
    /// 可直接分享或保存为 `.md` 文件的纯英文学术研究纪要正文。
    public let markdownReport: String

    /// 【业务意图】：初始化学习档案导出负载。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        generatedAt: Date,
        appVersion: String,
        totalLessons: Int,
        masteredLessonsCount: Int,
        averageClarityScore: Double,
        dueRecallCardsCount: Int,
        calibrationBrierScore: Double,
        calibrationBuckets: [CalibrationBucketStats],
        lessonSummaries: [DossierLessonSummary],
        markdownReport: String
    ) {
        self.generatedAt = generatedAt
        self.appVersion = appVersion
        self.totalLessons = totalLessons
        self.masteredLessonsCount = masteredLessonsCount
        self.averageClarityScore = averageClarityScore
        self.dueRecallCardsCount = dueRecallCardsCount
        self.calibrationBrierScore = calibrationBrierScore
        self.calibrationBuckets = calibrationBuckets
        self.lessonSummaries = lessonSummaries
        self.markdownReport = markdownReport
    }
}
