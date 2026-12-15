import Foundation
import SwiftUI

/// 【职责说明】：定义 Apsis 设计系统中全部排版语义角色，区分编辑级衬线标题、几何无衬线正文及仪器等宽遥测字体。
/// 【设计模式】：策略枚举键 (Strategy Key Enumeration)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与接口隔离原则 (ISP)，使文本视图只依赖语义角色而无需硬编码字号。
public enum ApsisTextRole: String, CaseIterable, Sendable, Hashable, Codable {

    /// 英雄级主展示衬线标题，用于课程开篇与星图概览头部。
    case heroDisplay

    /// 编辑级章节衬线标题，对应 Brilliant 风格的清晰概念引导头部。
    case editorialTitle

    /// 小节衬线标题，用于控制台分区与原理卡片顶栏。
    case sectionHeader

    /// 清晰无衬线正文章节与费曼教学输入排版，含舒适行距。
    case bodyProse

    /// 交互控件与按钮标签文字，兼顾紧凑胶囊与无障碍可读性。
    case controlLabel

    /// 辅助注释、下标说明与时间标签文字。
    case captionMeta

    /// 天文台仪器核心数值读数，强制启用等宽数字防抖动。
    case telemetryValue

    /// 遥测字段键名与坐标轴刻度标号，适合全大写紧凑排版。
    case telemetryAxis

    /// 物理公式与参数方程等宽排版角色。
    case equationFormula

    /// 徽章与状态计数器等宽紧凑文字。
    case badgeCounter
}

/// 【职责说明】：描述单个文本角色的字体设计族、基准字号、动态字号锚点、行距、字偶距及等宽数字策略。
/// 【设计模式】：不可变规范对象 (Specification Value Object)。
/// 【设计原则】：遵循开闭原则 (OCP)，主题工厂可通过配置不同排版规格微调暗夜与白昼模式的字重和行距感。
public struct ApsisTypographySpec: Sendable, Equatable {

    /// SwiftUI 字体设计族（`.serif`、`.default` 或 `.monospaced`）。
    public let design: Font.Design

    /// 参考动态文本样式，用于驱动系统 Dynamic Type 缩放。
    public let relativeTextStyle: Font.TextStyle

    /// 标准动态字号下的基准点值（Point Size）。
    public let baseSize: CGFloat

    /// 字体粗细规格。
    public let weight: Font.Weight

    /// 附加行间距（单位：pt）。
    public let lineSpacing: CGFloat

    /// 字符字偶追踪间距（Tracking，单位：pt）。
    public let tracking: CGFloat

    /// 是否强制启用 `.monospacedDigit()` 以保证实时仿真数字稳定对齐。
    public let usesMonospacedDigits: Bool

    /// 是否建议用于全大写字段标签（如遥测轴标题）。
    public let prefersUppercase: Bool

    /// 构造完整的字体排版规范对象。
    ///
    /// - 【业务意图】：将视觉设计师设定的字族、行高、字间距及数字等宽属性统一收口，防止零散字体修饰。
    /// - 【边界条件】：`baseSize` 最小钳位至 `10.0pt`，`lineSpacing` 非负。
    /// - 【副作用说明】：无副作用。
    public init(
        design: Font.Design,
        relativeTextStyle: Font.TextStyle,
        baseSize: CGFloat,
        weight: Font.Weight,
        lineSpacing: CGFloat = 0.0,
        tracking: CGFloat = 0.0,
        usesMonospacedDigits: Bool = false,
        prefersUppercase: Bool = false
    ) {
        self.design = design
        self.relativeTextStyle = relativeTextStyle
        self.baseSize = max(baseSize, 10.0)
        self.weight = weight
        self.lineSpacing = max(lineSpacing, 0.0)
        self.tracking = tracking
        self.usesMonospacedDigits = usesMonospacedDigits
        self.prefersUppercase = prefersUppercase
    }

    /// 生成支持系统 Dynamic Type 缩放的 SwiftUI `Font` 实例。
    ///
    /// - 【业务意图】：使用系统文本样式基座匹配用户辅助功能字体大小偏好，兼顾精确的设计字族与字重。
    /// - 【边界条件】：对于需要精确响应辅助功能大字体的正文和标题使用 `.system(relativeTextStyle, design:weight:)`。
    /// - 【副作用说明】：无副作用。
    public var swiftUIFont: Font {
        Font.system(relativeTextStyle, design: design, weight: weight)
    }

    /// 生成按指定比例系数或固定基准尺寸构造的 `Font`（适用于精密仪器表盘内部固定比例绘制）。
    ///
    /// - 【业务意图】：在矢量表盘或小组件受限画布中按比例生成可读字体，避免超出圆环界限。
    /// - 【边界条件】：缩放系数被安全限定在 [0.6, 2.0] 范围内。
    /// - 【副作用说明】：无副作用。
    public func scaledCanvasFont(multiplier: CGFloat = 1.0) -> Font {
        let clampedMultiplier = min(max(multiplier, 0.6), 2.0)
        return Font.system(size: baseSize * clampedMultiplier, weight: weight, design: design)
    }
}

/// 【职责说明】：汇聚全部十种 Apsis 语义排版令牌，并提供统一的角色查询接口与默认工厂配置。
/// 【设计模式】：享元与抽象工厂产品载体 (Flyweight Product)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，保证全工程排版风格高度一致。
public struct ApsisTypographyTokens: Sendable, Equatable {

    /// 英雄级主展示衬线字体规格。
    public let heroDisplaySpec: ApsisTypographySpec

    /// 编辑级章节衬线字体规格。
    public let editorialTitleSpec: ApsisTypographySpec

    /// 小节衬线标题字体规格。
    public let sectionHeaderSpec: ApsisTypographySpec

    /// 正文与费曼解释文本字体规格。
    public let bodyProseSpec: ApsisTypographySpec

    /// 控件与交互按钮标签字体规格。
    public let controlLabelSpec: ApsisTypographySpec

    /// 次级说明与元信息字体规格。
    public let captionMetaSpec: ApsisTypographySpec

    /// 仪器主数值等宽字体规格。
    public let telemetryValueSpec: ApsisTypographySpec

    /// 遥测字段键名与坐标轴等宽字体规格。
    public let telemetryAxisSpec: ApsisTypographySpec

    /// 物理方程公式等宽字体规格。
    public let equationFormulaSpec: ApsisTypographySpec

    /// 徽章计数器等宽字体规格。
    public let badgeCounterSpec: ApsisTypographySpec

    /// 英雄展示字体快捷访问属性。
    public var heroDisplay: Font { heroDisplaySpec.swiftUIFont }

    /// 编辑标题字体快捷访问属性。
    public var editorialTitle: Font { editorialTitleSpec.swiftUIFont }

    /// 小节标题字体快捷访问属性。
    public var sectionHeader: Font { sectionHeaderSpec.swiftUIFont }

    /// 正文文章字体快捷访问属性。
    public var bodyProse: Font { bodyProseSpec.swiftUIFont }

    /// 控件标签字体快捷访问属性。
    public var controlLabel: Font { controlLabelSpec.swiftUIFont }

    /// 元信息标注字体快捷访问属性。
    public var captionMeta: Font { captionMetaSpec.swiftUIFont }

    /// 遥测数值字体快捷访问属性。
    public var telemetryValue: Font { telemetryValueSpec.swiftUIFont }

    /// 遥测轴标签字体快捷访问属性。
    public var telemetryAxis: Font { telemetryAxisSpec.swiftUIFont }

    /// 物理方程字体快捷访问属性。
    public var equationFormula: Font { equationFormulaSpec.swiftUIFont }

    /// 徽章数字字体快捷访问属性。
    public var badgeCounter: Font { badgeCounterSpec.swiftUIFont }

    /// 通过全套十种排版规格初始化排版令牌容器。
    ///
    /// - 【业务意图】：由主题工厂构造完整的排版体系，确保 Dark Midnight 与 Light Ivory 可定制细腻的字重与行距差。
    /// - 【边界条件】：所有参数均为不可变值类型，直接绑定对应语义角色。
    /// - 【副作用说明】：无副作用。
    public init(
        heroDisplaySpec: ApsisTypographySpec,
        editorialTitleSpec: ApsisTypographySpec,
        sectionHeaderSpec: ApsisTypographySpec,
        bodyProseSpec: ApsisTypographySpec,
        controlLabelSpec: ApsisTypographySpec,
        captionMetaSpec: ApsisTypographySpec,
        telemetryValueSpec: ApsisTypographySpec,
        telemetryAxisSpec: ApsisTypographySpec,
        equationFormulaSpec: ApsisTypographySpec,
        badgeCounterSpec: ApsisTypographySpec
    ) {
        self.heroDisplaySpec = heroDisplaySpec
        self.editorialTitleSpec = editorialTitleSpec
        self.sectionHeaderSpec = sectionHeaderSpec
        self.bodyProseSpec = bodyProseSpec
        self.controlLabelSpec = controlLabelSpec
        self.captionMetaSpec = captionMetaSpec
        self.telemetryValueSpec = telemetryValueSpec
        self.telemetryAxisSpec = telemetryAxisSpec
        self.equationFormulaSpec = equationFormulaSpec
        self.badgeCounterSpec = badgeCounterSpec
    }

    /// 根据语义角色查询对应 `ApsisTypographySpec` 完整排版描述。
    ///
    /// - 【业务意图】：让通用文本修饰器与自定义 Canvas 渲染器能按角色检索行距、字偶距及等宽数字策略。
    /// - 【边界条件】：穷举 `ApsisTextRole` 所有枚举值，编译期保证无遗漏分支。
    /// - 【副作用说明】：无副作用。
    public func spec(for role: ApsisTextRole) -> ApsisTypographySpec {
        switch role {
        case .heroDisplay:
            return heroDisplaySpec
        case .editorialTitle:
            return editorialTitleSpec
        case .sectionHeader:
            return sectionHeaderSpec
        case .bodyProse:
            return bodyProseSpec
        case .controlLabel:
            return controlLabelSpec
        case .captionMeta:
            return captionMetaSpec
        case .telemetryValue:
            return telemetryValueSpec
        case .telemetryAxis:
            return telemetryAxisSpec
        case .equationFormula:
            return equationFormulaSpec
        case .badgeCounter:
            return badgeCounterSpec
        }
    }

    /// 根据语义角色直接返回可响应 Dynamic Type 的 `Font`。
    ///
    /// - 【业务意图】：简化常见视图直接获取字体的代码路径。
    /// - 【边界条件】：委托 `spec(for:)` 处理全部角色映射。
    /// - 【副作用说明】：无副作用。
    public func font(for role: ApsisTextRole) -> Font {
        spec(for: role).swiftUIFont
    }

    /// 生成符合 DESIGN.md 基准规范的默认天文台排版令牌集。
    ///
    /// - 【业务意图】：提供开箱即用的高质量默认排版方案，涵盖 `.title2` 英雄衬线、5pt 行距正文及等宽遥测字体。
    /// - 【边界条件】：可在暗夜模式下适当微调参数，在白昼模式下保持更清晰的印刷衬线节奏。
    /// - 【副作用说明】：无副作用。
    public static func standardObservatory(
        proseLineSpacing: CGFloat = 5.0,
        editorialWeight: Font.Weight = .semibold
    ) -> ApsisTypographyTokens {
        ApsisTypographyTokens(
            heroDisplaySpec: ApsisTypographySpec(
                design: .serif,
                relativeTextStyle: .title2,
                baseSize: 24.0,
                weight: editorialWeight,
                lineSpacing: 3.0,
                tracking: -0.2
            ),
            editorialTitleSpec: ApsisTypographySpec(
                design: .serif,
                relativeTextStyle: .title3,
                baseSize: 20.0,
                weight: editorialWeight,
                lineSpacing: 2.5,
                tracking: -0.1
            ),
            sectionHeaderSpec: ApsisTypographySpec(
                design: .serif,
                relativeTextStyle: .headline,
                baseSize: 17.0,
                weight: editorialWeight,
                lineSpacing: 2.0,
                tracking: 0.0
            ),
            bodyProseSpec: ApsisTypographySpec(
                design: .default,
                relativeTextStyle: .body,
                baseSize: 16.0,
                weight: .regular,
                lineSpacing: proseLineSpacing,
                tracking: 0.0
            ),
            controlLabelSpec: ApsisTypographySpec(
                design: .default,
                relativeTextStyle: .subheadline,
                baseSize: 14.0,
                weight: .medium,
                lineSpacing: 1.5,
                tracking: 0.1
            ),
            captionMetaSpec: ApsisTypographySpec(
                design: .default,
                relativeTextStyle: .footnote,
                baseSize: 13.0,
                weight: .regular,
                lineSpacing: 2.0,
                tracking: 0.1
            ),
            telemetryValueSpec: ApsisTypographySpec(
                design: .monospaced,
                relativeTextStyle: .callout,
                baseSize: 15.0,
                weight: .semibold,
                lineSpacing: 0.0,
                tracking: 0.2,
                usesMonospacedDigits: true
            ),
            telemetryAxisSpec: ApsisTypographySpec(
                design: .monospaced,
                relativeTextStyle: .caption2,
                baseSize: 11.0,
                weight: .semibold,
                lineSpacing: 0.0,
                tracking: 0.9,
                usesMonospacedDigits: true,
                prefersUppercase: true
            ),
            equationFormulaSpec: ApsisTypographySpec(
                design: .monospaced,
                relativeTextStyle: .subheadline,
                baseSize: 14.0,
                weight: .medium,
                lineSpacing: 2.0,
                tracking: 0.2,
                usesMonospacedDigits: true
            ),
            badgeCounterSpec: ApsisTypographySpec(
                design: .monospaced,
                relativeTextStyle: .caption,
                baseSize: 12.0,
                weight: .bold,
                lineSpacing: 0.0,
                tracking: 0.4,
                usesMonospacedDigits: true
            )
        )
    }
}

/// 【职责说明】：将 `ApsisTextRole` 排版规范统一注入任意 SwiftUI 文本或容器视图的修饰器。
/// 【设计模式】：装饰器模式 (Decorator)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与组合优于继承原则，集中处理字体、行距、字偶距及等宽数字。
public struct ApsisTypographyModifier: ViewModifier {

    @Environment(\.apsisTheme) private var theme

    private let role: ApsisTextRole
    private let colorOverride: Color?
    private let clampDynamicType: Bool

    /// 创建语义文本排版修饰器。
    ///
    /// - 【业务意图】：允许组件在声明式视图树中用单一修饰调用应用完整的天文台排版系统。
    /// - 【边界条件】：若 `clampDynamicType` 为 true，则限制超大辅助字号不超过 `.accessibility2`，防止仪表盘溢流。
    /// - 【副作用说明】：无副作用。
    public init(role: ApsisTextRole, color: Color? = nil, clampDynamicType: Bool = false) {
        self.role = role
        self.colorOverride = color
        self.clampDynamicType = clampDynamicType
    }

    /// 合成应用字体、前景色、行距与等宽数字的修饰后视图。
    ///
    /// - 【业务意图】：读取当前环境主题的排版规范并一致地装饰目标文本内容。
    /// - 【边界条件】：仅当规格声明 `usesMonospacedDigits` 时附加 `.monospacedDigit()` 修饰。
    /// - 【副作用说明】：无副作用。
    public func body(content: Content) -> some View {
        let spec = theme.typography.spec(for: role)
        let styled = content
            .font(spec.swiftUIFont)
            .lineSpacing(spec.lineSpacing)
            .tracking(spec.tracking)
            .foregroundStyle(colorOverride ?? defaultInkColor(for: role))

        Group {
            if spec.usesMonospacedDigits {
                styled.monospacedDigit()
            } else {
                styled
            }
        }
        .dynamicTypeSize(clampDynamicType ? (.xSmall ... .accessibility2) : (.xSmall ... .accessibility5))
    }

    private func defaultInkColor(for role: ApsisTextRole) -> Color {
        switch role {
        case .heroDisplay, .editorialTitle, .sectionHeader, .bodyProse, .controlLabel, .telemetryValue, .equationFormula:
            return theme.colors.inkPrimary
        case .telemetryAxis, .captionMeta, .badgeCounter:
            return theme.colors.inkSecondary
        }
    }
}

/// 【职责说明】：为所有 SwiftUI `View` 提供语义化 `.apsisTextStyle(_:)` 便捷扩展。
/// 【设计模式】：流式装饰器入口 (Fluent Decorator Extension)。
/// 【设计原则】：遵循迪米特法则 (LoD)，视图层无需直接访问内部 `ApsisTypographySpec` 细节。
public extension View {

    /// 为当前视图应用指定的 Apsis 排版语义角色及默认主题墨色。
    ///
    /// - 【业务意图】：统一所有标题、长篇费曼阐释与仪器遥测值的字体渲染行为。
    /// - 【边界条件】：传入 `color` 可覆写默认角色墨水；`clampDynamicType` 适用于紧凑仪表盘胶囊。
    /// - 【副作用说明】：无副作用。
    func apsisTextStyle(
        _ role: ApsisTextRole,
        color: Color? = nil,
        clampDynamicType: Bool = false
    ) -> some View {
        modifier(ApsisTypographyModifier(role: role, color: color, clampDynamicType: clampDynamicType))
    }
}
