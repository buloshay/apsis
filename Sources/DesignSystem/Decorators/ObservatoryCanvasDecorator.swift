import Foundation
import SwiftUI

/// 【职责说明】：定义背景观测台画布的视觉制图样式，区分深空星野、极坐标轨道环、光学基准台与档案草图网格。
/// 【设计模式】：策略样式标识 (Style Strategy Key)。
/// 【设计原则】：遵循开闭原则 (OCP)，通过风格枚举切换矢量底图层次而不改变上层业务视图结构。
public enum ObservatoryCanvasStyle: String, CaseIterable, Sendable, Hashable, Codable {

    /// 深空星野底图：渲染多星等恒星点阵与天顶大气暗角，适合天球坐标实验室。
    case celestialNight

    /// 极坐标轨道仪底图：同心参考环、四象限经纬十字线与稀疏远景星点，适合开普勒轨道沙盒。
    case orbitalPolar

    /// 光具座基准台底图：笛卡尔毫米点阵、主光轴准线与边缘刻痕，适合斯涅耳折射与色散实验。
    case opticalBench

    /// 档案手稿底图：极轻纹理与细微坐标十字星，适合费曼讲解台与回忆复习统计页。
    case archivalDraft
}

/// 【职责说明】：配置背景画布网格密度、确定性伪随机星点数量、径向环数量及暗角强度。
/// 【设计模式】：不可变配置对象 (Configuration Value Object)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与确定性原则，采用固定种子生成星点坐标，彻底避免视图重绘闪烁。
public struct ObservatoryGridConfiguration: Sendable, Equatable {

    /// 笛卡尔点阵或毫米刻度间距（单位：pt）。
    public let gridPitch: CGFloat

    /// 背景星野中的确定性恒星数量（仅星野与极坐标样式绘制）。
    public let starCount: Int

    /// 极坐标轨道背景中的同心参考圆环数量。
    public let polarRingCount: Int

    /// 是否绘制中心主交叉十字准星。
    public let showsCrosshairs: Bool

    /// 四周天顶渐变暗角强度（0.0 ~ 1.0）。
    public let vignetteStrength: Double

    /// 确定性线性同余伪随机种子，保证每帧像素稳定一致。
    public let seed: UInt64

    /// 构造观测台背景网格与星场配置。
    ///
    /// - 【业务意图】：允许各实验室按需调节背景参考线存在感，在信息可读性与天文硬件仪式感间取得平衡。
    /// - 【边界条件】：`gridPitch` 最小 16pt，`starCount` 钳位至 [0, 260]，`polarRingCount` 钳位至 [1, 8]。
    /// - 【副作用说明】：无副作用。
    public init(
        gridPitch: CGFloat = 32.0,
        starCount: Int = 96,
        polarRingCount: Int = 4,
        showsCrosshairs: Bool = true,
        vignetteStrength: Double = 0.65,
        seed: UInt64 = 0x5A17_9C3B_4021_8D1F
    ) {
        self.gridPitch = max(gridPitch, 16.0)
        self.starCount = min(max(starCount, 0), 260)
        self.polarRingCount = min(max(polarRingCount, 1), 8)
        self.showsCrosshairs = showsCrosshairs
        self.vignetteStrength = min(max(vignetteStrength, 0.0), 1.0)
        self.seed = seed
    }

    /// 适用于全屏主仿真画布的默认高精度配置。
    public static let standard = ObservatoryGridConfiguration()

    /// 适用于费曼教学卡片与复盘区背景的克制低噪配置。
    public static let quietEditorial = ObservatoryGridConfiguration(
        gridPitch: 36.0,
        starCount: 36,
        polarRingCount: 3,
        showsCrosshairs: false,
        vignetteStrength: 0.35
    )
}

/// 【职责说明】：在任意工作台视图后方绘制适配双主题的星场、光学微刻网与极坐标参考环，彻底取代单调纯色背景。
/// 【设计模式】：装饰器模式 (Decorator Pattern via SwiftUI `ViewModifier`)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，仅消费环境 `ApsisTheme` 而不耦合任何域模型。
public struct ObservatoryCanvasDecorator: ViewModifier {

    @Environment(\.apsisTheme) private var theme

    private let style: ObservatoryCanvasStyle
    private let configuration: ObservatoryGridConfiguration
    private let ignoresSafeArea: Bool

    /// 创建观测台背景画布装饰器。
    ///
    /// - 【业务意图】：用矢量制图网格和微弱天体参考系包裹物理实验画布或主页面。
    /// - 【边界条件】：可通过 `ignoresSafeArea` 控制是否铺满状态栏及底部安全区边缘。
    /// - 【副作用说明】：无副作用。
    public init(
        style: ObservatoryCanvasStyle = .celestialNight,
        configuration: ObservatoryGridConfiguration = .standard,
        ignoresSafeArea: Bool = true
    ) {
        self.style = style
        self.configuration = configuration
        self.ignoresSafeArea = ignoresSafeArea
    }

    /// 组合多层背景画布并在不影响子视图布局和触控命中的前提下渲染底图。
    ///
    /// - 【业务意图】：将矢量绘图层隔离至 `.background` 中并关闭命中测试，保证前景交互控件 100% 响应。
    /// - 【边界条件】：适配 Observatory Midnight（冷光星点）与 Ephemeris Ivory（档案点阵与铅笔线）双模式。
    /// - 【副作用说明】：无副作用。
    public func body(content: Content) -> some View {
        content
            .background {
                backgroundLayer
                    .allowsHitTesting(false)
                    .ifApplied(ignoresSafeArea) { view in
                        view.ignoresSafeArea()
                    }
            }
    }

    @ViewBuilder
    private var backgroundLayer: some View {
        ZStack {
            theme.colors.canvasVoid

            Canvas(rendersAsynchronously: false) { context, size in
                guard size.width > 4, size.height > 4 else { return }
                drawAtmosphericGradient(in: &context, size: size)

                switch style {
                case .celestialNight:
                    drawStarfield(in: &context, size: size, count: configuration.starCount)
                    drawSubtleMeridianTicks(in: &context, size: size)
                case .orbitalPolar:
                    drawStarfield(in: &context, size: size, count: max(configuration.starCount / 2, 24))
                    drawPolarReticle(in: &context, size: size)
                case .opticalBench:
                    drawOpticalDotMatrix(in: &context, size: size)
                    drawOpticalAxisCrosshairs(in: &context, size: size)
                case .archivalDraft:
                    drawArchivalDraftGrid(in: &context, size: size)
                }
            }
        }
    }

    private func drawAtmosphericGradient(in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.44)
        let maxRadius = hypot(size.width, size.height) * 0.65

        let innerColor: Color
        let outerColor: Color

        if theme.isDark {
            innerColor = theme.colors.surfacePrimary.opacity(0.62)
            outerColor = theme.colors.canvasVoid.opacity(0.95)
        } else {
            innerColor = theme.colors.surfaceElevated.opacity(0.55)
            outerColor = theme.colors.surfacePrimary.opacity(0.42 * configuration.vignetteStrength)
        }

        let gradient = Gradient(colors: [innerColor, outerColor])
        let shading = GraphicsContext.Shading.radialGradient(
            gradient,
            center: center,
            startRadius: 12.0,
            endRadius: max(maxRadius, 24.0)
        )
        context.fill(Path(CGRect(origin: .zero, size: size)), with: shading)
    }

    private func drawStarfield(in context: inout GraphicsContext, size: CGSize, count: Int) {
        guard count > 0 else { return }
        var state = configuration.seed
        let grainFactor = theme.elevation.canvasGrainOpacity

        for index in 0..<count {
            let xUnit = nextDeterministicUnit(&state)
            let yUnit = nextDeterministicUnit(&state)
            let magUnit = nextDeterministicUnit(&state)
            let hueUnit = nextDeterministicUnit(&state)

            let point = CGPoint(x: xUnit * size.width, y: yUnit * size.height)
            let radius = 0.55 + pow(magUnit, 2.2) * 1.45
            let isBrightAnchor = index % 11 == 0

            let starColor: Color
            if theme.isDark {
                let baseTint = hueUnit > 0.48 ? theme.colors.starBlueWhite : theme.colors.starWarm
                let alpha = (0.18 + magUnit * 0.58) * grainFactor
                starColor = baseTint.opacity(alpha)
            } else {
                // 白昼模式下星点转换为极淡的星图档案印记点
                let baseTint = hueUnit > 0.5 ? theme.colors.inkMuted : theme.colors.gridReticle
                let alpha = (0.16 + magUnit * 0.25) * grainFactor
                starColor = baseTint.opacity(alpha)
            }

            let dotRect = CGRect(
                x: point.x - radius,
                y: point.y - radius,
                width: radius * 2.0,
                height: radius * 2.0
            )
            context.fill(Path(ellipseIn: dotRect), with: .color(starColor))

            if isBrightAnchor && theme.isDark {
                var flare = Path()
                let span = radius * 3.6
                flare.move(to: CGPoint(x: point.x - span, y: point.y))
                flare.addLine(to: CGPoint(x: point.x + span, y: point.y))
                flare.move(to: CGPoint(x: point.x, y: point.y - span))
                flare.addLine(to: CGPoint(x: point.x, y: point.y + span))
                context.stroke(
                    flare,
                    with: .color(starColor.opacity(0.65)),
                    lineWidth: 0.6
                )
            }
        }
    }

    private func drawSubtleMeridianTicks(in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let strokeColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.38 : 0.55)

        if configuration.showsCrosshairs {
            var cross = Path()
            let arm: CGFloat = 14.0
            cross.move(to: CGPoint(x: center.x - arm, y: center.y))
            cross.addLine(to: CGPoint(x: center.x + arm, y: center.y))
            cross.move(to: CGPoint(x: center.x, y: center.y - arm))
            cross.addLine(to: CGPoint(x: center.x, y: center.y + arm))
            context.stroke(cross, with: .color(strokeColor), lineWidth: theme.layout.reticleStrokeWidth)
        }

        let inset: CGFloat = 16.0
        var borderTicks = Path()
        let step = max(configuration.gridPitch * 2.0, 48.0)
        var x = inset
        while x < size.width - inset {
            borderTicks.move(to: CGPoint(x: x, y: inset))
            borderTicks.addLine(to: CGPoint(x: x, y: inset + 5.0))
            x += step
        }
        context.stroke(borderTicks, with: .color(strokeColor.opacity(0.7)), lineWidth: 0.75)
    }

    private func drawPolarReticle(in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let maxRadius = min(size.width, size.height) * 0.46
        let ringColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.46 : 0.65)
        let ringCount = configuration.polarRingCount

        for ringIndex in 1...ringCount {
            let radius = maxRadius * (CGFloat(ringIndex) / CGFloat(ringCount))
            let rect = CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2.0,
                height: radius * 2.0
            )
            let isOuterRing = ringIndex == ringCount
            let strokeStyle = StrokeStyle(
                lineWidth: isOuterRing ? 1.0 : theme.layout.reticleStrokeWidth,
                dash: isOuterRing ? [] : [3.0, 5.0]
            )
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(ringColor.opacity(isOuterRing ? 0.75 : 0.5)),
                style: strokeStyle
            )
        }

        if configuration.showsCrosshairs {
            var radial = Path()
            let angleCount = 8
            for idx in 0..<angleCount {
                let theta = (Double(idx) / Double(angleCount)) * (.pi * 2.0)
                let innerR = maxRadius * 0.16
                let outerR = maxRadius * 1.03
                radial.move(
                    to: CGPoint(
                        x: center.x + CGFloat(cos(theta)) * innerR,
                        y: center.y + CGFloat(sin(theta)) * innerR
                    )
                )
                radial.addLine(
                    to: CGPoint(
                        x: center.x + CGFloat(cos(theta)) * outerR,
                        y: center.y + CGFloat(sin(theta)) * outerR
                    )
                )
            }
            context.stroke(
                radial,
                with: .color(ringColor.opacity(0.4)),
                lineWidth: 0.65
            )
        }
    }

    private func drawOpticalDotMatrix(in context: inout GraphicsContext, size: CGSize) {
        let pitch = configuration.gridPitch
        let dotColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.52 : 0.78)
        let startX = (size.width.truncatingRemainder(dividingBy: pitch)) * 0.5
        let startY = (size.height.truncatingRemainder(dividingBy: pitch)) * 0.5

        var y = startY
        var row = 0
        while y < size.height {
            var x = startX
            var col = 0
            while x < size.width {
                let isMajor = (row % 4 == 0) && (col % 4 == 0)
                let r: CGFloat = isMajor ? 1.25 : 0.75
                let rect = CGRect(x: x - r, y: y - r, width: r * 2.0, height: r * 2.0)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(dotColor.opacity(isMajor ? 0.95 : 0.55))
                )
                x += pitch
                col += 1
            }
            y += pitch
            row += 1
        }
    }

    private func drawOpticalAxisCrosshairs(in context: inout GraphicsContext, size: CGSize) {
        guard configuration.showsCrosshairs else { return }
        let midY = size.height * 0.5
        let midX = size.width * 0.5
        let axisColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.65 : 0.85)

        var axisPath = Path()
        axisPath.move(to: CGPoint(x: 0.0, y: midY))
        axisPath.addLine(to: CGPoint(x: size.width, y: midY))
        axisPath.move(to: CGPoint(x: midX, y: 0.0))
        axisPath.addLine(to: CGPoint(x: midX, y: size.height))

        context.stroke(
            axisPath,
            with: .color(axisColor),
            style: StrokeStyle(lineWidth: 0.85, dash: [6.0, 4.0])
        )
    }

    private func drawArchivalDraftGrid(in context: inout GraphicsContext, size: CGSize) {
        let pitch = max(configuration.gridPitch * 1.5, 36.0)
        let lineColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.25 : 0.45)

        var gridPath = Path()
        var x = pitch
        while x < size.width {
            gridPath.move(to: CGPoint(x: x, y: 0.0))
            gridPath.addLine(to: CGPoint(x: x, y: size.height))
            x += pitch
        }
        var y = pitch
        while y < size.height {
            gridPath.move(to: CGPoint(x: 0.0, y: y))
            gridPath.addLine(to: CGPoint(x: size.width, y: y))
            y += pitch
        }

        context.stroke(gridPath, with: .color(lineColor), lineWidth: 0.5)
    }

    private func nextDeterministicUnit(_ state: inout UInt64) -> CGFloat {
        // SplitMix64 确定性伪随机步进，无需访问系统时钟或非线程安全全局 RNG
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z = z ^ (z >> 31)
        let normalized = Double(z & 0x000F_FFFF_FFFF_FFFF) / Double(0x0010_0000_0000_0000)
        return CGFloat(normalized)
    }
}

private extension View {
    @ViewBuilder
    func ifApplied<Transformed: View>(
        _ condition: Bool,
        transform: (Self) -> Transformed
    ) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}

/// 【职责说明】：为 SwiftUI `View` 提供天文台矢量背景画布装饰快捷方法。
/// 【设计模式】：流式装饰器入口 (Fluent Decorator Extension)。
/// 【设计原则】：遵循开闭原则 (OCP)，一行声明即可为工作台附加暗夜星空或白昼网格质感。
public extension View {

    /// 为当前视图附加响应式天文台背景画布（含星点、极坐标刻度环或光学网点阵）。
    ///
    /// - 【业务意图】：替代平庸的系统默认纯色背景，赋予各物理实验室 Sky Guide 与 Brilliant 混合仪器感。
    /// - 【边界条件】：默认覆盖安全区边缘；卡片内嵌使用时建议将 `ignoresSafeArea` 设为 false。
    /// - 【副作用说明】：无副作用。
    func apsisObservatoryCanvas(
        style: ObservatoryCanvasStyle = .celestialNight,
        configuration: ObservatoryGridConfiguration = .standard,
        ignoresSafeArea: Bool = true
    ) -> some View {
        modifier(
            ObservatoryCanvasDecorator(
                style: style,
                configuration: configuration,
                ignoresSafeArea: ignoresSafeArea
            )
        )
    }
}
