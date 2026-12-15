import Foundation
import SwiftUI

/// 【职责说明】：渲染费曼教学工作坊顶部的五阶段仪器进度带、课程切换胶囊、核心物理方程牌、费曼类比钩子与可搜索 36 课课程浏览抽屉。
/// 【设计模式】：展示组合视图模式（Composite Header View）+ 弹出浏览器表（Modal Sheet Browser）。
/// 【设计原则】：遵循单一职责原则(SRP)、反同质化视觉规范与响应式无裁剪原则（适配 iPad 宽栏与 393pt iPhone 紧凑屏）。
public struct FeynmanStageStepperHeaderView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let lesson: FeynmanLesson
    private let stepperItems: [FeynmanStageStepperItem]
    private let displayedStage: FeynmanStageKind
    private let activeStage: FeynmanStageKind
    private let progressFraction: Double
    private let masteredCount: Int
    private let totalLessonCount: Int
    private let prerequisites: [FeynmanLesson]
    private let dependents: [FeynmanLesson]
    private let coachBadgeCount: Int
    private let isBusy: Bool
    private let onSelectStage: (FeynmanStageKind) -> Void
    private let onReturnToActiveStage: () -> Void
    private let onOpenLessonBrowser: () -> Void
    private let onSelectRelatedLesson: (String) -> Void
    private let onOpenCoach: (() -> Void)?

    @State private var isHeroExpanded: Bool = true
    @State private var isHookExpanded: Bool = true
    @State private var showsEquationContext: Bool = false
    @ScaledMetric(relativeTo: .caption) private var scaledEquationSize: CGFloat = 12.0
    @ScaledMetric(relativeTo: .body) private var scaledPanelEquationSize: CGFloat = 16.0
    @ScaledMetric(relativeTo: .caption2) private var scaledStepperLabelSize: CGFloat = 10.5
    @ScaledMetric(relativeTo: .caption) private var scaledHeaderActionSize: CGFloat = 11.5

    /// 【业务意图】：构建费曼五步交互工作坊的头部进度带与课程导览卡。
    /// 【边界条件】：所有导航与状态切换均通过闭包向上委派，视图本身不直接持有状态机或门面；Stage 4/5 默认折叠开篇导览，且 `isBusy` 为真时禁用步进跃迁防止重入。
    /// 【副作用说明】：本地状态仅管理课程摘要卡、费曼引导钩子与公式解读条的折叠态。
    public init(
        lesson: FeynmanLesson,
        stepperItems: [FeynmanStageStepperItem],
        displayedStage: FeynmanStageKind,
        activeStage: FeynmanStageKind,
        progressFraction: Double,
        masteredCount: Int,
        totalLessonCount: Int,
        prerequisites: [FeynmanLesson],
        dependents: [FeynmanLesson],
        coachBadgeCount: Int = 0,
        isBusy: Bool = false,
        onSelectStage: @escaping (FeynmanStageKind) -> Void,
        onReturnToActiveStage: @escaping () -> Void,
        onOpenLessonBrowser: @escaping () -> Void,
        onSelectRelatedLesson: @escaping (String) -> Void,
        onOpenCoach: (() -> Void)? = nil
    ) {
        self.lesson = lesson
        self.stepperItems = stepperItems
        self.displayedStage = displayedStage
        self.activeStage = activeStage
        self.progressFraction = min(1.0, max(0.0, progressFraction))
        self.masteredCount = masteredCount
        self.totalLessonCount = totalLessonCount
        self.prerequisites = prerequisites
        self.dependents = dependents
        self.coachBadgeCount = coachBadgeCount
        self.isBusy = isBusy
        self.onSelectStage = onSelectStage
        self.onReturnToActiveStage = onReturnToActiveStage
        self.onOpenLessonBrowser = onOpenLessonBrowser
        self.onSelectRelatedLesson = onSelectRelatedLesson
        self.onOpenCoach = onOpenCoach
        let shouldExpandByDefault = displayedStage != .teachBack && displayedStage != .mastered
        self._isHeroExpanded = State(initialValue: shouldExpandByDefault)
        self._isHookExpanded = State(initialValue: shouldExpandByDefault)
    }

    /// 渲染五步状态带、课程选择器、物理定律方程徽章与费曼类比开篇卡片。
    ///
    /// - 【业务意图】：用高辨识度的工程仪器仪表带与印刷级衬线导读，在一屏内呈现当前课次、学习阶段进度与核心物理直觉入口。
    /// - 【边界条件】：采用 `ViewThatFits` 在 393pt 窄屏上无缝切换紧凑进度胶囊，杜绝任何字符截断；在 Stage 4/5 自动收拢为单行可展开摘要条。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let isFocusedProseStage = displayedStage == .teachBack || displayedStage == .mastered
        let compactFocused = isFocusedProseStage && horizontalSizeClass == .compact
        VStack(alignment: .leading, spacing: compactFocused ? 4.0 : (isFocusedProseStage ? 6.0 : theme.layout.spacingMD)) {
            topLessonControlStrip
            stageProgressRibbonCard

            if displayedStage != activeStage {
                inspectingHistoryBanner
            }

            if isHeroExpanded || !isFocusedProseStage {
                expandedLessonHeroCard
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.85), value: displayedStage)
        .onChange(of: displayedStage) { _, newStage in
            let shouldExpand = (newStage != .teachBack && newStage != .mastered)
            isHeroExpanded = shouldExpand
            isHookExpanded = shouldExpand
        }
    }

    // MARK: - 顶部课程选择与进度摘要栏

    @ViewBuilder
    private var topLessonControlStrip: some View {
        if let onOpenCoach {
            HStack(spacing: theme.layout.spacingXS) {
                lessonSelectorPill(compact: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                compactCoachButton(action: onOpenCoach)
            }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingSM) {
                    lessonSelectorPill(compact: false)
                    Spacer(minLength: theme.layout.spacingXS)
                    masteryCounterBadge
                }

                VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                    lessonSelectorPill(compact: true)
                    masteryCounterBadge
                }
            }
        }
    }

    private func lessonSelectorPill(compact: Bool) -> some View {
        Button(action: onOpenLessonBrowser) {
            HStack(spacing: compact ? 6.0 : theme.layout.spacingXS) {
                Text(lesson.id)
                    .apsisTextStyle(.badgeCounter, color: theme.colors.onAccentInk, clampDynamicType: true)
                    .padding(.horizontal, compact ? 7.0 : 8.0)
                    .padding(.vertical, 4.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
                    }

                VStack(alignment: .leading, spacing: 1.0) {
                    Text(lesson.module.shortTitle.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Text("Lesson \(lesson.orderInModule)/6 · \(lesson.estimatedMinutes) min")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                        .lineLimit(1)
                }

                if compact {
                    Spacer(minLength: 2.0)
                }

                Image(systemName: "chevron.down.circle.fill")
                    .font(.system(size: 15.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
            }
            .padding(.horizontal, compact ? 10.0 : 12.0)
            .padding(.vertical, 6.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfaceElevated)
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Select curriculum lesson, current \(lesson.id) \(lesson.title)")
        .accessibilityIdentifier("apsis.feynman.lessonSelectorPill")
    }

    private func compactCoachButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5.0) {
                Image(systemName: "checklist")
                    .font(.system(size: 13.0, weight: .semibold))

                Text("Coach")
                    .font(.system(.subheadline, design: .default, weight: .semibold))
                    .lineLimit(1)

                if coachBadgeCount > 0 {
                    Text("\(coachBadgeCount)")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.onAccentInk, clampDynamicType: true)
                        .padding(.horizontal, 5.5)
                        .padding(.vertical, 1.5)
                        .background {
                            Capsule(style: .continuous)
                                .fill(theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
                        }
                }
            }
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
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel("Open Socratic coach and concept checklist")
        .accessibilityIdentifier("apsis.feynman.compactInspectorButton")
    }

    private var masteryCounterBadge: some View {
        let percent = Int((progressFraction * 100.0).rounded())
        return HStack(spacing: theme.layout.spacingXS) {
            TelemetryReadoutBadge(
                label: "Lesson",
                value: "\(percent)%",
                tone: progressFraction >= 0.99 ? .emerald : .cyan,
                systemImage: progressFraction >= 0.99 ? "checkmark.seal.fill" : "dial.medium"
            )

            TelemetryReadoutBadge(
                label: "Mastered",
                value: "\(masteredCount)/\(max(1, totalLessonCount))",
                tone: masteredCount > 0 ? .gold : .neutral,
                systemImage: "sparkles"
            )
        }
    }

    // MARK: - 五阶段进度流转带

    private var stageProgressRibbonCard: some View {
        let isCompactStage = displayedStage == .teachBack || displayedStage == .mastered
        let embedsCollapsedHeader = isCompactStage && !isHeroExpanded
        return VStack(alignment: .leading, spacing: isCompactStage ? 3.0 : 6.0) {
            if embedsCollapsedHeader {
                HStack(alignment: .center, spacing: theme.layout.spacingXS) {
                    VStack(alignment: .leading, spacing: 2.0) {
                        Text(lesson.title)
                            .font(.system(horizontalSizeClass == .compact ? .subheadline : .headline, design: .serif).weight(.semibold))
                            .foregroundStyle(theme.colors.inkPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)

                        Text(
                            Self.formattedEquationAttributedString(
                                lesson.keyEquationDisplay,
                                baseFontSize: min(17.0, max(11.0, scaledEquationSize - (horizontalSizeClass == .compact ? 0.5 : 0.0)))
                            )
                        )
                        .foregroundStyle(theme.colors.accentCyanReadable)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    heroDetailsToggleButton(isExpanded: false)
                }
            } else {
                HStack(spacing: theme.layout.spacingXS) {
                    Text(onOpenCoach != nil ? "PIPELINE · \(masteredCount)/\(max(1, totalLessonCount)) MASTERED" : "MASTERY PIPELINE")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary.opacity(0.90), clampDynamicType: true)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Spacer()

                    Text(activeStage.displayTitle.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .lineLimit(1)
                }
            }

            stepperNodesRow(compactMode: horizontalSizeClass == .compact)

            if !isCompactStage,
               let blockerText = stepperItems.first(where: { $0.blockerHint != nil })?.blockerHint {
                HStack(spacing: 6.0) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 11.0, weight: .semibold))
                        .foregroundStyle(theme.colors.accentGoldReadable)

                    Text("Next gate: \(blockerText)")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .lineLimit(2)
                }
                .padding(.top, 2.0)
            }
        }
        .padding(.horizontal, theme.layout.spacingMD)
        .padding(.vertical, (isCompactStage && horizontalSizeClass == .compact) ? 4.0 : (isCompactStage ? 6.0 : theme.layout.spacingSM))
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.feynman.stageStepper")
    }

    private func stepperNodesRow(compactMode: Bool) -> some View {
        let circleDiameter: CGFloat = compactMode ? 28.0 : 32.0
        let segmentCount = max(1, stepperItems.count - 1)
        let litSegments = Self.completedBridgeCount(in: stepperItems)
        let litFraction = CGFloat(litSegments) / CGFloat(segmentCount)

        return HStack(spacing: 0.0) {
            ForEach(stepperItems) { item in
                stepperNodeButton(for: item, compactMode: compactMode)
            }
        }
        .background(alignment: .top) {
            GeometryReader { geo in
                let columnCount = max(2, stepperItems.count)
                let insetX = geo.size.width / CGFloat(columnCount * 2)
                let trackWidth = max(0.0, geo.size.width - insetX * 2.0)
                let trackCenterY = 3.0 + (circleDiameter * 0.5)

                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(theme.colors.inkMuted.opacity(theme.isDark ? 0.35 : 0.28))
                        .frame(width: trackWidth, height: 2.0)

                    if litSegments > 0 {
                        Capsule(style: .continuous)
                            .fill(theme.colors.semanticEmerald.opacity(theme.isDark ? 0.85 : 0.78))
                            .frame(width: trackWidth * litFraction, height: 2.0)
                    }
                }
                .offset(x: insetX, y: trackCenterY - 1.0)
            }
        }
    }

    private static func completedBridgeCount(in items: [FeynmanStageStepperItem]) -> Int {
        var count = 0
        for item in items.dropLast() {
            if item.status == .completed || item.status == .inspectingCompleted {
                count += 1
            } else {
                break
            }
        }
        return count
    }

    @ViewBuilder
    private func stepperNodeButton(
        for item: FeynmanStageStepperItem,
        compactMode: Bool
    ) -> some View {
        let visual = colorsForStageStatus(item.status, stage: item.stage)
        let labelText = compactMode
            ? "\(item.stage.stepIndex + 1). \(item.stage.shortLabel)"
            : item.stage.shortLabel

        if item.isInteractive && !isBusy {
            Button {
                onSelectStage(item.stage)
            } label: {
                stepperNodeLabel(item: item, visual: visual, labelText: labelText, compactMode: compactMode)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(item.stage.displayTitle), \(item.status.accessibilityDescription)")
            .accessibilityIdentifier("apsis.feynman.stepper.\(item.stage.rawValue)")
        } else {
            stepperNodeLabel(item: item, visual: visual, labelText: labelText, compactMode: compactMode)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(item.stage.displayTitle), \(item.status.accessibilityDescription)")
                .accessibilityHint(item.blockerHint ?? "Complete previous stages to unlock")
                .accessibilityIdentifier("apsis.feynman.stepper.\(item.stage.rawValue)")
        }
    }

    private func stepperNodeLabel(
        item: FeynmanStageStepperItem,
        visual: (fill: Color, stroke: Color, iconTint: Color, textTint: Color),
        labelText: String,
        compactMode: Bool
    ) -> some View {
        let ringStrokeStyle = item.status == .locked
            ? StrokeStyle(lineWidth: 1.0, dash: [3.0, 2.5])
            : StrokeStyle(lineWidth: item.status == .active ? 1.8 : 1.0)

        return VStack(spacing: 4.0) {
            ZStack {
                Circle()
                    .fill(theme.colors.surfaceElevated)
                    .frame(width: compactMode ? 28.0 : 32.0, height: compactMode ? 28.0 : 32.0)

                Circle()
                    .fill(visual.fill)
                    .frame(width: compactMode ? 28.0 : 32.0, height: compactMode ? 28.0 : 32.0)
                    .overlay {
                        Circle()
                            .strokeBorder(visual.stroke, style: ringStrokeStyle)
                    }

                Image(systemName: iconForStageItem(item))
                    .font(.system(size: compactMode ? 11.5 : 13.0, weight: .semibold))
                    .foregroundStyle(visual.iconTint)
            }
            .apsisGlow(
                color: visual.stroke,
                isActive: item.status == .active || item.status == .inspectingCompleted,
                intensity: .subtle
            )

            Text(compactMode ? labelText : "\(item.stage.stepIndex + 1). \(labelText)")
                .font(
                    .system(
                        size: min(14.0, max(9.5, scaledStepperLabelSize - (compactMode ? 0.5 : 0.0))),
                        weight: item.status == .active ? .bold : .semibold,
                        design: .default
                    )
                )
                .foregroundStyle(visual.textTint)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
                .allowsTightening(true)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: theme.layout.minimumTouchTarget)
        .padding(.vertical, 3.0)
        .padding(.horizontal, 2.0)
        .background {
            if item.stage == displayedStage {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(visual.stroke.opacity(theme.isDark ? 0.12 : 0.08))
            }
        }
        .contentShape(Rectangle())
    }

    private func iconForStageItem(_ item: FeynmanStageStepperItem) -> String {
        switch item.status {
        case .locked:
            return "lock.fill"
        case .completed, .inspectingCompleted:
            return item.stage == .mastered ? "checkmark.seal.fill" : "checkmark"
        case .active:
            return item.stage.systemSymbolName
        }
    }

    private func colorsForStageStatus(
        _ status: FeynmanStageNodeStatus,
        stage: FeynmanStageKind
    ) -> (fill: Color, stroke: Color, iconTint: Color, textTint: Color) {
        switch status {
        case .locked:
            return (
                theme.colors.surfacePrimary,
                theme.colors.inkSecondary.opacity(theme.isDark ? 0.45 : 0.42),
                theme.colors.inkSecondary,
                theme.colors.inkSecondary
            )
        case .active:
            let isMastered = stage == .mastered
            let vivid = isMastered ? theme.colors.semanticEmerald : theme.colors.accentCyan
            let readable = isMastered ? theme.colors.semanticEmeraldReadable : theme.colors.accentCyanReadable
            return (
                vivid.opacity(theme.isDark ? 0.24 : 0.16),
                vivid,
                readable,
                readable
            )
        case .completed:
            return (
                theme.colors.semanticEmerald.opacity(theme.isDark ? 0.20 : 0.14),
                theme.colors.semanticEmerald,
                theme.colors.semanticEmeraldReadable,
                theme.colors.inkPrimary
            )
        case .inspectingCompleted:
            return (
                theme.colors.accentGold.opacity(theme.isDark ? 0.22 : 0.14),
                theme.colors.accentGold,
                theme.colors.accentGoldReadable,
                theme.colors.accentGoldReadable
            )
        }
    }

    // MARK: - 历史阶段回看提示条

    private var inspectingHistoryBanner: some View {
        HStack(spacing: theme.layout.spacingSM) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 14.0, weight: .semibold))
                .foregroundStyle(theme.colors.accentGoldReadable)

            VStack(alignment: .leading, spacing: 2.0) {
                Text("Inspecting Completed Stage: \(displayedStage.displayTitle)")
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)

                Text("Your live stage is \(activeStage.displayTitle). Jump back whenever ready.")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
            }

            Spacer(minLength: theme.layout.spacingXS)

            Button(action: onReturnToActiveStage) {
                    Text("Resume Active")
                        .font(.system(.caption, design: .default, weight: .semibold))
                        .foregroundStyle(theme.colors.onAccentInk)
                        .padding(.horizontal, 12.0)
                        .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.feynman.returnToActiveStage")
        }
        .padding(.horizontal, theme.layout.spacingMD)
        .padding(.vertical, theme.layout.spacingSM)
        .apsisInstrumentBezel(
            tone: .overlay,
            showCornerTicks: false,
            accentBorderColor: theme.colors.accentGold.opacity(0.6)
        )
    }

    // MARK: - 课程编辑级抬头、公式徽章与费曼引导钩子

    private var expandedLessonHeroCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 6.0) {
                HStack(alignment: .top, spacing: theme.layout.spacingXS) {
                    Text(lesson.title)
                        .apsisTextStyle(.heroDisplay, color: theme.colors.inkPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if displayedStage == .teachBack || displayedStage == .mastered {
                        heroDetailsToggleButton(isExpanded: true)
                    }
                }

                Text(lesson.coreQuestion)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
            }

            equationBadgePanel

            feynmanHookAccordion

            if !prerequisites.isEmpty || !dependents.isEmpty {
                curriculumDependencyStrip
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func heroDetailsToggleButton(isExpanded: Bool) -> some View {
        Button {
            if reduceMotion {
                isHeroExpanded.toggle()
            } else {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                    isHeroExpanded.toggle()
                }
            }
        } label: {
            HStack(spacing: 4.0) {
                Text(isExpanded ? "Hide" : "Details")
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .font(.system(size: min(17.0, max(11.5, scaledEquationSize)), weight: .semibold))
            .foregroundStyle(theme.colors.accentCyanReadable)
            .padding(.horizontal, 12.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .contentShape(Rectangle())
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
            }
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel(isExpanded ? "Collapse lesson prompt and intuition hook" : "Expand lesson prompt, intuition hook, and prerequisites")
        .accessibilityIdentifier("apsis.feynman.toggleLessonDetails")
    }

    private var equationBadgePanel: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: "function")
                    .font(.system(size: min(17.0, max(11.5, scaledEquationSize)), weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)

                Text("GOVERNING RELATION")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)

                Spacer()

                Button {
                    showsEquationContext.toggle()
                } label: {
                    HStack(spacing: 4.0) {
                        Text(showsEquationContext ? "Hide Note" : "Physical Meaning")
                        Image(systemName: showsEquationContext ? "chevron.up" : "chevron.down")
                    }
                    .font(.system(size: min(16.0, max(11.0, scaledHeaderActionSize)), weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("apsis.feynman.toggleEquationNote")
            }

            Text(Self.formattedEquationAttributedString(lesson.keyEquationDisplay, baseFontSize: min(22.0, max(14.0, scaledPanelEquationSize))))
                .foregroundStyle(theme.colors.accentCyanReadable)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)

            if showsEquationContext {
                Text("Goal in Stage 4: translate what this mathematical relationship physically pushes, bends, or trades without relying on raw symbols.")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                    .padding(.top, 2.0)
                    .transition(.opacity)
            }
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .recessed, showCornerTicks: false)
    }

    private var feynmanHookAccordion: some View {
        VStack(alignment: .leading, spacing: 6.0) {
            Button {
                isHookExpanded.toggle()
            } label: {
                HStack(spacing: theme.layout.spacingXS) {
                    Rectangle()
                        .fill(theme.colors.accentGold)
                        .frame(width: 3.0, height: 14.0)
                        .clipShape(Capsule())

                    Text("FEYNMAN INTUITION HOOK")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)

                    Spacer()

                    Image(systemName: isHookExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11.0, weight: .semibold))
                        .foregroundStyle(theme.colors.inkMuted)
                }
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isHookExpanded {
                Text(lesson.feynmanHook)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                    .padding(.leading, theme.layout.spacingSM)
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(theme.colors.accentGold.opacity(0.65))
                            .frame(width: 2.5)
                            .clipShape(Capsule())
                    }
                    .transition(.opacity)
            }
        }
    }

    private var curriculumDependencyStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: theme.layout.spacingXS) {
                ForEach(prerequisites) { prereq in
                    dependencyChip(prefix: "Builds on", target: prereq, tone: .neutral)
                }
                ForEach(dependents.prefix(2)) { dep in
                    dependencyChip(prefix: "Unlocks", target: dep, tone: .cyan)
                }
            }
        }
    }

    private func dependencyChip(prefix: String, target: FeynmanLesson, tone: TelemetryTone) -> some View {
        let colors = tone.colorPair(in: theme)
        return Button {
            onSelectRelatedLesson(target.id)
        } label: {
            HStack(spacing: 5.0) {
                Text(prefix)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
                Text(target.id)
                    .apsisTextStyle(.badgeCounter, color: colors.readable, clampDynamicType: true)
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 12.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(prefix) \(target.id): \(target.title)")
    }

    private static func makeCachedRegex(_ pattern: String) -> NSRegularExpression? {
        do {
            return try NSRegularExpression(pattern: pattern)
        } catch {
            return nil
        }
    }

    private static let cachedTokenReplacementRules: [(regex: NSRegularExpression, replacement: String)] = {
        let specs: [(pattern: String, replacement: String)] = [
            (#"\bmu\b"#, "μ"),
            (#"\blambda\b"#, "λ"),
            (#"\btheta\b"#, "θ"),
            (#"\bvarepsilon\b"#, "ε"),
            (#"\bepsilon\b"#, "ε"),
            (#"\bphi\b"#, "φ"),
            (#"\bdelta\b"#, "δ"),
            (#"\bpi\b"#, "π"),
            (#"\brho\b"#, "ρ"),
            (#"\bOmega\b"#, "Ω"),
            (#"\sdeg\b"#, "°")
        ]
        return specs.compactMap { spec in
            guard let compiled = makeCachedRegex(spec.pattern) else { return nil }
            return (compiled, spec.replacement)
        }
    }()

    private static let cachedSubscriptRegex: NSRegularExpression? = makeCachedRegex(#"([A-Za-zα-ωΑ-Ω])_([A-Za-z0-9]+)"#)

    /// 【业务意图】：将原始公式中的 ASCII 物理符号替换为排版级 Unicode 数学记号，并在无空格复合单位（如 `km/s`、`m/s²`）斜杠两侧插入 U+2060 零宽连字符，防止断行拆裂单位。
    /// 【边界条件】：使用静态缓存整词正则替换希腊字母与算子，保留带空格常规除法（如 `μ / r`）的换行弹性与原词完整性。
    /// 【副作用说明】：纯函数，无副作用。
    static func nonBreakingUnitText(_ text: String) -> String {
        var formatted = text
        let exactReplacements: [(String, String)] = [
            ("v_circ", "v_c"),
            ("sqrt(", "√("),
            ("Delta ", "Δ"),
            ("um/s^2", "μm/s²"),
            ("um/s²", "μm/s²"),
            (" * ", " · "),
            (" => ", " ⇒ "),
            ("^2", "²"),
            ("^3", "³")
        ]
        for (source, replacement) in exactReplacements {
            formatted = formatted.replacingOccurrences(of: source, with: replacement)
        }

        for rule in cachedTokenReplacementRules {
            let nsRange = NSRange(formatted.startIndex..<formatted.endIndex, in: formatted)
            formatted = rule.regex.stringByReplacingMatches(in: formatted, range: nsRange, withTemplate: rule.replacement)
        }

        guard formatted.contains("/") else { return formatted }
        let scalars = Array(formatted.unicodeScalars)
        var result = ""
        result.reserveCapacity(formatted.count + 8)
        for idx in scalars.indices {
            let scalar = scalars[idx]
            if scalar == "/" {
                let prevNonSpace = idx > 0 && !CharacterSet.whitespacesAndNewlines.contains(scalars[idx - 1])
                let nextNonSpace = idx + 1 < scalars.count && !CharacterSet.whitespacesAndNewlines.contains(scalars[idx + 1])
                if prevNonSpace && nextNonSpace {
                    result.append("\u{2060}/\u{2060}")
                    continue
                }
            }
            result.unicodeScalars.append(scalar)
        }
        return result
    }

    /// 【业务意图】：将标准化物理公式中的 `x_y` 下标记号转换为真下沉排版角标，同时继承非断行单位与等宽字体比例。
    /// 【边界条件】：复用静态预编译正则匹配下标段，避免 `View.body` 每次重绘重复编译，无静默 `try?`。
    /// 【副作用说明】：纯函数，无副作用。
    static func formattedEquationAttributedString(
        _ text: String,
        baseFontSize: CGFloat,
        weight: Font.Weight = .semibold
    ) -> AttributedString {
        let normalized = nonBreakingUnitText(text)
        let baseFont = Font.system(size: baseFontSize, weight: weight, design: .monospaced)
        let subFont = Font.system(size: baseFontSize * 0.72, weight: weight, design: .monospaced)

        guard let regex = cachedSubscriptRegex else {
            var fallback = AttributedString(normalized)
            fallback.font = baseFont
            return fallback
        }

        let nsText = normalized as NSString
        let matches = regex.matches(in: normalized, range: NSRange(location: 0, length: nsText.length))
        guard !matches.isEmpty else {
            var plain = AttributedString(normalized)
            plain.font = baseFont
            return plain
        }

        var result = AttributedString()
        var cursor = 0
        for match in matches {
            let fullRange = match.range
            let baseRange = match.range(at: 1)
            let subRange = match.range(at: 2)

            if fullRange.location > cursor {
                var prefix = AttributedString(nsText.substring(with: NSRange(location: cursor, length: fullRange.location - cursor)))
                prefix.font = baseFont
                result.append(prefix)
            }
            if baseRange.location != NSNotFound {
                var stem = AttributedString(nsText.substring(with: baseRange))
                stem.font = baseFont
                result.append(stem)
            }
            if subRange.location != NSNotFound {
                var subscriptPart = AttributedString(nsText.substring(with: subRange))
                subscriptPart.font = subFont
                subscriptPart.baselineOffset = -baseFontSize * 0.22
                result.append(subscriptPart)
            }
            cursor = fullRange.location + fullRange.length
        }

        if cursor < nsText.length {
            var suffix = AttributedString(nsText.substring(from: cursor))
            suffix.font = baseFont
            result.append(suffix)
        }
        return result
    }
}

/// 【职责说明】：提供可搜索、可按六大模块筛选并展示 36 课掌握度圆环与前置解锁状态的课程浏览器模态表。
/// 【设计模式】：模态选择列表表（Modal Curriculum Browser Sheet）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，全部数据由视图模型只读快照提供。
public struct FeynmanCurriculumBrowserSheet: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Binding private var searchQuery: String
    @Binding private var moduleFilter: FeynmanModuleKind?
    private let rows: [FeynmanCurriculumRowSummary]
    private let moduleSummaries: [FeynmanModuleProgressSummary]
    private let masteredCount: Int
    private let totalCount: Int
    private let onSelectLesson: (String) -> Void

    /// 【业务意图】：构建全量 36 课费曼课程目录选择抽屉。
    /// 【边界条件】：搜索或过滤结果为空时呈现精美矢量 `EmptyObservatoryStateView` 并支持一键重置过滤条件。
    /// 【副作用说明】：选中某课程时调用回调并关闭抽屉。
    public init(
        searchQuery: Binding<String>,
        moduleFilter: Binding<FeynmanModuleKind?>,
        rows: [FeynmanCurriculumRowSummary],
        moduleSummaries: [FeynmanModuleProgressSummary] = [],
        masteredCount: Int,
        totalCount: Int,
        onSelectLesson: @escaping (String) -> Void
    ) {
        self._searchQuery = searchQuery
        self._moduleFilter = moduleFilter
        self.rows = rows
        self.moduleSummaries = moduleSummaries
        self.masteredCount = masteredCount
        self.totalCount = totalCount
        self.onSelectLesson = onSelectLesson
    }

    /// 渲染带模块筛选条、搜索栏与掌握进度徽章的 36 课课程列表。
    ///
    /// - 【业务意图】：让学习者在 6 个学科赛道 36 节课间高速定位并检视自己的前置准备度。
    /// - 【边界条件】：确保在 iPhone 393pt 窄屏上卡片排版紧凑无截断。
    /// - 【副作用说明】：无。
    public var body: some View {
        NavigationStack {
            VStack(spacing: 0.0) {
                filterHeaderBar

                if rows.isEmpty {
                    ScrollView {
                        EmptyObservatoryStateView(
                            kind: .astrolabe,
                            eyebrow: "No Curriculum Matches",
                            title: "No Lessons Found",
                            message: "Try clearing the module filter or searching for a concept such as Kepler, Hohmann, Snell, or Airy.",
                            primaryActionTitle: "Show All 36 Lessons",
                            onPrimaryAction: {
                                searchQuery = ""
                                moduleFilter = nil
                            }
                        )
                        .padding(theme.layout.spacingLG)
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: theme.layout.spacingSM) {
                            if !moduleSummaries.isEmpty {
                                moduleMasteryTrackStrip
                            }

                            ForEach(rows) { row in
                                lessonRowCard(row)
                            }
                        }
                        .padding(theme.layout.spacingMD)
                        .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget, alignment: .leading)
                    }
                }
            }
            .apsisObservatoryCanvas(style: .archivalDraft, configuration: .quietEditorial, ignoresSafeArea: true)
            .navigationTitle("Observatory Curriculum")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text("\(masteredCount)/\(max(1, totalCount)) Mastered")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(.subheadline, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                }
            }
        }
    }

    private var moduleMasteryTrackStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: theme.layout.spacingXS) {
                ForEach(moduleSummaries) { summary in
                    let isActiveFilter = moduleFilter == summary.module
                    Button {
                        moduleFilter = isActiveFilter ? nil : summary.module
                    } label: {
                        VStack(alignment: .leading, spacing: 4.0) {
                            HStack(spacing: 4.0) {
                                Text("M\(summary.module.moduleOrder)")
                                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                                Spacer()
                                Text("\(summary.masteredLessons)/\(summary.totalLessons)")
                                    .apsisTextStyle(.badgeCounter, color: theme.colors.semanticEmeraldReadable, clampDynamicType: true)
                            }

                            Text(summary.module.title)
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary, clampDynamicType: true)
                                .lineLimit(1)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule(style: .continuous)
                                        .fill(theme.colors.gridReticle.opacity(0.6))
                                    Capsule(style: .continuous)
                                        .fill(theme.colors.semanticEmerald)
                                        .frame(width: max(3.0, geo.size.width * summary.completionFraction))
                                }
                            }
                            .frame(height: 4.0)
                        }
                        .padding(theme.layout.spacingSM)
                        .frame(minWidth: 156.0, maxWidth: 156.0, minHeight: theme.layout.minimumTouchTarget, alignment: .leading)
                        .apsisInstrumentBezel(
                            tone: isActiveFilter ? .overlay : .elevated,
                            cornerRadius: theme.layout.radiusControl,
                            showCornerTicks: false,
                            accentBorderColor: isActiveFilter ? theme.colors.accentCyan : nil
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var filterHeaderBar: some View {
        VStack(spacing: theme.layout.spacingXS) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(theme.colors.inkMuted)

                TextField("Search orbits, equations, optics, or lesson ID...", text: $searchQuery)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("apsis.feynman.curriculumSearchField")

                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(theme.colors.inkMuted)
                            .frame(
                                width: theme.layout.minimumTouchTarget,
                                height: theme.layout.minimumTouchTarget
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search query")
                }
            }
            .padding(.horizontal, theme.layout.spacingSM)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: theme.layout.spacingXS) {
                    moduleFilterChip(title: "All Modules", module: nil)
                    ForEach(FeynmanModuleKind.allCases, id: \.self) { module in
                        moduleFilterChip(title: "\(module.moduleOrder). \(module.title)", module: module)
                    }
                }
            }
        }
        .padding(.horizontal, theme.layout.spacingMD)
        .padding(.vertical, theme.layout.spacingSM)
        .background(theme.colors.surfacePrimary)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(theme.colors.borderHairline)
                .frame(height: theme.layout.hairlineWidth)
        }
    }

    private func moduleFilterChip(title: String, module: FeynmanModuleKind?) -> some View {
        let isSelected = moduleFilter == module
        return Button {
            moduleFilter = module
        } label: {
            Text(title)
                .font(.system(.caption, design: .default, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary)
                .padding(.horizontal, 12.0)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            isSelected
                                ? (theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                                : theme.colors.surfaceElevated
                        )
                }
                .overlay {
                    if !isSelected {
                        Capsule(style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    private func lessonRowCard(_ row: FeynmanCurriculumRowSummary) -> some View {
        let scoreNorm = row.bestClarityScore / 100.0
        return Button {
            onSelectLesson(row.lesson.id)
            dismiss()
        } label: {
            HStack(spacing: theme.layout.spacingSM) {
                ClarityRingGauge(
                    score: scoreNorm,
                    title: row.lesson.id,
                    style: .compact(diameter: 58.0)
                )

                VStack(alignment: .leading, spacing: 4.0) {
                    HStack(spacing: 6.0) {
                        Text(row.lesson.module.title.uppercased())
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                            .lineLimit(1)

                        Spacer()

                        stageBadge(row.currentStage)
                    }

                    Text(row.lesson.title)
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                        .multilineTextAlignment(.leading)

                    Text(FeynmanStageStepperHeaderView.formattedEquationAttributedString(row.lesson.keyEquationDisplay, baseFontSize: 12.0, weight: .medium))
                        .foregroundStyle(theme.colors.accentCyanReadable)
                        .lineLimit(1)

                    if !row.prerequisitesSatisfied && !row.unmetPrerequisiteIDs.isEmpty {
                        HStack(spacing: 4.0) {
                            Image(systemName: "arrow.triangle.branch")
                                .font(.system(size: 10.5))
                            Text("Recommended first: \(row.unmetPrerequisiteIDs.joined(separator: ", "))")
                                .apsisTextStyle(.captionMeta, color: theme.colors.accentGoldReadable)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .padding(theme.layout.spacingMD)
            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget, alignment: .leading)
            .apsisInstrumentBezel(
                tone: row.isSelected ? .overlay : .elevated,
                showCornerTicks: row.isSelected,
                accentBorderColor: row.isSelected ? theme.colors.accentCyan : nil
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.feynman.browserRow.\(row.lesson.id)")
    }

    private func stageBadge(_ stage: FeynmanStageKind) -> some View {
        let color: Color = {
            switch stage {
            case .mastered:
                return theme.colors.semanticEmeraldReadable
            case .teachBack, .diagnoseFault:
                return theme.colors.accentGoldReadable
            case .simulate:
                return theme.colors.accentCyanReadable
            case .predict:
                return theme.colors.inkSecondary
            }
        }()

        return Text(stage.shortLabel.uppercased())
            .apsisTextStyle(.badgeCounter, color: color, clampDynamicType: true)
            .padding(.horizontal, 7.0)
            .padding(.vertical, 2.5)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(color.opacity(0.45), lineWidth: theme.layout.hairlineWidth)
            }
    }
}
