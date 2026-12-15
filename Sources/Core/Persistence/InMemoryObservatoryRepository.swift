import Foundation

/// 【职责说明】：提供全内存 Actor 隔离的观测台持久化测试替身，严格对齐真实文件仓库的契约、错误抛掷与归档格式。
/// 【设计模式】：内存替身仓库（In-Memory Repository Test Double）。
/// 【设计原则】：遵循里氏替换原则(LSP)、依赖倒置原则(DIP)与 Swift 6 零 `@unchecked Sendable` 并发规范。
public actor InMemoryObservatoryRepository: ObservatoryRepositoryProtocol {
    private let clock: any ClockProtocol
    private var settings: ObservatorySettings?
    private var lessonProgressMap: [String: LessonProgressRecord] = [:]
    private var recallCards: [RecallCard] = []
    private var calibrationSamples: [CalibrationSampleRecord] = []
    private var teachBackDrafts: [String: TeachBackDraftEntry] = [:]
    private var orbitalWorkbenchState: OrbitalWorkbenchState?
    private var celestialRigState: CelestialRigState?
    private var opticalTrain: OpticalTrain?
    private var injectedErrorOnNextOperation: ApsisError?

    /// 【业务意图】：初始化内存持久化仓库替身，可注入测试时钟及预置初始状态。
    /// 【边界条件】：全部字段默认为空，避免测试之间污染。
    /// 【副作用说明】：纯内存初始化。
    public init(
        clock: any ClockProtocol = SystemClock(),
        initialSettings: ObservatorySettings? = nil,
        initialLessonProgress: [String: LessonProgressRecord] = [:],
        initialRecallCards: [RecallCard] = []
    ) {
        self.clock = clock
        self.settings = initialSettings
        self.lessonProgressMap = initialLessonProgress
        self.recallCards = initialRecallCards
    }

    /// 【业务意图】：为故障韧性单元测试注入一次性待抛出异常（下次读写操作触发后自动消费清除）。
    /// 【边界条件】：传入 `nil` 可取消先前设置的注入故障。
    /// 【副作用说明】：更新内部 `injectedErrorOnNextOperation`。
    public func setNextOperationError(_ error: ApsisError?) {
        injectedErrorOnNextOperation = error
    }

    // MARK: - DraftPersisting

    /// 【业务意图】：保存课程复述草稿至内存字典。
    /// 【边界条件】：若预设注入了故障则优先抛出。
    /// 【副作用说明】：修改 `teachBackDrafts`。
    public func saveTeachBackDraft(
        _ draft: String,
        lessonID: String,
        audience: AudienceProfile
    ) async throws {
        try consumeInjectedErrorIfNeeded()
        teachBackDrafts[lessonID] = TeachBackDraftEntry(
            draft: draft,
            audience: audience,
            updatedAt: clock.now
        )
    }

    /// 【业务意图】：从内存读取指定课程草稿。
    /// 【边界条件】：未找到返回 `nil`。
    /// 【副作用说明】：仅在配置故障注入时消耗异常。
    public func loadTeachBackDraft(lessonID: String) async throws -> (draft: String, audience: AudienceProfile)? {
        try consumeInjectedErrorIfNeeded()
        guard let entry = teachBackDrafts[lessonID] else { return nil }
        return (entry.draft, entry.audience)
    }

    /// 【业务意图】：在内存中保存轨道工作台状态。
    /// 【边界条件】：支持故障注入。
    /// 【副作用说明】：更新 `orbitalWorkbenchState`。
    public func saveOrbitalWorkbenchState(_ state: OrbitalWorkbenchState) async throws {
        try consumeInjectedErrorIfNeeded()
        orbitalWorkbenchState = state
    }

    /// 【业务意图】：从内存读取轨道工作台状态。
    /// 【边界条件】：未设置返回 `nil`。
    /// 【副作用说明】：可消费故障注入。
    public func loadOrbitalWorkbenchState() async throws -> OrbitalWorkbenchState? {
        try consumeInjectedErrorIfNeeded()
        return orbitalWorkbenchState
    }

    /// 【业务意图】：在内存中保存天球实验室状态。
    /// 【边界条件】：支持故障注入。
    /// 【副作用说明】：更新 `celestialRigState`。
    public func saveCelestialRigState(_ state: CelestialRigState) async throws {
        try consumeInjectedErrorIfNeeded()
        celestialRigState = state
    }

    /// 【业务意图】：从内存读取天球实验室状态。
    /// 【边界条件】：未设置返回 `nil`。
    /// 【副作用说明】：可消费故障注入。
    public func loadCelestialRigState() async throws -> CelestialRigState? {
        try consumeInjectedErrorIfNeeded()
        return celestialRigState
    }

    /// 【业务意图】：在内存中保存光学长凳镜组。
    /// 【边界条件】：支持故障注入。
    /// 【副作用说明】：更新 `opticalTrain`。
    public func saveOpticalTrain(_ train: OpticalTrain) async throws {
        try consumeInjectedErrorIfNeeded()
        opticalTrain = train
    }

    /// 【业务意图】：从内存读取光学长凳镜组。
    /// 【边界条件】：未设置返回 `nil`。
    /// 【副作用说明】：可消费故障注入。
    public func loadOpticalTrain() async throws -> OpticalTrain? {
        try consumeInjectedErrorIfNeeded()
        return opticalTrain
    }

    // MARK: - RecallPersisting

    /// 【业务意图】：在内存中覆盖存储记忆卡片列表。
    /// 【边界条件】：支持故障注入。
    /// 【副作用说明】：更新 `recallCards`。
    public func saveRecallCards(_ cards: [RecallCard]) async throws {
        try consumeInjectedErrorIfNeeded()
        recallCards = cards
    }

    /// 【业务意图】：读取内存中的全部记忆卡片。
    /// 【边界条件】：无卡片返回空数组。
    /// 【副作用说明】：可消费故障注入。
    public func loadRecallCards() async throws -> [RecallCard] {
        try consumeInjectedErrorIfNeeded()
        return recallCards
    }

    /// 【业务意图】：按卡片 ID 插入或更新内存中的记忆卡片。
    /// 【边界条件】：严格保持同 `AtomicFileObservatoryRepository` 一致的语义。
    /// 【副作用说明】：修改 `recallCards`。
    public func upsertRecallCard(_ card: RecallCard) async throws {
        try consumeInjectedErrorIfNeeded()
        if let idx = recallCards.firstIndex(where: { $0.id == card.id }) {
            recallCards[idx] = card
        } else {
            recallCards.append(card)
        }
    }

    /// 【业务意图】：向内存记录追加一条校准样本。
    /// 【边界条件】：支持故障注入。
    /// 【副作用说明】：追加 `calibrationSamples`。
    public func appendCalibrationSample(_ sample: CalibrationSampleRecord) async throws {
        try consumeInjectedErrorIfNeeded()
        calibrationSamples.append(sample)
    }

    /// 【业务意图】：读取内存中全部校准记录。
    /// 【边界条件】：无记录返回空数组。
    /// 【副作用说明】：可消费故障注入。
    public func loadCalibrationSamples() async throws -> [CalibrationSampleRecord] {
        try consumeInjectedErrorIfNeeded()
        return calibrationSamples
    }

    // MARK: - SettingsPersisting

    /// 【业务意图】：保存观测台偏好设置到内存。
    /// 【边界条件】：支持故障注入。
    /// 【副作用说明】：更新 `settings`。
    public func saveSettings(_ settings: ObservatorySettings) async throws {
        try consumeInjectedErrorIfNeeded()
        self.settings = settings
    }

    /// 【业务意图】：从内存读取偏好设置。
    /// 【边界条件】：尚未保存过返回 `nil`。
    /// 【副作用说明】：可消费故障注入。
    public func loadSettings() async throws -> ObservatorySettings? {
        try consumeInjectedErrorIfNeeded()
        return settings
    }

    // MARK: - LessonProgressPersisting

    /// 【业务意图】：保存或更新单节课程 5 阶段学习进度。
    /// 【边界条件】：支持故障注入。
    /// 【副作用说明】：更新 `lessonProgressMap`。
    public func saveLessonProgress(_ record: LessonProgressRecord) async throws {
        try consumeInjectedErrorIfNeeded()
        lessonProgressMap[record.lessonID] = record
    }

    /// 【业务意图】：读取单节课程进度。
    /// 【边界条件】：未学习课程返回 `nil`。
    /// 【副作用说明】：可消费故障注入。
    public func loadLessonProgress(lessonID: String) async throws -> LessonProgressRecord? {
        try consumeInjectedErrorIfNeeded()
        return lessonProgressMap[lessonID]
    }

    /// 【业务意图】：读取全量课程进度字典。
    /// 【边界条件】：无数据返回空字典。
    /// 【副作用说明】：可消费故障注入。
    public func loadAllLessonProgress() async throws -> [String: LessonProgressRecord] {
        try consumeInjectedErrorIfNeeded()
        return lessonProgressMap
    }

    // MARK: - Export & Reset

    /// 【业务意图】：导出与真实文件仓库格式完全一致的 SHA-256 密封归档包。
    /// 【边界条件】：严格复用 `AtomicFileObservatoryRepository` 的规范化 `[.sortedKeys]`（无 `.prettyPrinted`）编码器与 SHA-256 摘要算法，确保两套仓库对相同领域数据产出字节完全一致的导出归档与校验和（LSP）。
    /// 【副作用说明】：纯内存序列化。
    public func exportFullArchiveData() async throws -> Data {
        try consumeInjectedErrorIfNeeded()
        let archive = ObservatoryExportArchive(
            schemaVersion: AtomicFileObservatoryRepository.supportedSchemaVersion,
            exportedAt: clock.now,
            settings: settings,
            lessonProgress: lessonProgressMap,
            recallCards: recallCards,
            calibrationSamples: calibrationSamples,
            teachBackDrafts: teachBackDrafts,
            orbitalWorkbench: orbitalWorkbenchState,
            celestialRig: celestialRigState,
            opticalTrain: opticalTrain
        )
        let encoder = AtomicFileObservatoryRepository.makeCanonicalEncoder(prettyPrinted: false)
        let digest = try AtomicFileObservatoryRepository.computeCanonicalSHA256(
            of: archive,
            fileName: "apsis_export_archive.json"
        )
        let envelope = SealedPersistenceEnvelope(
            schemaVersion: AtomicFileObservatoryRepository.supportedSchemaVersion,
            savedAt: clock.now,
            sliceIdentifier: "full_archive",
            sha256Hex: digest,
            payload: archive
        )
        do {
            return try encoder.encode(envelope)
        } catch {
            throw ApsisError.persistenceWriteFailed(
                fileName: "apsis_export_archive.json",
                detail: error.localizedDescription
            )
        }
    }

    /// 【业务意图】：清空内存仓库所有切片状态，还原纯净测试沙箱。
    /// 【边界条件】：支持故障注入。
    /// 【副作用说明】：重置所有内部状态属性。
    public func resetAllPersistedData() async throws {
        try consumeInjectedErrorIfNeeded()
        settings = nil
        lessonProgressMap.removeAll()
        recallCards.removeAll()
        calibrationSamples.removeAll()
        teachBackDrafts.removeAll()
        orbitalWorkbenchState = nil
        celestialRigState = nil
        opticalTrain = nil
    }

    private func consumeInjectedErrorIfNeeded() throws {
        if let pending = injectedErrorOnNextOperation {
            injectedErrorOnNextOperation = nil
            throw pending
        }
    }
}
