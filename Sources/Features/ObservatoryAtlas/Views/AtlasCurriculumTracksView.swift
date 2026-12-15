import Foundation
import SwiftUI

/// 【职责说明】：渲染对标 Brilliant 结构化学习路径的六大模块、36 节编号课程卡片及每课 5 阶段流转药丸与深度研习预览弹窗。
/// 【设计模式】：结构化学习轨迹视图（Structured Curriculum Track List）+ 详情预览弹窗。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与双主题 WCAG 对比度合规标准。
public struct AtlasCurriculumTracksView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let constellationNodes: [ModuleConstellationNode]
    private let selectedModule: FeynmanModuleKind
    private let expandedModules: Set<FeynmanModuleKind>
    private let trackItemsProvider: (FeynmanModuleKind) -> [AtlasLessonTrackItem]
    private let onToggleModule: (FeynmanModuleKind) -> Void
    private let onSelectLesson: (String) -> Void
    private let onSelectWorkbench: (ObservatorySectionRoute) -> Void
    private let onOpenPreview: (FeynmanLesson) -> Void

    /// 【业务意图】：构造 36 课模块化课程轨迹与编号路线图容器。
    /// 【边界条件】：支持单列紧凑 iPhone 展开与 iPad 宽屏清晰排版。
    /// 【副作用说明】：回调模块展开、课程进入、工作台跳转及预习卡开启事件。
    public init(
        constellationNodes: [ModuleConstellationNode],
        selectedModule: FeynmanModuleKind,
        expandedModules: Set<FeynmanModuleKind>,
        trackItemsProvider: @escaping (FeynmanModuleKind) -> [AtlasLessonTrackItem],
        onToggleModule: @escaping (FeynmanModuleKind) -> Void,
        onSelectLesson: @escaping (String) -> Void,
        onSelectWorkbench: @escaping (ObservatorySectionRoute) -> Void,
        onOpenPreview: @escaping (FeynmanLesson) -> Void
    ) {
        self.constellationNodes = constellationNodes
        self.selectedModule = selectedModule
        self.expandedModules = expandedModules
        self.trackItemsProvider = trackItemsProvider
        self.onToggleModule = onToggleModule
        self.onSelectLesson = onSelectLesson
        self.onSelectWorkbench = onSelectWorkbench
        self.onOpenPreview = onOpenPreview
    }

    /// 渲染六大模块卡片序列与按需展开的编号微课路线图。
    ///
    /// - 【业务意图】：将 36 门课分层呈现，避免一次性长列表造成认知过载，同时保持一键定位任一课时的直接性。
    /// - 【边界条件】：默认展示全部 6 个模块；选中模块时边框高亮并顺滑展开对应 6 节课程。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            sectionHeaderRow

            LazyVStack(spacing: theme.layout.spacingMD) {
                ForEach(constellationNodes) { node in
                    moduleTrackCard(for: node)
                }
            }
        }
    }

    private var sectionHeaderRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("FEYNMAN LEARNING TRACKS")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                    Text("36 Guided Physics Investigations")
                        .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)
                }
                Spacer(minLength: theme.layout.spacingXS)
                Text("6 Modules · Predict → Mastered")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            }

            VStack(alignment: .leading, spacing: 2.0) {
                Text("FEYNMAN LEARNING TRACKS")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                Text("36 Guided Physics Investigations")
                    .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)
                Text("6 Modules · Predict → Mastered")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            }
        }
    }

    private func moduleTrackCard(for node: ModuleConstellationNode) -> some View {
        let isExpanded = expandedModules.contains(node.module)
        let isFocused = node.module == selectedModule
        let items = isExpanded ? trackItemsProvider(node.module) : []

        return VStack(alignment: .leading, spacing: 0.0) {
            moduleHeaderButton(for: node, isExpanded: isExpanded, isFocused: isFocused)

            if isExpanded {
                Rectangle()
                    .fill(theme.colors.borderHairline.opacity(0.75))
                    .frame(height: theme.layout.hairlineWidth)

                VStack(spacing: theme.layout.spacingSM) {
                    moduleWorkbenchBar(for: node.module)

                    ForEach(items) { item in
                        lessonRoadmapRow(item: item)
                    }
                }
                .padding(theme.layout.spacingMD)
            }
        }
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: true,
            accentBorderColor: isFocused
                ? theme.colors.accentCyan.opacity(theme.isDark ? 0.55 : 0.42)
                : theme.colors.borderHairline
        )
    }

    private func moduleHeaderButton(
        for node: ModuleConstellationNode,
        isExpanded: Bool,
        isFocused: Bool
    ) -> some View {
        Button {
            onToggleModule(node.module)
        } label: {
            HStack(alignment: .center, spacing: theme.layout.spacingSM) {
                ClarityRingGauge(
                    score: node.masteredFraction,
                    title: "M0\(node.module.moduleOrder)",
                    style: .compact(diameter: 60.0)
                )

                VStack(alignment: .leading, spacing: 4.0) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8.0) {
                            moduleOrderBadge(node.module)
                            Text("\(node.masteredLessons)/\(node.totalLessons) Mastered")
                                .apsisTextStyle(.badgeCounter, color: node.masteredLessons == node.totalLessons ? theme.colors.semanticEmeraldReadable : theme.colors.inkSecondary, clampDynamicType: true)
                            if node.activeInProgressLessons > 0 {
                                Text("· \(node.activeInProgressLessons) Active")
                                    .apsisTextStyle(.captionMeta, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                            }
                        }

                        VStack(alignment: .leading, spacing: 2.0) {
                            moduleOrderBadge(node.module)
                            Text("\(node.masteredLessons)/\(node.totalLessons) Mastered")
                                .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
                        }
                    }

                    Text(node.module.title)
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                        .multilineTextAlignment(.leading)

                    Text(node.module.subtitle)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: theme.layout.spacingXS)

                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 14.0, weight: .semibold))
                    .foregroundStyle(isFocused ? theme.colors.accentCyanReadable : theme.colors.inkSecondary)
                    .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
            }
            .padding(theme.layout.spacingMD)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Module \(node.module.moduleOrder): \(node.module.title)")
        .accessibilityValue("\(node.masteredLessons) of \(node.totalLessons) mastered, \(isExpanded ? "expanded" : "collapsed")")
        .accessibilityIdentifier("apsis.atlas.moduleHeader.\(node.module.rawValue)")
    }

    private func moduleOrderBadge(_ module: FeynmanModuleKind) -> some View {
        Text("TRACK 0\(module.moduleOrder)")
            .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            .padding(.horizontal, 7.0)
            .padding(.vertical, 2.5)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.accentGold.opacity(theme.isDark ? 0.14 : 0.10))
            }
    }

    private func moduleWorkbenchBar(for module: FeynmanModuleKind) -> some View {
        let route = module.workbenchRoute
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: route.systemSymbolName)
                    .font(.system(size: 13.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                Text("Paired Simulator: \(route.displayTitle)")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                Spacer(minLength: theme.layout.spacingXS)
                workbenchPillButton(route: route)
            }

            VStack(alignment: .leading, spacing: 6.0) {
                HStack(spacing: 6.0) {
                    Image(systemName: route.systemSymbolName)
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(theme.colors.accentCyanReadable)
                    Text("Paired Simulator: \(route.displayTitle)")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                }
                workbenchPillButton(route: route)
            }
        }
        .padding(.horizontal, theme.layout.spacingSM)
        .padding(.vertical, 8.0)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.colors.surfacePrimary)
        }
    }

    private func workbenchPillButton(route: ObservatorySectionRoute) -> some View {
        Button {
            onSelectWorkbench(route)
        } label: {
            Text("Launch \(route.displayTitle)")
                .font(.system(.caption, design: .default, weight: .semibold))
                .foregroundStyle(theme.colors.accentCyanReadable)
                .padding(.horizontal, 12.0)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.colors.accentCyan.opacity(theme.isDark ? 0.14 : 0.10))
                }
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(theme.colors.accentCyan.opacity(0.40), lineWidth: theme.layout.hairlineWidth)
                }
                .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func lessonRoadmapRow(item: AtlasLessonTrackItem) -> some View {
        let stage = item.currentStage
        let isMastered = stage == .mastered

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            // 顶部编号、推荐标识与阶段状态
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8.0) {
                    lessonIdentityBadgeCluster(item: item)
                    Spacer(minLength: theme.layout.spacingXS)
                    lessonStagePill(item: item)
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    lessonIdentityBadgeCluster(item: item)
                    lessonStagePill(item: item)
                }
            }

            // 课程主标题与物理核心问题
            Button {
                onSelectLesson(item.lesson.id)
            } label: {
                VStack(alignment: .leading, spacing: 5.0) {
                    Text(item.lesson.title)
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                        .multilineTextAlignment(.leading)

                    Text(item.lesson.coreQuestion)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.atlas.lessonRow.\(item.lesson.id)")

            // 五阶段微观指示胶囊条（Predict -> Mastered）
            stageProgressionPills(currentStage: stage)

            // 底部公式、前置提示与双入口按钮
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    lessonMetaFootnote(item: item)
                    Spacer(minLength: theme.layout.spacingXS)
                    lessonActionButtons(item: item)
                }

                VStack(alignment: .leading, spacing: 8.0) {
                    lessonMetaFootnote(item: item)
                    lessonActionButtons(item: item)
                }
            }
        }
        .padding(theme.layout.spacingSM)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl + 2.0, style: .continuous)
                .fill(
                    isMastered
                        ? theme.colors.semanticEmerald.opacity(theme.isDark ? 0.08 : 0.06)
                        : theme.colors.surfacePrimary.opacity(theme.isDark ? 0.85 : 0.72)
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl + 2.0, style: .continuous)
                .strokeBorder(
                    item.isRecommendedNext
                        ? theme.colors.accentGold.opacity(0.65)
                        : (isMastered ? theme.colors.semanticEmerald.opacity(0.45) : theme.colors.borderHairline),
                    lineWidth: theme.layout.hairlineWidth
                )
        }
    }

    private func lessonIdentityBadgeCluster(item: AtlasLessonTrackItem) -> some View {
        HStack(spacing: 6.0) {
            Text(item.moduleStepCode)
                .font(.system(.caption2, design: .monospaced).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(theme.colors.onAccentInk)
                .padding(.horizontal, 7.0)
                .padding(.vertical, 3.0)
                .background {
                    RoundedRectangle(cornerRadius: 5.0, style: .continuous)
                        .fill(
                            item.currentStage == .mastered
                                ? theme.colors.semanticEmerald
                                : (item.isRecommendedNext ? theme.colors.accentGold : theme.colors.accentCyan)
                        )
                }

            Text(item.lesson.id)
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)

            if item.isRecommendedNext {
                Text("NEXT UP")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    .padding(.horizontal, 6.0)
                    .padding(.vertical, 2.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.accentGold.opacity(theme.isDark ? 0.16 : 0.12))
                    }
            }
        }
    }

    private func lessonStagePill(item: AtlasLessonTrackItem) -> some View {
        let stage = item.currentStage
        let pillColor: Color
        switch stage {
        case .mastered:
            pillColor = theme.colors.semanticEmeraldReadable
        case .teachBack, .diagnoseFault:
            pillColor = theme.colors.accentGoldReadable
        case .simulate:
            pillColor = theme.colors.accentCyanReadable
        case .predict:
            pillColor = theme.colors.inkSecondary
        }

        return HStack(spacing: 5.0) {
            Image(systemName: stage.systemSymbolName)
                .font(.system(size: 10.5, weight: .semibold))
            Text(stage.displayTitle)
                .apsisTextStyle(.badgeCounter, color: pillColor, clampDynamicType: true)
            if item.bestClarityScore > 0.0 {
                Text("· \(Int(item.bestClarityScore.rounded()))%")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.clarityColor(for: item.bestClarityScore / 100.0, readable: true), clampDynamicType: true)
            }
        }
        .foregroundStyle(pillColor)
    }

    private func stageProgressionPills(currentStage: FeynmanStageKind) -> some View {
        HStack(spacing: 4.0) {
            ForEach(FeynmanStageKind.allCases, id: \.self) { step in
                let isDone = step.stepIndex < currentStage.stepIndex || currentStage == .mastered
                let isCurrent = step == currentStage && currentStage != .mastered
                let pillTextColor: Color = isDone
                    ? theme.colors.semanticEmeraldReadable
                    : (isCurrent ? theme.colors.accentGoldReadable : theme.colors.inkMuted)
                let bgColor: Color = isDone
                    ? theme.colors.semanticEmerald.opacity(theme.isDark ? 0.16 : 0.12)
                    : (isCurrent ? theme.colors.accentGold.opacity(theme.isDark ? 0.16 : 0.12) : theme.colors.surfaceElevated.opacity(0.5))

                Text(step.shortLabel)
                    .font(.system(size: 10.0, weight: isCurrent || isDone ? .semibold : .regular, design: .monospaced))
                    .foregroundStyle(pillTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 6.0)
                    .padding(.vertical, 3.0)
                    .frame(maxWidth: .infinity)
                    .background {
                        Capsule(style: .continuous)
                            .fill(bgColor)
                    }
            }
        }
    }

    private func lessonMetaFootnote(item: AtlasLessonTrackItem) -> some View {
        VStack(alignment: .leading, spacing: 3.0) {
            Text(item.lesson.keyEquationDisplay)
                .apsisTextStyle(.equationFormula, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                .lineLimit(1)

            if !item.prerequisitesSatisfied && !item.pendingPrerequisiteIDs.isEmpty {
                Text("Recommended prerequisite: \(item.pendingPrerequisiteIDs.joined(separator: ", "))")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            } else {
                Text("\(item.lesson.estimatedMinutes) min · \(item.lesson.defaultAudience.displayName)")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            }
        }
    }

    private func lessonActionButtons(item: AtlasLessonTrackItem) -> some View {
        HStack(spacing: 8.0) {
            Button {
                onOpenPreview(item.lesson)
            } label: {
                Text("Study Guide")
                    .font(.system(.caption, design: .default, weight: .medium))
                    .foregroundStyle(theme.colors.inkPrimary)
                    .padding(.horizontal, 12.0)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfaceElevated)
                    }
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
                    .contentShape(Capsule(style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                onSelectLesson(item.lesson.id)
            } label: {
                HStack(spacing: 4.0) {
                    Text(item.currentStage == .mastered ? "Review" : "Open")
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11.0, weight: .bold))
                }
                .font(.system(.caption, design: .default, weight: .semibold))
                .foregroundStyle(theme.colors.onAccentInk)
                .padding(.horizontal, 14.0)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                }
                .contentShape(Capsule(style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }
}

/// 【职责说明】：渲染单节费曼课程的深度研习预览弹窗，完整展示定量物理推导步骤、科学突破史、前置拓扑及实地观测指引。
/// 【设计模式】：模态详情面板（Lesson Extension Study Sheet）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文科普教学呈现原则。
public struct AtlasLessonStudyPreviewSheet: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    private let preview: AtlasLessonStudyPreview
    private let onStartLesson: (String) -> Void
    private let onOpenWorkbench: (ObservatorySectionRoute) -> Void

    /// 【业务意图】：构建课程深度预习卡弹窗。
    /// 【边界条件】：伴生扩展记录缺失时自动隐藏推导块并维持核心问题与方程展示。
    /// 【副作用说明】：点击按钮触发课室或工作台跳转并关闭当前弹窗。
    public init(
        preview: AtlasLessonStudyPreview,
        onStartLesson: @escaping (String) -> Void,
        onOpenWorkbench: @escaping (ObservatorySectionRoute) -> Void
    ) {
        self.preview = preview
        self.onStartLesson = onStartLesson
        self.onOpenWorkbench = onOpenWorkbench
    }

    /// 渲染包含定量推导例题、科学史注记与前置依赖图的滚动预习页面。
    ///
    /// - 【业务意图】：在正式进入 5 阶段交互之前为学习者提供可离线翻阅的物理讲义与数值例题演算参考。
    /// - 【边界条件】：严格适配深浅双色背景与动态字号。
    /// - 【副作用说明】：无。
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                    headerCard
                    if let ext = preview.studyExtension {
                        workedDerivationCard(ext: ext)
                        historyAndFieldTipCard(ext: ext)
                    }
                    dependencyGraphCard
                    launchFooterButtons
                }
                .padding(theme.layout.spacingMD)
            }
            .apsisObservatoryCanvas(style: .archivalDraft, configuration: .quietEditorial, ignoresSafeArea: true)
            .navigationTitle("\(preview.lesson.id) Study Brief")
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

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("MODULE 0\(preview.lesson.module.moduleOrder) · \(preview.lesson.module.title.uppercased())")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)

            Text(preview.lesson.title)
                .apsisTextStyle(.heroDisplay, color: theme.colors.inkPrimary)

            Text(preview.lesson.coreQuestion)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)

            Text(preview.lesson.keyEquationDisplay)
                .apsisTextStyle(.equationFormula, color: theme.colors.accentCyanReadable)
                .padding(.horizontal, 10.0)
                .padding(.vertical, 6.0)
                .background {
                    RoundedRectangle(cornerRadius: theme.layout.radiusMicro, style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                }
        }
        .padding(theme.layout.spacingMD)
        .frame(maxWidth: .infinity, alignment: .leading)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func workedDerivationCard(ext: LessonStudyExtension) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("WORKED QUANTITATIVE DERIVATION")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable)

            Text(ext.workedProblemPrompt)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(ext.derivationSteps) { step in
                VStack(alignment: .leading, spacing: 4.0) {
                    HStack(spacing: 6.0) {
                        Text("STEP \(step.stepNumber)")
                            .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable)
                        Text(step.expression)
                            .apsisTextStyle(.equationFormula, color: theme.colors.inkPrimary)
                    }
                    Text(step.narrative)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(theme.layout.spacingSM)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                }
            }

            HStack(alignment: .top, spacing: 8.0) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(theme.colors.semanticEmeraldReadable)
                Text(ext.quantitativeResultSummary)
                    .apsisTextStyle(.controlLabel, color: theme.colors.semanticEmeraldReadable)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 4.0)
        }
        .padding(theme.layout.spacingMD)
        .frame(maxWidth: .infinity, alignment: .leading)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func historyAndFieldTipCard(ext: LessonStudyExtension) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("HISTORICAL BREAKTHROUGH")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)

            Text(ext.historicalBreakthroughNote)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Rectangle()
                .fill(theme.colors.borderHairline.opacity(0.7))
                .frame(height: theme.layout.hairlineWidth)

            Text("OBSERVATORY FIELD TIP")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable)

            Text(ext.observatoryFieldTip)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(theme.layout.spacingMD)
        .frame(maxWidth: .infinity, alignment: .leading)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var dependencyGraphCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("CONCEPT TOPOLOGY")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            if preview.prerequisites.isEmpty {
                Text("Foundational entry lesson — no prior prerequisites required.")
                    .apsisTextStyle(.captionMeta, color: theme.colors.semanticEmeraldReadable)
            } else {
                Text("Builds on: \(preview.prerequisites.map { "\($0.id) (\($0.title))" }.joined(separator: " · "))")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
            }

            if !preview.dependents.isEmpty {
                Text("Unlocks next: \(preview.dependents.map { "\($0.id) (\($0.title))" }.joined(separator: " · "))")
                    .apsisTextStyle(.captionMeta, color: theme.colors.accentCyanReadable)
            }
        }
        .padding(theme.layout.spacingMD)
        .frame(maxWidth: .infinity, alignment: .leading)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: false)
    }

    private var launchFooterButtons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingSM) {
                openLabButton
                startLessonButton
            }
            VStack(spacing: theme.layout.spacingXS) {
                startLessonButton
                openLabButton
            }
        }
    }

    private var startLessonButton: some View {
        let fill = theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable
        return Button {
            dismiss()
            onStartLesson(preview.lesson.id)
        } label: {
            Label("Enter Feynman Studio", systemImage: "play.fill")
                .font(.system(.subheadline, design: .default, weight: .semibold))
                .foregroundStyle(theme.colors.onAccentInk)
                .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                .background(Capsule(style: .continuous).fill(fill))
        }
        .buttonStyle(.plain)
    }

    private var openLabButton: some View {
        let route = preview.lesson.simulationSeed.workbenchTarget
        return Button {
            dismiss()
            onOpenWorkbench(route)
        } label: {
            Text("Open \(route.displayTitle)")
                .font(.system(.subheadline, design: .default, weight: .medium))
                .foregroundStyle(theme.colors.inkPrimary)
                .frame(maxWidth: .infinity)
                .apsisTactileControlChrome(theme: theme, isCapsule: true)
        }
        .buttonStyle(.plain)
    }
}
