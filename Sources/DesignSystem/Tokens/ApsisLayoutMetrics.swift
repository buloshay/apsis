import Foundation
import SwiftUI

/// 【职责说明】：描述当前设备视口所处的空间版式分级，用于驱动紧凑单栏与 iPad 双栏/三栏工作台的自适应切换。
/// 【设计模式】：策略判定枚举 (Layout Classification Enumeration)。
/// 【设计原则】：遵循单一职责原则 (SRP)，将设备尺寸归类从具体视图排版代码解耦出来。
public enum ApsisLayoutSizeClass: String, CaseIterable, Sendable, Hashable, Codable {

    /// 紧凑型竖屏布局（如 393pt iPhone 或窄幅 iPad Slide Over 窗口）。
    case compactPhone

    /// iPad 常规竖屏或较窄分屏工作台（支持双栏切换或收敛检视侧栏）。
    case regularPadCompactSplit

    /// iPad 横屏或全屏工作台（提供完整左侧实验画布与 380pt 右侧精密检视栏，可选 260pt 导航轨）。
    case regularPadExpandedSplit
}

/// 【职责说明】：集中定义 Apsis 全平台的空间间距阶梯、圆角半径、悬浮舱安全留白、最小 44pt 触控热区及 iPad 分栏宽度基准。
/// 【设计模式】：不可变配置对象 (Layout Token Value Object)。
/// 【设计原则】：遵循开闭原则 (OCP) 与迪米特法则 (LoD)，保证全组件跨 iPhone/iPad 的几何一致性并杜绝魔法数字。
public struct ApsisLayoutMetrics: Sendable, Equatable {

    /// 超微间距（4pt）：用于标尺刻度、微徽章内边距。
    public let spacingXXS: CGFloat

    /// 紧凑间距（8pt）：用于遥测键值内部及紧凑工具条按钮间隔。
    public let spacingXS: CGFloat

    /// 小型间距（12pt）：用于卡片内部元素与表单行间距。
    public let spacingSM: CGFloat

    /// 基准间距（16pt）：用于标准容器内边距与卡片外边距。
    public let spacingMD: CGFloat

    /// 大型间距（24pt）：用于实验台工作区与编辑级章节分段间隔。
    public let spacingLG: CGFloat

    /// 特大间距（32pt）：用于英雄级画布抬头与模态空白留白。
    public let spacingXL: CGFloat

    /// 宏大间距（48pt）：用于引导空状态与跨区视口分隔。
    public let spacingXXL: CGFloat

    /// 微型圆角（6pt）：用于紧凑遥测徽章与高亮下划线胶囊。
    public let radiusMicro: CGFloat

    /// 控件圆角（10pt）：用于分段开关、滑块通道及次级按钮。
    public let radiusControl: CGFloat

    /// 卡片圆角（16pt）：用于实验仪器面板与课程卡片外壳。
    public let radiusCard: CGFloat

    /// 抽屉与工作单圆角（24pt）：用于紧凑模式可拉升底栏与弹窗面板。
    public let radiusSheet: CGFloat

    /// 底部悬浮胶囊停靠栏圆角（28pt）：呈现 Sky Guide 式天文仪器药丸轮廓。
    public let radiusDockCapsule: CGFloat

    /// 精密 1pt 仪器发丝线边框宽度。
    public let hairlineWidth: CGFloat

    /// 背景星盘与坐标标尺极细网格线宽（0.75pt）。
    public let reticleStrokeWidth: CGFloat

    /// 激活焦点环描边宽度（2.0pt）。
    public let focusRingWidth: CGFloat

    /// 主物理轨道与光学射线矢量标准线宽（2.2pt）。
    public let vectorStrokeWidth: CGFloat

    /// 苹果人机界面指南规定的最小无障碍触控目标尺寸（44pt）。
    public let minimumTouchTarget: CGFloat

    /// 紧凑设备底部悬浮停靠栏本体高度（60pt）。
    public let compactDockHeight: CGFloat

    /// 底部内容滚动与画布安全避让高度（84pt），确保 `.safeAreaInset(edge: .bottom)` 永不遮挡按钮或文本。
    public let compactDockBottomClearance: CGFloat

    /// iPad 顶部/底部浮动工具条推荐高度（48pt）。
    public let floatingUtilityHeight: CGFloat

    /// iPad 左侧星图/课程导航侧栏标准宽度（260pt）。
    public let padSidebarWidth: CGFloat

    /// iPad 右侧精密遥测与费曼检视栏标准宽度（380pt）。
    public let padInspectorWidth: CGFloat

    /// iPad 双栏模式下保证实验画布不至过窄的最小安全宽度（420pt）。
    public let padMinCanvasWidth: CGFloat

    /// iPhone 标准基准宽度阈值（393pt，对应 iPhone 15/16/17 标准屏宽）。
    public let compactPhoneWidthThreshold: CGFloat

    /// 遥测行从水平排布自动折叠为纵向堆叠的宽度阈值（360pt，适应 393pt 设备边距后内容区宽）。
    public let telemetryStackWidthThreshold: CGFloat

    /// 构造完整的空间几何度量令牌集。
    ///
    /// - 【业务意图】：将所有屏幕适配常量集中封装并确保触控热区、分栏宽度等核心约束始终处于安全边界内。
    /// - 【边界条件】：`minimumTouchTarget` 不允许低于 44pt；所有宽度和圆角均保持非负。
    /// - 【副作用说明】：无副作用。
    public init(
        spacingXXS: CGFloat = 4.0,
        spacingXS: CGFloat = 8.0,
        spacingSM: CGFloat = 12.0,
        spacingMD: CGFloat = 16.0,
        spacingLG: CGFloat = 24.0,
        spacingXL: CGFloat = 32.0,
        spacingXXL: CGFloat = 48.0,
        radiusMicro: CGFloat = 6.0,
        radiusControl: CGFloat = 10.0,
        radiusCard: CGFloat = 16.0,
        radiusSheet: CGFloat = 24.0,
        radiusDockCapsule: CGFloat = 28.0,
        hairlineWidth: CGFloat = 1.0,
        reticleStrokeWidth: CGFloat = 0.75,
        focusRingWidth: CGFloat = 2.0,
        vectorStrokeWidth: CGFloat = 2.2,
        minimumTouchTarget: CGFloat = 44.0,
        compactDockHeight: CGFloat = 60.0,
        compactDockBottomClearance: CGFloat = 84.0,
        floatingUtilityHeight: CGFloat = 48.0,
        padSidebarWidth: CGFloat = 260.0,
        padInspectorWidth: CGFloat = 380.0,
        padMinCanvasWidth: CGFloat = 420.0,
        compactPhoneWidthThreshold: CGFloat = 393.0,
        telemetryStackWidthThreshold: CGFloat = 360.0
    ) {
        self.spacingXXS = max(spacingXXS, 0.0)
        self.spacingXS = max(spacingXS, 0.0)
        self.spacingSM = max(spacingSM, 0.0)
        self.spacingMD = max(spacingMD, 0.0)
        self.spacingLG = max(spacingLG, 0.0)
        self.spacingXL = max(spacingXL, 0.0)
        self.spacingXXL = max(spacingXXL, 0.0)
        self.radiusMicro = max(radiusMicro, 0.0)
        self.radiusControl = max(radiusControl, 0.0)
        self.radiusCard = max(radiusCard, 0.0)
        self.radiusSheet = max(radiusSheet, 0.0)
        self.radiusDockCapsule = max(radiusDockCapsule, 0.0)
        self.hairlineWidth = max(hairlineWidth, 0.5)
        self.reticleStrokeWidth = max(reticleStrokeWidth, 0.5)
        self.focusRingWidth = max(focusRingWidth, 1.0)
        self.vectorStrokeWidth = max(vectorStrokeWidth, 1.0)
        self.minimumTouchTarget = max(minimumTouchTarget, 44.0)
        self.compactDockHeight = max(compactDockHeight, 44.0)
        self.compactDockBottomClearance = max(compactDockBottomClearance, compactDockHeight + 12.0)
        self.floatingUtilityHeight = max(floatingUtilityHeight, 44.0)
        self.padSidebarWidth = max(padSidebarWidth, 220.0)
        self.padInspectorWidth = max(padInspectorWidth, 300.0)
        self.padMinCanvasWidth = max(padMinCanvasWidth, 320.0)
        self.compactPhoneWidthThreshold = max(compactPhoneWidthThreshold, 320.0)
        self.telemetryStackWidthThreshold = max(telemetryStackWidthThreshold, 260.0)
    }

    /// 默认标准跨端空间布局度量基准。
    public static let standardObservatory = ApsisLayoutMetrics()

    /// 根据容器可用宽度及水平 SizeClass 判定当前设备版式分级。
    ///
    /// - 【业务意图】：消除各页面手写判断 `UIDevice.current` 的耦合逻辑，统一响应式断点行为。
    /// - 【边界条件】：即使在 iPad 上，当处于窄幅 Slide Over 或 1/3 Split View（宽度 < 720pt）时，也自动降级为紧凑单栏逻辑。
    /// - 【副作用说明】：无副作用。
    public func resolvedLayoutClass(
        availableWidth: CGFloat,
        horizontalSizeClass: UserInterfaceSizeClass?
    ) -> ApsisLayoutSizeClass {
        if horizontalSizeClass == .compact || availableWidth < 720.0 {
            return .compactPhone
        }
        if availableWidth >= (padMinCanvasWidth + padInspectorWidth + padSidebarWidth) {
            return .regularPadExpandedSplit
        }
        return .regularPadCompactSplit
    }

    /// 计算 iPad 双栏工作台右侧检视栏的自适应宽度，确保左侧实验画布不低于安全最小宽度。
    ///
    /// - 【业务意图】：防止在 iPad 分屏窗口下固定 380pt 检视栏挤压物理仿真画布导致刻度重叠。
    /// - 【边界条件】：当剩余空间不足以同时容纳 `padMinCanvasWidth` 和 `padInspectorWidth` 时，按比例收窄至 310pt~380pt 之间。
    /// - 【副作用说明】：无副作用。
    public func workbenchInspectorWidth(availableWidth: CGFloat) -> CGFloat {
        let maxAllowed = max(availableWidth - padMinCanvasWidth, 300.0)
        return min(padInspectorWidth, maxAllowed)
    }

    /// 根据容器宽度与辅助功能字体尺寸，决定遥测行是否应当切换到垂直堆叠模式。
    ///
    /// - 【业务意图】：配合 `ViewThatFits`，进一步为非文本视图提供决定性排版提示，杜绝 393pt 屏幕字段截断。
    /// - 【边界条件】：当开启较大 Dynamic Type（`.accessibility1` 及以上）或宽度低于 `telemetryStackWidthThreshold` 时返回 true。
    /// - 【副作用说明】：无副作用。
    public func shouldStackTelemetryRow(
        availableWidth: CGFloat,
        dynamicTypeSize: DynamicTypeSize
    ) -> Bool {
        if dynamicTypeSize.isAccessibilitySize {
            return true
        }
        return availableWidth < telemetryStackWidthThreshold
    }

    /// 计算适应当前容器宽度的页面水平安全边距。
    ///
    /// - 【业务意图】：在窄屏 iPhone 上紧凑利用屏幕宽度，在宽屏 iPad 上保留舒适呼吸感。
    /// - 【边界条件】：宽度 <= 393pt 返回 16pt，中等宽度返回 20pt，宽屏返回 24pt。
    /// - 【副作用说明】：无副作用。
    public func contentHorizontalPadding(for availableWidth: CGFloat) -> CGFloat {
        if availableWidth <= compactPhoneWidthThreshold {
            return spacingMD
        } else if availableWidth < 768.0 {
            return 20.0
        } else {
            return spacingLG
        }
    }

    /// 生成仪器卡片容器的内边距集合。
    ///
    /// - 【业务意图】：区分紧凑与常规容器的卡片内部留白，避免窄屏卡片内部挤压。
    /// - 【边界条件】：`compact` 为 true 时使用 12pt，否则使用 16pt。
    /// - 【副作用说明】：无副作用。
    public func cardInsets(compact: Bool = false) -> EdgeInsets {
        let pad = compact ? spacingSM : spacingMD
        return EdgeInsets(top: pad, leading: pad, bottom: pad, trailing: pad)
    }
}
