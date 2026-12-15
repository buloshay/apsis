import Foundation

/// 【职责说明】：封装光学工作台的可逆命令状态快照（镜组配置、表面装调扰动及当前激活故障 ID），直接配合 `ValueSnapshotCommand` 实现撤销/重做。
/// 【设计模式】：备忘录值对象（Memento State Snapshot）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义不可变传递规范。
public struct OpticalTrainCommandState: Sendable, Codable, Equatable {
    /// 光学望远镜系统配置。
    public let train: OpticalTrain
    /// 按表面 ID 索引的装调偏心、倾角与蜘蛛筋扰动字典。
    public let perturbations: [UUID: OpticalSurfacePerturbation]
    /// 当前注入的故障场景编号（无故障时为 `nil`）。
    public let activeFaultID: String?

    /// 【业务意图】：构造用于撤销/重做栈的光学系统完整状态快照。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        train: OpticalTrain,
        perturbations: [UUID: OpticalSurfacePerturbation] = [:],
        activeFaultID: String? = nil
    ) {
        self.train = train
        self.perturbations = perturbations
        self.activeFaultID = activeFaultID
    }
}

/// 【职责说明】：描述从紫端至红端单色环带边缘光线焦点的色焦点位移样本点，用于色散二级光谱绘制。
/// 【设计模式】：只读光学分析值对象（Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 契约。
public struct OpticsSpectralFocusPoint: Sendable, Equatable, Identifiable {
    /// 采样单色光波长（nm）。
    public let wavelengthNm: Double
    /// 相对于绿光 $e$ 线（`546.07 nm`）的轴向焦距漂移量（mm）。
    public let focusShiftMM: Double

    /// 遵循 `Identifiable` 稳定标识符。
    public var id: Double { wavelengthNm }

    /// 【业务意图】：构造单色色焦移数据点。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(wavelengthNm: Double, focusShiftMM: Double) {
        self.wavelengthNm = wavelengthNm
        self.focusShiftMM = focusShiftMM
    }
}

/// 【职责说明】：描述给定入射角下的 S/P 偏振菲涅尔反射率曲线单个采样点。
/// 【设计模式】：只读光学值对象（Fresnel Curve Point DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 规范。
public struct OpticsFresnelCurvePoint: Sendable, Equatable {
    /// 入射角（度）。
    public let incidenceAngleDeg: Double
    /// TE（s 偏振）能量反射率（0.0 ~ 1.0）。
    public let reflectanceS: Double
    /// TM（p 偏振）能量反射率（0.0 ~ 1.0）。
    public let reflectanceP: Double

    /// 【业务意图】：构造偏振菲涅尔曲线样本。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(incidenceAngleDeg: Double, reflectanceS: Double, reflectanceP: Double) {
        self.incidenceAngleDeg = incidenceAngleDeg
        self.reflectanceS = reflectanceS
        self.reflectanceP = reflectanceP
    }
}

/// 【职责说明】：汇总单个入射角点的菲涅尔度量及 `0°..90°` 全角度响应曲线，使玻璃浏览器视图零数学计算直接渲染。
/// 【设计模式】：外观聚合曲线 DTO（Fresnel Profile Result DTO）。
/// 【设计原则】：遵循迪米特法则(LoD)。
public struct OpticsFresnelCurveResult: Sendable, Equatable {
    /// 当前选中入射角的详细菲涅尔反射、临界角及布儒斯特角分析指标。
    public let activeMetrics: FresnelInteractionMetrics
    /// `0°..90°` 等步长菲涅尔偏振反射率曲线点列。
    public let curvePoints: [OpticsFresnelCurvePoint]

    /// 【业务意图】：封装玻璃界面的即时菲涅尔评估与全角偏振曲线数据。
    /// 【边界条件】：`curvePoints` 覆盖 `[0, 90]` 度。
    /// 【副作用说明】：无。
    public init(activeMetrics: FresnelInteractionMetrics, curvePoints: [OpticsFresnelCurvePoint]) {
        self.activeMetrics = activeMetrics
        self.curvePoints = curvePoints
    }
}

/// 【职责说明】：封装二维双星艾里斑夫琅禾费衍射强度采样格子数据及角尺度元数据。
/// 【设计模式】：只读光场网格 DTO（2D PSF Grid DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，把耗时的贝塞尔函数网格求解移至核心门面。
public struct OpticsAiryFieldResult: Sendable, Equatable {
    /// 网格列数。
    public let columns: Int
    /// 网格行数。
    public let rows: Int
    /// 水平半跨度（角秒）。
    public let spanHalfArcsec: Double
    /// 经过非线性视觉动态范围压缩的 `[0, 1]` 感知光强数组（行优先存储）。
    public let normalizedPerceptualIntensities: [Double]
    /// 无中心遮拦（$\epsilon = 0$）参考一维艾里斑强度的相对曲线样本 `(radialDistanceMicrons, normalizedIntensity)`。
    public let idealUnobstructedRadialCurve: [OpticsSpectralFocusPoint]

    /// 【业务意图】：构造供二维 PSF 光场画布与遮拦对比剖面直接绘制的预计算样本集。
    /// 【边界条件】：`normalizedPerceptualIntensities.count == columns * rows`。
    /// 【副作用说明】：无。
    public init(
        columns: Int,
        rows: Int,
        spanHalfArcsec: Double,
        normalizedPerceptualIntensities: [Double],
        idealUnobstructedRadialCurve: [OpticsSpectralFocusPoint]
    ) {
        self.columns = columns
        self.rows = rows
        self.spanHalfArcsec = spanHalfArcsec
        self.normalizedPerceptualIntensities = normalizedPerceptualIntensities
        self.idealUnobstructedRadialCurve = idealUnobstructedRadialCurve
    }
}

/// 【职责说明】：承载空间频率归一化采样点下的理想圆孔 MTF、中心遮拦 MTF、系统综合调制传递函数及理想包围能量曲线。
/// 【设计模式】：只读光学分析值对象（MTF & EEF Result DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)。
public struct OpticsDiffractionMTFAndEEFResult: Sendable, Equatable {
    /// 【职责说明】：承载单个归一化空间频率下的理想无遮拦圆孔衍射、中心遮拦衍射及系统实测三维 MTF 调制传递函数对比样本。
    /// 【设计模式】：只读光学频率采样值对象（MTF Sample DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)与值语义并发安全规范。
    public struct MTFSample: Sendable, Equatable {
        /// 归一化空间频率 `0.0 ~ 1.0`。
        public let normalizedFrequency: Double
        /// 理想无遮拦圆孔衍射 MTF。
        public let idealCircularMTF: Double
        /// 存在中心副镜遮拦时的衍射极限 MTF。
        public let obstructedDiffractionMTF: Double
        /// 计入波前误差与几何弥散斑后的实测综合 MTF。
        public let systemActualMTF: Double

        /// 【业务意图】：构造单个空间频率点的三轨 MTF 样本。
        /// 【边界条件】：MTF 均处于 `[0, 1]` 范围。
        /// 【副作用说明】：无。
        public init(
            normalizedFrequency: Double,
            idealCircularMTF: Double,
            obstructedDiffractionMTF: Double,
            systemActualMTF: Double
        ) {
            self.normalizedFrequency = normalizedFrequency
            self.idealCircularMTF = idealCircularMTF
            self.obstructedDiffractionMTF = obstructedDiffractionMTF
            self.systemActualMTF = systemActualMTF
        }
    }

    /// 【职责说明】：描述给定焦面积分半径下的理想艾里衍射包围能量百分比与实际追迹点列图几何包围能量对比点。
    /// 【设计模式】：只读包围能量积分采样值对象（EEF Point DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)与值语义并发安全规范。
    public struct EEFPoint: Sendable, Equatable {
        /// 焦面半径（微米 $\mathrm{\mu m}$）。
        public let radiusMicrons: Double
        /// 理想艾里衍射包围能量百分比。
        public let idealAiryEEF: Double
        /// 实际几何追迹样本累积包围能量百分比。
        public let geometricSpotEEF: Double

        /// 【业务意图】：构造半径采样点的衍射极限与实测能量包围对比点。
        /// 【边界条件】：百分比处于 `[0, 1]`。
        /// 【副作用说明】：无。
        public init(radiusMicrons: Double, idealAiryEEF: Double, geometricSpotEEF: Double) {
            self.radiusMicrons = radiusMicrons
            self.idealAiryEEF = idealAiryEEF
            self.geometricSpotEEF = geometricSpotEEF
        }
    }

    /// 空间频率采样曲线序列。
    public let mtfSamples: [MTFSample]
    /// 径向包围能量分布对比序列。
    public let eefSamples: [EEFPoint]
    /// 当前光瞳口径与波长下的衍射截止空间频率（lp/mm）。
    public let diffractionCutoffLpPerMM: Double

    /// 【业务意图】：汇总一次 MTF 与包围能量曲线求解成果。
    /// 【边界条件】：序列均已排序；衍射截止频率保持正值。
    /// 【副作用说明】：无。
    public init(mtfSamples: [MTFSample], eefSamples: [EEFPoint], diffractionCutoffLpPerMM: Double) {
        self.mtfSamples = mtfSamples
        self.eefSamples = eefSamples
        self.diffractionCutoffLpPerMM = diffractionCutoffLpPerMM
    }
}

/// 【职责说明】：描述口径集光面积平方标度律对比面板中的单行基准望远镜项，预计算扣除非球面/副镜遮拦后的真实通光面积（$\mathrm{cm}^2$）。
/// 【设计模式】：只读集光口径比较条目 DTO（Aperture Bucket Row DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpticsApertureBucketRow: Sendable, Equatable, Identifiable {
    /// 对比项目唯一标识（如 `"eye"`, `"starter60"`, `"active"`, `"dob200"`）。
    public let id: String
    /// 英文可读口径标签。
    public let label: String
    /// 入瞳有效口径（mm）。
    public let diameterMM: Double
    /// 中心副镜遮拦直径比例（`0.0 ~ 0.85`）。
    public let obstructionRatio: Double
    /// 扣除中心遮拦后的有效通光面积（$\mathrm{cm}^2$）。
    public let effectiveCollectingAreaCm2: Double
    /// 是否代表当前工作台活跃望远镜系统。
    public let isActiveSystem: Bool

    /// 【业务意图】：构建单条望远镜集光口径对比快照。
    /// 【边界条件】：面积保证非负。
    /// 【副作用说明】：无。
    public init(
        id: String,
        label: String,
        diameterMM: Double,
        obstructionRatio: Double,
        effectiveCollectingAreaCm2: Double,
        isActiveSystem: Bool
    ) {
        self.id = id
        self.label = label
        self.diameterMM = diameterMM
        self.obstructionRatio = obstructionRatio
        self.effectiveCollectingAreaCm2 = max(0.0, effectiveCollectingAreaCm2)
        self.isActiveSystem = isActiveSystem
    }
}

/// 【职责说明】：封装望远镜集光面积（$D^2$ Photon Bucket）横向对比卡片所需全部定量物理量，消除视图层内联几何计算。
/// 【设计模式】：只读集光比对摘要 DTO（Aperture Bucket Comparison DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpticsApertureBucketComparison: Sendable, Equatable {
    /// 当前活跃系统入瞳口径（mm）。
    public let activeDiameterMM: Double
    /// 相对于 60 mm 入门折射镜的真实集光倍数。
    public let relativeVs60mmMultiplier: Double
    /// 当前系统的理论最高有效放大倍率（`2D` 经验物理限值）。
    public let maximumUsefulMagnification: Double
    /// 极限观测星等估计（mag）。
    public let theoreticalLimitingMagnitude: Double
    /// 四级标杆系统通光面积明细列表。
    public let rows: [OpticsApertureBucketRow]

    /// 【业务意图】：构建集光对比卡片完整渲染模型。
    /// 【边界条件】：列表按规范视觉对照顺序列出。
    /// 【副作用说明】：无。
    public init(
        activeDiameterMM: Double,
        relativeVs60mmMultiplier: Double,
        maximumUsefulMagnification: Double,
        theoreticalLimitingMagnitude: Double,
        rows: [OpticsApertureBucketRow]
    ) {
        self.activeDiameterMM = activeDiameterMM
        self.relativeVs60mmMultiplier = relativeVs60mmMultiplier
        self.maximumUsefulMagnification = maximumUsefulMagnification
        self.theoreticalLimitingMagnitude = theoreticalLimitingMagnitude
        self.rows = rows
    }
}

/// 【职责说明】：描述给定口径矢高曲率下某非球面圆锥常数的相对球面偏离矢高序列。
/// 【设计模式】：只读非球面矢高剖面 DTO（Conic Sagitta Profile DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpticsSagittaCurveSeries: Sendable, Equatable {
    /// 图例显示标签。
    public let label: String
    /// 圆锥常数 $K$。
    public let conicConstantK: Double
    /// 从 `-1.0` 到 `+1.0` 归一化孔径采样下的偏离微米值序列 `(rFrac, deltaUm)`。
    public let points: [OpticsSpectralFocusPoint]

    /// 【业务意图】：构造非球面矢高偏离一条对照曲线。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(label: String, conicConstantK: Double, points: [OpticsSpectralFocusPoint]) {
        self.label = label
        self.conicConstantK = conicConstantK
        self.points = points
    }
}

/// 【职责说明】：聚合单次光学实验台完整演算产生的全套光路轨迹、一阶 ABCD 参数、点列图、艾里斑曲线、双星分辨与像差诊断数据。
/// 【设计模式】：门面聚合输出值对象（Facade Aggregate Snapshot）。
/// 【设计原则】：遵循迪米特法则(LoD)与单一职责原则(SRP)，使上层 ViewModel 无需触及底层追迹引擎或色散注册表。
public struct OpticsWorkbenchSnapshot: Sendable, Codable, Equatable {
    /// 当前光学镜组与传感器配置。
    public let train: OpticalTrain
    /// 所属光学预设的英文教学说明书。
    public let presetDescriptor: OpticalPresetDescriptor
    /// 当前生效的光学表面装调扰动字典。
    public let perturbations: [UUID: OpticalSurfacePerturbation]
    /// 一阶高斯旁轴矩阵分析摘要。
    public let paraxialSummary: ParaxialSystemSummary
    /// 五大像差指标及马雷夏尔施特雷尔比评测。
    public let metrics: AberrationMetrics
    /// 按光波长索引的子午剖面光线束轨迹（用于长凳 2D 光路矢量绘制）。
    public let meridionalTracesByWavelength: [Double: [RayPathTrace]]
    /// 平铺后的全部子午光束轨迹阵列。
    public let allMeridionalTraces: [RayPathTrace]
    /// 二维探测器像面点列图采样点集（单位：$\mu\mathrm{m}$）。
    public let spotSamples: [SpotSamplePoint]
    /// 一阶贝塞尔艾里斑径向衍射光强曲线。
    public let airyProfile: [AiryProfilePoint]
    /// 双星极限分辨交叉重叠强度剖面。
    public let doubleStarProfile: DoubleStarResolutionAnalysis
    /// 天文目视观测性能（聚光力、极限星等、像面比例尺）。
    public let telescopePerformance: TelescopeObservingPerformance
    /// 主设计波长下的出瞳参考球面光程差波前分析。
    public let wavefrontOPD: WavefrontOPDSummary
    /// 多波长能量总透射效率（`0.0 ~ 1.0`）。
    public let bundleThroughput: Double
    /// 顺利到达探测器的采样光线总数。
    public let transmittedRayCount: Int
    /// 被光阑、副镜或蜘蛛架遮拦的光线数。
    public let vignettedRayCount: Int
    /// 因发生全内反射而中止透射的光线数。
    public let tirTerminatedCount: Int
    /// 当前激活的光学故障排查挑战（无故障时为 `nil`）。
    public let activeFaultScenario: OpticalFaultScenario?
    /// 当前搭配目镜焦距（单位：$\mathrm{mm}$）。
    public let eyepieceFocalLengthMM: Double
    /// 累计交互探索追迹步数（供 `interactiveExplorationRuns` 谓词验证）。
    public let explorationRunCount: Int
    /// 各追迹波长对应的标准线性 RGB 渲染色值映射。
    public let evaluatedWavelengthColors: [Double: SpectralRGBColor]

    /// 【业务意图】：构建光学长凳一站式聚合渲染与遥测快照。
    /// 【边界条件】：所有统计计数钳制非负。
    /// 【副作用说明】：无。
    public init(
        train: OpticalTrain,
        presetDescriptor: OpticalPresetDescriptor,
        perturbations: [UUID: OpticalSurfacePerturbation],
        paraxialSummary: ParaxialSystemSummary,
        metrics: AberrationMetrics,
        meridionalTracesByWavelength: [Double: [RayPathTrace]],
        allMeridionalTraces: [RayPathTrace],
        spotSamples: [SpotSamplePoint],
        airyProfile: [AiryProfilePoint],
        doubleStarProfile: DoubleStarResolutionAnalysis,
        telescopePerformance: TelescopeObservingPerformance,
        wavefrontOPD: WavefrontOPDSummary,
        bundleThroughput: Double,
        transmittedRayCount: Int,
        vignettedRayCount: Int,
        tirTerminatedCount: Int,
        activeFaultScenario: OpticalFaultScenario?,
        eyepieceFocalLengthMM: Double = 25.0,
        explorationRunCount: Int,
        evaluatedWavelengthColors: [Double: SpectralRGBColor]
    ) {
        self.train = train
        self.presetDescriptor = presetDescriptor
        self.perturbations = perturbations
        self.paraxialSummary = paraxialSummary
        self.metrics = metrics
        self.meridionalTracesByWavelength = meridionalTracesByWavelength
        self.allMeridionalTraces = allMeridionalTraces
        self.spotSamples = spotSamples
        self.airyProfile = airyProfile
        self.doubleStarProfile = doubleStarProfile
        self.telescopePerformance = telescopePerformance
        self.wavefrontOPD = wavefrontOPD
        self.bundleThroughput = min(1.0, max(0.0, bundleThroughput))
        self.transmittedRayCount = max(0, transmittedRayCount)
        self.vignettedRayCount = max(0, vignettedRayCount)
        self.tirTerminatedCount = max(0, tirTerminatedCount)
        self.activeFaultScenario = activeFaultScenario
        self.eyepieceFocalLengthMM = eyepieceFocalLengthMM
        self.explorationRunCount = max(0, explorationRunCount)
        self.evaluatedWavelengthColors = evaluatedWavelengthColors
    }

    /// 【业务意图】：保留全部光学追迹与性能分析结果并仅更新交互探索步数，避免前向编辑递增计数时重复执行全光线追迹。
    /// 【边界条件】：探索步数自动钳制非负；所有光束及波前结果完全保持不可变一致。
    /// 【副作用说明】：返回更新计数后的新快照值实例。
    public func withExplorationRunCount(_ count: Int) -> OpticsWorkbenchSnapshot {
        OpticsWorkbenchSnapshot(
            train: train,
            presetDescriptor: presetDescriptor,
            perturbations: perturbations,
            paraxialSummary: paraxialSummary,
            metrics: metrics,
            meridionalTracesByWavelength: meridionalTracesByWavelength,
            allMeridionalTraces: allMeridionalTraces,
            spotSamples: spotSamples,
            airyProfile: airyProfile,
            doubleStarProfile: doubleStarProfile,
            telescopePerformance: telescopePerformance,
            wavefrontOPD: wavefrontOPD,
            bundleThroughput: bundleThroughput,
            transmittedRayCount: transmittedRayCount,
            vignettedRayCount: vignettedRayCount,
            tirTerminatedCount: tirTerminatedCount,
            activeFaultScenario: activeFaultScenario,
            eyepieceFocalLengthMM: eyepieceFocalLengthMM,
            explorationRunCount: count,
            evaluatedWavelengthColors: evaluatedWavelengthColors
        )
    }
}

/// 【职责说明】：封装光学故障修复尝试的校验结果、纯英文物理反馈以及修复后刷新的最新工作台快照。
/// 【设计模式】：结果对象（Fault Resolution DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpticsFaultResolutionResult: Sendable, Codable, Equatable {
    /// 故障场景 ID。
    public let scenarioID: String
    /// 是否成功消除缺陷并通过物理验证。
    public let isResolved: Bool
    /// 面向 UI 展示的英文诊断解释或提示文案。
    public let feedbackMessage: String
    /// 修复尝试后刷新的工作台快照。
    public let updatedSnapshot: OpticsWorkbenchSnapshot

    /// 【业务意图】：构建光学故障修复回执。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        scenarioID: String,
        isResolved: Bool,
        feedbackMessage: String,
        updatedSnapshot: OpticsWorkbenchSnapshot
    ) {
        self.scenarioID = scenarioID
        self.isResolved = isResolved
        self.feedbackMessage = feedbackMessage
        self.updatedSnapshot = updatedSnapshot
    }
}

/// 【职责说明】：承载费曼第 2 阶段光学仿真目标谓词（`SimulationVerificationKind`）的量化验收评定结论。
/// 【设计模式】：谓词验证结果值对象（Verification Verdict DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpticsSimulationVerificationResult: Sendable, Codable, Equatable {
    /// 仿真目标是否已完全达标。
    public let isSatisfied: Bool
    /// 英文简明状态标题（如 `"Goal Achieved"` 或 `"Target Pending"`）。
    public let headline: String
    /// 详细中文无泄漏纯英文目标进度说明。
    public let detailMessage: String
    /// 当前实测读数格式化文本（如 `"3.4 um"`）。
    public let measuredValueText: String
    /// 通关要求目标阈值文本（如 `"<= 12.0 um"`）。
    public let targetThresholdText: String

    /// 【业务意图】：初始化光学仿真目标验收结果。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        isSatisfied: Bool,
        headline: String,
        detailMessage: String,
        measuredValueText: String,
        targetThresholdText: String
    ) {
        self.isSatisfied = isSatisfied
        self.headline = headline
        self.detailMessage = detailMessage
        self.measuredValueText = measuredValueText
        self.targetThresholdText = targetThresholdText
    }
}

/// 【职责说明】：记录六大经典望远镜预设在相同光路追迹基准下的横向性能对比指标，供课程教学对比表使用。
/// 【设计模式】：横向对比数据行值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpticalPresetComparisonEntry: Sendable, Codable, Equatable, Identifiable {
    /// 预设标识。
    public var id: OpticalPresetKind { presetKind }
    /// 预设类型。
    public let presetKind: OpticalPresetKind
    /// 英文预设标题。
    public let title: String
    /// 有效焦距（$\mathrm{mm}$）。
    public let effectiveFocalLengthMM: Double
    /// 焦比 $f/\#$。
    public let fNumber: Double
    /// 艾里斑第一暗环半径（$\mu\mathrm{m}$）。
    public let airyDiskRadiusMicrons: Double
    /// 实测几何均方根弥散斑半径（$\mu\mathrm{m}$）。
    public let rmsSpotRadiusMicrons: Double
    /// 施特雷尔比估计值（`0.0 ~ 1.0`）。
    public let strehlRatioEstimate: Double
    /// 纵向球差（$\mathrm{mm}$）。
    public let longitudinalSphericalAberrationMM: Double
    /// F-C 纵向色差（$\mathrm{mm}$）。
    public let longitudinalChromaticAberrationMM: Double
    /// 是否达到衍射极限。
    public let isDiffractionLimited: Bool

    /// 【业务意图】：初始化预设性能对比条目。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        presetKind: OpticalPresetKind,
        title: String,
        effectiveFocalLengthMM: Double,
        fNumber: Double,
        airyDiskRadiusMicrons: Double,
        rmsSpotRadiusMicrons: Double,
        strehlRatioEstimate: Double,
        longitudinalSphericalAberrationMM: Double,
        longitudinalChromaticAberrationMM: Double,
        isDiffractionLimited: Bool
    ) {
        self.presetKind = presetKind
        self.title = title
        self.effectiveFocalLengthMM = effectiveFocalLengthMM
        self.fNumber = fNumber
        self.airyDiskRadiusMicrons = airyDiskRadiusMicrons
        self.rmsSpotRadiusMicrons = rmsSpotRadiusMicrons
        self.strehlRatioEstimate = strehlRatioEstimate
        self.longitudinalSphericalAberrationMM = longitudinalSphericalAberrationMM
        self.longitudinalChromaticAberrationMM = longitudinalChromaticAberrationMM
        self.isDiffractionLimited = isDiffractionLimited
    }
}

/// 【职责说明】：光学实验台领域统一门面（Facade），对上层 ViewModel 与费曼教练引擎屏蔽追迹器、ABCD、色散库与持久化细节。
/// 【设计模式】：外观模式（Facade）+ 依赖倒置（DIP）+ 观察者广播发布者（Observer Publisher）。
/// 【设计原则】：遵循迪米特法则(LoD)、单一职责原则(SRP)与 Swift 6 Actor 并发安全规范，零 `@unchecked Sendable`。
public actor OpticsBenchFacade {
    private let dispersionRegistry: OpticalDispersionRegistry
    private let rayTracer: ConicSurfaceRayTracer
    private let abcdAnalyzer: ParaxialABCDAnalyzer
    private let aberrationAnalyzer: AberrationAndDiffractionAnalyzer
    private let doubletSolver: AchromaticDoubletSolver
    private let tripletSolver: ApochromaticTripletSolver
    private let draftStore: (any DraftPersisting)?
    private let eventBus: DomainEventBus?

    private var activeTrain: OpticalTrain
    private var activePerturbations: [UUID: OpticalSurfacePerturbation]
    private var activeFaultScenario: OpticalFaultScenario?
    private var explorationRunCount: Int
    private var doubleStarSeparationArcsec: Double
    private var selectedEyepieceFocalLengthMM: Double
    private var activeBundleConfiguration: RayTraceBundleConfiguration
    private var cachedSnapshot: OpticsWorkbenchSnapshot?
    private var isBenchMutationActive: Bool = false
    private var benchMutationWaiters: [CheckedContinuation<Void, Never>] = []

    /// 【业务意图】：构建光学实验台领域门面，支持注入持久化草稿片、事件总线与自定义色散策略注册表。
    /// 【边界条件】：默认使用夫琅禾费消色差双合望远镜作为健康初始状态；所有核心子引擎均保持无共享状态。
    /// 【副作用说明】：初始化 Actor 内部光路状态。
    public init(
        initialPreset: OpticalPresetKind = .achromaticDoubletFraunhofer,
        dispersionRegistry: OpticalDispersionRegistry = .standard,
        draftStore: (any DraftPersisting)? = nil,
        eventBus: DomainEventBus? = nil
    ) {
        self.dispersionRegistry = dispersionRegistry
        let tracer = ConicSurfaceRayTracer(dispersionRegistry: dispersionRegistry)
        let abcd = ParaxialABCDAnalyzer(dispersionRegistry: dispersionRegistry)
        self.rayTracer = tracer
        self.abcdAnalyzer = abcd
        self.aberrationAnalyzer = AberrationAndDiffractionAnalyzer(rayTracer: tracer, abcdAnalyzer: abcd)
        self.doubletSolver = AchromaticDoubletSolver(registry: dispersionRegistry)
        self.tripletSolver = ApochromaticTripletSolver(registry: dispersionRegistry)
        self.draftStore = draftStore
        self.eventBus = eventBus

        let initialTrain = OpticalInstrumentPresets.buildPreset(initialPreset, autoFocus: false)
        self.activeTrain = initialTrain
        self.activePerturbations = OpticalInstrumentPresets.defaultPerturbations(for: initialTrain)
        self.activeFaultScenario = nil
        self.explorationRunCount = 0
        self.doubleStarSeparationArcsec = 1.65
        self.selectedEyepieceFocalLengthMM = 25.0
        self.activeBundleConfiguration = Self.defaultBundleConfiguration(for: initialPreset, fieldAngleDeg: initialTrain.fieldAngleDeg)
        self.cachedSnapshot = nil
    }

    /// 【业务意图】：获取当前光学工作台的最新全面计算快照（存在有效缓存时直接命中，否则实时追迹解算）。
    /// 【边界条件】：若系统无启用光学面抛出 `ApsisError.emptyOpticalTrain`。
    /// 【副作用说明】：若未命中缓存则刷新 `cachedSnapshot`。
    public func currentSnapshot() async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation(respectCancellation: false) {
            try currentSnapshotLocked()
        }
    }

    /// 【业务意图】：提取当前可用于构造 `ValueSnapshotCommand` 的轻量化光路命令状态。
    /// 【边界条件】：只读查询。
    /// 【副作用说明】：无。
    public func currentCommandState() -> OpticalTrainCommandState {
        OpticalTrainCommandState(
            train: activeTrain,
            perturbations: activePerturbations,
            activeFaultID: activeFaultScenario?.id
        )
    }

    /// 【业务意图】：从注入的持久化切片尝试恢复上次保存的光路配置；若尚无持久化档案（返回 `nil`）则安全回退当前默认预设。
    /// 【边界条件】：当归档文件不存在时正常回退默认预设；若发生校验和损坏、解码失败或底层 I/O 异常则直接向上抛出 `ApsisError`，绝不静默吞没。
    /// 【副作用说明】：若恢复到有效非空光路，则刷新内部状态、扰动配置与缓存快照。
    public func restorePersistedOrDefaultTrain() async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            if let draftStore, let loaded = try await draftStore.loadOpticalTrain(), !loaded.activeSurfaces.isEmpty {
                activeTrain = loaded
                activePerturbations = OpticalInstrumentPresets.defaultPerturbations(for: loaded)
                activeFaultScenario = nil
                activeBundleConfiguration = Self.defaultBundleConfiguration(
                    for: loaded.presetKind,
                    fieldAngleDeg: loaded.fieldAngleDeg
                )
                cachedSnapshot = nil
            }
            return try currentSnapshotLocked()
        }
    }

    /// 【业务意图】：将光学实验台切换至指定六大经典望远镜预设之一，重新构建真实处方并执行全量光线追迹。
    /// 【边界条件】：自动清空旧故障状态与旧偏心扰动（并加载新预设默认蜘蛛架遮挡配置），随后发布领域事件并保存草稿。
    /// 【副作用说明】：更新内部状态、持久化光路并发布 `.opticalTrainModified` 与 `.rayTraceCompleted`。
    public func switchPreset(
        _ kind: OpticalPresetKind,
        autoFocus: Bool = false
    ) async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            try await performSwitchPresetLocked(kind, autoFocus: autoFocus)
        }
    }

    /// 【业务意图】：直接应用外部（或撤销/重做栈恢复的）完整光学命令状态并重新追迹，保持历史命令回放严格确定性。
    /// 【边界条件】：空光学面配置抛出 `ApsisError.emptyOpticalTrain`。
    /// 【副作用说明】：覆写当前内部状态、可选持久化并广播领域事件。
    public func applyTrainState(
        _ state: OpticalTrainCommandState,
        incrementExplorationCount: Bool = false,
        emitEvents: Bool = true
    ) async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            guard !state.train.activeSurfaces.isEmpty else {
                throw ApsisError.emptyOpticalTrain
            }
            activeTrain = state.train
            activePerturbations = state.perturbations
            if let faultID = state.activeFaultID {
                activeFaultScenario = OpticalInstrumentPresets.allFaultScenarios.first { $0.id == faultID }
            } else {
                activeFaultScenario = nil
            }
            activeBundleConfiguration = Self.defaultBundleConfiguration(
                for: state.train.presetKind,
                fieldAngleDeg: state.train.fieldAngleDeg
            )
            if incrementExplorationCount {
                explorationRunCount += 1
            }
            return try await recomputePersistAndBroadcast(emitEvents: emitEvents)
        }
    }

    /// 【业务意图】：对当前光学系统施加一条声明式参数变更（曲率、圆锥常数、玻璃、光阑半径、视场角、离焦等），开启自动对焦时同步追踪焦面。
    /// 【边界条件】：若开启 `isAutoFocusEnabled` 且变更不是手动移动焦面，则自动通过 ABCD 与黄金分割重新定焦；越界参数自动钳制。
    /// 【副作用说明】：更新内部状态、递增探索计数、保存光路并广播事件。
    public func applyMutation(
        _ mutation: OpticsParameterMutation,
        bundleConfiguration: RayTraceBundleConfiguration? = nil
    ) async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            var (mutatedTrain, mutatedPerturbations) = OpticalInstrumentPresets.applyMutation(
                mutation,
                to: activeTrain,
                perturbations: activePerturbations
            )
            if case .setFocalPlaneZ = mutation {
                // 手动拖动焦面时不强制覆盖为自动对焦
            } else if mutatedTrain.isAutoFocusEnabled {
                mutatedTrain = try refineAutoFocus(for: mutatedTrain, perturbations: mutatedPerturbations)
            }

            activeTrain = mutatedTrain
            activePerturbations = mutatedPerturbations
            if let bundleConfiguration {
                activeBundleConfiguration = bundleConfiguration
            } else {
                activeBundleConfiguration = Self.defaultBundleConfiguration(
                    for: mutatedTrain.presetKind,
                    fieldAngleDeg: mutatedTrain.fieldAngleDeg
                )
            }
            explorationRunCount += 1
            return try await recomputePersistAndBroadcast(emitEvents: true)
        }
    }

    /// 【业务意图】：生成一条绑定当前光学长凳的 `ValueSnapshotCommand<OpticalTrainCommandState>`，用于接入 `CommandHistoryStack` 实现滑块合并与撤销/重做。
    /// 【边界条件】：若启用自动对焦且在当前参数边界处自动对焦求解失败，将直接向上抛出 `ApsisError` 而不静默吞没异常。
    /// 【副作用说明】：无立即执行副作用；执行或撤销时异步回调门面 `applyTrainState`。
    public func makeUndoableMutationCommand(
        _ mutation: OpticsParameterMutation,
        coalesceKey: String? = nil
    ) throws -> ValueSnapshotCommand<OpticalTrainCommandState> {
        let beforeState = currentCommandState()
        var (afterTrain, afterPerturbations) = OpticalInstrumentPresets.applyMutation(
            mutation,
            to: beforeState.train,
            perturbations: beforeState.perturbations
        )
        if case .setFocalPlaneZ = mutation {
            // 手动拖动焦面时不强制覆盖为自动对焦
        } else if afterTrain.isAutoFocusEnabled {
            afterTrain = try refineAutoFocus(for: afterTrain, perturbations: afterPerturbations)
        }
        let afterState = OpticalTrainCommandState(
            train: afterTrain,
            perturbations: afterPerturbations,
            activeFaultID: beforeState.activeFaultID
        )
        return ValueSnapshotCommand(
            commandDescription: mutation.englishAuditDescription,
            domainTag: "optics",
            coalesceKey: coalesceKey,
            beforeState: beforeState,
            afterState: afterState
        ) { [weak self] targetState in
            guard let self else { return }
            _ = try await self.applyTrainState(
                targetState,
                incrementExplorationCount: false,
                emitEvents: true
            )
        }
    }

    /// 【业务意图】：显式记录一次由学习者主动发起的光学参数探索操作，推进实验次数统计以支撑 `.interactiveExplorationRuns` 课程门禁判定。
    /// 【边界条件】：若缓存快照已由本轮命令流就绪，则原地派生更新计数快照，杜绝重复光路重算；Undo/Redo 历史回放不应调用本方法，避免虚增探索计数。
    /// 【副作用说明】：递增 `explorationRunCount` 并刷新 `cachedSnapshot` 返回最新工作台快照。
    public func recordExplorationRun() async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation(respectCancellation: false) {
            explorationRunCount += 1
            if let existing = cachedSnapshot {
                let updated = existing.withExplorationRunCount(explorationRunCount)
                cachedSnapshot = updated
                return updated
            }
            return try currentSnapshotLocked()
        }
    }

    /// 【业务意图】：启用并执行两步高精度自动对焦（ABCD 一阶近轴焦点初值 + 黄金分割全光束最小弥散圆精修）。
    /// 【边界条件】：无焦系统且未配置成像物镜时保持当前传感器位置；空系统抛出 `ApsisError.emptyOpticalTrain`。
    /// 【副作用说明】：更新焦平面位置及 `isAutoFocusEnabled = true`，保存状态并广播事件。
    public func autoFocusCurrentTrain() async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            var focused = try refineAutoFocus(for: activeTrain, perturbations: activePerturbations)
            focused.isAutoFocusEnabled = true
            activeTrain = focused
            explorationRunCount += 1
            return try await recomputePersistAndBroadcast(emitEvents: true)
        }
    }

    /// 【业务意图】：使用自定义光线束配置（波长组、采样密度、有限物距）针对当前光学系统运行三维追迹分析。
    /// 【边界条件】：非法波长抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯读内部当前镜组执行追迹，不破坏光路参数。
    public func tracePolychromaticBundle(
        configuration: RayTraceBundleConfiguration
    ) throws -> PolychromaticBundleTraceResult {
        try rayTracer.tracePolychromaticBundle(
            train: activeTrain,
            configuration: configuration,
            perturbations: activePerturbations
        )
    }

    /// 【业务意图】：调整道斯/瑞利双星交互滑块的角距参数并刷新当前工作台衍射分辨快照。
    /// 【边界条件】：角距限制在 `[0.05, 15.0]` 角秒之间。
    /// 【副作用说明】：更新 `doubleStarSeparationArcsec` 并刷新缓存快照。
    public func updateDoubleStarSeparation(
        _ separationArcseconds: Double
    ) async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            doubleStarSeparationArcsec = min(15.0, max(0.05, separationArcseconds))
            explorationRunCount += 1
            cachedSnapshot = nil
            return try currentSnapshotLocked()
        }
    }

    /// 【业务意图】：切换目视目镜焦距并重新计算有效 Visual Magnification 与出瞳直径遥测。
    /// 【边界条件】：目镜焦距钳制在 `[2.5, 55.0] mm`。
    /// 【副作用说明】：更新 `selectedEyepieceFocalLengthMM` 并刷新缓存快照。
    public func updateEyepieceFocalLength(
        _ focalLengthMM: Double
    ) async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            selectedEyepieceFocalLengthMM = min(55.0, max(2.5, focalLengthMM))
            cachedSnapshot = nil
            return try currentSnapshotLocked()
        }
    }

    /// 【业务意图】：将指定光学故障场景（如 K=0 球面镜、反装火石或偏心副镜）精准注入光学长凳并立即运行追迹呈现象差症状。
    /// 【边界条件】：若故障编号无效则抛出 `ApsisError.lessonNotFound`。
    /// 【副作用说明】：切换当前系统为受破坏光路并广播领域事件。
    public func injectFaultScenario(
        id faultID: String
    ) async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            guard let injected = OpticalInstrumentPresets.injectFault(scenarioID: faultID) else {
                throw ApsisError.lessonNotFound(lessonID: faultID)
            }
            activeTrain = injected.train
            activePerturbations = injected.perturbations
            activeFaultScenario = injected.scenario
            activeBundleConfiguration = Self.defaultBundleConfiguration(
                for: injected.train.presetKind,
                fieldAngleDeg: injected.train.fieldAngleDeg
            )
            return try await recomputePersistAndBroadcast(emitEvents: true)
        }
    }

    /// 【业务意图】：接收学习者对当前故障挑战的修复参数提交，验证是否恢复衍射极限性能并返回详尽诊断回执。
    /// 【边界条件】：若当前并未激活故障挑战，返回未激活提示回执。
    /// 【副作用说明】：验证通过时重置健康光学预设、清空 `activeFaultScenario` 并广播事件。
    public func resolveActiveFault(
        proposedParameterKey: String,
        proposedValue: Double
    ) async throws -> OpticsFaultResolutionResult {
        try await withSerializedBenchMutation {
            guard let scenario = activeFaultScenario else {
                let snap = try currentSnapshotLocked()
                return OpticsFaultResolutionResult(
                    scenarioID: "NONE",
                    isResolved: false,
                    feedbackMessage: "No injected optical fault is currently active on the bench.",
                    updatedSnapshot: snap
                )
            }

            let verdict = OpticalInstrumentPresets.verifyAndRepairFault(
                scenario: scenario,
                proposedParameterKey: proposedParameterKey,
                proposedValue: proposedValue,
                currentTrain: activeTrain,
                currentPerturbations: activePerturbations
            )

            if verdict.isResolved {
                activeTrain = verdict.repairedTrain
                activePerturbations = verdict.repairedPerturbations
                activeFaultScenario = nil
                activeBundleConfiguration = Self.defaultBundleConfiguration(
                    for: verdict.repairedTrain.presetKind,
                    fieldAngleDeg: verdict.repairedTrain.fieldAngleDeg
                )
                explorationRunCount += 1
                let updatedSnap = try await recomputePersistAndBroadcast(emitEvents: true)
                return OpticsFaultResolutionResult(
                    scenarioID: scenario.id,
                    isResolved: true,
                    feedbackMessage: verdict.feedbackMessage,
                    updatedSnapshot: updatedSnap
                )
            } else {
                let currentSnap = try currentSnapshotLocked()
                return OpticsFaultResolutionResult(
                    scenarioID: scenario.id,
                    isResolved: false,
                    feedbackMessage: verdict.feedbackMessage,
                    updatedSnapshot: currentSnap
                )
            }
        }
    }

    /// 【业务意图】：主动清除当前故障挑战标记并重置为所属预设的标称健康状态。
    /// 【边界条件】：无故障时仍会刷新标准状态。
    /// 【副作用说明】：重置光路状态、清空故障引用并广播事件。
    public func clearActiveFault() async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            let targetKind = activeTrain.presetKind
            activeFaultScenario = nil
            return try await performSwitchPresetLocked(targetKind, autoFocus: activeTrain.isAutoFocusEnabled)
        }
    }

    /// 【业务意图】：根据消色差求解器给出的定制双合透镜处方，直接替换物镜构型并执行自动对焦与全波段追迹。
    /// 【边界条件】：非法或空处方抛出异常；生成前端孔径光阑 + 冠冕 + 火石组合。
    /// 【副作用说明】：修改光路为双合结构、自适应孔径并广播事件。
    public func applyDoubletPrescription(
        _ prescription: AchromaticDoubletPrescription
    ) async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            let halfAperture = prescription.request.apertureDiameterMM * 0.5
            let stop = OpticalElement(
                name: "Custom Doublet Aperture Stop",
                role: .apertureStop,
                frontSurface: OpticalSurface(
                    label: "Entrance Aperture Stop",
                    surfaceKind: .apertureStop,
                    vertexZMillimeters: 0.0,
                    radiusOfCurvatureMM: .infinity,
                    clearApertureRadiusMM: halfAperture,
                    coatingEfficiency: 1.0
                )
            )
            let lensElements = prescription.buildOpticalElements(startingZMM: 5.0)
            var customTrain = OpticalTrain(
                name: "Custom \(prescription.request.crownGlass.displayName) + \(prescription.request.flintGlass.displayName) Doublet",
                presetKind: .achromaticDoubletFraunhofer,
                elements: [stop] + lensElements,
                entrancePupilDiameterMM: prescription.request.apertureDiameterMM,
                focalPlaneZMillimeters: 5.0 + prescription.request.targetFocalLengthMM,
                fieldAngleDeg: 0.0,
                primaryWavelengthNm: FraunhoferSpectralLine.eLine546.wavelengthNm,
                isAutoFocusEnabled: true
            )
            customTrain = try refineAutoFocus(for: customTrain, perturbations: [:])
            activeTrain = customTrain
            activePerturbations = [:]
            activeFaultScenario = nil
            activeBundleConfiguration = Self.defaultBundleConfiguration(
                for: .achromaticDoubletFraunhofer,
                fieldAngleDeg: 0.0
            )
            explorationRunCount += 1
            return try await recomputePersistAndBroadcast(emitEvents: true)
        }
    }

    /// 【业务意图】：依据费曼课程的 `LessonSimulationSeed` 原子化装载对应望远镜预设并一次性注入全部初始参数（支持常规、角秒及模块六表面曲率/遮拦/目镜扩展键）。
    /// 【边界条件】：识别通用参数键及模块六专属扩展键（`"focalPlaneZMM"` / `"focalPlaneZMillimeters"`、`"frontRadiusMM"`、`"flintBackRadiusMM"`、`"secondaryObstructionRatio"`、`"eyepieceFocalMM"`），并在完成配置后将探索计数归零，杜绝初始化阶段虚增交互计数。
    /// 【副作用说明】：切换工作台系统、清空旧探索计数为 `0` 并广播一次单态初始化事件。
    public func applySeededLessonConfiguration(
        presetIdentifier: String,
        initialParameters: [String: Double]
    ) async throws -> OpticsWorkbenchSnapshot {
        try await withSerializedBenchMutation {
            let presetKind = Self.resolvePresetKind(fromSeedIdentifier: presetIdentifier)
            var seededTrain = OpticalInstrumentPresets.buildPreset(presetKind, autoFocus: false)
            var seededPerturbations = OpticalInstrumentPresets.defaultPerturbations(for: seededTrain)

            if let k = initialParameters["conic_constant"],
               let mirrorIdx = seededTrain.elements.firstIndex(where: { $0.role == .primaryMirror }) {
                (seededTrain, seededPerturbations) = OpticalInstrumentPresets.applyMutation(
                    .setConicConstant(elementIndex: mirrorIdx, conicConstant: k),
                    to: seededTrain,
                    perturbations: seededPerturbations
                )
            }
            if let apertureRadius = initialParameters["aperture_radius_mm"] {
                (seededTrain, seededPerturbations) = OpticalInstrumentPresets.applyMutation(
                    .setApertureStopRadius(radiusMM: apertureRadius),
                    to: seededTrain,
                    perturbations: seededPerturbations
                )
            }
            if let fieldDeg = initialParameters["field_angle_deg"] {
                (seededTrain, seededPerturbations) = OpticalInstrumentPresets.applyMutation(
                    .setFieldAngle(degrees: fieldDeg),
                    to: seededTrain,
                    perturbations: seededPerturbations
                )
            }
            if let wavelengthNm = initialParameters["wavelength_nm"] {
                (seededTrain, seededPerturbations) = OpticalInstrumentPresets.applyMutation(
                    .setPrimaryWavelength(nanometers: wavelengthNm),
                    to: seededTrain,
                    perturbations: seededPerturbations
                )
            }
            if let focusOffset = initialParameters["focal_plane_offset_mm"], focusOffset.isFinite {
                (seededTrain, seededPerturbations) = OpticalInstrumentPresets.applyMutation(
                    .setFocalPlaneZ(zMillimeters: seededTrain.focalPlaneZMillimeters + focusOffset),
                    to: seededTrain,
                    perturbations: seededPerturbations
                )
            }
            if let explicitFocalZ = initialParameters["focalPlaneZMM"]
                ?? initialParameters["focalPlaneZMillimeters"],
               explicitFocalZ.isFinite {
                (seededTrain, seededPerturbations) = OpticalInstrumentPresets.applyMutation(
                    .setFocalPlaneZ(zMillimeters: explicitFocalZ),
                    to: seededTrain,
                    perturbations: seededPerturbations
                )
            }
            if let frontRadius = initialParameters["frontRadiusMM"],
               !frontRadius.isNaN,
               let objIdx = seededTrain.elements.firstIndex(where: { $0.role == .objectiveLens }) {
                (seededTrain, seededPerturbations) = OpticalInstrumentPresets.applyMutation(
                    .setFrontRadiusOfCurvature(elementIndex: objIdx, radiusMM: frontRadius),
                    to: seededTrain,
                    perturbations: seededPerturbations
                )
            }
            if let flintBackR = initialParameters["flintBackRadiusMM"],
               !flintBackR.isNaN,
               let flintIdx = seededTrain.elements.firstIndex(where: { $0.role == .flintCorrectorLens }) {
                (seededTrain, seededPerturbations) = OpticalInstrumentPresets.applyMutation(
                    .setBackRadiusOfCurvature(elementIndex: flintIdx, radiusMM: flintBackR),
                    to: seededTrain,
                    perturbations: seededPerturbations
                )
            }
            if let obsRatio = initialParameters["secondaryObstructionRatio"], obsRatio.isFinite {
                let obsRadius = (seededTrain.entrancePupilDiameterMM * 0.5) * min(0.8, max(0.0, obsRatio))
                (seededTrain, seededPerturbations) = OpticalInstrumentPresets.applyMutation(
                    .setCentralObstructionRadius(radiusMM: obsRadius),
                    to: seededTrain,
                    perturbations: seededPerturbations
                )
            }
            if let doubleStarSep = initialParameters["double_star_arcsec"], doubleStarSep.isFinite {
                doubleStarSeparationArcsec = min(15.0, max(0.05, doubleStarSep))
            }
            if let eyepieceMM = initialParameters["eyepieceFocalMM"], eyepieceMM.isFinite {
                selectedEyepieceFocalLengthMM = min(55.0, max(3.5, eyepieceMM))
            }

            activeTrain = seededTrain
            activePerturbations = seededPerturbations
            activeFaultScenario = nil
            activeBundleConfiguration = Self.defaultBundleConfiguration(
                for: presetKind,
                fieldAngleDeg: seededTrain.fieldAngleDeg
            )
            explorationRunCount = 0
            return try await recomputePersistAndBroadcast(emitEvents: true)
        }
    }

    /// 【业务意图】：依据当前光学工作台最新追迹与像差结果，验证费曼第 2 阶段目标谓词是否已经达成。
    /// 【边界条件】：支持光学弥散斑、纵向色差及探索计数谓词；若传入非光学域谓词则返回明确的英文说明而绝不误判通关。
    /// 【副作用说明】：如缓存未就绪则触发单次只读计算。
    public func verifySimulationPredicate(
        _ predicate: SimulationVerificationKind
    ) async throws -> OpticsSimulationVerificationResult {
        let snapshot = try await currentSnapshot()
        return evaluateSimulationPredicate(predicate, against: snapshot)
    }

    /// 【业务意图】：无状态纯函数评估 `SimulationVerificationKind` 与任意 `OpticsWorkbenchSnapshot` 的匹配结果。
    /// 【边界条件】：纯确定性对比，支持单元测试直接验证边界。
    /// 【副作用说明】：纯函数。
    public nonisolated func evaluateSimulationPredicate(
        _ predicate: SimulationVerificationKind,
        against snapshot: OpticsWorkbenchSnapshot
    ) -> OpticsSimulationVerificationResult {
        switch predicate {
        case let .opticalSpotRadiusBelow(maxRmsMicrons):
            let measured = snapshot.metrics.rmsSpotRadiusMicrons
            let passed = measured <= maxRmsMicrons && snapshot.transmittedRayCount > 0
            return OpticsSimulationVerificationResult(
                isSatisfied: passed,
                headline: passed ? "Diffraction Convergence Achieved" : "Spot Blur Exceeds Target",
                detailMessage: passed
                    ? String(format: "Measured RMS spot radius (%.2f µm) converges cleanly inside the %.1f µm limit.", measured, maxRmsMicrons)
                    : String(format: "Adjust curvature, conic constant, or focus plane to reduce RMS spot radius from %.2f µm below %.1f µm.", measured, maxRmsMicrons),
                measuredValueText: String(format: "%.2f µm", measured),
                targetThresholdText: String(format: "<= %.1f µm", maxRmsMicrons)
            )

        case let .opticalChromaticShiftBelow(maxLongitudinalMM):
            let measured = abs(snapshot.metrics.longitudinalChromaticAberrationMM)
            let passed = measured <= maxLongitudinalMM && snapshot.transmittedRayCount > 0
            return OpticsSimulationVerificationResult(
                isSatisfied: passed,
                headline: passed ? "Chromatic Dispersion Corrected" : "Axial Color Separation Too Wide",
                detailMessage: passed
                    ? String(format: "Blue F-line to red C-line focal spread (%.4f mm) meets the %.3f mm chromatic tolerance.", measured, maxLongitudinalMM)
                    : String(format: "Pair crown and flint dispersion or switch to an achromatic/reflector system to pull F-C shift below %.3f mm (currently %.3f mm).", maxLongitudinalMM, measured),
                measuredValueText: String(format: "%.4f mm", measured),
                targetThresholdText: String(format: "<= %.3f mm", maxLongitudinalMM)
            )

        case let .interactiveExplorationRuns(minRunCount):
            let runs = snapshot.explorationRunCount
            let passed = runs >= minRunCount
            return OpticsSimulationVerificationResult(
                isSatisfied: passed,
                headline: passed ? "Exploration Milestone Complete" : "Continue Interactive Probing",
                detailMessage: passed
                    ? "Completed \(runs) optical bench experiments (required \(minRunCount))."
                    : "Run \(minRunCount - runs) more optical parameter adjustment(s) to satisfy the hands-on threshold.",
                measuredValueText: "\(runs) runs",
                targetThresholdText: ">= \(minRunCount) runs"
            )

        case .orbitalEccentricityRange,
             .orbitalSpeedRatio,
             .transferTargetAltitude,
             .seasonalAltitudeSpan,
             .eclipseSeparationBelow:
            return OpticsSimulationVerificationResult(
                isSatisfied: false,
                headline: "Predicate Belongs to Another Workbench",
                detailMessage: "This verification predicate targets the Orbital or Celestial observatory module rather than the Optics Bench.",
                measuredValueText: "N/A",
                targetThresholdText: "Orbital / Celestial"
            )
        }
    }

    // MARK: - 非隔离纯计算域服务接口（供画布与单元测试无锁调用）

    /// 【业务意图】：对任意给定 `OpticalTrain` 同步执行完整多波长光线追迹、ABCD、点列图、艾里斑、双星与波前分析。
    /// 【边界条件】：纯函数，不修改门面 Actor 内部活跃状态。
    /// 【副作用说明】：纯数值计算。
    public nonisolated func computeSnapshot(
        for train: OpticalTrain,
        perturbations: [UUID: OpticalSurfacePerturbation] = [:],
        bundleConfiguration: RayTraceBundleConfiguration? = nil,
        doubleStarSeparationArcsec: Double = 1.65,
        eyepieceFocalLengthMM: Double = 25.0,
        activeFault: OpticalFaultScenario? = nil,
        explorationRuns: Int = 0
    ) throws -> OpticsWorkbenchSnapshot {
        let effectiveBundle = bundleConfiguration ?? Self.defaultBundleConfiguration(
            for: train.presetKind,
            fieldAngleDeg: train.fieldAngleDeg
        )
        let paraxial = try abcdAnalyzer.analyze(train: train, wavelengthNm: train.primaryWavelengthNm)
        let bundle = try rayTracer.tracePolychromaticBundle(
            train: train,
            configuration: effectiveBundle,
            perturbations: perturbations
        )
        let (metrics, spotSamples) = try aberrationAnalyzer.analyzeAberrations(
            train: train,
            bundle: bundle,
            paraxialSummary: paraxial
        )
        let airyCurve = aberrationAnalyzer.generateAiryPSFCurve(
            airyRadiusMicrons: metrics.airyDiskRadiusMicrons,
            obstructionRatio: paraxial.centralObstructionRatio
        )
        let doubleStar = aberrationAnalyzer.generateDoubleStarProfile(
            apertureDiameterMM: paraxial.entrancePupilDiameterMM,
            separationArcseconds: doubleStarSeparationArcsec,
            wavelengthNm: train.primaryWavelengthNm,
            obstructionRatio: paraxial.centralObstructionRatio
        )
        let performance = try aberrationAnalyzer.evaluateTelescopePerformance(
            train: train,
            eyepieceFocalLengthMM: eyepieceFocalLengthMM
        )
        let primaryTraces = bundle.spotTracesByWavelength.min {
            abs($0.key - train.primaryWavelengthNm) < abs($1.key - train.primaryWavelengthNm)
        }?.value ?? []
        let wavefront = rayTracer.computeWavefrontOPD(
            traces: primaryTraces,
            wavelengthNm: train.primaryWavelengthNm,
            focalPlaneZMillimeters: train.focalPlaneZMillimeters
        )

        var colorMap: [Double: SpectralRGBColor] = [:]
        for lam in effectiveBundle.wavelengthsNm {
            colorMap[lam] = SpectralRGBColor.fromWavelengthNanometers(lam)
        }

        return OpticsWorkbenchSnapshot(
            train: train,
            presetDescriptor: OpticalInstrumentPresets.descriptor(for: train.presetKind),
            perturbations: perturbations,
            paraxialSummary: paraxial,
            metrics: metrics,
            meridionalTracesByWavelength: bundle.meridionalTracesByWavelength,
            allMeridionalTraces: bundle.allMeridionalTraces,
            spotSamples: spotSamples,
            airyProfile: airyCurve,
            doubleStarProfile: doubleStar,
            telescopePerformance: performance,
            wavefrontOPD: wavefront,
            bundleThroughput: bundle.averageThroughput,
            transmittedRayCount: bundle.transmittedRayCount,
            vignettedRayCount: bundle.vignettedRayCount,
            tirTerminatedCount: bundle.tirTerminatedCount,
            activeFaultScenario: activeFault,
            eyepieceFocalLengthMM: eyepieceFocalLengthMM,
            explorationRunCount: explorationRuns,
            evaluatedWavelengthColors: colorMap
        )
    }

    /// 【业务意图】：同步计算指定光学系统的 $2\times 2$ 旁轴一阶参数摘要。
    /// 【边界条件】：空光学系统抛出 `ApsisError.emptyOpticalTrain`。
    /// 【副作用说明】：纯计算函数。
    public nonisolated func computeParaxialSummary(
        train: OpticalTrain,
        wavelengthNm: Double? = nil
    ) throws -> ParaxialSystemSummary {
        try abcdAnalyzer.analyze(train: train, wavelengthNm: wavelengthNm)
    }

    /// 【业务意图】：同步运行无状态三维光线束追迹批处理。
    /// 【边界条件】：空系统或超通带波长抛出相应 `ApsisError`。
    /// 【副作用说明】：纯计算函数。
    public nonisolated func traceBundle(
        train: OpticalTrain,
        configuration: RayTraceBundleConfiguration = .standardDiagnostic,
        perturbations: [UUID: OpticalSurfacePerturbation] = [:]
    ) throws -> PolychromaticBundleTraceResult {
        try rayTracer.tracePolychromaticBundle(
            train: train,
            configuration: configuration,
            perturbations: perturbations
        )
    }

    /// 【业务意图】：同步解算任意冠冕+火石消色差双合透镜光焦度分裂与曲率处方。
    /// 【边界条件】：阿贝数过于接近时抛出 `ApsisError.invalidOpticalSurface`。
    /// 【副作用说明】：纯计算函数。
    public nonisolated func solveAchromaticDoublet(
        _ request: DoubletPrescriptionRequest
    ) throws -> AchromaticDoubletPrescription {
        try doubletSolver.solve(request)
    }

    /// 【业务意图】：同步解算三片式复消色差（APO）镜组满足红/蓝/紫三线合焦的光焦度矩阵分配。
    /// 【边界条件】：共线玻璃组合抛出 `ApsisError.invalidOpticalSurface`。
    /// 【副作用说明】：纯矩阵代数计算。
    public nonisolated func solveApochromaticTriplet(
        firstGlass: OpticalGlassKind = .fusedSilica,
        secondGlass: OpticalGlassKind = .caF2,
        thirdGlass: OpticalGlassKind = .nF2,
        targetFocalLengthMM: Double = 630.0
    ) throws -> ApochromaticTripletPrescription {
        try tripletSolver.solvePowerDistribution(
            firstGlass: firstGlass,
            secondGlass: secondGlass,
            thirdGlass: thirdGlass,
            targetFocalLengthMM: targetFocalLengthMM
        )
    }

    /// 【业务意图】：获取指定光学玻璃的 Sellmeier 折射率、阿贝数及柯西误差采样曲线。
    /// 【边界条件】：波长超出玻璃有效物理透射波段时抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯计算。
    public nonisolated func dispersionProfile(
        for glass: OpticalGlassKind,
        wavelengthsNm: [Double]? = nil
    ) throws -> GlassDispersionProfile {
        try dispersionRegistry.buildDispersionProfile(for: glass, wavelengthsNm: wavelengthsNm)
    }

    /// 【业务意图】：批量获取六大内置光学玻璃的完整色散曲线报告，用于玻璃库对比图谱。
    /// 【边界条件】：若传入波长数组超出任一玻璃有效物理透射波段则抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯计算。
    public nonisolated func allGlassDispersionProfiles(
        wavelengthsNm: [Double]? = nil
    ) throws -> [GlassDispersionProfile] {
        try OpticalGlassKind.allCases.map {
            try dispersionRegistry.buildDispersionProfile(for: $0, wavelengthsNm: wavelengthsNm)
        }
    }

    /// 【业务意图】：定量评测指定冠冕与火石玻璃配对的二级光谱因子及曲率应力指标。
    /// 【边界条件】：d 线超出材料有效通带时抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯计算。
    public nonisolated func compareCrownFlintPair(
        crown: OpticalGlassKind,
        flint: OpticalGlassKind
    ) throws -> CrownFlintPairAnalysis {
        try dispersionRegistry.compareCrownFlintPair(crown: crown, flint: flint)
    }

    /// 【业务意图】：为目标冠冕玻璃智能筛选最优消色差火石匹配材料。
    /// 【边界条件】：若候选玻璃 d 线超出通带则抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯计算。
    public nonisolated func optimalFlintMatch(forCrown crown: OpticalGlassKind) throws -> CrownFlintPairAnalysis {
        try dispersionRegistry.optimalFlintMatch(forCrown: crown)
    }

    /// 【业务意图】：按光学长凳实时追迹结果构建六大经典望远镜预设的横向定量对比矩阵。
    /// 【边界条件】：全部六大预设均使用各自标准波长组实测追迹演算，绝无硬编码假数据。
    /// 【副作用说明】：纯计算。
    public nonisolated func evaluatePresetComparisonMatrix() throws -> [OpticalPresetComparisonEntry] {
        try OpticalPresetKind.allCases.map { kind in
            let train = OpticalInstrumentPresets.buildPreset(kind, autoFocus: false)
            let perturbations = OpticalInstrumentPresets.defaultPerturbations(for: train)
            let snap = try computeSnapshot(for: train, perturbations: perturbations)
            return OpticalPresetComparisonEntry(
                presetKind: kind,
                title: kind.displayTitle,
                effectiveFocalLengthMM: snap.metrics.effectiveFocalLengthMM,
                fNumber: snap.metrics.fNumber,
                airyDiskRadiusMicrons: snap.metrics.airyDiskRadiusMicrons,
                rmsSpotRadiusMicrons: snap.metrics.rmsSpotRadiusMicrons,
                strehlRatioEstimate: snap.metrics.strehlRatioEstimate,
                longitudinalSphericalAberrationMM: snap.metrics.longitudinalSphericalAberrationMM,
                longitudinalChromaticAberrationMM: snap.metrics.longitudinalChromaticAberrationMM,
                isDiffractionLimited: snap.metrics.isDiffractionLimited
            )
        }
    }

    /// 【业务意图】：生成双星极限角分辨分析曲线（供独立教学面板直接调用）。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：纯计算。
    public nonisolated func evaluateDoubleStarResolution(
        apertureDiameterMM: Double,
        separationArcseconds: Double,
        wavelengthNm: Double = 550.0,
        obstructionRatio: Double = 0.0
    ) -> DoubleStarResolutionAnalysis {
        aberrationAnalyzer.generateDoubleStarProfile(
            apertureDiameterMM: apertureDiameterMM,
            separationArcseconds: separationArcseconds,
            wavelengthNm: wavelengthNm,
            obstructionRatio: obstructionRatio
        )
    }

    /// 【业务意图】：转换波长为线性 RGB 颜色供光线绘制着色。
    /// 【边界条件】：支持紫外及近红外平滑衰减映射。
    /// 【副作用说明】：纯函数。
    public nonisolated func wavelengthColor(nanometers: Double) -> SpectralRGBColor {
        SpectralRGBColor.fromWavelengthNanometers(nanometers)
    }

    /// 【业务意图】：返回全部内置望远镜预设的教学说明书阵列。
    /// 【边界条件】：无。
    /// 【副作用说明】：只读返回。
    public nonisolated func availablePresetDescriptors() -> [OpticalPresetDescriptor] {
        OpticalInstrumentPresets.allDescriptors
    }

    /// 【业务意图】：返回全部内置六大光学故障排查场景种子。
    /// 【边界条件】：无。
    /// 【副作用说明】：只读返回。
    public nonisolated func availableFaultScenarios() -> [OpticalFaultScenario] {
        OpticalInstrumentPresets.allFaultScenarios
    }

    /// 【业务意图】：按光学环带（`0.707 R`）批量追迹全可见光波段单色焦移曲线，彻底避免 SwiftUI 视图直接在 `body` 内构造追迹器。
    /// 【边界条件】：若系统无有效表面或全被遮拦，安全返回空点列；光线追迹失败的单波段安全跳过。
    /// 【副作用说明】：纯数学光线追迹计算。
    public nonisolated func computeChromaticFocalShiftCurve(
        for train: OpticalTrain,
        perturbations: [UUID: OpticalSurfacePerturbation]
    ) -> [OpticsSpectralFocusPoint] {
        guard let firstVertex = train.activeSurfaces.first?.vertexZMillimeters else { return [] }
        let radius = train.entrancePupilDiameterMM * 0.5
        let maxObs = train.activeSurfaces.map(\.centralObstructionRadiusMM).max() ?? 0.0
        let maxAllowedY = max(0.5, radius * 0.96)
        let minSafeY = maxObs > 0.5 ? min(maxObs + 2.0, maxAllowedY) : radius * 0.7071
        let zonalHeight = min(maxAllowedY, max(radius * 0.7071, minSafeY))
        guard zonalHeight > maxObs + 0.1 else { return [] }
        let normY = min(0.96, zonalHeight / max(1.0, radius))

        let wavelengths = stride(from: 405.0, through: 690.0, by: 22.0).map { $0 }
        var rawFoci: [(lam: Double, zFocus: Double)] = []

        for lam in wavelengths {
            let spec = RayInitialSpec(
                originMM: Vector3D(x: 0.0, y: zonalHeight, z: firstVertex - 36.0),
                directionUnit: .unitZ,
                wavelengthNm: lam,
                normalizedPupilCoordinate: Vector2D(x: 0.0, y: normY)
            )
            do {
                let trace = try rayTracer.traceSingleRay(spec, through: train, perturbations: perturbations)
                guard trace.reachedSensor, let lastSeg = trace.segments.last else { continue }
                let dir = (lastSeg.endMM - lastSeg.startMM).normalized
                guard abs(dir.y) > 1e-10 else { continue }
                let tAxis = -lastSeg.startMM.y / dir.y
                let zCross = lastSeg.startMM.z + tAxis * dir.z
                if zCross.isFinite {
                    rawFoci.append((lam, zCross))
                }
            } catch let apsisError as ApsisError {
                switch apsisError {
                case .invalidWavelength, .totalInternalReflection, .missedOpticalSurface:
                    continue
                default:
                    return []
                }
            } catch {
                return []
            }
        }

        guard !rawFoci.isEmpty else { return [] }
        let refFocus = rawFoci.min {
            abs($0.lam - FraunhoferSpectralLine.eLine546.wavelengthNm)
                < abs($1.lam - FraunhoferSpectralLine.eLine546.wavelengthNm)
        }?.zFocus ?? train.focalPlaneZMillimeters

        return rawFoci.map { entry in
            OpticsSpectralFocusPoint(wavelengthNm: entry.lam, focusShiftMM: entry.zFocus - refFocus)
        }
    }

    /// 【业务意图】：检索与望远镜光学实验台直接关联的课程微课目录（解除视图层与具体静态课表模块直连）。
    /// 【边界条件】：默认检索望远镜与光学模块课程。
    /// 【副作用说明】：只读返回。
    public nonisolated func linkedOpticsLessons(for module: FeynmanModuleKind = .telescopesOptics) -> [FeynmanLesson] {
        ApsisCurriculumCatalog.lessons(in: module)
    }

    /// 【业务意图】：评估特定双介质入射角的菲涅尔能量反射系数及全角度偏振反射曲线。
    /// 【边界条件】：步长固定 1° 覆盖 `0°...90°`，自动拦截非有限输入（折射率、入射角与镀膜效率），禁止在 SwiftUI 视图体直接调用底层追迹静态计算。
    /// 【副作用说明】：纯计算函数。
    public nonisolated func evaluateGlassFresnelCurve(
        n1: Double,
        n2: Double,
        activeIncidenceDeg: Double,
        isReflective: Bool = false,
        coatingEfficiency: Double = 1.0
    ) -> OpticsFresnelCurveResult {
        let safeN1 = n1.isFinite && n1 > 0.0 ? min(4.0, max(1.0, n1)) : 1.0
        let safeN2 = n2.isFinite && n2 > 0.0 ? min(4.0, max(1.0, n2)) : 1.5
        let safeIncidenceDeg = activeIncidenceDeg.isFinite ? min(90.0, max(0.0, activeIncidenceDeg)) : 0.0
        let safeCoating = coatingEfficiency.isFinite ? min(1.0, max(0.0, coatingEfficiency)) : 1.0

        let activeMetrics = FresnelInteractionMetrics.evaluate(
            n1: safeN1,
            n2: safeN2,
            cosThetaI: cos(AngleHelper.degreesToRadians(safeIncidenceDeg)),
            isReflective: isReflective,
            coatingEfficiency: safeCoating
        )
        let points = (0...90).map { degIdx -> OpticsFresnelCurvePoint in
            let deg = Double(degIdx)
            let f = FresnelInteractionMetrics.evaluate(
                n1: safeN1,
                n2: safeN2,
                cosThetaI: cos(AngleHelper.degreesToRadians(deg)),
                isReflective: isReflective,
                coatingEfficiency: safeCoating
            )
            return OpticsFresnelCurvePoint(
                incidenceAngleDeg: deg,
                reflectanceS: f.reflectanceS,
                reflectanceP: f.reflectanceP
            )
        }
        return OpticsFresnelCurveResult(activeMetrics: activeMetrics, curvePoints: points)
    }

    /// 【业务意图】：批量求解二维双星夫琅禾费衍射 PSF 光强网格和无遮拦对比艾里轮廓，减轻 SwiftUI Canvas 主线程内循环耦合。
    /// 【边界条件】：`columns`/`rows` 下限为 `8×8`，网格宽高比默认随典型图框自适应。
    /// 【副作用说明】：纯贝塞尔数值评估。
    public nonisolated func sample2DAiryField(
        profile: DoubleStarResolutionAnalysis,
        obstructionRatio: Double,
        radialSamples: [Double],
        airyRadiusUm: Double,
        aspectRatioHeightOverWidth: Double = 0.62,
        columns: Int = 45,
        rows: Int = 29
    ) -> OpticsAiryFieldResult {
        let safeCols = max(8, columns)
        let safeRows = max(8, rows)
        let spanHalfArcsec = max(
            profile.rayleighLimitArcsec * 2.1,
            profile.separationArcseconds * 1.25 + profile.rayleighLimitArcsec * 0.9
        )
        let lamMM = max(1e-6, profile.wavelengthNm * 1e-6)
        let halfSep = profile.separationArcseconds * 0.5
        let aspectY = max(0.25, aspectRatioHeightOverWidth)

        var grid: [Double] = []
        grid.reserveCapacity(safeCols * safeRows)
        for row in 0..<safeRows {
            let fy = (-1.0 + 2.0 * (Double(row) + 0.5) / Double(safeRows)) * spanHalfArcsec * aspectY
            for col in 0..<safeCols {
                let fx = (-1.0 + 2.0 * (Double(col) + 0.5) / Double(safeCols)) * spanHalfArcsec
                let rA = hypot(fx + halfSep, fy)
                let rB = hypot(fx - halfSep, fy)
                let uA = Double.pi * profile.apertureDiameterMM * AngleHelper.arcsecondsToRadians(rA) / lamMM
                let uB = Double.pi * profile.apertureDiameterMM * AngleHelper.arcsecondsToRadians(rB) / lamMM
                let iA = BesselSpecialFunctions.airyNormalizedIntensity(u: uA, obstructionRatio: obstructionRatio)
                let iB = BesselSpecialFunctions.airyNormalizedIntensity(u: uB, obstructionRatio: obstructionRatio)
                let combined = min(1.0, (iA + iB) * 0.92)
                grid.append(pow(combined, 0.36))
            }
        }

        let idealCurve = computeIdealUnobstructedAiryRadialCurve(
            radialSamples: radialSamples,
            airyRadiusUm: airyRadiusUm
        )

        return OpticsAiryFieldResult(
            columns: safeCols,
            rows: safeRows,
            spanHalfArcsec: spanHalfArcsec,
            normalizedPerceptualIntensities: grid,
            idealUnobstructedRadialCurve: idealCurve
        )
    }

    /// 【业务意图】：仅求值一维理想无遮拦圆孔艾里斑径向光强对比曲线，避免在只需绘制对照虚线时冗余重算 `45×29` 二维网格。
    /// 【边界条件】：`airyRadiusUm` 安全钳制下限为 `0.5 µm`，防止除零异常。
    /// 【副作用说明】：纯一阶贝塞尔数值求值。
    public nonisolated func computeIdealUnobstructedAiryRadialCurve(
        radialSamples: [Double],
        airyRadiusUm: Double
    ) -> [OpticsSpectralFocusPoint] {
        let safeAiryUm = max(0.5, airyRadiusUm)
        return radialSamples.map { r in
            let u = BesselSpecialFunctions.circularAiryFirstZeroU * (r / safeAiryUm)
            let val = BesselSpecialFunctions.airyNormalizedIntensity(u: u, obstructionRatio: 0.0)
            return OpticsSpectralFocusPoint(wavelengthNm: r, focusShiftMM: val)
        }
    }

    /// 【业务意图】：统一在光学引擎门面内完成圆孔/环形遮拦光学调制传递函数 MTF 与径向包围能量 EEF 积分。
    /// 【边界条件】：频率采样点 `steps` 默认 `60`，EEF 采样默认 `44`。
    /// 【副作用说明】：纯数值曲线求值。
    public nonisolated func computeDiffractionMTFAndEEF(
        snapshot: OpticsWorkbenchSnapshot,
        maxRadiusUm: Double,
        sortedSpotRadii: [Double],
        mtfSteps: Int = 60,
        eefSteps: Int = 44
    ) -> OpticsDiffractionMTFAndEEFResult {
        let obstructionRatio = snapshot.paraxialSummary.centralObstructionRatio
        let airyRadiusUm = max(0.5, snapshot.metrics.airyDiskRadiusMicrons)
        let rmsOverAiry = snapshot.metrics.rmsSpotRadiusMicrons / airyRadiusUm
        let wfeWaves = snapshot.metrics.rmsWavefrontErrorWaves

        func circularMTF(_ s: Double) -> Double {
            let clamped = min(1.0, max(0.0, s))
            if clamped >= 1.0 { return 0.0 }
            return (2.0 / Double.pi) * (acos(clamped) - clamped * sqrt(max(0.0, 1.0 - clamped * clamped)))
        }

        func annularMTF(_ s: Double, eps: Double) -> Double {
            let clampedS = min(1.0, max(0.0, s))
            let clampedEps = min(0.85, max(0.0, eps))
            if clampedEps < 1e-4 { return circularMTF(clampedS) }
            if clampedS >= 1.0 { return 0.0 }
            func circleOverlapArea(r1: Double, r2: Double, dist: Double) -> Double {
                if dist >= r1 + r2 { return 0.0 }
                if dist <= abs(r1 - r2) {
                    let small = min(r1, r2)
                    return Double.pi * small * small
                }
                let d2 = dist * dist
                let r1Sq = r1 * r1
                let r2Sq = r2 * r2
                let alpha = acos(min(1.0, max(-1.0, (d2 + r1Sq - r2Sq) / (2.0 * dist * r1))))
                let beta = acos(min(1.0, max(-1.0, (d2 + r2Sq - r1Sq) / (2.0 * dist * r2))))
                let tri = 0.5 * sqrt(max(0.0, (-dist + r1 + r2) * (dist + r1 - r2) * (dist - r1 + r2) * (dist + r1 + r2)))
                return r1Sq * alpha + r2Sq * beta - tri
            }
            let d = 2.0 * clampedS
            let areaAA = circleOverlapArea(r1: 1.0, r2: 1.0, dist: d)
            let areaBB = circleOverlapArea(r1: clampedEps, r2: clampedEps, dist: d)
            let areaAB = circleOverlapArea(r1: 1.0, r2: clampedEps, dist: d)
            let totalArea = Double.pi * (1.0 - clampedEps * clampedEps)
            return min(1.0, max(0.0, max(0.0, areaAA + areaBB - 2.0 * areaAB) / max(1e-9, totalArea)))
        }

        let safeMTFSteps = max(8, mtfSteps)
        let mtfSamples: [OpticsDiffractionMTFAndEEFResult.MTFSample] = (0...safeMTFSteps).map { idx in
            let s = Double(idx) / Double(safeMTFSteps)
            let idealVal = circularMTF(s)
            let obsVal = annularMTF(s, eps: obstructionRatio)
            let wfeEnvelope = exp(-min(30.0, pow(2.0 * Double.pi * wfeWaves, 2.0) * sin(min(1.0, s * 1.4) * Double.pi * 0.5)))
            let spotEnvelope = exp(-min(30.0, 2.0 * pow(Double.pi * s * max(0.0, rmsOverAiry - 0.35) * 0.55, 2.0)))
            let actualVal = obsVal * min(1.0, max(0.0, wfeEnvelope * spotEnvelope))
            return OpticsDiffractionMTFAndEEFResult.MTFSample(
                normalizedFrequency: s,
                idealCircularMTF: idealVal,
                obstructedDiffractionMTF: obsVal,
                systemActualMTF: actualVal
            )
        }

        var eefSamples: [OpticsDiffractionMTFAndEEFResult.EEFPoint] = []
        let airyPts = snapshot.airyProfile
        var cumulativeIntegrals: [Double] = [0.0]
        if airyPts.count >= 2 {
            for idx in 1..<airyPts.count {
                let r0 = airyPts[idx - 1].radialDistanceMicrons
                let r1 = airyPts[idx].radialDistanceMicrons
                let f0 = airyPts[idx - 1].normalizedIntensity * r0
                let f1 = airyPts[idx].normalizedIntensity * r1
                let slice = 0.5 * (f0 + f1) * (r1 - r0)
                cumulativeIntegrals.append(cumulativeIntegrals[idx - 1] + slice)
            }
        }
        let totalPower = max(1e-9, cumulativeIntegrals.last ?? 1.0)
        let airyLastR = airyPts.last?.radialDistanceMicrons ?? 0.0
        let edgeFrac = 0.94
        let safeEEFSteps = max(8, eefSteps)
        for i in 0...safeEEFSteps {
            let r = maxRadiusUm * (Double(i) / Double(safeEEFSteps))
            let idealEEF: Double
            if airyPts.count >= 2 {
                if r <= 0.0 {
                    idealEEF = 0.0
                } else if r >= airyLastR, airyLastR > 0.0 {
                    let asymptote = 1.0 - edgeFrac
                    idealEEF = min(0.995, edgeFrac + asymptote * (1.0 - airyLastR / max(r, airyLastR)))
                } else if let upperIdx = airyPts.firstIndex(where: { $0.radialDistanceMicrons >= r }), upperIdx > 0 {
                    let rLow = airyPts[upperIdx - 1].radialDistanceMicrons
                    let rHigh = airyPts[upperIdx].radialDistanceMicrons
                    let t = (r - rLow) / max(1e-9, rHigh - rLow)
                    let fracLow = cumulativeIntegrals[upperIdx - 1] / totalPower
                    let fracHigh = cumulativeIntegrals[upperIdx] / totalPower
                    let interp = fracLow + t * (fracHigh - fracLow)
                    idealEEF = min(edgeFrac, max(0.0, interp * edgeFrac))
                } else {
                    idealEEF = min(edgeFrac, (cumulativeIntegrals[0] / totalPower) * edgeFrac)
                }
            } else {
                idealEEF = 0.0
            }
            let geoEEF: Double
            if sortedSpotRadii.isEmpty {
                geoEEF = 0.0
            } else {
                let countInside = sortedSpotRadii.filter { $0 <= r }.count
                geoEEF = Double(countInside) / Double(sortedSpotRadii.count)
            }
            eefSamples.append(
                OpticsDiffractionMTFAndEEFResult.EEFPoint(
                    radiusMicrons: r,
                    idealAiryEEF: idealEEF,
                    geometricSpotEEF: geoEEF
                )
            )
        }

        let lamMM = max(1e-6, snapshot.train.primaryWavelengthNm * 1e-6)
        let cutoffLpPerMM = 1.0 / max(1e-5, lamMM * snapshot.metrics.fNumber)

        return OpticsDiffractionMTFAndEEFResult(
            mtfSamples: mtfSamples,
            eefSamples: eefSamples,
            diffractionCutoffLpPerMM: cutoffLpPerMM
        )
    }

    /// 【业务意图】：计算当前主波长与焦比下的艾里衍射焦深半宽（$\pm 2 \lambda (f/\#)^2$，单位：$\mathrm{mm}$），供色焦移面板划定消色差合焦绿色容限带。
    /// 【边界条件】：焦深最小钳制为 `0.015 mm` 以维持绘图标尺可读。
    /// 【副作用说明】：纯计算函数。
    public nonisolated func diffractionDepthOfFocusMillimeters(
        for snapshot: OpticsWorkbenchSnapshot
    ) -> Double {
        let lamMM = snapshot.train.primaryWavelengthNm * 1e-6
        let fNum = snapshot.metrics.fNumber
        return max(0.015, 2.0 * lamMM * fNum * fNum)
    }

    /// 【业务意图】：根据瑞利/道斯双星分辨判据公式（$116^{\prime\prime} / D_{\mathrm{mm}}$）返回任意试验口径对应的角分辨率阈值（角秒）。
    /// 【边界条件】：口径安全钳制下限为 `1.0 mm`。
    /// 【副作用说明】：纯计算函数。
    public nonisolated func dawesLimitArcseconds(
        forApertureDiameterMM diameterMM: Double
    ) -> Double {
        116.0 / max(1.0, diameterMM)
    }

    /// 【业务意图】：计算当前系统与人类瞳孔、60 mm 入门折射镜、200 mm 杜布森反射镜的扣遮拦有效通光面积及 60 mm 集光倍率。
    /// 【边界条件】：确保有效口径非负，副镜遮拦比钳制在 `[0, 0.85]`。
    /// 【副作用说明】：纯计算函数。
    public nonisolated func computeApertureBucketComparison(
        for snapshot: OpticsWorkbenchSnapshot
    ) -> OpticsApertureBucketComparison {
        let activeD = snapshot.paraxialSummary.entrancePupilDiameterMM
        let activeObs = snapshot.paraxialSummary.centralObstructionRatio
        let perf = snapshot.telescopePerformance

        func collectingAreaCm2(diameterMM: Double, obstructionRatio: Double) -> Double {
            let rCm = (max(0.1, diameterMM) * 0.5) / 10.0
            let eps = min(0.85, max(0.0, obstructionRatio))
            return Double.pi * rCm * rCm * (1.0 - eps * eps)
        }

        let starter60Area = collectingAreaCm2(diameterMM: 60.0, obstructionRatio: 0.0)
        let relativeVs60 = perf.effectiveCollectingAreaCm2 / max(1e-6, starter60Area)

        let specs: [(id: String, label: String, d: Double, eps: Double, isActive: Bool)] = [
            ("eye", "7 mm Human Eye", 7.0, 0.0, false),
            ("starter60", "60 mm Starter Refractor", 60.0, 0.0, false),
            ("active", String(format: "Active %.0f mm Telescope", activeD), activeD, activeObs, true),
            ("dob200", "200 mm Dobsonian", 200.0, 0.22, false)
        ]

        let rows = specs.map { spec in
            OpticsApertureBucketRow(
                id: spec.id,
                label: spec.label,
                diameterMM: spec.d,
                obstructionRatio: spec.eps,
                effectiveCollectingAreaCm2: spec.isActive
                    ? perf.effectiveCollectingAreaCm2
                    : collectingAreaCm2(diameterMM: spec.d, obstructionRatio: spec.eps),
                isActiveSystem: spec.isActive
            )
        }

        return OpticsApertureBucketComparison(
            activeDiameterMM: activeD,
            relativeVs60mmMultiplier: relativeVs60,
            maximumUsefulMagnification: perf.maximumUsefulMagnification,
            theoreticalLimitingMagnitude: perf.theoreticalLimitingMagnitude,
            rows: rows
        )
    }

    /// 【业务意图】：计算并导出圆锥曲面（球面/抛物面/双曲面及当前活跃 $K$ 值）相对于球面基准的矢高偏离剖面（单位：$\mathrm{\mu m}$）。
    /// 【边界条件】：曲率半径极小时返回零偏离序列防止根号域越界。
    /// 【副作用说明】：纯计算函数。
    public nonisolated func computeConicSagittaProfiles(
        radiusOfCurvatureMM rCurv: Double,
        semiApertureMM apertureR: Double,
        activeConicK activeK: Double,
        sampleSteps: Int = 40
    ) -> (maxMagnitudeMicrons: Double, rimDeltaMicrons: Double, series: [OpticsSagittaCurveSeries]) {
        func sagittaDeltaUm(radialHeightMM r: Double, conicK k: Double) -> Double {
            guard rCurv.isFinite, abs(rCurv) > 1.0 else { return 0.0 }
            let c = 1.0 / rCurv
            let r2 = r * r
            let sphereTerm = 1.0 - c * c * r2
            let conicTerm = 1.0 - (1.0 + k) * c * c * r2
            guard sphereTerm >= 0.0, conicTerm >= 0.0 else { return 0.0 }
            let zSphere = (c * r2) / (1.0 + sqrt(sphereTerm))
            let zConic = (c * r2) / (1.0 + sqrt(conicTerm))
            return (zConic - zSphere) * 1_000.0
        }

        let specs: [(label: String, k: Double)] = [
            ("K=0 Sphere", 0.0),
            ("K=-1 Parabola", -1.0),
            ("K=-1.5 Hyperbola", -1.5),
            ("Active K", activeK)
        ]
        let maxMagUm = max(2.0, specs.map { abs(sagittaDeltaUm(radialHeightMM: apertureR, conicK: $0.k)) }.max() ?? 10.0)
        let rimDelta = sagittaDeltaUm(radialHeightMM: apertureR, conicK: activeK)
        let safeSteps = max(8, sampleSteps)

        let series: [OpticsSagittaCurveSeries] = specs.map { spec in
            let pts: [OpticsSpectralFocusPoint] = (0...safeSteps).map { idx in
                let rFrac = -1.0 + 2.0 * (Double(idx) / Double(safeSteps))
                let delta = sagittaDeltaUm(radialHeightMM: rFrac * apertureR, conicK: spec.k)
                return OpticsSpectralFocusPoint(wavelengthNm: rFrac, focusShiftMM: delta)
            }
            return OpticsSagittaCurveSeries(label: spec.label, conicConstantK: spec.k, points: pts)
        }
        return (maxMagUm, rimDelta, series)
    }

    // MARK: - 内部管线辅助方法

    private func withSerializedBenchMutation<T: Sendable>(
        respectCancellation: Bool = true,
        _ operation: () async throws -> T
    ) async throws -> T {
        if respectCancellation {
            try Task.checkCancellation()
        }
        if isBenchMutationActive {
            await withCheckedContinuation { continuation in
                benchMutationWaiters.append(continuation)
            }
        } else {
            isBenchMutationActive = true
        }
        defer {
            if !benchMutationWaiters.isEmpty {
                let next = benchMutationWaiters.removeFirst()
                next.resume()
            } else {
                isBenchMutationActive = false
            }
        }
        if respectCancellation {
            try Task.checkCancellation()
        }
        return try await operation()
    }

    private func currentSnapshotLocked() throws -> OpticsWorkbenchSnapshot {
        if let cachedSnapshot {
            return cachedSnapshot
        }
        let fresh = try buildActiveSnapshot()
        cachedSnapshot = fresh
        return fresh
    }

    private func performSwitchPresetLocked(
        _ kind: OpticalPresetKind,
        autoFocus: Bool
    ) async throws -> OpticsWorkbenchSnapshot {
        var newTrain = OpticalInstrumentPresets.buildPreset(kind, autoFocus: autoFocus)
        let newPerturbations = OpticalInstrumentPresets.defaultPerturbations(for: newTrain)
        if autoFocus {
            newTrain = try refineAutoFocus(for: newTrain, perturbations: newPerturbations)
        }
        activeTrain = newTrain
        activePerturbations = newPerturbations
        activeFaultScenario = nil
        activeBundleConfiguration = Self.defaultBundleConfiguration(for: kind, fieldAngleDeg: newTrain.fieldAngleDeg)
        explorationRunCount += 1

        return try await recomputePersistAndBroadcast(emitEvents: true)
    }

    private func buildActiveSnapshot() throws -> OpticsWorkbenchSnapshot {
        try computeSnapshot(
            for: activeTrain,
            perturbations: activePerturbations,
            bundleConfiguration: activeBundleConfiguration,
            doubleStarSeparationArcsec: doubleStarSeparationArcsec,
            eyepieceFocalLengthMM: selectedEyepieceFocalLengthMM,
            activeFault: activeFaultScenario,
            explorationRuns: explorationRunCount
        )
    }

    private func recomputePersistAndBroadcast(emitEvents: Bool) async throws -> OpticsWorkbenchSnapshot {
        let fresh = try buildActiveSnapshot()
        cachedSnapshot = fresh

        if let draftStore {
            try await draftStore.saveOpticalTrain(activeTrain)
        }
        if emitEvents, let eventBus {
            await eventBus.publishBatch(
                [
                    .opticalTrainModified(
                        presetName: activeTrain.name,
                        surfaceCount: activeTrain.activeSurfaces.count,
                        effectiveFocalLengthMM: fresh.metrics.effectiveFocalLengthMM,
                        strehlRatio: fresh.metrics.strehlRatioEstimate
                    ),
                    .rayTraceCompleted(
                        wavelengthNm: activeTrain.primaryWavelengthNm,
                        rmsSpotRadiusMicrons: fresh.metrics.rmsSpotRadiusMicrons,
                        chromaticShiftMicrons: abs(fresh.metrics.longitudinalChromaticAberrationMM) * 1_000.0
                    )
                ],
                source: "OpticsBenchFacade"
            )
        }
        return fresh
    }

    private func refineAutoFocus(
        for train: OpticalTrain,
        perturbations: [UUID: OpticalSurfacePerturbation]
    ) throws -> OpticalTrain {
        let paraxial = try abcdAnalyzer.analyze(train: train, wavelengthNm: train.primaryWavelengthNm)
        var aligned = train
        if !paraxial.isAfocalSystem && paraxial.optimalFocalPlaneZMM.isFinite {
            aligned.focalPlaneZMillimeters = paraxial.optimalFocalPlaneZMM
        }
        let refinedZ = try rayTracer.findBestFocusZ(
            for: aligned,
            wavelengthNm: aligned.primaryWavelengthNm,
            searchHalfSpanMM: 35.0,
            perturbations: perturbations
        )
        if refinedZ.isFinite {
            aligned.focalPlaneZMillimeters = refinedZ
        }
        return aligned
    }

    private static func defaultBundleConfiguration(
        for presetKind: OpticalPresetKind,
        fieldAngleDeg: Double
    ) -> RayTraceBundleConfiguration {
        let wavelengths: [Double]
        switch presetKind {
        case .apochromaticTriplet:
            wavelengths = FraunhoferSpectralLine.fourBandApochromat.map(\.wavelengthNm)
        default:
            wavelengths = FraunhoferSpectralLine.rgbThreeBand.map(\.wavelengthNm)
        }
        return RayTraceBundleConfiguration(
            wavelengthsNm: wavelengths,
            fieldAngleDeg: fieldAngleDeg,
            fieldAzimuthDeg: 90.0,
            spotSamplingPattern: .hexapolarRings(ringCount: 5),
            meridionalFanCount: 11,
            objectDistanceMM: .infinity,
            launchBackoffMM: 36.0
        )
    }

    private static func resolvePresetKind(fromSeedIdentifier identifier: String) -> OpticalPresetKind {
        let lowered = identifier.lowercased()
        if lowered.contains("singlet") || lowered.contains("crown") || lowered.contains("snell") {
            return .singletSphericalRefractor
        } else if lowered.contains("apo") || lowered.contains("triplet") || lowered.contains("caf2") {
            return .apochromaticTriplet
        } else if lowered.contains("newton") || lowered.contains("parabol") {
            return .newtonianParabolicReflector
        } else if lowered.contains("cassegrain") {
            return .cassegrainReflector
        } else if lowered.contains("kepler") || lowered.contains("eyepiece") || lowered.contains("airy") {
            return .keplerianTelescopeWithEyepiece
        } else {
            return .achromaticDoubletFraunhofer
        }
    }
}
