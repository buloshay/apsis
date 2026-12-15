import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 【职责说明】：Apsis 观测台跨端主导航外壳根视图，负责收集系统色彩环境、一次性注入全局 `ApsisTheme`、处理深链接及分发 iPhone/iPad 自适应导航结构。
/// 【设计模式】：自适应组合根壳（Adaptive Shell Container）+ 主题注入边界隔离。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与无重复 `.preferredColorScheme` 规范。
public struct ApsisRootShellView: View {
    @Environment(\.colorScheme) private var systemColorScheme

    private let container: ApsisDependencyContainer
    @Bindable private var coordinator: ApsisAppCoordinator

    /// 【业务意图】：构建应用级导航根视图并注入依赖容器与全局路由协调器。
    /// 【边界条件】：在主体内部一次性应用 `.apsisTheme(...)`，确保外层 `@Environment(\.colorScheme)` 持续反映真实的宿主系统外观以支撑 `.system` 模式。
    /// 【副作用说明】：视图首次挂载时异步执行 `coordinator.bootstrap()` 并监听深链接 URL。
    public init(
        container: ApsisDependencyContainer,
        coordinator: ApsisAppCoordinator
    ) {
        self.container = container
        self.coordinator = coordinator
    }

    /// 渲染主题注入边界内的自适应观测台主界面并绑定全局生命周期与深链接处理。
    ///
    /// - 【业务意图】：保证双主题切换与系统深浅模式响应零循环反馈、零闪屏。
    /// - 【边界条件】：严禁在 `body` 内直接调用 `Date()` 或嵌套多余的 `.preferredColorScheme`。
    /// - 【副作用说明】：挂载时执行一次引导加载与事件总线订阅。
    public var body: some View {
        ApsisThemedShellContentView(
            container: container,
            coordinator: coordinator
        )
        .apsisTheme(
            coordinator.resolvedThemeMode,
            appliesPreferredColorScheme: coordinator.appliesExplicitPreferredColorScheme
        )
        .task {
            coordinator.updateSystemColorScheme(systemColorScheme)
            await coordinator.bootstrap()
        }
        .onChange(of: systemColorScheme) { _, updatedScheme in
            coordinator.updateSystemColorScheme(updatedScheme)
        }
        .onChange(of: container.atlasViewModel.settings) { _, updatedSettings in
            Task {
                await container.applySensorySettings(updatedSettings)
            }
        }
        .onOpenURL { url in
            coordinator.handleOpenURL(url)
        }
    }
}

/// 【职责说明】：处于已注入 `@Environment(\.apsisTheme)` 上下文内部的主界面分流容器，按 `horizontalSizeClass` 分别呈现 iPhone 悬浮胶囊舱与 iPad 可折叠观测台侧边栏。
/// 【设计模式】：环境主题消费器 + 响应式多端外壳策略。
/// 【设计原则】：遵循单一职责原则(SRP)、Sky Guide × Brilliant 反同质化视觉规范与 393pt 零裁切触摸热区约束。
private struct ApsisThemedShellContentView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let container: ApsisDependencyContainer
    @Bindable var coordinator: ApsisAppCoordinator

    var body: some View {
        Group {
            if horizontalSizeClass == .compact {
                compactPhoneShell
            } else {
                regularPadShell
            }
        }
        .background {
            // 全平台挂载 UIKit/SwiftUI 快捷键响应宿主以可靠捕捉硬件键盘 Cmd+K
            #if canImport(UIKit)
            ObservatoryKeyboardShortcutHost {
                coordinator.openCommandPalette()
            }
            .frame(width: 1.0, height: 1.0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            #else
            if horizontalSizeClass == .compact {
                Button("") {
                    coordinator.openCommandPalette()
                }
                .keyboardShortcut("k", modifiers: .command)
                .frame(width: 1.0, height: 1.0)
                .opacity(0.01)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            #endif
        }
        .sheet(isPresented: $coordinator.isCommandPalettePresented) {
            CommandPaletteSheetView(
                activeRoute: coordinator.activeRoute,
                resolvedThemeMode: coordinator.resolvedThemeMode,
                onSelectRoute: { route in
                    coordinator.selectRoute(route)
                },
                onSelectLesson: { lessonID in
                    coordinator.openLessonInFeynmanStudio(lessonID: lessonID)
                },
                onSelectOrbitalPreset: { presetID in
                    coordinator.openOrbitalPreset(presetID: presetID)
                },
                onSelectOpticalPreset: { kind in
                    coordinator.openOpticalPreset(kind)
                },
                onSelectThemePreference: { preference in
                    coordinator.applyThemePreference(preference)
                }
            )
            .apsisTheme(coordinator.resolvedThemeMode, appliesPreferredColorScheme: false)
        }
    }

    // MARK: - iPhone 紧凑视口（全出血工作区 + 底部安全区悬浮停靠栏）

    private var compactPhoneShell: some View {
        activeWorkbenchView
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom, spacing: 0.0) {
                ObservatoryFloatingDock(
                    items: compactDockItems,
                    selection: $coordinator.activeRoute,
                    trailingActionSymbol: nil,
                    onTabSelected: { selectedRoute in
                        coordinator.selectRoute(selectedRoute)
                    }
                )
            }
    }

    private var compactDockItems: [ObservatoryDockItem<ObservatorySectionRoute>] {
        [
            ObservatoryDockItem(
                tab: .atlas,
                title: "Atlas",
                systemImage: ObservatorySectionRoute.atlas.systemSymbolName,
                accessibilityIdentifier: "apsis.dock.atlas"
            ),
            ObservatoryDockItem(
                tab: .orbitalWorkbench,
                title: "Orbits",
                systemImage: ObservatorySectionRoute.orbitalWorkbench.systemSymbolName,
                accessibilityIdentifier: "apsis.dock.orbitalWorkbench"
            ),
            ObservatoryDockItem(
                tab: .celestialLab,
                title: "Sky",
                systemImage: ObservatorySectionRoute.celestialLab.systemSymbolName,
                accessibilityIdentifier: "apsis.dock.celestialLab"
            ),
            ObservatoryDockItem(
                tab: .opticsLab,
                title: "Optics",
                systemImage: ObservatorySectionRoute.opticsLab.systemSymbolName,
                accessibilityIdentifier: "apsis.dock.opticsLab"
            ),
            ObservatoryDockItem(
                tab: .feynmanStudio,
                title: "Learn",
                systemImage: ObservatorySectionRoute.feynmanStudio.systemSymbolName,
                accessibilityIdentifier: "apsis.dock.feynmanStudio"
            ),
            ObservatoryDockItem(
                tab: .recallAnalytics,
                title: "Recall",
                systemImage: ObservatorySectionRoute.recallAnalytics.systemSymbolName,
                accessibilityIdentifier: "apsis.dock.recallAnalytics",
                badgeText: coordinator.dueRecallBadgeText
            )
        ]
    }

    // MARK: - iPad 常规视口（244pt 定制双主题可折叠观测台侧栏 + 全高工作区）

    private var regularPadShell: some View {
        HStack(spacing: 0.0) {
            if coordinator.isPadSidebarExpanded {
                expandedPadSidebar
                    .frame(width: 216.0)
                    .frame(maxHeight: .infinity)
                    .transition(.opacity)
            } else {
                collapsedPadRail
                    .frame(width: 64.0)
                    .frame(maxHeight: .infinity)
                    .transition(.opacity)
            }

            Rectangle()
                .fill(theme.colors.borderHairline)
                .frame(width: theme.layout.hairlineWidth)
                .ignoresSafeArea(edges: .vertical)

            activeWorkbenchView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .animation(
            reduceMotion ? nil : .easeInOut(duration: 0.18),
            value: coordinator.isPadSidebarExpanded
        )
    }

    private var expandedPadSidebar: some View {
        VStack(alignment: .leading, spacing: 0.0) {
            // 顶部品牌星盘徽章与折叠按钮
            HStack(spacing: 10.0) {
                AstrolabeBrandEmblem(theme: theme)
                    .frame(width: 30.0, height: 30.0)

                VStack(alignment: .leading, spacing: 1.0) {
                    Text("APSIS")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    Text("Observatory")
                        .font(.system(size: 14.5, weight: .semibold, design: .serif))
                        .foregroundStyle(theme.colors.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                        .allowsTightening(true)
                }

                Spacer(minLength: 4.0)

                sidebarToggleButton(isExpanded: true)
            }
            .padding(.horizontal, 14.0)
            .padding(.top, 14.0)
            .padding(.bottom, 12.0)

            Rectangle()
                .fill(theme.colors.borderHairline.opacity(0.65))
                .frame(height: theme.layout.hairlineWidth)

            // 6 大核心仪器路由列表（非系统灰白 List）
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 6.0) {
                    Text("OBSERVATORY MODULES")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                        .padding(.horizontal, 6.0)
                        .padding(.top, 10.0)
                        .padding(.bottom, 2.0)

                    ForEach(ObservatorySectionRoute.allCases, id: \.self) { route in
                        sidebarRouteButton(for: route, isCollapsed: false)
                    }
                }
                .padding(.horizontal, 12.0)
                .padding(.bottom, 12.0)
            }

            Spacer(minLength: 8.0)

            Rectangle()
                .fill(theme.colors.borderHairline.opacity(0.65))
                .frame(height: theme.layout.hairlineWidth)

            // 底部 Cmd+K 命令调色板与双主题胶囊切换器
            VStack(spacing: 10.0) {
                Button {
                    coordinator.toggleCommandPalette()
                } label: {
                    HStack(spacing: 8.0) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13.0, weight: .semibold))
                            .foregroundStyle(theme.colors.accentCyanReadable)
                        Text("Quick Search")
                            .font(.system(.caption, design: .default, weight: .semibold))
                            .foregroundStyle(theme.colors.inkPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Spacer(minLength: 4.0)
                        Text("⌘K")
                            .apsisTextStyle(.badgeCounter, color: theme.colors.inkMuted, clampDynamicType: true)
                            .padding(.horizontal, 6.0)
                            .padding(.vertical, 2.0)
                            .background {
                                RoundedRectangle(cornerRadius: 5.0, style: .continuous)
                                    .fill(theme.colors.surfacePrimary)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 5.0, style: .continuous)
                                            .strokeBorder(theme.colors.borderHairline, lineWidth: 0.75)
                                    }
                            }
                    }
                    .padding(.horizontal, 12.0)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                            .fill(theme.colors.surfaceElevated)
                            .overlay {
                                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                                    .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                            }
                    }
                }
                .buttonStyle(.plain)
                .keyboardShortcut("k", modifiers: .command)
                .accessibilityLabel("Open Observatory Command Palette")
                .accessibilityIdentifier("apsis.ipad.commandPaletteButton")

                padThemePillSwitcher
            }
            .padding(12.0)
        }
        .background(padSidebarBackground)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.ipad.sidebar")
    }

    private var collapsedPadRail: some View {
        VStack(spacing: 10.0) {
            sidebarToggleButton(isExpanded: false)
                .padding(.top, 12.0)

            Rectangle()
                .fill(theme.colors.borderHairline.opacity(0.65))
                .frame(width: 34.0, height: theme.layout.hairlineWidth)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 8.0) {
                    ForEach(ObservatorySectionRoute.allCases, id: \.self) { route in
                        sidebarRouteButton(for: route, isCollapsed: true)
                    }
                }
                .padding(.vertical, 4.0)
            }

            Spacer(minLength: 8.0)

            Button {
                coordinator.toggleCommandPalette()
            } label: {
                Image(systemName: "command")
                    .font(.system(size: 15.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                    .apsisTactileControlChrome(theme: theme, isCapsule: false)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("k", modifiers: .command)
            .accessibilityLabel("Open Command Palette")
            .accessibilityIdentifier("apsis.ipad.commandPaletteButton")

            Button {
                let targetPref: ThemeAppearancePreference = (coordinator.resolvedThemeMode == .midnight) ? .light : .dark
                coordinator.applyThemePreference(targetPref)
            } label: {
                Image(systemName: coordinator.resolvedThemeMode.toggled.symbolName)
                    .font(.system(size: 15.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentGoldReadable)
                    .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                    .apsisTactileControlChrome(theme: theme, isCapsule: false)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Switch to \(coordinator.resolvedThemeMode.toggled.displayTitle)")
            .accessibilityIdentifier("apsis.ipad.quickThemeToggle")
            .padding(.bottom, 12.0)
        }
        .background(padSidebarBackground)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.ipad.collapsedRail")
    }

    private func sidebarToggleButton(isExpanded: Bool) -> some View {
        Button {
            coordinator.isPadSidebarExpanded.toggle()
        } label: {
            Image(systemName: isExpanded ? "sidebar.leading" : "sidebar.right")
                .font(.system(size: 15.0, weight: .semibold))
                .foregroundStyle(theme.colors.inkPrimary)
                .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                .apsisTactileControlChrome(theme: theme, isCapsule: false)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isExpanded ? "Collapse Navigation Sidebar" : "Expand Navigation Sidebar")
        .accessibilityIdentifier("apsis.ipad.sidebarToggle")
    }

    private func sidebarRouteButton(for route: ObservatorySectionRoute, isCollapsed: Bool) -> some View {
        let isSelected = coordinator.activeRoute == route
        let badgeText = (route == .recallAnalytics) ? coordinator.dueRecallBadgeText : nil

        return Button {
            coordinator.selectRoute(route)
        } label: {
            if isCollapsed {
                collapsedRouteLabel(route: route, isSelected: isSelected, badgeText: badgeText)
            } else {
                expandedRouteLabel(route: route, isSelected: isSelected, badgeText: badgeText)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(routeAccessibilityLabel(for: route, badgeText: badgeText))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("apsis.sidebar.route.\(route.rawValue)")
    }

    private func expandedRouteLabel(
        route: ObservatorySectionRoute,
        isSelected: Bool,
        badgeText: String?
    ) -> some View {
        let activeColor = theme.colors.accentCyanReadable
        return HStack(spacing: 10.0) {
            Image(systemName: route.systemSymbolName)
                .font(.system(size: 15.0, weight: isSelected ? .semibold : .regular))
                .symbolVariant(isSelected ? .fill : .none)
                .foregroundStyle(isSelected ? activeColor : theme.colors.inkSecondary)
                .frame(width: 24.0)

            VStack(alignment: .leading, spacing: 1.5) {
                Text(route.displayTitle)
                    .font(.system(.subheadline, design: .default, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? theme.colors.inkPrimary : theme.colors.inkSecondary)
                    .lineLimit(1)

                Text(shortSidebarCaption(for: route))
                    .font(.system(size: 11.0, weight: .regular, design: .default))
                    .foregroundStyle(theme.colors.inkMuted)
                    .lineLimit(1)
            }

            Spacer(minLength: 4.0)

            if let badgeText {
                Text(badgeText)
                    .apsisTextStyle(.badgeCounter, color: theme.colors.onAccentInk, clampDynamicType: true)
                    .padding(.horizontal, 6.0)
                    .padding(.vertical, 2.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.accentGoldReadable)
                    }
            }
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 8.0)
        .frame(minHeight: 48.0, alignment: .leading)
        .background {
            routeSelectionBezel(
                isSelected: isSelected,
                fillColor: isSelected ? theme.colors.surfaceElevated : Color.clear,
                strokeOpacity: theme.isDark ? 0.50 : 0.42
            )
        }
    }

    private func collapsedRouteLabel(
        route: ObservatorySectionRoute,
        isSelected: Bool,
        badgeText: String?
    ) -> some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: route.systemSymbolName)
                .font(.system(size: 16.0, weight: isSelected ? .semibold : .regular))
                .symbolVariant(isSelected ? .fill : .none)
                .foregroundStyle(isSelected ? theme.colors.accentCyanReadable : theme.colors.inkSecondary)
                .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                .background {
                    if isSelected {
                        routeSelectionBezel(
                            isSelected: true,
                            fillColor: theme.colors.accentCyan.opacity(theme.isDark ? 0.16 : 0.12),
                            strokeOpacity: theme.isDark ? 0.48 : 0.36
                        )
                    }
                }

            if let badgeText {
                Text(badgeText)
                    .font(.system(size: 9.0, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.colors.onAccentInk)
                    .padding(.horizontal, 4.0)
                    .padding(.vertical, 1.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.accentGoldReadable)
                    }
                    .offset(x: 4.0, y: -3.0)
            }
        }
    }

    private func routeSelectionBezel(
        isSelected: Bool,
        fillColor: Color,
        strokeOpacity: Double
    ) -> some View {
        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
            .fill(fillColor)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .strokeBorder(
                            theme.colors.accentCyan.opacity(strokeOpacity),
                            lineWidth: theme.layout.hairlineWidth
                        )
                }
            }
    }

    private var padThemePillSwitcher: some View {
        HStack(spacing: 4.0) {
            themePillButton(
                title: "Midnight",
                systemImage: ApsisThemeMode.midnight.symbolName,
                isActive: coordinator.resolvedThemeMode == .midnight,
                identifier: "apsis.ipad.themeToggleMidnight"
            ) {
                coordinator.applyThemePreference(.dark)
            }

            themePillButton(
                title: "Ivory",
                systemImage: ApsisThemeMode.ivory.symbolName,
                isActive: coordinator.resolvedThemeMode == .ivory,
                identifier: "apsis.ipad.themeToggleIvory"
            ) {
                coordinator.applyThemePreference(.light)
            }
        }
        .padding(4.0)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.surfaceElevated)
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                }
        }
    }

    private func themePillButton(
        title: String,
        systemImage: String,
        isActive: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4.0) {
                Image(systemName: systemImage)
                    .font(.system(size: 11.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 11.5, weight: isActive ? .semibold : .medium, design: .default))
                    .lineLimit(1)
            }
            .foregroundStyle(isActive ? theme.colors.onAccentInk : theme.colors.inkSecondary)
            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
            .background {
                if isActive {
                    Capsule(style: .continuous)
                        .fill(theme.colors.accentGoldReadable)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? [.isSelected] : [])
        .accessibilityIdentifier(identifier)
    }

    private var padSidebarBackground: some View {
        ZStack {
            theme.colors.surfacePrimary
            LinearGradient(
                colors: [
                    theme.colors.surfaceElevated.opacity(theme.isDark ? 0.35 : 0.45),
                    theme.colors.surfacePrimary
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea(edges: .vertical)
    }

    // MARK: - 活跃工作台路由视图分发

    @ViewBuilder
    private var activeWorkbenchView: some View {
        switch coordinator.activeRoute {
        case .atlas:
            ObservatoryAtlasRootView(
                viewModel: container.atlasViewModel,
                currentThemeMode: coordinator.resolvedThemeMode,
                onSelectLesson: { lessonID in
                    coordinator.openLessonInFeynmanStudio(lessonID: lessonID)
                },
                onSelectWorkbench: { route in
                    coordinator.selectRoute(route)
                },
                onApplyThemePreference: { preference in
                    coordinator.receiveThemeSelectionFromAtlas(preference)
                },
                onOpenCommandPalette: {
                    coordinator.openCommandPalette()
                }
            )

        case .orbitalWorkbench:
            OrbitalWorkbenchRootView(
                viewModel: container.orbitalViewModel,
                onOpenFeynmanLesson: { lessonID in
                    coordinator.openLessonInFeynmanStudio(lessonID: lessonID)
                }
            )

        case .celestialLab:
            CelestialLabRootView(
                viewModel: container.celestialViewModel,
                onOpenFeynmanLesson: { lessonID in
                    coordinator.openLessonInFeynmanStudio(lessonID: lessonID)
                }
            )

        case .opticsLab:
            OpticsLabRootView(
                viewModel: container.opticsViewModel,
                onOpenFeynmanLesson: { lessonID in
                    coordinator.openLessonInFeynmanStudio(lessonID: lessonID)
                }
            )

        case .feynmanStudio:
            FeynmanStudioRootView(
                viewModel: container.feynmanViewModel,
                onOpenWorkbench: { route, lessonID in
                    coordinator.openWorkbenchFromLesson(route: route, lessonID: lessonID)
                }
            )

        case .recallAnalytics:
            RecallAnalyticsRootView(
                viewModel: container.recallViewModel,
                onOpenLesson: { lessonID in
                    coordinator.openLessonInFeynmanStudio(lessonID: lessonID)
                }
            )
        }
    }

    private func shortSidebarCaption(for route: ObservatorySectionRoute) -> String {
        switch route {
        case .atlas: return "Curriculum & Stars"
        case .orbitalWorkbench: return "Kepler & Maneuvers"
        case .celestialLab: return "Sky, Seasons & Tides"
        case .opticsLab: return "Rays & Dispersion"
        case .feynmanStudio: return "5-Stage Teach-Back"
        case .recallAnalytics: return "FSRS & Brier"
        }
    }

    private func routeAccessibilityLabel(for route: ObservatorySectionRoute, badgeText: String?) -> String {
        if let badgeText, !badgeText.isEmpty {
            return "\(route.displayTitle), \(badgeText) due"
        }
        return route.displayTitle
    }
}

/// 【职责说明】：绘制 iPad 导航侧边栏顶部的自定义矢量星盘（Astrolabe）观测台品牌徽章。
/// 【设计模式】：轻量矢量画布徽章视图（Vector Artwork Leaf View）。
/// 【设计原则】：遵循单一职责原则(SRP)与零静态位图资源依赖规范，完全适配双主题令牌。
private struct AstrolabeBrandEmblem: View {
    let theme: ApsisTheme

    var body: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let outerR = min(size.width, size.height) * 0.44
            let innerR = outerR * 0.56

            let outerRect = CGRect(
                x: center.x - outerR,
                y: center.y - outerR,
                width: outerR * 2.0,
                height: outerR * 2.0
            )
            let innerRect = CGRect(
                x: center.x - innerR,
                y: center.y - innerR,
                width: innerR * 2.0,
                height: innerR * 2.0
            )

            context.stroke(
                Path(ellipseIn: outerRect),
                with: .color(theme.colors.accentGoldReadable),
                lineWidth: 1.5
            )
            context.stroke(
                Path(ellipseIn: innerRect),
                with: .color(theme.colors.accentCyanReadable.opacity(0.85)),
                style: StrokeStyle(lineWidth: 1.1, dash: [3.0, 2.0])
            )

            var cross = Path()
            cross.move(to: CGPoint(x: center.x - outerR * 0.85, y: center.y + outerR * 0.45))
            cross.addLine(to: CGPoint(x: center.x + outerR * 0.85, y: center.y - outerR * 0.45))
            context.stroke(cross, with: .color(theme.colors.inkSecondary), lineWidth: 1.0)

            let focusPoint = CGPoint(x: center.x + outerR * 0.34, y: center.y - outerR * 0.18)
            let focusDot = CGRect(x: focusPoint.x - 2.3, y: focusPoint.y - 2.3, width: 4.6, height: 4.6)
            context.fill(Path(ellipseIn: focusDot), with: .color(theme.colors.accentGold))
        }
    }
}

#if canImport(UIKit)
/// 【职责说明】：在紧凑设备或无侧边栏按钮时为硬件键盘 `Cmd+K` 提供直接的 UIKit 第一响应链快捷键捕获宿主。
/// 【设计模式】：适配器模式（UIViewControllerRepresentable Responder Adapter）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `@MainActor` 并发安全规范。
private struct ObservatoryKeyboardShortcutHost: UIViewControllerRepresentable {
    let onCommandK: @MainActor () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCommandK: onCommandK)
    }

    func makeUIViewController(context: Context) -> ShortcutResponderViewController {
        let controller = ShortcutResponderViewController()
        controller.onCommandK = {
            context.coordinator.invokeCommandK()
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: ShortcutResponderViewController, context: Context) {
        context.coordinator.onCommandK = onCommandK
    }

    /// 【职责说明】：桥接 SwiftUI 闭包与 UIKit 快捷键控制器生命周期。
    /// 【设计模式】：协调器内部类（Representable Coordinator）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    @MainActor
    final class Coordinator {
        var onCommandK: @MainActor () -> Void

        init(onCommandK: @escaping @MainActor () -> Void) {
            self.onCommandK = onCommandK
        }

        func invokeCommandK() {
            onCommandK()
        }
    }

    /// 【职责说明】：重写 `keyCommands` 并在视图挂载后接收 `Cmd+K` 键盘指令的不可见响应式控制器。
    /// 【设计模式】：责任链终端响应器（Responder Chain Host）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    final class ShortcutResponderViewController: UIViewController {
        var onCommandK: (() -> Void)?

        override var canBecomeFirstResponder: Bool { true }

        override var keyCommands: [UIKeyCommand]? {
            [
                UIKeyCommand(
                    title: "Command Palette",
                    action: #selector(handleCommandKShortcut),
                    input: "k",
                    modifierFlags: .command
                )
            ]
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            if view.window != nil && !isFirstResponder {
                becomeFirstResponder()
            }
        }

        @objc private func handleCommandKShortcut() {
            onCommandK?()
        }
    }
}
#endif
