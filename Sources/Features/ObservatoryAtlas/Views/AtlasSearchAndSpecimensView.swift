import Foundation
import SwiftUI

/// 【职责说明】：提供天文台图谱全域搜索栏、五大领域分类筛选胶囊、搜索结果卡片流、五大实验室直达舱以及天体/仪器科学标本检视弹窗。
/// 【设计模式】：检索与详情展示组合视图（Search & Specimen Inspector Views）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与 393pt 窄屏零裁剪适配规则。
public struct AtlasSearchControlBar: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Binding private var searchQuery: String
    @Binding private var selectedScope: AtlasSearchScope
    private let onClear: () -> Void

    /// 【业务意图】：构建天文台图谱多域搜索栏与作用域筛选胶囊。
    /// 【边界条件】：始终保证清除按钮和全部筛选胶囊满足 >= 44pt 触控热区。
    /// 【副作用说明】：输入或点选胶囊时同步更新绑定属性触发即时检索。
    public init(
        searchQuery: Binding<String>,
        selectedScope: Binding<AtlasSearchScope>,
        onClear: @escaping () -> Void
    ) {
        self._searchQuery = searchQuery
        self._selectedScope = selectedScope
        self.onClear = onClear
    }

    /// 渲染定制天文台磨砂搜索槽与横向可滚动筛选胶囊。
    ///
    /// - 【业务意图】：替代系统平庸 `UISearchBar`，使用等宽检索提示与精雕细边框融入观测台硬件视觉语言。
    /// - 【边界条件】：搜索栏空白且选择 `.all` 时不显冗余清除按钮。
    /// - 【副作用说明】：无。
    public var body: some View {
        let isCompact = (horizontalSizeClass == .compact)
        VStack(alignment: .leading, spacing: isCompact ? 6.0 : theme.layout.spacingXS) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .padding(.leading, 4.0)

                TextField(
                    "Search lessons, stars & optics",
                    text: $searchQuery
                )
                .font(.system(.subheadline, design: .default))
                .foregroundStyle(theme.colors.inkPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .accessibilityIdentifier("apsis.atlas.searchField")

                if !searchQuery.isEmpty || selectedScope != .all {
                    Button(action: onClear) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16.0))
                            .foregroundStyle(theme.colors.inkMuted)
                            .frame(
                                minWidth: theme.layout.minimumTouchTarget,
                                minHeight: theme.layout.minimumTouchTarget
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear Observatory Search")
                    .accessibilityIdentifier("apsis.atlas.clearSearchButton")
                }
            }
            .padding(.horizontal, theme.layout.spacingSM)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl + 2.0, style: .continuous)
                    .fill(theme.colors.surfaceElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl + 2.0, style: .continuous)
                    .strokeBorder(
                        searchQuery.isEmpty ? theme.colors.borderHairline : theme.colors.accentCyan.opacity(0.65),
                        lineWidth: theme.layout.hairlineWidth
                    )
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6.0) {
                    ForEach(AtlasSearchScope.allCases) { scope in
                        scopeChipButton(scope, compact: false)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 0.0) {
                    ForEach(AtlasSearchScope.allCases) { scope in
                        scopeChipButton(scope, compact: true)
                        if scope != AtlasSearchScope.allCases.last {
                            Spacer(minLength: 3.0)
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6.0) {
                        ForEach(AtlasSearchScope.allCases) { scope in
                            scopeChipButton(scope, compact: false)
                        }
                    }
                }
            }
        }
    }

    private func scopeChipButton(_ scope: AtlasSearchScope, compact: Bool) -> some View {
        let isSelected = selectedScope == scope
        return Button {
            selectedScope = scope
        } label: {
            HStack(spacing: compact ? 3.0 : 5.0) {
                Image(systemName: scope.systemImage)
                    .font(.system(size: compact ? 10.0 : 11.5, weight: .semibold))
                Text(scope.displayTitle)
                    .font(
                        compact
                            ? .system(size: 11.0, weight: isSelected ? .semibold : .medium, design: .default)
                            : .system(.caption, design: .default, weight: isSelected ? .semibold : .medium)
                    )
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary)
            .padding(.horizontal, compact ? 7.0 : 11.0)
            .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(
                        isSelected
                            ? (theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                            : theme.colors.surfacePrimary
                    )
            }
            .overlay {
                if !isSelected {
                    Capsule(style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("apsis.atlas.scope.\(scope.rawValue)")
    }
}

/// 【职责说明】：渲染天文台图谱多域搜索结果列表，区分课程、亮星黑体色温点、梅西耶星云、轨道机动预设与光学镜组卡片。
/// 【设计模式】：列表投影组件（Search Results Collection View）。
/// 【设计原则】：遵循单一职责原则(SRP)与 393pt 窄屏自适应排版原则。
public struct AtlasSearchResultsSection: View {
    @Environment(\.apsisTheme) private var theme

    private let results: [AtlasSearchResultItem]
    private let query: String
    private let scope: AtlasSearchScope
    private let onInspectResult: (AtlasSearchResultItem) -> Void
    private let onSelectLesson: (String) -> Void
    private let onSelectWorkbench: (ObservatorySectionRoute) -> Void
    private let onClearSearch: () -> Void

    /// 【业务意图】：构建多域检索结果列表视图。
    /// 【边界条件】：无匹配结果时使用 `EmptyObservatoryStateView` 优雅提示重置筛选。
    /// 【副作用说明】：回调标本检视、课程启动或实验台直达闭包。
    public init(
        results: [AtlasSearchResultItem],
        query: String,
        scope: AtlasSearchScope,
        onInspectResult: @escaping (AtlasSearchResultItem) -> Void,
        onSelectLesson: @escaping (String) -> Void,
        onSelectWorkbench: @escaping (ObservatorySectionRoute) -> Void,
        onClearSearch: @escaping () -> Void
    ) {
        self.results = results
        self.query = query
        self.scope = scope
        self.onInspectResult = onInspectResult
        self.onSelectLesson = onSelectLesson
        self.onSelectWorkbench = onSelectWorkbench
        self.onClearSearch = onClearSearch
    }

    /// 渲染结果数量标题栏与匹配结果卡片流。
    ///
    /// - 【业务意图】：清晰呈现跨域检索命中详情，支持一键查看科学参数卡或直接进入课程与实验台。
    /// - 【边界条件】：在空结果场景提供单键清除筛选按钮恢复全盘图谱。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("\(scope.displayTitle.uppercased()) CATALOG MATCHES")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                Spacer()
                Text("\(results.count) found")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary)
            }

            if results.isEmpty {
                EmptyObservatoryStateView(
                    kind: .celestialDome,
                    eyebrow: "CATALOG QUERY",
                    title: "No Matching Observatory Entries",
                    message: "No lessons, Hipparcos stars, Messier deep-sky objects, or simulation presets matched \"\(query)\".",
                    primaryActionTitle: "Reset Catalog Filter",
                    onPrimaryAction: onClearSearch
                )
                .frame(maxWidth: .infinity)
            } else {
                LazyVStack(spacing: theme.layout.spacingXS) {
                    ForEach(results) { item in
                        resultRowCard(item)
                    }
                }
            }
        }
    }

    private func resultRowCard(_ item: AtlasSearchResultItem) -> some View {
        Button {
            if case let .lesson(lesson, _) = item.payload {
                onSelectLesson(lesson.id)
            } else {
                onInspectResult(item)
            }
        } label: {
            VStack(alignment: .leading, spacing: 6.0) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: 8.0) {
                        titleWithSpecimenBead(item)
                        Spacer(minLength: theme.layout.spacingXS)
                        telemetryPill(item)
                    }

                    VStack(alignment: .leading, spacing: 4.0) {
                        titleWithSpecimenBead(item)
                        telemetryPill(item)
                    }
                }

                Text(item.subtitle)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6.0) {
                    Text(item.scope.displayTitle.uppercased())
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.colors.accentCyanReadable)
                        .padding(.horizontal, 6.0)
                        .padding(.vertical, 2.0)
                        .background {
                            Capsule(style: .continuous)
                                .fill(theme.colors.accentCyan.opacity(theme.isDark ? 0.14 : 0.10))
                        }

                    ForEach(item.metadataTags.prefix(2), id: \.self) { tag in
                        Text(tag)
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4.0)

                    Text(item.scope == .lessons ? "Open Lesson →" : "Inspect →")
                        .font(.system(.caption2, design: .default, weight: .semibold))
                        .foregroundStyle(theme.colors.accentGoldReadable)
                }
            }
            .padding(theme.layout.spacingSM)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
        .contextMenu {
            Button("Inspect Details", systemImage: "info.circle") {
                onInspectResult(item)
            }
            if let lessonID = item.linkedLessonID {
                Button("Open Feynman Lesson (\(lessonID))", systemImage: "text.bubble") {
                    onSelectLesson(lessonID)
                }
            }
            Button("Launch \(item.targetWorkbenchRoute.displayTitle)", systemImage: item.targetWorkbenchRoute.systemSymbolName) {
                onSelectWorkbench(item.targetWorkbenchRoute)
            }
        }
        .accessibilityIdentifier("apsis.atlas.searchResult.\(item.id)")
    }

    private func titleWithSpecimenBead(_ item: AtlasSearchResultItem) -> some View {
        HStack(spacing: 8.0) {
            Circle()
                .fill(Color(apsisHex: item.accentHexColor))
                .frame(width: 9.0, height: 9.0)
                .overlay {
                    Circle()
                        .strokeBorder(theme.colors.borderHairline, lineWidth: 0.75)
                }

            Text(item.title)
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                .multilineTextAlignment(.leading)
        }
    }

    private func telemetryPill(_ item: AtlasSearchResultItem) -> some View {
        Text(item.telemetryBadge)
            .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            .padding(.horizontal, 8.0)
            .padding(.vertical, 3.0)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            }
    }
}

/// 【职责说明】：渲染观测台五大专属交互实验室的快捷启动卡片横栏（轨道工作台、天球实验室、光学长凳、费曼工作坊与复习分析中心）。
/// 【设计模式】：导航入口网格组件（Workbench Quick-Launch Grid）。
/// 【设计原则】：遵循单一职责原则(SRP)与自适应响应式布局原则。
public struct AtlasWorkbenchesStrip: View {
    @Environment(\.apsisTheme) private var theme

    private let dueRecallCount: Int
    private let onSelectWorkbench: (ObservatorySectionRoute) -> Void

    private let workbenchRoutes: [ObservatorySectionRoute] = [
        .orbitalWorkbench,
        .celestialLab,
        .opticsLab,
        .feynmanStudio,
        .recallAnalytics
    ]

    /// 【业务意图】：构建五大交互工作台快捷跳转带。
    /// 【边界条件】：在主动回忆入口动态标注到期卡片角标。
    /// 【副作用说明】：点击触发 `onSelectWorkbench` 路由回调。
    public init(
        dueRecallCount: Int,
        onSelectWorkbench: @escaping (ObservatorySectionRoute) -> Void
    ) {
        self.dueRecallCount = dueRecallCount
        self.onSelectWorkbench = onSelectWorkbench
    }

    /// 渲染跨端适配的实验室入口网格。
    ///
    /// - 【业务意图】：为熟悉探索流程的学习者提供无需经由课程直接开启仿真沙盒的快捷通道。
    /// - 【边界条件】：在 393pt 窄屏及 iPad 宽屏自适应列数。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("OBSERVATORY INSTRUMENTS & LABS")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            let columns = [
                GridItem(.adaptive(minimum: 155.0, maximum: 260.0), spacing: theme.layout.spacingXS)
            ]

            LazyVGrid(columns: columns, spacing: theme.layout.spacingXS) {
                ForEach(workbenchRoutes, id: \.self) { route in
                    workbenchCard(route)
                }
            }
        }
    }

    private func workbenchCard(_ route: ObservatorySectionRoute) -> some View {
        let toneColor = routeTint(route)
        return Button {
            onSelectWorkbench(route)
        } label: {
            VStack(alignment: .leading, spacing: 6.0) {
                HStack {
                    Image(systemName: route.systemSymbolName)
                        .font(.system(size: 16.0, weight: .semibold))
                        .foregroundStyle(toneColor)

                    Spacer()

                    if route == .recallAnalytics && dueRecallCount > 0 {
                        Text("\(dueRecallCount) DUE")
                            .apsisTextStyle(.badgeCounter, color: theme.colors.onAccentInk, clampDynamicType: true)
                            .padding(.horizontal, 6.0)
                            .padding(.vertical, 2.0)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(theme.colors.accentGoldReadable)
                            }
                    } else {
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 11.0, weight: .semibold))
                            .foregroundStyle(theme.colors.inkMuted)
                    }
                }

                Text(route.displayTitle)
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                    .lineLimit(1)

                Text(route.subtitle)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(theme.layout.spacingSM)
            .frame(maxWidth: .infinity, minHeight: 92.0, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
        .accessibilityIdentifier("apsis.atlas.workbenchCard.\(route.rawValue)")
    }

    private func routeTint(_ route: ObservatorySectionRoute) -> Color {
        switch route {
        case .atlas: return theme.colors.inkPrimary
        case .orbitalWorkbench: return theme.colors.accentCyanReadable
        case .celestialLab: return theme.colors.accentGoldReadable
        case .opticsLab: return theme.colors.semanticEmeraldReadable
        case .feynmanStudio: return theme.colors.semanticVioletReadable
        case .recallAnalytics: return theme.colors.accentGoldReadable
        }
    }
}

/// 【职责说明】：展示星表亮星、梅西耶深空目标、轨道机动预设与光学望远镜方案完整科学遥测详情的模态检视弹窗。
/// 【设计模式】：模态科学档案检视页（Specimen Inspector Sheet）。
/// 【设计原则】：遵循单一职责原则(SRP)与复用 `TelemetryGridSection` 零重复原则。
public struct AtlasSpecimenInspectorSheet: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    private let specimen: AtlasSpecimenDetailPayload
    private let onOpenLesson: (String) -> Void
    private let onLaunchWorkbench: (ObservatorySectionRoute) -> Void

    /// 【业务意图】：构建天体或仪器标本科学档案检视弹窗。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：点击入口按钮会关闭弹窗并触发导航回调。
    public init(
        specimen: AtlasSpecimenDetailPayload,
        onOpenLesson: @escaping (String) -> Void,
        onLaunchWorkbench: @escaping (ObservatorySectionRoute) -> Void
    ) {
        self.specimen = specimen
        self.onOpenLesson = onOpenLesson
        self.onLaunchWorkbench = onLaunchWorkbench
    }

    /// 渲染科学摘要卡片、结构化物理遥测表、关联费曼课程及实验室跳转按钮。
    ///
    /// - 【业务意图】：将搜索发现转化为实时物理交互或费曼概念学习入口。
    /// - 【边界条件】：兼容浅色象牙纸面与暗夜天顶深底主题。
    /// - 【副作用说明】：无。
    public var body: some View {
        let telemetryItems = specimen.telemetryMetrics.map { entry in
            TelemetryItem(
                id: entry.id,
                label: entry.label,
                value: entry.value,
                unit: entry.unit,
                tone: .cyan
            )
        }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                    VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                        HStack(spacing: 8.0) {
                            Circle()
                                .fill(Color(apsisHex: specimen.accentHexColor))
                                .frame(width: 12.0, height: 12.0)
                            Text(specimen.eyebrow)
                                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                        }

                        Text(specimen.title)
                            .apsisTextStyle(.heroDisplay, color: theme.colors.inkPrimary)

                        Text(specimen.designation)
                            .apsisTextStyle(.controlLabel, color: theme.colors.accentCyanReadable)

                        Text(specimen.summary)
                            .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(theme.layout.spacingMD)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)

                    TelemetryGridSection(
                        title: "Physical & Ephemeris Telemetry",
                        items: telemetryItems,
                        badgeText: "J2000 / SI"
                    )

                    if !specimen.relatedLessonIDs.isEmpty {
                        relatedLessonsCard
                    }

                    Button {
                        dismiss()
                        onLaunchWorkbench(specimen.launchWorkbenchRoute)
                    } label: {
                        Label(specimen.launchButtonTitle, systemImage: specimen.launchWorkbenchRoute.systemSymbolName)
                            .font(.system(.subheadline, design: .default, weight: .semibold))
                            .foregroundStyle(theme.colors.onAccentInk)
                            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(theme.layout.spacingMD)
            }
            .apsisObservatoryCanvas(style: .celestialNight, configuration: .quietEditorial, ignoresSafeArea: true)
            .navigationTitle("Observatory Specimen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(theme.colors.accentCyanReadable)
                }
            }
        }
    }

    private var relatedLessonsCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("LINKED FEYNMAN LESSONS")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            FlowActionChipRow(lessonIDs: specimen.relatedLessonIDs) { lessonID in
                dismiss()
                onOpenLesson(lessonID)
            }
        }
        .padding(theme.layout.spacingMD)
        .frame(maxWidth: .infinity, alignment: .leading)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: false)
    }
}

/// 【职责说明】：渲染一组自适应换行排列的课程编号芯片按钮，用于快速跳入关联费曼课程。
/// 【设计模式】：轻量可复用胶囊芯片组件。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct FlowActionChipRow: View {
    @Environment(\.apsisTheme) private var theme
    let lessonIDs: [String]
    let onTap: (String) -> Void

    var body: some View {
        let columns = [GridItem(.adaptive(minimum: 98.0, maximum: 140.0), spacing: 8.0)]
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8.0) {
            ForEach(lessonIDs, id: \.self) { id in
                Button {
                    onTap(id)
                } label: {
                    Label(id, systemImage: "text.bubble.fill")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                        .padding(.horizontal, 10.0)
                        .frame(maxWidth: .infinity)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
