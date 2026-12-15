import Foundation
import SwiftUI

/// 【职责说明】：渲染费曼教学工作坊的实时苏格拉底诊断与概念检视侧栏，复用于 iPad 右侧精密检视面板与 iPhone 底部唤醒检视弹窗。
/// 【设计模式】：复合检视面板模式（Composite Live Inspector）。
/// 【设计原则】：遵循单一职责原则(SRP)与双端复用意图一致性原则（杜绝 iPad 与 iPhone 重复维护两套诊断代码）。
public struct FeynmanLiveInspectorView: View {
    @Environment(\.apsisTheme) private var theme

    private let lesson: FeynmanLesson
    private let studyExtension: LessonStudyExtension?
    private let session: FeynmanLessonSessionSnapshot?
    private let diagnosticReport: ClarityDiagnosticReport?
    private let subscoreMetrics: [FeynmanSubscoreMetric]
    private let conceptChecklist: [FeynmanConceptChecklistItem]
    private let anchorChecklist: [FeynmanAnchorCheckItem]
    private let jargonEntries: [JargonTermEntry]
    private let evaluationHistory: [FeynmanEvaluationAttemptEntry]
    private let audiencePolicies: [any AudienceDiagnosticPolicyStrategy]
    private let selectedAudience: AudienceProfile
    private let revealedDerivationSteps: Int
    private let showsClaritySummary: Bool
    private let isBusy: Bool
    @Binding private var activeTab: FeynmanInspectorTab
    private let onOpenWorkbench: (ObservatorySectionRoute, String) -> Void
    private let onSelectAudience: (AudienceProfile) -> Void
    private let onInsertPlainPhrase: (String) -> Void
    private let onRevealNextStep: () -> Void
    private let onRevealAllSteps: () -> Void
    private let onResetLesson: () -> Void

    @State private var expandedProbeIDs: Set<UUID> = []
    @State private var showsResetConfirmation: Bool = false

    /// 【业务意图】：构建费曼实时诊断与概念检查侧栏视图。
    /// 【边界条件】：所有状态均由视图模型以不可变快照注入；当 iPad 宽屏旁路侧栏与主工作台并排开启时，可通过 `showsClaritySummary: false` 隐藏重复的清晰度环与子指标卡；重置操作采用二次确认弹窗保护。
    /// 【副作用说明】：本地状态仅管理追问折叠项与重置确认对话框开关。
    public init(
        lesson: FeynmanLesson,
        studyExtension: LessonStudyExtension?,
        session: FeynmanLessonSessionSnapshot?,
        diagnosticReport: ClarityDiagnosticReport?,
        subscoreMetrics: [FeynmanSubscoreMetric],
        conceptChecklist: [FeynmanConceptChecklistItem],
        anchorChecklist: [FeynmanAnchorCheckItem],
        jargonEntries: [JargonTermEntry] = [],
        evaluationHistory: [FeynmanEvaluationAttemptEntry] = [],
        audiencePolicies: [any AudienceDiagnosticPolicyStrategy] = [],
        selectedAudience: AudienceProfile,
        revealedDerivationSteps: Int,
        showsClaritySummary: Bool = true,
        isBusy: Bool = false,
        activeTab: Binding<FeynmanInspectorTab>,
        onOpenWorkbench: @escaping (ObservatorySectionRoute, String) -> Void,
        onSelectAudience: @escaping (AudienceProfile) -> Void,
        onInsertPlainPhrase: @escaping (String) -> Void,
        onRevealNextStep: @escaping () -> Void,
        onRevealAllSteps: @escaping () -> Void,
        onResetLesson: @escaping () -> Void
    ) {
        self.lesson = lesson
        self.studyExtension = studyExtension
        self.session = session
        self.diagnosticReport = diagnosticReport
        self.subscoreMetrics = subscoreMetrics
        self.conceptChecklist = conceptChecklist
        self.anchorChecklist = anchorChecklist
        self.jargonEntries = jargonEntries
        self.evaluationHistory = evaluationHistory
        self.audiencePolicies = audiencePolicies
        self.selectedAudience = selectedAudience
        self.revealedDerivationSteps = revealedDerivationSteps
        self.showsClaritySummary = showsClaritySummary
        self.isBusy = isBusy
        self._activeTab = activeTab
        self.onOpenWorkbench = onOpenWorkbench
        self.onSelectAudience = onSelectAudience
        self.onInsertPlainPhrase = onInsertPlainPhrase
        self.onRevealNextStep = onRevealNextStep
        self.onRevealAllSteps = onRevealAllSteps
        self.onResetLesson = onResetLesson
    }

    /// 渲染检视栏三分页分段开关与当前分页对应的苏格拉底辅导、概念清单或定量推导内容。
    ///
    /// - 【业务意图】：让学习者在写作或排障的同时随时核对缺失概念、阻断门禁与数学原理。
    /// - 【边界条件】：未提交复述前在 `Coach` 页展示清晰阶段任务指引与门禁倒数，而非空白占位数。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let tabOptions = FeynmanInspectorTab.allCases.map { tab in
            PrecisionSegmentedOption(
                value: tab,
                title: tab.title,
                systemImage: tab.systemImage,
                accessibilityIdentifier: "apsis.feynman.inspectorTab.\(tab.rawValue)"
            )
        }

        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            PrecisionSegmentedControl(
                options: tabOptions,
                selection: $activeTab,
                accentTone: .cyan,
                accessibilityTitle: "Inspector View Mode"
            )

            switch activeTab {
            case .diagnostics:
                diagnosticsTabContent
            case .concepts:
                conceptsTabContent
            case .workedMath:
                workedMathTabContent
            }
        }
        .confirmationDialog(
            "Reset \(lesson.id) Progress?",
            isPresented: $showsResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Reset Lesson to Stage 1", role: .destructive) {
                onResetLesson()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears your locked bet, fault attempts, and Teach-Back draft for \(lesson.title) so you can start fresh.")
        }
    }

    // MARK: - 1. Coach（门禁状态、清晰度环与苏格拉底实时建议）

    private var diagnosticsTabContent: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            stageGateChecklistCard

            if let report = diagnosticReport {
                if showsClaritySummary {
                    inspectorClarityCard(report)
                }
                if evaluationHistory.count >= 2 {
                    FeynmanAttemptTrajectoryCard(
                        attempts: evaluationHistory,
                        passingThresholdScore: lesson.rubric.passingThresholdScore
                    )
                }
                if !report.socraticProbes.isEmpty {
                    SocraticProbesSectionView(
                        probes: report.socraticProbes,
                        expandedProbeIDs: $expandedProbeIDs
                    )
                }
                if !report.spanFlags.isEmpty {
                    spanFlagsAuditList(report.spanFlags)
                }
            } else {
                awaitingTeachBackDiagnosticCard
            }

            inspectorFooterControls
        }
    }

    private var stageGateChecklistCard: some View {
        let blockers = session?.blockingReasonsForNextStage ?? []
        let canAdvance = session?.canAdvanceToNextStage ?? false
        let stageTitle = session?.stageTitle ?? "1. Intuition Bet"
        let objective = session?.objectiveSummary ?? lesson.coreQuestion

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack {
                Text("ACTIVE STAGE GATE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer()
                Text(stageTitle.uppercased())
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
            }

            Text(objective)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)

            if session?.currentStage == .mastered {
                gateStatusLine(
                    icon: "checkmark.seal.fill",
                    text: "All 5 Feynman mastery gates satisfied.",
                    tone: .emerald
                )
            } else if blockers.isEmpty && canAdvance {
                gateStatusLine(
                    icon: "checkmark.circle.fill",
                    text: "Gate clear—ready to advance to \(session?.nextRecommendedStage?.displayTitle ?? "next stage").",
                    tone: .emerald
                )
            } else {
                ForEach(blockers, id: \.self) { blocker in
                    gateStatusLine(
                        icon: "lock.fill",
                        text: blocker,
                        tone: .gold
                    )
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func gateStatusLine(icon: String, text: String, tone: TelemetryTone) -> some View {
        let colors = tone.colorPair(in: theme)
        return HStack(alignment: .top, spacing: 7.0) {
            Image(systemName: icon)
                .font(.system(size: 12.0, weight: .semibold))
                .foregroundStyle(colors.readable)
                .padding(.top, 2.0)

            Text(text)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
        }
        .padding(.top, 2.0)
    }

    private func inspectorClarityCard(_ report: ClarityDiagnosticReport) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            FeynmanAdaptivePairStack(horizontalAlignment: .center, spacing: theme.layout.spacingSM) {
                ClarityRingGauge(
                    score: report.overallClarityScore / 100.0,
                    title: "CLARITY",
                    style: .compact(diameter: 88.0)
                )
            } trailing: {
                VStack(alignment: .leading, spacing: 4.0) {
                    Text(report.passed ? "READY FOR MASTERY" : "COACHING INSIGHT")
                        .apsisTextStyle(
                            .telemetryAxis,
                            color: report.passed ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable,
                            clampDynamicType: true
                        )
                    Text(report.summaryVerdict)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            ForEach(subscoreMetrics) { item in
                TelemetryReadoutRow(
                    item: TelemetryItem(
                        id: item.id,
                        label: item.title,
                        value: item.displayValue,
                        tone: item.tone,
                        systemImage: item.systemImage
                    ),
                    showsBottomHairline: item.id != subscoreMetrics.last?.id
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func spanFlagsAuditList(_ flags: [ClaritySpanFlag]) -> some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("PROSE DIAGNOSTIC ANNOTATIONS (\(flags.count))")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            ForEach(flags) { flag in
                let colors = FeynmanProseHighlightMapper.telemetryTone(for: flag.kind).colorPair(in: theme)
                VStack(alignment: .leading, spacing: 3.0) {
                    Text(flag.kind.displayTitle.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: colors.readable, clampDynamicType: true)

                    Text("\"\(flag.matchedPhrase)\"")
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                        .lineLimit(2)

                    Text(flag.remediationSuggestion)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                }
                .padding(theme.layout.spacingSM)
                .frame(maxWidth: .infinity, alignment: .leading)
                .apsisInstrumentBezel(
                    tone: .recessed,
                    cornerRadius: theme.layout.radiusControl,
                    showCornerTicks: false,
                    accentBorderColor: colors.vivid.opacity(0.4)
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var awaitingTeachBackDiagnosticCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(spacing: 6.0) {
                Image(systemName: "text.bubble.fill")
                    .foregroundStyle(theme.colors.accentGoldReadable)
                Text("LIVE SOCRATIC COACH STANDBY")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            }

            Text("Complete Stages 1–3 and evaluate your plain-English explanation for \(selectedAudience.displayName) to reveal live causal highlighting, Socratic follow-up probes, and clarity scoring.")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    // MARK: - 2. Concepts（核心因果概念核对矩阵、定量锚点与禁用行话雷达）

    private var conceptsTabContent: some View {
        let canInsert = session?.currentStage == .teachBack || session?.currentStage == .mastered

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            FeynmanCausalChainDiagramView(items: conceptChecklist)

            if !anchorChecklist.isEmpty {
                anchorQuantitiesCard
            }

            if !jargonEntries.isEmpty {
                FeynmanJargonDictionaryCard(
                    entries: jargonEntries,
                    canInsertPlainPhrase: canInsert && !isBusy,
                    onInsertPlainPhrase: onInsertPlainPhrase
                )
            }

            if !audiencePolicies.isEmpty {
                FeynmanAudienceRubricMatrixCard(
                    activeAudience: selectedAudience,
                    baseCausalMinimum: lesson.rubric.minimumCausalConnectors,
                    policies: audiencePolicies,
                    isInteractive: !isBusy,
                    onSelectAudience: onSelectAudience
                )
            }
        }
    }

    private var anchorQuantitiesCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("QUANTITATIVE ANCHOR SCALE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            Text("Weaving concrete numbers or everyday comparisons into your draft boosts specificity.")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 105.0), spacing: 6.0)],
                alignment: .leading,
                spacing: 6.0
            ) {
                ForEach(anchorChecklist) { anchor in
                    HStack(spacing: 4.0) {
                        Image(systemName: anchor.isPresentInDraft ? "checkmark.circle.fill" : "number")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(anchor.anchorText)
                            .font(.system(.caption, design: .monospaced, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(anchor.isPresentInDraft ? theme.colors.semanticEmeraldReadable : theme.colors.inkSecondary)
                    .padding(.horizontal, 9.0)
                    .padding(.vertical, 5.0)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(
                                anchor.isPresentInDraft ? theme.colors.semanticEmerald.opacity(0.55) : theme.colors.borderHairline,
                                lineWidth: theme.layout.hairlineWidth
                            )
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    // MARK: - 3. Worked Math & History（定量推导步骤与观测提示）

    private var workedMathTabContent: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            if let ext = studyExtension {
                let total = ext.derivationSteps.count
                let visible = min(max(1, revealedDerivationSteps), max(1, total))

                VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
                    HStack {
                        Text("WORKED DERIVATION")
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                        Spacer()
                        Text("\(visible)/\(total)")
                            .apsisTextStyle(.badgeCounter, color: theme.colors.inkMuted, clampDynamicType: true)
                    }

                    Text(ext.workedProblemPrompt)
                        .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)

                    ForEach(ext.derivationSteps.prefix(visible)) { step in
                        VStack(alignment: .leading, spacing: 3.0) {
                            Text("STEP \(step.stepNumber) · \(step.expression)")
                                .apsisTextStyle(.equationFormula, color: theme.colors.accentCyanReadable)
                            Text(step.narrative)
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        }
                        .padding(theme.layout.spacingSM)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
                    }

                    if visible < total {
                        HStack(spacing: theme.layout.spacingXS) {
                            Button(action: onRevealNextStep) {
                                Text("Next Step")
                                    .font(.system(.caption, design: .default, weight: .semibold))
                                    .foregroundStyle(theme.colors.accentCyanReadable)
                                    .padding(.horizontal, 12.0)
                                    .frame(minHeight: theme.layout.minimumTouchTarget)
                                    .apsisTactileControlChrome(theme: theme, isCapsule: true)
                            }
                            .buttonStyle(.plain)

                            Button(action: onRevealAllSteps) {
                                Text("Reveal All")
                                    .font(.system(.caption, design: .default, weight: .medium))
                                    .foregroundStyle(theme.colors.inkSecondary)
                                    .padding(.horizontal, 10.0)
                                    .frame(minHeight: theme.layout.minimumTouchTarget)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        Text(ext.quantitativeResultSummary)
                            .apsisTextStyle(.captionMeta, color: theme.colors.semanticEmeraldReadable)
                    }
                }
                .padding(theme.layout.spacingMD)
                .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)

                VStack(alignment: .leading, spacing: 6.0) {
                    Text("OBSERVATORY FIELD TIP & HISTORY")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)
                    Text(ext.observatoryFieldTip)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                    Text(ext.historicalBreakthroughNote)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .padding(.top, 2.0)
                }
                .padding(theme.layout.spacingMD)
                .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
            }

            Button {
                onOpenWorkbench(lesson.simulationSeed.workbenchTarget, lesson.id)
            } label: {
                Label("Open \(lesson.simulationSeed.workbenchTarget.displayTitle) Workbench", systemImage: lesson.simulationSeed.workbenchTarget.systemSymbolName)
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
        }
    }

    private var inspectorFooterControls: some View {
        Button {
            showsResetConfirmation = true
        } label: {
            Label("Reset Lesson Progress", systemImage: "arrow.counterclockwise")
                .font(.system(.caption, design: .default, weight: .semibold))
                .foregroundStyle(theme.colors.semanticCoralReadable)
                .frame(maxWidth: .infinity)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .apsisTactileControlChrome(theme: theme)
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!isBusy)
        .accessibilityIdentifier("apsis.feynman.inspectorResetButton")
    }
}
