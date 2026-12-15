import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 【职责说明】：FSRS 间隔重复记忆与元认知校准分析中心根视图，整合主动回忆翻卡押注台、纯 `Canvas` 校准曲线、六模块雷达/条形分析及未来调度清单。
/// 【设计模式】：声明式容器根视图（Feature Root View）+ 跨端自适应分栏布局。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)、双主题像素级一致性及 393pt 窄屏零裁切规范。
public struct RecallAnalyticsRootView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: RecallAnalyticsViewModel
    private let onOpenLesson: (String) -> Void

    @State private var copiedDossierToast: Bool = false

    /// 【业务意图】：构建复习与校准分析中心根视图。
    /// 【边界条件】：所有业务数据流向 `RecallAnalyticsViewModel`，课程跳转统一委托 `onOpenLesson` 闭包。
    /// 【副作用说明】：视图首次加载时触发仪表盘水合。
    public init(
        viewModel: RecallAnalyticsViewModel,
        onOpenLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenLesson = onOpenLesson
    }

    /// 渲染顶部目标仪表环、多维分析画布与响应式交互分栏内容。
    ///
    /// - 【业务意图】：同时为移动端单手复习与 iPad 大屏校准复盘提供无遮挡仪器台体验。
    /// - 【边界条件】：底部留足 `compactDockBottomClearance` 避让悬浮导航胶囊；零实时 `Date()` 调用。
    /// - 【副作用说明】：无。
    public var body: some View {
        GeometryReader { geometry in
            let horizontalPad = theme.layout.contentHorizontalPadding(for: geometry.size.width)
            let isCompact = horizontalSizeClass == .compact
            let isExpandedRegular = horizontalSizeClass == .regular && geometry.size.width >= 540.0
            let columnSpacing = geometry.size.width < 720.0 ? theme.layout.spacingSM : theme.layout.spacingMD

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: isCompact ? theme.layout.spacingXS : theme.layout.spacingMD) {
                    recallHeaderAndGoalStrip(isCompact: isCompact)

                    if let error = viewModel.errorMessage {
                        errorBanner(error)
                    }

                    if isExpandedRegular {
                        HStack(alignment: .top, spacing: columnSpacing) {
                            VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                                activeRecallSessionSection
                                scheduleListSection
                            }
                            .frame(maxWidth: .infinity)

                            VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                                calibrationCurveSection
                                forgettingCurveSection
                                moduleMasterySection
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        activeRecallSessionSection
                        forgettingCurveSection
                        calibrationCurveSection
                        moduleMasterySection
                        scheduleListSection
                    }
                }
                .padding(.horizontal, horizontalPad)
                .padding(.top, isCompact ? 4.0 : theme.layout.spacingSM)
                .padding(.bottom, theme.layout.compactDockBottomClearance)
                .frame(maxWidth: 1240.0)
                .frame(maxWidth: .infinity)
            }
        }
        .apsisObservatoryCanvas(style: .archivalDraft, configuration: .standard, ignoresSafeArea: true)
        .task {
            await viewModel.loadDashboard()
        }
        .sheet(isPresented: $viewModel.isDossierSheetPresented) {
            dossierExportSheet
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.recall.rootView")
    }

    // MARK: - 顶部每日目标环与汇总遥测条

    private func recallHeaderAndGoalStrip(isCompact: Bool) -> some View {
        let snapshot = viewModel.dashboardSnapshot
        let goalFrac = snapshot?.dailyGoalProgressFraction ?? 0.0
        let reviewed = viewModel.reviewedTodayCount
        let goal = snapshot?.dailyGoalCount ?? 12
        let cadenceStatusLabel = viewModel.reviewedTodayCount > 0 ? "Active" : "Ready"

        return VStack(alignment: .leading, spacing: isCompact ? 6.0 : theme.layout.spacingSM) {
            if isCompact {
                compactHeaderBar
            } else {
                regularHeaderBar
            }

            if isCompact {
                HStack(alignment: .center, spacing: 10.0) {
                    VStack(spacing: 3.0) {
                        ClarityRingGauge(
                            score: goalFrac,
                            title: "\(reviewed)/\(goal)",
                            style: .compact(diameter: 66.0),
                            qualitativeLabel: cadenceStatusLabel
                        )
                        Text(cadenceStatusLabel.uppercased())
                            .apsisTextStyle(
                                .telemetryAxis,
                                color: reviewed > 0 ? theme.colors.accentCyanReadable : theme.colors.accentGoldReadable,
                                clampDynamicType: true
                            )
                            .lineLimit(1)
                    }
                    .frame(width: 72.0)

                    summaryBadgesGrid(snapshot: snapshot)
                        .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, theme.layout.spacingSM)
                .padding(.vertical, 8.0)
                .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
            } else {
                HStack(alignment: .center, spacing: theme.layout.spacingMD) {
                    ClarityRingGauge(
                        score: goalFrac,
                        title: "\(reviewed)/\(goal) TODAY",
                        style: .standard,
                        qualitativeLabel: cadenceStatusLabel
                    )
                    summaryBadgesGrid(snapshot: snapshot)
                        .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, theme.layout.spacingMD)
                .padding(.vertical, theme.layout.spacingSM)
                .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
            }
        }
    }

    private var compactHeaderBar: some View {
        VStack(alignment: .leading, spacing: 4.0) {
            HStack(alignment: .center, spacing: theme.layout.spacingXS) {
                Text("FSRS v4.5 · CALIBRATION")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    .lineLimit(1)
                Spacer(minLength: 4.0)
                dossierExportButton
                    .fixedSize(horizontal: true, vertical: false)
            }

            Text("Spaced Recall & Calibration")
                .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.84)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var regularHeaderBar: some View {
        VStack(alignment: .leading, spacing: 3.0) {
            HStack(alignment: .center, spacing: theme.layout.spacingSM) {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("FSRS v4.5 · BRIER CALIBRATION")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .lineLimit(1)
                    Text("Spaced Recall & Calibration")
                        .apsisTextStyle(.heroDisplay, color: theme.colors.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: theme.layout.spacingXS)
                dossierExportButton
                    .fixedSize(horizontal: true, vertical: false)
            }

            Text("Pre-answer confidence betting paired with power-law memory scheduling")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var dossierExportButton: some View {
        Button {
            Task {
                await viewModel.compileAndPresentDossier()
            }
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: "doc.plaintext")
                    .font(.system(size: 13.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentGoldReadable)
                Text("Study Dossier")
                    .font(.system(.caption, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.inkPrimary)
            }
            .padding(.horizontal, 12.0)
            .apsisTactileControlChrome(theme: theme, isCapsule: true)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.recall.exportDossierButton")
    }

    private func summaryBadgesGrid(snapshot: RecallDashboardSnapshot?) -> some View {
        let due = snapshot?.dueCount ?? 0
        let streak = snapshot?.studyStreakDays ?? 0
        let avgS = snapshot?.averageStabilityDays ?? 0.0
        let avgR = Int(((snapshot?.averageRetrievabilityFraction ?? 1.0) * 100.0).rounded())

        let columns = Array(repeating: GridItem(.flexible(), spacing: 6.0), count: 2)
        return LazyVGrid(columns: columns, spacing: 6.0) {
            TelemetryReadoutBadge(
                label: "Due",
                value: "\(due)",
                unit: "of \(snapshot?.totalCardCount ?? 0)",
                tone: due > 0 ? .gold : .emerald,
                systemImage: "tray.full.fill",
                layoutStyle: .stackedCard
            )
            TelemetryReadoutBadge(
                label: "Streak",
                value: "\(streak)",
                unit: streak == 1 ? "day" : "days",
                tone: .gold,
                systemImage: "flame.fill",
                layoutStyle: .stackedCard
            )
            TelemetryReadoutBadge(
                label: "Stability",
                value: avgS > 0 ? String(format: "%.1fd", avgS) : "—",
                unit: "FSRS S",
                tone: .cyan,
                systemImage: "waveform.path",
                layoutStyle: .stackedCard
            )
            TelemetryReadoutBadge(
                label: "Retention",
                value: "\(avgR)%",
                unit: "mean",
                tone: avgR >= 85 ? .emerald : .gold,
                systemImage: "brain.head.profile",
                layoutStyle: .stackedCard
            )
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 各子视图装配区

    private var activeRecallSessionSection: some View {
        let snapshot = viewModel.dashboardSnapshot
        return RecallCardSessionView(
            activeCard: viewModel.activeCardPresentation,
            dueQueueCount: snapshot?.dueCount ?? 0,
            nextUpcomingCard: snapshot?.upcomingCards.first,
            totalDeckCount: snapshot?.totalCardCount ?? 0,
            isPracticeOverride: viewModel.practiceOverrideCardID != nil,
            isFlipped: viewModel.isCardFlipped,
            selectedConfidence: viewModel.selectedConfidencePercent,
            isConfidenceLocked: viewModel.isConfidenceLocked,
            confidencePromptActive: viewModel.confidenceSelectionPromptActive,
            isSubmitting: viewModel.isSubmittingReview,
            lastBanner: viewModel.lastReviewBanner,
            lessonLookup: { lessonID in
                viewModel.lesson(for: lessonID)
            },
            onSelectConfidence: { percent in
                viewModel.selectConfidenceBet(percent)
            },
            onFlipReveal: {
                viewModel.flipActiveCardAndLockBet()
            },
            onReturnToFront: {
                viewModel.returnToCardFront()
            },
            onSubmitGrade: { grade in
                Task {
                    await viewModel.submitReview(grade: grade)
                }
            },
            onPracticeUpcoming: { card in
                viewModel.practiceCardImmediately(card)
            },
            onResumeDueQueue: {
                viewModel.resumeDueQueueOrder()
            },
            onUnlockFullDeck: {
                Task {
                    await viewModel.unlockFullRecallDeck()
                }
            },
            onOpenLesson: onOpenLesson,
            onDismissBanner: {
                viewModel.dismissReviewBanner()
            }
        )
    }

    private var forgettingCurveSection: some View {
        RecallForgettingCurveView(
            activeCard: viewModel.activeCardPresentation,
            deckMeanStabilityDays: viewModel.dashboardSnapshot?.averageStabilityDays ?? 1.0,
            retrievabilityAtElapsedDays: { stabilityDays, elapsedDays in
                viewModel.projectedRetrievability(stabilityDays: stabilityDays, elapsedDays: elapsedDays)
            },
            formatIntervalDays: { days in
                viewModel.formatIntervalDays(days)
            }
        )
    }

    private var calibrationCurveSection: some View {
        let report = viewModel.dashboardSnapshot?.calibrationReport ?? .empty
        let diagnostic = viewModel.dashboardSnapshot?.calibrationDiagnosticMessage
            ?? "Lock predictions in Stage 1 or rate confidence during Recall reviews to plot your calibration curve."

        return CalibrationReliabilityCanvasView(
            report: report,
            diagnosticMessage: diagnostic,
            inspectedBucketIndex: viewModel.selectedCalibrationBucketIndex,
            onSelectBucketIndex: { index in
                viewModel.toggleCalibrationBucketInspection(index)
            }
        )
    }

    private var moduleMasterySection: some View {
        ModuleMasteryAnalyticsView(
            items: viewModel.moduleAnalytics,
            chartMode: $viewModel.chartMode,
            onOpenLesson: onOpenLesson
        )
    }

    private var scheduleListSection: some View {
        RecallScheduleListView(
            cards: viewModel.filteredScheduleCards,
            referenceTimestamp: viewModel.referenceTimestamp,
            scheduleFilter: $viewModel.scheduleFilter,
            moduleFilter: $viewModel.moduleFilter,
            onPracticeCard: { presentation in
                viewModel.practiceCardImmediately(presentation)
            },
            onOpenLesson: onOpenLesson
        )
    }

    // MARK: - 档案导出弹窗与错误提示

    private var dossierExportSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                    if let dossier = viewModel.exportedDossier {
                        if copiedDossierToast {
                            Text("Markdown dossier copied to clipboard.")
                                .apsisTextStyle(.captionMeta, color: theme.colors.semanticEmeraldReadable)
                        }

                        Text(dossier.markdownReport)
                            .font(.system(size: 12.0, weight: .regular, design: .monospaced))
                            .foregroundStyle(theme.colors.inkPrimary)
                            .textSelection(.enabled)
                            .padding(theme.layout.spacingMD)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)

                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: theme.layout.spacingSM) {
                                copyButton(markdown: dossier.markdownReport)
                                shareLink(markdown: dossier.markdownReport)
                            }
                            VStack(spacing: theme.layout.spacingXS) {
                                copyButton(markdown: dossier.markdownReport)
                                shareLink(markdown: dossier.markdownReport)
                            }
                        }
                    }
                }
                .padding(theme.layout.spacingMD)
            }
            .apsisObservatoryCanvas(style: .archivalDraft, configuration: .quietEditorial, ignoresSafeArea: true)
            .navigationTitle("Study Dossier Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        viewModel.isDossierSheetPresented = false
                    }
                    .foregroundStyle(theme.colors.accentCyanReadable)
                }
            }
        }
    }

    private func copyButton(markdown: String) -> some View {
        Button {
            #if canImport(UIKit)
            UIPasteboard.general.string = markdown
            #endif
            copiedDossierToast = true
        } label: {
            Text("Copy Markdown")
                .font(.system(.subheadline, design: .default, weight: .medium))
                .foregroundStyle(theme.colors.inkPrimary)
                .frame(maxWidth: .infinity)
                .apsisTactileControlChrome(theme: theme, isCapsule: true)
        }
        .buttonStyle(.plain)
    }

    private func shareLink(markdown: String) -> some View {
        let goldFill = theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable
        return ShareLink(
            item: markdown,
            subject: Text("Apsis Observatory Study Dossier"),
            message: Text("Feynman Orbital & Optics Observatory Mastery Report")
        ) {
            Label("Share Markdown", systemImage: "square.and.arrow.up")
                .font(.system(.subheadline, design: .default, weight: .semibold))
                .foregroundStyle(theme.colors.onAccentInk)
                .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                .background(Capsule(style: .continuous).fill(goldFill))
        }
        .buttonStyle(.plain)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10.0) {
            Image(systemName: "bolt.trianglebadge.exclamationmark.fill")
                .foregroundStyle(theme.colors.semanticCoralReadable)
            VStack(alignment: .leading, spacing: 2.0) {
                Text("RECALL DASHBOARD ERROR")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticCoralReadable)
                Text(message)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4.0)
            Button("Reload") {
                Task { await viewModel.loadDashboard() }
            }
            .font(.system(.caption, design: .default, weight: .semibold))
            .foregroundStyle(theme.colors.accentCyanReadable)
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(
            tone: .primary,
            showCornerTicks: false,
            accentBorderColor: theme.colors.semanticCoral.opacity(0.48)
        )
    }
}
