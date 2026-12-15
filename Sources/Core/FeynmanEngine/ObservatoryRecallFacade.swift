import Foundation

/// 【职责说明】：包装单张主动回忆卡片及其瞬时 FSRS 可回忆概率、到期状态与四档间隔预览标签。
/// 【设计模式】：表现层展示投影值对象（Presentation Projection DTO）。
/// 【设计原则】：遵循迪米特法则(LoD)与单一职责原则(SRP)。
public struct RecallCardPresentation: Sendable, Equatable, Identifiable {
    /// 卡片唯一标识，转发自 `card.id`。
    public var id: UUID { card.id }
    /// 底层 FSRS 记忆状态实体。
    public let card: RecallCard
    /// 对应课程的英文标题。
    public let lessonTitle: String
    /// 当前查询时刻的 FSRS 幂律预期可回忆率（`0.0 ~ 1.0`）。
    public let retrievabilityFraction: Double
    /// 指示该卡片当前是否已到期亟待复习。
    public let isDue: Bool
    /// 预演四档评分各自对应的计划间隔天数。
    public let previewIntervalsByGrade: [RecallGrade: Double]
    /// 预演四档评分对应的格式化英文可读间隔标签（如 `"12m"`, `"3.7d"`, `"14d"`）。
    public let previewLabelsByGrade: [RecallGrade: String]

    /// 【业务意图】：构造面向复习队列视图的卡片展示投影。
    /// 【边界条件】：可回忆率钳制到 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        card: RecallCard,
        lessonTitle: String,
        retrievabilityFraction: Double,
        isDue: Bool,
        previewIntervalsByGrade: [RecallGrade: Double],
        previewLabelsByGrade: [RecallGrade: String]
    ) {
        self.card = card
        self.lessonTitle = lessonTitle
        self.retrievabilityFraction = min(1.0, max(0.0, retrievabilityFraction))
        self.isDue = isDue
        self.previewIntervalsByGrade = previewIntervalsByGrade
        self.previewLabelsByGrade = previewLabelsByGrade
    }
}

/// 【职责说明】：汇总间隔重复记忆队列、当日复习目标进度与元认知自信校准分析仪表盘全景。
/// 【设计模式】：仪表盘聚合快照（Dashboard Aggregate DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public struct RecallDashboardSnapshot: Sendable, Equatable {
    /// 生成快照的时钟参考时间戳。
    public let generatedAt: Date
    /// 记忆库总卡片数量。
    public let totalCardCount: Int
    /// 当前到期亟待主动回忆的卡片序列（按遗忘紧迫度排序）。
    public let dueCards: [RecallCardPresentation]
    /// 尚未到期、排在未来待复习的卡片序列（按到期先后排序）。
    public let upcomingCards: [RecallCardPresentation]
    /// 全部卡片展示投影集合。
    public let allCards: [RecallCardPresentation]
    /// 10 分桶元认知校准统计报告（Brier / ECE / 过度自信偏差）。
    public let calibrationReport: CalibrationAnalysisReport
    /// 面向 UI 洞察卡片的纯英文校准倾向总结。
    public let calibrationDiagnosticMessage: String
    /// 连续活跃复习/学习天数。
    public let studyStreakDays: Int
    /// 用户设置的每日复习目标张数。
    public let dailyGoalCount: Int
    /// 当日（UTC 历日）已完成主动回忆复习的卡片次数。
    public let reviewedTodayCount: Int
    /// 全部非新卡的平均 FSRS 稳定性天数。
    public let averageStabilityDays: Double
    /// 全部卡片当前的平均预期可回忆率（`0.0 ~ 1.0`）。
    public let averageRetrievabilityFraction: Double

    /// 到期卡片数。
    public var dueCount: Int { dueCards.count }
    /// 今日目标完成度（`0.0 ~ 1.0`）。
    public var dailyGoalProgressFraction: Double {
        guard dailyGoalCount > 0 else { return 0.0 }
        return min(1.0, Double(reviewedTodayCount) / Double(dailyGoalCount))
    }

    /// 【业务意图】：构建复习与校准仪表盘快照。
    /// 【边界条件】：所有计数非负，比例钳制在 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        generatedAt: Date,
        totalCardCount: Int,
        dueCards: [RecallCardPresentation],
        upcomingCards: [RecallCardPresentation],
        allCards: [RecallCardPresentation],
        calibrationReport: CalibrationAnalysisReport,
        calibrationDiagnosticMessage: String,
        studyStreakDays: Int,
        dailyGoalCount: Int,
        reviewedTodayCount: Int,
        averageStabilityDays: Double,
        averageRetrievabilityFraction: Double
    ) {
        self.generatedAt = generatedAt
        self.totalCardCount = max(0, totalCardCount)
        self.dueCards = dueCards
        self.upcomingCards = upcomingCards
        self.allCards = allCards
        self.calibrationReport = calibrationReport
        self.calibrationDiagnosticMessage = calibrationDiagnosticMessage
        self.studyStreakDays = max(0, studyStreakDays)
        self.dailyGoalCount = max(1, dailyGoalCount)
        self.reviewedTodayCount = max(0, reviewedTodayCount)
        self.averageStabilityDays = max(0.0, averageStabilityDays)
        self.averageRetrievabilityFraction = min(1.0, max(0.0, averageRetrievabilityFraction))
    }
}

/// 【职责说明】：封装单次主动回忆评分提交后的更新卡片、计划间隔天数、刷新后校准指标与仪表盘。
/// 【设计模式】：操作结果值对象（Command Outcome DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RecallReviewOutcome: Sendable, Equatable {
    /// 更新并持久化后的 FSRS 卡片实体。
    public let updatedCard: RecallCard
    /// 本次调度分配的新间隔天数。
    public let scheduledDays: Double
    /// 格式化英文间隔文案（如 `"3.7d"`）。
    public let formattedScheduledInterval: String
    /// 包含本次自信度样本在内的最新校准报告。
    public let calibrationReport: CalibrationAnalysisReport
    /// 队列中仍待复习的剩余到期卡片数量。
    public let dueRemainingCount: Int
    /// 刷新后的完整复习仪表盘快照。
    public let dashboard: RecallDashboardSnapshot

    /// 【业务意图】：构建评分提交后的门面返回值对象。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        updatedCard: RecallCard,
        scheduledDays: Double,
        formattedScheduledInterval: String,
        calibrationReport: CalibrationAnalysisReport,
        dueRemainingCount: Int,
        dashboard: RecallDashboardSnapshot
    ) {
        self.updatedCard = updatedCard
        self.scheduledDays = max(0.0, scheduledDays)
        self.formattedScheduledInterval = formattedScheduledInterval
        self.calibrationReport = calibrationReport
        self.dueRemainingCount = max(0, dueRemainingCount)
        self.dashboard = dashboard
    }
}

/// 【职责说明】：负责 FSRS v4.5 间隔复习调度、元认知校准曲线统计、卡片播种水合、小组件同步与 Markdown 学习档案导出。
/// 【设计模式】：门面模式（Facade）+ 策略托管 + 观察者事件发布。
/// 【设计原则】：遵循迪米特法则(LoD)、依赖倒置原则(DIP)、开闭原则(OCP)与 Swift 6 Actor 线程隔离规范。
public actor ObservatoryRecallFacade {
    private let repository: any ObservatoryRepositoryProtocol
    private let curriculumLessons: [FeynmanLesson]
    private let lessonsByID: [String: FeynmanLesson]
    private let scheduler: any SpacedRecallStrategy
    private let calibrationAnalyzer: MetacognitiveCalibrationAnalyzer
    private let snapshotAssembler: ObservatorySnapshotAssembler
    private let eventBus: DomainEventBus
    private let widgetSync: any WidgetSnapshotSyncing
    private let tactileEngine: any TactileEngineProtocol
    private let acousticSynth: any AcousticSynthProtocol
    private let clock: any ClockProtocol
    private let appVersion: String
    private var isRecallMutationActive: Bool = false
    private var recallMutationWaiters: [CheckedContinuation<Void, Never>] = []

    private static let gregorianUTC: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return cal
    }()

    /// 【业务意图】：初始化间隔重复复习与分析门面。
    /// 【边界条件】：支持注入自定义 FSRS 参数调度策略与测试时钟。
    /// 【副作用说明】：纯依赖注入初始化。
    public init(
        repository: any ObservatoryRepositoryProtocol,
        curriculumLessons: [FeynmanLesson] = ApsisCurriculumCatalog.allLessons,
        scheduler: any SpacedRecallStrategy = FSRSSchedulerEngine(),
        calibrationAnalyzer: MetacognitiveCalibrationAnalyzer = MetacognitiveCalibrationAnalyzer(),
        snapshotAssembler: ObservatorySnapshotAssembler = ObservatorySnapshotAssembler(),
        eventBus: DomainEventBus,
        widgetSync: any WidgetSnapshotSyncing,
        tactileEngine: any TactileEngineProtocol,
        acousticSynth: any AcousticSynthProtocol,
        clock: any ClockProtocol = SystemClock(),
        appVersion: String = "1.0.0"
    ) {
        self.repository = repository
        let resolvedLessons = curriculumLessons.isEmpty ? ApsisCurriculumCatalog.allLessons : curriculumLessons
        self.curriculumLessons = resolvedLessons
        self.lessonsByID = Dictionary(resolvedLessons.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.scheduler = scheduler
        self.calibrationAnalyzer = calibrationAnalyzer
        self.snapshotAssembler = snapshotAssembler
        self.eventBus = eventBus
        self.widgetSync = widgetSync
        self.tactileEngine = tactileEngine
        self.acousticSynth = acousticSynth
        self.clock = clock
        self.appVersion = appVersion
    }

    /// 【业务意图】：幂等同步主动回忆卡片池——基于课程进度自动解锁新卡片并在空库时播种起步复习卡组。
    /// 【边界条件】：基于课程编号和题型生成确定性 UUID，重复调用绝不会制造重复卡片。
    /// 【副作用说明】：当发现尚未播种的适用课程卡片时写入仓库。
    @discardableResult
    public func syncRecallDeck(
        with lessons: [FeynmanLesson],
        includeAllLessons: Bool = false
    ) async throws -> [RecallCard] {
        try await withSerializedRecallMutation {
            try await syncRecallDeckUnlocked(with: lessons, includeAllLessons: includeAllLessons)
        }
    }

    /// 【业务意图】：加载完整的复习仪表盘，包含按紧迫度排好序的到期队列、未来卡片、FSRS 预测间隔与 10 桶校准数据。
    /// 【边界条件】：传入空 `lessons` 时自动回退完整内置课纲并执行幂等首播检查，确保全新冷启动也能看到起步卡片；并发期间受全局记忆库锁串行保护。
    /// 【副作用说明】：必要时同步初始播种卡片到持久化仓库。
    public func loadRecallDashboard(lessons: [FeynmanLesson] = []) async throws -> RecallDashboardSnapshot {
        try await withSerializedRecallMutation {
            try await loadRecallDashboardUnlocked(lessons: lessons)
        }
    }

    private func syncRecallDeckUnlocked(
        with lessons: [FeynmanLesson],
        includeAllLessons: Bool
    ) async throws -> [RecallCard] {
        let effectiveLessons = lessons.isEmpty ? curriculumLessons : lessons
        var existingCards = try await repository.loadRecallCards()
        var existingIDs = Set(existingCards.map(\.id))
        let progressMap = try await repository.loadAllLessonProgress()
        let now = clock.now
        var addedAny = false

        let eligibleLessons: [FeynmanLesson]
        if includeAllLessons {
            eligibleLessons = effectiveLessons
        } else {
            let activeOrMasteredIDs = Set(
                progressMap.values
                    .filter { $0.currentStage != .predict || $0.hasAnyEngagement }
                    .map(\.lessonID)
            )
            let started = effectiveLessons.filter { activeOrMasteredIDs.contains($0.id) }
            if existingCards.isEmpty && started.isEmpty {
                // 首次启动且无已学记录时，默认播种每个模块首节精选起步复习卡片（最多 6 节）
                var seenModules: Set<FeynmanModuleKind> = []
                eligibleLessons = effectiveLessons.filter { lesson in
                    seenModules.insert(lesson.module).inserted
                }
            } else {
                eligibleLessons = started
            }
        }

        for lesson in eligibleLessons {
            let generated = Self.buildCards(for: lesson, initialDueDate: now)
            for card in generated where !existingIDs.contains(card.id) {
                existingCards.append(card)
                existingIDs.insert(card.id)
                addedAny = true
            }
        }

        if addedAny {
            try await repository.saveRecallCards(existingCards)
        }
        return existingCards
    }

    private func loadRecallDashboardUnlocked(lessons: [FeynmanLesson]) async throws -> RecallDashboardSnapshot {
        let now = clock.now
        let effectiveLessons = lessons.isEmpty ? curriculumLessons : lessons
        let cards = try await syncRecallDeckUnlocked(with: effectiveLessons, includeAllLessons: false)

        let samples = try await repository.loadCalibrationSamples()
        let progressMap = try await repository.loadAllLessonProgress()
        let settings = try await repository.loadSettings()

        let calibrationReport = calibrationAnalyzer.analyze(samples)
        let diagnosticMessage = calibrationAnalyzer.diagnosticSummary(for: calibrationReport)
        let lessonTitles = Dictionary(effectiveLessons.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })

        let presentations: [RecallCardPresentation] = cards.map { card in
            let r = scheduler.retrievability(card: card, at: now)
            let isDue = card.dueDate <= now
            let intervals = previewIntervals(for: card, at: now)
            let labels = intervals.mapValues { Self.formatIntervalDays($0) }
            let title = lessonTitles[card.lessonID] ?? card.lessonID
            return RecallCardPresentation(
                card: card,
                lessonTitle: title,
                retrievabilityFraction: r,
                isDue: isDue,
                previewIntervalsByGrade: intervals,
                previewLabelsByGrade: labels
            )
        }

        let due = presentations
            .filter(\.isDue)
            .sorted { lhs, rhs in
                if abs(lhs.retrievabilityFraction - rhs.retrievabilityFraction) > 0.0001 {
                    return lhs.retrievabilityFraction < rhs.retrievabilityFraction
                }
                if lhs.card.dueDate != rhs.card.dueDate {
                    return lhs.card.dueDate < rhs.card.dueDate
                }
                return lhs.card.lessonID < rhs.card.lessonID
            }

        let upcoming = presentations
            .filter { !$0.isDue }
            .sorted { $0.card.dueDate < $1.card.dueDate }

        let cal = Self.gregorianUTC
        let todayStart = cal.startOfDay(for: now)
        let reviewedToday = cards.filter { card in
            guard let reviewed = card.lastReviewedAt else { return false }
            return cal.startOfDay(for: reviewed) == todayStart
        }.count

        var activityDates: [Date] = cards.compactMap(\.lastReviewedAt)
        for record in progressMap.values {
            if let commit = record.predictionCommittedAt { activityDates.append(commit) }
            if let mastered = record.masteredAt { activityDates.append(mastered) }
        }
        let streakDays = snapshotAssembler.computeStudyStreakDays(fromDates: activityDates, referenceDate: now)

        let nonNewCards = cards.filter { $0.memoryState != .newCard && $0.stabilityDays > 0.0 }
        let avgStability = nonNewCards.isEmpty
            ? 0.0
            : nonNewCards.reduce(0.0) { $0 + $1.stabilityDays } / Double(nonNewCards.count)
        let avgRetrievability = presentations.isEmpty
            ? 1.0
            : presentations.reduce(0.0) { $0 + $1.retrievabilityFraction } / Double(presentations.count)

        return RecallDashboardSnapshot(
            generatedAt: now,
            totalCardCount: cards.count,
            dueCards: due,
            upcomingCards: upcoming,
            allCards: presentations,
            calibrationReport: calibrationReport,
            calibrationDiagnosticMessage: diagnosticMessage,
            studyStreakDays: streakDays,
            dailyGoalCount: settings?.dailyRecallGoalCount ?? 12,
            reviewedTodayCount: reviewedToday,
            averageStabilityDays: avgStability,
            averageRetrievabilityFraction: avgRetrievability
        )
    }

    /// 【业务意图】：提交一张卡片的主动回忆评分并执行 FSRS v4.5 状态演进，同时记录主观自信校准样本与刷新小组件。
    /// 【边界条件】：若目标 `cardID` 不存在于记忆库，抛出 `ApsisError.lessonNotFound`；设置加载、卡片持久化或小组件同步异常均严格向上抛出。
    /// 【副作用说明】：更新卡片持久化、追加校准样本、发布领域事件、播放触觉/声学提示并同步小组件。
    public func submitReview(
        cardID: UUID,
        grade: RecallGrade,
        confidencePercent: Int?,
        lessons: [FeynmanLesson] = []
    ) async throws -> RecallReviewOutcome {
        let effectiveLessons = lessons.isEmpty ? curriculumLessons : lessons
        let (updatedCard, dashboard): (RecallCard, RecallDashboardSnapshot) = try await withSerializedRecallMutation {
            let now = clock.now
            let allCards = try await repository.loadRecallCards()
            guard let targetCard = allCards.first(where: { $0.id == cardID }) else {
                throw ApsisError.lessonNotFound(lessonID: cardID.uuidString)
            }

            let updatedCard = scheduler.scheduleNextReview(
                card: targetCard,
                grade: grade,
                confidencePercent: confidencePercent,
                reviewDate: now
            )
            try await repository.upsertRecallCard(updatedCard)

            let effectiveConfidence = confidencePercent.map { min(100, max(0, $0)) }
            if let effectiveConfidence {
                let sample = CalibrationSampleRecord(
                    sourceIdentifier: "recall:\(targetCard.lessonID):\(targetCard.promptKind.rawValue)",
                    confidencePercent: effectiveConfidence,
                    wasCorrect: grade != .again,
                    recordedAt: now
                )
                try await repository.appendCalibrationSample(sample)
            }

            let dashboard = try await loadRecallDashboardUnlocked(lessons: effectiveLessons)
            return (updatedCard, dashboard)
        }

        let effectiveConfidence = confidencePercent.map { min(100, max(0, $0)) }
        await eventBus.publish(
            .recallCardReviewed(
                cardID: updatedCard.id,
                lessonID: updatedCard.lessonID,
                gradeRaw: grade.rawValue,
                stabilityDays: updatedCard.stabilityDays,
                difficulty: updatedCard.difficulty,
                confidencePercent: effectiveConfidence ?? updatedCard.lastConfidencePercent ?? 50
            ),
            source: "ObservatoryRecallFacade"
        )

        try await playReviewSensoryCue(for: grade)
        _ = try await publishWidgetSnapshot(lessons: effectiveLessons)

        return RecallReviewOutcome(
            updatedCard: updatedCard,
            scheduledDays: updatedCard.scheduledDays,
            formattedScheduledInterval: Self.formatIntervalDays(updatedCard.scheduledDays),
            calibrationReport: dashboard.calibrationReport,
            dueRemainingCount: dashboard.dueCount,
            dashboard: dashboard
        )
    }

    /// 【业务意图】：按先进先出顺序串行化记忆库读写变更操作，防止 Actor 重入期间旧快照覆盖最新复习进度或重复播种。
    /// 【边界条件】：当前若已有写入在执行，新请求异步排队等待前序释放后再继续；支持 `Task` 取消检查。
    /// 【副作用说明】：按排队顺序激活 `recallMutationWaiters`。
    private func withSerializedRecallMutation<T>(
        _ operation: () async throws -> T
    ) async throws -> T {
        try Task.checkCancellation()
        if isRecallMutationActive {
            await withCheckedContinuation { continuation in
                recallMutationWaiters.append(continuation)
            }
        } else {
            isRecallMutationActive = true
        }
        defer {
            if !recallMutationWaiters.isEmpty {
                let next = recallMutationWaiters.removeFirst()
                next.resume()
            } else {
                isRecallMutationActive = false
            }
        }
        try Task.checkCancellation()
        return try await operation()
    }

    /// 【业务意图】：直接运行当前仓库所有校准样本的 10 桶元认知自信偏差统计分析。
    /// 【边界条件】：无样本时返回安全零样本校准结构。
    /// 【副作用说明】：只读仓库查询。
    public func analyzeCalibration() async throws -> CalibrationAnalysisReport {
        let samples = try await repository.loadCalibrationSamples()
        return calibrationAnalyzer.analyze(samples)
    }

    /// 【业务意图】：预览指定卡片点击四档评分后的预估间隔天数映射表。
    /// 【边界条件】：纯算法预演，不触发持久化或事件发布。
    /// 【副作用说明】：无。
    nonisolated public func previewIntervals(for card: RecallCard, at date: Date) -> [RecallGrade: Double] {
        var result: [RecallGrade: Double] = [:]
        for grade in RecallGrade.allCases {
            result[grade] = scheduler.previewIntervalDays(for: card, grade: grade, reviewDate: date)
        }
        return result
    }

    /// 【业务意图】：聚合课程掌握情况、FSRS 复习统计与元认知校准审计，生成结构化可分享的英文 Markdown 研究档案负载。
    /// 【边界条件】：支持零学习进度导出洁净起步纪要；严格不含任何中文字符保证纯正英文学术归档规范。
    /// 【副作用说明】：只读加载全部学习档案并组装字符串报告。
    public func generateStudyDossier(lessons: [FeynmanLesson] = []) async throws -> StudyDossierPayload {
        let now = clock.now
        let effectiveLessons = lessons.isEmpty ? curriculumLessons : lessons
        let progressMap = try await repository.loadAllLessonProgress()
        let cards = try await repository.loadRecallCards()
        let samples = try await repository.loadCalibrationSamples()
        let calibrationReport = calibrationAnalyzer.analyze(samples)

        let sortedLessons = effectiveLessons.sorted { lhs, rhs in
            if lhs.module.moduleOrder != rhs.module.moduleOrder {
                return lhs.module.moduleOrder < rhs.module.moduleOrder
            }
            return lhs.orderInModule < rhs.orderInModule
        }

        let summaries: [DossierLessonSummary] = sortedLessons.map { lesson in
            let record = progressMap[lesson.id]
            return DossierLessonSummary(
                id: lesson.id,
                title: lesson.title,
                moduleTitle: lesson.module.title,
                stageTitle: (record?.currentStage ?? .predict).displayTitle,
                bestClarityScore: record?.bestClarityScore ?? 0.0,
                predictionConfidencePercent: record?.predictionConfidencePercent ?? 0,
                predictionWasCorrect: record?.predictionWasCorrect,
                masteredAt: record?.masteredAt
            )
        }

        let masteredCount = summaries.filter { $0.masteredAt != nil || $0.stageTitle == FeynmanStageKind.mastered.displayTitle }.count
        let scored = summaries.filter { $0.bestClarityScore > 0.0 }
        let avgClarity = scored.isEmpty ? 0.0 : scored.reduce(0.0) { $0 + $1.bestClarityScore } / Double(scored.count)
        let dueCardsCount = cards.filter { $0.dueDate <= now }.count

        let markdown = composeMarkdownDossier(
            generatedAt: now,
            totalLessons: max(effectiveLessons.count, summaries.count),
            masteredCount: masteredCount,
            averageClarityScore: avgClarity,
            dueRecallCount: dueCardsCount,
            totalRecallCards: cards.count,
            calibrationReport: calibrationReport,
            summaries: summaries,
            lessons: sortedLessons
        )

        return StudyDossierPayload(
            generatedAt: now,
            appVersion: appVersion,
            totalLessons: max(effectiveLessons.count, summaries.count),
            masteredLessonsCount: masteredCount,
            averageClarityScore: avgClarity,
            dueRecallCardsCount: dueCardsCount,
            calibrationBrierScore: calibrationReport.brierScore,
            calibrationBuckets: calibrationReport.buckets,
            lessonSummaries: summaries,
            markdownReport: markdown
        )
    }

    /// 【业务意图】：汇总最新进度与复习队列并通过小组件桥接协议发布实时桌面小组件快照。
    /// 【边界条件】：无外部网络请求，仅读写 App Group 本地持久化。
    /// 【副作用说明】：写入共享小组件快照并发布 `.widgetSnapshotSynced`。
    @discardableResult
    public func publishWidgetSnapshot(lessons: [FeynmanLesson] = []) async throws -> ApsisWidgetSnapshot {
        let effectiveLessons = lessons.isEmpty ? curriculumLessons : lessons
        return try await snapshotAssembler.syncAndPublishSnapshot(
            lessons: effectiveLessons,
            repository: repository,
            calibrationAnalyzer: calibrationAnalyzer,
            widgetSync: widgetSync,
            eventBus: eventBus,
            source: "ObservatoryRecallFacade",
            referenceDate: clock.now
        )
    }

    /// 【业务意图】：按 FSRS v4.5 幂律遗忘曲线计算给定稳定性与间隔天数后的预期保持率（`0.0 ~ 1.0`）。
    /// 【边界条件】：`stabilityDays` 与 `elapsedDays` 安全钳制至非负有效区间。
    /// 【副作用说明】：纯计算函数，解除表现层对核心 FSRS 常量的直接耦合。
    nonisolated public func projectedRetrievability(stabilityDays: Double, elapsedDays: Double) -> Double {
        let s = max(0.05, stabilityDays)
        let t = max(0.0, elapsedDays)
        let val = pow(1.0 + FSRSSchedulerEngine.powerLawFactor * (t / s), FSRSSchedulerEngine.powerLawDecay)
        return min(1.0, max(0.0, val))
    }

    /// 【业务意图】：返回当前门面注入的课程目录，供主动回忆与档案模块解耦读取课程信息。
    /// 【边界条件】：按注入目录顺序返回。
    /// 【副作用说明】：只读返回。
    nonisolated public func allCurriculumLessons() -> [FeynmanLesson] {
        curriculumLessons
    }

    /// 【业务意图】：按课程编号查询完整课纲对象，供卡片复习面板展示与课程跳转。
    /// 【边界条件】：未知编号安全返回 `nil`。
    /// 【副作用说明】：只读检索。
    nonisolated public func curriculumLesson(id: String) -> FeynmanLesson? {
        lessonsByID[id]
    }

    /// 【业务意图】：将 FSRS 浮点间隔天数格式化为面向英文界面的简洁时间尺度字符串（如 `14m`, `6h`, `3.7d`, `2.1mo`）。
    /// 【边界条件】：极小正值保底显示 `1m`。
    /// 【副作用说明】：纯函数。
    nonisolated public static func formatIntervalDays(_ days: Double) -> String {
        let safeDays = max(0.0, days)
        if safeDays < (1.0 / 24.0) {
            let minutes = max(1, Int((safeDays * 1440.0).rounded()))
            return "\(minutes)m"
        }
        if safeDays < 1.0 {
            let hours = max(1, Int((safeDays * 24.0).rounded()))
            return "\(hours)h"
        }
        if safeDays < 10.0 {
            return String(format: "%.1fd", safeDays)
        }
        if safeDays < 30.0 {
            return "\(Int(safeDays.rounded()))d"
        }
        if safeDays < 365.0 {
            let months = safeDays / 30.0
            return String(format: "%.1fmo", months)
        }
        let years = safeDays / 365.0
        return String(format: "%.1fy", years)
    }

    // MARK: - 卡片确定性播种与 Markdown 报告拼装

    /// 【业务意图】：为一节 `FeynmanLesson` 构造确定性的双面主动回忆卡片集合（概念微复述 + 故障机理 + 第一性原理）。
    /// 【边界条件】：使用 FNV-1a 128 位哈希生成确定性 `UUID`，确保跨设备跨进程重建映射一致不重复。
    /// 【副作用说明】：纯函数。
    nonisolated public static func buildCards(
        for lesson: FeynmanLesson,
        initialDueDate: Date
    ) -> [RecallCard] {
        let teachBackCard = RecallCard(
            id: deterministicUUID(seed: "\(lesson.id)::\(RecallPromptKind.teachBackMicroPrompt.rawValue)"),
            lessonID: lesson.id,
            module: lesson.module,
            promptKind: .teachBackMicroPrompt,
            frontQuestion: "\(lesson.coreQuestion)\n\nExplain the causal mechanism in plain English without hiding behind formulas.",
            backAnchorExplanation: lesson.rubric.modelMasterAnswer,
            targetAudience: lesson.defaultAudience,
            dueDate: initialDueDate
        )

        let faultCard = RecallCard(
            id: deterministicUUID(seed: "\(lesson.id)::\(RecallPromptKind.faultSymptomIdentification.rawValue)"),
            lessonID: lesson.id,
            module: lesson.module,
            promptKind: .faultSymptomIdentification,
            frontQuestion: "Fault Autopsy — \(lesson.faultChallenge.title):\n\(lesson.faultChallenge.brokenSubsystemDescription)\n\nWhat physical assumption broke?",
            backAnchorExplanation: lesson.faultChallenge.postMortemExplanation,
            targetAudience: lesson.defaultAudience,
            dueDate: initialDueDate
        )

        let firstPrinciplesCard = RecallCard(
            id: deterministicUUID(seed: "\(lesson.id)::\(RecallPromptKind.firstPrinciplesWhy.rawValue)"),
            lessonID: lesson.id,
            module: lesson.module,
            promptKind: .firstPrinciplesWhy,
            frontQuestion: "First Principles — \(lesson.title):\nGiven \(lesson.keyEquationDisplay), why does this physical relationship hold?",
            backAnchorExplanation: lesson.intuitionBet.revealExplanation,
            targetAudience: lesson.defaultAudience,
            dueDate: initialDueDate
        )

        return [teachBackCard, faultCard, firstPrinciplesCard]
    }

    private nonisolated static func deterministicUUID(seed: String) -> UUID {
        let bytes = Array(seed.utf8)
        var h1: UInt64 = 0xcbf2_9ce4_8422_2325
        var h2: UInt64 = 0x8422_2325_cbf2_9ce4
        let prime: UInt64 = 0x0000_0100_0000_01b3

        for (idx, byte) in bytes.enumerated() {
            h1 ^= UInt64(byte)
            h1 = h1 &* prime
            h2 ^= UInt64(byte) &+ UInt64(idx * 31)
            h2 = (h2 << 7) | (h2 >> 57)
            h2 = h2 &* prime
        }

        var uuidBytes: [UInt8] = withUnsafeBytes(of: h1.bigEndian) { Array($0) }
            + withUnsafeBytes(of: h2.bigEndian) { Array($0) }
        // 规范设置为 RFC 4122 v4 兼容布局位
        uuidBytes[6] = (uuidBytes[6] & 0x0F) | 0x40
        uuidBytes[8] = (uuidBytes[8] & 0x3F) | 0x80
        return UUID(uuid: (
            uuidBytes[0], uuidBytes[1], uuidBytes[2], uuidBytes[3],
            uuidBytes[4], uuidBytes[5], uuidBytes[6], uuidBytes[7],
            uuidBytes[8], uuidBytes[9], uuidBytes[10], uuidBytes[11],
            uuidBytes[12], uuidBytes[13], uuidBytes[14], uuidBytes[15]
        ))
    }

    private func composeMarkdownDossier(
        generatedAt: Date,
        totalLessons: Int,
        masteredCount: Int,
        averageClarityScore: Double,
        dueRecallCount: Int,
        totalRecallCards: Int,
        calibrationReport: CalibrationAnalysisReport,
        summaries: [DossierLessonSummary],
        lessons: [FeynmanLesson]
    ) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let dateString = formatter.string(from: generatedAt)

        var lines: [String] = []
        lines.append("# Apsis Observatory — Feynman Mastery & Recall Dossier")
        lines.append("")
        lines.append("- **Generated At (UTC)**: `\(dateString)`")
        lines.append("- **App Version**: `\(appVersion)`")
        lines.append("- **Mastered Lessons**: `\(masteredCount) / \(totalLessons)`")
        lines.append(String(format: "- **Mean Best Clarity Score**: `%.1f%%`", averageClarityScore))
        lines.append("- **Spaced Recall Deck (`\(scheduler.algorithmName)`)**: `\(dueRecallCount)` due / `\(totalRecallCards)` total cards")
        lines.append(
            String(
                format: "- **Metacognitive Brier Score**: `%.4f` (ECE `%.1f%%`, Calibration Accuracy `%d%%`)",
                calibrationReport.brierScore,
                calibrationReport.expectedCalibrationError * 100.0,
                calibrationReport.calibrationAccuracyPercent
            )
        )
        lines.append("")
        lines.append("## 1. Metacognitive Calibration Audit")
        lines.append("")
        lines.append(calibrationAnalyzer.diagnosticSummary(for: calibrationReport))
        lines.append("")
        lines.append("| Confidence Bin | Samples | Hits | Expected | Observed Accuracy | Calibration Gap |")
        lines.append("| :--- | :---: | :---: | :---: | :---: | :---: |")
        for bucket in calibrationReport.buckets {
            if bucket.sampleCount == 0 {
                lines.append("| \(bucket.bucketRangeLabel) | 0 | 0 | — | — | — |")
            } else {
                lines.append(
                    String(
                        format: "| %@ | %d | %d | %.0f%% | %.0f%% | %.1f%% |",
                        bucket.bucketRangeLabel,
                        bucket.sampleCount,
                        bucket.correctCount,
                        bucket.expectedConfidenceFraction * 100.0,
                        bucket.observedAccuracyFraction * 100.0,
                        bucket.calibrationGapFraction * 100.0
                    )
                )
            }
        }
        lines.append("")
        lines.append("## 2. Curriculum Progress by Module")
        lines.append("")

        let summaryByID = Dictionary(summaries.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for module in FeynmanModuleKind.allCases.sorted(by: { $0.moduleOrder < $1.moduleOrder }) {
            let moduleLessons = lessons.filter { $0.module == module }
            guard !moduleLessons.isEmpty else { continue }
            lines.append("### Module \(module.moduleOrder): \(module.title)")
            lines.append("")
            lines.append("| Lesson | Title | Stage | Best Clarity | Bet Confidence |")
            lines.append("| :--- | :--- | :--- | :---: | :---: |")
            for lesson in moduleLessons {
                let item = summaryByID[lesson.id]
                let stage = item?.stageTitle ?? FeynmanStageKind.predict.displayTitle
                let clarity = item.map { String(format: "%.0f%%", $0.bestClarityScore) } ?? "0%"
                let betStatus: String
                if let item, let correct = item.predictionWasCorrect {
                    betStatus = "\(item.predictionConfidencePercent)% (\(correct ? "Hit" : "Miss"))"
                } else {
                    betStatus = "Pending"
                }
                lines.append("| `\(lesson.id)` | \(lesson.title) | \(stage) | \(clarity) | \(betStatus) |")
            }
            lines.append("")
        }

        lines.append("## 3. Next Recommended Focus")
        lines.append("")
        if let nextUnmastered = summaries.first(where: { $0.masteredAt == nil }) {
            lines.append("- **Next Curriculum Milestone**: Continue `\(nextUnmastered.id)` — *\(nextUnmastered.title)* (currently at `\(nextUnmastered.stageTitle)`).")
        } else {
            lines.append("- **Curriculum Complete**: All available observatory modules are mastered. Keep FSRS recall intervals fresh!")
        }
        if dueRecallCount > 0 {
            lines.append("- **Spaced Recall Queue**: Complete your `\(dueRecallCount)` due recall prompt(s) to preserve 90% target retention.")
        }
        return lines.joined(separator: "\n")
    }

    private func playReviewSensoryCue(for grade: RecallGrade) async throws {
        let settings = try await repository.loadSettings()
        let hapticsOn = settings?.hapticsEnabled ?? true
        let acousticsOn = settings?.acousticsEnabled ?? true

        switch grade {
        case .again:
            if hapticsOn { await tactileEngine.playCue(.faultHazardPulse, intensity: 0.78) }
            if acousticsOn { await acousticSynth.playHarmonicCue(.faultChime, frequencyHz: 293.66, amplitude: 0.38) }
        case .hard:
            if hapticsOn { await tactileEngine.playCue(.vernierSnapDetent, intensity: 0.65) }
            if acousticsOn { await acousticSynth.playHarmonicCue(.caliperTick, frequencyHz: 493.88, amplitude: 0.35) }
        case .good:
            if hapticsOn { await tactileEngine.playCue(.predicateLockConfirm, intensity: 0.78) }
            if acousticsOn { await acousticSynth.playHarmonicCue(.focusHarmonic, frequencyHz: 587.33, amplitude: 0.42) }
        case .easy:
            if hapticsOn { await tactileEngine.playCue(.predicateLockConfirm, intensity: 0.92) }
            if acousticsOn { await acousticSynth.playHarmonicCue(.focusHarmonic, frequencyHz: 698.46, amplitude: 0.48) }
        }
    }
}

private extension LessonProgressRecord {
    var hasAnyEngagement: Bool {
        lockedPredictionOptionID != nil
            || simulationRunCount > 0
            || faultAttempts > 0
            || !latestTeachBackDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || masteredAt != nil
    }
}
