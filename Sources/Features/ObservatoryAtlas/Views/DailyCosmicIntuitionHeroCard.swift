import Foundation
import SwiftUI

/// 【职责说明】：渲染天文台图谱首页的“每日宇宙直觉挑战（Daily Cosmic Intuition）”英雄卡片，突出费曼引导语、核心物理追问、关键方程与一键直达入口。
/// 【设计模式】：展示组件模式（Hero Editorial Card View）。
/// 【设计原则】：遵循单一职责原则(SRP)、双主题对等对比度标准及 393pt 窄屏零截断原则。
public struct DailyCosmicIntuitionHeroCard: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var hookExpansionOverride: Bool?

    private let lesson: FeynmanLesson
    private let progressRecord: LessonProgressRecord?
    private let prefersCollapsedHook: Bool?
    private let onSelectLesson: (String) -> Void
    private let onSelectWorkbench: (ObservatorySectionRoute) -> Void

    /// 【业务意图】：构造每日宇宙直觉挑战英雄卡片。
    /// 【边界条件】：未开始该课程时默认展示 `.predict` 起始阶段徽章；窄屏 iPhone 或窄分栏默认折叠费曼引语以保证双路主按钮首屏可见。
    /// 【副作用说明】：触发 `onSelectLesson` 或 `onSelectWorkbench` 导航回调。
    public init(
        lesson: FeynmanLesson,
        progressRecord: LessonProgressRecord?,
        prefersCollapsedHook: Bool? = nil,
        onSelectLesson: @escaping (String) -> Void,
        onSelectWorkbench: @escaping (ObservatorySectionRoute) -> Void
    ) {
        self.lesson = lesson
        self.progressRecord = progressRecord
        self.prefersCollapsedHook = prefersCollapsedHook
        self.onSelectLesson = onSelectLesson
        self.onSelectWorkbench = onSelectWorkbench
    }

    /// 渲染英雄卡片头部徽章、核心物理问题、费曼钩子引语、公式与双路快捷行动按钮。
    ///
    /// - 【业务意图】：在用户打开 Apsis 的第一秒即建立 Sky Guide 级精密硬件仪式感与 Brilliant 级直觉思考钩子。
    /// - 【边界条件】：在紧凑屏（393pt iPhone）不截断核心问题与方程，默认折叠引语为清晰按钮行，确保 `"Start Daily Intuition"` 与工作台入口 100% 首屏曝光；在宽屏 iPad 保持完整展开。
    /// - 【副作用说明】：点击引语条可原地切换展开或收起状态。
    public var body: some View {
        let stage = progressRecord?.currentStage ?? .predict
        let isCompact = (horizontalSizeClass == .compact)
        let defaultHookExpanded = !(prefersCollapsedHook ?? isCompact)
        let isHookExpanded = hookExpansionOverride ?? defaultHookExpanded

        VStack(alignment: .leading, spacing: isCompact ? 6.0 : theme.layout.spacingMD) {
            topEyebrowRow(stage: stage, isCompact: isCompact)

            VStack(alignment: .leading, spacing: isCompact ? 3.0 : theme.layout.spacingXS) {
                Text(lesson.coreQuestion)
                    .apsisTextStyle(isCompact ? .sectionHeader : .editorialTitle, color: theme.colors.inkPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Text(lesson.title)
                    .apsisTextStyle(.controlLabel, color: theme.colors.accentCyanReadable)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            feynmanHookSection(isExpanded: isHookExpanded, isCompact: isCompact)

            equationAndStageStrip(stage: stage, isCompact: isCompact)

            actionButtonsCluster(isCompact: isCompact)
        }
        .padding(.horizontal, isCompact ? theme.layout.spacingSM : theme.layout.spacingMD)
        .padding(.vertical, isCompact ? 10.0 : theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: true,
            accentBorderColor: theme.colors.accentGold.opacity(theme.isDark ? 0.45 : 0.36)
        )
        .apsisGlow(
            color: theme.colors.accentGold,
            isActive: theme.isDark,
            intensity: .subtle,
            pulse: false,
            cornerRadius: theme.layout.radiusCard
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.atlas.dailyIntuitionHero")
    }

    private func topEyebrowRow(stage: FeynmanStageKind, isCompact: Bool) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingXS) {
                dailyEyebrowBadge(isCompact: isCompact)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 6.0)
                stagePill(stage: stage)
                    .fixedSize(horizontal: true, vertical: false)
            }

            VStack(alignment: .leading, spacing: 6.0) {
                dailyEyebrowBadge(isCompact: isCompact)
                stagePill(stage: stage)
            }
        }
    }

    private func dailyEyebrowBadge(isCompact: Bool) -> some View {
        HStack(spacing: isCompact ? 5.0 : 6.0) {
            Image(systemName: "sun.and.horizon.fill")
                .font(.system(size: isCompact ? 10.5 : 11.5, weight: .semibold))
                .foregroundStyle(theme.colors.accentGoldReadable)

            Text("DAILY INTUITION · \(lesson.id)")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                .lineLimit(1)
        }
        .padding(.horizontal, isCompact ? 8.0 : 10.0)
        .padding(.vertical, isCompact ? 4.0 : 5.0)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.accentGold.opacity(theme.isDark ? 0.14 : 0.10))
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(theme.colors.accentGold.opacity(0.35), lineWidth: theme.layout.hairlineWidth)
        }
    }

    private func stagePill(stage: FeynmanStageKind) -> some View {
        let isMastered = stage == .mastered
        let toneColor = isMastered ? theme.colors.semanticEmeraldReadable : theme.colors.inkSecondary
        return HStack(spacing: 5.0) {
            Image(systemName: stage.systemSymbolName)
                .font(.system(size: 11.0, weight: .semibold))
            Text(stage.displayTitle)
                .apsisTextStyle(.badgeCounter, color: toneColor, clampDynamicType: true)
            Text("· \(lesson.estimatedMinutes)m")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
        }
        .foregroundStyle(toneColor)
    }

    private func feynmanHookSection(isExpanded: Bool, isCompact: Bool) -> some View {
        Button {
            if reduceMotion {
                hookExpansionOverride = !isExpanded
            } else {
                withAnimation(.easeInOut(duration: 0.2)) {
                    hookExpansionOverride = !isExpanded
                }
            }
        } label: {
            Group {
                if isExpanded {
                    HStack(alignment: .top, spacing: theme.layout.spacingSM) {
                        RoundedRectangle(cornerRadius: 2.0, style: .continuous)
                            .fill(theme.colors.accentGold)
                            .frame(width: 3.0)

                        VStack(alignment: .leading, spacing: 4.0) {
                            HStack(spacing: 6.0) {
                                Text("FEYNMAN ANALOGY HOOK")
                                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                                Spacer(minLength: 4.0)
                                Image(systemName: "chevron.up")
                                    .font(.system(size: 10.0, weight: .semibold))
                                    .foregroundStyle(theme.colors.inkMuted)
                            }

                            Text(lesson.feynmanHook)
                                .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(isCompact ? theme.layout.spacingXS : theme.layout.spacingSM)
                } else {
                    HStack(spacing: 8.0) {
                        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                            .fill(theme.colors.accentGold)
                            .frame(width: 3.0, height: 16.0)

                        Text("HOOK")
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                            .fixedSize(horizontal: true, vertical: false)

                        Text("Feynman Analogy Hook")
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary, clampDynamicType: true)
                            .fontWeight(.medium)
                            .lineLimit(1)
                            .minimumScaleFactor(0.9)

                        Spacer(minLength: 4.0)

                        Text("Read")
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                            .fixedSize(horizontal: true, vertical: false)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(theme.colors.inkMuted)
                    }
                    .padding(.horizontal, 10.0)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            }
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(theme.colors.borderHairline.opacity(0.8), lineWidth: theme.layout.hairlineWidth)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Feynman Intuition Hook")
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
        .accessibilityHint("Double tap to \(isExpanded ? "collapse" : "read") the Feynman intuition hook.")
        .accessibilityIdentifier("apsis.atlas.feynmanHookToggle")
    }

    private func equationAndStageStrip(stage: FeynmanStageKind, isCompact: Bool) -> some View {
        VStack(alignment: .leading, spacing: isCompact ? 6.0 : theme.layout.spacingXS) {
            equationPill(isCompact: isCompact)

            HStack(spacing: theme.layout.spacingXS) {
                miniStageProgressBar(currentStage: stage)
                Spacer(minLength: 4.0)
                Text("Stage \(stage.stepIndex + 1)/5")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private func equationPill(isCompact: Bool) -> some View {
        HStack(alignment: .top, spacing: 6.0) {
            Text("LAW")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.top, 2.0)

            Text(lesson.keyEquationDisplay)
                .apsisTextStyle(.equationFormula, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, isCompact ? 8.0 : 10.0)
        .padding(.vertical, isCompact ? 5.0 : 6.0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusMicro, style: .continuous)
                .fill(theme.isDark ? theme.colors.canvasVoid.opacity(0.85) : theme.colors.surfacePrimary)
        }
        .overlay {
            RoundedRectangle(cornerRadius: theme.layout.radiusMicro, style: .continuous)
                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
        }
    }

    private func miniStageProgressBar(currentStage: FeynmanStageKind) -> some View {
        HStack(spacing: 4.0) {
            ForEach(FeynmanStageKind.allCases, id: \.self) { step in
                let isCompleted = step.stepIndex < currentStage.stepIndex || currentStage == .mastered
                let isCurrent = step == currentStage && currentStage != .mastered
                Capsule(style: .continuous)
                    .fill(
                        isCompleted
                            ? theme.colors.semanticEmerald
                            : (isCurrent ? theme.colors.accentGold : theme.colors.gridReticle)
                    )
                    .frame(width: isCurrent ? 20.0 : 12.0, height: 5.0)
            }
        }
        .accessibilityLabel("Stage \(currentStage.stepIndex + 1) of 5: \(currentStage.displayTitle)")
    }

    private func actionButtonsCluster(isCompact: Bool) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: isCompact ? theme.layout.spacingXS : theme.layout.spacingSM) {
                primaryLaunchButton(isCompact: isCompact)
                secondaryWorkbenchButton(isCompact: isCompact)
            }

            VStack(spacing: theme.layout.spacingXS) {
                primaryLaunchButton(isCompact: isCompact)
                secondaryWorkbenchButton(isCompact: isCompact)
            }
        }
    }

    private func primaryLaunchButton(isCompact: Bool) -> some View {
        Button {
            onSelectLesson(lesson.id)
        } label: {
            HStack(spacing: isCompact ? 5.0 : 8.0) {
                Image(systemName: "play.fill")
                    .font(.system(size: isCompact ? 11.5 : 12.5, weight: .bold))
                Text(progressRecord?.currentStage == .mastered ? "Revisit Daily Intuition" : "Start Daily Intuition")
                    .font(.system(isCompact ? .footnote : .subheadline, design: .default, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .foregroundStyle(theme.colors.onAccentInk)
            .padding(.horizontal, isCompact ? 10.0 : 16.0)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.atlas.startDailyIntuition")
    }

    private func secondaryWorkbenchButton(isCompact: Bool) -> some View {
        let route = lesson.module.workbenchRoute
        return Button {
            onSelectWorkbench(route)
        } label: {
            HStack(spacing: isCompact ? 5.0 : 7.0) {
                Image(systemName: route.systemSymbolName)
                    .font(.system(size: isCompact ? 12.0 : 13.0, weight: .semibold))
                Text("Explore \(route.displayTitle)")
                    .font(.system(isCompact ? .footnote : .subheadline, design: .default, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .foregroundStyle(theme.colors.inkPrimary)
            .padding(.horizontal, isCompact ? 10.0 : 14.0)
            .frame(maxWidth: .infinity)
            .apsisTactileControlChrome(theme: theme, isCapsule: true)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.atlas.dailyOpenWorkbench")
    }
}

/// 【职责说明】：渲染图谱顶部的全盘掌握进度、平均清晰度、连续学习天数与到期主动回忆胶囊阵列。
/// 【设计模式】：自适应遥测摘要条（Telemetry Summary Strip）。
/// 【设计原则】：遵循单一职责原则(SRP)与 393pt 窄屏自适应网格原则。
public struct AtlasTelemetrySummaryStrip: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let summary: AtlasHeroTelemetrySummary
    private let onTapDueRecall: () -> Void

    /// 【业务意图】：构建天文台图谱顶部学习度量摘要条。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：点击到期复习徽章时跳转至复习分析台。
    public init(
        summary: AtlasHeroTelemetrySummary,
        onTapDueRecall: @escaping () -> Void
    ) {
        self.summary = summary
        self.onTapDueRecall = onTapDueRecall
    }

    /// 渲染四项核心仪表盘胶囊与紧凑环形进度指示。
    ///
    /// - 【业务意图】：用等宽数字让学习者一眼看清 36 课整体推进比例与复习压力。
    /// - 【边界条件】：393pt 屏幕下自动折行成 2x2 网格，杜绝横向裁切。
    /// - 【副作用说明】：无。
    public var body: some View {
        let isCompact = (horizontalSizeClass == .compact)
        let columnCount = horizontalSizeClass == .regular ? 4 : 2
        let gridSpacing = isCompact ? 6.0 : theme.layout.spacingXS
        let columns = Array(
            repeating: GridItem(.flexible(minimum: 110.0), spacing: gridSpacing),
            count: columnCount
        )

        LazyVGrid(columns: columns, spacing: gridSpacing) {
            TelemetryReadoutBadge(
                label: "Mastered",
                value: "\(summary.masteredCount)/\(summary.totalLessonsCount)",
                unit: summary.inProgressCount > 0 ? "+\(summary.inProgressCount) active" : nil,
                tone: summary.masteredCount > 0 ? .emerald : .gold,
                systemImage: "checkmark.seal.fill",
                layoutStyle: .stackedCard
            )

            TelemetryReadoutBadge(
                label: "Mean Clarity",
                value: summary.meanClarityScore > 0 ? String(format: "%.0f%%", summary.meanClarityScore) : "—",
                unit: summary.calibrationAccuracyPercent > 0 ? "Cal \(summary.calibrationAccuracyPercent)%" : nil,
                tone: .cyan,
                systemImage: "waveform.path.ecg",
                layoutStyle: .stackedCard
            )

            TelemetryReadoutBadge(
                label: "Study Streak",
                value: "\(summary.studyStreakDays)",
                unit: summary.studyStreakDays == 1 ? "day" : "days",
                tone: .gold,
                systemImage: "flame.fill",
                layoutStyle: .stackedCard
            )

            Button(action: onTapDueRecall) {
                TelemetryReadoutBadge(
                    label: "Due Recall",
                    value: "\(summary.dueRecallCount)",
                    unit: summary.dueRecallCount > 0 ? "review" : "clear",
                    tone: summary.dueRecallCount > 0 ? .violet : .emerald,
                    systemImage: "rectangle.stack.fill",
                    layoutStyle: .stackedCard
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.atlas.dueRecallShortcut")
        }
    }
}
