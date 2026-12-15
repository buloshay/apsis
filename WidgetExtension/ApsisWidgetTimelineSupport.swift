import Foundation
import SwiftUI
import WidgetKit

/// 【职责说明】：承载 Apsis 全套桌面与锁屏小组件共享的时间线条目模型，封装基准渲染日期与跨进程快照。
/// 【设计模式】：不可变时间线条目值对象（Timeline Entry DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 并发规范，隔离视图与 `Date()` 实时调用。
public struct ApsisObservatoryTimelineEntry: TimelineEntry, Sendable {
    /// 系统小组件刷新基准时间戳（供相对倒计时展示，绝不在 `View.body` 内直接调用 `Date()`）。
    public let date: Date
    /// 主应用通过 App Group 共享容器发布的最新观测台学习与复习快照。
    public let snapshot: ApsisWidgetSnapshot

    /// 【业务意图】：构建桌面小组件时间线条目。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(date: Date, snapshot: ApsisWidgetSnapshot) {
        self.date = date
        self.snapshot = snapshot
    }
}

/// 【职责说明】：为 Apsis 三大桌面与锁屏小组件提供统一的时间线调度策略，优先从 `AppGroupWidgetBridge` 读取真实缓存快照。
/// 【设计模式】：WidgetKit 时间线提供者（Timeline Provider）+ 桥接适配器。
/// 【设计原则】：遵循单一职责原则(SRP)与独立扩展目标隔离编译规范。
public struct ApsisObservatoryTimelineProvider: TimelineProvider {
    /// 【业务意图】：初始化统一时间线提供者。
    /// 【边界条件】：无外部状态依赖，可在扩展隔离进程内直接构造。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：为 WidgetKit 图库与首次渲染提供纯正英文占位条目。
    /// 【边界条件】：使用固定纪元时间戳 `2026-01-01T12:00:00Z` 保证预览确定性。
    /// 【副作用说明】：纯函数构造。
    public func placeholder(in context: Context) -> ApsisObservatoryTimelineEntry {
        ApsisObservatoryTimelineEntry(
            date: Date(timeIntervalSince1970: 1_767_268_800),
            snapshot: ApsisWidgetSnapshot.placeholder
        )
    }

    /// 【业务意图】：在用户添加小组件或系统请求即时预览时读取最新持久化快照。
    /// 【边界条件】：若尚未建立共享快照则安全回退至 `ApsisWidgetSnapshot.placeholder`。
    /// 【副作用说明】：只读访问 App Group 文件或缓存目录。
    public func getSnapshot(in context: Context, completion: @escaping (ApsisObservatoryTimelineEntry) -> Void) {
        let loaded = AppGroupWidgetBridge().readSnapshotSync() ?? ApsisWidgetSnapshot.placeholder
        completion(ApsisObservatoryTimelineEntry(date: Date(), snapshot: loaded))
    }

    /// 【业务意图】：生成跨时段刷新时间线，在下次复习卡片到期时刻或常规 30 分钟节点请求系统重载小组件。
    /// 【边界条件】：若存在未来到期复习时间且距离现在 1 至 3600 秒之间，优先对齐该到期时刻触发精确刷新。
    /// 【副作用说明】：读取本地共享快照并提交 `Timeline`。
    public func getTimeline(in context: Context, completion: @escaping (Timeline<ApsisObservatoryTimelineEntry>) -> Void) {
        let now = Date()
        let loaded = AppGroupWidgetBridge().readSnapshotSync() ?? ApsisWidgetSnapshot.placeholder
        let entry = ApsisObservatoryTimelineEntry(date: now, snapshot: loaded)

        var nextRefresh = now.addingTimeInterval(1_800)
        if let dueAt = loaded.nextReviewDueAt, dueAt > now {
            let candidate = dueAt.addingTimeInterval(5.0)
            if candidate < nextRefresh {
                nextRefresh = candidate
            }
        }
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

/// 【职责说明】：提供小组件专用的主题解析、相对到期时间格式化与安全深度链接构造纯函数。
/// 【设计模式】：无状态辅助命名空间（Widget Formatting & Theme Helper）。
/// 【设计原则】：遵循单一职责原则(SRP)与代码零重复原则，仅依赖 `Foundation`、`SwiftUI` 与设计系统令牌。
public enum ApsisWidgetSupport {
    /// 【业务意图】：根据小组件环境 `ColorScheme` 解析对应的 `ApsisTheme`（暗夜天文台 Midnight 或白昼星历象牙 Ivory）。
    /// 【边界条件】：完整支持深浅双色无缝自适应。
    /// 【副作用说明】：纯函数。
    public static func resolvedTheme(for colorScheme: ColorScheme) -> ApsisTheme {
        let mode: ApsisThemeMode = (colorScheme == .dark) ? .midnight : .ivory
        return ApsisTheme.resolved(for: mode)
    }

    /// 【业务意图】：将小组件快照的 `deepLinkURLString` 或静态路由解析为合法的深度链接 `URL`。
    /// 【边界条件】：遇无效 URL 字符时安全回退至 `"apsis://atlas"`，绝不使用强制解包。
    /// 【副作用说明】：纯函数。
    public static func safeURL(from rawString: String, fallback: String = "apsis://atlas") -> URL? {
        if let parsed = URL(string: rawString), parsed.scheme != nil {
            return parsed
        }
        return URL(string: fallback)
    }

    /// 【业务意图】：基于小组件时间线基准时间 `referenceDate` 格式化下一节 FSRS 复习卡片的英文到期状态文案。
    /// 【边界条件】：严禁在函数内部访问系统 `Date()`；无计划日期时返回 `"Schedule current"`。
    /// 【副作用说明】：纯函数计算。
    public static func formattedDueStatus(
        dueCount: Int,
        nextReviewDueAt: Date?,
        referenceDate: Date
    ) -> String {
        if dueCount > 0 {
            return dueCount == 1 ? "1 card ready now" : "\(dueCount) cards due now"
        }
        guard let nextDue = nextReviewDueAt else {
            return "All intervals current"
        }
        let delta = nextDue.timeIntervalSince(referenceDate)
        if delta <= 0.0 {
            return "Review ready now"
        }
        if delta < 3_600.0 {
            let mins = max(1, Int((delta / 60.0).rounded()))
            return "Next due in \(mins)m"
        }
        if delta < 86_400.0 {
            let hours = max(1, Int((delta / 3_600.0).rounded()))
            return "Next due in \(hours)h"
        }
        let days = delta / 86_400.0
        return String(format: "Next due in %.1fd", days)
    }
}

/// 【职责说明】：绘制小组件专用的星盘矢量背景与细微轨道校准环，确保主屏幕与今日视图上保持 Apsis 高辨识度天文仪器质感。
/// 【设计模式】：可复用装饰画布视图（Widget Background Artwork View）。
/// 【设计原则】：遵循单一职责原则(SRP)与独立扩展目标零耦合规范。
public struct ApsisWidgetInstrumentBackground: View {
    private let theme: ApsisTheme
    private let showOrbitalArc: Bool

    /// 【业务意图】：构建小组件双主题天文台仪器底图。
    /// 【边界条件】：不启用 `Canvas` 耗能动画，纯静态几何光晕和刻线保障 WidgetKit 内存与能耗上限合规。
    /// 【副作用说明】：无。
    public init(theme: ApsisTheme, showOrbitalArc: Bool = true) {
        self.theme = theme
        self.showOrbitalArc = showOrbitalArc
    }

    /// 渲染适配 Midnight 深空蓝底与 Ivory 象牙档案底的小组件几何矢量底图。
    ///
    /// - 【业务意图】：让小组件一眼区别于系统默认纯色白框/黑框，延续主应用 Sky Guide × Brilliant 美学。
    /// - 【边界条件】：使用极低透明度避免干扰前景文本可读性。
    /// - 【副作用说明】：无。
    public var body: some View {
        ZStack {
            theme.colors.canvasVoid

            RadialGradient(
                colors: [
                    theme.colors.surfaceElevated.opacity(theme.isDark ? 0.65 : 0.72),
                    theme.colors.canvasVoid
                ],
                center: .topLeading,
                startRadius: 8.0,
                endRadius: 210.0
            )

            if showOrbitalArc {
                Canvas(rendersAsynchronously: false) { context, size in
                    let center = CGPoint(x: size.width * 0.88, y: size.height * 0.18)
                    let r1 = max(size.width, size.height) * 0.56
                    let r2 = r1 * 0.72

                    for (radius, dashed) in [(r1, true), (r2, false)] {
                        let rect = CGRect(
                            x: center.x - radius,
                            y: center.y - radius,
                            width: radius * 2.0,
                            height: radius * 2.0
                        )
                        context.stroke(
                            Path(ellipseIn: rect),
                            with: .color(theme.colors.gridReticle.opacity(theme.isDark ? 0.42 : 0.62)),
                            style: StrokeStyle(lineWidth: 0.9, dash: dashed ? [4.0, 4.0] : [])
                        )
                    }

                    let focusDot = CGRect(x: center.x - 2.5, y: center.y - 2.5, width: 5.0, height: 5.0)
                    context.fill(
                        Path(ellipseIn: focusDot),
                        with: .color(theme.colors.accentGold.opacity(0.65))
                    )
                }
            }
        }
    }
}

/// 【职责说明】：绘制小组件用的精密环形进度仪表弧（Mastery Ring / Calibration Gauge），支持常规桌面与锁屏微型尺度。
/// 【设计模式】：纯矢量几何弧形仪表视图（Vector Ring Component）。
/// 【设计原则】：遵循单一职责原则(SRP)与代码零重复原则。
public struct ApsisWidgetMasteryRing: View {
    private let fraction: Double
    private let centerValueText: String
    private let centerCaption: String?
    private let theme: ApsisTheme
    private let diameter: CGFloat
    private let lineWidth: CGFloat
    private let ringColor: Color

    /// 【业务意图】：构造可复用的桌面及锁屏小组件环形仪表。
    /// 【边界条件】：进度比例钳制在 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        fraction: Double,
        centerValueText: String,
        centerCaption: String? = nil,
        theme: ApsisTheme,
        diameter: CGFloat,
        lineWidth: CGFloat,
        ringColor: Color
    ) {
        self.fraction = min(1.0, max(0.0, fraction))
        self.centerValueText = centerValueText
        self.centerCaption = centerCaption
        self.theme = theme
        self.diameter = diameter
        self.lineWidth = lineWidth
        self.ringColor = ringColor
    }

    /// 渲染底层轨道环、进度扫掠弧线、端点焦点星点与中心等宽数字。
    ///
    /// - 【业务意图】：在有限小组件画布内高精度呈现课程掌握或元认知校准度比例。
    /// - 【边界条件】：零进度时保留基底轨道环，不绘制孤立圆点。
    /// - 【副作用说明】：无。
    public var body: some View {
        ZStack {
            Circle()
                .stroke(
                    theme.colors.gridReticle.opacity(theme.isDark ? 0.68 : 0.85),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )

            if fraction > 0.005 {
                Circle()
                    .trim(from: 0.0, to: CGFloat(fraction))
                    .stroke(
                        ringColor,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90.0))
            }

            VStack(spacing: 1.0) {
                Text(centerValueText)
                    .font(.system(size: diameter * 0.25, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.colors.inkPrimary)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                if let centerCaption {
                    Text(centerCaption)
                        .font(.system(size: max(8.5, diameter * 0.115), weight: .semibold, design: .monospaced))
                        .foregroundStyle(theme.colors.inkSecondary)
                        .lineLimit(1)
                }
            }
            .padding(lineWidth + 2.0)
        }
        .frame(width: diameter, height: diameter)
    }
}

/// 【职责说明】：渲染小组件内部单行紧致遥测胶囊徽章（如连胜天数、平均清晰度或校准精度）。
/// 【设计模式】：展示叶子视图（Widget Telemetry Pill）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ApsisWidgetTelemetryRow: View {
    private let label: String
    private let value: String
    private let accentColor: Color
    private let theme: ApsisTheme

    /// 【业务意图】：构建小组件内置遥测行。
    /// 【边界条件】：自适应截断保护，确保窄小组件内不溢流。
    /// 【副作用说明】：无。
    public init(label: String, value: String, accentColor: Color, theme: ApsisTheme) {
        self.label = label
        self.value = value
        self.accentColor = accentColor
        self.theme = theme
    }

    /// 渲染键名与等宽数值并置条。
    ///
    /// - 【业务意图】：保持与主应用 `TelemetryReadoutRow` 一致的等宽数字美学同时零跨模块耦合。
    /// - 【边界条件】：单行紧凑展示。
    /// - 【副作用说明】：无。
    public var body: some View {
        HStack(spacing: 6.0) {
            Circle()
                .fill(accentColor)
                .frame(width: 5.5, height: 5.5)

            Text(label.uppercased())
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(theme.colors.inkSecondary)
                .lineLimit(1)

            Spacer(minLength: 4.0)

            Text(value)
                .font(.system(size: 12.0, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(theme.colors.inkPrimary)
                .lineLimit(1)
        }
    }
}
