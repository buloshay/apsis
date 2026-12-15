import Foundation

/// 【职责说明】：描述基于黑体辐射定律与 Ballesteros 经验关系的恒星色温、B-V 色指数、维恩峰值波长与 sRGB 色值采样结果。
/// 【设计模式】：不可变光学色彩值对象（Optical Colorimetry DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct BlackbodyColorSample: Sendable, Codable, Equatable, Hashable {
    /// 约翰逊 $B - V$ 色指数。
    public let colorIndexBV: Double
    /// 有效表面温度 $T_{\mathrm{eff}}$（开尔文 $\mathrm{K}$）。
    public let temperatureKelvin: Double
    /// 维恩位移定律估算的黑体辐射光谱峰值波长（$\mathrm{nm}$）。
    public let peakWavelengthNanometers: Double
    /// CIE 1931 二度视场色度坐标 `(x, y)`。
    public let chromaticityXY: Vector2D
    /// 归一化线性 sRGB 三原色分量（`0.0 ~ 1.0`）。
    public let linearRGB: Vector3D
    /// 经 IEC 61966-2-1 伽马编码后的标准 sRGB 三原色分量（`0.0 ~ 1.0`）。
    public let sRGB: Vector3D
    /// 六位十六进制 sRGB 颜色串（例如 `"#FFE5A3"`）。
    public let hexString: String
    /// 最接近的 MK 光谱大类。
    public let spectralClass: SpectralClass

    /// 【业务意图】：构建黑体辐射色彩分析结果。
    /// 【边界条件】：所有色度与 RGB 分量钳制在 `[0.0, 1.0]` 区间。
    /// 【副作用说明】：无。
    public init(
        colorIndexBV: Double,
        temperatureKelvin: Double,
        peakWavelengthNanometers: Double,
        chromaticityXY: Vector2D,
        linearRGB: Vector3D,
        sRGB: Vector3D,
        hexString: String,
        spectralClass: SpectralClass
    ) {
        self.colorIndexBV = colorIndexBV
        self.temperatureKelvin = max(1000.0, temperatureKelvin)
        self.peakWavelengthNanometers = max(10.0, peakWavelengthNanometers)
        self.chromaticityXY = chromaticityXY
        self.linearRGB = linearRGB
        self.sRGB = Vector3D(
            x: min(1.0, max(0.0, sRGB.x)),
            y: min(1.0, max(0.0, sRGB.y)),
            z: min(1.0, max(0.0, sRGB.z))
        )
        self.hexString = hexString
        self.spectralClass = spectralClass
    }
}

/// 【职责说明】：实现恒星 B-V 色指数、开尔文黑体有效温度与 CIE 1931 / sRGB 色彩空间的双向精确物理映射。
/// 【设计模式】：无状态色彩空间变换引擎（Stateless Colorimetry Mapper）。
/// 【设计原则】：遵循单一职责原则(SRP)与热辐射物理学严谨性。
public enum BlackbodyColorMapper {
    /// 维恩位移常数 $b \approx 2.897771955 \times 10^6\ \mathrm{nm\cdot K}$。
    public static let wienDisplacementNmKelvin: Double = 2_897_771.955

    /// 【业务意图】：利用 Ballesteros 经验公式从恒星 $B - V$ 色指数反演有效表面温度（$\mathrm{K}$）。
    /// 【边界条件】：支持 $B-V \in [-0.45, +2.35]$；超出范围安全钳制避免负温度奇异。
    /// 【副作用说明】：纯数学函数。
    public static func temperatureKelvin(fromColorIndexBV bv: Double) -> Double {
        let clampedBV = min(2.35, max(-0.45, bv))
        let term1 = 1.0 / (0.92 * clampedBV + 1.70)
        let term2 = 1.0 / (0.92 * clampedBV + 0.62)
        return 4_600.0 * (term1 + term2)
    }

    /// 【业务意图】：精确求逆 Ballesteros 方程，从有效黑体温度（$\mathrm{K}$）计算对应的约翰逊 $B - V$ 色指数。
    /// 【边界条件】：输入温度钳制至 `[2_200 K, 48_000 K]`，取正物理支根（$0.92(B-V) > -0.62$）。
    /// 【副作用说明】：纯数学函数。
    public static func colorIndexBV(fromTemperatureKelvin kelvin: Double) -> Double {
        let t = min(48_000.0, max(2_200.0, kelvin))
        let k = t / 4_600.0
        let a = k
        let b = 2.32 * k - 2.0
        let c = 1.054 * k - 2.32
        let roots = PolynomialSolver.solveQuadraticReal(a: a, b: b, c: c)
        let physicalU = roots.last(where: { $0 > -0.619 }) ?? (roots.last ?? 0.0)
        return min(2.35, max(-0.45, physicalU / 0.92))
    }

    /// 【业务意图】：利用 Kim 等人（2002）分段三次多项式计算普朗克轨迹在 CIE 1931 色度图上的 `(x, y)` 坐标。
    /// 【边界条件】：支持 `[1_667 K, 50_000 K]`，涵盖红巨星至 O 型炽热蓝超巨星全谱段。
    /// 【副作用说明】：纯函数。
    public static func planckianChromaticityXY(fromTemperatureKelvin kelvin: Double) -> Vector2D {
        let t = min(50_000.0, max(1_667.0, kelvin))
        let invT = 1.0 / t
        let invT2 = invT * invT
        let invT3 = invT2 * invT

        let xc: Double
        if t <= 4_000.0 {
            xc = -0.2661239e9 * invT3 - 0.2343589e6 * invT2 + 0.8776956e3 * invT + 0.179910
        } else {
            xc = -3.0258469e9 * invT3 + 2.1070379e6 * invT2 + 0.2226347e3 * invT + 0.240390
        }

        let xc2 = xc * xc
        let xc3 = xc2 * xc
        let yc: Double
        if t <= 2_222.0 {
            yc = -1.1063814 * xc3 - 1.34811020 * xc2 + 2.18555832 * xc - 0.20219683
        } else if t <= 4_000.0 {
            yc = -0.9549476 * xc3 - 1.37418593 * xc2 + 2.09137015 * xc - 0.16748867
        } else {
            yc = 3.0817580 * xc3 - 5.87338670 * xc2 + 3.75112997 * xc - 0.37001483
        }
        return Vector2D(x: xc, y: yc)
    }

    /// 【业务意图】：将温度或色指数转化为经 CIE XYZ 矩阵与 D65 伽马校正的标准 sRGB 色彩及峰值波长报告。
    /// 【边界条件】：内部对超出色域的极高温度（$> 15,000\ \mathrm{K}$）采用通道保色相裁剪并归一化至最大亮度 `1.0`。
    /// 【副作用说明】：纯函数。
    public static func mapTemperature(_ kelvin: Double) -> BlackbodyColorSample {
        let clampedT = min(50_000.0, max(1_667.0, kelvin))
        let bv = colorIndexBV(fromTemperatureKelvin: clampedT)
        return buildColorSample(temperatureKelvin: clampedT, colorIndexBV: bv)
    }

    /// 【业务意图】：根据恒星 $B - V$ 色指数生成精确的黑体辐射色彩快照。
    /// 【边界条件】：自动钳制极端红移或超热蓝巨星边界。
    /// 【副作用说明】：纯函数。
    public static func mapColorIndexBV(_ bv: Double) -> BlackbodyColorSample {
        let t = temperatureKelvin(fromColorIndexBV: bv)
        return buildColorSample(temperatureKelvin: t, colorIndexBV: bv)
    }

    /// 【业务意图】：由 sRGB 颜色反向估算相关黑体色温（McCamy 三次式逆推），方便在 UI 色盘交互中读出对应恒星温度。
    /// 【边界条件】：无彩色纯黑输入安全退回太阳基准 `5778 K`。
    /// 【副作用说明】：纯函数。
    public static func estimatedTemperatureKelvin(fromSRGB srgb: Vector3D) -> Double {
        let r = sRGBToLinear(min(1.0, max(0.0, srgb.x)))
        let g = sRGBToLinear(min(1.0, max(0.0, srgb.y)))
        let b = sRGBToLinear(min(1.0, max(0.0, srgb.z)))

        let xVal = 0.4124564 * r + 0.3575761 * g + 0.1804375 * b
        let yVal = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b
        let zVal = 0.0193339 * r + 0.1191920 * g + 0.9503041 * b
        let sum = xVal + yVal + zVal
        guard sum > 1e-6 else { return 5_778.0 }

        let xChrom = xVal / sum
        let yChrom = yVal / sum
        let n = (xChrom - 0.3320) / max(1e-4, 0.1858 - yChrom)
        let cct = 449.0 * n * n * n + 3525.0 * n * n + 6823.3 * n + 5520.33
        return min(50_000.0, max(1_667.0, cct))
    }

    /// 【业务意图】：根据表面有效温度划分摩根-基南 MK 光谱主分类。
    /// 【边界条件】：遵循 IAU 光谱温标界限。
    /// 【副作用说明】：纯函数。
    public static func spectralClass(forTemperatureKelvin kelvin: Double) -> SpectralClass {
        switch kelvin {
        case 30_000.0...: return .O
        case 10_000.0..<30_000.0: return .B
        case 7_500.0..<10_000.0: return .A
        case 6_000.0..<7_500.0: return .F
        case 5_200.0..<6_000.0: return .G
        case 3_700.0..<5_200.0: return .K
        default: return .M
        }
    }

    // MARK: - 内部色度矩阵辅助

    private static func buildColorSample(temperatureKelvin t: Double, colorIndexBV bv: Double) -> BlackbodyColorSample {
        let xy = planckianChromaticityXY(fromTemperatureKelvin: t)
        let yLum = 1.0
        let xXYZ = (xy.x / max(1e-6, xy.y)) * yLum
        let zXYZ = ((1.0 - xy.x - xy.y) / max(1e-6, xy.y)) * yLum

        // CIE XYZ -> 线性 sRGB (D65) 标准转换矩阵
        var lr = 3.2404542 * xXYZ - 1.5371385 * yLum - 0.4985314 * zXYZ
        var lg = -0.9692660 * xXYZ + 1.8760108 * yLum + 0.0415560 * zXYZ
        var lb = 0.0556434 * xXYZ - 0.2040259 * yLum + 1.0572252 * zXYZ

        lr = max(0.0, lr)
        lg = max(0.0, lg)
        lb = max(0.0, lb)
        let peak = max(lr, lg, lb, 1e-9)
        let normLinear = Vector3D(x: lr / peak, y: lg / peak, z: lb / peak)

        let sr = linearToSRGB(normLinear.x)
        let sg = linearToSRGB(normLinear.y)
        let sb = linearToSRGB(normLinear.z)
        let srgbVec = Vector3D(x: sr, y: sg, z: sb)

        let rInt = Int((sr * 255.0).rounded())
        let gInt = Int((sg * 255.0).rounded())
        let bInt = Int((sb * 255.0).rounded())
        let hex = String(format: "#%02X%02X%02X", min(255, max(0, rInt)), min(255, max(0, gInt)), min(255, max(0, bInt)))
        let peakNm = wienDisplacementNmKelvin / t

        return BlackbodyColorSample(
            colorIndexBV: bv,
            temperatureKelvin: t,
            peakWavelengthNanometers: peakNm,
            chromaticityXY: xy,
            linearRGB: normLinear,
            sRGB: srgbVec,
            hexString: hex,
            spectralClass: spectralClass(forTemperatureKelvin: t)
        )
    }

    private static func linearToSRGB(_ c: Double) -> Double {
        let clamped = min(1.0, max(0.0, c))
        if clamped <= 0.0031308 {
            return 12.92 * clamped
        }
        return 1.055 * pow(clamped, 1.0 / 2.4) - 0.055
    }

    private static func sRGBToLinear(_ c: Double) -> Double {
        if c <= 0.04045 {
            return c / 12.92
        }
        return pow((c + 0.055) / 1.055, 2.4)
    }
}

/// 【职责说明】：描述 JPL Standish J2000 行星平开普勒六根数及其每世纪线性摄动变化率与光度反照物理参数。
/// 【设计模式】：天文历表模型实体（Ephemeris Model Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PlanetaryOrbitalElementsModel: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 行星唯一小写标识（如 `"mercury"`, `"mars"`, `"saturn"`）。
    public let id: String
    /// 英文标准行星名称。
    public let name: String
    /// 太阳系次序编号（1 = Mercury ... 6 = Saturn）。
    public let planetOrder: Int
    /// J2000 半长轴 $a_0$（$\mathrm{AU}$）。
    public let semiMajorAxisAU: Double
    /// 半长轴每儒略世纪变化率 $\dot{a}$（$\mathrm{AU/cty}$）。
    public let semiMajorAxisRatePerCentury: Double
    /// J2000 轨道离心率 $e_0$。
    public let eccentricity: Double
    /// 离心率每世纪变化率 $\dot{e}$（$\mathrm{/cty}$）。
    public let eccentricityRatePerCentury: Double
    /// J2000 轨道倾角 $I_0$（度）。
    public let inclinationDeg: Double
    /// 轨道倾角每世纪变化率 $\dot{I}$（度/世纪）。
    public let inclinationRateDegPerCentury: Double
    /// J2000 平黄经 $L_0$（度）。
    public let meanLongitudeDeg: Double
    /// 平黄经每世纪变化率 $\dot{L}$（度/世纪）。
    public let meanLongitudeRateDegPerCentury: Double
    /// J2000 近日点黄经 $\varpi_0$（度）。
    public let longitudeOfPerihelionDeg: Double
    /// 近日点黄经每世纪进动率 $\dot{\varpi}$（度/世纪）。
    public let longitudeOfPerihelionRateDegPerCentury: Double
    /// J2000 升交点黄经 $\Omega_0$（度）。
    public let longitudeOfAscendingNodeDeg: Double
    /// 升交点黄经每世纪进动率 $\dot{\Omega}$（度/世纪）。
    public let longitudeOfAscendingNodeRateDegPerCentury: Double
    /// 行星赤道半径（$\mathrm{km}$）。
    public let equatorialRadiusKm: Double
    /// 绝对星等基准常数 $H$（$1\ \mathrm{AU}$ 零相位角处视星等）。
    public let absoluteMagnitudeH: Double
    /// 十六进制视觉渲染主色。
    public let accentHexColor: String
    /// 英文行星概述。
    public let summary: String

    /// 【业务意图】：构建行星 J2000 平根数及世纪摄动率模型。
    /// 【边界条件】：离心率与半径非负。
    /// 【副作用说明】：无。
    public init(
        id: String,
        name: String,
        planetOrder: Int,
        semiMajorAxisAU: Double,
        semiMajorAxisRatePerCentury: Double,
        eccentricity: Double,
        eccentricityRatePerCentury: Double,
        inclinationDeg: Double,
        inclinationRateDegPerCentury: Double,
        meanLongitudeDeg: Double,
        meanLongitudeRateDegPerCentury: Double,
        longitudeOfPerihelionDeg: Double,
        longitudeOfPerihelionRateDegPerCentury: Double,
        longitudeOfAscendingNodeDeg: Double,
        longitudeOfAscendingNodeRateDegPerCentury: Double,
        equatorialRadiusKm: Double,
        absoluteMagnitudeH: Double,
        accentHexColor: String,
        summary: String
    ) {
        self.id = id
        self.name = name
        self.planetOrder = planetOrder
        self.semiMajorAxisAU = max(0.05, semiMajorAxisAU)
        self.semiMajorAxisRatePerCentury = semiMajorAxisRatePerCentury
        self.eccentricity = max(0.0, eccentricity)
        self.eccentricityRatePerCentury = eccentricityRatePerCentury
        self.inclinationDeg = inclinationDeg
        self.inclinationRateDegPerCentury = inclinationRateDegPerCentury
        self.meanLongitudeDeg = meanLongitudeDeg
        self.meanLongitudeRateDegPerCentury = meanLongitudeRateDegPerCentury
        self.longitudeOfPerihelionDeg = longitudeOfPerihelionDeg
        self.longitudeOfPerihelionRateDegPerCentury = longitudeOfPerihelionRateDegPerCentury
        self.longitudeOfAscendingNodeDeg = longitudeOfAscendingNodeDeg
        self.longitudeOfAscendingNodeRateDegPerCentury = longitudeOfAscendingNodeRateDegPerCentury
        self.equatorialRadiusKm = max(100.0, equatorialRadiusKm)
        self.absoluteMagnitudeH = absoluteMagnitudeH
        self.accentHexColor = accentHexColor
        self.summary = summary
    }

    /// 【业务意图】：求解任意给定儒略日时刻行星在 J2000 日心黄道直角坐标系中的三维位置（$\mathrm{AU}$）与轨道半径。
    /// 【边界条件】：内部采用牛顿法以 $10^{-12}$ 弧度精度求解开普勒方程 $M = E - e\sin E$，含木星/土星摄动余项说明范围。
    /// 【副作用说明】：纯函数，无副作用。
    public func heliocentricEclipticPositionAU(atJulianDate julianDate: Double) -> Vector3D {
        let tCenturies = (julianDate - AstronomicalConstants.j2000JulianDate) / 36_525.0
        let a = max(0.05, semiMajorAxisAU + semiMajorAxisRatePerCentury * tCenturies)
        let e = min(0.95, max(0.0, eccentricity + eccentricityRatePerCentury * tCenturies))
        let iRad = AngleHelper.degreesToRadians(inclinationDeg + inclinationRateDegPerCentury * tCenturies)
        let lonMean = meanLongitudeDeg + meanLongitudeRateDegPerCentury * tCenturies
        let varpi = longitudeOfPerihelionDeg + longitudeOfPerihelionRateDegPerCentury * tCenturies
        let omegaNode = longitudeOfAscendingNodeDeg + longitudeOfAscendingNodeRateDegPerCentury * tCenturies

        let argPeriapsisRad = AngleHelper.degreesToRadians(varpi - omegaNode)
        let nodeRad = AngleHelper.degreesToRadians(omegaNode)
        let meanAnomalyRad = AngleHelper.degreesToRadians(AngleHelper.wrapZeroTo360(lonMean - varpi))

        let eccentricAnomalyRad = solveEllipticKepler(meanAnomalyRad: meanAnomalyRad, eccentricity: e)
        let xPrime = a * (cos(eccentricAnomalyRad) - e)
        let yPrime = a * sqrt(max(0.0, 1.0 - e * e)) * sin(eccentricAnomalyRad)

        let cosW = cos(argPeriapsisRad)
        let sinW = sin(argPeriapsisRad)
        let cosO = cos(nodeRad)
        let sinO = sin(nodeRad)
        let cosI = cos(iRad)
        let sinI = sin(iRad)

        let xEcl = (cosW * cosO - sinW * sinO * cosI) * xPrime + (-sinW * cosO - cosW * sinO * cosI) * yPrime
        let yEcl = (cosW * sinO + sinW * cosO * cosI) * xPrime + (-sinW * sinO + cosW * cosO * cosI) * yPrime
        let zEcl = (sinW * sinI) * xPrime + (cosW * sinI) * yPrime

        return Vector3D(x: xEcl, y: yEcl, z: zEcl)
    }

    /// 【业务意图】：估算给定行星相对于太阳和地球的理论恒星公转周期与会合周期（天）。
    /// 【边界条件】：基于开普勒第三定律 $T = a^{3/2}$ 年；地球本身会合周期返回 `nil`。
    /// 【副作用说明】：纯函数。
    public var siderealPeriodDays: Double {
        pow(semiMajorAxisAU, 1.5) * 365.256_363
    }

    /// 【业务意图】：求解相对地球的会合周期（Synodic Period，单位：天）。
    /// 【边界条件】：当行星为地球时返回 `nil`。
    /// 【副作用说明】：纯函数。
    public var synodicPeriodDays: Double? {
        guard id != "earth" else { return nil }
        let earthPeriod = 365.256_363
        let diff = abs((1.0 / earthPeriod) - (1.0 / siderealPeriodDays))
        guard diff > 1e-12 else { return nil }
        return 1.0 / diff
    }

    private func solveEllipticKepler(meanAnomalyRad: Double, eccentricity: Double) -> Double {
        let m = AngleHelper.wrapMinusPiToPi(meanAnomalyRad)
        var eCurr = m + eccentricity * sin(m)
        for _ in 0..<24 {
            let f = eCurr - eccentricity * sin(eCurr) - m
            let fp = 1.0 - eccentricity * cos(eCurr)
            let delta = f / max(1e-12, fp)
            eCurr -= delta
            if abs(delta) < 1e-12 {
                break
            }
        }
        return eCurr
    }
}

/// 【职责说明】：在 `CelestialReferenceCatalog` 42 颗基础星表之上补充 86+ 颗 J2000 真实导航与星座骨架亮星、16 座经典完整星座连线以及太阳系六大行星 J2000 平根数历表。
/// 【设计模式】：静态扩展星表与行星目录（Expanded Embedded Astronomical Catalog）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)，保证 100% 离线确定性与星点连线引用完整性。
public enum ExpandedStarAndPlanetaryCatalog {
    /// 新增 106 颗覆盖南北天球与黄道带 16 座主星座的真实 J2000 Hipparcos 亮星记录。
    public static let additionalBrightStars: [StarCatalogEntry] = [
        // Scorpius (SCO)
        StarCatalogEntry(id: "HIP_78401", properName: "Dschubba", bayerDesignation: "Delta Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 16.0056, declinationDeg: -22.6217, apparentMagnitude: 2.29, colorIndexBV: -0.12, spectralClass: .B, distanceLightYears: 491.0),
        StarCatalogEntry(id: "HIP_78820", properName: "Acrab", bayerDesignation: "Beta1 Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 16.0906, declinationDeg: -19.8054, apparentMagnitude: 2.56, colorIndexBV: -0.07, spectralClass: .B, distanceLightYears: 404.0),
        StarCatalogEntry(id: "HIP_78265", properName: "Fang", bayerDesignation: "Pi Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 15.9809, declinationDeg: -26.1141, apparentMagnitude: 2.89, colorIndexBV: -0.19, spectralClass: .B, distanceLightYears: 590.0),
        StarCatalogEntry(id: "HIP_81266", properName: "Paikauhale", bayerDesignation: "Tau Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 16.5980, declinationDeg: -28.2160, apparentMagnitude: 2.82, colorIndexBV: -0.25, spectralClass: .B, distanceLightYears: 470.0),
        StarCatalogEntry(id: "HIP_82396", properName: "Larawag", bayerDesignation: "Epsilon Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 16.8361, declinationDeg: -34.2932, apparentMagnitude: 2.29, colorIndexBV: 1.15, spectralClass: .K, distanceLightYears: 63.7),
        StarCatalogEntry(id: "HIP_85927", properName: "Shaula", bayerDesignation: "Lambda Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 17.5601, declinationDeg: -37.1038, apparentMagnitude: 1.62, colorIndexBV: -0.22, spectralClass: .B, distanceLightYears: 570.0),
        StarCatalogEntry(id: "HIP_86228", properName: "Sargas", bayerDesignation: "Theta Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 17.6219, declinationDeg: -42.9978, apparentMagnitude: 1.86, colorIndexBV: 0.41, spectralClass: .F, distanceLightYears: 300.0),
        StarCatalogEntry(id: "HIP_86670", properName: "Girtab", bayerDesignation: "Kappa Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 17.7082, declinationDeg: -39.0300, apparentMagnitude: 2.39, colorIndexBV: -0.22, spectralClass: .B, distanceLightYears: 480.0),
        StarCatalogEntry(id: "HIP_87073", properName: "Iota1 Scorpii", bayerDesignation: "Iota1 Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 17.7932, declinationDeg: -40.1270, apparentMagnitude: 2.99, colorIndexBV: 0.51, spectralClass: .F, distanceLightYears: 1900.0),
        StarCatalogEntry(id: "HIP_85696", properName: "Lesath", bayerDesignation: "Upsilon Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 17.5127, declinationDeg: -37.2958, apparentMagnitude: 2.70, colorIndexBV: -0.22, spectralClass: .B, distanceLightYears: 580.0),
        // Leo (LEO)
        StarCatalogEntry(id: "HIP_50583", properName: "Algieba", bayerDesignation: "Gamma1 Leonis", constellationAbbrev: "LEO", rightAscensionHours: 10.3329, declinationDeg: 19.8415, apparentMagnitude: 2.01, colorIndexBV: 1.15, spectralClass: .K, distanceLightYears: 130.0),
        StarCatalogEntry(id: "HIP_54872", properName: "Zosma", bayerDesignation: "Delta Leonis", constellationAbbrev: "LEO", rightAscensionHours: 11.2351, declinationDeg: 20.5237, apparentMagnitude: 2.56, colorIndexBV: 0.12, spectralClass: .A, distanceLightYears: 58.4),
        StarCatalogEntry(id: "HIP_54879", properName: "Chertan", bayerDesignation: "Theta Leonis", constellationAbbrev: "LEO", rightAscensionHours: 11.2373, declinationDeg: 15.4296, apparentMagnitude: 3.33, colorIndexBV: -0.01, spectralClass: .A, distanceLightYears: 165.0),
        StarCatalogEntry(id: "HIP_57632", properName: "Denebola", bayerDesignation: "Beta Leonis", constellationAbbrev: "LEO", rightAscensionHours: 11.8177, declinationDeg: 14.5721, apparentMagnitude: 2.14, colorIndexBV: 0.09, spectralClass: .A, distanceLightYears: 35.9),
        StarCatalogEntry(id: "HIP_47908", properName: "Algenubi", bayerDesignation: "Epsilon Leonis", constellationAbbrev: "LEO", rightAscensionHours: 9.7642, declinationDeg: 23.7743, apparentMagnitude: 2.97, colorIndexBV: 0.81, spectralClass: .G, distanceLightYears: 247.0),
        StarCatalogEntry(id: "HIP_48455", properName: "Rasalas", bayerDesignation: "Mu Leonis", constellationAbbrev: "LEO", rightAscensionHours: 9.8793, declinationDeg: 26.0070, apparentMagnitude: 3.88, colorIndexBV: 1.22, spectralClass: .K, distanceLightYears: 124.0),
        StarCatalogEntry(id: "HIP_50335", properName: "Adhafera", bayerDesignation: "Zeta Leonis", constellationAbbrev: "LEO", rightAscensionHours: 10.2782, declinationDeg: 23.4173, apparentMagnitude: 3.43, colorIndexBV: 0.31, spectralClass: .F, distanceLightYears: 274.0),
        StarCatalogEntry(id: "HIP_49583", properName: "Eta Leonis", bayerDesignation: "Eta Leonis", constellationAbbrev: "LEO", rightAscensionHours: 10.1223, declinationDeg: 16.7627, apparentMagnitude: 3.48, colorIndexBV: -0.03, spectralClass: .A, distanceLightYears: 1270.0),
        // Taurus (TAU)
        StarCatalogEntry(id: "HIP_25428", properName: "Elnath", bayerDesignation: "Beta Tauri", constellationAbbrev: "TAU", rightAscensionHours: 5.4382, declinationDeg: 28.6075, apparentMagnitude: 1.65, colorIndexBV: -0.13, spectralClass: .B, distanceLightYears: 134.0),
        StarCatalogEntry(id: "HIP_26451", properName: "Tianguan", bayerDesignation: "Zeta Tauri", constellationAbbrev: "TAU", rightAscensionHours: 5.6274, declinationDeg: 21.1425, apparentMagnitude: 2.97, colorIndexBV: -0.18, spectralClass: .B, distanceLightYears: 440.0),
        StarCatalogEntry(id: "HIP_17702", properName: "Alcyone", bayerDesignation: "Eta Tauri", constellationAbbrev: "TAU", rightAscensionHours: 3.7914, declinationDeg: 24.1051, apparentMagnitude: 2.85, colorIndexBV: -0.09, spectralClass: .B, distanceLightYears: 440.0),
        StarCatalogEntry(id: "HIP_20205", properName: "Prima Hyadum", bayerDesignation: "Gamma Tauri", constellationAbbrev: "TAU", rightAscensionHours: 4.3299, declinationDeg: 15.6276, apparentMagnitude: 3.65, colorIndexBV: 0.99, spectralClass: .G, distanceLightYears: 154.0),
        StarCatalogEntry(id: "HIP_20889", properName: "Ain", bayerDesignation: "Epsilon Tauri", constellationAbbrev: "TAU", rightAscensionHours: 4.4777, declinationDeg: 19.1804, apparentMagnitude: 3.53, colorIndexBV: 1.01, spectralClass: .K, distanceLightYears: 146.0),
        StarCatalogEntry(id: "HIP_20894", properName: "Chamukuy", bayerDesignation: "Theta2 Tauri", constellationAbbrev: "TAU", rightAscensionHours: 4.4777, declinationDeg: 15.8709, apparentMagnitude: 3.40, colorIndexBV: 0.18, spectralClass: .A, distanceLightYears: 150.0),
        StarCatalogEntry(id: "HIP_18724", properName: "Lambda Tauri", bayerDesignation: "Lambda Tauri", constellationAbbrev: "TAU", rightAscensionHours: 4.0113, declinationDeg: 12.4903, apparentMagnitude: 3.41, colorIndexBV: -0.10, spectralClass: .B, distanceLightYears: 480.0),
        // Lyra (LYR)
        StarCatalogEntry(id: "HIP_92420", properName: "Sheliak", bayerDesignation: "Beta Lyrae", constellationAbbrev: "LYR", rightAscensionHours: 18.8347, declinationDeg: 33.3627, apparentMagnitude: 3.52, colorIndexBV: 0.00, spectralClass: .B, distanceLightYears: 960.0),
        StarCatalogEntry(id: "HIP_93194", properName: "Sulafat", bayerDesignation: "Gamma Lyrae", constellationAbbrev: "LYR", rightAscensionHours: 18.9824, declinationDeg: 32.6896, apparentMagnitude: 3.25, colorIndexBV: -0.05, spectralClass: .B, distanceLightYears: 620.0),
        StarCatalogEntry(id: "HIP_91971", properName: "Zeta1 Lyrae", bayerDesignation: "Zeta1 Lyrae", constellationAbbrev: "LYR", rightAscensionHours: 18.7462, declinationDeg: 37.6051, apparentMagnitude: 4.34, colorIndexBV: 0.18, spectralClass: .A, distanceLightYears: 152.0),
        StarCatalogEntry(id: "HIP_92791", properName: "Delta2 Lyrae", bayerDesignation: "Delta2 Lyrae", constellationAbbrev: "LYR", rightAscensionHours: 18.9082, declinationDeg: 36.8986, apparentMagnitude: 4.22, colorIndexBV: 1.68, spectralClass: .M, distanceLightYears: 900.0),
        StarCatalogEntry(id: "HIP_91919", properName: "Epsilon1 Lyrae", bayerDesignation: "Epsilon1 Lyrae", constellationAbbrev: "LYR", rightAscensionHours: 18.7392, declinationDeg: 39.6700, apparentMagnitude: 4.67, colorIndexBV: 0.16, spectralClass: .A, distanceLightYears: 162.0),
        // Aquila (AQL)
        StarCatalogEntry(id: "HIP_97278", properName: "Tarazed", bayerDesignation: "Gamma Aquilae", constellationAbbrev: "AQL", rightAscensionHours: 19.7710, declinationDeg: 10.6133, apparentMagnitude: 2.72, colorIndexBV: 1.52, spectralClass: .K, distanceLightYears: 395.0),
        StarCatalogEntry(id: "HIP_98036", properName: "Alshain", bayerDesignation: "Beta Aquilae", constellationAbbrev: "AQL", rightAscensionHours: 19.9219, declinationDeg: 6.4068, apparentMagnitude: 3.71, colorIndexBV: 0.86, spectralClass: .G, distanceLightYears: 44.7),
        StarCatalogEntry(id: "HIP_93747", properName: "Okab", bayerDesignation: "Zeta Aquilae", constellationAbbrev: "AQL", rightAscensionHours: 19.0902, declinationDeg: 13.8635, apparentMagnitude: 2.99, colorIndexBV: 0.01, spectralClass: .A, distanceLightYears: 83.0),
        StarCatalogEntry(id: "HIP_95501", properName: "Delta Aquilae", bayerDesignation: "Delta Aquilae", constellationAbbrev: "AQL", rightAscensionHours: 19.4249, declinationDeg: 3.1148, apparentMagnitude: 3.36, colorIndexBV: 0.32, spectralClass: .F, distanceLightYears: 50.6),
        StarCatalogEntry(id: "HIP_99473", properName: "Theta Aquilae", bayerDesignation: "Theta Aquilae", constellationAbbrev: "AQL", rightAscensionHours: 20.1884, declinationDeg: -0.8215, apparentMagnitude: 3.24, colorIndexBV: -0.07, spectralClass: .B, distanceLightYears: 286.0),
        StarCatalogEntry(id: "HIP_93805", properName: "Lambda Aquilae", bayerDesignation: "Lambda Aquilae", constellationAbbrev: "AQL", rightAscensionHours: 19.1041, declinationDeg: -4.8825, apparentMagnitude: 3.43, colorIndexBV: -0.09, spectralClass: .B, distanceLightYears: 125.0),
        // Canis Major (CMA)
        StarCatalogEntry(id: "HIP_33579", properName: "Adhara", bayerDesignation: "Epsilon Canis Majoris", constellationAbbrev: "CMA", rightAscensionHours: 6.9771, declinationDeg: -28.9721, apparentMagnitude: 1.50, colorIndexBV: -0.21, spectralClass: .B, distanceLightYears: 430.0),
        StarCatalogEntry(id: "HIP_34444", properName: "Wezen", bayerDesignation: "Delta Canis Majoris", constellationAbbrev: "CMA", rightAscensionHours: 7.1399, declinationDeg: -26.3932, apparentMagnitude: 1.83, colorIndexBV: 0.67, spectralClass: .F, distanceLightYears: 1600.0),
        StarCatalogEntry(id: "HIP_30324", properName: "Mirzam", bayerDesignation: "Beta Canis Majoris", constellationAbbrev: "CMA", rightAscensionHours: 6.3783, declinationDeg: -17.9559, apparentMagnitude: 1.98, colorIndexBV: -0.24, spectralClass: .B, distanceLightYears: 490.0),
        StarCatalogEntry(id: "HIP_35904", properName: "Aludra", bayerDesignation: "Eta Canis Majoris", constellationAbbrev: "CMA", rightAscensionHours: 7.4016, declinationDeg: -29.3031, apparentMagnitude: 2.45, colorIndexBV: -0.08, spectralClass: .B, distanceLightYears: 2000.0),
        StarCatalogEntry(id: "HIP_30122", properName: "Furud", bayerDesignation: "Zeta Canis Majoris", constellationAbbrev: "CMA", rightAscensionHours: 6.3382, declinationDeg: -30.0634, apparentMagnitude: 3.02, colorIndexBV: -0.16, spectralClass: .B, distanceLightYears: 362.0),
        StarCatalogEntry(id: "HIP_33977", properName: "Omicron2 Canis Majoris", bayerDesignation: "Omicron2 Canis Majoris", constellationAbbrev: "CMA", rightAscensionHours: 7.0504, declinationDeg: -23.8333, apparentMagnitude: 3.02, colorIndexBV: -0.08, spectralClass: .B, distanceLightYears: 2800.0),
        // Gemini (GEM)
        StarCatalogEntry(id: "HIP_31681", properName: "Alhena", bayerDesignation: "Gamma Geminorum", constellationAbbrev: "GEM", rightAscensionHours: 6.6285, declinationDeg: 16.3993, apparentMagnitude: 1.93, colorIndexBV: 0.00, spectralClass: .A, distanceLightYears: 109.0),
        StarCatalogEntry(id: "HIP_30343", properName: "Tejat", bayerDesignation: "Mu Geminorum", constellationAbbrev: "GEM", rightAscensionHours: 6.3827, declinationDeg: 22.5136, apparentMagnitude: 2.87, colorIndexBV: 1.64, spectralClass: .M, distanceLightYears: 232.0),
        StarCatalogEntry(id: "HIP_34088", properName: "Mekbuda", bayerDesignation: "Zeta Geminorum", constellationAbbrev: "GEM", rightAscensionHours: 7.0685, declinationDeg: 20.5703, apparentMagnitude: 3.79, colorIndexBV: 0.79, spectralClass: .G, distanceLightYears: 1200.0),
        StarCatalogEntry(id: "HIP_35550", properName: "Wasat", bayerDesignation: "Delta Geminorum", constellationAbbrev: "GEM", rightAscensionHours: 7.3352, declinationDeg: 21.9823, apparentMagnitude: 3.50, colorIndexBV: 0.34, spectralClass: .F, distanceLightYears: 60.5),
        StarCatalogEntry(id: "HIP_32246", properName: "Mebsuta", bayerDesignation: "Epsilon Geminorum", constellationAbbrev: "GEM", rightAscensionHours: 6.7322, declinationDeg: 25.1311, apparentMagnitude: 3.06, colorIndexBV: 1.40, spectralClass: .G, distanceLightYears: 840.0),
        StarCatalogEntry(id: "HIP_29655", properName: "Propus", bayerDesignation: "Eta Geminorum", constellationAbbrev: "GEM", rightAscensionHours: 6.2479, declinationDeg: 22.5068, apparentMagnitude: 3.31, colorIndexBV: 1.60, spectralClass: .M, distanceLightYears: 380.0),
        // Bootes (BOO)
        StarCatalogEntry(id: "HIP_72105", properName: "Izar", bayerDesignation: "Epsilon Bootis", constellationAbbrev: "BOO", rightAscensionHours: 14.7498, declinationDeg: 27.0742, apparentMagnitude: 2.35, colorIndexBV: 0.97, spectralClass: .K, distanceLightYears: 203.0),
        StarCatalogEntry(id: "HIP_67927", properName: "Muphrid", bayerDesignation: "Eta Bootis", constellationAbbrev: "BOO", rightAscensionHours: 13.9114, declinationDeg: 18.3977, apparentMagnitude: 2.68, colorIndexBV: 0.58, spectralClass: .G, distanceLightYears: 37.2),
        StarCatalogEntry(id: "HIP_71075", properName: "Seginus", bayerDesignation: "Gamma Bootis", constellationAbbrev: "BOO", rightAscensionHours: 14.5347, declinationDeg: 38.3083, apparentMagnitude: 3.04, colorIndexBV: 0.19, spectralClass: .A, distanceLightYears: 86.5),
        StarCatalogEntry(id: "HIP_73555", properName: "Nekkar", bayerDesignation: "Beta Bootis", constellationAbbrev: "BOO", rightAscensionHours: 15.0323, declinationDeg: 40.3906, apparentMagnitude: 3.49, colorIndexBV: 0.97, spectralClass: .G, distanceLightYears: 225.0),
        StarCatalogEntry(id: "HIP_71053", properName: "Rho Bootis", bayerDesignation: "Rho Bootis", constellationAbbrev: "BOO", rightAscensionHours: 14.5306, declinationDeg: 30.3714, apparentMagnitude: 3.57, colorIndexBV: 1.30, spectralClass: .K, distanceLightYears: 160.0),
        StarCatalogEntry(id: "HIP_74666", properName: "Delta Bootis", bayerDesignation: "Delta Bootis", constellationAbbrev: "BOO", rightAscensionHours: 15.2584, declinationDeg: 33.3148, apparentMagnitude: 3.46, colorIndexBV: 0.95, spectralClass: .G, distanceLightYears: 121.0),
        // Sagittarius (SGR)
        StarCatalogEntry(id: "HIP_90185", properName: "Kaus Australis", bayerDesignation: "Epsilon Sagittarii", constellationAbbrev: "SGR", rightAscensionHours: 18.4029, declinationDeg: -34.3846, apparentMagnitude: 1.79, colorIndexBV: -0.03, spectralClass: .B, distanceLightYears: 143.0),
        StarCatalogEntry(id: "HIP_92855", properName: "Nunki", bayerDesignation: "Sigma Sagittarii", constellationAbbrev: "SGR", rightAscensionHours: 18.9211, declinationDeg: -26.2967, apparentMagnitude: 2.05, colorIndexBV: -0.22, spectralClass: .B, distanceLightYears: 228.0),
        StarCatalogEntry(id: "HIP_93506", properName: "Ascella", bayerDesignation: "Zeta Sagittarii", constellationAbbrev: "SGR", rightAscensionHours: 19.0434, declinationDeg: -29.8801, apparentMagnitude: 2.60, colorIndexBV: 0.08, spectralClass: .A, distanceLightYears: 88.0),
        StarCatalogEntry(id: "HIP_89931", properName: "Kaus Media", bayerDesignation: "Delta Sagittarii", constellationAbbrev: "SGR", rightAscensionHours: 18.3499, declinationDeg: -29.8281, apparentMagnitude: 2.72, colorIndexBV: 1.38, spectralClass: .K, distanceLightYears: 348.0),
        StarCatalogEntry(id: "HIP_90496", properName: "Kaus Borealis", bayerDesignation: "Lambda Sagittarii", constellationAbbrev: "SGR", rightAscensionHours: 18.4659, declinationDeg: -25.4217, apparentMagnitude: 2.82, colorIndexBV: 1.04, spectralClass: .K, distanceLightYears: 78.0),
        StarCatalogEntry(id: "HIP_88635", properName: "Alnasl", bayerDesignation: "Gamma2 Sagittarii", constellationAbbrev: "SGR", rightAscensionHours: 18.0968, declinationDeg: -30.4241, apparentMagnitude: 2.98, colorIndexBV: 1.00, spectralClass: .K, distanceLightYears: 96.0),
        StarCatalogEntry(id: "HIP_92041", properName: "Phi Sagittarii", bayerDesignation: "Phi Sagittarii", constellationAbbrev: "SGR", rightAscensionHours: 18.7609, declinationDeg: -26.9908, apparentMagnitude: 3.17, colorIndexBV: -0.11, spectralClass: .B, distanceLightYears: 239.0),
        StarCatalogEntry(id: "HIP_93864", properName: "Tau Sagittarii", bayerDesignation: "Tau Sagittarii", constellationAbbrev: "SGR", rightAscensionHours: 19.1157, declinationDeg: -27.6703, apparentMagnitude: 3.32, colorIndexBV: 1.19, spectralClass: .K, distanceLightYears: 122.0),
        // Perseus (PER)
        StarCatalogEntry(id: "HIP_15863", properName: "Mirfak", bayerDesignation: "Alpha Persei", constellationAbbrev: "PER", rightAscensionHours: 3.4054, declinationDeg: 49.8612, apparentMagnitude: 1.79, colorIndexBV: 0.48, spectralClass: .F, distanceLightYears: 510.0),
        StarCatalogEntry(id: "HIP_14576", properName: "Algol", bayerDesignation: "Beta Persei", constellationAbbrev: "PER", rightAscensionHours: 3.1361, declinationDeg: 40.9556, apparentMagnitude: 2.09, colorIndexBV: -0.05, spectralClass: .B, distanceLightYears: 90.0),
        StarCatalogEntry(id: "HIP_18532", properName: "Atik", bayerDesignation: "Zeta Persei", constellationAbbrev: "PER", rightAscensionHours: 3.9024, declinationDeg: 31.8836, apparentMagnitude: 2.84, colorIndexBV: 0.12, spectralClass: .B, distanceLightYears: 750.0),
        StarCatalogEntry(id: "HIP_18246", properName: "Epsilon Persei", bayerDesignation: "Epsilon Persei", constellationAbbrev: "PER", rightAscensionHours: 3.9642, declinationDeg: 40.0102, apparentMagnitude: 2.90, colorIndexBV: -0.18, spectralClass: .B, distanceLightYears: 640.0),
        StarCatalogEntry(id: "HIP_14328", properName: "Gamma Persei", bayerDesignation: "Gamma Persei", constellationAbbrev: "PER", rightAscensionHours: 3.0799, declinationDeg: 53.5064, apparentMagnitude: 2.91, colorIndexBV: 0.70, spectralClass: .G, distanceLightYears: 243.0),
        StarCatalogEntry(id: "HIP_17358", properName: "Delta Persei", bayerDesignation: "Delta Persei", constellationAbbrev: "PER", rightAscensionHours: 3.7153, declinationDeg: 47.7875, apparentMagnitude: 3.01, colorIndexBV: -0.13, spectralClass: .B, distanceLightYears: 520.0),
        // Pegasus (PEG) & Andromeda (AND)
        StarCatalogEntry(id: "HIP_107315", properName: "Enif", bayerDesignation: "Epsilon Pegasi", constellationAbbrev: "PEG", rightAscensionHours: 21.7364, declinationDeg: 9.8750, apparentMagnitude: 2.38, colorIndexBV: 1.52, spectralClass: .K, distanceLightYears: 690.0),
        StarCatalogEntry(id: "HIP_113881", properName: "Scheat", bayerDesignation: "Beta Pegasi", constellationAbbrev: "PEG", rightAscensionHours: 23.0629, declinationDeg: 28.0828, apparentMagnitude: 2.44, colorIndexBV: 1.67, spectralClass: .M, distanceLightYears: 196.0),
        StarCatalogEntry(id: "HIP_113963", properName: "Markab", bayerDesignation: "Alpha Pegasi", constellationAbbrev: "PEG", rightAscensionHours: 23.0793, declinationDeg: 15.2053, apparentMagnitude: 2.49, colorIndexBV: -0.04, spectralClass: .B, distanceLightYears: 133.0),
        StarCatalogEntry(id: "HIP_1067", properName: "Algenib", bayerDesignation: "Gamma Pegasi", constellationAbbrev: "PEG", rightAscensionHours: 0.2206, declinationDeg: 15.1836, apparentMagnitude: 2.83, colorIndexBV: -0.23, spectralClass: .B, distanceLightYears: 390.0),
        StarCatalogEntry(id: "HIP_112158", properName: "Matar", bayerDesignation: "Eta Pegasi", constellationAbbrev: "PEG", rightAscensionHours: 22.7169, declinationDeg: 30.2212, apparentMagnitude: 2.93, colorIndexBV: 0.86, spectralClass: .G, distanceLightYears: 167.0),
        StarCatalogEntry(id: "HIP_112029", properName: "Homam", bayerDesignation: "Zeta Pegasi", constellationAbbrev: "PEG", rightAscensionHours: 22.6908, declinationDeg: 10.8314, apparentMagnitude: 3.41, colorIndexBV: -0.09, spectralClass: .B, distanceLightYears: 204.0),
        StarCatalogEntry(id: "HIP_677", properName: "Alpheratz", bayerDesignation: "Alpha Andromedae", constellationAbbrev: "AND", rightAscensionHours: 0.1398, declinationDeg: 29.0904, apparentMagnitude: 2.07, colorIndexBV: -0.11, spectralClass: .B, distanceLightYears: 97.0),
        StarCatalogEntry(id: "HIP_5447", properName: "Mirach", bayerDesignation: "Beta Andromedae", constellationAbbrev: "AND", rightAscensionHours: 1.1622, declinationDeg: 35.6206, apparentMagnitude: 2.07, colorIndexBV: 1.58, spectralClass: .M, distanceLightYears: 197.0),
        StarCatalogEntry(id: "HIP_9640", properName: "Almach", bayerDesignation: "Gamma1 Andromedae", constellationAbbrev: "AND", rightAscensionHours: 2.0650, declinationDeg: 42.3297, apparentMagnitude: 2.10, colorIndexBV: 1.21, spectralClass: .K, distanceLightYears: 355.0),
        StarCatalogEntry(id: "HIP_3092", properName: "Delta Andromedae", bayerDesignation: "Delta Andromedae", constellationAbbrev: "AND", rightAscensionHours: 0.6554, declinationDeg: 30.8610, apparentMagnitude: 3.27, colorIndexBV: 1.28, spectralClass: .K, distanceLightYears: 105.0),
        // Aquarius (AQR)
        StarCatalogEntry(id: "HIP_106278", properName: "Sadalsuud", bayerDesignation: "Beta Aquarii", constellationAbbrev: "AQR", rightAscensionHours: 21.5260, declinationDeg: -5.5712, apparentMagnitude: 2.90, colorIndexBV: 0.83, spectralClass: .G, distanceLightYears: 540.0),
        StarCatalogEntry(id: "HIP_109074", properName: "Sadalmelik", bayerDesignation: "Alpha Aquarii", constellationAbbrev: "AQR", rightAscensionHours: 22.0964, declinationDeg: -0.3199, apparentMagnitude: 2.95, colorIndexBV: 0.98, spectralClass: .G, distanceLightYears: 520.0),
        StarCatalogEntry(id: "HIP_113136", properName: "Skat", bayerDesignation: "Delta Aquarii", constellationAbbrev: "AQR", rightAscensionHours: 22.9108, declinationDeg: -15.8208, apparentMagnitude: 3.27, colorIndexBV: 0.05, spectralClass: .A, distanceLightYears: 160.0),
        StarCatalogEntry(id: "HIP_110395", properName: "Sadachbia", bayerDesignation: "Gamma Aquarii", constellationAbbrev: "AQR", rightAscensionHours: 22.3607, declinationDeg: -1.3874, apparentMagnitude: 3.86, colorIndexBV: -0.06, spectralClass: .A, distanceLightYears: 164.0),
        StarCatalogEntry(id: "HIP_112961", properName: "Hydor", bayerDesignation: "Lambda Aquarii", constellationAbbrev: "AQR", rightAscensionHours: 22.8768, declinationDeg: -7.5796, apparentMagnitude: 3.73, colorIndexBV: 1.64, spectralClass: .M, distanceLightYears: 392.0),
        // Virgo (VIR)
        StarCatalogEntry(id: "HIP_61941", properName: "Porrima", bayerDesignation: "Gamma Virginis", constellationAbbrev: "VIR", rightAscensionHours: 12.6943, declinationDeg: -1.4494, apparentMagnitude: 2.74, colorIndexBV: 0.36, spectralClass: .F, distanceLightYears: 38.1),
        StarCatalogEntry(id: "HIP_63608", properName: "Vindemiatrix", bayerDesignation: "Epsilon Virginis", constellationAbbrev: "VIR", rightAscensionHours: 13.0363, declinationDeg: 10.9591, apparentMagnitude: 2.85, colorIndexBV: 0.94, spectralClass: .G, distanceLightYears: 110.0),
        StarCatalogEntry(id: "HIP_66249", properName: "Heze", bayerDesignation: "Zeta Virginis", constellationAbbrev: "VIR", rightAscensionHours: 13.5782, declinationDeg: -0.5958, apparentMagnitude: 3.38, colorIndexBV: 0.10, spectralClass: .A, distanceLightYears: 74.0),
        StarCatalogEntry(id: "HIP_63090", properName: "Auva", bayerDesignation: "Delta Virginis", constellationAbbrev: "VIR", rightAscensionHours: 12.9267, declinationDeg: 3.3975, apparentMagnitude: 3.39, colorIndexBV: 1.57, spectralClass: .M, distanceLightYears: 198.0),
        StarCatalogEntry(id: "HIP_57757", properName: "Zavijava", bayerDesignation: "Beta Virginis", constellationAbbrev: "VIR", rightAscensionHours: 11.8449, declinationDeg: 1.7647, apparentMagnitude: 3.59, colorIndexBV: 0.55, spectralClass: .F, distanceLightYears: 35.6),
        StarCatalogEntry(id: "HIP_60129", properName: "Zaniah", bayerDesignation: "Eta Virginis", constellationAbbrev: "VIR", rightAscensionHours: 12.3318, declinationDeg: -0.6668, apparentMagnitude: 3.89, colorIndexBV: 0.02, spectralClass: .A, distanceLightYears: 265.0),
        // Auriga (AUR)
        StarCatalogEntry(id: "HIP_28360", properName: "Menkalinan", bayerDesignation: "Beta Aurigae", constellationAbbrev: "AUR", rightAscensionHours: 5.9921, declinationDeg: 44.9474, apparentMagnitude: 1.90, colorIndexBV: 0.03, spectralClass: .A, distanceLightYears: 81.1),
        StarCatalogEntry(id: "HIP_28380", properName: "Mahasim", bayerDesignation: "Theta Aurigae", constellationAbbrev: "AUR", rightAscensionHours: 5.9955, declinationDeg: 37.2126, apparentMagnitude: 2.65, colorIndexBV: -0.08, spectralClass: .A, distanceLightYears: 166.0),
        StarCatalogEntry(id: "HIP_23015", properName: "Hassaleh", bayerDesignation: "Iota Aurigae", constellationAbbrev: "AUR", rightAscensionHours: 4.9499, declinationDeg: 33.1661, apparentMagnitude: 2.69, colorIndexBV: 1.53, spectralClass: .K, distanceLightYears: 490.0),
        StarCatalogEntry(id: "HIP_23416", properName: "Almaaz", bayerDesignation: "Epsilon Aurigae", constellationAbbrev: "AUR", rightAscensionHours: 5.0329, declinationDeg: 43.8233, apparentMagnitude: 3.03, colorIndexBV: 0.54, spectralClass: .F, distanceLightYears: 2000.0),
        // Carina (CAR)
        StarCatalogEntry(id: "HIP_45238", properName: "Miaplacidus", bayerDesignation: "Beta Carinae", constellationAbbrev: "CAR", rightAscensionHours: 9.2200, declinationDeg: -69.7172, apparentMagnitude: 1.67, colorIndexBV: 0.00, spectralClass: .A, distanceLightYears: 113.0),
        StarCatalogEntry(id: "HIP_41037", properName: "Avior", bayerDesignation: "Epsilon Carinae", constellationAbbrev: "CAR", rightAscensionHours: 8.3752, declinationDeg: -59.5095, apparentMagnitude: 1.86, colorIndexBV: 1.28, spectralClass: .K, distanceLightYears: 610.0),
        StarCatalogEntry(id: "HIP_45556", properName: "Aspidiske", bayerDesignation: "Iota Carinae", constellationAbbrev: "CAR", rightAscensionHours: 9.2849, declinationDeg: -59.2752, apparentMagnitude: 2.21, colorIndexBV: 0.18, spectralClass: .A, distanceLightYears: 690.0),
        StarCatalogEntry(id: "HIP_52419", properName: "Theta Carinae", bayerDesignation: "Theta Carinae", constellationAbbrev: "CAR", rightAscensionHours: 10.7159, declinationDeg: -64.3945, apparentMagnitude: 2.74, colorIndexBV: -0.22, spectralClass: .B, distanceLightYears: 460.0),
        StarCatalogEntry(id: "HIP_48002", properName: "Upsilon Carinae", bayerDesignation: "Upsilon Carinae", constellationAbbrev: "CAR", rightAscensionHours: 9.7848, declinationDeg: -65.0719, apparentMagnitude: 2.92, colorIndexBV: 0.26, spectralClass: .A, distanceLightYears: 1400.0),
        // Prominent Southern & Navigation Anchor Stars
        StarCatalogEntry(id: "HIP_113368", properName: "Fomalhaut", bayerDesignation: "Alpha Piscis Austrini", constellationAbbrev: "PSA", rightAscensionHours: 22.9608, declinationDeg: -29.6222, apparentMagnitude: 1.16, colorIndexBV: 0.09, spectralClass: .A, distanceLightYears: 25.1),
        StarCatalogEntry(id: "HIP_7588", properName: "Achernar", bayerDesignation: "Alpha Eridani", constellationAbbrev: "ERI", rightAscensionHours: 1.6286, declinationDeg: -57.2368, apparentMagnitude: 0.46, colorIndexBV: -0.16, spectralClass: .B, distanceLightYears: 139.0),
        StarCatalogEntry(id: "HIP_68702", properName: "Hadar", bayerDesignation: "Beta Centauri", constellationAbbrev: "CEN", rightAscensionHours: 14.0637, declinationDeg: -60.3730, apparentMagnitude: 0.61, colorIndexBV: -0.23, spectralClass: .B, distanceLightYears: 390.0),
        StarCatalogEntry(id: "HIP_100751", properName: "Peacock", bayerDesignation: "Alpha Pavonis", constellationAbbrev: "PAV", rightAscensionHours: 20.4275, declinationDeg: -56.7351, apparentMagnitude: 1.94, colorIndexBV: -0.20, spectralClass: .B, distanceLightYears: 179.0),
        StarCatalogEntry(id: "HIP_9884", properName: "Hamal", bayerDesignation: "Alpha Arietis", constellationAbbrev: "ARI", rightAscensionHours: 2.1195, declinationDeg: 23.4624, apparentMagnitude: 2.01, colorIndexBV: 1.15, spectralClass: .K, distanceLightYears: 65.8),
        StarCatalogEntry(id: "HIP_72607", properName: "Kochab", bayerDesignation: "Beta Ursae Minoris", constellationAbbrev: "UMI", rightAscensionHours: 14.8451, declinationDeg: 74.1555, apparentMagnitude: 2.07, colorIndexBV: 1.47, spectralClass: .K, distanceLightYears: 130.9),
        StarCatalogEntry(id: "HIP_87833", properName: "Eltanin", bayerDesignation: "Gamma Draconis", constellationAbbrev: "DRA", rightAscensionHours: 17.9434, declinationDeg: 51.4889, apparentMagnitude: 2.24, colorIndexBV: 1.52, spectralClass: .K, distanceLightYears: 154.3),
        StarCatalogEntry(id: "HIP_86032", properName: "Rasalhague", bayerDesignation: "Alpha Ophiuchi", constellationAbbrev: "OPH", rightAscensionHours: 17.5822, declinationDeg: 12.5600, apparentMagnitude: 2.08, colorIndexBV: 0.15, spectralClass: .A, distanceLightYears: 48.6)
    ]

    /// 合并原始 42 颗与扩展 106 颗后的全量 J2000 导航亮星总集（共 148 颗）。
    public static let allBrightStars: [StarCatalogEntry] = {
        CelestialReferenceCatalog.brightStars + additionalBrightStars
    }()

    /// 按 Hipparcos 编号快速索引的字典，供星座连线与天体查询 O(1) 检索。
    public static let starByID: [String: StarCatalogEntry] = {
        var map: [String: StarCatalogEntry] = [:]
        map.reserveCapacity(allBrightStars.count)
        for star in allBrightStars {
            map[star.id] = star
        }
        return map
    }()

    /// 新增的 16 座经典南北半球及黄道十二宫教学星座骨架图元。
    public static let additionalConstellations: [ConstellationFigure] = [
        figure("SCO", "Scorpius", "Scorpii", "Dominates southern summer skies; Antares anchors the curved stinger tail.", "HIP_80763", [
            ("HIP_78820", "HIP_78401"), ("HIP_78401", "HIP_78265"), ("HIP_78401", "HIP_80763"),
            ("HIP_80763", "HIP_81266"), ("HIP_81266", "HIP_82396"), ("HIP_82396", "HIP_87073"),
            ("HIP_87073", "HIP_86228"), ("HIP_86228", "HIP_86670"), ("HIP_86670", "HIP_85927"), ("HIP_85927", "HIP_85696")
        ]),
        figure("LEO", "Leo", "Leonis", "Spring zodiac emblem featuring the backward question-mark Sickle and Regulus.", "HIP_49669", [
            ("HIP_49669", "HIP_49583"), ("HIP_49583", "HIP_50583"), ("HIP_50583", "HIP_50335"),
            ("HIP_50335", "HIP_48455"), ("HIP_48455", "HIP_47908"), ("HIP_50583", "HIP_54872"),
            ("HIP_54872", "HIP_54879"), ("HIP_54879", "HIP_49669"), ("HIP_54872", "HIP_57632"), ("HIP_54879", "HIP_57632")
        ]),
        figure("TAU", "Taurus", "Tauri", "Winter zodiac constellation framing the Hyades V-face, Aldebaran, and the Pleiades.", "HIP_21421", [
            ("HIP_18724", "HIP_20205"), ("HIP_20205", "HIP_20894"), ("HIP_20894", "HIP_21421"),
            ("HIP_20205", "HIP_20889"), ("HIP_21421", "HIP_26451"), ("HIP_20889", "HIP_25428"),
            ("HIP_20889", "HIP_17702")
        ]),
        figure("LYR", "Lyra", "Lyrae", "Compact northern summer harp anchored by blue-white Vega and the Ring Nebula.", "HIP_91262", [
            ("HIP_91262", "HIP_91919"), ("HIP_91262", "HIP_91971"), ("HIP_91971", "HIP_92791"),
            ("HIP_92791", "HIP_93194"), ("HIP_93194", "HIP_92420"), ("HIP_92420", "HIP_91971")
        ]),
        figure("AQL", "Aquila", "Aquilae", "Straddles the celestial equator and Summer Triangle around fast-spinning Altair.", "HIP_97649", [
            ("HIP_97278", "HIP_97649"), ("HIP_97649", "HIP_98036"), ("HIP_97278", "HIP_93747"),
            ("HIP_97649", "HIP_95501"), ("HIP_95501", "HIP_99473"), ("HIP_95501", "HIP_93805")
        ]),
        figure("CMA", "Canis Major", "Canis Majoris", "Winter jewel box trailing Orion; home to Sirius, the brightest star in Earth's night sky.", "HIP_32349", [
            ("HIP_30324", "HIP_32349"), ("HIP_32349", "HIP_33977"), ("HIP_33977", "HIP_34444"),
            ("HIP_34444", "HIP_33579"), ("HIP_33579", "HIP_30122"), ("HIP_34444", "HIP_35904")
        ]),
        figure("GEM", "Gemini", "Geminorum", "Winter zodiac twins Castor and Pollux crowning parallel stellar chains.", "HIP_37826", [
            ("HIP_36850", "HIP_32246"), ("HIP_32246", "HIP_30343"), ("HIP_30343", "HIP_29655"),
            ("HIP_37826", "HIP_35550"), ("HIP_35550", "HIP_34088"), ("HIP_34088", "HIP_31681"), ("HIP_36850", "HIP_37826")
        ]),
        figure("BOO", "Bootes", "Bootis", "Follow the arc of the Big Dipper's handle straight to golden giant Arcturus.", "HIP_69673", [
            ("HIP_67927", "HIP_69673"), ("HIP_69673", "HIP_71053"), ("HIP_71053", "HIP_71075"),
            ("HIP_71075", "HIP_73555"), ("HIP_73555", "HIP_74666"), ("HIP_74666", "HIP_72105"),
            ("HIP_72105", "HIP_69673")
        ]),
        figure("SGR", "Sagittarius", "Sagittarii", "Southern summer Teapot asterism pointing directly toward the Milky Way Galactic Center.", "HIP_90185", [
            ("HIP_88635", "HIP_89931"), ("HIP_89931", "HIP_90496"), ("HIP_90496", "HIP_92041"),
            ("HIP_92041", "HIP_89931"), ("HIP_89931", "HIP_90185"), ("HIP_90185", "HIP_93506"),
            ("HIP_93506", "HIP_92041"), ("HIP_92041", "HIP_92855"), ("HIP_92855", "HIP_93864"), ("HIP_93864", "HIP_93506")
        ]),
        figure("PER", "Perseus", "Persei", "Autumn Milky Way hero hosting eclipsing binary Algol and the Alpha Persei Cluster.", "HIP_15863", [
            ("HIP_14328", "HIP_15863"), ("HIP_15863", "HIP_17358"), ("HIP_17358", "HIP_18246"),
            ("HIP_18246", "HIP_18532"), ("HIP_15863", "HIP_14576")
        ]),
        figure("PEG", "Pegasus", "Pegasi", "Anchored by the autumn Great Square asterism and bright orange supergiant Enif.", "HIP_113963", [
            ("HIP_113963", "HIP_113881"), ("HIP_113881", "HIP_677"), ("HIP_677", "HIP_1067"),
            ("HIP_1067", "HIP_113963"), ("HIP_113963", "HIP_112029"), ("HIP_112029", "HIP_107315"), ("HIP_113881", "HIP_112158")
        ]),
        figure("AND", "Andromeda", "Andromedae", "Sweeps northeast from the Great Square past Mirach to Almach near M31.", "HIP_5447", [
            ("HIP_677", "HIP_3092"), ("HIP_3092", "HIP_5447"), ("HIP_5447", "HIP_9640")
        ]),
        figure("AQR", "Aquarius", "Aquarii", "Autumn zodiac water-bearer stretching south across Sadalmelik and Sadalsuud.", "HIP_109074", [
            ("HIP_106278", "HIP_109074"), ("HIP_109074", "HIP_110395"), ("HIP_110395", "HIP_112961"), ("HIP_112961", "HIP_113136")
        ]),
        figure("VIR", "Virgo", "Virginis", "Vast spring ecliptic constellation hosting blue-white Spica and the Virgo Galaxy Cluster.", "HIP_65474", [
            ("HIP_57757", "HIP_60129"), ("HIP_60129", "HIP_61941"), ("HIP_61941", "HIP_63090"),
            ("HIP_63090", "HIP_63608"), ("HIP_61941", "HIP_65474"), ("HIP_65474", "HIP_66249"), ("HIP_66249", "HIP_63090")
        ]),
        figure("AUR", "Auriga", "Aurigae", "Bright winter overhead pentagon linked by Capella and shared southern vertex Elnath.", "HIP_24608", [
            ("HIP_24608", "HIP_23416"), ("HIP_23416", "HIP_23015"), ("HIP_23015", "HIP_25428"),
            ("HIP_25428", "HIP_28380"), ("HIP_28380", "HIP_28360"), ("HIP_28360", "HIP_24608")
        ]),
        figure("CAR", "Carina", "Carinae", "Deep southern keel sweeping from second-brightest Canopus through the Diamond Cross.", "HIP_30438", [
            ("HIP_30438", "HIP_41037"), ("HIP_41037", "HIP_45556"), ("HIP_45556", "HIP_48002"),
            ("HIP_48002", "HIP_45238"), ("HIP_48002", "HIP_52419"), ("HIP_52419", "HIP_45556")
        ])
    ]

    /// 合并原始 5 座与新增 16 座后的全部 21 座星座连线目录。
    public static let allConstellations: [ConstellationFigure] = {
        CelestialReferenceCatalog.constellations + additionalConstellations
    }()

    /// 基于 JPL Standish (1800–2050 AD) J2000 历表校准的太阳系内六颗主行星开普勒平根数与变化率目录。
    public static let planetaryModels: [PlanetaryOrbitalElementsModel] = [
        PlanetaryOrbitalElementsModel(
            id: "mercury", name: "Mercury", planetOrder: 1,
            semiMajorAxisAU: 0.38709927, semiMajorAxisRatePerCentury: 0.00000037,
            eccentricity: 0.20563593, eccentricityRatePerCentury: 0.00001906,
            inclinationDeg: 7.00497902, inclinationRateDegPerCentury: -0.00594749,
            meanLongitudeDeg: 252.25032350, meanLongitudeRateDegPerCentury: 149472.67411175,
            longitudeOfPerihelionDeg: 77.45779628, longitudeOfPerihelionRateDegPerCentury: 0.16047689,
            longitudeOfAscendingNodeDeg: 48.33076593, longitudeOfAscendingNodeRateDegPerCentury: -0.12534081,
            equatorialRadiusKm: 2439.7, absoluteMagnitudeH: -0.42, accentHexColor: "#B8B2A6",
            summary: "Innermost eccentric planet racing around the Sun every 87.97 days with rapid inferior conjunction retrogrades."
        ),
        PlanetaryOrbitalElementsModel(
            id: "venus", name: "Venus", planetOrder: 2,
            semiMajorAxisAU: 0.72333566, semiMajorAxisRatePerCentury: 0.00000390,
            eccentricity: 0.00677672, eccentricityRatePerCentury: -0.00004107,
            inclinationDeg: 3.39467605, inclinationRateDegPerCentury: -0.00078890,
            meanLongitudeDeg: 181.97909950, meanLongitudeRateDegPerCentury: 58517.81538729,
            longitudeOfPerihelionDeg: 131.60246718, longitudeOfPerihelionRateDegPerCentury: 0.00268329,
            longitudeOfAscendingNodeDeg: 76.67984255, longitudeOfAscendingNodeRateDegPerCentury: -0.27769418,
            equatorialRadiusKm: 6051.8, absoluteMagnitudeH: -4.40, accentHexColor: "#F4D084",
            summary: "Bright inner terrestrial world displaying crescent-to-gibbous phases and S-loop retrogrades near inferior conjunction."
        ),
        PlanetaryOrbitalElementsModel(
            id: "earth", name: "Earth", planetOrder: 3,
            semiMajorAxisAU: 1.00000261, semiMajorAxisRatePerCentury: 0.00000562,
            eccentricity: 0.01671123, eccentricityRatePerCentury: -0.00004392,
            inclinationDeg: -0.00001531, inclinationRateDegPerCentury: -0.01294668,
            meanLongitudeDeg: 100.46457166, meanLongitudeRateDegPerCentury: 35999.37244981,
            longitudeOfPerihelionDeg: 102.93768193, longitudeOfPerihelionRateDegPerCentury: 0.32327364,
            longitudeOfAscendingNodeDeg: 0.0, longitudeOfAscendingNodeRateDegPerCentury: 0.0,
            equatorialRadiusKm: 6378.137, absoluteMagnitudeH: -3.86, accentHexColor: "#4BD8F0",
            summary: "Geocentric reference observer platform orbiting at 1.000 AU whose faster motion overtakes outer planets at opposition."
        ),
        PlanetaryOrbitalElementsModel(
            id: "mars", name: "Mars", planetOrder: 4,
            semiMajorAxisAU: 1.52371034, semiMajorAxisRatePerCentury: 0.00001847,
            eccentricity: 0.09339410, eccentricityRatePerCentury: 0.00007882,
            inclinationDeg: 1.84969142, inclinationRateDegPerCentury: -0.00813131,
            meanLongitudeDeg: -4.55343205, meanLongitudeRateDegPerCentury: 19140.30268499,
            longitudeOfPerihelionDeg: -23.94362959, longitudeOfPerihelionRateDegPerCentury: 0.44441088,
            longitudeOfAscendingNodeDeg: 49.55953891, longitudeOfAscendingNodeRateDegPerCentury: -0.29257343,
            equatorialRadiusKm: 3396.2, absoluteMagnitudeH: -1.52, accentHexColor: "#F76E6E",
            summary: "Classic outer benchmark exhibiting dramatic 72-day apparent retrograde loops every 780 days as Earth laps it."
        ),
        PlanetaryOrbitalElementsModel(
            id: "jupiter", name: "Jupiter", planetOrder: 5,
            semiMajorAxisAU: 5.20288700, semiMajorAxisRatePerCentury: -0.00011607,
            eccentricity: 0.04838624, eccentricityRatePerCentury: -0.00013253,
            inclinationDeg: 1.30439695, inclinationRateDegPerCentury: -0.00183714,
            meanLongitudeDeg: 34.39644051, meanLongitudeRateDegPerCentury: 3034.74612775,
            longitudeOfPerihelionDeg: 14.72847983, longitudeOfPerihelionRateDegPerCentury: 0.21252668,
            longitudeOfAscendingNodeDeg: 100.47390909, longitudeOfAscendingNodeRateDegPerCentury: 0.20469106,
            equatorialRadiusKm: 71492.0, absoluteMagnitudeH: -9.40, accentHexColor: "#E09A6C",
            summary: "Outer gas giant orbiting at 5.20 AU with annual ~121-day opposition retrograde loops against background zodiac stars."
        ),
        PlanetaryOrbitalElementsModel(
            id: "saturn", name: "Saturn", planetOrder: 6,
            semiMajorAxisAU: 9.53667594, semiMajorAxisRatePerCentury: -0.00125060,
            eccentricity: 0.05386179, eccentricityRatePerCentury: -0.00050991,
            inclinationDeg: 2.48599187, inclinationRateDegPerCentury: 0.00193609,
            meanLongitudeDeg: 49.95424423, meanLongitudeRateDegPerCentury: 1222.49362201,
            longitudeOfPerihelionDeg: 92.59887831, longitudeOfPerihelionRateDegPerCentury: -0.41897216,
            longitudeOfAscendingNodeDeg: 113.66242448, longitudeOfAscendingNodeRateDegPerCentury: -0.28867794,
            equatorialRadiusKm: 60268.0, absoluteMagnitudeH: -8.88, accentHexColor: "#E8CFA0",
            summary: "Ringed gas giant at 9.54 AU tracing tight annual ~138-day retrograde arcs across the zodiac every 378 days."
        )
    ]

    /// 【业务意图】：按小写键查找行星 J2000 历表模型。
    /// 【边界条件】：忽略大小写；未找到返回 `nil`。
    /// 【副作用说明】：纯查找。
    public static func planetModel(id: String) -> PlanetaryOrbitalElementsModel? {
        let key = id.lowercased()
        return planetaryModels.first { $0.id == key }
    }

    // MARK: - 内部构图辅助

    private static func figure(
        _ id: String,
        _ name: String,
        _ genitive: String,
        _ note: String,
        _ primaryStarID: String,
        _ pairs: [(String, String)]
    ) -> ConstellationFigure {
        ConstellationFigure(
            id: id,
            name: name,
            genitiveName: genitive,
            visibilitySeasonNote: note,
            segments: pairs.map { ConstellationSegment(fromStarID: $0.0, toStarID: $0.1) },
            primaryStarID: primaryStarID
        )
    }
}

/// 【职责说明】：为 `CelestialReferenceCatalog` 提供向后兼容的扩展亮星表与 21 座星座连线集合访问入口。
/// 【设计模式】：扩展门面适配器（Extension Adapter）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public extension CelestialReferenceCatalog {
    /// 【业务意图】：导出合并原始与扩展星表后的完整 148 颗导航亮星视图，供全项目模块零侵入升级访问。
    /// 【边界条件】：全量只读静态阵列，元素顺序与标识确定不变。
    /// 【副作用说明】：纯只读属性，无副作用。
    static var expandedBrightStars: [StarCatalogEntry] {
        ExpandedStarAndPlanetaryCatalog.allBrightStars
    }

    /// 【业务意图】：导出合并原始与扩展星座图元后的完整 21 座星座连线视图。
    /// 【边界条件】：每条星座连线均指向目录内合法恒星 ID。
    /// 【副作用说明】：纯只读属性，无副作用。
    static var expandedConstellations: [ConstellationFigure] {
        ExpandedStarAndPlanetaryCatalog.allConstellations
    }
}
