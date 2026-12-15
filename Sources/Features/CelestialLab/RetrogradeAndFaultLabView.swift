import Foundation
import SwiftUI

/// 【职责说明】：承载行星视逆行实验室（日心双轨超车与地心黄道 S 形环投影，不依赖本轮假说）以及覆盖全部 10 套 `CelestialFaultPresets` 场景的天球故障验尸台与弹窗视图。
/// 【设计模式】：双子视图复合容器（Retrograde S-Loop + Fault Autopsy Workbench）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，严格经由 `CelestialLabViewModel` 与 `CelestialFaultLessonBridge` 解耦费曼微课跳转。
public struct RetrogradeAndFaultLabView: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: CelestialLabViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：初始化行星视逆行与天球故障验尸工作区视图。
    /// 【边界条件】：依赖注入非空。
    /// 【副作用说明】：无。
    public init(
        viewModel: CelestialLabViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染视逆行与故障验尸切换横幅、双轨日心几何与地心黄道投影画布或十套故障场景验证台。
    ///
    /// - 【业务意图】：用直接射线投影破除地心说本轮误解，并允许用户一键注入、诊断并恢复任意天球故障。
    /// - 【边界条件】：所有界面文字为地道英文，零 `Date()` 调用。
    /// - 【副作用说明】：无。
    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: theme.layout.spacingMD) {
                headerBar

                switch viewModel.retrogradeLens {
                case .heliocentricSloop:
                    heliocentricRetrogradeSection
                case .faultAutopsy:
                    CelestialFaultAutopsyDeckView(
                        viewModel: viewModel,
                        onOpenFeynmanLesson: onOpenFeynmanLesson
                    )
                }
            }
            .padding(.horizontal, theme.layout.spacingMD)
            .padding(.vertical, theme.layout.spacingSM)
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - 顶部透镜选择栏

    private var headerBar: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingSM) {
                PrecisionSegmentedControl(
                    options: RetrogradeLabLens.segmentedOptions,
                    selection: $viewModel.retrogradeLens,
                    accentTone: viewModel.activeFaultScenarioID != nil ? .coral : .cyan,
                    accessibilityTitle: "Retrograde and Fault Lens"
                )
                Spacer(minLength: 8.0)
                faultStatusBadge
            }

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                PrecisionSegmentedControl(
                    options: RetrogradeLabLens.segmentedOptions,
                    selection: $viewModel.retrogradeLens,
                    accentTone: viewModel.activeFaultScenarioID != nil ? .coral : .cyan,
                    accessibilityTitle: "Retrograde and Fault Lens"
                )
                faultStatusBadge
            }
        }
    }

    private var faultStatusBadge: some View {
        Group {
            if let scenario = viewModel.activeFaultScenario {
                TelemetryReadoutBadge(
                    label: "FAULT",
                    value: scenario.id,
                    tone: .coral,
                    systemImage: "exclamationmark.triangle.fill"
                )
            } else {
                TelemetryReadoutBadge(
                    label: "SYSTEM",
                    value: "Nominal Physics",
                    tone: .emerald,
                    systemImage: "checkmark.seal.fill"
                )
            }
        }
    }

    // MARK: - 透镜 1：日心双轨超车与地心黄道 S 形环投影

    private var heliocentricRetrogradeSection: some View {
        let trail = viewModel.retrogradeTrail
        let currentSample = activeRetrogradeSample(in: trail)

        return VStack(spacing: theme.layout.spacingMD) {
            planetSelectorStrip

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: theme.layout.spacingMD) {
                    heliocentricOrbitCard(trail: trail, sample: currentSample)
                        .frame(maxWidth: .infinity)
                    geocentricZodiacLoopCard(trail: trail, sample: currentSample)
                        .frame(maxWidth: .infinity)
                }

                VStack(spacing: theme.layout.spacingMD) {
                    heliocentricOrbitCard(trail: trail, sample: currentSample)
                    geocentricZodiacLoopCard(trail: trail, sample: currentSample)
                }
            }

            playbackScrubberCard(trail: trail, sample: currentSample)

            loopSummarySection(trail: trail, sample: currentSample)
        }
    }

    private var planetSelectorStrip: some View {
        let planets = viewModel.retrogradeCandidatePlanets
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: theme.layout.spacingXS) {
                ForEach(planets) { planet in
                    let isSelected = viewModel.retrogradePlanetID == planet.id
                    let dotColor = Color(apsisHex: planet.accentHexColor)

                    Button {
                        viewModel.selectRetrogradePlanet(planet.id)
                    } label: {
                        HStack(spacing: 6.0) {
                            Circle().fill(dotColor).frame(width: 8.0, height: 8.0)
                            Text(planet.name)
                                .apsisTextStyle(.controlLabel, color: isSelected ? theme.colors.inkPrimary : theme.colors.inkSecondary)
                            Text(String(format: "%.2f AU", planet.semiMajorAxisAU))
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                        }
                        .apsisLabPillChipChrome(theme: theme, isHighlighted: isSelected, accentColor: dotColor)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("apsis.retrograde.planet.\(planet.id)")
                }
            }
            .padding(.vertical, 2.0)
        }
    }

    private func heliocentricOrbitCard(
        trail: RetrogradeTrailResult?,
        sample: RetrogradeTrailSample?
    ) -> some View {
        let earthRateText = String(format: "EARTH RATE %.2fx", viewModel.retrogradeEarthSpeedScale)
        let earthRateColor = abs(viewModel.retrogradeEarthSpeedScale - 1.0) > 0.08
            ? theme.colors.semanticCoralReadable
            : theme.colors.accentCyanReadable

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    Text("HELIOCENTRIC OVERTAKING & LINE-OF-SIGHT PROJECTION")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 4.0)
                    Text(earthRateText)
                        .apsisTextStyle(.captionMeta, color: earthRateColor)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }

                VStack(alignment: .leading, spacing: 2.0) {
                    Text("HELIOCENTRIC OVERTAKING & LINE-OF-SIGHT PROJECTION")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(earthRateText)
                        .apsisTextStyle(.captionMeta, color: earthRateColor)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }

            Canvas { context, size in
                drawHeliocentricOvertake(in: &context, size: size, trail: trail, currentSample: sample)
            }
            .apsisLabCanvasViewport(height: 250.0, theme: theme)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func geocentricZodiacLoopCard(
        trail: RetrogradeTrailResult?,
        sample: RetrogradeTrailSample?
    ) -> some View {
        let isRetro = sample?.isRetrograde ?? false
        let statusText = isRetro ? "RETROGRADE (dλ/dt < 0)" : "PROGRADE (dλ/dt > 0)"
        let statusColor = isRetro ? theme.colors.semanticCoralReadable : theme.colors.accentCyanReadable

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    Text("APPARENT ZODIAC PATH (NO EPICYCLES NEEDED)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 4.0)
                    Text(statusText)
                        .apsisTextStyle(.badgeCounter, color: statusColor, clampDynamicType: true)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }

                VStack(alignment: .leading, spacing: 2.0) {
                    Text("APPARENT ZODIAC PATH (NO EPICYCLES NEEDED)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(statusText)
                        .apsisTextStyle(.badgeCounter, color: statusColor, clampDynamicType: true)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }

            Canvas { context, size in
                drawGeocentricZodiacLoop(in: &context, size: size, trail: trail, currentSample: sample)
            }
            .apsisLabCanvasViewport(
                height: 250.0,
                theme: theme,
                borderColor: isRetro ? theme.colors.semanticCoral.opacity(0.65) : nil,
                borderWidth: isRetro ? 1.2 : 0.8
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func playbackScrubberCard(
        trail: RetrogradeTrailResult?,
        sample: RetrogradeTrailSample?
    ) -> some View {
        let maxSpan = max(30.0, trail?.spanDays ?? 780.0)
        return VStack(spacing: theme.layout.spacingXS) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingSM) {
                    retrogradePlaybackActionButtons
                    Spacer(minLength: 4.0)
                    retrogradeSampleDistanceText(sample: sample)
                }

                VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                    retrogradePlaybackActionButtons
                    retrogradeSampleDistanceText(sample: sample)
                }
            }

            DeltaVThrottleSlider(
                title: "Synodic Window Scrubber",
                value: $viewModel.retrogradeDayOffset,
                range: 0.0...maxSpan,
                step: 1.0,
                unitSymbol: "d",
                negativePoleLabel: "Start Day",
                positivePoleLabel: String(format: "+%.0fd", maxSpan),
                detentValue: nil,
                decimalPlaces: 0,
                showPlusSignForPositive: true
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: false)
    }

    private var retrogradePlaybackActionButtons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingSM) {
                retrogradeTogglePlayButton
                retrogradeCenterLoopButton
            }

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                retrogradeTogglePlayButton
                retrogradeCenterLoopButton
            }
        }
    }

    private var retrogradeTogglePlayButton: some View {
        Button {
            viewModel.toggleRetrogradePlayback()
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: viewModel.isPlayingRetrograde ? "pause.fill" : "play.fill")
                Text(viewModel.isPlayingRetrograde ? "Pause Overtake" : "Animate Overtake")
            }
            .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
            .padding(.horizontal, 12.0)
            .padding(.vertical, 7.0)
            .background(Capsule(style: .continuous).fill(theme.colors.surfaceElevated))
            .overlay(Capsule(style: .continuous).strokeBorder(theme.colors.accentCyan.opacity(0.65), lineWidth: 1.0))
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.retrograde.togglePlay")
    }

    private var retrogradeCenterLoopButton: some View {
        Button {
            viewModel.jumpToFirstRetrogradeLoop()
        } label: {
            HStack(spacing: 5.0) {
                Image(systemName: "scope")
                Text("Center Loop")
            }
            .apsisTextStyle(.controlLabel, color: theme.colors.accentGoldReadable)
            .padding(.horizontal, 12.0)
            .padding(.vertical, 7.0)
            .background(Capsule(style: .continuous).fill(theme.colors.surfacePrimary))
            .overlay(Capsule(style: .continuous).strokeBorder(theme.colors.accentGold.opacity(0.6), lineWidth: 1.0))
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.retrograde.jumpLoop")
    }

    @ViewBuilder
    private func retrogradeSampleDistanceText(sample: RetrogradeTrailSample?) -> some View {
        if let sample {
            Text(String(format: "Day +%.0f  ·  Δ %.3f AU", sample.dayOffset, sample.geocentricDistanceAU))
                .apsisTextStyle(.telemetryValue, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func loopSummarySection(
        trail: RetrogradeTrailResult?,
        sample: RetrogradeTrailSample?
    ) -> some View {
        let firstLoop = trail?.retrogradeLoops.first
        let loopCount = trail?.retrogradeLoops.count ?? 0
        let rate = sample?.longitudinalRateDegPerDay ?? 0.0
        let elong = sample?.solarElongationDeg ?? 0.0

        return LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 150.0), spacing: theme.layout.spacingSM)],
            spacing: theme.layout.spacingSM
        ) {
            TelemetryReadoutBadge(label: "LOOPS DETECTED", value: "\(loopCount)", tone: loopCount == 0 ? .coral : .emerald)
            TelemetryReadoutBadge(label: "dλ/dt RATE", value: String(format: "%+.3f", rate), unit: "°/d", tone: rate < 0.0 ? .coral : .cyan)
            TelemetryReadoutBadge(label: "RETRO SPAN", value: firstLoop.map { String(format: "%.1f", $0.retrogradeDurationDays) } ?? "0.0", unit: "d", tone: .gold)
            TelemetryReadoutBadge(label: "LOOP SWEEP", value: firstLoop.map { String(format: "%.1f°", $0.retrogradeSweepDeg) } ?? "0.0°", tone: .violet)
            TelemetryReadoutBadge(label: "SOLAR ELONG", value: String(format: "%.1f°", elong), tone: .neutral)
        }
    }

    // MARK: - Canvas 绘图 1：日心双轨与地心-行星延长射线至黄道环

    private func drawHeliocentricOvertake(
        in context: inout GraphicsContext,
        size: CGSize,
        trail: RetrogradeTrailResult?,
        currentSample: RetrogradeTrailSample?
    ) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.50)
        let skyRingR = min(size.width, size.height) * 0.37
        let planetModel = viewModel.selectedRetrogradePlanetModel
        let planetColor = Color(apsisHex: planetModel?.accentHexColor ?? "#F76E6E")

        // 外围远方恒星黄道带圈与十二星座基准黄经刻度
        let skyRingRect = CGRect(
            x: center.x - skyRingR,
            y: center.y - skyRingR,
            width: skyRingR * 2.0,
            height: skyRingR * 2.0
        )
        context.stroke(
            Path(ellipseIn: skyRingRect),
            with: .color(theme.colors.borderHairline),
            style: StrokeStyle(lineWidth: 1.1, dash: [4.0, 4.0])
        )
        let zodiacLabels = ["0° Ari", "90° Cnc", "180° Lib", "270° Cap"]
        for idx in 0..<4 {
            let deg = Double(idx * 90)
            let rad = AngleHelper.degreesToRadians(deg)
            let rawX = center.x + CGFloat(cos(rad)) * (skyRingR + 14.0)
            let rawY = center.y - CGFloat(sin(rad)) * (skyRingR + 13.0)
            let p = CGPoint(
                x: min(max(rawX, 24.0), size.width - 24.0),
                y: min(max(rawY, 12.0), size.height - 12.0)
            )
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context,
                text: zodiacLabels[idx],
                at: p,
                color: theme.colors.inkMuted,
                fontSize: 8.5,
                design: .monospaced
            )
        }

        // 计算对数平滑 AU->画布半径映射，确保水星(0.39 AU)与土星(9.58 AU)均清晰区分且不挤出星环
        let maxAU = max(1.6, planetModel?.semiMajorAxisAU ?? 1.52)
        let innerOrbitLimit = skyRingR * 0.72
        func mapHelio(_ posAU: Vector3D) -> CGPoint {
            let rAU = hypot(posAU.x, posAU.y)
            let angle = atan2(posAU.y, posAU.x)
            let normalizedR = log(1.0 + rAU * 1.4) / log(1.0 + maxAU * 1.4)
            let pxR = CGFloat(normalizedR) * innerOrbitLimit
            return CGPoint(
                x: center.x + CGFloat(cos(angle)) * pxR,
                y: center.y - CGFloat(sin(angle)) * pxR
            )
        }

        // 绘制地球和目标行星实际采样轨迹
        if let samples = trail?.samples, samples.count > 2 {
            var earthPath = Path()
            var targetPath = Path()
            for (idx, s) in samples.enumerated() {
                let ep = mapHelio(s.earthHeliocentricAU)
                let pp = mapHelio(s.planetHeliocentricAU)
                if idx == 0 { earthPath.move(to: ep); targetPath.move(to: pp) } else { earthPath.addLine(to: ep); targetPath.addLine(to: pp) }
            }
            context.stroke(earthPath, with: .color(theme.colors.accentCyan.opacity(0.45)), lineWidth: 1.2)
            context.stroke(targetPath, with: .color(planetColor.opacity(0.55)), lineWidth: 1.4)
        }

        // 中心太阳发光核
        let sunRect = CGRect(x: center.x - 8.5, y: center.y - 8.5, width: 17.0, height: 17.0)
        context.fill(Path(ellipseIn: sunRect), with: .color(theme.colors.accentGold))

        guard let sample = currentSample else { return }
        let earthPt = mapHelio(sample.earthHeliocentricAU)
        let targetPt = mapHelio(sample.planetHeliocentricAU)

        // 计算从地球经目标行星延长至外围恒星天球圈的交点（精确射线与圆周交点求解）
        let dx = Double(targetPt.x - earthPt.x)
        let dy = Double(targetPt.y - earthPt.y)
        let ox = Double(earthPt.x - center.x)
        let oy = Double(earthPt.y - center.y)
        let a = dx * dx + dy * dy
        let b = 2.0 * (ox * dx + oy * dy)
        let c = ox * ox + oy * oy - Double(skyRingR * skyRingR)
        let disc = max(0.0, b * b - 4.0 * a * c)
        let tHit = a > 1e-6 ? (-b + sqrt(disc)) / (2.0 * a) : 1.0
        let skyHitPt = CGPoint(
            x: earthPt.x + CGFloat(dx * max(1.0, tHit)),
            y: earthPt.y + CGFloat(dy * max(1.0, tHit))
        )

        let rayColor = sample.isRetrograde ? theme.colors.semanticCoral : theme.colors.semanticEmerald
        CelestialCanvasDrawingUtilities.drawVectorArrow(
            in: &context,
            from: earthPt,
            to: skyHitPt,
            color: rayColor,
            lineWidth: 1.6,
            dashed: true
        )

        // 天球环上投射出的表观行星像点
        let hitRect = CGRect(x: skyHitPt.x - 5.0, y: skyHitPt.y - 5.0, width: 10.0, height: 10.0)
        context.fill(Path(ellipseIn: hitRect), with: .color(rayColor))

        // 绘制地球和目标行星位置点
        context.fill(
            Path(ellipseIn: CGRect(x: earthPt.x - 5.5, y: earthPt.y - 5.5, width: 11.0, height: 11.0)),
            with: .color(theme.colors.accentCyan)
        )
        context.fill(
            Path(ellipseIn: CGRect(x: targetPt.x - 6.0, y: targetPt.y - 6.0, width: 12.0, height: 12.0)),
            with: .color(planetColor)
        )
        CelestialCanvasDrawingUtilities.drawPillCaption(in: &context, text: "EARTH", at: CGPoint(x: earthPt.x, y: earthPt.y - 14.0), theme: theme, textColor: theme.colors.accentCyanReadable, fontSize: 8.0, isMonospaced: true)
        CelestialCanvasDrawingUtilities.drawPillCaption(in: &context, text: (planetModel?.name ?? "TARGET").uppercased(), at: CGPoint(x: targetPt.x, y: targetPt.y + 15.0), theme: theme, textColor: readablePlanetPillTextColor(for: planetModel, rawColor: planetColor), fontSize: 8.0, isMonospaced: true)
    }

    private func readablePlanetPillTextColor(for planetModel: PlanetaryOrbitalElementsModel?, rawColor: Color) -> Color {
        guard !theme.isDark else { return rawColor }
        switch planetModel?.id {
        case "mars":
            return theme.colors.semanticCoralReadable
        case "venus", "saturn", "jupiter":
            return theme.colors.accentGoldReadable
        case "mercury":
            return theme.colors.inkPrimary
        default:
            return theme.colors.accentCyanReadable
        }
    }

    // MARK: - Canvas 绘图 2：地心黄道 S 形视逆行环路径

    private func drawGeocentricZodiacLoop(
        in context: inout GraphicsContext,
        size: CGSize,
        trail: RetrogradeTrailResult?,
        currentSample: RetrogradeTrailSample?
    ) {
        let plotRect = CGRect(
            x: 36.0,
            y: 20.0,
            width: max(40.0, size.width - 52.0),
            height: max(40.0, size.height - 48.0)
        )

        guard let samples = trail?.samples, samples.count >= 4 else {
            CelestialCanvasDrawingUtilities.drawChartCoordinateGrid(
                in: &context,
                plotRect: plotRect,
                horizontalDivisions: 4,
                verticalDivisions: 6,
                theme: theme
            )
            return
        }

        // 若窗口跨越过广（如木星/土星或Mars 780d），聚焦第一逆行环前后或全窗展开
        let minLon = samples.map(\.unwrappedLongitudeDeg).min() ?? 0.0
        let maxLon = max(minLon + 10.0, samples.map(\.unwrappedLongitudeDeg).max() ?? 360.0)
        let minLatRaw = samples.map(\.geocentricLatitudeDeg).min() ?? -4.0
        let maxLatRaw = samples.map(\.geocentricLatitudeDeg).max() ?? 4.0
        let latPad = max(1.2, (maxLatRaw - minLatRaw) * 0.28)
        let minLat = minLatRaw - latPad
        let maxLat = maxLatRaw + latPad

        func mapZodiac(_ lon: Double, _ lat: Double) -> CGPoint {
            let tx = CGFloat((lon - minLon) / max(1e-6, maxLon - minLon))
            let ty = CGFloat((lat - minLat) / max(1e-6, maxLat - minLat))
            return CGPoint(
                x: plotRect.minX + tx * plotRect.width,
                y: plotRect.maxY - ty * plotRect.height
            )
        }

        let zeroLatY = mapZodiac(minLon, 0.0).y
        CelestialCanvasDrawingUtilities.drawChartCoordinateGrid(
            in: &context,
            plotRect: plotRect,
            horizontalDivisions: 4,
            verticalDivisions: 6,
            theme: theme,
            zeroLineY: zeroLatY
        )

        // 分段绘制轨迹：顺行采用青色，逆行倒退段高亮珊瑚红加粗描边
        for idx in 1..<samples.count {
            let prev = samples[idx - 1]
            let curr = samples[idx]
            var seg = Path()
            seg.move(to: mapZodiac(prev.unwrappedLongitudeDeg, prev.geocentricLatitudeDeg))
            seg.addLine(to: mapZodiac(curr.unwrappedLongitudeDeg, curr.geocentricLatitudeDeg))
            let isRetro = curr.isRetrograde || prev.isRetrograde
            context.stroke(
                seg,
                with: .color(isRetro ? theme.colors.semanticCoral : theme.colors.accentCyan),
                lineWidth: isRetro ? 2.6 : 1.7
            )
        }

        // 标注检测到的第一个逆行环 S1 / MID / S2 留点标签
        if let firstLoop = trail?.retrogradeLoops.first {
            let markers: [(String, Double, Color)] = [
                ("S1", firstLoop.firstStationaryJulianDate, theme.colors.accentGoldReadable),
                ("OPP", firstLoop.midpointJulianDate, theme.colors.semanticCoralReadable),
                ("S2", firstLoop.secondStationaryJulianDate, theme.colors.accentGoldReadable)
            ]
            for (tag, jd, col) in markers {
                if let nearest = samples.min(by: { abs($0.julianDate - jd) < abs($1.julianDate - jd) }) {
                    let pt = mapZodiac(nearest.unwrappedLongitudeDeg, nearest.geocentricLatitudeDeg)
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - 3.5, y: pt.y - 3.5, width: 7.0, height: 7.0)),
                        with: .color(col)
                    )
                    CelestialCanvasDrawingUtilities.drawCrispText(
                        in: &context,
                        text: tag,
                        at: CGPoint(x: pt.x, y: max(plotRect.minY + 10.0, pt.y - 12.0)),
                        color: col,
                        fontSize: 8.5,
                        weight: .bold,
                        design: .monospaced
                    )
                }
            }
        }

        // 当前时间游标上的行星光点
        if let sample = currentSample {
            let pt = mapZodiac(sample.unwrappedLongitudeDeg, sample.geocentricLatitudeDeg)
            CelestialCanvasDrawingUtilities.drawStarBody(
                in: &context,
                center: pt,
                coreRadius: 4.5,
                starColor: sample.isRetrograde ? theme.colors.semanticCoral : theme.colors.accentGold,
                theme: theme,
                drawsHalo: true,
                drawsSpikes: true,
                isSelected: true
            )
        }

        CelestialCanvasDrawingUtilities.drawCrispText(
            in: &context,
            text: "Ecliptic Longitude λ (Eastward →)",
            at: CGPoint(x: plotRect.midX, y: size.height - 10.0),
            color: theme.colors.inkMuted,
            fontSize: 9.0
        )
        CelestialCanvasDrawingUtilities.drawCrispText(
            in: &context,
            text: "β°",
            at: CGPoint(x: 16.0, y: plotRect.minY + 8.0),
            color: theme.colors.inkMuted,
            fontSize: 9.0,
            design: .monospaced
        )
    }

    private func activeRetrogradeSample(in trail: RetrogradeTrailResult?) -> RetrogradeTrailSample? {
        guard let samples = trail?.samples, !samples.isEmpty else { return nil }
        return samples.min(by: { abs($0.dayOffset - viewModel.retrogradeDayOffset) < abs($1.dayOffset - viewModel.retrogradeDayOffset) })
    }
}

// MARK: - 10 大天球物理故障验尸台组件（供内置标签页与全局 Sheet 弹窗共享复用）

/// 【职责说明】：渲染并交互验证全部 10 套 `CelestialFaultPresets` 天球异常现象，支持故障注入、反常遥测定量比对、参数修复校验与一键跳入对应费曼微课。
/// 【设计模式】：共享验尸面板组件（Reusable Fault Autopsy Deck）。
/// 【设计原则】：遵循单一职责原则(SRP)与 DRY 原则，同时驱动嵌入式工作台子视图及顶部工具栏弹窗 Sheet。
public struct CelestialFaultAutopsyDeckView: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: CelestialLabViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：构造共享天球故障验尸台面板。
    /// 【边界条件】：覆盖 `CelestialFaultPresets.allScenarios` 全量 10 套预设。
    /// 【副作用说明】：无。
    public init(
        viewModel: CelestialLabViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染故障情景列表卡片、活跃异常反常遥测比对框、修复输入验证控件与一键费曼跳转条。
    ///
    /// - 【业务意图】：提供结构化的物理逆向破案体验，用反例理解倾斜角、潮汐对称、恒星日与大气折射。
    /// - 【边界条件】：所有界面文字为纯英文；包含明确修复输入控件。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            faultScenarioGrid

            if let scenario = viewModel.activeFaultScenario {
                activeAutopsyInspectionCard(scenario: scenario)
            } else {
                nominalStandbyBanner
            }
        }
    }

    private var faultScenarioGrid: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text("10 CELESTIAL FAULT AUTOPSY SCENARIOS")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    Spacer()
                    if viewModel.activeFaultScenarioID != nil {
                        clearFaultActionButton
                    }
                }

                VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                    Text("10 CELESTIAL FAULT AUTOPSY SCENARIOS")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    if viewModel.activeFaultScenarioID != nil {
                        clearFaultActionButton
                    }
                }
            }

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 220.0), spacing: theme.layout.spacingSM)],
                spacing: theme.layout.spacingSM
            ) {
                ForEach(viewModel.availableFaultScenarios) { scenario in
                    let isActive = viewModel.activeFaultScenarioID == scenario.id
                    Button {
                        viewModel.injectFaultScenario(id: scenario.id, autoSwitchLabMode: false)
                    } label: {
                        VStack(alignment: .leading, spacing: 5.0) {
                            HStack {
                                Text(scenario.id)
                                    .apsisTextStyle(.badgeCounter, color: isActive ? theme.colors.semanticCoralReadable : theme.colors.accentGoldReadable, clampDynamicType: true)
                                Spacer()
                                Text(CelestialFaultLessonBridge.linkedLessonID(forFaultID: scenario.id))
                                    .apsisTextStyle(.captionMeta, color: theme.colors.accentCyanReadable)
                            }
                            Text(scenario.title)
                                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                                .lineLimit(1)
                            Text(scenario.symptomSummary)
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(11.0)
                        .background(
                            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                .fill(isActive ? theme.colors.semanticCoral.opacity(theme.isDark ? 0.14 : 0.08) : theme.colors.surfacePrimary)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                .strokeBorder(isActive ? theme.colors.semanticCoral : theme.colors.borderHairline, lineWidth: isActive ? 1.5 : 0.85)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("apsis.fault.card.\(scenario.id)")
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private var clearFaultActionButton: some View {
        Button {
            viewModel.clearInjectedFault()
        } label: {
            Text("Clear Fault")
                .apsisTextStyle(.badgeCounter, color: theme.colors.semanticEmeraldReadable, clampDynamicType: true)
                .padding(.horizontal, 10.0)
                .padding(.vertical, 4.0)
                .background(Capsule(style: .continuous).fill(theme.colors.surfacePrimary))
                .overlay(Capsule(style: .continuous).strokeBorder(theme.colors.semanticEmerald.opacity(0.6), lineWidth: 1.0))
                .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.fault.clear")
    }

    private var nominalStandbyBanner: some View {
        HStack(spacing: theme.layout.spacingSM) {
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 20.0))
                .foregroundStyle(theme.colors.semanticEmeraldReadable)
            VStack(alignment: .leading, spacing: 3.0) {
                Text("Observatory Running on Nominal Constants")
                    .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                Text("Select any scenario above (CEL-FAULT-01 through CEL-FAULT-10) to corrupt the physics engine, observe real-time sky distortions, and diagnose the root parameter.")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: false)
    }

    private func activeAutopsyInspectionCard(scenario: CelestialFaultScenario) -> some View {
        let linkedLesson = CelestialFaultLessonBridge.linkedLessonID(forFaultID: scenario.id)
        let preferredLab = CelestialFaultLessonBridge.preferredLabMode(for: scenario)
        let key = CelestialFaultParameterKey(rawValue: scenario.brokenParameterKey)

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4.0) {
                    Text("ACTIVE FAULT AUTOPSY · \(scenario.id)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticCoralReadable)
                    Text(scenario.title)
                        .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)
                    Text(scenario.symptomSummary)
                        .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                }
                Spacer()
            }

            if let snapshot = viewModel.corruptedSimulation {
                corruptedTelemetryComparison(snapshot: snapshot, parameterKey: key)
            }

            VStack(alignment: .leading, spacing: 6.0) {
                Text("DIAGNOSTIC CLUES")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)
                ForEach(scenario.clues, id: \.self) { clue in
                    HStack(alignment: .top, spacing: 6.0) {
                        Text("•")
                            .apsisTextStyle(.captionMeta, color: theme.colors.accentGoldReadable)
                        Text(clue)
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                    }
                }
            }
            .padding(10.0)
            .background(
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            )

            repairControlStrip(scenario: scenario)

            if let diagnosis = viewModel.faultDiagnosisResult {
                HStack(spacing: 8.0) {
                    Image(systemName: diagnosis.isResolved ? "checkmark.seal.fill" : "xmark.octagon.fill")
                        .foregroundStyle(diagnosis.isResolved ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable)
                    Text(diagnosis.feedbackSummary)
                        .apsisTextStyle(.captionMeta, color: diagnosis.isResolved ? theme.colors.semanticEmeraldReadable : theme.colors.inkPrimary)
                }
                .padding(10.0)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill((diagnosis.isResolved ? theme.colors.semanticEmerald : theme.colors.semanticCoral).opacity(theme.isDark ? 0.14 : 0.08))
                )
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingSM) {
                    jumpToVisualLabButton(preferredLab: preferredLab, scenario: scenario)
                    jumpToFeynmanButton(lessonID: linkedLesson)
                }
                VStack(spacing: theme.layout.spacingXS) {
                    jumpToVisualLabButton(preferredLab: preferredLab, scenario: scenario)
                    jumpToFeynmanButton(lessonID: linkedLesson)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .apsisFaultBeacon(isActive: true, severity: .faultActive, badgeLabel: scenario.id)
    }

    private func corruptedTelemetryComparison(
        snapshot: CorruptedCelestialSimulationSnapshot,
        parameterKey: CelestialFaultParameterKey?
    ) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("SIMULATION DISTORTION TELEMETRY")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticCoralReadable)

            Text(snapshot.diagnosticSymptomMetricSummary)
                .apsisTextStyle(.telemetryValue, color: theme.colors.inkPrimary)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 150.0), spacing: theme.layout.spacingXS)],
                spacing: theme.layout.spacingXS
            ) {
                switch parameterKey {
                case .axialObliquityDeg:
                    TelemetryReadoutBadge(label: "MAX NOON ALT", value: String(format: "%.1f°", snapshot.insolationSummary.maxNoonAltitudeDeg), tone: .coral)
                    TelemetryReadoutBadge(label: "POLAR CIRCLE", value: String(format: "%.1f°", max(0.0, 90.0 - snapshot.insolationSummary.axialObliquityDeg)), tone: .gold)
                case .lunarOrbitInclinationDeg, .lunarEclipticLatitudeDeg, .moonDistanceKm:
                    TelemetryReadoutBadge(label: "ECLIPSE CLASS", value: snapshot.eclipseSnapshot.classification.displayTitle, tone: .gold)
                    TelemetryReadoutBadge(label: "180D COUNT", value: "\(snapshot.upcomingEclipseCountIn180Days)", tone: .coral)
                case .farSideDifferentialPolarity:
                    TelemetryReadoutBadge(label: "SUB-LUNAR", value: String(format: "%+.2f", snapshot.subLunarTidalRadial), tone: .cyan)
                    TelemetryReadoutBadge(label: "ANTIPODAL", value: String(format: "%+.2f", snapshot.antipodalTidalRadial), tone: .coral)
                case .analemmaObliquityEoTEnabled:
                    TelemetryReadoutBadge(label: "ANALEMMA", value: snapshot.analemmaAnalysis.shapeClassification.displayTitle, tone: .coral)
                    TelemetryReadoutBadge(label: "EoT SPAN", value: String(format: "%.1fm", snapshot.analemmaAnalysis.maxEquationOfTimeMinutes - snapshot.analemmaAnalysis.minEquationOfTimeMinutes), tone: .gold)
                case .siderealToSolarRateRatio:
                    TelemetryReadoutBadge(label: "SID DRIFT", value: String(format: "%+.2f", snapshot.siderealDriftMinutesPerDay), unit: "m/d", tone: .coral)
                case .atmosphericRefractionEnabled:
                    TelemetryReadoutBadge(label: "HORIZON SUN", value: String(format: "%.2f", snapshot.horizonSolarFlatteningRatio), unit: "ratio", tone: .coral)
                case .earthOrbitalSpeedScale:
                    TelemetryReadoutBadge(label: "MARS LOOPS", value: "\(snapshot.marsRetrogradeLoopCount)", tone: .coral)
                    TelemetryReadoutBadge(label: "MIN dλ/dt", value: String(format: "%+.3f", snapshot.marsMinLongitudinalRateDegPerDay), unit: "°/d", tone: .gold)
                case .none:
                    TelemetryReadoutBadge(label: "STATUS", value: "Corrupted", tone: .coral)
                }
            }
        }
        .padding(10.0)
        .background(
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.colors.surfacePrimary)
        )
    }

    private func repairControlStrip(scenario: CelestialFaultScenario) -> some View {
        let range = repairRange(for: scenario)
        let step = repairStep(for: scenario)
        let span = range.upperBound - range.lowerBound
        let key = CelestialFaultParameterKey(rawValue: scenario.brokenParameterKey)
        let isBinaryKey = key == .farSideDifferentialPolarity
            || key == .analemmaObliquityEoTEnabled
            || key == .atmosphericRefractionEnabled

        let paramTitle = key?.displayTitle ?? scenario.title

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            if isBinaryKey, let binaryKey = key {
                binaryRepairChoiceCard(key: binaryKey, parameterTitle: paramTitle)
            } else if span < 0.05 {
                // 针对恒星日比例等 1e-4 量级精微物理参数直接复用风格化 DeltaVThrottleSlider
                DeltaVThrottleSlider(
                    title: "Repair Value (\(paramTitle))",
                    value: $viewModel.manualFaultRepairValue,
                    range: range,
                    step: 0.0001,
                    unitSymbol: "",
                    negativePoleLabel: String(format: "%.4f", range.lowerBound),
                    positivePoleLabel: String(format: "%.4f", range.upperBound),
                    detentValue: scenario.nominalValue,
                    decimalPlaces: 4,
                    showPlusSignForPositive: false
                )
            } else {
                DeltaVThrottleSlider(
                    title: "Repair Value (\(paramTitle))",
                    value: $viewModel.manualFaultRepairValue,
                    range: range,
                    step: max(0.01, step),
                    unitSymbol: "",
                    negativePoleLabel: String(format: "%.2f", range.lowerBound),
                    positivePoleLabel: String(format: "%.2f", range.upperBound),
                    detentValue: scenario.nominalValue,
                    decimalPlaces: 2,
                    showPlusSignForPositive: false
                )
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    submitRepairButton
                    diagnoseLiveRigButton
                    restoreNominalButton
                }
                VStack(spacing: theme.layout.spacingXS) {
                    submitRepairButton
                    HStack(spacing: theme.layout.spacingXS) {
                        diagnoseLiveRigButton
                        restoreNominalButton
                    }
                }
            }
        }
    }

    private var submitRepairButton: some View {
        Button {
            viewModel.submitFaultRepair(value: viewModel.manualFaultRepairValue)
        } label: {
            Text("Verify Repair Value")
                .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                .padding(.horizontal, 12.0)
                .padding(.vertical, 8.0)
                .background(Capsule(style: .continuous).fill(theme.colors.surfaceElevated))
                .overlay(Capsule(style: .continuous).strokeBorder(theme.colors.accentCyan, lineWidth: 1.0))
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.fault.verifyRepair")
    }

    private var diagnoseLiveRigButton: some View {
        Button {
            viewModel.diagnoseCurrentRigRepair()
        } label: {
            Text("Verify Live Rig")
                .apsisTextStyle(.controlLabel, color: theme.colors.inkSecondary)
                .padding(.horizontal, 12.0)
                .padding(.vertical, 8.0)
                .background(Capsule(style: .continuous).fill(theme.colors.surfacePrimary))
                .overlay(Capsule(style: .continuous).strokeBorder(theme.colors.borderHairline, lineWidth: 1.0))
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var restoreNominalButton: some View {
        Button {
            viewModel.restoreNominalFaultValue()
        } label: {
            Text("Restore Nominal")
                .apsisTextStyle(.controlLabel, color: theme.colors.semanticEmeraldReadable)
                .padding(.horizontal, 12.0)
                .padding(.vertical, 8.0)
                .background(Capsule(style: .continuous).fill(theme.colors.surfacePrimary))
                .overlay(Capsule(style: .continuous).strokeBorder(theme.colors.semanticEmerald.opacity(0.65), lineWidth: 1.0))
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.fault.restoreNominal")
    }

    private func jumpToVisualLabButton(preferredLab: CelestialLabMode, scenario: CelestialFaultScenario) -> some View {
        Button {
            viewModel.setMode(preferredLab)
            viewModel.isFaultAutopsySheetPresented = false
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: preferredLab.systemImage)
                Text("Inspect in \(preferredLab.shortTitle)")
            }
            .apsisTextStyle(.controlLabel, color: theme.colors.accentCyanReadable)
            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
            .background(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous).fill(theme.colors.surfacePrimary))
            .overlay(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous).strokeBorder(theme.colors.accentCyan.opacity(0.6), lineWidth: 1.0))
        }
        .buttonStyle(.plain)
    }

    private func jumpToFeynmanButton(lessonID: String) -> some View {
        Button {
            viewModel.isFaultAutopsySheetPresented = false
            onOpenFeynmanLesson(lessonID)
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: "graduationcap.fill")
                Text("Open Feynman \(lessonID)")
            }
            .apsisTextStyle(.controlLabel, color: theme.colors.accentGoldReadable)
            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
            .background(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous).fill(theme.colors.surfaceElevated))
            .overlay(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous).strokeBorder(theme.colors.accentGold.opacity(0.7), lineWidth: 1.0))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.fault.openFeynman")
    }

    private func binaryRepairChoiceCard(
        key: CelestialFaultParameterKey,
        parameterTitle: String
    ) -> some View {
        let options: [(label: String, value: Double)] = {
            switch key {
            case .farSideDifferentialPolarity:
                return [("Collapsed (-1.0)", -1.0), ("Twin-Bulge (+1.0)", 1.0)]
            case .analemmaObliquityEoTEnabled:
                return [("Disabled (0)", 0.0), ("Enabled (1)", 1.0)]
            default:
                return [("Vacuum / Off (0)", 0.0), ("Refraction On (1)", 1.0)]
            }
        }()

        return VStack(alignment: .leading, spacing: 6.0) {
            Text("DISCRETE TOGGLE (\(parameterTitle.uppercased()))")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            HStack(spacing: 8.0) {
                ForEach(options, id: \.label) { item in
                    let isSelected = abs(viewModel.manualFaultRepairValue - item.value) < 0.25
                    Button {
                        viewModel.manualFaultRepairValue = item.value
                    } label: {
                        Text(item.label)
                            .apsisTextStyle(
                                .controlLabel,
                                color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                                clampDynamicType: true
                            )
                            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                            .background {
                                RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                    .fill(isSelected ? theme.colors.accentCyanReadable : theme.colors.surfacePrimary)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                            .strokeBorder(
                                                isSelected ? theme.colors.accentCyan : theme.colors.borderHairline,
                                                lineWidth: theme.layout.hairlineWidth
                                            )
                                    }
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func repairRange(for scenario: CelestialFaultScenario) -> ClosedRange<Double> {
        let key = CelestialFaultParameterKey(rawValue: scenario.brokenParameterKey)
        switch key {
        case .axialObliquityDeg:
            return 0.0...89.9
        case .lunarOrbitInclinationDeg:
            return 0.0...45.0
        case .farSideDifferentialPolarity:
            return -1.0...1.0
        case .analemmaObliquityEoTEnabled, .atmosphericRefractionEnabled:
            return 0.0...1.0
        case .siderealToSolarRateRatio:
            return 0.995...1.010
        case .moonDistanceKm:
            return 356_500.0...406_700.0
        case .earthOrbitalSpeedScale:
            return 0.25...1.50
        case .lunarEclipticLatitudeDeg:
            return 0.0...5.5
        case .none:
            let low = min(scenario.nominalValue, scenario.corruptedValue)
            let high = max(scenario.nominalValue, scenario.corruptedValue)
            let span = max(0.01, high - low)
            let lowerBound = low >= 0.0 ? max(0.0, low - span * 0.15) : (low - span * 0.15)
            return lowerBound...max(lowerBound + 0.01, high + span * 0.15)
        }
    }

    private func repairStep(for scenario: CelestialFaultScenario) -> Double {
        let key = CelestialFaultParameterKey(rawValue: scenario.brokenParameterKey)
        switch key {
        case .siderealToSolarRateRatio: return 0.0001
        case .moonDistanceKm: return 500.0
        case .farSideDifferentialPolarity: return 2.0
        case .analemmaObliquityEoTEnabled, .atmosphericRefractionEnabled: return 1.0
        case .earthOrbitalSpeedScale, .lunarOrbitInclinationDeg, .lunarEclipticLatitudeDeg: return 0.05
        case .axialObliquityDeg, .none: return 0.1
        }
    }
}

/// 【职责说明】：独立模态弹出的天球故障验尸 Sheet，方便从任意天球实验室子页面顶栏警报信标一键唤醒。
/// 【设计模式】：模态视图包装器（Modal Autopsy Sheet Wrapper）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CelestialFaultAutopsySheet: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Bindable private var viewModel: CelestialLabViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：构建故障验尸模态页面。
    /// 【边界条件】：支持从顶部任意实验室状态直接打开。
    /// 【副作用说明】：无。
    public init(
        viewModel: CelestialLabViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染带顶部关闭栏的滚动故障验尸台界面。
    ///
    /// - 【业务意图】：让学习者无论处于星图、四季还是潮汐界面都能随时进入全部 10 类故障排查。
    /// - 【边界条件】：遵守纯英文 UI 与无 `Date()` 约束。
    /// - 【副作用说明】：无。
    public var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                CelestialFaultAutopsyDeckView(
                    viewModel: viewModel,
                    onOpenFeynmanLesson: { lessonID in
                        dismiss()
                        onOpenFeynmanLesson(lessonID)
                    }
                )
                .padding(theme.layout.spacingMD)
            }
            .background(theme.colors.canvasVoid.ignoresSafeArea())
            .navigationTitle("Celestial Fault Autopsy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .apsisTextStyle(.controlLabel, color: theme.colors.accentCyanReadable)
                }
            }
        }
    }
}
