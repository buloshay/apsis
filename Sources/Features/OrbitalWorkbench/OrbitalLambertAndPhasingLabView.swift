import SwiftUI

/// 【职责说明】：标识航天动力学进阶实验室内部的三大学科专题子模块。
/// 【设计模式】：强类型子页签策略枚举（Sub-Lab Section Strategy）。
/// 【设计原则】：遵循单一职责原则(SRP)与接口隔离原则(ISP)，将长程转移与奥伯特实验室、兰伯特交会调相实验室与相空间衰减实验室清晰隔离。
public enum OrbitalAstroLabSection: String, CaseIterable, Sendable, Hashable, Identifiable {
    /// 行星际窗口、木星引力弹弓、11.94 双椭圆拐点与奥伯特深井点火。
    case transfersAndOberth
    /// 同轨调相交会悖论（`SPC-02`）与通用兰伯特两点边值瞄准求解器。
    case lambertAndPhasing
    /// 开普勒速度矢端图、初始轨道六根数雕刻器、US76 大气衰减与洛希潮汐环带。
    case sculptorAndDecay

    /// `Identifiable` 唯一标识。
    public var id: String { rawValue }

    /// 面向标准检视栏宽度的英文页签标题。
    public var title: String {
        switch self {
        case .transfersAndOberth: return "Transfers & Oberth"
        case .lambertAndPhasing: return "Lambert & Phasing"
        case .sculptorAndDecay: return "Orbit & Decay"
        }
    }

    /// 面向 393pt 窄屏胶囊的简洁英文标题。
    public var compactTitle: String {
        switch self {
        case .transfersAndOberth: return "Transfers"
        case .lambertAndPhasing: return "Lambert"
        case .sculptorAndDecay: return "Decay"
        }
    }

    /// 对应 SF Symbols 图标名。
    public var systemImage: String {
        switch self {
        case .transfersAndOberth: return "arrow.triangle.branch"
        case .lambertAndPhasing: return "scope"
        case .sculptorAndDecay: return "waveform.path.ecg"
        }
    }
}

/// 【职责说明】：航天动力学高阶实验室统一调度中心，依据当前激活费曼课程智能切换最相关的互动专题实验室，并提供课程回流按钮。
/// 【设计模式】：外观聚合容器视图（Astro Lab Hub Facade View）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，子模块之间彼此独立。
public struct OrbitalAstroLabHubView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: OrbitalWorkbenchViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    @State private var activeSection: OrbitalAstroLabSection = .transfersAndOberth

    /// 【业务意图】：构建航天动力学高阶实验室调度中心。
    /// 【边界条件】：绑定共享视图模型与费曼学习室跳转回调。
    /// 【副作用说明】：无。
    public init(
        viewModel: OrbitalWorkbenchViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染子实验室切换器、对应物理实验台以及一键回流费曼微课横幅。
    ///
    /// - 【业务意图】：在有限侧栏/抽屉高度内井然有序地承载 11 项专业级航天工程交互仪器。
    /// - 【边界条件】：当 `viewModel.activeLessonID` 为 `SPC-02` 自动定位兰伯特调相，`ORB-06` 自动定位洛希轨道雕刻。
    /// - 【副作用说明】：跳转费曼按钮会通知父壳路由切换至 Feynman Studio。
    public var body: some View {
        let sectionOptions = OrbitalAstroLabSection.allCases.map { item in
            PrecisionSegmentedOption(
                value: item,
                title: item.compactTitle,
                systemImage: item.systemImage,
                accessibilityIdentifier: "apsis.orbital.astrolab.\(item.rawValue)"
            )
        }

        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            PrecisionSegmentedControl(
                options: sectionOptions,
                selection: $activeSection,
                accentTone: .violet,
                accessibilityTitle: "Astrodynamics Lab Module"
            )

            switch activeSection {
            case .transfersAndOberth:
                AstrodynamicsTransferLabView(viewModel: viewModel)
            case .lambertAndPhasing:
                OrbitalLambertAndPhasingLabView(
                    viewModel: viewModel,
                    onOpenFeynmanLesson: onOpenFeynmanLesson
                )
            case .sculptorAndDecay:
                OrbitalPhaseAndDecayLabView(viewModel: viewModel)
            }

            lessonQuickJumpStrip
        }
        .onAppear {
            syncRecommendedSection(for: viewModel.activeLessonID)
        }
        .onChange(of: viewModel.activeLessonID) { _, newLessonID in
            syncRecommendedSection(for: newLessonID)
        }
    }

    private var lessonQuickJumpStrip: some View {
        let linkedLesson = recommendedLessonCode(for: activeSection)
        let summaryText = recommendedSummary(for: activeSection)

        return HStack(spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("Feynman Studio Link · \(linkedLesson)")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.semanticVioletReadable, clampDynamicType: true)

                Text(summaryText)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 8.0)

            Button {
                onOpenFeynmanLesson(linkedLesson)
            } label: {
                Label("Teach \(linkedLesson)", systemImage: "book.pages.fill")
                    .font(.system(size: 12.0, weight: .semibold))
                    .foregroundStyle(theme.colors.onAccentInk)
                    .padding(.horizontal, 12.0)
                    .padding(.vertical, 8.0)
                    .background(
                        Capsule(style: .continuous)
                            .fill(theme.colors.accentCyan)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.orbital.astrolab.openLesson")
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .recessed, showCornerTicks: false)
    }

    private func syncRecommendedSection(for lessonID: String?) {
        switch lessonID?.uppercased() {
        case "SPC-02":
            activeSection = .lambertAndPhasing
        case "ORB-02", "ORB-05", "ORB-06":
            activeSection = .sculptorAndDecay
        case "SPC-01", "SPC-03", "SPC-04", "SPC-05", "SPC-06":
            activeSection = .transfersAndOberth
        default:
            break
        }
    }

    private func recommendedLessonCode(for section: OrbitalAstroLabSection) -> String {
        switch section {
        case .transfersAndOberth: return "SPC-03"
        case .lambertAndPhasing: return "SPC-02"
        case .sculptorAndDecay: return "ORB-06"
        }
    }

    private func recommendedSummary(for section: OrbitalAstroLabSection) -> String {
        switch section {
        case .transfersAndOberth:
            return "Explain why bi-elliptic transfers overtake Hohmann past 11.94x and why Oberth favors deep gravity wells."
        case .lambertAndPhasing:
            return "Explain why catching a forward rendezvous target requires a retrograde burn, and how Lambert links two radii in fixed TOF."
        case .sculptorAndDecay:
            return "Explain how atmospheric drag accelerates low-orbit decay and why satellites inside the Roche limit shear into rings."
        }
    }
}

/// 【职责说明】：同轨交会调相悖论与通用兰伯特两点边值瞄准交互实验室，内含实时轨道相位画布与飞行时间能耗扫描曲线。
/// 【设计模式】：复合交互实验室视图（Interactive Lambert & Phasing Observatory Lab）。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与纯英语 UI 规范，物理计算严格委托 `OrbitalWorkbenchViewModel` 与 `OrbitalSimulationFacade`，零 `View.body` 实时数值求解。
public struct OrbitalLambertAndPhasingLabView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OrbitalWorkbenchViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：构建兰伯特瞄准与同轨调相交互实验室视图。
    /// 【边界条件】：绑定共享视图模型及费曼学习室跳转闭环。
    /// 【副作用说明】：无。
    public init(
        viewModel: OrbitalWorkbenchViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染同轨调相交会实验室、兰伯特瞄准几何画布以及飞行时间能耗谷底曲线。
    ///
    /// - 【业务意图】：将交会相位追赶的“反直觉逆行加速悖论”与航天工程核心的兰伯特边值难题可视化并一键注入主画布。
    /// - 【边界条件】：对 180° 奇异几何转移或低于地表的极速扫掠显示清晰英文告警与安全退化。
    /// - 【副作用说明】：点击注入按钮会改写主仿真脉冲节点序列并记入全局撤销栈。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            phasingRendezvousCard
            lambertTargetingCard
        }
    }

    // MARK: - 1. Co-Orbital Phasing Rendezvous Paradox (SPC-02)

    private var phasingRendezvousCard: some View {
        let body = viewModel.activeCentralBody
        let orbitRadius = max(
            body.equatorialRadiusMeters + 220_000.0,
            viewModel.workbenchState.missionProfile.initialElements.semiMajorAxisMeters
        )
        let phasingLeadAngleDeg = viewModel.phasingLeadAngleDeg
        let phasingLapsCount = viewModel.phasingLapsCount
        let safeLeadDeg = abs(phasingLeadAngleDeg) < 0.5 ? (phasingLeadAngleDeg >= 0 ? 1.0 : -1.0) : phasingLeadAngleDeg
        let resolvedPlan = viewModel.cachedPhasingPlan
        let planError = viewModel.phasingLabErrorMessage

        let leadAngleBinding = Binding<Double>(
            get: { viewModel.phasingLeadAngleDeg },
            set: { viewModel.updatePhasingParameters(leadAngleDeg: $0) }
        )
        let lapsBinding = Binding<Int>(
            get: { viewModel.phasingLapsCount },
            set: { viewModel.updatePhasingParameters(lapsCount: $0) }
        )

        let lapOptions = [1, 2, 3, 4].map { lap in
            PrecisionSegmentedOption(
                value: lap,
                title: lap == 1 ? "1 Lap" : "\(lap) Laps",
                systemImage: nil,
                accessibilityIdentifier: "apsis.orbital.phasing.laps.\(lap)"
            )
        }

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            labCardHeader(
                title: "Co-Orbital Phasing Rendezvous",
                subtitle: "To catch a spacecraft ahead of you, burn RETROGRADE to drop into a shorter, faster inner orbit.",
                badgeText: phasingLeadAngleDeg >= 0 ? "CATCH UP" : "HOLD BACK",
                badgeColor: phasingLeadAngleDeg >= 0 ? theme.colors.accentCyanReadable : theme.colors.accentGoldReadable
            )

            // 相位角快捷预设胶囊栏
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: theme.layout.spacingXS) {
                    quickPresetChip(title: "+30° Ahead", isActive: abs(phasingLeadAngleDeg - 30.0) < 0.5) {
                        viewModel.updatePhasingParameters(leadAngleDeg: 30.0)
                    }
                    quickPresetChip(title: "+12° Close", isActive: abs(phasingLeadAngleDeg - 12.0) < 0.5) {
                        viewModel.updatePhasingParameters(leadAngleDeg: 12.0)
                    }
                    quickPresetChip(title: "-15° Behind", isActive: abs(phasingLeadAngleDeg + 15.0) < 0.5) {
                        viewModel.updatePhasingParameters(leadAngleDeg: -15.0)
                    }
                    quickPresetChip(title: "-36° Outer Wait", isActive: abs(phasingLeadAngleDeg + 36.0) < 0.5) {
                        viewModel.updatePhasingParameters(leadAngleDeg: -36.0)
                    }
                }
            }

            if let plan = resolvedPlan {
                phasingGeometryCanvas(plan: plan, baseOrbitRadiusMeters: orbitRadius, bodyRadiusMeters: body.equatorialRadiusMeters, leadAngleDeg: safeLeadDeg)
                    .frame(height: 176.0)
                    .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

                let peAltKm = (plan.phasingPeriapsisRadiusMeters - body.equatorialRadiusMeters) / 1_000.0
                let totalHours = plan.totalRendezvousTimeSeconds / 3_600.0

                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: theme.layout.spacingXS), GridItem(.flexible(), spacing: theme.layout.spacingXS)],
                    spacing: theme.layout.spacingXS
                ) {
                    TelemetryReadoutBadge(
                        label: "BURN 1",
                        value: OrbitalFormattingHelpers.formatSignedDeltaV(plan.firstBurnSignedMetersPerSec),
                        unit: "m/s",
                        tone: plan.isRetrogradeFirstBurn ? .coral : .cyan
                    )
                    TelemetryReadoutBadge(
                        label: "TOTAL ΔV",
                        value: String(format: "%.1f", plan.totalDeltaVMetersPerSec),
                        unit: "m/s",
                        tone: .gold
                    )
                    TelemetryReadoutBadge(
                        label: "PHASING TIME",
                        value: String(format: "%.2f", totalHours),
                        unit: "hr",
                        tone: .violet
                    )
                    TelemetryReadoutBadge(
                        label: "MIN ALTITUDE",
                        value: String(format: "%.0f", peAltKm),
                        unit: "km",
                        tone: plan.isSubsurfaceImpactRisk ? .coral : .emerald
                    )
                }

                if plan.isSubsurfaceImpactRisk {
                    Label(
                        "Subsurface / dense-atmosphere impact risk! Increase phasing laps so each orbital catch-up requires less eccentricity.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .apsisTextStyle(.captionMeta, color: theme.colors.semanticCoralReadable)
                    .padding(10.0)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                            .fill(theme.colors.semanticCoral.opacity(0.12))
                    )
                }

                Text(plan.physicalMechanismExplanation)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
            } else if let planError {
                Text(planError)
                    .apsisTextStyle(.captionMeta, color: theme.colors.semanticCoralReadable)
            }

            DeltaVThrottleSlider(
                title: "Target Lead Angle (+ Ahead / − Behind)",
                value: leadAngleBinding,
                range: -60.0...60.0,
                step: 1.0,
                unitSymbol: "°",
                negativePoleLabel: "TARGET TRAILING",
                positivePoleLabel: "TARGET AHEAD",
                detentValue: nil,
                decimalPlaces: 0,
                showPlusSignForPositive: true
            )

            VStack(alignment: .leading, spacing: 6.0) {
                Text("Phasing Orbits Before Rendezvous")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)

                PrecisionSegmentedControl(
                    options: lapOptions,
                    selection: lapsBinding,
                    accentTone: .cyan,
                    accessibilityTitle: "Phasing Laps Count"
                )
            }

            labActionRow(
                injectTitle: "Inject Phasing Burns",
                injectIcon: "bolt.circle.fill",
                injectAccessibilityID: "apsis.orbital.phasing.inject",
                lessonID: "SPC-02",
                lessonColor: theme.colors.accentGold,
                lessonTextColor: theme.colors.accentGoldReadable,
                lessonAccessibilityID: "apsis.orbital.phasing.lesson"
            ) {
                viewModel.applyPhasingRendezvousManeuver(
                    leadAngleDeg: safeLeadDeg,
                    phasingLaps: phasingLapsCount
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func phasingGeometryCanvas(
        plan: PhasingRendezvousPlan,
        baseOrbitRadiusMeters: Double,
        bodyRadiusMeters: Double,
        leadAngleDeg: Double
    ) -> some View {
        let maxRadius = max(baseOrbitRadiusMeters, plan.phasingApoapsisRadiusMeters) * 1.12
        let isInnerPhasing = plan.phasingSemiMajorAxisMeters < baseOrbitRadiusMeters

        return Canvas(rendersAsynchronously: false) { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let scale = (min(size.width, size.height) * 0.44) / max(1.0, maxRadius)

            // 中心行星与地表边界圈
            let bodyPx = max(8.0, CGFloat(bodyRadiusMeters * scale))
            let bodyRect = CGRect(x: center.x - bodyPx, y: center.y - bodyPx, width: bodyPx * 2.0, height: bodyPx * 2.0)
            let bodyStroke = plan.isSubsurfaceImpactRisk ? theme.colors.semanticCoral : theme.colors.accentCyan.opacity(0.65)
            context.fill(Path(ellipseIn: bodyRect), with: .color(bodyStroke.opacity(0.18)))
            context.stroke(Path(ellipseIn: bodyRect), with: .color(bodyStroke), lineWidth: 1.4)

            // 目标主圆轨道（虚线）
            let targetPx = CGFloat(baseOrbitRadiusMeters * scale)
            let targetRect = CGRect(x: center.x - targetPx, y: center.y - targetPx, width: targetPx * 2.0, height: targetPx * 2.0)
            context.stroke(
                Path(ellipseIn: targetRect),
                with: .color(theme.colors.inkSecondary.opacity(0.55)),
                style: StrokeStyle(lineWidth: 1.3, dash: [4.0, 4.0])
            )

            // 调相椭圆轨道：追踪器位于 (+X, 0°)，此处切点在主圆上
            let a = plan.phasingSemiMajorAxisMeters
            let e = plan.phasingEccentricity
            let periAtChaser = isInnerPhasing == false
            var phasingPath = Path()
            let steps = 96
            for i in 0...steps {
                let nu = (Double(i) / Double(steps)) * 2.0 * Double.pi
                let r = (a * (1.0 - e * e)) / max(0.05, 1.0 + e * cos(nu))
                // 若为内调相椭圆，近地点位于远侧 π 处，远地点位于追逐器 (+X, 0°)
                let polarAngle = periAtChaser ? nu : (nu + Double.pi)
                let pt = CGPoint(
                    x: center.x + CGFloat(r * cos(polarAngle) * scale),
                    y: center.y - CGFloat(r * sin(polarAngle) * scale)
                )
                if i == 0 {
                    phasingPath.move(to: pt)
                } else {
                    phasingPath.addLine(to: pt)
                }
            }
            let phasingColor = isInnerPhasing ? theme.colors.accentCyan : theme.colors.accentGold
            context.stroke(
                phasingPath,
                with: .color(phasingColor),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
            )

            // 追逐器 Chaser（位于 0° 点火交点）
            let chaserPt = CGPoint(x: center.x + targetPx, y: center.y)
            let chaserRect = CGRect(x: chaserPt.x - 4.5, y: chaserPt.y - 4.5, width: 9.0, height: 9.0)
            context.fill(Path(ellipseIn: chaserRect), with: .color(theme.colors.accentCyan))
            context.stroke(Path(ellipseIn: chaserRect), with: .color(theme.colors.onAccentInk), lineWidth: 1.2)

            // 脉冲速度方向箭头（逆行向下/顺时针；顺行向上/逆时针，匹配直角屏逆时针轨道）
            let burnDirY: CGFloat = plan.isRetrogradeFirstBurn ? 28.0 : -28.0
            let burnEnd = CGPoint(x: chaserPt.x, y: chaserPt.y + burnDirY)
            drawVectorArrow(
                in: &context,
                from: chaserPt,
                to: burnEnd,
                color: plan.isRetrogradeFirstBurn ? theme.colors.semanticCoral : theme.colors.semanticEmerald,
                width: 2.2
            )

            // 目标航天器（位于 leadAngleDeg 处）
            let leadRad = AngleHelper.degreesToRadians(leadAngleDeg)
            let targetPt = CGPoint(
                x: center.x + targetPx * CGFloat(cos(leadRad)),
                y: center.y - targetPx * CGFloat(sin(leadRad))
            )
            let targetMarkerRect = CGRect(x: targetPt.x - 4.5, y: targetPt.y - 4.5, width: 9.0, height: 9.0)
            context.fill(Path(ellipseIn: targetMarkerRect), with: .color(theme.colors.accentGold))

            // 相位夹角半径参考虚线
            var phaseRays = Path()
            phaseRays.move(to: center)
            phaseRays.addLine(to: chaserPt)
            phaseRays.move(to: center)
            phaseRays.addLine(to: targetPt)
            context.stroke(
                phaseRays,
                with: .color(theme.colors.inkMuted.opacity(0.45)),
                style: StrokeStyle(lineWidth: 0.9, dash: [3.0, 3.0])
            )

            // 语义角标：C (Chaser), T (Target), Burn Dir
            drawCanvasLabel(
                in: &context,
                text: "Chaser",
                at: CGPoint(x: chaserPt.x - 26.0, y: chaserPt.y - 14.0),
                color: theme.colors.accentCyan
            )
            drawCanvasLabel(
                in: &context,
                text: "Target",
                at: CGPoint(x: targetPt.x + 6.0, y: targetPt.y - 10.0),
                color: theme.colors.accentGold
            )
            drawCanvasLabel(
                in: &context,
                text: plan.isRetrogradeFirstBurn ? "−Δv (Retro)" : "+Δv (Pro)",
                at: CGPoint(x: burnEnd.x - 58.0, y: burnEnd.y + (plan.isRetrogradeFirstBurn ? 4.0 : -14.0)),
                color: plan.isRetrogradeFirstBurn ? theme.colors.semanticCoral : theme.colors.semanticEmerald
            )
        }
    }

    // MARK: - 2. Universal Lambert Boundary-Value Targeting Lab

    private var lambertTargetingCard: some View {
        let body = viewModel.activeCentralBody
        let minSafeKm = (body.equatorialRadiusMeters + 160_000.0) / 1_000.0
        let maxR2Km = max(minSafeKm + 8_000.0, (body.equatorialRadiusMeters * 9.5) / 1_000.0)
        let r1Km = min(maxR2Km * 0.85, max(minSafeKm, viewModel.lambertInitialRadiusKm))
        let r2Km = min(maxR2Km, max(minSafeKm, viewModel.lambertTargetRadiusKm))
        let lambertPhaseAngleDeg = viewModel.lambertPhaseAngleDeg
        let lambertTimeOfFlightMinutes = viewModel.lambertTimeOfFlightMinutes
        let lambertIsRetrograde = viewModel.lambertIsRetrograde

        let evaluated = viewModel.cachedLambertEvaluation
        let sweepSamples = viewModel.cachedLambertSweepSamples

        let initialRadiusBinding = Binding<Double>(
            get: { viewModel.lambertInitialRadiusKm },
            set: { viewModel.updateLambertParameters(initialRadiusKm: $0) }
        )
        let targetRadiusBinding = Binding<Double>(
            get: { viewModel.lambertTargetRadiusKm },
            set: { viewModel.updateLambertParameters(targetRadiusKm: $0) }
        )
        let phaseAngleBinding = Binding<Double>(
            get: { viewModel.lambertPhaseAngleDeg },
            set: { viewModel.updateLambertParameters(phaseAngleDeg: $0) }
        )
        let tofMinutesBinding = Binding<Double>(
            get: { viewModel.lambertTimeOfFlightMinutes },
            set: { viewModel.updateLambertParameters(timeOfFlightMinutes: $0) }
        )
        let retrogradeBinding = Binding<Bool>(
            get: { viewModel.lambertIsRetrograde },
            set: { viewModel.updateLambertParameters(isRetrograde: $0) }
        )

        let senseOptions = [
            PrecisionSegmentedOption(
                value: false,
                title: "Prograde Direct",
                systemImage: "arrow.counterclockwise",
                accessibilityIdentifier: "apsis.orbital.lambert.prograde"
            ),
            PrecisionSegmentedOption(
                value: true,
                title: "Retrograde Arc",
                systemImage: "arrow.clockwise",
                accessibilityIdentifier: "apsis.orbital.lambert.retrograde"
            )
        ]

        let isHyperbolic = (evaluated?.solution.transferElements.eccentricity ?? 0.0) >= 1.0

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            labCardHeader(
                title: "Universal Lambert Targeting Solver",
                subtitle: "Solve the orbital conic linking two position vectors P₁ → P₂ in fixed Time of Flight (TOF).",
                badgeText: isHyperbolic ? "HYPERBOLIC" : "ELLIPTICAL",
                badgeColor: isHyperbolic ? theme.colors.semanticCoralReadable : theme.colors.semanticEmeraldReadable
            )

            // 典型航天任务快速预置档位
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: theme.layout.spacingXS) {
                    quickPresetChip(title: "LEO → MEO Fast", isActive: abs(r2Km - 20_200.0) < 300.0 && !lambertIsRetrograde) {
                        viewModel.updateLambertParameters(
                            initialRadiusKm: minSafeKm + 240.0,
                            targetRadiusKm: min(maxR2Km, 20_200.0),
                            phaseAngleDeg: 135.0,
                            timeOfFlightMinutes: 140.0,
                            isRetrograde: false
                        )
                    }
                    quickPresetChip(title: "LEO → GEO Express", isActive: abs(r2Km - 42_164.0) < 400.0) {
                        viewModel.updateLambertParameters(
                            initialRadiusKm: minSafeKm + 220.0,
                            targetRadiusKm: min(maxR2Km, 42_164.0),
                            phaseAngleDeg: 162.0,
                            timeOfFlightMinutes: 265.0,
                            isRetrograde: false
                        )
                    }
                    quickPresetChip(title: "Sharp 72° Intercept", isActive: abs(lambertPhaseAngleDeg - 72.0) < 1.0) {
                        viewModel.updateLambertParameters(
                            initialRadiusKm: minSafeKm + 400.0,
                            targetRadiusKm: min(maxR2Km, minSafeKm + 7_600.0),
                            phaseAngleDeg: 72.0,
                            timeOfFlightMinutes: 52.0,
                            isRetrograde: false
                        )
                    }
                    quickPresetChip(title: "Retrograde Intercept", isActive: lambertIsRetrograde) {
                        viewModel.updateLambertParameters(
                            initialRadiusKm: minSafeKm + 500.0,
                            targetRadiusKm: min(maxR2Km, minSafeKm + 11_000.0),
                            phaseAngleDeg: 225.0,
                            timeOfFlightMinutes: 145.0,
                            isRetrograde: true
                        )
                    }
                }
            }

            if let evaluated {
                if let err = evaluated.errorMessage {
                    Text(err)
                        .apsisTextStyle(.captionMeta, color: theme.colors.semanticCoralReadable)
                        .padding(10.0)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                .fill(theme.colors.semanticCoral.opacity(0.12))
                        )
                }

                lambertConicCanvas(model: evaluated, bodyRadiusMeters: body.equatorialRadiusMeters)
                    .frame(height: 196.0)
                    .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: theme.layout.spacingXS), GridItem(.flexible(), spacing: theme.layout.spacingXS)],
                    spacing: theme.layout.spacingXS
                ) {
                    TelemetryReadoutBadge(
                        label: "DEPARTURE ΔV₁",
                        value: String(format: "%.0f", evaluated.departureDeltaVMps),
                        unit: "m/s",
                        tone: .cyan
                    )
                    TelemetryReadoutBadge(
                        label: "ARRIVAL ΔV₂",
                        value: String(format: "%.0f", evaluated.arrivalDeltaVMps),
                        unit: "m/s",
                        tone: .gold
                    )
                    TelemetryReadoutBadge(
                        label: "TOTAL ΔV",
                        value: String(format: "%.0f", evaluated.totalDeltaVMps),
                        unit: "m/s",
                        tone: .violet
                    )
                    TelemetryReadoutBadge(
                        label: "CONIC ECC (e)",
                        value: String(format: "%.3f", evaluated.solution.transferElements.eccentricity),
                        unit: "\(evaluated.solution.iterations) iter",
                        tone: evaluated.solution.transferElements.eccentricity >= 1.0 ? .coral : .emerald
                    )
                }
            }

            // TOF 飞行时间扫频能耗（Porkchop 剖面图）
            if !sweepSamples.isEmpty {
                lambertSweepCanvas(samples: sweepSamples, currentTofMinutes: lambertTimeOfFlightMinutes)
                    .frame(height: 112.0)
                    .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
            }

            PrecisionSegmentedControl(
                options: senseOptions,
                selection: retrogradeBinding,
                accentTone: .violet,
                accessibilityTitle: "Lambert Orbit Sense"
            )

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    lambertSweepDial(binding: phaseAngleBinding, diameter: 134.0)
                    lambertTofDial(binding: tofMinutesBinding, diameter: 134.0)
                }

                VStack(spacing: theme.layout.spacingXS) {
                    lambertSweepDial(binding: phaseAngleBinding, diameter: 146.0)
                    lambertTofDial(binding: tofMinutesBinding, diameter: 146.0)
                }
            }

            DeltaVThrottleSlider(
                title: "Departure Radius r₁",
                value: initialRadiusBinding,
                range: minSafeKm...(maxR2Km * 0.72),
                step: 100.0,
                unitSymbol: "km",
                negativePoleLabel: "LOW ORBIT",
                positivePoleLabel: "HIGH DEP",
                detentValue: nil,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )

            DeltaVThrottleSlider(
                title: "Target Radius r₂",
                value: targetRadiusBinding,
                range: minSafeKm...maxR2Km,
                step: 200.0,
                unitSymbol: "km",
                negativePoleLabel: "INNER",
                positivePoleLabel: "OUTER ARC",
                detentValue: nil,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )

            labActionRow(
                injectTitle: "Inject Lambert Transfer",
                injectIcon: "location.north.line.fill",
                injectAccessibilityID: "apsis.orbital.lambert.inject",
                lessonID: "SPC-01",
                lessonColor: theme.colors.semanticViolet,
                lessonTextColor: theme.colors.semanticVioletReadable,
                lessonAccessibilityID: "apsis.orbital.lambert.lesson"
            ) {
                viewModel.applyLambertTransferManeuver(
                    initialRadiusKm: r1Km,
                    targetRadiusKm: r2Km,
                    phaseAngleDeg: lambertPhaseAngleDeg,
                    timeOfFlightMinutes: lambertTimeOfFlightMinutes,
                    isRetrograde: lambertIsRetrograde
                )
            }

            if let evaluated {
                Text(
                    String(
                        format: "Universal-variable Stumpff convergence: %d iterations, TOF residual %.3f ms.",
                        evaluated.solution.iterations,
                        abs(evaluated.solution.timeResidualSeconds) * 1_000.0
                    )
                )
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func lambertSweepDial(binding: Binding<Double>, diameter: CGFloat) -> some View {
        OrbitalDialControl(
            title: "Sweep Angle (Δν)",
            subtitle: "P₁ to P₂ transfer arc",
            value: binding,
            range: 20.0...320.0,
            step: 1.0,
            fineStep: 1.0,
            wrapsAround: false,
            unitSymbol: "°",
            decimalPlaces: 0,
            diameter: diameter
        )
    }

    private func lambertTofDial(binding: Binding<Double>, diameter: CGFloat) -> some View {
        OrbitalDialControl(
            title: "Time of Flight",
            subtitle: "Fixed transit duration",
            value: binding,
            range: 20.0...480.0,
            step: 5.0,
            fineStep: 1.0,
            wrapsAround: false,
            unitSymbol: "m",
            decimalPlaces: 0,
            diameter: diameter
        )
    }

    private func lambertConicCanvas(model: LambertEvaluatedModel, bodyRadiusMeters: Double) -> some View {
        let r1 = model.departurePosMeters.magnitude
        let r2 = model.arrivalPosMeters.magnitude
        let maxArcR = model.transferArcPointsMeters.map { hypot($0.x, $0.y) }.max() ?? max(r1, r2)
        let boundRadius = max(bodyRadiusMeters * 1.4, max(r1, max(r2, maxArcR))) * 1.15

        return Canvas(rendersAsynchronously: false) { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.52)
            let scale = (min(size.width, size.height) * 0.43) / max(1.0, boundRadius)

            // 中心行星圈
            let bodyPx = max(7.0, CGFloat(bodyRadiusMeters * scale))
            let bodyRect = CGRect(x: center.x - bodyPx, y: center.y - bodyPx, width: bodyPx * 2.0, height: bodyPx * 2.0)
            context.fill(Path(ellipseIn: bodyRect), with: .color(theme.colors.accentCyan.opacity(0.22)))
            context.stroke(Path(ellipseIn: bodyRect), with: .color(theme.colors.accentCyan.opacity(0.7)), lineWidth: 1.1)

            // 出发与到达基准圆周
            let r1Px = CGFloat(r1 * scale)
            let r2Px = CGFloat(r2 * scale)
            let ringPairs: [(CGFloat, Color)] = [
                (r1Px, theme.colors.inkSecondary.opacity(0.5)),
                (r2Px, theme.colors.accentGold.opacity(0.55))
            ]
            for (radPx, col) in ringPairs {
                let rect = CGRect(x: center.x - radPx, y: center.y - radPx, width: radPx * 2.0, height: radPx * 2.0)
                context.stroke(
                    Path(ellipseIn: rect),
                    with: .color(col),
                    style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0])
                )
            }

            // 兰伯特真实解析圆锥曲线转移弧（由 P1 至 P2）
            if model.transferArcPointsMeters.count >= 2 {
                var arcPath = Path()
                for (index, ptM) in model.transferArcPointsMeters.enumerated() {
                    let pt = CGPoint(
                        x: center.x + CGFloat(ptM.x * scale),
                        y: center.y - CGFloat(ptM.y * scale)
                    )
                    if index == 0 {
                        arcPath.move(to: pt)
                    } else {
                        arcPath.addLine(to: pt)
                    }
                }
                let arcColor = model.solution.transferElements.eccentricity >= 1.0
                    ? theme.colors.semanticCoral
                    : theme.colors.accentCyan
                context.stroke(
                    arcPath,
                    with: .color(arcColor),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                )
            }

            // 出发点 P1 与到达点 P2 空间标记
            let p1 = CGPoint(
                x: center.x + CGFloat(model.departurePosMeters.x * scale),
                y: center.y - CGFloat(model.departurePosMeters.y * scale)
            )
            let p2 = CGPoint(
                x: center.x + CGFloat(model.arrivalPosMeters.x * scale),
                y: center.y - CGFloat(model.arrivalPosMeters.y * scale)
            )

            // P1 矢量箭头（圆轨道速度 vs 出发脉冲 Δv1）
            let velScale: CGFloat = 24.0 / CGFloat(max(1_000.0, model.solution.departureVelocityMetersPerSec.magnitude))
            let vDepTip = CGPoint(
                x: p1.x + CGFloat(model.solution.departureVelocityMetersPerSec.x) * velScale,
                y: p1.y - CGFloat(model.solution.departureVelocityMetersPerSec.y) * velScale
            )
            let vCircTip = CGPoint(
                x: p1.x + CGFloat(model.circularDepartureVelMetersPerSec.x) * velScale,
                y: p1.y - CGFloat(model.circularDepartureVelMetersPerSec.y) * velScale
            )
            drawVectorArrow(in: &context, from: p1, to: vCircTip, color: theme.colors.inkMuted, width: 1.2)
            drawVectorArrow(in: &context, from: p1, to: vDepTip, color: theme.colors.accentCyan, width: 1.9)
            drawVectorArrow(in: &context, from: vCircTip, to: vDepTip, color: theme.colors.semanticCoral, width: 2.0)

            let p1Rect = CGRect(x: p1.x - 4.5, y: p1.y - 4.5, width: 9.0, height: 9.0)
            let p2Rect = CGRect(x: p2.x - 4.5, y: p2.y - 4.5, width: 9.0, height: 9.0)
            context.fill(Path(ellipseIn: p1Rect), with: .color(theme.colors.accentCyan))
            context.fill(Path(ellipseIn: p2Rect), with: .color(theme.colors.accentGold))

            // 弦矢与焦点位置连线
            var chord = Path()
            chord.move(to: center)
            chord.addLine(to: p1)
            chord.move(to: center)
            chord.addLine(to: p2)
            context.stroke(
                chord,
                with: .color(theme.colors.inkMuted.opacity(0.45)),
                style: StrokeStyle(lineWidth: 0.9, dash: [3.0, 3.0])
            )

            drawCanvasLabel(in: &context, text: "P₁", at: CGPoint(x: p1.x + 6.0, y: p1.y + 6.0), color: theme.colors.accentCyan)
            drawCanvasLabel(in: &context, text: "P₂", at: CGPoint(x: p2.x + 6.0, y: p2.y - 12.0), color: theme.colors.accentGold)
            drawCanvasLabel(in: &context, text: "Δv₁", at: CGPoint(x: vDepTip.x + 5.0, y: vDepTip.y - 4.0), color: theme.colors.semanticCoral)
        }
    }

    private func lambertSweepCanvas(samples: [LambertSweepPoint], currentTofMinutes: Double) -> some View {
        let minDv = samples.map(\.totalDeltaV).min() ?? 0.0
        let maxDv = max(minDv + 100.0, samples.map(\.totalDeltaV).max() ?? 10_000.0)
        let minTof = samples.first?.tofMinutes ?? 20.0
        let maxTof = max(minTof + 10.0, samples.last?.tofMinutes ?? 480.0)
        let bestSample = samples.min(by: { $0.totalDeltaV < $1.totalDeltaV })

        return Canvas(rendersAsynchronously: false) { context, size in
            let insetX: CGFloat = 12.0
            let insetTop: CGFloat = 22.0
            let insetBottom: CGFloat = 14.0
            let plotW = max(10.0, size.width - insetX * 2.0)
            let plotH = max(10.0, size.height - insetTop - insetBottom)

            func point(tof: Double, dv: Double) -> CGPoint {
                let xf = (tof - minTof) / (maxTof - minTof)
                let yf = min(1.0, max(0.0, (dv - minDv) / (maxDv - minDv)))
                return CGPoint(
                    x: insetX + CGFloat(xf) * plotW,
                    y: insetTop + (1.0 - CGFloat(yf)) * plotH
                )
            }

            var curve = Path()
            for (idx, s) in samples.enumerated() {
                let pt = point(tof: s.tofMinutes, dv: s.totalDeltaV)
                if idx == 0 { curve.move(to: pt) } else { curve.addLine(to: pt) }
            }
            context.stroke(curve, with: .color(theme.colors.accentCyan), lineWidth: 2.0)

            // 最省燃料谷底点高亮
            if let best = bestSample {
                let bestPt = point(tof: best.tofMinutes, dv: best.totalDeltaV)
                let dot = CGRect(x: bestPt.x - 4.0, y: bestPt.y - 4.0, width: 8.0, height: 8.0)
                context.fill(Path(ellipseIn: dot), with: .color(theme.colors.semanticEmerald))
                drawCanvasLabel(
                    in: &context,
                    text: String(format: "Min %.0f m/s @ %.0fm", best.totalDeltaV, best.tofMinutes),
                    at: CGPoint(x: min(size.width - 140.0, max(12.0, bestPt.x - 42.0)), y: 5.0),
                    color: theme.colors.semanticEmerald
                )
            }

            // 当前用户所选 TOF 竖向游标线
            let userNormX = min(1.0, max(0.0, (currentTofMinutes - minTof) / (maxTof - minTof)))
            let userX = insetX + CGFloat(userNormX) * plotW
            var cursor = Path()
            cursor.move(to: CGPoint(x: userX, y: insetTop))
            cursor.addLine(to: CGPoint(x: userX, y: insetTop + plotH))
            context.stroke(
                cursor,
                with: .color(theme.colors.accentGold),
                style: StrokeStyle(lineWidth: 1.2, dash: [3.0, 3.0])
            )
        }
    }

    // MARK: - Shared UI & Drawing Helpers

    private func labActionRow(
        injectTitle: String,
        injectIcon: String,
        injectAccessibilityID: String,
        lessonID: String,
        lessonColor: Color,
        lessonTextColor: Color,
        lessonAccessibilityID: String,
        onInject: @escaping () -> Void
    ) -> some View {
        HStack(spacing: theme.layout.spacingXS) {
            Button(action: onInject) {
                Label(injectTitle, systemImage: injectIcon)
                    .font(.system(size: 12.0, weight: .semibold))
                    .foregroundStyle(theme.colors.onAccentInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10.0)
                    .background(
                        RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                            .fill(theme.colors.accentCyan)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(injectAccessibilityID)

            Button {
                onOpenFeynmanLesson(lessonID)
            } label: {
                Label(lessonID, systemImage: "lightbulb.fill")
                    .font(.system(size: 12.0, weight: .semibold))
                    .foregroundStyle(lessonTextColor)
                    .padding(.horizontal, 14.0)
                    .padding(.vertical, 10.0)
                    .background(
                        RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                            .fill(lessonColor.opacity(0.14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                    .stroke(lessonColor.opacity(0.45), lineWidth: 1.0)
                            )
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(lessonAccessibilityID)
        }
    }

    private func labCardHeader(
        title: String,
        subtitle: String,
        badgeText: String,
        badgeColor: Color
    ) -> some View {
        HStack(alignment: .top, spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 3.0) {
                Text(title.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkPrimary)

                Text(subtitle)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
            }

            Spacer(minLength: 6.0)

            Text(badgeText)
                .apsisTextStyle(.badgeCounter, color: badgeColor, clampDynamicType: true)
                .padding(.horizontal, 8.0)
                .padding(.vertical, 4.0)
                .background(
                    Capsule(style: .continuous)
                        .fill(badgeColor.opacity(0.14))
                )
        }
    }

    private func quickPresetChip(
        title: String,
        isActive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(isActive ? theme.colors.onAccentInk : theme.colors.inkPrimary)
                .padding(.horizontal, 10.0)
                .padding(.vertical, 6.0)
                .background(
                    Capsule(style: .continuous)
                        .fill(isActive ? theme.colors.accentCyan : theme.colors.surfaceElevated)
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(isActive ? Color.clear : theme.colors.inkMuted.opacity(0.32), lineWidth: 0.9)
                        )
                )
        }
        .buttonStyle(.plain)
    }

    private func drawVectorArrow(
        in context: inout GraphicsContext,
        from start: CGPoint,
        to end: CGPoint,
        color: Color,
        width: CGFloat
    ) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 3.0 else { return }

        var shaft = Path()
        shaft.move(to: start)
        shaft.addLine(to: end)
        context.stroke(shaft, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))

        let angle = atan2(dy, dx)
        let headLen: CGFloat = 6.5
        var head = Path()
        head.move(to: end)
        head.addLine(to: CGPoint(x: end.x - headLen * cos(angle - 0.45), y: end.y - headLen * sin(angle - 0.45)))
        head.move(to: end)
        head.addLine(to: CGPoint(x: end.x - headLen * cos(angle + 0.45), y: end.y - headLen * sin(angle + 0.45)))
        context.stroke(head, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    private func drawCanvasLabel(
        in context: inout GraphicsContext,
        text: String,
        at origin: CGPoint,
        color: Color
    ) {
        let resolved = context.resolve(
            Text(text)
                .font(.system(size: 10.0, weight: .semibold, design: .monospaced))
                .foregroundStyle(color)
        )
        context.draw(resolved, at: origin, anchor: .topLeading)
    }
}
