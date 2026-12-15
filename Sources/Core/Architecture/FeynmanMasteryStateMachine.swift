import Foundation

/// 【职责说明】：承载费曼掌握状态机守卫判定所需的全部学习进度上下文信息。
/// 【设计模式】：状态模式上下文载体（State Context Snapshot）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义不可变传递规范。
public struct FeynmanProgressContext: Sendable, Codable, Equatable {
    /// 目标课程唯一标识。
    public private(set) var lessonID: String
    /// 已锁定的直觉押注选项标识。
    public private(set) var lockedPredictionOptionID: String?
    /// 押注时声明的主观把握度百分比（0~100）。
    public private(set) var predictionConfidencePercent: Int
    /// 直觉押注是否命中真实物理机制。
    public private(set) var predictionWasCorrect: Bool?
    /// 押注锁定时间戳。
    public private(set) var predictionCommittedAt: Date?
    /// 实操仿真谓词是否达成验证标准。
    public private(set) var simulationPredicateSatisfied: Bool
    /// 仿真运行或有效调整累计次数。
    public private(set) var simulationRunCount: Int
    /// 故障验尸挑战是否已定位并修复。
    public private(set) var faultProbeResolved: Bool
    /// 已解决的故障挑战标识。
    public private(set) var resolvedFaultID: String?
    /// 故障排查累计尝试次数。
    public private(set) var faultAttempts: Int
    /// 最近一次费曼复述明晰度诊断报告。
    public private(set) var latestDiagnosticReport: ClarityDiagnosticReport?
    /// 历史最佳清晰度评分。
    public private(set) var bestClarityScore: Double
    /// 通过掌控所需的最低清晰度阈值。
    public private(set) var minimumPassingClarityScore: Double
    /// 达成 Mastered 阶段的时间戳。
    public private(set) var masteredAt: Date?

    /// 【业务意图】：构建用于状态机驱动与恢复的上下文快照。
    /// 【边界条件】：默认最低通过清晰度阈值为 `70.0`。
    /// 【副作用说明】：纯值初始化。
    public init(
        lessonID: String,
        lockedPredictionOptionID: String? = nil,
        predictionConfidencePercent: Int = 50,
        predictionWasCorrect: Bool? = nil,
        predictionCommittedAt: Date? = nil,
        simulationPredicateSatisfied: Bool = false,
        simulationRunCount: Int = 0,
        faultProbeResolved: Bool = false,
        resolvedFaultID: String? = nil,
        faultAttempts: Int = 0,
        latestDiagnosticReport: ClarityDiagnosticReport? = nil,
        bestClarityScore: Double = 0.0,
        minimumPassingClarityScore: Double = 70.0,
        masteredAt: Date? = nil
    ) {
        self.lessonID = lessonID
        self.lockedPredictionOptionID = lockedPredictionOptionID
        self.predictionConfidencePercent = min(100, max(0, predictionConfidencePercent))
        self.predictionWasCorrect = predictionWasCorrect
        self.predictionCommittedAt = predictionCommittedAt
        self.simulationPredicateSatisfied = simulationPredicateSatisfied
        self.simulationRunCount = max(0, simulationRunCount)
        self.faultProbeResolved = faultProbeResolved
        self.resolvedFaultID = resolvedFaultID
        self.faultAttempts = max(0, faultAttempts)
        self.latestDiagnosticReport = latestDiagnosticReport
        self.bestClarityScore = bestClarityScore
        self.minimumPassingClarityScore = minimumPassingClarityScore
        self.masteredAt = masteredAt
    }

    /// 检验第 1 步直觉押注是否已满足不可逆锁定条件。
    public var hasLockedPrediction: Bool {
        guard let optionID = lockedPredictionOptionID, !optionID.isEmpty else { return false }
        return predictionCommittedAt != nil
    }

    /// 检验第 2 步仿真物理验证是否已完整达成。
    public var hasVerifiedSimulation: Bool {
        simulationPredicateSatisfied && simulationRunCount >= 1
    }

    /// 检验第 3 步故障排查是否已经成功通过验证。
    public var hasResolvedFault: Bool {
        guard let faultID = resolvedFaultID, !faultID.isEmpty else { return false }
        return faultProbeResolved
    }

    /// 检验第 4 步费曼复述是否已通过清晰度与逻辑闭环要求。
    public var hasPassingTeachBack: Bool {
        guard let report = latestDiagnosticReport else { return false }
        return report.passed && report.overallClarityScore >= minimumPassingClarityScore
    }

    /// 【业务意图】：仅供同文件状态机在通过不变量检查后写入第 1 步直觉押注锁定记录。
    /// 【边界条件】：把握度钳制于 `0...100`。
    /// 【副作用说明】：更新上下文押注字段。
    fileprivate mutating func applyLockedPrediction(
        optionID: String,
        confidencePercent: Int,
        wasCorrect: Bool,
        committedAt: Date
    ) {
        lockedPredictionOptionID = optionID
        predictionConfidencePercent = min(100, max(0, confidencePercent))
        predictionWasCorrect = wasCorrect
        predictionCommittedAt = committedAt
    }

    /// 【业务意图】：仅供同文件状态机在阶段守卫通过后累加仿真观察数据。
    /// 【边界条件】：运行计数增量下限为 `0`；谓词一旦满足保持为 `true`。
    /// 【副作用说明】：更新 `simulationRunCount` 与 `simulationPredicateSatisfied`。
    fileprivate mutating func applySimulationObservation(
        predicateSatisfied: Bool,
        incrementRunCount: Int
    ) {
        simulationRunCount += max(0, incrementRunCount)
        if predicateSatisfied {
            simulationPredicateSatisfied = true
        }
    }

    /// 【业务意图】：仅供同文件状态机在进入故障阶段后记录排查尝试及解决结果。
    /// 【边界条件】：仅当 `resolved` 为真且 `faultID` 非空时置位已解决标识。
    /// 【副作用说明】：更新 `faultAttempts`、`faultProbeResolved` 与 `resolvedFaultID`。
    fileprivate mutating func applyFaultDiagnosticAttempt(
        faultID: String,
        resolved: Bool
    ) {
        faultAttempts += 1
        if resolved && !faultID.isEmpty {
            faultProbeResolved = true
            resolvedFaultID = faultID
        }
    }

    /// 【业务意图】：仅供同文件状态机在进入复述阶段后更新最新诊断报告及最高清晰度得分。
    /// 【边界条件】：历史最高分单调不减。
    /// 【副作用说明】：更新 `latestDiagnosticReport` 与 `bestClarityScore`。
    fileprivate mutating func applyTeachBackReport(_ report: ClarityDiagnosticReport) {
        latestDiagnosticReport = report
        bestClarityScore = max(bestClarityScore, report.overallClarityScore)
    }

    /// 【业务意图】：仅供同文件状态机在首次合法晋升 `.mastered` 时记录掌握时间戳。
    /// 【边界条件】：若已存在 `masteredAt` 则保留首次记录，不覆写。
    /// 【副作用说明】：首次置位 `masteredAt`。
    fileprivate mutating func recordMasteredAtIfUnset(_ timestamp: Date) {
        if masteredAt == nil {
            masteredAt = timestamp
        }
    }
}

/// 【职责说明】：记录费曼学习阶段每次受控跃迁的审计追踪条目。
/// 【设计模式】：跃迁审计值对象（Transition Audit Record）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanStageTransitionRecord: Sendable, Codable, Equatable, Identifiable {
    /// 跃迁记录唯一标识。
    public let id: UUID
    /// 源阶段。
    public let fromStage: FeynmanStageKind
    /// 目标阶段。
    public let toStage: FeynmanStageKind
    /// 跃迁完成时间戳。
    public let transitionedAt: Date
    /// 英文可读跃迁说明。
    public let rationale: String

    /// 【业务意图】：构造阶段跃迁记录。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        fromStage: FeynmanStageKind,
        toStage: FeynmanStageKind,
        transitionedAt: Date,
        rationale: String
    ) {
        self.id = id
        self.fromStage = fromStage
        self.toStage = toStage
        self.transitionedAt = transitionedAt
        self.rationale = rationale
    }
}

/// 【职责说明】：定义费曼掌握流程各阶段的状态行为契约与跃迁守卫接口。
/// 【设计模式】：状态模式抽象状态（GoF State Interface）。
/// 【设计原则】：遵循开闭原则(OCP)、里氏替换原则(LSP)与单一职责原则(SRP)，彻底替代脆弱的大型 switch 分支。
public protocol FeynmanStageState: Sendable {
    /// 当前状态对应的阶段枚举标识。
    var stageKind: FeynmanStageKind { get }
    /// 面向 UI 顶栏的纯英文阶段标题。
    var stageTitle: String { get }
    /// 面向学习者的纯英文阶段任务指引。
    var objectiveSummary: String { get }
    /// 当前状态拓扑上允许前往的目标阶段列表。
    var allowedTransitions: [FeynmanStageKind] { get }

    /// 【业务意图】：评估在给定上下文下是否允许跃迁到目标阶段，并返回对应新状态实例或拒绝原因错误。
    /// 【边界条件】：同阶段自转移或跨越前置门禁将显式拒绝。
    /// 【副作用说明】：纯函数，不修改外部状态。
    func evaluateTransition(
        to targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> Result<any FeynmanStageState, ApsisError>

    /// 【业务意图】：列出当前阻止前往目标阶段的英文可读前置检查项。
    /// 【边界条件】：当返回空数组时代表所有守卫均已通过。
    /// 【副作用说明】：纯函数。
    func blockingReasons(
        for targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> [String]
}

/// 【职责说明】：第 1 阶段状态——直觉押注阶段，要求先预测再仿真以防止事后诸葛亮偏差。
/// 【设计模式】：状态模式具体状态（Concrete State: Predict）。
/// 【设计原则】：遵循单一职责原则(SRP)与里氏替换原则(LSP)。
public struct PredictingStageState: FeynmanStageState {
    /// 【业务意图】：初始化直觉押注阶段状态策略实例。
    /// 【边界条件】：无外部可变依赖。
    /// 【副作用说明】：纯值构造，无副作用。
    public init() {}

    /// 对应 `.predict` 阶段。
    public var stageKind: FeynmanStageKind { .predict }
    /// 阶段英文标题。
    public var stageTitle: String { "1. Intuition Bet" }
    /// 阶段任务提示。
    public var objectiveSummary: String {
        "Commit your physical prediction and confidence level before touching the live controls."
    }
    /// 仅允许有序推进到仿真验证阶段。
    public var allowedTransitions: [FeynmanStageKind] { [.simulate] }

    /// 【业务意图】：仅当押注选项及时间已锁定时允许进入 `.simulate`，严禁越级。
    /// 【边界条件】：未锁定押注返回 `.predictionNotLocked`；尝试越级返回 `.stateTransitionDenied`。
    /// 【副作用说明】：纯函数。
    public func evaluateTransition(
        to targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> Result<any FeynmanStageState, ApsisError> {
        switch targetStage {
        case .simulate:
            guard context.hasLockedPrediction else {
                return .failure(.predictionNotLocked(lessonID: context.lessonID))
            }
            return .success(SimulatingStageState())
        case .predict:
            return .failure(
                .stateTransitionDenied(
                    fromStage: stageKind.rawValue,
                    attemptedStage: targetStage.rawValue,
                    reason: "You are already in the Intuition Bet stage."
                )
            )
        case .diagnoseFault, .teachBack, .mastered:
            return .failure(
                .stateTransitionDenied(
                    fromStage: stageKind.rawValue,
                    attemptedStage: targetStage.rawValue,
                    reason: "Lock your intuition bet and verify the live simulation before advancing further."
                )
            )
        }
    }

    /// 【业务意图】：返回从 Predict 阶段前往目标阶段的阻塞提示列表。
    /// 【边界条件】：目标为 `.simulate` 且已锁定时返回空数组。
    /// 【副作用说明】：纯函数。
    public func blockingReasons(
        for targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> [String] {
        guard targetStage == .simulate else {
            return ["Complete Intuition Bet and Live Simulation before entering \(targetStage.displayTitle)."]
        }
        return context.hasLockedPrediction
            ? []
            : ["Select a hypothesis and tap Lock Prediction with your confidence percentage."]
    }
}

/// 【职责说明】：第 2 阶段状态——交互仿真实验阶段，要求达成量化物理谓词后才能进入故障排查。
/// 【设计模式】：状态模式具体状态（Concrete State: Simulate）。
/// 【设计原则】：遵循单一职责原则(SRP)与里氏替换原则(LSP)。
public struct SimulatingStageState: FeynmanStageState {
    /// 【业务意图】：初始化交互仿真阶段状态策略实例。
    /// 【边界条件】：无外部可变依赖。
    /// 【副作用说明】：纯值构造，无副作用。
    public init() {}

    /// 对应 `.simulate` 阶段。
    public var stageKind: FeynmanStageKind { .simulate }
    /// 阶段英文标题。
    public var stageTitle: String { "2. Live Simulation" }
    /// 阶段任务提示。
    public var objectiveSummary: String {
        "Manipulate the physical parameters in the instrument workbench until the quantitative predicate turns green."
    }
    /// 允许推进至故障排查阶段。
    public var allowedTransitions: [FeynmanStageKind] { [.diagnoseFault] }

    /// 【业务意图】：校验仿真运行次数与物理目标达成度，守卫前往故障验尸阶段的跃迁。
    /// 【边界条件】：目标未达标返回 `.simulationGoalUnmet`；越级直达 `.teachBack` 或 `.mastered` 返回 `.stateTransitionDenied`。
    /// 【副作用说明】：纯函数。
    public func evaluateTransition(
        to targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> Result<any FeynmanStageState, ApsisError> {
        switch targetStage {
        case .diagnoseFault:
            guard context.hasLockedPrediction else {
                return .failure(.predictionNotLocked(lessonID: context.lessonID))
            }
            guard context.hasVerifiedSimulation else {
                return .failure(
                    .simulationGoalUnmet(
                        lessonID: context.lessonID,
                        predicateHint: "Run the interactive experiment and satisfy the target physical invariant."
                    )
                )
            }
            return .success(DiagnosingFaultStageState())
        case .predict:
            return .failure(
                .stateTransitionDenied(
                    fromStage: stageKind.rawValue,
                    attemptedStage: targetStage.rawValue,
                    reason: "Locked intuition bets remain sealed to preserve calibration integrity."
                )
            )
        case .simulate, .teachBack, .mastered:
            return .failure(
                .stateTransitionDenied(
                    fromStage: stageKind.rawValue,
                    attemptedStage: targetStage.rawValue,
                    reason: "Verify the live simulation and resolve the injected fault before teaching back."
                )
            )
        }
    }

    /// 【业务意图】：返回阻止离开仿真阶段的缺失前置条件。
    /// 【边界条件】：未锁定或未验证均分别报告具体原因。
    /// 【副作用说明】：纯函数。
    public func blockingReasons(
        for targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> [String] {
        guard targetStage == .diagnoseFault else {
            return ["Satisfy the simulation goal and complete Fault Autopsy before entering \(targetStage.displayTitle)."]
        }
        var blockers: [String] = []
        if !context.hasLockedPrediction {
            blockers.append("Intuition bet must remain locked.")
        }
        if context.simulationRunCount < 1 {
            blockers.append("Run at least one live parameter adjustment on the canvas.")
        }
        if !context.simulationPredicateSatisfied {
            blockers.append("Achieve the quantitative simulation target predicate.")
        }
        return blockers
    }
}

/// 【职责说明】：第 3 阶段状态——故障验尸排查阶段，要求从失真遥测中揪出被篡改的物理参数。
/// 【设计模式】：状态模式具体状态（Concrete State: DiagnoseFault）。
/// 【设计原则】：遵循单一职责原则(SRP)与里氏替换原则(LSP)。
public struct DiagnosingFaultStageState: FeynmanStageState {
    /// 【业务意图】：初始化故障诊断阶段状态策略实例。
    /// 【边界条件】：无外部可变依赖。
    /// 【副作用说明】：纯值构造，无副作用。
    public init() {}

    /// 对应 `.diagnoseFault` 阶段。
    public var stageKind: FeynmanStageKind { .diagnoseFault }
    /// 阶段英文标题。
    public var stageTitle: String { "3. Fault Autopsy" }
    /// 阶段任务提示。
    public var objectiveSummary: String {
        "Inspect anomalous telemetry clues and identify the physically broken assumption to restore nominal behavior."
    }
    /// 允许回看仿真实验或推进至费曼复述阶段。
    public var allowedTransitions: [FeynmanStageKind] { [.simulate, .teachBack] }

    /// 【业务意图】：仅在故障被正确定位并验证后允许进入 `.teachBack`，支持退回 `.simulate` 复核证据。
    /// 【边界条件】：未排障即进入 `.teachBack` 返回 `.faultNotResolved`；直接跳往 `.mastered` 被严格拦截。
    /// 【副作用说明】：纯函数。
    public func evaluateTransition(
        to targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> Result<any FeynmanStageState, ApsisError> {
        switch targetStage {
        case .simulate:
            return .success(SimulatingStageState())
        case .teachBack:
            guard context.hasVerifiedSimulation else {
                return .failure(
                    .simulationGoalUnmet(
                        lessonID: context.lessonID,
                        predicateHint: "The simulation predicate must remain verified."
                    )
                )
            }
            guard context.hasResolvedFault else {
                return .failure(.faultNotResolved(lessonID: context.lessonID))
            }
            return .success(TeachingBackStageState())
        case .predict, .diagnoseFault, .mastered:
            return .failure(
                .stateTransitionDenied(
                    fromStage: stageKind.rawValue,
                    attemptedStage: targetStage.rawValue,
                    reason: "Resolve the fault autopsy and pass your plain-English Teach-Back before earning mastery."
                )
            )
        }
    }

    /// 【业务意图】：返回当前阶段到目标阶段的阻塞条件描述。
    /// 【边界条件】：返回 `.simulate` 始终无阻塞；前往 `.teachBack` 需完成排障。
    /// 【副作用说明】：纯函数。
    public func blockingReasons(
        for targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> [String] {
        if targetStage == .simulate {
            return []
        }
        guard targetStage == .teachBack else {
            return ["Resolve Fault Autopsy and complete Teach-Back before \(targetStage.displayTitle)."]
        }
        return context.hasResolvedFault
            ? []
            : ["Identify the root physical fault from the telemetry clues and apply the fix."]
    }
}

/// 【职责说明】：第 4 阶段状态——费曼清晰度复述评估阶段，守护通往 Mastered 勋章的最后一道因果防线。
/// 【设计模式】：状态模式具体状态（Concrete State: TeachBack）。
/// 【设计原则】：遵循单一职责原则(SRP)与纵深防御原则。
public struct TeachingBackStageState: FeynmanStageState {
    /// 【业务意图】：初始化费曼复述阶段状态策略实例。
    /// 【边界条件】：无外部可变依赖。
    /// 【副作用说明】：纯值构造，无副作用。
    public init() {}

    /// 对应 `.teachBack` 阶段。
    public var stageKind: FeynmanStageKind { .teachBack }
    /// 阶段英文标题。
    public var stageTitle: String { "4. Feynman Teach-Back" }
    /// 阶段任务提示。
    public var objectiveSummary: String {
        "Explain the mechanism in clear everyday English without circular definitions or undefended jargon."
    }
    /// 允许回访仿真与故障阶段查阅证据，或在通过评估后晋升 `.mastered`。
    public var allowedTransitions: [FeynmanStageKind] { [.simulate, .diagnoseFault, .mastered] }

    /// 【业务意图】：全面检验 4 项前序不变量及清晰度诊断报告是否达标，决定是否授予掌握认证。
    /// 【边界条件】：清晰度不足返回 `.teachBackInsufficientClarity`；任何前序条件缺失将精准上报对应错误。
    /// 【副作用说明】：纯函数。
    public func evaluateTransition(
        to targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> Result<any FeynmanStageState, ApsisError> {
        switch targetStage {
        case .simulate:
            return .success(SimulatingStageState())
        case .diagnoseFault:
            return .success(DiagnosingFaultStageState())
        case .mastered:
            guard context.hasLockedPrediction else {
                return .failure(.predictionNotLocked(lessonID: context.lessonID))
            }
            guard context.hasVerifiedSimulation else {
                return .failure(
                    .simulationGoalUnmet(
                        lessonID: context.lessonID,
                        predicateHint: "Simulation predicate is not verified."
                    )
                )
            }
            guard context.hasResolvedFault else {
                return .failure(.faultNotResolved(lessonID: context.lessonID))
            }
            guard let report = context.latestDiagnosticReport else {
                return .failure(
                    .teachBackInsufficientClarity(
                        score: 0.0,
                        minimumRequired: context.minimumPassingClarityScore
                    )
                )
            }
            guard report.passed && report.overallClarityScore >= context.minimumPassingClarityScore else {
                return .failure(
                    .teachBackInsufficientClarity(
                        score: report.overallClarityScore,
                        minimumRequired: context.minimumPassingClarityScore
                    )
                )
            }
            return .success(MasteredStageState())
        case .predict, .teachBack:
            return .failure(
                .stateTransitionDenied(
                    fromStage: stageKind.rawValue,
                    attemptedStage: targetStage.rawValue,
                    reason: "Submit a passing Teach-Back explanation to unlock mastery."
                )
            )
        }
    }

    /// 【业务意图】：检查晋升 `.mastered` 前尚未满足的所有因果清晰度与实验证据门槛。
    /// 【边界条件】：支持逐步展示具体遗漏要求。
    /// 【副作用说明】：纯函数。
    public func blockingReasons(
        for targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> [String] {
        if targetStage == .simulate || targetStage == .diagnoseFault {
            return []
        }
        guard targetStage == .mastered else {
            return ["Transition to \(targetStage.displayTitle) is not permitted from Teach-Back."]
        }
        var blockers: [String] = []
        if !context.hasLockedPrediction {
            blockers.append("Prediction must be locked.")
        }
        if !context.hasVerifiedSimulation {
            blockers.append("Simulation predicate must remain verified.")
        }
        if !context.hasResolvedFault {
            blockers.append("Fault Autopsy must be resolved.")
        }
        if let report = context.latestDiagnosticReport {
            if !report.passed || report.overallClarityScore < context.minimumPassingClarityScore {
                blockers.append(
                    String(
                        format: "Raise Teach-Back Clarity Score from %.0f%% to at least %.0f%%.",
                        report.overallClarityScore,
                        context.minimumPassingClarityScore
                    )
                )
            }
        } else {
            blockers.append("Run the Clarity Diagnostic evaluation on your Teach-Back explanation.")
        }
        return blockers
    }
}

/// 【职责说明】：第 5 阶段状态——已掌握认证阶段，允许重新演练仿真与跨受众复述巩固记忆。
/// 【设计模式】：状态模式终态/巩固态（Concrete State: Mastered）。
/// 【设计原则】：遵循单一职责原则(SRP)与里氏替换原则(LSP)。
public struct MasteredStageState: FeynmanStageState {
    /// 【业务意图】：初始化掌握认证阶段状态策略实例。
    /// 【边界条件】：无外部可变依赖。
    /// 【副作用说明】：纯值构造，无副作用。
    public init() {}

    /// 对应 `.mastered` 阶段。
    public var stageKind: FeynmanStageKind { .mastered }
    /// 阶段英文标题。
    public var stageTitle: String { "5. Mastered" }
    /// 阶段任务提示。
    public var objectiveSummary: String {
        "Concept mastered! Challenge yourself by switching to a stricter audience or reviewing spaced recall prompts."
    }
    /// 已掌握后允许回访仿真、排障和复述巩固，禁止倒回未锁定预测阶段。
    public var allowedTransitions: [FeynmanStageKind] { [.simulate, .diagnoseFault, .teachBack] }

    /// 【业务意图】：允许已掌握课程在巩固复习阶段进入实验或换受众复述。
    /// 【边界条件】：禁止重置回到 `.predict` 以防破坏校准样本统计。
    /// 【副作用说明】：纯函数。
    public func evaluateTransition(
        to targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> Result<any FeynmanStageState, ApsisError> {
        switch targetStage {
        case .simulate:
            return .success(SimulatingStageState())
        case .diagnoseFault:
            return .success(DiagnosingFaultStageState())
        case .teachBack:
            return .success(TeachingBackStageState())
        case .predict, .mastered:
            return .failure(
                .stateTransitionDenied(
                    fromStage: stageKind.rawValue,
                    attemptedStage: targetStage.rawValue,
                    reason: "Lesson is already mastered; revisit Simulate or Teach-Back for deeper practice."
                )
            )
        }
    }

    /// 【业务意图】：列出从 Mastered 状态切换目标阶段的限制提示。
    /// 【边界条件】：允许的回顾阶段返回空数组。
    /// 【副作用说明】：纯函数。
    public func blockingReasons(
        for targetStage: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> [String] {
        allowedTransitions.contains(targetStage)
            ? []
            : ["Mastered concepts cannot revert to \(targetStage.displayTitle)."]
    }
}

/// 【职责说明】：封装费曼 5 阶段学习流转的状态机引擎，负责维护当前具体状态对象、上下文校验与跃迁历史记录。
/// 【设计模式】：状态机上下文（State Pattern Context）+ 简单工厂重建（State Factory）。
/// 【设计原则】：遵循开闭原则(OCP)、单一职责原则(SRP)与强不变量保护原则。
public struct FeynmanMasteryStateMachine: Sendable, Equatable {
    /// 当前阶段枚举标识。
    public private(set) var currentStageKind: FeynmanStageKind
    /// 关联的不可变值上下文数据。
    public private(set) var context: FeynmanProgressContext
    /// 本次会话记录的阶段跃迁轨迹。
    public private(set) var transitionHistory: [FeynmanStageTransitionRecord]

    /// 【业务意图】：根据课程编号或已持久化进度初始化费曼掌握状态机。
    /// 【边界条件】：若持久化中的阶段不满足前置守卫条件（例如篡改记录），将自动安全回退到最高合法阶段，确保状态不变量永不被破坏。
    /// 【副作用说明】：纯值构造，无持久化 I/O。
    public init(
        lessonID: String,
        initialStage: FeynmanStageKind = .predict,
        context: FeynmanProgressContext? = nil,
        transitionHistory: [FeynmanStageTransitionRecord] = []
    ) {
        let resolvedContext = context ?? FeynmanProgressContext(lessonID: lessonID)
        let sanitizedStage = Self.sanitizeStage(initialStage, context: resolvedContext)
        self.currentStageKind = sanitizedStage
        self.context = resolvedContext
        self.transitionHistory = transitionHistory
    }

    /// 【业务意图】：从持久化的 `LessonProgressRecord` 重建受守卫保护的状态机实例。
    /// 【边界条件】：严格校验各阶段不变量，防止加载损坏数据时越级进入高级阶段。
    /// 【副作用说明】：纯内存重建。
    public init(
        record: LessonProgressRecord,
        minimumPassingClarityScore: Double
    ) {
        let rebuiltContext = FeynmanProgressContext(
            lessonID: record.lessonID,
            lockedPredictionOptionID: record.lockedPredictionOptionID,
            predictionConfidencePercent: record.predictionConfidencePercent,
            predictionWasCorrect: record.predictionWasCorrect,
            predictionCommittedAt: record.predictionCommittedAt,
            simulationPredicateSatisfied: record.simulationPredicateSatisfied,
            simulationRunCount: record.simulationRunCount,
            faultProbeResolved: record.faultProbeResolved,
            resolvedFaultID: record.resolvedFaultID,
            faultAttempts: record.faultAttempts,
            latestDiagnosticReport: record.latestDiagnosticReport,
            bestClarityScore: record.bestClarityScore,
            minimumPassingClarityScore: minimumPassingClarityScore,
            masteredAt: record.masteredAt
        )
        self.init(
            lessonID: record.lessonID,
            initialStage: record.currentStage,
            context: rebuiltContext,
            transitionHistory: []
        )
    }

    /// 【业务意图】：获取当前阶段对应的具体状态策略对象。
    /// 【边界条件】：纯基于当前阶段枚举分发，始终返回有效状态对象。
    /// 【副作用说明】：只读查询，无副作用。
    public func currentState() -> any FeynmanStageState {
        Self.makeState(for: currentStageKind)
    }

    /// 计算整体学习流程完成百分比（0.0 ~ 1.0）。
    public var progressFraction: Double {
        if currentStageKind == .mastered || context.masteredAt != nil {
            return 1.0
        }
        var score = 0.0
        if context.hasLockedPrediction { score += 0.25 }
        if context.hasVerifiedSimulation { score += 0.25 }
        if context.hasResolvedFault { score += 0.25 }
        if context.hasPassingTeachBack { score += 0.25 }
        return min(0.95, score)
    }

    /// 【业务意图】：锁定第 1 步直觉押注选项与自信度，为解锁第 2 步仿真铺平条件。
    /// 【边界条件】：若已经锁定押注则抛出 `ApsisError.stateTransitionDenied`，禁止事后修改猜想。
    /// 【副作用说明】：更新上下文中的押注选项、自信度、正确性与锁定时间。
    public mutating func lockPrediction(
        optionID: String,
        confidencePercent: Int,
        wasCorrect: Bool,
        at timestamp: Date
    ) throws {
        guard !optionID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ApsisError.predictionNotLocked(lessonID: context.lessonID)
        }
        if context.hasLockedPrediction {
            throw ApsisError.stateTransitionDenied(
                fromStage: currentStageKind.rawValue,
                attemptedStage: currentStageKind.rawValue,
                reason: "Intuition bet is already locked and cannot be altered retroactively."
            )
        }
        context.applyLockedPrediction(
            optionID: optionID,
            confidencePercent: confidencePercent,
            wasCorrect: wasCorrect,
            committedAt: timestamp
        )
    }

    /// 【业务意图】：在确认处于仿真或后续复习阶段后，记录一次仿真实验运行与目标物理谓词验证结果。
    /// 【边界条件】：若当前仍处于 `.predict` 阶段，直接抛出 `ApsisError.stateTransitionDenied`；允许增量叠加运行次数。
    /// 【副作用说明】：更新 `simulationRunCount` 与 `simulationPredicateSatisfied`。
    public mutating func recordSimulationObservation(
        predicateSatisfied: Bool,
        incrementRunCount: Int = 1
    ) throws {
        guard currentStageKind == .simulate
            || currentStageKind == .diagnoseFault
            || currentStageKind == .teachBack
            || currentStageKind == .mastered
        else {
            throw ApsisError.stateTransitionDenied(
                fromStage: currentStageKind.rawValue,
                attemptedStage: FeynmanStageKind.simulate.rawValue,
                reason: "Lock your intuition bet and advance to Live Simulation before recording simulation observations."
            )
        }
        context.applySimulationObservation(
            predicateSatisfied: predicateSatisfied,
            incrementRunCount: incrementRunCount
        )
    }

    /// 【业务意图】：在确认进入故障排查或后续阶段后，记录故障排查尝试结果并在定位正确时解锁第 4 步费曼复述。
    /// 【边界条件】：若尚未抵达 `.diagnoseFault`（如仍处于 `.predict` 或 `.simulate`），抛出 `ApsisError.stateTransitionDenied`；`resolved == false` 不授予通过标志。
    /// 【副作用说明】：更新 `faultAttempts`、`faultProbeResolved` 及 `resolvedFaultID`。
    public mutating func recordFaultDiagnosticAttempt(
        faultID: String,
        resolved: Bool
    ) throws {
        guard currentStageKind == .diagnoseFault
            || currentStageKind == .teachBack
            || currentStageKind == .mastered
        else {
            throw ApsisError.stateTransitionDenied(
                fromStage: currentStageKind.rawValue,
                attemptedStage: FeynmanStageKind.diagnoseFault.rawValue,
                reason: "Complete Live Simulation and enter Fault Autopsy before submitting fault diagnostic attempts."
            )
        }
        context.applyFaultDiagnosticAttempt(faultID: faultID, resolved: resolved)
    }

    /// 【业务意图】：在确认处于费曼复述或已掌握巩固阶段后，写入最新的清晰度评测诊断报告并刷新历史最佳得分。
    /// 【边界条件】：若尚未抵达 `.teachBack` 阶段，抛出 `ApsisError.stateTransitionDenied`；若之前已达最高分则保留较高值。
    /// 【副作用说明】：更新 `latestDiagnosticReport` 与 `bestClarityScore`。
    public mutating func recordTeachBackReport(_ report: ClarityDiagnosticReport) throws {
        guard currentStageKind == .teachBack || currentStageKind == .mastered else {
            throw ApsisError.stateTransitionDenied(
                fromStage: currentStageKind.rawValue,
                attemptedStage: FeynmanStageKind.teachBack.rawValue,
                reason: "Resolve Fault Autopsy and enter Teach-Back before recording clarity diagnostic reports."
            )
        }
        context.applyTeachBackReport(report)
    }

    /// 【业务意图】：判断当前状态下是否允许跃迁到目标阶段。
    /// 【边界条件】：纯查询校验，不改变状态机状态。
    /// 【副作用说明】：无。
    public func canTransition(to targetStage: FeynmanStageKind) -> Bool {
        if case .success = currentState().evaluateTransition(to: targetStage, context: context) {
            return true
        }
        return false
    }

    /// 【业务意图】：获取阻止跃迁到目标阶段的英文可读原因列表。
    /// 【边界条件】：允许跃迁时返回空数组。
    /// 【副作用说明】：纯查询。
    public func blockingReasons(for targetStage: FeynmanStageKind) -> [String] {
        currentState().blockingReasons(for: targetStage, context: context)
    }

    /// 【业务意图】：尝试执行受状态模式守卫约束的阶段跃迁，并在成功时记录审计轨迹与掌握时间。
    /// 【边界条件】：若守卫返回 `.failure`，状态机维持原状并抛出对应 `ApsisError`。
    /// 【副作用说明】：更新 `currentStageKind`、`masteredAt`（如首次晋升 `.mastered`）及 `transitionHistory`。
    @discardableResult
    public mutating func transition(
        to targetStage: FeynmanStageKind,
        at timestamp: Date,
        rationale: String? = nil
    ) throws -> FeynmanStageTransitionRecord {
        let activeState = currentState()
        switch activeState.evaluateTransition(to: targetStage, context: context) {
        case .success(let nextState):
            let previous = currentStageKind
            currentStageKind = nextState.stageKind
            if nextState.stageKind == .mastered {
                context.recordMasteredAtIfUnset(timestamp)
            }
            let record = FeynmanStageTransitionRecord(
                fromStage: previous,
                toStage: nextState.stageKind,
                transitionedAt: timestamp,
                rationale: rationale ?? "Verified guard requirements from \(previous.displayTitle) to \(nextState.stageKind.displayTitle)."
            )
            transitionHistory.append(record)
            return record
        case .failure(let error):
            throw error
        }
    }

    /// 【业务意图】：将当前状态机导出为可序列化的 `LessonProgressRecord`，供仓库持久化。
    /// 【边界条件】：保留用户草稿文本与当前受众设置。
    /// 【副作用说明】：纯值转换。
    public func makeProgressRecord(
        latestDraft: String,
        latestAudience: AudienceProfile,
        updatedAt: Date
    ) -> LessonProgressRecord {
        LessonProgressRecord(
            lessonID: context.lessonID,
            currentStage: currentStageKind,
            lockedPredictionOptionID: context.lockedPredictionOptionID,
            predictionConfidencePercent: context.predictionConfidencePercent,
            predictionWasCorrect: context.predictionWasCorrect,
            predictionCommittedAt: context.predictionCommittedAt,
            simulationPredicateSatisfied: context.simulationPredicateSatisfied,
            simulationRunCount: context.simulationRunCount,
            faultProbeResolved: context.faultProbeResolved,
            resolvedFaultID: context.resolvedFaultID,
            faultAttempts: context.faultAttempts,
            latestTeachBackDraft: latestDraft,
            latestAudience: latestAudience,
            latestDiagnosticReport: context.latestDiagnosticReport,
            bestClarityScore: context.bestClarityScore,
            masteredAt: context.masteredAt,
            updatedAt: updatedAt
        )
    }

    /// 【业务意图】：根据阶段枚举工厂化创建对应具体状态策略实例。
    /// 【边界条件】：完整覆盖五阶段枚举值，确保状态分发完备无遗漏。
    /// 【副作用说明】：纯工厂函数，无副作用。
    public static func makeState(for stage: FeynmanStageKind) -> any FeynmanStageState {
        switch stage {
        case .predict:
            return PredictingStageState()
        case .simulate:
            return SimulatingStageState()
        case .diagnoseFault:
            return DiagnosingFaultStageState()
        case .teachBack:
            return TeachingBackStageState()
        case .mastered:
            return MasteredStageState()
        }
    }

    private static func sanitizeStage(
        _ requested: FeynmanStageKind,
        context: FeynmanProgressContext
    ) -> FeynmanStageKind {
        switch requested {
        case .predict:
            return .predict
        case .simulate:
            return context.hasLockedPrediction ? .simulate : .predict
        case .diagnoseFault:
            if !context.hasLockedPrediction { return .predict }
            return context.hasVerifiedSimulation ? .diagnoseFault : .simulate
        case .teachBack:
            if !context.hasLockedPrediction { return .predict }
            if !context.hasVerifiedSimulation { return .simulate }
            return context.hasResolvedFault ? .teachBack : .diagnoseFault
        case .mastered:
            if !context.hasLockedPrediction { return .predict }
            if !context.hasVerifiedSimulation { return .simulate }
            if !context.hasResolvedFault { return .diagnoseFault }
            return context.hasPassingTeachBack ? .mastered : .teachBack
        }
    }
}
