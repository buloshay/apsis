import Foundation
import SwiftUI

/// 【职责说明】：枚举空状态与引导卡片支持的天文物理矢量插画主题类型，纯程序化矢量绘制，不依赖任何静态位图资源。
/// 【设计模式】：策略插画键 (Illustration Strategy Enum)。
/// 【设计原则】：遵循开闭原则 (OCP) 与零资源冗余原则，确保在暗夜与白昼模式下均具备清晰矢量线条与光学色散表现。
public enum ObservatoryIllustrationKind: String, CaseIterable, Sendable, Hashable, Codable {

    /// 精密黄铜/星光星盘（用于引导页、无复习队列或常规空状态）。
    case astrolabe

    /// 双焦点开普勒椭圆与速度切线矢量图（用于轨道沙盒与力学推演空状态）。
    case keplerEllipse

    /// 等边色散棱镜与红绿蓝三色折射光线束（用于光学实验台与光路图空状态）。
    case opticalPrism

    /// 天球地平穹顶与子午弧线图（用于星图坐标与观测记录空状态）。
    case celestialDome
}

/// 【职责说明】：定制矢量插画空状态与新手引导卡片，融合 Brilliant 清晰概念叙述与 Sky Guide 天文仪器质感。
/// 【设计模式】：模板组合视图模式 (Template Composite Component)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与无障碍兼容原则，按钮保证 >= 44pt 热区且全文案遵守纯英语用户提示规范。
public struct EmptyObservatoryStateView: View {

    @Environment(\.apsisTheme) private var theme

    private let kind: ObservatoryIllustrationKind
    private let eyebrow: String?
    private let title: String
    private let message: String
    private let primaryActionTitle: String?
    private let secondaryActionTitle: String?
    private let onPrimaryAction: (() -> Void)?
    private let onSecondaryAction: (() -> Void)?

    /// 创建矢量插画空状态或引导卡片视图。
    ///
    /// - 【业务意图】：当用户尚未创建推演记录、复习队列已清空或进入新实验引导时，提供有品位、非系统模板化的空状态界面。
    /// - 【边界条件】：主次操作按钮均为可选；当主操作闭包为 nil 时不渲染对应按钮，避免出现无效空点击区域。
    /// - 【副作用说明】：用户点击操作按钮时触发外部注入的动作回调。
    public init(
        kind: ObservatoryIllustrationKind = .astrolabe,
        eyebrow: String? = nil,
        title: String,
        message: String,
        primaryActionTitle: String? = nil,
        secondaryActionTitle: String? = nil,
        onPrimaryAction: (() -> Void)? = nil,
        onSecondaryAction: (() -> Void)? = nil
    ) {
        self.kind = kind
        self.eyebrow = eyebrow
        self.title = title
        self.message = message
        self.primaryActionTitle = primaryActionTitle
        self.secondaryActionTitle = secondaryActionTitle
        self.onPrimaryAction = onPrimaryAction
        self.onSecondaryAction = onSecondaryAction
    }

    /// 渲染包含矢量图框、小号眉标、衬线主标题、无衬线说明及高对比度操作按钮组的卡片视图。
    ///
    /// - 【业务意图】：在任何列表或画布缺省状态下都维持一致的编辑级美感与明确行动号召。
    /// - 【边界条件】：在紧凑屏上按钮自动在 `ViewThatFits` 中优雅排布，保证不发生文字换行裁切。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        VStack(spacing: theme.layout.spacingMD) {
            vectorArtworkCanvas
                .frame(width: 152.0, height: 112.0)
                .padding(.top, theme.layout.spacingXS)

            VStack(spacing: theme.layout.spacingXS) {
                if let eyebrow, !eyebrow.isEmpty {
                    Text(eyebrow.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                }

                Text(title)
                    .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420.0)
            }

            if hasActions {
                actionCluster
                    .padding(.top, theme.layout.spacingXXS)
            }
        }
        .padding(theme.layout.spacingLG)
        .frame(maxWidth: 520.0)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityElement(children: .contain)
    }

    private var hasActions: Bool {
        (primaryActionTitle != nil && onPrimaryAction != nil) ||
        (secondaryActionTitle != nil && onSecondaryAction != nil)
    }

    private var actionCluster: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingSM) {
                secondaryButtonIfPresent
                primaryButtonIfPresent
            }

            VStack(spacing: theme.layout.spacingXS) {
                primaryButtonIfPresent
                secondaryButtonIfPresent
            }
        }
    }

    @ViewBuilder
    private var primaryButtonIfPresent: some View {
        if let primaryActionTitle, let onPrimaryAction {
            Button(action: onPrimaryAction) {
                Text(primaryActionTitle)
                    .font(.system(.subheadline, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.onAccentInk)
                    .padding(.horizontal, 18.0)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.emptyState.primaryAction")
        }
    }

    @ViewBuilder
    private var secondaryButtonIfPresent: some View {
        if let secondaryActionTitle, let onSecondaryAction {
            Button(action: onSecondaryAction) {
                Text(secondaryActionTitle)
                    .font(.system(.subheadline, design: .default, weight: .medium))
                    .foregroundStyle(theme.colors.inkPrimary)
                    .padding(.horizontal, 16.0)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.emptyState.secondaryAction")
        }
    }

    private var vectorArtworkCanvas: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            switch kind {
            case .astrolabe:
                drawAstrolabe(in: &context, size: size)
            case .keplerEllipse:
                drawKeplerEllipse(in: &context, size: size)
            case .opticalPrism:
                drawOpticalPrism(in: &context, size: size)
            case .celestialDome:
                drawCelestialDome(in: &context, size: size)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawAstrolabe(in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.52)
        let r1 = min(size.width, size.height) * 0.42
        let r2 = r1 * 0.72
        let r3 = r1 * 0.42

        for (radius, dashed) in [(r1, false), (r2, true), (r3, false)] {
            let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2.0, height: radius * 2.0)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(dashed ? theme.colors.accentCyan.opacity(0.65) : theme.colors.gridReticle),
                style: StrokeStyle(lineWidth: dashed ? 1.2 : 1.4, dash: dashed ? [4.0, 4.0] : [])
            )
        }

        // 偏心黄道环
        let eclipticCenter = CGPoint(x: center.x + r1 * 0.14, y: center.y - r1 * 0.10)
        let eclipticR = r1 * 0.54
        let eclipticRect = CGRect(
            x: eclipticCenter.x - eclipticR,
            y: eclipticCenter.y - eclipticR,
            width: eclipticR * 2.0,
            height: eclipticR * 2.0
        )
        context.stroke(
            Path(ellipseIn: eclipticRect),
            with: .color(theme.colors.accentGold.opacity(0.85)),
            lineWidth: 1.5
        )

        // 照准游标指针
        let angle = -0.58
        let pA = CGPoint(x: center.x + cos(angle) * r1 * 0.96, y: center.y + sin(angle) * r1 * 0.96)
        let pB = CGPoint(x: center.x - cos(angle) * r1 * 0.96, y: center.y - sin(angle) * r1 * 0.96)
        var alidade = Path()
        alidade.move(to: pA)
        alidade.addLine(to: pB)
        context.stroke(alidade, with: .color(theme.colors.inkSecondary), lineWidth: 1.4)

        let sunRect = CGRect(x: center.x - 4.5, y: center.y - 4.5, width: 9.0, height: 9.0)
        context.fill(Path(ellipseIn: sunRect), with: .color(theme.colors.accentGold))
    }

    private func drawKeplerEllipse(in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let semiMajor = size.width * 0.40
        let semiMinor = size.height * 0.30
        let focalOffset = sqrt(max(semiMajor * semiMajor - semiMinor * semiMinor, 0.0))

        let ellipseRect = CGRect(
            x: center.x - semiMajor,
            y: center.y - semiMinor,
            width: semiMajor * 2.0,
            height: semiMinor * 2.0
        )
        context.stroke(
            Path(ellipseIn: ellipseRect),
            with: .color(theme.colors.orbitPathPrimary),
            lineWidth: 2.0
        )

        // 长轴参考虚线
        var majorAxis = Path()
        majorAxis.move(to: CGPoint(x: center.x - semiMajor - 8.0, y: center.y))
        majorAxis.addLine(to: CGPoint(x: center.x + semiMajor + 8.0, y: center.y))
        context.stroke(
            majorAxis,
            with: .color(theme.colors.gridReticle),
            style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0])
        )

        // 主焦点恒星光球
        let focusLeft = CGPoint(x: center.x - focalOffset, y: center.y)
        let haloRect = CGRect(x: focusLeft.x - 12.0, y: focusLeft.y - 12.0, width: 24.0, height: 24.0)
        context.fill(Path(ellipseIn: haloRect), with: .color(theme.colors.accentGold.opacity(0.24)))
        let starRect = CGRect(x: focusLeft.x - 6.0, y: focusLeft.y - 6.0, width: 12.0, height: 12.0)
        context.fill(Path(ellipseIn: starRect), with: .color(theme.colors.accentGold))

        // 空焦点十字标记
        let focusRight = CGPoint(x: center.x + focalOffset, y: center.y)
        var cross = Path()
        cross.move(to: CGPoint(x: focusRight.x - 4.0, y: focusRight.y))
        cross.addLine(to: CGPoint(x: focusRight.x + 4.0, y: focusRight.y))
        cross.move(to: CGPoint(x: focusRight.x, y: focusRight.y - 4.0))
        cross.addLine(to: CGPoint(x: focusRight.x, y: focusRight.y + 4.0))
        context.stroke(cross, with: .color(theme.colors.inkMuted), lineWidth: 1.2)

        // 轨道航天器及切向速度矢量
        let theta = 0.72
        let sat = CGPoint(
            x: center.x + cos(theta) * semiMajor,
            y: center.y - sin(theta) * semiMinor
        )
        var vel = Path()
        vel.move(to: sat)
        vel.addLine(to: CGPoint(x: sat.x - 22.0, y: sat.y - 14.0))
        context.stroke(vel, with: .color(theme.colors.accentCyan), lineWidth: 1.8)
        let satRect = CGRect(x: sat.x - 4.0, y: sat.y - 4.0, width: 8.0, height: 8.0)
        context.fill(Path(ellipseIn: satRect), with: .color(theme.colors.inkPrimary))
    }

    private func drawOpticalPrism(in context: inout GraphicsContext, size: CGSize) {
        let apex = CGPoint(x: size.width * 0.48, y: size.height * 0.16)
        let leftBase = CGPoint(x: size.width * 0.28, y: size.height * 0.84)
        let rightBase = CGPoint(x: size.width * 0.68, y: size.height * 0.84)

        var prism = Path()
        prism.move(to: apex)
        prism.addLine(to: rightBase)
        prism.addLine(to: leftBase)
        prism.closeSubpath()

        context.fill(
            prism,
            with: .color(theme.colors.accentCyan.opacity(theme.isDark ? 0.12 : 0.10))
        )
        context.stroke(prism, with: .color(theme.colors.inkSecondary), lineWidth: 1.6)

        // 入射白光束
        let entryPoint = CGPoint(x: size.width * 0.37, y: size.height * 0.52)
        var incident = Path()
        incident.move(to: CGPoint(x: size.width * 0.06, y: size.height * 0.63))
        incident.addLine(to: entryPoint)
        context.stroke(incident, with: .color(theme.colors.inkPrimary), lineWidth: 2.0)

        // 内部色散束及出射红绿蓝三波段光束
        let dispersionTargets: [(Color, CGFloat, CGFloat)] = [
            (theme.colors.rayRed, 0.47, 0.48),
            (theme.colors.rayGreen, 0.54, 0.58),
            (theme.colors.rayBlue, 0.61, 0.68)
        ]

        for (rayColor, exitYRatio, endYRatio) in dispersionTargets {
            let exitPoint = CGPoint(x: size.width * 0.58, y: size.height * exitYRatio)
            let endPoint = CGPoint(x: size.width * 0.94, y: size.height * endYRatio)
            var ray = Path()
            ray.move(to: entryPoint)
            ray.addLine(to: exitPoint)
            ray.addLine(to: endPoint)
            context.stroke(ray, with: .color(rayColor), lineWidth: 1.8)
        }
    }

    private func drawCelestialDome(in context: inout GraphicsContext, size: CGSize) {
        let horizonY = size.height * 0.78
        let center = CGPoint(x: size.width * 0.5, y: horizonY)
        let domeRadius = min(size.width * 0.40, size.height * 0.62)

        // 地平线基座
        var horizon = Path()
        horizon.move(to: CGPoint(x: size.width * 0.08, y: horizonY))
        horizon.addLine(to: CGPoint(x: size.width * 0.92, y: horizonY))
        context.stroke(horizon, with: .color(theme.colors.gridReticle), lineWidth: 1.4)

        // 地平扁平椭圆投影
        let horizonEllipse = CGRect(
            x: center.x - domeRadius,
            y: horizonY - 12.0,
            width: domeRadius * 2.0,
            height: 24.0
        )
        context.stroke(
            Path(ellipseIn: horizonEllipse),
            with: .color(theme.colors.inkMuted.opacity(0.6)),
            style: StrokeStyle(lineWidth: 1.0, dash: [3.0, 3.0])
        )

        // 上半球天穹子午弧
        var domeArc = Path()
        domeArc.addArc(
            center: center,
            radius: domeRadius,
            startAngle: .degrees(180.0),
            endAngle: .degrees(360.0),
            clockwise: false
        )
        context.stroke(domeArc, with: .color(theme.colors.accentCyan.opacity(0.85)), lineWidth: 1.8)

        // 黄道斜弧与顶点天体
        var ecliptic = Path()
        ecliptic.move(to: CGPoint(x: center.x - domeRadius * 0.86, y: horizonY - 6.0))
        ecliptic.addQuadCurve(
            to: CGPoint(x: center.x + domeRadius * 0.86, y: horizonY - 6.0),
            control: CGPoint(x: center.x + 12.0, y: horizonY - domeRadius * 1.15)
        )
        context.stroke(ecliptic, with: .color(theme.colors.accentGold), lineWidth: 1.6)

        let starPos = CGPoint(x: center.x + domeRadius * 0.26, y: horizonY - domeRadius * 0.55)
        let starRect = CGRect(x: starPos.x - 4.5, y: starPos.y - 4.5, width: 9.0, height: 9.0)
        context.fill(Path(ellipseIn: starRect), with: .color(theme.colors.accentGold))
    }
}
