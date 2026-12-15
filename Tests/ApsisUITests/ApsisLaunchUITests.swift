import XCTest

/// 【职责说明】：提供 Apsis 全套端到端 UI 测试共用的英文启动参数构造器、跨端（iPhone/iPad）导航控件查找器与共享断言助手，消除测试代码重复。
/// 【设计模式】：测试夹具支持扩展（Test Fixture Helper）。
/// 【设计原则】：遵循 DRY 原则与单一职责原则(SRP)。
@MainActor
enum ApsisUITestSupport {
    /// 【业务意图】：使用标准英文语言区与确定性启动标志启动被测 Apsis 应用进程。
    /// 【边界条件】：强制注入 `-ui-onboarding-complete YES` 避免首次弹窗阻断自动化路径。
    /// 【副作用说明】：启动新的 `XCUIApplication` 测试进程。
    static func launchApp(theme: String, screen: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(en)",
            "-AppleLocale", "en_US",
            "-ui-theme", theme,
            "-ui-screen", screen,
            "-ui-onboarding-complete", "YES"
        ]
        app.launch()
        return app
    }

    /// 【业务意图】：在 iPhone 悬浮胶囊停靠栏或 iPad 观测台侧边栏中统一查找指定路由的可交互导航控件。
    /// 【边界条件】：优先探测紧凑底部停靠栏标识，未命中时回退至 iPad 侧边栏路由标识。
    /// 【副作用说明】：执行只读无障碍树查询。
    static func routeNavigationControl(in app: XCUIApplication, routeRawValue: String) -> XCUIElement {
        let dockElement = app.descendants(matching: .any)["apsis.dock.\(routeRawValue)"].firstMatch
        if dockElement.exists {
            return dockElement
        }
        return app.descendants(matching: .any)["apsis.sidebar.route.\(routeRawValue)"].firstMatch
    }

    /// 【业务意图】：按唯一无障碍标识符在任意控件类型中查找首个匹配元素，兼容自定义按钮与容器。
    /// 【边界条件】：返回 `.firstMatch` 避免多层无障碍容器树引发歧义异常。
    /// 【副作用说明】：只读查询。
    static func element(in app: XCUIApplication, identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }
}

/// 【职责说明】：验证应用冷启动渲染健康、全局六大路由交互切换、双主题动态切换与 `Cmd+K` 命令调色板可用性。
/// 【设计模式】：端到端核心交互 UI 测试套件。
/// 【设计原则】：遵循单一职责原则(SRP)与跨 iPhone/iPad 自适应断言规范。
@MainActor
final class ApsisLaunchUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    /// 【业务意图】：验证暗夜模式下冷启动进入 Atlas 总览页，正确呈现英雄直觉挑战卡与全套六路导航入口。
    /// 【边界条件】：兼容 iPhone 悬浮胶囊栏与 iPad 244pt 侧边栏。
    /// 【副作用说明】：启动被测 App。
    func testAtlasLaunchDarkDisplaysHeroAndNavigation() {
        let app = ApsisUITestSupport.launchApp(theme: "dark", screen: "atlas")

        XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.rootView").waitForExistence(timeout: 8.0))
        XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.dailyIntuitionHero").waitForExistence(timeout: 5.0))
        let hasThemeSwitch = ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.quickThemeToggle").exists
            || ApsisUITestSupport.element(in: app, identifier: "apsis.ipad.themeToggleIvory").exists
        XCTAssertTrue(hasThemeSwitch)

        for routeKey in ["atlas", "orbitalWorkbench", "celestialLab", "opticsLab", "feynmanStudio", "recallAnalytics"] {
            let navControl = ApsisUITestSupport.routeNavigationControl(in: app, routeRawValue: routeKey)
            XCTAssertTrue(navControl.waitForExistence(timeout: 4.0), "Missing navigation control for route '\(routeKey)'.")
        }
    }

    /// 【业务意图】：验证从 Atlas 出发依次通过底部停靠栏或侧边栏交互切换全部六大观测台工作区。
    /// 【边界条件】：每个页面切换后均等待其核心实验控件或根标识符渲染完成。
    /// 【副作用说明】：触发多次路由切换与工作台异步水合。
    func testInteractiveNavigationAcrossAllSixRoutes() {
        let app = ApsisUITestSupport.launchApp(theme: "dark", screen: "atlas")
        XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.rootView").waitForExistence(timeout: 8.0))

        let routeExpectations: [(route: String, markerIdentifier: String)] = [
            ("orbitalWorkbench", "apsis.orbital.tab.maneuver"),
            ("celestialLab", "apsis.celestial.root"),
            ("opticsLab", "apsis.optics.presetMenu"),
            ("feynmanStudio", "apsis.feynman.stageStepper"),
            ("recallAnalytics", "apsis.recall.rootView"),
            ("atlas", "apsis.atlas.rootView")
        ]

        for step in routeExpectations {
            let control = ApsisUITestSupport.routeNavigationControl(in: app, routeRawValue: step.route)
            XCTAssertTrue(control.waitForExistence(timeout: 8.0), "Expected route button for \(step.route)")
            control.tap()

            let marker = ApsisUITestSupport.element(in: app, identifier: step.markerIdentifier)
            XCTAssertTrue(
                marker.waitForExistence(timeout: 12.0),
                "Expected marker '\(step.markerIdentifier)' after navigating to \(step.route)"
            )
        }
    }

    /// 【业务意图】：验证快速外观切换按钮可在 Observatory Midnight 与 Ephemeris Ivory 之间往返切换并实时刷新状态（兼容 iPhone 图谱钮与 iPad 侧边栏切换器）。
    /// 【边界条件】：优先点击 `apsis.atlas.quickThemeToggle`，在 iPad 隐藏冗余顶钮时改用侧边栏 `apsis.ipad.themeToggleIvory` / `apsis.ipad.themeToggleMidnight`。
    /// 【副作用说明】：写入并更新本地主题设置。
    func testQuickThemeToggleSwitchesBetweenMidnightAndIvory() {
        let app = ApsisUITestSupport.launchApp(theme: "dark", screen: "atlas")
        XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.rootView").waitForExistence(timeout: 8.0))

        let quickToggle = ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.quickThemeToggle")
        if quickToggle.exists {
            XCTAssertTrue(quickToggle.label.contains("Ivory") || app.staticTexts["Ivory"].exists)
            quickToggle.tap()
            XCTAssertTrue(
                app.staticTexts["Midnight"].waitForExistence(timeout: 4.0)
                    || quickToggle.label.contains("Midnight")
            )
            quickToggle.tap()
            XCTAssertTrue(
                app.staticTexts["Ivory"].waitForExistence(timeout: 4.0)
                    || quickToggle.label.contains("Ivory")
            )
        } else {
            let ivoryPill = ApsisUITestSupport.element(in: app, identifier: "apsis.ipad.themeToggleIvory")
            let midnightPill = ApsisUITestSupport.element(in: app, identifier: "apsis.ipad.themeToggleMidnight")
            XCTAssertTrue(ivoryPill.waitForExistence(timeout: 4.0))
            ivoryPill.tap()
            XCTAssertTrue(midnightPill.waitForExistence(timeout: 4.0))
            midnightPill.tap()
            XCTAssertTrue(ivoryPill.isHittable)
        }
    }

    /// 【业务意图】：验证全局 `Cmd+K` 命令调色板可通过 iPad 侧边栏按钮、iPhone 图谱命令按钮或硬件快捷键呼出，检索到课程后直达费曼教学工作坊。
    /// 【边界条件】：优先触发显式触控入口（`apsis.ipad.commandPaletteButton` 或 `apsis.atlas.commandPaletteButton`），回退使用 `Cmd+K` 快捷键。
    /// 【副作用说明】：打开命令调色板并执行跨工作台搜索跳转。
    func testCommandPaletteAvailabilityAndSearchNavigation() {
        let app = ApsisUITestSupport.launchApp(theme: "dark", screen: "atlas")
        XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.rootView").waitForExistence(timeout: 8.0))

        let padCommandButton = ApsisUITestSupport.element(in: app, identifier: "apsis.ipad.commandPaletteButton")
        let phoneCommandButton = ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.commandPaletteButton")
        if padCommandButton.exists {
            padCommandButton.tap()
        } else if phoneCommandButton.waitForExistence(timeout: 4.0) {
            phoneCommandButton.tap()
        } else {
            app.typeKey("k", modifierFlags: .command)
        }

        let paletteRoot = ApsisUITestSupport.element(in: app, identifier: "apsis.commandPalette.rootView")
        XCTAssertTrue(paletteRoot.waitForExistence(timeout: 6.0))

        let searchField = ApsisUITestSupport.element(in: app, identifier: "apsis.commandPalette.searchField")
        XCTAssertTrue(searchField.waitForExistence(timeout: 4.0))
        searchField.tap()
        searchField.typeText("ORB-02")

        let orb02Row = ApsisUITestSupport.element(in: app, identifier: "apsis.commandPalette.lesson.ORB-02")
        XCTAssertTrue(orb02Row.waitForExistence(timeout: 4.0))
        orb02Row.tap()

        XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.feynman.stageStepper").waitForExistence(timeout: 12.0))
    }

    /// 【业务意图】：验证 iPad 常规屏下 244pt 侧边栏可折叠为 64pt 窄轨并恢复展开，在 iPhone 紧凑屏下验证悬浮停靠栏布局生效。
    /// 【边界条件】：根据当前设备无障碍树自适应分支断言，保证双端均零跳过通过。
    /// 【副作用说明】：在 iPad 模拟器上触发两次侧边栏展开/收起状态切换。
    func testAdaptiveSidebarToggleOrCompactDockPresence() {
        let app = ApsisUITestSupport.launchApp(theme: "dark", screen: "atlas")
        XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.rootView").waitForExistence(timeout: 10.0))

        let sidebarToggle = ApsisUITestSupport.element(in: app, identifier: "apsis.ipad.sidebarToggle")
        if sidebarToggle.exists {
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.ipad.sidebar").exists)
            sidebarToggle.tap()
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.ipad.collapsedRail").waitForExistence(timeout: 4.0))
            sidebarToggle.tap()
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.ipad.sidebar").waitForExistence(timeout: 4.0))
        } else {
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.dock.atlas").exists)
        }
    }
}
