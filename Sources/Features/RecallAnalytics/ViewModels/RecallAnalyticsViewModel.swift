import Foundation
import Observation

/// 【职责说明】：管理主动回忆复习会话状态机、作答前自信押注（25/50/75/95%）、FSRS 四档评分流转、元认知校准曲线与六模块雷达统计的主视图模型。
/// 【设计模式】：MVVM 视图模型（@Observable @MainActor）+ 领域门面协调器。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)、迪米特法则(LoD)与 Swift 6 严格并发安全规范。
@Observable
@MainActor
public final class RecallAnalyticsViewModel {
    // MARK: - 依赖门面与可测试时钟

    private let recallFacade: ObservatoryRecallFacade
    private let coachingFacade: FeynmanCoachingFacade
    private let clock: any ClockProtocol

    // MARK: - 仪表盘快照与模块聚合遥测

    /// 当前活跃的间隔重复记忆与校准统计仪表盘全景快照。
    public private(set) var dashboardSnapshot: RecallDashboardSnapshot?
    /// 全量 36 课进度记录映射，用于计算六大模块综合掌握率与清晰度均分。
    public private(set) var progressByLessonID: [String: LessonProgressRecord] = [:]
    /// 六大物理模块的雷达/柱状分析投影列表。
    public private(set) var moduleAnalytics: [ModuleMasteryAnalyticsItem] = []

    // MARK: - 主动回忆翻卡与自信度押注交互状态

    /// 当学习者从未来队列主动点选提前练习卡片时保存的目标卡片 ID；为 `nil` 时自动取最紧急到期队列首张。
    public private(set) var practiceOverrideCardID: UUID?
    /// 卡片是否已翻转至背面显示物理锚点答案与四档 FSRS 评分键。
    public private(set) var isCardFlipped: Bool = false
    /// 学习者在翻卡揭示答案前选定的主观自信度百分比（`25`、`50`、`75` 或 `95`）。
    public private(set) var selectedConfidencePercent: Int?
    /// 翻卡后锁定当前自信度押注以防事后偷改校准样本。
    public private(set) var isConfidenceLocked: Bool = false
    /// 当用户未选择自信度便尝试翻卡时短暂点亮提示脉冲标记。
    public private(set) var confidenceSelectionPromptActive: Bool = false
    /// 最近一次完成评分提交的反馈横幅摘要。
    public private(set) var lastReviewBanner: RecallLastReviewBanner?

    // MARK: - 分析图表与调度清单筛选交互状态

    /// 在校准曲线上被用户点选检视细节的 10% 分桶索引（`0...9`）。
    public var selectedCalibrationBucketIndex: Int?
    /// 六模块掌握度图表显示形态（六角雷达图 / 横向条形图）。
    public var chartMode: ModuleAnalyticsChartMode = .radar
    /// FSRS 调度列表筛选条件（全部 / 仅到期 / 仅已排期）。
    public var scheduleFilter: RecallScheduleFilter = .all
    /// 可选按物理主题模块过滤调度列表。
    public var moduleFilter: FeynmanModuleKind?
    /// 最新生成的学习档案报告（供复习中心一键导出查验）。
    public private(set) var exportedDossier: StudyDossierPayload?
    /// 学习档案弹窗开关。
    public var isDossierSheetPresented: Bool = false

    // MARK: - 加载与错误处理状态

    /// 指示正在从门面加载仪表盘。
    public private(set) var isLoading: Bool = false
    /// 指示正在提交 FSRS 评分并刷新小组件。
    public private(set) var isSubmittingReview: Bool = false
    /// 最近一次异步操作异常的纯英文提示信息。
    public var errorMessage: String?

    /// 【业务意图】：初始化复习分析中心视图模型，严格通过门面和时钟协议解耦底层存储。
    /// 【边界条件】：不于初始化期间执行阻塞磁盘 I/O，保留零样本空模块占位状态供首帧安全渲染。
    /// 【副作用说明】：纯依赖赋值与静态 6 模块初始结构填充。
    public init(
        recallFacade: ObservatoryRecallFacade,
        coachingFacade: FeynmanCoachingFacade,
        clock: any ClockProtocol = SystemClock()
    ) {
        self.recallFacade = recallFacade
        self.coachingFacade = coachingFacade
        self.clock = clock
        self.moduleAnalytics = Self.buildModuleAnalytics(
            lessons: recallFacade.allCurriculumLessons(),
            progressByID: [:],
            allCards: []
        )
    }

    // MARK: - 派生计算属性（向视图提供零耦合投影）

    /// 当前主动回忆交互台上正在展示的卡片投影（优先取用户显式选中练习卡，否则取紧急度最高到期卡）。
    public var activeCardPresentation: RecallCardPresentation? {
        guard let snapshot = dashboardSnapshot else { return nil }
        if let overrideID = practiceOverrideCardID,
           let matched = snapshot.allCards.first(where: { $0.id == overrideID }) {
            return matched
        }
        return snapshot.dueCards.first
    }

    /// 根据 `scheduleFilter` 与 `moduleFilter` 实时筛选并排好序的 FSRS 调度队列清单。
    public var filteredScheduleCards: [RecallCardPresentation] {
        guard let snapshot = dashboardSnapshot else { return [] }
        let baseList: [RecallCardPresentation]
        switch scheduleFilter {
        case .all:
            baseList = snapshot.dueCards + snapshot.upcomingCards
        case .dueNow:
            baseList = snapshot.dueCards
        case .upcoming:
            baseList = snapshot.upcomingCards
        }
        guard let moduleFilter else { return baseList }
        return baseList.filter { $0.card.module == moduleFilter }
    }

    /// 用于在视图中展示时间倒计时而不调用系统 `Date()` 的安全参考时间点。
    public var referenceTimestamp: Date {
        dashboardSnapshot?.generatedAt ?? clock.now
    }

    /// 当日已完成主动回忆复习的卡片次数（未加载快照时安全返回 `0`）。
    public var reviewedTodayCount: Int {
        dashboardSnapshot?.reviewedTodayCount ?? 0
    }

    /// 【业务意图】：通过复习门面按 FSRS v4.5 幂律曲线计算给定稳定性与间隔天数后的预期保持率，解除视图对核心物理常量的直接耦合。
    /// 【边界条件】：参数由门面钳制至非负有效区间，返回值位于 `[0.0, 1.0]`。
    /// 【副作用说明】：纯计算转发，无状态副作用。
    public func projectedRetrievability(stabilityDays: Double, elapsedDays: Double) -> Double {
        recallFacade.projectedRetrievability(stabilityDays: stabilityDays, elapsedDays: elapsedDays)
    }

    /// 【业务意图】：通过复习门面将 FSRS 浮点间隔天数格式化为面向英文界面的简洁时间尺度文案（如 `14m`、`3.7d`、`2.1mo`），消除视图层对门面静态方法的直接依赖。
    /// 【边界条件】：极小正值保底输出 `1m`，负值钳制为零。
    /// 【副作用说明】：纯计算转发，无状态副作用。
    public func formatIntervalDays(_ days: Double) -> String {
        ObservatoryRecallFacade.formatIntervalDays(days)
    }

    /// 【业务意图】：通过复习门面按课程编号检索完整课纲对象，向卡片视图提供公式展示等只读元数据。
    /// 【边界条件】：未知课程编号安全返回 `nil`。
    /// 【副作用说明】：只读检索，不触达全局单例。
    public func lesson(for lessonID: String) -> FeynmanLesson? {
        recallFacade.curriculumLesson(id: lessonID)
    }

    /// 当前在置信度校准曲线上选中的统计分桶（若无显式选中则默认返回首个有样本的高关注分桶）。
    public var inspectedCalibrationBucket: CalibrationBucketStats? {
        guard let buckets = dashboardSnapshot?.calibrationReport.buckets else { return nil }
        if let index = selectedCalibrationBucketIndex,
           buckets.indices.contains(index) {
            return buckets[index]
        }
        return buckets.last(where: { $0.sampleCount > 0 })
    }

    // MARK: - 核心加载与卡组解锁方法

    /// 【业务意图】：异步加载 FSRS 记忆队列、元认知校准报告及 36 课掌握进度，同步刷新六模块分析矩阵。
    /// 【边界条件】：若 `syncFullDeck` 为 `true` 则先把全部 36 课记忆种子播种入库；错误全部显式呈现到 `errorMessage`。
    /// 【副作用说明】：必要时同步初始卡片种子到仓库并更新所有观察状态。
    public func loadDashboard(syncFullDeck: Bool = false) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let catalog = recallFacade.allCurriculumLessons()
            if syncFullDeck {
                _ = try await recallFacade.syncRecallDeck(with: catalog, includeAllLessons: true)
            }
            let snapshot = try await recallFacade.loadRecallDashboard(lessons: catalog)
            let progress = try await coachingFacade.loadAllLessonProgress()

            self.dashboardSnapshot = snapshot
            self.progressByLessonID = progress
            self.moduleAnalytics = Self.buildModuleAnalytics(
                lessons: catalog,
                progressByID: progress,
                allCards: snapshot.allCards
            )

            // 如果显式练习卡片已被消除或不存在，自动回落至到期队首
            if let overrideID = practiceOverrideCardID,
               !snapshot.allCards.contains(where: { $0.id == overrideID }) {
                practiceOverrideCardID = nil
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：一键解锁并播种全部 36 课对应的 144 张主动回忆卡片（方便深度复习或跨模块提前刷题）。
    /// 【边界条件】：幂等防重复播种，已存在的学习稳定性与历史记录绝不丢失。
    /// 【副作用说明】：写入新增卡片并刷新仪表盘。
    public func unlockFullRecallDeck() async {
        await loadDashboard(syncFullDeck: true)
    }

    // MARK: - 主动回忆作答前押注、翻卡与 FSRS 四档评级交互

    /// 【业务意图】：在揭示答案之前选择学习者的主观把握度百分比（25% / 50% / 75% / 95%）。
    /// 【边界条件】：一旦卡片已经翻开锁定自信度（`isConfidenceLocked == true`），禁止再事后更改押注，保证元认知校准科学无偏。
    /// 【副作用说明】：更新 `selectedConfidencePercent` 并清除缺失提示。
    public func selectConfidenceBet(_ percent: Int) {
        guard !isConfidenceLocked else { return }
        let clamped = min(95, max(25, percent))
        selectedConfidencePercent = clamped
        confidenceSelectionPromptActive = false
    }

    /// 【业务意图】：锁定已选定的事前自信度押注并将主动回忆卡片翻转至背面展示答案与 FSRS 预览间隔按钮。
    /// 【边界条件】：若尚未选择任何押注档位，则激活提示信号阻止未押注偷看答案，要求先诚实下注。
    /// 【副作用说明】：设置 `isConfidenceLocked = true` 与 `isCardFlipped = true`。
    public func flipActiveCardAndLockBet() {
        guard activeCardPresentation != nil else { return }
        guard selectedConfidencePercent != nil else {
            confidenceSelectionPromptActive = true
            return
        }
        isConfidenceLocked = true
        isCardFlipped = true
        confidenceSelectionPromptActive = false
    }

    /// 【业务意图】：在尚未提交评分前允许学习者切回正面重新审视题干与方程提示（保持先前锁定的自信度不可篡改）。
    /// 【边界条件】：仅在 `isCardFlipped == true` 时有效。
    /// 【副作用说明】：切换 `isCardFlipped = false`。
    public func returnToCardFront() {
        guard isCardFlipped else { return }
        isCardFlipped = false
    }

    /// 【业务意图】：提交 FSRS 四档记忆评分（Again / Hard / Good / Easy），更新卡片稳定性 $S$、难度 $D$、校准样本与小组件快照。
    /// 【边界条件】：防重入保护；提交成功后自动重置翻卡与押注状态以平滑衔接下一张到期卡片。
    /// 【副作用说明】：持久化最新复习卡片、追加校准样本、发布领域事件并刷新全部图表与横幅提示。
    public func submitReview(grade: RecallGrade) async {
        guard !isSubmittingReview, let card = activeCardPresentation else { return }
        isSubmittingReview = true
        errorMessage = nil
        defer { isSubmittingReview = false }

        do {
            let catalog = recallFacade.allCurriculumLessons()
            let outcome = try await recallFacade.submitReview(
                cardID: card.id,
                grade: grade,
                confidencePercent: selectedConfidencePercent,
                lessons: catalog
            )
            let progress = try await coachingFacade.loadAllLessonProgress()

            self.dashboardSnapshot = outcome.dashboard
            self.progressByLessonID = progress
            self.moduleAnalytics = Self.buildModuleAnalytics(
                lessons: catalog,
                progressByID: progress,
                allCards: outcome.dashboard.allCards
            )
            self.lastReviewBanner = RecallLastReviewBanner(
                lessonID: card.card.lessonID,
                grade: grade,
                scheduledIntervalText: outcome.formattedScheduledInterval,
                calibrationAccuracyPercent: outcome.calibrationReport.hasSamples
                    ? outcome.calibrationReport.calibrationAccuracyPercent
                    : 0,
                dueRemainingCount: outcome.dueRemainingCount
            )

            // 清空当前卡的会话态并退回队首待复习卡
            self.practiceOverrideCardID = nil
            resetActiveCardSessionState()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：从调度列表或空队列状态加载指定卡片（例如未到期卡片）进入主动回忆交互台进行提前练习。
    /// 【边界条件】：自动重置翻卡与押注状态；如果卡片不存在则安全忽略。
    /// 【副作用说明】：更新 `practiceOverrideCardID` 并重置作答前押注。
    public func practiceCardImmediately(_ presentation: RecallCardPresentation) {
        practiceOverrideCardID = presentation.id
        resetActiveCardSessionState()
    }

    /// 【业务意图】：取消提前练习指定卡片，返回默认紧急度最高的到期队列首张卡。
    /// 【边界条件】：无。
    /// 【副作用说明】：置空 `practiceOverrideCardID` 并重置翻卡状态。
    public func resumeDueQueueOrder() {
        practiceOverrideCardID = nil
        resetActiveCardSessionState()
    }

    /// 【业务意图】：在学习者点选校准图某个自信区间分桶时锁定或取消检视该桶详细统计数据。
    /// 【边界条件】：再次点击同一索引自动取消选中，安全钳制索引至 `0...9`。
    /// 【副作用说明】：更新 `selectedCalibrationBucketIndex`。
    public func toggleCalibrationBucketInspection(_ index: Int) {
        guard (0..<10).contains(index) else { return }
        if selectedCalibrationBucketIndex == index {
            selectedCalibrationBucketIndex = nil
        } else {
            selectedCalibrationBucketIndex = index
        }
    }

    /// 【业务意图】：生成面向复习与校准汇报的英文 Markdown Study Dossier 并开启预览抽屉。
    /// 【边界条件】：异常统一记录到 `errorMessage`。
    /// 【副作用说明】：读取仓库汇总档案并弹出 `isDossierSheetPresented`。
    public func compileAndPresentDossier() async {
        errorMessage = nil
        do {
            let dossier = try await recallFacade.generateStudyDossier(lessons: recallFacade.allCurriculumLessons())
            self.exportedDossier = dossier
            self.isDossierSheetPresented = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：关闭最近一次复习提交的反馈横幅。
    /// 【边界条件】：无。
    /// 【副作用说明】：置空 `lastReviewBanner`。
    public func dismissReviewBanner() {
        lastReviewBanner = nil
    }

    // MARK: - 私有状态复位与六模块分析汇总

    private func resetActiveCardSessionState() {
        isCardFlipped = false
        selectedConfidencePercent = nil
        isConfidenceLocked = false
        confidenceSelectionPromptActive = false
    }

    /// 【业务意图】：按课程顺序汇总六大模块已掌握课时、进行中课时、费曼平均清晰度及对应 FSRS 卡片数量与首条未掌握入口。
    /// 【边界条件】：无任何卡片或进度记录时仍完整生成 6 条空模块统计项。
    /// 【副作用说明】：纯静态聚合函数。
    private static func buildModuleAnalytics(
        lessons allLessons: [FeynmanLesson],
        progressByID: [String: LessonProgressRecord],
        allCards: [RecallCardPresentation]
    ) -> [ModuleMasteryAnalyticsItem] {
        return FeynmanModuleKind.allCases
            .sorted { $0.moduleOrder < $1.moduleOrder }
            .map { module in
                let moduleLessons = allLessons
                    .filter { $0.module == module }
                    .sorted { $0.orderInModule < $1.orderInModule }
                let moduleCards = allCards.filter { $0.card.module == module }

                var mastered = 0
                var inProgress = 0
                var clarityScores: [Double] = []
                var firstUnmasteredID: String?

                for lesson in moduleLessons {
                    let record = progressByID[lesson.id]
                    if record?.currentStage == .mastered || record?.masteredAt != nil {
                        mastered += 1
                    } else {
                        if firstUnmasteredID == nil {
                            firstUnmasteredID = lesson.id
                        }
                        if let record,
                           record.lockedPredictionOptionID != nil
                            || record.simulationRunCount > 0
                            || record.faultAttempts > 0
                            || !record.latestTeachBackDraft.isEmpty {
                            inProgress += 1
                        }
                    }
                    if let best = record?.bestClarityScore, best > 0.0 {
                        clarityScores.append(best)
                    }
                }

                let meanClarity = clarityScores.isEmpty
                    ? 0.0
                    : clarityScores.reduce(0.0, +) / Double(clarityScores.count)

                let dueCount = moduleCards.filter(\.isDue).count
                let nonNewCards = moduleCards.filter { $0.card.memoryState != .newCard && $0.card.stabilityDays > 0.0 }
                let meanStability = nonNewCards.isEmpty
                    ? 0.0
                    : nonNewCards.reduce(0.0) { $0 + $1.card.stabilityDays } / Double(nonNewCards.count)
                let meanR = moduleCards.isEmpty
                    ? 0.0
                    : moduleCards.reduce(0.0) { $0 + $1.retrievabilityFraction } / Double(moduleCards.count)

                let targetID = firstUnmasteredID ?? moduleLessons.first?.id ?? "ORB-01"

                return ModuleMasteryAnalyticsItem(
                    module: module,
                    totalLessons: max(1, moduleLessons.count),
                    masteredLessons: mastered,
                    inProgressLessons: inProgress,
                    meanClarityScore: meanClarity,
                    totalRecallCards: moduleCards.count,
                    dueRecallCards: dueCount,
                    meanStabilityDays: meanStability,
                    meanRetrievabilityFraction: meanR,
                    recommendedLessonID: targetID
                )
            }
    }
}
