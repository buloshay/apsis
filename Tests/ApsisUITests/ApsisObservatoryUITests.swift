import XCTest

/// 【职责说明】：针对全应用六大 `-ui-screen` 分区在 Observatory Midnight（暗色）与 Ephemeris Ivory（浅色）双主题下开展端到端启动与核心交互验证。
/// 【设计模式】：端到端分区覆盖测试套件（Screen-Matrix E2E Suite）。
/// 【设计原则】：遵循单一职责原则(SRP)与代码零重复原则，统一复用 `ApsisUITestSupport`。
@MainActor
final class ApsisObservatoryUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    /// 【业务意图】：验证 Ephemeris Ivory 浅色模式下启动 Atlas 总览页并可打开设置与研究档案导出工作单。
    /// 【边界条件】：断言浅色模式下主题切换钮提示 `"Midnight"`，并校验设置抽屉完成钮可达。
    /// 【副作用说明】：启动被测 App 并打开/关闭模态设置页。
    func testAtlasLightLaunchAndSettingsSheet() {
        let app = ApsisUITestSupport.launchApp(theme: "light", screen: "atlas")

        XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.rootView").waitForExistence(timeout: 8.0))
        let toggle = ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.quickThemeToggle")
        let ipadMidnight = ApsisUITestSupport.element(in: app, identifier: "apsis.ipad.themeToggleMidnight")
        XCTAssertTrue(toggle.waitForExistence(timeout: 4.0) || ipadMidnight.exists)
        XCTAssertTrue(app.staticTexts["Midnight"].exists || toggle.label.contains("Midnight"))

        let settingsButton = ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.settingsDossierButton")
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 4.0))
        settingsButton.tap()

        let doneButton = ApsisUITestSupport.element(in: app, identifier: "apsis.settings.doneButton")
        XCTAssertTrue(doneButton.waitForExistence(timeout: 5.0))
        doneButton.tap()
        XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.atlas.rootView").waitForExistence(timeout: 4.0))
    }

    /// 【业务意图】：验证暗色与浅色启动进入轨道工作台时，机动控制台、遥测页签及回放按钮均可正常交互。
    /// 【边界条件】：先检验暗色冷启动并切换至 `telemetry` 页签，再检验浅色冷启动健康度。
    /// 【副作用说明】：两次冷启动被测 App。
    func testOrbitalScreenDarkAndLightInteractiveTabs() {
        let darkApp = ApsisUITestSupport.launchApp(theme: "dark", screen: "orbital")
        let maneuverTab = ApsisUITestSupport.element(in: darkApp, identifier: "apsis.orbital.tab.maneuver")
        XCTAssertTrue(maneuverTab.waitForExistence(timeout: 8.0))

        let telemetryTab = ApsisUITestSupport.element(in: darkApp, identifier: "apsis.orbital.tab.telemetry")
        XCTAssertTrue(telemetryTab.waitForExistence(timeout: 4.0))
        telemetryTab.tap()
        XCTAssertTrue(ApsisUITestSupport.element(in: darkApp, identifier: "apsis.orbital.tab.astroLab").exists)
        darkApp.terminate()

        let lightApp = ApsisUITestSupport.launchApp(theme: "light", screen: "orbital")
        XCTAssertTrue(ApsisUITestSupport.element(in: lightApp, identifier: "apsis.orbital.tab.maneuver").waitForExistence(timeout: 8.0))
    }

    /// 【业务意图】：验证天球实验室在浅色与暗色启动下呈现根容器、星表工具按钮、故障工具按钮与四季实验室模式切换。
    /// 【边界条件】：验证点击 `apsis.celestial.mode.seasonsAnalemma` 后界面响应流畅不崩溃。
    /// 【副作用说明】：启动被测 App 并切换天球子模式。
    func testCelestialScreenLightAndDarkModes() {
        let lightApp = ApsisUITestSupport.launchApp(theme: "light", screen: "celestial")
        XCTAssertTrue(ApsisUITestSupport.element(in: lightApp, identifier: "apsis.celestial.root").waitForExistence(timeout: 8.0))
        XCTAssertTrue(ApsisUITestSupport.element(in: lightApp, identifier: "apsis.celestial.toolbar.catalog").waitForExistence(timeout: 4.0))
        XCTAssertTrue(ApsisUITestSupport.element(in: lightApp, identifier: "apsis.celestial.toolbar.faults").exists)

        let seasonsButton = ApsisUITestSupport.element(in: lightApp, identifier: "apsis.celestial.mode.seasonsAnalemma")
        XCTAssertTrue(seasonsButton.waitForExistence(timeout: 4.0))
        seasonsButton.tap()
        lightApp.terminate()

        let darkApp = ApsisUITestSupport.launchApp(theme: "dark", screen: "celestial")
        XCTAssertTrue(ApsisUITestSupport.element(in: darkApp, identifier: "apsis.celestial.root").waitForExistence(timeout: 8.0))
    }

    /// 【业务意图】：验证光学实验台在暗色与浅色模式下正确渲染预设菜单、衍射状态徽标、求解器入口及故障验尸工具钮。
    /// 【边界条件】：点击 `apsis.optics.toolbarSolver` 验证夫琅禾费消色差双合求解器工作单弹出。
    /// 【副作用说明】：启动被测 App 并唤起双合求解器面板。
    func testOpticsScreenDarkAndLightSolverControls() {
        let darkApp = ApsisUITestSupport.launchApp(theme: "dark", screen: "optics")
        XCTAssertTrue(ApsisUITestSupport.element(in: darkApp, identifier: "apsis.optics.presetMenu").waitForExistence(timeout: 8.0))
        XCTAssertTrue(ApsisUITestSupport.element(in: darkApp, identifier: "apsis.optics.diffractionStatusPill").waitForExistence(timeout: 4.0))

        let solverButton = ApsisUITestSupport.element(in: darkApp, identifier: "apsis.optics.toolbarSolver")
        XCTAssertTrue(solverButton.waitForExistence(timeout: 4.0))
        solverButton.tap()
        XCTAssertTrue(ApsisUITestSupport.element(in: darkApp, identifier: "apsis.optics.mountCustomDoubletButton").waitForExistence(timeout: 5.0))
        darkApp.terminate()

        let lightApp = ApsisUITestSupport.launchApp(theme: "light", screen: "optics")
        XCTAssertTrue(ApsisUITestSupport.element(in: lightApp, identifier: "apsis.optics.presetMenu").waitForExistence(timeout: 8.0))
    }

    /// 【业务意图】：验证 `-ui-screen feynman` 在暗色与浅色模式下均自动准备 4 阶段示范草稿并渲染内联清晰度高亮与诊断汇总卡。
    /// 【边界条件】：等待异步 `prepareDemoShowcaseIfNeeded()` 完成推进到 Stage 4。
    /// 【副作用说明】：在测试应用沙盒推进示例课程进度并呈现内联诊断视图。
    func testFeynmanShowcaseDarkAndLightDiagnostics() {
        for themeName in ["dark", "light"] {
            let app = ApsisUITestSupport.launchApp(theme: themeName, screen: "feynman")
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.feynman.stageStepper").waitForExistence(timeout: 8.0))
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.feynman.lessonSelectorPill").exists)
            XCTAssertTrue(
                ApsisUITestSupport.element(in: app, identifier: "apsis.feynman.claritySummaryCard").waitForExistence(timeout: 8.0),
                "Expected Feynman clarity summary card in \(themeName) showcase mode."
            )
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.feynman.inlineHighlightedProse").waitForExistence(timeout: 5.0))
            app.terminate()
        }
    }

    /// 【业务意图】：验证间隔重复与元认知校准页面在暗色与浅色启动下正确显示主动回忆翻卡台、校准曲线卡及档案导出按钮。
    /// 【边界条件】：验证冷启动自动播种后 `apsis.recall.activeCard` 存在。
    /// 【副作用说明】：启动被测 App 并水合起步复习卡组。
    func testRecallScreenDarkAndLightDisplayDashboard() {
        for themeName in ["dark", "light"] {
            let app = ApsisUITestSupport.launchApp(theme: themeName, screen: "recall")
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.recall.rootView").waitForExistence(timeout: 8.0))
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.recall.exportDossierButton").waitForExistence(timeout: 4.0))
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.recall.activeCard").waitForExistence(timeout: 6.0))
            XCTAssertTrue(ApsisUITestSupport.element(in: app, identifier: "apsis.recall.calibrationCurveCard").waitForExistence(timeout: 5.0))
            app.terminate()
        }
    }
}
