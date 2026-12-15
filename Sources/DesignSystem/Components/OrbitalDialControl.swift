import Foundation
import SwiftUI

/// 【职责说明】：模仿天文台星盘与角度游标的精密旋转拨盘控件，支持角度刻度环、拖拽吸附、44pt 步进微调钮与等宽读数。
/// 【设计模式】：受控复合控件模式 (Controlled Composite View)，将纯 UI 手势与角度数学从业务物理状态解耦。
/// 【设计原则】：遵循单一职责原则 (SRP) 与无障碍兼容原则，内置 VoiceOver 可调节步进动作并暴露触感触发回调以维持依赖倒置。
public struct OrbitalDialControl: View {

    @Environment(\.apsisTheme) private var theme

    private let title: String
    private let subtitle: String?
    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let step: Double
    private let fineStep: Double
    private let wrapsAround: Bool
    private let unitSymbol: String
    private let decimalPlaces: Int
    private let diameter: CGFloat
    private let accentColorOverride: Color?
    private let onStepTick: ((Double) -> Void)?

    @State private var isDragging: Bool = false
    @State private var lastEmittedStepValue: Double?

    /// 创建旋转星盘角度控制仪器。
    ///
    /// - 【业务意图】：为轨道倾角、近地点幅角、入射角或光学偏转角提供物理旋钮般直观精准的操作手感。
    /// - 【边界条件】：`step` 最小钳位至 `0.05`；`diameter` 最小保持 `132pt` 以避免指针与刻度拥挤重叠。
    /// - 【副作用说明】：交互拖拽与步进操作会更新绑定值 `value` 并触发可选 `onStepTick` 回调。
    public init(
        title: String,
        subtitle: String? = nil,
        value: Binding<Double>,
        range: ClosedRange<Double> = 0.0...360.0,
        step: Double = 1.0,
        fineStep: Double? = nil,
        wrapsAround: Bool = false,
        unitSymbol: String = "°",
        decimalPlaces: Int = 1,
        diameter: CGFloat = 180.0,
        accentColor: Color? = nil,
        onStepTick: ((Double) -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self._value = value
        self.range = range
        self.step = max(step, 0.05)
        self.fineStep = max(fineStep ?? step, 0.05)
        self.wrapsAround = wrapsAround
        self.unitSymbol = unitSymbol
        self.decimalPlaces = min(max(decimalPlaces, 0), 3)
        self.diameter = max(diameter, 132.0)
        self.accentColorOverride = accentColor
        self.onStepTick = onStepTick
    }

    /// 渲染包含标题、矢量星盘刻度环、拖拽手势区以及两侧 44pt 步进调节钮的完整仪器面板。
    ///
    /// - 【业务意图】：同时满足流畅连续旋转推演与精细单步微调需求，杜绝小指触控遮挡精度问题。
    /// - 【边界条件】：自动适配暗夜高光针与白昼碳素标尺，且按钮满足最低 44x44pt 触控规范。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let accent = accentColorOverride ?? theme.colors.accentGold
        let readableAccent = accentColorOverride ?? theme.colors.accentGoldReadable
        let clampedValue = min(max(value.isFinite ? value : range.lowerBound, range.lowerBound), range.upperBound)
        let normalizedFraction = normalizedProgress(for: clampedValue)

        VStack(spacing: theme.layout.spacingSM) {
            headerRow(currentValue: clampedValue, readableAccent: readableAccent)

            dialSurface(
                currentValue: clampedValue,
                normalizedFraction: normalizedFraction,
                accent: accent
            )

            stepperToolbar(currentValue: clampedValue, readableAccent: readableAccent)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(formattedValue(clampedValue))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                applyDelta(fineStep)
            case .decrement:
                applyDelta(-fineStep)
            @unknown default:
                break
            }
        }
    }

    private func headerRow(currentValue: Double, readableAccent: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: theme.layout.spacingXS) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text(title.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    .lineLimit(1)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: theme.layout.spacingXS)

            Text(formattedValue(currentValue))
                .apsisTextStyle(.telemetryValue, color: readableAccent, clampDynamicType: true)
                .padding(.horizontal, 10.0)
                .padding(.vertical, 5.0)
                .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
        }
    }

    private func dialSurface(
        currentValue: Double,
        normalizedFraction: Double,
        accent: Color
    ) -> some View {
        let totalSize = diameter
        let center = CGPoint(x: totalSize * 0.5, y: totalSize * 0.5)

        return ZStack {
            Canvas(rendersAsynchronously: false) { context, size in
                let canvasCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let outerRadius = min(size.width, size.height) * 0.46
                let trackRadius = outerRadius * 0.80
                let innerHubRadius = outerRadius * 0.24

                drawDialRingBackground(
                    in: &context,
                    center: canvasCenter,
                    outerRadius: outerRadius,
                    trackRadius: trackRadius
                )

                drawDegreeTicks(
                    in: &context,
                    center: canvasCenter,
                    outerRadius: outerRadius
                )

                drawSweepArc(
                    in: &context,
                    center: canvasCenter,
                    trackRadius: trackRadius,
                    fraction: normalizedFraction,
                    accent: accent
                )

                drawPointerNeedle(
                    in: &context,
                    center: canvasCenter,
                    trackRadius: trackRadius,
                    innerHubRadius: innerHubRadius,
                    fraction: normalizedFraction,
                    accent: accent
                )
            }
            .frame(width: totalSize, height: totalSize)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0.0, coordinateSpace: .local)
                    .onChanged { gesture in
                        isDragging = true
                        updateValueFromDrag(location: gesture.location, center: center)
                    }
                    .onEnded { _ in
                        isDragging = false
                        lastEmittedStepValue = nil
                    }
            )

            // 中心读数视窗
            VStack(spacing: 1.0) {
                Text(formattedNumericOnly(currentValue))
                    .apsisTextStyle(.telemetryValue, color: theme.colors.inkPrimary, clampDynamicType: true)
                if !unitSymbol.isEmpty {
                    Text(unitSymbol)
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                }
            }
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity)
    }

    private func stepperToolbar(currentValue: Double, readableAccent: Color) -> some View {
        HStack(spacing: theme.layout.spacingSM) {
            nudgeButton(
                systemImage: "minus",
                accessibilityLabel: "Decrease \(title)",
                isDisabled: !wrapsAround && currentValue <= range.lowerBound + 0.0001
            ) {
                applyDelta(-fineStep)
            }

            Spacer(minLength: theme.layout.spacingXS)

            if range.contains(0.0) && abs(currentValue) > 0.001 {
                Button {
                    commitExactValue(0.0)
                } label: {
                    Text("ZERO")
                        .apsisTextStyle(.telemetryAxis, color: readableAccent, clampDynamicType: true)
                        .padding(.horizontal, 12.0)
                        .frame(minHeight: theme.layout.minimumTouchTarget)
                }
                .buttonStyle(.plain)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                        }
                }
                .accessibilityLabel("Reset \(title) to zero")
            } else {
                Text(rangeSummaryLabel)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                    .monospacedDigit()
            }

            Spacer(minLength: theme.layout.spacingXS)

            nudgeButton(
                systemImage: "plus",
                accessibilityLabel: "Increase \(title)",
                isDisabled: !wrapsAround && currentValue >= range.upperBound - 0.0001
            ) {
                applyDelta(fineStep)
            }
        }
    }

    private func nudgeButton(
        systemImage: String,
        accessibilityLabel: String,
        isDisabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            guard !isDisabled else { return }
            action()
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 14.0, weight: .semibold))
                .foregroundStyle(isDisabled ? theme.colors.inkSecondary : theme.colors.inkPrimary)
                .frame(
                    width: theme.layout.minimumTouchTarget,
                    height: theme.layout.minimumTouchTarget
                )
                .background {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                        .overlay {
                            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                .strokeBorder(
                                    theme.colors.borderHairline,
                                    style: isDisabled
                                        ? StrokeStyle(lineWidth: theme.layout.hairlineWidth, dash: [3.0, 2.5])
                                        : StrokeStyle(lineWidth: theme.layout.hairlineWidth)
                                )
                        }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!isDisabled)
        .accessibilityAddTraits(isDisabled ? [.isStaticText] : [])
        .accessibilityLabel(accessibilityLabel)
    }

    private func drawDialRingBackground(
        in context: inout GraphicsContext,
        center: CGPoint,
        outerRadius: CGFloat,
        trackRadius: CGFloat
    ) {
        let outerRect = CGRect(
            x: center.x - outerRadius,
            y: center.y - outerRadius,
            width: outerRadius * 2.0,
            height: outerRadius * 2.0
        )
        let trackRect = CGRect(
            x: center.x - trackRadius,
            y: center.y - trackRadius,
            width: trackRadius * 2.0,
            height: trackRadius * 2.0
        )

        context.fill(
            Path(ellipseIn: outerRect),
            with: .color(theme.colors.surfacePrimary.opacity(theme.isDark ? 0.65 : 0.55))
        )
        context.stroke(
            Path(ellipseIn: outerRect),
            with: .color(theme.colors.borderHairline),
            lineWidth: theme.layout.hairlineWidth
        )
        context.stroke(
            Path(ellipseIn: trackRect),
            with: .color(theme.colors.gridReticle),
            lineWidth: 6.0
        )
    }

    private func drawDegreeTicks(
        in context: inout GraphicsContext,
        center: CGPoint,
        outerRadius: CGFloat
    ) {
        let tickCount = 72
        for index in 0..<tickCount {
            let angle = (Double(index) / Double(tickCount)) * (.pi * 2.0) - (.pi * 0.5)
            let isCardinal = index % 18 == 0
            let isMajor = index % 6 == 0
            let tickLength: CGFloat = isCardinal ? 10.0 : (isMajor ? 6.5 : 3.5)
            let rOuter = outerRadius - 2.0
            let rInner = rOuter - tickLength

            var tick = Path()
            tick.move(
                to: CGPoint(
                    x: center.x + CGFloat(cos(angle)) * rInner,
                    y: center.y + CGFloat(sin(angle)) * rInner
                )
            )
            tick.addLine(
                to: CGPoint(
                    x: center.x + CGFloat(cos(angle)) * rOuter,
                    y: center.y + CGFloat(sin(angle)) * rOuter
                )
            )

            let tickColor: Color
            if isCardinal {
                tickColor = theme.colors.inkSecondary
            } else if isMajor {
                tickColor = theme.colors.inkMuted
            } else {
                tickColor = theme.colors.gridReticle
            }

            context.stroke(
                tick,
                with: .color(tickColor),
                lineWidth: isCardinal ? 1.4 : (isMajor ? 1.0 : 0.7)
            )
        }
    }

    private func drawSweepArc(
        in context: inout GraphicsContext,
        center: CGPoint,
        trackRadius: CGFloat,
        fraction: Double,
        accent: Color
    ) {
        let clampedFraction = min(max(fraction, 0.0), 1.0)
        guard clampedFraction > 0.002 else { return }

        let startAngle = Angle.degrees(-90.0)
        let endAngle = Angle.degrees(-90.0 + clampedFraction * 360.0)

        var sweep = Path()
        sweep.addArc(
            center: center,
            radius: trackRadius,
            startAngle: startAngle,
            endAngle: endAngle,
            clockwise: false
        )

        context.stroke(
            sweep,
            with: .color(accent.opacity(theme.isDark ? 0.85 : 0.92)),
            style: StrokeStyle(lineWidth: 6.0, lineCap: .round)
        )
    }

    private func drawPointerNeedle(
        in context: inout GraphicsContext,
        center: CGPoint,
        trackRadius: CGFloat,
        innerHubRadius: CGFloat,
        fraction: Double,
        accent: Color
    ) {
        let theta = (fraction * .pi * 2.0) - (.pi * 0.5)
        let handlePoint = CGPoint(
            x: center.x + CGFloat(cos(theta)) * trackRadius,
            y: center.y + CGFloat(sin(theta)) * trackRadius
        )
        let hubStart = CGPoint(
            x: center.x + CGFloat(cos(theta)) * innerHubRadius,
            y: center.y + CGFloat(sin(theta)) * innerHubRadius
        )

        var arm = Path()
        arm.move(to: hubStart)
        arm.addLine(to: handlePoint)
        context.stroke(
            arm,
            with: .color(accent.opacity(0.9)),
            style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
        )

        // 中心旋转枢轴圆盘
        let hubRect = CGRect(
            x: center.x - innerHubRadius,
            y: center.y - innerHubRadius,
            width: innerHubRadius * 2.0,
            height: innerHubRadius * 2.0
        )
        context.fill(Path(ellipseIn: hubRect), with: .color(theme.colors.surfaceElevated))
        context.stroke(Path(ellipseIn: hubRect), with: .color(theme.colors.borderHairline), lineWidth: 1.0)

        // 控制柄星光微晕与核心点
        let haloRadius: CGFloat = isDragging ? 13.0 : 10.0
        let haloRect = CGRect(
            x: handlePoint.x - haloRadius,
            y: handlePoint.y - haloRadius,
            width: haloRadius * 2.0,
            height: haloRadius * 2.0
        )
        context.fill(
            Path(ellipseIn: haloRect),
            with: .color(accent.opacity(theme.isDark ? 0.30 : 0.20))
        )

        let knobRadius: CGFloat = isDragging ? 7.5 : 6.2
        let knobRect = CGRect(
            x: handlePoint.x - knobRadius,
            y: handlePoint.y - knobRadius,
            width: knobRadius * 2.0,
            height: knobRadius * 2.0
        )
        context.fill(Path(ellipseIn: knobRect), with: .color(accent))
        context.stroke(
            Path(ellipseIn: knobRect),
            with: .color(theme.colors.onAccentInk),
            lineWidth: 1.4
        )
    }

    private func updateValueFromDrag(location: CGPoint, center: CGPoint) {
        let dx = Double(location.x - center.x)
        let dy = Double(location.y - center.y)
        guard hypot(dx, dy) > 8.0 else { return }

        // 从正上方 12 点方向（-pi/2）起算顺时针归一化角度 [0, 1)
        var radians = atan2(dy, dx) + (.pi * 0.5)
        if radians < 0.0 {
            radians += .pi * 2.0
        }
        let fraction = radians / (.pi * 2.0)
        let span = range.upperBound - range.lowerBound
        let rawValue = range.lowerBound + fraction * span
        commitValue(rawValue, stepSize: step)
    }

    private func applyDelta(_ delta: Double) {
        let current = min(max(value.isFinite ? value : range.lowerBound, range.lowerBound), range.upperBound)
        var next = current + delta
        let span = range.upperBound - range.lowerBound
        if wrapsAround && span > 0.0 {
            while next >= range.upperBound {
                next -= span
            }
            while next < range.lowerBound {
                next += span
            }
            commitValue(next, stepSize: fineStep)
            return
        }
        if next >= range.upperBound - 1e-9 {
            commitExactValue(range.upperBound)
            return
        }
        if next <= range.lowerBound + 1e-9 {
            commitExactValue(range.lowerBound)
            return
        }
        let quantized = clampAndQuantize(next, stepSize: fineStep)
        if abs(quantized - current) < 1e-6 {
            commitExactValue(min(max(next, range.lowerBound), range.upperBound))
        } else {
            commitValue(next, stepSize: fineStep)
        }
    }

    private func commitValue(_ rawValue: Double, stepSize: Double) {
        let quantized = clampAndQuantize(rawValue, stepSize: stepSize)
        if abs(quantized - value) > 0.0001 {
            value = quantized
            let threshold = min(step, stepSize) * 0.5
            if lastEmittedStepValue == nil || abs((lastEmittedStepValue ?? quantized) - quantized) >= threshold {
                lastEmittedStepValue = quantized
                onStepTick?(quantized)
            }
        }
    }

    private func commitExactValue(_ rawValue: Double) {
        let finite = rawValue.isFinite ? rawValue : range.lowerBound
        let clamped = min(max(finite, range.lowerBound), range.upperBound)
        if abs(clamped - value) > 0.0001 {
            value = clamped
            lastEmittedStepValue = clamped
            onStepTick?(clamped)
        }
    }

    private func clampAndQuantize(_ raw: Double, stepSize: Double) -> Double {
        let finite = raw.isFinite ? raw : range.lowerBound
        let clamped = min(max(finite, range.lowerBound), range.upperBound)
        let anchor = range.contains(0.0) ? 0.0 : range.lowerBound
        let safeStep = max(stepSize, 1e-6)
        let steps = ((clamped - anchor) / safeStep).rounded()
        let snapped = anchor + steps * safeStep
        return min(max(snapped, range.lowerBound), range.upperBound)
    }

    private func normalizedProgress(for val: Double) -> Double {
        let span = range.upperBound - range.lowerBound
        guard span > 0.0 else { return 0.0 }
        return min(max((val - range.lowerBound) / span, 0.0), 1.0)
    }

    private func formattedNumericOnly(_ val: Double) -> String {
        String(format: "%.\(decimalPlaces)f", val)
    }

    private func formattedValue(_ val: Double) -> String {
        "\(formattedNumericOnly(val))\(unitSymbol)"
    }

    private var rangeSummaryLabel: String {
        let lo = String(format: "%.0f", range.lowerBound)
        let hi = String(format: "%.0f", range.upperBound)
        return "\(lo)...\(hi)\(unitSymbol)"
    }
}
