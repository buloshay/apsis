import Foundation
import SwiftUI

/// 【职责说明】：渲染 6 模块掌握度星图星座交互画布（Mastery Constellation Canvas），以天文星盘投影连接六大课程模块并随掌握度点亮星辉、卫星课点与关联光丝。
/// 【设计模式】：Canvas 矢量绘图组件 + 选中焦点检验面板（Composite Visualization View）。
/// 【设计原则】：遵循单一职责原则(SRP)、双主题对等对比度规范（Midnight冷光星图 / Ivory档案星历）及无障碍 44pt 触控热区标准。
public struct MasteryConstellationCanvasView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let nodes: [ModuleConstellationNode]
    private let selectedModule: FeynmanModuleKind
    private let onSelectModule: (FeynmanModuleKind) -> Void
    private let onOpenWorkbench: (ObservatorySectionRoute) -> Void

    /// 【业务意图】：构建六大物理模块掌握度星图星座面板。
    /// 【边界条件】：`nodes` 为空时安全绘制空参考天穹网格。
    /// 【副作用说明】：点击星图节点回调 `onSelectModule`，点击工作台跳转回调 `onOpenWorkbench`。
    public init(
        nodes: [ModuleConstellationNode],
        selectedModule: FeynmanModuleKind,
        onSelectModule: @escaping (FeynmanModuleKind) -> Void,
        onOpenWorkbench: @escaping (ObservatorySectionRoute) -> Void
    ) {
        self.nodes = nodes
        self.selectedModule = selectedModule
        self.onSelectModule = onSelectModule
        self.onOpenWorkbench = onOpenWorkbench
    }

    /// 渲染星座头部标题、矢量星盘画布与当前选中模块遥测聚焦条。
    ///
    /// - 【业务意图】：同时满足 Sky Guide 式夜空星座观测感与 Brilliant 式学习路径可视化清晰度。
    /// - 【边界条件】：在 393pt 窄屏上采用 `ViewThatFits` 防止右侧遥测角标溢出；所有星图节点叠加不少于 44x44pt 透明按钮确保无障碍可用。
    /// - 【副作用说明】：无。
    public var body: some View {
        let activeNode = nodes.first(where: { $0.module == selectedModule }) ?? nodes.first
        let isCompact = (horizontalSizeClass == .compact)

        VStack(alignment: .leading, spacing: isCompact ? theme.layout.spacingXS : theme.layout.spacingSM) {
            headerStrip(activeNode: activeNode)

            GeometryReader { geometry in
                ZStack {
                    constellationCanvas(size: geometry.size)
                        .allowsHitTesting(false)

                    ForEach(nodes) { node in
                        nodeInteractiveButton(for: node, in: geometry.size)
                    }
                }
            }
            .frame(height: 244.0)
            .clipShape(RoundedRectangle(cornerRadius: theme.layout.radiusControl + 2.0, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl + 2.0, style: .continuous)
                    .strokeBorder(theme.colors.borderHairline.opacity(0.85), lineWidth: theme.layout.hairlineWidth)
            }

            if let activeNode {
                selectedModuleFocusFooter(node: activeNode)
            }
        }
        .padding(isCompact ? theme.layout.spacingSM : theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func headerStrip(activeNode: ModuleConstellationNode?) -> some View {
        let totalMastered = nodes.reduce(0) { $0 + $1.masteredLessons }
        let totalLessons = max(1, nodes.reduce(0) { $0 + $1.totalLessons })

        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: theme.layout.spacingSM) {
                titleCluster
                Spacer(minLength: theme.layout.spacingXS)
                constellationLitBadge(totalMastered: totalMastered, totalLessons: totalLessons)
            }

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                titleCluster
                constellationLitBadge(totalMastered: totalMastered, totalLessons: totalLessons)
            }
        }
    }

    private func constellationLitBadge(totalMastered: Int, totalLessons: Int) -> some View {
        let toneColor = totalMastered > 0 ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable
        let borderColor = totalMastered > 0 ? theme.colors.semanticEmerald : theme.colors.accentGold

        return HStack(alignment: .firstTextBaseline, spacing: 4.0) {
            Image(systemName: "sparkles")
                .font(.system(size: 11.0, weight: .semibold))
                .foregroundStyle(toneColor)

            Text("\(totalMastered)/\(totalLessons)")
                .apsisTextStyle(.telemetryValue, color: toneColor, clampDynamicType: true)
                .fixedSize(horizontal: true, vertical: false)

            Text("lit")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 6.0)
        .background {
            Capsule(style: .continuous)
                .fill(theme.colors.surfaceOverlay.opacity(theme.isDark ? 0.90 : 0.95))
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(borderColor.opacity(0.45), lineWidth: theme.layout.hairlineWidth)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Constellation")
        .accessibilityValue("\(totalMastered)/\(totalLessons) lit")
    }

    private var titleCluster: some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("OBSERVATORY CONSTELLATION")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
            Text("Six-Module Mastery Star Map")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
        }
    }

    private func constellationCanvas(size: CGSize) -> some View {
        Canvas(rendersAsynchronously: false) { context, canvasSize in
            guard canvasSize.width > 12.0, canvasSize.height > 12.0 else { return }

            drawBackgroundCelestialField(in: &context, size: canvasSize)
            drawEclipticSweepCurve(in: &context, size: canvasSize)
            drawConstellationFilaments(in: &context, size: canvasSize)

            for node in nodes {
                drawModuleStarNode(node, in: &context, size: canvasSize)
            }
        }
        .background(
            theme.isDark
                ? theme.colors.canvasVoid
                : theme.colors.surfacePrimary.opacity(0.65)
        )
    }

    private func nodeInteractiveButton(for node: ModuleConstellationNode, in size: CGSize) -> some View {
        let center = point(for: node, in: size)
        let isSelected = node.module == selectedModule
        return Button {
            if reduceMotion {
                onSelectModule(node.module)
            } else {
                withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
                    onSelectModule(node.module)
                }
            }
        } label: {
            Color.clear
                .frame(width: 48.0, height: 48.0)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .position(center)
        .accessibilityLabel("Module \(node.module.moduleOrder): \(node.module.title)")
        .accessibilityValue("\(node.masteredLessons) of \(node.totalLessons) lessons mastered")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("apsis.atlas.constellationNode.\(node.module.rawValue)")
    }

    private func selectedModuleFocusFooter(node: ModuleConstellationNode) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: theme.layout.spacingSM) {
                selectedModuleMetaColumn(node: node)
                Spacer(minLength: theme.layout.spacingXS)
                openWorkbenchButton(for: node.module)
            }

            VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
                selectedModuleMetaColumn(node: node)
                openWorkbenchButton(for: node.module)
            }
        }
        .padding(theme.layout.spacingSM)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(theme.colors.surfacePrimary)
        }
        .overlay {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
        }
    }

    private func selectedModuleMetaColumn(node: ModuleConstellationNode) -> some View {
        VStack(alignment: .leading, spacing: 3.0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6.0) {
                    Text("MODULE 0\(node.module.moduleOrder)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .fixedSize(horizontal: true, vertical: false)
                    Text("·")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    moduleMasteryStatsRow(node: node)
                }

                VStack(alignment: .leading, spacing: 2.0) {
                    Text("MODULE 0\(node.module.moduleOrder)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    moduleMasteryStatsRow(node: node)
                }
            }

            Text(node.module.title)
                .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                .lineLimit(1)

            Text(node.module.subtitle)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func moduleMasteryStatsRow(node: ModuleConstellationNode) -> some View {
        HStack(spacing: 6.0) {
            Text("\(node.masteredLessons)/\(node.totalLessons) Mastered")
                .apsisTextStyle(.badgeCounter, color: node.masteredLessons > 0 ? theme.colors.semanticEmeraldReadable : theme.colors.inkSecondary, clampDynamicType: true)
                .fixedSize(horizontal: true, vertical: false)
            if node.averageClarityScore > 0.0 {
                Text("·")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                Text(String(format: "%.0f%% Clarity", node.averageClarityScore))
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private func openWorkbenchButton(for module: FeynmanModuleKind) -> some View {
        let route = module.workbenchRoute
        return Button {
            onOpenWorkbench(route)
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: route.systemSymbolName)
                    .font(.system(size: 13.0, weight: .semibold))
                Text("Open \(route.displayTitle)")
                    .font(.system(.caption, design: .default, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(theme.colors.onAccentInk)
            .padding(.horizontal, 12.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.atlas.constellationOpenWorkbench")
    }

    // MARK: - 矢量 Canvas 星座绘图原语

    private func drawBackgroundCelestialField(in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.52)
        let reticleColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.45 : 0.72)

        for ringIdx in 1...3 {
            let radius = min(size.width, size.height) * (0.24 * CGFloat(ringIdx))
            let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2.0, height: radius * 2.0)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(reticleColor),
                style: StrokeStyle(lineWidth: 0.7, dash: ringIdx == 3 ? [] : [3.0, 4.0])
            )
        }

        // 赤经参考十字轴与边沿度分刻度
        var cross = Path()
        cross.move(to: CGPoint(x: 0.0, y: center.y))
        cross.addLine(to: CGPoint(x: size.width, y: center.y))
        cross.move(to: CGPoint(x: center.x, y: 0.0))
        cross.addLine(to: CGPoint(x: center.x, y: size.height))
        context.stroke(cross, with: .color(reticleColor.opacity(0.65)), lineWidth: 0.65)

        // 确定性 SplitMix64 背景星野点阵
        var generator = SplitMix64Generator(seed: 0x4150_5349_5343_4F4E)
        for idx in 0..<58 {
            let ux = CGFloat(generator.nextUnitDouble())
            let uy = CGFloat(generator.nextUnitDouble())
            let umag = CGFloat(generator.nextUnitDouble())
            let pt = CGPoint(x: ux * size.width, y: uy * size.height)
            let r = 0.5 + pow(umag, 2.0) * 1.15
            let alpha = theme.isDark ? (0.18 + Double(umag) * 0.42) : (0.14 + Double(umag) * 0.18)
            let starTint = (idx % 3 == 0) ? theme.colors.starWarm : theme.colors.starBlueWhite
            let color = theme.isDark ? starTint.opacity(alpha) : theme.colors.inkMuted.opacity(alpha)
            context.fill(
                Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2.0, height: r * 2.0)),
                with: .color(color)
            )
        }
    }

    private func drawEclipticSweepCurve(in context: inout GraphicsContext, size: CGSize) {
        var ecliptic = Path()
        let steps = 48
        for step in 0...steps {
            let t = Double(step) / Double(steps)
            let x = t * size.width
            let y = size.height * (0.50 - 0.20 * sin(t * .pi * 1.85))
            let pt = CGPoint(x: x, y: y)
            if step == 0 {
                ecliptic.move(to: pt)
            } else {
                ecliptic.addLine(to: pt)
            }
        }
        context.stroke(
            ecliptic,
            with: .color(theme.colors.accentGold.opacity(theme.isDark ? 0.24 : 0.30)),
            style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 5.0])
        )
    }

    private func drawConstellationFilaments(in context: inout GraphicsContext, size: CGSize) {
        let nodeByModule = Dictionary(uniqueKeysWithValues: nodes.map { ($0.module, $0) })
        let edges: [(FeynmanModuleKind, FeynmanModuleKind, Bool)] = [
            (.keplerianOrbits, .spaceflightManeuvers, true),
            (.spaceflightManeuvers, .moonTidesEclipses, true),
            (.keplerianOrbits, .seasonsGeometry, true),
            (.seasonsGeometry, .moonTidesEclipses, true),
            (.seasonsGeometry, .apparentSky, true),
            (.moonTidesEclipses, .telescopesOptics, true),
            (.apparentSky, .telescopesOptics, false)
        ]

        for (fromMod, toMod, isPrimary) in edges {
            guard let n1 = nodeByModule[fromMod], let n2 = nodeByModule[toMod] else { continue }
            let p1 = point(for: n1, in: size)
            let p2 = point(for: n2, in: size)
            let energy = (n1.engagementFraction + n2.engagementFraction) * 0.5
            let isLit = energy > 0.08

            var line = Path()
            line.move(to: p1)
            line.addLine(to: p2)

            if isLit {
                let filamentColor = (n1.masteredFraction >= 1.0 && n2.masteredFraction >= 1.0)
                    ? theme.colors.semanticEmerald
                    : theme.colors.accentCyan
                context.stroke(
                    line,
                    with: .color(filamentColor.opacity(0.35 + energy * 0.55)),
                    style: StrokeStyle(lineWidth: isPrimary ? 1.9 : 1.3, lineCap: .round)
                )
            } else {
                context.stroke(
                    line,
                    with: .color(theme.colors.gridReticle.opacity(isPrimary ? 0.85 : 0.55)),
                    style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0])
                )
            }
        }
    }

    private func drawModuleStarNode(
        _ node: ModuleConstellationNode,
        in context: inout GraphicsContext,
        size: CGSize
    ) {
        let center = point(for: node, in: size)
        let isSelected = node.module == selectedModule
        let masteredFrac = node.masteredFraction
        let activeFrac = node.engagementFraction
        let outerRingRadius: CGFloat = isSelected ? 21.0 : 17.5

        // 光晕层：随掌握度增强的放射状恒星晕
        let haloRadius = outerRingRadius * (1.45 + CGFloat(masteredFrac) * 0.55)
        let haloColor: Color
        if masteredFrac >= 0.99 {
            haloColor = theme.colors.semanticEmerald
        } else if activeFrac > 0.02 || isSelected {
            haloColor = theme.colors.accentGold
        } else {
            haloColor = theme.colors.accentCyan
        }

        if theme.isDark || isSelected || activeFrac > 0.05 {
            let haloAlpha = (theme.isDark ? 0.18 : 0.12) + masteredFrac * 0.24 + (isSelected ? 0.12 : 0.0)
            let haloGradient = Gradient(colors: [haloColor.opacity(haloAlpha), Color.clear])
            context.fill(
                Path(ellipseIn: CGRect(
                    x: center.x - haloRadius,
                    y: center.y - haloRadius,
                    width: haloRadius * 2.0,
                    height: haloRadius * 2.0
                )),
                with: .radialGradient(haloGradient, center: center, startRadius: 2.0, endRadius: haloRadius)
            )
        }

        // 外环进度圆弧与底座轨
        let ringRect = CGRect(
            x: center.x - outerRingRadius,
            y: center.y - outerRingRadius,
            width: outerRingRadius * 2.0,
            height: outerRingRadius * 2.0
        )
        context.stroke(
            Path(ellipseIn: ringRect),
            with: .color(theme.colors.gridReticle.opacity(isSelected ? 0.9 : 0.65)),
            lineWidth: isSelected ? 1.5 : 1.0
        )

        if masteredFrac > 0.01 {
            var arc = Path()
            arc.addArc(
                center: center,
                radius: outerRingRadius,
                startAngle: .degrees(-90.0),
                endAngle: .degrees(-90.0 + 360.0 * masteredFrac),
                clockwise: false
            )
            context.stroke(
                arc,
                with: .color(masteredFrac >= 0.99 ? theme.colors.semanticEmerald : theme.colors.accentGold),
                style: StrokeStyle(lineWidth: 2.4, lineCap: .round)
            )
        }

        // 围绕模块主星的 6 颗课程卫星微点
        for (idx, sat) in node.satelliteStates.enumerated() {
            let angleRad = (-90.0 + Double(idx) * 60.0) * (.pi / 180.0)
            let satDist = outerRingRadius + 5.5
            let satCenter = CGPoint(
                x: center.x + CGFloat(cos(angleRad)) * satDist,
                y: center.y + CGFloat(sin(angleRad)) * satDist
            )
            let dotR: CGFloat = sat.isMastered ? 2.4 : (sat.isActive ? 2.0 : 1.4)
            let dotColor: Color = sat.isMastered
                ? theme.colors.semanticEmerald
                : (sat.isActive ? theme.colors.accentCyan : theme.colors.inkMuted.opacity(0.65))
            context.fill(
                Path(ellipseIn: CGRect(x: satCenter.x - dotR, y: satCenter.y - dotR, width: dotR * 2.0, height: dotR * 2.0)),
                with: .color(dotColor)
            )
        }

        // 四芒星尖刺与恒星内核
        let spikeLen: CGFloat = 7.5 + CGFloat(masteredFrac) * 6.5 + (isSelected ? 2.0 : 0.0)
        var spikes = Path()
        spikes.move(to: CGPoint(x: center.x - spikeLen, y: center.y))
        spikes.addLine(to: CGPoint(x: center.x + spikeLen, y: center.y))
        spikes.move(to: CGPoint(x: center.x, y: center.y - spikeLen))
        spikes.addLine(to: CGPoint(x: center.x, y: center.y + spikeLen))
        context.stroke(
            spikes,
            with: .color(haloColor.opacity(0.72)),
            lineWidth: 1.0
        )

        let coreR: CGFloat = isSelected ? 5.2 : 4.2
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2.0, height: coreR * 2.0)),
            with: .color(masteredFrac >= 0.99 ? theme.colors.semanticEmerald : (activeFrac > 0.01 ? theme.colors.accentGold : theme.colors.inkPrimary))
        )

        // 选中模块对准方框准星角标
        if isSelected {
            let boxR: CGFloat = outerRingRadius + 9.5
            let arm: CGFloat = 5.0
            var reticle = Path()
            let corners: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (-1, -1, 1, 1), (1, -1, -1, 1), (-1, 1, 1, -1), (1, 1, -1, -1)
            ]
            for (cx, cy, dx, dy) in corners {
                let px = center.x + cx * boxR
                let py = center.y + cy * boxR
                reticle.move(to: CGPoint(x: px + dx * arm, y: py))
                reticle.addLine(to: CGPoint(x: px, y: py))
                reticle.addLine(to: CGPoint(x: px, y: py + dy * arm))
            }
            context.stroke(reticle, with: .color(theme.colors.accentCyan), lineWidth: 1.3)
        }

        // 模块序号短标签
        let labelAngleRad = node.labelPlacementAngleDeg * (.pi / 180.0)
        let labelOffsetDist: CGFloat = outerRingRadius + 20.0
        let labelPoint = CGPoint(
            x: min(max(center.x + CGFloat(cos(labelAngleRad)) * labelOffsetDist, 36.0), size.width - 36.0),
            y: min(max(center.y + CGFloat(sin(labelAngleRad)) * labelOffsetDist, 14.0), size.height - 14.0)
        )
        let shortCode = "M\(node.module.moduleOrder) · \(node.masteredLessons)/\(node.totalLessons)"
        let resolvedLabel = Text(shortCode)
            .font(.system(size: 10.5, weight: isSelected ? .bold : .semibold, design: .monospaced))
            .foregroundStyle(isSelected ? theme.colors.accentGoldReadable : theme.colors.inkSecondary)
        context.draw(resolvedLabel, at: labelPoint, anchor: .center)
    }

    private func point(for node: ModuleConstellationNode, in size: CGSize) -> CGPoint {
        let padX: CGFloat = 28.0
        let padY: CGFloat = 26.0
        let usableW = max(10.0, size.width - padX * 2.0)
        let usableH = max(10.0, size.height - padY * 2.0)
        return CGPoint(
            x: padX + CGFloat(node.normalizedX) * usableW,
            y: padY + CGFloat(node.normalizedY) * usableH
        )
    }
}
