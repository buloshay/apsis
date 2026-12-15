import Foundation
import SwiftUI

/// 【职责说明】：精密双向速度增量（Delta-V）与光学参数游标滑块控件，支持中心零位磁吸棘爪、双向向量着色槽与 44pt 微调步进钮。
/// 【设计模式】：受控复合仪表模式 (Controlled Instrument View)，内部封装归一化轨道几何及磁吸量化算法。
/// 【设计原则】：遵循单一职责原则 (SRP) 与无障碍设计规范，通过 `ViewThatFits` 杜绝 393pt 窄屏文字截断。
public struct DeltaVThrottleSlider: View {

    @Environment(\.apsisTheme) private var theme

    private let title: String
    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let step: Double
    private let unitSymbol: String
    private let negativePoleLabel: String
    private let positivePoleLabel: String
    private let detentValue: Double?
    private let detentToleranceRatio: Double
    private let decimalPlaces: Int
    private let showPlusSignForPositive: Bool
    private let onStepTick: ((Double) -> Void)?

    @State private var isDragging: Bool = false
    @State private var lastStepEmitted: Double?

    /// 创建双向或单向精密游标推力滑块。
    ///
    /// - 【业务意图】：为轨道切向加速/减速（顺行 Prograde / 逆行 Retrograde）、折射率微调或焦距游标提供毫厘级滑控。
    /// - 【边界条件】：当 `detentValue` 处于 `range` 内时启用中心磁吸及双向中心展开矢量条；`step` 最小钳位 `1e-6`，且对非有限 `NaN`/无穷大上下界及参数自动消毒回退。
    /// - 【副作用说明】：交互操作会更新绑定值 `value` 并触发可选 `onStepTick` 声触反馈回调。
    public init(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double> = -100.0...100.0,
        step: Double = 1.0,
        unitSymbol: String = "m/s",
        negativePoleLabel: String = "RETROGRADE",
        positivePoleLabel: String = "PROGRADE",
        detentValue: Double? = 0.0,
        detentToleranceRatio: Double = 0.025,
        decimalPlaces: Int = 1,
        showPlusSignForPositive: Bool = true,
        onStepTick: ((Double) -> Void)? = nil
    ) {
        self.title = title
        self._value = value
        let safeLower = range.lowerBound.isFinite ? range.lowerBound : 0.0
        let safeUpperCandidate = range.upperBound.isFinite ? range.upperBound : (safeLower + 1.0)
        let safeRange: ClosedRange<Double> = safeUpperCandidate >= safeLower
            ? safeLower...safeUpperCandidate
            : safeUpperCandidate...safeLower
        self.range = safeRange
        let finiteStep = step.isFinite ? step : 1.0
        self.step = max(finiteStep, 1e-6)
        self.unitSymbol = unitSymbol
        self.negativePoleLabel = negativePoleLabel
        self.positivePoleLabel = positivePoleLabel
        if let detentValue, detentValue.isFinite, safeRange.contains(detentValue) {
            self.detentValue = detentValue
        } else {
            self.detentValue = nil
        }
        let finiteTol = detentToleranceRatio.isFinite ? detentToleranceRatio : 0.025
        self.detentToleranceRatio = min(max(finiteTol, 0.0), 0.1)
        self.decimalPlaces = min(max(decimalPlaces, 0), 6)
        self.showPlusSignForPositive = showPlusSignForPositive
        self.onStepTick = onStepTick
    }

    /// 渲染包含自适应标题读数栏、游标轨道、滑块指针、两侧 44pt 步进钮及极性标注的滑块面板。
    ///
    /// - 【业务意图】：在窄屏 iPhone 与 iPad 检视侧栏均能提供稳健且不误触的精确参数微调体验。
    /// - 【边界条件】：支持拖动归零吸附、双击或点击归零徽章复位至中心零点。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let clamped = quantize(value)
        let tone = activeToneColors(for: clamped)

        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            adaptiveHeader(currentValue: clamped, readableColor: tone.readable)

            HStack(spacing: theme.layout.spacingXS) {
                stepButton(
                    systemImage: "minus",
                    label: "Decrease \(title)",
                    disabled: clamped <= range.lowerBound + boundEpsilon
                ) {
                    applyDelta(-step)
                }

                sliderTrack(currentValue: clamped, fillColor: tone.vivid)

                stepButton(
                    systemImage: "plus",
                    label: "Increase \(title)",
                    disabled: clamped >= range.upperBound - boundEpsilon
                ) {
                    applyDelta(step)
                }
            }

            poleLabelsFooter(currentValue: clamped, readableColor: tone.readable)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(formattedValue(clamped))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                applyDelta(step)
            case .decrement:
                applyDelta(-step)
            @unknown default:
                break
            }
        }
    }

    private func adaptiveHeader(currentValue: Double, readableColor: Color) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: theme.layout.spacingXS) {
                Text(title.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    .fixedSize(horizontal: true, vertical: false)

                Spacer(minLength: theme.layout.spacingXS)

                readoutPill(currentValue: currentValue, readableColor: readableColor)
            }

            VStack(alignment: .leading, spacing: 6.0) {
                Text(title.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                readoutPill(currentValue: currentValue, readableColor: readableColor)
            }
        }
    }

    private func readoutPill(currentValue: Double, readableColor: Color) -> some View {
        HStack(spacing: 6.0) {
            Text(formattedValue(currentValue))
                .apsisTextStyle(.telemetryValue, color: readableColor, clampDynamicType: true)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 10.0)
                .padding(.vertical, 5.0)
                .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)

            if let detentValue, abs(currentValue - detentValue) > detentEpsilon {
                Button {
                    commitExact(detentValue)
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 12.0, weight: .semibold))
                        .foregroundStyle(theme.colors.inkPrimary)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Reset \(title)")
            }
        }
    }

    private func sliderTrack(currentValue: Double, fillColor: Color) -> some View {
        GeometryReader { geometry in
            let width = max(geometry.size.width, 40.0)
            let height = geometry.size.height
            let horizontalInset: CGFloat = 12.0
            let trackWidth = max(width - horizontalInset * 2.0, 20.0)
            let fraction = normalizedFraction(for: currentValue)
            let thumbX = horizontalInset + CGFloat(fraction) * trackWidth
            let anchorFraction = detentValue.map { normalizedFraction(for: $0) } ?? 0.0
            let anchorX = horizontalInset + CGFloat(anchorFraction) * trackWidth

            ZStack {
                Canvas(rendersAsynchronously: false) { context, size in
                    let midY = size.height * 0.5
                    let railHeight: CGFloat = 8.0
                    let railRect = CGRect(
                        x: horizontalInset,
                        y: midY - railHeight * 0.5,
                        width: trackWidth,
                        height: railHeight
                    )
                    let railPath = RoundedRectangle(cornerRadius: railHeight * 0.5, style: .continuous)
                        .path(in: railRect)

                    context.fill(railPath, with: .color(theme.colors.surfacePrimary))
                    context.stroke(
                        railPath,
                        with: .color(theme.colors.borderHairline),
                        lineWidth: theme.layout.hairlineWidth
                    )

                    // 游标细分刻度线
                    let tickCount = 20
                    for idx in 0...tickCount {
                        let t = CGFloat(idx) / CGFloat(tickCount)
                        let tx = horizontalInset + t * trackWidth
                        let isMajor = idx % 5 == 0
                        let tickTop = midY + railHeight * 0.5 + 3.0
                        let tickBottom = tickTop + (isMajor ? 6.0 : 3.5)

                        var tick = Path()
                        tick.move(to: CGPoint(x: tx, y: tickTop))
                        tick.addLine(to: CGPoint(x: tx, y: tickBottom))
                        context.stroke(
                            tick,
                            with: .color(isMajor ? theme.colors.inkMuted : theme.colors.gridReticle),
                            lineWidth: isMajor ? 1.0 : 0.7
                        )
                    }

                    // 中心零点菱形定位标记
                    if detentValue != nil {
                        var diamond = Path()
                        let topY = midY - railHeight * 0.5 - 7.0
                        diamond.move(to: CGPoint(x: anchorX, y: topY + 5.0))
                        diamond.addLine(to: CGPoint(x: anchorX - 3.5, y: topY))
                        diamond.addLine(to: CGPoint(x: anchorX + 3.5, y: topY))
                        diamond.closeSubpath()
                        context.fill(diamond, with: .color(theme.colors.accentGold))
                    }

                    // 矢量激活填充条（双向则从零点向外展开）
                    let fillLeft = min(anchorX, thumbX)
                    let fillWidth = max(abs(thumbX - anchorX), 0.0)
                    if fillWidth > 1.0 {
                        let activeRect = CGRect(
                            x: fillLeft,
                            y: midY - railHeight * 0.5,
                            width: fillWidth,
                            height: railHeight
                        )
                        let activePath = RoundedRectangle(cornerRadius: railHeight * 0.5, style: .continuous)
                            .path(in: activeRect)
                        context.fill(activePath, with: .color(fillColor.opacity(0.88)))
                    }

                    // 机械游标卡尺滑块手柄
                    let thumbSize = CGSize(width: isDragging ? 20.0 : 18.0, height: isDragging ? 28.0 : 26.0)
                    let thumbRect = CGRect(
                        x: thumbX - thumbSize.width * 0.5,
                        y: midY - thumbSize.height * 0.5,
                        width: thumbSize.width,
                        height: thumbSize.height
                    )
                    let thumbShape = RoundedRectangle(cornerRadius: 6.0, style: .continuous)
                        .path(in: thumbRect)

                    context.fill(thumbShape, with: .color(theme.colors.surfaceOverlay))
                    context.stroke(thumbShape, with: .color(fillColor), lineWidth: 1.75)

                    // 手柄中心精密刻痕
                    var grip = Path()
                    grip.move(to: CGPoint(x: thumbX, y: midY - 6.0))
                    grip.addLine(to: CGPoint(x: thumbX, y: midY + 6.0))
                    context.stroke(grip, with: .color(fillColor), lineWidth: 1.4)
                }
            }
            .frame(width: width, height: height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0.0, coordinateSpace: .local)
                    .onChanged { gesture in
                        isDragging = true
                        let rawFrac = Double((gesture.location.x - horizontalInset) / trackWidth)
                        updateFromFraction(rawFrac)
                    }
                    .onEnded { _ in
                        isDragging = false
                        lastStepEmitted = nil
                    }
            )
        }
        .frame(height: theme.layout.minimumTouchTarget)
    }

    private func stepButton(
        systemImage: String,
        label: String,
        disabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            guard !disabled else { return }
            action()
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 13.0, weight: .bold))
                .foregroundStyle(disabled ? theme.colors.inkSecondary : theme.colors.inkPrimary)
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
                                    style: disabled
                                        ? StrokeStyle(lineWidth: theme.layout.hairlineWidth, dash: [3.0, 2.5])
                                        : StrokeStyle(lineWidth: theme.layout.hairlineWidth)
                                )
                        }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!disabled)
        .accessibilityAddTraits(disabled ? [.isStaticText] : [])
        .accessibilityLabel(label)
    }

    private func poleLabelsFooter(currentValue: Double, readableColor: Color) -> some View {
        let stateDescription: String
        if let detentValue {
            if abs(currentValue - detentValue) <= detentEpsilon {
                stateDescription = abs(detentValue) <= 1e-9 ? "ZERO DETENT" : "NOMINAL DETENT"
            } else if currentValue > detentValue {
                stateDescription = positivePoleLabel
            } else {
                stateDescription = negativePoleLabel
            }
        } else {
            stateDescription = ""
        }

        return HStack(spacing: theme.layout.spacingXS) {
            Text(negativePoleLabel)
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)

            Spacer()

            if !stateDescription.isEmpty {
                Text(stateDescription)
                    .apsisTextStyle(.telemetryAxis, color: readableColor, clampDynamicType: true)
            }

            Spacer()

            Text(positivePoleLabel)
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
        }
    }

    private func activeToneColors(for currentValue: Double) -> (vivid: Color, readable: Color) {
        if let detentValue {
            if abs(currentValue - detentValue) <= detentEpsilon {
                return (theme.colors.inkSecondary, theme.colors.inkSecondary)
            } else if currentValue > detentValue {
                return (theme.colors.accentCyan, theme.colors.accentCyanReadable)
            } else {
                return (theme.colors.accentGold, theme.colors.accentGoldReadable)
            }
        }
        return (theme.colors.accentCyan, theme.colors.accentCyanReadable)
    }

    private func updateFromFraction(_ rawFraction: Double) {
        let clampedFraction = min(max(rawFraction.isFinite ? rawFraction : 0.0, 0.0), 1.0)
        let span = range.upperBound - range.lowerBound
        guard span.isFinite, span >= 0.0 else {
            commitExact(range.lowerBound)
            return
        }
        var rawTarget = range.lowerBound + clampedFraction * span

        if let detentValue, span > 0.0 {
            let tolerance = span * detentToleranceRatio
            if abs(rawTarget - detentValue) <= tolerance {
                rawTarget = detentValue
            }
        }

        commit(rawTarget)
    }

    private func applyDelta(_ delta: Double) {
        let current = min(max(value.isFinite ? value : range.lowerBound, range.lowerBound), range.upperBound)
        let target = current + delta
        if target >= range.upperBound - 1e-9 {
            commitExact(range.upperBound)
            return
        }
        if target <= range.lowerBound + 1e-9 {
            commitExact(range.lowerBound)
            return
        }
        let snapped = quantize(target)
        if abs(snapped - current) < 1e-6 {
            commitExact(min(max(target, range.lowerBound), range.upperBound))
        } else {
            commit(target)
        }
    }

    private var boundEpsilon: Double {
        min(1e-4, step * 0.25)
    }

    private var detentEpsilon: Double {
        min(1e-3, step * 0.45)
    }

    private func commit(_ rawValue: Double) {
        let quantized = quantize(rawValue)
        if !value.isFinite || abs(quantized - value) > min(1e-5, step * 0.1) {
            value = quantized
            if lastStepEmitted == nil || abs((lastStepEmitted ?? quantized) - quantized) >= step * 0.5 {
                lastStepEmitted = quantized
                onStepTick?(quantized)
            }
        }
    }

    private func commitExact(_ rawValue: Double) {
        let finite = rawValue.isFinite ? rawValue : range.lowerBound
        let clamped = min(max(finite, range.lowerBound), range.upperBound)
        if !value.isFinite || abs(clamped - value) > min(1e-6, step * 0.05) {
            value = clamped
            lastStepEmitted = clamped
            onStepTick?(clamped)
        }
    }

    private func quantize(_ raw: Double) -> Double {
        let finite = raw.isFinite ? raw : range.lowerBound
        let clamped = min(max(finite, range.lowerBound), range.upperBound)
        if let detentValue, abs(clamped - detentValue) < min(step * 0.30, 0.002) {
            return min(max(detentValue, range.lowerBound), range.upperBound)
        }
        let anchor = range.contains(0.0) ? 0.0 : range.lowerBound
        let safeStep = max(step, 1e-6)
        let steps = ((clamped - anchor) / safeStep).rounded()
        let snapped = anchor + steps * safeStep
        return min(max(snapped, range.lowerBound), range.upperBound)
    }

    private func normalizedFraction(for val: Double) -> Double {
        let span = range.upperBound - range.lowerBound
        guard val.isFinite, span.isFinite, span > 0.0 else { return 0.0 }
        return min(max((val - range.lowerBound) / span, 0.0), 1.0)
    }

    private func formattedValue(_ val: Double) -> String {
        let safeVal = val.isFinite ? val : range.lowerBound
        let signPrefix: String
        if showPlusSignForPositive && detentValue != nil && safeVal > min(0.0001, step * 0.25) {
            signPrefix = "+"
        } else {
            signPrefix = ""
        }
        let formattedNumber = String(format: "%.\(decimalPlaces)f", safeVal)
        if unitSymbol.isEmpty {
            return "\(signPrefix)\(formattedNumber)"
        }
        return "\(signPrefix)\(formattedNumber) \(unitSymbol)"
    }
}
