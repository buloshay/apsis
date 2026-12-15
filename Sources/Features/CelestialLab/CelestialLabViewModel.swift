import Foundation
import Observation
import SwiftUI

/// 【职责说明】：统筹天球与天文几何实验室全套响应式演示状态、物理门面联动、命令撤销重做、课程种子路由及 10 类故障注入诊断。
/// 【设计模式】：MVVM 视图模型（`@Observable @MainActor`）+ 外观模式消费者（Facade Consumer）+ 备忘录命令协调者。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)、迪米特法则(LoD)与 Swift 6 严格并发安全契约，仅依赖 `CelestialGeometryFacade`、`CommandHistoryStack` 与 `ClockProtocol`。
@Observable
@MainActor
public final class CelestialLabViewModel {
    private static let axialPrecessionPeriodYears: Double = 25_772.0

    private let facade: CelestialGeometryFacade
    private let commandStack: CommandHistoryStack
    private let clock: any ClockProtocol

    private var hasLoadedInitialState: Bool = false
    private var skyPanStartMemento: CelestialLabSnapshotMemento?
    private var julianScrubStartMemento: CelestialLabSnapshotMemento?
    private var playbackTask: Task<Void, Never>?
    private var retrogradePlaybackTask: Task<Void, Never>?
    private var rigNotificationTask: Task<Void, Never>?
    private var eclipseNotificationTask: Task<Void, Never>?
    private var lastInteractiveExplorationTimestamp: Date?
    private var lastInteractiveExplorationKey: String?

    // MARK: - 工作区模式与子透镜导航状态

    /// 当前激活的天球实验室四大核心子工作区模式（默认进入 Sky Dome）。
    public private(set) var activeMode: CelestialLabMode = .skyDome
    /// 四季与日行迹实验室内部当前透镜。
    public var seasonsLens: CelestialSeasonsLens = .terminatorAndCurves
    /// 日月食与潮汐实验室内部当前透镜。
    public var eclipseTidesLens: EclipseTidesLens = .shadowConesAndNodes
    /// 行星视逆行与故障验尸实验室内部当前透镜。
    public var retrogradeLens: RetrogradeLabLens = .heliocentricSloop
    /// 紧凑设备（iPhone）底部检视抽屉当前高度档位。
    public var compactInspectorDetent: WorkbenchInspectorDetent = .collapsed

    // MARK: - 底层天球控制状态与扩展物理参数

    /// 核心天球仪状态（儒略日、观测经纬度、黄赤交角、白道倾角、视场朝向与投影开关）。
    public private(set) var rig: CelestialRigState = CelestialRigState()
    /// 地球公转轨道离心率（用于四季极值与 Analemma 形态实时演化演示）。
    public private(set) var orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity
    /// 当前日行迹组件预设模式。
    public private(set) var analemmaMode: AnalemmaComponentMode = .fullFigureEight
    /// 日行迹中是否启用赤纬南北摆动。
    public private(set) var analemmaIncludeObliquityInDeclination: Bool = true
    /// 日行迹均时差中是否启用黄赤交角投影谐波（关闭时 8 字退化为泪滴）。
    public private(set) var analemmaIncludeObliquityInEoT: Bool = true
    /// 日行迹均时差中是否启用轨道离心率谐波。
    public private(set) var analemmaIncludeEccentricityInEoT: Bool = true
    /// 日行迹每日固定观测地方平太阳时（小时 `0...24`）。
    public private(set) var analemmaLocalMeanHour: Double = 12.0

    /// 日月食剖面视角是否为日食（`false` 为月食）。
    public private(set) var eclipseIsSolar: Bool = true
    /// 是否采用直接参数（分离角/月地距）教学调节模式，或由当前儒略日实时解算。
    public private(set) var eclipseUseParametricControls: Bool = false
    /// 参数直接模式下日月中心视分离角（度）。
    public private(set) var eclipseCenterSeparationDeg: Double = 0.04
    /// 月地中心距（公里，近地点 `356,500` 至远地点 `406,700`）。
    public private(set) var eclipseMoonDistanceKm: Double = LunarTidalConstants.meanMoonDistanceKm
    /// 日地中心距（天文单位 `AU`）。
    public private(set) var eclipseSunDistanceAU: Double = 1.0
    /// 可选人工设定的升交点黄经覆写（度）。
    public private(set) var lunarAscendingNodeOverrideDeg: Double?

    /// 潮汐微分引力场中的日月相位角（`0°` 新月大潮，`90°` 上弦小潮，`180°` 满月大潮）。
    public private(set) var tidalPhaseAngleDeg: Double = 0.0
    /// 背月侧微分极性开关（`+1.0` 正常双峰，`-1.0` 故障塌陷）。
    public private(set) var tidalFarSidePolarity: Double = 1.0
    /// 地球自转携带潮汐隆起超前连线的摩擦滞后角（度）。
    public private(set) var tidalBulgeLeadAngleDeg: Double = 2.1

    /// 当前逆行轨道追踪的目标行星键（`"mercury"`, `"venus"`, `"mars"`, `"jupiter"`, `"saturn"`）。
    public private(set) var retrogradePlanetID: String = "mars"
    /// 地球公转速率比例因子（正常 `1.0`，故障 `0.25` 消除逆行环）。
    public private(set) var retrogradeEarthSpeedScale: Double = 1.0
    /// 逆行时间轴当前游标天数偏移（相对 `retrogradeTrail.startJulianDate`）。
    public var retrogradeDayOffset: Double = 0.0

    /// 恒星时相对平太阳日速率比（标称 `1.0027379`，故障 `1.0`）。
    public private(set) var siderealToSolarRateRatio: Double
    /// 大气折射物理修正开关。
    public private(set) var atmosphericRefractionEnabled: Bool = true
    /// 观测站环境气温（摄氏度）。
    public private(set) var atmosphericTemperatureCelsius: Double = 10.0
    /// 观测站当地气压（百帕）。
    public private(set) var atmosphericPressureHPa: Double = 1_010.0

    // MARK: - 游标时间轴、目录检索、岁差与目标拾取状态

    /// Sky Guide 风格底部时间步进器预设档位。
    public var selectedTimeStepPreset: SkyTimeStepPreset = .oneSolarDay
    /// 星空时间流动是否处于自动播放状态。
    public private(set) var isPlayingSkyTime: Bool = false
    /// 星空时间播放倍速（相对于所选步进档位每秒推进倍数）。
    public var skyPlaybackRatePerSecond: Double = 1.0
    /// 行星逆行日心推演动画是否正在播放。
    public private(set) var isPlayingRetrograde: Bool = false

    /// 当前画布点击拾取到的高亮检视天体或天球坐标。
    public private(set) var inspectedTarget: SkyInspectedTarget?
    /// 目录搜索关键词（支持恒星、星座、梅西耶及行星过滤）。
    public var searchQuery: String = "" {
        didSet {
            refreshSearchHits()
        }
    }
    /// 实时匹配的天体目录命中列表。
    public private(set) var searchHits: [SkyCatalogSearchHit] = []
    /// 25,772 年北天极轴向岁差采样点列表。
    public private(set) var precessionPoleTrack: [PrecessionPoleSample] = []
    /// 岁差演示游标选中的年份（范围 `-4000...22000`）。
    public var selectedPrecessionYear: Double = 2000.0

    /// 呈现天体目录与岁差探索浮层开关。
    public var isCatalogSheetPresented: Bool = false
    /// 呈现天球故障验尸浮层开关。
    public var isFaultAutopsySheetPresented: Bool = false

    // MARK: - 实时引擎计算缓存快照

    /// 当前天球穹顶全场景渲染数据包（148 亮星、21 星座、13 梅西耶、日月及五大行星）。
    public private(set) var skyScene: ProjectedSkyDomeScene
    /// 太阳位于真地平线 `0°` 时的折射压扁比率。
    public private(set) var horizonSolarFlatteningRatio: Double = 0.83
    /// 全年 365 天日照昼长与辐射通量采样曲线。
    public private(set) var seasonalCurves: [InsolationCurvePoint] = []
    /// 当前纬度与倾角下的全年极端日照与极昼夜统计。
    public private(set) var insolationSummary: InsolationSummaryMetrics
    /// 当日瞬时太阳几何、均时差与晴空辐照度。
    public private(set) var instantaneousSolar: SolarPositionAndInsolation
    /// 当前日行迹完整分析与几何形态诊断结果。
    public private(set) var analemmaAnalysis: AnalemmaAnalysisResult
    /// 全年 73 组均时差双谐波（地球轨道偏心率分量、黄赤交角倾斜分量及总合波）采样曲线。
    public private(set) var equationOfTimeHarmonicSeries: [(day: Double, eccentricityMinutes: Double, obliquityMinutes: Double, totalMinutes: Double)] = []
    /// 当前离心率下四大天文节气与近日/远日点标记。
    public private(set) var cardinalSeasons: [CardinalSeasonMarker] = []
    /// 当日 24 小时太阳周日弧线。
    public private(set) var dailySolarArc: [DailySolarArcSample] = []
    /// 当日白昼、民用/航海/天文曙暮光及深空黑夜时长分布。
    public private(set) var twilightBreakdown: TwilightDurationBreakdown
    /// 65°N 米兰科维奇气候辐射对比快照。
    public private(set) var milankovitchComparison: MilankovitchComparisonSnapshot

    /// 当前月球三维轨道与交点快照。
    public private(set) var lunarOrbit: LunarOrbitSnapshot
    /// 三维白道轨道环采样坐标（单位：公里）。
    public private(set) var lunarOrbitRingKm: [Vector3D] = []
    /// 当前日月食圆锥影区与食分快照。
    public private(set) var eclipseSnapshot: EclipseGeometrySnapshot
    /// 基于快照实时派生的影锥尺寸与开普勒弦长接触时长。
    public private(set) var eclipseDiagramMetrics: EclipseDiagramMetrics
    /// 未来 365 天内扫描出的真实日食与月食窗口列表。
    public private(set) var upcomingEclipses: [EclipseWindowEvent] = []
    /// 地球赤道 $360^\circ$ 潮汐微分引力矢量样本。
    public private(set) var tidalSamples: [TidalVectorSample] = []
    /// 潮汐大小潮叠加与对称隆起汇总指标。
    public private(set) var tidalSummary: TidalFieldSummary
    /// 潮汐摩擦制动扭矩与月球退行速率分析。
    public private(set) var tidalLockingAnalysis: TidalLockingTorqueAnalysis

    /// 目标行星连续日心/地心视逆行轨迹求解结果。
    public private(set) var retrogradeTrail: RetrogradeTrailResult?

    // MARK: - 故障注入、诊断与费曼课程验证状态

    /// 全部 10 套天球物理故障预设目录。
    public private(set) var availableFaultScenarios: [CelestialFaultScenario] = []
    /// 当前活跃注入故障的场景 ID（无注入时为 `nil`）。
    public private(set) var activeFaultScenarioID: String?
    /// 当前故障触发时的全子系统物理异常对比快照。
    public private(set) var corruptedSimulation: CorruptedCelestialSimulationSnapshot?
    /// 学习者在故障验尸台或实时台提交参数修复后的诊断结果。
    public private(set) var faultDiagnosisResult: CelestialFaultDiagnosisResult?
    /// 故障验尸台中的手动修复实验输入数值。
    public var manualFaultRepairValue: Double = 0.0
    /// 活跃故障仿真级覆写参数映射表。
    private var activeFaultOverrides: [String: Double] = [:]

    /// 关联的费曼课程编号（由 `applyLessonSeed` 注入）。
    public private(set) var activeLessonID: String?
    /// 关联的费曼仿真任务种子。
    public private(set) var activeLessonSeed: LessonSimulationSeed?
    /// 实时检验费曼实验目标达成情况的结果状态。
    public private(set) var lessonVerificationStatus: CelestialLessonVerificationStatus?
    /// 学习者在本实验台执行的有效参数交互次数（用于驱动 `.interactiveExplorationRuns` 谓词）。
    public private(set) var interactiveExplorationRuns: Int = 0
    /// 最近一条非阻断性的英文状态提示消息。
    public private(set) var statusBannerMessage: String?

    // MARK: - 撤销/重做查询投影属性

    /// 命令栈当前是否可撤销。
    public var canUndo: Bool { commandStack.canUndo }
    /// 命令栈当前是否可重做。
    public var canRedo: Bool { commandStack.canRedo }
    /// 下一步将撤销的操作英文摘要。
    public var nextUndoDescription: String? { commandStack.nextUndoDescription }
    /// 下一步将重做的操作英文摘要。
    public var nextRedoDescription: String? { commandStack.nextRedoDescription }

    /// 便捷查询当前激活的 `CelestialFaultScenario`。
    public var activeFaultScenario: CelestialFaultScenario? {
        guard let activeFaultScenarioID else { return nil }
        return availableFaultScenarios.first { $0.id == activeFaultScenarioID }
    }

    /// 便捷读取可用于行星逆行实验的全部非地球太阳系行星目录模型。
    public var retrogradeCandidatePlanets: [PlanetaryOrbitalElementsModel] {
        facade.allPlanetaryCatalogModels().filter { $0.id != "earth" }
    }

    /// 便捷读取当前逆行实验室正在追踪的目标行星日心轨道模型。
    public var selectedRetrogradePlanetModel: PlanetaryOrbitalElementsModel? {
        facade.planetaryModel(id: retrogradePlanetID)
    }

    /// 【业务意图】：暴露当前工作台展示用的月球黄纬角读数，在故障覆写生效时与食相影锥分离角保持同源一致。
    /// 【边界条件】：未注入黄纬故障覆写时直接返回实时轨道解算的 `lunarOrbit.lunarEclipticLatitudeDeg`。
    /// 【副作用说明】：纯只读计算属性。
    public var displayedLunarEclipticLatitudeDeg: Double {
        activeFaultOverrides[CelestialFaultParameterKey.lunarEclipticLatitudeDeg.rawValue]
            ?? lunarOrbit.lunarEclipticLatitudeDeg
    }

    /// 【业务意图】：经由 `CelestialGeometryFacade` 投影当前天球设置下的地平罗盘基本方位点（全景 8 方位 / 圆形 4 方位），供穹顶画布绘制与碰撞避让预占位。
    /// 【边界条件】：正射投影背半球不可见罗盘点位由门面自动剔除。
    /// 【副作用说明】：纯投影查询，无副作用。
    public func projectedCompassCardinals() -> [(label: String, normalizedPoint: Vector2D)] {
        facade.projectedCompassCardinals(for: rig)
    }

    /// 【业务意图】：经由 `CelestialGeometryFacade` 获取等距圆柱投影左侧标准高度角刻度（`-60°..+60°`）锚点，消除表现层内部投影算式。
    /// 【边界条件】：通过领域门面内建 `EquirectangularProjectionStrategy` 求值。
    /// 【副作用说明】：纯投影查询，无副作用。
    public func projectedEquirectangularAltitudeTicks() -> [(altitudeDeg: Int, normalizedPoint: Vector2D)] {
        facade.projectedEquirectangularAltitudeTicks(for: rig)
    }

    /// 【业务意图】：便捷读取当前选定岁差年份对应的北天极轨迹采样点。
    /// 【边界条件】：岁差轨迹尚未填充时返回 `nil`。
    /// 【副作用说明】：纯只读计算属性。
    public var activePrecessionSample: PrecessionPoleSample? {
        guard !precessionPoleTrack.isEmpty else { return nil }
        return precessionPoleTrack.min {
            abs($0.calendarYear - selectedPrecessionYear) < abs($1.calendarYear - selectedPrecessionYear)
        }
    }

    /// 【业务意图】：导出当前瞬时观测站大气条件值对象（温度、气压与折射开关）。
    /// 【边界条件】：无外部状态修改。
    /// 【副作用说明】：纯只读计算属性。
    public var currentAtmosphericCondition: AtmosphericCondition {
        AtmosphericCondition(
            temperatureCelsius: atmosphericTemperatureCelsius,
            pressureHPa: atmosphericPressureHPa,
            isRefractionEnabled: atmosphericRefractionEnabled
        )
    }

    /// 【业务意图】：计算当前观测站气象条件下的视地平大气折射抬升角分读数（标准海平面约 35′）。
    /// 【边界条件】：禁用大气折射时返回 `0.0`。
    /// 【副作用说明】：纯只读计算属性。
    public var currentHorizonRefractionArcminutes: Double {
        facade.horizonRefractionArcminutes(condition: currentAtmosphericCondition)
    }

    /// 【业务意图】：导出受当前均时差谐波开关（离心率分量 / 黄赤交角分量）约束的实时均时差分解，保证故障态、分解卡片与检视板读数同源。
    /// 【边界条件】：关闭某一分量时其贡献与合成总均时差同步归零。
    /// 【副作用说明】：纯只读计算属性。
    public var displayedEquationOfTime: EquationOfTimeBreakdown {
        let raw = instantaneousSolar.equationOfTime
        let ecc = analemmaIncludeEccentricityInEoT ? raw.eccentricityComponentMinutes : 0.0
        let obl = analemmaIncludeObliquityInEoT ? raw.obliquityComponentMinutes : 0.0
        let total = ecc + obl
        return EquationOfTimeBreakdown(
            dayOfYear: raw.dayOfYear,
            solarMeanAnomalyDeg: raw.solarMeanAnomalyDeg,
            solarTrueAnomalyDeg: raw.solarTrueAnomalyDeg,
            meanSolarLongitudeDeg: raw.meanSolarLongitudeDeg,
            trueSolarLongitudeDeg: raw.trueSolarLongitudeDeg,
            solarRightAscensionDeg: raw.solarRightAscensionDeg,
            solarRightAscensionHours: raw.solarRightAscensionHours,
            eccentricityComponentMinutes: ecc,
            obliquityComponentMinutes: obl,
            totalMinutes: total,
            angularEquivalentDeg: total * 0.25,
            earthSunDistanceAU: raw.earthSunDistanceAU
        )
    }

    /// 【业务意图】：导出受 `analemmaIncludeObliquityInDeclination` 开关控制的当日太阳赤纬 $\delta$（关闭倾角赤纬摆动时严格归零，使检视面板与日行迹画布保持一致）。
    /// 【边界条件】：未关闭赤纬成分时直接转发 `instantaneousSolar.solarDeclinationDeg`。
    /// 【副作用说明】：纯只读计算属性。
    public var displayedSolarDeclinationDeg: Double {
        analemmaIncludeObliquityInDeclination ? instantaneousSolar.solarDeclinationDeg : 0.0
    }

    // MARK: - 生命周期与依赖注入构造

    /// 【业务意图】：初始化天球与天文几何实验室视图模型，并基于默认基准状态预热全部天体仿真快照以确保首帧无空白闪烁。
    /// 【边界条件】：严格只依赖门面 `CelestialGeometryFacade`、命令栈 `CommandHistoryStack` 与时钟抽象 `ClockProtocol`。
    /// 【副作用说明】：执行纯确定性内存计算以填充初始帧渲染快照。
    public init(
        facade: CelestialGeometryFacade,
        commandStack: CommandHistoryStack,
        clock: any ClockProtocol = SystemClock()
    ) {
        self.facade = facade
        self.commandStack = commandStack
        self.clock = clock
        self.siderealToSolarRateRatio = facade.nominalSiderealToSolarRateRatio

        let initialRig = CelestialRigState()
        let initialCondition = AtmosphericCondition.fromElevationMeters(initialRig.observerElevationMeters)
        self.atmosphericTemperatureCelsius = initialCondition.temperatureCelsius
        self.atmosphericPressureHPa = initialCondition.pressureHPa
        self.atmosphericRefractionEnabled = initialCondition.isRefractionEnabled

        self.skyScene = facade.projectSkyDome(rig: initialRig, atmosphericCondition: initialCondition)
        self.insolationSummary = facade.computeInsolationSummary(rig: initialRig)
        self.instantaneousSolar = facade.computeInstantaneousSolarState(rig: initialRig)
        let initialAnalemmaConfig = AnalemmaConfiguration(
            observerLatitudeDeg: initialRig.observerLatitudeDeg,
            axialObliquityDeg: initialRig.axialObliquityDeg
        )
        self.analemmaAnalysis = facade.analyzeAnalemma(configuration: initialAnalemmaConfig)
        self.twilightBreakdown = facade.computeTwilightBreakdown(rig: initialRig)
        self.milankovitchComparison = facade.computeMilankovitchComparison(
            latitudeDeg: 65.0,
            obliquityDeg: initialRig.axialObliquityDeg,
            eccentricity: SolarOrbitalConstants.nominalEccentricity
        )

        self.lunarOrbit = facade.computeLunarOrbitSnapshot(rig: initialRig)
        let initialEclipse = facade.computeEclipseSnapshot(
            rig: initialRig,
            isSolarEclipse: true,
            ascendingNodeOverrideDeg: nil,
            moonDistanceOverrideKm: LunarTidalConstants.meanMoonDistanceKm
        )
        self.eclipseSnapshot = initialEclipse
        self.eclipseDiagramMetrics = EclipseDiagramMetrics.compute(
            using: facade,
            snapshot: initialEclipse,
            moonDistanceKm: LunarTidalConstants.meanMoonDistanceKm,
            sunDistanceAU: 1.0
        )
        let (initialTidalSamples, initialTidalSummary) = facade.computeTidalVectorRing(
            lunarSolarPhaseAngleDeg: 0.0,
            moonDistanceKm: LunarTidalConstants.meanMoonDistanceKm
        )
        self.tidalSamples = initialTidalSamples
        self.tidalSummary = initialTidalSummary
        self.tidalLockingAnalysis = facade.analyzeTidalLockingTorque()

        self.availableFaultScenarios = facade.availableFaultScenarios()
        self.precessionPoleTrack = facade.computePrecessionPoleTrack()
        self.searchHits = facade.searchObservatoryTargets(query: "")

        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: true)
    }

    /// 【业务意图】：异步加载实验室初始目录、未来食相表、岁差全周期轨道与火星逆行轨迹，同时维持任何由启动或课程注入已激活的种子状态。
    /// 【边界条件】：幂等保护：若已加载过或课程种子提前挂载，不覆盖学习者已选参数。
    /// 【副作用说明】：刷新全部缓存仿真集合，并异步发布初始天球就绪状态至领域事件总线。
    public func loadInitialState() async {
        guard !hasLoadedInitialState else { return }
        hasLoadedInitialState = true
        availableFaultScenarios = facade.availableFaultScenarios()
        precessionPoleTrack = facade.computePrecessionPoleTrack()
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: true)
        await facade.notifyRigUpdated(rig: rig)
    }

    /// 【业务意图】：将费曼课程第 2 阶段的 `LessonSimulationSeed` 精准路由至对应天球子模式，并按 `initialParameters` 配置星图、季节、食相、潮汐或行星逆行工作台。
    /// 【边界条件】：穷举匹配 Module 3 (`SEA-*`), Module 4 (`LUN-*`), Module 5 (`SKY-*`) 全部预设键值与参数；每次载入种子先重置默认天球台与大气基准状态，杜绝旧实验脏状态泄漏；不触发重复入栈污染。
    /// 【副作用说明】：更新子模式与工作台状态、重置交互实验计数并重新核算所有曲线、场景和目标验证谓词。
    public func applyLessonSeed(_ seed: LessonSimulationSeed, lessonID: String) {
        stopAllAnimations()
        activeLessonID = lessonID
        activeLessonSeed = seed
        interactiveExplorationRuns = 0
        activeFaultScenarioID = nil
        activeFaultOverrides = [:]
        corruptedSimulation = nil
        faultDiagnosisResult = nil
        manualFaultRepairValue = 0.0
        rig = CelestialRigState()
        let nominalAtm = AtmosphericCondition.fromElevationMeters(rig.observerElevationMeters)
        atmosphericTemperatureCelsius = nominalAtm.temperatureCelsius
        atmosphericPressureHPa = nominalAtm.pressureHPa
        atmosphericRefractionEnabled = nominalAtm.isRefractionEnabled
        siderealToSolarRateRatio = facade.nominalSiderealToSolarRateRatio
        selectedPrecessionYear = 2_000.0
        inspectedTarget = nil
        orbitalEccentricity = SolarOrbitalConstants.nominalEccentricity
        analemmaMode = .fullFigureEight
        analemmaIncludeObliquityInDeclination = true
        analemmaIncludeObliquityInEoT = true
        analemmaIncludeEccentricityInEoT = true
        analemmaLocalMeanHour = 12.0
        eclipseIsSolar = true
        eclipseUseParametricControls = false
        eclipseCenterSeparationDeg = 0.04
        eclipseMoonDistanceKm = LunarTidalConstants.meanMoonDistanceKm
        eclipseSunDistanceAU = 1.0
        lunarAscendingNodeOverrideDeg = nil
        tidalPhaseAngleDeg = 0.0
        tidalFarSidePolarity = 1.0
        tidalBulgeLeadAngleDeg = 2.1
        retrogradePlanetID = "mars"
        retrogradeDayOffset = 0.0
        retrogradeEarthSpeedScale = 1.0

        let params = seed.initialParameters
        let preset = seed.presetIdentifier.lowercased()

        // 1. 解析通用天球仪坐标、历元及物理常数注入
        if let lat = params["observerLatitudeDeg"] {
            rig.observerLatitudeDeg = min(89.9, max(-89.9, lat))
        }
        if let lon = params["observerLongitudeDeg"] {
            rig.observerLongitudeDeg = AngleHelper.wrapMinus180To180(lon)
        }
        if let elev = params["observerElevationMeters"] {
            rig.observerElevationMeters = max(0.0, elev)
            let derivedCondition = AtmosphericCondition.fromElevationMeters(elev)
            atmosphericPressureHPa = derivedCondition.pressureHPa
        }
        if let obliquity = params["axialObliquityDeg"] {
            rig.axialObliquityDeg = min(89.9, max(0.0, obliquity))
        }
        if let lunarInc = params["lunarOrbitInclinationDeg"] {
            rig.lunarOrbitInclinationDeg = min(45.0, max(0.0, lunarInc))
        }
        if let aimAz = params["skyAimAzimuthDeg"] {
            rig.skyAimAzimuthDeg = AngleHelper.wrapZeroTo360(aimAz)
        }
        if let aimAlt = params["skyAimAltitudeDeg"] {
            rig.skyAimAltitudeDeg = min(90.0, max(-90.0, aimAlt))
        }
        if let explicitJD = params["julianDate"] {
            rig.julianDate = explicitJD
        } else if let dayOfYear = params["dayOfYear"] {
            rig.julianDate = julianDateMatching(dayOfYear: dayOfYear)
        }
        if let ecc = params["earthOrbitalEccentricity"] {
            orbitalEccentricity = min(0.75, max(0.0, ecc))
        }
        if let projIndex = params["projectionKindIndex"] {
            let idx = Int(projIndex.rounded())
            switch idx {
            case 0: rig.projectionKind = .stereographic
            case 1: rig.projectionKind = .orthographic
            default: rig.projectionKind = .equirectangular
            }
        }
        if let siderealRatio = params["siderealSolarRatio"] {
            siderealToSolarRateRatio = max(0.5, siderealRatio)
        } else {
            siderealToSolarRateRatio = facade.nominalSiderealToSolarRateRatio
        }
        if let refractionSign = params["refractionSign"] {
            atmosphericRefractionEnabled = refractionSign >= 0.0
        } else {
            atmosphericRefractionEnabled = true
        }
        if let precessionOffset = params["axialPrecessionOffsetDeg"] {
            selectedPrecessionYear = 2_000.0 - (precessionOffset / 360.0) * Self.axialPrecessionPeriodYears
        } else {
            selectedPrecessionYear = 2_000.0
        }

        // 2. 根据预设编号与课程号精准路由子实验室及内部透镜
        routeModeAndPresetDetails(preset: preset, lessonID: lessonID, params: params)

        // 3. 刷新全部衍生计算并立即评估通关目标谓词
        hasLoadedInitialState = true
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: true)
        autoInspectTargetForLessonSeed(preset: preset, lessonID: lessonID)
        statusBannerMessage = "Loaded experiment seed for \(lessonID)."
        scheduleRigUpdatedNotification()
    }

    // MARK: - 模式与子视图透镜切换

    /// 【业务意图】：切换天球实验室四大顶层模式，并将操作记入撤销栈。
    /// 【边界条件】：切换同一模式时忽略无意义命令记录。
    /// 【副作用说明】：停止后台连续动画、更新 `activeMode` 并压入历史栈。
    public func setMode(_ mode: CelestialLabMode) {
        guard activeMode != mode else { return }
        stopAllAnimations()
        let before = captureMemento()
        activeMode = mode
        recomputeActiveModeSnapshots()
        let after = captureMemento()
        recordCommand(
            description: "Switch Lab to \(mode.shortTitle)",
            coalesceKey: nil,
            before: before,
            after: after
        )
    }

    // MARK: - 1. 天球穹顶交互控制（拖拽瞄准、投影、点击拾取、时间游标与图层）

    /// 【业务意图】：在天球画布平移拖拽开始时锁定起始状态备忘录，保证连续拖动最终合并为单步撤销节点。
    /// 【边界条件】：重复调用保留最初始手势起点。
    /// 【副作用说明】：缓存 `skyPanStartMemento`。
    public func beginSkyPanGesture() {
        if skyPanStartMemento == nil {
            skyPanStartMemento = captureMemento()
        }
    }

    /// 【业务意图】：实时平移天球观察视轴方位角与地平仰角。
    /// 【边界条件】：方位角 `[0, 360)` 自动环绕，仰角安全钳制在 `[-80°, +89.5°]` 避免正射/极射极点翻转抖动。
    /// 【副作用说明】：即时刷新 `skyScene`。
    public func panSkyDome(azimuthDeltaDeg: Double, altitudeDeltaDeg: Double) {
        beginSkyPanGesture()
        rig.skyAimAzimuthDeg = AngleHelper.wrapZeroTo360(rig.skyAimAzimuthDeg + azimuthDeltaDeg)
        rig.skyAimAltitudeDeg = min(89.5, max(-80.0, rig.skyAimAltitudeDeg + altitudeDeltaDeg))
        refreshSkyDomeSceneOnly()
    }

    /// 【业务意图】：在天球平移手势结束时提交可撤销瞄准命令并累加交互探索次数。
    /// 【边界条件】：若方位与仰角几乎无变化则丢弃空操作记录。
    /// 【副作用说明】：录入命令历史栈并广播事件。
    public func endSkyPanGesture() {
        guard let before = skyPanStartMemento else { return }
        skyPanStartMemento = nil
        let after = captureMemento()
        guard before.rig != after.rig else { return }
        registerInteractiveExplorationRun()
        recordCommand(
            description: String(
                format: "Aim Sky Az %.0f° Alt %+.0f°",
                rig.skyAimAzimuthDeg,
                rig.skyAimAltitudeDeg
            ),
            coalesceKey: "celestial.skyPan",
            before: before,
            after: after
        )
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：直接将天球视野设定至目标地平方位角和仰角（例如正北 Polaris 或正南子午线）。
    /// 【边界条件】：仰角钳制在 `[-85°, +89.5°]`。
    /// 【副作用说明】：更新视轴、重算星图并压入历史栈。
    public func setSkyAim(azimuthDeg: Double, altitudeDeg: Double, label: String = "Sky Aim") {
        let before = captureMemento()
        rig.skyAimAzimuthDeg = AngleHelper.wrapZeroTo360(azimuthDeg)
        rig.skyAimAltitudeDeg = min(89.5, max(-85.0, altitudeDeg))
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun()
        let after = captureMemento()
        recordCommand(
            description: "Aim Sky: \(label)",
            coalesceKey: "celestial.skyAim",
            before: before,
            after: after
        )
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：将指定天体（恒星、梅西耶天体、太阳、月球或行星）居中瞄准至天球视场中心。
    /// 【边界条件】：利用 `facade.aimingRig` 安全计算目标瞬时地平方向并钳制仰角。
    /// 【副作用说明】：更新视轴并触发星图重投影。
    public func centerOnTarget(raHours: Double, decDeg: Double, label: String) {
        let before = captureMemento()
        rig = facade.aimingRig(rig, atRightAscensionHours: raHours, declinationDeg: decDeg)
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun()
        let after = captureMemento()
        recordCommand(
            description: "Center on \(label)",
            coalesceKey: nil,
            before: before,
            after: after
        )
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：从全局目录搜索结果中选中目标天体，自动瞄准居中并打开浮动检视卡。
    /// 【边界条件】：若命中对应亮星或梅西耶天体，自动挂载完整物理档案到 `inspectedTarget`。
    /// 【副作用说明】：居中天球视野、切换至 `.skyDome` 并高亮检视目标。
    public func selectSearchHit(_ hit: SkyCatalogSearchHit) {
        if activeMode != .skyDome {
            activeMode = .skyDome
        }
        centerOnTarget(raHours: hit.rightAscensionHours, decDeg: hit.declinationDeg, label: hit.title)
        if let star = skyScene.stars.first(where: { $0.id == hit.id }) {
            inspectedTarget = .star(star)
        } else if let messier = skyScene.deepSkyObjects.first(where: { $0.id == hit.id }) {
            inspectedTarget = .messier(messier)
        } else if let unprojected = facade.unprojectSkyTap(normalizedPoint: .zero, rig: rig) {
            inspectedTarget = .skyCoordinate(
                rightAscensionHours: hit.rightAscensionHours,
                declinationDeg: hit.declinationDeg,
                altitudeDeg: unprojected.altitudeDeg,
                azimuthDeg: unprojected.azimuthDeg
            )
        }
        isCatalogSheetPresented = false
    }

    /// 【业务意图】：响应画布空间点击坐标，依次优先命中行星、月球、太阳、梅西耶天体与 148 颗亮星；若均未命中则反解天球坐标。
    /// 【边界条件】：输入点位于单位归一化画布坐标系（中心 `(0, 0)`，单位圆或矩形范围 `[-1, +1]`）。
    /// 【副作用说明】：更新 `inspectedTarget` 浮动检视面板并累计探索次数。
    public func inspectCanvasTap(normalizedPoint: Vector2D) {
        let hitRadius = 0.095
        // 1. 优先命中行星
        var bestPlanet: ProjectedSkyPlanet?
        var bestPlanetDist = hitRadius
        for planet in skyScene.planets {
            guard let pt = planet.projectedPoint else { continue }
            let d = pt.normalizedPoint.distance(to: normalizedPoint)
            if d < bestPlanetDist {
                bestPlanetDist = d
                bestPlanet = planet
            }
        }
        if let bestPlanet {
            inspectedTarget = .planet(bestPlanet)
            registerInteractiveExplorationRun()
            return
        }

        // 2. 检验太阳与月球圆盘
        if let moonPt = skyScene.moon.projectedPoint,
           moonPt.normalizedPoint.distance(to: normalizedPoint) < 0.11 {
            inspectedTarget = .moon(skyScene.moon)
            registerInteractiveExplorationRun()
            return
        }
        if let sunPt = skyScene.sun.projectedPoint,
           sunPt.normalizedPoint.distance(to: normalizedPoint) < 0.11 {
            inspectedTarget = .sun(skyScene.sun)
            registerInteractiveExplorationRun()
            return
        }

        // 3. 检验梅西耶深空目标
        var bestMessier: ProjectedDeepSkyObject?
        var bestMessierDist = hitRadius
        for obj in skyScene.deepSkyObjects {
            let d = obj.projectedPoint.normalizedPoint.distance(to: normalizedPoint)
            if d < bestMessierDist {
                bestMessierDist = d
                bestMessier = obj
            }
        }
        // 4. 检验 148 颗亮星（若星体更接近点击点则优先亮星）
        if let star = facade.hitTestNearestStar(atNormalizedPoint: normalizedPoint, in: skyScene, maxCanvasDistance: hitRadius) {
            let starDist = star.projectedPoint.normalizedPoint.distance(to: normalizedPoint)
            if let bestMessier, bestMessierDist < starDist * 0.85 {
                inspectedTarget = .messier(bestMessier)
            } else {
                inspectedTarget = .star(star)
            }
            registerInteractiveExplorationRun()
            return
        }

        if let bestMessier {
            inspectedTarget = .messier(bestMessier)
            registerInteractiveExplorationRun()
            return
        }

        // 5. 未命中天体时反投影空天球坐标，展示精确 RA/Dec/Alt/Az 探针
        if let coords = facade.unprojectSkyTap(normalizedPoint: normalizedPoint, rig: rig) {
            inspectedTarget = .skyCoordinate(
                rightAscensionHours: coords.rightAscensionHours,
                declinationDeg: coords.declinationDeg,
                altitudeDeg: coords.altitudeDeg,
                azimuthDeg: coords.azimuthDeg
            )
        } else {
            inspectedTarget = nil
        }
    }

    /// 【业务意图】：直接选定并展开指定天体检视目标卡片。
    /// 【边界条件】：传入 `nil` 关闭浮层。
    /// 【副作用说明】：更新 `inspectedTarget`。
    public func inspectTarget(_ target: SkyInspectedTarget?) {
        inspectedTarget = target
    }

    /// 【业务意图】：清除当前选中的天体浮动检视卡片。
    /// 【边界条件】：无。
    /// 【副作用说明】：置空 `inspectedTarget`。
    public func clearInspectedTarget() {
        inspectedTarget = nil
    }

    /// 【业务意图】：切换全天球投影策略（保角极射、太空正射或等距全景投影）。
    /// 【边界条件】：相同策略不重复入栈；从正射/极射切到等距投影时自动调整视野中心仰角以平铺地平线。
    /// 【副作用说明】：更新 `rig.projectionKind`，重算星图并录入撤销历史。
    public func setProjection(_ projection: SkyProjectionKind) {
        guard rig.projectionKind != projection else { return }
        let before = captureMemento()
        rig.projectionKind = projection
        if projection == .equirectangular {
            rig.skyAimAltitudeDeg = 0.0
        } else if abs(rig.skyAimAltitudeDeg) < 5.0 {
            rig.skyAimAltitudeDeg = 42.0
        }
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun()
        let after = captureMemento()
        recordCommand(
            description: "Projection: \(projection.displayTitle)",
            coalesceKey: nil,
            before: before,
            after: after
        )
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：更改观测者地理纬度（`-89.9° ~ +89.9°`），实时重算极星高度、拱极圈、四季日照和地平坐标。
    /// 【边界条件】：自动钳制纬度安全范围并同步刷新四大实验室依赖纬度的计算快照。
    /// 【副作用说明】：记录可合并历史命令、刷新仿真并通知领域总线。
    public func setObserverLatitude(_ latitudeDeg: Double) {
        let clamped = min(89.9, max(-89.9, latitudeDeg))
        guard abs(clamped - rig.observerLatitudeDeg) > 1e-4 else { return }
        let before = captureMemento()
        rig.observerLatitudeDeg = clamped
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: false)
        registerInteractiveExplorationRun(coalesceKey: "celestial.latitude")
        let after = captureMemento()
        recordCommand(
            description: String(format: "Latitude %+.1f°", clamped),
            coalesceKey: "celestial.latitude",
            before: before,
            after: after
        )
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：更改观测者地理经度（`-180° ~ +180°`），实时刷新地方恒星时 LST 与星图时角位置。
    /// 【边界条件】：规范化至 `[-180, +180)`。
    /// 【副作用说明】：记录历史命令并刷新星图。
    public func setObserverLongitude(_ longitudeDeg: Double) {
        let wrapped = AngleHelper.wrapMinus180To180(longitudeDeg)
        guard abs(wrapped - rig.observerLongitudeDeg) > 1e-4 else { return }
        let before = captureMemento()
        rig.observerLongitudeDeg = wrapped
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun(coalesceKey: "celestial.longitude")
        let after = captureMemento()
        recordCommand(
            description: String(format: "Longitude %+.1f°", wrapped),
            coalesceKey: "celestial.longitude",
            before: before,
            after: after
        )
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：更改观测海拔高度（米）并依 ICAO 大气模型联动气压及地平大气折射率。
    /// 【边界条件】：钳制至 `[0, 12_000] m`。
    /// 【副作用说明】：重算大气条件、星图折射高度与压扁度。
    public func setObserverElevation(_ elevationMeters: Double) {
        let clamped = min(12_000.0, max(0.0, elevationMeters))
        guard abs(clamped - rig.observerElevationMeters) > 0.5 else { return }
        let before = captureMemento()
        rig.observerElevationMeters = clamped
        let derived = AtmosphericCondition.fromElevationMeters(clamped, isRefractionEnabled: atmosphericRefractionEnabled)
        atmosphericPressureHPa = derived.pressureHPa
        refreshSkyDomeSceneOnly()
        let after = captureMemento()
        recordCommand(
            description: String(format: "Elevation %.0f m", clamped),
            coalesceKey: "celestial.elevation",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：一键应用预设全球观测站点（经纬度与海拔），辅助快速观察极昼、南天球或高山天文台视宁折射差异。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：更新经纬度与海拔、重算所有物理视图并录入历史栈。
    public func applyLocationPreset(_ preset: ObserverLocationPreset) {
        let before = captureMemento()
        rig.observerLatitudeDeg = preset.latitudeDeg
        rig.observerLongitudeDeg = preset.longitudeDeg
        rig.observerElevationMeters = preset.elevationMeters
        let derived = AtmosphericCondition.fromElevationMeters(
            preset.elevationMeters,
            isRefractionEnabled: atmosphericRefractionEnabled
        )
        atmosphericPressureHPa = derived.pressureHPa
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: false)
        registerInteractiveExplorationRun()
        let after = captureMemento()
        recordCommand(
            description: "Site: \(preset.name)",
            coalesceKey: nil,
            before: before,
            after: after
        )
        statusBannerMessage = "Relocated observatory to \(preset.name)."
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：按当前选定的时间游标步进档位向前或向后推移历元时间。
    /// 【边界条件】：`direction` 取 `+1`（前进）或 `-1`（后退）。
    /// 【副作用说明】：更新 `rig.julianDate`、刷新星图/季节/月球状态并入栈。
    public func stepTime(direction: Double) {
        let delta = selectedTimeStepPreset.deltaDays * (direction >= 0 ? 1.0 : -1.0)
        stepTime(days: delta, description: "Time \(direction >= 0 ? "+" : "-")\(selectedTimeStepPreset.shortLabel)")
    }

    /// 【业务意图】：按指定天数偏移观测台儒略日，用于恒星日对比、朔望月演化与食相推移。
    /// 【边界条件】：限制单次儒略日落在 `[1_721_058, 3_000_000]` 历表有效域内。
    /// 【副作用说明】：重算天球、太阳、月球状态并压入可合并历史命令。
    public func stepTime(days: Double, description: String) {
        let before = captureMemento()
        let targetJD = min(3_000_000.0, max(1_721_058.0, rig.julianDate + days))
        rig.julianDate = targetJD
        recomputeTimeDependentSnapshots()
        registerInteractiveExplorationRun()
        let after = captureMemento()
        recordCommand(
            description: description,
            coalesceKey: "celestial.timeStep",
            before: before,
            after: after
        )
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：响应时间游标尺连续拖动起始。
    /// 【边界条件】：幂等记录手势初值。
    /// 【副作用说明】：缓存 `julianScrubStartMemento`。
    public func beginJulianScrub() {
        if julianScrubStartMemento == nil {
            julianScrubStartMemento = captureMemento()
        }
    }

    /// 【业务意图】：实时滑动天球观测儒略日并刷新画面。
    /// 【边界条件】：若 `commit == true` 则直接记录独立命令。
    /// 【副作用说明】：即时更新星图、太阳高度与月相。
    public func scrubJulianDate(to targetJulianDate: Double, commit: Bool = false) {
        if !commit {
            beginJulianScrub()
        }
        let before = commit ? captureMemento() : nil
        rig.julianDate = min(3_000_000.0, max(1_721_058.0, targetJulianDate))
        recomputeTimeDependentSnapshots()
        if commit, let before {
            registerInteractiveExplorationRun()
            recordCommand(
                description: "Jump Epoch \(skyScene.utcTimestampDisplay)",
                coalesceKey: "celestial.timeScrub",
                before: before,
                after: captureMemento()
            )
            scheduleRigUpdatedNotification()
        }
    }

    /// 【业务意图】：结束时间游标连续拖拽并将起止净时间差压缩为一条撤销记录。
    /// 【副作用说明】：录入历史栈并广播事件。
    /// 【边界条件】：若儒略日未改变则跳过。
    public func endJulianScrub() {
        guard let before = julianScrubStartMemento else { return }
        julianScrubStartMemento = nil
        let after = captureMemento()
        guard abs(before.rig.julianDate - after.rig.julianDate) > 1e-6 else { return }
        registerInteractiveExplorationRun()
        recordCommand(
            description: "Scrub Epoch to \(skyScene.utcTimestampDisplay)",
            coalesceKey: "celestial.timeScrub",
            before: before,
            after: after
        )
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：利用注入的 `ClockProtocol`（严禁裸调 `Date()`）将观测历元精确同步至当前真实时刻。
    /// 【边界条件】：通过 UTC 日历拆分转换至儒略日。
    /// 【副作用说明】：更新儒略日并重算全场景。
    public func jumpToClockNow() {
        let now = clock.now
        var utcCalendar = Calendar(identifier: .gregorian)
        utcCalendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let comps = utcCalendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: now)
        let year = comps.year ?? 2026
        let month = comps.month ?? 3
        let day = comps.day ?? 20
        let utcHours = Double(comps.hour ?? 12) + Double(comps.minute ?? 0) / 60.0 + Double(comps.second ?? 0) / 3600.0
        let jdNow = facade.computeJulianDate(year: year, month: month, day: day, utcHours: utcHours)
        scrubJulianDate(to: jdNow, commit: true)
    }

    /// 【业务意图】：启停 Sky Dome 星空实时时间流动播放循环（每秒按 `selectedTimeStepPreset` 连续推进）。
    /// 【边界条件】：严格避免使用 `try?`，采用显式 `do/catch` 处理 `Task.sleep` 取消信号。
    /// 【副作用说明】：管理后台异步时间推进任务。
    public func toggleTimePlayback() {
        if isPlayingSkyTime {
            stopSkyPlayback()
            return
        }
        isPlayingSkyTime = true
        playbackTask = Task { [weak self] in
            while let self, self.isPlayingSkyTime, !Task.isCancelled {
                do {
                    try await Task.sleep(for: .milliseconds(50))
                } catch {
                    break
                }
                guard self.isPlayingSkyTime, !Task.isCancelled else { break }
                let stepDays = self.selectedTimeStepPreset.deltaDays * self.skyPlaybackRatePerSecond * 0.05
                let nextJD = min(3_000_000.0, max(1_721_058.0, self.rig.julianDate + stepDays))
                self.rig.julianDate = nextJD
                self.recomputeTimeDependentSnapshots()
                if nextJD <= 1_721_058.0 || nextJD >= 3_000_000.0 {
                    self.stopSkyPlayback()
                    break
                }
            }
        }
    }

    /// 【业务意图】：调节天文极限星等阈值（`1.0 ~ 6.5 mag`），控制暗弱星体可见密度。
    /// 【边界条件】：钳制至 `[0.5, 8.0]`。
    /// 【副作用说明】：刷新星图并录入可合并撤销命令。
    public func setLimitingMagnitude(_ mag: Double) {
        let clamped = min(8.0, max(0.5, mag))
        guard abs(clamped - rig.limitingMagnitude) > 1e-3 else { return }
        let before = captureMemento()
        rig.limitingMagnitude = clamped
        refreshSkyDomeSceneOnly()
        recordCommand(
            description: String(format: "Magnitude Limit %.1f", clamped),
            coalesceKey: "celestial.magLimit",
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：切换星座骨架连线及名称标签图层。
    /// 【边界条件】：无。
    /// 【副作用说明】：重绘星图并入栈。
    public func toggleConstellationLines() {
        let before = captureMemento()
        rig.showConstellationLines.toggle()
        refreshSkyDomeSceneOnly()
        recordCommand(
            description: rig.showConstellationLines ? "Show Constellations" : "Hide Constellations",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：切换黄道大圆、天赤道、子午圈与地平高度参考网图层（对应 `SKY-04`）。
    /// 【边界条件】：无。
    /// 【副作用说明】：重绘星图、计入交互实验步并入栈。
    public func toggleEclipticAndEquatorialGrid() {
        let before = captureMemento()
        rig.showEclipticAndEquatorialGrid.toggle()
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun()
        recordCommand(
            description: rig.showEclipticAndEquatorialGrid ? "Show Sky Grids" : "Hide Sky Grids",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：切换梅西耶深空目标符号图层（13 座星系、星云与星团）。
    /// 【边界条件】：无。
    /// 【副作用说明】：重绘星图并入栈。
    public func toggleDeepSkyCatalog() {
        let before = captureMemento()
        rig.showDeepSkyCatalog.toggle()
        refreshSkyDomeSceneOnly()
        recordCommand(
            description: rig.showDeepSkyCatalog ? "Show Messier Objects" : "Hide Messier Objects",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：切换 Bennett/Saemundsson 大气折射开关，直观对比真空与真实大气地平线太阳抬升及扁率（对应 `SKY-06`）。
    /// 【边界条件】：同步更新故障覆写状态以防互斥冲突。
    /// 【副作用说明】：重算地平视高度和扁平度并入栈。
    public func toggleAtmosphericRefraction() {
        let before = captureMemento()
        atmosphericRefractionEnabled.toggle()
        activeFaultOverrides[CelestialFaultParameterKey.atmosphericRefractionEnabled.rawValue] =
            atmosphericRefractionEnabled ? 1.0 : 0.0
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun()
        recordCommand(
            description: atmosphericRefractionEnabled ? "Enable Refraction" : "Disable Refraction (Vacuum)",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：设置恒星时相对平太阳日旋转速率比（标称 `1.0027379`，故障 `1.0` 冻结星夜漂移）。
    /// 【边界条件】：钳制在 `[0.5, 1.5]`。
    /// 【副作用说明】：重算恒星时与天球位置。
    public func setSiderealRateRatio(_ ratio: Double) {
        let clamped = min(1.5, max(0.5, ratio))
        guard abs(clamped - siderealToSolarRateRatio) > 1e-6 else { return }
        let before = captureMemento()
        siderealToSolarRateRatio = clamped
        activeFaultOverrides[CelestialFaultParameterKey.siderealToSolarRateRatio.rawValue] = clamped
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun(coalesceKey: "celestial.siderealRate")
        recordCommand(
            description: String(format: "Sidereal Ratio %.5f", clamped),
            coalesceKey: "celestial.siderealRate",
            before: before,
            after: captureMemento()
        )
    }

    // MARK: - 2. 四季、地球晨昏线与日行迹（Analemma）控制

    /// 【业务意图】：调节地球自转轴黄赤交角 $\varepsilon$（`0° ~ 89.9°`，常用教学域 `0° ~ 45°`），重算回归线/极圈与全年日照摆幅。
    /// 【边界条件】：自动钳制至 `[0.0, 89.9]`。
    /// 【副作用说明】：刷新四季曲线、日行迹、星图黄道倾斜度及谓词校验状态。
    public func setAxialObliquity(_ obliquityDeg: Double) {
        let clamped = min(89.9, max(0.0, obliquityDeg))
        let overrideKey = CelestialFaultParameterKey.axialObliquityDeg.rawValue
        guard abs(clamped - rig.axialObliquityDeg) > 1e-3 || activeFaultOverrides[overrideKey] != nil else { return }
        let before = captureMemento()
        rig.axialObliquityDeg = clamped
        activeFaultOverrides.removeValue(forKey: overrideKey)
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: false)
        registerInteractiveExplorationRun(coalesceKey: "celestial.obliquity")
        recordCommand(
            description: String(format: "Axial Tilt %.1f°", clamped),
            coalesceKey: "celestial.obliquity",
            before: before,
            after: captureMemento()
        )
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：调节地球公转轨道离心率（`0.00 ~ 0.35`），演示近远日点速率变化对季节时长与日行迹上下环不对称性的影响。
    /// 【边界条件】：钳制至 `[0.0, 0.35]`。
    /// 【副作用说明】：刷新四季曲线、日行迹、节气天数差及米兰科维奇辐射强迫。
    public func setOrbitalEccentricity(_ eccentricity: Double) {
        let clamped = min(0.35, max(0.0, eccentricity))
        guard abs(clamped - orbitalEccentricity) > 1e-4 else { return }
        let before = captureMemento()
        orbitalEccentricity = clamped
        syncAnalemmaModeFromComponentFlags()
        recomputeSeasonsAndAnalemmaSnapshots()
        registerInteractiveExplorationRun(coalesceKey: "celestial.eccentricity")
        recordCommand(
            description: String(format: "Eccentricity %.4f", clamped),
            coalesceKey: "celestial.eccentricity",
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：一键应用日行迹物理分解教学模式（全 8 字 / 圆轨对称 8 / 偏心率泪滴 / 纯垂直子午线 / 平赤道线）。
    /// 【边界条件】：自动联动开关与参考倾角/离心率参数，确保每种模式产出精确典型几何。
    /// 【副作用说明】：重算日行迹曲线与形态分类并入栈。
    public func setAnalemmaComponentMode(_ mode: AnalemmaComponentMode) {
        let before = captureMemento()
        analemmaMode = mode
        switch mode {
        case .fullFigureEight:
            if rig.axialObliquityDeg < 1.0 { rig.axialObliquityDeg = SolarOrbitalConstants.nominalObliquityDeg }
            if orbitalEccentricity < 0.002 { orbitalEccentricity = SolarOrbitalConstants.nominalEccentricity }
            analemmaIncludeObliquityInDeclination = true
            analemmaIncludeObliquityInEoT = true
            analemmaIncludeEccentricityInEoT = true
        case .obliquityOnlySymmetricEight:
            if rig.axialObliquityDeg < 1.0 { rig.axialObliquityDeg = SolarOrbitalConstants.nominalObliquityDeg }
            orbitalEccentricity = 0.0
            analemmaIncludeObliquityInDeclination = true
            analemmaIncludeObliquityInEoT = true
            analemmaIncludeEccentricityInEoT = false
        case .eccentricityOnlyTeardrop:
            if rig.axialObliquityDeg < 1.0 { rig.axialObliquityDeg = SolarOrbitalConstants.nominalObliquityDeg }
            if orbitalEccentricity < 0.002 { orbitalEccentricity = SolarOrbitalConstants.nominalEccentricity }
            analemmaIncludeObliquityInDeclination = true
            analemmaIncludeObliquityInEoT = false
            analemmaIncludeEccentricityInEoT = true
        case .declinationOnlyVerticalLine:
            if rig.axialObliquityDeg < 1.0 { rig.axialObliquityDeg = SolarOrbitalConstants.nominalObliquityDeg }
            analemmaIncludeObliquityInDeclination = true
            analemmaIncludeObliquityInEoT = false
            analemmaIncludeEccentricityInEoT = false
        case .horizontalEquatorialArc:
            if orbitalEccentricity < 0.002 { orbitalEccentricity = SolarOrbitalConstants.nominalEccentricity }
            analemmaIncludeObliquityInDeclination = false
            analemmaIncludeObliquityInEoT = false
            analemmaIncludeEccentricityInEoT = true
        }
        activeFaultOverrides[CelestialFaultParameterKey.analemmaObliquityEoTEnabled.rawValue] =
            analemmaIncludeObliquityInEoT ? 1.0 : 0.0
        recomputeSeasonsAndAnalemmaSnapshots()
        registerInteractiveExplorationRun()
        recordCommand(
            description: "Analemma: \(mode.displayTitle)",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：单独开关均时差中的黄赤交角投影谐波，实时观察 8 字曲线变为泪滴单环。
    /// 【边界条件】：若离心率谐波已开启则降级为泪滴形，否则变为直线。
    /// 【副作用说明】：重算日行迹分析。
    public func toggleAnalemmaObliquityInEoT() {
        let before = captureMemento()
        analemmaIncludeObliquityInEoT.toggle()
        syncAnalemmaModeFromComponentFlags()
        activeFaultOverrides[CelestialFaultParameterKey.analemmaObliquityEoTEnabled.rawValue] =
            analemmaIncludeObliquityInEoT ? 1.0 : 0.0
        recomputeSeasonsAndAnalemmaSnapshots()
        registerInteractiveExplorationRun()
        recordCommand(
            description: analemmaIncludeObliquityInEoT ? "Enable Obliquity EoT" : "Disable Obliquity EoT",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：单独开关均时差中的椭圆离心率谐波，对比非对称 8 字与对称 8 字。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：重算日行迹分析。
    public func toggleAnalemmaEccentricityInEoT() {
        let before = captureMemento()
        analemmaIncludeEccentricityInEoT.toggle()
        syncAnalemmaModeFromComponentFlags()
        recomputeSeasonsAndAnalemmaSnapshots()
        registerInteractiveExplorationRun()
        recordCommand(
            description: analemmaIncludeEccentricityInEoT ? "Enable Eccentricity EoT" : "Disable Eccentricity EoT",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：单独开关太阳赤纬南北摆动成分，演示纯赤道日行迹水平弧线。
    /// 【边界条件】：无。
    /// 【副作用说明】：重算日行迹。
    public func toggleAnalemmaObliquityInDeclination() {
        let before = captureMemento()
        analemmaIncludeObliquityInDeclination.toggle()
        syncAnalemmaModeFromComponentFlags()
        recomputeSeasonsAndAnalemmaSnapshots()
        registerInteractiveExplorationRun()
        recordCommand(
            description: analemmaIncludeObliquityInDeclination ? "Enable Declination Swing" : "Flatten Declination",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：调节日行迹固定摄影时间（例如早晨 8:30 AM 倾斜 8 字对比正午 12:00 竖直 8 字）。
    /// 【边界条件】：钳制在 `[6.0, 18.0]` 小时白昼观测窗。
    /// 【副作用说明】：重算日行迹及瞬时太阳方位高度。
    public func setAnalemmaLocalMeanHour(_ hour: Double) {
        let clamped = min(18.0, max(6.0, hour))
        guard abs(clamped - analemmaLocalMeanHour) > 0.05 else { return }
        let before = captureMemento()
        analemmaLocalMeanHour = clamped
        recomputeSeasonsAndAnalemmaSnapshots()
        registerInteractiveExplorationRun(coalesceKey: "celestial.analemmaHour")
        recordCommand(
            description: String(format: "Solar Clock %.1fh", clamped),
            coalesceKey: "celestial.analemmaHour",
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：滑动或点击跳转至年内第 N 天（1...365），同步地球晨昏线球体与全年日照曲线游标。
    /// 【边界条件】：自动钳制在 `1.0...365.24`；连续拖拽过程中传入 `countsAsExplorationRun: false`，仅在抬手或离散点击时记为一次有效实验步进。
    /// 【副作用说明】：同步更新 `rig.julianDate` 并刷新季节/星空快照。
    public func jumpToDayOfYear(
        _ dayOfYear: Double,
        description: String? = nil,
        countsAsExplorationRun: Bool = true
    ) {
        let clamped = min(365.24, max(1.0, dayOfYear))
        let before = captureMemento()
        rig.julianDate = julianDateMatching(dayOfYear: clamped)
        recomputeTimeDependentSnapshots()
        if countsAsExplorationRun {
            registerInteractiveExplorationRun()
        }
        recordCommand(
            description: description ?? "Date: \(CelestialDateLabelFormatter.shortMonthDayLabel(forDayOfYear: clamped))",
            coalesceKey: "celestial.dayOfYear",
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：一键跳至指定天文节气或近/远日点，方便对照夏至、冬至、春分、秋分与近日点太阳高度和距离。
    /// 【边界条件】：自动查找当前离心率下对应的节气天数。
    /// 【副作用说明】：更新儒略日。
    public func jumpToCardinalSeason(_ kind: CardinalSeasonEventKind) {
        guard let marker = cardinalSeasons.first(where: { $0.kind == kind }) else { return }
        jumpToDayOfYear(marker.dayOfYear, description: "Season: \(kind.displayTitle)")
    }

    // MARK: - 3. 日月食与潮汐物理场控制

    /// 【业务意图】：在日食（New Moon 月影投向地球）与月食（Full Moon 地球本影吞没月球）之间切换剖面模型。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：重算食相快照与影锥尺寸并入栈。
    public func setEclipseIsSolar(_ isSolar: Bool) {
        guard eclipseIsSolar != isSolar else { return }
        let before = captureMemento()
        eclipseIsSolar = isSolar
        recomputeEclipseAndTidesSnapshots()
        registerInteractiveExplorationRun()
        recordCommand(
            description: isSolar ? "Solar Eclipse Cone" : "Lunar Eclipse Cone",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：在“直接调参几何实验模式”和“真实星历实时交点模式”之间切换。
    /// 【边界条件】：无。
    /// 【副作用说明】：刷新食相快照。
    public func setEclipseUseParametric(_ useParametric: Bool) {
        guard eclipseUseParametricControls != useParametric else { return }
        let before = captureMemento()
        eclipseUseParametricControls = useParametric
        recomputeEclipseAndTidesSnapshots()
        recordCommand(
            description: useParametric ? "Parametric Eclipse Lab" : "Ephemeris Node Mode",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：调节日月视中心角分离度 $\sigma$（`0.00° ~ 5.50°`），观察偏食、全食、环食或脱靶演变。
    /// 【边界条件】：自动切换至参数直接几何模式以立即体现角距交互效果，并在启用黄纬故障覆写时同步更新影锥与三维白道节点几何。
    /// 【副作用说明】：刷新食相快照、影锥弦长时长、星图月亮位置并异步广播检测事件。
    public func setEclipseCenterSeparation(_ separationDeg: Double) {
        let clamped = min(5.5, max(0.0, separationDeg))
        let latKey = CelestialFaultParameterKey.lunarEclipticLatitudeDeg.rawValue
        guard abs(clamped - eclipseCenterSeparationDeg) > 1e-4
            || !eclipseUseParametricControls
            || activeFaultOverrides[latKey] != nil else { return }
        let before = captureMemento()
        eclipseUseParametricControls = true
        eclipseCenterSeparationDeg = clamped
        if let existingLat = activeFaultOverrides[latKey] {
            let sign = existingLat < 0.0 ? -1.0 : 1.0
            activeFaultOverrides[latKey] = clamped * sign
            lunarAscendingNodeOverrideDeg = nil
        }
        recomputeEclipseAndTidesSnapshots()
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun(coalesceKey: "celestial.eclipseSep")
        recordCommand(
            description: String(format: "Eclipse Sep %.2f°", clamped),
            coalesceKey: "celestial.eclipseSep",
            before: before,
            after: captureMemento()
        )
        scheduleEclipseDetectedNotification()
    }

    /// 【业务意图】：调节月地距离（`356,500 km` 近地点至 `406,700 km` 远地点），实时切换日全食本影与日环食伪本影，并改变 $1/d^3$ 潮汐幅度。
    /// 【边界条件】：钳制在 `[330_000, 430_000] km`。
    /// 【副作用说明】：同时更新日月食影锥分类、潮汐矢量环幅度及星图月球视半径。
    public func setEclipseMoonDistance(_ distanceKm: Double) {
        let clamped = min(430_000.0, max(330_000.0, distanceKm))
        guard abs(clamped - eclipseMoonDistanceKm) > 10.0 else { return }
        let before = captureMemento()
        eclipseMoonDistanceKm = clamped
        activeFaultOverrides[CelestialFaultParameterKey.moonDistanceKm.rawValue] = clamped
        recomputeEclipseAndTidesSnapshots()
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun(coalesceKey: "celestial.moonDist")
        recordCommand(
            description: String(format: "Moon Distance %.0f km", clamped),
            coalesceKey: "celestial.moonDist",
            before: before,
            after: captureMemento()
        )
        scheduleEclipseDetectedNotification()
    }

    /// 【业务意图】：调节月球白道相对黄道倾角（标称 `5.145°`，设 `0°` 复现每月必食故障 `CEL-FAULT-02`，最高可调至 `45.0°`）。
    /// 【边界条件】：钳制在 `[0.0, 45.0]` 度，同时重扫未来 365 天日食与月食频次；若存在黄纬故障覆写则同步受倾角界约束与分离角显示。
    /// 【副作用说明】：更新白道 3D 环、未来食相列表与谓词状态。
    public func setLunarInclination(_ inclinationDeg: Double) {
        let clamped = min(45.0, max(0.0, inclinationDeg))
        let overrideKey = CelestialFaultParameterKey.lunarOrbitInclinationDeg.rawValue
        guard abs(clamped - rig.lunarOrbitInclinationDeg) > 1e-3 || activeFaultOverrides[overrideKey] != nil else { return }
        let before = captureMemento()
        rig.lunarOrbitInclinationDeg = clamped
        activeFaultOverrides.removeValue(forKey: overrideKey)
        let latKey = CelestialFaultParameterKey.lunarEclipticLatitudeDeg.rawValue
        if let existingLat = activeFaultOverrides[latKey] {
            let sign = existingLat < 0.0 ? -1.0 : 1.0
            let constrainedLat = min(abs(existingLat), clamped) * sign
            activeFaultOverrides[latKey] = constrainedLat
            eclipseCenterSeparationDeg = min(5.5, abs(constrainedLat))
        }
        recomputeEclipseAndTidesSnapshots(rescanUpcomingWindows: true)
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun(coalesceKey: "celestial.lunarInc")
        recordCommand(
            description: String(format: "Lunar Tilt %.2f°", clamped),
            coalesceKey: "celestial.lunarInc",
            before: before,
            after: captureMemento()
        )
        scheduleEclipseDetectedNotification()
    }

    /// 【业务意图】：手动调整月球升交点黄经或重置为自动星历计算，演示如何对齐太阳进入交点食季。
    /// 【边界条件】：`nil` 恢复天然节点进动并同步清除交点黄纬故障锁定，保证三维轨道、影锥与天球月亮完全一致。
    /// 【副作用说明】：刷新月球 3D 轨道、影锥分离角与食相分类。
    public func setLunarAscendingNodeOverride(_ nodeDeg: Double?) {
        let before = captureMemento()
        lunarAscendingNodeOverrideDeg = nodeDeg.map { AngleHelper.wrapZeroTo360($0) }
        eclipseUseParametricControls = false
        let latKey = CelestialFaultParameterKey.lunarEclipticLatitudeDeg.rawValue
        if activeFaultOverrides[latKey] != nil || activeFaultScenarioID == "CEL-FAULT-10" {
            let liveOrbit = facade.computeLunarOrbitSnapshot(
                rig: rig,
                ascendingNodeOverrideDeg: lunarAscendingNodeOverrideDeg,
                moonDistanceOverrideKm: eclipseMoonDistanceKm
            )
            if nodeDeg == nil && activeFaultScenarioID != "CEL-FAULT-10" {
                activeFaultOverrides.removeValue(forKey: latKey)
            } else {
                activeFaultOverrides[latKey] = liveOrbit.lunarEclipticLatitudeDeg
            }
            eclipseCenterSeparationDeg = min(5.5, abs(liveOrbit.lunarEclipticLatitudeDeg))
        }
        recomputeEclipseAndTidesSnapshots(rescanUpcomingWindows: false)
        refreshSkyDomeSceneOnly()
        registerInteractiveExplorationRun()
        recordCommand(
            description: nodeDeg == nil ? "Auto Lunar Nodes" : String(format: "Node %.0f°", lunarAscendingNodeOverrideDeg ?? 0.0),
            coalesceKey: "celestial.lunarNode",
            before: before,
            after: captureMemento()
        )
        scheduleEclipseDetectedNotification()
    }

    /// 【业务意图】：一键跳转至食相时间线预测出的指定日食或月食真实历元，并直接开启实时星历食相剖面。
    /// 【边界条件】：同步将潮汐相位对齐朔望位置（日食 `0°` / 月食 `180°`）。
    /// 【副作用说明】：更新儒略日、食类型与月距。
    public func jumpToEclipseWindow(_ event: EclipseWindowEvent) {
        let before = captureMemento()
        rig.julianDate = event.peakJulianDate
        eclipseIsSolar = event.isSolarEclipse
        eclipseUseParametricControls = false
        lunarAscendingNodeOverrideDeg = nil
        tidalPhaseAngleDeg = event.isSolarEclipse ? 0.0 : 180.0
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: false)
        registerInteractiveExplorationRun()
        recordCommand(
            description: "Jump to \(event.classification.displayTitle)",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
        scheduleEclipseDetectedNotification()
    }

    /// 【业务意图】：旋转潮汐力场中的日月夹角（`0°` 新月大潮、`90°` 上弦小潮、`180°` 满月大潮、`270°` 下弦小潮）。
    /// 【边界条件】：角度环绕至 `[0, 360)`。
    /// 【副作用说明】：重算 360° 微分引潮力矢量环与大小潮叠加指标。
    public func setTidalPhaseAngle(_ phaseDeg: Double) {
        let wrapped = AngleHelper.wrapZeroTo360(phaseDeg)
        guard abs(wrapped - tidalPhaseAngleDeg) > 0.1 else { return }
        let before = captureMemento()
        tidalPhaseAngleDeg = wrapped
        recomputeTidalFieldSnapshots()
        registerInteractiveExplorationRun(coalesceKey: "celestial.tidalPhase")
        recordCommand(
            description: String(format: "Tidal Phase %.0f°", wrapped),
            coalesceKey: "celestial.tidalPhase",
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：切换背月侧潮汐微分极性（`+1.0` 物理双峰隆起 vs `-1.0` 单峰向内塌陷故障）。
    /// 【边界条件】：自动同步至故障参数映射。
    /// 【副作用说明】：重算潮汐矢量环。
    public func setTidalFarSidePolarity(_ polarity: Double) {
        let normalized = polarity >= 0.0 ? 1.0 : -1.0
        guard abs(normalized - tidalFarSidePolarity) > 0.1 else { return }
        let before = captureMemento()
        tidalFarSidePolarity = normalized
        activeFaultOverrides[CelestialFaultParameterKey.farSideDifferentialPolarity.rawValue] = normalized
        recomputeTidalFieldSnapshots()
        registerInteractiveExplorationRun()
        recordCommand(
            description: normalized > 0 ? "Restore Far-Side Bulge" : "Invert Far-Side Polarity",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：调节地球自转摩擦引起的潮汐隆起超前连线角（标称 `2.1°`，`0°` 表现 1:1 潮汐锁定零扭矩）。
    /// 【边界条件】：钳制至 `[0.0, 15.0]` 度。
    /// 【副作用说明】：重算 MacDonald 制动扭矩与月球每年退行速率。
    public func setTidalBulgeLeadAngle(_ leadDeg: Double) {
        let clamped = min(15.0, max(0.0, leadDeg))
        guard abs(clamped - tidalBulgeLeadAngleDeg) > 0.05 else { return }
        let before = captureMemento()
        tidalBulgeLeadAngleDeg = clamped
        tidalLockingAnalysis = facade.analyzeTidalLockingTorque(
            bulgeLeadAngleDeg: clamped,
            moonDistanceKm: eclipseMoonDistanceKm
        )
        registerInteractiveExplorationRun(coalesceKey: "celestial.tidalLead")
        recordCommand(
            description: String(format: "Tidal Lead %.1f°", clamped),
            coalesceKey: "celestial.tidalLead",
            before: before,
            after: captureMemento()
        )
    }

    // MARK: - 4. 行星视逆行与全 10 类天球故障验尸控制

    /// 【业务意图】：切换日心/地心逆行实验室追踪的太阳系行星（水星、金星、火星、木星、土星）。
    /// 【边界条件】：仅接受目录内非地球大行星键；自动将时间游标定位至首个完整逆行环中点附近以即刻展示 S 环效果。
    /// 【副作用说明】：重算连续多圈逆行轨迹并录入撤销历史。
    public func selectRetrogradePlanet(_ planetID: String) {
        let key = planetID.lowercased()
        guard key != "earth",
              facade.planetaryModel(id: key) != nil,
              retrogradePlanetID != key else {
            return
        }
        stopRetrogradePlayback()
        let before = captureMemento()
        retrogradePlanetID = key
        recomputeRetrogradeSnapshot()
        if let firstLoop = retrogradeTrail?.retrogradeLoops.first,
           let startJD = retrogradeTrail?.startJulianDate {
            retrogradeDayOffset = max(0.0, firstLoop.midpointJulianDate - startJD)
        } else {
            retrogradeDayOffset = 0.0
        }
        registerInteractiveExplorationRun()
        recordCommand(
            description: "Track \(key.capitalized) Retrograde",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：调节地球日心公转相对角速率比例（正常 `1.0`，降速至 `0.25` 将导致地球无法超车火星而消除逆行环，对应 `CEL-FAULT-08`）。
    /// 【边界条件】：钳制在 `[0.15, 1.80]`。
    /// 【副作用说明】：重算火星/行星逆行轨迹与留点事件。
    public func setRetrogradeEarthSpeedScale(_ scale: Double) {
        let clamped = min(1.80, max(0.15, scale))
        guard abs(clamped - retrogradeEarthSpeedScale) > 1e-3 else { return }
        let before = captureMemento()
        retrogradeEarthSpeedScale = clamped
        activeFaultOverrides[CelestialFaultParameterKey.earthOrbitalSpeedScale.rawValue] = clamped
        recomputeRetrogradeSnapshot()
        registerInteractiveExplorationRun(coalesceKey: "celestial.earthSpeed")
        recordCommand(
            description: String(format: "Earth Orbit Speed %.2fx", clamped),
            coalesceKey: "celestial.earthSpeed",
            before: before,
            after: captureMemento()
        )
    }

    /// 【业务意图】：将逆行时间游标一键跳转至检测到的第一个冲日/下合逆行环中点时刻。
    /// 【边界条件】：若当前减速故障导致无逆行环则安全定位至轨程中段。
    /// 【副作用说明】：更新 `retrogradeDayOffset`。
    public func jumpToFirstRetrogradeLoop() {
        guard let trail = retrogradeTrail else { return }
        if let firstLoop = trail.retrogradeLoops.first {
            retrogradeDayOffset = max(0.0, min(trail.spanDays, firstLoop.midpointJulianDate - trail.startJulianDate))
        } else {
            retrogradeDayOffset = trail.spanDays * 0.5
        }
        registerInteractiveExplorationRun()
    }

    /// 【业务意图】：启停日心双轨超车与地心视线投射连续动画循环。
    /// 【边界条件】：无 `try?`，显式 `do/catch` 处理取消唤醒；到达轨迹终点时平滑循环回起点。
    /// 【副作用说明】：驱动 `retrogradeDayOffset` 周期更新。
    public func toggleRetrogradePlayback() {
        if isPlayingRetrograde {
            stopRetrogradePlayback()
            return
        }
        isPlayingRetrograde = true
        retrogradePlaybackTask = Task { [weak self] in
            while let self, self.isPlayingRetrograde, !Task.isCancelled {
                do {
                    try await Task.sleep(for: .milliseconds(45))
                } catch {
                    break
                }
                guard self.isPlayingRetrograde, !Task.isCancelled else { break }
                let maxSpan = max(60.0, self.retrogradeTrail?.spanDays ?? 780.0)
                var next = self.retrogradeDayOffset + maxSpan * 0.0055
                if next > maxSpan {
                    next = 0.0
                }
                self.retrogradeDayOffset = next
            }
        }
    }

    /// 【业务意图】：从 `CelestialFaultPresets` 注入指定故障场景（覆盖全部 `CEL-FAULT-01` ~ `CEL-FAULT-10`），运行全套天球物理求解器生成反常对比快照并同步工作台视图参数。
    /// 【边界条件】：未知场景编号安全忽略；同时同步对应的直觉观察实验室界面开关以让异常在画布上肉眼可见。
    /// 【副作用说明】：修改工作台物理参数、生成 `corruptedSimulation` 并录入撤销历史栈。
    public func injectFaultScenario(id scenarioID: String, autoSwitchLabMode: Bool = false) {
        guard let applied = facade.applyFaultPresetWithOverrides(scenarioID: scenarioID, to: rig) else {
            return
        }
        let before = captureMemento()
        activeFaultScenarioID = applied.scenario.id
        activeFaultOverrides = applied.overrideParameters
        faultDiagnosisResult = nil
        manualFaultRepairValue = applied.scenario.corruptedValue

        // 将工作台直观参数与被破坏物理量完全同步，让故障信标和图形畸变立刻呈现在画布上
        rig = applied.rig
        syncLocalStateFromFaultOverrides(applied)

        if autoSwitchLabMode {
            activeMode = CelestialFaultLessonBridge.preferredLabMode(for: applied.scenario)
        }

        corruptedSimulation = facade.simulateAppliedFault(applied)
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: true)
        let after = captureMemento()
        recordCommand(
            description: "Inject Fault: \(applied.scenario.id)",
            coalesceKey: nil,
            before: before,
            after: after
        )
        statusBannerMessage = "Fault injected (\(applied.scenario.id)): \(applied.scenario.title)."
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：一键清除当前活跃注入的故障并恢复全部标称地球天文物理常数。
    /// 【边界条件】：若当前无活跃故障也安全重置涉故障物理覆写项至标称值。
    /// 【副作用说明】：恢复标称黄赤交角/白道倾角/恒星时/折射/公转速度/潮汐极性并记录撤销节点。
    public func clearInjectedFault() {
        let before = captureMemento()
        resetAllFaultSensitiveParametersToNominal()
        activeFaultScenarioID = nil
        activeFaultOverrides = [:]
        corruptedSimulation = nil
        faultDiagnosisResult = nil
        manualFaultRepairValue = 0.0
        orbitalEccentricity = SolarOrbitalConstants.nominalEccentricity
        analemmaMode = .fullFigureEight
        analemmaIncludeObliquityInDeclination = true
        analemmaIncludeObliquityInEoT = true
        analemmaIncludeEccentricityInEoT = true
        analemmaLocalMeanHour = 12.0
        eclipseIsSolar = true
        eclipseUseParametricControls = false
        eclipseCenterSeparationDeg = 0.04
        eclipseMoonDistanceKm = LunarTidalConstants.meanMoonDistanceKm
        eclipseSunDistanceAU = 1.0
        lunarAscendingNodeOverrideDeg = nil
        tidalPhaseAngleDeg = 0.0
        tidalFarSidePolarity = 1.0
        tidalBulgeLeadAngleDeg = 2.1
        retrogradeEarthSpeedScale = 1.0
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: true)
        recordCommand(
            description: "Restore Nominal Physics",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
        statusBannerMessage = "All celestial parameters restored to nominal physics."
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：使用学习者在验尸台调整的修复候选值对当前故障场景调用 `facade.diagnoseFault` 验证是否回归标称容差。
    /// 【边界条件】：无活跃故障时安全返回；若验证通过则同步将修复后的标称物理值写回工作台并消隐告警信标。
    /// 【副作用说明】：更新 `faultDiagnosisResult`，通过后同步修复工作台参数。
    public func submitFaultRepair(value submittedValue: Double) {
        guard let scenarioID = activeFaultScenarioID else { return }
        manualFaultRepairValue = submittedValue
        guard let result = facade.diagnoseFault(scenarioID: scenarioID, submittedValue: submittedValue) else {
            return
        }
        faultDiagnosisResult = result
        if result.isResolved {
            finalizeResolvedFault(
                scenarioID: scenarioID,
                resolvedValue: submittedValue,
                bannerMessage: "Resolved \(scenarioID) within physical tolerance."
            )
        }
    }

    /// 【业务意图】：直接根据当前工作台活态参数和覆写字典检验故障是否已由实时滑块/开关手动修复。
    /// 【边界条件】：依赖 `facade.diagnoseFault(scenarioID:repairedRig:repairedOverrides:)` 精准判定，通过后以可撤销命令同步清理故障并刷新派生场景。
    /// 【副作用说明】：更新 `faultDiagnosisResult`，通过后录入撤销节点、清除故障态并重算派生仿真。
    public func diagnoseCurrentRigRepair() {
        guard let scenarioID = activeFaultScenarioID else { return }
        guard let result = facade.diagnoseFault(
            scenarioID: scenarioID,
            repairedRig: rig,
            repairedOverrides: activeFaultOverrides
        ) else {
            return
        }
        faultDiagnosisResult = result
        if result.isResolved {
            finalizeResolvedFault(
                scenarioID: scenarioID,
                resolvedValue: result.submittedValue,
                bannerMessage: "Live telemetry verified nominal for \(scenarioID)."
            )
        }
    }

    private func finalizeResolvedFault(
        scenarioID: String,
        resolvedValue: Double,
        bannerMessage: String
    ) {
        let before = captureMemento()
        manualFaultRepairValue = resolvedValue
        applyRepairedParameterValue(resolvedValue, forScenarioID: scenarioID)
        activeFaultScenarioID = nil
        corruptedSimulation = nil
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: true)
        recordCommand(
            description: "Resolve Fault \(scenarioID)",
            coalesceKey: nil,
            before: before,
            after: captureMemento()
        )
        statusBannerMessage = bannerMessage
        scheduleRigUpdatedNotification()
    }

    /// 【业务意图】：快捷恢复当前故障场景对应参数的精确物理标称值。
    /// 【边界条件】：无活跃故障时无操作。
    /// 【副作用说明】：调用 `submitFaultRepair(value:)` 完成恢复与审计。
    public func restoreNominalFaultValue() {
        guard let scenario = activeFaultScenario else { return }
        submitFaultRepair(value: scenario.nominalValue)
    }

    /// 【业务意图】：显式关闭画布底部临时展示的系统状态通知横幅。
    /// 【边界条件】：当前无消息时安全无副作用。
    /// 【副作用说明】：置空 `statusBannerMessage`。
    public func dismissStatusBanner() {
        statusBannerMessage = nil
    }

    // MARK: - 5. 统一命令撤销/重做操作

    /// 【业务意图】：通过 `CommandHistoryStack` 回退上一步参数、瞄准、投影或故障操作。
    /// 【边界条件】：栈空或执行异常时捕获错误展示友好提示，绝不使用 `try?`。
    /// 【副作用说明】：回滚工作台状态并同步更新所有曲线与场景。
    public func undo() async {
        guard commandStack.canUndo else { return }
        do {
            try await commandStack.undo()
            statusBannerMessage = "Undid last adjustment."
        } catch is CancellationError {
            return
        } catch {
            statusBannerMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：通过 `CommandHistoryStack` 重做被撤销的工作台操作。
    /// 【边界条件】：重做栈为空或回调失败时安全捕获错误信息。
    /// 【副作用说明】：前推工作台状态并刷新可视化。
    public func redo() async {
        guard commandStack.canRedo else { return }
        do {
            try await commandStack.redo()
            statusBannerMessage = "Redid adjustment."
        } catch is CancellationError {
            return
        } catch {
            statusBannerMessage = error.localizedDescription
        }
    }

    // MARK: - 内部种子路由、状态同步与高效率派生重算管线

    private func routeModeAndPresetDetails(
        preset: String,
        lessonID: String,
        params: [String: Double]
    ) {
        let upperID = lessonID.uppercased()
        if upperID.hasPrefix("SEA-")
            || preset.contains("season")
            || preset.contains("cosine")
            || preset.contains("daylight")
            || preset.contains("polar")
            || preset.contains("equation_of_time")
            || preset.contains("analemma") {
            activeMode = .seasonsAnalemma
            rig.showEclipticAndEquatorialGrid = true
            if preset.contains("equation_of_time") || preset.contains("analemma") || upperID == "SEA-05" || upperID == "SEA-06" {
                seasonsLens = .analemmaPlotter
                let oblWeight = params["obliquityAnalemmaWeight"] ?? 1.0
                analemmaIncludeObliquityInDeclination = true
                analemmaIncludeObliquityInEoT = oblWeight >= 0.5
                analemmaIncludeEccentricityInEoT = true
                analemmaMode = analemmaIncludeObliquityInEoT ? .fullFigureEight : .eccentricityOnlyTeardrop
            } else {
                seasonsLens = .terminatorAndCurves
            }
            return
        }

        if upperID.hasPrefix("LUN-")
            || preset.contains("lunar")
            || preset.contains("tidal")
            || preset.contains("spring_neap")
            || preset.contains("solar_total_vs_annular") {
            activeMode = .eclipseTides
            if let moonDist = params["moonDistanceKm"] {
                eclipseMoonDistanceKm = min(430_000.0, max(330_000.0, moonDist))
            }
            if let phase = params["lunarPhaseDeg"] ?? params["lunarElongationDeg"] {
                tidalPhaseAngleDeg = AngleHelper.wrapZeroTo360(phase)
            }
            if let sep = params["centerSeparationDeg"] ?? params["nodeSeparationDeg"] {
                eclipseCenterSeparationDeg = max(0.0, sep)
                eclipseUseParametricControls = true
            }
            if let ratio = params["lunarSpinToOrbitRatio"] {
                tidalBulgeLeadAngleDeg = ratio >= 0.5 ? 2.1 : 0.0
            }

            if preset.contains("dual_tidal") || preset.contains("spring_neap") || upperID == "LUN-02" || upperID == "LUN-03" {
                eclipseTidesLens = .tidalVectorRing
            } else if preset.contains("phases") || preset.contains("locking") || upperID == "LUN-01" || upperID == "LUN-06" {
                eclipseTidesLens = .lunarPhaseAndLocking
            } else {
                eclipseTidesLens = .shadowConesAndNodes
                eclipseIsSolar = true
            }
            return
        }

        if upperID == "SKY-03" || preset.contains("retrograde") || params["marsSemiMajorAxisAU"] != nil {
            activeMode = .retrogradeMotion
            retrogradeLens = .heliocentricSloop
            retrogradePlanetID = "mars"
            retrogradeEarthSpeedScale = 1.0
            return
        }

        // 默认或 SKY-01 / SKY-02 / SKY-04 / SKY-05 / SKY-06 归属 Sky Dome
        activeMode = .skyDome
        rig.showConstellationLines = true
        rig.showEclipticAndEquatorialGrid = true
        rig.showDeepSkyCatalog = true
        if upperID == "SKY-06" || preset.contains("refraction") {
            // 将日落或低地平目标调入近地平线仰角域，清晰观察折射与扁平太阳
            rig.skyAimAltitudeDeg = 8.0
        }
    }

    private func autoInspectTargetForLessonSeed(preset: String, lessonID: String) {
        let upperID = lessonID.uppercased()
        if upperID == "SKY-02" || preset.contains("polaris") {
            if let polaris = skyScene.stars.first(where: { $0.id == "HIP_11767" }) {
                inspectedTarget = .star(polaris)
            }
        } else if upperID == "SKY-06" || preset.contains("refraction") {
            inspectedTarget = .sun(skyScene.sun)
        } else if upperID == "SKY-01" || preset.contains("sidereal") {
            if let betelgeuse = skyScene.stars.first(where: { $0.id == "HIP_27989" }) {
                inspectedTarget = .star(betelgeuse)
            }
        } else if upperID == "SKY-03" || preset.contains("retrograde") {
            if let firstLoop = retrogradeTrail?.retrogradeLoops.first,
               let startJD = retrogradeTrail?.startJulianDate {
                retrogradeDayOffset = max(0.0, firstLoop.midpointJulianDate - startJD)
            }
        }
    }

    private func recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: Bool) {
        refreshSkyDomeSceneOnly()
        recomputeSeasonsAndAnalemmaSnapshots()
        recomputeEclipseAndTidesSnapshots(rescanUpcomingWindows: recomputeExpensiveLists)
        if recomputeExpensiveLists || retrogradeTrail == nil {
            recomputeRetrogradeSnapshot()
        }
        evaluateLessonVerification()
    }

    private func recomputeActiveModeSnapshots() {
        switch activeMode {
        case .skyDome:
            refreshSkyDomeSceneOnly()
        case .seasonsAnalemma:
            recomputeSeasonsAndAnalemmaSnapshots()
        case .eclipseTides:
            recomputeEclipseAndTidesSnapshots(rescanUpcomingWindows: upcomingEclipses.isEmpty)
        case .retrogradeMotion:
            if retrogradeTrail == nil {
                recomputeRetrogradeSnapshot()
            }
        }
        evaluateLessonVerification()
    }

    private func recomputeTimeDependentSnapshots() {
        refreshSkyDomeSceneOnly()
        instantaneousSolar = facade.computeInstantaneousSolarState(
            rig: rig,
            localMeanSolarHour: analemmaLocalMeanHour,
            orbitalEccentricity: orbitalEccentricity
        )
        dailySolarArc = facade.computeDailySolarArc(rig: rig)
        twilightBreakdown = facade.computeTwilightBreakdown(rig: rig)
        recomputeEclipseAndTidesSnapshots(rescanUpcomingWindows: false)
        evaluateLessonVerification()
    }

    private func refreshSkyDomeSceneOnly() {
        let cond = currentAtmosphericCondition
        let moonDistOverride = activeFaultOverrides[CelestialFaultParameterKey.moonDistanceKm.rawValue] ?? eclipseMoonDistanceKm
        let nodeOverride = activeFaultNodeOverrideDeg() ?? lunarAscendingNodeOverrideDeg
        skyScene = facade.projectSkyDome(
            rig: rig,
            atmosphericCondition: cond,
            siderealToSolarRateRatio: siderealToSolarRateRatio,
            moonDistanceOverrideKm: moonDistOverride,
            lunarAscendingNodeOverrideDeg: nodeOverride
        )
        horizonSolarFlatteningRatio = facade.horizonSolarFlatteningRatio(
            elevationMeters: rig.observerElevationMeters,
            refractionEnabled: atmosphericRefractionEnabled
        )
    }

    private func recomputeSeasonsAndAnalemmaSnapshots() {
        seasonalCurves = facade.computeSeasonalCurves(
            rig: rig,
            orbitalEccentricity: orbitalEccentricity,
            sampleCount: 365
        )
        insolationSummary = facade.computeInsolationSummary(
            rig: rig,
            orbitalEccentricity: orbitalEccentricity
        )
        instantaneousSolar = facade.computeInstantaneousSolarState(
            rig: rig,
            localMeanSolarHour: analemmaLocalMeanHour,
            orbitalEccentricity: orbitalEccentricity
        )
        let config = AnalemmaConfiguration(
            observerLatitudeDeg: rig.observerLatitudeDeg,
            observationLocalMeanHour: analemmaLocalMeanHour,
            axialObliquityDeg: rig.axialObliquityDeg,
            orbitalEccentricity: orbitalEccentricity,
            includeObliquityInDeclination: analemmaIncludeObliquityInDeclination,
            includeObliquityInEoT: analemmaIncludeObliquityInEoT,
            includeEccentricityInEoT: analemmaIncludeEccentricityInEoT,
            sampleCount: 73
        )
        analemmaAnalysis = facade.analyzeAnalemma(configuration: config)
        equationOfTimeHarmonicSeries = facade.sampleEquationOfTimeHarmonicSeries(
            axialObliquityDeg: rig.axialObliquityDeg,
            orbitalEccentricity: orbitalEccentricity,
            includeEccentricityTerm: analemmaIncludeEccentricityInEoT,
            includeObliquityTerm: analemmaIncludeObliquityInEoT
        )
        cardinalSeasons = facade.computeAstronomicalSeasons(orbitalEccentricity: orbitalEccentricity)
        dailySolarArc = facade.computeDailySolarArc(rig: rig)
        twilightBreakdown = facade.computeTwilightBreakdown(rig: rig)
        milankovitchComparison = facade.computeMilankovitchComparison(
            latitudeDeg: 65.0,
            obliquityDeg: rig.axialObliquityDeg,
            eccentricity: orbitalEccentricity
        )
    }

    private func recomputeEclipseAndTidesSnapshots(rescanUpcomingWindows: Bool = false) {
        let nodeOverride = activeFaultNodeOverrideDeg() ?? lunarAscendingNodeOverrideDeg
        lunarOrbit = facade.computeLunarOrbitSnapshot(
            rig: rig,
            ascendingNodeOverrideDeg: nodeOverride,
            moonDistanceOverrideKm: eclipseMoonDistanceKm
        )
        lunarOrbitRingKm = facade.sampleLunarOrbitRingPointsKm(
            rig: rig,
            ascendingNodeOverrideDeg: nodeOverride,
            segmentCount: 72
        )

        if let lockedLat = activeFaultOverrides[CelestialFaultParameterKey.lunarEclipticLatitudeDeg.rawValue] {
            eclipseSnapshot = facade.evaluateParametricEclipse(
                julianDate: rig.julianDate,
                isSolarEclipse: eclipseIsSolar,
                centerSeparationDeg: abs(lockedLat),
                moonDistanceKm: eclipseMoonDistanceKm,
                sunDistanceKm: eclipseSunDistanceAU * LunarTidalConstants.astronomicalUnitKm
            )
        } else if eclipseUseParametricControls {
            eclipseSnapshot = facade.evaluateParametricEclipse(
                julianDate: rig.julianDate,
                isSolarEclipse: eclipseIsSolar,
                centerSeparationDeg: eclipseCenterSeparationDeg,
                moonDistanceKm: eclipseMoonDistanceKm,
                sunDistanceKm: eclipseSunDistanceAU * LunarTidalConstants.astronomicalUnitKm
            )
        } else {
            eclipseSnapshot = facade.computeEclipseSnapshot(
                rig: rig,
                isSolarEclipse: eclipseIsSolar,
                ascendingNodeOverrideDeg: nodeOverride,
                moonDistanceOverrideKm: eclipseMoonDistanceKm
            )
        }

        eclipseDiagramMetrics = EclipseDiagramMetrics.compute(
            using: facade,
            snapshot: eclipseSnapshot,
            moonDistanceKm: eclipseMoonDistanceKm,
            sunDistanceAU: eclipseSunDistanceAU
        )

        if rescanUpcomingWindows || upcomingEclipses.isEmpty {
            upcomingEclipses = facade.scanUpcomingEclipses(
                startingJulianDate: rig.julianDate,
                searchSpanDays: 365.25,
                lunarOrbitInclinationDeg: rig.lunarOrbitInclinationDeg
            )
        }
        recomputeTidalFieldSnapshots()
    }

    private func recomputeTidalFieldSnapshots() {
        let (samples, summary) = facade.computeTidalVectorRing(
            lunarSolarPhaseAngleDeg: tidalPhaseAngleDeg,
            moonDistanceKm: eclipseMoonDistanceKm,
            sunDistanceAU: eclipseSunDistanceAU,
            sampleCount: 72,
            farSideDifferentialPolarity: tidalFarSidePolarity
        )
        tidalSamples = samples
        tidalSummary = summary
        tidalLockingAnalysis = facade.analyzeTidalLockingTorque(
            bulgeLeadAngleDeg: tidalBulgeLeadAngleDeg,
            moonDistanceKm: eclipseMoonDistanceKm
        )
    }

    private func recomputeRetrogradeSnapshot() {
        let spanDays: Double
        switch retrogradePlanetID {
        case "mercury": spanDays = 180.0
        case "venus": spanDays = 640.0
        case "mars": spanDays = 840.0
        default: spanDays = 460.0
        }
        retrogradeTrail = facade.solveRetrogradeTrail(
            planetID: retrogradePlanetID,
            startJulianDate: rig.julianDate,
            spanDays: spanDays,
            stepDays: 3.0,
            axialObliquityDeg: rig.axialObliquityDeg,
            earthOrbitalSpeedScale: retrogradeEarthSpeedScale
        )
        if let trail = retrogradeTrail {
            retrogradeDayOffset = min(trail.spanDays, max(0.0, retrogradeDayOffset))
        }
    }

    private func evaluateLessonVerification() {
        guard let lessonID = activeLessonID, let seed = activeLessonSeed else {
            lessonVerificationStatus = nil
            return
        }
        let context = CelestialVerificationContext(
            rig: rig,
            eclipseSnapshot: eclipseSnapshot,
            insolationSummary: insolationSummary,
            interactiveExplorationRuns: interactiveExplorationRuns
        )
        let result = facade.verifySimulationPredicate(seed.verificationKind, context: context)
        lessonVerificationStatus = CelestialLessonVerificationStatus(
            lessonID: lessonID,
            goalDescription: seed.verificationGoalDescription,
            verificationKind: seed.verificationKind,
            result: result
        )
    }

    private func registerInteractiveExplorationRun(coalesceKey: String? = nil) {
        if let coalesceKey {
            let now = clock.now
            if lastInteractiveExplorationKey == coalesceKey,
               let last = lastInteractiveExplorationTimestamp,
               now.timeIntervalSince(last) < 0.45 {
                evaluateLessonVerification()
                return
            }
            lastInteractiveExplorationKey = coalesceKey
            lastInteractiveExplorationTimestamp = now
        }
        interactiveExplorationRuns += 1
        evaluateLessonVerification()
    }

    private func refreshSearchHits() {
        searchHits = facade.searchObservatoryTargets(query: searchQuery)
    }

    private func activeFaultNodeOverrideDeg() -> Double? {
        guard let latOverride = activeFaultOverrides[CelestialFaultParameterKey.lunarEclipticLatitudeDeg.rawValue] else {
            return nil
        }
        if let explicitNode = lunarAscendingNodeOverrideDeg {
            return explicitNode
        }
        return facade.ascendingNodeOverrideForTargetLatitudeDeg(latOverride, rig: rig)
    }

    private func syncLocalStateFromFaultOverrides(_ applied: AppliedCelestialFault) {
        let overrides = applied.overrideParameters
        if applied.scenario.brokenParameterKey == CelestialFaultParameterKey.lunarOrbitInclinationDeg.rawValue {
            eclipseUseParametricControls = false
        }
        if let pol = overrides[CelestialFaultParameterKey.farSideDifferentialPolarity.rawValue] {
            tidalFarSidePolarity = pol
            eclipseTidesLens = .tidalVectorRing
        }
        if let analemmaEoT = overrides[CelestialFaultParameterKey.analemmaObliquityEoTEnabled.rawValue] {
            analemmaIncludeObliquityInEoT = analemmaEoT >= 0.5
            syncAnalemmaModeFromComponentFlags()
        }
        if let sidRate = overrides[CelestialFaultParameterKey.siderealToSolarRateRatio.rawValue] {
            siderealToSolarRateRatio = sidRate
        }
        if let moonDist = overrides[CelestialFaultParameterKey.moonDistanceKm.rawValue] {
            eclipseMoonDistanceKm = moonDist
            eclipseCenterSeparationDeg = 0.0
            eclipseUseParametricControls = true
            eclipseIsSolar = true
        }
        if let lockedLat = overrides[CelestialFaultParameterKey.lunarEclipticLatitudeDeg.rawValue] {
            eclipseCenterSeparationDeg = min(5.5, abs(lockedLat))
            eclipseUseParametricControls = false
            eclipseIsSolar = true
            lunarAscendingNodeOverrideDeg = nil
        }
        if let refEnabled = overrides[CelestialFaultParameterKey.atmosphericRefractionEnabled.rawValue] {
            atmosphericRefractionEnabled = refEnabled >= 0.5
        }
        if let earthScale = overrides[CelestialFaultParameterKey.earthOrbitalSpeedScale.rawValue] {
            retrogradeEarthSpeedScale = earthScale
            retrogradePlanetID = "mars"
        }
    }

    private func resetAllFaultSensitiveParametersToNominal() {
        rig.axialObliquityDeg = SolarOrbitalConstants.nominalObliquityDeg
        rig.lunarOrbitInclinationDeg = LunarTidalConstants.nominalLunarInclinationDeg
        orbitalEccentricity = SolarOrbitalConstants.nominalEccentricity
        analemmaIncludeObliquityInDeclination = true
        analemmaIncludeObliquityInEoT = true
        analemmaIncludeEccentricityInEoT = true
        analemmaMode = .fullFigureEight
        tidalFarSidePolarity = 1.0
        siderealToSolarRateRatio = facade.nominalSiderealToSolarRateRatio
        eclipseMoonDistanceKm = LunarTidalConstants.meanMoonDistanceKm
        atmosphericRefractionEnabled = true
        retrogradeEarthSpeedScale = 1.0
        lunarAscendingNodeOverrideDeg = nil
    }

    private func applyRepairedParameterValue(_ value: Double, forScenarioID scenarioID: String) {
        guard let scenario = facade.faultScenario(id: scenarioID),
              let key = CelestialFaultParameterKey(rawValue: scenario.brokenParameterKey) else {
            return
        }
        switch key {
        case .axialObliquityDeg:
            rig.axialObliquityDeg = min(89.9, max(0.0, value))
        case .lunarOrbitInclinationDeg:
            rig.lunarOrbitInclinationDeg = min(45.0, max(0.0, value))
        case .farSideDifferentialPolarity:
            tidalFarSidePolarity = value >= 0.0 ? 1.0 : -1.0
        case .analemmaObliquityEoTEnabled:
            analemmaIncludeObliquityInEoT = value >= 0.5
            syncAnalemmaModeFromComponentFlags()
        case .siderealToSolarRateRatio:
            siderealToSolarRateRatio = max(0.5, value)
        case .moonDistanceKm:
            eclipseMoonDistanceKm = min(430_000.0, max(330_000.0, value))
        case .atmosphericRefractionEnabled:
            atmosphericRefractionEnabled = value >= 0.5
        case .earthOrbitalSpeedScale:
            retrogradeEarthSpeedScale = max(0.1, value)
        case .lunarEclipticLatitudeDeg:
            lunarAscendingNodeOverrideDeg = facade.ascendingNodeOverrideForTargetLatitudeDeg(value, rig: rig)
            eclipseCenterSeparationDeg = abs(value)
            eclipseUseParametricControls = true
        }
        activeFaultOverrides.removeValue(forKey: key.rawValue)
    }

    private func syncAnalemmaModeFromComponentFlags() {
        if !analemmaIncludeObliquityInDeclination {
            analemmaMode = .horizontalEquatorialArc
        } else if !analemmaIncludeObliquityInEoT && !analemmaIncludeEccentricityInEoT {
            analemmaMode = .declinationOnlyVerticalLine
        } else if !analemmaIncludeObliquityInEoT && analemmaIncludeEccentricityInEoT {
            analemmaMode = .eccentricityOnlyTeardrop
        } else if analemmaIncludeObliquityInEoT && !analemmaIncludeEccentricityInEoT {
            analemmaMode = .obliquityOnlySymmetricEight
        } else {
            analemmaMode = .fullFigureEight
        }
    }

    private func julianDateMatching(dayOfYear: Double) -> Double {
        let baseJD = AstronomicalConstants.j2000JulianDate + 26.0 * SolarOrbitalConstants.tropicalYearDays - 0.5
        return baseJD + (dayOfYear - 1.0)
    }

    private func captureMemento() -> CelestialLabSnapshotMemento {
        CelestialLabSnapshotMemento(
            activeMode: activeMode,
            rig: rig,
            orbitalEccentricity: orbitalEccentricity,
            analemmaMode: analemmaMode,
            analemmaIncludeObliquityInDeclination: analemmaIncludeObliquityInDeclination,
            analemmaIncludeObliquityInEoT: analemmaIncludeObliquityInEoT,
            analemmaIncludeEccentricityInEoT: analemmaIncludeEccentricityInEoT,
            analemmaLocalMeanHour: analemmaLocalMeanHour,
            eclipseIsSolar: eclipseIsSolar,
            eclipseUseParametricControls: eclipseUseParametricControls,
            eclipseCenterSeparationDeg: eclipseCenterSeparationDeg,
            eclipseMoonDistanceKm: eclipseMoonDistanceKm,
            eclipseSunDistanceAU: eclipseSunDistanceAU,
            lunarAscendingNodeOverrideDeg: lunarAscendingNodeOverrideDeg,
            tidalPhaseAngleDeg: tidalPhaseAngleDeg,
            tidalFarSidePolarity: tidalFarSidePolarity,
            tidalBulgeLeadAngleDeg: tidalBulgeLeadAngleDeg,
            retrogradePlanetID: retrogradePlanetID,
            retrogradeEarthSpeedScale: retrogradeEarthSpeedScale,
            siderealToSolarRateRatio: siderealToSolarRateRatio,
            atmosphericRefractionEnabled: atmosphericRefractionEnabled,
            atmosphericTemperatureCelsius: atmosphericTemperatureCelsius,
            atmosphericPressureHPa: atmosphericPressureHPa,
            activeFaultScenarioID: activeFaultScenarioID,
            activeFaultOverrides: activeFaultOverrides
        )
    }

    private func restoreMemento(_ memento: CelestialLabSnapshotMemento) {
        stopAllAnimations()
        activeMode = memento.activeMode
        rig = memento.rig
        orbitalEccentricity = memento.orbitalEccentricity
        analemmaMode = memento.analemmaMode
        analemmaIncludeObliquityInDeclination = memento.analemmaIncludeObliquityInDeclination
        analemmaIncludeObliquityInEoT = memento.analemmaIncludeObliquityInEoT
        analemmaIncludeEccentricityInEoT = memento.analemmaIncludeEccentricityInEoT
        analemmaLocalMeanHour = memento.analemmaLocalMeanHour
        eclipseIsSolar = memento.eclipseIsSolar
        eclipseUseParametricControls = memento.eclipseUseParametricControls
        eclipseCenterSeparationDeg = memento.eclipseCenterSeparationDeg
        eclipseMoonDistanceKm = memento.eclipseMoonDistanceKm
        eclipseSunDistanceAU = memento.eclipseSunDistanceAU
        lunarAscendingNodeOverrideDeg = memento.lunarAscendingNodeOverrideDeg
        tidalPhaseAngleDeg = memento.tidalPhaseAngleDeg
        tidalFarSidePolarity = memento.tidalFarSidePolarity
        tidalBulgeLeadAngleDeg = memento.tidalBulgeLeadAngleDeg
        retrogradePlanetID = memento.retrogradePlanetID
        retrogradeEarthSpeedScale = memento.retrogradeEarthSpeedScale
        siderealToSolarRateRatio = memento.siderealToSolarRateRatio
        atmosphericRefractionEnabled = memento.atmosphericRefractionEnabled
        atmosphericTemperatureCelsius = memento.atmosphericTemperatureCelsius
        atmosphericPressureHPa = memento.atmosphericPressureHPa
        activeFaultScenarioID = memento.activeFaultScenarioID
        activeFaultOverrides = memento.activeFaultOverrides
        faultDiagnosisResult = nil
        if let scenarioID = activeFaultScenarioID,
           let scenario = facade.faultScenario(id: scenarioID) {
            manualFaultRepairValue = activeFaultOverrides[scenario.brokenParameterKey] ?? scenario.corruptedValue
            let restoredApplied = AppliedCelestialFault(
                rig: rig,
                overrideParameters: activeFaultOverrides,
                scenario: scenario
            )
            corruptedSimulation = facade.simulateAppliedFault(restoredApplied)
        } else {
            manualFaultRepairValue = 0.0
            corruptedSimulation = nil
        }
        recomputeAllDerivedSimulationSnapshots(recomputeExpensiveLists: true)
    }

    private func recordCommand(
        description: String,
        coalesceKey: String?,
        before: CelestialLabSnapshotMemento,
        after: CelestialLabSnapshotMemento
    ) {
        guard before != after else { return }
        let command = ValueSnapshotCommand<CelestialLabSnapshotMemento>(
            commandDescription: description,
            domainTag: "celestial",
            coalesceKey: coalesceKey,
            beforeState: before,
            afterState: after,
            apply: { [weak self] targetState in
                await self?.applyRestoredStateFromCommand(targetState)
            }
        )
        commandStack.recordCommitted(command)
    }

    private func applyRestoredStateFromCommand(_ targetState: CelestialLabSnapshotMemento) async {
        restoreMemento(targetState)
    }

    /// 【业务意图】：停止全部星空时间流动、行星逆行播放循环以及挂起的瞬态事件广播任务。
    /// 【边界条件】：幂等安全，可在视图离开前台或重置状态时安全重复调用。
    /// 【副作用说明】：置位播放布尔标志为 `false` 并取消未完成后台 `Task`。
    public func stopAllAnimations() {
        stopSkyPlayback()
        stopRetrogradePlayback()
        rigNotificationTask?.cancel()
        rigNotificationTask = nil
        eclipseNotificationTask?.cancel()
        eclipseNotificationTask = nil
    }

    private func stopSkyPlayback() {
        isPlayingSkyTime = false
        playbackTask?.cancel()
        playbackTask = nil
    }

    private func stopRetrogradePlayback() {
        isPlayingRetrograde = false
        retrogradePlaybackTask?.cancel()
        retrogradePlaybackTask = nil
    }

    private func scheduleRigUpdatedNotification() {
        rigNotificationTask?.cancel()
        let currentRig = rig
        rigNotificationTask = Task { [weak self] in
            guard let self, !Task.isCancelled else { return }
            await self.facade.notifyRigUpdated(rig: currentRig)
        }
    }

    private func scheduleEclipseDetectedNotification() {
        eclipseNotificationTask?.cancel()
        let currentSnapshot = eclipseSnapshot
        eclipseNotificationTask = Task { [weak self] in
            guard let self, !Task.isCancelled else { return }
            await self.facade.notifyEclipseDetected(snapshot: currentSnapshot)
        }
    }

    /// 【业务意图】：经由领域门面返回 25,772 年岁差周期历史北极星锚点目录，供天球目录视图无硬编码渲染。
    /// 【边界条件】：只读目录。
    /// 【副作用说明】：无副作用。
    public func historicalPoleStarAnchors() -> [PrecessionPoleStarAnchor] {
        facade.historicalPoleStarAnchors()
    }

    /// 【业务意图】：经由领域门面将 J2000 赤道坐标投影至以北黄极为圆心的归一化岁差平面坐标。
    /// 【边界条件】：径向角距以标称黄赤交角归一化。
    /// 【副作用说明】：纯函数代理，无副作用。
    public func projectPrecessionNormalizedPoint(raHours: Double, decDeg: Double) -> Vector2D {
        facade.projectToEclipticPrecessionPlane(raHours: raHours, decDeg: decDeg)
    }
}
