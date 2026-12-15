import Foundation

/// 【职责说明】：描述对单个光学表面施加的非破坏性装调扰动（偏心、倾角、轴向位移及副镜蜘蛛架遮光筋数量），用于故障注入与失调仿真。
/// 【设计模式】：扰动修饰值对象（Surface Perturbation Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，无需篡改领域模型 `OpticalSurface` 结构即可支持非对称偏心追迹。
public struct OpticalSurfacePerturbation: Sendable, Codable, Equatable, Hashable {
    /// 表面顶点沿 X 轴的横向偏心量（单位：$\mathrm{mm}$）。
    public var decenterXMM: Double
    /// 表面顶点沿 Y 轴的纵向偏心量（单位：$\mathrm{mm}$）。
    public var decenterYMM: Double
    /// 绕局部 X 轴的俯仰倾斜角（单位：度）。
    public var tiltXDeg: Double
    /// 绕局部 Y 轴的偏航倾斜角（单位：度）。
    public var tiltYDeg: Double
    /// 沿主光轴 Z 的轴向窜动偏移（单位：$\mathrm{mm}$）。
    public var axialOffsetMM: Double
    /// 中心遮拦支撑蜘蛛筋叶片数量（如牛顿或卡塞格林望远镜为 `4`，普通折射镜为 `0`）。
    public var spiderVaneCount: Int
    /// 单根蜘蛛筋遮光厚度（单位：$\mathrm{mm}$）。
    public var spiderVaneThicknessMM: Double

    /// 无任何扰动的零位默认值。
    public static let none = OpticalSurfacePerturbation()

    /// 【业务意图】：构造光学表面的装调偏心、倾斜与衍射遮光筋配置。
    /// 【边界条件】：倾角钳制在 `[-45, 45]` 度内，蜘蛛筋数量非负。
    /// 【副作用说明】：无。
    public init(
        decenterXMM: Double = 0.0,
        decenterYMM: Double = 0.0,
        tiltXDeg: Double = 0.0,
        tiltYDeg: Double = 0.0,
        axialOffsetMM: Double = 0.0,
        spiderVaneCount: Int = 0,
        spiderVaneThicknessMM: Double = 1.6
    ) {
        self.decenterXMM = decenterXMM
        self.decenterYMM = decenterYMM
        self.tiltXDeg = min(45.0, max(-45.0, tiltXDeg))
        self.tiltYDeg = min(45.0, max(-45.0, tiltYDeg))
        self.axialOffsetMM = axialOffsetMM
        self.spiderVaneCount = max(0, min(8, spiderVaneCount))
        self.spiderVaneThicknessMM = max(0.0, spiderVaneThicknessMM)
    }

    /// 指示是否包含会打破轴对称性的几何坐标变换扰动。
    public var hasGeometricAlignmentOffset: Bool {
        abs(decenterXMM) > 1e-12
            || abs(decenterYMM) > 1e-12
            || abs(tiltXDeg) > 1e-12
            || abs(tiltYDeg) > 1e-12
            || abs(axialOffsetMM) > 1e-12
    }

    /// 构造局部坐标系到世界光路坐标系的 3×3 正交旋转矩阵。
    public var rotationMatrix: Matrix3x3 {
        let rx = Matrix3x3.rotationX(AngleHelper.degreesToRadians(tiltXDeg))
        let ry = Matrix3x3.rotationY(AngleHelper.degreesToRadians(tiltYDeg))
        return ry * rx
    }

    /// 表面在世界坐标系中的扰动顶点位置。
    public func perturbedVertex(for surface: OpticalSurface) -> Vector3D {
        Vector3D(
            x: decenterXMM,
            y: decenterYMM,
            z: surface.vertexZMillimeters + axialOffsetMM
        )
    }

    /// 【业务意图】：将世界坐标系中的空间点变换至该扰动表面的局部坐标系（顶点位于原点）。
    /// 【边界条件】：未配置几何偏移时退化为简单 Z 轴平移。
    /// 【副作用说明】：纯函数。
    public func worldToLocalPoint(_ point: Vector3D, surface: OpticalSurface) -> Vector3D {
        let delta = point - perturbedVertex(for: surface)
        guard abs(tiltXDeg) > 1e-12 || abs(tiltYDeg) > 1e-12 else {
            return delta
        }
        return rotationMatrix.transposed * delta
    }

    /// 【业务意图】：将世界坐标系中的单位方向矢量变换至局部表面坐标系。
    /// 【边界条件】：无倾角时原样返回。
    /// 【副作用说明】：纯函数。
    public func worldToLocalDirection(_ direction: Vector3D) -> Vector3D {
        guard abs(tiltXDeg) > 1e-12 || abs(tiltYDeg) > 1e-12 else {
            return direction.normalized
        }
        return (rotationMatrix.transposed * direction).normalized
    }

    /// 【业务意图】：将局部坐标系中的交点还原回全局光学长凳坐标系。
    /// 【边界条件】：纯刚体变换。
    /// 【副作用说明】：无。
    public func localToWorldPoint(_ localPoint: Vector3D, surface: OpticalSurface) -> Vector3D {
        let vertex = perturbedVertex(for: surface)
        guard abs(tiltXDeg) > 1e-12 || abs(tiltYDeg) > 1e-12 else {
            return localPoint + vertex
        }
        return (rotationMatrix * localPoint) + vertex
    }

    /// 【业务意图】：将局部坐标系中的出射方向或法向量还原回全局光学长凳坐标系。
    /// 【边界条件】：结果自动单位化。
    /// 【副作用说明】：无。
    public func localToWorldDirection(_ localDirection: Vector3D) -> Vector3D {
        guard abs(tiltXDeg) > 1e-12 || abs(tiltYDeg) > 1e-12 else {
            return localDirection.normalized
        }
        return (rotationMatrix * localDirection).normalized
    }
}

/// 【职责说明】：描述光线在光学界面处发生折射或反射时的菲涅耳偏振反射率、透射能量通量与全反射临界角诊断。
/// 【设计模式】：物理界面遥测值对象（Fresnel Diagnostics DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FresnelInteractionMetrics: Sendable, Codable, Equatable, Hashable {
    /// 入射角 $\theta_i$（单位：度）。
    public let incidenceAngleDeg: Double
    /// 折射角 $\theta_t$（发生反射或全反射时为 `nil`，单位：度）。
    public let refractionAngleDeg: Double?
    /// s 偏振（TE 波）界面能量反射率（`0.0 ~ 1.0`）。
    public let reflectanceS: Double
    /// p 偏振（TM 波）界面能量反射率（`0.0 ~ 1.0`）。
    public let reflectanceP: Double
    /// 非偏振光平均反射率 $(R_s + R_p)/2$。
    public let averageReflectance: Double
    /// 结合镀膜效率后的有效正向传输能量比例（`0.0 ~ 1.0`）。
    public let transmittedThroughput: Double
    /// 布儒斯特偏振角 $\theta_B$（单位：度）。
    public let brewsterAngleDeg: Double
    /// 全内反射临界角（仅当光密入光疏时有效，否则为 `90.0` 度）。
    public let criticalAngleDeg: Double
    /// 是否触发全内反射（TIR）。
    public let isTotalInternalReflection: Bool

    /// 【业务意图】：根据前后介质折射率、入射方向余弦及界面镀膜效率精确求解菲涅耳方程。
    /// 【边界条件】：自动钳制数值误差防止浮点微越界，折射率至少为 `1.0`。
    /// 【副作用说明】：纯数学计算。
    public static func evaluate(
        n1: Double,
        n2: Double,
        cosThetaI: Double,
        isReflective: Bool,
        coatingEfficiency: Double
    ) -> FresnelInteractionMetrics {
        let safeN1 = max(1.0, n1)
        let safeN2 = max(1.0, n2)
        let clampedCosI = min(1.0, max(0.0, cosThetaI))
        let thetaI = acos(clampedCosI)
        let thetaIDeg = AngleHelper.radiansToDegrees(thetaI)
        let brewsterDeg = AngleHelper.radiansToDegrees(atan2(safeN2, safeN1))
        let criticalDeg = safeN1 > safeN2
            ? AngleHelper.radiansToDegrees(asin(min(1.0, safeN2 / safeN1)))
            : 90.0

        if isReflective {
            let eff = min(1.0, max(0.0, coatingEfficiency))
            return FresnelInteractionMetrics(
                incidenceAngleDeg: thetaIDeg,
                refractionAngleDeg: nil,
                reflectanceS: eff,
                reflectanceP: eff,
                averageReflectance: eff,
                transmittedThroughput: eff,
                brewsterAngleDeg: brewsterDeg,
                criticalAngleDeg: criticalDeg,
                isTotalInternalReflection: false
            )
        }

        let eta = safeN1 / safeN2
        let sin2I = max(0.0, 1.0 - clampedCosI * clampedCosI)
        let sin2T = eta * eta * sin2I
        if sin2T > 1.0 {
            return FresnelInteractionMetrics(
                incidenceAngleDeg: thetaIDeg,
                refractionAngleDeg: nil,
                reflectanceS: 1.0,
                reflectanceP: 1.0,
                averageReflectance: 1.0,
                transmittedThroughput: 0.0,
                brewsterAngleDeg: brewsterDeg,
                criticalAngleDeg: criticalDeg,
                isTotalInternalReflection: true
            )
        }

        let cosThetaT = sqrt(max(0.0, 1.0 - sin2T))
        let thetaTDeg = AngleHelper.radiansToDegrees(acos(min(1.0, cosThetaT)))

        let rsNumer = safeN1 * clampedCosI - safeN2 * cosThetaT
        let rsDenom = max(1e-12, safeN1 * clampedCosI + safeN2 * cosThetaT)
        let rs = pow(rsNumer / rsDenom, 2.0)

        let rpNumer = safeN1 * cosThetaT - safeN2 * clampedCosI
        let rpDenom = max(1e-12, safeN1 * cosThetaT + safeN2 * clampedCosI)
        let rp = pow(rpNumer / rpDenom, 2.0)

        let rAvg = 0.5 * (rs + rp)
        // 未镀膜或低效率表面按菲涅耳原始反射与镀膜指标加权折损；高效增透膜逼近 coatingEfficiency
        let rawTransmittance = max(0.0, 1.0 - rAvg)
        let effectiveThroughput = min(1.0, max(0.0, coatingEfficiency < 0.94 ? rawTransmittance * coatingEfficiency : coatingEfficiency * (1.0 - 0.15 * rAvg)))

        return FresnelInteractionMetrics(
            incidenceAngleDeg: thetaIDeg,
            refractionAngleDeg: thetaTDeg,
            reflectanceS: rs,
            reflectanceP: rp,
            averageReflectance: rAvg,
            transmittedThroughput: effectiveThroughput,
            brewsterAngleDeg: brewsterDeg,
            criticalAngleDeg: criticalDeg,
            isTotalInternalReflection: false
        )
    }

    /// 【业务意图】：初始化菲涅耳交互物理量快照。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        incidenceAngleDeg: Double,
        refractionAngleDeg: Double?,
        reflectanceS: Double,
        reflectanceP: Double,
        averageReflectance: Double,
        transmittedThroughput: Double,
        brewsterAngleDeg: Double,
        criticalAngleDeg: Double,
        isTotalInternalReflection: Bool
    ) {
        self.incidenceAngleDeg = incidenceAngleDeg
        self.refractionAngleDeg = refractionAngleDeg
        self.reflectanceS = reflectanceS
        self.reflectanceP = reflectanceP
        self.averageReflectance = averageReflectance
        self.transmittedThroughput = transmittedThroughput
        self.brewsterAngleDeg = brewsterAngleDeg
        self.criticalAngleDeg = criticalAngleDeg
        self.isTotalInternalReflection = isTotalInternalReflection
    }
}

/// 【职责说明】：记录三维射线与二次曲面光学表面的精确交点、局部坐标、法向量及孔径/中心遮拦/蜘蛛筋遮挡判定。
/// 【设计模式】：几何求交报告值对象（Intersection Record）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ConicIntersectionHit: Sendable, Equatable {
    /// 光线沿前进方向到达交点的参数距离 $t$（单位：$\mathrm{mm}$）。
    public let rayParameterTMM: Double
    /// 全局世界坐标系下的交点位置（$\mathrm{mm}$）。
    public let worldHitPointMM: Vector3D
    /// 表面局部坐标系下的交点（顶点为原点，$\mathrm{mm}$）。
    public let localHitPointMM: Vector3D
    /// 全局世界坐标系下的表面单位法向量。
    public let worldUnitNormal: Vector3D
    /// 交点相对表面中心光轴的径向高度 $r = \sqrt{x^2 + y^2}$（$\mathrm{mm}$）。
    public let radialHeightMM: Double
    /// 交点处的表面几何矢高 $z_{\mathrm{sag}}(r)$（$\mathrm{mm}$）。
    public let surfaceSagittaMM: Double
    /// 射线入射角余弦（非负，范围 `[0, 1]`）。
    public let cosIncidenceAngle: Double
    /// 是否落在有效通光外孔径半径内。
    public let isWithinClearAperture: Bool
    /// 是否被中心副镜或中心挡板遮挡。
    public let isBlockedByCentralObstruction: Bool
    /// 是否被支撑副镜的蜘蛛筋机械支架遮挡。
    public let isBlockedBySpiderVane: Bool

    /// 综合判断是否成功通光（未被外孔径裁剪、未被中心遮拦且未击中支架）。
    public var passesApertureMask: Bool {
        isWithinClearAperture && !isBlockedByCentralObstruction && !isBlockedBySpiderVane
    }

    /// 【业务意图】：构建光学面求交几何结果。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        rayParameterTMM: Double,
        worldHitPointMM: Vector3D,
        localHitPointMM: Vector3D,
        worldUnitNormal: Vector3D,
        radialHeightMM: Double,
        surfaceSagittaMM: Double,
        cosIncidenceAngle: Double,
        isWithinClearAperture: Bool,
        isBlockedByCentralObstruction: Bool,
        isBlockedBySpiderVane: Bool
    ) {
        self.rayParameterTMM = rayParameterTMM
        self.worldHitPointMM = worldHitPointMM
        self.localHitPointMM = localHitPointMM
        self.worldUnitNormal = worldUnitNormal
        self.radialHeightMM = radialHeightMM
        self.surfaceSagittaMM = surfaceSagittaMM
        self.cosIncidenceAngle = cosIncidenceAngle
        self.isWithinClearAperture = isWithinClearAperture
        self.isBlockedByCentralObstruction = isBlockedByCentralObstruction
        self.isBlockedBySpiderVane = isBlockedBySpiderVane
    }
}

/// 【职责说明】：提供一般二次曲面（球面、抛物面、双曲面、椭球面、平面与光阑）的三维解析求交、矢高精修及梯度法向解算。
/// 【设计模式】：无状态数值求交器（Stateless Analytic Geometry Solver）。
/// 【设计原则】：遵循单一职责原则(SRP)与最高精度双精度数值稳定性。
public struct ConicSurfaceIntersectionSolver: Sendable {
    /// 最小允许前进射线参数 $t$，防止相邻共点表面自交误判。
    public static let minimumForwardStepMM: Double = 1e-6

    /// 【业务意图】：构造二次曲面求交求解器。
    /// 【边界条件】：无状态值类型。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：求解三维射线 $\mathbf{P}(t) = \mathbf{O} + t\mathbf{D}$ 与任意二次曲面（含偏心倾角扰动）的最近合法前方交点。
    /// 【边界条件】：
    /// - 对平面/光阑直接求线性平面交点；
    /// - 对一般二次曲面利用 Citardauq 公式求解二次方程，并通过 $1 - (1+K)c\Delta z \ge 0$ 筛选近顶点物理分支；
    /// - 对命中根执行 3 步保护性 Newton-Raphson 矢高精修，将几何残差收敛至 $10^{-14}\,\mathrm{mm}$ 量级；
    /// - 若光线平行于平面、错失曲面或超出二次曲面根号定义域则返回 `nil`。
    /// 【副作用说明】：纯数值几何计算。
    public func intersect(
        rayOriginMM: Vector3D,
        rayDirectionUnit: Vector3D,
        surface: OpticalSurface,
        perturbation: OpticalSurfacePerturbation = .none
    ) -> ConicIntersectionHit? {
        let localOrigin = perturbation.worldToLocalPoint(rayOriginMM, surface: surface)
        let localDir = perturbation.worldToLocalDirection(rayDirectionUnit)
        let c = surface.curvaturePerMM
        let k = surface.conicConstant

        let localHit: Vector3D
        let tHit: Double
        let localNormal: Vector3D
        let sagittaMM: Double

        if abs(c) < 1e-12 || surface.surfaceKind == .flat || surface.surfaceKind == .apertureStop {
            guard abs(localDir.z) > 1e-13 else { return nil }
            let t = -localOrigin.z / localDir.z
            guard t > Self.minimumForwardStepMM else { return nil }
            tHit = t
            localHit = Vector3D(
                x: localOrigin.x + t * localDir.x,
                y: localOrigin.y + t * localDir.y,
                z: 0.0
            )
            localNormal = Vector3D.unitZ
            sagittaMM = 0.0
        } else {
            let onePlusK = 1.0 + k
            let quadA = c * (localDir.x * localDir.x + localDir.y * localDir.y + onePlusK * localDir.z * localDir.z)
            let halfB = c * (localOrigin.x * localDir.x + localOrigin.y * localDir.y + onePlusK * localOrigin.z * localDir.z) - localDir.z
            let quadC = c * (localOrigin.x * localOrigin.x + localOrigin.y * localOrigin.y + onePlusK * localOrigin.z * localOrigin.z) - 2.0 * localOrigin.z

            let rawRoots = PolynomialSolver.solveQuadraticReal(
                a: quadA,
                b: 2.0 * halfB,
                c: quadC
            )
            guard !rawRoots.isEmpty else { return nil }

            var candidateTimes: [Double] = []
            for tCandidate in rawRoots where tCandidate > Self.minimumForwardStepMM {
                let px = localOrigin.x + tCandidate * localDir.x
                let py = localOrigin.y + tCandidate * localDir.y
                let pz = localOrigin.z + tCandidate * localDir.z

                // 物理分支约束：1 - (1+K)*c*dz >= 0，过滤球面背半球或双曲面反面分支
                guard 1.0 - onePlusK * c * pz >= -1e-8 else { continue }
                let r2 = px * px + py * py
                let radicand = 1.0 - onePlusK * c * c * r2
                guard radicand >= -1e-10 else { continue }

                let polishedT = polishConicParameter(
                    initialT: tCandidate,
                    localOrigin: localOrigin,
                    localDir: localDir,
                    curvature: c,
                    onePlusK: onePlusK
                )
                if polishedT > Self.minimumForwardStepMM {
                    candidateTimes.append(polishedT)
                }
            }

            guard let bestT = candidateTimes.min() else { return nil }
            tHit = bestT
            let hitX = localOrigin.x + bestT * localDir.x
            let hitY = localOrigin.y + bestT * localDir.y
            let r2 = hitX * hitX + hitY * hitY
            let radicand = max(0.0, 1.0 - onePlusK * c * c * r2)
            let sqrtTerm = sqrt(radicand)
            sagittaMM = (c * r2) / (1.0 + sqrtTerm)
            localHit = Vector3D(x: hitX, y: hitY, z: sagittaMM)

            // 显式曲面函数 F(x,y,z) = z - c*r^2/(1 + S) 的梯度: (-cx/S, -cy/S, 1)
            let safeS = max(1e-8, sqrtTerm)
            localNormal = Vector3D(
                x: -(c * hitX) / safeS,
                y: -(c * hitY) / safeS,
                z: 1.0
            ).normalized
        }

        let radialHeight = hypot(localHit.x, localHit.y)
        let withinAperture = radialHeight <= surface.clearApertureRadiusMM + 1e-7
        let blockedCenter = surface.centralObstructionRadiusMM > 1e-7
            && radialHeight < (surface.centralObstructionRadiusMM - 1e-7)
        let blockedSpider = checkSpiderVaneObstruction(
            localX: localHit.x,
            localY: localHit.y,
            radialHeight: radialHeight,
            surface: surface,
            perturbation: perturbation
        )

        let worldHit = perturbation.localToWorldPoint(localHit, surface: surface)
        let worldNormal = perturbation.localToWorldDirection(localNormal)
        let cosIncidence = abs(rayDirectionUnit.normalized.dot(worldNormal))

        return ConicIntersectionHit(
            rayParameterTMM: tHit,
            worldHitPointMM: worldHit,
            localHitPointMM: localHit,
            worldUnitNormal: worldNormal,
            radialHeightMM: radialHeight,
            surfaceSagittaMM: sagittaMM,
            cosIncidenceAngle: min(1.0, cosIncidence),
            isWithinClearAperture: withinAperture,
            isBlockedByCentralObstruction: blockedCenter,
            isBlockedBySpiderVane: blockedSpider
        )
    }

    private func polishConicParameter(
        initialT: Double,
        localOrigin: Vector3D,
        localDir: Vector3D,
        curvature c: Double,
        onePlusK: Double
    ) -> Double {
        var t = initialT
        var previousResidual = Double.greatestFiniteMagnitude
        for _ in 0..<4 {
            let px = localOrigin.x + t * localDir.x
            let py = localOrigin.y + t * localDir.y
            let pz = localOrigin.z + t * localDir.z
            let r2 = px * px + py * py
            let radicand = 1.0 - onePlusK * c * c * r2
            guard radicand > 1e-14 else { break }
            let sTerm = sqrt(radicand)
            let residual = pz - (c * r2) / (1.0 + sTerm)
            if abs(residual) < 1e-14 || abs(residual) >= previousResidual {
                break
            }
            let derivative = localDir.z - (c * (px * localDir.x + py * localDir.y)) / sTerm
            guard abs(derivative) > 1e-14 else { break }
            previousResidual = abs(residual)
            t -= residual / derivative
        }
        return t
    }

    private func checkSpiderVaneObstruction(
        localX: Double,
        localY: Double,
        radialHeight: Double,
        surface: OpticalSurface,
        perturbation: OpticalSurfacePerturbation
    ) -> Bool {
        guard perturbation.spiderVaneCount > 0,
              perturbation.spiderVaneThicknessMM > 1e-6,
              radialHeight > surface.centralObstructionRadiusMM,
              radialHeight <= surface.clearApertureRadiusMM
        else {
            return false
        }
        let halfWidth = perturbation.spiderVaneThicknessMM * 0.5
        let vaneCount = perturbation.spiderVaneCount
        let angleStep = AngleHelper.twoPi / Double(vaneCount)
        for index in 0..<vaneCount {
            // 将四叶蜘蛛架旋转半个扇区角（如 45°/135°/225°/315° X 形排布），避免水平与垂直子午追迹截面全线撞筋
            let theta = (Double(index) + 0.5) * angleStep
            let ux = cos(theta)
            let uy = sin(theta)
            let alongVane = localX * ux + localY * uy
            if alongVane >= 0.0 {
                let perpDist = abs(-localX * uy + localY * ux)
                if perpDist <= halfWidth {
                    return true
                }
            }
        }
        return false
    }
}

/// 【职责说明】：定义入瞳平面的射线发射采样分布策略（子午扇形、六方极环、正方形网格或基准主光/边缘光）。
/// 【设计模式】：采样分布模式枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum PupilSamplingPattern: Sendable, Codable, Equatable, Hashable {
    /// 子午面等间距光扇（主要渲染在光学长凳纵剖面画布上）。
    case meridionalFan(rayCount: Int)
    /// 六方等面积同心极环网格（用于消除点列图统计偏差与伪栅格纹）。
    case hexapolarRings(ringCount: Int)
    /// 笛卡尔正方形入瞳网格（裁剪至单位圆，适用于波前 OPD 均方根评估）。
    case cartesianGrid(dimension: Int)
    /// 极速五线诊断组合（轴上近轴、中带、边缘与上下离轴）。
    case chiefAndMarginal
}

/// 【职责说明】：配置多波长多视场三维光束批量追迹参数。
/// 【设计模式】：参数对象（Bundle Trace Config）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RayTraceBundleConfiguration: Sendable, Codable, Equatable {
    /// 需要追迹的波长列表（nm）。
    public let wavelengthsNm: [Double]
    /// 离轴视场极角（度）。
    public let fieldAngleDeg: Double
    /// 离轴视场方位角（度，默认 `90.0` 即沿 +Y 子午方向）。
    public let fieldAzimuthDeg: Double
    /// 二维点列图采样方式。
    public let spotSamplingPattern: PupilSamplingPattern
    /// 用于光学长凳横截面渲染的子午面光线条数。
    public let meridionalFanCount: Int
    /// 物距（`Double.infinity` 表示无穷远星光平行光束，有限正值表示有限距离点光源，单位：$\mathrm{mm}$）。
    public let objectDistanceMM: Double
    /// 射线发射起始平面相对入瞳第一光学面顶点的后退距离（单位：$\mathrm{mm}$）。
    public let launchBackoffMM: Double

    /// 适用于全屏点列图与消色差评测的默认高精度三色追迹预设。
    public static let standardDiagnostic = RayTraceBundleConfiguration(
        wavelengthsNm: FraunhoferSpectralLine.rgbThreeBand.map(\.wavelengthNm),
        fieldAngleDeg: 0.0,
        fieldAzimuthDeg: 90.0,
        spotSamplingPattern: .hexapolarRings(ringCount: 5),
        meridionalFanCount: 11,
        objectDistanceMM: .infinity,
        launchBackoffMM: 36.0
    )

    /// 适用于含紫光 g 线的复消色差四波段高清追迹预设。
    public static let apochromaticFourBand = RayTraceBundleConfiguration(
        wavelengthsNm: FraunhoferSpectralLine.fourBandApochromat.map(\.wavelengthNm),
        fieldAngleDeg: 0.0,
        fieldAzimuthDeg: 90.0,
        spotSamplingPattern: .hexapolarRings(ringCount: 6),
        meridionalFanCount: 13,
        objectDistanceMM: .infinity,
        launchBackoffMM: 36.0
    )

    /// 【业务意图】：构建多色三维光线束追迹配置。
    /// 【边界条件】：至少包含一个合法波长；子午扇至少 3 条光线；后退距离为正。
    /// 【副作用说明】：无。
    public init(
        wavelengthsNm: [Double] = FraunhoferSpectralLine.rgbThreeBand.map(\.wavelengthNm),
        fieldAngleDeg: Double = 0.0,
        fieldAzimuthDeg: Double = 90.0,
        spotSamplingPattern: PupilSamplingPattern = .hexapolarRings(ringCount: 5),
        meridionalFanCount: Int = 11,
        objectDistanceMM: Double = .infinity,
        launchBackoffMM: Double = 36.0
    ) {
        self.wavelengthsNm = wavelengthsNm.isEmpty ? [FraunhoferSpectralLine.eLine546.wavelengthNm] : wavelengthsNm
        self.fieldAngleDeg = min(15.0, max(-15.0, fieldAngleDeg))
        self.fieldAzimuthDeg = fieldAzimuthDeg
        self.spotSamplingPattern = spotSamplingPattern
        self.meridionalFanCount = max(3, meridionalFanCount)
        self.objectDistanceMM = objectDistanceMM
        self.launchBackoffMM = max(5.0, launchBackoffMM)
    }
}

/// 【职责说明】：汇总多波长批量光束追迹产出的子午截面轨迹、二维光瞳点列轨迹、各波长焦点位置与渐晕统计。
/// 【设计模式】：追迹批处理结果包（Trace Bundle Result）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PolychromaticBundleTraceResult: Sendable, Equatable {
    /// 主设计参考波长（nm）。
    public let primaryWavelengthNm: Double
    /// 追迹涵盖的所有波长数组（nm）。
    public let wavelengthsNm: [Double]
    /// 用于光学长凳长条横截面渲染的按波长归类的子午光束轨迹。
    public let meridionalTracesByWavelength: [Double: [RayPathTrace]]
    /// 用于焦面点列图与施特雷尔统计的二维入瞳光线轨迹。
    public let spotTracesByWavelength: [Double: [RayPathTrace]]
    /// 各波长近轴小孔径光线在光轴上的交汇 Z 坐标（$\mathrm{mm}$）。
    public let paraxialFocusZByWavelength: [Double: Double]
    /// 各波长边缘带光线在光轴上的交汇 Z 坐标（$\mathrm{mm}$）。
    public let marginalFocusZByWavelength: [Double: Double]
    /// 未被遮拦、成功抵达焦平面的光线数量。
    public let transmittedRayCount: Int
    /// 被孔径、中心副镜或支架拦截的总光线数量。
    public let vignettedRayCount: Int
    /// 因发生全内反射而提前中断的光线数量。
    public let tirTerminatedCount: Int
    /// 基于菲涅耳反射及镀膜效率估算的光学系统平均辐射通量透射率（`0.0 ~ 1.0`）。
    public let averageThroughput: Double

    /// 合并所有二维光瞳采样追迹路径。
    public var allSpotTraces: [RayPathTrace] {
        wavelengthsNm.flatMap { spotTracesByWavelength[$0] ?? [] }
    }

    /// 合并所有子午截面扇形光线路径。
    public var allMeridionalTraces: [RayPathTrace] {
        wavelengthsNm.flatMap { meridionalTracesByWavelength[$0] ?? [] }
    }

    /// 【业务意图】：初始化多波长光束批量追迹汇总。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        primaryWavelengthNm: Double,
        wavelengthsNm: [Double],
        meridionalTracesByWavelength: [Double: [RayPathTrace]],
        spotTracesByWavelength: [Double: [RayPathTrace]],
        paraxialFocusZByWavelength: [Double: Double],
        marginalFocusZByWavelength: [Double: Double],
        transmittedRayCount: Int,
        vignettedRayCount: Int,
        tirTerminatedCount: Int,
        averageThroughput: Double
    ) {
        self.primaryWavelengthNm = primaryWavelengthNm
        self.wavelengthsNm = wavelengthsNm
        self.meridionalTracesByWavelength = meridionalTracesByWavelength
        self.spotTracesByWavelength = spotTracesByWavelength
        self.paraxialFocusZByWavelength = paraxialFocusZByWavelength
        self.marginalFocusZByWavelength = marginalFocusZByWavelength
        self.transmittedRayCount = max(0, transmittedRayCount)
        self.vignettedRayCount = max(0, vignettedRayCount)
        self.tirTerminatedCount = max(0, tirTerminatedCount)
        self.averageThroughput = min(1.0, max(0.0, averageThroughput))
    }
}

/// 【职责说明】：记录单条光线在出瞳参考球面上的光程差（OPD）采样点，供波前像差与马雷夏尔施特雷尔比运算使用。
/// 【设计模式】：波前采样值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WavefrontOPDSample: Sendable, Codable, Equatable {
    /// 归一化光瞳坐标（`[-1, 1] x [-1, 1]`）。
    public let normalizedPupil: Vector2D
    /// 相对中心参考光线光程的光程差（单位：波长倍数 $\lambda$）。
    public let opdWaves: Double
    /// 相对中心参考光线光程的光程差（单位：$\mu\mathrm{m}$）。
    public let opdMicrons: Double

    /// 【业务意图】：构造单点出瞳波前光程差记录。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(normalizedPupil: Vector2D, opdWaves: Double, opdMicrons: Double) {
        self.normalizedPupil = normalizedPupil
        self.opdWaves = opdWaves
        self.opdMicrons = opdMicrons
    }
}

/// 【职责说明】：汇总出瞳二维光程差采样、去活塞平移均方根波前差（RMS WFE）及峰谷差（PV WFE）。
/// 【设计模式】：波前质量汇总值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WavefrontOPDSummary: Sendable, Codable, Equatable {
    /// 评测波长（nm）。
    public let wavelengthNm: Double
    /// 去均值（Piston-Removed）均方根波前差（单位：$\lambda$）。
    public let rmsWavefrontErrorWaves: Double
    /// 峰谷波前差（单位：$\lambda$）。
    public let peakToValleyWaves: Double
    /// 全光瞳采样点明细。
    public let samples: [WavefrontOPDSample]

    /// 【业务意图】：初始化波前光程差统计结果。
    /// 【边界条件】：波前差数值非负。
    /// 【副作用说明】：无。
    public init(
        wavelengthNm: Double,
        rmsWavefrontErrorWaves: Double,
        peakToValleyWaves: Double,
        samples: [WavefrontOPDSample]
    ) {
        self.wavelengthNm = wavelengthNm
        self.rmsWavefrontErrorWaves = max(0.0, rmsWavefrontErrorWaves)
        self.peakToValleyWaves = max(0.0, peakToValleyWaves)
        self.samples = samples
    }
}

/// 【职责说明】：执行完整三维光学镜组系统的序列光线追迹，处理折射 Snell 定律、反射镜面折转、全内反射拦截与多波长光线扇采样。
/// 【设计模式】：核心数值光学追迹引擎（Sequential Ray-Tracing Engine）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与纯确定性无状态计算原则。
public struct ConicSurfaceRayTracer: Sendable {
    private let dispersionRegistry: OpticalDispersionRegistry
    private let intersectionSolver: ConicSurfaceIntersectionSolver

    /// 【业务意图】：注入玻璃色散策略注册表与二次曲面求交器构建光线追迹引擎。
    /// 【边界条件】：默认使用内置标准 Sellmeier 注册表。
    /// 【副作用说明】：纯构造，无副作用。
    public init(
        dispersionRegistry: OpticalDispersionRegistry = .standard,
        intersectionSolver: ConicSurfaceIntersectionSolver = ConicSurfaceIntersectionSolver()
    ) {
        self.dispersionRegistry = dispersionRegistry
        self.intersectionSolver = intersectionSolver
    }

    /// 【业务意图】：按光学面顺序追迹单条光线直至焦平面，即使遇到光阑遮拦或全内反射亦记录诊断轨迹而非直接崩溃。
    /// 【边界条件】：光学系统无启用表面或波长超出玻璃透射带时抛出对应领域错误 `ApsisError`。
    /// 【副作用说明】：纯物理计算。
    public func traceSingleRay(
        _ initialSpec: RayInitialSpec,
        through train: OpticalTrain,
        perturbations: [UUID: OpticalSurfacePerturbation] = [:]
    ) throws -> RayPathTrace {
        try traceSingleRayWithTIRContext(
            initialSpec,
            through: train,
            perturbations: perturbations
        ).trace
    }

    /// 【业务意图】：执行单条光线追迹并保留全内反射界面处精确入射方向与法向量，供严格诊断模式计算真实入射角。
    /// 【边界条件】：未发生全内反射时返回的 `tirGeometry` 为 `nil`。
    /// 【副作用说明】：纯物理计算。
    private func traceSingleRayWithTIRContext(
        _ initialSpec: RayInitialSpec,
        through train: OpticalTrain,
        perturbations: [UUID: OpticalSurfacePerturbation]
    ) throws -> (trace: RayPathTrace, tirGeometry: (incomingDirection: Vector3D, surfaceNormal: Vector3D)?) {
        let activeSurfaces = train.activeSurfaces
        guard !activeSurfaces.isEmpty else {
            throw ApsisError.emptyOpticalTrain
        }
        guard initialSpec.wavelengthNm.isFinite, initialSpec.wavelengthNm > 0.0 else {
            throw ApsisError.invalidWavelength(nanometers: initialSpec.wavelengthNm)
        }

        // 预先校验光路涉及介质是否覆盖当前请求波长
        for surface in activeSurfaces {
            _ = try dispersionRegistry.refractiveIndex(for: surface.materialBefore, atWavelengthNm: initialSpec.wavelengthNm)
            _ = try dispersionRegistry.refractiveIndex(for: surface.materialAfter, atWavelengthNm: initialSpec.wavelengthNm)
        }

        var currentOrigin = initialSpec.originMM
        var currentDirection = initialSpec.directionUnit.normalized
        var currentIndex = 1.0
        var segments: [RaySegment] = []
        var totalOPL = 0.0
        var vignettedSurfaceID: UUID?
        var hitTIR = false
        var tirGeometry: (incomingDirection: Vector3D, surfaceNormal: Vector3D)?
        var lastHitWasReflective = false

        for surface in activeSurfaces {
            let perturbation = perturbations[surface.id] ?? .none
            guard let hit = intersectionSolver.intersect(
                rayOriginMM: currentOrigin,
                rayDirectionUnit: currentDirection,
                surface: surface,
                perturbation: perturbation
            ) else {
                vignettedSurfaceID = surface.id
                break
            }

            let segment = RaySegment(
                startMM: currentOrigin,
                endMM: hit.worldHitPointMM,
                wavelengthNm: initialSpec.wavelengthNm,
                refractiveIndex: currentIndex,
                isReflected: lastHitWasReflective,
                hitSurfaceID: surface.id
            )
            segments.append(segment)
            totalOPL += segment.opticalPathLengthMM

            guard hit.passesApertureMask else {
                vignettedSurfaceID = surface.id
                break
            }

            if surface.surfaceKind == .apertureStop {
                currentOrigin = hit.worldHitPointMM
                lastHitWasReflective = false
                continue
            }

            if surface.isReflective {
                currentDirection = currentDirection.reflected(acrossNormal: hit.worldUnitNormal).normalized
                currentOrigin = hit.worldHitPointMM
                lastHitWasReflective = true
                continue
            }

            // 根据光线当前行进方向选择入射介质与出射介质：正向 (+Z) 为 materialBefore -> materialAfter，逆向 (-Z) 互换
            let movingForwardZ = currentDirection.z >= 0.0
            let beforeGlass = movingForwardZ ? surface.materialBefore : surface.materialAfter
            let afterGlass = movingForwardZ ? surface.materialAfter : surface.materialBefore
            let n1 = try dispersionRegistry.refractiveIndex(for: beforeGlass, atWavelengthNm: initialSpec.wavelengthNm)
            let n2 = try dispersionRegistry.refractiveIndex(for: afterGlass, atWavelengthNm: initialSpec.wavelengthNm)

            let eta = n1 / max(1.0, n2)
            guard let refracted = currentDirection.refracted(unitNormal: hit.worldUnitNormal, etaRatio: eta) else {
                // 发生全内反射时记录精确入射矢量、法向量及向内部折返的幽灵示踪段后终止透射
                tirGeometry = (incomingDirection: currentDirection, surfaceNormal: hit.worldUnitNormal)
                let tirDirection = currentDirection.reflected(acrossNormal: hit.worldUnitNormal).normalized
                let ghostSegment = RaySegment(
                    startMM: hit.worldHitPointMM,
                    endMM: hit.worldHitPointMM + tirDirection * 24.0,
                    wavelengthNm: initialSpec.wavelengthNm,
                    refractiveIndex: n1,
                    isReflected: true,
                    hitSurfaceID: nil
                )
                segments.append(ghostSegment)
                hitTIR = true
                break
            }

            currentOrigin = hit.worldHitPointMM
            currentDirection = refracted
            currentIndex = n2
            lastHitWasReflective = false
        }

        // 若光线完整穿透全部表面且未遭遇渐晕或全反射，则延伸交于传感器焦平面 Z = focalPlaneZMillimeters
        var sensorHitMM: Vector2D?
        if vignettedSurfaceID == nil && !hitTIR {
            if abs(currentDirection.z) > 1e-12 {
                let tToSensor = (train.focalPlaneZMillimeters - currentOrigin.z) / currentDirection.z
                if tToSensor >= -2.0 {
                    let sensorPoint = currentOrigin + currentDirection * tToSensor
                    let finalSeg = RaySegment(
                        startMM: currentOrigin,
                        endMM: sensorPoint,
                        wavelengthNm: initialSpec.wavelengthNm,
                        refractiveIndex: currentIndex,
                        isReflected: lastHitWasReflective,
                        hitSurfaceID: nil
                    )
                    segments.append(finalSeg)
                    totalOPL += finalSeg.opticalPathLengthMM
                    sensorHitMM = Vector2D(x: sensorPoint.x, y: sensorPoint.y)
                }
            }
        }

        let radialSlope = hypot(currentDirection.x, currentDirection.y)
        let exitAngleRad = atan2(radialSlope, abs(currentDirection.z))

        let trace = RayPathTrace(
            initialSpec: initialSpec,
            segments: segments,
            finalSensorIntersectionMM: sensorHitMM,
            opticalPathLengthMM: totalOPL,
            vignettedAtSurfaceID: vignettedSurfaceID,
            terminatedByTotalInternalReflection: hitTIR,
            exitSlopeAngleRad: exitAngleRad
        )
        return (trace: trace, tirGeometry: tirGeometry)
    }

    /// 【业务意图】：以严格校验模式追迹单条光线，发生错失表面、孔径裁切或全内反射时抛出具体 `ApsisError`。
    /// 【边界条件】：适合精确教学诊断或单线单元测试断言异常路径。
    /// 【副作用说明】：纯函数。
    public func traceRayStrict(
        _ initialSpec: RayInitialSpec,
        through train: OpticalTrain,
        perturbations: [UUID: OpticalSurfacePerturbation] = [:]
    ) throws -> RayPathTrace {
        let (trace, tirGeometry) = try traceSingleRayWithTIRContext(
            initialSpec,
            through: train,
            perturbations: perturbations
        )
        if trace.terminatedByTotalInternalReflection {
            let incomingDirection = tirGeometry?.incomingDirection ?? initialSpec.directionUnit
            let surfaceNormal = tirGeometry?.surfaceNormal ?? Vector3D.unitZ
            let cosThetaI = abs(incomingDirection.normalized.dot(surfaceNormal.normalized))
            let incidenceDeg = acos(min(1.0, max(0.0, cosThetaI))) * 180.0 / Double.pi
            throw ApsisError.totalInternalReflection(
                wavelengthNm: initialSpec.wavelengthNm,
                incidenceDeg: incidenceDeg
            )
        }
        if let missedID = trace.vignettedAtSurfaceID {
            let active = train.activeSurfaces
            if let idx = active.firstIndex(where: { $0.id == missedID }) {
                throw ApsisError.missedOpticalSurface(
                    surfaceIndex: idx,
                    surfaceLabel: active[idx].label
                )
            }
            throw ApsisError.missedOpticalSurface(surfaceIndex: 0, surfaceLabel: "Aperture Stop")
        }
        return trace
    }

    /// 【业务意图】：针对入瞳平面执行多波长、多区域及可选离轴视场的三维成束追迹，产出子午光扇与点列图全套光路。
    /// 【边界条件】：空光学系统抛出 `ApsisError.emptyOpticalTrain`；无效波长抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯计算批处理。
    public func tracePolychromaticBundle(
        train: OpticalTrain,
        configuration: RayTraceBundleConfiguration = .standardDiagnostic,
        perturbations: [UUID: OpticalSurfacePerturbation] = [:]
    ) throws -> PolychromaticBundleTraceResult {
        let activeSurfaces = train.activeSurfaces
        guard !activeSurfaces.isEmpty else {
            throw ApsisError.emptyOpticalTrain
        }
        guard train.primaryWavelengthNm.isFinite, train.primaryWavelengthNm > 0.0 else {
            throw ApsisError.invalidWavelength(nanometers: train.primaryWavelengthNm)
        }
        for surface in activeSurfaces {
            _ = try dispersionRegistry.refractiveIndex(for: surface.materialBefore, atWavelengthNm: train.primaryWavelengthNm)
            _ = try dispersionRegistry.refractiveIndex(for: surface.materialAfter, atWavelengthNm: train.primaryWavelengthNm)
        }

        let effectiveFieldDeg = abs(configuration.fieldAngleDeg) > 1e-6
            ? configuration.fieldAngleDeg
            : train.fieldAngleDeg
        let entranceRadiusMM = train.entrancePupilDiameterMM * 0.5
        let firstVertexZ = activeSurfaces.first?.vertexZMillimeters ?? 0.0
        let launchZ = firstVertexZ - configuration.launchBackoffMM
        let fieldAzimuthRad = AngleHelper.degreesToRadians(configuration.fieldAzimuthDeg)
        let fieldAngleRad = AngleHelper.degreesToRadians(effectiveFieldDeg)

        let fanCoordinates = generatePupilCoordinates(
            pattern: .meridionalFan(rayCount: configuration.meridionalFanCount)
        )
        let spotCoordinates = generatePupilCoordinates(
            pattern: configuration.spotSamplingPattern
        )

        var meridionalMap: [Double: [RayPathTrace]] = [:]
        var spotMap: [Double: [RayPathTrace]] = [:]
        var paraxialFocusMap: [Double: Double] = [:]
        var marginalFocusMap: [Double: Double] = [:]

        var transmittedCount = 0
        var vignettedCount = 0
        var tirCount = 0

        for wavelength in configuration.wavelengthsNm {
            let tracePattern: ([Vector2D]) throws -> [RayPathTrace] = { coordinates in
                let specs = self.buildInitialRays(
                    pupilCoordinates: coordinates,
                    entranceRadiusMM: entranceRadiusMM,
                    firstSurfaceZ: firstVertexZ,
                    launchZ: launchZ,
                    fieldAngleRad: fieldAngleRad,
                    fieldAzimuthRad: fieldAzimuthRad,
                    objectDistanceMM: configuration.objectDistanceMM,
                    wavelengthNm: wavelength
                )
                return try specs.map {
                    try self.traceSingleRay($0, through: train, perturbations: perturbations)
                }
            }
            meridionalMap[wavelength] = try tracePattern(fanCoordinates)
            let spotTraces = try tracePattern(spotCoordinates)
            spotMap[wavelength] = spotTraces

            for trace in spotTraces {
                if trace.terminatedByTotalInternalReflection {
                    tirCount += 1
                } else if trace.vignettedAtSurfaceID != nil || !trace.reachedSensor {
                    vignettedCount += 1
                } else {
                    transmittedCount += 1
                }
            }

            if let paraxialZ = try traceAxialCrossingZ(
                pupilHeightMM: max(0.25, entranceRadiusMM * 0.04),
                wavelengthNm: wavelength,
                train: train,
                firstSurfaceZ: firstVertexZ,
                launchZ: launchZ,
                perturbations: perturbations
            ) {
                paraxialFocusMap[wavelength] = paraxialZ
            }

            if let marginalZ = try traceAxialCrossingZ(
                pupilHeightMM: entranceRadiusMM * 0.94,
                wavelengthNm: wavelength,
                train: train,
                firstSurfaceZ: firstVertexZ,
                launchZ: launchZ,
                perturbations: perturbations
            ) {
                marginalFocusMap[wavelength] = marginalZ
            }
        }

        let avgThroughput = try estimateSystemThroughput(
            surfaces: activeSurfaces,
            wavelengthNm: train.primaryWavelengthNm
        )

        return PolychromaticBundleTraceResult(
            primaryWavelengthNm: train.primaryWavelengthNm,
            wavelengthsNm: configuration.wavelengthsNm,
            meridionalTracesByWavelength: meridionalMap,
            spotTracesByWavelength: spotMap,
            paraxialFocusZByWavelength: paraxialFocusMap,
            marginalFocusZByWavelength: marginalFocusMap,
            transmittedRayCount: transmittedCount,
            vignettedRayCount: vignettedCount,
            tirTerminatedCount: tirCount,
            averageThroughput: avgThroughput
        )
    }

    /// 【业务意图】：利用黄金分割一维数值优化沿光轴搜索使弥散斑 RMS 半径最小的最佳焦面位置（最小弥散圆）。
    /// 【边界条件】：搜索窗口覆盖参考焦点前后各 `60 mm`，无可用光路时返回系统原焦面位置。
    /// 【副作用说明】：纯数值迭代搜索。
    public func findBestFocusZ(
        for train: OpticalTrain,
        wavelengthNm: Double,
        searchHalfSpanMM: Double = 60.0,
        perturbations: [UUID: OpticalSurfacePerturbation] = [:]
    ) throws -> Double {
        let activeSurfaces = train.activeSurfaces
        guard !activeSurfaces.isEmpty else {
            throw ApsisError.emptyOpticalTrain
        }

        let entranceRadiusMM = train.entrancePupilDiameterMM * 0.5
        let firstVertexZ = activeSurfaces.first?.vertexZMillimeters ?? 0.0
        let launchZ = firstVertexZ - 36.0
        let fieldAngleRad = AngleHelper.degreesToRadians(train.fieldAngleDeg)

        let coords = generatePupilCoordinates(pattern: .hexapolarRings(ringCount: 3))
        let specs = buildInitialRays(
            pupilCoordinates: coords,
            entranceRadiusMM: entranceRadiusMM,
            firstSurfaceZ: firstVertexZ,
            launchZ: launchZ,
            fieldAngleRad: fieldAngleRad,
            fieldAzimuthRad: Double.pi * 0.5,
            objectDistanceMM: .infinity,
            wavelengthNm: wavelengthNm
        )
        let traces = try specs.map { try traceSingleRay($0, through: train, perturbations: perturbations) }
        let exitRays: [(origin: Vector3D, dir: Vector3D)] = traces.compactMap { trace in
            guard trace.reachedSensor, let lastSeg = trace.segments.last else { return nil }
            let dir = (lastSeg.endMM - lastSeg.startMM).normalized
            guard abs(dir.z) > 1e-9 else { return nil }
            return (lastSeg.startMM, dir)
        }
        guard !exitRays.isEmpty else {
            return train.focalPlaneZMillimeters
        }

        // 优先使用近轴与边缘带交点均值锚定黄金分割初值，防止初始焦面离焦太远漏出窗口
        let paraxialEstimate = try traceAxialCrossingZ(
            pupilHeightMM: max(0.25, entranceRadiusMM * 0.05),
            wavelengthNm: wavelengthNm,
            train: train,
            firstSurfaceZ: firstVertexZ,
            launchZ: launchZ,
            perturbations: perturbations
        )
        let centerEstimate = paraxialEstimate ?? train.focalPlaneZMillimeters
        var a = centerEstimate - abs(searchHalfSpanMM)
        var b = centerEstimate + abs(searchHalfSpanMM)

        func rmsSpotSquaredAtZ(_ zPlane: Double) -> Double {
            var sumX = 0.0
            var sumY = 0.0
            var hits: [Vector2D] = []
            hits.reserveCapacity(exitRays.count)
            for ray in exitRays {
                let t = (zPlane - ray.origin.z) / ray.dir.z
                let px = ray.origin.x + t * ray.dir.x
                let py = ray.origin.y + t * ray.dir.y
                sumX += px
                sumY += py
                hits.append(Vector2D(x: px, y: py))
            }
            let count = Double(hits.count)
            let cx = sumX / count
            let cy = sumY / count
            var sumSq = 0.0
            for hit in hits {
                let dx = hit.x - cx
                let dy = hit.y - cy
                sumSq += dx * dx + dy * dy
            }
            return sumSq / count
        }

        let phi = (sqrt(5.0) - 1.0) * 0.5
        var c = b - phi * (b - a)
        var d = a + phi * (b - a)
        var fc = rmsSpotSquaredAtZ(c)
        var fd = rmsSpotSquaredAtZ(d)

        for _ in 0..<42 {
            if abs(b - a) < 1e-5 { break }
            if fc < fd {
                b = d
                d = c
                fd = fc
                c = b - phi * (b - a)
                fc = rmsSpotSquaredAtZ(c)
            } else {
                a = c
                c = d
                fc = fd
                d = a + phi * (b - a)
                fd = rmsSpotSquaredAtZ(d)
            }
        }
        return 0.5 * (a + b)
    }

    /// 【业务意图】：依据物理参考球面几何计算指定单色出瞳光束的精确光程差分布（OPD）及均方根波前差（$\lambda$）。
    /// 【边界条件】：至少需 3 条抵达焦平面的有效光线；不满足时安全返回零波前差总结。
    /// 【副作用说明】：纯函数。
    public func computeWavefrontOPD(
        traces: [RayPathTrace],
        wavelengthNm: Double,
        focalPlaneZMillimeters: Double
    ) -> WavefrontOPDSummary {
        let validTraces = traces.filter { $0.reachedSensor && $0.segments.count >= 2 && $0.finalSensorIntersectionMM != nil }
        guard validTraces.count >= 3 else {
            return WavefrontOPDSummary(
                wavelengthNm: wavelengthNm,
                rmsWavefrontErrorWaves: 0.0,
                peakToValleyWaves: 0.0,
                samples: []
            )
        }

        // 计算像面加权质心作为高斯参考球心 F
        var sumX = 0.0
        var sumY = 0.0
        for trace in validTraces {
            if let hit = trace.finalSensorIntersectionMM {
                sumX += hit.x
                sumY += hit.y
            }
        }
        let invN = 1.0 / Double(validTraces.count)
        let focusCenter = Vector3D(x: sumX * invN, y: sumY * invN, z: focalPlaneZMillimeters)

        // 选取最靠近光瞳中心的参考光线以确定基准参考球半径 R_ref
        let chiefTrace = validTraces.min {
            $0.initialSpec.normalizedPupilCoordinate.magnitudeSquared
                < $1.initialSpec.normalizedPupilCoordinate.magnitudeSquared
        } ?? validTraces[0]
        guard let chiefExitSeg = chiefTrace.segments.last else {
            return WavefrontOPDSummary(wavelengthNm: wavelengthNm, rmsWavefrontErrorWaves: 0.0, peakToValleyWaves: 0.0, samples: [])
        }
        let chiefExitPoint = chiefExitSeg.startMM
        let refRadius = max(1.0, chiefExitPoint.distance(to: focusCenter))

        var rawOPLs: [(pupil: Vector2D, oplMM: Double)] = []
        rawOPLs.reserveCapacity(validTraces.count)

        for trace in validTraces {
            guard let exitSegment = trace.segments.last else { continue }
            let exitPoint = exitSegment.startMM
            let exitDir = (exitSegment.endMM - exitSegment.startMM).normalized
            // 扣除末段至传感器直线长度，保留到达出瞳表面的累计光程
            let oplAtExitSurface = trace.opticalPathLengthMM - exitSegment.opticalPathLengthMM
            // 补偿倾斜波前平面起步相位偏差：-O_init · D_init
            let launchWavefrontCompensation = -trace.initialSpec.originMM.dot(trace.initialSpec.directionUnit)

            // 求解出瞳点沿 exitDir 到以 focusCenter 为圆心、半径为 refRadius 参考球面的近点交距 s
            let v = exitPoint - focusCenter
            let b = v.dot(exitDir)
            let c = v.magnitudeSquared - refRadius * refRadius
            let disc = b * b - c
            guard disc >= 0.0 else { continue }
            let sqrtDisc = sqrt(disc)
            let s1 = -b - sqrtDisc
            let s2 = -b + sqrtDisc
            let sToSphere = abs(s1) <= abs(s2) ? s1 : s2

            let totalSphereOPL = launchWavefrontCompensation
                + oplAtExitSurface
                + exitSegment.refractiveIndex * sToSphere
            rawOPLs.append((trace.initialSpec.normalizedPupilCoordinate, totalSphereOPL))
        }

        guard rawOPLs.count >= 3 else {
            return WavefrontOPDSummary(wavelengthNm: wavelengthNm, rmsWavefrontErrorWaves: 0.0, peakToValleyWaves: 0.0, samples: [])
        }

        let meanOPL = rawOPLs.reduce(0.0) { $0 + $1.oplMM } / Double(rawOPLs.count)
        let wavelengthMM = max(1e-6, wavelengthNm * 1e-6)
        var samples: [WavefrontOPDSample] = []
        samples.reserveCapacity(rawOPLs.count)

        var sumSqWaves = 0.0
        var minWaves = Double.greatestFiniteMagnitude
        var maxWaves = -Double.greatestFiniteMagnitude

        for entry in rawOPLs {
            let opdMM = entry.oplMM - meanOPL
            let opdMicrons = opdMM * 1_000.0
            let opdWaves = opdMM / wavelengthMM
            sumSqWaves += opdWaves * opdWaves
            minWaves = min(minWaves, opdWaves)
            maxWaves = max(maxWaves, opdWaves)
            samples.append(
                WavefrontOPDSample(
                    normalizedPupil: entry.pupil,
                    opdWaves: opdWaves,
                    opdMicrons: opdMicrons
                )
            )
        }

        let rmsWaves = sqrt(sumSqWaves / Double(samples.count))
        let pvWaves = max(0.0, maxWaves - minWaves)

        return WavefrontOPDSummary(
            wavelengthNm: wavelengthNm,
            rmsWavefrontErrorWaves: rmsWaves,
            peakToValleyWaves: pvWaves,
            samples: samples
        )
    }

    /// 【业务意图】：按指定采样图案在归一化单位圆内生成均匀或子午剖面光瞳坐标集合。
    /// 【边界条件】：自动过滤单位圆外部点并包含中心主光线 `(0, 0)`。
    /// 【副作用说明】：纯几何生成函数。
    public func generatePupilCoordinates(pattern: PupilSamplingPattern) -> [Vector2D] {
        switch pattern {
        case let .meridionalFan(rayCount):
            let n = max(3, rayCount)
            return (0..<n).map { idx in
                let fraction = -0.96 + 1.92 * (Double(idx) / Double(n - 1))
                return Vector2D(x: 0.0, y: fraction)
            }
        case let .hexapolarRings(ringCount):
            let rings = max(1, min(10, ringCount))
            var points: [Vector2D] = [.zero]
            for ring in 1...rings {
                let rho = 0.96 * (Double(ring) / Double(rings))
                let spokes = 6 * ring
                let phaseOffset = (ring % 2 == 0) ? (Double.pi / Double(spokes)) : 0.0
                for spoke in 0..<spokes {
                    let angle = phaseOffset + AngleHelper.twoPi * (Double(spoke) / Double(spokes))
                    points.append(Vector2D(x: rho * cos(angle), y: rho * sin(angle)))
                }
            }
            return points
        case let .cartesianGrid(dimension):
            let dim = max(3, min(21, dimension))
            var points: [Vector2D] = []
            for iy in 0..<dim {
                let py = -0.96 + 1.92 * (Double(iy) / Double(dim - 1))
                for ix in 0..<dim {
                    let px = -0.96 + 1.92 * (Double(ix) / Double(dim - 1))
                    if px * px + py * py <= 0.96 {
                        points.append(Vector2D(x: px, y: py))
                    }
                }
            }
            if points.isEmpty {
                points.append(.zero)
            }
            return points
        case .chiefAndMarginal:
            return [
                .zero,
                Vector2D(x: 0.0, y: 0.707),
                Vector2D(x: 0.0, y: -0.707),
                Vector2D(x: 0.94, y: 0.0),
                Vector2D(x: -0.94, y: 0.0),
                Vector2D(x: 0.0, y: 0.94),
                Vector2D(x: 0.0, y: -0.94)
            ]
        }
    }

    private func buildInitialRays(
        pupilCoordinates: [Vector2D],
        entranceRadiusMM: Double,
        firstSurfaceZ: Double,
        launchZ: Double,
        fieldAngleRad: Double,
        fieldAzimuthRad: Double,
        objectDistanceMM: Double,
        wavelengthNm: Double
    ) -> [RayInitialSpec] {
        let tanField = tan(fieldAngleRad)
        let cosAz = cos(fieldAzimuthRad)
        let sinAz = sin(fieldAzimuthRad)
        let backoff = firstSurfaceZ - launchZ

        if !objectDistanceMM.isFinite {
            // 无穷远平行星光：主光线过入瞳中心 (0, 0, firstSurfaceZ)，方向受离轴角倾斜
            let dir = Vector3D(
                x: sin(fieldAngleRad) * cosAz,
                y: sin(fieldAngleRad) * sinAz,
                z: cos(fieldAngleRad)
            ).normalized
            return pupilCoordinates.map { norm in
                let targetAtPupil = Vector3D(
                    x: norm.x * entranceRadiusMM,
                    y: norm.y * entranceRadiusMM,
                    z: firstSurfaceZ
                )
                let startOrigin = targetAtPupil - dir * (backoff / max(0.2, dir.z))
                return RayInitialSpec(
                    originMM: startOrigin,
                    directionUnit: dir,
                    wavelengthNm: wavelengthNm,
                    normalizedPupilCoordinate: norm
                )
            }
        }

        // 有限物距点光源：物点位于第一光学面前方 objectDistanceMM 处
        let safeDist = max(20.0, objectDistanceMM)
        let objectPoint = Vector3D(
            x: -safeDist * tanField * cosAz,
            y: -safeDist * tanField * sinAz,
            z: firstSurfaceZ - safeDist
        )
        return pupilCoordinates.map { norm in
            let pupilPoint = Vector3D(
                x: norm.x * entranceRadiusMM,
                y: norm.y * entranceRadiusMM,
                z: firstSurfaceZ
            )
            let dir = (pupilPoint - objectPoint).normalized
            let startOrigin = pupilPoint - dir * (backoff / max(0.2, dir.z))
            return RayInitialSpec(
                originMM: startOrigin,
                directionUnit: dir,
                wavelengthNm: wavelengthNm,
                normalizedPupilCoordinate: norm
            )
        }
    }

    private func traceAxialCrossingZ(
        pupilHeightMM: Double,
        wavelengthNm: Double,
        train: OpticalTrain,
        firstSurfaceZ: Double,
        launchZ: Double,
        perturbations: [UUID: OpticalSurfacePerturbation]
    ) throws -> Double? {
        // 对存在中心遮拦的望远镜，若采样高度落入遮拦内则自动上移至遮拦外缘安全区域
        let maxObstruction = train.activeSurfaces.map(\.centralObstructionRadiusMM).max() ?? 0.0
        let safeHeight = max(pupilHeightMM, maxObstruction > 0.5 ? maxObstruction + 1.5 : pupilHeightMM)
        let safeNormalizedY = safeHeight / max(1.0, train.entrancePupilDiameterMM * 0.5)
        let spec = RayInitialSpec(
            originMM: Vector3D(x: 0.0, y: safeHeight, z: launchZ),
            directionUnit: .unitZ,
            wavelengthNm: wavelengthNm,
            normalizedPupilCoordinate: Vector2D(x: 0.0, y: min(1.0, safeNormalizedY))
        )
        let trace = try traceSingleRay(spec, through: train, perturbations: perturbations)
        guard trace.reachedSensor,
              let lastSeg = trace.segments.last
        else {
            return nil
        }
        let dir = (lastSeg.endMM - lastSeg.startMM).normalized
        guard abs(dir.y) > 1e-10 else { return nil }
        let tAxis = -lastSeg.startMM.y / dir.y
        return lastSeg.startMM.z + tAxis * dir.z
    }

    private func estimateSystemThroughput(surfaces: [OpticalSurface], wavelengthNm: Double) throws -> Double {
        guard wavelengthNm.isFinite, wavelengthNm > 0.0 else {
            throw ApsisError.invalidWavelength(nanometers: wavelengthNm)
        }
        var cumulative = 1.0
        for surface in surfaces where surface.surfaceKind != .apertureStop {
            let n1 = try dispersionRegistry.refractiveIndex(for: surface.materialBefore, atWavelengthNm: wavelengthNm)
            let n2 = try dispersionRegistry.refractiveIndex(for: surface.materialAfter, atWavelengthNm: wavelengthNm)
            let fresnel = FresnelInteractionMetrics.evaluate(
                n1: n1,
                n2: n2,
                cosThetaI: 1.0,
                isReflective: surface.isReflective,
                coatingEfficiency: surface.coatingEfficiency
            )
            cumulative *= fresnel.transmittedThroughput
            if surface.centralObstructionRadiusMM > 0.0 && surface.clearApertureRadiusMM > surface.centralObstructionRadiusMM {
                let areaRatio = pow(surface.centralObstructionRadiusMM / surface.clearApertureRadiusMM, 2.0)
                cumulative *= max(0.1, 1.0 - areaRatio * 0.15)
            }
        }
        return min(1.0, max(0.0, cumulative))
    }
}
