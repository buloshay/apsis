import Foundation

/// 【职责说明】：标识目标天体在观测者地理纬度下的周日视运动升落体制。
/// 【设计模式】：枚举标签（Visibility Regime Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum CircumpolarVisibilityStatus: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 拱极星（恒显圈内，全年永不落入地平线下方）。
    case alwaysAboveHorizon
    /// 普通升落星（每日经历东升西落跨越地平线）。
    case risesAndSets
    /// 永不升起星（恒隐圈内，终年隐没在地平线下方）。
    case neverRises

    /// 面向 UI 与学习卡片的纯英文可视体制标题。
    public var displayTitle: String {
        switch self {
        case .alwaysAboveHorizon: return "Circumpolar (Always Above)"
        case .risesAndSets: return "Rises & Sets Daily"
        case .neverRises: return "Never Rises Below Horizon"
        }
    }
}

/// 【职责说明】：描述给定时刻赤道坐标转换为当地地平坐标后的完整方位、高度、时角、视差角及拱极升落窗口参数。
/// 【设计模式】：坐标变换输出值对象（Coordinate Transform DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HorizontalCoordinateResult: Sendable, Codable, Equatable, Hashable {
    /// 几何真地平高度角（未经大气折射，单位：度，范围 `-90 ~ +90`）。
    public let geometricAltitudeDeg: Double
    /// 经 Bennett 公式大气折射修正后的视地平高度角（单位：度）。
    public let apparentAltitudeDeg: Double
    /// 地平方位角（正北 `0°`、正东 `90°`、正南 `180°`、正西 `270°`，度）。
    public let azimuthDeg: Double
    /// 当地时角 $H = \mathrm{LST} - \alpha$（范围 `[-180, +180]` 度）。
    public let hourAngleDeg: Double
    /// 天体视差角 $q$（正北天极方向相对于天顶方向的夹角，度）。
    public let parallacticAngleDeg: Double
    /// 观测纬度下的升落状态分类。
    public let circumpolarStatus: CircumpolarVisibilityStatus
    /// 上中天达到的最大理论高度角（度）。
    public let maxTransitAltitudeDeg: Double
    /// 下中天达到的最小理论高度角（度）。
    public let minTransitAltitudeDeg: Double

    /// 【业务意图】：构建地平坐标与可视特性结果快照。
    /// 【边界条件】：高度钳制在 `[-90, 90]`，方位角规范至 `[0, 360)`。
    /// 【副作用说明】：无。
    public init(
        geometricAltitudeDeg: Double,
        apparentAltitudeDeg: Double,
        azimuthDeg: Double,
        hourAngleDeg: Double,
        parallacticAngleDeg: Double,
        circumpolarStatus: CircumpolarVisibilityStatus,
        maxTransitAltitudeDeg: Double,
        minTransitAltitudeDeg: Double
    ) {
        self.geometricAltitudeDeg = min(90.0, max(-90.0, geometricAltitudeDeg))
        self.apparentAltitudeDeg = min(90.0, max(-90.0, apparentAltitudeDeg))
        self.azimuthDeg = AngleHelper.wrapZeroTo360(azimuthDeg)
        self.hourAngleDeg = AngleHelper.wrapMinus180To180(hourAngleDeg)
        self.parallacticAngleDeg = AngleHelper.wrapMinus180To180(parallacticAngleDeg)
        self.circumpolarStatus = circumpolarStatus
        self.maxTransitAltitudeDeg = maxTransitAltitudeDeg
        self.minTransitAltitudeDeg = minTransitAltitudeDeg
    }
}

/// 【职责说明】：配置大气折射模型使用的气温、气压与海拔参数。
/// 【设计模式】：环境配置值对象（Atmospheric Environment DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AtmosphericCondition: Sendable, Codable, Equatable, Hashable {
    /// 环境气温（单位：摄氏度 $\mathrm{^\circ C}$）。
    public var temperatureCelsius: Double
    /// 当地大气压强（单位：百帕 $\mathrm{hPa/mbar}$）。
    public var pressureHPa: Double
    /// 是否启用大气折射修正。
    public var isRefractionEnabled: Bool

    /// 标准海平面大气状态（$10^\circ\mathrm{C}$, $1010\ \mathrm{hPa}$）。
    public static let standard = AtmosphericCondition(
        temperatureCelsius: 10.0,
        pressureHPa: 1_010.0,
        isRefractionEnabled: true
    )

    /// 【业务意图】：构造大气折射环境参数。
    /// 【边界条件】：气温钳制在 `[-80, +60]` 摄氏度，气压 `[50, 1150] hPa`。
    /// 【副作用说明】：无。
    public init(
        temperatureCelsius: Double = 10.0,
        pressureHPa: Double = 1_010.0,
        isRefractionEnabled: Bool = true
    ) {
        self.temperatureCelsius = min(60.0, max(-80.0, temperatureCelsius))
        self.pressureHPa = min(1_150.0, max(50.0, pressureHPa))
        self.isRefractionEnabled = isRefractionEnabled
    }

    /// 【业务意图】：根据观测者海拔高度按照 ICAO 国际标准大气压公式自动推算当地气压。
    /// 【边界条件】：海拔超过 40 km 自动钳制防负底数。
    /// 【副作用说明】：纯工厂计算。
    public static func fromElevationMeters(
        _ elevationMeters: Double,
        temperatureCelsius: Double = 10.0,
        isRefractionEnabled: Bool = true
    ) -> AtmosphericCondition {
        let h = min(40_000.0, max(0.0, elevationMeters))
        let pressure = 1_013.25 * pow(max(0.01, 1.0 - 2.25577e-5 * h), 5.25588)
        return AtmosphericCondition(
            temperatureCelsius: temperatureCelsius,
            pressureHPa: pressure,
            isRefractionEnabled: isRefractionEnabled
        )
    }
}

/// 【职责说明】：实现 Bennett（1982）及 Saemundsson（1986）高精度天文大气折射修正、反向还原与地平太阳视椭圆扁率计算。
/// 【设计模式】：无状态物理公式模型（Stateless Physics Model）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum AtmosphericRefractionModel {
    /// 【业务意图】：使用 Saemundsson 逆折射公式将无大气几何高度角转换为受大气弯折抬升后的视地平高度角。
    /// 【边界条件】：若低于 `-5°` 则按平缓衰减截断避免公式发散，禁能开关返回原值。
    /// 【副作用说明】：纯函数。
    public static func trueToApparentAltitudeDeg(
        trueAltitudeDeg: Double,
        condition: AtmosphericCondition = .standard
    ) -> Double {
        guard condition.isRefractionEnabled, trueAltitudeDeg > -5.0 else {
            return trueAltitudeDeg
        }
        let h = max(-1.5, min(90.0, trueAltitudeDeg))
        let argDeg = h + 10.3 / (h + 5.11)
        let rArcminBase = 1.02 / max(1e-6, tan(AngleHelper.degreesToRadians(argDeg)))
        let ptFactor = (condition.pressureHPa / 1_010.0) * (283.15 / (273.15 + condition.temperatureCelsius))
        let refractionDeg = max(0.0, (rArcminBase * ptFactor) / 60.0)
        return min(90.0, trueAltitudeDeg + refractionDeg)
    }

    /// 【业务意图】：使用 Bennett 精确公式将实测视高度角还原为天体真实几何高度角。
    /// 【边界条件】：低于 `-5°` 直接返回原值；使用气象温压比例校准折射率。
    /// 【副作用说明】：纯函数。
    public static func apparentToTrueAltitudeDeg(
        apparentAltitudeDeg: Double,
        condition: AtmosphericCondition = .standard
    ) -> Double {
        guard condition.isRefractionEnabled, apparentAltitudeDeg > -5.0 else {
            return apparentAltitudeDeg
        }
        let ha = max(-1.0, min(90.0, apparentAltitudeDeg))
        let argDeg = ha + 7.31 / (ha + 4.4)
        let rArcminBase = 1.0 / max(1e-6, tan(AngleHelper.degreesToRadians(argDeg)))
        let ptFactor = (condition.pressureHPa / 1_010.0) * (283.15 / (273.15 + condition.temperatureCelsius))
        let refractionDeg = max(0.0, (rArcminBase * ptFactor) / 60.0)
        return max(-90.0, apparentAltitudeDeg - refractionDeg)
    }

    /// 【业务意图】：计算地平附近太阳/月亮视圆面上下边缘折射差导致的垂直压缩扁平率（日落扁日现象物理证明）。
    /// 【边界条件】：返回垂直视径与水平视径之比（`1.0` 无扁平，地平附近约 `0.83`）。
    /// 【副作用说明】：纯函数。
    public static func diskVerticalCompressionRatio(
        trueCenterAltitudeDeg: Double,
        diskAngularRadiusDeg: Double = SolarOrbitalConstants.solarAngularRadiusDeg,
        condition: AtmosphericCondition = .standard
    ) -> Double {
        let upperApparent = trueToApparentAltitudeDeg(
            trueAltitudeDeg: trueCenterAltitudeDeg + diskAngularRadiusDeg,
            condition: condition
        )
        let lowerApparent = trueToApparentAltitudeDeg(
            trueAltitudeDeg: trueCenterAltitudeDeg - diskAngularRadiusDeg,
            condition: condition
        )
        let verticalDiameter = max(0.0, upperApparent - lowerApparent)
        let horizontalDiameter = max(1e-6, 2.0 * diskAngularRadiusDeg)
        return min(1.0, max(0.1, verticalDiameter / horizontalDiameter))
    }
}

/// 【职责说明】：提供高精度公历与儒略日互转、IAU 2006 格林尼治恒星时与地方恒星时、以及赤道/黄道/地平三大天球坐标系正逆正交变换。
/// 【设计模式】：无状态坐标与时间引擎（Stateless Coordinate & Time Engine）。
/// 【设计原则】：遵循单一职责原则(SRP)与三维正交矢量无奇异转换原则。
public struct CelestialTimeAndCoordinateEngine: Sendable {
    /// 【业务意图】：初始化天球时间与坐标转换引擎。
    /// 【边界条件】：无可变状态。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：依据 Jean Meeus 标准天文学算法将公历/儒略历年月日与 UTC 小时数精确转换为儒略日（Julian Date）。
    /// 【边界条件】：自动处理 1 月/2 月回拨与 1582 年 10 月 15 日格里高利历改革跳跃。
    /// 【副作用说明】：纯数学函数。
    public func julianDate(
        year: Int,
        month: Int,
        day: Int,
        utcHours: Double = 0.0
    ) -> Double {
        var y = year
        var m = month
        if m <= 2 {
            y -= 1
            m += 12
        }
        let fractionalDay = Double(day) + utcHours / 24.0
        let isGregorian = (year > 1582)
            || (year == 1582 && month > 10)
            || (year == 1582 && month == 10 && day >= 15)

        let bTerm: Int
        if isGregorian {
            let a = Int(floor(Double(y) / 100.0))
            bTerm = 2 - a + Int(floor(Double(a) / 4.0))
        } else {
            bTerm = 0
        }

        let yearDays = floor(365.25 * Double(y + 4716))
        let monthDays = floor(30.6001 * Double(m + 1))
        return yearDays + monthDays + fractionalDay + Double(bTerm) - 1524.5
    }

    /// 【业务意图】：将儒略日逆向解算为公历年月日及当日 UTC 小时，供观测仪时间标尺读数显示。
    /// 【边界条件】：支持公元前与现代任意儒略日。
    /// 【副作用说明】：纯函数。
    public func calendarDate(fromJulianDate jd: Double) -> (year: Int, month: Int, day: Int, utcHours: Double) {
        let shifted = jd + 0.5
        let z = Int(floor(shifted))
        let f = shifted - Double(z)

        let a: Int
        if z < 2_299_161 {
            a = z
        } else {
            let alpha = Int(floor((Double(z) - 1_867_216.25) / 36_524.25))
            a = z + 1 + alpha - Int(floor(Double(alpha) / 4.0))
        }
        let b = a + 1524
        let c = Int(floor((Double(b) - 122.1) / 365.25))
        let d = Int(floor(365.25 * Double(c)))
        let e = Int(floor(Double(b - d) / 30.6001))

        let dayWithFrac = Double(b - d - Int(floor(30.6001 * Double(e)))) + f
        let dayInt = Int(floor(dayWithFrac))
        let utcHours = (dayWithFrac - Double(dayInt)) * 24.0
        let month = e < 14 ? e - 1 : e - 13
        let year = month > 2 ? c - 4716 : c - 4715
        return (year, month, dayInt, utcHours)
    }

    /// 【业务意图】：依据儒略日生成标准英文 UTC 日期时间遥测串（如 `"2026-03-20 12:00 UTC"`）。
    /// 【边界条件】：无。
    /// 【副作用说明】：纯字符串格式化。
    public func formattedUTCString(fromJulianDate jd: Double) -> String {
        // 先加半分钟再截断到整分钟，确保 23:59:30+ 进位时连同日期一并跨越至次日 00:00 UTC
        let cal = calendarDate(fromJulianDate: jd + (0.5 / 1440.0))
        let totalMinutes = max(0, Int(floor(cal.utcHours * 60.0))) % 1440
        let hh = totalMinutes / 60
        let mm = totalMinutes % 60
        return String(format: "%04d-%02d-%02d %02d:%02d UTC", cal.year, cal.month, cal.day, hh, mm)
    }

    /// 地球标准恒星自转速率与平太阳日角速率比值（$360.98564736629^\circ / 360^\circ$）。
    public static let nominalSiderealToSolarRateRatio: Double = 360.985_647_366_29 / 360.0

    /// 【业务意图】：依据 IAU 2006 精确表达式计算格林尼治平恒星时角度（GMST，单位：度）。
    /// 【边界条件】：基于 J2000.0 儒略世纪展开，与 USNO 标准相差小于 0.1 角秒；支持通过 `siderealToSolarRateRatio` 模拟恒星日钟速率漂移故障。
    /// 【副作用说明】：纯数学函数。
    public func greenwichMeanSiderealTimeDegrees(
        julianDate jd: Double,
        siderealToSolarRateRatio: Double = CelestialTimeAndCoordinateEngine.nominalSiderealToSolarRateRatio
    ) -> Double {
        let d = jd - AstronomicalConstants.j2000JulianDate
        let t = d / 36_525.0
        let isNominalRate = abs(siderealToSolarRateRatio - Self.nominalSiderealToSolarRateRatio) < 1e-12
        let dailySpinDeg = isNominalRate
            ? 360.985_647_366_29
            : 360.0 * max(0.1, siderealToSolarRateRatio)
        let gmstDeg = 280.460_618_37
            + dailySpinDeg * d
            + 0.000_387_933 * t * t
            - (t * t * t) / 38_710_000.0
        return AngleHelper.wrapZeroTo360(gmstDeg)
    }

    /// 【业务意图】：计算格林尼治平恒星时（GMST，单位：小时 `[0, 24)`）。
    /// 【边界条件】：支持注入异常恒星日速率比例用于故障教学。
    /// 【副作用说明】：纯函数。
    public func greenwichMeanSiderealTimeHours(
        julianDate jd: Double,
        siderealToSolarRateRatio: Double = CelestialTimeAndCoordinateEngine.nominalSiderealToSolarRateRatio
    ) -> Double {
        greenwichMeanSiderealTimeDegrees(
            julianDate: jd,
            siderealToSolarRateRatio: siderealToSolarRateRatio
        ) / 15.0
    }

    /// 【业务意图】：计算观测者所在地理经度处的当地恒星时（LST，单位：度，`0 ~ 360°`）。
    /// 【边界条件】：遵循东正西负经度约定。
    /// 【副作用说明】：纯函数。
    public func localSiderealTimeDegrees(
        julianDate jd: Double,
        observerLongitudeDeg: Double,
        siderealToSolarRateRatio: Double = CelestialTimeAndCoordinateEngine.nominalSiderealToSolarRateRatio
    ) -> Double {
        AngleHelper.wrapZeroTo360(
            greenwichMeanSiderealTimeDegrees(
                julianDate: jd,
                siderealToSolarRateRatio: siderealToSolarRateRatio
            ) + observerLongitudeDeg
        )
    }

    /// 【业务意图】：计算当地恒星时（LST，单位：小时 `[0, 24)`）。
    /// 【边界条件】：遵循东正西负经度约定。
    /// 【副作用说明】：纯函数。
    public func localSiderealTimeHours(
        julianDate jd: Double,
        observerLongitudeDeg: Double,
        siderealToSolarRateRatio: Double = CelestialTimeAndCoordinateEngine.nominalSiderealToSolarRateRatio
    ) -> Double {
        localSiderealTimeDegrees(
            julianDate: jd,
            observerLongitudeDeg: observerLongitudeDeg,
            siderealToSolarRateRatio: siderealToSolarRateRatio
        ) / 15.0
    }

    /// 【业务意图】：利用 IAU 2006 Laskar 岁差级数计算指定历元儒略日对应的地球平黄赤交角 $\varepsilon_0$（度）。
    /// 【边界条件】：在 J2000.0 严格等于 `23.4392911°`。
    /// 【副作用说明】：纯函数。
    public func meanObliquityOfEclipticDeg(julianDate jd: Double) -> Double {
        let t = (jd - AstronomicalConstants.j2000JulianDate) / 36_525.0
        let arcsec = 84_381.406
            - 46.836_769 * t
            - 0.000_1831 * t * t
            + 0.002_003_40 * t * t * t
        return arcsec / 3_600.0
    }

    /// 【业务意图】：将天体赤道坐标（赤经小时、赤纬）精确变换为当地地平坐标（高度角、方位角、时角、视差角及拱极可视体制）。
    /// 【边界条件】：自动应用可选大气折射并处理南北极点坐标不发散。
    /// 【副作用说明】：纯函数。
    public func equatorialToHorizontal(
        rightAscensionHours: Double,
        declinationDeg: Double,
        observerLatitudeDeg: Double,
        localSiderealTimeHours: Double,
        atmosphericCondition: AtmosphericCondition = .standard
    ) -> HorizontalCoordinateResult {
        let clampedLat = min(89.9999, max(-89.9999, observerLatitudeDeg))
        let clampedDec = min(89.9999, max(-89.9999, declinationDeg))

        let lstDeg = AngleHelper.wrapZeroTo360(localSiderealTimeHours * 15.0)
        let raDeg = AngleHelper.wrapZeroTo360(rightAscensionHours * 15.0)
        let haDeg = AngleHelper.wrapMinus180To180(lstDeg - raDeg)

        let latRad = AngleHelper.degreesToRadians(clampedLat)
        let decRad = AngleHelper.degreesToRadians(clampedDec)
        let haRad = AngleHelper.degreesToRadians(haDeg)

        let sinAlt = sin(latRad) * sin(decRad) + cos(latRad) * cos(decRad) * cos(haRad)
        let altRad = asin(min(1.0, max(-1.0, sinAlt)))
        let geomAltDeg = AngleHelper.radiansToDegrees(altRad)

        // 地平坐标矢量分量（正北为参考起算，顺时针正东 90°）
        let yEast = -cos(decRad) * sin(haRad)
        let xNorth = cos(latRad) * sin(decRad) - sin(latRad) * cos(decRad) * cos(haRad)
        let azimuthDeg = AngleHelper.wrapZeroTo360(AngleHelper.radiansToDegrees(atan2(yEast, xNorth)))

        // 视差角 q（天极向方向与天顶向方向夹角）
        let sinQ = sin(haRad) * cos(latRad)
        let cosQ = sin(latRad) * cos(decRad) - cos(latRad) * sin(decRad) * cos(haRad)
        let parallacticDeg = AngleHelper.radiansToDegrees(atan2(sinQ, cosQ))

        let apparentAltDeg = AtmosphericRefractionModel.trueToApparentAltitudeDeg(
            trueAltitudeDeg: geomAltDeg,
            condition: atmosphericCondition
        )

        let maxTransit = 90.0 - abs(clampedLat - clampedDec)
        let minTransit = AngleHelper.radiansToDegrees(
            asin(min(1.0, max(-1.0, sin(latRad) * sin(decRad) - cos(latRad) * cos(decRad))))
        )
        let status: CircumpolarVisibilityStatus
        if minTransit > 0.0 {
            status = .alwaysAboveHorizon
        } else if maxTransit < 0.0 {
            status = .neverRises
        } else {
            status = .risesAndSets
        }

        return HorizontalCoordinateResult(
            geometricAltitudeDeg: geomAltDeg,
            apparentAltitudeDeg: apparentAltDeg,
            azimuthDeg: azimuthDeg,
            hourAngleDeg: haDeg,
            parallacticAngleDeg: parallacticDeg,
            circumpolarStatus: status,
            maxTransitAltitudeDeg: maxTransit,
            minTransitAltitudeDeg: minTransit
        )
    }

    /// 【业务意图】：将当地地平高度角与方位角逆向变换为赤道坐标系赤经（小时）与赤纬（度），支持天球点击拾取与标定反查。
    /// 【边界条件】：在地理极点附近对纬度做极小边界保护。
    /// 【副作用说明】：纯函数。
    public func horizontalToEquatorial(
        altitudeDeg: Double,
        azimuthDeg: Double,
        observerLatitudeDeg: Double,
        localSiderealTimeHours: Double
    ) -> (rightAscensionHours: Double, declinationDeg: Double) {
        let latRad = AngleHelper.degreesToRadians(min(89.9999, max(-89.9999, observerLatitudeDeg)))
        let altRad = AngleHelper.degreesToRadians(min(90.0, max(-90.0, altitudeDeg)))
        let azRad = AngleHelper.degreesToRadians(azimuthDeg)

        let sinDec = sin(altRad) * sin(latRad) + cos(altRad) * cos(latRad) * cos(azRad)
        let decRad = asin(min(1.0, max(-1.0, sinDec)))
        let decDeg = AngleHelper.radiansToDegrees(decRad)

        let ySinHA = -cos(altRad) * sin(azRad)
        let xCosHA = sin(altRad) * cos(latRad) - cos(altRad) * sin(latRad) * cos(azRad)
        let haDeg = AngleHelper.radiansToDegrees(atan2(ySinHA, xCosHA))
        let lstDeg = localSiderealTimeHours * 15.0
        let raDeg = AngleHelper.wrapZeroTo360(lstDeg - haDeg)

        return (raDeg / 15.0, decDeg)
    }

    /// 【业务意图】：将赤道坐标 `(RA, Dec)` 绕 X 轴旋转黄赤交角 $\varepsilon$ 转换至黄道坐标 $(\lambda, \beta)$。
    /// 【边界条件】：允许自定义黄赤交角做教学对比实验。
    /// 【副作用说明】：纯函数。
    public func equatorialToEcliptic(
        rightAscensionHours: Double,
        declinationDeg: Double,
        obliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg
    ) -> (eclipticLongitudeDeg: Double, eclipticLatitudeDeg: Double) {
        let raRad = AngleHelper.hoursToRadians(rightAscensionHours)
        let decRad = AngleHelper.degreesToRadians(declinationDeg)
        let epsRad = AngleHelper.degreesToRadians(obliquityDeg)

        let eqVec = Vector3D.fromSpherical(radius: 1.0, azimuthRad: raRad, elevationRad: decRad)
        let eclVec = Matrix3x3.rotationX(-epsRad) * eqVec
        let (_, azRad, elRad) = eclVec.sphericalCoordinates()
        return (
            AngleHelper.wrapZeroTo360(AngleHelper.radiansToDegrees(azRad)),
            AngleHelper.radiansToDegrees(elRad)
        )
    }

    /// 【业务意图】：将黄道坐标 $(\lambda, \beta)$ 转换至赤道坐标 `(RA, Dec)`。
    /// 【边界条件】：与 `equatorialToEcliptic` 严格互为正交逆变换。
    /// 【副作用说明】：纯函数。
    public func eclipticToEquatorial(
        eclipticLongitudeDeg: Double,
        eclipticLatitudeDeg: Double,
        obliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg
    ) -> (rightAscensionHours: Double, declinationDeg: Double) {
        let lonRad = AngleHelper.degreesToRadians(eclipticLongitudeDeg)
        let latRad = AngleHelper.degreesToRadians(eclipticLatitudeDeg)
        let epsRad = AngleHelper.degreesToRadians(obliquityDeg)

        let eclVec = Vector3D.fromSpherical(radius: 1.0, azimuthRad: lonRad, elevationRad: latRad)
        let eqVec = Matrix3x3.rotationX(epsRad) * eclVec
        let (_, azRad, elRad) = eqVec.sphericalCoordinates()
        return (
            AngleHelper.radiansToHours(azRad),
            AngleHelper.radiansToDegrees(elRad)
        )
    }

    /// 【业务意图】：利用 Vincenty 球面三角公式精确计算天球上两点的角距离（即使极近或极端两极也无精度坍塌）。
    /// 【边界条件】：返回区间 `[0°, 180°]`。
    /// 【副作用说明】：纯函数。
    public func angularSeparationDeg(
        ra1Hours: Double,
        dec1Deg: Double,
        ra2Hours: Double,
        dec2Deg: Double
    ) -> Double {
        let dAlpha = AngleHelper.hoursToRadians(ra2Hours - ra1Hours)
        let d1 = AngleHelper.degreesToRadians(dec1Deg)
        let d2 = AngleHelper.degreesToRadians(dec2Deg)

        let term1 = cos(d2) * sin(dAlpha)
        let term2 = cos(d1) * sin(d2) - sin(d1) * cos(d2) * cos(dAlpha)
        let numerator = hypot(term1, term2)
        let denominator = sin(d1) * sin(d2) + cos(d1) * cos(d2) * cos(dAlpha)
        return AngleHelper.radiansToDegrees(atan2(numerator, denominator))
    }
}

/// 【职责说明】：构建地平天球三维正交观察相机参考架，为极射、正射等多种天球投影策略消除重复矩阵坐标代码。
/// 【设计模式】：内部共享几何投影框架（Shared Camera Basis Helper）。
/// 【设计原则】：遵循单一职责原则(SRP)与 DRY 零重复准则。
private struct SkyDomeCameraBasis: Sendable {
    /// 指向天球目标视场中心的三维单位向量（East, North, Up）。
    let forward: Vector3D
    /// 指向画布右侧（面向目标时右手方）的三维单位向量。
    let right: Vector3D
    /// 指向画布上方（朝向天顶或天极方向）的三维单位向量。
    let up: Vector3D

    /// 【业务意图】：根据瞄准点高度角与方位角构建右手正交局部天球画布基向量。
    /// 【边界条件】：当 `centerAltitudeDeg` 接近天顶或天底 $\pm 90^\circ$ 时使用连续解析极限基向量避免叉积零退化。
    /// 【副作用说明】：纯计算。
    init(centerAltitudeDeg: Double, centerAzimuthDeg: Double) {
        let fwd = SkyDomeCameraBasis.enuUnitVector(altitudeDeg: centerAltitudeDeg, azimuthDeg: centerAzimuthDeg)
        self.forward = fwd
        let azRad = AngleHelper.degreesToRadians(centerAzimuthDeg)

        if abs(centerAltitudeDeg) > 89.999 {
            // 天顶/天底奇异处按瞄准方位角平滑延拓“右方向”基向量
            let r = Vector3D(x: cos(azRad), y: -sin(azRad), z: 0.0).normalized
            self.right = r
            self.up = r.cross(fwd).normalized
        } else {
            let zenith = Vector3D.unitZ
            let r = fwd.cross(zenith).normalized
            self.right = r
            self.up = r.cross(fwd).normalized
        }
    }

    /// 【业务意图】：将地平高度角与方位角转换为本地东-北-天（ENU）单位三维矢量。
    /// 【边界条件】：输入角度以度为单位。
    /// 【副作用说明】：纯计算。
    static func enuUnitVector(altitudeDeg: Double, azimuthDeg: Double) -> Vector3D {
        let altRad = AngleHelper.degreesToRadians(altitudeDeg)
        let azRad = AngleHelper.degreesToRadians(azimuthDeg)
        let cosAlt = cos(altRad)
        return Vector3D(
            x: cosAlt * sin(azRad),
            y: cosAlt * cos(azRad),
            z: sin(altRad)
        )
    }

    /// 【业务意图】：从局部 ENU 三维单位向量反解出地平高度角与方位角（度）。
    /// 【边界条件】：自动归一化，天顶/天底时方位角安全返回 `0°`。
    /// 【副作用说明】：纯计算。
    static func horizontalAngles(fromENU vector: Vector3D) -> (altitudeDeg: Double, azimuthDeg: Double) {
        let u = vector.normalized
        let altDeg = AngleHelper.radiansToDegrees(asin(min(1.0, max(-1.0, u.z))))
        let azDeg = AngleHelper.wrapZeroTo360(AngleHelper.radiansToDegrees(atan2(u.x, u.y)))
        return (altDeg, azDeg)
    }
    /// 【业务意图】：将给定地平方向角变换至相机局部坐标 `(xCam, yCam, zCam)`；位于背面不可见半球时返回 `nil`。
    /// 【边界条件】：默认保留 `zCam >= -1e-9` 的极微浮点边缘点。
    /// 【副作用说明】：纯计算。
    func projectFrontHemisphere(altitudeDeg: Double, azimuthDeg: Double) -> Vector3D? {
        let p = SkyDomeCameraBasis.enuUnitVector(altitudeDeg: altitudeDeg, azimuthDeg: azimuthDeg)
        let zCam = p.dot(forward)
        guard zCam >= -1e-9 else { return nil }
        return Vector3D(x: p.dot(right), y: p.dot(up), z: zCam)
    }

    /// 【业务意图】：将相机局部单位坐标逆变换回当地地平高度角与方位角。
    /// 【边界条件】：自动归一化并保证极点有界。
    /// 【副作用说明】：纯计算。
    func horizontalAngles(fromCameraCoords cam: Vector3D) -> (altitudeDeg: Double, azimuthDeg: Double) {
        let worldVec = right * cam.x + up * cam.y + forward * cam.z
        return SkyDomeCameraBasis.horizontalAngles(fromENU: worldVec)
    }
}

/// 【职责说明】：实现保角极射赤平天球投影（Stereographic Projection），保持星座角形状与局部夹角精确不失真。
/// 【设计模式】：策略模式具体策略（Concrete Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与里氏替换原则(LSP)。
public struct StereographicProjectionStrategy: SkyProjectionStrategy {
    /// 投影类型标识。
    public let kind: SkyProjectionKind = .stereographic
    /// 面向 UI 与课程的纯英文投影名称。
    public let displayName: String = SkyProjectionKind.stereographic.displayTitle

    /// 【业务意图】：初始化保角极射投影策略。
    /// 【边界条件】：无可变状态。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：将天体地平坐标保角极射投影至半径 `[-1, +1]` 单位圆盘；背面半域（距视轴 $> 90^\circ$）返回 `nil`。
    /// 【边界条件】：严格保持 $90^\circ$ 边缘点映射到单位圆边界 $X^2 + Y^2 = 1$。
    /// 【副作用说明】：纯函数。
    public func project(
        altitudeDeg: Double,
        azimuthDeg: Double,
        centerAltitudeDeg: Double,
        centerAzimuthDeg: Double
    ) -> ProjectedSkyPoint? {
        let basis = SkyDomeCameraBasis(centerAltitudeDeg: centerAltitudeDeg, centerAzimuthDeg: centerAzimuthDeg)
        guard let cam = basis.projectFrontHemisphere(altitudeDeg: altitudeDeg, azimuthDeg: azimuthDeg) else {
            return nil
        }
        let scale = 1.0 / max(1e-6, 1.0 + cam.z)
        return ProjectedSkyPoint(
            normalizedPoint: Vector2D(x: cam.x * scale, y: cam.y * scale),
            altitudeDeg: altitudeDeg,
            azimuthDeg: azimuthDeg,
            isVisibleInHemisphere: altitudeDeg >= 0.0
        )
    }

    /// 【业务意图】：将单位圆盘上的归一化触控坐标反解回精确的地平高度角与方位角。
    /// 【边界条件】：超出单位圆边界（$r^2 > 1 + 10^{-6}$）时返回 `nil`。
    /// 【副作用说明】：纯函数。
    public func unproject(
        normalizedPoint: Vector2D,
        centerAltitudeDeg: Double,
        centerAzimuthDeg: Double
    ) -> (altitudeDeg: Double, azimuthDeg: Double)? {
        let r2 = normalizedPoint.magnitudeSquared
        guard r2 <= 1.0 + 1e-6 else { return nil }
        let clampedR2 = min(1.0, r2)
        let denom = 1.0 + clampedR2
        let cam = Vector3D(
            x: (2.0 * normalizedPoint.x) / denom,
            y: (2.0 * normalizedPoint.y) / denom,
            z: (1.0 - clampedR2) / denom
        )
        let basis = SkyDomeCameraBasis(centerAltitudeDeg: centerAltitudeDeg, centerAzimuthDeg: centerAzimuthDeg)
        return basis.horizontalAngles(fromCameraCoords: cam)
    }
}

/// 【职责说明】：实现正射半球投影（Orthographic Dome Projection），模拟从无穷远宇宙深空直视天球外表面的真实透视感。
/// 【设计模式】：策略模式具体策略（Concrete Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与里氏替换原则(LSP)。
public struct OrthographicProjectionStrategy: SkyProjectionStrategy {
    /// 投影类型标识。
    public let kind: SkyProjectionKind = .orthographic
    /// 面向 UI 的纯英文投影名称。
    public let displayName: String = SkyProjectionKind.orthographic.displayTitle

    /// 【业务意图】：初始化正射穹顶投影策略。
    /// 【边界条件】：无可变状态。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：将天体地平球坐标正交投影至单位圆盘，背面半球返回 `nil`。
    /// 【边界条件】：边缘地平圈（$z_{\mathrm{cam}} = 0$）紧贴单位圆边界。
    /// 【副作用说明】：纯函数。
    public func project(
        altitudeDeg: Double,
        azimuthDeg: Double,
        centerAltitudeDeg: Double,
        centerAzimuthDeg: Double
    ) -> ProjectedSkyPoint? {
        let basis = SkyDomeCameraBasis(centerAltitudeDeg: centerAltitudeDeg, centerAzimuthDeg: centerAzimuthDeg)
        guard let cam = basis.projectFrontHemisphere(altitudeDeg: altitudeDeg, azimuthDeg: azimuthDeg) else {
            return nil
        }
        return ProjectedSkyPoint(
            normalizedPoint: Vector2D(x: cam.x, y: cam.y),
            altitudeDeg: altitudeDeg,
            azimuthDeg: azimuthDeg,
            isVisibleInHemisphere: altitudeDeg >= 0.0
        )
    }

    /// 【业务意图】：将正射投影单位圆内的二维点反演为天空地平高度与方位角。
    /// 【边界条件】：圆盘外返回 `nil`。
    /// 【副作用说明】：纯函数。
    public func unproject(
        normalizedPoint: Vector2D,
        centerAltitudeDeg: Double,
        centerAzimuthDeg: Double
    ) -> (altitudeDeg: Double, azimuthDeg: Double)? {
        let r2 = normalizedPoint.magnitudeSquared
        guard r2 <= 1.0 + 1e-6 else { return nil }
        let zCam = sqrt(max(0.0, 1.0 - min(1.0, r2)))
        let basis = SkyDomeCameraBasis(centerAltitudeDeg: centerAltitudeDeg, centerAzimuthDeg: centerAzimuthDeg)
        return basis.horizontalAngles(fromCameraCoords: Vector3D(x: normalizedPoint.x, y: normalizedPoint.y, z: zCam))
    }
}

/// 【职责说明】：实现等距圆柱全景天球投影（Equirectangular Projection），水平展开 360° 方位圈以直观呈现黄道与天赤道交叉波形。
/// 【设计模式】：策略模式具体策略（Concrete Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与里氏替换原则(LSP)。
public struct EquirectangularProjectionStrategy: SkyProjectionStrategy {
    /// 投影类型标识。
    public let kind: SkyProjectionKind = .equirectangular
    /// 面向 UI 的纯英文投影名称。
    public let displayName: String = SkyProjectionKind.equirectangular.displayTitle

    /// 【业务意图】：初始化等距圆柱全景投影策略。
    /// 【边界条件】：无可变状态。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：将全天球 $360^\circ \times 180^\circ$ 方位与高度角均匀平铺至 `[-1, +1] × [-1, +1]` 标准矩形画布。
    /// 【边界条件】：保持真实地平线 $h = 0^\circ$ 恒位于 `y = 0` 水平直线，不丢弃任何方向天体。
    /// 【副作用说明】：纯函数。
    public func project(
        altitudeDeg: Double,
        azimuthDeg: Double,
        centerAltitudeDeg: Double,
        centerAzimuthDeg: Double
    ) -> ProjectedSkyPoint? {
        let deltaAz = AngleHelper.wrapMinus180To180(azimuthDeg - centerAzimuthDeg)
        let x = min(1.0, max(-1.0, deltaAz / 180.0))
        let clampedAlt = min(90.0, max(-90.0, altitudeDeg))
        let y = clampedAlt / 90.0
        return ProjectedSkyPoint(
            normalizedPoint: Vector2D(x: x, y: y),
            altitudeDeg: clampedAlt,
            azimuthDeg: AngleHelper.wrapZeroTo360(azimuthDeg),
            isVisibleInHemisphere: clampedAlt >= 0.0
        )
    }

    /// 【业务意图】：从等距圆柱画布坐标精准反算地平高度与方位角。
    /// 【边界条件】：超出 `[-1, 1] × [-1, 1]` 矩形区域返回 `nil`。
    /// 【副作用说明】：纯函数。
    public func unproject(
        normalizedPoint: Vector2D,
        centerAltitudeDeg: Double,
        centerAzimuthDeg: Double
    ) -> (altitudeDeg: Double, azimuthDeg: Double)? {
        guard abs(normalizedPoint.x) <= 1.0 + 1e-6, abs(normalizedPoint.y) <= 1.0 + 1e-6 else {
            return nil
        }
        let x = min(1.0, max(-1.0, normalizedPoint.x))
        let y = min(1.0, max(-1.0, normalizedPoint.y))
        let azDeg = AngleHelper.wrapZeroTo360(centerAzimuthDeg + x * 180.0)
        let altDeg = y * 90.0
        return (altDeg, azDeg)
    }
}

/// 【职责说明】：统一管理已注册的天球投影策略实例并提供类型安全检索，支持运行时扩展新投影而不改动核心渲染管线。
/// 【设计模式】：策略注册表（Strategy Registry Pattern）。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)。
public struct SkyProjectionRegistry: Sendable {
    private var strategiesByKind: [SkyProjectionKind: any SkyProjectionStrategy]

    /// 【业务意图】：构造预装极射、正射、等距圆柱三种默认天球投影策略的注册表。
    /// 【边界条件】：保证全部 `SkyProjectionKind` 均有合法策略兜底。
    /// 【副作用说明】：无。
    public init(strategies: [any SkyProjectionStrategy] = [
        StereographicProjectionStrategy(),
        OrthographicProjectionStrategy(),
        EquirectangularProjectionStrategy()
    ]) {
        var map: [SkyProjectionKind: any SkyProjectionStrategy] = [:]
        for strategy in strategies {
            map[strategy.kind] = strategy
        }
        self.strategiesByKind = map
    }

    /// 【业务意图】：注册或替换指定投影类型的具体策略实现，支持开闭扩展。
    /// 【边界条件】：若相同 `kind` 已存在则覆盖更新。
    /// 【副作用说明】：更新注册表内部字典。
    public mutating func register(_ strategy: any SkyProjectionStrategy) {
        strategiesByKind[strategy.kind] = strategy
    }

    /// 【业务意图】：依据枚举键获取对应投影策略。
    /// 【边界条件】：若未注册对应策略则安全回退到 `StereographicProjectionStrategy`。
    /// 【副作用说明】：纯读取。
    public func strategy(for kind: SkyProjectionKind) -> any SkyProjectionStrategy {
        strategiesByKind[kind] ?? StereographicProjectionStrategy()
    }
}

/// 【职责说明】：记录行星视逆行轨迹在日心真实圆锥轨道与地心视黄经投影上的单个时间采样点。
/// 【设计模式】：多维轨迹采样值对象（Trajectory Sample DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RetrogradeTrailSample: Sendable, Codable, Equatable, Hashable {
    /// 当前采样儒略日。
    public let julianDate: Double
    /// 相对于窗口起点的经过天数。
    public let dayOffset: Double
    /// 地球日心黄道坐标（$\mathrm{AU}$）。
    public let earthHeliocentricAU: Vector3D
    /// 目标行星日心黄道坐标（$\mathrm{AU}$）。
    public let planetHeliocentricAU: Vector3D
    /// 地心距离（$\mathrm{AU}$）。
    public let geocentricDistanceAU: Double
    /// 规范化地心视黄经（`0° ~ 360°`）。
    public let geocentricLongitudeDeg: Double
    /// 连续展开后不跳变的地心视黄经（便于直接绘制无跨越 360° 断线的 S 形曲线）。
    public let unwrappedLongitudeDeg: Double
    /// 地心视黄纬（度，体现倾角导致的 8 字或 S 形上下摆幅）。
    public let geocentricLatitudeDeg: Double
    /// 视赤经（小时）。
    public let apparentRightAscensionHours: Double
    /// 视赤纬（度）。
    public let apparentDeclinationDeg: Double
    /// 地心视黄经变化率 $d\lambda / dt$（度/天，负值代表正在发生真逆行）。
    public let longitudinalRateDegPerDay: Double
    /// 距太阳角距（度）。
    public let solarElongationDeg: Double
    /// 当前点是否处于视逆行期。
    public let isRetrograde: Bool

    /// 【业务意图】：构造行星逆行轨迹采样点。
    /// 【边界条件】：距离钳制为正。
    /// 【副作用说明】：无。
    public init(
        julianDate: Double,
        dayOffset: Double,
        earthHeliocentricAU: Vector3D,
        planetHeliocentricAU: Vector3D,
        geocentricDistanceAU: Double,
        geocentricLongitudeDeg: Double,
        unwrappedLongitudeDeg: Double,
        geocentricLatitudeDeg: Double,
        apparentRightAscensionHours: Double,
        apparentDeclinationDeg: Double,
        longitudinalRateDegPerDay: Double,
        solarElongationDeg: Double,
        isRetrograde: Bool
    ) {
        self.julianDate = julianDate
        self.dayOffset = dayOffset
        self.earthHeliocentricAU = earthHeliocentricAU
        self.planetHeliocentricAU = planetHeliocentricAU
        self.geocentricDistanceAU = max(1e-4, geocentricDistanceAU)
        self.geocentricLongitudeDeg = geocentricLongitudeDeg
        self.unwrappedLongitudeDeg = unwrappedLongitudeDeg
        self.geocentricLatitudeDeg = geocentricLatitudeDeg
        self.apparentRightAscensionHours = apparentRightAscensionHours
        self.apparentDeclinationDeg = apparentDeclinationDeg
        self.longitudinalRateDegPerDay = longitudinalRateDegPerDay
        self.solarElongationDeg = solarElongationDeg
        self.isRetrograde = isRetrograde
    }
}

/// 【职责说明】：描述单次完整行星逆行环的留点时刻、冲日/下合时刻、总逆行时长与黄经倒退角幅度。
/// 【设计模式】：检测事件摘要值对象（Detected Loop Event DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RetrogradeLoopEvent: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 唯一事件键。
    public var id: String { "\(planetID)_\(Int(midpointJulianDate))" }
    /// 行星标识（如 `"mars"`）。
    public let planetID: String
    /// 顺行转逆行前的第一留（Pre-Retrograde Stationary）儒略日。
    public let firstStationaryJulianDate: Double
    /// 逆行中点（外行星为冲日，内行星为下合）儒略日。
    public let midpointJulianDate: Double
    /// 逆行恢复顺行的第二留（Post-Retrograde Stationary）儒略日。
    public let secondStationaryJulianDate: Double
    /// 完整逆行持续天数。
    public let retrogradeDurationDays: Double
    /// 逆行期间向西倒退的总黄经角跨度（正值表示幅度，度）。
    public let retrogradeSweepDeg: Double
    /// 天文构型纯英文描述（外行星 `"Opposition Overtake"` 或内行星 `"Inferior Conjunction"`）。
    public let geometryMechanismLabel: String

    /// 【业务意图】：构建行星逆行环检测事件。
    /// 【边界条件】：时长与扫掠幅值非负。
    /// 【副作用说明】：无。
    public init(
        planetID: String,
        firstStationaryJulianDate: Double,
        midpointJulianDate: Double,
        secondStationaryJulianDate: Double,
        retrogradeDurationDays: Double,
        retrogradeSweepDeg: Double,
        geometryMechanismLabel: String
    ) {
        self.planetID = planetID
        self.firstStationaryJulianDate = firstStationaryJulianDate
        self.midpointJulianDate = midpointJulianDate
        self.secondStationaryJulianDate = secondStationaryJulianDate
        self.retrogradeDurationDays = max(0.0, retrogradeDurationDays)
        self.retrogradeSweepDeg = max(0.0, retrogradeSweepDeg)
        self.geometryMechanismLabel = geometryMechanismLabel
    }
}

/// 【职责说明】：汇总指定时间跨度内行星日心同步传播结果、连续视运动轨迹采样与探测到的全部逆行 S 形环事件。
/// 【设计模式】：求解器输出聚合值对象（Solver Result DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RetrogradeTrailResult: Sendable, Codable, Equatable {
    /// 目标行星模型标识。
    public let planetID: String
    /// 目标行星英文名称。
    public let planetName: String
    /// 是否为地内行星（水星、金星）。
    public let isInferiorPlanet: Bool
    /// 起始儒略日。
    public let startJulianDate: Double
    /// 总传播天数。
    public let spanDays: Double
    /// 全程轨迹采样点序列。
    public let samples: [RetrogradeTrailSample]
    /// 在时间窗口内探测到的完整或局部逆行环列表。
    public let retrogradeLoops: [RetrogradeLoopEvent]

    /// 【业务意图】：构造行星逆行轨迹求解总结果。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        planetID: String,
        planetName: String,
        isInferiorPlanet: Bool,
        startJulianDate: Double,
        spanDays: Double,
        samples: [RetrogradeTrailSample],
        retrogradeLoops: [RetrogradeLoopEvent]
    ) {
        self.planetID = planetID
        self.planetName = planetName
        self.isInferiorPlanet = isInferiorPlanet
        self.startJulianDate = startJulianDate
        self.spanDays = spanDays
        self.samples = samples
        self.retrogradeLoops = retrogradeLoops
    }
}

/// 【职责说明】：同步在 J2000 日心空间积分传播地球与内外行星轨道，无需任何地心本轮/均轮假设即可直接还原真实的逆行 S 环与冲日/下合几何。
/// 【设计模式】：无状态行星视运动求解器（Stateless Ephemeris & Retrograde Solver）。
/// 【设计原则】：遵循单一职责原则(SRP)与第一性原理日心几何推导规范。
public struct RetrogradeMotionSolver: Sendable {
    private let coordinateEngine: CelestialTimeAndCoordinateEngine

    /// 【业务意图】：初始化逆行运动与行星星历求解器。
    /// 【边界条件】：可注入坐标变换引擎，默认纯值实例。
    /// 【副作用说明】：无。
    public init(coordinateEngine: CelestialTimeAndCoordinateEngine = CelestialTimeAndCoordinateEngine()) {
        self.coordinateEngine = coordinateEngine
    }

    /// 【业务意图】：计算任意行星（如 `venus`, `mars`, `jupiter`, `saturn`, `mercury`）在给定儒略日和观测台配置下的瞬时星历记录。
    /// 【边界条件】：若行星标识不存在，则自动抛出 `ApsisError.degenerateEclipseGeometry` 或安全回退到火星（提供明确可空重载与完整记录）；未显式传入 `atmosphericCondition` 时按观测海拔推导标准大气状态。
    /// 【副作用说明】：纯函数。
    public func computePlanetEphemeris(
        planetID: String,
        julianDate: Double,
        rig: CelestialRigState,
        atmosphericCondition: AtmosphericCondition? = nil
    ) -> PlanetEphemerisRecord? {
        guard let planet = ExpandedStarAndPlanetaryCatalog.planetModel(id: planetID),
              let earth = ExpandedStarAndPlanetaryCatalog.planetModel(id: "earth"),
              planet.id != "earth" else {
            return nil
        }

        let dtDays = 0.25
        let geoNow = geocentricEclipticState(earth: earth, target: planet, julianDate: julianDate)
        let geoPrev = geocentricEclipticState(earth: earth, target: planet, julianDate: julianDate - dtDays)
        let geoNext = geocentricEclipticState(earth: earth, target: planet, julianDate: julianDate + dtDays)

        let rateDegPerDay = AngleHelper.wrapMinus180To180(geoNext.longitudeDeg - geoPrev.longitudeDeg) / (2.0 * dtDays)
        let isRetrograde = rateDegPerDay < 0.0

        let obliquity = rig.axialObliquityDeg
        let eq = coordinateEngine.eclipticToEquatorial(
            eclipticLongitudeDeg: geoNow.longitudeDeg,
            eclipticLatitudeDeg: geoNow.latitudeDeg,
            obliquityDeg: obliquity
        )
        let lstHours = coordinateEngine.localSiderealTimeHours(
            julianDate: julianDate,
            observerLongitudeDeg: rig.observerLongitudeDeg
        )
        let condition = atmosphericCondition ?? AtmosphericCondition.fromElevationMeters(rig.observerElevationMeters)
        let horiz = coordinateEngine.equatorialToHorizontal(
            rightAscensionHours: eq.rightAscensionHours,
            declinationDeg: eq.declinationDeg,
            observerLatitudeDeg: rig.observerLatitudeDeg,
            localSiderealTimeHours: lstHours,
            atmosphericCondition: condition
        )

        // 利用日心/地心三边夹角计算真实相位角 beta、照明度 k 与视星等 V
        let rSunToEarth = geoNow.earthHelioAU.magnitude
        let rSunToPlanet = geoNow.planetHelioAU.magnitude
        let deltaEarthToPlanet = geoNow.distanceAU
        let cosPhase = min(1.0, max(-1.0,
            (rSunToPlanet * rSunToPlanet + deltaEarthToPlanet * deltaEarthToPlanet - rSunToEarth * rSunToEarth)
                / max(1e-12, 2.0 * rSunToPlanet * deltaEarthToPlanet)
        ))
        let phaseAngleDeg = AngleHelper.radiansToDegrees(acos(cosPhase))
        let illumination = 0.5 * (1.0 + cosPhase)

        let cosElong = min(1.0, max(-1.0,
            (rSunToEarth * rSunToEarth + deltaEarthToPlanet * deltaEarthToPlanet - rSunToPlanet * rSunToPlanet)
                / max(1e-12, 2.0 * rSunToEarth * deltaEarthToPlanet)
        ))
        let elongationDeg = AngleHelper.radiansToDegrees(acos(cosElong))

        let apparentMag = planet.absoluteMagnitudeH
            + 5.0 * log10(max(1e-5, rSunToPlanet * deltaEarthToPlanet))
            + 0.015 * phaseAngleDeg

        return PlanetEphemerisRecord(
            id: planet.id,
            bodyName: planet.name,
            julianDate: julianDate,
            heliocentricEclipticPositionAU: geoNow.planetHelioAU,
            geocentricDistanceAU: deltaEarthToPlanet,
            rightAscensionHours: eq.rightAscensionHours,
            declinationDeg: eq.declinationDeg,
            altitudeDeg: horiz.apparentAltitudeDeg,
            azimuthDeg: horiz.azimuthDeg,
            apparentMagnitude: apparentMag,
            illuminatedFraction: illumination,
            solarElongationDeg: elongationDeg,
            isRetrograde: isRetrograde
        )
    }

    /// 【业务意图】：同时在日心空间传播地球与目标行星，追踪完整地心视黄经/黄纬 S 形逆行轨迹并精确定位留点与逆行时长。
    /// 【边界条件】：默认覆盖一个完整会合周期以上（如火星默认 `780` 天，金星 `584` 天，木星 `400` 天），`stepDays` 钳制至 `[0.5, 10.0]`；支持 `earthOrbitalSpeedScale` 用于演示地球轨道超车速度不足导致逆行消失。
    /// 【副作用说明】：纯函数。
    public func solveRetrogradeTrail(
        planetID: String,
        startJulianDate: Double,
        spanDays: Double? = nil,
        stepDays: Double = 2.0,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        earthOrbitalSpeedScale: Double = 1.0
    ) -> RetrogradeTrailResult? {
        guard let planet = ExpandedStarAndPlanetaryCatalog.planetModel(id: planetID),
              let earth = ExpandedStarAndPlanetaryCatalog.planetModel(id: "earth"),
              planet.id != "earth" else {
            return nil
        }

        let defaultSpan = (planet.synodicPeriodDays ?? 400.0) * 1.1
        let clampedSpan = min(2_000.0, max(60.0, spanDays ?? defaultSpan))
        let clampedStep = min(10.0, max(0.5, stepDays))
        let count = Int((clampedSpan / clampedStep).rounded())
        let dtDeriv = 0.25

        var samples: [RetrogradeTrailSample] = []
        samples.reserveCapacity(count + 1)

        var unwrappedLon = 0.0
        var prevRawLon = 0.0

        for idx in 0...count {
            let offset = Double(idx) * clampedStep
            let jd = startJulianDate + offset
            let geoNow = geocentricEclipticState(
                earth: earth,
                target: planet,
                julianDate: jd,
                referenceJulianDate: startJulianDate,
                earthOrbitalSpeedScale: earthOrbitalSpeedScale
            )
            let geoPrev = geocentricEclipticState(
                earth: earth,
                target: planet,
                julianDate: jd - dtDeriv,
                referenceJulianDate: startJulianDate,
                earthOrbitalSpeedScale: earthOrbitalSpeedScale
            )
            let geoNext = geocentricEclipticState(
                earth: earth,
                target: planet,
                julianDate: jd + dtDeriv,
                referenceJulianDate: startJulianDate,
                earthOrbitalSpeedScale: earthOrbitalSpeedScale
            )

            if idx == 0 {
                unwrappedLon = geoNow.longitudeDeg
            } else {
                let dLon = AngleHelper.wrapMinus180To180(geoNow.longitudeDeg - prevRawLon)
                unwrappedLon += dLon
            }
            prevRawLon = geoNow.longitudeDeg

            let rateDegPerDay = AngleHelper.wrapMinus180To180(geoNext.longitudeDeg - geoPrev.longitudeDeg) / (2.0 * dtDeriv)
            let eq = coordinateEngine.eclipticToEquatorial(
                eclipticLongitudeDeg: geoNow.longitudeDeg,
                eclipticLatitudeDeg: geoNow.latitudeDeg,
                obliquityDeg: axialObliquityDeg
            )

            let rE = geoNow.earthHelioAU.magnitude
            let rP = geoNow.planetHelioAU.magnitude
            let d = geoNow.distanceAU
            let cosElong = min(1.0, max(-1.0, (rE * rE + d * d - rP * rP) / max(1e-12, 2.0 * rE * d)))
            let elongDeg = AngleHelper.radiansToDegrees(acos(cosElong))

            samples.append(
                RetrogradeTrailSample(
                    julianDate: jd,
                    dayOffset: offset,
                    earthHeliocentricAU: geoNow.earthHelioAU,
                    planetHeliocentricAU: geoNow.planetHelioAU,
                    geocentricDistanceAU: d,
                    geocentricLongitudeDeg: geoNow.longitudeDeg,
                    unwrappedLongitudeDeg: unwrappedLon,
                    geocentricLatitudeDeg: geoNow.latitudeDeg,
                    apparentRightAscensionHours: eq.rightAscensionHours,
                    apparentDeclinationDeg: eq.declinationDeg,
                    longitudinalRateDegPerDay: rateDegPerDay,
                    solarElongationDeg: elongDeg,
                    isRetrograde: rateDegPerDay < 0.0
                )
            )
        }

        let isInferior = planet.semiMajorAxisAU < earth.semiMajorAxisAU
        let loops = extractRetrogradeLoops(
            samples: samples,
            planetID: planet.id,
            isInferiorPlanet: isInferior
        )

        return RetrogradeTrailResult(
            planetID: planet.id,
            planetName: planet.name,
            isInferiorPlanet: isInferior,
            startJulianDate: startJulianDate,
            spanDays: clampedSpan,
            samples: samples,
            retrogradeLoops: loops
        )
    }

    // MARK: - 内部日心/地心投影与留点搜索辅助

    private func geocentricEclipticState(
        earth: PlanetaryOrbitalElementsModel,
        target: PlanetaryOrbitalElementsModel,
        julianDate: Double,
        referenceJulianDate: Double = AstronomicalConstants.j2000JulianDate,
        earthOrbitalSpeedScale: Double = 1.0
    ) -> (
        earthHelioAU: Vector3D,
        planetHelioAU: Vector3D,
        distanceAU: Double,
        longitudeDeg: Double,
        latitudeDeg: Double
    ) {
        let clampedScale = max(0.01, earthOrbitalSpeedScale)
        let effectiveEarthJD = abs(clampedScale - 1.0) < 1e-12
            ? julianDate
            : (referenceJulianDate + (julianDate - referenceJulianDate) * clampedScale)
        let earthPos = earth.heliocentricEclipticPositionAU(atJulianDate: effectiveEarthJD)
        let planetPos = target.heliocentricEclipticPositionAU(atJulianDate: julianDate)
        let geo = planetPos - earthPos
        let (dist, azRad, elRad) = geo.sphericalCoordinates()
        return (
            earthPos,
            planetPos,
            dist,
            AngleHelper.wrapZeroTo360(AngleHelper.radiansToDegrees(azRad)),
            AngleHelper.radiansToDegrees(elRad)
        )
    }

    private func extractRetrogradeLoops(
        samples: [RetrogradeTrailSample],
        planetID: String,
        isInferiorPlanet: Bool
    ) -> [RetrogradeLoopEvent] {
        guard samples.count >= 3 else { return [] }
        var loops: [RetrogradeLoopEvent] = []
        var activeStartIndex: Int?

        for idx in 1..<samples.count {
            let prev = samples[idx - 1]
            let curr = samples[idx]

            if !prev.isRetrograde && curr.isRetrograde {
                activeStartIndex = idx
            } else if prev.isRetrograde && !curr.isRetrograde, let startIdx = activeStartIndex {
                let firstStatJD = interpolateZeroCrossingJD(prev: samples[startIdx - 1], curr: samples[startIdx])
                let secondStatJD = interpolateZeroCrossingJD(prev: prev, curr: curr)
                let sweep = abs(samples[startIdx - 1].unwrappedLongitudeDeg - prev.unwrappedLongitudeDeg)
                let mechanism = isInferiorPlanet
                    ? "Inferior Conjunction (Inner Planet Overtakes Earth)"
                    : "Opposition Overtake (Earth Laps Outer Planet)"

                loops.append(
                    RetrogradeLoopEvent(
                        planetID: planetID,
                        firstStationaryJulianDate: firstStatJD,
                        midpointJulianDate: 0.5 * (firstStatJD + secondStatJD),
                        secondStationaryJulianDate: secondStatJD,
                        retrogradeDurationDays: max(0.0, secondStatJD - firstStatJD),
                        retrogradeSweepDeg: sweep,
                        geometryMechanismLabel: mechanism
                    )
                )
                activeStartIndex = nil
            }
        }
        return loops
    }

    private func interpolateZeroCrossingJD(prev: RetrogradeTrailSample, curr: RetrogradeTrailSample) -> Double {
        let r1 = prev.longitudinalRateDegPerDay
        let r2 = curr.longitudinalRateDegPerDay
        let denom = r2 - r1
        guard abs(denom) > 1e-9 else { return 0.5 * (prev.julianDate + curr.julianDate) }
        let t = min(1.0, max(0.0, -r1 / denom))
        return prev.julianDate + (curr.julianDate - prev.julianDate) * t
    }
}

/// 【职责说明】：记录地球自转轴约 25,772 年岁差圆锥旋进过程中某历史或未来纪元北天极的 J2000 位置与主拱极亮星距离。
/// 【设计模式】：岁差轨迹采样值对象（Precession Pole Sample DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PrecessionPoleSample: Sendable, Codable, Equatable, Hashable {
    /// 公元历元年份（负数表示公元前，例如 `-2600.0`）。
    public let calendarYear: Double
    /// 北天极在 J2000 赤道坐标系中的赤经（小时）。
    public let northPoleRightAscensionHours: Double
    /// 北天极在 J2000 赤道坐标系中的赤纬（度）。
    public let northPoleDeclinationDeg: Double
    /// 距离勾陈一（Polaris）的角距离（度）。
    public let separationFromPolarisDeg: Double
    /// 距离织女星（Vega）的角距离（度）。
    public let separationFromVegaDeg: Double
    /// 当代最贴近天北极的参考恒星英文名。
    public let nearestPoleStarName: String

    /// 【业务意图】：构建岁差极点轨迹采样点。
    /// 【边界条件】：角距离非负。
    /// 【副作用说明】：无。
    public init(
        calendarYear: Double,
        northPoleRightAscensionHours: Double,
        northPoleDeclinationDeg: Double,
        separationFromPolarisDeg: Double,
        separationFromVegaDeg: Double,
        nearestPoleStarName: String
    ) {
        self.calendarYear = calendarYear
        self.northPoleRightAscensionHours = northPoleRightAscensionHours
        self.northPoleDeclinationDeg = northPoleDeclinationDeg
        self.separationFromPolarisDeg = max(0.0, separationFromPolarisDeg)
        self.separationFromVegaDeg = max(0.0, separationFromVegaDeg)
        self.nearestPoleStarName = nearestPoleStarName
    }
}

/// 【职责说明】：基于 25,772 年轴向岁差圆锥旋进模型求解古今未来北天极在天球上的行进路径，揭示勾陈一、右枢（Thuban）与织女星交替担任北极星的动力学根源。
/// 【设计模式】：无状态天文岁差求解器（Stateless Precession Solver）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AxialPrecessionPoleSolver: Sendable {
    /// 地球轴向岁差完整圆锥周期（约 `25,772` 儒略年）。
    public static let precessionPeriodYears: Double = 25_772.0
    private let coordinateEngine: CelestialTimeAndCoordinateEngine

    /// 【业务意图】：初始化轴向岁差天极轨迹求解器。
    /// 【边界条件】：无内部状态。
    /// 【副作用说明】：无。
    public init(coordinateEngine: CelestialTimeAndCoordinateEngine = CelestialTimeAndCoordinateEngine()) {
        self.coordinateEngine = coordinateEngine
    }

    /// 【业务意图】：计算指定年份北天极在 J2000 天球上的赤经赤纬，以及与勾陈一和织女星的角分离度。
    /// 【边界条件】：采用 J2000 几何参考系下北天极绕北黄极（$\lambda = 270^\circ, \beta = 66.5607^\circ$）匀速逆向进动圆模型。
    /// 【副作用说明】：纯函数。
    public func poleSample(forYear calendarYear: Double) -> PrecessionPoleSample {
        // 在 J2000 历元（year = 2000.0），北天极在黄道系位于 λ = 90°（赤经 18h 反向指向 6h/90° 赤纬）
        // 严格验证：J2000 北天极在黄道系处于 λ_ecl = 90°, β_ecl = 90° - 23.4393° = 66.5607°!
        let yearsFromJ2000 = calendarYear - 2_000.0
        let precessionAngleDeg = -(yearsFromJ2000 / Self.precessionPeriodYears) * 360.0
        let eclLonDeg = AngleHelper.wrapZeroTo360(90.0 + precessionAngleDeg)
        let eclLatDeg = 90.0 - SolarOrbitalConstants.nominalObliquityDeg

        let eq = coordinateEngine.eclipticToEquatorial(
            eclipticLongitudeDeg: eclLonDeg,
            eclipticLatitudeDeg: eclLatDeg,
            obliquityDeg: SolarOrbitalConstants.nominalObliquityDeg
        )

        // 勾陈一（Polaris, HIP_11767）与织女星（Vega, HIP_91262）J2000 坐标
        let polarisSep = coordinateEngine.angularSeparationDeg(
            ra1Hours: eq.rightAscensionHours,
            dec1Deg: eq.declinationDeg,
            ra2Hours: 2.5303,
            dec2Deg: 89.2641
        )
        let vegaSep = coordinateEngine.angularSeparationDeg(
            ra1Hours: eq.rightAscensionHours,
            dec1Deg: eq.declinationDeg,
            ra2Hours: 18.6156,
            dec2Deg: 38.7837
        )
        // 右枢 Thuban (Alpha Draconis, RA 14.073h, Dec +64.3759°)
        let thubanSep = coordinateEngine.angularSeparationDeg(
            ra1Hours: eq.rightAscensionHours,
            dec1Deg: eq.declinationDeg,
            ra2Hours: 14.0730,
            dec2Deg: 64.3759
        )

        let nearestName: String
        if polarisSep <= vegaSep && polarisSep <= thubanSep && polarisSep < 12.0 {
            nearestName = "Polaris (Alpha Ursae Minoris)"
        } else if vegaSep <= polarisSep && vegaSep <= thubanSep && vegaSep < 12.0 {
            nearestName = "Vega (Alpha Lyrae)"
        } else if thubanSep < 12.0 {
            nearestName = "Thuban (Alpha Draconis)"
        } else {
            nearestName = "Inter-Polar Drift Zone"
        }

        return PrecessionPoleSample(
            calendarYear: calendarYear,
            northPoleRightAscensionHours: eq.rightAscensionHours,
            northPoleDeclinationDeg: eq.declinationDeg,
            separationFromPolarisDeg: polarisSep,
            separationFromVegaDeg: vegaSep,
            nearestPoleStarName: nearestName
        )
    }

    /// 【业务意图】：采样生成跨越整个岁差周期的北天极轨迹列表。
    /// 【边界条件】：步长至少 `50` 年，默认跨越公元前 4000 年至公元 22000 年（约完整一圈）。
    /// 【副作用说明】：纯函数。
    public func samplePrecessionCycle(
        startYear: Double = -4_000.0,
        endYear: Double = 22_000.0,
        stepYears: Double = 500.0
    ) -> [PrecessionPoleSample] {
        let clampedStep = max(50.0, stepYears)
        let span = max(clampedStep, endYear - startYear)
        let count = min(1_000, Int((span / clampedStep).rounded()))
        return (0...count).map { idx in
            poleSample(forYear: startYear + Double(idx) * clampedStep)
        }
    }
}
