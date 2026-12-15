import CryptoKit
import Foundation

/// 【职责说明】：标识原子文件仓库管理的所有独立持久化数据切面及对应文件名。
/// 【设计模式】：存储切面索引枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ObservatoryStorageSlice: String, Sendable, CaseIterable, Equatable, Hashable {
    /// 全局设置切片。
    case settings
    /// 全量 36 课费曼进度字典切片。
    case lessonProgress
    /// FSRS 主动回忆卡片集合切片。
    case recallCards
    /// 元认知置信校准样本序列切片。
    case calibrationSamples
    /// 费曼复述草稿字典切片。
    case teachBackDrafts
    /// 轨道工作台状态切片。
    case orbitalWorkbench
    /// 天球实验室状态切片。
    case celestialRig
    /// 光学长凳镜组切片。
    case opticalTrain

    /// 磁盘主归档文件名。
    public var fileName: String {
        "\(rawValue).apsis.json"
    }

    /// 轮转备份归档文件名。
    public var backupFileName: String {
        "\(rawValue).apsis.json.bak"
    }
}

/// 【职责说明】：包装持久化业务载荷、架构版本号、时间戳及 SHA-256 完整性防篡改摘要信封。
/// 【设计模式】：密封完整性信封（Sealed Integrity Envelope）。
/// 【设计原则】：遵循单一职责原则(SRP)与纵深数据防损坏原则。
public struct SealedPersistenceEnvelope<Payload: Codable & Sendable>: Codable, Sendable {
    /// 支持的当前持久化结构版本号。
    public static var currentSchemaVersion: Int { 1 }

    /// 归档结构版本。
    public let schemaVersion: Int
    /// 写入时刻时间戳。
    public let savedAt: Date
    /// 载荷类型标识。
    public let sliceIdentifier: String
    /// 对规范化 JSON 编码的 `payload` 计算所得 SHA-256 十六进制小写摘要。
    public let sha256Hex: String
    /// 被校验保护的真实数据载荷。
    public let payload: Payload

    /// 【业务意图】：构造带防篡改摘要的密封信封。
    /// 【边界条件】：摘要字符串应由规范编码器实时计算注入。
    /// 【副作用说明】：无。
    public init(
        schemaVersion: Int = SealedPersistenceEnvelope.currentSchemaVersion,
        savedAt: Date,
        sliceIdentifier: String,
        sha256Hex: String,
        payload: Payload
    ) {
        self.schemaVersion = schemaVersion
        self.savedAt = savedAt
        self.sliceIdentifier = sliceIdentifier
        self.sha256Hex = sha256Hex
        self.payload = payload
    }
}

/// 【职责说明】：封装单节课程保存的费曼复述草稿文本与对应听众画像。
/// 【设计模式】：值对象容器。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TeachBackDraftEntry: Codable, Sendable, Equatable {
    /// 草稿正文文本。
    public var draft: String
    /// 草稿关联的受众画像。
    public var audience: AudienceProfile
    /// 最近编辑时间。
    public var updatedAt: Date

    /// 【业务意图】：构造草稿存储条目。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(draft: String, audience: AudienceProfile, updatedAt: Date) {
        self.draft = draft
        self.audience = audience
        self.updatedAt = updatedAt
    }
}

/// 【职责说明】：汇总全部切面数据的可移植全量导出包结构，用于用户备档与跨设备测试。
/// 【设计模式】：聚合导出传输对象（Archive Export Bundle）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ObservatoryExportArchive: Codable, Sendable, Equatable {
    /// 导出时应用的配置架构版本。
    public let schemaVersion: Int
    /// 导出时间。
    public let exportedAt: Date
    /// 用户全局设置。
    public let settings: ObservatorySettings?
    /// 全部课程进度记录。
    public let lessonProgress: [String: LessonProgressRecord]
    /// 全部记忆卡片。
    public let recallCards: [RecallCard]
    /// 全部校准样本。
    public let calibrationSamples: [CalibrationSampleRecord]
    /// 全部复述草稿。
    public let teachBackDrafts: [String: TeachBackDraftEntry]
    /// 轨道工作台快照。
    public let orbitalWorkbench: OrbitalWorkbenchState?
    /// 天球实验室快照。
    public let celestialRig: CelestialRigState?
    /// 光学长凳快照。
    public let opticalTrain: OpticalTrain?

    /// 【业务意图】：构造全量观测台数据导出归档包。
    /// 【边界条件】：缺失切片保持 `nil` 或空集合。
    /// 【副作用说明】：无。
    public init(
        schemaVersion: Int = 1,
        exportedAt: Date,
        settings: ObservatorySettings?,
        lessonProgress: [String: LessonProgressRecord],
        recallCards: [RecallCard],
        calibrationSamples: [CalibrationSampleRecord],
        teachBackDrafts: [String: TeachBackDraftEntry],
        orbitalWorkbench: OrbitalWorkbenchState?,
        celestialRig: CelestialRigState?,
        opticalTrain: OpticalTrain?
    ) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.settings = settings
        self.lessonProgress = lessonProgress
        self.recallCards = recallCards
        self.calibrationSamples = calibrationSamples
        self.teachBackDrafts = teachBackDrafts
        self.orbitalWorkbench = orbitalWorkbench
        self.celestialRig = celestialRig
        self.opticalTrain = opticalTrain
    }
}

/// 【职责说明】：提供基于 Swift Actor 隔离的原子级文件持久化仓库，具备 CryptoKit SHA-256 校验、版本门禁与备份轮转能力。
/// 【设计模式】：仓库模式（Repository）+ 密封完整性信封 + 原子备份轮转。
/// 【设计原则】：遵循单一职责原则(SRP)、里氏替换原则(LSP)与严禁静默吞并异常原则（绝不使用裸 `try?`）。
public actor AtomicFileObservatoryRepository: ObservatoryRepositoryProtocol {
    /// 支持读取与写入的最高数据结构版本。
    public static let supportedSchemaVersion = 1

    /// 仓库归档落盘根目录。
    public let storageDirectoryURL: URL
    private let clock: any ClockProtocol
    private let fileManager: FileManager

    /// 【业务意图】：初始化文件持久化仓库，生产环境默认落盘于 `Application Support/ApsisObservatory`。
    /// 【边界条件】：若默认目录无法解析则回退到系统临时目录；支持测试环境传入独立隔离目录。
    /// 【副作用说明】：初始化阶段不强行创建空文件，仅在首次写入或明确准备时创建目录。
    public init(
        storageDirectoryURL: URL? = nil,
        clock: any ClockProtocol = SystemClock()
    ) {
        self.clock = clock
        self.fileManager = FileManager.default
        if let customURL = storageDirectoryURL {
            self.storageDirectoryURL = customURL
        } else if let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first {
            self.storageDirectoryURL = appSupport.appendingPathComponent("ApsisObservatory", isDirectory: true)
        } else {
            self.storageDirectoryURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("ApsisObservatory", isDirectory: true)
        }
    }

    // MARK: - DraftPersisting

    /// 【业务意图】：原子保存指定课程的费曼复述草稿和受众选择。
    /// 【边界条件】：空草稿也会被保存，便于显式记录用户清空状态。
    /// 【副作用说明】：读取现有草稿映射、更新目标键并原子写盘及轮转 `.bak`。
    public func saveTeachBackDraft(
        _ draft: String,
        lessonID: String,
        audience: AudienceProfile
    ) async throws {
        var table = try readSealedSlice([String: TeachBackDraftEntry].self, slice: .teachBackDrafts) ?? [:]
        table[lessonID] = TeachBackDraftEntry(
            draft: draft,
            audience: audience,
            updatedAt: clock.now
        )
        try writeSealedSlice(table, slice: .teachBackDrafts)
    }

    /// 【业务意图】：读取指定课程的费曼复述草稿。
    /// 【边界条件】：无草稿记录返回 `nil`；若底层归档被篡改则抛出 `ApsisError.corruptedArchive`。
    /// 【副作用说明】：磁盘只读 I/O。
    public func loadTeachBackDraft(lessonID: String) async throws -> (draft: String, audience: AudienceProfile)? {
        guard let table = try readSealedSlice([String: TeachBackDraftEntry].self, slice: .teachBackDrafts),
              let entry = table[lessonID]
        else {
            return nil
        }
        return (entry.draft, entry.audience)
    }

    /// 【业务意图】：原子保存轨道工作台控制快照。
    /// 【边界条件】：校验编码与 SHA-256 签名完整性。
    /// 【副作用说明】：写入 `orbitalWorkbench.apsis.json` 并轮转备份。
    public func saveOrbitalWorkbenchState(_ state: OrbitalWorkbenchState) async throws {
        try writeSealedSlice(state, slice: .orbitalWorkbench)
    }

    /// 【业务意图】：读取轨道工作台状态快照。
    /// 【边界条件】：文件缺失返回 `nil`，损坏则抛出结构化错误。
    /// 【副作用说明】：磁盘只读 I/O。
    public func loadOrbitalWorkbenchState() async throws -> OrbitalWorkbenchState? {
        try readSealedSlice(OrbitalWorkbenchState.self, slice: .orbitalWorkbench)
    }

    /// 【业务意图】：原子保存天球实验室控制状态。
    /// 【边界条件】：无。
    /// 【副作用说明】：写入 `celestialRig.apsis.json`。
    public func saveCelestialRigState(_ state: CelestialRigState) async throws {
        try writeSealedSlice(state, slice: .celestialRig)
    }

    /// 【业务意图】：读取天球实验室状态。
    /// 【边界条件】：文件缺失返回 `nil`。
    /// 【副作用说明】：磁盘只读 I/O。
    public func loadCelestialRigState() async throws -> CelestialRigState? {
        try readSealedSlice(CelestialRigState.self, slice: .celestialRig)
    }

    /// 【业务意图】：原子保存光学长凳镜组与焦平面状态。
    /// 【边界条件】：使用非有限浮点数安全编码策略兼容平面无限大曲率半径。
    /// 【副作用说明】：写入 `opticalTrain.apsis.json`。
    public func saveOpticalTrain(_ train: OpticalTrain) async throws {
        try writeSealedSlice(train, slice: .opticalTrain)
    }

    /// 【业务意图】：读取光学长凳镜组配置。
    /// 【边界条件】：文件缺失返回 `nil`。
    /// 【副作用说明】：磁盘只读 I/O。
    public func loadOpticalTrain() async throws -> OpticalTrain? {
        try readSealedSlice(OpticalTrain.self, slice: .opticalTrain)
    }

    // MARK: - RecallPersisting

    /// 【业务意图】：覆盖写入完整 FSRS 主动回忆卡片数组。
    /// 【边界条件】：空数组允许合法写入。
    /// 【副作用说明】：写入 `recallCards.apsis.json` 并备份旧版。
    public func saveRecallCards(_ cards: [RecallCard]) async throws {
        try writeSealedSlice(cards, slice: .recallCards)
    }

    /// 【业务意图】：加载全部持久化记忆卡片。
    /// 【边界条件】：文件尚未创建时返回空数组。
    /// 【副作用说明】：磁盘只读 I/O。
    public func loadRecallCards() async throws -> [RecallCard] {
        try readSealedSlice([RecallCard].self, slice: .recallCards) ?? []
    }

    /// 【业务意图】：按卡片 ID 插入或更新单张复习卡片，保持其余卡片顺序与状态不变。
    /// 【边界条件】：若原卡片文件损坏会抛出结构化错误而不会静默覆盖丢失数据。
    /// 【副作用说明】：读写并原子提交 `recallCards.apsis.json`。
    public func upsertRecallCard(_ card: RecallCard) async throws {
        var cards = try await loadRecallCards()
        if let existingIndex = cards.firstIndex(where: { $0.id == card.id }) {
            cards[existingIndex] = card
        } else {
            cards.append(card)
        }
        try await saveRecallCards(cards)
    }

    /// 【业务意图】：追加单条主观自信校准样本。
    /// 【边界条件】：读现有序列校验成功后追加写回。
    /// 【副作用说明】：更新 `calibrationSamples.apsis.json`。
    public func appendCalibrationSample(_ sample: CalibrationSampleRecord) async throws {
        var samples = try await loadCalibrationSamples()
        samples.append(sample)
        try writeSealedSlice(samples, slice: .calibrationSamples)
    }

    /// 【业务意图】：读取全部校准记录。
    /// 【边界条件】：首次运行未建立文件时返回空数组。
    /// 【副作用说明】：只读 I/O。
    public func loadCalibrationSamples() async throws -> [CalibrationSampleRecord] {
        try readSealedSlice([CalibrationSampleRecord].self, slice: .calibrationSamples) ?? []
    }

    // MARK: - SettingsPersisting

    /// 【业务意图】：原子保存全局观测台偏好设置。
    /// 【边界条件】：无。
    /// 【副作用说明】：更新 `settings.apsis.json` 及 `.bak`。
    public func saveSettings(_ settings: ObservatorySettings) async throws {
        try writeSealedSlice(settings, slice: .settings)
    }

    /// 【业务意图】：读取全局偏好设置。
    /// 【边界条件】：首次安装未保存过设置时返回 `nil`。
    /// 【副作用说明】：只读 I/O。
    public func loadSettings() async throws -> ObservatorySettings? {
        try readSealedSlice(ObservatorySettings.self, slice: .settings)
    }

    // MARK: - LessonProgressPersisting

    /// 【业务意图】：保存或更新单节课程的费曼 5 阶段掌握进度记录。
    /// 【边界条件】：维持全量进度字典并做 SHA-256 原子提交。
    /// 【副作用说明】：更新 `lessonProgress.apsis.json`。
    public func saveLessonProgress(_ record: LessonProgressRecord) async throws {
        var map = try await loadAllLessonProgress()
        map[record.lessonID] = record
        try writeSealedSlice(map, slice: .lessonProgress)
    }

    /// 【业务意图】：读取单节课程进度记录。
    /// 【边界条件】：无记录返回 `nil`。
    /// 【副作用说明】：只读 I/O。
    public func loadLessonProgress(lessonID: String) async throws -> LessonProgressRecord? {
        let map = try await loadAllLessonProgress()
        return map[lessonID]
    }

    /// 【业务意图】：读取全部 36 课的进度映射字典。
    /// 【边界条件】：首次运行返回空字典。
    /// 【副作用说明】：只读 I/O。
    public func loadAllLessonProgress() async throws -> [String: LessonProgressRecord] {
        try readSealedSlice([String: LessonProgressRecord].self, slice: .lessonProgress) ?? [:]
    }

    // MARK: - Export, Recovery & Reset

    /// 【业务意图】：读取全部切面并打包为带 SHA-256 完整性信封的单文件归档字节流。
    /// 【边界条件】：即使某部分尚未创建，也能合法产出完整性校验包；外层信封与内层载荷均采用 `prettyPrinted: false`（仅 `[.sortedKeys]`）规范化编码，确保与 `InMemoryObservatoryRepository` 导出字节完全一致。
    /// 【副作用说明】：只读磁盘切面。
    public func exportFullArchiveData() async throws -> Data {
        let archive = ObservatoryExportArchive(
            schemaVersion: Self.supportedSchemaVersion,
            exportedAt: clock.now,
            settings: try await loadSettings(),
            lessonProgress: try await loadAllLessonProgress(),
            recallCards: try await loadRecallCards(),
            calibrationSamples: try await loadCalibrationSamples(),
            teachBackDrafts: try readSealedSlice([String: TeachBackDraftEntry].self, slice: .teachBackDrafts) ?? [:],
            orbitalWorkbench: try await loadOrbitalWorkbenchState(),
            celestialRig: try await loadCelestialRigState(),
            opticalTrain: try await loadOpticalTrain()
        )
        let envelope = try wrapInSealedEnvelope(archive, sliceIdentifier: "full_archive")
        let encoder = Self.makeCanonicalEncoder(prettyPrinted: false)
        do {
            return try encoder.encode(envelope)
        } catch {
            throw ApsisError.persistenceWriteFailed(
                fileName: "apsis_export_archive.json",
                detail: error.localizedDescription
            )
        }
    }

    /// 【业务意图】：当主文件发生损坏而备份完好时，在通过完整信封解码、架构版本与 SHA-256 完整性校验后从 `.bak` 恢复对应切片。
    /// 【边界条件】：若 `.bak` 不存在返回 `false`；若 `.bak` 损坏、切片不匹配、版本不兼容或 SHA-256 校验失败则抛出 `ApsisError.corruptedArchive` 或 `ApsisError.schemaVersionMismatch`，且绝不修改主文件。
    /// 【副作用说明】：仅当 `.bak` 全量校验通过后原子覆盖主文件。
    @discardableResult
    public func recoverSliceFromBackup(_ slice: ObservatoryStorageSlice) async throws -> Bool {
        let backupURL = url(forFileName: slice.backupFileName)
        guard fileManager.fileExists(atPath: backupURL.path) else {
            return false
        }
        let backupData: Data
        do {
            backupData = try Data(contentsOf: backupURL)
        } catch {
            throw ApsisError.persistenceReadFailed(
                fileName: slice.backupFileName,
                detail: error.localizedDescription
            )
        }
        try verifyBackupArchiveData(backupData, slice: slice)
        let primaryURL = url(forFileName: slice.fileName)
        do {
            try backupData.write(to: primaryURL, options: [.atomic])
            return true
        } catch {
            throw ApsisError.persistenceWriteFailed(
                fileName: slice.fileName,
                detail: error.localizedDescription
            )
        }
    }

    /// 【业务意图】：清空仓库所有主归档与 `.bak` 备份文件。
    /// 【边界条件】：缺少目标目录或部分文件不存在时不报错。
    /// 【副作用说明】：删除存储目录下的全部 `.apsis.json` 与 `.bak` 文件。
    public func resetAllPersistedData() async throws {
        for slice in ObservatoryStorageSlice.allCases {
            for name in [slice.fileName, slice.backupFileName] {
                let target = url(forFileName: name)
                guard fileManager.fileExists(atPath: target.path) else { continue }
                do {
                    try fileManager.removeItem(at: target)
                } catch {
                    throw ApsisError.persistenceWriteFailed(
                        fileName: name,
                        detail: error.localizedDescription
                    )
                }
            }
        }
    }

    // MARK: - Private Sealed I/O Pipeline

    private func url(forFileName fileName: String) -> URL {
        storageDirectoryURL.appendingPathComponent(fileName, isDirectory: false)
    }

    private func writeSealedSlice<Payload: Codable & Sendable>(
        _ payload: Payload,
        slice: ObservatoryStorageSlice
    ) throws {
        do {
            try fileManager.createDirectory(at: storageDirectoryURL, withIntermediateDirectories: true)
        } catch {
            throw ApsisError.persistenceWriteFailed(
                fileName: slice.fileName,
                detail: error.localizedDescription
            )
        }

        let envelope = try wrapInSealedEnvelope(payload, sliceIdentifier: slice.rawValue)
        let encoder = Self.makeCanonicalEncoder(prettyPrinted: false)
        let encodedEnvelope: Data
        do {
            encodedEnvelope = try encoder.encode(envelope)
        } catch {
            throw ApsisError.persistenceWriteFailed(
                fileName: slice.fileName,
                detail: error.localizedDescription
            )
        }

        let primaryURL = url(forFileName: slice.fileName)
        let backupURL = url(forFileName: slice.backupFileName)
        if fileManager.fileExists(atPath: primaryURL.path) {
            do {
                let existingBytes = try Data(contentsOf: primaryURL)
                try existingBytes.write(to: backupURL, options: [.atomic])
            } catch {
                throw ApsisError.persistenceWriteFailed(
                    fileName: slice.backupFileName,
                    detail: error.localizedDescription
                )
            }
        }

        do {
            try encodedEnvelope.write(to: primaryURL, options: [.atomic])
        } catch {
            throw ApsisError.persistenceWriteFailed(
                fileName: slice.fileName,
                detail: error.localizedDescription
            )
        }
    }

    private func readSealedSlice<Payload: Codable & Sendable>(
        _ payloadType: Payload.Type,
        slice: ObservatoryStorageSlice
    ) throws -> Payload? {
        let primaryURL = url(forFileName: slice.fileName)
        guard fileManager.fileExists(atPath: primaryURL.path) else {
            return nil
        }

        let rawData: Data
        do {
            rawData = try Data(contentsOf: primaryURL)
        } catch {
            throw ApsisError.persistenceReadFailed(
                fileName: slice.fileName,
                detail: error.localizedDescription
            )
        }

        let envelope = try decodeAndVerifyEnvelope(
            payloadType,
            from: rawData,
            fileName: slice.fileName,
            expectedSliceIdentifier: slice.rawValue
        )
        return envelope.payload
    }

    /// 【业务意图】：按切片索引映射对应的业务载荷类型并执行全量信封与 SHA-256 校验，防止损坏的 `.bak` 覆盖主归档。
    /// 【边界条件】：覆盖 `ObservatoryStorageSlice` 全量 8 个切片；任一解码、版本、切片标识或摘要不匹配均抛出错误。
    /// 【副作用说明】：纯内存反序列化与哈希校验，无磁盘写入。
    private func verifyBackupArchiveData(
        _ backupData: Data,
        slice: ObservatoryStorageSlice
    ) throws {
        let backupName = slice.backupFileName
        let sliceID = slice.rawValue
        switch slice {
        case .settings:
            _ = try decodeAndVerifyEnvelope(ObservatorySettings.self, from: backupData, fileName: backupName, expectedSliceIdentifier: sliceID)
        case .lessonProgress:
            _ = try decodeAndVerifyEnvelope([String: LessonProgressRecord].self, from: backupData, fileName: backupName, expectedSliceIdentifier: sliceID)
        case .recallCards:
            _ = try decodeAndVerifyEnvelope([RecallCard].self, from: backupData, fileName: backupName, expectedSliceIdentifier: sliceID)
        case .calibrationSamples:
            _ = try decodeAndVerifyEnvelope([CalibrationSampleRecord].self, from: backupData, fileName: backupName, expectedSliceIdentifier: sliceID)
        case .teachBackDrafts:
            _ = try decodeAndVerifyEnvelope([String: TeachBackDraftEntry].self, from: backupData, fileName: backupName, expectedSliceIdentifier: sliceID)
        case .orbitalWorkbench:
            _ = try decodeAndVerifyEnvelope(OrbitalWorkbenchState.self, from: backupData, fileName: backupName, expectedSliceIdentifier: sliceID)
        case .celestialRig:
            _ = try decodeAndVerifyEnvelope(CelestialRigState.self, from: backupData, fileName: backupName, expectedSliceIdentifier: sliceID)
        case .opticalTrain:
            _ = try decodeAndVerifyEnvelope(OpticalTrain.self, from: backupData, fileName: backupName, expectedSliceIdentifier: sliceID)
        }
    }

    /// 【业务意图】：解码密封持久化信封，依次校验 JSON 结构、Schema 版本、切片标识与规范化 SHA-256 摘要。
    /// 【边界条件】：JSON 失败、切片标识不匹配或 SHA-256 不一致抛出 `ApsisError.corruptedArchive`；版本越界抛出 `ApsisError.schemaVersionMismatch`。
    /// 【副作用说明】：纯内存解码与哈希校验，无副作用。
    private func decodeAndVerifyEnvelope<Payload: Codable & Sendable>(
        _ payloadType: Payload.Type,
        from rawData: Data,
        fileName: String,
        expectedSliceIdentifier: String
    ) throws -> SealedPersistenceEnvelope<Payload> {
        let decoder = Self.makeCanonicalDecoder()
        let envelope: SealedPersistenceEnvelope<Payload>
        do {
            envelope = try decoder.decode(SealedPersistenceEnvelope<Payload>.self, from: rawData)
        } catch {
            throw ApsisError.corruptedArchive(
                fileName: fileName,
                expectedChecksum: "valid_envelope_json",
                actualChecksum: "decode_failure:\(error.localizedDescription)"
            )
        }

        guard envelope.schemaVersion >= 1 && envelope.schemaVersion <= Self.supportedSchemaVersion else {
            throw ApsisError.schemaVersionMismatch(
                foundVersion: envelope.schemaVersion,
                supportedVersion: Self.supportedSchemaVersion
            )
        }

        guard envelope.sliceIdentifier == expectedSliceIdentifier else {
            throw ApsisError.corruptedArchive(
                fileName: fileName,
                expectedChecksum: expectedSliceIdentifier,
                actualChecksum: envelope.sliceIdentifier
            )
        }

        let actualDigest = try Self.computeCanonicalSHA256(of: envelope.payload, fileName: fileName)
        guard actualDigest == envelope.sha256Hex else {
            throw ApsisError.corruptedArchive(
                fileName: fileName,
                expectedChecksum: envelope.sha256Hex,
                actualChecksum: actualDigest
            )
        }
        return envelope
    }

    private func wrapInSealedEnvelope<Payload: Codable & Sendable>(
        _ payload: Payload,
        sliceIdentifier: String
    ) throws -> SealedPersistenceEnvelope<Payload> {
        let digestHex = try Self.computeCanonicalSHA256(of: payload, fileName: sliceIdentifier)
        return SealedPersistenceEnvelope(
            schemaVersion: Self.supportedSchemaVersion,
            savedAt: clock.now,
            sliceIdentifier: sliceIdentifier,
            sha256Hex: digestHex,
            payload: payload
        )
    }

    /// 【业务意图】：使用规范化 JSON 编码器对载荷进行确定性序列化并计算小写十六进制 SHA-256 摘要，供文件仓库与内存替身仓库共用。
    /// 【边界条件】：强制关闭缩进换行并开启 `.sortedKeys`，保证不同仓库及跨运行周期校验和字节一致。
    /// 【副作用说明】：纯内存编码与哈希计算；编码失败抛出 `ApsisError.persistenceWriteFailed`。
    nonisolated static func computeCanonicalSHA256<Payload: Codable & Sendable>(
        of payload: Payload,
        fileName: String
    ) throws -> String {
        let encoder = makeCanonicalEncoder(prettyPrinted: false)
        let payloadBytes: Data
        do {
            payloadBytes = try encoder.encode(payload)
        } catch {
            throw ApsisError.persistenceWriteFailed(
                fileName: fileName,
                detail: "Checksum canonicalization failed: \(error.localizedDescription)"
            )
        }
        let digest = SHA256.hash(data: payloadBytes)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    /// 【业务意图】：构造具备有序键、ISO-8601 日期及非有限浮点数安全序列化策略的规范化 JSON 编码器。
    /// 【边界条件】：计算 SHA-256 校验和及跨仓库导出归档时均应传 `prettyPrinted: false`，确保外层信封与内层载荷字节级确定性一致。
    /// 【副作用说明】：无。
    nonisolated static func makeCanonicalEncoder(prettyPrinted: Bool) -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = prettyPrinted ? [.sortedKeys, .prettyPrinted] : [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        encoder.nonConformingFloatEncodingStrategy = .convertToString(
            positiveInfinity: "+Infinity",
            negativeInfinity: "-Infinity",
            nan: "NaN"
        )
        return encoder
    }

    private static func makeCanonicalDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.nonConformingFloatDecodingStrategy = .convertFromString(
            positiveInfinity: "+Infinity",
            negativeInfinity: "-Infinity",
            nan: "NaN"
        )
        return decoder
    }
}
