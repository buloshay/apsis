import SwiftUI

/// 【职责说明】：Apsis 观测台应用程序生命周期入口，负责挂载唯一组合根容器、全局导航协调器与跨端主视口外壳。
/// 【设计模式】：应用组合入口壳（Application Entry Composition Shell）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，所有业务状态均委派给 `ApsisDependencyContainer` 与 `ApsisAppCoordinator`。
@main
public struct ApsisApp: App {
    @State private var container: ApsisDependencyContainer
    @State private var coordinator: ApsisAppCoordinator

    /// 【业务意图】：初始化应用入口，在主线程隔离域构造全局依赖容器并同步解析启动参数（如 `-ui-theme`、`-ui-screen`）。
    /// 【边界条件】：在主线程 UI 启动路径上使用 `MainActor.assumeIsolated` 满足 Swift 6 严格并发安全要求。
    /// 【副作用说明】：读取 `ProcessInfo.processInfo.arguments` 并初始化各领域门面与视图模型。
    public init() {
        let (builtContainer, builtCoordinator) = MainActor.assumeIsolated {
            let dependencyContainer = ApsisDependencyContainer()
            let appCoordinator = ApsisAppCoordinator(container: dependencyContainer)
            return (dependencyContainer, appCoordinator)
        }
        _container = State(initialValue: builtContainer)
        _coordinator = State(initialValue: builtCoordinator)
    }

    /// 声明应用主窗口场景及键盘快捷键菜单栏入口。
    ///
    /// - 【业务意图】：挂载全自适应 `ApsisRootShellView` 并为外接键盘与 iPadOS 快捷键 HUD 提供观测台指令菜单。
    /// - 【边界条件】：根主题注入仅由 `ApsisRootShellView` 内部单次执行，绝不重复叠加 `.preferredColorScheme`。
    /// - 【副作用说明】：无。
    public var body: some Scene {
        WindowGroup {
            ApsisRootShellView(
                container: container,
                coordinator: coordinator
            )
        }
        .commands {
            CommandMenu("Observatory") {
                Button("Command Palette") {
                    coordinator.openCommandPalette()
                }
                .keyboardShortcut("k", modifiers: .command)

                Divider()

                ForEach(Array(ObservatorySectionRoute.allCases.enumerated()), id: \.element) { index, route in
                    if let digit = Character("\(index + 1)") as Character? {
                        Button(route.displayTitle) {
                            coordinator.selectRoute(route)
                        }
                        .keyboardShortcut(KeyEquivalent(digit), modifiers: .command)
                    }
                }
            }
        }
    }
}
