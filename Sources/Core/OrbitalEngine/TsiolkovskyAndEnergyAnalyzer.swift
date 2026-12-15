import Foundation

/// 【职责说明】：描述多级火箭单级推进剂燃尽过程中的质量比、结构系数、推重比与速度增量明细。
/// 【设计模式】：不可变单级性能值对象（Stage Performance DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与齐奥尔科夫斯基动力学守恒原则。
public struct StagePerformanceMetrics: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 级段唯一标识。
    public let id: UUID
    /// 级段顺序索引（0 为最先点火的第一级助推器）。
    public let stageIndex: Int
    /// 纯英文级段名称。
    public let stageName: String
    /// 级段干重 $m_{\mathrm{dry}}$（单位：$\mathrm{kg}$）。
    public let dryMassKg: Double
    /// 级段可用推进剂质量 $m_{\mathrm{prop}}$（单位：$\mathrm{kg}$）。
    public let propellantMassKg: Double
    /// 本级点火期间托举的上部总质量（上面级 + 有效载荷，单位：$\mathrm{kg}$）。
    public let upperStackMassKg: Double
    /// 点火瞬间全重 $m_0 = m_{\mathrm{dry}} + m_{\mathrm{prop}} + m_{\mathrm{upper}}$（单位：$\mathrm{kg}$）。
    public let initialMassKg: Double
    /// 推进剂耗尽瞬间干重 $m_f = m_{\mathrm{dry}} + m_{\mathrm{upper}}$（单位：$\mathrm{kg}$）。
    public let finalMassKg: Double
    /// 齐奥尔科夫斯基质量比 $R = m_0 / m_f$。
    public let massRatio: Double
    /// 结构系数 $\epsilon = m_{\mathrm{dry}} / (m_{\mathrm{dry}} + m_{\mathrm{prop}})$。
    public let structuralFraction: Double
    /// 本级自身有效载荷比 $\lambda = m_{\mathrm{upper}} / (m_0 - m_{\mathrm{upper}})$。
    public let payloadRatio: Double
    /// 有效排气速度 $v_e = I_{\mathrm{sp}} \cdot g_0$（单位：$\mathrm{m/s}$）。
    public let effectiveExhaustVelocityMetersPerSec: Double
    /// 本级贡献的理想速度增量 $\Delta v = v_e \ln R$（单位：$\mathrm{m/s}$）。
    public let idealDeltaVMetersPerSec: Double
    /// 满推力理论燃烧时长 $\tau_b = \frac{m_{\mathrm{prop}} v_e}{F}$（单位：$\mathrm{s}$）。
    public let burnDurationSeconds: Double
    /// 点火瞬时推重比（相对海平面标准重力 $g_0$）。
    public let initialThrustToWeight: Double
    /// 关机前瞬间推重比（反映末期过载峰值）。
    public let finalThrustToWeight: Double

    /// 【业务意图】：构建火箭单级性能评估明细。
    /// 【边界条件】：质量与比冲保持非负安全值。
    /// 【副作用说明】：无。
    public init(
        id: UUID,
        stageIndex: Int,
        stageName: String,
        dryMassKg: Double,
        propellantMassKg: Double,
        upperStackMassKg: Double,
        initialMassKg: Double,
        finalMassKg: Double,
        massRatio: Double,
        structuralFraction: Double,
        payloadRatio: Double,
        effectiveExhaustVelocityMetersPerSec: Double,
        idealDeltaVMetersPerSec: Double,
        burnDurationSeconds: Double,
        initialThrustToWeight: Double,
        finalThrustToWeight: Double
    ) {
        self.id = id
        self.stageIndex = stageIndex
        self.stageName = stageName
        self.dryMassKg = dryMassKg
        self.propellantMassKg = propellantMassKg
        self.upperStackMassKg = upperStackMassKg
        self.initialMassKg = initialMassKg
        self.finalMassKg = finalMassKg
        self.massRatio = massRatio
        self.structuralFraction = structuralFraction
        self.payloadRatio = payloadRatio
        self.effectiveExhaustVelocityMetersPerSec = effectiveExhaustVelocityMetersPerSec
        self.idealDeltaVMetersPerSec = idealDeltaVMetersPerSec
        self.burnDurationSeconds = burnDurationSeconds
        self.initialThrustToWeight = initialThrustToWeight
        self.finalThrustToWeight = finalThrustToWeight
    }
}

/// 【职责说明】：汇总整箭多级推进系统的起飞总重、载荷比、逐级 $\Delta v$ 剖析及入轨可行性诊断。
/// 【设计模式】：火箭预算聚合分析报表（Composite Staging Analysis DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RocketStagingAnalysis: Sendable, Codable, Equatable {
    /// 运载火箭起飞总重 GLOM（单位：$\mathrm{kg}$）。
    public let grossLiftOffMassKg: Double
    /// 有效载荷质量（单位：$\mathrm{kg}$）。
    public let payloadMassKg: Double
    /// 全局有效载荷质量分数 $m_{\mathrm{pay}} / m_{\mathrm{GLOM}}$。
    public let payloadMassFraction: Double
    /// 全箭理想真空速度增量总和（单位：$\mathrm{m/s}$）。
    public let idealTotalDeltaVMetersPerSec: Double
    /// 扣除预算重力气动余量后的可用 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let usableDeltaVMetersPerSec: Double
    /// 预留重力与气动阻力损耗（单位：$\mathrm{m/s}$）。
    public let gravityLossReserveMetersPerSec: Double
    /// 基于起飞推重比与燃烧时长估算的物理重力损失（单位：$\mathrm{m/s}$）。
    public let estimatedAscentGravityLossMetersPerSec: Double
    /// 按级序（下面级到上面级）排列的逐级性能拆解。
    public let stageMetrics: [StagePerformanceMetrics]
    /// 全部级段合计持续推力工作时间（单位：$\mathrm{s}$）。
    public let totalBurnDurationSeconds: Double
    /// 一级起飞推重比（TWR < 1.0 无法垂直离架）。
    public let liftoffThrustToWeight: Double
    /// 是否具备典型近地入轨速度增量储备（$\ge 9,200\ \mathrm{m/s}$ 理想真空能力且起飞推重比 $> 1.05$ 或属于上面级在轨段）。
    public let meetsOrbitalLaunchCriteria: Bool

    /// 【业务意图】：构建完整火箭多级分析报表。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        grossLiftOffMassKg: Double,
        payloadMassKg: Double,
        payloadMassFraction: Double,
        idealTotalDeltaVMetersPerSec: Double,
        usableDeltaVMetersPerSec: Double,
        gravityLossReserveMetersPerSec: Double,
        estimatedAscentGravityLossMetersPerSec: Double,
        stageMetrics: [StagePerformanceMetrics],
        totalBurnDurationSeconds: Double,
        liftoffThrustToWeight: Double,
        meetsOrbitalLaunchCriteria: Bool
    ) {
        self.grossLiftOffMassKg = grossLiftOffMassKg
        self.payloadMassKg = payloadMassKg
        self.payloadMassFraction = payloadMassFraction
        self.idealTotalDeltaVMetersPerSec = idealTotalDeltaVMetersPerSec
        self.usableDeltaVMetersPerSec = usableDeltaVMetersPerSec
        self.gravityLossReserveMetersPerSec = gravityLossReserveMetersPerSec
        self.estimatedAscentGravityLossMetersPerSec = estimatedAscentGravityLossMetersPerSec
        self.stageMetrics = stageMetrics
        self.totalBurnDurationSeconds = totalBurnDurationSeconds
        self.liftoffThrustToWeight = liftoffThrustToWeight
        self.meetsOrbitalLaunchCriteria = meetsOrbitalLaunchCriteria
    }

    /// 【业务意图】：判断当前可用 $\Delta v$ 预算是否足够覆盖给定任务机动需求，并返回余量或欠缺值。
    /// 【边界条件】：负需求钳制为 0。
    /// 【副作用说明】：无。
    public func marginAgainst(requiredDeltaVMetersPerSec required: Double) -> Double {
        usableDeltaVMetersPerSec - max(0.0, required)
    }
}

/// 【职责说明】：描述基于拉格朗日乘数极值法求解出的最小起飞重两级火箭最优级间 $\Delta v$ 分配方案，并对照单级（SSTO）极限。
/// 【设计模式】：优化求解结果值对象（Optimization Output DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OptimalTwoStageDesign: Sendable, Codable, Equatable {
    /// 设定有效载荷质量（单位：$\mathrm{kg}$）。
    public let payloadMassKg: Double
    /// 目标总理想速度增量（单位：$\mathrm{m/s}$）。
    public let targetDeltaVMetersPerSec: Double
    /// 一级分配的最优速度增量比例（0.0 ~ 1.0）。
    public let optimalFirstStageDeltaVFraction: Double
    /// 一级分配速度增量（单位：$\mathrm{m/s}$）。
    public let firstStageDeltaVMetersPerSec: Double
    /// 二级分配速度增量（单位：$\mathrm{m/s}$）。
    public let secondStageDeltaVMetersPerSec: Double
    /// 最优两级方案起飞总重（单位：$\mathrm{kg}$）。
    public let minimumGrossMassKg: Double
    /// 最优两级载荷质量分数。
    public let payloadMassFraction: Double
    /// 合成的最优级段配置规格（可直接用于后续仿真预算）。
    public let synthesizedBudget: RocketMissionBudget
    /// 同等结构系数与推进剂若改用单级（SSTO）所需的起飞重量（若超出物理质量比极限则为 `nil`）。
    public let equivalentSingleStageMassKg: Double?
    /// 两级相对单级方案的减重倍数（SSTO 不可行时为 `nil`）。
    public let stagingMassReductionFactor: Double?

    /// 【业务意图】：构建两级火箭最优分级设计结论。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        payloadMassKg: Double,
        targetDeltaVMetersPerSec: Double,
        optimalFirstStageDeltaVFraction: Double,
        firstStageDeltaVMetersPerSec: Double,
        secondStageDeltaVMetersPerSec: Double,
        minimumGrossMassKg: Double,
        payloadMassFraction: Double,
        synthesizedBudget: RocketMissionBudget,
        equivalentSingleStageMassKg: Double?,
        stagingMassReductionFactor: Double?
    ) {
        self.payloadMassKg = payloadMassKg
        self.targetDeltaVMetersPerSec = targetDeltaVMetersPerSec
        self.optimalFirstStageDeltaVFraction = optimalFirstStageDeltaVFraction
        self.firstStageDeltaVMetersPerSec = firstStageDeltaVMetersPerSec
        self.secondStageDeltaVMetersPerSec = secondStageDeltaVMetersPerSec
        self.minimumGrossMassKg = minimumGrossMassKg
        self.payloadMassFraction = payloadMassFraction
        self.synthesizedBudget = synthesizedBudget
        self.equivalentSingleStageMassKg = equivalentSingleStageMassKg
        self.stagingMassReductionFactor = stagingMassReductionFactor
    }
}

/// 【职责说明】：描述任意多级运载器单级优化输入规约（纯引擎名称、真空比冲与结构系数）。
/// 【设计模式】：不可变设计规格输入值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StageOptimizationInput: Sendable, Codable, Equatable, Hashable {
    /// 级段英文名称。
    public let stageName: String
    /// 真空比冲 $I_{\mathrm{sp}}$（单位：$\mathrm{s}$）。
    public let specificImpulseSeconds: Double
    /// 结构系数 $\epsilon = m_{\mathrm{dry}} / (m_{\mathrm{dry}} + m_{\mathrm{prop}})$。
    public let structuralFraction: Double
    /// 期望初始推重比。
    public let targetThrustToWeight: Double

    /// 【业务意图】：构造多级最优化单级规格输入。
    /// 【边界条件】：结构系数钳制在 `[0.02, 0.45]`，比冲至少 `50 s`。
    /// 【副作用说明】：无。
    public init(
        stageName: String,
        specificImpulseSeconds: Double,
        structuralFraction: Double,
        targetThrustToWeight: Double = 1.25
    ) {
        self.stageName = stageName
        self.specificImpulseSeconds = max(50.0, specificImpulseSeconds)
        self.structuralFraction = min(0.45, max(0.02, structuralFraction))
        self.targetThrustToWeight = max(0.2, targetThrustToWeight)
    }
}

/// 【职责说明】：描述拉格朗日乘数闭式降维法求得的任意 $N$ 级运载火箭最小起飞总重分配结果。
/// 【设计模式】：优化输出值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct NStageOptimalAllocation: Sendable, Codable, Equatable {
    /// 目标有效载荷（单位：$\mathrm{kg}$）。
    public let payloadMassKg: Double
    /// 目标速度增量（单位：$\mathrm{m/s}$）。
    public let targetDeltaVMetersPerSec: Double
    /// 求解得到的拉格朗日乘数参数 $\beta$。
    public let lagrangeMultiplierBeta: Double
    /// 各级最优点火质量比 $[R_1, \dots, R_N]$。
    public let stageMassRatios: [Double]
    /// 各级分配的理想 $\Delta v_k$（单位：$\mathrm{m/s}$）。
    public let stageDeltaVsMetersPerSec: [Double]
    /// 最小起飞总重 GLOM（单位：$\mathrm{kg}$）。
    public let minimumGrossMassKg: Double
    /// 最终合成的多级火箭任务预算。
    public let synthesizedBudget: RocketMissionBudget

    /// 【业务意图】：构造 N 级最优分配解。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        payloadMassKg: Double,
        targetDeltaVMetersPerSec: Double,
        lagrangeMultiplierBeta: Double,
        stageMassRatios: [Double],
        stageDeltaVsMetersPerSec: [Double],
        minimumGrossMassKg: Double,
        synthesizedBudget: RocketMissionBudget
    ) {
        self.payloadMassKg = payloadMassKg
        self.targetDeltaVMetersPerSec = targetDeltaVMetersPerSec
        self.lagrangeMultiplierBeta = lagrangeMultiplierBeta
        self.stageMassRatios = stageMassRatios
        self.stageDeltaVsMetersPerSec = stageDeltaVsMetersPerSec
        self.minimumGrossMassKg = minimumGrossMassKg
        self.synthesizedBudget = synthesizedBudget
    }
}

/// 【职责说明】：记录有效载荷质量扫描过程中的单个响应样本，展现火箭方程指数非线性“暴政”。
/// 【设计模式】：灵敏度扫描采样点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PayloadSensitivityPoint: Sendable, Codable, Equatable, Hashable {
    /// 扫描有效载荷质量（单位：$\mathrm{kg}$）。
    public let payloadMassKg: Double
    /// 对应起飞总重（单位：$\mathrm{kg}$）。
    public let grossLiftOffMassKg: Double
    /// 有效载荷占起飞全重比例。
    public let payloadMassFraction: Double
    /// 全箭理想速度增量（单位：$\mathrm{m/s}$）。
    public let idealDeltaVMetersPerSec: Double
    /// 扣除储备后可用速度增量（单位：$\mathrm{m/s}$）。
    public let usableDeltaVMetersPerSec: Double
    /// 一级起飞推重比。
    public let liftoffThrustToWeight: Double

    /// 【业务意图】：构造有效载荷敏感度曲线采样点。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        payloadMassKg: Double,
        grossLiftOffMassKg: Double,
        payloadMassFraction: Double,
        idealDeltaVMetersPerSec: Double,
        usableDeltaVMetersPerSec: Double,
        liftoffThrustToWeight: Double
    ) {
        self.payloadMassKg = payloadMassKg
        self.grossLiftOffMassKg = grossLiftOffMassKg
        self.payloadMassFraction = payloadMassFraction
        self.idealDeltaVMetersPerSec = idealDeltaVMetersPerSec
        self.usableDeltaVMetersPerSec = usableDeltaVMetersPerSec
        self.liftoffThrustToWeight = liftoffThrustToWeight
    }
}

/// 【职责说明】：量化运载火箭上升段重力损耗与轨道有限推力弧长（Gravity Turn + Finite-Burn Oberth Steering）损失。
/// 【设计模式】：物理损耗估算值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct GravityLossEstimate: Sendable, Codable, Equatable, Hashable {
    /// 初始推重比。
    public let initialThrustToWeight: Double
    /// 发动机等效连续燃烧时长（单位：$\mathrm{s}$）。
    public let burnDurationSeconds: Double
    /// 垂直与倾斜爬升重力阻力矢量投影损失 $\int g \sin\gamma \, dt$（单位：$\mathrm{m/s}$）。
    public let gravityLossMetersPerSec: Double
    /// 有限推力弧段非瞬时导致的奥伯特余弦效率损失（单位：$\mathrm{m/s}$）。
    public let finiteBurnSteeringLossMetersPerSec: Double
    /// 等效总推进惩罚（单位：$\mathrm{m/s}$）。
    public let totalPenaltyMetersPerSec: Double
    /// 纯英文工程物理分析提示。
    public let engineeringNote: String

    /// 【业务意图】：构建有限推力重力与弧长损失评估。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        initialThrustToWeight: Double,
        burnDurationSeconds: Double,
        gravityLossMetersPerSec: Double,
        finiteBurnSteeringLossMetersPerSec: Double,
        totalPenaltyMetersPerSec: Double,
        engineeringNote: String
    ) {
        self.initialThrustToWeight = initialThrustToWeight
        self.burnDurationSeconds = burnDurationSeconds
        self.gravityLossMetersPerSec = gravityLossMetersPerSec
        self.finiteBurnSteeringLossMetersPerSec = finiteBurnSteeringLossMetersPerSec
        self.totalPenaltyMetersPerSec = totalPenaltyMetersPerSec
        self.engineeringNote = engineeringNote
    }
}

/// 【职责说明】：描述轨道沿时间线的比动能、比引力势能、总比机械能与瞬时引力功率交换采样点。
/// 【设计模式】：能量波形采样值对象（Orbital Energy Sample DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalEnergySample: Sendable, Codable, Equatable, Hashable {
    /// 历元经过秒数。
    public let elapsedSeconds: Double
    /// 瞬时真近点角 $\nu$（弧度）。
    public let trueAnomalyRad: Double
    /// 质心距离 $r$（单位：$\mathrm{m}$）。
    public let radiusMeters: Double
    /// 瞬时速率 $v$（单位：$\mathrm{m/s}$）。
    public let speedMetersPerSec: Double
    /// 比动能 $e_k = \frac{1}{2}v^2$（单位：$\mathrm{J/kg}$）。
    public let specificKineticEnergyJoulesPerKg: Double
    /// 比引力势能 $e_p = -\frac{\mu}{r}$（单位：$\mathrm{J/kg}$）。
    public let specificPotentialEnergyJoulesPerKg: Double
    /// 总比机械能 $\varepsilon = e_k + e_p$（单位：$\mathrm{J/kg}$）。
    public let totalSpecificEnergyJoulesPerKg: Double
    /// 引力做功瞬时比功率 $\dot{e}_k = -\frac{\mu}{r^3} (\mathbf{r}\cdot\mathbf{v})$（正值代表下落加速，单位：$\mathrm{W/kg}$）。
    public let instantaneousGravityPowerWattsPerKg: Double
    /// 瞬时维里比 $e_k / |e_p|$。
    public let instantaneousVirialRatio: Double

    /// 【业务意图】：构造单时刻轨道能量分解采样点。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        elapsedSeconds: Double,
        trueAnomalyRad: Double,
        radiusMeters: Double,
        speedMetersPerSec: Double,
        specificKineticEnergyJoulesPerKg: Double,
        specificPotentialEnergyJoulesPerKg: Double,
        totalSpecificEnergyJoulesPerKg: Double,
        instantaneousGravityPowerWattsPerKg: Double,
        instantaneousVirialRatio: Double
    ) {
        self.elapsedSeconds = elapsedSeconds
        self.trueAnomalyRad = trueAnomalyRad
        self.radiusMeters = radiusMeters
        self.speedMetersPerSec = speedMetersPerSec
        self.specificKineticEnergyJoulesPerKg = specificKineticEnergyJoulesPerKg
        self.specificPotentialEnergyJoulesPerKg = specificPotentialEnergyJoulesPerKg
        self.totalSpecificEnergyJoulesPerKg = totalSpecificEnergyJoulesPerKg
        self.instantaneousGravityPowerWattsPerKg = instantaneousGravityPowerWattsPerKg
        self.instantaneousVirialRatio = instantaneousVirialRatio
    }
}

/// 【职责说明】：汇总整条轨道能量曲线的时间平均动能、时间平均势能与开普勒维里定理验证（$\langle E_k \rangle = -\frac{1}{2}\langle E_p \rangle$）。
/// 【设计模式】：能量守恒曲线总结值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OrbitalEnergyCurveSummary: Sendable, Codable, Equatable {
    /// 按时间序列排列的轨道能量采样点。
    public let samples: [OrbitalEnergySample]
    /// 周期内时间平均比动能 $\langle e_k \rangle$（单位：$\mathrm{J/kg}$）。
    public let timeAveragedKineticEnergyJoulesPerKg: Double
    /// 周期内时间平均比势能 $\langle e_p \rangle$（单位：$\mathrm{J/kg}$）。
    public let timeAveragedPotentialEnergyJoulesPerKg: Double
    /// 时间平均总比机械能 $\langle \varepsilon \rangle$（单位：$\mathrm{J/kg}$）。
    public let averageTotalSpecificEnergyJoulesPerKg: Double
    /// 实测时间平均维里比 $\langle e_k \rangle / |\langle e_p \rangle|$（纯二体闭合轨严格趋近 `0.5`）。
    public let virialTheoremRatio: Double
    /// 最小比动能（远拱点附近，单位：$\mathrm{J/kg}$）。
    public let minKineticEnergyJoulesPerKg: Double
    /// 最大比动能（近拱点附近，单位：$\mathrm{J/kg}$）。
    public let maxKineticEnergyJoulesPerKg: Double
    /// 总机械能曲线相对振幅波动（无推力理想轨趋近机器精度 $0$）。
    public let energyRelativeVariation: Double

    /// 【业务意图】：构建轨道能量交换与维里定理验证报告。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        samples: [OrbitalEnergySample],
        timeAveragedKineticEnergyJoulesPerKg: Double,
        timeAveragedPotentialEnergyJoulesPerKg: Double,
        averageTotalSpecificEnergyJoulesPerKg: Double,
        virialTheoremRatio: Double,
        minKineticEnergyJoulesPerKg: Double,
        maxKineticEnergyJoulesPerKg: Double,
        energyRelativeVariation: Double
    ) {
        self.samples = samples
        self.timeAveragedKineticEnergyJoulesPerKg = timeAveragedKineticEnergyJoulesPerKg
        self.timeAveragedPotentialEnergyJoulesPerKg = timeAveragedPotentialEnergyJoulesPerKg
        self.averageTotalSpecificEnergyJoulesPerKg = averageTotalSpecificEnergyJoulesPerKg
        self.virialTheoremRatio = virialTheoremRatio
        self.minKineticEnergyJoulesPerKg = minKineticEnergyJoulesPerKg
        self.maxKineticEnergyJoulesPerKg = maxKineticEnergyJoulesPerKg
        self.energyRelativeVariation = energyRelativeVariation
    }
}

/// 【职责说明】：提供齐奥尔科夫斯基多级火箭预算分析、最佳分级质量优化、有效载荷扫描、重力损失估算以及轨道能谱曲线分析引擎。
/// 【设计模式】：无状态推进与能量动力学分析器。
/// 【设计原则】：遵循单一职责原则(SRP)与工程单位严格一致规范。
public enum TsiolkovskyAndEnergyAnalyzer {
    /// 近地轨道标准入轨总速度增量需求参考阈值（含重力、阻力与转弯损失，单位：$\mathrm{m/s}$）。
    public static let nominalLeoAscentDeltaVRequirement: Double = 9_200.0

    // MARK: - Rocket Staging Analysis & Optimization

    /// 【业务意图】：逐级拆解多级运载火箭的齐奥尔科夫斯基质量比、推进时间、推重比及入轨可行性。
    /// 【边界条件】：支持 0 级（仅载荷无推力）至任意多级结构；自动防护零质量或零推力除零奇异。
    /// 【副作用说明】：无。
    public static func analyzeStaging(budget: RocketMissionBudget) -> RocketStagingAnalysis {
        let g0 = AstronomicalConstants.standardGravityMetersPerSec2
        var upperMass = budget.payloadMassKg
        var reverseMetrics: [StagePerformanceMetrics] = []
        reverseMetrics.reserveCapacity(budget.stages.count)

        var totalIdealDv = 0.0
        var totalBurnTime = 0.0

        for idx in stride(from: budget.stages.count - 1, through: 0, by: -1) {
            let stage = budget.stages[idx]
            let stagePropPlusDry = stage.dryMassKg + stage.propellantMassKg
            let finalMass = stage.dryMassKg + upperMass
            let initialMass = finalMass + stage.propellantMassKg
            let massRatio = finalMass > 0.0 ? initialMass / finalMass : 1.0
            let structuralFrac = stagePropPlusDry > 0.0 ? stage.dryMassKg / stagePropPlusDry : 1.0
            let payloadRatio = stagePropPlusDry > 0.0 ? upperMass / stagePropPlusDry : 0.0
            let ve = stage.effectiveExhaustVelocityMetersPerSec
            let dv = (massRatio > 1.0) ? (ve * log(massRatio)) : 0.0
            let burnSec = stage.thrustNewtons > 1.0 ? (stage.propellantMassKg * ve / stage.thrustNewtons) : 0.0
            let initTWR = initialMass > 0.0 ? (stage.thrustNewtons / (initialMass * g0)) : 0.0
            let finalTWR = finalMass > 0.0 ? (stage.thrustNewtons / (finalMass * g0)) : 0.0

            totalIdealDv += dv
            totalBurnTime += burnSec

            reverseMetrics.append(
                StagePerformanceMetrics(
                    id: stage.id,
                    stageIndex: idx,
                    stageName: stage.stageName,
                    dryMassKg: stage.dryMassKg,
                    propellantMassKg: stage.propellantMassKg,
                    upperStackMassKg: upperMass,
                    initialMassKg: initialMass,
                    finalMassKg: finalMass,
                    massRatio: massRatio,
                    structuralFraction: structuralFrac,
                    payloadRatio: payloadRatio,
                    effectiveExhaustVelocityMetersPerSec: ve,
                    idealDeltaVMetersPerSec: dv,
                    burnDurationSeconds: burnSec,
                    initialThrustToWeight: initTWR,
                    finalThrustToWeight: finalTWR
                )
            )
            upperMass = initialMass
        }

        let orderedMetrics = Array(reverseMetrics.reversed())
        let glom = budget.grossLiftOffMassKg
        let usableDv = totalIdealDv * (1.0 - budget.gravityLossReserveFraction)
        let reserveLoss = totalIdealDv - usableDv
        let liftoffTWR = orderedMetrics.first?.initialThrustToWeight ?? 0.0
        let firstBurn = orderedMetrics.first?.burnDurationSeconds ?? 0.0
        let estimatedLoss = estimateGravityAndSteeringLosses(
            initialThrustToWeight: max(0.2, liftoffTWR),
            burnDurationSeconds: firstBurn,
            burnDeltaVMetersPerSec: orderedMetrics.first?.idealDeltaVMetersPerSec ?? 0.0,
            isOrbitalUpperStageOnly: liftoffTWR < 0.85
        ).totalPenaltyMetersPerSec

        let meetsOrbital = totalIdealDv >= nominalLeoAscentDeltaVRequirement && liftoffTWR > 1.02

        return RocketStagingAnalysis(
            grossLiftOffMassKg: glom,
            payloadMassKg: budget.payloadMassKg,
            payloadMassFraction: budget.payloadMassFraction,
            idealTotalDeltaVMetersPerSec: totalIdealDv,
            usableDeltaVMetersPerSec: usableDv,
            gravityLossReserveMetersPerSec: reserveLoss,
            estimatedAscentGravityLossMetersPerSec: estimatedLoss,
            stageMetrics: orderedMetrics,
            totalBurnDurationSeconds: totalBurnTime,
            liftoffThrustToWeight: liftoffTWR,
            meetsOrbitalLaunchCriteria: meetsOrbital
        )
    }

    /// 【业务意图】：使用黄金分割一维数值极值求解给定载荷与目标 $\Delta v$ 下的最小起飞重量两级火箭最佳级间分配比例。
    /// 【边界条件】：单级无法达到目标质量比时返回 `equivalentSingleStageMassKg = nil`，直观印证火箭分级必要性。
    /// 【副作用说明】：无。
    public static func optimizeTwoStageDesign(
        payloadMassKg: Double,
        targetDeltaVMetersPerSec targetDv: Double,
        stage1IspSeconds: Double = 311.0,
        stage1StructuralFraction: Double = 0.08,
        stage2IspSeconds: Double = 348.0,
        stage2StructuralFraction: Double = 0.09,
        stage1ThrustToWeight: Double = 1.35,
        stage2ThrustToWeight: Double = 0.85
    ) throws -> OptimalTwoStageDesign {
        let pay = max(1.0, payloadMassKg)
        let dvReq = max(100.0, targetDv)
        let g0 = AstronomicalConstants.standardGravityMetersPerSec2
        let ve1 = max(100.0, stage1IspSeconds) * g0
        let ve2 = max(100.0, stage2IspSeconds) * g0
        let eps1 = min(0.45, max(0.02, stage1StructuralFraction))
        let eps2 = min(0.45, max(0.02, stage2StructuralFraction))

        // 对于给定分配比例 f in (0, 1)，第二级承担 (1 - f) * dvReq，第一级承担 f * dvReq
        func buildStagesForSplit(_ splitFraction: Double) -> (glom: Double, stage1: RocketStageSpec, stage2: RocketStageSpec)? {
            let dv1 = splitFraction * dvReq
            let dv2 = (1.0 - splitFraction) * dvReq
            let r2 = exp(dv2 / ve2)
            let r1 = exp(dv1 / ve1)

            // 由结构系数 eps = m_dry / (m_dry + m_prop) 与 R = (m_upper + m_dry + m_prop)/(m_upper + m_dry) 联立解：
            // 令 alpha = eps * R; 要求 alpha < 1 才能收敛有限正质量！
            let denom2 = 1.0 - eps2 * r2
            let denom1 = 1.0 - eps1 * r1
            guard denom2 > 1e-4 && denom1 > 1e-4 else { return nil }

            let m0Stage2 = pay * r2 * (1.0 - eps2) / denom2
            let stage2StructPlusProp = m0Stage2 - pay
            let dry2 = eps2 * stage2StructPlusProp
            let prop2 = (1.0 - eps2) * stage2StructPlusProp

            let m0Total = m0Stage2 * r1 * (1.0 - eps1) / denom1
            let stage1StructPlusProp = m0Total - m0Stage2
            let dry1 = eps1 * stage1StructPlusProp
            let prop1 = (1.0 - eps1) * stage1StructPlusProp

            let s1 = RocketStageSpec(
                stageName: "Optimized Booster Stage 1",
                dryMassKg: dry1,
                propellantMassKg: prop1,
                specificImpulseSeconds: stage1IspSeconds,
                thrustNewtons: m0Total * g0 * max(1.05, stage1ThrustToWeight)
            )
            let s2 = RocketStageSpec(
                stageName: "Optimized Vacuum Stage 2",
                dryMassKg: dry2,
                propellantMassKg: prop2,
                specificImpulseSeconds: stage2IspSeconds,
                thrustNewtons: m0Stage2 * g0 * max(0.4, stage2ThrustToWeight)
            )
            return (m0Total, s1, s2)
        }

        // 先扫描可行区间 bounds，确保黄金分割覆盖全球极小值
        var validSamples: [(f: Double, glom: Double)] = []
        for idx in 1...99 {
            let f = Double(idx) / 100.0
            if let res = buildStagesForSplit(f) {
                validSamples.append((f, res.glom))
            }
        }
        guard let coarseBest = validSamples.min(by: { $0.glom < $1.glom }) else {
            throw ApsisError.degenerateOrbit(
                reason: "Target delta-v \(Int(dvReq)) m/s exceeds structural mass-ratio feasibility for two stages"
            )
        }

        var lo = max(0.02, coarseBest.f - 0.06)
        var hi = min(0.98, coarseBest.f + 0.06)
        let phi = 0.5 * (sqrt(5.0) - 1.0)
        func evalGlom(_ f: Double) -> Double {
            buildStagesForSplit(f)?.glom ?? 1e30
        }

        var c = hi - phi * (hi - lo)
        var d = lo + phi * (hi - lo)
        var fc = evalGlom(c)
        var fd = evalGlom(d)
        for _ in 0..<56 {
            if abs(hi - lo) < 1e-9 { break }
            if fc < fd {
                hi = d
                d = c
                fd = fc
                c = hi - phi * (hi - lo)
                fc = evalGlom(c)
            } else {
                lo = c
                c = d
                fc = fd
                d = lo + phi * (hi - lo)
                fd = evalGlom(d)
            }
        }

        let bestF = 0.5 * (lo + hi)
        guard let bestBuild = buildStagesForSplit(bestF) else {
            throw ApsisError.numericalDivergence(step: 56, residual: dvReq)
        }

        // 对比单级 SSTO 所需质量（使用二级更高比冲和较低结构比作为宽容参照）
        let sstoEps = min(eps1, eps2)
        let sstoVe = max(ve1, ve2)
        let sstoR = exp(dvReq / sstoVe)
        let sstoDenom = 1.0 - sstoEps * sstoR
        let sstoMass: Double?
        let factor: Double?
        if sstoDenom > 1e-4 {
            let mSSTO = pay * sstoR * (1.0 - sstoEps) / sstoDenom
            sstoMass = mSSTO
            factor = mSSTO / max(1.0, bestBuild.glom)
        } else {
            sstoMass = nil
            factor = nil
        }

        let budget = RocketMissionBudget(
            payloadMassKg: pay,
            stages: [bestBuild.stage1, bestBuild.stage2],
            gravityLossReserveFraction: 0.12
        )

        return OptimalTwoStageDesign(
            payloadMassKg: pay,
            targetDeltaVMetersPerSec: dvReq,
            optimalFirstStageDeltaVFraction: bestF,
            firstStageDeltaVMetersPerSec: bestF * dvReq,
            secondStageDeltaVMetersPerSec: (1.0 - bestF) * dvReq,
            minimumGrossMassKg: bestBuild.glom,
            payloadMassFraction: pay / bestBuild.glom,
            synthesizedBudget: budget,
            equivalentSingleStageMassKg: sstoMass,
            stagingMassReductionFactor: factor
        )
    }

    /// 【业务意图】：采用拉格朗日乘数定理将任意 $N$ 级火箭最小起飞总重优化问题降维为严格单调一维求根并求解。
    /// 【边界条件】：若目标 $\Delta v$ 超出所有级段 $\sum c_k \ln(1/\epsilon_k)$ 的结构理论极值，抛出 `ApsisError.degenerateOrbit`。
    /// 【副作用说明】：无。
    public static func optimizeNStageAllocation(
        payloadMassKg: Double,
        targetDeltaVMetersPerSec targetDv: Double,
        stageInputs: [StageOptimizationInput]
    ) throws -> NStageOptimalAllocation {
        guard !stageInputs.isEmpty else {
            throw ApsisError.degenerateOrbit(reason: "At least one rocket stage specification is required")
        }
        let pay = max(1.0, payloadMassKg)
        let dvReq = max(50.0, targetDv)
        let g0 = AstronomicalConstants.standardGravityMetersPerSec2
        let exhaustSpeeds = stageInputs.map { $0.specificImpulseSeconds * g0 }

        // 计算理论极限速度增量（所有级质量比趋向 1/eps_k 时的渐近上限）
        let maxTheoreticalDv = zip(exhaustSpeeds, stageInputs).reduce(0.0) { acc, pair in
            acc + pair.0 * log(1.0 / pair.1.structuralFraction)
        }
        guard dvReq < maxTheoreticalDv * 0.99 else {
            throw ApsisError.degenerateOrbit(
                reason: String(
                    format: "Target delta-v %.0f m/s exceeds N-stage structural feasibility limit %.0f m/s",
                    dvReq,
                    maxTheoreticalDv
                )
            )
        }

        func massRatios(forBeta beta: Double) -> [Double] {
            zip(exhaustSpeeds, stageInputs).map { c, spec in
                let raw = (beta * c - 1.0) / (beta * c * spec.structuralFraction)
                return max(1.0, raw)
            }
        }

        func totalDeltaV(forBeta beta: Double) -> Double {
            let ratios = massRatios(forBeta: beta)
            return zip(exhaustSpeeds, ratios).reduce(0.0) { $0 + $1.0 * log($1.1) }
        }

        let minThresholds = zip(exhaustSpeeds, stageInputs).map { c, spec in
            1.0 / (c * (1.0 - spec.structuralFraction))
        }
        var lo = (minThresholds.min() ?? 1e-4) * (1.0 + 1e-9)
        var hi = (minThresholds.max() ?? 1e-3) * 10.0
        while totalDeltaV(forBeta: hi) < dvReq && hi < 1e3 {
            hi *= 2.0
        }

        for _ in 0..<80 {
            let mid = 0.5 * (lo + hi)
            if totalDeltaV(forBeta: mid) < dvReq {
                lo = mid
            } else {
                hi = mid
            }
            if abs(hi - lo) <= 1e-12 * max(1.0, mid) {
                break
            }
        }

        let betaOpt = 0.5 * (lo + hi)
        let finalRatios = massRatios(forBeta: betaOpt)
        let finalDvs = zip(exhaustSpeeds, finalRatios).map { $0 * log($1) }

        var upperMass = pay
        var reversedSpecs: [RocketStageSpec] = []
        reversedSpecs.reserveCapacity(stageInputs.count)
        for idx in stride(from: stageInputs.count - 1, through: 0, by: -1) {
            let spec = stageInputs[idx]
            let r = finalRatios[idx]
            let eps = spec.structuralFraction
            let denom = max(1e-5, 1.0 - eps * r)
            let m0 = upperMass * r * (1.0 - eps) / denom
            let stageMass = max(2.0, m0 - upperMass)
            let dry = eps * stageMass
            let prop = (1.0 - eps) * stageMass
            reversedSpecs.append(
                RocketStageSpec(
                    stageName: spec.stageName,
                    dryMassKg: dry,
                    propellantMassKg: prop,
                    specificImpulseSeconds: spec.specificImpulseSeconds,
                    thrustNewtons: m0 * g0 * spec.targetThrustToWeight
                )
            )
            upperMass = m0
        }

        let orderedSpecs = Array(reversedSpecs.reversed())
        let budget = RocketMissionBudget(
            payloadMassKg: pay,
            stages: orderedSpecs,
            gravityLossReserveFraction: 0.12
        )

        return NStageOptimalAllocation(
            payloadMassKg: pay,
            targetDeltaVMetersPerSec: dvReq,
            lagrangeMultiplierBeta: betaOpt,
            stageMassRatios: finalRatios,
            stageDeltaVsMetersPerSec: finalDvs,
            minimumGrossMassKg: upperMass,
            synthesizedBudget: budget
        )
    }

    /// 【业务意图】：对固定分级箭体扫描有效载荷质量区间，刻画有效载荷指数衰减敏感性。
    /// 【边界条件】：扫描点数量至少为 2；质量下限钳制为非负。
    /// 【副作用说明】：无。
    public static func sweepPayloadSensitivity(
        baseBudget: RocketMissionBudget,
        payloadMassRangeKg: ClosedRange<Double>,
        sampleCount: Int = 20
    ) -> [PayloadSensitivityPoint] {
        let count = max(2, sampleCount)
        let lo = max(0.0, payloadMassRangeKg.lowerBound)
        let hi = max(lo, payloadMassRangeKg.upperBound)
        var points: [PayloadSensitivityPoint] = []
        points.reserveCapacity(count)

        for idx in 0..<count {
            let frac = Double(idx) / Double(count - 1)
            let payload = lo + (hi - lo) * frac
            var modified = baseBudget
            modified.payloadMassKg = payload
            let analysis = analyzeStaging(budget: modified)
            points.append(
                PayloadSensitivityPoint(
                    payloadMassKg: payload,
                    grossLiftOffMassKg: analysis.grossLiftOffMassKg,
                    payloadMassFraction: analysis.payloadMassFraction,
                    idealDeltaVMetersPerSec: analysis.idealTotalDeltaVMetersPerSec,
                    usableDeltaVMetersPerSec: analysis.usableDeltaVMetersPerSec,
                    liftoffThrustToWeight: analysis.liftoffThrustToWeight
                )
            )
        }
        return points
    }

    /// 【业务意图】：结合起飞推重比与点火弧长估算上升段重力投影损失及有限推力轨道弯曲损耗。
    /// 【边界条件】：区分地面起飞助推级与真空在轨上面级模式，避免误把低推重比真空上面级判为无法悬停。
    /// 【副作用说明】：无。
    public static func estimateGravityAndSteeringLosses(
        initialThrustToWeight twr: Double,
        burnDurationSeconds burnDuration: Double,
        burnDeltaVMetersPerSec burnDv: Double,
        orbitalRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters + 250_000.0,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu,
        isOrbitalUpperStageOnly: Bool = false
    ) -> GravityLossEstimate {
        let g0 = AstronomicalConstants.standardGravityMetersPerSec2
        let clampedBurn = max(0.0, burnDuration)
        let clampedTwr = max(0.05, twr)

        let gravityLoss: Double
        let finiteSteeringLoss: Double

        if isOrbitalUpperStageOnly {
            // 在轨点弧长非瞬时损耗近似：dV_loss ≈ (1/24) * (mu / r^3) * tau_burn^2 * dV
            gravityLoss = 0.0
            let n2 = mu / pow(max(1.0e5, orbitalRadiusMeters), 3.0)
            finiteSteeringLoss = min(burnDv * 0.25, (1.0 / 24.0) * n2 * clampedBurn * clampedBurn * burnDv)
        } else {
            // 上升重力转弯积分近似：垂直离架 + 俯仰转弯平均 sin(gamma_eff)
            // 当 TWR 越接近 1，悬停滞空占比越大、重力损耗趋向失控；典型 TWR 1.3~1.5 约为 1,050~1,350 m/s
            let hoverFraction = 1.0 / max(1.01, clampedTwr)
            let effectivePitchSine = min(0.95, 0.42 + 0.35 * hoverFraction)
            gravityLoss = g0 * clampedBurn * effectivePitchSine * 0.68
            finiteSteeringLoss = 0.06 * gravityLoss
        }

        let total = gravityLoss + finiteSteeringLoss
        let note: String
        if isOrbitalUpperStageOnly {
            note = String(
                format: "Finite-burn orbital arc loss over %.0f s adds %.1f m/s cosine penalty relative to an impulsive kick.",
                clampedBurn,
                finiteSteeringLoss
            )
        } else if clampedTwr < 1.05 {
            note = String(
                format: "Liftoff TWR %.2f is too close to unity; excessive hover time inflates gravity losses to %.0f m/s.",
                clampedTwr,
                total
            )
        } else {
            note = String(
                format: "At liftoff TWR %.2f over a %.0f s ascent burn, gravity turn losses total %.0f m/s.",
                clampedTwr,
                clampedBurn,
                total
            )
        }

        return GravityLossEstimate(
            initialThrustToWeight: clampedTwr,
            burnDurationSeconds: clampedBurn,
            gravityLossMetersPerSec: gravityLoss,
            finiteBurnSteeringLossMetersPerSec: finiteSteeringLoss,
            totalPenaltyMetersPerSec: total,
            engineeringNote: note
        )
    }
}

/// 【职责说明】：沿着开普勒闭合轨或仿真轨迹采样动能、引力势能、总机械能与引力瞬时功率曲线，验证开普勒轨道能量守恒与维里定理。
/// 【设计模式】：无状态轨道能量谱分析器。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum OrbitalEnergyAnalyzer {
    /// 【业务意图】：对闭合开普勒轨道沿完整周期按等时间间隔采样比动能、比势能及维里定理时间平均值。
    /// 【边界条件】：非闭合轨返回空采样并由 `KeplerSolver` 抛出退化错误；采样数至少为 12。
    /// 【副作用说明】：无。
    public static func analyzeEnergyCurve(
        from elements: OrbitalElements,
        sampleCount: Int = 96
    ) throws -> OrbitalEnergyCurveSummary {
        guard let period = elements.orbitalPeriodSeconds, period > 1e-9 else {
            throw ApsisError.degenerateOrbit(
                reason: "Periodic virial energy curve analysis requires a closed elliptical or circular orbit"
            )
        }

        let count = max(12, sampleCount)
        let mu = elements.gravitationalParameterMu
        var samples: [OrbitalEnergySample] = []
        samples.reserveCapacity(count)

        for idx in 0..<count {
            let t = period * (Double(idx) / Double(count))
            let state = try KeplerSolver.stateVector(from: elements, atElapsedSeconds: t)
            let breakdown = try KeplerSolver.perifocalBreakdown(from: elements, atElapsedSeconds: t)
            samples.append(
                makeEnergySample(
                    elapsedSeconds: t,
                    trueAnomalyRad: breakdown.anomaly.trueAnomalyRad,
                    state: state,
                    gravitationalParameterMu: mu
                )
            )
        }

        return summarize(samples: samples)
    }

    /// 【业务意图】：将任意积分轨迹采样数组（含变轨脉冲与摄动）转换为动能/势能曲线分析报表。
    /// 【边界条件】：空采样数组返回全零安全报表。
    /// 【副作用说明】：无。
    public static func analyzeEnergyCurve(
        fromTrajectory trajectory: [OrbitalTrajectorySample],
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) -> OrbitalEnergyCurveSummary {
        let energySamples = trajectory.map { sample in
            let state = OrbitalStateVector(
                positionMeters: sample.positionMeters,
                velocityMetersPerSecond: sample.velocityMetersPerSecond,
                gravitationalParameterMu: mu
            )
            return makeEnergySample(
                elapsedSeconds: sample.elapsedSeconds,
                trueAnomalyRad: sample.trueAnomalyRad,
                state: state,
                gravitationalParameterMu: mu
            )
        }
        return summarize(samples: energySamples)
    }

    private static func makeEnergySample(
        elapsedSeconds: Double,
        trueAnomalyRad: Double,
        state: OrbitalStateVector,
        gravitationalParameterMu mu: Double
    ) -> OrbitalEnergySample {
        let r = max(1.0, state.radiusMeters)
        let vSq = state.velocityMetersPerSecond.magnitudeSquared
        let speed = sqrt(vSq)
        let ek = 0.5 * vSq
        let ep = -mu / r
        let total = ek + ep
        let power = (-mu / (r * r * r)) * state.positionMeters.dot(state.velocityMetersPerSecond)
        let virial = abs(ep) > 1e-6 ? (ek / abs(ep)) : 0.0

        return OrbitalEnergySample(
            elapsedSeconds: elapsedSeconds,
            trueAnomalyRad: trueAnomalyRad,
            radiusMeters: r,
            speedMetersPerSec: speed,
            specificKineticEnergyJoulesPerKg: ek,
            specificPotentialEnergyJoulesPerKg: ep,
            totalSpecificEnergyJoulesPerKg: total,
            instantaneousGravityPowerWattsPerKg: power,
            instantaneousVirialRatio: virial
        )
    }

    private static func summarize(samples: [OrbitalEnergySample]) -> OrbitalEnergyCurveSummary {
        guard !samples.isEmpty else {
            return OrbitalEnergyCurveSummary(
                samples: [],
                timeAveragedKineticEnergyJoulesPerKg: 0.0,
                timeAveragedPotentialEnergyJoulesPerKg: 0.0,
                averageTotalSpecificEnergyJoulesPerKg: 0.0,
                virialTheoremRatio: 0.0,
                minKineticEnergyJoulesPerKg: 0.0,
                maxKineticEnergyJoulesPerKg: 0.0,
                energyRelativeVariation: 0.0
            )
        }

        let n = Double(samples.count)
        let avgEk = samples.reduce(0.0) { $0 + $1.specificKineticEnergyJoulesPerKg } / n
        let avgEp = samples.reduce(0.0) { $0 + $1.specificPotentialEnergyJoulesPerKg } / n
        let avgTotal = samples.reduce(0.0) { $0 + $1.totalSpecificEnergyJoulesPerKg } / n
        let virialRatio = abs(avgEp) > 1e-6 ? (avgEk / abs(avgEp)) : 0.0

        var minEk = samples[0].specificKineticEnergyJoulesPerKg
        var maxEk = samples[0].specificKineticEnergyJoulesPerKg
        var minTot = samples[0].totalSpecificEnergyJoulesPerKg
        var maxTot = samples[0].totalSpecificEnergyJoulesPerKg

        for s in samples {
            minEk = min(minEk, s.specificKineticEnergyJoulesPerKg)
            maxEk = max(maxEk, s.specificKineticEnergyJoulesPerKg)
            minTot = min(minTot, s.totalSpecificEnergyJoulesPerKg)
            maxTot = max(maxTot, s.totalSpecificEnergyJoulesPerKg)
        }

        let scale = max(1.0, abs(avgTotal))
        let relVar = (maxTot - minTot) / scale

        return OrbitalEnergyCurveSummary(
            samples: samples,
            timeAveragedKineticEnergyJoulesPerKg: avgEk,
            timeAveragedPotentialEnergyJoulesPerKg: avgEp,
            averageTotalSpecificEnergyJoulesPerKg: avgTotal,
            virialTheoremRatio: virialRatio,
            minKineticEnergyJoulesPerKg: minEk,
            maxKineticEnergyJoulesPerKg: maxEk,
            energyRelativeVariation: relVar
        )
    }
}

/// 【职责说明】：记录轨道故障验尸练习中学习者诊断决策与注入参数修复的综合评测输出。
/// 【设计模式】：故障排障评估结果 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FaultDiagnosticEvaluation: Sendable, Codable, Equatable {
    /// 关联的故障场景 ID。
    public let scenarioID: String
    /// 是否选对物理机制根因选项并达成参数修复容差。
    public let isResolved: Bool
    /// 假说选择是否正确。
    public let hypothesisMatched: Bool
    /// 数值参数修正是否在工程允许容差内。
    public let parameterRestored: Bool
    /// 实测相对偏差百分比（用于向用户解释还差多少或已完美匹配）。
    public let relativeParameterErrorPercent: Double
    /// 面向英语学习者的完整诊断反馈正文。
    public let feedbackMessage: String

    /// 【业务意图】：构建故障排障评测结果。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        scenarioID: String,
        isResolved: Bool,
        hypothesisMatched: Bool,
        parameterRestored: Bool,
        relativeParameterErrorPercent: Double,
        feedbackMessage: String
    ) {
        self.scenarioID = scenarioID
        self.isResolved = isResolved
        self.hypothesisMatched = hypothesisMatched
        self.parameterRestored = parameterRestored
        self.relativeParameterErrorPercent = relativeParameterErrorPercent
        self.feedbackMessage = feedbackMessage
    }
}

/// 【职责说明】：内置八大经典轨道动力学故障注入场景目录（覆盖相位逆行误判、近地点速度耦合、奥伯特深井点火、$J_2$ 进动符号等常见工程事故）。
/// 【设计模式】：静态领域故障知识库（Fault Seed Catalog）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英语内容规范。
public enum OrbitalFaultCatalog {
    /// 故障场景 1：反常“越靠近地球越慢”速度律破坏。
    public static let invertedPeriapsisSpeed = OrbitalFaultScenario(
        id: "FAULT-ORB-01",
        title: "Inverted Periapsis Speed Telemetry",
        symptomSummary: "The spacecraft telemetry reports lower orbital speed at perigee (3,900 m/s) than at apogee (8,200 m/s) while eccentricity is 0.48.",
        corruptedParameterKey: "periapsis_velocity_sign",
        nominalValue: 1.0,
        faultyValue: -1.0,
        diagnosticOptions: [
            "Specific angular momentum r * v_theta is inverted, violating Kepler's 2nd Law equal areas.",
            "Earth's gravity becomes repulsive inside 10,000 km altitude.",
            "Solar radiation pressure accelerates the spacecraft at apogee."
        ],
        resolutionSummary: "Conservation of specific angular momentum h = r * v_theta forces speed to peak at minimum radius (periapsis) and trough at maximum radius (apoapsis)."
    )

    /// 故障场景 2：交会追赶错施顺行加速脉冲导致被目标甩得更远。
    public static let progradePhasingMistake = OrbitalFaultScenario(
        id: "FAULT-ORB-02",
        title: "Runaway Chaser Separation",
        symptomSummary: "To catch a station 18° ahead in the same 400 km orbit, flight dynamics fired +35 m/s prograde — yet the station drifted even farther ahead after one orbit.",
        corruptedParameterKey: "phasing_burn_prograde_mps",
        nominalValue: -14.2,
        faultyValue: 35.0,
        diagnosticOptions: [
            "Firing prograde raised semi-major axis and lengthened orbital period, making the chaser lag further behind.",
            "The thruster nozzle was misaligned radially inward.",
            "Atmospheric drag only acts on the target station, not the chaser."
        ],
        resolutionSummary: "In orbital mechanics, catching a leading target requires firing retrograde (-14.2 m/s) to drop into a tighter orbit with a shorter Keplerian period."
    )

    /// 故障场景 3：星际逃逸点燃在远拱点而非奥伯特近拱点导致无法逃离。
    public static let highAltitudeOberthMistake = OrbitalFaultScenario(
        id: "FAULT-ORB-03",
        title: "Failed Escape Injection at Apogee",
        symptomSummary: "A 3.4 km/s trans-Mars burn executed at 38,000 km altitude failed to achieve positive C3 escape energy, whereas the identical burn at 250 km altitude succeeds easily.",
        corruptedParameterKey: "oberth_injection_radius_km",
        nominalValue: 6_628.0,
        faultyValue: 44_378.0,
        diagnosticOptions: [
            "Because kinetic energy gain scales as dE = v * dv + 0.5 * dv^2, burning deep in the gravity well maximizes thrust work.",
            "Rocket specific impulse drops by 60% above geostationary altitude.",
            "Gravity vanishes completely above 20,000 km."
        ],
        resolutionSummary: "The Oberth effect amplifies kinetic energy extraction when propellant is burned at peak speed deep inside the planetary gravity well."
    )

    /// 故障场景 4：1.52 AU 火星任务误用 km 与 m 换算导致 $\mu_\odot$ 衰减三个数量级。
    public static let solarMuUnitCorruption = OrbitalFaultScenario(
        id: "FAULT-ORB-04",
        title: "Catastrophic Heliocentric Period Drift",
        symptomSummary: "Simulated Earth orbital period reads 36,525 days instead of 365.25 days after a telemetry constant update.",
        corruptedParameterKey: "solar_mu_scale_factor",
        nominalValue: 1.0,
        faultyValue: 0.000_1,
        diagnosticOptions: [
            "Gravitational parameter mu is scaled down by 10^-4, stretching T = 2*pi*sqrt(a^3/mu) by 100x.",
            "Earth's orbital eccentricity jumped from 0.0167 to 0.99.",
            "Leap year calendar drift accumulated over two centuries."
        ],
        resolutionSummary: "Because orbital period scales inversely with sqrt(mu), a 10,000x under-estimate of solar mu inflates orbital period by exactly 100x."
    )

    /// 故障场景 5：低轨太阳同步卫星倾斜角误设顺行 $81.8^\circ$ 导致升交点反向漂移。
    public static let sunSyncInclinationSignFault = OrbitalFaultScenario(
        id: "FAULT-ORB-05",
        title: "Reversed Sun-Synchronous Nodal Precession",
        symptomSummary: "A 700 km Earth-observation satellite launched to 81.8° inclination is precessing westward (-1.0°/day) instead of tracking the Sun eastward (+0.986°/day).",
        corruptedParameterKey: "sun_sync_inclination_deg",
        nominalValue: 98.19,
        faultyValue: 81.81,
        diagnosticOptions: [
            "J2 nodal drift is proportional to -cos(i); eastward sun-synchronous precession requires a retrograde inclination > 90°.",
            "Atmospheric drag reverses orbital inclination within 24 hours.",
            "Solar radiation pressure twists the orbital plane eastward."
        ],
        resolutionSummary: "Earth's equatorial bulge causes westward nodal regression for prograde orbits (i < 90°); setting i = 98.19° makes cos(i) negative so nodes march eastward at 360°/year."
    )

    /// 故障场景 6：齐奥尔科夫斯基公式遗漏标准重力常数 $g_0 = 9.80665\ \mathrm{m/s^2}$。
    public static let tsiolkovskyMissingG0Fault = OrbitalFaultScenario(
        id: "FAULT-ORB-06",
        title: "Ten-Fold Under-Estimated Stage Delta-V",
        symptomSummary: "A vacuum engine rated at Isp = 350 s with mass ratio e^1 = 2.718 reports only 350 m/s delta-v instead of ~3,432 m/s.",
        corruptedParameterKey: "isp_gravity_multiplier",
        nominalValue: 9.806_65,
        faultyValue: 1.0,
        diagnosticOptions: [
            "Effective exhaust velocity v_e = Isp * g0 was missing the g0 = 9.80665 m/s^2 conversion factor.",
            "Natural logarithm was replaced with base-10 logarithm.",
            "Propellant tank structural mass doubled during staging."
        ],
        resolutionSummary: "Specific impulse is quoted in seconds for historical convenience; multiplying by g0 = 9.80665 m/s^2 recovers physical exhaust speed in m/s."
    )

    /// 故障场景 7：霍曼转移 vs 双椭圆误用于中等 $r_2/r_1 = 4.0$ 升轨浪费大量推进剂。
    public static let subCrossoverBiEllipticFault = OrbitalFaultScenario(
        id: "FAULT-ORB-07",
        title: "Inefficient Bi-Elliptic Transfer Below 11.94 Ratio",
        symptomSummary: "Mission planning selected a 3-burn bi-elliptic profile for an r2/r1 = 4.0 orbit raise, burning 14% more delta-v and taking 5x longer than Hohmann.",
        corruptedParameterKey: "transfer_intermediate_multiplier",
        nominalValue: 1.0,
        faultyValue: 3.0,
        diagnosticOptions: [
            "Bi-elliptic transfers only save delta-v when r2/r1 > 11.94; at 4.0, two-impulse Hohmann is strictly optimal.",
            "Three burns always consume less fuel than two burns regardless of radius ratio.",
            "Apogee braking burns actually add energy instead of removing it."
        ],
        resolutionSummary: "The classic 11.94 crossover arises because the extra deep-space plane/periapsis efficiency only outweighs the third braking burn for very large radius ratios."
    )

    /// 故障场景 8：非辛欧拉/粗糙积分步长导致长时仿真轨道螺旋坠毁或虚高逃逸。
    public static let nonSymplecticEnergyDriftFault = OrbitalFaultScenario(
        id: "FAULT-ORB-08",
        title: "Artificial Secular Energy Gain in Long Propagation",
        symptomSummary: "Over 40 unpowered orbits with a large 120 s step, total specific mechanical energy climbed steadily by +3.4% even though no thrusters fired.",
        corruptedParameterKey: "integrator_step_seconds",
        nominalValue: 10.0,
        faultyValue: 180.0,
        diagnosticOptions: [
            "Non-symplectic truncation error at oversized step sizes violates phase-space volume preservation; switch to Yoshida Symplectic 4 or tighten step size.",
            "Keplerian orbits naturally gain energy from vacuum fluctuations.",
            "Perifocal matrix rotation changes kinetic energy every revolution."
        ],
        resolutionSummary: "Symplectic integrators like Yoshida 4th-order preserve a nearby shadow Hamiltonian so energy error stays bounded rather than drifting monotonically."
    )

    /// 全部预置故障场景数组。
    public static let allScenarios: [OrbitalFaultScenario] = [
        invertedPeriapsisSpeed,
        progradePhasingMistake,
        highAltitudeOberthMistake,
        solarMuUnitCorruption,
        sunSyncInclinationSignFault,
        tsiolkovskyMissingG0Fault,
        subCrossoverBiEllipticFault,
        nonSymplecticEnergyDriftFault
    ]

    /// 【业务意图】：按场景唯一标识检索内置轨道故障。
    /// 【边界条件】：忽略大小写匹配；未命中返回 `nil`。
    /// 【副作用说明】：无。
    public static func scenario(id: String) -> OrbitalFaultScenario? {
        let key = id.lowercased()
        return allScenarios.first { $0.id.lowercased() == key }
    }
}

/// 【职责说明】：校验学习者对轨道故障验尸题目的诊断结论与修复数值，并支持直接在物理引擎中重演“被篡改 vs 正常”对比轨迹。
/// 【设计模式】：故障验证与重演引擎（Fault Verifier & Simulator）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum OrbitalFaultVerifier {
    /// 【业务意图】：评估学习者选中的根因假设与输入的修复数值是否与健康参考值吻合。
    /// 【边界条件】：默认第 0 项选项为科学根因（与 `OrbitalFaultCatalog` 一致）；支持可选数值参数容差检验（默认 `5%`）。
    /// 【副作用说明】：无。
    public static func evaluateDiagnostic(
        scenario: OrbitalFaultScenario,
        selectedOptionIndex: Int,
        proposedCorrectedValue: Double? = nil,
        relativeTolerance: Double = 0.05
    ) -> FaultDiagnosticEvaluation {
        let hypothesisCorrect = (selectedOptionIndex == 0)
        let target = scenario.nominalValue
        let candidateValue = proposedCorrectedValue ?? target
        let scale = max(1e-6, abs(target))
        let relError = abs(candidateValue - target) / scale
        let paramRestored = relError <= max(0.001, relativeTolerance)
        let resolved = hypothesisCorrect && paramRestored

        let feedback: String
        if resolved {
            feedback = "Fault resolved. \(scenario.resolutionSummary)"
        } else if !hypothesisCorrect {
            feedback = "Physical hypothesis mismatch: re-examine the observed telemetry versus conservation laws and try another root cause."
        } else {
            feedback = String(
                format: "Root cause identified, but the repaired parameter %.3g still differs by %.1f%% from nominal %.3g.",
                candidateValue,
                relError * 100.0,
                target
            )
        }

        return FaultDiagnosticEvaluation(
            scenarioID: scenario.id,
            isResolved: resolved,
            hypothesisMatched: hypothesisCorrect,
            parameterRestored: paramRestored,
            relativeParameterErrorPercent: relError * 100.0,
            feedbackMessage: feedback
        )
    }

    /// 【业务意图】：将指定故障场景的异常参数物理注入目标任务档案，仿真返回对照“健康轨迹 vs 故障轨迹”以供工作台双轨渲染。
    /// 【边界条件】：注入参数时严格隔离原任务，绝不修改传入 `profile` 引用；积分出错时透传领域异常。
    /// 【副作用说明】：纯仿真对比。
    public static func simulateNominalVsFaulty(
        profile: MissionProfile,
        scenario: OrbitalFaultScenario,
        stepSizeSeconds: Double = 30.0,
        integratorRegistry: OrbitalIntegratorRegistry = OrbitalIntegratorRegistry()
    ) throws -> (
        nominalSamples: [OrbitalTrajectorySample],
        faultySamples: [OrbitalTrajectorySample],
        discrepancySummary: String
    ) {
        let body = OrbitalBodyCatalog.body(id: profile.centralBodyID) ?? OrbitalBodyCatalog.earth
        let initialState = try KeplerSolver.stateVector(from: profile.initialElements, atElapsedSeconds: 0.0)
        let strategy = integratorRegistry.strategy(for: profile.integratorKind)

        let nominalSamples = try strategy.integrateTrajectory(
            initialState: initialState,
            durationSeconds: profile.simulationDurationSeconds,
            stepSizeSeconds: stepSizeSeconds,
            centralBodyRadiusMeters: body.equatorialRadiusMeters,
            burnNodes: profile.burnNodes
        )

        var faultyInitialState = initialState
        var faultyBurns = profile.burnNodes
        var faultyStep = stepSizeSeconds
        var faultyStrategy = strategy

        switch scenario.id {
        case OrbitalFaultCatalog.solarMuUnitCorruption.id:
            faultyInitialState.gravitationalParameterMu *= max(1e-6, scenario.faultyValue)
        case OrbitalFaultCatalog.progradePhasingMistake.id:
            if faultyBurns.isEmpty {
                faultyBurns = [
                    ManeuverBurnNode(
                        label: "Faulty Prograde Burn",
                        triggerEpochSeconds: 0.0,
                        deltaVProgradeMetersPerSec: scenario.faultyValue
                    )
                ]
            } else {
                faultyBurns[0].deltaVProgradeMetersPerSec = scenario.faultyValue
            }
        case OrbitalFaultCatalog.nonSymplecticEnergyDriftFault.id:
            faultyStrategy = integratorRegistry.strategy(for: .rk4)
            faultyStep = max(stepSizeSeconds, scenario.faultyValue)
        case OrbitalFaultCatalog.invertedPeriapsisSpeed.id:
            faultyInitialState = OrbitalStateVector(
                positionMeters: initialState.positionMeters,
                velocityMetersPerSecond: initialState.velocityMetersPerSecond * 0.62,
                epochJulianDate: initialState.epochJulianDate,
                gravitationalParameterMu: initialState.gravitationalParameterMu
            )
        default:
            if faultyBurns.isEmpty {
                faultyBurns = [
                    ManeuverBurnNode(
                        label: "Injected Anomaly Impulse",
                        triggerEpochSeconds: 0.0,
                        deltaVProgradeMetersPerSec: -0.18 * initialState.speedMetersPerSecond
                    )
                ]
            } else {
                faultyBurns[0].deltaVProgradeMetersPerSec *= 0.45
            }
        }

        let faultySamples = try faultyStrategy.integrateTrajectory(
            initialState: faultyInitialState,
            durationSeconds: profile.simulationDurationSeconds,
            stepSizeSeconds: faultyStep,
            centralBodyRadiusMeters: body.equatorialRadiusMeters,
            burnNodes: faultyBurns
        )

        let nomEnd = nominalSamples.last?.altitudeMeters ?? 0.0
        let fltEnd = faultySamples.last?.altitudeMeters ?? 0.0
        let diffKm = abs(nomEnd - fltEnd) / 1_000.0
        let summary = String(
            format: "Fault '%@' shifts final orbital altitude by %.1f km relative to nominal baseline.",
            scenario.title,
            diffKm
        )

        return (nominalSamples, faultySamples, summary)
    }
}
