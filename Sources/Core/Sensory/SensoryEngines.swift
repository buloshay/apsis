import AVFoundation
import CoreHaptics
import Foundation

/// 【职责说明】：为轨道点火场景生成瞬态点火冲击加渐衰推力震动的触觉波形序列。
/// 【设计模式】：策略模式（Concrete Strategy: Orbital Impulse）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct OrbitalImpulseTactileWaveform: TactileWaveformStrategy {
    /// 【业务意图】：初始化轨道点火触觉波形策略。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 对应 `.orbitalBurnImpulse`。
    public var cueKind: TactileCueKind { .orbitalBurnImpulse }

    /// 【业务意图】：构建先强冲击、后短暂引擎余振的两段复合波形。
    /// 【边界条件】：强度钳制至 `[0.0, 1.0]`；极低强度下仅保留轻微瞬态脉冲。
    /// 【副作用说明】：纯函数。
    public func buildEventSpecs(intensity: Double) -> [TactileEventSpec] {
        let clamped = min(1.0, max(0.05, intensity))
        return [
            TactileEventSpec(
                relativeTimeSeconds: 0.0,
                durationSeconds: 0.03,
                isTransient: true,
                intensity: clamped,
                sharpness: 0.85
            ),
            TactileEventSpec(
                relativeTimeSeconds: 0.035,
                durationSeconds: 0.14,
                isTransient: false,
                intensity: clamped * 0.58,
                sharpness: 0.25
            )
        ]
    }
}

/// 【职责说明】：为旋转刻度盘、天球时间轴与角度游标生成精密机械棘轮滴答触觉。
/// 【设计模式】：策略模式（Concrete Strategy: Vernier Snap）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct VernierSnapDetentTactileWaveform: TactileWaveformStrategy {
    /// 【业务意图】：初始化游标卡尺机械刻度触觉波形策略。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 对应 `.vernierSnapDetent`。
    public var cueKind: TactileCueKind { .vernierSnapDetent }

    /// 【业务意图】：生成极短高锐度机械卡扣触感。
    /// 【边界条件】：适合高频拖动而不造成手部疲劳。
    /// 【副作用说明】：纯函数。
    public func buildEventSpecs(intensity: Double) -> [TactileEventSpec] {
        let clamped = min(1.0, max(0.05, intensity))
        return [
            TactileEventSpec(
                relativeTimeSeconds: 0.0,
                durationSeconds: 0.018,
                isTransient: true,
                intensity: clamped * 0.62,
                sharpness: 0.94
            )
        ]
    }
}

/// 【职责说明】：为故障验尸警报与状态机越级拒绝生成双脉冲警示震动波形。
/// 【设计模式】：策略模式（Concrete Strategy: Fault Hazard）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct FaultHazardTactileWaveform: TactileWaveformStrategy {
    /// 【业务意图】：初始化故障警示触觉波形策略。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 对应 `.faultHazardPulse`。
    public var cueKind: TactileCueKind { .faultHazardPulse }

    /// 【业务意图】：构建间隔 95 ms 的急促不对称警示双脉冲。
    /// 【边界条件】：强度钳制至合理感官安全域。
    /// 【副作用说明】：纯函数。
    public func buildEventSpecs(intensity: Double) -> [TactileEventSpec] {
        let clamped = min(1.0, max(0.1, intensity))
        return [
            TactileEventSpec(
                relativeTimeSeconds: 0.0,
                durationSeconds: 0.035,
                isTransient: true,
                intensity: clamped * 0.9,
                sharpness: 0.95
            ),
            TactileEventSpec(
                relativeTimeSeconds: 0.095,
                durationSeconds: 0.045,
                isTransient: true,
                intensity: clamped,
                sharpness: 0.72
            )
        ]
    }
}

/// 【职责说明】：为预测锁定与实验谓词达成提供轻快双响确认触感。
/// 【设计模式】：策略模式（Concrete Strategy: Predicate Lock）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct PredicateLockTactileWaveform: TactileWaveformStrategy {
    /// 【业务意图】：初始化谓词锁定确认触觉波形策略。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 对应 `.predicateLockConfirm`。
    public var cueKind: TactileCueKind { .predicateLockConfirm }

    /// 【业务意图】：构建前轻后实的确认性双击波形。
    /// 【边界条件】：强度自动限幅。
    /// 【副作用说明】：纯函数。
    public func buildEventSpecs(intensity: Double) -> [TactileEventSpec] {
        let clamped = min(1.0, max(0.08, intensity))
        return [
            TactileEventSpec(
                relativeTimeSeconds: 0.0,
                durationSeconds: 0.02,
                isTransient: true,
                intensity: clamped * 0.55,
                sharpness: 0.65
            ),
            TactileEventSpec(
                relativeTimeSeconds: 0.07,
                durationSeconds: 0.03,
                isTransient: true,
                intensity: clamped * 0.92,
                sharpness: 0.88
            )
        ]
    }
}

/// 【职责说明】：为费曼课程达成 Mastered 阶段构建上扬三连音礼赞震动包络。
/// 【设计模式】：策略模式（Concrete Strategy: Mastery Celebration）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct MasteryCelebrationTactileWaveform: TactileWaveformStrategy {
    /// 【业务意图】：初始化掌握勋章礼赞触觉波形策略。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 对应 `.masteryCelebration`。
    public var cueKind: TactileCueKind { .masteryCelebration }

    /// 【业务意图】：构建阶梯式递增的三连点按加柔和余韵触觉序列。
    /// 【边界条件】：总持续时长控制在 350 ms 内，避免拖沓感。
    /// 【副作用说明】：纯函数。
    public func buildEventSpecs(intensity: Double) -> [TactileEventSpec] {
        let clamped = min(1.0, max(0.1, intensity))
        return [
            TactileEventSpec(
                relativeTimeSeconds: 0.0,
                durationSeconds: 0.02,
                isTransient: true,
                intensity: clamped * 0.45,
                sharpness: 0.5
            ),
            TactileEventSpec(
                relativeTimeSeconds: 0.08,
                durationSeconds: 0.02,
                isTransient: true,
                intensity: clamped * 0.68,
                sharpness: 0.7
            ),
            TactileEventSpec(
                relativeTimeSeconds: 0.16,
                durationSeconds: 0.03,
                isTransient: true,
                intensity: clamped,
                sharpness: 0.92
            ),
            TactileEventSpec(
                relativeTimeSeconds: 0.18,
                durationSeconds: 0.16,
                isTransient: false,
                intensity: clamped * 0.38,
                sharpness: 0.35
            )
        ]
    }
}

/// 【职责说明】：为望远镜焦平面达到衍射极限对焦时生成光滑收敛阻尼触觉。
/// 【设计模式】：策略模式（Concrete Strategy: Optical Focus Lock）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct OpticalFocusLockTactileWaveform: TactileWaveformStrategy {
    /// 【业务意图】：初始化光学对焦锁定触觉波形策略。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 对应 `.opticalFocusLock`。
    public var cueKind: TactileCueKind { .opticalFocusLock }

    /// 【业务意图】：模拟高精度望远镜微调调焦筒咔嗒落锁的顺滑触感。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：纯函数。
    public func buildEventSpecs(intensity: Double) -> [TactileEventSpec] {
        let clamped = min(1.0, max(0.05, intensity))
        return [
            TactileEventSpec(
                relativeTimeSeconds: 0.0,
                durationSeconds: 0.045,
                isTransient: false,
                intensity: clamped * 0.4,
                sharpness: 0.45
            ),
            TactileEventSpec(
                relativeTimeSeconds: 0.045,
                durationSeconds: 0.022,
                isTransient: true,
                intensity: clamped * 0.86,
                sharpness: 0.82
            )
        ]
    }
}

/// 【职责说明】：管理并动态分发全部已注册触觉波形策略的开闭扩展注册表。
/// 【设计模式】：策略注册表（Strategy Registry）。
/// 【设计原则】：遵循开闭原则(OCP)，新增触觉提示无需改动调用方与引擎。
public struct TactileWaveformRegistry: Sendable {
    private var strategies: [TactileCueKind: any TactileWaveformStrategy]

    /// 【业务意图】：构造默认包含全套六种天文物理触觉波形的注册表。
    /// 【边界条件】：支持传入额外自定义策略覆盖或扩展。
    /// 【副作用说明】：纯值初始化。
    public init(additionalStrategies: [any TactileWaveformStrategy] = []) {
        let defaults: [any TactileWaveformStrategy] = [
            OrbitalImpulseTactileWaveform(),
            VernierSnapDetentTactileWaveform(),
            FaultHazardTactileWaveform(),
            PredicateLockTactileWaveform(),
            MasteryCelebrationTactileWaveform(),
            OpticalFocusLockTactileWaveform()
        ]
        var map: [TactileCueKind: any TactileWaveformStrategy] = [:]
        for item in defaults + additionalStrategies {
            map[item.cueKind] = item
        }
        self.strategies = map
    }

    /// 【业务意图】：注册或替换指定提示类型的触觉波形生成策略。
    /// 【边界条件】：同键策略直接覆盖旧实现。
    /// 【副作用说明】：修改内部字典。
    public mutating func register(_ strategy: any TactileWaveformStrategy) {
        strategies[strategy.cueKind] = strategy
    }

    /// 【业务意图】：查询对应触觉类型的激励事件列表。
    /// 【边界条件】：未命中时安全回退单次轻微点按波形。
    /// 【副作用说明】：纯查找。
    public func eventSpecs(for cue: TactileCueKind, intensity: Double) -> [TactileEventSpec] {
        if let strategy = strategies[cue] {
            return strategy.buildEventSpecs(intensity: intensity)
        }
        return [
            TactileEventSpec(
                relativeTimeSeconds: 0.0,
                durationSeconds: 0.02,
                isTransient: true,
                intensity: intensity,
                sharpness: 0.7
            )
        ]
    }
}

/// 【职责说明】：基于 Apple `CoreHaptics` 实现的物理触觉播放引擎，以 Actor 隔离底层非 Sendable 引擎实例。
/// 【设计模式】：适配器模式（Adapter）+ 策略分发。
/// 【设计原则】：遵循单一职责原则(SRP)、里氏替换原则(LSP)与 Swift 6 无 `@unchecked Sendable` 约束。
public actor CoreHapticsTactileEngine: TactileEngineProtocol {
    private let registry: TactileWaveformRegistry
    private var engine: CHHapticEngine?
    private var isStarted: Bool = false
    private var isEnabled: Bool = true
    private let supportsHardware: Bool

    /// 【业务意图】：初始化 CoreHaptics 触觉引擎适配器并检测当前设备硬件能力。
    /// 【边界条件】：在无 Taptic Engine 的模拟器与旧款 iPad 上自动检测为 `false` 并优雅退化。
    /// 【副作用说明】：读取 `CHHapticEngine.capabilitiesForHardware()`。
    public init(
        registry: TactileWaveformRegistry = TactileWaveformRegistry(),
        isEnabled: Bool = true
    ) {
        self.registry = registry
        self.isEnabled = isEnabled
        self.supportsHardware = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    /// 返回物理设备是否支持实时 CoreHaptics 硬件。
    nonisolated public var isHardwareSupported: Bool {
        supportsHardware
    }

    /// 【业务意图】：动态启用或静音触觉马达输出（联动全局偏好设置）。
    /// 【边界条件】：关闭时自动停止已启动引擎释放功耗。
    /// 【副作用说明】：更新内部 `isEnabled` 并可能停止 `CHHapticEngine`。
    public func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        if !enabled {
            engine?.stop(completionHandler: nil)
            isStarted = false
        }
    }

    /// 【业务意图】：创建并启动底层 `CHHapticEngine`，注册重置与中断自恢复钩子。
    /// 【边界条件】：若设备不支持硬件触觉或处于禁用状态，直接安全返回。
    /// 【副作用说明】：初始化系统 CoreHaptics 会话。
    public func prepare() async {
        guard isEnabled, supportsHardware else { return }
        if engine == nil {
            do {
                let created = try CHHapticEngine()
                created.playsHapticsOnly = true
                created.isAutoShutdownEnabled = true
                created.stoppedHandler = { [weak self] _ in
                    Task { await self?.markEngineStopped() }
                }
                created.resetHandler = { [weak self] in
                    Task { await self?.restartAfterReset() }
                }
                self.engine = created
            } catch {
                self.engine = nil
                self.isStarted = false
                return
            }
        }
        guard let activeEngine = engine, !isStarted else { return }
        do {
            try await activeEngine.start()
            guard isEnabled else {
                activeEngine.stop(completionHandler: nil)
                isStarted = false
                return
            }
            isStarted = true
        } catch {
            isStarted = false
        }
    }

    /// 【业务意图】：根据波形策略合成 `CHHapticPattern` 并异步触发物理振动。
    /// 【边界条件】：硬件不支持、开关关闭或强度不大于 0 时静默忽略，绝不抛错阻断物理交互。
    /// 【副作用说明】：向系统马达下发触觉波形。
    public func playCue(_ cue: TactileCueKind, intensity: Double) async {
        guard isEnabled, supportsHardware, intensity > 0.01 else { return }
        if !isStarted {
            await prepare()
        }
        guard let activeEngine = engine, isStarted else { return }

        let specs = registry.eventSpecs(for: cue, intensity: intensity)
        let events: [CHHapticEvent] = specs.map { spec in
            let eventType: CHHapticEvent.EventType = spec.isTransient ? .hapticTransient : .hapticContinuous
            let params = [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(spec.intensity)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(spec.sharpness))
            ]
            return CHHapticEvent(
                eventType: eventType,
                parameters: params,
                relativeTime: spec.relativeTimeSeconds,
                duration: spec.isTransient ? 0 : spec.durationSeconds
            )
        }

        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try activeEngine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            markEngineStopped()
        }
    }

    private func markEngineStopped() {
        isStarted = false
    }

    private func restartAfterReset() async {
        isStarted = false
        await prepare()
    }
}

/// 【职责说明】：静默触觉替身实现，记录触发轨迹供单元测试与无马达环境替换。
/// 【设计模式】：空对象 / 间谍替身（Null Object / Test Spy）。
/// 【设计原则】：遵循里氏替换原则(LSP)与依赖倒置原则(DIP)。
public actor SilentNoOpTactileEngine: TactileEngineProtocol {
    /// 【职责说明】：记录单次被触发的触觉事件参数。
    /// 【设计模式】：只读日志记录结构体。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public struct RecordedTactileCue: Sendable, Equatable {
        /// 触觉语义分类。
        public let cue: TactileCueKind
        /// 缩放强度值。
        public let intensity: Double

        /// 【业务意图】：构建记录项。
        /// 【边界条件】：无。
        /// 【副作用说明】：无。
        public init(cue: TactileCueKind, intensity: Double) {
            self.cue = cue
            self.intensity = intensity
        }
    }

    /// 累计收到的触觉触发日志。
    public private(set) var recordedCues: [RecordedTactileCue] = []
    /// 指示是否执行过 `prepare()`。
    public private(set) var didPrepare: Bool = false
    /// 指示当前触觉替身是否处于开启状态。
    public private(set) var isEnabled: Bool = true

    /// 模拟不支持实体触觉马达。
    nonisolated public var isHardwareSupported: Bool { false }

    /// 【业务意图】：初始化静默触觉引擎替身。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：切换静默触觉引擎替身的激活开关，供测试与通用感官协议装配校验。
    /// 【边界条件】：允许重复切换，无外部副作用。
    /// 【副作用说明】：更新 `isEnabled` 开关状态。
    public func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
    }

    /// 【业务意图】：记录触觉引擎预热请求以备测试断言。
    /// 【边界条件】：若触觉替身当前被禁用则安全忽略，与真实引擎行为严格对称。
    /// 【副作用说明】：当处于开启状态时将 `didPrepare` 置为 `true`。
    public func prepare() async {
        guard isEnabled else { return }
        didPrepare = true
    }

    /// 【业务意图】：记录触觉触发指令但不产生实体硬件震动。
    /// 【边界条件】：仅在 `isEnabled == true` 时记录，强度钳制在 `[0.0, 1.0]`。
    /// 【副作用说明】：追加 `RecordedTactileCue` 至 `recordedCues`。
    public func playCue(_ cue: TactileCueKind, intensity: Double) async {
        guard isEnabled else { return }
        recordedCues.append(RecordedTactileCue(cue: cue, intensity: min(1.0, max(0.0, intensity))))
    }

    /// 【业务意图】：清空静默触觉替身捕获的历史日志，便于多用例隔离复用。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：清空 `recordedCues`。
    public func clearRecordedCues() {
        recordedCues.removeAll()
    }
}

/// 【职责说明】：基于 `AVAudioEngine` 在内存中实时程序化合成谐波与 ADSR 包络声响，零外置音频文件依赖。
/// 【设计模式】：程序化合成适配器（Procedural Synth Adapter）。
/// 【设计原则】：遵循单一职责原则(SRP)、里氏替换原则(LSP)与 Swift 6 Actor 线程安全隔离规范。
public actor ProceduralObservatoryAudioEngine: AcousticSynthProtocol {
    private var audioEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var audioFormat: AVAudioFormat?
    private var isEnabled: Bool
    private var isEngineRunning: Bool = false

    /// 指示音频合成器当前是否已建立有效输出格式且未静音。
    public var isAudioAvailable: Bool {
        isEnabled && isEngineRunning
    }

    /// 【业务意图】：初始化程序化天文台声学合成器。
    /// 【边界条件】：默认开启输出；在缺乏音频路由的 CI 环境不会抛出异常。
    /// 【副作用说明】：无立即音频硬件占用，推迟至 `prepare()` 激活。
    public init(isEnabled: Bool = true) {
        self.isEnabled = isEnabled
    }

    /// 【业务意图】：动态切换声学合成输出开关并在关闭时停播全部节点。
    /// 【边界条件】：关闭即停止引擎并释放硬件节点。
    /// 【副作用说明】：变更 `isEnabled` 并可能停止 `AVAudioEngine`。
    public func setEnabled(_ enabled: Bool) async {
        isEnabled = enabled
        if !enabled {
            await stopAll()
        }
    }

    /// 【业务意图】：构建 `AVAudioEngine` -> `AVAudioPlayerNode` -> `mainMixerNode` 音频图并尝试启动输出。
    /// 【边界条件】：若宿主模拟器无可用音频输出设备，静默标定 `isEngineRunning = false`，不向界面抛错。
    /// 【副作用说明】：尝试连接并启动音频会话。
    public func prepare() async {
        guard isEnabled else { return }
        if audioEngine == nil {
            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            guard let format = AVAudioFormat(standardFormatWithSampleRate: 44_100.0, channels: 1) else {
                return
            }
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            engine.mainMixerNode.outputVolume = 0.38
            self.audioEngine = engine
            self.playerNode = player
            self.audioFormat = format
        }

        guard let engine = audioEngine, !engine.isRunning else {
            isEngineRunning = audioEngine?.isRunning ?? false
            return
        }
        do {
            try engine.start()
            isEngineRunning = true
        } catch {
            isEngineRunning = false
        }
    }

    /// 【业务意图】：纯算法合成单声道 PCM 浮点泛音采样缓冲并即时调度播放。
    /// 【边界条件】：自动限幅软削波防止爆音；硬件未就绪时静默忽略。
    /// 【副作用说明】：创建短时 PCM 内存缓冲并调度至 `AVAudioPlayerNode`。
    public func playHarmonicCue(_ cue: AcousticCueKind, frequencyHz: Double, amplitude: Double) async {
        guard isEnabled, amplitude > 0.005 else { return }
        if !isEngineRunning {
            await prepare()
        }
        guard isEngineRunning,
              let player = playerNode,
              let format = audioFormat,
              let engine = audioEngine,
              engine.isRunning
        else {
            return
        }

        let buffer = synthesizeBuffer(
            cue: cue,
            fundamentalHz: min(2_800.0, max(55.0, frequencyHz)),
            amplitude: min(0.65, max(0.0, amplitude)),
            format: format
        )
        guard let buffer else { return }

        if !player.isPlaying {
            player.play()
        }
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
    }

    /// 【业务意图】：立即中断当前声学回放并停止音频引擎。
    /// 【边界条件】：引擎尚未构建时安全返回。
    /// 【副作用说明】：停止播放器与底层引擎。
    public func stopAll() async {
        playerNode?.stop()
        audioEngine?.stop()
        isEngineRunning = false
    }

    private func synthesizeBuffer(
        cue: AcousticCueKind,
        fundamentalHz: Double,
        amplitude: Double,
        format: AVAudioFormat
    ) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let duration: Double
        let decayRate: Double
        let partials: [(ratio: Double, weight: Double)]

        switch cue {
        case .caliperTick:
            duration = 0.045
            decayRate = 95.0
            partials = [(1.0, 0.72), (2.76, 0.28)]
        case .thrusterBurn:
            duration = 0.19
            decayRate = 16.0
            partials = [(0.5, 0.45), (1.0, 0.42), (1.5, 0.13)]
        case .focusHarmonic:
            duration = 0.24
            decayRate = 18.0
            partials = [(1.0, 0.65), (2.0, 0.25), (3.0, 0.10)]
        case .faultChime:
            duration = 0.26
            decayRate = 12.0
            partials = [(1.0, 0.55), (1.414, 0.45)]
        case .masteryChord:
            duration = 0.44
            decayRate = 7.5
            partials = [(1.0, 0.45), (1.25, 0.28), (1.5, 0.20), (2.0, 0.12)]
        }

        let frameCount = AVAudioFrameCount(max(64, Int((duration * sampleRate).rounded())))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channelData = buffer.floatChannelData?[0]
        else {
            return nil
        }
        buffer.frameLength = frameCount

        let attackSamples = max(16.0, sampleRate * 0.004)
        for frame in 0..<Int(frameCount) {
            let t = Double(frame) / sampleRate
            let attackGain = min(1.0, Double(frame) / attackSamples)
            let envelope = attackGain * exp(-decayRate * t)

            var rawSample = 0.0
            for (ratio, weight) in partials {
                rawSample += weight * sin(2.0 * Double.pi * (fundamentalHz * ratio) * t)
            }
            let scaled = tanh(rawSample * amplitude * envelope * 1.4)
            channelData[frame] = Float(scaled)
        }
        return buffer
    }
}

/// 【职责说明】：静默声学合成替身，用于单元测试断言声学提示触发频率和次数。
/// 【设计模式】：空对象 / 测试间谍（Null Object / Test Spy）。
/// 【设计原则】：遵循里氏替换原则(LSP)与依赖倒置原则(DIP)。
public actor SilentNoOpAcousticSynth: AcousticSynthProtocol {
    /// 【职责说明】：记录单次被请求的声学谐波提示参数。
    /// 【设计模式】：只读日志记录结构体。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public struct RecordedAcousticCue: Sendable, Equatable {
        /// 声学提示类别。
        public let cue: AcousticCueKind
        /// 基频（Hz）。
        public let frequencyHz: Double
        /// 振幅。
        public let amplitude: Double

        /// 【业务意图】：构建测试间谍日志记录。
        /// 【边界条件】：无。
        /// 【副作用说明】：无。
        public init(cue: AcousticCueKind, frequencyHz: Double, amplitude: Double) {
            self.cue = cue
            self.frequencyHz = frequencyHz
            self.amplitude = amplitude
        }
    }

    /// 累计捕获的声学请求日志。
    public private(set) var recordedCues: [RecordedAcousticCue] = []
    /// 指示是否已调用过 `prepare()`。
    public private(set) var didPrepare: Bool = false
    /// 指示当前声学替身是否处于开启状态。
    public private(set) var isEnabled: Bool = true

    /// 测试替身默认不占用物理音频管线。
    nonisolated public var isAudioAvailable: Bool { false }

    /// 【业务意图】：初始化静默声学替身。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：切换静默声学替身的激活状态，遵循 `AcousticSynthProtocol` 抽象契约。
    /// 【边界条件】：允许反复切换，不牵涉物理音频管线分配。
    /// 【副作用说明】：更新 `isEnabled` 标志。
    public func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
    }

    /// 【业务意图】：记录音频管线预热请求。
    /// 【边界条件】：仅在声学替身启用状态下记录，符合里氏替换原则。
    /// 【副作用说明】：开启状态下将 `didPrepare` 置为 `true`。
    public func prepare() async {
        guard isEnabled else { return }
        didPrepare = true
    }

    /// 【业务意图】：记录声学谐波指令但不启动物理音频管线。
    /// 【边界条件】：当 `isEnabled == false` 时忽略。
    /// 【副作用说明】：向 `recordedCues` 追加日志项。
    public func playHarmonicCue(_ cue: AcousticCueKind, frequencyHz: Double, amplitude: Double) async {
        guard isEnabled else { return }
        recordedCues.append(
            RecordedAcousticCue(cue: cue, frequencyHz: frequencyHz, amplitude: amplitude)
        )
    }

    /// 【业务意图】：响应停止全部音频输出的控制指令。
    /// 【边界条件】：替身无底层音频图，安全无操作返回。
    /// 【副作用说明】：无。
    public func stopAll() async {}

    /// 【业务意图】：清空已捕获的声学请求日志，保证测试环境洁净。
    /// 【边界条件】：无。
    /// 【副作用说明】：移除 `recordedCues` 全部条目。
    public func clearRecordedCues() {
        recordedCues.removeAll()
    }
}
