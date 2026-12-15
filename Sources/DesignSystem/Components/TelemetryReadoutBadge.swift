import Foundation
import SwiftUI

/// 【职责说明】：标识遥测读数胶囊或数据行的语义视觉色调，与物理及费曼诊断状态色彩系统保持一致。
/// 【设计模式】：语义色彩策略键 (Tone Strategy Key)。
/// 【设计原则】：遵循开闭原则 (OCP)，通过语义名称而非裸色值驱动读数徽章着色。
public enum TelemetryTone: String, CaseIterable, Sendable, Hashable, Codable {

    /// 默认中性仪器色调。
    case neutral

    /// 拱点黄金焦点色调（近拱点、能量峰值、关键阈值）。
    case gold

    /// 矢量青/钴蓝色调（速度、光学焦距、即时仿真向量）。
    case cyan

    /// 翡翠绿验证色调（闭合稳定、验证通过、清晰度达标）。
    case emerald

    /// 珊瑚红异常警示色调（逃逸、色差、注入故障）。
    case coral

    /// 紫罗兰提示色调（苏格拉底追问、衍射角特征）。
    case violet

    /// 根据当前主题解析对应色调的生动图形色（用于描边、指针和节点点缀）与 WCAG 可读文本色。
    ///
    /// - 【业务意图】：集中提供一致的色调双色对映射，避免在多个仪器组件内部重复编写相同 `switch` 逻辑。
    /// - 【边界条件】：全枚举穷举覆盖所有 6 种语义色调。
    /// - 【副作用说明】：无副作用。
    public func colorPair(in theme: ApsisTheme) -> (vivid: Color, readable: Color) {
        switch self {
        case .neutral:
            return (theme.colors.inkSecondary, theme.colors.inkPrimary)
        case .gold:
            return (theme.colors.accentGold, theme.colors.accentGoldReadable)
        case .cyan:
            return (theme.colors.accentCyan, theme.colors.accentCyanReadable)
        case .emerald:
            return (theme.colors.semanticEmerald, theme.colors.semanticEmeraldReadable)
        case .coral:
            return (theme.colors.semanticCoral, theme.colors.semanticCoralReadable)
        case .violet:
            return (theme.colors.semanticViolet, theme.colors.semanticVioletReadable)
        }
    }
}

/// 【职责说明】：描述单条通用物理或系统遥测数据条目的数据结构，严格与业务领域模型解耦。
/// 【设计模式】：展示数据传输对象 (Presentation DTO)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，供轨道、光学与天体实验室共同复用。
public struct TelemetryItem: Identifiable, Sendable, Equatable {

    /// 条目唯一标识。
    public let id: String

    /// 参数名称（如 `"PERIAPSIS"`、`"FOCAL LENGTH"`）。
    public let label: String

    /// 数值文本（如 `"420.5"`、`"0.241"`）。
    public let value: String

    /// 可选物理单位（如 `"km"`、`"mm"`、`"°"`）。
    public let unit: String?

    /// 遥测色调语义等级。
    public let tone: TelemetryTone

    /// 可选 SF Symbols 图标名。
    public let systemImage: String?

    /// 创建通用遥测展示条目。
    ///
    /// - 【业务意图】：将任意实验数值与单位格式化为可直接投入仪表行或胶囊的只读数据模型。
    /// - 【边界条件】：未显式传入 `id` 时默认使用 `label` 保证列表 diff 稳定。
    /// - 【副作用说明】：无副作用。
    public init(
        id: String? = nil,
        label: String,
        value: String,
        unit: String? = nil,
        tone: TelemetryTone = .neutral,
        systemImage: String? = nil
    ) {
        self.id = id ?? label
        self.label = label
        self.value = value
        self.unit = unit
        self.tone = tone
        self.systemImage = systemImage
    }
}

/// 【职责说明】：控制 `TelemetryReadoutBadge` 在网格或横排工具条中的内部排版模式，避免网格内邻接卡片高度参差不齐。
/// 【设计模式】：展示排版策略枚举 (Layout Strategy Enum)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与零截断自适应对齐原则。
public enum TelemetryBadgeLayoutStyle: Sendable, Equatable {
    /// 宽幅自动切换单行与双行堆叠模式（默认用于悬浮画布 HUD 条）。
    case adaptive
    /// 统一上下双行左对齐等高卡片模式（专门消除多列 KPI 网格锯齿折行与参差高度）。
    case stackedCard
    /// 始终紧致单行不换行模式（用于单行顶部工具槽）。
    case compactInline
}

/// 【职责说明】：灵感源自 Sky Guide 的轻量遥测悬浮胶囊，紧凑展示键名、等宽数值与单位。
/// 【设计模式】：展示叶子组件模式 (Presentational Leaf Component)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与无障碍自适应原则，采用 `ViewThatFits` 防止窄屏文字被省略截断。
public struct TelemetryReadoutBadge: View {

    @Environment(\.apsisTheme) private var theme

    private let label: String
    private let value: String
    private let unit: String?
    private let tone: TelemetryTone
    private let systemImage: String?
    private let layoutStyle: TelemetryBadgeLayoutStyle

    /// 通过离散字段构造遥测悬浮胶囊。
    ///
    /// - 【业务意图】：在天球画布角落、光学轨道顶部或状态条上呈现精密、即读的定量遥测指标。
    /// - 【边界条件】：当水平宽度紧张时会自动调整排列紧凑度并保持等宽数字不折行截断；支持 `.stackedCard` 保证网格对齐等高。
    /// - 【副作用说明】：无副作用。
    public init(
        label: String,
        value: String,
        unit: String? = nil,
        tone: TelemetryTone = .neutral,
        systemImage: String? = nil,
        layoutStyle: TelemetryBadgeLayoutStyle = .adaptive
    ) {
        self.label = label
        self.value = value
        self.unit = unit
        self.tone = tone
        self.systemImage = systemImage
        self.layoutStyle = layoutStyle
    }

    /// 通过 `TelemetryItem` 数据结构便捷构造遥测胶囊。
    ///
    /// - 【业务意图】：简化集合数据直接映射为悬浮胶囊阵列。
    /// - 【边界条件】：透传条目所有属性及可选统一网格排版样式。
    /// - 【副作用说明】：无副作用。
    public init(
        item: TelemetryItem,
        layoutStyle: TelemetryBadgeLayoutStyle = .adaptive
    ) {
        self.init(
            label: item.label,
            value: item.value,
            unit: item.unit,
            tone: item.tone,
            systemImage: item.systemImage,
            layoutStyle: layoutStyle
        )
    }

    /// 渲染具备细边框、色调指示点与自适应排版的胶囊标签。
    ///
    /// - 【业务意图】：保证无论处于 393pt iPhone 屏幕还是大号辅助字号下，读数都保持完整清晰。
    /// - 【边界条件】：显式合并无障碍标签与读数，便于 VoiceOver 一次播报完整物理含义。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let colors = tone.colorPair(in: theme)

        Group {
            switch layoutStyle {
            case .stackedCard:
                stackedCardContent(colors: colors)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

            case .compactInline:
                inlineContent(colors: colors)

            case .adaptive:
                ViewThatFits(in: .horizontal) {
                    inlineContent(colors: colors)
                    stackedCardContent(colors: colors)
                }
            }
        }
        .padding(.horizontal, 11.0)
        .padding(.vertical, 8.0)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.colors.surfaceOverlay.opacity(theme.isDark ? 0.90 : 0.95))
        }
        .overlay {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .strokeBorder(
                    tone == .neutral ? theme.colors.borderHairline : colors.vivid.opacity(0.45),
                    lineWidth: theme.layout.hairlineWidth
                )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(label)
        .accessibilityValue(combinedValueText)
    }

    private func inlineContent(colors: (vivid: Color, readable: Color)) -> some View {
        HStack(spacing: 8.0) {
            indicatorGlyph(vivid: colors.vivid, readable: colors.readable)

            Text(label.uppercased())
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                .fixedSize(horizontal: true, vertical: false)

            valueUnitStack(readable: colors.readable)
        }
    }

    private func stackedCardContent(colors: (vivid: Color, readable: Color)) -> some View {
        VStack(alignment: .leading, spacing: 4.0) {
            HStack(spacing: 5.0) {
                indicatorGlyph(vivid: colors.vivid, readable: colors.readable)
                Text(label.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .allowsTightening(true)
            }

            valueUnitStack(readable: colors.readable)
        }
    }

    @ViewBuilder
    private func indicatorGlyph(vivid: Color, readable: Color) -> some View {
        if let systemImage {
            Image(systemName: systemImage)
                .font(.system(size: 11.0, weight: .semibold))
                .foregroundStyle(readable)
        } else {
            Circle()
                .fill(vivid)
                .frame(width: 6.0, height: 6.0)
        }
    }

    private func valueUnitStack(readable: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5.0) {
            Text(value)
                .apsisTextStyle(.telemetryValue, color: readable, clampDynamicType: true)
                .fixedSize(horizontal: true, vertical: false)

            if let unit, !unit.isEmpty {
                Text(unit)
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private var combinedValueText: String {
        if let unit, !unit.isEmpty {
            return "\(value) \(unit)"
        }
        return value
    }
}

/// 【职责说明】：专为仪器检视栏与 393pt iPhone 页面设计的键值遥测行，利用 `ViewThatFits` 自动在单行与堆叠布局间无缝切换。
/// 【设计模式】：自适应布局组合组件 (Responsive Composite View)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与布局防溢流约束，彻底消除多字段文本截断与省略号现象。
public struct TelemetryReadoutRow: View {

    @Environment(\.apsisTheme) private var theme

    private let item: TelemetryItem
    private let showsBottomHairline: Bool

    /// 创建自适应遥测键值行。
    ///
    /// - 【业务意图】：在宽屏面板呈现优雅左右对齐表行，在 393pt 窄屏或大字号下自动折叠为上下双行。
    /// - 【边界条件】：可配置是否绘制底部分割细线。
    /// - 【副作用说明】：无副作用。
    public init(item: TelemetryItem, showsBottomHairline: Bool = true) {
        self.item = item
        self.showsBottomHairline = showsBottomHairline
    }

    /// 渲染通过 `ViewThatFits(in: .horizontal)` 实现零截断自适应排版的键值对行。
    ///
    /// - 【业务意图】：保持等宽数值右侧对齐扫视感，同时确保长键名不会挤压数字导致省略号。
    /// - 【边界条件】：支持辅助功能大字体垂直展开。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let colors = item.tone.colorPair(in: theme)

        VStack(spacing: 0.0) {
            ViewThatFits(in: .horizontal) {
                // 宽裕布局：左右对齐单行遥测行
                HStack(alignment: .firstTextBaseline, spacing: theme.layout.spacingSM) {
                    keyLabelCluster(colors: colors)
                        .fixedSize(horizontal: true, vertical: false)

                    Spacer(minLength: theme.layout.spacingSM)

                    valueCluster(readable: colors.readable)
                        .fixedSize(horizontal: true, vertical: false)
                }

                // 紧凑回退布局：垂直堆叠，键值 100% 完整展示
                VStack(alignment: .leading, spacing: 4.0) {
                    keyLabelCluster(colors: colors)
                    valueCluster(readable: colors.readable)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 9.0)

            if showsBottomHairline {
                Rectangle()
                    .fill(theme.colors.borderHairline.opacity(0.65))
                    .frame(height: theme.layout.hairlineWidth)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.label)
        .accessibilityValue(item.unit.map { "\(item.value) \($0)" } ?? item.value)
    }

    private func keyLabelCluster(colors: (vivid: Color, readable: Color)) -> some View {
        HStack(spacing: 7.0) {
            if let systemImage = item.systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 12.0, weight: .medium))
                    .foregroundStyle(colors.readable)
            } else if item.tone != .neutral {
                Circle()
                    .fill(colors.vivid)
                    .frame(width: 6.0, height: 6.0)
            }

            Text(item.label.uppercased())
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
        }
    }

    private func valueCluster(readable: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4.0) {
            Text(item.value)
                .apsisTextStyle(.telemetryValue, color: readable)

            if let unit = item.unit, !unit.isEmpty {
                Text(unit)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            }
        }
    }
}

/// 【职责说明】：将一组 `TelemetryItem` 封装于精密天文台仪器外壳内的结构化遥测表盘区块。
/// 【设计模式】：容器复合模式 (Composite Panel Container)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)，统一管理多行遥测的标题、边线与分割规则。
public struct TelemetryGridSection: View {

    @Environment(\.apsisTheme) private var theme

    private let title: String
    private let items: [TelemetryItem]
    private let badgeText: String?

    /// 构造结构化遥测清单仪器卡片。
    ///
    /// - 【业务意图】：集中渲染一组相互关联的观测参数（如轨道六根数或近轴光学参数组）。
    /// - 【边界条件】：当 `items` 为空时展示紧凑无数据提示文案而不显示空白外壳。
    /// - 【副作用说明】：无副作用。
    public init(
        title: String,
        items: [TelemetryItem],
        badgeText: String? = nil
    ) {
        self.title = title
        self.items = items
        self.badgeText = badgeText
    }

    /// 渲染带角标外壳的遥测读数区块。
    ///
    /// - 【业务意图】：统一所有工作台右侧检视区与紧凑底部抽屉的数据表格视觉风格。
    /// - 【边界条件】：最后一行自动省略底部分割细线。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(spacing: theme.layout.spacingXS) {
                Text(title.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

                Spacer()

                if let badgeText, !badgeText.isEmpty {
                    Text(badgeText.uppercased())
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .padding(.horizontal, 8.0)
                        .padding(.vertical, 3.0)
                        .background {
                            Capsule(style: .continuous)
                                .fill(theme.colors.surfacePrimary)
                        }
                }
            }
            .padding(.bottom, 2.0)

            if items.isEmpty {
                Text("No active telemetry channels")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    .padding(.vertical, 8.0)
            } else {
                VStack(spacing: 0.0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        TelemetryReadoutRow(
                            item: item,
                            showsBottomHairline: index < items.count - 1
                        )
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }
}
