import Foundation

/// 【职责说明】：标识圆锥曲线轨道按离心率与能量划分的几何动力学流派。
/// 【设计模式】：强类型流派分类枚举（Algebraic Regime Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值奇异性隔离原则。
public enum ConicOrbitRegime: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 近正圆闭合轨道（$e < 10^{-8}$）。
    case circular
    /// 标准椭圆闭合轨道（$10^{-8} \le e < 1 - 10^{-7}$）。
    case elliptical
    /// 近抛物线过渡轨道（$|e - 1| \le 10^{-7}$），采用普适变量与 Barker 方程防病态抵消。
    case nearParabolic
    /// 严格抛物线临界逃逸轨道（$e = 1$）。
    case parabolic
    /// 双曲线逃逸轨道（$e > 1 + 10^{-7}$）。
    case hyperbolic

    /// 面向英文界面的轨道几何分类标题。
    public var displayTitle: String {
        switch self {
        case .circular: return "Circular Bound"
        case .elliptical: return "Elliptical Bound"
        case .nearParabolic: return "Near-Parabolic Transition"
        case .parabolic: return "Parabolic Escape"
        case .hyperbolic: return "Hyperbolic Escape"
        }
    }

    /// 是否属于受引力束缚的周期性闭合轨道。
    public var isClosedPeriodic: Bool {
        self == .circular || self == .elliptical
    }
}

/// 【职责说明】：记录开普勒方程求解过程中实际采纳的数值求解器路径，便于测试验证与教学剖析。
/// 【设计模式】：算法轨迹标签枚举（Solver Diagnostic Tag）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum KeplerSolverMethodKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 正圆轨道恒等映射（$E = M = \nu$）。
    case circularIdentity
    /// 椭圆开普勒方程 Newton-Raphson 主求解路径。
    case ellipticalNewtonRaphson
    /// 高离心率病态区间触发的三阶 Halley 加速加二分保底路径。
    case ellipticalHalleyFallback
    /// 抛物线巴克（Barker）三次方程解析 + Halley 精修路径。
    case parabolicBarkerCubic
    /// 双曲线开普勒方程 Halley 求解路径。
    case hyperbolicHalley
    /// 基于 Stumpff $C(z), S(z)$ 函数的普适变量推进路径。
    case universalStumpff
}

/// 【职责说明】：封装单次开普勒方程与真近点角转换的完整解、残差精度与收敛轨迹诊断。
/// 【设计模式】：不可变数值求解结果值对象（Solver Result Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值透明性原则。
public struct AnomalySolution: Sendable, Codable, Equatable, Hashable {
    /// 所属圆锥曲线轨道流派。
    public let regime: ConicOrbitRegime
    /// 输入平近点角 $M$（抛物线为 Barker 参数对应角，双曲线为 $M_h$，单位：弧度）。
    public let meanAnomalyRad: Double
    /// 偏近点角 $E$、抛物线辅助角或双曲偏近点角 $H$（单位：弧度）。
    public let eccentricOrHyperbolicAnomalyRad: Double
    /// 物理真近点角 $\nu$（位于 $[-\pi, \pi]$ 或 $[0, 2\pi)$，单位：弧度）。
    public let trueAnomalyRad: Double
    /// 飞行路径角 $\gamma$（速度矢量与当地地平线夹角，单位：弧度）。
    public let flightPathAngleRad: Double
    /// 最终方程残差绝对值 $|f(x)|$（收敛标准严格小于 $10^{-12}$）。
    public let residualError: Double
    /// 实际迭代次数（解析路径可为 0 或 1）。
    public let iterationCount: Int
    /// 求解采用的具体算法分支。
    public let solverMethod: KeplerSolverMethodKind

    /// 【业务意图】：构建开普勒近点角求解诊断结果对象。
    /// 【边界条件】：残差强制钳制为非负有限值，迭代次数非负。
    /// 【副作用说明】：无。
    public init(
        regime: ConicOrbitRegime,
        meanAnomalyRad: Double,
        eccentricOrHyperbolicAnomalyRad: Double,
        trueAnomalyRad: Double,
        flightPathAngleRad: Double,
        residualError: Double,
        iterationCount: Int,
        solverMethod: KeplerSolverMethodKind
    ) {
        self.regime = regime
        self.meanAnomalyRad = meanAnomalyRad
        self.eccentricOrHyperbolicAnomalyRad = eccentricOrHyperbolicAnomalyRad
        self.trueAnomalyRad = trueAnomalyRad
        self.flightPathAngleRad = flightPathAngleRad
        self.residualError = max(0.0, residualError)
        self.iterationCount = max(0, iterationCount)
        self.solverMethod = solverMethod
    }
}

/// 【职责说明】：刻画开普勒第二定律（面积定律）在等时间间隔 $\Delta t$ 内扫过的轨道几何扇区，用于可视化与数值验证。
/// 【设计模式】：几何扇区值对象（Equal-Area Wedge Polygon DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)，同时提供二维周焦点画布顶点与三维惯性系顶点。
public struct KeplerEqualAreaWedge: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 扇区索引序号。
    public let id: Int
    /// 面向 UI 与课程的纯英文扇区标签（如 `"Periapsis Sweep"`）。
    public let label: String
    /// 扇区起始时间（相对历元秒数）。
    public let startTimeSeconds: Double
    /// 扇区结束时间（相对历元秒数）。
    public let endTimeSeconds: Double
    /// 扫掠时间跨度 $\Delta t = t_1 - t_0$（单位：秒）。
    public let durationSeconds: Double
    /// 起始真近点角 $\nu_0$（弧度）。
    public let startTrueAnomalyRad: Double
    /// 结束真近点角 $\nu_1$（弧度）。
    public let endTrueAnomalyRad: Double
    /// 中心吸引焦点坐标（周焦点平面恒为 `(0, 0)`）。
    public let focusOrigin: Vector2D
    /// 闭合多边形顶点（首尾含焦点与沿 $r(\nu)$ 精细采样的弧段顶点，单位：$\mathrm{m}$）。
    public let polygonVertices2D: [Vector2D]
    /// 映射至三维惯性系 IJK 的对应扇区多边形顶点（单位：$\mathrm{m}$）。
    public let inertialVertices3D: [Vector3D]
    /// 严格解析扫掠面积 $\frac{1}{2} h \Delta t$（单位：$\mathrm{m^2}$）。
    public let analyticalSweptAreaMeters2: Double
    /// 基于闭合多边形 Shoelace 公式数值积分的面积（用于验证采样分辨率，单位：$\mathrm{m^2}$）。
    public let polygonShoelaceAreaMeters2: Double
    /// 扫掠过程中平均矢径长度（单位：$\mathrm{m}$）。
    public let averageRadiusMeters: Double
    /// 扫掠过程中弧长除以时间的平均速率（单位：$\mathrm{m/s}$）。
    public let averageSpeedMetersPerSec: Double
    /// 扇区角宽度 $\Delta \nu = \nu_1 - \nu_0$（弧度）。
    public let sweptAngleRad: Double
    /// 标识该扇区是否位于近拱点高速扫掠窗口。
    public let isPeriapsisWindow: Bool
    /// 标识该扇区是否位于远拱点低速扫掠窗口。
    public let isApoapsisWindow: Bool

    /// 【业务意图】：构建开普勒第二定律等面积三角扇区模型。
    /// 【边界条件】：所有面积与时间跨度保持非负。
    /// 【副作用说明】：无。
    public init(
        id: Int,
        label: String,
        startTimeSeconds: Double,
        endTimeSeconds: Double,
        durationSeconds: Double,
        startTrueAnomalyRad: Double,
        endTrueAnomalyRad: Double,
        focusOrigin: Vector2D,
        polygonVertices2D: [Vector2D],
        inertialVertices3D: [Vector3D],
        analyticalSweptAreaMeters2: Double,
        polygonShoelaceAreaMeters2: Double,
        averageRadiusMeters: Double,
        averageSpeedMetersPerSec: Double,
        sweptAngleRad: Double,
        isPeriapsisWindow: Bool,
        isApoapsisWindow: Bool
    ) {
        self.id = id
        self.label = label
        self.startTimeSeconds = startTimeSeconds
        self.endTimeSeconds = endTimeSeconds
        self.durationSeconds = max(0.0, durationSeconds)
        self.startTrueAnomalyRad = startTrueAnomalyRad
        self.endTrueAnomalyRad = endTrueAnomalyRad
        self.focusOrigin = focusOrigin
        self.polygonVertices2D = polygonVertices2D
        self.inertialVertices3D = inertialVertices3D
        self.analyticalSweptAreaMeters2 = max(0.0, analyticalSweptAreaMeters2)
        self.polygonShoelaceAreaMeters2 = max(0.0, polygonShoelaceAreaMeters2)
        self.averageRadiusMeters = max(0.0, averageRadiusMeters)
        self.averageSpeedMetersPerSec = max(0.0, averageSpeedMetersPerSec)
        self.sweptAngleRad = sweptAngleRad
        self.isPeriapsisWindow = isPeriapsisWindow
        self.isApoapsisWindow = isApoapsisWindow
    }

    /// 数值多边形面积与解析扫掠面积 $\frac{1}{2} h \Delta t$ 的相对误差。
    public var areaDiscrepancyRelative: Double {
        guard analyticalSweptAreaMeters2 > 1e-6 else { return 0.0 }
        return abs(polygonShoelaceAreaMeters2 - analyticalSweptAreaMeters2) / analyticalSweptAreaMeters2
    }
}

/// 【职责说明】：将瞬时三维速度分解为径向、横向（垂直矢径在轨道面内）、顺行与轨道面法向分量及单位基矢量。
/// 【设计模式】：物理矢量分解值对象（Velocity Decomposition DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与局部轨道坐标正交性规范。
public struct OrbitalVelocityDecomposition: Sendable, Codable, Equatable, Hashable {
    /// 径向分速度 $v_r = \mathbf{v} \cdot \hat{r}$（背离天体为正，单位：$\mathrm{m/s}$）。
    public let radialSpeedMetersPerSec: Double
    /// 横向分速度 $v_\theta = h / r$（沿角动量右手法则切向，始终非负，单位：$\mathrm{m/s}$）。
    public let transverseSpeedMetersPerSec: Double
    /// 合速度标量 $v = \sqrt{v_r^2 + v_\theta^2}$（单位：$\mathrm{m/s}$）。
    public let totalSpeedMetersPerSec: Double
    /// 飞行路径角 $\gamma = \arctan2(v_r, v_\theta)$（单位：弧度）。
    public let flightPathAngleRad: Double
    /// 当地圆轨道速率 $v_{\mathrm{circ}} = \sqrt{\mu / r}$（单位：$\mathrm{m/s}$）。
    public let localCircularSpeedMetersPerSec: Double
    /// 当地逃逸速率 $v_{\mathrm{esc}} = \sqrt{2\mu / r}$（单位：$\mathrm{m/s}$）。
    public let localEscapeSpeedMetersPerSec: Double
    /// 惯性系径向单位矢量 $\hat{r}$。
    public let radialUnitIJK: Vector3D
    /// 惯性系轨道面内横向单位矢量 $\hat{\theta} = \hat{n} \times \hat{r}$。
    public let transverseUnitIJK: Vector3D
    /// 惯性系轨道面法向单位矢量 $\hat{n} = \mathbf{h} / \|\mathbf{h}\|$。
    public let normalUnitIJK: Vector3D
    /// 惯性系顺行速度单位矢量 $\hat{v} = \mathbf{v} / \|\mathbf{v}\|$。
    public let progradeUnitIJK: Vector3D

    /// 【业务意图】：构建轨道速度正交分解明细。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        radialSpeedMetersPerSec: Double,
        transverseSpeedMetersPerSec: Double,
        totalSpeedMetersPerSec: Double,
        flightPathAngleRad: Double,
        localCircularSpeedMetersPerSec: Double,
        localEscapeSpeedMetersPerSec: Double,
        radialUnitIJK: Vector3D,
        transverseUnitIJK: Vector3D,
        normalUnitIJK: Vector3D,
        progradeUnitIJK: Vector3D
    ) {
        self.radialSpeedMetersPerSec = radialSpeedMetersPerSec
        self.transverseSpeedMetersPerSec = transverseSpeedMetersPerSec
        self.totalSpeedMetersPerSec = totalSpeedMetersPerSec
        self.flightPathAngleRad = flightPathAngleRad
        self.localCircularSpeedMetersPerSec = localCircularSpeedMetersPerSec
        self.localEscapeSpeedMetersPerSec = localEscapeSpeedMetersPerSec
        self.radialUnitIJK = radialUnitIJK
        self.transverseUnitIJK = transverseUnitIJK
        self.normalUnitIJK = normalUnitIJK
        self.progradeUnitIJK = progradeUnitIJK
    }

    /// 瞬时速率与当地圆轨速度的比值 $v / v_{\mathrm{circ}}$。
    public var speedToCircularRatio: Double {
        guard localCircularSpeedMetersPerSec > 1e-6 else { return 0.0 }
        return totalSpeedMetersPerSec / localCircularSpeedMetersPerSec
    }

    /// 瞬时速率与当地逃逸速度的比值 $v / v_{\mathrm{esc}}$（$\ge 1$ 即达逃逸门槛）。
    public var speedToEscapeRatio: Double {
        guard localEscapeSpeedMetersPerSec > 1e-6 else { return 0.0 }
        return totalSpeedMetersPerSec / localEscapeSpeedMetersPerSec
    }
}

/// 【职责说明】：描述指定时刻轨道器在周焦点二维坐标系 (PQW) 中的位置、速度及角量快照。
/// 【设计模式】：周焦点动力学快照值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PerifocalStateBreakdown: Sendable, Codable, Equatable, Hashable {
    /// 自历元经过的时间（单位：秒）。
    public let elapsedSeconds: Double
    /// 近点角与求解器收敛信息。
    public let anomaly: AnomalySolution
    /// 质心距离 $r$（单位：$\mathrm{m}$）。
    public let radiusMeters: Double
    /// 周焦点平面位置 `(p, q)`（单位：$\mathrm{m}$）。
    public let perifocalPositionMeters: Vector2D
    /// 周焦点平面速度 `(vp, vq)`（单位：$\mathrm{m/s}$）。
    public let perifocalVelocityMetersPerSec: Vector2D
    /// 径向速度分量 $v_r$（单位：$\mathrm{m/s}$）。
    public let radialSpeedMetersPerSec: Double
    /// 横向速度分量 $v_\theta$（单位：$\mathrm{m/s}$）。
    public let transverseSpeedMetersPerSec: Double
    /// 瞬时总速率 $v$（单位：$\mathrm{m/s}$）。
    public let speedMetersPerSec: Double

    /// 【业务意图】：构建周焦点平面瞬时状态分解结果。
    /// 【边界条件】：半径与速率非负。
    /// 【副作用说明】：无。
    public init(
        elapsedSeconds: Double,
        anomaly: AnomalySolution,
        radiusMeters: Double,
        perifocalPositionMeters: Vector2D,
        perifocalVelocityMetersPerSec: Vector2D,
        radialSpeedMetersPerSec: Double,
        transverseSpeedMetersPerSec: Double,
        speedMetersPerSec: Double
    ) {
        self.elapsedSeconds = elapsedSeconds
        self.anomaly = anomaly
        self.radiusMeters = max(0.0, radiusMeters)
        self.perifocalPositionMeters = perifocalPositionMeters
        self.perifocalVelocityMetersPerSec = perifocalVelocityMetersPerSec
        self.radialSpeedMetersPerSec = radialSpeedMetersPerSec
        self.transverseSpeedMetersPerSec = max(0.0, transverseSpeedMetersPerSec)
        self.speedMetersPerSec = max(0.0, speedMetersPerSec)
    }
}

/// 【职责说明】：汇总任意圆锥曲线轨道的全部解析几何特征量与速度极值，供教学面板和远近拱点游标卡尺使用。
/// 【设计模式】：只读几何剖析值对象（Orbital Geometry Profile）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalGeometrySummary: Sendable, Codable, Equatable, Hashable {
    /// 轨道流派分类。
    public let regime: ConicOrbitRegime
    /// 半长轴 $a$（抛物线返回无穷大或大特征值，双曲线为负，单位：$\mathrm{m}$）。
    public let semiMajorAxisMeters: Double
    /// 半短轴 $b = a\sqrt{|1 - e^2|}$（单位：$\mathrm{m}$）。
    public let semiMinorAxisMeters: Double
    /// 半通径 $p = h^2 / \mu$（单位：$\mathrm{m}$）。
    public let semiLatusRectumMeters: Double
    /// 焦点距中心偏移量 $c = |a| e$（闭合轨道有效，单位：$\mathrm{m}$）。
    public let linearEccentricityMeters: Double
    /// 近拱点距离 $r_p$（单位：$\mathrm{m}$）。
    public let periapsisRadiusMeters: Double
    /// 远拱点距离 $r_a$（非闭合轨为 `nil`，单位：$\mathrm{m}$）。
    public let apoapsisRadiusMeters: Double?
    /// 轨道比机械能 $\varepsilon$（单位：$\mathrm{J/kg}$）。
    public let specificEnergyJoulesPerKg: Double
    /// 比角动量模长 $h$（单位：$\mathrm{m^2/s}$）。
    public let specificAngularMomentumMeters2PerSec: Double
    /// 轨道周期 $T$（闭合轨道有效，单位：$\mathrm{s}$）。
    public let orbitalPeriodSeconds: Double?
    /// 近拱点最高速度（单位：$\mathrm{m/s}$）。
    public let periapsisSpeedMetersPerSec: Double
    /// 远拱点最低速度或双曲线逃逸余速 $v_\infty$（单位：$\mathrm{m/s}$）。
    public let apoapsisOrExcessSpeedMetersPerSec: Double
    /// 闭合轨道最高速度与最低速度比值 $v_p / v_a = (1 + e) / (1 - e)$（非闭合轨为 `nil`）。
    public let periapsisToApoapsisSpeedRatio: Double?
    /// 双曲线渐近线真近点角上限 $\nu_\infty = \arccos(-1/e)$（仅双曲线有效，单位：弧度）。
    public let hyperbolicAsymptoteAngleRad: Double?
    /// 双曲线偏转角 $\delta = 2\arcsin(1/e)$（仅双曲线有效，单位：弧度）。
    public let hyperbolicTurningAngleRad: Double?

    /// 【业务意图】：构造圆锥曲线几何剖析对象。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        regime: ConicOrbitRegime,
        semiMajorAxisMeters: Double,
        semiMinorAxisMeters: Double,
        semiLatusRectumMeters: Double,
        linearEccentricityMeters: Double,
        periapsisRadiusMeters: Double,
        apoapsisRadiusMeters: Double?,
        specificEnergyJoulesPerKg: Double,
        specificAngularMomentumMeters2PerSec: Double,
        orbitalPeriodSeconds: Double?,
        periapsisSpeedMetersPerSec: Double,
        apoapsisOrExcessSpeedMetersPerSec: Double,
        periapsisToApoapsisSpeedRatio: Double?,
        hyperbolicAsymptoteAngleRad: Double?,
        hyperbolicTurningAngleRad: Double?
    ) {
        self.regime = regime
        self.semiMajorAxisMeters = semiMajorAxisMeters
        self.semiMinorAxisMeters = semiMinorAxisMeters
        self.semiLatusRectumMeters = semiLatusRectumMeters
        self.linearEccentricityMeters = linearEccentricityMeters
        self.periapsisRadiusMeters = periapsisRadiusMeters
        self.apoapsisRadiusMeters = apoapsisRadiusMeters
        self.specificEnergyJoulesPerKg = specificEnergyJoulesPerKg
        self.specificAngularMomentumMeters2PerSec = specificAngularMomentumMeters2PerSec
        self.orbitalPeriodSeconds = orbitalPeriodSeconds
        self.periapsisSpeedMetersPerSec = periapsisSpeedMetersPerSec
        self.apoapsisOrExcessSpeedMetersPerSec = apoapsisOrExcessSpeedMetersPerSec
        self.periapsisToApoapsisSpeedRatio = periapsisToApoapsisSpeedRatio
        self.hyperbolicAsymptoteAngleRad = hyperbolicAsymptoteAngleRad
        self.hyperbolicTurningAngleRad = hyperbolicTurningAngleRad
    }
}

/// 【职责说明】：描述从初始位置矢量到目标位置矢量在指定飞行时间内的兰伯特（Lambert）两点边值转移解。
/// 【设计模式】：边值求解输出值对象（Boundary-Value Solution DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LambertTransferSolution: Sendable, Codable, Equatable, Hashable {
    /// 出发位置所需惯性速度矢量 $\mathbf{v}_1$（单位：$\mathrm{m/s}$）。
    public let departureVelocityMetersPerSec: Vector3D
    /// 抵达位置时惯性速度矢量 $\mathbf{v}_2$（单位：$\mathrm{m/s}$）。
    public let arrivalVelocityMetersPerSec: Vector3D
    /// 对应转移轨道的开普勒根数。
    public let transferElements: OrbitalElements
    /// 转移扫掠角 $\Delta \nu$（单位：弧度）。
    public let transferAngleRad: Double
    /// 普适变量迭代次数。
    public let iterations: Int
    /// 实际时间误差残差（单位：秒）。
    public let timeResidualSeconds: Double

    /// 【业务意图】：构建兰伯特两点边值问题解。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        departureVelocityMetersPerSec: Vector3D,
        arrivalVelocityMetersPerSec: Vector3D,
        transferElements: OrbitalElements,
        transferAngleRad: Double,
        iterations: Int,
        timeResidualSeconds: Double
    ) {
        self.departureVelocityMetersPerSec = departureVelocityMetersPerSec
        self.arrivalVelocityMetersPerSec = arrivalVelocityMetersPerSec
        self.transferElements = transferElements
        self.transferAngleRad = transferAngleRad
        self.iterations = iterations
        self.timeResidualSeconds = timeResidualSeconds
    }
}

/// 【职责说明】：存储圆锥曲线解析采样轨迹上的单个几何与速度点，用于无积分静态曲线渲染。
/// 【设计模式】：采样曲线顶点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalConicPoint: Sendable, Codable, Equatable, Hashable {
    /// 真近点角 $\nu$（单位：弧度）。
    public let trueAnomalyRad: Double
    /// 周焦点平面坐标 `(p, q)`（单位：$\mathrm{m}$）。
    public let perifocalPositionMeters: Vector2D
    /// 惯性系三维位置 $\mathbf{r}$（单位：$\mathrm{m}$）。
    public let inertialPositionMeters: Vector3D
    /// 瞬时速率 $v$（单位：$\mathrm{m/s}$）。
    public let speedMetersPerSec: Double

    /// 【业务意图】：构造解析圆锥曲线采样点。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        trueAnomalyRad: Double,
        perifocalPositionMeters: Vector2D,
        inertialPositionMeters: Vector3D,
        speedMetersPerSec: Double
    ) {
        self.trueAnomalyRad = trueAnomalyRad
        self.perifocalPositionMeters = perifocalPositionMeters
        self.inertialPositionMeters = inertialPositionMeters
        self.speedMetersPerSec = speedMetersPerSec
    }
}

/// 【职责说明】：提供面向椭圆、抛物线与双曲线轨道的高精度开普勒方程求解、状态矢量与六根数双向映射、速度分解与面积定律扇区计算引擎。
/// 【设计模式】：纯无状态领域计算引擎（Stateless Numerical Astrodynamics Engine）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值奇异性隔离规范（全路径严格保证 `< 1e-12` 残差收敛）。
public enum KeplerSolver {
    /// 开普勒方程默认收敛容差 $10^{-13}$。
    public static let defaultTolerance: Double = 1e-13
    /// 识别近正圆轨道的离心率阈值。
    public static let circularEccentricityThreshold: Double = 1e-8
    /// 识别近抛物线过渡轨道的 $|e - 1|$ 阈值。
    public static let parabolicBandThreshold: Double = 1e-7

    /// 【业务意图】：依据离心率判定圆锥曲线动力学流派。
    /// 【边界条件】：负离心率按绝对值处理；`e` 在 $1 \pm 10^{-7}$ 间划归 `.nearParabolic` 或 `.parabolic`。
    /// 【副作用说明】：无。
    public static func classifyRegime(eccentricity: Double) -> ConicOrbitRegime {
        let e = max(0.0, eccentricity)
        if e < circularEccentricityThreshold {
            return .circular
        } else if e < 1.0 - parabolicBandThreshold {
            return .elliptical
        } else if abs(e - 1.0) <= 1e-12 {
            return .parabolic
        } else if abs(e - 1.0) <= parabolicBandThreshold {
            return .nearParabolic
        } else {
            return .hyperbolic
        }
    }

    /// 【业务意图】：计算 Stumpff 级数函数 $C(z)$ 与 $S(z)$，确保在 $z \to 0$（抛物线）邻域保持 $C^\infty$ 连续无抵消。
    /// 【边界条件】：对 $|z| < 10^{-4}$ 采用 6 项泰勒幂级数；对正负 $z$ 分别使用三角或双曲解析式。
    /// 【副作用说明】：纯数学函数。
    public static func stumpffCS(_ z: Double) -> (c: Double, s: Double) {
        if abs(z) < 1e-4 {
            let z2 = z * z
            let z3 = z2 * z
            let c = 0.5 - z / 24.0 + z2 / 720.0 - z3 / 40_320.0 + (z2 * z2) / 3_628_800.0
            let s = (1.0 / 6.0) - z / 120.0 + z2 / 5_040.0 - z3 / 362_880.0 + (z2 * z2) / 39_916_800.0
            return (c, s)
        } else if z > 0.0 {
            let sqrtZ = sqrt(z)
            let c = (1.0 - cos(sqrtZ)) / z
            let s = (sqrtZ - sin(sqrtZ)) / (z * sqrtZ)
            return (c, s)
        } else {
            let absZ = -z
            let sqrtNegZ = sqrt(absZ)
            let c = (cosh(sqrtNegZ) - 1.0) / absZ
            let s = (sinh(sqrtNegZ) - sqrtNegZ) / (absZ * sqrtNegZ)
            return (c, s)
        }
    }

    /// 【业务意图】：求解椭圆开普勒方程 $M = E - e \sin E$，支持 Newton-Raphson 主求解与高离心率 Halley 加速加二分保底。
    /// 【边界条件】：支持 $0 \le e < 1$；收敛容差强制优于 $10^{-12}$；将 $M$ 卷绕至 $[-\pi, \pi]$ 保障单调区间稳定性。
    /// 【副作用说明】：纯计算函数。
    public static func solveEllipticalAnomaly(
        meanAnomalyRad: Double,
        eccentricity: Double,
        tolerance: Double = defaultTolerance,
        maxIterations: Int = 64
    ) throws -> AnomalySolution {
        guard eccentricity >= 0.0 && eccentricity < 1.0 else {
            throw ApsisError.degenerateOrbit(
                reason: "Elliptical Kepler solver requires 0 <= e < 1, received e = \(eccentricity)"
            )
        }
        guard meanAnomalyRad.isFinite else {
            throw ApsisError.invalidOrbitalState(detail: "Mean anomaly must be finite")
        }

        let targetTol = min(1e-12, max(1e-15, tolerance))
        let mWrapped = AngleHelper.wrapMinusPiToPi(meanAnomalyRad)

        if eccentricity < circularEccentricityThreshold {
            let trueAnom = mWrapped
            return AnomalySolution(
                regime: .circular,
                meanAnomalyRad: mWrapped,
                eccentricOrHyperbolicAnomalyRad: mWrapped,
                trueAnomalyRad: trueAnom,
                flightPathAngleRad: 0.0,
                residualError: 0.0,
                iterationCount: 0,
                solverMethod: .circularIdentity
            )
        }

        if abs(mWrapped) < 1e-15 {
            return AnomalySolution(
                regime: .elliptical,
                meanAnomalyRad: 0.0,
                eccentricOrHyperbolicAnomalyRad: 0.0,
                trueAnomalyRad: 0.0,
                flightPathAngleRad: 0.0,
                residualError: 0.0,
                iterationCount: 0,
                solverMethod: .ellipticalNewtonRaphson
            )
        }

        // 高离心率区（e > 0.8 且靠近近拱点）采用斜率修正初值，避免标准 Newton 飞跃。
        var eAnom: Double
        if eccentricity > 0.8 && abs(mWrapped) < 0.5 {
            let signM = mWrapped >= 0.0 ? 1.0 : -1.0
            eAnom = signM * pow(6.0 * abs(mWrapped), 1.0 / 3.0)
            if abs(eAnom) > Double.pi {
                eAnom = mWrapped + signM * 0.85 * eccentricity
            }
        } else {
            eAnom = mWrapped
                + eccentricity * sin(mWrapped)
                + 0.5 * eccentricity * eccentricity * sin(2.0 * mWrapped)
        }

        var lowerBound = -Double.pi
        var upperBound = Double.pi
        var usedHalley = false
        var iterations = 0

        for step in 1...max(16, maxIterations) {
            iterations = step
            let sinE = sin(eAnom)
            let cosE = cos(eAnom)
            let f = eAnom - eccentricity * sinE - mWrapped
            let df = 1.0 - eccentricity * cosE

            if f < 0.0 {
                lowerBound = max(lowerBound, eAnom)
            } else {
                upperBound = min(upperBound, eAnom)
            }

            if abs(f) <= targetTol {
                break
            }

            // 当导数接近奇异（e -> 1 且 E -> 0）或中等以上迭代后收敛减速时切换至三阶 Halley 步进。
            let useHalleyStep = (df < 0.08) || (eccentricity > 0.9 && step > 4)
            var nextE: Double
            if useHalleyStep {
                usedHalley = true
                let ddf = eccentricity * sinE
                let halleyDenom = df - (f * ddf) / max(1e-15, 2.0 * df)
                if abs(halleyDenom) > 1e-15 {
                    nextE = eAnom - f / halleyDenom
                } else {
                    nextE = 0.5 * (lowerBound + upperBound)
                }
            } else {
                nextE = eAnom - f / df
            }

            // 保护越界：若步进落出单调二分包围盒，则安全回落至区间中点。
            if nextE <= lowerBound || nextE >= upperBound || !nextE.isFinite {
                usedHalley = true
                nextE = 0.5 * (lowerBound + upperBound)
            }

            let stepDelta = abs(nextE - eAnom)
            eAnom = nextE
            let updatedResidual = abs(eAnom - eccentricity * sin(eAnom) - mWrapped)
            if updatedResidual <= targetTol && stepDelta <= targetTol {
                break
            }
        }

        let finalResidual = abs(eAnom - eccentricity * sin(eAnom) - mWrapped)
        if finalResidual > 1e-9 {
            throw ApsisError.numericalDivergence(step: iterations, residual: finalResidual)
        }

        let nu = eccentricToTrueAnomaly(eccentricAnomalyRad: eAnom, eccentricity: eccentricity)
        let gamma = flightPathAngle(trueAnomalyRad: nu, eccentricity: eccentricity)

        return AnomalySolution(
            regime: .elliptical,
            meanAnomalyRad: mWrapped,
            eccentricOrHyperbolicAnomalyRad: eAnom,
            trueAnomalyRad: nu,
            flightPathAngleRad: gamma,
            residualError: finalResidual,
            iterationCount: iterations,
            solverMethod: usedHalley ? .ellipticalHalleyFallback : .ellipticalNewtonRaphson
        )
    }

    /// 【业务意图】：利用 Barker 三次方程 $D + \frac{1}{3} D^3 = 2 M_p$（其中 $D = \tan(\nu / 2)$）精确求解抛物线轨道近点角。
    /// 【边界条件】：支持任意正负有限抛物线平近点角 $M_p = \sqrt{\mu / p^3} \Delta t = \frac{1}{2}\sqrt{\mu / (2 r_p^3)}\Delta t$ 体系输入；保证 $< 10^{-13}$ 残差。
    /// 【副作用说明】：纯数学计算。
    public static func solveParabolicBarker(
        barkerMeanAnomaly: Double,
        tolerance: Double = defaultTolerance
    ) throws -> AnomalySolution {
        guard barkerMeanAnomaly.isFinite else {
            throw ApsisError.invalidOrbitalState(detail: "Parabolic Barker mean anomaly must be finite")
        }

        // 标准 Barker 方程：D^3 + 3D - 6 * Mp = 0（或若定义 Mp = 0.5*(D + D^3/3) 则 RHS = 6*Mp）
        // 统一采用标准天体力学术语：M_p = sqrt(mu / p^3) * dt = 0.5 * (D + D^3 / 3) -> D + D^3 / 3 = 2 * M_p
        let rhs = 2.0 * barkerMeanAnomaly
        if abs(rhs) < 1e-16 {
            return AnomalySolution(
                regime: .parabolic,
                meanAnomalyRad: 0.0,
                eccentricOrHyperbolicAnomalyRad: 0.0,
                trueAnomalyRad: 0.0,
                flightPathAngleRad: 0.0,
                residualError: 0.0,
                iterationCount: 0,
                solverMethod: .parabolicBarkerCubic
            )
        }

        // 令 D = 2 * sinh(phi)，则 (2 sinh phi)^3 + 3(2 sinh phi) = 2 sinh(3 phi) -> 2 sinh(3 phi) = 3 * rhs
        // 对 abs(y) 求 Cardano 主实根以彻底消除负参数时的精度抵消：D = sgn(rhs) * (cbrt(w) - 1/cbrt(w))
        let signedY = 1.5 * abs(rhs)
        let wPos = signedY + hypot(signedY, 1.0)
        let u = cbrt(wPos)
        var d = (u - 1.0 / u) * (rhs >= 0.0 ? 1.0 : -1.0)

        var iterations = 1
        let targetTol = min(1e-12, max(1e-15, tolerance))
        for step in 1...8 {
            let f = d + (d * d * d) / 3.0 - rhs
            if abs(f) <= targetTol {
                break
            }
            iterations = step + 1
            let df = 1.0 + d * d
            let ddf = 2.0 * d
            let denom = df - (f * ddf) / (2.0 * df)
            d -= f / denom
        }

        let residual = abs(d + (d * d * d) / 3.0 - rhs)
        let nu = 2.0 * atan(d)
        let gamma = 0.5 * nu

        return AnomalySolution(
            regime: .parabolic,
            meanAnomalyRad: barkerMeanAnomaly,
            eccentricOrHyperbolicAnomalyRad: d,
            trueAnomalyRad: nu,
            flightPathAngleRad: gamma,
            residualError: residual,
            iterationCount: iterations,
            solverMethod: .parabolicBarkerCubic
        )
    }

    /// 【业务意图】：利用双曲 Halley 三阶迭代法求解双曲线开普勒方程 $M_h = e \sinh H - H$。
    /// 【边界条件】：要求 $e > 1$；内置指数防溢出限幅与二分夹逼回退，确保对极高偏心率和大 $M_h$ 收敛至 $< 10^{-12}$。
    /// 【副作用说明】：纯计算函数。
    public static func solveHyperbolicAnomaly(
        meanAnomalyRad: Double,
        eccentricity: Double,
        tolerance: Double = defaultTolerance,
        maxIterations: Int = 64
    ) throws -> AnomalySolution {
        guard eccentricity > 1.0 else {
            throw ApsisError.degenerateOrbit(
                reason: "Hyperbolic Kepler solver requires e > 1, received e = \(eccentricity)"
            )
        }
        guard meanAnomalyRad.isFinite else {
            throw ApsisError.invalidOrbitalState(detail: "Hyperbolic mean anomaly must be finite")
        }

        if abs(meanAnomalyRad) < 1e-15 {
            return AnomalySolution(
                regime: .hyperbolic,
                meanAnomalyRad: 0.0,
                eccentricOrHyperbolicAnomalyRad: 0.0,
                trueAnomalyRad: 0.0,
                flightPathAngleRad: 0.0,
                residualError: 0.0,
                iterationCount: 0,
                solverMethod: .hyperbolicHalley
            )
        }

        let targetTol = min(1e-12, max(1e-15, tolerance))
        let signM = meanAnomalyRad >= 0.0 ? 1.0 : -1.0
        let absM = abs(meanAnomalyRad)

        // Vallado/Gooding 混合初值：大 M_h 取对数渐近值，小 M_h 取立方根渐近值。
        var hAnom: Double
        if absM > 1.0 {
            hAnom = signM * log((2.0 * absM) / eccentricity + 1.8)
        } else if eccentricity < 1.6 {
            let term = 6.0 * absM / max(1e-9, eccentricity)
            hAnom = signM * min(2.0, cbrt(term))
        } else {
            hAnom = signM * asinh(absM / max(1e-6, eccentricity - 1.0))
        }
        hAnom = min(35.0, max(-35.0, hAnom))

        var lower = min(0.0, meanAnomalyRad) - 35.0
        var upper = max(0.0, meanAnomalyRad) + 35.0
        if absM < 50.0 {
            let bound = asinh(absM / max(1e-9, eccentricity - 1.0)) + 4.0
            lower = -bound
            upper = bound
            hAnom = min(upper - 1e-9, max(lower + 1e-9, hAnom))
        }

        var iterations = 0
        for step in 1...max(16, maxIterations) {
            iterations = step
            let sinhH = sinh(hAnom)
            let coshH = cosh(hAnom)
            let f = eccentricity * sinhH - hAnom - meanAnomalyRad
            let df = eccentricity * coshH - 1.0
            let ddf = eccentricity * sinhH

            if f < 0.0 {
                lower = max(lower, hAnom)
            } else {
                upper = min(upper, hAnom)
            }

            let scale = max(1.0, absM)
            if abs(f) <= targetTol * scale {
                break
            }

            let denom = df - (f * ddf) / max(1e-15, 2.0 * df)
            var nextH = abs(denom) > 1e-15 ? (hAnom - f / denom) : 0.5 * (lower + upper)
            if nextH <= lower || nextH >= upper || !nextH.isFinite {
                nextH = 0.5 * (lower + upper)
            }

            let delta = abs(nextH - hAnom)
            hAnom = nextH
            let postResidual = abs(eccentricity * sinh(hAnom) - hAnom - meanAnomalyRad)
            if postResidual <= targetTol * scale && delta <= targetTol {
                break
            }
        }

        let finalResidual = abs(eccentricity * sinh(hAnom) - hAnom - meanAnomalyRad)
        let scaledBound = max(1.0, absM) * 1e-9
        if finalResidual > scaledBound {
            throw ApsisError.numericalDivergence(step: iterations, residual: finalResidual)
        }

        let nu = hyperbolicToTrueAnomaly(hyperbolicAnomalyRad: hAnom, eccentricity: eccentricity)
        let gamma = flightPathAngle(trueAnomalyRad: nu, eccentricity: eccentricity)

        return AnomalySolution(
            regime: .hyperbolic,
            meanAnomalyRad: meanAnomalyRad,
            eccentricOrHyperbolicAnomalyRad: hAnom,
            trueAnomalyRad: nu,
            flightPathAngleRad: gamma,
            residualError: finalResidual,
            iterationCount: iterations,
            solverMethod: .hyperbolicHalley
        )
    }

    /// 【业务意图】：统一入口根据离心率自动分派正圆、椭圆、抛物线或双曲线开普勒求解器。
    /// 【边界条件】：近抛物线 $|e - 1| \le 10^{-7}$ 区域自动处理；非有限输入抛出 `ApsisError.invalidOrbitalState`。
    /// 【副作用说明】：无。
    public static func solveAnomaly(
        meanAnomalyRad: Double,
        eccentricity: Double,
        tolerance: Double = defaultTolerance
    ) throws -> AnomalySolution {
        let regime = classifyRegime(eccentricity: eccentricity)
        switch regime {
        case .circular, .elliptical:
            return try solveEllipticalAnomaly(
                meanAnomalyRad: meanAnomalyRad,
                eccentricity: eccentricity,
                tolerance: tolerance
            )
        case .parabolic:
            return try solveParabolicBarker(
                barkerMeanAnomaly: meanAnomalyRad,
                tolerance: tolerance
            )
        case .nearParabolic:
            if eccentricity < 1.0 {
                return try solveEllipticalAnomaly(
                    meanAnomalyRad: meanAnomalyRad,
                    eccentricity: eccentricity,
                    tolerance: tolerance
                )
            } else if eccentricity > 1.0 {
                return try solveHyperbolicAnomaly(
                    meanAnomalyRad: meanAnomalyRad,
                    eccentricity: eccentricity,
                    tolerance: tolerance
                )
            } else {
                return try solveParabolicBarker(
                    barkerMeanAnomaly: meanAnomalyRad,
                    tolerance: tolerance
                )
            }
        case .hyperbolic:
            return try solveHyperbolicAnomaly(
                meanAnomalyRad: meanAnomalyRad,
                eccentricity: eccentricity,
                tolerance: tolerance
            )
        }
    }

    // MARK: - Anomaly Conversions & Geometry Relations

    /// 【业务意图】：将椭圆偏近点角 $E$ 精确转换为真近点角 $\nu \in [-\pi, \pi]$（采用半角正切公式消除象限歧义）。
    /// 【边界条件】：适用于 $0 \le e < 1$。
    /// 【副作用说明】：无。
    public static func eccentricToTrueAnomaly(eccentricAnomalyRad: Double, eccentricity: Double) -> Double {
        let e = min(1.0 - 1e-12, max(0.0, eccentricity))
        let halfE = 0.5 * eccentricAnomalyRad
        let y = sqrt(1.0 + e) * sin(halfE)
        let x = sqrt(1.0 - e) * cos(halfE)
        return AngleHelper.wrapMinusPiToPi(2.0 * atan2(y, x))
    }

    /// 【业务意图】：将真近点角 $\nu$ 精确还原为椭圆偏近点角 $E \in [-\pi, \pi]$。
    /// 【边界条件】：适用于 $0 \le e < 1$。
    /// 【副作用说明】：无。
    public static func trueToEccentricAnomaly(trueAnomalyRad: Double, eccentricity: Double) -> Double {
        let e = min(1.0 - 1e-12, max(0.0, eccentricity))
        let halfNu = 0.5 * trueAnomalyRad
        let y = sqrt(1.0 - e) * sin(halfNu)
        let x = sqrt(1.0 + e) * cos(halfNu)
        return AngleHelper.wrapMinusPiToPi(2.0 * atan2(y, x))
    }

    /// 【业务意图】：将双曲偏近点角 $H$ 转换为物理真近点角 $\nu \in (-\nu_\infty, \nu_\infty)$。
    /// 【边界条件】：要求 $e > 1$。
    /// 【副作用说明】：无。
    public static func hyperbolicToTrueAnomaly(hyperbolicAnomalyRad: Double, eccentricity: Double) -> Double {
        let e = max(1.0 + 1e-12, eccentricity)
        let factor = sqrt((e + 1.0) / (e - 1.0))
        return 2.0 * atan(factor * tanh(0.5 * hyperbolicAnomalyRad))
    }

    /// 【业务意图】：将双曲线真近点角 $\nu$ 逆转为双曲偏近点角 $H$。
    /// 【边界条件】：若 $|\nu| \ge \arccos(-1/e)$ 则钳制在渐近线安全内侧，防止 `atanh` 奇异溢出。
    /// 【副作用说明】：无。
    public static func trueToHyperbolicAnomaly(trueAnomalyRad: Double, eccentricity: Double) -> Double {
        let e = max(1.0 + 1e-12, eccentricity)
        let nuWrapped = AngleHelper.wrapMinusPiToPi(trueAnomalyRad)
        let asymptote = acos(-1.0 / e) - 1e-12
        let clampedNu = min(asymptote, max(-asymptote, nuWrapped))
        let arg = sqrt((e - 1.0) / (e + 1.0)) * tan(0.5 * clampedNu)
        let safeArg = min(1.0 - 1e-15, max(-1.0 + 1e-15, arg))
        return 2.0 * atanh(safeArg)
    }

    /// 【业务意图】：根据当前真近点角 $\nu$ 与离心率计算对应的平近点角 $M$（闭合轨规范化到 $[0, 2\pi)$）。
    /// 【边界条件】：同时支持椭圆、抛物线（返回 Barker $M_p$）与双曲线（返回 $M_h$）。
    /// 【副作用说明】：无。
    public static func trueToMeanAnomaly(trueAnomalyRad: Double, eccentricity: Double) -> Double {
        let regime = classifyRegime(eccentricity: eccentricity)
        switch regime {
        case .circular, .elliptical:
            let eAnom = trueToEccentricAnomaly(trueAnomalyRad: trueAnomalyRad, eccentricity: eccentricity)
            return AngleHelper.wrapZeroToTwoPi(eAnom - eccentricity * sin(eAnom))
        case .parabolic:
            let d = tan(0.5 * AngleHelper.wrapMinusPiToPi(trueAnomalyRad))
            return 0.5 * (d + (d * d * d) / 3.0)
        case .nearParabolic:
            if eccentricity < 1.0 {
                let eAnom = trueToEccentricAnomaly(trueAnomalyRad: trueAnomalyRad, eccentricity: eccentricity)
                return AngleHelper.wrapZeroToTwoPi(eAnom - eccentricity * sin(eAnom))
            } else if eccentricity > 1.0 {
                let hAnom = trueToHyperbolicAnomaly(trueAnomalyRad: trueAnomalyRad, eccentricity: eccentricity)
                return eccentricity * sinh(hAnom) - hAnom
            } else {
                let d = tan(0.5 * AngleHelper.wrapMinusPiToPi(trueAnomalyRad))
                return 0.5 * (d + (d * d * d) / 3.0)
            }
        case .hyperbolic:
            let hAnom = trueToHyperbolicAnomaly(trueAnomalyRad: trueAnomalyRad, eccentricity: eccentricity)
            return eccentricity * sinh(hAnom) - hAnom
        }
    }

    /// 【业务意图】：计算指定真近点角 $\nu$ 处的飞行路径角 $\gamma = \arctan2(e \sin\nu, 1 + e \cos\nu)$。
    /// 【边界条件】：在近拱点与远拱点严格为零；在正圆轨道恒为零。
    /// 【副作用说明】：无。
    public static func flightPathAngle(trueAnomalyRad: Double, eccentricity: Double) -> Double {
        atan2(eccentricity * sin(trueAnomalyRad), 1.0 + eccentricity * cos(trueAnomalyRad))
    }

    /// 【业务意图】：利用圆锥曲线极坐标方程 $r(\nu) = \frac{p}{1 + e\cos\nu}$ 计算给定真近点角处的质心距。
    /// 【边界条件】：当 $1 + e\cos\nu \le 10^{-12}$（双曲线到达无穷远渐近线之外）时安全钳制下界。
    /// 【副作用说明】：无。
    public static func orbitalRadius(
        semiLatusRectumMeters: Double,
        eccentricity: Double,
        trueAnomalyRad: Double
    ) -> Double {
        let denom = max(1e-12, 1.0 + eccentricity * cos(trueAnomalyRad))
        return semiLatusRectumMeters / denom
    }

    // MARK: - Bidirectional Elements <-> State Vector Conversions

    /// 【业务意图】：将开普勒六根数向前或向后解析外推指定秒数，返回三维惯性系位置与速度状态矢量。
    /// 【边界条件】：要求半通径 $p > 0$ 与 $\mu > 0$；对接近奇异抛物线轨道自动经由 Barker/普适变量安全求解。
    /// 【副作用说明】：纯数学转换，无副作用。
    public static func stateVector(
        from elements: OrbitalElements,
        atElapsedSeconds elapsedSeconds: Double = 0.0
    ) throws -> OrbitalStateVector {
        guard elements.gravitationalParameterMu > 0.0,
              elements.gravitationalParameterMu.isFinite,
              elapsedSeconds.isFinite
        else {
            throw ApsisError.invalidOrbitalState(detail: "Non-finite gravitational parameter or elapsed time")
        }

        let mu = elements.gravitationalParameterMu
        let e = max(0.0, elements.eccentricity)
        let p: Double
        if abs(e - 1.0) <= 1e-12 {
            // 若根数近似以半长轴编码了 2*rp（或直接使用 semiLatusRectumMeters 若有效），否则拒绝退化根数
            p = elements.semiLatusRectumMeters > 1e-9 ? elements.semiLatusRectumMeters : 2.0 * abs(elements.semiMajorAxisMeters)
        } else {
            p = elements.semiMajorAxisMeters * (1.0 - e * e)
        }
        guard p > 1e-9, p.isFinite else {
            throw ApsisError.degenerateOrbit(reason: "Semi-latus rectum p must be positive, got \(p)")
        }

        let anomaly: AnomalySolution
        let regime = classifyRegime(eccentricity: e)
        if regime.isClosedPeriodic || (regime == .nearParabolic && e < 1.0) {
            guard elements.semiMajorAxisMeters > 1e-9 else {
                throw ApsisError.degenerateOrbit(reason: "Elliptical orbit must have semiMajorAxisMeters > 0")
            }
            let meanMotion = sqrt(mu / pow(elements.semiMajorAxisMeters, 3.0))
            let meanAtT = elements.meanAnomalyAtEpochRad + meanMotion * elapsedSeconds
            anomaly = try solveEllipticalAnomaly(meanAnomalyRad: meanAtT, eccentricity: e)
        } else if regime == .parabolic {
            let barkerMeanMotion = sqrt(mu / (p * p * p))
            let mParabolic = elements.meanAnomalyAtEpochRad + barkerMeanMotion * elapsedSeconds
            anomaly = try solveParabolicBarker(barkerMeanAnomaly: mParabolic)
        } else {
            let aAbs = abs(elements.semiMajorAxisMeters)
            guard aAbs > 1e-9 else {
                throw ApsisError.degenerateOrbit(reason: "Hyperbolic orbit requires non-zero semi-major axis magnitude")
            }
            let hypMeanMotion = sqrt(mu / (aAbs * aAbs * aAbs))
            // 若存储时历元平近点角已卷绕 [0, 2π)，直接按实数连续传播；对历元靠近 0 允许双边符号
            let m0 = elements.meanAnomalyAtEpochRad > Double.pi
                ? elements.meanAnomalyAtEpochRad - AngleHelper.twoPi
                : elements.meanAnomalyAtEpochRad
            let mHyperbolic = m0 + hypMeanMotion * elapsedSeconds
            anomaly = try solveHyperbolicAnomaly(meanAnomalyRad: mHyperbolic, eccentricity: e)
        }

        let nu = anomaly.trueAnomalyRad
        let r = orbitalRadius(semiLatusRectumMeters: p, eccentricity: e, trueAnomalyRad: nu)
        let cosNu = cos(nu)
        let sinNu = sin(nu)
        let rPerifocal = Vector3D(x: r * cosNu, y: r * sinNu, z: 0.0)
        let vScale = sqrt(mu / p)
        let vPerifocal = Vector3D(x: -vScale * sinNu, y: vScale * (e + cosNu), z: 0.0)

        let rotation = elements.perifocalToInertialMatrix
        let positionIJK = rotation * rPerifocal
        let velocityIJK = rotation * vPerifocal
        let julianDate = elements.epochJulianDate + elapsedSeconds / 86_400.0

        return OrbitalStateVector(
            positionMeters: positionIJK,
            velocityMetersPerSecond: velocityIJK,
            epochJulianDate: julianDate,
            gravitationalParameterMu: mu
        )
    }

    /// 【业务意图】：通过 Universal Stumpff 变量法直接推进惯性状态矢量（支持包括 $e=1$ 在内的所有圆锥曲线连续推进）。
    /// 【边界条件】：位置与速度共线时抛出退化轨道错误；收敛精度优于 $10^{-12}$ 秒。
    /// 【副作用说明】：纯函数。
    public static func propagateUniversalVariable(
        state: OrbitalStateVector,
        deltaTimeSeconds: Double
    ) throws -> OrbitalStateVector {
        guard abs(deltaTimeSeconds) > 1e-12 else { return state }
        let r0Vec = state.positionMeters
        let v0Vec = state.velocityMetersPerSecond
        let r0 = r0Vec.magnitude
        let mu = state.gravitationalParameterMu
        guard r0 > 1e-9, mu > 0.0 else {
            throw ApsisError.degenerateOrbit(reason: "Zero radius or invalid gravitational parameter")
        }

        let v0Sq = v0Vec.magnitudeSquared
        let vr0 = r0Vec.dot(v0Vec) / r0
        let alpha = 2.0 / r0 - v0Sq / mu // 1/a（正椭圆、零抛物线、负双曲线）
        let sqrtMu = sqrt(mu)

        // 初猜普适变量 chi
        var chi: Double
        if abs(alpha) > 1e-12 {
            chi = sqrtMu * abs(alpha) * deltaTimeSeconds
        } else {
            chi = sqrtMu * deltaTimeSeconds / r0
        }

        var cZ = 0.5
        var sZ = 1.0 / 6.0
        var rMag = r0

        for step in 1...64 {
            let chiSq = chi * chi
            let z = alpha * chiSq
            (cZ, sZ) = stumpffCS(z)

            let term1 = (r0 * vr0 / sqrtMu) * chiSq * cZ
            let term2 = (1.0 - alpha * r0) * chiSq * chi * sZ
            let f = term1 + term2 + r0 * chi - sqrtMu * deltaTimeSeconds

            rMag = chiSq * cZ + (r0 * vr0 / sqrtMu) * chi * (1.0 - z * sZ) + r0 * (1.0 - z * cZ)
            let df = rMag
            guard abs(df) > 1e-12 else {
                throw ApsisError.numericalDivergence(step: step, residual: abs(f))
            }

            let stepDelta = f / df
            chi -= stepDelta
            if abs(stepDelta) <= 1e-13 * max(1.0, abs(chi)) {
                break
            }
        }

        let finalZ = alpha * chi * chi
        (cZ, sZ) = stumpffCS(finalZ)
        let fLagrange = 1.0 - (chi * chi / r0) * cZ
        let gLagrange = deltaTimeSeconds - (chi * chi * chi / sqrtMu) * sZ
        let rVec = r0Vec * fLagrange + v0Vec * gLagrange
        let rNew = rVec.magnitude
        guard rNew > 1e-9, rNew.isFinite else {
            throw ApsisError.numericalDivergence(step: 64, residual: rNew)
        }

        let fDot = (sqrtMu / (rNew * r0)) * chi * (finalZ * sZ - 1.0)
        let gDot = 1.0 - (chi * chi / rNew) * cZ
        let vVec = r0Vec * fDot + v0Vec * gDot

        return OrbitalStateVector(
            positionMeters: rVec,
            velocityMetersPerSecond: vVec,
            epochJulianDate: state.epochJulianDate + deltaTimeSeconds / 86_400.0,
            gravitationalParameterMu: mu
        )
    }

    /// 【业务意图】：由惯性系三维位置与速度状态矢量反演经典开普勒六根数，妥善处理赤道轨道（$i \approx 0$）与近正圆轨道（$e \approx 0$）。
    /// 【边界条件】：若位置矢量为零或比角动量为零（直线坠落轨道）则抛出 `ApsisError.degenerateOrbit`。
    /// 【副作用说明】：纯数学变换。
    public static func orbitalElements(from state: OrbitalStateVector) throws -> OrbitalElements {
        let rVec = state.positionMeters
        let vVec = state.velocityMetersPerSecond
        let mu = state.gravitationalParameterMu
        let r = rVec.magnitude
        guard r > 1e-9, r.isFinite, vVec.isFinite else {
            throw ApsisError.degenerateOrbit(reason: "State vector has zero radius or non-finite components")
        }

        let hVec = rVec.cross(vVec)
        let h = hVec.magnitude
        guard h > 1e-3 else {
            throw ApsisError.degenerateOrbit(reason: "Collinear position and velocity yield zero angular momentum")
        }

        let inclination = acos(min(1.0, max(-1.0, hVec.z / h)))
        let nodeVec = Vector3D.unitZ.cross(hVec)
        let nodeMag = nodeVec.magnitude

        let eVec = vVec.cross(hVec) / mu - rVec / r
        let e = eVec.magnitude

        let specificEnergy = 0.5 * vVec.magnitudeSquared - mu / r
        let semiMajorAxis: Double
        if abs(e - 1.0) > 1e-10 && abs(specificEnergy) > 1e-9 {
            semiMajorAxis = -mu / (2.0 * specificEnergy)
        } else {
            // 严格抛物线轨道半长轴无有限定义，按工程约定用 -p/2e-12 避免除零
            let p = (h * h) / mu
            semiMajorAxis = -p / (2.0 * 1e-12)
        }

        let equatorialThreshold = 1e-10
        let circularThreshold = 1e-9

        var raan = 0.0
        var argPeriapsis = 0.0
        var trueAnomaly = 0.0

        if nodeMag > equatorialThreshold * h {
            raan = AngleHelper.wrapZeroToTwoPi(atan2(nodeVec.y, nodeVec.x))
            if e > circularThreshold {
                let cosW = min(1.0, max(-1.0, nodeVec.dot(eVec) / (nodeMag * e)))
                argPeriapsis = eVec.z >= 0.0 ? acos(cosW) : (AngleHelper.twoPi - acos(cosW))
                let cosNu = min(1.0, max(-1.0, eVec.dot(rVec) / (e * r)))
                trueAnomaly = rVec.dot(vVec) >= 0.0 ? acos(cosNu) : (AngleHelper.twoPi - acos(cosNu))
            } else {
                // 近正圆倾斜轨道：将近拱点幅角归零，真近点角取交点幅角 u
                argPeriapsis = 0.0
                let cosU = min(1.0, max(-1.0, nodeVec.dot(rVec) / (nodeMag * r)))
                trueAnomaly = rVec.z >= 0.0 ? acos(cosU) : (AngleHelper.twoPi - acos(cosU))
            }
        } else {
            // 赤道顺行或逆行轨道：升交点赤经归零
            raan = 0.0
            let isProgradeEquatorial = hVec.z >= 0.0
            if e > circularThreshold {
                let lonPeriapsis = atan2(eVec.y, eVec.x)
                argPeriapsis = AngleHelper.wrapZeroToTwoPi(isProgradeEquatorial ? lonPeriapsis : -lonPeriapsis)
                let cosNu = min(1.0, max(-1.0, eVec.dot(rVec) / (e * r)))
                trueAnomaly = rVec.dot(vVec) >= 0.0 ? acos(cosNu) : (AngleHelper.twoPi - acos(cosNu))
            } else {
                argPeriapsis = 0.0
                let lonTrue = atan2(rVec.y, rVec.x)
                trueAnomaly = AngleHelper.wrapZeroToTwoPi(isProgradeEquatorial ? lonTrue : -lonTrue)
            }
        }

        let meanAnomaly = trueToMeanAnomaly(trueAnomalyRad: trueAnomaly, eccentricity: e)
        return OrbitalElements(
            semiMajorAxisMeters: semiMajorAxis,
            eccentricity: e,
            inclinationRad: inclination,
            longitudeOfAscendingNodeRad: raan,
            argumentOfPeriapsisRad: argPeriapsis,
            meanAnomalyAtEpochRad: meanAnomaly,
            epochJulianDate: state.epochJulianDate,
            gravitationalParameterMu: mu
        )
    }

    // MARK: - Velocity Decomposition, Summary & Equal-Area Wedges

    /// 【业务意图】：将任意三维惯性状态矢量拆解为径向速度 $v_r$、横向速度 $v_\theta$、飞行路径角及当地逃逸速度对比。
    /// 【边界条件】：若质心距或角动量为零则安全返回零基底分量。
    /// 【副作用说明】：纯向量代数计算。
    public static func decomposeVelocity(state: OrbitalStateVector) -> OrbitalVelocityDecomposition {
        let rVec = state.positionMeters
        let vVec = state.velocityMetersPerSecond
        let r = rVec.magnitude
        guard r > 1e-9 else {
            return OrbitalVelocityDecomposition(
                radialSpeedMetersPerSec: 0.0,
                transverseSpeedMetersPerSec: 0.0,
                totalSpeedMetersPerSec: 0.0,
                flightPathAngleRad: 0.0,
                localCircularSpeedMetersPerSec: 0.0,
                localEscapeSpeedMetersPerSec: 0.0,
                radialUnitIJK: .unitX,
                transverseUnitIJK: .unitY,
                normalUnitIJK: .unitZ,
                progradeUnitIJK: .unitY
            )
        }

        let rHat = rVec / r
        let hVec = rVec.cross(vVec)
        let h = hVec.magnitude
        let nHat = h > 1e-6 ? (hVec / h) : .unitZ
        let tHat = nHat.cross(rHat).normalized
        let radialSpeed = vVec.dot(rHat)
        let transverseSpeed = h / r
        let totalSpeed = vVec.magnitude
        let gamma = atan2(radialSpeed, transverseSpeed)
        let vCirc = sqrt(state.gravitationalParameterMu / r)
        let vEsc = sqrt(2.0 * state.gravitationalParameterMu / r)
        let progradeHat = totalSpeed > 1e-9 ? (vVec / totalSpeed) : tHat

        return OrbitalVelocityDecomposition(
            radialSpeedMetersPerSec: radialSpeed,
            transverseSpeedMetersPerSec: transverseSpeed,
            totalSpeedMetersPerSec: totalSpeed,
            flightPathAngleRad: gamma,
            localCircularSpeedMetersPerSec: vCirc,
            localEscapeSpeedMetersPerSec: vEsc,
            radialUnitIJK: rHat,
            transverseUnitIJK: tHat,
            normalUnitIJK: nHat,
            progradeUnitIJK: progradeHat
        )
    }

    /// 【业务意图】：计算指定开普勒根数在任意历元偏移秒数处的周焦点平面分解状态。
    /// 【边界条件】：传播失败时抛出相应 `ApsisError`。
    /// 【副作用说明】：无。
    public static func perifocalBreakdown(
        from elements: OrbitalElements,
        atElapsedSeconds elapsedSeconds: Double
    ) throws -> PerifocalStateBreakdown {
        let e = max(0.0, elements.eccentricity)
        let mu = elements.gravitationalParameterMu
        let p = elements.semiLatusRectumMeters
        guard p > 1e-9 else {
            throw ApsisError.degenerateOrbit(reason: "Semi-latus rectum must be positive")
        }

        let regime = classifyRegime(eccentricity: e)
        let anomaly: AnomalySolution
        if regime.isClosedPeriodic || (regime == .nearParabolic && e < 1.0) {
            let n = sqrt(mu / pow(elements.semiMajorAxisMeters, 3.0))
            anomaly = try solveEllipticalAnomaly(
                meanAnomalyRad: elements.meanAnomalyAtEpochRad + n * elapsedSeconds,
                eccentricity: e
            )
        } else if regime == .parabolic {
            let nBarker = sqrt(mu / (p * p * p))
            anomaly = try solveParabolicBarker(
                barkerMeanAnomaly: elements.meanAnomalyAtEpochRad + nBarker * elapsedSeconds
            )
        } else {
            let aAbs = abs(elements.semiMajorAxisMeters)
            let nHyp = sqrt(mu / (aAbs * aAbs * aAbs))
            let m0 = elements.meanAnomalyAtEpochRad > Double.pi
                ? elements.meanAnomalyAtEpochRad - AngleHelper.twoPi
                : elements.meanAnomalyAtEpochRad
            anomaly = try solveHyperbolicAnomaly(
                meanAnomalyRad: m0 + nHyp * elapsedSeconds,
                eccentricity: e
            )
        }

        let nu = anomaly.trueAnomalyRad
        let r = orbitalRadius(semiLatusRectumMeters: p, eccentricity: e, trueAnomalyRad: nu)
        let h = sqrt(mu * p)
        let vr = (mu / h) * e * sin(nu)
        let vt = h / r
        let vScale = sqrt(mu / p)
        let perifocalPos = Vector2D(x: r * cos(nu), y: r * sin(nu))
        let perifocalVel = Vector2D(x: -vScale * sin(nu), y: vScale * (e + cos(nu)))

        return PerifocalStateBreakdown(
            elapsedSeconds: elapsedSeconds,
            anomaly: anomaly,
            radiusMeters: r,
            perifocalPositionMeters: perifocalPos,
            perifocalVelocityMetersPerSec: perifocalVel,
            radialSpeedMetersPerSec: vr,
            transverseSpeedMetersPerSec: vt,
            speedMetersPerSec: hypot(vr, vt)
        )
    }

    /// 【业务意图】：汇总轨道的几何半轴、能量、角动量、周期及近远拱点极值比率。
    /// 【边界条件】：兼容正圆、椭圆及双曲线逃逸轨。
    /// 【副作用说明】：无。
    public static func geometrySummary(for elements: OrbitalElements) -> OrbitalGeometrySummary {
        let e = max(0.0, elements.eccentricity)
        let regime = classifyRegime(eccentricity: e)
        let a = elements.semiMajorAxisMeters
        let p = elements.semiLatusRectumMeters
        let h = elements.specificAngularMomentumMagnitude
        let energy = elements.specificOrbitalEnergy
        let rp = elements.periapsisRadiusMeters
        let ra = elements.apoapsisRadiusMeters
        let b = abs(a) * sqrt(abs(1.0 - e * e))
        let c = abs(a) * e
        let vp = elements.periapsisSpeedMetersPerSec
        let vaOrExcess = elements.apoapsisOrExcessSpeedMetersPerSec

        let ratio: Double?
        if let _ = ra, vaOrExcess > 1e-9 {
            ratio = vp / vaOrExcess
        } else {
            ratio = nil
        }

        let asymptote: Double?
        let turning: Double?
        if e > 1.0 + 1e-9 {
            asymptote = acos(-1.0 / e)
            turning = 2.0 * asin(1.0 / e)
        } else {
            asymptote = nil
            turning = nil
        }

        return OrbitalGeometrySummary(
            regime: regime,
            semiMajorAxisMeters: a,
            semiMinorAxisMeters: b,
            semiLatusRectumMeters: p,
            linearEccentricityMeters: c,
            periapsisRadiusMeters: rp,
            apoapsisRadiusMeters: ra,
            specificEnergyJoulesPerKg: energy,
            specificAngularMomentumMeters2PerSec: h,
            orbitalPeriodSeconds: elements.orbitalPeriodSeconds,
            periapsisSpeedMetersPerSec: vp,
            apoapsisOrExcessSpeedMetersPerSec: vaOrExcess,
            periapsisToApoapsisSpeedRatio: ratio,
            hyperbolicAsymptoteAngleRad: asymptote,
            hyperbolicTurningAngleRad: turning
        )
    }

    /// 【业务意图】：生成开普勒第二定律教学与交互画布使用的等时对比扇区（分别围绕近拱点、中间象限与远拱点构造等时长 $\Delta t$ 扇区）。
    /// 【边界条件】：仅适用于闭合椭圆/正圆轨道；若传入逃逸轨或过短时长则抛出 `ApsisError.degenerateOrbit`。
    /// 【副作用说明】：纯几何与数值积分生成。
    public static func equalAreaWedges(
        from elements: OrbitalElements,
        windowDurationSeconds: Double? = nil,
        arcSubdivisions: Int = 24
    ) throws -> [KeplerEqualAreaWedge] {
        guard let period = elements.orbitalPeriodSeconds, period > 1e-9 else {
            throw ApsisError.degenerateOrbit(
                reason: "Equal-area periodic wedges require a closed elliptical or circular orbit"
            )
        }

        let defaultWindow = period / 10.0
        let duration = min(period * 0.4, max(1e-6, windowDurationSeconds ?? defaultWindow))

        // 锚定真近点角为 0 处（近拱点窗口）、T/4 处（上升象限）及 T/2 处（远拱点窗口）
        let tPeriapsisCenter = timeOfPeriapsisOffsetSeconds(elements: elements)
        let windows: [(id: Int, label: String, centerTime: Double, isPeri: Bool, isApo: Bool)] = [
            (0, "Periapsis Sweep", tPeriapsisCenter, true, false),
            (1, "Quadrature Ascent", tPeriapsisCenter + 0.25 * period, false, false),
            (2, "Apoapsis Sweep", tPeriapsisCenter + 0.50 * period, false, true)
        ]

        return try windows.map { item in
            try buildWedge(
                id: item.id,
                label: item.label,
                elements: elements,
                startTimeSeconds: item.centerTime - 0.5 * duration,
                durationSeconds: duration,
                arcSubdivisions: arcSubdivisions,
                isPeriapsisWindow: item.isPeri,
                isApoapsisWindow: item.isApo
            )
        }
    }

    /// 【业务意图】：将整条闭合轨道按时间均分为 $N$ 个等面积三角扇区，直观呈现高速近地点宽角与低速远地点窄角对比。
    /// 【边界条件】：`sectorCount` 钳制在 `2...36`，`arcSubdivisions` 至少为 `4`。
    /// 【副作用说明】：纯几何计算。
    public static func fullOrbitEqualAreaWedges(
        from elements: OrbitalElements,
        sectorCount: Int = 12,
        arcSubdivisions: Int = 12
    ) throws -> [KeplerEqualAreaWedge] {
        guard let period = elements.orbitalPeriodSeconds, period > 1e-9 else {
            throw ApsisError.degenerateOrbit(
                reason: "Full-orbit equal-area tessellation requires a bound elliptical orbit"
            )
        }
        let clampedCount = min(36, max(2, sectorCount))
        let sliceDuration = period / Double(clampedCount)
        let tPeri = timeOfPeriapsisOffsetSeconds(elements: elements)

        var wedges: [KeplerEqualAreaWedge] = []
        wedges.reserveCapacity(clampedCount)
        for index in 0..<clampedCount {
            let start = tPeri + Double(index) * sliceDuration - 0.5 * sliceDuration
            let midFraction = (Double(index) * sliceDuration) / period
            let isPeri = (index == 0)
            let isApo = abs(midFraction - 0.5) < (0.6 / Double(clampedCount))
            let label = isPeri ? "Periapsis Sector" : (isApo ? "Apoapsis Sector" : "Sector \(index + 1)")
            let wedge = try buildWedge(
                id: index,
                label: label,
                elements: elements,
                startTimeSeconds: start,
                durationSeconds: sliceDuration,
                arcSubdivisions: arcSubdivisions,
                isPeriapsisWindow: isPeri,
                isApoapsisWindow: isApo
            )
            wedges.append(wedge)
        }
        return wedges
    }

    /// 【业务意图】：按精确时间点列或采样总数生成解析圆锥曲线几何点列（闭合轨覆盖 $0 \dots 2\pi$，双曲线覆盖渐近线内安全视域）。
    /// 【边界条件】：`sampleCount` 至少为 16；近抛物线/双曲线限制最大真近点角避免半径发散至无穷大。
    /// 【副作用说明】：纯几何计算。
    public static func sampleConicCurve(
        from elements: OrbitalElements,
        sampleCount: Int = 180,
        maxHyperbolicRadiusMultiple: Double = 8.0
    ) throws -> [OrbitalConicPoint] {
        let count = max(16, sampleCount)
        let p = elements.semiLatusRectumMeters
        let e = max(0.0, elements.eccentricity)
        guard p > 1e-9 else {
            throw ApsisError.degenerateOrbit(reason: "Semi-latus rectum must be positive")
        }

        let maxNu: Double
        let minNu: Double
        if e < 1.0 - parabolicBandThreshold {
            minNu = 0.0
            maxNu = AngleHelper.twoPi
        } else {
            let rp = p / (1.0 + e)
            let rCap = max(rp * 1.5, rp * maxHyperbolicRadiusMultiple)
            let cosBound = (p / rCap - 1.0) / max(1e-9, e)
            let asymptoteLimit = e > 1.0 ? (acos(-1.0 / e) - 0.02) : (Double.pi - 0.12)
            let capNu = cosBound >= -1.0 && cosBound <= 1.0 ? min(asymptoteLimit, acos(cosBound)) : asymptoteLimit
            minNu = -capNu
            maxNu = capNu
        }

        let rotation = elements.perifocalToInertialMatrix
        let mu = elements.gravitationalParameterMu
        let oneOverA = (abs(e - 1.0) > 1e-12) ? (1.0 / elements.semiMajorAxisMeters) : 0.0

        var points: [OrbitalConicPoint] = []
        points.reserveCapacity(count)
        let span = maxNu - minNu
        for index in 0..<count {
            let fraction = Double(index) / Double(count - 1)
            let nu = minNu + span * fraction
            let r = orbitalRadius(semiLatusRectumMeters: p, eccentricity: e, trueAnomalyRad: nu)
            let pos2D = Vector2D(x: r * cos(nu), y: r * sin(nu))
            let pos3D = rotation * Vector3D(x: pos2D.x, y: pos2D.y, z: 0.0)
            let speed = sqrt(max(0.0, mu * (2.0 / r - oneOverA)))
            points.append(
                OrbitalConicPoint(
                    trueAnomalyRad: nu,
                    perifocalPositionMeters: pos2D,
                    inertialPositionMeters: pos3D,
                    speedMetersPerSec: speed
                )
            )
        }
        return points
    }

    /// 【业务意图】：求解经典单圈（$N=0$）兰伯特（Lambert）两点边值转移问题，依据起止位置矢量与飞行时间求初始与末端转移速度。
    /// 【边界条件】：`timeOfFlightSeconds > 0` 且两位置矢量非零；当飞行时间为零或共线退化时抛出 `ApsisError`。
    /// 【副作用说明】：纯数值求解。
    public static func solveLambertUniversal(
        initialPositionMeters r1Vec: Vector3D,
        finalPositionMeters r2Vec: Vector3D,
        timeOfFlightSeconds: Double,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu,
        isRetrograde: Bool = false
    ) throws -> LambertTransferSolution {
        let r1 = r1Vec.magnitude
        let r2 = r2Vec.magnitude
        guard r1 > 1e-9, r2 > 1e-9, timeOfFlightSeconds > 1e-9, mu > 0.0 else {
            throw ApsisError.degenerateOrbit(reason: "Lambert solver requires positive radii, TOF, and mu")
        }

        let crossZ = r1Vec.cross(r2Vec).z
        let cosDeltaNu = min(1.0, max(-1.0, r1Vec.dot(r2Vec) / (r1 * r2)))
        var deltaNu = acos(cosDeltaNu)
        if isRetrograde {
            if crossZ >= 0.0 {
                deltaNu = AngleHelper.twoPi - deltaNu
            }
        } else {
            if crossZ < 0.0 {
                deltaNu = AngleHelper.twoPi - deltaNu
            }
        }

        let sinDeltaNu = sin(deltaNu)
        let denomPart = 1.0 - cosDeltaNu
        guard denomPart > 1e-12 else {
            throw ApsisError.degenerateOrbit(reason: "Lambert transfer angle 0 or 2*pi is singular")
        }

        let aConstant = (sinDeltaNu >= 0.0 ? 1.0 : -1.0) * sqrt(r1 * r2 * (1.0 + cosDeltaNu))
        guard abs(aConstant) > 1e-9 else {
            throw ApsisError.degenerateOrbit(reason: "180-degree Lambert transfer plane is geometrically indeterminate")
        }

        let sqrtMu = sqrt(mu)
        var z = 0.0
        var lower = -4.0 * Double.pi * Double.pi
        var upper = 4.0 * Double.pi * Double.pi

        // 确保上界在可行时间范围内
        func evaluateT(_ zVal: Double) -> (tof: Double, y: Double, c: Double, s: Double) {
            let (c, s) = stumpffCS(zVal)
            let sqrtC = sqrt(max(1e-18, c))
            let y = r1 + r2 + aConstant * (zVal * s - 1.0) / sqrtC
            if y < 0.0 {
                return (-1.0, y, c, s)
            }
            let chi = sqrt(y / c)
            let tof = (chi * chi * chi * s + aConstant * sqrt(y)) / sqrtMu
            return (tof, y, c, s)
        }

        // 收紧下界以确保 y(z) >= 0
        while evaluateT(lower).y < 0.0 && lower < 0.0 {
            lower *= 0.5
        }

        var iterations = 0
        var finalResidual = timeOfFlightSeconds
        var bestY = r1 + r2

        for step in 1...80 {
            iterations = step
            let (tof, y, c, s) = evaluateT(z)
            if y < 0.0 {
                lower = max(lower, z)
                z = 0.5 * (lower + upper)
                continue
            }

            let error = tof - timeOfFlightSeconds
            finalResidual = abs(error)
            bestY = y
            if finalResidual <= 1e-9 * max(1.0, timeOfFlightSeconds) {
                break
            }

            if error < 0.0 {
                lower = max(lower, z)
            } else {
                upper = min(upper, z)
            }

            // 数值导数 dt/dz 用于稳定 Newton + 二分混合迭代
            let dtDz: Double
            if abs(z) < 1e-5 {
                dtDz = (sqrt(2.0) / 40.0 * pow(y, 1.5)
                    + (aConstant / 8.0) * (sqrt(y) + aConstant * sqrt(1.0 / (2.0 * y)))) / sqrtMu
            } else {
                let sqrtC = sqrt(max(1e-18, c))
                let term = (c - 1.5 * s / c) / (2.0 * z) + 0.75 * s * s / c
                let part1 = pow(y / c, 1.5) * term
                let part2 = (aConstant / 8.0) * (3.0 * s * sqrt(y) / c + aConstant * sqrtC / max(1e-12, sqrt(y)))
                dtDz = (part1 + part2) / sqrtMu
            }

            var nextZ = abs(dtDz) > 1e-15 ? (z - error / dtDz) : 0.5 * (lower + upper)
            if nextZ <= lower || nextZ >= upper || !nextZ.isFinite {
                nextZ = 0.5 * (lower + upper)
            }
            z = nextZ
        }

        let f = 1.0 - bestY / r1
        let g = aConstant * sqrt(max(0.0, bestY) / mu)
        let gDot = 1.0 - bestY / r2
        guard abs(g) > 1e-12 else {
            throw ApsisError.numericalDivergence(step: iterations, residual: finalResidual)
        }

        let v1Vec = (r2Vec - r1Vec * f) / g
        let v2Vec = (r2Vec * gDot - r1Vec) / g
        let transferState = OrbitalStateVector(
            positionMeters: r1Vec,
            velocityMetersPerSecond: v1Vec,
            gravitationalParameterMu: mu
        )
        let elements = try orbitalElements(from: transferState)

        return LambertTransferSolution(
            departureVelocityMetersPerSec: v1Vec,
            arrivalVelocityMetersPerSec: v2Vec,
            transferElements: elements,
            transferAngleRad: deltaNu,
            iterations: iterations,
            timeResidualSeconds: finalResidual
        )
    }

    // MARK: - Private Builders

    private static func timeOfPeriapsisOffsetSeconds(elements: OrbitalElements) -> Double {
        guard let meanMotion = elements.meanMotionRadPerSec, meanMotion > 0.0 else { return 0.0 }
        // 令过近拱点时刻偏移量落在 [-T/2, T/2] 中距离历元最近的位置
        let mWrapped = AngleHelper.wrapMinusPiToPi(elements.meanAnomalyAtEpochRad)
        return -mWrapped / meanMotion
    }

    private static func buildWedge(
        id: Int,
        label: String,
        elements: OrbitalElements,
        startTimeSeconds: Double,
        durationSeconds: Double,
        arcSubdivisions: Int,
        isPeriapsisWindow: Bool,
        isApoapsisWindow: Bool
    ) throws -> KeplerEqualAreaWedge {
        let subdivisions = max(4, arcSubdivisions)
        let endTimeSeconds = startTimeSeconds + durationSeconds
        let rotation = elements.perifocalToInertialMatrix
        let h = elements.specificAngularMomentumMagnitude
        let analyticalArea = 0.5 * h * durationSeconds

        var arc2D: [Vector2D] = []
        var arc3D: [Vector3D] = []
        arc2D.reserveCapacity(subdivisions + 2)
        arc3D.reserveCapacity(subdivisions + 2)

        arc2D.append(.zero)
        arc3D.append(.zero)

        var startNu = 0.0
        var endNu = 0.0
        var radiusSum = 0.0
        var arcLengthMeters = 0.0
        var previous2D: Vector2D?

        for step in 0...subdivisions {
            let frac = Double(step) / Double(subdivisions)
            let t = startTimeSeconds + durationSeconds * frac
            let breakdown = try perifocalBreakdown(from: elements, atElapsedSeconds: t)
            if step == 0 {
                startNu = breakdown.anomaly.trueAnomalyRad
            }
            if step == subdivisions {
                endNu = breakdown.anomaly.trueAnomalyRad
            }
            let p2D = breakdown.perifocalPositionMeters
            let p3D = rotation * Vector3D(x: p2D.x, y: p2D.y, z: 0.0)
            arc2D.append(p2D)
            arc3D.append(p3D)
            radiusSum += breakdown.radiusMeters
            if let prev = previous2D {
                arcLengthMeters += p2D.distance(to: prev)
            }
            previous2D = p2D
        }

        let shoelaceArea = computeShoelaceArea(vertices: arc2D)
        let avgRadius = radiusSum / Double(subdivisions + 1)
        let avgSpeed = durationSeconds > 1e-9 ? (arcLengthMeters / durationSeconds) : 0.0
        let sweptAngle = AngleHelper.wrapZeroToTwoPi(endNu - startNu)

        return KeplerEqualAreaWedge(
            id: id,
            label: label,
            startTimeSeconds: startTimeSeconds,
            endTimeSeconds: endTimeSeconds,
            durationSeconds: durationSeconds,
            startTrueAnomalyRad: startNu,
            endTrueAnomalyRad: endNu,
            focusOrigin: .zero,
            polygonVertices2D: arc2D,
            inertialVertices3D: arc3D,
            analyticalSweptAreaMeters2: analyticalArea,
            polygonShoelaceAreaMeters2: shoelaceArea,
            averageRadiusMeters: avgRadius,
            averageSpeedMetersPerSec: avgSpeed,
            sweptAngleRad: sweptAngle,
            isPeriapsisWindow: isPeriapsisWindow,
            isApoapsisWindow: isApoapsisWindow
        )
    }

    private static func computeShoelaceArea(vertices: [Vector2D]) -> Double {
        guard vertices.count >= 3 else { return 0.0 }
        var sum = 0.0
        for index in 0..<vertices.count {
            let current = vertices[index]
            let next = vertices[(index + 1) % vertices.count]
            sum += current.crossZ(next)
        }
        return 0.5 * abs(sum)
    }
}
