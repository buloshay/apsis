import Foundation
import SwiftUI
import WidgetKit

/// 【职责说明】：渲染“轨道掌握环（Orbital Mastery）”小组件视图，支持桌面小号、中号及锁屏 `.accessoryCircular` 圆形表盘。
/// 【设计模式】：多尺寸/多介质自适应小组件视图（Multi-Family Widget View）。
/// 【设计原则】：遵循单一职责原则(SRP)、双主题对等对比度规范与零冗余逻辑。
public struct OrbitalMasteryWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetFamily) private var widgetFamily

    private let entry: ApsisObservatoryTimelineEntry

    /// 【业务意图】：构建轨道与课程掌握进展环形小组件视图。
    /// 【边界条件】：所有数值直接读取 `entry.snapshot`。
    /// 【副作用说明】：无。
    public init(entry: ApsisObservatoryTimelineEntry) {
        self.entry = entry
    }

    /// 按 WidgetKit 尺寸分发桌面小号环、中号双栏遥测卡或锁屏圆形进度仪。
    ///
    /// - 【业务意图】：让连续学习动力、掌握总量与费曼复述清晰度始终随手可见。
    /// - 【边界条件】：锁屏圆形组件严格遵守单色/着重点渲染语义（`.widgetAccentable()`）。
    /// - 【副作用说明】：无。
    public var body: some View {
        let theme = ApsisWidgetSupport.resolvedTheme(for: colorScheme)
        let snapshot = entry.snapshot

        Group {
            switch widgetFamily {
            case .accessoryCircular:
                accessoryCircularLayout(snapshot: snapshot)
            case .systemMedium:
                mediumLayout(theme: theme, snapshot: snapshot)
            default:
                smallLayout(theme: theme, snapshot: snapshot)
            }
        }
        .widgetURL(ApsisWidgetSupport.safeURL(from: "apsis://atlas"))
        .containerBackground(for: .widget) {
            if widgetFamily == .accessoryCircular {
                Color.clear
            } else {
                ApsisWidgetInstrumentBackground(theme: theme, showOrbitalArc: true)
            }
        }
    }

    private func smallLayout(theme: ApsisTheme, snapshot: ApsisWidgetSnapshot) -> some View {
        let clarityText = String(format: "%.0f%%", snapshot.averageClarityScore)
        return VStack(spacing: 6.0) {
            HStack {
                Text("MASTERY")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.colors.accentGoldReadable)
                Spacer()
                Text("\(snapshot.studyStreakDays)d")
                    .font(.system(size: 10.0, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.colors.accentGoldReadable)
                    .padding(.horizontal, 6.0)
                    .padding(.vertical, 2.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.accentGold.opacity(theme.isDark ? 0.16 : 0.12))
                    }
            }

            ApsisWidgetMasteryRing(
                fraction: snapshot.masteryProgressFraction,
                centerValueText: "\(snapshot.masteredLessonsCount)/\(snapshot.totalLessonsCount)",
                centerCaption: "MASTERED",
                theme: theme,
                diameter: 76.0,
                lineWidth: 6.5,
                ringColor: theme.colors.semanticEmerald
            )

            ApsisWidgetTelemetryRow(
                label: "Clarity",
                value: clarityText,
                accentColor: theme.colors.accentCyan,
                theme: theme
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func mediumLayout(theme: ApsisTheme, snapshot: ApsisWidgetSnapshot) -> some View {
        let pct = Int((snapshot.masteryProgressFraction * 100.0).rounded())
        return HStack(spacing: 14.0) {
            ApsisWidgetMasteryRing(
                fraction: snapshot.masteryProgressFraction,
                centerValueText: "\(pct)%",
                centerCaption: "\(snapshot.masteredLessonsCount)/\(snapshot.totalLessonsCount)",
                theme: theme,
                diameter: 98.0,
                lineWidth: 8.5,
                ringColor: theme.colors.semanticEmerald
            )

            VStack(alignment: .leading, spacing: 6.0) {
                HStack(spacing: 5.0) {
                    Image(systemName: "atom")
                        .font(.system(size: 11.0, weight: .semibold))
                        .foregroundStyle(theme.colors.accentCyanReadable)
                    Text("OBSERVATORY PROGRESS")
                        .font(.system(size: 10.0, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.colors.accentGoldReadable)
                        .lineLimit(1)
                }

                VStack(spacing: 5.0) {
                    ApsisWidgetTelemetryRow(
                        label: "Streak",
                        value: "\(snapshot.studyStreakDays) days",
                        accentColor: theme.colors.accentGold,
                        theme: theme
                    )
                    ApsisWidgetTelemetryRow(
                        label: "Avg Clarity",
                        value: String(format: "%.1f%%", snapshot.averageClarityScore),
                        accentColor: theme.colors.accentCyan,
                        theme: theme
                    )
                    ApsisWidgetTelemetryRow(
                        label: "Calibration",
                        value: "\(snapshot.calibrationAccuracyPercent)%",
                        accentColor: theme.colors.semanticEmerald,
                        theme: theme
                    )
                }
                .padding(8.0)
                .background {
                    RoundedRectangle(cornerRadius: 9.0, style: .continuous)
                        .fill(theme.colors.surfaceElevated.opacity(theme.isDark ? 0.85 : 0.94))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func accessoryCircularLayout(snapshot: ApsisWidgetSnapshot) -> some View {
        Gauge(value: snapshot.masteryProgressFraction, in: 0.0...1.0) {
            Text("APS")
        } currentValueLabel: {
            VStack(spacing: 0.0) {
                Text("\(snapshot.masteredLessonsCount)")
                    .font(.system(size: 15.0, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                Text("/\(snapshot.totalLessonsCount)")
                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
            }
        }
        .gaugeStyle(.accessoryCircular)
        .widgetAccentable()
    }
}

/// 【职责说明】：注册“轨道掌握环（OrbitalMasteryWidget）”桌面与锁屏小组件配置。
/// 【设计模式】：WidgetKit 配置描述器（Widget Configuration）。
/// 【设计原则】：遵循单一职责原则(SRP)与独立扩展目标编译隔离。
public struct OrbitalMasteryWidget: Widget {
    /// 唯一 WidgetKit 标识字符串。
    public let kind: String = ApsisWidgetDeepLinkRoute.orbitalMasteryWidgetKind

    /// 【业务意图】：初始化掌握环小组件配置。
    /// 【边界条件】：支持 `.systemSmall`、`.systemMedium` 与锁屏 `.accessoryCircular`。
    /// 【副作用说明】：无。
    public init() {}

    /// 声明支持桌面双尺寸及锁屏圆形表盘的配置体。
    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ApsisObservatoryTimelineProvider()) { entry in
            OrbitalMasteryWidgetView(entry: entry)
        }
        .configurationDisplayName("Orbital Mastery Ring")
        .description("Monitor mastered physics lessons, study streak days, and mean Feynman clarity.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
    }
}
