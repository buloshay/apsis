import Foundation

/// 【职责说明】：向费曼教练工作台视图模型提供单节课程当前 5 阶段状态、门禁阻断原因与进展百分比的纯净快照。
/// 【设计模式】：门面只读快照值对象（Facade Session DTO）。
/// 【设计原则】：遵循迪米特法则(LoD)与单一职责原则(SRP)，使表现层无需穿透访问原始状态机或持久化仓库。
public struct FeynmanLessonSessionSnapshot: Sendable, Equatable {
    /// 课程唯一编号。
    public let lessonID: String
    /// 当前阶段枚举标识。
    public let currentStage: FeynmanStageKind
    /// 面向界面展示的英文阶段主标题。
    public let stageTitle: String
    /// 当前阶段的英文任务目标指引。
    public let objectiveSummary: String
    /// 当前状态拓扑允许流转的目标阶段集合。
    public let allowedTransitions: [FeynmanStageKind]
    /// 综合完成进度百分比（`0.0 ~ 1.0`）。
    public let progressFraction: Double
    /// 对应持久化进度备忘录完整副本。
    public let progressRecord: LessonProgressRecord
    /// 通往下一推荐阶段尚存在的英文门禁阻塞原因列表（为空即代表可立即解锁推进）。
    public let blockingReasonsForNextStage: [String]
    /// 指示下一推荐阶段门禁是否已全部放行。
    public let canAdvanceToNextStage: Bool
    /// 按五步教学主线推荐的下一阶段枚举（已达 `.mastered` 时为 `nil`）。
    public let nextRecommendedStage: FeynmanStageKind?
    /// 已持久化提交阶段后若桌面小组件同步失败，携带可展示给用户的英文降级提示；正常为 `nil`。
    public let postCommitSyncWarning: String?

    /// 【业务意图】：构建费曼工作坊单课会话快照。
    /// 【边界条件】：进度比率钳制到 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        lessonID: String,
        currentStage: FeynmanStageKind,
        stageTitle: String,
        objectiveSummary: String,
        allowedTransitions: [FeynmanStageKind],
        progressFraction: Double,
        progressRecord: LessonProgressRecord,
        blockingReasonsForNextStage: [String],
        canAdvanceToNextStage: Bool,
        nextRecommendedStage: FeynmanStageKind?,
        postCommitSyncWarning: String? = nil
    ) {
        self.lessonID = lessonID
        self.currentStage = currentStage
        self.stageTitle = stageTitle
        self.objectiveSummary = objectiveSummary
        self.allowedTransitions = allowedTransitions
        self.progressFraction = min(1.0, max(0.0, progressFraction))
        self.progressRecord = progressRecord
        self.blockingReasonsForNextStage = blockingReasonsForNextStage
        self.canAdvanceToNextStage = canAdvanceToNextStage
        self.nextRecommendedStage = nextRecommendedStage
        self.postCommitSyncWarning = postCommitSyncWarning
    }
}

/// 【职责说明】：封装第 3 阶段故障验尸挑战的提交判别结果、累计尝试次数、解析文本与最新会话状态。
/// 【设计模式】：门面结果数据传输对象（Outcome DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FaultDiagnosisOutcome: Sendable, Equatable {
    /// 选择的修复动作是否准确命中根本物理原因。
    public let isCorrect: Bool
    /// 用户本次选中的候选修复动作索引（0 基）。
    public let selectedFixIndex: Int
    /// 该课程累计排障尝试次数。
    public let attempts: Int
    /// 面向 UI 即时反馈条的纯英文提示信息。
    public let feedbackMessage: String
    /// 仅在排障成功时展示的深度物理解析（失败时为 `nil` 以防剧透）。
    public let postMortemExplanation: String?
    /// 排障后更新的完整学习会话快照。
    public let session: FeynmanLessonSessionSnapshot

    /// 【业务意图】：构建故障诊断提交结果载体。
    /// 【边界条件】：尝试次数至少为 `1`。
    /// 【副作用说明】：无。
    public init(
        isCorrect: Bool,
        selectedFixIndex: Int,
        attempts: Int,
        feedbackMessage: String,
        postMortemExplanation: String?,
        session: FeynmanLessonSessionSnapshot
    ) {
        self.isCorrect = isCorrect
        self.selectedFixIndex = selectedFixIndex
        self.attempts = max(1, attempts)
        self.feedbackMessage = feedbackMessage
        self.postMortemExplanation = postMortemExplanation
        self.session = session
    }
}

/// 【职责说明】：聚合第 4 阶段费曼复述评测报告、与黄金示范答案的词级 LCS 差分以及最新会话状态。
/// 【设计模式】：门面复合结果对象（Composite Outcome DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public struct TeachBackEvaluationOutcome: Sendable, Equatable {
    /// 离线确定性清晰度诊断报告。
    public let report: ClarityDiagnosticReport
    /// 学生草稿与课程黄金示范之间的词级 LCS 差分片段序列。
    public let wordDiffSegments: [WordDiffSegment]
    /// 评测并持久化后的最新学习会话快照。
    public let session: FeynmanLessonSessionSnapshot

    /// 【业务意图】：构建费曼复述评测与对照输出对象。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        report: ClarityDiagnosticReport,
        wordDiffSegments: [WordDiffSegment],
        session: FeynmanLessonSessionSnapshot
    ) {
        self.report = report
        self.wordDiffSegments = wordDiffSegments
        self.session = session
    }
}

/// 【职责说明】：提供跨门面共用的学习连续打卡计算与桌面小组件快照组装能力，消除重复装配逻辑。
/// 【设计模式】：共享领域装配器（Shared Snapshot Assembler）。
/// 【设计原则】：遵循单一职责原则(SRP)与代码零重复原则。
public struct ObservatorySnapshotAssembler: Sendable {
    private static let gregorianUTC: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return cal
    }()

    /// 【业务意图】：初始化快照装配器。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：依据历史复习与掌握时间戳计算截至参考日期的连续学习天数（UTC 公历日边界）。
    /// 【边界条件】：若今天与昨天均没有任何学习记录，则连续天数为 `0`；同一天多次操作仅计 1 天。
    /// 【副作用说明】：纯函数。
    public func computeStudyStreakDays(fromDates dates: [Date], referenceDate: Date) -> Int {
        guard !dates.isEmpty else { return 0 }
        let cal = Self.gregorianUTC
        let daySet = Set(dates.map { cal.startOfDay(for: $0) })
        let todayStart = cal.startOfDay(for: referenceDate)

        guard let yesterdayStart = cal.date(byAdding: .day, value: -1, to: todayStart) else {
            return daySet.contains(todayStart) ? 1 : 0
        }

        var cursor: Date
        if daySet.contains(todayStart) {
            cursor = todayStart
        } else if daySet.contains(yesterdayStart) {
            cursor = yesterdayStart
        } else {
            return 0
        }

        var streak = 0
        while daySet.contains(cursor) {
            streak += 1
            guard let previousDay = cal.date(byAdding: .day, value: -1, to: cursor) else {
                break
            }
            cursor = previousDay
        }
        return streak
    }

    /// 【业务意图】：汇总课程进度、FSRS 复习队列、元认知校准精度及主题偏好，组装 `ApsisWidgetSnapshot`。
    /// 【边界条件】：课程列表为空时自动回退至 `WidgetDailyChallenge.placeholder` 并保留准确计数值。
    /// 【副作用说明】：纯函数，无 I/O。
    public func buildWidgetSnapshot(
        lessons: [FeynmanLesson],
        progressByID: [String: LessonProgressRecord],
        cards: [RecallCard],
        calibrationReport: CalibrationAnalysisReport,
        settings: ObservatorySettings?,
        referenceDate: Date
    ) -> ApsisWidgetSnapshot {
        let totalLessons = max(36, lessons.count)
        let masteredRecords = progressByID.values.filter { $0.currentStage == .mastered || $0.masteredAt != nil }
        let masteredIDs = Set(masteredRecords.map(\.lessonID))
        let masteredCount = masteredRecords.count

        let scoredRecords = progressByID.values.filter { $0.bestClarityScore > 0.0 }
        let averageClarity: Double = scoredRecords.isEmpty
            ? 0.0
            : scoredRecords.reduce(0.0) { $0 + $1.bestClarityScore } / Double(scoredRecords.count)

        let dueCards = cards
            .filter { $0.dueDate <= referenceDate }
            .sorted { $0.dueDate < $1.dueDate }
        let nextCard = dueCards.first ?? cards.sorted(by: { $0.dueDate < $1.dueDate }).first

        let lessonTitleLookup = Dictionary(uniqueKeysWithValues: lessons.map { ($0.id, $0.title) })
        let nextReviewTitle: String
        if let nextCard {
            nextReviewTitle = lessonTitleLookup[nextCard.lessonID] ?? nextCard.lessonID
        } else if let nextUnmastered = lessons.first(where: { !masteredIDs.contains($0.id) }) {
            nextReviewTitle = nextUnmastered.title
        } else {
            nextReviewTitle = "All Observatory Concepts Current"
        }

        let challengeLesson = lessons.first(where: { !masteredIDs.contains($0.id) }) ?? lessons.first
        let dailyChallenge: WidgetDailyChallenge
        if let lesson = challengeLesson {
            dailyChallenge = WidgetDailyChallenge(
                id: lesson.id,
                moduleTitle: lesson.module.title,
                promptTitle: lesson.coreQuestion,
                feynmanHook: lesson.feynmanHook,
                deepLinkURLString: "apsis://feynman/\(lesson.id)"
            )
        } else {
            dailyChallenge = .placeholder
        }

        var activityDates: [Date] = []
        activityDates.reserveCapacity(progressByID.count + cards.count)
        for record in progressByID.values {
            if let commit = record.predictionCommittedAt { activityDates.append(commit) }
            if let mastered = record.masteredAt { activityDates.append(mastered) }
            if record.bestClarityScore > 0 { activityDates.append(record.updatedAt) }
        }
        for card in cards {
            if let reviewedAt = card.lastReviewedAt {
                activityDates.append(reviewedAt)
            }
        }
        let streakDays = computeStudyStreakDays(fromDates: activityDates, referenceDate: referenceDate)

        return ApsisWidgetSnapshot(
            schemaVersion: 1,
            updatedAt: referenceDate,
            masteredLessonsCount: masteredCount,
            totalLessonsCount: totalLessons,
            dueRecallCount: dueCards.count,
            studyStreakDays: streakDays,
            averageClarityScore: averageClarity,
            calibrationAccuracyPercent: calibrationReport.hasSamples ? calibrationReport.calibrationAccuracyPercent : 0,
            nextReviewLessonTitle: nextReviewTitle,
            nextReviewDueAt: nextCard?.dueDate,
            dailyChallenge: dailyChallenge,
            activeThemePreferenceRaw: (settings?.themePreference ?? .dark).rawValue
        )
    }

    /// 【业务意图】：从仓库加载全量状态并装配、推送且广播最新桌面小组件快照，消除各门面重复同步逻辑。
    /// 【边界条件】：透传小组件或持久化存储异常。
    /// 【副作用说明】：更新共享小组件快照并在领域事件总线广播 `.widgetSnapshotSynced`。
    public func syncAndPublishSnapshot(
        lessons: [FeynmanLesson],
        repository: any ObservatoryRepositoryProtocol,
        calibrationAnalyzer: MetacognitiveCalibrationAnalyzer,
        widgetSync: any WidgetSnapshotSyncing,
        eventBus: DomainEventBus,
        source: String,
        referenceDate: Date
    ) async throws -> ApsisWidgetSnapshot {
        let progressMap = try await repository.loadAllLessonProgress()
        let cards = try await repository.loadRecallCards()
        let samples = try await repository.loadCalibrationSamples()
        let settings = try await repository.loadSettings()
        let calibrationReport = calibrationAnalyzer.analyze(samples)

        let snapshot = buildWidgetSnapshot(
            lessons: lessons,
            progressByID: progressMap,
            cards: cards,
            calibrationReport: calibrationReport,
            settings: settings,
            referenceDate: referenceDate
        )
        try await widgetSync.publishSnapshot(snapshot)
        await eventBus.publish(
            .widgetSnapshotSynced(
                masteredCount: snapshot.masteredLessonsCount,
                dueRecallCount: snapshot.dueRecallCount,
                streakDays: snapshot.studyStreakDays
            ),
            source: source
        )
        return snapshot
    }
}

/// 【职责说明】：费曼教学工作坊领域外观（Facade），统一编排五阶段状态机流转、直觉押注校准采集、仿真认证、故障验尸、清晰度评测、差分对比、持久化及小组件同步。
/// 【设计模式】：外观模式（Facade）+ 状态机托管 + 观察者事件发布。
/// 【设计原则】：遵循迪米特法则(LoD)、依赖倒置原则(DIP)、单一职责原则(SRP)与 Swift 6 Actor 零数据竞争规范。
public actor FeynmanCoachingFacade {
    private let repository: any ObservatoryRepositoryProtocol
    private let clarityEvaluator: any FeynmanClarityEvaluating
    private let wordDiffEngine: WordDiffEngine
    private let calibrationAnalyzer: MetacognitiveCalibrationAnalyzer
    private let snapshotAssembler: ObservatorySnapshotAssembler
    private let tokenizer: OfflineMorphologyAndTokenizer
    private let lexicon: AstronomyOpticsJargonLexicon
    private let rubricRegistry: AudienceRubricRegistry
    private let eventBus: DomainEventBus
    private let widgetSync: any WidgetSnapshotSyncing
    private let tactileEngine: any TactileEngineProtocol
    private let acousticSynth: any AcousticSynthProtocol
    private let clock: any ClockProtocol

    private var stateMachinesByLessonID: [String: FeynmanMasteryStateMachine] = [:]
    private var draftCacheByLessonID: [String: (draft: String, audience: AudienceProfile)] = [:]
    private var activeLessonMutations: Set<String> = []
    private var lessonMutationWaiters: [String: [CheckedContinuation<Void, Never>]] = [:]

    /// 【业务意图】：构建受依赖倒置原则保护的费曼教学门面实例。
    /// 【边界条件】：核心仓库、分词器、术语库、受众策略、事件总线、感官引擎、小组件桥接与时钟均可替换为测试替身。
    /// 【副作用说明】：纯依赖注入初始化。
    public init(
        repository: any ObservatoryRepositoryProtocol,
        clarityEvaluator: any FeynmanClarityEvaluating = FeynmanClarityDiagnosticEngine(),
        wordDiffEngine: WordDiffEngine = WordDiffEngine(),
        calibrationAnalyzer: MetacognitiveCalibrationAnalyzer = MetacognitiveCalibrationAnalyzer(),
        snapshotAssembler: ObservatorySnapshotAssembler = ObservatorySnapshotAssembler(),
        tokenizer: OfflineMorphologyAndTokenizer = .shared,
        lexicon: AstronomyOpticsJargonLexicon = .shared,
        rubricRegistry: AudienceRubricRegistry = .shared,
        eventBus: DomainEventBus,
        widgetSync: any WidgetSnapshotSyncing,
        tactileEngine: any TactileEngineProtocol,
        acousticSynth: any AcousticSynthProtocol,
        clock: any ClockProtocol = SystemClock()
    ) {
        self.repository = repository
        self.clarityEvaluator = clarityEvaluator
        self.wordDiffEngine = wordDiffEngine
        self.calibrationAnalyzer = calibrationAnalyzer
        self.snapshotAssembler = snapshotAssembler
        self.tokenizer = tokenizer
        self.lexicon = lexicon
        self.rubricRegistry = rubricRegistry
        self.eventBus = eventBus
        self.widgetSync = widgetSync
        self.tactileEngine = tactileEngine
        self.acousticSynth = acousticSynth
        self.clock = clock
    }

    /// 【业务意图】：加载或水合指定课程的 5 阶段学习状态机、最新草稿及阻断检查清单。
    /// 【边界条件】：若持久化记录与草稿存储存在，会合并最新草稿并在状态机重建时强制执行不变量清洗。
    /// 【副作用说明】：可能读取仓库并缓存状态机到内存字典。
    public func loadSession(for lesson: FeynmanLesson) async throws -> FeynmanLessonSessionSnapshot {
        try await withSerializedLessonMutation(lessonID: lesson.id) {
            let machine = try await hydrateMachine(for: lesson)
            let draftTuple = try await resolveLatestDraft(for: lesson, defaultAudience: lesson.defaultAudience)
            return makeSessionSnapshot(machine: machine, draft: draftTuple.draft, audience: draftTuple.audience)
        }
    }

    /// 【业务意图】：读取所有课程的持久化学习进度映射表，供 Atlas 课程地图汇总进度环与状态徽章。
    /// 【边界条件】：尚未开始的课程不包含在字典中。
    /// 【副作用说明】：只读仓库查询。
    public func loadAllLessonProgress() async throws -> [String: LessonProgressRecord] {
        try await repository.loadAllLessonProgress()
    }

    /// 【业务意图】：在第 1 阶段锁定学习者的直觉押注选项与自信度百分比，同时追加一条元认知校准统计样本。
    /// 【边界条件】：若选项不存在或押注已经锁定，抛出 `ApsisError` 防止事后篡改猜想。
    /// 【副作用说明】：持久化进度记录与校准样本，发布领域事件并触发确认触觉与声学提示。
    public func commitIntuitionBet(
        for lesson: FeynmanLesson,
        optionID: String,
        confidencePercent: Int
    ) async throws -> FeynmanLessonSessionSnapshot {
        guard let selectedOption = lesson.intuitionBet.options.first(where: { $0.id == optionID }) else {
            throw ApsisError.predictionNotLocked(lessonID: lesson.id)
        }

        return try await withSerializedLessonMutation(lessonID: lesson.id) {
            let now = clock.now
            var machine = try await hydrateMachine(for: lesson)
            let clampedConfidence = min(100, max(0, confidencePercent))

            try machine.lockPrediction(
                optionID: selectedOption.id,
                confidencePercent: clampedConfidence,
                wasCorrect: selectedOption.isCorrectHypothesis,
                at: now
            )

            let calibrationSample = CalibrationSampleRecord(
                sourceIdentifier: "prediction:\(lesson.id)",
                confidencePercent: clampedConfidence,
                wasCorrect: selectedOption.isCorrectHypothesis,
                recordedAt: now
            )
            let draftTuple = try await resolveLatestDraft(for: lesson, defaultAudience: lesson.defaultAudience)
            let record = machine.makeProgressRecord(
                latestDraft: draftTuple.draft,
                latestAudience: draftTuple.audience,
                updatedAt: now
            )
            // 先完成校准样本与进度盘持久化，全部成功后才提交内存缓存，避免半成功状态污染
            try await repository.appendCalibrationSample(calibrationSample)
            try await repository.saveLessonProgress(record)
            stateMachinesByLessonID[lesson.id] = machine

            await eventBus.publish(
                .feynmanPredictionLocked(
                    lessonID: lesson.id,
                    selectedOptionID: selectedOption.id,
                    confidencePercent: clampedConfidence
                ),
                source: "FeynmanCoachingFacade"
            )
            try await triggerSensoryFeedback(
                tactile: .predicateLockConfirm,
                tactileIntensity: 0.78,
                acoustic: .caliperTick,
                frequencyHz: 680.0,
                amplitude: 0.42
            )

            return makeSessionSnapshot(machine: machine, draft: draftTuple.draft, audience: draftTuple.audience)
        }
    }

    /// 【业务意图】：记录第 2 阶段实时仿真工作台的参数探索次数与量化谓词验证通过状态。
    /// 【边界条件】：若尚未进入第 2 阶段（前置条件未解锁），状态机守卫抛出 `ApsisError`；一旦谓词首次达标即广播验证事件及感官确认；未达标时仅累加探索次数。
    /// 【副作用说明】：持久化最新 `LessonProgressRecord`，首次达标时发布领域事件。
    public func recordSimulationProgress(
        for lesson: FeynmanLesson,
        predicateSatisfied: Bool,
        incrementRunCount: Int = 1
    ) async throws -> FeynmanLessonSessionSnapshot {
        try await withSerializedLessonMutation(lessonID: lesson.id) {
            let now = clock.now
            var machine = try await hydrateMachine(for: lesson)
            let wasAlreadyVerified = machine.context.hasVerifiedSimulation

            try machine.recordSimulationObservation(
                predicateSatisfied: predicateSatisfied,
                incrementRunCount: incrementRunCount
            )
            let (draftTuple, _) = try await persistUpdatedMachine(machine, for: lesson, at: now)

            if !wasAlreadyVerified && machine.context.hasVerifiedSimulation {
                await eventBus.publish(
                    .feynmanSimulationPredicateVerified(
                        lessonID: lesson.id,
                        moduleRaw: lesson.module.rawValue
                    ),
                    source: "FeynmanCoachingFacade"
                )
                try await triggerSensoryFeedback(
                    tactile: .predicateLockConfirm,
                    tactileIntensity: 0.85,
                    acoustic: .focusHarmonic,
                    frequencyHz: 523.25,
                    amplitude: 0.48
                )
            }

            return makeSessionSnapshot(machine: machine, draft: draftTuple.draft, audience: draftTuple.audience)
        }
    }

    /// 【业务意图】：提交第 3 阶段故障验尸排查方案，校验是否选中真正破损的物理参数修复项。
    /// 【边界条件】：未解锁至第 3 阶段前调用将由状态机守卫抛出 `ApsisError`；错误选项只累计尝试次数并播放警示脉冲，不解锁后续阶段；正确选项解锁第 4 阶段并公布深度解析。
    /// 【副作用说明】：更新持久化档案、触发触觉/声学反馈并在命中时发布 `.faultProbeResolved`。
    public func submitFaultDiagnosis(
        for lesson: FeynmanLesson,
        selectedFixIndex: Int,
        elapsedSeconds: Double = 0.0
    ) async throws -> FaultDiagnosisOutcome {
        try await withSerializedLessonMutation(lessonID: lesson.id) {
            let now = clock.now
            var machine = try await hydrateMachine(for: lesson)
            let challenge = lesson.faultChallenge
            let isCorrect = selectedFixIndex == challenge.correctFixIndex

            try machine.recordFaultDiagnosticAttempt(faultID: challenge.id, resolved: isCorrect)
            let (draftTuple, _) = try await persistUpdatedMachine(machine, for: lesson, at: now)

            if isCorrect {
                await eventBus.publish(
                    .faultProbeResolved(
                        lessonID: lesson.id,
                        faultID: challenge.id,
                        attempts: machine.context.faultAttempts,
                        elapsedSeconds: max(0.0, elapsedSeconds)
                    ),
                    source: "FeynmanCoachingFacade"
                )
                try await triggerSensoryFeedback(
                    tactile: .predicateLockConfirm,
                    tactileIntensity: 0.88,
                    acoustic: .focusHarmonic,
                    frequencyHz: 587.33,
                    amplitude: 0.50
                )
            } else {
                try await triggerSensoryFeedback(
                    tactile: .faultHazardPulse,
                    tactileIntensity: 0.90,
                    acoustic: .faultChime,
                    frequencyHz: 311.13,
                    amplitude: 0.45
                )
            }

            let snapshot = makeSessionSnapshot(machine: machine, draft: draftTuple.draft, audience: draftTuple.audience)
            let feedback = isCorrect
                ? "Fault isolated and nominal physics restored. Proceed to Teach-Back."
                : "That assumption does not match the anomalous telemetry clues—compare the observed and expected readings again."
            return FaultDiagnosisOutcome(
                isCorrect: isCorrect,
                selectedFixIndex: selectedFixIndex,
                attempts: machine.context.faultAttempts,
                feedbackMessage: feedback,
                postMortemExplanation: isCorrect ? challenge.postMortemExplanation : nil,
                session: snapshot
            )
        }
    }

    /// 【业务意图】：即时暂存学习者正在编辑的费曼复述草稿及所选目标听众画像（不立即执行打分）。
    /// 【边界条件】：先写入草稿与进度持久化存储，成功后再提交内存缓存，并全程受每课串行队列保护，防止持久化失败引发脏缓存与并发覆写。
    /// 【副作用说明】：写入草稿与进度持久化切面。
    public func saveTeachBackDraft(
        _ draft: String,
        for lesson: FeynmanLesson,
        audience: AudienceProfile
    ) async throws -> FeynmanLessonSessionSnapshot {
        try await withSerializedLessonMutation(lessonID: lesson.id) {
            let now = clock.now
            let latestMachine = try await hydrateMachine(for: lesson)
            try await repository.saveTeachBackDraft(draft, lessonID: lesson.id, audience: audience)

            let record = latestMachine.makeProgressRecord(latestDraft: draft, latestAudience: audience, updatedAt: now)
            try await repository.saveLessonProgress(record)
            draftCacheByLessonID[lesson.id] = (draft, audience)
            return makeSessionSnapshot(machine: latestMachine, draft: draft, audience: audience)
        }
    }

    /// 【业务意图】：执行第 4 阶段费曼明晰度因果诊断，同步计算与示范范文的词级 LCS 差异并持久化结果。
    /// 【边界条件】：未达到第 4 阶段前置要求时由状态机守卫抛出 `ApsisError`；达标阶段内先写入持久化存储再更新内存状态机与草稿缓存。
    /// 【副作用说明】：保存草稿与诊断报告、发布 `.teachBackEvaluated`、播放感官反馈。
    public func evaluateTeachBack(
        explanation: String,
        for lesson: FeynmanLesson,
        audience: AudienceProfile
    ) async throws -> TeachBackEvaluationOutcome {
        try await withSerializedLessonMutation(lessonID: lesson.id) {
            let now = clock.now
            var machine = try await hydrateMachine(for: lesson)

            let report = clarityEvaluator.evaluate(
                explanation: explanation,
                lesson: lesson,
                audience: audience,
                evaluatedAt: now
            )
            let diff = wordDiffEngine.diff(
                studentDraft: explanation,
                modelAnswer: lesson.rubric.modelMasterAnswer
            )

            try machine.recordTeachBackReport(report)
            try await repository.saveTeachBackDraft(explanation, lessonID: lesson.id, audience: audience)
            let record = machine.makeProgressRecord(
                latestDraft: explanation,
                latestAudience: audience,
                updatedAt: now
            )
            try await repository.saveLessonProgress(record)

            stateMachinesByLessonID[lesson.id] = machine
            draftCacheByLessonID[lesson.id] = (explanation, audience)

            await eventBus.publish(
                .teachBackEvaluated(
                    lessonID: lesson.id,
                    audienceRaw: audience.rawValue,
                    clarityScore: report.overallClarityScore,
                    passed: report.passed,
                    wordCount: report.wordCount
                ),
                source: "FeynmanCoachingFacade"
            )

            if report.passed {
                try await triggerSensoryFeedback(
                    tactile: .predicateLockConfirm,
                    tactileIntensity: 0.85,
                    acoustic: .focusHarmonic,
                    frequencyHz: 659.25,
                    amplitude: 0.48
                )
            } else {
                try await triggerSensoryFeedback(
                    tactile: .vernierSnapDetent,
                    tactileIntensity: 0.55,
                    acoustic: .caliperTick,
                    frequencyHz: 440.0,
                    amplitude: 0.30
                )
            }

            let snapshot = makeSessionSnapshot(machine: machine, draft: explanation, audience: audience)
            return TeachBackEvaluationOutcome(report: report, wordDiffSegments: diff, session: snapshot)
        }
    }

    /// 【业务意图】：在满足状态机守卫条件的前提下将课程推进（或回看）至目标阶段，并同步更新成就事件与桌面小组件。
    /// 【边界条件】：守卫不通过将抛出强类型 `ApsisError` 而不改变状态；设置读取在提交前执行，提交成功后小组件同步异常仅通过 `postCommitSyncWarning` 上报而绝不撕裂已提交阶段状态。
    /// 【副作用说明】：持久化阶段进度、发布 `.masteryStageAdvanced`；晋升 `.mastered` 时播放礼赞和弦并尝试同步小组件快照。
    public func advanceStage(
        for lesson: FeynmanLesson,
        to targetStage: FeynmanStageKind,
        rationale: String? = nil,
        curriculumLessons: [FeynmanLesson] = []
    ) async throws -> FeynmanLessonSessionSnapshot {
        try await withSerializedLessonMutation(lessonID: lesson.id) {
            let now = clock.now
            let settings = try await repository.loadSettings()
            var machine = try await hydrateMachine(for: lesson)

            let transition: FeynmanStageTransitionRecord
            do {
                transition = try machine.transition(to: targetStage, at: now, rationale: rationale)
            } catch {
                await playSensoryFeedback(
                    settings: settings,
                    tactile: .faultHazardPulse,
                    tactileIntensity: 0.72,
                    acoustic: .faultChime,
                    frequencyHz: 293.66,
                    amplitude: 0.35
                )
                throw error
            }

            let (draftTuple, _) = try await persistUpdatedMachine(machine, for: lesson, at: now)

            let points = (targetStage == .mastered) ? 100 : 25
            await eventBus.publish(
                .masteryStageAdvanced(
                    lessonID: lesson.id,
                    fromStageRaw: transition.fromStage.rawValue,
                    toStageRaw: transition.toStage.rawValue,
                    masteryPointsAwarded: points
                ),
                source: "FeynmanCoachingFacade"
            )

            var syncWarning: String?
            if targetStage == .mastered {
                await playSensoryFeedback(
                    settings: settings,
                    tactile: .masteryCelebration,
                    tactileIntensity: 1.0,
                    acoustic: .masteryChord,
                    frequencyHz: 523.25,
                    amplitude: 0.55
                )
                let catalog = curriculumLessons.isEmpty ? ApsisCurriculumCatalog.allLessons : curriculumLessons
                do {
                    try await syncWidgetSnapshot(lessons: catalog)
                } catch {
                    syncWarning = "Mastery progress saved, but widget snapshot sync failed: \(error.localizedDescription)"
                }
            } else {
                await playSensoryFeedback(
                    settings: settings,
                    tactile: .vernierSnapDetent,
                    tactileIntensity: 0.65,
                    acoustic: .caliperTick,
                    frequencyHz: 587.33,
                    amplitude: 0.35
                )
            }

            return makeSessionSnapshot(
                machine: machine,
                draft: draftTuple.draft,
                audience: draftTuple.audience,
                postCommitSyncWarning: syncWarning
            )
        }
    }

    /// 【业务意图】：查询在当前状态下前往指定目标阶段仍未满足的守卫阻断原因列表。
    /// 【边界条件】：无阻塞时返回空数组。
    /// 【副作用说明】：必要时从仓库加载并水合状态机。
    public func blockingReasons(
        for lesson: FeynmanLesson,
        targetStage: FeynmanStageKind
    ) async throws -> [String] {
        try await withSerializedLessonMutation(lessonID: lesson.id) {
            let machine = try await hydrateMachine(for: lesson)
            return machine.blockingReasons(for: targetStage)
        }
    }

    /// 【业务意图】：主动刷新并推送最新学习进度到桌面小组件共享存储。
    /// 【边界条件】：如果底层小组件桥接同步失败则透传或记录错误。
    /// 【副作用说明】：写入共享小组件快照并发布 `.widgetSnapshotSynced`。
    public func syncWidgetSnapshot(lessons: [FeynmanLesson]) async throws {
        _ = try await snapshotAssembler.syncAndPublishSnapshot(
            lessons: lessons,
            repository: repository,
            calibrationAnalyzer: calibrationAnalyzer,
            widgetSync: widgetSync,
            eventBus: eventBus,
            source: "FeynmanCoachingFacade",
            referenceDate: clock.now
        )
    }

    /// 【业务意图】：为费曼草稿编辑器创建支持连续合并的可撤销/重做命令对象，无缝对接 `CommandHistoryStack`。
    /// 【边界条件】：先调用 `saveTeachBackDraft` 完成持久化（读取当前实时选定受众），仅在落盘成功后回调刷新界面，失败时保持栈与界面干净不变。
    /// 【副作用说明】：纯命令构造；实际执行/撤销时先持久化草稿再刷新界面与会话。
    nonisolated public func makeTeachBackDraftCommand(
        lesson: FeynmanLesson,
        beforeDraft: String,
        afterDraft: String,
        audienceProvider: @escaping @Sendable () async -> AudienceProfile,
        applyToUI: @escaping @Sendable (String, FeynmanLessonSessionSnapshot) async throws -> Void
    ) -> ValueSnapshotCommand<String> {
        let facade = self
        return ValueSnapshotCommand<String>(
            commandDescription: "Edit Teach-Back for \(lesson.id)",
            domainTag: "feynman",
            coalesceKey: "teachback-draft-\(lesson.id)",
            beforeState: beforeDraft,
            afterState: afterDraft,
            apply: { targetDraft in
                let currentAudience = await audienceProvider()
                let savedSnapshot = try await facade.saveTeachBackDraft(targetDraft, for: lesson, audience: currentAudience)
                try await applyToUI(targetDraft, savedSnapshot)
            }
        )
    }

    /// 【业务意图】：纯内存计算学习者草稿与示范答案间的词级 LCS 差异片段（无需异步仓库访问）。
    /// 【边界条件】：任意空串安全返回。
    /// 【副作用说明】：纯函数。
    nonisolated public func computeWordDiff(studentDraft: String, modelAnswer: String) -> [WordDiffSegment] {
        wordDiffEngine.diff(studentDraft: studentDraft, modelAnswer: modelAnswer)
    }

    /// 【业务意图】：执行纯离线文本句长、音节密度与 Flesch-Kincaid 可读度度量，解除视图对单例分词器的直接依赖。
    /// 【边界条件】：空文本安全返回全零可读度指标。
    /// 【副作用说明】：无。
    nonisolated public func analyzeReadability(text: String) -> ReadabilityMetrics {
        tokenizer.analyze(text).readability
    }

    /// 【业务意图】：查询指定费曼受众角色对应的诊断评分策略（定义上限、术语罚则与因果衔接门槛）。
    /// 【边界条件】：全枚举覆盖 3 类受众角色。
    /// 【副作用说明】：无。
    nonisolated public func audienceDiagnosticPolicy(for audience: AudienceProfile) -> any AudienceDiagnosticPolicyStrategy {
        rubricRegistry.diagnosticPolicy(for: audience)
    }

    /// 【业务意图】：返回全部三类受众诊断策略矩阵供交互比较表展示。
    /// 【边界条件】：按 `AudienceProfile.allCases` 固定顺序返回。
    /// 【副作用说明】：无。
    nonisolated public func allAudienceDiagnosticPolicies() -> [any AudienceDiagnosticPolicyStrategy] {
        AudienceProfile.allCases.map { rubricRegistry.diagnosticPolicy(for: $0) }
    }

    /// 【业务意图】：使用共享清晰度引擎的单一标签规范化策略格式化核心概念组标题。
    /// 【边界条件】：空组安全回退 `"Core Mechanism"`。
    /// 【副作用说明】：纯函数，无副作用。
    nonisolated public func conceptGroupLabel(_ group: [String]) -> String {
        FeynmanClarityDiagnosticEngine.conceptGroupLabel(group)
    }

    /// 【业务意图】：根据术语词条检索天文/光学行话平白解释或回退条目，供界面气泡雷达直接展示。
    /// 【边界条件】：未命中内置 172 词条库时自动回退安全领域描述。
    /// 【副作用说明】：无。
    nonisolated public func jargonEntryOrFallback(
        for term: String,
        defaultDomain: JargonDomain = .astrodynamics
    ) -> JargonTermEntry {
        lexicon.entryOrFallback(for: term, defaultDomain: defaultDomain)
    }

    /// 【业务意图】：按课程所属模块映射对应领域词典，提取该课全部受监管高风险术语的通俗解释列表。
    /// 【边界条件】：全覆盖 6 个教学模块；若未命中静态词表则由词典安全回退生成领域解释。
    /// 【副作用说明】：纯读取计算，无副作用。
    nonisolated public func jargonEntries(for lesson: FeynmanLesson) -> [JargonTermEntry] {
        let domain = FeynmanClarityDiagnosticEngine.domain(for: lesson.module)
        return lesson.rubric.guardedJargonTerms.map { term in
            lexicon.entryOrFallback(for: term, defaultDomain: domain)
        }
    }

    /// 【业务意图】：复用清晰度引擎的统一定量锚点匹配算法评估草稿中各基准锚点（如 `7.66`、`420 km`）的命中态。
    /// 【边界条件】：空草稿返回全部未命中；确保面板检查结果与得分引擎 100% 同源一致。
    /// 【副作用说明】：纯函数，无副作用。
    nonisolated public func evaluateAnchorMatches(
        for lesson: FeynmanLesson,
        in draft: String
    ) -> [(anchor: String, matched: Bool)] {
        let anchors = lesson.rubric.anchorQuantities
        guard !anchors.isEmpty else { return [] }
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return anchors.map { ($0, false) }
        }
        let analysis = tokenizer.analyze(draft)
        let flags = FeynmanClarityDiagnosticEngine.matchAnchorQuantities(
            anchors,
            in: analysis,
            tokenizer: tokenizer
        )
        return zip(anchors, flags).map { ($0, $1) }
    }

    /// 【业务意图】：依据持久化学习记录与当前权威阶段判定指定五阶段节点是否已满足完成门槛，统一进度带交互门禁规则。
    /// 【边界条件】：进度记录为空时安全返回 `false`；`.mastered` 须状态为已掌握或具备掌握时间戳。
    /// 【副作用说明】：纯函数，无副作用。
    nonisolated public func isStageSatisfied(
        _ stage: FeynmanStageKind,
        record: LessonProgressRecord?,
        currentStage: FeynmanStageKind,
        minimumPassingClarityScore: Double = 70.0
    ) -> Bool {
        guard let record else { return false }
        switch stage {
        case .predict:
            return record.lockedPredictionOptionID != nil && record.predictionCommittedAt != nil
        case .simulate:
            return record.simulationPredicateSatisfied && record.simulationRunCount >= 1
        case .diagnoseFault:
            return record.faultProbeResolved && !(record.resolvedFaultID ?? "").isEmpty
        case .teachBack:
            let meetsDiagnostic = record.latestDiagnosticReport.map {
                $0.passed && $0.overallClarityScore >= minimumPassingClarityScore
            } ?? false
            return meetsDiagnostic || currentStage == .mastered || record.masteredAt != nil
        case .mastered:
            return currentStage == .mastered || record.masteredAt != nil
        }
    }

    /// 【业务意图】：在会话水合时根据已解决故障记录重建只读 `FaultDiagnosisOutcome`，保持领域文案单一真源。
    /// 【边界条件】：未解决故障返回 `nil`。
    /// 【副作用说明】：纯函数，无副作用。
    nonisolated public func resolvedFaultOutcome(
        for lesson: FeynmanLesson,
        session: FeynmanLessonSessionSnapshot
    ) -> FaultDiagnosisOutcome? {
        let record = session.progressRecord
        guard record.faultProbeResolved else { return nil }
        return FaultDiagnosisOutcome(
            isCorrect: true,
            selectedFixIndex: lesson.faultChallenge.correctFixIndex,
            attempts: max(1, record.faultAttempts),
            feedbackMessage: "Fault isolated and nominal physics restored. Proceed to Teach-Back.",
            postMortemExplanation: lesson.faultChallenge.postMortemExplanation,
            session: session
        )
    }

    /// 【业务意图】：重置指定课程在内存与持久化中的会话进度（供重新精进演练使用）。
    /// 【边界条件】：清空草稿与进度，先写盘再更新内存缓存并受同一课程并发锁保护。
    /// 【副作用说明】：覆盖仓库该课程记录为空初始态。
    public func resetSession(for lesson: FeynmanLesson) async throws -> FeynmanLessonSessionSnapshot {
        try await withSerializedLessonMutation(lessonID: lesson.id) {
            let now = clock.now
            let freshMachine = FeynmanMasteryStateMachine(
                lessonID: lesson.id,
                initialStage: .predict,
                context: FeynmanProgressContext(
                    lessonID: lesson.id,
                    minimumPassingClarityScore: lesson.rubric.passingThresholdScore
                )
            )
            try await repository.saveTeachBackDraft("", lessonID: lesson.id, audience: lesson.defaultAudience)

            let cleanRecord = freshMachine.makeProgressRecord(
                latestDraft: "",
                latestAudience: lesson.defaultAudience,
                updatedAt: now
            )
            try await repository.saveLessonProgress(cleanRecord)
            stateMachinesByLessonID[lesson.id] = freshMachine
            draftCacheByLessonID[lesson.id] = ("", lesson.defaultAudience)
            return makeSessionSnapshot(machine: freshMachine, draft: "", audience: lesson.defaultAudience)
        }
    }

    // MARK: - 私有并发互斥、水合、感官调度与快照构建辅助

    private func withSerializedLessonMutation<T: Sendable>(
        lessonID: String,
        _ operation: () async throws -> T
    ) async throws -> T {
        try Task.checkCancellation()
        if activeLessonMutations.contains(lessonID) {
            await withCheckedContinuation { continuation in
                lessonMutationWaiters[lessonID, default: []].append(continuation)
            }
        } else {
            activeLessonMutations.insert(lessonID)
        }
        defer {
            if var waiters = lessonMutationWaiters[lessonID], !waiters.isEmpty {
                let next = waiters.removeFirst()
                if waiters.isEmpty {
                    lessonMutationWaiters.removeValue(forKey: lessonID)
                } else {
                    lessonMutationWaiters[lessonID] = waiters
                }
                next.resume()
            } else {
                activeLessonMutations.remove(lessonID)
            }
        }
        try Task.checkCancellation()
        return try await operation()
    }

    private func hydrateMachine(for lesson: FeynmanLesson) async throws -> FeynmanMasteryStateMachine {
        if let cached = stateMachinesByLessonID[lesson.id] {
            return cached
        }
        let persisted = try await repository.loadLessonProgress(lessonID: lesson.id)
        if let cachedAfterAwait = stateMachinesByLessonID[lesson.id] {
            return cachedAfterAwait
        }
        let machine: FeynmanMasteryStateMachine
        if let persisted {
            machine = FeynmanMasteryStateMachine(
                record: persisted,
                minimumPassingClarityScore: lesson.rubric.passingThresholdScore
            )
        } else {
            machine = FeynmanMasteryStateMachine(
                lessonID: lesson.id,
                initialStage: .predict,
                context: FeynmanProgressContext(
                    lessonID: lesson.id,
                    minimumPassingClarityScore: lesson.rubric.passingThresholdScore
                )
            )
        }
        stateMachinesByLessonID[lesson.id] = machine
        return machine
    }

    private func resolveLatestDraft(
        for lesson: FeynmanLesson,
        defaultAudience: AudienceProfile
    ) async throws -> (draft: String, audience: AudienceProfile) {
        if let cached = draftCacheByLessonID[lesson.id] {
            return cached
        }
        if let storedDraft = try await repository.loadTeachBackDraft(lessonID: lesson.id) {
            if let cachedAfterAwait = draftCacheByLessonID[lesson.id] {
                return cachedAfterAwait
            }
            draftCacheByLessonID[lesson.id] = storedDraft
            return storedDraft
        }
        if let record = try await repository.loadLessonProgress(lessonID: lesson.id) {
            if let cachedAfterAwait = draftCacheByLessonID[lesson.id] {
                return cachedAfterAwait
            }
            let tuple = (record.latestTeachBackDraft, record.latestAudience)
            draftCacheByLessonID[lesson.id] = tuple
            return tuple
        }
        if let cachedAfterAwait = draftCacheByLessonID[lesson.id] {
            return cachedAfterAwait
        }
        let fallback = ("", defaultAudience)
        draftCacheByLessonID[lesson.id] = fallback
        return fallback
    }

    private func makeSessionSnapshot(
        machine: FeynmanMasteryStateMachine,
        draft: String,
        audience: AudienceProfile,
        postCommitSyncWarning: String? = nil
    ) -> FeynmanLessonSessionSnapshot {
        let state = machine.currentState()
        let nextStage: FeynmanStageKind? = {
            switch machine.currentStageKind {
            case .predict: return .simulate
            case .simulate: return .diagnoseFault
            case .diagnoseFault: return .teachBack
            case .teachBack: return .mastered
            case .mastered: return nil
            }
        }()
        let blockers = nextStage.map { machine.blockingReasons(for: $0) } ?? []
        let canAdvance = nextStage.map { machine.canTransition(to: $0) } ?? false
        let record = machine.makeProgressRecord(
            latestDraft: draft,
            latestAudience: audience,
            updatedAt: clock.now
        )
        return FeynmanLessonSessionSnapshot(
            lessonID: machine.context.lessonID,
            currentStage: machine.currentStageKind,
            stageTitle: state.stageTitle,
            objectiveSummary: state.objectiveSummary,
            allowedTransitions: state.allowedTransitions,
            progressFraction: machine.progressFraction,
            progressRecord: record,
            blockingReasonsForNextStage: blockers,
            canAdvanceToNextStage: canAdvance,
            nextRecommendedStage: nextStage,
            postCommitSyncWarning: postCommitSyncWarning
        )
    }

    private func persistUpdatedMachine(
        _ machine: FeynmanMasteryStateMachine,
        for lesson: FeynmanLesson,
        at timestamp: Date
    ) async throws -> (draftTuple: (draft: String, audience: AudienceProfile), record: LessonProgressRecord) {
        let draftTuple = try await resolveLatestDraft(for: lesson, defaultAudience: lesson.defaultAudience)
        let record = machine.makeProgressRecord(
            latestDraft: draftTuple.draft,
            latestAudience: draftTuple.audience,
            updatedAt: timestamp
        )
        try await repository.saveLessonProgress(record)
        stateMachinesByLessonID[lesson.id] = machine
        return (draftTuple, record)
    }

    private func triggerSensoryFeedback(
        tactile: TactileCueKind,
        tactileIntensity: Double,
        acoustic: AcousticCueKind,
        frequencyHz: Double,
        amplitude: Double
    ) async throws {
        let settings = try await repository.loadSettings()
        await playSensoryFeedback(
            settings: settings,
            tactile: tactile,
            tactileIntensity: tactileIntensity,
            acoustic: acoustic,
            frequencyHz: frequencyHz,
            amplitude: amplitude
        )
    }

    private func playSensoryFeedback(
        settings: ObservatorySettings?,
        tactile: TactileCueKind,
        tactileIntensity: Double,
        acoustic: AcousticCueKind,
        frequencyHz: Double,
        amplitude: Double
    ) async {
        let hapticsOn = settings?.hapticsEnabled ?? true
        let acousticsOn = settings?.acousticsEnabled ?? true

        if hapticsOn {
            await tactileEngine.playCue(tactile, intensity: tactileIntensity)
        }
        if acousticsOn {
            await acousticSynth.playHarmonicCue(acoustic, frequencyHz: frequencyHz, amplitude: amplitude)
        }
    }
}
