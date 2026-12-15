import Foundation
import SwiftUI

/// 【职责说明】：渲染费曼第 1 阶段直觉押注卡片，包含情境前提、4 项物理假说选项、4 档元认知信心选择器、不可逆锁定按钮与押注后真相对照揭晓面板。
/// 【设计模式】：展示组合视图模式（Composite Pedagogy Stage View）。
/// 【设计原则】：遵循单一职责原则(SRP)、反同质化视觉规范与无障碍自适应布局原则（适配 393pt iPhone 与 iPad 双栏）。
public struct IntuitionBetCardView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let lesson: FeynmanLesson
    @Binding private var pendingOptionID: String?
    @Binding private var pendingConfidencePercent: Int
    private let isLocked: Bool
    private let revealSummary: FeynmanPredictionRevealSummary?
    private let canAdvanceToSimulation: Bool
    private let isBusy: Bool
    private let onLockPrediction: (String, Int) -> Void
    private let onProceedToSimulation: () -> Void

    /// 【业务意图】：构建第 1 阶段直觉押注交互工作卡片。
    /// 【边界条件】：押注一旦锁定，选项与信心选择立即转为只读态并解锁对照揭晓卡；未选选项前锁定按钮保持禁用。
    /// 【副作用说明】：交互动作通过回调委托给视图模型执行领域状态变更。
    public init(
        lesson: FeynmanLesson,
        pendingOptionID: Binding<String?>,
        pendingConfidencePercent: Binding<Int>,
        isLocked: Bool,
        revealSummary: FeynmanPredictionRevealSummary?,
        canAdvanceToSimulation: Bool,
        isBusy: Bool,
        onLockPrediction: @escaping (String, Int) -> Void,
        onProceedToSimulation: @escaping () -> Void
    ) {
        self.lesson = lesson
        self._pendingOptionID = pendingOptionID
        self._pendingConfidencePercent = pendingConfidencePercent
        self.isLocked = isLocked
        self.revealSummary = revealSummary
        self.canAdvanceToSimulation = canAdvanceToSimulation
        self.isBusy = isBusy
        self.onLockPrediction = onLockPrediction
        self.onProceedToSimulation = onProceedToSimulation
    }

    /// 渲染问题情境、4 张可交互物理假说卡片、信心校准选择器及锁定后的直觉对照解析。
    ///
    /// - 【业务意图】：强迫学习者在触碰实验台参数前明确押注自己的心理模型与把握度，根除事后诸葛亮偏见。
    /// - 【边界条件】：在 393pt 窄屏上信心按钮网格自动从 4 列流转为 2x2 网格，确保触控面积 >= 44pt 且无文本截断。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            stageQuestionCard
            hypothesisOptionsSection
            confidenceSelectorSection

            if isLocked, let revealSummary {
                postLockRevealSection(revealSummary)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            } else {
                lockPredictionActionBar
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.86), value: isLocked)
    }

    // MARK: - 情境描述与题干

    private var stageQuestionCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: "sparkles.rectangle.stack")
                    .font(.system(size: 13.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentGoldReadable)

                Text("STAGE 1 · INTUITION BET")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)

                Spacer()

                Text(isLocked ? "LOCKED" : "BEFORE CONTROLS")
                    .apsisTextStyle(
                        .badgeCounter,
                        color: isLocked ? theme.colors.semanticEmeraldReadable : theme.colors.inkMuted,
                        clampDynamicType: true
                    )
                    .padding(.horizontal, 8.0)
                    .padding(.vertical, 3.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }
            }

            Text(lesson.intuitionBet.question)
                .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)

            HStack(alignment: .top, spacing: theme.layout.spacingXS) {
                Image(systemName: "scope")
                    .font(.system(size: 13.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .padding(.top, 2.0)

                Text(lesson.intuitionBet.scenarioContext)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
            }
            .padding(theme.layout.spacingSM)
            .apsisInstrumentBezel(tone: .recessed, showCornerTicks: false)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - 4 项物理假说卡片

    private var hypothesisOptionsSection: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("CHOOSE YOUR HYPOTHESIS")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            VStack(spacing: theme.layout.spacingSM) {
                ForEach(lesson.intuitionBet.options) { option in
                    hypothesisOptionCard(option)
                }
            }
        }
    }

    private func hypothesisOptionCard(_ option: IntuitionBetOption) -> some View {
        let isSelected = (revealSummary?.selectedOption.id ?? pendingOptionID) == option.id
        let visual = optionCardVisualState(option: option, isSelected: isSelected)

        return Button {
            guard !isLocked else { return }
            pendingOptionID = option.id
        } label: {
            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                HStack(alignment: .top, spacing: theme.layout.spacingSM) {
                    optionLetterBadge(option.id, visual: visual)

                    VStack(alignment: .leading, spacing: 4.0) {
                        HStack(spacing: theme.layout.spacingXS) {
                            Text(option.title)
                                .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                                .multilineTextAlignment(.leading)

                            Spacer(minLength: 4.0)

                            if let statusBadge = visual.statusPill {
                                Text(statusBadge)
                                    .apsisTextStyle(.badgeCounter, color: visual.readableTint, clampDynamicType: true)
                                    .padding(.horizontal, 7.0)
                                    .padding(.vertical, 3.0)
                                    .background {
                                        Capsule(style: .continuous)
                                            .fill(visual.vividTint.opacity(theme.isDark ? 0.22 : 0.14))
                                    }
                            }
                        }

                        if isLocked {
                            Text(option.rationale)
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                                .multilineTextAlignment(.leading)

                            if let tag = option.misconceptionTag, !option.isCorrectHypothesis {
                                Text("MISCONCEPTION: \(humanizeMisconceptionTag(tag))")
                                    .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticCoralReadable, clampDynamicType: true)
                                    .padding(.top, 2.0)
                            }
                        }
                    }
                }
            }
            .padding(theme.layout.spacingMD)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .apsisInstrumentBezel(
                tone: isSelected ? .overlay : .elevated,
                showCornerTicks: isSelected,
                accentBorderColor: visual.borderTint
            )
            .apsisGlow(
                color: visual.vividTint,
                isActive: visual.showsGlow,
                intensity: .subtle,
                cornerRadius: theme.layout.radiusCard
            )
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!isLocked)
        .accessibilityLabel("Option \(option.id): \(option.title)")
        .accessibilityAddTraits(
            isSelected
                ? (isLocked ? [.isSelected, .isStaticText] : [.isSelected])
                : (isLocked ? [.isStaticText] : [])
        )
        .accessibilityIdentifier("apsis.feynman.betOption.\(option.id)")
    }

    private func optionLetterBadge(_ letter: String, visual: OptionVisualStyle) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                .fill(visual.badgeBackground)
                .frame(width: 30.0, height: 30.0)
                .overlay {
                    RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                        .strokeBorder(visual.borderTint ?? theme.colors.borderHairline, lineWidth: 1.0)
                }

            Text(letter)
                .apsisTextStyle(.badgeCounter, color: visual.badgeTextColor, clampDynamicType: true)
        }
    }

    // MARK: - 自信度校准选择器

    private var confidenceSelectorSection: some View {
        let activeOption = FeynmanConfidenceOption.standardChoices.first { $0.percent == pendingConfidencePercent }
            ?? FeynmanConfidenceOption.standardChoices[2]

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("CONFIDENCE CALIBRATION")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

                Spacer()

                Text("\(activeOption.percent)% · \(activeOption.calibrationTierTitle.uppercased())")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
            }

            let columns = Array(
                repeating: GridItem(.flexible(), spacing: theme.layout.spacingXS),
                count: horizontalSizeClass == .compact ? 2 : 4
            )
            LazyVGrid(
                columns: columns,
                spacing: theme.layout.spacingXS
            ) {
                ForEach(FeynmanConfidenceOption.standardChoices) { choice in
                    confidencePillButton(choice)
                }
            }

            Text(activeOption.stakeCaption)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)

            FeynmanBrierRiskCurveView(
                selectedConfidencePercent: revealSummary?.confidencePercent ?? pendingConfidencePercent,
                lockedWasCorrect: revealSummary?.wasCorrect
            )
            .padding(.top, 4.0)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func confidencePillButton(_ choice: FeynmanConfidenceOption) -> some View {
        let isSelected = pendingConfidencePercent == choice.percent
        return Button {
            guard !isLocked else { return }
            pendingConfidencePercent = choice.percent
        } label: {
            VStack(spacing: 2.0) {
                Text(choice.badgeLabel)
                    .apsisTextStyle(
                        .telemetryValue,
                        color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                        clampDynamicType: true
                    )

                Text(choice.calibrationTierTitle)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(isSelected ? theme.colors.onAccentInk.opacity(0.9) : theme.colors.inkMuted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .padding(.horizontal, 8.0)
            .padding(.vertical, 6.0)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(
                        isSelected
                            ? (theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
                            : theme.colors.surfacePrimary
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(
                        isSelected ? theme.colors.accentGold : theme.colors.borderHairline,
                        lineWidth: theme.layout.hairlineWidth
                    )
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!isLocked)
        .accessibilityAddTraits(
            isSelected
                ? (isLocked ? [.isSelected, .isStaticText] : [.isSelected])
                : (isLocked ? [.isStaticText] : [])
        )
        .accessibilityLabel("\(choice.percent) percent confidence, \(choice.calibrationTierTitle)")
        .accessibilityIdentifier("apsis.feynman.confidence.\(choice.percent)")
    }

    // MARK: - 锁定押注操作与押注后真相揭示对比

    private var lockPredictionActionBar: some View {
        let canCommit = pendingOptionID != nil && !isBusy
        return Button {
            guard canCommit, let optionID = pendingOptionID else { return }
            onLockPrediction(optionID, pendingConfidencePercent)
        } label: {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 14.0, weight: .semibold))

                Text(pendingOptionID == nil ? "Select a Hypothesis Above to Lock Bet" : "Lock Bet at \(pendingConfidencePercent)% Confidence")
                    .font(.system(.subheadline, design: .default, weight: .semibold))
            }
            .foregroundStyle(canCommit ? theme.colors.onAccentInk : theme.colors.inkSecondary)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget + 4.0)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(
                        canCommit
                            ? (theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
                            : theme.colors.surfacePrimary
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(theme.colors.borderHairline, lineWidth: canCommit ? 0.0 : theme.layout.hairlineWidth)
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(canCommit)
        .accessibilityAddTraits(canCommit ? [] : [.isStaticText])
        .accessibilityIdentifier("apsis.feynman.lockPredictionButton")
    }

    private func postLockRevealSection(_ summary: FeynmanPredictionRevealSummary) -> some View {
        let accentColor = summary.wasCorrect ? theme.colors.semanticEmerald : theme.colors.semanticCoral
        let readableAccent = summary.wasCorrect ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: summary.wasCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 16.0, weight: .semibold))
                    .foregroundStyle(readableAccent)

                Text(summary.wasCorrect ? "INTUITION CONFIRMED" : "PRODUCTIVE MISCONCEPTION EXPOSED")
                    .apsisTextStyle(.telemetryAxis, color: readableAccent, clampDynamicType: true)

                Spacer()

                Text("BET \(summary.confidencePercent)%")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
            }

            Text(summary.calibrationFeedback)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)

            FeynmanAdaptivePairStack(horizontalAlignment: .top, spacing: theme.layout.spacingSM) {
                contrastColumn(
                    eyebrow: "YOUR LOCKED BET · \(summary.selectedOption.id)",
                    headline: summary.selectedOption.title,
                    body: summary.selectedOption.rationale,
                    tone: summary.wasCorrect ? .emerald : .coral
                )
            } trailing: {
                contrastColumn(
                    eyebrow: "PHYSICAL TRUTH · \(summary.correctOption.id)",
                    headline: summary.correctOption.title,
                    body: summary.physicalTruthExplanation,
                    tone: .emerald
                )
            }

            if canAdvanceToSimulation {
                FeynmanStageAdvanceButton(
                    title: "Proceed to 2. Live Simulation",
                    tone: .cyan,
                    accessibilityIdentifier: "apsis.feynman.proceedToSimulationButton",
                    action: onProceedToSimulation
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .overlay,
            showCornerTicks: true,
            accentBorderColor: accentColor.opacity(0.65)
        )
    }

    private func contrastColumn(
        eyebrow: String,
        headline: String,
        body: String,
        tone: TelemetryTone
    ) -> some View {
        let colors = tone.colorPair(in: theme)
        return VStack(alignment: .leading, spacing: 6.0) {
            Text(eyebrow)
                .apsisTextStyle(.telemetryAxis, color: colors.readable, clampDynamicType: true)

            Text(headline)
                .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)

            Text(body)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
        }
        .padding(theme.layout.spacingSM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .apsisInstrumentBezel(
            tone: .recessed,
            cornerRadius: theme.layout.radiusControl,
            showCornerTicks: false,
            accentBorderColor: colors.vivid.opacity(0.42)
        )
    }

    // MARK: - 选项视觉状态计算辅助

    /// 【职责说明】：封装阶段一押注选项卡片在未锁定、已锁定与正解揭示态下的统一视觉样式令牌。
    /// 【设计模式】：表现层样式值对象（Option Style DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct OptionVisualStyle {
        let borderTint: Color?
        let vividTint: Color
        let readableTint: Color
        let badgeBackground: Color
        let badgeTextColor: Color
        let statusPill: String?
        let showsGlow: Bool
    }

    private func optionCardVisualState(option: IntuitionBetOption, isSelected: Bool) -> OptionVisualStyle {
        if isLocked {
            if option.isCorrectHypothesis {
                return OptionVisualStyle(
                    borderTint: theme.colors.semanticEmerald,
                    vividTint: theme.colors.semanticEmerald,
                    readableTint: theme.colors.semanticEmeraldReadable,
                    badgeBackground: theme.colors.semanticEmerald.opacity(theme.isDark ? 0.25 : 0.16),
                    badgeTextColor: theme.colors.semanticEmeraldReadable,
                    statusPill: isSelected ? "YOUR PICK · VERIFIED" : "PHYSICAL TRUTH",
                    showsGlow: true
                )
            }
            if isSelected {
                return OptionVisualStyle(
                    borderTint: theme.colors.semanticCoral,
                    vividTint: theme.colors.semanticCoral,
                    readableTint: theme.colors.semanticCoralReadable,
                    badgeBackground: theme.colors.semanticCoral.opacity(theme.isDark ? 0.25 : 0.16),
                    badgeTextColor: theme.colors.semanticCoralReadable,
                    statusPill: "YOUR PICK · MISCONCEPTION",
                    showsGlow: false
                )
            }
            return OptionVisualStyle(
                borderTint: nil,
                vividTint: theme.colors.inkMuted,
                readableTint: theme.colors.inkMuted,
                badgeBackground: theme.colors.surfacePrimary,
                badgeTextColor: theme.colors.inkMuted,
                statusPill: nil,
                showsGlow: false
            )
        }

        if isSelected {
            return OptionVisualStyle(
                borderTint: theme.colors.accentGold,
                vividTint: theme.colors.accentGold,
                readableTint: theme.colors.accentGoldReadable,
                badgeBackground: theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable,
                badgeTextColor: theme.colors.onAccentInk,
                statusPill: "SELECTED",
                showsGlow: true
            )
        }

        return OptionVisualStyle(
            borderTint: nil,
            vividTint: theme.colors.inkSecondary,
            readableTint: theme.colors.inkSecondary,
            badgeBackground: theme.colors.surfacePrimary,
            badgeTextColor: theme.colors.inkPrimary,
            statusPill: nil,
            showsGlow: false
        )
    }

    private func humanizeMisconceptionTag(_ raw: String) -> String {
        raw.replacingOccurrences(of: "_", with: " ").capitalized
    }
}

/// 【职责说明】：渲染费曼第 2 阶段交互仿真桥接台，包含定量验收目标读数、按学科域动态绘制的矢量物理微缩示意图、一键直达实验台入口及仿真验收控制。
/// 【设计模式】：展示组合视图模式 + 策略驱动矢量绘布（Schematic Canvas Renderer）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与跨实验台迪米特解耦原则。
public struct SimulationBridgeStageView: View {
    @Environment(\.apsisTheme) private var theme

    private let lesson: FeynmanLesson
    private let studyExtension: LessonStudyExtension?
    private let schematicSpec: FeynmanSimulationSchematicSpec
    private let simulationRunCount: Int
    private let isSimulationVerified: Bool
    private let canAdvanceToFault: Bool
    private let isBusy: Bool
    private let revealedDerivationSteps: Int
    private let onOpenWorkbench: (ObservatorySectionRoute, String) -> Void
    private let onVerifyAndAdvance: (Bool) -> Void
    private let onProceedToFault: () -> Void
    private let onRevealNextStep: () -> Void
    private let onRevealAllSteps: () -> Void

    /// 【业务意图】：构建第 2 阶段仿真实验桥接视图。
    /// 【边界条件】：通过 `onOpenWorkbench` 闭包通知宿主切换到对应的轨道、天球或光学工作台并注入课程种子。
    /// 【副作用说明】：按钮点击仅触发外层视图模型动作或路由回调。
    public init(
        lesson: FeynmanLesson,
        studyExtension: LessonStudyExtension?,
        schematicSpec: FeynmanSimulationSchematicSpec,
        simulationRunCount: Int,
        isSimulationVerified: Bool,
        canAdvanceToFault: Bool,
        isBusy: Bool,
        revealedDerivationSteps: Int,
        onOpenWorkbench: @escaping (ObservatorySectionRoute, String) -> Void,
        onVerifyAndAdvance: @escaping (Bool) -> Void,
        onProceedToFault: @escaping () -> Void,
        onRevealNextStep: @escaping () -> Void,
        onRevealAllSteps: @escaping () -> Void
    ) {
        self.lesson = lesson
        self.studyExtension = studyExtension
        self.schematicSpec = schematicSpec
        self.simulationRunCount = simulationRunCount
        self.isSimulationVerified = isSimulationVerified
        self.canAdvanceToFault = canAdvanceToFault
        self.isBusy = isBusy
        self.revealedDerivationSteps = revealedDerivationSteps
        self.onOpenWorkbench = onOpenWorkbench
        self.onVerifyAndAdvance = onVerifyAndAdvance
        self.onProceedToFault = onProceedToFault
        self.onRevealNextStep = onRevealNextStep
        self.onRevealAllSteps = onRevealAllSteps
    }

    /// 渲染量化目标读数卡、矢量微缩物理示意图、工作台直达按钮以及随附定量演算步骤预览。
    ///
    /// - 【业务意图】：将抽象物理目标与实时交互工作台无缝衔接，并提供随手可检视的几何图解。
    /// - 【边界条件】：窄屏上遥测胶囊与动作按钮通过 `ViewThatFits` 自动重排，防止文字省略。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            verificationTargetCard
            schematicPreviewCard
            workbenchActionCard

            if let studyExtension {
                workedDerivationCard(studyExtension)
            }
        }
    }

    // MARK: - 定量验收目标卡

    private var verificationTargetCard: some View {
        let statusTone: TelemetryTone = isSimulationVerified ? .emerald : .gold
        let statusColors = statusTone.colorPair(in: theme)

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: lesson.simulationSeed.workbenchTarget.systemSymbolName)
                    .font(.system(size: 14.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)

                Text("STAGE 2 · LIVE SIMULATION BRIDGE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)

                Spacer()

                HStack(spacing: 5.0) {
                    Circle()
                        .fill(statusColors.vivid)
                        .frame(width: 6.0, height: 6.0)
                    Text(isSimulationVerified ? "VERIFIED · \(simulationRunCount) RUNS" : "PENDING · \(simulationRunCount) RUNS")
                        .apsisTextStyle(.badgeCounter, color: statusColors.readable, clampDynamicType: true)
                }
                .padding(.horizontal, 8.0)
                .padding(.vertical, 3.0)
                .background {
                    Capsule(style: .continuous)
                        .fill(theme.colors.surfacePrimary)
                }
            }

            Text(lesson.simulationSeed.verificationGoalDescription)
                .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)

            FeynmanAdaptivePairStack {
                TelemetryReadoutBadge(
                    label: "Workbench",
                    value: lesson.simulationSeed.workbenchTarget.displayTitle,
                    tone: .cyan,
                    systemImage: lesson.simulationSeed.workbenchTarget.systemSymbolName
                )
            } trailing: {
                TelemetryReadoutBadge(
                    label: "Target Gate",
                    value: verificationPredicateReadout(lesson.simulationSeed.verificationKind),
                    tone: statusTone,
                    systemImage: isSimulationVerified ? "checkmark.circle.fill" : "target"
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: true,
            accentBorderColor: isSimulationVerified ? theme.colors.semanticEmerald.opacity(0.55) : nil
        )
    }

    // MARK: - 矢量物理微缩示意图

    private var schematicPreviewCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("INSTRUMENT SCHEMATIC PREVIEW")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)
                Spacer()
                Text(schematicSpec.diagramBadge)
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            }

            SimulationSchematicPreviewCanvas(spec: schematicSpec)
                .frame(height: 196.0)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }

            if !schematicSpec.telemetryItems.isEmpty {
                LazyVGrid(
                    columns: [
                        GridItem(.adaptive(minimum: 148.0), spacing: theme.layout.spacingXS)
                    ],
                    alignment: .leading,
                    spacing: theme.layout.spacingXS
                ) {
                    ForEach(schematicSpec.telemetryItems) { item in
                        TelemetryReadoutBadge(item: item)
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - 一键打开工作台与仿真验收操纵区

    private var workbenchActionCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Button {
                onOpenWorkbench(lesson.simulationSeed.workbenchTarget, lesson.id)
            } label: {
                HStack(spacing: theme.layout.spacingSM) {
                    Image(systemName: lesson.simulationSeed.workbenchTarget.systemSymbolName)
                        .font(.system(size: 16.0, weight: .bold))

                    VStack(alignment: .leading, spacing: 2.0) {
                        Text("Open Interactive Workbench")
                            .font(.system(.subheadline, design: .default, weight: .bold))
                        Text("Load preset '\(lesson.simulationSeed.presetIdentifier)' in \(lesson.simulationSeed.workbenchTarget.displayTitle)")
                            .font(.system(.caption, design: .default, weight: .medium))
                            .opacity(0.86)
                            .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: "arrow.up.right.circle.fill")
                        .font(.system(size: 19.0))
                }
                .foregroundStyle(theme.colors.onAccentInk)
                .padding(.horizontal, theme.layout.spacingMD)
                .padding(.vertical, 10.0)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 54.0)
                .background {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.feynman.openInteractiveWorkbench")

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    logRunButton
                    verifySimulationButton
                }
                VStack(spacing: theme.layout.spacingXS) {
                    verifySimulationButton
                    logRunButton
                }
            }

            if canAdvanceToFault {
                FeynmanStageAdvanceButton(
                    title: "Proceed to 3. Fault Autopsy",
                    tone: .emerald,
                    accessibilityIdentifier: "apsis.feynman.proceedToFaultButton",
                    action: onProceedToFault
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var logRunButton: some View {
        Button {
            guard !isBusy else { return }
            onVerifyAndAdvance(false)
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: "waveform.badge.plus")
                Text("Log Trial Run")
            }
            .font(.system(.subheadline, design: .default, weight: .medium))
            .foregroundStyle(isBusy ? theme.colors.inkSecondary : theme.colors.inkPrimary)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .apsisTactileControlChrome(theme: theme)
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!isBusy)
        .accessibilityAddTraits(isBusy ? [.isStaticText] : [])
        .accessibilityIdentifier("apsis.feynman.logSimulationTrial")
    }

    private var verifySimulationButton: some View {
        Button {
            guard !isBusy else { return }
            onVerifyAndAdvance(true)
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: "checkmark.shield.fill")
                Text(isSimulationVerified ? "Re-Verify & Advance" : "Verify Goal & Advance")
            }
            .font(.system(.subheadline, design: .default, weight: .semibold))
            .foregroundStyle(theme.colors.onAccentInk)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!isBusy)
        .accessibilityAddTraits(isBusy ? [.isStaticText] : [])
        .accessibilityIdentifier("apsis.feynman.verifySimulationButton")
    }

    // MARK: - 伴生定量演算探索卡片

    private func workedDerivationCard(_ ext: LessonStudyExtension) -> some View {
        let totalSteps = ext.derivationSteps.count
        let visibleCount = min(max(1, revealedDerivationSteps), max(1, totalSteps))
        let stepsToDisplay = Array(ext.derivationSteps.prefix(visibleCount))

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("QUANTITATIVE WORKED EXAMPLE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                Spacer()
                Text("\(visibleCount)/\(totalSteps) STEPS")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkMuted, clampDynamicType: true)
            }

            Text(ext.workedProblemPrompt)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)

            VStack(spacing: theme.layout.spacingXS) {
                ForEach(stepsToDisplay) { step in
                    VStack(alignment: .leading, spacing: 4.0) {
                        HStack(spacing: 6.0) {
                            Text("STEP \(step.stepNumber)")
                                .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                            Text(step.expression)
                                .apsisTextStyle(.equationFormula, color: theme.colors.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Text(step.narrative)
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                    }
                    .padding(theme.layout.spacingSM)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
                }
            }

            if visibleCount >= totalSteps {
                HStack(alignment: .top, spacing: 6.0) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(theme.colors.semanticEmeraldReadable)
                    Text(ext.quantitativeResultSummary)
                        .apsisTextStyle(.captionMeta, color: theme.colors.semanticEmeraldReadable)
                }
                .padding(.top, 2.0)
            } else {
                HStack(spacing: theme.layout.spacingXS) {
                    Button(action: onRevealNextStep) {
                        Text("Reveal Step \(visibleCount + 1)")
                            .font(.system(.caption, design: .default, weight: .semibold))
                            .foregroundStyle(theme.colors.accentCyanReadable)
                            .padding(.horizontal, 12.0)
                            .frame(minHeight: theme.layout.minimumTouchTarget)
                            .apsisTactileControlChrome(theme: theme, isCapsule: true)
                    }
                    .buttonStyle(.plain)

                    Button(action: onRevealAllSteps) {
                        Text("Show Full Derivation")
                            .font(.system(.caption, design: .default, weight: .medium))
                            .foregroundStyle(theme.colors.inkSecondary)
                            .padding(.horizontal, 12.0)
                            .frame(minHeight: theme.layout.minimumTouchTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func verificationPredicateReadout(_ kind: SimulationVerificationKind) -> String {
        switch kind {
        case let .orbitalEccentricityRange(minVal, maxVal):
            return String(format: "e ∈ [%.2f, %.2f]", minVal, maxVal)
        case let .orbitalSpeedRatio(ratio):
            return String(format: "v_p / v_a >= %.1f×", ratio)
        case let .transferTargetAltitude(targetKm, tolKm):
            return String(format: "%.0f ± %.0f km", targetKm, tolKm)
        case let .seasonalAltitudeSpan(spanDeg):
            return String(format: "ΔAlt >= %.1f°", spanDeg)
        case let .eclipseSeparationBelow(maxDeg):
            return String(format: "Node <= %.2f°", maxDeg)
        case let .opticalSpotRadiusBelow(maxMicrons):
            return String(format: "RMS <= %.1f µm", maxMicrons)
        case let .opticalChromaticShiftBelow(maxMM):
            return String(format: "Δf <= %.2f mm", maxMM)
        case let .interactiveExplorationRuns(minRuns):
            return ">= \(minRuns) Trial Runs"
        }
    }
}

/// 【职责说明】：依据 `FeynmanSimulationSchematicSpec` 在 `SwiftUI.Canvas` 上程序化绘制开普勒轨道、霍曼转移、日照斜射、月食本影与色散光学微缩示意图。
/// 【设计模式】：策略分派矢量画布组件（Strategy-Driven Vector Canvas）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯矢量无位图资源规范，确保在暗夜与白昼主题下锐利呈现。
public struct SimulationSchematicPreviewCanvas: View {
    @Environment(\.apsisTheme) private var theme

    private let spec: FeynmanSimulationSchematicSpec

    /// 【业务意图】：构建参数驱动的多学科矢量示意图画布。
    /// 【边界条件】：所有数学坐标随视图容器尺寸自适应缩放，杜绝溢出边界。
    /// 【副作用说明】：无副作用。
    public init(spec: FeynmanSimulationSchematicSpec) {
        self.spec = spec
    }

    /// 渲染带背景坐标网与游标刻度的精密学科矢量图解。
    ///
    /// - 【业务意图】：在第 2 阶段卡片内部直观预览待探索物理模型的几何形态。
    /// - 【边界条件】：自动适配暗夜深空发光线与白昼象牙工程线条。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            switch spec.visualKind {
            case .orbitalKepler:
                drawKeplerOrbit(in: &context, size: size)
            case .orbitalTransfer:
                drawHohmannTransfer(in: &context, size: size)
            case .orbitalEscape:
                drawEscapeParabola(in: &context, size: size)
            case .celestialSeasons:
                drawAxialSeasons(in: &context, size: size)
            case .celestialTidesOrEclipse:
                drawTidesAndUmbra(in: &context, size: size)
            case .celestialSkyDome:
                drawSkyDome(in: &context, size: size)
            case .opticsRefractive:
                drawRefractiveDoublet(in: &context, size: size)
            case .opticsReflectiveOrAiry:
                drawReflectiveParabolic(in: &context, size: size)
            }
        }
        .apsisObservatoryCanvas(style: canvasStyleForSpec, configuration: .quietEditorial, ignoresSafeArea: false)
        .apsisReticleScale(
            ReticleScaleConfiguration(
                range: 0.0...100.0,
                majorDivisions: 5,
                minorSubdivisions: 4,
                unitLabel: "%",
                edge: .bottom,
                showsBoundaryLabels: false,
                majorTickLength: 6.0
            )
        )
        .accessibilityHidden(true)
    }

    private var canvasStyleForSpec: ObservatoryCanvasStyle {
        switch spec.visualKind {
        case .orbitalKepler, .orbitalTransfer, .orbitalEscape:
            return .orbitalPolar
        case .celestialSeasons, .celestialTidesOrEclipse, .celestialSkyDome:
            return .celestialNight
        case .opticsRefractive, .opticsReflectiveOrAiry:
            return .opticalBench
        }
    }

    private func drawKeplerOrbit(in context: inout GraphicsContext, size: CGSize) {
        let e = min(max(spec.eccentricity, 0.02), 0.78)
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let a = min(size.width * 0.39, size.height * 0.42 / max(0.35, sqrt(1.0 - e * e)))
        let b = a * sqrt(1.0 - e * e)
        let c = a * e

        // 开普勒椭圆轨迹
        let ellipseRect = CGRect(x: center.x - a, y: center.y - b, width: a * 2.0, height: b * 2.0)
        context.stroke(Path(ellipseIn: ellipseRect), with: .color(theme.colors.orbitPathPrimary), lineWidth: 2.2)

        // 主焦点恒星/地球位置
        let focus = CGPoint(x: center.x - c, y: center.y)

        // 若偏心率较大则绘制两块等面积扫描扇区（展示开普勒第二定律）
        if e >= 0.25 {
            var periWedge = Path()
            periWedge.move(to: focus)
            periWedge.addLine(to: CGPoint(x: center.x - a * 0.94, y: center.y - b * 0.34))
            periWedge.addLine(to: CGPoint(x: center.x - a * 0.94, y: center.y + b * 0.34))
            periWedge.closeSubpath()
            context.fill(periWedge, with: .color(theme.colors.accentGold.opacity(0.18)))

            var apoWedge = Path()
            apoWedge.move(to: focus)
            apoWedge.addLine(to: CGPoint(x: center.x + a * 0.97, y: center.y - b * 0.14))
            apoWedge.addLine(to: CGPoint(x: center.x + a * 0.97, y: center.y + b * 0.14))
            apoWedge.closeSubpath()
            context.fill(apoWedge, with: .color(theme.colors.accentCyan.opacity(0.18)))
        }

        // 长轴参考线与双焦点
        var axis = Path()
        axis.move(to: CGPoint(x: center.x - a - 10.0, y: center.y))
        axis.addLine(to: CGPoint(x: center.x + a + 10.0, y: center.y))
        context.stroke(axis, with: .color(theme.colors.gridReticle), style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0]))

        let halo = CGRect(x: focus.x - 14.0, y: focus.y - 14.0, width: 28.0, height: 28.0)
        context.fill(Path(ellipseIn: halo), with: .color(theme.colors.accentGold.opacity(0.24)))
        let bodyRect = CGRect(x: focus.x - 6.5, y: focus.y - 6.5, width: 13.0, height: 13.0)
        context.fill(Path(ellipseIn: bodyRect), with: .color(theme.colors.accentGold))

        // 飞行器位置与切向速度向量
        let theta = 0.65
        let craft = CGPoint(x: center.x + cos(theta) * a, y: center.y - sin(theta) * b)
        let tangentDx = -sin(theta) * a
        let tangentDy = -cos(theta) * b
        let mag = max(1.0, hypot(tangentDx, tangentDy))
        let arrowTip = CGPoint(x: craft.x + (tangentDx / mag) * 28.0, y: craft.y + (tangentDy / mag) * 28.0)

        var velocityVec = Path()
        velocityVec.move(to: craft)
        velocityVec.addLine(to: arrowTip)
        context.stroke(velocityVec, with: .color(theme.colors.accentCyan), lineWidth: 2.0)

        let craftRect = CGRect(x: craft.x - 4.5, y: craft.y - 4.5, width: 9.0, height: 9.0)
        context.fill(Path(ellipseIn: craftRect), with: .color(theme.colors.inkPrimary))
    }

    private func drawHohmannTransfer(in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let rOuter = min(size.width * 0.39, size.height * 0.41)
        let rInner = rOuter * 0.36

        // 内轨与外轨同心圆
        let innerRect = CGRect(x: center.x - rInner, y: center.y - rInner, width: rInner * 2.0, height: rInner * 2.0)
        let outerRect = CGRect(x: center.x - rOuter, y: center.y - rOuter, width: rOuter * 2.0, height: rOuter * 2.0)
        context.stroke(Path(ellipseIn: innerRect), with: .color(theme.colors.accentCyan.opacity(0.75)), lineWidth: 1.6)
        context.stroke(Path(ellipseIn: outerRect), with: .color(theme.colors.semanticEmerald.opacity(0.8)), lineWidth: 1.8)

        // 霍曼半椭圆转移弧
        let aTrans = (rInner + rOuter) * 0.5
        let bTrans = sqrt(rInner * rOuter)
        let transCenter = CGPoint(x: center.x + (rOuter - rInner) * 0.5, y: center.y)
        let transRect = CGRect(x: transCenter.x - aTrans, y: transCenter.y - bTrans, width: aTrans * 2.0, height: bTrans * 2.0)
        context.stroke(
            Path(ellipseIn: transRect),
            with: .color(theme.colors.orbitPathTransfer),
            style: StrokeStyle(lineWidth: 2.2, dash: [6.0, 4.0])
        )

        // 中心天体与两次点火节点
        let bodyRect = CGRect(x: center.x - 7.0, y: center.y - 7.0, width: 14.0, height: 14.0)
        context.fill(Path(ellipseIn: bodyRect), with: .color(theme.colors.accentGold))

        let burn1 = CGPoint(x: center.x - rInner, y: center.y)
        let burn2 = CGPoint(x: center.x + rOuter, y: center.y)
        for pt in [burn1, burn2] {
            let glow = CGRect(x: pt.x - 8.0, y: pt.y - 8.0, width: 16.0, height: 16.0)
            context.fill(Path(ellipseIn: glow), with: .color(theme.colors.accentGold.opacity(0.28)))
            let dot = CGRect(x: pt.x - 4.0, y: pt.y - 4.0, width: 8.0, height: 8.0)
            context.fill(Path(ellipseIn: dot), with: .color(theme.colors.accentGold))
        }
    }

    private func drawEscapeParabola(in context: inout GraphicsContext, size: CGSize) {
        let focus = CGPoint(x: size.width * 0.32, y: size.height * 0.52)
        let rCirc: CGFloat = min(size.width, size.height) * 0.19

        let circRect = CGRect(x: focus.x - rCirc, y: focus.y - rCirc, width: rCirc * 2.0, height: rCirc * 2.0)
        context.stroke(
            Path(ellipseIn: circRect),
            with: .color(theme.colors.accentCyan.opacity(0.7)),
            style: StrokeStyle(lineWidth: 1.5, dash: [4.0, 4.0])
        )

        var escapeCurve = Path()
        let p = rCirc * 1.4
        var first = true
        for step in -26...26 {
            let yOffset = CGFloat(step) * 3.1
            let xOffset = -(yOffset * yOffset) / (2.0 * p) + rCirc
            let pt = CGPoint(x: focus.x + xOffset, y: focus.y + yOffset)
            if first {
                escapeCurve.move(to: pt)
                first = false
            } else {
                escapeCurve.addLine(to: pt)
            }
        }
        context.stroke(escapeCurve, with: .color(theme.colors.accentGold), lineWidth: 2.3)

        let bodyRect = CGRect(x: focus.x - 7.0, y: focus.y - 7.0, width: 14.0, height: 14.0)
        context.fill(Path(ellipseIn: bodyRect), with: .color(theme.colors.accentCyan))
    }

    private func drawAxialSeasons(in context: inout GraphicsContext, size: CGSize) {
        let earthCenter = CGPoint(x: size.width * 0.60, y: size.height * 0.5)
        let earthRadius = min(size.width, size.height) * 0.27
        let tiltRad = min(max(spec.secondaryFactor, 5.0), 45.0) * .pi / 180.0

        // 平行太阳入射光束
        for idx in -2...2 {
            let y = earthCenter.y + CGFloat(idx) * (earthRadius * 0.38)
            var ray = Path()
            ray.move(to: CGPoint(x: size.width * 0.08, y: y))
            ray.addLine(to: CGPoint(x: earthCenter.x - cos(asin(min(0.95, abs(y - earthCenter.y) / earthRadius))) * earthRadius, y: y))
            context.stroke(ray, with: .color(theme.colors.accentGold.opacity(0.85)), lineWidth: 1.6)
        }

        // 地球圆盘与昼夜分界
        let earthRect = CGRect(x: earthCenter.x - earthRadius, y: earthCenter.y - earthRadius, width: earthRadius * 2.0, height: earthRadius * 2.0)
        context.fill(Path(ellipseIn: earthRect), with: .color(theme.colors.accentCyan.opacity(0.18)))
        context.stroke(Path(ellipseIn: earthRect), with: .color(theme.colors.accentCyan), lineWidth: 1.8)

        // 倾斜自转轴
        let axisLen = earthRadius * 1.32
        var spinAxis = Path()
        spinAxis.move(to: CGPoint(x: earthCenter.x - sin(tiltRad) * axisLen, y: earthCenter.y + cos(tiltRad) * axisLen))
        spinAxis.addLine(to: CGPoint(x: earthCenter.x + sin(tiltRad) * axisLen, y: earthCenter.y - cos(tiltRad) * axisLen))
        context.stroke(spinAxis, with: .color(theme.colors.inkPrimary), lineWidth: 1.6)

        // 垂直赤道线
        var equator = Path()
        equator.move(to: CGPoint(x: earthCenter.x - cos(tiltRad) * earthRadius, y: earthCenter.y - sin(tiltRad) * earthRadius))
        equator.addLine(to: CGPoint(x: earthCenter.x + cos(tiltRad) * earthRadius, y: earthCenter.y + sin(tiltRad) * earthRadius))
        context.stroke(equator, with: .color(theme.colors.semanticEmerald), style: StrokeStyle(lineWidth: 1.4, dash: [4.0, 3.0]))
    }

    private func drawTidesAndUmbra(in context: inout GraphicsContext, size: CGSize) {
        let earthCenter = CGPoint(x: size.width * 0.34, y: size.height * 0.5)
        let moonCenter = CGPoint(x: size.width * 0.72, y: size.height * 0.5)
        let earthR = min(size.width, size.height) * 0.14

        // 双峰潮汐椭球包裹层
        let bulgeRect = CGRect(x: earthCenter.x - earthR * 1.55, y: earthCenter.y - earthR * 1.15, width: earthR * 3.1, height: earthR * 2.3)
        context.fill(Path(ellipseIn: bulgeRect), with: .color(theme.colors.accentCyan.opacity(0.18)))
        context.stroke(Path(ellipseIn: bulgeRect), with: .color(theme.colors.accentCyan), lineWidth: 1.5)

        let earthRect = CGRect(x: earthCenter.x - earthR, y: earthCenter.y - earthR, width: earthR * 2.0, height: earthR * 2.0)
        context.fill(Path(ellipseIn: earthRect), with: .color(theme.colors.orbitPathPrimary))

        // 本影锥参考线
        var shadowCone = Path()
        shadowCone.move(to: CGPoint(x: earthCenter.x, y: earthCenter.y - earthR * 0.9))
        shadowCone.addLine(to: CGPoint(x: size.width * 0.94, y: earthCenter.y - earthR * 0.15))
        shadowCone.move(to: CGPoint(x: earthCenter.x, y: earthCenter.y + earthR * 0.9))
        shadowCone.addLine(to: CGPoint(x: size.width * 0.94, y: earthCenter.y + earthR * 0.15))
        context.stroke(shadowCone, with: .color(theme.colors.accentGold.opacity(0.65)), style: StrokeStyle(lineWidth: 1.2, dash: [4.0, 4.0]))

        let moonR = earthR * 0.38
        let moonRect = CGRect(x: moonCenter.x - moonR, y: moonCenter.y - moonR, width: moonR * 2.0, height: moonR * 2.0)
        context.fill(Path(ellipseIn: moonRect), with: .color(theme.colors.inkPrimary))
    }

    private func drawSkyDome(in context: inout GraphicsContext, size: CGSize) {
        let horizonY = size.height * 0.78
        let center = CGPoint(x: size.width * 0.5, y: horizonY)
        let domeR = min(size.width * 0.36, size.height * 0.60)

        var horizon = Path()
        horizon.move(to: CGPoint(x: center.x - domeR * 1.1, y: horizonY))
        horizon.addLine(to: CGPoint(x: center.x + domeR * 1.1, y: horizonY))
        context.stroke(horizon, with: .color(theme.colors.gridReticle), lineWidth: 1.5)

        var dome = Path()
        dome.addArc(center: center, radius: domeR, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        context.stroke(dome, with: .color(theme.colors.accentCyan), lineWidth: 1.8)

        // 天顶星轨弧线
        var starArc = Path()
        starArc.move(to: CGPoint(x: center.x - domeR * 0.85, y: horizonY - 8.0))
        starArc.addQuadCurve(
            to: CGPoint(x: center.x + domeR * 0.85, y: horizonY - 8.0),
            control: CGPoint(x: center.x + 14.0, y: horizonY - domeR * 1.18)
        )
        context.stroke(starArc, with: .color(theme.colors.accentGold), lineWidth: 2.0)

        let sunPt = CGPoint(x: center.x + domeR * 0.25, y: horizonY - domeR * 0.54)
        context.fill(Path(ellipseIn: CGRect(x: sunPt.x - 5.0, y: sunPt.y - 5.0, width: 10.0, height: 10.0)), with: .color(theme.colors.accentGold))
    }

    private func drawRefractiveDoublet(in context: inout GraphicsContext, size: CGSize) {
        let axisY = size.height * 0.5
        let lensX = size.width * 0.32
        let halfH = size.height * 0.34

        var opticalAxis = Path()
        opticalAxis.move(to: CGPoint(x: 16.0, y: axisY))
        opticalAxis.addLine(to: CGPoint(x: size.width - 16.0, y: axisY))
        context.stroke(opticalAxis, with: .color(theme.colors.gridReticle), style: StrokeStyle(lineWidth: 1.0, dash: [5.0, 4.0]))

        // 双胶合透镜轮廓
        let lensRect = CGRect(x: lensX - 10.0, y: axisY - halfH, width: 20.0, height: halfH * 2.0)
        let lensPath = Path(roundedRect: lensRect, cornerRadius: 9.0)
        context.fill(lensPath, with: .color(theme.colors.accentCyan.opacity(0.18)))
        context.stroke(lensPath, with: .color(theme.colors.accentCyan), lineWidth: 1.6)

        // 三波段色散光线汇聚至焦点
        let raySpec: [(Color, CGFloat)] = [
            (theme.colors.rayRed, size.width * 0.84),
            (theme.colors.rayGreen, size.width * 0.79),
            (theme.colors.rayBlue, size.width * 0.74)
        ]

        for (color, focusX) in raySpec {
            for sign in [-1.0, 1.0] {
                let yIn = axisY + CGFloat(sign) * halfH * 0.68
                var ray = Path()
                ray.move(to: CGPoint(x: 20.0, y: yIn))
                ray.addLine(to: CGPoint(x: lensX, y: yIn))
                ray.addLine(to: CGPoint(x: focusX, y: axisY))
                context.stroke(ray, with: .color(color.opacity(0.9)), lineWidth: 1.6)
            }
        }
    }

    private func drawReflectiveParabolic(in context: inout GraphicsContext, size: CGSize) {
        let axisY = size.height * 0.5
        let mirrorX = size.width * 0.76
        let focusX = size.width * 0.30
        let halfH = size.height * 0.36

        // 抛物面主镜曲线
        var mirror = Path()
        mirror.move(to: CGPoint(x: mirrorX - 14.0, y: axisY - halfH))
        mirror.addQuadCurve(
            to: CGPoint(x: mirrorX - 14.0, y: axisY + halfH),
            control: CGPoint(x: mirrorX + 12.0, y: axisY)
        )
        context.stroke(mirror, with: .color(theme.colors.accentCyan), lineWidth: 2.6)

        for frac in [-0.72, -0.38, 0.38, 0.72] {
            let hitY = axisY + CGFloat(frac) * halfH
            let sag = 10.0 * (1.0 - frac * frac)
            let hitPt = CGPoint(x: mirrorX - 14.0 + sag, y: hitY)
            var beam = Path()
            beam.move(to: CGPoint(x: 18.0, y: hitY))
            beam.addLine(to: hitPt)
            beam.addLine(to: CGPoint(x: focusX, y: axisY))
            context.stroke(beam, with: .color(theme.colors.accentGold.opacity(0.85)), lineWidth: 1.5)
        }

        // 艾里衍射焦点光斑环
        for r in [4.0, 8.5, 13.0] {
            let rect = CGRect(x: focusX - r, y: axisY - r, width: r * 2.0, height: r * 2.0)
            context.stroke(Path(ellipseIn: rect), with: .color(theme.colors.semanticEmerald.opacity(1.2 - r * 0.06)), lineWidth: 1.1)
        }
    }
}
