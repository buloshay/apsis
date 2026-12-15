import Foundation
import SwiftUI

/// 【职责说明】：渲染像面放大点列图、一阶贝塞尔艾里斑 PSF 曲线、道斯双星 2D/1D 分辨仿真器、Sellmeier 色散对比图及波前出瞳卡。
/// 【设计模式】：复合科学图表展示容器（Composite Analytical Charts Panel）。
/// 【设计原则】：遵循单一职责原则(SRP)与窄屏无截断自适应布局原则。
public struct SpotDiagramAndAiryPanelView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    @State private var lockSpotScaleToAiry: Bool = false

    /// 【业务意图】：构建光学波动衍射与几何像差全套可视化分析面板。
    /// 【边界条件】：无特殊限制；无快照时自动呈现空引导视图。
    /// 【副作用说明】：交互式双星滑块、缩孔测试按钮与玻璃对比选择器会触发视图模型更新。
    public init(viewModel: OpticsLabViewModel) {
        self.viewModel = viewModel
    }

    /// 按垂直瀑布流或宽屏并排结构渲染点列图、艾里 PSF、双星分裂模拟器与色散图谱。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            if let snapshot = viewModel.snapshot {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: theme.layout.spacingSM) {
                        SpotDiagramCanvasCard(
                            snapshot: snapshot,
                            lockScaleToAiry: $lockSpotScaleToAiry
                        )
                        AiryPSFIntensityCard(viewModel: viewModel, snapshot: snapshot)
                    }

                    VStack(spacing: theme.layout.spacingMD) {
                        SpotDiagramCanvasCard(
                            snapshot: snapshot,
                            lockScaleToAiry: $lockSpotScaleToAiry
                        )
                        AiryPSFIntensityCard(viewModel: viewModel, snapshot: snapshot)
                    }
                }

                DawesDoubleStarSimulatorCard(viewModel: viewModel, snapshot: snapshot)

                OpticalEyepieceFOVSimulatorView(snapshot: snapshot)

                OpticalMtfAndSpotHistogramView(viewModel: viewModel, snapshot: snapshot)

                OpticalWavefrontAndRayFanPanelView(
                    viewModel: viewModel,
                    snapshot: snapshot,
                    focalShiftPoints: viewModel.chromaticFocalShiftPoints
                )

                WavefrontAndExitPupilCard(viewModel: viewModel, snapshot: snapshot)

                SellmeierDispersionChartCard(viewModel: viewModel)
            } else {
                EmptyObservatoryStateView(
                    kind: .opticalPrism,
                    eyebrow: "DIFFRACTION & SPOT",
                    title: "Awaiting Optical Ray Bundle",
                    message: "Load any telescope preset to inspect spot dispersion, Bessel Airy rings, and Dawes binary resolution."
                )
            }
        }
    }
}

/// 【职责说明】：绘制放大倍可切换的多波长点列图，直观对比红绿蓝散射落点与虚线艾里斑衍射第一暗环圆盘。
/// 【设计模式】：科学散点图叶子组件（Spot Diagram Chart View）。
/// 【设计原则】：遵循单一职责原则(SRP)与高对比度双主题渲染规范。
public struct SpotDiagramCanvasCard: View {
    @Environment(\.apsisTheme) private var theme

    private let snapshot: OpticsWorkbenchSnapshot
    @Binding private var lockScaleToAiry: Bool

    /// 【业务意图】：初始化点列图分析卡片。
    /// 【边界条件】：支持自动尺度适配与锁定 3× 艾里斑微观视角切换。
    /// 【副作用说明】：点击缩放切换按钮更新 `lockScaleToAiry`。
    public init(
        snapshot: OpticsWorkbenchSnapshot,
        lockScaleToAiry: Binding<Bool>
    ) {
        self.snapshot = snapshot
        self._lockScaleToAiry = lockScaleToAiry
    }

    /// 渲染点列图坐标盘、艾里环及波段图例。
    public var body: some View {
        let m = snapshot.metrics
        let maxSampleR = snapshot.spotSamples.map(\.radialDistanceMicrons).max() ?? m.airyDiskRadiusMicrons
        let airyZoomSpan = max(5.0, m.airyDiskRadiusMicrons * 3.0)
        let plotHalfSpanUm = lockScaleToAiry
            ? airyZoomSpan
            : max(airyZoomSpan, maxSampleR * 1.18)

        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack(alignment: .center, spacing: 6.0) {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("SPOT DIAGRAM")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    Text(String(format: "Box ±%.1f µm · Airy %.2f µm", plotHalfSpanUm, m.airyDiskRadiusMicrons))
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                        .monospacedDigit()
                }

                Spacer(minLength: 4.0)

                Button {
                    lockScaleToAiry.toggle()
                } label: {
                    Text(lockScaleToAiry ? "3x Airy" : "Auto Fit")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .padding(.horizontal, 8.0)
                        .padding(.vertical, 5.0)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                        .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Toggle Spot Diagram Scale Mode")
            }

            Canvas(rendersAsynchronously: false) { context, size in
                renderSpotDiagram(in: &context, size: size, halfSpanUm: plotHalfSpanUm)
            }
            .apsisOpticsPlotCanvasFrame(height: 196.0, theme: theme)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10.0) {
                    legendChip(color: theme.colors.accentCyan, title: "Airy Ring", dashed: true)
                    legendChip(color: theme.colors.accentGold, title: String(format: "RMS %.1f µm", m.rmsSpotRadiusMicrons), dashed: false)
                    Spacer()
                    Text(m.isDiffractionLimited ? "Inside Airy" : "Outside Airy")
                        .apsisTextStyle(
                            .badgeCounter,
                            color: m.isDiffractionLimited ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable,
                            clampDynamicType: true
                        )
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    HStack(spacing: 10.0) {
                        legendChip(color: theme.colors.accentCyan, title: "Airy Ring", dashed: true)
                        legendChip(color: theme.colors.accentGold, title: String(format: "RMS %.1f µm", m.rmsSpotRadiusMicrons), dashed: false)
                    }
                    Text(m.isDiffractionLimited ? "Inside Airy Limit" : "Exceeds Airy Limit")
                        .apsisTextStyle(
                            .badgeCounter,
                            color: m.isDiffractionLimited ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable,
                            clampDynamicType: true
                        )
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func renderSpotDiagram(in context: inout GraphicsContext, size: CGSize, halfSpanUm: Double) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let plotRadius = min(size.width, size.height) * 0.43
        let scale = plotRadius / max(1e-4, halfSpanUm)

        // 参考刻度圆与正交十字准星
        for fraction in [0.5, 1.0] {
            let r = plotRadius * CGFloat(fraction)
            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2.0, height: r * 2.0)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(theme.colors.gridReticle.opacity(0.6)),
                style: StrokeStyle(lineWidth: 0.8, dash: fraction < 1.0 ? [3.0, 3.0] : [])
            )
        }

        var cross = Path()
        cross.move(to: CGPoint(x: center.x - plotRadius, y: center.y))
        cross.addLine(to: CGPoint(x: center.x + plotRadius, y: center.y))
        cross.move(to: CGPoint(x: center.x, y: center.y - plotRadius))
        cross.addLine(to: CGPoint(x: center.x, y: center.y + plotRadius))
        context.stroke(cross, with: .color(theme.colors.gridReticle.opacity(0.75)), lineWidth: 0.75)

        // 按光谱波长绘制几何光斑采样点
        for sample in snapshot.spotSamples {
            let px = center.x + CGFloat(sample.xMicrons * scale)
            let py = center.y - CGFloat(sample.yMicrons * scale)
            guard px >= -4.0, px <= size.width + 4.0, py >= -4.0, py <= size.height + 4.0 else {
                continue
            }
            let dotR: CGFloat = snapshot.spotSamples.count > 120 ? 2.1 : 2.7
            let dotRect = CGRect(x: px - dotR, y: py - dotR, width: dotR * 2.0, height: dotR * 2.0)
            let rayTint = OpticsGlassVisualDescriptor.spectralRayColor(forWavelengthNm: sample.wavelengthNm, in: theme)
            context.fill(Path(ellipseIn: dotRect), with: .color(rayTint.opacity(0.88)))
        }

        // 绘制 RMS 均方根半径指示圈
        let rmsR = CGFloat(snapshot.metrics.rmsSpotRadiusMicrons * scale)
        if rmsR > 1.5 && rmsR <= plotRadius * 1.4 {
            let rmsRect = CGRect(x: center.x - rmsR, y: center.y - rmsR, width: rmsR * 2.0, height: rmsR * 2.0)
            context.stroke(
                Path(ellipseIn: rmsRect),
                with: .color(theme.colors.accentGold.opacity(0.9)),
                lineWidth: 1.4
            )
        }

        // 绘制艾里斑第一暗环虚线标尺圆
        let airyR = CGFloat(snapshot.metrics.airyDiskRadiusMicrons * scale)
        if airyR >= 2.0 && airyR <= plotRadius * 1.6 {
            let airyRect = CGRect(x: center.x - airyR, y: center.y - airyR, width: airyR * 2.0, height: airyR * 2.0)
            context.stroke(
                Path(ellipseIn: airyRect),
                with: .color(theme.colors.accentCyan),
                style: StrokeStyle(lineWidth: 1.8, dash: [5.0, 3.0])
            )
        }
    }

    private func legendChip(color: Color, title: String, dashed: Bool) -> some View {
        HStack(spacing: 5.0) {
            if dashed {
                Rectangle()
                    .stroke(color, style: StrokeStyle(lineWidth: 1.6, dash: [3.0, 2.0]))
                    .frame(width: 14.0, height: 2.0)
            } else {
                Circle()
                    .fill(color)
                    .frame(width: 6.5, height: 6.5)
            }
            Text(title)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                .monospacedDigit()
        }
    }
}

/// 【职责说明】：渲染一阶贝塞尔函数 $J_1$ 艾里斑衍射点扩散函数径向强度剖面，并叠加无遮拦对比曲线揭露副镜遮拦衍射环能量扩散效应。
/// 【设计模式】：物理波前曲线组件（Bessel PSF Curve Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯数学可视化解耦。
public struct AiryPSFIntensityCard: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    private let snapshot: OpticsWorkbenchSnapshot

    /// 【业务意图】：构建艾里斑径向衍射光强曲线面板。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(viewModel: OpticsLabViewModel, snapshot: OpticsWorkbenchSnapshot) {
        self.viewModel = viewModel
        self.snapshot = snapshot
    }

    /// 渲染归一化的艾里 PSF 衍射环主峰与旁瓣强度曲线。
    public var body: some View {
        let obsRatio = snapshot.paraxialSummary.centralObstructionRatio
        let airyRadiusUm = snapshot.metrics.airyDiskRadiusMicrons

        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack(spacing: 6.0) {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("BESSEL J1 AIRY PSF")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    Text(String(format: "1st Dark Ring %.2f µm · Obs %.0f%%", airyRadiusUm, obsRatio * 100.0))
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                        .monospacedDigit()
                }
                Spacer(minLength: 4.0)
            }

            Canvas(rendersAsynchronously: false) { context, size in
                renderAiryCurve(in: &context, size: size, obstructionRatio: obsRatio, airyRadiusUm: airyRadiusUm)
            }
            .apsisOpticsPlotCanvasFrame(height: 196.0, theme: theme)

            HStack(spacing: 10.0) {
                HStack(spacing: 5.0) {
                    Circle().fill(theme.colors.accentCyan).frame(width: 6.5, height: 6.5)
                    Text("Active Pupil PSF")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                }

                if obsRatio > 0.05 {
                    HStack(spacing: 5.0) {
                        Rectangle()
                            .stroke(theme.colors.accentGold, style: StrokeStyle(lineWidth: 1.5, dash: [3.0, 2.0]))
                            .frame(width: 14.0, height: 2.0)
                        Text("0% Unobstructed")
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                    }
                }
                Spacer()
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func renderAiryCurve(
        in context: inout GraphicsContext,
        size: CGSize,
        obstructionRatio: Double,
        airyRadiusUm: Double
    ) {
        let points = snapshot.airyProfile
        guard points.count >= 2 else { return }

        let insetL: CGFloat = 14.0
        let insetR: CGFloat = 14.0
        let insetT: CGFloat = 18.0
        let insetB: CGFloat = 24.0
        let plotW = max(20.0, size.width - insetL - insetR)
        let plotH = max(20.0, size.height - insetT - insetB)
        let maxR = max(1.0, points.map(\.radialDistanceMicrons).max() ?? 10.0)

        // 基线坐标网格
        var grid = Path()
        for frac in [0.0, 0.25, 0.5, 0.75, 1.0] {
            let y = insetT + plotH * CGFloat(1.0 - frac)
            grid.move(to: CGPoint(x: insetL, y: y))
            grid.addLine(to: CGPoint(x: insetL + plotW, y: y))
        }
        context.stroke(grid, with: .color(theme.colors.gridReticle.opacity(0.55)), lineWidth: 0.75)

        func mapPt(rUm: Double, intensity: Double) -> CGPoint {
            let xNorm = 0.5 + 0.5 * (rUm / maxR)
            let yNorm = 1.0 - min(1.0, max(0.0, intensity))
            return CGPoint(x: insetL + CGFloat(xNorm) * plotW, y: insetT + CGFloat(yNorm) * plotH)
        }

        // 构建对称双侧艾里斑 PSF 轮廓（从 -r_max 到 +r_max）
        var activeLine = Path()
        var activeFill = Path()
        let reversedLeft = Array(points.reversed().dropLast())
        let symmetricSamples: [(r: Double, i: Double)] =
            reversedLeft.map { (-$0.radialDistanceMicrons, $0.normalizedIntensity) }
            + points.map { ($0.radialDistanceMicrons, $0.normalizedIntensity) }

        for (idx, item) in symmetricSamples.enumerated() {
            let pt = mapPt(rUm: item.r, intensity: item.i)
            if idx == 0 {
                activeLine.move(to: pt)
                activeFill.move(to: CGPoint(x: pt.x, y: insetT + plotH))
                activeFill.addLine(to: pt)
            } else {
                activeLine.addLine(to: pt)
                activeFill.addLine(to: pt)
            }
        }
        activeFill.addLine(to: CGPoint(x: insetL + plotW, y: insetT + plotH))
        activeFill.closeSubpath()

        context.fill(
            activeFill,
            with: .linearGradient(
                Gradient(colors: [
                    theme.colors.accentCyan.opacity(0.38),
                    theme.colors.accentCyan.opacity(0.04)
                ]),
                startPoint: CGPoint(x: size.width * 0.5, y: insetT),
                endPoint: CGPoint(x: size.width * 0.5, y: insetT + plotH)
            )
        )
        context.stroke(activeLine, with: .color(theme.colors.accentCyan), lineWidth: 2.0)

        // 若存在中心遮拦，叠加预计算的一维无遮拦对比虚线显示第 1 亮环能量落差
        if obstructionRatio > 0.05 {
            let idealRadial = viewModel.cachedIdealUnobstructedAiryCurve
            let symmetricIdeal: [(r: Double, i: Double)] =
                Array(idealRadial.reversed().dropLast()).map { (-$0.wavelengthNm, $0.focusShiftMM) }
                + idealRadial.map { ($0.wavelengthNm, $0.focusShiftMM) }
            if !symmetricIdeal.isEmpty {
                var idealPath = Path()
                for (idx, item) in symmetricIdeal.enumerated() {
                    let pt = mapPt(rUm: item.r, intensity: item.i)
                    if idx == 0 {
                        idealPath.move(to: pt)
                    } else {
                        idealPath.addLine(to: pt)
                    }
                }
                context.stroke(
                    idealPath,
                    with: .color(theme.colors.accentGold.opacity(0.8)),
                    style: StrokeStyle(lineWidth: 1.2, dash: [4.0, 3.0])
                )
            }
        }

        // 标注第一暗环位置线
        for sign in [-1.0, 1.0] {
            let darkX = mapPt(rUm: sign * airyRadiusUm, intensity: 0.0).x
            var marker = Path()
            marker.move(to: CGPoint(x: darkX, y: insetT))
            marker.addLine(to: CGPoint(x: darkX, y: insetT + plotH))
            context.stroke(
                marker,
                with: .color(theme.colors.semanticEmerald.opacity(0.75)),
                style: StrokeStyle(lineWidth: 1.0, dash: [3.0, 3.0])
            )
        }

        let peakLabel = Text("I(0) = 1.0 · First Dark Ring r = 1.22 lambda N")
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .foregroundColor(theme.colors.inkMuted)
        context.draw(peakLabel, at: CGPoint(x: size.width * 0.5, y: size.height - 8.0), anchor: .bottom)
    }
}

/// 【职责说明】：交互式道斯/瑞利双星角分辨模拟器：同步渲染二维双艾里斑合成目镜视场、一维交叉强度鞍谷与口径收缩实时对比按钮。
/// 【设计模式】：交互教学物理组件（Interactive Double-Star Simulator）。
/// 【设计原则】：遵循单一职责原则(SRP)与门面隔离渲染原则（二维衍射光场由 `viewModel.airyFieldResult` 委托门面采样）。
public struct DawesDoubleStarSimulatorCard: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    private let snapshot: OpticsWorkbenchSnapshot

    /// 【业务意图】：构造双星衍射分裂模拟器面板。
    /// 【边界条件】：支持实时拖动角距滑块和一键调整口径直径 D（48 ~ 150 mm）。
    /// 【副作用说明】：交互操作会更新 `doubleStarSeparationArcsec` 或入瞳直径 $D$。
    public init(viewModel: OpticsLabViewModel, snapshot: OpticsWorkbenchSnapshot) {
        self.viewModel = viewModel
        self.snapshot = snapshot
    }

    /// 渲染双星 2D 合成视场、1D 强度曲线、鞍谷深度及缩孔实验快捷钮。
    public var body: some View {
        let profile = snapshot.doubleStarProfile
        let statusTone: TelemetryTone = profile.isRayleighResolved ? .emerald : (profile.isDawesResolved ? .gold : .coral)
        let statusColors = statusTone.colorPair(in: theme)

        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 8.0) {
                    titleCluster(profile: profile)
                    Spacer()
                    resolutionStatusBadge(profile: profile, colors: statusColors)
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    titleCluster(profile: profile)
                    resolutionStatusBadge(profile: profile, colors: statusColors)
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingSM) {
                    synthetic2DEyepieceField
                        .frame(maxWidth: .infinity)
                    oneDimensionalRidgeChart(profile: profile, colors: statusColors)
                        .frame(maxWidth: .infinity)
                }

                VStack(spacing: theme.layout.spacingSM) {
                    synthetic2DEyepieceField
                    oneDimensionalRidgeChart(profile: profile, colors: statusColors)
                }
            }

            // 交互式双星角距滑块
            DeltaVThrottleSlider(
                title: "Double-Star Separation",
                value: Binding(
                    get: { viewModel.doubleStarSeparationArcsec },
                    set: { newSep in
                        viewModel.doubleStarSeparationArcsec = newSep
                        viewModel.scheduleParameterTask {
                            await viewModel.setDoubleStarSeparationArcsec(newSep)
                        }
                    }
                ),
                range: 0.20...5.00,
                step: 0.05,
                unitSymbol: "arcsec",
                negativePoleLabel: "TIGHT 0.2\"",
                positivePoleLabel: "WIDE 5.0\"",
                detentValue: nil,
                decimalPlaces: 2,
                showPlusSignForPositive: false
            )

            // 一键缩孔对比按钮：亲眼目睹口径 D 缩小时两颗独立星点退化合并成一团模糊斑！
            VStack(alignment: .leading, spacing: 6.0) {
                Text("SHRINK APERTURE D TO TEST DIFFRACTION MERGE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6.0) {
                        ForEach([48.0, 60.0, 80.0, 120.0, 150.0], id: \.self) { diameterMM in
                            let isCurrent = abs(snapshot.train.entrancePupilDiameterMM - diameterMM) < 3.0
                            let dawesArcsec = viewModel.dawesLimitArcsec(forApertureDiameterMM: diameterMM)
                            OpticsSelectablePillButton(
                                title: String(format: "%.0f mm (Dawes %.2f\")", diameterMM, dawesArcsec),
                                isSelected: isCurrent,
                                accentColor: theme.colors.accentCyanReadable
                            ) {
                                viewModel.scheduleParameterTask {
                                    await viewModel.setApertureDiameterMM(diameterMM, coalesce: false)
                                }
                            }
                        }
                    }
                }
            }

            // 瑞利、道斯、斯帕罗定量对比指标条
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8.0) {
                    dawesRayleighBadge(profile: profile)
                    dawesLimitBadge(profile: profile)
                    dawesSaddleBadge(profile: profile, statusTone: statusTone)
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    HStack(spacing: 8.0) {
                        dawesRayleighBadge(profile: profile)
                        dawesLimitBadge(profile: profile)
                    }
                    dawesSaddleBadge(profile: profile, statusTone: statusTone)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func dawesRayleighBadge(profile: DoubleStarResolutionAnalysis) -> some View {
        TelemetryReadoutBadge(
            label: "RAYLEIGH",
            value: String(format: "%.2f\"", profile.rayleighLimitArcsec),
            tone: .cyan
        )
    }

    private func dawesLimitBadge(profile: DoubleStarResolutionAnalysis) -> some View {
        TelemetryReadoutBadge(
            label: "DAWES",
            value: String(format: "%.2f\"", profile.dawesLimitArcsec),
            tone: .violet
        )
    }

    private func dawesSaddleBadge(profile: DoubleStarResolutionAnalysis, statusTone: TelemetryTone) -> some View {
        TelemetryReadoutBadge(
            label: "SADDLE DIP",
            value: String(format: "%.1f%%", profile.contrastDipPercent),
            tone: statusTone
        )
    }

    private func titleCluster(profile: DoubleStarResolutionAnalysis) -> some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("DAWES DOUBLE-STAR SPLIT SIMULATOR")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
            Text(String(format: "D = %.0f mm @ %.0f nm · Sep %.2f\"", profile.apertureDiameterMM, profile.wavelengthNm, profile.separationArcseconds))
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                .monospacedDigit()
        }
    }

    private func resolutionStatusBadge(
        profile: DoubleStarResolutionAnalysis,
        colors: (vivid: Color, readable: Color)
    ) -> some View {
        Text(profile.resolutionStatusTitle)
            .apsisTextStyle(.badgeCounter, color: colors.readable, clampDynamicType: true)
            .padding(.horizontal, 9.0)
            .padding(.vertical, 5.0)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfacePrimary)
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(colors.vivid.opacity(0.55), lineWidth: theme.layout.hairlineWidth)
                    }
            }
    }

    private var synthetic2DEyepieceField: some View {
        VStack(alignment: .leading, spacing: 4.0) {
            Text("SYNTHETIC 2D EYEPIECE FIELD")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            Canvas(rendersAsynchronously: false) { context, size in
                render2DBinaryDiffractionField(in: &context, size: size)
            }
            .frame(height: 146.0)
            .frame(maxWidth: .infinity)
            .background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: 10.0, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                    .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
            }
        }
    }

    private func render2DBinaryDiffractionField(
        in context: inout GraphicsContext,
        size: CGSize
    ) {
        guard let field = viewModel.cachedBinaryAiryField else { return }
        let cols = field.columns
        let rows = field.rows
        let cellW = size.width / CGFloat(cols)
        let cellH = size.height / CGFloat(rows)
        let spanHalfArcsec = field.spanHalfArcsec

        for row in 0..<rows {
            for col in 0..<cols {
                let index = row * cols + col
                guard index < field.normalizedPerceptualIntensities.count else { continue }
                let perceptual = field.normalizedPerceptualIntensities[index]

                if perceptual > 0.025 {
                    let rect = CGRect(
                        x: CGFloat(col) * cellW,
                        y: CGFloat(row) * cellH,
                        width: cellW + 0.6,
                        height: cellH + 0.6
                    )
                    let starHue = Color(
                        .sRGB,
                        red: min(1.0, 0.62 + 0.38 * perceptual),
                        green: min(1.0, 0.72 + 0.28 * perceptual),
                        blue: 1.0,
                        opacity: perceptual
                    )
                    context.fill(Path(rect), with: .color(starHue))
                }
            }
        }

        // 在左下角标注尺度标尺（例如 1.0"）
        let barArcsec = 1.0
        let barLengthPt = CGFloat(barArcsec / (2.0 * spanHalfArcsec)) * size.width
        if barLengthPt > 12.0 && barLengthPt < size.width * 0.6 {
            let yBar = size.height - 10.0
            var scaleBar = Path()
            scaleBar.move(to: CGPoint(x: 10.0, y: yBar))
            scaleBar.addLine(to: CGPoint(x: 10.0 + barLengthPt, y: yBar))
            context.stroke(scaleBar, with: .color(theme.colors.accentGold), lineWidth: 1.8)
            let label = Text("1.0\"")
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundColor(theme.colors.accentGold)
            context.draw(label, at: CGPoint(x: 14.0 + barLengthPt, y: yBar), anchor: .leading)
        }
    }

    private func oneDimensionalRidgeChart(
        profile: DoubleStarResolutionAnalysis,
        colors: (vivid: Color, readable: Color)
    ) -> some View {
        VStack(alignment: .leading, spacing: 4.0) {
            Text("1D COMBINED INTENSITY RIDGE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            Canvas(rendersAsynchronously: false) { context, size in
                let samples = profile.intensityProfile
                guard samples.count >= 2 else { return }

                let inset: CGFloat = 12.0
                let w = max(20.0, size.width - inset * 2.0)
                let h = max(20.0, size.height - inset * 2.0)
                let minTheta = samples.first?.offsetArcseconds ?? -1.0
                let maxTheta = samples.last?.offsetArcseconds ?? 1.0
                let span = max(1e-6, maxTheta - minTheta)

                func pt(theta: Double, value: Double) -> CGPoint {
                    let x = inset + CGFloat((theta - minTheta) / span) * w
                    let y = inset + CGFloat(1.0 - min(1.0, max(0.0, value))) * h
                    return CGPoint(x: x, y: y)
                }

                // A/B 单星轮廓虚线
                for selector: (DoubleStarIntensitySample) -> Double in [\.primaryStarIntensity, \.secondaryStarIntensity] {
                    var p = Path()
                    for (idx, s) in samples.enumerated() {
                        let cp = pt(theta: s.offsetArcseconds, value: selector(s))
                        if idx == 0 { p.move(to: cp) } else { p.addLine(to: cp) }
                    }
                    context.stroke(
                        p,
                        with: .color(theme.colors.accentGold.opacity(0.45)),
                        style: StrokeStyle(lineWidth: 1.1, dash: [3.0, 3.0])
                    )
                }

                // 合成非相干叠加光强曲线
                var combinedPath = Path()
                var combinedFill = Path()
                for (idx, s) in samples.enumerated() {
                    let cp = pt(theta: s.offsetArcseconds, value: s.combinedIntensity)
                    if idx == 0 {
                        combinedPath.move(to: cp)
                        combinedFill.move(to: CGPoint(x: cp.x, y: inset + h))
                        combinedFill.addLine(to: cp)
                    } else {
                        combinedPath.addLine(to: cp)
                        combinedFill.addLine(to: cp)
                    }
                }
                combinedFill.addLine(to: CGPoint(x: inset + w, y: inset + h))
                combinedFill.closeSubpath()

                context.fill(combinedFill, with: .color(colors.vivid.opacity(0.20)))
                context.stroke(combinedPath, with: .color(colors.vivid), lineWidth: 2.0)
            }
            .apsisOpticsPlotCanvasFrame(height: 146.0, theme: theme)
        }
    }
}

/// 【职责说明】：渲染波前光程差（OPD）出瞳图与目镜出瞳直径（对比 7 mm 暗适应人眼瞳孔）诊断卡。
/// 【设计模式】：波前与出瞳可视化组件（Wavefront & Exit Pupil Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与直观比例尺呈现规范。
public struct WavefrontAndExitPupilCard: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    private let snapshot: OpticsWorkbenchSnapshot

    /// 【业务意图】：构建出瞳波前差与目镜倍率对比诊断卡。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：调整目镜滑块会触发 `viewModel.setEyepieceFocalLengthMM`。
    public init(viewModel: OpticsLabViewModel, snapshot: OpticsWorkbenchSnapshot) {
        self.viewModel = viewModel
        self.snapshot = snapshot
    }

    /// 渲染波前光程差圆盘、目镜出瞳比例对比图与目镜焦距滑块。
    public var body: some View {
        let wfe = snapshot.wavefrontOPD
        let perf = snapshot.telescopePerformance
        let isRayleighQuarter = wfe.peakToValleyWaves <= 0.25 && snapshot.metrics.isDiffractionLimited

        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: theme.layout.spacingSM) {
                    wavefrontHeaderTitle(wfe: wfe)
                    Spacer(minLength: theme.layout.spacingXS)
                    wavefrontStatusBadge(isRayleighQuarter: isRayleighQuarter)
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    wavefrontHeaderTitle(wfe: wfe)
                    wavefrontStatusBadge(isRayleighQuarter: isRayleighQuarter)
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingSM) {
                    wavefrontPupilCanvas(wfe: wfe)
                    exitPupilEyeComparisonCard(perf: perf)
                }

                VStack(spacing: theme.layout.spacingSM) {
                    wavefrontPupilCanvas(wfe: wfe)
                    exitPupilEyeComparisonCard(perf: perf)
                }
            }

            DeltaVThrottleSlider(
                title: "Eyepiece Focal Length",
                value: Binding(
                    get: { viewModel.eyepieceFocalLengthMM },
                    set: { newMM in
                        viewModel.eyepieceFocalLengthMM = newMM
                        viewModel.scheduleParameterTask {
                            await viewModel.setEyepieceFocalLengthMM(newMM)
                        }
                    }
                ),
                range: 3.0...42.0,
                step: 0.5,
                unitSymbol: "mm",
                negativePoleLabel: "HIGH MAG 3 mm",
                positivePoleLabel: "WIDE 42 mm",
                detentValue: 25.0,
                decimalPlaces: 1,
                showPlusSignForPositive: false
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func wavefrontHeaderTitle(wfe: WavefrontOPDSummary) -> some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("WAVEFRONT OPD & EXIT PUPIL")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
            Text(String(format: "RMS %.3f waves · P-V %.3f waves (Rayleigh <= 0.25)", wfe.rmsWavefrontErrorWaves, wfe.peakToValleyWaves))
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func wavefrontStatusBadge(isRayleighQuarter: Bool) -> some View {
        Text(isRayleighQuarter ? "λ/4 Pass" : "Distorted")
            .apsisTextStyle(
                .badgeCounter,
                color: isRayleighQuarter ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable,
                clampDynamicType: true
            )
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }

    private func wavefrontPupilCanvas(wfe: WavefrontOPDSummary) -> some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let radius = min(size.width, size.height) * 0.42
            let circleRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2.0, height: radius * 2.0)

            context.fill(Path(ellipseIn: circleRect), with: .color(theme.colors.surfacePrimary.opacity(0.6)))
            context.stroke(Path(ellipseIn: circleRect), with: .color(theme.colors.borderHairline), lineWidth: 1.2)

            let maxMag = max(0.15, wfe.samples.map { abs($0.opdWaves) }.max() ?? 0.25)
            for sample in wfe.samples {
                let pt = CGPoint(
                    x: center.x + CGFloat(sample.normalizedPupil.x) * radius,
                    y: center.y - CGFloat(sample.normalizedPupil.y) * radius
                )
                let norm = min(1.0, max(-1.0, sample.opdWaves / maxMag))
                let dotColor: Color = norm >= 0.0
                    ? theme.colors.accentGold.opacity(0.35 + 0.65 * norm)
                    : theme.colors.accentCyan.opacity(0.35 + 0.65 * abs(norm))
                let dotR: CGFloat = 4.2
                context.fill(
                    Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2.0, height: dotR * 2.0)),
                    with: .color(dotColor)
                )
            }
        }
        .apsisOpticsPlotCanvasFrame(height: 124.0, theme: theme)
    }

    private func exitPupilEyeComparisonCard(perf: TelescopeObservingPerformance) -> some View {
        let isEmptyMag = perf.visualMagnificationWithEyepiece > perf.maximumUsefulMagnification
        let eyePupilMM = 7.0
        let exitMM = perf.eyepieceExitPupilMM

        return VStack(alignment: .leading, spacing: 6.0) {
            Text("EXIT PUPIL VS 7 mm EYE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            Canvas(rendersAsynchronously: false) { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let eyeRadiusPt = min(size.width, size.height) * 0.38
                let scale = eyeRadiusPt / (eyePupilMM * 0.5)

                let eyeRect = CGRect(x: center.x - eyeRadiusPt, y: center.y - eyeRadiusPt, width: eyeRadiusPt * 2.0, height: eyeRadiusPt * 2.0)
                context.stroke(
                    Path(ellipseIn: eyeRect),
                    with: .color(theme.colors.inkMuted),
                    style: StrokeStyle(lineWidth: 1.3, dash: [3.0, 3.0])
                )

                let exitRadiusPt = min(eyeRadiusPt * 1.2, max(2.0, CGFloat(exitMM * 0.5) * scale))
                let exitRect = CGRect(x: center.x - exitRadiusPt, y: center.y - exitRadiusPt, width: exitRadiusPt * 2.0, height: exitRadiusPt * 2.0)
                let fillCol = isEmptyMag ? theme.colors.semanticCoral : theme.colors.accentCyan
                context.fill(Path(ellipseIn: exitRect), with: .color(fillCol.opacity(0.32)))
                context.stroke(Path(ellipseIn: exitRect), with: .color(fillCol), lineWidth: 1.8)
            }
            .frame(height: 82.0)
            .frame(maxWidth: .infinity)

            HStack {
                Text(String(format: "%.0fx", perf.visualMagnificationWithEyepiece))
                    .apsisTextStyle(.telemetryValue, color: isEmptyMag ? theme.colors.semanticCoralReadable : theme.colors.accentCyanReadable)
                Spacer()
                Text(String(format: "%.2f mm", exitMM))
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                    .monospacedDigit()
            }
        }
        .padding(10.0)
        .frame(maxWidth: .infinity)
        .background(theme.colors.surfacePrimary.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 10.0, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
        }
    }
}

/// 【职责说明】：渲染 Sellmeier 折射率色散曲线图（400–700 nm）、阿贝数 vs 反常部分色散图及冠冕/火石二级光谱对比卡。
/// 【设计模式】：材料光学色散比较工作台（Sellmeier Dispersion Comparison Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与开放扩展设计。
public struct SellmeierDispersionChartCard: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    @State private var focusedGlass: OpticalGlassKind?

    /// 【业务意图】：构建可见光波段玻璃色散曲线及二级光谱对比卡片。
    /// 【边界条件】：读取 `viewModel.dispersionProfiles` 中的精确 Sellmeier 采样结果。
    /// 【副作用说明】：切换冠冕/火石对比玻璃会触发 `viewModel.updateCrownFlintComparison`。
    public init(viewModel: OpticsLabViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染色散曲线、玻璃图例及冠冕火石配对计算读数。
    public var body: some View {
        let profiles = viewModel.dispersionProfiles

        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("SELLMEIER DISPERSION (400 - 700 nm)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Text("Steeper n(lambda) slopes correspond to lower Abbe Vd and stronger chromatic dispersion")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            }

            if !profiles.isEmpty {
                Canvas(rendersAsynchronously: false) { context, size in
                    renderDispersionCurves(in: &context, size: size, profiles: profiles)
                }
                .apsisOpticsPlotCanvasFrame(height: 190.0, theme: theme)

                // 可点击高亮单条玻璃色散曲线的图例胶囊矩阵
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 112.0), spacing: 6.0)], spacing: 6.0) {
                    ForEach(profiles, id: \.glassKind) { profile in
                        let isHighlighted = focusedGlass == nil || focusedGlass == profile.glassKind
                        let lineCol = OpticsGlassVisualDescriptor.chartColor(for: profile.glassKind, in: theme)

                        Button {
                            focusedGlass = (focusedGlass == profile.glassKind) ? nil : profile.glassKind
                        } label: {
                            HStack(spacing: 6.0) {
                                Circle().fill(lineCol).frame(width: 7.0, height: 7.0)
                                VStack(alignment: .leading, spacing: 1.0) {
                                    Text(OpticsGlassVisualDescriptor.shortCode(for: profile.glassKind))
                                        .apsisTextStyle(.badgeCounter, color: isHighlighted ? theme.colors.inkPrimary : theme.colors.inkSecondary, clampDynamicType: true)
                                    Text(String(format: "nd %.3f · Vd %.1f", profile.indexNd, profile.abbeVd))
                                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                                        .monospacedDigit()
                                }
                                Spacer(minLength: 0.0)
                            }
                            .padding(.horizontal, 8.0)
                            .padding(.vertical, 5.0)
                            .frame(minHeight: theme.layout.minimumTouchTarget)
                            .background {
                                RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                                    .fill(focusedGlass == profile.glassKind ? theme.colors.surfaceOverlay : theme.colors.surfacePrimary)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                                            .strokeBorder(
                                                focusedGlass == profile.glassKind ? lineCol : theme.colors.borderHairline,
                                                style: isHighlighted
                                                    ? StrokeStyle(lineWidth: focusedGlass == profile.glassKind ? 1.4 : theme.layout.hairlineWidth)
                                                    : StrokeStyle(lineWidth: theme.layout.hairlineWidth, dash: [3.0, 2.5])
                                            )
                                    }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            crownFlintSecondarySpectrumBox
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private var crownFlintSecondarySpectrumBox: some View {
        VStack(alignment: .leading, spacing: 8.0) {
            Text("CROWN vs FLINT SECONDARY SPECTRUM")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            HStack(spacing: 8.0) {
                Menu {
                    ForEach(OpticalGlassKind.allCases, id: \.self) { glass in
                        Button(glass.displayName) {
                            viewModel.updateCrownFlintComparison(
                                crown: glass,
                                flint: viewModel.selectedFlintComparisonGlass
                            )
                        }
                    }
                } label: {
                    pairPickerPill(
                        role: "CROWN (+)",
                        glass: viewModel.selectedCrownComparisonGlass
                    )
                }

                Menu {
                    ForEach(OpticalGlassKind.allCases, id: \.self) { glass in
                        Button(glass.displayName) {
                            viewModel.updateCrownFlintComparison(
                                crown: viewModel.selectedCrownComparisonGlass,
                                flint: glass
                            )
                        }
                    }
                } label: {
                    pairPickerPill(
                        role: "FLINT (-)",
                        glass: viewModel.selectedFlintComparisonGlass
                    )
                }
            }

            if let pair = viewModel.crownFlintComparison {
                VStack(alignment: .leading, spacing: 6.0) {
                    HStack(spacing: 8.0) {
                        TelemetryReadoutBadge(
                            label: "DELTA Vd",
                            value: String(format: "%.1f", pair.abbeDifference),
                            tone: pair.abbeDifference >= 15.0 ? .emerald : .coral
                        )
                        TelemetryReadoutBadge(
                            label: "SEC SPEC",
                            value: String(format: "%.5f", pair.secondarySpectrumFactor),
                            tone: abs(pair.secondarySpectrumFactor) < 0.0012 ? .emerald : .gold
                        )
                    }
                    Text(pair.engineeringNote)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                }
            }
        }
        .padding(10.0)
        .background(theme.colors.surfacePrimary.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 10.0, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
        }
    }

    private func pairPickerPill(role: String, glass: OpticalGlassKind) -> some View {
        HStack(spacing: 6.0) {
            VStack(alignment: .leading, spacing: 1.0) {
                Text(role)
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                Text(OpticsGlassVisualDescriptor.shortCode(for: glass))
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary, clampDynamicType: true)
            }
            Spacer(minLength: 2.0)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 11.0, weight: .semibold))
                .foregroundStyle(theme.colors.accentCyanReadable)
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 7.0)
        .frame(maxWidth: .infinity)
        .apsisTactileControlChrome(theme: theme, enforceMinimumTouchTarget: true)
    }

    private func renderDispersionCurves(
        in context: inout GraphicsContext,
        size: CGSize,
        profiles: [GlassDispersionProfile]
    ) {
        let insetL: CGFloat = 40.0
        let insetR: CGFloat = 14.0
        let insetT: CGFloat = 16.0
        let insetB: CGFloat = 24.0
        let plotW = max(20.0, size.width - insetL - insetR)
        let plotH = max(20.0, size.height - insetT - insetB)

        let allIndices = profiles.flatMap { $0.samples.map(\.refractiveIndex) }
        let minN = (allIndices.min() ?? 1.42) - 0.02
        let maxN = (allIndices.max() ?? 1.82) + 0.02
        let minLam = 400.0
        let maxLam = 700.0

        func mapPt(lam: Double, n: Double) -> CGPoint {
            let tx = (lam - minLam) / (maxLam - minLam)
            let ty = 1.0 - (n - minN) / max(1e-4, maxN - minN)
            return CGPoint(x: insetL + CGFloat(tx) * plotW, y: insetT + CGFloat(ty) * plotH)
        }

        // 绘制夫琅禾费光谱参考竖线（g, F, e, d, C）
        let lines: [(FraunhoferSpectralLine, Color)] = [
            (.gLine436, theme.colors.semanticViolet),
            (.fLine486, theme.colors.rayBlue),
            (.eLine546, theme.colors.rayGreen),
            (.dLine588, theme.colors.accentGold),
            (.cLine656, theme.colors.rayRed)
        ]
        for (line, color) in lines {
            let x = mapPt(lam: line.wavelengthNm, n: minN).x
            var vLine = Path()
            vLine.move(to: CGPoint(x: x, y: insetT))
            vLine.addLine(to: CGPoint(x: x, y: insetT + plotH))
            context.stroke(
                vLine,
                with: .color(color.opacity(0.45)),
                style: StrokeStyle(lineWidth: 1.0, dash: [3.0, 3.0])
            )
            let lbl = Text(line.symbol)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            context.draw(lbl, at: CGPoint(x: x, y: size.height - 8.0), anchor: .bottom)
        }

        // 绘制横向折射率基准网格
        for stepIdx in 0...3 {
            let nVal = minN + (maxN - minN) * (Double(stepIdx) / 3.0)
            let y = mapPt(lam: minLam, n: nVal).y
            var hLine = Path()
            hLine.move(to: CGPoint(x: insetL, y: y))
            hLine.addLine(to: CGPoint(x: insetL + plotW, y: y))
            context.stroke(hLine, with: .color(theme.colors.gridReticle.opacity(0.5)), lineWidth: 0.7)
            let txt = Text(String(format: "%.2f", nVal))
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundColor(theme.colors.inkMuted)
            context.draw(txt, at: CGPoint(x: insetL - 4.0, y: y), anchor: .trailing)
        }

        // 绘制六种玻璃的连续 Sellmeier 色散曲线
        for profile in profiles {
            let isSelected = focusedGlass == nil || focusedGlass == profile.glassKind
            let col = OpticsGlassVisualDescriptor.chartColor(for: profile.glassKind, in: theme)
            var path = Path()
            for (idx, ptSample) in profile.samples.enumerated() {
                let p = mapPt(lam: ptSample.wavelengthNm, n: ptSample.refractiveIndex)
                if idx == 0 {
                    path.move(to: p)
                } else {
                    path.addLine(to: p)
                }
            }
            context.stroke(
                path,
                with: .color(col.opacity(isSelected ? 0.94 : 0.18)),
                lineWidth: focusedGlass == profile.glassKind ? 2.6 : 1.7
            )
        }
    }
}
