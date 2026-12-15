import SwiftUI

/// 【职责说明】：渲染轨道工作台的实时定量遥测仪表表盘，涵盖瞬时飞行状态、经典开普勒六根数、$J_2$ 进动摄动、大气阻力寿命预测与中心天体参考目录。
/// 【设计模式】：表现层仪器检视视图（Telemetry Readout Inspector View）。
/// 【设计原则】：遵循单一职责原则(SRP)与 393pt 防截断原则，全面复用 `TelemetryGridSection` 与 `TelemetryReadoutRow`（内置 `ViewThatFits`）。
public struct OrbitalTelemetryInspectorView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OrbitalWorkbenchViewModel

    /// 【业务意图】：初始化轨道精密遥测检视面板。
    /// 【边界条件】：绑定共享视图模型。
    /// 【副作用说明】：无。
    public init(viewModel: OrbitalWorkbenchViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染结构化遥测表盘区块（瞬时姿态速度、开普勒根数、摄动开关与天体衰减分析）。
    ///
    /// - 【业务意图】：像真实航电与天文台测控屏幕一样，用等宽数字清晰展示每一次推力滑块调节导致的实时变化。
    /// - 【边界条件】：在 393pt iPhone 宽度下依靠 `ViewThatFits` 防止数字与单位截断。
    /// - 【副作用说明】：天体切换与摄动开关操作将委托给视图模型重算轨迹。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            if let telemetry = viewModel.currentTelemetry,
               let result = viewModel.simulationResult {
                TelemetryGridSection(
                    title: "Live Spacecraft Telemetry",
                    items: buildLiveTelemetryItems(telemetry: telemetry, result: result),
                    badgeText: result.centralBody.name
                )

                TelemetryGridSection(
                    title: "Keplerian Elements & Velocity",
                    items: buildKeplerianItems(result: result, decomposition: viewModel.currentVelocityDecomposition),
                    badgeText: result.finalGeometry.regime.displayTitle
                )

                perturbationControlsCard(result: result)

                centralBodySelectorCard
            } else {
                EmptyObservatoryStateView(
                    kind: .keplerEllipse,
                    eyebrow: "ORBITAL TELEMETRY",
                    title: "No Active Telemetry Stream",
                    message: "Load an orbital preset to inspect live Keplerian elements, energy conservation, and perturbation drift."
                )
            }
        }
    }

    // MARK: - Telemetry Item Builders

    private func buildLiveTelemetryItems(
        telemetry: OrbitalTelemetrySnapshot,
        result: OrbitalSimulationResult
    ) -> [TelemetryItem] {
        let bodyID = result.centralBody.id
        let alt = OrbitalFormattingHelpers.formatAltitude(telemetry.altitudeMeters, centralBodyID: bodyID)
        let spd = OrbitalFormattingHelpers.formatSpeed(telemetry.speedMetersPerSecond)
        let pe = OrbitalFormattingHelpers.formatAltitude(telemetry.periapsisAltitudeMeters, centralBodyID: bodyID)
        let energy = OrbitalFormattingHelpers.formatSpecificEnergy(telemetry.specificEnergy)

        var items: [TelemetryItem] = [
            TelemetryItem(
                id: "tel.altitude",
                label: "Instant Altitude",
                value: alt.value,
                unit: alt.unit,
                tone: telemetry.isSubsurfaceImpactWarning ? .coral : .cyan,
                systemImage: "arrow.up.and.down"
            ),
            TelemetryItem(
                id: "tel.speed",
                label: "Orbital Speed",
                value: spd.value,
                unit: spd.unit,
                tone: .cyan,
                systemImage: "speedometer"
            ),
            TelemetryItem(
                id: "tel.periapsis",
                label: "Periapsis (Pe)",
                value: pe.value,
                unit: pe.unit,
                tone: telemetry.isSubsurfaceImpactWarning ? .coral : .gold,
                systemImage: "dot.scope"
            )
        ]

        if let apoMeters = telemetry.apoapsisAltitudeMeters {
            let ap = OrbitalFormattingHelpers.formatAltitude(apoMeters, centralBodyID: bodyID)
            items.append(
                TelemetryItem(
                    id: "tel.apoapsis",
                    label: "Apoapsis (Ap)",
                    value: ap.value,
                    unit: ap.unit,
                    tone: .cyan,
                    systemImage: "scope"
                )
            )
        } else {
            items.append(
                TelemetryItem(
                    id: "tel.apoapsis",
                    label: "Apoapsis (Ap)",
                    value: "UNBOUND",
                    unit: "Hyperbolic",
                    tone: .coral,
                    systemImage: "arrow.up.right"
                )
            )
        }

        let periodValue = telemetry.orbitalPeriodSeconds.map { OrbitalFormattingHelpers.formatDuration($0) } ?? "Escape"
        items.append(
            TelemetryItem(
                id: "tel.period",
                label: "Orbital Period",
                value: periodValue,
                unit: nil,
                tone: telemetry.orbitalPeriodSeconds == nil ? .coral : .neutral,
                systemImage: "clock.arrow.circlepath"
            )
        )
        items.append(
            TelemetryItem(
                id: "tel.eccentricity",
                label: "Eccentricity (e)",
                value: String(format: "%.4f", telemetry.eccentricity),
                unit: telemetry.isEscapeTrajectory ? "Escape" : "Bound",
                tone: telemetry.isEscapeTrajectory ? .coral : .emerald,
                systemImage: "oval"
            )
        )
        items.append(
            TelemetryItem(
                id: "tel.energy",
                label: "Specific Energy",
                value: energy.value,
                unit: energy.unit,
                tone: telemetry.specificEnergy >= 0.0 ? .coral : .emerald,
                systemImage: "bolt"
            )
        )
        items.append(
            TelemetryItem(
                id: "tel.appliedDv",
                label: "Applied Mission Δv",
                value: OrbitalFormattingHelpers.groupedInteger(telemetry.appliedDeltaVMetersPerSec),
                unit: "m/s",
                tone: .gold,
                systemImage: "flame"
            )
        )
        return items
    }

    private func buildKeplerianItems(
        result: OrbitalSimulationResult,
        decomposition: OrbitalVelocityDecomposition?
    ) -> [TelemetryItem] {
        let elements = result.finalElements
        let bodyID = result.centralBody.id
        let sma = OrbitalFormattingHelpers.formatAltitude(elements.semiMajorAxisMeters, centralBodyID: bodyID)
        let incDeg = AngleHelper.radiansToDegrees(elements.inclinationRad)
        let raanDeg = AngleHelper.radiansToDegrees(elements.longitudeOfAscendingNodeRad)
        let argPeDeg = AngleHelper.radiansToDegrees(elements.argumentOfPeriapsisRad)

        var items: [TelemetryItem] = [
            TelemetryItem(
                id: "kep.sma",
                label: "Semi-Major Axis (a)",
                value: sma.value,
                unit: sma.unit,
                tone: .neutral
            ),
            TelemetryItem(
                id: "kep.inc",
                label: "Inclination (i)",
                value: String(format: "%.2f°", incDeg),
                unit: incDeg > 90.0 ? "Retrograde" : "Prograde",
                tone: .gold
            ),
            TelemetryItem(
                id: "kep.raan",
                label: "Ascending Node (Ω)",
                value: String(format: "%.1f°", raanDeg),
                unit: nil,
                tone: .neutral
            ),
            TelemetryItem(
                id: "kep.argPe",
                label: "Arg. of Periapsis (ω)",
                value: String(format: "%.1f°", argPeDeg),
                unit: nil,
                tone: .neutral
            )
        ]

        if let ratio = result.finalGeometry.periapsisToApoapsisSpeedRatio {
            items.append(
                TelemetryItem(
                    id: "kep.vpva",
                    label: "Pe / Ap Speed Swing",
                    value: String(format: "%.2f×", ratio),
                    unit: "v_p / v_a",
                    tone: .gold
                )
            )
        }

        if let dec = decomposition {
            let gammaDeg = AngleHelper.radiansToDegrees(dec.flightPathAngleRad)
            items.append(
                TelemetryItem(
                    id: "kep.fpa",
                    label: "Flight Path Angle (γ)",
                    value: String(format: "%+.2f°", gammaDeg),
                    unit: nil,
                    tone: .cyan
                )
            )
            items.append(
                TelemetryItem(
                    id: "kep.vcirc",
                    label: "Speed / Local Circular",
                    value: String(format: "%.3f", dec.speedToCircularRatio),
                    unit: "v / v_c",
                    tone: .cyan
                )
            )
            items.append(
                TelemetryItem(
                    id: "kep.vesc",
                    label: "Speed / Local Escape",
                    value: String(format: "%.3f", dec.speedToEscapeRatio),
                    unit: dec.speedToEscapeRatio >= 1.0 ? ">= 1 Escape" : "v / v_esc",
                    tone: dec.speedToEscapeRatio >= 1.0 ? .coral : .emerald
                )
            )
        }

        items.append(
            TelemetryItem(
                id: "kep.driftE",
                label: "Max Energy Drift",
                value: OrbitalFormattingHelpers.formatScientificDrift(result.invariantReport.maxRelativeEnergyDrift),
                unit: nil,
                tone: result.invariantReport.maxRelativeEnergyDrift < 1e-5 ? .emerald : .coral
            )
        )
        return items
    }

    // MARK: - Perturbation & Decay Diagnostics

    private func perturbationControlsCard(result: OrbitalSimulationResult) -> some View {
        let model = viewModel.activePerturbationModel
        let nodalRateRadSec = model.secularNodalPrecessionRateRadPerSec(elements: result.finalElements)
        let apsidalRateRadSec = model.secularApsidalPrecessionRateRadPerSec(elements: result.finalElements)

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("PERTURBATIONS & ORBITAL DECAY")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    perturbationTogglePill(
                        title: "J2 Oblateness",
                        isActive: model.enableJ2Oblateness,
                        tone: theme.colors.accentGoldReadable
                    ) {
                        viewModel.toggleJ2Perturbation()
                    }
                    perturbationTogglePill(
                        title: "US76 Drag",
                        isActive: model.enableAtmosphericDrag,
                        tone: theme.colors.semanticCoralReadable
                    ) {
                        viewModel.toggleAtmosphericDrag()
                    }
                    perturbationTogglePill(
                        title: "Calipers",
                        isActive: viewModel.workbenchState.showApsisCalipers,
                        tone: theme.colors.accentCyanReadable
                    ) {
                        viewModel.toggleApsisCalipers()
                    }
                }

                VStack(spacing: 6.0) {
                    perturbationTogglePill(
                        title: "Earth J2 Equatorial Bulge",
                        isActive: model.enableJ2Oblateness,
                        tone: theme.colors.accentGoldReadable
                    ) {
                        viewModel.toggleJ2Perturbation()
                    }
                    perturbationTogglePill(
                        title: "US76 Atmospheric Drag",
                        isActive: model.enableAtmosphericDrag,
                        tone: theme.colors.semanticCoralReadable
                    ) {
                        viewModel.toggleAtmosphericDrag()
                    }
                    perturbationTogglePill(
                        title: "Pe / Ap Calipers",
                        isActive: viewModel.workbenchState.showApsisCalipers,
                        tone: theme.colors.accentCyanReadable
                    ) {
                        viewModel.toggleApsisCalipers()
                    }
                }
            }

            if model.enableJ2Oblateness, let nodal = nodalRateRadSec, let apsidal = apsidalRateRadSec {
                let nodalDegDay = AngleHelper.radiansToDegrees(nodal) * 86_400.0
                let apsidalDegDay = AngleHelper.radiansToDegrees(apsidal) * 86_400.0
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "J2 Nodal Precession (dΩ/dt)",
                        value: String(format: "%+.3f°/day", nodalDegDay),
                        unit: nodalDegDay > 0 ? "Eastward SSO" : "Westward",
                        tone: .gold
                    )
                )
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "J2 Apsidal Precession (dω/dt)",
                        value: String(format: "%+.3f°/day", apsidalDegDay),
                        unit: abs(apsidalDegDay) < 0.05 ? "Critical Frozen" : nil,
                        tone: .cyan
                    )
                )
            }

            if let decay = viewModel.orbitalDecayReport {
                let lifeText = decay.didReenterWithinHorizon
                    ? String(format: "%.0f days", decay.estimatedLifetimeDays)
                    : "> \(Int(decay.estimatedLifetimeDays)) days"
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "LEO Drag Lifetime Estimate",
                        value: lifeText,
                        unit: String(format: "Reboost %.1f m/s/yr", decay.annualStationKeepingDeltaVMetersPerSec),
                        tone: decay.didReenterWithinHorizon ? .coral : .emerald
                    ),
                    showsBottomHairline: false
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func perturbationTogglePill(
        title: String,
        isActive: Bool,
        tone: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5.0) {
                Circle()
                    .fill(isActive ? theme.colors.onAccentInk : tone)
                    .frame(width: 6.0, height: 6.0)
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold, design: .default))
                    .lineLimit(1)
            }
            .foregroundStyle(isActive ? theme.colors.onAccentInk : theme.colors.inkPrimary)
            .padding(.horizontal, 10.0)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(isActive ? tone : theme.colors.surfacePrimary)
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(isActive ? tone : theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? [.isSelected] : [])
    }

    // MARK: - Central Celestial Body Selector

    private var centralBodySelectorCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("GRAVITY WELL REFERENCE BODY")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: theme.layout.spacingXS) {
                    ForEach(OrbitalBodyCatalog.allBodies) { body in
                        let isSelected = viewModel.workbenchState.selectedBodyID.lowercased() == body.id.lowercased()
                        let bodyColor = Color(apsisHex: body.accentHexColor)

                        Button {
                            viewModel.selectCentralBody(body.id)
                        } label: {
                            HStack(spacing: 6.0) {
                                Circle()
                                    .fill(bodyColor)
                                    .frame(width: 8.0, height: 8.0)

                                VStack(alignment: .leading, spacing: 1.0) {
                                    Text(body.name)
                                        .font(.system(size: 12.0, weight: .semibold, design: .default))
                                        .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary)
                                        .lineLimit(1)
                                    Text(String(format: "v_esc %.1f km/s", body.surfaceEscapeVelocityMetersPerSec / 1_000.0))
                                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                        .monospacedDigit()
                                        .foregroundStyle(isSelected ? theme.colors.onAccentInk.opacity(0.9) : theme.colors.inkMuted)
                                        .lineLimit(1)
                                }
                            }
                            .padding(.horizontal, 11.0)
                            .frame(minHeight: theme.layout.minimumTouchTarget)
                            .background {
                                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                    .fill(isSelected ? theme.colors.accentGoldReadable : theme.colors.surfacePrimary)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                                    }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Switch reference body to \(body.name)")
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }
}
