import Foundation
import SwiftUI

/// 【职责说明】：光学与望远镜实验室根容器视图，通过 `AdaptiveWorkbenchChrome` 实现 iPad 双栏拆分与 iPhone 全出血画布抽屉自适应布局。
/// 【设计模式】：复合实验室容器视图（Adaptive Workbench Root View）。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与 393pt 零截断无障碍规范，视图体严禁直接读取 `Date()`。
public struct OpticsLabRootView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: OpticsLabViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：使用注入的光学视图模型与跨模块费曼课程跳转闭包初始化光学工作台根视图。
    /// 【边界条件】：未加载完成前自动在后台异步触发 `loadInitialState()`；若已通过课程种子注入则保持种子状态不被覆盖。
    /// 【副作用说明】：交互操作分别驱动视图模型与外层路由。
    public init(
        viewModel: OpticsLabViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染自适应双端光学实验台、实时悬浮遥测胶囊、课程验收集条与检视侧栏。
    public var body: some View {
        AdaptiveWorkbenchChrome(
            inspectorTitle: "Optics Lab",
            inspectorSummary: inspectorHeaderSummary,
            canvasStyle: .opticalBench,
            compactDetent: $viewModel.inspectorDetent,
            canvas: {
                ZStack(alignment: .top) {
                    OpticsBenchCanvasView(viewModel: viewModel)

                    VStack(alignment: .leading, spacing: 8.0) {
                        if let snapshot = viewModel.snapshot {
                            compactTelemetryHUD(snapshot: snapshot)
                        }
                        if let errorMessage = viewModel.errorBannerMessage, !errorMessage.isEmpty {
                            rootErrorBannerPill(message: errorMessage)
                        }
                        if let seed = viewModel.activeLessonSeed,
                           let lessonID = viewModel.activeLessonID {
                            lessonVerificationBanner(
                                lessonID: lessonID,
                                seed: seed,
                                result: viewModel.simulationVerification
                            )
                        }
                    }
                    .padding(.horizontal, horizontalSizeClass == .compact ? theme.layout.spacingSM : theme.layout.spacingMD)
                    .padding(.top, horizontalSizeClass == .compact ? 56.0 : 62.0)
                }
            },
            inspector: {
                OpticalPrescriptionInspectorView(
                    viewModel: viewModel,
                    onOpenFeynmanLesson: onOpenFeynmanLesson
                )
            },
            toolbar: {
                floatingOpticsToolbar
            }
        )
        .sheet(isPresented: $viewModel.isFaultAutopsyPresented) {
            OpticalFaultAutopsySheetView(viewModel: viewModel)
                .apsisTheme(theme.mode, appliesPreferredColorScheme: false)
        }
        .sheet(isPresented: $viewModel.isDoubletSolverPresented) {
            CustomDoubletSolverSheetView(viewModel: viewModel)
                .apsisTheme(theme.mode, appliesPreferredColorScheme: false)
        }
        .sheet(isPresented: $viewModel.isComparisonMatrixPresented) {
            PresetComparisonMatrixSheetView(viewModel: viewModel)
                .apsisTheme(theme.mode, appliesPreferredColorScheme: false)
        }
        .task {
            if viewModel.snapshot == nil && viewModel.activeLessonSeed == nil {
                await viewModel.loadInitialState()
            }
        }
    }

    // MARK: - 顶部浮动工具条（预设选择、撤销/重做、故障验尸、双合求解器、跳转费曼课程）

    private var floatingOpticsToolbar: some View {
        let hasFault = viewModel.snapshot?.activeFaultScenario != nil
        let targetLessonID = viewModel.activeLessonID
            ?? viewModel.snapshot?.presetDescriptor.linkedFeynmanLessonIDs.first
            ?? "OPT-01"
        let isRegularWidth = horizontalSizeClass == .regular

        return ViewThatFits(in: .horizontal) {
            toolbarButtonsRow(
                hasFault: hasFault,
                targetLessonID: targetLessonID,
                isRegularWidth: isRegularWidth
            )

            ScrollView(.horizontal, showsIndicators: false) {
                toolbarButtonsRow(
                    hasFault: hasFault,
                    targetLessonID: targetLessonID,
                    isRegularWidth: isRegularWidth
                )
            }
        }
        .padding(.vertical, 2.0)
    }

    private func toolbarButtonsRow(
        hasFault: Bool,
        targetLessonID: String,
        isRegularWidth: Bool
    ) -> some View {
        let faultTitle = hasFault ? (isRegularWidth ? "Fault Active" : "Fault") : "Faults"

        return HStack(spacing: isRegularWidth ? 6.0 : 3.0) {
            presetPickerMenuButton(isRegularWidth: isRegularWidth)

            HStack(spacing: isRegularWidth ? 2.0 : 0.0) {
                undoRedoButton(
                    systemImage: "arrow.uturn.backward",
                    label: viewModel.nextUndoDescription ?? "Undo Optical Edit",
                    identifier: "apsis.optics.undoButton",
                    isEnabled: viewModel.canUndo
                ) {
                    await viewModel.undo()
                }

                undoRedoButton(
                    systemImage: "arrow.uturn.forward",
                    label: viewModel.nextRedoDescription ?? "Redo Optical Edit",
                    identifier: "apsis.optics.redoButton",
                    isEnabled: viewModel.canRedo
                ) {
                    await viewModel.redo()
                }
            }

            Button {
                viewModel.isFaultAutopsyPresented = true
            } label: {
                HStack(spacing: isRegularWidth ? 4.0 : 3.0) {
                    Image(systemName: "wrench.and.screwdriver.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text(faultTitle)
                        .apsisTextStyle(
                            .badgeCounter,
                            color: hasFault ? theme.colors.onAccentInk : theme.colors.semanticCoralReadable,
                            clampDynamicType: true
                        )
                        .lineLimit(1)
                }
                .padding(.horizontal, isRegularWidth ? 9.0 : 7.0)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .background {
                    Capsule(style: .continuous)
                        .fill(hasFault ? theme.colors.semanticCoralReadable : theme.colors.surfaceOverlay.opacity(0.92))
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    hasFault ? theme.colors.semanticCoral : theme.colors.borderHairline,
                                    lineWidth: theme.layout.hairlineWidth
                                )
                        }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Optical Break-It Fault Autopsy")
            .accessibilityIdentifier("apsis.optics.toolbarFaults")

            Button {
                viewModel.isDoubletSolverPresented = true
            } label: {
                HStack(spacing: isRegularWidth ? 4.0 : 3.0) {
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("Solver")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .lineLimit(1)
                }
                .padding(.horizontal, isRegularWidth ? 9.0 : 7.0)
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
            .accessibilityLabel("Open Fraunhofer Doublet Solver")
            .accessibilityIdentifier("apsis.optics.toolbarSolver")

            if isRegularWidth {
                Button {
                    onOpenFeynmanLesson(targetLessonID)
                } label: {
                    HStack(spacing: 4.0) {
                        Image(systemName: "text.quote")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(targetLessonID)
                            .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 9.0)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfaceOverlay.opacity(0.92))
                            .overlay {
                                Capsule(style: .continuous)
                                    .strokeBorder(theme.colors.accentGold.opacity(0.45), lineWidth: theme.layout.hairlineWidth)
                            }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open Feynman Lesson \(targetLessonID)")
                .accessibilityIdentifier("apsis.optics.toolbarLesson")
            }
        }
    }

    private func presetPickerMenuButton(isRegularWidth: Bool) -> some View {
        let currentTitle = shortToolbarPresetTitle(for: viewModel.snapshot?.train.presetKind)

        return Menu {
            ForEach(OpticalPresetKind.allCases, id: \.self) { kind in
                Button {
                    viewModel.scheduleParameterTask {
                        await viewModel.selectPreset(kind, autoFocus: false)
                    }
                } label: {
                    if viewModel.snapshot?.train.presetKind == kind {
                        Label(kind.displayTitle, systemImage: "checkmark")
                    } else {
                        Text(kind.displayTitle)
                    }
                }
            }
        } label: {
            HStack(spacing: isRegularWidth ? 4.5 : 3.0) {
                Image(systemName: "scope")
                    .font(.system(size: 12.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                Text(currentTitle)
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .allowsTightening(true)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(theme.colors.inkMuted)
            }
            .padding(.horizontal, isRegularWidth ? 9.0 : 7.0)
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
        .accessibilityLabel("Select Optical Telescope Preset")
        .accessibilityIdentifier("apsis.optics.presetMenu")
    }

    private func undoRedoButton(
        systemImage: String,
        label: String,
        identifier: String,
        isEnabled: Bool,
        action: @escaping @MainActor @Sendable () async -> Void
    ) -> some View {
        Button {
            guard isEnabled else { return }
            viewModel.scheduleParameterTask {
                await action()
            }
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 13.0, weight: .semibold))
                .foregroundStyle(isEnabled ? theme.colors.inkPrimary : theme.colors.inkSecondary)
                .frame(width: 38.0, height: 38.0)
                .background {
                    Circle()
                        .fill(theme.colors.surfaceOverlay.opacity(0.92))
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    theme.colors.borderHairline,
                                    style: isEnabled
                                        ? StrokeStyle(lineWidth: theme.layout.hairlineWidth)
                                        : StrokeStyle(lineWidth: theme.layout.hairlineWidth, dash: [3.0, 2.5])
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
        .allowsHitTesting(isEnabled)
        .accessibilityAddTraits(isEnabled ? [] : [.isStaticText])
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }

    // MARK: - 紧凑实时 HUD 与费曼仿真验收条

    private func compactTelemetryHUD(snapshot: OpticsWorkbenchSnapshot) -> some View {
        let items = OpticsTelemetryFormatter.compactHUDBadges(from: snapshot)
        let displayedItems = horizontalSizeClass == .regular
            ? Array(items.prefix(3))
            : Array(items.prefix(2))

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6.0) {
                ForEach(displayedItems) { item in
                    TelemetryReadoutBadge(item: item, layoutStyle: .compactInline)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .allowsHitTesting(false)
    }

    private func lessonVerificationBanner(
        lessonID: String,
        seed: LessonSimulationSeed,
        result: OpticsSimulationVerificationResult?
    ) -> some View {
        let passed = result?.isSatisfied ?? false
        let toneColor = passed ? theme.colors.semanticEmerald : theme.colors.accentGold
        let readableTone = passed ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable

        return VStack(alignment: .leading, spacing: 6.0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8.0) {
                    lessonGoalHeader(lessonID: lessonID, passed: passed, readableTone: readableTone, result: result)
                    Spacer()
                    returnToLessonButton(lessonID: lessonID, passed: passed, toneColor: toneColor)
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    lessonGoalHeader(lessonID: lessonID, passed: passed, readableTone: readableTone, result: result)
                    returnToLessonButton(lessonID: lessonID, passed: passed, toneColor: toneColor)
                }
            }

            Text(result?.detailMessage ?? seed.verificationGoalDescription)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .lineLimit(3)
        }
        .padding(11.0)
        .apsisInstrumentBezel(
            tone: .overlay,
            cornerRadius: 12.0,
            showCornerTicks: false,
            accentBorderColor: toneColor
        )
        .apsisGlow(color: toneColor, isActive: passed, intensity: .subtle, cornerRadius: 12.0)
    }

    private func lessonGoalHeader(
        lessonID: String,
        passed: Bool,
        readableTone: Color,
        result: OpticsSimulationVerificationResult?
    ) -> some View {
        HStack(spacing: 6.0) {
            Image(systemName: passed ? "checkmark.seal.fill" : "target")
                .font(.system(size: 13.0, weight: .bold))
                .foregroundStyle(readableTone)

            Text("\(lessonID): \(result?.headline ?? "Simulation Objective")")
                .apsisTextStyle(.badgeCounter, color: readableTone, clampDynamicType: true)
                .lineLimit(1)

            if let result {
                Text("(\(result.measuredValueText) / \(result.targetThresholdText))")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                    .monospacedDigit()
                    .lineLimit(1)
            }
        }
    }

    private func rootErrorBannerPill(message: String) -> some View {
        HStack(spacing: 8.0) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 13.0, weight: .semibold))
                .foregroundStyle(theme.colors.semanticCoralReadable)

            Text(message)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                viewModel.dismissError()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(theme.colors.inkSecondary)
                    .frame(
                        minWidth: theme.layout.minimumTouchTarget,
                        minHeight: theme.layout.minimumTouchTarget
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss Optical Error Banner")
        }
        .padding(.leading, 12.0)
        .padding(.trailing, 4.0)
        .apsisInstrumentBezel(
            tone: .overlay,
            cornerRadius: 12.0,
            showCornerTicks: false,
            accentBorderColor: theme.colors.semanticCoral
        )
    }

    private func returnToLessonButton(lessonID: String, passed: Bool, toneColor: Color) -> some View {
        Button {
            onOpenFeynmanLesson(lessonID)
        } label: {
            Text(passed ? "Continue Lesson" : "Lesson View")
                .apsisTextStyle(.badgeCounter, color: theme.colors.onAccentInk, clampDynamicType: true)
                .padding(.horizontal, 10.0)
                .padding(.vertical, 6.0)
                .frame(minHeight: 32.0)
                .background {
                    Capsule(style: .continuous)
                        .fill(toneColor)
                }
                .frame(
                    minWidth: theme.layout.minimumTouchTarget,
                    minHeight: theme.layout.minimumTouchTarget
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.optics.returnToLesson")
    }

    // MARK: - 文本摘要辅助

    private var inspectorHeaderSummary: String? {
        guard let snap = viewModel.snapshot else { return nil }
        let efl = snap.metrics.effectiveFocalLengthMM.isFinite
            ? String(format: "%.0f mm", snap.metrics.effectiveFocalLengthMM)
            : "Afocal"
        return String(format: "%@ · f/%.1f", efl, snap.metrics.fNumber)
    }

    private func shortToolbarPresetTitle(for kind: OpticalPresetKind?) -> String {
        switch kind {
        case .singletSphericalRefractor: return "Singlet"
        case .achromaticDoubletFraunhofer: return "Doublet"
        case .apochromaticTriplet: return "APO Triplet"
        case .newtonianParabolicReflector: return "Newtonian"
        case .cassegrainReflector: return "Cassegrain"
        case .keplerianTelescopeWithEyepiece: return "Keplerian"
        case .none: return "Presets"
        }
    }
}

/// 【职责说明】：承载六大望远镜性能对比矩阵的独立模态工作单，方便在全屏视角下细致对比焦距、球差、色差与施特雷尔比。
/// 【设计模式】：模态包装视图（Matrix Modal Sheet）。
/// 【设计原则】：遵循单一职责原则(SRP)与组件复用原则。
public struct PresetComparisonMatrixSheetView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Bindable private var viewModel: OpticsLabViewModel

    /// 【业务意图】：构建六大望远镜横向性能对比弹出表。
    /// 【边界条件】：打开时确保最新基准对比矩阵已就绪；点击任意行装载系统后自动关闭弹窗。
    /// 【副作用说明】：选择预设行会触发 `viewModel.selectPreset`。
    public init(viewModel: OpticsLabViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染性能矩阵卡片及光学演进总结。
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                    if let errorMessage = viewModel.errorBannerMessage {
                        OpticsErrorBannerCard(message: errorMessage) {
                            viewModel.dismissError()
                        }
                    }

                    OpticalPresetComparisonMatrixCard(
                        viewModel: viewModel,
                        activePreset: viewModel.snapshot?.train.presetKind ?? .achromaticDoubletFraunhofer
                    )

                    VStack(alignment: .leading, spacing: 6.0) {
                        Text("OPTICAL EVOLUTION SUMMARY")
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                        Text("1. Spherical Singlets expose strong LSA and wide F-C rainbow halos.\n2. Fraunhofer Doublets cancel primary color and spherical errors using crown + flint glass.\n3. CaF2 Apochromatic Triplets align g, F, e, and C lines using anomalous partial dispersion.\n4. Parabolic Newtonians and Hyperbolic Cassegrains eliminate chromatic dispersion altogether.")
                            .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                    }
                    .padding(theme.layout.spacingMD)
                    .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
                }
                .padding(theme.layout.spacingMD)
            }
            .background(theme.colors.canvasVoid.ignoresSafeArea())
            .navigationTitle("Telescope Performance Matrix")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .task {
            await viewModel.loadComparisonMatrixIfNeeded()
        }
    }
}
