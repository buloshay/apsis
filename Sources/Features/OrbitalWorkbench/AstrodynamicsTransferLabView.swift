import SwiftUI

/// 【职责说明】：交互式航天动力学专题实验室视图，提供行星际发射窗口相位图、木星引力弹弓矢量三角形、11.94 双椭圆拐点曲线与联合倾角优化器。
/// 【设计模式】：复合交互实验室视图（Composite Astrodynamics Lab View）。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与纯英语 UI 规范，全部解析求解均委托 `OrbitalWorkbenchViewModel` 与 `OrbitalSimulationFacade`，零 `View.body` 计算旁路。
public struct AstrodynamicsTransferLabView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OrbitalWorkbenchViewModel

    /// 【业务意图】：初始化航天动力学专题交互实验室视图。
    /// 【边界条件】：绑定共享轨道工作台视图模型以同步快速注入方案与缓存解析数据。
    /// 【副作用说明】：无。
    public init(viewModel: OrbitalWorkbenchViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染四大航天动力学解析实验室（星际窗口、引力弹弓、双椭圆拐点曲线及奥伯特与倾角三角优化）。
    ///
    /// - 【业务意图】：将模块二（`SPC-01` ~ `SPC-06`）高阶空间轨道工程规律转化为可触摸的矢量图示与实时曲线。
    /// - 【边界条件】：全部计算异常处理采用显式 `do/catch` 降级提示，零 `try?` 吞错。
    /// - 【副作用说明】：点击注入按钮将更新工作台脉冲节点并写入撤销历史栈。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            interplanetaryWindowCard
            gravityAssistSlingshotCard
            biEllipticCrossoverCurveCard
            planeChangeOptimizerCard
            oberthEnergyCurveCard
        }
    }

    // MARK: - 1. Interplanetary Synodic Launch Window Visualizer

    private var interplanetaryWindowCard: some View {
        let target = OrbitalBodyCatalog.body(id: viewModel.selectedTargetPlanetID) ?? OrbitalBodyCatalog.mars
        let targetPlanetBinding = Binding<String>(
            get: { viewModel.selectedTargetPlanetID },
            set: { viewModel.updateInterplanetaryParameters(targetPlanetID: $0) }
        )
        let parkingAltBinding = Binding<Double>(
            get: { viewModel.departureParkingAltKm },
            set: { viewModel.updateInterplanetaryParameters(parkingAltitudeKm: $0) }
        )

        let targetOptions: [PrecisionSegmentedOption<String>] = [
            PrecisionSegmentedOption(value: "venus", title: "Venus"),
            PrecisionSegmentedOption(value: "mars", title: "Mars"),
            PrecisionSegmentedOption(value: "jupiter", title: "Jupiter")
        ]

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("INTERPLANETARY LAUNCH WINDOW")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                if let win = viewModel.cachedInterplanetaryWindow {
                    Text("C3 \(String(format: "%.1f", win.characteristicEnergyC3Km2PerSec2)) km²/s²")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                }
            }

            PrecisionSegmentedControl(
                options: targetOptions,
                selection: targetPlanetBinding,
                accentTone: .gold,
                accessibilityTitle: "Interplanetary Destination Planet"
            )

            if let win = viewModel.cachedInterplanetaryWindow {
                interplanetaryGeometryCanvas(window: win, targetColorHex: target.accentHexColor)
                    .frame(height: 176.0)
                    .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

                DeltaVThrottleSlider(
                    title: "Earth Parking Altitude",
                    value: parkingAltBinding,
                    range: 180.0...1_200.0,
                    step: 25.0,
                    unitSymbol: "km",
                    negativePoleLabel: "DEEP OBERTH",
                    positivePoleLabel: "HIGH PARK",
                    detentValue: nil,
                    decimalPlaces: 0,
                    showPlusSignForPositive: false
                )

                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Synodic Window Interval",
                        value: String(format: "%.1f", win.synodicPeriodDays),
                        unit: "days",
                        tone: .cyan
                    )
                )
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Launch Target Phase Lead",
                        value: String(format: "%+.1f°", win.requiredPhaseAngleDeg),
                        unit: win.requiredPhaseAngleDeg >= 0 ? "ahead of Earth" : "behind Earth",
                        tone: .gold
                    )
                )
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "One-Way Cruise Duration",
                        value: String(format: "%.0f", win.transferTimeDays),
                        unit: "days",
                        tone: .neutral
                    )
                )
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "LEO Escape Injection Δv",
                        value: OrbitalFormattingHelpers.groupedInteger(win.parkingOrbitInjectionDeltaVMetersPerSec),
                        unit: "m/s",
                        tone: .emerald
                    )
                )
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Arrival Capture Δv",
                        value: OrbitalFormattingHelpers.groupedInteger(win.arrivalCaptureDeltaVMetersPerSec),
                        unit: "m/s",
                        tone: .violet
                    ),
                    showsBottomHairline: false
                )
            } else if let err = viewModel.interplanetaryWindowError {
                Text(err)
                    .apsisTextStyle(.captionMeta, color: theme.colors.semanticCoralReadable)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func interplanetaryGeometryCanvas(window: InterplanetaryLaunchWindow, targetColorHex: String) -> some View {
        let targetColor = Color(apsisHex: targetColorHex)
        let r1 = window.departureHeliocentricRadiusMeters
        let r2 = window.arrivalHeliocentricRadiusMeters
        let rMax = max(r1, r2)

        return Canvas(rendersAsynchronously: false) { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.52)
            let maxR = min(size.width, size.height) * 0.42
            // 对木星 5.2 AU 采用轻度压缩幂律映射以免内太阳地球轨道挤成原点
            func scaleRadius(_ meters: Double) -> CGFloat {
                let norm = max(0.05, meters / max(1.0, rMax))
                return maxR * CGFloat(pow(norm, 0.58))
            }

            let radDep = scaleRadius(r1)
            let radArr = scaleRadius(r2)

            // 出发与目标行星日心公转圈
            for (rPt, col) in [(radDep, theme.colors.accentCyan), (radArr, targetColor)] {
                let rect = CGRect(x: center.x - rPt, y: center.y - rPt, width: rPt * 2.0, height: rPt * 2.0)
                context.stroke(
                    Path(ellipseIn: rect),
                    with: .color(col.opacity(0.65)),
                    style: StrokeStyle(lineWidth: 1.2, dash: [4.0, 4.0])
                )
            }

            // 霍曼半椭圆转移轨道（从地球 -X 出发至目标 +X 抵达）
            let semiMajorPx = 0.5 * (radDep + radArr)
            let semiMinorPx = sqrt(radDep * radArr)
            let ellipseCenterX = center.x + (radArr - radDep) * 0.5
            let isOuter = r2 > r1

            var transferArc = Path()
            let steps = 48
            for i in 0...steps {
                let theta = Double.pi + (Double(i) / Double(steps)) * Double.pi
                let px = ellipseCenterX + CGFloat(cos(theta)) * (isOuter ? semiMajorPx : -semiMajorPx)
                let py = center.y + CGFloat(sin(theta)) * semiMinorPx
                let pt = CGPoint(x: px, y: py)
                if i == 0 {
                    transferArc.move(to: pt)
                } else {
                    transferArc.addLine(to: pt)
                }
            }
            context.stroke(
                transferArc,
                with: .color(theme.colors.accentGold),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
            )

            // 相位角扇区弧线（在出发瞬间目标行星超前角）
            let phaseRad = AngleHelper.degreesToRadians(window.requiredPhaseAngleDeg)
            let depAngle = Double.pi
            let targetAngleAtLaunch = depAngle - phaseRad

            let earthPt = CGPoint(x: center.x + CGFloat(cos(depAngle)) * radDep, y: center.y + CGFloat(sin(depAngle)) * radDep)
            let targetLaunchPt = CGPoint(x: center.x + CGFloat(cos(targetAngleAtLaunch)) * radArr, y: center.y + CGFloat(sin(targetAngleAtLaunch)) * radArr)
            let targetArrivalPt = CGPoint(x: center.x + radArr, y: center.y)

            var phaseLines = Path()
            phaseLines.move(to: center)
            phaseLines.addLine(to: earthPt)
            phaseLines.move(to: center)
            phaseLines.addLine(to: targetLaunchPt)
            context.stroke(
                phaseLines,
                with: .color(theme.colors.inkMuted.opacity(0.6)),
                style: StrokeStyle(lineWidth: 0.9, dash: [3.0, 3.0])
            )

            // 绘制中心太阳、地球出发点、目标发射期位置与交会拦截点
            let sunRect = CGRect(x: center.x - 6.0, y: center.y - 6.0, width: 12.0, height: 12.0)
            context.fill(Path(ellipseIn: sunRect), with: .color(theme.colors.accentGold))

            let eRect = CGRect(x: earthPt.x - 4.5, y: earthPt.y - 4.5, width: 9.0, height: 9.0)
            context.fill(Path(ellipseIn: eRect), with: .color(theme.colors.accentCyan))

            let tLaunchRect = CGRect(x: targetLaunchPt.x - 4.5, y: targetLaunchPt.y - 4.5, width: 9.0, height: 9.0)
            context.fill(Path(ellipseIn: tLaunchRect), with: .color(targetColor))

            let tArrRect = CGRect(x: targetArrivalPt.x - 4.0, y: targetArrivalPt.y - 4.0, width: 8.0, height: 8.0)
            context.stroke(Path(ellipseIn: tArrRect), with: .color(targetColor), lineWidth: 1.5)
        }
    }

    // MARK: - 2. Gravity Assist Slingshot Vector Triangle

    private var gravityAssistSlingshotCard: some View {
        let planet = OrbitalBodyCatalog.body(id: viewModel.selectedFlybyPlanetID) ?? OrbitalBodyCatalog.jupiter
        let flybyPlanetBinding = Binding<String>(
            get: { viewModel.selectedFlybyPlanetID },
            set: { viewModel.updateGravityAssistParameters(flybyPlanetID: $0) }
        )
        let assistSideBinding = Binding<GravityAssistSide>(
            get: { viewModel.assistSide },
            set: { viewModel.updateGravityAssistParameters(assistSide: $0) }
        )
        let periapsisScaleBinding = Binding<Double>(
            get: { viewModel.flybyPeriapsisScale },
            set: { viewModel.updateGravityAssistParameters(periapsisScale: $0) }
        )

        let planetOptions: [PrecisionSegmentedOption<String>] = [
            PrecisionSegmentedOption(value: "venus", title: "Venus"),
            PrecisionSegmentedOption(value: "earth", title: "Earth"),
            PrecisionSegmentedOption(value: "jupiter", title: "Jupiter")
        ]

        let sideOptions: [PrecisionSegmentedOption<GravityAssistSide>] = [
            PrecisionSegmentedOption(value: .trailingAccelerate, title: "Trailing Boost"),
            PrecisionSegmentedOption(value: .leadingDecelerate, title: "Leading Brake")
        ]

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("GRAVITY ASSIST SLINGSHOT LAB")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                if let res = viewModel.cachedGravityAssistResult, res.achievesSolarSystemEscape {
                    Text("SOLAR ESCAPE")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.semanticEmeraldReadable, clampDynamicType: true)
                }
            }

            PrecisionSegmentedControl(
                options: planetOptions,
                selection: flybyPlanetBinding,
                accentTone: .gold,
                accessibilityTitle: "Gravity Assist Flyby Planet"
            )

            PrecisionSegmentedControl(
                options: sideOptions,
                selection: assistSideBinding,
                accentTone: viewModel.assistSide == .trailingAccelerate ? .emerald : .coral,
                accessibilityTitle: "Flyby Trajectory Side"
            )

            if let res = viewModel.cachedGravityAssistResult {
                gravityAssistVectorCanvas(result: res, planetHex: planet.accentHexColor)
                    .frame(height: 172.0)
                    .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

                DeltaVThrottleSlider(
                    title: "Flyby Periapsis Radius",
                    value: periapsisScaleBinding,
                    range: 1.2...16.0,
                    step: 0.2,
                    unitSymbol: "R_p",
                    negativePoleLabel: "GRAZING TURN",
                    positivePoleLabel: "DISTANT PASS",
                    detentValue: nil,
                    decimalPlaces: 1,
                    showPlusSignForPositive: false
                )

                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Hyperbolic Turning Angle (δ)",
                        value: String(format: "%.1f°", res.turningAngleDeg),
                        unit: String(format: "e = %.2f", res.flybyHyperbolicEccentricity),
                        tone: .gold
                    )
                )
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Heliocentric Speed Gain",
                        value: String(format: "%+.2f", res.heliocentricSpeedGainMetersPerSec / 1_000.0),
                        unit: "km/s (0 fuel!)",
                        tone: res.heliocentricSpeedGainMetersPerSec >= 0 ? .emerald : .coral
                    )
                )
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Equivalent Δv Impulse",
                        value: String(format: "%.2f", res.heliocentricImpulseMagnitudeMetersPerSec / 1_000.0),
                        unit: "km/s",
                        tone: .cyan
                    ),
                    showsBottomHairline: false
                )
            } else if let err = viewModel.gravityAssistError {
                Text(err)
                    .apsisTextStyle(.captionMeta, color: theme.colors.semanticCoralReadable)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func gravityAssistVectorCanvas(result: GravityAssistResult, planetHex: String) -> some View {
        let vp = result.planetHeliocentricVelocityMetersPerSec
        let vin = result.incomingHeliocentricVelocityMetersPerSec
        let vout = result.outgoingHeliocentricVelocityMetersPerSec
        let vInf = result.relativeExcessSpeedMetersPerSec

        return Canvas(rendersAsynchronously: false) { context, size in
            let maxSpeed = max(vp.magnitude, vin.magnitude, vout.magnitude, 1_000.0) * 1.18
            let origin = CGPoint(x: size.width * 0.56, y: size.height * 0.86)
            let scale = Double(min(size.width * 0.45, size.height * 0.72)) / maxSpeed

            func pt(for v: Vector3D) -> CGPoint {
                CGPoint(
                    x: origin.x + CGFloat(v.x * scale),
                    y: origin.y - CGFloat(v.y * scale)
                )
            }

            let pPlanet = pt(for: vp)
            let pIn = pt(for: vin)
            let pOut = pt(for: vout)

            // 绘制围绕行星速度矢量末端的 v_infinity 弹性偏转圆
            let infR = CGFloat(vInf * scale)
            let infRect = CGRect(x: pPlanet.x - infR, y: pPlanet.y - infR, width: infR * 2.0, height: infR * 2.0)
            context.stroke(
                Path(ellipseIn: infRect),
                with: .color(theme.colors.gridReticle.opacity(0.65)),
                style: StrokeStyle(lineWidth: 1.0, dash: [3.0, 3.0])
            )

            // 矢量线段：V_planet (金)、V_in (青)、V_out (翡翠/珊瑚)、v_inf_in/out (虚线)
            drawVectorSegment(in: &context, from: origin, to: pPlanet, color: Color(apsisHex: planetHex), width: 2.0)
            drawVectorSegment(in: &context, from: origin, to: pIn, color: theme.colors.accentCyan, width: 2.0)
            drawVectorSegment(
                in: &context,
                from: origin,
                to: pOut,
                color: result.heliocentricSpeedGainMetersPerSec >= 0 ? theme.colors.semanticEmerald : theme.colors.semanticCoral,
                width: 2.4
            )
            drawVectorSegment(in: &context, from: pPlanet, to: pIn, color: theme.colors.inkMuted, width: 1.2, dashed: true)
            drawVectorSegment(in: &context, from: pPlanet, to: pOut, color: theme.colors.accentGold, width: 1.4, dashed: true)

            // 顶点圆点
            for (ptItem, col) in [(origin, theme.colors.inkPrimary), (pPlanet, Color(apsisHex: planetHex)), (pIn, theme.colors.accentCyan), (pOut, theme.colors.semanticEmerald)] {
                let r = CGRect(x: ptItem.x - 3.5, y: ptItem.y - 3.5, width: 7.0, height: 7.0)
                context.fill(Path(ellipseIn: r), with: .color(col))
            }
        }
    }

    // MARK: - 3. Bi-Elliptic vs Hohmann 11.94x Crossover Curve

    private var biEllipticCrossoverCurveCard: some View {
        let sweepPoints = viewModel.cachedBiEllipticSweep
        let activeRatio = viewModel.maneuverComparison?.radiusRatio ?? 6.22
        let multiplierBinding = Binding<Double>(
            get: { viewModel.intermediateApoapsisMultiplier },
            set: { viewModel.updateIntermediateApoapsisMultiplier($0) }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("BI-ELLIPTIC VS. HOHMANN (11.94× LAW)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                Text("CROSSOVER 11.94×")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            }

            if sweepPoints.count >= 2 {
                biEllipticCurveCanvas(points: sweepPoints, activeRatio: activeRatio)
                    .frame(height: 158.0)
                    .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

                DeltaVThrottleSlider(
                    title: "Overshoot Apoapsis Multiplier",
                    value: multiplierBinding,
                    range: 1.2...6.0,
                    step: 0.2,
                    unitSymbol: "× r2",
                    negativePoleLabel: "SHALLOW DETOUR",
                    positivePoleLabel: "DEEP SPACE",
                    detentValue: nil,
                    decimalPlaces: 1,
                    showPlusSignForPositive: false
                )

                Text("Below r2/r1 = 11.94, direct 2-burn Hohmann (cyan) wins. Beyond 15.58x, any 3-burn bi-elliptic detour (gold) saves fuel.")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
            } else if let err = viewModel.biEllipticSweepError {
                Text(err)
                    .apsisTextStyle(.captionMeta, color: theme.colors.semanticCoralReadable)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func biEllipticCurveCanvas(points: [BiEllipticBreakevenPoint], activeRatio: Double) -> some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let insetX: CGFloat = 14.0
            let insetY: CGFloat = 14.0
            let plotW = max(20.0, size.width - insetX * 2.0)
            let plotH = max(20.0, size.height - insetY * 2.0)

            let minR = points.first?.targetRadiusRatio ?? 2.0
            let maxR = max(minR + 1.0, points.last?.targetRadiusRatio ?? 24.0)
            let maxDv = max(1_000.0, points.map { max($0.hohmannDeltaVMetersPerSec, $0.biEllipticDeltaVMetersPerSec) }.max() ?? 5_000.0)
            let minDv = max(0.0, (points.map { min($0.hohmannDeltaVMetersPerSec, $0.biEllipticDeltaVMetersPerSec) }.min() ?? 0.0) * 0.85)
            let dvSpan = max(500.0, maxDv - minDv)

            func pt(ratio: Double, dv: Double) -> CGPoint {
                let xf = (ratio - minR) / (maxR - minR)
                let yf = (dv - minDv) / dvSpan
                return CGPoint(
                    x: insetX + CGFloat(xf) * plotW,
                    y: insetY + (1.0 - CGFloat(yf)) * plotH
                )
            }

            // 垂直虚线标记 11.94 与 15.58 临界比
            for threshold in [BiEllipticTransferPlan.asymptoticCrossoverRadiusRatio, BiEllipticTransferPlan.universalAdvantageRadiusRatio] {
                let xf = (threshold - minR) / (maxR - minR)
                let tx = insetX + CGFloat(xf) * plotW
                var vLine = Path()
                vLine.move(to: CGPoint(x: tx, y: insetY))
                vLine.addLine(to: CGPoint(x: tx, y: insetY + plotH))
                context.stroke(
                    vLine,
                    with: .color(theme.colors.semanticEmerald.opacity(0.6)),
                    style: StrokeStyle(lineWidth: 1.0, dash: [3.0, 3.0])
                )
            }

            var hPath = Path()
            var bPath = Path()
            for (idx, p) in points.enumerated() {
                let hp = pt(ratio: p.targetRadiusRatio, dv: p.hohmannDeltaVMetersPerSec)
                let bp = pt(ratio: p.targetRadiusRatio, dv: p.biEllipticDeltaVMetersPerSec)
                if idx == 0 {
                    hPath.move(to: hp)
                    bPath.move(to: bp)
                } else {
                    hPath.addLine(to: hp)
                    bPath.addLine(to: bp)
                }
            }
            context.stroke(hPath, with: .color(theme.colors.accentCyan), lineWidth: 2.0)
            context.stroke(bPath, with: .color(theme.colors.accentGold), lineWidth: 2.0)

            // 当前任务比值指示竖线
            let clampedActive = min(maxR, max(minR, activeRatio))
            let ax = insetX + CGFloat((clampedActive - minR) / (maxR - minR)) * plotW
            var activeLine = Path()
            activeLine.move(to: CGPoint(x: ax, y: insetY))
            activeLine.addLine(to: CGPoint(x: ax, y: insetY + plotH))
            context.stroke(activeLine, with: .color(theme.colors.inkPrimary.opacity(0.65)), lineWidth: 1.2)
        }
    }

    // MARK: - 4. Combined Inclination Plane-Change Optimizer & Triangle

    private var planeChangeOptimizerCard: some View {
        let targetPlaneChangeDeg = viewModel.targetPlaneChangeDeg
        let planeChangeBinding = Binding<Double>(
            get: { viewModel.targetPlaneChangeDeg },
            set: { viewModel.updateTargetPlaneChangeDeg($0) }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("INCLINATION PLANE-CHANGE TRIANGLE OPTIMIZER")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            OrbitalDialControl(
                title: "Target Inclination Shift (Δi)",
                subtitle: "Compare LEO turn vs. GTO apogee split-burn",
                value: planeChangeBinding,
                range: 0.0...60.0,
                step: 0.5,
                fineStep: 0.5,
                wrapsAround: false,
                unitSymbol: "°",
                decimalPlaces: 1,
                diameter: 146.0
            )

            if let opt = viewModel.cachedPlaneChangeOptimization {
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Naive LEO Turn + Hohmann",
                        value: OrbitalFormattingHelpers.groupedInteger(opt.combinedOptimalPlan.naiveLowAltitudeBaselineDeltaVMetersPerSec),
                        unit: "m/s",
                        tone: .coral
                    )
                )
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Sequential Hohmann + Apogee Turn",
                        value: OrbitalFormattingHelpers.groupedInteger(opt.sequentialPlan.totalDeltaVMetersPerSec),
                        unit: "m/s",
                        tone: .gold
                    )
                )
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Optimal Split-Burn Hohmann",
                        value: OrbitalFormattingHelpers.groupedInteger(opt.combinedOptimalPlan.totalDeltaVMetersPerSec),
                        unit: "saves \(OrbitalFormattingHelpers.groupedInteger(opt.combinedOptimalPlan.deltaVSavingsOverNaiveMetersPerSec)) m/s",
                        tone: .emerald
                    ),
                    showsBottomHairline: false
                )

                Button {
                    viewModel.applyCombinedPlaneChangeManeuver(inclinationChangeDeg: targetPlaneChangeDeg)
                } label: {
                    HStack(spacing: 6.0) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 13.0, weight: .semibold))
                        Text("Inject \(String(format: "%.1f°", targetPlaneChangeDeg)) Optimal Split-Burn")
                            .font(.system(.subheadline, design: .default, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(theme.colors.onAccentInk)
                    .padding(.horizontal, 14.0)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.semanticEmeraldReadable)
                    }
                }
                .buttonStyle(.plain)
            } else if let err = viewModel.planeChangeError {
                Text(err)
                    .apsisTextStyle(.captionMeta, color: theme.colors.semanticCoralReadable)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - 5. Oberth Kinetic Energy Amplification vs. Altitude Curve

    private var oberthEnergyCurveCard: some View {
        let oberthBurnDeltaV = viewModel.oberthBurnDeltaV
        let samples = viewModel.cachedOberthCurveSamples
        let oberthBinding = Binding<Double>(
            get: { viewModel.oberthBurnDeltaV },
            set: { viewModel.updateOberthBurnDeltaV($0) }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("OBERTH DEEP-WELL KINETIC LEVERAGE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            if samples.count >= 2 {
                Canvas(rendersAsynchronously: false) { context, size in
                    let insetX: CGFloat = 12.0
                    let insetY: CGFloat = 14.0
                    let plotW = max(20.0, size.width - insetX * 2.0)
                    let plotH = max(20.0, size.height - insetY * 2.0)
                    let maxGain = max(1.0, samples.map(\.specificKineticGainJoulesPerKg).max() ?? 1.0)
                    let freeSpace = 0.5 * oberthBurnDeltaV * oberthBurnDeltaV

                    // 自由空间无引力对比基线 ½(Δv)²
                    let baseY = insetY + (1.0 - CGFloat(min(1.0, freeSpace / maxGain))) * plotH
                    var baseLine = Path()
                    baseLine.move(to: CGPoint(x: insetX, y: baseY))
                    baseLine.addLine(to: CGPoint(x: insetX + plotW, y: baseY))
                    context.stroke(
                        baseLine,
                        with: .color(theme.colors.inkMuted.opacity(0.75)),
                        style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0])
                    )

                    var curve = Path()
                    for (idx, s) in samples.enumerated() {
                        let xf = Double(idx) / Double(samples.count - 1)
                        let yf = s.specificKineticGainJoulesPerKg / maxGain
                        let pt = CGPoint(x: insetX + CGFloat(xf) * plotW, y: insetY + (1.0 - CGFloat(yf)) * plotH)
                        if idx == 0 { curve.move(to: pt) } else { curve.addLine(to: pt) }
                    }
                    context.stroke(curve, with: .color(theme.colors.accentGold), lineWidth: 2.2)
                }
                .frame(height: 118.0)
                .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
            }

            DeltaVThrottleSlider(
                title: "Test Burn Impulse",
                value: oberthBinding,
                range: 200.0...4_000.0,
                step: 50.0,
                unitSymbol: "m/s",
                negativePoleLabel: "SMALL TRIM",
                positivePoleLabel: "ESCAPE KICK",
                detentValue: nil,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )

            if let low = samples.first, let high = samples.last {
                let lowMj = low.specificKineticGainJoulesPerKg / 1_000_000.0
                let highMj = high.specificKineticGainJoulesPerKg / 1_000_000.0
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Low Well vs. 8R High Orbit Gain",
                        value: String(format: "+%.1f vs +%.1f", lowMj, highMj),
                        unit: "MJ/kg",
                        tone: .gold
                    ),
                    showsBottomHairline: false
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func drawVectorSegment(
        in context: inout GraphicsContext,
        from start: CGPoint,
        to end: CGPoint,
        color: Color,
        width: CGFloat,
        dashed: Bool = false
    ) {
        var line = Path()
        line.move(to: start)
        line.addLine(to: end)
        context.stroke(
            line,
            with: .color(color),
            style: StrokeStyle(lineWidth: width, lineCap: .round, dash: dashed ? [4.0, 3.5] : [])
        )
    }
}
