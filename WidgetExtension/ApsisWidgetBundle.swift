import Foundation
import SwiftUI
import WidgetKit

/// 【职责说明】：标识小组件深度链接反解析后的观测台目标工作区语义路由。
/// 【设计模式】：轻量目标路由代数和（Widget Deep-Link Destination）。
/// 【设计原则】：遵循单一职责原则(SRP)与独立扩展目标隔离编译原则。
public enum ApsisWidgetDeepLinkTarget: Sendable, Equatable, Hashable {
    /// 直达全景图谱首页。
    case atlas
    /// 直达间隔复习与校准分析中心。
    case recallAnalytics
    /// 直达指定编号的费曼五阶段教学工作坊。
    case feynmanLesson(lessonID: String)
}

/// 【职责说明】：统一维护 Apsis 小组件扩展的深度链接常量、Kind 注册表以及双向 URL 构造与解析纯函数。
/// 【设计模式】：静态路由器命名空间（Deep-Link Route Registry）。
/// 【设计原则】：遵循单一职责原则(SRP)与防御性边界校验原则。
public enum ApsisWidgetDeepLinkRoute {
    /// 每日直觉小组件唯一标识符。
    public static let dailyIntuitionWidgetKind = "com.apsis.observatory.widget.dailyIntuition"
    /// 轨道掌握环小组件唯一标识符。
    public static let orbitalMasteryWidgetKind = "com.apsis.observatory.widget.orbitalMastery"
    /// 下次费曼主动回忆小组件唯一标识符。
    public static let nextTeachBackWidgetKind = "com.apsis.observatory.widget.nextTeachBack"

    /// 直达全景图谱总览页的深度链接 URL 字符串。
    public static let atlasOverview = "apsis://atlas"
    /// 直达 FSRS 间隔复习与元认知校准台的深度链接 URL 字符串。
    public static let recallAnalytics = "apsis://recall"
    /// 费曼教学工作坊前缀（完整链接为 `apsis://feynman/<lessonID>`）。
    public static let feynmanLessonPrefix = "apsis://feynman/"

    /// 【业务意图】：根据课程唯一编码组装直达费曼工作坊的深度链接 `URL`。
    /// 【边界条件】：对空白或非法课程编号回退至默认图谱链接，拒绝拼接含空白路径片段的畸形 URL。
    /// 【副作用说明】：纯函数构造。
    public static func feynmanLessonURL(lessonID: String) -> URL? {
        let trimmed = lessonID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else {
            return URL(string: atlasOverview)
        }
        return URL(string: "\(feynmanLessonPrefix)\(encoded)")
    }

    /// 【业务意图】：将外部拉起的 `apsis://` 深度链接解析为强类型 `ApsisWidgetDeepLinkTarget`。
    /// 【边界条件】：非 `apsis` 协议头或未知路径安全降级返回 `.atlas`。
    /// 【副作用说明】：纯函数解析。
    public static func parseDestination(from url: URL) -> ApsisWidgetDeepLinkTarget {
        guard url.scheme?.lowercased() == "apsis" else {
            return .atlas
        }
        let host = url.host?.lowercased() ?? ""
        switch host {
        case "recall":
            return .recallAnalytics
        case "feynman":
            let pathLesson = url.pathComponents
                .filter { $0 != "/" }
                .first?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !pathLesson.isEmpty {
                return .feynmanLesson(lessonID: pathLesson)
            }
            return .atlas
        default:
            return .atlas
        }
    }
}

/// 【职责说明】：Apsis 天文台小组件扩展组合入口包，统一向 iOS/iPadOS WidgetKit 注册每日直觉、轨道掌握环及下次费曼回忆三大双主题小组件。
/// 【设计模式】：WidgetBundle 组合器模式（Widget Extension Composition Root）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 严格并发及应用扩展隔离编译规范。
@main
public struct ApsisWidgetBundle: WidgetBundle {
    /// 【业务意图】：初始化 Apsis 小组件扩展主入口。
    /// 【边界条件】：严格只引入 `Foundation`、`SwiftUI`、`WidgetKit` 与隔离桥接令牌模型。
    /// 【副作用说明】：无。
    public init() {}

    /// 注册全套 Apsis 桌面与锁屏小组件（全部支持 Midnight 深色与 Ivory 浅色双主题）。
    public var body: some Widget {
        DailyIntuitionWidget()
        OrbitalMasteryWidget()
        NextTeachBackWidget()
    }
}
