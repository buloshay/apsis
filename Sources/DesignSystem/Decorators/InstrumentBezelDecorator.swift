import Foundation
import SwiftUI

/// 【职责说明】：定义精密仪器面板外壳的表面高程层级，区分主表面、抬升卡片、覆盖浮层与凹槽实验台。
/// 【设计模式】：策略层级键 (Surface Tone Key)。
/// 【设计原则】：遵循单一职责原则 (SRP)，通过语义表面枚举杜绝业务卡片硬编码背景色。
public enum InstrumentBezelTone: String, CaseIterable, Sendable, Hashable, Codable {

    /// 控制台主面板层级，对应侧栏与主仪表区。
    case primary

    /// 抬升标本卡片层级，在浅色模式为纯净纸白，在暗夜模式为深蓝面板。
    case elevated

    /// 顶层浮窗、快速命令卡与激活胶囊层。
    case overlay

    /// 微凹进实验槽层级，适合嵌入滑轨通道或公式参照盒。
    case recessed
}

/// 【职责说明】：为内容赋予精密天文台仪器外壳装饰，包括 1pt 发丝框线、顶部光学镜面反光边、四角对准准星刻痕与分层投影。
/// 【设计模式】：装饰器模式 (Decorator Pattern via SwiftUI `ViewModifier`)。
/// 【设计原则】：遵循开闭原则 (OCP) 与反同质化规范，彻底替代常规平庸的默认圆角灰卡片与系统 Form/List 样式。
public struct InstrumentBezelDecorator: ViewModifier {

    @Environment(\.apsisTheme) private var theme

    private let tone: InstrumentBezelTone
    private let cornerRadius: CGFloat?
    private let showCornerTicks: Bool
    private let accentBorderColor: Color?
    private let contentPadding: EdgeInsets?

    /// 创建仪器外壳表圈装饰器。
    ///
    /// - 【业务意图】：把普通布局容器包装成带有硬件校准边角与细边框的高辨识度天文台面板。
    /// - 【边界条件】：当 `cornerRadius` 为 nil 时自动采用主题 `radiusCard`；`contentPadding` 为 nil 时保留内部自有间距。
    /// - 【副作用说明】：无副作用。
    public init(
        tone: InstrumentBezelTone = .elevated,
        cornerRadius: CGFloat? = nil,
        showCornerTicks: Bool = true,
        accentBorderColor: Color? = nil,
        contentPadding: EdgeInsets? = nil
    ) {
        self.tone = tone
        self.cornerRadius = cornerRadius
        self.showCornerTicks = showCornerTicks
        self.accentBorderColor = accentBorderColor
        self.contentPadding = contentPadding
    }

    /// 渲染具备分层底色、顶部高光线、发丝描边及边角对准刻痕的精密容器。
    ///
    /// - 【业务意图】：在暗夜深底和白昼档案纸面上均形成清晰边界而不产生视觉噪音。
    /// - 【边界条件】：凹槽模式 `recessed` 自动弱化外部阴影，突出内陷仪器槽视觉隐喻。
    /// - 【副作用说明】：无副作用。
    public func body(content: Content) -> some View {
        let resolvedRadius = max(cornerRadius ?? theme.layout.radiusCard, 4.0)
        let shape = RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous)

        paddedContent(content)
            .background {
                shape
                    .fill(surfaceColor)
                    .overlay {
                        // 顶部微弱边缘镜面高光，模拟精密合金/玻璃盖板边缘反光
                        shape
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        specularEdgeColor.opacity(theme.elevation.bezelSpecularOpacity),
                                        Color.clear,
                                        Color.clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: theme.layout.hairlineWidth
                            )
                    }
            }
            .overlay {
                shape
                    .strokeBorder(
                        accentBorderColor ?? theme.colors.borderHairline,
                        lineWidth: theme.layout.hairlineWidth
                    )
            }
            .overlay {
                if showCornerTicks {
                    cornerFiducialOverlay(cornerRadius: resolvedRadius)
                        .allowsHitTesting(false)
                }
            }
            .clipShape(shape)
            .shadow(
                color: tone == .recessed ? .clear : theme.elevation.shadowColor,
                radius: shadowRadius,
                x: 0.0,
                y: shadowYOffset
            )
    }

    @ViewBuilder
    private func paddedContent(_ content: Content) -> some View {
        if let contentPadding {
            content.padding(contentPadding)
        } else {
            content
        }
    }

    private var surfaceColor: Color {
        switch tone {
        case .primary:
            return theme.colors.surfacePrimary
        case .elevated:
            return theme.colors.surfaceElevated
        case .overlay:
            return theme.colors.surfaceOverlay
        case .recessed:
            return theme.isDark
                ? theme.colors.canvasVoid.opacity(0.85)
                : theme.colors.surfacePrimary
        }
    }

    private var specularEdgeColor: Color {
        theme.isDark ? theme.colors.starBlueWhite : .white
    }

    private var shadowRadius: CGFloat {
        switch tone {
        case .primary:
            return theme.elevation.cardShadowRadius * 0.65
        case .elevated:
            return theme.elevation.cardShadowRadius
        case .overlay:
            return theme.elevation.overlayShadowRadius
        case .recessed:
            return 0.0
        }
    }

    private var shadowYOffset: CGFloat {
        switch tone {
        case .primary:
            return theme.elevation.cardShadowYOffset * 0.6
        case .elevated:
            return theme.elevation.cardShadowYOffset
        case .overlay:
            return theme.elevation.cardShadowYOffset * 1.4
        case .recessed:
            return 0.0
        }
    }

    private func cornerFiducialOverlay(cornerRadius: CGFloat) -> some View {
        Canvas(rendersAsynchronously: false) { context, size in
            guard size.width > 36.0, size.height > 36.0 else { return }

            let inset: CGFloat = min(max(cornerRadius * 0.42, 6.0), 9.0)
            let arm: CGFloat = 5.5
            let tickColor = (accentBorderColor ?? theme.colors.inkMuted)
                .opacity(theme.isDark ? 0.52 : 0.48)

            var path = Path()

            // 左上角校准直角
            path.move(to: CGPoint(x: inset, y: inset + arm))
            path.addLine(to: CGPoint(x: inset, y: inset))
            path.addLine(to: CGPoint(x: inset + arm, y: inset))

            // 右上角校准直角
            path.move(to: CGPoint(x: size.width - inset - arm, y: inset))
            path.addLine(to: CGPoint(x: size.width - inset, y: inset))
            path.addLine(to: CGPoint(x: size.width - inset, y: inset + arm))

            // 左下角校准直角
            path.move(to: CGPoint(x: inset, y: size.height - inset - arm))
            path.addLine(to: CGPoint(x: inset, y: size.height - inset))
            path.addLine(to: CGPoint(x: inset + arm, y: size.height - inset))

            // 右下角校准直角
            path.move(to: CGPoint(x: size.width - inset - arm, y: size.height - inset))
            path.addLine(to: CGPoint(x: size.width - inset, y: size.height - inset))
            path.addLine(to: CGPoint(x: size.width - inset, y: size.height - inset - arm))

            context.stroke(path, with: .color(tickColor), lineWidth: 1.0)
        }
    }
}

/// 【职责说明】：为 SwiftUI `View` 提供精密仪器面板外壳修饰扩展。
/// 【设计模式】：流式装饰器入口 (Fluent Decorator Extension)。
/// 【设计原则】：遵循迪米特法则 (LoD)，调用方只需指定语义层级和间距即可获得一致的机械/档案卡视觉包裹。
public extension View {

    /// 为当前视图包裹精密天文台仪器外壳（含 1pt 细框、高光边、直角刻度标记及主题化阴影）。
    ///
    /// - 【业务意图】：构建卡片、检视区与实验参数卡的统一高精度边框语言。
    /// - 【边界条件】：传入 `padding` 为 nil 时不附加额外内边距，便于外部精确控制填充。
    /// - 【副作用说明】：无副作用。
    func apsisInstrumentBezel(
        tone: InstrumentBezelTone = .elevated,
        cornerRadius: CGFloat? = nil,
        showCornerTicks: Bool = true,
        accentBorderColor: Color? = nil,
        padding: EdgeInsets? = nil
    ) -> some View {
        modifier(
            InstrumentBezelDecorator(
                tone: tone,
                cornerRadius: cornerRadius,
                showCornerTicks: showCornerTicks,
                accentBorderColor: accentBorderColor,
                contentPadding: padding
            )
        )
    }

    /// 以统一标量内边距快速包裹精密仪器外壳的便捷重载方法。
    ///
    /// - 【业务意图】：简化常见等距内边距仪器卡片的声明代码。
    /// - 【边界条件】：`uniformPadding` 钳位为非负值。
    /// - 【副作用说明】：无副作用。
    func apsisInstrumentBezel(
        tone: InstrumentBezelTone = .elevated,
        cornerRadius: CGFloat? = nil,
        showCornerTicks: Bool = true,
        accentBorderColor: Color? = nil,
        uniformPadding: CGFloat
    ) -> some View {
        let p = max(uniformPadding, 0.0)
        return modifier(
            InstrumentBezelDecorator(
                tone: tone,
                cornerRadius: cornerRadius,
                showCornerTicks: showCornerTicks,
                accentBorderColor: accentBorderColor,
                contentPadding: EdgeInsets(top: p, leading: p, bottom: p, trailing: p)
            )
        )
    }

    /// 为微调按钮或紧凑控制块赋予主题一致的发丝边圆角底托，并确保最小 44pt 触控框架。
    ///
    /// - 【业务意图】：在步进微调钮、读数胶囊与次级动作按钮间复用统一硬件边框视觉，避免重复绘制代码。
    /// - 【边界条件】：`theme` 需来自环境主题，`isCapsule` 为 true 时使用全胶囊形外观。
    /// - 【副作用说明】：无副作用。
    func apsisTactileControlChrome(
        theme: ApsisTheme,
        isCapsule: Bool = false,
        enforceMinimumTouchTarget: Bool = true
    ) -> some View {
        let radius = isCapsule ? 999.0 : theme.layout.radiusControl
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        return self
            .frame(
                minWidth: enforceMinimumTouchTarget ? theme.layout.minimumTouchTarget : nil,
                minHeight: enforceMinimumTouchTarget ? theme.layout.minimumTouchTarget : nil
            )
            .background {
                shape.fill(theme.colors.surfacePrimary)
            }
            .overlay {
                shape.strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
            }
    }
}
