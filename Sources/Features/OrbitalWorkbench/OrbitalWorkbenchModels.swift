import CoreGraphics
import Foundation

/// 【职责说明】：标识轨道工作台检视侧栏与底部抽屉的四大学科功能页签。
/// 【设计模式】：强类型页签策略枚举（Inspector Tab Strategy Key）。
/// 【设计原则】：遵循单一职责原则(SRP)与接口隔离原则(ISP)，将机动控制、精密遥测、推进与能谱分析以及故障验尸隔离呈现。
public enum OrbitalWorkbenchInspectorTab: String, CaseIterable, Sendable, Hashable, Codable, Identifiable {
    /// 机动变轨与任务预设控制台（$\Delta v$ 推力滑块、12 任务预设、时间游标与积分器对比）。
    case maneuver
    /// 实时开普勒六根数、速度分解与大气阻力寿命精密遥测表盘。
    case telemetry
    /// 多级火箭齐奥尔科夫斯基 $\Delta v$ 预算与活力公式能谱维里平衡图表。
    case stagingEnergy
    /// 星际发射窗口、木星引力弹弓、11.94 双椭圆拐点、速度矢量图与大气衰变专题实验室。
    case astroLab
    /// 八大经典轨道动力学故障注入与验尸排查台。
    case faultAutopsy

    /// `Identifiable` 唯一标识。
    public var id: String { rawValue }

    /// 面向英语界面的简洁页签标题。
    public var title: String {
        switch self {
        case .maneuver: return "Burn"
        case .telemetry: return "Data"
        case .stagingEnergy: return "Energy"
        case .astroLab: return "Astro"
        case .faultAutopsy: return "Faults"
        }
    }

    /// 面向窄屏胶囊的极简短标题。
    public var compactTitle: String {
        switch self {
        case .maneuver: return "Burn"
        case .telemetry: return "Data"
        case .stagingEnergy: return "Energy"
        case .astroLab: return "Astro"
        case .faultAutopsy: return "Faults"
        }
    }

    /// 对应的 SF Symbols 图标名。
    public var systemImage: String {
        switch self {
        case .maneuver: return "flame.fill"
        case .telemetry: return "gauge.with.dots.needle.33percent"
        case .stagingEnergy: return "chart.xyaxis.line"
        case .astroLab: return "sparkles"
        case .faultAutopsy: return "wrench.fill"
        }
    }
}

/// 【职责说明】：定义轨道二维画布相机聚焦追踪目标策略（中心主天体、实时航天器或全轨自适应居中）。
/// 【设计模式】：相机策略枚举（Camera Focus Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum OrbitalCameraFocusMode: String, CaseIterable, Sendable, Hashable, Codable, Identifiable {
    /// 以轨道几何包络中心（含焦点与远拱点）居中自适应视口。
    case fitTrajectory
    /// 严格锁定中心主引力天体质心为画布原点。
    case lockCentralBody
    /// 跟随时间游标所指航天器当前瞬时位置。
    case trackSpacecraft

    /// `Identifiable` 唯一标识。
    public var id: String { rawValue }

    /// 纯英文展示名称。
    public var displayTitle: String {
        switch self {
        case .fitTrajectory: return "Fit Orbit"
        case .lockCentralBody: return "Center Body"
        case .trackSpacecraft: return "Track Craft"
        }
    }

    /// 对应 SF Symbols 图标名。
    public var systemImage: String {
        switch self {
        case .fitTrajectory: return "viewfinder"
        case .lockCentralBody: return "globe"
        case .trackSpacecraft: return "location.north.fill"
        }
    }
}

/// 【职责说明】：描述时间游标回放倍速档位（支持慢动作近拱点观察与高速多圈积分演进）。
/// 【设计模式】：枚举速率策略（Playback Speed Strategy）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum OrbitalPlaybackSpeed: Double, CaseIterable, Sendable, Hashable, Codable, Identifiable {
    /// 0.5x 精细慢放（观察近拱点极速掠过与点火脉冲瞬间）。
    case half = 0.5
    /// 1.0x 标准物理节奏。
    case normal = 1.0
    /// 2.5x 中速巡航。
    case fast = 2.5
    /// 6.0x 极速多圈回放（观察 $J_2$ 进动与双椭圆远拱点航程）。
    case hyper = 6.0

    /// `Identifiable` 唯一标识。
    public var id: Double { rawValue }

    /// 英文等宽速率标签（如 `"1×"`、`"2.5×"`）。
    public var badgeLabel: String {
        switch self {
        case .half: return "0.5×"
        case .normal: return "1×"
        case .fast: return "2.5×"
        case .hyper: return "6×"
        }
    }

    /// 点击切换循环进入下一档速率。
    public var nextCycled: OrbitalPlaybackSpeed {
        switch self {
        case .half: return .normal
        case .normal: return .fast
        case .fast: return .hyper
        case .hyper: return .half
        }
    }
}

/// 【职责说明】：封装轨道画布物理坐标系（单位：$\mathrm{m}$）与屏幕像素坐标系的双向透视映射、缩放与平移变换。
/// 【设计模式】：几何投影值对象（Viewport Projection Transform DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值防溢出规范，彻底隔离双精度物理米制尺度与 `CGFloat` 绘图坐标。
public struct OrbitalViewportTransform: Sendable, Equatable {
    /// 画布可见像素尺寸。
    public let canvasSize: CGSize
    /// 每米物理长度对应的基准屏幕点数（未乘用户缩放系数）。
    public let basePointsPerMeter: Double
    /// 用户手势交互缩放倍率（`0.25 ... 12.0`）。
    public let userZoomScale: Double
    /// 有效最终比例尺（`pt / m`）。
    public let pointsPerMeter: Double
    /// 世界坐标原点在屏幕上的基准锚点（米制世界 `(0, 0)` 在平面的投影位置）。
    public let screenOrigin: CGPoint
    /// 屏幕中心对应的轨道倾斜旋转角（用于将三维轨道倾角按 2.5D 透视略微倾斜呈现，单位：弧度）。
    public let cameraTiltRadians: Double

    /// 【业务意图】：依据轨迹采样包络盒、中心天体半径、用户平移与缩放构造稳定的物理-屏幕双向坐标变换。
    /// 【边界条件】：当采样为空或半径过小时安全回退以中心天体 `4 × R_body` 作为可视视界；缩放比例钳制在 `[0.25, 12.0]`。
    /// 【副作用说明】：纯几何计算，无副作用。
    public static func make(
        canvasSize: CGSize,
        samples: [OrbitalTrajectorySample],
        referenceConicPoints: [OrbitalConicPoint],
        centralBodyRadiusMeters: Double,
        focusMode: OrbitalCameraFocusMode,
        focusedSample: OrbitalTrajectorySample?,
        userZoomScale: Double,
        userPanOffset: CGSize,
        inclinationRad: Double = 0.0
    ) -> OrbitalViewportTransform {
        let safeWidth = max(120.0, Double(canvasSize.width))
        let safeHeight = max(120.0, Double(canvasSize.height))
        let clampedZoom = min(12.0, max(0.25, userZoomScale.isFinite ? userZoomScale : 1.0))

        // 确定三维到二维投影视平面：对于极高倾角（如 98° SSO 或 63.4° Molniya）保留清晰可辨的轨道平面张角
        let tiltAngle = min(0.58, max(0.0, abs(sin(inclinationRad)) * 0.24))

        var minX = -centralBodyRadiusMeters * 1.35
        var maxX = centralBodyRadiusMeters * 1.35
        var minY = -centralBodyRadiusMeters * 1.35
        var maxY = centralBodyRadiusMeters * 1.35

        let allPositions: [Vector3D] = samples.map(\.positionMeters) + referenceConicPoints.map(\.inertialPositionMeters)
        if !allPositions.isEmpty {
            for pos in allPositions {
                let projected = project3DToPlane(pos, tiltRadians: tiltAngle)
                // 对双曲线无穷发散样本施加合理视域限幅（不超过天体半径 45 倍）防止整条轨道缩成像素点
                let maxCap = max(centralBodyRadiusMeters * 45.0, 2.0e9)
                let px = min(maxCap, max(-maxCap, projected.x))
                let py = min(maxCap, max(-maxCap, projected.y))
                minX = min(minX, px)
                maxX = max(maxX, px)
                minY = min(minY, py)
                maxY = max(maxY, py)
            }
        }

        let spanX = max(centralBodyRadiusMeters * 2.5, maxX - minX)
        let spanY = max(centralBodyRadiusMeters * 2.5, maxY - minY)
        let marginScale = 0.70
        let topReserve = 94.0
        let bottomReserve = 96.0
        let usableHeight = max(80.0, safeHeight - topReserve - bottomReserve)
        let baseScaleX = (safeWidth * marginScale) / spanX
        let baseScaleY = (usableHeight * 0.80) / spanY
        let baseScale = max(1e-16, min(baseScaleX, baseScaleY))
        let finalScale = baseScale * clampedZoom

        let anchorWorld: Vector2D
        switch focusMode {
        case .fitTrajectory:
            anchorWorld = Vector2D(x: 0.5 * (minX + maxX), y: 0.5 * (minY + maxY))
        case .lockCentralBody:
            anchorWorld = .zero
        case .trackSpacecraft:
            if let focusedSample {
                anchorWorld = project3DToPlane(focusedSample.positionMeters, tiltRadians: tiltAngle)
            } else {
                anchorWorld = .zero
            }
        }

        let screenCenter = CGPoint(
            x: safeWidth * 0.5 + Double(userPanOffset.width),
            y: topReserve + usableHeight * 0.50 + Double(userPanOffset.height)
        )
        let screenOrigin = CGPoint(
            x: screenCenter.x - anchorWorld.x * finalScale,
            y: screenCenter.y + anchorWorld.y * finalScale
        )

        return OrbitalViewportTransform(
            canvasSize: canvasSize,
            basePointsPerMeter: baseScale,
            userZoomScale: clampedZoom,
            pointsPerMeter: finalScale,
            screenOrigin: screenOrigin,
            cameraTiltRadians: tiltAngle
        )
    }

    /// 【业务意图】：将三维惯性坐标投影至带有可控俯仰透视倾角的二维轨道观察平面（单位：$\mathrm{m}$）。
    /// 【边界条件】：X 轴水平向右，Y 轴融合 Y 与 Z 分量体现轨道倾角立体深度。
    /// 【副作用说明】：纯数学投影。
    public static func project3DToPlane(_ position: Vector3D, tiltRadians: Double) -> Vector2D {
        let cosT = cos(tiltRadians)
        let sinT = sin(tiltRadians)
        // 混合 Z 轴以视觉区分 28.5° / 63.4° / 98.2° 等不同倾角轨道面
        let projectedY = position.y * cosT + position.z * (0.45 + sinT)
        return Vector2D(x: position.x, y: projectedY)
    }

    /// 【业务意图】：将三维惯性系位置矢量映射至 SwiftUI `Canvas` 屏幕坐标点（Y 轴向上翻转）。
    /// 【边界条件】：输出自动限制在有限二维坐标域内防止 CoreGraphics 渲染异常。
    /// 【副作用说明】：无。
    public func screenPoint(for worldPosition3D: Vector3D) -> CGPoint {
        let p2 = Self.project3DToPlane(worldPosition3D, tiltRadians: cameraTiltRadians)
        return screenPoint(forPlaneMeters: p2)
    }

    /// 【业务意图】：将二维轨道平面米制坐标映射至 SwiftUI `Canvas` 屏幕坐标点。
    /// 【边界条件】：超出 `±50,000 pt` 的极远渐近点做安全钳制，保持 CoreGraphics 路径稳健。
    /// 【副作用说明】：无。
    public func screenPoint(forPlaneMeters point: Vector2D) -> CGPoint {
        let rawX = Double(screenOrigin.x) + point.x * pointsPerMeter
        let rawY = Double(screenOrigin.y) - point.y * pointsPerMeter
        let safeX = min(50_000.0, max(-50_000.0, rawX.isFinite ? rawX : 0.0))
        let safeY = min(50_000.0, max(-50_000.0, rawY.isFinite ? rawY : 0.0))
        return CGPoint(x: safeX, y: safeY)
    }

    /// 【业务意图】：将方向矢量缩放投影到屏幕坐标系切向箭头方向（翻转 Y 轴符号）。
    /// 【边界条件】：输入退化为零向量时返回 `.zero`。
    /// 【副作用说明】：无。
    public func screenDirectionUnit(for worldVector3D: Vector3D) -> CGVector {
        let p2 = Self.project3DToPlane(worldVector3D, tiltRadians: cameraTiltRadians).normalized
        guard p2.magnitudeSquared > 0.5 else { return .zero }
        return CGVector(dx: p2.x, dy: -p2.y)
    }

    /// 【业务意图】：计算给定屏幕距离（如 `84 pt`）对应的整洁物理比例尺长度与格式化英文标签。
    /// 【边界条件】：自动适配近地千米尺（`km`）与行星际天文单位尺（`AU`）。
    /// 【副作用说明】：无。
    public func calibratedScaleBar(targetWidthPt: CGFloat = 86.0) -> (widthPt: CGFloat, label: String) {
        guard pointsPerMeter > 1e-18 else { return (targetWidthPt, "1,000 km") }
        let rawMeters = Double(targetWidthPt) / pointsPerMeter
        let useAU = rawMeters > 5.0e9
        let unitMeters = useAU ? AstronomicalConstants.astronomicalUnitMeters : 1_000.0
        let unitLabel = useAU ? "AU" : "km"
        let rawInUnits = rawMeters / unitMeters
        let niceSteps = [0.05, 0.1, 0.2, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0, 200.0, 500.0, 1_000.0, 2_000.0, 5_000.0, 10_000.0, 25_000.0, 50_000.0, 100_000.0, 250_000.0]

        var chosen = niceSteps[0]
        var bestDiff = Double.greatestFiniteMagnitude
        for step in niceSteps {
            let diff = abs(step - rawInUnits)
            if diff < bestDiff {
                bestDiff = diff
                chosen = step
            }
        }
        let actualPt = CGFloat(min(132.0, max(38.0, chosen * unitMeters * pointsPerMeter)))
        let formattedNumber: String
        if chosen < 1.0 {
            formattedNumber = String(format: "%.2f", chosen)
        } else if chosen >= 1_000.0 {
            formattedNumber = OrbitalFormattingHelpers.groupedInteger(chosen)
        } else {
            formattedNumber = String(format: "%.0f", chosen)
        }
        return (actualPt, "\(formattedNumber) \(unitLabel)")
    }
}

/// 【职责说明】：标识轨道画布上悬浮标注胶囊的语义类别，决定配色与防重叠优先级。
/// 【设计模式】：语义标签枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum OrbitalCalloutKind: String, Sendable, Hashable, Codable {
    /// 近拱点极值标注 `Pe`。
    case periapsis
    /// 远拱点极值标注 `Ap`。
    case apoapsis
    /// 当前航天器实时位置标注。
    case spacecraft
    /// 可点击的变轨机动脉冲节点标注。
    case burnNode
    /// 中心引力天体标注。
    case centralBody
    /// CR3BP 拉格朗日平衡点标注 `L1..L5`。
    case lagrangePoint
}

/// 【职责说明】：描述经过视口边界钳制与碰撞排斥算法后的无重叠轨道标注胶囊布局描述符。
/// 【设计模式】：不可变布局计算 DTO（Non-Overlapping Callout Placement DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)，彻底将防重叠算法与 SwiftUI 视图绘制解耦以支持单元测试验证。
public struct OrbitalCalloutPlacement: Sendable, Equatable, Identifiable {
    /// 唯一标识。
    public let id: String
    /// 标注类型。
    public let kind: OrbitalCalloutKind
    /// 英文短标题（如 `"Pe 418 km"`、`"Ap 35,786 km"`、`"Craft"`）。
    public let title: String
    /// 可选次行定量数字（如 `"10.1 km/s"`）。
    public let detail: String?
    /// 物理锚点在画布上的精确屏幕像素位置。
    public let anchorPoint: CGPoint
    /// 经过斥力避让与视口边界钳制后的胶囊中心坐标。
    public let pillCenter: CGPoint
    /// 胶囊矩形框包围盒（用于后续进一步避让与渲染）。
    public let pillRect: CGRect
    /// 关联的节点索引或标识键（仅针对可点击项）。
    public let associatedNodeID: UUID?

    /// 【业务意图】：构建轨道标注胶囊布局模型。
    /// 【边界条件】：矩形宽度与高度保持正值。
    /// 【副作用说明】：无。
    public init(
        id: String,
        kind: OrbitalCalloutKind,
        title: String,
        detail: String?,
        anchorPoint: CGPoint,
        pillCenter: CGPoint,
        pillRect: CGRect,
        associatedNodeID: UUID? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.detail = detail
        self.anchorPoint = anchorPoint
        self.pillCenter = pillCenter
        self.pillRect = pillRect
        self.associatedNodeID = associatedNodeID
    }
}

/// 【职责说明】：提供轨道画布悬浮标注胶囊的确定性防重叠布局与屏幕边界安全钳制求解器。
/// 【设计模式】：无状态几何布局求解器（Stateless Layout Solver）。
/// 【设计原则】：遵循单一职责原则(SRP)与 393pt 窄屏零重叠红线规范。
public enum OrbitalCalloutLayoutSolver {
    /// 【职责说明】：描述待排版原始标注的输入规格。
    /// 【设计模式】：布局计算输入值对象（Layout Input Value Object）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public struct InputRequest: Sendable, Equatable {
        /// 唯一标识。
        public let id: String
        /// 标注分类。
        public let kind: OrbitalCalloutKind
        /// 主标题。
        public let title: String
        /// 副标题。
        public let detail: String?
        /// 轨道上对应的物理锚点位置。
        public let anchorPoint: CGPoint
        /// 希望偏置的方向向量（单位向量）。
        public let preferredOffsetDirection: CGVector
        /// 优先排序权重（越大越不易被推开）。
        public let priority: Int
        /// 可选关联变轨节点标识。
        public let associatedNodeID: UUID?

        /// 【业务意图】：构造标注排版输入请求。
        /// 【边界条件】：无。
        /// 【副作用说明】：无。
        public init(
            id: String,
            kind: OrbitalCalloutKind,
            title: String,
            detail: String? = nil,
            anchorPoint: CGPoint,
            preferredOffsetDirection: CGVector,
            priority: Int = 1,
            associatedNodeID: UUID? = nil
        ) {
            self.id = id
            self.kind = kind
            self.title = title
            self.detail = detail
            self.anchorPoint = anchorPoint
            self.preferredOffsetDirection = preferredOffsetDirection
            self.priority = priority
            self.associatedNodeID = associatedNodeID
        }
    }

    /// 【业务意图】：对画布上全部关键点标注执行视口内边距钳制、中心天体圆盘半径外推（圆盘半径 + 12pt 安全裕度）、矢量箭头避让矩形排斥及多轮碰撞消解，确保 `Pe`、`Ap`、`Spacecraft` 与机动节点标签互不遮挡、不越界且不压盖地球与速度箭头。
    /// 【边界条件】：空输入返回空数组；当 `centralBodyRadiusPt > 0` 时对任何落入圆盘 + 12pt 内的胶囊进行径向/切向多候选外推；屏蔽离视口过远（> 80pt 之外）的不可见锚点。
    /// 【副作用说明】：纯几何排版计算。
    public static func resolvePlacements(
        requests: [InputRequest],
        canvasSize: CGSize,
        safeTopInset: CGFloat = 104.0,
        safeBottomInset: CGFloat = 102.0,
        centralBodyCenter: CGPoint = .zero,
        centralBodyRadiusPt: CGFloat = 0.0,
        avoidRects: [CGRect] = []
    ) -> [OrbitalCalloutPlacement] {
        guard canvasSize.width > 80.0, canvasSize.height > 80.0 else { return [] }

        let safeRect = CGRect(
            x: 12.0,
            y: safeTopInset,
            width: max(60.0, canvasSize.width - 24.0),
            height: max(60.0, canvasSize.height - safeTopInset - safeBottomInset)
        )
        let exclusionRadius: CGFloat = centralBodyRadiusPt > 0.0 ? (centralBodyRadiusPt + 12.0) : 0.0

        // 按优先级降序处理，确保 Spacecraft、Pe、Ap 等核心标签占据最自然位置
        let sortedRequests = requests.sorted { $0.priority > $1.priority }
        var placed: [OrbitalCalloutPlacement] = []
        placed.reserveCapacity(sortedRequests.count)

        for req in sortedRequests {
            // 若锚点远在当前平移/放大视口外部则跳过标注避免屏幕边缘堆积
            let expandedBounds = CGRect(origin: .zero, size: canvasSize).insetBy(dx: -80.0, dy: -80.0)
            guard expandedBounds.contains(req.anchorPoint) else { continue }

            let estWidth = min(168.0, max(58.0, CGFloat(max(req.title.count, req.detail?.count ?? 0)) * 7.2 + 24.0))
            let estHeight: CGFloat = (req.detail == nil) ? 24.0 : 36.0

            let dirLen = hypot(req.preferredOffsetDirection.dx, req.preferredOffsetDirection.dy)
            let fallbackOutX = req.anchorPoint.x - centralBodyCenter.x
            let fallbackOutY = req.anchorPoint.y - centralBodyCenter.y
            let fallbackLen = hypot(fallbackOutX, fallbackOutY)

            let ux: CGFloat
            let uy: CGFloat
            if dirLen > 1e-4 {
                ux = req.preferredOffsetDirection.dx / dirLen
                uy = req.preferredOffsetDirection.dy / dirLen
            } else if exclusionRadius > 0.0 && fallbackLen > 1e-3 {
                ux = fallbackOutX / fallbackLen
                uy = fallbackOutY / fallbackLen
            } else {
                ux = 0.0
                uy = -1.0
            }
            let tx = -uy
            let ty = ux

            let radialOffset: CGFloat = 24.0 + estHeight * 0.45
            var baseCenter = CGPoint(
                x: req.anchorPoint.x + ux * radialOffset,
                y: req.anchorPoint.y + uy * radialOffset
            )
            if exclusionRadius > 0.0 {
                baseCenter = pushCenterOutsideCircle(
                    baseCenter,
                    width: estWidth,
                    height: estHeight,
                    circleCenter: centralBodyCenter,
                    circleRadius: exclusionRadius,
                    fallbackDirection: CGVector(dx: ux, dy: uy)
                )
            }
            baseCenter = clampCenter(baseCenter, width: estWidth, height: estHeight, within: safeRect)

            var candidates: [CGPoint] = []
            candidates.reserveCapacity(32)

            // 1. 首选位置及沿偏好方向径向渐进外推
            let radialSteps: [CGFloat] = [0.0, 18.0, 38.0, 62.0]
            for rStep in radialSteps {
                candidates.append(CGPoint(x: baseCenter.x + ux * rStep, y: baseCenter.y + uy * rStep))
            }

            // 2. 沿垂直切向左右滑移（贴合轨道环绕避开箭头尖端与相邻标牌）
            let tangentSteps: [CGFloat] = [estWidth * 0.58, -estWidth * 0.58, estWidth * 0.96, -estWidth * 0.96]
            for tStep in tangentSteps {
                candidates.append(CGPoint(x: baseCenter.x + tx * tStep + ux * 10.0, y: baseCenter.y + ty * tStep + uy * 10.0))
            }

            // 3. 标准八邻域与正交偏移
            let gridOffsets: [(CGFloat, CGFloat)] = [
                (0.0, -(estHeight + 10.0)),
                (0.0, estHeight + 10.0),
                (estWidth * 0.72, 0.0),
                (-estWidth * 0.72, 0.0),
                (estWidth * 0.65, -(estHeight + 8.0)),
                (-estWidth * 0.65, -(estHeight + 8.0)),
                (estWidth * 0.65, estHeight + 8.0),
                (-estWidth * 0.65, estHeight + 8.0),
                (0.0, -(estHeight * 2.0 + 16.0)),
                (0.0, estHeight * 2.0 + 16.0)
            ]
            for (dx, dy) in gridOffsets {
                candidates.append(CGPoint(x: baseCenter.x + dx, y: baseCenter.y + dy))
            }

            // 4. 若处于主天体圆盘边缘极近轨（如 ISS 420 km），补充沿中心天体外环 12 点方位角候选点
            if exclusionRadius > 0.0 {
                let anchorAngle = atan2(req.anchorPoint.y - centralBodyCenter.y, req.anchorPoint.x - centralBodyCenter.x)
                let ringRadius = exclusionRadius + hypot(estWidth * 0.5, estHeight * 0.5) * 0.78
                for step in -6...6 {
                    let theta = anchorAngle + CGFloat(step) * (CGFloat.pi / 6.0)
                    candidates.append(
                        CGPoint(
                            x: centralBodyCenter.x + cos(theta) * ringRadius,
                            y: centralBodyCenter.y + sin(theta) * ringRadius
                        )
                    )
                }
            }

            var bestCenter = baseCenter
            var bestScore = CGFloat.greatestFiniteMagnitude

            for rawCandidate in candidates {
                var pushed = rawCandidate
                if exclusionRadius > 0.0 {
                    pushed = pushCenterOutsideCircle(
                        rawCandidate,
                        width: estWidth,
                        height: estHeight,
                        circleCenter: centralBodyCenter,
                        circleRadius: exclusionRadius,
                        fallbackDirection: CGVector(dx: ux, dy: uy)
                    )
                }
                let clamped = clampCenter(pushed, width: estWidth, height: estHeight, within: safeRect)
                let rect = rectCentered(at: clamped, width: estWidth, height: estHeight)

                let pillOverlap = totalOverlapArea(rect: rect, existing: placed)
                let avoidOverlap = totalAvoidOverlapArea(rect: rect, avoidRects: avoidRects)
                let bodyPenetration = circleRectPenetrationDepth(
                    rect: rect,
                    circleCenter: centralBodyCenter,
                    circleRadius: exclusionRadius
                )
                let bodyPenalty = bodyPenetration * max(estWidth, estHeight) * 28.0
                let distancePenalty = hypot(clamped.x - baseCenter.x, clamped.y - baseCenter.y) * 0.025
                let score = pillOverlap * 20.0 + avoidOverlap * 14.0 + bodyPenalty + distancePenalty

                if score < bestScore {
                    bestScore = score
                    bestCenter = clamped
                }
                if pillOverlap < 0.25 && avoidOverlap < 0.25 && bodyPenetration <= 0.0 && distancePenalty < 0.1 {
                    break
                }
            }

            let finalRect = rectCentered(at: bestCenter, width: estWidth, height: estHeight)
            placed.append(
                OrbitalCalloutPlacement(
                    id: req.id,
                    kind: req.kind,
                    title: req.title,
                    detail: req.detail,
                    anchorPoint: req.anchorPoint,
                    pillCenter: bestCenter,
                    pillRect: finalRect,
                    associatedNodeID: req.associatedNodeID
                )
            )
        }

        return placed
    }

    private static func clampCenter(
        _ center: CGPoint,
        width: CGFloat,
        height: CGFloat,
        within bounds: CGRect
    ) -> CGPoint {
        let halfW = width * 0.5
        let halfH = height * 0.5
        let minX = bounds.minX + halfW
        let maxX = max(minX, bounds.maxX - halfW)
        let minY = bounds.minY + halfH
        let maxY = max(minY, bounds.maxY - halfH)
        return CGPoint(
            x: min(maxX, max(minX, center.x)),
            y: min(maxY, max(minY, center.y))
        )
    }

    private static func rectCentered(at center: CGPoint, width: CGFloat, height: CGFloat) -> CGRect {
        CGRect(x: center.x - width * 0.5, y: center.y - height * 0.5, width: width, height: height)
    }

    private static func totalOverlapArea(rect: CGRect, existing: [OrbitalCalloutPlacement]) -> CGFloat {
        let padded = rect.insetBy(dx: -5.0, dy: -5.0)
        return existing.reduce(0.0) { acc, item in
            let intersection = padded.intersection(item.pillRect)
            guard !intersection.isNull else { return acc }
            return acc + intersection.width * intersection.height
        }
    }

    private static func totalAvoidOverlapArea(rect: CGRect, avoidRects: [CGRect]) -> CGFloat {
        guard !avoidRects.isEmpty else { return 0.0 }
        let padded = rect.insetBy(dx: -3.0, dy: -3.0)
        return avoidRects.reduce(0.0) { acc, avoid in
            let intersection = padded.intersection(avoid)
            guard !intersection.isNull else { return acc }
            return acc + intersection.width * intersection.height
        }
    }

    private static func circleRectPenetrationDepth(
        rect: CGRect,
        circleCenter: CGPoint,
        circleRadius: CGFloat
    ) -> CGFloat {
        guard circleRadius > 0.0 else { return 0.0 }
        let closestX = min(rect.maxX, max(rect.minX, circleCenter.x))
        let closestY = min(rect.maxY, max(rect.minY, circleCenter.y))
        let dist = hypot(closestX - circleCenter.x, closestY - circleCenter.y)
        return max(0.0, circleRadius - dist)
    }

    private static func pushCenterOutsideCircle(
        _ center: CGPoint,
        width: CGFloat,
        height: CGFloat,
        circleCenter: CGPoint,
        circleRadius: CGFloat,
        fallbackDirection: CGVector
    ) -> CGPoint {
        guard circleRadius > 0.0 else { return center }
        var current = center
        let dx0 = current.x - circleCenter.x
        let dy0 = current.y - circleCenter.y
        let len0 = hypot(dx0, dy0)
        let rx: CGFloat
        let ry: CGFloat
        if len0 > 1e-3 {
            rx = dx0 / len0
            ry = dy0 / len0
        } else {
            let fLen = hypot(fallbackDirection.dx, fallbackDirection.dy)
            rx = fLen > 1e-3 ? fallbackDirection.dx / fLen : 0.0
            ry = fLen > 1e-3 ? fallbackDirection.dy / fLen : -1.0
        }

        for _ in 0..<3 {
            let rect = rectCentered(at: current, width: width, height: height)
            let pen = circleRectPenetrationDepth(rect: rect, circleCenter: circleCenter, circleRadius: circleRadius)
            if pen <= 0.0 {
                break
            }
            let step = pen + 2.0
            current = CGPoint(x: current.x + rx * step, y: current.y + ry * step)
        }
        return current
    }
}

/// 【职责说明】：封装在轨道画布中预计算并缓存的 CR3BP 拉格朗日等势线网格及多级 Roche 零速度轮廓线段簇。
/// 【设计模式】：不可变等值线图层数据对象（Lagrange Overlay Model）。
/// 【设计原则】：遵循单一职责原则(SRP)，将网格计算与 60fps SwiftUI 绘制彻底分离。
public struct OrbitalLagrangeOverlayModel: Sendable, Equatable {
    /// 所属三体系统规范。
    public let system: LagrangeSystemSpec
    /// 完整有效势网格数据。
    public let grid: LagrangePotentialFieldGrid
    /// L1 临界喉道开启时的零速度轮廓线段（高能量级）。
    public let l1ContourSegments: [LagrangeContourSegment]
    /// L2 外侧开口临界零速度轮廓线段。
    public let l2ContourSegments: [LagrangeContourSegment]
    /// 外部高能包络（L3 级别）轮廓线段。
    public let l3ContourSegments: [LagrangeContourSegment]

    /// 【业务意图】：构建预计算的 CR3BP 拉格朗日叠加层模型实例。
    /// 【边界条件】：各等势轮廓线段簇允许为空，交由画布按需跳过。
    /// 【副作用说明】：无。
    public init(
        system: LagrangeSystemSpec,
        grid: LagrangePotentialFieldGrid,
        l1ContourSegments: [LagrangeContourSegment],
        l2ContourSegments: [LagrangeContourSegment],
        l3ContourSegments: [LagrangeContourSegment]
    ) {
        self.system = system
        self.grid = grid
        self.l1ContourSegments = l1ContourSegments
        self.l2ContourSegments = l2ContourSegments
        self.l3ContourSegments = l3ContourSegments
    }

    /// 【业务意图】：由 `LagrangePotentialFieldGrid` 经注入的 `OrbitalSimulationFacade` 等值线抽取闭包提取 L1、L2、L3 三个典型雅可比能级的零速度曲线轮廓。
    /// 【边界条件】：若平衡点缺失则安全降级为空线段集；严禁界面模型层直连底层 `LagrangePotentialAnalyzer`。
    /// 【副作用说明】：纯几何等值线抽取。
    public static func build(
        from grid: LagrangePotentialFieldGrid,
        contourExtractor: (_ grid: LagrangePotentialFieldGrid, _ jacobiLevelCJ: Double) -> [LagrangeContourSegment]
    ) -> OrbitalLagrangeOverlayModel {
        let l1CJ = grid.equilibriumPoints.first(where: { $0.kind == .l1 })?.jacobiConstantCJ ?? 3.2
        let l2CJ = grid.equilibriumPoints.first(where: { $0.kind == .l2 })?.jacobiConstantCJ ?? 3.18
        let l3CJ = grid.equilibriumPoints.first(where: { $0.kind == .l3 })?.jacobiConstantCJ ?? 3.02

        return OrbitalLagrangeOverlayModel(
            system: grid.system,
            grid: grid,
            l1ContourSegments: contourExtractor(grid, l1CJ + 0.04),
            l2ContourSegments: contourExtractor(grid, l2CJ),
            l3ContourSegments: contourExtractor(grid, l3CJ)
        )
    }

    /// 【业务意图】：将无量纲旋转坐标 `(x, y)` 按指定基准分离尺度转换为可叠加在画布中的物理二维坐标点（单位：$\mathrm{m}$）。
    /// 【边界条件】：在近地工作台内采用视觉缩放尺度，使 Earth-Moon L1..L5 等势线拓扑清晰包围中心天体而不溢出屏幕。
    /// 【副作用说明】：无。
    public func scaledWorldPoint(dimensionless: Vector2D, visualSeparationMeters: Double) -> Vector2D {
        Vector2D(
            x: dimensionless.x * visualSeparationMeters,
            y: dimensionless.y * visualSeparationMeters
        )
    }
}

/// 【职责说明】：对比展示当前任务参数下的经典霍曼转移、三脉冲双椭圆转移以及奥伯特深井点火能量收益。
/// 【设计模式】：复合动力学解析对比模型（Analytical Trade-off DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalManeuverComparisonModel: Sendable, Equatable {
    /// 起始半径（km）。
    public let initialRadiusKm: Double
    /// 目标半径（km）。
    public let targetRadiusKm: Double
    /// 半径比 $r_2 / r_1$。
    public let radiusRatio: Double
    /// 霍曼转移总 $\Delta v$（m/s）。
    public let hohmannDeltaVMps: Double
    /// 霍曼转移飞行时间（小时）。
    public let hohmannHours: Double
    /// 2× 目标远拱点下的三脉冲双椭圆总 $\Delta v$（m/s）。
    public let biEllipticDeltaVMps: Double
    /// 双椭圆相对霍曼节省的 $\Delta v$（正值代表双椭圆胜出，m/s）。
    public let biEllipticSavingsMps: Double
    /// 霍曼 vs 双椭圆文字结论摘要。
    public let transferRegimeSummary: String
    /// 深引力井（近拱点）与高轨（远拱点）执行当前顺行脉冲时的奥伯特能量比。
    public let oberthAnalysis: OberthEffectAnalysis?

    /// 【业务意图】：依据已由外观服务算好的双椭圆与奥伯特解析产物组装工作台对比报表模型，彻底遵守迪米特法则(LoD)。
    /// 【边界条件】：若解析方案缺失则以零基准与自然边界区间安全兜底。
    /// 【副作用说明】：纯结构体组装与英文摘要格式化。
    public static func make(
        initialRadiusMeters r1: Double,
        targetRadiusMeters r2: Double,
        biEllipticPlan: BiEllipticTransferPlan?,
        oberthAnalysis: OberthEffectAnalysis?
    ) -> OrbitalManeuverComparisonModel {
        let hDv = biEllipticPlan?.hohmannTotalDeltaVMetersPerSec ?? 0.0
        let hHours = (biEllipticPlan?.hohmannTransferTimeSeconds ?? 0.0) / 3_600.0
        let bDv = biEllipticPlan?.totalDeltaVMetersPerSec ?? 0.0
        let bSavings = biEllipticPlan?.deltaVSavingsVsHohmannMetersPerSec ?? 0.0

        let ratio = r2 / max(1.0, r1)
        let regimeSummary: String
        if ratio >= BiEllipticTransferPlan.universalAdvantageRadiusRatio {
            regimeSummary = String(format: "r2/r1 = %.2fx > 15.58: Bi-elliptic saves %.0f m/s over Hohmann.", ratio, max(0.0, bSavings))
        } else if ratio > BiEllipticTransferPlan.asymptoticCrossoverRadiusRatio {
            regimeSummary = String(format: "r2/r1 = %.2fx in crossover band (11.94–15.58): deep apoapsis wins.", ratio)
        } else {
            regimeSummary = String(format: "r2/r1 = %.2fx < 11.94: 2-burn Hohmann beats 3-burn bi-elliptic.", ratio)
        }

        return OrbitalManeuverComparisonModel(
            initialRadiusKm: r1 / 1_000.0,
            targetRadiusKm: r2 / 1_000.0,
            radiusRatio: ratio,
            hohmannDeltaVMps: hDv,
            hohmannHours: hHours,
            biEllipticDeltaVMps: bDv,
            biEllipticSavingsMps: bSavings,
            transferRegimeSummary: regimeSummary,
            oberthAnalysis: oberthAnalysis
        )
    }
}

/// 【职责说明】：封装通用兰伯特飞行时间扫频能耗曲线（Porkchop 剖面）中的单个只读评估点。
/// 【设计模式】：不可变扫频采样值对象（Sweep Sample DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 并发值安全规范。
public struct LambertSweepPoint: Sendable, Equatable, Identifiable {
    /// 采样序号标识。
    public let id: Int
    /// 给定转移飞行时间（单位：$\mathrm{min}$）。
    public let tofMinutes: Double
    /// 出发脉冲增量大小（$\mathrm{m/s}$）。
    public let departureDeltaV: Double
    /// 抵达圆化脉冲增量大小（$\mathrm{m/s}$）。
    public let arrivalDeltaV: Double
    /// 总脉冲增量之和（$\mathrm{m/s}$）。
    public let totalDeltaV: Double
    /// 对应转移圆锥曲线偏心率。
    public let eccentricity: Double

    /// 【业务意图】：构建兰伯特飞行时间扫频能耗样本点。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: Int,
        tofMinutes: Double,
        departureDeltaV: Double,
        arrivalDeltaV: Double,
        totalDeltaV: Double,
        eccentricity: Double
    ) {
        self.id = id
        self.tofMinutes = tofMinutes
        self.departureDeltaV = departureDeltaV
        self.arrivalDeltaV = arrivalDeltaV
        self.totalDeltaV = totalDeltaV
        self.eccentricity = eccentricity
    }
}

/// 【职责说明】：封装经 `OrbitalSimulationFacade` 求解后的兰伯特两点边值转移几何与矢量读数快照，供画布无计算渲染。
/// 【设计模式】：不可变几何评估快照 DTO（Evaluated Lambert Snapshot）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，将求解逻辑彻底移出 SwiftUI `View.body`。
public struct LambertEvaluatedModel: Sendable, Equatable {
    /// 普适变量兰伯特解。
    public let solution: LambertTransferSolution
    /// 出发点三维惯性位置矢量（$\mathrm{m}$）。
    public let departurePosMeters: Vector3D
    /// 抵达点三维惯性位置矢量（$\mathrm{m}$）。
    public let arrivalPosMeters: Vector3D
    /// 出发轨道基准圆速度矢量（$\mathrm{m/s}$）。
    public let circularDepartureVelMetersPerSec: Vector3D
    /// 抵达轨道基准圆速度矢量（$\mathrm{m/s}$）。
    public let circularArrivalVelMetersPerSec: Vector3D
    /// 出发脉冲矢量 $\Delta \mathbf{v}_1$（$\mathrm{m/s}$）。
    public let departureBurnVector: Vector3D
    /// 抵达圆化脉冲矢量 $\Delta \mathbf{v}_2$（$\mathrm{m/s}$）。
    public let arrivalBurnVector: Vector3D
    /// 采样完成的二维圆锥曲线转移弧顶点序列（$\mathrm{m}$）。
    public let transferArcPointsMeters: [Vector2D]
    /// 可恢复收敛异常英文消息（无错时为 `nil`）。
    public let errorMessage: String?

    /// 出发 $\Delta v_1$ 标量大小（$\mathrm{m/s}$）。
    public var departureDeltaVMps: Double { departureBurnVector.magnitude }
    /// 抵达 $\Delta v_2$ 标量大小（$\mathrm{m/s}$）。
    public var arrivalDeltaVMps: Double { arrivalBurnVector.magnitude }
    /// 双脉冲总 $\Delta v$（$\mathrm{m/s}$）。
    public var totalDeltaVMps: Double { departureDeltaVMps + arrivalDeltaVMps }

    /// 【业务意图】：构建兰伯特评估结果几何快照。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        solution: LambertTransferSolution,
        departurePosMeters: Vector3D,
        arrivalPosMeters: Vector3D,
        circularDepartureVelMetersPerSec: Vector3D,
        circularArrivalVelMetersPerSec: Vector3D,
        departureBurnVector: Vector3D,
        arrivalBurnVector: Vector3D,
        transferArcPointsMeters: [Vector2D],
        errorMessage: String?
    ) {
        self.solution = solution
        self.departurePosMeters = departurePosMeters
        self.arrivalPosMeters = arrivalPosMeters
        self.circularDepartureVelMetersPerSec = circularDepartureVelMetersPerSec
        self.circularArrivalVelMetersPerSec = circularArrivalVelMetersPerSec
        self.departureBurnVector = departureBurnVector
        self.arrivalBurnVector = arrivalBurnVector
        self.transferArcPointsMeters = transferArcPointsMeters
        self.errorMessage = errorMessage
    }
}

/// 【职责说明】：统一映射全部 12 节轨道与航天费曼课程（`ORB-01..06` 与 `SPC-01..06`）的 `LessonSimulationSeed` 为完整任务档案及辅助图层设置。
/// 【设计模式】：适配器与工厂映射器（Seed Adapter & Factory）。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，确保跨模块跳转时准确预装轨道与教学参数。
public enum OrbitalLessonSeedMapper {
    /// 【职责说明】：封装映射完成的初始工作台配置、关联教学目标提示以及默认打开的检视页签。
    /// 【设计模式】：适配器输出数据传输对象（Seed Mapping DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)与值类型不可变安全规范。
    public struct MappedLessonSeed: Sendable, Equatable {
        /// 构建好的轨道工作台初始状态。
        public let workbenchState: OrbitalWorkbenchState
        /// 推荐默认激活的功能页签。
        public let recommendedTab: OrbitalWorkbenchInspectorTab
        /// 推荐叠加的等面积扇区图层开关。
        public let showEqualAreaWedges: Bool
        /// 推荐叠加的拉格朗日点图层开关。
        public let showLagrangeOverlay: Bool
        /// 推荐对应的默认故障场景标识（如有）。
        public let linkedFaultScenarioID: String?

        /// 【业务意图】：构建课程种子映射产物。
        /// 【边界条件】：无。
        /// 【副作用说明】：无。
        public init(
            workbenchState: OrbitalWorkbenchState,
            recommendedTab: OrbitalWorkbenchInspectorTab,
            showEqualAreaWedges: Bool,
            showLagrangeOverlay: Bool,
            linkedFaultScenarioID: String?
        ) {
            self.workbenchState = workbenchState
            self.recommendedTab = recommendedTab
            self.showEqualAreaWedges = showEqualAreaWedges
            self.showLagrangeOverlay = showLagrangeOverlay
            self.linkedFaultScenarioID = linkedFaultScenarioID
        }
    }

    /// 【业务意图】：将任意课程种子与课程编码精确解析为可立即仿真的轨道任务配置与界面提示层状态。
    /// 【边界条件】：同时兼容 `MissionCatalogPresets` 内置 ID 与 `Module1`/`Module2` 课程自定义 `presetIdentifier`，未识别时优雅回退 ISS 基线；转移解析闭包由上层委托 `OrbitalSimulationFacade` 注入以遵守迪米特法则。
    /// 【副作用说明】：纯无状态映射计算。
    public static func map(
        seed: LessonSimulationSeed,
        lessonID: String,
        hohmannPlanner: (_ initialAltitudeMeters: Double, _ targetAltitudeMeters: Double) throws -> HohmannTransferPlan,
        biEllipticPlanner: (_ initialAltitudeMeters: Double, _ targetAltitudeMeters: Double, _ intermediateAltitudeMeters: Double) throws -> BiEllipticTransferPlan
    ) -> MappedLessonSeed {
        let key = seed.presetIdentifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let earthR = AstronomicalConstants.earthEquatorialRadiusMeters
        let earthMu = AstronomicalConstants.earthGravitationalParameterMu

        var baseDescriptor = MissionCatalogPresets.preset(id: key) ?? MissionCatalogPresets.issLowEarthOrbit
        var profile = baseDescriptor.profile
        var showVectors = true
        var showCalipers = true
        var showEnergy = false
        var showWedges = false
        var showLagrange = false
        var recommendedTab: OrbitalWorkbenchInspectorTab = .maneuver
        var linkedFaultID: String?
        var scrubber = 0.25

        switch key {
        case "iss_circular_freefall", "iss_microgravity_freefall":
            baseDescriptor = MissionCatalogPresets.issLowEarthOrbit
            profile = baseDescriptor.profile
            profile.burnNodes = [
                ManeuverBurnNode(label: "Trim Orbit Burn", triggerEpochSeconds: 1_200.0, deltaVProgradeMetersPerSec: 0.0)
            ]
            showVectors = true
            showCalipers = true
            linkedFaultID = OrbitalFaultCatalog.invertedPeriapsisSpeed.id

        case "molniya_equal_areas":
            baseDescriptor = MissionCatalogPresets.molniyaTwelveHourElliptical
            profile = baseDescriptor.profile
            if let ecc = seed.initialParameters["eccentricity"], ecc > 0.01 && ecc < 0.95 {
                profile.initialElements.eccentricity = ecc
            }
            profile.burnNodes = [
                ManeuverBurnNode(label: "Perigee Trim", triggerEpochSeconds: 0.0, deltaVProgradeMetersPerSec: 0.0)
            ]
            showWedges = true
            showCalipers = true
            scrubber = 0.12
            linkedFaultID = OrbitalFaultCatalog.invertedPeriapsisSpeed.id

        case "leo_meo_geo_visviva":
            baseDescriptor = MissionCatalogPresets.leoToGeoHohmann
            profile = baseDescriptor.profile
            showEnergy = true
            recommendedTab = .stagingEnergy
            scrubber = 0.65
            linkedFaultID = OrbitalFaultCatalog.solarMuUnitCorruption.id

        case "escape_parabolic_threshold":
            let r400 = earthR + (seed.initialParameters["altitudeKm"] ?? 400.0) * 1_000.0
            let escapeKick = 3_240.0
            profile = MissionProfile(
                name: "400 km Parabolic Escape Threshold",
                centralBodyID: "earth",
                spacecraftName: "Escape Pathfinder",
                initialElements: OrbitalElements(
                    semiMajorAxisMeters: r400,
                    eccentricity: 0.001,
                    inclinationRad: AngleHelper.degreesToRadians(28.5),
                    longitudeOfAscendingNodeRad: 0.0,
                    argumentOfPeriapsisRad: 0.0,
                    meanAnomalyAtEpochRad: 0.0,
                    gravitationalParameterMu: earthMu
                ),
                burnNodes: [
                    ManeuverBurnNode(label: "Perigee Escape Injection", triggerEpochSeconds: 320.0, deltaVProgradeMetersPerSec: escapeKick)
                ],
                simulationDurationSeconds: 14_400.0,
                integratorKind: .yoshidaSymplectic4,
                rocketBudget: MissionCatalogPresets.transMarsInjection.profile.rocketBudget
            )
            showEnergy = true
            scrubber = 0.35
            linkedFaultID = OrbitalFaultCatalog.highAltitudeOberthMistake.id

        case "lagrange_l2_roche_balance":
            baseDescriptor = MissionCatalogPresets.gpsMeoConstellation
            profile = baseDescriptor.profile
            profile.name = "Lagrange & Tidal Equilibrium"
            profile.burnNodes = [
                ManeuverBurnNode(label: "Halo Station-Keeping", triggerEpochSeconds: 4_500.0, deltaVProgradeMetersPerSec: 12.0)
            ]
            showLagrange = true
            showCalipers = true
            scrubber = 0.30

        case "hohmann_leo_to_geo":
            baseDescriptor = MissionCatalogPresets.leoToGeoHohmann
            profile = baseDescriptor.profile
            let altInit = (seed.initialParameters["initialAltitudeKm"] ?? 400.0) * 1_000.0
            let altTarget = (seed.initialParameters["targetAltitudeKm"] ?? 35_786.0) * 1_000.0
            let rInit = earthR + altInit
            do {
                let plan = try hohmannPlanner(altInit, altTarget)
                profile.initialElements.semiMajorAxisMeters = rInit
                profile.burnNodes = plan.burnNodes(startingAtEpochSeconds: 450.0)
                profile.simulationDurationSeconds = 900.0 + plan.transferTimeSeconds + 16_000.0
            } catch {
                // 保持默认预设轨道参数以确保种子加载稳健回退
            }
            scrubber = 0.55

        case "orbital_phasing_rendezvous":
            baseDescriptor = MissionCatalogPresets.phasingRendezvousCatchUp
            profile = baseDescriptor.profile
            let r420 = earthR + (seed.initialParameters["altitudeKm"] ?? 420.0) * 1_000.0
            profile.initialElements.semiMajorAxisMeters = r420
            let dvPhase = seed.initialParameters["phasingBurnMPerS"] ?? -22.0
            profile.burnNodes = [
                ManeuverBurnNode(label: "Retrograde Phasing Burn", triggerEpochSeconds: 400.0, deltaVProgradeMetersPerSec: dvPhase),
                ManeuverBurnNode(label: "Rendezvous Circularize", triggerEpochSeconds: 9_200.0, deltaVProgradeMetersPerSec: -dvPhase)
            ]
            profile.simulationDurationSeconds = 11_500.0
            scrubber = 0.35
            linkedFaultID = OrbitalFaultCatalog.progradePhasingMistake.id

        case "bielliptic_vs_hohmann_15x":
            baseDescriptor = MissionCatalogPresets.biEllipticTwentyXTransfer
            profile = baseDescriptor.profile
            let r1 = (seed.initialParameters["r1Km"] ?? 7_000.0) * 1_000.0
            let r2 = (seed.initialParameters["r2Km"] ?? 105_000.0) * 1_000.0
            let rb = (seed.initialParameters["intermediateApoapsisKm"] ?? 350_000.0) * 1_000.0
            do {
                let plan = try biEllipticPlanner(r1 - earthR, r2 - earthR, rb - earthR)
                profile.initialElements.semiMajorAxisMeters = r1
                profile.burnNodes = plan.burnNodes(startingAtEpochSeconds: 300.0)
                profile.simulationDurationSeconds = 600.0 + plan.totalTransferTimeSeconds
            } catch {
                // 保持双椭圆默认基准参数以避免非法边界阻断课程跳转
            }
            scrubber = 0.42
            linkedFaultID = OrbitalFaultCatalog.subCrossoverBiEllipticFault.id

        case "oberth_perigee_kick":
            let rp = (seed.initialParameters["periapsisRadiusKm"] ?? 6_700.0) * 1_000.0
            let ra = (seed.initialParameters["apoapsisRadiusKm"] ?? 70_000.0) * 1_000.0
            let sma = 0.5 * (rp + ra)
            let ecc = (ra - rp) / (ra + rp)
            let burnDv = seed.initialParameters["burnDeltaVMPerS"] ?? 1_500.0
            profile = MissionProfile(
                name: "Oberth Deep-Well Perigee Kick",
                centralBodyID: "earth",
                spacecraftName: "Oberth Deep-Space Probe",
                initialElements: OrbitalElements(
                    semiMajorAxisMeters: sma,
                    eccentricity: ecc,
                    inclinationRad: AngleHelper.degreesToRadians(18.0),
                    longitudeOfAscendingNodeRad: 0.0,
                    argumentOfPeriapsisRad: 0.0,
                    meanAnomalyAtEpochRad: 0.0,
                    gravitationalParameterMu: earthMu
                ),
                burnNodes: [
                    ManeuverBurnNode(label: "Perigee Oberth Kick", triggerEpochSeconds: 180.0, deltaVProgradeMetersPerSec: burnDv)
                ],
                simulationDurationSeconds: 56_000.0,
                integratorKind: .yoshidaSymplectic4,
                rocketBudget: MissionCatalogPresets.transMarsInjection.profile.rocketBudget
            )
            showEnergy = true
            showWedges = true
            scrubber = 0.25
            linkedFaultID = OrbitalFaultCatalog.highAltitudeOberthMistake.id

        case "super_synchronous_plane_change":
            baseDescriptor = MissionCatalogPresets.gtoInclinationDogleg
            profile = baseDescriptor.profile
            scrubber = 0.52
            linkedFaultID = OrbitalFaultCatalog.sunSyncInclinationSignFault.id

        case "two_stage_gravity_assist":
            baseDescriptor = MissionCatalogPresets.voyagerJupiterGravityAssist
            profile = baseDescriptor.profile
            recommendedTab = .stagingEnergy
            scrubber = 0.48
            linkedFaultID = OrbitalFaultCatalog.tsiolkovskyMissingG0Fault.id

        default:
            profile = baseDescriptor.profile
        }

        // 依据课程 ID 补充特定推荐视觉配置
        let upperLesson = lessonID.uppercased()
        if upperLesson == "ORB-02" {
            showWedges = true
        } else if upperLesson == "ORB-06" {
            showLagrange = true
        } else if upperLesson == "SPC-06" {
            recommendedTab = .stagingEnergy
        }

        let state = OrbitalWorkbenchState(
            selectedBodyID: profile.centralBodyID,
            missionProfile: profile,
            scrubberFraction: scrubber,
            showVelocityVectors: showVectors,
            showApsisCalipers: showCalipers,
            showEnergyDiagnostics: showEnergy,
            activeFaultID: nil
        )
        return MappedLessonSeed(
            workbenchState: state,
            recommendedTab: recommendedTab,
            showEqualAreaWedges: showWedges,
            showLagrangeOverlay: showLagrange,
            linkedFaultScenarioID: linkedFaultID
        )
    }

    /// 【业务意图】：将 8 个标准 `OrbitalFaultCatalog` 场景精准映射至对应费曼教学课程编码，实现“故障排查 -> 费曼复述”闭环。
    /// 【边界条件】：未命中特定编号时安全回退 `"ORB-01"`。
    /// 【副作用说明】：无。
    public static func linkedLessonID(forFaultScenarioID faultID: String) -> String {
        switch faultID.uppercased() {
        case OrbitalFaultCatalog.invertedPeriapsisSpeed.id: return "ORB-02"
        case OrbitalFaultCatalog.progradePhasingMistake.id: return "SPC-02"
        case OrbitalFaultCatalog.highAltitudeOberthMistake.id: return "SPC-04"
        case OrbitalFaultCatalog.solarMuUnitCorruption.id: return "ORB-03"
        case OrbitalFaultCatalog.sunSyncInclinationSignFault.id: return "SPC-05"
        case OrbitalFaultCatalog.tsiolkovskyMissingG0Fault.id: return "SPC-06"
        case OrbitalFaultCatalog.subCrossoverBiEllipticFault.id: return "SPC-03"
        case OrbitalFaultCatalog.nonSymplecticEnergyDriftFault.id: return "ORB-02"
        default: return "ORB-01"
        }
    }
}

/// 【职责说明】：集中封装轨道力学与航天工程数值的标准化纯英文格式化工具（高度、速度、能量、历元时间与科学计数法漂移）。
/// 【设计模式】：静态格式化工具命名空间（Stateless Formatter Utility）。
/// 【设计原则】：遵循 DRY 与单一职责原则(SRP)，消除各 UI 组件间重复的千分位与单位切换代码。
public enum OrbitalFormattingHelpers {
    private static let integerFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    /// 【业务意图】：将实数四舍五入为带千分位分隔符的英文整数串。
    /// 【边界条件】：非有限数安全返回 `"0"`。
    /// 【副作用说明】：无。
    public static func groupedInteger(_ value: Double) -> String {
        guard value.isFinite else { return "0" }
        return integerFormatter.string(from: NSNumber(value: value.rounded())) ?? String(Int(value.rounded()))
    }

    /// 【业务意图】：根据尺度自动切换米/千米/百万千米/天文单位格式化轨道高度或距离。
    /// 【边界条件】：兼容负海拔（地下撞击轨道）和极远星际尺度。
    /// 【副作用说明】：无。
    public static func formatAltitude(_ meters: Double, centralBodyID: String = "earth") -> (value: String, unit: String) {
        guard meters.isFinite else { return ("—", "km") }
        if centralBodyID.lowercased() == "sun" || abs(meters) > 5.0e10 {
            let au = meters / AstronomicalConstants.astronomicalUnitMeters
            return (String(format: "%.3f", au), "AU")
        }
        let km = meters / 1_000.0
        if abs(km) >= 1_000_000.0 {
            return (String(format: "%.2f", km / 1_000_000.0), "M km")
        }
        if abs(km) >= 100.0 {
            return (groupedInteger(km), "km")
        }
        return (String(format: "%.1f", km), "km")
    }

    /// 【业务意图】：格式化瞬时轨道速度（自动在 `m/s` 与 `km/s` 间保持清晰可读精度）。
    /// 【边界条件】：非有限值安全返回 `"0.00"`。
    /// 【副作用说明】：无。
    public static func formatSpeed(_ metersPerSec: Double, preferKilometersPerSec: Bool = true) -> (value: String, unit: String) {
        guard metersPerSec.isFinite else { return ("0.00", "km/s") }
        if preferKilometersPerSec && abs(metersPerSec) >= 500.0 {
            return (String(format: "%.2f", metersPerSec / 1_000.0), "km/s")
        }
        return (groupedInteger(metersPerSec), "m/s")
    }

    /// 【业务意图】：格式化带符号 $\Delta v$ 脉冲矢量分量（如 `"+2,398 m/s"` 或 `"-22.0 m/s"`）。
    /// 【边界条件】：接近零的数值统一归零展示避免 `-0.0`。
    /// 【副作用说明】：无。
    public static func formatSignedDeltaV(_ deltaVMps: Double) -> String {
        guard deltaVMps.isFinite else { return "0 m/s" }
        if abs(deltaVMps) < 0.05 { return "0 m/s" }
        let sign = deltaVMps > 0 ? "+" : "-"
        let mag = abs(deltaVMps)
        if mag >= 100.0 {
            return "\(sign)\(groupedInteger(mag)) m/s"
        }
        return String(format: "%@%.1f m/s", sign, mag)
    }

    /// 【业务意图】：将比机械能（$\mathrm{J/kg}$）格式化为紧凑的航天工程单位 $\mathrm{MJ/kg}$。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public static func formatSpecificEnergy(_ joulesPerKg: Double) -> (value: String, unit: String) {
        guard joulesPerKg.isFinite else { return ("0.00", "MJ/kg") }
        let mj = joulesPerKg / 1_000_000.0
        return (String(format: "%+.2f", mj), "MJ/kg")
    }

    /// 【业务意图】：将相对数值漂移（能量或角动量误差）格式化为清晰科学计数法字符串。
    /// 【边界条件】：极小误差 `< 1e-15` 统一标注 `"< 1e-15"`。
    /// 【副作用说明】：无。
    public static func formatScientificDrift(_ relativeDrift: Double) -> String {
        guard relativeDrift.isFinite else { return "N/A" }
        if relativeDrift < 1e-15 { return "< 1e-15" }
        return String(format: "%.2e", relativeDrift)
    }

    /// 【业务意图】：将秒数时长智能格式化为易读的航天任务时间（`mm:ss`、`hh mm` 或 `days`）。
    /// 【边界条件】：负时间钳制为 `0s`。
    /// 【副作用说明】：无。
    public static func formatDuration(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds > 0.0 else { return "0s" }
        if seconds < 120.0 {
            return String(format: "%.0fs", seconds)
        }
        if seconds < 3_600.0 {
            let mins = Int(seconds / 60.0)
            let secs = Int(seconds.truncatingRemainder(dividingBy: 60.0))
            return String(format: "%dm %02ds", mins, secs)
        }
        if seconds < 172_800.0 {
            let hours = Int(seconds / 3_600.0)
            let mins = Int((seconds.truncatingRemainder(dividingBy: 3_600.0)) / 60.0)
            return String(format: "%dh %02dm", hours, mins)
        }
        let days = seconds / 86_400.0
        return String(format: "%.1f d", days)
    }
}

/// 【职责说明】：描述流体与刚体卫星围绕主天体公转时的潮汐洛希撕裂极限半径及环系形成区模型（对应 `ORB-06` 课程）。
/// 【设计模式】：无状态天体潮汐平衡值对象（Roche Limit Snapshot DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalRocheBalanceSnapshot: Sendable, Equatable {
    /// 主天体名称。
    public let primaryName: String
    /// 主天体平均密度（$\mathrm{g/cm^3}$）。
    public let primaryDensityGPerCm3: Double
    /// 伴星/卫星平均密度（$\mathrm{g/cm^3}$）。
    public let satelliteDensityGPerCm3: Double
    /// 刚体岩石极限（约 $1.26 R_M (\rho_M / \rho_m)^{1/3}$）倍主天体半径。
    public let rigidRocheMultiple: Double
    /// 流体冰质极限（约 $2.44 R_M (\rho_M / \rho_m)^{1/3}$）倍主天体半径。
    public let fluidRocheMultiple: Double
    /// 当前轨道近拱点相对主天体半径倍率 $r_p / R_M$。
    public let currentPeriapsisMultiple: Double
    /// 流体制是否面临潮汐瓦解风险。
    public let isInsideFluidRocheZone: Bool
    /// 刚体制是否面临完全碎裂风险。
    public let isInsideRigidRocheZone: Bool

    /// 【业务意图】：使用由外观服务算好的洛希潮汐极限评估数值构造只读快照对象。
    /// 【边界条件】：所有密度及半径倍率应经上层验证为有限数值。
    /// 【副作用说明】：无。
    public init(
        primaryName: String,
        primaryDensityGPerCm3: Double,
        satelliteDensityGPerCm3: Double,
        rigidRocheMultiple: Double,
        fluidRocheMultiple: Double,
        currentPeriapsisMultiple: Double,
        isInsideFluidRocheZone: Bool,
        isInsideRigidRocheZone: Bool
    ) {
        self.primaryName = primaryName
        self.primaryDensityGPerCm3 = primaryDensityGPerCm3
        self.satelliteDensityGPerCm3 = satelliteDensityGPerCm3
        self.rigidRocheMultiple = rigidRocheMultiple
        self.fluidRocheMultiple = fluidRocheMultiple
        self.currentPeriapsisMultiple = currentPeriapsisMultiple
        self.isInsideFluidRocheZone = isInsideFluidRocheZone
        self.isInsideRigidRocheZone = isInsideRigidRocheZone
    }

    /// 【业务意图】：通过外部注入的 `OrbitalSimulationFacade.evaluateRocheLimitBalance` 求值闭包计算流体制与刚体制洛希极限，彻底遵循迪米特法则并杜绝界面模型重复物理算式。
    /// 【边界条件】：密度限制和几何安全边界由 `OrbitalSimulationFacade` 统一保证。
    /// 【副作用说明】：纯结构体组装，无副作用。
    public static func evaluate(
        primaryBody: OrbitalBody,
        periapsisRadiusMeters: Double,
        satelliteDensityGPerCm3: Double,
        rocheEvaluator: (
            _ primaryMassKg: Double,
            _ primaryRadiusMeters: Double,
            _ periapsisRadiusMeters: Double,
            _ satelliteDensityGPerCm3: Double
        ) -> (
            primaryDensityGPerCm3: Double,
            clampedSatelliteDensityGPerCm3: Double,
            rigidRocheMultiple: Double,
            fluidRocheMultiple: Double,
            currentPeriapsisMultiple: Double
        )
    ) -> OrbitalRocheBalanceSnapshot {
        let balance = rocheEvaluator(
            primaryBody.massKg,
            primaryBody.equatorialRadiusMeters,
            periapsisRadiusMeters,
            satelliteDensityGPerCm3
        )

        return OrbitalRocheBalanceSnapshot(
            primaryName: primaryBody.name,
            primaryDensityGPerCm3: balance.primaryDensityGPerCm3,
            satelliteDensityGPerCm3: balance.clampedSatelliteDensityGPerCm3,
            rigidRocheMultiple: balance.rigidRocheMultiple,
            fluidRocheMultiple: balance.fluidRocheMultiple,
            currentPeriapsisMultiple: balance.currentPeriapsisMultiple,
            isInsideFluidRocheZone: balance.currentPeriapsisMultiple < balance.fluidRocheMultiple,
            isInsideRigidRocheZone: balance.currentPeriapsisMultiple < balance.rigidRocheMultiple
        )
    }
}
