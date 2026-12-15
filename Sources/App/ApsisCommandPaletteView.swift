import Foundation
import SwiftUI

/// 【职责说明】：标识 `Cmd+K` 全局命令调色板的分类筛选作用域，涵盖全部命令、工作区路由、36 节微课、12 项轨道预设、6 套光学方案与外观切换。
/// 【设计模式】：策略过滤键枚举（Palette Filter Key）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文界面规范。
public enum CommandPaletteScope: String, CaseIterable, Sendable, Identifiable {
    /// 全量合并检索结果。
    case all
    /// 六大观测台核心分区路由。
    case routes
    /// 36 节费曼微课。
    case lessons
    /// 12 项航天力学任务预设。
    case orbitalPresets
    /// 6 套望远镜光学方案预设。
    case opticsPresets
    /// 视觉主题与观测台外观切换指令。
    case appearance

    /// 唯一标识。
    public var id: String { rawValue }

    /// 面向 UI 筛选胶囊的简洁英文标题。
    public var displayTitle: String {
        switch self {
        case .all: return "All"
        case .routes: return "Workbenches"
        case .lessons: return "Lessons"
        case .orbitalPresets: return "Orbits"
        case .opticsPresets: return "Optics"
        case .appearance: return "Theme"
        }
    }
}

/// 【职责说明】：描述命令调色板中一条可检索并可直接执行跳转或主题切换的强类型命令条目。
/// 【设计模式】：命令描述值对象（Command Descriptor DTO）+ 代数负载。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 值语义不可变并发安全规范。
public struct CommandPaletteEntry: Identifiable, Sendable, Equatable {
    /// 【职责说明】：封装单条调色板动作的具体可执行参数载荷。
    /// 【设计模式】：强类型代数和（Action Payload ADT）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum ActionPayload: Sendable, Equatable {
        /// 跳转到指定的一级工作区路由。
        case route(ObservatorySectionRoute)
        /// 在费曼教学工作坊打开指定课程。
        case lesson(lessonID: String)
        /// 在轨道工作台激活指定航天任务预设。
        case orbitalPreset(presetID: String)
        /// 在光学实验台装配指定经典望远镜预设。
        case opticalPreset(OpticalPresetKind)
        /// 切换观测台外观主题偏好。
        case themePreference(ThemeAppearancePreference)
    }

    /// 全局去重条目标识符。
    public let id: String
    /// 所属筛选分类作用域。
    public let scope: CommandPaletteScope
    /// 英文主标题。
    public let title: String
    /// 英文物理说明或路由副标题。
    public let subtitle: String
    /// 右侧紧凑等宽状态/编号徽章（如 `"ORB-01"` 或 `"12"`）。
    public let badgeText: String
    /// SF Symbols 图标名。
    public let systemImage: String
    /// 检索关键字融合索引串（小写）。
    public let searchTokensText: String
    /// 自动化测试稳定标识符。
    public let accessibilityIdentifier: String
    /// 强类型动作载荷。
    public let payload: ActionPayload

    /// 【业务意图】：构造命令调色板检索条目。
    /// 【边界条件】：自动统一拼装检索文本小写化以实现零分配开销快速过滤。
    /// 【副作用说明】：无。
    public init(
        id: String,
        scope: CommandPaletteScope,
        title: String,
        subtitle: String,
        badgeText: String,
        systemImage: String,
        extraKeywords: [String] = [],
        accessibilityIdentifier: String,
        payload: ActionPayload
    ) {
        self.id = id
        self.scope = scope
        self.title = title
        self.subtitle = subtitle
        self.badgeText = badgeText
        self.systemImage = systemImage
        self.accessibilityIdentifier = accessibilityIdentifier
        self.payload = payload
        let combined = ([title, subtitle, badgeText] + extraKeywords).joined(separator: " ").lowercased()
        self.searchTokensText = combined
    }
}

/// 【职责说明】：无状态构建并过滤 Apsis 全局命令调色板的全量 62+ 条目索引目录（6 路由 + 36 课程 + 12 轨道预设 + 6 光学预设 + 2 主题开关）。
/// 【设计模式】：静态目录汇编器（Catalog Assembler）。
/// 【设计原则】：遵循单一职责原则(SRP)与高内聚低耦合原则，使搜索逻辑脱离 SwiftUI 视图实现独立可测。
public enum CommandPaletteCatalog {
    /// 全量预构建调色板命令清单。
    public static let allEntries: [CommandPaletteEntry] = buildAllEntries()

    /// 【业务意图】：根据输入关键字与作用域筛选并返回按相关度排序的调色板命令条目列表。
    /// 【边界条件】：空白查询词按标准优先级（路由 → 主题 → 课程 → 轨道 → 光学）返回匹配条目；多词查询要求全部词元均命中。
    /// 【副作用说明】：纯函数检索计算。
    public static func filter(
        query: String,
        scope: CommandPaletteScope
    ) -> [CommandPaletteEntry] {
        let scoped = (scope == .all)
            ? allEntries
            : allEntries.filter { $0.scope == scope }

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else {
            return scoped
        }

        let tokens = trimmed
            .components(separatedBy: CharacterSet.whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        guard !tokens.isEmpty else { return scoped }

        let matched = scoped.compactMap { entry -> (entry: CommandPaletteEntry, score: Int)? in
            guard tokens.allSatisfy({ entry.searchTokensText.contains($0) }) else {
                return nil
            }
            var score = 0
            let lowerTitle = entry.title.lowercased()
            let lowerBadge = entry.badgeText.lowercased()
            if lowerBadge == trimmed { score += 120 }
            if lowerTitle == trimmed { score += 100 }
            if lowerTitle.hasPrefix(trimmed) { score += 60 }
            if lowerTitle.contains(trimmed) { score += 35 }
            if entry.scope == .routes || entry.scope == .appearance { score += 10 }
            return (entry, score)
        }

        return matched
            .sorted { lhs, rhs in
                if lhs.score != rhs.score {
                    return lhs.score > rhs.score
                }
                return lhs.entry.title < rhs.entry.title
            }
            .map(\.entry)
    }

    private static func buildAllEntries() -> [CommandPaletteEntry] {
        var entries: [CommandPaletteEntry] = []

        for route in ObservatorySectionRoute.allCases {
            entries.append(
                CommandPaletteEntry(
                    id: "route.\(route.rawValue)",
                    scope: .routes,
                    title: route.displayTitle,
                    subtitle: route.subtitle,
                    badgeText: "VIEW",
                    systemImage: route.systemSymbolName,
                    extraKeywords: ["navigate", "workbench", "tab", route.rawValue],
                    accessibilityIdentifier: "apsis.commandPalette.route.\(route.rawValue)",
                    payload: .route(route)
                )
            )
        }

        entries.append(
            CommandPaletteEntry(
                id: "theme.midnight",
                scope: .appearance,
                title: "Switch to Observatory Midnight",
                subtitle: "Deep zenith dark instrumentation palette",
                badgeText: "DARK",
                systemImage: ApsisThemeMode.midnight.symbolName,
                extraKeywords: ["theme", "dark", "night", "midnight"],
                accessibilityIdentifier: "apsis.commandPalette.theme.midnight",
                payload: .themePreference(.dark)
            )
        )
        entries.append(
            CommandPaletteEntry(
                id: "theme.ivory",
                scope: .appearance,
                title: "Switch to Ephemeris Ivory",
                subtitle: "Warm archival paper light instrumentation palette",
                badgeText: "LIGHT",
                systemImage: ApsisThemeMode.ivory.symbolName,
                extraKeywords: ["theme", "light", "ivory", "paper", "day"],
                accessibilityIdentifier: "apsis.commandPalette.theme.ivory",
                payload: .themePreference(.light)
            )
        )

        for lesson in ApsisCurriculumCatalog.allLessons {
            entries.append(
                CommandPaletteEntry(
                    id: "lesson.\(lesson.id)",
                    scope: .lessons,
                    title: lesson.title,
                    subtitle: "\(lesson.module.title) · \(lesson.coreQuestion)",
                    badgeText: lesson.id,
                    systemImage: "text.bubble.fill",
                    extraKeywords: [
                        lesson.keyEquationDisplay,
                        lesson.feynmanHook,
                        lesson.simulationSeed.workbenchTarget.displayTitle
                    ],
                    accessibilityIdentifier: "apsis.commandPalette.lesson.\(lesson.id)",
                    payload: .lesson(lessonID: lesson.id)
                )
            )
        }

        for preset in MissionCatalogPresets.allPresets {
            entries.append(
                CommandPaletteEntry(
                    id: "orbital.\(preset.id)",
                    scope: .orbitalPresets,
                    title: preset.title,
                    subtitle: "\(preset.category.displayTitle) · \(preset.subtitle)",
                    badgeText: preset.profile.centralBodyID.uppercased(),
                    systemImage: "atom",
                    extraKeywords: ["orbit", "mission", preset.profile.spacecraftName, preset.id],
                    accessibilityIdentifier: "apsis.commandPalette.orbital.\(preset.id)",
                    payload: .orbitalPreset(presetID: preset.id)
                )
            )
        }

        for descriptor in OpticalInstrumentPresets.allDescriptors {
            entries.append(
                CommandPaletteEntry(
                    id: "optics.\(descriptor.presetKind.rawValue)",
                    scope: .opticsPresets,
                    title: descriptor.title,
                    subtitle: "\(descriptor.apertureAndFocalLabel) · \(descriptor.architectureSummary)",
                    badgeText: "OPTICS",
                    systemImage: "scope",
                    extraKeywords: ["telescope", "lens", "mirror", descriptor.opticalMaterialsSummary] + descriptor.linkedFeynmanLessonIDs,
                    accessibilityIdentifier: "apsis.commandPalette.optics.\(descriptor.presetKind.rawValue)",
                    payload: .opticalPreset(descriptor.presetKind)
                )
            )
        }

        return entries
    }
}

/// 【职责说明】：渲染支持 `Cmd+K` 瞬时呼出的 Apsis 观测台全局命令调色板弹窗，可在一处直达 6 大工作区、36 节费曼微课、12 项轨道预设、6 套望远镜构型与双主题切换。
/// 【设计模式】：模态命令调色板视图（Command Palette Sheet View）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)、双主题像素级对等规范与零系统默认灰白列表反同质化规范。
public struct CommandPaletteSheetView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    private let activeRoute: ObservatorySectionRoute
    private let resolvedThemeMode: ApsisThemeMode
    private let onSelectRoute: (ObservatorySectionRoute) -> Void
    private let onSelectLesson: (String) -> Void
    private let onSelectOrbitalPreset: (String) -> Void
    private let onSelectOpticalPreset: (OpticalPresetKind) -> Void
    private let onSelectThemePreference: (ThemeAppearancePreference) -> Void

    @State private var searchText: String = ""
    @State private var selectedScope: CommandPaletteScope = .all
    @FocusState private var isSearchFieldFocused: Bool

    /// 【业务意图】：构建纯闭包解耦的全局命令调色板模态视图。
    /// 【边界条件】：所有路由切换与模型变更均通过注入回调外发给协调器，视图本身不直接接触容器或持久化层。
    /// 【副作用说明】：视图挂载时自动聚焦搜索输入框以便即刻键盘检索。
    public init(
        activeRoute: ObservatorySectionRoute,
        resolvedThemeMode: ApsisThemeMode,
        onSelectRoute: @escaping (ObservatorySectionRoute) -> Void,
        onSelectLesson: @escaping (String) -> Void,
        onSelectOrbitalPreset: @escaping (String) -> Void,
        onSelectOpticalPreset: @escaping (OpticalPresetKind) -> Void,
        onSelectThemePreference: @escaping (ThemeAppearancePreference) -> Void
    ) {
        self.activeRoute = activeRoute
        self.resolvedThemeMode = resolvedThemeMode
        self.onSelectRoute = onSelectRoute
        self.onSelectLesson = onSelectLesson
        self.onSelectOrbitalPreset = onSelectOrbitalPreset
        self.onSelectOpticalPreset = onSelectOpticalPreset
        self.onSelectThemePreference = onSelectThemePreference
    }

    private var filteredEntries: [CommandPaletteEntry] {
        CommandPaletteCatalog.filter(query: searchText, scope: selectedScope)
    }

    /// 渲染自定义天文台仪器风格的命令搜索栏、作用域筛选条与结果列表。
    ///
    /// - 【业务意图】：让桌面端与移动端用户通过键盘或触控快速跨工作台直达任意科学模块与实验预设。
    /// - 【边界条件】：所有命令按钮高度均 >= 48pt；空检索结果展示清晰英文恢复提示与重置按钮。
    /// - 【副作用说明】：点击任意条目后触发对应导航回调并关闭弹窗。
    public var body: some View {
        VStack(spacing: 0.0) {
            paletteHeaderBar
            Divider().overlay(theme.colors.borderHairline)
            searchAndScopePanel
            Divider().overlay(theme.colors.borderHairline.opacity(0.65))
            resultsScrollList
        }
        .apsisObservatoryCanvas(
            style: .archivalDraft,
            configuration: .quietEditorial,
            ignoresSafeArea: true
        )
        .onAppear {
            isSearchFieldFocused = true
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.commandPalette.rootView")
    }

    private var paletteHeaderBar: some View {
        HStack(spacing: theme.layout.spacingSM) {
            Image(systemName: "command")
                .font(.system(size: 14.0, weight: .semibold))
                .foregroundStyle(theme.colors.accentGoldReadable)
                .frame(width: 28.0, height: 28.0)
                .background {
                    RoundedRectangle(cornerRadius: 7.0, style: .continuous)
                        .fill(theme.colors.accentGold.opacity(theme.isDark ? 0.16 : 0.12))
                }

            VStack(alignment: .leading, spacing: 1.0) {
                Text("OBSERVATORY COMMAND PALETTE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                Text("Jump across 6 workbenches, 36 lessons, 18 physics presets & themes")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                    .lineLimit(1)
            }

            Spacer(minLength: theme.layout.spacingXS)

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.system(.subheadline, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .padding(.horizontal, 12.0)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.escape, modifiers: [])
            .accessibilityLabel("Close Command Palette")
            .accessibilityIdentifier("apsis.commandPalette.closeButton")
        }
        .padding(.horizontal, theme.layout.spacingMD)
        .padding(.vertical, theme.layout.spacingSM)
        .background(theme.colors.surfacePrimary.opacity(0.92))
    }

    private var searchAndScopePanel: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15.0, weight: .medium))
                    .foregroundStyle(theme.colors.accentCyanReadable)

                TextField(
                    "Search routes, ORB-01, Hohmann, Apochromat, Midnight...",
                    text: $searchText
                )
                .textFieldStyle(.plain)
                .font(.system(.body, design: .default))
                .foregroundStyle(theme.colors.inkPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .focused($isSearchFieldFocused)
                .accessibilityIdentifier("apsis.commandPalette.searchField")
                .onSubmit {
                    if let first = filteredEntries.first {
                        executeEntry(first)
                    }
                }

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16.0))
                            .foregroundStyle(theme.colors.inkMuted)
                            .frame(width: 32.0, height: 32.0)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear Command Search")
                }
            }
            .padding(.horizontal, 12.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .apsisInstrumentBezel(
                tone: .recessed,
                cornerRadius: theme.layout.radiusControl,
                showCornerTicks: false
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.0) {
                    ForEach(CommandPaletteScope.allCases) { scope in
                        scopeChip(scope)
                    }
                }
                .padding(.vertical, 2.0)
            }
        }
        .padding(.horizontal, theme.layout.spacingMD)
        .padding(.vertical, theme.layout.spacingSM)
        .background(theme.colors.surfacePrimary.opacity(0.65))
    }

    private func scopeChip(_ scope: CommandPaletteScope) -> some View {
        let isSelected = selectedScope == scope
        return Button {
            selectedScope = scope
        } label: {
            Text(scope.displayTitle)
                .font(.system(size: 12.0, weight: isSelected ? .semibold : .medium, design: .default))
                .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary)
                .padding(.horizontal, 11.0)
                .frame(minHeight: 34.0)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            isSelected
                                ? theme.colors.accentCyanReadable
                                : theme.colors.surfaceElevated
                        )
                }
                .overlay {
                    if !isSelected {
                        Capsule(style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.commandPalette.scope.\(scope.rawValue)")
    }

    private var resultsScrollList: some View {
        ScrollView(.vertical, showsIndicators: true) {
            let results = filteredEntries
            if results.isEmpty {
                EmptyObservatoryStateView(
                    kind: .astrolabe,
                    eyebrow: "COMMAND SEARCH",
                    title: "No Matching Commands",
                    message: "Try searching by lesson code (ORB-02, OPT-04), spacecraft preset (Hohmann, Molniya), or theme (Midnight, Ivory).",
                    primaryActionTitle: "Reset Search",
                    onPrimaryAction: {
                        searchText = ""
                        selectedScope = .all
                    }
                )
                .padding(theme.layout.spacingLG)
            } else {
                LazyVStack(spacing: theme.layout.spacingXS) {
                    HStack {
                        Text("\(results.count) COMMAND\(results.count == 1 ? "" : "S")")
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)
                        Spacer()
                        Text("Active Theme: \(resolvedThemeMode.displayTitle)")
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    }
                    .padding(.horizontal, 4.0)
                    .padding(.bottom, 2.0)

                    ForEach(results) { entry in
                        commandRow(entry)
                    }
                }
                .padding(.horizontal, theme.layout.spacingMD)
                .padding(.vertical, theme.layout.spacingSM)
            }
        }
    }

    private func commandRow(_ entry: CommandPaletteEntry) -> some View {
        let isActiveItem: Bool = {
            switch entry.payload {
            case let .route(route):
                return route == activeRoute
            case let .themePreference(pref):
                return (pref == .dark && resolvedThemeMode == .midnight)
                    || (pref == .light && resolvedThemeMode == .ivory)
            default:
                return false
            }
        }()

        return Button {
            executeEntry(entry)
        } label: {
            HStack(spacing: theme.layout.spacingSM) {
                Image(systemName: entry.systemImage)
                    .font(.system(size: 15.0, weight: .semibold))
                    .foregroundStyle(iconTint(for: entry.scope))
                    .frame(width: 34.0, height: 34.0)
                    .background {
                        RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                            .fill(iconTint(for: entry.scope).opacity(theme.isDark ? 0.14 : 0.10))
                    }

                VStack(alignment: .leading, spacing: 2.0) {
                    Text(entry.title)
                        .font(.system(.subheadline, design: .default, weight: .semibold))
                        .foregroundStyle(theme.colors.inkPrimary)
                        .lineLimit(1)

                    Text(entry.subtitle)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 6.0)

                HStack(spacing: 6.0) {
                    if isActiveItem {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13.0))
                            .foregroundStyle(theme.colors.semanticEmeraldReadable)
                    }

                    Text(entry.badgeText)
                        .apsisTextStyle(.badgeCounter, color: badgeTint(for: entry.scope), clampDynamicType: true)
                        .padding(.horizontal, 7.0)
                        .padding(.vertical, 3.0)
                        .background {
                            Capsule(style: .continuous)
                                .fill(theme.colors.surfacePrimary)
                                .overlay {
                                    Capsule(style: .continuous)
                                        .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                                }
                        }
                }
            }
            .padding(.horizontal, 12.0)
            .padding(.vertical, 10.0)
            .frame(minHeight: 54.0, alignment: .leading)
            .apsisInstrumentBezel(
                tone: .elevated,
                cornerRadius: theme.layout.radiusControl,
                showCornerTicks: false,
                accentBorderColor: isActiveItem ? theme.colors.accentGold.opacity(0.65) : nil
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(entry.accessibilityIdentifier)
    }

    private func iconTint(for scope: CommandPaletteScope) -> Color {
        switch scope {
        case .all, .routes:
            return theme.colors.accentCyanReadable
        case .lessons:
            return theme.colors.accentGoldReadable
        case .orbitalPresets:
            return theme.colors.semanticEmeraldReadable
        case .opticsPresets:
            return theme.colors.semanticVioletReadable
        case .appearance:
            return theme.colors.accentGoldReadable
        }
    }

    private func badgeTint(for scope: CommandPaletteScope) -> Color {
        switch scope {
        case .all, .routes:
            return theme.colors.accentCyanReadable
        case .lessons, .appearance:
            return theme.colors.accentGoldReadable
        case .orbitalPresets:
            return theme.colors.semanticEmeraldReadable
        case .opticsPresets:
            return theme.colors.semanticVioletReadable
        }
    }

    private func executeEntry(_ entry: CommandPaletteEntry) {
        switch entry.payload {
        case let .route(route):
            onSelectRoute(route)
        case let .lesson(lessonID):
            onSelectLesson(lessonID)
        case let .orbitalPreset(presetID):
            onSelectOrbitalPreset(presetID)
        case let .opticalPreset(kind):
            onSelectOpticalPreset(kind)
        case let .themePreference(preference):
            onSelectThemePreference(preference)
        }
        dismiss()
    }
}
