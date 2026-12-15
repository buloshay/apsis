import Foundation
import SwiftUI

/// 【职责说明】：定义清晰度圆环仪表盘的尺寸与呈现规格，适配列表徽章、检视面板和评分主卡片场景。
/// 【设计模式】：策略尺寸枚举 (Gauge Size Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP)，避免在调用侧重复计算描边线宽与内径比例。
public enum ClarityRingStyle: Sendable, Equatable {

    /// 紧凑型仪表环（默认 68pt，适合列表项及顶部摘要条）。
    case compact(diameter: CGFloat = 68.0)

    /// 标准型仪表环（116pt，适合费曼诊断卡片与检视侧栏）。
    case standard

    /// 英雄型仪表环（158pt，适合阶段完成结算与深度分析台）。
    case hero

    /// 当前样式对应的外框直径（pt）。
    public var diameter: CGFloat {
        switch self {
        case .compact(let customDiameter):
            return max(customDiameter, 54.0)
        case .standard:
            return 116.0
        case .hero:
            return 158.0
        }
    }

    /// 弧线描边宽度（pt）。
    public var strokeWidth: CGFloat {
        switch self {
        case .compact(let customDiameter):
            return customDiameter <= 62.0 ? 5.0 : 6.0
        case .standard:
            return 9.5
        case .hero:
            return 12.5
        }
    }

    /// 是否显示外围刻度刻痕与定性等级短标签。
    public var showsQualitativeFooter: Bool {
        switch self {
        case .compact:
            return false
        case .standard, .hero:
            return true
        }
    }
}

/// 【职责说明】：自定义矢量圆弧清晰度仪表盘，支持角度扫掠动画、外环刻度、端点光点和符合 WCAG 对比度色阶的分值读数。
/// 【设计模式】：展示叶子组件模式 (Presentational Gauge Component)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与无障碍兼容原则，自动适配暗夜冷光、白昼印刷弧线及系统动态减弱设置。
public struct ClarityRingGauge: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var scaledBodyReference: CGFloat = 17.0

    private var dynamicScaleFactor: CGFloat {
        min(1.32, max(0.85, scaledBodyReference / 17.0))
    }

    private let normalizedScore: Double
    private let title: String
    private let deltaPoints: Int?
    private let style: ClarityRingStyle
    private let qualitativeLabel: String?

    /// 构造清晰度评分矢量圆弧仪表盘。
    ///
    /// - 【业务意图】：将费曼明晰度得分、轨道拟合准确度或记忆保持率可视化为精密环形仪表读数。
    /// - 【边界条件】：`score` 支持 0.0~1.0 归一化输入；超出范围或非有限浮点会被安全钳位；可选 `qualitativeLabel` 允许覆盖默认阶梯短签（如 Recall 节奏状态）。
    /// - 【副作用说明】：无副作用。
    public init(
        score: Double,
        title: String = "CLARITY",
        deltaPoints: Int? = nil,
        style: ClarityRingStyle = .standard,
        qualitativeLabel: String? = nil
    ) {
        self.normalizedScore = min(max(score.isFinite ? score : 0.0, 0.0), 1.0)
        self.title = title
        self.deltaPoints = deltaPoints
        self.style = style
        self.qualitativeLabel = qualitativeLabel
    }

    /// 渲染矢量弧形轨道、活跃进度扫掠弧线、光斑端点及中心等宽百分比读数。
    ///
    /// - 【业务意图】：确保得分在低/中/高分段（<45% 珊瑚红、45~69% 黄金、>=70% 翡翠绿）保持清晰语义与可读对比度。
    /// - 【边界条件】：当 `accessibilityReduceMotion` 启用时禁用数值插值动画以符合用户无障碍偏好。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let percentage = Int((normalizedScore * 100.0).rounded())
        let arcColor = theme.colors.clarityColor(for: normalizedScore, readable: false)
        let textColor = theme.colors.clarityColor(for: normalizedScore, readable: true)
        let boxSize = style.diameter * dynamicScaleFactor

        let innerSafeWidth = max(
            24.0,
            (boxSize - style.strokeWidth * 2.0 - (style.showsQualitativeFooter ? 16.0 : 8.0)) * 0.78
        )
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)

        ZStack {
            Canvas(rendersAsynchronously: false) { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let outerTickClearance: CGFloat = style.showsQualitativeFooter ? 6.5 : 0.0
                let ringRadius = style.showsQualitativeFooter
                    ? (min(size.width, size.height) * 0.5) - style.strokeWidth * 0.5 - outerTickClearance
                    : (min(size.width, size.height) - style.strokeWidth) * 0.46
                let startDeg = 135.0
                let sweepSpan = 270.0
                let activeEndDeg = startDeg + sweepSpan * normalizedScore

                if style.showsQualitativeFooter {
                    drawCalibrationTicks(
                        in: &context,
                        center: center,
                        outerRadius: ringRadius + style.strokeWidth * 0.5 + 1.5,
                        startDegrees: startDeg,
                        totalDegrees: sweepSpan
                    )
                }

                // 背景轨道圆弧
                var trackArc = Path()
                trackArc.addArc(
                    center: center,
                    radius: ringRadius,
                    startAngle: .degrees(startDeg),
                    endAngle: .degrees(startDeg + sweepSpan),
                    clockwise: false
                )
                context.stroke(
                    trackArc,
                    with: .color(theme.colors.gridReticle.opacity(theme.isDark ? 0.65 : 0.85)),
                    style: StrokeStyle(lineWidth: style.strokeWidth, lineCap: .round)
                )

                // 活跃评分圆弧
                if normalizedScore > 0.005 {
                    var valueArc = Path()
                    valueArc.addArc(
                        center: center,
                        radius: ringRadius,
                        startAngle: .degrees(startDeg),
                        endAngle: .degrees(activeEndDeg),
                        clockwise: false
                    )
                    context.stroke(
                        valueArc,
                        with: .color(arcColor),
                        style: StrokeStyle(lineWidth: style.strokeWidth, lineCap: .round)
                    )

                    // 弧线终点宝石光斑
                    let endRad = activeEndDeg * (.pi / 180.0)
                    let tip = CGPoint(
                        x: center.x + CGFloat(cos(endRad)) * ringRadius,
                        y: center.y + CGFloat(sin(endRad)) * ringRadius
                    )
                    let haloSize = style.strokeWidth * 1.9
                    let haloRect = CGRect(
                        x: tip.x - haloSize * 0.5,
                        y: tip.y - haloSize * 0.5,
                        width: haloSize,
                        height: haloSize
                    )
                    context.fill(
                        Path(ellipseIn: haloRect),
                        with: .color(arcColor.opacity(theme.isDark ? 0.36 : 0.24))
                    )

                    let coreSize = style.strokeWidth * 0.72
                    let coreRect = CGRect(
                        x: tip.x - coreSize * 0.5,
                        y: tip.y - coreSize * 0.5,
                        width: coreSize,
                        height: coreSize
                    )
                    context.fill(
                        Path(ellipseIn: coreRect),
                        with: .color(theme.colors.onAccentInk)
                    )
                }
            }
            .frame(width: boxSize, height: boxSize)
            .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.82), value: normalizedScore)

            // 中心数值与标题叠层
            VStack(spacing: style.showsQualitativeFooter ? 3.0 : 1.0) {
                Text("\(percentage)%")
                    .font(scoreFont)
                    .monospacedDigit()
                    .foregroundStyle(textColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .allowsTightening(true)
                    .contentTransition(reduceMotion ? .identity : .numericText(value: Double(percentage)))

                if !trimmedTitle.isEmpty {
                    Text(trimmedTitle.uppercased())
                        .font(.system(
                            size: (style.diameter <= 64.0 ? 7.0 : (style.diameter <= 80.0 ? 7.5 : 9.5)) * dynamicScaleFactor,
                            weight: .semibold,
                            design: .monospaced
                        ))
                        .tracking(style.diameter <= 80.0 ? 0.2 : 0.65)
                        .foregroundStyle(theme.colors.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                        .allowsTightening(true)
                }

                if style.showsQualitativeFooter {
                    qualitativeBandTag(score: normalizedScore, readableColor: textColor)
                }
            }
            .dynamicTypeSize(.xSmall ... .accessibility1)
            .frame(maxWidth: innerSafeWidth)
            .offset(y: style.showsQualitativeFooter ? 0.0 : -1.0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(trimmedTitle.isEmpty ? "Clarity Score" : trimmedTitle)
        .accessibilityValue(accessibilitySummary(percentage: percentage))
    }

    @ViewBuilder
    private func qualitativeBandTag(score: Double, readableColor: Color) -> some View {
        if let deltaPoints, deltaPoints != 0 {
            let prefix = deltaPoints > 0 ? "+" : ""
            Text("\(prefix)\(deltaPoints)%")
                .apsisTextStyle(.badgeCounter, color: readableColor, clampDynamicType: true)
                .lineLimit(1)
                .minimumScaleFactor(0.60)
                .allowsTightening(true)
                .padding(.horizontal, 7.0)
                .padding(.vertical, 2.0)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                }
        } else {
            Text(qualitativeTierText(for: score))
                .font(.system(size: 10.5 * dynamicScaleFactor, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.colors.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .allowsTightening(true)
        }
    }

    private func drawCalibrationTicks(
        in context: inout GraphicsContext,
        center: CGPoint,
        outerRadius: CGFloat,
        startDegrees: Double,
        totalDegrees: Double
    ) {
        let subdivisions = style.showsQualitativeFooter ? 24 : 12
        for idx in 0...subdivisions {
            let frac = Double(idx) / Double(subdivisions)
            let deg = startDegrees + frac * totalDegrees
            let rad = deg * (.pi / 180.0)
            let isMajor = idx % (style.showsQualitativeFooter ? 6 : 3) == 0
            let len: CGFloat = isMajor ? 5.0 : 2.5

            var tick = Path()
            tick.move(
                to: CGPoint(
                    x: center.x + CGFloat(cos(rad)) * outerRadius,
                    y: center.y + CGFloat(sin(rad)) * outerRadius
                )
            )
            tick.addLine(
                to: CGPoint(
                    x: center.x + CGFloat(cos(rad)) * (outerRadius + len),
                    y: center.y + CGFloat(sin(rad)) * (outerRadius + len)
                )
            )
            context.stroke(
                tick,
                with: .color(isMajor ? theme.colors.inkMuted : theme.colors.gridReticle),
                lineWidth: isMajor ? 1.1 : 0.7
            )
        }
    }

    private var scoreFont: Font {
        switch style {
        case .compact(let customDiameter):
            let base: CGFloat = customDiameter <= 78.0 ? 14.5 : 16.0
            return .system(size: base * dynamicScaleFactor, weight: .bold, design: .monospaced)
        case .standard:
            return .system(size: 26.0 * dynamicScaleFactor, weight: .bold, design: .monospaced)
        case .hero:
            return .system(size: 36.0 * dynamicScaleFactor, weight: .bold, design: .monospaced)
        }
    }

    private func qualitativeTierText(for score: Double) -> String {
        if let qualitativeLabel, !qualitativeLabel.isEmpty {
            return qualitativeLabel
        }
        if score < 0.45 {
            return "Drafting"
        } else if score < 0.70 {
            return "Refining"
        } else if score < 0.85 {
            return "Clear"
        } else {
            return "Mastered"
        }
    }

    private func accessibilitySummary(percentage: Int) -> String {
        let tier = qualitativeTierText(for: normalizedScore)
        if let deltaPoints, deltaPoints != 0 {
            let sign = deltaPoints > 0 ? "plus " : "minus "
            return "\(percentage) percent, \(tier), \(sign)\(abs(deltaPoints)) percent change"
        }
        return "\(percentage) percent, \(tier)"
    }
}
