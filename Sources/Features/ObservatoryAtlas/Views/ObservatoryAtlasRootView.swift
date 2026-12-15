import Foundation
import SwiftUI

/// 【职责说明】：Apsis 天文台全景课程图谱主页根视图，整合每日直觉挑战英雄卡、6 模块掌握度星座画布、五大目录全域搜索、36 课学习路线图与设置/档案导出弹窗。
/// 【设计模式】：声明式容器根视图（Feature Root View）+ 自适应多断点网格布局。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)、双主题像素级对等规范与 393pt 窄屏零重叠原则。
public struct ObservatoryAtlasRootView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: ObservatoryAtlasViewModel
    private let currentThemeMode: ApsisThemeMode
    private let onSelectLesson: (String) -> Void
    private let onSelectWorkbench: (ObservatorySectionRoute) -> Void
    private let onApplyThemePreference: (ThemeAppearancePreference) -> Void
    private let onOpenCommandPalette: (() -> Void)?

    @State private var isAlmanacSheetPresented: Bool = false

    /// 【业务意图】：构建天文台图谱根视图并注入视图模型、当前解析主题模式及外部导航/主题/命令面板动作回调。
    /// 【边界条件】：所有回调闭包按值传递并严禁在视图内直接读写仓库或构造门面。
    /// 【副作用说明】：视图首次挂载时异步加载全量进度并订阅 `DomainEventBus`。
    public init(
        viewModel: ObservatoryAtlasViewModel,
        currentThemeMode: ApsisThemeMode,
        onSelectLesson: @escaping (String) -> Void,
        onSelectWorkbench: @escaping (ObservatorySectionRoute) -> Void,
        onApplyThemePreference: @escaping (ThemeAppearancePreference) -> Void,
        onOpenCommandPalette: (() -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self.currentThemeMode = currentThemeMode
        self.onSelectLesson = onSelectLesson
        self.onSelectWorkbench = onSelectWorkbench
        self.onApplyThemePreference = onApplyThemePreference
        self.onOpenCommandPalette = onOpenCommandPalette
    }

    /// 渲染自适应天文台图谱主视口与科学详情/设置档案弹出工作单。
    ///
    /// - 【业务意图】：融合 Brilliant 清晰的编号学习赛道与 Sky Guide 精密星盘仪器感，在 Midnight 与 Ivory 双模式下提供一致阅读体验。
    /// - 【边界条件】：底部保留 `compactDockBottomClearance` 安全留白防止悬浮停靠栏遮挡内容；宽屏 iPad（>= 740pt）自动切换两栏星图与挑战并置，竖屏 iPad（< 740pt）与 iPhone 保持全宽单栏堆叠避免窄栏截断。
    /// - 【副作用说明】：生命周期内启动与注销事件监听任务。
    public var body: some View {
        GeometryReader { geometry in
            let isCompact = (horizontalSizeClass == .compact)
            let horizontalPad = theme.layout.contentHorizontalPadding(for: geometry.size.width)
            let isTwoColumn = horizontalSizeClass == .regular && geometry.size.width >= 740.0

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: isCompact ? theme.layout.spacingXS : theme.layout.spacingLG) {
                    atlasCommandHeader
                    AtlasTelemetrySummaryStrip(summary: viewModel.heroSummary) {
                        onSelectWorkbench(.recallAnalytics)
                    }

                    AtlasSearchControlBar(
                        searchQuery: $viewModel.searchQuery,
                        selectedScope: $viewModel.selectedSearchScope,
                        onClear: {
                            viewModel.clearSearch()
                        }
                    )

                    if let error = viewModel.errorMessage {
                        errorBanner(error)
                    }

                    if isShowingSearchCatalog {
                        AtlasSearchResultsSection(
                            results: viewModel.searchResults,
                            query: viewModel.searchQuery,
                            scope: viewModel.selectedSearchScope,
                            onInspectResult: { item in
                                viewModel.inspectSearchResult(item)
                            },
                            onSelectLesson: onSelectLesson,
                            onSelectWorkbench: onSelectWorkbench,
                            onClearSearch: {
                                viewModel.clearSearch()
                            }
                        )
                    } else {
                        heroAndConstellationSection(
                            isTwoColumn: isTwoColumn,
                            availableWidth: geometry.size.width
                        )

                        AtlasWorkbenchesStrip(
                            dueRecallCount: viewModel.heroSummary.dueRecallCount,
                            onSelectWorkbench: onSelectWorkbench
                        )

                        AtlasCelestialExploreHighlightsView(
                            highlights: viewModel.featuredExploreHighlights,
                            onInspectResult: { item in
                                viewModel.inspectSearchResult(item)
                            },
                            onOpenAlmanac: {
                                isAlmanacSheetPresented = true
                            }
                        )

                        AtlasCurriculumTracksView(
                            constellationNodes: viewModel.constellationNodes,
                            selectedModule: viewModel.selectedModule,
                            expandedModules: viewModel.expandedModules,
                            trackItemsProvider: { module in
                                viewModel.trackItems(for: module)
                            },
                            onToggleModule: { module in
                                viewModel.toggleModuleExpansion(module)
                            },
                            onSelectLesson: onSelectLesson,
                            onSelectWorkbench: onSelectWorkbench,
                            onOpenPreview: { lesson in
                                viewModel.openLessonStudyPreview(for: lesson)
                            }
                        )
                    }
                }
                .padding(.horizontal, horizontalPad)
                .padding(.top, isCompact ? 4.0 : theme.layout.spacingMD)
                .padding(.bottom, theme.layout.compactDockBottomClearance)
                .frame(maxWidth: 1220.0)
                .frame(maxWidth: .infinity)
            }
        }
        .apsisObservatoryCanvas(style: .celestialNight, configuration: .standard, ignoresSafeArea: true)
        .task {
            await viewModel.loadAtlasData()
            viewModel.startObservingDomainEvents()
        }
        .onDisappear {
            viewModel.stopObservingDomainEvents()
        }
        .sheet(isPresented: $isAlmanacSheetPresented) {
            ObservatoryReferenceAlmanacSheet(
                snapshot: viewModel.almanacReferenceSnapshot,
                onSelectLesson: onSelectLesson
            )
        }
        .sheet(item: $viewModel.selectedSpecimen) { specimen in
            AtlasSpecimenInspectorSheet(
                specimen: specimen,
                onOpenLesson: onSelectLesson,
                onLaunchWorkbench: onSelectWorkbench
            )
        }
        .sheet(item: $viewModel.selectedLessonPreview) { preview in
            AtlasLessonStudyPreviewSheet(
                preview: preview,
                onStartLesson: onSelectLesson,
                onOpenWorkbench: onSelectWorkbench
            )
        }
        .sheet(isPresented: $viewModel.isSettingsSheetPresented) {
            ObservatorySettingsDossierSheet(
                viewModel: viewModel,
                currentThemeMode: currentThemeMode,
                onApplyThemePreference: onApplyThemePreference
            )
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.atlas.rootView")
    }

    private var isShowingSearchCatalog: Bool {
        !viewModel.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || viewModel.selectedSearchScope != .all
    }

    @ViewBuilder
    private var atlasCommandHeader: some View {
        if horizontalSizeClass == .compact {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: theme.layout.spacingXS) {
                    compactBrandCluster
                    Spacer(minLength: 4.0)
                    headerUtilityButtons(compactSettingsIconOnly: true)
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    compactBrandCluster
                    headerUtilityButtons(compactSettingsIconOnly: false)
                }
            }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: theme.layout.spacingMD) {
                    regularBrandCluster
                    Spacer(minLength: theme.layout.spacingSM)
                    headerUtilityButtons(compactSettingsIconOnly: false)
                }

                VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
                    regularBrandCluster
                    headerUtilityButtons(compactSettingsIconOnly: false)
                }
            }
        }
    }

    private var compactBrandCluster: some View {
        VStack(alignment: .leading, spacing: 1.0) {
            Text("OBSERVATORY ATLAS")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                .lineLimit(1)
            Text("Apsis Observatory")
                .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary, clampDynamicType: true)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
    }

    private var regularBrandCluster: some View {
        VStack(alignment: .leading, spacing: 3.0) {
            Text("OBSERVATORY ATLAS")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
            Text("Apsis Observatory")
                .apsisTextStyle(.heroDisplay, color: theme.colors.inkPrimary)
            Text("Feynman Orbital, Celestial & Optics Curriculum")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
        }
    }

    private func headerUtilityButtons(compactSettingsIconOnly: Bool) -> some View {
        HStack(spacing: compactSettingsIconOnly ? 6.0 : theme.layout.spacingXS) {
            if horizontalSizeClass == .compact, let onOpenCommandPalette {
                Button {
                    onOpenCommandPalette()
                } label: {
                    Image(systemName: "command")
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(theme.colors.accentCyanReadable)
                        .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open Observatory Command Palette")
                .accessibilityIdentifier("apsis.atlas.commandPaletteButton")
            }

            if horizontalSizeClass == .compact {
                Button {
                    let targetPreference: ThemeAppearancePreference = (currentThemeMode == .midnight) ? .light : .dark
                    onApplyThemePreference(targetPreference)
                    Task {
                        await viewModel.applyThemePreference(targetPreference)
                    }
                } label: {
                    HStack(spacing: 5.0) {
                        Image(systemName: currentThemeMode.toggled.symbolName)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(theme.colors.accentGoldReadable)
                        Text(currentThemeMode == .midnight ? "Ivory" : "Midnight")
                            .font(.system(.caption, design: .default, weight: .semibold))
                            .foregroundStyle(theme.colors.inkPrimary)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.horizontal, compactSettingsIconOnly ? 9.0 : 12.0)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Switch to \(currentThemeMode.toggled.displayTitle) Theme")
                .accessibilityIdentifier("apsis.atlas.quickThemeToggle")
            }

            Button {
                viewModel.isSettingsSheetPresented = true
            } label: {
                Group {
                    if compactSettingsIconOnly {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 13.0, weight: .semibold))
                            .foregroundStyle(theme.colors.accentCyanReadable)
                            .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                    } else {
                        HStack(spacing: 6.0) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 13.0, weight: .semibold))
                                .foregroundStyle(theme.colors.accentCyanReadable)
                            Text("Settings & Dossier")
                                .font(.system(.caption, design: .default, weight: .semibold))
                                .foregroundStyle(theme.colors.inkPrimary)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .padding(.horizontal, 12.0)
                    }
                }
                .apsisTactileControlChrome(theme: theme, isCapsule: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Settings and Export Study Dossier")
            .accessibilityIdentifier("apsis.atlas.settingsDossierButton")
        }
    }

    @ViewBuilder
    private func heroAndConstellationSection(isTwoColumn: Bool, availableWidth: CGFloat) -> some View {
        if isTwoColumn {
            HStack(alignment: .top, spacing: theme.layout.spacingMD) {
                dailyHeroCard(prefersCollapsedHook: availableWidth < 880.0)
                    .frame(maxWidth: .infinity)
                constellationCard
                    .frame(maxWidth: .infinity)
            }
        } else {
            dailyHeroCard(prefersCollapsedHook: nil)
            constellationCard
        }
    }

    private func dailyHeroCard(prefersCollapsedHook: Bool?) -> some View {
        DailyCosmicIntuitionHeroCard(
            lesson: viewModel.dailyChallengeLesson,
            progressRecord: viewModel.progressByLessonID[viewModel.dailyChallengeLesson.id],
            prefersCollapsedHook: prefersCollapsedHook,
            onSelectLesson: onSelectLesson,
            onSelectWorkbench: onSelectWorkbench
        )
    }

    private var constellationCard: some View {
        MasteryConstellationCanvasView(
            nodes: viewModel.constellationNodes,
            selectedModule: viewModel.selectedModule,
            onSelectModule: { module in
                viewModel.selectModule(module)
            },
            onOpenWorkbench: onSelectWorkbench
        )
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10.0) {
            Image(systemName: "exclamationmark.octagon.fill")
                .foregroundStyle(theme.colors.semanticCoralReadable)
            VStack(alignment: .leading, spacing: 2.0) {
                Text("ATLAS SYNC NOTICE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticCoralReadable)
                Text(message)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4.0)
            Button("Retry") {
                Task { await viewModel.loadAtlasData() }
            }
            .font(.system(.caption, design: .default, weight: .semibold))
            .foregroundStyle(theme.colors.accentCyanReadable)
            .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
            .contentShape(Rectangle())
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(
            tone: .primary,
            showCornerTicks: false,
            accentBorderColor: theme.colors.semanticCoral.opacity(0.48)
        )
    }
}
