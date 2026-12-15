import Foundation
import SwiftUI
import WidgetKit

/// 【职责说明】：渲染“下次费曼主动回忆（Next Teach-Back & FSRS Queue）”小组件视图，支持 `.systemMedium` 与 `.systemLarge` 及双主题自适应。
/// 【设计模式】：多尺寸自适应复习仪表小组件视图（Adaptive Recall Widget View）。
/// 【设计原则】：遵循单一职责原则(SRP)、WCAG 对比度规范与零 `View.body` 实时 `Date()` 调用规范。
public struct NextTeachBackWidgetView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetFamily) private var widgetFamily

    private let entry: ApsisObservatoryTimelineEntry

    /// 【业务意图】：构建 FSRS 待复习队列与校准准确度小组件视图。
    /// 【边界条件】：所有相对时间均以 `entry.date` 为参照点，保证渲染 100% 确定性。
    /// 【副作用说明】：无。
    public init(entry: ApsisObservatoryTimelineEntry) {
        self.entry = entry
    }

    /// 按 WidgetKit 尺寸分发中号或大号 FSRS 复习提醒与校准看板。
    ///
    /// - 【业务意图】：将待复习卡片压力、下一门巩固课及直觉校准度集中展现在主屏幕，点击直达主动回忆台。
    /// - 【边界条件】：支持主组件跳转到 `apsis://recall`，大号组件底部提供直达今日挑战 `apsis://feynman/...` 的独立链接。
    /// - 【副作用说明】：无。
    public var body: some View {
        let theme = ApsisWidgetSupport.resolvedTheme(for: colorScheme)
        let snapshot = entry.snapshot
        let dueStatus = ApsisWidgetSupport.formattedDueStatus(
            dueCount: snapshot.dueRecallCount,
            nextReviewDueAt: snapshot.nextReviewDueAt,
            referenceDate: entry.date
        )

        Group {
            if widgetFamily == .systemLarge {
                largeLayout(theme: theme, snapshot: snapshot, dueStatus: dueStatus)
            } else {
                mediumLayout(theme: theme, snapshot: snapshot, dueStatus: dueStatus)
            }
        }
        .widgetURL(ApsisWidgetSupport.safeURL(from: "apsis://recall"))
        .containerBackground(for: .widget) {
            ApsisWidgetInstrumentBackground(theme: theme, showOrbitalArc: true)
        }
    }

    private func mediumLayout(
        theme: ApsisTheme,
        snapshot: ApsisWidgetSnapshot,
        dueStatus: String
    ) -> some View {
        HStack(spacing: 12.0) {
            VStack(alignment: .leading, spacing: 6.0) {
                Text("FSRS QUEUE")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.colors.accentGoldReadable)

                Text("\(snapshot.dueRecallCount)")
                    .font(.system(size: 36.0, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(snapshot.dueRecallCount > 0 ? theme.colors.accentGoldReadable : theme.colors.semanticEmeraldReadable)

                Text("DUE PROMPTS")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(theme.colors.inkSecondary)

                Spacer(minLength: 2.0)

                Text("Cal: \(snapshot.calibrationAccuracyPercent)%")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .padding(.horizontal, 7.0)
                    .padding(.vertical, 3.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.accentCyan.opacity(theme.isDark ? 0.14 : 0.10))
                    }
            }
            .frame(width: 96.0, alignment: .leading)

            VStack(alignment: .leading, spacing: 7.0) {
                nextReviewFocusDetails(
                    heading: "NEXT REVIEW FOCUS",
                    lessonTitle: snapshot.nextReviewLessonTitle,
                    dueStatus: dueStatus,
                    theme: theme
                )

                Spacer(minLength: 2.0)

                calibrationProgressBar(
                    accuracyPercent: snapshot.calibrationAccuracyPercent,
                    theme: theme
                )
            }
            .padding(10.0)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: 12.0, style: .continuous)
                    .fill(theme.colors.surfaceElevated.opacity(theme.isDark ? 0.85 : 0.94))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func largeLayout(
        theme: ApsisTheme,
        snapshot: ApsisWidgetSnapshot,
        dueStatus: String
    ) -> some View {
        let challenge = snapshot.dailyChallenge
        return VStack(alignment: .leading, spacing: 11.0) {
            // 顶部标题与到期数量角标
            HStack {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("SPACED RECALL & CALIBRATION")
                        .font(.system(size: 10.0, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.colors.accentGoldReadable)
                    Text("Next Teach-Back Readiness")
                        .font(.system(.headline, design: .serif).weight(.semibold))
                        .foregroundStyle(theme.colors.inkPrimary)
                }

                Spacer(minLength: 6.0)

                Text(snapshot.dueRecallCount > 0 ? "\(snapshot.dueRecallCount) DUE" : "CLEAR")
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.colors.onAccentInk)
                    .padding(.horizontal, 10.0)
                    .padding(.vertical, 5.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(snapshot.dueRecallCount > 0 ? theme.colors.accentGold : theme.colors.semanticEmerald)
                    }
            }

            // 中部核心指标双列盒：校准环 + 下次复习课程
            HStack(spacing: 12.0) {
                ApsisWidgetMasteryRing(
                    fraction: Double(snapshot.calibrationAccuracyPercent) / 100.0,
                    centerValueText: "\(snapshot.calibrationAccuracyPercent)%",
                    centerCaption: "CALIBRATED",
                    theme: theme,
                    diameter: 88.0,
                    lineWidth: 7.5,
                    ringColor: theme.colors.accentCyan
                )

                VStack(alignment: .leading, spacing: 6.0) {
                    nextReviewFocusDetails(
                        heading: "UPCOMING FOCUS",
                        lessonTitle: snapshot.nextReviewLessonTitle,
                        dueStatus: dueStatus,
                        theme: theme
                    )

                    ApsisWidgetTelemetryRow(
                        label: "Mean Clarity",
                        value: String(format: "%.1f%%", snapshot.averageClarityScore),
                        accentColor: theme.colors.semanticEmerald,
                        theme: theme
                    )
                }
                .padding(10.0)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    RoundedRectangle(cornerRadius: 11.0, style: .continuous)
                        .fill(theme.colors.surfaceElevated.opacity(theme.isDark ? 0.85 : 0.94))
                }
            }

            // 全宽掌握度与校准统计行
            HStack(spacing: 12.0) {
                ApsisWidgetTelemetryRow(
                    label: "Mastered",
                    value: "\(snapshot.masteredLessonsCount)/\(snapshot.totalLessonsCount)",
                    accentColor: theme.colors.semanticEmerald,
                    theme: theme
                )
                ApsisWidgetTelemetryRow(
                    label: "Streak",
                    value: "\(snapshot.studyStreakDays)d",
                    accentColor: theme.colors.accentGold,
                    theme: theme
                )
            }
            .padding(.horizontal, 10.0)
            .padding(.vertical, 8.0)
            .background {
                RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                    .fill(theme.colors.surfacePrimary)
            }

            // 底部每日直觉快捷链接卡片
            if let lessonURL = ApsisWidgetSupport.safeURL(
                from: challenge.deepLinkURLString,
                fallback: "apsis://feynman/\(challenge.id)"
            ) {
                Link(destination: lessonURL) {
                    VStack(alignment: .leading, spacing: 4.0) {
                        HStack {
                            Text("DAILY HOOK · \(challenge.id)")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.colors.accentGoldReadable)
                            Spacer()
                            Image(systemName: "arrow.up.right.circle.fill")
                                .font(.system(size: 13.0))
                                .foregroundStyle(theme.colors.accentCyanReadable)
                        }
                        Text(challenge.promptTitle)
                            .font(.system(.caption, design: .serif).weight(.semibold))
                            .foregroundStyle(theme.colors.inkPrimary)
                            .lineLimit(1)
                        Text(challenge.feynmanHook)
                            .font(.system(size: 10.5, weight: .regular, design: .default))
                            .foregroundStyle(theme.colors.inkSecondary)
                            .lineLimit(2)
                    }
                    .padding(10.0)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: 11.0, style: .continuous)
                            .fill(theme.colors.surfaceElevated.opacity(theme.isDark ? 0.88 : 0.96))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func nextReviewFocusDetails(
        heading: String,
        lessonTitle: String,
        dueStatus: String,
        theme: ApsisTheme
    ) -> some View {
        VStack(alignment: .leading, spacing: 5.0) {
            Text(heading)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(theme.colors.accentCyanReadable)

            Text(lessonTitle)
                .font(.system(.subheadline, design: .serif).weight(.semibold))
                .foregroundStyle(theme.colors.inkPrimary)
                .lineLimit(2)

            Text(dueStatus)
                .font(.system(size: 11.0, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.colors.inkSecondary)
                .lineLimit(1)
        }
    }

    private func calibrationProgressBar(accuracyPercent: Int, theme: ApsisTheme) -> some View {
        let fraction = min(1.0, max(0.0, Double(accuracyPercent) / 100.0))
        return VStack(alignment: .leading, spacing: 3.0) {
            HStack {
                Text("CALIBRATION")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.colors.inkMuted)
                Spacer()
                Text("\(accuracyPercent)%")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(theme.colors.semanticEmeraldReadable)
            }
            GeometryReader { geo in
                let w = max(10.0, geo.size.width)
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(theme.colors.gridReticle.opacity(0.6))
                        .frame(height: 5.0)
                    Capsule(style: .continuous)
                        .fill(theme.colors.semanticEmerald)
                        .frame(width: max(5.0, w * CGFloat(fraction)), height: 5.0)
                }
            }
            .frame(height: 5.0)
        }
    }
}

/// 【职责说明】：注册“下次费曼回忆（NextTeachBackWidget）”桌面中号与大号小组件配置。
/// 【设计模式】：WidgetKit 配置描述器（Widget Configuration）。
/// 【设计原则】：遵循单一职责原则(SRP)与独立扩展目标隔离编译规范。
public struct NextTeachBackWidget: Widget {
    /// 唯一 WidgetKit 标识字符串。
    public let kind: String = ApsisWidgetDeepLinkRoute.nextTeachBackWidgetKind

    /// 【业务意图】：初始化 FSRS 队列与校准准确度小组件配置。
    /// 【边界条件】：支持 `.systemMedium` 与 `.systemLarge`。
    /// 【副作用说明】：无。
    public init() {}

    /// 声明支持 `.systemMedium` 与 `.systemLarge` 的静态时间线配置。
    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ApsisObservatoryTimelineProvider()) { entry in
            NextTeachBackWidgetView(entry: entry)
        }
        .configurationDisplayName("Next Teach-Back & Recall")
        .description("Track due FSRS cards, next scheduled physics lesson, and intuition calibration accuracy.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
