import Foundation

/// 【职责说明】：描述单色光谱波长的标准线性 RGB 渲染色值，用于多波长光线追迹与色散图谱可视化。
/// 【设计模式】：不可变值对象（Immutable Color Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与 UI 框架无关性（纯 Core 数学模型，不依赖 SwiftUI）。
public struct SpectralRGBColor: Sendable, Codable, Equatable, Hashable {
    /// 归一化红色通道分量（`0.0 ~ 1.0`）。
    public let red: Double
    /// 归一化绿色通道分量（`0.0 ~ 1.0`）。
    public let green: Double
    /// 归一化蓝色通道分量（`0.0 ~ 1.0`）。
    public let blue: Double

    /// 【业务意图】：构造三通道光学可视化颜色。
    /// 【边界条件】：所有通道分量钳制至 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(red: Double, green: Double, blue: Double) {
        self.red = min(1.0, max(0.0, red))
        self.green = min(1.0, max(0.0, green))
        self.blue = min(1.0, max(0.0, blue))
    }

    /// 十六进制大写 RGB 编码字符串（如 `"#4BD8F0"`）。
    public var hexCode: String {
        let r = Int((red * 255.0).rounded())
        let g = Int((green * 255.0).rounded())
        let b = Int((blue * 255.0).rounded())
        return String(format: "#%02X%02X%02X", r, g, b)
    }

    /// 计算符合 ITU-R BT.709 标准的感知相对亮度（`0.0 ~ 1.0`）。
    public var relativeLuminance: Double {
        0.2126 * red + 0.7152 * green + 0.0722 * blue
    }

    /// 【业务意图】：使用 Bruton 分段光谱近似与 γ 校正将任意波长（nm）映射为直观可见光谱 RGB 颜色。
    /// 【边界条件】：380 nm 以下紫外映射为暗紫，780 nm 以上近红外映射为暗深红。
    /// 【副作用说明】：纯数学函数。
    public static func fromWavelengthNanometers(_ wavelengthNm: Double) -> SpectralRGBColor {
        let r: Double
        let g: Double
        let b: Double
        if wavelengthNm < 380.0 {
            return SpectralRGBColor(red: 0.42, green: 0.16, blue: 0.68)
        } else if wavelengthNm < 440.0 {
            r = -(wavelengthNm - 440.0) / 60.0
            g = 0.0
            b = 1.0
        } else if wavelengthNm < 490.0 {
            r = 0.0
            g = (wavelengthNm - 440.0) / 50.0
            b = 1.0
        } else if wavelengthNm < 510.0 {
            r = 0.0
            g = 1.0
            b = -(wavelengthNm - 510.0) / 20.0
        } else if wavelengthNm < 580.0 {
            r = (wavelengthNm - 510.0) / 70.0
            g = 1.0
            b = 0.0
        } else if wavelengthNm < 645.0 {
            r = 1.0
            g = -(wavelengthNm - 645.0) / 65.0
            b = 0.0
        } else if wavelengthNm <= 780.0 {
            r = 1.0
            g = 0.0
            b = 0.0
        } else {
            return SpectralRGBColor(red: 0.56, green: 0.10, blue: 0.12)
        }

        let attenuation: Double
        if wavelengthNm < 420.0 {
            attenuation = 0.35 + 0.65 * (wavelengthNm - 380.0) / 40.0
        } else if wavelengthNm > 700.0 {
            attenuation = 0.35 + 0.65 * (780.0 - wavelengthNm) / 80.0
        } else {
            attenuation = 1.0
        }

        let gamma = 0.82
        func adjust(_ value: Double) -> Double {
            guard value > 0.0 else { return 0.0 }
            return pow(value * attenuation, gamma)
        }
        return SpectralRGBColor(red: adjust(r), green: adjust(g), blue: adjust(b))
    }
}

/// 【职责说明】：列举光学计量学与天文学中常用的夫琅禾费标准参考谱线波长，提供精确定标基准。
/// 【设计模式】：标准物理常量枚举（Canonical Spectral Reference Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)与可复用常量封装。
public enum FraunhoferSpectralLine: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 紫外汞 i 线（365.015 nm）。
    case iLine365
    /// 紫光汞 h 线（404.656 nm）。
    case hLine405
    /// 紫蓝光汞 g 线（435.8343 nm，用于复消色差二级光谱定标）。
    case gLine436
    /// 镉蓝线 F'（479.9914 nm，用于 Ve 计算）。
    case fPrimeLine480
    /// 氢蓝绿 F 线 / H-beta（486.1327 nm，标准阿贝数蓝端基准）。
    case fLine486
    /// 汞绿 e 线（546.0740 nm，人眼暗适应视觉峰值与折射设计中心线）。
    case eLine546
    /// 氦黄 d 线（587.5618 nm，国际玻璃手册标准主波长）。
    case dLine588
    /// 钠黄 D 双线均值（589.2938 nm）。
    case sodiumDLine589
    /// 镉红线 C'（643.8469 nm）。
    case cPrimeLine644
    /// 氢红 C 线 / H-alpha（656.2725 nm，标准阿贝数红端基准）。
    case cLine656
    /// 氦深红 r 线（706.5188 nm）。
    case rLine707
    /// 近红外铯 s 线（852.11 nm）。
    case sLine852
    /// 近红外汞 t 线（1013.98 nm）。
    case tLine1014

    /// 精确真空/标准空气参考波长（单位：纳米 nm）。
    public var wavelengthNm: Double {
        switch self {
        case .iLine365: return 365.0150
        case .hLine405: return 404.6563
        case .gLine436: return 435.8343
        case .fPrimeLine480: return 479.9914
        case .fLine486: return 486.1327
        case .eLine546: return 546.0740
        case .dLine588: return 587.5618
        case .sodiumDLine589: return 589.2938
        case .cPrimeLine644: return 643.8469
        case .cLine656: return 656.2725
        case .rLine707: return 706.5188
        case .sLine852: return 852.1100
        case .tLine1014: return 1013.9800
        }
    }

    /// 标准光学符号短代号（如 `"C"`, `"d"`, `"e"`, `"F"`, `"g"`）。
    public var symbol: String {
        switch self {
        case .iLine365: return "i"
        case .hLine405: return "h"
        case .gLine436: return "g"
        case .fPrimeLine480: return "F'"
        case .fLine486: return "F"
        case .eLine546: return "e"
        case .dLine588: return "d"
        case .sodiumDLine589: return "D"
        case .cPrimeLine644: return "C'"
        case .cLine656: return "C"
        case .rLine707: return "r"
        case .sLine852: return "s"
        case .tLine1014: return "t"
        }
    }

    /// 面向 UI 标注的纯英文光谱线描述。
    public var englishLabel: String {
        switch self {
        case .iLine365: return "i-line (Hg UV, 365.0 nm)"
        case .hLine405: return "h-line (Hg Violet, 404.7 nm)"
        case .gLine436: return "g-line (Hg Blue-Violet, 435.8 nm)"
        case .fPrimeLine480: return "F'-line (Cd Blue, 480.0 nm)"
        case .fLine486: return "F-line (H-beta Cyan-Blue, 486.1 nm)"
        case .eLine546: return "e-line (Hg Green, 546.1 nm)"
        case .dLine588: return "d-line (He Yellow, 587.6 nm)"
        case .sodiumDLine589: return "D-line (Na Doublet, 589.3 nm)"
        case .cPrimeLine644: return "C'-line (Cd Red, 643.8 nm)"
        case .cLine656: return "C-line (H-alpha Red, 656.3 nm)"
        case .rLine707: return "r-line (He Deep Red, 706.5 nm)"
        case .sLine852: return "s-line (Cs NIR, 852.1 nm)"
        case .tLine1014: return "t-line (Hg NIR, 1014.0 nm)"
        }
    }

    /// 对应渲染光线束的颜色。
    public var visualizationColor: SpectralRGBColor {
        SpectralRGBColor.fromWavelengthNanometers(wavelengthNm)
    }

    /// 常用红/绿/蓝三波段光学长凳追迹光谱组（C, e, F）。
    public static let rgbThreeBand: [FraunhoferSpectralLine] = [.cLine656, .eLine546, .fLine486]

    /// 消色差与复消色差四波段评测组（C, d, F, g）。
    public static let fourBandApochromat: [FraunhoferSpectralLine] = [.cLine656, .dLine588, .fLine486, .gLine436]

    /// 五波段宽光谱诊断组（h, F, e, d, C）。
    public static let fiveBandFullSpectrum: [FraunhoferSpectralLine] = [
        .hLine405, .fLine486, .eLine546, .dLine588, .cLine656
    ]
}

/// 【职责说明】：存储三项式 Sellmeier 色散方程系数、有效透射通带与热光灵敏度物性常数。
/// 【设计模式】：物理系数结构体（Sellmeier Coefficient Record）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值精度自洽性。
public struct SellmeierCoefficients: Sendable, Codable, Equatable, Hashable {
    /// 第一共振项振子强度 $B_1$（无量纲）。
    public let b1: Double
    /// 第二共振项振子强度 $B_2$（无量纲）。
    public let b2: Double
    /// 第三红外共振项振子强度 $B_3$（无量纲）。
    public let b3: Double
    /// 第一共振波长平方 $C_1$（单位：$\mu\mathrm{m}^2$）。
    public let c1MicronSq: Double
    /// 第二共振波长平方 $C_2$（单位：$\mu\mathrm{m}^2$）。
    public let c2MicronSq: Double
    /// 第三红外共振波长平方 $C_3$（单位：$\mu\mathrm{m}^2$）。
    public let c3MicronSq: Double
    /// 该玻璃材料有效透明波段下限至上限（单位：$\mathrm{nm}$）。
    public let validWavelengthRangeNm: ClosedRange<Double>
    /// 标准参考温度（通常为 $20.0\,^\circ\mathrm{C}$）。
    public let referenceTemperatureCelsius: Double
    /// 587.6 nm 附近的绝对热光系数 $dn/dT$（单位：$\mathrm{K}^{-1}$）。
    public let thermoOpticDnDtPerKelvin: Double
    /// 线热膨胀系数 $\alpha$（$-30\sim +70\,^\circ\mathrm{C}$，单位：$\mathrm{K}^{-1}$）。
    public let thermalExpansionPerKelvin: Double
    /// 10 mm 厚度样本在 400 nm 紫光波段的内部透射率（`0.0 ~ 1.0`）。
    public let internalTransmittance400Nm10Mm: Double
    /// 六位国际玻璃牌号编码（如 `"517642"`）。
    public let internationalGlassCode: String

    /// 【业务意图】：构建玻璃材料完整色散与热光系数数据集。
    /// 【边界条件】：有效波长范围必须处于正物理频域。
    /// 【副作用说明】：无。
    public init(
        b1: Double,
        b2: Double,
        b3: Double,
        c1MicronSq: Double,
        c2MicronSq: Double,
        c3MicronSq: Double,
        validWavelengthRangeNm: ClosedRange<Double>,
        referenceTemperatureCelsius: Double = 20.0,
        thermoOpticDnDtPerKelvin: Double,
        thermalExpansionPerKelvin: Double,
        internalTransmittance400Nm10Mm: Double,
        internationalGlassCode: String
    ) {
        self.b1 = b1
        self.b2 = b2
        self.b3 = b3
        self.c1MicronSq = c1MicronSq
        self.c2MicronSq = c2MicronSq
        self.c3MicronSq = c3MicronSq
        self.validWavelengthRangeNm = validWavelengthRangeNm
        self.referenceTemperatureCelsius = referenceTemperatureCelsius
        self.thermoOpticDnDtPerKelvin = thermoOpticDnDtPerKelvin
        self.thermalExpansionPerKelvin = thermalExpansionPerKelvin
        self.internalTransmittance400Nm10Mm = min(1.0, max(0.0, internalTransmittance400Nm10Mm))
        self.internationalGlassCode = internationalGlassCode
    }
}

/// 【职责说明】：表示可见光波段三项柯西经验色散方程 $n(\lambda) = A + B/\lambda^2 + C/\lambda^4$ 的拟合结果。
/// 【设计模式】：拟合模型值对象（Empirical Fit DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CauchyApproximationParameters: Sendable, Codable, Equatable, Hashable {
    /// 常数项 $A$。
    public let coeffA: Double
    /// 二次色散项 $B$（$\mu\mathrm{m}^2$）。
    public let coeffB: Double
    /// 四次色散项 $C$（$\mu\mathrm{m}^4$）。
    public let coeffC: Double
    /// 在可见光 F-C 区间内相对于精确 Sellmeier 方程的最大绝对折射率残差。
    public let maxVisibleBandResidual: Double

    /// 【业务意图】：初始化三项柯西色散参数。
    /// 【边界条件】：波长以纳米输入，内部自动转换为微米。
    /// 【副作用说明】：无。
    public init(coeffA: Double, coeffB: Double, coeffC: Double, maxVisibleBandResidual: Double) {
        self.coeffA = coeffA
        self.coeffB = coeffB
        self.coeffC = coeffC
        self.maxVisibleBandResidual = max(0.0, maxVisibleBandResidual)
    }

    /// 【业务意图】：用柯西公式估算指定纳米波长处的近似折射率。
    /// 【边界条件】：波长需大于 `100.0 nm` 以免高次分母爆炸。
    /// 【副作用说明】：纯数学函数。
    public func approximateIndex(wavelengthNanometers: Double) -> Double {
        let lamUm = max(0.1, wavelengthNanometers / 1_000.0)
        let invLam2 = 1.0 / (lamUm * lamUm)
        return coeffA + coeffB * invLam2 + coeffC * invLam2 * invLam2
    }
}

private func computeGroupVelocityDispersionFs2PerMm(
    wavelengthNanometers: Double,
    secondDerivativePerNm2 d2nPerNm2: Double
) -> Double {
    let d2nPerUm2 = d2nPerNm2 * 1_000_000.0
    let lamUm = wavelengthNanometers / 1_000.0
    // GVD = (lambda^3 / (2*pi*c^2)) * d^2n/dlambda^2; c_um_per_fs = 0.299792458
    let cUmPerFs = 0.299792458
    let fs2PerUm = (lamUm * lamUm * lamUm) / (2.0 * Double.pi * cUmPerFs * cUmPerFs) * d2nPerUm2
    return fs2PerUm * 1_000.0
}

/// 【职责说明】：为所有光学色散策略提供通用的夫琅禾费阿贝数 $V_d$、二阶色散导数及群速度色散计算默认实现。
/// 【设计模式】：协议扩展默认实现（Protocol Extension Default Behavior）。
/// 【设计原则】：遵循开闭原则(OCP)与零代码重复原则，使任意材料模型无需向下转型即可复用标准色散公式。
public extension OpticalDispersionStrategy {
    /// 【业务意图】：按夫琅禾费 C/d/F 标准谱线精确计算阿贝数 $V_d = (n_d - 1)/(n_F - n_C)$。
    /// 【边界条件】：若极少数特殊边界超出通带，安全回退到枚举标称值。
    /// 【副作用说明】：纯计算函数。
    func abbeNumberVd() -> Double {
        do {
            let nd = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.dLine588.wavelengthNm)
            let nF = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.fLine486.wavelengthNm)
            let nC = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.cLine656.wavelengthNm)
            let span = nF - nC
            guard span > 1e-9 else { return glassKind.abbeNumberVd }
            return (nd - 1.0) / span
        } catch {
            return glassKind.abbeNumberVd
        }
    }

    /// 【业务意图】：利用中心有限差分（$\lambda \pm 0.5\ \mathrm{nm}$）基于 `dispersionSlopePerNm` 计算二阶色散导数 $d^2n / d\lambda^2$（$\mathrm{nm}^{-2}$），确保任意 `OpticalDispersionStrategy` 实现无需向下转型即可通用。
    /// 【边界条件】：若采样点临近透射边界导致单侧越界，自动退化为单侧 0.5 nm 有限差分；完全越界则抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯数值计算。
    func secondDispersionDerivativePerNm2(wavelengthNanometers: Double) throws -> Double {
        let halfStepNm = 0.5
        let centerSlope = try dispersionSlopePerNm(wavelengthNanometers: wavelengthNanometers)

        func optionalPassbandSlope(_ lam: Double) throws -> Double? {
            do {
                return try dispersionSlopePerNm(wavelengthNanometers: lam)
            } catch ApsisError.invalidWavelength {
                return nil
            }
        }

        let plusSlope = try optionalPassbandSlope(wavelengthNanometers + halfStepNm)
        let minusSlope = try optionalPassbandSlope(wavelengthNanometers - halfStepNm)

        if let slopePlus = plusSlope, let slopeMinus = minusSlope {
            return (slopePlus - slopeMinus) / (2.0 * halfStepNm)
        }
        if let slopePlus = plusSlope {
            return (slopePlus - centerSlope) / halfStepNm
        }
        if let slopeMinus = minusSlope {
            return (centerSlope - slopeMinus) / halfStepNm
        }
        throw ApsisError.invalidWavelength(nanometers: wavelengthNanometers)
    }

    /// 【业务意图】：计算波包在玻璃中传播的群折射率 $n_g(\lambda) = n(\lambda) - \lambda \frac{dn}{d\lambda}$。
    /// 【边界条件】：超出通带抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯函数。
    func groupRefractiveIndex(wavelengthNanometers: Double) throws -> Double {
        let n = try refractiveIndex(wavelengthNanometers: wavelengthNanometers)
        let slope = try dispersionSlopePerNm(wavelengthNanometers: wavelengthNanometers)
        return n - wavelengthNanometers * slope
    }

    /// 【业务意图】：通过中心有限差分求得二阶色散导数并计算脉冲展宽群速度色散参数 $\mathrm{GVD}$（单位：$\mathrm{fs^2 / mm}$）。
    /// 【边界条件】：真空光速取 SI 精确值 $2.99792458 \times 10^8\,\mathrm{m/s}$；超出有效波段抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯函数。
    func groupVelocityDispersionFs2PerMm(wavelengthNanometers: Double) throws -> Double {
        let d2nPerNm2 = try secondDispersionDerivativePerNm2(wavelengthNanometers: wavelengthNanometers)
        return computeGroupVelocityDispersionFs2PerMm(
            wavelengthNanometers: wavelengthNanometers,
            secondDerivativePerNm2: d2nPerNm2
        )
    }

    /// 【业务意图】：按欧洲/光学设计常用的绿光 e 线计算阿贝数 $V_e = (n_e - 1)/(n_{F'} - n_{C'})$。
    /// 【边界条件】：主色散分母过小时安全退化至 `abbeNumberVd()`。
    /// 【副作用说明】：纯函数。
    func abbeNumberVe() -> Double {
        do {
            let ne = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.eLine546.wavelengthNm)
            let nFp = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.fPrimeLine480.wavelengthNm)
            let nCp = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.cPrimeLine644.wavelengthNm)
            let span = nFp - nCp
            guard abs(span) > 1e-9 else { return abbeNumberVd() }
            return (ne - 1.0) / span
        } catch {
            return abbeNumberVd()
        }
    }

    /// 【业务意图】：纯协议查询 g/F/C 夫琅禾费谱线折射率并计算决定二级光谱残差的相对部分色散 $P_{g,F} = (n_g - n_F)/(n_F - n_C)$。
    /// 【边界条件】：若部分谱线超出自定义策略通带或主色散跨度极小，则依据当前策略的 `abbeNumberVd()` 按肖特正常玻璃基准线 $P_{g,F,\mathrm{normal}}$ 推算。
    /// 【副作用说明】：纯函数。
    func partialDispersionPgF() -> Double {
        do {
            let ng = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.gLine436.wavelengthNm)
            let nF = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.fLine486.wavelengthNm)
            let nC = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.cLine656.wavelengthNm)
            let span = nF - nC
            guard abs(span) > 1e-9 else { return normalLinePgF() }
            return (ng - nF) / span
        } catch {
            return normalLinePgF()
        }
    }

    /// 【业务意图】：计算从红色 C 线到近红外 t 线的部分色散 $P_{C,t} = (n_C - n_t)/(n_F - n_C)$。
    /// 【边界条件】：若未覆盖 1014 nm 近红外谱线，采用本地三项柯西拟合外推 $n_t$。
    /// 【副作用说明】：纯函数。
    func partialDispersionPCt() -> Double {
        do {
            let nC = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.cLine656.wavelengthNm)
            let nF = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.fLine486.wavelengthNm)
            let span = nF - nC
            guard abs(span) > 1e-9 else { return 0.0 }
            let nt: Double
            do {
                nt = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.tLine1014.wavelengthNm)
            } catch ApsisError.invalidWavelength {
                nt = try fitCauchyApproximation().approximateIndex(
                    wavelengthNanometers: FraunhoferSpectralLine.tLine1014.wavelengthNm
                )
            }
            return (nC - nt) / span
        } catch {
            return 0.0
        }
    }

    /// 【业务意图】：计算肖特标准正常玻璃基准线 $P_{g,F,\mathrm{normal}} = 0.6438 - 0.001682 \cdot V_d$。
    /// 【边界条件】：无。
    /// 【副作用说明】：纯函数。
    func normalLinePgF() -> Double {
        0.6438 - 0.001682 * abbeNumberVd()
    }

    /// 【业务意图】：计算相对正常玻璃线的反常部分色散偏离量 $\Delta P_{g,F} = P_{g,F} - P_{g,F,\mathrm{normal}}$。
    /// 【边界条件】：无。
    /// 【副作用说明】：纯函数。
    func anomalousPartialDispersionDeltaPgF() -> Double {
        partialDispersionPgF() - normalLinePgF()
    }

    /// 【业务意图】：纯协议依据 d 线实测折射率 $n_d$ 与阿贝数 $V_d$ 生成六位国际标准光学玻璃编码（前三位为 $(n_d-1)\times 1000$，后三位为 $V_d\times 10$）。
    /// 【边界条件】：对全部标准及自定义 `OpticalDispersionStrategy` 一致生效，编码自动钳制在 `000000...999999`。
    /// 【副作用说明】：纯函数。
    func internationalGlassCode() -> String {
        let nd: Double
        do {
            nd = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.dLine588.wavelengthNm)
        } catch {
            nd = glassKind.referenceIndexNd
        }
        let vd = abbeNumberVd()
        let nDigits = min(999, max(0, Int(((nd - 1.0) * 1_000.0).rounded())))
        let vDigits = min(999, max(0, Int((vd * 10.0).rounded())))
        return String(format: "%03d%03d", nDigits, vDigits)
    }

    /// 【业务意图】：计算光线从介质射入真空/空气界面时的全内反射临界角（度）。
    /// 【边界条件】：若 $n_{\mathrm{glass}} \le n_{\mathrm{ambient}}$，返回 `90.0` 度。
    /// 【副作用说明】：纯函数。
    func criticalTotalInternalReflectionAngleDeg(
        atWavelengthNm wavelengthNm: Double,
        ambientIndex: Double = 1.0
    ) throws -> Double {
        let n = try refractiveIndex(wavelengthNanometers: wavelengthNm)
        guard n > ambientIndex else { return 90.0 }
        return AngleHelper.radiansToDegrees(asin(ambientIndex / n))
    }

    /// 【业务意图】：计算空气中 p 偏振光零反射布儒斯特角 $\theta_B = \arctan(n / n_{\mathrm{ambient}})$（度）。
    /// 【边界条件】：折射率合法时均有效。
    /// 【副作用说明】：纯函数。
    func brewsterAngleDeg(
        atWavelengthNm wavelengthNm: Double,
        ambientIndex: Double = 1.0
    ) throws -> Double {
        let n = try refractiveIndex(wavelengthNanometers: wavelengthNm)
        return AngleHelper.radiansToDegrees(atan2(n, max(1e-6, ambientIndex)))
    }

    /// 【业务意图】：在可见光 F/d/C 三点精确拟合局部三项柯西色散模型并评估与当前色散策略的最大偏离。
    /// 【边界条件】：利用 `Matrix3x3` 求解 $3\times 3$ 范德蒙德线性方程组；若 F/C 未落入通带，则基于 d 线斜率拟合两项柯西模型；若 d 线亦超出通带则抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯数学计算。
    func fitCauchyApproximation() throws -> CauchyApproximationParameters {
        let lF = FraunhoferSpectralLine.fLine486.wavelengthNm / 1_000.0
        let ld = FraunhoferSpectralLine.dLine588.wavelengthNm / 1_000.0
        let lC = FraunhoferSpectralLine.cLine656.wavelengthNm / 1_000.0
        let xF = 1.0 / (lF * lF)
        let xd = 1.0 / (ld * ld)
        let xC = 1.0 / (lC * lC)

        let nF: Double
        let nd: Double
        let nC: Double
        do {
            nF = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.fLine486.wavelengthNm)
            nd = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.dLine588.wavelengthNm)
            nC = try refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.cLine656.wavelengthNm)
        } catch ApsisError.invalidWavelength {
            let dLine = FraunhoferSpectralLine.dLine588.wavelengthNm
            let ndFallback = try refractiveIndex(wavelengthNanometers: dLine)
            let slopeNm = try dispersionSlopePerNm(wavelengthNanometers: dLine)
            let coeffB = -0.5 * ld * ld * ld * (slopeNm * 1_000.0)
            let coeffA = ndFallback - coeffB * xd
            return CauchyApproximationParameters(
                coeffA: coeffA,
                coeffB: coeffB,
                coeffC: 0.0,
                maxVisibleBandResidual: 0.0
            )
        }

        let vandermonde = Matrix3x3(
            m00: 1.0, m01: xF, m02: xF * xF,
            m10: 1.0, m11: xd, m12: xd * xd,
            m20: 1.0, m21: xC, m22: xC * xC
        )
        guard let inverse = vandermonde.inverted() else {
            return CauchyApproximationParameters(
                coeffA: nd,
                coeffB: (nF - nC) / max(1e-9, xF - xC),
                coeffC: 0.0,
                maxVisibleBandResidual: 0.0
            )
        }
        let coeffs = inverse * Vector3D(x: nF, y: nd, z: nC)

        var maxResidual = 0.0
        let probeLines: [Double] = [435.8343, 460.0, 510.0, 546.074, 620.0, 706.5188]
        for lam in probeLines {
            do {
                let exact = try refractiveIndex(wavelengthNanometers: lam)
                let approx = coeffs.x + coeffs.y / pow(lam / 1_000.0, 2.0) + coeffs.z / pow(lam / 1_000.0, 4.0)
                maxResidual = max(maxResidual, abs(exact - approx))
            } catch ApsisError.invalidWavelength {
                continue
            }
        }
        return CauchyApproximationParameters(
            coeffA: coeffs.x,
            coeffB: coeffs.y,
            coeffC: coeffs.z,
            maxVisibleBandResidual: maxResidual
        )
    }
}

/// 【职责说明】：为遵循 Sellmeier 三项式方程的光学玻璃提供共享解析求值与热光修正微积分计算能力。
/// 【设计模式】：模板方法/协议扩展精化（Protocol Refinement + Template Extension）。
/// 【设计原则】：遵循开闭原则(OCP)、单一职责原则(SRP)与零代码重复原则。
public protocol SellmeierDispersionModeling: OpticalDispersionStrategy {
    /// 该材料的精确 Sellmeier 系数与物理通带定义。
    var coefficients: SellmeierCoefficients { get }
    /// 制造商与目录标准来源名称（如 `"SCHOTT"`, `"NIST / Malitson"`）。
    var catalogSource: String { get }
    /// 面向 UI 材质面板的英文光学工程应用简述。
    var engineeringSummary: String { get }
}

/// 【职责说明】：为基于三项式 Sellmeier 系数的光学玻璃材料提供共享折射率 $n(\lambda)$、斜率解析求导与透射通带校验默认实现。
/// 【设计模式】：模板方法扩展（Protocol Refinement + Template Extension）。
/// 【设计原则】：遵循开闭原则(OCP)、单一职责原则(SRP)与代码零重复原则。
public extension SellmeierDispersionModeling {
    /// 【业务意图】：依据三项式 Sellmeier 公式计算单色光在材料内的精确相折射率 $n(\lambda)$。
    /// 【边界条件】：若波长落出有效透明通带或击中吸收共振极点，则抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯数值计算。
    func refractiveIndex(wavelengthNanometers: Double) throws -> Double {
        try validateWavelength(wavelengthNanometers)
        let lamUm = wavelengthNanometers / 1_000.0
        let lam2 = lamUm * lamUm
        let terms = [
            (coefficients.b1, coefficients.c1MicronSq),
            (coefficients.b2, coefficients.c2MicronSq),
            (coefficients.b3, coefficients.c3MicronSq)
        ]
        var nSquared = 1.0
        for (bk, ck) in terms {
            let denom = lam2 - ck
            guard abs(denom) > 1e-9 else {
                throw ApsisError.invalidWavelength(nanometers: wavelengthNanometers)
            }
            nSquared += (bk * lam2) / denom
        }
        guard nSquared > 1.0 else {
            throw ApsisError.invalidWavelength(nanometers: wavelengthNanometers)
        }
        return sqrt(nSquared)
    }

    /// 【业务意图】：解析求解相折射率对波长的精确一阶导数 $dn/d\lambda$（单位：$\mathrm{nm}^{-1}$）。
    /// 【边界条件】：对正常色散波段恒为负值；越界波长抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯数值微积分计算。
    func dispersionSlopePerNm(wavelengthNanometers: Double) throws -> Double {
        let n = try refractiveIndex(wavelengthNanometers: wavelengthNanometers)
        let lamUm = wavelengthNanometers / 1_000.0
        let lam2 = lamUm * lamUm
        let sumTerms =
            (coefficients.b1 * coefficients.c1MicronSq) / pow(lam2 - coefficients.c1MicronSq, 2.0)
            + (coefficients.b2 * coefficients.c2MicronSq) / pow(lam2 - coefficients.c2MicronSq, 2.0)
            + (coefficients.b3 * coefficients.c3MicronSq) / pow(lam2 - coefficients.c3MicronSq, 2.0)
        // d(n^2)/d(lambda_um) = -2 * lambda_um * sum(B_k * C_k / (lambda^2 - C_k)^2)
        // dn/d(lambda_nm) = 0.001 * (dn/d(lambda_um))
        return -0.001 * (lamUm / n) * sumTerms
    }

    /// 【业务意图】：解析求取二阶色散导数 $d^2n / d\lambda^2$（单位：$\mathrm{nm}^{-2}$），支撑群速度色散计算。
    /// 【边界条件】：波长必须在有效通带内。
    /// 【副作用说明】：纯函数。
    func secondDispersionDerivativePerNm2(wavelengthNanometers: Double) throws -> Double {
        let n = try refractiveIndex(wavelengthNanometers: wavelengthNanometers)
        let dnDlamUm = try dispersionSlopePerNm(wavelengthNanometers: wavelengthNanometers) * 1_000.0
        let lamUm = wavelengthNanometers / 1_000.0
        let lam2 = lamUm * lamUm
        let poles = [
            (coefficients.b1, coefficients.c1MicronSq),
            (coefficients.b2, coefficients.c2MicronSq),
            (coefficients.b3, coefficients.c3MicronSq)
        ]
        var d2n2DlamUm2 = 0.0
        for (bk, ck) in poles {
            let denom = lam2 - ck
            let numer = 2.0 * bk * ck * (3.0 * lam2 + ck)
            d2n2DlamUm2 += numer / (denom * denom * denom)
        }
        // d^2(n^2)/d(lam)^2 = 2*(dn/dlam)^2 + 2*n*(d^2n/dlam^2)
        let d2nDlamUm2 = (d2n2DlamUm2 - 2.0 * dnDlamUm * dnDlamUm) / (2.0 * n)
        return d2nDlamUm2 * 1e-6
    }

    /// 【业务意图】：使用 Sellmeier 解析二阶导数计算脉冲展宽群速度色散参数 $\mathrm{GVD}$（单位：$\mathrm{fs^2 / mm}$）。
    /// 【边界条件】：超出通带抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯函数。
    func groupVelocityDispersionFs2PerMm(wavelengthNanometers: Double) throws -> Double {
        let d2nPerNm2 = try secondDispersionDerivativePerNm2(wavelengthNanometers: wavelengthNanometers)
        return computeGroupVelocityDispersionFs2PerMm(
            wavelengthNanometers: wavelengthNanometers,
            secondDerivativePerNm2: d2nPerNm2
        )
    }

    /// 【业务意图】：按热光系数线性修正温度漂移后的折射率 $n(\lambda, T)$。
    /// 【边界条件】：适用于常规观测环境温差（$-40\,^\circ\mathrm{C} \sim +60\,^\circ\mathrm{C}$）。
    /// 【副作用说明】：纯函数。
    func temperatureAdjustedRefractiveIndex(
        wavelengthNanometers: Double,
        temperatureCelsius: Double
    ) throws -> Double {
        let baseIndex = try refractiveIndex(wavelengthNanometers: wavelengthNanometers)
        let deltaT = temperatureCelsius - coefficients.referenceTemperatureCelsius
        return baseIndex + deltaT * coefficients.thermoOpticDnDtPerKelvin
    }

    private func validateWavelength(_ wavelengthNanometers: Double) throws {
        guard wavelengthNanometers.isFinite, coefficients.validWavelengthRangeNm.contains(wavelengthNanometers) else {
            throw ApsisError.invalidWavelength(nanometers: wavelengthNanometers)
        }
    }
}

/// 【职责说明】：肖特 N-BK7 硼硅冠冕光学玻璃的精确 Sellmeier 色散策略实现。
/// 【设计模式】：策略模式（Concrete Strategy: Schott N-BK7）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct NBK7DispersionStrategy: SellmeierDispersionModeling {
    /// 对应 `.nBK7` 材质枚举。
    public var glassKind: OpticalGlassKind { .nBK7 }
    /// 数据来源标记。
    public var catalogSource: String { "SCHOTT Optical Glass Catalog" }
    /// 英文光学应用注解。
    public var engineeringSummary: String {
        "Benchmark low-dispersion borosilicate crown glass for positive objective elements and precision prisms."
    }
    /// 经实测校准的肖特 N-BK7 三项 Sellmeier 系数。
    public let coefficients = SellmeierCoefficients(
        b1: 1.03961212,
        b2: 0.231792344,
        b3: 1.01046945,
        c1MicronSq: 0.00600069867,
        c2MicronSq: 0.0200179144,
        c3MicronSq: 103.560653,
        validWavelengthRangeNm: 300.0...2_500.0,
        thermoOpticDnDtPerKelvin: 3.0e-6,
        thermalExpansionPerKelvin: 7.1e-6,
        internalTransmittance400Nm10Mm: 0.994,
        internationalGlassCode: "517642"
    )

    /// 【业务意图】：实例化肖特 N-BK7 色散策略。
    /// 【边界条件】：无状态不可变值类型。
    /// 【副作用说明】：无。
    public init() {}
}

/// 【职责说明】：肖特 N-F2 经典燧石火石玻璃的精确 Sellmeier 色散策略实现，常与 N-BK7 配对设计夫琅禾费消色差物镜。
/// 【设计模式】：策略模式（Concrete Strategy: Schott N-F2）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct NF2DispersionStrategy: SellmeierDispersionModeling {
    /// 对应 `.nF2` 材质枚举。
    public var glassKind: OpticalGlassKind { .nF2 }
    /// 数据来源标记。
    public var catalogSource: String { "SCHOTT Optical Glass Catalog" }
    /// 英文光学应用注解。
    public var engineeringSummary: String {
        "Classic medium-index flint glass whose strong blue-red dispersion pairs cleanly with N-BK7 in Fraunhofer doublets."
    }
    /// 肖特 F2/N-F2 经典三项 Sellmeier 系数（$n_d = 1.62004$, $V_d = 36.37$）。
    public let coefficients = SellmeierCoefficients(
        b1: 1.34533359,
        b2: 0.209073176,
        b3: 0.937357162,
        c1MicronSq: 0.00997743871,
        c2MicronSq: 0.0470450767,
        c3MicronSq: 111.886764,
        validWavelengthRangeNm: 330.0...2_400.0,
        thermoOpticDnDtPerKelvin: 2.8e-6,
        thermalExpansionPerKelvin: 7.8e-6,
        internalTransmittance400Nm10Mm: 0.978,
        internationalGlassCode: "620364"
    )

    /// 【业务意图】：实例化肖特 N-F2 色散策略。
    /// 【边界条件】：无状态不可变值类型。
    /// 【副作用说明】：无。
    public init() {}
}

/// 【职责说明】：氟化钙单晶（$\mathrm{CaF_2}$）的精确 Sellmeier 色散策略实现，具备极高阿贝数与显著反常部分色散。
/// 【设计模式】：策略模式（Concrete Strategy: Calcium Fluoride）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct CaF2DispersionStrategy: SellmeierDispersionModeling {
    /// 对应 `.caF2` 材质枚举。
    public var glassKind: OpticalGlassKind { .caF2 }
    /// 数据来源标记。
    public var catalogSource: String { "NIST / Malitson Crystal Optics" }
    /// 英文光学应用注解。
    public var engineeringSummary: String {
        "Ultra-low-dispersion fluorite crystal with strong anomalous partial dispersion that suppresses secondary spectrum in APO triplets."
    }
    /// 氟化钙三项 Sellmeier 系数（$n_d = 1.43384$, $V_d = 95.23$）。
    public let coefficients = SellmeierCoefficients(
        b1: 0.56969543,
        b2: 0.46900537,
        b3: 3.8484723,
        c1MicronSq: 0.0025264300,
        c2MicronSq: 0.0100783328,
        c3MicronSq: 1_200.55597,
        validWavelengthRangeNm: 180.0...8_000.0,
        thermoOpticDnDtPerKelvin: -1.06e-5,
        thermalExpansionPerKelvin: 1.885e-5,
        internalTransmittance400Nm10Mm: 0.998,
        internationalGlassCode: "434952"
    )

    /// 【业务意图】：实例化氟化钙单晶色散策略。
    /// 【边界条件】：支持从深紫外到中红外的宽谱透射。
    /// 【副作用说明】：无。
    public init() {}
}

/// 【职责说明】：紫外级熔融石英（UV Fused Silica）的精确 Sellmeier 色散策略实现，具备超低热膨胀系数。
/// 【设计模式】：策略模式（Concrete Strategy: Fused Silica）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct FusedSilicaDispersionStrategy: SellmeierDispersionModeling {
    /// 对应 `.fusedSilica` 材质枚举。
    public var glassKind: OpticalGlassKind { .fusedSilica }
    /// 数据来源标记。
    public var catalogSource: String { "Malitson (1965) / NIST Standard" }
    /// 英文光学应用注解。
    public var engineeringSummary: String {
        "Ultra-pure synthetic quartz offering near-zero thermal expansion and high UV transmission for telescope mirrors and APO mating lenses."
    }
    /// Malitson 1965 熔融石英标准 Sellmeier 系数（$n_d = 1.45846$, $V_d = 67.82$）。
    public let coefficients = SellmeierCoefficients(
        b1: 0.6961663,
        b2: 0.4079426,
        b3: 0.8974794,
        c1MicronSq: 0.004679148258,
        c2MicronSq: 0.01351206307,
        c3MicronSq: 97.93400254,
        validWavelengthRangeNm: 200.0...3_500.0,
        thermoOpticDnDtPerKelvin: 1.0e-5,
        thermalExpansionPerKelvin: 5.5e-7,
        internalTransmittance400Nm10Mm: 0.999,
        internationalGlassCode: "458678"
    )

    /// 【业务意图】：实例化熔融石英色散策略。
    /// 【边界条件】：无状态不可变值类型。
    /// 【副作用说明】：无。
    public init() {}
}

/// 【职责说明】：肖特 N-SF11 高折射率重火石玻璃的精确 Sellmeier 色散策略实现。
/// 【设计模式】：策略模式（Concrete Strategy: Schott N-SF11）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct NSF11DispersionStrategy: SellmeierDispersionModeling {
    /// 对应 `.nSF11` 材质枚举。
    public var glassKind: OpticalGlassKind { .nSF11 }
    /// 数据来源标记。
    public var catalogSource: String { "SCHOTT Optical Glass Catalog" }
    /// 英文光学应用注解。
    public var engineeringSummary: String {
        "High-index dense flint glass providing strong dispersion and steep Snell bending for compact high-power objectives."
    }
    /// 肖特 N-SF11 官方 Sellmeier 系数（$n_d = 1.78472$, $V_d = 25.68$）。
    public let coefficients = SellmeierCoefficients(
        b1: 1.73759695,
        b2: 0.313747346,
        b3: 1.89878101,
        c1MicronSq: 0.0131887070,
        c2MicronSq: 0.0623068142,
        c3MicronSq: 155.236290,
        validWavelengthRangeNm: 365.0...2_400.0,
        thermoOpticDnDtPerKelvin: 6.4e-6,
        thermalExpansionPerKelvin: 6.1e-6,
        internalTransmittance400Nm10Mm: 0.875,
        internationalGlassCode: "785257"
    )

    /// 【业务意图】：实例化肖特 N-SF11 重火石色散策略。
    /// 【边界条件】：在深紫外 365 nm 以下存在强吸收截止。
    /// 【副作用说明】：无。
    public init() {}
}

/// 【职责说明】：经典光学冠冕 K9 玻璃的精确 Sellmeier 色散策略实现。
/// 【设计模式】：策略模式（Concrete Strategy: Optical Crown K9）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct CrownK9DispersionStrategy: SellmeierDispersionModeling {
    /// 对应 `.crownK9` 材质枚举。
    public var glassKind: OpticalGlassKind { .crownK9 }
    /// 数据来源标记。
    public var catalogSource: String { "Standard Optical Crown Specification" }
    /// 英文光学应用注解。
    public var engineeringSummary: String {
        "Classic optical crown glass widely used in astronomical refractors, field lenses, and eyepieces."
    }
    /// 经典 K9 光学冠冕玻璃 Sellmeier 系数（$n_d = 1.51630$, $V_d = 64.06$）。
    public let coefficients = SellmeierCoefficients(
        b1: 1.03722365,
        b2: 0.23265341,
        b3: 1.01046945,
        c1MicronSq: 0.00600069867,
        c2MicronSq: 0.0200179144,
        c3MicronSq: 103.560653,
        validWavelengthRangeNm: 305.0...2_400.0,
        thermoOpticDnDtPerKelvin: 2.9e-6,
        thermalExpansionPerKelvin: 7.4e-6,
        internalTransmittance400Nm10Mm: 0.992,
        internationalGlassCode: "516641"
    )

    /// 【业务意图】：实例化经典 K9 冠冕色散策略。
    /// 【边界条件】：无状态不可变值类型。
    /// 【副作用说明】：无。
    public init() {}
}

/// 【职责说明】：表示单波段色散采样曲线节点（包含相折射率、群折射率、色散斜率及与柯西公式的误差对比）。
/// 【设计模式】：曲线采样点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DispersionSamplePoint: Sendable, Codable, Equatable, Hashable {
    /// 采样光波长（nm）。
    public let wavelengthNm: Double
    /// 精确 Sellmeier 相折射率 $n(\lambda)$。
    public let refractiveIndex: Double
    /// 群折射率 $n_g(\lambda)$。
    public let groupIndex: Double
    /// 色散斜率 $dn/d\lambda$（$\mathrm{nm}^{-1}$）。
    public let slopePerNm: Double
    /// 群速度色散（$\mathrm{fs^2/mm}$）。
    public let groupVelocityDispersionFs2PerMm: Double
    /// 与柯西拟合之间的残差。
    public let cauchyResidual: Double

    /// 【业务意图】：构造单波长色散剖面采样点。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        wavelengthNm: Double,
        refractiveIndex: Double,
        groupIndex: Double,
        slopePerNm: Double,
        groupVelocityDispersionFs2PerMm: Double,
        cauchyResidual: Double
    ) {
        self.wavelengthNm = wavelengthNm
        self.refractiveIndex = refractiveIndex
        self.groupIndex = groupIndex
        self.slopePerNm = slopePerNm
        self.groupVelocityDispersionFs2PerMm = groupVelocityDispersionFs2PerMm
        self.cauchyResidual = cauchyResidual
    }
}

/// 【职责说明】：汇总单种玻璃的全套阿贝特征量、部分色散异常值及采样曲线，用于玻璃对比图谱展示。
/// 【设计模式】：材料色散报告值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GlassDispersionProfile: Sendable, Codable, Equatable {
    /// 玻璃材料种类。
    public let glassKind: OpticalGlassKind
    /// 英文材料名称。
    public let displayName: String
    /// 国际六位玻璃码。
    public let internationalCode: String
    /// 实测 d 线折射率 $n_d$。
    public let indexNd: Double
    /// 实测 F 线折射率 $n_F$。
    public let indexNF: Double
    /// 实测 C 线折射率 $n_C$。
    public let indexNC: Double
    /// 实测 g 线折射率 $n_g$。
    public let indexNg: Double
    /// 精确计算的阿贝数 $V_d$。
    public let abbeVd: Double
    /// 精确计算的绿光阿贝数 $V_e$。
    public let abbeVe: Double
    /// 相对部分色散 $P_{g,F}$。
    public let partialDispersionPgF: Double
    /// 偏离正常玻璃线的反常色散 $\Delta P_{g,F}$。
    public let anomalousDeltaPgF: Double
    /// 局部可见光柯西拟合参数。
    public let cauchyApproximation: CauchyApproximationParameters
    /// 采样曲线节点序列。
    public let samples: [DispersionSamplePoint]

    /// 【业务意图】：初始化玻璃全谱色散分析报告。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        glassKind: OpticalGlassKind,
        displayName: String,
        internationalCode: String,
        indexNd: Double,
        indexNF: Double,
        indexNC: Double,
        indexNg: Double,
        abbeVd: Double,
        abbeVe: Double,
        partialDispersionPgF: Double,
        anomalousDeltaPgF: Double,
        cauchyApproximation: CauchyApproximationParameters,
        samples: [DispersionSamplePoint]
    ) {
        self.glassKind = glassKind
        self.displayName = displayName
        self.internationalCode = internationalCode
        self.indexNd = indexNd
        self.indexNF = indexNF
        self.indexNC = indexNC
        self.indexNg = indexNg
        self.abbeVd = abbeVd
        self.abbeVe = abbeVe
        self.partialDispersionPgF = partialDispersionPgF
        self.anomalousDeltaPgF = anomalousDeltaPgF
        self.cauchyApproximation = cauchyApproximation
        self.samples = samples
    }
}

/// 【职责说明】：量化任意一对冠冕-火石玻璃组合的消色差匹配优度与残留二级光谱焦移。
/// 【设计模式】：玻璃配对评估值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CrownFlintPairAnalysis: Sendable, Codable, Equatable {
    /// 正透镜冠冕玻璃。
    public let crownGlass: OpticalGlassKind
    /// 负透镜火石玻璃。
    public let flintGlass: OpticalGlassKind
    /// 阿贝数之差 $\Delta V_d = V_{\mathrm{crown}} - V_{\mathrm{flint}}$（越大曲率越温和）。
    public let abbeDifference: Double
    /// 部分色散之差 $\Delta P_{g,F} = P_{\mathrm{crown}} - P_{\mathrm{flint}}$。
    public let partialDispersionDifference: Double
    /// 正负元件光焦度分配比 $|\Phi_1 / \Phi_2| = V_1 / V_2$。
    public let powerMagnitudeRatio: Double
    /// 二级光谱因子 $(P_1 - P_2)/(V_1 - V_2)$，乘以系统焦距即得 g-F 残余焦移。
    public let secondarySpectrumFactor: Double
    /// 归一化表面弯曲剧烈度指标（越低代表球差和公差越容易控制）。
    public let surfaceSteepnessStressIndex: Double
    /// 英文配对物理评述。
    public let engineeringNote: String

    /// 【业务意图】：构建玻璃消色差组合分析报告。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        crownGlass: OpticalGlassKind,
        flintGlass: OpticalGlassKind,
        abbeDifference: Double,
        partialDispersionDifference: Double,
        powerMagnitudeRatio: Double,
        secondarySpectrumFactor: Double,
        surfaceSteepnessStressIndex: Double,
        engineeringNote: String
    ) {
        self.crownGlass = crownGlass
        self.flintGlass = flintGlass
        self.abbeDifference = abbeDifference
        self.partialDispersionDifference = partialDispersionDifference
        self.powerMagnitudeRatio = powerMagnitudeRatio
        self.secondarySpectrumFactor = secondarySpectrumFactor
        self.surfaceSteepnessStressIndex = surfaceSteepnessStressIndex
        self.engineeringNote = engineeringNote
    }
}

/// 【职责说明】：集中管理与调度全部光学玻璃色散策略，提供按波长查询折射率、空气折射率模型与玻璃配对检索。
/// 【设计模式】：注册表与策略工厂（Strategy Registry）。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)，允许运行时扩展注入新 `OpticalDispersionStrategy`。
public struct OpticalDispersionRegistry: Sendable {
    private let strategies: [OpticalGlassKind: any OpticalDispersionStrategy]

    /// 默认内置全套六种标准玻璃/晶体的色散策略注册表。
    public static let standard = OpticalDispersionRegistry()

    /// 【业务意图】：构建光学玻璃色散注册表，默认加载 N-BK7、N-F2、CaF2、Fused Silica、N-SF11 与 K9。
    /// 【边界条件】：外部传入策略数组可覆盖默认材料实现。
    /// 【副作用说明】：纯内存值构造。
    public init(strategies customStrategies: [any OpticalDispersionStrategy]? = nil) {
        var table: [OpticalGlassKind: any OpticalDispersionStrategy] = [
            .nBK7: NBK7DispersionStrategy(),
            .nF2: NF2DispersionStrategy(),
            .caF2: CaF2DispersionStrategy(),
            .fusedSilica: FusedSilicaDispersionStrategy(),
            .nSF11: NSF11DispersionStrategy(),
            .crownK9: CrownK9DispersionStrategy()
        ]
        if let customStrategies {
            for strategy in customStrategies {
                table[strategy.glassKind] = strategy
            }
        }
        self.strategies = table
    }

    /// 【业务意图】：按开闭原则生成附加或替换了新玻璃策略的注册表副本。
    /// 【边界条件】：原注册表保持不可变。
    /// 【副作用说明】：纯函数，返回新实例。
    public func registering(_ strategy: any OpticalDispersionStrategy) -> OpticalDispersionRegistry {
        var updated = Array(strategies.values.filter { $0.glassKind != strategy.glassKind })
        updated.append(strategy)
        return OpticalDispersionRegistry(strategies: updated)
    }

    /// 【业务意图】：查询指定玻璃对应的 `OpticalDispersionStrategy` 实例。
    /// 【边界条件】：确保标准六种枚举均必定命中有效策略。
    /// 【副作用说明】：只读查询。
    public func strategy(for glass: OpticalGlassKind) -> any OpticalDispersionStrategy {
        if let hit = strategies[glass] {
            return hit
        }
        return NBK7DispersionStrategy()
    }

    /// 【业务意图】：查询介质（含可选玻璃或空气/真空）在指定波长的折射率。
    /// 【边界条件】：`glass == nil` 时返回标准空气折射率 `1.0`（或配合环境空气函数使用）。
    /// 【副作用说明】：纯计算。
    public func refractiveIndex(
        for glass: OpticalGlassKind?,
        atWavelengthNm wavelengthNm: Double
    ) throws -> Double {
        guard let glass else { return 1.0 }
        return try strategy(for: glass).refractiveIndex(wavelengthNanometers: wavelengthNm)
    }

    /// 【业务意图】：求玻璃在指定波长的色散斜率 $dn/d\lambda$（$\mathrm{nm}^{-1}$）。
    /// 【边界条件】：真空返回 `0.0`。
    /// 【副作用说明】：纯函数。
    public func dispersionSlopePerNm(
        for glass: OpticalGlassKind?,
        atWavelengthNm wavelengthNm: Double
    ) throws -> Double {
        guard let glass else { return 0.0 }
        return try strategy(for: glass).dispersionSlopePerNm(wavelengthNanometers: wavelengthNm)
    }

    /// 【业务意图】：采用简化 Edlén/Ciddor 方程计算标准干燥空气在不同温度、气压下的绝对折射率（用于精密天文定标）。
    /// 【边界条件】：气压限制非负，波长限制至少 `250 nm`。
    /// 【副作用说明】：纯函数。
    public static func ambientAirIndex(
        wavelengthNm: Double,
        temperatureCelsius: Double = 20.0,
        pressureHPa: Double = 1_013.25
    ) -> Double {
        let lamUm = max(0.25, wavelengthNm / 1_000.0)
        let sigma2 = 1.0 / (lamUm * lamUm)
        let dryStdRefractivity = 1e-8 * (
            8_342.54
            + 2_406_147.0 / (130.0 - sigma2)
            + 15_998.0 / (38.9 - sigma2)
        )
        let pressureRatio = max(0.0, pressureHPa) / 1_013.25
        let tempScale = (1.0 + 0.003671 * 20.0) / max(0.2, 1.0 + 0.003671 * temperatureCelsius)
        return 1.0 + dryStdRefractivity * pressureRatio * tempScale
    }

    /// 【业务意图】：生成指定玻璃全光谱色散采样曲线报告。
    /// 【边界条件】：采样点若无传入，默认从 400 nm 到 760 nm 每 20 nm 采样；若采样点或标准谱线超出有效透射波段则抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯函数。
    public func buildDispersionProfile(
        for glass: OpticalGlassKind,
        wavelengthsNm: [Double]? = nil
    ) throws -> GlassDispersionProfile {
        let strat = strategy(for: glass)
        let cauchy = try strat.fitCauchyApproximation()

        let grid: [Double]
        if let wavelengthsNm, !wavelengthsNm.isEmpty {
            grid = wavelengthsNm
        } else {
            grid = stride(from: 400.0, through: 760.0, by: 20.0).map { $0 }
        }

        let points: [DispersionSamplePoint] = try grid.map { lam in
            let n = try strat.refractiveIndex(wavelengthNanometers: lam)
            let slope = try strat.dispersionSlopePerNm(wavelengthNanometers: lam)
            let gvd = try strat.groupVelocityDispersionFs2PerMm(wavelengthNanometers: lam)
            let ng = n - lam * slope
            let residual = abs(n - cauchy.approximateIndex(wavelengthNanometers: lam))
            return DispersionSamplePoint(
                wavelengthNm: lam,
                refractiveIndex: n,
                groupIndex: ng,
                slopePerNm: slope,
                groupVelocityDispersionFs2PerMm: gvd,
                cauchyResidual: residual
            )
        }

        let nd = try strat.refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.dLine588.wavelengthNm)
        let nF = try strat.refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.fLine486.wavelengthNm)
        let nC = try strat.refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.cLine656.wavelengthNm)
        let ngLine = try strat.refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.gLine436.wavelengthNm)

        return GlassDispersionProfile(
            glassKind: glass,
            displayName: glass.displayName,
            internationalCode: strat.internationalGlassCode(),
            indexNd: nd,
            indexNF: nF,
            indexNC: nC,
            indexNg: ngLine,
            abbeVd: strat.abbeNumberVd(),
            abbeVe: strat.abbeNumberVe(),
            partialDispersionPgF: strat.partialDispersionPgF(),
            anomalousDeltaPgF: strat.anomalousPartialDispersionDeltaPgF(),
            cauchyApproximation: cauchy,
            samples: points
        )
    }

    /// 【业务意图】：定量对比一对冠冕和火石玻璃在消色差物镜中的配对特性。
    /// 【边界条件】：若两者阿贝数过于接近（`< 4.0`），提示曲率过大不可行；若 d 线超出玻璃通带则抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯函数。
    public func compareCrownFlintPair(
        crown: OpticalGlassKind,
        flint: OpticalGlassKind
    ) throws -> CrownFlintPairAnalysis {
        let crownStrat = strategy(for: crown)
        let flintStrat = strategy(for: flint)
        let v1 = crownStrat.abbeNumberVd()
        let v2 = flintStrat.abbeNumberVd()
        let p1 = crownStrat.partialDispersionPgF()
        let p2 = flintStrat.partialDispersionPgF()
        let dv = v1 - v2
        let dp = p1 - p2
        let safeDV = abs(dv) > 1.0 ? dv : (dv >= 0.0 ? 1.0 : -1.0)
        let secFactor = dp / safeDV
        let powerRatio = v1 / max(1.0, v2)
        let nd1 = try crownStrat.refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.dLine588.wavelengthNm)
        let nd2 = try flintStrat.refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.dLine588.wavelengthNm)
        let stressIndex = (v1 / max(2.0, abs(dv))) / max(0.25, nd1 - 1.0) + (v2 / max(2.0, abs(dv))) / max(0.25, nd2 - 1.0)

        let note: String
        if dv < 6.0 {
            note = "Abbe separation is too small; element powers and lens curvatures would explode."
        } else if abs(secFactor) < 0.0012 {
            note = "Low secondary spectrum pair suitable for near-apochromatic visual telescopes."
        } else {
            note = "Well-separated achromatic doublet pair balancing gentle radii against secondary violet halo."
        }

        return CrownFlintPairAnalysis(
            crownGlass: crown,
            flintGlass: flint,
            abbeDifference: dv,
            partialDispersionDifference: dp,
            powerMagnitudeRatio: powerRatio,
            secondarySpectrumFactor: secFactor,
            surfaceSteepnessStressIndex: stressIndex,
            engineeringNote: note
        )
    }

    /// 【业务意图】：在全部可用玻璃中为指定冠冕玻璃挑选二级光谱最小且可行性最高的火石配对。
    /// 【边界条件】：自动排除阿贝差不足 `8.0` 的候选材料；若底层策略 d 线越界则抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯查询函数。
    public func optimalFlintMatch(forCrown crown: OpticalGlassKind) throws -> CrownFlintPairAnalysis {
        let candidates = try OpticalGlassKind.allCases
            .filter { $0 != crown }
            .map { try compareCrownFlintPair(crown: crown, flint: $0) }
            .filter { $0.abbeDifference >= 8.0 }
        if let best = candidates.min(by: {
            (abs($0.secondarySpectrumFactor) * 1_000.0 + $0.surfaceSteepnessStressIndex * 0.12)
                < (abs($1.secondarySpectrumFactor) * 1_000.0 + $1.surfaceSteepnessStressIndex * 0.12)
        }) {
            return best
        }
        return try compareCrownFlintPair(crown: crown, flint: .nF2)
    }
}

/// 【职责说明】：标识消色差双合透镜的结构形式（胶合式、空气隙夫琅禾费式、火石前移斯坦海尔式）。
/// 【设计模式】：结构配置枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum DoubletConfigurationKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 传统密接胶合双合透镜（内表面曲率 $R_2 = R_3$）。
    case cementedContact
    /// 空气隙分离夫琅禾费双合透镜（允许独立调节内面消除球差与彗差）。
    case airSpacedFraunhofer
    /// 斯坦海尔火石前置双合透镜（负火石在前、正冠冕在后）。
    case steinheilFlintFirst
}

/// 【职责说明】：封装消色差双合透镜薄透镜光焦度分裂与曲率设计请求参数。
/// 【设计模式】：参数对象（Parameter Object）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DoubletPrescriptionRequest: Sendable, Codable, Equatable {
    /// 正光焦度冠冕玻璃牌号。
    public let crownGlass: OpticalGlassKind
    /// 负光焦度火石玻璃牌号。
    public let flintGlass: OpticalGlassKind
    /// 目标有效焦距 $f_{\mathrm{eff}}$（单位：mm，正值）。
    public let targetFocalLengthMM: Double
    /// 有效通光孔径直径（单位：mm）。
    public let apertureDiameterMM: Double
    /// 双合结构布局类型。
    public let configurationKind: DoubletConfigurationKind
    /// 前正透镜中心厚度（mm）。
    public let crownCenterThicknessMM: Double
    /// 后负透镜中心厚度（mm）。
    public let flintCenterThicknessMM: Double

    /// 【业务意图】：构造双合消色差求解输入规格。
    /// 【边界条件】：焦距至少 `40.0 mm`，口径至少 `8.0 mm`。
    /// 【副作用说明】：无。
    public init(
        crownGlass: OpticalGlassKind = .nBK7,
        flintGlass: OpticalGlassKind = .nF2,
        targetFocalLengthMM: Double = 600.0,
        apertureDiameterMM: Double = 80.0,
        configurationKind: DoubletConfigurationKind = .airSpacedFraunhofer,
        crownCenterThicknessMM: Double = 10.0,
        flintCenterThicknessMM: Double = 6.0
    ) {
        self.crownGlass = crownGlass
        self.flintGlass = flintGlass
        self.targetFocalLengthMM = max(40.0, targetFocalLengthMM)
        self.apertureDiameterMM = max(8.0, apertureDiameterMM)
        self.configurationKind = configurationKind
        self.crownCenterThicknessMM = max(2.0, crownCenterThicknessMM)
        self.flintCenterThicknessMM = max(2.0, flintCenterThicknessMM)
    }
}

/// 【职责说明】：存储消色差双合透镜求解所得的光焦度分配、各光学面曲率半径、预测二级光谱偏移及可直接追迹的元件组。
/// 【设计模式】：设计处方值对象（Optical Prescription Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AchromaticDoubletPrescription: Sendable, Codable, Equatable {
    /// 请求参数快照。
    public let request: DoubletPrescriptionRequest
    /// 总系统目标光焦度 $\Phi = 1/f$（$\mathrm{mm}^{-1}$）。
    public let totalPowerPerMM: Double
    /// 冠冕正透镜分担光焦度 $\Phi_1$（$\mathrm{mm}^{-1}$）。
    public let crownPowerPerMM: Double
    /// 火石负透镜分担光焦度 $\Phi_2$（$\mathrm{mm}^{-1}$）。
    public let flintPowerPerMM: Double
    /// 冠冕透镜单镜焦距 $f_1$（$\mathrm{mm}$）。
    public let crownFocalLengthMM: Double
    /// 火石透镜单镜焦距 $f_2$（$\mathrm{mm}$）。
    public let flintFocalLengthMM: Double
    /// 第一曲率半径 $R_1$（$\mathrm{mm}$）。
    public let radiusR1MM: Double
    /// 第二曲率半径 $R_2$（$\mathrm{mm}$）。
    public let radiusR2MM: Double
    /// 第三曲率半径 $R_3$（$\mathrm{mm}$）。
    public let radiusR3MM: Double
    /// 第四曲率半径 $R_4$（$\mathrm{mm}$）。
    public let radiusR4MM: Double
    /// 冠冕元件优化 Coddington 弯曲形状因子 $X_1$。
    public let crownCoddingtonShapeFactor: Double
    /// 理论预测 g-F/C 二级光谱纵向焦点漂移（$\mathrm{mm}$）。
    public let predictedSecondarySpectrumMM: Double
    /// 配对分析摘要。
    public let pairAnalysis: CrownFlintPairAnalysis

    /// 【业务意图】：根据当前求解处方生成可直接装配入 `OpticalTrain` 的前后两片 `OpticalElement` 阵列。
    /// 【边界条件】：自动加入 0.25 mm 空气隙（胶合式设为直接共享后表面空气界限微隙 `0.02 mm` 以保持介质序列简洁），并保证最小安全孔径。
    /// 【副作用说明】：纯值对象构造。
    public func buildOpticalElements(
        startingZMM: Double = 5.0
    ) -> [OpticalElement] {
        let halfAperture = request.apertureDiameterMM * 0.5
        let airGap: Double
        switch request.configurationKind {
        case .cementedContact: airGap = 0.02
        case .airSpacedFraunhofer: airGap = 0.25
        case .steinheilFlintFirst: airGap = 0.30
        }

        if request.configurationKind == .steinheilFlintFirst {
            let z1 = startingZMM
            let z2 = z1 + request.flintCenterThicknessMM
            let z3 = z2 + airGap
            let z4 = z3 + request.crownCenterThicknessMM
            let flintElement = OpticalElement(
                name: "\(request.flintGlass.displayName) Front Flint",
                role: .flintCorrectorLens,
                frontSurface: OpticalSurface(
                    label: "Front Flint Surface (R1)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: z1,
                    radiusOfCurvatureMM: radiusR1MM,
                    clearApertureRadiusMM: halfAperture,
                    materialBefore: nil,
                    materialAfter: request.flintGlass
                ),
                backSurface: OpticalSurface(
                    label: "Inner Flint Surface (R2)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: z2,
                    radiusOfCurvatureMM: radiusR2MM,
                    clearApertureRadiusMM: halfAperture,
                    materialBefore: request.flintGlass,
                    materialAfter: nil
                ),
                glassKind: request.flintGlass
            )
            let crownElement = OpticalElement(
                name: "\(request.crownGlass.displayName) Rear Crown",
                role: .objectiveLens,
                frontSurface: OpticalSurface(
                    label: "Inner Crown Surface (R3)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: z3,
                    radiusOfCurvatureMM: radiusR3MM,
                    clearApertureRadiusMM: halfAperture,
                    materialBefore: nil,
                    materialAfter: request.crownGlass
                ),
                backSurface: OpticalSurface(
                    label: "Rear Crown Surface (R4)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: z4,
                    radiusOfCurvatureMM: radiusR4MM,
                    clearApertureRadiusMM: halfAperture,
                    materialBefore: request.crownGlass,
                    materialAfter: nil
                ),
                glassKind: request.crownGlass
            )
            return [flintElement, crownElement]
        }

        let z1 = startingZMM
        let z2 = z1 + request.crownCenterThicknessMM
        let z3 = z2 + airGap
        let z4 = z3 + request.flintCenterThicknessMM
        let crownElement = OpticalElement(
            name: "\(request.crownGlass.displayName) Crown Objective",
            role: .objectiveLens,
            frontSurface: OpticalSurface(
                label: "Front Crown Surface (R1)",
                surfaceKind: .spherical,
                vertexZMillimeters: z1,
                radiusOfCurvatureMM: radiusR1MM,
                clearApertureRadiusMM: halfAperture,
                materialBefore: nil,
                materialAfter: request.crownGlass
            ),
            backSurface: OpticalSurface(
                label: "Rear Crown Surface (R2)",
                surfaceKind: .spherical,
                vertexZMillimeters: z2,
                radiusOfCurvatureMM: radiusR2MM,
                clearApertureRadiusMM: halfAperture,
                materialBefore: request.crownGlass,
                materialAfter: nil
            ),
            glassKind: request.crownGlass
        )
        let flintElement = OpticalElement(
            name: "\(request.flintGlass.displayName) Flint Corrector",
            role: .flintCorrectorLens,
            frontSurface: OpticalSurface(
                label: "Front Flint Surface (R3)",
                surfaceKind: .spherical,
                vertexZMillimeters: z3,
                radiusOfCurvatureMM: radiusR3MM,
                clearApertureRadiusMM: halfAperture,
                materialBefore: nil,
                materialAfter: request.flintGlass
            ),
            backSurface: OpticalSurface(
                label: "Rear Flint Surface (R4)",
                surfaceKind: .spherical,
                vertexZMillimeters: z4,
                radiusOfCurvatureMM: radiusR4MM,
                clearApertureRadiusMM: halfAperture,
                materialBefore: request.flintGlass,
                materialAfter: nil
            ),
            glassKind: request.flintGlass
        )
        return [crownElement, flintElement]
    }
}

/// 【职责说明】：执行薄透镜消色差条件 $\Phi_1/V_1 + \Phi_2/V_2 = 0$ 与 Coddington 最低球差弯曲因子求解。
/// 【设计模式】：领域求解服务（Domain Solver Service）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)。
public struct AchromaticDoubletSolver: Sendable {
    private let registry: OpticalDispersionRegistry

    /// 【业务意图】：构建消色差双合透镜计算器。
    /// 【边界条件】：可注入自定义玻璃色散注册表。
    /// 【副作用说明】：无。
    public init(registry: OpticalDispersionRegistry = .standard) {
        self.registry = registry
    }

    /// 【业务意图】：基于给定目标焦距与玻璃组合，解析分配正负光焦度并解算球差受控的四个表面曲率半径。
    /// 【边界条件】：若两种玻璃阿贝数差过小，抛出 `ApsisError.invalidOpticalSurface`。
    /// 【副作用说明】：纯数值求解。
    public func solve(_ request: DoubletPrescriptionRequest) throws -> AchromaticDoubletPrescription {
        let crownStrat = registry.strategy(for: request.crownGlass)
        let flintStrat = registry.strategy(for: request.flintGlass)
        let v1 = crownStrat.abbeNumberVd()
        let v2 = flintStrat.abbeNumberVd()
        let deltaV = v1 - v2
        guard abs(deltaV) >= 4.0 else {
            throw ApsisError.invalidOpticalSurface(
                surfaceLabel: "\(request.crownGlass.displayName) + \(request.flintGlass.displayName)",
                reason: "Crown and flint Abbe numbers are too close to form an achromatic doublet"
            )
        }

        let phiTotal = 1.0 / request.targetFocalLengthMM
        let phi1 = phiTotal * (v1 / deltaV)
        let phi2 = -phiTotal * (v2 / deltaV)

        let dLine = FraunhoferSpectralLine.dLine588.wavelengthNm
        let n1 = try crownStrat.refractiveIndex(wavelengthNanometers: dLine)
        let n2 = try flintStrat.refractiveIndex(wavelengthNanometers: dLine)
        let pairAnalysis = try registry.compareCrownFlintPair(crown: request.crownGlass, flint: request.flintGlass)

        // Coddington 无限远物距（共轭因子 Y = -1）最佳抗球差形状因子：
        // X_opt = -2 * (n^2 - 1) / (n + 2) * Y = +2 * (n^2 - 1) / (n + 2)
        // 为使负火石内面得以紧凑贴合或构成经典 Fraunhofer 双合（R2 ≈ R3 < 0），取温和正向弯曲 X1
        let coddingtonMinimum = (2.0 * (n1 * n1 - 1.0)) / (n1 + 2.0)
        let selectedShapeX = request.configurationKind == .steinheilFlintFirst ? 0.35 : max(0.05, min(0.75, coddingtonMinimum * 0.14))

        let cDiff1 = phi1 / (n1 - 1.0)
        let c1 = 0.5 * cDiff1 * (1.0 + selectedShapeX)
        let c2 = 0.5 * cDiff1 * (selectedShapeX - 1.0)

        let cDiff2 = phi2 / (n2 - 1.0)
        let r1: Double
        let r2: Double
        let r3: Double
        let r4: Double

        switch request.configurationKind {
        case .cementedContact:
            let c3 = c2
            let c4 = c3 - cDiff2
            r1 = safeRadius(fromCurvature: c1)
            r2 = safeRadius(fromCurvature: c2)
            r3 = safeRadius(fromCurvature: c3)
            r4 = safeRadius(fromCurvature: c4)
        case .airSpacedFraunhofer:
            // Fraunhofer 经典前冠后火石、内面近似共心曲率，略微调校内弯减小边缘球差
            let c3 = c2 * 0.996
            let c4 = c3 - cDiff2
            r1 = safeRadius(fromCurvature: c1)
            r2 = safeRadius(fromCurvature: c2)
            r3 = safeRadius(fromCurvature: c3)
            r4 = safeRadius(fromCurvature: c4)
        case .steinheilFlintFirst:
            // 负火石前置结构：火石前弯面对入射光，后冠冕完成主会聚
            let cFlint1 = -cDiff2 * 0.35
            let cFlint2 = cFlint1 - cDiff2
            let cCrown3 = cFlint2 * 0.96
            let cCrown4 = cCrown3 - cDiff1
            r1 = safeRadius(fromCurvature: cFlint1)
            r2 = safeRadius(fromCurvature: cFlint2)
            r3 = safeRadius(fromCurvature: cCrown3)
            r4 = safeRadius(fromCurvature: cCrown4)
        }

        let secondaryShiftMM = request.targetFocalLengthMM * pairAnalysis.secondarySpectrumFactor

        return AchromaticDoubletPrescription(
            request: request,
            totalPowerPerMM: phiTotal,
            crownPowerPerMM: phi1,
            flintPowerPerMM: phi2,
            crownFocalLengthMM: 1.0 / phi1,
            flintFocalLengthMM: 1.0 / phi2,
            radiusR1MM: r1,
            radiusR2MM: r2,
            radiusR3MM: r3,
            radiusR4MM: r4,
            crownCoddingtonShapeFactor: selectedShapeX,
            predictedSecondarySpectrumMM: secondaryShiftMM,
            pairAnalysis: pairAnalysis
        )
    }

    private func safeRadius(fromCurvature c: Double) -> Double {
        guard abs(c) > 1e-7 else { return 1.0e8 }
        return 1.0 / c
    }
}

/// 【职责说明】：存储三片式复消色差（APO）镜组的 $3 \times 3$ 联立线性方程组光焦度解及三波长焦点重合指标。
/// 【设计模式】：设计处方值对象（Apochromat Prescription Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ApochromaticTripletPrescription: Sendable, Codable, Equatable {
    /// 第一片光学玻璃。
    public let firstGlass: OpticalGlassKind
    /// 第二片光学玻璃（通常为具备正 $\Delta P_{g,F}$ 异常色散的 CaF2 萤石晶体）。
    public let secondGlass: OpticalGlassKind
    /// 第三片光学玻璃。
    public let thirdGlass: OpticalGlassKind
    /// 目标有效焦距（mm）。
    public let targetFocalLengthMM: Double
    /// 三个元件分担的光焦度（$\mathrm{mm}^{-1}$）。
    public let elementPowersPerMM: [Double]
    /// 三个元件的单镜焦距（$\mathrm{mm}$）。
    public let elementFocalLengthsMM: [Double]
    /// 系统曲率陡峭总应力（绝对光焦度之和除以总光焦度 $|\Phi_1|+|\Phi_2|+|\Phi_3| / |\Phi|$）。
    public let powerStressRatio: Double
    /// 英文求解评估说明。
    public let summaryNote: String

    /// 【业务意图】：构建三片式复消色差光焦度解算结果。
    /// 【边界条件】：数组长度严格为 3。
    /// 【副作用说明】：无。
    public init(
        firstGlass: OpticalGlassKind,
        secondGlass: OpticalGlassKind,
        thirdGlass: OpticalGlassKind,
        targetFocalLengthMM: Double,
        elementPowersPerMM: [Double],
        elementFocalLengthsMM: [Double],
        powerStressRatio: Double,
        summaryNote: String
    ) {
        self.firstGlass = firstGlass
        self.secondGlass = secondGlass
        self.thirdGlass = thirdGlass
        self.targetFocalLengthMM = targetFocalLengthMM
        self.elementPowersPerMM = elementPowersPerMM
        self.elementFocalLengthsMM = elementFocalLengthsMM
        self.powerStressRatio = powerStressRatio
        self.summaryNote = summaryNote
    }
}

/// 【职责说明】：使用 `Matrix3x3` 精确求逆三片式消二级光谱线性方程组，实现红 C / 蓝 F / 紫 g 三线同焦复消色差求解。
/// 【设计模式】：领域求解服务（Domain Solver Service）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)。
public struct ApochromaticTripletSolver: Sendable {
    private let registry: OpticalDispersionRegistry

    /// 【业务意图】：实例化三片式复消色差求解器。
    /// 【边界条件】：默认使用标准玻璃注册表。
    /// 【副作用说明】：无。
    public init(registry: OpticalDispersionRegistry = .standard) {
        self.registry = registry
    }

    /// 【业务意图】：求取满足 $\sum\Phi_i = \Phi$、$\sum\Phi_i/V_i = 0$ 与 $\sum\Phi_i P_i/V_i = 0$ 的三元件薄透镜光焦度分配。
    /// 【边界条件】：若三种玻璃线性相关（处于同一条正常色散直线上导致矩阵奇异），抛出 `ApsisError.invalidOpticalSurface`。
    /// 【副作用说明】：纯矩阵线性代数运算。
    public func solvePowerDistribution(
        firstGlass: OpticalGlassKind = .fusedSilica,
        secondGlass: OpticalGlassKind = .caF2,
        thirdGlass: OpticalGlassKind = .nF2,
        targetFocalLengthMM: Double = 630.0
    ) throws -> ApochromaticTripletPrescription {
        let clampedFocal = max(50.0, targetFocalLengthMM)
        let phiTotal = 1.0 / clampedFocal
        let glasses = [firstGlass, secondGlass, thirdGlass]

        var abbeValues: [Double] = []
        var partialValues: [Double] = []
        for g in glasses {
            let strat = registry.strategy(for: g)
            abbeValues.append(strat.abbeNumberVd())
            partialValues.append(strat.partialDispersionPgF())
        }

        let matrix = Matrix3x3(
            m00: 1.0,
            m01: 1.0,
            m02: 1.0,
            m10: 1.0 / abbeValues[0],
            m11: 1.0 / abbeValues[1],
            m12: 1.0 / abbeValues[2],
            m20: partialValues[0] / abbeValues[0],
            m21: partialValues[1] / abbeValues[1],
            m22: partialValues[2] / abbeValues[2]
        )

        guard abs(matrix.determinant) > 1e-9, let inv = matrix.inverted() else {
            throw ApsisError.invalidOpticalSurface(
                surfaceLabel: "\(firstGlass.displayName) / \(secondGlass.displayName) / \(thirdGlass.displayName)",
                reason: "Selected glasses lie on the same normal dispersion line and cannot cancel secondary spectrum"
            )
        }

        let solution = inv * Vector3D(x: phiTotal, y: 0.0, z: 0.0)
        let powers = [solution.x, solution.y, solution.z]
        let focals = powers.map { abs($0) > 1e-12 ? (1.0 / $0) : Double.greatestFiniteMagnitude }
        let stressRatio = powers.reduce(0.0) { $0 + abs($1) } / phiTotal

        let summary: String
        if stressRatio < 4.5 {
            summary = "Low-stress apochromatic combination bringing C, F, and g lines to a tight common focus."
        } else {
            summary = "High-power apochromatic triplet requiring steep radii and tight centering tolerances."
        }

        return ApochromaticTripletPrescription(
            firstGlass: firstGlass,
            secondGlass: secondGlass,
            thirdGlass: thirdGlass,
            targetFocalLengthMM: clampedFocal,
            elementPowersPerMM: powers,
            elementFocalLengthsMM: focals,
            powerStressRatio: stressRatio,
            summaryNote: summary
        )
    }
}
