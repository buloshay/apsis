import Foundation

/// 【职责说明】：集中维护月球轨道、日食/月食影锥尺度、沙罗周期与地球潮汐力场物理标准常数。
/// 【设计模式】：静态物理常数命名空间（Static Physical Constants Namespace）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum LunarTidalConstants {
    /// 太阳平均物理半径（单位：$\mathrm{km}$）。
    public static let sunRadiusKm: Double = 696_340.0
    /// 地球平均物理半径（单位：$\mathrm{km}$）。
    public static let earthMeanRadiusKm: Double = 6_371.0
    /// 地球赤道半径（单位：$\mathrm{km}$）。
    public static let earthEquatorialRadiusKm: Double = AstronomicalConstants.earthEquatorialRadiusMeters / 1_000.0
    /// 月球平均物理半径（单位：$\mathrm{km}$）。
    public static let moonRadiusKm: Double = 1_737.4
    /// 月地平均半长轴距离（单位：$\mathrm{km}$）。
    public static let meanMoonDistanceKm: Double = 384_400.0
    /// 月球近地点典型距离（单位：$\mathrm{km}$）。
    public static let perigeeMoonDistanceKm: Double = 356_500.0
    /// 月球远地点典型距离（单位：$\mathrm{km}$）。
    public static let apogeeMoonDistanceKm: Double = 406_700.0
    /// 日地平均距离 $1\ \mathrm{AU}$（单位：$\mathrm{km}$）。
    public static let astronomicalUnitKm: Double = AstronomicalConstants.astronomicalUnitMeters / 1_000.0
    /// 月球轨道相对黄道的标准倾角（白道倾角，单位：度）。
    public static let nominalLunarInclinationDeg: Double = 5.145
    /// 月球轨道标准离心率。
    public static let nominalLunarEccentricity: Double = 0.0549
    /// 朔望月长度（两个新月间平均间隔，单位：天）。
    public static let synodicMonthDays: Double = 29.530_588_861
    /// 交点月长度（月球连续两次穿过同一黄白交点间隔，单位：天）。
    public static let draconicMonthDays: Double = 27.212_220_817
    /// 近点月长度（月球连续两次过近地点间隔，单位：天）。
    public static let anomalisticMonthDays: Double = 27.554_549_88
    /// 黄白交点逆行进动速率（约 18.6 年退行一周，单位：度/天）。
    public static let nodalPrecessionDegPerDay: Double = -0.052_953_77
    /// 沙罗食周期（223 个朔望月约合 18 年 11 天 8 小时，单位：天）。
    public static let sarosCycleDays: Double = 6_585.321_1
    /// 月食地球大气折射对本影与半影边缘的 Danjon 经验放大因子（2%）。
    public static let earthShadowAtmosphericEnlargement: Double = 1.02
    /// 地球海洋潮汐二阶弹性勒夫数衰减因子 $(1 + k_2 - h_2)$。
    public static let earthTidalLoveFactor: Double = 0.694
    /// 太阳相对于月球的平均引潮力振幅权重比（约 `0.460`）。
    public static let nominalSolarToLunarTidalRatio: Double = 0.459_0
}

/// 【职责说明】：标识月亮阴晴圆缺的八大经典月相分类。
/// 【设计模式】：枚举标签（Phase Classification Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum LunarPhaseName: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 新月/朔（地心视黄经差约 $0^\circ$，日食潜在窗口）。
    case newMoon
    /// 娥眉月（渐盈）。
    case waxingCrescent
    /// 上弦月（东距角 $90^\circ$，引发小潮）。
    case firstQuarter
    /// 渐盈凸月。
    case waxingGibbous
    /// 满月/望（距角 $180^\circ$，月食潜在窗口与大潮）。
    case fullMoon
    /// 渐亏凸月。
    case waningGibbous
    /// 下弦月（西距角 $90^\circ$，引发小潮）。
    case thirdQuarter
    /// 残月（渐亏）。
    case waningCrescent

    /// 面向 UI 与学习卡片的纯英文月相名称。
    public var displayTitle: String {
        switch self {
        case .newMoon: return "New Moon"
        case .waxingCrescent: return "Waxing Crescent"
        case .firstQuarter: return "First Quarter"
        case .waxingGibbous: return "Waxing Gibbous"
        case .fullMoon: return "Full Moon"
        case .waningGibbous: return "Waning Gibbous"
        case .thirdQuarter: return "Third Quarter"
        case .waningCrescent: return "Waning Crescent"
        }
    }
}

/// 【职责说明】：刻画给定儒略日时刻月球在三维倾斜白道平面内的空间矢量、黄白交点相位、月相与瞬时视半径。
/// 【设计模式】：三维轨道星历快照值对象（3D Ephemeris Snapshot DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LunarOrbitSnapshot: Sendable, Codable, Equatable, Hashable {
    /// 计算参考儒略日。
    public let julianDate: Double
    /// 生效的月球白道倾角（度）。
    public let lunarInclinationDeg: Double
    /// 升交点黄经 $\Omega$（度）。
    public let ascendingNodeLongitudeDeg: Double
    /// 降交点黄经 $\Omega + 180^\circ$（度）。
    public let descendingNodeLongitudeDeg: Double
    /// 月球地心黄道三维位置矢量（单位：$\mathrm{km}$）。
    public let geocentricEclipticKm: Vector3D
    /// 太阳地心黄道三维方向单位矢量。
    public let sunDirectionUnit: Vector3D
    /// 月地瞬时中心距离（单位：$\mathrm{km}$）。
    public let moonDistanceKm: Double
    /// 日地瞬时中心距离（单位：$\mathrm{km}$）。
    public let sunDistanceKm: Double
    /// 月球地心黄经 $\lambda_{\mathrm{Moon}}$（度）。
    public let lunarEclipticLongitudeDeg: Double
    /// 月球地心黄纬 $\beta_{\mathrm{Moon}}$（度）。
    public let lunarEclipticLatitudeDeg: Double
    /// 太阳地心黄经 $\lambda_\odot$（度）。
    public let solarEclipticLongitudeDeg: Double
    /// 月球相对太阳的黄经角距（$0^\circ$ 朔，$180^\circ$ 望，度）。
    public let elongationFromSunDeg: Double
    /// 月相照明比例（`0.0 ~ 1.0`）。
    public let illuminatedFraction: Double
    /// 对应月相中文类别对应的英文名称。
    public let phaseName: LunarPhaseName
    /// 月球距最近黄白交点的幅角距离（`0° ~ 90°`，越接近 0 越容易发生交食）。
    public let angularDistanceToNearestNodeDeg: Double
    /// 太阳瞬时地心视半径（度）。
    public let sunAngularRadiusDeg: Double
    /// 月球瞬时地心视半径（度）。
    public let moonAngularRadiusDeg: Double
    /// 是否进入日食交点临界带（新月前后且黄纬在日食极限之内）。
    public let isInSolarEclipseSeason: Bool
    /// 是否进入月食交点临界带（满月前后且黄纬在月食极限之内）。
    public let isInLunarEclipseSeason: Bool

    /// 【业务意图】：构建月球三维倾斜轨道与交点对齐快照。
    /// 【边界条件】：照明比例钳制在 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        julianDate: Double,
        lunarInclinationDeg: Double,
        ascendingNodeLongitudeDeg: Double,
        descendingNodeLongitudeDeg: Double,
        geocentricEclipticKm: Vector3D,
        sunDirectionUnit: Vector3D,
        moonDistanceKm: Double,
        sunDistanceKm: Double,
        lunarEclipticLongitudeDeg: Double,
        lunarEclipticLatitudeDeg: Double,
        solarEclipticLongitudeDeg: Double,
        elongationFromSunDeg: Double,
        illuminatedFraction: Double,
        phaseName: LunarPhaseName,
        angularDistanceToNearestNodeDeg: Double,
        sunAngularRadiusDeg: Double,
        moonAngularRadiusDeg: Double,
        isInSolarEclipseSeason: Bool,
        isInLunarEclipseSeason: Bool
    ) {
        self.julianDate = julianDate
        self.lunarInclinationDeg = lunarInclinationDeg
        self.ascendingNodeLongitudeDeg = ascendingNodeLongitudeDeg
        self.descendingNodeLongitudeDeg = descendingNodeLongitudeDeg
        self.geocentricEclipticKm = geocentricEclipticKm
        self.sunDirectionUnit = sunDirectionUnit
        self.moonDistanceKm = moonDistanceKm
        self.sunDistanceKm = sunDistanceKm
        self.lunarEclipticLongitudeDeg = lunarEclipticLongitudeDeg
        self.lunarEclipticLatitudeDeg = lunarEclipticLatitudeDeg
        self.solarEclipticLongitudeDeg = solarEclipticLongitudeDeg
        self.elongationFromSunDeg = elongationFromSunDeg
        self.illuminatedFraction = min(1.0, max(0.0, illuminatedFraction))
        self.phaseName = phaseName
        self.angularDistanceToNearestNodeDeg = angularDistanceToNearestNodeDeg
        self.sunAngularRadiusDeg = sunAngularRadiusDeg
        self.moonAngularRadiusDeg = moonAngularRadiusDeg
        self.isInSolarEclipseSeason = isInSolarEclipseSeason
        self.isInLunarEclipseSeason = isInLunarEclipseSeason
    }
}

/// 【职责说明】：描述太阳-遮挡体-受影面之间的精确三维几何圆锥本影、伪本影（反影锥）与半影参数。
/// 【设计模式】：几何解析快照值对象（Cone Geometry Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ShadowConeParameters: Sendable, Codable, Equatable, Hashable {
    /// 是否为日食影锥（`true` 为月球遮挡太阳投射向地球；`false` 为地球遮挡太阳投射向月球）。
    public let isSolarEclipse: Bool
    /// 本影锥顶点距离遮挡天体球心的轴向长度 $L_u$（单位：$\mathrm{km}$）。
    public let umbraVertexLengthKm: Double
    /// 半影锥顶点距离遮挡天体球心的轴向长度 $L_p$（单位：$\mathrm{km}$）。
    public let penumbraVertexLengthKm: Double
    /// 在目标受影天体中心平面处的本影半径（日食若越过顶点落入伪本影区则为负值，单位：$\mathrm{km}$）。
    public let umbraRadiusAtTargetCenterKm: Double
    /// 在目标受影天体最接近遮挡体近端表面的本影半径（决定日全食/混合全环食界限，单位：$\mathrm{km}$）。
    public let umbraRadiusAtNearSurfaceKm: Double
    /// 在目标受影天体平面处的半影半径（单位：$\mathrm{km}$）。
    public let penumbraRadiusAtTargetKm: Double
    /// 本影锥半顶角（度）。
    public let umbraHalfAngleDeg: Double
    /// 半影锥半张角（度）。
    public let penumbraHalfAngleDeg: Double

    /// 【业务意图】：构建三维影锥解析参数集。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        isSolarEclipse: Bool,
        umbraVertexLengthKm: Double,
        penumbraVertexLengthKm: Double,
        umbraRadiusAtTargetCenterKm: Double,
        umbraRadiusAtNearSurfaceKm: Double,
        penumbraRadiusAtTargetKm: Double,
        umbraHalfAngleDeg: Double,
        penumbraHalfAngleDeg: Double
    ) {
        self.isSolarEclipse = isSolarEclipse
        self.umbraVertexLengthKm = umbraVertexLengthKm
        self.penumbraVertexLengthKm = penumbraVertexLengthKm
        self.umbraRadiusAtTargetCenterKm = umbraRadiusAtTargetCenterKm
        self.umbraRadiusAtNearSurfaceKm = umbraRadiusAtNearSurfaceKm
        self.penumbraRadiusAtTargetKm = penumbraRadiusAtTargetKm
        self.umbraHalfAngleDeg = umbraHalfAngleDeg
        self.penumbraHalfAngleDeg = penumbraHalfAngleDeg
    }
}

/// 【职责说明】：记录搜索未来日月食窗口时探测到的单个交食峰谷事件摘要。
/// 【设计模式】：事件检索记录（Search Result DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct EclipseWindowEvent: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 唯一事件键。
    public var id: String { "\(isSolarEclipse ? "SOL" : "LUN")_\(Int(peakJulianDate * 100))" }
    /// 是否为日食。
    public let isSolarEclipse: Bool
    /// 食甚参考儒略日。
    public let peakJulianDate: Double
    /// 食相分类。
    public let classification: EclipseClassification
    /// 最大面积遮挡比例（`0.0 ~ 1.0`）。
    public let maxObscurationFraction: Double
    /// 最小中心角距（度）。
    public let minimumSeparationDeg: Double
    /// 估算中心带全/环食或全月食持续时长提示（分钟）。
    public let estimatedCentralDurationMinutes: Double

    /// 【业务意图】：构建交食窗口探测结果记录。
    /// 【边界条件】：遮挡率与时长非负。
    /// 【副作用说明】：无。
    public init(
        isSolarEclipse: Bool,
        peakJulianDate: Double,
        classification: EclipseClassification,
        maxObscurationFraction: Double,
        minimumSeparationDeg: Double,
        estimatedCentralDurationMinutes: Double
    ) {
        self.isSolarEclipse = isSolarEclipse
        self.peakJulianDate = peakJulianDate
        self.classification = classification
        self.maxObscurationFraction = min(1.0, max(0.0, maxObscurationFraction))
        self.minimumSeparationDeg = max(0.0, minimumSeparationDeg)
        self.estimatedCentralDurationMinutes = max(0.0, estimatedCentralDurationMinutes)
    }
}

/// 【职责说明】：描述基于开普勒第二定律瞬时角速度与日地月影锥几何弦长推导的食相接触持续时长明细。
/// 【设计模式】：数值计算结果值对象（Contact Duration DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct EclipseContactDurations: Sendable, Codable, Equatable, Hashable {
    /// 瞬时相对会合角速度 $\omega_{\mathrm{rel}} = \omega_{\mathrm{Moon}}(d) - \omega_\odot(r_\odot)$（单位：度/分钟）。
    public let relativeSynodicAngularVelocityDegPerMin: Double
    /// 偏食或半影外切弦半角 $\theta_{\mathrm{part}} = \sqrt{\max(0, (R_1 + R_2)^2 - \sigma^2)}$（单位：度）。
    public let partialChordHalfAngleDeg: Double
    /// 全食或环食内切弦半角 $\theta_{\mathrm{inner}} = \sqrt{\max(0, |R_1 - R_2|^2 - \sigma^2)}$（单位：度）。
    public let innerChordHalfAngleDeg: Double
    /// 偏食或半影阶段总持续时长（$2\theta_{\mathrm{part}} / \omega_{\mathrm{rel}}$，单位：分钟）。
    public let partialDurationMinutes: Double
    /// 全食、环食或全环食核心阶段持续时长（$2\theta_{\mathrm{inner}} / \omega_{\mathrm{rel}}$，单位：分钟）。
    public let totalityOrAnnularityMinutes: Double
    /// 面向事件摘要的主导食相阶段时长（全/环/全环返回核心阶段时长，偏/半影返回偏/半影时长，单位：分钟）。
    public let primaryStageDurationMinutes: Double

    /// 【业务意图】：构造交食几何弦长与持续时长计算结果。
    /// 【边界条件】：所有角速度与时长均钳制非负。
    /// 【副作用说明】：无。
    public init(
        relativeSynodicAngularVelocityDegPerMin: Double,
        partialChordHalfAngleDeg: Double,
        innerChordHalfAngleDeg: Double,
        partialDurationMinutes: Double,
        totalityOrAnnularityMinutes: Double,
        primaryStageDurationMinutes: Double
    ) {
        self.relativeSynodicAngularVelocityDegPerMin = max(0.0, relativeSynodicAngularVelocityDegPerMin)
        self.partialChordHalfAngleDeg = max(0.0, partialChordHalfAngleDeg)
        self.innerChordHalfAngleDeg = max(0.0, innerChordHalfAngleDeg)
        self.partialDurationMinutes = max(0.0, partialDurationMinutes)
        self.totalityOrAnnularityMinutes = max(0.0, totalityOrAnnularityMinutes)
        self.primaryStageDurationMinutes = max(0.0, primaryStageDurationMinutes)
    }
}

/// 【职责说明】：汇总特定日月相位角下的潮汐叠加类型（大潮/小潮/中间过渡潮）、对称隆起幅度与极限拖曳力指标。
/// 【设计模式】：场统计摘要值对象（Field Summary DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TidalFieldSummary: Sendable, Codable, Equatable, Hashable {
    /// 日月相对于地心的夹角（`0°` 朔、`90°` 上弦、`180°` 望、`270°` 下弦）。
    public let lunarSolarPhaseAngleDeg: Double
    /// 当前月球相对贡献权重（逆立方距离归一）。
    public let lunarWeight: Double
    /// 当前太阳相对贡献权重（相对月球约 `0.46`）。
    public let solarWeight: Double
    /// 是否处于大潮增强窗口（朔望前后 $\pm 22.5^\circ$）。
    public let isSpringTide: Bool
    /// 是否处于小潮抵消窗口（上下弦前后 $\pm 22.5^\circ$）。
    public let isNeapTide: Bool
    /// 面向月球近端的最大平衡潮峰高（米）。
    public let nearSideMaxBulgeMeters: Double
    /// 背向月球远端的最大平衡潮峰高（米，证明远近两侧同时隆起）。
    public let farSideMaxBulgeMeters: Double
    /// 垂直于地月连线的低潮谷底水深下降（米，通常为负值）。
    public let quadratureLowTideMeters: Double
    /// 峰值潮差（高潮减低潮，米）。
    public let peakTidalRangeMeters: Double
    /// 月球导致的地球赤道最大微分引力加速度（$\mathrm{m/s^2}$，数量级 $\sim 1.1\times 10^{-6}$）。
    public let peakDifferentialAccelerationMetersPerSec2: Double
    /// 潮汐分类纯英文标签（`"Spring Tide"`, `"Neap Tide"`, `"Intermediate Tide"`）。
    public let regimeLabel: String

    /// 【业务意图】：构建潮汐力场汇总指标。
    /// 【边界条件】：潮差与加速度非负。
    /// 【副作用说明】：无。
    public init(
        lunarSolarPhaseAngleDeg: Double,
        lunarWeight: Double,
        solarWeight: Double,
        isSpringTide: Bool,
        isNeapTide: Bool,
        nearSideMaxBulgeMeters: Double,
        farSideMaxBulgeMeters: Double,
        quadratureLowTideMeters: Double,
        peakTidalRangeMeters: Double,
        peakDifferentialAccelerationMetersPerSec2: Double,
        regimeLabel: String
    ) {
        self.lunarSolarPhaseAngleDeg = lunarSolarPhaseAngleDeg
        self.lunarWeight = lunarWeight
        self.solarWeight = solarWeight
        self.isSpringTide = isSpringTide
        self.isNeapTide = isNeapTide
        self.nearSideMaxBulgeMeters = nearSideMaxBulgeMeters
        self.farSideMaxBulgeMeters = farSideMaxBulgeMeters
        self.quadratureLowTideMeters = quadratureLowTideMeters
        self.peakTidalRangeMeters = max(0.0, peakTidalRangeMeters)
        self.peakDifferentialAccelerationMetersPerSec2 = max(0.0, peakDifferentialAccelerationMetersPerSec2)
        self.regimeLabel = regimeLabel
    }
}

/// 【职责说明】：量化潮汐隆起滞后角导致的潮汐制动扭矩、天体自转角动量损失（地球白昼变长）与卫星轨道外推速率，阐明潮汐锁定物理直觉。
/// 【设计模式】：力学扭矩诊断值对象（Torque Intuition DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TidalLockingTorqueAnalysis: Sendable, Codable, Equatable, Hashable {
    /// 潮汐隆起超前地月连线的滞后相角（地球约 `2.1°`）。
    public let bulgeLeadAngleDeg: Double
    /// 是否已完成 1:1 自转-公转潮汐锁定。
    public let isTidallyLocked: Bool
    /// 作用在主星上的净潮汐制动扭矩（单位：$\mathrm{N\cdot m}$，负值表示减速）。
    public let netSpinTorqueNewtonMeters: Double
    /// 地球自转周期每世纪延长的毫秒数（实测地球约 `+1.7 ms/century`）。
    public let dayLengtheningMillisecondsPerCentury: Double
    /// 月球因角动量守恒每年向外退行的厘米数（激光测距实测约 `+3.8 cm/yr`）。
    public let lunarRecessionCentimetersPerYear: Double
    /// 面向学习者的英文物理直觉解析。
    public let physicalIntuitionSummary: String

    /// 【业务意图】：构建潮汐锁定力矩与演化率分析结果。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        bulgeLeadAngleDeg: Double,
        isTidallyLocked: Bool,
        netSpinTorqueNewtonMeters: Double,
        dayLengtheningMillisecondsPerCentury: Double,
        lunarRecessionCentimetersPerYear: Double,
        physicalIntuitionSummary: String
    ) {
        self.bulgeLeadAngleDeg = bulgeLeadAngleDeg
        self.isTidallyLocked = isTidallyLocked
        self.netSpinTorqueNewtonMeters = netSpinTorqueNewtonMeters
        self.dayLengtheningMillisecondsPerCentury = dayLengtheningMillisecondsPerCentury
        self.lunarRecessionCentimetersPerYear = lunarRecessionCentimetersPerYear
        self.physicalIntuitionSummary = physicalIntuitionSummary
    }
}

/// 【职责说明】：求解地球表面 $360^\circ$ 精确三维微分引力场 $\Delta\mathbf{g}(\mathbf{r}) = \mathbf{g}(\mathbf{r}) - \mathbf{g}(\mathbf{r}_{\mathrm{center}})$、大小潮线性叠加与潮汐锁定力矩演化。
/// 【设计模式】：无状态物理场求解器（Stateless Field Solver）。
/// 【设计原则】：遵循单一职责原则(SRP)与第一性原理矢量推导原则，绝不使用粗略伪公式替代牛顿引力矢量差。
public struct TidalForceFieldSolver: Sendable {
    /// 【业务意图】：初始化潮汐微分引力场求解器。
    /// 【边界条件】：无内部状态。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：围绕地球赤道圆周均匀采样计算月日联合微分引潮力矢量、径向拉伸分量、切向水平拖曳分量与平衡潮汐高度。
    /// 【边界条件】：`sampleCount` 钳制在 `[12, 360]`，月地距离按 `[300_000, 480_000] km` 保护防奇异；支持 `farSideDifferentialPolarity` 注入背月侧微分极性故障。
    /// 【副作用说明】：纯函数，无副作用。
    public func solveTidalFieldRing(
        lunarSolarPhaseAngleDeg: Double,
        moonDistanceKm: Double = LunarTidalConstants.meanMoonDistanceKm,
        sunDistanceAU: Double = 1.0,
        sampleCount: Int = 72,
        farSideDifferentialPolarity: Double = 1.0
    ) -> (samples: [TidalVectorSample], summary: TidalFieldSummary) {
        let count = min(360, max(12, sampleCount))
        let clampedMoonDistMeters = min(480_000_000.0, max(300_000_000.0, moonDistanceKm * 1_000.0))
        let clampedSunDistMeters = min(1.5, max(0.5, sunDistanceAU)) * AstronomicalConstants.astronomicalUnitMeters
        let earthRadiusMeters = AstronomicalConstants.earthEquatorialRadiusMeters

        // 月球位于 +X 方向；太阳相对地月连线处于 phaseRad 方向
        let phaseRad = AngleHelper.degreesToRadians(lunarSolarPhaseAngleDeg)
        let moonCenterVector = Vector2D(x: clampedMoonDistMeters, y: 0.0)
        let sunCenterVector = Vector2D(
            x: clampedSunDistMeters * cos(phaseRad),
            y: clampedSunDistMeters * sin(phaseRad)
        )

        // 参考标称引潮加速度尺度 2 * mu_Moon * R_earth / D_mean^3 (~1.10e-6 m/s^2)
        let meanMoonDistMeters = LunarTidalConstants.meanMoonDistanceKm * 1_000.0
        let nominalLunarPeakAccel = 2.0 * AstronomicalConstants.moonGravitationalParameterMu
            * earthRadiusMeters / pow(meanMoonDistMeters, 3.0)

        let lunarWeight = pow(meanMoonDistMeters / clampedMoonDistMeters, 3.0)
        let solarTidalScale = (AstronomicalConstants.solarGravitationalParameterMu / pow(clampedSunDistMeters, 3.0))
            / (AstronomicalConstants.moonGravitationalParameterMu / pow(meanMoonDistMeters, 3.0))

        let earthSurfaceGravity = AstronomicalConstants.earthGravitationalParameterMu / (earthRadiusMeters * earthRadiusMeters)

        var samples: [TidalVectorSample] = []
        samples.reserveCapacity(count)

        var nearBulge = -Double.infinity
        var farBulge = -Double.infinity
        var minHeight = Double.infinity
        var maxPeakAccel = 0.0

        for idx in 0..<count {
            let angleDeg = (Double(idx) / Double(count)) * 360.0
            let thetaRad = AngleHelper.degreesToRadians(angleDeg)
            let unitPos = Vector2D(x: cos(thetaRad), y: sin(thetaRad))
            let surfacePosMeters = unitPos * earthRadiusMeters

            // 严格计算牛顿引力矢量差 Δg = g(r) - g(0)
            let deltaMoonRaw = exactDifferentialGravity(
                surfacePointMeters: surfacePosMeters,
                perturberCenterMeters: moonCenterVector,
                perturberMu: AstronomicalConstants.moonGravitationalParameterMu
            )
            let isFarHemisphere = unitPos.x < -1e-9
            let deltaMoon = isFarHemisphere ? (deltaMoonRaw * farSideDifferentialPolarity) : deltaMoonRaw
            let deltaSun = exactDifferentialGravity(
                surfacePointMeters: surfacePosMeters,
                perturberCenterMeters: sunCenterVector,
                perturberMu: AstronomicalConstants.solarGravitationalParameterMu
            )
            let totalDeltaG = deltaMoon + deltaSun
            maxPeakAccel = max(maxPeakAccel, totalDeltaG.magnitude)

            // 归一化以便于 UI 画布直接按地球半径尺度绘制双极挤压拉伸矢环
            let normalizedVec = totalDeltaG / max(1e-12, nominalLunarPeakAccel)
            let radialUnit = unitPos
            let tangentialUnit = unitPos.perpendicular
            let radialComp = normalizedVec.dot(radialUnit)
            let tangentialComp = normalizedVec.dot(tangentialUnit)

            // 二阶潮汐等势面高度 ζ = U_tidal / g * LoveFactor
            let cosThetaMoon = unitPos.dot(Vector2D.unitX)
            let cosThetaSun = unitPos.dot(Vector2D(x: cos(phaseRad), y: sin(phaseRad)))
            let moonPotentialRaw = (AstronomicalConstants.moonGravitationalParameterMu * pow(earthRadiusMeters, 2.0)
                / (2.0 * pow(clampedMoonDistMeters, 3.0) * earthSurfaceGravity)) * (3.0 * cosThetaMoon * cosThetaMoon - 1.0)
            let moonPotentialHeight = isFarHemisphere ? (moonPotentialRaw * farSideDifferentialPolarity) : moonPotentialRaw
            let sunPotentialHeight = (AstronomicalConstants.solarGravitationalParameterMu * pow(earthRadiusMeters, 2.0)
                / (2.0 * pow(clampedSunDistMeters, 3.0) * earthSurfaceGravity)) * (3.0 * cosThetaSun * cosThetaSun - 1.0)
            let equilibriumMeters = (moonPotentialHeight + sunPotentialHeight) * LunarTidalConstants.earthTidalLoveFactor

            if idx == 0 {
                nearBulge = equilibriumMeters
            }
            if abs(angleDeg - 180.0) <= (360.0 / Double(count)) * 0.51 {
                farBulge = max(farBulge, equilibriumMeters)
            }
            minHeight = min(minHeight, equilibriumMeters)

            samples.append(
                TidalVectorSample(
                    surfaceAngleDeg: angleDeg,
                    surfaceUnitPosition: unitPos,
                    differentialAccelerationVector: normalizedVec,
                    radialComponent: radialComp,
                    tangentialComponent: tangentialComp,
                    equilibriumTideMeters: equilibriumMeters
                )
            )
        }

        // 如果因采样数为奇数未能精准落在 180°，直接解析评估背月侧峰高保证准确性
        if !farBulge.isFinite {
            let cosThetaSunFar = -cos(phaseRad)
            let moonFar = (AstronomicalConstants.moonGravitationalParameterMu * pow(earthRadiusMeters, 2.0)
                / (2.0 * pow(clampedMoonDistMeters, 3.0) * earthSurfaceGravity)) * 2.0 * farSideDifferentialPolarity
            let sunFar = (AstronomicalConstants.solarGravitationalParameterMu * pow(earthRadiusMeters, 2.0)
                / (2.0 * pow(clampedSunDistMeters, 3.0) * earthSurfaceGravity)) * (3.0 * cosThetaSunFar * cosThetaSunFar - 1.0)
            farBulge = (moonFar + sunFar) * LunarTidalConstants.earthTidalLoveFactor
        }

        let wrappedPhase = AngleHelper.wrapZeroTo360(lunarSolarPhaseAngleDeg)
        let distFromSyzygy = min(
            abs(AngleHelper.wrapMinus180To180(wrappedPhase)),
            abs(AngleHelper.wrapMinus180To180(wrappedPhase - 180.0))
        )
        let distFromQuadrature = min(
            abs(AngleHelper.wrapMinus180To180(wrappedPhase - 90.0)),
            abs(AngleHelper.wrapMinus180To180(wrappedPhase - 270.0))
        )
        let isSpring = distFromSyzygy <= 22.5
        let isNeap = distFromQuadrature <= 22.5
        let regimeLabel = isSpring ? "Spring Tide" : (isNeap ? "Neap Tide" : "Intermediate Tide")

        let summary = TidalFieldSummary(
            lunarSolarPhaseAngleDeg: wrappedPhase,
            lunarWeight: lunarWeight,
            solarWeight: solarTidalScale,
            isSpringTide: isSpring,
            isNeapTide: isNeap,
            nearSideMaxBulgeMeters: nearBulge,
            farSideMaxBulgeMeters: farBulge,
            quadratureLowTideMeters: minHeight,
            peakTidalRangeMeters: max(nearBulge, farBulge) - minHeight,
            peakDifferentialAccelerationMetersPerSec2: maxPeakAccel,
            regimeLabel: regimeLabel
        )
        return (samples, summary)
    }

    /// 【业务意图】：计算地球自转携带潮汐隆起超前月球连线所产生的潮汐摩擦制动扭矩、白昼延长速率与地月角动量转移退行率。
    /// 【边界条件】：当 `spinPeriodHours` 接近或等于 `orbitalPeriodDays * 24` 时自动判定已完成潮汐锁定（如月球现态）。
    /// 【副作用说明】：纯计算函数。
    public func analyzeTidalLockingTorque(
        spinPeriodHours: Double = 23.934_469_6,
        orbitalPeriodDays: Double = 27.321_661,
        bulgeLeadAngleDeg: Double = 2.1,
        moonDistanceKm: Double = LunarTidalConstants.meanMoonDistanceKm
    ) -> TidalLockingTorqueAnalysis {
        let orbitalHours = max(1.0, orbitalPeriodDays * 24.0)
        let spinDiff = abs(spinPeriodHours - orbitalHours) / orbitalHours
        if spinDiff < 0.02 || abs(bulgeLeadAngleDeg) < 1e-4 {
            return TidalLockingTorqueAnalysis(
                bulgeLeadAngleDeg: 0.0,
                isTidallyLocked: true,
                netSpinTorqueNewtonMeters: 0.0,
                dayLengtheningMillisecondsPerCentury: 0.0,
                lunarRecessionCentimetersPerYear: 0.0,
                physicalIntuitionSummary: "Spin and orbital angular velocities match in 1:1 resonance, aligning the tidal bulge directly along the line of centers so net torque vanishes."
            )
        }

        let rMoonMeters = max(100_000_000.0, moonDistanceKm * 1_000.0)
        let rEarthMeters = AstronomicalConstants.earthEquatorialRadiusMeters
        let k2Love = 0.299
        let lagRad = AngleHelper.degreesToRadians(bulgeLeadAngleDeg)
        let sin2Lag = sin(2.0 * lagRad)
        let gMoonMassKg = OrbitalBodyCatalog.moon.massKg

        // MacDonald 潮汐耗散扭矩公式 τ ≈ - (3/2) * k2 * G * M_moon^2 * R_earth^5 / r^6 * sin(2 * delta)
        let spinSign = spinPeriodHours < orbitalHours ? -1.0 : 1.0
        let torqueMagnitude = 1.5 * k2Love * AstronomicalConstants.gravitationalConstant
            * gMoonMassKg * gMoonMassKg * pow(rEarthMeters, 5.0)
            / pow(rMoonMeters, 6.0) * abs(sin2Lag)
        let netTorque = spinSign * torqueMagnitude

        // 地球转动惯量 I ≈ 0.3307 * M_earth * R_earth^2 (~8.034e37 kg·m^2)
        let earthInertia = 0.3307 * OrbitalBodyCatalog.earth.massKg * rEarthMeters * rEarthMeters
        let angularDecel = netTorque / earthInertia
        let secondsPerCentury = 100.0 * 365.25 * 86_400.0
        let spinOmega = AngleHelper.twoPi / (max(0.1, spinPeriodHours) * 3_600.0)
        let deltaOmega = angularDecel * secondsPerCentury
        let deltaPeriodSeconds = -AngleHelper.twoPi * deltaOmega / (spinOmega * spinOmega)
        let dayLengtheningMsPerCentury = deltaPeriodSeconds * 1_000.0

        // 角动量守恒：da/dt = 2 * (-τ) * sqrt(a / (G * (M_E + M_M))) / M_reduced
        let mE = OrbitalBodyCatalog.earth.massKg
        let mM = gMoonMassKg
        let reducedMass = (mE * mM) / (mE + mM)
        let muTotal = AstronomicalConstants.gravitationalConstant * (mE + mM)
        let dadtMetersPerSec = (2.0 * (-netTorque) * sqrt(rMoonMeters / muTotal)) / (reducedMass * rMoonMeters) * rMoonMeters
        let recessionCmPerYear = dadtMetersPerSec * AstronomicalConstants.julianYearSeconds * 100.0

        return TidalLockingTorqueAnalysis(
            bulgeLeadAngleDeg: bulgeLeadAngleDeg,
            isTidallyLocked: false,
            netSpinTorqueNewtonMeters: netTorque,
            dayLengtheningMillisecondsPerCentury: dayLengtheningMsPerCentury,
            lunarRecessionCentimetersPerYear: recessionCmPerYear,
            physicalIntuitionSummary: "Fast planetary rotation drags the tidal bulge ahead of the Earth-Moon axis; the Moon pulls backward on this leading mass, braking Earth's spin while slinging the Moon outward."
        )
    }

    /// 【业务意图】：精确计算球面点 $\mathbf{r}$ 与地心 $\mathbf{0}$ 处承受目标天体牛顿引力加速度的矢量差。
    /// 【边界条件】：自动防范两点重合导致的零除奇异。
    /// 【副作用说明】：纯函数。
    private func exactDifferentialGravity(
        surfacePointMeters: Vector2D,
        perturberCenterMeters: Vector2D,
        perturberMu: Double
    ) -> Vector2D {
        let toBodyFromSurface = perturberCenterMeters - surfacePointMeters
        let dSurf = max(1.0, toBodyFromSurface.magnitude)
        let dCenter = max(1.0, perturberCenterMeters.magnitude)

        let gAtSurface = toBodyFromSurface * (perturberMu / (dSurf * dSurf * dSurf))
        let gAtCenter = perturberCenterMeters * (perturberMu / (dCenter * dCenter * dCenter))
        return gAtSurface - gAtCenter
    }
}

/// 【职责说明】：计算月球三维倾斜白道轨道运动、黄白交点退行进动、日食与月食精确圆锥影区几何（含本影/伪本影/半影及精确圆面积交叠率）。
/// 【设计模式】：无状态天文几何引擎（Stateless Celestial Geometry Engine）。
/// 【设计原则】：遵循单一职责原则(SRP)与天体力学几何严谨性。
public struct LunarEclipseAndTidesEngine: Sendable {
    private let seasonsEngine: SeasonsAndInsolationEngine
    /// 内嵌潮汐力场求解器。
    public let tidalSolver: TidalForceFieldSolver

    /// 【业务意图】：初始化日月食与潮汐物理引擎。
    /// 【边界条件】：可注入季节引擎与潮汐求解器，默认无外部状态。
    /// 【副作用说明】：无。
    public init(
        seasonsEngine: SeasonsAndInsolationEngine = SeasonsAndInsolationEngine(),
        tidalSolver: TidalForceFieldSolver = TidalForceFieldSolver()
    ) {
        self.seasonsEngine = seasonsEngine
        self.tidalSolver = tidalSolver
    }

    /// 【职责说明】：承载月球平黄经、黄道倾角幅角前导摄动与摄动后真黄经的内部中间载体。
    /// 【设计模式】：内部纯值载体（Orbital Perturbation Intermediate DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)与摄动方程单源复用原则。
    private struct LunarOrbitalPerturbationState {
        let lPrime: Double
        let dElong: Double
        let mSun: Double
        let mMoon: Double
        let fArgBase: Double
        let moonOrbitLonDeg: Double
    }

    private func computeLunarOrbitalPerturbationState(julianDate: Double) -> LunarOrbitalPerturbationState {
        let tCenturies = (julianDate - AstronomicalConstants.j2000JulianDate) / 36_525.0

        // Meeus ELP-2000 简化解析平根数（单位：度）
        let lPrime = AngleHelper.wrapZeroTo360(
            218.316_4477 + 481_267.881_23421 * tCenturies - 0.001_5786 * tCenturies * tCenturies
        )
        let dElong = AngleHelper.wrapZeroTo360(
            297.850_1921 + 445_267.111_4034 * tCenturies - 0.001_8819 * tCenturies * tCenturies
        )
        let mSun = AngleHelper.wrapZeroTo360(
            357.529_1092 + 35_999.050_2909 * tCenturies
        )
        let mMoon = AngleHelper.wrapZeroTo360(
            134.963_3964 + 477_198.867_5055 * tCenturies + 0.008_7414 * tCenturies * tCenturies
        )
        let fArgBase = AngleHelper.wrapZeroTo360(
            93.272_0950 + 483_202.017_5233 * tCenturies - 0.003_6539 * tCenturies * tCenturies
        )

        let dRad = AngleHelper.degreesToRadians(dElong)
        let mSunRad = AngleHelper.degreesToRadians(mSun)
        let mMoonRad = AngleHelper.degreesToRadians(mMoon)

        // 月球黄经主摄动修正项（出差 Evection + 二均差 Variation + 中心差）
        let deltaLambdaDeg = 6.288_774 * sin(mMoonRad)
            + 1.274_027 * sin(2.0 * dRad - mMoonRad)
            + 0.658_314 * sin(2.0 * dRad)
            + 0.213_618 * sin(2.0 * mMoonRad)
            - 0.185_116 * sin(mSunRad)
            - 0.114_332 * sin(AngleHelper.degreesToRadians(2.0 * fArgBase))

        return LunarOrbitalPerturbationState(
            lPrime: lPrime,
            dElong: dElong,
            mSun: mSun,
            mMoon: mMoon,
            fArgBase: fArgBase,
            moonOrbitLonDeg: AngleHelper.wrapZeroTo360(lPrime + deltaLambdaDeg)
        )
    }

    /// 【业务意图】：精确反算使月球达到指定黄纬 `targetLatitudeDeg` 所需的升交点黄经覆写角，保障三维白道环与交点食相分离角完全同源。
    /// 【边界条件】：当白道倾角 `lunarOrbitInclinationDeg <= 1e-4°` 时不存在倾斜节点分离，安全返回 `nil`；超出当前倾角上限的目标黄纬钳制至 `±1.0` 正弦极限。
    /// 【副作用说明】：纯球面三角反演函数。
    public func ascendingNodeOverrideForTargetLatitudeDeg(
        _ targetLatitudeDeg: Double,
        julianDate: Double,
        lunarOrbitInclinationDeg: Double
    ) -> Double? {
        let clampedInclination = min(45.0, max(0.0, lunarOrbitInclinationDeg))
        let sinInc = sin(AngleHelper.degreesToRadians(clampedInclination))
        guard sinInc > 1e-5 else { return nil }
        let state = computeLunarOrbitalPerturbationState(julianDate: julianDate)
        let sinRatio = min(1.0, max(-1.0, sin(AngleHelper.degreesToRadians(targetLatitudeDeg)) / sinInc))
        let uDeg = AngleHelper.radiansToDegrees(asin(sinRatio))
        return AngleHelper.wrapZeroTo360(state.moonOrbitLonDeg - uDeg)
    }

    /// 【业务意图】：计算指定儒略日与可调白道倾角下月球、太阳与黄白交点的三维精确空间相对位置与月相参数。
    /// 【边界条件】：支持通过 `lunarOrbitInclinationDeg` 实验改变 $5.145^\circ$ 倾角（如设 `0°` 观察每月皆发生日食月食），以及通过 `ascendingNodeOverrideDeg` 人工对准交点。
    /// 【副作用说明】：纯函数。
    public func computeLunarOrbitSnapshot(
        julianDate: Double,
        lunarOrbitInclinationDeg: Double = LunarTidalConstants.nominalLunarInclinationDeg,
        ascendingNodeOverrideDeg: Double? = nil,
        moonDistanceOverrideKm: Double? = nil
    ) -> LunarOrbitSnapshot {
        let clampedInclination = min(45.0, max(0.0, lunarOrbitInclinationDeg))
        let state = computeLunarOrbitalPerturbationState(julianDate: julianDate)

        // 升交点平均黄经 Ω = L' - F，支持人工旋转节点做教学演示
        let nominalNodeDeg = AngleHelper.wrapZeroTo360(state.lPrime - state.fArgBase)
        let activeNodeDeg = AngleHelper.wrapZeroTo360(ascendingNodeOverrideDeg ?? nominalNodeDeg)
        let descendingNodeDeg = AngleHelper.wrapZeroTo360(activeNodeDeg + 180.0)

        let dRad = AngleHelper.degreesToRadians(state.dElong)
        let mMoonRad = AngleHelper.degreesToRadians(state.mMoon)

        // 月地距离主项（单位：km）
        let computedDistanceKm = LunarTidalConstants.meanMoonDistanceKm
            - 20_905.355 * cos(mMoonRad)
            - 3_699.111 * cos(2.0 * dRad - mMoonRad)
            - 2_955.968 * cos(2.0 * dRad)
            - 569.925 * cos(2.0 * mMoonRad)
        let moonDistKm = min(430_000.0, max(330_000.0, moonDistanceOverrideKm ?? computedDistanceKm))

        // 白道内幅角 u = (L' + deltaLambda) - activeNode
        let argOfLatitudeU = AngleHelper.degreesToRadians(state.moonOrbitLonDeg - activeNodeDeg)
        let incRad = AngleHelper.degreesToRadians(clampedInclination)
        let nodeRad = AngleHelper.degreesToRadians(activeNodeDeg)

        // 将白道平面坐标通过升交点 Ω 与可调倾角 i 严格旋转至三维黄道坐标系
        let cosU = cos(argOfLatitudeU)
        let sinU = sin(argOfLatitudeU)
        let cosNode = cos(nodeRad)
        let sinNode = sin(nodeRad)
        let cosInc = cos(incRad)
        let sinInc = sin(incRad)

        let xEclKm = moonDistKm * (cosNode * cosU - sinNode * sinU * cosInc)
        let yEclKm = moonDistKm * (sinNode * cosU + cosNode * sinU * cosInc)
        let zEclKm = moonDistKm * (sinU * sinInc)
        let moonVecKm = Vector3D(x: xEclKm, y: yEclKm, z: zEclKm)

        let trueEclLonDeg = AngleHelper.wrapZeroTo360(AngleHelper.radiansToDegrees(atan2(yEclKm, xEclKm)))
        let trueEclLatDeg = AngleHelper.radiansToDegrees(asin(min(1.0, max(-1.0, zEclKm / moonDistKm))))

        // 同步计算太阳地心黄经与真实日地距离
        let solarDay = seasonsEngine.dayOfYear(fromJulianDate: julianDate)
        let solarParams = seasonsEngine.solarOrbitalParameters(dayOfYear: solarDay)
        let sunLonDeg = solarParams.trueLongitudeDeg
        let sunLonRad = AngleHelper.degreesToRadians(sunLonDeg)
        let sunDistKm = solarParams.distanceAU * LunarTidalConstants.astronomicalUnitKm
        let sunUnit = Vector3D(x: cos(sunLonRad), y: sin(sunLonRad), z: 0.0)

        let elongationDeg = AngleHelper.wrapZeroTo360(trueEclLonDeg - sunLonDeg)
        let angularSepFromSun = moonVecKm.normalized.angleRadians(to: sunUnit)
        let illumination = 0.5 * (1.0 - cos(angularSepFromSun))
        let phaseName = classifyLunarPhase(elongationDeg: elongationDeg)

        // 距最近交点的角距（0 ~ 90°）
        let distAsc = abs(AngleHelper.wrapMinus180To180(trueEclLonDeg - activeNodeDeg))
        let distDesc = abs(AngleHelper.wrapMinus180To180(trueEclLonDeg - descendingNodeDeg))
        let nearestNodeDeg = min(distAsc, distDesc)

        let sunAngularRadDeg = AngleHelper.radiansToDegrees(
            asin(min(1.0, LunarTidalConstants.sunRadiusKm / sunDistKm))
        )
        let moonAngularRadDeg = AngleHelper.radiansToDegrees(
            asin(min(1.0, LunarTidalConstants.moonRadiusKm / moonDistKm))
        )

        let inSolarSeason = abs(trueEclLatDeg) <= 1.54 && abs(AngleHelper.wrapMinus180To180(elongationDeg)) <= 18.0
        let inLunarSeason = abs(trueEclLatDeg) <= 1.05 && abs(AngleHelper.wrapMinus180To180(elongationDeg - 180.0)) <= 12.5

        return LunarOrbitSnapshot(
            julianDate: julianDate,
            lunarInclinationDeg: clampedInclination,
            ascendingNodeLongitudeDeg: activeNodeDeg,
            descendingNodeLongitudeDeg: descendingNodeDeg,
            geocentricEclipticKm: moonVecKm,
            sunDirectionUnit: sunUnit,
            moonDistanceKm: moonDistKm,
            sunDistanceKm: sunDistKm,
            lunarEclipticLongitudeDeg: trueEclLonDeg,
            lunarEclipticLatitudeDeg: trueEclLatDeg,
            solarEclipticLongitudeDeg: sunLonDeg,
            elongationFromSunDeg: elongationDeg,
            illuminatedFraction: illumination,
            phaseName: phaseName,
            angularDistanceToNearestNodeDeg: nearestNodeDeg,
            sunAngularRadiusDeg: sunAngularRadDeg,
            moonAngularRadiusDeg: moonAngularRadDeg,
            isInSolarEclipseSeason: inSolarSeason,
            isInLunarEclipseSeason: inLunarSeason
        )
    }

    /// 【业务意图】：计算日食或月食的三维圆锥本影/伪本影（反影锥）与半影参数。
    /// 【边界条件】：自动防范遮挡体半径大于太阳或距离非正引发的分母奇异。
    /// 【副作用说明】：纯函数。
    public func computeShadowConeParameters(
        isSolarEclipse: Bool,
        moonDistanceKm: Double = LunarTidalConstants.meanMoonDistanceKm,
        sunDistanceKm: Double = LunarTidalConstants.astronomicalUnitKm
    ) -> ShadowConeParameters {
        let clampedMoon = max(100_000.0, moonDistanceKm)
        let clampedSun = max(10_000_000.0, sunDistanceKm)
        let rSun = LunarTidalConstants.sunRadiusKm

        if isSolarEclipse {
            let rMoon = LunarTidalConstants.moonRadiusKm
            let sunToMoon = max(1_000_000.0, clampedSun - clampedMoon)
            let umbraVertex = (rMoon * sunToMoon) / max(1.0, rSun - rMoon)
            let penumbraVertex = (rMoon * sunToMoon) / (rSun + rMoon)

            let distToEarthCenter = clampedMoon
            let distToNearSurface = max(1.0, clampedMoon - LunarTidalConstants.earthMeanRadiusKm)

            let umbraRadiusCenter = rMoon * ((umbraVertex - distToEarthCenter) / umbraVertex)
            let umbraRadiusSurface = rMoon * ((umbraVertex - distToNearSurface) / umbraVertex)
            let penumbraRadius = rMoon * ((penumbraVertex + distToEarthCenter) / penumbraVertex)

            let umbraHalfAngleDeg = AngleHelper.radiansToDegrees(atan2(rMoon, umbraVertex))
            let penumbraHalfAngleDeg = AngleHelper.radiansToDegrees(atan2(rMoon, penumbraVertex))

            return ShadowConeParameters(
                isSolarEclipse: true,
                umbraVertexLengthKm: umbraVertex,
                penumbraVertexLengthKm: penumbraVertex,
                umbraRadiusAtTargetCenterKm: umbraRadiusCenter,
                umbraRadiusAtNearSurfaceKm: umbraRadiusSurface,
                penumbraRadiusAtTargetKm: penumbraRadius,
                umbraHalfAngleDeg: umbraHalfAngleDeg,
                penumbraHalfAngleDeg: penumbraHalfAngleDeg
            )
        } else {
            let rEarth = LunarTidalConstants.earthMeanRadiusKm
            let umbraVertex = (rEarth * clampedSun) / max(1.0, rSun - rEarth)
            let penumbraVertex = (rEarth * clampedSun) / (rSun + rEarth)

            let umbraRadiusAtMoon = rEarth * ((umbraVertex - clampedMoon) / umbraVertex)
                * LunarTidalConstants.earthShadowAtmosphericEnlargement
            let penumbraRadiusAtMoon = rEarth * ((penumbraVertex + clampedMoon) / penumbraVertex)
                * LunarTidalConstants.earthShadowAtmosphericEnlargement

            let umbraHalfAngleDeg = AngleHelper.radiansToDegrees(atan2(rEarth, umbraVertex))
            let penumbraHalfAngleDeg = AngleHelper.radiansToDegrees(atan2(rEarth, penumbraVertex))

            return ShadowConeParameters(
                isSolarEclipse: false,
                umbraVertexLengthKm: umbraVertex,
                penumbraVertexLengthKm: penumbraVertex,
                umbraRadiusAtTargetCenterKm: umbraRadiusAtMoon,
                umbraRadiusAtNearSurfaceKm: umbraRadiusAtMoon,
                penumbraRadiusAtTargetKm: penumbraRadiusAtMoon,
                umbraHalfAngleDeg: umbraHalfAngleDeg,
                penumbraHalfAngleDeg: penumbraHalfAngleDeg
            )
        }
    }

    /// 【业务意图】：基于给定天体历元与可调白道倾角，计算该瞬间对准日食或月食的完整物理食相分类与遮挡面积快照。
    /// 【边界条件】：允许通过 `isSolarEclipse` 指定评估日食（朔）或月食（望），内部使用精确圆圆相交面积算法计算 `obscurationFraction`。
    /// 【副作用说明】：纯函数。
    public func computeEclipseSnapshot(
        julianDate: Double,
        lunarOrbitInclinationDeg: Double = LunarTidalConstants.nominalLunarInclinationDeg,
        isSolarEclipse: Bool = true,
        ascendingNodeOverrideDeg: Double? = nil,
        moonDistanceOverrideKm: Double? = nil
    ) -> EclipseGeometrySnapshot {
        let orbit = computeLunarOrbitSnapshot(
            julianDate: julianDate,
            lunarOrbitInclinationDeg: lunarOrbitInclinationDeg,
            ascendingNodeOverrideDeg: ascendingNodeOverrideDeg,
            moonDistanceOverrideKm: moonDistanceOverrideKm
        )

        let targetVector = isSolarEclipse ? orbit.sunDirectionUnit : -orbit.sunDirectionUnit
        let separationDeg = AngleHelper.radiansToDegrees(
            orbit.geocentricEclipticKm.normalized.angleRadians(to: targetVector)
        )

        return evaluateEclipseGeometry(
            julianDate: julianDate,
            isSolarEclipse: isSolarEclipse,
            centerSeparationDeg: separationDeg,
            moonDistanceKm: orbit.moonDistanceKm,
            sunDistanceKm: orbit.sunDistanceKm,
            lunarEclipticLatitudeDeg: orbit.lunarEclipticLatitudeDeg
        )
    }

    /// 【业务意图】：依据显式给定的中心角距、月地距和日地距直接求解日食或月食影区与食分分类（适合教学滑动条直接调节分离角与远近地点）。
    /// 【边界条件】：`centerSeparationDeg` 钳制非负；精确判定 `total`, `annular`, `hybrid`, `partial`, `penumbral`, `none` 六种状态。
    /// 【副作用说明】：纯函数。
    public func evaluateEclipseGeometry(
        julianDate: Double,
        isSolarEclipse: Bool,
        centerSeparationDeg: Double,
        moonDistanceKm: Double = LunarTidalConstants.meanMoonDistanceKm,
        sunDistanceKm: Double = LunarTidalConstants.astronomicalUnitKm,
        lunarEclipticLatitudeDeg: Double = 0.0
    ) -> EclipseGeometrySnapshot {
        let sep = max(0.0, centerSeparationDeg)
        let clampedMoonKm = min(430_000.0, max(330_000.0, moonDistanceKm))
        let clampedSunKm = max(10_000_000.0, sunDistanceKm)
        let cone = computeShadowConeParameters(
            isSolarEclipse: isSolarEclipse,
            moonDistanceKm: clampedMoonKm,
            sunDistanceKm: clampedSunKm
        )

        let sunAngRadDeg = AngleHelper.radiansToDegrees(
            asin(min(1.0, LunarTidalConstants.sunRadiusKm / clampedSunKm))
        )
        let moonAngRadDeg = AngleHelper.radiansToDegrees(
            asin(min(1.0, LunarTidalConstants.moonRadiusKm / clampedMoonKm))
        )

        if isSolarEclipse {
            // 日食在地表的近端视半径决定全食/环食/全环复合食
            let nearSurfaceDistKm = max(1.0, clampedMoonKm - LunarTidalConstants.earthMeanRadiusKm)
            let topoMoonAngRadDeg = AngleHelper.radiansToDegrees(
                asin(min(1.0, LunarTidalConstants.moonRadiusKm / nearSurfaceDistKm))
            )
            let overlapArea = circleOverlapArea(
                radiusA: sunAngRadDeg,
                radiusB: moonAngRadDeg,
                centerDistance: sep
            )
            let sunArea = Double.pi * sunAngRadDeg * sunAngRadDeg
            let obscuration = min(1.0, max(0.0, overlapArea / max(1e-12, sunArea)))
            let eclipseMag = max(0.0, (sunAngRadDeg + moonAngRadDeg - sep) / max(1e-9, 2.0 * sunAngRadDeg))

            let classification: EclipseClassification
            if sep >= sunAngRadDeg + moonAngRadDeg {
                classification = .none
            } else if sep > abs(sunAngRadDeg - topoMoonAngRadDeg) {
                // 中心未落入完全对准但发生部分遮挡；若地心距在地球截面半径内仍可视为偏食
                classification = .partial
            } else {
                // 中心对准或近轴区：依本影顶点相对地球近表面与地心的交界区分 total / hybrid / annular
                if cone.umbraRadiusAtNearSurfaceKm > 0.0 && cone.umbraRadiusAtTargetCenterKm <= 0.0 {
                    classification = .hybrid
                } else if cone.umbraRadiusAtNearSurfaceKm > 0.0 {
                    classification = .total
                } else {
                    classification = .annular
                }
            }

            return EclipseGeometrySnapshot(
                julianDate: julianDate,
                isSolarEclipse: true,
                classification: classification,
                centerSeparationDeg: sep,
                primaryDiskAngularRadiusDeg: sunAngRadDeg,
                moonAngularRadiusDeg: moonAngRadDeg,
                umbraRadiusKm: cone.umbraRadiusAtNearSurfaceKm,
                penumbraRadiusKm: cone.penumbraRadiusAtTargetKm,
                obscurationFraction: obscuration,
                eclipseMagnitude: eclipseMag,
                lunarEclipticLatitudeDeg: lunarEclipticLatitudeDeg
            )
        } else {
            // 月食：比较地心处地球本影角半径 θ_U、半影角半径 θ_P 与月球中心距
            let umbraAngRadDeg = AngleHelper.radiansToDegrees(
                atan2(max(0.0, cone.umbraRadiusAtTargetCenterKm), clampedMoonKm)
            )
            let penumbraAngRadDeg = AngleHelper.radiansToDegrees(
                atan2(max(0.0, cone.penumbraRadiusAtTargetKm), clampedMoonKm)
            )

            let umbraOverlap = circleOverlapArea(
                radiusA: umbraAngRadDeg,
                radiusB: moonAngRadDeg,
                centerDistance: sep
            )
            let penumbraOverlap = circleOverlapArea(
                radiusA: penumbraAngRadDeg,
                radiusB: moonAngRadDeg,
                centerDistance: sep
            )
            let moonArea = Double.pi * moonAngRadDeg * moonAngRadDeg

            let classification: EclipseClassification
            let obscuration: Double
            let magnitude: Double

            if sep + moonAngRadDeg <= umbraAngRadDeg {
                classification = .total
                obscuration = 1.0
                magnitude = (umbraAngRadDeg + moonAngRadDeg - sep) / max(1e-9, 2.0 * moonAngRadDeg)
            } else if sep < umbraAngRadDeg + moonAngRadDeg {
                classification = .partial
                obscuration = min(1.0, umbraOverlap / max(1e-12, moonArea))
                magnitude = (umbraAngRadDeg + moonAngRadDeg - sep) / max(1e-9, 2.0 * moonAngRadDeg)
            } else if sep < penumbraAngRadDeg + moonAngRadDeg {
                classification = .penumbral
                // 半影食时以半影遮蔽占比乘以 0.45 反映视觉暗化而不与本影全遮混淆
                obscuration = min(0.45, (penumbraOverlap / max(1e-12, moonArea)) * 0.45)
                magnitude = (penumbraAngRadDeg + moonAngRadDeg - sep) / max(1e-9, 2.0 * moonAngRadDeg)
            } else {
                classification = .none
                obscuration = 0.0
                magnitude = 0.0
            }

            return EclipseGeometrySnapshot(
                julianDate: julianDate,
                isSolarEclipse: false,
                classification: classification,
                centerSeparationDeg: sep,
                primaryDiskAngularRadiusDeg: umbraAngRadDeg,
                moonAngularRadiusDeg: moonAngRadDeg,
                umbraRadiusKm: cone.umbraRadiusAtTargetCenterKm,
                penumbraRadiusKm: cone.penumbraRadiusAtTargetKm,
                obscurationFraction: obscuration,
                eclipseMagnitude: magnitude,
                lunarEclipticLatitudeDeg: lunarEclipticLatitudeDeg
            )
        }
    }

    /// 【业务意图】：计算两个平面圆盘（半径分别为 $R_A, R_B$，圆心间距为 $d$）的精确相交重叠面积，彻底消除粗糙线性插值误差。
    /// 【边界条件】：处理完全分离（面积 `0`）、完全包含（取小圆面积）及对称透镜区截弧三种情况，内部对余弦值安全钳制防止 `NaN`。
    /// 【副作用说明】：纯数学函数。
    public func circleOverlapArea(
        radiusA: Double,
        radiusB: Double,
        centerDistance: Double
    ) -> Double {
        let r1 = max(0.0, radiusA)
        let r2 = max(0.0, radiusB)
        let d = max(0.0, centerDistance)

        if r1 <= 0.0 || r2 <= 0.0 || d >= r1 + r2 {
            return 0.0
        }
        if d <= abs(r1 - r2) {
            let minR = min(r1, r2)
            return Double.pi * minR * minR
        }

        let d2 = d * d
        let r1Sq = r1 * r1
        let r2Sq = r2 * r2

        let cosAlpha = min(1.0, max(-1.0, (d2 + r1Sq - r2Sq) / (2.0 * d * r1)))
        let cosBeta = min(1.0, max(-1.0, (d2 + r2Sq - r1Sq) / (2.0 * d * r2)))

        let part1 = r1Sq * acos(cosAlpha)
        let part2 = r2Sq * acos(cosBeta)
        let heronProduct = max(0.0, (-d + r1 + r2) * (d + r1 - r2) * (d - r1 + r2) * (d + r1 + r2))
        let lensTriangle = 0.5 * sqrt(heronProduct)
        return max(0.0, part1 + part2 - lensTriangle)
    }

    /// 【业务意图】：从起始儒略日起扫描指定天数跨度内的全部日月食对准窗口，生成可供时间轴跳转的真实交食事件列表。
    /// 【边界条件】：搜索跨度钳制在 `[30, 1500]` 天；通过粗扫加黄金分割/抛物线细化极小角距时刻。
    /// 【副作用说明】：纯计算函数。
    public func scanUpcomingEclipseWindows(
        startingJulianDate: Double,
        searchSpanDays: Double = 365.25,
        lunarOrbitInclinationDeg: Double = LunarTidalConstants.nominalLunarInclinationDeg
    ) -> [EclipseWindowEvent] {
        let span = min(1500.0, max(30.0, searchSpanDays))
        let stepDays = 0.25
        let stepCount = Int(span / stepDays)
        var events: [EclipseWindowEvent] = []

        var prevSepSolar = Double.infinity
        var currSepSolar = Double.infinity
        var prevSepLunar = Double.infinity
        var currSepLunar = Double.infinity

        for idx in 0...stepCount {
            let jd = startingJulianDate + Double(idx) * stepDays
            let orbit = computeLunarOrbitSnapshot(
                julianDate: jd,
                lunarOrbitInclinationDeg: lunarOrbitInclinationDeg
            )
            let sepSolar = AngleHelper.radiansToDegrees(
                orbit.geocentricEclipticKm.normalized.angleRadians(to: orbit.sunDirectionUnit)
            )
            let sepLunar = AngleHelper.radiansToDegrees(
                orbit.geocentricEclipticKm.normalized.angleRadians(to: -orbit.sunDirectionUnit)
            )

            if idx >= 2 {
                if currSepSolar < prevSepSolar && currSepSolar <= sepSolar && currSepSolar < 1.65 {
                    if let ev = evaluatePeakWindowEvent(
                        centerJD: jd - stepDays,
                        halfWindowDays: stepDays,
                        isSolar: true,
                        inclinationDeg: lunarOrbitInclinationDeg
                    ) {
                        events.append(ev)
                    }
                }
                if currSepLunar < prevSepLunar && currSepLunar <= sepLunar && currSepLunar < 1.75 {
                    if let ev = evaluatePeakWindowEvent(
                        centerJD: jd - stepDays,
                        halfWindowDays: stepDays,
                        isSolar: false,
                        inclinationDeg: lunarOrbitInclinationDeg
                    ) {
                        events.append(ev)
                    }
                }
            }

            prevSepSolar = currSepSolar
            currSepSolar = sepSolar
            prevSepLunar = currSepLunar
            currSepLunar = sepLunar
        }

        return events.sorted { $0.peakJulianDate < $1.peakJulianDate }
    }

    /// 【业务意图】：根据当前月球倾角与交点几何采样一整圈三维白道轨道环线（共 72 段），方便 3D/斜轴投影绘制黄道面与白道面交线。
    /// 【边界条件】：默认采用当前儒略日的升交点与半长轴距离。
    /// 【副作用说明】：纯函数。
    public func sampleLunarOrbitRingPointsKm(
        julianDate: Double,
        lunarOrbitInclinationDeg: Double = LunarTidalConstants.nominalLunarInclinationDeg,
        ascendingNodeOverrideDeg: Double? = nil,
        segmentCount: Int = 72
    ) -> [Vector3D] {
        let count = max(16, min(360, segmentCount))
        let baseOrbit = computeLunarOrbitSnapshot(
            julianDate: julianDate,
            lunarOrbitInclinationDeg: lunarOrbitInclinationDeg,
            ascendingNodeOverrideDeg: ascendingNodeOverrideDeg
        )
        let nodeRad = AngleHelper.degreesToRadians(baseOrbit.ascendingNodeLongitudeDeg)
        let incRad = AngleHelper.degreesToRadians(baseOrbit.lunarInclinationDeg)
        let cosN = cos(nodeRad)
        let sinN = sin(nodeRad)
        let cosI = cos(incRad)
        let sinI = sin(incRad)
        let radiusKm = LunarTidalConstants.meanMoonDistanceKm

        var points: [Vector3D] = []
        points.reserveCapacity(count + 1)
        for idx in 0...count {
            let u = (Double(idx) / Double(count)) * AngleHelper.twoPi
            let cosU = cos(u)
            let sinU = sin(u)
            points.append(
                Vector3D(
                    x: radiusKm * (cosN * cosU - sinN * sinU * cosI),
                    y: radiusKm * (sinN * cosU + cosN * sinU * cosI),
                    z: radiusKm * (sinU * sinI)
                )
            )
        }
        return points
    }

    /// 【业务意图】：依据开普勒第二定律 $h / d^2$ 推导瞬时月日相对会合角速度，并结合地心/地表视半径与食甚中心角距 $\sigma$ 精确求解外切偏食弦长与内切全/环食弦长及持续分钟数。
    /// 【边界条件】：日食全/环/全环食内切弦采用近地表站心月球视半径以匹配影锥分类界限；月食半影阶段采用半影角半径计算外切弦长；无交食时返回零时长。
    /// 【副作用说明】：纯函数。
    public func computeEclipseContactDurations(
        snapshot: EclipseGeometrySnapshot,
        moonDistanceKm: Double = LunarTidalConstants.meanMoonDistanceKm,
        sunDistanceKm: Double = LunarTidalConstants.astronomicalUnitKm
    ) -> EclipseContactDurations {
        let clampedMoonKm = min(430_000.0, max(330_000.0, moonDistanceKm))
        let clampedSunKm = max(10_000_000.0, sunDistanceKm)

        // 由会合月与回归年求取月球恒星公转周期，再按开普勒第二定律 ω(d) = h / d^2 计算瞬时角速度
        let siderealMonthDays = 1.0 / (
            (1.0 / LunarTidalConstants.synodicMonthDays) + (1.0 / SolarOrbitalConstants.tropicalYearDays)
        )
        let meanMoonDegPerMin = 360.0 / (siderealMonthDays * 1_440.0)
        let lunarEcc = LunarTidalConstants.nominalLunarEccentricity
        let lunarSpecificAngularMomentum = meanMoonDegPerMin
            * LunarTidalConstants.meanMoonDistanceKm * LunarTidalConstants.meanMoonDistanceKm
            * sqrt(max(0.0, 1.0 - lunarEcc * lunarEcc))
        let omegaMoonDegPerMin = lunarSpecificAngularMomentum / (clampedMoonKm * clampedMoonKm)

        let meanSunDegPerMin = 360.0 / (SolarOrbitalConstants.tropicalYearDays * 1_440.0)
        let solarEcc = SolarOrbitalConstants.nominalEccentricity
        let solarSpecificAngularMomentum = meanSunDegPerMin
            * LunarTidalConstants.astronomicalUnitKm * LunarTidalConstants.astronomicalUnitKm
            * sqrt(max(0.0, 1.0 - solarEcc * solarEcc))
        let omegaSunDegPerMin = solarSpecificAngularMomentum / (clampedSunKm * clampedSunKm)

        let omegaRel = max(1e-6, omegaMoonDegPerMin - omegaSunDegPerMin)
        let sigma = max(0.0, snapshot.centerSeparationDeg)
        let moonRadiusDeg = snapshot.moonAngularRadiusDeg

        let partialChordDeg: Double
        let innerChordDeg: Double

        if snapshot.isSolarEclipse {
            let sunRadiusDeg = snapshot.primaryDiskAngularRadiusDeg
            let nearSurfaceKm = max(1.0, clampedMoonKm - LunarTidalConstants.earthMeanRadiusKm)
            let topoMoonRadiusDeg = AngleHelper.radiansToDegrees(
                asin(min(1.0, LunarTidalConstants.moonRadiusKm / nearSurfaceKm))
            )
            partialChordDeg = sqrt(max(0.0, (sunRadiusDeg + moonRadiusDeg) * (sunRadiusDeg + moonRadiusDeg) - sigma * sigma))
            switch snapshot.classification {
            case .total, .annular, .hybrid:
                let innerDiff = abs(sunRadiusDeg - topoMoonRadiusDeg)
                innerChordDeg = sqrt(max(0.0, innerDiff * innerDiff - sigma * sigma))
            case .partial, .penumbral, .none:
                innerChordDeg = 0.0
            }
        } else {
            let umbraAngDeg = snapshot.primaryDiskAngularRadiusDeg
            switch snapshot.classification {
            case .total:
                partialChordDeg = sqrt(max(0.0, (umbraAngDeg + moonRadiusDeg) * (umbraAngDeg + moonRadiusDeg) - sigma * sigma))
                let innerDiff = abs(umbraAngDeg - moonRadiusDeg)
                innerChordDeg = sqrt(max(0.0, innerDiff * innerDiff - sigma * sigma))
            case .partial:
                partialChordDeg = sqrt(max(0.0, (umbraAngDeg + moonRadiusDeg) * (umbraAngDeg + moonRadiusDeg) - sigma * sigma))
                innerChordDeg = 0.0
            case .penumbral:
                let penumbraAngDeg = AngleHelper.radiansToDegrees(
                    atan2(max(0.0, snapshot.penumbraRadiusKm), clampedMoonKm)
                )
                partialChordDeg = sqrt(max(0.0, (penumbraAngDeg + moonRadiusDeg) * (penumbraAngDeg + moonRadiusDeg) - sigma * sigma))
                innerChordDeg = 0.0
            case .annular, .hybrid, .none:
                partialChordDeg = 0.0
                innerChordDeg = 0.0
            }
        }

        let partialMinutes = (2.0 * partialChordDeg) / omegaRel
        let innerMinutes = (2.0 * innerChordDeg) / omegaRel
        let primaryMinutes: Double
        switch snapshot.classification {
        case .total, .annular, .hybrid:
            primaryMinutes = innerMinutes
        case .partial, .penumbral:
            primaryMinutes = partialMinutes
        case .none:
            primaryMinutes = 0.0
        }

        return EclipseContactDurations(
            relativeSynodicAngularVelocityDegPerMin: omegaRel,
            partialChordHalfAngleDeg: partialChordDeg,
            innerChordHalfAngleDeg: innerChordDeg,
            partialDurationMinutes: partialMinutes,
            totalityOrAnnularityMinutes: innerMinutes,
            primaryStageDurationMinutes: primaryMinutes
        )
    }

    // MARK: - 内部辅助方法

    /// 【业务意图】：利用三分法在极小窗内精炼食甚中心角距，再根据真实影锥弦长与瞬时相对会合角速度计算接触时长并构造食窗事件记录。
    /// 【边界条件】：无交食对准时返回 `nil`。
    /// 【副作用说明】：纯函数。
    private func evaluatePeakWindowEvent(
        centerJD: Double,
        halfWindowDays: Double,
        isSolar: Bool,
        inclinationDeg: Double
    ) -> EclipseWindowEvent? {
        let peakJD = refineMinimumSeparationJD(
            centerJD: centerJD,
            halfWindowDays: halfWindowDays,
            isSolar: isSolar,
            inclinationDeg: inclinationDeg
        )
        let orbit = computeLunarOrbitSnapshot(
            julianDate: peakJD,
            lunarOrbitInclinationDeg: inclinationDeg
        )
        let targetVector = isSolar ? orbit.sunDirectionUnit : -orbit.sunDirectionUnit
        let separationDeg = AngleHelper.radiansToDegrees(
            orbit.geocentricEclipticKm.normalized.angleRadians(to: targetVector)
        )
        let snap = evaluateEclipseGeometry(
            julianDate: peakJD,
            isSolarEclipse: isSolar,
            centerSeparationDeg: separationDeg,
            moonDistanceKm: orbit.moonDistanceKm,
            sunDistanceKm: orbit.sunDistanceKm,
            lunarEclipticLatitudeDeg: orbit.lunarEclipticLatitudeDeg
        )
        guard snap.classification != .none else { return nil }

        let durations = computeEclipseContactDurations(
            snapshot: snap,
            moonDistanceKm: orbit.moonDistanceKm,
            sunDistanceKm: orbit.sunDistanceKm
        )
        return EclipseWindowEvent(
            isSolarEclipse: isSolar,
            peakJulianDate: peakJD,
            classification: snap.classification,
            maxObscurationFraction: snap.obscurationFraction,
            minimumSeparationDeg: snap.centerSeparationDeg,
            estimatedCentralDurationMinutes: durations.primaryStageDurationMinutes
        )
    }

    /// 【业务意图】：利用三分法在极小窗内精炼日食或月食中心角距最小（食甚）精确儒略日。
    /// 【边界条件】：固定执行 20 轮三分搜索，时间精度优于 `1 秒`。
    /// 【副作用说明】：纯函数。
    private func refineMinimumSeparationJD(
        centerJD: Double,
        halfWindowDays: Double,
        isSolar: Bool,
        inclinationDeg: Double
    ) -> Double {
        var left = centerJD - halfWindowDays
        var right = centerJD + halfWindowDays
        for _ in 0..<20 {
            let m1 = left + (right - left) / 3.0
            let m2 = right - (right - left) / 3.0
            let s1 = angularSeparationDeg(julianDate: m1, isSolar: isSolar, inclinationDeg: inclinationDeg)
            let s2 = angularSeparationDeg(julianDate: m2, isSolar: isSolar, inclinationDeg: inclinationDeg)
            if s1 < s2 {
                right = m2
            } else {
                left = m1
            }
        }
        return 0.5 * (left + right)
    }

    /// 【业务意图】：计算给定儒略日月球方向与太阳（或反日点）的地心夹角。
    /// 【边界条件】：无。
    /// 【副作用说明】：纯函数。
    private func angularSeparationDeg(
        julianDate: Double,
        isSolar: Bool,
        inclinationDeg: Double
    ) -> Double {
        let orbit = computeLunarOrbitSnapshot(
            julianDate: julianDate,
            lunarOrbitInclinationDeg: inclinationDeg
        )
        let target = isSolar ? orbit.sunDirectionUnit : -orbit.sunDirectionUnit
        return AngleHelper.radiansToDegrees(orbit.geocentricEclipticKm.normalized.angleRadians(to: target))
    }

    /// 【业务意图】：根据月球相对于太阳的黄经角距划分八大经典月相类别。
    /// 【边界条件】：角距卷绕至 `[0, 360)` 范围，±22.5° 对齐四正相位，其余覆盖过渡弧段。
    /// 【副作用说明】：纯函数。
    private func classifyLunarPhase(elongationDeg: Double) -> LunarPhaseName {
        let e = AngleHelper.wrapZeroTo360(elongationDeg)
        switch e {
        case 0.0..<22.5, 337.5...360.0: return .newMoon
        case 22.5..<67.5: return .waxingCrescent
        case 67.5..<112.5: return .firstQuarter
        case 112.5..<157.5: return .waxingGibbous
        case 157.5..<202.5: return .fullMoon
        case 202.5..<247.5: return .waningGibbous
        case 247.5..<292.5: return .thirdQuarter
        default: return .waningCrescent
        }
    }
}
