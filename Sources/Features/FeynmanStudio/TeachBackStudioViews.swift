import Foundation
import SwiftUI

/// 【职责说明】：渲染费曼第 4 阶段 Teach-Back 写作与因果诊断教练台，包含听众分级分段选择器、纯净编辑器与 `InlineHighlightedProseView` 内联高亮视图、清晰度圆环仪表、分项子指标、苏格拉底反向追问卡以及答题后解锁的黄金示范词级 LCS 对比器。
/// 【设计模式】：组合展示工作台模式（Composite Teach-Back Studio）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与命令模式撤销重做集成规范。
public struct TeachBackStudioView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let lesson: FeynmanLesson
    private let draftText: String
    private let evaluatedProseBody: String
    private let isHighlightSnapshotStale: Bool
    private let highlightedSpans: [ProseHighlightSpan]
    private let diagnosticReport: ClarityDiagnosticReport?
    private let subscoreMetrics: [FeynmanSubscoreMetric]
    private let clarityDeltaPoints: Int?
    private let liveMetrics: FeynmanLiveDraftMetrics
    private let readabilityMetrics: ReadabilityMetrics
    private let selectedAudience: AudienceProfile
    @Binding private var teachBackMode: FeynmanTeachBackMode
    @Binding private var diffViewStyle: FeynmanDiffViewStyle
    private let wordDiffSegments: [WordDiffSegment]
    private let diffAnalytics: FeynmanDiffAnalytics
    private let hasSubmittedAttempt: Bool
    private let evaluationHistory: [FeynmanEvaluationAttemptEntry]
    private let canUndo: Bool
    private let canRedo: Bool
    private let canCertifyMastery: Bool
    private let masteryBlockers: [String]
    private let isBusy: Bool
    private let onUpdateDraft: (String) -> Void
    private let onSelectAudience: (AudienceProfile) -> Void
    private let onInsertScaffold: (String) -> Void
    private let onEvaluateClarity: () -> Void
    private let onUndoDraft: () -> Void
    private let onRedoDraft: () -> Void
    private let onClearDraft: () -> Void
    private let onCertifyMastery: () -> Void

    @State private var expandedProbeIDs: Set<UUID> = []

    /// 【业务意图】：构建第 4 阶段费曼复述教练工作台视图。
    /// 【边界条件】：所有文本变更均通过 `onUpdateDraft` 路由至 `CommandHistoryStack`；黄金示范仅在 `hasSubmittedAttempt == true` 时解锁。
    /// 【副作用说明】：本地状态仅管理苏格拉底追问卡的思路提示展开集。
    public init(
        lesson: FeynmanLesson,
        draftText: String,
        evaluatedProseBody: String,
        isHighlightSnapshotStale: Bool,
        highlightedSpans: [ProseHighlightSpan],
        diagnosticReport: ClarityDiagnosticReport?,
        subscoreMetrics: [FeynmanSubscoreMetric],
        clarityDeltaPoints: Int?,
        liveMetrics: FeynmanLiveDraftMetrics,
        readabilityMetrics: ReadabilityMetrics = ReadabilityMetrics(
            wordCount: 0,
            sentenceCount: 0,
            syllableCount: 0,
            averageWordsPerSentence: 0,
            averageSyllablesPerWord: 0,
            fleschReadingEase: 0,
            fleschKincaidGradeLevel: 0
        ),
        selectedAudience: AudienceProfile,
        teachBackMode: Binding<FeynmanTeachBackMode>,
        diffViewStyle: Binding<FeynmanDiffViewStyle>,
        wordDiffSegments: [WordDiffSegment],
        diffAnalytics: FeynmanDiffAnalytics,
        hasSubmittedAttempt: Bool,
        evaluationHistory: [FeynmanEvaluationAttemptEntry] = [],
        canUndo: Bool,
        canRedo: Bool,
        canCertifyMastery: Bool,
        masteryBlockers: [String],
        isBusy: Bool,
        onUpdateDraft: @escaping (String) -> Void,
        onSelectAudience: @escaping (AudienceProfile) -> Void,
        onInsertScaffold: @escaping (String) -> Void,
        onEvaluateClarity: @escaping () -> Void,
        onUndoDraft: @escaping () -> Void,
        onRedoDraft: @escaping () -> Void,
        onClearDraft: @escaping () -> Void,
        onCertifyMastery: @escaping () -> Void
    ) {
        self.lesson = lesson
        self.draftText = draftText
        self.evaluatedProseBody = evaluatedProseBody
        self.isHighlightSnapshotStale = isHighlightSnapshotStale
        self.highlightedSpans = highlightedSpans
        self.diagnosticReport = diagnosticReport
        self.subscoreMetrics = subscoreMetrics
        self.clarityDeltaPoints = clarityDeltaPoints
        self.liveMetrics = liveMetrics
        self.readabilityMetrics = readabilityMetrics
        self.selectedAudience = selectedAudience
        self._teachBackMode = teachBackMode
        self._diffViewStyle = diffViewStyle
        self.wordDiffSegments = wordDiffSegments
        self.diffAnalytics = diffAnalytics
        self.hasSubmittedAttempt = hasSubmittedAttempt
        self.evaluationHistory = evaluationHistory
        self.canUndo = canUndo
        self.canRedo = canRedo
        self.canCertifyMastery = canCertifyMastery
        self.masteryBlockers = masteryBlockers
        self.isBusy = isBusy
        self.onUpdateDraft = onUpdateDraft
        self.onSelectAudience = onSelectAudience
        self.onInsertScaffold = onInsertScaffold
        self.onEvaluateClarity = onEvaluateClarity
        self.onUndoDraft = onUndoDraft
        self.onRedoDraft = onRedoDraft
        self.onClearDraft = onClearDraft
        self.onCertifyMastery = onCertifyMastery
    }

    /// 渲染听众分级切换栏、双模式内联高亮诊断与编辑器、清晰度圆环得分带、苏格拉底反问群及词级差异示范对比器。
    ///
    /// - 【业务意图】：在单屏内把直白英文写作、行话敷衍识别、追问改进与大师范文比对串联为高频闭环。
    /// - 【边界条件】：在 393pt 窄屏上圆环与分项指标由并排自动切换为垂直流式排版，防止指标卡片挤压。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let isCompact = horizontalSizeClass == .compact
        VStack(alignment: .leading, spacing: isCompact ? 8.0 : 14.0) {
            if isCompact {
                compactTeachBackControlsDeck
            } else {
                regularTeachBackControlsCard
            }

            if isCompact && teachBackMode == .lensAndCompose {
                if let report = diagnosticReport {
                    compactClarityAndProseDossierCard(report: report)
                } else {
                    proseComposerCard
                }
            } else if !isCompact && teachBackMode == .lensAndCompose {
                if let report = diagnosticReport {
                    regularClarityAndProseDossierCard(report: report)
                }
            } else if let report = diagnosticReport {
                clarityTelemetrySummaryCard(report: report)
            }

            if evaluationHistory.count >= 2 {
                FeynmanAttemptTrajectoryCard(
                    attempts: evaluationHistory,
                    passingThresholdScore: lesson.rubric.passingThresholdScore
                )
            }

            switch teachBackMode {
            case .lensAndCompose:
                if !isCompact {
                    proseComposerCard
                    if let report = diagnosticReport, !report.socraticProbes.isEmpty {
                        SocraticProbesSectionView(
                            probes: report.socraticProbes,
                            expandedProbeIDs: $expandedProbeIDs
                        )
                    }
                }
            case .focusedDraft:
                proseComposerCard
                if let report = diagnosticReport, !report.socraticProbes.isEmpty {
                    SocraticProbesSectionView(
                        probes: report.socraticProbes,
                        expandedProbeIDs: $expandedProbeIDs
                    )
                }
            case .exemplarDiff:
                ModelExemplarWordDiffView(
                    lesson: lesson,
                    draftText: draftText,
                    wordDiffSegments: wordDiffSegments,
                    diffAnalytics: diffAnalytics,
                    isUnlocked: hasSubmittedAttempt,
                    diffViewStyle: $diffViewStyle
                )
                teachBackMasteryActionCard
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.85), value: teachBackMode)
    }

    // MARK: - 受众分级选择器卡片

    private var regularTeachBackControlsCard: some View {
        let audienceSelectionBinding = Binding<AudienceProfile>(
            get: { selectedAudience },
            set: { newAudience in
                guard !isBusy else { return }
                onSelectAudience(newAudience)
            }
        )

        let options: [PrecisionSegmentedOption<AudienceProfile>] = AudienceProfile.allCases.map { audience in
            PrecisionSegmentedOption(
                value: audience,
                title: audience.shortSegmentTitle,
                systemImage: audience.segmentSystemImage,
                accessibilityIdentifier: "apsis.feynman.audience.\(audience.rawValue)"
            )
        }

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 10.0) {
                PrecisionSegmentedControl(
                    options: options,
                    selection: audienceSelectionBinding,
                    accentTone: .cyan,
                    accessibilityTitle: "Target Explanation Audience"
                )
                .allowsHitTesting(!isBusy)

                modeSelectorBar
            }

            VStack(alignment: .leading, spacing: 6.0) {
                PrecisionSegmentedControl(
                    options: options,
                    selection: audienceSelectionBinding,
                    accentTone: .cyan,
                    accessibilityTitle: "Target Explanation Audience"
                )
                .allowsHitTesting(!isBusy)

                modeSelectorBar
            }
        }
    }

    private var compactTeachBackControlsDeck: some View {
        let compactModeOptions: [PrecisionSegmentedOption<FeynmanTeachBackMode>] = FeynmanTeachBackMode.allCases.map { mode in
            PrecisionSegmentedOption(
                value: mode,
                title: mode.compactTitle,
                systemImage: nil,
                accessibilityIdentifier: "apsis.feynman.teachBackMode.\(mode.rawValue)"
            )
        }

        return HStack(spacing: 8.0) {
            Menu {
                ForEach(AudienceProfile.allCases, id: \.self) { audience in
                    Button {
                        guard !isBusy else { return }
                        onSelectAudience(audience)
                    } label: {
                        if audience == selectedAudience {
                            Label(audience.displayName, systemImage: "checkmark")
                        } else {
                            Text(audience.displayName)
                        }
                    }
                }
            } label: {
                HStack(spacing: 5.0) {
                    Image(systemName: selectedAudience.segmentSystemImage)
                        .font(.system(size: 12.0, weight: .semibold))
                        .foregroundStyle(theme.colors.accentCyanReadable)

                    Text(selectedAudience.shortSegmentTitle)
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary, clampDynamicType: true)
                        .lineLimit(1)

                    Image(systemName: "chevron.down")
                        .font(.system(size: 9.0, weight: .bold))
                        .foregroundStyle(theme.colors.inkSecondary)
                }
                .padding(.horizontal, 12.0)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.colors.surfaceElevated)
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(theme.colors.accentCyan.opacity(0.45), lineWidth: theme.layout.hairlineWidth)
                        }
                }
                .contentShape(Rectangle())
            }
            .fixedSize(horizontal: true, vertical: false)
            .allowsHitTesting(!isBusy)
            .accessibilityLabel("Target Explanation Audience: \(selectedAudience.displayName)")
            .accessibilityIdentifier("apsis.feynman.audience.picker")

            PrecisionSegmentedControl(
                options: compactModeOptions,
                selection: $teachBackMode,
                accentTone: .gold,
                accessibilityTitle: "Teach-Back Workspace Lens"
            )
            .allowsHitTesting(!isBusy)
        }
        .frame(minHeight: theme.layout.minimumTouchTarget)
    }

    private var modeSelectorBar: some View {
        let modeOptions: [PrecisionSegmentedOption<FeynmanTeachBackMode>] = FeynmanTeachBackMode.allCases.map { mode in
            PrecisionSegmentedOption(
                value: mode,
                title: mode.title,
                systemImage: mode.systemImage,
                accessibilityIdentifier: "apsis.feynman.teachBackMode.\(mode.rawValue)"
            )
        }

        return PrecisionSegmentedControl(
            options: modeOptions,
            selection: $teachBackMode,
            accentTone: .gold,
            accessibilityTitle: "Teach-Back Workspace Lens"
        )
        .allowsHitTesting(!isBusy)
    }

    // MARK: - 清晰度仪表盘与 4 维分项得分带

    private func clarityTelemetrySummaryCard(report: ClarityDiagnosticReport) -> some View {
        let normalizedScore = report.overallClarityScore / 100.0
        let verdictTone: TelemetryTone = report.passed ? .emerald : .gold
        let verdictColors = verdictTone.colorPair(in: theme)
        let ringQualifier: String = report.passed
            ? (report.overallClarityScore >= 85.0 ? "Mastered" : "Passed")
            : "Needs Fix"

        let isCompact = horizontalSizeClass == .compact
        return VStack(alignment: .leading, spacing: isCompact ? 4.0 : 8.0) {
            if isCompact {
                HStack(alignment: .center, spacing: 10.0) {
                    ClarityRingGauge(
                        score: normalizedScore,
                        title: "",
                        deltaPoints: clarityDeltaPoints,
                        style: .compact(diameter: 54.0),
                        qualitativeLabel: ringQualifier
                    )

                    VStack(alignment: .leading, spacing: 2.0) {
                        diagnosticVerdictCompactHeader(report: report, colors: verdictColors)
                        Text(report.summaryVerdict)
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                HStack(alignment: .center, spacing: 12.0) {
                    ClarityRingGauge(
                        score: normalizedScore,
                        title: "CLARITY",
                        deltaPoints: clarityDeltaPoints,
                        style: .compact(diameter: 72.0),
                        qualitativeLabel: ringQualifier
                    )

                    VStack(alignment: .leading, spacing: 3.0) {
                        diagnosticVerdictHeader(report: report, colors: verdictColors)
                        Text(report.summaryVerdict)
                            .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if !subscoreMetrics.isEmpty {
                    Rectangle()
                        .fill(theme.colors.borderHairline.opacity(0.7))
                        .frame(height: theme.layout.hairlineWidth)

                    inlineSubscoreColumnsStrip
                }
            }
        }
        .padding(.horizontal, isCompact ? theme.layout.spacingSM : theme.layout.spacingMD)
        .padding(.vertical, isCompact ? 4.0 : 8.0)
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: false,
            accentBorderColor: report.passed ? theme.colors.semanticEmerald.opacity(0.6) : nil
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.feynman.claritySummaryCard")
    }

    private func compactClarityAndProseDossierCard(report: ClarityDiagnosticReport) -> some View {
        let normalizedScore = report.overallClarityScore / 100.0
        let verdictTone: TelemetryTone = report.passed ? .emerald : .gold
        let verdictColors = verdictTone.colorPair(in: theme)
        let ringQualifier: String = report.passed
            ? (report.overallClarityScore >= 85.0 ? "Mastered" : "Passed")
            : "Needs Fix"
        let orderedCategories = compactOrderedHighlightCategories

        return VStack(alignment: .leading, spacing: 6.0) {
            HStack(alignment: .center, spacing: 10.0) {
                ClarityRingGauge(
                    score: normalizedScore,
                    title: "",
                    deltaPoints: clarityDeltaPoints,
                    style: .compact(diameter: 50.0),
                    qualitativeLabel: ringQualifier
                )

                VStack(alignment: .leading, spacing: 2.0) {
                    diagnosticVerdictCompactHeader(report: report, colors: verdictColors)
                    Text(report.summaryVerdict)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !subscoreMetrics.isEmpty {
                Rectangle()
                    .fill(theme.colors.borderHairline.opacity(0.65))
                    .frame(height: theme.layout.hairlineWidth)

                inlineSubscoreColumnsStrip(compact: true)
            }

            Rectangle()
                .fill(theme.colors.borderHairline.opacity(0.65))
                .frame(height: theme.layout.hairlineWidth)

            if !orderedCategories.isEmpty || isHighlightSnapshotStale {
                HStack(spacing: 6.0) {
                    if !orderedCategories.isEmpty {
                        compactLegendDotRow(orderedCategories)
                    }
                    Spacer(minLength: 4.0)
                    if isHighlightSnapshotStale {
                        Text("PENDING")
                            .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    }
                }
            }

            InlineHighlightedProseView(
                prose: evaluatedProseBody,
                spans: highlightedSpans,
                emptyPlaceholder: isHighlightSnapshotStale
                    ? "Draft edited since last diagnostic. Tap Re-Evaluate to align highlighted phrases."
                    : "Write a plain-English explanation to inspect jargon traps, hand-waving phrases, and causal chains.",
                showsLegendStrip: false,
                compactLegend: true,
                embedsOwnSurface: false,
                usesHorizontalChipRail: false
            )
            .accessibilityIdentifier("apsis.feynman.inlineHighlightedProse")

            Rectangle()
                .fill(theme.colors.borderHairline.opacity(0.65))
                .frame(height: theme.layout.hairlineWidth)

            compactDossierActionStrip
        }
        .padding(.horizontal, theme.layout.spacingSM)
        .padding(.vertical, 8.0)
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: false,
            accentBorderColor: report.passed ? theme.colors.semanticEmerald.opacity(0.6) : nil
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.feynman.claritySummaryCard")
    }

    private var compactDossierActionStrip: some View {
        VStack(alignment: .leading, spacing: 5.0) {
            HStack(spacing: 8.0) {
                Button {
                    teachBackMode = .focusedDraft
                } label: {
                    HStack(spacing: 6.0) {
                        Image(systemName: "pencil.line")
                            .font(.system(size: 13.0, weight: .semibold))
                        Text("Revise Draft")
                    }
                    .font(.system(.subheadline, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.onAccentInk)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                            .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                    }
                }
                .buttonStyle(.plain)
                .allowsHitTesting(!isBusy)
                .accessibilityIdentifier("apsis.feynman.reviseDraftButton")

                Button {
                    guard !isBusy else { return }
                    onEvaluateClarity()
                } label: {
                    HStack(spacing: 6.0) {
                        Image(systemName: "waveform.and.magnifyingglass")
                            .font(.system(size: 13.0, weight: .semibold))
                        Text("Re-Evaluate")
                    }
                    .font(.system(.subheadline, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.inkPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .apsisTactileControlChrome(theme: theme)
                }
                .buttonStyle(.plain)
                .allowsHitTesting(!isBusy)
                .accessibilityAddTraits(isBusy ? [.isStaticText] : [])
                .accessibilityIdentifier("apsis.feynman.evaluateClarityButton")
            }

            if canCertifyMastery {
                certifyMasteryButton
            } else if !masteryBlockers.isEmpty {
                HStack(alignment: .top, spacing: 6.0) {
                    Image(systemName: "lock.circle")
                        .font(.system(size: 12.0, weight: .semibold))
                        .foregroundStyle(theme.colors.accentGoldReadable)
                        .padding(.top, 1.5)

                    Text(masteryBlockers.joined(separator: " · "))
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func regularClarityAndProseDossierCard(report: ClarityDiagnosticReport) -> some View {
        let normalizedScore = report.overallClarityScore / 100.0
        let verdictTone: TelemetryTone = report.passed ? .emerald : .gold
        let verdictColors = verdictTone.colorPair(in: theme)
        let ringQualifier: String = report.passed
            ? (report.overallClarityScore >= 85.0 ? "Mastered" : "Passed")
            : "Needs Fix"
        let orderedCategories = compactOrderedHighlightCategories

        return VStack(alignment: .leading, spacing: 10.0) {
            HStack(alignment: .center, spacing: 14.0) {
                ClarityRingGauge(
                    score: normalizedScore,
                    title: "CLARITY",
                    deltaPoints: clarityDeltaPoints,
                    style: .compact(diameter: 66.0),
                    qualitativeLabel: ringQualifier
                )

                VStack(alignment: .leading, spacing: 4.0) {
                    diagnosticVerdictHeader(report: report, colors: verdictColors)
                    Text(report.summaryVerdict)
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !subscoreMetrics.isEmpty {
                inlineSubscoreColumnsStrip(compact: false)
            }

            Rectangle()
                .fill(theme.colors.borderHairline.opacity(0.65))
                .frame(height: theme.layout.hairlineWidth)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    diagnosticProseTitleStrip
                    Spacer(minLength: 8.0)
                    if !orderedCategories.isEmpty {
                        compactLegendDotRow(orderedCategories)
                    }
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    diagnosticProseTitleStrip
                    if !orderedCategories.isEmpty {
                        compactLegendDotRow(orderedCategories)
                    }
                }
            }

            InlineHighlightedProseView(
                prose: evaluatedProseBody,
                spans: highlightedSpans,
                emptyPlaceholder: isHighlightSnapshotStale
                    ? "Draft edited since last diagnostic. Tap Re-Evaluate Clarity to align highlighted phrases."
                    : "Write a plain-English explanation to inspect jargon traps, hand-waving phrases, and causal chains.",
                showsLegendStrip: false,
                compactLegend: false,
                embedsOwnSurface: false,
                usesHorizontalChipRail: false
            )
            .accessibilityIdentifier("apsis.feynman.inlineHighlightedProse")
        }
        .padding(16.0)
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: false,
            accentBorderColor: report.passed ? theme.colors.semanticEmerald.opacity(0.6) : nil
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.feynman.claritySummaryCard")
    }

    private var inlineSubscoreColumnsStrip: some View {
        inlineSubscoreColumnsStrip(compact: false)
    }

    private func inlineSubscoreColumnsStrip(compact: Bool) -> some View {
        HStack(alignment: .top, spacing: compact ? 6.0 : 10.0) {
            ForEach(Array(subscoreMetrics.enumerated()), id: \.element.id) { index, metric in
                if index > 0 {
                    Rectangle()
                        .fill(theme.colors.borderHairline.opacity(0.65))
                        .frame(width: theme.layout.hairlineWidth)
                }
                SubscoreInlineColumnView(metric: metric)
            }
        }
    }

    private var compactSubscoreGridCard: some View {
        subscoreMetricsGrid
            .padding(.horizontal, theme.layout.spacingMD)
            .padding(.vertical, 8.0)
            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var subscoreMetricsGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 6.0),
                GridItem(.flexible(), spacing: 6.0)
            ],
            spacing: 6.0
        ) {
            ForEach(subscoreMetrics) { metric in
                SubscoreMetricTileView(metric: metric)
            }
        }
    }

    private func diagnosticVerdictHeader(
        report: ClarityDiagnosticReport,
        colors: (vivid: Color, readable: Color)
    ) -> some View {
        HStack(spacing: theme.layout.spacingXS) {
            Text(report.passed ? "CLARITY VERIFIED" : "DIAGNOSTIC IN PROGRESS")
                .apsisTextStyle(.telemetryAxis, color: colors.readable, clampDynamicType: true)

            Spacer()

            Text("PASS ≥ \(Int(lesson.rubric.passingThresholdScore.rounded()))% · \(report.audience.shortSegmentTitle.uppercased())")
                .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
                .lineLimit(1)
        }
    }

    private func diagnosticVerdictCompactHeader(
        report: ClarityDiagnosticReport,
        colors: (vivid: Color, readable: Color)
    ) -> some View {
        HStack(spacing: 6.0) {
            Text(report.passed ? "CLARITY VERIFIED" : "DIAGNOSTIC IN PROGRESS")
                .apsisTextStyle(.telemetryAxis, color: colors.readable, clampDynamicType: true)
                .lineLimit(1)
                .minimumScaleFactor(0.84)

            Spacer(minLength: 4.0)

            Text("PASS ≥ \(Int(lesson.rubric.passingThresholdScore.rounded()))%")
                .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                .lineLimit(1)
        }
    }

    // MARK: - 内联高亮诊断透镜视图

    private var inlineHighlightLensCard: some View {
        let isCompact = horizontalSizeClass == .compact
        let orderedCategories = compactOrderedHighlightCategories

        return VStack(alignment: .leading, spacing: 8.0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    diagnosticProseTitleStrip
                    Spacer(minLength: 8.0)
                    if !orderedCategories.isEmpty {
                        compactLegendDotRow(orderedCategories)
                    }
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    diagnosticProseTitleStrip
                    if !orderedCategories.isEmpty {
                        compactLegendDotRow(orderedCategories)
                    }
                }
            }

            Rectangle()
                .fill(theme.colors.borderHairline.opacity(0.65))
                .frame(height: theme.layout.hairlineWidth)

            InlineHighlightedProseView(
                prose: evaluatedProseBody,
                spans: highlightedSpans,
                emptyPlaceholder: isHighlightSnapshotStale
                    ? "Draft edited since last diagnostic. Tap Re-Evaluate Clarity to align highlighted phrases."
                    : "Write a plain-English explanation to inspect jargon traps, hand-waving phrases, and causal chains.",
                showsLegendStrip: false,
                compactLegend: isCompact,
                embedsOwnSurface: false,
                usesHorizontalChipRail: false
            )
            .accessibilityIdentifier("apsis.feynman.inlineHighlightedProse")
        }
        .padding(.horizontal, isCompact ? theme.layout.spacingSM : theme.layout.spacingMD)
        .padding(.vertical, isCompact ? 6.0 : 10.0)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var diagnosticProseTitleStrip: some View {
        HStack(spacing: theme.layout.spacingXS) {
            Image(systemName: "highlighter")
                .font(.system(size: 13.0, weight: .semibold))
                .foregroundStyle(theme.colors.semanticVioletReadable)

            Text("DIAGNOSTIC PROSE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticVioletReadable, clampDynamicType: true)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            if isHighlightSnapshotStale {
                Text("PENDING")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            }
        }
    }

    private var compactOrderedHighlightCategories: [ProseHighlightCategory] {
        var seen = Set<ProseHighlightCategory>()
        var result: [ProseHighlightCategory] = []
        for span in highlightedSpans where !seen.contains(span.category) {
            seen.insert(span.category)
            result.append(span.category)
        }
        return result
    }

    private func compactLegendDotRow(_ categories: [ProseHighlightCategory]) -> some View {
        HStack(spacing: 8.0) {
            ForEach(categories, id: \.self) { category in
                HStack(spacing: 4.0) {
                    Circle()
                        .fill(category.readableAccentColor(in: theme))
                        .frame(width: 6.0, height: 6.0)

                    Text(category.compactLegendTitle)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    // MARK: - 纯净费曼写作编辑器与撤销工具条

    private var proseComposerCard: some View {
        let isCompact = horizontalSizeClass == .compact
        let draftBinding = Binding<String>(
            get: { draftText },
            set: { onUpdateDraft($0) }
        )

        return VStack(alignment: .leading, spacing: isCompact ? 6.0 : 8.0) {
            HStack(spacing: theme.layout.spacingXS) {
                Text("TEACH-BACK EDITOR")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4.0)

                DraftUndoRedoToolbar(
                    canUndo: canUndo && !isBusy,
                    canRedo: canRedo && !isBusy,
                    canClear: !draftText.isEmpty && !isBusy,
                    onUndo: onUndoDraft,
                    onRedo: onRedoDraft,
                    onClear: onClearDraft
                )
            }

            ZStack(alignment: .topLeading) {
                if draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("Explain '\(lesson.title)' as if speaking across a table to a \(selectedAudience.displayName.lowercased()). Avoid dropping bare terms without unpacking what physically pushes, bends, or trades energy...")
                        .apsisTextStyle(.bodyProse, color: theme.colors.inkMuted)
                        .padding(.horizontal, 12.0)
                        .padding(.vertical, 12.0)
                        .allowsHitTesting(false)
                }

                TextEditor(text: draftBinding)
                    .font(isCompact ? .system(.subheadline, design: .default) : theme.typography.bodyProse)
                    .lineSpacing(isCompact ? 3.0 : 3.5)
                    .foregroundStyle(theme.colors.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.visible)
                    .allowsHitTesting(!isBusy)
                    .frame(
                        minHeight: isCompact ? 110.0 : 156.0,
                        maxHeight: teachBackMode == .focusedDraft ? 240.0 : (isCompact ? 160.0 : 186.0)
                    )
                    .padding(isCompact ? 6.0 : 8.0)
                    .accessibilityLabel("Feynman Teach-Back Explanation Editor")
                    .accessibilityIdentifier("apsis.feynman.teachBackEditor")
            }
            .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

            causalScaffoldBar
            draftMetricsFooter
            embeddedPrimaryActionStrip

            if teachBackMode == .focusedDraft {
                FeynmanCircularGuardAndVerbBankCard(
                    lesson: lesson,
                    onInsertVerbPhrase: onInsertScaffold
                )
                .allowsHitTesting(!isBusy)

                FeynmanReadabilitySpectrumView(
                    readabilityMetrics: readabilityMetrics,
                    selectedAudience: selectedAudience
                )
            }
        }
        .padding(isCompact ? theme.layout.spacingSM : 13.0)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    @ViewBuilder
    private var embeddedPrimaryActionStrip: some View {
        VStack(alignment: .leading, spacing: 6.0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    evaluateClarityButton
                    if canCertifyMastery {
                        certifyMasteryButton
                    }
                }
                VStack(spacing: theme.layout.spacingXS) {
                    evaluateClarityButton
                    if canCertifyMastery {
                        certifyMasteryButton
                    }
                }
            }

            if !canCertifyMastery && !masteryBlockers.isEmpty {
                HStack(alignment: .top, spacing: 6.0) {
                    Image(systemName: "lock.circle")
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(theme.colors.accentGoldReadable)
                        .padding(.top, 1.0)

                    Text(masteryBlockers.joined(separator: " · "))
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                }
            }
        }
    }

    private var causalScaffoldBar: some View {
        let scaffolds = ["because", "therefore", "so", "when"]
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6.0) {
                Text("BRIDGES:")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)

                ForEach(scaffolds, id: \.self) { phrase in
                    Button {
                        guard !isBusy else { return }
                        onInsertScaffold(phrase + " ")
                    } label: {
                        Text("+ \(phrase)")
                            .font(.system(.caption, design: .default, weight: .medium))
                            .foregroundStyle(theme.colors.accentCyanReadable)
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
                    .allowsHitTesting(!isBusy)
                }
            }
        }
    }

    private var draftMetricsFooter: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingSM) {
                metricWordCountPill
                metricSentenceCountPill
                Spacer()
                metricSpokenTimePill
            }

            VStack(alignment: .leading, spacing: 4.0) {
                HStack(spacing: theme.layout.spacingXS) {
                    metricWordCountPill
                    metricSentenceCountPill
                }
                metricSpokenTimePill
            }
        }
    }

    private var metricWordCountPill: some View {
        let wordColor = liveMetrics.meetsMinimumLength ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable
        return Text("\(liveMetrics.wordCount) / \(liveMetrics.targetMinWords)–\(liveMetrics.targetMaxWords) words")
            .apsisTextStyle(.badgeCounter, color: wordColor, clampDynamicType: true)
    }

    private var metricSentenceCountPill: some View {
        Text("\(liveMetrics.sentenceCount) sentences")
            .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
    }

    private var metricSpokenTimePill: some View {
        Text("~\(liveMetrics.estimatedSpokenSeconds)s aloud")
            .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
    }

    // MARK: - 评测与晋升操作区

    private var teachBackMasteryActionCard: some View {
        embeddedPrimaryActionStrip
            .padding(theme.layout.spacingMD)
            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var evaluateClarityButton: some View {
        Button {
            guard !isBusy else { return }
            onEvaluateClarity()
        } label: {
            HStack(spacing: 7.0) {
                Image(systemName: "waveform.and.magnifyingglass")
                Text(hasSubmittedAttempt ? "Re-Evaluate Clarity" : "Run Clarity Diagnostic")
            }
            .font(.system(.subheadline, design: .default, weight: .semibold))
            .foregroundStyle(theme.colors.onAccentInk)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!isBusy)
        .accessibilityAddTraits(isBusy ? [.isStaticText] : [])
        .accessibilityIdentifier("apsis.feynman.evaluateClarityButton")
    }

    private var certifyMasteryButton: some View {
        Button {
            guard !isBusy else { return }
            onCertifyMastery()
        } label: {
            HStack(spacing: 7.0) {
                Image(systemName: "checkmark.seal.fill")
                Text("Certify Mastery")
            }
            .font(.system(.subheadline, design: .default, weight: .bold))
            .foregroundStyle(theme.colors.onAccentInk)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget + 2.0)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(theme.isDark ? theme.colors.semanticEmerald : theme.colors.semanticEmeraldReadable)
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!isBusy)
        .accessibilityAddTraits(isBusy ? [.isStaticText] : [])
        .apsisGlow(
            color: theme.colors.semanticEmerald,
            isActive: true,
            intensity: .subtle,
            cornerRadius: theme.layout.radiusControl
        )
        .accessibilityIdentifier("apsis.feynman.certifyMasteryButton")
    }
}

/// 【职责说明】：渲染无嵌套边框的扁平横向清晰度分项指标列，用于在 iPad 与紧凑摘要卡内并排展示四维得分。
/// 【设计模式】：展示叶子组件模式（Flat Inline Subscore Column）。
/// 【设计原则】：遵循单一职责原则(SRP)与去嵌套高信息密度版面原则。
public struct SubscoreInlineColumnView: View {
    @Environment(\.apsisTheme) private var theme

    private let metric: FeynmanSubscoreMetric

    /// 【业务意图】：构建扁平列式清晰度子指标读数栏。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无副作用。
    public init(metric: FeynmanSubscoreMetric) {
        self.metric = metric
    }

    /// 渲染无外框的四维得分列：等宽指标头、大号百分比、归一化色条与单行依据说明。
    ///
    /// - 【业务意图】：彻底消除卡片内嵌套小卡片的边框叠加噪点，并释放首屏垂直空间。
    /// - 【边界条件】：严格应用 `clampDynamicType` 与缩字缩放防止大字体越界。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let colors = metric.tone.colorPair(in: theme)

        VStack(alignment: .leading, spacing: 2.0) {
            HStack(spacing: 4.0) {
                Image(systemName: metric.systemImage)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(colors.readable)

                Text(metric.title.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
            }

            Text(metric.displayValue)
                .apsisTextStyle(.telemetryValue, color: colors.readable, clampDynamicType: true)
                .lineLimit(1)
                .minimumScaleFactor(0.65)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(theme.colors.gridReticle.opacity(0.65))
                    Capsule(style: .continuous)
                        .fill(colors.vivid)
                        .frame(width: max(4.0, geo.size.width * metric.normalizedFraction))
                }
            }
            .frame(height: 3.5)

            Text(metric.detailCaption)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                .lineLimit(1)
                .minimumScaleFactor(0.60)
                .padding(.trailing, 2.0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 【职责说明】：渲染单个清晰度分项指标卡片（因果完整度、受众适配、术语纪律、非循环性），附带等宽数值与进度指示条。
/// 【设计模式】：展示叶子组件模式（Subscore Tile Component）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯展示无状态设计。
public struct SubscoreMetricTileView: View {
    @Environment(\.apsisTheme) private var theme

    private let metric: FeynmanSubscoreMetric

    /// 【业务意图】：构建清晰度子项遥测砖块视图。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无副作用。
    public init(metric: FeynmanSubscoreMetric) {
        self.metric = metric
    }

    /// 渲染指标标题、图标、数值以及背景进度槽。
    ///
    /// - 【业务意图】：在有限卡片宽度内提供可扫视的分维度诊断依据。
    /// - 【边界条件】：启用 `.clampDynamicType` 防止大字体下折行溢出。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let colors = metric.tone.colorPair(in: theme)

        VStack(alignment: .leading, spacing: 2.5) {
            HStack(spacing: 5.0) {
                Image(systemName: metric.systemImage)
                    .font(.system(size: 11.0, weight: .semibold))
                    .foregroundStyle(colors.readable)

                Text(metric.title.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Text(metric.displayValue)
                .apsisTextStyle(.telemetryValue, color: colors.readable, clampDynamicType: true)
                .lineLimit(1)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(theme.colors.gridReticle.opacity(0.65))
                    Capsule(style: .continuous)
                        .fill(colors.vivid)
                        .frame(width: max(4.0, geo.size.width * metric.normalizedFraction))
                }
            }
            .frame(height: 5.0)

            Text(metric.detailCaption)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 6.0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
    }
}

/// 【职责说明】：渲染动态生成的苏格拉底式反向追问卡片集合，针对缺失物理机理、循环定义或未界定行话提供可折叠启发线索。
/// 【设计模式】：展示列表组件模式（Socratic Probe Deck）。
/// 【设计原则】：遵循单一职责原则(SRP)与启发式引导教育设计原则。
public struct SocraticProbesSectionView: View {
    @Environment(\.apsisTheme) private var theme

    private let probes: [SocraticProbePrompt]
    @Binding private var expandedProbeIDs: Set<UUID>

    /// 【业务意图】：构建苏格拉底反向追问卡片组。
    /// 【边界条件】：空追问列表不渲染占位框架。
    /// 【副作用说明】：点击思路按钮会更新绑定的展开 ID 集合。
    public init(
        probes: [SocraticProbePrompt],
        expandedProbeIDs: Binding<Set<UUID>>
    ) {
        self.probes = probes
        self._expandedProbeIDs = expandedProbeIDs
    }

    /// 渲染追问卡片列表，按缺陷分类采用对应语义色调与提示开关。
    ///
    /// - 【业务意图】：替代呆板扣分提示，直接向学习者抛出直击逻辑断点的问题。
    /// - 【边界条件】：所有卡片按键均满足无障碍易触达要求。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("SOCRATIC FOLLOW-UP PROBES")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticVioletReadable)
                Spacer()
                Text("\(probes.count) ACTIVE")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
            }

            VStack(spacing: theme.layout.spacingXS) {
                ForEach(probes) { probe in
                    probeCard(probe)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityIdentifier("apsis.feynman.socraticProbesSection")
    }

    private func probeCard(_ probe: SocraticProbePrompt) -> some View {
        let colors = FeynmanProseHighlightMapper.telemetryTone(for: probe.triggerFlagKind).colorPair(in: theme)
        let isHintExpanded = expandedProbeIDs.contains(probe.id)

        return VStack(alignment: .leading, spacing: 6.0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    Text(probe.triggerFlagKind.displayTitle.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: colors.readable, clampDynamicType: true)
                        .fixedSize(horizontal: true, vertical: false)

                    Spacer(minLength: theme.layout.spacingXS)

                    probeTargetConceptBadge(probe.targetConcept)
                        .fixedSize(horizontal: true, vertical: false)
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    Text(probe.triggerFlagKind.displayTitle.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: colors.readable, clampDynamicType: true)
                        .fixedSize(horizontal: false, vertical: true)

                    probeTargetConceptBadge(probe.targetConcept)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Text(probe.question)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)

            Button {
                if isHintExpanded {
                    expandedProbeIDs.remove(probe.id)
                } else {
                    expandedProbeIDs.insert(probe.id)
                }
            } label: {
                HStack(spacing: 5.0) {
                    Image(systemName: isHintExpanded ? "chevron.down.circle.fill" : "lightbulb.max")
                        .font(.system(size: 12.0, weight: .semibold))
                    Text(isHintExpanded ? probe.hint : "Show Socratic Hint")
                        .font(.system(.caption, design: .default, weight: isHintExpanded ? .regular : .semibold))
                        .multilineTextAlignment(.leading)
                }
                .foregroundStyle(isHintExpanded ? theme.colors.inkSecondary : colors.readable)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(
            tone: .recessed,
            cornerRadius: theme.layout.radiusControl,
            showCornerTicks: false,
            accentBorderColor: colors.vivid.opacity(0.45)
        )
    }

    private func probeTargetConceptBadge(_ concept: String) -> some View {
        Text(concept)
            .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 8.0)
            .padding(.vertical, 3.0)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            }
    }
}

/// 【职责说明】：渲染草稿编辑器的 Undo / Redo / Reset 紧凑仪器控制条，直接对接 `CommandHistoryStack`。
/// 【设计模式】：命令控制条组件（Command Control Strip）。
/// 【设计原则】：遵循单一职责原则(SRP)与最小 44pt 触控热区规范。
public struct DraftUndoRedoToolbar: View {
    @Environment(\.apsisTheme) private var theme

    private let canUndo: Bool
    private let canRedo: Bool
    private let canClear: Bool
    private let onUndo: () -> Void
    private let onRedo: () -> Void
    private let onClear: () -> Void

    /// 【业务意图】：构造草稿撤销重做与清空按钮条。
    /// 【边界条件】：不可用动作自动半透明禁用。
    /// 【副作用说明】：触发外部命令栈与草稿重置回调。
    public init(
        canUndo: Bool,
        canRedo: Bool,
        canClear: Bool,
        onUndo: @escaping () -> Void,
        onRedo: @escaping () -> Void,
        onClear: @escaping () -> Void
    ) {
        self.canUndo = canUndo
        self.canRedo = canRedo
        self.canClear = canClear
        self.onUndo = onUndo
        self.onRedo = onRedo
        self.onClear = onClear
    }

    /// 渲染具备高辨识度边界与无障碍标签的 Undo / Redo / Clear 按钮群。
    ///
    /// - 【业务意图】：让学习者大胆重构段落并支持随时撤回比较。
    /// - 【边界条件】：按钮尺寸严格不小于 `44pt×44pt`。
    /// - 【副作用说明】：无。
    public var body: some View {
        HStack(spacing: 4.0) {
            iconActionButton(
                symbol: "arrow.uturn.backward",
                label: "Undo draft edit",
                identifier: "apsis.feynman.undoDraft",
                enabled: canUndo,
                action: onUndo
            )
            iconActionButton(
                symbol: "arrow.uturn.forward",
                label: "Redo draft edit",
                identifier: "apsis.feynman.redoDraft",
                enabled: canRedo,
                action: onRedo
            )
            iconActionButton(
                symbol: "trash",
                label: "Clear draft text",
                identifier: "apsis.feynman.clearDraft",
                enabled: canClear,
                action: onClear
            )
        }
    }

    @ViewBuilder
    private func iconActionButton(
        symbol: String,
        label: String,
        identifier: String,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let chrome = Image(systemName: symbol)
            .font(.system(size: 13.0, weight: .semibold))
            .foregroundStyle(enabled ? theme.colors.inkPrimary : theme.colors.inkSecondary)
            .frame(
                width: theme.layout.minimumTouchTarget,
                height: theme.layout.minimumTouchTarget
            )
            .background {
                RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                    .strokeBorder(
                        theme.colors.borderHairline,
                        style: enabled
                            ? StrokeStyle(lineWidth: theme.layout.hairlineWidth)
                            : StrokeStyle(lineWidth: theme.layout.hairlineWidth, dash: [3.0, 2.5])
                    )
            }
            .contentShape(Rectangle())

        if enabled {
            Button(action: action) {
                chrome
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
            .accessibilityIdentifier(identifier)
        } else {
            chrome
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label)
                .accessibilityHint("Unavailable")
                .accessibilityIdentifier(identifier)
        }
    }
}

/// 【职责说明】：渲染“提交尝试后方才解锁”的黄金示范词级 LCS 差异对比查看器，以翡翠绿标记示范增益词、以珊瑚红删除线标记冗余或误区词。
/// 【设计模式】：门控对比展示视图（Gate-Protected Diff Viewer）。
/// 【设计原则】：遵循单一职责原则(SRP)与先独立产出再对照修正的费曼教学原则。
public struct ModelExemplarWordDiffView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let lesson: FeynmanLesson
    private let draftText: String
    private let wordDiffSegments: [WordDiffSegment]
    private let diffAnalytics: FeynmanDiffAnalytics
    private let isUnlocked: Bool
    @Binding private var diffViewStyle: FeynmanDiffViewStyle

    /// 【业务意图】：构建黄金示范词级差异对照视图。
    /// 【边界条件】：在 `isUnlocked == false` 时仅展示明确解锁条件提示，严禁泄露 `modelMasterAnswer`。
    /// 【副作用说明】：视图内切换合并对比与并排对比样式。
    public init(
        lesson: FeynmanLesson,
        draftText: String,
        wordDiffSegments: [WordDiffSegment],
        diffAnalytics: FeynmanDiffAnalytics,
        isUnlocked: Bool,
        diffViewStyle: Binding<FeynmanDiffViewStyle>
    ) {
        self.lesson = lesson
        self.draftText = draftText
        self.wordDiffSegments = wordDiffSegments
        self.diffAnalytics = diffAnalytics
        self.isUnlocked = isUnlocked
        self._diffViewStyle = diffViewStyle
    }

    /// 根据是否已提交初次评测渲染锁定门牌或完整词级着色差分对照视图。
    ///
    /// - 【业务意图】：通过真实 LCS 差分直观展现“大白话示范为何比自己的草稿更清晰”。
    /// - 【边界条件】：所有插入/删除文本片段采用 `AttributedString` 精确上色并支持长文本复制。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        if !isUnlocked {
            lockedExemplarCard
        } else {
            unlockedDiffCard
        }
    }

    private var lockedExemplarCard: some View {
        VStack(spacing: theme.layout.spacingSM) {
            Image(systemName: "lock.doc.fill")
                .font(.system(size: 32.0))
                .foregroundStyle(theme.colors.accentGoldReadable)

            Text("Model Exemplar Locked Until First Attempt")
                .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)
                .multilineTextAlignment(.center)

            Text("Write your own explanation first and tap 'Run Clarity Diagnostic'. Once your attempt is evaluated, the side-by-side word diff against the Model Master Answer unlocks immediately.")
                .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(theme.layout.spacingLG)
        .frame(maxWidth: .infinity)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityIdentifier("apsis.feynman.wordDiffLocked")
    }

    private var unlockedDiffCard: some View {
        let styleOptions = FeynmanDiffViewStyle.allCases.map { style in
            PrecisionSegmentedOption(
                value: style,
                title: style.title,
                accessibilityIdentifier: "apsis.feynman.diffStyle.\(style.rawValue)"
            )
        }

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            HStack {
                Text("MODEL EXEMPLAR WORD-DIFF")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticEmeraldReadable)
                Spacer()
                Text("\(diffAnalytics.overlapPercent)% SHARED VOCAB")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
            }

            if horizontalSizeClass == .regular {
                HStack(spacing: theme.layout.spacingXS) {
                    TelemetryReadoutBadge(label: "Matched", value: "\(diffAnalytics.unchangedWordCount)", unit: "words", tone: .neutral)
                    TelemetryReadoutBadge(label: "Model Adds", value: "+\(diffAnalytics.insertedWordCount)", unit: "words", tone: .emerald)
                    TelemetryReadoutBadge(label: "Draft Cuts", value: "-\(diffAnalytics.removedWordCount)", unit: "words", tone: .coral)
                }
            } else {
                VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                    TelemetryReadoutBadge(label: "Matched", value: "\(diffAnalytics.unchangedWordCount)", unit: "words", tone: .neutral)
                    HStack(spacing: theme.layout.spacingXS) {
                        TelemetryReadoutBadge(label: "Model Adds", value: "+\(diffAnalytics.insertedWordCount)", tone: .emerald)
                        TelemetryReadoutBadge(label: "Draft Cuts", value: "-\(diffAnalytics.removedWordCount)", tone: .coral)
                    }
                }
            }

            PrecisionSegmentedControl(
                options: styleOptions,
                selection: $diffViewStyle,
                accentTone: .emerald,
                accessibilityTitle: "Diff Display Mode"
            )

            if diffViewStyle == .inlineMerged {
                inlineDiffSurface
            } else {
                sideBySideComparisonSurface
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityIdentifier("apsis.feynman.wordDiffUnlocked")
    }

    private var inlineDiffSurface: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(spacing: theme.layout.spacingMD) {
                diffLegendItem(color: theme.colors.semanticEmeraldReadable, label: "Inserted in Model")
                diffLegendItem(color: theme.colors.semanticCoralReadable, label: "Removed from Draft")
            }

            Text(buildAttributedDiff())
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(theme.layout.spacingMD)
                .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
        }
    }

    private func diffLegendItem(color: Color, label: String) -> some View {
        HStack(spacing: 5.0) {
            Circle()
                .fill(color)
                .frame(width: 7.0, height: 7.0)
            Text(label)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
        }
    }

    private var sideBySideComparisonSurface: some View {
        FeynmanAdaptivePairStack(horizontalAlignment: .top, spacing: theme.layout.spacingSM) {
            comparisonTextBox(
                eyebrow: "YOUR DRAFT",
                bodyText: draftText.isEmpty ? "No draft submitted yet." : draftText,
                tone: .neutral
            )
        } trailing: {
            comparisonTextBox(
                eyebrow: "MODEL MASTER ANSWER (\(lesson.defaultAudience.displayName.uppercased()))",
                bodyText: lesson.rubric.modelMasterAnswer,
                tone: .emerald
            )
        }
    }

    private func comparisonTextBox(eyebrow: String, bodyText: String, tone: TelemetryTone) -> some View {
        let colors = tone.colorPair(in: theme)
        return VStack(alignment: .leading, spacing: 6.0) {
            Text(eyebrow)
                .apsisTextStyle(.telemetryAxis, color: colors.readable, clampDynamicType: true)

            Text(bodyText)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                .textSelection(.enabled)
        }
        .padding(theme.layout.spacingSM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .apsisInstrumentBezel(
            tone: .recessed,
            cornerRadius: theme.layout.radiusControl,
            showCornerTicks: false,
            accentBorderColor: tone == .emerald ? colors.vivid.opacity(0.45) : nil
        )
    }

    private func buildAttributedDiff() -> AttributedString {
        var combined = AttributedString()
        for (idx, segment) in wordDiffSegments.enumerated() {
            var token = AttributedString(segment.text)
            switch segment.operation {
            case .unchanged:
                token.foregroundColor = theme.colors.inkPrimary
            case .inserted:
                token.foregroundColor = theme.colors.semanticEmeraldReadable
                token.backgroundColor = theme.colors.semanticEmerald.opacity(theme.isDark ? 0.22 : 0.14)
            case .removed:
                token.foregroundColor = theme.colors.semanticCoralReadable
                token.backgroundColor = theme.colors.semanticCoral.opacity(theme.isDark ? 0.20 : 0.12)
                token.strikethroughStyle = .single
            }
            combined.append(token)
            if idx < wordDiffSegments.count - 1 {
                combined.append(AttributedString(" "))
            }
        }
        return combined
    }
}

/// 【职责说明】：渲染费曼第 5 阶段掌握认证纪念徽章卡（`MasterySealCardView`），整合天文星盘认证矢量印章、历史科学突破注记、FSRS 主动回忆排期预览与进阶操作入口。
/// 【设计模式】：展示纪念认证视图模式（Certification Seal View）。
/// 【设计原则】：遵循单一职责原则(SRP)与高仪式感双主题美学原则。
public struct MasterySealCardView: View {
    @Environment(\.apsisTheme) private var theme

    private let lesson: FeynmanLesson
    private let studyExtension: LessonStudyExtension?
    private let progressRecord: LessonProgressRecord?
    private let onOpenWorkbench: (ObservatorySectionRoute, String) -> Void
    private let onRevisitTeachBack: () -> Void
    private let onNextLesson: () -> Void
    private let onResetLesson: () -> Void

    /// 【业务意图】：构建第 5 阶段掌控认证勋章主卡片。
    /// 【边界条件】：安全处理可选历史记录与科学史注记，无日期计算直接依赖视图中 `Date()`。
    /// 【副作用说明】：动作通过闭包交由视图模型或宿主导航处理。
    public init(
        lesson: FeynmanLesson,
        studyExtension: LessonStudyExtension?,
        progressRecord: LessonProgressRecord?,
        onOpenWorkbench: @escaping (ObservatorySectionRoute, String) -> Void,
        onRevisitTeachBack: @escaping () -> Void,
        onNextLesson: @escaping () -> Void,
        onResetLesson: @escaping () -> Void
    ) {
        self.lesson = lesson
        self.studyExtension = studyExtension
        self.progressRecord = progressRecord
        self.onOpenWorkbench = onOpenWorkbench
        self.onRevisitTeachBack = onRevisitTeachBack
        self.onNextLesson = onNextLesson
        self.onResetLesson = onResetLesson
    }

    /// 渲染星盘矢量勋章、最高清晰度圆环、直觉校准回溯、主动回忆卡排期以及跨级挑战入口。
    ///
    /// - 【业务意图】：给完成 5 阶段高强度费曼闭环的学习者以庄重学术成就反馈并顺畅承接下一课或更严格受众练习。
    /// - 【边界条件】：适配 iPad 与 iPhone 393pt 竖屏零裁切排布。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let bestScore = progressRecord?.bestClarityScore ?? 100.0
        let audienceName = progressRecord?.latestAudience.displayName ?? lesson.defaultAudience.displayName
        let predictionCorrect = progressRecord?.predictionWasCorrect ?? true
        let confidence = progressRecord?.predictionConfidencePercent ?? 75

        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            VStack(spacing: theme.layout.spacingMD) {
                HStack {
                    Text("STAGE 5 · FEYNMAN MASTERY SEAL")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticEmeraldReadable)
                    Spacer()
                    Text(lesson.id)
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: theme.layout.spacingLG) {
                        MasteryAstrolabeSealCanvas(lessonID: lesson.id)
                            .frame(width: 148.0, height: 148.0)

                        ClarityRingGauge(
                            score: bestScore / 100.0,
                            title: "PEAK CLARITY",
                            style: .hero
                        )
                    }

                    VStack(spacing: theme.layout.spacingMD) {
                        MasteryAstrolabeSealCanvas(lessonID: lesson.id)
                            .frame(width: 132.0, height: 132.0)

                        ClarityRingGauge(
                            score: bestScore / 100.0,
                            title: "PEAK CLARITY",
                            style: .standard
                        )
                    }
                }

                VStack(spacing: 4.0) {
                    Text("Concept Mastered: \(lesson.title)")
                        .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)
                        .multilineTextAlignment(.center)

                    Text("Verified in clear \(audienceName) prose with live physics & fault isolation.")
                        .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                        .multilineTextAlignment(.center)
                }

                FeynmanAdaptivePairStack(spacing: theme.layout.spacingXS) {
                    TelemetryReadoutBadge(
                        label: "Audience",
                        value: audienceName,
                        tone: .emerald,
                        systemImage: "person.2.fill"
                    )
                } trailing: {
                    TelemetryReadoutBadge(
                        label: "Intuition Bet",
                        value: "\(confidence)% · \(predictionCorrect ? "Hit" : "Surprised")",
                        tone: predictionCorrect ? .gold : .cyan,
                        systemImage: "scope"
                    )
                }
            }
            .padding(theme.layout.spacingLG)
            .frame(maxWidth: .infinity)
            .apsisInstrumentBezel(
                tone: .overlay,
                showCornerTicks: true,
                accentBorderColor: theme.colors.semanticEmerald.opacity(0.65)
            )
            .apsisGlow(
                color: theme.colors.semanticEmerald,
                isActive: true,
                intensity: .verified,
                cornerRadius: theme.layout.radiusCard
            )

            if let studyExtension {
                historicalBreakthroughCard(studyExtension)
                spacedRecallPreviewCard(studyExtension.recallSeeds)
            }

            masteryActionStrip
        }
        .accessibilityIdentifier("apsis.feynman.masterySealCard")
    }

    private func historicalBreakthroughCard(_ ext: LessonStudyExtension) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(spacing: 6.0) {
                Image(systemName: "book.closed.fill")
                    .foregroundStyle(theme.colors.accentGoldReadable)
                Text("HISTORICAL OBSERVATORY NOTE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
            }

            Text(ext.historicalBreakthroughNote)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)

            Text("Field Tip: \(ext.observatoryFieldTip)")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .padding(.top, 2.0)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func spacedRecallPreviewCard(_ seeds: [RecallCardSeed]) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("FSRS SPACED RECALL PROMPTS")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable)
                Spacer()
                Text("\(seeds.count) CARDS")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
            }

            ForEach(seeds, id: \.promptKind) { seed in
                VStack(alignment: .leading, spacing: 3.0) {
                    Text(seed.promptKind.displayTitle.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    Text(seed.frontQuestion)
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                }
                .padding(theme.layout.spacingSM)
                .frame(maxWidth: .infinity, alignment: .leading)
                .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var masteryActionStrip: some View {
        VStack(spacing: theme.layout.spacingXS) {
            Button(action: onNextLesson) {
                HStack(spacing: 8.0) {
                    Text("Advance to Next Recommended Lesson")
                        .font(.system(.subheadline, design: .default, weight: .bold))
                    Image(systemName: "arrow.right")
                }
                .foregroundStyle(theme.colors.onAccentInk)
                .frame(maxWidth: .infinity)
                .frame(minHeight: theme.layout.minimumTouchTarget + 4.0)
                .background {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill(theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.feynman.nextLessonButton")

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    challengeAudienceButton
                    revisitWorkbenchButton
                    resetLessonButton
                }
                VStack(spacing: theme.layout.spacingXS) {
                    challengeAudienceButton
                    HStack(spacing: theme.layout.spacingXS) {
                        revisitWorkbenchButton
                        resetLessonButton
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var challengeAudienceButton: some View {
        Button(action: onRevisitTeachBack) {
            Label("Refine Teach-Back", systemImage: "text.bubble")
                .font(.system(.caption, design: .default, weight: .semibold))
                .foregroundStyle(theme.colors.inkPrimary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .apsisTactileControlChrome(theme: theme)
        }
        .buttonStyle(.plain)
    }

    private var revisitWorkbenchButton: some View {
        Button {
            onOpenWorkbench(lesson.simulationSeed.workbenchTarget, lesson.id)
        } label: {
            Label("Open \(lesson.simulationSeed.workbenchTarget.displayTitle)", systemImage: lesson.simulationSeed.workbenchTarget.systemSymbolName)
                .font(.system(.caption, design: .default, weight: .semibold))
                .foregroundStyle(theme.colors.accentCyanReadable)
                .frame(maxWidth: .infinity)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .apsisTactileControlChrome(theme: theme)
        }
        .buttonStyle(.plain)
    }

    private var resetLessonButton: some View {
        Button(action: onResetLesson) {
            Label("Reset Lesson", systemImage: "arrow.counterclockwise")
                .font(.system(.caption, design: .default, weight: .semibold))
                .foregroundStyle(theme.colors.semanticCoralReadable)
                .frame(maxWidth: .infinity)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .apsisTactileControlChrome(theme: theme)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.feynman.resetLessonButton")
    }
}

/// 【职责说明】：使用纯 SwiftUI `Canvas` 矢量绘制第 5 阶段掌握认证黄铜/翡翠星盘纪念印章。
/// 【设计模式】：矢量勋章叶子组件（Vector Seal Canvas）。
/// 【设计原则】：遵循单一职责原则(SRP)与零静态位图资源规范。
public struct MasteryAstrolabeSealCanvas: View {
    @Environment(\.apsisTheme) private var theme

    private let lessonID: String

    /// 【业务意图】：构造带课程编码的矢量星盘认证印章。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无副作用。
    public init(lessonID: String) {
        self.lessonID = lessonID
    }

    /// 绘制同心游标分度环、交错开普勒星轨椭圆及中心认证星徽。
    ///
    /// - 【业务意图】：强化观测台“费曼大师认证”物理仪器奖章仪式感。
    /// - 【边界条件】：自动适配暗夜冷光翡翠与白昼印刷金绿墨线。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        ZStack {
            Canvas(rendersAsynchronously: false) { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let outerR = min(size.width, size.height) * 0.45
                let innerR = outerR * 0.74

                // 外环游标刻痕
                for idx in 0..<36 {
                    let angle = Double(idx) * (2.0 * .pi / 36.0)
                    let isMajor = idx % 3 == 0
                    let rStart = outerR * (isMajor ? 0.87 : 0.92)
                    var tick = Path()
                    tick.move(to: CGPoint(x: center.x + CGFloat(cos(angle)) * rStart, y: center.y + CGFloat(sin(angle)) * rStart))
                    tick.addLine(to: CGPoint(x: center.x + CGFloat(cos(angle)) * outerR, y: center.y + CGFloat(sin(angle)) * outerR))
                    context.stroke(
                        tick,
                        with: .color(isMajor ? theme.colors.accentGold : theme.colors.semanticEmerald.opacity(0.65)),
                        lineWidth: isMajor ? 1.5 : 0.8
                    )
                }

                // 双层认证环
                context.stroke(
                    Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2.0, height: outerR * 2.0)),
                    with: .color(theme.colors.semanticEmerald),
                    lineWidth: 2.0
                )
                context.stroke(
                    Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2.0, height: innerR * 2.0)),
                    with: .color(theme.colors.accentGold.opacity(0.8)),
                    style: StrokeStyle(lineWidth: 1.2, dash: [4.0, 3.0])
                )

                // 斜交开普勒轨道花环
                let orbitRect = CGRect(x: center.x - innerR * 0.9, y: center.y - innerR * 0.42, width: innerR * 1.8, height: innerR * 0.84)
                for deg in [-35.0, 35.0] {
                    var copyCtx = context
                    copyCtx.translateBy(x: center.x, y: center.y)
                    copyCtx.rotate(by: .degrees(deg))
                    copyCtx.translateBy(x: -center.x, y: -center.y)
                    copyCtx.stroke(
                        Path(ellipseIn: orbitRect),
                        with: .color(theme.colors.accentCyan.opacity(0.75)),
                        lineWidth: 1.4
                    )
                }
            }

            VStack(spacing: 2.0) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 22.0, weight: .bold))
                    .foregroundStyle(theme.colors.semanticEmeraldReadable)

                Text(lessonID)
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkPrimary, clampDynamicType: true)

                Text("MASTERED")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(theme.colors.accentGoldReadable)
            }
        }
        .accessibilityHidden(true)
    }
}
