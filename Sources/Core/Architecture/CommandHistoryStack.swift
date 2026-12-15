import Foundation
import Observation

/// 【职责说明】：定义支持执行、撤销与连续交互合并的可逆观测台命令抽象。
/// 【设计模式】：命令模式（Command Pattern）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与依赖倒置原则(DIP)。
public protocol UndoableObservatoryCommand: Sendable {
    /// 命令实例唯一标识。
    var commandID: UUID { get }
    /// 面向 UI 提示与审计日志的纯英文命令摘要。
    var commandDescription: String { get }
    /// 命令所属功能域标签（例如 `"orbital"`, `"optics"`, `"celestial"`, `"feynman"`）。
    var domainTag: String { get }
    /// 命令合并键，相同合并键的连续高频调节可压缩为单次撤销节点。
    var coalesceKey: String? { get }

    /// 【业务意图】：正向前进执行命令目标变更。
    /// 【边界条件】：实现方需保证失败时不留下半成品状态。
    /// 【副作用说明】：变更对应工作台或草稿状态。
    func execute() async throws

    /// 【业务意图】：精确回滚本命令产生的全部变更。
    /// 【边界条件】：必须具备幂等可重复重做能力。
    /// 【副作用说明】：将状态恢复到执行前快照。
    func undo() async throws

    /// 【业务意图】：将当前新命令与相邻的上一条未撤销命令合并（如滑块连续拖动）。
    /// 【边界条件】：返回 `nil` 表示不合并，保留为独立历史条目。
    /// 【副作用说明】：纯构造新命令对象。
    func merged(withPrevious previous: any UndoableObservatoryCommand) -> (any UndoableObservatoryCommand)?
}

/// 【职责说明】：为 `UndoableObservatoryCommand` 协议提供默认不合并策略实现，简化简单离散命令样板代码。
/// 【设计模式】：协议默认实现扩展（Protocol Extension Default）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public extension UndoableObservatoryCommand {
    /// 【业务意图】：默认不参与相邻命令合并，保持每一步操作作为独立可撤销历史条目。
    /// 【边界条件】：始终返回 `nil`。
    /// 【副作用说明】：纯只读属性。
    var coalesceKey: String? { nil }

    /// 【业务意图】：默认拒绝与前序命令合并，由需要高频防抖合并的滑块/编辑命令按需覆盖。
    /// 【边界条件】：始终返回 `nil`。
    /// 【副作用说明】：纯函数，无副作用。
    func merged(withPrevious previous: any UndoableObservatoryCommand) -> (any UndoableObservatoryCommand)? {
        nil
    }
}

/// 【职责说明】：通用状态快照命令实现，适合将不可变值类型状态变更快速包装为可撤销命令。
/// 【设计模式】：泛型值快照命令（Memento-Backed Command）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 值语义并发安全规范。
public struct ValueSnapshotCommand<State: Sendable & Equatable>: UndoableObservatoryCommand {
    /// 命令唯一标识。
    public let commandID: UUID
    /// 面向 UI 的英文命令描述。
    public let commandDescription: String
    /// 功能域标签。
    public let domainTag: String
    /// 合并键（若非空且相同，连续滑块编辑将保留初始 `before` 与最新 `after`）。
    public let coalesceKey: String?
    /// 变更前状态快照。
    public let beforeState: State
    /// 变更后状态快照。
    public let afterState: State
    private let applyHandler: @Sendable (State) async throws -> Void

    /// 【业务意图】：基于变更前后快照及异步应用回调构造可逆命令。
    /// 【边界条件】：支持连续滑动时自动合并中间态，只保留起点与终点。
    /// 【副作用说明】：无立即副作用，调用 `execute`/`undo` 时触发回调。
    public init(
        commandID: UUID = UUID(),
        commandDescription: String,
        domainTag: String,
        coalesceKey: String? = nil,
        beforeState: State,
        afterState: State,
        apply: @escaping @Sendable (State) async throws -> Void
    ) {
        self.commandID = commandID
        self.commandDescription = commandDescription
        self.domainTag = domainTag
        self.coalesceKey = coalesceKey
        self.beforeState = beforeState
        self.afterState = afterState
        self.applyHandler = apply
    }

    /// 【业务意图】：应用目标状态 `afterState`。
    /// 【边界条件】：若应用句柄抛出错误则向上透传。
    /// 【副作用说明】：调用外部状态写入回调。
    public func execute() async throws {
        try await applyHandler(afterState)
    }

    /// 【业务意图】：恢复至变更前状态 `beforeState`。
    /// 【边界条件】：若恢复句柄抛出错误则向上透传。
    /// 【副作用说明】：调用外部状态写入回调。
    public func undo() async throws {
        try await applyHandler(beforeState)
    }

    /// 【业务意图】：当合并键一致且前序命令同为 `ValueSnapshotCommand<State>` 时，融合为单次净变更命令。
    /// 【边界条件】：仅在 `coalesceKey` 非空且完全匹配时合并。
    /// 【副作用说明】：纯值组合，不触发执行。
    public func merged(withPrevious previous: any UndoableObservatoryCommand) -> (any UndoableObservatoryCommand)? {
        guard let key = coalesceKey,
              let previousTyped = previous as? ValueSnapshotCommand<State>,
              previousTyped.coalesceKey == key
        else {
            return nil
        }
        return ValueSnapshotCommand<State>(
            commandID: commandID,
            commandDescription: commandDescription,
            domainTag: domainTag,
            coalesceKey: key,
            beforeState: previousTyped.beforeState,
            afterState: afterState,
            apply: applyHandler
        )
    }
}

/// 【职责说明】：标识命令审计日志中的操作类别。
/// 【设计模式】：枚举状态标签。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum CommandAuditActionKind: String, Sendable, Codable, CaseIterable, Equatable {
    /// 命令初次执行并压入撤销栈。
    case executed
    /// 命令与相邻同键命令合并压缩。
    case coalesced
    /// 命令被撤销并移入重做栈。
    case undone
    /// 命令被重做并恢复至撤销栈。
    case redone
    /// 命令历史记录被主动清空。
    case cleared
}

/// 【职责说明】：记录每一次命令入栈、合并、撤销或重做的完整不可变审计条目。
/// 【设计模式】：审计日志值对象（Immutable Audit Record）。
/// 【设计原则】：遵循单一职责原则(SRP)与可观测性原则。
public struct CommandAuditEntry: Sendable, Codable, Equatable, Identifiable {
    /// 审计条目唯一标识。
    public let id: UUID
    /// 关联的命令标识。
    public let commandID: UUID
    /// 发生的栈操作类别。
    public let actionKind: CommandAuditActionKind
    /// 命令描述文本。
    public let description: String
    /// 所属功能域标签。
    public let domainTag: String
    /// 动作发生时间戳。
    public let timestamp: Date
    /// 动作结束后撤销栈深度。
    public let undoDepthAfter: Int
    /// 动作结束后重做栈深度。
    public let redoDepthAfter: Int

    /// 【业务意图】：构造标准命令审计条目。
    /// 【边界条件】：纯值初始化，不校验深度的正负。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        commandID: UUID,
        actionKind: CommandAuditActionKind,
        description: String,
        domainTag: String,
        timestamp: Date,
        undoDepthAfter: Int,
        redoDepthAfter: Int
    ) {
        self.id = id
        self.commandID = commandID
        self.actionKind = actionKind
        self.description = description
        self.domainTag = domainTag
        self.timestamp = timestamp
        self.undoDepthAfter = undoDepthAfter
        self.redoDepthAfter = redoDepthAfter
    }
}

/// 【职责说明】：管理可观察的观测台命令撤销/重做栈，支持有限栈深度淘汰、高频合并与全量审计日志。
/// 【设计模式】：命令管理器（Command Invoker）+ 观察者广播联动。
/// 【设计原则】：遵循单一职责原则(SRP)与 SwiftUI 主线程响应式状态管理规范。
@Observable
@MainActor
public final class CommandHistoryStack {
    /// 默认最大撤销步数限制。
    public let maxDepth: Int
    /// 连续同键命令允许自动合并的时间窗口（秒）。
    public let coalesceWindowSeconds: TimeInterval

    private var undoStack: [any UndoableObservatoryCommand] = []
    private var redoStack: [any UndoableObservatoryCommand] = []
    private var lastCommandTimestamp: Date?
    private var isHistoryTransitionInFlight: Bool = false
    private var stackGeneration: UInt64 = 0
    private let clock: any ClockProtocol
    private let eventBus: DomainEventBus?

    /// 供设置面板或诊断抽屉查看的完整命令审计流水（按时间先后追加）。
    public private(set) var auditLog: [CommandAuditEntry] = []

    /// 当前是否允许执行撤销操作。
    public var canUndo: Bool { !undoStack.isEmpty }
    /// 当前是否允许执行重做操作。
    public var canRedo: Bool { !redoStack.isEmpty }
    /// 当前可撤销的命令数量。
    public var undoCount: Int { undoStack.count }
    /// 当前可重做的命令数量。
    public var redoCount: Int { redoStack.count }
    /// 下一步将要撤销的命令描述（供按钮辅助标签使用）。
    public var nextUndoDescription: String? { undoStack.last?.commandDescription }
    /// 下一步将要重做的命令描述（供按钮辅助标签使用）。
    public var nextRedoDescription: String? { redoStack.last?.commandDescription }

    /// 【业务意图】：初始化主线程可观察命令历史栈。
    /// 【边界条件】：`maxDepth` 至少钳制为 1；可选择注入领域事件总线实现多感官反馈联动。
    /// 【副作用说明】：初始化空撤销/重做栈与审计日志。
    public init(
        maxDepth: Int = 64,
        coalesceWindowSeconds: TimeInterval = 0.85,
        clock: any ClockProtocol = SystemClock(),
        eventBus: DomainEventBus? = nil
    ) {
        self.maxDepth = max(1, maxDepth)
        self.coalesceWindowSeconds = max(0.0, coalesceWindowSeconds)
        self.clock = clock
        self.eventBus = eventBus
    }

    /// 【业务意图】：执行命令并将其压入撤销栈，清空失效的重做分支。
    /// 【边界条件】：若命令执行抛出异常，不会污染撤销/重做栈；支持时间窗内合并高频同键命令。
    /// 【副作用说明】：执行命令回调、更新栈与审计日志，并向事件总线发布变更事件。
    public func perform(_ command: any UndoableObservatoryCommand) async throws {
        do {
            try await command.execute()
        } catch {
            throw ApsisError.commandExecutionFailed(
                commandDescription: command.commandDescription,
                reason: error.localizedDescription
            )
        }
        pushCommittedCommand(command)
    }

    /// 【业务意图】：将已经即时应用到视图状态的变更（如手势拖拽结束时）直接录入撤销历史而不重复执行。
    /// 【边界条件】：支持与上条同键命令在时间窗内合并；超出 `maxDepth` 自动裁剪最旧节点。
    /// 【副作用说明】：更新撤销栈、清空重做栈、追加审计日志并发布历史变更事件。
    public func recordCommitted(_ command: any UndoableObservatoryCommand) {
        pushCommittedCommand(command)
    }

    /// 【业务意图】：撤销最近一条已执行命令，并将其压入重做栈。
    /// 【边界条件】：撤销栈为空时抛出 `ApsisError.commandHistoryEmpty`；并发连点保护避免重叠 `await` 状态竞争；等待持久化期间若历史栈被清空或并发修改，绝不盲目越界弹出其他命令。
    /// 【副作用说明】：触发命令 `undo()` 回调、调整双栈并记录审计。
    public func undo() async throws {
        guard !isHistoryTransitionInFlight else { return }
        guard let target = undoStack.last else {
            throw ApsisError.commandHistoryEmpty(operation: "undo")
        }
        isHistoryTransitionInFlight = true
        defer { isHistoryTransitionInFlight = false }
        let generationBeforeAwait = stackGeneration
        do {
            try await target.undo()
        } catch {
            throw ApsisError.commandExecutionFailed(
                commandDescription: target.commandDescription,
                reason: error.localizedDescription
            )
        }
        guard stackGeneration == generationBeforeAwait,
              let matchIndex = undoStack.lastIndex(where: { $0.commandID == target.commandID })
        else {
            throw CancellationError()
        }
        undoStack.remove(at: matchIndex)
        redoStack.append(target)
        lastCommandTimestamp = nil
        appendAudit(
            command: target,
            action: .undone
        )
        publishMutationEvent(summary: "Undid: \(target.commandDescription)")
    }

    /// 【业务意图】：重做最近一条被撤销的命令，并将其重新压回撤销栈。
    /// 【边界条件】：重做栈为空时抛出 `ApsisError.commandHistoryEmpty`；并发连点或栈代数变更时安全退出，绝不误删新入栈记录。
    /// 【副作用说明】：触发命令 `execute()` 回调、调整双栈并记录审计。
    public func redo() async throws {
        guard !isHistoryTransitionInFlight else { return }
        guard let target = redoStack.last else {
            throw ApsisError.commandHistoryEmpty(operation: "redo")
        }
        isHistoryTransitionInFlight = true
        defer { isHistoryTransitionInFlight = false }
        let generationBeforeAwait = stackGeneration
        do {
            try await target.execute()
        } catch {
            throw ApsisError.commandExecutionFailed(
                commandDescription: target.commandDescription,
                reason: error.localizedDescription
            )
        }
        guard stackGeneration == generationBeforeAwait,
              let matchIndex = redoStack.lastIndex(where: { $0.commandID == target.commandID })
        else {
            throw CancellationError()
        }
        redoStack.remove(at: matchIndex)
        undoStack.append(target)
        if undoStack.count > maxDepth {
            undoStack.removeFirst(undoStack.count - maxDepth)
        }
        lastCommandTimestamp = nil
        appendAudit(
            command: target,
            action: .redone
        )
        publishMutationEvent(summary: "Redid: \(target.commandDescription)")
    }

    /// 【业务意图】：清空当前所有撤销与重做栈（如切换课程或重置工作台），并留下审计记录。
    /// 【边界条件】：历史本来为空时仅触发一次状态清空保证；同步递增 `stackGeneration` 使任何在途回滚失效。
    /// 【副作用说明】：清空双栈、重置合并计时器并通知事件总线。
    public func clear(reason: String = "Cleared command history") {
        stackGeneration &+= 1
        undoStack.removeAll()
        redoStack.removeAll()
        lastCommandTimestamp = nil
        auditLog.append(
            CommandAuditEntry(
                commandID: UUID(),
                actionKind: .cleared,
                description: reason,
                domainTag: "system",
                timestamp: clock.now,
                undoDepthAfter: 0,
                redoDepthAfter: 0
            )
        )
        trimAuditLogIfNeeded()
        publishMutationEvent(summary: reason)
    }

    private func pushCommittedCommand(_ command: any UndoableObservatoryCommand) {
        stackGeneration &+= 1
        let now = clock.now
        var didCoalesce = false
        if let previous = undoStack.last,
           let lastTime = lastCommandTimestamp,
           now.timeIntervalSince(lastTime) <= coalesceWindowSeconds,
           let merged = command.merged(withPrevious: previous) {
            undoStack[undoStack.count - 1] = merged
            didCoalesce = true
        } else {
            undoStack.append(command)
            if undoStack.count > maxDepth {
                undoStack.removeFirst(undoStack.count - maxDepth)
            }
        }

        redoStack.removeAll()
        lastCommandTimestamp = now
        appendAudit(
            command: undoStack.last ?? command,
            action: didCoalesce ? .coalesced : .executed
        )
        publishMutationEvent(summary: command.commandDescription)
    }

    private func appendAudit(
        command: any UndoableObservatoryCommand,
        action: CommandAuditActionKind
    ) {
        auditLog.append(
            CommandAuditEntry(
                commandID: command.commandID,
                actionKind: action,
                description: command.commandDescription,
                domainTag: command.domainTag,
                timestamp: clock.now,
                undoDepthAfter: undoStack.count,
                redoDepthAfter: redoStack.count
            )
        )
        trimAuditLogIfNeeded()
    }

    private func trimAuditLogIfNeeded() {
        let maxAuditEntries = max(128, maxDepth * 4)
        if auditLog.count > maxAuditEntries {
            auditLog.removeFirst(auditLog.count - maxAuditEntries)
        }
    }

    private func publishMutationEvent(summary: String) {
        guard let eventBus else { return }
        let undoAvailable = canUndo
        let redoAvailable = canRedo
        Task {
            await eventBus.publish(
                .commandHistoryMutated(
                    canUndo: undoAvailable,
                    canRedo: redoAvailable,
                    latestSummary: summary
                ),
                source: "CommandHistoryStack"
            )
        }
    }
}
