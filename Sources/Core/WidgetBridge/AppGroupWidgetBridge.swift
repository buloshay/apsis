import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

/// 【职责说明】：描述桌面小组件桥接层在快照编解码与容器读写期间可能产生的独立错误类型。
/// 【设计模式】：独立边界错误枚举（Boundary Error）。
/// 【设计原则】：遵循接口隔离原则(ISP)，仅依赖 `Foundation`，保证在 `ApsisWidgetExtension` 中独立编译通过。
public enum WidgetBridgeError: Error, Sendable, Equatable, LocalizedError {
    /// 目标快照结构版本号低于安全下限或高于当前识别版本。
    case unsupportedSchemaVersion(found: Int, supported: Int)
    /// JSON 序列化失败。
    case encodingFailed(detail: String)
    /// App Group 容器与兜底本地文件写入均失败。
    case storageWriteFailed(detail: String)
    /// 快照清除失败。
    case storageClearFailed(detail: String)

    /// 纯英文人类可读错误说明。
    public var errorDescription: String? {
        switch self {
        case let .unsupportedSchemaVersion(found, supported):
            return "Widget snapshot schema version \(found) is incompatible with supported version \(supported)."
        case let .encodingFailed(detail):
            return "Failed to encode widget snapshot payload: \(detail)"
        case let .storageWriteFailed(detail):
            return "Failed to write widget snapshot to shared storage: \(detail)"
        case let .storageClearFailed(detail):
            return "Failed to clear widget snapshot from shared storage: \(detail)"
        }
    }
}

/// 【职责说明】：在主应用与 `ApsisWidgetExtension` 之间同步 `ApsisWidgetSnapshot` 跨进程快照并触发 WidgetKit 时间线刷新。
/// 【设计模式】：桥接模式（Bridge）+ 分级容错存储适配器（Tiered Container Adapter）。
/// 【设计原则】：遵循单一职责原则(SRP)与最小知识原则(LoD)，在缺少签名 App Group 权限的模拟器上优雅降级到本地回退目录。
public struct AppGroupWidgetBridge: Sendable {
    /// 默认共享 App Group 容器标识符。
    public static let defaultAppGroupIdentifier = "group.com.apsis.observatory"
    /// 默认快照 JSON 文件名。
    public static let defaultSnapshotFileName = "apsis_widget_snapshot.json"
    /// 默认 `UserDefaults` 存储键。
    public static let defaultUserDefaultsKey = "com.apsis.observatory.widget_snapshot.v1"
    /// 当前桥接层支持的最大快照架构版本。
    public static let supportedSchemaVersion = 1

    /// App Group 标识符。
    public let appGroupIdentifier: String
    /// 共享容器内快照文件名。
    public let snapshotFileName: String
    /// 共享 `UserDefaults` 存储键。
    public let defaultsKey: String
    /// 当未签发 App Group 权限或测试环境隔离时使用的显式本地回退目录。
    public let explicitFallbackDirectoryURL: URL?

    /// 【业务意图】：初始化跨进程小组件快照同步桥接器。
    /// 【边界条件】：若传入 `explicitFallbackDirectoryURL`，读写将优先隔离落盘在该目录下，保障并发测试互不干扰。
    /// 【副作用说明】：纯值初始化，不立即执行磁盘 I/O。
    public init(
        appGroupIdentifier: String = AppGroupWidgetBridge.defaultAppGroupIdentifier,
        snapshotFileName: String = AppGroupWidgetBridge.defaultSnapshotFileName,
        defaultsKey: String = AppGroupWidgetBridge.defaultUserDefaultsKey,
        explicitFallbackDirectoryURL: URL? = nil
    ) {
        self.appGroupIdentifier = appGroupIdentifier
        self.snapshotFileName = snapshotFileName
        self.defaultsKey = defaultsKey
        self.explicitFallbackDirectoryURL = explicitFallbackDirectoryURL
    }

    /// 【业务意图】：以异步方式发布最新观测台小组件快照并通知 WidgetKit 重载全部小组件时间线。
    /// 【边界条件】：拒绝写入不兼容的高版本快照；采用原子文件写入防止读取到半截 JSON。
    /// 【副作用说明】：写入共享存储并向系统 `WidgetCenter` 发送刷新信号。
    public func publishSnapshot(_ snapshot: ApsisWidgetSnapshot) async throws {
        try writeSnapshotSync(snapshot)
        await reloadWidgetTimelines()
    }

    /// 【业务意图】：以异步方式读取当前已发布的最新快照，若尚未持久化或已损坏则返回 `nil`。
    /// 【边界条件】：无抛出设计，读入版本不兼容或损坏时安全忽略返回 `nil`。
    /// 【副作用说明】：只读文件与用户默认配置查询。
    public func loadPublishedSnapshot() async -> ApsisWidgetSnapshot? {
        readSnapshotSync()
    }

    /// 【业务意图】：清除已发布的桌面小组件快照（例如重置学习档案时）。
    /// 【边界条件】：目标不存在时不视为错误。
    /// 【副作用说明】：删除共享文件及 `UserDefaults` 中的镜像条目并触发小组件刷新。
    public func clearPublishedSnapshot() async throws {
        try deleteSnapshotSync()
        await reloadWidgetTimelines()
    }

    /// 【业务意图】：请求系统 `WidgetCenter` 重新加载所有与本应用关联的小组件时间线。
    /// 【边界条件】：在非支持 WidgetKit 的编译环境下安全空转。
    /// 【副作用说明】：调用系统 `WidgetCenter.shared.reloadAllTimelines()`。
    public func reloadWidgetTimelines() async {
        #if canImport(WidgetKit)
        await MainActor.run {
            WidgetCenter.shared.reloadAllTimelines()
        }
        #endif
    }

    /// 【业务意图】：供 `TimelineProvider` 同步路径使用的非阻塞本地快照写入辅助方法。
    /// 【边界条件】：采用 `.atomic` 写盘确保读端永远不会读取到局部截断 JSON。
    /// 【副作用说明】：在磁盘与共享偏好存储写入 JSON 数据。
    public func writeSnapshotSync(_ snapshot: ApsisWidgetSnapshot) throws {
        guard snapshot.schemaVersion <= Self.supportedSchemaVersion else {
            throw WidgetBridgeError.unsupportedSchemaVersion(
                found: snapshot.schemaVersion,
                supported: Self.supportedSchemaVersion
            )
        }

        let encoder = Self.makeEncoder()
        let encodedData: Data
        do {
            encodedData = try encoder.encode(snapshot)
        } catch {
            throw WidgetBridgeError.encodingFailed(detail: error.localizedDescription)
        }

        if let testDir = explicitFallbackDirectoryURL {
            try writeDataAtomically(encodedData, intoDirectory: testDir)
            return
        }

        var wroteAtLeastOneStore = false
        if let groupFileDir = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) {
            try writeDataAtomically(encodedData, intoDirectory: groupFileDir)
            wroteAtLeastOneStore = true
        }

        if let suiteDefaults = UserDefaults(suiteName: appGroupIdentifier) {
            suiteDefaults.set(encodedData, forKey: defaultsKey)
            wroteAtLeastOneStore = true
        }

        if !wroteAtLeastOneStore, let fallbackDir = defaultLocalFallbackDirectory() {
            try writeDataAtomically(encodedData, intoDirectory: fallbackDir)
            wroteAtLeastOneStore = true
        }

        if !wroteAtLeastOneStore {
            throw WidgetBridgeError.storageWriteFailed(
                detail: "Neither App Group container nor local caches directory was writable."
            )
        }
    }

    /// 【业务意图】：供 WidgetKit `TimelineProvider` 同步读取共享快照，按文件优先、UserDefaults 次之顺序回退。
    /// 【边界条件】：反序列化失败或版本不匹配时安全回退返回 `nil`。
    /// 【副作用说明】：只读 I/O。
    public func readSnapshotSync() -> ApsisWidgetSnapshot? {
        let decoder = Self.makeDecoder()

        if let testDir = explicitFallbackDirectoryURL {
            return decodeSnapshot(
                fromFile: testDir.appendingPathComponent(snapshotFileName),
                decoder: decoder
            )
        }

        if let groupDir = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ),
           let fromGroupFile = decodeSnapshot(
               fromFile: groupDir.appendingPathComponent(snapshotFileName),
               decoder: decoder
           ) {
            return fromGroupFile
        }

        if let suiteDefaults = UserDefaults(suiteName: appGroupIdentifier),
           let data = suiteDefaults.data(forKey: defaultsKey) {
            do {
                let decoded = try decoder.decode(ApsisWidgetSnapshot.self, from: data)
                if decoded.schemaVersion <= Self.supportedSchemaVersion {
                    return decoded
                }
            } catch {
                return nil
            }
        }

        if let fallbackDir = defaultLocalFallbackDirectory(),
           let fromFallback = decodeSnapshot(
               fromFile: fallbackDir.appendingPathComponent(snapshotFileName),
               decoder: decoder
           ) {
            return fromFallback
        }

        return nil
    }

    /// 【业务意图】：同步清除各层容器中存储的小组件快照文件与键值。
    /// 【边界条件】：忽略不存在的文件，仅在真实文件系统拒绝删除时抛出错误。
    /// 【副作用说明】：从共享目录与 `UserDefaults` 移除数据。
    public func deleteSnapshotSync() throws {
        if let testDir = explicitFallbackDirectoryURL {
            try removeFileIfPresent(at: testDir.appendingPathComponent(snapshotFileName))
            return
        }

        if let groupDir = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) {
            try removeFileIfPresent(at: groupDir.appendingPathComponent(snapshotFileName))
        }
        if let suiteDefaults = UserDefaults(suiteName: appGroupIdentifier) {
            suiteDefaults.removeObject(forKey: defaultsKey)
        }
        if let fallbackDir = defaultLocalFallbackDirectory() {
            try removeFileIfPresent(at: fallbackDir.appendingPathComponent(snapshotFileName))
        }
    }

    private func writeDataAtomically(_ data: Data, intoDirectory directory: URL) throws {
        let fm = FileManager.default
        do {
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
            let targetURL = directory.appendingPathComponent(snapshotFileName)
            try data.write(to: targetURL, options: [.atomic])
        } catch {
            throw WidgetBridgeError.storageWriteFailed(detail: error.localizedDescription)
        }
    }

    private func removeFileIfPresent(at fileURL: URL) throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else { return }
        do {
            try fm.removeItem(at: fileURL)
        } catch {
            throw WidgetBridgeError.storageClearFailed(detail: error.localizedDescription)
        }
    }

    private func decodeSnapshot(fromFile fileURL: URL, decoder: JSONDecoder) -> ApsisWidgetSnapshot? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try decoder.decode(ApsisWidgetSnapshot.self, from: data)
            guard decoded.schemaVersion <= Self.supportedSchemaVersion else { return nil }
            return decoded
        } catch {
            return nil
        }
    }

    private func defaultLocalFallbackDirectory() -> URL? {
        FileManager.default
            .urls(for: .cachesDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent("ApsisWidgetBridge", isDirectory: true)
    }

    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
