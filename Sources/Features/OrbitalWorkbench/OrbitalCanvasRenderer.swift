import CoreGraphics
import Foundation
import SwiftUI

/// 【职责说明】：封装轨道画布全套高帧率 `GraphicsContext` 矢量绘制算法，包含等势线、等面积扇区、分段发光轨迹、天体球体、矢量箭头与拱点卡尺。
/// 【设计模式】：无状态矢量渲染策略库（Stateless Graphics Renderer）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与双主题对比度对等规范，使 `OrbitalCanvasView` 专注手势交互与悬浮胶囊排版。
public enum OrbitalCanvasRenderer {
    /// 【职责说明】：聚合单帧渲染所需全部只读快照，避免绘图函数参数列表膨胀。
    /// 【设计模式】：渲染参数聚合值对象（Render Parameter Object）。
    /// 【设计原则】：遵循单一职责原则(SRP)与并发只读安全规范。
    public struct RenderPayload: Sendable {
        /// 当前完整仿真成果。
        public let result: OrbitalSimulationResult
        /// 初始参考圆锥曲线点列。
        public let referenceConicPoints: [OrbitalConicPoint]
        /// 当前时间游标位置对应的轨迹采样点。
        public let activeSample: OrbitalTrajectorySample?
        /// 游标时刻的速度正交分解详情。
        public let velocityDecomposition: OrbitalVelocityDecomposition?
        /// 当前选中的变轨节点索引。
        public let selectedBurnNodeIndex: Int
        /// 是否显示速度/引力/推力矢量箭头。
        public let showVectors: Bool
        /// 是否显示近拱点/远拱点卡尺。
        public let showApsisCalipers: Bool
        /// 是否显示开普勒等面积对比扇区。
        public let showEqualAreaWedges: Bool
        /// 是否显示 CR3BP 拉格朗日等势线。
        public let showLagrangeOverlay: Bool
        /// 缓存的拉格朗日等势线叠加数据。
        public let lagrangeOverlay: OrbitalLagrangeOverlayModel?
        /// 故障注入模式下的健康参考对比轨迹。
        public let faultNominalSamples: [OrbitalTrajectorySample]
        /// 故障注入模式下的错误轨迹。
        public let faultCorruptedSamples: [OrbitalTrajectorySample]
        /// 当前激活的主题令牌快照。
        public let theme: ApsisTheme

        /// 【业务意图】：构建单帧轨道画布渲染上下文数据包。
        /// 【边界条件】：全部成员严格满足 `Sendable`。
        /// 【副作用说明】：无。
        public init(
            result: OrbitalSimulationResult,
            referenceConicPoints: [OrbitalConicPoint],
            activeSample: OrbitalTrajectorySample?,
            velocityDecomposition: OrbitalVelocityDecomposition?,
            selectedBurnNodeIndex: Int,
            showVectors: Bool,
            showApsisCalipers: Bool,
            showEqualAreaWedges: Bool,
            showLagrangeOverlay: Bool,
            lagrangeOverlay: OrbitalLagrangeOverlayModel?,
            faultNominalSamples: [OrbitalTrajectorySample],
            faultCorruptedSamples: [OrbitalTrajectorySample],
            theme: ApsisTheme
        ) {
            self.result = result
            self.referenceConicPoints = referenceConicPoints
            self.activeSample = activeSample
            self.velocityDecomposition = velocityDecomposition
            self.selectedBurnNodeIndex = selectedBurnNodeIndex
            self.showVectors = showVectors
            self.showApsisCalipers = showApsisCalipers
            self.showEqualAreaWedges = showEqualAreaWedges
            self.showLagrangeOverlay = showLagrangeOverlay
            self.lagrangeOverlay = lagrangeOverlay
            self.faultNominalSamples = faultNominalSamples
            self.faultCorruptedSamples = faultCorruptedSamples
            self.theme = theme
        }
    }

    // MARK: - Master Draw Entry

    /// 【业务意图】：在给定 `GraphicsContext` 上按物理层次顺序渲染完整轨道实验室图景（距离同心圆 -> 拉格朗日等势线 -> 等面积扇区 -> 轨迹弧段 -> 中心天体 -> 节点与航天器矢量）。
    /// 【边界条件】：视口尺寸过小时自动跳过，所有投影点经有限性与溢出钳制保护。
    /// 【副作用说明】：向 `GraphicsContext` 写入矢量图元。
    public static func renderScene(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        guard viewport.canvasSize.width > 24.0, viewport.canvasSize.height > 24.0 else { return }

        drawOrbitalReferenceRings(in: &context, viewport: viewport, payload: payload)

        if payload.showLagrangeOverlay, let lagrange = payload.lagrangeOverlay {
            drawLagrangePotentialContours(in: &context, viewport: viewport, lagrange: lagrange, payload: payload)
        }

        if payload.showEqualAreaWedges {
            drawEqualAreaWedges(in: &context, viewport: viewport, payload: payload)
        }

        drawReferenceConicPath(in: &context, viewport: viewport, payload: payload)

        if !payload.faultCorruptedSamples.isEmpty {
            drawFaultComparisonTracks(in: &context, viewport: viewport, payload: payload)
        }

        drawSegmentedBurnTrajectories(in: &context, viewport: viewport, payload: payload)

        if payload.result.finalElements.isHyperbolic {
            drawHyperbolicAsymptotes(in: &context, viewport: viewport, payload: payload)
        }

        if payload.showApsisCalipers {
            drawApsisLineAndMarkers(in: &context, viewport: viewport, payload: payload)
        }

        drawCentralBody(in: &context, viewport: viewport, payload: payload)
        drawManeuverBurnNodes(in: &context, viewport: viewport, payload: payload)

        if let sample = payload.activeSample {
            drawSpacecraftAndVectors(in: &context, viewport: viewport, sample: sample, payload: payload)
        }
    }

    // MARK: - Reference Distance Rings & Polar Axes

    private static func drawOrbitalReferenceRings(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        let origin = viewport.screenOrigin
        let theme = payload.theme
        let bodyR = payload.result.centralBody.equatorialRadiusMeters
        let bodyRadiusPt = CGFloat(bodyR * viewport.pointsPerMeter)
        let ringColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.55 : 0.72)

        // 绘制围绕中心天体的标尺同心环（2R, 4R, 8R, 16R 等几何等比环，若放大倍高则改为卡尺倍距）
        let multipliers: [Double] = [2.0, 4.0, 6.62, 10.0, 16.0, 26.0]
        for mult in multipliers {
            let rPt = bodyRadiusPt * CGFloat(mult)
            guard rPt > 14.0 && rPt < max(viewport.canvasSize.width, viewport.canvasSize.height) * 2.2 else {
                continue
            }
            let rect = CGRect(x: origin.x - rPt, y: origin.y - rPt, width: rPt * 2.0, height: rPt * 2.0)
            let isGeoBelt = abs(mult - 6.62) < 0.05 && payload.result.centralBody.id == "earth"
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(isGeoBelt ? theme.colors.accentGold.opacity(theme.isDark ? 0.25 : 0.28) : ringColor),
                style: StrokeStyle(
                    lineWidth: isGeoBelt ? 1.0 : 0.7,
                    dash: isGeoBelt ? [5.0, 5.0] : [2.5, 5.0]
                )
            )
        }

        // 穿过质心的惯性坐标轴细参考线
        let axisSpan = max(viewport.canvasSize.width, viewport.canvasSize.height) * 1.4
        var cross = Path()
        cross.move(to: CGPoint(x: origin.x - axisSpan, y: origin.y))
        cross.addLine(to: CGPoint(x: origin.x + axisSpan, y: origin.y))
        cross.move(to: CGPoint(x: origin.x, y: origin.y - axisSpan))
        cross.addLine(to: CGPoint(x: origin.x, y: origin.y + axisSpan))
        context.stroke(
            cross,
            with: .color(ringColor.opacity(0.45)),
            style: StrokeStyle(lineWidth: 0.65, dash: [4.0, 6.0])
        )
    }

    // MARK: - CR3BP Lagrange L1..L5 Potential Contours & Equilibrium Points

    private static func drawLagrangePotentialContours(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        lagrange: OrbitalLagrangeOverlayModel,
        payload: RenderPayload
    ) {
        let theme = payload.theme
        let bodyR = payload.result.centralBody.equatorialRadiusMeters
        // 自适应三体尺度：让地月 / 日地 Roche 等势线正好包裹主工作轨视域而不缩成一团
        let apoMax = payload.result.finalGeometry.apoapsisRadiusMeters ?? (bodyR * 6.5)
        let visualSep = max(apoMax * 1.28, bodyR * 6.5)

        let contourLevels: [(segments: [LagrangeContourSegment], color: Color, width: CGFloat, dash: [CGFloat])] = [
            (lagrange.l3ContourSegments, theme.colors.semanticViolet.opacity(theme.isDark ? 0.35 : 0.42), 0.9, [4.0, 4.0]),
            (lagrange.l2ContourSegments, theme.colors.accentCyan.opacity(theme.isDark ? 0.50 : 0.58), 1.25, []),
            (lagrange.l1ContourSegments, theme.colors.accentGold.opacity(theme.isDark ? 0.62 : 0.72), 1.4, [])
        ]

        for level in contourLevels {
            var path = Path()
            for segment in level.segments {
                let p1 = viewport.screenPoint(
                    forPlaneMeters: lagrange.scaledWorldPoint(dimensionless: segment.start, visualSeparationMeters: visualSep)
                )
                let p2 = viewport.screenPoint(
                    forPlaneMeters: lagrange.scaledWorldPoint(dimensionless: segment.end, visualSeparationMeters: visualSep)
                )
                path.move(to: p1)
                path.addLine(to: p2)
            }
            context.stroke(
                path,
                with: .color(level.color),
                style: StrokeStyle(lineWidth: level.width, lineCap: .round, dash: level.dash)
            )
        }

        // 次级天体标记与 L1..L5 平衡点菱形信标
        let secondaryWorld = lagrange.scaledWorldPoint(
            dimensionless: Vector2D(x: 1.0 - lagrange.system.massRatioMuStar, y: 0.0),
            visualSeparationMeters: visualSep
        )
        let secondaryPt = viewport.screenPoint(forPlaneMeters: secondaryWorld)
        let secRect = CGRect(x: secondaryPt.x - 5.0, y: secondaryPt.y - 5.0, width: 10.0, height: 10.0)
        context.fill(Path(ellipseIn: secRect), with: .color(theme.colors.inkSecondary.opacity(0.85)))
        context.stroke(Path(ellipseIn: secRect), with: .color(theme.colors.accentCyan), lineWidth: 1.1)

        // 绘制拉格朗日三角形（连接主星、次星与 L4/L5）辅助几何虚线
        let primaryWorld = lagrange.scaledWorldPoint(
            dimensionless: Vector2D(x: -lagrange.system.massRatioMuStar, y: 0.0),
            visualSeparationMeters: visualSep
        )
        let primaryPt = viewport.screenPoint(forPlaneMeters: primaryWorld)

        for eq in lagrange.grid.equilibriumPoints {
            let eqWorld = lagrange.scaledWorldPoint(dimensionless: eq.dimensionlessPosition, visualSeparationMeters: visualSep)
            let eqPt = viewport.screenPoint(forPlaneMeters: eqWorld)

            if eq.kind == .l4 || eq.kind == .l5 {
                var tri = Path()
                tri.move(to: primaryPt)
                tri.addLine(to: eqPt)
                tri.addLine(to: secondaryPt)
                context.stroke(
                    tri,
                    with: .color(theme.colors.semanticEmerald.opacity(theme.isDark ? 0.28 : 0.35)),
                    style: StrokeStyle(lineWidth: 0.85, dash: [3.0, 4.0])
                )
            }

            let markerColor = eq.isLinearlyStable ? theme.colors.semanticEmerald : theme.colors.accentGold
            var diamond = Path()
            let r: CGFloat = 5.2
            diamond.move(to: CGPoint(x: eqPt.x, y: eqPt.y - r))
            diamond.addLine(to: CGPoint(x: eqPt.x + r, y: eqPt.y))
            diamond.addLine(to: CGPoint(x: eqPt.x, y: eqPt.y + r))
            diamond.addLine(to: CGPoint(x: eqPt.x - r, y: eqPt.y))
            diamond.closeSubpath()

            context.fill(diamond, with: .color(markerColor.opacity(0.25)))
            context.stroke(diamond, with: .color(markerColor), lineWidth: 1.4)
        }
    }

    // MARK: - Kepler Equal-Area Swept Sector Wedges

    private static func drawEqualAreaWedges(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        let theme = payload.theme
        let wedges = payload.result.equalAreaWedges

        for wedge in wedges {
            guard wedge.inertialVertices3D.count >= 3 else { continue }
            var poly = Path()
            for (idx, vertex) in wedge.inertialVertices3D.enumerated() {
                let pt = viewport.screenPoint(for: vertex)
                if idx == 0 {
                    poly.move(to: pt)
                } else {
                    poly.addLine(to: pt)
                }
            }
            poly.closeSubpath()

            let wedgeTint: Color
            if wedge.isPeriapsisWindow {
                wedgeTint = theme.colors.accentGold
            } else if wedge.isApoapsisWindow {
                wedgeTint = theme.colors.accentCyan
            } else {
                wedgeTint = theme.colors.semanticViolet
            }

            context.fill(poly, with: .color(wedgeTint.opacity(theme.isDark ? 0.22 : 0.16)))
            context.stroke(
                poly,
                with: .color(wedgeTint.opacity(theme.isDark ? 0.72 : 0.82)),
                style: StrokeStyle(lineWidth: 1.15, lineJoin: .round)
            )
        }

        // 动态实时扫掠扇区：跟随当前航天器游标显示最近等时窗口面积扫掠感
        let samples = payload.result.samples
        if let active = payload.activeSample, samples.count > 10 {
            if let activeIdx = samples.firstIndex(where: { $0.elapsedSeconds >= active.elapsedSeconds }) {
                let windowSpanCount = max(3, samples.count / 18)
                let startIdx = max(0, activeIdx - windowSpanCount)
                if activeIdx > startIdx + 1 {
                    var liveWedge = Path()
                    liveWedge.move(to: viewport.screenOrigin)
                    for idx in startIdx...activeIdx {
                        liveWedge.addLine(to: viewport.screenPoint(for: samples[idx].positionMeters))
                    }
                    liveWedge.closeSubpath()
                    context.fill(
                        liveWedge,
                        with: .color(theme.colors.semanticEmerald.opacity(theme.isDark ? 0.20 : 0.14))
                    )
                    context.stroke(
                        liveWedge,
                        with: .color(theme.colors.semanticEmerald.opacity(0.65)),
                        lineWidth: 1.0
                    )
                }
            }
        }
    }

    // MARK: - Multi-Segment Glowing Trajectories

    private static func drawReferenceConicPath(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        let points = payload.referenceConicPoints
        guard points.count >= 2 else { return }

        var refPath = Path()
        for (idx, pt) in points.enumerated() {
            let screenPt = viewport.screenPoint(for: pt.inertialPositionMeters)
            if idx == 0 {
                refPath.move(to: screenPt)
            } else {
                refPath.addLine(to: screenPt)
            }
        }
        if payload.result.missionProfile.initialElements.isBoundElliptical {
            refPath.closeSubpath()
        }

        let theme = payload.theme
        context.stroke(
            refPath,
            with: .color(theme.colors.inkMuted.opacity(theme.isDark ? 0.42 : 0.56)),
            style: StrokeStyle(lineWidth: 1.15, lineCap: .round, dash: [4.5, 5.5])
        )
    }

    private static func drawFaultComparisonTracks(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        let theme = payload.theme
        if payload.faultNominalSamples.count >= 2 {
            let nomPath = pathFromSamples(payload.faultNominalSamples, viewport: viewport)
            context.stroke(
                nomPath,
                with: .color(theme.colors.semanticEmerald.opacity(0.55)),
                style: StrokeStyle(lineWidth: 1.4, dash: [6.0, 4.0])
            )
        }
        if payload.faultCorruptedSamples.count >= 2 {
            let fltPath = pathFromSamples(payload.faultCorruptedSamples, viewport: viewport)
            if theme.isDark {
                context.stroke(
                    fltPath,
                    with: .color(theme.colors.semanticCoral.opacity(0.28)),
                    style: StrokeStyle(lineWidth: 5.5, lineCap: .round)
                )
            }
            context.stroke(
                fltPath,
                with: .color(theme.colors.semanticCoral),
                style: StrokeStyle(lineWidth: 2.0, lineCap: .round, dash: [7.0, 4.0])
            )
        }
    }

    private static func drawSegmentedBurnTrajectories(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        let samples = payload.result.samples
        guard samples.count >= 2 else { return }

        let theme = payload.theme
        let activeNodes = payload.result.missionProfile.burnNodes
            .filter { $0.isEnabled && $0.totalDeltaVMetersPerSec > 0.05 }
            .sorted { $0.triggerEpochSeconds < $1.triggerEpochSeconds }

        // 以触发点火时刻切分轨迹段：第 0 段为主轨道蓝/金，之后各变轨转移弧高亮显示
        var segmentBoundaries: [Double] = [samples.first?.elapsedSeconds ?? 0.0]
        for node in activeNodes {
            segmentBoundaries.append(node.triggerEpochSeconds)
        }
        segmentBoundaries.append((samples.last?.elapsedSeconds ?? 1.0) + 1.0)

        let isEscape = payload.result.finalElements.isHyperbolic

        for segIdx in 0..<(segmentBoundaries.count - 1) {
            let tStart = segmentBoundaries[segIdx]
            let tEnd = segmentBoundaries[segIdx + 1]
            let segSamples = samples.filter { $0.elapsedSeconds >= tStart - 1e-6 && $0.elapsedSeconds <= tEnd + 1e-6 }
            guard segSamples.count >= 2 else { continue }

            let segPath = pathFromSamples(segSamples, viewport: viewport)
            let isLastSegment = (segIdx == segmentBoundaries.count - 2)
            let segColor: Color
            if isLastSegment && isEscape {
                segColor = theme.colors.semanticCoral
            } else if segIdx == 0 {
                segColor = theme.colors.orbitPathPrimary
            } else if segIdx == 1 {
                segColor = theme.colors.orbitPathTransfer
            } else {
                segColor = theme.colors.semanticEmerald
            }

            // 暗夜主题叠加外光晕层（Sky Guide 级深空发光感）；白昼主题叠加清晰对比度双线衬边
            if theme.isDark {
                context.stroke(
                    segPath,
                    with: .color(segColor.opacity(0.24)),
                    style: StrokeStyle(lineWidth: 6.5, lineCap: .round, lineJoin: .round)
                )
            } else {
                context.stroke(
                    segPath,
                    with: .color(theme.colors.canvasVoid.opacity(0.85)),
                    style: StrokeStyle(lineWidth: 4.0, lineCap: .round, lineJoin: .round)
                )
            }

            context.stroke(
                segPath,
                with: .color(segColor),
                style: StrokeStyle(lineWidth: theme.layout.vectorStrokeWidth, lineCap: .round, lineJoin: .round)
            )

            // 沿弧段方向绘制航向微箭头提示公转顺逆行方向
            drawMotionChevrons(
                in: &context,
                samples: segSamples,
                viewport: viewport,
                color: segColor
            )
        }
    }

    private static func drawMotionChevrons(
        in context: inout GraphicsContext,
        samples: [OrbitalTrajectorySample],
        viewport: OrbitalViewportTransform,
        color: Color
    ) {
        guard samples.count >= 12 else { return }
        let indices = [samples.count / 3, (samples.count * 2) / 3]
        for idx in indices where idx > 0 && idx < samples.count - 1 {
            let prev = viewport.screenPoint(for: samples[idx - 1].positionMeters)
            let curr = viewport.screenPoint(for: samples[idx].positionMeters)
            let dx = curr.x - prev.x
            let dy = curr.y - prev.y
            let len = hypot(dx, dy)
            guard len > 0.5 else { continue }
            let ux = dx / len
            let uy = dy / len
            let perpX = -uy
            let perpY = ux
            let tip = CGPoint(x: curr.x + ux * 4.0, y: curr.y + uy * 4.0)
            let wing1 = CGPoint(x: curr.x - ux * 3.5 + perpX * 3.5, y: curr.y - uy * 3.5 + perpY * 3.5)
            let wing2 = CGPoint(x: curr.x - ux * 3.5 - perpX * 3.5, y: curr.y - uy * 3.5 - perpY * 3.5)

            var chevron = Path()
            chevron.move(to: wing1)
            chevron.addLine(to: tip)
            chevron.addLine(to: wing2)
            context.stroke(
                chevron,
                with: .color(color.opacity(0.92)),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
            )
        }
    }

    private static func drawHyperbolicAsymptotes(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        guard let asymptoteAngle = payload.result.finalGeometry.hyperbolicAsymptoteAngleRad else { return }
        let elements = payload.result.finalElements
        let theme = payload.theme
        let rot = elements.perifocalToInertialMatrix
        let farR = max(
            payload.result.centralBody.equatorialRadiusMeters * 16.0,
            abs(elements.semiMajorAxisMeters) * 8.0
        )

        // 绘制双曲线正负渐近方向参考射虚线
        for sign in [-1.0, 1.0] {
            let nu = sign * asymptoteAngle
            let dir3D = rot * Vector3D(x: farR * cos(nu), y: farR * sin(nu), z: 0.0)
            let endPt = viewport.screenPoint(for: dir3D)
            var ray = Path()
            ray.move(to: viewport.screenOrigin)
            ray.addLine(to: endPt)
            context.stroke(
                ray,
                with: .color(theme.colors.semanticCoral.opacity(theme.isDark ? 0.38 : 0.45)),
                style: StrokeStyle(lineWidth: 1.1, dash: [4.0, 4.0])
            )
        }
    }

    // MARK: - Central Body, Apsis Calipers, Burn Nodes & Spacecraft Vectors

    private static func drawCentralBody(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        let body = payload.result.centralBody
        let theme = payload.theme
        let origin = viewport.screenOrigin
        let bodyRadiusPt = centralBodyScreenRadiusPt(viewport: viewport, body: body)
        let bodyColor = Color(apsisHex: body.accentHexColor)

        // 恒星日冕光晕或行星高层稀薄大气晕
        let haloRadius = bodyRadiusPt * (body.category == .star ? 2.15 : 1.38)
        let haloRect = CGRect(x: origin.x - haloRadius, y: origin.y - haloRadius, width: haloRadius * 2.0, height: haloRadius * 2.0)
        let haloGradient = Gradient(colors: [
            bodyColor.opacity(theme.isDark ? 0.36 : 0.24),
            bodyColor.opacity(theme.isDark ? 0.08 : 0.05),
            Color.clear
        ])
        context.fill(
            Path(ellipseIn: haloRect),
            with: .radialGradient(haloGradient, center: origin, startRadius: bodyRadiusPt * 0.8, endRadius: haloRadius)
        )

        // 天体核心圆盘（带昼夜立体光照渐变）
        let diskRect = CGRect(x: origin.x - bodyRadiusPt, y: origin.y - bodyRadiusPt, width: bodyRadiusPt * 2.0, height: bodyRadiusPt * 2.0)
        let litCenter = CGPoint(x: origin.x - bodyRadiusPt * 0.3, y: origin.y - bodyRadiusPt * 0.3)
        let diskGradient: Gradient
        if body.category == .star {
            diskGradient = Gradient(colors: [
                Color(apsisHex: "#FFF4C2"),
                theme.colors.accentGold,
                Color(apsisHex: "#D97706")
            ])
        } else {
            diskGradient = Gradient(colors: [
                bodyColor,
                bodyColor.opacity(0.68),
                theme.isDark ? Color(apsisHex: "#081020") : Color(apsisHex: "#25344E")
            ])
        }

        context.fill(
            Path(ellipseIn: diskRect),
            with: .radialGradient(diskGradient, center: litCenter, startRadius: 1.0, endRadius: bodyRadiusPt * 1.45)
        )
        context.stroke(
            Path(ellipseIn: diskRect),
            with: .color(bodyColor.opacity(theme.isDark ? 0.85 : 0.92)),
            lineWidth: 1.25
        )

        // 地球表面赤道半径准星十字
        var centerCross = Path()
        let tickSpan: CGFloat = min(bodyRadiusPt * 0.45, 7.0)
        centerCross.move(to: CGPoint(x: origin.x - tickSpan, y: origin.y))
        centerCross.addLine(to: CGPoint(x: origin.x + tickSpan, y: origin.y))
        centerCross.move(to: CGPoint(x: origin.x, y: origin.y - tickSpan))
        centerCross.addLine(to: CGPoint(x: origin.x, y: origin.y + tickSpan))
        context.stroke(centerCross, with: .color(theme.colors.onAccentInk.opacity(0.65)), lineWidth: 0.85)
    }

    private static func drawApsisLineAndMarkers(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        let elements = payload.result.finalElements
        let theme = payload.theme
        let rot = elements.perifocalToInertialMatrix
        let rp = elements.periapsisRadiusMeters
        let peVec = rot * Vector3D(x: rp, y: 0.0, z: 0.0)
        let pePt = viewport.screenPoint(for: peVec)

        // 近拱点焦点连线与金色卡尺节点
        var apsisLine = Path()
        apsisLine.move(to: viewport.screenOrigin)
        apsisLine.addLine(to: pePt)

        if let ra = elements.apoapsisRadiusMeters {
            let apVec = rot * Vector3D(x: -ra, y: 0.0, z: 0.0)
            let apPt = viewport.screenPoint(for: apVec)
            apsisLine.move(to: viewport.screenOrigin)
            apsisLine.addLine(to: apPt)
            drawApsisNodeDot(in: &context, at: apPt, color: theme.colors.accentCyan, isFilled: false, theme: theme)
        }

        context.stroke(
            apsisLine,
            with: .color(theme.colors.accentGold.opacity(theme.isDark ? 0.34 : 0.42)),
            style: StrokeStyle(lineWidth: 1.0, dash: [3.0, 4.0])
        )
        drawApsisNodeDot(in: &context, at: pePt, color: theme.colors.accentGold, isFilled: true, theme: theme)
    }

    private static func drawApsisNodeDot(
        in context: inout GraphicsContext,
        at point: CGPoint,
        color: Color,
        isFilled: Bool,
        theme: ApsisTheme
    ) {
        let haloRect = CGRect(x: point.x - 8.5, y: point.y - 8.5, width: 17.0, height: 17.0)
        context.fill(Path(ellipseIn: haloRect), with: .color(color.opacity(theme.isDark ? 0.24 : 0.16)))

        let dotRect = CGRect(x: point.x - 4.2, y: point.y - 4.2, width: 8.4, height: 8.4)
        context.fill(Path(ellipseIn: dotRect), with: .color(isFilled ? color : theme.colors.surfaceOverlay))
        context.stroke(Path(ellipseIn: dotRect), with: .color(color), lineWidth: 1.6)
    }

    private static func drawManeuverBurnNodes(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) {
        let nodes = payload.result.missionProfile.burnNodes
        let samples = payload.result.samples
        guard !nodes.isEmpty, !samples.isEmpty else { return }
        let theme = payload.theme

        for (index, node) in nodes.enumerated() {
            guard let match = nearestSample(in: samples, elapsedSeconds: node.triggerEpochSeconds) else { continue }
            let pt = viewport.screenPoint(for: match.positionMeters)
            let isSelected = (index == payload.selectedBurnNodeIndex)
            let nodeColor: Color
            if !node.isEnabled {
                nodeColor = theme.colors.inkMuted
            } else if node.deltaVProgradeMetersPerSec < -1.0 {
                nodeColor = theme.colors.accentGold
            } else {
                nodeColor = theme.colors.semanticEmerald
            }

            let radius: CGFloat = isSelected ? 7.5 : 5.5
            if isSelected {
                let ringRect = CGRect(x: pt.x - 13.0, y: pt.y - 13.0, width: 26.0, height: 26.0)
                context.stroke(
                    Path(ellipseIn: ringRect),
                    with: .color(nodeColor.opacity(0.65)),
                    style: StrokeStyle(lineWidth: 1.4, dash: [3.0, 2.5])
                )
            }

            var diamond = Path()
            diamond.move(to: CGPoint(x: pt.x, y: pt.y - radius))
            diamond.addLine(to: CGPoint(x: pt.x + radius, y: pt.y))
            diamond.addLine(to: CGPoint(x: pt.x, y: pt.y + radius))
            diamond.addLine(to: CGPoint(x: pt.x - radius, y: pt.y))
            diamond.closeSubpath()

            context.fill(diamond, with: .color(node.isEnabled ? nodeColor : theme.colors.surfaceOverlay))
            context.stroke(diamond, with: .color(theme.colors.onAccentInk), lineWidth: 1.3)
        }
    }

    private static func drawSpacecraftAndVectors(
        in context: inout GraphicsContext,
        viewport: OrbitalViewportTransform,
        sample: OrbitalTrajectorySample,
        payload: RenderPayload
    ) {
        let craftPt = viewport.screenPoint(for: sample.positionMeters)
        let theme = payload.theme
        let velDir = viewport.screenDirectionUnit(for: sample.velocityMetersPerSecond)

        if payload.showVectors {
            // 1. 瞬时速度矢量 v（青色箭头，长度按当地圆轨比率微调以反映近快远慢）
            let ratio = payload.velocityDecomposition?.speedToCircularRatio ?? 1.0
            let velLength = min(68.0, max(26.0, CGFloat(38.0 * ratio)))
            drawArrow(
                in: &context,
                from: craftPt,
                direction: velDir,
                length: velLength,
                color: theme.colors.accentCyan,
                lineWidth: 2.2
            )

            // 2. 万有引力加速度矢量 g（始终指向质心，金色箭头）
            let gravDir = viewport.screenDirectionUnit(for: -sample.positionMeters)
            drawArrow(
                in: &context,
                from: craftPt,
                direction: gravDir,
                length: 34.0,
                color: theme.colors.accentGold,
                lineWidth: 1.85
            )

            // 3. 若选定节点存在有效脉冲，绘制局部合成推力方向矢量 Δv（翡翠绿/珊瑚红）
            let nodes = payload.result.missionProfile.burnNodes
            if payload.selectedBurnNodeIndex < nodes.count {
                let node = nodes[payload.selectedBurnNodeIndex]
                if node.isEnabled && node.totalDeltaVMetersPerSec > 0.5 {
                    let state = OrbitalStateVector(
                        positionMeters: sample.positionMeters,
                        velocityMetersPerSecond: sample.velocityMetersPerSecond,
                        gravitationalParameterMu: payload.result.missionProfile.initialElements.gravitationalParameterMu
                    )
                    let dvWorld = burnDirectionInertial(for: state, deltaVRTN: node.deltaVVectorRTN)
                    let dvDir = viewport.screenDirectionUnit(for: dvWorld)
                    let dvLen = min(56.0, max(20.0, CGFloat(18.0 + node.totalDeltaVMetersPerSec / 90.0)))
                    drawArrow(
                        in: &context,
                        from: craftPt,
                        direction: dvDir,
                        length: dvLen,
                        color: theme.colors.semanticEmerald,
                        lineWidth: 2.0,
                        dashed: true
                    )
                }
            }
        }

        // 航天器光晕 + 朝向速度矢量的精密三角飞行器轮廓
        let haloRect = CGRect(x: craftPt.x - 14.0, y: craftPt.y - 14.0, width: 28.0, height: 28.0)
        context.fill(
            Path(ellipseIn: haloRect),
            with: .color(theme.colors.accentCyan.opacity(theme.isDark ? 0.30 : 0.20))
        )

        let dirLen = hypot(velDir.dx, velDir.dy)
        let ux = dirLen > 1e-4 ? velDir.dx / dirLen : 0.0
        let uy = dirLen > 1e-4 ? velDir.dy / dirLen : -1.0
        let px = -uy
        let py = ux

        var craftShape = Path()
        craftShape.move(to: CGPoint(x: craftPt.x + ux * 9.5, y: craftPt.y + uy * 9.5))
        craftShape.addLine(to: CGPoint(x: craftPt.x - ux * 6.5 + px * 6.0, y: craftPt.y - uy * 6.5 + py * 6.0))
        craftShape.addLine(to: CGPoint(x: craftPt.x - ux * 3.5, y: craftPt.y - uy * 3.5))
        craftShape.addLine(to: CGPoint(x: craftPt.x - ux * 6.5 - px * 6.0, y: craftPt.y - uy * 6.5 - py * 6.0))
        craftShape.closeSubpath()

        context.fill(craftShape, with: .color(theme.colors.inkPrimary))
        context.stroke(craftShape, with: .color(theme.colors.accentCyan), lineWidth: 1.4)
    }

    private static func drawArrow(
        in context: inout GraphicsContext,
        from origin: CGPoint,
        direction: CGVector,
        length: CGFloat,
        color: Color,
        lineWidth: CGFloat,
        dashed: Bool = false
    ) {
        let len = hypot(direction.dx, direction.dy)
        guard len > 1e-4 else { return }
        let ux = direction.dx / len
        let uy = direction.dy / len
        let px = -uy
        let py = ux

        let tip = CGPoint(x: origin.x + ux * length, y: origin.y + uy * length)
        let shaftEnd = CGPoint(x: tip.x - ux * 6.5, y: tip.y - uy * 6.5)

        var shaft = Path()
        shaft.move(to: origin)
        shaft.addLine(to: shaftEnd)
        context.stroke(
            shaft,
            with: .color(color),
            style: StrokeStyle(
                lineWidth: lineWidth,
                lineCap: .round,
                dash: dashed ? [4.0, 3.0] : []
            )
        )

        var head = Path()
        head.move(to: tip)
        head.addLine(to: CGPoint(x: tip.x - ux * 8.0 + px * 4.2, y: tip.y - uy * 8.0 + py * 4.2))
        head.addLine(to: CGPoint(x: tip.x - ux * 8.0 - px * 4.2, y: tip.y - uy * 8.0 - py * 4.2))
        head.closeSubpath()
        context.fill(head, with: .color(color))
    }

    // MARK: - Non-Overlapping Pill Callout Request Builder

    /// 【业务意图】：采集 `Pe`、`Ap`、`Spacecraft`、机动节点与拉格朗日平衡点屏幕坐标并交由 `OrbitalCalloutLayoutSolver` 生成互不重叠的边界安全胶囊布局。
    /// 【边界条件】：自动过滤掉越出当前可见视口过远的标注。
    /// 【副作用说明】：纯布局坐标计算。
    public static func buildCalloutPlacements(
        viewport: OrbitalViewportTransform,
        payload: RenderPayload
    ) -> [OrbitalCalloutPlacement] {
        var requests: [OrbitalCalloutLayoutSolver.InputRequest] = []
        let body = payload.result.centralBody
        let elements = payload.result.finalElements
        let rot = elements.perifocalToInertialMatrix

        // 1. Spacecraft 实时标注（最高优先级）
        if let active = payload.activeSample {
            let pt = viewport.screenPoint(for: active.positionMeters)
            let spd = OrbitalFormattingHelpers.formatSpeed(active.velocityMetersPerSecond.magnitude)
            let alt = OrbitalFormattingHelpers.formatAltitude(active.altitudeMeters, centralBodyID: body.id)
            let dir = viewport.screenDirectionUnit(for: active.positionMeters)
            requests.append(
                OrbitalCalloutLayoutSolver.InputRequest(
                    id: "callout.spacecraft",
                    kind: .spacecraft,
                    title: "CRAFT · \(spd.value) \(spd.unit)",
                    detail: "ALT \(alt.value) \(alt.unit)",
                    anchorPoint: pt,
                    preferredOffsetDirection: CGVector(dx: dir.dx, dy: dir.dy),
                    priority: 100
                )
            )
        }

        // 2. 近拱点 Pe 与远拱点 Ap 标注
        if payload.showApsisCalipers {
            let rp = elements.periapsisRadiusMeters
            let peVec = rot * Vector3D(x: rp, y: 0.0, z: 0.0)
            let pePt = viewport.screenPoint(for: peVec)
            let peAlt = OrbitalFormattingHelpers.formatAltitude(rp - body.equatorialRadiusMeters, centralBodyID: body.id)
            let peDir = viewport.screenDirectionUnit(for: peVec)
            requests.append(
                OrbitalCalloutLayoutSolver.InputRequest(
                    id: "callout.periapsis",
                    kind: .periapsis,
                    title: "Pe \(peAlt.value) \(peAlt.unit)",
                    detail: nil,
                    anchorPoint: pePt,
                    preferredOffsetDirection: peDir,
                    priority: 85
                )
            )

            if let ra = elements.apoapsisRadiusMeters {
                let apVec = rot * Vector3D(x: -ra, y: 0.0, z: 0.0)
                let apPt = viewport.screenPoint(for: apVec)
                let apAlt = OrbitalFormattingHelpers.formatAltitude(ra - body.equatorialRadiusMeters, centralBodyID: body.id)
                let apDir = viewport.screenDirectionUnit(for: apVec)
                requests.append(
                    OrbitalCalloutLayoutSolver.InputRequest(
                        id: "callout.apoapsis",
                        kind: .apoapsis,
                        title: "Ap \(apAlt.value) \(apAlt.unit)",
                        detail: nil,
                        anchorPoint: apPt,
                        preferredOffsetDirection: apDir,
                        priority: 80
                    )
                )
            }
        }

        // 3. 机动变轨节点胶囊（可点击切换选中节点）
        let samples = payload.result.samples
        for (idx, node) in payload.result.missionProfile.burnNodes.enumerated() where idx < 3 {
            guard let sample = nearestSample(in: samples, elapsedSeconds: node.triggerEpochSeconds) else { continue }
            let pt = viewport.screenPoint(for: sample.positionMeters)
            let dvStr = OrbitalFormattingHelpers.formatSignedDeltaV(node.deltaVProgradeMetersPerSec)
            let radialOut = viewport.screenDirectionUnit(for: sample.positionMeters)
            let preferredDir = hypot(radialOut.dx, radialOut.dy) > 1e-4
                ? radialOut
                : CGVector(dx: 0.5, dy: -0.85)
            requests.append(
                OrbitalCalloutLayoutSolver.InputRequest(
                    id: "callout.burn.\(node.id.uuidString)",
                    kind: .burnNode,
                    title: "BURN #\(idx + 1)",
                    detail: dvStr,
                    anchorPoint: pt,
                    preferredOffsetDirection: preferredDir,
                    priority: idx == payload.selectedBurnNodeIndex ? 72 : 60,
                    associatedNodeID: node.id
                )
            )
        }

        // 4. 拉格朗日 L1..L5 平衡点标注
        if payload.showLagrangeOverlay, let lagrange = payload.lagrangeOverlay {
            let bodyR = body.equatorialRadiusMeters
            let apoMax = payload.result.finalGeometry.apoapsisRadiusMeters ?? (bodyR * 6.5)
            let visualSep = max(apoMax * 1.28, bodyR * 6.5)
            for eq in lagrange.grid.equilibriumPoints {
                let w = lagrange.scaledWorldPoint(dimensionless: eq.dimensionlessPosition, visualSeparationMeters: visualSep)
                let pt = viewport.screenPoint(forPlaneMeters: w)
                requests.append(
                    OrbitalCalloutLayoutSolver.InputRequest(
                        id: "callout.lagrange.\(eq.id)",
                        kind: .lagrangePoint,
                        title: eq.kind.label,
                        detail: nil,
                        anchorPoint: pt,
                        preferredOffsetDirection: CGVector(dx: 0.0, dy: eq.kind == .l5 ? 1.0 : -1.0),
                        priority: 45
                    )
                )
            }
        }

        // 5. 采集中心天体圆盘与航天器速度/引力/脉冲箭头尖端排斥矩形
        let bodyRadiusPt = centralBodyScreenRadiusPt(viewport: viewport, body: body)
        var avoidRects: [CGRect] = []
        if let active = payload.activeSample {
            let craftPt = viewport.screenPoint(for: active.positionMeters)
            avoidRects.append(CGRect(x: craftPt.x - 14.0, y: craftPt.y - 14.0, width: 28.0, height: 28.0))

            if payload.showVectors {
                let velDir = viewport.screenDirectionUnit(for: active.velocityMetersPerSecond)
                let ratio = payload.velocityDecomposition?.speedToCircularRatio ?? 1.0
                let velLength = min(68.0, max(26.0, CGFloat(38.0 * ratio)))
                avoidRects.append(contentsOf: arrowAvoidRects(from: craftPt, direction: velDir, length: velLength, tipBoxSize: 28.0))

                let gravDir = viewport.screenDirectionUnit(for: -active.positionMeters)
                avoidRects.append(contentsOf: arrowAvoidRects(from: craftPt, direction: gravDir, length: 34.0, tipBoxSize: 22.0))

                let nodes = payload.result.missionProfile.burnNodes
                if payload.selectedBurnNodeIndex < nodes.count {
                    let node = nodes[payload.selectedBurnNodeIndex]
                    if node.isEnabled && node.totalDeltaVMetersPerSec > 0.5 {
                        let state = OrbitalStateVector(
                            positionMeters: active.positionMeters,
                            velocityMetersPerSecond: active.velocityMetersPerSecond,
                            gravitationalParameterMu: payload.result.missionProfile.initialElements.gravitationalParameterMu
                        )
                        let dvWorld = burnDirectionInertial(for: state, deltaVRTN: node.deltaVVectorRTN)
                        let dvDir = viewport.screenDirectionUnit(for: dvWorld)
                        let dvLen = min(56.0, max(20.0, CGFloat(18.0 + node.totalDeltaVMetersPerSec / 90.0)))
                        avoidRects.append(contentsOf: arrowAvoidRects(from: craftPt, direction: dvDir, length: dvLen, tipBoxSize: 24.0))
                    }
                }
            }
        }

        return OrbitalCalloutLayoutSolver.resolvePlacements(
            requests: requests,
            canvasSize: viewport.canvasSize,
            centralBodyCenter: viewport.screenOrigin,
            centralBodyRadiusPt: bodyRadiusPt,
            avoidRects: avoidRects
        )
    }

    // MARK: - Private Geometry Helpers

    private static func centralBodyScreenRadiusPt(
        viewport: OrbitalViewportTransform,
        body: OrbitalBody
    ) -> CGFloat {
        max(9.0, min(140.0, CGFloat(body.equatorialRadiusMeters * viewport.pointsPerMeter)))
    }

    private static func arrowAvoidRects(
        from origin: CGPoint,
        direction: CGVector,
        length: CGFloat,
        tipBoxSize: CGFloat
    ) -> [CGRect] {
        let len = hypot(direction.dx, direction.dy)
        guard len > 1e-4, length > 4.0 else { return [] }
        let ux = direction.dx / len
        let uy = direction.dy / len
        let fractions: [(CGFloat, CGFloat)] = [
            (0.45, 16.0),
            (0.75, 20.0),
            (1.0, tipBoxSize)
        ]
        return fractions.map { frac, box in
            let p = CGPoint(x: origin.x + ux * (length * frac), y: origin.y + uy * (length * frac))
            return CGRect(x: p.x - box * 0.5, y: p.y - box * 0.5, width: box, height: box)
        }
    }

    private static func burnDirectionInertial(
        for state: OrbitalStateVector,
        deltaVRTN: Vector3D
    ) -> Vector3D {
        let rHat = state.positionMeters.normalized
        let vMag = state.velocityMetersPerSecond.magnitude
        let hVec = state.specificAngularMomentumVector
        let nHat = hVec.magnitude > 1e-6 ? hVec.normalized : .unitZ
        let progradeHat = vMag > 1e-9 ? (state.velocityMetersPerSecond / vMag) : nHat.cross(rHat).normalized
        let radialOrthogonalHat = progradeHat.cross(nHat).normalized
        return radialOrthogonalHat * deltaVRTN.x
            + progradeHat * deltaVRTN.y
            + nHat * deltaVRTN.z
    }

    private static func pathFromSamples(
        _ samples: [OrbitalTrajectorySample],
        viewport: OrbitalViewportTransform
    ) -> Path {
        var path = Path()
        for (idx, sample) in samples.enumerated() {
            let pt = viewport.screenPoint(for: sample.positionMeters)
            if idx == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        return path
    }

    private static func nearestSample(
        in samples: [OrbitalTrajectorySample],
        elapsedSeconds: Double
    ) -> OrbitalTrajectorySample? {
        guard !samples.isEmpty else { return nil }
        var low = 0
        var high = samples.count - 1
        while low < high {
            let mid = (low + high) / 2
            if samples[mid].elapsedSeconds < elapsedSeconds {
                low = mid + 1
            } else {
                high = mid
            }
        }
        if low == 0 { return samples[0] }
        let prev = samples[low - 1]
        let curr = samples[low]
        return abs(elapsedSeconds - prev.elapsedSeconds) <= abs(curr.elapsedSeconds - elapsedSeconds) ? prev : curr
    }
}
