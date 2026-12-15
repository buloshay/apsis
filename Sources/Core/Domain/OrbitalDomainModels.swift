import Foundation

/// 【职责说明】：集中维护经 IAU 与 CODATA 校准的天体物理学与航天工程标准常数。
/// 【设计模式】：静态物理常数命名空间。
/// 【设计原则】：遵循单一职责原则(SRP)，消除魔数散落。
public enum AstronomicalConstants {
    /// 牛顿万有引力常数 $G$（单位：$\mathrm{m^3\cdot kg^{-1}\cdot s^{-2}}$）。
    public static let gravitationalConstant: Double = 6.674_30e-11
    /// 标准海平面重力加速度 $g_0$（用于齐奥尔科夫斯基火箭公式，单位：$\mathrm{m/s^2}$）。
    public static let standardGravityMetersPerSec2: Double = 9.806_65
    /// 天文单位长度 $1\ \mathrm{AU}$（IAU 2012 精确定义，单位：$\mathrm{m}$）。
    public static let astronomicalUnitMeters: Double = 149_597_870_700.0
    /// 真空光速 $c$（单位：$\mathrm{m/s}$）。
    public static let speedOfLightMetersPerSec: Double = 299_792_458.0
    /// 太阳标准引力参数 $\mu_\odot = GM_\odot$（单位：$\mathrm{m^3/s^2}$）。
    public static let solarGravitationalParameterMu: Double = 1.327_124_400_18e20
    /// 地球标准引力参数 $\mu_\oplus = GM_\oplus$（单位：$\mathrm{m^3/s^2}$）。
    public static let earthGravitationalParameterMu: Double = 3.986_004_418e14
    /// 月球标准引力参数 $\mu_{\mathrm{Moon}}$（单位：$\mathrm{m^3/s^2}$）。
    public static let moonGravitationalParameterMu: Double = 4.904_869_5e12
    /// 火星标准引力参数 $\mu_{\mathrm{Mars}}$（单位：$\mathrm{m^3/s^2}$）。
    public static let marsGravitationalParameterMu: Double = 4.282_837_2e13
    /// 金星标准引力参数 $\mu_{\mathrm{Venus}}$（单位：$\mathrm{m^3/s^2}$）。
    public static let venusGravitationalParameterMu: Double = 3.248_59e14
    /// 木星标准引力参数 $\mu_{\mathrm{Jupiter}}$（单位：$\mathrm{m^3/s^2}$）。
    public static let jupiterGravitationalParameterMu: Double = 1.266_865_34e17
    /// 地球赤道半径 $R_\oplus$（WGS-84，单位：$\mathrm{m}$）。
    public static let earthEquatorialRadiusMeters: Double = 6_378_137.0
    /// J2000.0 标准历元儒略日。
    public static let j2000JulianDate: Double = 2_451_545.0
    /// 标准儒略年秒数（365.25 天）。
    public static let julianYearSeconds: Double = 31_557_600.0
    /// 太阳总辐射常数（$1\ \mathrm{AU}$ 处，单位：$\mathrm{W/m^2}$）。
    public static let solarConstantWattsPerSqM: Double = 1_361.0
}

/// 【职责说明】：描述经典开普勒六根数及中心天体引力参数，并提供解析活力公式衍生遥测。
/// 【设计模式】：物理不可变值对象（Immutable Keplerian Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)，支持椭圆、近抛物与双曲线轨道表达。
public struct OrbitalElements: Sendable, Codable, Equatable, Hashable {
    /// 半长轴 $a$（椭圆为正，双曲线为负，单位：$\mathrm{m}$）。
    public var semiMajorAxisMeters: Double
    /// 轨道离心率 $e \ge 0$（0 为正圆，0~1 为椭圆，>1 为双曲线）。
    public var eccentricity: Double
    /// 轨道倾角 $i$（单位：弧度）。
    public var inclinationRad: Double
    /// 升交点赤经 $\Omega$（单位：弧度）。
    public var longitudeOfAscendingNodeRad: Double
    /// 近拱点幅角 $\omega$（单位：弧度）。
    public var argumentOfPeriapsisRad: Double
    /// 历元平近点角 $M_0$（单位：弧度）。
    public var meanAnomalyAtEpochRad: Double
    /// 参考历元儒略日。
    public var epochJulianDate: Double
    /// 中心天体标准引力参数 $\mu = GM$（单位：$\mathrm{m^3/s^2}$）。
    public var gravitationalParameterMu: Double

    /// 【业务意图】：构造经典开普勒轨道根数集合。
    /// 【边界条件】：强制将离心率钳制为非负，并对倾角及角度执行标准范围规范化。
    /// 【副作用说明】：无。
    public init(
        semiMajorAxisMeters: Double,
        eccentricity: Double,
        inclinationRad: Double,
        longitudeOfAscendingNodeRad: Double,
        argumentOfPeriapsisRad: Double,
        meanAnomalyAtEpochRad: Double,
        epochJulianDate: Double = AstronomicalConstants.j2000JulianDate,
        gravitationalParameterMu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) {
        self.semiMajorAxisMeters = semiMajorAxisMeters
        self.eccentricity = max(0.0, eccentricity)
        self.inclinationRad = min(Double.pi, max(0.0, inclinationRad))
        self.longitudeOfAscendingNodeRad = AngleHelper.wrapZeroToTwoPi(longitudeOfAscendingNodeRad)
        self.argumentOfPeriapsisRad = AngleHelper.wrapZeroToTwoPi(argumentOfPeriapsisRad)
        self.meanAnomalyAtEpochRad = AngleHelper.wrapZeroToTwoPi(meanAnomalyAtEpochRad)
        self.epochJulianDate = epochJulianDate
        self.gravitationalParameterMu = max(1.0, gravitationalParameterMu)
    }

    /// 判定轨道是否为束缚闭合椭圆（$e < 1$ 且 $a > 0$）。
    public var isBoundElliptical: Bool {
        eccentricity < 1.0 - 1e-9 && semiMajorAxisMeters > 0.0
    }

    /// 判定轨道是否为双曲线逃逸轨。
    public var isHyperbolic: Bool {
        eccentricity > 1.0 + 1e-9 && semiMajorAxisMeters < 0.0
    }

    /// 半通径 $p = a(1 - e^2)$（单位：$\mathrm{m}$）。
    public var semiLatusRectumMeters: Double {
        semiMajorAxisMeters * (1.0 - eccentricity * eccentricity)
    }

    /// 近拱点地心/质心距 $r_p = a(1 - e)$（单位：$\mathrm{m}$）。
    public var periapsisRadiusMeters: Double {
        semiMajorAxisMeters * (1.0 - eccentricity)
    }

    /// 远拱点距离 $r_a = a(1 + e)$；双曲线非闭合轨道返回 `nil`。
    public var apoapsisRadiusMeters: Double? {
        guard isBoundElliptical else { return nil }
        return semiMajorAxisMeters * (1.0 + eccentricity)
    }

    /// 轨道比机械能 $\varepsilon = -\mu / (2a)$（单位：$\mathrm{J/kg}$）。
    public var specificOrbitalEnergy: Double {
        guard abs(semiMajorAxisMeters) > 1e-6 else { return 0.0 }
        return -gravitationalParameterMu / (2.0 * semiMajorAxisMeters)
    }

    /// 比角动量模长 $h = \sqrt{\mu p}$（单位：$\mathrm{m^2/s}$）。
    public var specificAngularMomentumMagnitude: Double {
        sqrt(max(0.0, gravitationalParameterMu * semiLatusRectumMeters))
    }

    /// 开普勒第三定律闭合轨道周期 $T = 2\pi\sqrt{a^3 / \mu}$（单位：$\mathrm{s}$）；非闭合轨返回 `nil`。
    public var orbitalPeriodSeconds: Double? {
        guard isBoundElliptical else { return nil }
        return 2.0 * Double.pi * sqrt(pow(semiMajorAxisMeters, 3.0) / gravitationalParameterMu)
    }

    /// 平均角速度 $n = \sqrt{\mu / a^3}$（单位：$\mathrm{rad/s}$）。
    public var meanMotionRadPerSec: Double? {
        guard isBoundElliptical else { return nil }
        return sqrt(gravitationalParameterMu / pow(semiMajorAxisMeters, 3.0))
    }

    /// 【业务意图】：利用活力公式 $v = \sqrt{\mu(2/r - 1/a)}$ 计算指定半径处的瞬时轨道速度。
    /// 【边界条件】：半径或根号内为非正时安全返回 `0.0`。
    /// 【副作用说明】：无。
    public func visVivaSpeed(atRadiusMeters radius: Double) -> Double {
        guard radius > 1e-3 else { return 0.0 }
        let inside = gravitationalParameterMu * (2.0 / radius - 1.0 / semiMajorAxisMeters)
        return sqrt(max(0.0, inside))
    }

    /// 计算近拱点处瞬时速度与当地圆轨速度之比。
    public var periapsisSpeedMetersPerSec: Double {
        visVivaSpeed(atRadiusMeters: periapsisRadiusMeters)
    }

    /// 计算远拱点处瞬时速度（双曲线轨道返回无穷远余速 $v_\infty$）。
    public var apoapsisOrExcessSpeedMetersPerSec: Double {
        if let ra = apoapsisRadiusMeters {
            return visVivaSpeed(atRadiusMeters: ra)
        }
        return sqrt(max(0.0, -gravitationalParameterMu / semiMajorAxisMeters))
    }

    /// 【业务意图】：生成从近焦点平面 (PQW) 到惯性系 (IJK) 的正交旋转矩阵。
    /// 【边界条件】：全部角元素均为弧度。
    /// 【副作用说明】：无。
    public var perifocalToInertialMatrix: Matrix3x3 {
        Matrix3x3.perifocalToInertial(
            raanRad: longitudeOfAscendingNodeRad,
            inclinationRad: inclinationRad,
            argPeriapsisRad: argumentOfPeriapsisRad
        )
    }
}

/// 【职责说明】：描述天体或航天器在惯性直角坐标系下的瞬时位置与速度状态矢量。
/// 【设计模式】：不可变力学状态载体。
/// 【设计原则】：遵循单一职责原则(SRP)与数值积分无状态传递规范。
public struct OrbitalStateVector: Sendable, Codable, Equatable, Hashable {
    /// 惯性系位置矢量 $\mathbf{r}$（单位：$\mathrm{m}$）。
    public var positionMeters: Vector3D
    /// 惯性系速度矢量 $\mathbf{v}$（单位：$\mathrm{m/s}$）。
    public var velocityMetersPerSecond: Vector3D
    /// 状态对应历元儒略日。
    public var epochJulianDate: Double
    /// 中心天体引力参数 $\mu$（单位：$\mathrm{m^3/s^2}$）。
    public var gravitationalParameterMu: Double

    /// 【业务意图】：构造三维轨道状态矢量。
    /// 【边界条件】：$\mu$ 至少钳制为正数。
    /// 【副作用说明】：无。
    public init(
        positionMeters: Vector3D,
        velocityMetersPerSecond: Vector3D,
        epochJulianDate: Double = AstronomicalConstants.j2000JulianDate,
        gravitationalParameterMu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) {
        self.positionMeters = positionMeters
        self.velocityMetersPerSecond = velocityMetersPerSecond
        self.epochJulianDate = epochJulianDate
        self.gravitationalParameterMu = max(1.0, gravitationalParameterMu)
    }

    /// 瞬时质心距离 $r = \|\mathbf{r}\|$（单位：$\mathrm{m}$）。
    public var radiusMeters: Double {
        positionMeters.magnitude
    }

    /// 瞬时速率 $v = \|\mathbf{v}\|$（单位：$\mathrm{m/s}$）。
    public var speedMetersPerSecond: Double {
        velocityMetersPerSecond.magnitude
    }

    /// 比角动量矢量 $\mathbf{h} = \mathbf{r} \times \mathbf{v}$（单位：$\mathrm{m^2/s}$）。
    public var specificAngularMomentumVector: Vector3D {
        positionMeters.cross(velocityMetersPerSecond)
    }

    /// 拉普拉斯-龙格-楞次离心率矢量 $\mathbf{e} = \frac{\mathbf{v} \times \mathbf{h}}{\mu} - \frac{\mathbf{r}}{r}$。
    public var eccentricityVector: Vector3D {
        let r = radiusMeters
        guard r > 1e-3 else { return .zero }
        let h = specificAngularMomentumVector
        return velocityMetersPerSecond.cross(h) / gravitationalParameterMu - positionMeters / r
    }

    /// 比机械能 $\varepsilon = \frac{v^2}{2} - \frac{\mu}{r}$（单位：$\mathrm{J/kg}$）。
    public var specificEnergy: Double {
        let r = max(1e-3, radiusMeters)
        return 0.5 * velocityMetersPerSecond.magnitudeSquared - gravitationalParameterMu / r
    }

    /// 飞行路径角 $\gamma$（速度矢量与当地水平面夹角，单位：弧度）。
    public var flightPathAngleRad: Double {
        let hMag = specificAngularMomentumVector.magnitude
        let rvDot = positionMeters.dot(velocityMetersPerSecond)
        guard hMag > 1e-6 || abs(rvDot) > 1e-6 else { return 0.0 }
        return atan2(rvDot, hMag)
    }
}

/// 【职责说明】：区分太阳系与近地轨道天体的物理分类。
/// 【设计模式】：强类型分类枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum OrbitalBodyCategory: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 恒星中心天体。
    case star
    /// 类地岩石行星。
    case terrestrialPlanet
    /// 气态巨行星。
    case gasGiant
    /// 天然卫星。
    case naturalSatellite
    /// 人造航天器与空间站。
    case spacecraft
}

/// 【职责说明】：刻画单个天体或典型轨道目标的真实质量、几何半径、自转与标称轨道参数。
/// 【设计模式】：领域实体值对象（Domain Entity Value Type）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalBody: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 唯一字符串标识（如 `"earth"`, `"iss"`）。
    public let id: String
    /// 纯英文标准天体或航天器名称。
    public let name: String
    /// 天文编号或工程代号。
    public let designation: String
    /// 天体类别。
    public let category: OrbitalBodyCategory
    /// 绕转主天体编号（太阳为 `nil`）。
    public let parentBodyID: String?
    /// 物理质量（单位：$\mathrm{kg}$）。
    public let massKg: Double
    /// 平均赤道物理半径（单位：$\mathrm{m}$）。
    public let equatorialRadiusMeters: Double
    /// 自身标准引力参数 $\mu = GM$（单位：$\mathrm{m^3/s^2}$）。
    public let gravitationalParameterMu: Double
    /// 自转轴倾角（单位：度）。
    public let axialTiltDeg: Double
    /// 恒星自转周期（单位：秒；逆行自转为负）。
    public let rotationPeriodSeconds: Double
    /// 绕主天体的标称开普勒轨道根数。
    public let nominalElements: OrbitalElements
    /// 用于工作台轨道渲染的十六进制标色。
    public let accentHexColor: String
    /// 面向英语学习者的简要物理特征描述。
    public let summary: String

    /// 【业务意图】：构造天体或航天器实体记录。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        name: String,
        designation: String,
        category: OrbitalBodyCategory,
        parentBodyID: String?,
        massKg: Double,
        equatorialRadiusMeters: Double,
        gravitationalParameterMu: Double,
        axialTiltDeg: Double,
        rotationPeriodSeconds: Double,
        nominalElements: OrbitalElements,
        accentHexColor: String,
        summary: String
    ) {
        self.id = id
        self.name = name
        self.designation = designation
        self.category = category
        self.parentBodyID = parentBodyID
        self.massKg = massKg
        self.equatorialRadiusMeters = equatorialRadiusMeters
        self.gravitationalParameterMu = gravitationalParameterMu
        self.axialTiltDeg = axialTiltDeg
        self.rotationPeriodSeconds = rotationPeriodSeconds
        self.nominalElements = nominalElements
        self.accentHexColor = accentHexColor
        self.summary = summary
    }

    /// 表面重力加速度 $g_{\mathrm{surface}} = \mu / R^2$（单位：$\mathrm{m/s^2}$）。
    public var surfaceGravityMetersPerSec2: Double {
        guard equatorialRadiusMeters > 1.0 else { return 0.0 }
        return gravitationalParameterMu / (equatorialRadiusMeters * equatorialRadiusMeters)
    }

    /// 表面逃逸速度 $v_{\mathrm{esc}} = \sqrt{2\mu / R}$（单位：$\mathrm{m/s}$）。
    public var surfaceEscapeVelocityMetersPerSec: Double {
        guard equatorialRadiusMeters > 1.0 else { return 0.0 }
        return sqrt(2.0 * gravitationalParameterMu / equatorialRadiusMeters)
    }
}

/// 【职责说明】：内置经 NASA/JPL 校准的九大典型天体与人造航天器参考目录（太阳、地球、月球、火星、金星、木星、ISS、GPS、GEO）。
/// 【设计模式】：静态目录仓储（Embedded Reference Catalog）。
/// 【设计原则】：遵循单一职责原则(SRP)与离线零依赖原则。
public enum OrbitalBodyCatalog {
    /// 太阳（太阳系质心参考）。
    public static let sun = OrbitalBody(
        id: "sun",
        name: "Sun",
        designation: "Sol (G2V)",
        category: .star,
        parentBodyID: nil,
        massKg: 1.988_47e30,
        equatorialRadiusMeters: 696_340_000.0,
        gravitationalParameterMu: AstronomicalConstants.solarGravitationalParameterMu,
        axialTiltDeg: 7.25,
        rotationPeriodSeconds: 2_192_832.0,
        nominalElements: OrbitalElements(
            semiMajorAxisMeters: 1.0,
            eccentricity: 0.0,
            inclinationRad: 0.0,
            longitudeOfAscendingNodeRad: 0.0,
            argumentOfPeriapsisRad: 0.0,
            meanAnomalyAtEpochRad: 0.0,
            gravitationalParameterMu: AstronomicalConstants.solarGravitationalParameterMu
        ),
        accentHexColor: "#F4B852",
        summary: "G-type main-sequence star holding 99.86% of the Solar System's mass and anchoring heliocentric transfers."
    )

    /// 地球（J2000 日心轨道根数）。
    public static let earth = OrbitalBody(
        id: "earth",
        name: "Earth",
        designation: "Sol III",
        category: .terrestrialPlanet,
        parentBodyID: "sun",
        massKg: 5.972_19e24,
        equatorialRadiusMeters: AstronomicalConstants.earthEquatorialRadiusMeters,
        gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu,
        axialTiltDeg: 23.439_291,
        rotationPeriodSeconds: 86_164.090_5,
        nominalElements: OrbitalElements(
            semiMajorAxisMeters: 1.000_001_018 * AstronomicalConstants.astronomicalUnitMeters,
            eccentricity: 0.016_708_6,
            inclinationRad: AngleHelper.degreesToRadians(0.000_05),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(348.739_36),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(114.207_83),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(357.517_16),
            gravitationalParameterMu: AstronomicalConstants.solarGravitationalParameterMu
        ),
        accentHexColor: "#4BD8F0",
        summary: "Terrestrial reference planet at 1.00 AU whose 23.44° axial obliquity drives seasonal insolation swings."
    )

    /// 月球（地心轨道根数）。
    public static let moon = OrbitalBody(
        id: "moon",
        name: "Moon",
        designation: "Luna (Earth I)",
        category: .naturalSatellite,
        parentBodyID: "earth",
        massKg: 7.342e22,
        equatorialRadiusMeters: 1_737_400.0,
        gravitationalParameterMu: AstronomicalConstants.moonGravitationalParameterMu,
        axialTiltDeg: 6.687,
        rotationPeriodSeconds: 2_360_591.5,
        nominalElements: OrbitalElements(
            semiMajorAxisMeters: 384_400_000.0,
            eccentricity: 0.054_9,
            inclinationRad: AngleHelper.degreesToRadians(5.145),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(125.08),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(318.15),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(135.27),
            gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu
        ),
        accentHexColor: "#D7CEBC",
        summary: "Tidally locked natural satellite inclined 5.145° to the ecliptic, generating Earth's tidal bulges and nodal eclipse seasons."
    )

    /// 火星（J2000 日心轨道根数）。
    public static let mars = OrbitalBody(
        id: "mars",
        name: "Mars",
        designation: "Sol IV",
        category: .terrestrialPlanet,
        parentBodyID: "sun",
        massKg: 6.417_1e23,
        equatorialRadiusMeters: 3_396_200.0,
        gravitationalParameterMu: AstronomicalConstants.marsGravitationalParameterMu,
        axialTiltDeg: 25.19,
        rotationPeriodSeconds: 88_642.663,
        nominalElements: OrbitalElements(
            semiMajorAxisMeters: 1.523_679 * AstronomicalConstants.astronomicalUnitMeters,
            eccentricity: 0.093_4,
            inclinationRad: AngleHelper.degreesToRadians(1.850),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(49.558),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(286.502),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(19.373),
            gravitationalParameterMu: AstronomicalConstants.solarGravitationalParameterMu
        ),
        accentHexColor: "#F76E6E",
        summary: "Eccentric outer neighbor at 1.524 AU serving as the primary benchmark target for Hohmann interplanetary transfers."
    )

    /// 金星（J2000 日心轨道根数）。
    public static let venus = OrbitalBody(
        id: "venus",
        name: "Venus",
        designation: "Sol II",
        category: .terrestrialPlanet,
        parentBodyID: "sun",
        massKg: 4.867_5e24,
        equatorialRadiusMeters: 6_051_800.0,
        gravitationalParameterMu: AstronomicalConstants.venusGravitationalParameterMu,
        axialTiltDeg: 177.36,
        rotationPeriodSeconds: -20_997_360.0,
        nominalElements: OrbitalElements(
            semiMajorAxisMeters: 0.723_332 * AstronomicalConstants.astronomicalUnitMeters,
            eccentricity: 0.006_772,
            inclinationRad: AngleHelper.degreesToRadians(3.394_58),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(76.680),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(54.884),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(50.115),
            gravitationalParameterMu: AstronomicalConstants.solarGravitationalParameterMu
        ),
        accentHexColor: "#F4D084",
        summary: "Nearly circular inner planet at 0.723 AU exhibiting extreme retrograde rotation and bright morning/evening elongations."
    )

    /// 木星（J2000 日心轨道根数）。
    public static let jupiter = OrbitalBody(
        id: "jupiter",
        name: "Jupiter",
        designation: "Sol V",
        category: .gasGiant,
        parentBodyID: "sun",
        massKg: 1.898_2e27,
        equatorialRadiusMeters: 71_492_000.0,
        gravitationalParameterMu: AstronomicalConstants.jupiterGravitationalParameterMu,
        axialTiltDeg: 3.13,
        rotationPeriodSeconds: 35_730.0,
        nominalElements: OrbitalElements(
            semiMajorAxisMeters: 5.204_4 * AstronomicalConstants.astronomicalUnitMeters,
            eccentricity: 0.048_9,
            inclinationRad: AngleHelper.degreesToRadians(1.303),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(100.464),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(273.867),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(20.020),
            gravitationalParameterMu: AstronomicalConstants.solarGravitationalParameterMu
        ),
        accentHexColor: "#E09A6C",
        summary: "Dominant gas giant at 5.20 AU enabling high-gain Oberth gravity assists for outer Solar System missions."
    )

    /// 国际空间站（近地低轨参考）。
    public static let iss = OrbitalBody(
        id: "iss",
        name: "International Space Station",
        designation: "ISS (Zarya)",
        category: .spacecraft,
        parentBodyID: "earth",
        massKg: 420_000.0,
        equatorialRadiusMeters: 54.0,
        gravitationalParameterMu: 0.000_028,
        axialTiltDeg: 0.0,
        rotationPeriodSeconds: 5_560.0,
        nominalElements: OrbitalElements(
            semiMajorAxisMeters: AstronomicalConstants.earthEquatorialRadiusMeters + 420_000.0,
            eccentricity: 0.000_6,
            inclinationRad: AngleHelper.degreesToRadians(51.64),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(42.0),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(115.0),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(0.0),
            gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu
        ),
        accentHexColor: "#3CD39A",
        summary: "Low-Earth orbit research outpost at ~420 km altitude, completing one revolution every 92.9 minutes at 7.66 km/s."
    )

    /// GPS Block III 中圆导航卫星（12 恒星小时半同步轨道）。
    public static let gps = OrbitalBody(
        id: "gps",
        name: "GPS Block III Navstar",
        designation: "MEO Constellation",
        category: .spacecraft,
        parentBodyID: "earth",
        massKg: 2_161.0,
        equatorialRadiusMeters: 3.0,
        gravitationalParameterMu: 1.4e-7,
        axialTiltDeg: 0.0,
        rotationPeriodSeconds: 43_082.0,
        nominalElements: OrbitalElements(
            semiMajorAxisMeters: 26_560_000.0,
            eccentricity: 0.005,
            inclinationRad: AngleHelper.degreesToRadians(55.0),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(95.0),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(35.0),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(25.0),
            gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu
        ),
        accentHexColor: "#A78BFA",
        summary: "Medium-Earth orbit navigation spacecraft at 20,180 km altitude with a 11h 58m period and relativistic clock corrections."
    )

    /// 地球同步静止通信卫星（GEO 24h 恒星日轨道）。
    public static let geostationary = OrbitalBody(
        id: "geostationary",
        name: "Geostationary Relay",
        designation: "GEO Belt (42,164 km)",
        category: .spacecraft,
        parentBodyID: "earth",
        massKg: 3_500.0,
        equatorialRadiusMeters: 6.0,
        gravitationalParameterMu: 2.3e-7,
        axialTiltDeg: 0.0,
        rotationPeriodSeconds: 86_164.090_5,
        nominalElements: OrbitalElements(
            semiMajorAxisMeters: 42_164_169.0,
            eccentricity: 0.000_2,
            inclinationRad: AngleHelper.degreesToRadians(0.05),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(0.0),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(0.0),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(60.0),
            gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu
        ),
        accentHexColor: "#75B9FF",
        summary: "Equatorial circular orbit at 35,786 km altitude matching Earth's sidereal rotation period to hover stationary over longitude."
    )

    /// 全部预置天体与航天器列表。
    public static let allBodies: [OrbitalBody] = [
        sun, earth, moon, mars, venus, jupiter, iss, gps, geostationary
    ]

    /// 【业务意图】：按唯一标识检索内置天体，未命中时返回 `nil`。
    /// 【边界条件】：区分大小写匹配或规范化小写匹配。
    /// 【副作用说明】：纯字典/线性查找。
    public static func body(id: String) -> OrbitalBody? {
        let key = id.lowercased()
        return allBodies.first { $0.id.lowercased() == key }
    }
}

/// 【职责说明】：描述轨道时间线上单个可编辑的脉冲变轨节点（RTN 局部轨道坐标系）。
/// 【设计模式】：领域值对象（Maneuver Node Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ManeuverBurnNode: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 机动节点唯一标识。
    public let id: UUID
    /// 英文可读节点名称（如 `"Perigee Kick"`, `"Circularization Burn"`）。
    public var label: String
    /// 相对任务零时刻的触发时间（单位：$\mathrm{s}$）。
    public var triggerEpochSeconds: Double
    /// 沿切向速度方向的 $\Delta v_{\mathrm{prograde}}$（单位：$\mathrm{m/s}$）。
    public var deltaVProgradeMetersPerSec: Double
    /// 垂直轨道面的法向 $\Delta v_{\mathrm{normal}}$（用于改倾角，单位：$\mathrm{m/s}$）。
    public var deltaVNormalMetersPerSec: Double
    /// 径向向外 $\Delta v_{\mathrm{radial}}$（单位：$\mathrm{m/s}$）。
    public var deltaVRadialMetersPerSec: Double
    /// 等效燃烧持续时长（`0` 代表瞬时冲量近似，单位：$\mathrm{s}$）。
    public var burnDurationSeconds: Double
    /// 是否启用该节点参与仿真积分。
    public var isEnabled: Bool

    /// 【业务意图】：构建轨道机动节点。
    /// 【边界条件】：触发时刻与燃烧时长钳制为非负。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        label: String,
        triggerEpochSeconds: Double,
        deltaVProgradeMetersPerSec: Double = 0.0,
        deltaVNormalMetersPerSec: Double = 0.0,
        deltaVRadialMetersPerSec: Double = 0.0,
        burnDurationSeconds: Double = 0.0,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.label = label
        self.triggerEpochSeconds = max(0.0, triggerEpochSeconds)
        self.deltaVProgradeMetersPerSec = deltaVProgradeMetersPerSec
        self.deltaVNormalMetersPerSec = deltaVNormalMetersPerSec
        self.deltaVRadialMetersPerSec = deltaVRadialMetersPerSec
        self.burnDurationSeconds = max(0.0, burnDurationSeconds)
        self.isEnabled = isEnabled
    }

    /// 局部轨道坐标矢量 `(radial, prograde, normal)`。
    public var deltaVVectorRTN: Vector3D {
        Vector3D(
            x: deltaVRadialMetersPerSec,
            y: deltaVProgradeMetersPerSec,
            z: deltaVNormalMetersPerSec
        )
    }

    /// 节点总消耗 $\Delta v = \sqrt{\Delta v_r^2 + \Delta v_t^2 + \Delta v_n^2}$（单位：$\mathrm{m/s}$）。
    public var totalDeltaVMetersPerSec: Double {
        isEnabled ? deltaVVectorRTN.magnitude : 0.0
    }
}

/// 【职责说明】：标识可选的数值积分与轨道传播算法策略。
/// 【设计模式】：策略枚举标识（Strategy Identifier）。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum OrbitalIntegratorKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 经典开普勒方程牛顿解析传播（仅在无持续推力时精确守恒）。
    case keplerAnalytic
    /// 速度 Verlet 二阶辛积分。
    case velocityVerlet
    /// 四阶经典龙格-库塔积分。
    case rk4
    /// 四阶吉田辛几何保面积积分（长时能量与角动量漂移极低）。
    case yoshidaSymplectic4

    /// 面向 UI 与课程的纯英文算法名称。
    public var displayTitle: String {
        switch self {
        case .keplerAnalytic: return "Kepler Analytic"
        case .velocityVerlet: return "Velocity Verlet"
        case .rk4: return "Runge-Kutta 4"
        case .yoshidaSymplectic4: return "Yoshida Symplectic 4"
        }
    }
}

/// 【职责说明】：描述单级运载火箭或上面级推进系统的物理质量与比冲参数，用于齐奥尔科夫斯基方程预算。
/// 【设计模式】：值对象计算模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RocketStageSpec: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 级段唯一标识。
    public let id: UUID
    /// 英文级段名称（如 `"Booster Stage 1"`）。
    public var stageName: String
    /// 结构干重（不含有效载荷与本级推进剂，单位：$\mathrm{kg}$）。
    public var dryMassKg: Double
    /// 可用推进剂质量（单位：$\mathrm{kg}$）。
    public var propellantMassKg: Double
    /// 真空比冲 $I_{\mathrm{sp}}$（单位：$\mathrm{s}$）。
    public var specificImpulseSeconds: Double
    /// 最大真空推力（单位：$\mathrm{N}$）。
    public var thrustNewtons: Double

    /// 【业务意图】：构建火箭级段规格。
    /// 【边界条件】：所有质量、比冲与推力钳制至正安全范围。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        stageName: String,
        dryMassKg: Double,
        propellantMassKg: Double,
        specificImpulseSeconds: Double,
        thrustNewtons: Double
    ) {
        self.id = id
        self.stageName = stageName
        self.dryMassKg = max(1.0, dryMassKg)
        self.propellantMassKg = max(0.0, propellantMassKg)
        self.specificImpulseSeconds = max(10.0, specificImpulseSeconds)
        self.thrustNewtons = max(0.0, thrustNewtons)
    }

    /// 有效排气速度 $v_e = I_{\mathrm{sp}} \cdot g_0$（单位：$\mathrm{m/s}$）。
    public var effectiveExhaustVelocityMetersPerSec: Double {
        specificImpulseSeconds * AstronomicalConstants.standardGravityMetersPerSec2
    }

    /// 【业务意图】：计算该级搭载指定上部总质量时的齐奥尔科夫斯基 $\Delta v$ 增量。
    /// 【边界条件】：`upperStackMassKg` 必须非负。
    /// 【副作用说明】：无。
    public func stageDeltaV(upperStackMassKg: Double) -> Double {
        let upper = max(0.0, upperStackMassKg)
        let finalMass = dryMassKg + upper
        let initialMass = finalMass + propellantMassKg
        guard finalMass > 0.0, initialMass > finalMass else { return 0.0 }
        return effectiveExhaustVelocityMetersPerSec * log(initialMass / finalMass)
    }

    /// 【业务意图】：计算给定上部载荷质量下的起飞推重比（相对于海平面重力）。
    /// 【边界条件】：总质量必须为正。
    /// 【副作用说明】：无。
    public func initialThrustToWeight(upperStackMassKg: Double) -> Double {
        let totalMass = dryMassKg + propellantMassKg + max(0.0, upperStackMassKg)
        guard totalMass > 0.0 else { return 0.0 }
        return thrustNewtons / (totalMass * AstronomicalConstants.standardGravityMetersPerSec2)
    }
}

/// 【职责说明】：汇总多级运载火箭的有效载荷、分级推进剂预算及重力/气动损耗余量。
/// 【设计模式】：组合值对象（Composite Budget Model）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RocketMissionBudget: Sendable, Codable, Equatable, Hashable {
    /// 有效载荷质量（单位：$\mathrm{kg}$）。
    public var payloadMassKg: Double
    /// 从下面级到上面级排列的火箭分级列表（索引 0 最先点火并抛离）。
    public var stages: [RocketStageSpec]
    /// 重力与姿态机动储备损耗比例（0.0 ~ 0.35）。
    public var gravityLossReserveFraction: Double

    /// 【业务意图】：初始化火箭多级任务预算。
    /// 【边界条件】：储备损耗比例钳制在 `[0.0, 0.5]`。
    /// 【副作用说明】：无。
    public init(
        payloadMassKg: Double,
        stages: [RocketStageSpec],
        gravityLossReserveFraction: Double = 0.12
    ) {
        self.payloadMassKg = max(0.0, payloadMassKg)
        self.stages = stages
        self.gravityLossReserveFraction = min(0.5, max(0.0, gravityLossReserveFraction))
    }

    /// 运载器起飞全重（GLOM，单位：$\mathrm{kg}$）。
    public var grossLiftOffMassKg: Double {
        payloadMassKg + stages.reduce(0.0) { $0 + $1.dryMassKg + $1.propellantMassKg }
    }

    /// 全箭理想总速度增量 $\sum \Delta v_i$（单位：$\mathrm{m/s}$）。
    public var idealTotalDeltaVMetersPerSec: Double {
        var upperMass = payloadMassKg
        var totalDeltaV = 0.0
        for stage in stages.reversed() {
            totalDeltaV += stage.stageDeltaV(upperStackMassKg: upperMass)
            upperMass += stage.dryMassKg + stage.propellantMassKg
        }
        return totalDeltaV
    }

    /// 扣除重力与大气储备后的可用轨道机动 $\Delta v$ 预算（单位：$\mathrm{m/s}$）。
    public var usableDeltaVMetersPerSec: Double {
        idealTotalDeltaVMetersPerSec * (1.0 - gravityLossReserveFraction)
    }

    /// 载荷比（Payload Fraction = 载荷质量 / 起飞全重）。
    public var payloadMassFraction: Double {
        let glom = grossLiftOffMassKg
        return glom > 0.0 ? payloadMassKg / glom : 0.0
    }
}

/// 【职责说明】：完整描述一次轨道力学实验任务档案（中心天体、初始轨道、机动列表、仿真时长与火箭预算）。
/// 【设计模式】：聚合根值对象（Mission Aggregate Value Type）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MissionProfile: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 任务唯一标识。
    public let id: UUID
    /// 任务英文名称。
    public var name: String
    /// 中心引力天体编号（映射 `OrbitalBodyCatalog`）。
    public var centralBodyID: String
    /// 航天器名称。
    public var spacecraftName: String
    /// 初始开普勒轨道根数。
    public var initialElements: OrbitalElements
    /// 按触发时间排序的脉冲变轨节点序列。
    public var burnNodes: [ManeuverBurnNode]
    /// 总积分传播时间跨度（单位：$\mathrm{s}$）。
    public var simulationDurationSeconds: Double
    /// 选用的轨道数值积分策略。
    public var integratorKind: OrbitalIntegratorKind
    /// 关联的运载火箭质量与 $\Delta v$ 预算配置。
    public var rocketBudget: RocketMissionBudget

    /// 【业务意图】：构建轨道仿真任务档案。
    /// 【边界条件】：仿真时长钳制为正数。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        name: String,
        centralBodyID: String,
        spacecraftName: String,
        initialElements: OrbitalElements,
        burnNodes: [ManeuverBurnNode] = [],
        simulationDurationSeconds: Double,
        integratorKind: OrbitalIntegratorKind = .yoshidaSymplectic4,
        rocketBudget: RocketMissionBudget
    ) {
        self.id = id
        self.name = name
        self.centralBodyID = centralBodyID
        self.spacecraftName = spacecraftName
        self.initialElements = initialElements
        self.burnNodes = burnNodes.sorted { $0.triggerEpochSeconds < $1.triggerEpochSeconds }
        self.simulationDurationSeconds = max(1.0, simulationDurationSeconds)
        self.integratorKind = integratorKind
        self.rocketBudget = rocketBudget
    }

    /// 任务所有启用变轨节点消耗的 $\Delta v$ 总和。
    public var plannedTotalDeltaVMetersPerSec: Double {
        burnNodes.reduce(0.0) { $0 + $1.totalDeltaVMetersPerSec }
    }
}

/// 【职责说明】：记录轨道积分轨迹上的单个离散时间采样点及物理不变量诊断值。
/// 【设计模式】：时间序列采样点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalTrajectorySample: Sendable, Codable, Equatable, Hashable {
    /// 自任务开始经过的秒数。
    public let elapsedSeconds: Double
    /// 惯性系三维位置（单位：$\mathrm{m}$）。
    public let positionMeters: Vector3D
    /// 惯性系三维速度（单位：$\mathrm{m/s}$）。
    public let velocityMetersPerSecond: Vector3D
    /// 瞬时真近点角 $\nu$（单位：弧度）。
    public let trueAnomalyRad: Double
    /// 瞬时比机械能 $\varepsilon$（单位：$\mathrm{J/kg}$）。
    public let specificEnergy: Double
    /// 瞬时比角动量模长 $h$（单位：$\mathrm{m^2/s}$）。
    public let angularMomentumMagnitude: Double
    /// 相对中心天体平均表面的高度（单位：$\mathrm{m}$）。
    public let altitudeMeters: Double

    /// 【业务意图】：初始化轨迹采样点。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        elapsedSeconds: Double,
        positionMeters: Vector3D,
        velocityMetersPerSecond: Vector3D,
        trueAnomalyRad: Double,
        specificEnergy: Double,
        angularMomentumMagnitude: Double,
        altitudeMeters: Double
    ) {
        self.elapsedSeconds = elapsedSeconds
        self.positionMeters = positionMeters
        self.velocityMetersPerSecond = velocityMetersPerSecond
        self.trueAnomalyRad = trueAnomalyRad
        self.specificEnergy = specificEnergy
        self.angularMomentumMagnitude = angularMomentumMagnitude
        self.altitudeMeters = altitudeMeters
    }
}

/// 【职责说明】：封装轨道工作台实时遥测面板与不变量漂移监视所需的结构化快照明细。
/// 【设计模式】：遥测视图数据传输对象（Telemetry Readout DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯数据传值设计。
public struct OrbitalTelemetrySnapshot: Sendable, Codable, Equatable {
    /// 当前时间游标时刻（单位：$\mathrm{s}$）。
    public let elapsedSeconds: Double
    /// 相对中心天体表面高度（单位：$\mathrm{m}$）。
    public let altitudeMeters: Double
    /// 当前瞬时轨道速率（单位：$\mathrm{m/s}$）。
    public let speedMetersPerSecond: Double
    /// 远拱点海拔高度（非闭合逃逸轨为 `nil`，单位：$\mathrm{m}$）。
    public let apoapsisAltitudeMeters: Double?
    /// 近拱点海拔高度（单位：$\mathrm{m}$）。
    public let periapsisAltitudeMeters: Double
    /// 瞬时离心率。
    public let eccentricity: Double
    /// 瞬时开普勒周期（非闭合轨为 `nil`，单位：$\mathrm{s}$）。
    public let orbitalPeriodSeconds: Double?
    /// 瞬时比机械能（单位：$\mathrm{J/kg}$）。
    public let specificEnergy: Double
    /// 相对于初始无机动能量的相对漂移率（`|\Delta \varepsilon / \varepsilon_0|`）。
    public let energyDriftRelative: Double
    /// 相对于初始角动量的相对漂移率（`|\Delta h / h_0|`）。
    public let angularMomentumDriftRelative: Double
    /// 累计已应用的变轨 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let appliedDeltaVMetersPerSec: Double
    /// 火箭任务预算剩余可用 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let remainingDeltaVBudgetMetersPerSec: Double
    /// 近拱点是否低于中心天体表面安全高度（撞击告警）。
    public let isSubsurfaceImpactWarning: Bool
    /// 轨道是否已越过逃逸能量门槛（$e \ge 1$）。
    public let isEscapeTrajectory: Bool

    /// 【业务意图】：构造轨道遥测快照明细。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        elapsedSeconds: Double,
        altitudeMeters: Double,
        speedMetersPerSecond: Double,
        apoapsisAltitudeMeters: Double?,
        periapsisAltitudeMeters: Double,
        eccentricity: Double,
        orbitalPeriodSeconds: Double?,
        specificEnergy: Double,
        energyDriftRelative: Double,
        angularMomentumDriftRelative: Double,
        appliedDeltaVMetersPerSec: Double,
        remainingDeltaVBudgetMetersPerSec: Double,
        isSubsurfaceImpactWarning: Bool,
        isEscapeTrajectory: Bool
    ) {
        self.elapsedSeconds = elapsedSeconds
        self.altitudeMeters = altitudeMeters
        self.speedMetersPerSecond = speedMetersPerSecond
        self.apoapsisAltitudeMeters = apoapsisAltitudeMeters
        self.periapsisAltitudeMeters = periapsisAltitudeMeters
        self.eccentricity = eccentricity
        self.orbitalPeriodSeconds = orbitalPeriodSeconds
        self.specificEnergy = specificEnergy
        self.energyDriftRelative = energyDriftRelative
        self.angularMomentumDriftRelative = angularMomentumDriftRelative
        self.appliedDeltaVMetersPerSec = appliedDeltaVMetersPerSec
        self.remainingDeltaVBudgetMetersPerSec = remainingDeltaVBudgetMetersPerSec
        self.isSubsurfaceImpactWarning = isSubsurfaceImpactWarning
        self.isEscapeTrajectory = isEscapeTrajectory
    }
}

/// 【职责说明】：描述轨道工作台故障排查练习中的被注入物理破坏场景。
/// 【设计模式】：故障种子模型（Fault Injection Seed）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalFaultScenario: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 故障场景唯一标识。
    public let id: String
    /// 英文故障标题。
    public let title: String
    /// 异常轨道现象摘要。
    public let symptomSummary: String
    /// 被破坏的参数键名称。
    public let corruptedParameterKey: String
    /// 标称健康参考值。
    public let nominalValue: Double
    /// 被篡改后的错误值。
    public let faultyValue: Double
    /// 供学习者选择的诊断假说。
    public let diagnosticOptions: [String]
    /// 排障成功后的英文物理机制解析。
    public let resolutionSummary: String

    /// 【业务意图】：构造轨道故障注入场景。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        symptomSummary: String,
        corruptedParameterKey: String,
        nominalValue: Double,
        faultyValue: Double,
        diagnosticOptions: [String],
        resolutionSummary: String
    ) {
        self.id = id
        self.title = title
        self.symptomSummary = symptomSummary
        self.corruptedParameterKey = corruptedParameterKey
        self.nominalValue = nominalValue
        self.faultyValue = faultyValue
        self.diagnosticOptions = diagnosticOptions
        self.resolutionSummary = resolutionSummary
    }
}

/// 【职责说明】：持久化和恢复轨道工作台全部可编辑控制状态（选中天体、任务档案、游标进度与辅助矢量开关）。
/// 【设计模式】：备忘录快照（Memento State）。
/// 【设计原则】：遵循单一职责原则(SRP)与高内聚数据持久化设计。
public struct OrbitalWorkbenchState: Sendable, Codable, Equatable {
    /// 当前选中参考天体编号。
    public var selectedBodyID: String
    /// 当前编辑中的任务配置与变轨节点序列。
    public var missionProfile: MissionProfile
    /// 轨迹时间游标归一化进度（0.0 ~ 1.0）。
    public var scrubberFraction: Double
    /// 是否显示瞬时速度与径向切线矢量。
    public var showVelocityVectors: Bool
    /// 是否显示近拱点/远拱点游标卡尺与等面积扇区。
    public var showApsisCalipers: Bool
    /// 是否叠加特定能/角动量数值稳定诊断图。
    public var showEnergyDiagnostics: Bool
    /// 当前激活的故障注入场景编号（无故障时为 `nil`）。
    public var activeFaultID: String?

    /// 【业务意图】：初始化轨道工作台持久化状态。
    /// 【边界条件】：时间游标自动钳制到 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        selectedBodyID: String = "earth",
        missionProfile: MissionProfile,
        scrubberFraction: Double = 0.0,
        showVelocityVectors: Bool = true,
        showApsisCalipers: Bool = true,
        showEnergyDiagnostics: Bool = false,
        activeFaultID: String? = nil
    ) {
        self.selectedBodyID = selectedBodyID
        self.missionProfile = missionProfile
        self.scrubberFraction = min(1.0, max(0.0, scrubberFraction))
        self.showVelocityVectors = showVelocityVectors
        self.showApsisCalipers = showApsisCalipers
        self.showEnergyDiagnostics = showEnergyDiagnostics
        self.activeFaultID = activeFaultID
    }
}
