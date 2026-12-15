import Foundation
import SwiftUI

/// 【职责说明】：渲染六大物理学与天文学模块的掌握度雷达图与条形遥测统计面板（6-Module Mastery Radar / Bar Analytics）。
/// 【设计模式】：双视图模式分析图表组件（Radar Canvas & Telemetry Bars）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与双主题高对比度可读原则。
public struct ModuleMasteryAnalyticsView: View {
    @Environment(\.apsisTheme) private var theme

    private let items: [ModuleMasteryAnalyticsItem]
    @Binding private var chartMode: ModuleAnalyticsChartMode
    private let onOpenLesson: (String) -> Void

    /// 【业务意图】：构建六模块掌握与记忆稳定性多维分析组件。
    /// 【边界条件】：即使在完全零学习进度时仍完整绘制雷达刻度网与 0/6 空条。
    /// 【副作用说明】：切换模式修改 `chartMode` 绑定，点击模块研习入口回调 `onOpenLesson`。
    public init(
        items: [ModuleMasteryAnalyticsItem],
        chartMode: Binding<ModuleAnalyticsChartMode>,
        onOpenLesson: @escaping (String) -> Void
    ) {
        self.items = items
        self._chartMode = chartMode
        self.onOpenLesson = onOpenLesson
    }

    /// 渲染模式切换器及六角雷达图或横向模块遥测分布条。
    ///
    /// - 【业务意图】：帮助学习者快速发现薄弱物理模块（例如“轨道强、光学弱”）并一键跳回对应课程补课。
    /// - 【边界条件】：在 393pt 窄屏上采用 `ViewThatFits` 防止标题与模式开关挤出边界。
    /// - 【副作用说明】：无。
    public var body: some View {
        let modeOptions = ModuleAnalyticsChartMode.allCases.map { mode in
            PrecisionSegmentedOption(
                value: mode,
                title: mode.displayTitle,
                systemImage: mode.systemImage,
                accessibilityIdentifier: "apsis.recall.chartMode.\(mode.rawValue)"
            )
        }

        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                headerCluster
                PrecisionSegmentedControl(
                    options: modeOptions,
                    selection: $chartMode,
                    accentTone: .cyan,
                    accessibilityTitle: "Module Chart Display Mode"
                )
            }

            if chartMode == .radar {
                radarCanvasPanel
                radarLegendAndQuickJumpRow
            } else {
                moduleBarsList
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.recall.moduleAnalyticsCard")
    }

    private var headerCluster: some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("DOMAIN MASTERY ANALYTICS")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
            Text("Six-Module Proficiency & Stability")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
        }
    }

    // MARK: - 1. 六角蛛网雷达图 Canvas

    private var radarCanvasPanel: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            guard size.width > 40.0, size.height > 40.0 else { return }
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let isCompactCanvas = size.width < 270.0
            let maxRadius = max(24.0, min(size.width, size.height) * (isCompactCanvas ? 0.30 : 0.34))
            let count = max(6, items.count)

            drawHexagonalGrid(in: &context, center: center, maxRadius: maxRadius, axisCount: count)

            if items.count == 6 {
                let clarityValues = items.map(\.clarityFraction)
                let masteryValues = items.map(\.masteredFraction)

                drawRadarPolygon(
                    in: &context,
                    center: center,
                    maxRadius: maxRadius,
                    normalizedValues: clarityValues,
                    strokeColor: theme.colors.accentCyan,
                    fillOpacity: theme.isDark ? 0.22 : 0.14
                )

                drawRadarPolygon(
                    in: &context,
                    center: center,
                    maxRadius: maxRadius,
                    normalizedValues: masteryValues,
                    strokeColor: theme.colors.semanticEmerald,
                    fillOpacity: theme.isDark ? 0.24 : 0.16
                )
            }

            // 绘制六大物理模块坐标轴标签
            for (idx, item) in items.enumerated() {
                let angle = axisAngleRadians(index: idx, count: items.count)
                let labelRadius = maxRadius + (isCompactCanvas ? 20.0 : 24.0)
                let pt = CGPoint(
                    x: center.x + CGFloat(cos(angle)) * labelRadius,
                    y: center.y + CGFloat(sin(angle)) * labelRadius
                )
                let labelText = Text(item.shortAxisLabel)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(item.masteredLessons > 0 ? theme.colors.inkPrimary : theme.colors.inkSecondary)
                context.draw(labelText, at: pt, anchor: .center)
            }
        }
        .frame(height: 252.0)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.isDark ? theme.colors.canvasVoid : theme.colors.surfacePrimary.opacity(0.65))
        }
        .overlay {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
        }
    }

    private func drawHexagonalGrid(
        in context: inout GraphicsContext,
        center: CGPoint,
        maxRadius: CGFloat,
        axisCount: Int
    ) {
        let ringColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.65 : 0.88)
        for ring in 1...4 {
            let r = maxRadius * (CGFloat(ring) / 4.0)
            var poly = Path()
            for idx in 0..<axisCount {
                let angle = axisAngleRadians(index: idx, count: axisCount)
                let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
                if idx == 0 {
                    poly.move(to: pt)
                } else {
                    poly.addLine(to: pt)
                }
            }
            poly.closeSubpath()
            context.stroke(
                poly,
                with: .color(ringColor),
                style: StrokeStyle(lineWidth: ring == 4 ? 1.1 : 0.75, dash: ring == 4 ? [] : [3.0, 3.0])
            )
        }

        var spokes = Path()
        for idx in 0..<axisCount {
            let angle = axisAngleRadians(index: idx, count: axisCount)
            spokes.move(to: center)
            spokes.addLine(to: CGPoint(
                x: center.x + CGFloat(cos(angle)) * maxRadius,
                y: center.y + CGFloat(sin(angle)) * maxRadius
            ))
        }
        context.stroke(spokes, with: .color(ringColor.opacity(0.8)), lineWidth: 0.75)
    }

    private func drawRadarPolygon(
        in context: inout GraphicsContext,
        center: CGPoint,
        maxRadius: CGFloat,
        normalizedValues: [Double],
        strokeColor: Color,
        fillOpacity: Double
    ) {
        let count = normalizedValues.count
        guard count >= 3 else { return }

        var polygon = Path()
        var vertices: [CGPoint] = []
        vertices.reserveCapacity(count)

        for (idx, value) in normalizedValues.enumerated() {
            let clamped = min(1.0, max(0.06, value))
            let r = maxRadius * CGFloat(clamped)
            let angle = axisAngleRadians(index: idx, count: count)
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            vertices.append(pt)
            if idx == 0 {
                polygon.move(to: pt)
            } else {
                polygon.addLine(to: pt)
            }
        }
        polygon.closeSubpath()

        context.fill(polygon, with: .color(strokeColor.opacity(fillOpacity)))
        context.stroke(
            polygon,
            with: .color(strokeColor),
            style: StrokeStyle(lineWidth: 2.0, lineJoin: .round)
        )

        for (idx, pt) in vertices.enumerated() {
            let hasScore = normalizedValues[idx] > 0.01
            let dotR: CGFloat = hasScore ? 3.8 : 2.3
            context.fill(
                Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2.0, height: dotR * 2.0)),
                with: .color(hasScore ? strokeColor : theme.colors.inkMuted)
            )
        }
    }

    private func axisAngleRadians(index: Int, count: Int) -> Double {
        let step = (2.0 * Double.pi) / Double(max(1, count))
        return -Double.pi * 0.5 + Double(index) * step
    }

    private var radarLegendAndQuickJumpRow: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(spacing: theme.layout.spacingMD) {
                legendDot(color: theme.colors.semanticEmerald, title: "Mastered Ratio")
                legendDot(color: theme.colors.accentCyan, title: "Mean Clarity")
            }

            let columns = Array(repeating: GridItem(.flexible(), spacing: 8.0), count: 2)
            LazyVGrid(columns: columns, spacing: 8.0) {
                ForEach(items) { item in
                    Button {
                        onOpenLesson(item.recommendedLessonID)
                    } label: {
                        HStack {
                            Text(item.shortAxisLabel)
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary, clampDynamicType: true)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Spacer()
                            Text("\(item.masteredLessons)/\(item.totalLessons)")
                                .apsisTextStyle(.badgeCounter, color: item.masteredLessons == item.totalLessons ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable, clampDynamicType: true)
                        }
                        .padding(.horizontal, 10.0)
                        .frame(minHeight: 36.0)
                        .background {
                            RoundedRectangle(cornerRadius: theme.layout.radiusMicro + 2.0, style: .continuous)
                                .fill(theme.colors.surfacePrimary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func legendDot(color: Color, title: String) -> some View {
        HStack(spacing: 6.0) {
            Circle()
                .fill(color)
                .frame(width: 8.0, height: 8.0)
            Text(title)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
        }
    }

    // MARK: - 2. 六模块横向遥测对比条

    private var moduleBarsList: some View {
        VStack(spacing: theme.layout.spacingXS) {
            ForEach(items) { item in
                moduleBarRow(item)
            }
        }
    }

    private func moduleBarRow(_ item: ModuleMasteryAnalyticsItem) -> some View {
        VStack(alignment: .leading, spacing: 6.0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8.0) {
                    Text("M0\(item.module.moduleOrder) · \(item.module.title)")
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                    Spacer()
                    barMetricsCluster(item)
                }

                VStack(alignment: .leading, spacing: 3.0) {
                    Text("M0\(item.module.moduleOrder) · \(item.module.title)")
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                    barMetricsCluster(item)
                }
            }

            // 双轨道进度条：上条为掌握课程比例，下条为明晰度均分
            GeometryReader { geo in
                let w = max(10.0, geo.size.width)
                VStack(spacing: 4.0) {
                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(theme.colors.gridReticle.opacity(0.65))
                            .frame(height: 6.0)
                        Capsule(style: .continuous)
                            .fill(theme.colors.semanticEmerald)
                            .frame(width: max(item.masteredLessons > 0 ? 8.0 : 0.0, w * CGFloat(item.masteredFraction)), height: 6.0)
                    }

                    ZStack(alignment: .leading) {
                        Capsule(style: .continuous)
                            .fill(theme.colors.gridReticle.opacity(0.45))
                            .frame(height: 4.0)
                        Capsule(style: .continuous)
                            .fill(theme.colors.accentCyan)
                            .frame(width: max(item.meanClarityScore > 0 ? 8.0 : 0.0, w * CGFloat(item.clarityFraction)), height: 4.0)
                    }
                }
            }
            .frame(height: 14.0)

            HStack {
                Text(item.meanStabilityDays > 0 ? String(format: "Mean S: %.1fd · %d due", item.meanStabilityDays, item.dueRecallCards) : "\(item.dueRecallCards) due cards · \(item.inProgressLessons) active")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                Spacer()
                Button {
                    onOpenLesson(item.recommendedLessonID)
                } label: {
                    Text("Study \(item.recommendedLessonID) →")
                        .font(.system(.caption, design: .default, weight: .semibold))
                        .foregroundStyle(theme.colors.accentCyanReadable)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(theme.layout.spacingSM)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.colors.surfacePrimary)
        }
    }

    private func barMetricsCluster(_ item: ModuleMasteryAnalyticsItem) -> some View {
        HStack(spacing: 8.0) {
            Text("\(item.masteredLessons)/\(item.totalLessons)")
                .apsisTextStyle(.badgeCounter, color: theme.colors.semanticEmeraldReadable, clampDynamicType: true)
            if item.meanClarityScore > 0 {
                Text(String(format: "%.0f%% Clarity", item.meanClarityScore))
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
            }
        }
    }
}
