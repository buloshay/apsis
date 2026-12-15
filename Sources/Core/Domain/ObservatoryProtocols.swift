import Foundation

/// 【职责说明】：标识观测台各类交互操作触发的物理触觉震动波形语义类型。
/// 【设计模式】：策略键枚举（Tactile Cue Strategy Key）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum TactileCueKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 轨道发动机点火瞬间的冲量重击与短促余震。
    case orbitalBurnImpulse
    /// 游标卡尺、旋转刻度盘与角度对齐的机械棘轮微颤。
    case vernierSnapDetent
    /// 故障验尸检测到异常遥测或非法跃迁时的双脉冲警示。
    case faultHazardPulse
    /// 锁定直觉押注或达成实验谓词时的清脆确认点按。
    case predicateLockConfirm
    /// 完成费曼第 5 阶段掌握认证的渐强礼赞波形。
    case masteryCelebration
    /// 光学长凳达到衍射极限对焦峰值时的柔和阻尼锁定触感。
    case opticalFocusLock
}

/// 【职责说明】：描述平台无关的单个触觉激励事件包络参数，隔离底层 `CoreHaptics` 类型依赖。
/// 【设计模式】：硬件无关触觉事件指令（Hardware-Agnostic DTO）。
/// 【设计原则】：遵循依赖倒置原则(DIP)。
public struct TactileEventSpec: Sendable, Codable, Equatable, Hashable {
    /// 相对波形起点的延迟时间（单位：秒）。
    public let relativeTimeSeconds: Double
    /// 事件持续时长（连续波形为正，瞬态点按可为 `0.03` 秒）。
    public let durationSeconds: Double
    /// 是否为瞬态敲击（`false` 代表连续振动）。
    public let isTransient: Bool
    /// 归一化强度（`0.0 ~ 1.0`）。
    public let intensity: Double
    /// 归一化锐度/清脆度（`0.0 ~ 1.0`）。
    public let sharpness: Double

    /// 【业务意图】：构建跨平台触觉波形指令段。
    /// 【边界条件】：所有强度、锐度参数自动钳制在 `[0.0, 1.0]`，时间非负。
    /// 【副作用说明】：无。
    public init(
        relativeTimeSeconds: Double,
        durationSeconds: Double,
        isTransient: Bool,
        intensity: Double,
        sharpness: Double
    ) {
        self.relativeTimeSeconds = max(0.0, relativeTimeSeconds)
        self.durationSeconds = max(0.01, durationSeconds)
        self.isTransient = isTransient
        self.intensity = min(1.0, max(0.0, intensity))
        self.sharpness = min(1.0, max(0.0, sharpness))
    }
}

/// 【职责说明】：标识程序化声学合成引擎支持的非语音观测台声学反馈类型。
/// 【设计模式】：声学事件枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum AcousticCueKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 清脆黄铜游标卡尺滴答声。
    case caliperTick
    /// 推进器点火低频共振包络声。
    case thrusterBurn
    /// 光学对焦达成谐波泛音提示。
    case focusHarmonic
    /// 故障警报不协和双音程提示。
    case faultChime
    /// 掌握认证上行五度/八度和弦鸣响。
    case masteryChord
}

/// 【职责说明】：为触觉波形策略族定义统一构造接口，遵循开闭原则扩展新触感模式。
/// 【设计模式】：策略模式（GoF Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)。
public protocol TactileWaveformStrategy: Sendable {
    /// 本策略服务的触觉提示类型。
    var cueKind: TactileCueKind { get }

    /// 【业务意图】：按外部缩放强度生成一组有序触觉激励原语序列。
    /// 【边界条件】：`intensity` 应在 `0.0 ~ 1.0` 之间。
    /// 【副作用说明】：纯函数，无硬件访问。
    func buildEventSpecs(intensity: Double) -> [TactileEventSpec]
}

/// 【职责说明】：隔离物理触觉引擎的具体硬件实现，支持真实设备和静默测试替身无缝互换。
/// 【设计模式】：桥梁与接口隔离抽象（ISP + DIP）。
/// 【设计原则】：遵循接口隔离原则(ISP)与里氏替换原则(LSP)。
public protocol TactileEngineProtocol: Sendable {
    /// 指示当前设备硬件或替身是否支持触觉回放。
    var isHardwareSupported: Bool { get }

    /// 【业务意图】：预热触觉引擎底层会话，消除首次触发延迟。
    /// 【边界条件】：模拟器或静默实现应保证安全零报错返回。
    /// 【副作用说明】：可能唤醒系统触觉音频会话。
    func prepare() async

    /// 【业务意图】：动态启用或停用触觉反馈执行开关。
    /// 【边界条件】：在无触觉硬件环境或单元测试替身中安全持久化开关状态而不触发异常。
    /// 【副作用说明】：更新引擎内部启用状态，停用后不再向硬件提交触觉模式。
    func setEnabled(_ enabled: Bool) async

    /// 【业务意图】：按语义类型与强度缩放播放触觉反馈。
    /// 【边界条件】：禁用或硬件不支持时应静默退化，不向 UI 抛出阻断异常。
    /// 【副作用说明】：触发物理马达振动或记录测试事件。
    func playCue(_ cue: TactileCueKind, intensity: Double) async
}

/// 【职责说明】：隔离程序化音频合成器与底层 `AVAudioEngine`，支持零外置音频文件合成播放。
/// 【设计模式】：接口隔离与设备适配抽象（ISP + Adapter）。
/// 【设计原则】：遵循接口隔离原则(ISP)与里氏替换原则(LSP)。
public protocol AcousticSynthProtocol: Sendable {
    /// 指示声学输出管道是否已就绪。
    var isAudioAvailable: Bool { get async }

    /// 【业务意图】：初始化程序化音色缓冲与音频节点。
    /// 【边界条件】：在无音频硬件 CI 环境安全降级。
    /// 【副作用说明】：可能配置本地 `AVAudioEngine`。
    func prepare() async

    /// 【业务意图】：动态启用或停用程序化声学合成输出，并在停用时立即停止活跃发音节点。
    /// 【边界条件】：未建立底层音频管线时安全无操作返回。
    /// 【副作用说明】：变更引擎启停标志并在禁用时静音停止节点。
    func setEnabled(_ enabled: Bool) async

    /// 【业务意图】：合成立即播放的泛音包络提示声。
    /// 【边界条件】：基频限制在可听频域内，振幅钳制在 `[0.0, 1.0]`。
    /// 【副作用说明】：播放合成 PCM 缓冲声响。
    func playHarmonicCue(_ cue: AcousticCueKind, frequencyHz: Double, amplitude: Double) async

    /// 【业务意图】：立即停止当前全部发声节点（例如关闭开关或切换页面时）。
    /// 【边界条件】：未运行音频引擎时安全无操作。
    /// 【副作用说明】：停止播放器节点。
    func stopAll() async
}

/// 【职责说明】：隔离草稿与三大学科工作台暂存状态读写能力，避免消费方依赖无关存储接口。
/// 【设计模式】：接口隔离存储切面（ISP Persistence Slice）。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol DraftPersisting: Sendable {
    /// 保存指定课程的费曼复述草稿及最近选择的受众画像。
    func saveTeachBackDraft(_ draft: String, lessonID: String, audience: AudienceProfile) async throws
    /// 读取指定课程的暂存草稿（含受众画像）。
    func loadTeachBackDraft(lessonID: String) async throws -> (draft: String, audience: AudienceProfile)?
    /// 保存轨道工作台完整控制状态。
    func saveOrbitalWorkbenchState(_ state: OrbitalWorkbenchState) async throws
    /// 读取轨道工作台持久化状态。
    func loadOrbitalWorkbenchState() async throws -> OrbitalWorkbenchState?
    /// 保存天球实验室控制状态。
    func saveCelestialRigState(_ state: CelestialRigState) async throws
    /// 读取天球实验室持久化状态。
    func loadCelestialRigState() async throws -> CelestialRigState?
    /// 保存光学长凳当前光学镜组与焦平面状态。
    func saveOpticalTrain(_ train: OpticalTrain) async throws
    /// 读取光学长凳持久化镜组配置。
    func loadOpticalTrain() async throws -> OpticalTrain?
}

/// 【职责说明】：隔离间隔复习记忆卡片与校准统计样本持久化操作。
/// 【设计模式】：接口隔离存储切面（ISP Persistence Slice）。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol RecallPersisting: Sendable {
    /// 全量覆盖保存记忆卡片集合。
    func saveRecallCards(_ cards: [RecallCard]) async throws
    /// 读取全部记忆卡片。
    func loadRecallCards() async throws -> [RecallCard]
    /// 插入或更新单张记忆卡片。
    func upsertRecallCard(_ card: RecallCard) async throws
    /// 追加一条置信度校准样本记录。
    func appendCalibrationSample(_ sample: CalibrationSampleRecord) async throws
    /// 读取全部置信度校准记录。
    func loadCalibrationSamples() async throws -> [CalibrationSampleRecord]
}

/// 【职责说明】：隔离应用主题及全局偏好设置读写操作。
/// 【设计模式】：接口隔离存储切面（ISP Persistence Slice）。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol SettingsPersisting: Sendable {
    /// 持久化用户全局观测台偏好设置。
    func saveSettings(_ settings: ObservatorySettings) async throws
    /// 读取用户全局偏好设置，未初始化时返回 `nil` 或默认配置。
    func loadSettings() async throws -> ObservatorySettings?
}

/// 【职责说明】：隔离 36 课费曼学习阶段进度档案的保存与加载契约。
/// 【设计模式】：接口隔离存储切面（ISP Persistence Slice）。
/// 【设计原则】：遵循接口隔离原则(ISP)与依赖倒置原则(DIP)。
public protocol LessonProgressPersisting: Sendable {
    /// 保存单节课程的最新 5 阶段流转记录。
    func saveLessonProgress(_ record: LessonProgressRecord) async throws
    /// 加载单节课程进度记录。
    func loadLessonProgress(lessonID: String) async throws -> LessonProgressRecord?
    /// 加载全部课程的进度映射字典。
    func loadAllLessonProgress() async throws -> [String: LessonProgressRecord]
}

/// 【职责说明】：聚合所有细粒度持久化切面接口并提供完整归档导出与重置能力，供组合根注入。
/// 【设计模式】：仓库模式（Repository Facade Protocol）。
/// 【设计原则】：遵循依赖倒置原则(DIP)、里氏替换原则(LSP)与接口隔离原则(ISP)。
public protocol ObservatoryRepositoryProtocol:
    DraftPersisting,
    RecallPersisting,
    SettingsPersisting,
    LessonProgressPersisting {
    /// 【业务意图】：将全部受保护的持久化切面打包导出为带 SHA-256 完整性信封的 JSON 数据。
    /// 【边界条件】：即使部分切面为空也能生成结构合法的归档字节流。
    /// 【副作用说明】：只读导出。
    func exportFullArchiveData() async throws -> Data

    /// 【业务意图】：清空仓库内所有课程进度、草稿、复习卡片、校准样本及设置。
    /// 【边界条件】：调用后应恢复纯净初始状态。
    /// 【副作用说明】：破坏性清除所有已存持久化文件及备份。
    func resetAllPersistedData() async throws
}

/// 【职责说明】：抽象桌面小组件快照同步行为，隔离主应用门面与 WidgetKit / App Group 实现细节。
/// 【设计模式】：桥接抽象接口（Bridge Interface）。
/// 【设计原则】：遵循依赖倒置原则(DIP)与最小知识原则(LoD)。
public protocol WidgetSnapshotSyncing: Sendable {
    /// 【业务意图】：推送最新统计快照至共享容器并触发小组件刷新。
    /// 【边界条件】：快照编码或存储失败时抛出错误。
    /// 【副作用说明】：更新共享文件或偏好并调用 `WidgetCenter`。
    func publishSnapshot(_ snapshot: ApsisWidgetSnapshot) async throws

    /// 【业务意图】：读取当前已发布的最新快照。
    /// 【边界条件】：无快照或格式损坏时返回 `nil`。
    /// 【副作用说明】：只读查询。
    func loadPublishedSnapshot() async -> ApsisWidgetSnapshot?

    /// 【业务意图】：删除已同步的小组件快照数据。
    /// 【边界条件】：文件不存在时安全返回。
    /// 【副作用说明】：移除共享持久化记录并通知刷新。
    func clearPublishedSnapshot() async throws

    /// 【业务意图】：显式通知系统刷新全部 Apsis 小组件时间线。
    /// 【边界条件】：无。
    /// 【副作用说明】：请求 WidgetKit 重载视图。
    func reloadWidgetTimelines() async
}

/// 扩展 `AppGroupWidgetBridge` 在主应用目标中无缝遵循 `WidgetSnapshotSyncing` 契约，
/// 同时保持其在 `ApsisWidgetExtension` 独立目标中的零耦合编译隔离。
extension AppGroupWidgetBridge: WidgetSnapshotSyncing {}

/// 【职责说明】：定义轨道力学数值与解析传播积分器的统一策略契约，支持开普勒解析、Verlet、RK4 与四阶吉田辛积分动态切换。
/// 【设计模式】：策略模式（GoF Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与里氏替换原则(LSP)。
public protocol OrbitalIntegratorStrategy: Sendable {
    /// 积分器种类标识。
    var kind: OrbitalIntegratorKind { get }
    /// 英文可读算法名称。
    var displayName: String { get }
    /// 数值截断误差阶数（如 2 或 4）。
    var accuracyOrder: Int { get }
    /// 是否属于保持相空间辛结构的几何保能量积分器。
    var isSymplectic: Bool { get }

    /// 【业务意图】：将轨道状态矢量向前推进单个离散时间步长 $\Delta t$。
    /// 【边界条件】：出现零距离奇异或发散时抛出 `ApsisError.numericalDivergence` / `.degenerateOrbit`。
    /// 【副作用说明】：纯函数，无副作用。
    func stepState(
        _ state: OrbitalStateVector,
        deltaTimeSeconds: Double,
        perturbingAcceleration: Vector3D
    ) throws -> OrbitalStateVector

    /// 【业务意图】：沿任务全时间跨度积分生成带能量/角动量监控与脉冲变轨节点应用的轨迹序列。
    /// 【边界条件】：步长非正或时长过短时自动回退合理安全采样步长，或抛出参数异常。
    /// 【副作用说明】：纯计算函数。
    func integrateTrajectory(
        initialState: OrbitalStateVector,
        durationSeconds: Double,
        stepSizeSeconds: Double,
        centralBodyRadiusMeters: Double,
        burnNodes: [ManeuverBurnNode]
    ) throws -> [OrbitalTrajectorySample]
}

/// 【职责说明】：定义天球地平坐标到标准化二维画布坐标的正向与逆向投影算法契约。
/// 【设计模式】：策略模式（GoF Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与里氏替换原则(LSP)。
public protocol SkyProjectionStrategy: Sendable {
    /// 投影类型标识。
    var kind: SkyProjectionKind { get }
    /// 英文可读投影名称。
    var displayName: String { get }

    /// 【业务意图】：将天体地平高度角与方位角投影为归一化画布点，若处于不可见背面半域则返回 `nil`。
    /// 【边界条件】：输入角度以度为单位，输出范围约为单位圆或标准矩形内。
    /// 【副作用说明】：纯几何计算。
    func project(
        altitudeDeg: Double,
        azimuthDeg: Double,
        centerAltitudeDeg: Double,
        centerAzimuthDeg: Double
    ) -> ProjectedSkyPoint?

    /// 【业务意图】：将用户手势点击的画布归一化坐标反算回天空地平高度与方位角，用于点选星体查验。
    /// 【边界条件】：若点位落在投影圆盘定义域之外返回 `nil`。
    /// 【副作用说明】：纯几何逆变换。
    func unproject(
        normalizedPoint: Vector2D,
        centerAltitudeDeg: Double,
        centerAzimuthDeg: Double
    ) -> (altitudeDeg: Double, azimuthDeg: Double)?
}

/// 【职责说明】：定义光学玻璃材料依据波长求解折射率与色散斜率的物理公式契约（Sellmeier 三项式方程）。
/// 【设计模式】：策略模式（GoF Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public protocol OpticalDispersionStrategy: Sendable {
    /// 对应光学玻璃牌号枚举。
    var glassKind: OpticalGlassKind { get }

    /// 【业务意图】：依据 Sellmeier 色散方程计算指定单色光波长（nm）在玻璃中的折射率 $n(\lambda)$。
    /// 【边界条件】：波长超出有效物理透射波段时抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯数学函数。
    func refractiveIndex(wavelengthNanometers: Double) throws -> Double

    /// 【业务意图】：求折射率对波长的导数 $dn / d\lambda$（用于色差分析与群速度计算）。
    /// 【边界条件】：同 `refractiveIndex` 波长边界约束。
    /// 【副作用说明】：纯数学函数。
    func dispersionSlopePerNm(wavelengthNanometers: Double) throws -> Double

    /// 【业务意图】：求解折射率对波长的二阶色散导数 $d^2n / d\lambda^2$（单位：$\mathrm{nm}^{-2}$），用于群速度色散分析。
    /// 【边界条件】：波长超出有效物理透射波段时抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯数学函数。
    func secondDispersionDerivativePerNm2(wavelengthNanometers: Double) throws -> Double

    /// 【业务意图】：计算波包脉冲展宽群速度色散参数 $\mathrm{GVD}$（单位：$\mathrm{fs^2 / mm}$）。
    /// 【边界条件】：波长超出有效物理透射波段时抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯数学函数。
    func groupVelocityDispersionFs2PerMm(wavelengthNanometers: Double) throws -> Double

    /// 返回标准阿贝数 $V_d$。
    func abbeNumberVd() -> Double
}

/// 【职责说明】：承载受众适配评分策略对文本篇幅、句长及术语容忍度的评估细节。
/// 【设计模式】：策略输出值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AudienceToneEvaluation: Sendable, Codable, Equatable {
    /// 被测听众画像。
    public let audience: AudienceProfile
    /// 篇幅适应度分值（`0.0 ~ 1.0`）。
    public let wordCountAdequacy: Double
    /// 句式简洁度评分（`0.0 ~ 1.0`）。
    public let sentenceClarityFactor: Double
    /// 应当施加的术语惩罚放大系数。
    public let jargonPenaltyMultiplier: Double
    /// 受众期望的最小因果逻辑连词数量。
    public let requiredCausalBridgeCount: Int
    /// 面向受众风格的英文改善提示列表。
    public let guidanceNotes: [String]

    /// 【业务意图】：构造受众风格评测结果。
    /// 【边界条件】：各项分数钳制至 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        audience: AudienceProfile,
        wordCountAdequacy: Double,
        sentenceClarityFactor: Double,
        jargonPenaltyMultiplier: Double,
        requiredCausalBridgeCount: Int,
        guidanceNotes: [String]
    ) {
        self.audience = audience
        self.wordCountAdequacy = min(1.0, max(0.0, wordCountAdequacy))
        self.sentenceClarityFactor = min(1.0, max(0.0, sentenceClarityFactor))
        self.jargonPenaltyMultiplier = max(0.1, jargonPenaltyMultiplier)
        self.requiredCausalBridgeCount = max(0, requiredCausalBridgeCount)
        self.guidanceNotes = guidanceNotes
    }
}

/// 【职责说明】：定义不同目标受众（中学生、天文爱好者、任务控制同行）的费曼语言风格评判策略。
/// 【设计模式】：策略模式（GoF Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)。
public protocol FeynmanAudienceRubricStrategy: Sendable {
    /// 当前策略代表的听众画像。
    var audience: AudienceProfile { get }
    /// 允许未加界定直接出现的高阶术语容忍上限。
    var undefendedJargonCeiling: Int { get }
    /// 对未界定术语扣除分值的乘数权重。
    var jargonPenaltyMultiplier: Double { get }

    /// 【业务意图】：根据课程基准因果桥要求计算该受众所需的最小因果连词数量。
    /// 【边界条件】：至少返回 `1`。
    /// 【副作用说明】：纯函数。
    func requiredCausalBridgeCount(baseMinimum: Int) -> Int

    /// 【业务意图】：评估复述文本的字数、平均句长与术语密度是否契合目标受众理解水平。
    /// 【边界条件】：支持零词或超长文本输入。
    /// 【副作用说明】：纯函数。
    func evaluateTone(
        wordCount: Int,
        averageSentenceWords: Double,
        undefendedJargonCount: Int
    ) -> AudienceToneEvaluation
}

/// 【职责说明】：抽象费曼清晰度诊断评测器接口，将纯文本离线分析引擎与 UI 教练视图解耦。
/// 【设计模式】：接口隔离与依赖倒置抽象（ISP + DIP）。
/// 【设计原则】：遵循依赖倒置原则(DIP)。
public protocol FeynmanClarityEvaluating: Sendable {
    /// 【业务意图】：基于给定课程评分标准与目标受众对学习者英文复述草稿执行确定性因果与反敷衍分析。
    /// 【边界条件】：空草稿或纯空白串必须返回零分并给出清晰缺项提示，绝不崩溃。
    /// 【副作用说明】：纯函数，无外部 I/O 或非确定网络调用。
    func evaluate(
        explanation: String,
        lesson: FeynmanLesson,
        audience: AudienceProfile,
        evaluatedAt: Date
    ) -> ClarityDiagnosticReport
}

/// 【职责说明】：定义间隔重复记忆调度算法契约（如 FSRS v4.5 稳定性-可回忆性模型）。
/// 【设计模式】：策略模式（GoF Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与可测试时间注入原则。
public protocol SpacedRecallStrategy: Sendable {
    /// 调度策略名称（如 `"FSRS v4.5"`）。
    var algorithmName: String { get }

    /// 【业务意图】：根据本次评分与复习间隔更新记忆卡片的稳定性 $S$、难度 $D$ 及下次到期时间。
    /// 【边界条件】：保证新卡片与再学习卡片均产生合法单调未来复习日期。
    /// 【副作用说明】：纯值转换，返回更新后的新 `RecallCard`。
    func scheduleNextReview(
        card: RecallCard,
        grade: RecallGrade,
        confidencePercent: Int?,
        reviewDate: Date
    ) -> RecallCard

    /// 【业务意图】：计算卡片在指定查询日期的瞬时预期可回忆率 $R(t, S) \in [0, 1]$。
    /// 【边界条件】：新卡片或尚未计算稳定性时返回 `1.0`；过去日期保护至非负。
    /// 【副作用说明】：纯函数。
    func retrievability(card: RecallCard, at date: Date) -> Double

    /// 【业务意图】：预估若学习者此刻点击各评分按钮（Again/Hard/Good/Easy）对应的下次间隔天数。
    /// 【边界条件】：始终返回非负有限天数。
    /// 【副作用说明】：纯函数。
    func previewIntervalDays(
        for card: RecallCard,
        grade: RecallGrade,
        reviewDate: Date
    ) -> Double
}
