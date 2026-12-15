import Foundation
import Observation

/// 【职责说明】：费曼教学工作坊核心视图模型，统一编排五阶段状态流转、直觉押注锁定、仿真跨台桥接、故障验尸、离线清晰度诊断、词级示范对比与 `CommandHistoryStack` 撤销重做。
/// 【设计模式】：MVVM 视图模型 + 外观消费者（Facade Consumer）+ 命令发起者（Command Invoker）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)、迪米特法则(LoD)与 Swift 6 `@Observable @MainActor` 严格并发规范。
@Observable
@MainActor
public final class FeynmanStudioViewModel {
    private let coachingFacade: FeynmanCoachingFacade
    private let commandStack: CommandHistoryStack
    private let clock: any ClockProtocol

    /// 全量可用费曼课程目录（默认来自 `ApsisCurriculumCatalog.allLessons` 全部 36 课）。
    public let curriculumLessons: [FeynmanLesson]
    private let studyExtensionsByID: [String: LessonStudyExtension]
    /// 指示是否处于 UI 自动化费曼展示启动模式（由外部注入，避免视图直接探测进程参数）。
    public let isDemoShowcase: Bool

    /// 当前正在研习的课程实体。
    public private(set) var selectedLesson: FeynmanLesson
    /// 当前课程的伴生定量推导、科学史与前置依赖扩展档案。
    public private(set) var selectedStudyExtension: LessonStudyExtension?
    /// 来自门面的最新学习会话权威快照。
    public private(set) var session: FeynmanLessonSessionSnapshot?
    /// 全量 36 课持久化进度缓存，用于课程浏览器进度环与前置门禁呈现。
    public private(set) var allProgressByLessonID: [String: LessonProgressRecord] = [:]

    /// 当前主界面展示的阶段视图（默认跟随 `session.currentStage`，允许已通关用户安全回看早先阶段对比卡片）。
    public var displayedStage: FeynmanStageKind = .predict
    /// 指示是否正在加载或执行异步门面请求。
    public private(set) var isBusy: Bool = false
    /// 非阻断式结构化错误提示横幅。
    public var errorBanner: FeynmanErrorBannerState?

    // MARK: - 阶段 1：直觉押注状态

    /// 用户在第 1 阶段当前高亮待锁定的假说选项 ID。
    public var pendingOptionID: String?
    /// 用户选择的自信度百分比（25 / 50 / 75 / 95）。
    public var pendingConfidencePercent: Int = 75

    // MARK: - 阶段 2：仿真与推导状态

    /// 嵌入式物理示意图蓝图规格。
    public private(set) var schematicSpec: FeynmanSimulationSchematicSpec
    /// 第 2 阶段与右栏中已逐步展开的定量演算步骤数量。
    public var revealedDerivationStepCount: Int = 1

    // MARK: - 阶段 3：故障验尸状态

    /// 进入故障验尸阶段的时钟时间点，用于测量真实排障耗时。
    private var faultEnteredAt: Date?
    /// 用户最近点选的故障修复方案索引。
    public var selectedFaultFixIndex: Int?
    /// 已尝试并验证为错误的修复索引集合（以珊瑚红标记排除）。
    public private(set) var ruledOutFaultIndices: Set<Int> = []
    /// 最新故障提交结果（包含正确与否反馈与深度物理解析）。
    public private(set) var faultOutcome: FaultDiagnosisOutcome?

    // MARK: - 阶段 4 & 5：费曼复述、清晰度高亮与词级对比状态

    /// 编辑器实时绑定的草稿正文（受 `CommandHistoryStack` 撤销/重做管理）。
    public private(set) var draftText: String = ""
    /// 当前选定的目标受众画像。
    public private(set) var selectedAudience: AudienceProfile = .curiousTeen
    /// 第 4 阶段工作区模式页签（诊断与编辑 / 纯净写作 / 黄金示范差异）。
    public var teachBackMode: FeynmanTeachBackMode = .lensAndCompose
    /// 词级差分对照展示样式（合并内联 / 并排对照）。
    public var diffViewStyle: FeynmanDiffViewStyle = .inlineMerged
    /// 上一次执行 `evaluateTeachBackDraft()` 时的文本快照，保证 `InlineHighlightedProseView` 高亮偏移严格对齐。
    public private(set) var evaluatedProseSnapshot: String = ""
    /// 最新一次费曼清晰度评测与 LCS 差异结果。
    public private(set) var latestEvaluationOutcome: TeachBackEvaluationOutcome?
    /// 历史最近一次评测得分（用于计算得分变化增量 `deltaPoints`）。
    public private(set) var previousEvaluationScore: Double?
    /// 黄金示范词级差分片段列表（仅在至少评测一次后解锁展示）。
    public private(set) var wordDiffSegments: [WordDiffSegment] = []
    /// 指示学习者是否已提交过至少一次真实复述尝试（守护黄金示范防作弊锁）。
    public private(set) var hasSubmittedTeachBackAttempt: Bool = false
    /// 本课修订过程中的历次清晰度评测轨迹记录，用于绘制进步折线图。
    public private(set) var evaluationHistory: [FeynmanEvaluationAttemptEntry] = []

    // MARK: - 课程浏览器与检视面板 UI 状态

    /// 当前检视栏激活页签。
    public var inspectorTab: FeynmanInspectorTab = .diagnostics
    /// 课程浏览器中的检索关键字。
    public var browserSearchQuery: String = ""
    /// 课程浏览器中的模块过滤条件（`nil` 表示全量 6 模块）。
    public var browserModuleFilter: FeynmanModuleKind?
    /// 控制课程选择弹窗显隐。
    public var isLessonBrowserPresented: Bool = false
    /// 控制紧凑屏幕右侧检视弹窗显隐。
    public var isCompactInspectorPresented: Bool = false

    private var commandMutationDepth: Int = 0
    private var isApplyingCommandMutation: Bool { commandMutationDepth > 0 }
    private var isPreparingShowcase: Bool = false
    private var pendingDraftSaveTask: Task<Void, Never>?
    private var activeAudienceTask: Task<Void, Never>?
    private var evaluationRequestNonce: Int = 0
    private var sessionMutationNonce: UInt64 = 0
    private var activeBusyOperations: Int = 0

    /// 【业务意图】：构造费曼教学工作坊视图模型并注入领域门面、课程目录、扩展档案、命令历史栈、可控时钟与展示模式开关。
    /// 【边界条件】：若外部传入空课程列表，自动回退使用 `ApsisCurriculumCatalog.allLessons` 保障至少存在有效首发课程。
    /// 【副作用说明】：初始化内存响应式状态，不主动触发磁盘或网络 I/O。
    public init(
        coachingFacade: FeynmanCoachingFacade,
        curriculumLessons: [FeynmanLesson] = ApsisCurriculumCatalog.allLessons,
        curriculumExtensions: [LessonStudyExtension] = ApsisCurriculumCatalog.allExtensions,
        commandStack: CommandHistoryStack,
        clock: any ClockProtocol = SystemClock(),
        isDemoShowcase: Bool = FeynmanStudioViewModel.detectDemoShowcaseLaunchArgument()
    ) {
        self.coachingFacade = coachingFacade
        let resolvedCatalog = curriculumLessons.isEmpty ? ApsisCurriculumCatalog.allLessons : curriculumLessons
        self.curriculumLessons = resolvedCatalog
        let resolvedExtensions = curriculumExtensions.isEmpty ? ApsisCurriculumCatalog.allExtensions : curriculumExtensions
        let extensionMap = Dictionary(
            resolvedExtensions.map { ($0.lessonID.uppercased(), $0) },
            uniquingKeysWith: { first, _ in first }
        )
        self.studyExtensionsByID = extensionMap
        let initialLesson = resolvedCatalog.first ?? Module1KeplerianOrbitsCurriculum.orb01
        self.selectedLesson = initialLesson
        self.selectedStudyExtension = extensionMap[initialLesson.id.uppercased()]
        self.selectedAudience = initialLesson.defaultAudience
        self.schematicSpec = FeynmanSimulationSchematicSpec.build(for: initialLesson)
        self.commandStack = commandStack
        self.clock = clock
        self.isDemoShowcase = isDemoShowcase
    }

    /// 【业务意图】：从启动参数列表探测是否要求自动进入费曼第 4 阶段示范展示态（`-ui-screen feynman`）。
    /// 【边界条件】：未提供参数或目标非费曼工作坊时返回 `false`，支持单元测试显式传入数组覆盖。
    /// 【副作用说明】：纯函数只读解析。
    public static func detectDemoShowcaseLaunchArgument(
        from arguments: [String] = ProcessInfo.processInfo.arguments
    ) -> Bool {
        guard let idx = arguments.firstIndex(of: "-ui-screen"), idx + 1 < arguments.count else {
            return false
        }
        let value = arguments[idx + 1].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return value == "feynman" || value == "feynmanstudio" || value == "learn"
    }

    // MARK: - 计算属性与展示派生指标

    /// 当前是否处于只读历史阶段回看模式（例如从已锁阶段查看第 1 步揭示对照卡）。
    public var isInspectingNonActiveStage: Bool {
        guard let session else { return false }
        return displayedStage != session.currentStage
    }

    /// 当前底层状态机权威活跃阶段。
    public var activeStage: FeynmanStageKind {
        session?.currentStage ?? .predict
    }

    /// 当前会话总体推进比率（`0.0 ~ 1.0`）。
    public var overallProgressFraction: Double {
        session?.progressFraction ?? 0.0
    }

    /// 构造用于顶部 5 阶段进度带的节点状态模型列表。
    public var stepperItems: [FeynmanStageStepperItem] {
        let current = activeStage
        let record = session?.progressRecord
        let blockers = session?.blockingReasonsForNextStage ?? []
        let canAdvance = session?.canAdvanceToNextStage ?? false
        let nextStage = session?.nextRecommendedStage

        return FeynmanStageKind.allCases.map { stage in
            let isCompletedByRecord = isStageSatisfied(stage, record: record, currentStage: current)
            let status: FeynmanStageNodeStatus
            if stage == displayedStage && stage != current {
                status = .inspectingCompleted
            } else if stage == current {
                status = .active
            } else if isCompletedByRecord || stage.stepIndex < current.stepIndex {
                status = .completed
            } else {
                status = .locked
            }

            let canClickCompleted = status == .completed || status == .inspectingCompleted
            let canClickNext = (stage == nextStage) && canAdvance
            let isInteractive = (stage == current) || canClickCompleted || canClickNext
            let hint: String? = (stage == nextStage && !canAdvance) ? blockers.first : nil

            return FeynmanStageStepperItem(
                stage: stage,
                status: status,
                isInteractive: isInteractive,
                blockerHint: hint
            )
        }
    }

    /// 当前第 1 阶段是否已不可逆锁定直觉押注。
    public var isPredictionLocked: Bool {
        isStageSatisfied(.predict, record: session?.progressRecord, currentStage: activeStage)
    }

    /// 若第 1 阶段已锁定，构建“个人直觉 vs 物理真相”对照揭示摘要。
    public var predictionRevealSummary: FeynmanPredictionRevealSummary? {
        guard let record = session?.progressRecord,
              let lockedID = record.lockedPredictionOptionID,
              record.predictionCommittedAt != nil,
              let chosen = selectedLesson.intuitionBet.options.first(where: { $0.id == lockedID }),
              let truth = selectedLesson.intuitionBet.options.first(where: { $0.isCorrectHypothesis })
        else {
            return nil
        }
        return FeynmanPredictionRevealSummary(
            selectedOption: chosen,
            correctOption: truth,
            confidencePercent: record.predictionConfidencePercent,
            physicalTruthExplanation: selectedLesson.intuitionBet.revealExplanation
        )
    }

    /// 当前第 2 阶段物理仿真谓词是否已经达成认证。
    public var isSimulationVerified: Bool {
        isStageSatisfied(.simulate, record: session?.progressRecord, currentStage: activeStage)
    }

    /// 当前第 3 阶段注入故障是否已定位并恢复标称状态。
    public var isFaultResolved: Bool {
        isStageSatisfied(.diagnoseFault, record: session?.progressRecord, currentStage: activeStage)
    }

    /// 获取当前草稿或最新评测报告中的清晰度诊断报告（优先读刚完成的评测结果，其次读会话记录）。
    public var activeDiagnosticReport: ClarityDiagnosticReport? {
        latestEvaluationOutcome?.report ?? session?.progressRecord.latestDiagnosticReport
    }

    /// 供 `InlineHighlightedProseView` 消费的高亮正文本体（仅当快照偏移与已评测文本严格一致时返回）。
    public var highlightedProseBody: String {
        evaluatedProseSnapshot
    }

    /// 指示用户是否在高亮评估之后修改了草稿内容（提示重新点击评估刷新高亮）。
    public var isHighlightSnapshotStale: Bool {
        guard activeDiagnosticReport != nil else { return false }
        return draftText != evaluatedProseSnapshot
    }

    /// 将当前诊断报告的标注片段转换为 `ProseHighlightSpan` 列表。
    public var highlightedProseSpans: [ProseHighlightSpan] {
        guard !evaluatedProseSnapshot.isEmpty, let report = activeDiagnosticReport else { return [] }
        return FeynmanProseHighlightMapper.mapSpans(from: report.spanFlags, sourceText: evaluatedProseSnapshot)
    }

    /// 最新诊断报告的分项子指标卡片数组。
    public var subscoreMetrics: [FeynmanSubscoreMetric] {
        guard let report = activeDiagnosticReport else { return [] }
        return FeynmanProseHighlightMapper.buildSubscoreMetrics(from: report)
    }

    /// 清晰度圆环仪表盘与上次评测相比的分值变化增量。
    public var clarityScoreDeltaPoints: Int? {
        guard let current = activeDiagnosticReport?.overallClarityScore,
              let previous = previousEvaluationScore
        else {
            return nil
        }
        let delta = Int((current - previous).rounded())
        return delta == 0 ? nil : delta
    }

    /// 当前草稿的实时词数与时长估算（打字期间经由门面统一分词器即时更新）。
    public var liveDraftMetrics: FeynmanLiveDraftMetrics {
        FeynmanLiveDraftMetrics.fromReadability(
            coachingFacade.analyzeReadability(text: draftText),
            rubric: selectedLesson.rubric
        )
    }

    /// 【业务意图】：经由 `FeynmanCoachingFacade` 离线计算当前复述草稿的 Flesch-Kincaid 可读性指标，避免视图层直接耦合底层分词单例。
    /// 【边界条件】：草稿为空时安全返回全零可读度快照。
    /// 【副作用说明】：无副作用。
    public func analyzeDraftReadability() -> ReadabilityMetrics {
        coachingFacade.analyzeReadability(text: draftText)
    }

    /// 【业务意图】：经由 `FeynmanCoachingFacade` 提取三类受众对应的诊断评分策略，供受众比较矩阵视图使用。
    /// 【边界条件】：始终按 `AudienceProfile.allCases` 固定顺序返回全部受众策略。
    /// 【副作用说明】：无副作用。
    public func audienceDiagnosticPolicies() -> [any AudienceDiagnosticPolicyStrategy] {
        coachingFacade.allAudienceDiagnosticPolicies()
    }

    /// 词级差分统计聚合指标。
    public var diffAnalytics: FeynmanDiffAnalytics {
        FeynmanDiffAnalytics.compute(from: wordDiffSegments)
    }

    /// 构建右侧概念检查表列表，结合最新评测命中情况标明缺失机制。
    public var conceptChecklistItems: [FeynmanConceptChecklistItem] {
        let coveredSet = Set(activeDiagnosticReport?.coveredConcepts ?? [])
        return selectedLesson.rubric.requiredConceptGroups.enumerated().map { idx, group in
            let label = coachingFacade.conceptGroupLabel(group)
            let isCovered = coveredSet.contains(label)
            let keywords = Array(group.prefix(3))
            return FeynmanConceptChecklistItem(
                id: idx,
                label: label,
                clueKeywords: keywords,
                isCovered: isCovered
            )
        }
    }

    /// 检查当前草稿是否引用了课程推荐的定量锚点数值/日常尺度（与清晰度引擎共享同一匹配规则）。
    public var anchorCheckItems: [FeynmanAnchorCheckItem] {
        coachingFacade.evaluateAnchorMatches(for: selectedLesson, in: draftText).map { match in
            FeynmanAnchorCheckItem(anchorText: match.anchor, isPresentInDraft: match.matched)
        }
    }

    /// 当前草稿是否允许撤销编辑。
    public var canUndoDraft: Bool {
        commandStack.canUndo
    }

    /// 当前草稿是否允许重做编辑。
    public var canRedoDraft: Bool {
        commandStack.canRedo
    }

    /// 【业务意图】：安全只读暴露当前课程的仿真运行总次数，遵守迪米特法则以隔离内部 `session.progressRecord` 链式细节。
    /// 【边界条件】：会话尚未加载时安全返回 `0`。
    /// 【副作用说明】：纯只读计算属性。
    public var currentSimulationRunCount: Int {
        session?.progressRecord.simulationRunCount ?? 0
    }

    /// 【业务意图】：暴露当前激活课程的只读进度归档快照供成就印章卡片展示，避免视图跨越会话对象深层穿透。
    /// 【边界条件】：未水合会话时返回 `nil`。
    /// 【副作用说明】：纯只读计算属性。
    public var currentProgressRecord: LessonProgressRecord? {
        session?.progressRecord
    }

    /// 当前课程的直接前置基础课程。
    public var prerequisiteLessons: [FeynmanLesson] {
        let ids = selectedStudyExtension?.prerequisiteLessonIDs ?? []
        let lookup = Dictionary(curriculumLessons.map { ($0.id.uppercased(), $0) }, uniquingKeysWith: { first, _ in first })
        return ids.compactMap { lookup[$0.uppercased()] }
    }

    /// 针对本课高风险术语提取的领域词典释义与通俗降维提示列表。
    public var jargonRadarEntries: [JargonTermEntry] {
        coachingFacade.jargonEntries(for: selectedLesson)
    }

    /// 以当前课程为直接前置条件的后续进阶课程。
    public var dependentLessons: [FeynmanLesson] {
        let targetKey = selectedLesson.id.uppercased()
        return curriculumLessons.filter { lesson in
            let prereqs = studyExtensionsByID[lesson.id.uppercased()]?.prerequisiteLessonIDs ?? []
            return prereqs.contains { $0.uppercased() == targetKey }
        }
    }

    /// 经过搜索词与模块过滤后的课程浏览器列表。
    public var filteredCurriculumRows: [FeynmanCurriculumRowSummary] {
        let baseLessons: [FeynmanLesson]
        let trimmedQuery = browserSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if trimmedQuery.isEmpty {
            baseLessons = curriculumLessons
        } else {
            let terms = trimmedQuery.split(whereSeparator: \.isWhitespace).map(String.init)
            baseLessons = curriculumLessons.filter { lesson in
                let haystack = "\(lesson.id) \(lesson.title) \(lesson.module.title) \(lesson.coreQuestion) \(lesson.feynmanHook)"
                    .lowercased()
                return terms.allSatisfy { haystack.contains($0) }
            }
        }

        let moduleFiltered: [FeynmanLesson]
        if let browserModuleFilter {
            moduleFiltered = baseLessons.filter { $0.module == browserModuleFilter }
        } else {
            moduleFiltered = baseLessons
        }

        let masteredSet = Set(
            allProgressByLessonID.values
                .filter { $0.currentStage == .mastered || $0.masteredAt != nil }
                .map(\.lessonID)
        )

        return moduleFiltered.map { lesson in
            let record = allProgressByLessonID[lesson.id]
            let prereqs = studyExtensionsByID[lesson.id.uppercased()]?.prerequisiteLessonIDs ?? []
            let unmet = prereqs.filter { !masteredSet.contains($0) }
            return FeynmanCurriculumRowSummary(
                lesson: lesson,
                currentStage: record?.currentStage ?? .predict,
                bestClarityScore: record?.bestClarityScore ?? 0.0,
                prerequisitesSatisfied: unmet.isEmpty,
                unmetPrerequisiteIDs: unmet,
                isSelected: lesson.id == selectedLesson.id
            )
        }
    }

    /// 全量 36 课中已达成 `.mastered` 的课程数量。
    public var masteredLessonCount: Int {
        allProgressByLessonID.values.filter { $0.currentStage == .mastered || $0.masteredAt != nil }.count
    }

    /// 六大学科模块各自的完成数与进行中课程数统计摘要，用于课程浏览器的赛道概览带。
    public var moduleProgressSummaries: [FeynmanModuleProgressSummary] {
        FeynmanModuleKind.allCases.map { module in
            let moduleLessons = curriculumLessons.filter { $0.module == module }
            var mastered = 0
            var started = 0
            for lesson in moduleLessons {
                if let rec = allProgressByLessonID[lesson.id] {
                    if rec.currentStage == .mastered || rec.masteredAt != nil {
                        mastered += 1
                    }
                    if rec.currentStage != .predict || rec.lockedPredictionOptionID != nil || !rec.latestTeachBackDraft.isEmpty {
                        started += 1
                    }
                }
            }
            return FeynmanModuleProgressSummary(
                module: module,
                totalLessons: moduleLessons.count,
                masteredLessons: mastered,
                startedLessons: started
            )
        }
    }

    // MARK: - 公开业务动作契约

    /// 【业务意图】：加载或刷新指定课程编号的费曼学习会话，若传入 `nil` 则加载当前已选中课程或课程目录首课。
    /// 【边界条件】：若指定 `lessonID` 不在目录内，保持当前有效课程并展示结构化错误提示；绝不吞没仓库读取异常。
    /// 【副作用说明】：从 `FeynmanCoachingFacade` 拉取会话快照与全量课程进度并水合视图状态。
    public func loadSession(forLessonID lessonID: String?) async {
        pendingDraftSaveTask?.cancel()
        pendingDraftSaveTask = nil
        sessionMutationNonce += 1
        let opNonce = sessionMutationNonce
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            let targetLesson: FeynmanLesson
            if let lessonID, !lessonID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let normalizedID = lessonID.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                if let matched = curriculumLessons.first(where: { $0.id.uppercased() == normalizedID }) {
                    targetLesson = matched
                } else {
                    throw ApsisError.lessonNotFound(lessonID: lessonID)
                }
            } else {
                targetLesson = selectedLesson
            }

            let loadedSession = try await coachingFacade.loadSession(for: targetLesson)
            let progressMap = try await coachingFacade.loadAllLessonProgress()
            guard !Task.isCancelled, sessionMutationNonce == opNonce else { return }

            applyLoadedSession(loadedSession, for: targetLesson, progressMap: progressMap)
            errorBanner = nil
        } catch {
            guard !Task.isCancelled, sessionMutationNonce == opNonce else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Session Load Failed")
        }
    }

    /// 【业务意图】：切换当前工作坊激活课程，清空前课撤销历史并加载目标课程完整 5 阶段上下文。
    /// 【边界条件】：取消前序未落盘延迟草稿任务；切换到同一课程仍安全刷新会话状态。
    /// 【副作用说明】：清空 `CommandHistoryStack` 防止跨课误撤销，更新 `selectedLesson` 与全部派生 UI 状态。
    public func selectLesson(id lessonID: String) async {
        let trimmedID = lessonID.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let isValidLessonID = !trimmedID.isEmpty
            && curriculumLessons.contains(where: { $0.id.uppercased() == trimmedID })
        guard isValidLessonID else {
            await loadSession(forLessonID: lessonID)
            return
        }

        pendingDraftSaveTask?.cancel()
        pendingDraftSaveTask = nil
        activeAudienceTask?.cancel()
        activeAudienceTask = nil
        evaluationRequestNonce += 1
        sessionMutationNonce += 1

        let expectedID = trimmedID
        await loadSession(forLessonID: expectedID)
        if errorBanner == nil && selectedLesson.id.uppercased() == expectedID && !Task.isCancelled {
            isLessonBrowserPresented = false
        }
    }

    /// 【业务意图】：当以 UI 自动化展示模式（`-ui-screen feynman`）启动且目标课程为空白初始会话时，自动通过真实门面调用演进第 1~4 阶段并评测示范草稿。
    /// 【边界条件】：仅在会话处于初始 `.predict`、未锁预测且草稿为空时运行，保证幂等性且永不覆盖用户已有学习进度。
    /// 【副作用说明】：调用真实 `FeynmanCoachingFacade` 推进状态、持久化展示数据并填入内联高亮诊断结果与苏格拉底追问。
    public func prepareDemoShowcaseIfNeeded() async {
        guard !isPreparingShowcase else { return }
        isPreparingShowcase = true
        defer { isPreparingShowcase = false }

        if session == nil {
            let showcaseID = curriculumLessons.first(where: { $0.id == "ORB-01" })?.id ?? selectedLesson.id
            await loadSession(forLessonID: showcaseID)
        }

        guard let currentSession = session else { return }
        let record = currentSession.progressRecord
        let isCleanInitialSession = currentSession.currentStage == .predict
            && record.lockedPredictionOptionID == nil
            && record.latestTeachBackDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && record.latestDiagnosticReport == nil

        guard isCleanInitialSession else {
            return
        }

        let opNonce = sessionMutationNonce
        let lesson = selectedLesson
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            let winningOption = lesson.intuitionBet.options.first(where: { $0.isCorrectHypothesis })
                ?? lesson.intuitionBet.options.first

            guard let option = winningOption else { return }

            // 1. 锁定第 1 阶段直觉押注并推进到第 2 阶段
            _ = try await coachingFacade.commitIntuitionBet(
                for: lesson,
                optionID: option.id,
                confidencePercent: 85
            )
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce) else { return }
            _ = try await coachingFacade.advanceStage(
                for: lesson,
                to: .simulate,
                rationale: "Showcase launch progression",
                curriculumLessons: curriculumLessons
            )
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce) else { return }

            // 2. 验证第 2 阶段定量仿真并推进到第 3 阶段
            _ = try await coachingFacade.recordSimulationProgress(
                for: lesson,
                predicateSatisfied: true,
                incrementRunCount: 2
            )
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce) else { return }
            _ = try await coachingFacade.advanceStage(
                for: lesson,
                to: .diagnoseFault,
                rationale: "Showcase launch progression",
                curriculumLessons: curriculumLessons
            )
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce) else { return }

            // 3. 完成第 3 阶段故障验尸并推进到第 4 阶段 Teach-Back
            let resolvedFault = try await coachingFacade.submitFaultDiagnosis(
                for: lesson,
                selectedFixIndex: lesson.faultChallenge.correctFixIndex,
                elapsedSeconds: 18.0
            )
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce) else { return }
            let teachBackSession = try await coachingFacade.advanceStage(
                for: lesson,
                to: .teachBack,
                rationale: "Showcase launch progression",
                curriculumLessons: curriculumLessons
            )
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce) else { return }

            // 4. 注入真实评测草稿，立即展现四色内联高亮、清晰度仪表环、苏格拉底追问与词级对比
            let showcaseDraft = Self.buildShowcaseDraft(for: lesson)
            let evalOutcome = try await coachingFacade.evaluateTeachBack(
                explanation: showcaseDraft,
                for: lesson,
                audience: lesson.defaultAudience
            )
            let progressMap = try await coachingFacade.loadAllLessonProgress()
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce) else { return }

            applyLoadedSession(evalOutcome.session, for: lesson, progressMap: progressMap)
            pendingOptionID = option.id
            pendingConfidencePercent = 85
            faultOutcome = resolvedFault
            selectedFaultFixIndex = lesson.faultChallenge.correctFixIndex
            latestEvaluationOutcome = evalOutcome
            evaluatedProseSnapshot = showcaseDraft
            draftText = showcaseDraft
            selectedAudience = lesson.defaultAudience
            wordDiffSegments = evalOutcome.wordDiffSegments
            hasSubmittedTeachBackAttempt = true
            evaluationHistory = [
                FeynmanEvaluationAttemptEntry(
                    attemptNumber: 1,
                    audience: evalOutcome.report.audience,
                    overallScore: evalOutcome.report.overallClarityScore,
                    wordCount: evalOutcome.report.wordCount,
                    passed: evalOutcome.report.passed,
                    summaryVerdict: evalOutcome.report.summaryVerdict
                )
            ]
            teachBackMode = .lensAndCompose
            displayedStage = teachBackSession.currentStage
            errorBanner = nil
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce) else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Showcase Initialization Failed")
        }
    }

    /// 【业务意图】：在第 1 阶段锁定学习者所选的物理假说选项与自信度百分比，触发真实押注并揭示对照解释。
    /// 【边界条件】：若选项不存在或已锁定，展示门面返回的明确错误横幅而不覆盖已锁内容。
    /// 【副作用说明】：写入押注与元认知校准记录，更新会话快照并停留在本页呈现对照揭示卡。
    public func commitPrediction(optionID: String, confidencePercent: Int) async {
        let requestLesson = selectedLesson
        let opNonce = beginExclusiveSessionMutation()
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            let updated = try await coachingFacade.commitIntuitionBet(
                for: requestLesson,
                optionID: optionID,
                confidencePercent: confidencePercent
            )
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            pendingOptionID = optionID
            pendingConfidencePercent = confidencePercent
            session = updated
            allProgressByLessonID[requestLesson.id] = updated.progressRecord
            errorBanner = nil
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Prediction Lock Rejected")
        }
    }

    /// 【业务意图】：提交第 2 阶段实操仿真实验谓词达标状态；若达标则记录验证次数并顺滑推进到第 3 阶段故障验尸。
    /// 【边界条件】：当 `predicateSatisfied == false` 时仅累计探索计数并提示仍需达成实验定量目标，不会强行越级。
    /// 【副作用说明】：更新持久化进度，并在达标时推进状态机至 `.diagnoseFault`、记录入场时间并切换展示阶段。
    public func verifySimulationAndAdvance(predicateSatisfied: Bool) async {
        let requestLesson = selectedLesson
        let opNonce = beginExclusiveSessionMutation()
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            let recorded = try await coachingFacade.recordSimulationProgress(
                for: requestLesson,
                predicateSatisfied: predicateSatisfied,
                incrementRunCount: 1
            )
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            session = recorded
            allProgressByLessonID[requestLesson.id] = recorded.progressRecord

            if predicateSatisfied && recorded.currentStage == .simulate {
                let advanced = try await coachingFacade.advanceStage(
                    for: requestLesson,
                    to: .diagnoseFault,
                    rationale: "Simulation verification goal satisfied",
                    curriculumLessons: curriculumLessons
                )
                guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
                session = advanced
                allProgressByLessonID[requestLesson.id] = advanced.progressRecord
                displayedStage = advanced.currentStage
                faultEnteredAt = clock.now
                applyPostCommitSyncWarningIfNeeded(advanced)
            } else {
                errorBanner = nil
            }
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Simulation Gate Blocked")
        }
    }

    /// 【业务意图】：在第 3 阶段提交故障根因修复方案，更新尝试次数、排除错误选项并在命中时解锁深度物理解析。
    /// 【边界条件】：选中错误选项不会解锁第 4 阶段，而是将其加入 `ruledOutFaultIndices` 并反馈针对性提示。
    /// 【副作用说明】：调用 `FeynmanCoachingFacade.submitFaultDiagnosis` 并更新 `faultOutcome` 与会话快照。
    public func submitFaultDiagnosis(selectedFixIndex: Int) async {
        let requestLesson = selectedLesson
        let opNonce = beginExclusiveSessionMutation()
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            let elapsed = faultEnteredAt.map { max(0.0, clock.elapsedSeconds(since: $0)) } ?? 0.0
            let outcome = try await coachingFacade.submitFaultDiagnosis(
                for: requestLesson,
                selectedFixIndex: selectedFixIndex,
                elapsedSeconds: elapsed
            )
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            selectedFaultFixIndex = selectedFixIndex
            faultOutcome = outcome
            session = outcome.session
            allProgressByLessonID[requestLesson.id] = outcome.session.progressRecord

            if !outcome.isCorrect {
                ruledOutFaultIndices.insert(selectedFixIndex)
            }
            errorBanner = nil
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Fault Submission Error")
        }
    }

    /// 【业务意图】：对当前 Teach-Back 草稿与选定受众运行纯离线清晰度因果诊断，同步解锁黄金示范词级对比视图。
    /// 【边界条件】：若尚未处于 `.teachBack` 或 `.mastered` 阶段，门面守卫将拒绝并弹出明确提示；空草稿由引擎安全返回零分与起手苏格拉底引导。
    /// 【副作用说明】：刷新 `latestEvaluationOutcome`、`evaluatedProseSnapshot`、`wordDiffSegments`、高亮切片与历史最高分记录。
    public func evaluateTeachBackDraft() async {
        await runTeachBackEvaluation(cancelsActiveAudienceTask: true)
    }

    private func runTeachBackEvaluation(cancelsActiveAudienceTask: Bool) async {
        let lesson = selectedLesson
        let audience = selectedAudience
        let opNonce = beginExclusiveSessionMutation(cancelsActiveAudienceTask: cancelsActiveAudienceTask)
        let requestNonce = evaluationRequestNonce
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            let priorScore = activeDiagnosticReport?.overallClarityScore
            let currentDraft = draftText
            let outcome = try await coachingFacade.evaluateTeachBack(
                explanation: currentDraft,
                for: lesson,
                audience: audience
            )
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce),
                  requestNonce == evaluationRequestNonce,
                  selectedAudience == audience else {
                return
            }
            previousEvaluationScore = priorScore
            latestEvaluationOutcome = outcome
            evaluatedProseSnapshot = currentDraft
            wordDiffSegments = outcome.wordDiffSegments
            hasSubmittedTeachBackAttempt = true
            evaluationHistory.append(
                FeynmanEvaluationAttemptEntry(
                    attemptNumber: evaluationHistory.count + 1,
                    audience: outcome.report.audience,
                    overallScore: outcome.report.overallClarityScore,
                    wordCount: outcome.report.wordCount,
                    passed: outcome.report.passed,
                    summaryVerdict: outcome.report.summaryVerdict
                )
            )
            session = outcome.session
            allProgressByLessonID[lesson.id] = outcome.session.progressRecord

            if teachBackMode == .focusedDraft {
                teachBackMode = .lensAndCompose
            }
            errorBanner = nil
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce),
                  requestNonce == evaluationRequestNonce else {
                return
            }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Clarity Evaluation Failed")
        }
    }

    /// 【业务意图】：响应文本编辑器内容变化，实时刷新字数统计并通过 `CommandHistoryStack` 记录可合并的撤销/重做命令快照。
    /// 【边界条件】：若内容无变化或正处于 Undo/Redo 回滚应用期间，立即短路返回防止无限递归压栈。
    /// 【副作用说明】：更新 `draftText`、向 `commandStack` 压入合并快照命令，并调度防抖异步持久化任务。
    public func updateDraftText(_ newText: String) {
        guard !isApplyingCommandMutation, !isBusy else { return }
        guard newText != draftText else { return }

        activeAudienceTask?.cancel()
        activeAudienceTask = nil
        evaluationRequestNonce += 1

        let previousText = draftText
        draftText = newText

        let lesson = selectedLesson
        let audience = selectedAudience
        let command = coachingFacade.makeTeachBackDraftCommand(
            lesson: lesson,
            beforeDraft: previousText,
            afterDraft: newText,
            audienceProvider: { [weak self] in
                await MainActor.run { self?.selectedAudience ?? audience }
            },
            applyToUI: { [weak self] restoredDraft, savedSnapshot in
                await MainActor.run {
                    self?.applyRestoredDraftFromCommand(restoredDraft, session: savedSnapshot, lessonID: lesson.id)
                }
            }
        )
        commandStack.recordCommitted(command)
        scheduleDebouncedDraftSave(text: newText, lesson: lesson, audience: audience)
    }

    /// 【业务意图】：切换第 4 阶段费曼复述的目标听众画像，并同步更新草稿元信息；若已有文本尝试则即时按新受众口径重新评估。
    /// 【边界条件】：切换同一受众不触发多余操作；若尚未进入可评测阶段则仅持久化受众选择。
    /// 【副作用说明】：更新 `selectedAudience`，保存偏好并在具备草稿与权限时刷新受众诊断得分。
    public func selectAudience(_ audience: AudienceProfile) {
        guard !isBusy, audience != selectedAudience else { return }
        selectedAudience = audience
        activeAudienceTask?.cancel()
        pendingDraftSaveTask?.cancel()
        pendingDraftSaveTask = nil

        let lesson = selectedLesson
        let opNonce = beginExclusiveSessionMutation(cancelsActiveAudienceTask: false)
        let currentDraft = draftText
        let canEvaluateNow = (activeStage == .teachBack || activeStage == .mastered)
            && hasSubmittedTeachBackAttempt
            && !currentDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        activeAudienceTask = Task { [weak self] in
            guard let self, !Task.isCancelled else { return }
            if canEvaluateNow {
                await self.runTeachBackEvaluation(cancelsActiveAudienceTask: false)
            } else {
                self.beginBusyOperation()
                defer { self.endBusyOperation() }
                do {
                    let saved = try await self.coachingFacade.saveTeachBackDraft(
                        currentDraft,
                        for: lesson,
                        audience: audience
                    )
                    guard self.shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce),
                          self.selectedAudience == audience else {
                        return
                    }
                    self.session = saved
                    self.allProgressByLessonID[lesson.id] = saved.progressRecord
                } catch {
                    guard self.shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce),
                          self.selectedAudience == audience else {
                        return
                    }
                    self.errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Audience Switch Failed")
                }
            }
        }
    }

    /// 【业务意图】：校验全部前置实验证据与清晰度门槛后，将当前课程晋升至第 5 阶段 `.mastered` 认证状态并同步桌面小组件。
    /// 【边界条件】：若尚未通过清晰度阈值或存在循环论证/未解故障，严格捕获 `ApsisError` 并在横幅展示具体缺失门禁原因。
    /// 【副作用说明】：调用 `coachingFacade.advanceStage(..., to: .mastered)` 触发礼赞感官反馈与小组件刷新。
    public func completeMastery() async {
        let requestLesson = selectedLesson
        let opNonce = beginExclusiveSessionMutation()
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            let masteredSnapshot = try await coachingFacade.advanceStage(
                for: requestLesson,
                to: .mastered,
                rationale: "Passed Feynman Clarity Diagnostic with \(selectedAudience.displayName)",
                curriculumLessons: curriculumLessons
            )
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            session = masteredSnapshot
            displayedStage = .mastered
            allProgressByLessonID[requestLesson.id] = masteredSnapshot.progressRecord
            applyPostCommitSyncWarningIfNeeded(masteredSnapshot)
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Mastery Criteria Incomplete")
        }
    }

    /// 【业务意图】：将当前课程彻底复位至第 1 阶段初始空白状态，清空旧押注、排障尝试、草稿和撤销栈以供重新精进演练。
    /// 【边界条件】：取消挂起的延迟草稿保存任务并重置所有派生 UI 状态；仅当持久化重置成功后才清空 `CommandHistoryStack`。
    /// 【副作用说明】：覆盖持久化进度为干净初始态并清空 `CommandHistoryStack`。
    public func resetCurrentLesson() async {
        let opNonce = beginExclusiveSessionMutation()
        let targetLesson = selectedLesson
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            let resetSnapshot = try await coachingFacade.resetSession(for: targetLesson)
            guard !Task.isCancelled, sessionMutationNonce == opNonce else { return }
            commandStack.clear(reason: "Reset Feynman lesson \(targetLesson.id)")
            resetTransientLessonUIState()
            applyLoadedSession(resetSnapshot, for: targetLesson, progressMap: allProgressByLessonID)
            allProgressByLessonID[targetLesson.id] = resetSnapshot.progressRecord
            errorBanner = nil
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: targetLesson.id, nonce: opNonce) else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Lesson Reset Failed")
        }
    }

    // MARK: - 附加导航、撤销重做与教学支架交互方法

    /// 【业务意图】：执行单步草稿编辑撤销（Cmd+Z / 工具栏 Undo 按钮）。
    /// 【边界条件】：撤销栈为空或工作台正在繁忙提交状态时安全退避；通过 `beginExclusiveSessionMutation()` 串行化撤销与自动保存/评测操作，且仅在同步恢复文本回调瞬间递增重入锁，绝不在 `await` 期间阻塞用户输入。
    /// 【副作用说明】：恢复上一草稿快照并同步持久化。
    public func undoDraftEdit() async {
        guard !isBusy, commandStack.canUndo else { return }
        let targetLessonID = selectedLesson.id
        let opNonce = beginExclusiveSessionMutation()
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            try await commandStack.undo()
            guard shouldApplyLessonScopedResult(lessonID: targetLessonID, nonce: opNonce) else { return }
            errorBanner = nil
        } catch is CancellationError {
            return
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: targetLessonID, nonce: opNonce) else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Undo Unavailable")
        }
    }

    /// 【业务意图】：执行单步草稿编辑重做（Shift+Cmd+Z / 工具栏 Redo 按钮）。
    /// 【边界条件】：重做栈为空或存在并发关键操作时安全退避；串行化保护避免历史栈竞态与 `await` 期间吞键。
    /// 【副作用说明】：前推恢复草稿并持久化。
    public func redoDraftEdit() async {
        guard !isBusy, commandStack.canRedo else { return }
        let targetLessonID = selectedLesson.id
        let opNonce = beginExclusiveSessionMutation()
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            try await commandStack.redo()
            guard shouldApplyLessonScopedResult(lessonID: targetLessonID, nonce: opNonce) else { return }
            errorBanner = nil
        } catch is CancellationError {
            return
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: targetLessonID, nonce: opNonce) else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Redo Unavailable")
        }
    }

    /// 【业务意图】：在满足当前阶段门禁前提下推进状态机至下一推荐阶段（例如锁定押注后由 Stage 1 迈入 Stage 2，或排障成功后迈入 Stage 4）。
    /// 【边界条件】：若守卫尚未放行，门面抛出错误并自动呈现在 `errorBanner`。
    /// 【副作用说明】：推进 `session.currentStage` 并同步展示阶段 `displayedStage`。
    public func advanceToNextStage() async {
        guard let nextStage = session?.nextRecommendedStage else { return }
        let requestLesson = selectedLesson
        let opNonce = beginExclusiveSessionMutation()
        beginBusyOperation()
        defer { endBusyOperation() }

        do {
            let advanced = try await coachingFacade.advanceStage(
                for: requestLesson,
                to: nextStage,
                rationale: "Learner advanced after clearing stage gate",
                curriculumLessons: curriculumLessons
            )
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            session = advanced
            displayedStage = advanced.currentStage
            allProgressByLessonID[requestLesson.id] = advanced.progressRecord
            if advanced.currentStage == .diagnoseFault {
                faultEnteredAt = clock.now
            }
            applyPostCommitSyncWarningIfNeeded(advanced)
        } catch {
            guard shouldApplyLessonScopedResult(lessonID: requestLesson.id, nonce: opNonce) else { return }
            errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Cannot Advance Stage")
        }
    }

    /// 【业务意图】：响应顶部五阶段进度条点击：允许回看已完成阶段或一键迈入已解锁的下一阶段。
    /// 【边界条件】：严格拒绝跳过未解锁阶段的跳转；对于 `.predict` 等状态机禁止回退的阶段，采用只读回看视图而不篡改校准状态。
    /// 【副作用说明】：更新 `displayedStage` 或合法调用门面推进状态机。
    public func selectStepperStage(_ targetStage: FeynmanStageKind) async {
        let current = activeStage
        if targetStage == current {
            displayedStage = current
            return
        }

        if let next = session?.nextRecommendedStage,
           targetStage == next,
           session?.canAdvanceToNextStage == true {
            if next == .mastered {
                await completeMastery()
            } else {
                await advanceToNextStage()
            }
            return
        }

        let record = session?.progressRecord
        if isStageSatisfied(targetStage, record: record, currentStage: current) || targetStage.stepIndex < current.stepIndex {
            displayedStage = targetStage
        }
    }

    /// 【业务意图】：将因回看早期阶段而切换的展示视图一键切回当前活跃任务阶段。
    /// 【边界条件】：无。
    /// 【副作用说明】：更新 `displayedStage`。
    public func returnToActiveStage() {
        displayedStage = activeStage
    }

    /// 【业务意图】：在草稿末尾追加英文因果连接词或支架短语（全程接入 `CommandHistoryStack` 撤销栈）。
    /// 【边界条件】：自动处理标点衔接空格，避免重复连续插入相同提示词。
    /// 【副作用说明】：触发 `updateDraftText(_:)` 写入可撤销编辑命令。
    public func insertCausalScaffold(_ phrase: String) {
        guard !isBusy else { return }
        let trimmedCurrent = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        let separator: String
        if trimmedCurrent.isEmpty {
            separator = ""
        } else if draftText.hasSuffix(" ") || draftText.hasSuffix("\n") {
            separator = ""
        } else {
            separator = " "
        }
        let nextDraft = draftText + separator + phrase
        updateDraftText(nextDraft)
    }

    /// 【业务意图】：揭示第 2 阶段伴生定量例题的下一步推导过程。
    /// 【边界条件】：最多展开至全部推导步骤总数。
    /// 【副作用说明】：递增 `revealedDerivationStepCount`。
    public func revealNextDerivationStep() {
        let total = selectedStudyExtension?.derivationSteps.count ?? 0
        guard revealedDerivationStepCount < total else { return }
        revealedDerivationStepCount += 1
    }

    /// 【业务意图】：展开当前课程定量例题的全部推导步骤。
    /// 【边界条件】：无步骤时保持 `0`。
    /// 【副作用说明】：设置 `revealedDerivationStepCount`。
    public func revealAllDerivationSteps() {
        revealedDerivationStepCount = selectedStudyExtension?.derivationSteps.count ?? 0
    }

    /// 【业务意图】：关闭当前的错误提示横幅。
    /// 【边界条件】：无。
    /// 【副作用说明】：将 `errorBanner` 置空。
    public func dismissErrorBanner() {
        errorBanner = nil
    }

    /// 【业务意图】：按照拓扑推荐顺序寻找并切换到下一节推荐学习的课程（常用于完成 Mastered 认证后连贯学习）。
    /// 【边界条件】：若当前已是目录末课或全部掌握，循环回到首课。
    /// 【副作用说明】：调用 `selectLesson(id:)` 切换课程。
    public func advanceToNextRecommendedLesson() async {
        let masteredIDs = Set(
            allProgressByLessonID.values
                .filter { $0.currentStage == .mastered || $0.masteredAt != nil }
                .map(\.lessonID)
        )
        if let nextUnmastered = curriculumLessons.first(where: { lesson in
            guard lesson.id != selectedLesson.id, !masteredIDs.contains(lesson.id) else {
                return false
            }
            let prereqs = studyExtensionsByID[lesson.id.uppercased()]?.prerequisiteLessonIDs ?? []
            return prereqs.allSatisfy { masteredIDs.contains($0) }
        }) {
            await selectLesson(id: nextUnmastered.id)
            return
        }
        if let anyRemaining = curriculumLessons.first(where: { $0.id != selectedLesson.id && !masteredIDs.contains($0.id) }) {
            await selectLesson(id: anyRemaining.id)
            return
        }
        if let currentIndex = curriculumLessons.firstIndex(where: { $0.id == selectedLesson.id }) {
            let nextIndex = (currentIndex + 1) % max(1, curriculumLessons.count)
            await selectLesson(id: curriculumLessons[nextIndex].id)
        }
    }

    // MARK: - 内部状态水合与命令辅助

    private func applyLoadedSession(
        _ loadedSession: FeynmanLessonSessionSnapshot,
        for lesson: FeynmanLesson,
        progressMap: [String: LessonProgressRecord]
    ) {
        let switchedLesson = selectedLesson.id != lesson.id
        selectedLesson = lesson
        selectedStudyExtension = studyExtensionsByID[lesson.id.uppercased()]
        schematicSpec = FeynmanSimulationSchematicSpec.build(for: lesson)

        if switchedLesson {
            commandStack.clear(reason: "Switched Feynman lesson to \(lesson.id)")
            resetTransientLessonUIState()
        }

        var updatedMap = progressMap
        updatedMap[lesson.id] = loadedSession.progressRecord
        allProgressByLessonID = updatedMap
        session = loadedSession

        let record = loadedSession.progressRecord
        pendingOptionID = record.lockedPredictionOptionID
        pendingConfidencePercent = record.lockedPredictionOptionID != nil ? record.predictionConfidencePercent : 75

        if let resolvedOutcome = coachingFacade.resolvedFaultOutcome(for: lesson, session: loadedSession) {
            selectedFaultFixIndex = resolvedOutcome.selectedFixIndex
            ruledOutFaultIndices = []
            faultOutcome = resolvedOutcome
        } else {
            selectedFaultFixIndex = nil
            ruledOutFaultIndices = []
            faultOutcome = nil
        }

        commandMutationDepth += 1
        draftText = record.latestTeachBackDraft
        selectedAudience = record.latestAudience
        commandMutationDepth = max(0, commandMutationDepth - 1)

        if let report = record.latestDiagnosticReport {
            let diff = coachingFacade.computeWordDiff(
                studentDraft: record.latestTeachBackDraft,
                modelAnswer: lesson.rubric.modelMasterAnswer
            )
            latestEvaluationOutcome = TeachBackEvaluationOutcome(
                report: report,
                wordDiffSegments: diff,
                session: loadedSession
            )
            evaluatedProseSnapshot = doReportSpansMatchDraft(report, draft: record.latestTeachBackDraft)
                ? record.latestTeachBackDraft
                : ""
            wordDiffSegments = diff
            hasSubmittedTeachBackAttempt = true
            if evaluationHistory.isEmpty {
                evaluationHistory = [
                    FeynmanEvaluationAttemptEntry(
                        attemptNumber: 1,
                        audience: report.audience,
                        overallScore: report.overallClarityScore,
                        wordCount: report.wordCount,
                        passed: report.passed,
                        summaryVerdict: report.summaryVerdict
                    )
                ]
            }
        } else {
            latestEvaluationOutcome = nil
            evaluatedProseSnapshot = ""
            wordDiffSegments = []
            hasSubmittedTeachBackAttempt = false
            evaluationHistory = []
        }

        displayedStage = loadedSession.currentStage
        if loadedSession.currentStage == .diagnoseFault && faultEnteredAt == nil {
            faultEnteredAt = clock.now
        }
    }

    private func beginBusyOperation() {
        activeBusyOperations += 1
        isBusy = true
    }

    private func endBusyOperation() {
        activeBusyOperations = max(0, activeBusyOperations - 1)
        isBusy = activeBusyOperations > 0
    }

    private func shouldApplyLessonScopedResult(lessonID: String, nonce: UInt64) -> Bool {
        !Task.isCancelled && sessionMutationNonce == nonce && selectedLesson.id == lessonID
    }

    private func doReportSpansMatchDraft(_ report: ClarityDiagnosticReport, draft: String) -> Bool {
        if let evaluatedDraftText = report.evaluatedDraftText {
            return evaluatedDraftText == draft
        }
        let readability = coachingFacade.analyzeReadability(text: draft)
        guard readability.wordCount == report.wordCount else { return false }
        let totalLength = draft.count
        for flag in report.spanFlags where flag.endCharacterOffset > flag.startCharacterOffset {
            guard flag.startCharacterOffset >= 0,
                  flag.endCharacterOffset <= totalLength,
                  let startIdx = draft.index(draft.startIndex, offsetBy: flag.startCharacterOffset, limitedBy: draft.endIndex),
                  let endIdx = draft.index(draft.startIndex, offsetBy: flag.endCharacterOffset, limitedBy: draft.endIndex)
            else {
                return false
            }
            let slice = String(draft[startIdx..<endIdx]).trimmingCharacters(in: .whitespacesAndNewlines)
            let target = flag.matchedPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
            if slice.caseInsensitiveCompare(target) != .orderedSame {
                return false
            }
        }
        return true
    }

    private func beginExclusiveSessionMutation(cancelsActiveAudienceTask: Bool = true) -> UInt64 {
        pendingDraftSaveTask?.cancel()
        pendingDraftSaveTask = nil
        if cancelsActiveAudienceTask {
            activeAudienceTask?.cancel()
            activeAudienceTask = nil
        }
        evaluationRequestNonce += 1
        sessionMutationNonce += 1
        return sessionMutationNonce
    }

    private func resetTransientLessonUIState() {
        pendingOptionID = nil
        pendingConfidencePercent = 75
        revealedDerivationStepCount = 1
        faultEnteredAt = nil
        selectedFaultFixIndex = nil
        ruledOutFaultIndices = []
        faultOutcome = nil
        previousEvaluationScore = nil
        latestEvaluationOutcome = nil
        evaluatedProseSnapshot = ""
        wordDiffSegments = []
        hasSubmittedTeachBackAttempt = false
        evaluationHistory = []
        teachBackMode = .lensAndCompose
        errorBanner = nil
    }

    private func applyRestoredDraftFromCommand(
        _ restoredDraft: String,
        session savedSnapshot: FeynmanLessonSessionSnapshot,
        lessonID: String
    ) {
        pendingDraftSaveTask?.cancel()
        pendingDraftSaveTask = nil
        activeAudienceTask?.cancel()
        activeAudienceTask = nil
        evaluationRequestNonce += 1
        commandMutationDepth += 1
        defer { commandMutationDepth = max(0, commandMutationDepth - 1) }
        if selectedLesson.id == lessonID {
            draftText = restoredDraft
            session = savedSnapshot
        }
        allProgressByLessonID[lessonID] = savedSnapshot.progressRecord
    }

    private func scheduleDebouncedDraftSave(
        text: String,
        lesson: FeynmanLesson,
        audience: AudienceProfile
    ) {
        pendingDraftSaveTask?.cancel()
        let opNonce = sessionMutationNonce
        pendingDraftSaveTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(350))
            } catch {
                return
            }
            guard let self,
                  self.shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce),
                  self.selectedAudience == audience,
                  self.draftText == text else {
                return
            }
            do {
                let saved = try await self.coachingFacade.saveTeachBackDraft(
                    text,
                    for: lesson,
                    audience: audience
                )
                guard self.shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce),
                      self.selectedAudience == audience,
                      self.draftText == text else {
                    return
                }
                self.session = saved
                self.allProgressByLessonID[lesson.id] = saved.progressRecord
            } catch {
                guard self.shouldApplyLessonScopedResult(lessonID: lesson.id, nonce: opNonce),
                      self.selectedAudience == audience else {
                    return
                }
                self.errorBanner = FeynmanErrorBannerState.from(error, fallbackTitle: "Draft Autosave Notice")
            }
        }
    }

    private func applyPostCommitSyncWarningIfNeeded(_ snapshot: FeynmanLessonSessionSnapshot) {
        if let warning = snapshot.postCommitSyncWarning {
            errorBanner = FeynmanErrorBannerState(
                id: UUID(),
                errorCode: "APSIS-WIDGET-SYNC",
                title: "Widget Sync Pending",
                message: warning
            )
        } else {
            errorBanner = nil
        }
    }

    private func isStageSatisfied(
        _ stage: FeynmanStageKind,
        record: LessonProgressRecord?,
        currentStage: FeynmanStageKind
    ) -> Bool {
        coachingFacade.isStageSatisfied(
            stage,
            record: record,
            currentStage: currentStage,
            minimumPassingClarityScore: selectedLesson.rubric.passingThresholdScore
        )
    }

    /// 【业务意图】：为界面演示模式构造高教学信息密度的初始草稿，同步呈现正面洞察与典型表达瑕疵以便立刻展现费曼内联高亮与追问引导。
    /// 【边界条件】：针对默认 `ORB-01` 精准构造同时命中四类高亮标记的草稿；其它课程则生成包含关键概念但留有术语待拆解空间的真实示范草稿。
    /// 【副作用说明】：纯函数构造。
    private static func buildShowcaseDraft(for lesson: FeynmanLesson) -> String {
        if lesson.id == "ORB-01" {
            return "At 420 km altitude, Earth's gravity still pulls the space station inward at 88% of surface strength, so it falls continuously toward the ground. Because it moves sideways at 7.66 km/s, centripetal force curves its path over the horizon so it keeps missing Earth. Meanwhile the crew basically floats inside. Orbiting around Earth is simply orbiting in a circle."
        }
        let guarded = lesson.rubric.guardedJargonTerms.first ?? lesson.title
        return "In \(lesson.title.lowercased()), the main physical behavior depends on \(guarded), which basically changes the balance of motion or light geometry. Let us unpack what actually pushes or bends the path step by step."
    }
}
