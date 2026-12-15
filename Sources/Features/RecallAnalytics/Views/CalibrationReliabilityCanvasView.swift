import Foundation
import SwiftUI

/// 【职责说明】：使用纯 SwiftUI `Canvas` 绘制元认知直觉校准可靠性曲线（Calibration Reliability Curve），对照理想对角线展示观测准确率、布莱尔评分、ECE 误差与过度自信倾向。
/// 【设计模式】：交互式统计矢量画布视图（Calibration Canvas Chart View）。
/// 【设计原则】：遵循单一职责原则(SRP)、双主题对等 WCAG 可读性规范及 393pt 窄屏自适应布局原则。
public struct CalibrationReliabilityCanvasView: View {
    @Environment(\.apsisTheme) private var theme

    private let report: CalibrationAnalysisReport
    private let diagnosticMessage: String
    private let inspectedBucketIndex: Int?
    private let onSelectBucketIndex: (Int) -> Void

    /// 【业务意图】：构建 10 分桶元认知校准曲线与诊断面板。
    /// 【边界条件】：零样本状态仍可绘制干净参考网格、对角理想线及引导提示，绝不产生 NaN 坐标。
    /// 【副作用说明】：点击样本点或分桶胶囊时回调 `onSelectBucketIndex`。
    public init(
        report: CalibrationAnalysisReport,
        diagnosticMessage: String,
        inspectedBucketIndex: Int?,
        onSelectBucketIndex: @escaping (Int) -> Void
    ) {
        self.report = report
        self.diagnosticMessage = diagnosticMessage
        self.inspectedBucketIndex = inspectedBucketIndex
        self.onSelectBucketIndex = onSelectBucketIndex
    }

    /// 渲染校准指标徽章行、矢量可靠性曲线 `Canvas` 与选中分桶明细栏。
    ///
    /// - 【业务意图】：直观揭示学习者在“75% / 95% 自信押注”时是否出现盲目过度自信，帮助校正物理学直觉判断。
    /// - 【边界条件】：在窄屏下采用自适应两列网格渲染 Brier / ECE / Bias / Accuracy 四大指标。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            headerSection

            metricBadgesGrid

            GeometryReader { geometry in
                ZStack {
                    calibrationCanvas(size: geometry.size)
                        .contentShape(Rectangle())
                        .gesture(
                            SpatialTapGesture()
                                .onEnded { value in
                                    handleTap(at: value.location, in: geometry.size)
                                }
                        )
                }
            }
            .frame(height: 248.0)
            .clipShape(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
            }

            populatedBucketChipsRow

            if let bucket = resolvedInspectedBucket {
                inspectedBucketDetailStrip(bucket)
            }

            diagnosticBanner
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.recall.calibrationCurveCard")
    }

    private var headerSection: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                titleCluster
                Spacer(minLength: theme.layout.spacingXS)
                calibrationAccuracyBadge
            }

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                titleCluster
                calibrationAccuracyBadge
            }
        }
    }

    private var calibrationAccuracyBadge: some View {
        TelemetryReadoutBadge(
            label: "Calibration",
            value: report.hasSamples ? "\(report.calibrationAccuracyPercent)%" : "—",
            unit: report.hasSamples ? "\(report.sampleCount) \(report.sampleCount == 1 ? "bet" : "bets")" : "no bets",
            tone: report.hasSamples
                ? (report.calibrationAccuracyPercent >= 80 ? .emerald : .gold)
                : .neutral,
            systemImage: "scope"
        )
    }

    private var titleCluster: some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("METACOGNITIVE RELIABILITY CURVE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable)
            Text("Intuition Bet vs. Hit Rate")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var metricBadgesGrid: some View {
        let biasPct = Int((report.overconfidenceBias * 100.0).rounded())
        let biasText = report.hasSamples ? String(format: "%+d%%", biasPct) : "—"
        let biasTone: TelemetryTone = !report.hasSamples ? .neutral : (abs(biasPct) <= 8 ? .emerald : (biasPct > 0 ? .coral : .cyan))
        let biasUnit: String = !report.hasSamples
            ? "no bets"
            : (biasPct > 8 ? "over" : (biasPct < -8 ? "under" : "even"))
        let meanConfPct = Int((report.meanConfidenceFraction * 100.0).rounded())

        let columns = Array(repeating: GridItem(.flexible(), spacing: 8.0), count: 2)

        return LazyVGrid(columns: columns, spacing: 8.0) {
            TelemetryReadoutBadge(
                label: "Brier Score",
                value: report.hasSamples ? String(format: "%.3f", report.brierScore) : "—",
                unit: "ideal",
                tone: !report.hasSamples ? .neutral : (report.brierScore < 0.16 ? .emerald : .gold),
                layoutStyle: .stackedCard
            )
            TelemetryReadoutBadge(
                label: "ECE Error",
                value: report.hasSamples ? String(format: "%.1f%%", report.expectedCalibrationError * 100.0) : "—",
                unit: "mean",
                tone: !report.hasSamples ? .neutral : (report.expectedCalibrationError < 0.12 ? .emerald : .gold),
                layoutStyle: .stackedCard
            )
            TelemetryReadoutBadge(
                label: "Bias",
                value: biasText,
                unit: biasUnit,
                tone: biasTone,
                layoutStyle: .stackedCard
            )
            TelemetryReadoutBadge(
                label: "Hit Rate",
                value: report.hasSamples ? String(format: "%.0f%%", report.overallAccuracyFraction * 100.0) : "—",
                unit: report.hasSamples ? "bet \(meanConfPct)%" : "no bets",
                tone: .cyan,
                layoutStyle: .stackedCard
            )
        }
    }

    private func calibrationCanvas(size: CGSize) -> some View {
        let plotRect = Self.plotBounds(in: size)

        return Canvas(rendersAsynchronously: false) { context, canvasSize in
            guard plotRect.width > 20.0, plotRect.height > 20.0 else { return }

            // 背景半区着色：对角线下方为“过度自信区”，上方为“低估保守区”
            var overconfidentRegion = Path()
            overconfidentRegion.move(to: CGPoint(x: plotRect.minX, y: plotRect.maxY))
            overconfidentRegion.addLine(to: CGPoint(x: plotRect.maxX, y: plotRect.maxY))
            overconfidentRegion.addLine(to: CGPoint(x: plotRect.maxX, y: plotRect.minY))
            overconfidentRegion.closeSubpath()
            context.fill(
                overconfidentRegion,
                with: .color(theme.colors.semanticCoral.opacity(theme.isDark ? 0.06 : 0.05))
            )

            var underconfidentRegion = Path()
            underconfidentRegion.move(to: CGPoint(x: plotRect.minX, y: plotRect.maxY))
            underconfidentRegion.addLine(to: CGPoint(x: plotRect.minX, y: plotRect.minY))
            underconfidentRegion.addLine(to: CGPoint(x: plotRect.maxX, y: plotRect.minY))
            underconfidentRegion.closeSubpath()
            context.fill(
                underconfidentRegion,
                with: .color(theme.colors.accentCyan.opacity(theme.isDark ? 0.05 : 0.04))
            )

            // 20% 步进坐标网格线与刻度文字
            drawGridAndAxes(in: &context, plotRect: plotRect, canvasSize: canvasSize)

            // 理想校准对角虚线 (y = x)
            var idealLine = Path()
            idealLine.move(to: CGPoint(x: plotRect.minX, y: plotRect.maxY))
            idealLine.addLine(to: CGPoint(x: plotRect.maxX, y: plotRect.minY))
            context.stroke(
                idealLine,
                with: .color(theme.colors.accentGold.opacity(0.85)),
                style: StrokeStyle(lineWidth: 1.5, dash: [5.0, 4.0])
            )

            // 区域文字说明（锚定左上角空白区，避开 y = 100% 顶部圆点与高置信区间）
            let idealTag = Text("Ideal Calibration (y = x)")
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(theme.colors.accentGoldReadable)
            context.draw(
                idealTag,
                at: CGPoint(x: plotRect.minX + 8.0, y: plotRect.minY + 10.0),
                anchor: .topLeading
            )

            let overTag = Text("OVERCONFIDENT ZONE")
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(theme.colors.semanticCoralReadable.opacity(0.82))
            context.draw(
                overTag,
                at: CGPoint(x: plotRect.maxX - 8.0, y: plotRect.maxY - 12.0),
                anchor: .trailing
            )

            // 绘制观测分桶连线、偏差垂直线及加权圆点
            let populated = report.buckets.enumerated().filter { $0.element.sampleCount > 0 }
            if populated.count >= 2 {
                var curvePath = Path()
                for (offset, item) in populated.enumerated() {
                    let pt = chartPoint(for: item.element, in: plotRect)
                    if offset == 0 {
                        curvePath.move(to: pt)
                    } else {
                        curvePath.addLine(to: pt)
                    }
                }
                context.stroke(
                    curvePath,
                    with: .color(theme.colors.accentCyan),
                    style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                )
            }

            let maxSamples = max(1, populated.map(\.element.sampleCount).max() ?? 1)
            for (binIndex, bucket) in populated {
                let pt = chartPoint(for: bucket, in: plotRect)
                let idealY = plotRect.maxY - CGFloat(bucket.expectedConfidenceFraction) * plotRect.height
                let idealPt = CGPoint(x: pt.x, y: idealY)

                // 垂向校准偏差细线（连接到理想对角线）
                var stem = Path()
                stem.move(to: pt)
                stem.addLine(to: idealPt)
                context.stroke(
                    stem,
                    with: .color(nodeColor(for: bucket).opacity(0.60)),
                    style: StrokeStyle(lineWidth: 1.2, dash: [2.5, 2.5])
                )

                let weightScale = CGFloat(bucket.sampleCount) / CGFloat(maxSamples)
                let radius = 4.5 + weightScale * 4.5
                let isSelected = inspectedBucketIndex == binIndex
                let color = nodeColor(for: bucket)

                if isSelected {
                    let ringR = radius + 4.5
                    context.stroke(
                        Path(ellipseIn: CGRect(x: pt.x - ringR, y: pt.y - ringR, width: ringR * 2.0, height: ringR * 2.0)),
                        with: .color(theme.colors.inkPrimary),
                        lineWidth: 1.5
                    )
                }

                context.fill(
                    Path(ellipseIn: CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2.0, height: radius * 2.0)),
                    with: .color(color)
                )
                context.stroke(
                    Path(ellipseIn: CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2.0, height: radius * 2.0)),
                    with: .color(theme.colors.onAccentInk),
                    lineWidth: 1.2
                )
            }
        }
        .background(theme.isDark ? theme.colors.canvasVoid : theme.colors.surfacePrimary.opacity(0.65))
    }

    private func drawGridAndAxes(
        in context: inout GraphicsContext,
        plotRect: CGRect,
        canvasSize: CGSize
    ) {
        let gridColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.55 : 0.85)
        let ticks = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]

        var gridPath = Path()
        for frac in ticks {
            let x = plotRect.minX + CGFloat(frac) * plotRect.width
            let y = plotRect.maxY - CGFloat(frac) * plotRect.height

            gridPath.move(to: CGPoint(x: x, y: plotRect.minY))
            gridPath.addLine(to: CGPoint(x: x, y: plotRect.maxY))
            gridPath.move(to: CGPoint(x: plotRect.minX, y: y))
            gridPath.addLine(to: CGPoint(x: plotRect.maxX, y: y))

            let pctText = "\(Int((frac * 100.0).rounded()))%"
            let xLabel = Text(pctText)
                .font(.system(size: 9.0, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.colors.inkMuted)
            context.draw(xLabel, at: CGPoint(x: x, y: plotRect.maxY + 10.0), anchor: .center)

            let yLabel = Text(pctText)
                .font(.system(size: 9.0, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.colors.inkMuted)
            context.draw(yLabel, at: CGPoint(x: plotRect.minX - 6.0, y: y), anchor: .trailing)
        }
        context.stroke(gridPath, with: .color(gridColor), lineWidth: 0.7)

        let xAxisTitle = Text("CONFIDENCE BET")
            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
            .foregroundStyle(theme.colors.inkSecondary)
        context.draw(xAxisTitle, at: CGPoint(x: plotRect.midX, y: canvasSize.height - 6.0), anchor: .center)
    }

    private var populatedBucketChipsRow: some View {
        let populated = report.buckets.enumerated().filter { $0.element.sampleCount > 0 }
        return Group {
            if !populated.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6.0) {
                        ForEach(populated, id: \.element.id) { idx, bucket in
                            bucketPillButton(index: idx, bucket: bucket)
                        }
                    }
                }
            }
        }
    }

    private func bucketPillButton(index idx: Int, bucket: CalibrationBucketStats) -> some View {
        let isSelected = inspectedBucketIndex == idx
        let chipFill = isSelected
            ? (theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
            : theme.colors.surfacePrimary
        return Button {
            onSelectBucketIndex(idx)
        } label: {
            HStack(spacing: 4.0) {
                Circle()
                    .fill(nodeColor(for: bucket))
                    .frame(width: 7.0, height: 7.0)
                Text("\(bucket.bucketRangeLabel) (\(bucket.sampleCount))")
                    .font(.system(size: 11.0, weight: isSelected ? .bold : .medium, design: .monospaced))
                    .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary)
            }
            .padding(.horizontal, 9.0)
            .frame(minHeight: 32.0)
            .background(Capsule(style: .continuous).fill(chipFill))
        }
        .buttonStyle(.plain)
    }

    private func inspectedBucketDetailStrip(_ bucket: CalibrationBucketStats) -> some View {
        let expectedPct = Int((bucket.expectedConfidenceFraction * 100.0).rounded())
        let observedPct = Int((bucket.observedAccuracyFraction * 100.0).rounded())
        let gapPct = Int((bucket.calibrationGapFraction * 100.0).rounded())
        let gapColor = nodeColor(for: bucket)

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 8.0) {
                Text("Bin \(bucket.bucketRangeLabel)")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    .fixedSize(horizontal: true, vertical: false)
                Text("Hits \(bucket.correctCount)/\(bucket.sampleCount)")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary, clampDynamicType: true)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 6.0)
                bucketMetricPill(label: "Expected", value: "\(expectedPct)%", color: theme.colors.inkPrimary)
                bucketMetricPill(label: "Observed", value: "\(observedPct)%", color: theme.colors.inkPrimary)
                bucketMetricPill(label: "Gap", value: "\(gapPct)%", color: gapColor)
            }

            VStack(alignment: .leading, spacing: 6.0) {
                HStack(spacing: 8.0) {
                    Text("Bin \(bucket.bucketRangeLabel)")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .fixedSize(horizontal: true, vertical: false)
                    Text("Hits \(bucket.correctCount)/\(bucket.sampleCount)")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary, clampDynamicType: true)
                        .fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 4.0)
                    bucketMetricPill(label: "Gap", value: "\(gapPct)%", color: gapColor)
                }

                HStack(spacing: 8.0) {
                    bucketMetricPill(label: "Expected", value: "\(expectedPct)%", color: theme.colors.inkPrimary)
                    bucketMetricPill(label: "Observed", value: "\(observedPct)%", color: theme.colors.inkPrimary)
                    Spacer(minLength: 0.0)
                }
            }
        }
        .padding(.horizontal, theme.layout.spacingSM)
        .padding(.vertical, 8.0)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.colors.surfacePrimary)
        }
    }

    private func bucketMetricPill(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 4.0) {
            Text(label)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
            Text(value)
                .apsisTextStyle(.badgeCounter, color: color, clampDynamicType: true)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 7.0)
        .padding(.vertical, 3.0)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.surfaceElevated)
        }
    }

    private var diagnosticBanner: some View {
        HStack(alignment: .top, spacing: 8.0) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 13.0))
                .foregroundStyle(theme.colors.accentGoldReadable)
                .padding(.top, 2.0)

            Text(diagnosticMessage)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(theme.layout.spacingSM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.colors.surfacePrimary.opacity(0.8))
        }
    }

    private var resolvedInspectedBucket: CalibrationBucketStats? {
        if let idx = inspectedBucketIndex, report.buckets.indices.contains(idx), report.buckets[idx].sampleCount > 0 {
            return report.buckets[idx]
        }
        return report.buckets.last(where: { $0.sampleCount > 0 })
    }

    private func handleTap(at location: CGPoint, in size: CGSize) {
        let plotRect = Self.plotBounds(in: size)
        var closestIndex: Int?
        var closestDist: CGFloat = 38.0
        for (idx, bucket) in report.buckets.enumerated() where bucket.sampleCount > 0 {
            let pt = chartPoint(for: bucket, in: plotRect)
            let dist = hypot(pt.x - location.x, pt.y - location.y)
            if dist < closestDist {
                closestDist = dist
                closestIndex = idx
            }
        }
        if let closestIndex {
            onSelectBucketIndex(closestIndex)
        }
    }

    private func chartPoint(for bucket: CalibrationBucketStats, in plotRect: CGRect) -> CGPoint {
        CGPoint(
            x: plotRect.minX + CGFloat(bucket.expectedConfidenceFraction) * plotRect.width,
            y: plotRect.maxY - CGFloat(bucket.observedAccuracyFraction) * plotRect.height
        )
    }

    private func nodeColor(for bucket: CalibrationBucketStats) -> Color {
        if bucket.calibrationGapFraction <= 0.10 {
            return theme.colors.semanticEmeraldReadable
        } else if bucket.calibrationGapFraction <= 0.22 {
            return theme.colors.accentGoldReadable
        } else {
            return theme.colors.semanticCoralReadable
        }
    }

    private static func plotBounds(in size: CGSize) -> CGRect {
        let leftInset: CGFloat = 38.0
        let rightInset: CGFloat = 18.0
        let topInset: CGFloat = 24.0
        let bottomInset: CGFloat = 30.0
        return CGRect(
            x: leftInset,
            y: topInset,
            width: max(20.0, size.width - leftInset - rightInset),
            height: max(20.0, size.height - topInset - bottomInset)
        )
    }
}
