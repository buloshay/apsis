import Foundation
import SwiftUI

/// 【职责说明】：实现暗夜天文台（Observatory Midnight）混凝土主题工厂，对标 Sky Guide 深邃天顶夜景与冷光仪表盘质感。
/// 【设计模式】：抽象工厂模式的具体工厂 (Concrete Factory)。
/// 【设计原则】：遵循开闭原则 (OCP) 与里氏替换原则 (LSP)，可无缝替换 `ApsisThemeFactory` 协议且所有可读前景均满足 WCAG AA。
public struct ObservatoryMidnightThemeFactory: ApsisThemeFactory, Sendable {

    /// 当前具体工厂产出的主题模式（固定为 `.midnight`）。
    public let mode: ApsisThemeMode = .midnight

    /// 创建暗夜天文台具体主题工厂实例。
    ///
    /// - 【业务意图】：允许依赖注入容器或主题注册表按需实例化暗夜观测台风格令牌族。
    /// - 【边界条件】：无外部状态依赖，可在非隔离或多线程并发上下文中安全构造。
    /// - 【副作用说明】：无副作用。
    public init() {}

    /// 构造暗夜天文台完整语义调色板（天顶深蓝墨底、星光暖白墨色、拱点金与青色矢量光束）。
    ///
    /// - 【业务意图】：精确落地 DESIGN.md 规范中的暗夜观测台色值，并校准所有 `*Readable` 文本色在浮层表面上 >= 4.5:1。
    /// - 【边界条件】：最亮深色面 `surfaceOverlay` (`#1C2945`) 与最浅正文/强调可读色之间经过严格亮度校准。
    /// - 【副作用说明】：无副作用。
    public func makeColorTokens() -> ApsisColorTokens {
        ApsisColorTokens(
            canvasVoid: ApsisColorSwatch(hex: "#070B14"),
            surfacePrimary: ApsisColorSwatch(hex: "#0E1525"),
            surfaceElevated: ApsisColorSwatch(hex: "#151F35"),
            surfaceOverlay: ApsisColorSwatch(hex: "#1C2945"),
            gridReticle: ApsisColorSwatch(hex: "#233352"),
            borderHairline: ApsisColorSwatch(hex: "#2A3C60"),
            inkPrimary: ApsisColorSwatch(hex: "#F4F0E6"),
            inkSecondary: ApsisColorSwatch(hex: "#B2BED4"),
            inkMuted: ApsisColorSwatch(hex: "#8898B6"),
            accentGold: ApsisColorSwatch(hex: "#F4B852"),
            accentGoldReadable: ApsisColorSwatch(hex: "#F8C973"),
            accentCyan: ApsisColorSwatch(hex: "#4BD8F0"),
            accentCyanReadable: ApsisColorSwatch(hex: "#7CE5F7"),
            semanticEmerald: ApsisColorSwatch(hex: "#3CD39A"),
            semanticEmeraldReadable: ApsisColorSwatch(hex: "#5CE0AF"),
            semanticCoral: ApsisColorSwatch(hex: "#F76E6E"),
            semanticCoralReadable: ApsisColorSwatch(hex: "#FFA3A3"),
            semanticViolet: ApsisColorSwatch(hex: "#A78BFA"),
            semanticVioletReadable: ApsisColorSwatch(hex: "#C8BAFF"),
            onAccentInk: ApsisColorSwatch(hex: "#070B14"),
            starWarm: ApsisColorSwatch(hex: "#FFE4B5"),
            starBlueWhite: ApsisColorSwatch(hex: "#CFE9FF"),
            orbitPathPrimary: ApsisColorSwatch(hex: "#4BD8F0"),
            orbitPathTransfer: ApsisColorSwatch(hex: "#F4B852"),
            rayRed: ApsisColorSwatch(hex: "#FF6B6B"),
            rayGreen: ApsisColorSwatch(hex: "#45E6A6"),
            rayBlue: ApsisColorSwatch(hex: "#5CC8FF")
        )
    }

    /// 构造适配暗夜深底光学渲染的排版令牌集（略微增大正文字间距与行距以抵消深色发光光晕晕影效应）。
    ///
    /// - 【业务意图】：在深色天顶底色上采用略微舒展的 5.2pt 行距提升长文清晰度，防止高对比白字产生视觉溢光。
    /// - 【边界条件】：遥测值与公式严格启用 `.monospacedDigit()` 防止仿真帧跳动。
    /// - 【副作用说明】：无副作用。
    public func makeTypographyTokens() -> ApsisTypographyTokens {
        ApsisTypographyTokens.standardObservatory(
            proseLineSpacing: 5.2,
            editorialWeight: .semibold
        )
    }

    /// 构造暗夜天文台空间几何度量令牌集。
    ///
    /// - 【业务意图】：保证深色仪器控制面板、游标刻度与 iPad 380pt 检视栏在双端像素级一致。
    /// - 【边界条件】：所有触控热区保证 >= 44pt。
    /// - 【副作用说明】：无副作用。
    public func makeLayoutMetrics() -> ApsisLayoutMetrics {
        ApsisLayoutMetrics(
            hairlineWidth: 1.0,
            reticleStrokeWidth: 0.75,
            vectorStrokeWidth: 2.2
        )
    }

    /// 构造暗夜天文台冷光高程与发光粒子质感令牌。
    ///
    /// - 【业务意图】：利用深海蓝黑色投影和微弱顶部金属折边反光强化 Sky Guide 硬件观测仪质感。
    /// - 【边界条件】：启用 `usesLuminousGlowModel = true`，提示装饰器采用径向冷暖光晕叠加。
    /// - 【副作用说明】：无副作用。
    public func makeElevationTokens() -> ApsisElevationTokens {
        ApsisElevationTokens(
            shadowColor: ApsisColorSwatch(hex: "#02050B").withAlpha(0.62).swiftUIColor,
            cardShadowRadius: 14.0,
            cardShadowYOffset: 6.0,
            overlayShadowRadius: 22.0,
            bezelSpecularOpacity: 0.14,
            canvasGrainOpacity: 0.72,
            glowStrengthMultiplier: 1.05,
            usesLuminousGlowModel: true
        )
    }
}
