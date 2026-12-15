import Foundation
import SwiftUI

/// 【职责说明】：渲染 FSRS v4.5 间隔复习调度队列与未来记忆稳定性日程清单，支持按到期状态与六大物理模块交叉筛选并支持即点即练。
/// 【设计模式】：可筛选列表展示组件（Schedule List View）。
/// 【设计原则】：遵循单一职责原则(SRP)、可测试时钟注入规范（禁止在视图体调用 `Date()`）与 393pt 窄屏零裁切规范。
public struct RecallScheduleListView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let cards: [RecallCardPresentation]
    private let referenceTimestamp: Date
    @Binding private var scheduleFilter: RecallScheduleFilter
    @Binding private var moduleFilter: FeynmanModuleKind?
    private let onPracticeCard: (RecallCardPresentation) -> Void
    private let onOpenLesson: (String) -> Void

    /// 【业务意图】：构建 FSRS 调度队列与稳定性日程表组件。
    /// 【边界条件】：所有相对时间均基于显式传入的 `referenceTimestamp` 计算，确保视图纯函数化。
    /// 【副作用说明】：筛选控件更新绑定；点击练习或课程入口触发对应回调。
    public init(
        cards: [RecallCardPresentation],
        referenceTimestamp: Date,
        scheduleFilter: Binding<RecallScheduleFilter>,
        moduleFilter: Binding<FeynmanModuleKind?>,
        onPracticeCard: @escaping (RecallCardPresentation) -> Void,
        onOpenLesson: @escaping (String) -> Void
    ) {
        self.cards = cards
        self.referenceTimestamp = referenceTimestamp
        self._scheduleFilter = scheduleFilter
        self._moduleFilter = moduleFilter
        self.onPracticeCard = onPracticeCard
        self.onOpenLesson = onOpenLesson
    }

    /// 渲染筛选栏与按紧迫度/到期时间排列的 FSRS 稳定性日程卡片列表。
    ///
    /// - 【业务意图】：透明展示 FSRS 记忆动力学参数（稳定性 $S$、难度 $D$ 与可回忆概率 $R$），帮助学习者预判遗忘高峰。
    /// - 【边界条件】：筛选无匹配项时呈现优雅的空状态指引，支持一键重置过滤条件。
    /// - 【副作用说明】：无。
    public var body: some View {
        let filterOptions = RecallScheduleFilter.allCases.map { filter in
            PrecisionSegmentedOption(
                value: filter,
                title: filter.displayTitle,
                accessibilityIdentifier: "apsis.recall.scheduleFilter.\(filter.rawValue)"
            )
        }

        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            if horizontalSizeClass == .regular {
                HStack {
                    titleCluster
                    Spacer()
                    Text("\(cards.count) cards")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 2.0) {
                    titleCluster
                    Text("\(cards.count) cards")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary)
                }
            }

            PrecisionSegmentedControl(
                options: filterOptions,
                selection: $scheduleFilter,
                accentTone: .gold,
                accessibilityTitle: "Recall Schedule Filter"
            )

            moduleFilterStrip

            if cards.isEmpty {
                EmptyObservatoryStateView(
                    kind: .keplerEllipse,
                    eyebrow: "FSRS TIMELINE",
                    title: "No Matching Cards in Filter",
                    message: "Adjust the schedule filter or module chip to inspect all queued active-recall prompts.",
                    primaryActionTitle: "Show All Scheduled Cards",
                    onPrimaryAction: {
                        scheduleFilter = .all
                        moduleFilter = nil
                    }
                )
                .frame(maxWidth: .infinity)
            } else {
                LazyVStack(spacing: theme.layout.spacingXS) {
                    ForEach(cards) { presentation in
                        scheduleRowCard(presentation)
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.recall.scheduleListCard")
    }

    private var titleCluster: some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("FSRS STABILITY SCHEDULE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable)
            Text("Upcoming & Due Memory Intervals")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
        }
    }

    private var moduleFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6.0) {
                moduleFilterChip(title: "All Modules", module: nil)
                ForEach(FeynmanModuleKind.allCases.sorted(by: { $0.moduleOrder < $1.moduleOrder }), id: \.self) { module in
                    moduleFilterChip(title: "M0\(module.moduleOrder)", module: module)
                }
            }
        }
    }

    private func moduleFilterChip(title: String, module: FeynmanModuleKind?) -> some View {
        let isSelected = moduleFilter == module
        return Button {
            moduleFilter = module
        } label: {
            Text(title)
                .font(.system(.caption, design: .monospaced).weight(isSelected ? .bold : .medium))
                .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary)
                .padding(.horizontal, 10.0)
                .frame(minHeight: 34.0)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            isSelected
                                ? (theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                                : theme.colors.surfacePrimary
                        )
                }
        }
        .buttonStyle(.plain)
    }

    private func scheduleRowCard(_ presentation: RecallCardPresentation) -> some View {
        let card = presentation.card
        let dueText = RecallScheduleDisplayFormatter.relativeDueLabel(
            dueDate: card.dueDate,
            referenceDate: referenceTimestamp
        )
        let stateText = RecallScheduleDisplayFormatter.memoryStateLabel(card.memoryState)
        let rPercent = Int((presentation.retrievabilityFraction * 100.0).rounded())
        let rColor = theme.colors.clarityColor(for: presentation.retrievabilityFraction, readable: true)
        let rVivid = theme.colors.clarityColor(for: presentation.retrievabilityFraction, readable: false)

        return VStack(alignment: .leading, spacing: 8.0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8.0) {
                    rowIdentityGroup(card: card, lessonTitle: presentation.lessonTitle)
                    Spacer(minLength: theme.layout.spacingXS)
                    dueStatusBadge(dueText: dueText, isDue: presentation.isDue)
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    rowIdentityGroup(card: card, lessonTitle: presentation.lessonTitle)
                    dueStatusBadge(dueText: dueText, isDue: presentation.isDue)
                }
            }

            // 瞬时可回忆率概率条
            GeometryReader { geo in
                let width = max(12.0, geo.size.width)
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(theme.colors.gridReticle.opacity(0.55))
                        .frame(height: 4.0)
                    Capsule(style: .continuous)
                        .fill(rVivid)
                        .frame(width: max(6.0, width * CGFloat(presentation.retrievabilityFraction)), height: 4.0)
                }
            }
            .frame(height: 4.0)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8.0) {
                    fsrsParametersCluster(
                        stateText: stateText,
                        rPercent: rPercent,
                        rColor: rColor,
                        card: card
                    )
                    Spacer(minLength: theme.layout.spacingXS)
                    rowActionButtons(presentation: presentation)
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    fsrsParametersCluster(
                        stateText: stateText,
                        rPercent: rPercent,
                        rColor: rColor,
                        card: card
                    )
                    rowActionButtons(presentation: presentation)
                }
            }
        }
        .padding(theme.layout.spacingSM)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.colors.surfacePrimary)
        }
        .overlay {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .strokeBorder(
                    presentation.isDue ? theme.colors.accentGold.opacity(0.45) : theme.colors.borderHairline,
                    lineWidth: theme.layout.hairlineWidth
                )
        }
        .accessibilityIdentifier("apsis.recall.scheduleRow.\(card.id.uuidString)")
    }

    private func rowIdentityGroup(card: RecallCard, lessonTitle: String) -> some View {
        VStack(alignment: .leading, spacing: 2.0) {
            HStack(spacing: 6.0) {
                Text(card.lessonID)
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                Text("·")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                Text(card.promptKind.displayTitle)
                    .apsisTextStyle(.captionMeta, color: theme.colors.accentCyanReadable, clampDynamicType: true)
            }
            Text(lessonTitle)
                .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func dueStatusBadge(dueText: String, isDue: Bool) -> some View {
        Text(dueText)
            .apsisTextStyle(
                .badgeCounter,
                color: isDue ? theme.colors.accentGoldReadable : theme.colors.inkSecondary,
                clampDynamicType: true
            )
            .padding(.horizontal, 8.0)
            .padding(.vertical, 3.0)
            .background {
                Capsule(style: .continuous)
                    .fill(
                        isDue
                            ? theme.colors.accentGold.opacity(theme.isDark ? 0.16 : 0.12)
                            : theme.colors.surfaceElevated
                    )
            }
            .fixedSize(horizontal: true, vertical: false)
            .layoutPriority(1)
    }

    private func fsrsParametersCluster(
        stateText: String,
        rPercent: Int,
        rColor: Color,
        card: RecallCard
    ) -> some View {
        HStack(spacing: 8.0) {
            Text(stateText)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
            Text("R \(rPercent)%")
                .apsisTextStyle(.badgeCounter, color: rColor, clampDynamicType: true)
            Text(String(format: "S %.1fd", card.stabilityDays))
                .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
            Text(String(format: "D %.1f", card.difficulty))
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
        }
    }

    private func rowActionButtons(presentation: RecallCardPresentation) -> some View {
        HStack(spacing: 6.0) {
            Button {
                onPracticeCard(presentation)
            } label: {
                Text("Practice")
                    .font(.system(.caption, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.onAccentInk)
                    .padding(.horizontal, 10.0)
                    .frame(minHeight: 34.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                    }
            }
            .buttonStyle(.plain)

            Button {
                onOpenLesson(presentation.card.lessonID)
            } label: {
                Text("Lesson")
                    .font(.system(.caption, design: .default, weight: .medium))
                    .foregroundStyle(theme.colors.inkPrimary)
                    .padding(.horizontal, 10.0)
                    .frame(minHeight: 36.0)
                    .background(Capsule(style: .continuous).fill(theme.colors.surfaceElevated))
                    .overlay(Capsule(style: .continuous).strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth))
            }
            .buttonStyle(.plain)
        }
    }
}
