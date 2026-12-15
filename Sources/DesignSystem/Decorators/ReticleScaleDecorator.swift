import Foundation
import SwiftUI

/// 【职责说明】：指定游标刻度标尺在宿主视图边缘上的绘制方位。
/// 【设计模式】：几何方位策略枚举 (Edge Strategy Enum)。
/// 【设计原则】：遵循单一职责原则 (SRP)，允许不同实验台只绘制所需边沿标尺。
public enum ReticleEdge: String, CaseIterable, Sendable, Hashable, Codable {

    /// 仅在顶部边沿绘制水平标尺刻度。
    case top

    /// 仅在底部边沿绘制水平标尺刻度（常用于光具座毫米导轨）。
    case bottom

    /// 仅在左侧边沿绘制垂直标尺刻度。
    case leading

    /// 仅在右侧边沿绘制垂直标尺刻度。
    case trailing

    /// 同时在顶部和底部边沿绘制成对水平卡尺刻度。
    case horizontal

    /// 四周全部边沿绘制完整游标标尺边框。
    case all
}

/// 【职责说明】：配置游标刻度的数学量程、主刻度数量、细分格数、物理单位与刻度线长度。
/// 【设计模式】：不可变配置规范对象 (Specification Value Object)。
/// 【设计原则】：遵循开闭原则 (OCP) 与确定性原则，将物理标尺与图形渲染彻底解耦。
public struct ReticleScaleConfiguration: Sendable, Equatable {

    /// 标尺对应的物理量程范围（例如 `0.0...360.0` 或 `-100.0...100.0`）。
    public let range: ClosedRange<Double>

    /// 主刻度的分格数量（包含两端端点产生 `majorDivisions + 1` 条主刻线）。
    public let majorDivisions: Int

    /// 每个主格内部细分的小刻度数量（游标子格数）。
    public let minorSubdivisions: Int

    /// 单位后缀（例如 `"mm"`、`"°"`、`"m/s"`）。
    public let unitLabel: String

    /// 刻度线绘制边沿方位。
    public let edge: ReticleEdge

    /// 是否在主要边沿两端显示起始与终止数字刻度标注。
    public let showsBoundaryLabels: Bool

    /// 主刻度线的长度（单位：pt）。
    public let majorTickLength: CGFloat

    /// 中心零点是否突出显示（如双向速度推力表）。
    public let emphasizesZeroMark: Bool

    /// 构造精密游标标尺配置。
    ///
    /// - 【业务意图】：将光学毫米尺、角度分度环或增量推力刻度参数化，便于在不同实验台复用。
    /// - 【边界条件】：`majorDivisions` 钳位在 [2, 24]，`minorSubdivisions` 钳位在 [1, 10]，`majorTickLength` 最小 5pt。
    /// - 【副作用说明】：无副作用。
    public init(
        range: ClosedRange<Double> = 0.0...100.0,
        majorDivisions: Int = 10,
        minorSubdivisions: Int = 5,
        unitLabel: String = "",
        edge: ReticleEdge = .bottom,
        showsBoundaryLabels: Bool = true,
        majorTickLength: CGFloat = 9.0,
        emphasizesZeroMark: Bool = false
    ) {
        self.range = range
        self.majorDivisions = min(max(majorDivisions, 2), 24)
        self.minorSubdivisions = min(max(minorSubdivisions, 1), 10)
        self.unitLabel = unitLabel
        self.edge = edge
        self.showsBoundaryLabels = showsBoundaryLabels
        self.majorTickLength = max(majorTickLength, 5.0)
        self.emphasizesZeroMark = emphasizesZeroMark
    }

    /// 光学长台标准毫米标尺预设（0 ~ 300 mm）。
    public static let opticalMillimeterBench = ReticleScaleConfiguration(
        range: 0.0...300.0,
        majorDivisions: 12,
        minorSubdivisions: 5,
        unitLabel: "mm",
        edge: .bottom,
        showsBoundaryLabels: true,
        majorTickLength: 10.0,
        emphasizesZeroMark: false
    )

    /// 双向速度增量游标卡尺预设（-100 ~ +100）。
    public static let symmetricDeltaV = ReticleScaleConfiguration(
        range: -100.0...100.0,
        majorDivisions: 8,
        minorSubdivisions: 5,
        unitLabel: "m/s",
        edge: .bottom,
        showsBoundaryLabels: true,
        majorTickLength: 9.0,
        emphasizesZeroMark: true
    )
}

/// 【职责说明】：在任意实验台、光具座轨道或滑块容器边沿渲染毫米级或角度级精密游标刻度尺的修饰器。
/// 【设计模式】：装饰器模式 (Decorator Pattern via SwiftUI `ViewModifier`)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，刻度尺渲染与业务控件逻辑完全正交。
public struct ReticleScaleDecorator: ViewModifier {

    @Environment(\.apsisTheme) private var theme

    private let configuration: ReticleScaleConfiguration
    private let edgeInset: CGFloat

    /// 创建游标刻度线装饰器。
    ///
    /// - 【业务意图】：为物理工作台及微调控件提供精确量化空间参考，强化仪器可测度感。
    /// - 【边界条件】：`edgeInset` 用于防止刻度线落入宿主容器圆角弧度区域内，最小 8pt。
    /// - 【副作用说明】：无副作用。
    public init(
        configuration: ReticleScaleConfiguration,
        edgeInset: CGFloat = 14.0
    ) {
        self.configuration = configuration
        self.edgeInset = max(edgeInset, 8.0)
    }

    /// 在目标视图边沿绘制游标刻线并可选附带左右边界量化标签。
    ///
    /// - 【业务意图】：通过高精度 `Canvas` 线条与等宽小数数字营造真实测绘标尺视觉效果。
    /// - 【边界条件】：禁用点击测试 `.allowsHitTesting(false)` 以确保不阻挡宿主手势。
    /// - 【副作用说明】：无副作用。
    public func body(content: Content) -> some View {
        content
            .overlay {
                ZStack {
                    Canvas(rendersAsynchronously: false) { context, size in
                        drawRulerTicks(in: &context, size: size)
                    }

                    if configuration.showsBoundaryLabels {
                        boundaryAnnotations
                    }
                }
                .allowsHitTesting(false)
            }
    }

    private func drawRulerTicks(in context: inout GraphicsContext, size: CGSize) {
        let minorColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.72 : 0.9)
        let majorColor = theme.colors.inkMuted.opacity(theme.isDark ? 0.65 : 0.75)
        let zeroColor = theme.colors.accentGold.opacity(0.88)

        let totalSubticks = configuration.majorDivisions * configuration.minorSubdivisions
        guard totalSubticks > 0 else { return }

        let drawsTop = configuration.edge == .top || configuration.edge == .horizontal || configuration.edge == .all
        let drawsBottom = configuration.edge == .bottom || configuration.edge == .horizontal || configuration.edge == .all
        let drawsLeading = configuration.edge == .leading || configuration.edge == .all
        let drawsTrailing = configuration.edge == .trailing || configuration.edge == .all

        if (drawsTop || drawsBottom) && size.width > edgeInset * 2.0 + 20.0 {
            let span = size.width - edgeInset * 2.0
            for index in 0...totalSubticks {
                let t = CGFloat(index) / CGFloat(totalSubticks)
                let x = edgeInset + span * t
                let isMajor = index % configuration.minorSubdivisions == 0
                let isMidZero = configuration.emphasizesZeroMark && isZeroTick(fraction: Double(t))
                let tickLen = isMidZero
                    ? configuration.majorTickLength * 1.35
                    : (isMajor ? configuration.majorTickLength : configuration.majorTickLength * 0.5)
                let color = isMidZero ? zeroColor : (isMajor ? majorColor : minorColor)
                let width: CGFloat = isMidZero ? 1.5 : (isMajor ? 1.0 : 0.65)

                if drawsTop {
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: 0.0))
                    p.addLine(to: CGPoint(x: x, y: tickLen))
                    context.stroke(p, with: .color(color), lineWidth: width)
                }
                if drawsBottom {
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: size.height))
                    p.addLine(to: CGPoint(x: x, y: size.height - tickLen))
                    context.stroke(p, with: .color(color), lineWidth: width)
                }
            }
        }

        if (drawsLeading || drawsTrailing) && size.height > edgeInset * 2.0 + 20.0 {
            let span = size.height - edgeInset * 2.0
            for index in 0...totalSubticks {
                let t = CGFloat(index) / CGFloat(totalSubticks)
                let y = edgeInset + span * t
                let isMajor = index % configuration.minorSubdivisions == 0
                let isMidZero = configuration.emphasizesZeroMark && isZeroTick(fraction: Double(t))
                let tickLen = isMidZero
                    ? configuration.majorTickLength * 1.35
                    : (isMajor ? configuration.majorTickLength : configuration.majorTickLength * 0.5)
                let color = isMidZero ? zeroColor : (isMajor ? majorColor : minorColor)
                let width: CGFloat = isMidZero ? 1.5 : (isMajor ? 1.0 : 0.65)

                if drawsLeading {
                    var p = Path()
                    p.move(to: CGPoint(x: 0.0, y: y))
                    p.addLine(to: CGPoint(x: tickLen, y: y))
                    context.stroke(p, with: .color(color), lineWidth: width)
                }
                if drawsTrailing {
                    var p = Path()
                    p.move(to: CGPoint(x: size.width, y: y))
                    p.addLine(to: CGPoint(x: size.width - tickLen, y: y))
                    context.stroke(p, with: .color(color), lineWidth: width)
                }
            }
        }
    }

    @ViewBuilder
    private var boundaryAnnotations: some View {
        let lowLabel = formatTickBound(configuration.range.lowerBound)
        let highLabel = formatTickBound(configuration.range.upperBound)
        let unitSuffix = configuration.unitLabel.isEmpty ? "" : " \(configuration.unitLabel)"

        switch configuration.edge {
        case .top:
            VStack {
                HStack {
                    Text(lowLabel)
                    Spacer()
                    Text("\(highLabel)\(unitSuffix)")
                }
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                .padding(.horizontal, edgeInset)
                .padding(.top, configuration.majorTickLength + 2.0)
                Spacer()
            }
        case .bottom, .horizontal, .all:
            VStack {
                Spacer()
                HStack {
                    Text(lowLabel)
                    Spacer()
                    if configuration.emphasizesZeroMark && configuration.range.contains(0.0) {
                        Text("0")
                            .foregroundStyle(theme.colors.accentGoldReadable)
                        Spacer()
                    }
                    Text("\(highLabel)\(unitSuffix)")
                }
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                .padding(.horizontal, edgeInset)
                .padding(.bottom, configuration.majorTickLength + 2.0)
            }
        case .leading, .trailing:
            EmptyView()
        }
    }

    private func isZeroTick(fraction: Double) -> Bool {
        let lower = configuration.range.lowerBound
        let upper = configuration.range.upperBound
        let span = upper - lower
        guard span > 0.0 else { return false }
        let zeroFraction = (0.0 - lower) / span
        return abs(fraction - zeroFraction) < 0.012
    }

    private func formatTickBound(_ value: Double) -> String {
        if abs(value.rounded() - value) < 0.001 {
            return String(Int(value.rounded()))
        }
        return String(format: "%.1f", value)
    }
}

/// 【职责说明】：为 SwiftUI `View` 提供精密游标标尺边沿修饰快捷扩展。
/// 【设计模式】：流式装饰器入口 (Fluent Decorator Extension)。
/// 【设计原则】：遵循开闭原则 (OCP)。
public extension View {

    /// 为指定容器边沿附加毫米或角度游标刻度标尺。
    ///
    /// - 【业务意图】：方便在光具座、轨道实验台与定制输入组件上叠加精密标尺。
    /// - 【边界条件】：默认使用 `edgeInset = 14pt` 避让圆角边框。
    /// - 【副作用说明】：无副作用。
    func apsisReticleScale(
        _ configuration: ReticleScaleConfiguration,
        edgeInset: CGFloat = 14.0
    ) -> some View {
        modifier(ReticleScaleDecorator(configuration: configuration, edgeInset: edgeInset))
    }

    /// 使用常用参数快速附加边沿游标刻度标尺。
    ///
    /// - 【业务意图】：降低常见标尺定制调用的参数样板。
    /// - 【边界条件】：`majorDivisions` 与 `minorSubdivisions` 遵循配置结构体安全钳位。
    /// - 【副作用说明】：无副作用。
    func apsisReticleScale(
        edge: ReticleEdge = .bottom,
        range: ClosedRange<Double> = 0.0...100.0,
        unitLabel: String = "",
        majorDivisions: Int = 10,
        emphasizesZeroMark: Bool = false
    ) -> some View {
        modifier(
            ReticleScaleDecorator(
                configuration: ReticleScaleConfiguration(
                    range: range,
                    majorDivisions: majorDivisions,
                    minorSubdivisions: 5,
                    unitLabel: unitLabel,
                    edge: edge,
                    showsBoundaryLabels: true,
                    emphasizesZeroMark: emphasizesZeroMark
                )
            )
        )
    }
}
