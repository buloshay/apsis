import Foundation
import XCTest
@testable import Apsis

/// 【职责说明】：并发安全的值容器测试辅助 Actor，用于在 Swift 6 严格并发下捕获异步命令状态变更。
/// 【设计模式】：轻量 Actor 状态盒（Test Spy State Box）。
/// 【设计原则】：遵循单一职责原则(SRP)与零 `@unchecked Sendable` 约束。
private actor AsyncValueSpyBox<Value: Sendable> {
    private var currentValue: Value
    private var mutationTrace: [Value] = []

    /// 【业务意图】：使用初始状态构造测试状态容器。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：在 Actor 内存储初始值。
    init(_ initialValue: Value) {
        self.currentValue = initialValue
    }

    /// 【业务意图】：更新当前状态并追加变更轨迹。
    /// 【边界条件】：始终保留时间顺序历史记录。
    /// 【副作用说明】：写入 Actor 内部存储。
    func setValue(_ newValue: Value) {
        currentValue = newValue
        mutationTrace.append(newValue)
    }

    /// 【业务意图】：读取当前保存的状态值。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    func readValue() -> Value {
        currentValue
    }

    /// 【业务意图】：读取自构造以来的完整状态变更历史序列。
    /// 【边界条件】：不含初始值，仅含通过 `setValue` 写入的状态。
    /// 【副作用说明】：无。
    func readTrace() -> [Value] {
        mutationTrace
    }
}

/// 【职责说明】：验证 Apsis 核心架构基础组件（事件总线、可撤销命令栈、费曼五阶段状态机、PRNG、原子防篡改仓库与小组件桥接）的契约不变量。
/// 【设计模式】：XCTest 领域架构与持久化验证套件。
/// 【设计原则】：遵循里氏替换原则(LSP)、单一职责原则(SRP)与 Swift 6 严格并发安全规范。
final class ArchitectureAndPersistenceTests: XCTestCase {

    // MARK: - 1. DomainEventBus 订阅、分类过滤与重放测试

    /// 【业务意图】：验证 `DomainEventBus` 的分类过滤订阅、历史重放计数、单调序列号以及 `clearHistory()` 行为。
    /// 【边界条件】：采用 `FixedTestClock` 与 `finishAllSubscriptions()` 确保零异步时序竞态。
    /// 【副作用说明】：纯内存事件流验证，无外部 I/O。
    func testDomainEventBusSubscriptionFilteringAndReplayHistory() async {
        let clock = FixedTestClock(
            initialDate: Date(timeIntervalSince1970: 1_767_268_800)
        )
        let bus = DomainEventBus(clock: clock, maxHistoryCount: 16)

        await bus.publishBatch(
            [
                .orbitalBurnExecuted(
                    missionID: UUID(),
                    nodeID: UUID(),
                    deltaVMetersPerSecond: 3120.0,
                    resultingEccentricity: 0.42
                ),
                .feynmanPredictionLocked(lessonID: "ORB-01", selectedOptionID: "opt-b", confidencePercent: 75),
                .opticalTrainModified(presetName: "Doublet", surfaceCount: 4, effectiveFocalLengthMM: 600.0, strehlRatio: 0.96),
                .teachBackEvaluated(lessonID: "ORB-01", audienceRaw: "curiousTeen", clarityScore: 84.0, passed: true, wordCount: 92)
            ],
            source: "UnitTestSuite"
        )
        clock.advance(by: 1.5)
        await bus.publish(
            .feynmanSimulationPredicateVerified(lessonID: "ORB-02", moduleRaw: "keplerianOrbits"),
            source: "UnitTestSuite"
        )

        let totalAfterBatch = await bus.totalPublishedCount
        XCTAssertEqual(totalAfterBatch, 5)

        let counts = await bus.eventCountsByCategory()
        XCTAssertEqual(counts[.orbital], 1)
        XCTAssertEqual(counts[.optics], 1)
        XCTAssertEqual(counts[.feynman], 3)

        let recentTwo = await bus.recentHistory(limit: 2)
        XCTAssertEqual(recentTwo.count, 2)
        XCTAssertEqual(recentTwo[0].sequenceNumber, 4)
        XCTAssertEqual(recentTwo[1].sequenceNumber, 5)
        XCTAssertTrue(recentTwo[1].emittedAt > recentTwo[0].emittedAt)

        // 订阅仅含 `.feynman` 分类且请求重放最近 2 条历史记录
        let replayStream = await bus.subscribe(categories: [.feynman], replayRecent: 2)
        // 同步注册另一条实时仅接收 `.optics` 的订阅流
        let liveOpticsStream = await bus.subscribe(categories: [.optics], replayRecent: 0)

        await bus.publish(
            .orbitalBodySelected(
                bodyID: "mars",
                apoapsisMeters: 249_232_432_000.0,
                periapsisMeters: 206_655_215_000.0
            ),
            source: "OrbitalFacade"
        )
        await bus.publish(
            .rayTraceCompleted(wavelengthNm: 546.07, rmsSpotRadiusMicrons: 1.8, chromaticShiftMicrons: 12.0),
            source: "OpticsFacade"
        )
        await bus.publish(
            .masteryStageAdvanced(
                lessonID: "ORB-01",
                fromStageRaw: "teachBack",
                toStageRaw: "mastered",
                masteryPointsAwarded: 100
            ),
            source: "FeynmanFacade"
        )

        await bus.finishAllSubscriptions()

        var replayedFeynmanEvents: [DomainEventEnvelope] = []
        for await envelope in replayStream {
            replayedFeynmanEvents.append(envelope)
        }
        // 重放 2 条（#4 teachBackEvaluated, #5 feynmanSimulationPredicateVerified） + 实时 1 条（#8 masteryStageAdvanced）
        XCTAssertEqual(replayedFeynmanEvents.count, 3)
        XCTAssertEqual(replayedFeynmanEvents.map(\.sequenceNumber), [4, 5, 8])
        XCTAssertTrue(replayedFeynmanEvents.allSatisfy { $0.event.category == .feynman })

        var capturedOpticsEvents: [DomainEventEnvelope] = []
        for await envelope in liveOpticsStream {
            capturedOpticsEvents.append(envelope)
        }
        XCTAssertEqual(capturedOpticsEvents.count, 1)
        XCTAssertEqual(capturedOpticsEvents[0].sequenceNumber, 7)
        XCTAssertEqual(capturedOpticsEvents[0].source, "OpticsFacade")

        await bus.clearHistory()
        let emptyHistory = await bus.recentHistory(limit: 10)
        let clearedCounts = await bus.eventCountsByCategory()
        XCTAssertTrue(emptyHistory.isEmpty)
        XCTAssertTrue(clearedCounts.isEmpty)

        // 清空历史不影响单调序列号继续递进
        let nextEnvelope = await bus.publish(
            .themeChanged(preferenceRaw: "light", resolvedIsDark: false),
            source: "Settings"
        )
        XCTAssertEqual(nextEnvelope.sequenceNumber, 9)
    }

    // MARK: - 2. CommandHistoryStack 执行、撤销、重做、合并与审计日志测试

    /// 【业务意图】：验证 `CommandHistoryStack` 的命令执行、同键时间窗内合并、超时独立成帧、多层撤销/重做及审计流水记录。
    /// 【边界条件】：在 `@MainActor` 下运行，同时通过 `AsyncValueSpyBox` 保持 Strict Concurrency 零数据竞争。
    /// 【副作用说明】：写入关联测试 `DomainEventBus` 并变更 `CommandHistoryStack` 栈状态。
    @MainActor
    func testCommandHistoryStackExecuteUndoRedoCoalescingAndAuditLog() async throws {
        let clock = FixedTestClock(
            initialDate: Date(timeIntervalSince1970: 1_767_270_000)
        )
        let bus = DomainEventBus(clock: clock)
        let stack = CommandHistoryStack(
            maxDepth: 5,
            coalesceWindowSeconds: 0.85,
            clock: clock,
            eventBus: bus
        )
        let stateBox = AsyncValueSpyBox<Int>(100)

        let makeCmd: @Sendable (String, String?, Int, Int) -> ValueSnapshotCommand<Int> = { desc, key, before, after in
            ValueSnapshotCommand(
                commandDescription: desc,
                domainTag: "orbital",
                coalesceKey: key,
                beforeState: before,
                afterState: after,
                apply: { value in
                    await stateBox.setValue(value)
                }
            )
        }

        // 第 1 条独立命令：100 -> 150
        try await stack.perform(makeCmd("Set initial altitude", nil, 100, 150))
        XCTAssertEqual(stack.undoCount, 1)
        XCTAssertFalse(stack.canRedo)

        // 在 0.25s 时间窗内连续提交相同 coalesceKey 的调节命令：150 -> 200 -> 260
        clock.advance(by: 0.1)
        try await stack.perform(makeCmd("Drag eccentricity slider 1", "orbit.ecc", 150, 200))
        clock.advance(by: 0.25)
        try await stack.perform(makeCmd("Drag eccentricity slider 2", "orbit.ecc", 200, 260))

        // 应合并为一个撤销节点，起始态保留为 150，终态为 260
        XCTAssertEqual(stack.undoCount, 2)
        let currentAfterCoalesce = await stateBox.readValue()
        XCTAssertEqual(currentAfterCoalesce, 260)

        // 超出 coalesceWindowSeconds (0.85s) 后再次提交相同键，不应合并
        clock.advance(by: 1.5)
        try await stack.perform(makeCmd("Drag eccentricity slider 3", "orbit.ecc", 260, 310))
        XCTAssertEqual(stack.undoCount, 3)

        // 执行两次撤销：310 -> 260 -> 150
        try await stack.undo()
        let afterFirstUndo = await stateBox.readValue()
        XCTAssertEqual(afterFirstUndo, 260)
        XCTAssertEqual(stack.redoCount, 1)

        try await stack.undo()
        let afterSecondUndo = await stateBox.readValue()
        XCTAssertEqual(afterSecondUndo, 150)
        XCTAssertEqual(stack.undoCount, 1)
        XCTAssertEqual(stack.redoCount, 2)

        // 重做一次：150 -> 260
        try await stack.redo()
        let afterRedo = await stateBox.readValue()
        XCTAssertEqual(afterRedo, 260)
        XCTAssertEqual(stack.undoCount, 2)
        XCTAssertEqual(stack.redoCount, 1)

        // 处于有重做分支时提交新命令，必须清空重做栈
        clock.advance(by: 2.0)
        try await stack.perform(makeCmd("Commit target inclination", nil, 260, 420))
        XCTAssertEqual(stack.redoCount, 0)
        XCTAssertFalse(stack.canRedo)

        // 审计日志验证（executed -> executed -> coalesced -> executed -> undone -> undone -> redone -> executed）
        let actionKinds = stack.auditLog.map(\.actionKind)
        XCTAssertEqual(
            actionKinds,
            [.executed, .executed, .coalesced, .executed, .undone, .undone, .redone, .executed]
        )

        // 清空历史后撤销/重做必须抛出 commandHistoryEmpty
        stack.clear(reason: "Reset bench")
        XCTAssertEqual(stack.auditLog.last?.actionKind, .cleared)
        do {
            try await stack.undo()
            XCTFail("Expected ApsisError.commandHistoryEmpty when undoing an empty stack.")
        } catch let error as ApsisError {
            XCTAssertEqual(error, .commandHistoryEmpty(operation: "undo"))
        }
        do {
            try await stack.redo()
            XCTFail("Expected ApsisError.commandHistoryEmpty when redoing an empty stack.")
        } catch let error as ApsisError {
            XCTAssertEqual(error, .commandHistoryEmpty(operation: "redo"))
        }

        let busEvents = await bus.recentHistory(limit: 20)
        XCTAssertTrue(busEvents.contains { $0.event.eventName == "command_history_mutated" })
    }

    // MARK: - 3. FeynmanMasteryStateMachine 严格门禁流转测试

    /// 【业务意图】：验证 `FeynmanMasteryStateMachine` 所有阶段越级阻断守卫、失败原因诊断以及完整的 5 阶段掌握晋升路径。
    /// 【边界条件】：验证未锁预测、仿真未达标、故障未解决、清晰度不及格与持久化记录篡改自愈回退边界。
    /// 【副作用说明】：纯内存状态机流转验证。
    func testFeynmanMasteryStateMachineStrictGuardsAndValidClimb() throws {
        let baseDate = Date(timeIntervalSince1970: 1_767_268_800)
        var machine = FeynmanMasteryStateMachine(lessonID: "ORB-01")
        XCTAssertEqual(machine.currentStageKind, .predict)
        XCTAssertEqual(machine.progressFraction, 0.0, accuracy: 1e-12)
        XCTAssertFalse(machine.canTransition(to: .mastered))
        XCTAssertFalse(machine.canTransition(to: .simulate))

        // 禁止从 .predict 直接跳至 .mastered
        do {
            _ = try machine.transition(to: .mastered, at: baseDate)
            XCTFail("Expected .stateTransitionDenied from .predict to .mastered")
        } catch let error as ApsisError {
            guard case .stateTransitionDenied(let fromStage, let attemptedStage, _) = error else {
                return XCTFail("Unexpected ApsisError case: \(error)")
            }
            XCTAssertEqual(fromStage, "predict")
            XCTAssertEqual(attemptedStage, "mastered")
        }

        // 未锁定直觉押注前禁止进入 .simulate
        do {
            _ = try machine.transition(to: .simulate, at: baseDate)
            XCTFail("Expected .predictionNotLocked before locking option")
        } catch let error as ApsisError {
            XCTAssertEqual(error, .predictionNotLocked(lessonID: "ORB-01"))
        }

        // 禁止在 .predict 阶段记录仿真或排障或复述数据
        do {
            try machine.recordSimulationObservation(predicateSatisfied: true, incrementRunCount: 1)
            XCTFail("Expected .stateTransitionDenied when calling recordSimulationObservation in .predict")
        } catch let error as ApsisError {
            guard case .stateTransitionDenied(let fromStage, let attemptedStage, _) = error else {
                return XCTFail("Unexpected ApsisError case: \(error)")
            }
            XCTAssertEqual(fromStage, "predict")
            XCTAssertEqual(attemptedStage, "simulate")
        }

        // 第 1 阶段 -> 第 2 阶段：锁定预测后合法迁移至 .simulate
        try machine.lockPrediction(optionID: "opt-a", confidencePercent: 80, wasCorrect: true, at: baseDate)
        XCTAssertTrue(machine.canTransition(to: .simulate))
        _ = try machine.transition(to: .simulate, at: baseDate.addingTimeInterval(30))
        XCTAssertEqual(machine.currentStageKind, .simulate)

        // 禁止在 .simulate 阶段记录故障排障结果
        do {
            try machine.recordFaultDiagnosticAttempt(faultID: "ORB-FAULT-01", resolved: true)
            XCTFail("Expected .stateTransitionDenied when calling recordFaultDiagnosticAttempt in .simulate")
        } catch let error as ApsisError {
            guard case .stateTransitionDenied(let fromStage, let attemptedStage, _) = error else {
                return XCTFail("Unexpected ApsisError case: \(error)")
            }
            XCTAssertEqual(fromStage, "simulate")
            XCTAssertEqual(attemptedStage, "diagnoseFault")
        }

        // 禁止从 .simulate 跳过 .diagnoseFault 直接到达 .teachBack
        do {
            _ = try machine.transition(to: .teachBack, at: baseDate.addingTimeInterval(40))
            XCTFail("Expected .stateTransitionDenied from .simulate to .teachBack")
        } catch let error as ApsisError {
            guard case .stateTransitionDenied = error else {
                return XCTFail("Unexpected ApsisError case: \(error)")
            }
        }

        // 仿真谓词未满足时禁止进入 .diagnoseFault
        try machine.recordSimulationObservation(predicateSatisfied: false, incrementRunCount: 2)
        XCTAssertFalse(machine.canTransition(to: .diagnoseFault))
        do {
            _ = try machine.transition(to: .diagnoseFault, at: baseDate.addingTimeInterval(60))
            XCTFail("Expected .simulationGoalUnmet when simulation predicate is false")
        } catch let error as ApsisError {
            guard case .simulationGoalUnmet(let lessonID, _) = error else {
                return XCTFail("Unexpected ApsisError case: \(error)")
            }
            XCTAssertEqual(lessonID, "ORB-01")
        }

        // 第 2 阶段 -> 第 3 阶段：满足仿真谓词后进入 .diagnoseFault
        try machine.recordSimulationObservation(predicateSatisfied: true, incrementRunCount: 1)
        XCTAssertTrue(machine.canTransition(to: .diagnoseFault))
        _ = try machine.transition(to: .diagnoseFault, at: baseDate.addingTimeInterval(90))
        XCTAssertEqual(machine.currentStageKind, .diagnoseFault)

        // 故障尚未解决时禁止进入 .teachBack
        try machine.recordFaultDiagnosticAttempt(faultID: "ORB-FAULT-01", resolved: false)
        XCTAssertFalse(machine.canTransition(to: .teachBack))
        do {
            _ = try machine.transition(to: .teachBack, at: baseDate.addingTimeInterval(105))
            XCTFail("Expected .faultNotResolved before resolving fault challenge")
        } catch let error as ApsisError {
            XCTAssertEqual(error, .faultNotResolved(lessonID: "ORB-01"))
        }

        // 禁止在 .diagnoseFault 阶段跳过排障直接提交费曼清晰度诊断报告
        let prematureReport = ClarityDiagnosticReport(
            evaluatedAt: baseDate.addingTimeInterval(110),
            audience: .curiousTeen,
            overallClarityScore: 90.0,
            causalCompletenessScore: 90.0,
            jargonPenaltyScore: 0.0,
            circularityPenaltyScore: 0.0,
            specificityScore: 90.0,
            wordCount: 70,
            sentenceCount: 5,
            coveredConcepts: ["Gravity", "Equal Areas"],
            missingConcepts: [],
            spanFlags: [],
            socraticProbes: [],
            passed: true,
            summaryVerdict: "Premature report submission."
        )
        do {
            try machine.recordTeachBackReport(prematureReport)
            XCTFail("Expected .stateTransitionDenied when calling recordTeachBackReport in .diagnoseFault")
        } catch let error as ApsisError {
            guard case .stateTransitionDenied(let fromStage, let attemptedStage, _) = error else {
                return XCTFail("Unexpected ApsisError case: \(error)")
            }
            XCTAssertEqual(fromStage, "diagnoseFault")
            XCTAssertEqual(attemptedStage, "teachBack")
        }

        // 第 3 阶段 -> 第 4 阶段：排障成功后进入 .teachBack
        try machine.recordFaultDiagnosticAttempt(faultID: "ORB-FAULT-01", resolved: true)
        _ = try machine.transition(to: .teachBack, at: baseDate.addingTimeInterval(120))
        XCTAssertEqual(machine.currentStageKind, .teachBack)

        // 无诊断报告时禁止进入 .mastered
        XCTAssertFalse(machine.canTransition(to: .mastered))
        do {
            _ = try machine.transition(to: .mastered, at: baseDate.addingTimeInterval(130))
            XCTFail("Expected .teachBackInsufficientClarity when report is missing")
        } catch let error as ApsisError {
            guard case .teachBackInsufficientClarity(let score, _) = error else {
                return XCTFail("Unexpected ApsisError case: \(error)")
            }
            XCTAssertEqual(score, 0.0, accuracy: 1e-12)
        }

        // 诊断报告未通过阈值时同样禁止进入 .mastered
        let failingReport = ClarityDiagnosticReport(
            evaluatedAt: baseDate.addingTimeInterval(140),
            audience: .curiousTeen,
            overallClarityScore: 54.0,
            causalCompletenessScore: 58.0,
            jargonPenaltyScore: 15.0,
            circularityPenaltyScore: 0.0,
            specificityScore: 60.0,
            wordCount: 35,
            sentenceCount: 3,
            coveredConcepts: ["Gravity"],
            missingConcepts: ["Equal Areas"],
            spanFlags: [],
            socraticProbes: [],
            passed: false,
            summaryVerdict: "Needs clearer causal step."
        )
        try machine.recordTeachBackReport(failingReport)
        XCTAssertFalse(machine.canTransition(to: .mastered))
        XCTAssertFalse(machine.blockingReasons(for: .mastered).isEmpty)

        // 提交合格的费曼清晰度报告后晋升 `.mastered`
        let passingReport = ClarityDiagnosticReport(
            evaluatedAt: baseDate.addingTimeInterval(180),
            audience: .curiousTeen,
            overallClarityScore: 88.5,
            causalCompletenessScore: 92.0,
            jargonPenaltyScore: 0.0,
            circularityPenaltyScore: 0.0,
            specificityScore: 84.0,
            wordCount: 74,
            sentenceCount: 5,
            coveredConcepts: ["Gravity", "Equal Areas"],
            missingConcepts: [],
            spanFlags: [],
            socraticProbes: [],
            passed: true,
            summaryVerdict: "Clear causal explanation."
        )
        try machine.recordTeachBackReport(passingReport)
        XCTAssertTrue(machine.canTransition(to: .mastered))
        let masteryRecord = try machine.transition(
            to: .mastered,
            at: baseDate.addingTimeInterval(200),
            rationale: "Passed Feynman clarity diagnostic"
        )
        XCTAssertEqual(masteryRecord.toStage, .mastered)
        XCTAssertEqual(machine.currentStageKind, .mastered)
        XCTAssertEqual(machine.progressFraction, 1.0, accuracy: 1e-12)
        XCTAssertEqual(machine.transitionHistory.count, 4)

        // 验证持久化水合不变量清洗：
        // (a) 若存档声称 `.mastered` 却未锁定预测，应强制回退 `.predict`
        let tamperedRecord = LessonProgressRecord(
            lessonID: "ORB-01",
            currentStage: .mastered,
            lockedPredictionOptionID: nil,
            predictionConfidencePercent: 0,
            predictionWasCorrect: nil,
            predictionCommittedAt: nil,
            simulationPredicateSatisfied: true,
            simulationRunCount: 2,
            faultProbeResolved: true,
            resolvedFaultID: "ORB-FAULT-01",
            faultAttempts: 1,
            latestTeachBackDraft: "",
            latestAudience: .curiousTeen,
            latestDiagnosticReport: passingReport,
            bestClarityScore: 88.5,
            masteredAt: baseDate,
            updatedAt: baseDate
        )
        let sanitizedMachine = FeynmanMasteryStateMachine(record: tamperedRecord, minimumPassingClarityScore: 72.0)
        XCTAssertEqual(sanitizedMachine.currentStageKind, .predict)

        // (b) 即使 masteredAt 非空且前三阶段全部完成，只要 latestDiagnosticReport 为 nil，必须强制剥离 `.mastered` 并退回 `.teachBack`
        let missingReportMasteredRecord = LessonProgressRecord(
            lessonID: "ORB-01",
            currentStage: .mastered,
            lockedPredictionOptionID: "opt-a",
            predictionConfidencePercent: 85,
            predictionWasCorrect: true,
            predictionCommittedAt: baseDate,
            simulationPredicateSatisfied: true,
            simulationRunCount: 3,
            faultProbeResolved: true,
            resolvedFaultID: "ORB-FAULT-01",
            faultAttempts: 1,
            latestTeachBackDraft: "Gravity curves path inward.",
            latestAudience: .curiousTeen,
            latestDiagnosticReport: nil,
            bestClarityScore: 91.0,
            masteredAt: baseDate,
            updatedAt: baseDate
        )
        let downgradedMachine = FeynmanMasteryStateMachine(
            record: missingReportMasteredRecord,
            minimumPassingClarityScore: 72.0
        )
        XCTAssertEqual(downgradedMachine.currentStageKind, .teachBack)
    }

    // MARK: - 4. SplitMix64Generator 确定性重现与分布界限测试

    /// 【业务意图】：验证 `SplitMix64Generator` 的同源绝对可重复性、域隔离分叉、范围闭合性及拉丁超立方分层抽样性质。
    /// 【边界条件】：抽样覆盖 `[0, 1)`、`ClosedRange<Double>`、`ClosedRange<Int>` 及圆形瞳孔几何半径界限。
    /// 【副作用说明】：纯数学无状态测试。
    func testSplitMix64GeneratorDeterminismAndBounds() {
        var genA = SplitMix64Generator(domainLabel: "apsis.unit.test.rng")
        var genB = SplitMix64Generator(domainLabel: "apsis.unit.test.rng")
        var genOther = SplitMix64Generator(domainLabel: "apsis.unit.test.other")

        for _ in 0..<250 {
            let a = genA.nextUInt64()
            let b = genB.nextUInt64()
            XCTAssertEqual(a, b)
            let unit = genA.nextUnitDouble()
            _ = genB.nextUnitDouble()
            XCTAssertGreaterThanOrEqual(unit, 0.0)
            XCTAssertLessThan(unit, 1.0)
        }
        XCTAssertNotEqual(genA.nextUInt64(), genOther.nextUInt64())

        var seeded = SplitMix64Generator(seed: 0xDEAD_BEEF_CAFE_1234)
        var seededClone = SplitMix64Generator(seed: 0xDEAD_BEEF_CAFE_1234)
        var forkA1 = seeded.forked(salt: 42)
        var forkA2 = seededClone.forked(salt: 42)
        XCTAssertEqual(forkA1.nextUInt64(), forkA2.nextUInt64())
        var fork1 = seeded.forked(salt: 1)
        var fork2 = seeded.forked(salt: 2)
        XCTAssertNotEqual(fork1.nextUInt64(), fork2.nextUInt64())

        var intHistogram: Set<Int> = []
        for _ in 0..<600 {
            let d = seeded.nextDouble(in: -3.5...7.25)
            XCTAssertGreaterThanOrEqual(d, -3.5)
            XCTAssertLessThanOrEqual(d, 7.25)

            let k = seeded.nextInt(in: 2...9)
            XCTAssertGreaterThanOrEqual(k, 2)
            XCTAssertLessThanOrEqual(k, 9)
            intHistogram.insert(k)

            let pupil = seeded.nextCircularPupilOffset(apertureRadius: 12.5)
            XCTAssertLessThanOrEqual(hypot(pupil.x, pupil.y), 12.5 + 1e-12)
        }
        XCTAssertEqual(intHistogram, Set(2...9))

        // 验证拉丁超立方分层采样：10 层应在每个维度上精准覆盖 0..<10 所有分层
        let lhs = seeded.latinHypercubeSamples(dimensions: 3, strataCount: 10)
        XCTAssertEqual(lhs.count, 10)
        for dim in 0..<3 {
            let strataIndices = Set(lhs.map { min(9, Int(floor($0[dim] * 10.0))) })
            XCTAssertEqual(strataIndices, Set(0..<10))
        }

        var shuffleGenA = SplitMix64Generator(seed: 0x1234_5678_9ABC_DEF0)
        var shuffleGenB = SplitMix64Generator(seed: 0x1234_5678_9ABC_DEF0)
        let items = Array(1...20)
        XCTAssertEqual(shuffleGenA.shuffled(items), shuffleGenB.shuffled(items))
    }

    // MARK: - 5. AtomicFileObservatoryRepository 持久化、SHA-256 篡改检测与备援恢复测试

    /// 【业务意图】：验证 `AtomicFileObservatoryRepository` 全切片读写往返、SHA-256 篡改拒绝以及 `.apsis.json.bak` 自动备份恢复。
    /// 【边界条件】：隔离在临时测试目录运行，并在测试结束后自动清理目录。
    /// 【副作用说明】：在系统临时目录读写 `.apsis.json` 与 `.apsis.json.bak` 测试文件。
    func testAtomicFileRepositoryRoundTripTamperDetectionAndBackupRecovery() async throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ApsisRepoTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let clock = FixedTestClock(initialDate: Date(timeIntervalSince1970: 1_767_268_800))
        let repo = AtomicFileObservatoryRepository(storageDirectoryURL: tempDir, clock: clock)

        let settingsV1 = ObservatorySettings(
            themePreference: .light,
            defaultAudience: .backyardStargazer,
            hapticsEnabled: false,
            acousticsEnabled: true,
            preferredIntegrator: .yoshidaSymplectic4,
            preferredSkyProjection: .orthographic,
            showAdvancedTelemetryUnits: true,
            dailyRecallGoalCount: 15,
            activeSectionRoute: .opticsLab
        )
        try await repo.saveSettings(settingsV1)
        let loadedV1 = try await repo.loadSettings()
        XCTAssertEqual(loadedV1, settingsV1)

        // 二次覆盖写入创建 v1 的 .apsis.json.bak 备份
        clock.advance(by: 60)
        let settingsV2 = ObservatorySettings(
            themePreference: .dark,
            defaultAudience: .missionControlPeer,
            dailyRecallGoalCount: 32,
            activeSectionRoute: .orbitalWorkbench
        )
        try await repo.saveSettings(settingsV2)
        let loadedV2 = try await repo.loadSettings()
        XCTAssertEqual(loadedV2, settingsV2)

        // 全切片往返持久化验证
        let samplePreset = MissionCatalogPresets.allPresets[0].profile
        let workbench = OrbitalWorkbenchState(
            selectedBodyID: "earth",
            missionProfile: samplePreset,
            scrubberFraction: 0.42
        )
        let rig = CelestialRigState(observerLatitudeDeg: 51.5074, observerLongitudeDeg: -0.1278)
        let train = OpticalInstrumentPresets.buildPreset(.achromaticDoubletFraunhofer, autoFocus: false)
        let cards = Array(ApsisCurriculumCatalog.seedRecallCards(startingAt: clock.now).prefix(4))
        let sample = CalibrationSampleRecord(
            sourceIdentifier: "prediction:ORB-01",
            confidencePercent: 85,
            wasCorrect: true,
            recordedAt: clock.now
        )

        try await repo.saveOrbitalWorkbenchState(workbench)
        try await repo.saveCelestialRigState(rig)
        try await repo.saveOpticalTrain(train)
        try await repo.saveRecallCards(cards)
        try await repo.appendCalibrationSample(sample)
        try await repo.saveTeachBackDraft("Gravity curves tangential velocity inward.", lessonID: "ORB-01", audience: .curiousTeen)

        let loadedWorkbench = try await repo.loadOrbitalWorkbenchState()
        let loadedRig = try await repo.loadCelestialRigState()
        let loadedTrain = try await repo.loadOpticalTrain()
        let loadedCards = try await repo.loadRecallCards()
        let loadedSamples = try await repo.loadCalibrationSamples()
        let loadedDraft = try await repo.loadTeachBackDraft(lessonID: "ORB-01")
        let exportedData = try await repo.exportFullArchiveData()

        XCTAssertEqual(loadedWorkbench, workbench)
        XCTAssertEqual(loadedRig, rig)
        XCTAssertEqual(loadedTrain, train)
        XCTAssertEqual(loadedCards, cards)
        XCTAssertEqual(loadedSamples, [sample])
        XCTAssertEqual(loadedDraft?.draft, "Gravity curves tangential velocity inward.")
        XCTAssertEqual(loadedDraft?.audience, .curiousTeen)
        XCTAssertFalse(exportedData.isEmpty)

        // 篡改 settings.apsis.json 内容但不改写 sha256Hex，应准确检出并抛出 corruptedArchive
        let primarySettingsURL = tempDir.appendingPathComponent(ObservatoryStorageSlice.settings.fileName)
        let rawJSON = try String(contentsOf: primarySettingsURL, encoding: .utf8)
        let tamperedJSON = rawJSON.replacingOccurrences(of: "\"dailyRecallGoalCount\":32", with: "\"dailyRecallGoalCount\":99")
        XCTAssertNotEqual(rawJSON, tamperedJSON)
        try Data(tamperedJSON.utf8).write(to: primarySettingsURL, options: [.atomic])

        do {
            _ = try await repo.loadSettings()
            XCTFail("Expected ApsisError.corruptedArchive when envelope payload is tampered")
        } catch let error as ApsisError {
            guard case .corruptedArchive(let fileName, _, _) = error else {
                return XCTFail("Unexpected error case: \(error)")
            }
            XCTAssertEqual(fileName, ObservatoryStorageSlice.settings.fileName)
        }

        // 从 .apsis.json.bak 恢复备份应成功回到完好的 settingsV1
        let recovered = try await repo.recoverSliceFromBackup(.settings)
        XCTAssertTrue(recovered)
        let restoredSettings = try await repo.loadSettings()
        XCTAssertEqual(restoredSettings, settingsV1)

        // 若 .apsis.json.bak 本身被篡改，recoverSliceFromBackup 必须校验并抛出 corruptedArchive，且绝不破坏完好的主归档文件
        let intactPrimaryBytes = try Data(contentsOf: primarySettingsURL)
        let backupSettingsURL = tempDir.appendingPathComponent(ObservatoryStorageSlice.settings.backupFileName)
        let rawBackupJSON = try String(contentsOf: backupSettingsURL, encoding: .utf8)
        let tamperedBackupJSON = rawBackupJSON.replacingOccurrences(of: "\"dailyRecallGoalCount\":15", with: "\"dailyRecallGoalCount\":77")
        XCTAssertNotEqual(rawBackupJSON, tamperedBackupJSON)
        try Data(tamperedBackupJSON.utf8).write(to: backupSettingsURL, options: [.atomic])

        do {
            _ = try await repo.recoverSliceFromBackup(.settings)
            XCTFail("Expected ApsisError.corruptedArchive when .apsis.json.bak payload is tampered")
        } catch let error as ApsisError {
            guard case .corruptedArchive(let fileName, _, _) = error else {
                return XCTFail("Unexpected error case: \(error)")
            }
            XCTAssertEqual(fileName, ObservatoryStorageSlice.settings.backupFileName)
        }

        let primaryBytesAfterFailedBackupRecovery = try Data(contentsOf: primarySettingsURL)
        XCTAssertEqual(primaryBytesAfterFailedBackupRecovery, intactPrimaryBytes)
        let settingsAfterFailedBackupRecovery = try await repo.loadSettings()
        XCTAssertEqual(settingsAfterFailedBackupRecovery, settingsV1)

        try await repo.resetAllPersistedData()
        let afterResetSettings = try await repo.loadSettings()
        let afterResetCards = try await repo.loadRecallCards()
        XCTAssertNil(afterResetSettings)
        XCTAssertTrue(afterResetCards.isEmpty)
    }

    // MARK: - 6. InMemoryObservatoryRepository 里氏替换与故障注入测试

    /// 【业务意图】：验证 `InMemoryObservatoryRepository` 与 `AtomicFileObservatoryRepository` 在协议层具备完全对称的行为契约，且 `setNextOperationError` 能精确注入一次性错误。
    /// 【边界条件】：每次通过 `ObservatoryRepositoryProtocol` 抽象方法调用，验证 LSP 契约及重置语义。
    /// 【副作用说明】：纯内存仓库测试，无磁盘写入。
    func testInMemoryRepositoryLSPParityAndFaultInjection() async throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ApsisParityTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let clock = FixedTestClock(initialDate: Date(timeIntervalSince1970: 1_767_268_800))
        let memoryRepo = InMemoryObservatoryRepository(clock: clock)
        let diskRepo = AtomicFileObservatoryRepository(storageDirectoryURL: tempDir, clock: clock)

        let sampleCard = ApsisCurriculumCatalog.seedRecallCards(forLessonID: "ORB-01", startingAt: clock.now)[0]
        let progress = LessonProgressRecord(
            lessonID: "ORB-01",
            currentStage: .simulate,
            lockedPredictionOptionID: "opt-b",
            predictionConfidencePercent: 78,
            predictionWasCorrect: true,
            predictionCommittedAt: clock.now,
            simulationPredicateSatisfied: false,
            simulationRunCount: 2,
            faultProbeResolved: false,
            resolvedFaultID: nil,
            faultAttempts: 0,
            latestTeachBackDraft: "Tangential inertia tries to go straight.",
            latestAudience: .curiousTeen,
            latestDiagnosticReport: nil,
            bestClarityScore: 0.0,
            masteredAt: nil,
            updatedAt: clock.now
        )

        try await assertRepositoryParity(memoryRepo, card: sampleCard, progress: progress)
        try await assertRepositoryParity(diskRepo, card: sampleCard, progress: progress)

        // 验证相同数据在相同 Clock 下导出的全量信封 SHA-256 摘要完全一致
        let identicalSettings = ObservatorySettings(
            themePreference: .light,
            defaultAudience: .curiousTeen,
            dailyRecallGoalCount: 28,
            activeSectionRoute: .opticsLab
        )
        let identicalCalibration = CalibrationSampleRecord(
            sourceIdentifier: "prediction:ORB-01",
            confidencePercent: 78,
            wasCorrect: true,
            recordedAt: clock.now
        )
        let identicalWorkbench = OrbitalWorkbenchState(
            selectedBodyID: "earth",
            missionProfile: MissionCatalogPresets.allPresets[0].profile,
            scrubberFraction: 0.25
        )
        let identicalRig = CelestialRigState(observerLatitudeDeg: 35.0, observerLongitudeDeg: 139.0)
        let identicalTrain = OpticalInstrumentPresets.buildPreset(.achromaticDoubletFraunhofer, autoFocus: false)

        for repo in [memoryRepo as any ObservatoryRepositoryProtocol, diskRepo as any ObservatoryRepositoryProtocol] {
            try await repo.saveSettings(identicalSettings)
            try await repo.saveLessonProgress(progress)
            try await repo.upsertRecallCard(sampleCard)
            try await repo.appendCalibrationSample(identicalCalibration)
            try await repo.saveTeachBackDraft("Identical SHA256 verification draft.", lessonID: progress.lessonID, audience: .curiousTeen)
            try await repo.saveOrbitalWorkbenchState(identicalWorkbench)
            try await repo.saveCelestialRigState(identicalRig)
            try await repo.saveOpticalTrain(identicalTrain)
        }

        let memoryExportData = try await memoryRepo.exportFullArchiveData()
        let diskExportData = try await diskRepo.exportFullArchiveData()
        let archiveDecoder = JSONDecoder()
        archiveDecoder.dateDecodingStrategy = .iso8601
        archiveDecoder.nonConformingFloatDecodingStrategy = .convertFromString(
            positiveInfinity: "+Infinity",
            negativeInfinity: "-Infinity",
            nan: "NaN"
        )
        let memoryEnvelope = try archiveDecoder.decode(SealedPersistenceEnvelope<ObservatoryExportArchive>.self, from: memoryExportData)
        let diskEnvelope = try archiveDecoder.decode(SealedPersistenceEnvelope<ObservatoryExportArchive>.self, from: diskExportData)
        XCTAssertEqual(memoryEnvelope.sha256Hex.count, 64)
        XCTAssertEqual(memoryEnvelope.sha256Hex, diskEnvelope.sha256Hex)
        XCTAssertEqual(memoryEnvelope.sliceIdentifier, diskEnvelope.sliceIdentifier)
        XCTAssertEqual(memoryEnvelope.schemaVersion, diskEnvelope.schemaVersion)
        XCTAssertEqual(memoryEnvelope.payload, diskEnvelope.payload)

        // 注入一次性 IO 故障并验证消费后立即恢复正常
        let injectedError = ApsisError.persistenceWriteFailed(fileName: "settings.apsis.json", detail: "Simulated disk full")
        await memoryRepo.setNextOperationError(injectedError)
        do {
            try await memoryRepo.saveSettings(ObservatorySettings())
            XCTFail("Expected injected ApsisError.persistenceWriteFailed")
        } catch let error as ApsisError {
            XCTAssertEqual(error, injectedError)
        }

        // 故障已自动清除，后续操作恢复正常
        try await memoryRepo.saveSettings(ObservatorySettings(dailyRecallGoalCount: 24))
        let savedAfterRecovery = try await memoryRepo.loadSettings()
        XCTAssertEqual(savedAfterRecovery?.dailyRecallGoalCount, 24)
    }

    // MARK: - 7. AppGroupWidgetBridge 显式回退目录读写删往返测试

    /// 【业务意图】：验证 `AppGroupWidgetBridge` 在指定隔离 `explicitFallbackDirectoryURL` 下的同步与异步写入、读取、删除以及版本门禁拒绝。
    /// 【边界条件】：独立测试目录隔离，规避模拟器未签署 App Group 权限的干扰并在测试结束清理。
    /// 【副作用说明】：读写临时目录下的 `apsis_widget_snapshot.json`。
    func testAppGroupWidgetBridgeExplicitFallbackRoundTrip() async throws {
        let fallbackDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ApsisWidgetBridgeTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: fallbackDir, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: fallbackDir)
        }

        let bridge = AppGroupWidgetBridge(explicitFallbackDirectoryURL: fallbackDir)
        XCTAssertNil(bridge.readSnapshotSync())

        let snapshot = ApsisWidgetSnapshot(
            schemaVersion: 1,
            updatedAt: Date(timeIntervalSince1970: 1_767_268_800),
            masteredLessonsCount: 12,
            totalLessonsCount: 36,
            dueRecallCount: 7,
            studyStreakDays: 9,
            averageClarityScore: 86.4,
            calibrationAccuracyPercent: 91,
            nextReviewLessonTitle: "Oberth Effect & Deep Wells",
            nextReviewDueAt: Date(timeIntervalSince1970: 1_767_275_000),
            dailyChallenge: WidgetDailyChallenge(
                id: "MAN-04",
                moduleTitle: "Spaceflight & Maneuvers",
                promptTitle: "Why does burning at lowest periapsis yield more orbital energy?",
                feynmanHook: "Power equals force times speed, so deep speed multiplies burn work.",
                deepLinkURLString: "apsis://feynman/MAN-04"
            ),
            activeThemePreferenceRaw: "light"
        )

        // 同步写/读/删往返
        try bridge.writeSnapshotSync(snapshot)
        let syncLoaded = bridge.readSnapshotSync()
        XCTAssertEqual(syncLoaded, snapshot)
        XCTAssertEqual(syncLoaded?.masteryProgressFraction ?? 0.0, 12.0 / 36.0, accuracy: 1e-12)

        try bridge.deleteSnapshotSync()
        XCTAssertNil(bridge.readSnapshotSync())

        // 异步 publish / load / clear 往返
        try await bridge.publishSnapshot(snapshot)
        let asyncLoaded = await bridge.loadPublishedSnapshot()
        XCTAssertEqual(asyncLoaded, snapshot)

        try await bridge.clearPublishedSnapshot()
        let asyncAfterClear = await bridge.loadPublishedSnapshot()
        XCTAssertNil(asyncAfterClear)

        // 拒绝超出当前支持版本的快照
        let futureSnapshot = ApsisWidgetSnapshot(
            schemaVersion: 2,
            masteredLessonsCount: 1,
            totalLessonsCount: 36,
            dueRecallCount: 0,
            studyStreakDays: 1,
            averageClarityScore: 80.0,
            calibrationAccuracyPercent: 80,
            nextReviewLessonTitle: "Kepler",
            dailyChallenge: .placeholder
        )
        do {
            try bridge.writeSnapshotSync(futureSnapshot)
            XCTFail("Expected WidgetBridgeError.unsupportedSchemaVersion")
        } catch let error as WidgetBridgeError {
            XCTAssertEqual(error, .unsupportedSchemaVersion(found: 2, supported: 1))
        }
    }

    // MARK: - 8. 双主题 WCAG AA 可访问性对比度全量审计测试

    /// 【业务意图】：验证 `ApsisTheme.midnight` 与 `ApsisTheme.ivory` 全部前景色与多级表面及强调按钮反色墨水的对比度全量通过 WCAG >= 4.5:1 门槛。
    /// 【边界条件】：遍历两套主题调色板的 `auditReadableContrast()` 全部条目，逐条断言 `isCompliant == true`。
    /// 【副作用说明】：纯只读令牌对比度核查。
    func testDoubleThemeContrastAuditWCAGCompliance() {
        let midnight = ApsisTheme.midnight
        let ivory = ApsisTheme.ivory

        XCTAssertTrue(midnight.isDark)
        XCTAssertFalse(ivory.isDark)

        let midnightEntries = midnight.colors.auditReadableContrast()
        let ivoryEntries = ivory.colors.auditReadableContrast()

        XCTAssertFalse(midnightEntries.isEmpty)
        XCTAssertEqual(midnightEntries.count, ivoryEntries.count)

        for entry in midnightEntries {
            XCTAssertGreaterThanOrEqual(entry.requiredRatio, 4.5)
            XCTAssertTrue(
                entry.isCompliant,
                "Midnight theme contrast failure on \(entry.id): \(entry.contrastRatio) < \(entry.requiredRatio)"
            )
        }

        for entry in ivoryEntries {
            XCTAssertGreaterThanOrEqual(entry.requiredRatio, 4.5)
            XCTAssertTrue(
                entry.isCompliant,
                "Ivory theme contrast failure on \(entry.id): \(entry.contrastRatio) < \(entry.requiredRatio)"
            )
        }
    }

    // MARK: - 9. 复习门面并发串行化、空课表首播与掌握阶段提交原子性测试

    /// 【业务意图】：验证 `ObservatoryRecallFacade` 在空参数 `loadRecallDashboard()` 下会播种起步卡组，并发 `submitReview` 与 `syncRecallDeck` 不会覆盖已提交复习结果，且 `FeynmanCoachingFacade.advanceStage` 在小组件同步失败时不产生状态撕裂。
    /// 【边界条件】：注入必定抛出异常的 `FailingWidgetSnapshotStub`，核查提交后阶段与持久化仓库保持一致且携带 `postCommitSyncWarning`。
    /// 【副作用说明】：纯内存仓库与隔离测试替身。
    func testRecallFacadeDefaultSeedingConcurrentSerializationAndMasteryNonSplitCommit() async throws {
        let clock = FixedTestClock(initialDate: Date(timeIntervalSince1970: 1_767_268_800))
        let repo = InMemoryObservatoryRepository(clock: clock)
        let bus = DomainEventBus(clock: clock)
        let tactile = SilentNoOpTactileEngine()
        let audio = SilentNoOpAcousticSynth()
        let failingWidget = FailingWidgetSnapshotStub()

        let recallFacade = ObservatoryRecallFacade(
            repository: repo,
            eventBus: bus,
            widgetSync: failingWidget,
            tactileEngine: tactile,
            acousticSynth: audio,
            clock: clock
        )
        // 默认空参数加载应自动播种每个模块首节起步卡组（6 课 × 3 卡 = 18 卡）
        let initialDashboard = try await recallFacade.loadRecallDashboard()
        XCTAssertFalse(initialDashboard.allCards.isEmpty)
        let targetCard = try XCTUnwrap(initialDashboard.allCards.first?.card)

        let workingDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ApsisRecallConcurrent-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: workingDir, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: workingDir)
        }
        let workingWidget = AppGroupWidgetBridge(explicitFallbackDirectoryURL: workingDir)
        let safeRecallFacade = ObservatoryRecallFacade(
            repository: repo,
            eventBus: bus,
            widgetSync: workingWidget,
            tactileEngine: tactile,
            acousticSynth: audio,
            clock: clock
        )

        // 并发发起复习评分与全量同步，验证 Actor 串行锁防止旧快照覆写最新复习记录
        async let reviewTask = safeRecallFacade.submitReview(
            cardID: targetCard.id,
            grade: .good,
            confidencePercent: 85
        )
        async let syncTask = safeRecallFacade.syncRecallDeck(
            with: ApsisCurriculumCatalog.allLessons,
            includeAllLessons: true
        )
        let (outcome, _) = try await (reviewTask, syncTask)

        let reloadedCards = try await repo.loadRecallCards()
        let persistedTarget = try XCTUnwrap(reloadedCards.first(where: { $0.id == targetCard.id }))
        XCTAssertEqual(persistedTarget.repetitions, outcome.updatedCard.repetitions)
        XCTAssertEqual(persistedTarget.stabilityDays, outcome.updatedCard.stabilityDays, accuracy: 1e-9)
        XCTAssertEqual(persistedTarget.dueDate, outcome.updatedCard.dueDate)

        // 检验 FeynmanCoachingFacade.advanceStage(..., to: .mastered) 在小组件同步抛错时不撕裂持久化与会话阶段
        let coachingFacade = FeynmanCoachingFacade(
            repository: repo,
            eventBus: bus,
            widgetSync: failingWidget,
            tactileEngine: tactile,
            acousticSynth: audio,
            clock: clock
        )
        let lesson = try XCTUnwrap(ApsisCurriculumCatalog.lesson(id: "ORB-01"))
        let winningOption = try XCTUnwrap(lesson.intuitionBet.options.first(where: { $0.isCorrectHypothesis }))
        _ = try await coachingFacade.commitIntuitionBet(for: lesson, optionID: winningOption.id, confidencePercent: 85)
        _ = try await coachingFacade.advanceStage(for: lesson, to: .simulate)
        _ = try await coachingFacade.recordSimulationProgress(for: lesson, predicateSatisfied: true, incrementRunCount: 1)
        _ = try await coachingFacade.advanceStage(for: lesson, to: .diagnoseFault)
        _ = try await coachingFacade.submitFaultDiagnosis(
            for: lesson,
            selectedFixIndex: lesson.faultChallenge.correctFixIndex,
            elapsedSeconds: 10.0
        )
        _ = try await coachingFacade.advanceStage(for: lesson, to: .teachBack)
        let evalOutcome = try await coachingFacade.evaluateTeachBack(
            explanation: lesson.rubric.modelMasterAnswer,
            for: lesson,
            audience: lesson.defaultAudience
        )
        XCTAssertTrue(evalOutcome.report.passed)

        let masteredSnapshot = try await coachingFacade.advanceStage(for: lesson, to: .mastered)
        XCTAssertEqual(masteredSnapshot.currentStage, .mastered)
        XCTAssertNotNil(masteredSnapshot.postCommitSyncWarning)

        let reloadedSession = try await coachingFacade.loadSession(for: lesson)
        XCTAssertEqual(reloadedSession.currentStage, .mastered)
    }

    // MARK: - 私有协议对称性校验辅助方法

    /// 【业务意图】：使用相同协议契约验证不同 `ObservatoryRepositoryProtocol` 实现的里氏替换等价性。
    /// 【边界条件】：执行写入、更新、读取、导出与清空全闭环。
    /// 【副作用说明】：写入并清空传入仓库内的状态。
    private func assertRepositoryParity(
        _ repository: any ObservatoryRepositoryProtocol,
        card: RecallCard,
        progress: LessonProgressRecord
    ) async throws {
        try await repository.saveLessonProgress(progress)
        let loadedProgress = try await repository.loadLessonProgress(lessonID: progress.lessonID)
        XCTAssertEqual(loadedProgress, progress)

        var updatedCard = card
        updatedCard.repetitions = 3
        updatedCard.stabilityDays = 14.5
        try await repository.upsertRecallCard(updatedCard)
        let cards = try await repository.loadRecallCards()
        XCTAssertEqual(cards, [updatedCard])

        try await repository.saveTeachBackDraft("Draft parity body", lessonID: progress.lessonID, audience: .missionControlPeer)
        let draftPair = try await repository.loadTeachBackDraft(lessonID: progress.lessonID)
        XCTAssertEqual(draftPair?.draft, "Draft parity body")
        XCTAssertEqual(draftPair?.audience, .missionControlPeer)

        let archiveData = try await repository.exportFullArchiveData()
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.nonConformingFloatDecodingStrategy = .convertFromString(
            positiveInfinity: "+Infinity",
            negativeInfinity: "-Infinity",
            nan: "NaN"
        )
        let decodedEnvelope = try decoder.decode(SealedPersistenceEnvelope<ObservatoryExportArchive>.self, from: archiveData)
        XCTAssertEqual(decodedEnvelope.payload.lessonProgress[progress.lessonID], progress)
        XCTAssertEqual(decodedEnvelope.payload.recallCards, [updatedCard])

        try await repository.resetAllPersistedData()
        let emptiedProgress = try await repository.loadAllLessonProgress()
        XCTAssertTrue(emptiedProgress.isEmpty)
    }
}

/// 【职责说明】：模拟小组件快照写入失败的测试替身，用于验证状态机推进提交后不发生状态撕裂。
/// 【设计模式】：故障注入测试替身（Fault-Injecting Test Stub）。
/// 【设计原则】：遵循里氏替换原则(LSP)与 Swift 6 `Sendable` 并发规范。
private struct FailingWidgetSnapshotStub: WidgetSnapshotSyncing {
    /// 【业务意图】：模拟写入共享小组件存储失败。
    /// 【边界条件】：始终抛出持久化写入错误。
    /// 【副作用说明】：无。
    func publishSnapshot(_ snapshot: ApsisWidgetSnapshot) async throws {
        throw ApsisError.persistenceWriteFailed(fileName: "apsis_widget_snapshot.json", detail: "Simulated widget container failure")
    }

    /// 【业务意图】：模拟不存在已发布快照。
    /// 【边界条件】：固定返回 `nil`。
    /// 【副作用说明】：无。
    func loadPublishedSnapshot() async -> ApsisWidgetSnapshot? {
        nil
    }

    /// 【业务意图】：空实现清理已发布快照。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    func clearPublishedSnapshot() async throws {}

    /// 【业务意图】：空实现小组件时间线刷新。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    func reloadWidgetTimelines() async {}
}
