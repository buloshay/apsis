import Foundation
import SwiftUI

/// 【职责说明】：实现主动回忆卡片翻转交互台（Active Recall Card Flipper），包含物理徽章、作答前四档自信度押注（25/50/75/95%）与 FSRS 四档间隔预览评分条。
/// 【设计模式】：交互式翻卡状态展示视图（Interactive Card Session View）。
/// 【设计原则】：遵循单一职责原则(SRP)、无障碍动态减缓原则与 393pt 窄屏零裁切规范。
public struct RecallCardSessionView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let activeCard: RecallCardPresentation?
    private let dueQueueCount: Int
    private let nextUpcomingCard: RecallCardPresentation?
    private let totalDeckCount: Int
    private let isPracticeOverride: Bool
    private let isFlipped: Bool
    private let selectedConfidence: Int?
    private let isConfidenceLocked: Bool
    private let confidencePromptActive: Bool
    private let isSubmitting: Bool
    private let lastBanner: RecallLastReviewBanner?
    private let lessonLookup: (String) -> FeynmanLesson?
    private let onSelectConfidence: (Int) -> Void
    private let onFlipReveal: () -> Void
    private let onReturnToFront: () -> Void
    private let onSubmitGrade: (RecallGrade) -> Void
    private let onPracticeUpcoming: (RecallCardPresentation) -> Void
    private let onResumeDueQueue: () -> Void
    private let onUnlockFullDeck: () -> Void
    private let onOpenLesson: (String) -> Void
    private let onDismissBanner: () -> Void

    private var isCompact: Bool {
        horizontalSizeClass == .compact
    }

    /// 【业务意图】：构造主动回忆复习与自信押注翻卡交互台。
    /// 【边界条件】：所有可变状态及课程元数据检索（`lessonLookup`）均通过属性与回调注入，视图本身不直接触达持久层、门面或全局课纲单例。
    /// 【副作用说明】：触发自信度选择、翻卡揭示、评分提交或课程跳转回调。
    public init(
        activeCard: RecallCardPresentation?,
        dueQueueCount: Int,
        nextUpcomingCard: RecallCardPresentation?,
        totalDeckCount: Int,
        isPracticeOverride: Bool,
        isFlipped: Bool,
        selectedConfidence: Int?,
        isConfidenceLocked: Bool,
        confidencePromptActive: Bool,
        isSubmitting: Bool,
        lastBanner: RecallLastReviewBanner?,
        lessonLookup: @escaping (String) -> FeynmanLesson?,
        onSelectConfidence: @escaping (Int) -> Void,
        onFlipReveal: @escaping () -> Void,
        onReturnToFront: @escaping () -> Void,
        onSubmitGrade: @escaping (RecallGrade) -> Void,
        onPracticeUpcoming: @escaping (RecallCardPresentation) -> Void,
        onResumeDueQueue: @escaping () -> Void,
        onUnlockFullDeck: @escaping () -> Void,
        onOpenLesson: @escaping (String) -> Void,
        onDismissBanner: @escaping () -> Void
    ) {
        self.activeCard = activeCard
        self.dueQueueCount = dueQueueCount
        self.nextUpcomingCard = nextUpcomingCard
        self.totalDeckCount = totalDeckCount
        self.isPracticeOverride = isPracticeOverride
        self.isFlipped = isFlipped
        self.selectedConfidence = selectedConfidence
        self.isConfidenceLocked = isConfidenceLocked
        self.confidencePromptActive = confidencePromptActive
        self.isSubmitting = isSubmitting
        self.lastBanner = lastBanner
        self.lessonLookup = lessonLookup
        self.onSelectConfidence = onSelectConfidence
        self.onFlipReveal = onFlipReveal
        self.onReturnToFront = onReturnToFront
        self.onSubmitGrade = onSubmitGrade
        self.onPracticeUpcoming = onPracticeUpcoming
        self.onResumeDueQueue = onResumeDueQueue
        self.onUnlockFullDeck = onUnlockFullDeck
        self.onOpenLesson = onOpenLesson
        self.onDismissBanner = onDismissBanner
    }

    /// 渲染主动回忆任务栏、物理翻卡主体及空队列练习引导状态。
    ///
    /// - 【业务意图】：将 FSRS 调度队列直接与事前元认知自信度押注（25/50/75/95%）结合，防止学习者偷看答案后产生后见之明偏差。
    /// - 【边界条件】：当 `accessibilityReduceMotion` 为 true 时使用平滑淡入替代三维翻转动画；4 个评分按钮自适应 393pt 屏幕双列网格。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 6.0 : theme.layout.spacingXS) {
            sessionHeaderBar

            if let lastBanner {
                reviewFeedbackBanner(lastBanner)
            }

            if let card = activeCard {
                activeCardContainer(card)
            } else {
                emptyQueueStateCard
            }
        }
    }

    private var sessionHeaderBar: some View {
        let eyebrowTitle = "ACTIVE RECALL BET"
        let dueHeadline = dueQueueCount > 0 ? "\(dueQueueCount) Due for Review" : "Queue Cleared"

        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 6.0) {
                VStack(alignment: .leading, spacing: 1.0) {
                    Text(eyebrowTitle)
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                        .lineLimit(1)
                    Text(dueHeadline)
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                }
                Spacer(minLength: 4.0)
                if isPracticeOverride {
                    resumeDueButton
                        .fixedSize(horizontal: true, vertical: false)
                } else if totalDeckCount < 144 {
                    unlockDeckButton
                        .fixedSize(horizontal: true, vertical: false)
                }
            }

            VStack(alignment: .leading, spacing: 6.0) {
                Text(eyebrowTitle)
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                Text(dueHeadline)
                    .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                if isPracticeOverride {
                    resumeDueButton
                } else if totalDeckCount < 144 {
                    unlockDeckButton
                }
            }
        }
    }

    private var resumeDueButton: some View {
        Button(action: onResumeDueQueue) {
            Text("Back to Due Queue")
                .font(.system(.caption, design: .default, weight: .semibold))
                .foregroundStyle(theme.colors.accentCyanReadable)
                .padding(.horizontal, 10.0)
                .frame(minHeight: 36.0)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.colors.surfaceElevated)
                }
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(theme.colors.accentCyan.opacity(0.45), lineWidth: theme.layout.hairlineWidth)
                }
        }
        .buttonStyle(.plain)
    }

    private var unlockDeckButton: some View {
        Button(action: onUnlockFullDeck) {
            HStack(spacing: 4.0) {
                Image(systemName: "square.stack.3d.up")
                    .font(.system(size: 11.0, weight: .semibold))
                Text("Seed 144 Cards")
                    .font(.system(.caption, design: .default, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(theme.colors.accentGoldReadable)
            .padding(.horizontal, 9.0)
            .frame(minHeight: 34.0)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.accentGold.opacity(theme.isDark ? 0.14 : 0.10))
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(theme.colors.accentGold.opacity(0.40), lineWidth: theme.layout.hairlineWidth)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.recall.unlockFullDeck")
    }

    private func reviewFeedbackBanner(_ banner: RecallLastReviewBanner) -> some View {
        HStack(spacing: 8.0) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(theme.colors.semanticEmeraldReadable)
            VStack(alignment: .leading, spacing: 1.0) {
                Text("\(banner.lessonID) graded \(banner.grade.displayLabel) · Next review in \(banner.scheduledIntervalText)")
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                Text("Calibration accuracy: \(banner.calibrationAccuracyPercent)% · \(banner.dueRemainingCount) remaining due")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
            }
            Spacer(minLength: 4.0)
            Button(action: onDismissBanner) {
                Image(systemName: "xmark")
                    .font(.system(size: 11.0, weight: .bold))
                    .foregroundStyle(theme.colors.inkMuted)
                    .frame(width: 32.0, height: 32.0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss review summary")
        }
        .padding(theme.layout.spacingSM)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.colors.semanticEmerald.opacity(theme.isDark ? 0.14 : 0.10))
        }
        .overlay {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .strokeBorder(theme.colors.semanticEmerald.opacity(0.45), lineWidth: theme.layout.hairlineWidth)
        }
    }

    private func activeCardContainer(_ presentation: RecallCardPresentation) -> some View {
        let card = presentation.card
        let lesson = lessonLookup(card.lessonID)
        let isIdleBetting = !isFlipped
        let cardSpacing: CGFloat = isIdleBetting ? (isCompact ? 8.0 : 10.0) : (isCompact ? 10.0 : theme.layout.spacingMD)
        let cardPadding: CGFloat = isIdleBetting ? (isCompact ? 10.0 : 12.0) : (isCompact ? theme.layout.spacingSM : theme.layout.spacingMD)

        return VStack(alignment: .leading, spacing: cardSpacing) {
            cardPhysicsHeader(presentation: presentation, lesson: lesson)

            if isFlipped {
                flippedBackContent(presentation: presentation)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.98)))
            } else {
                frontPromptContent(presentation: presentation)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.98)))
            }
        }
        .padding(cardPadding)
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: true,
            accentBorderColor: isFlipped
                ? theme.colors.accentCyan.opacity(0.55)
                : theme.colors.accentGold.opacity(0.45)
        )
        .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.86), value: isFlipped)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.recall.activeCard")
    }

    private func cardPhysicsHeader(
        presentation: RecallCardPresentation,
        lesson: FeynmanLesson?
    ) -> some View {
        let card = presentation.card
        let rPercent = Int((presentation.retrievabilityFraction * 100.0).rounded())
        let stateLabel = RecallScheduleDisplayFormatter.memoryStateLabel(card.memoryState)
        let headerSpacing: CGFloat = !isFlipped ? (isCompact ? 4.0 : 6.0) : (isCompact ? 5.0 : 8.0)

        return VStack(alignment: .leading, spacing: headerSpacing) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6.0) {
                    physicsBadgeStrip(presentation: presentation)
                    Spacer(minLength: theme.layout.spacingXS)
                    stabilityAndRetrievabilityPills(
                        stateLabel: stateLabel,
                        stabilityDays: card.stabilityDays,
                        retrievabilityPct: rPercent
                    )
                }

                VStack(alignment: .leading, spacing: 5.0) {
                    physicsBadgeStrip(presentation: presentation)
                    stabilityAndRetrievabilityPills(
                        stateLabel: stateLabel,
                        stabilityDays: card.stabilityDays,
                        retrievabilityPct: rPercent
                    )
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 8.0) {
                Text(presentation.lessonTitle)
                    .apsisTextStyle(.controlLabel, color: theme.colors.accentCyanReadable)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 8.0)

                Button {
                    onOpenLesson(card.lessonID)
                } label: {
                    HStack(spacing: 4.0) {
                        Text("Open Lesson")
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10.5, weight: .bold))
                    }
                    .font(.system(.caption, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.accentGoldReadable)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
                .accessibilityIdentifier("apsis.recall.openCardLesson")
            }

            if let equation = lesson?.keyEquationDisplay, !equation.isEmpty {
                Text(equation)
                    .font(.system(size: 11.5, weight: .regular, design: .monospaced))
                    .foregroundStyle(theme.colors.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 8.0)
                    .padding(.vertical, !isFlipped ? 2.5 : 4.5)
                    .background {
                        RoundedRectangle(cornerRadius: theme.layout.radiusMicro, style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }
            }
        }
    }

    private func physicsBadgeStrip(presentation: RecallCardPresentation) -> some View {
        let card = presentation.card
        return HStack(spacing: 6.0) {
            Image(systemName: presentation.workbenchSystemSymbolName)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(theme.colors.accentGoldReadable)

            Text(card.lessonID)
                .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)

            Text("·")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)

            Text(card.promptKind.displayTitle.uppercased())
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                .lineLimit(1)
        }
        .padding(.horizontal, 8.0)
        .padding(.vertical, 3.5)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.accentGold.opacity(theme.isDark ? 0.14 : 0.10))
        }
    }

    private func stabilityAndRetrievabilityPills(
        stateLabel: String,
        stabilityDays: Double,
        retrievabilityPct: Int
    ) -> some View {
        HStack(spacing: 6.0) {
            Text(stateLabel)
                .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
                .padding(.horizontal, 7.0)
                .padding(.vertical, 3.0)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                }

            Text("R \(retrievabilityPct)%")
                .apsisTextStyle(.badgeCounter, color: theme.colors.clarityColor(for: Double(retrievabilityPct) / 100.0, readable: true), clampDynamicType: true)

            if stabilityDays > 0.0 {
                Text(String(format: "S %.1fd", stabilityDays))
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkMuted, clampDynamicType: true)
            }
        }
    }

    // MARK: - 卡片正面：物理提问与作答前 25/50/75/95% 自信押注

    private func frontPromptContent(
        presentation: RecallCardPresentation
    ) -> some View {
        VStack(alignment: .leading, spacing: isCompact ? 6.0 : 9.0) {
            VStack(alignment: .leading, spacing: isCompact ? 2.5 : 4.0) {
                Text("PROMPT · \(presentation.card.targetAudience.displayName.uppercased())")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text(presentation.card.frontQuestion)
                    .font(.system(size: isCompact ? 15.0 : 16.5, weight: .semibold, design: .serif))
                    .foregroundStyle(theme.colors.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(isCompact ? 7.5 : 9.5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            }

            confidenceBetSection

            Button(action: onFlipReveal) {
                HStack(spacing: 6.0) {
                    Image(systemName: selectedConfidence == nil ? "lock.fill" : "rectangle.2.swap")
                    Text(
                        selectedConfidence.map { "Lock \($0)% Bet & Reveal Answer" }
                            ?? "Select Confidence Bet to Reveal"
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                }
                .font(.system(.subheadline, design: .default, weight: .semibold))
                .foregroundStyle(selectedConfidence == nil ? theme.colors.inkSecondary : theme.colors.onAccentInk)
                .padding(.horizontal, 12.0)
                .frame(maxWidth: .infinity)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            selectedConfidence == nil
                                ? theme.colors.surfacePrimary
                                : (theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
                        )
                }
                .overlay {
                    if selectedConfidence == nil {
                        Capsule(style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.recall.revealButton")
        }
    }

    private var confidenceBetSection: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6.0), count: 4)

        return VStack(alignment: .leading, spacing: isCompact ? 5.0 : 6.0) {
            HStack(spacing: 6.0) {
                Text("CONFIDENCE BET")
                    .apsisTextStyle(.telemetryAxis, color: confidencePromptActive ? theme.colors.semanticCoralReadable : theme.colors.accentGoldReadable, clampDynamicType: true)
                    .lineLimit(1)
                Spacer(minLength: 4.0)
                if let selectedConfidence {
                    Text("\(selectedConfidence)% Locked on Flip")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.semanticEmeraldReadable, clampDynamicType: true)
                        .lineLimit(1)
                } else if confidencePromptActive {
                    Text("Pick 25%–95% first")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.semanticCoralReadable, clampDynamicType: true)
                        .lineLimit(1)
                }
            }

            LazyVGrid(columns: columns, spacing: 6.0) {
                ForEach(ConfidenceBetPreset.allCases) { preset in
                    confidenceBetButton(preset)
                }
            }
        }
        .padding(isCompact ? 8.0 : 9.0)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.isDark ? theme.colors.canvasVoid.opacity(0.65) : theme.colors.surfacePrimary.opacity(0.85))
        }
        .overlay {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .strokeBorder(
                    confidencePromptActive ? theme.colors.semanticCoral : theme.colors.borderHairline,
                    lineWidth: confidencePromptActive ? 1.5 : theme.layout.hairlineWidth
                )
        }
    }

    private func confidenceBetButton(_ preset: ConfidenceBetPreset) -> some View {
        let isSelected = selectedConfidence == preset.rawValue
        return Button {
            onSelectConfidence(preset.rawValue)
        } label: {
            VStack(spacing: 2.0) {
                Text(preset.percentLabel)
                    .font(.system(.callout, design: .monospaced).weight(.bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(preset.qualifierLabel)
                    .font(.system(size: 10.5, weight: .medium, design: .default))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary)
            .padding(.horizontal, 3.0)
            .frame(maxWidth: .infinity, minHeight: 44.0)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(
                        isSelected
                            ? (theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                            : theme.colors.surfaceElevated
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(
                        isSelected ? theme.colors.accentCyan : theme.colors.borderHairline,
                        lineWidth: theme.layout.hairlineWidth
                    )
            }
        }
        .buttonStyle(.plain)
        .disabled(isConfidenceLocked)
        .accessibilityLabel("\(preset.percentLabel) confidence, \(preset.qualifierLabel)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("apsis.recall.confidenceBet.\(preset.rawValue)")
    }

    // MARK: - 卡片背面：物理锚点揭示与 FSRS 四档评分（Again / Hard / Good / Easy）

    private func flippedBackContent(
        presentation: RecallCardPresentation
    ) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            HStack {
                Text("PHYSICAL MECHANISM ANCHOR")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticEmeraldReadable)
                Spacer()
                if let locked = selectedConfidence {
                    Text("Bet Locked: \(locked)%")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable)
                }
            }

            Text(presentation.card.backAnchorExplanation)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(theme.layout.spacingSM)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                }

            Button(action: onReturnToFront) {
                HStack(spacing: 5.0) {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("View Prompt Again")
                        .font(.system(.caption, design: .default, weight: .medium))
                }
                .foregroundStyle(theme.colors.inkSecondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 8.0) {
                Text("RATE YOUR RECALL QUALITY (FSRS v4.5)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

                let columns = [
                    GridItem(.adaptive(minimum: 138.0, maximum: 220.0), spacing: 8.0)
                ]
                LazyVGrid(columns: columns, spacing: 8.0) {
                    ForEach(RecallGrade.allCases, id: \.self) { grade in
                        fsrsGradeButton(grade: grade, presentation: presentation)
                    }
                }
            }
        }
    }

    private func fsrsGradeButton(
        grade: RecallGrade,
        presentation: RecallCardPresentation
    ) -> some View {
        let intervalLabel = presentation.previewLabelsByGrade[grade] ?? "—"
        let tone = toneForGrade(grade)
        let colors = tone.colorPair(in: theme)

        return Button {
            onSubmitGrade(grade)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text(grade.displayLabel)
                        .font(.system(.subheadline, design: .default, weight: .bold))
                        .foregroundStyle(colors.readable)
                    Text("Interval: \(intervalLabel)")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
                }
                Spacer(minLength: 4.0)
                Text(grade.keyboardShortcutHint)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.colors.inkMuted)
                    .padding(.horizontal, 6.0)
                    .padding(.vertical, 3.0)
                    .background {
                        RoundedRectangle(cornerRadius: 4.0, style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }
            }
            .padding(.horizontal, 12.0)
            .padding(.vertical, 10.0)
            .frame(maxWidth: .infinity, minHeight: 52.0)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(colors.vivid.opacity(theme.isDark ? 0.14 : 0.10))
            }
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(colors.vivid.opacity(0.45), lineWidth: theme.layout.hairlineWidth)
            }
        }
        .buttonStyle(.plain)
        .disabled(isSubmitting)
        .accessibilityLabel("Grade \(grade.displayLabel), next interval \(intervalLabel)")
        .accessibilityIdentifier("apsis.recall.gradeButton.\(grade.rawValue)")
    }

    private func toneForGrade(_ grade: RecallGrade) -> TelemetryTone {
        switch grade {
        case .again: return .coral
        case .hard: return .gold
        case .good: return .cyan
        case .easy: return .emerald
        }
    }

    private var emptyQueueStateCard: some View {
        EmptyObservatoryStateView(
            kind: .astrolabe,
            eyebrow: "FSRS MEMORY QUEUE CURRENT",
            title: "All Scheduled Recall Prompts Complete",
            message: nextUpcomingCard != nil
                ? "Your FSRS retention intervals are synchronized above 90%. Practice an upcoming prompt early or seed all 144 curriculum cards."
                : "Start a Feynman lesson or seed the full 144-card observatory deck to begin building your spaced-repetition schedule.",
            primaryActionTitle: nextUpcomingCard != nil ? "Practice Next Upcoming Card" : "Seed All 144 Recall Cards",
            secondaryActionTitle: nextUpcomingCard != nil && totalDeckCount < 144 ? "Seed All 144 Cards" : nil,
            onPrimaryAction: {
                if let nextUpcomingCard {
                    onPracticeUpcoming(nextUpcomingCard)
                } else {
                    onUnlockFullDeck()
                }
            },
            onSecondaryAction: nextUpcomingCard != nil && totalDeckCount < 144 ? onUnlockFullDeck : nil
        )
        .frame(maxWidth: .infinity)
    }
}
