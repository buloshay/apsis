import Foundation
import SwiftUI

/// 【职责说明】：渲染对标 Sky Guide 暗夜精密仪表美学与 Brilliant 白昼星历图清晰度的实时全天球交互星图穹顶视图。
/// 【设计模式】：复合交互画布视图（Interactive Celestial Canvas View）+ 策略坐标映射适配器。
/// 【设计原则】：遵循单一职责原则(SRP)与纯渲染职责分离规范，所有天文投影坐标与星等色彩直接消费 `ProjectedSkyDomeScene`，严禁在视图体内裸调 `Date()`。
public struct SkyDomeCanvasView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 绑定共享的天球实验室视图模型。
    @Bindable public var viewModel: CelestialLabViewModel

    @State private var lastDragTranslation: CGSize = .zero
    @State private var zoomScale: CGFloat = 1.0
    @State private var pinchBaselineScale: CGFloat?
    @State private var activeVernierDragOffsetX: CGFloat = 0.0
    @State private var vernierBaselineJD: Double?

    /// 【业务意图】：构造交互式全天球穹顶主画布视图。
    /// 【边界条件】：要求注入已初始化或正在加载的 `CelestialLabViewModel`。
    /// 【副作用说明】：无。
    public init(viewModel: CelestialLabViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染包含顶部快捷遥测条、中央 148 星与 21 星座矢量画布、浮动天体检视卡及底部 Sky Guide 式游标时间条的完整视图。
    ///
    /// - 【业务意图】：在 iPhone 393pt 窄屏与 iPad 分屏宽屏下均维持全出血星空视觉重心与无遮挡交互触控区。
    /// - 【边界条件】：所有控制按钮至少保证 44pt 最小触控热区，故障激活时叠加 `.apsisFaultBeacon` 告警信标。
    /// - 【副作用说明】：手势与按钮直接调度 `viewModel` 命令方法。
    public var body: some View {
        let scene = viewModel.skyScene
        let isSkyFaultActive = isActiveFaultVisibleInSkyDome

        VStack(spacing: theme.layout.spacingXS) {
            topInstrumentHeader(scene: scene)
                .padding(.horizontal, theme.layout.spacingSM)
                .padding(.top, theme.layout.spacingXXS)

            ZStack(alignment: .bottom) {
                GeometryReader { geometry in
                    skyProjectionCanvas(scene: scene, size: geometry.size)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .contentShape(Rectangle())
                        .gesture(skyPanGesture(canvasSize: geometry.size))
                        .simultaneousGesture(skyMagnificationGesture)
                        .simultaneousGesture(
                            SpatialTapGesture()
                                .onEnded { value in
                                    if let norm = canvasToNormalizedPoint(
                                        value.location,
                                        size: geometry.size,
                                        projection: scene.rig.projectionKind
                                    ) {
                                        viewModel.inspectCanvasTap(normalizedPoint: norm)
                                    }
                                }
                        )
                }
                .clipShape(RoundedRectangle(cornerRadius: theme.layout.radiusCard, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: theme.layout.radiusCard, style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }
                .apsisFaultBeacon(
                    isActive: isSkyFaultActive,
                    severity: .faultActive,
                    cornerRadius: theme.layout.radiusCard,
                    badgeLabel: viewModel.activeFaultScenario?.id
                )

                if let inspected = viewModel.inspectedTarget {
                    SkyDomeFloatingInspectionCard(
                        target: inspected,
                        onCenter: {
                            let coords = inspected.equatorialAimPair
                            viewModel.centerOnTarget(
                                raHours: coords.raHours,
                                decDeg: coords.decDeg,
                                label: inspected.title
                            )
                        },
                        onOpenCatalog: {
                            viewModel.isCatalogSheetPresented = true
                        },
                        onDismiss: {
                            viewModel.clearInspectedTarget()
                        }
                    )
                    .padding(.horizontal, theme.layout.spacingSM)
                    .padding(.bottom, theme.layout.spacingSM)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(
                reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.86),
                value: viewModel.inspectedTarget?.id
            )

            bottomVernierTimeScrubber(scene: scene)
                .padding(.horizontal, theme.layout.spacingSM)
                .padding(.bottom, theme.layout.spacingXS)
        }
    }

    // MARK: - 顶部仪器遥测条与图层开关

    private func topInstrumentHeader(scene: ProjectedSkyDomeScene) -> some View {
        let isCompactControls = horizontalSizeClass == .compact

        return VStack(alignment: .leading, spacing: isCompactControls ? 2.0 : theme.layout.spacingXXS) {
            if isCompactControls {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 4.0) {
                        compactLstAndAimBadges(scene: scene)
                        Spacer(minLength: 2.0)
                        quickCardinalAimButtons
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 3.0) {
                        compactLstAndAimBadges(scene: scene)
                        quickCardinalAimButtons
                    }
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 3.0) {
                        compactProjectionMenu(current: scene.rig.projectionKind)
                        layerTogglePillGroup(scene: scene, compact: true)
                        Spacer(minLength: 0.0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 2.0) {
                        HStack(spacing: 4.0) {
                            compactProjectionMenu(current: scene.rig.projectionKind)
                            linesTogglePill(scene: scene, compact: true)
                            gridsTogglePill(scene: scene, compact: true)
                        }
                        HStack(spacing: 4.0) {
                            messierTogglePill(scene: scene, compact: true)
                            refractionTogglePill(compact: true)
                        }
                    }
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: theme.layout.spacingXS) {
                        lstAndAimBadges(scene: scene)
                        Spacer(minLength: theme.layout.spacingXS)
                        quickSkyToolbarButtons
                    }

                    HStack(spacing: theme.layout.spacingXS) {
                        compactLstAndAimBadges(scene: scene)
                        Spacer(minLength: theme.layout.spacingXS)
                        quickSkyToolbarButtons
                    }

                    VStack(alignment: .leading, spacing: 6.0) {
                        HStack(spacing: theme.layout.spacingXS) {
                            lstAndAimBadges(scene: scene)
                            Spacer(minLength: 0.0)
                        }
                        quickSkyToolbarButtons
                    }
                }

                HStack(spacing: 6.0) {
                    projectionModeStrip(current: scene.rig.projectionKind, compact: false)
                    Spacer(minLength: 4.0)
                    layerTogglePillGroup(scene: scene, compact: false)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func layerTogglePillGroup(scene: ProjectedSkyDomeScene, compact: Bool) -> some View {
        HStack(spacing: compact ? 2.0 : 4.0) {
            linesTogglePill(scene: scene, compact: compact)
            gridsTogglePill(scene: scene, compact: compact)
            messierTogglePill(scene: scene, compact: compact)
            refractionTogglePill(compact: compact)
        }
    }

    private func linesTogglePill(scene: ProjectedSkyDomeScene, compact: Bool) -> some View {
        layerTogglePill(
            title: "Lines",
            systemImage: "point.3.connected.trianglepath.dotted",
            isOn: scene.rig.showConstellationLines,
            compact: compact
        ) {
            viewModel.toggleConstellationLines()
        }
    }

    private func gridsTogglePill(scene: ProjectedSkyDomeScene, compact: Bool) -> some View {
        layerTogglePill(
            title: "Grids",
            systemImage: "grid.circle",
            isOn: scene.rig.showEclipticAndEquatorialGrid,
            compact: compact
        ) {
            viewModel.toggleEclipticAndEquatorialGrid()
        }
    }

    private func messierTogglePill(scene: ProjectedSkyDomeScene, compact: Bool) -> some View {
        layerTogglePill(
            title: "Messier",
            systemImage: "aqi.medium",
            isOn: scene.rig.showDeepSkyCatalog,
            compact: compact
        ) {
            viewModel.toggleDeepSkyCatalog()
        }
    }

    private func refractionTogglePill(compact: Bool) -> some View {
        layerTogglePill(
            title: viewModel.atmosphericRefractionEnabled ? "Air" : "Vacuum",
            systemImage: "humidity",
            isOn: viewModel.atmosphericRefractionEnabled,
            accentTone: viewModel.atmosphericRefractionEnabled ? .cyan : .coral,
            compact: compact
        ) {
            viewModel.toggleAtmosphericRefraction()
        }
    }

    private func compactLstAndAimBadges(scene: ProjectedSkyDomeScene) -> some View {
        let normalizedH = ((scene.localSiderealTimeHours.truncatingRemainder(dividingBy: 24.0)) + 24.0)
            .truncatingRemainder(dividingBy: 24.0)
        let totalMinutes = Int((normalizedH * 60.0).rounded()) % (24 * 60)
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        let compactLST = String(format: "%02d:%02d", hours, mins)
        let compactAIM = String(
            format: "%.0f°%@ %+.0f°",
            scene.rig.skyAimAzimuthDeg,
            SkyInspectedTarget.compassCardinalAbbrev(forAzimuthDeg: scene.rig.skyAimAzimuthDeg),
            scene.rig.skyAimAltitudeDeg
        )
        return HStack(spacing: 6.0) {
            HStack(spacing: 4.0) {
                Circle()
                    .fill(theme.colors.accentGoldReadable)
                    .frame(width: 6.0, height: 6.0)
                Text("LST")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
                Text(compactLST)
                    .apsisTextStyle(.telemetryValue, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)

            Rectangle()
                .fill(theme.colors.borderHairline)
                .frame(width: 1.0, height: 14.0)

            HStack(spacing: 4.0) {
                Circle()
                    .fill(theme.colors.accentCyanReadable)
                    .frame(width: 6.0, height: 6.0)
                Text(compactAIM)
                    .apsisTextStyle(.telemetryValue, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 6.0)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.surfacePrimary)
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Local Sidereal Time \(compactLST), Aim \(compactAIM)")
    }

    private var quickCardinalAimButtons: some View {
        HStack(spacing: 2.0) {
            Button {
                viewModel.setSkyAim(azimuthDeg: 0.0, altitudeDeg: abs(viewModel.rig.observerLatitudeDeg), label: "North Pole")
            } label: {
                Text("N")
                    .apsisTextStyle(.telemetryValue, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Aim Toward North Celestial Pole")

            Button {
                viewModel.setSkyAim(azimuthDeg: 180.0, altitudeDeg: 45.0, label: "South Meridian")
            } label: {
                Text("S")
                    .apsisTextStyle(.telemetryValue, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Aim Toward South Meridian")
        }
    }

    private func compactProjectionMenu(current: SkyProjectionKind) -> some View {
        Menu {
            ForEach(SkyProjectionKind.allCases, id: \.self) { kind in
                Button {
                    viewModel.setProjection(kind)
                } label: {
                    if kind == current {
                        Label(kind.displayTitle, systemImage: "checkmark")
                    } else {
                        Text(kind.displayTitle)
                    }
                }
            }
        } label: {
            HStack(spacing: 3.0) {
                Text(shortProjectionLabel(for: current))
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8.5, weight: .bold))
            }
            .foregroundStyle(theme.colors.onAccentInk)
            .padding(.horizontal, 7.0)
            .frame(minHeight: 32.0)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.accentCyanReadable)
            }
            .frame(
                minWidth: theme.layout.minimumTouchTarget,
                minHeight: theme.layout.minimumTouchTarget
            )
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Sky Projection Mode \(current.displayTitle)")
    }

    private func lstAndAimBadges(scene: ProjectedSkyDomeScene) -> some View {
        let aimValue = String(
            format: "%.0f° %@ · %+.0f°",
            scene.rig.skyAimAzimuthDeg,
            SkyInspectedTarget.compassCardinalAbbrev(forAzimuthDeg: scene.rig.skyAimAzimuthDeg),
            scene.rig.skyAimAltitudeDeg
        )
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 6.0) {
                TelemetryReadoutBadge(
                    label: "LST",
                    value: AngleHelper.formatHMS(scene.localSiderealTimeHours),
                    tone: .gold,
                    systemImage: "clock",
                    layoutStyle: .compactInline
                )

                TelemetryReadoutBadge(
                    label: "AIM",
                    value: aimValue,
                    tone: .cyan,
                    systemImage: "location.north.circle",
                    layoutStyle: .compactInline
                )
            }

            HStack(spacing: 6.0) {
                TelemetryReadoutBadge(
                    label: "LST",
                    value: AngleHelper.formatHMS(scene.localSiderealTimeHours),
                    tone: .gold,
                    systemImage: "clock",
                    layoutStyle: .stackedCard
                )

                TelemetryReadoutBadge(
                    label: "AIM",
                    value: aimValue,
                    tone: .cyan,
                    systemImage: "location.north.circle",
                    layoutStyle: .stackedCard
                )
            }
        }
    }

    private var quickSkyToolbarButtons: some View {
        HStack(spacing: 6.0) {
            Button {
                viewModel.isCatalogSheetPresented = true
            } label: {
                HStack(spacing: 5.0) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13.0, weight: .semibold))
                    Text("Targets")
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary, clampDynamicType: true)
                }
                .padding(.horizontal, 11.0)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search Star and Messier Catalog")
            .accessibilityIdentifier("apsis.celestial.skyCatalogButton")

            Button {
                viewModel.setSkyAim(azimuthDeg: 0.0, altitudeDeg: abs(viewModel.rig.observerLatitudeDeg), label: "North Pole")
            } label: {
                Text("N")
                    .apsisTextStyle(.telemetryValue, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Aim Toward North Celestial Pole")

            Button {
                viewModel.setSkyAim(azimuthDeg: 180.0, altitudeDeg: 45.0, label: "South Meridian")
            } label: {
                Text("S")
                    .apsisTextStyle(.telemetryValue, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Aim Toward South Meridian")
        }
    }

    private func projectionModeStrip(current: SkyProjectionKind, compact: Bool = false) -> some View {
        HStack(spacing: 2.0) {
            ForEach(SkyProjectionKind.allCases, id: \.self) { (kind: SkyProjectionKind) in
                let isSelected = current == kind
                let labelTitle = shortProjectionLabel(for: kind)

                Button {
                    viewModel.setProjection(kind)
                } label: {
                    Text(labelTitle)
                        .font(.system(size: compact ? 9.2 : 10.0, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .dynamicTypeSize(.xSmall ... .accessibility2)
                        .padding(.horizontal, compact ? 5.5 : 7.0)
                        .frame(minHeight: 34.0)
                        .background {
                            Capsule(style: .continuous)
                                .fill(isSelected ? theme.colors.accentCyanReadable : theme.colors.surfacePrimary)
                        }
                        .padding(.vertical, 5.0)
                        .frame(
                            minWidth: theme.layout.minimumTouchTarget,
                            minHeight: theme.layout.minimumTouchTarget
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(kind.displayTitle)
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .padding(2.5)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.surfaceElevated)
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }
        }
    }

    private func shortProjectionLabel(for kind: SkyProjectionKind) -> String {
        switch kind {
        case .stereographic: return "Stereo"
        case .orthographic: return "Ortho"
        case .equirectangular: return "Equirect"
        }
    }

    private func layerTogglePill(
        title: String,
        systemImage: String,
        isOn: Bool,
        accentTone: TelemetryTone = .cyan,
        compact: Bool = false,
        action: @escaping @MainActor () -> Void
    ) -> some View {
        let pair = accentTone.colorPair(in: theme)
        return Button {
            action()
        } label: {
            HStack(spacing: compact ? 2.0 : 3.5) {
                Image(systemName: systemImage)
                    .font(.system(size: compact ? 9.2 : 10.0, weight: .semibold))
                Text(title)
                    .font(.system(size: compact ? 9.2 : 10.0, weight: .semibold, design: .monospaced))
                    .foregroundStyle(isOn ? pair.readable : theme.colors.inkMuted)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .dynamicTypeSize(.xSmall ... .accessibility2)
            }
            .padding(.horizontal, compact ? 4.2 : 7.0)
            .frame(minHeight: 32.0)
            .background {
                Capsule(style: .continuous)
                    .fill(isOn ? pair.vivid.opacity(theme.isDark ? 0.16 : 0.12) : theme.colors.surfacePrimary)
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(
                                isOn ? pair.vivid.opacity(0.55) : theme.colors.borderHairline,
                                lineWidth: theme.layout.hairlineWidth
                            )
                    }
            }
            .frame(
                minWidth: theme.layout.minimumTouchTarget,
                minHeight: theme.layout.minimumTouchTarget
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Toggle \(title)")
        .accessibilityValue(isOn ? "On" : "Off")
    }

    // MARK: - 全天球 148 亮星 + 21 星座 + 13 梅西耶 + 日月行星画布

    private func skyProjectionCanvas(scene: ProjectedSkyDomeScene, size: CGSize) -> some View {
        Canvas(rendersAsynchronously: false) { context, canvasSize in
            guard canvasSize.width > 40.0, canvasSize.height > 40.0 else { return }
            let geometry = SkyCanvasViewportGeometry(
                size: canvasSize,
                projection: scene.rig.projectionKind,
                zoomScale: zoomScale
            )

            let compassCardinals = viewModel.projectedCompassCardinals()
            let equirectAltTicks = scene.rig.projectionKind == .equirectangular
                ? viewModel.projectedEquirectangularAltitudeTicks()
                : []
            let constellationSegments: [(CGPoint, CGPoint)] = scene.rig.showConstellationLines
                ? scene.constellations.flatMap { figure in
                    figure.visibleSegments.compactMap { segment -> (CGPoint, CGPoint)? in
                        guard segment.isAboveHorizon else { return nil }
                        let p1 = geometry.canvasPoint(for: segment.fromPoint)
                        let p2 = geometry.canvasPoint(for: segment.toPoint)
                        guard hypot(p2.x - p1.x, p2.y - p1.y) < geometry.maxSpan * 0.72 else { return nil }
                        return (p1, p2)
                    }
                }
                : []
            let allPrimaryCurvePoints: [CGPoint] = collectPrimaryCurvePoints(
                geometry: geometry,
                scene: scene
            )

            // Priority 1: 统一预置罗盘方位、亮星圆盘、梅西耶图标与太阳系天体圆盘碰撞包围盒
            var occupiedLabels = precomputedSeedOccupiedRects(
                geometry: geometry,
                scene: scene,
                compassCardinals: compassCardinals,
                equirectAltTicks: equirectAltTicks
            )

            // 1. 天穹大气深空渐变或档案羊皮纸基底及地平暗区
            drawSkyApertureBackground(
                in: &context,
                geometry: geometry,
                scene: scene,
                equirectAltTicks: equirectAltTicks
            )

            // 2. 在可视穹顶圆盘/全景矩框内裁剪天体渲染区并依优先级排布文字标注
            context.drawLayer { clippedContext in
                clippedContext.clip(to: geometry.aperturePath)

                // 2a. 绘制银道发光微尘星云带、辅助坐标网格线与 21 座星座骨架连线
                drawGalacticMilkyWayBand(in: &clippedContext, geometry: geometry, scene: scene)
                drawSkyGridCurves(in: &clippedContext, geometry: geometry, scene: scene)
                drawConstellationSegments(in: &clippedContext, geometry: geometry, scene: scene)

                // 2b. 绘制梅西耶图标与 148 颗亮星光斑（确保天体图形位于标签下方，再统一按优先级落字）
                drawMessierSymbols(in: &clippedContext, geometry: geometry, scene: scene)
                drawProjectedStarBodies(in: &clippedContext, geometry: geometry, scene: scene)

                // 2c. Priority 2: 太阳、月球及五大行星圆盘及多邻域防碰撞胶囊
                drawSolarSystemBodies(
                    in: &clippedContext,
                    geometry: geometry,
                    scene: scene,
                    avoidCurvePoints: allPrimaryCurvePoints,
                    avoidSegments: constellationSegments,
                    occupiedLabels: &occupiedLabels
                )

                // 2d. Priority 3: 一等导航亮星与北极星名称（避让全部大圆弧线、本初子午线及星座连线）
                drawProjectedStarLabels(
                    in: &clippedContext,
                    geometry: geometry,
                    scene: scene,
                    avoidCurvePoints: allPrimaryCurvePoints,
                    avoidSegments: constellationSegments,
                    occupiedLabels: &occupiedLabels
                )

                // 2e. Priority 4: 梅西耶深空编号（避让全部大圆弧线及星座连线）
                drawMessierLabels(
                    in: &clippedContext,
                    geometry: geometry,
                    scene: scene,
                    avoidCurvePoints: allPrimaryCurvePoints,
                    avoidSegments: constellationSegments,
                    occupiedLabels: &occupiedLabels
                )

                // 2f. Priority 5: 网格大圆曲线标注（ECLIPTIC / CELESTIAL EQUATOR / HORIZON）
                drawSkyGridCurveLabels(
                    in: &clippedContext,
                    geometry: geometry,
                    scene: scene,
                    allPrimaryCurvePoints: allPrimaryCurvePoints,
                    constellationSegments: constellationSegments,
                    occupiedLabels: &occupiedLabels
                )

                // 2g. Priority 6: 21 座星座标签（共享全图已占区并避让主曲线与星座连线、强制落入 domeRadius - 10pt 内）
                drawConstellationAndAnchorLabels(
                    in: &clippedContext,
                    geometry: geometry,
                    scene: scene,
                    allPrimaryCurvePoints: allPrimaryCurvePoints,
                    constellationSegments: constellationSegments,
                    occupiedLabels: &occupiedLabels
                )
            }

            // 3. 描边表圈、方位角罗盘刻痕与天顶十字准星
            drawDomeApertureBezelAndCompass(
                in: &context,
                geometry: geometry,
                scene: scene,
                compassCardinals: compassCardinals
            )
        }
    }

    private func drawSkyApertureBackground(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene,
        equirectAltTicks: [(altitudeDeg: Int, normalizedPoint: Vector2D)]
    ) {
        if scene.rig.projectionKind == .equirectangular {
            let rect = geometry.equirectRect
            let horizonY = rect.midY
            let skyRect = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height * 0.5)
            let groundRect = CGRect(x: rect.minX, y: horizonY, width: rect.width, height: rect.height * 0.5)

            let skyTop = theme.isDark ? Color(apsisHex: "#060913") : Color(apsisHex: "#FBF8F1")
            let skyHorizon = theme.isDark ? Color(apsisHex: "#0F1B33") : Color(apsisHex: "#EDE6D6")
            context.fill(
                Path(skyRect),
                with: .linearGradient(
                    Gradient(colors: [skyTop, skyHorizon]),
                    startPoint: CGPoint(x: rect.midX, y: skyRect.minY),
                    endPoint: CGPoint(x: rect.midX, y: skyRect.maxY)
                )
            )

            let groundFill = theme.isDark
                ? Color(apsisHex: "#0B111E").opacity(0.92)
                : Color(apsisHex: "#DFD7C4").opacity(0.68)
            context.fill(Path(groundRect), with: .color(groundFill))

            // 消费领域门面策略统一解算的高地平网格刻线（消除视图内部手写投影比例式）
            for tick in equirectAltTicks {
                let y = geometry.canvasPoint(for: tick.normalizedPoint).y
                var line = Path()
                line.move(to: CGPoint(x: rect.minX, y: y))
                line.addLine(to: CGPoint(x: rect.maxX, y: y))
                let isHorizon = tick.altitudeDeg == 0
                context.stroke(
                    line,
                    with: .color(isHorizon ? theme.colors.semanticEmerald.opacity(0.75) : theme.colors.gridReticle.opacity(0.42)),
                    style: StrokeStyle(lineWidth: isHorizon ? 1.4 : 0.7, dash: isHorizon ? [] : [4.0, 5.0])
                )
                let label = isHorizon ? "HORIZON 0°" : String(format: "%+d°", tick.altitudeDeg)
                CelestialCanvasDrawingUtilities.drawCrispText(
                    in: &context,
                    text: label,
                    at: CGPoint(x: rect.minX + 8.0, y: y - 7.0),
                    color: isHorizon ? theme.colors.semanticEmeraldReadable : theme.colors.inkMuted,
                    fontSize: 9.0,
                    weight: .semibold,
                    design: .monospaced,
                    anchor: .leading
                )
            }
        } else {
            let cardBacking = theme.isDark ? Color(apsisHex: "#060913") : theme.colors.surfaceElevated
            context.fill(Path(CGRect(origin: .zero, size: geometry.size)), with: .color(cardBacking))
            let domeRect = geometry.circularDomeRect
            let center = geometry.center
            let innerColor = theme.isDark ? Color(apsisHex: "#0C152B") : Color(apsisHex: "#FFFDF7")
            let outerColor = theme.isDark ? Color(apsisHex: "#060913") : Color(apsisHex: "#EAE3D3")
            context.fill(
                geometry.aperturePath,
                with: .radialGradient(
                    Gradient(colors: [innerColor, outerColor]),
                    center: center,
                    startRadius: 8.0,
                    endRadius: domeRect.width * 0.52
                )
            )
        }
    }

    private func drawGalacticMilkyWayBand(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene
    ) {
        let galacticCurves = scene.gridCurves.filter { $0.kind == .galacticPlane }
        guard !galacticCurves.isEmpty else { return }

        let isCompact = geometry.isCompactDome
        let outerWidth: CGFloat = isCompact ? 34.0 : 54.0
        let midWidth: CGFloat = isCompact ? 18.0 : 28.0
        let coreWidth: CGFloat = isCompact ? 6.5 : 10.5

        let outerColor = theme.isDark
            ? Color(apsisHex: "#1E3F7A").opacity(0.24)
            : Color(apsisHex: "#8D7F68").opacity(0.08)
        let midColor = theme.isDark
            ? Color(apsisHex: "#3B6CB8").opacity(0.22)
            : Color(apsisHex: "#A4957A").opacity(0.08)
        let coreColor = theme.isDark
            ? Color(apsisHex: "#88B6FF").opacity(0.16)
            : theme.colors.borderHairline.opacity(0.24)

        var prng = SplitMix64Generator(seed: 2026_0913)
        for curve in galacticCurves {
            for polyline in curve.polylines where polyline.count >= 2 {
                var spinePath = Path()
                var canvasPoints: [CGPoint] = []
                canvasPoints.reserveCapacity(polyline.count)
                for (idx, pt) in polyline.enumerated() {
                    let canvasPt = geometry.canvasPoint(for: pt.normalizedPoint)
                    canvasPoints.append(canvasPt)
                    if idx == 0 {
                        spinePath.move(to: canvasPt)
                    } else {
                        spinePath.addLine(to: canvasPt)
                    }
                }
                context.drawLayer { layer in
                    layer.addFilter(.blur(radius: isCompact ? 9.0 : 14.0))
                    layer.stroke(spinePath, with: .color(outerColor), style: StrokeStyle(lineWidth: outerWidth, lineCap: .round, lineJoin: .round))
                    layer.stroke(spinePath, with: .color(midColor), style: StrokeStyle(lineWidth: midWidth, lineCap: .round, lineJoin: .round))
                    layer.stroke(spinePath, with: .color(coreColor), style: StrokeStyle(lineWidth: coreWidth, lineCap: .round, lineJoin: .round))
                }

                // 确定性沿银道脊线散布微妙微尘背景星云光斑，增强暗夜纵深质感而不干扰前景星名
                if theme.isDark && canvasPoints.count >= 3 {
                    let step = max(1, canvasPoints.count / 24)
                    for pIdx in stride(from: 1, to: canvasPoints.count - 1, by: step) {
                        let basePt = canvasPoints[pIdx]
                        let tanVec = CGPoint(
                            x: canvasPoints[pIdx + 1].x - canvasPoints[pIdx - 1].x,
                            y: canvasPoints[pIdx + 1].y - canvasPoints[pIdx - 1].y
                        )
                        let tanLen = max(1.0, hypot(tanVec.x, tanVec.y))
                        let normal = CGPoint(x: -tanVec.y / tanLen, y: tanVec.x / tanLen)
                        for _ in 0..<4 {
                            let lateral = (prng.nextUnitDouble() * 2.0 - 1.0) * Double(outerWidth * 0.42)
                            let along = (prng.nextUnitDouble() * 2.0 - 1.0) * 9.0
                            let moteX = basePt.x + normal.x * CGFloat(lateral) + (tanVec.x / tanLen) * CGFloat(along)
                            let moteY = basePt.y + normal.y * CGFloat(lateral) + (tanVec.y / tanLen) * CGFloat(along)
                            let motePt = CGPoint(x: moteX, y: moteY)
                            guard geometry.containsPointInAperture(motePt, margin: 4.0) else { continue }
                            let r = CGFloat(0.55 + prng.nextUnitDouble() * 0.65)
                            let alpha = 0.22 + prng.nextUnitDouble() * 0.28
                            let rect = CGRect(x: motePt.x - r, y: motePt.y - r, width: r * 2.0, height: r * 2.0)
                            context.fill(Path(ellipseIn: rect), with: .color(theme.colors.starBlueWhite.opacity(alpha)))
                        }
                    }
                }
            }
        }
    }

    private func drawSkyGridCurves(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene
    ) {
        for curve in scene.gridCurves where curve.kind != .galacticPlane {
            let style = gridCurveStyle(for: curve.kind)
            for polyline in curve.polylines where polyline.count >= 2 {
                var path = Path()
                var started = false
                for pt in polyline {
                    let canvasPt = geometry.canvasPoint(for: pt.normalizedPoint)
                    if !started {
                        path.move(to: canvasPt)
                        started = true
                    } else {
                        path.addLine(to: canvasPt)
                    }
                }
                context.stroke(path, with: .color(style.color), style: style.stroke)
            }
        }
    }

    private func collectPrimaryCurvePoints(
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene
    ) -> [CGPoint] {
        var points: [CGPoint] = []
        for curve in scene.gridCurves
        where curve.kind == .eclipticPlane
            || curve.kind == .celestialEquator
            || curve.kind == .horizonRing
            || curve.kind == .localMeridian {
            for polyline in curve.polylines where polyline.count >= 2 {
                let step = max(1, polyline.count / 44)
                for pIdx in stride(from: 0, to: polyline.count, by: step) where polyline[pIdx].altitudeDeg > -12.0 {
                    let sPt = geometry.canvasPoint(for: polyline[pIdx].normalizedPoint)
                    if geometry.containsPointInAperture(sPt, margin: 2.0) {
                        points.append(sPt)
                    }
                }
            }
        }
        return points
    }

    private func drawSkyGridCurveLabels(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene,
        allPrimaryCurvePoints: [CGPoint],
        constellationSegments: [(CGPoint, CGPoint)],
        occupiedLabels: inout [OccupiedDomeLabelRect]
    ) {
        let isCompact = geometry.isCompactDome
        let fontSize: CGFloat = isCompact ? 7.5 : 8.5
        let rimMargin: CGFloat = isCompact ? 7.0 : 10.0
        let boundsMargin: CGFloat = isCompact ? 7.0 : 10.0
        let inflation: CGFloat = isCompact ? -1.5 : -2.5
        let perpDist: CGFloat = isCompact ? 11.5 : 13.5
        let dyStep: CGFloat = isCompact ? 11.5 : 13.5
        let dxStep: CGFloat = isCompact ? 18.0 : 22.0
        let meridianMinGap: CGFloat = isCompact ? 4.0 : 5.0
        let fallbackOffsets: [CGPoint] = [
            CGPoint(x: 0.0, y: -dyStep),
            CGPoint(x: 0.0, y: dyStep),
            CGPoint(x: -dxStep, y: -dyStep),
            CGPoint(x: dxStep, y: -dyStep),
            CGPoint(x: -dxStep, y: dyStep),
            CGPoint(x: dxStep, y: dyStep),
            CGPoint(x: 0.0, y: -(dyStep * 1.65)),
            CGPoint(x: 0.0, y: dyStep * 1.65)
        ]

        let targetCurves = scene.gridCurves.filter {
            $0.kind == .eclipticPlane || $0.kind == .celestialEquator || $0.kind == .horizonRing
        }

        for curve in targetCurves {
            let style = gridCurveStyle(for: curve.kind)
            let tagText = curve.label.uppercased()
            let resolved = context.resolve(
                Text(tagText)
                    .font(.system(size: fontSize, weight: .bold, design: .monospaced))
                    .foregroundColor(style.labelColor)
            )
            let measured = resolved.measure(in: CGSize(width: 240.0, height: 32.0))
            let boxSize = CGSize(
                width: measured.width + (isCompact ? 4.0 : 6.0),
                height: measured.height + (isCompact ? 2.0 : 4.0)
            )

            // 沿折线等距采样多个可见候选锚点，优先选择地平线上方、远离中央子午线且居于孔径内侧的弧段
            var scoredAnchors: [(point: CGPoint, normal: CGPoint, score: Double)] = []
            for polyline in curve.polylines where polyline.count >= 4 {
                let projectedPoly = polyline.map { geometry.canvasPoint(for: $0.normalizedPoint) }
                let step = max(1, polyline.count / 24)
                let lastIdx = polyline.count - 1
                var indices = Array(stride(from: 0, through: lastIdx, by: step))
                if indices.last != lastIdx {
                    indices.append(lastIdx)
                }
                for idx in indices {
                    let pt = polyline[idx]
                    guard pt.altitudeDeg > -10.0 else { continue }
                    let canvasPt = projectedPoly[idx]
                    guard geometry.containsPointInAperture(canvasPt, margin: 4.0),
                          geometry.visibleViewportBounds.contains(canvasPt) else { continue }

                    let prevPt = projectedPoly[max(0, idx - 1)]
                    let nextPt = projectedPoly[min(lastIdx, idx + 1)]
                    let tx = nextPt.x - prevPt.x
                    let ty = nextPt.y - prevPt.y
                    let tLen = hypot(tx, ty)
                    let normal = tLen > 1e-3
                        ? CGPoint(x: -ty / tLen, y: tx / tLen)
                        : CGPoint(x: 0.0, y: -1.0)

                    let frac = Double(idx) / Double(max(1, lastIdx))
                    let midArcBonus = 1.0 - abs(frac - 0.52)
                    let aboveBonus = pt.altitudeDeg >= -0.5 ? 2.0 : 0.0
                    let interiorBonus: Double
                    if let domeRadius = geometry.domeRadiusForLabels {
                        let distRatio = Double(hypot(canvasPt.x - geometry.center.x, canvasPt.y - geometry.center.y) / max(1.0, domeRadius))
                        interiorBonus = curve.kind == .horizonRing ? 0.5 : max(0.0, 1.2 - distRatio)
                    } else {
                        interiorBonus = 0.5
                    }
                    let meridianPenalty: Double
                    if geometry.domeCenterForLabels != nil {
                        let meridianDist = abs(canvasPt.x - geometry.center.x)
                        let safeHalfWidth = boxSize.width * 0.5 + (isCompact ? 10.0 : 14.0)
                        meridianPenalty = meridianDist < safeHalfWidth ? -3.5 : min(0.8, Double(meridianDist) / 140.0)
                    } else {
                        meridianPenalty = 0.0
                    }
                    scoredAnchors.append((canvasPt, normal, aboveBonus + interiorBonus + midArcBonus + meridianPenalty))
                }
            }
            scoredAnchors.sort { $0.score > $1.score }

            var chosenPlacement: (center: CGPoint, rect: CGRect)?
            // 三层逐级回退：Tier 0 避开子午线+全曲线+星座线段；Tier 1 避开子午线+全曲线；Tier 2 仅避开已占位标签
            for tier in 0...2 {
                for anchorEntry in scoredAnchors {
                    var candidateCenters: [CGPoint] = [
                        CGPoint(x: anchorEntry.point.x + anchorEntry.normal.x * perpDist,
                                y: anchorEntry.point.y + anchorEntry.normal.y * perpDist),
                        CGPoint(x: anchorEntry.point.x - anchorEntry.normal.x * perpDist,
                                y: anchorEntry.point.y - anchorEntry.normal.y * perpDist),
                        CGPoint(x: anchorEntry.point.x + anchorEntry.normal.x * (perpDist * 1.4),
                                y: anchorEntry.point.y + anchorEntry.normal.y * (perpDist * 1.4)),
                        CGPoint(x: anchorEntry.point.x - anchorEntry.normal.x * (perpDist * 1.4),
                                y: anchorEntry.point.y - anchorEntry.normal.y * (perpDist * 1.4))
                    ]
                    for offset in fallbackOffsets {
                        candidateCenters.append(CGPoint(x: anchorEntry.point.x + offset.x, y: anchorEntry.point.y + offset.y))
                    }

                    for proposed in candidateCenters {
                        guard let clamped = SkyConstellationLabelPlacement.clampedLabelPlacement(
                            proposedCenter: proposed,
                            size: boxSize,
                            apertureBounds: geometry.labelClampingBounds,
                            domeCenter: geometry.domeCenterForLabels,
                            domeRadius: geometry.domeRadiusForLabels,
                            rimMargin: rimMargin,
                            boundsMargin: boundsMargin,
                            maxRadialNudge: isCompact ? 18.0 : 16.0
                        ) else {
                            continue
                        }
                        if occupiedLabels.contains(where: { $0.rect.insetBy(dx: inflation, dy: inflation).intersects(clamped.rect) }) {
                            continue
                        }
                        if tier <= 1 {
                            if geometry.domeCenterForLabels != nil {
                                let crossesMeridian = clamped.rect.maxX >= (geometry.center.x - meridianMinGap)
                                    && clamped.rect.minX <= (geometry.center.x + meridianMinGap)
                                if crossesMeridian {
                                    continue
                                }
                            }
                            let minCurveGap: CGFloat = tier == 0 ? 2.8 : 2.0
                            let touchesAnyCurve = allPrimaryCurvePoints.contains { pt in
                                let dx = max(clamped.rect.minX - pt.x, 0.0, pt.x - clamped.rect.maxX)
                                let dy = max(clamped.rect.minY - pt.y, 0.0, pt.y - clamped.rect.maxY)
                                return hypot(dx, dy) < minCurveGap
                            }
                            if touchesAnyCurve {
                                continue
                            }
                        }
                        if tier == 0 && !constellationSegments.isEmpty {
                            if SkyConstellationLabelPlacement.rect(clamped.rect.insetBy(dx: -1.5, dy: -1.5), intersectsAnySegment: constellationSegments) {
                                continue
                            }
                        }
                        chosenPlacement = clamped
                        break
                    }
                    if chosenPlacement != nil { break }
                }
                if chosenPlacement != nil { break }
            }

            if let placed = chosenPlacement {
                occupiedLabels.append(OccupiedDomeLabelRect(rect: placed.rect, ownerKey: nil))
                let haloRect = placed.rect.insetBy(dx: -1.0, dy: -0.5)
                let skyHaloTint = theme.isDark ? Color(apsisHex: "#091020") : theme.colors.canvasVoid
                context.fill(
                    Path(roundedRect: haloRect, cornerRadius: 3.5),
                    with: .color(skyHaloTint.opacity(theme.isDark ? 0.80 : 0.82))
                )
                context.draw(resolved, at: placed.center, anchor: .center)
            }
        }
    }

    private func gridCurveStyle(for kind: SkyGridCurveKind) -> (color: Color, labelColor: Color, stroke: StrokeStyle) {
        switch kind {
        case .horizonRing:
            return (
                theme.colors.semanticEmerald.opacity(theme.isDark ? 0.72 : 0.85),
                theme.colors.semanticEmeraldReadable,
                StrokeStyle(lineWidth: 1.5, lineCap: .round)
            )
        case .eclipticPlane:
            return (
                theme.colors.accentGold.opacity(theme.isDark ? 0.72 : 0.82),
                theme.colors.accentGoldReadable,
                StrokeStyle(lineWidth: 1.25, lineCap: .round, dash: [6.0, 4.0])
            )
        case .celestialEquator:
            return (
                theme.colors.accentCyan.opacity(theme.isDark ? 0.62 : 0.72),
                theme.colors.accentCyanReadable,
                StrokeStyle(lineWidth: 1.1, lineCap: .round)
            )
        case .localMeridian:
            return (
                theme.colors.semanticViolet.opacity(theme.isDark ? 0.42 : 0.52),
                theme.colors.semanticVioletReadable,
                StrokeStyle(lineWidth: 0.9, dash: [4.0, 4.0])
            )
        case .altitudeParallel, .declinationCircle:
            return (
                theme.colors.gridReticle.opacity(theme.isDark ? 0.48 : 0.65),
                theme.colors.inkMuted,
                StrokeStyle(lineWidth: 0.75, dash: [2.5, 4.5])
            )
        case .galacticPlane:
            return (
                theme.colors.accentCyan.opacity(theme.isDark ? 0.20 : 0.14),
                theme.colors.inkSecondary,
                StrokeStyle(lineWidth: 0.85, dash: [6.0, 6.0])
            )
        }
    }

    private func drawConstellationSegments(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene
    ) {
        let aboveColor = theme.isDark
            ? theme.colors.accentCyan.opacity(0.46)
            : theme.colors.accentCyanReadable.opacity(0.48)
        let belowColor = theme.colors.inkMuted.opacity(theme.isDark ? 0.16 : 0.22)

        for figure in scene.constellations {
            var abovePath = Path()
            var belowPath = Path()
            for segment in figure.visibleSegments {
                let p1 = geometry.canvasPoint(for: segment.fromPoint)
                let p2 = geometry.canvasPoint(for: segment.toPoint)
                // 防止极大放大或投影边缘畸变线贯穿全画布
                guard hypot(p2.x - p1.x, p2.y - p1.y) < geometry.maxSpan * 0.72 else { continue }
                if segment.isAboveHorizon {
                    abovePath.move(to: p1)
                    abovePath.addLine(to: p2)
                } else {
                    belowPath.move(to: p1)
                    belowPath.addLine(to: p2)
                }
            }
            if !abovePath.isEmpty {
                context.stroke(abovePath, with: .color(aboveColor), lineWidth: 1.1)
            }
            if !belowPath.isEmpty {
                context.stroke(
                    belowPath,
                    with: .color(belowColor),
                    style: StrokeStyle(lineWidth: 0.85, dash: [3.0, 4.0])
                )
            }
        }
    }

    private func drawMessierSymbols(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene
    ) {
        let selectedID: String?
        if case .messier(let selected) = viewModel.inspectedTarget {
            selectedID = selected.id
        } else {
            selectedID = nil
        }

        for obj in scene.deepSkyObjects {
            let pt = geometry.canvasPoint(for: obj.projectedPoint.normalizedPoint)
            guard geometry.containsMessierInRim(pt) else { continue }
            let isAbove = obj.horizontal.apparentAltitudeDeg >= 0.0
            let isSelected = obj.id == selectedID
            let baseColor = theme.colors.semanticVioletReadable.opacity(isAbove ? 0.90 : 0.34)
            let fillColor = theme.colors.semanticViolet.opacity(isAbove ? 0.20 : 0.08)

            switch obj.entry.objectKind {
            case .spiralGalaxy, .ellipticalGalaxy:
                let rect = CGRect(x: pt.x - 6.5, y: pt.y - 3.8, width: 13.0, height: 7.6)
                context.fill(Path(ellipseIn: rect), with: .color(fillColor))
                context.stroke(Path(ellipseIn: rect), with: .color(baseColor), lineWidth: 1.1)
            case .globularCluster:
                let rect = CGRect(x: pt.x - 5.0, y: pt.y - 5.0, width: 10.0, height: 10.0)
                context.fill(Path(ellipseIn: rect), with: .color(fillColor))
                context.stroke(Path(ellipseIn: rect), with: .color(baseColor), lineWidth: 1.1)
                var cross = Path()
                cross.move(to: CGPoint(x: pt.x - 4.5, y: pt.y))
                cross.addLine(to: CGPoint(x: pt.x + 4.5, y: pt.y))
                cross.move(to: CGPoint(x: pt.x, y: pt.y - 4.5))
                cross.addLine(to: CGPoint(x: pt.x, y: pt.y + 4.5))
                context.stroke(cross, with: .color(baseColor), lineWidth: 0.8)
            case .openCluster:
                let rect = CGRect(x: pt.x - 5.0, y: pt.y - 5.0, width: 10.0, height: 10.0)
                context.stroke(
                    Path(ellipseIn: rect),
                    with: .color(baseColor),
                    style: StrokeStyle(lineWidth: 1.1, dash: [2.2, 2.0])
                )
            case .planetaryNebula, .diffuseNebula, .supernovaRemnant:
                var diamond = Path()
                let s: CGFloat = 5.2
                diamond.move(to: CGPoint(x: pt.x, y: pt.y - s))
                diamond.addLine(to: CGPoint(x: pt.x + s, y: pt.y))
                diamond.addLine(to: CGPoint(x: pt.x, y: pt.y + s))
                diamond.addLine(to: CGPoint(x: pt.x - s, y: pt.y))
                diamond.closeSubpath()
                context.fill(diamond, with: .color(fillColor))
                context.stroke(diamond, with: .color(baseColor), lineWidth: 1.1)
            }

            if isSelected {
                let ring = CGRect(x: pt.x - 9.5, y: pt.y - 9.5, width: 19.0, height: 19.0)
                context.stroke(Path(ellipseIn: ring), with: .color(theme.colors.accentGold), lineWidth: 1.4)
            }
        }
    }

    private func drawMessierLabels(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene,
        avoidCurvePoints: [CGPoint],
        avoidSegments: [(CGPoint, CGPoint)],
        occupiedLabels: inout [OccupiedDomeLabelRect]
    ) {
        let selectedID: String?
        if case .messier(let selected) = viewModel.inspectedTarget {
            selectedID = selected.id
        } else {
            selectedID = nil
        }

        let sortedObjects = scene.deepSkyObjects.sorted { lhs, rhs in
            if lhs.id == selectedID { return true }
            if rhs.id == selectedID { return false }
            return lhs.entry.apparentMagnitude < rhs.entry.apparentMagnitude
        }

        let labelFontSize: CGFloat = geometry.isCompactDome ? 7.5 : 8.5
        for obj in sortedObjects {
            let isAbove = obj.horizontal.apparentAltitudeDeg >= 0.0
            let isSelected = obj.id == selectedID
            guard isAbove || isSelected else { continue }

            let pt = geometry.canvasPoint(for: obj.projectedPoint.normalizedPoint)
            guard geometry.containsMessierInRim(pt) else { continue }

            let baseColor = isAbove
                ? theme.colors.semanticVioletReadable.opacity(0.92)
                : theme.colors.inkMuted
            let resolved = context.resolve(
                Text(obj.entry.id)
                    .font(.system(size: labelFontSize, weight: .semibold, design: .monospaced))
                    .foregroundColor(baseColor)
            )
            let ownerKey = Self.messierOwnerKey(obj.id)
            let ownCoreRect = CGRect(x: pt.x - 6.5, y: pt.y - 5.5, width: 13.0, height: 11.0)
            placeResolvedTextInQuadrants(
                in: &context,
                resolved: resolved,
                anchor: pt,
                clearanceOffset: CGSize(width: 10.0, height: 4.5),
                geometry: geometry,
                avoidCurvePoints: avoidCurvePoints,
                avoidSegments: avoidSegments,
                occupiedLabels: &occupiedLabels,
                ownerKey: ownerKey,
                ownCoreRect: ownCoreRect,
                allowSelectedFallback: isSelected
            )
        }
    }

    private func drawProjectedStarBodies(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene
    ) {
        let selectedStarID: String?
        if case .star(let selected) = viewModel.inspectedTarget {
            selectedStarID = selected.id
        } else {
            selectedStarID = nil
        }

        let isCompact = geometry.isCompactDome
        for projectedStar in scene.stars {
            let pt = geometry.canvasPoint(for: projectedStar.projectedPoint.normalizedPoint)
            let isAbove = projectedStar.horizontal.apparentAltitudeDeg >= 0.0
            let isSelected = projectedStar.id == selectedStarID
            let baseRadius = Self.starBodyRadius(
                magnitudeRadiusWeight: projectedStar.magnitudeRadiusWeight,
                isCompactDome: isCompact
            )
            guard geometry.containsStarInRim(pt, baseRadius: baseRadius) else { continue }
            let rawColor = CelestialCanvasDrawingUtilities.displayColor(forStar: projectedStar.blackbodyColor, in: theme)
            let finalColor = isAbove ? rawColor : rawColor.opacity(theme.isDark ? 0.34 : 0.36)

            CelestialCanvasDrawingUtilities.drawStarBody(
                in: &context,
                center: pt,
                coreRadius: baseRadius,
                starColor: finalColor,
                theme: theme,
                drawsHalo: isAbove && projectedStar.star.apparentMagnitude <= 1.8,
                drawsSpikes: isAbove && projectedStar.star.apparentMagnitude <= 1.1,
                isSelected: isSelected
            )
        }
    }

    private func drawProjectedStarLabels(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene,
        avoidCurvePoints: [CGPoint],
        avoidSegments: [(CGPoint, CGPoint)],
        occupiedLabels: inout [OccupiedDomeLabelRect]
    ) {
        let selectedStarID: String?
        if case .star(let selected) = viewModel.inspectedTarget {
            selectedStarID = selected.id
        } else {
            selectedStarID = nil
        }

        let candidates = scene.stars.filter { projectedStar in
            let isAbove = projectedStar.horizontal.apparentAltitudeDeg >= 0.0
            let isSelected = projectedStar.id == selectedStarID
            return (isAbove && projectedStar.star.apparentMagnitude <= 0.95)
                || projectedStar.id == "HIP_11767"
                || isSelected
        }
        .sorted { lhs, rhs in
            if lhs.id == selectedStarID { return true }
            if rhs.id == selectedStarID { return false }
            return lhs.star.apparentMagnitude < rhs.star.apparentMagnitude
        }

        let isCompact = geometry.isCompactDome
        for projectedStar in candidates {
            let pt = geometry.canvasPoint(for: projectedStar.projectedPoint.normalizedPoint)
            let baseRadius = Self.starBodyRadius(
                magnitudeRadiusWeight: projectedStar.magnitudeRadiusWeight,
                isCompactDome: isCompact
            )
            guard geometry.containsStarInRim(pt, baseRadius: baseRadius) else { continue }

            let isAbove = projectedStar.horizontal.apparentAltitudeDeg >= 0.0
            let isSelected = projectedStar.id == selectedStarID
            let textColor = isAbove
                ? (isSelected ? theme.colors.accentGoldReadable : theme.colors.inkPrimary).opacity(0.92)
                : theme.colors.inkMuted
            let fontSize: CGFloat = isCompact ? (isSelected ? 9.5 : 8.2) : (isSelected ? 10.5 : 9.2)
            let weight: Font.Weight = isSelected ? .bold : .medium

            let resolved = context.resolve(
                Text(projectedStar.star.properName)
                    .font(.system(size: fontSize, weight: weight, design: .default))
                    .foregroundColor(textColor)
            )
            let ownerKey = Self.starOwnerKey(projectedStar.id)
            let ownCoreRect = CGRect(x: pt.x - baseRadius, y: pt.y - baseRadius, width: baseRadius * 2.0, height: baseRadius * 2.0)
            placeResolvedTextInQuadrants(
                in: &context,
                resolved: resolved,
                anchor: pt,
                clearanceOffset: CGSize(width: baseRadius + 5.5, height: max(4.5, baseRadius * 0.85)),
                geometry: geometry,
                avoidCurvePoints: avoidCurvePoints,
                avoidSegments: avoidSegments,
                occupiedLabels: &occupiedLabels,
                ownerKey: ownerKey,
                ownCoreRect: ownCoreRect,
                allowSelectedFallback: isSelected
            )
        }
    }

    private func placeResolvedTextInQuadrants(
        in context: inout GraphicsContext,
        resolved: GraphicsContext.ResolvedText,
        anchor: CGPoint,
        clearanceOffset: CGSize,
        geometry: SkyCanvasViewportGeometry,
        avoidCurvePoints: [CGPoint] = [],
        avoidSegments: [(CGPoint, CGPoint)] = [],
        occupiedLabels: inout [OccupiedDomeLabelRect],
        ownerKey: String?,
        ownCoreRect: CGRect?,
        allowSelectedFallback: Bool
    ) {
        let measured = resolved.measure(in: CGSize(width: 200.0, height: 36.0))
        let boxSize = CGSize(width: measured.width + 4.0, height: measured.height + 2.0)
        let dx = clearanceOffset.width + boxSize.width * 0.5
        let dy = clearanceOffset.height + boxSize.height * 0.35
        let cardinalY = clearanceOffset.width + boxSize.height * 0.5

        let candidates: [CGPoint] = [
            CGPoint(x: anchor.x + dx, y: anchor.y - dy),
            CGPoint(x: anchor.x - dx, y: anchor.y - dy),
            CGPoint(x: anchor.x + dx, y: anchor.y + dy),
            CGPoint(x: anchor.x - dx, y: anchor.y + dy),
            CGPoint(x: anchor.x + dx, y: anchor.y),
            CGPoint(x: anchor.x - dx, y: anchor.y),
            CGPoint(x: anchor.x, y: anchor.y - cardinalY),
            CGPoint(x: anchor.x, y: anchor.y + cardinalY),
            CGPoint(x: anchor.x + dx * 1.32, y: anchor.y - dy * 1.25),
            CGPoint(x: anchor.x - dx * 1.32, y: anchor.y - dy * 1.25),
            CGPoint(x: anchor.x + dx * 1.32, y: anchor.y + dy * 1.25),
            CGPoint(x: anchor.x - dx * 1.32, y: anchor.y + dy * 1.25),
            CGPoint(x: anchor.x + dx * 1.55, y: anchor.y - dy * 1.55),
            CGPoint(x: anchor.x - dx * 1.55, y: anchor.y - dy * 1.55),
            CGPoint(x: anchor.x + dx * 1.55, y: anchor.y + dy * 1.55),
            CGPoint(x: anchor.x - dx * 1.55, y: anchor.y + dy * 1.55)
        ]

        let isCompact = geometry.isCompactDome
        if let placed = firstAvailableClampedLabelRect(
            candidates: candidates,
            boxSize: boxSize,
            geometry: geometry,
            occupiedLabels: occupiedLabels,
            excludingOwnerKey: ownerKey,
            ownCoreRect: ownCoreRect,
            avoidCurvePoints: avoidCurvePoints,
            avoidSegments: avoidSegments,
            rimMargin: isCompact ? 7.0 : 10.0,
            boundsMargin: isCompact ? 6.0 : 8.0,
            normalMaxNudge: 26.0,
            fallbackMaxNudge: 30.0,
            allowFallback: allowSelectedFallback,
            allowEmergencyOverlap: allowSelectedFallback
        ) {
            occupiedLabels.append(OccupiedDomeLabelRect(rect: placed.rect, ownerKey: ownerKey))
            context.draw(resolved, at: placed.center, anchor: .center)
        }
    }

    private func firstAvailableClampedLabelRect(
        candidates: [CGPoint],
        boxSize: CGSize,
        geometry: SkyCanvasViewportGeometry,
        occupiedLabels: [OccupiedDomeLabelRect],
        excludingOwnerKey: String? = nil,
        ownCoreRect: CGRect? = nil,
        avoidCurvePoints: [CGPoint] = [],
        avoidSegments: [(CGPoint, CGPoint)] = [],
        rimMargin: CGFloat,
        boundsMargin: CGFloat,
        normalMaxNudge: CGFloat,
        fallbackMaxNudge: CGFloat,
        allowFallback: Bool,
        allowEmergencyOverlap: Bool = false
    ) -> (center: CGPoint, rect: CGRect)? {
        let inflation: CGFloat = geometry.isCompactDome ? -1.5 : -2.0
        var passes: [(requireClear: Bool, avoidOwnCore: Bool, checkCurves: Bool, checkSegs: Bool, maxNudge: CGFloat)] = [
            (true, true, true, true, normalMaxNudge),
            (true, true, true, true, fallbackMaxNudge)
        ]
        if allowFallback {
            passes.append((true, true, true, false, fallbackMaxNudge))
            passes.append((true, true, false, true, fallbackMaxNudge))
        }
        if allowEmergencyOverlap {
            passes.append((false, true, true, true, fallbackMaxNudge))
        }

        for pass in passes {
            var bestFallback: (placement: (center: CGPoint, rect: CGRect), penalty: CGFloat)?
            for candidate in candidates {
                guard let clamped = SkyConstellationLabelPlacement.clampedLabelPlacement(
                    proposedCenter: candidate,
                    size: boxSize,
                    apertureBounds: geometry.labelClampingBounds,
                    domeCenter: geometry.domeCenterForLabels,
                    domeRadius: geometry.domeRadiusForLabels,
                    rimMargin: rimMargin,
                    boundsMargin: boundsMargin,
                    maxRadialNudge: pass.maxNudge
                ) else {
                    continue
                }
                if pass.avoidOwnCore, let ownCoreRect, ownCoreRect.intersects(clamped.rect) {
                    continue
                }
                if pass.requireClear {
                    let collides = occupiedLabels.contains { entry in
                        if let excludingOwnerKey, entry.ownerKey == excludingOwnerKey {
                            return false
                        }
                        return entry.rect.insetBy(dx: inflation, dy: inflation).intersects(clamped.rect)
                    }
                    if collides { continue }
                    if pass.checkCurves && !avoidCurvePoints.isEmpty {
                        if SkyConstellationLabelPlacement.rect(clamped.rect, isCloseToCurvePoints: avoidCurvePoints, minGap: 2.2) {
                            continue
                        }
                    }
                    if pass.checkSegs && !avoidSegments.isEmpty {
                        if SkyConstellationLabelPlacement.rect(clamped.rect.insetBy(dx: -1.0, dy: -1.0), intersectsAnySegment: avoidSegments) {
                            continue
                        }
                    }
                    return clamped
                } else {
                    var totalPenalty: CGFloat = 0.0
                    for entry in occupiedLabels {
                        if let excludingOwnerKey, entry.ownerKey == excludingOwnerKey {
                            continue
                        }
                        let inter = entry.rect.intersection(clamped.rect)
                        if !inter.isNull {
                            totalPenalty += 200.0 + inter.width * inter.height
                        }
                    }
                    if !avoidSegments.isEmpty && SkyConstellationLabelPlacement.rect(clamped.rect.insetBy(dx: -1.0, dy: -1.0), intersectsAnySegment: avoidSegments) {
                        totalPenalty += 120.0
                    }
                    if !avoidCurvePoints.isEmpty && SkyConstellationLabelPlacement.rect(clamped.rect, isCloseToCurvePoints: avoidCurvePoints, minGap: 1.8) {
                        totalPenalty += 90.0
                    }
                    if totalPenalty <= 0.1 {
                        return clamped
                    }
                    if bestFallback == nil || totalPenalty < (bestFallback?.penalty ?? .greatestFiniteMagnitude) {
                        bestFallback = (clamped, totalPenalty)
                    }
                }
            }
            if let bestFallback {
                return bestFallback.placement
            }
        }
        return nil
    }

    private func precomputedSeedOccupiedRects(
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene,
        compassCardinals: [(label: String, normalizedPoint: Vector2D)],
        equirectAltTicks: [(altitudeDeg: Int, normalizedPoint: Vector2D)]
    ) -> [OccupiedDomeLabelRect] {
        var rects: [OccupiedDomeLabelRect] = []

        // 1. 预占位罗盘基本方位角胶囊（全部经由门面策略统一投影，杜绝视图内嵌等距坐标算式）
        if scene.rig.projectionKind == .equirectangular {
            let rect = geometry.equirectRect
            for cardinal in compassCardinals {
                let x = geometry.canvasPoint(for: cardinal.normalizedPoint).x
                if x >= rect.minX + 12.0 && x <= rect.maxX - 12.0 {
                    rects.append(
                        OccupiedDomeLabelRect(
                            rect: CGRect(x: x - 15.0, y: rect.midY + 12.0 - 11.0, width: 30.0, height: 22.0),
                            ownerKey: nil
                        )
                    )
                }
            }
            for tick in equirectAltTicks {
                let y = geometry.canvasPoint(for: tick.normalizedPoint).y
                rects.append(
                    OccupiedDomeLabelRect(
                        rect: CGRect(x: rect.minX + 4.0, y: y - 14.0, width: 72.0, height: 14.0),
                        ownerKey: nil
                    )
                )
            }
        } else {
            for cardinal in compassCardinals {
                let pt = compassBadgeCanvasPoint(for: cardinal.normalizedPoint, geometry: geometry)
                rects.append(
                    OccupiedDomeLabelRect(
                        rect: CGRect(x: pt.x - 14.0, y: pt.y - 12.0, width: 28.0, height: 24.0),
                        ownerKey: nil
                    )
                )
            }
        }

        // 2. 预占位视野内全部可见恒星圆盘：按紧凑/常规尺寸缩放光晕占位，避免紧凑穹顶吞噬行星与星座标签
        let selectedStarID: String?
        if case .star(let selected) = viewModel.inspectedTarget {
            selectedStarID = selected.id
        } else {
            selectedStarID = nil
        }
        let isCompact = geometry.isCompactDome
        let aboveMagCutoff: Double = isCompact ? 2.2 : 3.0
        let belowMagCutoff: Double = isCompact ? 1.3 : 2.0
        for projectedStar in scene.stars {
            let isAbove = projectedStar.horizontal.apparentAltitudeDeg >= 0.0
            let isSelected = projectedStar.id == selectedStarID
            let drawsHalo = isAbove && projectedStar.star.apparentMagnitude <= 1.8
            let isPriorityStar = (isAbove && projectedStar.star.apparentMagnitude <= aboveMagCutoff)
                || projectedStar.star.apparentMagnitude <= belowMagCutoff
                || projectedStar.id == "HIP_11767"
                || isSelected
            let pt = geometry.canvasPoint(for: projectedStar.projectedPoint.normalizedPoint)
            let baseRadius = Self.starBodyRadius(
                magnitudeRadiusWeight: projectedStar.magnitudeRadiusWeight,
                isCompactDome: isCompact
            )
            guard geometry.containsStarInRim(pt, baseRadius: baseRadius) else { continue }
            if isPriorityStar {
                let pad = drawsHalo ? max(baseRadius + 2.5, min(baseRadius * 1.65, baseRadius + 4.0)) : (baseRadius + 2.2)
                rects.append(
                    OccupiedDomeLabelRect(
                        rect: CGRect(x: pt.x - pad, y: pt.y - pad, width: pad * 2.0, height: pad * 2.0),
                        ownerKey: Self.starOwnerKey(projectedStar.id)
                    )
                )
            } else if isAbove {
                let pad = drawsHalo ? max(baseRadius + 1.5, min(baseRadius * 1.55, baseRadius + 3.2)) : (baseRadius + 1.2)
                rects.append(
                    OccupiedDomeLabelRect(
                        rect: CGRect(x: pt.x - pad, y: pt.y - pad, width: pad * 2.0, height: pad * 2.0),
                        ownerKey: Self.starOwnerKey(projectedStar.id)
                    )
                )
            }
        }

        // 3. 预占位可见梅西耶天体图标与太阳系天体圆盘
        let selectedMessierID: String?
        if case .messier(let selected) = viewModel.inspectedTarget {
            selectedMessierID = selected.id
        } else {
            selectedMessierID = nil
        }
        for obj in scene.deepSkyObjects where obj.horizontal.apparentAltitudeDeg >= 0.0 || obj.id == selectedMessierID {
            let pt = geometry.canvasPoint(for: obj.projectedPoint.normalizedPoint)
            guard geometry.containsMessierInRim(pt) else { continue }
            rects.append(
                OccupiedDomeLabelRect(
                    rect: CGRect(x: pt.x - 7.5, y: pt.y - 7.5, width: 15.0, height: 15.0),
                    ownerKey: Self.messierOwnerKey(obj.id)
                )
            )
        }

        if let sunNorm = scene.sun.projectedPoint?.normalizedPoint {
            let pt = geometry.canvasPoint(for: sunNorm)
            if geometry.containsPointInAperture(pt, margin: -6.0) {
                let rx: CGFloat = isCompact ? 7.2 : 9.5
                let ry: CGFloat = rx * CGFloat(scene.sun.verticalFlatteningRatio)
                rects.append(
                    OccupiedDomeLabelRect(
                        rect: CGRect(x: pt.x - (rx + 2.5), y: pt.y - (ry + 2.5), width: (rx + 2.5) * 2.0, height: (ry + 2.5) * 2.0),
                        ownerKey: Self.solarOwnerKey("sun")
                    )
                )
            }
        }
        if let moonNorm = scene.moon.projectedPoint?.normalizedPoint {
            let pt = geometry.canvasPoint(for: moonNorm)
            if geometry.containsPointInAperture(pt, margin: -6.0) {
                let moonPad: CGFloat = isCompact ? 8.8 : 11.0
                rects.append(
                    OccupiedDomeLabelRect(
                        rect: CGRect(x: pt.x - moonPad, y: pt.y - moonPad, width: moonPad * 2.0, height: moonPad * 2.0),
                        ownerKey: Self.solarOwnerKey("moon")
                    )
                )
            }
        }
        let bodyScale: CGFloat = isCompact ? 0.78 : 1.0
        for planet in scene.planets {
            guard let norm = planet.projectedPoint?.normalizedPoint else { continue }
            let pt = geometry.canvasPoint(for: norm)
            guard geometry.containsPointInAperture(pt, margin: -6.0) else { continue }
            let radius: CGFloat = (planet.id == "jupiter" || planet.id == "venus" ? 5.2 : 4.3) * bodyScale
            let rxPad: CGFloat = planet.id == "saturn" ? (isCompact ? 8.8 : 11.0) : radius + 2.5
            let ryPad: CGFloat = radius + 2.5
            rects.append(
                OccupiedDomeLabelRect(
                    rect: CGRect(x: pt.x - rxPad, y: pt.y - ryPad, width: rxPad * 2.0, height: ryPad * 2.0),
                    ownerKey: Self.solarOwnerKey(planet.id)
                )
            )
        }

        return rects
    }

    private static func starOwnerKey(_ starID: String) -> String { "star:\(starID)" }
    private static func messierOwnerKey(_ messierID: String) -> String { "messier:\(messierID)" }
    private static func solarOwnerKey(_ bodyID: String) -> String { "solar:\(bodyID)" }

    private func placeSolarPillCaption(
        in context: inout GraphicsContext,
        text: String,
        anchor: CGPoint,
        bodyClearance: CGSize,
        ownCoreRect: CGRect,
        ownerKey: String,
        geometry: SkyCanvasViewportGeometry,
        avoidCurvePoints: [CGPoint],
        avoidSegments: [(CGPoint, CGPoint)],
        occupiedLabels: inout [OccupiedDomeLabelRect],
        textColor: Color,
        borderColor: Color?,
        fontSize: CGFloat,
        allowFallback: Bool = false,
        allowEmergencyOverlap: Bool = false
    ) {
        guard geometry.containsPointInAperture(anchor, margin: -2.0),
              geometry.visibleViewportBounds.contains(anchor) else { return }
        let resolvedText = context.resolve(
            Text(text)
                .font(.system(size: fontSize, weight: .semibold, design: .default))
                .foregroundColor(textColor)
        )
        let measured = resolvedText.measure(in: CGSize(width: 240.0, height: 40.0))
        let pillSize = CGSize(width: measured.width + 10.0, height: measured.height + 4.0)
        let hw = pillSize.width * 0.5
        let hh = pillSize.height * 0.5

        let clearX = bodyClearance.width + hw + 2.0
        let clearY = bodyClearance.height + hh + 2.0
        let diagX = bodyClearance.width * 0.78 + hw + 2.0
        let diagY = bodyClearance.height * 0.78 + hh + 2.0
        let radialOffsets: [CGPoint] = [
            CGPoint(x: 0.0, y: -clearY),
            CGPoint(x: 0.0, y: clearY),
            CGPoint(x: clearX, y: 0.0),
            CGPoint(x: -clearX, y: 0.0),
            CGPoint(x: diagX, y: -diagY),
            CGPoint(x: -diagX, y: -diagY),
            CGPoint(x: diagX, y: diagY),
            CGPoint(x: -diagX, y: diagY),
            CGPoint(x: 0.0, y: -(clearY * 1.48)),
            CGPoint(x: 0.0, y: clearY * 1.48),
            CGPoint(x: clearX * 1.42, y: -(clearY * 1.25)),
            CGPoint(x: -clearX * 1.42, y: clearY * 1.25),
            CGPoint(x: 0.0, y: -(clearY * 1.88)),
            CGPoint(x: 0.0, y: clearY * 1.88),
            CGPoint(x: clearX * 2.15, y: 0.0),
            CGPoint(x: -clearX * 2.15, y: 0.0),
            CGPoint(x: diagX * 2.15, y: -diagY * 2.15),
            CGPoint(x: -diagX * 2.15, y: diagY * 2.15)
        ]

        let isCompact = geometry.isCompactDome
        var candidates: [CGPoint] = []
        if let domeCenter = geometry.domeCenterForLabels {
            let vx = domeCenter.x - anchor.x
            let vy = domeCenter.y - anchor.y
            let mag = hypot(vx, vy)
            if mag > 1.0 {
                let ux = vx / mag
                let uy = vy / mag
                let inwardAngles: [CGFloat] = [0.0, -0.56, 0.56, -1.05, 1.05]
                for angle in inwardAngles {
                    let rx = ux * cos(angle) - uy * sin(angle)
                    let ry = ux * sin(angle) + uy * cos(angle)
                    let stepDist = hypot(rx * clearX, ry * clearY)
                    candidates.append(CGPoint(x: anchor.x + rx * stepDist, y: anchor.y + ry * stepDist))
                    candidates.append(CGPoint(x: anchor.x + rx * (stepDist * 1.38), y: anchor.y + ry * (stepDist * 1.38)))
                }
            }
        }
        candidates.append(contentsOf: radialOffsets.map { CGPoint(x: anchor.x + $0.x, y: anchor.y + $0.y) })

        if let placed = firstAvailableClampedLabelRect(
            candidates: candidates,
            boxSize: pillSize,
            geometry: geometry,
            occupiedLabels: occupiedLabels,
            excludingOwnerKey: ownerKey,
            ownCoreRect: ownCoreRect,
            avoidCurvePoints: avoidCurvePoints,
            avoidSegments: avoidSegments,
            rimMargin: isCompact ? 7.0 : 10.0,
            boundsMargin: 6.0,
            normalMaxNudge: allowFallback ? 28.0 : 16.0,
            fallbackMaxNudge: 34.0,
            allowFallback: allowFallback,
            allowEmergencyOverlap: allowEmergencyOverlap
        ) {
            occupiedLabels.append(OccupiedDomeLabelRect(rect: placed.rect, ownerKey: ownerKey))
            CelestialCanvasDrawingUtilities.drawPillCaption(
                in: &context,
                text: text,
                at: placed.center,
                theme: theme,
                textColor: textColor,
                borderColor: borderColor,
                fontSize: fontSize
            )
        }
    }

    private func drawSolarSystemBodies(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene,
        avoidCurvePoints: [CGPoint],
        avoidSegments: [(CGPoint, CGPoint)],
        occupiedLabels: inout [OccupiedDomeLabelRect]
    ) {
        // 1. 太阳（根据地平线大气折射压扁比例 verticalFlatteningRatio 绘制椭圆扁日效应）
        let isCompact = geometry.isCompactDome
        if let sunNorm = scene.sun.projectedPoint?.normalizedPoint {
            let pt = geometry.canvasPoint(for: sunNorm)
            let isSelected: Bool
            if case .sun = viewModel.inspectedTarget { isSelected = true } else { isSelected = false }
            let rx: CGFloat = isCompact ? 7.2 : 9.5
            let ry: CGFloat = rx * CGFloat(scene.sun.verticalFlatteningRatio)
            let coronaR: CGFloat = isCompact ? 15.0 : 20.0

            let coronaRect = CGRect(x: pt.x - coronaR, y: pt.y - coronaR, width: coronaR * 2.0, height: coronaR * 2.0)
            context.fill(
                Path(ellipseIn: coronaRect),
                with: .radialGradient(
                    Gradient(colors: [
                        theme.colors.accentGold.opacity(theme.isDark ? 0.55 : 0.35),
                        theme.colors.accentGold.opacity(0.10),
                        Color.clear
                    ]),
                    center: pt,
                    startRadius: 3.0,
                    endRadius: coronaR
                )
            )
            let diskRect = CGRect(x: pt.x - rx, y: pt.y - ry, width: rx * 2.0, height: ry * 2.0)
            context.fill(Path(ellipseIn: diskRect), with: .color(Color(apsisHex: "#FFD369")))
            context.stroke(
                Path(ellipseIn: diskRect),
                with: .color(isSelected ? theme.colors.inkPrimary : theme.colors.accentGoldReadable),
                lineWidth: isSelected ? 1.8 : 1.1
            )
            placeSolarPillCaption(
                in: &context,
                text: "Sun",
                anchor: pt,
                bodyClearance: CGSize(width: rx + 5.0, height: ry + 5.0),
                ownCoreRect: diskRect,
                ownerKey: Self.solarOwnerKey("sun"),
                geometry: geometry,
                avoidCurvePoints: avoidCurvePoints,
                avoidSegments: avoidSegments,
                occupiedLabels: &occupiedLabels,
                textColor: theme.colors.accentGoldReadable,
                borderColor: theme.colors.accentGold,
                fontSize: geometry.isCompactDome ? 8.8 : 9.5,
                allowFallback: isSelected || scene.sun.horizontal.apparentAltitudeDeg >= -2.5,
                allowEmergencyOverlap: isSelected
            )
        }

        // 2. 月球（精确绘制月相圆面）
        if let moonNorm = scene.moon.projectedPoint?.normalizedPoint {
            let pt = geometry.canvasPoint(for: moonNorm)
            let isSelected: Bool
            if case .moon = viewModel.inspectedTarget { isSelected = true } else { isSelected = false }
            let isWaxing = scene.moon.orbit.elongationFromSunDeg <= 180.0
            let moonR: CGFloat = isCompact ? 6.4 : 8.2
            CelestialCanvasDrawingUtilities.drawLunarPhaseDisk(
                in: &context,
                center: pt,
                radius: moonR,
                illuminatedFraction: scene.moon.orbit.illuminatedFraction,
                isWaxing: isWaxing,
                theme: theme
            )
            if isSelected {
                let ring = CGRect(x: pt.x - 13.0, y: pt.y - 13.0, width: 26.0, height: 26.0)
                context.stroke(Path(ellipseIn: ring), with: .color(theme.colors.accentGold), lineWidth: 1.5)
            }
            placeSolarPillCaption(
                in: &context,
                text: "Moon",
                anchor: pt,
                bodyClearance: CGSize(width: moonR + 4.5, height: moonR + 4.5),
                ownCoreRect: CGRect(x: pt.x - moonR, y: pt.y - moonR, width: moonR * 2.0, height: moonR * 2.0),
                ownerKey: Self.solarOwnerKey("moon"),
                geometry: geometry,
                avoidCurvePoints: avoidCurvePoints,
                avoidSegments: avoidSegments,
                occupiedLabels: &occupiedLabels,
                textColor: theme.colors.inkPrimary,
                borderColor: theme.colors.borderHairline,
                fontSize: geometry.isCompactDome ? 8.8 : 9.5,
                allowFallback: isSelected || scene.moon.horizontal.apparentAltitudeDeg >= 0.0,
                allowEmergencyOverlap: isSelected
            )
        }

        // 3. 五大肉眼行星
        let selectedPlanetID: String?
        if case .planet(let selected) = viewModel.inspectedTarget {
            selectedPlanetID = selected.id
        } else {
            selectedPlanetID = nil
        }

        for planet in scene.planets {
            guard let norm = planet.projectedPoint?.normalizedPoint else { continue }
            let pt = geometry.canvasPoint(for: norm)
            let isAbove = planet.ephemeris.isAboveHorizon
            let isSelected = planet.id == selectedPlanetID
            let pColor = Color(apsisHex: planet.accentHexColor).opacity(isAbove ? 1.0 : 0.45)
            let radius: CGFloat = (planet.id == "jupiter" || planet.id == "venus" ? 5.2 : 4.3) * (isCompact ? 0.78 : 1.0)

            if planet.id == "saturn" {
                let ringRX: CGFloat = isCompact ? 7.4 : 9.5
                let ringRY: CGFloat = isCompact ? 2.5 : 3.2
                let ringRect = CGRect(x: pt.x - ringRX, y: pt.y - ringRY, width: ringRX * 2.0, height: ringRY * 2.0)
                context.stroke(Path(ellipseIn: ringRect), with: .color(pColor.opacity(0.85)), lineWidth: 1.2)
            }

            let planetRect = CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2.0, height: radius * 2.0)
            context.fill(Path(ellipseIn: planetRect), with: .color(pColor))
            context.stroke(
                Path(ellipseIn: planetRect),
                with: .color(theme.isDark ? Color.white.opacity(0.65) : theme.colors.inkPrimary.opacity(0.75)),
                lineWidth: 0.9
            )

            if isSelected {
                let ring = CGRect(x: pt.x - 10.5, y: pt.y - 10.5, width: 21.0, height: 21.0)
                context.stroke(Path(ellipseIn: ring), with: .color(theme.colors.accentGold), lineWidth: 1.5)
            }

            let labelText = planet.ephemeris.isRetrograde ? "\(planet.ephemeris.bodyName) [R]" : planet.ephemeris.bodyName
            let labelColor = planet.ephemeris.isRetrograde ? theme.colors.semanticCoralReadable : theme.colors.inkPrimary
            let rxBody: CGFloat = planet.id == "saturn" ? (isCompact ? 7.4 : 9.5) : radius
            let ownCoreRect = CGRect(x: pt.x - rxBody, y: pt.y - radius, width: rxBody * 2.0, height: radius * 2.0)
            placeSolarPillCaption(
                in: &context,
                text: labelText,
                anchor: pt,
                bodyClearance: CGSize(width: rxBody + 5.0, height: radius + 5.0),
                ownCoreRect: ownCoreRect,
                ownerKey: Self.solarOwnerKey(planet.id),
                geometry: geometry,
                avoidCurvePoints: avoidCurvePoints,
                avoidSegments: avoidSegments,
                occupiedLabels: &occupiedLabels,
                textColor: isAbove ? labelColor : theme.colors.inkMuted,
                borderColor: planet.ephemeris.isRetrograde ? theme.colors.semanticCoral : nil,
                fontSize: geometry.isCompactDome ? 8.2 : 9.0,
                allowFallback: isSelected || (isAbove && geometry.containsPointInAperture(pt, margin: -2.0)),
                allowEmergencyOverlap: isSelected
            )
        }
    }

    private func drawConstellationAndAnchorLabels(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene,
        allPrimaryCurvePoints: [CGPoint],
        constellationSegments: [(CGPoint, CGPoint)],
        occupiedLabels: inout [OccupiedDomeLabelRect]
    ) {
        guard scene.rig.showConstellationLines else { return }
        let isCompact = geometry.isCompactDome
        let placements = SkyConstellationLabelPlacement.resolvePlacements(
            constellations: scene.constellations,
            canvasMapper: { norm in
                let pt = geometry.canvasPoint(for: norm)
                return (geometry.containsPointInAperture(pt, margin: -4.0) && geometry.visibleViewportBounds.contains(pt)) ? pt : nil
            },
            canvasSize: geometry.size,
            apertureBounds: geometry.labelClampingBounds,
            domeCenter: geometry.domeCenterForLabels,
            domeRadius: geometry.domeRadiusForLabels,
            seedOccupiedRects: occupiedLabels.map(\.rect),
            avoidSegments: constellationSegments,
            avoidCurvePoints: allPrimaryCurvePoints,
            labelScale: isCompact ? 0.78 : 1.0
        )

        let fontSize: CGFloat = isCompact ? 7.2 : 9.0
        for placement in placements {
            let text = placement.displayName.uppercased()
            let color = placement.isAboveHorizon
                ? theme.colors.accentCyanReadable.opacity(0.92)
                : theme.colors.inkMuted
            let resolved = context.resolve(
                Text(text)
                    .font(.system(size: fontSize, weight: .semibold, design: .default))
                    .foregroundColor(color)
            )
            let measured = resolved.measure(in: CGSize(width: 220.0, height: 32.0))
            let rect = CGRect(
                x: placement.canvasPosition.x - measured.width * 0.5,
                y: placement.canvasPosition.y - measured.height * 0.5,
                width: measured.width,
                height: measured.height
            )
            occupiedLabels.append(OccupiedDomeLabelRect(rect: rect, ownerKey: nil))
            context.draw(resolved, at: placement.canvasPosition, anchor: .center)
        }
    }

    private func drawDomeApertureBezelAndCompass(
        in context: inout GraphicsContext,
        geometry: SkyCanvasViewportGeometry,
        scene: ProjectedSkyDomeScene,
        compassCardinals: [(label: String, normalizedPoint: Vector2D)]
    ) {
        if scene.rig.projectionKind == .equirectangular {
            context.stroke(
                geometry.aperturePath,
                with: .color(theme.colors.borderHairline),
                lineWidth: 1.1
            )
            // 在等距投影地平线上标注 8 方位罗盘点（直接消费门面策略投影锚点）
            let rect = geometry.equirectRect
            for cardinal in compassCardinals {
                let x = geometry.canvasPoint(for: cardinal.normalizedPoint).x
                guard x >= rect.minX + 12.0 && x <= rect.maxX - 12.0 else { continue }
                CelestialCanvasDrawingUtilities.drawPillCaption(
                    in: &context,
                    text: cardinal.label,
                    at: CGPoint(x: x, y: rect.midY + 12.0),
                    theme: theme,
                    textColor: cardinal.label == "N" ? theme.colors.accentGoldReadable : theme.colors.inkPrimary,
                    fontSize: 9.0,
                    isMonospaced: true
                )
            }
        } else {
            let center = geometry.center
            let r = geometry.circularRadius
            context.stroke(
                geometry.aperturePath,
                with: .color(theme.colors.borderHairline),
                lineWidth: 1.25
            )

            // 外缘精密角度刻盘
            for step in 0..<72 {
                let deg = Double(step) * 5.0
                let rad = AngleHelper.degreesToRadians(deg - 90.0)
                let isMajor = step % 6 == 0
                let tickLen: CGFloat = isMajor ? 8.0 : 4.0
                var tick = Path()
                tick.move(to: CGPoint(x: center.x + CGFloat(cos(rad)) * r, y: center.y + CGFloat(sin(rad)) * r))
                tick.addLine(to: CGPoint(x: center.x + CGFloat(cos(rad)) * (r + tickLen), y: center.y + CGFloat(sin(rad)) * (r + tickLen)))
                context.stroke(
                    tick,
                    with: .color(isMajor ? theme.colors.inkSecondary : theme.colors.gridReticle),
                    lineWidth: isMajor ? 1.1 : 0.65
                )
            }

            // 视场中心细微十字准星
            var reticle = Path()
            let arm: CGFloat = 9.0
            reticle.move(to: CGPoint(x: center.x - arm, y: center.y))
            reticle.addLine(to: CGPoint(x: center.x + arm, y: center.y))
            reticle.move(to: CGPoint(x: center.x, y: center.y - arm))
            reticle.addLine(to: CGPoint(x: center.x, y: center.y + arm))
            context.stroke(
                reticle,
                with: .color(theme.colors.accentGold.opacity(0.45)),
                lineWidth: 0.9
            )

            // 标注地平圈与观测方位罗盘方向（消费本帧缓存罗盘坐标并向外偏移至穹顶表圈外缘，彻底避让地平太阳与行星圆盘）
            for cardinal in compassCardinals {
                let pt = compassBadgeCanvasPoint(for: cardinal.normalizedPoint, geometry: geometry)
                let isNorth = cardinal.label == "N"
                CelestialCanvasDrawingUtilities.drawPillCaption(
                    in: &context,
                    text: cardinal.label,
                    at: pt,
                    theme: theme,
                    textColor: isNorth ? theme.colors.accentGoldReadable : theme.colors.inkPrimary,
                    borderColor: isNorth ? theme.colors.accentGold : theme.colors.borderHairline,
                    fontSize: 9.5,
                    isMonospaced: true
                )
            }
        }
    }

    private func compassBadgeCanvasPoint(
        for normalizedPoint: Vector2D,
        geometry: SkyCanvasViewportGeometry
    ) -> CGPoint {
        let rawPt = geometry.canvasPoint(for: normalizedPoint)
        guard geometry.isCircularAperture else { return rawPt }
        let dx = rawPt.x - geometry.center.x
        let dy = rawPt.y - geometry.center.y
        let dist = hypot(dx, dy)
        let r = geometry.circularRadius
        guard dist > r * 0.84, dist > 1.0 else { return rawPt }
        let ringOffset: CGFloat = geometry.isCompactDome ? 11.0 : 12.0
        let targetDist = r + ringOffset
        let rawOut = CGPoint(
            x: geometry.center.x + (dx / dist) * targetDist,
            y: geometry.center.y + (dy / dist) * targetDist
        )
        return CGPoint(
            x: min(max(rawOut.x, 14.0), geometry.size.width - 14.0),
            y: min(max(rawOut.y, 12.0), geometry.size.height - 12.0)
        )
    }

    /// 【业务意图】：统一计算亮星渲染光斑半径，确保星体绘制、标签避让与边缘剔除三者尺寸完全一致。
    /// 【边界条件】：紧凑星穹自动按 `0.78` 倍率缩放。
    /// 【副作用说明】：纯函数。
    private static func starBodyRadius(magnitudeRadiusWeight: Double, isCompactDome: Bool) -> CGFloat {
        let bodyScale: CGFloat = isCompactDome ? 0.78 : 1.0
        return CGFloat(1.35 + magnitudeRadiusWeight * 3.85) * bodyScale
    }

    // MARK: - 底部 Sky Guide 风格精密游标时间调节器

    private func bottomVernierTimeScrubber(scene: ProjectedSkyDomeScene) -> some View {
        VStack(spacing: 6.0) {
            HStack(spacing: theme.layout.spacingXS) {
                Button {
                    viewModel.stepTime(direction: -1.0)
                } label: {
                    Image(systemName: "backward.frame.fill")
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(theme.colors.inkPrimary)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Step Time Backward")

                Button {
                    viewModel.toggleTimePlayback()
                } label: {
                    Image(systemName: viewModel.isPlayingSkyTime ? "pause.fill" : "play.fill")
                        .font(.system(size: 14.0, weight: .bold))
                        .foregroundStyle(theme.colors.onAccentInk)
                        .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                        .background {
                            Circle().fill(theme.colors.accentGoldReadable)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.isPlayingSkyTime ? "Pause Sky Time" : "Play Sky Time")

                Button {
                    viewModel.stepTime(direction: 1.0)
                } label: {
                    Image(systemName: "forward.frame.fill")
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(theme.colors.inkPrimary)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Step Time Forward")

                vernierTickDrum(utcTimestamp: scene.utcTimestampDisplay)

                Button {
                    viewModel.jumpToClockNow()
                } label: {
                    Text("NOW")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .padding(.horizontal, 10.0)
                        .frame(
                            minWidth: theme.layout.minimumTouchTarget,
                            minHeight: theme.layout.minimumTouchTarget
                        )
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Synchronize Sky to Current Clock")
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 4.0) {
                    ForEach(SkyTimeStepPreset.allCases) { preset in
                        timeStepPresetButton(preset, compactChip: false, fillAvailableWidth: false)
                    }
                }

                HStack(spacing: 2.0) {
                    ForEach(SkyTimeStepPreset.allCases) { preset in
                        timeStepPresetButton(preset, compactChip: true, fillAvailableWidth: true)
                    }
                }

                VStack(spacing: 2.0) {
                    HStack(spacing: 4.0) {
                        ForEach(Array(SkyTimeStepPreset.allCases.prefix(4))) { preset in
                            timeStepPresetButton(preset, compactChip: false, fillAvailableWidth: true)
                        }
                    }
                    HStack(spacing: 4.0) {
                        ForEach(Array(SkyTimeStepPreset.allCases.dropFirst(4))) { preset in
                            timeStepPresetButton(preset, compactChip: false, fillAvailableWidth: true)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, horizontalSizeClass == .compact ? 8.0 : theme.layout.spacingSM)
        .padding(.vertical, horizontalSizeClass == .compact ? 4.0 : 8.0)
        .apsisInstrumentBezel(tone: .elevated, cornerRadius: theme.layout.radiusCard, showCornerTicks: horizontalSizeClass != .compact)
    }

    private func timeStepPresetButton(
        _ preset: SkyTimeStepPreset,
        compactChip: Bool,
        fillAvailableWidth: Bool
    ) -> some View {
        let isSelected = viewModel.selectedTimeStepPreset == preset
        return Button {
            viewModel.selectedTimeStepPreset = preset
        } label: {
            Text(compactChip ? preset.compactChipLabel : preset.shortLabel)
                .font(.system(size: compactChip ? 9.5 : 10.0, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: true, vertical: false)
                .dynamicTypeSize(.xSmall ... .accessibility2)
                .padding(.horizontal, compactChip ? 3.5 : 6.5)
                .frame(maxWidth: fillAvailableWidth ? .infinity : nil, minHeight: 30.0)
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
                    maxWidth: fillAvailableWidth ? .infinity : nil,
                    minHeight: theme.layout.minimumTouchTarget
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Time Step \(preset.fullLabel)")
    }

    private func vernierTickDrum(utcTimestamp: String) -> some View {
        GeometryReader { geometry in
            let width = max(geometry.size.width, 80.0)
            ZStack {
                Canvas(rendersAsynchronously: false) { context, size in
                    let tickPitch: CGFloat = 8.0
                    let phase = activeVernierDragOffsetX.truncatingRemainder(dividingBy: tickPitch * 5.0)
                    let centerX = size.width * 0.5
                    var x = phase - tickPitch * 5.0
                    var idx = 0
                    while x <= size.width + tickPitch * 5.0 {
                        let isMajor = idx % 5 == 0
                        let tickHeight: CGFloat = isMajor ? 10.0 : 5.0
                        var p = Path()
                        p.move(to: CGPoint(x: x, y: size.height - 2.0))
                        p.addLine(to: CGPoint(x: x, y: size.height - 2.0 - tickHeight))
                        context.stroke(
                            p,
                            with: .color(isMajor ? theme.colors.inkMuted : theme.colors.gridReticle),
                            lineWidth: isMajor ? 1.0 : 0.7
                        )
                        x += tickPitch
                        idx += 1
                    }

                    // 中心黄铜游标指示针（严格限于底部刻度带内，防止穿透顶部日期徽章）
                    var needle = Path()
                    needle.move(to: CGPoint(x: centerX, y: size.height - 13.0))
                    needle.addLine(to: CGPoint(x: centerX, y: size.height - 2.0))
                    context.stroke(needle, with: .color(theme.colors.accentGold), lineWidth: 1.5)
                }

                Text(utcTimestamp)
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkPrimary, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 7.0)
                    .padding(.vertical, 2.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfaceOverlay)
                    }
                    .offset(y: -6.0)
                    .allowsHitTesting(false)
            }
            .frame(width: width, height: theme.layout.minimumTouchTarget)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(theme.colors.surfacePrimary)
                    .overlay {
                        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 2.0)
                    .onChanged { value in
                        if vernierBaselineJD == nil {
                            vernierBaselineJD = viewModel.rig.julianDate
                            viewModel.beginJulianScrub()
                        }
                        activeVernierDragOffsetX = value.translation.width
                        let baseJD = vernierBaselineJD ?? viewModel.rig.julianDate
                        let deltaRatio = Double(value.translation.width) / 48.0
                        let deltaDays = deltaRatio * viewModel.selectedTimeStepPreset.deltaDays
                        viewModel.scrubJulianDate(to: baseJD + deltaDays, commit: false)
                    }
                    .onEnded { _ in
                        vernierBaselineJD = nil
                        activeVernierDragOffsetX = 0.0
                        viewModel.endJulianScrub()
                    }
            )
        }
        .frame(height: theme.layout.minimumTouchTarget)
    }

    // MARK: - 手势与投影坐标逆映射辅助

    private func skyPanGesture(canvasSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 6.0)
            .onChanged { value in
                viewModel.beginSkyPanGesture()
                let dx = value.translation.width - lastDragTranslation.width
                let dy = value.translation.height - lastDragTranslation.height
                lastDragTranslation = value.translation

                let span = max(120.0, min(canvasSize.width, canvasSize.height))
                let azSensitivity = 110.0 / Double(span)
                let altSensitivity = 95.0 / Double(span)
                viewModel.panSkyDome(
                    azimuthDeltaDeg: -Double(dx) * azSensitivity,
                    altitudeDeltaDeg: Double(dy) * altSensitivity
                )
            }
            .onEnded { _ in
                lastDragTranslation = .zero
                viewModel.endSkyPanGesture()
            }
    }

    private var skyMagnificationGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let baseline = pinchBaselineScale ?? zoomScale
                if pinchBaselineScale == nil {
                    pinchBaselineScale = baseline
                }
                let clamped = min(1.85, max(0.82, baseline * value.magnification))
                zoomScale = clamped
            }
            .onEnded { value in
                let baseline = pinchBaselineScale ?? zoomScale
                zoomScale = min(1.85, max(0.82, baseline * value.magnification))
                pinchBaselineScale = nil
            }
    }

    private func canvasToNormalizedPoint(
        _ location: CGPoint,
        size: CGSize,
        projection: SkyProjectionKind
    ) -> Vector2D? {
        let geometry = SkyCanvasViewportGeometry(size: size, projection: projection, zoomScale: zoomScale)
        return geometry.normalizedPoint(from: location)
    }

    private var isActiveFaultVisibleInSkyDome: Bool {
        guard let key = viewModel.activeFaultScenario.flatMap({ CelestialFaultParameterKey(rawValue: $0.brokenParameterKey) }) else {
            return false
        }
        switch key {
        case .siderealToSolarRateRatio, .atmosphericRefractionEnabled, .axialObliquityDeg, .lunarOrbitInclinationDeg:
            return true
        default:
            return false
        }
    }
}

/// 【职责说明】：记录天球画布已占位标签或天体圆盘的包围盒及其所属天体标识，防止天体自碰撞误杀自身标注同时严格阻断与其他天体的重叠。
/// 【设计模式】：带所有权标记的值对象（Tagged Collision Rect DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯值不可变设计规范。
private struct OccupiedDomeLabelRect: Sendable {
    /// 已占位包围盒矩形。
    let rect: CGRect
    /// 所属天体唯一键（例如 `star:HIP_91262`、`messier:M51`、`solar:sun`），无特定归属时为 `nil`。
    let ownerKey: String?
}

/// 【职责说明】：封装天球穹顶画布的屏幕坐标与归一化投影平面坐标间的双向精确几何变换，消除渲染与点击拾取坐标不一致。
/// 【设计模式】：几何视口适配器（Viewport Geometry Adapter）。
/// 【设计原则】：遵循单一职责原则(SRP)与 DRY 原则。
private struct SkyCanvasViewportGeometry {
    let size: CGSize
    let projection: SkyProjectionKind
    let zoomScale: CGFloat

    var center: CGPoint {
        CGPoint(x: size.width * 0.5, y: size.height * 0.5)
    }

    var circularRadius: CGFloat {
        max(40.0, min(size.width, size.height) * 0.456 * zoomScale)
    }

    var isCompactDome: Bool {
        let effectiveRadius = domeRadiusForLabels ?? (min(size.width, size.height) * 0.456)
        return effectiveRadius < 180.0
    }

    var maxSpan: CGFloat {
        max(size.width, size.height)
    }

    var visibleViewportBounds: CGRect {
        CGRect(origin: .zero, size: size)
    }

    var circularDomeRect: CGRect {
        let r = circularRadius
        return CGRect(x: center.x - r, y: center.y - r, width: r * 2.0, height: r * 2.0)
    }

    var equirectRect: CGRect {
        let hMargin: CGFloat = 14.0
        let vMargin: CGFloat = 16.0
        let w = max(80.0, size.width - hMargin * 2.0)
        let h = max(80.0, size.height - vMargin * 2.0)
        return CGRect(x: hMargin, y: vMargin, width: w, height: h)
    }

    var apertureBounds: CGRect {
        projection == .equirectangular ? equirectRect : circularDomeRect
    }

    var labelClampingBounds: CGRect {
        let clipped = apertureBounds.intersection(visibleViewportBounds)
        return clipped.isNull ? visibleViewportBounds : clipped
    }

    var isCircularAperture: Bool {
        projection != .equirectangular
    }

    var domeCenterForLabels: CGPoint? {
        isCircularAperture ? center : nil
    }

    var domeRadiusForLabels: CGFloat? {
        isCircularAperture ? circularRadius : nil
    }

    /// 【业务意图】：判断画布像素点是否落入当前投影视口有效边界内（支持边缘预留内缩）。
    /// 【边界条件】：圆形天穹模式按极径判定，等距矩形模式按内缩矩形判定。
    /// 【副作用说明】：纯函数。
    func containsPointInAperture(_ point: CGPoint, margin: CGFloat = 0.0) -> Bool {
        if isCircularAperture {
            return hypot(point.x - center.x, point.y - center.y) <= max(4.0, circularRadius - margin)
        } else {
            return equirectRect.insetBy(dx: margin, dy: margin).contains(point)
        }
    }

    /// 【业务意图】：统一梅西耶符号与编号在圆形穹顶边缘及缩放视口内的剔除条件，杜绝“有字无图”孤儿标签。
    /// 【边界条件】：圆形穹顶需满足中心距加 `10.5pt`（覆盖椭圆、菱形及 `9.5pt` 选中光环）不越界且点位于可视视口内。
    /// 【副作用说明】：纯函数。
    func containsMessierInRim(_ point: CGPoint) -> Bool {
        if isCircularAperture {
            let radialDist = hypot(point.x - center.x, point.y - center.y)
            return radialDist + 10.5 <= circularRadius && visibleViewportBounds.contains(point)
        } else {
            return equirectRect.insetBy(dx: 4.0, dy: 4.0).contains(point)
        }
    }

    /// 【业务意图】：统一恒星光斑与星名在圆形穹顶边缘及缩放视口内的剔除条件，确保亮星实体与标注严格同源同步。
    /// 【边界条件】：圆形穹顶要求 `radialDist + baseRadius <= circularRadius - 1.5` 且位于可视画布矩形内。
    /// 【副作用说明】：纯函数。
    func containsStarInRim(_ point: CGPoint, baseRadius: CGFloat) -> Bool {
        if isCircularAperture {
            let radialDist = hypot(point.x - center.x, point.y - center.y)
            return radialDist + baseRadius <= circularRadius - 1.5 && visibleViewportBounds.contains(point)
        } else {
            return equirectRect.contains(point)
        }
    }

    var aperturePath: Path {
        if projection == .equirectangular {
            return RoundedRectangle(cornerRadius: 10.0, style: .continuous).path(in: equirectRect)
        } else {
            return Path(ellipseIn: circularDomeRect)
        }
    }

    /// 【业务意图】：将引擎归一化投影平面坐标 `[-1, 1]` 映射为当前画布可视像素坐标。
    /// 【边界条件】：兼容等距柱状展开与圆形极坐标/立体投影。
    /// 【副作用说明】：纯函数。
    func canvasPoint(for normalized: Vector2D) -> CGPoint {
        if projection == .equirectangular {
            let rect = equirectRect
            return CGPoint(
                x: rect.midX + CGFloat(normalized.x) * (rect.width * 0.5),
                y: rect.midY - CGFloat(normalized.y) * (rect.height * 0.5)
            )
        } else {
            let r = circularRadius
            return CGPoint(
                x: center.x + CGFloat(normalized.x) * r,
                y: center.y - CGFloat(normalized.y) * r
            )
        }
    }

    /// 【业务意图】：将用户在画布上的点击像素位置逆映射回天球引擎归一化平面坐标，用于点击拾取天体。
    /// 【边界条件】：点击超出有效孔径容差外返回 `nil`，除数安全兜底。
    /// 【副作用说明】：纯函数。
    func normalizedPoint(from canvasPoint: CGPoint) -> Vector2D? {
        if projection == .equirectangular {
            let rect = equirectRect
            guard rect.width > 1.0, rect.height > 1.0 else { return nil }
            let nx = Double((canvasPoint.x - rect.midX) / (rect.width * 0.5))
            let ny = Double((rect.midY - canvasPoint.y) / (rect.height * 0.5))
            guard abs(nx) <= 1.05 && abs(ny) <= 1.05 else { return nil }
            return Vector2D(x: min(1.0, max(-1.0, nx)), y: min(1.0, max(-1.0, ny)))
        } else {
            let r = circularRadius
            guard r > 1.0 else { return nil }
            let nx = Double((canvasPoint.x - center.x) / r)
            let ny = Double((center.y - canvasPoint.y) / r)
            let vec = Vector2D(x: nx, y: ny)
            guard vec.magnitudeSquared <= 1.02 else { return nil }
            return vec
        }
    }
}
