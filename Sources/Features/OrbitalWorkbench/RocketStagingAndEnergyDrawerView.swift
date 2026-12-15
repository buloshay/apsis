import SwiftUI

/// 【职责说明】：承载轨道活力公式（Vis-Viva）能量平衡谱图、多级火箭齐奥尔科夫斯基 $\Delta v$ 载荷推演以及覆盖全部 8 大故障的 Break-It 验尸面板。
/// 【设计模式】：复合科学工作台视图（Composite Scientific Analytics & Fault Autopsy View）。
/// 【设计原则】：遵循单一职责原则(SRP)与 DRY 原则，纯矢量图表通过 SwiftUI `Canvas` 渲染，所有可编辑参数严格经由视图模型可撤销命令驱动。
public struct RocketStagingAndEnergyDrawerView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OrbitalWorkbenchViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：初始化能量谱图与多级火箭推进探索抽屉视图。
    /// 【边界条件】：传入共享工作台视图模型与费曼回流跳转回调。
    /// 【副作用说明】：无。
    public init(
        viewModel: OrbitalWorkbenchViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染包含 Vis-Viva 能量预算曲线（动能、势能、总机械能与维里平衡）以及交互式多级齐奥尔科夫斯基火箭推进探索器。
    ///
    /// - 【业务意图】：把“高轨道为什么总能量更高却速度更慢”和“火箭方程对数暴政”直观呈现在可交互科学图表上。
    /// - 【边界条件】：对非闭合逃逸轨道自动处理正总能零界参照线与无周期状态。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            if let result = viewModel.simulationResult {
                visVivaEnergyBudgetCard(result: result)
                virialAndPowerMetricsCard(result: result)
                tsiolkovskyStagingExplorerSection(result: result)
            } else {
                EmptyObservatoryStateView(
                    kind: .keplerEllipse,
                    eyebrow: "ENERGY & STAGING",
                    title: "Awaiting Trajectory Energy Data",
                    message: "Select any mission preset to inspect kinetic vs. gravitational potential energy exchange."
                )
            }
        }
    }

    // MARK: - 1. Vis-Viva Energy Budget Chart (Pure SwiftUI Canvas)

    private func visVivaEnergyBudgetCard(result: OrbitalSimulationResult) -> some View {
        let energySummary = result.energySummary
        let samples = energySummary.samples
        let scrubberFrac = viewModel.workbenchState.scrubberFraction
        let activeEnergySample = sampleAtFraction(scrubberFrac, in: samples)

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    Text("VIS-VIVA ENERGY BUDGET (MJ/KG)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                    Spacer(minLength: 4.0)

                    legendPillsRow
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    Text("VIS-VIVA ENERGY BUDGET (MJ/KG)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    legendPillsRow
                }
            }

            if samples.count >= 2 {
                visVivaEnergyCanvas(
                    samples: samples,
                    scrubberFraction: scrubberFrac
                )
                .frame(height: 184.0)
                .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
                .apsisReticleScale(
                    ReticleScaleConfiguration(
                        range: 0.0...100.0,
                        majorDivisions: 4,
                        minorSubdivisions: 4,
                        unitLabel: "%",
                        edge: .bottom,
                        showsBoundaryLabels: false,
                        majorTickLength: 5.0
                    ),
                    edgeInset: 10.0
                )
            }

            if let cur = activeEnergySample {
                let keStr = OrbitalFormattingHelpers.formatSpecificEnergy(cur.specificKineticEnergyJoulesPerKg)
                let peStr = OrbitalFormattingHelpers.formatSpecificEnergy(cur.specificPotentialEnergyJoulesPerKg)
                let totStr = OrbitalFormattingHelpers.formatSpecificEnergy(cur.totalSpecificEnergyJoulesPerKg)
                let isBound = cur.totalSpecificEnergyJoulesPerKg < 0.0

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: theme.layout.spacingXS) {
                        TelemetryReadoutBadge(label: "KE", value: keStr.value, unit: keStr.unit, tone: .cyan)
                        TelemetryReadoutBadge(label: "PE", value: peStr.value, unit: peStr.unit, tone: .gold)
                        TelemetryReadoutBadge(label: "TOTAL E", value: totStr.value, unit: totStr.unit, tone: isBound ? .emerald : .coral)
                    }

                    VStack(alignment: .leading, spacing: 6.0) {
                        TelemetryReadoutBadge(label: "Kinetic (KE = ½v²)", value: keStr.value, unit: keStr.unit, tone: .cyan)
                        TelemetryReadoutBadge(label: "Potential (PE = -μ/r)", value: peStr.value, unit: peStr.unit, tone: .gold)
                        TelemetryReadoutBadge(label: "Total Mechanical E", value: totStr.value, unit: totStr.unit, tone: isBound ? .emerald : .coral)
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private var legendPillsRow: some View {
        HStack(spacing: 8.0) {
            legendDot(label: "KE", color: theme.colors.accentCyan)
            legendDot(label: "PE", color: theme.colors.accentGold)
            legendDot(label: "Total E", color: theme.colors.semanticEmerald)
        }
    }

    private func legendDot(label: String, color: Color) -> some View {
        HStack(spacing: 4.0) {
            Circle()
                .fill(color)
                .frame(width: 6.0, height: 6.0)
            Text(label)
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
        }
    }

    private func visVivaEnergyCanvas(
        samples: [OrbitalEnergySample],
        scrubberFraction: Double
    ) -> some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let insetX: CGFloat = 14.0
            let insetY: CGFloat = 16.0
            let plotW = max(20.0, size.width - insetX * 2.0)
            let plotH = max(20.0, size.height - insetY * 2.0)

            // 统计全局能量最值（包含 0.0 逃逸参考线）
            var minVal = 0.0
            var maxVal = 0.0
            for s in samples {
                minVal = min(minVal, s.specificPotentialEnergyJoulesPerKg, s.totalSpecificEnergyJoulesPerKg)
                maxVal = max(maxVal, s.specificKineticEnergyJoulesPerKg, s.totalSpecificEnergyJoulesPerKg)
            }
            let span = max(1e3, maxVal - minVal)
            let padMin = minVal - span * 0.08
            let padMax = maxVal + span * 0.08
            let fullSpan = max(1e3, padMax - padMin)

            func yForEnergy(_ val: Double) -> CGFloat {
                let norm = (val - padMin) / fullSpan
                return insetY + (1.0 - CGFloat(norm)) * plotH
            }

            func xForIndex(_ index: Int) -> CGFloat {
                let frac = Double(index) / Double(max(1, samples.count - 1))
                return insetX + CGFloat(frac) * plotW
            }

            // 水平参考网线 + E = 0 逃逸临界线
            for i in 0...4 {
                let y = insetY + (CGFloat(i) / 4.0) * plotH
                var gridLine = Path()
                gridLine.move(to: CGPoint(x: insetX, y: y))
                gridLine.addLine(to: CGPoint(x: insetX + plotW, y: y))
                context.stroke(
                    gridLine,
                    with: .color(theme.colors.gridReticle.opacity(0.42)),
                    lineWidth: 0.65
                )
            }

            let zeroY = yForEnergy(0.0)
            if zeroY >= insetY - 2.0 && zeroY <= insetY + plotH + 2.0 {
                var zeroLine = Path()
                zeroLine.move(to: CGPoint(x: insetX, y: zeroY))
                zeroLine.addLine(to: CGPoint(x: insetX + plotW, y: zeroY))
                context.stroke(
                    zeroLine,
                    with: .color(theme.colors.inkMuted.opacity(0.8)),
                    style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0])
                )
            }

            // 绘制 KE、PE、Total E 三条连续曲线
            drawEnergySeries(
                in: &context,
                samples: samples,
                valueExtractor: \.specificKineticEnergyJoulesPerKg,
                xForIndex: xForIndex,
                yForEnergy: yForEnergy,
                color: theme.colors.accentCyan,
                lineWidth: 1.9
            )
            drawEnergySeries(
                in: &context,
                samples: samples,
                valueExtractor: \.specificPotentialEnergyJoulesPerKg,
                xForIndex: xForIndex,
                yForEnergy: yForEnergy,
                color: theme.colors.accentGold,
                lineWidth: 1.9
            )
            drawEnergySeries(
                in: &context,
                samples: samples,
                valueExtractor: \.totalSpecificEnergyJoulesPerKg,
                xForIndex: xForIndex,
                yForEnergy: yForEnergy,
                color: theme.colors.semanticEmerald,
                lineWidth: 2.2
            )

            // 当前游标垂直扫描准线与三点交汇高光圆点
            let clampedFrac = min(1.0, max(0.0, scrubberFraction))
            let cursorX = insetX + CGFloat(clampedFrac) * plotW
            var cursorLine = Path()
            cursorLine.move(to: CGPoint(x: cursorX, y: insetY))
            cursorLine.addLine(to: CGPoint(x: cursorX, y: insetY + plotH))
            context.stroke(
                cursorLine,
                with: .color(theme.colors.inkPrimary.opacity(0.7)),
                style: StrokeStyle(lineWidth: 1.2, dash: [3.0, 3.0])
            )

            let sampleIdx = min(samples.count - 1, max(0, Int((clampedFrac * Double(samples.count - 1)).rounded())))
            let s = samples[sampleIdx]
            let markers: [(Double, Color)] = [
                (s.specificKineticEnergyJoulesPerKg, theme.colors.accentCyan),
                (s.specificPotentialEnergyJoulesPerKg, theme.colors.accentGold),
                (s.totalSpecificEnergyJoulesPerKg, theme.colors.semanticEmerald)
            ]
            for (val, col) in markers {
                let cy = yForEnergy(val)
                let rect = CGRect(x: cursorX - 3.8, y: cy - 3.8, width: 7.6, height: 7.6)
                context.fill(Path(ellipseIn: rect), with: .color(col))
                context.stroke(Path(ellipseIn: rect), with: .color(theme.colors.onAccentInk), lineWidth: 1.1)
            }
        }
    }

    private func drawEnergySeries(
        in context: inout GraphicsContext,
        samples: [OrbitalEnergySample],
        valueExtractor: (OrbitalEnergySample) -> Double,
        xForIndex: (Int) -> CGFloat,
        yForEnergy: (Double) -> CGFloat,
        color: Color,
        lineWidth: CGFloat
    ) {
        var path = Path()
        for (idx, s) in samples.enumerated() {
            let pt = CGPoint(x: xForIndex(idx), y: yForEnergy(valueExtractor(s)))
            if idx == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        context.stroke(
            path,
            with: .color(color),
            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        )
    }

    // MARK: - 2. Virial Theorem Balance & Gravity Power Telemetry

    private func virialAndPowerMetricsCard(result: OrbitalSimulationResult) -> some View {
        let energy = result.energySummary
        let virialRatio = energy.virialTheoremRatio
        let virialTone: TelemetryTone = abs(virialRatio - 0.5) < 0.08 ? .emerald : .gold
        let samples = energy.samples
        let activeSample = sampleAtFraction(viewModel.workbenchState.scrubberFraction, in: samples)
        let gravityPower = activeSample?.instantaneousGravityPowerWattsPerKg ?? 0.0
        let avgKe = OrbitalFormattingHelpers.formatSpecificEnergy(energy.timeAveragedKineticEnergyJoulesPerKg)
        let avgPe = OrbitalFormattingHelpers.formatSpecificEnergy(energy.timeAveragedPotentialEnergyJoulesPerKg)

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack {
                Text("VIRIAL THEOREM & GRAVITY POWER")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                Text("⟨KE⟩ / |⟨PE⟩| = \(String(format: "%.3f", virialRatio))")
                    .apsisTextStyle(.badgeCounter, color: virialTone.colorPair(in: theme).readable, clampDynamicType: true)
            }

            // 维里定理可视化进度条（目标 0.500 刻度标线）
            GeometryReader { geo in
                let w = max(40.0, geo.size.width)
                let fillFraction = min(1.0, max(0.0, virialRatio))
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4.0, style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                        .frame(height: 10.0)

                    RoundedRectangle(cornerRadius: 4.0, style: .continuous)
                        .fill(virialTone.colorPair(in: theme).vivid)
                        .frame(width: max(6.0, w * CGFloat(fillFraction)), height: 10.0)

                    // 理想二体闭合轨道 0.500 中心线
                    Rectangle()
                        .fill(theme.colors.inkPrimary)
                        .frame(width: 2.0, height: 16.0)
                        .offset(x: w * 0.5 - 1.0)
                }
            }
            .frame(height: 16.0)

            TelemetryReadoutRow(
                item: TelemetryItem(
                    label: "Time-Averaged Kinetic ⟨KE⟩",
                    value: avgKe.value,
                    unit: avgKe.unit,
                    tone: .cyan
                )
            )
            TelemetryReadoutRow(
                item: TelemetryItem(
                    label: "Time-Averaged Potential ⟨PE⟩",
                    value: avgPe.value,
                    unit: avgPe.unit,
                    tone: .gold
                )
            )
            TelemetryReadoutRow(
                item: TelemetryItem(
                    label: "Instantaneous Gravity Power",
                    value: String(format: "%+.1f", gravityPower),
                    unit: "W/kg",
                    tone: gravityPower >= 0 ? .emerald : .violet
                )
            )
            TelemetryReadoutRow(
                item: TelemetryItem(
                    label: "Total Energy Variation ΔE/E",
                    value: OrbitalFormattingHelpers.formatScientificDrift(energy.energyRelativeVariation),
                    unit: nil,
                    tone: energy.energyRelativeVariation < 1e-4 ? .emerald : .gold
                ),
                showsBottomHairline: false
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - 3. Multi-Stage Tsiolkovsky Delta-V & Payload Tyranny Explorer

    private func tsiolkovskyStagingExplorerSection(result: OrbitalSimulationResult) -> some View {
        let staging = result.stagingAnalysis
        let plannedDv = result.missionProfile.plannedTotalDeltaVMetersPerSec
        let margin = staging.marginAgainst(requiredDeltaVMetersPerSec: plannedDv)
        let budgetSufficient = margin >= 0.0

        let payloadBinding = Binding<Double>(
            get: { viewModel.workbenchState.missionProfile.rocketBudget.payloadMassKg },
            set: { viewModel.updatePayloadMassKg($0) }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("TSIOLKOVSKY MULTI-STAGE ROCKET EXPLORER")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                Text(budgetSufficient ? "MARGIN +\(OrbitalFormattingHelpers.groupedInteger(margin)) m/s" : "DEFICIT \(OrbitalFormattingHelpers.groupedInteger(margin)) m/s")
                    .apsisTextStyle(.badgeCounter, color: budgetSufficient ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable, clampDynamicType: true)
                    .padding(.horizontal, 8.0)
                    .padding(.vertical, 3.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }
            }

            // 全箭可用 Δv 对比任务需求堆叠可视化进度条
            stagingDeltaVComparisonBar(staging: staging, plannedDv: plannedDv)

            // 有效载荷交互滑块（直观感受指数暴政）
            DeltaVThrottleSlider(
                title: "Payload Mass",
                value: payloadBinding,
                range: 500.0...40_000.0,
                step: 250.0,
                unitSymbol: "kg",
                negativePoleLabel: "LIGHT PROBE",
                positivePoleLabel: "HEAVY CARGO",
                detentValue: nil,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )

            // 逐级参数与可调控推进剂/比冲控件
            ForEach(Array(staging.stageMetrics.enumerated()), id: \.element.id) { index, metric in
                stageEditorCard(index: index, metric: metric)
            }

            // 有效载荷指数衰减曲线（SwiftUI Canvas）
            if viewModel.payloadSensitivityCurve.count >= 2 {
                payloadTyrannyChartCard(
                    points: viewModel.payloadSensitivityCurve,
                    currentPayloadKg: staging.payloadMassKg,
                    plannedDemandMps: max(plannedDv, viewModel.nominalLeoAscentDeltaVRequirement)
                )
            }

            // 拉格朗日最优两级火箭 vs SSTO 对比按钮卡
            lagrangeOptimalStagingCard
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: true)
    }

    private func stagingDeltaVComparisonBar(staging: RocketStagingAnalysis, plannedDv: Double) -> some View {
        let usable = staging.usableDeltaVMetersPerSec
        let ideal = staging.idealTotalDeltaVMetersPerSec

        return VStack(alignment: .leading, spacing: 6.0) {
            GeometryReader { geo in
                let w = max(40.0, geo.size.width)
                let maxScale = max(ideal, plannedDv, 10_000.0)
                let s1 = staging.stageMetrics.first?.idealDeltaVMetersPerSec ?? 0.0
                let s2 = staging.stageMetrics.dropFirst().first?.idealDeltaVMetersPerSec ?? 0.0
                let w1 = w * CGFloat(s1 / maxScale)
                let w2 = w * CGFloat(s2 / maxScale)
                let demandX = w * CGFloat(min(1.0, plannedDv / maxScale))

                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 5.0, style: .continuous)
                        .fill(theme.colors.surfaceElevated)
                        .frame(height: 14.0)

                    HStack(spacing: 1.5) {
                        RoundedRectangle(cornerRadius: 4.0, style: .continuous)
                            .fill(theme.colors.accentGold)
                            .frame(width: max(2.0, w1), height: 14.0)

                        if s2 > 1.0 {
                            RoundedRectangle(cornerRadius: 4.0, style: .continuous)
                                .fill(theme.colors.accentCyan)
                                .frame(width: max(2.0, w2), height: 14.0)
                        }
                    }

                    // 任务规划消耗需求垂线
                    Rectangle()
                        .fill(theme.colors.semanticCoral)
                        .frame(width: 2.0, height: 20.0)
                        .offset(x: max(0.0, demandX - 1.0))
                }
            }
            .frame(height: 20.0)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    TelemetryReadoutBadge(label: "Usable Δv", value: OrbitalFormattingHelpers.groupedInteger(usable), unit: "m/s", tone: .cyan)
                    TelemetryReadoutBadge(label: "Mission Burn", value: OrbitalFormattingHelpers.groupedInteger(plannedDv), unit: "m/s", tone: .gold)
                    TelemetryReadoutBadge(label: "Payload %", value: String(format: "%.2f%%", staging.payloadMassFraction * 100.0), tone: .emerald)
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    TelemetryReadoutBadge(label: "Usable Vehicle Δv", value: OrbitalFormattingHelpers.groupedInteger(usable), unit: "m/s", tone: .cyan)
                    TelemetryReadoutBadge(label: "Mission Planned Δv", value: OrbitalFormattingHelpers.groupedInteger(plannedDv), unit: "m/s", tone: .gold)
                    TelemetryReadoutBadge(label: "Payload Mass Fraction", value: String(format: "%.2f%%", staging.payloadMassFraction * 100.0), tone: .emerald)
                }
            }
        }
    }

    @ViewBuilder
    private func stageEditorCard(index: Int, metric: StagePerformanceMetrics) -> some View {
        let stages = viewModel.workbenchState.missionProfile.rocketBudget.stages
        if index < stages.count {
            let fallbackStage = stages[index]
            let ispBinding = Binding<Double>(
                get: {
                    let current = viewModel.workbenchState.missionProfile.rocketBudget.stages
                    return index < current.count ? current[index].specificImpulseSeconds : fallbackStage.specificImpulseSeconds
                },
                set: { viewModel.updateStageIsp(stageIndex: index, ispSeconds: $0) }
            )
            let propBinding = Binding<Double>(
                get: {
                    let current = viewModel.workbenchState.missionProfile.rocketBudget.stages
                    return index < current.count ? current[index].propellantMassKg : fallbackStage.propellantMassKg
                },
                set: { viewModel.updateStagePropellantMass(stageIndex: index, propellantMassKg: $0) }
            )

            let stageTint: Color = index == 0 ? theme.colors.accentGoldReadable : theme.colors.accentCyanReadable

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                HStack {
                    Text("STAGE \(index + 1) · \(metric.stageName.uppercased())")
                        .apsisTextStyle(.telemetryAxis, color: stageTint, clampDynamicType: true)
                        .lineLimit(1)

                    Spacer()

                    Text("+\(OrbitalFormattingHelpers.groupedInteger(metric.idealDeltaVMetersPerSec)) m/s")
                        .apsisTextStyle(.telemetryValue, color: stageTint, clampDynamicType: true)
                }

                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Mass Ratio (m0 / mf)",
                        value: String(format: "%.2f : 1", metric.massRatio),
                        unit: "ε=\(String(format: "%.1f%%", metric.structuralFraction * 100.0))",
                        tone: index == 0 ? .gold : .cyan
                    )
                )

                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Burn Time & Liftoff TWR",
                        value: OrbitalFormattingHelpers.formatDuration(metric.burnDurationSeconds),
                        unit: String(format: "TWR %.2f", metric.initialThrustToWeight),
                        tone: .neutral
                    ),
                    showsBottomHairline: false
                )

                DeltaVThrottleSlider(
                    title: "Stage \(index + 1) Vacuum Isp",
                    value: ispBinding,
                    range: 220.0...485.0,
                    step: 2.0,
                    unitSymbol: "s",
                    negativePoleLabel: "SOLID / KEROLOX",
                    positivePoleLabel: "HYDROLOX / LH2",
                    detentValue: nil,
                    decimalPlaces: 0,
                    showPlusSignForPositive: false
                )

                DeltaVThrottleSlider(
                    title: "Stage \(index + 1) Propellant",
                    value: propBinding,
                    range: index == 0 ? 50_000.0...1_200_000.0 : 10_000.0...400_000.0,
                    step: index == 0 ? 5_000.0 : 2_000.0,
                    unitSymbol: "kg",
                    negativePoleLabel: "MIN FUEL",
                    positivePoleLabel: "MAX TANK",
                    detentValue: nil,
                    decimalPlaces: 0,
                    showPlusSignForPositive: false
                )
            }
            .padding(theme.layout.spacingSM)
            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
        }
    }

    private func payloadTyrannyChartCard(
        points: [PayloadSensitivityPoint],
        currentPayloadKg: Double,
        plannedDemandMps: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("ROCKET EQUATION PAYLOAD SENSITIVITY CURVE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            Canvas(rendersAsynchronously: false) { context, size in
                let insetX: CGFloat = 12.0
                let insetY: CGFloat = 14.0
                let plotW = max(20.0, size.width - insetX * 2.0)
                let plotH = max(20.0, size.height - insetY * 2.0)

                let minPay = points.first?.payloadMassKg ?? 0.0
                let maxPay = max(minPay + 100.0, points.last?.payloadMassKg ?? 10_000.0)
                let maxDv = max(plannedDemandMps * 1.15, points.map(\.usableDeltaVMetersPerSec).max() ?? 10_000.0)

                func pt(for sample: PayloadSensitivityPoint) -> CGPoint {
                    let xf = (sample.payloadMassKg - minPay) / (maxPay - minPay)
                    let yf = sample.usableDeltaVMetersPerSec / max(1.0, maxDv)
                    return CGPoint(
                        x: insetX + CGFloat(xf) * plotW,
                        y: insetY + (1.0 - CGFloat(yf)) * plotH
                    )
                }

                // LEO 入轨参考需求门槛横线
                let reqY = insetY + (1.0 - CGFloat(min(1.0, plannedDemandMps / maxDv))) * plotH
                var reqLine = Path()
                reqLine.move(to: CGPoint(x: insetX, y: reqY))
                reqLine.addLine(to: CGPoint(x: insetX + plotW, y: reqY))
                context.stroke(
                    reqLine,
                    with: .color(theme.colors.semanticCoral.opacity(0.65)),
                    style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0])
                )

                var curve = Path()
                for (idx, p) in points.enumerated() {
                    let cPt = pt(for: p)
                    if idx == 0 {
                        curve.move(to: cPt)
                    } else {
                        curve.addLine(to: cPt)
                    }
                }
                context.stroke(curve, with: .color(theme.colors.accentCyan), lineWidth: 2.0)

                // 当前有效载荷工作点
                let curXFrac = min(1.0, max(0.0, (currentPayloadKg - minPay) / (maxPay - minPay)))
                let curIdx = min(points.count - 1, max(0, Int((curXFrac * Double(points.count - 1)).rounded())))
                let activePt = pt(for: points[curIdx])
                let dotRect = CGRect(x: activePt.x - 4.5, y: activePt.y - 4.5, width: 9.0, height: 9.0)
                context.fill(Path(ellipseIn: dotRect), with: .color(theme.colors.accentGold))
                context.stroke(Path(ellipseIn: dotRect), with: .color(theme.colors.onAccentInk), lineWidth: 1.2)
            }
            .frame(height: 112.0)
            .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

            Text("Notice how usable delta-v drops sharply as payload grows, while the red threshold marks orbital demand.")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var lagrangeOptimalStagingCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("LAGRANGE OPTIMAL 2-STAGE VS. SSTO")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            if let opt = viewModel.optimalTwoStageComparison {
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Optimal 2-Stage GLOM (9.4 km/s)",
                        value: "\(OrbitalFormattingHelpers.groupedInteger(opt.minimumGrossMassKg / 1_000.0)) t",
                        unit: String(format: "%.0f%% S1 / %.0f%% S2", opt.optimalFirstStageDeltaVFraction * 100.0, (1.0 - opt.optimalFirstStageDeltaVFraction) * 100.0),
                        tone: .emerald
                    )
                )

                let sstoText = opt.equivalentSingleStageMassKg.map {
                    "\(OrbitalFormattingHelpers.groupedInteger($0 / 1_000.0)) t"
                } ?? "Impossible (> Mass Wall)"
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Equivalent Single-Stage (SSTO)",
                        value: sstoText,
                        unit: opt.stagingMassReductionFactor.map { String(format: "%.1f× heavier", $0) },
                        tone: .coral
                    ),
                    showsBottomHairline: false
                )
            }

            Button {
                viewModel.applyOptimalTwoStageRocketDesign(targetDeltaVMps: 9_600.0)
            } label: {
                HStack(spacing: 6.0) {
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 13.0, weight: .semibold))
                    Text("Synthesize Optimal 2-Stage Launcher")
                        .font(.system(.subheadline, design: .default, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(theme.colors.onAccentInk)
                .padding(.horizontal, 14.0)
                .frame(maxWidth: .infinity)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.colors.accentGoldReadable)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func sampleAtFraction(_ fraction: Double, in samples: [OrbitalEnergySample]) -> OrbitalEnergySample? {
        guard !samples.isEmpty else { return nil }
        let clamped = min(1.0, max(0.0, fraction.isFinite ? fraction : 0.0))
        let idx = min(samples.count - 1, max(0, Int((clamped * Double(samples.count - 1)).rounded())))
        return samples[idx]
    }
}

/// 【职责说明】：渲染覆盖全部 8 大 `OrbitalFaultCatalog` 故障场景的“故意破坏与验尸排障实验室”面板，既可内嵌在侧栏页签又可作为独立模态弹窗呈现。
/// 【设计模式】：可复用故障诊断工作台组件（Reusable Fault Autopsy View）。
/// 【设计原则】：遵循单一职责原则(SRP)、DRY 与闭环教学原则，诊断完后可一键跳转对应费曼课程复述概念。
public struct OrbitalFaultAutopsyView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OrbitalWorkbenchViewModel
    private let onOpenFeynmanLesson: (String) -> Void
    private let onDismiss: (() -> Void)?

    /// 【业务意图】：初始化轨道故障验尸实验室视图。
    /// 【边界条件】：`onDismiss` 仅在作为 `.sheet` 弹窗呈现时传入，内嵌页签时为 `nil`。
    /// 【副作用说明】：无。
    public init(
        viewModel: OrbitalWorkbenchViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void,
        onDismiss: (() -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
        self.onDismiss = onDismiss
    }

    /// 渲染 8 个故障情景目录、双轨反演异常对比遥测、根因选项矩阵及一键费曼回顾按钮。
    ///
    /// - 【业务意图】：训练学习者通过观察物理不变量背离（速度、周期、能量符号、摄动转向）精准定位错误机理。
    /// - 【边界条件】：所有交互选项与提交按钮严格保证 `>= 44pt` 触控热区。
    /// - 【副作用说明】：注入故障与提交诊断会调用视图模型并广播总线事件与触觉反馈。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            headerSection

            scenarioCatalogGrid

            if let scenario = viewModel.activeFaultScenario {
                activeFaultDiagnosisPanel(scenario: scenario)
            } else {
                EmptyObservatoryStateView(
                    kind: .astrolabe,
                    eyebrow: "BREAK-IT FAULT AUTOPSY",
                    title: "Inject an Orbital Anomaly",
                    message: "Pick any of the 8 classic astrodynamics failures above to inject corrupted physics, compare baseline vs. broken trajectories on the canvas, and diagnose the violated law."
                )
            }
        }
    }

    private var headerSection: some View {
        HStack(alignment: .center, spacing: theme.layout.spacingXS) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("BREAK-IT FAULT AUTOPSY (8 SCENARIOS)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticCoralReadable)

                Text("Deliberately break physics, compare telemetry, then teach back the fix.")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
            }

            Spacer(minLength: 4.0)

            if viewModel.activeFaultScenario != nil {
                Button {
                    viewModel.clearFaultScenario()
                } label: {
                    Text("Clear")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.inkPrimary, clampDynamicType: true)
                        .padding(.horizontal, 10.0)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true)
                }
                .buttonStyle(.plain)
            }

            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13.0, weight: .bold))
                        .foregroundStyle(theme.colors.inkPrimary)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close Fault Autopsy Sheet")
            }
        }
    }

    private var scenarioCatalogGrid: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: theme.layout.spacingXS) {
                ForEach(OrbitalFaultCatalog.allScenarios) { scenario in
                    let isSelected = viewModel.activeFaultScenario?.id == scenario.id
                    let lessonID = OrbitalLessonSeedMapper.linkedLessonID(forFaultScenarioID: scenario.id)

                    Button {
                        viewModel.injectFaultScenario(scenario.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 4.0) {
                            HStack {
                                Text(scenario.id)
                                    .apsisTextStyle(.telemetryAxis, color: isSelected ? theme.colors.onAccentInk : theme.colors.semanticCoralReadable, clampDynamicType: true)
                                Spacer()
                                Text(lessonID)
                                    .apsisTextStyle(.badgeCounter, color: isSelected ? theme.colors.onAccentInk : theme.colors.inkMuted, clampDynamicType: true)
                            }

                            Text(scenario.title)
                                .font(.system(.subheadline, design: .serif, weight: .semibold))
                                .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(width: 212.0, alignment: .leading)
                        .padding(theme.layout.spacingSM)
                        .background {
                            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                .fill(isSelected ? theme.colors.semanticCoral : theme.colors.surfaceElevated)
                                .overlay {
                                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                        .strokeBorder(
                                            isSelected ? theme.colors.semanticCoral : theme.colors.borderHairline,
                                            lineWidth: theme.layout.hairlineWidth
                                        )
                                }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Inject fault scenario \(scenario.title)")
                    .accessibilityIdentifier("apsis.orbital.fault.\(scenario.id)")
                }
            }
            .padding(.vertical, 2.0)
        }
    }

    private func activeFaultDiagnosisPanel(scenario: OrbitalFaultScenario) -> some View {
        let evaluation = viewModel.faultDiagnosticEvaluation
        let isResolved = evaluation?.isResolved ?? false
        let linkedLesson = OrbitalLessonSeedMapper.linkedLessonID(forFaultScenarioID: scenario.id)

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            // 症状与参数破坏对比框
            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                HStack {
                    Text(scenario.title)
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)

                    Spacer()

                    Text(isResolved ? "RESOLVED" : "FAULT ACTIVE")
                        .apsisTextStyle(
                            .badgeCounter,
                            color: isResolved ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable,
                            clampDynamicType: true
                        )
                }

                Text(scenario.symptomSummary)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let discrepancy = viewModel.faultDiscrepancySummary {
                    Text(discrepancy)
                        .apsisTextStyle(.captionMeta, color: theme.colors.accentGoldReadable)
                        .fixedSize(horizontal: false, vertical: true)
                }

                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Corrupted Key (\(scenario.corruptedParameterKey))",
                        value: String(format: "%.3g", scenario.faultyValue),
                        unit: "nominal: \(String(format: "%.3g", scenario.nominalValue))",
                        tone: .coral
                    ),
                    showsBottomHairline: false
                )
            }
            .padding(theme.layout.spacingMD)
            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
            .apsisFaultBeacon(
                isActive: !isResolved,
                severity: .faultActive,
                cornerRadius: theme.layout.radiusCard,
                badgeLabel: nil
            )

            // 备选根因假说列表
            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                Text("SELECT ROOT-CAUSE DIAGNOSIS")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                ForEach(Array(scenario.diagnosticOptions.enumerated()), id: \.offset) { idx, optionText in
                    let isPicked = viewModel.selectedFaultOptionIndex == idx
                    Button {
                        viewModel.submitFaultDiagnosis(selectedOptionIndex: idx)
                    } label: {
                        HStack(alignment: .top, spacing: theme.layout.spacingXS) {
                            Image(systemName: isPicked ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 16.0, weight: .semibold))
                                .foregroundStyle(
                                    isPicked
                                        ? (isResolved ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable)
                                        : theme.colors.inkMuted
                                )
                                .padding(.top, 2.0)

                            Text(optionText)
                                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)

                            Spacer(minLength: 0.0)
                        }
                        .padding(theme.layout.spacingSM)
                        .frame(minHeight: theme.layout.minimumTouchTarget, alignment: .leading)
                        .background {
                            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                .fill(isPicked ? theme.colors.surfaceOverlay : theme.colors.surfaceElevated)
                                .overlay {
                                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                        .strokeBorder(
                                            isPicked
                                                ? (isResolved ? theme.colors.semanticEmerald : theme.colors.semanticCoral)
                                                : theme.colors.borderHairline,
                                            lineWidth: isPicked ? 1.5 : theme.layout.hairlineWidth
                                        )
                                }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Diagnosis option \(idx + 1): \(optionText)")
                    .accessibilityIdentifier("apsis.orbital.faultOption.\(idx)")
                }
            }

            // 反馈与跳转回 Feynman Studio 进行口述复述巩固
            if let evaluation {
                let toneColor = evaluation.isResolved ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable
                VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                    Text(evaluation.feedbackMessage)
                        .apsisTextStyle(.bodyProse, color: toneColor)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        onDismiss?()
                        onOpenFeynmanLesson(linkedLesson)
                    } label: {
                        HStack(spacing: 6.0) {
                            Image(systemName: "text.bubble.fill")
                                .font(.system(size: 13.0, weight: .semibold))
                            Text("Teach Back Concept in \(linkedLesson)")
                                .font(.system(.subheadline, design: .default, weight: .semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(theme.colors.onAccentInk)
                        .padding(.horizontal, 14.0)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: theme.layout.minimumTouchTarget)
                        .background {
                            Capsule(style: .continuous)
                                .fill(evaluation.isResolved ? theme.colors.semanticEmeraldReadable : theme.colors.accentCyanReadable)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("apsis.orbital.teachBackFromFault")
                }
                .padding(theme.layout.spacingMD)
                .apsisInstrumentBezel(
                    tone: .elevated,
                    showCornerTicks: false,
                    accentBorderColor: toneColor.opacity(0.65)
                )
                .apsisGlow(
                    color: toneColor,
                    isActive: evaluation.isResolved,
                    intensity: .verified,
                    cornerRadius: theme.layout.radiusCard
                )
            }
        }
    }
}
