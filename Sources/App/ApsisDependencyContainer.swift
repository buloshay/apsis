import Foundation

/// 【职责说明】：Apsis 观测台全局唯一依赖注入组合根（Composition Root），集中装配底层时钟、领域事件总线、原子持久化仓库、小组件桥接、感官引擎、可逆命令栈、五大领域门面及六大主线程视图模型。
/// 【设计模式】：组合根模式（Composition Root）+ 依赖倒置注入容器（DIP Container）。
/// 【设计原则】：遵循依赖倒置原则(DIP)、单一职责原则(SRP)与迪米特法则(LoD)，隔离底层基础设施实例化细节与表现层视图树。
@MainActor
public final class ApsisDependencyContainer {
    // MARK: - 基础设施层依赖

    /// 全局可替换时钟抽象（生产环境默认 `SystemClock()`）。
    public let clock: any ClockProtocol
    /// 全应用强类型领域事件异步发布-订阅总线。
    public let eventBus: DomainEventBus
    /// 带 SHA-256 完整性防篡改与备份轮转的持久化仓库。
    public let repository: any ObservatoryRepositoryProtocol
    /// 主应用与 WidgetKit 扩展进程间的 App Group 快照桥接器。
    public let widgetBridge: any WidgetSnapshotSyncing
    /// 物理触觉波形输出引擎。
    public let tactileEngine: any TactileEngineProtocol
    /// 程序化谐波声学合成输出引擎。
    public let acousticSynth: any AcousticSynthProtocol

    /// 轨道与航天动力学工作台专属可撤销命令历史栈。
    public let orbitalCommandStack: CommandHistoryStack
    /// 天球几何与星图实验室专属可撤销命令历史栈。
    public let celestialCommandStack: CommandHistoryStack
    /// 光学长凳实验室专属可撤销命令历史栈。
    public let opticsCommandStack: CommandHistoryStack
    /// 费曼教学工作坊草稿编辑专属可撤销命令历史栈。
    public let feynmanCommandStack: CommandHistoryStack

    /// 最近一次感官或配置引导期发生的可恢复英文提示（正常运行时为 `nil`）。
    public private(set) var lastBootstrapNotice: String?

    // MARK: - 领域外观门面层

    /// 轨道仿真与机动规划领域门面。
    public let orbitalFacade: OrbitalSimulationFacade
    /// 天球投影、历法、食相与潮汐领域门面。
    public let celestialFacade: CelestialGeometryFacade
    /// 二次曲面光线追迹与 Sellmeier 色散光学门面。
    public let opticsFacade: OpticsBenchFacade
    /// 费曼五阶段状态机与离线清晰度教练门面。
    public let feynmanFacade: FeynmanCoachingFacade
    /// FSRS v4.5 间隔复习调度与布莱尔校准门面。
    public let recallFacade: ObservatoryRecallFacade
    /// 全局偏好设置、归档导出与进度安全重置外观门面。
    public let settingsFacade: ObservatorySettingsFacade

    // MARK: - 表现层视图模型

    /// 天文台总图谱、搜索与设置视图模型。
    public let atlasViewModel: ObservatoryAtlasViewModel
    /// 轨道与航天动力学实验台视图模型。
    public let orbitalViewModel: OrbitalWorkbenchViewModel
    /// 天球几何与季节食相实验室视图模型。
    public let celestialViewModel: CelestialLabViewModel
    /// 望远镜与光学追迹实验室视图模型。
    public let opticsViewModel: OpticsLabViewModel
    /// 费曼五步交互工作坊视图模型。
    public let feynmanViewModel: FeynmanStudioViewModel
    /// 间隔重复主动回忆与元认知校准视图模型。
    public let recallViewModel: RecallAnalyticsViewModel

    /// 【业务意图】：构造并串联 Apsis 全量运行期依赖图谱；默认装配真实硬件引擎与原子文件存储，也允许测试传入替身实现。
    /// 【边界条件】：所有异步硬件预热与磁盘水合推迟到 `prepareSensoryEngines()` 等异步生命周期方法中执行，保证构造器纯内存瞬时返回。
    /// 【副作用说明】：在内存中实例化各领域门面、独立命令栈及六大 `@Observable` 视图模型。
    public init(
        clock: any ClockProtocol = SystemClock(),
        repository: (any ObservatoryRepositoryProtocol)? = nil,
        widgetBridge: (any WidgetSnapshotSyncing)? = nil,
        tactileEngine: (any TactileEngineProtocol)? = nil,
        acousticSynth: (any AcousticSynthProtocol)? = nil
    ) {
        let resolvedClock = clock
        let resolvedEventBus = DomainEventBus(clock: resolvedClock)
        let resolvedRepository = repository ?? AtomicFileObservatoryRepository(clock: resolvedClock)
        let resolvedWidgetBridge = widgetBridge ?? AppGroupWidgetBridge()
        let defaultTactile = CoreHapticsTactileEngine()
        let defaultAudio = ProceduralObservatoryAudioEngine()
        let resolvedTactile = tactileEngine ?? defaultTactile
        let resolvedAudio = acousticSynth ?? defaultAudio

        self.clock = resolvedClock
        self.eventBus = resolvedEventBus
        self.repository = resolvedRepository
        self.widgetBridge = resolvedWidgetBridge
        self.tactileEngine = resolvedTactile
        self.acousticSynth = resolvedAudio

        let orbitalStack = CommandHistoryStack(clock: resolvedClock, eventBus: resolvedEventBus)
        let celestialStack = CommandHistoryStack(clock: resolvedClock, eventBus: resolvedEventBus)
        let opticsStack = CommandHistoryStack(clock: resolvedClock, eventBus: resolvedEventBus)
        let feynmanStack = CommandHistoryStack(clock: resolvedClock, eventBus: resolvedEventBus)
        self.orbitalCommandStack = orbitalStack
        self.celestialCommandStack = celestialStack
        self.opticsCommandStack = opticsStack
        self.feynmanCommandStack = feynmanStack

        let builtOrbitalFacade = OrbitalSimulationFacade(
            eventBus: resolvedEventBus,
            draftPersistence: resolvedRepository,
            tactileEngine: resolvedTactile,
            acousticSynth: resolvedAudio,
            clock: resolvedClock
        )
        let builtCelestialFacade = CelestialGeometryFacade(
            eventBus: resolvedEventBus
        )
        let builtOpticsFacade = OpticsBenchFacade(
            draftStore: resolvedRepository,
            eventBus: resolvedEventBus
        )
        let builtFeynmanFacade = FeynmanCoachingFacade(
            repository: resolvedRepository,
            eventBus: resolvedEventBus,
            widgetSync: resolvedWidgetBridge,
            tactileEngine: resolvedTactile,
            acousticSynth: resolvedAudio,
            clock: resolvedClock
        )
        let builtRecallFacade = ObservatoryRecallFacade(
            repository: resolvedRepository,
            curriculumLessons: ApsisCurriculumCatalog.allLessons,
            eventBus: resolvedEventBus,
            widgetSync: resolvedWidgetBridge,
            tactileEngine: resolvedTactile,
            acousticSynth: resolvedAudio,
            clock: resolvedClock
        )
        let builtSettingsFacade = ObservatorySettingsFacade(
            repository: resolvedRepository,
            eventBus: resolvedEventBus
        )

        self.orbitalFacade = builtOrbitalFacade
        self.celestialFacade = builtCelestialFacade
        self.opticsFacade = builtOpticsFacade
        self.feynmanFacade = builtFeynmanFacade
        self.recallFacade = builtRecallFacade
        self.settingsFacade = builtSettingsFacade

        self.atlasViewModel = ObservatoryAtlasViewModel(
            coachingFacade: builtFeynmanFacade,
            recallFacade: builtRecallFacade,
            settingsFacade: builtSettingsFacade,
            eventBus: resolvedEventBus,
            clock: resolvedClock
        )
        self.orbitalViewModel = OrbitalWorkbenchViewModel(
            facade: builtOrbitalFacade,
            commandStack: orbitalStack,
            clock: resolvedClock
        )
        self.celestialViewModel = CelestialLabViewModel(
            facade: builtCelestialFacade,
            commandStack: celestialStack,
            clock: resolvedClock
        )
        self.opticsViewModel = OpticsLabViewModel(
            facade: builtOpticsFacade,
            commandStack: opticsStack,
            clock: resolvedClock
        )
        self.feynmanViewModel = FeynmanStudioViewModel(
            coachingFacade: builtFeynmanFacade,
            curriculumLessons: ApsisCurriculumCatalog.allLessons,
            curriculumExtensions: ApsisCurriculumCatalog.allExtensions,
            commandStack: feynmanStack,
            clock: resolvedClock
        )
        self.recallViewModel = RecallAnalyticsViewModel(
            recallFacade: builtRecallFacade,
            coachingFacade: builtFeynmanFacade,
            clock: resolvedClock
        )
    }

    /// 【业务意图】：将持久化的触觉与声学开关设置通过纯协议契约下发到注入的感官引擎。
    /// 【边界条件】：所有实现 `TactileEngineProtocol` 与 `AcousticSynthProtocol` 的实体与测试替身均可无缝切换启停，消除向下强转耦合。
    /// 【副作用说明】：切换感官输出开关并按需触发异步预热会话。
    public func applySensorySettings(_ settings: ObservatorySettings) async {
        await tactileEngine.setEnabled(settings.hapticsEnabled)
        await acousticSynth.setEnabled(settings.acousticsEnabled)
        if settings.hapticsEnabled {
            await tactileEngine.prepare()
        }
        if settings.acousticsEnabled {
            await acousticSynth.prepare()
        }
    }

    /// 【业务意图】：应用启动阶段按持久化设置完成触觉马达与程序化音频合成器的初次异步预热。
    /// 【边界条件】：若设置文件缺失或尚未创建则采用默认全开偏好；持久化读取失败时记录可读错误消息而不吞并异常。
    /// 【副作用说明】：读取仓库设置切面并预热 CoreHaptics 与 AVAudioEngine。
    public func prepareSensoryEngines() async {
        if let settings = await loadPersistedSettingsSafely() {
            await applySensorySettings(settings)
        } else {
            await tactileEngine.prepare()
            await acousticSynth.prepare()
        }
    }

    /// 【业务意图】：安全读取已保存的天文台全局设置供协调器水合主题与感官状态，严禁使用静默 `try?`。
    /// 【边界条件】：首次安装未落盘设置时返回 `nil`；损坏读取异常记录至 `lastBootstrapNotice`。
    /// 【副作用说明】：执行一次只读仓库查询。
    public func loadPersistedSettingsSafely() async -> ObservatorySettings? {
        do {
            lastBootstrapNotice = nil
            return try await settingsFacade.loadPersistedSettingsIfPresent()
        } catch {
            lastBootstrapNotice = error.localizedDescription
            return nil
        }
    }

    /// 【业务意图】：向系统 WidgetKit 请求刷新全部观测台小组件时间线。
    /// 【边界条件】：在模拟器或未挂载小组件宿主下安全执行。
    /// 【副作用说明】：调用 `widgetBridge.reloadWidgetTimelines()`。
    public func reloadObservatoryWidgets() async {
        await widgetBridge.reloadWidgetTimelines()
    }
}
