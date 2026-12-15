import Foundation
import Observation
import SwiftUI

/// 【职责说明】：Apsis 观测台全局应用路由与状态协调器，负责解析启动命令行标志、处理深链接与 AppIntents 路由、跨工作台种子跳转、实时外观主题锁与领域事件联动。
/// 【设计模式】：应用协调器（Application Coordinator）+ 观察者事件订阅者（Observer Subscriber）。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与 Swift 6 `@Observable @MainActor` 严格并发安全契约。
@Observable
@MainActor
public final class ApsisAppCoordinator {
    // MARK: - 依赖容器与异步任务句柄

    /// 全局组合根容器引用。
    public let container: ApsisDependencyContainer
    private var domainEventTask: Task<Void, Never>?
    private var intentRouteTask: Task<Void, Never>?
    private var hasBootstrapped: Bool = false

    // MARK: - 路由与界面浮层状态

    /// 当前激活的一级观测台分区路由。
    public var activeRoute: ObservatorySectionRoute
    /// iPad 侧边栏当前是否处于完整展开（244pt）状态。
    public var isPadSidebarExpanded: Bool = true
    /// 全局 `Cmd+K` 命令调色板弹窗显示状态。
    public var isCommandPalettePresented: Bool = false
    /// 指示应用启动引导是否已完成或被自动化标志跳过。
    public private(set) var isOnboardingComplete: Bool

    // MARK: - 主题外观解析与启动覆写锁

    /// 由 `-ui-theme dark|light` 启动参数注入的强制主题模式（无覆写时为 `nil`）。
    public private(set) var forcedLaunchThemeMode: ApsisThemeMode?
    /// 若为 `true`，异步持久化水合与总线事件绝不允许覆盖启动时锁定的外观主题。
    public private(set) var isThemeLockedByLaunchArgument: Bool
    /// 当前用户持久化或交互选择的主题外观偏好。
    public private(set) var themePreference: ThemeAppearancePreference
    /// 来自宿主 SwiftUI 环境的系统当前明暗色彩模式（供 `.system` 偏好解析）。
    public private(set) var systemColorScheme: ColorScheme = .dark

    // MARK: - 导航角标与引导标志状态

    /// 当前到期亟待主动回忆的 FSRS 卡片数量（用于底部/侧边栏 Recall 角标）。
    public private(set) var dueRecallBadgeCount: Int = 0
    /// 是否是通过 `-ui-screen feynman` 启动以触发费曼展示流程。
    private let shouldPrepareFeynmanShowcaseOnLaunch: Bool

    /// 供 UI 停靠栏与侧边栏直接渲染的到期复习角标文本（零张时为 `nil`）。
    public var dueRecallBadgeText: String? {
        dueRecallBadgeCount > 0 ? "\(dueRecallBadgeCount)" : nil
    }

    /// 根据启动主题锁、显式偏好与系统色彩模式确定性解析出的最终 `ApsisThemeMode`。
    public var resolvedThemeMode: ApsisThemeMode {
        if isThemeLockedByLaunchArgument, let forcedLaunchThemeMode {
            return forcedLaunchThemeMode
        }
        switch themePreference {
        case .dark:
            return .midnight
        case .light:
            return .ivory
        case .system:
            return systemColorScheme == .light ? .ivory : .midnight
        }
    }

    /// 指示根主题修饰器是否应向视图子树写入显式 `.preferredColorScheme`。
    public var appliesExplicitPreferredColorScheme: Bool {
        if isThemeLockedByLaunchArgument, forcedLaunchThemeMode != nil {
            return true
        }
        return themePreference != .system
    }

    /// 【业务意图】：初始化应用导航协调器并同步解析命令行启动覆写参数，确保首帧渲染即落定目标页面与主题。
    /// 【边界条件】：默认读取 `ProcessInfo.processInfo.arguments`；同时允许单元测试注入确定性参数数组。
    /// 【副作用说明】：根据 `-ui-theme`、`-ui-screen` 与 `-ui-onboarding-complete` 设置初始路由、主题锁和引导抑制标志。
    public init(
        container: ApsisDependencyContainer,
        launchArguments: [String] = ProcessInfo.processInfo.arguments
    ) {
        self.container = container

        let parsedTheme = Self.parseLaunchTheme(from: launchArguments)
        self.forcedLaunchThemeMode = parsedTheme
        self.isThemeLockedByLaunchArgument = (parsedTheme != nil)
        if let parsedTheme {
            self.themePreference = (parsedTheme == .ivory) ? .light : .dark
        } else {
            self.themePreference = .dark
        }

        let parsedScreen = Self.parseLaunchScreen(from: launchArguments)
        self.activeRoute = parsedScreen ?? .atlas
        self.shouldPrepareFeynmanShowcaseOnLaunch = (parsedScreen == .feynmanStudio)
        self.isOnboardingComplete = Self.parseOnboardingComplete(from: launchArguments)
    }

    // MARK: - 生命周期引导与事件订阅

    /// 【业务意图】：执行应用启动异步水合——启动事件总线与 AppIntents 订阅、加载设置、预热感官引擎、刷新复习角标及费曼演示预演。
    /// 【边界条件】：具备幂等保护（仅首次调用生效）；若 `isThemeLockedByLaunchArgument == true`，持久化设置绝不覆盖启动锁定主题。
    /// 【副作用说明】：创建异步事件监听任务、读取仓库配置、预热触觉与音频硬件并更新角标计数。
    public func bootstrap() async {
        guard !hasBootstrapped else { return }
        hasBootstrapped = true

        startObservingDomainEvents()
        startObservingIntentRoutes()

        if let savedSettings = await container.loadPersistedSettingsSafely() {
            if !isThemeLockedByLaunchArgument {
                themePreference = savedSettings.themePreference
            }
            await container.applySensorySettings(savedSettings)
        } else {
            await container.prepareSensoryEngines()
        }

        if let pendingIntentURL = await ApsisIntentRouteBridge.shared.drainPendingURL() {
            handleOpenURL(pendingIntentURL)
        }

        await refreshDueRecallBadgeCount()

        if shouldPrepareFeynmanShowcaseOnLaunch {
            await container.feynmanViewModel.prepareDemoShowcaseIfNeeded()
        }
    }

    /// 【业务意图】：取消所有由协调器持有的后台异步监听任务（用于测试收尾或作用域销毁）。
    /// 【边界条件】：未启动监听时安全无操作。
    /// 【副作用说明】：取消并置空 `domainEventTask` 与 `intentRouteTask`。
    public func stopObserving() {
        domainEventTask?.cancel()
        domainEventTask = nil
        intentRouteTask?.cancel()
        intentRouteTask = nil
    }

    /// 【业务意图】：显式启动 `DomainEventBus` 监听流（同步外部测试或热重载场景），响应主题、FSRS 复习与课程掌握度变化。
    /// 【边界条件】：重复调用前先取消旧任务避免双重消费；严格校验 `isThemeLockedByLaunchArgument == false` 才接受总线主题变更。
    /// 【副作用说明】：在主线程创建异步事件消费循环。
    public func startObservingDomainEvents() {
        domainEventTask?.cancel()
        domainEventTask = Task { [weak self] in
            guard let self else { return }
            let stream = await self.container.eventBus.subscribeEvents(
                categories: [.appearance, .recall, .feynman]
            )
            for await event in stream {
                if Task.isCancelled { break }
                await self.handleDomainEvent(event)
            }
        }
    }

    /// 【业务意图】：同步来自外部系统外观环境的明暗色彩模式，以支持 `ThemeAppearancePreference.system` 实时切换。
    /// 【边界条件】：若系统色彩未变更则无操作；受 `-ui-theme` 锁定时不会干扰 `resolvedThemeMode`。
    /// 【副作用说明】：更新 `systemColorScheme`。
    public func updateSystemColorScheme(_ colorScheme: ColorScheme) {
        guard systemColorScheme != colorScheme else { return }
        systemColorScheme = colorScheme
    }

    /// 【业务意图】：异步查询并更新当前 FSRS 待复习卡片到期角标数量。
    /// 【边界条件】：读取失败时记录提示并保留既有角标值，不崩溃。
    /// 【副作用说明】：读取间隔复习仪表盘快照并更新 `dueRecallBadgeCount`。
    public func refreshDueRecallBadgeCount() async {
        do {
            let dashboard = try await container.recallFacade.loadRecallDashboard(
                lessons: ApsisCurriculumCatalog.allLessons
            )
            dueRecallBadgeCount = dashboard.dueCount
        } catch {
            // 仅保底保留当前有效角标读数，防止瞬态 I/O 异常清零提示
            dueRecallBadgeCount = max(0, dueRecallBadgeCount)
        }
    }

    // MARK: - 导航与跨工作台联动方法

    /// 【业务意图】：切换当前活跃的一级观测台工作区路由并关闭命令调色板。
    /// 【边界条件】：覆盖全部 6 个 `ObservatorySectionRoute`。
    /// 【副作用说明】：更新 `activeRoute` 与 `isCommandPalettePresented`。
    public func selectRoute(_ route: ObservatorySectionRoute) {
        isCommandPalettePresented = false
        activeRoute = route
    }

    /// 【业务意图】：从图谱、复习卡或深链接跳转到费曼教学工作坊并精准装载指定编号的微课会话。
    /// 【边界条件】：忽略空编号；先在视图模型侧完成课程切换后再切换路由，消除 `FeynmanStudioRootView` 首帧加载竞态。
    /// 【副作用说明】：清空费曼草稿撤销栈、加载目标课程会话并切换 `activeRoute = .feynmanStudio`。
    public func openLessonInFeynmanStudio(lessonID: String) {
        let trimmed = lessonID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            selectRoute(.feynmanStudio)
            return
        }
        isCommandPalettePresented = false
        Task { @MainActor [weak self] in
            guard let self else { return }
            await self.container.feynmanViewModel.selectLesson(id: trimmed)
            self.activeRoute = .feynmanStudio
        }
    }

    /// 【业务意图】：异步版本跳转到费曼工作坊指定课程，便于测试与异步流程顺序等待。
    /// 【边界条件】：目标课程不存在时视图模型将自动呈现可恢复错误横幅。
    /// 【副作用说明】：加载课程并切换 `activeRoute = .feynmanStudio`。
    public func openLessonInFeynmanStudioAsync(lessonID: String) async {
        let trimmed = lessonID.trimmingCharacters(in: .whitespacesAndNewlines)
        isCommandPalettePresented = false
        if !trimmed.isEmpty {
            await container.feynmanViewModel.selectLesson(id: trimmed)
        }
        activeRoute = .feynmanStudio
    }

    /// 【业务意图】：从费曼第 2 阶段或课程详情携带指定课程的仿真种子（`LessonSimulationSeed`）跳转进入对应学科实验台。
    /// 【边界条件】：准确向轨道、天球或光学视图模型调用 `applyLessonSeed(_:lessonID:)`；非实验台路由回退到标准路由跳转。
    /// 【副作用说明】：向目标工作台注入仿真初值、验证目标谓词并切换活跃路由。
    public func openWorkbenchFromLesson(route: ObservatorySectionRoute, lessonID: String) {
        isCommandPalettePresented = false
        guard let lesson = ApsisCurriculumCatalog.lesson(id: lessonID) else {
            activeRoute = route
            return
        }
        let seed = lesson.simulationSeed
        switch route {
        case .orbitalWorkbench:
            container.orbitalViewModel.applyLessonSeed(seed, lessonID: lesson.id)
            activeRoute = .orbitalWorkbench
        case .celestialLab:
            container.celestialViewModel.applyLessonSeed(seed, lessonID: lesson.id)
            activeRoute = .celestialLab
        case .opticsLab:
            container.opticsViewModel.applyLessonSeed(seed, lessonID: lesson.id)
            activeRoute = .opticsLab
        case .feynmanStudio:
            openLessonInFeynmanStudio(lessonID: lesson.id)
        case .atlas, .recallAnalytics:
            activeRoute = route
        }
    }

    /// 【业务意图】：通过命令调色板或快捷入口切换至轨道工作台并激活指定航天任务预设。
    /// 【边界条件】：需先确保工作台初始状态加载完成，防止异步首帧加载覆盖刚选中的预设。
    /// 【副作用说明】：切换至 `.orbitalWorkbench` 并选择目标轨道任务预设。
    public func openOrbitalPreset(presetID: String) {
        isCommandPalettePresented = false
        activeRoute = .orbitalWorkbench
        Task { @MainActor [weak self] in
            guard let self else { return }
            await self.container.orbitalViewModel.loadInitialState()
            self.container.orbitalViewModel.selectMissionPreset(presetID)
        }
    }

    /// 【业务意图】：通过命令调色板切换至光学实验台并装配指定望远镜预设。
    /// 【边界条件】：提前在导航前异步完成预设切换与追迹快照计算，防止 `OpticsLabRootView` 首帧重建旧配置。
    /// 【副作用说明】：切换至 `.opticsLab` 并激活指定光学系统预设。
    public func openOpticalPreset(_ presetKind: OpticalPresetKind) {
        isCommandPalettePresented = false
        Task { @MainActor [weak self] in
            guard let self else { return }
            await self.container.opticsViewModel.selectPreset(presetKind, autoFocus: true)
            self.activeRoute = .opticsLab
        }
    }

    // MARK: - 主题交互切换与深链接路由

    /// 【业务意图】：响应用户交互动作（快速切换按钮、侧边栏主题开关或命令调色板）切换外观主题偏好并持久化。
    /// 【边界条件】：用户显式主动切换时会解除启动参数的临时锁定状态，保证用户实时手势点击始终生效。
    /// 【副作用说明】：解除启动锁定、更新 `themePreference` 并持久化设置且向总线发布主题变更事件。
    public func applyThemePreference(_ preference: ThemeAppearancePreference) {
        unlockAndUpdateLocalThemePreference(preference)
        Task { @MainActor [weak self] in
            guard let self else { return }
            await self.container.atlasViewModel.applyThemePreference(preference)
        }
    }

    /// 【业务意图】：接收来自图谱主页自身已执行过持久化的主题切换回调，仅同步协调器实时主题状态而避免重复写盘。
    /// 【边界条件】：同样解除用户显式操作下的启动主题锁定。
    /// 【副作用说明】：更新协调器内存态 `themePreference`。
    public func receiveThemeSelectionFromAtlas(_ preference: ThemeAppearancePreference) {
        unlockAndUpdateLocalThemePreference(preference)
    }

    /// 【业务意图】：标记用户引导已完成，关闭或抑制后续引导提示。
    /// 【边界条件】：幂等更新。
    /// 【副作用说明】：设置 `isOnboardingComplete = true`。
    public func markOnboardingCompleted() {
        isOnboardingComplete = true
    }

    /// 【业务意图】：显式打开 `Cmd+K` 命令调色板弹窗（幂等，防止多处快捷键响应链同时触发造成二次关闭）。
    /// 【边界条件】：已打开时保持打开状态。
    /// 【副作用说明】：设置 `isCommandPalettePresented = true`。
    public func openCommandPalette() {
        isCommandPalettePresented = true
    }

    /// 【业务意图】：切换 `Cmd+K` 命令调色板显示状态。
    /// 【边界条件】：无。
    /// 【副作用说明】：翻转 `isCommandPalettePresented`。
    public func toggleCommandPalette() {
        isCommandPalettePresented.toggle()
    }

    /// 【业务意图】：解析来自 WidgetKit 小组件或 AppIntents 的 `apsis://` 深链接地址并直达目标路由或指定课程。
    /// 【边界条件】：兼容 `apsis://atlas`、`apsis://orbital`、`apsis://celestial`、`apsis://optics`、`apsis://feynman/<lessonID>` 与 `apsis://recall`；非 `apsis` 协议或空路径安全忽略。
    /// 【副作用说明】：修改 `activeRoute` 并按需触发课程或预设加载。
    @discardableResult
    public func handleOpenURL(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "apsis" else { return false }

        var segments: [String] = []
        if let host = url.host, !host.isEmpty {
            segments.append(host)
        }
        let pathParts = url.pathComponents.filter { $0 != "/" && !$0.isEmpty }
        segments.append(contentsOf: pathParts)

        guard let primary = segments.first?.lowercased() else {
            return false
        }
        let secondary = segments.count > 1 ? segments[1] : nil

        switch primary {
        case "atlas":
            selectRoute(.atlas)
            return true

        case "orbital", "orbits", "orbitalworkbench":
            if let presetID = secondary, MissionCatalogPresets.preset(id: presetID) != nil {
                openOrbitalPreset(presetID: presetID)
            } else {
                selectRoute(.orbitalWorkbench)
            }
            return true

        case "celestial", "sky", "celestiallab":
            selectRoute(.celestialLab)
            return true

        case "optics", "opticslab":
            if let rawPreset = secondary, let presetKind = OpticalPresetKind(rawValue: rawPreset) {
                openOpticalPreset(presetKind)
            } else {
                selectRoute(.opticsLab)
            }
            return true

        case "feynman", "learn", "feynmanstudio":
            if let lessonID = secondary, !lessonID.isEmpty {
                openLessonInFeynmanStudio(lessonID: lessonID)
            } else {
                selectRoute(.feynmanStudio)
            }
            return true

        case "recall", "recallanalytics":
            selectRoute(.recallAnalytics)
            return true

        default:
            return false
        }
    }

    // MARK: - 私有事件监听与启动参数解析辅助

    private func unlockAndUpdateLocalThemePreference(_ preference: ThemeAppearancePreference) {
        isThemeLockedByLaunchArgument = false
        forcedLaunchThemeMode = nil
        themePreference = preference
    }

    private func startObservingIntentRoutes() {
        intentRouteTask?.cancel()
        intentRouteTask = Task { [weak self] in
            guard let self else { return }
            let stream = await ApsisIntentRouteBridge.shared.urlStream()
            for await url in stream {
                if Task.isCancelled { break }
                self.handleOpenURL(url)
            }
        }
    }

    private func handleDomainEvent(_ event: ObservatoryDomainEvent) async {
        switch event {
        case let .themeChanged(preferenceRaw, _):
            guard !isThemeLockedByLaunchArgument else { return }
            if let parsed = ThemeAppearancePreference(rawValue: preferenceRaw) {
                themePreference = parsed
            }

        case .recallCardReviewed, .masteryStageAdvanced:
            await refreshDueRecallBadgeCount()
            await container.reloadObservatoryWidgets()

        default:
            break
        }
    }

    private static func parseLaunchTheme(from arguments: [String]) -> ApsisThemeMode? {
        guard let flagIndex = arguments.firstIndex(of: "-ui-theme"),
              flagIndex + 1 < arguments.count
        else {
            return nil
        }
        let rawValue = arguments[flagIndex + 1].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch rawValue {
        case "dark", "midnight":
            return .midnight
        case "light", "ivory":
            return .ivory
        default:
            return nil
        }
    }

    private static func parseLaunchScreen(from arguments: [String]) -> ObservatorySectionRoute? {
        guard let flagIndex = arguments.firstIndex(of: "-ui-screen"),
              flagIndex + 1 < arguments.count
        else {
            return nil
        }
        let rawValue = arguments[flagIndex + 1].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch rawValue {
        case "atlas":
            return .atlas
        case "orbital", "orbits", "orbitalworkbench":
            return .orbitalWorkbench
        case "celestial", "sky", "celestiallab":
            return .celestialLab
        case "optics", "opticslab":
            return .opticsLab
        case "feynman", "learn", "feynmanstudio":
            return .feynmanStudio
        case "recall", "recallanalytics":
            return .recallAnalytics
        default:
            return nil
        }
    }

    private static func parseOnboardingComplete(from arguments: [String]) -> Bool {
        guard let flagIndex = arguments.firstIndex(of: "-ui-onboarding-complete"),
              flagIndex + 1 < arguments.count
        else {
            return false
        }
        let rawValue = arguments[flagIndex + 1].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return rawValue == "yes" || rawValue == "true" || rawValue == "1"
    }
}
