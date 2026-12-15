import Foundation

/// 【职责说明】：标识领域事件的语义分类，便于观察者按领域精准订阅。
/// 【设计模式】：分类枚举标签（Typed Event Category）。
/// 【设计原则】：遵循接口隔离原则(ISP)，避免所有监听者被迫解析全量事件负载。
public enum ObservatoryEventCategory: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 轨道力学与航天机动事件。
    case orbital
    /// 天球几何与历法食相事件。
    case celestial
    /// 光学追迹与像差评测事件。
    case optics
    /// 费曼教学法阶段与复述诊断事件。
    case feynman
    /// FSRS 间隔重复复习与置信校准事件。
    case recall
    /// 视觉主题与界面外观切换事件。
    case appearance
    /// 触觉与程序化声学感官提示事件。
    case sensory
    /// 命令历史与小组件同步基础设施事件。
    case system
}

/// 【职责说明】：定义 Apsis 观测台跨模块广播的全部强类型领域事件，替代紧耦合回调链。
/// 【设计模式】：观察者/发布-订阅事件载体（Observer Domain Event）。
/// 【设计原则】：遵循迪米特法则(LoD)与依赖倒置原则(DIP)，全量载荷保持 `Sendable` 与可序列化。
public enum ObservatoryDomainEvent: Sendable, Codable, Equatable {
    /// 轨道机动节点执行或脉冲参数变更完成。
    case orbitalBurnExecuted(
        missionID: UUID,
        nodeID: UUID,
        deltaVMetersPerSecond: Double,
        resultingEccentricity: Double
    )
    /// 参考天体切换并触发轨道参数重算。
    case orbitalBodySelected(
        bodyID: String,
        apoapsisMeters: Double,
        periapsisMeters: Double
    )
    /// 天球仪时间、观测者纬度或投影算法更新。
    case celestialRigUpdated(
        julianDate: Double,
        observerLatitudeDeg: Double,
        projectionKindRaw: String
    )
    /// 日食或月食几何交点对齐检测结果刷新。
    case eclipseAlignmentDetected(
        classificationRaw: String,
        obscurationFraction: Double
    )
    /// 光学系统镜组配置修改并完成基线焦点重算。
    case opticalTrainModified(
        presetName: String,
        surfaceCount: Int,
        effectiveFocalLengthMM: Double,
        strehlRatio: Double
    )
    /// 光学多波长光线追迹与点列像差分析完成。
    case rayTraceCompleted(
        wavelengthNm: Double,
        rmsSpotRadiusMicrons: Double,
        chromaticShiftMicrons: Double
    )
    /// 费曼教学第 1 步直觉押注已锁定。
    case feynmanPredictionLocked(
        lessonID: String,
        selectedOptionID: String,
        confidencePercent: Int
    )
    /// 费曼教学第 2 步仿真物理验证目标已达成。
    case feynmanSimulationPredicateVerified(
        lessonID: String,
        moduleRaw: String
    )
    /// 费曼教学第 3 步注入故障已定位并修复。
    case faultProbeResolved(
        lessonID: String,
        faultID: String,
        attempts: Int,
        elapsedSeconds: Double
    )
    /// 费曼教学第 4 步明晰度复述评测完成。
    case teachBackEvaluated(
        lessonID: String,
        audienceRaw: String,
        clarityScore: Double,
        passed: Bool,
        wordCount: Int
    )
    /// 费曼掌握状态机成功推进到下一阶段。
    case masteryStageAdvanced(
        lessonID: String,
        fromStageRaw: String,
        toStageRaw: String,
        masteryPointsAwarded: Int
    )
    /// 记忆卡片完成一次 FSRS 复习评分。
    case recallCardReviewed(
        cardID: UUID,
        lessonID: String,
        gradeRaw: String,
        stabilityDays: Double,
        difficulty: Double,
        confidencePercent: Int
    )
    /// 应用全局主题外观（Midnight / Ivory / System）切换。
    case themeChanged(
        preferenceRaw: String,
        resolvedIsDark: Bool
    )
    /// 请求播放触觉震动波形。
    case tactileCueRequested(
        cueRaw: String,
        intensity: Double
    )
    /// 请求播放程序化声学和弦提示。
    case acousticCueRequested(
        cueRaw: String,
        fundamentalHz: Double,
        amplitude: Double
    )
    /// 命令撤销/重做栈状态发生变更。
    case commandHistoryMutated(
        canUndo: Bool,
        canRedo: Bool,
        latestSummary: String
    )
    /// 桌面小组件快照已刷新。
    case widgetSnapshotSynced(
        masteredCount: Int,
        dueRecallCount: Int,
        streakDays: Int
    )

    /// 当前事件所属领域分类，用于快速过滤订阅流。
    public var category: ObservatoryEventCategory {
        switch self {
        case .orbitalBurnExecuted, .orbitalBodySelected:
            return .orbital
        case .celestialRigUpdated, .eclipseAlignmentDetected:
            return .celestial
        case .opticalTrainModified, .rayTraceCompleted:
            return .optics
        case .feynmanPredictionLocked,
             .feynmanSimulationPredicateVerified,
             .faultProbeResolved,
             .teachBackEvaluated,
             .masteryStageAdvanced:
            return .feynman
        case .recallCardReviewed:
            return .recall
        case .themeChanged:
            return .appearance
        case .tactileCueRequested, .acousticCueRequested:
            return .sensory
        case .commandHistoryMutated, .widgetSnapshotSynced:
            return .system
        }
    }

    /// 供遥测日志使用的简洁英文事件名称。
    public var eventName: String {
        switch self {
        case .orbitalBurnExecuted: return "orbital_burn_executed"
        case .orbitalBodySelected: return "orbital_body_selected"
        case .celestialRigUpdated: return "celestial_rig_updated"
        case .eclipseAlignmentDetected: return "eclipse_alignment_detected"
        case .opticalTrainModified: return "optical_train_modified"
        case .rayTraceCompleted: return "ray_trace_completed"
        case .feynmanPredictionLocked: return "feynman_prediction_locked"
        case .feynmanSimulationPredicateVerified: return "feynman_simulation_verified"
        case .faultProbeResolved: return "fault_probe_resolved"
        case .teachBackEvaluated: return "teach_back_evaluated"
        case .masteryStageAdvanced: return "mastery_stage_advanced"
        case .recallCardReviewed: return "recall_card_reviewed"
        case .themeChanged: return "theme_changed"
        case .tactileCueRequested: return "tactile_cue_requested"
        case .acousticCueRequested: return "acoustic_cue_requested"
        case .commandHistoryMutated: return "command_history_mutated"
        case .widgetSnapshotSynced: return "widget_snapshot_synced"
        }
    }
}

/// 【职责说明】：包装事件载荷、单调递增序列号与来源元数据，提供可追溯的发布上下文。
/// 【设计模式】：事件信封（Event Envelope）。
/// 【设计原则】：遵循单一职责原则(SRP)与不可变数据流设计。
public struct DomainEventEnvelope: Sendable, Codable, Equatable, Identifiable {
    /// 事件信封唯一标识。
    public let id: UUID
    /// 总线内全局单调递增序号（从 1 开始）。
    public let sequenceNumber: UInt64
    /// 事件发布时的时钟时间戳。
    public let emittedAt: Date
    /// 发布者模块或门面名称。
    public let source: String
    /// 强类型领域事件内容。
    public let event: ObservatoryDomainEvent

    /// 【业务意图】：构造标准领域事件信封。
    /// 【边界条件】：调用方应由总线注入单调序号。
    /// 【副作用说明】：纯值初始化。
    public init(
        id: UUID = UUID(),
        sequenceNumber: UInt64,
        emittedAt: Date,
        source: String,
        event: ObservatoryDomainEvent
    ) {
        self.id = id
        self.sequenceNumber = sequenceNumber
        self.emittedAt = emittedAt
        self.source = source
        self.event = event
    }
}

/// 【职责说明】：基于 Swift Actor 与 `AsyncStream` 构建的多订阅者类型安全领域事件总线。
/// 【设计模式】：观察者/发布-订阅模式（Observer / Pub-Sub）+ 异步流中介者。
/// 【设计原则】：遵循迪米特法则(LoD)与 Swift 6 并发安全规范，彻底消除跨模块直接回调耦合。
public actor DomainEventBus {
    /// 【职责说明】：记录单个活跃订阅者的续体与可选分类过滤器。
    /// 【设计模式】：内部订阅槽位记录。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct SubscriberEntry {
        /// 订阅句柄唯一标识。
        let id: UUID
        /// 允许通过的事件分类集合；为 `nil` 时接收全量事件。
        let categories: Set<ObservatoryEventCategory>?
        /// 推送事件信封的异步流续体。
        let continuation: AsyncStream<DomainEventEnvelope>.Continuation
    }

    private let clock: any ClockProtocol
    private let maxHistoryCount: Int
    private var nextSequenceNumber: UInt64 = 0
    private var subscribers: [UUID: SubscriberEntry] = [:]
    private var historyRing: [DomainEventEnvelope] = []
    private var categoryCounts: [ObservatoryEventCategory: Int] = [:]

    /// 【业务意图】：初始化领域事件总线并注入时间源与历史环形缓冲容量。
    /// 【边界条件】：`maxHistoryCount` 至少钳制为 1，默认保留最近 256 条事件。
    /// 【副作用说明】：在 Actor 内部初始化状态存储。
    public init(
        clock: any ClockProtocol = SystemClock(),
        maxHistoryCount: Int = 256
    ) {
        self.clock = clock
        self.maxHistoryCount = max(1, maxHistoryCount)
    }

    /// 当前活跃的异步流订阅者数量。
    public var activeSubscriberCount: Int {
        subscribers.count
    }

    /// 总线自启动以来已发布的累计事件数量。
    public var totalPublishedCount: UInt64 {
        nextSequenceNumber
    }

    /// 【业务意图】：创建订阅全部或特定分类领域事件信封的 `AsyncStream`。
    /// 【边界条件】：支持多消费者并发订阅；当消费端取消任务或流终止时自动注销内部句柄，避免内存泄漏。
    /// 【副作用说明】：在 `subscribers` 字典注册新续体，并在流终止时异步清理。
    public func subscribe(
        categories: Set<ObservatoryEventCategory>? = nil,
        replayRecent: Int = 0
    ) -> AsyncStream<DomainEventEnvelope> {
        let subscriptionID = UUID()
        let recentSlice: [DomainEventEnvelope]
        if replayRecent > 0 {
            recentSlice = Array(
                historyRing
                    .filter { categories?.contains($0.event.category) ?? true }
                    .suffix(replayRecent)
            )
        } else {
            recentSlice = []
        }

        return AsyncStream(bufferingPolicy: .bufferingNewest(maxHistoryCount)) { continuation in
            for pastEnvelope in recentSlice {
                continuation.yield(pastEnvelope)
            }

            let entry = SubscriberEntry(
                id: subscriptionID,
                categories: categories,
                continuation: continuation
            )
            self.subscribers[subscriptionID] = entry

            continuation.onTermination = { @Sendable _ in
                Task {
                    await self.unregisterSubscriber(id: subscriptionID)
                }
            }
        }
    }

    /// 【业务意图】：订阅剥离信封元数据的强类型 `ObservatoryDomainEvent` 流，简化 UI 与感官监听器消费。
    /// 【边界条件】：支持按类别过滤；下游取消订阅后自动释放资源。
    /// 【副作用说明】：注册基础流并映射事件本体。
    public func subscribeEvents(
        categories: Set<ObservatoryEventCategory>? = nil
    ) -> AsyncStream<ObservatoryDomainEvent> {
        let envelopeStream = subscribe(categories: categories)
        return AsyncStream { continuation in
            let forwardTask = Task {
                for await envelope in envelopeStream {
                    continuation.yield(envelope.event)
                }
                continuation.finish()
            }
            continuation.onTermination = { @Sendable _ in
                forwardTask.cancel()
            }
        }
    }

    /// 【业务意图】：发布单条领域事件到所有匹配分类的活跃订阅者，并写入审计环形缓冲区。
    /// 【边界条件】：无订阅者时事件仍会记录到历史缓冲区并递增计数器。
    /// 【副作用说明】：递增单调序号、更新统计计数、向匹配流投递事件。
    @discardableResult
    public func publish(
        _ event: ObservatoryDomainEvent,
        source: String = "observatory"
    ) -> DomainEventEnvelope {
        nextSequenceNumber &+= 1
        let envelope = DomainEventEnvelope(
            sequenceNumber: nextSequenceNumber,
            emittedAt: clock.now,
            source: source,
            event: event
        )

        historyRing.append(envelope)
        if historyRing.count > maxHistoryCount {
            historyRing.removeFirst(historyRing.count - maxHistoryCount)
        }
        categoryCounts[event.category, default: 0] += 1

        for entry in subscribers.values {
            if let allowed = entry.categories, !allowed.contains(event.category) {
                continue
            }
            entry.continuation.yield(envelope)
        }
        return envelope
    }

    /// 【业务意图】：按顺序批量发布一组领域事件，保持序号严格连续。
    /// 【边界条件】：空数组不产生任何副作用。
    /// 【副作用说明】：逐条推进序列号并投递到匹配订阅者。
    @discardableResult
    public func publishBatch(
        _ events: [ObservatoryDomainEvent],
        source: String = "observatory"
    ) -> [DomainEventEnvelope] {
        guard !events.isEmpty else { return [] }
        return events.map { publish($0, source: source) }
    }

    /// 【业务意图】：读取最近已发布的领域事件信封快照，用于诊断面板与测试断言。
    /// 【边界条件】：`limit <= 0` 返回空数组；超出历史总数则返回全部已存记录。
    /// 【副作用说明】：只读查询。
    public func recentHistory(limit: Int = 50) -> [DomainEventEnvelope] {
        guard limit > 0 else { return [] }
        return Array(historyRing.suffix(limit))
    }

    /// 【业务意图】：获取按事件分类统计的累计发布次数。
    /// 【边界条件】：未出现过的分类不包含在返回字典中。
    /// 【副作用说明】：只读查询。
    public func eventCountsByCategory() -> [ObservatoryEventCategory: Int] {
        categoryCounts
    }

    /// 【业务意图】：清空历史缓冲区并重置分类计数器，不影响现有订阅连接。
    /// 【边界条件】：单调序列号继续保持递增以确保审计连续性。
    /// 【副作用说明】：清空 `historyRing` 与 `categoryCounts`。
    public func clearHistory() {
        historyRing.removeAll(keepingCapacity: true)
        categoryCounts.removeAll(keepingCapacity: true)
    }

    /// 【业务意图】：优雅结束全部当前活跃订阅流，常用于测试收尾或容器销毁。
    /// 【边界条件】：空表调用无副作用。
    /// 【副作用说明】：向所有续体发送 `finish()` 并清空订阅字典。
    public func finishAllSubscriptions() {
        let current = subscribers.values
        subscribers.removeAll()
        for entry in current {
            entry.continuation.finish()
        }
    }

    private func unregisterSubscriber(id: UUID) {
        subscribers.removeValue(forKey: id)
    }
}
