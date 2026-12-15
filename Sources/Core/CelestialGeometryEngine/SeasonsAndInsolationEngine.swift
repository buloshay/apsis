import Foundation

/// 【职责说明】：集中维护太阳常数、地球公转轨道周期、J2000 黄赤交角与大气光学穿透参考常数。
/// 【设计模式】：静态物理常数命名空间（Static Physical Constants Namespace）。
/// 【设计原则】：遵循单一职责原则(SRP)，消除天文辐射与季节公式中的魔数散落。
public enum SolarOrbitalConstants {
    /// 回归年长度（两个春分点之间的平均间隔，单位：天）。
    public static let tropicalYearDays: Double = 365.24219
    /// 近点年长度（地球连续两次经过近日点的时间间隔，单位：天）。
    public static let anomalisticYearDays: Double = 365.259636
    /// J2000.0 历元标准黄赤交角（单位：度）。
    public static let nominalObliquityDeg: Double = 23.4392911
    /// 地球公转轨道标准离心率（J2000.0）。
    public static let nominalEccentricity: Double = 0.0167086
    /// 太阳在地球近日点时刻对应的标称地心视黄经（单位：度，约为 1 月 3 日的 282.94°）。
    public static let nominalSolarPerihelionLongitudeDeg: Double = 282.9373
    /// 以平春分点（3 月 20 日前后）对齐的太阳过近日点年内参考天数（1 月 3 日约第 3.0 天）。
    public static let nominalPerihelionDayOfYear: Double = 3.0
    /// 太阳总辐射常数（$1\ \mathrm{AU}$ 处大气顶层法向能流密度，单位：$\mathrm{W/m^2}$）。
    public static let solarConstantWattsPerSqM: Double = AstronomicalConstants.solarConstantWattsPerSqM
    /// 标准太阳视半径（用于日出日落上边缘与大气折射修正常数，单位：度）。
    public static let solarAngularRadiusDeg: Double = 0.2666
    /// 地平线标准大气折射角（用于真实日出日没时刻，单位：度）。
    public static let horizonRefractionDeg: Double = 0.5667
    /// 日出日没几何判据太阳中心地平高度角（考虑太阳视半径与大气折射合计约 $-0.8333^\circ$）。
    public static let apparentSunriseDepressionDeg: Double = 0.8333
    /// 地球平均自转角速度对应的分钟数/度（$1440 / 360 = 4.0\ \mathrm{min/deg}$）。
    public static let minutesPerDegreeOfHourAngle: Double = 4.0
    /// 太阳每小时自转视行角（$15.0^\circ/\mathrm{h}$）。
    public static let degreesPerHour: Double = 15.0
    /// 将 $\mathrm{W/m^2}$ 的全天积分转换为 $\mathrm{MJ/m^2}$ 的换算因子（$86400 / 10^6$）。
    public static let dailyWattSqMToMegaJoulesFactor: Double = 0.0864
}

/// 【职责说明】：标识极地纬度地区所处的日照几何昼夜体制。
/// 【设计模式】：领域分类枚举（Domain Regime Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum PolarDaylightRegime: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 正常日出日没交替昼夜（$|\cos \omega_0| < 1$）。
    case standardCycle
    /// 极昼/午夜太阳体制（太阳全天不落，理论昼长 $24.0\ \mathrm{h}$）。
    case midnightSun
    /// 极夜体制（太阳全天不升出地平线，理论昼长 $0.0\ \mathrm{h}$）。
    case polarNight

    /// 面向 UI 遥测徽章的纯英文名称。
    public var displayTitle: String {
        switch self {
        case .standardCycle: return "Day-Night Cycle"
        case .midnightSun: return "Midnight Sun (24h Day)"
        case .polarNight: return "Polar Night (0h Day)"
        }
    }
}

/// 【职责说明】：标识日行迹（Analemma）实验可切换的物理成分组合模式，用于隔离黄赤交角与偏心率对 8 字形曲线的独立贡献。
/// 【设计模式】：策略配置枚举（Configuration Mode Enum）。
/// 【设计原则】：遵循开闭原则(OCP)与教学可解释性原则。
public enum AnalemmaComponentMode: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 完整真实物理模型：黄赤交角倾角与椭圆轨道离心率同时生效（标准非对称 8 字形）。
    case fullFigureEight
    /// 仅保留黄赤交角效应（设离心率为零）：上下两瓣完全对称的 8 字形。
    case obliquityOnlySymmetricEight
    /// 关闭均时差中的倾角分量而保留偏心率分量与赤纬变化：退化为无交叉的泪滴/椭圆形单环。
    case eccentricityOnlyTeardrop
    /// 关闭均时差全部东西向分量而仅保留太阳赤纬南北摆动：退化为严格竖直的子午线线段。
    case declinationOnlyVerticalLine
    /// 倾角为零（太阳永远位于天赤道）而仅保留偏心率均时差：退化为天赤道上的水平直线段。
    case horizontalEquatorialArc

    /// 面向英语学习者的交互模式标题。
    public var displayTitle: String {
        switch self {
        case .fullFigureEight: return "Full Figure-8 (Tilt + Eccentricity)"
        case .obliquityOnlySymmetricEight: return "Symmetric 8 (Tilt Only)"
        case .eccentricityOnlyTeardrop: return "Teardrop Loop (Eccentricity EoT Only)"
        case .declinationOnlyVerticalLine: return "Vertical Meridian Line (Zero EoT)"
        case .horizontalEquatorialArc: return "Flat Equatorial Line (Zero Tilt)"
        }
    }
}

/// 【职责说明】：描述生成日行迹后经数学形态识别器判定的几何形状分类与物理成因解读。
/// 【设计模式】：分析分类枚举（Analytical Shape Classification）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum AnalemmaShapeClassification: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 上窄下宽的非对称 8 字形（真实地球日行迹）。
    case asymmetricFigureEight
    /// 上下完全对称的 8 字形（圆轨道零离心率）。
    case symmetricFigureEight
    /// 无自交点的单环卵形或泪滴形（仅存在偏心率均时差分量）。
    case ovalTeardrop
    /// 东西偏角近似为零的垂直子午线段（均时差两个分量均被抑制）。
    case verticalMeridianLine
    /// 南北赤纬变化为零的水平赤道弧线（黄赤交角为零）。
    case horizontalEquatorialArc
    /// 太阳全年悬停单点（倾角与离心率同时为零）。
    case stationaryPoint

    /// 面向 UI 提示的英文形态标题。
    public var displayTitle: String {
        switch self {
        case .asymmetricFigureEight: return "Asymmetric Figure-8"
        case .symmetricFigureEight: return "Symmetric Figure-8"
        case .ovalTeardrop: return "Teardrop / Oval Loop"
        case .verticalMeridianLine: return "Vertical Meridian Line"
        case .horizontalEquatorialArc: return "Horizontal Equatorial Arc"
        case .stationaryPoint: return "Stationary Single Point"
        }
    }

    /// 面向英语用户的物理解读。
    public var physicalExplanation: String {
        switch self {
        case .asymmetricFigureEight:
            return "Axial obliquity creates the twice-yearly figure-8 loops, while orbital eccentricity shifts perihelion speed to make the winter loop wider than the summer loop."
        case .symmetricFigureEight:
            return "With zero orbital eccentricity, solar speed is constant all year, leaving only the projection effect of axial tilt to carve two identical symmetric loops."
        case .ovalTeardrop:
            return "Without the obliquity projection term in the Equation of Time, east-west drift oscillates once per year alongside north-south declination, forming a single teardrop without crossing."
        case .verticalMeridianLine:
            return "With both Equation of Time components disabled, mean and apparent solar noon coincide every day, collapsing the analemma into a vertical meridian track."
        case .horizontalEquatorialArc:
            return "With zero axial obliquity, the Sun never leaves the celestial equator, so orbital eccentricity alone shifts the Sun purely east-west along a flat line."
        case .stationaryPoint:
            return "With zero axial tilt and zero orbital eccentricity, the apparent Sun sits stationary at the exact same altitude and azimuth every noon all year."
        }
    }
}

/// 【职责说明】：封装日行迹（Analemma）模拟的完整可调开关与观测位置配置。
/// 【设计模式】：不可变参数配置值对象（Parameter Configuration DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AnalemmaConfiguration: Sendable, Codable, Equatable, Hashable {
    /// 观测者地理纬度（单位：度，范围 `-90 ~ +90`）。
    public var observerLatitudeDeg: Double
    /// 每日固定观测的地方平太阳时刻（小时，默认正午 `12.0`）。
    public var observationLocalMeanHour: Double
    /// 地球自转轴黄赤交角（单位：度，标称 `23.4393°`）。
    public var axialObliquityDeg: Double
    /// 地球公转轨道离心率（标称 `0.0167086`）。
    public var orbitalEccentricity: Double
    /// 太阳近日点黄经（单位：度，标称 `282.9373°`）。
    public var perihelionLongitudeDeg: Double
    /// 是否启用赤纬南北往复变化（若关闭则强制赤纬归零）。
    public var includeObliquityInDeclination: Bool
    /// 是否启用均时差中的黄赤交角分量 $\mathrm{EoT}_\varepsilon$。
    public var includeObliquityInEoT: Bool
    /// 是否启用均时差中的轨道离心率分量 $\mathrm{EoT}_e$。
    public var includeEccentricityInEoT: Bool
    /// 全年离散采样点数量（默认 `73` 点，约每 5 天一点，最高 `366` 点）。
    public var sampleCount: Int

    /// 【业务意图】：构造日行迹仿真配置。
    /// 【边界条件】：纬度钳制在 `[-89.9, 89.9]`，倾角 `[0, 89.9]`，离心率 `[0, 0.75]`，采样数 `[12, 366]`。
    /// 【副作用说明】：无。
    public init(
        observerLatitudeDeg: Double = 40.7128,
        observationLocalMeanHour: Double = 12.0,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        perihelionLongitudeDeg: Double = SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg,
        includeObliquityInDeclination: Bool = true,
        includeObliquityInEoT: Bool = true,
        includeEccentricityInEoT: Bool = true,
        sampleCount: Int = 73
    ) {
        self.observerLatitudeDeg = min(89.9, max(-89.9, observerLatitudeDeg))
        self.observationLocalMeanHour = min(24.0, max(0.0, observationLocalMeanHour))
        self.axialObliquityDeg = min(89.9, max(0.0, axialObliquityDeg))
        self.orbitalEccentricity = min(0.75, max(0.0, orbitalEccentricity))
        self.perihelionLongitudeDeg = AngleHelper.wrapZeroTo360(perihelionLongitudeDeg)
        self.includeObliquityInDeclination = includeObliquityInDeclination
        self.includeObliquityInEoT = includeObliquityInEoT
        self.includeEccentricityInEoT = includeEccentricityInEoT
        self.sampleCount = min(366, max(12, sampleCount))
    }

    /// 【业务意图】：依据教学快捷预设模式构建日行迹配置。
    /// 【边界条件】：默认使用北纬 40.7° 正午标称地球倾角与离心率参数。
    /// 【副作用说明】：纯工厂构造。
    public static func preset(
        mode: AnalemmaComponentMode,
        observerLatitudeDeg: Double = 40.7128,
        observationLocalMeanHour: Double = 12.0,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        sampleCount: Int = 73
    ) -> AnalemmaConfiguration {
        switch mode {
        case .fullFigureEight:
            return AnalemmaConfiguration(
                observerLatitudeDeg: observerLatitudeDeg,
                observationLocalMeanHour: observationLocalMeanHour,
                axialObliquityDeg: axialObliquityDeg,
                orbitalEccentricity: orbitalEccentricity,
                includeObliquityInDeclination: true,
                includeObliquityInEoT: true,
                includeEccentricityInEoT: true,
                sampleCount: sampleCount
            )
        case .obliquityOnlySymmetricEight:
            return AnalemmaConfiguration(
                observerLatitudeDeg: observerLatitudeDeg,
                observationLocalMeanHour: observationLocalMeanHour,
                axialObliquityDeg: axialObliquityDeg,
                orbitalEccentricity: 0.0,
                includeObliquityInDeclination: true,
                includeObliquityInEoT: true,
                includeEccentricityInEoT: false,
                sampleCount: sampleCount
            )
        case .eccentricityOnlyTeardrop:
            return AnalemmaConfiguration(
                observerLatitudeDeg: observerLatitudeDeg,
                observationLocalMeanHour: observationLocalMeanHour,
                axialObliquityDeg: axialObliquityDeg,
                orbitalEccentricity: orbitalEccentricity,
                includeObliquityInDeclination: true,
                includeObliquityInEoT: false,
                includeEccentricityInEoT: true,
                sampleCount: sampleCount
            )
        case .declinationOnlyVerticalLine:
            return AnalemmaConfiguration(
                observerLatitudeDeg: observerLatitudeDeg,
                observationLocalMeanHour: observationLocalMeanHour,
                axialObliquityDeg: axialObliquityDeg,
                orbitalEccentricity: orbitalEccentricity,
                includeObliquityInDeclination: true,
                includeObliquityInEoT: false,
                includeEccentricityInEoT: false,
                sampleCount: sampleCount
            )
        case .horizontalEquatorialArc:
            return AnalemmaConfiguration(
                observerLatitudeDeg: observerLatitudeDeg,
                observationLocalMeanHour: observationLocalMeanHour,
                axialObliquityDeg: 0.0,
                orbitalEccentricity: orbitalEccentricity,
                includeObliquityInDeclination: false,
                includeObliquityInEoT: false,
                includeEccentricityInEoT: true,
                sampleCount: sampleCount
            )
        }
    }
}

/// 【职责说明】：记录均时差（Equation of Time）按偏心率与黄赤交角两个独立物理源分解后的精确结果。
/// 【设计模式】：科学分解输出值对象（Physics Decomposition DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与第一性原理可解释性原则。
public struct EquationOfTimeBreakdown: Sendable, Codable, Equatable, Hashable {
    /// 年内天数（`0.0 ~ 365.25`）。
    public let dayOfYear: Double
    /// 太阳平近点角 $M$（单位：度）。
    public let solarMeanAnomalyDeg: Double
    /// 太阳真近点角 $\nu$（单位：度）。
    public let solarTrueAnomalyDeg: Double
    /// 太阳平黄经 $L_0$（单位：度）。
    public let meanSolarLongitudeDeg: Double
    /// 太阳真黄经 $\lambda_\odot$（单位：度）。
    public let trueSolarLongitudeDeg: Double
    /// 太阳真赤经 $\alpha_\odot$（折算为角度 `0 ~ 360°`）。
    public let solarRightAscensionDeg: Double
    /// 太阳真赤经（小时，`0 ~ 24h`）。
    public let solarRightAscensionHours: Double
    /// 由地球椭圆轨道变速运动（开普勒第二定律）单独贡献的均时差分项 $\mathrm{EoT}_e$（单位：分钟）。
    public let eccentricityComponentMinutes: Double
    /// 由黄赤交角将黄道匀速投影到天赤道产生的均时差分项 $\mathrm{EoT}_\varepsilon$（单位：分钟）。
    public let obliquityComponentMinutes: Double
    /// 总均时差 $\mathrm{EoT} = \mathrm{EoT}_e + \mathrm{EoT}_\varepsilon$（真太阳时减平太阳时，单位：分钟）。
    public let totalMinutes: Double
    /// 与总均时差等价的天球赤经差角度（度）。
    public let angularEquivalentDeg: Double
    /// 当前日地距离（单位：$\mathrm{AU}$）。
    public let earthSunDistanceAU: Double

    /// 【业务意图】：构建均时差物理分解记录。
    /// 【边界条件】：纯值初始化。
    /// 【副作用说明】：无。
    public init(
        dayOfYear: Double,
        solarMeanAnomalyDeg: Double,
        solarTrueAnomalyDeg: Double,
        meanSolarLongitudeDeg: Double,
        trueSolarLongitudeDeg: Double,
        solarRightAscensionDeg: Double,
        solarRightAscensionHours: Double,
        eccentricityComponentMinutes: Double,
        obliquityComponentMinutes: Double,
        totalMinutes: Double,
        angularEquivalentDeg: Double,
        earthSunDistanceAU: Double
    ) {
        self.dayOfYear = dayOfYear
        self.solarMeanAnomalyDeg = solarMeanAnomalyDeg
        self.solarTrueAnomalyDeg = solarTrueAnomalyDeg
        self.meanSolarLongitudeDeg = meanSolarLongitudeDeg
        self.trueSolarLongitudeDeg = trueSolarLongitudeDeg
        self.solarRightAscensionDeg = solarRightAscensionDeg
        self.solarRightAscensionHours = solarRightAscensionHours
        self.eccentricityComponentMinutes = eccentricityComponentMinutes
        self.obliquityComponentMinutes = obliquityComponentMinutes
        self.totalMinutes = totalMinutes
        self.angularEquivalentDeg = angularEquivalentDeg
        self.earthSunDistanceAU = earthSunDistanceAU
    }
}

/// 【职责说明】：描述太阳瞬时轨道参数、赤道/地平位置、昼夜体制及大气顶层与地表瞬时辐照度。
/// 【设计模式】：瞬时太阳星历遥测快照（Instantaneous Solar Telemetry DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SolarPositionAndInsolation: Sendable, Codable, Equatable, Hashable {
    /// 年内天数（`0.0 ~ 365.25`）。
    public let dayOfYear: Double
    /// 观测者地理纬度（度）。
    public let observerLatitudeDeg: Double
    /// 地方平太阳时刻（小时）。
    public let localMeanSolarHour: Double
    /// 地方真太阳时刻（小时，`localMeanSolarHour + EoT / 60`）。
    public let localApparentSolarHour: Double
    /// 太阳赤纬 $\delta$（度）。
    public let solarDeclinationDeg: Double
    /// 太阳时角 $H$（正午为 `0°`，上午负，下午正，度）。
    public let solarHourAngleDeg: Double
    /// 太阳瞬时地平高度角（度）。
    public let altitudeDeg: Double
    /// 太阳瞬时地平方位角（正北顺时针 `0° ~ 360°`）。
    public let azimuthDeg: Double
    /// 正午太阳最大地平高度角（度）。
    public let solarNoonAltitudeDeg: Double
    /// 午夜太阳最小高度角（度，极昼时 $> 0$）。
    public let solarMidnightAltitudeDeg: Double
    /// 理论日出时角（弧度；极昼为 $\pi$，极夜为 `0`）。
    public let sunriseHourAngleRadians: Double
    /// 当日白昼理论总时长（小时，`0.0 ~ 24.0`）。
    public let daylightHours: Double
    /// 地方真太阳时日出时刻（极昼或极夜时为 `nil`）。
    public let sunriseApparentHour: Double?
    /// 地方真太阳时日落时刻（极昼或极夜时为 `nil`）。
    public let sunsetApparentHour: Double?
    /// 昼夜光照体制分类。
    public let polarRegime: PolarDaylightRegime
    /// 瞬时大气顶层水平太阳辐照度（$\mathrm{W/m^2}$）。
    public let topOfAtmosphereIrradianceWattsPerSqM: Double
    /// 晴空 Kasten-Young 大气质量模型下的地面总太阳辐照度（$\mathrm{W/m^2}$）。
    public let clearSkySurfaceIrradianceWattsPerSqM: Double
    /// 均时差双分量分解快照。
    public let equationOfTime: EquationOfTimeBreakdown

    /// 【业务意图】：构造太阳瞬时位置与辐射遥测快照。
    /// 【边界条件】：昼长钳制在 `[0.0, 24.0]`，辐照度钳制非负。
    /// 【副作用说明】：无。
    public init(
        dayOfYear: Double,
        observerLatitudeDeg: Double,
        localMeanSolarHour: Double,
        localApparentSolarHour: Double,
        solarDeclinationDeg: Double,
        solarHourAngleDeg: Double,
        altitudeDeg: Double,
        azimuthDeg: Double,
        solarNoonAltitudeDeg: Double,
        solarMidnightAltitudeDeg: Double,
        sunriseHourAngleRadians: Double,
        daylightHours: Double,
        sunriseApparentHour: Double?,
        sunsetApparentHour: Double?,
        polarRegime: PolarDaylightRegime,
        topOfAtmosphereIrradianceWattsPerSqM: Double,
        clearSkySurfaceIrradianceWattsPerSqM: Double,
        equationOfTime: EquationOfTimeBreakdown
    ) {
        self.dayOfYear = dayOfYear
        self.observerLatitudeDeg = observerLatitudeDeg
        self.localMeanSolarHour = localMeanSolarHour
        self.localApparentSolarHour = localApparentSolarHour
        self.solarDeclinationDeg = solarDeclinationDeg
        self.solarHourAngleDeg = solarHourAngleDeg
        self.altitudeDeg = altitudeDeg
        self.azimuthDeg = azimuthDeg
        self.solarNoonAltitudeDeg = solarNoonAltitudeDeg
        self.solarMidnightAltitudeDeg = solarMidnightAltitudeDeg
        self.sunriseHourAngleRadians = sunriseHourAngleRadians
        self.daylightHours = min(24.0, max(0.0, daylightHours))
        self.sunriseApparentHour = sunriseApparentHour
        self.sunsetApparentHour = sunsetApparentHour
        self.polarRegime = polarRegime
        self.topOfAtmosphereIrradianceWattsPerSqM = max(0.0, topOfAtmosphereIrradianceWattsPerSqM)
        self.clearSkySurfaceIrradianceWattsPerSqM = max(0.0, clearSkySurfaceIrradianceWattsPerSqM)
        self.equationOfTime = equationOfTime
    }
}

/// 【职责说明】：标识一年中的四大天文节气与拱点里程碑事件类型。
/// 【设计模式】：枚举标签。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum CardinalSeasonEventKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 春分点（太阳黄经 $0^\circ$）。
    case vernalEquinox
    /// 夏至点（太阳黄经 $90^\circ$）。
    case summerSolstice
    /// 秋分点（太阳黄经 $180^\circ$）。
    case autumnalEquinox
    /// 冬至点（太阳黄经 $270^\circ$）。
    case winterSolstice
    /// 地球近日点（日地距最小、公转最快）。
    case perihelion
    /// 地球远日点（日地距最大、公转最慢）。
    case aphelion

    /// 面向 UI 与课程的纯英文节气标题。
    public var displayTitle: String {
        switch self {
        case .vernalEquinox: return "March Equinox"
        case .summerSolstice: return "June Solstice"
        case .autumnalEquinox: return "September Equinox"
        case .winterSolstice: return "December Solstice"
        case .perihelion: return "Perihelion (Closest to Sun)"
        case .aphelion: return "Aphelion (Farthest from Sun)"
        }
    }
}

/// 【职责说明】：记录单个天文节气或拱点对应的年内天数、太阳黄经及该季节持续时长。
/// 【设计模式】：节气计算结果值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CardinalSeasonMarker: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 节气唯一标识（等同枚举原始键）。
    public var id: String { kind.rawValue }
    /// 节气或拱点类型。
    public let kind: CardinalSeasonEventKind
    /// 该事件发生时的年内天数。
    public let dayOfYear: Double
    /// 该时刻对应的太阳真黄经（度）。
    public let solarLongitudeDeg: Double
    /// 当刻日地距离（$\mathrm{AU}$）。
    public let earthSunDistanceAU: Double
    /// 从该事件起算至下一节气的季节长度（对四大分至点有效，拱点为 `nil`，单位：天）。
    public let followingSeasonDurationDays: Double?

    /// 【业务意图】：构建天文节气与拱点标记对象。
    /// 【边界条件】：纯值初始化。
    /// 【副作用说明】：无。
    public init(
        kind: CardinalSeasonEventKind,
        dayOfYear: Double,
        solarLongitudeDeg: Double,
        earthSunDistanceAU: Double,
        followingSeasonDurationDays: Double?
    ) {
        self.kind = kind
        self.dayOfYear = dayOfYear
        self.solarLongitudeDeg = solarLongitudeDeg
        self.earthSunDistanceAU = earthSunDistanceAU
        self.followingSeasonDurationDays = followingSeasonDurationDays
    }
}

/// 【职责说明】：汇总全年日照与太阳辐射积分统计特性，支撑季节对比与费曼目标谓词验证。
/// 【设计模式】：聚合统计快照（Summary Statistics DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct InsolationSummaryMetrics: Sendable, Codable, Equatable, Hashable {
    /// 观测纬度（度）。
    public let latitudeDeg: Double
    /// 当前计算采用的黄赤交角（度）。
    public let axialObliquityDeg: Double
    /// 当前计算采用的轨道离心率。
    public let orbitalEccentricity: Double
    /// 全年正午太阳高度最大值（度）。
    public let maxNoonAltitudeDeg: Double
    /// 全年正午太阳高度最小值（度）。
    public let minNoonAltitudeDeg: Double
    /// 正午太阳高度全年跨度 $\Delta h_{\mathrm{noon}} = h_{\max} - h_{\min}$（度）。
    public let seasonalAltitudeSpanDeg: Double
    /// 最长白昼时长（小时）。
    public let maxDaylightHours: Double
    /// 最短白昼时长（小时）。
    public let minDaylightHours: Double
    /// 全年大气顶层最大日总辐射通量（$\mathrm{MJ/m^2/day}$）。
    public let peakDailyInsolationMJPerSqM: Double
    /// 全年大气顶层最小日总辐射通量（$\mathrm{MJ/m^2/day}$）。
    public let minimumDailyInsolationMJPerSqM: Double
    /// 全年累积大气顶层辐射总量（$\mathrm{GJ/m^2/year}$）。
    public let annualCumulativeInsolationGJPerSqM: Double
    /// 全年经历极昼（24h 日照）的天数。
    public let midnightSunDaysCount: Int
    /// 全年经历极夜（0h 日照）的天数。
    public let polarNightDaysCount: Int

    /// 【业务意图】：初始化全年辐射统计摘要。
    /// 【边界条件】：辐射与极昼夜天数非负。
    /// 【副作用说明】：无。
    public init(
        latitudeDeg: Double,
        axialObliquityDeg: Double,
        orbitalEccentricity: Double,
        maxNoonAltitudeDeg: Double,
        minNoonAltitudeDeg: Double,
        seasonalAltitudeSpanDeg: Double,
        maxDaylightHours: Double,
        minDaylightHours: Double,
        peakDailyInsolationMJPerSqM: Double,
        minimumDailyInsolationMJPerSqM: Double,
        annualCumulativeInsolationGJPerSqM: Double,
        midnightSunDaysCount: Int,
        polarNightDaysCount: Int
    ) {
        self.latitudeDeg = latitudeDeg
        self.axialObliquityDeg = axialObliquityDeg
        self.orbitalEccentricity = orbitalEccentricity
        self.maxNoonAltitudeDeg = maxNoonAltitudeDeg
        self.minNoonAltitudeDeg = minNoonAltitudeDeg
        self.seasonalAltitudeSpanDeg = max(0.0, seasonalAltitudeSpanDeg)
        self.maxDaylightHours = min(24.0, max(0.0, maxDaylightHours))
        self.minDaylightHours = min(24.0, max(0.0, minDaylightHours))
        self.peakDailyInsolationMJPerSqM = max(0.0, peakDailyInsolationMJPerSqM)
        self.minimumDailyInsolationMJPerSqM = max(0.0, minimumDailyInsolationMJPerSqM)
        self.annualCumulativeInsolationGJPerSqM = max(0.0, annualCumulativeInsolationGJPerSqM)
        self.midnightSunDaysCount = max(0, midnightSunDaysCount)
        self.polarNightDaysCount = max(0, polarNightDaysCount)
    }
}

/// 【职责说明】：封装日行迹轨迹点列及其几何包络、交叉点特征与物理形态诊断报告。
/// 【设计模式】：完整分析结果值对象（Analysis Output DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AnalemmaAnalysisResult: Sendable, Codable, Equatable, Hashable {
    /// 生成此日行迹使用的配置。
    public let configuration: AnalemmaConfiguration
    /// 全年采样轨迹点列表（按年内天数递增）。
    public let points: [AnalemmaPoint]
    /// 识别出的曲线几何形态类别。
    public let shapeClassification: AnalemmaShapeClassification
    /// 均时差最大值（早于平太阳时最高分钟数）。
    public let maxEquationOfTimeMinutes: Double
    /// 均时差最小值（晚于平太阳时最低分钟数）。
    public let minEquationOfTimeMinutes: Double
    /// 太阳最高赤纬（度）。
    public let maxDeclinationDeg: Double
    /// 太阳最低赤纬（度）。
    public let minDeclinationDeg: Double
    /// 方位角东西向总摆幅（度）。
    public let azimuthSpanDeg: Double
    /// 高度角南北向总摆幅（度）。
    public let altitudeSpanDeg: Double
    /// 若存在 8 字交叉点，记录近似交叉赤纬（度）；否则为 `nil`。
    public let crossoverDeclinationDeg: Double?
    /// 若存在真实二维 8 字自交点，记录该交点在均时差-赤纬与地平方位-高度双坐标系下的精确采样点；否则为 `nil`。
    public let crossoverPoint: AnalemmaPoint?

    /// 【业务意图】：构造日行迹完整分析结果。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        configuration: AnalemmaConfiguration,
        points: [AnalemmaPoint],
        shapeClassification: AnalemmaShapeClassification,
        maxEquationOfTimeMinutes: Double,
        minEquationOfTimeMinutes: Double,
        maxDeclinationDeg: Double,
        minDeclinationDeg: Double,
        azimuthSpanDeg: Double,
        altitudeSpanDeg: Double,
        crossoverDeclinationDeg: Double?,
        crossoverPoint: AnalemmaPoint? = nil
    ) {
        self.configuration = configuration
        self.points = points
        self.shapeClassification = shapeClassification
        self.maxEquationOfTimeMinutes = maxEquationOfTimeMinutes
        self.minEquationOfTimeMinutes = minEquationOfTimeMinutes
        self.maxDeclinationDeg = maxDeclinationDeg
        self.minDeclinationDeg = minDeclinationDeg
        self.azimuthSpanDeg = max(0.0, azimuthSpanDeg)
        self.altitudeSpanDeg = max(0.0, altitudeSpanDeg)
        self.crossoverDeclinationDeg = crossoverDeclinationDeg
        self.crossoverPoint = crossoverPoint
    }
}

/// 【职责说明】：描述给定日期与地理纬度下的日照、民用曙暮光、航海曙暮光与天文曙暮光时长拆解。
/// 【设计模式】：天文观测窗值对象（Twilight Window DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TwilightDurationBreakdown: Sendable, Codable, Equatable, Hashable {
    /// 年内天数。
    public let dayOfYear: Double
    /// 观测者纬度（度）。
    public let latitudeDeg: Double
    /// 白昼时长（太阳中心高度 $> -0.8333^\circ$，小时）。
    public let daylightHours: Double
    /// 民用曙暮光总时长（$-6^\circ \le h \le -0.8333^\circ$，小时）。
    public let civilTwilightHours: Double
    /// 航海曙暮光总时长（$-12^\circ \le h < -6^\circ$，小时）。
    public let nauticalTwilightHours: Double
    /// 天文曙暮光总时长（$-18^\circ \le h < -12^\circ$，小时）。
    public let astronomicalTwilightHours: Double
    /// 真正深空天文黑夜时长（太阳高度 $< -18^\circ$，小时）。
    public let trueAstronomicalNightHours: Double

    /// 【业务意图】：初始化曙暮光时长分类拆解。
    /// 【边界条件】：所有时长统一钳制在 `0.0 ~ 24.0` 小时。
    /// 【副作用说明】：无。
    public init(
        dayOfYear: Double,
        latitudeDeg: Double,
        daylightHours: Double,
        civilTwilightHours: Double,
        nauticalTwilightHours: Double,
        astronomicalTwilightHours: Double,
        trueAstronomicalNightHours: Double
    ) {
        self.dayOfYear = dayOfYear
        self.latitudeDeg = latitudeDeg
        self.daylightHours = min(24.0, max(0.0, daylightHours))
        self.civilTwilightHours = min(24.0, max(0.0, civilTwilightHours))
        self.nauticalTwilightHours = min(24.0, max(0.0, nauticalTwilightHours))
        self.astronomicalTwilightHours = min(24.0, max(0.0, astronomicalTwilightHours))
        self.trueAstronomicalNightHours = min(24.0, max(0.0, trueAstronomicalNightHours))
    }
}

/// 【职责说明】：记录单日 24 小时太阳周日弧线上的单个时角高度角-方位角采样点。
/// 【设计模式】：时间序列轨迹点。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DailySolarArcSample: Sendable, Codable, Equatable, Hashable {
    /// 地方平太阳时刻（`0.0 ~ 24.0` 小时）。
    public let localSolarHour: Double
    /// 太阳时角（度）。
    public let hourAngleDeg: Double
    /// 地平高度角（度）。
    public let altitudeDeg: Double
    /// 地平方位角（北起顺时针，度）。
    public let azimuthDeg: Double
    /// 瞬时大气顶层水平辐照度（$\mathrm{W/m^2}$）。
    public let toaIrradianceWattsPerSqM: Double

    /// 【业务意图】：构建太阳周日弧线采样点。
    /// 【边界条件】：辐照度钳制非负。
    /// 【副作用说明】：无。
    public init(
        localSolarHour: Double,
        hourAngleDeg: Double,
        altitudeDeg: Double,
        azimuthDeg: Double,
        toaIrradianceWattsPerSqM: Double
    ) {
        self.localSolarHour = localSolarHour
        self.hourAngleDeg = hourAngleDeg
        self.altitudeDeg = altitudeDeg
        self.azimuthDeg = azimuthDeg
        self.toaIrradianceWattsPerSqM = max(0.0, toaIrradianceWattsPerSqM)
    }
}

/// 【职责说明】：量化米兰科维奇天文气候旋回中倾角、偏心率与近日点岁差对高纬夏季太阳辐射的敏锐度对比。
/// 【设计模式】：气候辐射灵敏度快照。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MilankovitchComparisonSnapshot: Sendable, Codable, Equatable, Hashable {
    /// 评估纬度（常用 $65^\circ\mathrm{N}$ 冰期驱动基准纬度）。
    public let referenceLatitudeDeg: Double
    /// 实验输入的黄赤交角（度）。
    public let testedObliquityDeg: Double
    /// 实验输入的轨道离心率。
    public let testedEccentricity: Double
    /// 实验输入下夏季最高日辐射通量（$\mathrm{W/m^2}$）。
    public let peakSummerMeanWattsPerSqM: Double
    /// 现代地球基准配置下的夏季最高日辐射通量（$\mathrm{W/m^2}$）。
    public let modernReferenceSummerWattsPerSqM: Double
    /// 相对现代地球的辐射强迫偏差（$\mathrm{W/m^2}$）。
    public let summerForcingDeltaWattsPerSqM: Double
    /// 夏冬辐射能流对比度比值。
    public let seasonalContrastRatio: Double

    /// 【业务意图】：构建米兰科维奇轨道强迫对比结果。
    /// 【边界条件】：辐射与比值均保持有限正值。
    /// 【副作用说明】：无。
    public init(
        referenceLatitudeDeg: Double,
        testedObliquityDeg: Double,
        testedEccentricity: Double,
        peakSummerMeanWattsPerSqM: Double,
        modernReferenceSummerWattsPerSqM: Double,
        summerForcingDeltaWattsPerSqM: Double,
        seasonalContrastRatio: Double
    ) {
        self.referenceLatitudeDeg = referenceLatitudeDeg
        self.testedObliquityDeg = testedObliquityDeg
        self.testedEccentricity = testedEccentricity
        self.peakSummerMeanWattsPerSqM = peakSummerMeanWattsPerSqM
        self.modernReferenceSummerWattsPerSqM = modernReferenceSummerWattsPerSqM
        self.summerForcingDeltaWattsPerSqM = summerForcingDeltaWattsPerSqM
        self.seasonalContrastRatio = max(1.0, seasonalContrastRatio)
    }
}

/// 【职责说明】：记录指定年内天数与纬度下太阳的精确地平日出方位角与日落方位角（验证二分日正东正西、二至日斜偏东北东南规律）。
/// 【设计模式】：历书方位角采样值对象（Almanac Azimuth Sample DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HorizonSunriseAzimuthSample: Sendable, Codable, Equatable, Hashable {
    /// 年内天数（`1.0 ~ 365.25`）。
    public let dayOfYear: Double
    /// 当日太阳赤纬（度）。
    public let solarDeclinationDeg: Double
    /// 理论白昼小时数（`0.0 ~ 24.0`）。
    public let daylightHours: Double
    /// 日出真地平方位角（北起顺时针，春/秋分为 `90°`，极昼极夜时为 `nil`）。
    public let sunriseAzimuthDeg: Double?
    /// 日落真地平方位角（北起顺时针，春/秋分为 `270°`，极昼极夜时为 `nil`）。
    public let sunsetAzimuthDeg: Double?

    /// 【业务意图】：构建日出日没地平方位角历书点。
    /// 【边界条件】：白昼小时钳制至 `[0.0, 24.0]`。
    /// 【副作用说明】：无。
    public init(
        dayOfYear: Double,
        solarDeclinationDeg: Double,
        daylightHours: Double,
        sunriseAzimuthDeg: Double?,
        sunsetAzimuthDeg: Double?
    ) {
        self.dayOfYear = dayOfYear
        self.solarDeclinationDeg = solarDeclinationDeg
        self.daylightHours = min(24.0, max(0.0, daylightHours))
        self.sunriseAzimuthDeg = sunriseAzimuthDeg
        self.sunsetAzimuthDeg = sunsetAzimuthDeg
    }
}

/// 【职责说明】：精确求解地球公转开普勒日地几何、均时差双分量拆分、极地昼夜体制、日总太阳辐射积分、四季节气分布及 8 字形日行迹（Analemma）。
/// 【设计模式】：无状态领域计算引擎（Pure Stateless Domain Engine）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值确定性原则，全部函数纯正可测试且线程安全。
public struct SeasonsAndInsolationEngine: Sendable {
    /// 【业务意图】：初始化四季与太阳辐射引擎。
    /// 【边界条件】：无内部可变状态。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：采用牛顿-拉夫逊法求解开普勒方程 $M = E - e\sin E$，返回给定年内天数的太阳平近点角、偏近点角、真近点角、太阳真黄经与日地距离。
    /// 【边界条件】：`orbitalEccentricity` 钳制至 `[0.0, 0.95]`，防止抛物线奇异；`dayOfYear` 自动环绕全年周期。
    /// 【副作用说明】：纯计算函数。
    public func solarOrbitalParameters(
        dayOfYear: Double,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        perihelionLongitudeDeg: Double = SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg
    ) -> (
        meanAnomalyDeg: Double,
        eccentricAnomalyDeg: Double,
        trueAnomalyDeg: Double,
        meanLongitudeDeg: Double,
        trueLongitudeDeg: Double,
        distanceAU: Double
    ) {
        let e = min(0.95, max(0.0, orbitalEccentricity))
        let daysSincePerihelion = dayOfYear - SolarOrbitalConstants.nominalPerihelionDayOfYear
        let meanMotionDegPerDay = 360.0 / SolarOrbitalConstants.tropicalYearDays
        let meanAnomalyDeg = AngleHelper.wrapZeroTo360(daysSincePerihelion * meanMotionDegPerDay)
        let meanAnomalyRad = AngleHelper.degreesToRadians(meanAnomalyDeg)

        let eccentricAnomalyRad = solveKeplerElliptic(meanAnomalyRad: meanAnomalyRad, eccentricity: e)
        let halfE = 0.5 * eccentricAnomalyRad
        let sqrtFactor = sqrt((1.0 + e) / max(1e-12, 1.0 - e))
        let trueAnomalyRad = 2.0 * atan2(sqrtFactor * sin(halfE), cos(halfE))

        let trueAnomalyDeg = AngleHelper.wrapZeroTo360(AngleHelper.radiansToDegrees(trueAnomalyRad))
        let eccentricAnomalyDeg = AngleHelper.wrapZeroTo360(AngleHelper.radiansToDegrees(eccentricAnomalyRad))
        let meanLongitudeDeg = AngleHelper.wrapZeroTo360(perihelionLongitudeDeg + meanAnomalyDeg)
        let trueLongitudeDeg = AngleHelper.wrapZeroTo360(perihelionLongitudeDeg + trueAnomalyDeg)
        let distanceAU = max(0.05, 1.0 - e * cos(eccentricAnomalyRad))

        return (
            meanAnomalyDeg,
            eccentricAnomalyDeg,
            trueAnomalyDeg,
            meanLongitudeDeg,
            trueLongitudeDeg,
            distanceAU
        )
    }

    /// 【业务意图】：精确计算均时差（Equation of Time）并将其严谨分解为地球轨道偏心率分量 $\mathrm{EoT}_e$ 与黄赤交角分量 $\mathrm{EoT}_\varepsilon$。
    /// 【边界条件】：恒等式 $\mathrm{EoT} = (L_0 - \lambda_\odot) + (\lambda_\odot - \alpha_\odot)$ 在所有倾角 `[0, 89.9°]` 和离心率 `[0, 0.95]` 下精确成立，误差 $< 10^{-12}$。
    /// 【副作用说明】：纯函数，无副作用。
    public func equationOfTimeComponents(
        dayOfYear: Double,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        perihelionLongitudeDeg: Double = SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg
    ) -> EquationOfTimeBreakdown {
        let clampedObliquityDeg = min(89.9, max(0.0, axialObliquityDeg))
        let orbital = solarOrbitalParameters(
            dayOfYear: dayOfYear,
            orbitalEccentricity: orbitalEccentricity,
            perihelionLongitudeDeg: perihelionLongitudeDeg
        )

        let lambdaRad = AngleHelper.degreesToRadians(orbital.trueLongitudeDeg)
        let epsilonRad = AngleHelper.degreesToRadians(clampedObliquityDeg)

        // 沿赤道投影计算太阳真赤经 alpha: tan(alpha) = cos(epsilon) * tan(lambda)
        let raRad = AngleHelper.wrapZeroToTwoPi(
            atan2(cos(epsilonRad) * sin(lambdaRad), cos(lambdaRad))
        )
        let raDeg = AngleHelper.radiansToDegrees(raRad)
        let raHours = raDeg / SolarOrbitalConstants.degreesPerHour

        // 分量 1（偏心率贡献）：平黄经 L0 减真黄经 lambda
        let eccentricityDeltaDeg = AngleHelper.wrapMinus180To180(
            orbital.meanLongitudeDeg - orbital.trueLongitudeDeg
        )
        // 分量 2（黄赤交角投影贡献）：真黄经 lambda 减真赤经 alpha
        let obliquityDeltaDeg = AngleHelper.wrapMinus180To180(
            orbital.trueLongitudeDeg - raDeg
        )

        let eccMinutes = eccentricityDeltaDeg * SolarOrbitalConstants.minutesPerDegreeOfHourAngle
        let oblMinutes = obliquityDeltaDeg * SolarOrbitalConstants.minutesPerDegreeOfHourAngle
        let totalMinutes = eccMinutes + oblMinutes
        let totalDeg = eccentricityDeltaDeg + obliquityDeltaDeg

        return EquationOfTimeBreakdown(
            dayOfYear: dayOfYear,
            solarMeanAnomalyDeg: orbital.meanAnomalyDeg,
            solarTrueAnomalyDeg: orbital.trueAnomalyDeg,
            meanSolarLongitudeDeg: orbital.meanLongitudeDeg,
            trueSolarLongitudeDeg: orbital.trueLongitudeDeg,
            solarRightAscensionDeg: raDeg,
            solarRightAscensionHours: raHours,
            eccentricityComponentMinutes: eccMinutes,
            obliquityComponentMinutes: oblMinutes,
            totalMinutes: totalMinutes,
            angularEquivalentDeg: totalDeg,
            earthSunDistanceAU: orbital.distanceAU
        )
    }

    /// 【业务意图】：根据太阳真黄经与黄赤交角计算太阳赤纬 $\delta = \arcsin(\sin\varepsilon \cdot \sin\lambda_\odot)$。
    /// 【边界条件】：结果范围严格位于 `[-axialObliquityDeg, +axialObliquityDeg]`。
    /// 【副作用说明】：纯函数。
    public func solarDeclinationDeg(
        solarLongitudeDeg: Double,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg
    ) -> Double {
        let clampedEps = min(89.9, max(0.0, axialObliquityDeg))
        let sinDec = sin(AngleHelper.degreesToRadians(clampedEps)) * sin(AngleHelper.degreesToRadians(solarLongitudeDeg))
        return AngleHelper.radiansToDegrees(asin(min(1.0, max(-1.0, sinDec))))
    }

    /// 【业务意图】：计算给定纬度与太阳赤纬下太阳中心跨越地平线（或指定高度角阈值）的日出/日落半昼弧时角 $\omega_0$，精确处理极昼与极夜。
    /// 【边界条件】：当 $-\tan\phi\tan\delta \le -1$ 判为极昼返回 `(.pi, .midnightSun)`；当 $\ge +1$ 判为极夜返回 `(0.0, .polarNight)`。
    /// 【副作用说明】：纯函数。
    public func sunriseSunsetHourAngleRadians(
        latitudeDeg: Double,
        solarDeclinationDeg: Double,
        horizonAltitudeDeg: Double = 0.0
    ) -> (hourAngleRad: Double, regime: PolarDaylightRegime) {
        let latRad = AngleHelper.degreesToRadians(min(89.9999, max(-89.9999, latitudeDeg)))
        let decRad = AngleHelper.degreesToRadians(min(89.9999, max(-89.9999, solarDeclinationDeg)))
        let h0Rad = AngleHelper.degreesToRadians(horizonAltitudeDeg)

        let denom = cos(latRad) * cos(decRad)
        if abs(denom) < 1e-14 {
            // 正处极点（|lat| = 90°）：只要太阳高于地平阈值即为全天极昼
            let isUp = (latitudeDeg >= 0 ? solarDeclinationDeg : -solarDeclinationDeg) > horizonAltitudeDeg
            return isUp ? (Double.pi, .midnightSun) : (0.0, .polarNight)
        }

        let cosOmega0 = (sin(h0Rad) - sin(latRad) * sin(decRad)) / denom
        if cosOmega0 <= -1.0 {
            return (Double.pi, .midnightSun)
        }
        if cosOmega0 >= 1.0 {
            return (0.0, .polarNight)
        }
        return (acos(cosOmega0), .standardCycle)
    }

    /// 【业务意图】：依据地理纬度与太阳赤纬计算当日理论白昼日照总小时数，严格保障极昼 `24.0h`、极夜 `0.0h`。
    /// 【边界条件】：支持全球 `-90° ~ +90°` 任意纬度及任意折射阈值角。
    /// 【副作用说明】：纯函数。
    public func daylightHours(
        latitudeDeg: Double,
        solarDeclinationDeg: Double,
        horizonAltitudeDeg: Double = 0.0
    ) -> Double {
        let (omega0, regime) = sunriseSunsetHourAngleRadians(
            latitudeDeg: latitudeDeg,
            solarDeclinationDeg: solarDeclinationDeg,
            horizonAltitudeDeg: horizonAltitudeDeg
        )
        switch regime {
        case .midnightSun: return 24.0
        case .polarNight: return 0.0
        case .standardCycle: return (2.0 * omega0 / AngleHelper.twoPi) * 24.0
        }
    }

    /// 【业务意图】：计算当地正午太阳上中天时达到的最高地平高度角（符号保真：`90° - |\phi - \delta|`）。
    /// 【边界条件】：若结果小于 `0°` 表示当日正午太阳仍位于地平线下方（处于极夜）。
    /// 【副作用说明】：纯函数。
    public func solarNoonAltitudeDeg(
        latitudeDeg: Double,
        solarDeclinationDeg: Double
    ) -> Double {
        90.0 - abs(latitudeDeg - solarDeclinationDeg)
    }

    /// 【业务意图】：计算当地子夜太阳下中天时达到的最低地平高度角，用于判断极昼太阳贴近地平的高度。
    /// 【边界条件】：在南北极点以外地区若为正值表明太阳全天不落。
    /// 【副作用说明】：纯函数。
    public func solarMidnightAltitudeDeg(
        latitudeDeg: Double,
        solarDeclinationDeg: Double
    ) -> Double {
        let latRad = AngleHelper.degreesToRadians(min(90.0, max(-90.0, latitudeDeg)))
        let decRad = AngleHelper.degreesToRadians(min(89.999, max(-89.999, solarDeclinationDeg)))
        let sinAlt = sin(latRad) * sin(decRad) - cos(latRad) * cos(decRad)
        return AngleHelper.radiansToDegrees(asin(min(1.0, max(-1.0, sinAlt))))
    }

    /// 【业务意图】：精确求解水平面上的每日大气顶层太阳辐射积分 $Q_{\mathrm{day}}$（$\mathrm{MJ/m^2/day}$）与正午峰值/24小时均值（$\mathrm{W/m^2}$）。
    /// 【边界条件】：采用闭式解析积分 $\frac{86400}{\pi} S_0 (1/r_{\mathrm{AU}})^2 (\omega_0\sin\phi\sin\delta + \cos\phi\cos\delta\sin\omega_0)$，极夜时严格归零。
    /// 【副作用说明】：纯函数。
    public func dailyTopOfAtmosphereInsolation(
        dayOfYear: Double,
        latitudeDeg: Double,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        perihelionLongitudeDeg: Double = SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg
    ) -> (
        dailyMJPerSqM: Double,
        mean24HourWattsPerSqM: Double,
        peakNoonWattsPerSqM: Double
    ) {
        let orbital = solarOrbitalParameters(
            dayOfYear: dayOfYear,
            orbitalEccentricity: orbitalEccentricity,
            perihelionLongitudeDeg: perihelionLongitudeDeg
        )
        let decDeg = solarDeclinationDeg(
            solarLongitudeDeg: orbital.trueLongitudeDeg,
            axialObliquityDeg: axialObliquityDeg
        )
        let (omega0, regime) = sunriseSunsetHourAngleRadians(
            latitudeDeg: latitudeDeg,
            solarDeclinationDeg: decDeg,
            horizonAltitudeDeg: 0.0
        )

        let invRSquared = 1.0 / (orbital.distanceAU * orbital.distanceAU)
        let solarFluxNormal = SolarOrbitalConstants.solarConstantWattsPerSqM * invRSquared
        let latRad = AngleHelper.degreesToRadians(min(90.0, max(-90.0, latitudeDeg)))
        let decRad = AngleHelper.degreesToRadians(decDeg)

        let noonAltRad = AngleHelper.degreesToRadians(
            solarNoonAltitudeDeg(latitudeDeg: latitudeDeg, solarDeclinationDeg: decDeg)
        )
        let peakNoon = noonAltRad > 0.0 ? solarFluxNormal * sin(noonAltRad) : 0.0

        guard regime != .polarNight else {
            return (0.0, 0.0, 0.0)
        }

        let integralTerm = omega0 * sin(latRad) * sin(decRad) + cos(latRad) * cos(decRad) * sin(omega0)
        let mean24h = max(0.0, (solarFluxNormal / Double.pi) * integralTerm)
        let dailyMJ = mean24h * SolarOrbitalConstants.dailyWattSqMToMegaJoulesFactor
        return (dailyMJ, mean24h, peakNoon)
    }

    /// 【业务意图】：计算给定时刻与观测经纬度的全套太阳天文位置、日出日没时刻及晴空地表辐照度。
    /// 【边界条件】：考虑大气体透射 Kasten-Young 光学质量与太阳地平折射修正常数。
    /// 【副作用说明】：纯函数。
    public func instantaneousSolarTelemetry(
        dayOfYear: Double,
        localMeanSolarHour: Double = 12.0,
        latitudeDeg: Double = 40.7128,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        perihelionLongitudeDeg: Double = SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg
    ) -> SolarPositionAndInsolation {
        let eot = equationOfTimeComponents(
            dayOfYear: dayOfYear,
            axialObliquityDeg: axialObliquityDeg,
            orbitalEccentricity: orbitalEccentricity,
            perihelionLongitudeDeg: perihelionLongitudeDeg
        )
        let decDeg = solarDeclinationDeg(
            solarLongitudeDeg: eot.trueSolarLongitudeDeg,
            axialObliquityDeg: axialObliquityDeg
        )

        let apparentHour = AngleHelper.wrapZeroTo360((localMeanSolarHour + eot.totalMinutes / 60.0) * 15.0) / 15.0
        let hourAngleDeg = AngleHelper.wrapMinus180To180((apparentHour - 12.0) * SolarOrbitalConstants.degreesPerHour)

        let (altitudeDeg, azimuthDeg) = horizontalSolarCoordinates(
            latitudeDeg: latitudeDeg,
            declinationDeg: decDeg,
            hourAngleDeg: hourAngleDeg
        )

        let (omega0, regime) = sunriseSunsetHourAngleRadians(
            latitudeDeg: latitudeDeg,
            solarDeclinationDeg: decDeg,
            horizonAltitudeDeg: 0.0
        )
        let dayHours = daylightHours(
            latitudeDeg: latitudeDeg,
            solarDeclinationDeg: decDeg,
            horizonAltitudeDeg: 0.0
        )
        let halfDayHours = (omega0 / Double.pi) * 12.0
        let sunriseHour: Double? = regime == .standardCycle ? (12.0 - halfDayHours) : nil
        let sunsetHour: Double? = regime == .standardCycle ? (12.0 + halfDayHours) : nil

        let noonAlt = solarNoonAltitudeDeg(latitudeDeg: latitudeDeg, solarDeclinationDeg: decDeg)
        let midnightAlt = solarMidnightAltitudeDeg(latitudeDeg: latitudeDeg, solarDeclinationDeg: decDeg)

        let invRSquared = 1.0 / (eot.earthSunDistanceAU * eot.earthSunDistanceAU)
        let normalSolarFlux = SolarOrbitalConstants.solarConstantWattsPerSqM * invRSquared
        let toaIrradiance = altitudeDeg > 0.0 ? normalSolarFlux * sin(AngleHelper.degreesToRadians(altitudeDeg)) : 0.0
        let surfaceIrradiance = computeClearSkySurfaceIrradiance(
            normalTOAFlux: normalSolarFlux,
            solarAltitudeDeg: altitudeDeg
        )

        return SolarPositionAndInsolation(
            dayOfYear: dayOfYear,
            observerLatitudeDeg: latitudeDeg,
            localMeanSolarHour: localMeanSolarHour,
            localApparentSolarHour: apparentHour,
            solarDeclinationDeg: decDeg,
            solarHourAngleDeg: hourAngleDeg,
            altitudeDeg: altitudeDeg,
            azimuthDeg: azimuthDeg,
            solarNoonAltitudeDeg: noonAlt,
            solarMidnightAltitudeDeg: midnightAlt,
            sunriseHourAngleRadians: omega0,
            daylightHours: dayHours,
            sunriseApparentHour: sunriseHour,
            sunsetApparentHour: sunsetHour,
            polarRegime: regime,
            topOfAtmosphereIrradianceWattsPerSqM: toaIrradiance,
            clearSkySurfaceIrradianceWattsPerSqM: surfaceIrradiance,
            equationOfTime: eot
        )
    }

    /// 【业务意图】：沿全年 365 天生成太阳赤纬、正午高度角、昼长与每日总辐射能量曲线，用于绘制季节仪表曲线图。
    /// 【边界条件】：默认输出逐日 `365` 个采样点，最小允许 `12` 个采样点。
    /// 【副作用说明】：纯函数。
    public func generateSeasonalCurves(
        latitudeDeg: Double,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        perihelionLongitudeDeg: Double = SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg,
        sampleCount: Int = 365
    ) -> [InsolationCurvePoint] {
        let count = max(12, min(730, sampleCount))
        let stepDays = 365.0 / Double(count)
        var points: [InsolationCurvePoint] = []
        points.reserveCapacity(count)

        for index in 0..<count {
            let day = 1.0 + Double(index) * stepDays
            let orbital = solarOrbitalParameters(
                dayOfYear: day,
                orbitalEccentricity: orbitalEccentricity,
                perihelionLongitudeDeg: perihelionLongitudeDeg
            )
            let decDeg = solarDeclinationDeg(
                solarLongitudeDeg: orbital.trueLongitudeDeg,
                axialObliquityDeg: axialObliquityDeg
            )
            let noonAlt = solarNoonAltitudeDeg(latitudeDeg: latitudeDeg, solarDeclinationDeg: decDeg)
            let dayLen = daylightHours(latitudeDeg: latitudeDeg, solarDeclinationDeg: decDeg)
            let insolation = dailyTopOfAtmosphereInsolation(
                dayOfYear: day,
                latitudeDeg: latitudeDeg,
                axialObliquityDeg: axialObliquityDeg,
                orbitalEccentricity: orbitalEccentricity,
                perihelionLongitudeDeg: perihelionLongitudeDeg
            )

            points.append(
                InsolationCurvePoint(
                    dayOfYear: day,
                    solarDeclinationDeg: decDeg,
                    solarNoonAltitudeDeg: noonAlt,
                    daylightHours: dayLen,
                    dailyTopOfAtmosphereInsolationMJPerSqM: insolation.dailyMJPerSqM,
                    peakIrradianceWattsPerSqM: insolation.peakNoonWattsPerSqM
                )
            )
        }
        return points
    }

    /// 【业务意图】：汇总指定纬度与轨道倾角参数下的全年极值高度、极昼夜天数及总辐射通量，服务于费曼验证谓词检验。
    /// 【边界条件】：按 365 日采样积分，计算年累计能量（$\mathrm{GJ/m^2}$）。
    /// 【副作用说明】：纯函数。
    public func computeInsolationSummary(
        latitudeDeg: Double,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        perihelionLongitudeDeg: Double = SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg
    ) -> InsolationSummaryMetrics {
        let curve = generateSeasonalCurves(
            latitudeDeg: latitudeDeg,
            axialObliquityDeg: axialObliquityDeg,
            orbitalEccentricity: orbitalEccentricity,
            perihelionLongitudeDeg: perihelionLongitudeDeg,
            sampleCount: 365
        )
        var maxNoon = -Double.infinity
        var minNoon = Double.infinity
        var maxDay = 0.0
        var minDay = 24.0
        var maxMJ = 0.0
        var minMJ = Double.infinity
        var totalMJ = 0.0
        var midnightSunCount = 0
        var polarNightCount = 0

        for point in curve {
            maxNoon = max(maxNoon, point.solarNoonAltitudeDeg)
            minNoon = min(minNoon, point.solarNoonAltitudeDeg)
            maxDay = max(maxDay, point.daylightHours)
            minDay = min(minDay, point.daylightHours)
            maxMJ = max(maxMJ, point.dailyTopOfAtmosphereInsolationMJPerSqM)
            minMJ = min(minMJ, point.dailyTopOfAtmosphereInsolationMJPerSqM)
            totalMJ += point.dailyTopOfAtmosphereInsolationMJPerSqM
            if point.daylightHours >= 23.999 {
                midnightSunCount += 1
            } else if point.daylightHours <= 0.001 {
                polarNightCount += 1
            }
        }

        return InsolationSummaryMetrics(
            latitudeDeg: latitudeDeg,
            axialObliquityDeg: axialObliquityDeg,
            orbitalEccentricity: orbitalEccentricity,
            maxNoonAltitudeDeg: maxNoon,
            minNoonAltitudeDeg: minNoon,
            seasonalAltitudeSpanDeg: max(0.0, maxNoon - minNoon),
            maxDaylightHours: maxDay,
            minDaylightHours: minDay,
            peakDailyInsolationMJPerSqM: maxMJ,
            minimumDailyInsolationMJPerSqM: minMJ.isFinite ? minMJ : 0.0,
            annualCumulativeInsolationGJPerSqM: totalMJ / 1000.0,
            midnightSunDaysCount: midnightSunCount,
            polarNightDaysCount: polarNightCount
        )
    }

    /// 【业务意图】：生成全年固定平太阳时刻的太阳 8 字形日行迹（Analemma）点列，支持独立开启/关闭黄赤交角与偏心率贡献以演示形态演变。
    /// 【边界条件】：当倾角和偏心率成分按开关组合变化时，自动切换水平投影与子午赤纬路径。
    /// 【副作用说明】：纯函数。
    public func generateAnalemma(configuration: AnalemmaConfiguration) -> [AnalemmaPoint] {
        let count = configuration.sampleCount
        let stepDays = SolarOrbitalConstants.tropicalYearDays / Double(count)
        var result: [AnalemmaPoint] = []
        result.reserveCapacity(count)

        let effectiveObliquityForDec = configuration.includeObliquityInDeclination ? configuration.axialObliquityDeg : 0.0
        let effectiveEoTObliquityDeg = configuration.includeObliquityInEoT ? configuration.axialObliquityDeg : 0.0

        // 正午以正南/正北子午线为横向参考；非正午时段以平太阳时在赤道零点（dec=0°, EoT=0）的地平真方位角为基准
        let referenceMeridianAzimuth: Double
        if abs(configuration.observationLocalMeanHour - 12.0) < 0.01 {
            referenceMeridianAzimuth = configuration.observerLatitudeDeg >= 0.0 ? 180.0 : 0.0
        } else {
            let meanSolarHourAngleDeg = AngleHelper.wrapMinus180To180(
                (configuration.observationLocalMeanHour - 12.0) * SolarOrbitalConstants.degreesPerHour
            )
            referenceMeridianAzimuth = horizontalSolarCoordinates(
                latitudeDeg: configuration.observerLatitudeDeg,
                declinationDeg: 0.0,
                hourAngleDeg: meanSolarHourAngleDeg
            ).azimuthDeg
        }

        for index in 0..<count {
            let day = 1.0 + Double(index) * stepDays
            let eotBase = equationOfTimeComponents(
                dayOfYear: day,
                axialObliquityDeg: effectiveEoTObliquityDeg,
                orbitalEccentricity: configuration.orbitalEccentricity,
                perihelionLongitudeDeg: configuration.perihelionLongitudeDeg
            )
            let eccMinutes = configuration.includeEccentricityInEoT ? eotBase.eccentricityComponentMinutes : 0.0
            let oblMinutes = configuration.includeObliquityInEoT ? eotBase.obliquityComponentMinutes : 0.0
            let activeEoTMinutes = eccMinutes + oblMinutes

            // 获取用于赤纬计算的太阳真黄经（无论 EoT 倾角分量是否关闭，只要倾角赤纬激活就取真实太阳黄经）
            let solarOrbit = solarOrbitalParameters(
                dayOfYear: day,
                orbitalEccentricity: configuration.orbitalEccentricity,
                perihelionLongitudeDeg: configuration.perihelionLongitudeDeg
            )
            let decDeg = solarDeclinationDeg(
                solarLongitudeDeg: solarOrbit.trueLongitudeDeg,
                axialObliquityDeg: effectiveObliquityForDec
            )

            let apparentHour = configuration.observationLocalMeanHour + activeEoTMinutes / 60.0
            let hourAngleDeg = AngleHelper.wrapMinus180To180((apparentHour - 12.0) * SolarOrbitalConstants.degreesPerHour)

            let (altitudeDeg, azimuthDeg) = horizontalSolarCoordinates(
                latitudeDeg: configuration.observerLatitudeDeg,
                declinationDeg: decDeg,
                hourAngleDeg: hourAngleDeg
            )

            // 始终使用球面地平真方位角相对基准时刻的偏差，保证清晨/傍晚倾斜日行迹几何物理自洽
            let azimuthOffsetDeg = AngleHelper.wrapMinus180To180(azimuthDeg - referenceMeridianAzimuth)

            result.append(
                AnalemmaPoint(
                    dayOfYear: day,
                    equationOfTimeMinutes: activeEoTMinutes,
                    solarDeclinationDeg: decDeg,
                    azimuthOffsetDeg: azimuthOffsetDeg,
                    altitudeDeg: altitudeDeg
                )
            )
        }
        return result
    }

    /// 【业务意图】：基于 `AnalemmaConfiguration` 生成日行迹并自动分析其极值范围、交叉点赤纬及形态成因分类。
    /// 【边界条件】：能稳健识别非对称 8 字形、对称 8 字形、泪滴椭圆、竖直子午线、水平赤道弧与静止单点六种极限几何。
    /// 【副作用说明】：纯函数。
    public func analyzeAnalemma(configuration: AnalemmaConfiguration) -> AnalemmaAnalysisResult {
        let points = generateAnalemma(configuration: configuration)
        let eots = points.map(\.equationOfTimeMinutes)
        let decs = points.map(\.solarDeclinationDeg)
        let azOffsets = points.map(\.azimuthOffsetDeg)
        let alts = points.map(\.altitudeDeg)

        let maxEoT = eots.max() ?? 0.0
        let minEoT = eots.min() ?? 0.0
        let maxDec = decs.max() ?? 0.0
        let minDec = decs.min() ?? 0.0
        let azSpan = (azOffsets.max() ?? 0.0) - (azOffsets.min() ?? 0.0)
        let altSpan = (alts.max() ?? 0.0) - (alts.min() ?? 0.0)

        let hasDeclinationMotion = (maxDec - minDec) > 0.2
        let hasHorizontalMotion = (maxEoT - minEoT) > 0.15
        let hasObliquityEoT = configuration.includeObliquityInEoT && configuration.axialObliquityDeg > 0.2
        let hasEccentricityEoT = configuration.includeEccentricityInEoT && configuration.orbitalEccentricity > 1e-4

        let shape: AnalemmaShapeClassification
        let crossoverDec: Double?
        let crossoverPoint: AnalemmaPoint?
        if !hasDeclinationMotion && !hasHorizontalMotion {
            shape = .stationaryPoint
            crossoverDec = nil
            crossoverPoint = nil
        } else if !hasDeclinationMotion {
            shape = .horizontalEquatorialArc
            crossoverDec = nil
            crossoverPoint = nil
        } else if !hasHorizontalMotion || (!hasObliquityEoT && !hasEccentricityEoT) {
            shape = .verticalMeridianLine
            crossoverDec = nil
            crossoverPoint = nil
        } else if hasObliquityEoT && !hasEccentricityEoT {
            shape = .symmetricFigureEight
            // 纯黄赤交角模式下均时差与赤纬仅取决于太阳真黄经 λ，春秋分 (EoT = 0, δ = 0) 构成解析精确自交点，消除离散弦插值误差
            let equinoxDay = findAnalemmaSelfIntersection(points: points, configuration: configuration)?.dayOfYear ?? 80.0
            let solvedCross = projectAnalemmaPoint(
                dayOfYear: equinoxDay,
                equationOfTimeMinutes: 0.0,
                solarDeclinationDeg: 0.0,
                configuration: configuration
            )
            crossoverDec = solvedCross.solarDeclinationDeg
            crossoverPoint = solvedCross
        } else if !hasObliquityEoT && hasEccentricityEoT {
            shape = .ovalTeardrop
            crossoverDec = nil
            crossoverPoint = nil
        } else if let solvedCross = findAnalemmaSelfIntersection(points: points, configuration: configuration) {
            shape = .asymmetricFigureEight
            crossoverDec = solvedCross.solarDeclinationDeg
            crossoverPoint = solvedCross
        } else {
            // 当偏心率显著高于黄赤交角分量时，8 字交颈消退为单环泪滴椭圆
            shape = .ovalTeardrop
            crossoverDec = nil
            crossoverPoint = nil
        }

        return AnalemmaAnalysisResult(
            configuration: configuration,
            points: points,
            shapeClassification: shape,
            maxEquationOfTimeMinutes: maxEoT,
            minEquationOfTimeMinutes: minEoT,
            maxDeclinationDeg: maxDec,
            minDeclinationDeg: minDec,
            azimuthSpanDeg: azSpan,
            altitudeSpanDeg: altSpan,
            crossoverDeclinationDeg: crossoverDec,
            crossoverPoint: crossoverPoint
        )
    }

    /// 【业务意图】：求解四个天文分至点（春分、夏至、秋分、冬至）与近日/远日点的精确年内日期，并计算四季长度差（证明开普勒第二定律）。
    /// 【边界条件】：在任意给定轨道离心率与近日点经度下精确求逆开普勒方程得出无偏节气时刻。
    /// 【副作用说明】：纯函数。
    public func computeAstronomicalSeasons(
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        perihelionLongitudeDeg: Double = SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg
    ) -> [CardinalSeasonMarker] {
        let e = min(0.95, max(0.0, orbitalEccentricity))
        let equinoxTargets: [(CardinalSeasonEventKind, Double)] = [
            (.vernalEquinox, 0.0),
            (.summerSolstice, 90.0),
            (.autumnalEquinox, 180.0),
            (.winterSolstice, 270.0)
        ]

        var solsticePoints: [(kind: CardinalSeasonEventKind, day: Double, lon: Double, dist: Double)] = []
        for (kind, targetLonDeg) in equinoxTargets {
            let nuDeg = AngleHelper.wrapZeroTo360(targetLonDeg - perihelionLongitudeDeg)
            let nuRad = AngleHelper.degreesToRadians(nuDeg)
            let tanHalfE = sqrt((1.0 - e) / (1.0 + e)) * tan(0.5 * nuRad)
            let eccentricRad = AngleHelper.wrapZeroToTwoPi(2.0 * atan(tanHalfE))
            let meanRad = AngleHelper.wrapZeroToTwoPi(eccentricRad - e * sin(eccentricRad))
            let dayOffset = (meanRad / AngleHelper.twoPi) * SolarOrbitalConstants.tropicalYearDays
            let day = wrapDayOfYear(SolarOrbitalConstants.nominalPerihelionDayOfYear + dayOffset)
            let dist = 1.0 - e * cos(eccentricRad)
            solsticePoints.append((kind, day, targetLonDeg, dist))
        }

        var markers: [CardinalSeasonMarker] = []
        for idx in solsticePoints.indices {
            let current = solsticePoints[idx]
            let next = solsticePoints[(idx + 1) % solsticePoints.count]
            var span = next.day - current.day
            if span <= 0.0 {
                span += SolarOrbitalConstants.tropicalYearDays
            }
            markers.append(
                CardinalSeasonMarker(
                    kind: current.kind,
                    dayOfYear: current.day,
                    solarLongitudeDeg: current.lon,
                    earthSunDistanceAU: current.dist,
                    followingSeasonDurationDays: span
                )
            )
        }

        let perihelionDay = wrapDayOfYear(SolarOrbitalConstants.nominalPerihelionDayOfYear)
        let aphelionDay = wrapDayOfYear(perihelionDay + 0.5 * SolarOrbitalConstants.tropicalYearDays)
        markers.append(
            CardinalSeasonMarker(
                kind: .perihelion,
                dayOfYear: perihelionDay,
                solarLongitudeDeg: AngleHelper.wrapZeroTo360(perihelionLongitudeDeg),
                earthSunDistanceAU: 1.0 - e,
                followingSeasonDurationDays: nil
            )
        )
        markers.append(
            CardinalSeasonMarker(
                kind: .aphelion,
                dayOfYear: aphelionDay,
                solarLongitudeDeg: AngleHelper.wrapZeroTo360(perihelionLongitudeDeg + 180.0),
                earthSunDistanceAU: 1.0 + e,
                followingSeasonDurationDays: nil
            )
        )
        return markers.sorted { $0.dayOfYear < $1.dayOfYear }
    }

    /// 【业务意图】：计算某日某纬度 24 小时的太阳周日视运动轨迹弧线采样，供天球视运动画布绘制太阳光弧。
    /// 【边界条件】：采样步长钳制在 `[5.0, 120.0]` 分钟之间。
    /// 【副作用说明】：纯函数。
    public func computeDailySolarArc(
        dayOfYear: Double,
        latitudeDeg: Double,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        stepMinutes: Double = 30.0
    ) -> [DailySolarArcSample] {
        let clampedStep = min(120.0, max(5.0, stepMinutes))
        let count = Int((1440.0 / clampedStep).rounded())
        let orbital = solarOrbitalParameters(
            dayOfYear: dayOfYear,
            orbitalEccentricity: orbitalEccentricity
        )
        let decDeg = solarDeclinationDeg(
            solarLongitudeDeg: orbital.trueLongitudeDeg,
            axialObliquityDeg: axialObliquityDeg
        )
        let normalFlux = SolarOrbitalConstants.solarConstantWattsPerSqM / (orbital.distanceAU * orbital.distanceAU)

        var samples: [DailySolarArcSample] = []
        samples.reserveCapacity(count + 1)
        for idx in 0...count {
            let hour = min(24.0, (Double(idx) * clampedStep) / 60.0)
            let hourAngleDeg = (hour - 12.0) * SolarOrbitalConstants.degreesPerHour
            let (altDeg, azDeg) = horizontalSolarCoordinates(
                latitudeDeg: latitudeDeg,
                declinationDeg: decDeg,
                hourAngleDeg: hourAngleDeg
            )
            let toa = altDeg > 0.0 ? normalFlux * sin(AngleHelper.degreesToRadians(altDeg)) : 0.0
            samples.append(
                DailySolarArcSample(
                    localSolarHour: hour,
                    hourAngleDeg: hourAngleDeg,
                    altitudeDeg: altDeg,
                    azimuthDeg: azDeg,
                    toaIrradianceWattsPerSqM: toa
                )
            )
        }
        return samples
    }

    /// 【业务意图】：计算指定日期与纬度下白昼以及民用、航海、天文三段曙暮光持续时长分布（极地夏至可展现整夜无真正天文黑夜的白夜效应）。
    /// 【边界条件】：所有子区间时长非负且合计严格等于 `24.0` 小时。
    /// 【副作用说明】：纯函数。
    public func computeTwilightBreakdown(
        dayOfYear: Double,
        latitudeDeg: Double,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity
    ) -> TwilightDurationBreakdown {
        let orbital = solarOrbitalParameters(dayOfYear: dayOfYear, orbitalEccentricity: orbitalEccentricity)
        let decDeg = solarDeclinationDeg(
            solarLongitudeDeg: orbital.trueLongitudeDeg,
            axialObliquityDeg: axialObliquityDeg
        )

        let dayHrs = daylightHours(
            latitudeDeg: latitudeDeg,
            solarDeclinationDeg: decDeg,
            horizonAltitudeDeg: -SolarOrbitalConstants.apparentSunriseDepressionDeg
        )
        let aboveCivilHrs = daylightHours(
            latitudeDeg: latitudeDeg,
            solarDeclinationDeg: decDeg,
            horizonAltitudeDeg: -6.0
        )
        let aboveNauticalHrs = daylightHours(
            latitudeDeg: latitudeDeg,
            solarDeclinationDeg: decDeg,
            horizonAltitudeDeg: -12.0
        )
        let aboveAstroHrs = daylightHours(
            latitudeDeg: latitudeDeg,
            solarDeclinationDeg: decDeg,
            horizonAltitudeDeg: -18.0
        )

        let civil = max(0.0, aboveCivilHrs - dayHrs)
        let nautical = max(0.0, aboveNauticalHrs - aboveCivilHrs)
        let astronomical = max(0.0, aboveAstroHrs - aboveNauticalHrs)
        let trueNight = max(0.0, 24.0 - aboveAstroHrs)

        return TwilightDurationBreakdown(
            dayOfYear: dayOfYear,
            latitudeDeg: latitudeDeg,
            daylightHours: dayHrs,
            civilTwilightHours: civil,
            nauticalTwilightHours: nautical,
            astronomicalTwilightHours: astronomical,
            trueAstronomicalNightHours: trueNight
        )
    }

    /// 【业务意图】：对比给定倾角/离心率/近日点岁差在特定高纬（如北纬 65°）夏季对米兰科维奇冰期辐射强迫的影响。
    /// 【边界条件】：默认采用夏至与冬至采样求取峰谷对比度。
    /// 【副作用说明】：纯函数。
    public func evaluateMilankovitchSensitivity(
        latitudeDeg: Double = 65.0,
        obliquityDeg: Double,
        eccentricity: Double,
        perihelionLongitudeDeg: Double = SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg
    ) -> MilankovitchComparisonSnapshot {
        let testSummary = computeInsolationSummary(
            latitudeDeg: latitudeDeg,
            axialObliquityDeg: obliquityDeg,
            orbitalEccentricity: eccentricity,
            perihelionLongitudeDeg: perihelionLongitudeDeg
        )
        let modernSummary = computeInsolationSummary(
            latitudeDeg: latitudeDeg,
            axialObliquityDeg: SolarOrbitalConstants.nominalObliquityDeg,
            orbitalEccentricity: SolarOrbitalConstants.nominalEccentricity,
            perihelionLongitudeDeg: SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg
        )

        let testPeakW = testSummary.peakDailyInsolationMJPerSqM / SolarOrbitalConstants.dailyWattSqMToMegaJoulesFactor
        let modernPeakW = modernSummary.peakDailyInsolationMJPerSqM / SolarOrbitalConstants.dailyWattSqMToMegaJoulesFactor
        let minW = max(1e-6, testSummary.minimumDailyInsolationMJPerSqM / SolarOrbitalConstants.dailyWattSqMToMegaJoulesFactor)
        let contrast = testSummary.minimumDailyInsolationMJPerSqM > 0.05 ? (testPeakW / minW) : 999.0

        return MilankovitchComparisonSnapshot(
            referenceLatitudeDeg: latitudeDeg,
            testedObliquityDeg: obliquityDeg,
            testedEccentricity: eccentricity,
            peakSummerMeanWattsPerSqM: testPeakW,
            modernReferenceSummerWattsPerSqM: modernPeakW,
            summerForcingDeltaWattsPerSqM: testPeakW - modernPeakW,
            seasonalContrastRatio: contrast
        )
    }

    /// 【业务意图】：由历元儒略日估算当年年内天序（`1.0 ~ 366.0`），用于将天球实验台实时日期无缝联动至太阳辐射模型。
    /// 【边界条件】：以 J2000 春分基准儒略日校准，消除闰年跳变引起的曲线抖动。
    /// 【副作用说明】：纯函数。
    public func dayOfYear(fromJulianDate julianDate: Double) -> Double {
        // J2000.0 (2451545.0) 对应 2000-01-01 12:00 TT（年内第 1.5 天）
        let daysSinceJ2000 = julianDate - AstronomicalConstants.j2000JulianDate
        let rawMod = (daysSinceJ2000 + 0.5).truncatingRemainder(dividingBy: SolarOrbitalConstants.tropicalYearDays)
        let wrapped = rawMod >= 0.0 ? rawMod : rawMod + SolarOrbitalConstants.tropicalYearDays
        return 1.0 + wrapped
    }

    /// 【业务意图】：计算全年各采样日太阳从地平线升起与落下时的精确真方位角（$\cos A_{\mathrm{rise}} = \sin\delta / \cos\phi$）。
    /// 【边界条件】：在极昼或极夜地区日出/日落方位角安全返回 `nil`；步长钳制在 `[1.0, 45.0]` 天。
    /// 【副作用说明】：纯函数。
    public func computeAnnualHorizonAzimuthAlmanac(
        latitudeDeg: Double,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        stepDays: Double = 15.0
    ) -> [HorizonSunriseAzimuthSample] {
        let clampedStep = min(45.0, max(1.0, stepDays))
        let count = Int((365.0 / clampedStep).rounded())
        let latRad = AngleHelper.degreesToRadians(min(89.9999, max(-89.9999, latitudeDeg)))
        let cosLat = cos(latRad)

        var almanac: [HorizonSunriseAzimuthSample] = []
        almanac.reserveCapacity(count + 1)

        for idx in 0...count {
            let day = min(365.25, 1.0 + Double(idx) * clampedStep)
            let orbital = solarOrbitalParameters(dayOfYear: day, orbitalEccentricity: orbitalEccentricity)
            let decDeg = solarDeclinationDeg(
                solarLongitudeDeg: orbital.trueLongitudeDeg,
                axialObliquityDeg: axialObliquityDeg
            )
            let (_, regime) = sunriseSunsetHourAngleRadians(
                latitudeDeg: latitudeDeg,
                solarDeclinationDeg: decDeg,
                horizonAltitudeDeg: 0.0
            )
            let hours = daylightHours(
                latitudeDeg: latitudeDeg,
                solarDeclinationDeg: decDeg,
                horizonAltitudeDeg: 0.0
            )

            let sunriseAz: Double?
            let sunsetAz: Double?
            if regime == .standardCycle, abs(cosLat) > 1e-6 {
                let cosRise = min(1.0, max(-1.0, sin(AngleHelper.degreesToRadians(decDeg)) / cosLat))
                let riseDeg = AngleHelper.radiansToDegrees(acos(cosRise))
                sunriseAz = riseDeg
                sunsetAz = 360.0 - riseDeg
            } else {
                sunriseAz = nil
                sunsetAz = nil
            }

            almanac.append(
                HorizonSunriseAzimuthSample(
                    dayOfYear: day,
                    solarDeclinationDeg: decDeg,
                    daylightHours: hours,
                    sunriseAzimuthDeg: sunriseAz,
                    sunsetAzimuthDeg: sunsetAz
                )
            )
        }
        return almanac
    }

    // MARK: - 内部核心数值辅助算法

    /// 【业务意图】：用 Newton-Raphson 迭代以机器精度求解椭圆开普勒方程 $M = E - e\sin E$。
    /// 【边界条件】：高偏心率下采用 $\pi$ 初始猜想保证收敛单调，迭代上限 32 次。
    /// 【副作用说明】：纯函数。
    private func solveKeplerElliptic(meanAnomalyRad: Double, eccentricity: Double) -> Double {
        let m = AngleHelper.wrapMinusPiToPi(meanAnomalyRad)
        guard eccentricity > 1e-12 else { return m }
        var eCurr = eccentricity < 0.8 ? m : (m >= 0 ? Double.pi : -Double.pi)
        for _ in 0..<32 {
            let f = eCurr - eccentricity * sin(eCurr) - m
            let fp = 1.0 - eccentricity * cos(eCurr)
            let delta = f / max(1e-12, fp)
            eCurr -= delta
            if abs(delta) < 1e-13 {
                break
            }
        }
        return AngleHelper.wrapZeroToTwoPi(eCurr)
    }

    /// 【业务意图】：将太阳赤纬、地理纬度与时角转换为地平高度角和北起顺时针方位角。
    /// 【边界条件】：极端天顶附近自动保持方位角有限。
    /// 【副作用说明】：纯函数。
    private func horizontalSolarCoordinates(
        latitudeDeg: Double,
        declinationDeg: Double,
        hourAngleDeg: Double
    ) -> (altitudeDeg: Double, azimuthDeg: Double) {
        let latRad = AngleHelper.degreesToRadians(min(90.0, max(-90.0, latitudeDeg)))
        let decRad = AngleHelper.degreesToRadians(min(89.9999, max(-89.9999, declinationDeg)))
        let haRad = AngleHelper.degreesToRadians(hourAngleDeg)

        let sinAlt = sin(latRad) * sin(decRad) + cos(latRad) * cos(decRad) * cos(haRad)
        let altRad = asin(min(1.0, max(-1.0, sinAlt)))
        let altDeg = AngleHelper.radiansToDegrees(altRad)

        // 采用正北为 0°、顺时针经过正东 90° 到正南 180° 的方位角向量分量
        let yEast = -cos(decRad) * sin(haRad)
        let xNorth = cos(latRad) * sin(decRad) - sin(latRad) * cos(decRad) * cos(haRad)
        let azDeg = AngleHelper.wrapZeroTo360(AngleHelper.radiansToDegrees(atan2(yEast, xNorth)))
        return (altDeg, azDeg)
    }

    /// 【业务意图】：依据 Kasten-Young 1989 光学大气质量公式与 Hottel/Meinel 透射经验关系估算晴空地面水平辐照度。
    /// 【边界条件】：太阳位于地平线下时归零。
    /// 【副作用说明】：纯函数。
    private func computeClearSkySurfaceIrradiance(
        normalTOAFlux: Double,
        solarAltitudeDeg: Double
    ) -> Double {
        guard solarAltitudeDeg > 0.0 else { return 0.0 }
        let alt = min(90.0, solarAltitudeDeg)
        let sinAlt = sin(AngleHelper.degreesToRadians(alt))
        let airMass = 1.0 / (sinAlt + 0.50572 * pow(alt + 6.07995, -1.6364))
        // Meinel 晴空直射透射 + 瑞利漫射经验拟合
        let directTransmittance = 0.7 * pow(max(0.1, airMass), -0.678)
        let directNormal = normalTOAFlux * min(0.85, max(0.0, directTransmittance))
        let diffuseHorizontal = 0.14 * normalTOAFlux * sinAlt
        return directNormal * sinAlt + diffuseHorizontal
    }

    /// 【业务意图】：计算给定观测平太阳时刻与（均时差、太阳赤纬）组合在地平坐标系下的精确投影点，用于统一正午与任意时段日行迹交点坐标。
    /// 【边界条件】：正午以正南/正北子午线为基准方位，非正午以赤道零点方位为基准。
    /// 【副作用说明】：纯函数。
    private func projectAnalemmaPoint(
        dayOfYear: Double,
        equationOfTimeMinutes: Double,
        solarDeclinationDeg: Double,
        configuration: AnalemmaConfiguration
    ) -> AnalemmaPoint {
        let referenceMeridianAzimuth: Double
        if abs(configuration.observationLocalMeanHour - 12.0) < 0.01 {
            referenceMeridianAzimuth = configuration.observerLatitudeDeg >= 0.0 ? 180.0 : 0.0
        } else {
            let meanSolarHourAngleDeg = AngleHelper.wrapMinus180To180(
                (configuration.observationLocalMeanHour - 12.0) * SolarOrbitalConstants.degreesPerHour
            )
            referenceMeridianAzimuth = horizontalSolarCoordinates(
                latitudeDeg: configuration.observerLatitudeDeg,
                declinationDeg: 0.0,
                hourAngleDeg: meanSolarHourAngleDeg
            ).azimuthDeg
        }
        let apparentHour = configuration.observationLocalMeanHour + equationOfTimeMinutes / 60.0
        let hourAngleDeg = AngleHelper.wrapMinus180To180((apparentHour - 12.0) * SolarOrbitalConstants.degreesPerHour)
        let (altitudeDeg, azimuthDeg) = horizontalSolarCoordinates(
            latitudeDeg: configuration.observerLatitudeDeg,
            declinationDeg: solarDeclinationDeg,
            hourAngleDeg: hourAngleDeg
        )
        let azimuthOffsetDeg = AngleHelper.wrapMinus180To180(azimuthDeg - referenceMeridianAzimuth)
        return AnalemmaPoint(
            dayOfYear: wrapDayOfYear(dayOfYear),
            equationOfTimeMinutes: equationOfTimeMinutes,
            solarDeclinationDeg: solarDeclinationDeg,
            azimuthOffsetDeg: azimuthOffsetDeg,
            altitudeDeg: altitudeDeg
        )
    }

    /// 【业务意图】：在均时差-太阳赤纬二维闭合多段线中精确求解非邻近边段的真实 8 字交叉腰点，并同步投影至地平地平方位/高度坐标。
    /// 【边界条件】：当高离心率或单一分量模式导致二维曲线无真实自交点时严格返回 `nil`，由调用方自动归类为单环椭圆。
    /// 【副作用说明】：纯函数。
    private func findAnalemmaSelfIntersection(
        points: [AnalemmaPoint],
        configuration: AnalemmaConfiguration
    ) -> AnalemmaPoint? {
        let count = points.count
        guard count >= 12 else { return nil }
        let minEdgeGap = max(3, count / 12)
        var bestCrossing: (day: Double, eot: Double, dec: Double, absDenom: Double)?

        for i in 0..<(count - minEdgeGap) {
            let p1 = points[i]
            let p2 = points[(i + 1) % count]
            let ax = p1.equationOfTimeMinutes
            let ay = p1.solarDeclinationDeg
            let rx = p2.equationOfTimeMinutes - ax
            let ry = p2.solarDeclinationDeg - ay

            for j in (i + minEdgeGap)..<count {
                let circGap = min(j - i, count - (j - i))
                guard circGap >= minEdgeGap else { continue }
                let p3 = points[j]
                let p4 = points[(j + 1) % count]
                let cx = p3.equationOfTimeMinutes
                let cy = p3.solarDeclinationDeg
                let sx = p4.equationOfTimeMinutes - cx
                let sy = p4.solarDeclinationDeg - cy

                let denom = rx * sy - ry * sx
                let absDenom = abs(denom)
                guard absDenom > 1e-9 else { continue }

                let qpx = cx - ax
                let qpy = cy - ay
                let t = (qpx * sy - qpy * sx) / denom
                let u = (qpx * ry - qpy * rx) / denom
                guard t >= -1e-6 && t <= 1.0 + 1e-6 && u >= -1e-6 && u <= 1.0 + 1e-6 else {
                    continue
                }

                let tClamped = min(1.0, max(0.0, t))
                let crossEoT = ax + tClamped * rx
                let crossDec = ay + tClamped * ry
                let dayDelta = p2.dayOfYear >= p1.dayOfYear
                    ? (p2.dayOfYear - p1.dayOfYear)
                    : (p2.dayOfYear + SolarOrbitalConstants.tropicalYearDays - p1.dayOfYear)
                let crossDay = p1.dayOfYear + tClamped * dayDelta

                if bestCrossing == nil || absDenom > (bestCrossing?.absDenom ?? 0.0) {
                    bestCrossing = (crossDay, crossEoT, crossDec, absDenom)
                }
            }
        }

        guard let best = bestCrossing else { return nil }
        return projectAnalemmaPoint(
            dayOfYear: best.day,
            equationOfTimeMinutes: best.eot,
            solarDeclinationDeg: best.dec,
            configuration: configuration
        )
    }

    /// 【业务意图】：将年内天数平滑卷绕至 `[1.0, 366.24219)` 范围。
    /// 【边界条件】：处理负值和多周跨年天数。
    /// 【副作用说明】：纯函数。
    private func wrapDayOfYear(_ rawDay: Double) -> Double {
        let mod = (rawDay - 1.0).truncatingRemainder(dividingBy: SolarOrbitalConstants.tropicalYearDays)
        let positive = mod >= 0.0 ? mod : mod + SolarOrbitalConstants.tropicalYearDays
        return 1.0 + positive
    }
}
