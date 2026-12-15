import Foundation
import SwiftUI

/// 【职责说明】：表示精确的 sRGB 色彩样本，封装线性亮度转换、WCAG 2.1 对比度计算及十六进制解析能力。
/// 【设计模式】：值对象模式 (Value Object)，确保跨线程传递与主题对比度审计的确定性。
/// 【设计原则】：遵循单一职责原则 (SRP) 与不可变值语义，所有色彩运算保持纯函数特征且严格遵守 Swift 6 Sendable 契约。
public struct ApsisColorSwatch: Sendable, Equatable, Hashable, Codable {

    /// 归一化红色通道分量（取值范围 0.0 ~ 1.0）。
    public let red: Double

    /// 归一化绿色通道分量（取值范围 0.0 ~ 1.0）。
    public let green: Double

    /// 归一化蓝色通道分量（取值范围 0.0 ~ 1.0）。
    public let blue: Double

    /// 归一化透明度分量（取值范围 0.0 ~ 1.0）。
    public let alpha: Double

    /// 规范化的大写十六进制描述串（例如 `#070B14`）。
    public let hexString: String

    /// 创建经过通道范围钳位的 sRGB 色彩样本。
    ///
    /// - 【业务意图】：将原始浮点通道稳定钳位到标准 [0, 1] 区间，同时生成标准十六进制编码用于设计与审计。
    /// - 【边界条件】：任意超出 [0, 1] 的非规范通道值都会被安全钳位，避免渲染异常或 NaN 污染对比度计算。
    /// - 【副作用说明】：纯值初始化，无任何外部副作用。
    public init(red: Double, green: Double, blue: Double, alpha: Double = 1.0) {
        let clampedRed = Self.clampChannel(red)
        let clampedGreen = Self.clampChannel(green)
        let clampedBlue = Self.clampChannel(blue)
        let clampedAlpha = Self.clampChannel(alpha)

        self.red = clampedRed
        self.green = clampedGreen
        self.blue = clampedBlue
        self.alpha = clampedAlpha
        self.hexString = Self.formatHex(
            red: clampedRed,
            green: clampedGreen,
            blue: clampedBlue,
            alpha: clampedAlpha
        )
    }

    /// 通过十六进制字符串构造色彩样本，支持 `#RRGGBB`、`RRGGBB`、`#RRGGBBAA` 及 `0x` 前缀。
    ///
    /// - 【业务意图】：允许主题工厂与设计令牌直接使用设计规范中的 Hex 色值构建可审计颜色对象。
    /// - 【边界条件】：当输入字符串格式无效或包含非十六进制字符时，回退到中性深灰 `#808080` 以防崩溃。
    /// - 【副作用说明】：纯字符串解析，无外部状态变更。
    public init(hex: String) {
        let parsed = Self.parseHexChannels(hex)
        self.init(
            red: parsed.red,
            green: parsed.green,
            blue: parsed.blue,
            alpha: parsed.alpha
        )
    }

    /// 将当前 sRGB 样本转换为 SwiftUI 渲染所需的 `Color` 实例。
    ///
    /// - 【业务意图】：隔离数值运算与界面渲染边界，使颜色令牌既能做数学对比度校验又能直接驱动 SwiftUI 视图。
    /// - 【边界条件】：始终指定 `.sRGB` 色彩空间，确保与 WCAG 相对亮度标准一致。
    /// - 【副作用说明】：无副作用。
    public var swiftUIColor: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    /// 计算符合 W3C WCAG 2.1 标准的相对亮度（Relative Luminance，范围 0.0 ~ 1.0）。
    ///
    /// - 【业务意图】：提供精确的生理视觉亮度基准，作为文本与交互控件对比度校验的数学基础。
    /// - 【边界条件】：按照 WCAG 公式在阈值 0.04045 处区分线性段与伽马段（2.4 次幂）。
    /// - 【副作用说明】：纯计算属性，无副作用。
    public var relativeLuminance: Double {
        let rLinear = Self.sRGBChannelToLinear(red)
        let gLinear = Self.sRGBChannelToLinear(green)
        let bLinear = Self.sRGBChannelToLinear(blue)
        return (0.2126 * rLinear) + (0.7152 * gLinear) + (0.0722 * bLinear)
    }

    /// 计算当前色彩与目标背景或前景色之间的 WCAG 2.1 对比度比值（范围 1.0 ~ 21.0）。
    ///
    /// - 【业务意图】：定量检验暗夜天文台主题与白昼星历象牙主题下的可读性是否达到无障碍门槛。
    /// - 【边界条件】：对比度公式对称，自动取较亮色为 L1、较暗色为 L2；透明前景色先与背景做 Alpha 预合成。
    /// - 【副作用说明】：无副作用。
    public func contrastRatio(against background: ApsisColorSwatch) -> Double {
        let composited = alpha < 0.999 ? compositedOver(background) : self
        let lumA = composited.relativeLuminance
        let lumB = background.relativeLuminance
        let lighter = max(lumA, lumB)
        let darker = min(lumA, lumB)
        return (lighter + 0.05) / (darker + 0.05)
    }

    /// 判断当前前景色在指定背景上是否满足 WCAG AA 普通正文对比度标准（>= 4.5:1）。
    ///
    /// - 【业务意图】：快速拦截不达标的正文、遥测标签或强调语义色，保障全应用清晰可读。
    /// - 【边界条件】：严格按照 `>= 4.5` 判断，不放宽临界阈值。
    /// - 【副作用说明】：无副作用。
    public func meetsWCAGAA(against background: ApsisColorSwatch) -> Bool {
        contrastRatio(against: background) >= 4.5
    }

    /// 判断当前前景色在指定背景上是否满足 WCAG AA 大号标题或图形界标标准（>= 3.0:1）。
    ///
    /// - 【业务意图】：校验大型衬线标题、轨道矢量线及状态指示环的可辨识性。
    /// - 【边界条件】：严格按照 `>= 3.0` 判断。
    /// - 【副作用说明】：无副作用。
    public func meetsWCAGAALarge(against background: ApsisColorSwatch) -> Bool {
        contrastRatio(against: background) >= 3.0
    }

    /// 判断当前前景色在指定背景上是否满足 WCAG AAA 强化标准（>= 7.0:1）。
    ///
    /// - 【业务意图】：辅助验证主标题与主要数值读数的超高对比度等级。
    /// - 【边界条件】：严格按照 `>= 7.0` 判断。
    /// - 【副作用说明】：无副作用。
    public func meetsWCAGAAA(against background: ApsisColorSwatch) -> Bool {
        contrastRatio(against: background) >= 7.0
    }

    /// 将当前半透明色彩按照标准 Porter-Duff Source-Over 规则合成到不透明背景之上。
    ///
    /// - 【业务意图】：确保悬浮胶囊与网格刻度等半透明色彩在对比度审计时使用真实混合结果。
    /// - 【边界条件】：背景的 alpha 被视为不透明基底；输出颜色 alpha 固定为 1.0。
    /// - 【副作用说明】：无副作用。
    public func compositedOver(_ background: ApsisColorSwatch) -> ApsisColorSwatch {
        let invAlpha = 1.0 - alpha
        return ApsisColorSwatch(
            red: (red * alpha) + (background.red * invAlpha),
            green: (green * alpha) + (background.green * invAlpha),
            blue: (blue * alpha) + (background.blue * invAlpha),
            alpha: 1.0
        )
    }

    /// 在 sRGB 空间中线性插值生成当前色彩向目标色彩过渡的中间样本。
    ///
    /// - 【业务意图】：用于平滑构建清晰度仪表盘色带或物理状态渐变颜色，无需硬编码离散常量。
    /// - 【边界条件】：插值因子 `fraction` 会被自动钳位至 [0.0, 1.0]。
    /// - 【副作用说明】：无副作用。
    public func interpolated(to target: ApsisColorSwatch, fraction: Double) -> ApsisColorSwatch {
        let t = Self.clampChannel(fraction)
        return ApsisColorSwatch(
            red: red + (target.red - red) * t,
            green: green + (target.green - green) * t,
            blue: blue + (target.blue - blue) * t,
            alpha: alpha + (target.alpha - alpha) * t
        )
    }

    /// 自动微调当前色彩亮度，使其在指定背景上达到目标对比度阈值（例如 4.5:1）。
    ///
    /// - 【业务意图】：在保持原始色相倾向的同时，为亮暗双主题提供可自适应补偿的高可读文字变体。
    /// - 【边界条件】：若背景偏暗则向白色逼近，若背景偏亮则向深墨色逼近；最多迭代 24 次二分查找。
    /// - 【副作用说明】：无副作用。
    public func adjustedForMinimumContrast(
        against background: ApsisColorSwatch,
        minimumRatio: Double = 4.5
    ) -> ApsisColorSwatch {
        if contrastRatio(against: background) >= minimumRatio {
            return self
        }
        let targetPole = background.relativeLuminance < 0.5
            ? ApsisColorSwatch(red: 1.0, green: 1.0, blue: 1.0, alpha: alpha)
            : ApsisColorSwatch(red: 0.04, green: 0.06, blue: 0.1, alpha: alpha)

        var low = 0.0
        var high = 1.0
        var best = targetPole

        for _ in 0..<24 {
            let mid = (low + high) * 0.5
            let candidate = interpolated(to: targetPole, fraction: mid)
            if candidate.contrastRatio(against: background) >= minimumRatio {
                best = candidate
                high = mid
            } else {
                low = mid
            }
        }
        return best
    }

    /// 返回按指定透明度比例缩放后的新色彩样本。
    ///
    /// - 【业务意图】：方便绘制柔和星晕、仪表刻度轨迹与辅助网格线，同时保留源色值元数据。
    /// - 【边界条件】：`newAlpha` 会被安全钳位至 [0.0, 1.0]。
    /// - 【副作用说明】：无副作用。
    public func withAlpha(_ newAlpha: Double) -> ApsisColorSwatch {
        ApsisColorSwatch(red: red, green: green, blue: blue, alpha: newAlpha)
    }

    private static func sRGBChannelToLinear(_ channel: Double) -> Double {
        let c = clampChannel(channel)
        if c <= 0.04045 {
            return c / 12.92
        }
        return pow((c + 0.055) / 1.055, 2.4)
    }

    private static func clampChannel(_ value: Double) -> Double {
        guard value.isFinite else { return 0.0 }
        return min(max(value, 0.0), 1.0)
    }

    private static func formatHex(red: Double, green: Double, blue: Double, alpha: Double) -> String {
        let r = Int((red * 255.0).rounded())
        let g = Int((green * 255.0).rounded())
        let b = Int((blue * 255.0).rounded())
        let a = Int((alpha * 255.0).rounded())
        if a < 255 {
            return String(format: "#%02X%02X%02X%02X", r, g, b, a)
        }
        return String(format: "#%02X%02X%02X", r, g, b)
    }

    private static func parseHexChannels(_ raw: String) -> (red: Double, green: Double, blue: Double, alpha: Double) {
        var sanitized = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if sanitized.hasPrefix("#") {
            sanitized.removeFirst()
        } else if sanitized.lowercased().hasPrefix("0x") {
            sanitized.removeFirst(2)
        }

        guard sanitized.count == 6 || sanitized.count == 8 else {
            return (0.5, 0.5, 0.5, 1.0)
        }

        // 禁止跳过空白并校验扫描器抵达末尾，防止 `"#12ZZZZ"` 或内嵌 `0x` 等畸形串因前缀匹配误解析
        let scanner = Scanner(string: sanitized)
        scanner.charactersToBeSkipped = nil
        var value: UInt64 = 0
        guard !sanitized.lowercased().hasPrefix("0x"),
              scanner.scanHexInt64(&value),
              scanner.isAtEnd else {
            return (0.5, 0.5, 0.5, 1.0)
        }

        switch sanitized.count {
        case 6:
            let r = Double((value & 0xFF0000) >> 16) / 255.0
            let g = Double((value & 0x00FF00) >> 8) / 255.0
            let b = Double(value & 0x0000FF) / 255.0
            return (r, g, b, 1.0)
        case 8:
            let r = Double((value & 0xFF000000) >> 24) / 255.0
            let g = Double((value & 0x00FF0000) >> 16) / 255.0
            let b = Double((value & 0x0000FF00) >> 8) / 255.0
            let a = Double(value & 0x000000FF) / 255.0
            return (r, g, b, a)
        default:
            return (0.5, 0.5, 0.5, 1.0)
        }
    }
}

/// 【职责说明】：记录单个语义色板配对的 WCAG 对比度审计结果，供自动化测试或主题验证器核验。
/// 【设计模式】：数据传输对象 (DTO)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与不可变值语义。
public struct ApsisContrastAuditEntry: Sendable, Equatable, Identifiable {

    /// 审计条目唯一标识符。
    public let id: String

    /// 被检测的前景语义令牌名称。
    public let foregroundName: String

    /// 被检测的背景表面语义名称。
    public let backgroundName: String

    /// 计算得到的精确 WCAG 对比度比值。
    public let contrastRatio: Double

    /// 当前条目要求的最低对比度门槛（如 4.5 或 3.0）。
    public let requiredRatio: Double

    /// 是否通过对比度合规检验。
    public var isCompliant: Bool {
        contrastRatio >= requiredRatio
    }

    /// 构造对比度审计记录条目。
    ///
    /// - 【业务意图】：将可访问性检验指标显式结构化，支持单元测试断言与调试面板输出。
    /// - 【边界条件】：`requiredRatio` 应为正数（通常为 3.0、4.5 或 7.0）。
    /// - 【副作用说明】：无副作用。
    public init(
        foregroundName: String,
        backgroundName: String,
        contrastRatio: Double,
        requiredRatio: Double
    ) {
        self.id = "\(foregroundName)->\(backgroundName)"
        self.foregroundName = foregroundName
        self.backgroundName = backgroundName
        self.contrastRatio = contrastRatio
        self.requiredRatio = requiredRatio
    }
}

/// 【职责说明】：Apsis 完整语义调色板容器，统管暗夜天文台与白昼星历象牙双主题下的画布、表面、墨色、语义强调及物理矢量色值。
/// 【设计模式】：抽象工厂产品接口数据载体 (Abstract Factory Product)。
/// 【设计原则】：遵循开闭原则 (OCP) 与依赖倒置原则 (DIP)，视图组件只消费语义令牌而不耦合具体主题硬编码色值。
public struct ApsisColorTokens: Sendable, Equatable {

    /// 主星空、轨道与光学实验台画布深底色。
    public let canvasVoid: Color

    /// 检视侧栏与分段控制面板主表面色。
    public let surfacePrimary: Color

    /// 课程卡片与悬浮遥测胶囊抬升表面色。
    public let surfaceElevated: Color

    /// 弹出框、命令面板与激活停靠栏覆盖表面色。
    public let surfaceOverlay: Color

    /// 游标刻度线、轨道参考环与光具座主轴网格色。
    public let gridReticle: Color

    /// 1pt 仪器边框与精密分割细线色。
    public let borderHairline: Color

    /// 主要衬线标题与高对比度正文墨色。
    public let inkPrimary: Color

    /// 次级说明文字、遥测字段键名与单位墨色。
    public let inkSecondary: Color

    /// 辅助网格数字、时间戳与弱化注解墨色。
    public let inkMuted: Color

    /// 拱点焦点光晕、近地点卡尺与核心高亮琥珀/黄铜金色。
    public let accentGold: Color

    /// 满足 WCAG AA 文本对比度的拱点金可读文本色。
    public let accentGoldReadable: Color

    /// 速度矢量、光学焦平面与主动射线控制青色/钴蓝色。
    public let accentCyan: Color

    /// 满足 WCAG AA 文本对比度的矢量青可读文本色。
    public let accentCyanReadable: Color

    /// 验证通过、掌握阶段与正确物理推演翡翠绿色。
    public let semanticEmerald: Color

    /// 满足 WCAG AA 文本对比度的翡翠绿可读文本色。
    public let semanticEmeraldReadable: Color

    /// 故障注入信标、循环定义错误与色差警示珊瑚红色。
    public let semanticCoral: Color

    /// 满足 WCAG AA 文本对比度的珊瑚红可读文本色。
    public let semanticCoralReadable: Color

    /// 苏格拉底启发提示与敷衍词检测紫罗兰色。
    public let semanticViolet: Color

    /// 满足 WCAG AA 文本对比度的紫罗兰可读文本色。
    public let semanticVioletReadable: Color

    /// 实心强调按钮内部的高对比度反色墨水。
    public let onAccentInk: Color

    /// 暖光谱恒星与焦点星体标记色。
    public let starWarm: Color

    /// 蓝白热恒星与天体子午标记色。
    public let starBlueWhite: Color

    /// 主开普勒轨道路径与基准光束色。
    public let orbitPathPrimary: Color

    /// 霍曼转移轨道与辅助推演曲线色。
    public let orbitPathTransfer: Color

    /// 长波红光（约 650nm）色散射线色。
    public let rayRed: Color

    /// 中波绿光（约 532nm）基准折射射线色。
    public let rayGreen: Color

    /// 短波蓝光（约 450nm）折射射线色。
    public let rayBlue: Color

    /// 可用于 WCAG 数学校验的主画布样本。
    public let canvasVoidSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的主表面样本。
    public let surfacePrimarySwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的抬升表面样本。
    public let surfaceElevatedSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的覆盖表面样本。
    public let surfaceOverlaySwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的主墨水样本。
    public let inkPrimarySwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的次级墨水样本。
    public let inkSecondarySwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的弱化墨水样本。
    public let inkMutedSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的可读金样本。
    public let accentGoldReadableSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的可读青样本。
    public let accentCyanReadableSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的实心翡翠绿强调底色样本。
    public let semanticEmeraldSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的可读翡翠绿样本。
    public let semanticEmeraldReadableSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的实心珊瑚红强调底色样本。
    public let semanticCoralSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的可读珊瑚红样本。
    public let semanticCoralReadableSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的实心紫罗兰强调底色样本。
    public let semanticVioletSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的可读紫罗兰样本。
    public let semanticVioletReadableSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的按钮反色墨水样本。
    public let onAccentInkSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的实心金色强调底色样本。
    public let accentGoldSwatch: ApsisColorSwatch

    /// 可用于 WCAG 数学校验的实心青色强调底色样本。
    public let accentCyanSwatch: ApsisColorSwatch

    /// 通过全套精确 `ApsisColorSwatch` 构建语义调色板。
    ///
    /// - 【业务意图】：将设计规范中的精确 Hex 色板统一映射为 SwiftUI 颜色和可审计样本，保证渲染与数学检验同源。
    /// - 【边界条件】：调用方应确保传入的所有 `*Readable` 样本与其对应界面表面至少满足 4.5:1 对比度。
    /// - 【副作用说明】：无副作用。
    public init(
        canvasVoid: ApsisColorSwatch,
        surfacePrimary: ApsisColorSwatch,
        surfaceElevated: ApsisColorSwatch,
        surfaceOverlay: ApsisColorSwatch,
        gridReticle: ApsisColorSwatch,
        borderHairline: ApsisColorSwatch,
        inkPrimary: ApsisColorSwatch,
        inkSecondary: ApsisColorSwatch,
        inkMuted: ApsisColorSwatch,
        accentGold: ApsisColorSwatch,
        accentGoldReadable: ApsisColorSwatch,
        accentCyan: ApsisColorSwatch,
        accentCyanReadable: ApsisColorSwatch,
        semanticEmerald: ApsisColorSwatch,
        semanticEmeraldReadable: ApsisColorSwatch,
        semanticCoral: ApsisColorSwatch,
        semanticCoralReadable: ApsisColorSwatch,
        semanticViolet: ApsisColorSwatch,
        semanticVioletReadable: ApsisColorSwatch,
        onAccentInk: ApsisColorSwatch,
        starWarm: ApsisColorSwatch,
        starBlueWhite: ApsisColorSwatch,
        orbitPathPrimary: ApsisColorSwatch,
        orbitPathTransfer: ApsisColorSwatch,
        rayRed: ApsisColorSwatch,
        rayGreen: ApsisColorSwatch,
        rayBlue: ApsisColorSwatch
    ) {
        self.canvasVoid = canvasVoid.swiftUIColor
        self.surfacePrimary = surfacePrimary.swiftUIColor
        self.surfaceElevated = surfaceElevated.swiftUIColor
        self.surfaceOverlay = surfaceOverlay.swiftUIColor
        self.gridReticle = gridReticle.swiftUIColor
        self.borderHairline = borderHairline.swiftUIColor
        self.inkPrimary = inkPrimary.swiftUIColor
        self.inkSecondary = inkSecondary.swiftUIColor
        self.inkMuted = inkMuted.swiftUIColor
        self.accentGold = accentGold.swiftUIColor
        self.accentGoldReadable = accentGoldReadable.swiftUIColor
        self.accentCyan = accentCyan.swiftUIColor
        self.accentCyanReadable = accentCyanReadable.swiftUIColor
        self.semanticEmerald = semanticEmerald.swiftUIColor
        self.semanticEmeraldReadable = semanticEmeraldReadable.swiftUIColor
        self.semanticCoral = semanticCoral.swiftUIColor
        self.semanticCoralReadable = semanticCoralReadable.swiftUIColor
        self.semanticViolet = semanticViolet.swiftUIColor
        self.semanticVioletReadable = semanticVioletReadable.swiftUIColor
        self.onAccentInk = onAccentInk.swiftUIColor
        self.starWarm = starWarm.swiftUIColor
        self.starBlueWhite = starBlueWhite.swiftUIColor
        self.orbitPathPrimary = orbitPathPrimary.swiftUIColor
        self.orbitPathTransfer = orbitPathTransfer.swiftUIColor
        self.rayRed = rayRed.swiftUIColor
        self.rayGreen = rayGreen.swiftUIColor
        self.rayBlue = rayBlue.swiftUIColor

        self.canvasVoidSwatch = canvasVoid
        self.surfacePrimarySwatch = surfacePrimary
        self.surfaceElevatedSwatch = surfaceElevated
        self.surfaceOverlaySwatch = surfaceOverlay
        self.inkPrimarySwatch = inkPrimary
        self.inkSecondarySwatch = inkSecondary
        self.inkMutedSwatch = inkMuted
        self.accentGoldReadableSwatch = accentGoldReadable
        self.accentCyanReadableSwatch = accentCyanReadable
        self.semanticEmeraldSwatch = semanticEmerald
        self.semanticEmeraldReadableSwatch = semanticEmeraldReadable
        self.semanticCoralSwatch = semanticCoral
        self.semanticCoralReadableSwatch = semanticCoralReadable
        self.semanticVioletSwatch = semanticViolet
        self.semanticVioletReadableSwatch = semanticVioletReadable
        self.onAccentInkSwatch = onAccentInk
        self.accentGoldSwatch = accentGold
        self.accentCyanSwatch = accentCyan
    }

    /// 根据归一化费曼清晰度分值（0.0 ~ 1.0）返回平滑过渡且高可读的色彩。
    ///
    /// - 【业务意图】：为清晰度圆环仪表盘及评估指示器提供连续统一的语义色阶映射（珊瑚红 -> 金 -> 翡翠绿）。
    /// - 【边界条件】：分值在区间 [0.0, 1.0] 外会被自动钳位；当 `readable` 为 true 时使用文本级可读色。
    /// - 【副作用说明】：无副作用。
    public func clarityColor(for normalizedScore: Double, readable: Bool = false) -> Color {
        let clamped = min(max(normalizedScore.isFinite ? normalizedScore : 0.0, 0.0), 1.0)
        if clamped < 0.45 {
            return readable ? semanticCoralReadable : semanticCoral
        } else if clamped < 0.70 {
            return readable ? accentGoldReadable : accentGold
        } else {
            return readable ? semanticEmeraldReadable : semanticEmerald
        }
    }

    /// 针对当前调色板执行核心前景色与多级表面及半透明语义高亮底色之间的 WCAG 对比度全量审计。
    ///
    /// - 【业务意图】：供单元测试在暗夜和白昼模式下自动核查所有主要文字、可读强调色、半透明合成高亮底色及实心强调按钮反色墨水均 >= 4.5:1。
    /// - 【边界条件】：覆盖 `canvasVoid`、`surfacePrimary`、`surfaceElevated`、`surfaceOverlay` 四个主要平面、全部 10 组强调底色上的 `onAccentInk` 以及 5 类语义色在不同 Alpha 下的 `compositedOver` 叠底合成。
    /// - 【副作用说明】：纯只读核查，无副作用。
    public func auditReadableContrast() -> [ApsisContrastAuditEntry] {
        let surfaces: [(String, ApsisColorSwatch)] = [
            ("canvasVoid", canvasVoidSwatch),
            ("surfacePrimary", surfacePrimarySwatch),
            ("surfaceElevated", surfaceElevatedSwatch),
            ("surfaceOverlay", surfaceOverlaySwatch)
        ]
        let foregrounds: [(String, ApsisColorSwatch, Double)] = [
            ("inkPrimary", inkPrimarySwatch, 4.5),
            ("inkSecondary", inkSecondarySwatch, 4.5),
            ("inkMuted", inkMutedSwatch, 4.5),
            ("accentGoldReadable", accentGoldReadableSwatch, 4.5),
            ("accentCyanReadable", accentCyanReadableSwatch, 4.5),
            ("semanticEmeraldReadable", semanticEmeraldReadableSwatch, 4.5),
            ("semanticCoralReadable", semanticCoralReadableSwatch, 4.5),
            ("semanticVioletReadable", semanticVioletReadableSwatch, 4.5)
        ]
        let onAccentBackgrounds: [(String, ApsisColorSwatch)] = [
            ("accentGoldReadable", accentGoldReadableSwatch),
            ("accentCyanReadable", accentCyanReadableSwatch),
            ("accentGold", accentGoldSwatch),
            ("accentCyan", accentCyanSwatch),
            ("semanticEmeraldReadable", semanticEmeraldReadableSwatch),
            ("semanticEmerald", semanticEmeraldSwatch),
            ("semanticCoralReadable", semanticCoralReadableSwatch),
            ("semanticCoral", semanticCoralSwatch),
            ("semanticVioletReadable", semanticVioletReadableSwatch),
            ("semanticViolet", semanticVioletSwatch)
        ]
        let tintedHighlightPairs: [(String, ApsisColorSwatch, ApsisColorSwatch)] = [
            ("accentGold", accentGoldSwatch, accentGoldReadableSwatch),
            ("accentCyan", accentCyanSwatch, accentCyanReadableSwatch),
            ("semanticEmerald", semanticEmeraldSwatch, semanticEmeraldReadableSwatch),
            ("semanticCoral", semanticCoralSwatch, semanticCoralReadableSwatch),
            ("semanticViolet", semanticVioletSwatch, semanticVioletReadableSwatch)
        ]
        let isDarkTheme = canvasVoidSwatch.relativeLuminance < 0.5
        let tintAlphas: [Double] = isDarkTheme ? [0.14, 0.22, 0.28] : [0.10, 0.14, 0.20]

        var results: [ApsisContrastAuditEntry] = []
        results.reserveCapacity(
            surfaces.count * foregrounds.count
                + onAccentBackgrounds.count
                + tintedHighlightPairs.count * surfaces.count * tintAlphas.count
        )

        for (fgName, fgSwatch, required) in foregrounds {
            for (bgName, bgSwatch) in surfaces {
                results.append(
                    ApsisContrastAuditEntry(
                        foregroundName: fgName,
                        backgroundName: bgName,
                        contrastRatio: fgSwatch.contrastRatio(against: bgSwatch),
                        requiredRatio: required
                    )
                )
            }
        }

        for (bgName, bgSwatch) in onAccentBackgrounds {
            results.append(
                ApsisContrastAuditEntry(
                    foregroundName: "onAccentInk",
                    backgroundName: bgName,
                    contrastRatio: onAccentInkSwatch.contrastRatio(against: bgSwatch),
                    requiredRatio: 4.5
                )
            )
        }

        for (pairName, vividSwatch, readableSwatch) in tintedHighlightPairs {
            for (bgName, bgSwatch) in surfaces {
                for alpha in tintAlphas {
                    let compositedBg = vividSwatch.withAlpha(alpha).compositedOver(bgSwatch)
                    let alphaLabel = Int((alpha * 100.0).rounded())
                    results.append(
                        ApsisContrastAuditEntry(
                            foregroundName: "\(pairName)Readable",
                            backgroundName: "\(pairName)@\(alphaLabel)%_over_\(bgName)",
                            contrastRatio: readableSwatch.contrastRatio(against: compositedBg),
                            requiredRatio: 4.5
                        )
                    )
                }
            }
        }
        return results
    }

    /// 根据可见光波长（单位：纳米，380nm ~ 750nm）估算连续光谱颜色，用于棱镜色散视觉表现。
    ///
    /// - 【业务意图】：使色散图示与连续光谱标尺拥有物理直观的波长色彩过渡，避免硬编码离散彩虹色。
    /// - 【边界条件】：波长超出 [380, 750] 时钳位至边界值并包含边缘光强衰减系数。
    /// - 【副作用说明】：无副作用。
    public static func wavelengthSwatch(nanometers: Double) -> ApsisColorSwatch {
        let wl = min(max(nanometers.isFinite ? nanometers : 550.0, 380.0), 750.0)
        let r: Double
        let g: Double
        let b: Double

        switch wl {
        case 380..<440:
            r = -(wl - 440.0) / (440.0 - 380.0)
            g = 0.0
            b = 1.0
        case 440..<490:
            r = 0.0
            g = (wl - 440.0) / (490.0 - 440.0)
            b = 1.0
        case 490..<510:
            r = 0.0
            g = 1.0
            b = -(wl - 510.0) / (510.0 - 490.0)
        case 510..<580:
            r = (wl - 510.0) / (580.0 - 510.0)
            g = 1.0
            b = 0.0
        case 580..<645:
            r = 1.0
            g = -(wl - 645.0) / (645.0 - 580.0)
            b = 0.0
        default:
            r = 1.0
            g = 0.0
            b = 0.0
        }

        let attenuation: Double
        switch wl {
        case 380..<420:
            attenuation = 0.3 + 0.7 * (wl - 380.0) / (420.0 - 380.0)
        case 420..<700:
            attenuation = 1.0
        default:
            attenuation = 0.3 + 0.7 * (750.0 - wl) / (750.0 - 700.0)
        }

        let gamma = 0.8
        let adjR = r > 0 ? pow(r * attenuation, gamma) : 0.0
        let adjG = g > 0 ? pow(g * attenuation, gamma) : 0.0
        let adjB = b > 0 ? pow(b * attenuation, gamma) : 0.0
        return ApsisColorSwatch(red: adjR, green: adjG, blue: adjB, alpha: 1.0)
    }
}

/// 【职责说明】：为 SwiftUI `Color` 提供直接通过十六进制字符串构建的便捷扩展。
/// 【设计模式】：适配器扩展 (Extension Adapter)。
/// 【设计原则】：遵循开闭原则 (OCP)，在不污染系统标准类型前提下补充领域色彩构造方法。
public extension Color {

    /// 使用十六进制色彩编码（如 `#F4B852`）构造 SwiftUI `Color`。
    ///
    /// - 【业务意图】：在设计系统或局部图形绘制中快速创建精确 sRGB 色值。
    /// - 【边界条件】：委托 `ApsisColorSwatch(hex:)` 解析，遇到非法编码将安全回退到中性灰。
    /// - 【副作用说明】：无副作用。
    init(apsisHex: String) {
        self = ApsisColorSwatch(hex: apsisHex).swiftUIColor
    }
}
