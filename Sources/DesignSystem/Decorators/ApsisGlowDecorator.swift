import Foundation
import SwiftUI

/// 【职责说明】：描述拱点聚焦光晕的辐射范围与强度等级，适用于恒星光球、近拱点节点及验证通关光环。
/// 【设计模式】：参数策略枚举 (Intensity Strategy Enum)。
/// 【设计原则】：遵循开闭原则 (OCP)，通过语义档位与自定义规格同时兼顾标准化与精密物理绘制需求。
public enum ApsisGlowIntensity: Sendable, Equatable {

    /// 柔和微光：适合轻微悬浮指示或辅助轨道标记。
    case subtle

    /// 焦点光晕：适合正在拖拽的近地点/远地点控制柄及中心太阳节点。
    case focal

    /// 验证通关光环：用于直觉验证正确或费曼五阶完全掌握状态。
    case verified

    /// 自定义光学扩散半径与基准透明度。
    case custom(radius: CGFloat, opacity: Double)

    /// 计算当前强度等级对应的径向晕开半径（pt）。
    ///
    /// - 【业务意图】：保证光晕扩展平滑可控，不会溢出破坏相邻仪表数字的可读性。
    /// - 【边界条件】：自定义半径被限制在 [2, 64] pt 之间。
    /// - 【副作用说明】：无副作用。
    public var haloRadius: CGFloat {
        switch self {
        case .subtle:
            return 10.0
        case .focal:
            return 18.0
        case .verified:
            return 22.0
        case .custom(let radius, _):
            return min(max(radius, 2.0), 64.0)
        }
    }

    /// 计算当前强度等级对应的基准透明度。
    ///
    /// - 【业务意图】：协调光晕在不同亮度模式下的视觉饱和度。
    /// - 【边界条件】：透明度钳位至 [0.05, 0.95]。
    /// - 【副作用说明】：无副作用。
    public var baseOpacity: Double {
        switch self {
        case .subtle:
            return 0.28
        case .focal:
            return 0.52
        case .verified:
            return 0.62
        case .custom(_, let opacity):
            return min(max(opacity, 0.05), 0.95)
        }
    }
}

/// 【职责说明】：为拱点控制柄、天体球节点或已验证卡片附加受控的径向光晕与内圈校准环，自动适配暗夜冷光与白昼印刷环。
/// 【设计模式】：装饰器模式 (Decorator Pattern via SwiftUI `ViewModifier`)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与无障碍兼容原则，自动响应系统 `accessibilityReduceMotion` 开关。
public struct ApsisGlowDecorator: ViewModifier {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let color: Color?
    private let isActive: Bool
    private let intensity: ApsisGlowIntensity
    private let pulse: Bool
    private let cornerRadius: CGFloat?

    /// 创建拱点可控径向光晕装饰器。
    ///
    /// - 【业务意图】：将关键物理焦点与普通静态元素清晰区隔，突出交互入口与验证结果反馈。
    /// - 【边界条件】：`cornerRadius` 为 nil 时默认绘制圆形径向光晕；非激活状态下光晕平滑收敛为零。
    /// - 【副作用说明】：无副作用。
    public init(
        color: Color? = nil,
        isActive: Bool = true,
        intensity: ApsisGlowIntensity = .focal,
        pulse: Bool = false,
        cornerRadius: CGFloat? = nil
    ) {
        self.color = color
        self.isActive = isActive
        self.intensity = intensity
        self.pulse = pulse
        self.cornerRadius = cornerRadius
    }

    /// 在目标视图后景与边框位置叠加主题自适应的发光环或档案光圈。
    ///
    /// - 【业务意图】：暗夜模式下呈现光学晕开质感，白昼模式下叠加高辨识度内敛色彩环与浅晕，防止浅色纸面过曝发灰。
    /// - 【边界条件】：当系统启用“减弱动态效果”时自动退化为静止稳定光晕。
    /// - 【副作用说明】：无副作用。
    public func body(content: Content) -> some View {
        let resolvedColor = color ?? theme.colors.accentGold
        let shouldAnimate = isActive && pulse && !reduceMotion

        Group {
            if shouldAnimate {
                content.phaseAnimator([false, true]) { proxy, expanded in
                    applyGlowLayers(
                        to: proxy,
                        glowColor: resolvedColor,
                        breathMultiplier: expanded ? 1.18 : 0.88
                    )
                } animation: { _ in
                    .easeInOut(duration: 1.65)
                }
            } else {
                applyGlowLayers(
                    to: content,
                    glowColor: resolvedColor,
                    breathMultiplier: 1.0
                )
            }
        }
    }

    @ViewBuilder
    private func applyGlowLayers<Target: View>(
        to target: Target,
        glowColor: Color,
        breathMultiplier: CGFloat
    ) -> some View {
        let strength = theme.elevation.glowStrengthMultiplier
        let effectiveOpacity = isActive ? min(intensity.baseOpacity * strength, 0.92) : 0.0
        let effectiveRadius = isActive ? intensity.haloRadius * breathMultiplier : 0.0

        target
            .background {
                if isActive {
                    haloGeometry(
                        color: glowColor,
                        opacity: effectiveOpacity,
                        spread: effectiveRadius
                    )
                    .allowsHitTesting(false)
                }
            }
            .overlay {
                if isActive {
                    rimHighlightGeometry(color: glowColor, opacity: effectiveOpacity)
                        .allowsHitTesting(false)
                }
            }
            .shadow(
                color: isActive && theme.elevation.usesLuminousGlowModel
                    ? glowColor.opacity(effectiveOpacity * 0.58)
                    : .clear,
                radius: effectiveRadius * 0.65,
                x: 0.0,
                y: 0.0
            )
    }

    @ViewBuilder
    private func haloGeometry(color: Color, opacity: Double, spread: CGFloat) -> some View {
        if let cornerRadius {
            let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            shape
                .fill(color.opacity(theme.isDark ? opacity * 0.22 : opacity * 0.14))
                .padding(-spread * 0.35)
                .blur(radius: theme.isDark ? spread * 0.45 : spread * 0.28)
        } else {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            color.opacity(theme.isDark ? opacity * 0.52 : opacity * 0.26),
                            color.opacity(theme.isDark ? opacity * 0.16 : opacity * 0.08),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 2.0,
                        endRadius: max(spread * 1.35, 8.0)
                    )
                )
                .padding(-spread * 0.7)
        }
    }

    @ViewBuilder
    private func rimHighlightGeometry(color: Color, opacity: Double) -> some View {
        let rimOpacity = theme.isDark ? opacity * 0.85 : min(opacity * 1.15, 0.92)
        if let cornerRadius {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(color.opacity(rimOpacity), lineWidth: theme.isDark ? 1.25 : 1.5)
        } else {
            Circle()
                .strokeBorder(color.opacity(rimOpacity), lineWidth: theme.isDark ? 1.25 : 1.6)
        }
    }
}

/// 【职责说明】：为 SwiftUI `View` 提供受控拱点焦点光晕修饰链式方法。
/// 【设计模式】：流式装饰器入口 (Fluent Decorator Extension)。
/// 【设计原则】：遵循开闭原则 (OCP) 与最小知识原则 (LoD)。
public extension View {

    /// 为焦点节点、天体标记或已通过状态卡片附加受控径向聚焦光晕。
    ///
    /// - 【业务意图】：在视觉上锚定核心物理对象并反馈实时验证结果。
    /// - 【边界条件】：当 `isActive` 为 false 时完全消除额外阴影和光圈；`cornerRadius` 为 nil 时默认使用圆形光环。
    /// - 【副作用说明】：无副作用。
    func apsisGlow(
        color: Color? = nil,
        isActive: Bool = true,
        intensity: ApsisGlowIntensity = .focal,
        pulse: Bool = false,
        cornerRadius: CGFloat? = nil
    ) -> some View {
        modifier(
            ApsisGlowDecorator(
                color: color,
                isActive: isActive,
                intensity: intensity,
                pulse: pulse,
                cornerRadius: cornerRadius
            )
        )
    }
}
