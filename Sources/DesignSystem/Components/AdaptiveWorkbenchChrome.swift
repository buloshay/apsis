import Foundation
import SwiftUI

/// 【职责说明】：描述紧凑屏（iPhone 或窄分屏）下工作台检视抽屉的展开高度档位。
/// 【设计模式】：状态档位枚举 (Drawer Detent Enum)。
/// 【设计原则】：遵循单一职责原则 (SRP)，统一管理底部控制抽屉的折叠、半展与全展状态。
public enum WorkbenchInspectorDetent: String, CaseIterable, Sendable, Hashable, Codable {

    /// 收起模式：仅保留顶栏把手与摘要指示，把约 85% 屏面积让渡给物理画布。
    case collapsed

    /// 半展开模式：上半屏观察轨道/光线变化，下半屏调节关键参数（约 46% 高度）。
    case half

    /// 全展开模式：深入阅读遥测表、故障排查或填写费曼教学阐释（约 76% 高度）。
    case expanded

    /// 点击切换按钮时循环进入的下一合理高度档位。
    public var nextCycled: WorkbenchInspectorDetent {
        switch self {
        case .collapsed:
            return .half
        case .half:
            return .expanded
        case .expanded:
            return .collapsed
        }
    }

    /// 面向英语用户的抽屉状态辅助朗读描述。
    public var accessibilityStateDescription: String {
        switch self {
        case .collapsed:
            return "Collapsed"
        case .half:
            return "Half expanded"
        case .expanded:
            return "Fully expanded"
        }
    }

    /// 计算在给定容器总高度下抽屉的目标像素高度。
    ///
    /// - 【业务意图】：保证各档位在不同 iPhone 屏幕高度上既有舒适阅读区又能看清上方仿真运动。
    /// - 【边界条件】：折叠态保底 `62pt` 以便容纳 44pt 把手触控热区，展开态不超过总高 80%。
    /// - 【副作用说明】：无副作用。
    public func height(in totalHeight: CGFloat) -> CGFloat {
        let safeTotal = max(totalHeight, 260.0)
        switch self {
        case .collapsed:
            return 62.0
        case .half:
            return min(max(safeTotal * 0.46, 230.0), safeTotal * 0.56)
        case .expanded:
            return min(max(safeTotal * 0.76, 340.0), safeTotal * 0.82)
        }
    }
}

/// 【职责说明】：跨端自适应物理工作台外壳容器：在 iPad 呈现左画布右 380pt 检视双栏布局，在 iPhone 呈现全屏画布加可拉升底部检视抽屉。
/// 【设计模式】：泛型模板方法容器 (Generic Adaptive Layout Container)。
/// 【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与迪米特法则 (LoD)，彻底隔离断点响应式适配代码与具体学科逻辑。
public struct AdaptiveWorkbenchChrome<
    CanvasContent: View,
    InspectorContent: View,
    ToolbarContent: View
>: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let inspectorTitle: String
    private let inspectorSummary: String?
    private let canvasStyle: ObservatoryCanvasStyle
    @Binding private var compactDetent: WorkbenchInspectorDetent
    @State private var isPadInspectorVisible: Bool = true
    @GestureState private var dragTranslationY: CGFloat = 0.0

    private let canvasBuilder: () -> CanvasContent
    private let inspectorBuilder: () -> InspectorContent
    private let toolbarBuilder: () -> ToolbarContent

    /// 创建包含顶部浮动工具条的自适应双端工作台容器。
    ///
    /// - 【业务意图】：统一所有交互实验室（轨道、天体几何、光学、费曼工作区）的 iPad 分栏与 iPhone 抽屉体验。
    /// - 【边界条件】：通过 `compactDetent` 双向绑定允许外部视图模型按阶段自动展开或收起抽屉。
    /// - 【副作用说明】：交互拖拽与切换按钮会修改 `compactDetent` 或 `isPadInspectorVisible` 状态。
    public init(
        inspectorTitle: String,
        inspectorSummary: String? = nil,
        canvasStyle: ObservatoryCanvasStyle = .orbitalPolar,
        compactDetent: Binding<WorkbenchInspectorDetent>,
        @ViewBuilder canvas: @escaping () -> CanvasContent,
        @ViewBuilder inspector: @escaping () -> InspectorContent,
        @ViewBuilder toolbar: @escaping () -> ToolbarContent
    ) {
        self.inspectorTitle = inspectorTitle
        self.inspectorSummary = inspectorSummary
        self.canvasStyle = canvasStyle
        self._compactDetent = compactDetent
        self.canvasBuilder = canvas
        self.inspectorBuilder = inspector
        self.toolbarBuilder = toolbar
    }

    /// 根据当前视口宽度和水平 SizeClass 自动分流渲染 iPad 双栏拆分视图或 iPhone 叠加抽屉视图。
    ///
    /// - 【业务意图】：保证 Sky Guide 式全出血画布视野不被繁杂控件割裂，同时避免任何窄屏挤压截断。
    /// - 【边界条件】：当 iPad 处于窄分屏（宽度 < 720pt）时自动降级为紧凑抽屉模式以保护画布操作面积。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        GeometryReader { geometry in
            let layoutClass = theme.layout.resolvedLayoutClass(
                availableWidth: geometry.size.width,
                horizontalSizeClass: horizontalSizeClass
            )

            if layoutClass == .compactPhone {
                compactPhoneWorkbench(totalSize: geometry.size)
            } else {
                regularPadSplitWorkbench(totalSize: geometry.size)
            }
        }
    }

    private func regularPadSplitWorkbench(totalSize: CGSize) -> some View {
        let inspectorWidth = theme.layout.workbenchInspectorWidth(availableWidth: totalSize.width)

        return HStack(spacing: 0.0) {
            ZStack(alignment: .top) {
                canvasBuilder()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .apsisObservatoryCanvas(style: canvasStyle, ignoresSafeArea: false)

                HStack(alignment: .top, spacing: theme.layout.spacingSM) {
                    toolbarBuilder()
                    Spacer(minLength: theme.layout.spacingXS)
                    padInspectorToggleButton
                }
                .padding(.horizontal, theme.layout.spacingMD)
                .padding(.top, theme.layout.spacingSM)
            }

            if isPadInspectorVisible {
                Rectangle()
                    .fill(theme.colors.borderHairline)
                    .frame(width: theme.layout.hairlineWidth)

                VStack(spacing: 0.0) {
                    padInspectorHeader
                    Rectangle()
                        .fill(theme.colors.borderHairline.opacity(0.75))
                        .frame(height: theme.layout.hairlineWidth)

                    ScrollView(.vertical, showsIndicators: true) {
                        inspectorBuilder()
                            .padding(theme.layout.spacingMD)
                    }
                }
                .frame(width: inspectorWidth)
                .background(theme.colors.surfacePrimary)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(
            reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.86),
            value: isPadInspectorVisible
        )
    }

    private var padInspectorHeader: some View {
        HStack(spacing: theme.layout.spacingXS) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text(inspectorTitle.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    .lineLimit(1)

                if let inspectorSummary, !inspectorSummary.isEmpty {
                    Text(inspectorSummary)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: theme.layout.spacingXS)
        }
        .padding(.horizontal, theme.layout.spacingMD)
        .padding(.vertical, theme.layout.spacingSM)
        .background(theme.colors.surfaceElevated.opacity(0.65))
    }

    private var padInspectorToggleButton: some View {
        Button {
            isPadInspectorVisible.toggle()
        } label: {
            Image(systemName: isPadInspectorVisible ? "sidebar.right" : "sidebar.left")
                .font(.system(size: 15.0, weight: .semibold))
                .foregroundStyle(theme.colors.inkPrimary)
                .frame(
                    minWidth: theme.layout.minimumTouchTarget,
                    minHeight: theme.layout.minimumTouchTarget
                )
                .background {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill(theme.colors.surfaceOverlay.opacity(0.88))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isPadInspectorVisible ? "Hide Inspector Panel" : "Show Inspector Panel")
        .accessibilityIdentifier("apsis.workbench.toggleInspector")
    }

    private func compactPhoneWorkbench(totalSize: CGSize) -> some View {
        let baseDrawerHeight = compactDetent.height(in: totalSize.height)
        let interactiveHeight = min(
            max(baseDrawerHeight - dragTranslationY, 58.0),
            totalSize.height * 0.86
        )

        return ZStack(alignment: .bottom) {
            VStack(spacing: 0.0) {
                ZStack(alignment: .top) {
                    canvasBuilder()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .apsisObservatoryCanvas(style: canvasStyle, ignoresSafeArea: false)

                    HStack {
                        toolbarBuilder()
                        Spacer(minLength: 0.0)
                    }
                    .padding(.horizontal, theme.layout.spacingSM)
                    .padding(.top, theme.layout.spacingXS)
                }
                .padding(.bottom, max(baseDrawerHeight - 2.0, 0.0))
            }

            compactInspectorDrawer(height: interactiveHeight, totalHeight: totalSize.height)
        }
        .animation(
            reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.86),
            value: compactDetent
        )
    }

    private func compactInspectorDrawer(height: CGFloat, totalHeight: CGFloat) -> some View {
        let sheetShape = UnevenRoundedRectangle(
            topLeadingRadius: theme.layout.radiusSheet,
            bottomLeadingRadius: 0.0,
            bottomTrailingRadius: 0.0,
            topTrailingRadius: theme.layout.radiusSheet,
            style: .continuous
        )

        return VStack(spacing: 0.0) {
            compactDrawerHandleBar(totalHeight: totalHeight)

            if compactDetent != .collapsed || height > 92.0 {
                Rectangle()
                    .fill(theme.colors.borderHairline.opacity(0.65))
                    .frame(height: theme.layout.hairlineWidth)

                ScrollView(.vertical, showsIndicators: true) {
                    inspectorBuilder()
                        .padding(.horizontal, theme.layout.spacingMD)
                        .padding(.top, theme.layout.spacingSM)
                        .padding(.bottom, theme.layout.spacingLG)
                }
            }
        }
        .frame(height: height, alignment: .top)
        .frame(maxWidth: .infinity)
        .background {
            sheetShape
                .fill(theme.colors.surfacePrimary.opacity(0.98))
                .overlay {
                    sheetShape
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }
        }
        .clipShape(sheetShape)
        .background(alignment: .bottom) {
            if horizontalSizeClass == .regular {
                theme.colors.surfacePrimary
                    .ignoresSafeArea(edges: .bottom)
                    .frame(height: 28.0)
            }
        }
        .shadow(
            color: theme.elevation.shadowColor,
            radius: theme.elevation.overlayShadowRadius,
            x: 0.0,
            y: -6.0
        )
    }

    private func compactDrawerHandleBar(totalHeight: CGFloat) -> some View {
        VStack(spacing: 5.0) {
            Capsule(style: .continuous)
                .fill(theme.colors.inkMuted.opacity(0.55))
                .frame(width: 38.0, height: 4.5)
                .padding(.top, 8.0)

            HStack(spacing: theme.layout.spacingXS) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: theme.layout.spacingXS) {
                        Text(inspectorTitle.uppercased())
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                            .fixedSize(horizontal: true, vertical: false)

                        if let inspectorSummary, !inspectorSummary.isEmpty {
                            Text(inspectorSummary)
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }

                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(inspectorTitle.uppercased())
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                            .lineLimit(1)

                        if let inspectorSummary, !inspectorSummary.isEmpty {
                            Text(inspectorSummary)
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                                .lineLimit(1)
                                .minimumScaleFactor(0.84)
                        }
                    }
                }

                Spacer(minLength: theme.layout.spacingXS)

                Button {
                    compactDetent = compactDetent.nextCycled
                } label: {
                    Image(systemName: compactDetent == .expanded ? "chevron.down" : "chevron.up")
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(theme.colors.accentCyanReadable)
                        .frame(
                            minWidth: theme.layout.minimumTouchTarget,
                            minHeight: theme.layout.minimumTouchTarget
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Cycle Inspector Sheet Height")
                .accessibilityValue(compactDetent.accessibilityStateDescription)
                .accessibilityIdentifier("apsis.workbench.drawerToggle")
            }
            .padding(.horizontal, theme.layout.spacingMD)
        }
        .frame(minHeight: 54.0)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 6.0)
                .updating($dragTranslationY) { value, state, _ in
                    state = value.translation.height
                }
                .onEnded { value in
                    let baseHeight = compactDetent.height(in: totalHeight)
                    let projectedHeight = baseHeight - value.predictedEndTranslation.height
                    compactDetent = nearestDetent(for: projectedHeight, totalHeight: totalHeight)
                }
        )
    }

    private func nearestDetent(for targetHeight: CGFloat, totalHeight: CGFloat) -> WorkbenchInspectorDetent {
        var bestDetent = WorkbenchInspectorDetent.half
        var minDistance = CGFloat.greatestFiniteMagnitude
        for candidate in WorkbenchInspectorDetent.allCases {
            let distance = abs(candidate.height(in: totalHeight) - targetHeight)
            if distance < minDistance {
                minDistance = distance
                bestDetent = candidate
            }
        }
        return bestDetent
    }
}

/// 【职责说明】：为无需顶部浮动工具条的工作台场景提供无工具栏简化构造扩展。
/// 【设计模式】：便捷构造器扩展 (Convenience Initializer Extension)。
/// 【设计原则】：遵循最小知识原则 (LoD)，减少外部调用样板代码。
public extension AdaptiveWorkbenchChrome where ToolbarContent == EmptyView {

    /// 不附带顶部悬浮工具条时的简化工作台容器初始化重载。
    ///
    /// - 【业务意图】：方便仅需画布与检视栏的页面免去书写空 `toolbar: { EmptyView() }` 闭包。
    /// - 【边界条件】：默认使用 `EmptyView` 作为顶部浮动工具条插槽。
    /// - 【副作用说明】：无副作用。
    init(
        inspectorTitle: String,
        inspectorSummary: String? = nil,
        canvasStyle: ObservatoryCanvasStyle = .orbitalPolar,
        compactDetent: Binding<WorkbenchInspectorDetent>,
        @ViewBuilder canvas: @escaping () -> CanvasContent,
        @ViewBuilder inspector: @escaping () -> InspectorContent
    ) {
        self.init(
            inspectorTitle: inspectorTitle,
            inspectorSummary: inspectorSummary,
            canvasStyle: canvasStyle,
            compactDetent: compactDetent,
            canvas: canvas,
            inspector: inspector,
            toolbar: { EmptyView() }
        )
    }
}
