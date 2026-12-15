import Foundation
import SwiftUI

/// 【职责说明】：渲染经典光学玻璃阿贝图（$n_d$ vs $V_d$ 逆序横轴）、相对部分色散图（$P_{g,F}$ vs $V_d$）与交互式斯涅耳折射/菲涅耳全内反射实验微台。
/// 【设计模式】：复合材料物理可视化组件（Optical Glass & Fresnel Lab View）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯渲染解耦原则，所有菲涅尔与色散数值计算统一通过 `OpticsLabViewModel` 门面代理完成。
public struct OpticalGlassCatalogAndAbbeMapView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    @State private var selectedGlass: OpticalGlassKind = .nBK7
    @State private var snellIncidenceDeg: Double = 30.0
    @State private var snellReverseAirExit: Bool = false

    /// 【业务意图】：构建肖特玻璃阿贝坐标图谱、异常部分色散图与斯涅耳折射微实验面板。
    /// 【边界条件】：默认展示 `N-BK7` 物性参数并预设 30 度空气入玻璃折射角（呼应 OPT-01）。
    /// 【副作用说明】：交互点选玻璃卡片与拖动入射角滑块更新局部视图状态并实时计算折射与反射率曲线。
    public init(viewModel: OpticsLabViewModel) {
        self.viewModel = viewModel
    }

    /// 【职责说明】：封装斯涅耳/菲涅耳界面曲线查询的复合变更键，触发声明式异步缓存刷新。
    /// 【设计模式】：等价查询值键（Value Query Key DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)，使 `.task(id:)` 精确感知材质、入射角与光路方向变化。
    private struct FresnelQueryKey: Equatable {
        let glass: OpticalGlassKind
        let incidenceDeg: Double
        let reverseAirExit: Bool
    }

    /// 渲染阿贝坐标散点图、反常部分色散图谱及菲涅耳偏振反射/全内反射交互卡。
    public var body: some View {
        let profiles = viewModel.dispersionProfiles
        let queryKey = FresnelQueryKey(
            glass: selectedGlass,
            incidenceDeg: snellIncidenceDeg,
            reverseAirExit: snellReverseAirExit
        )

        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            if !profiles.isEmpty {
                abbeGlassMapCard(profiles: profiles)
                partialDispersionAnomalyCard(profiles: profiles)
            }

            snellAndFresnelMicroBenchCard
        }
        .task(id: queryKey) {
            viewModel.refreshGlassFresnelCurve(
                glass: selectedGlass,
                incidenceDeg: snellIncidenceDeg,
                reverseAirExit: snellReverseAirExit
            )
        }
    }

    // MARK: - 1. 经典肖特 $n_d$ vs $V_d$ 阿贝图谱（横轴按光学惯例左高右低）

    @ViewBuilder
    private func abbeGlassMapCard(profiles: [GlassDispersionProfile]) -> some View {
        if let activeProfile = profiles.first(where: { $0.glassKind == selectedGlass }) ?? profiles.first {
            VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        abbeHeaderText
                        Spacer()
                        glassCodeBadge(profile: activeProfile)
                    }
                    VStack(alignment: .leading, spacing: 6.0) {
                        abbeHeaderText
                        glassCodeBadge(profile: activeProfile)
                    }
                }

                Canvas(rendersAsynchronously: false) { context, size in
                    renderAbbeDiagram(in: &context, size: size, profiles: profiles)
                }
                .apsisOpticsPlotCanvasFrame(height: 188.0, theme: theme)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.0) {
                    ForEach(profiles, id: \.glassKind) { profile in
                        let isSelected = profile.glassKind == selectedGlass
                        let tint = OpticsGlassVisualDescriptor.chartColor(for: profile.glassKind, in: theme)
                        Button {
                            selectedGlass = profile.glassKind
                        } label: {
                            HStack(spacing: 5.0) {
                                Circle().fill(tint).frame(width: 7.0, height: 7.0)
                                Text(OpticsGlassVisualDescriptor.shortCode(for: profile.glassKind))
                                    .apsisTextStyle(
                                        .badgeCounter,
                                        color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                                        clampDynamicType: true
                                    )
                            }
                            .apsisOpticsSelectablePillChrome(isSelected: isSelected, accentColor: tint, theme: theme)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            selectedGlassMetricsGrid(profile: activeProfile)
            }
            .padding(theme.layout.spacingMD)
            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        }
    }

    private var abbeHeaderText: some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("SCHOTT ABBE GLASS MAP (nd vs Vd)")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
            Text("Low-dispersion crowns sit left (high Vd); dense flints sit upper-right")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
        }
    }

    private func glassCodeBadge(profile: GlassDispersionProfile) -> some View {
        Text("CODE \(profile.internationalCode) · \(OpticsGlassVisualDescriptor.familyBadge(for: profile.glassKind))")
            .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            .padding(.horizontal, 8.0)
            .padding(.vertical, 4.0)
            .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
    }

    private func renderAbbeDiagram(
        in context: inout GraphicsContext,
        size: CGSize,
        profiles: [GlassDispersionProfile]
    ) {
        let insetL: CGFloat = 40.0
        let insetR: CGFloat = 16.0
        let insetT: CGFloat = 16.0
        let insetB: CGFloat = 26.0
        let plotW = max(20.0, size.width - insetL - insetR)
        let plotH = max(20.0, size.height - insetT - insetB)

        // 阿贝图经典轴：Vd 从 102（左）递减至 20（右），nd 从 1.40（底）增至 1.84（顶）
        let maxVd = 102.0
        let minVd = 20.0
        let minNd = 1.40
        let maxNd = 1.84

        func mapPoint(vd: Double, nd: Double) -> CGPoint {
            let tx = (maxVd - vd) / (maxVd - minVd)
            let ty = 1.0 - (nd - minNd) / (maxNd - minNd)
            return CGPoint(x: insetL + CGFloat(tx) * plotW, y: insetT + CGFloat(ty) * plotH)
        }

        // 垂直分界虚线（Crown / Flint 边界 Vd = 50）
        let boundaryX = mapPoint(vd: 50.0, nd: minNd).x
        var boundaryPath = Path()
        boundaryPath.move(to: CGPoint(x: boundaryX, y: insetT))
        boundaryPath.addLine(to: CGPoint(x: boundaryX, y: insetT + plotH))
        context.stroke(
            boundaryPath,
            with: .color(theme.colors.accentGold.opacity(0.42)),
            style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 3.0])
        )

        // 坐标网格线
        for vdTick in [100.0, 80.0, 60.0, 40.0, 20.0] {
            let x = mapPoint(vd: vdTick, nd: minNd).x
            var vGrid = Path()
            vGrid.move(to: CGPoint(x: x, y: insetT))
            vGrid.addLine(to: CGPoint(x: x, y: insetT + plotH))
            context.stroke(vGrid, with: .color(theme.colors.gridReticle.opacity(0.45)), lineWidth: 0.7)
            let lbl = Text(String(format: "V%.0f", vdTick))
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundColor(theme.colors.inkMuted)
            context.draw(lbl, at: CGPoint(x: x, y: size.height - 8.0), anchor: .bottom)
        }

        for ndTick in [1.45, 1.55, 1.65, 1.75] {
            let y = mapPoint(vd: maxVd, nd: ndTick).y
            var hGrid = Path()
            hGrid.move(to: CGPoint(x: insetL, y: y))
            hGrid.addLine(to: CGPoint(x: insetL + plotW, y: y))
            context.stroke(hGrid, with: .color(theme.colors.gridReticle.opacity(0.45)), lineWidth: 0.7)
            let lbl = Text(String(format: "%.2f", ndTick))
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundColor(theme.colors.inkMuted)
            context.draw(lbl, at: CGPoint(x: insetL - 4.0, y: y), anchor: .trailing)
        }

        // 绘制所有玻璃坐标点及缩写标号
        for profile in profiles {
            let pt = mapPoint(vd: profile.abbeVd, nd: profile.indexNd)
            let isSelected = profile.glassKind == selectedGlass
            let color = OpticsGlassVisualDescriptor.chartColor(for: profile.glassKind, in: theme)
            let radius: CGFloat = isSelected ? 6.5 : 4.5

            if isSelected {
                let haloR: CGFloat = 11.5
                context.fill(
                    Path(ellipseIn: CGRect(x: pt.x - haloR, y: pt.y - haloR, width: haloR * 2.0, height: haloR * 2.0)),
                    with: .color(color.opacity(0.28))
                )
            }

            let dotRect = CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2.0, height: radius * 2.0)
            context.fill(Path(ellipseIn: dotRect), with: .color(color))

            let shortLbl = Text(OpticsGlassVisualDescriptor.shortCode(for: profile.glassKind))
                .font(.system(size: isSelected ? 9.5 : 8.5, weight: isSelected ? .bold : .semibold, design: .monospaced))
                .foregroundColor(isSelected ? theme.colors.inkPrimary : theme.colors.inkSecondary)
            context.draw(shortLbl, at: CGPoint(x: pt.x, y: pt.y - radius - 3.0), anchor: .bottom)
        }
    }

    private func selectedGlassMetricsGrid(profile: GlassDispersionProfile) -> some View {
        let midSample = profile.samples.min(by: { abs($0.wavelengthNm - 587.5) < abs($1.wavelengthNm - 587.5) })
        let items: [TelemetryItem] = [
            TelemetryItem(
                id: "glass.nd",
                label: "d-Line Index (587.6 nm)",
                value: String(format: "%.5f", profile.indexNd),
                tone: .cyan
            ),
            TelemetryItem(
                id: "glass.fc",
                label: "F - C Dispersion Span",
                value: String(format: "%.5f", profile.indexNF - profile.indexNC),
                unit: String(format: "Vd %.2f", profile.abbeVd),
                tone: .gold
            ),
            TelemetryItem(
                id: "glass.pgf",
                label: "Partial Dispersion Pg,F",
                value: String(format: "%.4f", profile.partialDispersionPgF),
                unit: String(format: "Delta %+.4f", profile.anomalousDeltaPgF),
                tone: abs(profile.anomalousDeltaPgF) > 0.01 ? .emerald : .neutral
            ),
            TelemetryItem(
                id: "glass.gvd",
                label: "Group Velocity Disp.",
                value: String(format: "%.1f", midSample?.groupVelocityDispersionFs2PerMm ?? 0.0),
                unit: "fs²/mm",
                tone: .violet
            ),
            TelemetryItem(
                id: "glass.cauchy",
                label: "Cauchy Max Residual",
                value: String(format: "%.2e", profile.cauchyApproximation.maxVisibleBandResidual),
                unit: "vs Sellmeier",
                tone: .neutral
            )
        ]

        return TelemetryGridSection(
            title: "\(profile.displayName.uppercased()) PROPERTIES",
            items: items,
            badgeText: String(format: "%.2f g/cm³", profile.glassKind.densityGramsPerCm3)
        )
    }

    // MARK: - 2. 相对部分色散 $P_{g,F}$ vs $V_d$ 萤石反常色散曲线图

    private func partialDispersionAnomalyCard(profiles: [GlassDispersionProfile]) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("ANOMALOUS PARTIAL DISPERSION (Pg,F vs Vd)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Text("CaF2 floats well above the Schott Normal Line, enabling 3-color APO triplets")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            }

            Canvas(rendersAsynchronously: false) { context, size in
                renderPartialDispersionPlot(in: &context, size: size, profiles: profiles)
            }
            .apsisOpticsPlotCanvasFrame(height: 164.0, theme: theme)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func renderPartialDispersionPlot(
        in context: inout GraphicsContext,
        size: CGSize,
        profiles: [GlassDispersionProfile]
    ) {
        let insetL: CGFloat = 42.0
        let insetR: CGFloat = 16.0
        let insetT: CGFloat = 16.0
        let insetB: CGFloat = 24.0
        let plotW = max(20.0, size.width - insetL - insetR)
        let plotH = max(20.0, size.height - insetT - insetB)

        let minVd = 20.0
        let maxVd = 102.0
        let minP = 0.51
        let maxP = 0.63

        func mapPt(vd: Double, p: Double) -> CGPoint {
            let tx = (vd - minVd) / (maxVd - minVd)
            let ty = 1.0 - (p - minP) / (maxP - minP)
            return CGPoint(x: insetL + CGFloat(tx) * plotW, y: insetT + CGFloat(ty) * plotH)
        }

        // 肖特正常玻璃基准线 Pg,F_normal = 0.6438 - 0.001682 * Vd
        let normalStart = mapPt(vd: minVd, p: 0.6438 - 0.001682 * minVd)
        let normalEnd = mapPt(vd: maxVd, p: 0.6438 - 0.001682 * maxVd)
        var normalLine = Path()
        normalLine.move(to: normalStart)
        normalLine.addLine(to: normalEnd)
        context.stroke(
            normalLine,
            with: .color(theme.colors.inkMuted.opacity(0.8)),
            style: StrokeStyle(lineWidth: 1.3, dash: [5.0, 3.0])
        )

        let lineCaption = Text("Schott Normal Line")
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .foregroundColor(theme.colors.inkMuted)
        context.draw(lineCaption, at: CGPoint(x: insetL + plotW * 0.52, y: normalStart.y - 4.0), anchor: .bottom)

        for pTick in [0.52, 0.56, 0.60] {
            let y = mapPt(vd: minVd, p: pTick).y
            var hLine = Path()
            hLine.move(to: CGPoint(x: insetL, y: y))
            hLine.addLine(to: CGPoint(x: insetL + plotW, y: y))
            context.stroke(hLine, with: .color(theme.colors.gridReticle.opacity(0.45)), lineWidth: 0.7)
            let txt = Text(String(format: "%.2f", pTick))
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundColor(theme.colors.inkMuted)
            context.draw(txt, at: CGPoint(x: insetL - 4.0, y: y), anchor: .trailing)
        }

        for profile in profiles {
            let pt = mapPt(vd: profile.abbeVd, p: profile.partialDispersionPgF)
            let normP = 0.6438 - 0.001682 * profile.abbeVd
            let normPt = mapPt(vd: profile.abbeVd, p: normP)
            let col = OpticsGlassVisualDescriptor.chartColor(for: profile.glassKind, in: theme)

            // 绘制各玻璃偏离正常线的垂直 Delta Pg,F 矢线
            var deltaStem = Path()
            deltaStem.move(to: normPt)
            deltaStem.addLine(to: pt)
            context.stroke(deltaStem, with: .color(col.opacity(0.65)), lineWidth: 1.2)

            let r: CGFloat = profile.glassKind == .caF2 || profile.glassKind == selectedGlass ? 5.5 : 4.2
            context.fill(
                Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2.0, height: r * 2.0)),
                with: .color(col)
            )
            let lbl = Text(OpticsGlassVisualDescriptor.shortCode(for: profile.glassKind))
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundColor(theme.colors.inkPrimary)
            context.draw(lbl, at: CGPoint(x: pt.x, y: pt.y - r - 2.0), anchor: .bottom)
        }
    }

    // MARK: - 3. 斯涅耳定律、布儒斯特角与菲涅耳全内反射互动微实验台（OPT-01 核心物理）

    @ViewBuilder
    private var snellAndFresnelMicroBenchCard: some View {
        let nGlass = selectedGlass.referenceIndexNd
        let n1 = snellReverseAirExit ? nGlass : 1.0
        let n2 = snellReverseAirExit ? 1.0 : nGlass

        if let fresnelResult = viewModel.cachedGlassFresnelCurve {
            let fresnel = fresnelResult.activeMetrics

            VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        snellHeaderText(n1: n1, n2: n2)
                        Spacer()
                        directionTogglePill
                    }
                    VStack(alignment: .leading, spacing: 6.0) {
                        snellHeaderText(n1: n1, n2: n2)
                        directionTogglePill
                    }
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: theme.layout.spacingSM) {
                        snellRayDiagramCanvas(fresnelResult: fresnelResult, n1: n1, n2: n2)
                        fresnelPolarizationCurveCanvas(fresnelResult: fresnelResult)
                    }

                    VStack(spacing: theme.layout.spacingSM) {
                        snellRayDiagramCanvas(fresnelResult: fresnelResult, n1: n1, n2: n2)
                        fresnelPolarizationCurveCanvas(fresnelResult: fresnelResult)
                    }
                }

                DeltaVThrottleSlider(
                    title: "Incidence Angle (theta_1)",
                    value: $snellIncidenceDeg,
                    range: 0.0...85.0,
                    step: 1.0,
                    unitSymbol: "°",
                    negativePoleLabel: "NORMAL 0°",
                    positivePoleLabel: "GRAZING 85°",
                    detentValue: 30.0,
                    decimalPlaces: 1,
                    showPlusSignForPositive: false
                )

                HStack(spacing: 8.0) {
                    TelemetryReadoutBadge(
                        label: fresnel.isTotalInternalReflection ? "TIR LOCK" : "REFRACTED",
                        value: fresnel.isTotalInternalReflection
                            ? "100% Refl"
                            : String(format: "%.2f°", fresnel.refractionAngleDeg ?? 0.0),
                        tone: fresnel.isTotalInternalReflection ? .coral : .cyan
                    )
                    TelemetryReadoutBadge(
                        label: "BREWSTER",
                        value: String(format: "%.1f°", fresnel.brewsterAngleDeg),
                        tone: .gold
                    )
                    TelemetryReadoutBadge(
                        label: "CRITICAL",
                        value: snellReverseAirExit ? String(format: "%.1f°", fresnel.criticalAngleDeg) : "None",
                        tone: .violet
                    )
                }
            }
            .padding(theme.layout.spacingMD)
            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        }
    }

    private func snellHeaderText(n1: Double, n2: Double) -> some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("SNELL REFRACTION & FRESNEL TIR BENCH")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
            Text(String(format: "n1 = %.4f -> n2 = %.4f (%@)", n1, n2, OpticsGlassVisualDescriptor.shortCode(for: selectedGlass)))
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                .monospacedDigit()
        }
    }

    private var directionTogglePill: some View {
        Button {
            snellReverseAirExit.toggle()
        } label: {
            Text(snellReverseAirExit ? "Glass -> Air" : "Air -> Glass")
                .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                .padding(.horizontal, 10.0)
                .padding(.vertical, 6.0)
                .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Toggle Snell Interface Direction")
    }

    private func snellRayDiagramCanvas(
        fresnelResult: OpticsFresnelCurveResult,
        n1: Double,
        n2: Double
    ) -> some View {
        let fresnel = fresnelResult.activeMetrics
        return Canvas(rendersAsynchronously: false) { context, size in
            let midX = size.width * 0.5
            let midY = size.height * 0.5
            let glassRect = CGRect(x: 0.0, y: snellReverseAirExit ? 0.0 : midY, width: size.width, height: midY)
            let glassColor = OpticsGlassVisualDescriptor.chartColor(for: selectedGlass, in: theme)
            context.fill(Path(glassRect), with: .color(glassColor.opacity(0.18)))

            // 界面水平线与垂直法线
            var interfacePath = Path()
            interfacePath.move(to: CGPoint(x: 8.0, y: midY))
            interfacePath.addLine(to: CGPoint(x: size.width - 8.0, y: midY))
            context.stroke(interfacePath, with: .color(theme.colors.inkSecondary), lineWidth: 1.4)

            var normalPath = Path()
            normalPath.move(to: CGPoint(x: midX, y: 10.0))
            normalPath.addLine(to: CGPoint(x: midX, y: size.height - 10.0))
            context.stroke(
                normalPath,
                with: .color(theme.colors.gridReticle),
                style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 3.0])
            )

            let rayLen = min(size.width, size.height) * 0.42
            let theta1Rad = AngleHelper.degreesToRadians(snellIncidenceDeg)
            let hitPt = CGPoint(x: midX, y: midY)
            let startPt = CGPoint(
                x: midX - CGFloat(sin(theta1Rad)) * rayLen,
                y: midY - CGFloat(cos(theta1Rad)) * rayLen
            )

            var incident = Path()
            incident.move(to: startPt)
            incident.addLine(to: hitPt)
            context.stroke(incident, with: .color(theme.colors.accentGold), lineWidth: 2.2)

            // 局部镜面菲涅耳反射光线
            let reflectedPt = CGPoint(
                x: midX + CGFloat(sin(theta1Rad)) * rayLen,
                y: midY - CGFloat(cos(theta1Rad)) * rayLen
            )
            var reflected = Path()
            reflected.move(to: hitPt)
            reflected.addLine(to: reflectedPt)
            let reflAlpha = fresnel.isTotalInternalReflection ? 0.96 : max(0.18, fresnel.averageReflectance * 1.4)
            context.stroke(
                reflected,
                with: .color(fresnel.isTotalInternalReflection ? theme.colors.semanticCoral : theme.colors.inkSecondary.opacity(reflAlpha)),
                lineWidth: fresnel.isTotalInternalReflection ? 2.4 : 1.4
            )

            // 透射折射光线（未发生全反射时绘制）
            if let theta2Deg = fresnel.refractionAngleDeg {
                let theta2Rad = AngleHelper.degreesToRadians(theta2Deg)
                let refractedPt = CGPoint(
                    x: midX + CGFloat(sin(theta2Rad)) * rayLen,
                    y: midY + CGFloat(cos(theta2Rad)) * rayLen
                )
                var refracted = Path()
                refracted.move(to: hitPt)
                refracted.addLine(to: refractedPt)
                context.stroke(refracted, with: .color(theme.colors.accentCyan), lineWidth: 2.2)
            }

            let mediaTop = Text(String(format: "n1 = %.3f", n1))
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .foregroundColor(theme.colors.inkMuted)
            let mediaBot = Text(String(format: "n2 = %.3f", n2))
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .foregroundColor(theme.colors.inkMuted)
            context.draw(mediaTop, at: CGPoint(x: 10.0, y: 12.0), anchor: .topLeading)
            context.draw(mediaBot, at: CGPoint(x: 10.0, y: size.height - 10.0), anchor: .bottomLeading)
        }
        .apsisOpticsPlotCanvasFrame(height: 150.0, theme: theme)
    }

    private func fresnelPolarizationCurveCanvas(
        fresnelResult: OpticsFresnelCurveResult
    ) -> some View {
        let activeMetrics = fresnelResult.activeMetrics
        return Canvas(rendersAsynchronously: false) { context, size in
            let insetL: CGFloat = 28.0
            let insetR: CGFloat = 10.0
            let insetT: CGFloat = 14.0
            let insetB: CGFloat = 22.0
            let w = max(20.0, size.width - insetL - insetR)
            let h = max(20.0, size.height - insetT - insetB)

            func pt(deg: Double, r: Double) -> CGPoint {
                let x = insetL + CGFloat(deg / 90.0) * w
                let y = insetT + CGFloat(1.0 - min(1.0, max(0.0, r))) * h
                return CGPoint(x: x, y: y)
            }

            var rsPath = Path()
            var rpPath = Path()
            for (idx, sample) in fresnelResult.curvePoints.enumerated() {
                let pS = pt(deg: sample.incidenceAngleDeg, r: sample.reflectanceS)
                let pP = pt(deg: sample.incidenceAngleDeg, r: sample.reflectanceP)
                if idx == 0 {
                    rsPath.move(to: pS)
                    rpPath.move(to: pP)
                } else {
                    rsPath.addLine(to: pS)
                    rpPath.addLine(to: pP)
                }
            }

            context.stroke(rsPath, with: .color(theme.colors.accentCyan), lineWidth: 1.7)
            context.stroke(rpPath, with: .color(theme.colors.accentGold), lineWidth: 1.7)

            // 当前入射角竖标线
            let curX = pt(deg: snellIncidenceDeg, r: 0.0).x
            var marker = Path()
            marker.move(to: CGPoint(x: curX, y: insetT))
            marker.addLine(to: CGPoint(x: curX, y: insetT + h))
            context.stroke(
                marker,
                with: .color(activeMetrics.isTotalInternalReflection ? theme.colors.semanticCoral : theme.colors.inkPrimary),
                style: StrokeStyle(lineWidth: 1.2, dash: [3.0, 2.0])
            )

            let legend = Text("Rs (Cyan) · Rp (Gold = 0 at Brewster)")
                .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                .foregroundColor(theme.colors.inkMuted)
            context.draw(legend, at: CGPoint(x: size.width * 0.5, y: size.height - 6.0), anchor: .bottom)
        }
        .apsisOpticsPlotCanvasFrame(height: 150.0, theme: theme)
    }
}
