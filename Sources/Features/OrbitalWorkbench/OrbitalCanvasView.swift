import SwiftUI

/// 【职责说明】：渲染 60fps 交互式物理轨道画布，集成多段发光轨迹、开普勒等面积扇区、CR3BP 拉格朗日等势线、矢量箭头、防重叠标牌及平移缩放点击手势。
/// 【设计模式】：表现层画布视图（Interactive Physics Canvas View）+ 装饰器组合（Decorator Pattern）。
/// 【设计原则】：遵循单一职责原则(SRP)与双主题对比度对等规范，所有视图状态变更严格派发给 `OrbitalWorkbenchViewModel`，视图内零 `Date()` 调用。
public struct OrbitalCanvasView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Bindable private var viewModel: OrbitalWorkbenchViewModel
    private let includesBackdrop: Bool

    @State private var activePanTranslation: CGSize = .zero
    @State private var gestureBaseZoom: Double?

    /// 【业务意图】：初始化交互式轨道矢量画布视图。
    /// 【边界条件】：`includesBackdrop` 默认为 `true`，确保独立展示与嵌入工作台容器均能呈现天文台背景网点与暗角。
    /// 【副作用说明】：无。
    public init(
        viewModel: OrbitalWorkbenchViewModel,
        includesBackdrop: Bool = true
    ) {
        self.viewModel = viewModel
        self.includesBackdrop = includesBackdrop
    }

    /// 构建包含矢量画布、防重叠标牌层、物理尺度卡尺与顶/底 HUD 快捷控件的完整视口。
    ///
    /// - 【业务意图】：在 Dark（深空天文台）与 Light（白昼蓝图档案）模式下都保持清晰几何层级与 393pt 零重叠体验。
    /// - 【边界条件】：所有交互控件严格遵守最小 `44pt` 触控热区，支持双击复位相机与点击机动节点选中。
    /// - 【副作用说明】：手势操作驱动视图模型相机与节点选中态更新。
    public var body: some View {
        let baseContent = GeometryReader { geometry in
            let size = geometry.size
            let viewport = buildViewport(for: size)
            let payload = buildRenderPayload()
            let callouts: [OrbitalCalloutPlacement] = payload.map {
                OrbitalCanvasRenderer.buildCalloutPlacements(viewport: viewport, payload: $0)
            } ?? []

            ZStack {
                if let payload {
                    Canvas(rendersAsynchronously: false) { context, _ in
                        OrbitalCanvasRenderer.renderScene(
                            in: &context,
                            viewport: viewport,
                            payload: payload
                        )
                    }
                    .frame(width: size.width, height: size.height)
                    .contentShape(Rectangle())
                    .gesture(canvasPanAndTapGesture(viewport: viewport, payload: payload))
                    .simultaneousGesture(canvasMagnifyGesture)
                    .onTapGesture(count: 2) {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85)) {
                            viewModel.resetCameraViewport()
                        }
                    }

                    calloutLeaderLinesLayer(placements: callouts)
                        .allowsHitTesting(false)

                    calloutPillsLayer(placements: callouts)
                } else {
                    EmptyObservatoryStateView(
                        kind: .keplerEllipse,
                        eyebrow: "ORBITAL WORKBENCH",
                        title: "Preparing Trajectory Solver",
                        message: "Loading Keplerian elements and symplectic integrator channels."
                    )
                    .padding(theme.layout.spacingMD)
                }

                hudOverlayLayer(viewport: viewport, availableWidth: size.width)
            }
            .frame(width: size.width, height: size.height)
            .clipped()
            .apsisFaultBeacon(
                isActive: viewModel.isFaultModeActive || (viewModel.currentTelemetry?.isSubsurfaceImpactWarning ?? false),
                severity: (viewModel.currentTelemetry?.isSubsurfaceImpactWarning ?? false) ? .criticalError : .faultActive,
                cornerRadius: theme.layout.radiusCard,
                badgeLabel: (viewModel.currentTelemetry?.isSubsurfaceImpactWarning ?? false)
                    ? "IMPACT RISK"
                    : (viewModel.isFaultModeActive ? "FAULT ACTIVE" : nil)
            )
        }

        if includesBackdrop {
            baseContent
                .apsisObservatoryCanvas(
                    style: .orbitalPolar,
                    configuration: .standard,
                    ignoresSafeArea: false
                )
        } else {
            baseContent
        }
    }

    // MARK: - Viewport & Render Payload Assembly

    private func buildViewport(for size: CGSize) -> OrbitalViewportTransform {
        let combinedPan = CGSize(
            width: viewModel.canvasPanOffset.width + activePanTranslation.width,
            height: viewModel.canvasPanOffset.height + activePanTranslation.height
        )
        let samples = viewModel.simulationResult?.samples ?? []
        let bodyR = viewModel.activeCentralBody.equatorialRadiusMeters
        let incRad = viewModel.simulationResult?.finalElements.inclinationRad ?? 0.0

        return OrbitalViewportTransform.make(
            canvasSize: size,
            samples: samples,
            referenceConicPoints: viewModel.referenceConicPoints,
            centralBodyRadiusMeters: bodyR,
            focusMode: viewModel.cameraFocusMode,
            focusedSample: viewModel.activeTrajectorySample,
            userZoomScale: viewModel.canvasZoomScale,
            userPanOffset: combinedPan,
            inclinationRad: incRad
        )
    }

    private func buildRenderPayload() -> OrbitalCanvasRenderer.RenderPayload? {
        guard let result = viewModel.simulationResult else { return nil }
        return OrbitalCanvasRenderer.RenderPayload(
            result: result,
            referenceConicPoints: viewModel.referenceConicPoints,
            activeSample: viewModel.activeTrajectorySample,
            velocityDecomposition: viewModel.currentVelocityDecomposition,
            selectedBurnNodeIndex: viewModel.selectedBurnNodeIndex,
            showVectors: viewModel.workbenchState.showVelocityVectors,
            showApsisCalipers: viewModel.workbenchState.showApsisCalipers,
            showEqualAreaWedges: viewModel.showEqualAreaWedges,
            showLagrangeOverlay: viewModel.showLagrangeOverlay,
            lagrangeOverlay: viewModel.lagrangeOverlayModel,
            faultNominalSamples: viewModel.faultNominalSamples,
            faultCorruptedSamples: viewModel.faultCorruptedSamples,
            theme: theme
        )
    }

    // MARK: - Interactive Canvas Gestures (Pan, Pinch Zoom & Tap-Burn-Node)

    private func canvasPanAndTapGesture(
        viewport: OrbitalViewportTransform,
        payload: OrbitalCanvasRenderer.RenderPayload
    ) -> some Gesture {
        DragGesture(minimumDistance: 0.0, coordinateSpace: .local)
            .onChanged { value in
                let dist = hypot(value.translation.width, value.translation.height)
                if dist > 4.0 {
                    activePanTranslation = value.translation
                }
            }
            .onEnded { value in
                let dist = hypot(value.translation.width, value.translation.height)
                if dist <= 6.0 {
                    activePanTranslation = .zero
                    handleCanvasTap(at: value.location, viewport: viewport, payload: payload)
                } else {
                    viewModel.canvasPanOffset = CGSize(
                        width: viewModel.canvasPanOffset.width + value.translation.width,
                        height: viewModel.canvasPanOffset.height + value.translation.height
                    )
                    activePanTranslation = .zero
                }
            }
    }

    private var canvasMagnifyGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let startZoom = gestureBaseZoom ?? viewModel.canvasZoomScale
                if gestureBaseZoom == nil {
                    gestureBaseZoom = startZoom
                }
                let updated = startZoom * value.magnification
                viewModel.canvasZoomScale = min(12.0, max(0.25, updated))
            }
            .onEnded { _ in
                gestureBaseZoom = nil
            }
    }

    private func handleCanvasTap(
        at location: CGPoint,
        viewport: OrbitalViewportTransform,
        payload: OrbitalCanvasRenderer.RenderPayload
    ) {
        let samples = payload.result.samples
        guard !samples.isEmpty else { return }

        var closestNodeIndex: Int?
        var bestDistance: CGFloat = 34.0

        for (index, node) in payload.result.missionProfile.burnNodes.enumerated() {
            let epoch = node.triggerEpochSeconds
            if let match = samples.min(by: { abs($0.elapsedSeconds - epoch) < abs($1.elapsedSeconds - epoch) }) {
                let pt = viewport.screenPoint(for: match.positionMeters)
                let dist = hypot(location.x - pt.x, location.y - pt.y)
                if dist < bestDistance {
                    bestDistance = dist
                    closestNodeIndex = index
                }
            }
        }

        if let closestNodeIndex {
            viewModel.selectBurnNode(at: closestNodeIndex, jumpScrubberToNode: true)
        }
    }

    // MARK: - Non-Overlapping Clamped Callout Pill Layers

    private func calloutLeaderLinesLayer(placements: [OrbitalCalloutPlacement]) -> some View {
        Canvas(rendersAsynchronously: false) { context, _ in
            for item in placements {
                let dist = hypot(item.pillCenter.x - item.anchorPoint.x, item.pillCenter.y - item.anchorPoint.y)
                guard dist > 6.0 else { continue }
                var line = Path()
                line.move(to: item.anchorPoint)
                line.addLine(to: item.pillCenter)
                context.stroke(
                    line,
                    with: .color(calloutAccentColor(for: item.kind, readable: false).opacity(0.55)),
                    style: StrokeStyle(lineWidth: 0.9, dash: [2.5, 2.5])
                )
            }
        }
    }

    private func calloutPillsLayer(placements: [OrbitalCalloutPlacement]) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(placements) { item in
                calloutPillView(for: item)
                    .position(item.pillCenter)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func calloutPillView(for item: OrbitalCalloutPlacement) -> some View {
        let vividColor = calloutAccentColor(for: item.kind, readable: false)
        let textColor = calloutAccentColor(for: item.kind, readable: true)
        let isSelectedBurn = isSelectedBurnCallout(item)

        let labelContent = VStack(alignment: .leading, spacing: 1.0) {
            Text(item.title)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(textColor)
                .lineLimit(1)

            if let detail = item.detail, !detail.isEmpty {
                Text(detail)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.colors.inkSecondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 8.0)
        .padding(.vertical, 4.0)
        .background {
            RoundedRectangle(cornerRadius: 7.0, style: .continuous)
                .fill(theme.colors.surfaceOverlay.opacity(theme.isDark ? 0.88 : 0.95))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 7.0, style: .continuous)
                .strokeBorder(
                    vividColor.opacity(isSelectedBurn ? 0.95 : 0.55),
                    lineWidth: isSelectedBurn ? 1.5 : theme.layout.hairlineWidth
                )
        }
        .apsisGlow(
            color: vividColor,
            isActive: isSelectedBurn || item.kind == .spacecraft,
            intensity: .subtle,
            cornerRadius: 7.0
        )

        if let nodeID = item.associatedNodeID {
            Button {
                viewModel.selectBurnNode(byID: nodeID)
            } label: {
                labelContent
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Select maneuver node \(item.title)")
        } else {
            labelContent
                .allowsHitTesting(false)
        }
    }

    private func isSelectedBurnCallout(_ item: OrbitalCalloutPlacement) -> Bool {
        guard let nodeID = item.associatedNodeID,
              let nodes = viewModel.simulationResult?.missionProfile.burnNodes,
              viewModel.selectedBurnNodeIndex < nodes.count
        else {
            return false
        }
        return nodes[viewModel.selectedBurnNodeIndex].id == nodeID
    }

    private func calloutAccentColor(for kind: OrbitalCalloutKind, readable: Bool) -> Color {
        switch kind {
        case .periapsis:
            return readable ? theme.colors.accentGoldReadable : theme.colors.accentGold
        case .apoapsis, .spacecraft:
            return readable ? theme.colors.accentCyanReadable : theme.colors.accentCyan
        case .burnNode:
            return readable ? theme.colors.semanticEmeraldReadable : theme.colors.semanticEmerald
        case .centralBody:
            return theme.colors.inkPrimary
        case .lagrangePoint:
            return readable ? theme.colors.semanticVioletReadable : theme.colors.semanticViolet
        }
    }

    // MARK: - Top & Bottom Observatory HUD Overlays

    private func hudOverlayLayer(viewport: OrbitalViewportTransform, availableWidth: CGFloat) -> some View {
        let isCompact = availableWidth < 460.0

        return VStack(spacing: 0.0) {
            topHudStrip(isCompact: isCompact)
                .padding(.horizontal, theme.layout.spacingSM)
                .padding(.top, isCompact ? 54.0 : 58.0)

            Spacer(minLength: 0.0)

            if viewModel.showEqualAreaWedges,
               let wedge = viewModel.simulationResult?.equalAreaWedges.first {
                equalAreaTheoremBanner(sampleWedge: wedge)
                    .padding(.horizontal, theme.layout.spacingSM)
                    .padding(.bottom, 6.0)
            }

            if viewModel.showLagrangeOverlay {
                lagrangeSystemQuickStrip
                    .padding(.horizontal, theme.layout.spacingSM)
                    .padding(.bottom, 6.0)
            }

            bottomHudControlsBar(viewport: viewport, isCompact: isCompact)
                .padding(.horizontal, theme.layout.spacingSM)
                .padding(.bottom, theme.layout.spacingSM)
        }
    }

    private func topHudStrip(isCompact: Bool) -> some View {
        let regime = viewModel.simulationResult?.finalGeometry.regime ?? .elliptical
        let integrator = viewModel.workbenchState.missionProfile.integratorKind
        let drift = viewModel.simulationResult?.invariantReport.maxRelativeEnergyDrift ?? 0.0
        let regimeColor = regime.isClosedPeriodic ? theme.colors.accentCyanReadable : theme.colors.semanticCoralReadable
        let driftColor = integrator == .rk4 && drift > 1e-6
            ? theme.colors.accentGoldReadable
            : theme.colors.semanticEmeraldReadable

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingXS) {
                regimeChip(title: regime.displayTitle, color: regimeColor)
                integratorDriftChip(integrator: integrator, drift: drift, color: driftColor)
                Spacer(minLength: 0.0)
            }

            HStack(spacing: theme.layout.spacingXS) {
                regimeChip(title: regime.isClosedPeriodic ? "Bound Orbit" : "Hyperbolic", color: regimeColor)
                integratorDriftChip(integrator: integrator, drift: drift, color: driftColor, compact: true)
                Spacer(minLength: 0.0)
            }
        }
    }

    private func regimeChip(title: String, color: Color) -> some View {
        overlayCapsuleChrome {
            HStack(spacing: 6.0) {
                Circle()
                    .fill(color)
                    .frame(width: 6.0, height: 6.0)

                Text(title.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: color, clampDynamicType: true)
                    .lineLimit(1)
            }
        }
    }

    private func integratorDriftChip(
        integrator: OrbitalIntegratorKind,
        drift: Double,
        color: Color,
        compact: Bool = false
    ) -> some View {
        let shortName: String
        switch integrator {
        case .keplerAnalytic: shortName = "KEPLER"
        case .velocityVerlet: shortName = "VERLET"
        case .rk4: shortName = "RK4"
        case .yoshidaSymplectic4: shortName = "YOSHIDA-4"
        }
        let driftStr = OrbitalFormattingHelpers.formatScientificDrift(drift)

        return overlayCapsuleChrome {
            HStack(spacing: 5.0) {
                Text(shortName)
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)

                if !compact {
                    Text("ΔE \(driftStr)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(color)
                        .lineLimit(1)
                }
            }
        }
    }

    private func overlayCapsuleChrome<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .padding(.horizontal, 10.0)
            .padding(.vertical, 6.0)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfaceOverlay.opacity(theme.isDark ? 0.86 : 0.94))
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
            }
    }

    private func equalAreaTheoremBanner(sampleWedge: KeplerEqualAreaWedge) -> some View {
        let dtLabel = OrbitalFormattingHelpers.formatDuration(sampleWedge.durationSeconds)
        let errPct = String(format: "%.2f%%", sampleWedge.areaDiscrepancyRelative * 100.0)

        return HStack(spacing: 8.0) {
            Image(systemName: "chart.pie.fill")
                .font(.system(size: 12.0, weight: .semibold))
                .foregroundStyle(theme.colors.accentGoldReadable)

            Text("EQUAL-AREA WEDGES (Δt = \(dtLabel) · Error \(errPct))")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkPrimary, clampDynamicType: true)
                .lineLimit(1)

            Spacer(minLength: 0.0)
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 6.0)
        .apsisInstrumentBezel(tone: .overlay, cornerRadius: 10.0, showCornerTicks: false)
    }

    private var lagrangeSystemQuickStrip: some View {
        let systems: [LagrangeSystemSpec] = [.earthMoon, .sunEarth, .sunJupiter]
        return HStack(spacing: 6.0) {
            Text("CR3BP")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticVioletReadable, clampDynamicType: true)

            ForEach(systems) { sys in
                let isSelected = viewModel.selectedLagrangeSystem.id == sys.id
                Button {
                    viewModel.selectLagrangeSystem(sys)
                } label: {
                    Text("\(sys.primaryBodyName)–\(sys.secondaryBodyName)")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary)
                        .padding(.horizontal, 8.0)
                        .padding(.vertical, 5.0)
                        .background {
                            Capsule(style: .continuous)
                                .fill(isSelected ? theme.colors.semanticVioletReadable : theme.colors.surfacePrimary)
                        }
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0.0)
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 6.0)
        .apsisInstrumentBezel(tone: .overlay, cornerRadius: 10.0, showCornerTicks: false)
    }

    private func bottomHudControlsBar(viewport: OrbitalViewportTransform, isCompact: Bool) -> some View {
        let scaleBar = viewport.calibratedScaleBar()
        let isOffsetCamera = abs(viewModel.canvasZoomScale - 1.0) > 0.04
            || abs(viewModel.canvasPanOffset.width) > 4.0
            || abs(viewModel.canvasPanOffset.height) > 4.0

        return HStack(alignment: .bottom, spacing: theme.layout.spacingXS) {
            // 左下角：物理刻度卡尺与相机聚焦控制
            VStack(alignment: .leading, spacing: 6.0) {
                HStack(spacing: 6.0) {
                    cameraFocusChip

                    if isOffsetCamera {
                        Button {
                            withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.85)) {
                                viewModel.resetCameraViewport()
                            }
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 12.0, weight: .bold))
                                .foregroundStyle(theme.colors.accentGoldReadable)
                                .frame(width: 34.0, height: 34.0)
                                .background {
                                    Circle()
                                        .fill(theme.colors.surfaceOverlay.opacity(0.92))
                                        .overlay {
                                            Circle()
                                                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                                        }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Reset Orbit Camera Zoom and Pan")
                    }
                }

                // 物理距离比例尺标线
                VStack(alignment: .leading, spacing: 2.0) {
                    HStack(spacing: 0.0) {
                        Rectangle()
                            .fill(theme.colors.inkSecondary)
                            .frame(width: 1.5, height: 6.0)
                        Rectangle()
                            .fill(theme.colors.inkSecondary)
                            .frame(width: scaleBar.widthPt, height: 1.5)
                        Rectangle()
                            .fill(theme.colors.inkSecondary)
                            .frame(width: 1.5, height: 6.0)
                    }
                    Text(scaleBar.label)
                        .font(.system(size: 10.0, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(theme.colors.inkSecondary)
                }
                .padding(.horizontal, 8.0)
                .padding(.vertical, 5.0)
                .background {
                    RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                        .fill(theme.colors.surfaceOverlay.opacity(theme.isDark ? 0.78 : 0.90))
                }
            }

            Spacer(minLength: theme.layout.spacingXS)

            // 右下角：三大矢量/物理图层即时切换胶囊
            HStack(spacing: 6.0) {
                layerToggleButton(
                    title: isCompact ? nil : "Vectors",
                    systemImage: "arrow.up.right",
                    isActive: viewModel.workbenchState.showVelocityVectors,
                    accent: theme.colors.accentCyanReadable,
                    accessibilityLabel: "Toggle Velocity and Gravity Vectors"
                ) {
                    viewModel.toggleVectors()
                }

                layerToggleButton(
                    title: isCompact ? nil : "Areas",
                    systemImage: "chart.pie.fill",
                    isActive: viewModel.showEqualAreaWedges,
                    accent: theme.colors.accentGoldReadable,
                    accessibilityLabel: "Toggle Kepler Equal-Area Wedges"
                ) {
                    viewModel.toggleEqualAreaWedges()
                }

                layerToggleButton(
                    title: isCompact ? nil : "L1–L5",
                    systemImage: "point.3.connected.trianglepath.dotted",
                    isActive: viewModel.showLagrangeOverlay,
                    accent: theme.colors.semanticVioletReadable,
                    accessibilityLabel: "Toggle CR3BP Lagrange Contours"
                ) {
                    viewModel.toggleLagrangeOverlay()
                }
            }
        }
    }

    private var cameraFocusChip: some View {
        Button {
            let all = OrbitalCameraFocusMode.allCases
            if let idx = all.firstIndex(of: viewModel.cameraFocusMode) {
                viewModel.cameraFocusMode = all[(idx + 1) % all.count]
            }
        } label: {
            HStack(spacing: 5.0) {
                Image(systemName: viewModel.cameraFocusMode.systemImage)
                    .font(.system(size: 11.5, weight: .semibold))
                Text(viewModel.cameraFocusMode.displayTitle)
                    .font(.system(size: 11.0, weight: .semibold, design: .default))
                    .lineLimit(1)
            }
            .foregroundStyle(theme.colors.inkPrimary)
            .padding(.horizontal, 10.0)
            .frame(minHeight: 36.0)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfaceOverlay.opacity(0.92))
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Cycle Camera Focus Mode")
        .accessibilityValue(viewModel.cameraFocusMode.displayTitle)
    }

    private func layerToggleButton(
        title: String?,
        systemImage: String,
        isActive: Bool,
        accent: Color,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5.0) {
                Image(systemName: systemImage)
                    .font(.system(size: 12.5, weight: .semibold))
                if let title, !title.isEmpty {
                    Text(title)
                        .font(.system(size: 11.5, weight: .semibold, design: .default))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(isActive ? theme.colors.onAccentInk : theme.colors.inkSecondary)
            .padding(.horizontal, title == nil ? 0.0 : 11.0)
            .frame(
                minWidth: theme.layout.minimumTouchTarget,
                minHeight: theme.layout.minimumTouchTarget
            )
            .background {
                Capsule(style: .continuous)
                    .fill(isActive ? accent : theme.colors.surfaceOverlay.opacity(0.92))
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(
                                isActive ? accent : theme.colors.borderHairline,
                                lineWidth: theme.layout.hairlineWidth
                            )
                    }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isActive ? [.isSelected] : [])
    }
}
