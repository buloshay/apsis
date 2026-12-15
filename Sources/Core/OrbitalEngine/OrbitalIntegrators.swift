import Foundation

/// 【职责说明】：描述多层指数大气模型的单个高度带基准密度与标高参数（源自 US Standard Atmosphere 1976）。
/// 【设计模式】：分段物理参数值对象（Segmented Atmospheric Layer）。
/// 【设计原则】：遵循单一职责原则(SRP)与高空密度指数递减规律。
public struct AtmosphericDensityBand: Sendable, Codable, Equatable, Hashable {
    /// 高度带基准下限海拔 $h_0$（单位：$\mathrm{m}$）。
    public let baseAltitudeMeters: Double
    /// 基准海拔处大气密度 $\rho_0$（单位：$\mathrm{kg/m^3}$）。
    public let nominalDensityKgPerM3: Double
    /// 等温近似标高 $H$（单位：$\mathrm{m}$）。
    public let scaleHeightMeters: Double

    /// 【业务意图】：构造分段指数大气密度参数。
    /// 【边界条件】：标高至少钳制为 `100.0` 米以防指数发散，密度非负。
    /// 【副作用说明】：无。
    public init(
        baseAltitudeMeters: Double,
        nominalDensityKgPerM3: Double,
        scaleHeightMeters: Double
    ) {
        self.baseAltitudeMeters = baseAltitudeMeters
        self.nominalDensityKgPerM3 = max(0.0, nominalDensityKgPerM3)
        self.scaleHeightMeters = max(100.0, scaleHeightMeters)
    }
}

/// 【职责说明】：提供从海平面至外逸层（0 ~ 1,200 km）的多段指数地球大气密度模型，支撑低轨航天器阻力衰减仿真。
/// 【设计模式】：无状态大气查询引擎（Stateless Atmosphere Model）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum USStandardAtmosphereModel {
    /// 基于 US76 与 CIRA-72 平均太阳活动编制的典型高度带标高表。
    public static let earthBands: [AtmosphericDensityBand] = [
        AtmosphericDensityBand(baseAltitudeMeters: 0.0, nominalDensityKgPerM3: 1.225, scaleHeightMeters: 7_249.0),
        AtmosphericDensityBand(baseAltitudeMeters: 25_000.0, nominalDensityKgPerM3: 3.899e-2, scaleHeightMeters: 6_349.0),
        AtmosphericDensityBand(baseAltitudeMeters: 50_000.0, nominalDensityKgPerM3: 1.057e-3, scaleHeightMeters: 7_554.0),
        AtmosphericDensityBand(baseAltitudeMeters: 85_000.0, nominalDensityKgPerM3: 7.22e-6, scaleHeightMeters: 5_380.0),
        AtmosphericDensityBand(baseAltitudeMeters: 120_000.0, nominalDensityKgPerM3: 2.222e-8, scaleHeightMeters: 11_600.0),
        AtmosphericDensityBand(baseAltitudeMeters: 180_000.0, nominalDensityKgPerM3: 5.194e-10, scaleHeightMeters: 29_740.0),
        AtmosphericDensityBand(baseAltitudeMeters: 250_000.0, nominalDensityKgPerM3: 7.248e-11, scaleHeightMeters: 45_546.0),
        AtmosphericDensityBand(baseAltitudeMeters: 350_000.0, nominalDensityKgPerM3: 9.518e-12, scaleHeightMeters: 53_298.0),
        AtmosphericDensityBand(baseAltitudeMeters: 450_000.0, nominalDensityKgPerM3: 1.585e-12, scaleHeightMeters: 60_828.0),
        AtmosphericDensityBand(baseAltitudeMeters: 600_000.0, nominalDensityKgPerM3: 1.454e-13, scaleHeightMeters: 77_090.0),
        AtmosphericDensityBand(baseAltitudeMeters: 800_000.0, nominalDensityKgPerM3: 1.136e-14, scaleHeightMeters: 124_640.0),
        AtmosphericDensityBand(baseAltitudeMeters: 1_000_000.0, nominalDensityKgPerM3: 3.561e-15, scaleHeightMeters: 268_000.0)
    ]

    /// 【业务意图】：计算指定海拔高度处的大气质量密度 $\rho(h)$。
    /// 【边界条件】：高度超过 1,400 km 时指数衰减至极微弱值并在 $> 2,000\ \mathrm{km}$ 安全归零；负海拔按海平面截断或外推。
    /// 【副作用说明】：无。
    public static func densityKgPerM3(atAltitudeMeters altitudeMeters: Double) -> Double {
        guard altitudeMeters.isFinite else { return 0.0 }
        if altitudeMeters > 2_000_000.0 {
            return 0.0
        }
        let clampedAlt = max(0.0, altitudeMeters)
        var selected = earthBands[0]
        for band in earthBands where clampedAlt >= band.baseAltitudeMeters {
            selected = band
        }
        let exponent = -(clampedAlt - selected.baseAltitudeMeters) / selected.scaleHeightMeters
        return selected.nominalDensityKgPerM3 * exp(max(-80.0, exponent))
    }
}

/// 【职责说明】：描述轨道积分器中可组合开启的力学摄动模型（$J_2$ 扁率带谐项、指数大气阻力、太阳光压与共转风速）。
/// 【设计模式】：不可变参数配置策略对象（Perturbation Model Configuration）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public struct OrbitalPerturbationModel: Sendable, Codable, Equatable, Hashable {
    /// 是否启用二阶带谐项 $J_2$ 扁率摄动。
    public var enableJ2Oblateness: Bool
    /// 无量纲 $J_2$ 扁率系数（地球 WGS-84 为 $1.08262668 \times 10^{-3}$）。
    public var j2Coefficient: Double
    /// 扁率参考赤道半径 $R_{\mathrm{eq}}$（单位：$\mathrm{m}$）。
    public var referenceEquatorialRadiusMeters: Double
    /// 是否启用指数大气阻力衰减。
    public var enableAtmosphericDrag: Bool
    /// 航天器弹道系数 $B = C_d A / m$（单位：$\mathrm{m^2/kg}$）。
    public var ballisticCoefficientM2PerKg: Double
    /// 若为正值则覆盖多层模型，采用单层参考密度 $\rho_{\mathrm{ref}}$；为 `nil` 时启用 US76 分层模型。
    public var singleBandBaseDensityKgPerM3: Double?
    /// 单层指数模型参考高度 $h_{\mathrm{ref}}$（单位：$\mathrm{m}$）。
    public var singleBandReferenceAltitudeMeters: Double
    /// 单层指数模型标高 $H$（单位：$\mathrm{m}$）。
    public var singleBandScaleHeightMeters: Double
    /// 中心天体随自转角速度 $\omega_z$（用于计算大气随转相对风速，单位：$\mathrm{rad/s}$）。
    public var bodyAngularRotationRateRadPerSec: Double
    /// 是否启用炮弹模型太阳光压摄动。
    public var enableSolarRadiationPressure: Bool
    /// 航天器光压截面积质量比 $A_{\mathrm{srp}}/m$（单位：$\mathrm{m^2/kg}$）。
    public var srpAreaToMassM2PerKg: Double
    /// 表面反射系数 $C_R \in [1.0, 2.0]$。
    public var reflectivityCoefficient: Double
    /// 太阳光压辐射方向单位矢量（惯性系）。
    public var sunDirectionUnitIJK: Vector3D

    /// 纯净二体中心引力基准配置（无摄动，机械能与角动量严格守恒）。
    public static let pureTwoBody = OrbitalPerturbationModel()

    /// 地球 $J_2$ 扁率摄动标准配置（用于验证升交点退行与太阳同步/莫尔尼亚临界倾角）。
    public static let earthJ2Only = OrbitalPerturbationModel(
        enableJ2Oblateness: true,
        j2Coefficient: 1.082_626_68e-3,
        referenceEquatorialRadiusMeters: AstronomicalConstants.earthEquatorialRadiusMeters
    )

    /// 近地低轨全摄动配置（地球 $J_2$ + US76 指数大气阻力）。
    public static let earthLEOFullPerturbed = OrbitalPerturbationModel(
        enableJ2Oblateness: true,
        j2Coefficient: 1.082_626_68e-3,
        referenceEquatorialRadiusMeters: AstronomicalConstants.earthEquatorialRadiusMeters,
        enableAtmosphericDrag: true,
        ballisticCoefficientM2PerKg: 0.022,
        bodyAngularRotationRateRadPerSec: 7.292_115_9e-5
    )

    /// 【业务意图】：构造可定制组合轨道摄动模型。
    /// 【边界条件】：所有几何与材料系数钳制到非负物理合法域。
    /// 【副作用说明】：无。
    public init(
        enableJ2Oblateness: Bool = false,
        j2Coefficient: Double = 1.082_626_68e-3,
        referenceEquatorialRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        enableAtmosphericDrag: Bool = false,
        ballisticCoefficientM2PerKg: Double = 0.02,
        singleBandBaseDensityKgPerM3: Double? = nil,
        singleBandReferenceAltitudeMeters: Double = 400_000.0,
        singleBandScaleHeightMeters: Double = 58_200.0,
        bodyAngularRotationRateRadPerSec: Double = 7.292_115_9e-5,
        enableSolarRadiationPressure: Bool = false,
        srpAreaToMassM2PerKg: Double = 0.015,
        reflectivityCoefficient: Double = 1.3,
        sunDirectionUnitIJK: Vector3D = .unitX
    ) {
        self.enableJ2Oblateness = enableJ2Oblateness
        self.j2Coefficient = j2Coefficient
        self.referenceEquatorialRadiusMeters = max(1.0, referenceEquatorialRadiusMeters)
        self.enableAtmosphericDrag = enableAtmosphericDrag
        self.ballisticCoefficientM2PerKg = max(0.0, ballisticCoefficientM2PerKg)
        self.singleBandBaseDensityKgPerM3 = singleBandBaseDensityKgPerM3.map { max(0.0, $0) }
        self.singleBandReferenceAltitudeMeters = singleBandReferenceAltitudeMeters
        self.singleBandScaleHeightMeters = max(100.0, singleBandScaleHeightMeters)
        self.bodyAngularRotationRateRadPerSec = bodyAngularRotationRateRadPerSec
        self.enableSolarRadiationPressure = enableSolarRadiationPressure
        self.srpAreaToMassM2PerKg = max(0.0, srpAreaToMassM2PerKg)
        self.reflectivityCoefficient = min(2.0, max(0.0, reflectivityCoefficient))
        let sunNorm = sunDirectionUnitIJK.normalized
        self.sunDirectionUnitIJK = sunNorm.magnitudeSquared > 0.5 ? sunNorm : .unitX
    }

    /// 指示是否开启了任意非中心二体摄动项。
    public var hasActivePerturbations: Bool {
        enableJ2Oblateness || enableAtmosphericDrag || enableSolarRadiationPressure
    }

    /// 指示摄动是否仅依赖位置（保守力场，适合纯辛拆分）。
    public var isStrictlyPositionDependent: Bool {
        !enableAtmosphericDrag
    }

    /// 【业务意图】：计算位置相关的 $J_2$ 扁率摄动加速度 $\mathbf{a}_{J_2}(\mathbf{r})$。
    /// 【边界条件】：距离中心天体质心过近（$< 1\ \mathrm{m}$）时返回 `.zero`。
    /// 【副作用说明】：无。
    public func j2Acceleration(
        positionMeters rVec: Vector3D,
        gravitationalParameterMu mu: Double
    ) -> Vector3D {
        guard enableJ2Oblateness, abs(j2Coefficient) > 0.0 else { return .zero }
        let r2 = rVec.magnitudeSquared
        let r = sqrt(r2)
        guard r > 1e-9 else { return .zero }

        let re2 = referenceEquatorialRadiusMeters * referenceEquatorialRadiusMeters
        let r5 = r2 * r2 * r
        let zRatioSq = (rVec.z * rVec.z) / r2
        let factor = 1.5 * j2Coefficient * mu * re2 / r5
        let fiveZSq = 5.0 * zRatioSq

        return Vector3D(
            x: factor * rVec.x * (fiveZSq - 1.0),
            y: factor * rVec.y * (fiveZSq - 1.0),
            z: factor * rVec.z * (fiveZSq - 3.0)
        )
    }

    /// 【业务意图】：计算共转指数大气对航天器产生的阻力加速度 $\mathbf{a}_{\mathrm{drag}}(\mathbf{r}, \mathbf{v})$。
    /// 【边界条件】：海拔低于 `-50 km` 按截断深度防数值下溢；风速接近零时不施加推力。
    /// 【副作用说明】：无。
    public func dragAcceleration(
        positionMeters rVec: Vector3D,
        velocityMetersPerSecond vVec: Vector3D
    ) -> Vector3D {
        guard enableAtmosphericDrag, ballisticCoefficientM2PerKg > 0.0 else { return .zero }
        let r = rVec.magnitude
        let altitude = r - referenceEquatorialRadiusMeters
        let density: Double
        if let baseRho = singleBandBaseDensityKgPerM3 {
            let exponent = -(altitude - singleBandReferenceAltitudeMeters) / singleBandScaleHeightMeters
            density = baseRho * exp(min(30.0, max(-80.0, exponent)))
        } else {
            density = USStandardAtmosphereModel.densityKgPerM3(atAltitudeMeters: altitude)
        }
        guard density > 1e-22 else { return .zero }

        // 共转大气局部速度 v_atm = omega × r = (-omega_z * y, +omega_z * x, 0)
        let vAtm = Vector3D(
            x: -bodyAngularRotationRateRadPerSec * rVec.y,
            y: bodyAngularRotationRateRadPerSec * rVec.x,
            z: 0.0
        )
        let vRel = vVec - vAtm
        let vRelMag = vRel.magnitude
        guard vRelMag > 1e-6 else { return .zero }

        return vRel * (-0.5 * density * ballisticCoefficientM2PerKg * vRelMag)
    }

    /// 【业务意图】：计算 1 AU 基准下太阳光压对航天器施加的背向辐射加速度。
    /// 【边界条件】：默认采用 $P_\odot = 1361 / c \approx 4.5398 \times 10^{-6}\ \mathrm{N/m^2}$。
    /// 【副作用说明】：无。
    public func solarRadiationAcceleration() -> Vector3D {
        guard enableSolarRadiationPressure, srpAreaToMassM2PerKg > 0.0 else { return .zero }
        let solarPressure = AstronomicalConstants.solarConstantWattsPerSqM
            / AstronomicalConstants.speedOfLightMetersPerSec
        let mag = solarPressure * reflectivityCoefficient * srpAreaToMassM2PerKg
        return -sunDirectionUnitIJK * mag
    }

    /// 【业务意图】：汇总全部启用的非二体摄动加速度向量（不含主中心天体引力）。
    /// 【边界条件】：位置或速度无退化时准确返回矢量和。
    /// 【副作用说明】：无。
    public func perturbingAcceleration(for state: OrbitalStateVector) -> Vector3D {
        let j2 = j2Acceleration(
            positionMeters: state.positionMeters,
            gravitationalParameterMu: state.gravitationalParameterMu
        )
        let drag = dragAcceleration(
            positionMeters: state.positionMeters,
            velocityMetersPerSecond: state.velocityMetersPerSecond
        )
        let srp = solarRadiationAcceleration()
        return j2 + drag + srp
    }

    /// 【业务意图】：计算中心二体牛顿引力加速度叠加摄动加速度与外部给定加速度的总和。
    /// 【边界条件】：当距离小于 `1.0` 米时抛出 `ApsisError.degenerateOrbit`。
    /// 【副作用说明】：无。
    public func totalAcceleration(
        positionMeters rVec: Vector3D,
        velocityMetersPerSecond vVec: Vector3D,
        gravitationalParameterMu mu: Double,
        externalPerturbation: Vector3D = .zero
    ) throws -> Vector3D {
        let r2 = rVec.magnitudeSquared
        let r = sqrt(r2)
        guard r > 1e-9, r.isFinite else {
            throw ApsisError.degenerateOrbit(reason: "Gravitational singularity approached at radius \(r) m")
        }
        let centralGravity = rVec * (-mu / (r2 * r))
        let state = OrbitalStateVector(
            positionMeters: rVec,
            velocityMetersPerSecond: vVec,
            gravitationalParameterMu: mu
        )
        return centralGravity + perturbingAcceleration(for: state) + externalPerturbation
    }

    /// 【业务意图】：基于高斯摄动方程计算 $J_2$ 引起的升交点长期进动角速度 $\dot{\Omega}$（顺行轨向西退行，逆行轨向东进动）。
    /// 【边界条件】：仅适用闭合椭圆轨道；非闭合轨返回 `nil`。
    /// 【副作用说明】：纯解析公式计算。
    public func secularNodalPrecessionRateRadPerSec(elements: OrbitalElements) -> Double? {
        guard let n = elements.meanMotionRadPerSec else { return nil }
        let p = elements.semiLatusRectumMeters
        guard p > 1e-9 else { return nil }
        let reOverP = referenceEquatorialRadiusMeters / p
        return -1.5 * n * j2Coefficient * reOverP * reOverP * cos(elements.inclinationRad)
    }

    /// 【业务意图】：计算 $J_2$ 引起的近拱点幅角长期进动角速度 $\dot{\omega}$（验证 $i = \arccos(\sqrt{1/5}) \approx 63.435^\circ$ 莫尔尼亚临界倾角为零进动）。
    /// 【边界条件】：仅适用闭合椭圆轨道；非闭合轨返回 `nil`。
    /// 【副作用说明】：纯解析公式计算。
    public func secularApsidalPrecessionRateRadPerSec(elements: OrbitalElements) -> Double? {
        guard let n = elements.meanMotionRadPerSec else { return nil }
        let p = elements.semiLatusRectumMeters
        guard p > 1e-9 else { return nil }
        let reOverP = referenceEquatorialRadiusMeters / p
        let cosI = cos(elements.inclinationRad)
        return 0.75 * n * j2Coefficient * reOverP * reOverP * (5.0 * cosI * cosI - 1.0)
    }

    /// 【业务意图】：计算在给定轨道半长轴与离心率下达成太阳同步（$\dot{\Omega} = 360^\circ / 365.2422\ \mathrm{day}$）所需的逆行轨道倾角（度）。
    /// 【边界条件】：若轨道过高导致 $\cos i < -1$ 无法满足同步进动，返回 `nil`。
    /// 【副作用说明】：纯数学求解。
    public func sunSynchronousInclinationDeg(
        semiMajorAxisMeters: Double,
        eccentricity: Double = 0.0,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) -> Double? {
        guard semiMajorAxisMeters > referenceEquatorialRadiusMeters,
              eccentricity >= 0.0 && eccentricity < 1.0
        else {
            return nil
        }
        let targetRate = AngleHelper.twoPi / (365.242_189 * 86_400.0)
        let n = sqrt(mu / pow(semiMajorAxisMeters, 3.0))
        let p = semiMajorAxisMeters * (1.0 - eccentricity * eccentricity)
        let factor = -1.5 * n * j2Coefficient * pow(referenceEquatorialRadiusMeters / p, 2.0)
        guard abs(factor) > 1e-18 else { return nil }
        let cosI = targetRate / factor
        guard cosI >= -1.0 && cosI <= 1.0 else { return nil }
        return AngleHelper.radiansToDegrees(acos(cosI))
    }

    /// 莫尔尼亚零近地点进动临界倾角（$\arccos(1/\sqrt{5}) \approx 63.43495^\circ$）。
    public static let molniyaCriticalInclinationDeg: Double =
        AngleHelper.radiansToDegrees(acos(1.0 / sqrt(5.0)))
}

/// 【职责说明】：记录单条积分轨迹在物理不变量（机械能、角动量、离心率矢量）上的绝对与相对漂移诊断指标。
/// 【设计模式】：不变量审计值对象（Invariant Drift Report DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值稳定性可观测原则。
public struct IntegratorInvariantReport: Sendable, Codable, Equatable, Hashable {
    /// 采用的积分器类型。
    public let integratorKind: OrbitalIntegratorKind
    /// 总采样步数。
    public let sampleCount: Int
    /// 初始比机械能 $\varepsilon_0$（单位：$\mathrm{J/kg}$）。
    public let initialSpecificEnergy: Double
    /// 终点比机械能 $\varepsilon_T$（单位：$\mathrm{J/kg}$）。
    public let finalSpecificEnergy: Double
    /// 最大绝对能量相对漂移 $\max_t |\varepsilon(t) - \varepsilon_0| / \max(1, |\varepsilon_0|)$。
    public let maxRelativeEnergyDrift: Double
    /// 终点绝对能量相对漂移。
    public let finalRelativeEnergyDrift: Double
    /// 均方根能量相对误差。
    public let rmsRelativeEnergyDrift: Double
    /// 初始比角动量模长 $h_0$（单位：$\mathrm{m^2/s}$）。
    public let initialAngularMomentum: Double
    /// 最大角动量相对漂移 $\max_t |h(t) - h_0| / \max(1, h_0)$。
    public let maxRelativeAngularMomentumDrift: Double
    /// 终点角动量相对漂移。
    public let finalRelativeAngularMomentumDrift: Double
    /// 拉普拉斯-龙格-楞次离心率矢量最大偏移量 $\|\mathbf{e}(t) - \mathbf{e}_0\|$。
    public let maxEccentricityVectorDrift: Double
    /// 轨迹最低高度（相对天体表面，单位：$\mathrm{m}$）。
    public let minimumAltitudeMeters: Double
    /// 轨迹最高高度（单位：$\mathrm{m}$）。
    public let maximumAltitudeMeters: Double

    /// 【业务意图】：从无推力或含机动轨迹点列计算不变量漂移审计报表。
    /// 【边界条件】：点列为空时返回全零安全报表；包含机动脉冲时基准能量会自动按区间对齐或报告全局漂移。
    /// 【副作用说明】：纯统计归约。
    public static func analyze(
        samples: [OrbitalTrajectorySample],
        integratorKind: OrbitalIntegratorKind,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) -> IntegratorInvariantReport {
        guard let first = samples.first, let last = samples.last else {
            return IntegratorInvariantReport(
                integratorKind: integratorKind,
                sampleCount: 0,
                initialSpecificEnergy: 0.0,
                finalSpecificEnergy: 0.0,
                maxRelativeEnergyDrift: 0.0,
                finalRelativeEnergyDrift: 0.0,
                rmsRelativeEnergyDrift: 0.0,
                initialAngularMomentum: 0.0,
                maxRelativeAngularMomentumDrift: 0.0,
                finalRelativeAngularMomentumDrift: 0.0,
                maxEccentricityVectorDrift: 0.0,
                minimumAltitudeMeters: 0.0,
                maximumAltitudeMeters: 0.0
            )
        }

        let e0 = first.specificEnergy
        let eScale = max(1.0, abs(e0))
        let h0 = first.angularMomentumMagnitude
        let hScale = max(1.0, h0)

        let initialState = OrbitalStateVector(
            positionMeters: first.positionMeters,
            velocityMetersPerSecond: first.velocityMetersPerSecond,
            gravitationalParameterMu: mu
        )
        let eVec0 = initialState.eccentricityVector

        var maxEDrift = 0.0
        var sumSqEDrift = 0.0
        var maxHDrift = 0.0
        var maxLrlDrift = 0.0
        var minAlt = first.altitudeMeters
        var maxAlt = first.altitudeMeters

        for sample in samples {
            let eDrift = abs(sample.specificEnergy - e0) / eScale
            let hDrift = abs(sample.angularMomentumMagnitude - h0) / hScale
            maxEDrift = max(maxEDrift, eDrift)
            sumSqEDrift += eDrift * eDrift
            maxHDrift = max(maxHDrift, hDrift)

            let st = OrbitalStateVector(
                positionMeters: sample.positionMeters,
                velocityMetersPerSecond: sample.velocityMetersPerSecond,
                gravitationalParameterMu: mu
            )
            let lrlDrift = (st.eccentricityVector - eVec0).magnitude
            maxLrlDrift = max(maxLrlDrift, lrlDrift)

            minAlt = min(minAlt, sample.altitudeMeters)
            maxAlt = max(maxAlt, sample.altitudeMeters)
        }

        let finalEDrift = abs(last.specificEnergy - e0) / eScale
        let finalHDrift = abs(last.angularMomentumMagnitude - h0) / hScale
        let rmsEDrift = sqrt(sumSqEDrift / Double(samples.count))

        return IntegratorInvariantReport(
            integratorKind: integratorKind,
            sampleCount: samples.count,
            initialSpecificEnergy: e0,
            finalSpecificEnergy: last.specificEnergy,
            maxRelativeEnergyDrift: maxEDrift,
            finalRelativeEnergyDrift: finalEDrift,
            rmsRelativeEnergyDrift: rmsEDrift,
            initialAngularMomentum: h0,
            maxRelativeAngularMomentumDrift: maxHDrift,
            finalRelativeAngularMomentumDrift: finalHDrift,
            maxEccentricityVectorDrift: maxLrlDrift,
            minimumAltitudeMeters: minAlt,
            maximumAltitudeMeters: maxAlt
        )
    }

    /// 【业务意图】：显式构造不变量漂移审计报表。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        integratorKind: OrbitalIntegratorKind,
        sampleCount: Int,
        initialSpecificEnergy: Double,
        finalSpecificEnergy: Double,
        maxRelativeEnergyDrift: Double,
        finalRelativeEnergyDrift: Double,
        rmsRelativeEnergyDrift: Double,
        initialAngularMomentum: Double,
        maxRelativeAngularMomentumDrift: Double,
        finalRelativeAngularMomentumDrift: Double,
        maxEccentricityVectorDrift: Double,
        minimumAltitudeMeters: Double,
        maximumAltitudeMeters: Double
    ) {
        self.integratorKind = integratorKind
        self.sampleCount = sampleCount
        self.initialSpecificEnergy = initialSpecificEnergy
        self.finalSpecificEnergy = finalSpecificEnergy
        self.maxRelativeEnergyDrift = maxRelativeEnergyDrift
        self.finalRelativeEnergyDrift = finalRelativeEnergyDrift
        self.rmsRelativeEnergyDrift = rmsRelativeEnergyDrift
        self.initialAngularMomentum = initialAngularMomentum
        self.maxRelativeAngularMomentumDrift = maxRelativeAngularMomentumDrift
        self.finalRelativeAngularMomentumDrift = finalRelativeAngularMomentumDrift
        self.maxEccentricityVectorDrift = maxEccentricityVectorDrift
        self.minimumAltitudeMeters = minimumAltitudeMeters
        self.maximumAltitudeMeters = maximumAltitudeMeters
    }
}

/// 【职责说明】：记录四种积分器在相同初值与步长下长时仿真对比benchmark单条成绩。
/// 【设计模式】：对比基准条目值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct IntegratorComparisonEntry: Sendable, Codable, Equatable {
    /// 积分器标识。
    public let kind: OrbitalIntegratorKind
    /// 英文名称。
    public let displayName: String
    /// 截断阶数。
    public let accuracyOrder: Int
    /// 是否辛几何保结构。
    public let isSymplectic: Bool
    /// 对应轨迹不变量统计报告。
    public let invariantReport: IntegratorInvariantReport
    /// 终端状态与解析真解的位置误差（单位：$\mathrm{m}$；仅纯二体对照时有严格意义）。
    public let terminalPositionErrorMeters: Double

    /// 【业务意图】：构建积分器基准对比子项。
    /// 【边界条件】：误差非负。
    /// 【副作用说明】：无。
    public init(
        kind: OrbitalIntegratorKind,
        displayName: String,
        accuracyOrder: Int,
        isSymplectic: Bool,
        invariantReport: IntegratorInvariantReport,
        terminalPositionErrorMeters: Double
    ) {
        self.kind = kind
        self.displayName = displayName
        self.accuracyOrder = accuracyOrder
        self.isSymplectic = isSymplectic
        self.invariantReport = invariantReport
        self.terminalPositionErrorMeters = max(0.0, terminalPositionErrorMeters)
    }
}

/// 【职责说明】：封装多种积分策略长时数值稳定性对比的完整实验结论。
/// 【设计模式】：基准对比报表值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct IntegratorBenchmarkReport: Sendable, Codable, Equatable {
    /// 仿真传播总时间（秒）。
    public let durationSeconds: Double
    /// 离散积分步长（秒）。
    public let stepSizeSeconds: Double
    /// 各策略详细对比项。
    public let entries: [IntegratorComparisonEntry]
    /// 英文结论摘要（阐明辛几何积分器在长时能量守恒上的优势）。
    public let summaryNote: String

    /// 【业务意图】：构建积分器稳定性对比报告。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        durationSeconds: Double,
        stepSizeSeconds: Double,
        entries: [IntegratorComparisonEntry],
        summaryNote: String
    ) {
        self.durationSeconds = durationSeconds
        self.stepSizeSeconds = stepSizeSeconds
        self.entries = entries
        self.summaryNote = summaryNote
    }
}

/// 【职责说明】：统一封装跨积分器的轨道分段推进、时间对齐采样、脉冲与有限推力变轨应用内核，消除四套积分实现中的重复循环逻辑。
/// 【设计模式】：模板方法内核（Template Integration Kernel）。
/// 【设计原则】：遵循 DRY 与单一职责原则(SRP)。
public enum OrbitalIntegrationKernel {
    /// 单次轨迹积分允许的最大步数上限，防止用户极端微小步长导致内存耗尽。
    public static let maxAllowedPhysicsSteps: Int = 60_000

    /// 【业务意图】：将局部轨道系 RTN/VNB 增量转换为惯性系三维 $\Delta \mathbf{v}$ 矢量。
    /// 【边界条件】：顺行方向优先沿瞬时速度单位矢量 $\hat{v}$，法向沿角动量方向 $\hat{h}$，径向正交完成右手坐标系。
    /// 【副作用说明】：无。
    public static func burnVectorInertial(
        for state: OrbitalStateVector,
        deltaVRTN: Vector3D
    ) -> Vector3D {
        let rHat = state.positionMeters.normalized
        let vMag = state.velocityMetersPerSecond.magnitude
        let hVec = state.specificAngularMomentumVector
        let nHat = hVec.magnitude > 1e-6 ? hVec.normalized : .unitZ

        // 顺行轴与速度方向严格一致（在椭圆任意点施加 prograde 均直接改变比动能），
        // 径向轴由 vHat × nHat 构成严格正交局部坐标系。
        let progradeHat = vMag > 1e-9 ? (state.velocityMetersPerSecond / vMag) : nHat.cross(rHat).normalized
        let radialOrthogonalHat = progradeHat.cross(nHat).normalized

        return radialOrthogonalHat * deltaVRTN.x
            + progradeHat * deltaVRTN.y
            + nHat * deltaVRTN.z
    }

    /// 【业务意图】：根据持续推力节点计算在指定区间中点处施加的等效微扰加速度矢量。
    /// 【边界条件】：瞬时脉冲节点（`burnDurationSeconds <= 1e-6`）不产生连续推力加速度。
    /// 【副作用说明】：无。
    public static func continuousBurnAcceleration(
        atElapsedSeconds t: Double,
        state: OrbitalStateVector,
        burnNodes: [ManeuverBurnNode]
    ) -> Vector3D {
        var total = Vector3D.zero
        for node in burnNodes where node.isEnabled && node.burnDurationSeconds > 1e-6 {
            let start = node.triggerEpochSeconds
            let end = start + node.burnDurationSeconds
            if t >= start && t <= end {
                let accelRTN = node.deltaVVectorRTN / node.burnDurationSeconds
                total = total + burnVectorInertial(for: state, deltaVRTN: accelRTN)
            }
        }
        return total
    }

    /// 【业务意图】：从给定瞬时状态构造 `OrbitalTrajectorySample` 采样记录（含实时真近点角与海拔计算）。
    /// 【边界条件】：近正圆或直线退化轨道安全返回 `0.0` 真近点角，避免崩溃。
    /// 【副作用说明】：无。
    public static func makeSample(
        elapsedSeconds: Double,
        state: OrbitalStateVector,
        centralBodyRadiusMeters: Double
    ) -> OrbitalTrajectorySample {
        let r = state.radiusMeters
        let hVec = state.specificAngularMomentumVector
        let h = hVec.magnitude
        let eVec = state.eccentricityVector
        let e = eVec.magnitude
        let trueAnom: Double
        if e > 1e-9 && r > 1e-9 {
            let cosNu = min(1.0, max(-1.0, eVec.dot(state.positionMeters) / (e * r)))
            trueAnom = state.positionMeters.dot(state.velocityMetersPerSecond) >= 0.0
                ? acos(cosNu)
                : (AngleHelper.twoPi - acos(cosNu))
        } else if r > 1e-9 {
            trueAnom = AngleHelper.wrapZeroToTwoPi(atan2(state.positionMeters.y, state.positionMeters.x))
        } else {
            trueAnom = 0.0
        }

        return OrbitalTrajectorySample(
            elapsedSeconds: elapsedSeconds,
            positionMeters: state.positionMeters,
            velocityMetersPerSecond: state.velocityMetersPerSecond,
            trueAnomalyRad: trueAnom,
            specificEnergy: state.specificEnergy,
            angularMomentumMagnitude: h,
            altitudeMeters: r - centralBodyRadiusMeters
        )
    }

    /// 【业务意图】：执行完整多段轨迹传播调度：在瞬时脉冲机动精确时刻切片并应用 $\Delta \mathbf{v}$，按自适应采样密度输出轨迹点列。
    /// 【边界条件】：强制校验输入时长、步长及状态有限性；当步数超过上限时安全提升实际积分步长并保持采样精确到达终点。
    /// 【副作用说明】：纯计算生成采样点数组。
    public static func integrateTrajectory(
        initialState: OrbitalStateVector,
        durationSeconds: Double,
        stepSizeSeconds: Double,
        centralBodyRadiusMeters: Double,
        burnNodes: [ManeuverBurnNode],
        perturbationModel: OrbitalPerturbationModel,
        stepHandler: (_ state: OrbitalStateVector, _ elapsedStart: Double, _ dt: Double, _ activeNodes: [ManeuverBurnNode]) throws -> OrbitalStateVector
    ) throws -> [OrbitalTrajectorySample] {
        guard initialState.positionMeters.isFinite,
              initialState.velocityMetersPerSecond.isFinite,
              initialState.radiusMeters > 1e-9
        else {
            throw ApsisError.invalidOrbitalState(detail: "Initial state vector is non-finite or singular")
        }

        let totalDuration = max(1.0, durationSeconds)
        let rawStep = stepSizeSeconds.isFinite && stepSizeSeconds > 0.0 ? stepSizeSeconds : (totalDuration / 360.0)
        let minSafeStep = totalDuration / Double(maxAllowedPhysicsSteps)
        let physicsStep = max(minSafeStep, min(totalDuration, rawStep))

        let activeNodes = burnNodes
            .filter { $0.isEnabled }
            .sorted { $0.triggerEpochSeconds < $1.triggerEpochSeconds }

        for node in activeNodes where !node.deltaVVectorRTN.isFinite {
            throw ApsisError.invalidBurnNode(nodeID: node.id, reason: "Burn delta-v contains non-finite values")
        }

        let impulsiveEvents = activeNodes.filter {
            $0.burnDurationSeconds <= 1e-6 && $0.triggerEpochSeconds <= totalDuration + 1e-9
        }
        var appliedImpulsiveIDs = Set<UUID>()

        // 构建确定性事件断点（包含瞬时机动时刻及连续点火起止时刻）
        var breakpoints: [Double] = [0.0, totalDuration]
        for node in activeNodes {
            if node.triggerEpochSeconds > 0.0 && node.triggerEpochSeconds < totalDuration {
                breakpoints.append(node.triggerEpochSeconds)
            }
            if node.burnDurationSeconds > 1e-6 {
                let endT = node.triggerEpochSeconds + node.burnDurationSeconds
                if endT > 0.0 && endT < totalDuration {
                    breakpoints.append(endT)
                }
            }
        }
        breakpoints.sort()

        // 合并过于接近的断点
        var mergedBreakpoints: [Double] = []
        for bp in breakpoints {
            if let last = mergedBreakpoints.last, abs(bp - last) < 1e-7 {
                continue
            }
            mergedBreakpoints.append(bp)
        }
        if mergedBreakpoints.last != totalDuration {
            mergedBreakpoints.append(totalDuration)
        }

        // 若采样点过于密集，按约 720 个采样点降采样记录以兼顾高步频物理精度与轻量绘图内存
        let estimatedPhysicsSteps = max(1, Int(ceil(totalDuration / physicsStep)))
        let outputStride = max(1, estimatedPhysicsSteps / 720)

        var currentState = initialState
        var samples: [OrbitalTrajectorySample] = []
        samples.reserveCapacity(min(1200, estimatedPhysicsSteps + activeNodes.count * 2 + 2))

        // 应用 t == 0 处的初始瞬时脉冲机动
        if applyImpulsiveBurns(
            atEpochSeconds: 0.0,
            toleranceSeconds: 1e-7,
            state: &currentState,
            impulsiveEvents: impulsiveEvents,
            appliedIDs: &appliedImpulsiveIDs
        ) {
            // 初始瞬时脉冲已并入第 0 个采样点
        }

        samples.append(makeSample(elapsedSeconds: 0.0, state: currentState, centralBodyRadiusMeters: centralBodyRadiusMeters))

        var globalStepIndex = 0
        for segIndex in 0..<(mergedBreakpoints.count - 1) {
            let segStart = mergedBreakpoints[segIndex]
            let segEnd = mergedBreakpoints[segIndex + 1]
            let segSpan = segEnd - segStart
            guard segSpan > 1e-9 else { continue }

            let subSteps = max(1, Int(ceil(segSpan / physicsStep)))
            let dt = segSpan / Double(subSteps)
            var tLocal = segStart

            for sub in 0..<subSteps {
                let isSegmentEnd = (sub == subSteps - 1)
                currentState = try stepHandler(currentState, tLocal, dt, activeNodes)
                tLocal = isSegmentEnd ? segEnd : (segStart + Double(sub + 1) * dt)
                globalStepIndex += 1

                guard currentState.positionMeters.isFinite,
                      currentState.velocityMetersPerSecond.isFinite,
                      currentState.radiusMeters > 1e-9
                else {
                    throw ApsisError.numericalDivergence(
                        step: globalStepIndex,
                        residual: currentState.radiusMeters
                    )
                }

                let didApplyBurnAtStepEnd = isSegmentEnd && applyImpulsiveBurns(
                    atEpochSeconds: segEnd,
                    toleranceSeconds: 1e-6,
                    state: &currentState,
                    impulsiveEvents: impulsiveEvents,
                    appliedIDs: &appliedImpulsiveIDs
                )

                let isFinalPoint = (segIndex == mergedBreakpoints.count - 2) && isSegmentEnd
                if isFinalPoint || didApplyBurnAtStepEnd || (globalStepIndex % outputStride == 0) {
                    samples.append(
                        makeSample(
                            elapsedSeconds: tLocal,
                            state: currentState,
                            centralBodyRadiusMeters: centralBodyRadiusMeters
                        )
                    )
                }
            }
        }

        _ = perturbationModel
        return samples
    }

    @discardableResult
    private static func applyImpulsiveBurns(
        atEpochSeconds epoch: Double,
        toleranceSeconds: Double,
        state: inout OrbitalStateVector,
        impulsiveEvents: [ManeuverBurnNode],
        appliedIDs: inout Set<UUID>
    ) -> Bool {
        var didApply = false
        for node in impulsiveEvents where !appliedIDs.contains(node.id) && abs(node.triggerEpochSeconds - epoch) <= toleranceSeconds {
            let dv = burnVectorInertial(for: state, deltaVRTN: node.deltaVVectorRTN)
            state = OrbitalStateVector(
                positionMeters: state.positionMeters,
                velocityMetersPerSecond: state.velocityMetersPerSecond + dv,
                epochJulianDate: state.epochJulianDate,
                gravitationalParameterMu: state.gravitationalParameterMu
            )
            appliedIDs.insert(node.id)
            didApply = true
        }
        return didApply
    }
}

/// 【职责说明】：细化轨道积分策略契约，为支持组合摄动模型的具体数值与解析积分器提供统一单步、全程轨迹与自定义摄动转发能力。
/// 【设计模式】：模板方法扩展协议（Refined Strategy Protocol）。
/// 【设计原则】：遵循 DRY 与开闭原则(OCP)，彻底消除各积分策略间的重复胶水代码。
public protocol PerturbationAwareOrbitalIntegratorStrategy: OrbitalIntegratorStrategy {
    /// 当前策略关联的默认力学摄动配置。
    var perturbationModel: OrbitalPerturbationModel { get }

    /// 【业务意图】：结合显式注入的摄动模型与外部附加推力执行非零时间步推进。
    /// 【边界条件】：出现中心奇异性或发散时抛出 `ApsisError`。
    /// 【副作用说明】：纯函数。
    func advanceNonZeroStep(_ state: OrbitalStateVector, dt: Double, externalPerturbation: Vector3D, model: OrbitalPerturbationModel) throws -> OrbitalStateVector

    /// 【业务意图】：基于当前积分器策略原型返回注入指定力学摄动配置的新策略实例，支持开闭扩展而不依赖具体类型分支。
    /// 【边界条件】：原策略保持不可变；默认实现通过策略适配器绑定新摄动配置并保留原步进算法。
    /// 【副作用说明】：纯值构造，无副作用。
    func withPerturbation(_ perturbation: OrbitalPerturbationModel) -> any OrbitalIntegratorStrategy
}

public extension PerturbationAwareOrbitalIntegratorStrategy {
    /// 【业务意图】：为自定义摄动感知积分器提供默认多态摄动绑定工厂实现，使新注册策略无需额外样板代码即可适配动态摄动模型。
    /// 【边界条件】：通过 `PerturbationBoundIntegratorStrategy` 透传原策略的算法属性、单步推进与轨迹积分实现。
    /// 【副作用说明】：纯值构造。
    func withPerturbation(_ perturbation: OrbitalPerturbationModel) -> any OrbitalIntegratorStrategy {
        PerturbationBoundIntegratorStrategy(base: self, perturbationModel: perturbation)
    }
    /// 【业务意图】：使用内置默认摄动模型实现协议标准单步推进接口。
    /// 【边界条件】：透传内层步进异常。
    /// 【副作用说明】：无。
    func stepState(
        _ state: OrbitalStateVector,
        deltaTimeSeconds: Double,
        perturbingAcceleration: Vector3D = .zero
    ) throws -> OrbitalStateVector {
        guard abs(deltaTimeSeconds) > 1e-12 else { return state }
        return try advanceNonZeroStep(
            state,
            dt: deltaTimeSeconds,
            externalPerturbation: perturbingAcceleration,
            model: perturbationModel
        )
    }

    /// 【业务意图】：使用内置默认摄动模型生成全任务轨道采样序列。
    /// 【边界条件】：符合 `OrbitalIntegratorStrategy` 协议。
    /// 【副作用说明】：无。
    func integrateTrajectory(
        initialState: OrbitalStateVector,
        durationSeconds: Double,
        stepSizeSeconds: Double,
        centralBodyRadiusMeters: Double,
        burnNodes: [ManeuverBurnNode]
    ) throws -> [OrbitalTrajectorySample] {
        try integrateTrajectory(
            initialState: initialState,
            durationSeconds: durationSeconds,
            stepSizeSeconds: stepSizeSeconds,
            centralBodyRadiusMeters: centralBodyRadiusMeters,
            burnNodes: burnNodes,
            perturbationModel: perturbationModel
        )
    }

    /// 【业务意图】：支持外部传入动态摄动模型运行轨迹传播并精准嵌入机动节点。
    /// 【边界条件】：同 `OrbitalIntegrationKernel.integrateTrajectory`。
    /// 【副作用说明】：无。
    func integrateTrajectory(
        initialState: OrbitalStateVector,
        durationSeconds: Double,
        stepSizeSeconds: Double,
        centralBodyRadiusMeters: Double,
        burnNodes: [ManeuverBurnNode],
        perturbationModel customModel: OrbitalPerturbationModel
    ) throws -> [OrbitalTrajectorySample] {
        try OrbitalIntegrationKernel.integrateTrajectory(
            initialState: initialState,
            durationSeconds: durationSeconds,
            stepSizeSeconds: stepSizeSeconds,
            centralBodyRadiusMeters: centralBodyRadiusMeters,
            burnNodes: burnNodes,
            perturbationModel: customModel
        ) { state, elapsedStart, dt, activeNodes in
            guard abs(dt) > 1e-12 else { return state }
            let midBurnAccel = OrbitalIntegrationKernel.continuousBurnAcceleration(
                atElapsedSeconds: elapsedStart + 0.5 * dt,
                state: state,
                burnNodes: activeNodes
            )
            return try self.advanceNonZeroStep(
                state,
                dt: dt,
                externalPerturbation: midBurnAccel,
                model: customModel
            )
        }
    }
}

/// 【职责说明】：实现基于开普勒解析推进（含外部微扰下的 Wisdom-Holman 辛 kick-drift-kick 拆分）的解析积分策略。
/// 【设计模式】：策略模式（Concrete Strategy: Kepler Analytic / Wisdom-Holman）。
/// 【设计原则】：遵循开闭原则(OCP)与里氏替换原则(LSP)。
public struct KeplerAnalyticIntegratorStrategy: PerturbationAwareOrbitalIntegratorStrategy {
    /// 默认附加摄动模型。
    public let perturbationModel: OrbitalPerturbationModel

    /// 【业务意图】：初始化开普勒解析积分器策略。
    /// 【边界条件】：默认采用纯净二体基准模型。
    /// 【副作用说明】：无。
    public init(perturbationModel: OrbitalPerturbationModel = .pureTwoBody) {
        self.perturbationModel = perturbationModel
    }

    /// 策略种类标识 `.keplerAnalytic`。
    public var kind: OrbitalIntegratorKind { .keplerAnalytic }
    /// 英文可读算法名称。
    public var displayName: String { "Kepler Analytic" }
    /// 解析二体精度等价阶数（标称 16 阶机器精度）。
    public var accuracyOrder: Int { 16 }
    /// 属于保持相空间辛结构的几何精准传播器。
    public var isSymplectic: Bool { true }

    /// 【业务意图】：返回保留开普勒解析算法并绑定指定力学摄动模型的新策略实例。
    /// 【边界条件】：纯值构造，原策略实例保持不可变。
    /// 【副作用说明】：无。
    public func withPerturbation(_ perturbation: OrbitalPerturbationModel) -> any OrbitalIntegratorStrategy {
        KeplerAnalyticIntegratorStrategy(perturbationModel: perturbation)
    }

    /// 【业务意图】：结合给定摄动模型执行单步开普勒解析或 Wisdom-Holman 辛拆分步进。
    /// 【边界条件】：步长已由外部保证非零。
    /// 【副作用说明】：无。
    public func advanceNonZeroStep(_ state: OrbitalStateVector, dt: Double, externalPerturbation: Vector3D, model: OrbitalPerturbationModel) throws -> OrbitalStateVector {
        let hasExtra = model.hasActivePerturbations || externalPerturbation.magnitudeSquared > 1e-24
        if !hasExtra {
            return try KeplerSolver.propagateUniversalVariable(state: state, deltaTimeSeconds: dt)
        }

        let halfDt = 0.5 * dt
        let aStart = model.perturbingAcceleration(for: state) + externalPerturbation
        let kickedStart = OrbitalStateVector(
            positionMeters: state.positionMeters,
            velocityMetersPerSecond: state.velocityMetersPerSecond + aStart * halfDt,
            epochJulianDate: state.epochJulianDate,
            gravitationalParameterMu: state.gravitationalParameterMu
        )
        let drifted = try KeplerSolver.propagateUniversalVariable(state: kickedStart, deltaTimeSeconds: dt)
        let aEnd = model.perturbingAcceleration(for: drifted) + externalPerturbation
        return OrbitalStateVector(
            positionMeters: drifted.positionMeters,
            velocityMetersPerSecond: drifted.velocityMetersPerSecond + aEnd * halfDt,
            epochJulianDate: drifted.epochJulianDate,
            gravitationalParameterMu: drifted.gravitationalParameterMu
        )
    }
}

/// 【职责说明】：实现二阶辛速度 Verlet（Velocity Verlet / Leapfrog）轨道数值积分策略。
/// 【设计模式】：策略模式（Concrete Strategy: Velocity Verlet）。
/// 【设计原则】：遵循开闭原则(OCP)与时间可逆辛结构原则。
public struct VelocityVerletIntegratorStrategy: PerturbationAwareOrbitalIntegratorStrategy {
    /// 关联的摄动模型配置。
    public let perturbationModel: OrbitalPerturbationModel

    /// 【业务意图】：构造速度 Verlet 积分器。
    /// 【边界条件】：默认采用纯二体模型。
    /// 【副作用说明】：无。
    public init(perturbationModel: OrbitalPerturbationModel = .pureTwoBody) {
        self.perturbationModel = perturbationModel
    }

    /// 策略种类标识 `.velocityVerlet`。
    public var kind: OrbitalIntegratorKind { .velocityVerlet }
    /// 英文算法名称。
    public var displayName: String { "Velocity Verlet" }
    /// 二阶全局精度。
    public var accuracyOrder: Int { 2 }
    /// 辛几何保结构积分器。
    public var isSymplectic: Bool { true }

    /// 【业务意图】：返回保留速度 Verlet 算法并绑定指定力学摄动模型的新策略实例。
    /// 【边界条件】：纯值构造，原策略实例保持不可变。
    /// 【副作用说明】：无。
    public func withPerturbation(_ perturbation: OrbitalPerturbationModel) -> any OrbitalIntegratorStrategy {
        VelocityVerletIntegratorStrategy(perturbationModel: perturbation)
    }

    /// 【业务意图】：结合显式摄动模型执行速度 Verlet 单步推进（含位置-速度交叉大气阻力预测校正）。
    /// 【边界条件】：步长已保证非零。
    /// 【副作用说明】：无。
    public func advanceNonZeroStep(_ state: OrbitalStateVector, dt: Double, externalPerturbation: Vector3D, model: OrbitalPerturbationModel) throws -> OrbitalStateVector {
        let mu = state.gravitationalParameterMu
        let a0 = try model.totalAcceleration(
            positionMeters: state.positionMeters,
            velocityMetersPerSecond: state.velocityMetersPerSecond,
            gravitationalParameterMu: mu,
            externalPerturbation: externalPerturbation
        )

        let halfDt = 0.5 * dt
        let vHalf = state.velocityMetersPerSecond + a0 * halfDt
        let rNext = state.positionMeters + vHalf * dt
        let a1 = try model.totalAcceleration(
            positionMeters: rNext,
            velocityMetersPerSecond: vHalf,
            gravitationalParameterMu: mu,
            externalPerturbation: externalPerturbation
        )
        let vNext = vHalf + a1 * halfDt

        return OrbitalStateVector(
            positionMeters: rNext,
            velocityMetersPerSecond: vNext,
            epochJulianDate: state.epochJulianDate + dt / 86_400.0,
            gravitationalParameterMu: mu
        )
    }
}

/// 【职责说明】：实现经典四阶龙格-库塔（Runge-Kutta 4）非辛轨道积分策略，兼作速度相关强阻力及长时能量耗散对比基准。
/// 【设计模式】：策略模式（Concrete Strategy: RK4）。
/// 【设计原则】：遵循开闭原则(OCP)与里氏替换原则(LSP)。
public struct RK4IntegratorStrategy: PerturbationAwareOrbitalIntegratorStrategy {
    /// 关联的摄动模型配置。
    public let perturbationModel: OrbitalPerturbationModel

    /// 【业务意图】：构造四阶龙格-库塔积分器。
    /// 【边界条件】：默认纯二体。
    /// 【副作用说明】：无。
    public init(perturbationModel: OrbitalPerturbationModel = .pureTwoBody) {
        self.perturbationModel = perturbationModel
    }

    /// 策略种类标识 `.rk4`。
    public var kind: OrbitalIntegratorKind { .rk4 }
    /// 英文算法名称。
    public var displayName: String { "Runge-Kutta 4" }
    /// 四阶局部/全局截断精度。
    public var accuracyOrder: Int { 4 }
    /// 经典 RK4 为非辛积分器（长时存在单调机械能微弱耗散）。
    public var isSymplectic: Bool { false }

    /// 【业务意图】：返回保留四阶龙格-库塔算法并绑定指定力学摄动模型的新策略实例。
    /// 【边界条件】：纯值构造，原策略实例保持不可变。
    /// 【副作用说明】：无。
    public func withPerturbation(_ perturbation: OrbitalPerturbationModel) -> any OrbitalIntegratorStrategy {
        RK4IntegratorStrategy(perturbationModel: perturbation)
    }

    /// 【业务意图】：使用指定摄动模型（完全兼容速度耦合大气阻力）执行标准四级 RK4 积分。
    /// 【边界条件】：步长已保证非零。
    /// 【副作用说明】：无。
    public func advanceNonZeroStep(_ state: OrbitalStateVector, dt: Double, externalPerturbation: Vector3D, model: OrbitalPerturbationModel) throws -> OrbitalStateVector {
        let mu = state.gravitationalParameterMu
        let halfDt = 0.5 * dt

        let r1 = state.positionMeters
        let v1 = state.velocityMetersPerSecond
        let a1 = try model.totalAcceleration(
            positionMeters: r1,
            velocityMetersPerSecond: v1,
            gravitationalParameterMu: mu,
            externalPerturbation: externalPerturbation
        )

        let r2 = r1 + v1 * halfDt
        let v2 = v1 + a1 * halfDt
        let a2 = try model.totalAcceleration(
            positionMeters: r2,
            velocityMetersPerSecond: v2,
            gravitationalParameterMu: mu,
            externalPerturbation: externalPerturbation
        )

        let r3 = r1 + v2 * halfDt
        let v3 = v1 + a2 * halfDt
        let a3 = try model.totalAcceleration(
            positionMeters: r3,
            velocityMetersPerSecond: v3,
            gravitationalParameterMu: mu,
            externalPerturbation: externalPerturbation
        )

        let r4 = r1 + v3 * dt
        let v4 = v1 + a3 * dt
        let a4 = try model.totalAcceleration(
            positionMeters: r4,
            velocityMetersPerSecond: v4,
            gravitationalParameterMu: mu,
            externalPerturbation: externalPerturbation
        )

        let rNext = r1 + (v1 + 2.0 * v2 + 2.0 * v3 + v4) * (dt / 6.0)
        let vNext = v1 + (a1 + 2.0 * a2 + 2.0 * a3 + a4) * (dt / 6.0)

        return OrbitalStateVector(
            positionMeters: rNext,
            velocityMetersPerSecond: vNext,
            epochJulianDate: state.epochJulianDate + dt / 86_400.0,
            gravitationalParameterMu: mu
        )
    }
}

/// 【职责说明】：实现四阶吉田辛几何算子分裂积分器（Yoshida 1990 4th-Order Symplectic Integrator），使用严格解析常数 $w_0, w_1$ 保障长时能量与角动量零长期漂移。
/// 【设计模式】：策略模式（Concrete Strategy: Yoshida Symplectic 4）。
/// 【设计原则】：遵循开闭原则(OCP)、里氏替换原则(LSP)与哈密顿相空间辛流守恒原则。
public struct YoshidaSymplectic4IntegratorStrategy: PerturbationAwareOrbitalIntegratorStrategy {
    /// 吉田算子分裂基础常数 $2^{1/3}$。
    public static let cubeRootOfTwo: Double = cbrt(2.0)
    /// 吉田四阶外步正权重常数 $w_1 = \frac{1}{2 - 2^{1/3}} \approx 1.3512071919596578$。
    public static let yoshidaW1: Double = 1.0 / (2.0 - cubeRootOfTwo)
    /// 吉田四阶内步负权重常数 $w_0 = -\frac{2^{1/3}}{2 - 2^{1/3}} \approx -1.7024143839193153$。
    public static let yoshidaW0: Double = -cubeRootOfTwo / (2.0 - cubeRootOfTwo)
    /// 位置漂移子步系数数组 $[c_1, c_2, c_3, c_4]$（满足 $\sum c_i = 1$）。
    public static let driftCoefficients: [Double] = [
        0.5 * yoshidaW1,
        0.5 * (yoshidaW0 + yoshidaW1),
        0.5 * (yoshidaW0 + yoshidaW1),
        0.5 * yoshidaW1
    ]
    /// 速度踢动子步系数数组 $[d_1, d_2, d_3]$（满足 $\sum d_i = 1$）。
    public static let kickCoefficients: [Double] = [
        yoshidaW1,
        yoshidaW0,
        yoshidaW1
    ]

    /// 关联的摄动模型配置。
    public let perturbationModel: OrbitalPerturbationModel

    /// 【业务意图】：构造四阶吉田辛几何积分器。
    /// 【边界条件】：默认采用纯二体基准模型。
    /// 【副作用说明】：无。
    public init(perturbationModel: OrbitalPerturbationModel = .pureTwoBody) {
        self.perturbationModel = perturbationModel
    }

    /// 策略种类标识 `.yoshidaSymplectic4`。
    public var kind: OrbitalIntegratorKind { .yoshidaSymplectic4 }
    /// 英文可读算法名称。
    public var displayName: String { "Yoshida Symplectic 4" }
    /// 四阶哈密顿辛积分精度。
    public var accuracyOrder: Int { 4 }
    /// 严格时间可逆辛积分器。
    public var isSymplectic: Bool { true }

    /// 【业务意图】：返回保留四阶吉田辛几何算法并绑定指定力学摄动模型的新策略实例。
    /// 【边界条件】：纯值构造，原策略实例保持不可变。
    /// 【副作用说明】：无。
    public func withPerturbation(_ perturbation: OrbitalPerturbationModel) -> any OrbitalIntegratorStrategy {
        YoshidaSymplectic4IntegratorStrategy(perturbationModel: perturbation)
    }

    /// 【业务意图】：按 Yoshida 4 阶 $(c_1, d_1, c_2, d_2, c_3, d_3, c_4)$ 算子序列执行高阶辛推进。
    /// 【边界条件】：步长已保证非零；含阻力非保守力时依然平滑耦合当前速度。
    /// 【副作用说明】：无。
    public func advanceNonZeroStep(_ state: OrbitalStateVector, dt: Double, externalPerturbation: Vector3D, model: OrbitalPerturbationModel) throws -> OrbitalStateVector {
        let mu = state.gravitationalParameterMu
        var r = state.positionMeters
        var v = state.velocityMetersPerSecond

        for stage in 0..<3 {
            r = r + v * (Self.driftCoefficients[stage] * dt)
            let accel = try model.totalAcceleration(
                positionMeters: r,
                velocityMetersPerSecond: v,
                gravitationalParameterMu: mu,
                externalPerturbation: externalPerturbation
            )
            v = v + accel * (Self.kickCoefficients[stage] * dt)
        }
        r = r + v * (Self.driftCoefficients[3] * dt)

        return OrbitalStateVector(
            positionMeters: r,
            velocityMetersPerSecond: v,
            epochJulianDate: state.epochJulianDate + dt / 86_400.0,
            gravitationalParameterMu: mu
        )
    }
}

/// 【职责说明】：为未显式重写 `withPerturbation(_:)` 的自定义摄动感知积分器提供通用的动态摄动绑定装饰器。
/// 【设计模式】：装饰器模式（Decorator Pattern）。
/// 【设计原则】：遵循开闭原则(OCP)与里氏替换原则(LSP)，确保新注册的自定义策略无需额外工厂分支即可注入任意摄动模型。
private struct PerturbationBoundIntegratorStrategy: PerturbationAwareOrbitalIntegratorStrategy {
    let base: any PerturbationAwareOrbitalIntegratorStrategy
    let perturbationModel: OrbitalPerturbationModel

    var kind: OrbitalIntegratorKind { base.kind }
    var displayName: String { base.displayName }
    var accuracyOrder: Int { base.accuracyOrder }
    var isSymplectic: Bool { base.isSymplectic }

    /// 【业务意图】：透传基策略的单步摄动推进算法，保留自定义数值参数与积分特性。
    /// 【边界条件】：步长与数值异常透传自基策略。
    /// 【副作用说明】：纯函数。
    func advanceNonZeroStep(
        _ state: OrbitalStateVector,
        dt: Double,
        externalPerturbation: Vector3D,
        model: OrbitalPerturbationModel
    ) throws -> OrbitalStateVector {
        try base.advanceNonZeroStep(
            state,
            dt: dt,
            externalPerturbation: externalPerturbation,
            model: model
        )
    }

    /// 【业务意图】：使用绑定的新摄动模型驱动基策略生成完整任务轨迹。
    /// 【边界条件】：若基策略重写了带摄动参数的轨迹积分实现，仍能精确调度其定制实现。
    /// 【副作用说明】：纯计算。
    func integrateTrajectory(
        initialState: OrbitalStateVector,
        durationSeconds: Double,
        stepSizeSeconds: Double,
        centralBodyRadiusMeters: Double,
        burnNodes: [ManeuverBurnNode]
    ) throws -> [OrbitalTrajectorySample] {
        try base.integrateTrajectory(
            initialState: initialState,
            durationSeconds: durationSeconds,
            stepSizeSeconds: stepSizeSeconds,
            centralBodyRadiusMeters: centralBodyRadiusMeters,
            burnNodes: burnNodes,
            perturbationModel: perturbationModel
        )
    }

    /// 【业务意图】：支持外部传入自定义摄动模型直接透传至基策略执行轨迹积分。
    /// 【边界条件】：透传 `base.integrateTrajectory` 异常与边界约束。
    /// 【副作用说明】：纯计算。
    func integrateTrajectory(
        initialState: OrbitalStateVector,
        durationSeconds: Double,
        stepSizeSeconds: Double,
        centralBodyRadiusMeters: Double,
        burnNodes: [ManeuverBurnNode],
        perturbationModel customModel: OrbitalPerturbationModel
    ) throws -> [OrbitalTrajectorySample] {
        try base.integrateTrajectory(
            initialState: initialState,
            durationSeconds: durationSeconds,
            stepSizeSeconds: stepSizeSeconds,
            centralBodyRadiusMeters: centralBodyRadiusMeters,
            burnNodes: burnNodes,
            perturbationModel: customModel
        )
    }

    /// 【业务意图】：替换当前包装器绑定的摄动模型，避免多层冗余嵌套。
    /// 【边界条件】：始终包裹原始基策略实例。
    /// 【副作用说明】：无。
    func withPerturbation(_ perturbation: OrbitalPerturbationModel) -> any OrbitalIntegratorStrategy {
        PerturbationBoundIntegratorStrategy(base: base, perturbationModel: perturbation)
    }
}

/// 【职责说明】：将仅遵循基础 `OrbitalIntegratorStrategy` 的第三方/自定义积分器桥接适配为支持组合力学摄动模型的策略实例。
/// 【设计模式】：适配器模式（Adapter Pattern）。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)。
private struct ExternalPerturbationBridgeIntegratorStrategy: OrbitalIntegratorStrategy {
    let base: any OrbitalIntegratorStrategy
    let perturbationModel: OrbitalPerturbationModel

    var kind: OrbitalIntegratorKind { base.kind }
    var displayName: String { base.displayName }
    var accuracyOrder: Int { base.accuracyOrder }
    var isSymplectic: Bool { base.isSymplectic }

    /// 【业务意图】：将摄动模型计算的瞬时非中心加速度叠加至外力参数并转发给基础策略单步推进接口。
    /// 【边界条件】：异常由基策略透明向上抛出。
    /// 【副作用说明】：纯函数。
    func stepState(
        _ state: OrbitalStateVector,
        deltaTimeSeconds: Double,
        perturbingAcceleration: Vector3D
    ) throws -> OrbitalStateVector {
        let totalPerturbation = perturbationModel.perturbingAcceleration(for: state) + perturbingAcceleration
        return try base.stepState(
            state,
            deltaTimeSeconds: deltaTimeSeconds,
            perturbingAcceleration: totalPerturbation
        )
    }

    /// 【业务意图】：通过通用积分核调度分段变轨节点并逐段向基础策略注入实时摄动加速度。
    /// 【边界条件】：保持与内置策略一致的脉冲与连续推力事件切片语义。
    /// 【副作用说明】：纯计算。
    func integrateTrajectory(
        initialState: OrbitalStateVector,
        durationSeconds: Double,
        stepSizeSeconds: Double,
        centralBodyRadiusMeters: Double,
        burnNodes: [ManeuverBurnNode]
    ) throws -> [OrbitalTrajectorySample] {
        try OrbitalIntegrationKernel.integrateTrajectory(
            initialState: initialState,
            durationSeconds: durationSeconds,
            stepSizeSeconds: stepSizeSeconds,
            centralBodyRadiusMeters: centralBodyRadiusMeters,
            burnNodes: burnNodes,
            perturbationModel: perturbationModel
        ) { state, elapsedStart, dt, activeNodes in
            guard abs(dt) > 1e-12 else { return state }
            let midBurnAccel = OrbitalIntegrationKernel.continuousBurnAcceleration(
                atElapsedSeconds: elapsedStart + 0.5 * dt,
                state: state,
                burnNodes: activeNodes
            )
            return try self.stepState(
                state,
                deltaTimeSeconds: dt,
                perturbingAcceleration: midBurnAccel
            )
        }
    }
}

/// 【职责说明】：统一管理与分派所有已注册轨道积分器策略的开闭扩展注册表，并提供多算法横向稳定性对比基准。
/// 【设计模式】：策略注册表（Strategy Registry）。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)。
public struct OrbitalIntegratorRegistry: Sendable {
    private var strategies: [OrbitalIntegratorKind: any OrbitalIntegratorStrategy]
    private let defaultPerturbationModel: OrbitalPerturbationModel

    /// 【业务意图】：构造默认包含全套四种轨道积分器的策略注册表。
    /// 【边界条件】：支持传入自定义或带特定摄动模型的策略实例覆盖默认实现。
    /// 【副作用说明】：纯值初始化。
    public init(
        perturbationModel: OrbitalPerturbationModel = .pureTwoBody,
        additionalStrategies: [any OrbitalIntegratorStrategy] = []
    ) {
        let defaults: [any OrbitalIntegratorStrategy] = [
            KeplerAnalyticIntegratorStrategy(perturbationModel: perturbationModel),
            VelocityVerletIntegratorStrategy(perturbationModel: perturbationModel),
            RK4IntegratorStrategy(perturbationModel: perturbationModel),
            YoshidaSymplectic4IntegratorStrategy(perturbationModel: perturbationModel)
        ]
        var table: [OrbitalIntegratorKind: any OrbitalIntegratorStrategy] = [:]
        for item in defaults + additionalStrategies {
            table[item.kind] = item
        }
        self.strategies = table
        self.defaultPerturbationModel = perturbationModel
    }

    /// 【业务意图】：注册或替换指定类型的轨道积分器策略（满足开闭原则扩展）。
    /// 【边界条件】：相同 `kind` 键值覆盖既有实现。
    /// 【副作用说明】：更新内部策略映射表。
    public mutating func register(_ strategy: any OrbitalIntegratorStrategy) {
        strategies[strategy.kind] = strategy
    }

    /// 【业务意图】：按策略枚举查找对应积分器实例，若缺失则安全回退至四阶吉田辛积分器。
    /// 【边界条件】：永不返回空值。
    /// 【副作用说明】：无。
    public func strategy(for kind: OrbitalIntegratorKind) -> any OrbitalIntegratorStrategy {
        strategies[kind] ?? YoshidaSymplectic4IntegratorStrategy(perturbationModel: defaultPerturbationModel)
    }

    /// 【业务意图】：按策略枚举查找已注册积分器并多态注入指定的力学摄动配置（零 `switch` 分支，完美支持外部新注册自定义策略）。
    /// 【边界条件】：当已注册策略遵循 `PerturbationAwareOrbitalIntegratorStrategy` 时调用 `withPerturbation(_:)`；若仅遵循基础 `OrbitalIntegratorStrategy` 且摄动开启时使用外力桥接适配器包装；缺失种类时回退至绑定该摄动模型的四阶吉田辛积分器。
    /// 【副作用说明】：纯查找与轻量策略构造。
    public func strategy(
        for kind: OrbitalIntegratorKind,
        perturbation: OrbitalPerturbationModel
    ) -> any OrbitalIntegratorStrategy {
        let base = strategies[kind] ?? YoshidaSymplectic4IntegratorStrategy(perturbationModel: perturbation)
        if let aware = base as? any PerturbationAwareOrbitalIntegratorStrategy {
            return aware.withPerturbation(perturbation)
        }
        if !perturbation.hasActivePerturbations {
            return base
        }
        return ExternalPerturbationBridgeIntegratorStrategy(base: base, perturbationModel: perturbation)
    }

    /// 按确定展示顺序返回当前注册的全部积分器策略列表。
    public var allStrategies: [any OrbitalIntegratorStrategy] {
        OrbitalIntegratorKind.allCases.compactMap { strategies[$0] }
    }

    /// 【业务意图】：在完全一致的初值、时间跨度与离散步长下对比全部已注册积分器的机械能漂移、角动量保持与位置误差。
    /// 【边界条件】：若某策略数值发散则透传对应 `ApsisError`。
    /// 【副作用说明】：纯基准仿真对比。
    public func benchmarkIntegrators(
        initialState: OrbitalStateVector,
        durationSeconds: Double,
        stepSizeSeconds: Double,
        centralBodyRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        kinds: [OrbitalIntegratorKind] = OrbitalIntegratorKind.allCases
    ) throws -> IntegratorBenchmarkReport {
        let referenceState = try KeplerSolver.propagateUniversalVariable(
            state: initialState,
            deltaTimeSeconds: durationSeconds
        )
        var entries: [IntegratorComparisonEntry] = []
        entries.reserveCapacity(kinds.count)

        for kind in kinds {
            let strat = strategy(for: kind)
            let trajectory = try strat.integrateTrajectory(
                initialState: initialState,
                durationSeconds: durationSeconds,
                stepSizeSeconds: stepSizeSeconds,
                centralBodyRadiusMeters: centralBodyRadiusMeters,
                burnNodes: []
            )
            let report = IntegratorInvariantReport.analyze(
                samples: trajectory,
                integratorKind: kind,
                gravitationalParameterMu: initialState.gravitationalParameterMu
            )
            let terminalPos = trajectory.last?.positionMeters ?? initialState.positionMeters
            let posError = terminalPos.distance(to: referenceState.positionMeters)
            entries.append(
                IntegratorComparisonEntry(
                    kind: kind,
                    displayName: strat.displayName,
                    accuracyOrder: strat.accuracyOrder,
                    isSymplectic: strat.isSymplectic,
                    invariantReport: report,
                    terminalPositionErrorMeters: posError
                )
            )
        }

        let symplecticEntries = entries.filter { $0.isSymplectic && $0.kind != .keplerAnalytic }
        let rk4Entry = entries.first { $0.kind == .rk4 }
        let note: String
        if let yoshida = symplecticEntries.first(where: { $0.kind == .yoshidaSymplectic4 }),
           let rk4 = rk4Entry {
            note = String(
                format: "Yoshida Symplectic 4 maintained %.2e max relative energy drift vs. %.2e for non-symplectic RK4 over %.0f s.",
                yoshida.invariantReport.maxRelativeEnergyDrift,
                rk4.invariantReport.maxRelativeEnergyDrift,
                durationSeconds
            )
        } else {
            note = "Completed multi-integrator invariant benchmark over \(Int(durationSeconds.rounded())) s."
        }

        return IntegratorBenchmarkReport(
            durationSeconds: durationSeconds,
            stepSizeSeconds: stepSizeSeconds,
            entries: entries,
            summaryNote: note
        )
    }
}

/// 【职责说明】：描述低轨卫星在指数大气阻力下按天演化的高度衰变历史样本点。
/// 【设计模式】：时间序列衰变采样 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalDecaySample: Sendable, Codable, Equatable, Hashable {
    /// 经过天数。
    public let elapsedDays: Double
    /// 瞬时平均轨道海拔（单位：$\mathrm{m}$）。
    public let altitudeMeters: Double
    /// 当地大气质量密度 $\rho(h)$（单位：$\mathrm{kg/m^3}$）。
    public let atmosphericDensityKgPerM3: Double
    /// 当前轨道每圈高度衰减速率（单位：$\mathrm{m/day}$）。
    public let altitudeDecayRateMetersPerDay: Double
    /// 当前圆轨速度（随高度下降反而加快，阻力悖论，单位：$\mathrm{m/s}$）。
    public let orbitalSpeedMetersPerSec: Double

    /// 【业务意图】：构造单天轨道阻力衰变采样点。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        elapsedDays: Double,
        altitudeMeters: Double,
        atmosphericDensityKgPerM3: Double,
        altitudeDecayRateMetersPerDay: Double,
        orbitalSpeedMetersPerSec: Double
    ) {
        self.elapsedDays = elapsedDays
        self.altitudeMeters = altitudeMeters
        self.atmosphericDensityKgPerM3 = atmosphericDensityKgPerM3
        self.altitudeDecayRateMetersPerDay = altitudeDecayRateMetersPerDay
        self.orbitalSpeedMetersPerSec = orbitalSpeedMetersPerSec
    }
}

/// 【职责说明】：汇总低轨卫星在大气阻尼下的预计再入寿命（天）、衰变曲线及每年再推进补偿 $\Delta v$ 预算。
/// 【设计模式】：长期摄动寿命评估报表 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalDecayLifetimeReport: Sendable, Codable, Equatable {
    /// 初始平均海拔（单位：$\mathrm{m}$）。
    public let initialAltitudeMeters: Double
    /// 航天器弹道系数 $B = C_d A / m$（单位：$\mathrm{m^2/kg}$）。
    public let ballisticCoefficientM2PerKg: Double
    /// 再入截断海拔阈值（默认 100 km 卡门线，单位：$\mathrm{m}$）。
    public let reentryAltitudeMeters: Double
    /// 预计无推力自然再入寿命（超过模拟上限时标记 `exceededHorizon` 并记录上限天数，单位：天）。
    public let estimatedLifetimeDays: Double
    /// 是否在评估地平线内实际触及卡门线再入。
    public let didReenterWithinHorizon: Bool
    /// 维持当前轨道高度一年所需的补偿重推 $\Delta v$（单位：$\mathrm{m/s/yr}$）。
    public let annualStationKeepingDeltaVMetersPerSec: Double
    /// 衰变演化曲线采样点。
    public let samples: [OrbitalDecaySample]

    /// 【业务意图】：构建低轨寿命评估报表。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        initialAltitudeMeters: Double,
        ballisticCoefficientM2PerKg: Double,
        reentryAltitudeMeters: Double,
        estimatedLifetimeDays: Double,
        didReenterWithinHorizon: Bool,
        annualStationKeepingDeltaVMetersPerSec: Double,
        samples: [OrbitalDecaySample]
    ) {
        self.initialAltitudeMeters = initialAltitudeMeters
        self.ballisticCoefficientM2PerKg = ballisticCoefficientM2PerKg
        self.reentryAltitudeMeters = reentryAltitudeMeters
        self.estimatedLifetimeDays = estimatedLifetimeDays
        self.didReenterWithinHorizon = didReenterWithinHorizon
        self.annualStationKeepingDeltaVMetersPerSec = annualStationKeepingDeltaVMetersPerSec
        self.samples = samples
    }
}

/// 【职责说明】：基于 King-Hele 半解析长期轨道衰变微分方程（$da/dt = -\rho(h) B \sqrt{\mu a}$）预测低轨卫星长期轨道寿命与年度再推进燃料需求。
/// 【设计模式】：长期摄动寿命预测分析器。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum OrbitalDecayLifetimeAnalyzer {
    /// 【业务意图】：使用四阶龙格-库塔长期步进半长轴长期方程，估算低轨航天器自然陨落天数并生成高度演化曲线。
    /// 【边界条件】：初始海拔钳制在卡门线以上；积分上限支持长达 30 年（`10,950` 天）。
    /// 【副作用说明】：无。
    public static func estimateCircularOrbitLifetime(
        initialAltitudeMeters: Double,
        ballisticCoefficientM2PerKg: Double = 0.022,
        reentryAltitudeMeters: Double = 100_000.0,
        maxHorizonDays: Double = 3_650.0,
        centralBodyRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) -> OrbitalDecayLifetimeReport {
        let b = max(1e-5, ballisticCoefficientM2PerKg)
        let reentryAlt = max(50_000.0, reentryAltitudeMeters)
        let startAlt = max(reentryAlt + 1_000.0, initialAltitudeMeters)
        let horizon = max(1.0, maxHorizonDays)

        // 瞬时半径衰变率 dr/dt = -rho * B * sqrt(mu * r)
        func decayRateMetersPerSec(altitude: Double) -> Double {
            let rho = USStandardAtmosphereModel.densityKgPerM3(atAltitudeMeters: altitude)
            let r = centralBodyRadiusMeters + altitude
            return -rho * b * sqrt(mu * r)
        }

        let initialRho = USStandardAtmosphereModel.densityKgPerM3(atAltitudeMeters: startAlt)
        let r0 = centralBodyRadiusMeters + startAlt
        let v0 = sqrt(mu / r0)
        // 维持圆轨能量所需的单位质量年消耗 dv = F_drag / m * year = 0.5 * rho * B * v^2 * year
        let annualDv = 0.5 * initialRho * b * v0 * v0 * AstronomicalConstants.julianYearSeconds

        var alt = startAlt
        var elapsedDays = 0.0
        var didReenter = false
        let dtDays = min(2.0, max(0.05, horizon / 400.0))
        let dtSec = dtDays * 86_400.0

        var samples: [OrbitalDecaySample] = []
        var stepCounter = 0

        func recordPoint() {
            let rho = USStandardAtmosphereModel.densityKgPerM3(atAltitudeMeters: alt)
            let r = centralBodyRadiusMeters + alt
            let speed = sqrt(mu / max(centralBodyRadiusMeters, r))
            let ratePerDay = decayRateMetersPerSec(altitude: alt) * 86_400.0
            samples.append(
                OrbitalDecaySample(
                    elapsedDays: elapsedDays,
                    altitudeMeters: alt,
                    atmosphericDensityKgPerM3: rho,
                    altitudeDecayRateMetersPerDay: ratePerDay,
                    orbitalSpeedMetersPerSec: speed
                )
            )
        }

        recordPoint()
        let sampleStride = max(1, Int((horizon / dtDays) / 180.0))

        while elapsedDays < horizon && alt > reentryAlt {
            let k1 = decayRateMetersPerSec(altitude: alt)
            let k2 = decayRateMetersPerSec(altitude: max(reentryAlt * 0.5, alt + 0.5 * dtSec * k1))
            let k3 = decayRateMetersPerSec(altitude: max(reentryAlt * 0.5, alt + 0.5 * dtSec * k2))
            let k4 = decayRateMetersPerSec(altitude: max(reentryAlt * 0.5, alt + dtSec * k3))
            let nextAlt = alt + (dtSec / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4)
            stepCounter += 1

            if nextAlt <= reentryAlt {
                let frac = max(0.0, min(1.0, (alt - reentryAlt) / max(1.0, alt - nextAlt)))
                elapsedDays += dtDays * frac
                alt = reentryAlt
                didReenter = true
                recordPoint()
                break
            }

            alt = nextAlt
            elapsedDays += dtDays
            if stepCounter % sampleStride == 0 || elapsedDays >= horizon {
                recordPoint()
            }
        }

        return OrbitalDecayLifetimeReport(
            initialAltitudeMeters: startAlt,
            ballisticCoefficientM2PerKg: b,
            reentryAltitudeMeters: reentryAlt,
            estimatedLifetimeDays: elapsedDays,
            didReenterWithinHorizon: didReenter,
            annualStationKeepingDeltaVMetersPerSec: annualDv,
            samples: samples
        )
    }
}
