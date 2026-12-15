import Foundation
import SwiftUI

/// 【职责说明】：天球与天文几何实验室根视图入口，基于 `AdaptiveWorkbenchChrome` 统合四大交互模式（全天球穹顶、四季与日行迹、日月食与潮汐、行星视逆行与故障验尸台）、顶部模式分段条、撤销/重做工具栏与响应式检视抽屉。
/// 【设计模式】：自适应组合根视图（Adaptive Workbench Composition View）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与迪米特法则(LoD)，仅接收抽象视图模型 `CelestialLabViewModel` 与费曼微课跳转闭包，严禁在 `body` 内直接调用 `Date()` 或绕过视图模型。
public struct CelestialLabRootView: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Bindable private var viewModel: CelestialLabViewModel
    private let onOpenFeynmanLesson: (String) -> Void
    @State private var measuredToolbarHeight: CGFloat = 0.0

    /// 【业务意图】：构建完整的天球实验室界面并将其连接至共享状态机与费曼教学路由。
    /// 【边界条件】：强制要求非空 `CelestialLabViewModel` 与费曼回调闭包。
    /// 【副作用说明】：视图首次挂载时通过 `.task` 异步触发 `loadInitialState()`。
    public init(
        viewModel: CelestialLabViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染自适应双栏/抽屉物理工作台、四大子实验室交互画布及星表/故障模态弹窗。
    ///
    /// - 【业务意图】：在 iPad 宽屏展示「左画布 + 右 380pt 仪器侧栏」，在 iPhone 393pt 窄屏保持顶栏零裁剪并把约 80% 面积让渡给科学画布。
    /// - 【边界条件】：零 `Date()` 调用、零中文界面字符串、自动兼容暗夜 Observatory Midnight 与白昼 Ephemeris Ivory 双主题。
    /// - 【副作用说明】：首次显示异步装载天球初始星图与曲线数据。
    public var body: some View {
        let modeBinding = Binding<CelestialLabMode>(
            get: { viewModel.activeMode },
            set: { viewModel.setMode($0) }
        )

        AdaptiveWorkbenchChrome(
            inspectorTitle: viewModel.activeMode.fullTitle,
            inspectorSummary: viewModel.activeMode.summarySubtitle,
            canvasStyle: viewModel.activeMode.canvasStyle,
            compactDetent: $viewModel.compactInspectorDetent
        ) {
            ZStack(alignment: .bottom) {
                activeLabCanvas
                    .padding(.top, max(measuredToolbarHeight + 12.0, horizontalSizeClass == .regular ? 58.0 : 104.0))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if let banner = viewModel.statusBannerMessage {
                    statusBannerPill(message: banner)
                        .padding(.horizontal, theme.layout.spacingMD)
                        .padding(.bottom, viewModel.activeMode == .skyDome ? 96.0 : theme.layout.spacingSM)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        } inspector: {
            CelestialLabInspectorPanel(
                viewModel: viewModel,
                onOpenFeynmanLesson: onOpenFeynmanLesson
            )
        } toolbar: {
            workbenchToolbar(modeBinding: modeBinding)
                .background {
                    GeometryReader { proxy in
                        Color.clear
                            .preference(key: CelestialToolbarHeightPreferenceKey.self, value: proxy.size.height)
                    }
                }
        }
        .onPreferenceChange(CelestialToolbarHeightPreferenceKey.self) { height in
            if abs(measuredToolbarHeight - height) > 0.5 {
                measuredToolbarHeight = height
            }
        }
        .sheet(isPresented: $viewModel.isCatalogSheetPresented) {
            SkyCatalogAndPrecessionSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $viewModel.isFaultAutopsySheetPresented) {
            CelestialFaultAutopsySheet(
                viewModel: viewModel,
                onOpenFeynmanLesson: onOpenFeynmanLesson
            )
        }
        .task {
            await viewModel.loadInitialState()
        }
        .onDisappear {
            viewModel.stopAllAnimations()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.celestial.root")
    }

    /// 【职责说明】：实时测量天球实验室顶部浮动工具条的实际高度，支持大字体下主画布顶部内边距自动让位。
    /// 【设计模式】：SwiftUI 偏好键回传模式（PreferenceKey）。
    /// 【设计原则】：遵循单一职责原则(SRP)与 393pt/Dynamic Type 零重叠自适应规范。
    private struct CelestialToolbarHeightPreferenceKey: PreferenceKey {
        static let defaultValue: CGFloat = 0.0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = max(value, nextValue())
        }
    }

    // MARK: - 主画布子模式分发

    @ViewBuilder
    private var activeLabCanvas: some View {
        switch viewModel.activeMode {
        case .skyDome:
            SkyDomeCanvasView(viewModel: viewModel)
        case .seasonsAnalemma:
            SeasonsAndAnalemmaLabView(viewModel: viewModel)
        case .eclipseTides:
            EclipseAndTidesLabView(viewModel: viewModel)
        case .retrogradeMotion:
            RetrogradeAndFaultLabView(
                viewModel: viewModel,
                onOpenFeynmanLesson: onOpenFeynmanLesson
            )
        }
    }

    // MARK: - 顶部自适应工具栏（含分段导航、撤销重做、星表检索与故障验尸）

    private func workbenchToolbar(modeBinding: Binding<CelestialLabMode>) -> some View {
        Group {
            if horizontalSizeClass == .regular {
                HStack(spacing: theme.layout.spacingSM) {
                    PrecisionSegmentedControl(
                        options: CelestialLabMode.segmentedOptions,
                        selection: modeBinding,
                        accentTone: viewModel.activeFaultScenarioID != nil ? .coral : .cyan,
                        accessibilityTitle: "Celestial Lab Modes"
                    )

                    Spacer(minLength: 8.0)

                    utilityActionCluster
                }
            } else {
                VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                    HStack(spacing: theme.layout.spacingXS) {
                        Spacer(minLength: 0.0)
                        utilityActionCluster
                    }
                    PrecisionSegmentedControl(
                        options: CelestialLabMode.segmentedOptions,
                        selection: modeBinding,
                        accentTone: viewModel.activeFaultScenarioID != nil ? .coral : .cyan,
                        accessibilityTitle: "Celestial Lab Modes"
                    )
                }
            }
        }
    }

    private var utilityActionCluster: some View {
        HStack(spacing: 6.0) {
            undoRedoButton(
                systemImage: "arrow.uturn.backward",
                label: viewModel.nextUndoDescription.map { "Undo \($0)" } ?? "Undo",
                isEnabled: viewModel.canUndo,
                identifier: "apsis.celestial.undo"
            ) {
                Task { await viewModel.undo() }
            }

            undoRedoButton(
                systemImage: "arrow.uturn.forward",
                label: viewModel.nextRedoDescription.map { "Redo \($0)" } ?? "Redo",
                isEnabled: viewModel.canRedo,
                identifier: "apsis.celestial.redo"
            ) {
                Task { await viewModel.redo() }
            }

            Button {
                viewModel.isCatalogSheetPresented = true
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .frame(
                        width: theme.layout.minimumTouchTarget,
                        height: theme.layout.minimumTouchTarget
                    )
                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search Star and Messier Catalog")
            .accessibilityIdentifier("apsis.celestial.toolbar.catalog")

            Button {
                viewModel.isFaultAutopsySheetPresented = true
            } label: {
                HStack(spacing: 5.0) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                    if let activeID = viewModel.activeFaultScenarioID {
                        Text(activeID.replacingOccurrences(of: "CEL-", with: ""))
                            .apsisTextStyle(.badgeCounter, color: theme.colors.semanticCoralReadable, clampDynamicType: true)
                    } else {
                        Text("Faults")
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                    }
                }
                .foregroundStyle(viewModel.activeFaultScenarioID != nil ? theme.colors.semanticCoralReadable : theme.colors.accentGoldReadable)
                .padding(.horizontal, 12.0)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
                .apsisFaultBeacon(isActive: viewModel.activeFaultScenarioID != nil, badgeLabel: nil)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Celestial Fault Autopsy")
            .accessibilityIdentifier("apsis.celestial.toolbar.faults")
        }
    }

    private func undoRedoButton(
        systemImage: String,
        label: String,
        isEnabled: Bool,
        identifier: String,
        action: @escaping @MainActor () -> Void
    ) -> some View {
        Button {
            guard isEnabled else { return }
            action()
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 13.0, weight: .semibold))
                .foregroundStyle(isEnabled ? theme.colors.inkPrimary : theme.colors.inkSecondary)
                .frame(
                    width: theme.layout.minimumTouchTarget,
                    height: theme.layout.minimumTouchTarget
                )
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.colors.surfaceElevated)
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    theme.colors.borderHairline,
                                    style: isEnabled
                                        ? StrokeStyle(lineWidth: theme.layout.hairlineWidth)
                                        : StrokeStyle(lineWidth: theme.layout.hairlineWidth, dash: [3.0, 2.5])
                                )
                        }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(isEnabled)
        .accessibilityAddTraits(isEnabled ? [] : [.isStaticText])
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }

    // MARK: - 底部临时状态提示条

    private func statusBannerPill(message: String) -> some View {
        HStack(spacing: 8.0) {
            Image(systemName: viewModel.activeFaultScenarioID != nil ? "exclamationmark.circle.fill" : "sparkles")
                .font(.system(size: 12.0))
                .foregroundStyle(viewModel.activeFaultScenarioID != nil ? theme.colors.semanticCoralReadable : theme.colors.accentGoldReadable)

            Text(message)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                .lineLimit(2)

            Spacer(minLength: 4.0)

            Button {
                viewModel.dismissStatusBanner()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10.0, weight: .bold))
                    .foregroundStyle(theme.colors.inkMuted)
                    .frame(
                        width: theme.layout.minimumTouchTarget,
                        height: theme.layout.minimumTouchTarget
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss Status Banner")
        }
        .padding(.horizontal, 12.0)
        .padding(.vertical, 8.0)
        .background(
            Capsule(style: .continuous)
                .fill(theme.colors.surfaceOverlay.opacity(theme.isDark ? 0.92 : 0.96))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(theme.colors.borderHairline, lineWidth: 1.0)
        )
    }
}
