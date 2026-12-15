import SwiftUI

/// 【职责说明】：轨道与航天动力学实验室顶层自适应容器视图，组装矢量画布、机动控制台、实时遥测表盘、能谱与火箭探索器及故障验尸弹窗。
/// 【设计模式】：自适应双端根壳模式（Adaptive Root Workbench Shell via `AdaptiveWorkbenchChrome`）。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与 393pt 窄屏零重叠规范，严格杜绝在 `View.body` 内直接调用 `Date()`。
public struct OrbitalWorkbenchRootView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: OrbitalWorkbenchViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：使用视图模型与费曼学习室回流闭环回调构建轨道实验室根视图。
    /// 【边界条件】：无任何隐式依赖容器抓取；严格遵循构造器注入。
    /// 【副作用说明】：视图首次挂载时异步触发 `viewModel.loadInitialState()`。
    public init(
        viewModel: OrbitalWorkbenchViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染跨 iPad 分栏与 iPhone 可拖拽底部抽屉的自适应轨道实验工作台。
    ///
    /// - 【业务意图】：在 iPad 呈现左物理画布右 380pt 检视双栏工作流，在 iPhone 393pt 屏呈现全屏画布 + 紧凑 `ViewThatFits` 遥测条与可展开抽屉。
    /// - 【边界条件】：视图销毁或离开页面时自动终止播放定时器，错误横幅可单点清除。
    /// - 【副作用说明】：挂载触发状态恢复，弹窗绑定故障验尸模态页面。
    public var body: some View {
        let detentBinding = Binding<WorkbenchInspectorDetent>(
            get: { viewModel.compactDrawerDetent },
            set: { viewModel.compactDrawerDetent = $0 }
        )

        AdaptiveWorkbenchChrome(
            inspectorTitle: viewModel.workbenchState.missionProfile.name,
            inspectorSummary: inspectorHeaderSummary,
            canvasStyle: .orbitalPolar,
            compactDetent: detentBinding,
            canvas: {
                canvasStageContent
            },
            inspector: {
                inspectorContentPanel
            },
            toolbar: {
                floatingWorkbenchToolbar
            }
        )
        .task {
            await viewModel.loadInitialState()
        }
        .onDisappear {
            viewModel.stopPlayback()
        }
        .sheet(isPresented: $viewModel.isFaultAutopsySheetPresented) {
            faultAutopsyModalSheet
        }
    }

    // MARK: - Canvas Stage (Full-Bleed 60fps Vector View + Compact Telemetry Strip)

    private var canvasStageContent: some View {
        ZStack(alignment: .bottom) {
            OrbitalCanvasView(viewModel: viewModel, includesBackdrop: false)

            if let errorMsg = viewModel.lastErrorMessage {
                errorToastBanner(message: errorMsg)
                    .padding(.horizontal, theme.layout.spacingMD)
                    .padding(.bottom, 64.0)
            }
        }
    }

    private func errorToastBanner(message: String) -> some View {
        HStack(spacing: theme.layout.spacingXS) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14.0, weight: .semibold))
                .foregroundStyle(theme.colors.semanticCoralReadable)

            Text(message)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                .lineLimit(2)

            Spacer(minLength: 4.0)

            Button {
                viewModel.clearErrorMessage()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12.0, weight: .bold))
                    .foregroundStyle(theme.colors.inkSecondary)
                    .frame(width: 32.0, height: 32.0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss Orbital Error Message")
        }
        .padding(.horizontal, theme.layout.spacingSM)
        .padding(.vertical, 8.0)
        .apsisInstrumentBezel(
            tone: .overlay,
            cornerRadius: theme.layout.radiusControl,
            showCornerTicks: false,
            accentBorderColor: theme.colors.semanticCoral
        )
    }

    // MARK: - Floating Top Instrument Toolbar

    private var floatingWorkbenchToolbar: some View {
        ViewThatFits(in: .horizontal) {
            // 宽屏或常规横排浮动工具栏（iPad / 宽屏完整胶囊组）
            HStack(spacing: theme.layout.spacingXS) {
                missionStatusPill

                toolbarPlaybackButton

                toolbarUndoRedoCluster

                toolbarFaultShortcutPill

                if let lessonID = viewModel.activeLessonID {
                    lessonReturnPill(lessonID: lessonID)
                } else {
                    feynmanTeachQuickPill
                }
            }

            // 393pt 紧凑屏安全折行回退：绝对防裁切与重叠
            HStack(spacing: 4.0) {
                missionStatusPillCompact
                toolbarPlaybackButton
                toolbarUndoCompactButton
                toolbarRedoCompactButton
                toolbarFaultCompactButton
                feynmanTeachQuickPillCompact
            }
        }
    }

    private var missionStatusPill: some View {
        HStack(spacing: 7.0) {
            Circle()
                .fill(viewModel.isFaultModeActive ? theme.colors.semanticCoral : theme.colors.accentGold)
                .frame(width: 7.0, height: 7.0)

            Text(viewModel.workbenchState.missionProfile.name)
                .font(.system(.caption, design: .serif, weight: .semibold))
                .foregroundStyle(theme.colors.inkPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 12.0)
        .frame(minHeight: theme.layout.minimumTouchTarget)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.surfaceOverlay.opacity(0.92))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }
        }
    }

    private var missionStatusPillCompact: some View {
        Button {
            viewModel.activeInspectorTab = .maneuver
            if viewModel.compactDrawerDetent == .collapsed {
                viewModel.compactDrawerDetent = .half
            }
        } label: {
            HStack(spacing: 4.0) {
                Circle()
                    .fill(viewModel.isFaultModeActive ? theme.colors.semanticCoral : theme.colors.accentGold)
                    .frame(width: 6.0, height: 6.0)

                Text(viewModel.workbenchState.missionProfile.name)
                    .font(.system(size: 11.5, weight: .semibold, design: .serif))
                    .foregroundStyle(theme.colors.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .padding(.horizontal, 9.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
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
        .accessibilityLabel("Active Mission: \(viewModel.workbenchState.missionProfile.name)")
    }

    private var toolbarPlaybackButton: some View {
        Button {
            viewModel.togglePlayback()
        } label: {
            Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: 13.0, weight: .bold))
                .foregroundStyle(viewModel.isPlaying ? theme.colors.onAccentInk : theme.colors.accentCyanReadable)
                .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                .background {
                    Circle()
                        .fill(viewModel.isPlaying ? theme.colors.accentGoldReadable : theme.colors.surfaceOverlay.opacity(0.92))
                        .overlay {
                            Circle()
                                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                        }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(viewModel.isPlaying ? "Pause Simulation" : "Play Simulation")
    }

    private var toolbarUndoRedoCluster: some View {
        let undoLabel = viewModel.commandStack.nextUndoDescription.map { "Undo \($0)" } ?? "Undo Last Orbital Action"
        let redoLabel = viewModel.commandStack.nextRedoDescription.map { "Redo \($0)" } ?? "Redo Last Orbital Action"

        return HStack(spacing: 4.0) {
            canvasCircularActionButton(
                systemImage: "arrow.uturn.backward",
                isEnabled: viewModel.commandStack.canUndo,
                accessibilityLabel: undoLabel,
                identifier: "apsis.orbital.undo"
            ) {
                viewModel.undoLastAction()
            }

            canvasCircularActionButton(
                systemImage: "arrow.uturn.forward",
                isEnabled: viewModel.commandStack.canRedo,
                accessibilityLabel: redoLabel,
                identifier: "apsis.orbital.redo"
            ) {
                viewModel.redoLastAction()
            }
        }
    }

    private var toolbarUndoCompactButton: some View {
        canvasCircularActionButton(
            systemImage: "arrow.uturn.backward",
            isEnabled: viewModel.commandStack.canUndo,
            accessibilityLabel: "Undo Last Orbital Action",
            identifier: "apsis.orbital.undo"
        ) {
            viewModel.undoLastAction()
        }
    }

    private var toolbarRedoCompactButton: some View {
        canvasCircularActionButton(
            systemImage: "arrow.uturn.forward",
            isEnabled: viewModel.commandStack.canRedo,
            accessibilityLabel: "Redo Last Orbital Action",
            identifier: "apsis.orbital.redo"
        ) {
            viewModel.redoLastAction()
        }
    }

    private var toolbarFaultShortcutPill: some View {
        Button {
            viewModel.isFaultAutopsySheetPresented = true
        } label: {
            HStack(spacing: 5.0) {
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.system(size: 12.0, weight: .semibold))
                Text("Faults")
                    .font(.system(.caption, design: .default, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(viewModel.isFaultModeActive ? theme.colors.onAccentInk : theme.colors.semanticCoralReadable)
            .padding(.horizontal, 11.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(viewModel.isFaultModeActive ? theme.colors.semanticCoral : theme.colors.surfaceOverlay.opacity(0.92))
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(
                                viewModel.isFaultModeActive ? theme.colors.semanticCoral : theme.colors.borderHairline,
                                lineWidth: theme.layout.hairlineWidth
                            )
                    }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open Break-It Fault Autopsy Lab")
        .accessibilityIdentifier("apsis.orbital.openFaultLab")
    }

    private var toolbarFaultCompactButton: some View {
        Button {
            viewModel.isFaultAutopsySheetPresented = true
        } label: {
            Image(systemName: "wrench.and.screwdriver.fill")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(viewModel.isFaultModeActive ? theme.colors.onAccentInk : theme.colors.semanticCoralReadable)
                .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                .background {
                    Circle()
                        .fill(viewModel.isFaultModeActive ? theme.colors.semanticCoral : theme.colors.surfaceOverlay.opacity(0.92))
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    viewModel.isFaultModeActive ? theme.colors.semanticCoral : theme.colors.borderHairline,
                                    lineWidth: theme.layout.hairlineWidth
                                )
                        }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open Break-It Fault Autopsy Lab")
        .accessibilityIdentifier("apsis.orbital.openFaultLab")
    }

    private func canvasCircularActionButton(
        systemImage: String,
        isEnabled: Bool,
        accessibilityLabel: String,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13.0, weight: .semibold))
                .foregroundStyle(isEnabled ? theme.colors.inkPrimary : theme.colors.inkMuted)
                .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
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
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1.0 : 0.45)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityIdentifier(identifier)
    }

    private func lessonReturnPill(lessonID: String) -> some View {
        Button {
            onOpenFeynmanLesson(lessonID)
        } label: {
            HStack(spacing: 5.0) {
                Image(systemName: "text.bubble.fill")
                    .font(.system(size: 12.0, weight: .semibold))
                Text(lessonID)
                    .apsisTextStyle(.badgeCounter, color: theme.colors.onAccentInk, clampDynamicType: true)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(
                        (viewModel.verificationResult?.passed ?? false)
                            ? theme.colors.semanticEmeraldReadable
                            : theme.colors.accentGoldReadable
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open Lesson \(lessonID) in Feynman Studio")
    }

    private var feynmanTeachQuickPill: some View {
        Button {
            onOpenFeynmanLesson(viewModel.contextualFeynmanLessonID)
        } label: {
            HStack(spacing: 5.0) {
                Image(systemName: "text.bubble.fill")
                    .font(.system(size: 12.0, weight: .semibold))
                Text("Teach Back")
                    .font(.system(.caption, design: .default, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(theme.colors.inkPrimary)
            .padding(.horizontal, 12.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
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
        .accessibilityLabel("Teach Back Orbital Concept in Feynman Studio")
    }

    private var feynmanTeachQuickPillCompact: some View {
        Button {
            onOpenFeynmanLesson(viewModel.contextualFeynmanLessonID)
        } label: {
            Image(systemName: "text.bubble.fill")
                .font(.system(size: 13.0, weight: .semibold))
                .foregroundStyle(theme.colors.accentGoldReadable)
                .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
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
        .accessibilityLabel("Teach Back Orbital Concept")
    }

    // MARK: - Inspector Content (Compact Telemetry Strip + Tabbed Controls)

    private var inspectorContentPanel: some View {
        let tabBinding = Binding<OrbitalWorkbenchInspectorTab>(
            get: { viewModel.activeInspectorTab },
            set: { viewModel.activeInspectorTab = $0 }
        )

        let tabOptions = OrbitalWorkbenchInspectorTab.allCases.map { tab in
            PrecisionSegmentedOption(
                value: tab,
                title: tab.compactTitle,
                systemImage: tab.systemImage,
                accessibilityIdentifier: "apsis.orbital.tab.\(tab.rawValue)"
            )
        }

        return VStack(alignment: .leading, spacing: 8.0) {
            // 紧凑实时遥测快照条（393pt 及 iPad 检视栏均通过 ViewThatFits 防溢流）
            compactTelemetryStrip

            // 五大功能页签分段器
            PrecisionSegmentedControl(
                options: tabOptions,
                selection: tabBinding,
                accentTone: .cyan,
                accessibilityTitle: "Orbital Inspector Section"
            )

            // 对应页签主体内容
            switch viewModel.activeInspectorTab {
            case .maneuver:
                ManeuverBurnConsoleView(
                    viewModel: viewModel,
                    onOpenFeynmanLesson: onOpenFeynmanLesson
                )
            case .telemetry:
                OrbitalTelemetryInspectorView(viewModel: viewModel)
            case .stagingEnergy:
                RocketStagingAndEnergyDrawerView(
                    viewModel: viewModel,
                    onOpenFeynmanLesson: onOpenFeynmanLesson
                )
            case .astroLab:
                OrbitalAstroLabHubView(
                    viewModel: viewModel,
                    onOpenFeynmanLesson: onOpenFeynmanLesson
                )
            case .faultAutopsy:
                OrbitalFaultAutopsyView(
                    viewModel: viewModel,
                    onOpenFeynmanLesson: onOpenFeynmanLesson
                )
            }
        }
        .padding(.bottom, horizontalSizeClass == .compact ? theme.layout.compactDockBottomClearance : 16.0)
    }

    @ViewBuilder
    private var compactTelemetryStrip: some View {
        if let telemetry = viewModel.currentTelemetry {
            let bodyID = viewModel.activeCentralBody.id
            let alt = OrbitalFormattingHelpers.formatAltitude(telemetry.altitudeMeters, centralBodyID: bodyID)
            let spd = OrbitalFormattingHelpers.formatSpeed(telemetry.speedMetersPerSecond)
            let eccStr = String(format: "%.3f", telemetry.eccentricity)
            let dvStr = OrbitalFormattingHelpers.groupedInteger(telemetry.appliedDeltaVMetersPerSec)
            let eccTone: TelemetryTone = telemetry.isEscapeTrajectory ? .coral : .emerald

            ViewThatFits(in: .horizontal) {
                // 首选 4 枚单行遥测胶囊（宽容器）
                HStack(spacing: theme.layout.spacingXS) {
                    TelemetryReadoutBadge(label: "ALT", value: alt.value, unit: alt.unit, tone: .cyan)
                    TelemetryReadoutBadge(label: "SPD", value: spd.value, unit: spd.unit, tone: .cyan)
                    TelemetryReadoutBadge(label: "ECC", value: eccStr, tone: eccTone)
                    TelemetryReadoutBadge(label: "ΔV", value: dvStr, unit: "m/s", tone: .gold)
                }

                // 393pt iPhone 抽屉与 380pt iPad 检视栏：紧凑单行四联仪表带，节省垂直首屏空间
                HStack(spacing: 5.0) {
                    compactTelemetryCell(label: "ALT", value: alt.value, unit: alt.unit, tone: .cyan)
                    compactTelemetryCell(label: "SPD", value: spd.value, unit: spd.unit, tone: .cyan)
                    compactTelemetryCell(label: "ECC", value: eccStr, unit: nil, tone: eccTone)
                    compactTelemetryCell(label: "ΔV", value: dvStr, unit: "m/s", tone: .gold)
                }

                // 超大辅助字号极限安全回退：2x2 网格
                VStack(spacing: theme.layout.spacingXS) {
                    HStack(spacing: theme.layout.spacingXS) {
                        TelemetryReadoutBadge(label: "ALT", value: alt.value, unit: alt.unit, tone: .cyan)
                        Spacer(minLength: 0.0)
                        TelemetryReadoutBadge(label: "SPD", value: spd.value, unit: spd.unit, tone: .cyan)
                    }
                    HStack(spacing: theme.layout.spacingXS) {
                        TelemetryReadoutBadge(label: "ECC", value: eccStr, tone: eccTone)
                        Spacer(minLength: 0.0)
                        TelemetryReadoutBadge(label: "ΔV", value: dvStr, unit: "m/s", tone: .gold)
                    }
                }
            }
        }
    }

    private func compactTelemetryCell(
        label: String,
        value: String,
        unit: String?,
        tone: TelemetryTone
    ) -> some View {
        let colors = tone.colorPair(in: theme)
        return VStack(alignment: .leading, spacing: 2.0) {
            HStack(spacing: 4.0) {
                Circle()
                    .fill(colors.vivid)
                    .frame(width: 5.0, height: 5.0)
                Text(label)
                    .font(.system(size: 10.0, weight: .semibold, design: .monospaced))
                    .foregroundStyle(theme.colors.inkSecondary)
                    .lineLimit(1)
            }

            HStack(alignment: .firstTextBaseline, spacing: 2.5) {
                Text(value)
                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(colors.readable)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                if let unit, !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(theme.colors.inkMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 7.0)
        .padding(.vertical, 5.0)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusMicro + 2.0, style: .continuous)
                .fill(theme.colors.surfaceOverlay.opacity(theme.isDark ? 0.90 : 0.96))
        }
        .overlay {
            RoundedRectangle(cornerRadius: theme.layout.radiusMicro + 2.0, style: .continuous)
                .strokeBorder(colors.vivid.opacity(0.42), lineWidth: theme.layout.hairlineWidth)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(label)
        .accessibilityValue(unit.map { "\(value) \($0)" } ?? value)
    }

    private var inspectorHeaderSummary: String? {
        guard let telemetry = viewModel.currentTelemetry else { return nil }
        let spd = OrbitalFormattingHelpers.formatSpeed(telemetry.speedMetersPerSecond)
        let alt = OrbitalFormattingHelpers.formatAltitude(telemetry.altitudeMeters, centralBodyID: viewModel.activeCentralBody.id)
        return "\(alt.value) \(alt.unit) · \(spd.value) \(spd.unit) · e = \(String(format: "%.3f", telemetry.eccentricity))"
    }

    // MARK: - Modal Break-It Fault Autopsy Sheet

    private var faultAutopsyModalSheet: some View {
        ScrollView(.vertical, showsIndicators: true) {
            OrbitalFaultAutopsyView(
                viewModel: viewModel,
                onOpenFeynmanLesson: onOpenFeynmanLesson,
                onDismiss: {
                    viewModel.isFaultAutopsySheetPresented = false
                }
            )
            .padding(theme.layout.spacingMD)
        }
        .apsisObservatoryCanvas(style: .orbitalPolar, ignoresSafeArea: true)
    }
}
