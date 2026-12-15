import Foundation
import SwiftUI

/// 【职责说明】：渲染费曼第 3 阶段“故意破坏与故障验尸”挑战界面，对比展示异常实测与标称期望遥测线索、参数偏差标尺、4 项根因修复决策、尝试反馈条与排障后深度物理解析。
/// 【设计模式】：展示组合视图模式（Composite Fault Autopsy Stage View）。
/// 【设计原则】：遵循单一职责原则(SRP)、反同质化仪器警戒美学与无障碍零截断布局原则。
public struct FaultAutopsyStageView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let challenge: LessonFaultChallenge
    private let isResolved: Bool
    private let selectedFixIndex: Int?
    private let ruledOutIndices: Set<Int>
    private let outcome: FaultDiagnosisOutcome?
    private let canAdvanceToTeachBack: Bool
    private let isBusy: Bool
    private let onSubmitFix: (Int) -> Void
    private let onProceedToTeachBack: () -> Void

    @State private var expandedClueIDs: Set<String> = []

    /// 【业务意图】：构建第 3 阶段故障验尸排查工作台视图。
    /// 【边界条件】：在尚未解决故障前严格隐藏 `postMortemExplanation` 防止剧透；已排查错项持续标记为已排除态。
    /// 【副作用说明】：本地状态仅管理遥测线索的推理提示折叠态。
    public init(
        challenge: LessonFaultChallenge,
        isResolved: Bool,
        selectedFixIndex: Int?,
        ruledOutIndices: Set<Int>,
        outcome: FaultDiagnosisOutcome?,
        canAdvanceToTeachBack: Bool,
        isBusy: Bool,
        onSubmitFix: @escaping (Int) -> Void,
        onProceedToTeachBack: @escaping () -> Void
    ) {
        self.challenge = challenge
        self.isResolved = isResolved
        self.selectedFixIndex = selectedFixIndex
        self.ruledOutIndices = ruledOutIndices
        self.outcome = outcome
        self.canAdvanceToTeachBack = canAdvanceToTeachBack
        self.isBusy = isBusy
        self.onSubmitFix = onSubmitFix
        self.onProceedToTeachBack = onProceedToTeachBack
    }

    /// 渲染异常报告头部、实测与标称并排对比遥测表、备选修复按钮组及排障物理解析揭示面板。
    ///
    /// - 【业务意图】：迫使学习者从反常物理现象逆推被违背的基础定律，防止死记硬背。
    /// - 【边界条件】：窄屏上通过 `ViewThatFits` 自动将遥测对比对切换为双列胶囊卡片，防止数值截断。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            incidentHeaderCard
            telemetryAnomalyTableCard
            candidateFixesSection

            if let outcome {
                attemptFeedbackBanner(outcome)
            }

            if isResolved {
                postMortemRevealCard
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.86), value: isResolved)
    }

    // MARK: - 故障警报与参数偏离标尺卡

    private var incidentHeaderCard: some View {
        let statusTone: TelemetryTone = isResolved ? .emerald : .coral
        let statusColors = statusTone.colorPair(in: theme)

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: isResolved ? "checkmark.shield.fill" : "wrench.and.screwdriver.fill")
                    .font(.system(size: 14.0, weight: .semibold))
                    .foregroundStyle(statusColors.readable)

                Text("STAGE 3 · FAULT AUTOPSY")
                    .apsisTextStyle(.telemetryAxis, color: statusColors.readable, clampDynamicType: true)

                Spacer()
            }

            Text(challenge.title)
                .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)

            Text(challenge.brokenSubsystemDescription)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)

            FaultDeviationMeterCanvas(
                parameterKey: challenge.brokenParameterKey,
                injectedValue: challenge.injectedValue,
                nominalValue: challenge.nominalValue,
                isResolved: isResolved
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: true,
            accentBorderColor: isResolved ? theme.colors.semanticEmerald.opacity(0.6) : nil
        )
        .apsisFaultBeacon(
            isActive: !isResolved,
            severity: .faultActive,
            cornerRadius: theme.layout.radiusCard,
            badgeLabel: isResolved ? nil : "FAULT ACTIVE"
        )
        .apsisGlow(
            color: theme.colors.semanticEmerald,
            isActive: isResolved,
            intensity: .subtle,
            cornerRadius: theme.layout.radiusCard
        )
    }

    // MARK: - 异常遥测对比表

    private var telemetryAnomalyTableCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("OBSERVED VS. EXPECTED TELEMETRY")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Spacer()
                Text("\(challenge.clues.count) CLUES")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
            }

            ViewThatFits(in: .horizontal) {
                // 宽裕布局：并排三列表头
                HStack(spacing: theme.layout.spacingSM) {
                    Text("CHANNEL")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("OBSERVED")
                        .frame(width: 148.0, alignment: .leading)
                    Text("EXPECTED")
                        .frame(width: 148.0, alignment: .leading)
                }
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                .padding(.horizontal, theme.layout.spacingSM)

                EmptyView()
            }

            VStack(spacing: theme.layout.spacingXS) {
                ForEach(challenge.clues) { clue in
                    clueComparisonRow(clue)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func clueComparisonRow(_ clue: FaultProbeClue) -> some View {
        let isExpanded = expandedClueIDs.contains(clue.id)

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: theme.layout.spacingSM) {
                    Text(clue.telemetryKey)
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    readingPill(
                        label: nil,
                        value: clue.observedReading,
                        tone: isResolved ? .neutral : .coral
                    )
                    .frame(width: 148.0, alignment: .leading)

                    readingPill(
                        label: nil,
                        value: clue.expectedReading,
                        tone: .emerald
                    )
                    .frame(width: 148.0, alignment: .leading)
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    Text(clue.telemetryKey)
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)

                    HStack(spacing: theme.layout.spacingXS) {
                        readingPill(
                            label: "OBSERVED",
                            value: clue.observedReading,
                            tone: isResolved ? .neutral : .coral
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)

                        readingPill(
                            label: "EXPECTED",
                            value: clue.expectedReading,
                            tone: .emerald
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

            Button {
                if isExpanded {
                    expandedClueIDs.remove(clue.id)
                } else {
                    expandedClueIDs.insert(clue.id)
                }
            } label: {
                HStack(spacing: 5.0) {
                    Image(systemName: isExpanded ? "lightbulb.fill" : "lightbulb")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text(isExpanded ? clue.clueHint : "Inspect Physical Clue Hint")
                        .font(.system(.caption, design: .default, weight: isExpanded ? .regular : .semibold))
                        .multilineTextAlignment(.leading)
                }
                .foregroundStyle(isExpanded ? theme.colors.inkSecondary : theme.colors.accentGoldReadable)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.feynman.faultClueHint.\(clue.id)")
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
    }

    private func readingPill(label: String?, value: String, tone: TelemetryTone) -> some View {
        let colors = tone.colorPair(in: theme)
        return VStack(alignment: .leading, spacing: 2.0) {
            if let label {
                Text(label)
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
            }
            Text(value)
                .apsisTextStyle(.telemetryValue, color: colors.readable, clampDynamicType: true)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 8.0)
        .padding(.vertical, 5.0)
        .background {
            RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                .fill(colors.vivid.opacity(theme.isDark ? 0.14 : 0.10))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                .strokeBorder(colors.vivid.opacity(0.35), lineWidth: 0.9)
        }
    }

    // MARK: - 4 项故障修复策略按钮

    private var candidateFixesSection: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("SELECT ROOT-CAUSE ENGINEERING FIX")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            VStack(spacing: theme.layout.spacingXS) {
                ForEach(Array(challenge.candidateFixes.enumerated()), id: \.offset) { index, fixTitle in
                    candidateFixButton(index: index, title: fixTitle)
                }
            }
        }
    }

    private func candidateFixButton(index: Int, title: String) -> some View {
        let isCorrectFix = isResolved && index == challenge.correctFixIndex
        let isRuledOut = ruledOutIndices.contains(index) && !isCorrectFix
        let isCurrentSelection = selectedFixIndex == index

        let borderTint: Color? = {
            if isCorrectFix { return theme.colors.semanticEmerald }
            if isRuledOut { return theme.colors.semanticCoral.opacity(0.65) }
            if isCurrentSelection { return theme.colors.accentCyan }
            return nil
        }()

        let badgeColor: Color = {
            if isCorrectFix { return theme.colors.semanticEmeraldReadable }
            if isRuledOut { return theme.colors.semanticCoralReadable }
            return theme.colors.accentCyanReadable
        }()

        return Button {
            guard !isResolved && !isBusy else { return }
            onSubmitFix(index)
        } label: {
            HStack(alignment: .center, spacing: theme.layout.spacingSM) {
                Text("FIX \(index + 1)")
                    .apsisTextStyle(.badgeCounter, color: badgeColor, clampDynamicType: true)
                    .padding(.horizontal, 8.0)
                    .padding(.vertical, 5.0)
                    .background {
                        RoundedRectangle(cornerRadius: 7.0, style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }

                Text(title)
                    .apsisTextStyle(.controlLabel, color: isRuledOut ? theme.colors.inkSecondary : theme.colors.inkPrimary)
                    .strikethrough(isRuledOut, color: theme.colors.semanticCoralReadable.opacity(0.7))
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 4.0)

                if isCorrectFix {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(theme.colors.semanticEmeraldReadable)
                } else if isRuledOut {
                    Text("RULED OUT")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticCoralReadable, clampDynamicType: true)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12.0, weight: .semibold))
                        .foregroundStyle(theme.colors.inkMuted)
                }
            }
            .padding(theme.layout.spacingMD)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: theme.layout.minimumTouchTarget + 4.0)
            .apsisInstrumentBezel(
                tone: isCorrectFix ? .overlay : .elevated,
                showCornerTicks: isCorrectFix,
                accentBorderColor: borderTint
            )
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!(isResolved || isBusy))
        .accessibilityAddTraits(
            isCorrectFix
                ? ((isResolved || isBusy) ? [.isSelected, .isStaticText] : [.isSelected])
                : ((isResolved || isBusy) ? [.isStaticText] : [])
        )
        .accessibilityLabel("Fix \(index + 1): \(title)")
        .accessibilityIdentifier("apsis.feynman.faultFix.\(index)")
    }

    // MARK: - 排查尝试反馈条与事后复盘真相揭晓

    private func attemptFeedbackBanner(_ outcome: FaultDiagnosisOutcome) -> some View {
        let tone: TelemetryTone = outcome.isCorrect ? .emerald : .coral
        let colors = tone.colorPair(in: theme)

        return HStack(alignment: .top, spacing: theme.layout.spacingSM) {
            Image(systemName: outcome.isCorrect ? "checkmark.circle.fill" : "exclamationmark.octagon.fill")
                .font(.system(size: 16.0, weight: .semibold))
                .foregroundStyle(colors.readable)

            VStack(alignment: .leading, spacing: 3.0) {
                HStack {
                    Text(outcome.isCorrect ? "NOMINAL PHYSICS RESTORED" : "HYPOTHESIS MISMATCH")
                        .apsisTextStyle(.telemetryAxis, color: colors.readable, clampDynamicType: true)
                    Spacer()
                    Text("ATTEMPTS: \(outcome.attempts)")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
                }

                Text(outcome.feedbackMessage)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .overlay,
            showCornerTicks: false,
            accentBorderColor: colors.vivid.opacity(0.6)
        )
        .accessibilityIdentifier("apsis.feynman.faultFeedbackBanner")
    }

    private var postMortemRevealCard: some View {
        let explanationText = outcome?.postMortemExplanation ?? challenge.postMortemExplanation
        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: "doc.text.magnifyingglass")
                    .foregroundStyle(theme.colors.semanticEmeraldReadable)
                Text("POST-MORTEM ROOT-CAUSE ANALYSIS")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticEmeraldReadable, clampDynamicType: true)
            }

            Text(explanationText)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)

            if canAdvanceToTeachBack {
                FeynmanStageAdvanceButton(
                    title: "Proceed to 4. Feynman Teach-Back",
                    tone: .emerald,
                    accessibilityIdentifier: "apsis.feynman.proceedToTeachBackButton",
                    action: onProceedToTeachBack
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: true,
            accentBorderColor: theme.colors.semanticEmerald.opacity(0.65)
        )
    }
}

/// 【职责说明】：绘制被注入故障参数与标称基准参数偏差幅度的精密横向游标仪器槽。
/// 【设计模式】：展示叶子组件模式（Presentational Gauge Canvas）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯矢量无位图绘制规范。
public struct FaultDeviationMeterCanvas: View {
    @Environment(\.apsisTheme) private var theme

    private let parameterKey: String
    private let injectedValue: Double
    private let nominalValue: Double
    private let isResolved: Bool

    /// 【业务意图】：构造故障参数偏差可视化卡尺槽。
    /// 【边界条件】：自动处理注入值与标称值正负对称或接近零值的坐标区间归一化。
    /// 【副作用说明】：无副作用。
    public init(
        parameterKey: String,
        injectedValue: Double,
        nominalValue: Double,
        isResolved: Bool
    ) {
        self.parameterKey = parameterKey
        self.injectedValue = injectedValue
        self.nominalValue = nominalValue
        self.isResolved = isResolved
    }

    /// 渲染标明注入偏差针、标称准星与修复后归位指针的精密参数偏差槽。
    ///
    /// - 【业务意图】：将第 3 阶段暗中窜改的物理参数抽象键具象为清晰偏离读数。
    /// - 【边界条件】：避免零跨度导致除零异常。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let minVal = min(injectedValue, nominalValue)
        let maxVal = max(injectedValue, nominalValue)
        let span = max(abs(maxVal - minVal), 0.5)
        let lowBound = minVal - span * 0.25
        let highBound = maxVal + span * 0.25

        VStack(alignment: .leading, spacing: 6.0) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text("SUBSYSTEM KEY: \(parameterKey)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    Spacer()
                    Text(isResolved ? String(format: "RESTORED %.2f", nominalValue) : String(format: "INJECTED %.2f vs NOMINAL %.2f", injectedValue, nominalValue))
                        .apsisTextStyle(
                            .badgeCounter,
                            color: isResolved ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable,
                            clampDynamicType: true
                        )
                }

                VStack(alignment: .leading, spacing: 2.0) {
                    Text("SUBSYSTEM KEY: \(parameterKey)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    Text(isResolved ? String(format: "RESTORED %.2f", nominalValue) : String(format: "INJECTED %.2f vs NOMINAL %.2f", injectedValue, nominalValue))
                        .apsisTextStyle(
                            .badgeCounter,
                            color: isResolved ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable,
                            clampDynamicType: true
                        )
                }
            }

            Canvas(rendersAsynchronously: false) { context, size in
                let totalSpan = max(highBound - lowBound, 1e-4)
                let padX: CGFloat = 14.0
                let trackW = max(size.width - padX * 2.0, 20.0)
                let midY = size.height * 0.44

                let nominalFrac = CGFloat((nominalValue - lowBound) / totalSpan)
                let injectedFrac = CGFloat((injectedValue - lowBound) / totalSpan)
                let nomX = padX + trackW * nominalFrac
                let injX = padX + trackW * injectedFrac

                // 底槽基准导轨
                var rail = Path()
                rail.move(to: CGPoint(x: padX, y: midY))
                rail.addLine(to: CGPoint(x: padX + trackW, y: midY))
                context.stroke(rail, with: .color(theme.colors.gridReticle), lineWidth: 3.0)

                // 偏差弧线段
                var deltaPath = Path()
                deltaPath.move(to: CGPoint(x: min(injX, nomX), y: midY))
                deltaPath.addLine(to: CGPoint(x: max(injX, nomX), y: midY))
                let deltaColor = isResolved ? theme.colors.semanticEmerald : theme.colors.semanticCoral
                context.stroke(deltaPath, with: .color(deltaColor.opacity(0.85)), lineWidth: 4.0)

                // 标称基准圆标
                let nomRect = CGRect(x: nomX - 6.0, y: midY - 6.0, width: 12.0, height: 12.0)
                context.fill(Path(ellipseIn: nomRect), with: .color(theme.colors.semanticEmerald))

                // 若未修复，突出闪烁故障注入偏离游标
                if !isResolved {
                    let injRect = CGRect(x: injX - 6.5, y: midY - 6.5, width: 13.0, height: 13.0)
                    context.fill(Path(ellipseIn: injRect), with: .color(theme.colors.semanticCoral))
                }
            }
            .frame(height: 36.0)
            .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
            .apsisReticleScale(
                ReticleScaleConfiguration(
                    range: lowBound...highBound,
                    majorDivisions: 4,
                    minorSubdivisions: 4,
                    unitLabel: "",
                    edge: .bottom,
                    showsBoundaryLabels: false,
                    majorTickLength: 5.0
                )
            )
        }
    }
}
