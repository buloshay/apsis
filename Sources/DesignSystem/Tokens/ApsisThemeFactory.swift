import Foundation
import SwiftUI

/// 【职责说明】：枚举 Apsis 支持的双重视觉主题模式，分别对标 Sky Guide 暗夜天文台美学与 Brilliant 白昼星历档案纸美学。
/// 【设计模式】：类型安全策略键 (Type-Safe Strategy Key)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，作为主题抽象工厂的分发标识。
public enum ApsisThemeMode: String, CaseIterable, Sendable, Hashable, Codable, Identifiable {

    /// 暗夜天文台深邃主题：午夜天顶墨底配合拱点暖金与矢量青辉光。
    case midnight

    /// 白昼星历档案纸主题：温润象牙纸面配合烧焦黄铜与蓝图钴蓝墨水。
    case ivory

    /// `Identifiable` 唯一标识。
    public var id: String { rawValue }

    /// 面向英语用户的主题显示名称。
    public var displayTitle: String {
        switch self {
        case .midnight:
            return "Observatory Midnight"
        case .ivory:
            return "Ephemeris Ivory"
        }
    }

    /// 面向用户的主题简短视觉说明。
    public var subtitle: String {
        switch self {
        case .midnight:
            return "Deep zenith instrumentation for dark-room sky & orbit study"
        case .ivory:
            return "Warm archival clarity with high-contrast ink & brass calibers"
        }
    }

    /// 对应的 SwiftUI 系统色彩模式（`.dark` 或 `.light`）。
    public var preferredColorScheme: ColorScheme {
        switch self {
        case .midnight:
            return .dark
        case .ivory:
            return .light
        }
    }

    /// 切换后的对立主题模式。
    public var toggled: ApsisThemeMode {
        switch self {
        case .midnight:
            return .ivory
        case .ivory:
            return .midnight
        }
    }

    /// 主题切换按钮推荐使用的 SF Symbols 图标名。
    public var symbolName: String {
        switch self {
        case .midnight:
            return "moon.stars.fill"
        case .ivory:
            return "sun.max.fill"
        }
    }
}

/// 【职责说明】：封装仪器外壳的高光折边、阴影弥散、环境光晕与星野颗粒密度等高程质感参数。
/// 【设计模式】：不可变值对象 (Elevation Token Value Object)。
/// 【设计原则】：遵循单一职责原则 (SRP)，将“暗夜发光质感”与“白昼纸面投影质感”抽象为统一参数模型。
public struct ApsisElevationTokens: Sendable, Equatable {

    /// 卡片阴影色彩（暗夜模式下偏深邃星夜，白昼模式下偏暖灰纸影）。
    public let shadowColor: Color

    /// 常规仪器卡片阴影弥散半径（pt）。
    public let cardShadowRadius: CGFloat

    /// 常规仪器卡片阴影垂直偏移（pt）。
    public let cardShadowYOffset: CGFloat

    /// 悬浮停靠舱阴影弥散半径（pt）。
    public let overlayShadowRadius: CGFloat

    /// 顶部边缘高光细线透明度（模拟金属/玻璃面板微弱反光）。
    public let bezelSpecularOpacity: Double

    /// 画布背景星点/纸纹微粒的基础透明度。
    public let canvasGrainOpacity: Double

    /// 控制节点外环径向辉光叠加强度系数。
    public let glowStrengthMultiplier: Double

    /// 是否使用深色发光物理模型（true 表示暗夜天文台模式，false 表示白昼印刷油墨模型）。
    public let usesLuminousGlowModel: Bool

    /// 构造完整的质感与高程令牌集。
    ///
    /// - 【业务意图】：精确刻画暗夜硬件冷光质感与白昼纸质档案卡阴影质感之间的细微物理差异。
    /// - 【边界条件】：所有透明度比例均自动钳位至 [0.0, 1.0]，阴影半径非负。
    /// - 【副作用说明】：无副作用。
    public init(
        shadowColor: Color,
        cardShadowRadius: CGFloat,
        cardShadowYOffset: CGFloat,
        overlayShadowRadius: CGFloat,
        bezelSpecularOpacity: Double,
        canvasGrainOpacity: Double,
        glowStrengthMultiplier: Double,
        usesLuminousGlowModel: Bool
    ) {
        self.shadowColor = shadowColor
        self.cardShadowRadius = max(cardShadowRadius, 0.0)
        self.cardShadowYOffset = cardShadowYOffset
        self.overlayShadowRadius = max(overlayShadowRadius, 0.0)
        self.bezelSpecularOpacity = min(max(bezelSpecularOpacity, 0.0), 1.0)
        self.canvasGrainOpacity = min(max(canvasGrainOpacity, 0.0), 1.0)
        self.glowStrengthMultiplier = min(max(glowStrengthMultiplier, 0.1), 2.5)
        self.usesLuminousGlowModel = usesLuminousGlowModel
    }
}

/// 【职责说明】：汇聚某一具体主题模式下的全套色彩、排版、空间布局与高程质感令牌，作为环境注入的统一载体。
/// 【设计模式】：抽象工厂组合产品 (Composite Product) + 环境上下文对象。
/// 【设计原则】：遵循迪米特法则 (LoD) 与依赖倒置原则 (DIP)，视图只需读取单一 `@Environment(\.apsisTheme)` 即可获得完整视觉契约。
public struct ApsisTheme: Sendable, Equatable {

    /// 当前主题所对应的主题模式标识。
    public let mode: ApsisThemeMode

    /// 语义调色板令牌集。
    public let colors: ApsisColorTokens

    /// 排版字阶令牌集。
    public let typography: ApsisTypographyTokens

    /// 响应式空间几何令牌集。
    public let layout: ApsisLayoutMetrics

    /// 高程阴影与光晕质感令牌集。
    public let elevation: ApsisElevationTokens

    /// 便捷判断当前是否处于暗夜天文台模式。
    public var isDark: Bool {
        mode == .midnight
    }

    /// 构造完整的 Apsis 主题容器实例。
    ///
    /// - 【业务意图】：由 `ApsisThemeFactory` 在装配阶段生成不可变主题快照供整个视图树安全共享。
    /// - 【边界条件】：不可变结构体天然满足 Swift 6 严格并发 `Sendable` 要求。
    /// - 【副作用说明】：无副作用。
    public init(
        mode: ApsisThemeMode,
        colors: ApsisColorTokens,
        typography: ApsisTypographyTokens,
        layout: ApsisLayoutMetrics,
        elevation: ApsisElevationTokens
    ) {
        self.mode = mode
        self.colors = colors
        self.typography = typography
        self.layout = layout
        self.elevation = elevation
    }

    /// 暗夜天文台预设静态主题快照。
    public static let midnight: ApsisTheme = ObservatoryMidnightThemeFactory().makeTheme()

    /// 白昼星历象牙预设静态主题快照。
    public static let ivory: ApsisTheme = EphemerisIvoryThemeFactory().makeTheme()

    /// 根据指定主题模式解析返回对应的主题快照。
    ///
    /// - 【业务意图】：为应用根容器、预览及小组件提供零分配的声明式主题解析入口。
    /// - 【边界条件】：全枚举穷举覆盖 `.midnight` 与 `.ivory`。
    /// - 【副作用说明】：无副作用。
    public static func resolved(for mode: ApsisThemeMode) -> ApsisTheme {
        ApsisThemeRegistry.factory(for: mode).makeTheme()
    }
}

/// 【职责说明】：定义生成一整族互洽设计令牌的抽象工厂契约，确保暗夜与白昼主题在结构上严格对齐。
/// 【设计模式】：抽象工厂模式 (Abstract Factory)。
/// 【设计原则】：遵循开闭原则 (OCP) 与里氏替换原则 (LSP)，新增自定义观测台主题皮肤只需新增工厂实现类，无需修改消费组件。
public protocol ApsisThemeFactory: Sendable {

    /// 当前工厂所生产主题对应的主题模式枚举。
    var mode: ApsisThemeMode { get }

    /// 生产当前主题的完整语义色彩令牌族。
    ///
    /// - 【业务意图】：保证所有表面色、墨色和物理矢量色在同一光环境下的对比度一致。
    /// - 【边界条件】：所有 `*Readable` 前景色在各表面层级上的 WCAG 对比度均需 >= 4.5:1。
    /// - 【副作用说明】：纯工厂构造，无副作用。
    func makeColorTokens() -> ApsisColorTokens

    /// 生产当前主题的排版字阶令牌族。
    ///
    /// - 【业务意图】：针对深底发光字与白底墨水字调整精细字重及行距感。
    /// - 【边界条件】：保证全部十种 `ApsisTextRole` 均可查询且遥测字体等宽数字开启。
    /// - 【副作用说明】：无副作用。
    func makeTypographyTokens() -> ApsisTypographyTokens

    /// 生产当前主题的空间布局度量令牌族。
    ///
    /// - 【业务意图】：提供满足 iPhone 393pt 适配及 iPad 分栏标准的统一几何基线。
    /// - 【边界条件】：触控热区最小保持 44pt。
    /// - 【副作用说明】：无副作用。
    func makeLayoutMetrics() -> ApsisLayoutMetrics

    /// 生产当前主题的质感与阴影高程令牌族。
    ///
    /// - 【业务意图】：区分深空硬件光晕与浅色档案卡轻盈投影。
    /// - 【边界条件】：透明度与扩散半径处于安全范围。
    /// - 【副作用说明】：无副作用。
    func makeElevationTokens() -> ApsisElevationTokens

    /// 装配并返回完整的不可变 `ApsisTheme` 实例。
    ///
    /// - 【业务意图】：提供一站式主题产品装配方法。
    /// - 【边界条件】：默认实现依次调用各族子工厂并组合为 `ApsisTheme`。
    /// - 【副作用说明】：无副作用。
    func makeTheme() -> ApsisTheme
}

/// 【职责说明】：为 `ApsisThemeFactory` 协议提供默认主题容器装配实现，消除具体主题工厂类的样板组合代码。
/// 【设计模式】：模板方法扩展 (Template Method Default Extension)。
/// 【设计原则】：遵循开闭原则 (OCP) 与 DRY 原则，保持工厂装配流程单一且可扩展。
public extension ApsisThemeFactory {

    /// 默认抽象工厂装配方法，将四大令牌族组合为完整主题对象。
    ///
    /// - 【业务意图】：消除具体主题工厂类编写重复装配模板代码的必要。
    /// - 【边界条件】：依赖各具体工厂准确实现四个子方法。
    /// - 【副作用说明】：无副作用。
    func makeTheme() -> ApsisTheme {
        ApsisTheme(
            mode: mode,
            colors: makeColorTokens(),
            typography: makeTypographyTokens(),
            layout: makeLayoutMetrics(),
            elevation: makeElevationTokens()
        )
    }
}

/// 【职责说明】：提供主题模式到具体主题抽象工厂实例的集中式无状态注册分发器。
/// 【设计模式】：静态注册表 / 简单工厂路由器 (Registry)。
/// 【设计原则】：遵循依赖倒置原则 (DIP)，允许上层仅持有 `ApsisThemeFactory` 协议接口。
public enum ApsisThemeRegistry: Sendable {

    /// 根据指定主题模式返回对应的 `ApsisThemeFactory` 具体实现。
    ///
    /// - 【业务意图】：将抽象工厂的选择逻辑集中收口，方便未来在启动参数或单元测试中替换主题工厂。
    /// - 【边界条件】：完整覆写 `.midnight` 和 `.ivory` 两种标准模式。
    /// - 【副作用说明】：无副作用。
    public static func factory(for mode: ApsisThemeMode) -> any ApsisThemeFactory {
        switch mode {
        case .midnight:
            return ObservatoryMidnightThemeFactory()
        case .ivory:
            return EphemerisIvoryThemeFactory()
        }
    }
}

/// 【职责说明】：SwiftUI 环境键值定义，用于在全视图树传递当前激活的 `ApsisTheme`。
/// 【设计模式】：环境依赖注入键 (Environment Injection Key)。
/// 【设计原则】：遵循依赖倒置原则 (DIP)，子视图通过 `@Environment(\.apsisTheme)` 解耦主题初始化细节。
private struct ApsisThemeEnvironmentKey: EnvironmentKey {
    static let defaultValue: ApsisTheme = ApsisTheme.midnight
}

/// 【职责说明】：向 `EnvironmentValues` 暴露 `apsisTheme` 读写通道。
/// 【设计模式】：环境扩展适配器 (Environment Extension)。
/// 【设计原则】：遵循迪米特法则 (LoD)，为全套修饰器与仪器组件提供一致的环境入口。
public extension EnvironmentValues {

    /// 当前子树生效的 Apsis 主题配置。
    var apsisTheme: ApsisTheme {
        get { self[ApsisThemeEnvironmentKey.self] }
        set { self[ApsisThemeEnvironmentKey.self] = newValue }
    }
}

/// 【职责说明】：向子树注入指定 `ApsisThemeMode` 并可选同步系统 `preferredColorScheme` 的视图修饰器。
/// 【设计模式】：装饰器模式 (Decorator)。
/// 【设计原则】：遵循单一职责原则 (SRP)，统一管理主题环境覆写、系统外观联动及文本默认墨色。
public struct ApsisThemeInjectorModifier: ViewModifier {

    private let theme: ApsisTheme
    private let appliesPreferredColorScheme: Bool

    /// 创建主题环境注入修饰器。
    ///
    /// - 【业务意图】：在应用根视图或特定预览容器上声明式绑定主题，确保系统控件和自定义画布色彩同步切换。
    /// - 【边界条件】：当用于小组件内部局部着色而不想覆盖宿主系统方案时，可将 `appliesPreferredColorScheme` 设为 false。
    /// - 【副作用说明】：无副作用。
    public init(theme: ApsisTheme, appliesPreferredColorScheme: Bool = true) {
        self.theme = theme
        self.appliesPreferredColorScheme = appliesPreferredColorScheme
    }

    /// 注入主题令牌并根据配置应用色彩模式。
    ///
    /// - 【业务意图】：将 `ApsisTheme` 写入 SwiftUI 环境，同时设定基础前景墨色以保障无障碍阅读。
    /// - 【边界条件】：若 `appliesPreferredColorScheme` 为 true，则向系统窗口声明 `.dark` 或 `.light`。
    /// - 【副作用说明】：无副作用。
    public func body(content: Content) -> some View {
        let base = content
            .environment(\.apsisTheme, theme)
            .foregroundStyle(theme.colors.inkPrimary)

        if appliesPreferredColorScheme {
            base.preferredColorScheme(theme.mode.preferredColorScheme)
        } else {
            base
        }
    }
}

/// 【职责说明】：为所有 SwiftUI `View` 提供简洁的主题注入链式入口。
/// 【设计模式】：流式装饰器扩展 (Fluent Extension)。
/// 【设计原则】：遵循开闭原则 (OCP)。
public extension View {

    /// 向当前视图子树注入指定模式的 Apsis 主题（支持 `.midnight` 与 `.ivory`）。
    ///
    /// - 【业务意图】：使根节点、弹窗以及双主题预览能够用一行代码切换整个观测台视觉体系。
    /// - 【边界条件】：默认同步修改 `preferredColorScheme`；在 Widget 场景可按需关闭。
    /// - 【副作用说明】：无副作用。
    func apsisTheme(
        _ mode: ApsisThemeMode,
        appliesPreferredColorScheme: Bool = true
    ) -> some View {
        modifier(
            ApsisThemeInjectorModifier(
                theme: ApsisTheme.resolved(for: mode),
                appliesPreferredColorScheme: appliesPreferredColorScheme
            )
        )
    }

    /// 直接向当前视图子树注入已构建好的自定义 `ApsisTheme` 实例。
    ///
    /// - 【业务意图】：支持自定义实验性主题工厂直接接入视图层级。
    /// - 【边界条件】：传入值需符合 `ApsisTheme` 完整令牌约束。
    /// - 【副作用说明】：无副作用。
    func apsisTheme(
        _ customTheme: ApsisTheme,
        appliesPreferredColorScheme: Bool = true
    ) -> some View {
        modifier(
            ApsisThemeInjectorModifier(
                theme: customTheme,
                appliesPreferredColorScheme: appliesPreferredColorScheme
            )
        )
    }
}
