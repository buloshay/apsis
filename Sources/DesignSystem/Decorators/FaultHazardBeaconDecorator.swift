import Foundation
import SwiftUI

/// 【职责说明】：定义 Break-It 故障注入与物理异常诊断状态信标的严重程度等级。
/// 【设计模式】：策略级别枚举 (Severity Level Enum)。
/// 【设计原则】：遵循单一职责原则 (SRP)，区分普通物理警示与需要即时修复的注入故障。
public enum FaultBeaconSeverity: String, CaseIterable, Sendable, Hashable, Codable {

    /// 轻微物理偏移或数值预警状态。
    case advisory

    /// 主动故障注入状态（Break-It 诊断挑战中已激活系统故障）。
    case faultActive

    /// 严重发散、逃逸失稳或物理循环错误状态。
    case criticalError

    /// 默认英文无障碍警示文本。
    public var defaultAccessibilitySummary: String {
        switch self {
        case .advisory:
            return "Instrument advisory active"
        case .faultActive:
            return "Injected system fault active"
        case .criticalError:
            return "Critical physical fault active"
        }
    }
}

/// 【职责说明】：在触发 Break-It 故障状态时渲染高对比度珊瑚红脉冲环、斜向工程警示角标及紧凑遥测异常标签。
/// 【设计模式】：装饰器模式 (Decorator Pattern via SwiftUI `ViewModifier`)。
/// 【设计原则】：遵循开闭原则 (OCP) 与无障碍设计规范，保障在暗夜和白昼主题下均满足高辨识度警示且遵守减弱动态效果设定。
public struct FaultHazardBeaconDecorator: ViewModifier {

    @Environment(\.apsisTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let isActive: Bool
    private let severity: FaultBeaconSeverity
    private let cornerRadius: CGFloat?
    private let badgeLabel: String?

    /// 创建故障警示信标装饰器。
    ///
    /// - 【业务意图】：当用户处于“故意弄坏它再修复”模式或模型探测到严重循环推理/数值发散时，立刻给出硬件级故障标示。
    /// - 【边界条件】：`isActive` 为 false 时完全透传原视图，不增加额外占位；`badgeLabel` 为 nil 时仅展示角标与信标环。
    /// - 【副作用说明】：无副作用。
    public init(
        isActive: Bool,
        severity: FaultBeaconSeverity = .faultActive,
        cornerRadius: CGFloat? = nil,
        badgeLabel: String? = nil
    ) {
        self.isActive = isActive
        self.severity = severity
        self.cornerRadius = cornerRadius
        self.badgeLabel = badgeLabel
    }

    /// 根据故障激活状态叠加脉冲边框、斜纹工程警戒角标及可选英文状态徽章。
    ///
    /// - 【业务意图】：让物理故障像真实航电或天文台控制室告警灯般直观，而不是平庸的红色感叹号文本。
    /// - 【边界条件】：当 `accessibilityReduceMotion` 为 true 时停止呼吸闪烁，保留高对比度静态警示环。
    /// - 【副作用说明】：无副作用。
    public func body(content: Content) -> some View {
        let radius = max(cornerRadius ?? theme.layout.radiusCard, 6.0)
        let shouldPulse = isActive && !reduceMotion && severity != .advisory

        Group {
            if shouldPulse {
                content.phaseAnimator([false, true]) { proxy, peak in
                    applyBeaconOverlay(
                        to: proxy,
                        cornerRadius: radius,
                        pulseProgress: peak ? 1.0 : 0.35
                    )
                } animation: { _ in
                    .easeInOut(duration: severity == .criticalError ? 0.95 : 1.35)
                }
            } else {
                applyBeaconOverlay(
                    to: content,
                    cornerRadius: radius,
                    pulseProgress: isActive ? 0.78 : 0.0
                )
            }
        }
    }

    @ViewBuilder
    private func applyBeaconOverlay<Target: View>(
        to target: Target,
        cornerRadius: CGFloat,
        pulseProgress: Double
    ) -> some View {
        let beaconColor = resolvedBeaconColor
        let readableColor = resolvedReadableBeaconColor
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        target
            .overlay {
                if isActive {
                    ZStack(alignment: .topTrailing) {
                        // 外围柔和脉冲警示扩散环
                        shape
                            .strokeBorder(
                                beaconColor.opacity(0.24 + pulseProgress * 0.42),
                                lineWidth: severity == .criticalError ? 2.2 : 1.75
                            )
                            .shadow(
                                color: theme.isDark
                                    ? beaconColor.opacity(0.35 * pulseProgress)
                                    : .clear,
                                radius: 10.0,
                                x: 0.0,
                                y: 0.0
                            )

                        // 右上角精密斜纹告警楔形标记
                        cornerHazardStripe(color: beaconColor, cornerRadius: cornerRadius)

                        if let badgeLabel, !badgeLabel.isEmpty {
                            hazardTagPill(
                                label: badgeLabel,
                                strokeColor: beaconColor,
                                textColor: readableColor
                            )
                            .padding(.top, theme.layout.spacingXS)
                            .padding(.trailing, theme.layout.spacingXS)
                        }
                    }
                    .allowsHitTesting(false)
                }
            }
            .accessibilityHint(isActive ? severity.defaultAccessibilitySummary : "")
    }

    private var resolvedBeaconColor: Color {
        switch severity {
        case .advisory:
            return theme.colors.accentGold
        case .faultActive, .criticalError:
            return theme.colors.semanticCoral
        }
    }

    private var resolvedReadableBeaconColor: Color {
        switch severity {
        case .advisory:
            return theme.colors.accentGoldReadable
        case .faultActive, .criticalError:
            return theme.colors.semanticCoralReadable
        }
    }

    private func cornerHazardStripe(color: Color, cornerRadius: CGFloat) -> some View {
        Canvas(rendersAsynchronously: false) { context, size in
            guard size.width > 48.0, size.height > 36.0 else { return }

            let triangleSpan: CGFloat = 22.0
            let inset: CGFloat = max(min(cornerRadius * 0.35, 6.0), 3.0)
            let rightX = size.width - inset
            let topY = inset

            var hatch = Path()
            let stripeOffsets: [CGFloat] = [5.0, 10.0, 15.0]
            for offset in stripeOffsets {
                hatch.move(to: CGPoint(x: rightX - triangleSpan + offset, y: topY))
                hatch.addLine(to: CGPoint(x: rightX, y: topY + triangleSpan - offset))
            }
            context.stroke(hatch, with: .color(color.opacity(0.68)), lineWidth: 1.35)
        }
    }

    private func hazardTagPill(label: String, strokeColor: Color, textColor: Color) -> some View {
        HStack(spacing: 5.0) {
            Circle()
                .fill(strokeColor)
                .frame(width: 6.0, height: 6.0)

            Text(label.uppercased())
                .apsisTextStyle(.telemetryAxis, color: textColor, clampDynamicType: true)
                .lineLimit(1)
        }
        .padding(.horizontal, 8.0)
        .padding(.vertical, 4.0)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.surfaceOverlay.opacity(0.94))
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(strokeColor.opacity(0.75), lineWidth: theme.layout.hairlineWidth)
        }
    }
}

/// 【职责说明】：为 SwiftUI `View` 提供高辨识度故障信标警示装饰快捷入口。
/// 【设计模式】：流式装饰器入口 (Fluent Decorator Extension)。
/// 【设计原则】：遵循开闭原则 (OCP) 与最小知识原则 (LoD)。
public extension View {

    /// 当物理系统发生故障注入或诊断异常时，为视图叠加脉冲警示环与工程告警角标。
    ///
    /// - 【业务意图】：在 Break-It 实验室及费曼错误诊断卡片中突出展示待排查异常状态。
    /// - 【边界条件】：默认 `badgeLabel` 为 nil；若传入如 `"FAULT"` 则在右上角显示高对比度等宽警示胶囊。
    /// - 【副作用说明】：无副作用。
    func apsisFaultBeacon(
        isActive: Bool,
        severity: FaultBeaconSeverity = .faultActive,
        cornerRadius: CGFloat? = nil,
        badgeLabel: String? = nil
    ) -> some View {
        modifier(
            FaultHazardBeaconDecorator(
                isActive: isActive,
                severity: severity,
                cornerRadius: cornerRadius,
                badgeLabel: badgeLabel
            )
        )
    }
}
