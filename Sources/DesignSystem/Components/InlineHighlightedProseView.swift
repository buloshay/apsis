import Foundation
import SwiftUI

/// 【职责说明】：标识费曼教学讲解正文中的内联诊断高亮分类，涵盖术语堆砌、敷衍套话、循环论证及已验证洞察。
/// 【设计模式】：语义分类策略枚举 (Annotation Category Enum)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，与领域级自然语言诊断模型完全解耦。
public enum ProseHighlightCategory: String, CaseIterable, Sendable, Hashable, Codable {

    /// 未经拆解的物理术语黑盒（使用琥珀金虚线标示）。
    case jargonTrap

    /// 模糊带过的敷衍过渡词（如 "somehow", "basically", "magically"，使用紫罗兰点线标示）。
    case handWaving

    /// 同义反复或因果倒置的循环解释（使用珊瑚红双短划线标示）。
    case circularReasoning

    /// 具备清晰机制推演的因果洞察片段（使用翡翠绿实线标示）。
    case verifiedInsight

    /// 关键物理学概念锚点（使用矢量青标注）。
    case keyConcept

    /// 面向英语用户的诊断标签简称。
    public var badgeTitle: String {
        switch self {
        case .jargonTrap:
            return "Jargon Trap"
        case .handWaving:
            return "Hand-Waving"
        case .circularReasoning:
            return "Circular Logic"
        case .verifiedInsight:
            return "Clear Mechanism"
        case .keyConcept:
            return "Key Concept"
        }
    }

    /// 面向英语用户的紧凑图例短标签，适于 393pt 窄屏单行展示。
    ///
    /// - 【业务意图】：在窄屏头栏仅用单个高辨识度词标明四色下划线语义，释放正文垂直视区。
    /// - 【边界条件】：全枚举穷尽覆盖。
    /// - 【副作用说明】：纯只读映射，无副作用。
    public var compactLegendTitle: String {
        switch self {
        case .jargonTrap:
            return "Jargon"
        case .handWaving:
            return "Hedge"
        case .circularReasoning:
            return "Circular"
        case .verifiedInsight:
            return "Clear"
        case .keyConcept:
            return "Gap"
        }
    }

    /// 返回当前主题下满足 WCAG AA 可读对比度的高亮标签前景色。
    ///
    /// - 【业务意图】：统一正文划词芯片与外置紧凑图例的点缀色来源，消除多处颜色映射重复。
    /// - 【边界条件】：覆盖全部五种诊断分类并自动随 Midnight / Ivory 主题切换。
    /// - 【副作用说明】：纯函数。
    public func readableAccentColor(in theme: ApsisTheme) -> Color {
        switch self {
        case .jargonTrap:
            return theme.colors.accentGoldReadable
        case .handWaving:
            return theme.colors.semanticVioletReadable
        case .circularReasoning:
            return theme.colors.semanticCoralReadable
        case .verifiedInsight:
            return theme.colors.semanticEmeraldReadable
        case .keyConcept:
            return theme.colors.accentCyanReadable
        }
    }

    /// 对应的 SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .jargonTrap:
            return "cube.transparent"
        case .handWaving:
            return "waveform.path"
        case .circularReasoning:
            return "arrow.triangle.2.circlepath"
        case .verifiedInsight:
            return "checkmark.seal"
        case .keyConcept:
            return "scope"
        }
    }

    /// 对应诊断类别在 SwiftUI 富文本中的下划线波形/线型风格。
    public var underlinePattern: Text.LineStyle.Pattern {
        switch self {
        case .jargonTrap:
            return .dash
        case .handWaving:
            return .dot
        case .circularReasoning:
            return .dashDot
        case .verifiedInsight, .keyConcept:
            return .solid
        }
    }
}

/// 【职责说明】：描述正文中单个需要内联标亮的可交互诊断区间（基于安全的字符索引偏移，完全满足 Swift 6 Sendable）。
/// 【设计模式】：不可变标注值对象 (Annotation Span Value Object)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与安全边界约束，避免直接暴露易越界的底层字符串索引。
public struct ProseHighlightSpan: Identifiable, Sendable, Equatable {

    /// 高亮片段唯一标识符。
    public let id: String

    /// 目标字符片段在正文中的起始字符偏移量（基于 Swift `String` 字符数，从 0 开始）。
    public let startOffset: Int

    /// 目标字符片段的长度（单位：Swift `Character` 数）。
    public let length: Int

    /// 高亮分类。
    public let category: ProseHighlightCategory

    /// 片段简短标题或摘要词（用于下方芯片展示）。
    public let label: String

    /// 详细的苏格拉底式反问或改进指导说明。
    public let explanation: String

    /// 构造基于安全偏移量的富文本高亮跨度。
    ///
    /// - 【业务意图】：将底层 NLP 检测到的可疑或亮点词句转为渲染层可直接使用的位置与诊断描述。
    /// - 【边界条件】：`startOffset` 与 `length` 钳位为非负整数，避免传入负数引发偏移异常。
    /// - 【副作用说明】：无副作用。
    public init(
        id: String,
        startOffset: Int,
        length: Int,
        category: ProseHighlightCategory,
        label: String,
        explanation: String
    ) {
        self.id = id
        self.startOffset = max(startOffset, 0)
        self.length = max(length, 0)
        self.category = category
        self.label = label
        self.explanation = explanation
    }

    /// 基于匹配到的精确子串 `Range<String.Index>` 安全换算 `ProseHighlightSpan`。
    ///
    /// - 【业务意图】：方便上层将 `Range<String.Index>` 无缝映射为与字符串实例解耦的纯值跨度。
    /// - 【边界条件】：要求 `range` 属于传入的 `text` 字符串范围。
    /// - 【副作用说明】：无副作用。
    public static func from(
        id: String,
        in text: String,
        range: Range<String.Index>,
        category: ProseHighlightCategory,
        label: String,
        explanation: String
    ) -> ProseHighlightSpan {
        let start = text.distance(from: text.startIndex, to: range.lowerBound)
        let len = text.distance(from: range.lowerBound, to: range.upperBound)
        return ProseHighlightSpan(
            id: id,
            startOffset: start,
            length: len,
            category: category,
            label: label,
            explanation: explanation
        )
    }
}

/// 【职责说明】：渲染带有内联下划线、彩色高亮药丸芯片及可展开苏格拉底诊断注释卡的费曼文本阐释视图。
/// 【设计模式】：复合展示视图模式 (Composite Rich Prose View)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与无障碍设计规范，保留 5pt 舒适行距并确保诊断标签触控区域 >= 44pt。
public struct InlineHighlightedProseView: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let prose: String
    private let spans: [ProseHighlightSpan]
    private let emptyPlaceholder: String
    private let showsLegendStrip: Bool
    private let compactLegend: Bool
    private let embedsOwnSurface: Bool
    private let usesHorizontalChipRail: Bool
    private let onSpanSelected: ((ProseHighlightSpan) -> Void)?

    @State private var selectedSpanID: String?

    /// 创建费曼富文本高亮诊断渲染器。
    ///
    /// - 【业务意图】：用柔和内联划词与可点击诊断详情替代晦涩打分数字，让学习者一眼定位哪里在“靠术语蒙混过关”。
    /// - 【边界条件】：当 `prose` 仅包含空白字符时显示 `emptyPlaceholder`；越界或重叠 `spans` 会被安全裁剪而不会崩溃；`embedsOwnSurface` 设为 `false` 时省去冗余嵌套边框卡片以维持双端紧凑扁平编辑层，`usesHorizontalChipRail` 开启时采用单行横向滚动芯片轨避免两行折行截断。
    /// - 【副作用说明】：点击高亮芯片会切换内联解释面板展开态并调用可选 `onSpanSelected` 回调。
    public init(
        prose: String,
        spans: [ProseHighlightSpan],
        emptyPlaceholder: String = "Write a plain-English explanation to inspect jargon traps, hand-waving phrases, and causal chains.",
        showsLegendStrip: Bool = true,
        compactLegend: Bool = false,
        embedsOwnSurface: Bool = true,
        usesHorizontalChipRail: Bool = false,
        onSpanSelected: ((ProseHighlightSpan) -> Void)? = nil
    ) {
        self.prose = prose
        self.spans = spans
        self.emptyPlaceholder = emptyPlaceholder
        self.showsLegendStrip = showsLegendStrip
        self.compactLegend = compactLegend
        self.embedsOwnSurface = embedsOwnSurface
        self.usesHorizontalChipRail = usesHorizontalChipRail
        self.onSpanSelected = onSpanSelected
    }

    /// 渲染包含可选图例条、富文本正文卡片、可点击芯片流以及展开诊断详解卡的完整组合视图。
    ///
    /// - 【业务意图】：在暗夜天文台与白昼星历纸面下均保证下划线、高亮色块和注解说明的高对比度可读性。
    /// - 【边界条件】：高亮胶囊采用流式横向布局或 `ScrollView(.horizontal)` 避免窄屏溢出。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let trimmed = prose.trimmingCharacters(in: .whitespacesAndNewlines)

        VStack(alignment: .leading, spacing: compactLegend ? 3.0 : theme.layout.spacingSM) {
            if showsLegendStrip && !spans.isEmpty {
                categoryLegendStrip
            }

            if trimmed.isEmpty {
                Text(emptyPlaceholder)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(embedsOwnSurface ? theme.layout.spacingMD : 2.0)
                    .modifier(OptionalRecessedBezelModifier(enabled: embedsOwnSurface))
            } else if !embedsOwnSurface {
                if compactLegend {
                    Text(buildAttributedProse())
                        .font(.system(.subheadline, design: .default))
                        .foregroundStyle(theme.colors.inkPrimary)
                        .lineSpacing(4.0)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(buildAttributedProse())
                        .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                        .lineSpacing(4.5)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else if compactLegend {
                Text(buildAttributedProse())
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10.0)
                    .padding(.vertical, 6.0)
                    .background {
                        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                            .overlay {
                                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                    .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                            }
                    }
            } else {
                Text(buildAttributedProse())
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16.0)
                    .padding(.vertical, 14.0)
                    .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
            }

            if !spans.isEmpty {
                interactiveSpanChips
            }

            if let selectedSpan = resolvedSelectedSpan {
                diagnosticCalloutCard(for: selectedSpan)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: selectedSpanID)
    }

    @ViewBuilder
    private var categoryLegendStrip: some View {
        let presentCategories = orderedPresentCategories

        if compactLegend {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8.0) {
                    compactLegendBadges(categories: presentCategories)
                }

                ProseChipFlowLayout(horizontalSpacing: 8.0, verticalSpacing: 4.0) {
                    compactLegendBadges(categories: presentCategories)
                }
            }
        } else {
            ProseChipFlowLayout(
                horizontalSpacing: theme.layout.spacingXS,
                verticalSpacing: 6.0
            ) {
                ForEach(presentCategories, id: \.self) { category in
                    let colors = categoryColors(for: category)
                    HStack(spacing: 5.0) {
                        Image(systemName: category.symbolName)
                            .font(.system(size: 11.0, weight: .semibold))
                            .foregroundStyle(colors.readable)

                        Text(category.badgeTitle.uppercased())
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 8.0)
                    .padding(.vertical, 4.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder
    private func compactLegendBadges(categories: [ProseHighlightCategory]) -> some View {
        ForEach(categories, id: \.self) { category in
            let colors = categoryColors(for: category)
            HStack(spacing: 4.0) {
                Circle()
                    .fill(colors.readable)
                    .frame(width: 6.0, height: 6.0)

                Text(category.compactLegendTitle)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
    }

    @ViewBuilder
    private var interactiveSpanChips: some View {
        if usesHorizontalChipRail {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.0) {
                    spanChipButtons
                }
                .padding(.vertical, 1.0)
                .padding(.trailing, 14.0)
            }
            .mask {
                Group {
                    if spans.count >= 3 {
                        LinearGradient(
                            stops: [
                                .init(color: .black, location: 0.0),
                                .init(color: .black, location: 0.91),
                                .init(color: .clear, location: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    } else {
                        Color.black
                    }
                }
            }
        } else {
            ProseChipFlowLayout(
                horizontalSpacing: theme.layout.spacingXS,
                verticalSpacing: compactLegend ? 0.0 : 4.0
            ) {
                spanChipButtons
            }
        }
    }

    @ViewBuilder
    private var spanChipButtons: some View {
        ForEach(spans) { span in
            let isSelected = selectedSpanID == span.id
            let colors = categoryColors(for: span.category)

            Button {
                if selectedSpanID == span.id {
                    selectedSpanID = nil
                } else {
                    selectedSpanID = span.id
                    onSpanSelected?(span)
                }
            } label: {
                HStack(spacing: 6.0) {
                    Image(systemName: span.category.symbolName)
                        .font(.system(size: 12.0, weight: .semibold))

                    Text(span.label)
                        .font(.system(.caption, design: .default, weight: isSelected ? .semibold : .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .foregroundStyle(isSelected ? colors.readable : theme.colors.inkPrimary)
                .padding(.horizontal, 10.0)
                .padding(.vertical, 5.5)
                .fixedSize(horizontal: usesHorizontalChipRail, vertical: false)
                .background {
                    if isSelected {
                        ZStack {
                            Capsule(style: .continuous)
                                .fill(theme.colors.surfaceElevated)
                            Capsule(style: .continuous)
                                .fill(colors.vivid.opacity(theme.isDark ? 0.22 : 0.14))
                        }
                    } else {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }
                }
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(
                            isSelected ? colors.vivid : theme.colors.borderHairline,
                            lineWidth: isSelected ? 1.4 : theme.layout.hairlineWidth
                        )
                }
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(span.category.badgeTitle): \(span.label)")
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        }
    }

    private func diagnosticCalloutCard(for span: ProseHighlightSpan) -> some View {
        let colors = categoryColors(for: span.category)

        return VStack(alignment: .leading, spacing: 6.0) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: span.category.symbolName)
                    .font(.system(size: 13.0, weight: .semibold))
                    .foregroundStyle(colors.readable)

                Text(span.category.badgeTitle.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: colors.readable)

                Spacer()

                Button {
                    selectedSpanID = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11.0, weight: .bold))
                        .foregroundStyle(theme.colors.inkMuted)
                        .frame(
                            width: theme.layout.minimumTouchTarget,
                            height: theme.layout.minimumTouchTarget
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss diagnostic note")
            }

            Text("\"\(span.label)\"")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(span.explanation)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .overlay,
            showCornerTicks: false,
            accentBorderColor: colors.vivid.opacity(0.6)
        )
    }

    private func buildAttributedProse() -> AttributedString {
        var attributed = AttributedString(prose)
        let totalCount = prose.count
        guard totalCount > 0 else { return attributed }

        for span in spans {
            guard span.length > 0, span.startOffset < totalCount else { continue }
            let clampedEnd = min(span.startOffset + span.length, totalCount)
            guard clampedEnd > span.startOffset else { continue }

            let lowerStrIdx = prose.index(prose.startIndex, offsetBy: span.startOffset)
            let upperStrIdx = prose.index(prose.startIndex, offsetBy: clampedEnd)

            guard let lowerAttrIdx = AttributedString.Index(lowerStrIdx, within: attributed),
                  let upperAttrIdx = AttributedString.Index(upperStrIdx, within: attributed),
                  lowerAttrIdx < upperAttrIdx else {
                continue
            }

            let attrRange = lowerAttrIdx..<upperAttrIdx
            let colors = categoryColors(for: span.category)
            let isSelected = selectedSpanID == span.id

            attributed[attrRange].foregroundColor = colors.readable
            attributed[attrRange].backgroundColor = colors.vivid.opacity(
                isSelected ? (theme.isDark ? 0.28 : 0.20) : (theme.isDark ? 0.14 : 0.10)
            )
            attributed[attrRange].underlineStyle = Text.LineStyle(
                pattern: span.category.underlinePattern,
                color: colors.vivid
            )
        }
        Self.applyNonBreakingUnitSlashes(to: &attributed)
        return attributed
    }

    private static func applyNonBreakingUnitSlashes(to attributed: inout AttributedString) {
        let protectedUnits = ["km/s", "m/s", "km/h", "°/day", "°/hr", "rad/s"]
        for unit in protectedUnits {
            guard let slashStrIdx = unit.firstIndex(of: "/") else { continue }
            let slashOffset = unit.distance(from: unit.startIndex, to: slashStrIdx)
            var searchStartOffset = 0
            while searchStartOffset < attributed.characters.count {
                let startIdx = attributed.characters.index(attributed.startIndex, offsetBy: searchStartOffset)
                guard let matchRange = attributed[startIdx..<attributed.endIndex].range(of: unit) else {
                    break
                }
                let matchStartOffset = attributed.characters.distance(from: attributed.startIndex, to: matchRange.lowerBound)
                let slashIdx = attributed.characters.index(matchRange.lowerBound, offsetBy: slashOffset)
                let afterSlashIdx = attributed.characters.index(after: slashIdx)
                let slashRange = slashIdx..<afterSlashIdx

                var joinedSlash = AttributedString("\u{2060}/\u{2060}")
                if let firstRun = attributed[slashRange].runs.first {
                    joinedSlash.foregroundColor = firstRun.foregroundColor
                    joinedSlash.backgroundColor = firstRun.backgroundColor
                    joinedSlash.underlineStyle = firstRun.underlineStyle
                }
                attributed.replaceSubrange(slashRange, with: joinedSlash)

                // 若单位前由空格与数字相连（如 "7.66 km/s"），替换为 U+00A0 防止数字和单位跨行拆分
                if matchStartOffset >= 2 {
                    let spaceIdx = attributed.characters.index(attributed.startIndex, offsetBy: matchStartOffset - 1)
                    let digitCheckIdx = attributed.characters.index(attributed.startIndex, offsetBy: matchStartOffset - 2)
                    if attributed.characters[spaceIdx] == " ",
                       attributed.characters[digitCheckIdx].isNumber {
                        let spaceRange = spaceIdx..<attributed.characters.index(after: spaceIdx)
                        var nbsp = AttributedString("\u{00A0}")
                        if let spaceRun = attributed[spaceRange].runs.first {
                            nbsp.foregroundColor = spaceRun.foregroundColor
                            nbsp.backgroundColor = spaceRun.backgroundColor
                            nbsp.underlineStyle = spaceRun.underlineStyle
                        }
                        attributed.replaceSubrange(spaceRange, with: nbsp)
                    }
                }
                // 替换 `/` 为 `⁠/⁠` 后字符数增加 2，跳过本次匹配尾部防止重复命中
                searchStartOffset = matchStartOffset + unit.count + 2
            }
        }
    }

    private var resolvedSelectedSpan: ProseHighlightSpan? {
        if let selectedSpanID {
            return spans.first(where: { $0.id == selectedSpanID })
        }
        return nil
    }

    private var orderedPresentCategories: [ProseHighlightCategory] {
        var seen = Set<ProseHighlightCategory>()
        var result: [ProseHighlightCategory] = []
        for span in spans where !seen.contains(span.category) {
            seen.insert(span.category)
            result.append(span.category)
        }
        return result
    }

    private func categoryColors(for category: ProseHighlightCategory) -> (vivid: Color, readable: Color) {
        let readable = category.readableAccentColor(in: theme)
        switch category {
        case .jargonTrap:
            return (theme.colors.accentGold, readable)
        case .handWaving:
            return (theme.colors.semanticViolet, readable)
        case .circularReasoning:
            return (theme.colors.semanticCoral, readable)
        case .verifiedInsight:
            return (theme.colors.semanticEmerald, readable)
        case .keyConcept:
            return (theme.colors.accentCyan, readable)
        }
    }
}

/// 【职责说明】：确定性自动换行流式布局容器，在有限宽度内逐行排布图例徽章与高亮诊断芯片，消除右侧溢出与系统重测崩溃风险。
/// 【设计模式】：自定义 SwiftUI `Layout` 容器（Deterministic Flow Layout）。
/// 【设计原则】：遵循单一职责原则(SRP)与静态确定性尺寸契约（禁止嵌套 `ViewThatFits` 包装 `ForEach`）。
private struct ProseChipFlowLayout: Layout {
    let horizontalSpacing: CGFloat
    let verticalSpacing: CGFloat

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let metrics = layoutMetrics(maxWidth: maxWidth, subviews: subviews)
        let resolvedWidth = maxWidth.isFinite ? maxWidth : metrics.contentWidth
        return CGSize(width: resolvedWidth, height: metrics.totalHeight)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let maxWidth = bounds.width > 0 ? bounds.width : (proposal.width ?? .infinity)
        let metrics = layoutMetrics(maxWidth: maxWidth, subviews: subviews)
        for placement in metrics.placements {
            subviews[placement.index].place(
                at: CGPoint(x: bounds.minX + placement.origin.x, y: bounds.minY + placement.origin.y),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: placement.size.width, height: placement.size.height)
            )
        }
    }

    private func layoutMetrics(
        maxWidth: CGFloat,
        subviews: Subviews
    ) -> (contentWidth: CGFloat, totalHeight: CGFloat, placements: [(index: Int, origin: CGPoint, size: CGSize)]) {
        let childProposal = ProposedViewSize(width: maxWidth.isFinite ? maxWidth : nil, height: nil)
        var placements: [(index: Int, origin: CGPoint, size: CGSize)] = []
        placements.reserveCapacity(subviews.count)

        var cursorX: CGFloat = 0.0
        var cursorY: CGFloat = 0.0
        var currentRowHeight: CGFloat = 0.0
        var maxRowWidth: CGFloat = 0.0

        for (index, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(childProposal)
            if cursorX > 0.0 && maxWidth.isFinite && cursorX + size.width > maxWidth + 0.5 {
                maxRowWidth = max(maxRowWidth, cursorX - horizontalSpacing)
                cursorX = 0.0
                cursorY += currentRowHeight + verticalSpacing
                currentRowHeight = 0.0
            }
            placements.append((index, CGPoint(x: cursorX, y: cursorY), size))
            cursorX += size.width + horizontalSpacing
            currentRowHeight = max(currentRowHeight, size.height)
        }

        if cursorX > 0.0 {
            maxRowWidth = max(maxRowWidth, cursorX - horizontalSpacing)
        }
        let totalHeight = subviews.isEmpty ? 0.0 : (cursorY + currentRowHeight)
        return (maxRowWidth, totalHeight, placements)
    }
}

/// 【职责说明】：根据 `embedsOwnSurface` 标志决定是否为富文本空占位容器附加嵌入式底座边框。
/// 【设计模式】：视图修饰器（Conditional Bezel ViewModifier）。
/// 【设计原则】：遵循单一职责原则(SRP)。
private struct OptionalRecessedBezelModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.apsisInstrumentBezel(tone: .recessed, showCornerTicks: false)
        } else {
            content
        }
    }
}
