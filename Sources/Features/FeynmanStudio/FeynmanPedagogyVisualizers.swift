import Foundation
import SwiftUI

/// 【职责说明】：为一对水平控件或遥测胶囊提供自适应响应式容器，在宽屏横向并排而在 393pt 窄屏自动折叠为纵向对齐堆叠。
/// 【设计模式】：泛型组合布局器（Generic Adaptive Layout Container）。
/// 【设计原则】：遵循单一职责原则(SRP)与代码零重复原则，消除全工作坊内成对 `ViewThatFits` 样板代码。
public struct FeynmanAdaptivePairStack<Leading: View, Trailing: View>: View {
    @Environment(\.apsisTheme) private var theme

    private let horizontalAlignment: VerticalAlignment
    private let verticalAlignment: HorizontalAlignment
    private let spacing: CGFloat?
    private let leadingBuilder: () -> Leading
    private let trailingBuilder: () -> Trailing

    /// 【业务意图】：构建自适应双元素响应容器。
    /// 【边界条件】：默认采用主题 `spacingXS`（8pt）间隙。
    /// 【副作用说明】：无。
    public init(
        horizontalAlignment: VerticalAlignment = .center,
        verticalAlignment: HorizontalAlignment = .leading,
        spacing: CGFloat? = nil,
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.horizontalAlignment = horizontalAlignment
        self.verticalAlignment = verticalAlignment
        self.spacing = spacing
        self.leadingBuilder = leading
        self.trailingBuilder = trailing
    }

    /// 渲染自适应并排或纵向堆叠视图。
    ///
    /// - 【业务意图】：杜绝窄屏设备上的卡片挤压或省略号截断。
    /// - 【边界条件】：水平优先尝试并排，放不下即优雅换为垂直堆叠。
    /// - 【副作用说明】：无。
    public var body: some View {
        let gap = spacing ?? theme.layout.spacingXS
        ViewThatFits(in: .horizontal) {
            HStack(alignment: horizontalAlignment, spacing: gap) {
                leadingBuilder()
                trailingBuilder()
            }

            VStack(alignment: verticalAlignment, spacing: gap) {
                leadingBuilder()
                trailingBuilder()
            }
        }
    }
}

/// 【职责说明】：渲染费曼各阶段通用的高对比度推进动作按钮（如推进至第 2/3/4 阶段），统一触控热区、等宽字体与主题色调。
/// 【设计模式】：展示叶子按钮组件（Primary Stage Action Button）。
/// 【设计原则】：遵循单一职责原则(SRP)与最小 44pt 无障碍触控热区原则。
public struct FeynmanStageAdvanceButton: View {
    @Environment(\.apsisTheme) private var theme

    private let title: String
    private let systemImage: String
    private let tone: TelemetryTone
    private let isEnabled: Bool
    private let accessibilityIdentifier: String
    private let action: () -> Void

    /// 【业务意图】：构造阶段推进主动作按钮。
    /// 【边界条件】：禁用时自动切换暗淡表面底色并禁止点击。
    /// 【副作用说明】：点击触发外部阶段跃迁回调。
    public init(
        title: String,
        systemImage: String = "arrow.right",
        tone: TelemetryTone = .cyan,
        isEnabled: Bool = true,
        accessibilityIdentifier: String,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.tone = tone
        self.isEnabled = isEnabled
        self.accessibilityIdentifier = accessibilityIdentifier
        self.action = action
    }

    /// 渲染统一圆角、高对比度文字与矢量的阶段跃迁主按钮。
    ///
    /// - 【业务意图】：保持 Stages 1–4 主前进动作的视觉语言与触感完全一致。
    /// - 【边界条件】：高度保底 `46pt`。
    /// - 【副作用说明】：无。
    public var body: some View {
        let colors = tone.colorPair(in: theme)
        let backgroundFill: Color = {
            if !isEnabled {
                return theme.colors.surfacePrimary
            }
            switch tone {
            case .gold:
                return theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable
            case .emerald:
                return theme.isDark ? theme.colors.semanticEmerald : theme.colors.semanticEmeraldReadable
            case .cyan, .neutral, .coral, .violet:
                return theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable
            }
        }()

        Button {
            guard isEnabled else { return }
            action()
        } label: {
            HStack(spacing: theme.layout.spacingXS) {
                Text(title)
                    .font(.system(.subheadline, design: .default, weight: .semibold))
                Image(systemName: systemImage)
                    .font(.system(size: 13.0, weight: .bold))
            }
            .foregroundStyle(isEnabled ? theme.colors.onAccentInk : theme.colors.inkSecondary)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget + 2.0)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(backgroundFill)
            }
            .overlay {
                if !isEnabled {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .strokeBorder(colors.vivid.opacity(0.35), lineWidth: theme.layout.hairlineWidth)
                }
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(isEnabled)
        .accessibilityAddTraits(isEnabled ? [] : [.isStaticText])
        .accessibilityIdentifier(accessibilityIdentifier)
    }
}

/// 【职责说明】：计算并封装元认知校准曲线、Flesch-Kincaid 可读性光谱以及三级受众评分规约对比的只读表现模型。
/// 【设计模式】：表现分析装配器（Presentation Analytics Assembler）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与迪米特法则(LoD)，通过外部注入策略抽象协议构建视图快照。
public struct FeynmanPedagogyVisualMetrics: Sendable, Equatable {
    /// 目标受众画像。
    public let audience: AudienceProfile
    /// 未界定专业术语容忍上限。
    public let jargonCeiling: Int
    /// 至少需要的显式因果连词数量。
    public let minimumCausalBridges: Int
    /// 是否强制要求用通俗语言拆解专业词汇。
    public let requiresPlainDefense: Bool
    /// 术语扣分倍率标签。
    public let penaltyMultiplierLabel: String
    /// 该受众的目标 Flesch 阅读易度区间说明。
    public let readabilitySweetSpotLabel: String

    /// 【业务意图】：依据门面注入的受众诊断策略与课程基准提取对应的评分门槛参数快照。
    /// 【边界条件】：无任何底层单例耦合，直接基于传入 `AudienceDiagnosticPolicyStrategy` 多态派生数据。
    /// 【副作用说明】：纯函数转换。
    public static func buildAudienceProfileRow(
        policy: any AudienceDiagnosticPolicyStrategy,
        lessonBaseCausalMinimum: Int
    ) -> FeynmanPedagogyVisualMetrics {
        let bridges = policy.requiredCausalBridgeCount(baseMinimum: lessonBaseCausalMinimum)

        return FeynmanPedagogyVisualMetrics(
            audience: policy.audience,
            jargonCeiling: policy.undefendedJargonCeiling,
            minimumCausalBridges: bridges,
            requiresPlainDefense: policy.requiresPlainEnglishJargonDefense,
            penaltyMultiplierLabel: String(format: "%.2f×", policy.jargonPenaltyMultiplier),
            readabilitySweetSpotLabel: policy.readabilitySweetSpotLabel
        )
    }

    /// 【业务意图】：构建受众规约比较行数据对象。
    /// 【边界条件】：容忍上限与连词数均限制为非负整数。
    /// 【副作用说明】：无。
    public init(
        audience: AudienceProfile,
        jargonCeiling: Int,
        minimumCausalBridges: Int,
        requiresPlainDefense: Bool,
        penaltyMultiplierLabel: String,
        readabilitySweetSpotLabel: String
    ) {
        self.audience = audience
        self.jargonCeiling = max(0, jargonCeiling)
        self.minimumCausalBridges = max(1, minimumCausalBridges)
        self.requiresPlainDefense = requiresPlainDefense
        self.penaltyMultiplierLabel = penaltyMultiplierLabel
        self.readabilitySweetSpotLabel = readabilitySweetSpotLabel
    }
}

/// 【职责说明】：绘制第 1 阶段直觉押注的二次方 Brier 元认知惩罚曲线，直观展示高置信度踩坑与谨慎押注的校准代价差异。
/// 【设计模式】：矢量科学图表组件（Scientific Calibration Curve View）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯矢量无位图绘制规范，适配暗夜天文台与白昼星历主题。
public struct FeynmanBrierRiskCurveView: View {
    @Environment(\.apsisTheme) private var theme

    private let selectedConfidencePercent: Int
    private let lockedWasCorrect: Bool?

    /// 【业务意图】：构造直觉押注元认知 Brier 得分惩罚可视化图表。
    /// 【边界条件】：置信度自动钳制至 `0...100`；未锁定前仅展示当前选择点的两条假想分支（答对 vs 答错惩罚）。
    /// 【副作用说明】：无副作用。
    public init(
        selectedConfidencePercent: Int,
        lockedWasCorrect: Bool? = nil
    ) {
        self.selectedConfidencePercent = min(100, max(0, selectedConfidencePercent))
        self.lockedWasCorrect = lockedWasCorrect
    }

    /// 渲染包含命中惩罚曲线（翡翠绿）、误判惩罚曲线（珊瑚红）与当前置信游标的矢量坐标图。
    ///
    /// - 【业务意图】：把抽象的“元认知校准”转化为可见的数学代价曲线，帮助学习者培养科学谦逊。
    /// - 【边界条件】：窄屏上摘要胶囊采用 `ViewThatFits` 自适应折行，杜绝截断。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let p = Double(selectedConfidencePercent) / 100.0
        let brierIfWrong = p * p
        let brierIfRight = (1.0 - p) * (1.0 - p)

        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text("METACOGNITIVE BRIER CALIBRATION CURVE")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                    Spacer()
                    Text("LOWER ERROR IS BETTER")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                }

                VStack(alignment: .leading, spacing: 2.0) {
                    Text("METACOGNITIVE BRIER CALIBRATION CURVE")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                    Text("LOWER ERROR IS BETTER")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                }
            }

            Canvas(rendersAsynchronously: false) { context, size in
                let padL: CGFloat = 14.0
                let padR: CGFloat = 14.0
                let padT: CGFloat = 12.0
                let padB: CGFloat = 14.0
                let plotW = max(size.width - padL - padR, 24.0)
                let plotH = max(size.height - padT - padB, 24.0)

                // 参考网格线
                var grid = Path()
                for frac in [0.0, 0.5, 1.0] {
                    let y = padT + plotH * CGFloat(frac)
                    grid.move(to: CGPoint(x: padL, y: y))
                    grid.addLine(to: CGPoint(x: padL + plotW, y: y))
                }
                context.stroke(
                    grid,
                    with: .color(theme.colors.gridReticle.opacity(0.6)),
                    style: StrokeStyle(lineWidth: 0.75, dash: [3.0, 3.0])
                )

                // 错误分支 Brier(p, y=0) = p^2
                var wrongPath = Path()
                // 正确分支 Brier(p, y=1) = (1-p)^2
                var rightPath = Path()

                let samples = 36
                for idx in 0...samples {
                    let xFrac = Double(idx) / Double(samples)
                    let x = padL + plotW * CGFloat(xFrac)
                    let yWrong = padT + plotH * CGFloat(1.0 - xFrac * xFrac)
                    let yRight = padT + plotH * CGFloat(1.0 - (1.0 - xFrac) * (1.0 - xFrac))

                    if idx == 0 {
                        wrongPath.move(to: CGPoint(x: x, y: yWrong))
                        rightPath.move(to: CGPoint(x: x, y: yRight))
                    } else {
                        wrongPath.addLine(to: CGPoint(x: x, y: yWrong))
                        rightPath.addLine(to: CGPoint(x: x, y: yRight))
                    }
                }

                context.stroke(wrongPath, with: .color(theme.colors.semanticCoral.opacity(0.8)), lineWidth: 1.8)
                context.stroke(rightPath, with: .color(theme.colors.semanticEmerald.opacity(0.85)), lineWidth: 1.8)

                // 当前押注垂直参考线
                let activeX = padL + plotW * CGFloat(p)
                var markerLine = Path()
                markerLine.move(to: CGPoint(x: activeX, y: padT))
                markerLine.addLine(to: CGPoint(x: activeX, y: padT + plotH))
                context.stroke(
                    markerLine,
                    with: .color(theme.colors.accentGold),
                    style: StrokeStyle(lineWidth: 1.4, dash: [4.0, 3.0])
                )

                let rightPt = CGPoint(x: activeX, y: padT + plotH * CGFloat(1.0 - brierIfRight))
                let wrongPt = CGPoint(x: activeX, y: padT + plotH * CGFloat(1.0 - brierIfWrong))

                if let lockedWasCorrect {
                    let actualPt = lockedWasCorrect ? rightPt : wrongPt
                    let dotColor = lockedWasCorrect ? theme.colors.semanticEmerald : theme.colors.semanticCoral
                    context.fill(
                        Path(ellipseIn: CGRect(x: actualPt.x - 6.0, y: actualPt.y - 6.0, width: 12.0, height: 12.0)),
                        with: .color(dotColor)
                    )
                } else {
                    context.fill(
                        Path(ellipseIn: CGRect(x: rightPt.x - 4.5, y: rightPt.y - 4.5, width: 9.0, height: 9.0)),
                        with: .color(theme.colors.semanticEmerald)
                    )
                    context.fill(
                        Path(ellipseIn: CGRect(x: wrongPt.x - 4.5, y: wrongPt.y - 4.5, width: 9.0, height: 9.0)),
                        with: .color(theme.colors.semanticCoral)
                    )
                }
            }
            .frame(height: 92.0)
            .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

            FeynmanAdaptivePairStack {
                TelemetryReadoutBadge(
                    label: "If Correct",
                    value: String(format: "%.3f", brierIfRight),
                    unit: "Brier",
                    tone: .emerald
                )
            } trailing: {
                TelemetryReadoutBadge(
                    label: "If Wrong",
                    value: String(format: "%.3f", brierIfWrong),
                    unit: "Brier",
                    tone: .coral
                )
            }
        }
    }
}

/// 【职责说明】：根据由门面预计算的 Flesch-Kincaid 文本易读度指标绘制语言明晰度光谱仪表条，协助学习者针对不同听众调节句长与用词复杂度。
/// 【设计模式】：实时语言光谱测量仪（Live Readability Spectrum Gauge）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与迪米特法则(LoD)，仅消费只读 `ReadabilityMetrics` 快照。
public struct FeynmanReadabilitySpectrumView: View {
    @Environment(\.apsisTheme) private var theme

    private let readabilityMetrics: ReadabilityMetrics
    private let selectedAudience: AudienceProfile

    /// 【业务意图】：构建实时语言可读性光谱面板。
    /// 【边界条件】：词数过少时展示零基线与引导文案，避免出现极端无意义的统计读数；视图内部零单例访问。
    /// 【副作用说明】：纯计算渲染。
    public init(readabilityMetrics: ReadabilityMetrics, selectedAudience: AudienceProfile) {
        self.readabilityMetrics = readabilityMetrics
        self.selectedAudience = selectedAudience
    }

    /// 渲染 Flesch 阅读易度刻度槽、平均句长、每词音节数以及受众适配度建议标签。
    ///
    /// - 【业务意图】：让学习者直观看见长难句如何拉低 Teen 易读度，而短促明快的因果句如何点亮光谱甜区。
    /// - 【边界条件】：全部指标在注入前已完成离线确定性计算。
    /// - 【副作用说明】：无。
    public var body: some View {
        let metrics = readabilityMetrics
        let easeFraction = min(1.0, max(0.0, metrics.fleschReadingEase / 100.0))
        let tone: TelemetryTone = {
            if metrics.wordCount < 8 { return .neutral }
            switch selectedAudience {
            case .curiousTeen:
                return metrics.fleschReadingEase >= 58.0 ? .emerald : (metrics.fleschReadingEase >= 42.0 ? .gold : .coral)
            case .backyardStargazer:
                return metrics.fleschReadingEase >= 45.0 ? .emerald : .gold
            case .missionControlPeer:
                return metrics.averageWordsPerSentence <= 26.0 ? .cyan : .gold
            }
        }()
        let colors = tone.colorPair(in: theme)

        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack {
                Text("LIVE READABILITY SPECTRUM")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                Spacer()
                Text(metrics.wordCount < 5 ? "AWAITING PROSE" : String(format: "EASE %.0f · GRADE %.1f", metrics.fleschReadingEase, metrics.fleschKincaidGradeLevel))
                    .apsisTextStyle(.badgeCounter, color: colors.readable, clampDynamicType: true)
            }

            GeometryReader { geo in
                let width = max(geo.size.width, 20.0)
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    theme.colors.semanticCoral.opacity(0.6),
                                    theme.colors.accentGold.opacity(0.65),
                                    theme.colors.semanticEmerald.opacity(0.75)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 8.0)

                    Circle()
                        .fill(theme.colors.inkPrimary)
                        .frame(width: 14.0, height: 14.0)
                        .overlay {
                            Circle()
                                .strokeBorder(colors.vivid, lineWidth: 2.2)
                        }
                        .offset(x: max(0.0, min(width - 14.0, (width - 14.0) * easeFraction)))
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 18.0)

            HStack {
                Text("DENSE ACADEMIC")
                Spacer()
                Text("CONVERSATIONAL")
                Spacer()
                Text("CRYSTAL PLAIN")
            }
            .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)

            if metrics.wordCount >= 5 {
                FeynmanAdaptivePairStack {
                    TelemetryReadoutBadge(
                        label: "Avg Sentence",
                        value: String(format: "%.1f", metrics.averageWordsPerSentence),
                        unit: "words",
                        tone: metrics.averageWordsPerSentence <= 20.0 ? .emerald : .gold
                    )
                } trailing: {
                    TelemetryReadoutBadge(
                        label: "Syllables/Word",
                        value: String(format: "%.2f", metrics.averageSyllablesPerWord),
                        tone: metrics.averageSyllablesPerWord <= 1.65 ? .cyan : .gold
                    )
                }
            }
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
    }
}

/// 【职责说明】：渲染课程核心因果概念组在草稿中的逐步因果链路拓扑图，以矢量连线串联已覆盖与待补充机理节点。
/// 【设计模式】：因果图谱展示组件（Causal Chain Graph View）。
/// 【设计原则】：遵循单一职责原则(SRP)与图式教学视觉原则。
public struct FeynmanCausalChainDiagramView: View {
    @Environment(\.apsisTheme) private var theme

    private let items: [FeynmanConceptChecklistItem]
    private let missingCount: Int

    /// 【业务意图】：构造因果链节点流程可视化卡片。
    /// 【边界条件】：空概念数组时安全不绘制连接器。
    /// 【副作用说明】：无副作用。
    public init(items: [FeynmanConceptChecklistItem]) {
        self.items = items
        self.missingCount = items.filter { !$0.isCovered }.count
    }

    /// 渲染依次相连的物理因果节点胶囊与状态连线。
    ///
    /// - 【业务意图】：帮助学习者从“堆叠孤立词”升级为“打通完整因果链条”。
    /// - 【边界条件】：采用横向或纵向流式卡片，在窄屏上自动换行避免溢出。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack {
                Text("CAUSAL MECHANISM CHAIN")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                Spacer()
                Text(missingCount == 0 && !items.isEmpty ? "CHAIN COMPLETE" : "\(missingCount) GAPS")
                    .apsisTextStyle(
                        .badgeCounter,
                        color: missingCount == 0 && !items.isEmpty ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable,
                        clampDynamicType: true
                    )
            }

            VStack(spacing: 0.0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    causalChainRow(stepNumber: index + 1, item: item)

                    if index < items.count - 1 {
                        let nextCovered = items[index + 1].isCovered
                        let bridgeLit = item.isCovered && nextCovered
                        HStack {
                            Rectangle()
                                .fill(bridgeLit ? theme.colors.semanticEmerald : theme.colors.gridReticle)
                                .frame(width: 2.0, height: 12.0)
                                .padding(.leading, 13.0)
                            Spacer()
                        }
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func causalChainRow(stepNumber: Int, item: FeynmanConceptChecklistItem) -> some View {
        let accentColor = item.isCovered ? theme.colors.semanticEmerald : theme.colors.accentGold
        let readableColor = item.isCovered ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable

        return HStack(spacing: theme.layout.spacingSM) {
            ZStack {
                Circle()
                    .fill(accentColor.opacity(theme.isDark ? 0.22 : 0.14))
                    .frame(width: 28.0, height: 28.0)
                    .overlay {
                        Circle()
                            .strokeBorder(accentColor, lineWidth: 1.3)
                    }

                if item.isCovered {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11.0, weight: .bold))
                        .foregroundStyle(readableColor)
                } else {
                    Text("\(stepNumber)")
                        .apsisTextStyle(.badgeCounter, color: readableColor, clampDynamicType: true)
                }
            }

            VStack(alignment: .leading, spacing: 1.0) {
                Text(item.label.capitalized)
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)

                if !item.clueKeywords.isEmpty {
                    Text("Look for: \(item.clueKeywords.joined(separator: " · "))")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                }
            }

            Spacer(minLength: 4.0)

            Text(item.isCovered ? "LINKED" : "MISSING")
                .apsisTextStyle(.telemetryAxis, color: readableColor, clampDynamicType: true)
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 7.0)
        .apsisInstrumentBezel(
            tone: .recessed,
            cornerRadius: theme.layout.radiusControl,
            showCornerTicks: false,
            accentBorderColor: item.isCovered ? theme.colors.semanticEmerald.opacity(0.45) : nil
        )
    }
}

/// 【职责说明】：渲染三档费曼听众画像（中学生、后院观星者、任务控制同行）的评分严谨度横向对比表，揭示策略切换如何改变行话容忍度与因果桥门槛。
/// 【设计模式】：策略矩阵对比卡（Strategy Comparison Matrix View）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与依赖倒置原则(DIP)，接收由门面传入的抽象策略集合。
public struct FeynmanAudienceRubricMatrixCard: View {
    @Environment(\.apsisTheme) private var theme

    private let activeAudience: AudienceProfile
    private let baseCausalMinimum: Int
    private let policies: [any AudienceDiagnosticPolicyStrategy]
    private let isInteractive: Bool
    private let onSelectAudience: (AudienceProfile) -> Void

    /// 【业务意图】：构造三级受众评分对比矩阵视图。
    /// 【边界条件】：接收由上层门面提供的全部受众诊断策略数组，视图不直接接触注册表单例；繁忙期间支持只读拦截防止切换竞态。
    /// 【副作用说明】：点击对应受众行可一键切换活跃受众画像。
    public init(
        activeAudience: AudienceProfile,
        baseCausalMinimum: Int,
        policies: [any AudienceDiagnosticPolicyStrategy],
        isInteractive: Bool = true,
        onSelectAudience: @escaping (AudienceProfile) -> Void
    ) {
        self.activeAudience = activeAudience
        self.baseCausalMinimum = baseCausalMinimum
        self.policies = policies
        self.isInteractive = isInteractive
        self.onSelectAudience = onSelectAudience
    }

    /// 渲染交互式受众规约对比矩阵。
    ///
    /// - 【业务意图】：清楚解释为何面向 `Curious Teen` 时裸露物理术语会被重罚，而 `Mission Peer` 更看重定量因果桥数量。
    /// - 【边界条件】：在 393pt 窄屏上每行采用紧凑胶囊堆叠，避免列宽拥挤。
    /// - 【副作用说明】：无。
    public var body: some View {
        let rows = policies.map {
            FeynmanPedagogyVisualMetrics.buildAudienceProfileRow(
                policy: $0,
                lessonBaseCausalMinimum: baseCausalMinimum
            )
        }

        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text("AUDIENCE RUBRIC CALIBRATION")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            ForEach(rows, id: \.audience) { row in
                audienceRowButton(row)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func audienceRowButton(_ row: FeynmanPedagogyVisualMetrics) -> some View {
        let isSelected = row.audience == activeAudience
        return Button {
            onSelectAudience(row.audience)
        } label: {
            VStack(alignment: .leading, spacing: 5.0) {
                HStack {
                    Text(row.audience.displayName)
                        .apsisTextStyle(
                            .controlLabel,
                            color: isSelected ? theme.colors.accentCyanReadable : theme.colors.inkPrimary
                        )

                    Spacer()

                    Text(isSelected ? "ACTIVE RUBRIC" : row.readabilitySweetSpotLabel)
                        .apsisTextStyle(
                            .badgeCounter,
                            color: isSelected ? theme.colors.accentCyanReadable : theme.colors.inkMuted,
                            clampDynamicType: true
                        )
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: theme.layout.spacingSM) {
                        rubricMicroPill("Jargon Allowance: \(row.jargonCeiling)")
                        rubricMicroPill("Causal Bridges >= \(row.minimumCausalBridges)")
                        rubricMicroPill("Penalty: \(row.penaltyMultiplierLabel)")
                    }

                    VStack(alignment: .leading, spacing: 3.0) {
                        HStack(spacing: theme.layout.spacingXS) {
                            rubricMicroPill("Jargon Allowance: \(row.jargonCeiling)")
                            rubricMicroPill("Bridges >= \(row.minimumCausalBridges)")
                        }
                        rubricMicroPill("Jargon Penalty Multiplier: \(row.penaltyMultiplierLabel)")
                    }
                }
            }
            .padding(theme.layout.spacingSM)
            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget, alignment: .leading)
            .apsisInstrumentBezel(
                tone: isSelected ? .overlay : .recessed,
                cornerRadius: theme.layout.radiusControl,
                showCornerTicks: false,
                accentBorderColor: isSelected ? theme.colors.accentCyan.opacity(0.65) : nil
            )
        }
        .buttonStyle(.plain)
        .allowsHitTesting(isInteractive)
    }

    private func rubricMicroPill(_ text: String) -> some View {
        Text(text)
            .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
    }
}

/// 【职责说明】：渲染课程高风险专业术语雷达与通俗英语翻译词典卡片，支持学习者一键插入大白话替代词组突破行话黑盒。
/// 【设计模式】：交互术语词典卡（Interactive Jargon Unpacker）。
/// 【设计原则】：遵循单一职责原则(SRP)与离线词典依赖倒置设计。
public struct FeynmanJargonDictionaryCard: View {
    @Environment(\.apsisTheme) private var theme

    private let entries: [JargonTermEntry]
    private let canInsertPlainPhrase: Bool
    private let onInsertPlainPhrase: (String) -> Void

    @State private var expandedTermIDs: Set<String> = []

    /// 【业务意图】：构建受管行话通俗化辅助词典卡片。
    /// 【边界条件】：当 `canInsertPlainPhrase` 为 `false`（尚未进入 Teach-Back 阶段）时仅作知识查阅，不展示插入按钮。
    /// 【副作用说明】：展开词条仅变更本地折叠集；点击插入调用外层可撤销草稿注入闭包。
    public init(
        entries: [JargonTermEntry],
        canInsertPlainPhrase: Bool,
        onInsertPlainPhrase: @escaping (String) -> Void
    ) {
        self.entries = entries
        self.canInsertPlainPhrase = canInsertPlainPhrase
        self.onInsertPlainPhrase = onInsertPlainPhrase
    }

    /// 渲染受监管专业词汇的复杂分级、科学定义及大白话替换建议列表。
    ///
    /// - 【业务意图】：帮学习者彻底理解术语背后具体发生了什么物理作用，而不是死背词汇屏蔽列表。
    /// - 【边界条件】：空术语数组不绘制额外区块。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack {
                Image(systemName: "cube.transparent")
                    .foregroundStyle(theme.colors.accentGoldReadable)
                Text("JARGON UNPACKER DICTIONARY")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                Spacer()
                Text("\(entries.count) GUARDED")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkMuted, clampDynamicType: true)
            }

            Text("Unpack these black-box terms with plain everyday actions before naming them:")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)

            VStack(spacing: theme.layout.spacingXS) {
                ForEach(entries) { entry in
                    jargonEntryCard(entry)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private func jargonEntryCard(_ entry: JargonTermEntry) -> some View {
        let isExpanded = expandedTermIDs.contains(entry.id)
        return VStack(alignment: .leading, spacing: 5.0) {
            Button {
                if isExpanded {
                    expandedTermIDs.remove(entry.id)
                } else {
                    expandedTermIDs.insert(entry.id)
                }
            } label: {
                HStack(spacing: theme.layout.spacingXS) {
                    Text(entry.canonicalTerm)
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)

                    Spacer()

                    Text(tierLabel(entry.complexityTier))
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11.0, weight: .semibold))
                        .foregroundStyle(theme.colors.inkMuted)
                }
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Text("Plain English: \(entry.plainEnglishSuggestion)")
                .apsisTextStyle(.captionMeta, color: theme.colors.semanticEmeraldReadable)

            if isExpanded {
                Text(entry.conciseDefinition)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)

                if canInsertPlainPhrase {
                    Button {
                        onInsertPlainPhrase(entry.plainEnglishSuggestion)
                    } label: {
                        Label("Insert Plain Phrase", systemImage: "text.insert")
                            .font(.system(.caption, design: .default, weight: .semibold))
                            .foregroundStyle(theme.colors.accentCyanReadable)
                            .padding(.horizontal, 12.0)
                            .frame(minHeight: theme.layout.minimumTouchTarget)
                            .apsisTactileControlChrome(theme: theme, isCapsule: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(theme.layout.spacingSM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
    }

    private func tierLabel(_ tier: JargonComplexityTier) -> String {
        switch tier {
        case .introductory: return "TIER 1"
        case .intermediate: return "TIER 2"
        case .advanced: return "TIER 3"
        }
    }
}

/// 【职责说明】：使用 `SwiftUI.Canvas` 绘制第 4 阶段费曼复述跨轮次清晰度得分演进折线图与及格门槛基准线。
/// 【设计模式】：迭代轨迹图表组件（Revision Trajectory Chart）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯矢量无位图绘制规范。
public struct FeynmanAttemptTrajectoryCard: View {
    @Environment(\.apsisTheme) private var theme

    private let attempts: [FeynmanEvaluationAttemptEntry]
    private let passingThresholdScore: Double

    /// 【业务意图】：构建跨轮次费曼复述得分提升曲线卡片。
    /// 【边界条件】：单轮或空记录安全处理点位定位，通过门槛钳制到 `[40.0, 98.0]`。
    /// 【副作用说明】：无副作用。
    public init(
        attempts: [FeynmanEvaluationAttemptEntry],
        passingThresholdScore: Double
    ) {
        self.attempts = attempts
        self.passingThresholdScore = min(98.0, max(40.0, passingThresholdScore))
    }

    /// 渲染清晰度演进趋势折线、及格基准虚线以及各轮次得分徽章。
    ///
    /// - 【业务意图】：量化展现学习者删去敷衍术语与补齐因果桥接后的清晰度跃迁轨迹。
    /// - 【边界条件】：无外部状态依赖。
    /// - 【副作用说明】：无。
    public var body: some View {
        let latest = attempts.last
        let first = attempts.first
        let netGain = (latest?.overallScore ?? 0.0) - (first?.overallScore ?? 0.0)

        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack {
                Text("CLARITY REVISION TRAJECTORY")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                Spacer()
                Text(String(format: "%+.0f%% NET CHANGE", netGain))
                    .apsisTextStyle(
                        .badgeCounter,
                        color: netGain >= 0 ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable,
                        clampDynamicType: true
                    )
            }

            Canvas(rendersAsynchronously: false) { context, size in
                let padL: CGFloat = 14.0
                let padR: CGFloat = 14.0
                let padT: CGFloat = 14.0
                let padB: CGFloat = 14.0
                let plotW = max(size.width - padL - padR, 24.0)
                let plotH = max(size.height - padT - padB, 24.0)

                // 及格线虚线
                let thresholdY = padT + plotH * CGFloat(1.0 - passingThresholdScore / 100.0)
                var passLine = Path()
                passLine.move(to: CGPoint(x: padL, y: thresholdY))
                passLine.addLine(to: CGPoint(x: padL + plotW, y: thresholdY))
                context.stroke(
                    passLine,
                    with: .color(theme.colors.semanticEmerald.opacity(0.65)),
                    style: StrokeStyle(lineWidth: 1.2, dash: [5.0, 4.0])
                )

                guard !attempts.isEmpty else { return }
                let denominator = max(1, attempts.count - 1)
                let points: [CGPoint] = attempts.enumerated().map { idx, entry in
                    let xFrac = attempts.count == 1 ? 0.5 : CGFloat(idx) / CGFloat(denominator)
                    let yFrac = 1.0 - min(1.0, max(0.0, entry.overallScore / 100.0))
                    return CGPoint(x: padL + plotW * xFrac, y: padT + plotH * CGFloat(yFrac))
                }

                if points.count >= 2 {
                    var linePath = Path()
                    linePath.move(to: points[0])
                    for pt in points.dropFirst() {
                        linePath.addLine(to: pt)
                    }
                    context.stroke(linePath, with: .color(theme.colors.accentCyan), lineWidth: 2.2)
                }

                for (idx, pt) in points.enumerated() {
                    let entry = attempts[idx]
                    let dotColor = entry.passed ? theme.colors.semanticEmerald : theme.colors.accentGold
                    let r: CGFloat = idx == points.count - 1 ? 5.5 : 4.0
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2.0, height: r * 2.0)),
                        with: .color(dotColor)
                    )
                }
            }
            .frame(height: 84.0)
            .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.0) {
                    ForEach(attempts) { entry in
                        Text("#\(entry.attemptNumber): \(Int(entry.overallScore.rounded()))%")
                            .apsisTextStyle(
                                .badgeCounter,
                                color: entry.passed ? theme.colors.semanticEmeraldReadable : theme.colors.inkSecondary,
                                clampDynamicType: true
                            )
                            .padding(.horizontal, 8.0)
                            .padding(.vertical, 3.0)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(theme.colors.surfacePrimary)
                            }
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }
}

/// 【职责说明】：渲染“反循环定义护栏与物理动作动词库”辅助卡片，指出应当避免孤立重复的标题词根，并提供按模块定制的具体动作动词以快速打通机理句式。
/// 【设计模式】：学科动作词支架卡（Physical Mechanism Verb Scaffold Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，基于 `FeynmanModuleKind` 与 `FeynmanRubric` 动态构建。
public struct FeynmanCircularGuardAndVerbBankCard: View {
    @Environment(\.apsisTheme) private var theme

    private let lesson: FeynmanLesson
    private let onInsertVerbPhrase: (String) -> Void

    /// 【业务意图】：构建防循环论证提醒与物理动作动词支架视图。
    /// 【边界条件】：空禁用词根列表安全降级显示课程主题提示。
    /// 【副作用说明】：点击动作动词芯片将文本传入 `CommandHistoryStack` 可撤销草稿回调。
    public init(
        lesson: FeynmanLesson,
        onInsertVerbPhrase: @escaping (String) -> Void
    ) {
        self.lesson = lesson
        self.onInsertVerbPhrase = onInsertVerbPhrase
    }

    /// 渲染“禁用循环词根警告条”与“可点击物理动作动词芯片流”。
    ///
    /// - 【业务意图】：用具体的物理动作（拉扯、弯曲、折射、权衡）替换“因为它就是这样”的同义反复套话。
    /// - 【边界条件】：芯片支持横向滚动防止窄屏折行挤压。
    /// - 【副作用说明】：无。
    public var body: some View {
        let verbBank = Self.mechanismVerbs(for: lesson.module)
        let echoRoots = lesson.rubric.circularEchoRoots

        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 12.0, weight: .semibold))
                    .foregroundStyle(theme.colors.semanticCoralReadable)
                Text("NON-CIRCULAR ACTION VERB BANK")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
            }

            if !echoRoots.isEmpty {
                Text("Avoid circular echoes of '\(echoRoots.joined(separator: "', '"))' without explaining what physically happens:")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.0) {
                    ForEach(verbBank, id: \.self) { phrase in
                        Button {
                            onInsertVerbPhrase(phrase + " ")
                        } label: {
                            HStack(spacing: 4.0) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 11.0))
                                Text(phrase)
                                    .font(.system(.caption, design: .default, weight: .medium))
                            }
                            .foregroundStyle(theme.colors.semanticEmeraldReadable)
                            .padding(.horizontal, 12.0)
                            .frame(minHeight: theme.layout.minimumTouchTarget)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(theme.colors.surfacePrimary)
                            }
                            .overlay {
                                Capsule(style: .continuous)
                                    .strokeBorder(theme.colors.semanticEmerald.opacity(0.4), lineWidth: theme.layout.hairlineWidth)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .recessed, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
    }

    private static func mechanismVerbs(for module: FeynmanModuleKind) -> [String] {
        switch module {
        case .keplerianOrbits:
            return ["pulls inward", "curves the path", "speeds up closer in", "trades height for speed", "keeps missing the ground"]
        case .spaceflightManeuvers:
            return ["fires along motion", "stretches the far side", "matches circular speed", "multiplies work deep in gravity"]
        case .seasonsGeometry:
            return ["tilts toward sunlight", "spreads beams wider", "stays steep overhead", "lengthens the daytime arc"]
        case .moonTidesEclipses:
            return ["pulls the near side harder", "stretches both sides outward", "crosses the orbital plane", "casts a narrow shadow cone"]
        case .apparentSky:
            return ["rotates 360 degrees relative to stars", "overtakes the slower outer planet", "never dips below the horizon"]
        case .telescopesOptics:
            return ["slows down inside glass", "bends blue light steeper", "cancels opposite color spreads", "focuses parallel rays to one spot"]
        }
    }
}
