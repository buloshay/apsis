import Foundation
import Observation

/// 【职责说明】：驱动 Apsis 天文台课程图谱、星图星座进度、五大科学目录联合检索、全局设置持久化及学习研究档案导出的主视图模型。
/// 【设计模式】：MVVM 视图模型（@Observable @MainActor）+ 领域门面协调器 + 观察者事件订阅。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)、迪米特法则(LoD)与 Swift 6 严格并发规范。
@Observable
@MainActor
public final class ObservatoryAtlasViewModel {
    // MARK: - 注入依赖（严格隔离于协议与领域门面）

    private let coachingFacade: FeynmanCoachingFacade
    private let recallFacade: ObservatoryRecallFacade
    private let settingsFacade: ObservatorySettingsFacade
    private let eventBus: DomainEventBus
    private let clock: any ClockProtocol
    private var eventStreamTask: Task<Void, Never>?

    // MARK: - 核心图谱与课程状态

    /// 全量 36 节有序费曼微课目录。
    public private(set) var lessons: [FeynmanLesson]
    /// 课程完整性与 DAG 无环校验报告。
    public private(set) var curriculumIntegrity: CurriculumIntegrityReport
    /// 各课程最新持久化 5 阶段学习进度映射表。
    public private(set) var progressByLessonID: [String: LessonProgressRecord] = [:]
    /// 根据参考时钟确定性轮换的当日宇宙直觉挑战课程。
    public private(set) var dailyChallengeLesson: FeynmanLesson
    /// 满足前置依赖条件且推荐优先学习的新课程（全掌握时为 `nil`）。
    public private(set) var nextRecommendedLesson: FeynmanLesson?
    /// 当前在 6 模块星座图谱中聚焦选中的主题模块。
    public var selectedModule: FeynmanModuleKind = .keplerianOrbits
    /// 在路线图列表中展开显示的模块集合。
    public var expandedModules: Set<FeynmanModuleKind> = [.keplerianOrbits]
    /// 顶部全盘学习度量摘要（已掌握、平均清晰度、连续天数与到期复习数）。
    public private(set) var heroSummary: AtlasHeroTelemetrySummary = AtlasHeroTelemetrySummary()
    /// 6 大物理模块星座恒星节点投影序列。
    public private(set) var constellationNodes: [ModuleConstellationNode] = []

    // MARK: - 多域检索与标本详情状态

    /// 内部批量更新检索条件时抑制重复重算的保护标志。
    private var isSuppressingSearchRecompute: Bool = false

    /// 顶部统一检索框输入文本。
    public var searchQuery: String = "" {
        didSet {
            if !isSuppressingSearchRecompute, oldValue != searchQuery {
                recomputeSearchResults()
            }
        }
    }
    /// 当前激活的检索分类作用域筛选。
    public var selectedSearchScope: AtlasSearchScope = .all {
        didSet {
            if !isSuppressingSearchRecompute, oldValue != selectedSearchScope {
                recomputeSearchResults()
            }
        }
    }
    /// 当前命中且按相关度排序的多域搜索结果列表。
    public private(set) var searchResults: [AtlasSearchResultItem] = []
    /// 预先策展缓存的天文、深空、轨道与光学高亮标本列表，供图谱探索横栏零阻塞渲染。
    public private(set) var featuredExploreHighlights: [AtlasSearchResultItem] = []
    /// 经由设置门面只读聚合的观测台科学参考年鉴快照（物理常数、光学玻璃、行星参量与预投影星座）。
    public private(set) var almanacReferenceSnapshot: AlmanacReferenceSnapshot
    /// 用户点选检视的天体、深空、轨道或光学标本详情载荷。
    public var selectedSpecimen: AtlasSpecimenDetailPayload?
    /// 用户点选深度预习的课程伴生推导与科学史预览载荷。
    public var selectedLessonPreview: AtlasLessonStudyPreview?

    // MARK: - 全局偏好设置与档案导出状态

    /// 当前持久化生效的天文台全局设置。
    public private(set) var settings: ObservatorySettings = ObservatorySettings()
    /// 当前激活的外观主题偏好（供外观绑定同步刷新）。
    public private(set) var activeThemePreference: ThemeAppearancePreference = .dark
    /// 最新生成的英文 Markdown 学习研究档案载荷。
    public private(set) var studyDossierPayload: StudyDossierPayload?
    /// 完整加密校验 JSON 归档包字节容量说明。
    public private(set) var exportedArchiveJSONText: String?
    /// 设置与档案导出弹窗开关状态。
    public var isSettingsSheetPresented: Bool = false
    /// 独立 Markdown 学习档案预览弹窗开关状态。
    public var isDossierPreviewPresented: Bool = false
    /// 危险重置二次确认对话框开关状态。
    public var isResetConfirmationPresented: Bool = false

    // MARK: - 异步加载与状态提示

    /// 指示正在异步加载全量图谱数据。
    public private(set) var isLoading: Bool = false
    /// 指示正在组装学习档案报告。
    public private(set) var isGeneratingDossier: Bool = false
    /// 最近一次设置更新或导出操作的非阻断英文确认提示。
    public var statusBannerMessage: String?
    /// 最近一次仓库或门面抛出的英文错误描述。
    public var errorMessage: String?

    /// 【业务意图】：初始化天文台图谱视图模型并注入课程、回忆、设置三大门面与事件总线及可替换时钟。
    /// 【边界条件】：构造函数立即水合静态 36 课目录与当日挑战课程，不执行阻塞 I/O。
    /// 【副作用说明】：在内存中构建初始星座节点与检索索引。
    public init(
        coachingFacade: FeynmanCoachingFacade,
        recallFacade: ObservatoryRecallFacade,
        settingsFacade: ObservatorySettingsFacade,
        eventBus: DomainEventBus,
        clock: any ClockProtocol = SystemClock()
    ) {
        self.coachingFacade = coachingFacade
        self.recallFacade = recallFacade
        self.settingsFacade = settingsFacade
        self.eventBus = eventBus
        self.clock = clock

        let catalogLessons = ApsisCurriculumCatalog.allLessons
        self.lessons = catalogLessons
        self.curriculumIntegrity = ApsisCurriculumCatalog.validateIntegrity()
        self.dailyChallengeLesson = ApsisCurriculumCatalog.dailyChallengeLesson(for: clock.now)
        self.nextRecommendedLesson = ApsisCurriculumCatalog.nextRecommendedLesson(masteredLessonIDs: [])
        self.constellationNodes = Self.buildConstellationNodes(
            lessons: catalogLessons,
            progressByID: [:]
        )
        self.searchResults = AtlasCatalogSearchAssembler.search(
            query: "",
            scope: .all,
            lessons: catalogLessons
        )
        self.featuredExploreHighlights = Self.buildFeaturedExploreHighlights()
        self.almanacReferenceSnapshot = settingsFacade.loadAlmanacReferenceSnapshot()
    }

    // MARK: - 生命周期数据加载与领域事件订阅

    /// 【业务意图】：异步加载全量课程进度、全局偏好设置、间隔复习统计及当日推荐课程，构建完整图谱视图模型状态。
    /// 【边界条件】：若底层持久化或门面抛出异常，精确捕获并在 `errorMessage` 中给出可恢复提示，不使用静默 `try?`。
    /// 【副作用说明】：读取仓库进度与设置、同步初始化起步复习队列并更新界面观察属性。
    public func loadAtlasData() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let loadedProgress = try await coachingFacade.loadAllLessonProgress()
            let loadedSettings = try await settingsFacade.loadSettingsOrDefault()
            let recallDashboard = try await recallFacade.loadRecallDashboard(lessons: lessons)

            self.progressByLessonID = loadedProgress
            self.settings = loadedSettings
            self.activeThemePreference = loadedSettings.themePreference
            self.dailyChallengeLesson = ApsisCurriculumCatalog.dailyChallengeLesson(for: clock.now)

            rebuildDerivedMetrics(recallDashboard: recallDashboard)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：轻量刷新课程进度、推荐课与汇总仪表读数（适合从实验工作台返回图谱时调用）。
    /// 【边界条件】：异常时保留既有缓存视图并显示英文错误消息。
    /// 【副作用说明】：只读加载进度与复习仪表快照。
    public func refreshProgressOnly() async {
        do {
            let loadedProgress = try await coachingFacade.loadAllLessonProgress()
            let recallDashboard = try await recallFacade.loadRecallDashboard(lessons: lessons)
            self.progressByLessonID = loadedProgress
            self.dailyChallengeLesson = ApsisCurriculumCatalog.dailyChallengeLesson(for: clock.now)
            rebuildDerivedMetrics(recallDashboard: recallDashboard)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：订阅领域事件总线中的费曼教学、记忆复习与主题变更事件，使图谱统计与进度环保持实时同步。
    /// 【边界条件】：重复调用时自动取消既有监听任务以防内存或协程泄漏。
    /// 【副作用说明】：在主线程创建异步事件监听任务。
    public func startObservingDomainEvents() {
        eventStreamTask?.cancel()
        eventStreamTask = Task { [weak self] in
            guard let self else { return }
            let stream = await self.eventBus.subscribeEvents(categories: [.feynman, .recall, .appearance])
            for await event in stream {
                if Task.isCancelled { break }
                switch event {
                case .feynmanPredictionLocked,
                     .feynmanSimulationPredicateVerified,
                     .faultProbeResolved,
                     .teachBackEvaluated,
                     .masteryStageAdvanced,
                     .recallCardReviewed:
                    await self.refreshProgressOnly()
                case let .themeChanged(preferenceRaw, _):
                    if let parsed = ThemeAppearancePreference(rawValue: preferenceRaw) {
                        self.activeThemePreference = parsed
                        self.settings.themePreference = parsed
                    }
                default:
                    break
                }
            }
        }
    }

    /// 【业务意图】：显式停止领域事件总线监听任务（例如视图销毁时清理）。
    /// 【边界条件】：未启动监听时安全无操作。
    /// 【副作用说明】：取消并置空 `eventStreamTask`。
    public func stopObservingDomainEvents() {
        eventStreamTask?.cancel()
        eventStreamTask = nil
    }

    // MARK: - 课程路线图查询与交互操作

    /// 【业务意图】：获取指定物理主题模块下按顺位排好的 6 节 `AtlasLessonTrackItem` 视图模型列表。
    /// 【边界条件】：自动计算每节课前置课程是否全部达到 `.mastered`，并标注全局拓扑推荐课程。
    /// 【副作用说明】：纯内存投影构造。
    public func trackItems(for module: FeynmanModuleKind) -> [AtlasLessonTrackItem] {
        let masteredIDs = masteredLessonIDSet()
        let recommendedID = nextRecommendedLesson?.id

        return lessons
            .filter { $0.module == module }
            .sorted { $0.orderInModule < $1.orderInModule }
            .map { lesson in
                let studyExt = ApsisCurriculumCatalog.studyExtension(forLessonID: lesson.id)
                let prereqIDs = studyExt?.prerequisiteLessonIDs ?? []
                let pending = prereqIDs.filter { !masteredIDs.contains($0.uppercased()) }
                return AtlasLessonTrackItem(
                    lesson: lesson,
                    studyExtension: studyExt,
                    progressRecord: progressByLessonID[lesson.id],
                    prerequisitesSatisfied: pending.isEmpty,
                    pendingPrerequisiteIDs: pending,
                    isRecommendedNext: lesson.id == recommendedID
                )
            }
    }

    /// 【业务意图】：在星座星图或模块卡片上切换聚焦的主题模块并自动展开其课程清单。
    /// 【边界条件】：全覆盖 6 个枚举模块。
    /// 【副作用说明】：更新 `selectedModule` 并将其加入 `expandedModules`。
    public func selectModule(_ module: FeynmanModuleKind) {
        selectedModule = module
        expandedModules.insert(module)
    }

    /// 【业务意图】：折叠或展开指定模块的 6 节课程路线图列表。
    /// 【边界条件】：不影响其他模块的展开状态。
    /// 【副作用说明】：修改 `expandedModules`。
    public func toggleModuleExpansion(_ module: FeynmanModuleKind) {
        if expandedModules.contains(module) {
            expandedModules.remove(module)
        } else {
            expandedModules.insert(module)
            selectedModule = module
        }
    }

    /// 【业务意图】：将多域检索框词与分类作用域原子同步更新，仅执行单次相关度重算。
    /// 【边界条件】：空白字符串在全量模式下返回精选快速入口；若目标词与作用域均未改变则跳过重算。
    /// 【副作用说明】：更新 `searchQuery` 与 `selectedSearchScope` 并最多触发一次 `recomputeSearchResults()`。
    public func updateSearch(query: String? = nil, scope: AtlasSearchScope? = nil) {
        let targetScope = scope ?? selectedSearchScope
        let targetQuery = query ?? searchQuery
        guard targetScope != selectedSearchScope || targetQuery != searchQuery else {
            return
        }
        isSuppressingSearchRecompute = true
        selectedSearchScope = targetScope
        searchQuery = targetQuery
        isSuppressingSearchRecompute = false
        recomputeSearchResults()
    }

    /// 【业务意图】：清空当前搜索关键词并恢复默认全量图谱视图，最多执行一次结果重算。
    /// 【边界条件】：若搜索词已为空且作用域已是 `.all`，直接无操作返回。
    /// 【副作用说明】：置空 `searchQuery` 并重置 `selectedSearchScope` 为 `.all`。
    public func clearSearch() {
        guard !searchQuery.isEmpty || selectedSearchScope != .all else {
            return
        }
        isSuppressingSearchRecompute = true
        searchQuery = ""
        selectedSearchScope = .all
        isSuppressingSearchRecompute = false
        recomputeSearchResults()
    }

    /// 【业务意图】：将搜索结果条目转换为科学检视详情载荷并打开详情弹窗。
    /// 【边界条件】：支持全部 5 类检索载荷。
    /// 【副作用说明】：更新 `selectedSpecimen`。
    public func inspectSearchResult(_ item: AtlasSearchResultItem) {
        selectedSpecimen = AtlasCatalogSearchAssembler.makeSpecimenDetail(from: item)
    }

    /// 【业务意图】：打开指定课程的定量物理推导例题、科学史与实地观测指引预习面板。
    /// 【边界条件】：自动关联前置与后续课程依赖链。
    /// 【副作用说明】：设置 `selectedLessonPreview`。
    public func openLessonStudyPreview(for lesson: FeynmanLesson) {
        selectedLessonPreview = AtlasLessonStudyPreview(
            lesson: lesson,
            studyExtension: ApsisCurriculumCatalog.studyExtension(forLessonID: lesson.id),
            progressRecord: progressByLessonID[lesson.id],
            prerequisites: ApsisCurriculumCatalog.prerequisiteLessons(forLessonID: lesson.id),
            dependents: ApsisCurriculumCatalog.dependentLessons(forLessonID: lesson.id)
        )
    }

    // MARK: - 全局偏好设置管理与主题事件广播

    /// 【业务意图】：立即应用并持久化新的主题外观偏好（系统 / 深邃夜空 / 星历象牙），通过设置门面广播领域事件并刷新小组件快照。
    /// 【边界条件】：对相同偏好去重仍可确保设置与小组件状态一致；写盘失败时回滚内存值并通过 `errorMessage` 显式汇报。
    /// 【副作用说明】：委托 `ObservatorySettingsFacade` 写入设置并在主题变更时向 `DomainEventBus` 发布 `.themeChanged`，同时推送小组件快照。
    public func applyThemePreference(_ preference: ThemeAppearancePreference) async {
        var updated = settings
        updated.themePreference = preference
        let didPersist = await persistUpdatedSettings(
            updated,
            banner: "Appearance set to \(preference.displayTitle)."
        )
        guard didPersist else { return }

        do {
            try await coachingFacade.syncWidgetSnapshot(lessons: lessons)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：切换 CoreHaptics 物理触觉反馈开关并持久化。
    /// 【边界条件】：异常时回滚内存值并展示错误信息。
    /// 【副作用说明】：更新设置并写入仓库。
    public func updateHapticsEnabled(_ enabled: Bool) async {
        var updated = settings
        updated.hapticsEnabled = enabled
        await persistUpdatedSettings(
            updated,
            banner: enabled ? "CoreHaptics tactile detents enabled." : "Tactile feedback muted."
        )
    }

    /// 【业务意图】：切换程序化声学合成音效开关并持久化。
    /// 【边界条件】：异常时回滚状态并记录错误。
    /// 【副作用说明】：更新设置并写入仓库。
    public func updateAcousticsEnabled(_ enabled: Bool) async {
        var updated = settings
        updated.acousticsEnabled = enabled
        await persistUpdatedSettings(
            updated,
            banner: enabled ? "Procedural observatory acoustics enabled." : "Observatory acoustics muted."
        )
    }

    /// 【业务意图】：切换高精度 SI / 天文辅助遥测单位展示开关并持久化。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：更新设置并写入仓库。
    public func updateAdvancedTelemetryUnits(_ enabled: Bool) async {
        var updated = settings
        updated.showAdvancedTelemetryUnits = enabled
        await persistUpdatedSettings(
            updated,
            banner: enabled ? "Full SI and astronomical precision units enabled." : "Compact telemetry readout enabled."
        )
    }

    /// 【业务意图】：切换轨道工作台默认数值积分策略（Kepler / Verlet / RK4 / Yoshida 4）。
    /// 【边界条件】：支持全部 `OrbitalIntegratorKind`。
    /// 【副作用说明】：更新设置并写入仓库。
    public func updatePreferredIntegrator(_ integrator: OrbitalIntegratorKind) async {
        var updated = settings
        updated.preferredIntegrator = integrator
        await persistUpdatedSettings(
            updated,
            banner: "Default solver set to \(integrator.displayTitle)."
        )
    }

    /// 【业务意图】：切换天球实验室默认天空投影算法（Stereographic / Orthographic / Equirectangular）。
    /// 【边界条件】：支持全部 `SkyProjectionKind`。
    /// 【副作用说明】：更新设置并写入仓库。
    public func updatePreferredSkyProjection(_ projection: SkyProjectionKind) async {
        var updated = settings
        updated.preferredSkyProjection = projection
        await persistUpdatedSettings(
            updated,
            banner: "Default sky projection set to \(projection.displayTitle)."
        )
    }

    /// 【业务意图】：设置费曼教学工作坊默认目标受众画像。
    /// 【边界条件】：支持全部 `AudienceProfile`。
    /// 【副作用说明】：更新设置并写入仓库。
    public func updateDefaultAudience(_ audience: AudienceProfile) async {
        var updated = settings
        updated.defaultAudience = audience
        await persistUpdatedSettings(
            updated,
            banner: "Default Teach-Back audience set to \(audience.displayName)."
        )
    }

    /// 【业务意图】：调整每日 FSRS 主动回忆目标卡片数（钳制在 `1...100`）。
    /// 【边界条件】：越界输入自动钳制至安全范围。
    /// 【副作用说明】：更新设置并写入仓库。
    public func updateDailyRecallGoal(_ count: Int) async {
        var updated = settings
        updated.dailyRecallGoalCount = min(100, max(1, count))
        await persistUpdatedSettings(
            updated,
            banner: "Daily recall goal updated to \(updated.dailyRecallGoalCount) cards."
        )
    }

    // MARK: - 学习研究档案（Study Dossier）导出与数据重置

    /// 【业务意图】：调用 `ObservatoryRecallFacade` 汇总全量 36 课掌握度、布莱尔校准分数与 FSRS 统计，生成纯英文 Markdown 学习研究档案。
    /// 【边界条件】：捕获持久化与序列化错误并填充 `errorMessage`，绝不吞掉异常。
    /// 【副作用说明】：更新 `studyDossierPayload`、`isGeneratingDossier` 与 `statusBannerMessage`。
    @discardableResult
    public func generateStudyDossier() async -> StudyDossierPayload? {
        isGeneratingDossier = true
        errorMessage = nil
        defer { isGeneratingDossier = false }

        do {
            let payload = try await recallFacade.generateStudyDossier(lessons: lessons)
            self.studyDossierPayload = payload
            self.statusBannerMessage = "Study dossier compiled (\(payload.masteredLessonsCount)/\(payload.totalLessons) mastered)."
            return payload
        } catch {
            self.errorMessage = error.localizedDescription
            return nil
        }
    }

    /// 【业务意图】：通过设置门面导出包含 SHA-256 完整性防篡改信封的全量观测台 JSON 存档文本。
    /// 【边界条件】：门面读取或编码失败时显式上报 `errorMessage` 并返回 `nil`。
    /// 【副作用说明】：更新 `exportedArchiveJSONText`。
    @discardableResult
    public func exportFullArchiveJSON() async -> String? {
        errorMessage = nil
        do {
            let data = try await settingsFacade.exportFullArchiveData()
            let jsonString = String(decoding: data, as: UTF8.self)
            self.exportedArchiveJSONText = jsonString
            self.statusBannerMessage = "Verified SHA-256 JSON archive prepared (\(ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file)))."
            return jsonString
        } catch {
            self.errorMessage = error.localizedDescription
            return nil
        }
    }

    /// 【业务意图】：在用户二次确认后安全清空全部学习进度、复习卡片与校准样本，并保留当前外观主题设置后重载图谱。
    /// 【边界条件】：通过 `settingsFacade.resetProgressPreservingSettings(_:)` 原子清空并恢复主题偏好，确保界面不发生意外闪变；异常全部向上呈现。
    /// 【副作用说明】：清空历史进度并刷新桌面小组件快照。
    public func resetAllObservatoryProgress() async {
        let preservedSettings = settings
        errorMessage = nil
        do {
            try await settingsFacade.resetProgressPreservingSettings(preservedSettings)
            self.studyDossierPayload = nil
            self.exportedArchiveJSONText = nil
            await loadAtlasData()
            if errorMessage == nil {
                try await coachingFacade.syncWidgetSnapshot(lessons: lessons)
                self.statusBannerMessage = "Observatory learning progress cleared. Ready for a fresh calibration run."
            }
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    // MARK: - 私有状态装配与计算辅助

    @discardableResult
    private func persistUpdatedSettings(_ updated: ObservatorySettings, banner: String) async -> Bool {
        let previous = settings
        settings = updated
        activeThemePreference = updated.themePreference
        errorMessage = nil

        do {
            try await settingsFacade.saveSettings(
                updated,
                previousThemePreference: previous.themePreference
            )
            statusBannerMessage = banner
            return true
        } catch {
            settings = previous
            activeThemePreference = previous.themePreference
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func rebuildDerivedMetrics(recallDashboard: RecallDashboardSnapshot) {
        let masteredIDs = masteredLessonIDSet()
        nextRecommendedLesson = ApsisCurriculumCatalog.nextRecommendedLesson(masteredLessonIDs: masteredIDs)

        let inProgressCount = progressByLessonID.values.filter { record in
            record.currentStage != .mastered && (
                record.lockedPredictionOptionID != nil
                    || record.simulationRunCount > 0
                    || record.faultAttempts > 0
                    || !record.latestTeachBackDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            )
        }.count

        let scored = progressByLessonID.values.filter { $0.bestClarityScore > 0.0 }
        let meanClarity = scored.isEmpty
            ? 0.0
            : scored.reduce(0.0) { $0 + $1.bestClarityScore } / Double(scored.count)

        heroSummary = AtlasHeroTelemetrySummary(
            masteredCount: masteredIDs.count,
            totalLessonsCount: max(36, lessons.count),
            inProgressCount: inProgressCount,
            meanClarityScore: meanClarity,
            dueRecallCount: recallDashboard.dueCount,
            studyStreakDays: recallDashboard.studyStreakDays,
            calibrationAccuracyPercent: recallDashboard.calibrationReport.hasSamples
                ? recallDashboard.calibrationReport.calibrationAccuracyPercent
                : 0
        )

        constellationNodes = Self.buildConstellationNodes(
            lessons: lessons,
            progressByID: progressByLessonID
        )
    }

    private func masteredLessonIDSet() -> Set<String> {
        Set(
            progressByLessonID.values
                .filter { $0.currentStage == .mastered || $0.masteredAt != nil }
                .map { $0.lessonID.uppercased() }
        )
    }

    private func recomputeSearchResults() {
        searchResults = AtlasCatalogSearchAssembler.search(
            query: searchQuery,
            scope: selectedSearchScope,
            lessons: lessons
        )
    }

    private static func buildFeaturedExploreHighlights() -> [AtlasSearchResultItem] {
        let starResults = AtlasCatalogSearchAssembler.search(
            query: "",
            scope: .stars,
            lessons: []
        ).prefix(3)
        let messierResults = AtlasCatalogSearchAssembler.search(
            query: "",
            scope: .messier,
            lessons: []
        ).prefix(3)
        let orbitalResults = AtlasCatalogSearchAssembler.search(
            query: "",
            scope: .orbitalPresets,
            lessons: []
        ).prefix(2)
        let opticsResults = AtlasCatalogSearchAssembler.search(
            query: "",
            scope: .opticsPresets,
            lessons: []
        ).prefix(2)

        return Array(starResults) + Array(messierResults) + Array(orbitalResults) + Array(opticsResults)
    }

    private static func buildConstellationNodes(
        lessons: [FeynmanLesson],
        progressByID: [String: LessonProgressRecord]
    ) -> [ModuleConstellationNode] {
        // 六大模块沿模拟黄道/天球星图弧线的几何归一化布局位置，兼具平衡美感与拓扑顺序
        let coordinates: [FeynmanModuleKind: (x: Double, y: Double, labelAngle: Double)] = [
            .keplerianOrbits: (0.16, 0.64, -90.0),
            .spaceflightManeuvers: (0.34, 0.30, -90.0),
            .seasonsGeometry: (0.52, 0.72, 90.0),
            .moonTidesEclipses: (0.68, 0.34, -90.0),
            .apparentSky: (0.83, 0.66, 90.0),
            .telescopesOptics: (0.86, 0.24, -120.0)
        ]

        return FeynmanModuleKind.allCases
            .sorted { $0.moduleOrder < $1.moduleOrder }
            .map { module in
                let moduleLessons = lessons
                    .filter { $0.module == module }
                    .sorted { $0.orderInModule < $1.orderInModule }
                let satellites = moduleLessons.map { lesson in
                    let stage = progressByID[lesson.id]?.currentStage ?? .predict
                    return ModuleConstellationNode.SatelliteLessonDot(
                        id: lesson.id,
                        orderInModule: lesson.orderInModule,
                        stage: stage
                    )
                }
                let masteredCount = satellites.filter(\.isMastered).count
                let activeCount = satellites.filter { $0.isActive && !$0.isMastered }.count
                let clarityScores = moduleLessons.compactMap { lesson -> Double? in
                    guard let score = progressByID[lesson.id]?.bestClarityScore, score > 0 else { return nil }
                    return score
                }
                let avgClarity = clarityScores.isEmpty
                    ? 0.0
                    : clarityScores.reduce(0.0, +) / Double(clarityScores.count)
                let layout = coordinates[module] ?? (0.5, 0.5, -90.0)

                return ModuleConstellationNode(
                    module: module,
                    normalizedX: layout.x,
                    normalizedY: layout.y,
                    labelPlacementAngleDeg: layout.labelAngle,
                    totalLessons: max(1, moduleLessons.count),
                    masteredLessons: masteredCount,
                    activeInProgressLessons: activeCount,
                    averageClarityScore: avgClarity,
                    satelliteStates: satellites
                )
            }
    }
}
