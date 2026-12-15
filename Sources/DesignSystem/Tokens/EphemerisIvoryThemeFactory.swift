import Foundation
import SwiftUI

/// 【职责说明】：实现白昼星历象牙（Ephemeris Ivory）混凝土主题工厂，对标 Brilliant 暖白档案纸版面、清晰衬线与蓝图钴蓝墨色美学。
/// 【设计模式】：抽象工厂模式的具体工厂 (Concrete Factory)。
/// 【设计原则】：遵循开闭原则 (OCP) 与里氏替换原则 (LSP)，与暗夜天文台工厂保持结构对等，并保证在最暗凹槽表面上仍达 WCAG AA 对比度。
public struct EphemerisIvoryThemeFactory: ApsisThemeFactory, Sendable {

    /// 当前具体工厂产出的主题模式（固定为 `.ivory`）。
    public let mode: ApsisThemeMode = .ivory

    /// 创建白昼星历象牙具体主题工厂实例。
    ///
    /// - 【业务意图】：允许主题体系在日间研究模式或用户主动偏好浅色高清晰度版面时生成完整浅色令牌。
    /// - 【边界条件】：无外部状态依赖，可在并发上下文中直接实例化。
    /// - 【副作用说明】：无副作用。
    public init() {}

    /// 构造白昼星历象牙完整语义调色板（档案亚麻纸底、碳素墨水、烧焦黄铜金与蓝图钴青）。
    ///
    /// - 【业务意图】：严格对齐 DESIGN.md 浅色规范，同时校准深黄铜/深翡翠/深珊瑚 `*Readable` 变体，确保即使在凹槽工作面 `#ECE5D6` 上也达到 >= 4.5:1。
    /// - 【边界条件】：最暗浅色表面 `surfacePrimary` (`#ECE5D6`) 的相对亮度约为 0.793，所有可读文本墨色亮度均严格控制在 0.135 以下。
    /// - 【副作用说明】：无副作用。
    public func makeColorTokens() -> ApsisColorTokens {
        ApsisColorTokens(
            canvasVoid: ApsisColorSwatch(hex: "#F6F2E8"),
            surfacePrimary: ApsisColorSwatch(hex: "#ECE5D6"),
            surfaceElevated: ApsisColorSwatch(hex: "#FFFDF8"),
            surfaceOverlay: ApsisColorSwatch(hex: "#FAF6ED"),
            gridReticle: ApsisColorSwatch(hex: "#D7CEBC"),
            borderHairline: ApsisColorSwatch(hex: "#CFC5B1"),
            inkPrimary: ApsisColorSwatch(hex: "#141E30"),
            inkSecondary: ApsisColorSwatch(hex: "#48546A"),
            inkMuted: ApsisColorSwatch(hex: "#566278"),
            accentGold: ApsisColorSwatch(hex: "#945305"),
            accentGoldReadable: ApsisColorSwatch(hex: "#6E3D02"),
            accentCyan: ApsisColorSwatch(hex: "#0E6BA8"),
            accentCyanReadable: ApsisColorSwatch(hex: "#094A78"),
            semanticEmerald: ApsisColorSwatch(hex: "#127350"),
            semanticEmeraldReadable: ApsisColorSwatch(hex: "#0A573B"),
            semanticCoral: ApsisColorSwatch(hex: "#BE3333"),
            semanticCoralReadable: ApsisColorSwatch(hex: "#8F1E1E"),
            semanticViolet: ApsisColorSwatch(hex: "#6441C5"),
            semanticVioletReadable: ApsisColorSwatch(hex: "#48289F"),
            onAccentInk: ApsisColorSwatch(hex: "#FFFDF8"),
            starWarm: ApsisColorSwatch(hex: "#B86B0B"),
            starBlueWhite: ApsisColorSwatch(hex: "#1F5D9E"),
            orbitPathPrimary: ApsisColorSwatch(hex: "#0E6BA8"),
            orbitPathTransfer: ApsisColorSwatch(hex: "#945305"),
            rayRed: ApsisColorSwatch(hex: "#C93B3B"),
            rayGreen: ApsisColorSwatch(hex: "#157F58"),
            rayBlue: ApsisColorSwatch(hex: "#0E6BA8")
        )
    }

    /// 构造适配浅色印刷档案纸阅读节奏的排版令牌集。
    ///
    /// - 【业务意图】：在暖白纸底上提供锐利碳素油墨印刷感与 4.8pt 紧凑舒适行距，强化长篇科学教学可读性。
    /// - 【边界条件】：所有等宽遥测数字均强制开启 `.monospacedDigit()`。
    /// - 【副作用说明】：无副作用。
    public func makeTypographyTokens() -> ApsisTypographyTokens {
        ApsisTypographyTokens.standardObservatory(
            proseLineSpacing: 4.8,
            editorialWeight: .bold
        )
    }

    /// 构造白昼星历象牙空间几何度量令牌集。
    ///
    /// - 【业务意图】：保证亮暗主题切换时组件几何位置完全稳定，无任何版面跳变。
    /// - 【边界条件】：所有触控目标维持 >= 44pt。
    /// - 【副作用说明】：无副作用。
    public func makeLayoutMetrics() -> ApsisLayoutMetrics {
        .standardObservatory
    }

    /// 构造白昼星历象牙轻盈档案卡片投影与油墨渲染质感令牌。
    ///
    /// - 【业务意图】：采用柔和暖灰纸影与精细边线替代暗夜发光效果，在日光阅读环境下保持极致锐利干净。
    /// - 【边界条件】：`usesLuminousGlowModel = false`，通知发光修饰器切换为边界光晕加实心色彩环模式。
    /// - 【副作用说明】：无副作用。
    public func makeElevationTokens() -> ApsisElevationTokens {
        ApsisElevationTokens(
            shadowColor: ApsisColorSwatch(hex: "#141E30").withAlpha(0.08).swiftUIColor,
            cardShadowRadius: 10.0,
            cardShadowYOffset: 3.0,
            overlayShadowRadius: 16.0,
            bezelSpecularOpacity: 0.48,
            canvasGrainOpacity: 0.45,
            glowStrengthMultiplier: 0.75,
            usesLuminousGlowModel: false
        )
    }
}
