import Foundation
import SwiftUI

/// 【职责说明】：描述底部悬浮天文台停靠舱中的单个导航项或工具按钮描述符。
/// 【设计模式】：泛型导航项描述符 (Generic Navigation Item Descriptor)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，不绑定任何应用层路由枚举。
public struct ObservatoryDockItem<Tab: Hashable & Sendable>: Identifiable, Sendable, Equatable {

    /// 强类型页签标识。
    public let tab: Tab

    /// 面向英语用户的极简导航标签名（建议 1 词，如 `"Orbits"`、`"Sky"`、`"Optics"`）。
    public let title: String

    /// SF Symbols 矢量图标名。
    public let systemImage: String

    /// UI 自动化测试稳定标识符。
    public let accessibilityIdentifier: String

    /// 可选角标数字或短状态文本（如待复习到期数 `"4"`）。
    public let badgeText: String?

    /// 满足 `Identifiable` 协议的标识。
    public var id: Tab { tab }

    /// 构造悬浮导航停靠舱条目。
    ///
    /// - 【业务意图】：将模块入口描述标准化，以便在 iPhone 底部安全区胶囊栏和 iPad 悬浮条中一致渲染。
    /// - 【边界条件】：默认无角标；建议 `title` 控制在 10 个字符内以适配 393pt 五分栏。
    /// - 【副作用说明】：无副作用。
    public init(
        tab: Tab,
        title: String,
        systemImage: String,
        accessibilityIdentifier: String,
        badgeText: String? = nil
    ) {
        self.tab = tab
        self.title = title
        self.systemImage = systemImage
        self.accessibilityIdentifier = accessibilityIdentifier
        self.badgeText = badgeText
    }
}

/// 【职责说明】：对标 Sky Guide 的悬浮磨砂仪器导航胶囊停靠栏，专为 iPhone `.safeAreaInset(edge: .bottom)` 与 iPad 浮动工具条设计。
/// 【设计模式】：泛型导航舱复合组件 (Generic Navigation Dock View)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与人机工效规范，保证全部触控热区 >= 44pt 且在 393pt 屏幕下零重叠、零遮挡。
public struct ObservatoryFloatingDock<Tab: Hashable & Sendable>: View {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let items: [ObservatoryDockItem<Tab>]
    @Binding private var selection: Tab
    private let trailingActionSymbol: String?
    private let trailingActionLabel: String?
    private let trailingActionIdentifier: String?
    private let onTrailingAction: (() -> Void)?
    private let onTabSelected: ((Tab) -> Void)?

    @Namespace private var activeDockNamespace

    /// 创建天文台悬浮磨砂胶囊导航栏。
    ///
    /// - 【业务意图】：用高精度天文硬件药丸条替代系统默认灰白底 TabView，兼顾安全区嵌入与高辨识度状态反馈。
    /// - 【边界条件】：支持 2~5 个主标签及可选右侧快速工具按钮（例如主题切换或命令面板触发器）。
    /// - 【副作用说明】：点击导航项会更新 `selection` 绑定并触发可选 `onTabSelected` 回调。
    public init(
        items: [ObservatoryDockItem<Tab>],
        selection: Binding<Tab>,
        trailingActionSymbol: String? = nil,
        trailingActionLabel: String? = nil,
        trailingActionIdentifier: String? = nil,
        onTrailingAction: (() -> Void)? = nil,
        onTabSelected: ((Tab) -> Void)? = nil
    ) {
        self.items = items
        self._selection = selection
        self.trailingActionSymbol = trailingActionSymbol
        self.trailingActionLabel = trailingActionLabel
        self.trailingActionIdentifier = trailingActionIdentifier
        self.onTrailingAction = onTrailingAction
        self.onTabSelected = onTabSelected
    }

    /// 渲染磨砂透明悬浮药丸容器、选中滑块光环以及独立辅助动作按钮。
    ///
    /// - 【业务意图】：配合外部 `.safeAreaInset(edge: .bottom)` 确保滚动正文与底部按钮永不碰撞。
    /// - 【边界条件】：自动处理不同字体大小与减弱动态效果系统设定。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        HStack(spacing: theme.layout.spacingXS) {
            mainNavigationCapsule

            if let trailingActionSymbol, let onTrailingAction {
                trailingActionButton(
                    symbol: trailingActionSymbol,
                    label: trailingActionLabel ?? "Utility Action",
                    identifier: trailingActionIdentifier ?? "apsis.dock.trailingAction",
                    action: onTrailingAction
                )
            }
        }
        .padding(.horizontal, theme.layout.spacingMD)
        .padding(.top, theme.layout.spacingSM)
        .padding(.bottom, 8.0)
        .frame(maxWidth: .infinity)
        .background {
            LinearGradient(
                stops: [
                    .init(color: theme.colors.canvasVoid.opacity(0.0), location: 0.0),
                    .init(color: theme.colors.canvasVoid.opacity(0.96), location: 0.16),
                    .init(color: theme.colors.canvasVoid, location: 0.32),
                    .init(color: theme.colors.canvasVoid, location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)
        }
    }

    private var mainNavigationCapsule: some View {
        let capsuleShape = Capsule(style: .continuous)

        return HStack(spacing: 2.0) {
            ForEach(items) { item in
                dockButton(for: item)
            }
        }
        .padding(.horizontal, 6.0)
        .padding(.vertical, 5.0)
        .background {
            ZStack {
                capsuleShape.fill(.ultraThinMaterial)
                capsuleShape.fill(
                    theme.colors.surfaceOverlay.opacity(theme.isDark ? 0.78 : 0.88)
                )
                capsuleShape.strokeBorder(
                    LinearGradient(
                        colors: [
                            (theme.isDark ? theme.colors.starBlueWhite : .white)
                                .opacity(theme.elevation.bezelSpecularOpacity),
                            theme.colors.borderHairline,
                            theme.colors.borderHairline.opacity(0.75)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: theme.layout.hairlineWidth
                )
            }
        }
        .shadow(
            color: theme.elevation.shadowColor,
            radius: theme.elevation.overlayShadowRadius,
            x: 0.0,
            y: 8.0
        )
    }

    private func dockButton(for item: ObservatoryDockItem<Tab>) -> some View {
        let isSelected = selection == item.tab
        let activeColor = theme.colors.accentCyanReadable
        let activeStroke = theme.colors.accentCyan

        return Button {
            if selection != item.tab {
                if reduceMotion {
                    selection = item.tab
                } else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                        selection = item.tab
                    }
                }
            }
            onTabSelected?(item.tab)
        } label: {
            VStack(spacing: 2.5) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: item.systemImage)
                        .font(.system(size: 16.0, weight: isSelected ? .semibold : .regular))
                        .symbolVariant(isSelected ? .fill : .none)
                        .padding(.top, 2.0)

                    if let badgeText = item.badgeText, !badgeText.isEmpty {
                        Text(badgeText)
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(theme.colors.onAccentInk)
                            .padding(.horizontal, 4.0)
                            .padding(.vertical, 1.0)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(theme.colors.accentGoldReadable)
                            }
                            .offset(x: 7.0, y: -1.5)
                    }
                }

                Text(item.title)
                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium, design: .default))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .foregroundStyle(isSelected ? activeColor : theme.colors.inkSecondary)
            .frame(maxWidth: .infinity)
            .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: 48.0)
            .contentShape(Capsule(style: .continuous))
            .background {
                if isSelected {
                    Capsule(style: .continuous)
                        .fill(activeStroke.opacity(theme.isDark ? 0.16 : 0.12))
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    activeStroke.opacity(theme.isDark ? 0.48 : 0.36),
                                    lineWidth: theme.layout.hairlineWidth
                                )
                        }
                        .matchedGeometryEffect(id: "apsis.dock.activeTab", in: activeDockNamespace)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(dockAccessibilityLabel(for: item))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier(item.accessibilityIdentifier)
    }

    private func trailingActionButton(
        symbol: String,
        label: String,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17.0, weight: .semibold))
                .foregroundStyle(theme.colors.accentGoldReadable)
                .frame(width: 50.0, height: 50.0)
                .background {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay {
                            Circle()
                                .fill(theme.colors.surfaceOverlay.opacity(theme.isDark ? 0.78 : 0.90))
                        }
                        .overlay {
                            Circle()
                                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                        }
                }
                .shadow(
                    color: theme.elevation.shadowColor,
                    radius: theme.elevation.cardShadowRadius,
                    x: 0.0,
                    y: 6.0
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }

    private func dockAccessibilityLabel(for item: ObservatoryDockItem<Tab>) -> String {
        if let badge = item.badgeText, !badge.isEmpty {
            return "\(item.title), \(badge) pending"
        }
        return item.title
    }
}
