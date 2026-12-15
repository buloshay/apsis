import Foundation
import SwiftUI
import WidgetKit

/// 【职责说明】：渲染“每日宇宙直觉挑战（Daily Cosmic Intuition）”桌面小组件视图，支持 `.systemSmall` 与 `.systemMedium` 双尺寸及双主题自适应。
/// 【设计模式】：WidgetKit 声明式视图（Family-Adaptive Widget View）。
/// 【设计原则】：遵循单一职责原则(SRP)、WCAG 对比度规范与零外部领域耦合原则。
public struct DailyIntuitionWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetFamily) private var widgetFamily

    private let entry: ApsisObservatoryTimelineEntry

    /// 【业务意图】：构建每日费曼直觉小组件渲染视图。
    /// 【边界条件】：所有渲染数据均源自 `entry.snapshot.dailyChallenge`，绝不直接读取文件系统或实时时钟。
    /// 【副作用说明】：无。
    public init(entry: ApsisObservatoryTimelineEntry) {
        self.entry = entry
    }

    /// 根据当前桌面尺寸槽位分发小号或中号直觉卡片，并挂载深度链接跳转路径。
    ///
    /// - 【业务意图】：在用户锁屏解锁后第一眼呈现当日核心天文思考题及费曼类比钩子，点击直达对应费曼工作坊。
    /// - 【边界条件】：安全解析 `deepLinkURLString`，格式异常时回退至 `"apsis://feynman/ORB-01"`。
    /// - 【副作用说明】：无。
    public var body: some View {
        let theme = ApsisWidgetSupport.resolvedTheme(for: colorScheme)
        let challenge = entry.snapshot.dailyChallenge
        let targetURL = ApsisWidgetSupport.safeURL(
            from: challenge.deepLinkURLString,
            fallback: "apsis://feynman/\(challenge.id)"
        )

        Group {
            if widgetFamily == .systemSmall {
                smallLayout(theme: theme, challenge: challenge)
            } else {
                mediumLayout(theme: theme, challenge: challenge)
            }
        }
        .widgetURL(targetURL)
        .containerBackground(for: .widget) {
            ApsisWidgetInstrumentBackground(theme: theme, showOrbitalArc: true)
        }
    }

    private func smallLayout(theme: ApsisTheme, challenge: WidgetDailyChallenge) -> some View {
        VStack(alignment: .leading, spacing: 6.0) {
            HStack(spacing: 5.0) {
                Image(systemName: "sun.and.horizon.fill")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(theme.colors.accentGoldReadable)
                Text(challenge.id)
                    .font(.system(size: 10.0, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.colors.accentGoldReadable)
                Spacer(minLength: 0.0)
            }

            Text(challenge.promptTitle)
                .font(.system(.subheadline, design: .serif).weight(.semibold))
                .foregroundStyle(theme.colors.inkPrimary)
                .lineLimit(3)
                .minimumScaleFactor(0.86)

            Spacer(minLength: 2.0)

            Text(challenge.feynmanHook)
                .font(.system(size: 10.5, weight: .regular, design: .default))
                .foregroundStyle(theme.colors.inkSecondary)
                .lineLimit(2)

            HStack(spacing: 4.0) {
                Text("Predict Intuition")
                    .font(.system(size: 10.0, weight: .semibold, design: .default))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9.0, weight: .bold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func mediumLayout(theme: ApsisTheme, challenge: WidgetDailyChallenge) -> some View {
        VStack(alignment: .leading, spacing: 7.0) {
            HStack(spacing: 6.0) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentGoldReadable)

                Text("DAILY INTUITION · \(challenge.id)")
                    .font(.system(size: 10.0, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.colors.accentGoldReadable)
                    .lineLimit(1)

                Spacer(minLength: 6.0)

                Text(challenge.moduleTitle)
                    .font(.system(size: 10.0, weight: .medium, design: .default))
                    .foregroundStyle(theme.colors.inkMuted)
                    .lineLimit(1)
            }

            Text(challenge.promptTitle)
                .font(.system(.headline, design: .serif).weight(.semibold))
                .foregroundStyle(theme.colors.inkPrimary)
                .lineLimit(2)

            HStack(alignment: .top, spacing: 8.0) {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(theme.colors.accentGold)
                    .frame(width: 2.5)

                Text(challenge.feynmanHook)
                    .font(.system(size: 12.0, weight: .regular, design: .default))
                    .foregroundStyle(theme.colors.inkSecondary)
                    .lineLimit(2)
            }
            .padding(7.0)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                    .fill(theme.colors.surfaceElevated.opacity(theme.isDark ? 0.85 : 0.92))
            }

            HStack {
                Text("Tap to lock prediction & launch live lab")
                    .font(.system(size: 10.5, weight: .medium, design: .default))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .lineLimit(1)

                Spacer(minLength: 4.0)

                Text("\(entry.snapshot.masteredLessonsCount)/\(entry.snapshot.totalLessonsCount)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.colors.semanticEmeraldReadable)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// 【职责说明】：注册“每日直觉挑战（DailyIntuitionWidget）”小组件配置，支持小号与中号桌面展示。
/// 【设计模式】：WidgetKit 配置描述器（Widget Configuration）。
/// 【设计原则】：遵循单一职责原则(SRP)与独立扩展目标隔离编译规范。
public struct DailyIntuitionWidget: Widget {
    /// 唯一 WidgetKit 标识字符串。
    public let kind: String = ApsisWidgetDeepLinkRoute.dailyIntuitionWidgetKind

    /// 【业务意图】：初始化每日费曼直觉小组件。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 声明支持 `.systemSmall` 与 `.systemMedium` 的静态时间线配置。
    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ApsisObservatoryTimelineProvider()) { entry in
            DailyIntuitionWidgetView(entry: entry)
        }
        .configurationDisplayName("Daily Cosmic Intuition")
        .description("Daily Feynman physics hook and instant deep link into your next investigation.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
