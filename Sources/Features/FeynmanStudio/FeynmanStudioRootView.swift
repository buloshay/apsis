import Foundation
import SwiftUI

/// 【职责说明】：费曼教学工作坊跨端根视图，在 iPad 上提供左主教学区右实时苏格拉底检视栏的双栏架构，在 iPhone 393pt 紧凑屏上提供带底部安全区动作舱与检视弹窗的单栏流式布局。
/// 【设计模式】：复合根视图（Composite Studio Shell）+ 断点自适应策略布局。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)、严禁在 `View.body` 直接访问 `Date()` 以及纯正英文 UI 规范。
public struct FeynmanStudioRootView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: FeynmanStudioViewModel
    private let onOpenWorkbench: (ObservatorySectionRoute, String) -> Void

    @State private var hasPerformedInitialLoad: Bool = false

    /// 【业务意图】：初始化费曼工作坊根视图并注入视图模型与跨实验室路由跳转闭包。
    /// 【边界条件】：所有物理与状态机写操作全部经由 `viewModel` 执行；`onOpenWorkbench` 仅在用户主动切换仿真工作台时调用。
    /// 【副作用说明】：视图首次加载时在 `.task` 中按启动参数水合会话或初始化展示样例。
    public init(
        viewModel: FeynmanStudioViewModel,
        onOpenWorkbench: @escaping (ObservatorySectionRoute, String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenWorkbench = onOpenWorkbench
    }

    /// 渲染自适应费曼五阶段教学工作区、错误横幅、右侧检视侧栏以及课程目录弹窗。
    ///
    /// - 【业务意图】：保障 iPad 横竖屏分栏与 iPhone 393pt 屏幕下控件触控热区 >= 44pt 且零重叠遮挡，并让 Stage 4 首屏即见清晰度仪表与内联诊断正文。
    /// - 【边界条件】：仅在 `horizontalSizeClass == .regular && width >= 760pt`（iPad 横屏三栏模式）时展开右侧常驻检视栏；iPad 竖屏（~604pt）与 iPhone 统一采用宽裕主栏加顶部 `Coach` 弹窗按钮，避免三栏挤压截断。
    /// - 【副作用说明】：视图挂载异步执行 `.task` 加载当前课程会话。
    public var body: some View {
        GeometryReader { geometry in
            let layoutClass = theme.layout.resolvedLayoutClass(
                availableWidth: geometry.size.width,
                horizontalSizeClass: horizontalSizeClass
            )
            let isRegularPadSplit: Bool = {
                if horizontalSizeClass == .compact {
                    return false
                }
                if horizontalSizeClass == .regular {
                    return geometry.size.width >= 760.0
                }
                return layoutClass != .compactPhone && geometry.size.width >= 760.0
            }()

            Group {
                if !isRegularPadSplit {
                    compactPhoneStudioLayout(availableWidth: geometry.size.width)
                } else {
                    regularPadSplitStudioLayout(totalWidth: geometry.size.width)
                }
            }
        }
        .sheet(isPresented: $viewModel.isLessonBrowserPresented) {
            FeynmanCurriculumBrowserSheet(
                searchQuery: $viewModel.browserSearchQuery,
                moduleFilter: $viewModel.browserModuleFilter,
                rows: viewModel.filteredCurriculumRows,
                moduleSummaries: viewModel.moduleProgressSummaries,
                masteredCount: viewModel.masteredLessonCount,
                totalCount: viewModel.curriculumLessons.count,
                onSelectLesson: { lessonID in
                    Task {
                        await viewModel.selectLesson(id: lessonID)
                    }
                }
            )
            .apsisTheme(theme.mode, appliesPreferredColorScheme: false)
        }
        .sheet(isPresented: $viewModel.isCompactInspectorPresented) {
            compactInspectorSheet
                .apsisTheme(theme.mode, appliesPreferredColorScheme: false)
        }
        .task {
            guard !hasPerformedInitialLoad else { return }
            await viewModel.loadSession(forLessonID: nil)
            guard !Task.isCancelled else { return }
            if viewModel.isDemoShowcase {
                await viewModel.prepareDemoShowcaseIfNeeded()
                guard !Task.isCancelled else { return }
            }
            if viewModel.session != nil {
                hasPerformedInitialLoad = true
            }
        }
    }

    // MARK: - iPad 横屏三栏分屏工作区

    private func regularPadSplitStudioLayout(totalWidth: CGFloat) -> some View {
        let inspectorWidth: CGFloat = max(
            310.0,
            theme.layout.workbenchInspectorWidth(availableWidth: totalWidth)
        )
        let leftColumnWidth = max(totalWidth - inspectorWidth - theme.layout.hairlineWidth, 320.0)
        let horizontalPad: CGFloat = theme.layout.contentHorizontalPadding(for: leftColumnWidth)
        let inspectorPadding: CGFloat = theme.layout.spacingMD

        return HStack(spacing: 0.0) {
            ScrollView(.vertical, showsIndicators: true) {
                mainCurriculumColumn(horizontalPadding: horizontalPad, showsCompactCoachButton: false)
                    .frame(maxWidth: 760.0, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .apsisObservatoryCanvas(
                style: .archivalDraft,
                configuration: .quietEditorial,
                ignoresSafeArea: false
            )

            Rectangle()
                .fill(theme.colors.borderHairline)
                .frame(width: theme.layout.hairlineWidth)

            VStack(spacing: 0.0) {
                padInspectorHeaderBar
                Rectangle()
                    .fill(theme.colors.borderHairline.opacity(0.75))
                    .frame(height: theme.layout.hairlineWidth)

                ScrollView(.vertical, showsIndicators: true) {
                    inspectorPanelContent(showsClaritySummary: false)
                        .padding(inspectorPadding)
                }
            }
            .frame(width: inspectorWidth)
            .background(theme.colors.surfacePrimary)
        }
    }

    private var padInspectorHeaderBar: some View {
        HStack(spacing: theme.layout.spacingXS) {
            Image(systemName: "sparkles")
                .font(.system(size: 13.0, weight: .semibold))
                .foregroundStyle(theme.colors.accentGoldReadable)

            VStack(alignment: .leading, spacing: 1.0) {
                Text("SOCRATIC COACH & CHECKLIST")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)

                Text("\(viewModel.selectedLesson.id) · \(viewModel.selectedAudience.displayName)")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
            }

            Spacer()

            if viewModel.canUndoDraft {
                Button {
                    Task { await viewModel.undoDraftEdit() }
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(theme.colors.inkPrimary)
                        .frame(
                            width: theme.layout.minimumTouchTarget,
                            height: theme.layout.minimumTouchTarget
                        )
                        .apsisTactileControlChrome(theme: theme)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("z", modifiers: [.command])
                .accessibilityLabel("Undo draft edit")
            }
        }
        .padding(.horizontal, theme.layout.spacingMD)
        .padding(.vertical, theme.layout.spacingSM)
        .background(theme.colors.surfaceElevated.opacity(0.65))
    }

    // MARK: - iPhone 393pt 与 iPad 竖屏宽裕流式布局

    private func compactPhoneStudioLayout(availableWidth: CGFloat) -> some View {
        let horizontalPad = theme.layout.contentHorizontalPadding(for: availableWidth)

        return ScrollView(.vertical, showsIndicators: true) {
            mainCurriculumColumn(horizontalPadding: horizontalPad, showsCompactCoachButton: true)
                .frame(maxWidth: 760.0, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .overlay(alignment: .bottom) {
            if horizontalSizeClass == .compact {
                LinearGradient(
                    colors: [
                        theme.colors.surfacePrimary.opacity(0.0),
                        theme.colors.surfacePrimary.opacity(0.92)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 16.0)
                .allowsHitTesting(false)
            }
        }
        .apsisObservatoryCanvas(
            style: .archivalDraft,
            configuration: .quietEditorial,
            ignoresSafeArea: false
        )
    }

    // MARK: - 核心教学主栏组装

    private func mainCurriculumColumn(
        horizontalPadding: CGFloat,
        showsCompactCoachButton: Bool
    ) -> some View {
        let isFocusedProseStage = viewModel.displayedStage == .teachBack || viewModel.displayedStage == .mastered
        let isCompactFocusedProse = horizontalSizeClass == .compact && isFocusedProseStage
        let probeCount = viewModel.activeDiagnosticReport?.socraticProbes.count ?? 0
        let blockerCount = viewModel.session?.blockingReasonsForNextStage.count ?? 0
        let coachBadgeCount = viewModel.displayedStage == .teachBack ? probeCount : blockerCount

        return VStack(alignment: .leading, spacing: isCompactFocusedProse ? 4.0 : (isFocusedProseStage ? 6.0 : theme.layout.spacingMD)) {
            FeynmanStageStepperHeaderView(
                lesson: viewModel.selectedLesson,
                stepperItems: viewModel.stepperItems,
                displayedStage: viewModel.displayedStage,
                activeStage: viewModel.activeStage,
                progressFraction: viewModel.overallProgressFraction,
                masteredCount: viewModel.masteredLessonCount,
                totalLessonCount: viewModel.curriculumLessons.count,
                prerequisites: viewModel.prerequisiteLessons,
                dependents: viewModel.dependentLessons,
                coachBadgeCount: coachBadgeCount,
                isBusy: viewModel.isBusy,
                onSelectStage: { targetStage in
                    Task { await viewModel.selectStepperStage(targetStage) }
                },
                onReturnToActiveStage: {
                    viewModel.returnToActiveStage()
                },
                onOpenLessonBrowser: {
                    viewModel.isLessonBrowserPresented = true
                },
                onSelectRelatedLesson: { relatedID in
                    Task { await viewModel.selectLesson(id: relatedID) }
                },
                onOpenCoach: showsCompactCoachButton ? {
                    viewModel.isCompactInspectorPresented = true
                } : nil
            )

            if let errorBanner = viewModel.errorBanner {
                errorRecoveryBanner(errorBanner)
            }

            activeStageBodyView
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.top, isCompactFocusedProse ? 2.0 : (isFocusedProseStage ? 4.0 : theme.layout.spacingMD))
        .padding(.bottom, horizontalSizeClass == .compact ? 96.0 : theme.layout.spacingXL)
    }

    @ViewBuilder
    private var activeStageBodyView: some View {
        switch viewModel.displayedStage {
        case .predict:
            IntuitionBetCardView(
                lesson: viewModel.selectedLesson,
                pendingOptionID: $viewModel.pendingOptionID,
                pendingConfidencePercent: $viewModel.pendingConfidencePercent,
                isLocked: viewModel.isPredictionLocked,
                revealSummary: viewModel.predictionRevealSummary,
                canAdvanceToSimulation: viewModel.session?.canAdvanceToNextStage == true && viewModel.activeStage == .predict,
                isBusy: viewModel.isBusy,
                onLockPrediction: { optionID, confidence in
                    Task { await viewModel.commitPrediction(optionID: optionID, confidencePercent: confidence) }
                },
                onProceedToSimulation: {
                    Task { await viewModel.advanceToNextStage() }
                }
            )

        case .simulate:
            SimulationBridgeStageView(
                lesson: viewModel.selectedLesson,
                studyExtension: viewModel.selectedStudyExtension,
                schematicSpec: viewModel.schematicSpec,
                simulationRunCount: viewModel.currentSimulationRunCount,
                isSimulationVerified: viewModel.isSimulationVerified,
                canAdvanceToFault: viewModel.session?.canAdvanceToNextStage == true && viewModel.activeStage == .simulate,
                isBusy: viewModel.isBusy,
                revealedDerivationSteps: viewModel.revealedDerivationStepCount,
                onOpenWorkbench: onOpenWorkbench,
                onVerifyAndAdvance: { satisfied in
                    Task { await viewModel.verifySimulationAndAdvance(predicateSatisfied: satisfied) }
                },
                onProceedToFault: {
                    Task { await viewModel.advanceToNextStage() }
                },
                onRevealNextStep: {
                    viewModel.revealNextDerivationStep()
                },
                onRevealAllSteps: {
                    viewModel.revealAllDerivationSteps()
                }
            )

        case .diagnoseFault:
            FaultAutopsyStageView(
                challenge: viewModel.selectedLesson.faultChallenge,
                isResolved: viewModel.isFaultResolved,
                selectedFixIndex: viewModel.selectedFaultFixIndex,
                ruledOutIndices: viewModel.ruledOutFaultIndices,
                outcome: viewModel.faultOutcome,
                canAdvanceToTeachBack: viewModel.session?.canAdvanceToNextStage == true && viewModel.activeStage == .diagnoseFault,
                isBusy: viewModel.isBusy,
                onSubmitFix: { fixIndex in
                    Task { await viewModel.submitFaultDiagnosis(selectedFixIndex: fixIndex) }
                },
                onProceedToTeachBack: {
                    Task { await viewModel.advanceToNextStage() }
                }
            )

        case .teachBack:
            TeachBackStudioView(
                lesson: viewModel.selectedLesson,
                draftText: viewModel.draftText,
                evaluatedProseBody: viewModel.highlightedProseBody,
                isHighlightSnapshotStale: viewModel.isHighlightSnapshotStale,
                highlightedSpans: viewModel.highlightedProseSpans,
                diagnosticReport: viewModel.activeDiagnosticReport,
                subscoreMetrics: viewModel.subscoreMetrics,
                clarityDeltaPoints: viewModel.clarityScoreDeltaPoints,
                liveMetrics: viewModel.liveDraftMetrics,
                readabilityMetrics: viewModel.analyzeDraftReadability(),
                selectedAudience: viewModel.selectedAudience,
                teachBackMode: $viewModel.teachBackMode,
                diffViewStyle: $viewModel.diffViewStyle,
                wordDiffSegments: viewModel.wordDiffSegments,
                diffAnalytics: viewModel.diffAnalytics,
                hasSubmittedAttempt: viewModel.hasSubmittedTeachBackAttempt,
                evaluationHistory: viewModel.evaluationHistory,
                canUndo: viewModel.canUndoDraft,
                canRedo: viewModel.canRedoDraft,
                canCertifyMastery: viewModel.session?.canAdvanceToNextStage == true && viewModel.activeStage == .teachBack,
                masteryBlockers: viewModel.session?.blockingReasonsForNextStage ?? [],
                isBusy: viewModel.isBusy,
                onUpdateDraft: { updatedText in
                    viewModel.updateDraftText(updatedText)
                },
                onSelectAudience: { audience in
                    viewModel.selectAudience(audience)
                },
                onInsertScaffold: { scaffold in
                    viewModel.insertCausalScaffold(scaffold)
                },
                onEvaluateClarity: {
                    Task { await viewModel.evaluateTeachBackDraft() }
                },
                onUndoDraft: {
                    Task { await viewModel.undoDraftEdit() }
                },
                onRedoDraft: {
                    Task { await viewModel.redoDraftEdit() }
                },
                onClearDraft: {
                    viewModel.updateDraftText("")
                },
                onCertifyMastery: {
                    Task { await viewModel.completeMastery() }
                }
            )

        case .mastered:
            MasterySealCardView(
                lesson: viewModel.selectedLesson,
                studyExtension: viewModel.selectedStudyExtension,
                progressRecord: viewModel.currentProgressRecord,
                onOpenWorkbench: onOpenWorkbench,
                onRevisitTeachBack: {
                    Task { await viewModel.selectStepperStage(.teachBack) }
                },
                onNextLesson: {
                    Task { await viewModel.advanceToNextRecommendedLesson() }
                },
                onResetLesson: {
                    Task { await viewModel.resetCurrentLesson() }
                }
            )
        }
    }

    // MARK: - 检视面板组装与紧凑弹窗

    private func inspectorPanelContent(showsClaritySummary: Bool) -> some View {
        FeynmanLiveInspectorView(
            lesson: viewModel.selectedLesson,
            studyExtension: viewModel.selectedStudyExtension,
            session: viewModel.session,
            diagnosticReport: viewModel.activeDiagnosticReport,
            subscoreMetrics: viewModel.subscoreMetrics,
            conceptChecklist: viewModel.conceptChecklistItems,
            anchorChecklist: viewModel.anchorCheckItems,
            jargonEntries: viewModel.jargonRadarEntries,
            evaluationHistory: viewModel.evaluationHistory,
            audiencePolicies: viewModel.audienceDiagnosticPolicies(),
            selectedAudience: viewModel.selectedAudience,
            revealedDerivationSteps: viewModel.revealedDerivationStepCount,
            showsClaritySummary: showsClaritySummary,
            isBusy: viewModel.isBusy,
            activeTab: $viewModel.inspectorTab,
            onOpenWorkbench: { route, lessonID in
                viewModel.isCompactInspectorPresented = false
                onOpenWorkbench(route, lessonID)
            },
            onSelectAudience: { audience in
                viewModel.selectAudience(audience)
            },
            onInsertPlainPhrase: { plainPhrase in
                viewModel.insertCausalScaffold(plainPhrase)
                viewModel.isCompactInspectorPresented = false
            },
            onRevealNextStep: {
                viewModel.revealNextDerivationStep()
            },
            onRevealAllSteps: {
                viewModel.revealAllDerivationSteps()
            },
            onResetLesson: {
                Task {
                    await viewModel.resetCurrentLesson()
                    viewModel.isCompactInspectorPresented = false
                }
            }
        )
    }

    private var compactInspectorSheet: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: true) {
                inspectorPanelContent(showsClaritySummary: true)
                    .padding(theme.layout.spacingMD)
            }
            .background(theme.colors.surfacePrimary.ignoresSafeArea())
            .navigationTitle("Feynman Coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        viewModel.isCompactInspectorPresented = false
                    }
                    .font(.system(.subheadline, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func errorRecoveryBanner(_ banner: FeynmanErrorBannerState) -> some View {
        HStack(alignment: .top, spacing: theme.layout.spacingSM) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15.0, weight: .semibold))
                .foregroundStyle(theme.colors.semanticCoralReadable)
                .padding(.top, 2.0)

            VStack(alignment: .leading, spacing: 3.0) {
                HStack {
                    Text(banner.title.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticCoralReadable, clampDynamicType: true)
                    Spacer()
                    Text(banner.errorCode)
                        .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
                }

                Text(banner.message)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
            }

            Button {
                viewModel.dismissErrorBanner()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11.0, weight: .bold))
                    .foregroundStyle(theme.colors.inkSecondary)
                    .frame(
                        width: theme.layout.minimumTouchTarget,
                        height: theme.layout.minimumTouchTarget
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss notice")
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .overlay,
            showCornerTicks: false,
            accentBorderColor: theme.colors.semanticCoral.opacity(0.65)
        )
        .accessibilityIdentifier("apsis.feynman.errorBanner")
    }
}
