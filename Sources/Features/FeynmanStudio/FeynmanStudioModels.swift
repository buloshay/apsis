import Foundation
import SwiftUI

/// 【职责说明】：描述费曼五阶段进度条中单个阶段节点的实时状态，用于驱动锁定态、当前激活态、已完成态与回看检视态的视觉渲染。
/// 【设计模式】：状态枚举值对象（Stage Ribbon Status Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)与不可变值语义。
public enum FeynmanStageNodeStatus: String, Sendable, Equatable, CaseIterable {
    /// 尚未满足前置门禁条件，暂不可进入。
    case locked
    /// 当前状态机正在进行的活跃阶段。
    case active
    /// 已经通过门禁校验的历史完成阶段。
    case completed
    /// 用户主动切换回看的已完成阶段（用于复核已锁押注或历史解析）。
    case inspectingCompleted

    /// 面向英语无障碍读屏的阶段状态摘要。
    public var accessibilityDescription: String {
        switch self {
        case .locked:
            return "Locked"
        case .active:
            return "Active stage"
        case .completed:
            return "Completed"
        case .inspectingCompleted:
            return "Reviewing completed stage"
        }
    }
}

/// 【职责说明】：封装费曼五阶段进度条单个节点的完整表现模型（标题、图标、状态、阻塞提示及可点击性）。
/// 【设计模式】：表现层数据传输对象（Presentation DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，视图只读取纯展示模型。
public struct FeynmanStageStepperItem: Identifiable, Sendable, Equatable {
    /// 阶段唯一标识符，与 `stage.rawValue` 对应。
    public var id: FeynmanStageKind { stage }
    /// 对应费曼阶段枚举。
    public let stage: FeynmanStageKind
    /// 当前阶段节点状态。
    public let status: FeynmanStageNodeStatus
    /// 是否允许点击切换到该阶段（已完成可回看、或满足门禁可前推）。
    public let isInteractive: Bool
    /// 若被锁定或尚未达标，展示精简阻断提示。
    public let blockerHint: String?

    /// 【业务意图】：构建五阶段进度带单个节点的纯展示条目。
    /// 【边界条件】：`isInteractive` 仅在非锁定态或下一可直接解锁阶段时为 `true`。
    /// 【副作用说明】：纯值初始化。
    public init(
        stage: FeynmanStageKind,
        status: FeynmanStageNodeStatus,
        isInteractive: Bool,
        blockerHint: String? = nil
    ) {
        self.stage = stage
        self.status = status
        self.isInteractive = isInteractive
        self.blockerHint = blockerHint
    }
}

/// 【职责说明】：定义第 1 阶段直觉押注的可选信心档位（25% / 50% / 75% / 95%）及其元认知校准语义标签。
/// 【设计模式】：校准档位策略值对象（Calibration Tier DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public struct FeynmanConfidenceOption: Identifiable, Sendable, Equatable, Hashable {
    /// 唯一标识（等于百分比值）。
    public var id: Int { percent }
    /// 自信度百分比整数（25 / 50 / 75 / 95）。
    public let percent: Int
    /// 面向 UI 按钮的简明百分比标签（如 `"75%"`）。
    public let badgeLabel: String
    /// 英文主观把握度语义标签（如 `"Strong Hunch"`）。
    public let calibrationTierTitle: String
    /// 简短校准风险说明，提示元认知 Brier 惩罚代价。
    public let stakeCaption: String

    /// 系统预设四档标准直觉校准选项。
    public static let standardChoices: [FeynmanConfidenceOption] = [
        FeynmanConfidenceOption(
            percent: 25,
            badgeLabel: "25%",
            calibrationTierTitle: "Wild Guess",
            stakeCaption: "Low conviction—testing an unfamiliar hunch."
        ),
        FeynmanConfidenceOption(
            percent: 50,
            badgeLabel: "50%",
            calibrationTierTitle: "Coin Toss",
            stakeCaption: "Split intuition—ready to let physics decide."
        ),
        FeynmanConfidenceOption(
            percent: 75,
            badgeLabel: "75%",
            calibrationTierTitle: "Likely True",
            stakeCaption: "Solid physical instinct with moderate uncertainty."
        ),
        FeynmanConfidenceOption(
            percent: 95,
            badgeLabel: "95%",
            calibrationTierTitle: "High Certainty",
            stakeCaption: "High Brier stake—confident enough to bet reputation."
        )
    ]

    /// 【业务意图】：构建直觉押注自信度档位描述符。
    /// 【边界条件】：百分比限制在 `0...100`。
    /// 【副作用说明】：纯值构造。
    public init(
        percent: Int,
        badgeLabel: String,
        calibrationTierTitle: String,
        stakeCaption: String
    ) {
        self.percent = min(100, max(0, percent))
        self.badgeLabel = badgeLabel
        self.calibrationTierTitle = calibrationTierTitle
        self.stakeCaption = stakeCaption
    }
}

/// 【职责说明】：封装第 1 阶段直觉押注锁定后的对照揭晓模型，突出展示学习者猜想与真实物理规律之间的偏差或契合。
/// 【设计模式】：对照揭晓值对象（Contrast Reveal DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanPredictionRevealSummary: Sendable, Equatable {
    /// 学习者锁定的假说选项。
    public let selectedOption: IntuitionBetOption
    /// 本题真实的物理规律选项。
    public let correctOption: IntuitionBetOption
    /// 押注时声明的主观把握度百分比。
    public let confidencePercent: Int
    /// 是否命中物理真相。
    public let wasCorrect: Bool
    /// 标准物理解析正文。
    public let physicalTruthExplanation: String
    /// 根据对错与把握度生成的元认知校准点评。
    public let calibrationFeedback: String

    /// 【业务意图】：构建直觉押注锁定后对比揭晓卡片所需的全量文案与判断指标。
    /// 【边界条件】：自动处理高自信踩坑（>=75% 错误）与谨慎猜中（<=50% 正确）的细腻英文点评。
    /// 【副作用说明】：纯值构造。
    public init(
        selectedOption: IntuitionBetOption,
        correctOption: IntuitionBetOption,
        confidencePercent: Int,
        physicalTruthExplanation: String
    ) {
        self.selectedOption = selectedOption
        self.correctOption = correctOption
        self.confidencePercent = min(100, max(0, confidencePercent))
        self.wasCorrect = selectedOption.isCorrectHypothesis
        self.physicalTruthExplanation = physicalTruthExplanation

        if selectedOption.isCorrectHypothesis {
            if confidencePercent >= 75 {
                self.calibrationFeedback = "Well-calibrated intuition: high conviction (\(confidencePercent)%) matched the underlying law."
            } else {
                self.calibrationFeedback = "Correct physical pick at \(confidencePercent)% confidence—watch the simulation to turn a hunch into certainty."
            }
        } else {
            if confidencePercent >= 75 {
                self.calibrationFeedback = "Overconfidence trap spotted (\(confidencePercent)%): this is exactly why we lock bets before touching controls!"
            } else {
                self.calibrationFeedback = "Productive surprise at \(confidencePercent)% confidence—your next simulation will reveal why nature chooses the opposite path."
            }
        }
    }
}

/// 【职责说明】：标识第 4 阶段清晰度评估报告中单个分项指标卡片的度量维度、规范化进度及语义色调。
/// 【设计模式】：遥测子项度量模型（Subscore Metric DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与统一遥测接口复用原则。
public struct FeynmanSubscoreMetric: Identifiable, Sendable, Equatable {
    /// 指标唯一键。
    public let id: String
    /// 英文短标题（如 `"CAUSAL CHAIN"`）。
    public let title: String
    /// 格式化后的得分或扣分字符串（如 `"86%"` 或 `"-12 pts"`）。
    public let displayValue: String
    /// 归一化进度比例（`0.0 ~ 1.0`，用于迷你进度条绘制）。
    public let normalizedFraction: Double
    /// 辅助英文解释说明。
    public let detailCaption: String
    /// 视觉色调语义等级。
    public let tone: TelemetryTone
    /// SF Symbols 图标名。
    public let systemImage: String

    /// 【业务意图】：构建费曼清晰度多维分项子指标条目。
    /// 【边界条件】：归一化比例严格钳制至 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        displayValue: String,
        normalizedFraction: Double,
        detailCaption: String,
        tone: TelemetryTone,
        systemImage: String
    ) {
        self.id = id
        self.title = title
        self.displayValue = displayValue
        self.normalizedFraction = min(1.0, max(0.0, normalizedFraction))
        self.detailCaption = detailCaption
        self.tone = tone
        self.systemImage = systemImage
    }
}

/// 【职责说明】：描述课程必备物理概念组在学习者当前复述草稿中的覆盖检验状态。
/// 【设计模式】：概念清单条目模型（Checklist Item DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanConceptChecklistItem: Identifiable, Sendable, Equatable {
    /// 条目索引唯一标识符。
    public let id: Int
    /// 概念组展示名称。
    public let label: String
    /// 可接受的同义词根示例列表（最多展示 3 个提示词）。
    public let clueKeywords: [String]
    /// 是否已在最新评测中被覆盖命中。
    public let isCovered: Bool

    /// 【业务意图】：构建右栏概念覆盖检查表条目。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: Int,
        label: String,
        clueKeywords: [String],
        isCovered: Bool
    ) {
        self.id = id
        self.label = label
        self.clueKeywords = clueKeywords
        self.isCovered = isCovered
    }
}

/// 【职责说明】：描述课程推荐的生活/定量锚点词（例如 `7.66`、`420 km`）在草稿中的命中状态。
/// 【设计模式】：定量锚点条目模型（Anchor Quantity DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanAnchorCheckItem: Identifiable, Sendable, Equatable {
    /// 唯一标识符。
    public let id: String
    /// 量化锚点文本。
    public let anchorText: String
    /// 在当前草稿中是否已被引用。
    public let isPresentInDraft: Bool

    /// 【业务意图】：构建定量锚点核对条目。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(anchorText: String, isPresentInDraft: Bool) {
        self.id = anchorText
        self.anchorText = anchorText
        self.isPresentInDraft = isPresentInDraft
    }
}

/// 【职责说明】：将领域层 `ClaritySpanFlag` 精确映射为设计系统 `InlineHighlightedProseView` 消费的 `[ProseHighlightSpan]`，并汇总各类诊断标记频次。
/// 【设计模式】：适配器 / 纯转换映射器（Domain-to-Presentation Mapper）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，保持设计系统组件与领域诊断模型解耦。
public enum FeynmanProseHighlightMapper {
    /// 【业务意图】：将诊断报告中的词句偏移标签无损转换为 `InlineHighlightedProseView` 可交互高亮片段数组。
    /// 【边界条件】：越界或零长度偏移会被自动安全跳过；过长句子标签会被精简截断以保证芯片美观。
    /// 【副作用说明】：纯函数，无副作用。
    public static func mapSpans(
        from flags: [ClaritySpanFlag],
        sourceText: String
    ) -> [ProseHighlightSpan] {
        let totalCount = sourceText.count
        guard totalCount > 0 else { return [] }

        return flags.compactMap { flag in
            let safeStart = min(totalCount, max(0, flag.startCharacterOffset))
            let safeEnd = min(totalCount, max(safeStart, flag.endCharacterOffset))
            let length = safeEnd - safeStart
            guard length > 0 else { return nil }

            let category = mapCategory(flag.kind)
            let chipLabel = conciseChipLabel(for: flag)
            let combinedExplanation = "\(flag.explanation)\n\nCoach Tip: \(flag.remediationSuggestion)"

            return ProseHighlightSpan(
                id: flag.id.uuidString,
                startOffset: safeStart,
                length: length,
                category: category,
                label: chipLabel,
                explanation: combinedExplanation
            )
        }
    }

    /// 【业务意图】：将领域诊断标签枚举映射到富文本视图高亮类别。
    /// 【边界条件】：全枚举穷举覆盖。
    /// 【副作用说明】：纯函数。
    public static func mapCategory(_ kind: ClarityFlagKind) -> ProseHighlightCategory {
        switch kind {
        case .jargonUndefended:
            return .jargonTrap
        case .handWavingPhrase:
            return .handWaving
        case .circularDefinition:
            return .circularReasoning
        case .verifiedInsight:
            return .verifiedInsight
        case .missingCausalBridge, .missingPhysicalMechanism:
            return .keyConcept
        }
    }

    /// 【业务意图】：将领域诊断标签枚举映射到遥测色调，统一多处诊断视图的配色标准。
    /// 【边界条件】：全枚举穷举覆盖。
    /// 【副作用说明】：纯函数。
    public static func telemetryTone(for kind: ClarityFlagKind) -> TelemetryTone {
        switch kind {
        case .jargonUndefended:
            return .gold
        case .handWavingPhrase:
            return .violet
        case .circularDefinition:
            return .coral
        case .missingCausalBridge, .missingPhysicalMechanism:
            return .cyan
        case .verifiedInsight:
            return .emerald
        }
    }

    /// 【业务意图】：把命中片段提炼为适于横向胶囊展示的超精简语义标签，严禁出现 `…` 截断省略号。
    /// 【边界条件】：18 字符以内的短语原样保留；超长整句按故障/亮点语义归约为紧凑短签（严格不超过 18 字符）。
    /// 【副作用说明】：纯函数。
    public static func conciseChipLabel(for flag: ClaritySpanFlag) -> String {
        let cleaned = flag.matchedPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.isEmpty && cleaned.count <= 18 {
            return cleaned
        }
        switch flag.kind {
        case .verifiedInsight:
            return "Clear insight"
        case .circularDefinition:
            return "Circular echo"
        case .jargonUndefended:
            return "Bare jargon"
        case .handWavingPhrase:
            return "Vague hedge"
        case .missingCausalBridge:
            return "Add causal link"
        case .missingPhysicalMechanism:
            return "Missing cause"
        }
    }

    /// 【业务意图】：从诊断报告构造 4 项标准化分项清晰度子指标卡片数据，保证全部进度条宽度与正向得分高度一致。
    /// 【边界条件】：针对术语纪律与非循环逻辑维度，换算为 `0%~100%` 正向得分并在附注中标出扣除点数，消除负值配红条的极性误导。
    /// 【副作用说明】：纯函数。
    public static func buildSubscoreMetrics(from report: ClarityDiagnosticReport) -> [FeynmanSubscoreMetric] {
        let causalFrac = report.causalCompletenessScore / 100.0
        let causalTone: TelemetryTone = causalFrac >= 0.75 ? .emerald : (causalFrac >= 0.50 ? .gold : .coral)

        let specFrac = report.specificityScore / 100.0
        let specTone: TelemetryTone = specFrac >= 0.75 ? .cyan : (specFrac >= 0.50 ? .gold : .coral)

        let jargonHealth = max(0.0, 1.0 - (report.jargonPenaltyScore / 40.0))
        let jargonTone: TelemetryTone = report.jargonPenaltyScore <= 1.0 ? .emerald : (report.jargonPenaltyScore <= 15.0 ? .gold : .coral)
        let jargonValue = report.jargonPenaltyScore < 0.5 ? "100%" : String(format: "%.0f%%", jargonHealth * 100.0)
        let jargonCaption = report.jargonPenaltyScore < 0.5
            ? "All unpacked"
            : String(format: "-%.0f pts bare", report.jargonPenaltyScore)

        let circHealth = max(0.0, 1.0 - (report.circularityPenaltyScore / 30.0))
        let circTone: TelemetryTone = report.circularityPenaltyScore < 1.0 ? .emerald : .coral
        let circValue = report.circularityPenaltyScore < 0.5 ? "100%" : String(format: "%.0f%%", circHealth * 100.0)
        let circCaption = report.circularityPenaltyScore < 0.5
            ? "Cause first"
            : String(format: "-%.0f pts echo", report.circularityPenaltyScore)

        return [
            FeynmanSubscoreMetric(
                id: "causal",
                title: "Causal",
                displayValue: String(format: "%.0f%%", report.causalCompletenessScore),
                normalizedFraction: causalFrac,
                detailCaption: "\(report.coveredConcepts.count) hit · \(report.missingConcepts.count) gap",
                tone: causalTone,
                systemImage: "link"
            ),
            FeynmanSubscoreMetric(
                id: "specificity",
                title: "Audience",
                displayValue: String(format: "%.0f%%", report.specificityScore),
                normalizedFraction: specFrac,
                detailCaption: "\(report.wordCount)w · \(report.sentenceCount) sent",
                tone: specTone,
                systemImage: "person.wave.2"
            ),
            FeynmanSubscoreMetric(
                id: "jargon",
                title: "Jargon",
                displayValue: jargonValue,
                normalizedFraction: jargonHealth,
                detailCaption: jargonCaption,
                tone: jargonTone,
                systemImage: "cube.transparent"
            ),
            FeynmanSubscoreMetric(
                id: "circularity",
                title: "Logic",
                displayValue: circValue,
                normalizedFraction: circHealth,
                detailCaption: circCaption,
                tone: circTone,
                systemImage: "arrow.triangle.2.circlepath"
            )
        ]
    }
}

/// 【职责说明】：标识第 4 阶段 Teach-Back 主工作区的交互模式页签（混合诊断编辑 / 纯净写作 / 黄金示范对比）。
/// 【设计模式】：视图模式枚举（View Mode Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum FeynmanTeachBackMode: String, Sendable, CaseIterable, Hashable {
    /// 同屏显示实时内联高亮诊断透镜与可修订草稿编辑区。
    case lensAndCompose
    /// 专注无干扰费曼写作模式，保留舒适衬线/无衬线行距与因果支架按钮。
    case focusedDraft
    /// 黄金示范词级 LCS 差异对照模式（需提交至少一次评测后解锁）。
    case exemplarDiff

    /// 面向分段控制器的纯英文短标签。
    public var title: String {
        switch self {
        case .lensAndCompose:
            return "Diagnose & Edit"
        case .focusedDraft:
            return "Draft"
        case .exemplarDiff:
            return "Model Diff"
        }
    }

    /// 面向窄屏分段控制器的极简纯英文短签，避免单行控制栏横向挤压。
    ///
    /// - 【业务意图】：在 iPhone 393pt 单行控制条内为全部三个教学视角提供一眼可辨且绝不换行的标签。
    /// - 【边界条件】：完整覆盖所有视图模式分支。
    /// - 【副作用说明】：纯只读计算。
    public var compactTitle: String {
        switch self {
        case .lensAndCompose:
            return "Diagnose"
        case .focusedDraft:
            return "Draft"
        case .exemplarDiff:
            return "Diff"
        }
    }

    /// 对应的 SF Symbols 图标名。
    public var systemImage: String {
        switch self {
        case .lensAndCompose:
            return "waveform.path.ecg.text"
        case .focusedDraft:
            return "square.and.pencil"
        case .exemplarDiff:
            return "arrow.left.arrow.right"
        }
    }
}

/// 【职责说明】：标识词级 LCS 差分对照器支持的展示视角（合并内联对比 / 仅重点变化 / 并排对照）。
/// 【设计模式】：显示策略枚举（Diff Display Mode Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum FeynmanDiffViewStyle: String, Sendable, CaseIterable, Hashable {
    /// 合并行内彩色增删标注视图。
    case inlineMerged
    /// 上下/并排对比学习者原稿与黄金示范全文。
    case sideBySide

    /// 英文展示标题。
    public var title: String {
        switch self {
        case .inlineMerged:
            return "Inline Diff"
        case .sideBySide:
            return "Compare Draft vs. Model"
        }
    }
}

/// 【职责说明】：统计学习者草稿与黄金示范之间 LCS 词级差异的量化聚合指标。
/// 【设计模式】：差分统计值对象（Diff Analytics DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanDiffAnalytics: Sendable, Equatable {
    /// 共同匹配的共享词数。
    public let unchangedWordCount: Int
    /// 黄金示范中新增引入的精准词汇数。
    public let insertedWordCount: Int
    /// 学生草稿中多余或被替换删除的词汇数。
    public let removedWordCount: Int
    /// 相对于示范文本的词级结构重合度（`0 ~ 100`）。
    public let overlapPercent: Int

    /// 【业务意图】：根据 `[WordDiffSegment]` 计算结构化词数与重合度指标。
    /// 【边界条件】：空差分列表返回全零，防止除零异常。
    /// 【副作用说明】：纯函数。
    public static func compute(from segments: [WordDiffSegment]) -> FeynmanDiffAnalytics {
        var unchanged = 0
        var inserted = 0
        var removed = 0

        for segment in segments {
            let count = segment.text.split(whereSeparator: { $0.isWhitespace }).count
            switch segment.operation {
            case .unchanged:
                unchanged += count
            case .inserted:
                inserted += count
            case .removed:
                removed += count
            }
        }

        let modelTotal = max(1, unchanged + inserted)
        let overlap = segments.isEmpty ? 0 : Int((Double(unchanged) / Double(modelTotal) * 100.0).rounded())
        return FeynmanDiffAnalytics(
            unchangedWordCount: unchanged,
            insertedWordCount: inserted,
            removedWordCount: removed,
            overlapPercent: min(100, max(0, overlap))
        )
    }

    /// 【业务意图】：初始化差分统计结果。
    /// 【边界条件】：全部计数值非负，百分比钳制 `0...100`。
    /// 【副作用说明】：无。
    public init(
        unchangedWordCount: Int,
        insertedWordCount: Int,
        removedWordCount: Int,
        overlapPercent: Int
    ) {
        self.unchangedWordCount = max(0, unchangedWordCount)
        self.insertedWordCount = max(0, insertedWordCount)
        self.removedWordCount = max(0, removedWordCount)
        self.overlapPercent = min(100, max(0, overlapPercent))
    }
}

/// 【职责说明】：计算实时草稿编辑期间的轻量词法统计（字数、句数、预设篇幅区间匹配度），无需触发完整诊断即可实时反馈。
/// 【设计模式】：轻量实时阅读统计值对象（Live Readability Snapshot）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanLiveDraftMetrics: Sendable, Equatable {
    /// 当前词数。
    public let wordCount: Int
    /// 当前句数。
    public let sentenceCount: Int
    /// 课程建议最小词数。
    public let targetMinWords: Int
    /// 课程建议最大词数。
    public let targetMaxWords: Int
    /// 估测口述朗读秒数（约 130 词/分钟）。
    public let estimatedSpokenSeconds: Int
    /// 指示是否达到最低建议词数门槛。
    public let meetsMinimumLength: Bool

    /// 【业务意图】：从离线分词与可读度度量结果映射为实时编辑面板所需字数、句数、口述时长与门槛校验快照，消除视图模型侧的朴素句号拆分误差。
    /// 【边界条件】：空或空白输入严格保持零词零句，`readability.wordCount == 0` 直接回传全零状态。
    /// 【副作用说明】：纯函数。
    public static func fromReadability(
        _ readability: ReadabilityMetrics,
        rubric: FeynmanRubric
    ) -> FeynmanLiveDraftMetrics {
        guard readability.wordCount > 0 else {
            return FeynmanLiveDraftMetrics(
                wordCount: 0,
                sentenceCount: 0,
                targetMinWords: rubric.minimumWordCount,
                targetMaxWords: rubric.maximumWordCount,
                estimatedSpokenSeconds: 0,
                meetsMinimumLength: false
            )
        }
        let spokenSec = max(1, Int((Double(readability.wordCount) / 2.15).rounded()))
        let minFloor = FeynmanClarityDiagnosticEngine.minimumWordFloor(for: rubric)

        return FeynmanLiveDraftMetrics(
            wordCount: readability.wordCount,
            sentenceCount: max(1, readability.sentenceCount),
            targetMinWords: rubric.minimumWordCount,
            targetMaxWords: rubric.maximumWordCount,
            estimatedSpokenSeconds: spokenSec,
            meetsMinimumLength: readability.wordCount >= minFloor
        )
    }

    /// 【业务意图】：初始化实时草稿统计快照。
    /// 【边界条件】：计数非负。
    /// 【副作用说明】：无。
    public init(
        wordCount: Int,
        sentenceCount: Int,
        targetMinWords: Int,
        targetMaxWords: Int,
        estimatedSpokenSeconds: Int,
        meetsMinimumLength: Bool
    ) {
        self.wordCount = max(0, wordCount)
        self.sentenceCount = max(0, sentenceCount)
        self.targetMinWords = max(10, targetMinWords)
        self.targetMaxWords = max(self.targetMinWords, targetMaxWords)
        self.estimatedSpokenSeconds = max(0, estimatedSpokenSeconds)
        self.meetsMinimumLength = meetsMinimumLength
    }
}

/// 【职责说明】：标识 iPad 右侧检视栏或 iPhone 底部检视抽屉中的子功能分栏页签。
/// 【设计模式】：检视面板路由枚举（Inspector Tab Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum FeynmanInspectorTab: String, Sendable, CaseIterable, Hashable {
    /// 苏格拉底诊断追问、阻断检查表与清晰度进度环。
    case diagnostics
    /// 核心物理概念覆盖清单、锚点量级与禁用行话提示。
    case concepts
    /// 定量例题渐进推导步骤、观测实操提示与科学发现史。
    case workedMath

    /// 面向分段开关的英文短标签。
    public var title: String {
        switch self {
        case .diagnostics:
            return "Coach"
        case .concepts:
            return "Concepts"
        case .workedMath:
            return "Steps"
        }
    }

    /// 对应 SF Symbols 图标名。
    public var systemImage: String {
        switch self {
        case .diagnostics:
            return "sparkles"
        case .concepts:
            return "checklist"
        case .workedMath:
            return "function"
        }
    }
}

/// 【职责说明】：封装 36 课课程浏览选择抽屉中单节课程的进度摘要与前置解锁状态。
/// 【设计模式】：课程列表行表现模型（Browser Row DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanCurriculumRowSummary: Identifiable, Sendable, Equatable {
    /// 课程唯一 ID。
    public var id: String { lesson.id }
    /// 完整课程定义。
    public let lesson: FeynmanLesson
    /// 持久化阶段（未开始则为 `.predict`）。
    public let currentStage: FeynmanStageKind
    /// 历史最佳清晰度分（`0...100`）。
    public let bestClarityScore: Double
    /// 所有前置课程是否均已达到 `.mastered`。
    public let prerequisitesSatisfied: Bool
    /// 尚未完成的前置课程 ID 列表。
    public let unmetPrerequisiteIDs: [String]
    /// 是否正被工作室选中加载。
    public let isSelected: Bool

    /// 【业务意图】：构建课程浏览器条目模型。
    /// 【边界条件】：百分比清晰度安全钳制在 `0...100`。
    /// 【副作用说明】：无。
    public init(
        lesson: FeynmanLesson,
        currentStage: FeynmanStageKind,
        bestClarityScore: Double,
        prerequisitesSatisfied: Bool,
        unmetPrerequisiteIDs: [String],
        isSelected: Bool
    ) {
        self.lesson = lesson
        self.currentStage = currentStage
        self.bestClarityScore = min(100.0, max(0.0, bestClarityScore))
        self.prerequisitesSatisfied = prerequisitesSatisfied
        self.unmetPrerequisiteIDs = unmetPrerequisiteIDs
        self.isSelected = isSelected
    }
}

/// 【职责说明】：承载结构化的非阻断式工作台错误通知横幅，确保所有领域或持久化错误均清晰呈现给学习者而绝不静默吞没。
/// 【设计模式】：可恢复错误横幅模型（Recoverable Error Banner DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与显式错误传播原则。
public struct FeynmanErrorBannerState: Identifiable, Sendable, Equatable {
    /// 唯一事件 ID，确保重复同类错误也能触发动画提示。
    public let id: UUID
    /// 结构化错误码（如 `"APSIS-FEY-005"`）。
    public let errorCode: String
    /// 简短英文标题。
    public let title: String
    /// 具体英文提示与纠偏指引。
    public let message: String

    /// 【业务意图】：将任意 `Error` 转化为结构化英文提示横幅模型。
    /// 【边界条件】：识别 `ApsisError` 提取精准编码与恢复提示，其它未知错误安全回退描述。
    /// 【副作用说明】：无。
    public static func from(_ error: any Error, fallbackTitle: String = "Stage Gate Notice") -> FeynmanErrorBannerState {
        if let apsisError = error as? ApsisError {
            return FeynmanErrorBannerState(
                id: UUID(),
                errorCode: apsisError.errorCode,
                title: fallbackTitle,
                message: apsisError.errorDescription ?? "Unable to complete the requested Feynman action."
            )
        }
        return FeynmanErrorBannerState(
            id: UUID(),
            errorCode: "APSIS-UI-001",
            title: fallbackTitle,
            message: error.localizedDescription
        )
    }

    /// 【业务意图】：直接构建错误提示横幅模型。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        errorCode: String,
        title: String,
        message: String
    ) {
        self.id = id
        self.errorCode = errorCode
        self.title = title
        self.message = message
    }
}

/// 【职责说明】：描述第 2 阶段仿真微缩示意图的物理几何绘制参数与提取的遥测胶囊，支持轨道、天球及光学三大实验域。
/// 【设计模式】：参数化示意图蓝图（Schematic Blueprint DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，将物理参数映射从 SwiftUI `Canvas` 渲染循环中彻底剥离。
public struct FeynmanSimulationSchematicSpec: Sendable, Equatable {
    /// 【职责说明】：区分第 2 阶段嵌入式矢量示意图所对应的八类物理与天文几何绘制拓扑。
    /// 【设计模式】：策略绘制路由枚举（Schematic Render Strategy Key）。
    /// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
    public enum DomainVisualKind: String, Sendable, Equatable {
        /// 开普勒圆锥曲线轨道与焦点矢量。
        case orbitalKepler
        /// 双脉冲霍曼转移桥接轨道。
        case orbitalTransfer
        /// 抛物线/双曲线开放逃逸轨迹。
        case orbitalEscape
        /// 黄赤交角太阳直射光线与极区日照。
        case celestialSeasons
        /// 地月潮汐双峰或日食/月食本影锥。
        case celestialTidesOrEclipse
        /// 天球穹顶、周日圆弧与行星逆行折返轨迹。
        case celestialSkyDome
        /// 折射色散双镜片与多波长 RGB 焦点分布。
        case opticsRefractive
        /// 抛物面/球面反射望远镜与艾里衍射焦点。
        case opticsReflectiveOrAiry
    }

    /// 渲染类别。
    public let visualKind: DomainVisualKind
    /// 轨道离心率（适用于轨道图）。
    public let eccentricity: Double
    /// 次级参考比值（例如倾角、孔径比例、交点偏离角或半长轴缩放）。
    public let secondaryFactor: Double
    /// 主示意图英文标签徽章。
    public let diagramBadge: String
    /// 从课程种子参数提炼的最多 4 条高信息密度遥测条目。
    public let telemetryItems: [TelemetryItem]

    /// 【业务意图】：依据课程定义自动推导出物理精确的示意图几何规格与遥测胶囊列表。
    /// 【边界条件】：缺少具体参数键时提供符合该模块物理基准的安全默认值。
    /// 【副作用说明】：纯函数计算。
    public static func build(for lesson: FeynmanLesson) -> FeynmanSimulationSchematicSpec {
        let params = lesson.simulationSeed.initialParameters
        let preset = lesson.simulationSeed.presetIdentifier.lowercased()
        let ecc = params["eccentricity"] ?? 0.35

        let visualKind: DomainVisualKind
        let secondaryFactor: Double
        let badge: String

        switch lesson.module {
        case .keplerianOrbits:
            if ecc >= 0.99 || preset.contains("escape") {
                visualKind = .orbitalEscape
                secondaryFactor = min(1.5, max(1.0, ecc))
                badge = "PARABOLIC THRESHOLD · e >= 1.0"
            } else if preset.contains("transfer") || preset.contains("hohmann") {
                visualKind = .orbitalTransfer
                secondaryFactor = 0.58
                badge = "TWO-IMPULSE TRANSFER"
            } else {
                visualKind = .orbitalKepler
                secondaryFactor = params["inclinationDeg"] ?? 28.5
                badge = String(format: "KEPLER CONIC · e = %.3f", ecc)
            }
        case .spaceflightManeuvers:
            if preset.contains("escape") {
                visualKind = .orbitalEscape
                secondaryFactor = 1.15
                badge = "HYPERBOLIC DEPARTURE"
            } else {
                visualKind = .orbitalTransfer
                secondaryFactor = min(0.85, max(0.32, ecc > 0.05 ? ecc : 0.55))
                badge = "DELTA-V MANEUVER BRIDGE"
            }
        case .seasonsGeometry:
            visualKind = .celestialSeasons
            secondaryFactor = params["obliquityDeg"] ?? params["axialTiltDeg"] ?? 23.44
            badge = String(format: "AXIAL OBLIQUITY · %.1f°", secondaryFactor)
        case .moonTidesEclipses:
            visualKind = .celestialTidesOrEclipse
            secondaryFactor = params["nodeSeparationDeg"] ?? params["eclipseSeparationDeg"] ?? (preset.contains("tide") ? 1.0 : 0.45)
            badge = preset.contains("tide") ? "DIFFERENTIAL TIDAL BULGE" : "UMBRAL SHADOW GEOMETRY"
        case .apparentSky:
            visualKind = .celestialSkyDome
            secondaryFactor = params["observerLatitudeDeg"] ?? 40.0
            badge = String(format: "LOCAL MERIDIAN · %.0f°N", secondaryFactor)
        case .telescopesOptics:
            let hasMirror = preset.contains("newtonian") || preset.contains("parabolic") || preset.contains("airy") || preset.contains("mirror")
            visualKind = hasMirror ? .opticsReflectiveOrAiry : .opticsRefractive
            secondaryFactor = params["primaryMirrorConicConstant"] ?? params["longitudinalChromaticMM"] ?? 0.65
            badge = hasMirror ? "REFLECTIVE WAVEFRONT & AIRY" : "SELLMEIER CHROMATIC TRACE"
        }

        let telemetry = extractTelemetryItems(from: lesson)
        return FeynmanSimulationSchematicSpec(
            visualKind: visualKind,
            eccentricity: ecc,
            secondaryFactor: secondaryFactor,
            diagramBadge: badge,
            telemetryItems: telemetry
        )
    }

    /// 【业务意图】：将课程 `initialParameters` 键名解析为格式严谨的英文遥测展示行。
    /// 【边界条件】：参数字典为空时回退展示目标工作台与模块估计时长。
    /// 【副作用说明】：纯函数。
    private static func extractTelemetryItems(from lesson: FeynmanLesson) -> [TelemetryItem] {
        let params = lesson.simulationSeed.initialParameters
        guard !params.isEmpty else {
            return [
                TelemetryItem(
                    label: "Workbench",
                    value: lesson.simulationSeed.workbenchTarget.displayTitle,
                    tone: .cyan,
                    systemImage: lesson.simulationSeed.workbenchTarget.systemSymbolName
                ),
                TelemetryItem(
                    label: "Target Preset",
                    value: lesson.simulationSeed.presetIdentifier,
                    tone: .gold
                )
            ]
        }

        let sortedKeys = params.keys.sorted()
        var items: [TelemetryItem] = []
        for key in sortedKeys.prefix(4) {
            guard let rawValue = params[key] else { continue }
            let formatted = formatParameter(key: key, value: rawValue)
            items.append(
                TelemetryItem(
                    id: key,
                    label: formatted.label,
                    value: formatted.value,
                    unit: formatted.unit,
                    tone: formatted.tone
                )
            )
        }
        return items
    }

    private static func formatParameter(
        key: String,
        value: Double
    ) -> (label: String, value: String, unit: String?, tone: TelemetryTone) {
        let lower = key.lowercased()
        let unit: String?
        if lower.hasSuffix("km3pers2") {
            unit = "km³/s²"
        } else if lower.hasSuffix("kmpers") || lower.hasSuffix("kmpersec") {
            unit = "km/s"
        } else if lower.hasSuffix("mpers2") {
            unit = "m/s²"
        } else if lower.hasSuffix("mjperkg") {
            unit = "MJ/kg"
        } else if lower.hasSuffix("km") {
            unit = "km"
        } else if lower.hasSuffix("mm") {
            unit = "mm"
        } else if lower.hasSuffix("nm") {
            unit = "nm"
        } else if lower.hasSuffix("microns") {
            unit = "µm"
        } else if lower.hasSuffix("deg") {
            unit = "°"
        } else {
            unit = nil
        }

        let cleanTitle = humanizeCamelCaseKey(key)
        let formattedValue: String
        if abs(value) >= 1000.0 {
            formattedValue = String(format: "%.1f", value)
        } else if abs(value) >= 10.0 {
            formattedValue = String(format: "%.2f", value)
        } else {
            formattedValue = String(format: "%.3f", value)
        }

        let tone: TelemetryTone
        if lower.contains("ecc") || lower.contains("velocity") || lower.contains("speed") || lower.contains("wavelength") {
            tone = .cyan
        } else if lower.contains("energy") || lower.contains("chromatic") || lower.contains("airy") {
            tone = .gold
        } else {
            tone = .neutral
        }
        return (cleanTitle, formattedValue, unit, tone)
    }

    private static func humanizeCamelCaseKey(_ raw: String) -> String {
        let stripped = raw
            .replacingOccurrences(of: "Km3PerS2", with: "")
            .replacingOccurrences(of: "KmPerSec", with: "")
            .replacingOccurrences(of: "MPerS2", with: "")
            .replacingOccurrences(of: "MJPerKg", with: "")
            .replacingOccurrences(of: "Millimeters", with: "")
            .replacingOccurrences(of: "Microns", with: "")
            .replacingOccurrences(of: "Km", with: "")
            .replacingOccurrences(of: "MM", with: "")
            .replacingOccurrences(of: "Nm", with: "")
            .replacingOccurrences(of: "Deg", with: "")

        var words: [String] = []
        var current = ""
        for char in stripped {
            if char.isUppercase && !current.isEmpty {
                words.append(current)
                current = String(char)
            } else {
                current.append(char)
            }
        }
        if !current.isEmpty {
            words.append(current)
        }
        return words.joined(separator: " ")
    }

    /// 【业务意图】：初始化示意图物理蓝图模型。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        visualKind: DomainVisualKind,
        eccentricity: Double,
        secondaryFactor: Double,
        diagramBadge: String,
        telemetryItems: [TelemetryItem]
    ) {
        self.visualKind = visualKind
        self.eccentricity = eccentricity
        self.secondaryFactor = secondaryFactor
        self.diagramBadge = diagramBadge
        self.telemetryItems = telemetryItems
    }
}

/// 【职责说明】：记录第 4 阶段费曼复述逐次修订评测的得分轨迹快照，用于绘制清晰度提升趋势折线与对比各轮次改进幅度。
/// 【设计模式】：不可变修订历史条目（Revision Snapshot DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 并发规范。
public struct FeynmanEvaluationAttemptEntry: Identifiable, Sendable, Equatable {
    /// 评测轮次唯一标识。
    public let id: UUID
    /// 从 1 开始的轮次序号。
    public let attemptNumber: Int
    /// 评测时的目标受众画像。
    public let audience: AudienceProfile
    /// 综合清晰度得分（`0.0 ~ 100.0`）。
    public let overallScore: Double
    /// 原文词数。
    public let wordCount: Int
    /// 是否达到课程与受众通过门槛。
    public let passed: Bool
    /// 简短英文总评结语。
    public let summaryVerdict: String

    /// 【业务意图】：构造单次复述评测历史轨迹记录。
    /// 【边界条件】：得分钳制于 `[0.0, 100.0]`，轮次至少为 `1`。
    /// 【副作用说明】：纯值构造。
    public init(
        id: UUID = UUID(),
        attemptNumber: Int,
        audience: AudienceProfile,
        overallScore: Double,
        wordCount: Int,
        passed: Bool,
        summaryVerdict: String
    ) {
        self.id = id
        self.attemptNumber = max(1, attemptNumber)
        self.audience = audience
        self.overallScore = min(100.0, max(0.0, overallScore))
        self.wordCount = max(0, wordCount)
        self.passed = passed
        self.summaryVerdict = summaryVerdict
    }
}

/// 【职责说明】：汇总六大学科模块各自的掌握课程数、平均清晰度及总体解锁进度，用于在课程目录浏览器顶部绘制赛道概览卡片。
/// 【设计模式】：模块统计聚合值对象（Module Summary DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 并发规范。
public struct FeynmanModuleProgressSummary: Identifiable, Sendable, Equatable {
    /// 模块唯一标识。
    public var id: FeynmanModuleKind { module }
    /// 学科模块枚举。
    public let module: FeynmanModuleKind
    /// 该模块总课数（通常为 6）。
    public let totalLessons: Int
    /// 已达成 `.mastered` 课数。
    public let masteredLessons: Int
    /// 已开始学习（离开 `.predict` 或已有评估记录）的课数。
    public let startedLessons: Int

    /// 模块完成度比率（`0.0 ~ 1.0`）。
    public var completionFraction: Double {
        guard totalLessons > 0 else { return 0.0 }
        return min(1.0, max(0.0, Double(masteredLessons) / Double(totalLessons)))
    }

    /// 【业务意图】：构建单个知识模块的掌握进度汇总卡模型。
    /// 【边界条件】：课程数非负保护，防止除零异常。
    /// 【副作用说明】：无。
    public init(
        module: FeynmanModuleKind,
        totalLessons: Int,
        masteredLessons: Int,
        startedLessons: Int
    ) {
        self.module = module
        self.totalLessons = max(0, totalLessons)
        self.masteredLessons = max(0, min(totalLessons, masteredLessons))
        self.startedLessons = max(0, min(totalLessons, startedLessons))
    }
}

/// 【职责说明】：为领域层课程模块枚举补充工作坊顶部胶囊展示专用的简洁英文短标题，避免 393pt 窄屏截断。
/// 【设计模式】：视图层表现适配扩展（Domain-to-Presentation Adapter Extension）。
/// 【设计原则】：遵循开闭原则(OCP)与迪米特法则(LoD)，不改动核心领域模块定义即可拓展 UI 简短标题。
public extension FeynmanModuleKind {
    /// 面向窄屏顶部课程选择胶囊的简洁英文短标题。
    var shortTitle: String {
        switch self {
        case .keplerianOrbits:
            return "Keplerian Orbits"
        case .spaceflightManeuvers:
            return "Orbital Maneuvers"
        case .seasonsGeometry:
            return "Tilt & Seasons"
        case .moonTidesEclipses:
            return "Moon & Eclipses"
        case .apparentSky:
            return "Apparent Sky"
        case .telescopesOptics:
            return "Ray Optics"
        }
    }
}

/// 【职责说明】：为费曼复述受众枚举提供紧凑分段开关所需的单词短标签与对应仪器图标映射。
/// 【设计模式】：视图层表现适配扩展（Domain-to-Presentation Adapter Extension）。
/// 【设计原则】：遵循开闭原则(OCP)与响应式零截断原则，确保 393pt 屏幕下三分段开关完整等宽排布。
public extension AudienceProfile {
    /// 用于精密分段开关的单词级简短英文标题。
    var shortSegmentTitle: String {
        switch self {
        case .curiousTeen:
            return "Teen"
        case .backyardStargazer:
            return "Stargazer"
        case .missionControlPeer:
            return "Peer"
        }
    }

    /// 面向受众分段开关的 SF Symbols 图标名。
    var segmentSystemImage: String {
        switch self {
        case .curiousTeen:
            return "sparkles"
        case .backyardStargazer:
            return "binoculars"
        case .missionControlPeer:
            return "antenna.radiowaves.left.and.right"
        }
    }
}
