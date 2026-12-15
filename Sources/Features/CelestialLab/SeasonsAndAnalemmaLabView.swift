import Foundation
import SwiftUI

/// 【职责说明】：渲染四季日照几何与 8 字日行迹（Analemma）互动物理实验室，包含三维太阳晨昏线地球仪、365 天日照昼长曲线、实时可拆解 Analemma 绘测器以及曙暮光/节气历书视图。
/// 【设计模式】：复合多透镜物理实验室视图（Multi-Lens Physics Canvas View）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与双主题 WCAG 可读对比规范，全部物理曲线直接消费 `CelestialLabViewModel` 计算结果。
public struct SeasonsAndAnalemmaLabView: View {
    @Environment(\.apsisTheme) private var theme

    /// 绑定天球实验室共享视图模型。
    @Bindable public var viewModel: CelestialLabViewModel

    @State private var globeSpinPhaseDeg: Double = 35.0
    @State private var lastGlobeDragX: CGFloat = 0.0

    /// 【业务意图】：构建四季与日行迹可视化实验台主视图。
    /// 【边界条件】：支持紧凑手机竖排及 iPad 宽画布自适应排版。
    /// 【副作用说明】：无。
    public init(viewModel: CelestialLabViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染子透镜切换栏及对应的三维地球仪、365 日辐射曲线、Analemma 变形图与节气曙暮光面板。
    ///
    /// - 【业务意图】：用 Brilliant 式可拖拽几何图与 Sky Guide 精密刻度尺直观阐释黄赤交角、余弦光束扩散、极昼边界和均时差双波叠加。
    /// - 【边界条件】：在 `activeFaultScenario` 触发黄赤交角或 Analemma 故障时显示高亮告警外壳。
    /// - 【副作用说明】：交互拖拽直接调度 `viewModel` 日期、倾角与成分开关命令。
    public var body: some View {
        let isSeasonsFault = isActiveSeasonsFault

        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: theme.layout.spacingMD) {
                headerSubLensSelector

                switch viewModel.seasonsLens {
                case .terminatorAndCurves:
                    terminatorGlobeCard
                        .apsisFaultBeacon(
                            isActive: isSeasonsFault && activeFaultKey == .axialObliquityDeg,
                            severity: .faultActive,
                            cornerRadius: theme.layout.radiusCard,
                            badgeLabel: viewModel.activeFaultScenario?.id
                        )
                    seasonal365DayCurvesCard
                    seasonQuickMilestoneRow
                case .analemmaPlotter:
                    analemmaFigureEightPlotterCard
                        .apsisFaultBeacon(
                            isActive: isSeasonsFault && activeFaultKey == .analemmaObliquityEoTEnabled,
                            severity: .faultActive,
                            cornerRadius: theme.layout.radiusCard,
                            badgeLabel: viewModel.activeFaultScenario?.id
                        )
                    equationOfTimeHarmonicsCard
                case .twilightAndAlmanac:
                    dailySolarArcAndTwilightCard
                    horizonAzimuthAndSeasonsCard
                }
            }
            .padding(theme.layout.spacingSM)
        }
    }

    // MARK: - 子透镜切换栏

    private var headerSubLensSelector: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            PrecisionSegmentedControl(
                options: CelestialSeasonsLens.segmentedOptions,
                selection: $viewModel.seasonsLens,
                accentTone: .gold,
                accessibilityTitle: "Seasons and Analemma View Mode"
            )

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6.0) {
                    seasonTelemetryPills
                    Spacer(minLength: 0.0)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6.0) {
                        seasonTelemetryPills
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var seasonTelemetryPills: some View {
        let solar = viewModel.instantaneousSolar
        TelemetryReadoutBadge(
            label: "DATE",
            value: CelestialCanvasDrawingUtilities.shortMonthDayLabel(forDayOfYear: solar.dayOfYear),
            tone: .gold
        )
        TelemetryReadoutBadge(
            label: "TILT",
            value: String(format: "%.1f°", viewModel.rig.axialObliquityDeg),
            tone: viewModel.rig.axialObliquityDeg < 1.0 || viewModel.rig.axialObliquityDeg > 40.0 ? .coral : .cyan
        )
        TelemetryReadoutBadge(
            label: "NOON ALT",
            value: String(format: "%.1f°", solar.solarNoonAltitudeDeg),
            tone: .emerald
        )
        TelemetryReadoutBadge(
            label: "DAYLIGHT",
            value: CelestialCanvasDrawingUtilities.formatHoursMinutes(solar.daylightHours),
            tone: .neutral
        )
    }

    // MARK: - 1. 三维投影地球晨昏线球体与黄赤交角量角器

    private var terminatorGlobeCard: some View {
        let solar = viewModel.instantaneousSolar
        let obliquity = viewModel.rig.axialObliquityDeg
        let latitude = viewModel.rig.observerLatitudeDeg

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: theme.layout.spacingXS) {
                    terminatorHeaderCopy
                    Spacer(minLength: 8.0)
                    polarRegimePill(solar: solar)
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    terminatorHeaderCopy
                    polarRegimePill(solar: solar)
                }
            }

            GeometryReader { geometry in
                Canvas(rendersAsynchronously: false) { context, size in
                    drawThreeDimensionalTerminatorScene(
                        in: &context,
                        size: size,
                        solarDeclinationDeg: solar.solarDeclinationDeg,
                        obliquityDeg: obliquity,
                        observerLatitudeDeg: latitude,
                        solarNoonAltitudeDeg: solar.solarNoonAltitudeDeg,
                        daylightHours: solar.daylightHours
                    )
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 3.0)
                        .onChanged { value in
                            let dx = value.translation.width - lastGlobeDragX
                            lastGlobeDragX = value.translation.width
                            globeSpinPhaseDeg = AngleHelper.wrapZeroTo360(globeSpinPhaseDeg + Double(dx) * 0.75)
                        }
                        .onEnded { _ in
                            lastGlobeDragX = 0.0
                        }
                )
            }
            .frame(height: 275.0)
            .apsisInstrumentBezel(tone: .recessed, showCornerTicks: true)

            // 直观倾斜与纬度快捷微调条（支持 0°–45° 黄赤交角交互演示）
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingSM) {
                    obliquityQuickSlider
                    latitudeQuickSlider
                }

                VStack(spacing: theme.layout.spacingXS) {
                    obliquityQuickSlider
                    latitudeQuickSlider
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private var obliquityQuickSlider: some View {
        DeltaVThrottleSlider(
            title: "Axial Tilt (0°–90°)",
            value: Binding(
                get: { viewModel.rig.axialObliquityDeg },
                set: { viewModel.setAxialObliquity($0) }
            ),
            range: 0.0...89.9,
            step: 0.5,
            unitSymbol: "°",
            negativePoleLabel: "0° UPRIGHT",
            positivePoleLabel: "90° EXTREME",
            detentValue: SolarOrbitalConstants.nominalObliquityDeg,
            decimalPlaces: 1,
            showPlusSignForPositive: false
        )
    }

    private var latitudeQuickSlider: some View {
        DeltaVThrottleSlider(
            title: "Observer Latitude",
            value: Binding(
                get: { viewModel.rig.observerLatitudeDeg },
                set: { viewModel.setObserverLatitude($0) }
            ),
            range: -89.0...89.0,
            step: 1.0,
            unitSymbol: "°",
            negativePoleLabel: "SOUTH POLE",
            positivePoleLabel: "NORTH POLE",
            detentValue: 0.0,
            decimalPlaces: 1,
            showPlusSignForPositive: true
        )
    }

    private func drawThreeDimensionalTerminatorScene(
        in context: inout GraphicsContext,
        size: CGSize,
        solarDeclinationDeg: Double,
        obliquityDeg: Double,
        observerLatitudeDeg: Double,
        solarNoonAltitudeDeg: Double,
        daylightHours: Double
    ) {
        let isNarrow = size.width < 380.0
        let center = CGPoint(x: size.width * (isNarrow ? 0.60 : 0.43), y: size.height * 0.53)
        let radius = min(size.width * (isNarrow ? 0.24 : 0.28), size.height * 0.34)
        guard radius > 24.0 else { return }

        // 1. 计算等效季节画面斜轴倾角：依据太阳赤纬决定北极向太阳(+右侧)或背向太阳(-左侧)倾斜的视投影倾角
        // 注：实际地轴在空间指向固定，这里采用绕日公转坐标系(以右侧来光为基准)，故地轴相对太阳垂线的投影倾角等于太阳赤纬 δ
        let projectedAxisTiltRad = AngleHelper.degreesToRadians(solarDeclinationDeg)
        let maxObliquityRad = AngleHelper.degreesToRadians(obliquityDeg)

        // 2. 右侧绘制太阳平行光束及余弦地面截面积演示箭头
        let rayStartX = size.width - 14.0
        let rayEndX = center.x + radius * 1.18
        for idx in -2...2 {
            let yOffset = CGFloat(idx) * radius * 0.36
            let rayY = center.y + yOffset
            let sunRayColor = theme.colors.accentGold.opacity(idx == 0 ? 0.85 : 0.45)
            CelestialCanvasDrawingUtilities.drawVectorArrow(
                in: &context,
                from: CGPoint(x: rayStartX, y: rayY),
                to: CGPoint(x: rayEndX, y: rayY),
                color: sunRayColor,
                lineWidth: idx == 0 ? 1.8 : 1.1
            )
        }
        CelestialCanvasDrawingUtilities.drawCrispText(
            in: &context,
            text: "SUNLIGHT",
            at: CGPoint(x: rayStartX - 28.0, y: center.y - radius * 0.92),
            color: theme.colors.accentGoldReadable,
            fontSize: 9.0,
            weight: .bold,
            design: .monospaced
        )

        // 3. 绘制地球昼半球（右）与夜半球（左）严格晨昏线分割
        let sphereRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2.0, height: radius * 2.0)
        context.drawLayer { sphereCtx in
            sphereCtx.clip(to: Path(ellipseIn: sphereRect))

            // 夜侧（x < center.x）
            let nightRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius, height: radius * 2.0)
            let nightColor = theme.isDark ? Color(apsisHex: "#0B1325") : Color(apsisHex: "#303D56")
            sphereCtx.fill(Path(nightRect), with: .color(nightColor))

            // 昼侧（x >= center.x）带柔和太阳照度立体渐变
            let dayRect = CGRect(x: center.x, y: center.y - radius, width: radius, height: radius * 2.0)
            let dayGlow = theme.isDark ? Color(apsisHex: "#214A7A") : Color(apsisHex: "#7FB6E5")
            let dayLimb = theme.isDark ? Color(apsisHex: "#142B4A") : Color(apsisHex: "#4D84B5")
            sphereCtx.fill(
                Path(dayRect),
                with: .radialGradient(
                    Gradient(colors: [dayGlow, dayLimb]),
                    center: CGPoint(x: center.x + radius * 0.55, y: center.y),
                    startRadius: 4.0,
                    endRadius: radius * 1.1
                )
            )

            // 晨昏分界线（正中垂直线：Solar Terminator）
            var termLine = Path()
            termLine.move(to: CGPoint(x: center.x, y: center.y - radius))
            termLine.addLine(to: CGPoint(x: center.x, y: center.y + radius))
            sphereCtx.stroke(
                termLine,
                with: .color(theme.colors.accentGold.opacity(0.85)),
                lineWidth: 1.5
            )

            // 4. 在三维旋转球面上投影关键纬圈（北极圈、北回归线、赤道、南回归线、南极圈、观测者纬圈）
            let polarCircleLat = 90.0 - obliquityDeg
            let standardLatitudes: [(Double, Color, Bool)] = [
                (0.0, theme.colors.inkPrimary.opacity(0.65), false),
                (obliquityDeg, theme.colors.accentGold.opacity(0.65), true),
                (-obliquityDeg, theme.colors.accentGold.opacity(0.65), true),
                (polarCircleLat, theme.colors.accentCyan.opacity(0.70), true),
                (-polarCircleLat, theme.colors.accentCyan.opacity(0.70), true)
            ]

            for (lat, color, dashed) in standardLatitudes where abs(lat) <= 89.0 {
                drawTiltedLatitudeRing(
                    in: &sphereCtx,
                    center: center,
                    radius: radius,
                    latitudeDeg: lat,
                    axisTiltRad: projectedAxisTiltRad,
                    color: color,
                    lineWidth: abs(lat) < 0.1 ? 1.25 : 0.95,
                    dashed: dashed
                )
            }

            // 5. 绘制当前观测者所在旋转纬圈及发光观测点
            drawTiltedLatitudeRing(
                in: &sphereCtx,
                center: center,
                radius: radius,
                latitudeDeg: observerLatitudeDeg,
                axisTiltRad: projectedAxisTiltRad,
                color: theme.colors.semanticEmerald,
                lineWidth: 2.0,
                dashed: false
            )

            let observer3D = tiltedSpherePoint(
                latitudeDeg: observerLatitudeDeg,
                longitudeDeg: globeSpinPhaseDeg,
                axisTiltRad: projectedAxisTiltRad
            )
            let obsPt = CGPoint(
                x: center.x + CGFloat(observer3D.x) * radius,
                y: center.y - CGFloat(observer3D.z) * radius
            )
            let isLit = observer3D.x >= 0.0
            let obsDot = CGRect(x: obsPt.x - 5.0, y: obsPt.y - 5.0, width: 10.0, height: 10.0)
            sphereCtx.fill(Path(ellipseIn: obsDot), with: .color(isLit ? theme.colors.semanticEmerald : theme.colors.accentGold))
            sphereCtx.stroke(Path(ellipseIn: obsDot), with: .color(theme.colors.onAccentInk), lineWidth: 1.2)
        }

        // 地球外轮廓描边
        context.stroke(Path(ellipseIn: sphereRect), with: .color(theme.colors.borderHairline), lineWidth: 1.3)

        // 6. 绘制穿心自转轴与黄赤交角量角器弧（0°–45° Axial Tilt Gauge）
        let axisSpan = radius * 1.28
        let axisSin = sin(projectedAxisTiltRad)
        let axisCos = cos(projectedAxisTiltRad)
        let northPole = CGPoint(x: center.x + CGFloat(axisSin) * axisSpan, y: center.y - CGFloat(axisCos) * axisSpan)
        let southPole = CGPoint(x: center.x - CGFloat(axisSin) * axisSpan, y: center.y + CGFloat(axisCos) * axisSpan)

        // 垂直参考垂线（0° Upright Reference）
        var uprightRef = Path()
        uprightRef.move(to: CGPoint(x: center.x, y: center.y - axisSpan * 1.04))
        uprightRef.addLine(to: CGPoint(x: center.x, y: center.y + axisSpan * 1.04))
        context.stroke(
            uprightRef,
            with: .color(theme.colors.gridReticle),
            style: StrokeStyle(lineWidth: 0.9, dash: [3.0, 4.0])
        )

        var spinAxis = Path()
        spinAxis.move(to: southPole)
        spinAxis.addLine(to: northPole)
        context.stroke(spinAxis, with: .color(theme.colors.accentCyanReadable), lineWidth: 1.75)

        CelestialCanvasDrawingUtilities.drawPillCaption(
            in: &context,
            text: "N Pole",
            at: CGPoint(x: northPole.x, y: northPole.y - 10.0),
            theme: theme,
            textColor: theme.colors.accentCyanReadable,
            fontSize: 9.0
        )

        // 量角器弧线展示当前黄赤交角 ε（0° ~ 45° 标尺）
        let gaugeRadius = radius * 1.16
        var gaugeTrack = Path()
        gaugeTrack.addArc(
            center: center,
            radius: gaugeRadius,
            startAngle: .degrees(-90.0 - 45.0),
            endAngle: .degrees(-90.0 + 45.0),
            clockwise: false
        )
        context.stroke(gaugeTrack, with: .color(theme.colors.gridReticle.opacity(0.75)), lineWidth: 2.0)

        var activeTiltArc = Path()
        activeTiltArc.addArc(
            center: center,
            radius: gaugeRadius,
            startAngle: .degrees(-90.0),
            endAngle: .degrees(-90.0 + solarDeclinationDeg),
            clockwise: solarDeclinationDeg < 0.0
        )
        context.stroke(activeTiltArc, with: .color(theme.colors.accentGold), lineWidth: 3.0)

        // 左侧紧凑读数标注区（窄屏避让黄赤交角量角弧与晨昏球体边缘）
        let badgeX = isNarrow
            ? max(58.0, min(center.x - gaugeRadius - 10.0, size.width * 0.20))
            : max(58.0, center.x - radius - 42.0)
        CelestialCanvasDrawingUtilities.drawPillCaption(
            in: &context,
            text: String(format: "Tilt ε = %.1f°", AngleHelper.radiansToDegrees(maxObliquityRad)),
            at: CGPoint(x: badgeX, y: max(22.0, size.height * 0.16)),
            theme: theme,
            textColor: theme.colors.accentGoldReadable,
            borderColor: theme.colors.accentGold,
            fontSize: 9.5,
            isMonospaced: true
        )
        CelestialCanvasDrawingUtilities.drawPillCaption(
            in: &context,
            text: String(format: "δ = %+.1f°", solarDeclinationDeg),
            at: CGPoint(x: badgeX, y: isNarrow ? min(size.height - 22.0, size.height * 0.84) : size.height * 0.30),
            theme: theme,
            textColor: theme.colors.accentCyanReadable,
            borderColor: theme.colors.accentCyan,
            fontSize: 9.5,
            isMonospaced: true
        )
        CelestialCanvasDrawingUtilities.drawPillCaption(
            in: &context,
            text: String(format: "Noon %.1f° · %.1fh", solarNoonAltitudeDeg, daylightHours),
            at: CGPoint(x: min(size.width - 70.0, size.width * 0.78), y: size.height * 0.87),
            theme: theme,
            textColor: theme.colors.semanticEmeraldReadable,
            borderColor: theme.colors.semanticEmerald,
            fontSize: 9.5,
            isMonospaced: true
        )
    }

    private var terminatorHeaderCopy: some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("3D Sunlight Terminator & Axial Tilt")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Drag horizontally to rotate Earth; sunlight enters strictly from the right along the ecliptic plane.")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func polarRegimePill(solar: SolarPositionAndInsolation) -> some View {
        Text(solar.polarRegime.displayTitle.uppercased())
            .apsisTextStyle(
                .telemetryAxis,
                color: solar.polarRegime == .standardCycle
                    ? theme.colors.accentCyanReadable
                    : theme.colors.accentGoldReadable,
                clampDynamicType: true
            )
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 8.0)
            .padding(.vertical, 4.0)
            .background {
                Capsule(style: .continuous).fill(theme.colors.surfacePrimary)
            }
    }

    private func tiltedSpherePoint(
        latitudeDeg: Double,
        longitudeDeg: Double,
        axisTiltRad: Double
    ) -> Vector3D {
        let latRad = AngleHelper.degreesToRadians(latitudeDeg)
        let lonRad = AngleHelper.degreesToRadians(longitudeDeg)
        // 球体在正立坐标系下的点（X 指向右侧太阳方向，Y 指向屏幕外，Z 指向北极）
        let x0 = cos(latRad) * cos(lonRad)
        let y0 = cos(latRad) * sin(lonRad)
        let z0 = sin(latRad)
        // 绕屏幕深度轴 Y 旋转 axisTiltRad，使正倾角将北极向右侧太阳倾斜
        let c = cos(axisTiltRad)
        let s = sin(axisTiltRad)
        let xRot = x0 * c + z0 * s
        let zRot = -x0 * s + z0 * c
        return Vector3D(x: xRot, y: y0, z: zRot)
    }

    private func drawTiltedLatitudeRing(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        latitudeDeg: Double,
        axisTiltRad: Double,
        color: Color,
        lineWidth: CGFloat,
        dashed: Bool
    ) {
        var frontPath = Path()
        var backPath = Path()
        var frontStarted = false
        var backStarted = false

        for step in 0...60 {
            let lonDeg = Double(step) * 6.0
            let pt3D = tiltedSpherePoint(
                latitudeDeg: latitudeDeg,
                longitudeDeg: lonDeg,
                axisTiltRad: axisTiltRad
            )
            let screenPt = CGPoint(
                x: center.x + CGFloat(pt3D.x) * radius,
                y: center.y - CGFloat(pt3D.z) * radius
            )
            if pt3D.y >= 0.0 {
                if !frontStarted {
                    frontPath.move(to: screenPt)
                    frontStarted = true
                } else {
                    frontPath.addLine(to: screenPt)
                }
                backStarted = false
            } else {
                if !backStarted {
                    backPath.move(to: screenPt)
                    backStarted = true
                } else {
                    backPath.addLine(to: screenPt)
                }
                frontStarted = false
            }
        }

        if !backPath.isEmpty {
            context.stroke(
                backPath,
                with: .color(color.opacity(0.28)),
                style: StrokeStyle(lineWidth: lineWidth * 0.8, dash: [2.0, 3.0])
            )
        }
        if !frontPath.isEmpty {
            context.stroke(
                frontPath,
                with: .color(color),
                style: StrokeStyle(lineWidth: lineWidth, dash: dashed ? [5.0, 3.5] : [])
            )
        }
    }

    // MARK: - 2. 全年 365 天日照辐射通量与白昼时长曲线

    private var seasonal365DayCurvesCard: some View {
        let curves = viewModel.seasonalCurves
        let summary = viewModel.insolationSummary
        let activeDay = viewModel.instantaneousSolar.dayOfYear

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2.0) {
                        Text("365-Day Insolation & Daylight Curve")
                            .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                        Text("Tap or drag across the year to inspect solstices, equinoxes, and polar regimes.")
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                    }
                    Spacer()
                    curveLegendRow
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    Text("365-Day Insolation & Daylight Curve")
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                    curveLegendRow
                }
            }

            GeometryReader { geometry in
                Canvas(rendersAsynchronously: false) { context, size in
                    drawSeasonalCurvesCanvas(
                        in: &context,
                        size: size,
                        curves: curves,
                        activeDay: activeDay
                    )
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0.0)
                        .onChanged { value in
                            let day = seasonalDayForLocationX(value.location.x, canvasWidth: geometry.size.width)
                            viewModel.jumpToDayOfYear(day, countsAsExplorationRun: false)
                        }
                        .onEnded { value in
                            let day = seasonalDayForLocationX(value.location.x, canvasWidth: geometry.size.width)
                            viewModel.jumpToDayOfYear(day, countsAsExplorationRun: true)
                        }
                )
            }
            .frame(height: 205.0)
            .apsisInstrumentBezel(tone: .recessed, showCornerTicks: true)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8.0) {
                    TelemetryReadoutBadge(
                        label: "NOON SPAN",
                        value: String(format: "%.1f°", summary.seasonalAltitudeSpanDeg),
                        tone: .emerald
                    )
                    TelemetryReadoutBadge(
                        label: "DAY RANGE",
                        value: String(format: "%.1f–%.1fh", summary.minDaylightHours, summary.maxDaylightHours),
                        tone: .cyan
                    )
                    TelemetryReadoutBadge(
                        label: "PEAK TOA",
                        value: String(format: "%.1f MJ/m²", summary.peakDailyInsolationMJPerSqM),
                        tone: .gold
                    )
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    HStack(spacing: 6.0) {
                        TelemetryReadoutBadge(
                            label: "NOON SPAN",
                            value: String(format: "%.1f°", summary.seasonalAltitudeSpanDeg),
                            tone: .emerald
                        )
                        TelemetryReadoutBadge(
                            label: "DAY RANGE",
                            value: String(format: "%.1f–%.1fh", summary.minDaylightHours, summary.maxDaylightHours),
                            tone: .cyan
                        )
                    }
                    TelemetryReadoutBadge(
                        label: "PEAK TOA",
                        value: String(format: "%.1f MJ/m²", summary.peakDailyInsolationMJPerSqM),
                        tone: .gold
                    )
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private var curveLegendRow: some View {
        HStack(spacing: 10.0) {
            HStack(spacing: 4.0) {
                Circle().fill(theme.colors.accentCyan).frame(width: 7.0, height: 7.0)
                Text("Daylight (h)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)
            }
            HStack(spacing: 4.0) {
                Circle().fill(theme.colors.accentGold).frame(width: 7.0, height: 7.0)
                Text("Insolation (MJ/m²)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            }
        }
    }

    private func drawSeasonalCurvesCanvas(
        in context: inout GraphicsContext,
        size: CGSize,
        curves: [InsolationCurvePoint],
        activeDay: Double
    ) {
        let plotRect = CGRect(x: 34.0, y: 16.0, width: max(40.0, size.width - 48.0), height: max(40.0, size.height - 38.0))
        let midY = plotRect.midY

        CelestialCanvasDrawingUtilities.drawChartCoordinateGrid(
            in: &context,
            plotRect: plotRect,
            horizontalDivisions: 4,
            verticalDivisions: 4,
            theme: theme,
            zeroLineY: midY
        )

        // 标出左轴 24h / 12h / 0h
        CelestialCanvasDrawingUtilities.drawCrispText(
            in: &context, text: "24h", at: CGPoint(x: 16.0, y: plotRect.minY + 4.0),
            color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
        )
        CelestialCanvasDrawingUtilities.drawCrispText(
            in: &context, text: "12h", at: CGPoint(x: 16.0, y: midY),
            color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
        )
        CelestialCanvasDrawingUtilities.drawCrispText(
            in: &context, text: "0h", at: CGPoint(x: 16.0, y: plotRect.maxY - 4.0),
            color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
        )

        // 标出底部四季月份刻度
        let quarterLabels: [(Double, String)] = [(1.0, "Jan"), (80.0, "Mar"), (172.0, "Jun"), (265.0, "Sep"), (355.0, "Dec")]
        for (day, label) in quarterLabels {
            let x = plotRect.minX + CGFloat((day - 1.0) / 364.0) * plotRect.width
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context,
                text: label,
                at: CGPoint(x: x, y: plotRect.maxY + 11.0),
                color: theme.colors.inkMuted,
                fontSize: 8.5,
                design: .monospaced
            )
        }

        guard !curves.isEmpty else { return }
        let maxInsolation = max(45.0, curves.map(\.dailyTopOfAtmosphereInsolationMJPerSqM).max() ?? 45.0)

        var daylightPath = Path()
        var insolationPath = Path()
        var insolationFill = Path()

        for (idx, pt) in curves.enumerated() {
            let x = plotRect.minX + CGFloat((pt.dayOfYear - 1.0) / 364.0) * plotRect.width
            let yDay = plotRect.maxY - CGFloat(pt.daylightHours / 24.0) * plotRect.height
            let yIns = plotRect.maxY - CGFloat(pt.dailyTopOfAtmosphereInsolationMJPerSqM / maxInsolation) * plotRect.height

            if idx == 0 {
                daylightPath.move(to: CGPoint(x: x, y: yDay))
                insolationPath.move(to: CGPoint(x: x, y: yIns))
                insolationFill.move(to: CGPoint(x: x, y: plotRect.maxY))
                insolationFill.addLine(to: CGPoint(x: x, y: yIns))
            } else {
                daylightPath.addLine(to: CGPoint(x: x, y: yDay))
                insolationPath.addLine(to: CGPoint(x: x, y: yIns))
                insolationFill.addLine(to: CGPoint(x: x, y: yIns))
            }
        }
        insolationFill.addLine(to: CGPoint(x: plotRect.maxX, y: plotRect.maxY))
        insolationFill.closeSubpath()

        context.fill(
            insolationFill,
            with: .linearGradient(
                Gradient(colors: [
                    theme.colors.accentGold.opacity(theme.isDark ? 0.28 : 0.22),
                    theme.colors.accentGold.opacity(0.02)
                ]),
                startPoint: CGPoint(x: plotRect.midX, y: plotRect.minY),
                endPoint: CGPoint(x: plotRect.midX, y: plotRect.maxY)
            )
        )
        context.stroke(insolationPath, with: .color(theme.colors.accentGold), lineWidth: 2.0)
        context.stroke(daylightPath, with: .color(theme.colors.accentCyan), lineWidth: 2.0)

        // 绘制当前选中天序的垂直游标十字线
        let activeX = plotRect.minX + CGFloat(min(1.0, max(0.0, (activeDay - 1.0) / 364.0))) * plotRect.width
        var cursorLine = Path()
        cursorLine.move(to: CGPoint(x: activeX, y: plotRect.minY))
        cursorLine.addLine(to: CGPoint(x: activeX, y: plotRect.maxY))
        context.stroke(cursorLine, with: .color(theme.colors.semanticEmerald), lineWidth: 1.4)

        if let nearest = curves.min(by: { abs($0.dayOfYear - activeDay) < abs($1.dayOfYear - activeDay) }) {
            let yDay = plotRect.maxY - CGFloat(nearest.daylightHours / 24.0) * plotRect.height
            let yIns = plotRect.maxY - CGFloat(nearest.dailyTopOfAtmosphereInsolationMJPerSqM / maxInsolation) * plotRect.height
            let dotDay = CGRect(x: activeX - 4.0, y: yDay - 4.0, width: 8.0, height: 8.0)
            let dotIns = CGRect(x: activeX - 4.0, y: yIns - 4.0, width: 8.0, height: 8.0)
            context.fill(Path(ellipseIn: dotDay), with: .color(theme.colors.accentCyan))
            context.fill(Path(ellipseIn: dotIns), with: .color(theme.colors.accentGold))
        }
    }

    private var seasonQuickMilestoneRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8.0) {
                ForEach(viewModel.cardinalSeasons) { marker in
                    Button {
                        viewModel.jumpToCardinalSeason(marker.kind)
                    } label: {
                        VStack(alignment: .leading, spacing: 2.0) {
                            Text(marker.kind.displayTitle)
                                .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                            HStack(spacing: 6.0) {
                                Text(CelestialCanvasDrawingUtilities.shortMonthDayLabel(forDayOfYear: marker.dayOfYear))
                                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable)
                                Text(String(format: "%.3f AU", marker.earthSunDistanceAU))
                                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)
                            }
                        }
                        .padding(.horizontal, 12.0)
                        .padding(.vertical, 8.0)
                        .frame(minHeight: theme.layout.minimumTouchTarget)
                        .apsisInstrumentBezel(tone: .elevated, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 3. 实时 8 字日行迹（Analemma）交互绘测器（SEA-06）

    private var analemmaFigureEightPlotterCard: some View {
        let analysis = viewModel.analemmaAnalysis
        let activeDay = viewModel.instantaneousSolar.dayOfYear

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            let titleBlock = VStack(alignment: .leading, spacing: 2.0) {
                Text("Live Solar Analemma Plotter")
                    .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                Text(analysis.shapeClassification.displayTitle)
                    .apsisTextStyle(.telemetryValue, color: theme.colors.accentGoldReadable)
            }
            let lmtBadge = Text(String(format: "%02d:00 LMT", Int(viewModel.analemmaLocalMeanHour.rounded())))
                .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable)
                .padding(.horizontal, 9.0)
                .padding(.vertical, 4.0)
                .background {
                    Capsule(style: .continuous).fill(theme.colors.surfacePrimary)
                }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top) {
                    titleBlock
                    Spacer()
                    lmtBadge
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    titleBlock
                    lmtBadge
                }
            }

            // 8 字日行迹交互 Canvas
            Canvas(rendersAsynchronously: false) { context, size in
                drawAnalemmaPlotterCanvas(
                    in: &context,
                    size: size,
                    analysis: analysis,
                    activeDay: activeDay
                )
            }
            .frame(height: 270.0)
            .apsisInstrumentBezel(tone: .recessed, showCornerTicks: true)

            Text(analysis.shapeClassification.physicalExplanation)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)

            // 黄赤交角与偏心率成分实时开关（一键拆解 8 字如何退化为对称 8 / 泪滴 / 直线）
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8.0) {
                    analemmaComponentToggleButton(
                        title: "Obliquity in EoT (sin 2λ)",
                        isOn: viewModel.analemmaIncludeObliquityInEoT,
                        tone: .cyan
                    ) {
                        viewModel.toggleAnalemmaObliquityInEoT()
                    }
                    analemmaComponentToggleButton(
                        title: "Eccentricity in EoT (sin M)",
                        isOn: viewModel.analemmaIncludeEccentricityInEoT,
                        tone: .gold
                    ) {
                        viewModel.toggleAnalemmaEccentricityInEoT()
                    }
                    analemmaComponentToggleButton(
                        title: "Axial Declination (±23.4°)",
                        isOn: viewModel.analemmaIncludeObliquityInDeclination,
                        tone: .emerald
                    ) {
                        viewModel.toggleAnalemmaObliquityInDeclination()
                    }
                }

                VStack(spacing: 6.0) {
                    analemmaComponentToggleButton(
                        title: "Obliquity in EoT (sin 2λ)",
                        isOn: viewModel.analemmaIncludeObliquityInEoT,
                        tone: .cyan
                    ) {
                        viewModel.toggleAnalemmaObliquityInEoT()
                    }
                    analemmaComponentToggleButton(
                        title: "Eccentricity in EoT (sin M)",
                        isOn: viewModel.analemmaIncludeEccentricityInEoT,
                        tone: .gold
                    ) {
                        viewModel.toggleAnalemmaEccentricityInEoT()
                    }
                    analemmaComponentToggleButton(
                        title: "Axial Declination (±23.4°)",
                        isOn: viewModel.analemmaIncludeObliquityInDeclination,
                        tone: .emerald
                    ) {
                        viewModel.toggleAnalemmaObliquityInDeclination()
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.0) {
                    ForEach(AnalemmaComponentMode.allCases, id: \.self) { mode in
                        let isSelected = viewModel.analemmaMode == mode
                        Button {
                            viewModel.setAnalemmaComponentMode(mode)
                        } label: {
                            Text(mode.displayTitle)
                                .apsisTextStyle(
                                    .telemetryAxis,
                                    color: isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary,
                                    clampDynamicType: true
                                )
                                .padding(.horizontal, 10.0)
                                .padding(.vertical, 7.0)
                                .background {
                                    Capsule(style: .continuous)
                                        .fill(isSelected ? theme.colors.accentGoldReadable : theme.colors.surfacePrimary)
                                        .overlay {
                                            Capsule(style: .continuous)
                                                .strokeBorder(theme.colors.borderHairline, lineWidth: 0.8)
                                        }
                                }
                                .frame(
                                    minWidth: theme.layout.minimumTouchTarget,
                                    minHeight: theme.layout.minimumTouchTarget
                                )
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func analemmaComponentToggleButton(
        title: String,
        isOn: Bool,
        tone: TelemetryTone,
        action: @escaping @MainActor () -> Void
    ) -> some View {
        let pair = tone.colorPair(in: theme)
        return Button {
            action()
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13.0, weight: .semibold))
                    .foregroundStyle(isOn ? pair.readable : theme.colors.inkMuted)
                Text(title)
                    .apsisTextStyle(.controlLabel, color: isOn ? theme.colors.inkPrimary : theme.colors.inkMuted, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0.0)
            }
            .padding(.horizontal, 10.0)
            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(isOn ? pair.vivid.opacity(theme.isDark ? 0.14 : 0.10) : theme.colors.surfacePrimary)
                    .overlay {
                        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                            .strokeBorder(isOn ? pair.vivid.opacity(0.6) : theme.colors.borderHairline, lineWidth: 1.0)
                    }
            }
        }
        .buttonStyle(.plain)
    }

    private func drawAnalemmaPlotterCanvas(
        in context: inout GraphicsContext,
        size: CGSize,
        analysis: AnalemmaAnalysisResult,
        activeDay: Double
    ) {
        let isHorizonView = abs(viewModel.analemmaLocalMeanHour - 12.0) >= 0.01
        let plotRect = CGRect(x: 42.0, y: 20.0, width: max(50.0, size.width - 60.0), height: max(60.0, size.height - 46.0))
        let points = analysis.points

        let maxEoTScale = max(20.0, ceil(max(abs(analysis.maxEquationOfTimeMinutes), abs(analysis.minEquationOfTimeMinutes)) / 5.0) * 5.0)
        let maxDecScale = max(28.0, ceil(max(abs(analysis.maxDeclinationDeg), abs(analysis.minDeclinationDeg)) / 5.0) * 5.0)

        let azScale: Double = {
            let maxAbsAz = max(8.0, points.map { abs($0.azimuthOffsetDeg) }.max() ?? 12.0)
            return max(12.0, ceil((maxAbsAz * 1.15) / 5.0) * 5.0)
        }()
        let altMinScale: Double = floor(((points.map(\.altitudeDeg).min() ?? 0.0) - 4.0) / 5.0) * 5.0
        let altMaxScale: Double = max(altMinScale + 10.0, ceil(((points.map(\.altitudeDeg).max() ?? 45.0) + 4.0) / 5.0) * 5.0)
        let altSpan = max(1.0, altMaxScale - altMinScale)
        let altMidScale = 0.5 * (altMinScale + altMaxScale)

        let horizonY: CGFloat = {
            if !isHorizonView {
                return plotRect.midY
            }
            if altMinScale <= 0.0 && altMaxScale >= 0.0 {
                let norm = (0.0 - altMinScale) / altSpan
                return plotRect.maxY - CGFloat(norm) * plotRect.height
            }
            return plotRect.midY
        }()

        CelestialCanvasDrawingUtilities.drawChartCoordinateGrid(
            in: &context,
            plotRect: plotRect,
            horizontalDivisions: 4,
            verticalDivisions: 4,
            theme: theme,
            zeroLineY: horizonY
        )

        // 中天零时刻竖直参考线
        var meridian = Path()
        meridian.move(to: CGPoint(x: plotRect.midX, y: plotRect.minY))
        meridian.addLine(to: CGPoint(x: plotRect.midX, y: plotRect.maxY))
        context.stroke(meridian, with: .color(theme.colors.borderHairline), lineWidth: 1.0)

        if isHorizonView {
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context, text: String(format: "%.0f°", altMaxScale), at: CGPoint(x: 20.0, y: plotRect.minY + 4.0),
                color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
            )
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context, text: String(format: "%.0f°", altMidScale), at: CGPoint(x: 20.0, y: plotRect.midY),
                color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
            )
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context, text: String(format: "%.0f°", altMinScale), at: CGPoint(x: 20.0, y: plotRect.maxY - 4.0),
                color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
            )
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context,
                text: String(format: "%.0f°  ←  Horizon Azimuth ΔAz  →  +%.0f°", -azScale, azScale),
                at: CGPoint(x: plotRect.midX, y: plotRect.maxY + 13.0),
                color: theme.colors.inkSecondary,
                fontSize: 8.5,
                design: .monospaced
            )
        } else {
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context, text: String(format: "%+.0f°", maxDecScale), at: CGPoint(x: 20.0, y: plotRect.minY + 4.0),
                color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
            )
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context, text: "0° Eq", at: CGPoint(x: 20.0, y: plotRect.midY),
                color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
            )
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context, text: String(format: "%+.0f°", -maxDecScale), at: CGPoint(x: 20.0, y: plotRect.maxY - 4.0),
                color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
            )
            CelestialCanvasDrawingUtilities.drawCrispText(
                in: &context,
                text: String(format: "%.0fm Late  ←  Equation of Time  →  +%.0fm Early", -maxEoTScale, maxEoTScale),
                at: CGPoint(x: plotRect.midX, y: plotRect.maxY + 13.0),
                color: theme.colors.inkSecondary,
                fontSize: 8.5,
                design: .monospaced
            )
        }

        func screenPoint(for pt: AnalemmaPoint) -> CGPoint {
            if isHorizonView {
                let xFrac = pt.azimuthOffsetDeg / azScale
                let yNorm = (pt.altitudeDeg - altMinScale) / altSpan
                return CGPoint(
                    x: plotRect.midX + CGFloat(xFrac) * (plotRect.width * 0.44),
                    y: plotRect.maxY - CGFloat(yNorm) * plotRect.height
                )
            } else {
                let xFrac = pt.equationOfTimeMinutes / maxEoTScale
                let yFrac = pt.solarDeclinationDeg / maxDecScale
                return CGPoint(
                    x: plotRect.midX + CGFloat(xFrac) * (plotRect.width * 0.44),
                    y: plotRect.midY - CGFloat(yFrac) * (plotRect.height * 0.44)
                )
            }
        }

        guard points.count >= 2 else { return }

        // 按北半球冷暖季节段渐变绘制闭合 8 字轨迹
        for idx in 0..<points.count {
            let p1 = points[idx]
            let p2 = points[(idx + 1) % points.count]
            let s1 = screenPoint(for: p1)
            let s2 = screenPoint(for: p2)
            var seg = Path()
            seg.move(to: s1)
            seg.addLine(to: s2)
            let isSummerHalf = p1.solarDeclinationDeg >= 0.0
            let segColor = isSummerHalf ? theme.colors.accentGold : theme.colors.accentCyan
            context.stroke(seg, with: .color(segColor), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
        }

        // 每月 1 号圆点锚标
        for idx in stride(from: 0, to: points.count, by: max(1, points.count / 12)) {
            let pt = points[idx]
            let sp = screenPoint(for: pt)
            let dot = CGRect(x: sp.x - 2.6, y: sp.y - 2.6, width: 5.2, height: 5.2)
            context.fill(Path(ellipseIn: dot), with: .color(theme.colors.inkPrimary.opacity(0.75)))
        }

        // 高亮真实 8 字二维自交点（统一消费引擎算得的 (EoT, dec) / (ΔAz, Alt) 精确交叉点）
        if let crossPoint = analysis.crossoverPoint {
            let crossCenter = screenPoint(for: crossPoint)
            let crossRing = CGRect(x: crossCenter.x - 6.0, y: crossCenter.y - 6.0, width: 12.0, height: 12.0)
            context.stroke(Path(ellipseIn: crossRing), with: .color(theme.colors.semanticViolet), lineWidth: 1.4)
        }

        // 标出当前活跃天数太阳位置
        if let current = points.min(by: { abs($0.dayOfYear - activeDay) < abs($1.dayOfYear - activeDay) }) {
            let sp = screenPoint(for: current)
            let halo = CGRect(x: sp.x - 10.0, y: sp.y - 10.0, width: 20.0, height: 20.0)
            context.fill(Path(ellipseIn: halo), with: .color(theme.colors.semanticEmerald.opacity(0.28)))
            let sunDot = CGRect(x: sp.x - 5.5, y: sp.y - 5.5, width: 11.0, height: 11.0)
            context.fill(Path(ellipseIn: sunDot), with: .color(theme.colors.semanticEmerald))
            context.stroke(Path(ellipseIn: sunDot), with: .color(theme.colors.onAccentInk), lineWidth: 1.3)
            CelestialCanvasDrawingUtilities.drawPillCaption(
                in: &context,
                text: String(
                    format: "%@ (%+.1fm)",
                    CelestialCanvasDrawingUtilities.shortMonthDayLabel(forDayOfYear: activeDay),
                    viewModel.displayedEquationOfTime.totalMinutes
                ),
                at: CGPoint(x: min(plotRect.maxX - 44.0, max(plotRect.minX + 44.0, sp.x)), y: max(plotRect.minY + 14.0, sp.y - 16.0)),
                theme: theme,
                textColor: theme.colors.semanticEmeraldReadable,
                borderColor: theme.colors.semanticEmerald,
                fontSize: 9.0,
                isMonospaced: true
            )
        }
    }

    // MARK: - 4. 均时差双谐波分解曲线图（SEA-05）

    private var equationOfTimeHarmonicsCard: some View {
        let eot = viewModel.displayedEquationOfTime
        let samples = viewModel.equationOfTimeHarmonicSeries
        let activeDay = viewModel.instantaneousSolar.dayOfYear

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Equation of Time: Two Independent Waves")
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                    Spacer()
                    eotWaveLegendRow
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    Text("Equation of Time: Two Independent Waves")
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                    eotWaveLegendRow
                }
            }

            Canvas(rendersAsynchronously: false) { context, size in
                let plotRect = CGRect(x: 36.0, y: 14.0, width: max(40.0, size.width - 50.0), height: max(40.0, size.height - 34.0))
                CelestialCanvasDrawingUtilities.drawChartCoordinateGrid(
                    in: &context,
                    plotRect: plotRect,
                    horizontalDivisions: 4,
                    verticalDivisions: 4,
                    theme: theme,
                    zeroLineY: plotRect.midY
                )

                let maxMin: Double = 22.0
                for tickVal in [15.0, 0.0, -15.0] {
                    let ty = plotRect.midY - CGFloat(tickVal / maxMin) * (plotRect.height * 0.45)
                    let labelText = tickVal == 0.0 ? "0m" : String(format: "%+.0fm", tickVal)
                    CelestialCanvasDrawingUtilities.drawCrispText(
                        in: &context,
                        text: labelText,
                        at: CGPoint(x: 17.0, y: ty),
                        color: theme.colors.inkMuted,
                        fontSize: 8.0,
                        design: .monospaced
                    )
                }

                let monthMarkers: [(Double, String)] = [(1.0, "Jan"), (91.0, "Apr"), (182.0, "Jul"), (274.0, "Oct"), (355.0, "Dec")]
                for (dayVal, mLabel) in monthMarkers {
                    let mx = plotRect.minX + CGFloat((dayVal - 1.0) / 364.0) * plotRect.width
                    CelestialCanvasDrawingUtilities.drawCrispText(
                        in: &context,
                        text: mLabel,
                        at: CGPoint(x: mx, y: plotRect.maxY + 10.0),
                        color: theme.colors.inkMuted,
                        fontSize: 8.0,
                        design: .monospaced
                    )
                }

                var eccPath = Path()
                var oblPath = Path()
                var totalPath = Path()

                for (idx, pt) in samples.enumerated() {
                    let x = plotRect.minX + CGFloat((pt.day - 1.0) / 364.0) * plotRect.width
                    let yEcc = plotRect.midY - CGFloat(pt.eccentricityMinutes / maxMin) * (plotRect.height * 0.45)
                    let yObl = plotRect.midY - CGFloat(pt.obliquityMinutes / maxMin) * (plotRect.height * 0.45)
                    let yTot = plotRect.midY - CGFloat(pt.totalMinutes / maxMin) * (plotRect.height * 0.45)
                    if idx == 0 {
                        eccPath.move(to: CGPoint(x: x, y: yEcc))
                        oblPath.move(to: CGPoint(x: x, y: yObl))
                        totalPath.move(to: CGPoint(x: x, y: yTot))
                    } else {
                        eccPath.addLine(to: CGPoint(x: x, y: yEcc))
                        oblPath.addLine(to: CGPoint(x: x, y: yObl))
                        totalPath.addLine(to: CGPoint(x: x, y: yTot))
                    }
                }

                context.stroke(
                    eccPath,
                    with: .color(theme.colors.accentGold.opacity(0.68)),
                    style: StrokeStyle(lineWidth: 1.25, dash: [4.0, 3.0])
                )
                context.stroke(
                    oblPath,
                    with: .color(theme.colors.accentCyan.opacity(0.68)),
                    style: StrokeStyle(lineWidth: 1.25, dash: [4.0, 3.0])
                )
                context.stroke(totalPath, with: .color(theme.colors.semanticEmerald), lineWidth: 2.2)

                let activeX = plotRect.minX + CGFloat(min(1.0, max(0.0, (activeDay - 1.0) / 364.0))) * plotRect.width
                var cursorLine = Path()
                cursorLine.move(to: CGPoint(x: activeX, y: plotRect.minY))
                cursorLine.addLine(to: CGPoint(x: activeX, y: plotRect.maxY))
                context.stroke(cursorLine, with: .color(theme.colors.semanticEmerald.opacity(0.85)), lineWidth: 1.3)
                let dotY = plotRect.midY - CGFloat(eot.totalMinutes / maxMin) * (plotRect.height * 0.45)
                let dotRect = CGRect(x: activeX - 3.5, y: dotY - 3.5, width: 7.0, height: 7.0)
                context.fill(Path(ellipseIn: dotRect), with: .color(theme.colors.semanticEmerald))
            }
            .frame(height: 162.0)
            .apsisInstrumentBezel(tone: .recessed, showCornerTicks: false)

            TelemetryGridSection(
                title: "Today's Equation of Time Breakdown",
                items: [
                    TelemetryItem(label: "Eccentricity Wave (1/yr)", value: String(format: "%+.2f", eot.eccentricityComponentMinutes), unit: "min", tone: .gold),
                    TelemetryItem(label: "Obliquity Wave (2/yr)", value: String(format: "%+.2f", eot.obliquityComponentMinutes), unit: "min", tone: .cyan),
                    TelemetryItem(label: "Combined EoT (Sundial - Watch)", value: String(format: "%+.2f", eot.totalMinutes), unit: "min", tone: .emerald)
                ]
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private var eotWaveLegendRow: some View {
        HStack(spacing: 8.0) {
            HStack(spacing: 3.0) {
                Circle().fill(theme.colors.accentGold).frame(width: 6.0, height: 6.0)
                Text("Eccentricity")
                    .apsisTextStyle(.captionMeta, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            }
            HStack(spacing: 3.0) {
                Circle().fill(theme.colors.accentCyan).frame(width: 6.0, height: 6.0)
                Text("Obliquity")
                    .apsisTextStyle(.captionMeta, color: theme.colors.accentCyanReadable, clampDynamicType: true)
            }
            HStack(spacing: 3.0) {
                Circle().fill(theme.colors.semanticEmerald).frame(width: 6.0, height: 6.0)
                Text("Total")
                    .apsisTextStyle(.captionMeta, color: theme.colors.semanticEmeraldReadable, clampDynamicType: true)
            }
        }
    }

    // MARK: - 5. 24 小时太阳周日弧与曙暮光/节气方位角透镜

    private var dailySolarArcAndTwilightCard: some View {
        let arc = viewModel.dailySolarArc
        let twilight = viewModel.twilightBreakdown

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("24-Hour Solar Arc & Twilight Regimes")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)

            Canvas(rendersAsynchronously: false) { context, size in
                let plotRect = CGRect(x: 34.0, y: 14.0, width: max(40.0, size.width - 48.0), height: max(40.0, size.height - 34.0))
                let zeroY = plotRect.midY
                CelestialCanvasDrawingUtilities.drawChartCoordinateGrid(
                    in: &context,
                    plotRect: plotRect,
                    horizontalDivisions: 4,
                    verticalDivisions: 4,
                    theme: theme,
                    zeroLineY: zeroY
                )

                // 绘制民用(-6°)/航海(-12°)/天文(-18°)曙暮光参考线
                let twilightBands: [(Double, Color)] = [(-6.0, theme.colors.accentGold), (-12.0, theme.colors.accentCyan), (-18.0, theme.colors.semanticViolet)]
                for (deg, color) in twilightBands {
                    let y = zeroY - CGFloat(deg / 90.0) * (plotRect.height * 0.5)
                    var band = Path()
                    band.move(to: CGPoint(x: plotRect.minX, y: y))
                    band.addLine(to: CGPoint(x: plotRect.maxX, y: y))
                    context.stroke(band, with: .color(color.opacity(0.45)), style: StrokeStyle(lineWidth: 0.9, dash: [3.0, 3.0]))
                }

                var arcPath = Path()
                for (idx, pt) in arc.enumerated() {
                    let x = plotRect.minX + CGFloat(pt.localSolarHour / 24.0) * plotRect.width
                    let y = zeroY - CGFloat(pt.altitudeDeg / 90.0) * (plotRect.height * 0.5)
                    if idx == 0 {
                        arcPath.move(to: CGPoint(x: x, y: y))
                    } else {
                        arcPath.addLine(to: CGPoint(x: x, y: y))
                    }
                }
                context.stroke(arcPath, with: .color(theme.colors.accentGold), lineWidth: 2.3)

                CelestialCanvasDrawingUtilities.drawCrispText(
                    in: &context, text: "00h", at: CGPoint(x: plotRect.minX + 8.0, y: plotRect.maxY + 11.0),
                    color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
                )
                CelestialCanvasDrawingUtilities.drawCrispText(
                    in: &context, text: "12h Noon", at: CGPoint(x: plotRect.midX, y: plotRect.maxY + 11.0),
                    color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
                )
                CelestialCanvasDrawingUtilities.drawCrispText(
                    in: &context, text: "24h", at: CGPoint(x: plotRect.maxX - 8.0, y: plotRect.maxY + 11.0),
                    color: theme.colors.inkMuted, fontSize: 8.5, design: .monospaced
                )
            }
            .frame(height: 175.0)
            .apsisInstrumentBezel(tone: .recessed, showCornerTicks: true)

            // 24 小时五段比例条
            GeometryReader { barGeo in
                let totalW = max(40.0, barGeo.size.width)
                let segments: [(Double, Color)] = [
                    (twilight.daylightHours, theme.colors.accentGold),
                    (twilight.civilTwilightHours, theme.colors.accentCyan),
                    (twilight.nauticalTwilightHours, theme.colors.semanticViolet),
                    (twilight.astronomicalTwilightHours, theme.colors.inkSecondary),
                    (twilight.trueAstronomicalNightHours, theme.colors.surfacePrimary)
                ]
                HStack(spacing: 1.0) {
                    ForEach(Array(segments.enumerated()), id: \.offset) { _, seg in
                        let w = max(0.0, totalW * CGFloat(seg.0 / 24.0))
                        Rectangle()
                            .fill(seg.1)
                            .frame(width: w, height: 14.0)
                    }
                }
                .clipShape(Capsule(style: .continuous))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: 0.8)
                }
            }
            .frame(height: 16.0)

            TelemetryGridSection(
                title: "Twilight & Night Breakdown (24h)",
                items: [
                    TelemetryItem(label: "Daylight (> -0.8°)", value: CelestialCanvasDrawingUtilities.formatHoursMinutes(twilight.daylightHours), tone: .gold),
                    TelemetryItem(label: "Civil Twilight (0° to -6°)", value: CelestialCanvasDrawingUtilities.formatHoursMinutes(twilight.civilTwilightHours), tone: .cyan),
                    TelemetryItem(label: "Nautical (-6° to -12°)", value: CelestialCanvasDrawingUtilities.formatHoursMinutes(twilight.nauticalTwilightHours), tone: .violet),
                    TelemetryItem(label: "Astronomical (-12° to -18°)", value: CelestialCanvasDrawingUtilities.formatHoursMinutes(twilight.astronomicalTwilightHours)),
                    TelemetryItem(label: "True Dark Night (< -18°)", value: CelestialCanvasDrawingUtilities.formatHoursMinutes(twilight.trueAstronomicalNightHours))
                ]
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private var horizonAzimuthAndSeasonsCard: some View {
        let milankovitch = viewModel.milankovitchComparison
        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("Milankovitch 65°N Forcing & Season Lengths")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)

            TelemetryGridSection(
                title: "65°N Ice-Age Summer Insolation Sensitivity",
                items: [
                    TelemetryItem(
                        label: "65°N Peak Summer Flux",
                        value: String(format: "%.1f", milankovitch.peakSummerMeanWattsPerSqM),
                        unit: "W/m²",
                        tone: .gold
                    ),
                    TelemetryItem(
                        label: "Delta vs. Modern Earth",
                        value: String(format: "%+.1f", milankovitch.summerForcingDeltaWattsPerSqM),
                        unit: "W/m²",
                        tone: abs(milankovitch.summerForcingDeltaWattsPerSqM) > 15.0 ? .coral : .emerald
                    ),
                    TelemetryItem(
                        label: "Seasonal Contrast Ratio",
                        value: String(format: "%.2fx", milankovitch.seasonalContrastRatio),
                        tone: .cyan
                    )
                ],
                badgeText: "MILANKOVITCH"
            )

            TelemetryGridSection(
                title: "Keplerian Season Durations (e = \(String(format: "%.4f", viewModel.orbitalEccentricity)))",
                items: viewModel.cardinalSeasons.compactMap { marker in
                    guard let days = marker.followingSeasonDurationDays else { return nil }
                    return TelemetryItem(
                        label: "\(marker.kind.displayTitle) → Next",
                        value: String(format: "%.2f", days),
                        unit: "days",
                        tone: .neutral
                    )
                }
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func seasonalDayForLocationX(_ locationX: CGFloat, canvasWidth: CGFloat) -> Double {
        let plotLeft: CGFloat = 34.0
        let plotWidth = max(40.0, canvasWidth - plotLeft - 14.0)
        let fraction = Double((locationX - plotLeft) / plotWidth)
        let clampedFrac = min(1.0, max(0.0, fraction))
        return 1.0 + clampedFrac * 364.0
    }

    private var activeFaultKey: CelestialFaultParameterKey? {
        guard let keyRaw = viewModel.activeFaultScenario?.brokenParameterKey else { return nil }
        return CelestialFaultParameterKey(rawValue: keyRaw)
    }

    private var isActiveSeasonsFault: Bool {
        activeFaultKey == .axialObliquityDeg || activeFaultKey == .analemmaObliquityEoTEnabled
    }
}
