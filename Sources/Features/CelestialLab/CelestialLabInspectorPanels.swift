import Foundation
import SwiftUI

/// 【职责说明】：渲染天球工作台四大子模式（星图穹顶、四季日行迹、日月食潮汐、逆行与排障）的专属仪器控制面板、费曼课程阶段 2 实时实验校验横幅以及量化遥测数据表。
/// 【设计模式】：模式分派检视器容器（Mode-Dispatched Inspector Panel）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，绝不反向调用底层引擎，所有修改通过 `CelestialLabViewModel` 语义动作路由并自动入撤销栈。
public struct CelestialLabInspectorPanel: View {

    @Environment(\.apsisTheme) private var theme
    @Bindable private var viewModel: CelestialLabViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：初始化右侧桌面检视栏与紧凑底部抽屉共享的控制检视面板。
    /// 【边界条件】：支持全部 4 种 `CelestialLabMode` 并包含课程实时目标横幅。
    /// 【副作用说明】：无。
    public init(
        viewModel: CelestialLabViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 依据当前 `activeMode` 分派精确的天体测量控制旋钮、推力滑块与遥测读数网。
    ///
    /// - 【业务意图】：保持主画布高屏占比的同时在侧栏提供桌面天文台级参数精准推演。
    /// - 【边界条件】：所有绑定均为双向受控语义调用；无任何 `Date()` 或中文 UI 字符串。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            if let verification = viewModel.lessonVerificationStatus {
                lessonVerificationCard(status: verification)
            }

            if let fault = viewModel.activeFaultScenario {
                activeFaultAlertChip(scenario: fault)
            }

            switch viewModel.activeMode {
            case .skyDome:
                skyDomeInspector
            case .seasonsAnalemma:
                seasonsAnalemmaInspector
            case .eclipseTides:
                eclipseTidesInspector
            case .retrogradeMotion:
                retrogradeMotionInspector
            }
        }
    }

    // MARK: - 费曼课程实时检验横幅与故障警报条

    private func lessonVerificationCard(status: CelestialLessonVerificationStatus) -> some View {
        let passed = status.result.isSatisfied
        let score = passed ? 1.0 : max(0.15, status.result.progressFraction)

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack(spacing: theme.layout.spacingSM) {
                ClarityRingGauge(
                    score: score,
                    title: passed ? "PASS" : "CHECK",
                    style: .compact(diameter: 60.0)
                )

                VStack(alignment: .leading, spacing: 3.0) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6.0) {
                            Text("FEYNMAN LAB · \(status.lessonID)")
                                .apsisTextStyle(.telemetryAxis, color: passed ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable)
                            Spacer()
                            Text(passed ? "VERIFIED" : "IN PROGRESS")
                                .apsisTextStyle(.badgeCounter, color: passed ? theme.colors.semanticEmeraldReadable : theme.colors.accentCyanReadable, clampDynamicType: true)
                        }

                        VStack(alignment: .leading, spacing: 2.0) {
                            Text("FEYNMAN LAB · \(status.lessonID)")
                                .apsisTextStyle(.telemetryAxis, color: passed ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable)
                            Text(passed ? "VERIFIED" : "IN PROGRESS")
                                .apsisTextStyle(.badgeCounter, color: passed ? theme.colors.semanticEmeraldReadable : theme.colors.accentCyanReadable, clampDynamicType: true)
                        }
                    }

                    Text(status.goalDescription)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                        .lineLimit(3)
                }
            }

            Text(status.result.measuredSummary)
                .apsisTextStyle(.captionMeta, color: passed ? theme.colors.semanticEmeraldReadable : theme.colors.inkSecondary)

            Button {
                onOpenFeynmanLesson(status.lessonID)
            } label: {
                HStack(spacing: 6.0) {
                    Image(systemName: "graduationcap.fill")
                    Text("Teach Back in Feynman (\(status.lessonID))")
                }
                .apsisTextStyle(.controlLabel, color: theme.colors.accentGoldReadable)
                .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                .background(
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .strokeBorder(theme.colors.accentGold.opacity(0.65), lineWidth: 1.0)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.celestial.teachBackFeynman")
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func activeFaultAlertChip(scenario: CelestialFaultScenario) -> some View {
        Button {
            viewModel.isFaultAutopsySheetPresented = true
        } label: {
            HStack(spacing: theme.layout.spacingSM) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(theme.colors.semanticCoralReadable)
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("ACTIVE FAULT · \(scenario.id)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticCoralReadable)
                    Text("\(scenario.title) — Tap to Open Autopsy")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11.0, weight: .semibold))
                    .foregroundStyle(theme.colors.inkMuted)
            }
            .padding(11.0)
            .background(
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(theme.colors.semanticCoral.opacity(theme.isDark ? 0.14 : 0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(theme.colors.semanticCoral, lineWidth: 1.1)
            )
        }
        .buttonStyle(.plain)
        .apsisFaultBeacon(isActive: true, severity: .faultActive, badgeLabel: "FAULT")
    }

    // MARK: - 模式 1：全天球星图穹顶检视器

    private var skyDomeInspector: some View {
        let projectionBinding = Binding<SkyProjectionKind>(
            get: { viewModel.rig.projectionKind },
            set: { viewModel.setProjection($0) }
        )
        let latitudeBinding = Binding<Double>(
            get: { viewModel.rig.observerLatitudeDeg },
            set: { viewModel.setObserverLatitude($0) }
        )
        let longitudeBinding = Binding<Double>(
            get: { viewModel.rig.observerLongitudeDeg },
            set: { viewModel.setObserverLongitude($0) }
        )
        let magBinding = Binding<Double>(
            get: { viewModel.rig.limitingMagnitude },
            set: { viewModel.setLimitingMagnitude($0) }
        )
        let siderealDriftMinBinding = Binding<Double>(
            get: { (viewModel.siderealToSolarRateRatio - 1.0) * 1_440.0 },
            set: { viewModel.setSiderealRateRatio(1.0 + ($0 / 1_440.0)) }
        )

        let projectionOptions = SkyProjectionKind.allCases.map { proj in
            PrecisionSegmentedOption(
                value: proj,
                title: shortProjectionTitle(proj),
                accessibilityIdentifier: "apsis.sky.projection.\(proj.rawValue)"
            )
        }

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                Text("SKY DOME PROJECTION")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)
                PrecisionSegmentedControl(
                    options: projectionOptions,
                    selection: projectionBinding,
                    accentTone: .cyan,
                    accessibilityTitle: "Sky Projection Kind"
                )
            }

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                Text("OBSERVATORY PRESETS")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: theme.layout.spacingXS) {
                        ForEach(ObserverLocationPreset.allPresets) { preset in
                            let isCurrent = abs(viewModel.rig.observerLatitudeDeg - preset.latitudeDeg) < 0.05
                                && abs(viewModel.rig.observerLongitudeDeg - preset.longitudeDeg) < 0.05
                            Button {
                                viewModel.applyLocationPreset(preset)
                            } label: {
                                Text(preset.shortChipLabel)
                                    .apsisTextStyle(.captionMeta, color: isCurrent ? theme.colors.inkPrimary : theme.colors.inkSecondary)
                                    .apsisLabPillChipChrome(
                                        theme: theme,
                                        isHighlighted: isCurrent,
                                        accentColor: theme.colors.accentGold,
                                        horizontalPadding: 10.0,
                                        verticalPadding: 6.0
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            OrbitalDialControl(
                title: "Observer Latitude",
                subtitle: "Sets Polaris altitude & circumpolar dome tilt",
                value: latitudeBinding,
                range: -89.9...89.9,
                step: 1.0,
                fineStep: 0.25,
                wrapsAround: false,
                unitSymbol: "°",
                decimalPlaces: 1,
                diameter: 158.0,
                accentColor: theme.colors.accentCyan
            )

            DeltaVThrottleSlider(
                title: "Observer Longitude",
                value: longitudeBinding,
                range: -180.0...180.0,
                step: 1.0,
                unitSymbol: "°",
                negativePoleLabel: "180°W",
                positivePoleLabel: "180°E",
                detentValue: 0.0,
                decimalPlaces: 1,
                showPlusSignForPositive: true
            )

            DeltaVThrottleSlider(
                title: "Limiting Star Magnitude",
                value: magBinding,
                range: 1.5...6.0,
                step: 0.25,
                unitSymbol: "mag",
                negativePoleLabel: "Bright 1.5",
                positivePoleLabel: "Deep 6.0",
                detentValue: 4.5,
                decimalPlaces: 2,
                showPlusSignForPositive: false
            )

            DeltaVThrottleSlider(
                title: "Sidereal vs Solar Advance",
                value: siderealDriftMinBinding,
                range: 0.0...7.5,
                step: 0.05,
                unitSymbol: "m/d",
                negativePoleLabel: "Locked 0.0",
                positivePoleLabel: "+7.5 m/d",
                detentValue: 3.9426,
                decimalPlaces: 2,
                showPlusSignForPositive: true
            )

            skyLayersSection

            let observerLat = viewModel.rig.observerLatitudeDeg
            let isPolarisAboveHorizon = observerLat >= 0.0
            TelemetryGridSection(
                title: "SKY DOME TELEMETRY",
                items: [
                    TelemetryItem(label: "LOCAL SIDEREAL", value: AngleHelper.formatHMS(viewModel.skyScene.localSiderealTimeHours), tone: .cyan),
                    TelemetryItem(
                        label: "POLARIS ALTITUDE",
                        value: isPolarisAboveHorizon ? String(format: "%+.1f", observerLat) : String(format: "%+.1f°", observerLat),
                        unit: isPolarisAboveHorizon ? "°" : "Below N Horizon",
                        tone: isPolarisAboveHorizon ? .gold : .neutral
                    ),
                    TelemetryItem(label: "HORIZON SUN RATIO", value: String(format: "%.3f", viewModel.horizonSolarFlatteningRatio), tone: viewModel.atmosphericRefractionEnabled ? .emerald : .coral),
                    TelemetryItem(label: "VISIBLE STARS", value: "\(viewModel.skyScene.stars.filter { $0.horizontal.apparentAltitudeDeg >= 0.0 }.count) / \(viewModel.skyScene.stars.count)", tone: .neutral),
                    TelemetryItem(label: "SIDEREAL RATIO", value: String(format: "%.7f", viewModel.siderealToSolarRateRatio), tone: abs(viewModel.siderealToSolarRateRatio - 1.0) < 1e-4 ? .coral : .cyan)
                ],
                badgeText: shortProjectionTitle(viewModel.rig.projectionKind)
            )
        }
    }

    private var skyLayersSection: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("DOME OVERLAYS & CATALOG")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 135.0), spacing: theme.layout.spacingXS)],
                spacing: theme.layout.spacingXS
            ) {
                layerChipButton(
                    title: "Constellations",
                    isOn: viewModel.rig.showConstellationLines,
                    systemImage: "sparkles"
                ) {
                    viewModel.toggleConstellationLines()
                }
                layerChipButton(
                    title: "Grid & Ecliptic",
                    isOn: viewModel.rig.showEclipticAndEquatorialGrid,
                    systemImage: "circle.grid.cross"
                ) {
                    viewModel.toggleEclipticAndEquatorialGrid()
                }
                layerChipButton(
                    title: "Messier Deep-Sky",
                    isOn: viewModel.rig.showDeepSkyCatalog,
                    systemImage: "hurricane"
                ) {
                    viewModel.toggleDeepSkyCatalog()
                }
                layerChipButton(
                    title: "Refraction",
                    isOn: viewModel.atmosphericRefractionEnabled,
                    systemImage: "aqi.medium"
                ) {
                    viewModel.toggleAtmosphericRefraction()
                }
            }

            Button {
                viewModel.isCatalogSheetPresented = true
            } label: {
                HStack(spacing: 6.0) {
                    Image(systemName: "magnifyingglass.circle.fill")
                    Text("Open 148-Star Search, Precession & Horizon Lab")
                }
                .apsisTextStyle(.controlLabel, color: theme.colors.accentCyanReadable)
                .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                .background(
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill(theme.colors.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .strokeBorder(theme.colors.accentCyan.opacity(0.6), lineWidth: 1.0)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.sky.openCatalogSheet")
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: false)
    }

    // MARK: - 模式 2：四季晨昏与 Analemma 检视器

    private var seasonsAnalemmaInspector: some View {
        let obliquityBinding = Binding<Double>(
            get: { viewModel.rig.axialObliquityDeg },
            set: { viewModel.setAxialObliquity($0) }
        )
        let eccentricityBinding = Binding<Double>(
            get: { viewModel.orbitalEccentricity },
            set: { viewModel.setOrbitalEccentricity($0) }
        )
        let latitudeBinding = Binding<Double>(
            get: { viewModel.rig.observerLatitudeDeg },
            set: { viewModel.setObserverLatitude($0) }
        )
        let hourBinding = Binding<Double>(
            get: { viewModel.analemmaLocalMeanHour },
            set: { viewModel.setAnalemmaLocalMeanHour($0) }
        )
        let inst = viewModel.instantaneousSolar
        let summary = viewModel.insolationSummary

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            OrbitalDialControl(
                title: "Axial Obliquity ε",
                subtitle: "Nominal Earth tilt 23.44°; 0° erases seasons",
                value: obliquityBinding,
                range: 0.0...89.9,
                step: 1.0,
                fineStep: 0.1,
                wrapsAround: false,
                unitSymbol: "°",
                decimalPlaces: 2,
                diameter: 158.0,
                accentColor: theme.colors.accentGold
            )

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    axialObliquityPresetButtons
                }

                VStack(spacing: theme.layout.spacingXS) {
                    axialObliquityPresetButtons
                }
            }

            DeltaVThrottleSlider(
                title: "Orbital Eccentricity e",
                value: eccentricityBinding,
                range: 0.0...0.25,
                step: 0.01,
                unitSymbol: "",
                negativePoleLabel: "Circular 0.00",
                positivePoleLabel: "0.25 Ellipse",
                detentValue: SolarOrbitalConstants.nominalEccentricity,
                decimalPlaces: 3,
                showPlusSignForPositive: false
            )

            DeltaVThrottleSlider(
                title: "Observer Latitude",
                value: latitudeBinding,
                range: -89.9...89.9,
                step: 1.0,
                unitSymbol: "°",
                negativePoleLabel: "90°S",
                positivePoleLabel: "90°N",
                detentValue: 0.0,
                decimalPlaces: 1,
                showPlusSignForPositive: true
            )

            DeltaVThrottleSlider(
                title: "Analemma Mean Time",
                value: hourBinding,
                range: 6.0...18.0,
                step: 0.25,
                unitSymbol: "h",
                negativePoleLabel: "06:00",
                positivePoleLabel: "18:00",
                detentValue: 12.0,
                decimalPlaces: 2,
                showPlusSignForPositive: false
            )

            analemmaToggleGroup

            cardinalSeasonButtons

            TelemetryGridSection(
                title: "SOLAR GEOMETRY & ANALEMMA",
                items: [
                    TelemetryItem(label: "DECLINATION δ", value: String(format: "%+.2f", viewModel.displayedSolarDeclinationDeg), unit: "°", tone: .gold),
                    TelemetryItem(label: "EQUATION OF TIME", value: String(format: "%+.2f", viewModel.displayedEquationOfTime.totalMinutes), unit: "min", tone: .cyan),
                    TelemetryItem(label: "DAYLIGHT SPAN", value: CelestialCanvasDrawingUtilities.formatHoursMinutes(inst.daylightHours), tone: .emerald),
                    TelemetryItem(label: "TOA SOLAR FLUX", value: String(format: "%.0f", inst.topOfAtmosphereIrradianceWattsPerSqM), unit: "W/m²", tone: .gold),
                    TelemetryItem(label: "NOON ALT RANGE", value: String(format: "%.1f° / %.1f°", summary.minNoonAltitudeDeg, summary.maxNoonAltitudeDeg), tone: .neutral)
                ],
                badgeText: viewModel.analemmaAnalysis.shapeClassification.displayTitle
            )
        }
    }

    private var axialObliquityPresetButtons: some View {
        ForEach([0.0, 23.44, 41.0], id: \.self) { presetTilt in
            Button {
                viewModel.setAxialObliquity(presetTilt)
            } label: {
                Text(String(format: "ε = %.1f°", presetTilt))
                    .apsisTextStyle(.captionMeta, color: abs(viewModel.rig.axialObliquityDeg - presetTilt) < 0.2 ? theme.colors.accentGoldReadable : theme.colors.inkSecondary)
                    .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                    .background(RoundedRectangle(cornerRadius: 6.0, style: .continuous).fill(theme.colors.surfacePrimary))
                    .overlay(RoundedRectangle(cornerRadius: 6.0, style: .continuous).strokeBorder(theme.colors.borderHairline, lineWidth: 0.8))
            }
            .buttonStyle(.plain)
        }
    }

    private var analemmaToggleGroup: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("ANALEMMA HARMONIC COMPONENTS")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 135.0), spacing: theme.layout.spacingXS)],
                spacing: theme.layout.spacingXS
            ) {
                layerChipButton(
                    title: "Obliquity Dec",
                    isOn: viewModel.analemmaIncludeObliquityInDeclination,
                    systemImage: "arrow.up.and.down"
                ) {
                    viewModel.toggleAnalemmaObliquityInDeclination()
                }
                layerChipButton(
                    title: "Obliquity EoT",
                    isOn: viewModel.analemmaIncludeObliquityInEoT,
                    systemImage: "waveform.path.ecg"
                ) {
                    viewModel.toggleAnalemmaObliquityInEoT()
                }
                layerChipButton(
                    title: "Eccentricity EoT",
                    isOn: viewModel.analemmaIncludeEccentricityInEoT,
                    systemImage: "oval"
                ) {
                    viewModel.toggleAnalemmaEccentricityInEoT()
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: false)
    }

    private var cardinalSeasonButtons: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 115.0), spacing: theme.layout.spacingXS)],
            spacing: theme.layout.spacingXS
        ) {
            ForEach(CardinalSeasonEventKind.allCases, id: \.self) { kind in
                Button {
                    viewModel.jumpToCardinalSeason(kind)
                } label: {
                    Text(kind.displayTitle)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary, clampDynamicType: true)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                        .background(RoundedRectangle(cornerRadius: 6.0, style: .continuous).fill(theme.colors.surfacePrimary))
                        .overlay(RoundedRectangle(cornerRadius: 6.0, style: .continuous).strokeBorder(theme.colors.borderHairline, lineWidth: 0.8))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 模式 3：日月食影锥与 360° 潮汐力场检视器

    private var eclipseTidesInspector: some View {
        let sepBinding = Binding<Double>(
            get: { viewModel.eclipseCenterSeparationDeg },
            set: { viewModel.setEclipseCenterSeparation($0) }
        )
        let distBinding = Binding<Double>(
            get: { viewModel.eclipseMoonDistanceKm },
            set: { viewModel.setEclipseMoonDistance($0) }
        )
        let inclBinding = Binding<Double>(
            get: { viewModel.rig.lunarOrbitInclinationDeg },
            set: { viewModel.setLunarInclination($0) }
        )
        let phaseBinding = Binding<Double>(
            get: { viewModel.tidalPhaseAngleDeg },
            set: { viewModel.setTidalPhaseAngle($0) }
        )
        let leadBinding = Binding<Double>(
            get: { viewModel.tidalBulgeLeadAngleDeg },
            set: { viewModel.setTidalBulgeLeadAngle($0) }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    parametricRigToggleChip
                    tidalPolarityToggleChip
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    parametricRigToggleChip
                    tidalPolarityToggleChip
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    alignNodeToSunChip
                    autoLunarNodeChip
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    alignNodeToSunChip
                    autoLunarNodeChip
                }
            }

            DeltaVThrottleSlider(
                title: "Eclipse Center Separation σ",
                value: sepBinding,
                range: 0.0...5.5,
                step: 0.05,
                unitSymbol: "°",
                negativePoleLabel: "Central 0.0°",
                positivePoleLabel: "5.5° Miss",
                detentValue: 0.04,
                decimalPlaces: 2,
                showPlusSignForPositive: false
            )

            DeltaVThrottleSlider(
                title: "Moon Geocentric Distance",
                value: distBinding,
                range: 356_400.0...406_700.0,
                step: 1_000.0,
                unitSymbol: "km",
                negativePoleLabel: "Perigee",
                positivePoleLabel: "Apogee",
                detentValue: LunarTidalConstants.meanMoonDistanceKm,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )

            OrbitalDialControl(
                title: "Lunar Orbit Tilt i",
                subtitle: "Nominal 5.145° creates ~173d eclipse seasons",
                value: inclBinding,
                range: 0.0...45.0,
                step: 0.5,
                fineStep: 0.1,
                wrapsAround: false,
                unitSymbol: "°",
                decimalPlaces: 2,
                diameter: 150.0,
                accentColor: theme.colors.accentCyan
            )

            OrbitalDialControl(
                title: "Moon-Sun Tidal Angle",
                subtitle: "0°/180° Spring Superposition · 90° Neap",
                value: phaseBinding,
                range: 0.0...180.0,
                step: 5.0,
                fineStep: 1.0,
                wrapsAround: false,
                unitSymbol: "°",
                decimalPlaces: 0,
                diameter: 150.0,
                accentColor: theme.colors.accentGold
            )

            DeltaVThrottleSlider(
                title: "Tidal Friction Lead Angle",
                value: leadBinding,
                range: 0.0...15.0,
                step: 0.1,
                unitSymbol: "°",
                negativePoleLabel: "0° Frictionless",
                positivePoleLabel: "15° Torque",
                detentValue: 2.1,
                decimalPlaces: 1,
                showPlusSignForPositive: false
            )

            TelemetryGridSection(
                title: "ECLIPSE & TIDAL TELEMETRY",
                items: [
                    TelemetryItem(label: "ALIGNMENT", value: viewModel.eclipseSnapshot.classification.displayTitle, tone: .gold),
                    TelemetryItem(label: "ECLIPSE MAGNITUDE", value: String(format: "%.3f", viewModel.eclipseSnapshot.eclipseMagnitude), tone: .cyan),
                    TelemetryItem(label: "TOTALITY / CENTRAL", value: String(format: "%.1f", viewModel.eclipseDiagramMetrics.contactDurations.primaryStageDurationMinutes), unit: "min", tone: .emerald),
                    TelemetryItem(label: "TIDAL RANGE", value: String(format: "%.2f", viewModel.tidalSummary.peakTidalRangeMeters), unit: "m", tone: .gold),
                    TelemetryItem(label: "LUNAR RECESSION", value: String(format: "+%.2f", viewModel.tidalLockingAnalysis.lunarRecessionCentimetersPerYear), unit: "cm/yr", tone: .violet)
                ],
                badgeText: viewModel.tidalSummary.regimeLabel
            )
        }
    }

    // MARK: - 模式 4：行星视逆行与故障排障检视器

    private var retrogradeMotionInspector: some View {
        let speedBinding = Binding<Double>(
            get: { viewModel.retrogradeEarthSpeedScale },
            set: { viewModel.setRetrogradeEarthSpeedScale($0) }
        )
        let model = viewModel.selectedRetrogradePlanetModel
        let loopCount = viewModel.retrogradeTrail?.retrogradeLoops.count ?? 0
        let firstLoop = viewModel.retrogradeTrail?.retrogradeLoops.first

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            DeltaVThrottleSlider(
                title: "Earth Orbital Speed Scale",
                value: speedBinding,
                range: 0.15...1.80,
                step: 0.05,
                unitSymbol: "x",
                negativePoleLabel: "0.15x Slow",
                positivePoleLabel: "1.80x Fast",
                detentValue: 1.0,
                decimalPlaces: 2,
                showPlusSignForPositive: false
            )

            if let model {
                TelemetryGridSection(
                    title: "\(model.name.uppercased()) KEPLER ELEMENTS & LOOPS",
                    items: [
                        TelemetryItem(label: "SEMI-MAJOR AXIS", value: String(format: "%.3f", model.semiMajorAxisAU), unit: "AU", tone: .cyan),
                        TelemetryItem(label: "SIDEREAL PERIOD", value: String(format: "%.1f", model.siderealPeriodDays), unit: "d", tone: .neutral),
                        TelemetryItem(label: "SYNODIC PERIOD", value: model.synodicPeriodDays.map { String(format: "%.1f", $0) } ?? "--", unit: "d", tone: .gold),
                        TelemetryItem(label: "RETROGRADE LOOPS", value: "\(loopCount)", tone: loopCount == 0 ? .coral : .emerald),
                        TelemetryItem(
                            label: "SWEEP / SPAN",
                            value: firstLoop.map { String(format: "%.1f° / %.0fd", $0.retrogradeSweepDeg, $0.retrogradeDurationDays) } ?? "No Overtake",
                            tone: .violet
                        )
                    ],
                    badgeText: model.id.uppercased()
                )
            }

            Button {
                viewModel.retrogradeLens = .faultAutopsy
            } label: {
                HStack(spacing: 6.0) {
                    Image(systemName: "wrench.and.screwdriver.fill")
                    Text("Switch to 10-Scenario Fault Autopsy Deck")
                }
                .apsisTextStyle(.controlLabel, color: theme.colors.accentGoldReadable)
                .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                .background(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous).fill(theme.colors.surfaceElevated))
                .overlay(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous).strokeBorder(theme.colors.accentGold.opacity(0.65), lineWidth: 1.0))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.retrograde.switchToFaultAutopsy")
        }
    }

    // MARK: - 共用微型开关按钮

    private var parametricRigToggleChip: some View {
        layerChipButton(
            title: viewModel.eclipseUseParametricControls ? "Parametric Rig" : "Live Ephemeris",
            isOn: viewModel.eclipseUseParametricControls,
            systemImage: "slider.horizontal.3"
        ) {
            viewModel.setEclipseUseParametric(!viewModel.eclipseUseParametricControls)
        }
    }

    private var tidalPolarityToggleChip: some View {
        layerChipButton(
            title: viewModel.tidalFarSidePolarity >= 0.0 ? "Dual Bulge (+1)" : "Single Fault (-1)",
            isOn: viewModel.tidalFarSidePolarity >= 0.0,
            systemImage: "arrow.left.and.right.circle"
        ) {
            viewModel.setTidalFarSidePolarity(viewModel.tidalFarSidePolarity >= 0.0 ? -1.0 : 1.0)
        }
    }

    private var alignNodeToSunChip: some View {
        layerChipButton(
            title: "Align Node to Moon",
            isOn: viewModel.lunarAscendingNodeOverrideDeg != nil,
            systemImage: "circle.dotted.and.circle"
        ) {
            viewModel.setLunarAscendingNodeOverride(viewModel.lunarOrbit.lunarEclipticLongitudeDeg)
        }
    }

    private var autoLunarNodeChip: some View {
        layerChipButton(
            title: "Auto Nodes",
            isOn: viewModel.lunarAscendingNodeOverrideDeg == nil,
            systemImage: "moon.circle"
        ) {
            viewModel.setLunarAscendingNodeOverride(nil)
        }
    }

    private func layerChipButton(
        title: String,
        isOn: Bool,
        systemImage: String,
        action: @escaping @MainActor () -> Void
    ) -> some View {
        Button {
            action()
        } label: {
            HStack(spacing: 5.0) {
                Image(systemName: systemImage)
                    .font(.system(size: 11.0))
                Text(title)
                    .lineLimit(1)
            }
            .apsisTextStyle(.captionMeta, color: isOn ? theme.colors.inkPrimary : theme.colors.inkSecondary)
            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
            .padding(.horizontal, 8.0)
            .background(
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(isOn ? theme.colors.accentCyan.opacity(theme.isDark ? 0.16 : 0.10) : theme.colors.surfacePrimary)
            )
            .overlay(
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(isOn ? theme.colors.accentCyan : theme.colors.borderHairline, lineWidth: isOn ? 1.2 : 0.8)
            )
        }
        .buttonStyle(.plain)
    }

    private func shortProjectionTitle(_ projection: SkyProjectionKind) -> String {
        switch projection {
        case .stereographic: return "Stereo"
        case .orthographic: return "Ortho"
        case .equirectangular: return "Equirect"
        }
    }
}
