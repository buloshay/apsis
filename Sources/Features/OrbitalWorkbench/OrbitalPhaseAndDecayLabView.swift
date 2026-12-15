import SwiftUI

/// 【职责说明】：渲染开普勒速度矢端图（Hodograph）、初始轨道六根数可撤销雕刻器、近地大气衰减演化曲线及潮汐洛希撕裂区带图示。
/// 【设计模式】：复合实验室子视图（Composite Phase-Space & Perturbation Lab View）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英语 UI 规范，所有轨道根数调节严格接入 `CommandHistoryStack` 撤销历史。
public struct OrbitalPhaseAndDecayLabView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OrbitalWorkbenchViewModel

    /// 【业务意图】：初始化相空间矢端图、轨道雕刻与摄动衰减专题视图。
    /// 【边界条件】：绑定共享视图模型。
    /// 【副作用说明】：无。
    public init(viewModel: OrbitalWorkbenchViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染速度矢端图、六根数雕塑控制器、低轨衰减寿命图与潮汐洛希极限区带仪。
    ///
    /// - 【业务意图】：以物理几何图谱深化学习者对椭圆速度轨迹圆、临界倾角与潮汐环带形成的直观洞察。
    /// - 【边界条件】：对非地球中心天体安全隐藏仅地球适用的大气阻力曲线而保留洛希与矢端图。
    /// - 【副作用说明】：六根数滑块与旋钮操作会写入命令历史栈。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            initialOrbitSculptorCard

            if let result = viewModel.simulationResult {
                velocityHodographCard(result: result)
            }

            if let decayReport = viewModel.orbitalDecayReport {
                atmosphericDecayCard(report: decayReport)
            }

            if let roche = viewModel.rocheBalanceSnapshot {
                rocheTidalZoneCard(snapshot: roche)
            }
        }
    }

    // MARK: - 1. Initial Orbit Sculptor (Undoable CommandHistoryStack)

    private var initialOrbitSculptorCard: some View {
        let elements = viewModel.workbenchState.missionProfile.initialElements
        let body = viewModel.activeCentralBody
        let isHelio = body.id == "sun"

        let eccBinding = Binding<Double>(
            get: { viewModel.workbenchState.missionProfile.initialElements.eccentricity },
            set: { viewModel.updateInitialEccentricity($0) }
        )
        let incBinding = Binding<Double>(
            get: { AngleHelper.radiansToDegrees(viewModel.workbenchState.missionProfile.initialElements.inclinationRad) },
            set: { viewModel.updateInitialInclinationDeg($0) }
        )
        let argPeBinding = Binding<Double>(
            get: { AngleHelper.radiansToDegrees(viewModel.workbenchState.missionProfile.initialElements.argumentOfPeriapsisRad) },
            set: { viewModel.updateInitialArgumentOfPeriapsisDeg($0) }
        )
        let smaKmBinding = Binding<Double>(
            get: { viewModel.workbenchState.missionProfile.initialElements.semiMajorAxisMeters / 1_000.0 },
            set: { viewModel.updateInitialSemiMajorAxisKm($0) }
        )

        let minSmaKm = (body.equatorialRadiusMeters + 250_000.0) / 1_000.0
        let maxSmaKm = isHelio ? 900_000_000.0 : max(minSmaKm * 8.0, 50_000.0)
        let smaStep = isHelio ? 5_000_000.0 : 250.0

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("KEPLERIAN ORBIT SCULPTOR (UNDOABLE)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                Text("e = \(String(format: "%.2f", elements.eccentricity))")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            }

            DeltaVThrottleSlider(
                title: "Initial Eccentricity (e)",
                value: eccBinding,
                range: 0.0...0.92,
                step: 0.02,
                unitSymbol: "",
                negativePoleLabel: "CIRCULAR (0.0)",
                positivePoleLabel: "STRETCHED (0.92)",
                detentValue: nil,
                decimalPlaces: 2,
                showPlusSignForPositive: false
            )

            DeltaVThrottleSlider(
                title: "Semi-Major Axis (a)",
                value: smaKmBinding,
                range: minSmaKm...maxSmaKm,
                step: smaStep,
                unitSymbol: "km",
                negativePoleLabel: "LOW ORBIT",
                positivePoleLabel: "HIGH APOAPSIS",
                detentValue: nil,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    inclinationDial(binding: incBinding, diameter: 136.0)
                    argPeriapsisDial(binding: argPeBinding, diameter: 136.0)
                }

                VStack(spacing: theme.layout.spacingXS) {
                    inclinationDial(binding: incBinding, diameter: 148.0)
                    argPeriapsisDial(binding: argPeBinding, diameter: 148.0)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: true)
    }

    private func inclinationDial(binding: Binding<Double>, diameter: CGFloat) -> some View {
        OrbitalDialControl(
            title: "Inclination (i)",
            subtitle: "63.4° Molniya · 98.2° SSO",
            value: binding,
            range: 0.0...180.0,
            step: 0.5,
            fineStep: 0.5,
            wrapsAround: false,
            unitSymbol: "°",
            decimalPlaces: 1,
            diameter: diameter
        )
    }

    private func argPeriapsisDial(binding: Binding<Double>, diameter: CGFloat) -> some View {
        OrbitalDialControl(
            title: "Arg. of Periapsis (ω)",
            subtitle: "Rotate major axis",
            value: binding,
            range: 0.0...360.0,
            step: 5.0,
            fineStep: 1.0,
            wrapsAround: true,
            unitSymbol: "°",
            decimalPlaces: 0,
            diameter: diameter
        )
    }

    // MARK: - 2. Hamilton Velocity Hodograph (Pure SwiftUI Canvas)

    private func velocityHodographCard(result: OrbitalSimulationResult) -> some View {
        let samples = result.samples
        let activeSample = viewModel.activeTrajectorySample

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("HAMILTON VELOCITY HODOGRAPH (VX vs VY)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                Text("e = \(String(format: "%.2f", result.finalElements.eccentricity))")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
            }

            if samples.count >= 4 {
                Canvas(rendersAsynchronously: false) { context, size in
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                    let maxV = max(
                        100.0,
                        samples.map(\.velocityMetersPerSecond.magnitude).max() ?? 1_000.0
                    ) * 1.15
                    let scale = Double(min(size.width, size.height) * 0.42) / maxV

                    // 坐标轴十字准线
                    var cross = Path()
                    cross.move(to: CGPoint(x: 12.0, y: center.y))
                    cross.addLine(to: CGPoint(x: size.width - 12.0, y: center.y))
                    cross.move(to: CGPoint(x: center.x, y: 12.0))
                    cross.addLine(to: CGPoint(x: center.x, y: size.height - 12.0))
                    context.stroke(
                        cross,
                        with: .color(theme.colors.gridReticle.opacity(0.55)),
                        style: StrokeStyle(lineWidth: 0.75, dash: [3.0, 3.0])
                    )

                    // 速度矢端轨道曲线（开普勒闭合轨上速度端点的轨迹恒为严格正圆！）
                    var hodoPath = Path()
                    for (idx, s) in samples.enumerated() {
                        let p2 = OrbitalViewportTransform.project3DToPlane(s.velocityMetersPerSecond, tiltRadians: 0.0)
                        let pt = CGPoint(
                            x: center.x + CGFloat(p2.x * scale),
                            y: center.y - CGFloat(p2.y * scale)
                        )
                        if idx == 0 {
                            hodoPath.move(to: pt)
                        } else {
                            hodoPath.addLine(to: pt)
                        }
                    }
                    context.stroke(
                        hodoPath,
                        with: .color(theme.colors.accentCyan),
                        style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                    )

                    // 游标当前瞬间速度矢量箭头
                    if let active = activeSample {
                        let p2 = OrbitalViewportTransform.project3DToPlane(active.velocityMetersPerSecond, tiltRadians: 0.0)
                        let tip = CGPoint(
                            x: center.x + CGFloat(p2.x * scale),
                            y: center.y - CGFloat(p2.y * scale)
                        )
                        var vecLine = Path()
                        vecLine.move(to: center)
                        vecLine.addLine(to: tip)
                        context.stroke(vecLine, with: .color(theme.colors.accentGold), lineWidth: 2.0)

                        let tipRect = CGRect(x: tip.x - 4.5, y: tip.y - 4.5, width: 9.0, height: 9.0)
                        context.fill(Path(ellipseIn: tipRect), with: .color(theme.colors.accentGold))
                        context.stroke(Path(ellipseIn: tipRect), with: .color(theme.colors.onAccentInk), lineWidth: 1.2)
                    }
                }
                .frame(height: 156.0)
                .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
            }

            Text("Every Keplerian ellipse traces an off-center circle in velocity space whose offset grows proportionally with eccentricity.")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - 3. Atmospheric Drag Decay & US76 Lifetime Curve

    private func atmosphericDecayCard(report: OrbitalDecayLifetimeReport) -> some View {
        let bBinding = Binding<Double>(
            get: { viewModel.activePerturbationModel.ballisticCoefficientM2PerKg },
            set: { viewModel.updateBallisticCoefficient($0) }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("US76 ATMOSPHERIC DRAG & REENTRY LIFETIME")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                Text(report.didReenterWithinHorizon ? "REENTRY \(Int(report.estimatedLifetimeDays))d" : "> \(Int(report.estimatedLifetimeDays))d")
                    .apsisTextStyle(
                        .badgeCounter,
                        color: report.didReenterWithinHorizon ? theme.colors.semanticCoralReadable : theme.colors.semanticEmeraldReadable,
                        clampDynamicType: true
                    )
            }

            if report.samples.count >= 2 {
                Canvas(rendersAsynchronously: false) { context, size in
                    let insetX: CGFloat = 12.0
                    let insetY: CGFloat = 14.0
                    let plotW = max(20.0, size.width - insetX * 2.0)
                    let plotH = max(20.0, size.height - insetY * 2.0)

                    let maxDays = max(1.0, report.samples.last?.elapsedDays ?? 1.0)
                    let maxAlt = max(report.reentryAltitudeMeters + 50_000.0, report.initialAltitudeMeters)
                    let minAlt = max(0.0, report.reentryAltitudeMeters * 0.75)
                    let altSpan = max(10_000.0, maxAlt - minAlt)

                    func pt(for sample: OrbitalDecaySample) -> CGPoint {
                        let xf = sample.elapsedDays / maxDays
                        let yf = (sample.altitudeMeters - minAlt) / altSpan
                        return CGPoint(
                            x: insetX + CGFloat(xf) * plotW,
                            y: insetY + (1.0 - CGFloat(yf)) * plotH
                        )
                    }

                    // 100 km 卡门线再入警示线
                    let karmanY = insetY + (1.0 - CGFloat((report.reentryAltitudeMeters - minAlt) / altSpan)) * plotH
                    var karman = Path()
                    karman.move(to: CGPoint(x: insetX, y: karmanY))
                    karman.addLine(to: CGPoint(x: insetX + plotW, y: karmanY))
                    context.stroke(
                        karman,
                        with: .color(theme.colors.semanticCoral.opacity(0.65)),
                        style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0])
                    )

                    var curve = Path()
                    for (idx, sample) in report.samples.enumerated() {
                        let p = pt(for: sample)
                        if idx == 0 { curve.move(to: p) } else { curve.addLine(to: p) }
                    }
                    context.stroke(
                        curve,
                        with: .color(report.didReenterWithinHorizon ? theme.colors.semanticCoral : theme.colors.accentCyan),
                        lineWidth: 2.1
                    )
                }
                .frame(height: 122.0)
                .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
            }

            DeltaVThrottleSlider(
                title: "Ballistic Coefficient (Cd·A/m)",
                value: bBinding,
                range: 0.005...0.100,
                step: 0.002,
                unitSymbol: "m²/kg",
                negativePoleLabel: "DENSE DART",
                positivePoleLabel: "HIGH DRAG",
                detentValue: nil,
                decimalPlaces: 3,
                showPlusSignForPositive: false
            )

            TelemetryReadoutRow(
                item: TelemetryItem(
                    label: "Annual Station-Keeping Δv",
                    value: String(format: "%.1f", report.annualStationKeepingDeltaVMetersPerSec),
                    unit: "m/s/yr",
                    tone: .gold
                ),
                showsBottomHairline: false
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - 4. Tidal Roche Disruption Zone Diagram (ORB-06)

    private func rocheTidalZoneCard(snapshot: OrbitalRocheBalanceSnapshot) -> some View {
        let densityBinding = Binding<Double>(
            get: { viewModel.rocheSatelliteDensityGPerCm3 },
            set: { viewModel.updateRocheSatelliteDensity($0) }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("TIDAL ROCHE DISRUPTION ZONE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                Text(snapshot.isInsideFluidRocheZone ? "RING DISRUPTION" : "MOON STABLE")
                    .apsisTextStyle(
                        .badgeCounter,
                        color: snapshot.isInsideFluidRocheZone ? theme.colors.semanticCoralReadable : theme.colors.semanticEmeraldReadable,
                        clampDynamicType: true
                    )
            }

            Canvas(rendersAsynchronously: false) { context, size in
                let maxMult = max(4.0, snapshot.fluidRocheMultiple * 1.45, min(7.0, snapshot.currentPeriapsisMultiple * 1.15))
                let leftX: CGFloat = 24.0
                let spanW = max(40.0, size.width - leftX - 18.0)
                let midY = size.height * 0.52

                func xForMultiple(_ m: Double) -> CGFloat {
                    let frac = min(1.0, max(0.0, m / maxMult))
                    return leftX + CGFloat(frac) * spanW
                }

                // 刚体潮汐极区 + 流体碎裂环带填充
                let rigidX = xForMultiple(snapshot.rigidRocheMultiple)
                let fluidX = xForMultiple(snapshot.fluidRocheMultiple)
                let bodyX = xForMultiple(1.0)

                let fluidBand = CGRect(x: bodyX, y: midY - 18.0, width: max(0.0, fluidX - bodyX), height: 36.0)
                context.fill(Path(fluidBand), with: .color(theme.colors.semanticCoral.opacity(theme.isDark ? 0.20 : 0.14)))

                let rigidBand = CGRect(x: bodyX, y: midY - 18.0, width: max(0.0, rigidX - bodyX), height: 36.0)
                context.fill(Path(rigidBand), with: .color(theme.colors.semanticCoral.opacity(theme.isDark ? 0.34 : 0.24)))

                // 主天体半径线、刚体/流体制界线及当前近拱点位置点
                let bodyRect = CGRect(x: leftX - 10.0, y: midY - 14.0, width: max(12.0, bodyX - leftX + 10.0), height: 28.0)
                context.fill(Path(roundedRect: bodyRect, cornerRadius: 6.0), with: .color(theme.colors.accentGold))

                for (xVal, col) in [(rigidX, theme.colors.semanticCoral), (fluidX, theme.colors.accentGold)] {
                    var rule = Path()
                    rule.move(to: CGPoint(x: xVal, y: midY - 24.0))
                    rule.addLine(to: CGPoint(x: xVal, y: midY + 24.0))
                    context.stroke(rule, with: .color(col), style: StrokeStyle(lineWidth: 1.5, dash: [3.0, 3.0]))
                }

                let periX = xForMultiple(snapshot.currentPeriapsisMultiple)
                let moonRect = CGRect(x: periX - 6.0, y: midY - 6.0, width: 12.0, height: 12.0)
                context.fill(Path(ellipseIn: moonRect), with: .color(theme.colors.accentCyan))
                context.stroke(Path(ellipseIn: moonRect), with: .color(theme.colors.onAccentInk), lineWidth: 1.4)
            }
            .frame(height: 82.0)
            .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

            DeltaVThrottleSlider(
                title: "Moon Bulk Density",
                value: densityBinding,
                range: 0.4...7.8,
                step: 0.1,
                unitSymbol: "g/cm³",
                negativePoleLabel: "ICY COMET (0.5)",
                positivePoleLabel: "IRON CORE (7.8)",
                detentValue: nil,
                decimalPlaces: 1,
                showPlusSignForPositive: false
            )

            TelemetryReadoutRow(
                item: TelemetryItem(
                    label: "Fluid Roche Limit (2.44×)",
                    value: String(format: "%.2f R", snapshot.fluidRocheMultiple),
                    unit: String(format: "Pe at %.2f R", snapshot.currentPeriapsisMultiple),
                    tone: snapshot.isInsideFluidRocheZone ? .coral : .emerald
                ),
                showsBottomHairline: false
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }
}
