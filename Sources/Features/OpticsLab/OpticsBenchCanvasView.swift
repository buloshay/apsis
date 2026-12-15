import Foundation
import SwiftUI

/// 【职责说明】：渲染高精度光学长凳矢量交互画布，含二次曲面镜片剖面、多色光束追迹、可拖拽焦平面游标、焦散显微放大镜与瞳面蜘蛛筋视图。
/// 【设计模式】：观察者视图 + 装饰器组合（Observer Canvas View + Decorator Modifiers）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯渲染隔离规范，画布内不执行 `Date()` 读取或阻塞 I/O。
public struct OpticsBenchCanvasView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: OpticsLabViewModel

    @State private var isDraggingFocalPlane: Bool = false
    @State private var dragBaseFocalZMM: Double?
    @State private var liveDragFocalZMM: Double?
    @State private var activePanStartOffsetZMM: Double?
    @State private var pinchStartZoomFactor: Double?
    @State private var overlayMetrics = OpticsBenchOverlayMetrics()

    /// 【业务意图】：使用光学实验台视图模型初始化主光学追迹画布。
    /// 【边界条件】：无特殊限制；视图模型未完成首次快照加载时优雅展示矢量棱镜加载引导视图。
    /// 【副作用说明】：交互手势会调度焦平面移动、平移缩放及元件选中变更。
    public init(viewModel: OpticsLabViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染自适应全屏光学长凳绘图区、悬浮遥测辅助胶囊、焦散显微窗与画布控制条。
    ///
    /// - 【业务意图】：在暗夜观测台与白昼档案纸双主题下提供像素级锐利的光线折射/反射物理直觉。
    /// - 【边界条件】：自动适配 393pt 紧凑屏与 iPad 宽屏分栏布局，所有悬浮按钮保证 >= 44pt 触控框架。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        GeometryReader { geometry in
            let isCompactWidth = geometry.size.width < 560.0 || horizontalSizeClass == .compact

            ZStack {
                if let snapshot = viewModel.snapshot {
                    let activeFocalZ = liveDragFocalZMM ?? snapshot.train.focalPlaneZMillimeters
                    let mapper = OpticsBenchCoordinateMapper(
                        snapshot: snapshot,
                        canvasSize: geometry.size,
                        zoomFactor: viewModel.canvasZoomFactor,
                        panOffsetZMM: viewModel.canvasPanOffsetZMM
                    )
                    let focalScreenX = mapper.screenPoint(zMM: activeFocalZ, yMM: 0.0).x
                    let isLoupeVisible = viewModel.overlayOptions.showsFocalCausticLoupe
                        && ((!isCompactWidth && geometry.size.height > 320.0) || geometry.size.height > 460.0)
                    let isPupilMaskVisible = viewModel.overlayOptions.showsPupilMaskInset && !isCompactWidth
                    let cursorLayout = OpticsFocalCursorLayout.resolve(
                        focalScreenX: focalScreenX,
                        canvasSize: geometry.size,
                        isCompact: isCompactWidth,
                        isLoupeVisible: isLoupeVisible,
                        isPupilMaskVisible: isPupilMaskVisible,
                        overlayMetrics: overlayMetrics
                    )

                    interactiveBenchCanvas(
                        snapshot: snapshot,
                        mapper: mapper,
                        focalZMM: activeFocalZ,
                        sensorMaxBotY: cursorLayout.sensorMaxBotY,
                        isCompact: isCompactWidth
                    )
                    .apsisObservatoryCanvas(
                        style: .opticalBench,
                        configuration: ObservatoryGridConfiguration(
                            gridPitch: 28.0,
                            starCount: 0,
                            polarRingCount: 3,
                            showsCrosshairs: false,
                            vignetteStrength: 0.45
                        ),
                        ignoresSafeArea: false
                    )
                    .apsisReticleScale(
                        ReticleScaleConfiguration(
                            range: mapper.minZMM...mapper.maxZMM,
                            majorDivisions: isCompactWidth ? 5 : 8,
                            minorSubdivisions: 4,
                            unitLabel: "mm",
                            edge: .bottom,
                            showsBoundaryLabels: true,
                            majorTickLength: 9.0,
                            emphasizesZeroMark: false
                        ),
                        edgeInset: isCompactWidth ? 18.0 : 28.0
                    )
                    .apsisFaultBeacon(
                        isActive: snapshot.activeFaultScenario != nil,
                        severity: .faultActive,
                        cornerRadius: 12.0,
                        badgeLabel: snapshot.activeFaultScenario?.id
                    )

                    benchOverlayChrome(
                        snapshot: snapshot,
                        focalZMM: activeFocalZ,
                        cursorLayout: cursorLayout,
                        isCompact: isCompactWidth,
                        isLoupeVisible: isLoupeVisible,
                        isPupilMaskVisible: isPupilMaskVisible
                    )
                } else {
                    VStack {
                        Spacer()
                        EmptyObservatoryStateView(
                            kind: .opticalPrism,
                            eyebrow: "OPTICS BENCH",
                            title: "Calibrating Ray-Tracing Bench",
                            message: "Assembling Schott Sellmeier dispersion tables and conic optical prescriptions."
                        )
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .apsisObservatoryCanvas(style: .opticalBench, ignoresSafeArea: false)
                }
            }
            .coordinateSpace(name: OpticsBenchOverlayMetrics.coordinateSpaceName)
            .onPreferenceChange(OpticsBenchOverlayMetricsKey.self) { updatedMetrics in
                if overlayMetrics != updatedMetrics {
                    overlayMetrics = updatedMetrics
                }
            }
        }
    }

    // MARK: - 主交互矢量画布与手势

    private func interactiveBenchCanvas(
        snapshot: OpticsWorkbenchSnapshot,
        mapper: OpticsBenchCoordinateMapper,
        focalZMM: Double,
        sensorMaxBotY: CGFloat,
        isCompact: Bool
    ) -> some View {
        let focalScreenX = mapper.screenPoint(zMM: focalZMM, yMM: 0.0).x

        return Canvas(rendersAsynchronously: false) { context, size in
            guard size.width > 40.0, size.height > 40.0 else { return }
            let drawingContext = OpticsBenchCanvasRenderer(
                snapshot: snapshot,
                mapper: mapper,
                focalZMM: focalZMM,
                sensorMaxBotY: sensorMaxBotY,
                selectedElementIndex: viewModel.selectedElementIndex,
                overlayOptions: viewModel.overlayOptions,
                theme: theme,
                isCompact: isCompact
            )
            drawingContext.renderAllLayers(in: &context, size: size)
        }
        .contentShape(Rectangle())
        .gesture(
            MagnifyGesture()
                .onChanged { value in
                    let base = pinchStartZoomFactor ?? viewModel.canvasZoomFactor
                    pinchStartZoomFactor = base
                    let clamped = min(5.0, max(0.6, base * Double(value.magnification)))
                    viewModel.canvasZoomFactor = clamped
                }
                .onEnded { _ in
                    pinchStartZoomFactor = nil
                }
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 8.0)
                .onChanged { value in
                    let nearFocalCursor = abs(value.startLocation.x - focalScreenX) <= 28.0
                    if nearFocalCursor || isDraggingFocalPlane {
                        isDraggingFocalPlane = true
                        let baseZ = dragBaseFocalZMM ?? snapshot.train.focalPlaneZMillimeters
                        dragBaseFocalZMM = baseZ
                        let deltaZ = Double(value.translation.width) / max(1e-5, mapper.zScalePtPerMM)
                        let targetZ = min(max(baseZ + deltaZ, -150.0), 2_400.0)
                        liveDragFocalZMM = targetZ
                        viewModel.scheduleParameterTask {
                            await viewModel.setFocalPlaneZ(targetZ, coalesce: true)
                        }
                    } else {
                        let startPan = activePanStartOffsetZMM ?? viewModel.canvasPanOffsetZMM
                        activePanStartOffsetZMM = startPan
                        let panDeltaZ = -Double(value.translation.width) / max(1e-5, mapper.zScalePtPerMM)
                        viewModel.canvasPanOffsetZMM = min(600.0, max(-600.0, startPan + panDeltaZ))
                    }
                }
                .onEnded { _ in
                    isDraggingFocalPlane = false
                    dragBaseFocalZMM = nil
                    liveDragFocalZMM = nil
                    activePanStartOffsetZMM = nil
                }
        )
    }

    private func focalCursorHandleChip(
        focalZMM: Double,
        cursorLayout: OpticsFocalCursorLayout,
        isDiffractionLimited: Bool
    ) -> some View {
        let accentColor = isDiffractionLimited ? theme.colors.semanticEmerald : theme.colors.accentCyan
        let textColor = isDiffractionLimited ? theme.colors.semanticEmeraldReadable : theme.colors.accentCyanReadable

        return VStack(spacing: 2.0) {
            HStack(spacing: 4.0) {
                Image(systemName: "arrow.left.and.right")
                    .font(.system(size: 9.0, weight: .bold))
                Text(String(format: "Z %.1f mm", focalZMM))
                    .apsisTextStyle(.badgeCounter, color: textColor, clampDynamicType: true)
            }
            .foregroundStyle(textColor)
            .padding(.horizontal, 8.0)
            .padding(.vertical, 4.0)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfaceOverlay.opacity(0.95))
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(accentColor.opacity(isDraggingFocalPlane ? 1.0 : 0.65), lineWidth: isDraggingFocalPlane ? 1.6 : 1.0)
            }
            .apsisGlow(color: accentColor, isActive: isDraggingFocalPlane, intensity: .subtle)
        }
        .position(x: cursorLayout.chipCenterX, y: cursorLayout.chipCenterY)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - 叠加辅助窗格（焦散显微放大镜、瞳面遮拦图、画布工具条与顶层焦面游标胶囊）

    @ViewBuilder
    private func benchOverlayChrome(
        snapshot: OpticsWorkbenchSnapshot,
        focalZMM: Double,
        cursorLayout: OpticsFocalCursorLayout,
        isCompact: Bool,
        isLoupeVisible: Bool,
        isPupilMaskVisible: Bool
    ) -> some View {
        ZStack {
            VStack(spacing: 0.0) {
                Spacer(minLength: 0.0)

                HStack(alignment: .bottom, spacing: theme.layout.spacingSM) {
                    if isPupilMaskVisible {
                        EntrancePupilMaskInsetView(snapshot: snapshot)
                            .background {
                                GeometryReader { proxy in
                                    Color.clear.preference(
                                        key: OpticsBenchOverlayMetricsKey.self,
                                        value: OpticsBenchOverlayMetrics(
                                            pupilFrame: proxy.frame(in: .named(OpticsBenchOverlayMetrics.coordinateSpaceName))
                                        )
                                    )
                                }
                            }
                    }

                    Spacer(minLength: 0.0)

                    if isLoupeVisible {
                        FocalCausticMagnifierView(
                            snapshot: snapshot,
                            focalZMM: focalZMM,
                            spectralFilter: viewModel.overlayOptions.spectralFilter,
                            isCompact: isCompact
                        )
                        .background {
                            GeometryReader { proxy in
                                Color.clear.preference(
                                    key: OpticsBenchOverlayMetricsKey.self,
                                    value: OpticsBenchOverlayMetrics(
                                        loupeFrame: proxy.frame(in: .named(OpticsBenchOverlayMetrics.coordinateSpaceName))
                                    )
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, theme.layout.spacingSM)
                .padding(.bottom, 6.0)

                bottomCanvasControlsBar(snapshot: snapshot, isCompact: isCompact)
                    .padding(.horizontal, theme.layout.spacingSM)
                    .padding(.bottom, 28.0)
                    .background {
                        GeometryReader { proxy in
                            Color.clear.preference(
                                key: OpticsBenchOverlayMetricsKey.self,
                                value: OpticsBenchOverlayMetrics(
                                    controlsMinY: proxy.frame(in: .named(OpticsBenchOverlayMetrics.coordinateSpaceName)).minY
                                )
                            )
                        }
                    }
            }

            // 焦平面可抓取操作柄标记置于焦散放大镜之上层，避免被放大镜边框遮蔽
            focalCursorHandleChip(
                focalZMM: focalZMM,
                cursorLayout: cursorLayout,
                isDiffractionLimited: snapshot.metrics.isDiffractionLimited
            )
        }
    }

    private func bottomCanvasControlsBar(
        snapshot: OpticsWorkbenchSnapshot,
        isCompact: Bool
    ) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingXS) {
                diffractionLimitStatusPill(snapshot: snapshot, isCompact: isCompact)
                spectralFilterBar
                Spacer(minLength: 4.0)
                overlayControlButtons(isCompact: false)
            }

            VStack(alignment: .leading, spacing: 0.0) {
                HStack(spacing: 6.0) {
                    diffractionLimitStatusPill(snapshot: snapshot, isCompact: isCompact)
                    Spacer(minLength: 4.0)
                    overlayControlButtons(isCompact: true)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    spectralFilterBar
                }
            }
        }
    }

    private func diffractionLimitStatusPill(
        snapshot: OpticsWorkbenchSnapshot,
        isCompact: Bool
    ) -> some View {
        let isDiff = snapshot.metrics.isDiffractionLimited
        let hasFault = snapshot.activeFaultScenario != nil
        let statusColor: Color = hasFault
            ? theme.colors.semanticCoral
            : (isDiff ? theme.colors.semanticEmerald : theme.colors.accentGold)
        let readableColor: Color = hasFault
            ? theme.colors.semanticCoralReadable
            : (isDiff ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable)
        let titleText: String
        if let fault = snapshot.activeFaultScenario {
            titleText = "FAULT: \(fault.id)"
        } else if isDiff {
            let prefix = isCompact ? "DIFF LIM" : "DIFFRACTION LIMITED"
            titleText = String(format: "%@ · S %.2f", prefix, snapshot.metrics.strehlRatioEstimate)
        } else {
            titleText = String(format: "ABERRATED · S %.2f", snapshot.metrics.strehlRatioEstimate)
        }

        return HStack(spacing: 5.0) {
            Circle()
                .fill(statusColor)
                .frame(width: 7.0, height: 7.0)

            Text(titleText)
                .apsisTextStyle(.badgeCounter, color: readableColor, clampDynamicType: true)
                .lineLimit(1)
                .minimumScaleFactor(0.90)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 6.0)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.surfaceOverlay.opacity(0.92))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(statusColor.opacity(0.55), lineWidth: theme.layout.hairlineWidth)
                }
        }
        .accessibilityIdentifier("apsis.optics.diffractionStatusPill")
    }

    private var spectralFilterBar: some View {
        HStack(spacing: 4.0) {
            ForEach(OpticsSpectralDisplayFilter.allCases) { filter in
                let isSelected = viewModel.overlayOptions.spectralFilter == filter
                Button {
                    viewModel.overlayOptions.spectralFilter = filter
                } label: {
                    Text(filter.title)
                        .apsisTextStyle(
                            .telemetryAxis,
                            color: isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary,
                            clampDynamicType: true
                        )
                        .padding(.horizontal, 8.0)
                        .padding(.vertical, 5.0)
                        .frame(minHeight: 30.0)
                        .background {
                            Capsule(style: .continuous)
                                .fill(isSelected ? spectralFilterTint(filter) : theme.colors.surfaceOverlay.opacity(0.86))
                                .overlay {
                                    Capsule(style: .continuous)
                                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                                }
                        }
                        .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("apsis.optics.spectralFilter.\(filter.rawValue)")
            }
        }
    }

    private func spectralFilterTint(_ filter: OpticsSpectralDisplayFilter) -> Color {
        switch filter {
        case .polychromatic: return theme.colors.accentCyanReadable
        case .fLineBlue: return theme.colors.rayBlue
        case .eLineGreen: return theme.colors.rayGreen
        case .cLineRed: return theme.colors.rayRed
        }
    }

    private func overlayControlButtons(isCompact: Bool) -> some View {
        HStack(spacing: 2.0) {
            Button {
                viewModel.overlayOptions.showsFocalCausticLoupe.toggle()
            } label: {
                Image(systemName: "plus.magnifyingglass")
                    .font(.system(size: 13.0, weight: .semibold))
                    .foregroundStyle(
                        viewModel.overlayOptions.showsFocalCausticLoupe
                            ? theme.colors.accentCyanReadable
                            : theme.colors.inkMuted
                    )
                    .frame(width: 34.0, height: 34.0)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                    .frame(
                        minWidth: theme.layout.minimumTouchTarget,
                        minHeight: theme.layout.minimumTouchTarget
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Toggle Focal Caustic Magnifier")

            Button {
                viewModel.scheduleParameterTask {
                    await viewModel.autoFocusSnap()
                }
            } label: {
                HStack(spacing: 4.0) {
                    Image(systemName: "scope")
                        .font(.system(size: 12.0, weight: .semibold))
                    if !isCompact {
                        Text("Focus")
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.onAccentInk, clampDynamicType: true)
                    }
                }
                .foregroundStyle(theme.colors.onAccentInk)
                .padding(.horizontal, isCompact ? 10.0 : 12.0)
                .frame(minHeight: 34.0)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
                }
                .frame(
                    minWidth: theme.layout.minimumTouchTarget,
                    minHeight: theme.layout.minimumTouchTarget
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Auto-Focus Snap")
            .accessibilityIdentifier("apsis.optics.autoFocusButton")

            Button {
                viewModel.adjustZoom(by: 1.25)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 12.0, weight: .bold))
                    .foregroundStyle(theme.colors.inkPrimary)
                    .frame(width: 34.0, height: 34.0)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                    .frame(
                        minWidth: theme.layout.minimumTouchTarget,
                        minHeight: theme.layout.minimumTouchTarget
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Zoom In Optical Bench")

            Button {
                viewModel.resetCanvasViewport()
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(theme.colors.inkPrimary)
                    .frame(width: 34.0, height: 34.0)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                    .frame(
                        minWidth: theme.layout.minimumTouchTarget,
                        minHeight: theme.layout.minimumTouchTarget
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Reset Bench Viewport")
        }
    }
}

/// 【职责说明】：记录光学长凳底部叠加控件条、焦散显微放大镜及瞳面小窗在长凳坐标系内的实测边界框，确保动态双行切换与焦游标胶囊严格零遮挡。
/// 【设计模式】：轻量几何测量值对象（Overlay Layout Metrics DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 传递规范。
private struct OpticsBenchOverlayMetrics: Equatable, Sendable {
    static let coordinateSpaceName = "apsis.optics.benchCanvasSpace"
    var controlsMinY: CGFloat?
    var loupeFrame: CGRect?
    var pupilFrame: CGRect?
}

/// 【职责说明】：汇总长凳画布叠加辅助组件几何锚点的 SwiftUI `PreferenceKey`。
/// 【设计模式】：观察者布局偏好键（PreferenceKey Aggregator）。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct OpticsBenchOverlayMetricsKey: PreferenceKey {
    static let defaultValue = OpticsBenchOverlayMetrics()

    /// 合并底部控件栏、焦散放大镜与瞳面遮拦图层的边界测量值。
    ///
    /// - 【业务意图】：同一布局周期内聚合多个独立叠加窗格坐标，用于统一计算焦面胶囊安全停靠高度。
    /// - 【边界条件】：任一窗格隐藏时自动保留未赋值 `nil`，不滞留旧边界框。
    /// - 【副作用说明】：纯归约函数。
    static func reduce(value: inout OpticsBenchOverlayMetrics, nextValue: () -> OpticsBenchOverlayMetrics) {
        let next = nextValue()
        if let controlsMinY = next.controlsMinY {
            value.controlsMinY = controlsMinY
        }
        if let loupeFrame = next.loupeFrame {
            value.loupeFrame = loupeFrame
        }
        if let pupilFrame = next.pupilFrame {
            value.pupilFrame = pupilFrame
        }
    }
}

/// 【职责说明】：统一计算焦面游标胶囊 (`↔ Z ... mm`) 中心坐标及绿色 `SENSOR` 探测器垂线终止纵坐标，实现像素级防碰撞与零尾段穿透。
/// 【设计模式】：无状态布局几何计算器（Pure Layout Resolver）。
/// 【设计原则】：遵循单一职责原则(SRP)与多设备自适应几何对齐规范。
private struct OpticsFocalCursorLayout: Equatable {
    let chipCenterX: CGFloat
    let chipCenterY: CGFloat
    let sensorMaxBotY: CGFloat

    /// 根据实时实测或回退推算的控制栏、放大镜及瞳面矩形解算游标胶囊停靠坐标和探测器垂线底限。
    ///
    /// - 【业务意图】：在 iPad 双行控制栏 + 焦散放大镜下确保游标胶囊悬浮在 `CAUSTIC LOUPE` 上方 `>= 12pt`；在 iPhone 紧凑屏确保绿色垂线止于胶囊上方 `6pt` 处。
    /// - 【边界条件】：当画布高度受限时守卫最小顶部安全区与最小线段跨度，防止游标顶撞 HUD 遥测胶囊。
    /// - 【副作用说明】：纯函数。
    static func resolve(
        focalScreenX: CGFloat,
        canvasSize: CGSize,
        isCompact: Bool,
        isLoupeVisible: Bool,
        isPupilMaskVisible: Bool,
        overlayMetrics: OpticsBenchOverlayMetrics
    ) -> OpticsFocalCursorLayout {
        let chipHalfWidth: CGFloat = 58.0
        let chipHalfHeight: CGFloat = 12.0
        let minSafeY: CGFloat = isCompact ? 124.0 : 118.0
        let maxSafeX = max(chipHalfWidth, canvasSize.width - chipHalfWidth)
        let clampedX = min(max(focalScreenX, chipHalfWidth), maxSafeX)

        let isTwoRowFallback = isCompact || canvasSize.width < 720.0
        let fallbackControlsMinY = canvasSize.height - 28.0 - (isTwoRowFallback ? 70.0 : 34.0)
        let controlsMinY = overlayMetrics.controlsMinY ?? fallbackControlsMinY

        var chipY = controlsMinY - 10.0 - chipHalfHeight

        if isLoupeVisible {
            let loupeRect: CGRect
            if let measuredLoupe = overlayMetrics.loupeFrame {
                loupeRect = measuredLoupe
            } else {
                let loupeW: CGFloat = (isCompact ? 132.0 : 166.0) + 16.0
                let loupeH: CGFloat = (isCompact ? 68.0 : 76.0) + 36.0
                loupeRect = CGRect(
                    x: canvasSize.width - (isCompact ? 10.0 : 12.0) - loupeW,
                    y: controlsMinY - 6.0 - loupeH,
                    width: loupeW,
                    height: loupeH
                )
            }
            if clampedX + chipHalfWidth > loupeRect.minX - 6.0 {
                // 当焦平面进入右下角焦散放大镜水平投影区时，上移至放大镜上方并保留 >= 12pt 呼吸空隙
                chipY = min(chipY, loupeRect.minY - 12.0 - chipHalfHeight)
            }
        }

        if isPupilMaskVisible && !isCompact {
            let pupilRect: CGRect
            if let measuredPupil = overlayMetrics.pupilFrame {
                pupilRect = measuredPupil
            } else {
                pupilRect = CGRect(
                    x: 12.0,
                    y: controlsMinY - 6.0 - 98.0,
                    width: 106.0,
                    height: 98.0
                )
            }
            if clampedX - chipHalfWidth < pupilRect.maxX + 6.0 {
                chipY = min(chipY, pupilRect.minY - 12.0 - chipHalfHeight)
            }
        }

        chipY = max(minSafeY, chipY)
        let chipTopY = chipY - chipHalfHeight
        let minTopY: CGFloat = isCompact ? 116.0 : 112.0
        let sensorMaxBotY = max(minTopY + 40.0, chipTopY - 6.0)

        return OpticsFocalCursorLayout(
            chipCenterX: clampedX,
            chipCenterY: chipY,
            sensorMaxBotY: sensorMaxBotY
        )
    }
}

/// 【职责说明】：执行光学长凳矢量图层的底层 CoreGraphics / `GraphicsContext` 绘制内核（光轴标尺、非球面玻璃/反射镜、多色光谱束与焦平面）。
/// 【设计模式】：无状态绘图渲染器（Stateless Canvas Renderer）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯函数矢量几何解耦原则。
private struct OpticsBenchCanvasRenderer {
    let snapshot: OpticsWorkbenchSnapshot
    let mapper: OpticsBenchCoordinateMapper
    let focalZMM: Double
    let sensorMaxBotY: CGFloat
    let selectedElementIndex: Int
    let overlayOptions: OpticsCanvasOverlayOptions
    let theme: ApsisTheme
    let isCompact: Bool

    /// 【业务意图】：按光学物理纵深层次依次渲染轴线标尺、孔径光阑、镜面实体、几何鬼影、多色追迹光束及焦平面标记。
    /// 【边界条件】：忽略非有限坐标值，防止退化曲率破坏路径构造。
    /// 【副作用说明】：仅写入 SwiftUI `GraphicsContext`。
    func renderAllLayers(in context: inout GraphicsContext, size: CGSize) {
        drawAxisAndStationGrid(in: &context, size: size)
        drawOpticalElements(in: &context)
        drawMeridionalRayBundles(in: &context)
        if overlayOptions.showsCardinalMarkers {
            drawFocusAndCardinalMarkers(in: &context)
        }
        drawFocalPlaneCursor(in: &context, size: size)
    }

    private func drawAxisAndStationGrid(in context: inout GraphicsContext, size: CGSize) {
        let axisY = mapper.opticalAxisYPt
        let stepMM = mapper.niceZGridStepMM()
        let firstTick = ceil(mapper.minZMM / stepMM) * stepMM

        var stationGrid = Path()
        var centerAxisTicks = Path()
        var z = firstTick
        while z <= mapper.maxZMM {
            let xPt = mapper.screenPoint(zMM: z, yMM: 0.0).x
            stationGrid.move(to: CGPoint(x: xPt, y: 18.0))
            stationGrid.addLine(to: CGPoint(x: xPt, y: size.height - 26.0))
            if xPt >= mapper.horizontalInsetPt * 0.5, xPt <= size.width - mapper.horizontalInsetPt * 0.5 {
                centerAxisTicks.move(to: CGPoint(x: xPt, y: axisY - 3.5))
                centerAxisTicks.addLine(to: CGPoint(x: xPt, y: axisY + 3.5))
            }
            z += stepMM
        }
        context.stroke(
            stationGrid,
            with: .color(theme.colors.gridReticle.opacity(theme.isDark ? 0.34 : 0.55)),
            style: StrokeStyle(lineWidth: 0.75, dash: [3.0, 4.0])
        )

        var axisPath = Path()
        axisPath.move(to: CGPoint(x: mapper.horizontalInsetPt * 0.5, y: axisY))
        axisPath.addLine(to: CGPoint(x: size.width - mapper.horizontalInsetPt * 0.5, y: axisY))
        context.stroke(
            axisPath,
            with: .color(theme.colors.inkMuted.opacity(theme.isDark ? 0.65 : 0.75)),
            style: StrokeStyle(lineWidth: 1.0, dash: [8.0, 5.0])
        )
        context.stroke(
            centerAxisTicks,
            with: .color(theme.colors.inkMuted.opacity(theme.isDark ? 0.72 : 0.82)),
            lineWidth: 1.0
        )

        // 将光轴站位毫米数字标尺下移至底部精密游标刻度带，避开中心光锥与镜片轮廓，并避让左右端界标注
        let rulerEdgeInset: CGFloat = isCompact ? 18.0 : 28.0
        let minLabelX = rulerEdgeInset + 44.0
        let maxLabelX = size.width - rulerEdgeInset - 74.0
        var lastLabelX: CGFloat = -.greatestFiniteMagnitude
        var labelZ = firstTick
        while labelZ <= mapper.maxZMM {
            let xPt = mapper.screenPoint(zMM: labelZ, yMM: 0.0).x
            if xPt >= minLabelX, xPt <= maxLabelX, (xPt - lastLabelX) >= 36.0 {
                let label = Text(String(format: "%.0f", labelZ))
                    .font(.system(size: isCompact ? 8.5 : 9.5, weight: .medium, design: .monospaced))
                    .foregroundColor(theme.colors.inkSecondary)
                context.draw(label, at: CGPoint(x: xPt, y: size.height - 11.0), anchor: .bottom)
                lastLabelX = xPt
            }
            labelZ += stepMM
        }
    }

    private func drawOpticalElements(in context: inout GraphicsContext) {
        for (index, element) in snapshot.train.elements.enumerated() where element.isEnabled {
            let isSelected = index == selectedElementIndex
            if element.role == .apertureStop {
                drawApertureStopElement(element, isSelected: isSelected, in: &context)
            } else if element.frontSurface.isReflective {
                drawReflectiveMirrorElement(element, isSelected: isSelected, in: &context)
            } else {
                drawRefractiveLensElement(element, elementIndex: index, isSelected: isSelected, in: &context)
            }
        }
    }

    private func drawApertureStopElement(
        _ element: OpticalElement,
        isSelected: Bool,
        in context: inout GraphicsContext
    ) {
        let s = element.frontSurface
        let pert = snapshot.perturbations[s.id] ?? .none
        let zPos = s.vertexZMillimeters + pert.axialOffsetMM
        let outerSpan = max(s.clearApertureRadiusMM * 1.18, s.clearApertureRadiusMM + 6.0)

        let topOuter = mapper.screenPoint(zMM: zPos, yMM: outerSpan + pert.decenterYMM)
        let topInner = mapper.screenPoint(zMM: zPos, yMM: s.clearApertureRadiusMM + pert.decenterYMM)
        let botInner = mapper.screenPoint(zMM: zPos, yMM: -s.clearApertureRadiusMM + pert.decenterYMM)
        let botOuter = mapper.screenPoint(zMM: zPos, yMM: -outerSpan + pert.decenterYMM)

        let bladeColor = isSelected ? theme.colors.accentGold : theme.colors.inkSecondary
        for (pA, pB) in [(topOuter, topInner), (botOuter, botInner)] {
            var blade = Path()
            blade.move(to: pA)
            blade.addLine(to: pB)
            context.stroke(blade, with: .color(bladeColor), lineWidth: 3.2)

            // 机械挡板外侧微钩爪
            var jaw = Path()
            jaw.move(to: CGPoint(x: pB.x - 4.0, y: pB.y))
            jaw.addLine(to: CGPoint(x: pB.x + 4.0, y: pB.y))
            context.stroke(jaw, with: .color(bladeColor), lineWidth: 2.0)
        }

        // 若存在副镜中心遮拦，绘制悬浮中心挡板盘面轮廓
        if s.centralObstructionRadiusMM > 0.5 {
            let obsTop = mapper.screenPoint(zMM: zPos, yMM: s.centralObstructionRadiusMM + pert.decenterYMM)
            let obsBot = mapper.screenPoint(zMM: zPos, yMM: -s.centralObstructionRadiusMM + pert.decenterYMM)
            var obsPath = Path()
            obsPath.move(to: obsTop)
            obsPath.addLine(to: obsBot)
            context.stroke(obsPath, with: .color(theme.colors.accentGold.opacity(0.9)), lineWidth: 4.0)
        }
    }

    private func drawRefractiveLensElement(
        _ element: OpticalElement,
        elementIndex: Int,
        isSelected: Bool,
        in context: inout GraphicsContext
    ) {
        let front = element.frontSurface
        let back = element.backSurface
        let frontPert = snapshot.perturbations[front.id] ?? .none
        let backPert = back.flatMap { snapshot.perturbations[$0.id] } ?? .none
        let samples = 36
        let maxR = max(front.clearApertureRadiusMM, back?.clearApertureRadiusMM ?? front.clearApertureRadiusMM)

        var lensBody = Path()
        var frontCurve = Path()
        var backCurve = Path()

        for i in 0...samples {
            let frac = -1.0 + 2.0 * (Double(i) / Double(samples))
            let r = frac * maxR
            let sagFront = front.sagittaMillimeters(atRadialHeightMM: r) ?? 0.0
            let ptFront = transformedSurfacePoint(
                localY: r,
                localZ: sagFront,
                surface: front,
                perturbation: frontPert
            )
            if i == 0 {
                lensBody.move(to: ptFront)
                frontCurve.move(to: ptFront)
            } else {
                lensBody.addLine(to: ptFront)
                frontCurve.addLine(to: ptFront)
            }
        }

        if let back {
            for i in stride(from: samples, through: 0, by: -1) {
                let frac = -1.0 + 2.0 * (Double(i) / Double(samples))
                let r = frac * maxR
                let sagBack = back.sagittaMillimeters(atRadialHeightMM: r) ?? 0.0
                let ptBack = transformedSurfacePoint(
                    localY: r,
                    localZ: sagBack,
                    surface: back,
                    perturbation: backPert
                )
                lensBody.addLine(to: ptBack)
                if i == samples {
                    backCurve.move(to: ptBack)
                } else {
                    backCurve.addLine(to: ptBack)
                }
            }
            lensBody.closeSubpath()
        }

        let glassTint: Color
        if let glass = element.glassKind {
            glassTint = OpticsGlassVisualDescriptor.chartColor(for: glass, in: theme)
        } else {
            glassTint = theme.colors.accentCyan
        }

        if back != nil {
            context.fill(
                lensBody,
                with: .color(glassTint.opacity(theme.isDark ? 0.22 : 0.16))
            )
        }
        let edgeColor = isSelected ? theme.colors.accentGold : glassTint
        context.stroke(
            lensBody,
            with: .color(edgeColor.opacity(element.isEnabled ? 0.92 : 0.35)),
            lineWidth: isSelected ? 2.2 : 1.55
        )

        if overlayOptions.showsSphericalGhostProfile && abs(front.conicConstant) > 0.04 {
            drawSphericalReferenceCurve(for: front, perturbation: frontPert, in: &context)
        }

        // 在透镜上/下交替绘制紧凑材料标注徽章并向右避让光阑 T 型挡板，防止双合/三合紧邻镜片标签及光阑产生碰撞
        if let glass = element.glassKind {
            let placeBelow = elementIndex % 2 == 0
            let centerZ = 0.5 * (front.vertexZMillimeters + (back?.vertexZMillimeters ?? front.vertexZMillimeters))
            let anchor = mapper.screenPoint(zMM: centerZ, yMM: placeBelow ? -maxR : maxR)
            let codeText = Text(OpticsGlassVisualDescriptor.shortCode(for: glass))
                .font(.system(size: isCompact ? 8.5 : 9.5, weight: .bold, design: .monospaced))
                .foregroundColor(isSelected ? theme.colors.accentGoldReadable : theme.colors.inkSecondary)
            if placeBelow {
                let safeBelowY = min(mapper.canvasSize.height - (isCompact ? 104.0 : 142.0), anchor.y + 12.0)
                context.draw(codeText, at: CGPoint(x: anchor.x + 12.0, y: safeBelowY), anchor: .leading)
            } else {
                let staggerOffset: CGFloat = (elementIndex >= 3 && centerZ < 90.0) ? 11.0 : 0.0
                let safeLabelY = max(isCompact ? 112.0 : 108.0, anchor.y - 12.0) - staggerOffset
                context.draw(codeText, at: CGPoint(x: anchor.x + 12.0, y: safeLabelY), anchor: .leading)
            }
        }
    }

    private func drawReflectiveMirrorElement(
        _ element: OpticalElement,
        isSelected: Bool,
        in context: inout GraphicsContext
    ) {
        let surface = element.frontSurface
        let pert = snapshot.perturbations[surface.id] ?? .none
        let outerR = surface.clearApertureRadiusMM
        let innerR = surface.centralObstructionRadiusMM
        let halfBands: [ClosedRange<Double>] = innerR > 0.5
            ? [innerR...outerR, (-outerR)...(-innerR)]
            : [(-outerR)...outerR]

        let mirrorCoatColor = isSelected
            ? theme.colors.accentGold
            : (theme.isDark ? theme.colors.starBlueWhite : theme.colors.inkPrimary)
        let substrateColor = theme.colors.inkMuted.opacity(theme.isDark ? 0.45 : 0.38)
        let backingSignMM: Double = surface.radiusOfCurvatureMM < 0.0 || surface.surfaceKind == .flat
            ? (element.role == .secondaryMirror ? -4.5 : 6.0)
            : -6.0

        for band in halfBands {
            let steps = 28
            var frontArc = Path()
            var substrateBlock = Path()

            for i in 0...steps {
                let frac = Double(i) / Double(steps)
                let r = band.lowerBound + (band.upperBound - band.lowerBound) * frac
                let sag = surface.sagittaMillimeters(atRadialHeightMM: r) ?? 0.0
                let pt = transformedSurfacePoint(localY: r, localZ: sag, surface: surface, perturbation: pert)
                if i == 0 {
                    frontArc.move(to: pt)
                    substrateBlock.move(to: pt)
                } else {
                    frontArc.addLine(to: pt)
                    substrateBlock.addLine(to: pt)
                }
            }

            for i in stride(from: steps, through: 0, by: -1) {
                let frac = Double(i) / Double(steps)
                let r = band.lowerBound + (band.upperBound - band.lowerBound) * frac
                let sag = (surface.sagittaMillimeters(atRadialHeightMM: r) ?? 0.0) + backingSignMM
                let pt = transformedSurfacePoint(localY: r, localZ: sag, surface: surface, perturbation: pert)
                substrateBlock.addLine(to: pt)
            }
            substrateBlock.closeSubpath()

            context.fill(substrateBlock, with: .color(substrateColor.opacity(0.32)))
            context.stroke(substrateBlock, with: .color(substrateColor), lineWidth: 1.0)
            context.stroke(frontArc, with: .color(mirrorCoatColor), lineWidth: isSelected ? 3.2 : 2.6)
        }

        if overlayOptions.showsSphericalGhostProfile && abs(surface.conicConstant) > 0.04 {
            drawSphericalReferenceCurve(for: surface, perturbation: pert, in: &context)
        }

        // 若表面存在偏心扰动（如 OPT-FAULT-04 卡塞格林副镜偏心），显示警示偏心标号
        if pert.hasGeometricAlignmentOffset {
            let anchor = transformedSurfacePoint(localY: outerR + 3.0, localZ: 0.0, surface: surface, perturbation: pert)
            let offsetBadge = Text(String(format: "DECENTER %.1f mm", hypot(pert.decenterXMM, pert.decenterYMM)))
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundColor(theme.colors.semanticCoralReadable)
            context.draw(offsetBadge, at: CGPoint(x: anchor.x, y: max(20.0, anchor.y - 10.0)), anchor: .bottom)
        }
    }

    private func drawSphericalReferenceCurve(
        for surface: OpticalSurface,
        perturbation: OpticalSurfacePerturbation,
        in context: inout GraphicsContext
    ) {
        let c = surface.curvaturePerMM
        guard abs(c) > 1e-10 else { return }
        let rMax = surface.clearApertureRadiusMM
        let steps = 28
        var spherePath = Path()
        for i in 0...steps {
            let r = -rMax + 2.0 * rMax * (Double(i) / Double(steps))
            guard let sphereSag = surface.sphericalReferenceSagittaMillimeters(atRadialHeightMM: r) else { continue }
            let actualSag = surface.sagittaMillimeters(atRadialHeightMM: r) ?? sphereSag
            // 适度放大微米级二次曲面修形差异以便人眼直观对比球面与抛物面
            let exaggeratedSag = actualSag + (sphereSag - actualSag) * 14.0
            let pt = transformedSurfacePoint(localY: r, localZ: exaggeratedSag, surface: surface, perturbation: perturbation)
            if spherePath.isEmpty {
                spherePath.move(to: pt)
            } else {
                spherePath.addLine(to: pt)
            }
        }
        context.stroke(
            spherePath,
            with: .color(theme.colors.accentGold.opacity(0.65)),
            style: StrokeStyle(lineWidth: 1.1, dash: [3.0, 3.0])
        )
    }

    private func transformedSurfacePoint(
        localY: Double,
        localZ: Double,
        surface: OpticalSurface,
        perturbation: OpticalSurfacePerturbation
    ) -> CGPoint {
        let worldPt = perturbation.localToWorldPoint(
            Vector3D(x: 0.0, y: localY, z: localZ),
            surface: surface
        )
        return mapper.screenPoint(zMM: worldPt.z, yMM: worldPt.y)
    }

    private func drawMeridionalRayBundles(in context: inout GraphicsContext) {
        let sortedWavelengths = snapshot.meridionalTracesByWavelength.keys.sorted(by: >)

        for wavelengthNm in sortedWavelengths {
            let isHighlighted = overlayOptions.spectralFilter.includes(wavelengthNm: wavelengthNm)
            let traces = snapshot.meridionalTracesByWavelength[wavelengthNm] ?? []
            let rayColor = OpticsGlassVisualDescriptor.spectralRayColor(forWavelengthNm: wavelengthNm, in: theme)
            let coreAlpha = isHighlighted ? (theme.isDark ? 0.88 : 0.84) : 0.14
            let glowAlpha = isHighlighted ? 0.24 : 0.03

            for trace in traces {
                guard !trace.segments.isEmpty else { continue }
                var path = Path()
                for (segIdx, seg) in trace.segments.enumerated() {
                    let p0 = mapper.screenPoint(zMM: seg.startMM.z, yMM: seg.startMM.y)
                    let p1 = mapper.screenPoint(zMM: seg.endMM.z, yMM: seg.endMM.y)
                    if segIdx == 0 {
                        path.move(to: p0)
                    }
                    path.addLine(to: p1)

                    if isHighlighted && seg.isReflected && p0.distance(to: p1) > 36.0 {
                        drawDirectionChevron(from: p0, to: p1, color: rayColor.opacity(0.85), in: &context)
                    }
                }

                if theme.isDark && isHighlighted {
                    context.stroke(path, with: .color(rayColor.opacity(glowAlpha)), lineWidth: 4.5)
                }
                context.stroke(
                    path,
                    with: .color(rayColor.opacity(coreAlpha)),
                    style: StrokeStyle(
                        lineWidth: isHighlighted ? 1.45 : 0.85,
                        dash: trace.reachedSensor ? [] : [4.0, 3.0]
                    )
                )

                // 对渐晕截断或全内反射光线绘制醒目截断标示
                if overlayOptions.showsVignettedRayTerminators && !trace.reachedSensor,
                   let lastEnd = trace.segments.last?.endMM {
                    let endPt = mapper.screenPoint(zMM: lastEnd.z, yMM: lastEnd.y)
                    let markColor = trace.terminatedByTotalInternalReflection
                        ? theme.colors.semanticCoral
                        : theme.colors.accentGold
                    drawTerminatorCross(at: endPt, color: markColor, in: &context)
                }
            }
        }
    }

    private func drawDirectionChevron(
        from start: CGPoint,
        to end: CGPoint,
        color: Color,
        in context: inout GraphicsContext
    ) {
        let mid = CGPoint(x: (start.x + end.x) * 0.5, y: (start.y + end.y) * 0.5)
        let angle = atan2(end.y - start.y, end.x - start.x)
        let arm: CGFloat = 4.5
        var chevron = Path()
        chevron.move(to: CGPoint(x: mid.x - cos(angle - 0.55) * arm, y: mid.y - sin(angle - 0.55) * arm))
        chevron.addLine(to: mid)
        chevron.addLine(to: CGPoint(x: mid.x - cos(angle + 0.55) * arm, y: mid.y - sin(angle + 0.55) * arm))
        context.stroke(chevron, with: .color(color), lineWidth: 1.2)
    }

    private func drawTerminatorCross(at pt: CGPoint, color: Color, in context: inout GraphicsContext) {
        let s: CGFloat = 3.2
        var cross = Path()
        cross.move(to: CGPoint(x: pt.x - s, y: pt.y - s))
        cross.addLine(to: CGPoint(x: pt.x + s, y: pt.y + s))
        cross.move(to: CGPoint(x: pt.x - s, y: pt.y + s))
        cross.addLine(to: CGPoint(x: pt.x + s, y: pt.y - s))
        context.stroke(cross, with: .color(color), lineWidth: 1.35)
    }

    private func drawFocusAndCardinalMarkers(in context: inout GraphicsContext) {
        let p = snapshot.paraxialSummary
        let focalScreenX = mapper.screenPoint(zMM: focalZMM, yMM: 0.0).x
        if !p.isAfocalSystem && p.optimalFocalPlaneZMM.isFinite {
            let pt = mapper.screenPoint(zMM: p.optimalFocalPlaneZMM, yMM: 0.0)
            // 将 PARAXIAL 标签稳妥向左及画布内收避让，防止与垂直传感器绿线或右边界重叠
            let avoidSensorX = min(
                mapper.canvasSize.width - 12.0,
                ((focalScreenX < pt.x && (pt.x - focalScreenX) < 68.0) ? min(pt.x, focalScreenX) : pt.x) - 10.0
            )
            let drawsLeft = avoidSensorX >= mapper.horizontalInsetPt + 52.0 || pt.x >= mapper.canvasSize.width - 72.0
            let clampedRightX = min(mapper.canvasSize.width - 58.0, max(pt.x, focalScreenX) + 10.0)
            drawDiamondMarker(
                at: pt,
                color: theme.colors.accentGold,
                label: "PARAXIAL",
                labelPoint: CGPoint(
                    x: drawsLeft ? avoidSensorX : clampedRightX,
                    y: pt.y - 26.0
                ),
                labelAnchor: drawsLeft ? .trailing : .leading,
                in: &context
            )
        }
        if let intermediateZ = p.intermediateFocusZMM, intermediateZ.isFinite {
            let pt = mapper.screenPoint(zMM: intermediateZ, yMM: 0.0)
            let drawsLeft = (pt.x - 10.0) >= mapper.horizontalInsetPt + 66.0
            drawDiamondMarker(
                at: pt,
                color: theme.colors.semanticViolet,
                label: "PRIME FOCUS",
                labelPoint: CGPoint(
                    x: drawsLeft ? pt.x - 10.0 : pt.x + 10.0,
                    y: pt.y - 26.0
                ),
                labelAnchor: drawsLeft ? .trailing : .leading,
                in: &context
            )
        }
    }

    private func drawDiamondMarker(
        at pt: CGPoint,
        color: Color,
        label: String,
        labelPoint: CGPoint,
        labelAnchor: UnitPoint,
        in context: inout GraphicsContext
    ) {
        let r: CGFloat = 4.5
        var diamond = Path()
        diamond.move(to: CGPoint(x: pt.x, y: pt.y - r))
        diamond.addLine(to: CGPoint(x: pt.x + r, y: pt.y))
        diamond.addLine(to: CGPoint(x: pt.x, y: pt.y + r))
        diamond.addLine(to: CGPoint(x: pt.x - r, y: pt.y))
        diamond.closeSubpath()
        context.fill(diamond, with: .color(color))

        let txt = Text(label)
            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
            .foregroundColor(color)
        context.draw(txt, at: labelPoint, anchor: labelAnchor)
    }

    private func drawFocalPlaneCursor(in context: inout GraphicsContext, size: CGSize) {
        let minTopY: CGFloat = isCompact ? 116.0 : 112.0
        let maxBotY = max(minTopY + 40.0, min(sensorMaxBotY, size.height - (isCompact ? 104.0 : 70.0)))
        let idealTopY = mapper.opticalAxisYPt - CGFloat(mapper.halfHeightMM * mapper.yScalePtPerMM) - 14.0
        let idealBotY = mapper.opticalAxisYPt + CGFloat(mapper.halfHeightMM * mapper.yScalePtPerMM) + 16.0
        let focalScreenX = mapper.screenPoint(zMM: focalZMM, yMM: 0.0).x
        let topPt = CGPoint(x: focalScreenX, y: max(minTopY, idealTopY))
        let botPt = CGPoint(x: focalScreenX, y: min(maxBotY, idealBotY))
        let cursorColor = snapshot.metrics.isDiffractionLimited
            ? theme.colors.semanticEmerald
            : theme.colors.accentCyan

        var planeLine = Path()
        planeLine.move(to: topPt)
        planeLine.addLine(to: botPt)
        context.stroke(
            planeLine,
            with: .color(cursorColor.opacity(0.92)),
            lineWidth: 2.0
        )

        // 传感器焦面左右微刻度翼标（严格限制在探测器垂线底端内，避免穿透胶囊）
        let midY = mapper.opticalAxisYPt
        let maxDetectorExtent = max(0.0, botPt.y - midY - 2.0)
        if maxDetectorExtent > 4.0 {
            let sensorHeightHalf: CGFloat = min(
                38.0,
                mapper.halfHeightMM * mapper.yScalePtPerMM * 0.45,
                maxDetectorExtent
            )
            var detectorBar = Path()
            detectorBar.move(to: CGPoint(x: topPt.x, y: midY - sensorHeightHalf))
            detectorBar.addLine(to: CGPoint(x: topPt.x, y: midY + sensorHeightHalf))
            context.stroke(detectorBar, with: .color(cursorColor), lineWidth: 4.5)
        }

        // 将 SENSOR 标签稳妥安放于焦面顶线左侧且位于顶部 HUD 胶囊带下方，避免贴近 STREHL/RMS 边框
        let sensorTextColor = snapshot.metrics.isDiffractionLimited
            ? theme.colors.semanticEmeraldReadable
            : theme.colors.accentCyanReadable
        let label = Text("SENSOR")
            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
            .foregroundColor(sensorTextColor)
        let drawsOnRight = topPt.x < 64.0
        context.draw(
            label,
            at: CGPoint(x: drawsOnRight ? topPt.x + 6.0 : topPt.x - 6.0, y: topPt.y + 2.0),
            anchor: drawsOnRight ? .leading : .trailing
        )
    }
}

private extension CGPoint {
    /// 计算当前二维屏幕坐标点与另一点之间的欧几里得距离（pt）。
    ///
    /// - 【业务意图】：判定反射光线屏幕线段是否足够长，以决定是否叠加传播方向箭头而不造成视觉拥挤。
    /// - 【边界条件】：常规有限浮点屏幕坐标；差值极小安全返回接近 `0.0`。
    /// - 【副作用说明】：纯只读几何计算。
    func distance(to other: CGPoint) -> CGFloat {
        hypot(other.x - x, other.y - y)
    }
}

/// 【职责说明】：渲染光学长凳角落的“焦散显微放大镜”浮窗，12× 放大呈现传感器前后 $\pm 12\,\mathrm{mm}$ 的红绿蓝焦点交叉与球差焦散细节。
/// 【设计模式】：局部几何显微投影组件（Caustic Magnifier Inset）。
/// 【设计原则】：遵循单一职责原则(SRP)与高对比度双主题设计规范。
public struct FocalCausticMagnifierView: View {
    @Environment(\.apsisTheme) private var theme

    private let snapshot: OpticsWorkbenchSnapshot
    private let focalZMM: Double
    private let spectralFilter: OpticsSpectralDisplayFilter
    private let isCompact: Bool

    /// 【业务意图】：构建焦平面附近的微观光锥焦散放大窗。
    /// 【边界条件】：紧凑屏幕自动微缩至 132×68 pt，常规 iPad 端微缩至 166×76 pt 以彻底避让下方主光路射线。
    /// 【副作用说明】：无。
    public init(
        snapshot: OpticsWorkbenchSnapshot,
        focalZMM: Double,
        spectralFilter: OpticsSpectralDisplayFilter,
        isCompact: Bool
    ) {
        self.snapshot = snapshot
        self.focalZMM = focalZMM
        self.spectralFilter = spectralFilter
        self.isCompact = isCompact
    }

    /// 渲染焦散放大窗与实时 RMS / LCA 微观提示标签。
    public var body: some View {
        let width: CGFloat = isCompact ? 132.0 : 166.0
        let height: CGFloat = isCompact ? 68.0 : 76.0

        VStack(alignment: .leading, spacing: 4.0) {
            HStack(spacing: 4.0) {
                Text("CAUSTIC LOUPE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
                Spacer(minLength: 2.0)
                Text(String(format: "%.1f µm", snapshot.metrics.rmsSpotRadiusMicrons))
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(width: width)

            Canvas(rendersAsynchronously: false) { context, size in
                renderCausticCone(in: &context, size: size)
            }
            .frame(width: width, height: height)
            .background(theme.colors.canvasVoid.opacity(theme.isDark ? 0.92 : 0.96))
            .clipShape(RoundedRectangle(cornerRadius: 8.0, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                    .strokeBorder(theme.colors.borderHairline, lineWidth: 0.9)
            }
        }
        .padding(8.0)
        .apsisInstrumentBezel(tone: .overlay, cornerRadius: 12.0, showCornerTicks: false)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Focal Caustic Magnifier")
        .accessibilityValue(String(format: "RMS spot %.1f micrometers", snapshot.metrics.rmsSpotRadiusMicrons))
    }

    private func renderCausticCone(in context: inout GraphicsContext, size: CGSize) {
        let halfSpanZ = max(6.0, abs(snapshot.metrics.longitudinalChromaticAberrationMM) * 1.15 + abs(snapshot.metrics.longitudinalSphericalAberrationMM) * 1.15 + 4.5)
        let minZ = focalZMM - halfSpanZ
        let maxZ = focalZMM + halfSpanZ

        // 依据光斑均方根尺度自适应放大纵轴高度
        let halfSpanYMM = max(0.35, min(6.0, (snapshot.metrics.rmsSpotRadiusMicrons / 1_000.0) * 6.5 + 0.45))

        func mapPt(z: Double, y: Double) -> CGPoint {
            let tx = (z - minZ) / max(1e-6, maxZ - minZ)
            let ty = 0.5 - (y / (2.0 * halfSpanYMM))
            return CGPoint(x: tx * Double(size.width), y: ty * Double(size.height))
        }

        // 光轴中心细线
        var axis = Path()
        axis.move(to: CGPoint(x: 0.0, y: size.height * 0.5))
        axis.addLine(to: CGPoint(x: size.width, y: size.height * 0.5))
        context.stroke(axis, with: .color(theme.colors.gridReticle), lineWidth: 0.7)

        // 绘制穿行焦平面的末尾光学线段延长线
        for wavelengthNm in snapshot.meridionalTracesByWavelength.keys.sorted(by: >) {
            let traces = snapshot.meridionalTracesByWavelength[wavelengthNm] ?? []
            let highlighted = spectralFilter.includes(wavelengthNm: wavelengthNm)
            let color = OpticsGlassVisualDescriptor.spectralRayColor(forWavelengthNm: wavelengthNm, in: theme)
            for trace in traces where trace.reachedSensor {
                guard let lastSeg = trace.segments.last else { continue }
                let dir = (lastSeg.endMM - lastSeg.startMM).normalized
                guard abs(dir.z) > 1e-6 else { continue }
                let tMin = (minZ - lastSeg.startMM.z) / dir.z
                let tMax = (maxZ - lastSeg.startMM.z) / dir.z
                let yMin = lastSeg.startMM.y + tMin * dir.y
                let yMax = lastSeg.startMM.y + tMax * dir.y

                var line = Path()
                line.move(to: mapPt(z: minZ, y: yMin))
                line.addLine(to: mapPt(z: maxZ, y: yMax))
                context.stroke(
                    line,
                    with: .color(color.opacity(highlighted ? 0.85 : 0.14)),
                    lineWidth: highlighted ? 1.25 : 0.6
                )
            }
        }

        // 中心传感器焦平面位置线
        let sensorX = size.width * 0.5
        var sensor = Path()
        sensor.move(to: CGPoint(x: sensorX, y: 2.0))
        sensor.addLine(to: CGPoint(x: sensorX, y: size.height - 2.0))
        context.stroke(
            sensor,
            with: .color(snapshot.metrics.isDiffractionLimited ? theme.colors.semanticEmerald : theme.colors.accentCyan),
            lineWidth: 1.6
        )
    }
}

/// 【职责说明】：渲染望远镜入瞳端面极视图，直观呈现通光外圈、中心副镜阴影与四叶片蜘蛛架衍射支撑筋结构。
/// 【设计模式】：圆形瞳面指示视图（Pupil Aperture Inset View）。
/// 【设计原则】：遵循单一职责原则(SRP)与直观光学教学视觉一致性规范。
public struct EntrancePupilMaskInsetView: View {
    @Environment(\.apsisTheme) private var theme

    private let snapshot: OpticsWorkbenchSnapshot

    /// 【业务意图】：构建主孔径光阑前端端面瞳孔视图。
    /// 【边界条件】：当系统存在多叶蜘蛛架时绘制真实叶数与叶片厚度比例。
    /// 【副作用说明】：无。
    public init(snapshot: OpticsWorkbenchSnapshot) {
        self.snapshot = snapshot
    }

    /// 渲染入瞳端面遮拦环及中心遮拦比数字标签。
    public var body: some View {
        let obsPercent = snapshot.paraxialSummary.centralObstructionRatio * 100.0
        VStack(alignment: .center, spacing: 3.0) {
            Text("PUPIL MASK")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)

            Canvas(rendersAsynchronously: false) { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let radius = min(size.width, size.height) * 0.42
                let outerRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2.0, height: radius * 2.0)

                context.fill(Path(ellipseIn: outerRect), with: .color(theme.colors.accentCyan.opacity(0.14)))
                context.stroke(Path(ellipseIn: outerRect), with: .color(theme.colors.accentCyan), lineWidth: 1.4)

                let obsRatio = snapshot.paraxialSummary.centralObstructionRatio
                if obsRatio > 0.01 {
                    let obsR = radius * CGFloat(obsRatio)
                    let obsRect = CGRect(x: center.x - obsR, y: center.y - obsR, width: obsR * 2.0, height: obsR * 2.0)
                    context.fill(Path(ellipseIn: obsRect), with: .color(theme.colors.surfacePrimary))
                    context.stroke(Path(ellipseIn: obsRect), with: .color(theme.colors.accentGold), lineWidth: 1.2)
                }

                let vaneCount = snapshot.perturbations.values.map(\.spiderVaneCount).max() ?? 0
                if vaneCount > 0 {
                    let stepAngle = (2.0 * Double.pi) / Double(vaneCount)
                    var vanes = Path()
                    for idx in 0..<vaneCount {
                        let theta = (Double(idx) + 0.5) * stepAngle
                        let startR = radius * CGFloat(obsRatio)
                        vanes.move(to: CGPoint(x: center.x + CGFloat(cos(theta)) * startR, y: center.y + CGFloat(sin(theta)) * startR))
                        vanes.addLine(to: CGPoint(x: center.x + CGFloat(cos(theta)) * radius, y: center.y + CGFloat(sin(theta)) * radius))
                    }
                    context.stroke(vanes, with: .color(theme.colors.inkSecondary), lineWidth: 1.6)
                }
            }
            .frame(width: 52.0, height: 52.0)

            Text(String(format: "D %.0f mm · %.0f%% obs", snapshot.paraxialSummary.entrancePupilDiameterMM, obsPercent))
                .apsisTextStyle(.badgeCounter, color: theme.colors.inkMuted, clampDynamicType: true)
        }
        .padding(7.0)
        .apsisInstrumentBezel(tone: .overlay, cornerRadius: 12.0, showCornerTicks: false)
    }
}
