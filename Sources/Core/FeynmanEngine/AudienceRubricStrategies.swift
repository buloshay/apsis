import Foundation

/// 【职责说明】：描述受众策略对应的客观可读性指标加分规则，支持易读度阶梯阈值与工程年级深度阈值两种模式。
/// 【设计模式】：可序列化策略规则描述符（Policy Rule Descriptor）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum AudienceReadabilityBonusRule: Sendable, Codable, Equatable {
    /// 基于 Flesch 阅读易度（Reading Ease）的双阶梯奖励规则。
    case fleschEaseTiered(
        minimumWordCount: Int,
        highEaseThreshold: Double,
        highEaseBonus: Double,
        standardEaseThreshold: Double,
        standardEaseBonus: Double,
        baselineBonus: Double
    )
    /// 基于 Flesch-Kincaid 年级深度与最大平均句长的工程简洁度奖励规则。
    case technicalGradeBounded(
        minimumWordCount: Int,
        minimumGradeLevel: Double,
        maximumAverageSentenceWords: Double,
        targetBonus: Double,
        baselineBonus: Double
    )

    /// 【业务意图】：依据目标受众可读性规则计算指定文稿的清晰度奖励分值。
    /// 【边界条件】：词数低于 `minimumWordCount` 时统一返回 `0.0`。
    /// 【副作用说明】：纯函数，无副作用。
    public func bonus(for metrics: ReadabilityMetrics) -> Double {
        switch self {
        case .fleschEaseTiered(
            let minimumWordCount,
            let highEaseThreshold,
            let highEaseBonus,
            let standardEaseThreshold,
            let standardEaseBonus,
            let baselineBonus
        ):
            guard metrics.wordCount >= minimumWordCount else { return 0.0 }
            if metrics.fleschReadingEase >= highEaseThreshold { return highEaseBonus }
            if metrics.fleschReadingEase >= standardEaseThreshold { return standardEaseBonus }
            return baselineBonus
        case .technicalGradeBounded(
            let minimumWordCount,
            let minimumGradeLevel,
            let maximumAverageSentenceWords,
            let targetBonus,
            let baselineBonus
        ):
            guard metrics.wordCount >= minimumWordCount else { return 0.0 }
            return (metrics.fleschKincaidGradeLevel >= minimumGradeLevel
                && metrics.averageWordsPerSentence <= maximumAverageSentenceWords)
                ? targetBonus
                : baselineBonus
        }
    }
}

/// 【职责说明】：参数化定义受众对文章篇幅、平均句长、行话惩罚与通关门禁的理想区间及边界曲线，消除多个具体策略间的重复评分逻辑。
/// 【设计模式】：参数化曲线配置（Parameterized Curve Descriptor）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与代码零重复原则。
public struct AudienceToneCurveProfile: Sendable, Codable, Equatable {
    /// 目标受众画像。
    public let audience: AudienceProfile
    /// 最少推荐词数下限（低于此值线性折减篇幅得分）。
    public let minimumIdealWords: Int
    /// 最大推荐词数上限（高于此值温和折减冗余得分）。
    public let maximumIdealWords: Int
    /// 可容忍的极端长篇截断上限。
    public let excessiveWordCeiling: Int
    /// 理想平均句长下限。
    public let minimumIdealSentenceWords: Double
    /// 理想平均句长上限。
    public let maximumIdealSentenceWords: Double
    /// 严重超长难句界限。
    public let runOnSentenceThreshold: Double
    /// 面向该受众的英文篇幅不足提示。
    public let tooShortGuidance: String
    /// 面向该受众的英文篇幅冗长提示。
    public let tooLongGuidance: String
    /// 面向该受众的英文长句拆分提示。
    public let runOnSentenceGuidance: String
    /// 面向该受众的超标术语降维提示模板（包含 `%d` 占位符）。
    public let excessiveJargonGuidanceFormat: String
    /// 是否强制要求对所有未界定专业术语进行通俗英文拆解并从首词起计罚。
    public let requiresPlainEnglishJargonDefense: Bool
    /// 无视出现次序即触发通俗拆解警示的最低术语复杂度等级（`nil` 表示仅受容忍上限约束）。
    public let minimumPlainDefenseTier: JargonComplexityTier?
    /// 单个超标或未界定术语的基础扣分基准值。
    public let jargonUnitPenaltyPoints: Double
    /// 是否启用严格的未解释术语通关上限门禁。
    public let strictJargonGateEnabled: Bool
    /// 启用严格术语门禁时允许通过诊断的最大未解释术语数（`nil` 表示不限上限）。
    public let maxUndefendedJargonToPass: Int?
    /// 叠加在课程基准通关分数线之上的受众分数修正偏移量。
    public let passingScoreAdjustment: Double
    /// 核心物理机制缺失比例的惩罚权重系数。
    public let missingMechanismPenaltyWeight: Double
    /// 触发未解释术语阻断时的定制英文诊断结论摘要（可选）。
    public let undefendedJargonVerdictSummary: String?
    /// 受众专用的客观可读性加分规则。
    public let readabilityBonusRule: AudienceReadabilityBonusRule

    /// 【业务意图】：直接代表指定 `FeynmanAudienceRubricStrategy` 执行风格评估，消除各策略实现中的转发样板。
    /// 【边界条件】：参数由策略属性自动注入。
    /// 【副作用说明】：纯函数。
    public func evaluate(
        wordCount: Int,
        averageSentenceWords: Double,
        undefendedJargonCount: Int,
        for strategy: any FeynmanAudienceRubricStrategy,
        baseCausalMinimum: Int = 1
    ) -> AudienceToneEvaluation {
        evaluate(
            wordCount: wordCount,
            averageSentenceWords: averageSentenceWords,
            undefendedJargonCeiling: strategy.undefendedJargonCeiling,
            jargonPenaltyMultiplier: strategy.jargonPenaltyMultiplier,
            requiredCausalBridges: strategy.requiredCausalBridgeCount(baseMinimum: baseCausalMinimum),
            undefendedJargonCount: undefendedJargonCount
        )
    }

    /// 【业务意图】：根据受众理想篇幅与句长参数计算受众语气适配评估结果。
    /// 【边界条件】：零词输入返回零篇幅分与零句式分；支持极短与超长文稿平滑降分。
    /// 【副作用说明】：纯函数，无副作用。
    public func evaluate(
        wordCount: Int,
        averageSentenceWords: Double,
        undefendedJargonCeiling: Int,
        jargonPenaltyMultiplier: Double,
        requiredCausalBridges: Int,
        undefendedJargonCount: Int
    ) -> AudienceToneEvaluation {
        guard wordCount > 0 else {
            return AudienceToneEvaluation(
                audience: audience,
                wordCountAdequacy: 0.0,
                sentenceClarityFactor: 0.0,
                jargonPenaltyMultiplier: jargonPenaltyMultiplier,
                requiredCausalBridgeCount: requiredCausalBridges,
                guidanceNotes: [tooShortGuidance]
            )
        }

        var notes: [String] = []
        let wordAdequacy: Double
        if wordCount < minimumIdealWords {
            let ratio = Double(wordCount) / Double(max(1, minimumIdealWords))
            wordAdequacy = min(1.0, max(0.0, pow(ratio, 0.85)))
            notes.append(tooShortGuidance)
        } else if wordCount <= maximumIdealWords {
            wordAdequacy = 1.0
        } else if wordCount <= excessiveWordCeiling {
            let excessSpan = Double(excessiveWordCeiling - maximumIdealWords)
            let progress = Double(wordCount - maximumIdealWords) / max(1.0, excessSpan)
            wordAdequacy = max(0.55, 1.0 - 0.35 * progress)
            if progress > 0.45 {
                notes.append(tooLongGuidance)
            }
        } else {
            wordAdequacy = 0.50
            notes.append(tooLongGuidance)
        }

        let sentenceFactor: Double
        if averageSentenceWords < minimumIdealSentenceWords {
            let ratio = averageSentenceWords / max(1.0, minimumIdealSentenceWords)
            sentenceFactor = max(0.55, 0.55 + 0.45 * ratio)
        } else if averageSentenceWords <= maximumIdealSentenceWords {
            sentenceFactor = 1.0
        } else if averageSentenceWords <= runOnSentenceThreshold {
            let span = max(1.0, runOnSentenceThreshold - maximumIdealSentenceWords)
            let progress = (averageSentenceWords - maximumIdealSentenceWords) / span
            sentenceFactor = max(0.65, 1.0 - 0.30 * progress)
        } else {
            let overflow = (averageSentenceWords - runOnSentenceThreshold) / 15.0
            sentenceFactor = max(0.40, 0.65 - 0.25 * min(1.0, overflow))
            notes.append(runOnSentenceGuidance)
        }

        if undefendedJargonCount > undefendedJargonCeiling {
            let excess = undefendedJargonCount - undefendedJargonCeiling
            notes.append(String(format: excessiveJargonGuidanceFormat, excess))
        }

        return AudienceToneEvaluation(
            audience: audience,
            wordCountAdequacy: wordAdequacy,
            sentenceClarityFactor: sentenceFactor,
            jargonPenaltyMultiplier: jargonPenaltyMultiplier,
            requiredCausalBridgeCount: requiredCausalBridges,
            guidanceNotes: notes
        )
    }

    /// 【业务意图】：直接按当前受众的可读性规则计算词法统计奖励分。
    /// 【边界条件】：词数不足时安全返回 `0.0`。
    /// 【副作用说明】：纯函数。
    public func readabilityBonus(for metrics: ReadabilityMetrics) -> Double {
        readabilityBonusRule.bonus(for: metrics)
    }

    /// 【业务意图】：构造受众评分曲线配置与诊断策略参数描述。
    /// 【边界条件】：自动保护区间高低上下限顺序及非负数值参数合法。
    /// 【副作用说明】：无。
    public init(
        audience: AudienceProfile,
        minimumIdealWords: Int,
        maximumIdealWords: Int,
        excessiveWordCeiling: Int,
        minimumIdealSentenceWords: Double,
        maximumIdealSentenceWords: Double,
        runOnSentenceThreshold: Double,
        tooShortGuidance: String,
        tooLongGuidance: String,
        runOnSentenceGuidance: String,
        excessiveJargonGuidanceFormat: String,
        requiresPlainEnglishJargonDefense: Bool = false,
        minimumPlainDefenseTier: JargonComplexityTier? = nil,
        jargonUnitPenaltyPoints: Double = 8.0,
        strictJargonGateEnabled: Bool = false,
        maxUndefendedJargonToPass: Int? = nil,
        passingScoreAdjustment: Double = 0.0,
        missingMechanismPenaltyWeight: Double = 1.0,
        undefendedJargonVerdictSummary: String? = nil,
        readabilityBonusRule: AudienceReadabilityBonusRule = .fleschEaseTiered(
            minimumWordCount: 15,
            highEaseThreshold: 58.0,
            highEaseBonus: 5.0,
            standardEaseThreshold: 45.0,
            standardEaseBonus: 2.0,
            baselineBonus: 0.0
        )
    ) {
        self.audience = audience
        self.minimumIdealWords = max(10, minimumIdealWords)
        self.maximumIdealWords = max(self.minimumIdealWords + 20, maximumIdealWords)
        self.excessiveWordCeiling = max(self.maximumIdealWords + 20, excessiveWordCeiling)
        self.minimumIdealSentenceWords = max(3.0, minimumIdealSentenceWords)
        self.maximumIdealSentenceWords = max(self.minimumIdealSentenceWords + 4.0, maximumIdealSentenceWords)
        self.runOnSentenceThreshold = max(self.maximumIdealSentenceWords + 4.0, runOnSentenceThreshold)
        self.tooShortGuidance = tooShortGuidance
        self.tooLongGuidance = tooLongGuidance
        self.runOnSentenceGuidance = runOnSentenceGuidance
        self.excessiveJargonGuidanceFormat = excessiveJargonGuidanceFormat
        self.requiresPlainEnglishJargonDefense = requiresPlainEnglishJargonDefense
        self.minimumPlainDefenseTier = minimumPlainDefenseTier
        self.jargonUnitPenaltyPoints = max(0.0, jargonUnitPenaltyPoints)
        self.strictJargonGateEnabled = strictJargonGateEnabled
        self.maxUndefendedJargonToPass = maxUndefendedJargonToPass.map { max(0, $0) }
        self.passingScoreAdjustment = passingScoreAdjustment
        self.missingMechanismPenaltyWeight = max(0.0, missingMechanismPenaltyWeight)
        self.undefendedJargonVerdictSummary = undefendedJargonVerdictSummary
        self.readabilityBonusRule = readabilityBonusRule
    }
}

/// 【职责说明】：扩展受众评分策略契约，多态声明行话防线、惩罚权重、通关门禁、机制缺口权重与可读性加分能力。
/// 【设计模式】：策略能力接口（Capability Strategy Protocol）。
/// 【设计原则】：遵循开闭原则(OCP)、接口隔离原则(ISP)与依赖倒置原则(DIP)，消除诊断引擎对具体受众枚举的条件分支。
public protocol AudienceDiagnosticPolicyStrategy: FeynmanAudienceRubricStrategy {
    /// 是否对所有受管术语均要求附带通俗英文解释并从首词起计罚。
    var requiresPlainEnglishJargonDefense: Bool { get }
    /// 无需超过上限即可触发通俗解释提示的最低术语复杂度等级。
    var minimumPlainDefenseTier: JargonComplexityTier? { get }
    /// 单个未界定或超限术语的基础惩罚分值。
    var jargonUnitPenaltyPoints: Double { get }
    /// 是否启用严格的未解释术语通关门禁。
    var strictJargonGateEnabled: Bool { get }
    /// 严格门禁下允许通过的最多未解释术语数（`nil` 表示不限上限）。
    var maxUndefendedJargonToPass: Int? { get }
    /// 叠加在课程基准通关分数线之上的修正值。
    var passingScoreAdjustment: Double { get }
    /// 缺失物理机制概念比例的加权系数。
    var missingMechanismPenaltyWeight: Double { get }
    /// 触发未解释术语阻断时的定制英文诊断总结文案。
    var undefendedJargonVerdictSummary: String? { get }
    /// 面向 UI 展示的目标可读性舒适区间短签（例如 `"58–85 Ease (Everyday Plain)"`）。
    var readabilitySweetSpotLabel: String { get }

    /// 【业务意图】：判断指定专业术语在当前受众策略下是否必须提供通俗释义辩护。
    /// 【边界条件】：`occurrenceRankAboveCeiling` 指示该词是否已超过受众容忍上限。
    /// 【副作用说明】：纯函数。
    func requiresPlainDefense(
        for entry: JargonTermEntry,
        occurrenceRankAboveCeiling: Bool
    ) -> Bool

    /// 【业务意图】：计算当前受众策略下由未界定行话产生的基础惩罚总分。
    /// 【边界条件】：非严格全罚模式下仅对超出 `undefendedJargonCeiling` 的数量计罚。
    /// 【副作用说明】：纯函数。
    func jargonBasePenalty(undefendedCount: Int) -> Double

    /// 【业务意图】：检验未解释行话数量是否满足当前受众策略的通关门禁。
    /// 【边界条件】：未开启严格门禁或未设上限时始终返回 `true`。
    /// 【副作用说明】：纯函数。
    func satisfiesJargonPassingGate(undefendedCount: Int) -> Bool

    /// 【业务意图】：根据可读性指标为当前受众计算句式易读度奖励分。
    /// 【边界条件】：词数不足时由底层规则保护返回 `0.0`。
    /// 【副作用说明】：纯函数。
    func readabilityBonus(for metrics: ReadabilityMetrics) -> Double

    /// 【业务意图】：在存在未解释术语且受众策略强制要求通俗释义时返回专用英文总结，否则返回 `nil`。
    /// 【边界条件】：仅当 `undefendedCount > 0` 且 `requiresPlainEnglishJargonDefense` 为真时触发。
    /// 【副作用说明】：纯函数。
    func undefendedJargonFailureVerdict(undefendedCount: Int) -> String?
}

/// 【职责说明】：为 `AudienceDiagnosticPolicyStrategy` 提供通用受众术语防线、惩罚与门禁判定默认实现。
/// 【设计模式】：协议扩展默认实现（Protocol Extension）。
/// 【设计原则】：遵循开闭原则(OCP)与代码零重复原则，集中托管策略共性判定。
public extension AudienceDiagnosticPolicyStrategy {
    /// 【业务意图】：依据策略通俗防线标识、最低复杂度门槛与上限溢出状态多态判定术语是否必须解释。
    /// 【边界条件】：未设门槛且未超上限时返回 `false`。
    /// 【副作用说明】：纯函数。
    func requiresPlainDefense(
        for entry: JargonTermEntry,
        occurrenceRankAboveCeiling: Bool
    ) -> Bool {
        if requiresPlainEnglishJargonDefense {
            return true
        }
        if let minimumTier = minimumPlainDefenseTier, entry.complexityTier >= minimumTier {
            return true
        }
        return occurrenceRankAboveCeiling
    }

    /// 【业务意图】：多态计算未界定专业术语的基础惩罚分数。
    /// 【边界条件】：计罚词数非负保护。
    /// 【副作用说明】：纯函数。
    func jargonBasePenalty(undefendedCount: Int) -> Double {
        let penalizedCount = requiresPlainEnglishJargonDefense
            ? max(0, undefendedCount)
            : max(0, undefendedCount - undefendedJargonCeiling)
        return Double(penalizedCount) * jargonUnitPenaltyPoints * jargonPenaltyMultiplier
    }

    /// 【业务意图】：多态校验未解释术语数目是否满足受众通关门禁。
    /// 【边界条件】：仅当 `strictJargonGateEnabled` 为真且存在上限时进行拦截。
    /// 【副作用说明】：纯函数。
    func satisfiesJargonPassingGate(undefendedCount: Int) -> Bool {
        guard strictJargonGateEnabled, let maxAllowed = maxUndefendedJargonToPass else {
            return true
        }
        return undefendedCount <= maxAllowed
    }

    /// 【业务意图】：多态生成严格通俗受众因未界定行话未过关时的英文诊断摘要。
    /// 【边界条件】：非强迫通俗防线受众或无未界定行话时返回 `nil`。
    /// 【副作用说明】：纯函数。
    func undefendedJargonFailureVerdict(undefendedCount: Int) -> String? {
        guard undefendedCount > 0, requiresPlainEnglishJargonDefense else {
            return nil
        }
        return undefendedJargonVerdictSummary
            ?? "Too much unexplained jargon for a \(audience.displayName)—unpack technical terms using everyday analogies."
    }
}

/// 【职责说明】：为基于曲线配置驱动的受众评分策略提供共享实现协议，避免多个具体策略重复转发曲线与诊断策略属性。
/// 【设计模式】：模板方法 / 协议扩展默认实现（Protocol Extension）。
/// 【设计原则】：遵循单一职责原则(SRP)与代码零重复原则。
public protocol CurveBackedAudienceRubricStrategy: AudienceDiagnosticPolicyStrategy {
    /// 受众专用的篇幅、句长与诊断门禁曲线配置。
    var curveProfile: AudienceToneCurveProfile { get }
    /// 受众要求的最少因果逻辑连词基准数。
    var minimumCausalBridgeBaseline: Int { get }
}

/// 【职责说明】：为曲线配置驱动的受众评分策略统一转发曲线字段与可读性计算逻辑。
/// 【设计模式】：模板方法 / 协议扩展默认实现（Protocol Extension）。
/// 【设计原则】：遵循单一职责原则(SRP)与代码零重复原则。
public extension CurveBackedAudienceRubricStrategy {
    /// 目标可读性区间默认展示标签。
    var readabilitySweetSpotLabel: String {
        "\(curveProfile.minimumIdealWords)–\(curveProfile.maximumIdealWords) words target"
    }
    /// 来自曲线配置的强制通俗解释防线开关。
    var requiresPlainEnglishJargonDefense: Bool { curveProfile.requiresPlainEnglishJargonDefense }
    /// 来自曲线配置的术语防线最低复杂度层级。
    var minimumPlainDefenseTier: JargonComplexityTier? { curveProfile.minimumPlainDefenseTier }
    /// 来自曲线配置的单个术语基础惩罚分。
    var jargonUnitPenaltyPoints: Double { curveProfile.jargonUnitPenaltyPoints }
    /// 来自曲线配置的严格行话通关门禁开关。
    var strictJargonGateEnabled: Bool { curveProfile.strictJargonGateEnabled }
    /// 来自曲线配置的门禁允许最大未解释术语数。
    var maxUndefendedJargonToPass: Int? { curveProfile.maxUndefendedJargonToPass }
    /// 来自曲线配置的通关分数线偏移量。
    var passingScoreAdjustment: Double { curveProfile.passingScoreAdjustment }
    /// 来自曲线配置的缺失物理机制惩罚权重。
    var missingMechanismPenaltyWeight: Double { curveProfile.missingMechanismPenaltyWeight }
    /// 来自曲线配置的未解释术语诊断文案。
    var undefendedJargonVerdictSummary: String? { curveProfile.undefendedJargonVerdictSummary }

    /// 【业务意图】：计算满足当前受众严谨度要求的最小因果连词数量。
    /// 【边界条件】：至少返回 `minimumCausalBridgeBaseline`。
    /// 【副作用说明】：纯函数。
    func requiredCausalBridgeCount(baseMinimum: Int) -> Int {
        max(minimumCausalBridgeBaseline, baseMinimum)
    }

    /// 【业务意图】：委托受众专属曲线配置完成词数、句长与术语密度的综合语气评价。
    /// 【边界条件】：透传曲线内建的零词与超长文本保护。
    /// 【副作用说明】：纯函数。
    func evaluateTone(
        wordCount: Int,
        averageSentenceWords: Double,
        undefendedJargonCount: Int
    ) -> AudienceToneEvaluation {
        curveProfile.evaluate(
            wordCount: wordCount,
            averageSentenceWords: averageSentenceWords,
            undefendedJargonCount: undefendedJargonCount,
            for: self,
            baseCausalMinimum: minimumCausalBridgeBaseline
        )
    }

    /// 【业务意图】：委托受众专属曲线配置计算客观可读性指标奖励分。
    /// 【边界条件】：词数低于阈值时返回 `0.0`。
    /// 【副作用说明】：纯函数。
    func readabilityBonus(for metrics: ReadabilityMetrics) -> Double {
        curveProfile.readabilityBonus(for: metrics)
    }
}

/// 【职责说明】：实现面向“好奇中学生”（`Curious Teen`）的费曼受众评分策略：零未界定行话容忍度，偏爱清晰短句与直观生活类比。
/// 【设计模式】：策略模式具体实现（Concrete Strategy: Curious Teen）。
/// 【设计原则】：遵循开闭原则(OCP)、里氏替换原则(LSP)与单一职责原则(SRP)。
public struct CuriousTeenRubricStrategy: CurveBackedAudienceRubricStrategy {
    /// 对应 `.curiousTeen` 受众画像。
    public var audience: AudienceProfile { .curiousTeen }
    /// 中学生受众对未解释行话的容忍上限为 `0`（出现即建议展开通俗解释）。
    public var undefendedJargonCeiling: Int { 0 }
    /// 对未界定行话施加高倍率（`1.65x`）清晰度扣分惩罚。
    public var jargonPenaltyMultiplier: Double { 1.65 }
    /// 至少要求 `1` 条显式因果连词。
    public var minimumCausalBridgeBaseline: Int { 1 }
    /// 中学生受众目标可读性区间标签。
    public var readabilitySweetSpotLabel: String { "58–85 Ease (Everyday Plain)" }
    /// 中学生直观认知曲线配置。
    public let curveProfile: AudienceToneCurveProfile

    /// 【业务意图】：构建面向好奇中学生的清晰度评分策略实例。
    /// 【边界条件】：支持通过可选自定义曲线覆盖默认参数。
    /// 【副作用说明】：纯值初始化。
    public init(
        curveProfile: AudienceToneCurveProfile = AudienceToneCurveProfile(
            audience: .curiousTeen,
            minimumIdealWords: 32,
            maximumIdealWords: 120,
            excessiveWordCeiling: 175,
            minimumIdealSentenceWords: 7.0,
            maximumIdealSentenceWords: 17.5,
            runOnSentenceThreshold: 23.0,
            tooShortGuidance: "Add one more sentence walking your listener step-by-step from cause to effect.",
            tooLongGuidance: "Trim excess detail so a teen listener can hold the whole mental picture in one minute.",
            runOnSentenceGuidance: "Break dense multi-clause sentences into shorter, punchy causal steps.",
            excessiveJargonGuidanceFormat: "Unpack %d technical term(s) with everyday words or a quick 'which means...' phrase.",
            requiresPlainEnglishJargonDefense: true,
            minimumPlainDefenseTier: .introductory,
            jargonUnitPenaltyPoints: 7.5,
            strictJargonGateEnabled: true,
            maxUndefendedJargonToPass: 1,
            passingScoreAdjustment: 0.0,
            missingMechanismPenaltyWeight: 1.0,
            undefendedJargonVerdictSummary: "Too much unexplained jargon for a Curious Teen—unpack technical terms using everyday analogies.",
            readabilityBonusRule: .fleschEaseTiered(
                minimumWordCount: 15,
                highEaseThreshold: 58.0,
                highEaseBonus: 6.0,
                standardEaseThreshold: 45.0,
                standardEaseBonus: 3.0,
                baselineBonus: 0.0
            )
        )
    ) {
        self.curveProfile = curveProfile
    }
}

/// 【职责说明】：实现面向“后院观星爱好者”（`Backyard Stargazer`）的费曼受众评分策略：允许基础天球观测词，侧重观测现象与物理几何联动。
/// 【设计模式】：策略模式具体实现（Concrete Strategy: Backyard Stargazer）。
/// 【设计原则】：遵循开闭原则(OCP)、里氏替换原则(LSP)与单一职责原则(SRP)。
public struct BackyardStargazerRubricStrategy: CurveBackedAudienceRubricStrategy {
    /// 对应 `.backyardStargazer` 受众画像。
    public var audience: AudienceProfile { .backyardStargazer }
    /// 允许最多 `2` 个基础观星或光学术语直接出现而不加扣分。
    public var undefendedJargonCeiling: Int { 2 }
    /// 标准术语惩罚乘数（`1.0x`）。
    public var jargonPenaltyMultiplier: Double { 1.0 }
    /// 至少要求 `1` 条显式因果连词。
    public var minimumCausalBridgeBaseline: Int { 1 }
    /// 观星爱好者目标可读性区间标签。
    public var readabilitySweetSpotLabel: String { "45–75 Ease (Accessible Sky)" }
    /// 业余观星者可读性曲线配置。
    public let curveProfile: AudienceToneCurveProfile

    /// 【业务意图】：构建面向业余天文爱好者的清晰度评分策略实例。
    /// 【边界条件】：支持注入测试或调优曲线。
    /// 【副作用说明】：纯值初始化。
    public init(
        curveProfile: AudienceToneCurveProfile = AudienceToneCurveProfile(
            audience: .backyardStargazer,
            minimumIdealWords: 34,
            maximumIdealWords: 145,
            excessiveWordCeiling: 205,
            minimumIdealSentenceWords: 9.0,
            maximumIdealSentenceWords: 21.5,
            runOnSentenceThreshold: 27.0,
            tooShortGuidance: "Connect what changes in the sky or eyepiece directly back to the underlying geometry.",
            tooLongGuidance: "Keep the explanation focused on what the observer actually sees and why it shifts.",
            runOnSentenceGuidance: "Split overly long explanations into distinct steps: setup geometry, optical/orbital action, and visible result.",
            excessiveJargonGuidanceFormat: "Translate %d advanced formula term(s) into practical sky or telescope intuition.",
            requiresPlainEnglishJargonDefense: false,
            minimumPlainDefenseTier: .intermediate,
            jargonUnitPenaltyPoints: 8.0,
            strictJargonGateEnabled: false,
            maxUndefendedJargonToPass: nil,
            passingScoreAdjustment: 0.0,
            missingMechanismPenaltyWeight: 1.0,
            undefendedJargonVerdictSummary: nil,
            readabilityBonusRule: .fleschEaseTiered(
                minimumWordCount: 15,
                highEaseThreshold: 45.0,
                highEaseBonus: 5.0,
                standardEaseThreshold: 45.0,
                standardEaseBonus: 5.0,
                baselineBonus: 2.0
            )
        )
    ) {
        self.curveProfile = curveProfile
    }
}

/// 【职责说明】：实现面向“航天任务控制同行”（`Mission Control Peer`）的费曼受众评分策略：容忍严谨专业术语，但强力要求多步因果链路与定量约束。
/// 【设计模式】：策略模式具体实现（Concrete Strategy: Mission Control Peer）。
/// 【设计原则】：遵循开闭原则(OCP)、里氏替换原则(LSP)与单一职责原则(SRP)。
public struct MissionControlPeerRubricStrategy: CurveBackedAudienceRubricStrategy {
    /// 对应 `.missionControlPeer` 受众画像。
    public var audience: AudienceProfile { .missionControlPeer }
    /// 工程同行间允许最多 `5` 个精准领域术语直接出场而不必从零普及定义。
    public var undefendedJargonCeiling: Int { 5 }
    /// 降低纯术语密度罚分权重（`0.55x`），将审查重点放在因果连贯性与无敷衍推导。
    public var jargonPenaltyMultiplier: Double { 0.55 }
    /// 同行评审要求至少 `2` 条显式因果推导链条。
    public var minimumCausalBridgeBaseline: Int { 2 }
    /// 航天同行目标可读性区间标签。
    public var readabilitySweetSpotLabel: String { "Grade 7+ Concise Brief" }
    /// 工程简报定量节奏曲线配置。
    public let curveProfile: AudienceToneCurveProfile

    /// 【业务意图】：构建面向工程同行的严格因果推导评分策略实例。
    /// 【边界条件】：支持传入自定义工程评审曲线。
    /// 【副作用说明】：纯值初始化。
    public init(
        curveProfile: AudienceToneCurveProfile = AudienceToneCurveProfile(
            audience: .missionControlPeer,
            minimumIdealWords: 30,
            maximumIdealWords: 170,
            excessiveWordCeiling: 240,
            minimumIdealSentenceWords: 10.0,
            maximumIdealSentenceWords: 25.0,
            runOnSentenceThreshold: 32.0,
            tooShortGuidance: "Expand your brief with the governing conservation law or optical trade-off and boundary conditions.",
            tooLongGuidance: "Tighten redundant phrasing to keep the engineering telemetry summary crisp.",
            runOnSentenceGuidance: "Separate stacked clauses so each causal dependency can be verified independently.",
            excessiveJargonGuidanceFormat: "Anchor %d dense technical term(s) to explicit physical scaling trade-offs rather than name-dropping.",
            requiresPlainEnglishJargonDefense: false,
            minimumPlainDefenseTier: nil,
            jargonUnitPenaltyPoints: 8.0,
            strictJargonGateEnabled: false,
            maxUndefendedJargonToPass: nil,
            passingScoreAdjustment: 0.0,
            missingMechanismPenaltyWeight: 1.0,
            undefendedJargonVerdictSummary: nil,
            readabilityBonusRule: .technicalGradeBounded(
                minimumWordCount: 15,
                minimumGradeLevel: 7.0,
                maximumAverageSentenceWords: 28.0,
                targetBonus: 5.0,
                baselineBonus: 2.0
            )
        )
    ) {
        self.curveProfile = curveProfile
    }
}

/// 【职责说明】：为仅实现基础 `FeynmanAudienceRubricStrategy` 的外部自定义策略提供向后兼容的诊断能力适配包装。
/// 【设计模式】：适配器模式（Adapter Pattern）。
/// 【设计原则】：遵循开闭原则(OCP)与里氏替换原则(LSP)。
private struct LegacyAudienceDiagnosticPolicyAdapter: AudienceDiagnosticPolicyStrategy {
    private let baseStrategy: any FeynmanAudienceRubricStrategy

    init(baseStrategy: any FeynmanAudienceRubricStrategy) {
        self.baseStrategy = baseStrategy
    }

    var audience: AudienceProfile { baseStrategy.audience }
    var undefendedJargonCeiling: Int { baseStrategy.undefendedJargonCeiling }
    var jargonPenaltyMultiplier: Double { baseStrategy.jargonPenaltyMultiplier }
    var requiresPlainEnglishJargonDefense: Bool { baseStrategy.undefendedJargonCeiling == 0 }
    var minimumPlainDefenseTier: JargonComplexityTier? {
        if baseStrategy.undefendedJargonCeiling == 0 { return .introductory }
        if baseStrategy.undefendedJargonCeiling <= 2 { return .intermediate }
        return nil
    }
    var jargonUnitPenaltyPoints: Double { baseStrategy.undefendedJargonCeiling == 0 ? 7.5 : 8.0 }
    var strictJargonGateEnabled: Bool { baseStrategy.undefendedJargonCeiling == 0 }
    var maxUndefendedJargonToPass: Int? { baseStrategy.undefendedJargonCeiling == 0 ? 1 : nil }
    var passingScoreAdjustment: Double { 0.0 }
    var missingMechanismPenaltyWeight: Double { 1.0 }
    var undefendedJargonVerdictSummary: String? { nil }
    var readabilitySweetSpotLabel: String {
        "\(baseStrategy.undefendedJargonCeiling) jargon max · \(String(format: "%.2g×", baseStrategy.jargonPenaltyMultiplier))"
    }

    func requiredCausalBridgeCount(baseMinimum: Int) -> Int {
        baseStrategy.requiredCausalBridgeCount(baseMinimum: baseMinimum)
    }

    func evaluateTone(
        wordCount: Int,
        averageSentenceWords: Double,
        undefendedJargonCount: Int
    ) -> AudienceToneEvaluation {
        baseStrategy.evaluateTone(
            wordCount: wordCount,
            averageSentenceWords: averageSentenceWords,
            undefendedJargonCount: undefendedJargonCount
        )
    }

    func readabilityBonus(for metrics: ReadabilityMetrics) -> Double {
        let fallbackRule = AudienceReadabilityBonusRule.fleschEaseTiered(
            minimumWordCount: 15,
            highEaseThreshold: 58.0,
            highEaseBonus: 5.0,
            standardEaseThreshold: 45.0,
            standardEaseBonus: 2.0,
            baselineBonus: 0.0
        )
        return fallbackRule.bonus(for: metrics)
    }
}

/// 【职责说明】：统一注册、路由及扩展各受众清晰度评分策略，并多态委托诊断策略判定术语防线与评分门槛。
/// 【设计模式】：策略注册表（Strategy Registry）+ 享元工厂。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)，新增听众受众画像只需注册新策略而无需修改诊断主循环。
public struct AudienceRubricRegistry: Sendable {
    /// 内置默认三级受众诊断策略集合（好奇中学生、业余天文爱好者、航天任务控制同行）。
    public static let defaultPolicies: [any AudienceDiagnosticPolicyStrategy] = [
        CuriousTeenRubricStrategy(),
        BackyardStargazerRubricStrategy(),
        MissionControlPeerRubricStrategy()
    ]

    private static let defaultPoliciesByAudience: [AudienceProfile: any AudienceDiagnosticPolicyStrategy] = Dictionary(
        uniqueKeysWithValues: defaultPolicies.map { ($0.audience, $0) }
    )

    private var strategiesByAudience: [AudienceProfile: any FeynmanAudienceRubricStrategy]

    /// 全局共享的默认三级受众评分策略注册表。
    public static let shared = AudienceRubricRegistry()

    /// 【业务意图】：装载一组受众评分策略构建路由注册表。
    /// 【边界条件】：默认装载 `CuriousTeen`、`BackyardStargazer`、`MissionControlPeer` 全部三种核心策略；相同画像后者覆盖前者。
    /// 【副作用说明】：纯内存字典构建。
    public init(
        strategies: [any FeynmanAudienceRubricStrategy] = defaultPolicies
    ) {
        var map: [AudienceProfile: any FeynmanAudienceRubricStrategy] = [:]
        for strategy in strategies {
            map[strategy.audience] = strategy
        }
        self.strategiesByAudience = map
    }

    /// 【业务意图】：检索指定受众画像对应的评分策略。
    /// 【边界条件】：若注册表未显式包含某画像键，从默认策略字典查找并最终安全回退至 `CuriousTeenRubricStrategy`。
    /// 【副作用说明】：纯查询。
    public func strategy(for audience: AudienceProfile) -> any FeynmanAudienceRubricStrategy {
        if let found = strategiesByAudience[audience] {
            return found
        }
        return Self.defaultPoliciesByAudience[audience] ?? CuriousTeenRubricStrategy()
    }

    /// 【业务意图】：检索指定受众画像对应的完整诊断能力策略，若为纯基础策略则自动包装为能力适配器。
    /// 【边界条件】：保证始终返回非空且满足 `AudienceDiagnosticPolicyStrategy` 的策略对象，零枚举分支。
    /// 【副作用说明】：纯查询。
    public func diagnosticPolicy(for audience: AudienceProfile) -> any AudienceDiagnosticPolicyStrategy {
        let resolved = strategy(for: audience)
        if let policy = resolved as? any AudienceDiagnosticPolicyStrategy {
            return policy
        }
        return LegacyAudienceDiagnosticPolicyAdapter(baseStrategy: resolved)
    }

    /// 【业务意图】：注册或替换某听众画像的策略实现（支持测试替换与插件扩展）。
    /// 【边界条件】：按 `strategy.audience` 键覆盖。
    /// 【副作用说明】：修改注册表内部映射。
    public mutating func register(_ strategy: any FeynmanAudienceRubricStrategy) {
        strategiesByAudience[strategy.audience] = strategy
    }

    /// 【业务意图】：多态委托对应受众诊断策略判定某专业术语是否必须附带通俗释义辩护。
    /// 【边界条件】：零受众 `switch/if` 分支，完全由注册策略自身规则决定。
    /// 【副作用说明】：纯查询。
    public func requiresPlainDefense(
        for entry: JargonTermEntry,
        audience: AudienceProfile,
        occurrenceRankAboveCeiling: Bool
    ) -> Bool {
        diagnosticPolicy(for: audience).requiresPlainDefense(
            for: entry,
            occurrenceRankAboveCeiling: occurrenceRankAboveCeiling
        )
    }
}
