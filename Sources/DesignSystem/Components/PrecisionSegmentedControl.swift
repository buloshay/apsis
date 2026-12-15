import Foundation
import SwiftUI

/// 【职责说明】：描述精密仪器分段开关的单个候选项模型，支持强类型枚举绑定与无障碍测试标识。
/// 【设计模式】：泛型选项描述符 (Generic Option Descriptor)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与 Swift 6 并发模型，约束泛型值符合 `Hashable & Sendable`。
public struct PrecisionSegmentedOption<Value: Hashable & Sendable>: Identifiable, Sendable, Equatable {

    /// 与外部状态绑定的强类型枚举或键值。
    public let value: Value

    /// 面向英语用户的简短清晰标签文字。
    public let title: String

    /// 可选 SF Symbols 图标名。
    public let systemImage: String?

    /// 可选 UI 自动化测试专用无障碍标识符。
    public let accessibilityIdentifier: String?

    /// 满足 `Identifiable` 协议的稳定标识符。
    public var id: Value { value }

    /// 构造分段开关单个选项。
    ///
    /// - 【业务意图】：允许观测台切换诸如“投影模式”“积分器策略”“受众对象”“主题切换”等参数而无需耦合业务类型。
    /// - 【边界条件】：`title` 保持简短以免移动端窄屏挤压。
    /// - 【副作用说明】：无副作用。
    public init(
        value: Value,
        title: String,
        systemImage: String? = nil,
        accessibilityIdentifier: String? = nil
    ) {
        self.value = value
        self.title = title
        self.systemImage = systemImage
        self.accessibilityIdentifier = accessibilityIdentifier
    }
}

/// 【职责说明】：定制触感仪器药丸分段切换控件，抛弃系统默认灰底 `Picker`，在暗夜和白昼模式下呈现精密滑动推键质感。
/// 【设计模式】：泛型受控组件模式 (Generic Controlled Component)。
/// 【设计原则】：遵循开闭原则 (OCP) 与反同质化规范，确保最小 44pt 触控热区、等宽清晰度与无障碍辅助特性。
public struct PrecisionSegmentedControl<Value: Hashable & Sendable>: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let options: [PrecisionSegmentedOption<Value>]
    @Binding private var selection: Value
    private let accentStyle: TelemetryTone
    private let accessibilityTitle: String?
    private let onSelect: ((Value) -> Void)?

    @Namespace private var pillNamespace
    @State private var measuredWidth: CGFloat = 0.0

    /// 创建定制触感仪器分段切换器。
    ///
    /// - 【业务意图】：替代平庸系统分段控件，用于模式切换（如 `2D / 3D`、`Equatorial / Horizon`、`Midnight / Ivory`）。
    /// - 【边界条件】：根据实测容器宽度确定性切换标准等宽、紧凑等宽或横向滚动轨道，防止文字截断与异步布局重入。
    /// - 【副作用说明】：选中项变更时更新 `selection` 绑定并调用可选 `onSelect` 反馈钩子。
    public init(
        options: [PrecisionSegmentedOption<Value>],
        selection: Binding<Value>,
        accentTone: TelemetryTone = .cyan,
        accessibilityTitle: String? = nil,
        onSelect: ((Value) -> Void)? = nil
    ) {
        self.options = options
        self._selection = selection
        self.accentStyle = accentTone
        self.accessibilityTitle = accessibilityTitle
        self.onSelect = onSelect
    }

    /// 渲染凹槽导轨与滑动激活药丸切换器。
    ///
    /// - 【业务意图】：在暗夜天文台下体现发光金属推键感，在白昼星历模式下呈现清晰纸白抬升卡片推键感。
    /// - 【边界条件】：当系统开启“减弱动态效果”时直接瞬时切换选中滑块，避免不必要的位移动画。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        let effectiveWidth = measuredWidth > 0.0
            ? measuredWidth
            : (horizontalSizeClass == .compact ? 361.0 : 520.0)

        Group {
            if estimatedRegularWidth <= effectiveWidth {
                segmentedRail(expandsEvenly: true, compact: false)
            } else if estimatedCompactWidth <= effectiveWidth {
                segmentedRail(expandsEvenly: true, compact: true)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    segmentedRail(expandsEvenly: false, compact: true)
                }
            }
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            if abs(newWidth - measuredWidth) > 1.0 {
                measuredWidth = newWidth
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityTitle ?? "Mode Selector")
    }

    private var estimatedRegularWidth: CGFloat {
        estimatedRailWidth(compact: false)
    }

    private var estimatedCompactWidth: CGFloat {
        estimatedRailWidth(compact: true)
    }

    private func estimatedRailWidth(compact: Bool) -> CGFloat {
        let spacing: CGFloat = compact ? 2.5 : 4.0
        let itemPadding: CGFloat = compact ? 12.0 : 24.0
        let charWidth: CGFloat = compact ? 6.8 : 8.4
        let iconWidth: CGFloat = compact ? 14.5 : 19.0
        let iconGap: CGFloat = compact ? 3.5 : 6.0

        let itemWidths = options.reduce(CGFloat.zero) { partial, option in
            let textWidth = CGFloat(option.title.count) * charWidth
            let mediaWidth = option.systemImage != nil ? (iconWidth + iconGap) : 0.0
            return partial + textWidth + mediaWidth + itemPadding
        }
        let interSpacing = CGFloat(max(0, options.count - 1)) * spacing
        return itemWidths + interSpacing + 8.0
    }

    private func segmentedRail(expandsEvenly: Bool, compact: Bool) -> some View {
        let trackRadius = theme.layout.radiusControl + 2.0

        return HStack(spacing: compact ? 2.5 : 4.0) {
            ForEach(options) { option in
                segmentButton(for: option, expandsEvenly: expandsEvenly, compact: compact)
            }
        }
        .padding(4.0)
        .background {
            RoundedRectangle(cornerRadius: trackRadius, style: .continuous)
                .fill(theme.isDark ? theme.colors.canvasVoid.opacity(0.9) : theme.colors.surfacePrimary)
        }
        .overlay {
            RoundedRectangle(cornerRadius: trackRadius, style: .continuous)
                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
        }
    }

    private func segmentButton(
        for option: PrecisionSegmentedOption<Value>,
        expandsEvenly: Bool,
        compact: Bool
    ) -> some View {
        let isSelected = selection == option.value
        let accent = resolvedAccentColors

        return Button {
            guard selection != option.value else { return }
            if reduceMotion {
                selection = option.value
            } else {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                    selection = option.value
                }
            }
            onSelect?(option.value)
        } label: {
            HStack(spacing: compact ? 3.5 : 6.0) {
                if let systemImage = option.systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: compact ? 11.5 : 13.0, weight: isSelected ? .semibold : .medium))
                }

                Text(option.title)
                    .font(
                        .system(
                            size: compact ? 12.0 : 14.0,
                            weight: isSelected ? .semibold : .medium,
                            design: .default
                        )
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(compact ? 0.78 : 1.0)
                    .allowsTightening(true)
                    .fixedSize(horizontal: !compact || !expandsEvenly, vertical: false)
            }
            .foregroundStyle(isSelected ? accent.readable : theme.colors.inkSecondary)
            .padding(.horizontal, compact ? 6.0 : 12.0)
            .frame(maxWidth: expandsEvenly ? .infinity : nil)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .contentShape(Rectangle())
            .background {
                if isSelected {
                    let pillShape = RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    pillShape
                        .fill(theme.isDark ? theme.colors.surfaceOverlay : theme.colors.surfaceElevated)
                        .overlay {
                            pillShape
                                .strokeBorder(
                                    accent.vivid.opacity(theme.isDark ? 0.62 : 0.48),
                                    lineWidth: theme.layout.hairlineWidth
                                )
                        }
                        .shadow(
                            color: theme.elevation.shadowColor,
                            radius: theme.isDark ? 6.0 : 4.0,
                            x: 0.0,
                            y: theme.isDark ? 0.0 : 2.0
                        )
                        .matchedGeometryEffect(id: "apsis.segment.pill", in: pillNamespace)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier(option.accessibilityIdentifier ?? "")
    }

    private var resolvedAccentColors: (vivid: Color, readable: Color) {
        accentStyle.colorPair(in: theme)
    }
}
