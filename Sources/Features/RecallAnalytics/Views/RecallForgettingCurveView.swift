import Foundation
import SwiftUI

/// 【职责说明】：使用纯 SwiftUI `Canvas` 实时绘制 FSRS v4.5 幂律遗忘曲线 $R(t, S) = (1 + \frac{19}{81}\frac{t}{S})^{-0.5}$，对比当前卡片点击四档评分后的 7/14/30/90 天记忆保留轨迹。
/// 【设计模式】：数值仿真曲线绘制视图（FSRS Retention Curve Canvas）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)（通过门面注入的幂律计算闭包解耦底层 `FSRSSchedulerEngine` 常量）与双主题对比度规范。
public struct RecallForgettingCurveView: View {
    @Environment(\.apsisTheme) private var theme

    /// 【职责说明】：定义记忆保留率曲线可切换的水平时间视窗尺度（天）。
    /// 【设计模式】：视窗跨度策略枚举（Horizon Window Enum）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum HorizonWindow: Int, CaseIterable, Sendable, Hashable, Identifiable {
        /// 一周记忆走势（7 天）。
        case week = 7
        /// 两周记忆走势（14 天）。
        case fortnight = 14
        /// 单月记忆走势（30 天）。
        case month = 30
        /// 季度长程稳定性对比（90 天）。
        case quarter = 90

        /// 唯一标识。
        public var id: Int { rawValue }

        /// 短英文视窗标题。
        public var displayTitle: String {
            "\(rawValue)d"
        }
    }

    private let activeCard: RecallCardPresentation?
    private let deckMeanStabilityDays: Double
    private let retrievabilityAtElapsedDays: (Double, Double) -> Double
    private let formatIntervalDays: (Double) -> String

    @State private var selectedHorizon: HorizonWindow = .month

    /// 【业务意图】：构建 FSRS v4.5 幂律遗忘衰减曲线分析面板。
    /// 【边界条件】：若当前队列无激活卡，自动以卡组平均稳定性绘制全库基准保持率曲线；保持率计算与间隔格式化统一委托外部注入的纯闭包，绝不出现空图或直接门面/引擎耦合。
    /// 【副作用说明】：纯视图展示与局部时间窗口切换。
    public init(
        activeCard: RecallCardPresentation?,
        deckMeanStabilityDays: Double,
        retrievabilityAtElapsedDays: @escaping (Double, Double) -> Double,
        formatIntervalDays: @escaping (Double) -> String
    ) {
        self.activeCard = activeCard
        self.deckMeanStabilityDays = max(0.25, deckMeanStabilityDays)
        self.retrievabilityAtElapsedDays = retrievabilityAtElapsedDays
        self.formatIntervalDays = formatIntervalDays
    }

    /// 渲染视窗切换器、四档评分支线预测 `Canvas` 曲线及 90% 保留门槛说明。
    ///
    /// - 【业务意图】：把“为什么点 Easy 会排期到 14 天后、点 Again 仅隔十几分钟”通过精确幂律数学曲线呈现给学习者。
    /// - 【边界条件】：对数或大间隔日期自动钳制，保证图线在 90 天视窗内保持光滑。
    /// - 【副作用说明】：无。
    public var body: some View {
        let horizonOptions = HorizonWindow.allCases.map { window in
            PrecisionSegmentedOption(
                value: window,
                title: window.displayTitle,
                accessibilityIdentifier: "apsis.recall.forgettingHorizon.\(window.rawValue)"
            )
        }

        let curves = buildProjectedCurves()

        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                headerCluster
                PrecisionSegmentedControl(
                    options: horizonOptions,
                    selection: $selectedHorizon,
                    accentTone: .cyan,
                    accessibilityTitle: "Forgetting Curve Horizon"
                )
            }

            forgettingCurveCanvas(curves: curves)
                .frame(height: 210.0)
                .clipShape(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }

            legendGrid(curves: curves)

            formulaFootnote
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.recall.forgettingCurveCard")
    }

    private var headerCluster: some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("FSRS v4.5 POWER-LAW DECAY")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable)
            Text(activeCard != nil ? "Projected Grade Trajectories (\(activeCard?.card.lessonID ?? ""))" : "Deck Baseline Retention Horizon")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
        }
    }

    private func forgettingCurveCanvas(curves: [ProjectedGradeCurve]) -> some View {
        let horizonDays = Double(selectedHorizon.rawValue)

        return Canvas(rendersAsynchronously: false) { context, size in
            let plotRect = Self.plotBounds(in: size)
            guard plotRect.width > 24.0, plotRect.height > 24.0 else { return }

            drawGridAxes(in: &context, plotRect: plotRect, horizonDays: horizonDays)

            // 90% 目标保留率水平参考线（FSRS 调度核心触发阈值）
            let y90 = plotRect.maxY - CGFloat(0.90) * plotRect.height
            var thresholdLine = Path()
            thresholdLine.move(to: CGPoint(x: plotRect.minX, y: y90))
            thresholdLine.addLine(to: CGPoint(x: plotRect.maxX, y: y90))
            context.stroke(
                thresholdLine,
                with: .color(theme.colors.accentGold.opacity(0.88)),
                style: StrokeStyle(lineWidth: 1.3, dash: [5.0, 4.0])
            )

            let thresholdTag = Text("90% Target Retention")
                .font(.system(size: 9.0, weight: .semibold, design: .monospaced))
                .foregroundStyle(theme.colors.accentGoldReadable)
            context.draw(thresholdTag, at: CGPoint(x: plotRect.maxX - 4.0, y: y90 - 9.0), anchor: .trailing)

            let sampleSteps = 56
            for curve in curves {
                var path = Path()
                for step in 0...sampleSteps {
                    let tDays = horizonDays * (Double(step) / Double(sampleSteps))
                    let r = min(1.0, max(0.0, retrievabilityAtElapsedDays(curve.stabilityDays, tDays)))
                    let x = plotRect.minX + CGFloat(tDays / horizonDays) * plotRect.width
                    let y = plotRect.maxY - CGFloat(r) * plotRect.height
                    let pt = CGPoint(x: x, y: y)
                    if step == 0 {
                        path.move(to: pt)
                    } else {
                        path.addLine(to: pt)
                    }
                }
                context.stroke(
                    path,
                    with: .color(curve.color),
                    style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                )

                // 若 90% 触发点落在当前视窗内，标注圆点
                let crossingDays = curve.stabilityDays
                if crossingDays <= horizonDays {
                    let cx = plotRect.minX + CGFloat(crossingDays / horizonDays) * plotRect.width
                    let dotRect = CGRect(x: cx - 3.5, y: y90 - 3.5, width: 7.0, height: 7.0)
                    context.fill(Path(ellipseIn: dotRect), with: .color(curve.color))
                    context.stroke(Path(ellipseIn: dotRect), with: .color(theme.colors.onAccentInk), lineWidth: 1.0)
                }
            }
        }
        .background(theme.isDark ? theme.colors.canvasVoid : theme.colors.surfacePrimary.opacity(0.65))
    }

    private func drawGridAxes(
        in context: inout GraphicsContext,
        plotRect: CGRect,
        horizonDays: Double
    ) {
        let gridColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.55 : 0.85)
        var grid = Path()

        for pctStep in [0.0, 0.25, 0.50, 0.75, 1.0] {
            let y = plotRect.maxY - CGFloat(pctStep) * plotRect.height
            grid.move(to: CGPoint(x: plotRect.minX, y: y))
            grid.addLine(to: CGPoint(x: plotRect.maxX, y: y))

            let label = Text("\(Int((pctStep * 100.0).rounded()))%")
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.colors.inkMuted)
            context.draw(label, at: CGPoint(x: plotRect.minX - 5.0, y: y), anchor: .trailing)
        }

        let daySteps = 4
        for idx in 0...daySteps {
            let frac = Double(idx) / Double(daySteps)
            let x = plotRect.minX + CGFloat(frac) * plotRect.width
            grid.move(to: CGPoint(x: x, y: plotRect.minY))
            grid.addLine(to: CGPoint(x: x, y: plotRect.maxY))

            let dayNumber = Int((horizonDays * frac).rounded())
            let label = Text("\(dayNumber)d")
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.colors.inkMuted)
            context.draw(label, at: CGPoint(x: x, y: plotRect.maxY + 10.0), anchor: .center)
        }

        context.stroke(grid, with: .color(gridColor), lineWidth: 0.7)
    }

    private func legendGrid(curves: [ProjectedGradeCurve]) -> some View {
        let columns = curves.count <= 1
            ? [GridItem(.flexible())]
            : Array(repeating: GridItem(.flexible(), spacing: 8.0), count: 2)
        return LazyVGrid(columns: columns, spacing: 6.0) {
            ForEach(curves) { curve in
                HStack(spacing: 6.0) {
                    Circle()
                        .fill(curve.color)
                        .frame(width: 8.0, height: 8.0)
                    Text(curve.title)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary, clampDynamicType: true)
                    Spacer()
                    Text(curve.intervalLabel)
                        .apsisTextStyle(.badgeCounter, color: curve.readableColor, clampDynamicType: true)
                }
                .padding(.horizontal, 9.0)
                .padding(.vertical, 5.0)
                .background {
                    RoundedRectangle(cornerRadius: theme.layout.radiusMicro + 2.0, style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                }
            }
        }
    }

    private var formulaFootnote: some View {
        HStack(spacing: 6.0) {
            Text("MODEL")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
            Text("R(t, S) = (1 + 19/81 · t/S)^(-0.5)")
                .apsisTextStyle(.equationFormula, color: theme.colors.accentCyanReadable, clampDynamicType: true)
        }
    }

    // MARK: - 曲线模型计算辅助

    /// 【职责说明】：描述单条 FSRS 评分投影曲线的颜色、标题、稳定性及标签文本。
    /// 【设计模式】：视图绘图内部 DTO。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct ProjectedGradeCurve: Identifiable {
        let id: String
        let title: String
        let intervalLabel: String
        let stabilityDays: Double
        let color: Color
        let readableColor: Color
    }

    private func buildProjectedCurves() -> [ProjectedGradeCurve] {
        guard let activeCard else {
            return [
                ProjectedGradeCurve(
                    id: "baseline",
                    title: "Deck Mean S",
                    intervalLabel: formatIntervalDays(deckMeanStabilityDays),
                    stabilityDays: deckMeanStabilityDays,
                    color: theme.colors.accentCyan,
                    readableColor: theme.colors.accentCyanReadable
                )
            ]
        }

        return RecallGrade.allCases.map { grade in
            let intervalDays = max(0.01, activeCard.previewIntervalsByGrade[grade] ?? 0.5)
            let label = activeCard.previewLabelsByGrade[grade]
                ?? formatIntervalDays(intervalDays)
            let tone = toneForGrade(grade)
            let pair = tone.colorPair(in: theme)
            return ProjectedGradeCurve(
                id: grade.rawValue,
                title: grade.displayLabel,
                intervalLabel: label,
                stabilityDays: intervalDays,
                color: pair.vivid,
                readableColor: pair.readable
            )
        }
    }

    private func toneForGrade(_ grade: RecallGrade) -> TelemetryTone {
        switch grade {
        case .again: return .coral
        case .hard: return .gold
        case .good: return .cyan
        case .easy: return .emerald
        }
    }

    private static func plotBounds(in size: CGSize) -> CGRect {
        let left: CGFloat = 34.0
        let right: CGFloat = 12.0
        let top: CGFloat = 14.0
        let bottom: CGFloat = 22.0
        return CGRect(
            x: left,
            y: top,
            width: max(20.0, size.width - left - right),
            height: max(20.0, size.height - top - bottom)
        )
    }
}
