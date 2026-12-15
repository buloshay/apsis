import Foundation
import SwiftUI

/// 【职责说明】：承载天球实验室三大地月系统核心实验的交互主画布视图——$5.145^\circ$ 黄白交角与日月食本影/伪本影圆锥剖面、$360^\circ$ 双峰微分引潮力矢量环及月相照明与 $1:1$ 潮汐锁定力矩分析。
/// 【设计模式】：观察者驱动视图组合器（State-Observed Composite View）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，严格经由 `CelestialLabViewModel` 读取数据快照与派发操作，全面使用双主题高对比色彩令牌。
public struct EclipseAndTidesLabView: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: CelestialLabViewModel

    /// 【业务意图】：使用共享天球实验视图模型构造日月食与潮汐画布。
    /// 【边界条件】：依赖注入非空。
    /// 【副作用说明】：无。
    public init(viewModel: CelestialLabViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染子透镜切换条、实时高对比科学画布以及底部时间与参数摘要带。
    ///
    /// - 【业务意图】：在 iPad 大画布与 iPhone 393pt 窄屏上均能无裁剪清晰观测三维交食影锥与潮汐引力矢环。
    /// - 【边界条件】：所有文本均为地道英文科学标注；不使用 `Date()`。
    /// - 【副作用说明】：无。
    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: theme.layout.spacingMD) {
                headerControlBar

                switch viewModel.eclipseTidesLens {
                case .shadowConesAndNodes:
                    shadowConesAndNodesSection
                case .tidalVectorRing:
                    tidalVectorRingSection
                case .lunarPhaseAndLocking:
                    lunarPhaseAndLockingSection
                }
            }
            .padding(.horizontal, theme.layout.spacingMD)
            .padding(.vertical, theme.layout.spacingSM)
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - 顶部透镜选择与快速模式栏

    private var headerControlBar: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingSM) {
                PrecisionSegmentedControl(
                    options: EclipseTidesLens.segmentedOptions,
                    selection: $viewModel.eclipseTidesLens,
                    accentTone: .cyan,
                    accessibilityTitle: "Eclipse and Tides Lens"
                )

                Spacer(minLength: 8.0)

                eclipseHeaderPills
            }

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                PrecisionSegmentedControl(
                    options: EclipseTidesLens.segmentedOptions,
                    selection: $viewModel.eclipseTidesLens,
                    accentTone: .cyan,
                    accessibilityTitle: "Eclipse and Tides Lens"
                )
                eclipseHeaderPills
            }
        }
    }

    private var eclipseHeaderPills: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingXS) {
                eclipseNodeBadge
                eclipseInclinationBadge
            }

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                eclipseNodeBadge
                eclipseInclinationBadge
            }
        }
    }

    private var eclipseNodeBadge: some View {
        TelemetryReadoutBadge(
            label: "NODE",
            value: String(format: "%.1f°", viewModel.lunarOrbit.angularDistanceToNearestNodeDeg),
            tone: viewModel.lunarOrbit.angularDistanceToNearestNodeDeg <= 12.0 ? .gold : .cyan
        )
    }

    private var eclipseInclinationBadge: some View {
        TelemetryReadoutBadge(
            label: "INCL",
            value: String(format: "%.2f°", viewModel.lunarOrbit.lunarInclinationDeg),
            tone: abs(viewModel.lunarOrbit.lunarInclinationDeg - LunarTidalConstants.nominalLunarInclinationDeg) > 1.2 ? .coral : .emerald
        )
    }

    // MARK: - 透镜 1：5.145° 黄白交角与三维日月食影锥

    private var shadowConesAndNodesSection: some View {
        let snapshot = viewModel.eclipseSnapshot
        let metrics = viewModel.eclipseDiagramMetrics

        return VStack(spacing: theme.layout.spacingMD) {
            eclipseBannerStrip(snapshot: snapshot, metrics: metrics)

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: theme.layout.spacingMD) {
                    nodalCrossSectionCard
                        .frame(maxWidth: .infinity)
                    shadowRayConeCard(snapshot: snapshot, metrics: metrics)
                        .frame(maxWidth: .infinity)
                }

                VStack(spacing: theme.layout.spacingMD) {
                    nodalCrossSectionCard
                    shadowRayConeCard(snapshot: snapshot, metrics: metrics)
                }
            }

            contactDurationBar(snapshot: snapshot, metrics: metrics)

            upcomingEclipseTimelineCard
        }
    }

    private func eclipseBannerStrip(
        snapshot: EclipseGeometrySnapshot,
        metrics: EclipseDiagramMetrics
    ) -> some View {
        let statusTone: TelemetryTone
        switch snapshot.classification {
        case .total, .hybrid:
            statusTone = .gold
        case .annular:
            statusTone = .cyan
        case .partial, .penumbral:
            statusTone = .violet
        case .none:
            statusTone = .neutral
        }

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingSM) {
                eclipseModeToggleButton
                Spacer(minLength: 4.0)
                eclipseBannerBadges(snapshot: snapshot, metrics: metrics, statusTone: statusTone, layoutStyle: .compactInline)
            }

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                eclipseModeToggleButton
                eclipseBannerBadges(snapshot: snapshot, metrics: metrics, statusTone: statusTone, layoutStyle: .stackedCard)
            }
        }
        .padding(.horizontal, 12.0)
        .padding(.vertical, 8.0)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: false)
    }

    private var eclipseModeToggleButton: some View {
        Button {
            viewModel.setEclipseIsSolar(!viewModel.eclipseIsSolar)
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: viewModel.eclipseIsSolar ? "sun.max.fill" : "moon.fill")
                Text(viewModel.eclipseIsSolar ? "Solar Cone Mode" : "Lunar Cone Mode")
            }
            .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
            .apsisLabPillChipChrome(theme: theme, isHighlighted: true, accentColor: theme.colors.accentCyan.opacity(0.65), verticalPadding: 8.0)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.eclipse.toggleSolarLunar")
    }

    private func eclipseBannerBadges(
        snapshot: EclipseGeometrySnapshot,
        metrics: EclipseDiagramMetrics,
        statusTone: TelemetryTone,
        layoutStyle: TelemetryBadgeLayoutStyle
    ) -> some View {
        let classBadge = TelemetryReadoutBadge(label: "CLASS", value: snapshot.classification.displayTitle, tone: statusTone, layoutStyle: layoutStyle)
        let obscBadge = TelemetryReadoutBadge(label: "OBSC", value: String(format: "%.0f%%", snapshot.obscurationFraction * 100.0), tone: .gold, layoutStyle: layoutStyle)
        let durBadge = TelemetryReadoutBadge(label: "DUR", value: String(format: "%.1f", metrics.contactDurations.primaryStageDurationMinutes), unit: "m", tone: .cyan, layoutStyle: layoutStyle)

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 6.0) {
                classBadge
                obscBadge
                durBadge
            }

            VStack(alignment: .leading, spacing: 4.0) {
                HStack(spacing: 6.0) {
                    classBadge
                    obscBadge
                }
                durBadge
            }
        }
    }

    private var nodalCrossSectionCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            adaptiveCardHeader(
                title: "5.145° LUNAR NODAL LINE & ECLIPTIC CROSSING",
                trailingText: "LAT \(String(format: "%+.2f°", viewModel.displayedLunarEclipticLatitudeDeg))",
                trailingColor: theme.colors.accentCyanReadable,
                useBadgeStyle: false
            )

            Canvas { context, size in
                drawNodalCrossSection(in: &context, size: size)
            }
            .apsisLabCanvasViewport(height: 230.0, theme: theme)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func shadowRayConeCard(
        snapshot: EclipseGeometrySnapshot,
        metrics: EclipseDiagramMetrics
    ) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            adaptiveCardHeader(
                title: viewModel.eclipseIsSolar ? "UMBRA / ANTUMBRA / PENUMBRA RAYS" : "EARTH SHADOW CROSS-SECTION",
                trailingText: "SEP \(String(format: "%.3f°", snapshot.centerSeparationDeg))",
                trailingColor: theme.colors.accentGoldReadable,
                useBadgeStyle: false
            )

            Canvas { context, size in
                drawShadowRayConeAndDiskPreview(in: &context, size: size, snapshot: snapshot, metrics: metrics)
            }
            .apsisLabCanvasViewport(height: 230.0, theme: theme)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func contactDurationBar(
        snapshot: EclipseGeometrySnapshot,
        metrics: EclipseDiagramMetrics
    ) -> some View {
        let cone = metrics.shadowCone
        let dur = metrics.contactDurations
        let umbraCenterSign = cone.umbraRadiusAtTargetCenterKm >= 0.0 ? "Umbra" : "Antumbra"

        return LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 150.0), spacing: theme.layout.spacingSM)],
            spacing: theme.layout.spacingSM
        ) {
            TelemetryReadoutBadge(label: "CONVERGENCE", value: String(format: "%.0f", cone.umbraVertexLengthKm), unit: "km", tone: .cyan)
            TelemetryReadoutBadge(label: "\(umbraCenterSign.uppercased()) R", value: String(format: "%+.0f", cone.umbraRadiusAtTargetCenterKm), unit: "km", tone: cone.umbraRadiusAtTargetCenterKm >= 0.0 ? .gold : .violet)
            TelemetryReadoutBadge(label: "PARTIAL SPAN", value: String(format: "%.1f", dur.partialDurationMinutes), unit: "min", tone: .emerald)
            TelemetryReadoutBadge(label: "SYNODIC RATE", value: String(format: "%.4f", dur.relativeSynodicAngularVelocityDegPerMin), unit: "°/m", tone: .neutral)
        }
    }

    private var upcomingEclipseTimelineCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            adaptiveCardHeader(
                title: "UPCOMING ECLIPSE WINDOWS (SYNODIC NODE ALIGNMENT)",
                trailingText: "\(viewModel.upcomingEclipses.count) EVENTS",
                trailingColor: theme.colors.accentCyanReadable,
                useBadgeStyle: true
            )

            if viewModel.upcomingEclipses.isEmpty {
                Text("No solar or lunar eclipses meet alignment threshold inside 365-day search span.")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    .padding(.vertical, 8.0)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: theme.layout.spacingSM) {
                        ForEach(viewModel.upcomingEclipses.prefix(8)) { event in
                            Button {
                                viewModel.jumpToEclipseWindow(event)
                            } label: {
                                VStack(alignment: .leading, spacing: 4.0) {
                                    HStack(spacing: 5.0) {
                                        Image(systemName: event.isSolarEclipse ? "sun.max.fill" : "moon.circle.fill")
                                            .font(.system(size: 11.0))
                                            .foregroundStyle(event.isSolarEclipse ? theme.colors.accentGoldReadable : theme.colors.accentCyanReadable)
                                        Text(event.isSolarEclipse ? "SOLAR" : "LUNAR")
                                            .apsisTextStyle(.badgeCounter, color: theme.colors.inkPrimary, clampDynamicType: true)
                                    }

                                    Text(event.classification.displayTitle)
                                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)

                                    Text(
                                        String(
                                            format: "JD %.1f · %.0f%% · %.1fm",
                                            event.peakJulianDate,
                                            event.maxObscurationFraction * 100.0,
                                            event.estimatedCentralDurationMinutes
                                        )
                                    )
                                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                                }
                                .padding(.horizontal, 12.0)
                                .padding(.vertical, 8.0)
                                .background(
                                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                        .fill(theme.colors.surfacePrimary)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                        .strokeBorder(theme.colors.borderHairline, lineWidth: 0.9)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2.0)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - 透镜 2：360° 双峰微分引潮力环

    private var tidalVectorRingSection: some View {
        let summary = viewModel.tidalSummary
        let isPolarFault = viewModel.tidalFarSidePolarity < 0.0

        return VStack(spacing: theme.layout.spacingMD) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingSM) {
                    tidalSummaryBadges(summary: summary, isPolarFault: isPolarFault, layoutStyle: .compactInline)
                    Spacer(minLength: 4.0)
                    tidalPhaseToggleButton(summary: summary)
                }

                VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                    tidalSummaryBadges(summary: summary, isPolarFault: isPolarFault, layoutStyle: .stackedCard)
                    tidalPhaseToggleButton(summary: summary)
                }
            }
            .padding(.horizontal, 12.0)
            .padding(.vertical, 8.0)
            .apsisInstrumentBezel(tone: .primary, showCornerTicks: false)

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                adaptiveCardHeader(
                    title: "360° DIFFERENTIAL TIDAL GRAVITY VECTOR RING (SUB-LUNAR & ANTIPODAL)",
                    trailingText: String(format: "RANGE %.2f m", summary.peakTidalRangeMeters),
                    trailingColor: theme.colors.accentGoldReadable,
                    useBadgeStyle: false
                )

                Canvas { context, size in
                    drawDifferentialTidalRing(in: &context, size: size, samples: viewModel.tidalSamples, summary: summary)
                }
                .apsisLabCanvasViewport(
                    height: 340.0,
                    theme: theme,
                    borderColor: isPolarFault ? theme.colors.semanticCoral : nil,
                    borderWidth: isPolarFault ? 1.5 : 0.8
                )
            }
            .padding(theme.layout.spacingMD)
            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)

            tidalBreakdownCards(summary: summary)
        }
    }

    private func adaptiveCardHeader(
        title: String,
        trailingText: String,
        trailingColor: Color,
        useBadgeStyle: Bool
    ) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingXS) {
                Text(title)
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    .lineLimit(1)
                Spacer(minLength: 4.0)
                headerTrailingLabel(text: trailingText, color: trailingColor, useBadgeStyle: useBadgeStyle)
            }

            VStack(alignment: .leading, spacing: 2.0) {
                Text(title)
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                headerTrailingLabel(text: trailingText, color: trailingColor, useBadgeStyle: useBadgeStyle)
            }
        }
    }

    @ViewBuilder
    private func headerTrailingLabel(text: String, color: Color, useBadgeStyle: Bool) -> some View {
        if useBadgeStyle {
            Text(text)
                .apsisTextStyle(.badgeCounter, color: color, clampDynamicType: true)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        } else {
            Text(text)
                .apsisTextStyle(.captionMeta, color: color)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private func tidalBreakdownCards(summary: TidalFieldSummary) -> some View {
        let ratio = summary.solarWeight > 1e-6 ? summary.lunarWeight / summary.solarWeight : 2.17
        return LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 155.0), spacing: theme.layout.spacingSM)],
            spacing: theme.layout.spacingSM
        ) {
            TelemetryReadoutBadge(label: "LUNAR WEIGHT", value: String(format: "%.2fx", summary.lunarWeight), tone: .cyan)
            TelemetryReadoutBadge(label: "SOLAR WEIGHT", value: String(format: "%.2fx", summary.solarWeight), tone: .gold)
            TelemetryReadoutBadge(label: "1/r³ RATIO", value: String(format: "%.2f : 1", ratio), tone: .emerald)
            TelemetryReadoutBadge(label: "QUADRATURE LOW", value: String(format: "%+.2f", summary.quadratureLowTideMeters), unit: "m", tone: .neutral)
        }
    }

    // MARK: - 透镜 3：月相几何与 1:1 潮汐锁定制动扭矩

    private var lunarPhaseAndLockingSection: some View {
        let orbit = viewModel.lunarOrbit
        let lock = viewModel.tidalLockingAnalysis

        return VStack(spacing: theme.layout.spacingMD) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: theme.layout.spacingMD) {
                    lunarPhaseGeometryCard(orbit: orbit)
                        .frame(maxWidth: .infinity)
                    tidalLockingTorqueCard(lock: lock)
                        .frame(maxWidth: .infinity)
                }

                VStack(spacing: theme.layout.spacingMD) {
                    lunarPhaseGeometryCard(orbit: orbit)
                    tidalLockingTorqueCard(lock: lock)
                }
            }

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 155.0), spacing: theme.layout.spacingSM)],
                spacing: theme.layout.spacingSM
            ) {
                TelemetryReadoutBadge(label: "PHASE", value: orbit.phaseName.displayTitle, tone: .gold, layoutStyle: .stackedCard)
                TelemetryReadoutBadge(label: "ILLUM", value: String(format: "%.1f%%", orbit.illuminatedFraction * 100.0), tone: .cyan, layoutStyle: .stackedCard)
                TelemetryReadoutBadge(label: "RECESSION", value: String(format: "+%.2f", lock.lunarRecessionCentimetersPerYear), unit: "cm/yr", tone: .emerald, layoutStyle: .stackedCard)
                TelemetryReadoutBadge(label: "SPIN BRAKE", value: String(format: "+%.2f", lock.dayLengtheningMillisecondsPerCentury), unit: "ms/cy", tone: .violet, layoutStyle: .stackedCard)
            }
        }
    }

    private func tidalSummaryBadges(
        summary: TidalFieldSummary,
        isPolarFault: Bool,
        layoutStyle: TelemetryBadgeLayoutStyle
    ) -> some View {
        HStack(spacing: theme.layout.spacingSM) {
            TelemetryReadoutBadge(
                label: "REGIME",
                value: summary.regimeLabel,
                tone: summary.isSpringTide ? .gold : (summary.isNeapTide ? .cyan : .emerald),
                layoutStyle: layoutStyle
            )
            TelemetryReadoutBadge(
                label: "NEAR / FAR",
                value: String(format: "%.2f / %.2f", summary.nearSideMaxBulgeMeters, summary.farSideMaxBulgeMeters),
                unit: "m",
                tone: isPolarFault ? .coral : .cyan,
                layoutStyle: layoutStyle
            )
        }
    }

    private func tidalPhaseToggleButton(summary: TidalFieldSummary) -> some View {
        Button {
            viewModel.setTidalPhaseAngle(summary.isSpringTide ? 90.0 : 0.0)
        } label: {
            Text(summary.isSpringTide ? "Switch to Neap (90°)" : "Align Spring (0°)")
                .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                .padding(.horizontal, 12.0)
                .padding(.vertical, 7.0)
                .background(Capsule(style: .continuous).fill(theme.colors.surfaceElevated))
                .overlay(Capsule(style: .continuous).strokeBorder(theme.colors.accentGold.opacity(0.65), lineWidth: 1.0))
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.tides.toggleSpringNeap")
    }

    private func lunarPhaseGeometryCard(orbit: LunarOrbitSnapshot) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("TOP-DOWN SUNLIGHT HEMISPHERE VS EARTH PHASE VIEW")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            Canvas { context, size in
                drawLunarPhaseIlluminationDiagram(in: &context, size: size, orbit: orbit)
            }
            .apsisLabCanvasViewport(height: 240.0, theme: theme)

            Text("Notice: Sun always illuminates 50% of Luna; phase arises purely from Earth-Moon-Sun viewing angle, never Earth's shadow.")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func tidalLockingTorqueCard(lock: TidalLockingTorqueAnalysis) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("FRICTIONAL TIDAL BULGE LEAD & SPIN-ORBIT TORQUE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            Canvas { context, size in
                drawTidalLockingTorqueDiagram(in: &context, size: size, lock: lock)
            }
            .apsisLabCanvasViewport(height: 240.0, theme: theme)

            Text(lock.physicalIntuitionSummary)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - Canvas 绘图 1：5.145° 黄白交角三维正交视图

    private func drawNodalCrossSection(in context: inout GraphicsContext, size: CGSize) {
        let orbit = viewModel.lunarOrbit
        let ring = viewModel.lunarOrbitRingKm
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.54)
        let maxR = min(size.width * 0.39, size.height * 0.40)

        // 绘制黄道基准参考面椭圆（倾角视角约 18° 俯视以同时显出纵向黄纬高度差）
        let tiltScaleY: CGFloat = 0.34
        let eclipticRect = CGRect(
            x: center.x - maxR,
            y: center.y - maxR * tiltScaleY,
            width: maxR * 2.0,
            height: maxR * 2.0 * tiltScaleY
        )
        context.fill(
            Path(ellipseIn: eclipticRect),
            with: .color(theme.colors.accentGold.opacity(theme.isDark ? 0.08 : 0.06))
        )
        context.stroke(
            Path(ellipseIn: eclipticRect),
            with: .color(theme.colors.accentGold.opacity(0.65)),
            style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 3.0])
        )

        // 自太阳射向地球的白道坐标系方向线
        let sunDir = orbit.sunDirectionUnit
        let sunAngle = atan2(sunDir.y, sunDir.x)
        let sunRayStart = CGPoint(
            x: center.x + CGFloat(cos(sunAngle)) * maxR * 1.15,
            y: center.y + CGFloat(sin(sunAngle)) * maxR * 0.40
        )
        CelestialCanvasDrawingUtilities.drawVectorArrow(
            in: &context,
            from: sunRayStart,
            to: center,
            color: theme.colors.accentGold,
            lineWidth: 1.5,
            dashed: true
        )
        CelestialCanvasDrawingUtilities.drawPillCaption(
            in: &context,
            text: "SUNLINE",
            at: CGPoint(x: sunRayStart.x, y: max(18.0, sunRayStart.y - 12.0)),
            theme: theme,
            textColor: theme.colors.accentGoldReadable,
            fontSize: 9.0,
            isMonospaced: true
        )

        // 投影三维倾斜白道环（依据白道环真实 Z 向极值动态缩放垂直振幅，避免大倾角档溢出画布高度）
        let earthPosKm = 406_700.0
        let maxNormZ = max(0.087, ring.map { abs($0.z) / earthPosKm }.max() ?? 0.09)
        let visualZAmplifier: CGFloat = min(2.4, (size.height * 0.34) / max(1.0, maxR * CGFloat(maxNormZ)))
        func projectOrbitPoint(_ vec: Vector3D) -> CGPoint {
            let nx = CGFloat(vec.x / earthPosKm)
            let ny = CGFloat(vec.y / earthPosKm)
            let nz = CGFloat(vec.z / earthPosKm)
            return CGPoint(
                x: center.x + nx * maxR,
                y: center.y + ny * maxR * tiltScaleY - nz * maxR * visualZAmplifier
            )
        }

        if !ring.isEmpty {
            var orbitPath = Path()
            for (idx, pt) in ring.enumerated() {
                let p = projectOrbitPoint(pt)
                if idx == 0 { orbitPath.move(to: p) } else { orbitPath.addLine(to: p) }
            }
            orbitPath.closeSubpath()
            context.stroke(orbitPath, with: .color(theme.colors.accentCyan), lineWidth: 2.0)
        }

        // 升交点与降交点（黄道交线）
        let omegaRad = AngleHelper.degreesToRadians(orbit.ascendingNodeLongitudeDeg)
        let ascPos = CGPoint(x: center.x + CGFloat(cos(omegaRad)) * maxR, y: center.y + CGFloat(sin(omegaRad)) * maxR * tiltScaleY)
        let descPos = CGPoint(x: center.x - CGFloat(cos(omegaRad)) * maxR, y: center.y - CGFloat(sin(omegaRad)) * maxR * tiltScaleY)
        var nodeLine = Path()
        nodeLine.move(to: ascPos)
        nodeLine.addLine(to: descPos)
        context.stroke(nodeLine, with: .color(theme.colors.semanticEmerald.opacity(0.75)), style: StrokeStyle(lineWidth: 1.1, dash: [3.0, 3.0]))
        let clampedAscX = min(max(56.0, ascPos.x), max(56.0, size.width - 56.0))
        let clampedDescX = min(max(56.0, descPos.x), max(56.0, size.width - 56.0))
        CelestialCanvasDrawingUtilities.drawPillCaption(in: &context, text: "ASC NODE ☊", at: CGPoint(x: clampedAscX, y: ascPos.y), theme: theme, textColor: theme.colors.semanticEmeraldReadable, fontSize: 8.5, isMonospaced: true)
        CelestialCanvasDrawingUtilities.drawPillCaption(in: &context, text: "DESC NODE ☋", at: CGPoint(x: clampedDescX, y: descPos.y), theme: theme, textColor: theme.colors.semanticEmeraldReadable, fontSize: 8.5, isMonospaced: true)

        // 中心地球球体
        let earthRect = CGRect(x: center.x - 10.0, y: center.y - 10.0, width: 20.0, height: 20.0)
        context.fill(Path(ellipseIn: earthRect), with: .color(theme.colors.accentCyan.opacity(0.35)))
        context.stroke(Path(ellipseIn: earthRect), with: .color(theme.colors.accentCyan), lineWidth: 1.5)

        // 当前月球位置及黄道垂线落差标尺
        let moonPt = projectOrbitPoint(orbit.geocentricEclipticKm)
        let moonEclipticFoot = CGPoint(
            x: center.x + CGFloat(orbit.geocentricEclipticKm.x / earthPosKm) * maxR,
            y: center.y + CGFloat(orbit.geocentricEclipticKm.y / earthPosKm) * maxR * tiltScaleY
        )
        var dropLine = Path()
        dropLine.move(to: moonPt)
        dropLine.addLine(to: moonEclipticFoot)
        context.stroke(dropLine, with: .color(theme.colors.semanticCoral), lineWidth: 1.2)

        CelestialCanvasDrawingUtilities.drawLunarPhaseDisk(
            in: &context,
            center: moonPt,
            radius: 7.5,
            illuminatedFraction: orbit.illuminatedFraction,
            isWaxing: orbit.elongationFromSunDeg <= 180.0,
            theme: theme
        )
    }

    // MARK: - Canvas 绘图 2：本影/伪本影/半影圆锥光线 + 右侧视盘特写

    private func drawShadowRayConeAndDiskPreview(
        in context: inout GraphicsContext,
        size: CGSize,
        snapshot: EclipseGeometrySnapshot,
        metrics: EclipseDiagramMetrics
    ) {
        let cone = metrics.shadowCone
        let rayAreaWidth = size.width * 0.68
        let midY = size.height * 0.50

        let sunCenter = CGPoint(x: 34.0, y: midY)
        let sunR: CGFloat = 24.0
        let occluderCenter = CGPoint(x: rayAreaWidth * 0.44, y: midY)
        let occluderR: CGFloat = snapshot.isSolarEclipse ? 9.5 : 14.0
        let signedLatDeg = viewModel.displayedLunarEclipticLatitudeDeg
        let latSign: CGFloat = signedLatDeg >= 0.0 ? -1.0 : 1.0
        let normalizedSep = min(1.0, CGFloat(snapshot.centerSeparationDeg / 2.2))
        let targetYOffset = viewModel.eclipseUseParametricControls
            ? -normalizedSep * 22.0
            : latSign * normalizedSep * 22.0
        let targetR: CGFloat = snapshot.isSolarEclipse ? 14.5 : 8.5
        let targetCenter = CGPoint(x: min(rayAreaWidth - targetR - 12.0, rayAreaWidth * 0.84), y: midY + targetYOffset)

        // 计算示意性（物理极性严格忠实于 cone.umbraVertexLengthKm 与 moonDistance）交汇顶点坐标
        let occluderToTargetPx = targetCenter.x - occluderCenter.x
        let moonDistRatio = max(0.18, viewModel.eclipseMoonDistanceKm / max(1.0, cone.umbraVertexLengthKm))
        let umbraApexX = occluderCenter.x + occluderToTargetPx / CGFloat(moonDistRatio)
        let maxApexX: CGFloat = snapshot.isSolarEclipse ? (rayAreaWidth - 8.0) : (size.width * 1.45)
        let clampedApexX = min(maxApexX, max(occluderCenter.x + 28.0, umbraApexX))

        // 太阳边界外切半影线 + 内切本影线
        let penumbraHalfH = occluderR + (sunR + occluderR) * ((targetCenter.x - occluderCenter.x) / max(30.0, occluderCenter.x - sunCenter.x)) * 0.72

        context.drawLayer { rayCtx in
            rayCtx.clip(to: Path(CGRect(x: 0.0, y: 0.0, width: rayAreaWidth - 6.0, height: size.height)))

            // 填充半影暗带
            var penumbraCone = Path()
            penumbraCone.move(to: CGPoint(x: occluderCenter.x, y: midY - occluderR))
            penumbraCone.addLine(to: CGPoint(x: targetCenter.x + 12.0, y: midY - penumbraHalfH))
            penumbraCone.addLine(to: CGPoint(x: targetCenter.x + 12.0, y: midY + penumbraHalfH))
            penumbraCone.addLine(to: CGPoint(x: occluderCenter.x, y: midY + occluderR))
            penumbraCone.closeSubpath()
            rayCtx.fill(
                penumbraCone,
                with: .color(theme.colors.inkSecondary.opacity(theme.isDark ? 0.16 : 0.12))
            )

            // 填充收敛本影与顶点之后的反影锥（伪本影）
            var umbraCone = Path()
            umbraCone.move(to: CGPoint(x: occluderCenter.x, y: midY - occluderR))
            umbraCone.addLine(to: CGPoint(x: clampedApexX, y: midY))
            umbraCone.addLine(to: CGPoint(x: occluderCenter.x, y: midY + occluderR))
            umbraCone.closeSubpath()
            rayCtx.fill(
                umbraCone,
                with: .color(theme.colors.inkPrimary.opacity(theme.isDark ? 0.32 : 0.28))
            )

            if clampedApexX < targetCenter.x + 4.0 {
                let antumbraSpread = occluderR * ((targetCenter.x + 12.0) - clampedApexX) / max(10.0, clampedApexX - occluderCenter.x)
                var antumbraCone = Path()
                antumbraCone.move(to: CGPoint(x: clampedApexX, y: midY))
                antumbraCone.addLine(to: CGPoint(x: targetCenter.x + 12.0, y: midY - antumbraSpread))
                antumbraCone.addLine(to: CGPoint(x: targetCenter.x + 12.0, y: midY + antumbraSpread))
                antumbraCone.closeSubpath()
                rayCtx.fill(
                    antumbraCone,
                    with: .color(theme.colors.semanticViolet.opacity(0.22))
                )
                CelestialCanvasDrawingUtilities.drawPillCaption(in: &rayCtx, text: "ANTUMBRA", at: CGPoint(x: (clampedApexX + targetCenter.x) * 0.5, y: midY + 26.0), theme: theme, textColor: theme.colors.semanticVioletReadable, fontSize: 8.0, isMonospaced: true)
            }

            // 绘制物理切向光路边界
            var rayLines = Path()
            rayLines.move(to: CGPoint(x: sunCenter.x, y: midY - sunR))
            rayLines.addLine(to: CGPoint(x: occluderCenter.x, y: midY - occluderR))
            rayLines.addLine(to: CGPoint(x: clampedApexX, y: midY))
            rayLines.move(to: CGPoint(x: sunCenter.x, y: midY + sunR))
            rayLines.addLine(to: CGPoint(x: occluderCenter.x, y: midY + occluderR))
            rayLines.addLine(to: CGPoint(x: clampedApexX, y: midY))
            rayCtx.stroke(rayLines, with: .color(theme.colors.accentGold.opacity(0.85)), lineWidth: 1.0)

            var penLines = Path()
            penLines.move(to: CGPoint(x: sunCenter.x, y: midY + sunR))
            penLines.addLine(to: CGPoint(x: occluderCenter.x, y: midY - occluderR))
            penLines.addLine(to: CGPoint(x: targetCenter.x + 10.0, y: midY - penumbraHalfH))
            penLines.move(to: CGPoint(x: sunCenter.x, y: midY - sunR))
            penLines.addLine(to: CGPoint(x: occluderCenter.x, y: midY + occluderR))
            penLines.addLine(to: CGPoint(x: targetCenter.x + 10.0, y: midY + penumbraHalfH))
            rayCtx.stroke(penLines, with: .color(theme.colors.accentGold.opacity(0.45)), style: StrokeStyle(lineWidth: 0.85, dash: [3.0, 3.0]))

            // 绘制天体实体圆盘
            rayCtx.fill(Path(ellipseIn: CGRect(x: sunCenter.x - sunR, y: midY - sunR, width: sunR * 2.0, height: sunR * 2.0)), with: .color(theme.colors.accentGold))
            let occColor = snapshot.isSolarEclipse ? theme.colors.inkSecondary : theme.colors.accentCyan
            rayCtx.fill(Path(ellipseIn: CGRect(x: occluderCenter.x - occluderR, y: midY - occluderR, width: occluderR * 2.0, height: occluderR * 2.0)), with: .color(occColor))
            let tgtColor = snapshot.isSolarEclipse ? theme.colors.accentCyan : theme.colors.inkMuted
            rayCtx.fill(Path(ellipseIn: CGRect(x: targetCenter.x - targetR, y: targetCenter.y - targetR, width: targetR * 2.0, height: targetR * 2.0)), with: .color(tgtColor.opacity(0.75)))

            CelestialCanvasDrawingUtilities.drawCrispText(in: &rayCtx, text: snapshot.isSolarEclipse ? "Moon" : "Earth", at: CGPoint(x: occluderCenter.x, y: midY - occluderR - 14.0), color: theme.colors.inkSecondary, fontSize: 9.5)
            CelestialCanvasDrawingUtilities.drawCrispText(in: &rayCtx, text: snapshot.isSolarEclipse ? "Earth" : "Moon", at: CGPoint(x: targetCenter.x, y: targetCenter.y - targetR - 14.0), color: theme.colors.inkSecondary, fontSize: 9.5)
        }

        // 右侧 32% 区域：望远镜实景对心重叠预览圆镜
        let previewCenter = CGPoint(x: rayAreaWidth + (size.width - rayAreaWidth) * 0.5, y: midY)
        let mirrorR = min(50.0, (size.width - rayAreaWidth) * 0.44)
        let maxBodyDeg = max(0.20, max(snapshot.primaryDiskAngularRadiusDeg, snapshot.moonAngularRadiusDeg))
        let previewScale = min(72.0, (mirrorR * 0.48) / CGFloat(maxBodyDeg))
        let primaryR = min(mirrorR * 0.62, max(10.0, CGFloat(snapshot.primaryDiskAngularRadiusDeg) * previewScale))
        let secondaryR = min(mirrorR * 0.56, max(8.0, CGFloat(snapshot.moonAngularRadiusDeg) * previewScale))
        let offsetPx = min(mirrorR * 1.35, CGFloat(snapshot.centerSeparationDeg) * previewScale)
        let mirrorRect = CGRect(
            x: previewCenter.x - mirrorR,
            y: previewCenter.y - mirrorR,
            width: mirrorR * 2.0,
            height: mirrorR * 2.0
        )
        let primaryDiskColor = snapshot.isSolarEclipse
            ? theme.colors.accentGold
            : theme.colors.semanticCoral.opacity(theme.isDark ? 0.50 : 0.40)

        let secCenter = CGPoint(x: previewCenter.x + offsetPx * 0.85, y: previewCenter.y - offsetPx * 0.45)
        let secondaryRect = CGRect(x: secCenter.x - secondaryR, y: secCenter.y - secondaryR, width: secondaryR * 2.0, height: secondaryR * 2.0)
        let immersedMoonColor = snapshot.obscurationFraction > 0.25
            ? Color(red: 0.46, green: 0.19, blue: 0.15)
            : theme.colors.inkSecondary.opacity(0.62)

        context.drawLayer { previewCtx in
            previewCtx.clip(to: Path(ellipseIn: mirrorRect))
            previewCtx.fill(
                Path(ellipseIn: CGRect(x: previewCenter.x - primaryR, y: previewCenter.y - primaryR, width: primaryR * 2.0, height: primaryR * 2.0)),
                with: .color(primaryDiskColor)
            )
            previewCtx.fill(Path(ellipseIn: secondaryRect), with: .color(snapshot.isSolarEclipse ? Color.black.opacity(0.90) : immersedMoonColor))
            previewCtx.stroke(Path(ellipseIn: secondaryRect), with: .color(theme.colors.accentCyan.opacity(0.7)), lineWidth: 1.0)
        }
        context.stroke(Path(ellipseIn: mirrorRect), with: .color(theme.colors.borderHairline), lineWidth: 1.0)
        CelestialCanvasDrawingUtilities.drawPillCaption(in: &context, text: "DISK ALIGN", at: CGPoint(x: previewCenter.x, y: size.height - 16.0), theme: theme, textColor: theme.colors.inkSecondary, fontSize: 8.5, isMonospaced: true)
    }

    // MARK: - Canvas 绘图 3：360° 双峰微分引潮力矢环

    private func drawDifferentialTidalRing(
        in context: inout GraphicsContext,
        size: CGSize,
        samples: [TidalVectorSample],
        summary: TidalFieldSummary
    ) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.54)
        let sampleCount = samples.count

        // 统一根据可用视口计算大地半径与日月轨道半径，确保大潮 0° 日月圆盘边缘净距 >= 24pt 且引潮力矢量不刺穿月球圆盘
        let maxOrbitBound = max(
            96.0,
            min(size.width * 0.5 - 22.0, min(center.y - 34.0, size.height - center.y - 22.0))
        )
        let earthR = min(maxOrbitBound * 0.38, 54.0)
        let arrowScale = earthR * 0.42
        let moonR: CGFloat = 8.5
        let sunR: CGFloat = 8.5
        let moonOrbitR = min(maxOrbitBound - 42.0, earthR + arrowScale + moonR + 8.5)
        let sunOrbitR = max(moonOrbitR + moonR + sunR + 24.0, maxOrbitBound)

        let moonPt = CGPoint(x: center.x + moonOrbitR, y: center.y)
        CelestialCanvasDrawingUtilities.drawLunarPhaseDisk(
            in: &context,
            center: moonPt,
            radius: moonR,
            illuminatedFraction: 0.5,
            isWaxing: false,
            theme: theme
        )
        CelestialCanvasDrawingUtilities.drawPillCaption(
            in: &context,
            text: "MOON AXIS 0°",
            at: CGPoint(x: min(size.width - 46.0, moonPt.x - 10.0), y: moonPt.y + moonR + 13.0),
            theme: theme,
            textColor: theme.colors.accentCyanReadable,
            fontSize: 8.5,
            isMonospaced: true
        )

        let phaseRad = AngleHelper.degreesToRadians(summary.lunarSolarPhaseAngleDeg)
        let sunPt = CGPoint(
            x: center.x + CGFloat(cos(phaseRad)) * sunOrbitR,
            y: center.y - CGFloat(sin(phaseRad)) * sunOrbitR
        )
        CelestialCanvasDrawingUtilities.drawVectorArrow(
            in: &context,
            from: center,
            to: sunPt,
            color: theme.colors.accentGold.opacity(0.60),
            lineWidth: 1.2,
            dashed: true
        )
        context.fill(
            Path(ellipseIn: CGRect(x: sunPt.x - sunR, y: sunPt.y - sunR, width: sunR * 2.0, height: sunR * 2.0)),
            with: .color(theme.colors.accentGold)
        )
        let solPillY: CGFloat = sunPt.y < 78.0
            ? (sunPt.y + sunR + 13.0)
            : (sunPt.y - sunR - 13.0)
        let solPillX = min(size.width - 34.0, max(34.0, sunPt.x))
        CelestialCanvasDrawingUtilities.drawPillCaption(
            in: &context,
            text: "SOL \(Int(summary.lunarSolarPhaseAngleDeg.rounded()))°",
            at: CGPoint(x: solPillX, y: solPillY),
            theme: theme,
            textColor: theme.colors.accentGoldReadable,
            fontSize: 8.5,
            isMonospaced: true
        )

        // 绘制叠加平衡潮汐水包络多边形（正半轴沿近月 0° 与远月 180° 双峰隆起）
        if sampleCount >= 8 {
            var oceanEnvelope = Path()
            let scaleBulge = earthR * 0.30 / max(0.35, summary.peakTidalRangeMeters)
            for (idx, sample) in samples.enumerated() {
                let rad = AngleHelper.degreesToRadians(sample.surfaceAngleDeg)
                let r = earthR + CGFloat(sample.equilibriumTideMeters) * scaleBulge
                let p = CGPoint(x: center.x + CGFloat(cos(rad)) * r, y: center.y - CGFloat(sin(rad)) * r)
                if idx == 0 { oceanEnvelope.move(to: p) } else { oceanEnvelope.addLine(to: p) }
            }
            oceanEnvelope.closeSubpath()

            let envelopeColor = viewModel.tidalFarSidePolarity < 0.0 ? theme.colors.semanticCoral : theme.colors.accentCyan
            context.fill(oceanEnvelope, with: .color(envelopeColor.opacity(theme.isDark ? 0.22 : 0.16)))
            context.stroke(oceanEnvelope, with: .color(envelopeColor), lineWidth: 2.0)
        }

        // 绘制参考固体地球圆周
        let earthRect = CGRect(x: center.x - earthR, y: center.y - earthR, width: earthR * 2.0, height: earthR * 2.0)
        context.fill(Path(ellipseIn: earthRect), with: .color(theme.colors.surfaceElevated))
        context.stroke(Path(ellipseIn: earthRect), with: .color(theme.colors.inkSecondary.opacity(0.6)), lineWidth: 1.2)

        // 绘制 360° 微分潮汐矢量箭头（sample.differentialAccelerationVector 已由引擎按名义月球峰值无量纲归一化，保留朔望大小潮幅值对比且严防越界）
        let samplePeakMag = samples.map(\.differentialAccelerationVector.magnitude).max() ?? 1.0
        let maxVecMag = max(1.46, samplePeakMag.isFinite ? samplePeakMag : 1.46)
        let strideStep = max(1, sampleCount / 24)
        for idx in stride(from: 0, to: sampleCount, by: strideStep) {
            let sample = samples[idx]
            let rad = AngleHelper.degreesToRadians(sample.surfaceAngleDeg)
            let start = CGPoint(
                x: center.x + CGFloat(cos(rad)) * earthR,
                y: center.y - CGFloat(sin(rad)) * earthR
            )
            let dxNorm = CGFloat(sample.differentialAccelerationVector.x / maxVecMag)
            let dyNorm = CGFloat(sample.differentialAccelerationVector.y / maxVecMag)
            let end = CGPoint(
                x: start.x + dxNorm * arrowScale,
                y: start.y - dyNorm * arrowScale
            )
            let arrowColor = sample.radialComponent >= 0.0
                ? theme.colors.accentGold
                : theme.colors.semanticViolet
            CelestialCanvasDrawingUtilities.drawVectorArrow(
                in: &context,
                from: start,
                to: end,
                color: arrowColor,
                lineWidth: 1.5,
                headLength: 6.0,
                headHalfWidth: 3.0
            )
        }

        // 标注近月 0° 与背月 180° 隆起读数（置于顶部专用信息带避免与太阳圆盘及 SOL 徽标重叠）
        CelestialCanvasDrawingUtilities.drawPillCaption(
            in: &context,
            text: String(format: "SUB-LUNAR %+.2fm", summary.nearSideMaxBulgeMeters),
            at: CGPoint(x: min(size.width - 64.0, size.width * 0.78), y: 14.0),
            theme: theme,
            textColor: theme.colors.accentGoldReadable,
            fontSize: 8.5,
            isMonospaced: true
        )
        CelestialCanvasDrawingUtilities.drawPillCaption(
            in: &context,
            text: String(format: "ANTIPODAL %+.2fm", summary.farSideMaxBulgeMeters),
            at: CGPoint(x: max(64.0, size.width * 0.22), y: 14.0),
            theme: theme,
            textColor: viewModel.tidalFarSidePolarity < 0.0 ? theme.colors.semanticCoralReadable : theme.colors.accentCyanReadable,
            fontSize: 8.5,
            isMonospaced: true
        )
    }

    // MARK: - Canvas 绘图 4：月相照明与地心视相图 & 1:1 潮汐锁定力矩图

    private func drawLunarPhaseIlluminationDiagram(in context: inout GraphicsContext, size: CGSize, orbit: LunarOrbitSnapshot) {
        let orbitCenter = CGPoint(x: size.width * 0.34, y: size.height * 0.52)
        let orbitR = min(size.width * 0.25, size.height * 0.36)

        // 左侧平行太阳光束射入
        for row in [-1.0, 0.0, 1.0] {
            let y = orbitCenter.y + CGFloat(row) * orbitR * 0.72
            CelestialCanvasDrawingUtilities.drawVectorArrow(in: &context, from: CGPoint(x: 10.0, y: y), to: CGPoint(x: 42.0, y: y), color: theme.colors.accentGold, lineWidth: 1.3)
        }
        CelestialCanvasDrawingUtilities.drawCrispText(in: &context, text: "Sunlight", at: CGPoint(x: 30.0, y: orbitCenter.y - orbitR - 8.0), color: theme.colors.accentGoldReadable, fontSize: 9.0)

        // 月球轨道与当前距角（0° 新月位于左侧迎光，180° 满月位于右侧）
        let orbitRect = CGRect(x: orbitCenter.x - orbitR, y: orbitCenter.y - orbitR, width: orbitR * 2.0, height: orbitR * 2.0)
        context.stroke(Path(ellipseIn: orbitRect), with: .color(theme.colors.borderHairline), style: StrokeStyle(lineWidth: 1.0, dash: [3.0, 3.0]))

        let eR: CGFloat = 11.0
        let earthRect = CGRect(x: orbitCenter.x - eR, y: orbitCenter.y - eR, width: eR * 2.0, height: eR * 2.0)
        context.fill(Path(ellipseIn: earthRect), with: .color(theme.colors.accentCyan.opacity(0.45)))
        context.stroke(Path(ellipseIn: earthRect), with: .color(theme.colors.accentCyan), lineWidth: 1.2)

        // 轨道上的月球实体：永远左半迎光，右半暗夜
        let moonAngle = Double.pi - AngleHelper.degreesToRadians(orbit.elongationFromSunDeg)
        let mCenter = CGPoint(x: orbitCenter.x + CGFloat(cos(moonAngle)) * orbitR, y: orbitCenter.y - CGFloat(sin(moonAngle)) * orbitR)
        CelestialCanvasDrawingUtilities.drawLunarPhaseDisk(in: &context, center: mCenter, radius: 10.0, illuminatedFraction: 0.5, isWaxing: false, theme: theme)
        CelestialCanvasDrawingUtilities.drawVectorArrow(in: &context, from: orbitCenter, to: mCenter, color: theme.colors.semanticEmerald, lineWidth: 1.1, dashed: true)

        // 右侧 34% 展示地球上仰望看到的月相盘
        let skyPreviewCenter = CGPoint(x: size.width * 0.80, y: size.height * 0.48)
        let skyMoonR = min(40.0, size.height * 0.24)
        CelestialCanvasDrawingUtilities.drawLunarPhaseDisk(in: &context, center: skyPreviewCenter, radius: skyMoonR, illuminatedFraction: orbit.illuminatedFraction, isWaxing: orbit.elongationFromSunDeg <= 180.0, theme: theme)
        CelestialCanvasDrawingUtilities.drawPillCaption(in: &context, text: "EARTH VIEW", at: CGPoint(x: skyPreviewCenter.x, y: skyPreviewCenter.y + skyMoonR + 20.0), theme: theme, textColor: theme.colors.inkSecondary, fontSize: 8.5, isMonospaced: true)
    }

    private func drawTidalLockingTorqueDiagram(in context: inout GraphicsContext, size: CGSize, lock: TidalLockingTorqueAnalysis) {
        let earthCenter = CGPoint(x: size.width * 0.34, y: size.height * 0.52)
        let earthR = min(size.width, size.height) * 0.20
        let moonCenter = CGPoint(x: size.width * 0.80, y: size.height * 0.52)

        var axis = Path()
        axis.move(to: earthCenter)
        axis.addLine(to: moonCenter)
        context.stroke(axis, with: .color(theme.colors.borderHairline), style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0]))

        // 绘制超前角倾斜的地球海洋潮汐椭圆（摩擦拖拽导致前倾 leadAngle）
        let leadRad = AngleHelper.degreesToRadians(lock.bulgeLeadAngleDeg * 2.5)
        var bulgePath = Path()
        let rx = earthR * 1.40
        let ry = earthR * 0.90
        for idx in 0...48 {
            let theta = (Double(idx) / 48.0) * 2.0 * Double.pi
            let lx = rx * CGFloat(cos(theta))
            let ly = ry * CGFloat(sin(theta))
            let p = CGPoint(x: earthCenter.x + lx * CGFloat(cos(leadRad)) - ly * CGFloat(sin(leadRad)), y: earthCenter.y - (lx * CGFloat(sin(leadRad)) + ly * CGFloat(cos(leadRad))))
            if idx == 0 { bulgePath.move(to: p) } else { bulgePath.addLine(to: p) }
        }
        bulgePath.closeSubpath()
        context.fill(bulgePath, with: .color(theme.colors.accentCyan.opacity(0.24)))
        context.stroke(bulgePath, with: .color(theme.colors.accentCyan), lineWidth: 1.6)

        let earthRect = CGRect(x: earthCenter.x - earthR, y: earthCenter.y - earthR, width: earthR * 2.0, height: earthR * 2.0)
        context.fill(Path(ellipseIn: earthRect), with: .color(theme.colors.surfaceElevated))
        context.stroke(Path(ellipseIn: earthRect), with: .color(theme.colors.inkSecondary), lineWidth: 1.2)

        // 近月潮汐隆起对月球的切向前拉引力（正交提升轨道角动量，导致退行）
        let bulgeTip = CGPoint(x: earthCenter.x + rx * CGFloat(cos(leadRad)), y: earthCenter.y - rx * CGFloat(sin(leadRad)))
        CelestialCanvasDrawingUtilities.drawVectorArrow(in: &context, from: moonCenter, to: CGPoint(x: moonCenter.x - 14.0, y: moonCenter.y - 42.0), color: theme.colors.semanticEmerald, lineWidth: 1.8)
        CelestialCanvasDrawingUtilities.drawVectorArrow(in: &context, from: bulgeTip, to: CGPoint(x: bulgeTip.x + 12.0, y: bulgeTip.y + 34.0), color: theme.colors.semanticCoral, lineWidth: 1.8)

        CelestialCanvasDrawingUtilities.drawLunarPhaseDisk(in: &context, center: moonCenter, radius: 13.0, illuminatedFraction: 0.72, isWaxing: true, theme: theme)
        CelestialCanvasDrawingUtilities.drawPillCaption(in: &context, text: String(format: "LEAD %.1f°", lock.bulgeLeadAngleDeg), at: CGPoint(x: earthCenter.x, y: earthCenter.y + earthR + 26.0), theme: theme, textColor: theme.colors.accentCyanReadable, fontSize: 8.5, isMonospaced: true)
        CelestialCanvasDrawingUtilities.drawPillCaption(in: &context, text: "ORBITAL BOOST", at: CGPoint(x: moonCenter.x - 10.0, y: moonCenter.y - 54.0), theme: theme, textColor: theme.colors.semanticEmeraldReadable, fontSize: 8.5, isMonospaced: true)
    }
}
