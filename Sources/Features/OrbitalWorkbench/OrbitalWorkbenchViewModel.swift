import CoreGraphics
import Foundation
import Observation

/// 【职责说明】：作为轨道与航天动力学实验台的唯一 `@Observable @MainActor` 视图模型，协调实时仿真、手势参数编辑、命令撤销/重做、积分器对比基准、火箭分级分析、CR3BP 拉格朗日叠加层及故障验尸状态流。
/// 【设计模式】：MVVM 展示协调器 + 外观消费者 + 命令调用协调（Facade Consumer & Command Coordinator）。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与依赖倒置原则(DIP)，所有物理求解、感官触发与持久化严格委托 `OrbitalSimulationFacade` 与 `CommandHistoryStack`。
@Observable
@MainActor
public final class OrbitalWorkbenchViewModel {
    // MARK: - Injected Dependencies

    @ObservationIgnored private let facade: OrbitalSimulationFacade
    /// 对外暴露只读命令栈引用以便工具栏观察 `canUndo` / `canRedo` 与操作审计描述。
    public let commandStack: CommandHistoryStack
    @ObservationIgnored private let clock: any ClockProtocol
    @ObservationIgnored private var playbackTask: Task<Void, Never>?
    @ObservationIgnored private var persistenceTask: Task<Void, Never>?
    @ObservationIgnored private var bodySelectionTask: Task<Void, Never>?
    @ObservationIgnored private var lessonVerifyTask: Task<Void, Never>?
    @ObservationIgnored private var faultVerifyTask: Task<Void, Never>?
    @ObservationIgnored private var historyCommandTask: Task<Void, Never>?
    @ObservationIgnored private var faultStartedAt: Date?

    // MARK: - Core Persistent & Simulation State

    /// 当前正在编辑与持久化的工作台控制快照。
    public private(set) var workbenchState: OrbitalWorkbenchState
    /// 当前选中内置任务预设唯一标识（用户自由编辑时保留最近基础预设 ID）。
    public private(set) var selectedPresetID: String
    /// 当前任务预设分类过滤条件（`nil` 代表显示全部 12 项任务）。
    public var selectedPresetCategory: MissionPresetCategory?
    /// 当前正在编辑的变轨节点索引（0 基）。
    public private(set) var selectedBurnNodeIndex: Int = 0
    /// 完整轨道仿真输出结果（包含轨迹、末端根数、守恒漂移、能谱、面积扇区与火箭预算）。
    public private(set) var simulationResult: OrbitalSimulationResult?
    /// 轨迹初始未变轨参考圆锥曲线点列（用于虚线对比参考轨道）。
    public private(set) var referenceConicPoints: [OrbitalConicPoint] = []
    /// 当前时间游标插值得到的实时遥测快照。
    public private(set) var currentTelemetry: OrbitalTelemetrySnapshot?
    /// 当前时间游标位置对应的速度正交分解明细。
    public private(set) var currentVelocityDecomposition: OrbitalVelocityDecomposition?
    /// 霍曼转移 vs 双椭圆转移 vs 奥伯特深井点火解析对比模型。
    public private(set) var maneuverComparison: OrbitalManeuverComparisonModel?
    /// 四个积分器在当前任务初值下的长时守恒对比报告。
    public private(set) var integratorBenchmarkReport: IntegratorBenchmarkReport?
    /// 当前大气阻力摄动配置（默认由选中预设或用户显式切换决定）。
    public private(set) var activePerturbationModel: OrbitalPerturbationModel = .pureTwoBody
    /// 当前近地圆轨长期大气衰变寿命预测报表（仅绕地轨道非空）。
    public private(set) var orbitalDecayReport: OrbitalDecayLifetimeReport?
    /// 潮汐洛希极限互动分析所用的伴星密度（$\mathrm{g/cm^3}$，默认 `1.0` 水冰卫星）。
    public var rocheSatelliteDensityGPerCm3: Double = 1.0
    /// 洛希区带评估快照（对应 `ORB-06` 课程）。
    public private(set) var rocheBalanceSnapshot: OrbitalRocheBalanceSnapshot?
    /// 多载荷扫描敏感度曲线点列（用于火箭方程指数曲线绘制）。
    public private(set) var payloadSensitivityCurve: [PayloadSensitivityPoint] = []
    /// 黄金分割优化求得的最优两级火箭分配对照（供展示两级减重对比）。
    public private(set) var optimalTwoStageComparison: OptimalTwoStageDesign?

    // MARK: - Cached Astro Lab Evaluation State (SRP / LoD Offloaded from Views)

    /// 同轨调相交会目标超前角（度，`+` 前方 / `-` 后方）。
    public private(set) var phasingLeadAngleDeg: Double = 24.0
    /// 同轨调相追赶圈数（`1...4`）。
    public private(set) var phasingLapsCount: Int = 1
    /// 缓存的同轨调相交会解析方案。
    public private(set) var cachedPhasingPlan: PhasingRendezvousPlan?
    /// 同轨调相解析失败的英文说明。
    public private(set) var phasingLabErrorMessage: String?

    /// 兰伯特求解器出发轨道半径（km）。
    public private(set) var lambertInitialRadiusKm: Double = 6_778.0
    /// 兰伯特求解器目标轨道半径（km）。
    public private(set) var lambertTargetRadiusKm: Double = 14_500.0
    /// 兰伯特转移扫掠相位角（度）。
    public private(set) var lambertPhaseAngleDeg: Double = 128.0
    /// 兰伯特固定飞行时间（分钟）。
    public private(set) var lambertTimeOfFlightMinutes: Double = 115.0
    /// 兰伯特转移旋向是否逆行。
    public private(set) var lambertIsRetrograde: Bool = false
    /// 缓存的兰伯特两点边值转移几何与矢量解快照。
    public private(set) var cachedLambertEvaluation: LambertEvaluatedModel?
    /// 缓存的 26 步兰伯特飞行时间扫频能耗曲线点列。
    public private(set) var cachedLambertSweepSamples: [LambertSweepPoint] = []

    /// 行星际发射窗口目标行星 ID。
    public private(set) var selectedTargetPlanetID: String = "mars"
    /// 地球停泊轨道出发高度（km）。
    public private(set) var departureParkingAltKm: Double = 250.0
    /// 缓存的行星际发射窗口方案。
    public private(set) var cachedInterplanetaryWindow: InterplanetaryLaunchWindow?
    /// 行星际窗口求解错误摘要。
    public private(set) var interplanetaryWindowError: String?

    /// 引力弹弓飞越目标行星 ID。
    public private(set) var selectedFlybyPlanetID: String = "jupiter"
    /// 引力弹弓飞越近拱点半径倍率（单位：$R_p$）。
    public private(set) var flybyPeriapsisScale: Double = 4.0
    /// 引力弹弓偏转侧（尾随加速 vs 前导减速）。
    public private(set) var assistSide: GravityAssistSide = .trailingAccelerate
    /// 缓存的引力弹弓偏转与日心加速评估结果。
    public private(set) var cachedGravityAssistResult: GravityAssistResult?
    /// 引力弹弓求解错误摘要。
    public private(set) var gravityAssistError: String?

    /// 双椭圆转移中间远拱点放大倍率（$\times r_2$）。
    public private(set) var intermediateApoapsisMultiplier: Double = 2.0
    /// 缓存的双椭圆 vs 霍曼 11.94 倍率盈亏扫描样本。
    public private(set) var cachedBiEllipticSweep: [BiEllipticBreakevenPoint] = []
    /// 双椭圆曲线扫描错误摘要。
    public private(set) var biEllipticSweepError: String?

    /// 联合倾角变面优化的目标倾角变化量（度）。
    public private(set) var targetPlaneChangeDeg: Double = 28.5
    /// 缓存的联合转移与变面最优拆分策略。
    public private(set) var cachedPlaneChangeOptimization: CombinedPlaneChangeOptimization?
    /// 联合倾角优化错误摘要。
    public private(set) var planeChangeError: String?

    /// 奥伯特深井点火曲线测试脉冲（m/s）。
    public private(set) var oberthBurnDeltaV: Double = 1_500.0
    /// 缓存的奥伯特高度敏感度曲线采样。
    public private(set) var cachedOberthCurveSamples: [OberthAltitudeSample] = []

    // MARK: - Visual Overlays & Camera Controls

    /// 是否在画布上显示 CR3BP 三体拉格朗日等势线及 L1..L5 平衡点。
    public private(set) var showLagrangeOverlay: Bool = false
    /// 是否在画布上显示开普勒第二定律等时间面积对比扇区。
    public private(set) var showEqualAreaWedges: Bool = false
    /// 当前选中的三体拉格朗日系统规格（默认地月系统）。
    public private(set) var selectedLagrangeSystem: LagrangeSystemSpec = .earthMoon
    /// 预计算并缓存的拉格朗日等高线与平衡点覆盖模型。
    public private(set) var lagrangeOverlayModel: OrbitalLagrangeOverlayModel?
    /// 画布相机追踪聚焦模式。
    public var cameraFocusMode: OrbitalCameraFocusMode = .fitTrajectory
    /// 画布用户交互缩放倍率（`0.25 ... 12.0`）。
    public var canvasZoomScale: Double = 1.0
    /// 画布用户交互平移偏移量（屏幕点数）。
    public var canvasPanOffset: CGSize = .zero
    /// 时间游标回放播放状态。
    public private(set) var isPlaying: Bool = false
    /// 时间游标回放速度倍率。
    public private(set) var playbackSpeed: OrbitalPlaybackSpeed = .normal

    // MARK: - Adaptive Chrome & Inspector Presentation State

    /// 紧凑设备（iPhone）底部检视抽屉当前展开档位。
    public var compactDrawerDetent: WorkbenchInspectorDetent = .half
    /// 检视器当前激活的四大专业页签。
    public var activeInspectorTab: OrbitalWorkbenchInspectorTab = .maneuver
    /// 是否弹出全屏 Break-It 故障验尸专题弹窗。
    public var isFaultAutopsySheetPresented: Bool = false
    /// 是否展开四积分器详细对比矩阵面板。
    public var isBenchmarkExpanded: Bool = false
    /// 是否处于初次异步载入中。
    public private(set) var isLoading: Bool = false
    /// 最近一次物理计算或命令执行的可恢复英文错误提示。
    public private(set) var lastErrorMessage: String?

    // MARK: - Feynman Lesson Link & Verification State

    /// 若从费曼工作室或总图跳转而来，记录关联课程 ID（如 `"ORB-02"`）。
    public private(set) var activeLessonID: String?
    /// 若从费曼课程跳转而来，记录原始仿真任务种子与验收谓词。
    public private(set) var activeLessonSeed: LessonSimulationSeed?
    /// 最新一次针对关联课程验证谓词的实时评测结果。
    public private(set) var verificationResult: SimulationVerificationResult?
    /// 自载入当前工作台或课程后学习者完成的有效参数探索次数。
    public private(set) var explorationRunCount: Int = 0

    // MARK: - Fault Autopsy State

    /// 当前选定或已注入的轨道故障场景对象。
    public private(set) var activeFaultScenario: OrbitalFaultScenario?
    /// 故障模式下重演生成的“健康基线 vs 故障异常”双轨迹采样点。
    public private(set) var faultNominalSamples: [OrbitalTrajectorySample] = []
    /// 故障模式下被篡改参数积分生成的异常轨迹采样点。
    public private(set) var faultCorruptedSamples: [OrbitalTrajectorySample] = []
    /// 双轨迹差异对比英文摘要。
    public private(set) var faultDiscrepancySummary: String?
    /// 学习者在故障验尸面板当前选中的诊断假说索引。
    public var selectedFaultOptionIndex: Int?
    /// 学习者输入或微调的故障修复数值参数（可选）。
    public var proposedFaultCorrectionValue: Double?
    /// 故障排障提交后的综合评估结论。
    public private(set) var faultDiagnosticEvaluation: FaultDiagnosticEvaluation?
    /// 当前故障场景累计尝试提交次数。
    public private(set) var faultAttemptCount: Int = 0

    // MARK: - Initialization

    /// 【业务意图】：通过轨道外观服务、命令历史栈与可替换时钟构建轨道工作台视图模型，并在内存内立即初始化可用默认基准轨迹防止首帧空屏。
    /// 【边界条件】：遵循严格依赖注入，不在构造阶段启动重型磁盘 I/O（延迟至 `loadInitialState()`）。
    /// 【副作用说明】：在内存中同步计算初始 ISS 默认轨道状态。
    public init(
        facade: OrbitalSimulationFacade,
        commandStack: CommandHistoryStack,
        clock: any ClockProtocol = SystemClock()
    ) {
        self.facade = facade
        self.commandStack = commandStack
        self.clock = clock

        let defaultDescriptor = facade.availableMissionPresets().first(where: { $0.id == "iss_leo" })
            ?? MissionCatalogPresets.issLowEarthOrbit
        self.selectedPresetID = defaultDescriptor.id
        self.activePerturbationModel = defaultDescriptor.recommendedPerturbation
        self.workbenchState = OrbitalWorkbenchState(
            selectedBodyID: defaultDescriptor.profile.centralBodyID,
            missionProfile: defaultDescriptor.profile,
            scrubberFraction: 0.25,
            showVelocityVectors: true,
            showApsisCalipers: true,
            showEnergyDiagnostics: false,
            activeFaultID: nil
        )
        recomputeAllSimulationArtifacts(preserveBenchmark: false)
        recomputeStaticAstroLabCaches()
    }

    // MARK: - Computed Convenience Properties

    /// 供界面显示与选择器使用的全部十二项内置航天任务预设目录。
    public var allMissionPresets: [MissionPresetDescriptor] {
        facade.availableMissionPresets()
    }

    /// 透传标准近地圆轨入轨基准速率需求（$\mathrm{m/s}$），供推进抽屉绘制需求阈值线。
    public var nominalLeoAscentDeltaVRequirement: Double {
        facade.nominalLeoAscentDeltaVRequirement
    }

    /// 经过当前分类过滤器筛选的任务预设列表。
    public var filteredMissionPresets: [MissionPresetDescriptor] {
        guard let category = selectedPresetCategory else {
            return allMissionPresets
        }
        return allMissionPresets.filter { $0.category == category }
    }

    /// 当前任务档案中选中的机动节点（若尚无节点则返回安全默认占位零脉冲节点）。
    public var activeBurnNode: ManeuverBurnNode {
        let nodes = workbenchState.missionProfile.burnNodes
        guard !nodes.isEmpty else {
            return ManeuverBurnNode(label: "Primary Burn", triggerEpochSeconds: 300.0)
        }
        let idx = min(nodes.count - 1, max(0, selectedBurnNodeIndex))
        return nodes[idx]
    }

    /// 当前时间游标对应的瞬时轨迹采样点。
    public var activeTrajectorySample: OrbitalTrajectorySample? {
        guard let samples = simulationResult?.samples, !samples.isEmpty else { return nil }
        let frac = min(1.0, max(0.0, workbenchState.scrubberFraction))
        let targetIdx = Int((frac * Double(samples.count - 1)).rounded())
        return samples[min(samples.count - 1, max(0, targetIdx))]
    }

    /// 是否处于有效“弄坏它（Break-It）”故障激活状态。
    public var isFaultModeActive: Bool {
        activeFaultScenario != nil && !(faultDiagnosticEvaluation?.isResolved ?? false)
    }

    /// 当前任务所在中心天体的实时几何参数对象。
    public var activeCentralBody: OrbitalBody {
        simulationResult?.centralBody
            ?? OrbitalBodyCatalog.body(id: workbenchState.selectedBodyID)
            ?? OrbitalBodyCatalog.earth
    }

    /// 当前可一键跳转回费曼工作室进行讲解的关联课程编号（优先取当前绑定课程，其次取激活故障对应课程，最后回退 `"ORB-01"`）。
    public var contextualFeynmanLessonID: String {
        if let activeLessonID {
            return activeLessonID
        }
        if let faultID = activeFaultScenario?.id {
            return OrbitalLessonSeedMapper.linkedLessonID(forFaultScenarioID: faultID)
        }
        return "ORB-01"
    }

    // MARK: - Required Public Lifecycle & Lesson Integration APIs

    /// 【业务意图】：异步从本地原子持久化切面恢复上一次工作台快照，预计算拉格朗日场与多积分器基准报告。
    /// 【边界条件】：若持久化读取抛出异常，安全捕获并保留默认 ISS 轨道基准同时记录可读错误提示；若已提前注入了课程种子则保留课程会话不被旧存档覆盖。
    /// 【副作用说明】：读取持久化存储并更新状态。
    public func loadInitialState() async {
        isLoading = true
        defer { isLoading = false }

        do {
            // 若用户已从费曼工作室/Atlas 携带着课程种子进入工作台，避免磁盘旧状态冲掉刚注入的课程参数
            if activeLessonSeed == nil {
                let loaded = try await facade.loadOrCreateInitialWorkbenchState()
                workbenchState = loaded
                if let matchedPreset = allMissionPresets.first(where: { $0.profile.name == loaded.missionProfile.name }) {
                    selectedPresetID = matchedPreset.id
                    activePerturbationModel = matchedPreset.recommendedPerturbation
                }
                if let faultID = loaded.activeFaultID, let scenario = OrbitalFaultCatalog.scenario(id: faultID) {
                    applyFaultState(scenario: scenario)
                }
            }
            ensureLagrangeOverlayComputed()
            recomputeAllSimulationArtifacts(preserveBenchmark: false)
            evaluateLessonGoalIfPresent(publishOnSuccess: false)
        } catch {
            lastErrorMessage = error.localizedDescription
            ensureLagrangeOverlayComputed()
            recomputeAllSimulationArtifacts(preserveBenchmark: false)
        }
    }

    /// 【业务意图】：接收来自费曼工作室或天体总图的课程仿真种子，一键配置匹配的轨道预设、物理初值、辅助图层及通关验收目标。
    /// 【边界条件】：兼容全部 12 节轨道/航天课程种子；重置相机视野并清空旧故障残影。
    /// 【副作用说明】：更新工作台档案并记录可持久化快照，重置探索计数器并计算初始验收谓词状态。
    public func applyLessonSeed(_ seed: LessonSimulationSeed, lessonID: String) {
        stopPlayback()
        clearFaultScenario(shouldPersist: false)

        let mapped = OrbitalLessonSeedMapper.map(
            seed: seed,
            lessonID: lessonID,
            hohmannPlanner: { [facade] initAlt, targetAlt in
                try facade.planHohmannTransfer(
                    initialAltitudeMeters: initAlt,
                    targetAltitudeMeters: targetAlt,
                    centralBodyID: "earth"
                )
            },
            biEllipticPlanner: { [facade] initAlt, targetAlt, intermediateAlt in
                try facade.planBiEllipticTransfer(
                    initialAltitudeMeters: initAlt,
                    targetAltitudeMeters: targetAlt,
                    intermediateAltitudeMeters: intermediateAlt,
                    centralBodyID: "earth"
                )
            }
        )
        activeLessonID = lessonID
        activeLessonSeed = seed
        explorationRunCount = 1

        workbenchState = mapped.workbenchState
        selectedPresetID = seed.presetIdentifier
        selectedBurnNodeIndex = 0
        showEqualAreaWedges = mapped.showEqualAreaWedges
        showLagrangeOverlay = mapped.showLagrangeOverlay
        activeInspectorTab = mapped.recommendedTab
        activePerturbationModel = MissionCatalogPresets.preset(id: seed.presetIdentifier)?.recommendedPerturbation ?? .pureTwoBody

        resetCameraViewport()
        if showLagrangeOverlay {
            ensureLagrangeOverlayComputed()
        }
        recomputeAllSimulationArtifacts(preserveBenchmark: false)
        evaluateLessonGoalIfPresent(publishOnSuccess: true)
        schedulePersistWorkbenchState()
    }

    /// 【业务意图】：切换十二大内置航天标杆任务预设，将其压入可撤销命令栈并立即重演轨迹。
    /// 【边界条件】：未知预设 ID 安全忽略并提示信息；保留对当前激活课程验证的连续计数。
    /// 【副作用说明】：写入命令历史栈、触发轨迹重算与持久化。
    public func selectMissionPreset(_ presetID: String) {
        guard let descriptor = MissionCatalogPresets.preset(id: presetID) else {
            lastErrorMessage = "Unknown mission preset '\(presetID)'."
            return
        }

        let before = workbenchState
        var after = before
        after.selectedBodyID = descriptor.profile.centralBodyID
        after.missionProfile = descriptor.profile
        after.scrubberFraction = 0.25
        after.activeFaultID = nil

        selectedPresetID = descriptor.id
        selectedBurnNodeIndex = 0
        activePerturbationModel = descriptor.recommendedPerturbation
        explorationRunCount += 1

        // 特定高价值教学预设自动启用配套天文辅助图层
        if descriptor.id == MissionCatalogPresets.molniyaTwelveHourElliptical.id
            || descriptor.id == MissionCatalogPresets.apolloLunarFreeReturn.id {
            showEqualAreaWedges = true
        }
        if descriptor.id == MissionCatalogPresets.voyagerJupiterGravityAssist.id {
            selectedLagrangeSystem = .sunJupiter
        } else if descriptor.profile.centralBodyID == "sun" {
            selectedLagrangeSystem = .sunEarth
        } else {
            selectedLagrangeSystem = .earthMoon
        }

        clearFaultScenario(shouldPersist: false)
        resetCameraViewport()

        commitSnapshotCommand(
            description: "Load \(descriptor.title)",
            coalesceKey: nil,
            before: before,
            after: after
        )
    }

    // MARK: - Required Delta-V Burn Vector Manipulators (CommandHistoryStack Coalesced)

    /// 【业务意图】：调节当前选中变轨节点的切向顺行/逆行 $\Delta v_{\mathrm{prograde}}$（$\mathrm{m/s}$），通过命令合并键压缩连续滑动为单步可撤销历史。
    /// 【边界条件】：钳制在安全有限推力区间 `[-6,000, +6,000] m/s`；若任务尚无节点则自动创建初始点火节点。
    /// 【副作用说明】：实时重算轨迹、更新遥测与验收谓词、压入合并撤销栈并异步广播燃料脉冲。
    public func updateProgradeDeltaV(_ dv: Double) {
        let clamped = clampDeltaV(dv)
        updateActiveBurnNode(
            description: "Adjust Prograde Δv (\(OrbitalFormattingHelpers.formatSignedDeltaV(clamped)))",
            coalesceKey: "burn.\(selectedBurnNodeIndex).prograde"
        ) { node in
            node.deltaVProgradeMetersPerSec = clamped
        }
    }

    /// 【业务意图】：调节当前选中变轨节点的轨道面法向 $\Delta v_{\mathrm{normal}}$（用于倾角平面变化，$\mathrm{m/s}$）。
    /// 【边界条件】：钳制在 `[-4,500, +4,500] m/s`；使用独立合并键保证撤销精准回滚。
    /// 【副作用说明】：实时重算轨迹并更新撤销历史栈。
    public func updateNormalDeltaV(_ dv: Double) {
        let clamped = clampDeltaV(dv, maxMagnitude: 4_500.0)
        updateActiveBurnNode(
            description: "Adjust Normal Δv (\(OrbitalFormattingHelpers.formatSignedDeltaV(clamped)))",
            coalesceKey: "burn.\(selectedBurnNodeIndex).normal"
        ) { node in
            node.deltaVNormalMetersPerSec = clamped
        }
    }

    /// 【业务意图】：调节当前选中变轨节点的径向 $\Delta v_{\mathrm{radial}}$（$\mathrm{m/s}$），直观演示径向燃烧如何旋转拱线而非高效抬升远拱点。
    /// 【边界条件】：钳制在 `[-3,500, +3,500] m/s`。
    /// 【副作用说明】：实时重算轨迹并更新撤销历史栈。
    public func updateRadialDeltaV(_ dv: Double) {
        let clamped = clampDeltaV(dv, maxMagnitude: 3_500.0)
        updateActiveBurnNode(
            description: "Adjust Radial Δv (\(OrbitalFormattingHelpers.formatSignedDeltaV(clamped)))",
            coalesceKey: "burn.\(selectedBurnNodeIndex).radial"
        ) { node in
            node.deltaVRadialMetersPerSec = clamped
        }
    }

    // MARK: - Required Integrator, Layer Toggles, Scrubber & Playback APIs

    /// 【业务意图】：切换四大轨道数值/解析积分策略（Kepler 解析、Velocity Verlet、RK4、Yoshida Symplectic 4）并记录可撤销历史。
    /// 【边界条件】：重复点击同一积分器不产生冗余命令；立即重跑轨迹和能量漂移报告。
    /// 【副作用说明】：更新积分器、刷新守恒不变量误差与持久状态。
    public func selectIntegrator(_ kind: OrbitalIntegratorKind) {
        guard workbenchState.missionProfile.integratorKind != kind else { return }
        let before = workbenchState
        var after = before
        after.missionProfile.integratorKind = kind
        explorationRunCount += 1

        commitSnapshotCommand(
            description: "Switch Integrator to \(kind.displayTitle)",
            coalesceKey: nil,
            before: before,
            after: after
        )
    }

    /// 【业务意图】：切换 CR3BP 拉格朗日有效势等高线与 $L_1..L_5$ 平衡点叠加层显示状态。
    /// 【边界条件】：首次开启时自动惰性生成 64×64 等势线网格避免卡顿启动耗时。
    /// 【副作用说明】：切换覆盖层可视标志。
    public func toggleLagrangeOverlay() {
        showLagrangeOverlay.toggle()
        if showLagrangeOverlay {
            ensureLagrangeOverlayComputed()
        }
    }

    /// 【业务意图】：切换开普勒第二定律等时间等面积对比扇区绘制图层。
    /// 【边界条件】：双曲线逃逸轨自动隐藏闭合周期扇区提示。
    /// 【副作用说明】：切换扇区图层开关。
    public func toggleEqualAreaWedges() {
        showEqualAreaWedges.toggle()
    }

    /// 【业务意图】：切换轨道速度、万有引力与推力矢量箭头显示状态。
    /// 【边界条件】：同步记录至持久化工作台快照。
    /// 【副作用说明】：更新 `workbenchState.showVelocityVectors` 并重绘。
    public func toggleVectors() {
        workbenchState.showVelocityVectors.toggle()
        schedulePersistWorkbenchState()
    }

    /// 【业务意图】：更新轨迹时间游标归一化进度（`0.0 ... 1.0`），实时插值反演航天器瞬时位置、速度分解及遥测表盘读数。
    /// 【边界条件】：进度越界时安全钳制在 `[0.0, 1.0]`；通过 `facade.telemetrySnapshot(...)` 保障 60/120fps 拖动零卡顿。
    /// 【副作用说明】：刷新 `currentTelemetry` 与 `currentVelocityDecomposition`。
    public func updateScrubberFraction(_ value: Double) {
        let clamped = min(1.0, max(0.0, value.isFinite ? value : 0.0))
        workbenchState.scrubberFraction = clamped
        refreshTelemetryAtScrubber()
    }

    /// 【业务意图】：启停航天器沿积分轨迹的时间游标自动回放。
    /// 【边界条件】：若当前游标已抵达终点（`>= 0.995`）再次点击播放时自动复位至起点 `0.0` 循环播放。
    /// 【副作用说明】：创建或取消 `@MainActor` 周期步进任务。
    public func togglePlayback() {
        if isPlaying {
            stopPlayback()
        } else {
            startPlayback()
        }
    }

    // MARK: - Required Fault Injection & Diagnosis APIs

    /// 【业务意图】：注入指定编号的经典轨道故障场景（支持全部 8 个 `OrbitalFaultCatalog` 场景），在物理引擎重演健康与故障双轨迹对照并切换警示态。
    /// 【边界条件】：若场景 ID 未匹配则设置清晰英文错误；重置历史提交次数并记录时钟开始时间。
    /// 【副作用说明】：启动故障注入比对仿真、刷新 `workbenchState.activeFaultID` 并触发安全提示。
    public func injectFaultScenario(_ scenarioID: String) {
        guard let scenario = OrbitalFaultCatalog.scenario(id: scenarioID) else {
            lastErrorMessage = "Fault scenario '\(scenarioID)' was not found in the orbital fault catalog."
            return
        }
        applyFaultState(scenario: scenario)
        workbenchState.activeFaultID = scenario.id
        schedulePersistWorkbenchState()
    }

    /// 【业务意图】：提交学习者对当前注入轨道故障的物理机制假说选项，借助外观服务评测并将排障成功事件发布至领域总线。
    /// 【边界条件】：若当前无激活故障场景或选项索引越界，设置清晰提示而不触发异常；支持可选修复参数值校验。
    /// 【副作用说明】：更新 `faultDiagnosticEvaluation`、递增尝试计数、触发成功/失败触觉与声学提示并发布总线事件。
    public func submitFaultDiagnosis(selectedOptionIndex: Int) {
        guard let scenario = activeFaultScenario else {
            lastErrorMessage = "Inject a fault scenario first before submitting a diagnosis."
            return
        }
        guard selectedOptionIndex >= 0 && selectedOptionIndex < scenario.diagnosticOptions.count else {
            lastErrorMessage = "Select one of the diagnostic hypotheses to submit."
            return
        }

        selectedFaultOptionIndex = selectedOptionIndex
        faultAttemptCount += 1
        let attemptCountSnapshot = faultAttemptCount
        let startedAtSnapshot = faultStartedAt
        let proposed = proposedFaultCorrectionValue
        let targetLesson = OrbitalLessonSeedMapper.linkedLessonID(forFaultScenarioID: scenario.id)

        // 先执行同步纯计算，立即驱动 UI 反馈
        let syncEvaluation = facade.evaluateFaultDiagnostic(
            scenario: scenario,
            selectedOptionIndex: selectedOptionIndex,
            proposedCorrectedValue: proposed
        )
        faultDiagnosticEvaluation = syncEvaluation
        if syncEvaluation.isResolved {
            workbenchState.activeFaultID = nil
            schedulePersistWorkbenchState()
        }

        // 再异步发布领域事件并播放声触反馈
        faultVerifyTask?.cancel()
        faultVerifyTask = Task { [weak self] in
            guard let self, !Task.isCancelled else { return }
            let verified = await facade.verifyFaultDiagnosticAndPublish(
                lessonID: targetLesson,
                scenario: scenario,
                selectedOptionIndex: selectedOptionIndex,
                proposedCorrectedValue: proposed,
                attemptsCount: attemptCountSnapshot,
                startedAt: startedAtSnapshot
            )
            guard !Task.isCancelled else { return }
            self.faultDiagnosticEvaluation = verified
        }
    }

    // MARK: - Required Undo / Redo APIs

    /// 【业务意图】：从全局 `CommandHistoryStack` 撤销最近一条轨道控制操作（如 $\Delta v$ 滑块调整、预设切换或积分器更改）。
    /// 【边界条件】：历史栈为空时安全无操作并避免重复报错；异步回滚前先取消前驱历史协程并检查取消令牌，防止并发竞态回写。
    /// 【副作用说明】：取消在途历史命令任务、弹出撤销栈并压入重做栈，恢复工作台状态。
    public func undoLastAction() {
        guard commandStack.canUndo else { return }
        historyCommandTask?.cancel()
        historyCommandTask = Task { [weak self] in
            guard let self, !Task.isCancelled else { return }
            do {
                try await commandStack.undo()
            } catch {
                guard !Task.isCancelled else { return }
                self.lastErrorMessage = error.localizedDescription
            }
        }
    }

    /// 【业务意图】：从全局 `CommandHistoryStack` 重做最近一条被撤销的轨道操作。
    /// 【边界条件】：重做栈为空时安全无操作；重做执行前取消前驱历史任务并检验取消状态。
    /// 【副作用说明】：取消在途历史命令任务、弹出重做栈并压回撤销栈，恢复后继工作台状态。
    public func redoLastAction() {
        guard commandStack.canRedo else { return }
        historyCommandTask?.cancel()
        historyCommandTask = Task { [weak self] in
            guard let self, !Task.isCancelled else { return }
            do {
                try await commandStack.redo()
            } catch {
                guard !Task.isCancelled else { return }
                self.lastErrorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Extended Interactive Workbench Controls

    /// 【业务意图】：选中指定索引的变轨节点，同步移动时间游标临近该点火时刻便于观察局部矢量方向。
    /// 【边界条件】：索引超出当前节点数量时自动钳制至有效边界。
    /// 【副作用说明】：更新 `selectedBurnNodeIndex` 与可选时间游标跳转。
    public func selectBurnNode(at index: Int, jumpScrubberToNode: Bool = false) {
        let nodes = workbenchState.missionProfile.burnNodes
        guard !nodes.isEmpty else {
            selectedBurnNodeIndex = 0
            return
        }
        let clamped = min(nodes.count - 1, max(0, index))
        selectedBurnNodeIndex = clamped
        if jumpScrubberToNode {
            let duration = max(1.0, workbenchState.missionProfile.simulationDurationSeconds)
            let frac = min(1.0, max(0.0, nodes[clamped].triggerEpochSeconds / duration))
            updateScrubberFraction(frac)
        }
    }

    /// 【业务意图】：在当前时间游标位置附近新增一枚可编辑脉冲变轨节点并压入可撤销历史栈。
    /// 【边界条件】：最多支持同时配置 6 个机动节点防止轨道时间线过度拥挤。
    /// 【副作用说明】：向任务节点数组追加新节点并选中它，重跑轨迹。
    public func addManeuverBurnNode() {
        let nodes = workbenchState.missionProfile.burnNodes
        guard nodes.count < 6 else {
            lastErrorMessage = "Maximum of 6 maneuver burn nodes per trajectory reached."
            return
        }

        let before = workbenchState
        var after = before
        let epoch = max(60.0, workbenchState.scrubberFraction * workbenchState.missionProfile.simulationDurationSeconds)
        let newNode = ManeuverBurnNode(
            label: "Burn Node #\(nodes.count + 1)",
            triggerEpochSeconds: epoch,
            deltaVProgradeMetersPerSec: 120.0
        )
        after.missionProfile.burnNodes.append(newNode)
        after.missionProfile.burnNodes.sort { $0.triggerEpochSeconds < $1.triggerEpochSeconds }

        if let insertedIdx = after.missionProfile.burnNodes.firstIndex(where: { $0.id == newNode.id }) {
            selectedBurnNodeIndex = insertedIdx
        }
        explorationRunCount += 1

        commitSnapshotCommand(
            description: "Add Maneuver Burn Node",
            coalesceKey: nil,
            before: before,
            after: after
        )
    }

    /// 【业务意图】：移除当前选中的变轨节点（至少保留零号节点清零而非清空或安全删除多余节点）。
    /// 【边界条件】：当仅剩 1 个节点时将其脉冲归零并保留节点壳体以免推力滑块失焦；否则删除该节点并前移选中索引。
    /// 【副作用说明】：更新任务节点列表并写入撤销历史栈。
    public func removeSelectedBurnNode() {
        let nodes = workbenchState.missionProfile.burnNodes
        guard !nodes.isEmpty else { return }

        let before = workbenchState
        var after = before
        let idx = min(nodes.count - 1, max(0, selectedBurnNodeIndex))

        if after.missionProfile.burnNodes.count == 1 {
            after.missionProfile.burnNodes[0].deltaVProgradeMetersPerSec = 0.0
            after.missionProfile.burnNodes[0].deltaVNormalMetersPerSec = 0.0
            after.missionProfile.burnNodes[0].deltaVRadialMetersPerSec = 0.0
            commitSnapshotCommand(
                description: "Reset Burn Node Δv",
                coalesceKey: nil,
                before: before,
                after: after
            )
        } else {
            after.missionProfile.burnNodes.remove(at: idx)
            selectedBurnNodeIndex = max(0, idx - 1)
            commitSnapshotCommand(
                description: "Delete Maneuver Burn Node",
                coalesceKey: nil,
                before: before,
                after: after
            )
        }
    }

    /// 【业务意图】：启用或旁路当前选中变轨节点，便于直观比对开启/关闭二次圆化点火（如 Hohmann Burn 2）对轨道的影响。
    /// 【边界条件】：节点数组非空时生效。
    /// 【副作用说明】：切换节点 `isEnabled` 并重算轨迹。
    public func toggleSelectedBurnNodeEnabled() {
        let nodes = workbenchState.missionProfile.burnNodes
        guard !nodes.isEmpty else { return }
        let idx = min(nodes.count - 1, max(0, selectedBurnNodeIndex))
        let targetState = !nodes[idx].isEnabled
        updateActiveBurnNode(
            description: targetState ? "Enable Burn Node" : "Disable Burn Node",
            coalesceKey: nil
        ) { node in
            node.isEnabled = targetState
        }
    }

    /// 【业务意图】：调整当前选中机动节点的触发点火历元时刻（单位：秒），用于演示奥伯特近拱点 vs 远拱点点火能效差异。
    /// 【边界条件】：钳制在 `[0, simulationDurationSeconds]` 范围内并保持节点列表时间有序。
    /// 【副作用说明】：更新节点触发时刻（自动追踪该节点新的排序索引）、合并写入撤销栈并重演轨迹。
    public func updateSelectedBurnTriggerEpoch(_ seconds: Double) {
        let nodes = workbenchState.missionProfile.burnNodes
        guard !nodes.isEmpty else { return }
        let idx = min(nodes.count - 1, max(0, selectedBurnNodeIndex))
        let targetID = nodes[idx].id
        let maxDuration = max(60.0, workbenchState.missionProfile.simulationDurationSeconds)
        let clampedEpoch = min(maxDuration, max(0.0, seconds.isFinite ? seconds : 0.0))

        let before = workbenchState
        var after = before
        after.missionProfile.burnNodes[idx].triggerEpochSeconds = clampedEpoch
        after.missionProfile.burnNodes.sort { $0.triggerEpochSeconds < $1.triggerEpochSeconds }

        if let newIdx = after.missionProfile.burnNodes.firstIndex(where: { $0.id == targetID }) {
            selectedBurnNodeIndex = newIdx
        }
        explorationRunCount += 1

        commitSnapshotCommand(
            description: "Shift Burn Epoch (\(OrbitalFormattingHelpers.formatDuration(clampedEpoch)))",
            coalesceKey: "burn.\(targetID.uuidString).epoch",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：一键基于当前起始近地轨道高度生成并注入标准两脉冲霍曼转移节点至指定目标高度（km）。
    /// 【边界条件】：目标高度高于 `120 km` 且中心天体存在有效物理参数；异常时回显错误提示。
    /// 【副作用说明】：替换当前任务脉冲序列为双脉冲霍曼方案并自动扩展仿真时长覆盖转移半周期。
    public func applyPlannedHohmannTransfer(targetAltitudeKm: Double) {
        let body = activeCentralBody
        let initRadius = max(body.equatorialRadiusMeters + 150_000.0, simulationResult?.finalGeometry.periapsisRadiusMeters ?? body.equatorialRadiusMeters + 300_000.0)
        let initAltMeters = initRadius - body.equatorialRadiusMeters
        let targetAltMeters = max(150_000.0, targetAltitudeKm * 1_000.0)

        do {
            let plan = try facade.planHohmannTransfer(
                initialAltitudeMeters: initAltMeters,
                targetAltitudeMeters: targetAltMeters,
                centralBodyID: body.id
            )
            let before = workbenchState
            var after = before
            after.missionProfile.initialElements = OrbitalElements(
                semiMajorAxisMeters: initRadius,
                eccentricity: 0.0005,
                inclinationRad: before.missionProfile.initialElements.inclinationRad,
                longitudeOfAscendingNodeRad: 0.0,
                argumentOfPeriapsisRad: 0.0,
                meanAnomalyAtEpochRad: 0.0,
                gravitationalParameterMu: body.gravitationalParameterMu
            )
            after.missionProfile.burnNodes = plan.burnNodes(startingAtEpochSeconds: 300.0)
            after.missionProfile.simulationDurationSeconds = 600.0 + plan.transferTimeSeconds + 12_000.0
            after.scrubberFraction = 0.55

            selectedBurnNodeIndex = 0
            explorationRunCount += 1

            commitSnapshotCommand(
                description: "Apply Hohmann to \(OrbitalFormattingHelpers.groupedInteger(targetAltitudeKm)) km",
                coalesceKey: nil,
                before: before,
                after: after
            )
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：一键规划并注入三脉冲双椭圆转移轨道（验证 $r_2 / r_1 > 11.94$ 时比霍曼转移更节省燃料）。
    /// 【边界条件】：自动保证中间远拱点半径超过目标半径。
    /// 【副作用说明】：更新任务节点与时长，压入可撤销历史栈。
    public func applyPlannedBiEllipticTransfer(targetRadiusMultiple: Double = 20.0, intermediateMultiplier: Double = 2.0) {
        let body = activeCentralBody
        let r1 = body.equatorialRadiusMeters + 250_000.0
        let r2 = r1 * max(2.0, targetRadiusMultiple)
        let rb = r2 * max(1.1, intermediateMultiplier)

        do {
            let plan = try facade.planBiEllipticTransfer(
                initialAltitudeMeters: r1 - body.equatorialRadiusMeters,
                targetAltitudeMeters: r2 - body.equatorialRadiusMeters,
                intermediateAltitudeMeters: rb - body.equatorialRadiusMeters,
                centralBodyID: body.id
            )
            let before = workbenchState
            var after = before
            after.missionProfile.initialElements = OrbitalElements(
                semiMajorAxisMeters: r1,
                eccentricity: 0.0004,
                inclinationRad: 0.02,
                longitudeOfAscendingNodeRad: 0.0,
                argumentOfPeriapsisRad: 0.0,
                meanAnomalyAtEpochRad: 0.0,
                gravitationalParameterMu: body.gravitationalParameterMu
            )
            after.missionProfile.burnNodes = plan.burnNodes(startingAtEpochSeconds: 250.0)
            after.missionProfile.simulationDurationSeconds = 500.0 + plan.totalTransferTimeSeconds
            after.scrubberFraction = 0.45

            selectedBurnNodeIndex = 0
            explorationRunCount += 1

            commitSnapshotCommand(
                description: "Apply Bi-Elliptic \(Int(targetRadiusMultiple))× Transfer",
                coalesceKey: nil,
                before: before,
                after: after
            )
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：切换中心主天体或参考目标，调用外观服务重建默认演示轨迹与区域事件通知。
    /// 【边界条件】：无效天体 ID 由外观安全回退地球。
    /// 【副作用说明】：触发 `facade.selectCentralBodyAndSimulate`、更新状态并刷新全量仿真缓存。
    public func selectCentralBody(_ bodyID: String) {
        bodySelectionTask?.cancel()
        bodySelectionTask = Task { [weak self] in
            guard let self, !Task.isCancelled else { return }
            do {
                let before = self.workbenchState
                let (updated, _) = try await self.facade.selectCentralBodyAndSimulate(
                    bodyID: bodyID,
                    workbenchState: before
                )
                guard !Task.isCancelled else { return }
                self.selectedBurnNodeIndex = 0
                self.explorationRunCount += 1
                self.resetCameraViewport()
                self.commitSnapshotCommand(
                    description: "Select Body \(bodyID.uppercased())",
                    coalesceKey: nil,
                    before: before,
                    after: updated
                )
            } catch {
                if !Task.isCancelled {
                    self.lastErrorMessage = error.localizedDescription
                }
            }
        }
    }

    /// 【业务意图】：开关地球 $J_2$ 赤道扁率带谐摄动项并立刻重算摄动进动轨迹。
    /// 【边界条件】：无。
    /// 【副作用说明】：切换 `activePerturbationModel.enableJ2Oblateness` 并重算轨道与寿命模型。
    public func toggleJ2Perturbation() {
        activePerturbationModel.enableJ2Oblateness.toggle()
        explorationRunCount += 1
        recomputeAllSimulationArtifacts(preserveBenchmark: true)
    }

    /// 【业务意图】：开关 US76 分层指数大气阻力衰减摄动模型。
    /// 【边界条件】：无。
    /// 【副作用说明】：切换 `activePerturbationModel.enableAtmosphericDrag` 并重算轨迹衰变。
    public func toggleAtmosphericDrag() {
        activePerturbationModel.enableAtmosphericDrag.toggle()
        explorationRunCount += 1
        recomputeAllSimulationArtifacts(preserveBenchmark: true)
    }

    /// 【业务意图】：切换拱点游标卡尺（`Pe` / `Ap` 标注及主轴连线）显示状态。
    /// 【边界条件】：无。
    /// 【副作用说明】：保存持久化状态。
    public func toggleApsisCalipers() {
        workbenchState.showApsisCalipers.toggle()
        schedulePersistWorkbenchState()
    }

    /// 【业务意图】：切换是否显示实时活力能谱诊断与轨迹误差状态标牌。
    /// 【边界条件】：无。
    /// 【副作用说明】：保存持久化状态。
    public func toggleEnergyDiagnostics() {
        workbenchState.showEnergyDiagnostics.toggle()
        schedulePersistWorkbenchState()
    }

    /// 【业务意图】：切换 CR3BP 拉格朗日叠加层所用的三体系统（地月 / 日地 / 日木）并刷新等势线网络。
    /// 【边界条件】：无。
    /// 【副作用说明】：重新采样 64×64 有效势网格并提取新的零速度曲线。
    public func selectLagrangeSystem(_ system: LagrangeSystemSpec) {
        selectedLagrangeSystem = system
        lagrangeOverlayModel = nil
        if showLagrangeOverlay {
            ensureLagrangeOverlayComputed()
        }
    }

    /// 【业务意图】：切换时间游标播放倍速档位（`0.5× -> 1× -> 2.5× -> 6×`）。
    /// 【边界条件】：循环切换。
    /// 【副作用说明】：更新 `playbackSpeed`。
    public func cyclePlaybackSpeed() {
        playbackSpeed = playbackSpeed.nextCycled
    }

    /// 【业务意图】：重置画布缩放和平移手势偏移量，将轨道重新自适应适配至可视区正中央。
    /// 【边界条件】：无。
    /// 【副作用说明】：复位 `canvasZoomScale = 1.0` 与 `canvasPanOffset = .zero`。
    public func resetCameraViewport() {
        canvasZoomScale = 1.0
        canvasPanOffset = .zero
        cameraFocusMode = .fitTrajectory
    }

    /// 【业务意图】：基于当前画布上被点击的机动节点标识，查找并切换激活对应节点以便立即调节其 $\Delta v$。
    /// 【边界条件】：节点 ID 不存在时忽略。
    /// 【副作用说明】：更新 `selectedBurnNodeIndex` 并切回机动控制台页签。
    public func selectBurnNode(byID id: UUID) {
        guard let index = workbenchState.missionProfile.burnNodes.firstIndex(where: { $0.id == id }) else { return }
        selectBurnNode(at: index, jumpScrubberToNode: true)
        activeInspectorTab = .maneuver
    }

    /// 【业务意图】：运行四种轨道积分器（Kepler 解析、Velocity Verlet、RK4、Yoshida Symplectic 4）的长时机械能与角动量守恒对比基准测试。
    /// 【边界条件】：对于太阳系多年尺度自动适配合适基准步长防止超步数截断。
    /// 【副作用说明】：更新 `integratorBenchmarkReport`。
    public func runIntegratorBenchmark() {
        do {
            let duration = workbenchState.missionProfile.simulationDurationSeconds
            let step = max(10.0, min(1_800.0, duration / 320.0))
            integratorBenchmarkReport = try facade.compareIntegrators(
                for: workbenchState.missionProfile,
                stepSizeSeconds: step
            )
            isBenchmarkExpanded = true
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    // MARK: - Rocket Tsiolkovsky Staging Controls (Undoable)

    /// 【业务意图】：实时调整运载火箭有效载荷质量（kg），直观呈现载荷变化对整箭质量比和可用 $\Delta v$ 的非线性暴政效应。
    /// 【边界条件】：质量钳制在 `[50, 80,000] kg`，合并写入撤销历史栈。
    /// 【副作用说明】：重算推进剂预算、敏感度扫描曲线及仿真。
    public func updatePayloadMassKg(_ massKg: Double) {
        let clamped = min(80_000.0, max(50.0, massKg.isFinite ? massKg : 1_000.0))
        let before = workbenchState
        var after = before
        after.missionProfile.rocketBudget.payloadMassKg = clamped
        explorationRunCount += 1

        commitSnapshotCommand(
            description: "Adjust Payload (\(OrbitalFormattingHelpers.groupedInteger(clamped)) kg)",
            coalesceKey: "rocket.payload",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：修改指定火箭级段的推进剂装填量（kg），重算级段质量比与全箭速度增量。
    /// 【边界条件】：索引合法且推进剂质量钳制在 `[1,000, 3,000,000] kg`。
    /// 【副作用说明】：合并写入撤销历史栈并更新推进图表。
    public func updateStagePropellantMass(stageIndex: Int, propellantMassKg: Double) {
        guard stageIndex >= 0 && stageIndex < workbenchState.missionProfile.rocketBudget.stages.count else { return }
        let clamped = min(3_000_000.0, max(1_000.0, propellantMassKg.isFinite ? propellantMassKg : 50_000.0))
        let before = workbenchState
        var after = before
        after.missionProfile.rocketBudget.stages[stageIndex].propellantMassKg = clamped
        explorationRunCount += 1

        commitSnapshotCommand(
            description: "Adjust Stage \(stageIndex + 1) Propellant",
            coalesceKey: "rocket.stage\(stageIndex).propellant",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：修改指定火箭级段发动机真空比冲 $I_{\mathrm{sp}}$（s），体现有效排气速度对 $\Delta v$ 的线性倍增效应。
    /// 【边界条件】：钳制在 `[180, 520] s`。
    /// 【副作用说明】：合并写入撤销历史栈并重算敏感度曲线。
    public func updateStageIsp(stageIndex: Int, ispSeconds: Double) {
        guard stageIndex >= 0 && stageIndex < workbenchState.missionProfile.rocketBudget.stages.count else { return }
        let clamped = min(520.0, max(180.0, ispSeconds.isFinite ? ispSeconds : 320.0))
        let before = workbenchState
        var after = before
        after.missionProfile.rocketBudget.stages[stageIndex].specificImpulseSeconds = clamped
        explorationRunCount += 1

        commitSnapshotCommand(
            description: "Adjust Stage \(stageIndex + 1) Isp (\(Int(clamped)) s)",
            coalesceKey: "rocket.stage\(stageIndex).isp",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：修改指定火箭级段结构干重（kg），演示结构死重系数对分级效率的影响。
    /// 【边界条件】：钳制在 `[500, 250,000] kg`。
    /// 【副作用说明】：合并写入撤销历史栈。
    public func updateStageDryMass(stageIndex: Int, dryMassKg: Double) {
        guard stageIndex >= 0 && stageIndex < workbenchState.missionProfile.rocketBudget.stages.count else { return }
        let clamped = min(250_000.0, max(500.0, dryMassKg.isFinite ? dryMassKg : 4_000.0))
        let before = workbenchState
        var after = before
        after.missionProfile.rocketBudget.stages[stageIndex].dryMassKg = clamped
        explorationRunCount += 1

        commitSnapshotCommand(
            description: "Adjust Stage \(stageIndex + 1) Dry Mass",
            coalesceKey: "rocket.stage\(stageIndex).dry",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：应用拉格朗日最优两级火箭分级配比方案，直接替换当前火箭推进配置并记录至撤销历史栈。
    /// 【边界条件】：目标速度增量钳制在 `[4,000, 14,000] m/s`，若不可行捕获异常提示。
    /// 【副作用说明】：更新当前任务火箭配置并重算载荷扫描曲线。
    public func applyOptimalTwoStageRocketDesign(targetDeltaVMps: Double = 9_600.0) {
        do {
            let pay = max(500.0, workbenchState.missionProfile.rocketBudget.payloadMassKg)
            let optimal = try facade.optimizeTwoStageDesign(
                payloadMassKg: pay,
                targetDeltaVMetersPerSec: min(14_000.0, max(4_000.0, targetDeltaVMps))
            )
            optimalTwoStageComparison = optimal
            let before = workbenchState
            var after = before
            after.missionProfile.rocketBudget = optimal.synthesizedBudget
            explorationRunCount += 1

            commitSnapshotCommand(
                description: "Apply Optimal 2-Stage Launcher",
                coalesceKey: nil,
                before: before,
                after: after
            )
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    // MARK: - Initial Orbit Sculptor & Perturbation Tuners (Undoable)

    /// 【业务意图】：直接调节初始开普勒半长轴（单位：km），支持可撤销合并记录并立即重算轨道周期与能级。
    /// 【边界条件】：强制确保近拱点高于主天体安全半径下限以免奇异碰撞。
    /// 【副作用说明】：写入可撤销命令历史栈并刷新仿真结果。
    public func updateInitialSemiMajorAxisKm(_ semiMajorAxisKm: Double) {
        let bodyR = activeCentralBody.equatorialRadiusMeters
        let ecc = workbenchState.missionProfile.initialElements.eccentricity
        let minSafeMeters = (bodyR + 120_000.0) / max(0.05, 1.0 - ecc)
        let clampedMeters = max(minSafeMeters, min(800_000_000_000.0, semiMajorAxisKm * 1_000.0))

        let before = workbenchState
        var after = before
        after.missionProfile.initialElements.semiMajorAxisMeters = clampedMeters
        if let period = after.missionProfile.initialElements.orbitalPeriodSeconds {
            after.missionProfile.simulationDurationSeconds = max(3_600.0, min(63_072_000.0, period * 1.25))
        }
        explorationRunCount += 1

        commitSnapshotCommand(
            description: "Adjust Semi-Major Axis (\(OrbitalFormattingHelpers.groupedInteger(clampedMeters / 1_000.0)) km)",
            coalesceKey: "elements.sma",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：直接调节初始轨道离心率（`0.00 ... 0.94`），演示圆轨如何拉长成椭圆、等面积扇区分化与近/远拱点速度剧变。
    /// 【边界条件】：自动按需抬升半长轴确保近拱点不会直接陷入主天体内部。
    /// 【副作用说明】：合并写入命令栈并立即重跑轨道与等面积扇区计算。
    public func updateInitialEccentricity(_ eccentricity: Double) {
        let clampedEcc = min(0.94, max(0.0, eccentricity.isFinite ? eccentricity : 0.0))
        let bodyR = activeCentralBody.equatorialRadiusMeters

        let before = workbenchState
        var after = before
        after.missionProfile.initialElements.eccentricity = clampedEcc
        let minSma = (bodyR + 160_000.0) / max(0.05, 1.0 - clampedEcc)
        if after.missionProfile.initialElements.semiMajorAxisMeters < minSma {
            after.missionProfile.initialElements.semiMajorAxisMeters = minSma
        }
        if let period = after.missionProfile.initialElements.orbitalPeriodSeconds {
            after.missionProfile.simulationDurationSeconds = max(3_600.0, min(63_072_000.0, period * 1.15))
        }
        explorationRunCount += 1

        commitSnapshotCommand(
            description: String(format: "Adjust Eccentricity (e = %.2f)", clampedEcc),
            coalesceKey: "elements.eccentricity",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：直接调整初始轨道倾角（`0° ... 180°`），方便观察 63.4° 莫尔尼亚零进动与 98.2° 太阳同步轨道特性。
    /// 【边界条件】：钳制在 `[0, 180]` 度并转换为弧度存储。
    /// 【副作用说明】：写入命令历史栈并刷新三维投影与 $J_2$ 进动率。
    public func updateInitialInclinationDeg(_ degrees: Double) {
        let clampedDeg = min(180.0, max(0.0, degrees.isFinite ? degrees : 0.0))
        let before = workbenchState
        var after = before
        after.missionProfile.initialElements.inclinationRad = AngleHelper.degreesToRadians(clampedDeg)
        explorationRunCount += 1

        commitSnapshotCommand(
            description: String(format: "Adjust Inclination (%.1f°)", clampedDeg),
            coalesceKey: "elements.inclination",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：直接调节初始近拱点幅角（`0° ... 360°`），旋转椭圆长轴方位。
    /// 【边界条件】：自动卷绕到 `[0, 360)`。
    /// 【副作用说明】：写入可撤销命令栈。
    public func updateInitialArgumentOfPeriapsisDeg(_ degrees: Double) {
        let wrapped = AngleHelper.wrapZeroTo360(degrees.isFinite ? degrees : 0.0)
        let before = workbenchState
        var after = before
        after.missionProfile.initialElements.argumentOfPeriapsisRad = AngleHelper.degreesToRadians(wrapped)
        explorationRunCount += 1

        commitSnapshotCommand(
            description: String(format: "Rotate Arg. of Periapsis (%.0f°)", wrapped),
            coalesceKey: "elements.argPe",
            before: before,
            after: after
        )
    }

    /// 【业务意图】：调节航天器大气阻力弹道系数 $B = C_d A / m$（$\mathrm{m^2/kg}$）并实时重算低轨衰变寿命预测曲线。
    /// 【边界条件】：限制在 `[0.004, 0.120] m²/kg`。
    /// 【副作用说明】：更新摄动配置并重算 `orbitalDecayReport`。
    public func updateBallisticCoefficient(_ ballisticM2PerKg: Double) {
        let clamped = min(0.12, max(0.004, ballisticM2PerKg.isFinite ? ballisticM2PerKg : 0.022))
        activePerturbationModel.ballisticCoefficientM2PerKg = clamped
        recomputeAllSimulationArtifacts(preserveBenchmark: true)
    }

    /// 【业务意图】：更新洛希极限评估面板中的伴星平均密度并重算流体制/刚体制潮汐撕裂半径。
    /// 【边界条件】：钳制在 `[0.3, 8.0] g/cm³`。
    /// 【副作用说明】：刷新 `rocheBalanceSnapshot`。
    public func updateRocheSatelliteDensity(_ densityGPerCm3: Double) {
        rocheSatelliteDensityGPerCm3 = min(8.0, max(0.3, densityGPerCm3.isFinite ? densityGPerCm3 : 1.0))
        if let result = simulationResult {
            refreshRocheBalanceSnapshot(for: result)
        }
    }

    /// 【业务意图】：应用最优近/远拱点联合倾角平面转移节点方案（自动计算拆分比以节省法向推进剂）。
    /// 【边界条件】：倾角改变量钳制在 `[1, 60]` 度。
    /// 【副作用说明】：替换任务脉冲节点序列并记录至撤销历史栈。
    public func applyCombinedPlaneChangeManeuver(inclinationChangeDeg: Double) {
        let body = activeCentralBody
        let r1 = body.equatorialRadiusMeters + 250_000.0
        let r2 = 42_164_169.0
        let deltaIRad = AngleHelper.degreesToRadians(min(60.0, max(1.0, inclinationChangeDeg)))

        do {
            let opt = try facade.optimizeCombinedTransferAndPlaneChange(
                initialRadiusMeters: r1,
                targetRadiusMeters: r2,
                inclinationChangeRad: deltaIRad,
                biEllipticApoapsisMultiplier: nil,
                gravitationalParameterMu: body.gravitationalParameterMu
            )
            let before = workbenchState
            var after = before
            after.missionProfile.initialElements = OrbitalElements(
                semiMajorAxisMeters: r1,
                eccentricity: 0.0005,
                inclinationRad: deltaIRad,
                longitudeOfAscendingNodeRad: 0.0,
                argumentOfPeriapsisRad: 0.0,
                meanAnomalyAtEpochRad: 0.0,
                gravitationalParameterMu: body.gravitationalParameterMu
            )
            after.missionProfile.burnNodes = opt.combinedOptimalPlan.burnNodes
            after.missionProfile.simulationDurationSeconds = 42_000.0
            after.scrubberFraction = 0.50

            selectedBurnNodeIndex = 0
            explorationRunCount += 1

            commitSnapshotCommand(
                description: String(format: "Apply %.1f° Combined Plane Recovery", inclinationChangeDeg),
                coalesceKey: nil,
                before: before,
                after: after
            )
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：依据相位追赶角与调相圈数注入标准双脉冲同轨交会调相方案（覆盖逆行降轨加速追赶的航天悖论）。
    /// 【边界条件】：追赶角钳制在 `[-90, 90]` 度，调相圈数钳制在 `[1, 6]` 圈；自动检查近地点是否低于中心天体半径。
    /// 【副作用说明】：替换当前任务脉冲节点序列、推进仿真时长并压入可撤销历史栈。
    public func applyPhasingRendezvousManeuver(leadAngleDeg: Double, phasingLaps: Int) {
        let body = activeCentralBody
        let baseOrbitRadius = max(
            body.equatorialRadiusMeters + 180_000.0,
            workbenchState.missionProfile.initialElements.semiMajorAxisMeters
        )
        let clampedLeadDeg = min(90.0, max(-90.0, leadAngleDeg.isFinite ? leadAngleDeg : 15.0))
        let safeLeadRad = abs(clampedLeadDeg) < 0.5 ? AngleHelper.degreesToRadians(1.0) : AngleHelper.degreesToRadians(clampedLeadDeg)
        let safeLaps = max(1, min(6, phasingLaps))

        do {
            let plan = try facade.planPhasingRendezvous(
                orbitRadiusMeters: baseOrbitRadius,
                targetLeadAngleRad: safeLeadRad,
                phasingOrbitsCount: safeLaps,
                centralBodyRadiusMeters: body.equatorialRadiusMeters,
                gravitationalParameterMu: body.gravitationalParameterMu
            )
            let before = workbenchState
            var after = before
            after.missionProfile.initialElements = OrbitalElements(
                semiMajorAxisMeters: baseOrbitRadius,
                eccentricity: 0.0005,
                inclinationRad: before.missionProfile.initialElements.inclinationRad,
                longitudeOfAscendingNodeRad: 0.0,
                argumentOfPeriapsisRad: 0.0,
                meanAnomalyAtEpochRad: 0.0,
                gravitationalParameterMu: body.gravitationalParameterMu
            )
            after.missionProfile.burnNodes = plan.burnNodes(startingAtEpochSeconds: 300.0)
            after.missionProfile.simulationDurationSeconds = max(7_200.0, 600.0 + plan.totalRendezvousTimeSeconds + 900.0)
            after.scrubberFraction = 0.28

            selectedBurnNodeIndex = 0
            explorationRunCount += 1

            commitSnapshotCommand(
                description: String(format: "Inject Phasing (%+.1f°, %d lap%@)", clampedLeadDeg, safeLaps, safeLaps == 1 ? "" : "s"),
                coalesceKey: nil,
                before: before,
                after: after
            )
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：利用兰伯特边值求解器计算两空间位置矢端之间的真实转移轨道，并将精确出发速度增量注入工作台主仿真。
    /// 【边界条件】：半径均保证高于主天体大气层顶安全边界；转移角在接近 `0°/180°/360°` 奇异处夹紧并在异常时给出英文报错。
    /// 【副作用说明】：重置初始圆轨道至出发半径、注入精确顺行与径向耦合脉冲并压入全局撤销历史栈。
    public func applyLambertTransferManeuver(
        initialRadiusKm: Double,
        targetRadiusKm: Double,
        phaseAngleDeg: Double,
        timeOfFlightMinutes: Double,
        isRetrograde: Bool
    ) {
        let body = activeCentralBody
        let minSafeRadiusM = body.equatorialRadiusMeters + 160_000.0
        let r1 = max(minSafeRadiusM, (initialRadiusKm.isFinite ? initialRadiusKm : 7_000.0) * 1_000.0)
        let r2 = max(minSafeRadiusM, (targetRadiusKm.isFinite ? targetRadiusKm : 14_000.0) * 1_000.0)
        let clampedPhaseDeg = min(340.0, max(12.0, phaseAngleDeg.isFinite ? phaseAngleDeg : 115.0))
        let tofSeconds = max(300.0, (timeOfFlightMinutes.isFinite ? timeOfFlightMinutes : 90.0) * 60.0)
        let triggerSeconds = 60.0

        let mu = body.gravitationalParameterMu
        let meanMotion = sqrt(mu / (r1 * r1 * r1))
        let theta0 = meanMotion * triggerSeconds
        let thetaTarget = theta0 + AngleHelper.degreesToRadians(clampedPhaseDeg)

        let pos1 = Vector3D(x: r1 * cos(theta0), y: r1 * sin(theta0), z: 0.0)
        let pos2 = Vector3D(x: r2 * cos(thetaTarget), y: r2 * sin(thetaTarget), z: 0.0)

        do {
            let solution = try facade.solveLambertUniversal(
                initialPositionMeters: pos1,
                finalPositionMeters: pos2,
                timeOfFlightSeconds: tofSeconds,
                gravitationalParameterMu: mu,
                isRetrograde: isRetrograde
            )

            // 出发点处于精确圆轨道，径向单位矢量为 rHat，切向（顺行）为 tHat，法向为 nHat
            let rHat = Vector3D(x: cos(theta0), y: sin(theta0), z: 0.0)
            let tHat = Vector3D(x: -sin(theta0), y: cos(theta0), z: 0.0)
            let nHat = Vector3D(x: 0.0, y: 0.0, z: 1.0)

            let circularSpeed1 = sqrt(mu / r1)
            let circularVelocity1 = tHat * circularSpeed1
            let deltaV1 = solution.departureVelocityMetersPerSec - circularVelocity1

            let dvPrograde = deltaV1.dot(tHat)
            let dvRadial = deltaV1.dot(rHat)
            let dvNormal = deltaV1.dot(nHat)

            let burnNode = ManeuverBurnNode(
                label: isRetrograde ? "Lambert Retro-Transfer" : "Lambert Injection",
                triggerEpochSeconds: triggerSeconds,
                deltaVProgradeMetersPerSec: dvPrograde,
                deltaVNormalMetersPerSec: dvNormal,
                deltaVRadialMetersPerSec: dvRadial
            )

            let before = workbenchState
            var after = before
            after.missionProfile.initialElements = OrbitalElements(
                semiMajorAxisMeters: r1,
                eccentricity: 0.0001,
                inclinationRad: 0.0,
                longitudeOfAscendingNodeRad: 0.0,
                argumentOfPeriapsisRad: 0.0,
                meanAnomalyAtEpochRad: 0.0,
                gravitationalParameterMu: mu
            )
            after.missionProfile.burnNodes = [burnNode]
            after.missionProfile.simulationDurationSeconds = max(3_600.0, triggerSeconds + tofSeconds + 1_200.0)
            after.scrubberFraction = min(0.95, max(0.15, (triggerSeconds + 0.6 * tofSeconds) / after.missionProfile.simulationDurationSeconds))

            selectedBurnNodeIndex = 0
            explorationRunCount += 1

            commitSnapshotCommand(
                description: String(format: "Inject %.0f° Lambert Transfer", clampedPhaseDeg),
                coalesceKey: nil,
                before: before,
                after: after
            )
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    // MARK: - Fault Autopsy Cleanup & Helpers

    /// 【业务意图】：清除当前注入的故障场景，恢复干净健康轨迹视图并可选保存状态。
    /// 【边界条件】：无。
    /// 【副作用说明】：清空故障诊断相关字段与故障轨迹对比缓存。
    public func clearFaultScenario(shouldPersist: Bool = true) {
        activeFaultScenario = nil
        faultNominalSamples = []
        faultCorruptedSamples = []
        faultDiscrepancySummary = nil
        selectedFaultOptionIndex = nil
        proposedFaultCorrectionValue = nil
        faultDiagnosticEvaluation = nil
        faultAttemptCount = 0
        faultStartedAt = nil
        workbenchState.activeFaultID = nil
        if shouldPersist {
            schedulePersistWorkbenchState()
        }
    }

    /// 【业务意图】：更新故障排障界面中的参数修正输入框数值并重置之前的否定评测消息。
    /// 【边界条件】：过滤非有限数值。
    /// 【副作用说明】：刷新 `proposedFaultCorrectionValue`。
    public func updateProposedFaultCorrection(_ value: Double?) {
        if let value, value.isFinite {
            proposedFaultCorrectionValue = value
        } else {
            proposedFaultCorrectionValue = nil
        }
    }

    /// 【业务意图】：显式关闭当前界面错误横幅提示。
    /// 【边界条件】：无。
    /// 【副作用说明】：清空 `lastErrorMessage`。
    public func clearErrorMessage() {
        lastErrorMessage = nil
    }

    /// 【业务意图】：安全停止正在运行的时间游标自动播放协程（可在视图销毁 `.onDisappear` 调用）。
    /// 【边界条件】：无播放任务时安全无操作。
    /// 【副作用说明】：取消异步循环任务并置位 `isPlaying = false`。
    public func stopPlayback() {
        playbackTask?.cancel()
        playbackTask = nil
        isPlaying = false
    }

    // MARK: - Private Physics, Command & Sync Internals

    private func updateActiveBurnNode(
        description: String,
        coalesceKey: String?,
        mutate: (inout ManeuverBurnNode) -> Void
    ) {
        let before = workbenchState
        var after = before
        if after.missionProfile.burnNodes.isEmpty {
            let defaultEpoch = max(120.0, after.scrubberFraction * after.missionProfile.simulationDurationSeconds * 0.5)
            after.missionProfile.burnNodes = [
                ManeuverBurnNode(label: "Primary Burn", triggerEpochSeconds: defaultEpoch)
            ]
            selectedBurnNodeIndex = 0
        }
        let idx = min(after.missionProfile.burnNodes.count - 1, max(0, selectedBurnNodeIndex))
        mutate(&after.missionProfile.burnNodes[idx])
        explorationRunCount += 1

        commitSnapshotCommand(
            description: description,
            coalesceKey: coalesceKey,
            before: before,
            after: after
        )
    }

    private func commitSnapshotCommand(
        description: String,
        coalesceKey: String?,
        before: OrbitalWorkbenchState,
        after: OrbitalWorkbenchState
    ) {
        guard before != after else { return }

        applyWorkbenchStateSnapshot(after)

        let command = ValueSnapshotCommand<OrbitalWorkbenchState>(
            commandDescription: description,
            domainTag: "orbital",
            coalesceKey: coalesceKey,
            beforeState: before,
            afterState: after,
            apply: { [weak self] restored in
                await MainActor.run {
                    self?.applyWorkbenchStateSnapshot(restored)
                }
            }
        )
        commandStack.recordCommitted(command)
    }

    private func applyWorkbenchStateSnapshot(_ snapshot: OrbitalWorkbenchState) {
        workbenchState = snapshot
        if workbenchState.missionProfile.burnNodes.isEmpty {
            selectedBurnNodeIndex = 0
        } else {
            selectedBurnNodeIndex = min(
                workbenchState.missionProfile.burnNodes.count - 1,
                max(0, selectedBurnNodeIndex)
            )
        }
        recomputeAllSimulationArtifacts(preserveBenchmark: false)
        evaluateLessonGoalIfPresent(publishOnSuccess: true)
        schedulePersistWorkbenchState()
    }

    private func recomputeAllSimulationArtifacts(preserveBenchmark: Bool) {
        lastErrorMessage = nil
        do {
            let result = try facade.simulateMission(
                workbenchState.missionProfile,
                perturbationModel: activePerturbationModel,
                enforceDeltaVBudget: false
            )
            simulationResult = result

            // 生成初始未机动参考圆锥曲线用于叠加对比
            do {
                referenceConicPoints = try facade.sampleConicCurve(
                    from: workbenchState.missionProfile.initialElements,
                    sampleCount: 160
                )
            } catch {
                referenceConicPoints = []
            }

            let primaryDv = activeBurnNode.deltaVProgradeMetersPerSec
            maneuverComparison = buildManeuverComparison(
                for: result,
                progradeBurnDeltaV: abs(primaryDv) > 50.0 ? abs(primaryDv) : 1_500.0
            )

            // 同步更新火箭载荷灵敏度曲线与最优两级基准
            let basePay = max(500.0, workbenchState.missionProfile.rocketBudget.payloadMassKg)
            payloadSensitivityCurve = facade.sweepPayloadSensitivity(
                baseBudget: workbenchState.missionProfile.rocketBudget,
                payloadMassRangeKg: (basePay * 0.2)...(basePay * 3.0),
                sampleCount: 18
            )
            do {
                optimalTwoStageComparison = try facade.optimizeTwoStageDesign(
                    payloadMassKg: basePay,
                    targetDeltaVMetersPerSec: 9_400.0
                )
            } catch {
                optimalTwoStageComparison = nil
            }

            // 地球近低轨场景计算长期大气阻力衰减预测
            if result.centralBody.id == "earth" {
                let avgAlt = max(140_000.0, min(1_100_000.0, result.finalGeometry.periapsisRadiusMeters - result.centralBody.equatorialRadiusMeters))
                orbitalDecayReport = facade.estimateCircularOrbitLifetime(
                    initialAltitudeMeters: avgAlt,
                    ballisticCoefficientM2PerKg: activePerturbationModel.ballisticCoefficientM2PerKg,
                    maxHorizonDays: 1_825.0
                )
            } else {
                orbitalDecayReport = nil
            }

            refreshRocheBalanceSnapshot(for: result)

            if !preserveBenchmark {
                let dur = workbenchState.missionProfile.simulationDurationSeconds
                let step = max(10.0, min(1_800.0, dur / 240.0))
                do {
                    integratorBenchmarkReport = try facade.compareIntegrators(
                        for: workbenchState.missionProfile,
                        stepSizeSeconds: step
                    )
                } catch {
                    integratorBenchmarkReport = nil
                }
            }

            refreshTelemetryAtScrubber()
            recomputeBodyDependentAstroLabCaches()

            // 若存在激活故障，更新对比曲线
            if let scenario = activeFaultScenario {
                recomputeFaultComparisonTrajectory(for: scenario)
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func refreshTelemetryAtScrubber() {
        guard let result = simulationResult else { return }
        do {
            let snap = try facade.telemetrySnapshot(
                fromSamples: result.samples,
                atScrubberFraction: workbenchState.scrubberFraction,
                missionProfile: workbenchState.missionProfile,
                centralBody: result.centralBody,
                usableDeltaVBudget: result.stagingAnalysis.usableDeltaVMetersPerSec
            )
            currentTelemetry = snap
            if let activeSample = activeTrajectorySample {
                currentVelocityDecomposition = facade.decomposeVelocity(
                    sample: activeSample,
                    mu: workbenchState.missionProfile.initialElements.gravitationalParameterMu
                )
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func evaluateLessonGoalIfPresent(publishOnSuccess: Bool) {
        guard let seed = activeLessonSeed,
              let lessonID = activeLessonID,
              let result = simulationResult
        else {
            verificationResult = nil
            return
        }

        let eval = facade.evaluateSimulationPredicate(
            seed.verificationKind,
            simulationResult: result,
            explorationRunCount: explorationRunCount
        )
        verificationResult = eval

        if publishOnSuccess && eval.passed {
            lessonVerifyTask?.cancel()
            lessonVerifyTask = Task { [weak self] in
                guard let self, !Task.isCancelled else { return }
                let publishedEval = await facade.verifySimulationGoalAndPublish(
                    lessonID: lessonID,
                    verificationKind: seed.verificationKind,
                    simulationResult: result,
                    explorationRunCount: self.explorationRunCount
                )
                guard !Task.isCancelled else { return }
                self.verificationResult = publishedEval
            }
        }
    }

    private func applyFaultState(scenario: OrbitalFaultScenario) {
        activeFaultScenario = scenario
        selectedFaultOptionIndex = nil
        proposedFaultCorrectionValue = scenario.faultyValue
        faultDiagnosticEvaluation = nil
        faultAttemptCount = 0
        faultStartedAt = clock.now
        recomputeFaultComparisonTrajectory(for: scenario)
    }

    private func recomputeFaultComparisonTrajectory(for scenario: OrbitalFaultScenario) {
        let profile = workbenchState.missionProfile
        let step = max(10.0, min(1_200.0, profile.simulationDurationSeconds / 240.0))
        do {
            let comparison = try facade.simulateNominalVsFaulty(
                profile: profile,
                scenario: scenario,
                stepSizeSeconds: step
            )
            faultNominalSamples = comparison.nominalSamples
            faultCorruptedSamples = comparison.faultySamples
            faultDiscrepancySummary = comparison.discrepancySummary
        } catch {
            faultNominalSamples = []
            faultCorruptedSamples = []
            faultDiscrepancySummary = error.localizedDescription
        }
    }

    // MARK: - Astro Lab Cached Evaluators (Facade-Delegated, Zero View.body Compute)

    /// 【业务意图】：更新同轨调相交会实验室的目标超前角或追赶圈数并重算缓存方案。
    /// 【边界条件】：角度钳制在 `[-60°, +60°]`，圈数钳制在 `1...4`。
    /// 【副作用说明】：刷新 `cachedPhasingPlan` 与 `phasingLabErrorMessage`。
    public func updatePhasingParameters(leadAngleDeg: Double? = nil, lapsCount: Int? = nil) {
        if let leadAngleDeg, leadAngleDeg.isFinite {
            phasingLeadAngleDeg = min(60.0, max(-60.0, leadAngleDeg))
        }
        if let lapsCount {
            phasingLapsCount = min(4, max(1, lapsCount))
        }
        recomputePhasingLabCache()
    }

    /// 【业务意图】：更新兰伯特两点边值求解器参数，仅在几何半径或相位角/旋向变化时重算 26 步飞行时间扫频曲线。
    /// 【边界条件】：参数按当前中心天体安全轨道范围钳制。
    /// 【副作用说明】：刷新 `cachedLambertEvaluation` 与按需刷新 `cachedLambertSweepSamples`。
    public func updateLambertParameters(
        initialRadiusKm: Double? = nil,
        targetRadiusKm: Double? = nil,
        phaseAngleDeg: Double? = nil,
        timeOfFlightMinutes: Double? = nil,
        isRetrograde: Bool? = nil
    ) {
        var needsSweep = false
        if let initialRadiusKm, initialRadiusKm.isFinite, abs(initialRadiusKm - lambertInitialRadiusKm) > 1e-6 {
            lambertInitialRadiusKm = initialRadiusKm
            needsSweep = true
        }
        if let targetRadiusKm, targetRadiusKm.isFinite, abs(targetRadiusKm - lambertTargetRadiusKm) > 1e-6 {
            lambertTargetRadiusKm = targetRadiusKm
            needsSweep = true
        }
        if let phaseAngleDeg, phaseAngleDeg.isFinite, abs(phaseAngleDeg - lambertPhaseAngleDeg) > 1e-6 {
            lambertPhaseAngleDeg = min(320.0, max(20.0, phaseAngleDeg))
            needsSweep = true
        }
        if let timeOfFlightMinutes, timeOfFlightMinutes.isFinite {
            lambertTimeOfFlightMinutes = min(480.0, max(20.0, timeOfFlightMinutes))
        }
        if let isRetrograde, isRetrograde != lambertIsRetrograde {
            lambertIsRetrograde = isRetrograde
            needsSweep = true
        }
        recomputeLambertLabCache(recomputeSweep: needsSweep || cachedLambertSweepSamples.isEmpty)
    }

    /// 【业务意图】：更新行星际发射窗口实验室的目标行星或停泊高度，并通过外观服务重新求解发射窗口参数。
    /// 【边界条件】：停泊高度钳制在 `[180, 1,200] km`。
    /// 【副作用说明】：刷新 `cachedInterplanetaryWindow` 与 `interplanetaryWindowError`。
    public func updateInterplanetaryParameters(targetPlanetID: String? = nil, parkingAltitudeKm: Double? = nil) {
        if let targetPlanetID {
            selectedTargetPlanetID = targetPlanetID
        }
        if let parkingAltitudeKm, parkingAltitudeKm.isFinite {
            departureParkingAltKm = min(1_200.0, max(180.0, parkingAltitudeKm))
        }
        recomputeInterplanetaryWindowCache()
    }

    /// 【业务意图】：更新引力弹弓实验室的行星、近拱点倍率或飞越侧别，并通过外观服务重新评估日心速度增量。
    /// 【边界条件】：近拱点倍率钳制在 `[1.2, 16.0]`。
    /// 【副作用说明】：刷新 `cachedGravityAssistResult` 与 `gravityAssistError`。
    public func updateGravityAssistParameters(
        flybyPlanetID: String? = nil,
        periapsisScale: Double? = nil,
        assistSide: GravityAssistSide? = nil
    ) {
        if let flybyPlanetID {
            selectedFlybyPlanetID = flybyPlanetID
        }
        if let periapsisScale, periapsisScale.isFinite {
            flybyPeriapsisScale = min(16.0, max(1.2, periapsisScale))
        }
        if let assistSide {
            self.assistSide = assistSide
        }
        recomputeGravityAssistCache()
    }

    /// 【业务意图】：更新双椭圆转移中间远拱点倍率并重新扫描 11.94 盈亏平衡曲线。
    /// 【边界条件】：倍率钳制在 `[1.2, 6.0]`。
    /// 【副作用说明】：刷新 `cachedBiEllipticSweep` 与 `biEllipticSweepError`。
    public func updateIntermediateApoapsisMultiplier(_ multiplier: Double) {
        guard multiplier.isFinite else { return }
        intermediateApoapsisMultiplier = min(6.0, max(1.2, multiplier))
        recomputeBiEllipticSweepCache()
    }

    /// 【业务意图】：更新联合倾角平面优化实验室的目标倾角改变量并通过外观服务计算最优分段脉冲策略。
    /// 【边界条件】：倾角钳制在 `[0.0°, 60.0°]`。
    /// 【副作用说明】：刷新 `cachedPlaneChangeOptimization` 与 `planeChangeError`。
    public func updateTargetPlaneChangeDeg(_ degrees: Double) {
        guard degrees.isFinite else { return }
        targetPlaneChangeDeg = min(60.0, max(0.0, degrees))
        recomputePlaneChangeOptimizationCache()
    }

    /// 【业务意图】：更新奥伯特深井点火曲线测试脉冲并刷新高度效率采样点列。
    /// 【边界条件】：脉冲钳制在 `[200, 4,000] m/s`。
    /// 【副作用说明】：刷新 `cachedOberthCurveSamples`。
    public func updateOberthBurnDeltaV(_ deltaV: Double) {
        guard deltaV.isFinite else { return }
        oberthBurnDeltaV = min(4_000.0, max(200.0, deltaV))
        recomputeOberthCurveCache()
    }

    private func buildManeuverComparison(
        for result: OrbitalSimulationResult,
        progradeBurnDeltaV: Double
    ) -> OrbitalManeuverComparisonModel {
        let body = result.centralBody
        let r1 = max(body.equatorialRadiusMeters + 120_000.0, result.finalGeometry.periapsisRadiusMeters)
        let apo = result.finalGeometry.apoapsisRadiusMeters ?? (r1 * 6.22)
        let r2 = max(r1 * 1.15, apo)
        let rb = max(r2 * 2.0, r1 * 24.0)

        let biPlan: BiEllipticTransferPlan?
        do {
            biPlan = try facade.planBiEllipticTransfer(
                initialAltitudeMeters: r1 - body.equatorialRadiusMeters,
                targetAltitudeMeters: r2 - body.equatorialRadiusMeters,
                intermediateAltitudeMeters: rb - body.equatorialRadiusMeters,
                centralBodyID: body.id
            )
        } catch {
            biPlan = nil
        }

        let oberth: OberthEffectAnalysis?
        do {
            oberth = try facade.analyzeOberthEffect(
                deepWellRadiusMeters: r1,
                highAltitudeRadiusMeters: max(r1 * 2.0, r2),
                burnDeltaVMetersPerSec: max(200.0, abs(progradeBurnDeltaV)),
                centralBodyRadiusMeters: body.equatorialRadiusMeters,
                gravitationalParameterMu: result.missionProfile.initialElements.gravitationalParameterMu
            )
        } catch {
            oberth = nil
        }

        return OrbitalManeuverComparisonModel.make(
            initialRadiusMeters: r1,
            targetRadiusMeters: r2,
            biEllipticPlan: biPlan,
            oberthAnalysis: oberth
        )
    }

    private func recomputeStaticAstroLabCaches() {
        recomputeInterplanetaryWindowCache()
        recomputeGravityAssistCache()
        recomputeBiEllipticSweepCache()
        recomputePlaneChangeOptimizationCache()
    }

    private func recomputeBodyDependentAstroLabCaches() {
        recomputePhasingLabCache()
        recomputeLambertLabCache(recomputeSweep: true)
        recomputeOberthCurveCache()
    }

    private func recomputePhasingLabCache() {
        let body = activeCentralBody
        let orbitRadius = max(
            body.equatorialRadiusMeters + 220_000.0,
            workbenchState.missionProfile.initialElements.semiMajorAxisMeters
        )
        let safeLeadDeg = abs(phasingLeadAngleDeg) < 0.5 ? (phasingLeadAngleDeg >= 0 ? 1.0 : -1.0) : phasingLeadAngleDeg
        let leadRad = AngleHelper.degreesToRadians(safeLeadDeg)

        do {
            cachedPhasingPlan = try facade.planPhasingRendezvous(
                orbitRadiusMeters: orbitRadius,
                targetLeadAngleRad: leadRad,
                phasingOrbitsCount: phasingLapsCount,
                centralBodyRadiusMeters: body.equatorialRadiusMeters,
                gravitationalParameterMu: body.gravitationalParameterMu
            )
            phasingLabErrorMessage = nil
        } catch {
            cachedPhasingPlan = nil
            phasingLabErrorMessage = error.localizedDescription
        }
    }

    private func recomputeLambertLabCache(recomputeSweep: Bool) {
        let body = activeCentralBody
        let minSafeKm = (body.equatorialRadiusMeters + 160_000.0) / 1_000.0
        let maxR2Km = max(minSafeKm + 8_000.0, (body.equatorialRadiusMeters * 9.5) / 1_000.0)
        let r1Km = min(maxR2Km * 0.85, max(minSafeKm, lambertInitialRadiusKm))
        let r2Km = min(maxR2Km, max(minSafeKm, lambertTargetRadiusKm))

        cachedLambertEvaluation = evaluateLambertSnapshot(
            centralBody: body,
            r1Km: r1Km,
            r2Km: r2Km,
            phaseDeg: lambertPhaseAngleDeg,
            tofMinutes: lambertTimeOfFlightMinutes,
            isRetrograde: lambertIsRetrograde,
            includeArcSamples: true
        )

        if recomputeSweep {
            let minTof = 20.0
            let maxTof = 480.0
            let sampleCount = 26
            var sweepResult: [LambertSweepPoint] = []
            sweepResult.reserveCapacity(sampleCount)

            for index in 0..<sampleCount {
                let fraction = Double(index) / Double(sampleCount - 1)
                let tof = minTof + fraction * (maxTof - minTof)
                let evaluated = evaluateLambertSnapshot(
                    centralBody: body,
                    r1Km: r1Km,
                    r2Km: r2Km,
                    phaseDeg: lambertPhaseAngleDeg,
                    tofMinutes: tof,
                    isRetrograde: lambertIsRetrograde,
                    includeArcSamples: false
                )
                if evaluated.errorMessage == nil && evaluated.totalDeltaVMps.isFinite && evaluated.totalDeltaVMps < 80_000.0 {
                    sweepResult.append(
                        LambertSweepPoint(
                            id: index,
                            tofMinutes: tof,
                            departureDeltaV: evaluated.departureDeltaVMps,
                            arrivalDeltaV: evaluated.arrivalDeltaVMps,
                            totalDeltaV: evaluated.totalDeltaVMps,
                            eccentricity: evaluated.solution.transferElements.eccentricity
                        )
                    )
                }
            }
            cachedLambertSweepSamples = sweepResult
        }
    }

    private func evaluateLambertSnapshot(
        centralBody: OrbitalBody,
        r1Km: Double,
        r2Km: Double,
        phaseDeg: Double,
        tofMinutes: Double,
        isRetrograde: Bool,
        includeArcSamples: Bool
    ) -> LambertEvaluatedModel {
        let mu = centralBody.gravitationalParameterMu
        let r1 = r1Km * 1_000.0
        let r2 = r2Km * 1_000.0
        let clampedPhase = abs(phaseDeg - 180.0) < 2.0 ? (phaseDeg >= 180.0 ? 182.0 : 178.0) : phaseDeg
        let phi = AngleHelper.degreesToRadians(clampedPhase)
        let tofSec = max(120.0, tofMinutes * 60.0)

        let pos1 = Vector3D(x: r1, y: 0.0, z: 0.0)
        let pos2 = Vector3D(x: r2 * cos(phi), y: r2 * sin(phi), z: 0.0)

        let vCirc1 = Vector3D(x: 0.0, y: sqrt(mu / r1), z: 0.0)
        let circArrDir = Vector3D(x: -sin(phi), y: cos(phi), z: 0.0) * (isRetrograde ? -1.0 : 1.0)
        let vCirc2 = circArrDir * sqrt(mu / r2)

        do {
            let solution = try facade.solveLambertUniversal(
                initialPositionMeters: pos1,
                finalPositionMeters: pos2,
                timeOfFlightSeconds: tofSec,
                gravitationalParameterMu: mu,
                isRetrograde: isRetrograde
            )
            let arcPoints: [Vector2D]
            if includeArcSamples {
                arcPoints = facade.sampleLambertArc(
                    initialPositionMeters: pos1,
                    finalPositionMeters: pos2,
                    departureVelocityMetersPerSec: solution.departureVelocityMetersPerSec,
                    gravitationalParameterMu: mu,
                    sampleCount: 65
                ).map { Vector2D(x: $0.x, y: $0.y) }
            } else {
                arcPoints = []
            }
            return LambertEvaluatedModel(
                solution: solution,
                departurePosMeters: pos1,
                arrivalPosMeters: pos2,
                circularDepartureVelMetersPerSec: vCirc1,
                circularArrivalVelMetersPerSec: vCirc2,
                departureBurnVector: solution.departureVelocityMetersPerSec - vCirc1,
                arrivalBurnVector: vCirc2 - solution.arrivalVelocityMetersPerSec,
                transferArcPointsMeters: arcPoints,
                errorMessage: nil
            )
        } catch {
            let fallbackElements = OrbitalElements(
                semiMajorAxisMeters: 0.5 * (r1 + r2),
                eccentricity: abs(r2 - r1) / max(1.0, r1 + r2),
                inclinationRad: 0.0,
                longitudeOfAscendingNodeRad: 0.0,
                argumentOfPeriapsisRad: 0.0,
                meanAnomalyAtEpochRad: 0.0,
                gravitationalParameterMu: mu
            )
            let fallbackSolution = LambertTransferSolution(
                departureVelocityMetersPerSec: vCirc1,
                arrivalVelocityMetersPerSec: vCirc2,
                transferElements: fallbackElements,
                transferAngleRad: phi,
                iterations: 0,
                timeResidualSeconds: 0.0
            )
            return LambertEvaluatedModel(
                solution: fallbackSolution,
                departurePosMeters: pos1,
                arrivalPosMeters: pos2,
                circularDepartureVelMetersPerSec: vCirc1,
                circularArrivalVelMetersPerSec: vCirc2,
                departureBurnVector: .zero,
                arrivalBurnVector: .zero,
                transferArcPointsMeters: [],
                errorMessage: error.localizedDescription
            )
        }
    }

    private func recomputeInterplanetaryWindowCache() {
        let earth = OrbitalBodyCatalog.earth
        let target = OrbitalBodyCatalog.body(id: selectedTargetPlanetID) ?? OrbitalBodyCatalog.mars
        do {
            cachedInterplanetaryWindow = try facade.planInterplanetaryWindow(
                departureBody: earth,
                arrivalBody: target,
                departureParkingAltitudeMeters: departureParkingAltKm * 1_000.0
            )
            interplanetaryWindowError = nil
        } catch {
            cachedInterplanetaryWindow = nil
            interplanetaryWindowError = error.localizedDescription
        }
    }

    private func recomputeGravityAssistCache() {
        let planet = OrbitalBodyCatalog.body(id: selectedFlybyPlanetID) ?? OrbitalBodyCatalog.jupiter
        let sunMu = AstronomicalConstants.solarGravitationalParameterMu
        let rPlanet = planet.nominalElements.semiMajorAxisMeters
        let vCircular = sqrt(sunMu / max(1.0e8, rPlanet))
        let vPlanet = Vector3D(x: 0.0, y: vCircular, z: 0.0)
        let vIncoming = Vector3D(x: -vCircular * 0.42, y: vCircular * 0.68, z: 0.0)
        let periAltMeters = planet.equatorialRadiusMeters * max(0.2, flybyPeriapsisScale - 1.0)

        do {
            cachedGravityAssistResult = try facade.analyzeGravityAssist(
                flybyBody: planet,
                periapsisAltitudeMeters: periAltMeters,
                planetHeliocentricVelocityMetersPerSec: vPlanet,
                incomingHeliocentricVelocityMetersPerSec: vIncoming,
                assistSide: assistSide
            )
            gravityAssistError = nil
        } catch {
            cachedGravityAssistResult = nil
            gravityAssistError = error.localizedDescription
        }
    }

    private func recomputeBiEllipticSweepCache() {
        let earthR = AstronomicalConstants.earthEquatorialRadiusMeters + 250_000.0
        let ratios = stride(from: 2.0, through: 24.0, by: 1.0).map { $0 }
        do {
            cachedBiEllipticSweep = try facade.sweepBiEllipticVsHohmann(
                initialRadiusMeters: earthR,
                targetRadiusRatios: ratios,
                intermediateMultiplierOverTarget: intermediateApoapsisMultiplier
            )
            biEllipticSweepError = nil
        } catch {
            cachedBiEllipticSweep = []
            biEllipticSweepError = error.localizedDescription
        }
    }

    private func recomputePlaneChangeOptimizationCache() {
        let r1 = AstronomicalConstants.earthEquatorialRadiusMeters + 250_000.0
        let r2 = 42_164_169.0
        do {
            cachedPlaneChangeOptimization = try facade.optimizeCombinedTransferAndPlaneChange(
                initialRadiusMeters: r1,
                targetRadiusMeters: r2,
                inclinationChangeRad: AngleHelper.degreesToRadians(targetPlaneChangeDeg),
                biEllipticApoapsisMultiplier: 3.5
            )
            planeChangeError = nil
        } catch {
            cachedPlaneChangeOptimization = nil
            planeChangeError = error.localizedDescription
        }
    }

    private func recomputeOberthCurveCache() {
        let body = activeCentralBody
        let rMin = body.equatorialRadiusMeters + 180_000.0
        let rMax = rMin * 8.0
        cachedOberthCurveSamples = facade.sampleOberthCurve(
            minRadiusMeters: rMin,
            maxRadiusMeters: rMax,
            burnDeltaVMetersPerSec: oberthBurnDeltaV,
            sampleCount: 28,
            centralBodyRadiusMeters: body.equatorialRadiusMeters,
            gravitationalParameterMu: body.gravitationalParameterMu
        )
    }

    private func refreshRocheBalanceSnapshot(for result: OrbitalSimulationResult) {
        rocheBalanceSnapshot = OrbitalRocheBalanceSnapshot.evaluate(
            primaryBody: result.centralBody,
            periapsisRadiusMeters: result.finalGeometry.periapsisRadiusMeters,
            satelliteDensityGPerCm3: rocheSatelliteDensityGPerCm3
        ) { [facade] primaryMassKg, primaryRadiusMeters, periapsisRadiusMeters, satelliteDensityGPerCm3 in
            facade.evaluateRocheLimitBalance(
                primaryMassKg: primaryMassKg,
                primaryRadiusMeters: primaryRadiusMeters,
                periapsisRadiusMeters: periapsisRadiusMeters,
                satelliteDensityGPerCm3: satelliteDensityGPerCm3
            )
        }
    }

    private func ensureLagrangeOverlayComputed() {
        if let existing = lagrangeOverlayModel, existing.system.id == selectedLagrangeSystem.id {
            return
        }
        let grid = facade.computeLagrangeField(system: selectedLagrangeSystem, gridResolution: 60)
        lagrangeOverlayModel = OrbitalLagrangeOverlayModel.build(from: grid) { [facade] fieldGrid, targetCJ in
            facade.extractLagrangeZeroVelocityContours(grid: fieldGrid, jacobiLevelCJ: targetCJ)
        }
    }

    private func startPlayback() {
        playbackTask?.cancel()
        if workbenchState.scrubberFraction >= 0.995 {
            updateScrubberFraction(0.0)
        }
        isPlaying = true
        playbackTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(nanoseconds: 33_333_333)
                } catch {
                    break
                }
                guard let self, !Task.isCancelled, self.isPlaying else { break }
                let baseCycleSeconds = 18.0
                let deltaFraction = (0.0333 * self.playbackSpeed.rawValue) / baseCycleSeconds
                var next = self.workbenchState.scrubberFraction + deltaFraction
                if next >= 1.0 {
                    next -= 1.0
                }
                self.updateScrubberFraction(next)
            }
        }
    }

    private func schedulePersistWorkbenchState() {
        let snapshot = workbenchState
        persistenceTask?.cancel()
        persistenceTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: 250_000_000)
                guard !Task.isCancelled, let self else { return }
                try await self.facade.saveWorkbenchState(snapshot)
            } catch is CancellationError {
                return
            } catch {
                self?.lastErrorMessage = error.localizedDescription
            }
        }
    }

    private func clampDeltaV(_ dv: Double, maxMagnitude: Double = 6_000.0) -> Double {
        guard dv.isFinite else { return 0.0 }
        return min(maxMagnitude, max(-maxMagnitude, dv))
    }
}
