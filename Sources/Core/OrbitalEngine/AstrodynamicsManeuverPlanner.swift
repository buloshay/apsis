import Foundation

/// 【职责说明】：描述经典双脉冲霍曼转移轨道（提升或降低圆轨道高度）的全部速度增量、飞行时间与转移椭圆根数。
/// 【设计模式】：不可变机动规划值对象（Maneuver Plan DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与物理守恒定律自洽原则。
public struct HohmannTransferPlan: Sendable, Codable, Equatable, Hashable {
    /// 起始圆轨道半径 $r_1$（单位：$\mathrm{m}$）。
    public let initialRadiusMeters: Double
    /// 目标圆轨道半径 $r_2$（单位：$\mathrm{m}$）。
    public let targetRadiusMeters: Double
    /// 中心天体标准引力参数 $\mu$（单位：$\mathrm{m^3/s^2}$）。
    public let gravitationalParameterMu: Double
    /// 起始圆轨道速率 $v_{c1}$（单位：$\mathrm{m/s}$）。
    public let initialCircularSpeedMetersPerSec: Double
    /// 目标圆轨道速率 $v_{c2}$（单位：$\mathrm{m/s}$）。
    public let targetCircularSpeedMetersPerSec: Double
    /// 转移椭圆半长轴 $a_t = (r_1 + r_2)/2$（单位：$\mathrm{m}$）。
    public let transferSemiMajorAxisMeters: Double
    /// 转移椭圆离心率 $e_t = |r_2 - r_1| / (r_1 + r_2)$。
    public let transferEccentricity: Double
    /// 第一次有符号顺行速度增量 $\Delta v_1$（升轨为正，降轨为负，单位：$\mathrm{m/s}$）。
    public let firstBurnSignedMetersPerSec: Double
    /// 第二次有符号顺行速度增量 $\Delta v_2$（升轨为正，降轨为负，单位：$\mathrm{m/s}$）。
    public let secondBurnSignedMetersPerSec: Double
    /// 转移总预算 $\Delta v_{\mathrm{total}} = |\Delta v_1| + |\Delta v_2|$（单位：$\mathrm{m/s}$）。
    public let totalDeltaVMetersPerSec: Double
    /// 单程转移半周期飞行时间 $t_{\mathrm{tof}} = \pi \sqrt{a_t^3 / \mu}$（单位：$\mathrm{s}$）。
    public let transferTimeSeconds: Double
    /// 若在 $r_2$ 轨道存在交会目标，出发时刻目标相对追逐者的超前相位角（弧度）。
    public let requiredLeadPhaseAngleRad: Double

    /// 【业务意图】：构建霍曼转移规划结果。
    /// 【边界条件】：半径与 $\mu$ 必须严格为正。
    /// 【副作用说明】：无。
    public init(
        initialRadiusMeters: Double,
        targetRadiusMeters: Double,
        gravitationalParameterMu: Double,
        initialCircularSpeedMetersPerSec: Double,
        targetCircularSpeedMetersPerSec: Double,
        transferSemiMajorAxisMeters: Double,
        transferEccentricity: Double,
        firstBurnSignedMetersPerSec: Double,
        secondBurnSignedMetersPerSec: Double,
        totalDeltaVMetersPerSec: Double,
        transferTimeSeconds: Double,
        requiredLeadPhaseAngleRad: Double
    ) {
        self.initialRadiusMeters = initialRadiusMeters
        self.targetRadiusMeters = targetRadiusMeters
        self.gravitationalParameterMu = gravitationalParameterMu
        self.initialCircularSpeedMetersPerSec = initialCircularSpeedMetersPerSec
        self.targetCircularSpeedMetersPerSec = targetCircularSpeedMetersPerSec
        self.transferSemiMajorAxisMeters = transferSemiMajorAxisMeters
        self.transferEccentricity = transferEccentricity
        self.firstBurnSignedMetersPerSec = firstBurnSignedMetersPerSec
        self.secondBurnSignedMetersPerSec = secondBurnSignedMetersPerSec
        self.totalDeltaVMetersPerSec = totalDeltaVMetersPerSec
        self.transferTimeSeconds = transferTimeSeconds
        self.requiredLeadPhaseAngleRad = requiredLeadPhaseAngleRad
    }

    /// 目标半径与起始半径之比 $r_2 / r_1$。
    public var radiusRatio: Double {
        guard initialRadiusMeters > 1e-9 else { return 1.0 }
        return targetRadiusMeters / initialRadiusMeters
    }

    /// 【业务意图】：生成可直接注入轨道积分器的两个时间对齐 `ManeuverBurnNode` 机动节点。
    /// 【边界条件】：起始触发时间强制钳制非负。
    /// 【副作用说明】：无。
    public func burnNodes(startingAtEpochSeconds startEpoch: Double = 0.0) -> [ManeuverBurnNode] {
        let t0 = max(0.0, startEpoch)
        let isRaising = targetRadiusMeters >= initialRadiusMeters
        return [
            ManeuverBurnNode(
                label: isRaising ? "Hohmann Injection Burn" : "Hohmann Deorbit Burn",
                triggerEpochSeconds: t0,
                deltaVProgradeMetersPerSec: firstBurnSignedMetersPerSec
            ),
            ManeuverBurnNode(
                label: isRaising ? "Hohmann Circularization" : "Target Orbit Circularization",
                triggerEpochSeconds: t0 + transferTimeSeconds,
                deltaVProgradeMetersPerSec: secondBurnSignedMetersPerSec
            )
        ]
    }

    /// 【业务意图】：生成转移半椭圆对应的经典开普勒轨道根数（便于与起点/终点圆对比）。
    /// 【边界条件】：若为降轨（$r_1 > r_2$），出发点位于转移椭圆远拱点（平近点角 $\pi$）。
    /// 【副作用说明】：无。
    public func transferOrbitalElements(
        inclinationRad: Double = 0.0,
        raanRad: Double = 0.0,
        argPeriapsisRad: Double = 0.0
    ) -> OrbitalElements {
        let m0 = targetRadiusMeters >= initialRadiusMeters ? 0.0 : Double.pi
        return OrbitalElements(
            semiMajorAxisMeters: transferSemiMajorAxisMeters,
            eccentricity: transferEccentricity,
            inclinationRad: inclinationRad,
            longitudeOfAscendingNodeRad: raanRad,
            argumentOfPeriapsisRad: argPeriapsisRad,
            meanAnomalyAtEpochRad: m0,
            gravitationalParameterMu: gravitationalParameterMu
        )
    }
}

/// 【职责说明】：记录双椭圆转移在某一中间远拱点倍率下的能量对比采样点，支撑超越霍曼临界点（$11.94$）参数扫描图表。
/// 【设计模式】：参数扫描采样值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct BiEllipticBreakevenPoint: Sendable, Codable, Equatable, Hashable {
    /// 目标与初始轨道半径比 $r_2 / r_1$。
    public let targetRadiusRatio: Double
    /// 中间远拱点与初始轨道半径比 $r_b / r_1$。
    public let intermediateRadiusRatio: Double
    /// 对应霍曼转移总 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let hohmannDeltaVMetersPerSec: Double
    /// 对应双椭圆转移总 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let biEllipticDeltaVMetersPerSec: Double
    /// 相比霍曼转移的 $\Delta v$ 节省量（正值表示双椭圆更省燃料，单位：$\mathrm{m/s}$）。
    public let savingsOverHohmannMetersPerSec: Double
    /// 是否优于霍曼转移。
    public let beatsHohmann: Bool

    /// 【业务意图】：构造双椭圆与霍曼效率扫描对比采样点。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        targetRadiusRatio: Double,
        intermediateRadiusRatio: Double,
        hohmannDeltaVMetersPerSec: Double,
        biEllipticDeltaVMetersPerSec: Double,
        savingsOverHohmannMetersPerSec: Double,
        beatsHohmann: Bool
    ) {
        self.targetRadiusRatio = targetRadiusRatio
        self.intermediateRadiusRatio = intermediateRadiusRatio
        self.hohmannDeltaVMetersPerSec = hohmannDeltaVMetersPerSec
        self.biEllipticDeltaVMetersPerSec = biEllipticDeltaVMetersPerSec
        self.savingsOverHohmannMetersPerSec = savingsOverHohmannMetersPerSec
        self.beatsHohmann = beatsHohmann
    }
}

/// 【职责说明】：描述三脉冲双椭圆转移轨道及其与经典霍曼转移的精确燃料盈亏临界比较（$r_2 / r_1 > 11.94$ 优势机制）。
/// 【设计模式】：不可变机动规划值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct BiEllipticTransferPlan: Sendable, Codable, Equatable, Hashable {
    /// 当中间远拱点 $r_b \to \infty$ 时，双椭圆首次追平霍曼转移的精确临界半径比 $r_2 / r_1 \approx 11.938765475$。
    public static let asymptoticCrossoverRadiusRatio: Double = 11.938_765_475_3
    /// 无论中间远拱点 $r_b > r_2$ 取何有限值，双椭圆均严格优于霍曼转移的全局临界阈值 $r_2 / r_1 \approx 15.5817197$。
    public static let universalAdvantageRadiusRatio: Double = 15.581_719_738_8

    /// 起始圆轨道半径 $r_1$（单位：$\mathrm{m}$）。
    public let initialRadiusMeters: Double
    /// 目标圆轨道半径 $r_2$（单位：$\mathrm{m}$）。
    public let targetRadiusMeters: Double
    /// 中间远拱点转向半径 $r_b \ge \max(r_1, r_2)$（单位：$\mathrm{m}$）。
    public let intermediateApoapsisRadiusMeters: Double
    /// 中心天体引力参数 $\mu$（单位：$\mathrm{m^3/s^2}$）。
    public let gravitationalParameterMu: Double
    /// 第一次脉冲 $\Delta v_1$（于 $r_1$ 顺行射入大椭圆，单位：$\mathrm{m/s}$）。
    public let firstBurnSignedMetersPerSec: Double
    /// 第二次脉冲 $\Delta v_2$（于遥远 $r_b$ 提升近拱点至 $r_2$，单位：$\mathrm{m/s}$）。
    public let secondBurnSignedMetersPerSec: Double
    /// 第三次脉冲 $\Delta v_3$（于 $r_2$ 逆行制动圆化，单位：$\mathrm{m/s}$）。
    public let thirdBurnSignedMetersPerSec: Double
    /// 三脉冲总消耗 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let totalDeltaVMetersPerSec: Double
    /// 同等起止半径霍曼转移总消耗 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let hohmannTotalDeltaVMetersPerSec: Double
    /// 相比霍曼节省的 $\Delta v$（正值代表双椭圆更省推进剂，单位：$\mathrm{m/s}$）。
    public let deltaVSavingsVsHohmannMetersPerSec: Double
    /// 三脉冲总耗时（远高于霍曼，以时间换燃料，单位：$\mathrm{s}$）。
    public let totalTransferTimeSeconds: Double
    /// 对应霍曼转移耗时（单位：$\mathrm{s}$）。
    public let hohmannTransferTimeSeconds: Double
    /// 第一过渡椭圆耗时（$r_1 \to r_b$，单位：$\mathrm{s}$）。
    public let outboundLegTimeSeconds: Double
    /// 第二过渡椭圆耗时（$r_b \to r_2$，单位：$\mathrm{s}$）。
    public let inboundLegTimeSeconds: Double

    /// 目标与起始半径之比 $r_2 / r_1$。
    public var radiusRatioR2OverR1: Double {
        initialRadiusMeters > 1e-9 ? targetRadiusMeters / initialRadiusMeters : 1.0
    }

    /// 中间远拱点与起始半径之比 $r_b / r_1$。
    public var intermediateRatioRbOverR1: Double {
        initialRadiusMeters > 1e-9 ? intermediateApoapsisRadiusMeters / initialRadiusMeters : 1.0
    }

    /// 双椭圆方案是否总 $\Delta v$ 低于霍曼方案。
    public var beatsHohmann: Bool {
        deltaVSavingsVsHohmannMetersPerSec > 0.0
    }

    /// 【业务意图】：构建三脉冲双椭圆转移规划结果。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        initialRadiusMeters: Double,
        targetRadiusMeters: Double,
        intermediateApoapsisRadiusMeters: Double,
        gravitationalParameterMu: Double,
        firstBurnSignedMetersPerSec: Double,
        secondBurnSignedMetersPerSec: Double,
        thirdBurnSignedMetersPerSec: Double,
        totalDeltaVMetersPerSec: Double,
        hohmannTotalDeltaVMetersPerSec: Double,
        deltaVSavingsVsHohmannMetersPerSec: Double,
        totalTransferTimeSeconds: Double,
        hohmannTransferTimeSeconds: Double,
        outboundLegTimeSeconds: Double,
        inboundLegTimeSeconds: Double
    ) {
        self.initialRadiusMeters = initialRadiusMeters
        self.targetRadiusMeters = targetRadiusMeters
        self.intermediateApoapsisRadiusMeters = intermediateApoapsisRadiusMeters
        self.gravitationalParameterMu = gravitationalParameterMu
        self.firstBurnSignedMetersPerSec = firstBurnSignedMetersPerSec
        self.secondBurnSignedMetersPerSec = secondBurnSignedMetersPerSec
        self.thirdBurnSignedMetersPerSec = thirdBurnSignedMetersPerSec
        self.totalDeltaVMetersPerSec = totalDeltaVMetersPerSec
        self.hohmannTotalDeltaVMetersPerSec = hohmannTotalDeltaVMetersPerSec
        self.deltaVSavingsVsHohmannMetersPerSec = deltaVSavingsVsHohmannMetersPerSec
        self.totalTransferTimeSeconds = totalTransferTimeSeconds
        self.hohmannTransferTimeSeconds = hohmannTransferTimeSeconds
        self.outboundLegTimeSeconds = outboundLegTimeSeconds
        self.inboundLegTimeSeconds = inboundLegTimeSeconds
    }

    /// 【业务意图】：导出可按时序执行的三次机动节点数组。
    /// 【边界条件】：起始触发时间非负。
    /// 【副作用说明】：无。
    public func burnNodes(startingAtEpochSeconds startEpoch: Double = 0.0) -> [ManeuverBurnNode] {
        let t0 = max(0.0, startEpoch)
        return [
            ManeuverBurnNode(
                label: "Bi-Elliptic Apogee Raise",
                triggerEpochSeconds: t0,
                deltaVProgradeMetersPerSec: firstBurnSignedMetersPerSec
            ),
            ManeuverBurnNode(
                label: "Distant Periapsis Raise",
                triggerEpochSeconds: t0 + outboundLegTimeSeconds,
                deltaVProgradeMetersPerSec: secondBurnSignedMetersPerSec
            ),
            ManeuverBurnNode(
                label: "Retrograde Target Capture",
                triggerEpochSeconds: t0 + outboundLegTimeSeconds + inboundLegTimeSeconds,
                deltaVProgradeMetersPerSec: thirdBurnSignedMetersPerSec
            )
        ]
    }
}

/// 【职责说明】：描述同轨调相交会方案，定量证明“追赶前方目标需先逆行减速降轨以缩短周期，再顺行加速回轨”。
/// 【设计模式】：不可变调相交会规划值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PhasingRendezvousPlan: Sendable, Codable, Equatable, Hashable {
    /// 参考圆轨道半径 $r$（单位：$\mathrm{m}$）。
    public let orbitRadiusMeters: Double
    /// 目标在追逐者前方的初始相位差 $\Delta \theta$（正值表示目标领先，单位：弧度）。
    public let targetLeadAngleRad: Double
    /// 规划执行的调相轨道圈数 $k \ge 1$。
    public let phasingOrbitsCount: Int
    /// 目标圆轨道周期 $T_{\mathrm{target}}$（单位：$\mathrm{s}$）。
    public let targetPeriodSeconds: Double
    /// 追逐者调相椭圆周期 $T_{\mathrm{phase}}$（追前方目标时严格小于 $T_{\mathrm{target}}$，单位：$\mathrm{s}$）。
    public let phasingPeriodSeconds: Double
    /// 调相椭圆半长轴 $a_{\mathrm{phase}}$（单位：$\mathrm{m}$）。
    public let phasingSemiMajorAxisMeters: Double
    /// 调相椭圆离心率 $e_{\mathrm{phase}}$。
    public let phasingEccentricity: Double
    /// 调相椭圆近拱点半径（单位：$\mathrm{m}$）。
    public let phasingPeriapsisRadiusMeters: Double
    /// 调相椭圆远拱点半径（单位：$\mathrm{m}$）。
    public let phasingApoapsisRadiusMeters: Double
    /// 第一次有符号顺行速度增量 $\Delta v_1$（追赶前方目标时严格为负即逆行点火！单位：$\mathrm{m/s}$）。
    public let firstBurnSignedMetersPerSec: Double
    /// 第二次恢复同轨速度增量 $\Delta v_2 = -\Delta v_1$（单位：$\mathrm{m/s}$）。
    public let secondBurnSignedMetersPerSec: Double
    /// 调相全过程总消耗 $\Delta v = |\Delta v_1| + |\Delta v_2|$（单位：$\mathrm{m/s}$）。
    public let totalDeltaVMetersPerSec: Double
    /// 完成交会总历时 $k \cdot T_{\mathrm{phase}}$（单位：$\mathrm{s}$）。
    public let totalRendezvousTimeSeconds: Double
    /// 第一次点火是否为逆行减速点火（当目标领先在前方时恒为 `true`）。
    public let isRetrogradeFirstBurn: Bool
    /// 若调相近拱点低于中心天体表面安全极限则触发撞击警示。
    public let isSubsurfaceImpactRisk: Bool
    /// 纯英文物理解析说明，揭示为何逆行降轨反能追上前方目标。
    public let physicalMechanismExplanation: String

    /// 【业务意图】：构建调相交会方案。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        orbitRadiusMeters: Double,
        targetLeadAngleRad: Double,
        phasingOrbitsCount: Int,
        targetPeriodSeconds: Double,
        phasingPeriodSeconds: Double,
        phasingSemiMajorAxisMeters: Double,
        phasingEccentricity: Double,
        phasingPeriapsisRadiusMeters: Double,
        phasingApoapsisRadiusMeters: Double,
        firstBurnSignedMetersPerSec: Double,
        secondBurnSignedMetersPerSec: Double,
        totalDeltaVMetersPerSec: Double,
        totalRendezvousTimeSeconds: Double,
        isRetrogradeFirstBurn: Bool,
        isSubsurfaceImpactRisk: Bool,
        physicalMechanismExplanation: String
    ) {
        self.orbitRadiusMeters = orbitRadiusMeters
        self.targetLeadAngleRad = targetLeadAngleRad
        self.phasingOrbitsCount = phasingOrbitsCount
        self.targetPeriodSeconds = targetPeriodSeconds
        self.phasingPeriodSeconds = phasingPeriodSeconds
        self.phasingSemiMajorAxisMeters = phasingSemiMajorAxisMeters
        self.phasingEccentricity = phasingEccentricity
        self.phasingPeriapsisRadiusMeters = phasingPeriapsisRadiusMeters
        self.phasingApoapsisRadiusMeters = phasingApoapsisRadiusMeters
        self.firstBurnSignedMetersPerSec = firstBurnSignedMetersPerSec
        self.secondBurnSignedMetersPerSec = secondBurnSignedMetersPerSec
        self.totalDeltaVMetersPerSec = totalDeltaVMetersPerSec
        self.totalRendezvousTimeSeconds = totalRendezvousTimeSeconds
        self.isRetrogradeFirstBurn = isRetrogradeFirstBurn
        self.isSubsurfaceImpactRisk = isSubsurfaceImpactRisk
        self.physicalMechanismExplanation = physicalMechanismExplanation
    }

    /// 【业务意图】：生成调相进轨与重圆化交会双脉冲节点序列。
    /// 【边界条件】：起始触发时间非负。
    /// 【副作用说明】：无。
    public func burnNodes(startingAtEpochSeconds startEpoch: Double = 0.0) -> [ManeuverBurnNode] {
        let t0 = max(0.0, startEpoch)
        return [
            ManeuverBurnNode(
                label: isRetrogradeFirstBurn ? "Retrograde Phasing Entry" : "Prograde Phasing Entry",
                triggerEpochSeconds: t0,
                deltaVProgradeMetersPerSec: firstBurnSignedMetersPerSec
            ),
            ManeuverBurnNode(
                label: "Rendezvous Re-Circularization",
                triggerEpochSeconds: t0 + totalRendezvousTimeSeconds,
                deltaVProgradeMetersPerSec: secondBurnSignedMetersPerSec
            )
        ]
    }
}

/// 【职责说明】：标识轨道倾角机动策略分类（纯法向改变、高低轨联合分配改变或高远拱点三脉冲改变）。
/// 【设计模式】：枚举分类标识。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum PlaneChangeStrategyKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 在等速圆轨直接进行纯倾角矢量旋转。
    case pureSimplePlaneChange
    /// 先霍曼升轨再于低速目标轨完成纯倾角改变。
    case hohmannThenTargetPlaneChange
    /// 在霍曼出发近拱点与抵达远拱点联合最优分配倾角与速度矢量合成。
    case combinedSplitBurnHohmann
    /// 射向高远拱点 $r_b$ 借极低轨速完成低代价换面后再降回目标轨。
    case biEllipticApoapsisPlaneChange

    /// 面向英语学习者的策略名称。
    public var displayTitle: String {
        switch self {
        case .pureSimplePlaneChange: return "Pure Plane Change"
        case .hohmannThenTargetPlaneChange: return "Sequential Hohmann + Plane"
        case .combinedSplitBurnHohmann: return "Combined Split-Burn Hohmann"
        case .biEllipticApoapsisPlaneChange: return "3-Burn Apoapsis Plane Change"
        }
    }
}

/// 【职责说明】：定量描述纯倾角机动（$\Delta v = 2v\sin(\Delta i / 2)$）及高轨组合变面优化方案。
/// 【设计模式】：不可变变轨方案值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PlaneChangeBurnPlan: Sendable, Codable, Equatable, Hashable {
    /// 采纳的轨道面调整策略类型。
    public let strategyKind: PlaneChangeStrategyKind
    /// 要求改变的总轨道倾角 $\Delta i$（单位：弧度）。
    public let planeChangeAngleRad: Double
    /// 起始点圆轨半径 $r_1$（单位：$\mathrm{m}$）。
    public let initialRadiusMeters: Double
    /// 目标圆轨半径 $r_2$（单位：$\mathrm{m}$）。
    public let targetRadiusMeters: Double
    /// 分配在首次点火执行的部分倾角改变 $\Delta i_1$（单位：弧度）。
    public let firstBurnInclinationShareRad: Double
    /// 分配在远拱点/二次点火执行的部分倾角改变 $\Delta i_2$（单位：弧度）。
    public let secondBurnInclinationShareRad: Double
    /// 该策略消耗的总速度增量（单位：$\mathrm{m/s}$）。
    public let totalDeltaVMetersPerSec: Double
    /// 若直接在 $r_1$ 先做纯换面再霍曼转移的基准 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let naiveLowAltitudeBaselineDeltaVMetersPerSec: Double
    /// 相对低轨直接换面所节省的 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let deltaVSavingsOverNaiveMetersPerSec: Double
    /// 各机动段对应的切向与法向脉冲节点。
    public let burnNodes: [ManeuverBurnNode]

    /// 【业务意图】：构建轨道倾角变轨规划方案。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        strategyKind: PlaneChangeStrategyKind,
        planeChangeAngleRad: Double,
        initialRadiusMeters: Double,
        targetRadiusMeters: Double,
        firstBurnInclinationShareRad: Double,
        secondBurnInclinationShareRad: Double,
        totalDeltaVMetersPerSec: Double,
        naiveLowAltitudeBaselineDeltaVMetersPerSec: Double,
        deltaVSavingsOverNaiveMetersPerSec: Double,
        burnNodes: [ManeuverBurnNode]
    ) {
        self.strategyKind = strategyKind
        self.planeChangeAngleRad = planeChangeAngleRad
        self.initialRadiusMeters = initialRadiusMeters
        self.targetRadiusMeters = targetRadiusMeters
        self.firstBurnInclinationShareRad = firstBurnInclinationShareRad
        self.secondBurnInclinationShareRad = secondBurnInclinationShareRad
        self.totalDeltaVMetersPerSec = totalDeltaVMetersPerSec
        self.naiveLowAltitudeBaselineDeltaVMetersPerSec = naiveLowAltitudeBaselineDeltaVMetersPerSec
        self.deltaVSavingsOverNaiveMetersPerSec = deltaVSavingsOverNaiveMetersPerSec
        self.burnNodes = burnNodes
    }
}

/// 【职责说明】：汇总多种轨道倾角联合机动策略的横向比较结果及自动选出的最优方案。
/// 【设计模式】：策略优化对比报表值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CombinedPlaneChangeOptimization: Sendable, Codable, Equatable, Hashable {
    /// 顺序先霍曼再于 $r_2$ 换面的方案。
    public let sequentialPlan: PlaneChangeBurnPlan
    /// 联合近/远拱点倾角优化分配方案。
    public let combinedOptimalPlan: PlaneChangeBurnPlan
    /// 若经由指定高远拱点 $r_b$ 换面的三脉冲方案（仅大倾角场景可胜出）。
    public let biEllipticPlan: PlaneChangeBurnPlan?
    /// 综合 $\Delta v$ 最低的最优策略标识。
    public let recommendedStrategy: PlaneChangeStrategyKind
    /// 最小总 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let minimumDeltaVMetersPerSec: Double

    /// 【业务意图】：构造多策略倾角联合优化报告。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        sequentialPlan: PlaneChangeBurnPlan,
        combinedOptimalPlan: PlaneChangeBurnPlan,
        biEllipticPlan: PlaneChangeBurnPlan?,
        recommendedStrategy: PlaneChangeStrategyKind,
        minimumDeltaVMetersPerSec: Double
    ) {
        self.sequentialPlan = sequentialPlan
        self.combinedOptimalPlan = combinedOptimalPlan
        self.biEllipticPlan = biEllipticPlan
        self.recommendedStrategy = recommendedStrategy
        self.minimumDeltaVMetersPerSec = minimumDeltaVMetersPerSec
    }
}

/// 【职责说明】：记录奥伯特效应在给定单一半径处点火的动能增益、逃逸余速与能量放大率采样点。
/// 【设计模式】：采样曲线值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OberthAltitudeSample: Sendable, Codable, Equatable, Hashable {
    /// 点火半径 $r$（单位：$\mathrm{m}$）。
    public let radiusMeters: Double
    /// 相对于天体表面高度（单位：$\mathrm{m}$）。
    public let altitudeMeters: Double
    /// 点火前当地轨道速率 $v_0$（单位：$\mathrm{m/s}$）。
    public let initialSpeedMetersPerSec: Double
    /// 点火后获得的总比动能增益 $\Delta \varepsilon = v_0 \Delta v + \frac{1}{2}(\Delta v)^2$（单位：$\mathrm{J/kg}$）。
    public let specificKineticGainJoulesPerKg: Double
    /// 若达逃逸后的双曲线余速 $v_\infty$（未逃逸时为 `0.0`，单位：$\mathrm{m/s}$）。
    public let hyperbolicExcessSpeedMetersPerSec: Double

    /// 【业务意图】：构建单半径奥伯特效应评估采样。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        radiusMeters: Double,
        altitudeMeters: Double,
        initialSpeedMetersPerSec: Double,
        specificKineticGainJoulesPerKg: Double,
        hyperbolicExcessSpeedMetersPerSec: Double
    ) {
        self.radiusMeters = radiusMeters
        self.altitudeMeters = altitudeMeters
        self.initialSpeedMetersPerSec = initialSpeedMetersPerSec
        self.specificKineticGainJoulesPerKg = specificKineticGainJoulesPerKg
        self.hyperbolicExcessSpeedMetersPerSec = hyperbolicExcessSpeedMetersPerSec
    }
}

/// 【职责说明】：定量对比深引力井近拱点顺行点火与高轨低速区点火之间的奥伯特（Oberth）能量放大倍数及逃逸效率。
/// 【设计模式】：奥伯特物理对比分析值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OberthEffectAnalysis: Sendable, Codable, Equatable, Hashable {
    /// 施加的顺行速度增量 $\Delta v$（单位：$\mathrm{m/s}$）。
    public let burnDeltaVMetersPerSec: Double
    /// 深引力井内点火采样点（高速低轨处）。
    public let deepWellSample: OberthAltitudeSample
    /// 高轨浅引力井点火采样点（低速高轨处）。
    public let highAltitudeSample: OberthAltitudeSample
    /// 无引力场静止参考动能基准 $\frac{1}{2}(\Delta v)^2$（单位：$\mathrm{J/kg}$）。
    public let freeSpaceBaselineEnergyJoulesPerKg: Double
    /// 深引力井能量相对自由空间动能的放大倍率 $\Delta \varepsilon_{\mathrm{deep}} / (\frac{1}{2}\Delta v^2)$。
    public let magnificationOverFreeSpace: Double
    /// 深井点火相对高轨点火的动能增益比 $\Delta \varepsilon_{\mathrm{deep}} / \Delta \varepsilon_{\mathrm{high}}$。
    public let deepToHighEnergyRatio: Double
    /// 二者比能差额（奥伯特额外红利，单位：$\mathrm{J/kg}$）。
    public let oberthEnergyBonusJoulesPerKg: Double
    /// 面向学习的物理因果英文结语。
    public let insightSummary: String

    /// 【业务意图】：构建奥伯特效应定量比较报告。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        burnDeltaVMetersPerSec: Double,
        deepWellSample: OberthAltitudeSample,
        highAltitudeSample: OberthAltitudeSample,
        freeSpaceBaselineEnergyJoulesPerKg: Double,
        magnificationOverFreeSpace: Double,
        deepToHighEnergyRatio: Double,
        oberthEnergyBonusJoulesPerKg: Double,
        insightSummary: String
    ) {
        self.burnDeltaVMetersPerSec = burnDeltaVMetersPerSec
        self.deepWellSample = deepWellSample
        self.highAltitudeSample = highAltitudeSample
        self.freeSpaceBaselineEnergyJoulesPerKg = freeSpaceBaselineEnergyJoulesPerKg
        self.magnificationOverFreeSpace = magnificationOverFreeSpace
        self.deepToHighEnergyRatio = deepToHighEnergyRatio
        self.oberthEnergyBonusJoulesPerKg = oberthEnergyBonusJoulesPerKg
        self.insightSummary = insightSummary
    }
}

/// 【职责说明】：完整描述两颗太阳系行星之间的星际发射窗口（会合周期、出发相位角、双曲线逃逸余速 $v_\infty$、特征能量 $C_3$ 与泊车轨道注入速度增量）。
/// 【设计模式】：星际轨道规划值对象。
/// 【设计原则】：遵循单一职责原则(SRP)与分段圆锥曲线近似（Patched Conics）建模规范。
public struct InterplanetaryLaunchWindow: Sendable, Codable, Equatable, Hashable {
    /// 出发行星名称（英文）。
    public let departureBodyName: String
    /// 目标行星名称（英文）。
    public let arrivalBodyName: String
    /// 出发行星公转轨道半径 $r_1$（单位：$\mathrm{m}$）。
    public let departureHeliocentricRadiusMeters: Double
    /// 目标行星公转轨道半径 $r_2$（单位：$\mathrm{m}$）。
    public let arrivalHeliocentricRadiusMeters: Double
    /// 行星会合周期 $T_{\mathrm{syn}}$（发射窗口重复间隔，单位：天）。
    public let synodicPeriodDays: Double
    /// 日心霍曼转移单程飞行时间（单位：天）。
    public let transferTimeDays: Double
    /// 发射瞬间目标行星需超前出发行星的相位角（外行星为正，内行星为负，单位：度）。
    public let requiredPhaseAngleDeg: Double
    /// 出发双曲线逃逸余速 $v_{\infty, \mathrm{dep}}$（单位：$\mathrm{m/s}$）。
    public let departureHyperbolicExcessMetersPerSec: Double
    /// 抵达双曲线入轨余速 $v_{\infty, \mathrm{arr}}$（单位：$\mathrm{m/s}$）。
    public let arrivalHyperbolicExcessMetersPerSec: Double
    /// 发射特征能量 $C_3 = v_{\infty,\mathrm{dep}}^2$（标准航天单位：$\mathrm{km^2/s^2}$）。
    public let characteristicEnergyC3Km2PerSec2: Double
    /// 从出发行星低轨泊车轨道执行奥伯特逃逸注入所需脉冲 $\Delta v_{\mathrm{inj}}$（单位：$\mathrm{m/s}$）。
    public let parkingOrbitInjectionDeltaVMetersPerSec: Double
    /// 在目标行星低轨泊车捕获所需推进制动 $\Delta v_{\mathrm{cap}}$（单位：$\mathrm{m/s}$）。
    public let arrivalCaptureDeltaVMetersPerSec: Double
    /// 仅出发与抵达注入+捕获合计推进剂成本（单位：$\mathrm{m/s}$）。
    public let totalPatchedConicDeltaVMetersPerSec: Double

    /// 【业务意图】：构造星际转移发射窗口报告。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        departureBodyName: String,
        arrivalBodyName: String,
        departureHeliocentricRadiusMeters: Double,
        arrivalHeliocentricRadiusMeters: Double,
        synodicPeriodDays: Double,
        transferTimeDays: Double,
        requiredPhaseAngleDeg: Double,
        departureHyperbolicExcessMetersPerSec: Double,
        arrivalHyperbolicExcessMetersPerSec: Double,
        characteristicEnergyC3Km2PerSec2: Double,
        parkingOrbitInjectionDeltaVMetersPerSec: Double,
        arrivalCaptureDeltaVMetersPerSec: Double,
        totalPatchedConicDeltaVMetersPerSec: Double
    ) {
        self.departureBodyName = departureBodyName
        self.arrivalBodyName = arrivalBodyName
        self.departureHeliocentricRadiusMeters = departureHeliocentricRadiusMeters
        self.arrivalHeliocentricRadiusMeters = arrivalHeliocentricRadiusMeters
        self.synodicPeriodDays = synodicPeriodDays
        self.transferTimeDays = transferTimeDays
        self.requiredPhaseAngleDeg = requiredPhaseAngleDeg
        self.departureHyperbolicExcessMetersPerSec = departureHyperbolicExcessMetersPerSec
        self.arrivalHyperbolicExcessMetersPerSec = arrivalHyperbolicExcessMetersPerSec
        self.characteristicEnergyC3Km2PerSec2 = characteristicEnergyC3Km2PerSec2
        self.parkingOrbitInjectionDeltaVMetersPerSec = parkingOrbitInjectionDeltaVMetersPerSec
        self.arrivalCaptureDeltaVMetersPerSec = arrivalCaptureDeltaVMetersPerSec
        self.totalPatchedConicDeltaVMetersPerSec = totalPatchedConicDeltaVMetersPerSec
    }
}

/// 【职责说明】：区分引力弹弓飞越借力的几何侧向（尾随行星侧面顺行加速 vs 前导行星侧面逆行减速）。
/// 【设计模式】：策略方位枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum GravityAssistSide: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 从行星公转后方（尾随侧）掠过，将行星相对矢量向行星运动方向偏转以窃取日心能量加速。
    case trailingAccelerate
    /// 从行星公转前方（迎头侧）掠过，向逆行星运动方向偏转以实现无燃料日心减速（如内太阳系探测）。
    case leadingDecelerate

    /// 面向 UI 控件的纯英文飞越标签。
    public var displayTitle: String {
        switch self {
        case .trailingAccelerate: return "Trailing Side (Boost)"
        case .leadingDecelerate: return "Leading Side (Brake)"
        }
    }
}

/// 【职责说明】：描述无动力行星引力弹弓飞越过程中的偏转角 $\delta$、飞越双曲线离心率及日心系速度矢量重塑结果。
/// 【设计模式】：引力辅助分析值对象（Gravity Assist Result DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与动量守恒物理学。
public struct GravityAssistResult: Sendable, Codable, Equatable, Hashable {
    /// 飞越行星名称（英文）。
    public let flybyBodyName: String
    /// 飞越方向（加速或减速侧）。
    public let assistSide: GravityAssistSide
    /// 飞越近拱点距离行星质心半径 $r_p$（单位：$\mathrm{m}$）。
    public let flybyPeriapsisRadiusMeters: Double
    /// 近拱点相对行星表面高度（单位：$\mathrm{m}$）。
    public let flybyPeriapsisAltitudeMeters: Double
    /// 行星参考系内相对双曲线无穷远余速 $v_\infty$（进入与飞出大小严格相等，单位：$\mathrm{m/s}$）。
    public let relativeExcessSpeedMetersPerSec: Double
    /// 飞越双曲线偏心率 $e = 1 + r_p v_\infty^2 / \mu_p$。
    public let flybyHyperbolicEccentricity: Double
    /// 双曲线偏转角 $\delta = 2\arcsin(1/e)$（单位：弧度）。
    public let turningAngleRad: Double
    /// 行星瞬时日心速度矢量 $\mathbf{v}_p$（单位：$\mathrm{m/s}$）。
    public let planetHeliocentricVelocityMetersPerSec: Vector3D
    /// 飞越前航天器日心速度矢量 $\mathbf{v}_1$（单位：$\mathrm{m/s}$）。
    public let incomingHeliocentricVelocityMetersPerSec: Vector3D
    /// 飞越后航天器日心速度矢量 $\mathbf{v}_2$（单位：$\mathrm{m/s}$）。
    public let outgoingHeliocentricVelocityMetersPerSec: Vector3D
    /// 净获得的日心标量速率增量 $\|\mathbf{v}_2\| - \|\mathbf{v}_1\|$（单位：$\mathrm{m/s}$）。
    public let heliocentricSpeedGainMetersPerSec: Double
    /// 无燃料飞越获得的等效矢量速度脉冲 $\|\mathbf{v}_2 - \mathbf{v}_1\| = 2 v_\infty \sin(\delta / 2)$（单位：$\mathrm{m/s}$）。
    public let heliocentricImpulseMagnitudeMetersPerSec: Double
    /// 日心系比机械能增量（单位：$\mathrm{J/kg}$）。
    public let heliocentricSpecificEnergyGainJoulesPerKg: Double
    /// 飞越完成后是否已达到太阳逃逸速度。
    public let achievesSolarSystemEscape: Bool

    /// 偏转角（角度制，便于遥测直接阅读）。
    public var turningAngleDeg: Double {
        AngleHelper.radiansToDegrees(turningAngleRad)
    }

    /// 【业务意图】：构建行星引力弹弓分析结果。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        flybyBodyName: String,
        assistSide: GravityAssistSide,
        flybyPeriapsisRadiusMeters: Double,
        flybyPeriapsisAltitudeMeters: Double,
        relativeExcessSpeedMetersPerSec: Double,
        flybyHyperbolicEccentricity: Double,
        turningAngleRad: Double,
        planetHeliocentricVelocityMetersPerSec: Vector3D,
        incomingHeliocentricVelocityMetersPerSec: Vector3D,
        outgoingHeliocentricVelocityMetersPerSec: Vector3D,
        heliocentricSpeedGainMetersPerSec: Double,
        heliocentricImpulseMagnitudeMetersPerSec: Double,
        heliocentricSpecificEnergyGainJoulesPerKg: Double,
        achievesSolarSystemEscape: Bool
    ) {
        self.flybyBodyName = flybyBodyName
        self.assistSide = assistSide
        self.flybyPeriapsisRadiusMeters = flybyPeriapsisRadiusMeters
        self.flybyPeriapsisAltitudeMeters = flybyPeriapsisAltitudeMeters
        self.relativeExcessSpeedMetersPerSec = relativeExcessSpeedMetersPerSec
        self.flybyHyperbolicEccentricity = flybyHyperbolicEccentricity
        self.turningAngleRad = turningAngleRad
        self.planetHeliocentricVelocityMetersPerSec = planetHeliocentricVelocityMetersPerSec
        self.incomingHeliocentricVelocityMetersPerSec = incomingHeliocentricVelocityMetersPerSec
        self.outgoingHeliocentricVelocityMetersPerSec = outgoingHeliocentricVelocityMetersPerSec
        self.heliocentricSpeedGainMetersPerSec = heliocentricSpeedGainMetersPerSec
        self.heliocentricImpulseMagnitudeMetersPerSec = heliocentricImpulseMagnitudeMetersPerSec
        self.heliocentricSpecificEnergyGainJoulesPerKg = heliocentricSpecificEnergyGainJoulesPerKg
        self.achievesSolarSystemEscape = achievesSolarSystemEscape
    }
}

/// 【职责说明】：标识圆形限制性三体问题（CR3BP）的五个拉格朗日平衡点类型。
/// 【设计模式】：强类型标识枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum LagrangePointKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 位于主副天体连线之间的内共线平衡点 $L_1$（如 SOHO 太阳观测卫星所在点）。
    case l1
    /// 位于次天体外侧的共线平衡点 $L_2$（如 JWST 韦布望远镜所在点）。
    case l2
    /// 位于主天体背向次天体一侧的共线平衡点 $L_3$。
    case l3
    /// 领先次天体 $60^\circ$ 的正三角形平衡点 $L_4$（特洛伊点）。
    case l4
    /// 滞后次天体 $60^\circ$ 的正三角形平衡点 $L_5$（特洛伊点）。
    case l5

    /// 面向 UI 标注的纯英文缩写名。
    public var label: String {
        rawValue.uppercased()
    }
}

/// 【职责说明】：定义三体系统（日地、地月、日木）无量纲质量比 $\mu^*$ 与尺度特征参数。
/// 【设计模式】：物理系统规格值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LagrangeSystemSpec: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 系统唯一标识符。
    public let id: String
    /// 纯英文系统名称（如 `"Earth–Moon"`）。
    public let name: String
    /// 质量比 $\mu^* = m_2 / (m_1 + m_2) \in (0, 0.5]$。
    public let massRatioMuStar: Double
    /// 两主天体实际平均间距 $R$（单位：$\mathrm{m}$）。
    public let separationMeters: Double
    /// 主天体英文名。
    public let primaryBodyName: String
    /// 次天体英文名。
    public let secondaryBodyName: String

    /// Gascheau 三角点线性稳定质量比临界阈值 $\mu^*_{\mathrm{crit}} = \frac{1}{2}(1 - \sqrt{23/27}) \approx 0.0385208965$。
    public static let gascheauCriticalMassRatio: Double = 0.5 * (1.0 - sqrt(23.0 / 27.0))

    /// 地月 CR3BP 系统（$\mu^* \approx 0.01215$，$R = 384,400\ \mathrm{km}$）。
    public static let earthMoon = LagrangeSystemSpec(
        id: "earth_moon",
        name: "Earth–Moon CR3BP",
        massRatioMuStar: OrbitalBodyCatalog.moon.massKg
            / (OrbitalBodyCatalog.earth.massKg + OrbitalBodyCatalog.moon.massKg),
        separationMeters: 384_400_000.0,
        primaryBodyName: "Earth",
        secondaryBodyName: "Moon"
    )

    /// 日地 CR3BP 系统（$\mu^* \approx 3.0035 \times 10^{-6}$，$R = 1\ \mathrm{AU}$）。
    public static let sunEarth = LagrangeSystemSpec(
        id: "sun_earth",
        name: "Sun–Earth CR3BP",
        massRatioMuStar: (OrbitalBodyCatalog.earth.massKg + OrbitalBodyCatalog.moon.massKg)
            / (OrbitalBodyCatalog.sun.massKg + OrbitalBodyCatalog.earth.massKg + OrbitalBodyCatalog.moon.massKg),
        separationMeters: AstronomicalConstants.astronomicalUnitMeters,
        primaryBodyName: "Sun",
        secondaryBodyName: "Earth–Moon Barycenter"
    )

    /// 日木 CR3BP 系统（$\mu^* \approx 9.537 \times 10^{-4}$，$R = 5.2044\ \mathrm{AU}$）。
    public static let sunJupiter = LagrangeSystemSpec(
        id: "sun_jupiter",
        name: "Sun–Jupiter CR3BP",
        massRatioMuStar: OrbitalBodyCatalog.jupiter.massKg
            / (OrbitalBodyCatalog.sun.massKg + OrbitalBodyCatalog.jupiter.massKg),
        separationMeters: 5.2044 * AstronomicalConstants.astronomicalUnitMeters,
        primaryBodyName: "Sun",
        secondaryBodyName: "Jupiter"
    )

    /// 【业务意图】：构造 CR3BP 系统物理规格。
    /// 【边界条件】：质量比限制在 $(10^{-10}, 0.5]$，间距至少 1 km。
    /// 【副作用说明】：无。
    public init(
        id: String,
        name: String,
        massRatioMuStar: Double,
        separationMeters: Double,
        primaryBodyName: String,
        secondaryBodyName: String
    ) {
        self.id = id
        self.name = name
        self.massRatioMuStar = min(0.5, max(1e-10, massRatioMuStar))
        self.separationMeters = max(1_000.0, separationMeters)
        self.primaryBodyName = primaryBodyName
        self.secondaryBodyName = secondaryBodyName
    }
}

/// 【职责说明】：记录单个拉格朗日平衡点的无量纲旋转坐标、雅可比常数、梯度残差及线性稳定性定性。
/// 【设计模式】：平衡点求解结果值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LagrangeEquilibriumPoint: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// Identifiable 唯一标识（等于 `kind.rawValue`）。
    public var id: String { kind.rawValue }
    /// 平衡点枚举种类（L1 ~ L5）。
    public let kind: LagrangePointKind
    /// 旋转共转无量纲平面位置 $(x, y)$（质心在原点，主天体在 $-\mu^*$，次天体在 $1 - \mu^*$）。
    public let dimensionlessPosition: Vector2D
    /// 物理尺度下距离次天体的直线距离（单位：$\mathrm{m}$）。
    public let distanceFromSecondaryMeters: Double
    /// 平衡点处有效伪势 $\Omega(x, y)$。
    public let effectivePotentialOmega: Double
    /// 平衡点临界雅可比常数 $C_J = 2 \Omega$。
    public let jacobiConstantCJ: Double
    /// 数值残差 $\|\nabla \Omega\|$（要求 $< 10^{-12}$）。
    public let gradientResidual: Double
    /// 平面内线性化是否满足中心×中心（仅 $L_4/L_5$ 且 $\mu^* < \mu^*_{\mathrm{Gascheau}}$ 时为真）。
    public let isLinearlyStable: Bool
    /// 纯英文稳定性及航天器驻留特征说明。
    public let stabilityDescription: String

    /// 【业务意图】：构建拉格朗日平衡点精确解结构。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        kind: LagrangePointKind,
        dimensionlessPosition: Vector2D,
        distanceFromSecondaryMeters: Double,
        effectivePotentialOmega: Double,
        jacobiConstantCJ: Double,
        gradientResidual: Double,
        isLinearlyStable: Bool,
        stabilityDescription: String
    ) {
        self.kind = kind
        self.dimensionlessPosition = dimensionlessPosition
        self.distanceFromSecondaryMeters = distanceFromSecondaryMeters
        self.effectivePotentialOmega = effectivePotentialOmega
        self.jacobiConstantCJ = jacobiConstantCJ
        self.gradientResidual = gradientResidual
        self.isLinearlyStable = isLinearlyStable
        self.stabilityDescription = stabilityDescription
    }
}

/// 【职责说明】：承载二维 CR3BP 旋转坐标系有效势等高线采样网格及所有平衡点与零速度包络线。
/// 【设计模式】：等高线场数据值对象（Potential Contour Grid DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LagrangePotentialFieldGrid: Sendable, Codable, Equatable {
    /// 所属三体系统。
    public let system: LagrangeSystemSpec
    /// X 轴采样区间。
    public let xRange: ClosedRange<Double>
    /// Y 轴采样区间。
    public let yRange: ClosedRange<Double>
    /// 横向采样分辨率。
    public let columns: Int
    /// 纵向采样分辨率。
    public let rows: Int
    /// 按行主序平铺的有效势 $\Omega$ 值（奇点处经过软截断以防画布溢出）。
    public let potentialValues: [Double]
    /// 对应雅可比常数 $2\Omega$ 平铺表。
    public let jacobiValues: [Double]
    /// L1..L5 精确平衡点集合。
    public let equilibriumPoints: [LagrangeEquilibriumPoint]

    /// 【业务意图】：构建二维有效势能网格数据集。
    /// 【边界条件】：网格尺寸非负。
    /// 【副作用说明】：无。
    public init(
        system: LagrangeSystemSpec,
        xRange: ClosedRange<Double>,
        yRange: ClosedRange<Double>,
        columns: Int,
        rows: Int,
        potentialValues: [Double],
        jacobiValues: [Double],
        equilibriumPoints: [LagrangeEquilibriumPoint]
    ) {
        self.system = system
        self.xRange = xRange
        self.yRange = yRange
        self.columns = max(2, columns)
        self.rows = max(2, rows)
        self.potentialValues = potentialValues
        self.jacobiValues = jacobiValues
        self.equilibriumPoints = equilibriumPoints
    }

    /// 【业务意图】：读取第 `(col, row)` 网格点的旋转坐标系坐标与对应雅可比常数。
    /// 【边界条件】：索引越界时自动钳制至边界元素。
    /// 【副作用说明】：无。
    public func sample(column: Int, row: Int) -> (position: Vector2D, jacobiCJ: Double) {
        let c = min(columns - 1, max(0, column))
        let r = min(rows - 1, max(0, row))
        let x = xRange.lowerBound + (xRange.upperBound - xRange.lowerBound) * (Double(c) / Double(columns - 1))
        let y = yRange.lowerBound + (yRange.upperBound - yRange.lowerBound) * (Double(r) / Double(rows - 1))
        let idx = r * columns + c
        let cj = idx < jacobiValues.count ? jacobiValues[idx] : 0.0
        return (Vector2D(x: x, y: y), cj)
    }
}

/// 【职责说明】：描述零速度曲线（Zero-Velocity Curve / Roche Lobe）的单条多段线或线段簇，用于绘制 L1/L2 喉道开启。
/// 【设计模式】：等值线几何提取值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LagrangeContourSegment: Sendable, Codable, Equatable, Hashable {
    /// 线段起点（无量纲旋转坐标）。
    public let start: Vector2D
    /// 线段终点（无量纲旋转坐标）。
    public let end: Vector2D

    /// 【业务意图】：构造等值线线段。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(start: Vector2D, end: Vector2D) {
        self.start = start
        self.end = end
    }
}

/// 【职责说明】：提供 CR3BP 拉格朗日五平衡点高精度求解、稳定性判别及有效势能等高线与零速度曲线抽取引擎。
/// 【设计模式】：无状态天体三体动力学分析引擎。
/// 【设计原则】：遵循单一职责原则(SRP)与数值稳定性规范。
public enum LagrangePotentialAnalyzer {
    /// 【业务意图】：计算无量纲旋转坐标 `(x, y, z)` 到两主天体的距离及有效伪势 $\Omega$。
    /// 【边界条件】：对天体奇异点施以 $10^{-6}$ 软化截断，确保等高线采样不会生成 NaN。
    /// 【副作用说明】：无。
    public static func effectivePotential(
        x: Double,
        y: Double,
        z: Double = 0.0,
        massRatioMuStar muStar: Double,
        softening: Double = 0.0
    ) -> Double {
        let dx1 = x + muStar
        let dx2 = x - (1.0 - muStar)
        let r1 = max(softening, sqrt(dx1 * dx1 + y * y + z * z))
        let r2 = max(softening, sqrt(dx2 * dx2 + y * y + z * z))
        let centrifugal = 0.5 * (x * x + y * y)
        return centrifugal + (1.0 - muStar) / max(1e-12, r1) + muStar / max(1e-12, r2)
    }

    /// 【业务意图】：计算共线轴（$y=0, z=0$）上一阶与二阶导数 $\Omega_x$ 与 $\Omega_{xx}$，用于牛顿法高精度求解 $L_1, L_2, L_3$。
    /// 【边界条件】：严格避开两个奇点 $x = -\mu^*$ 与 $x = 1 - \mu^*$。
    /// 【副作用说明】：无。
    public static func collinearGradientAndHessian(
        x: Double,
        massRatioMuStar muStar: Double
    ) -> (omegaX: Double, omegaXX: Double) {
        let dx1 = x + muStar
        let dx2 = x - (1.0 - muStar)
        let r1 = abs(dx1)
        let r2 = abs(dx2)
        let s1 = dx1 >= 0.0 ? 1.0 : -1.0
        let s2 = dx2 >= 0.0 ? 1.0 : -1.0

        let omegaX = x - (1.0 - muStar) * s1 / max(1e-18, r1 * r1) - muStar * s2 / max(1e-18, r2 * r2)
        let omegaXX = 1.0 + 2.0 * (1.0 - muStar) / max(1e-18, r1 * r1 * r1) + 2.0 * muStar / max(1e-18, r2 * r2 * r2)
        return (omegaX, omegaXX)
    }

    /// 【业务意图】：使用牛顿法配合渐近 Hill 半径初猜求解三体系统全部五个拉格朗日平衡点（残差严格低于 $10^{-13}$）。
    /// 【边界条件】：支持任意有效 $0 < \mu^* \le 0.5$ 三体质量比。
    /// 【副作用说明】：无。
    public static func solveEquilibriumPoints(for system: LagrangeSystemSpec) -> [LagrangeEquilibriumPoint] {
        let muStar = system.massRatioMuStar
        let secondaryX = 1.0 - muStar
        let primaryX = -muStar
        let hillScale = cbrt(muStar / 3.0)

        func solveCollinear(initialX: Double, bounds: ClosedRange<Double>) -> Double {
            var x = min(bounds.upperBound, max(bounds.lowerBound, initialX))
            var lo = bounds.lowerBound
            var hi = bounds.upperBound
            for _ in 0..<64 {
                let (fx, dfx) = collinearGradientAndHessian(x: x, massRatioMuStar: muStar)
                if fx < 0.0 {
                    lo = max(lo, x)
                } else {
                    hi = min(hi, x)
                }
                if abs(fx) <= 1e-14 {
                    break
                }
                var nextX = abs(dfx) > 1e-14 ? (x - fx / dfx) : 0.5 * (lo + hi)
                if nextX <= lo || nextX >= hi || !nextX.isFinite {
                    nextX = 0.5 * (lo + hi)
                }
                if abs(nextX - x) <= 1e-14 {
                    x = nextX
                    break
                }
                x = nextX
            }
            return x
        }

        let xL1 = solveCollinear(
            initialX: secondaryX - hillScale,
            bounds: (primaryX + 1e-6)...(secondaryX - 1e-7)
        )
        let xL2 = solveCollinear(
            initialX: secondaryX + hillScale,
            bounds: (secondaryX + 1e-7)...2.5
        )
        let xL3 = solveCollinear(
            initialX: -1.0 - (5.0 / 12.0) * muStar,
            bounds: (-2.5)...(primaryX - 1e-6)
        )

        let triX = 0.5 - muStar
        let triY = 0.5 * sqrt(3.0)
        let triStable = muStar < LagrangeSystemSpec.gascheauCriticalMassRatio

        let candidates: [(LagrangePointKind, Vector2D, Bool, String)] = [
            (.l1, Vector2D(x: xL1, y: 0.0), false,
             "Unstable collinear saddle between primary and secondary; ideal for solar observatories via halo station-keeping."),
            (.l2, Vector2D(x: xL2, y: 0.0), false,
             "Unstable collinear saddle beyond the secondary body; shields infrared telescopes like JWST from Earth/Moon thermal glare."),
            (.l3, Vector2D(x: xL3, y: 0.0), false,
             "Unstable collinear saddle opposite the secondary body with near-1:1 orbital resonance."),
            (.l4, Vector2D(x: triX, y: triY), triStable,
             triStable
                ? "Coriolis-stabilized equilateral leading Trojan point (linearly stable because mu* < 0.03852)."
                : "Equilateral leading point rendered linearly unstable above the Gascheau critical mass ratio."),
            (.l5, Vector2D(x: triX, y: -triY), triStable,
             triStable
                ? "Coriolis-stabilized equilateral trailing Trojan point (linearly stable because mu* < 0.03852)."
                : "Equilateral trailing point rendered linearly unstable above the Gascheau critical mass ratio.")
        ]

        return candidates.map { kind, pos, isStable, desc in
            let omega = effectivePotential(x: pos.x, y: pos.y, massRatioMuStar: muStar)
            let cj = 2.0 * omega
            let residual: Double
            if kind == .l4 || kind == .l5 {
                let dx1 = pos.x + muStar
                let dx2 = pos.x - (1.0 - muStar)
                let r1 = hypot(dx1, pos.y)
                let r2 = hypot(dx2, pos.y)
                let gx = pos.x - (1.0 - muStar) * dx1 / pow(r1, 3.0) - muStar * dx2 / pow(r2, 3.0)
                let gy = pos.y - (1.0 - muStar) * pos.y / pow(r1, 3.0) - muStar * pos.y / pow(r2, 3.0)
                residual = hypot(gx, gy)
            } else {
                residual = abs(collinearGradientAndHessian(x: pos.x, massRatioMuStar: muStar).omegaX)
            }
            let distSecondary = hypot(pos.x - secondaryX, pos.y) * system.separationMeters
            return LagrangeEquilibriumPoint(
                kind: kind,
                dimensionlessPosition: pos,
                distanceFromSecondaryMeters: distSecondary,
                effectivePotentialOmega: omega,
                jacobiConstantCJ: cj,
                gradientResidual: residual,
                isLinearlyStable: isStable,
                stabilityDescription: desc
            )
        }
    }

    /// 【业务意图】：在二维旋转平面网格上采样 CR3BP 有效势 $\Omega(x, y)$ 与雅可比值 $C_J$，供绘制重力鞍点等高线云图。
    /// 【边界条件】：网格尺寸限制在 `12...160`，奇点软化截断确保渲染有限数值。
    /// 【副作用说明】：纯网格计算。
    public static func samplePotentialField(
        system: LagrangeSystemSpec,
        xRange: ClosedRange<Double> = (-1.5)...1.5,
        yRange: ClosedRange<Double> = (-1.5)...1.5,
        columns: Int = 64,
        rows: Int = 64
    ) -> LagrangePotentialFieldGrid {
        let cols = min(160, max(12, columns))
        let rws = min(160, max(12, rows))
        let muStar = system.massRatioMuStar
        var omegas: [Double] = []
        var jacobis: [Double] = []
        omegas.reserveCapacity(cols * rws)
        jacobis.reserveCapacity(cols * rws)

        let dx = (xRange.upperBound - xRange.lowerBound) / Double(cols - 1)
        let dy = (yRange.upperBound - yRange.lowerBound) / Double(rws - 1)

        for r in 0..<rws {
            let y = yRange.lowerBound + Double(r) * dy
            for c in 0..<cols {
                let x = xRange.lowerBound + Double(c) * dx
                let omega = min(12.0, effectivePotential(x: x, y: y, massRatioMuStar: muStar, softening: 0.035))
                omegas.append(omega)
                jacobis.append(2.0 * omega)
            }
        }

        return LagrangePotentialFieldGrid(
            system: system,
            xRange: xRange,
            yRange: yRange,
            columns: cols,
            rows: rws,
            potentialValues: omegas,
            jacobiValues: jacobis,
            equilibriumPoints: solveEquilibriumPoints(for: system)
        )
    }

    /// 【业务意图】：使用 Marching Squares 算法从有效势网格提取指定雅可比常数 $C_J$ 对应的零速度线（禁止区边界）等值线段集。
    /// 【边界条件】：利用线性插值保证等高线拐角平滑准确。
    /// 【副作用说明】：纯几何抽线。
    public static func extractZeroVelocityContours(
        grid: LagrangePotentialFieldGrid,
        jacobiLevelCJ targetCJ: Double
    ) -> [LagrangeContourSegment] {
        var segments: [LagrangeContourSegment] = []
        let cols = grid.columns
        let rows = grid.rows
        guard cols >= 2, rows >= 2 else { return [] }

        func interpolateEdge(
            pA: Vector2D, vA: Double,
            pB: Vector2D, vB: Double
        ) -> Vector2D {
            let diff = vB - vA
            guard abs(diff) > 1e-12 else { return pA.lerp(to: pB, t: 0.5) }
            let t = min(1.0, max(0.0, (targetCJ - vA) / diff))
            return pA.lerp(to: pB, t: t)
        }

        for r in 0..<(rows - 1) {
            for c in 0..<(cols - 1) {
                let s00 = grid.sample(column: c, row: r)
                let s10 = grid.sample(column: c + 1, row: r)
                let s11 = grid.sample(column: c + 1, row: r + 1)
                let s01 = grid.sample(column: c, row: r + 1)

                let mask =
                    (s00.jacobiCJ >= targetCJ ? 1 : 0)
                    | (s10.jacobiCJ >= targetCJ ? 2 : 0)
                    | (s11.jacobiCJ >= targetCJ ? 4 : 0)
                    | (s01.jacobiCJ >= targetCJ ? 8 : 0)

                if mask == 0 || mask == 15 { continue }

                var crossings: [Vector2D] = []
                if ((mask & 1) != 0) != ((mask & 2) != 0) {
                    crossings.append(interpolateEdge(pA: s00.position, vA: s00.jacobiCJ, pB: s10.position, vB: s10.jacobiCJ))
                }
                if ((mask & 2) != 0) != ((mask & 4) != 0) {
                    crossings.append(interpolateEdge(pA: s10.position, vA: s10.jacobiCJ, pB: s11.position, vB: s11.jacobiCJ))
                }
                if ((mask & 4) != 0) != ((mask & 8) != 0) {
                    crossings.append(interpolateEdge(pA: s11.position, vA: s11.jacobiCJ, pB: s01.position, vB: s01.jacobiCJ))
                }
                if ((mask & 8) != 0) != ((mask & 1) != 0) {
                    crossings.append(interpolateEdge(pA: s01.position, vA: s01.jacobiCJ, pB: s00.position, vB: s00.jacobiCJ))
                }

                if crossings.count >= 2 {
                    segments.append(LagrangeContourSegment(start: crossings[0], end: crossings[1]))
                    if crossings.count == 4 {
                        segments.append(LagrangeContourSegment(start: crossings[2], end: crossings[3]))
                    }
                }
            }
        }
        return segments
    }
}

/// 【职责说明】：聚合轨道力学机动规划、霍曼/双椭圆对比、逆行调相、联合倾角优化、奥伯特效应、星际窗口与引力弹弓求解算法。
/// 【设计模式】：无状态领域算法门面（Stateless Maneuver Algorithms）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值精确度约束。
public enum AstrodynamicsManeuverPlanner {
    // MARK: - Hohmann & Bi-Elliptic Transfers

    /// 【业务意图】：计算任意两共面圆轨道（支持升轨与降轨）间的经典双脉冲霍曼转移。
    /// 【边界条件】：若轨道半径或引力参数非正，抛出 `ApsisError.degenerateOrbit`。
    /// 【副作用说明】：无。
    public static func planHohmannTransfer(
        initialRadiusMeters r1: Double,
        targetRadiusMeters r2: Double,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> HohmannTransferPlan {
        guard r1 > 1e-9, r2 > 1e-9, mu > 0.0, r1.isFinite, r2.isFinite else {
            throw ApsisError.degenerateOrbit(reason: "Hohmann transfer requires positive finite radii and mu")
        }

        let vc1 = sqrt(mu / r1)
        let vc2 = sqrt(mu / r2)
        let at = 0.5 * (r1 + r2)
        let et = abs(r2 - r1) / (r1 + r2)
        let vt1 = sqrt(mu * (2.0 / r1 - 1.0 / at))
        let vt2 = sqrt(mu * (2.0 / r2 - 1.0 / at))

        let dv1 = vt1 - vc1
        let dv2 = vc2 - vt2
        let tof = Double.pi * sqrt(pow(at, 3.0) / mu)

        let n2 = sqrt(mu / pow(r2, 3.0))
        let leadPhase = AngleHelper.wrapMinusPiToPi(Double.pi - n2 * tof)

        return HohmannTransferPlan(
            initialRadiusMeters: r1,
            targetRadiusMeters: r2,
            gravitationalParameterMu: mu,
            initialCircularSpeedMetersPerSec: vc1,
            targetCircularSpeedMetersPerSec: vc2,
            transferSemiMajorAxisMeters: at,
            transferEccentricity: et,
            firstBurnSignedMetersPerSec: dv1,
            secondBurnSignedMetersPerSec: dv2,
            totalDeltaVMetersPerSec: abs(dv1) + abs(dv2),
            transferTimeSeconds: tof,
            requiredLeadPhaseAngleRad: leadPhase
        )
    }

    /// 【业务意图】：计算三脉冲双椭圆转移并直接与同等半径下的霍曼转移对比，定量验证 $r_2 / r_1 > 11.94$ 燃料盈亏反转定律。
    /// 【边界条件】：要求中间远拱点 $r_b \ge \max(r_1, r_2)$；半径非法时抛出 `ApsisError.degenerateOrbit`。
    /// 【副作用说明】：无。
    public static func planBiEllipticTransfer(
        initialRadiusMeters r1: Double,
        targetRadiusMeters r2: Double,
        intermediateApoapsisRadiusMeters rb: Double,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> BiEllipticTransferPlan {
        guard r1 > 1e-9, r2 > 1e-9, rb >= max(r1, r2), mu > 0.0 else {
            throw ApsisError.degenerateOrbit(
                reason: "Bi-elliptic transfer requires positive radii with intermediate apoapsis rb >= max(r1, r2)"
            )
        }

        let hohmann = try planHohmannTransfer(
            initialRadiusMeters: r1,
            targetRadiusMeters: r2,
            gravitationalParameterMu: mu
        )

        let vc1 = sqrt(mu / r1)
        let vc2 = sqrt(mu / r2)
        let a1 = 0.5 * (r1 + rb)
        let a2 = 0.5 * (r2 + rb)

        let v1TransferP = sqrt(mu * (2.0 / r1 - 1.0 / a1))
        let v1TransferA = sqrt(mu * (2.0 / rb - 1.0 / a1))
        let v2TransferA = sqrt(mu * (2.0 / rb - 1.0 / a2))
        let v2TransferP = sqrt(mu * (2.0 / r2 - 1.0 / a2))

        let dv1 = v1TransferP - vc1
        let dv2 = v2TransferA - v1TransferA
        let dv3 = vc2 - v2TransferP // 当 rb > r2 时 v2TransferP > vc2，故 dv3 < 0（逆行制动）

        let totalDv = abs(dv1) + abs(dv2) + abs(dv3)
        let leg1Tof = Double.pi * sqrt(pow(a1, 3.0) / mu)
        let leg2Tof = Double.pi * sqrt(pow(a2, 3.0) / mu)

        return BiEllipticTransferPlan(
            initialRadiusMeters: r1,
            targetRadiusMeters: r2,
            intermediateApoapsisRadiusMeters: rb,
            gravitationalParameterMu: mu,
            firstBurnSignedMetersPerSec: dv1,
            secondBurnSignedMetersPerSec: dv2,
            thirdBurnSignedMetersPerSec: dv3,
            totalDeltaVMetersPerSec: totalDv,
            hohmannTotalDeltaVMetersPerSec: hohmann.totalDeltaVMetersPerSec,
            deltaVSavingsVsHohmannMetersPerSec: hohmann.totalDeltaVMetersPerSec - totalDv,
            totalTransferTimeSeconds: leg1Tof + leg2Tof,
            hohmannTransferTimeSeconds: hohmann.transferTimeSeconds,
            outboundLegTimeSeconds: leg1Tof,
            inboundLegTimeSeconds: leg2Tof
        )
    }

    /// 【业务意图】：计算在目标半径比 $r_2 / r_1 \in (11.9388, 15.5817)$ 区间内使双椭圆恰好胜过霍曼转移的最小中间远拱点比值 $(r_b / r_1)_{\mathrm{crit}}$。
    /// 【边界条件】：若 $r_2 / r_1$ 非有限值（如 `NaN` 或 `.infinity`）或 $\le 11.9388$（无论 $r_b$ 多大双椭圆都无法胜出）返回 `nil`；若有限且 $\ge 15.5817$ 返回 $r_2 / r_1$（即只要 $r_b > r_2$ 立刻胜出）。
    /// 【副作用说明】：无。
    public static func criticalIntermediateRatioToBeatHohmann(radiusRatioR2OverR1 r2Ratio: Double) -> Double? {
        guard r2Ratio.isFinite, r2Ratio > BiEllipticTransferPlan.asymptoticCrossoverRadiusRatio else {
            return nil
        }
        if r2Ratio >= BiEllipticTransferPlan.universalAdvantageRadiusRatio {
            return r2Ratio
        }

        // 在无量纲 (r1 = 1, mu = 1) 系统中直接用非抛出活力公式计算 savings(rb/r1) = Δv_H - Δv_BE
        func savings(rbRatio: Double) -> Double {
            guard r2Ratio.isFinite, r2Ratio > 1.0, rbRatio.isFinite, rbRatio >= r2Ratio else {
                return -1.0
            }
            let vc1 = 1.0
            let vc2 = 1.0 / sqrt(r2Ratio)
            let vt1 = sqrt(2.0 * r2Ratio / (1.0 + r2Ratio))
            let vt2 = sqrt(2.0 / (r2Ratio * (1.0 + r2Ratio)))
            let hohmannDv = abs(vt1 - vc1) + abs(vc2 - vt2)

            let v1p = sqrt(2.0 * rbRatio / (1.0 + rbRatio))
            let v1a = sqrt(2.0 / (rbRatio * (1.0 + rbRatio)))
            let v2a = sqrt(2.0 * r2Ratio / (rbRatio * (r2Ratio + rbRatio)))
            let v2p = sqrt(2.0 * rbRatio / (r2Ratio * (r2Ratio + rbRatio)))
            let biEllipticDv = abs(v1p - vc1) + abs(v2a - v1a) + abs(vc2 - v2p)
            return hohmannDv - biEllipticDv
        }

        var lo = r2Ratio
        var hi = max(r2Ratio * 2.0, 200.0)
        while savings(rbRatio: hi) <= 0.0 && hi < 1e7 {
            hi *= 2.0
        }
        guard savings(rbRatio: hi) > 0.0 else { return nil }

        for _ in 0..<64 {
            let mid = 0.5 * (lo + hi)
            if savings(rbRatio: mid) > 0.0 {
                hi = mid
            } else {
                lo = mid
            }
        }
        return hi
    }

    /// 【业务意图】：生成双椭圆相对霍曼效率扫描曲线（随 $r_2/r_1$ 或 $r_b/r_1$ 变化），用于教学交互图展示。
    /// 【边界条件】：非法半径参数透传异常。
    /// 【副作用说明】：无。
    public static func sweepBiEllipticVsHohmann(
        initialRadiusMeters r1: Double,
        targetRadiusRatios: [Double],
        intermediateMultiplierOverTarget: Double = 2.0,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> [BiEllipticBreakevenPoint] {
        var results: [BiEllipticBreakevenPoint] = []
        results.reserveCapacity(targetRadiusRatios.count)
        let mult = max(1.0, intermediateMultiplierOverTarget)
        for ratio in targetRadiusRatios where ratio > 1.0 {
            let r2 = r1 * ratio
            let rb = r2 * mult
            let plan = try planBiEllipticTransfer(
                initialRadiusMeters: r1,
                targetRadiusMeters: r2,
                intermediateApoapsisRadiusMeters: rb,
                gravitationalParameterMu: mu
            )
            results.append(
                BiEllipticBreakevenPoint(
                    targetRadiusRatio: ratio,
                    intermediateRadiusRatio: rb / r1,
                    hohmannDeltaVMetersPerSec: plan.hohmannTotalDeltaVMetersPerSec,
                    biEllipticDeltaVMetersPerSec: plan.totalDeltaVMetersPerSec,
                    savingsOverHohmannMetersPerSec: plan.deltaVSavingsVsHohmannMetersPerSec,
                    beatsHohmann: plan.beatsHohmann
                )
            )
        }
        return results
    }

    // MARK: - Phasing Rendezvous

    /// 【业务意图】：规划同轨交会调相轨道，定量演示追赶前方目标需先施加**逆行减速脉冲**进入更短周期低轨，等待相位追平后再顺行回轨。
    /// 【边界条件】：相位角自动卷绕至 $(-\pi, \pi]$；若所需调相周期导致半长轴过小撞击天体表面或无法闭合则自动标注风险或抛出退化错误。
    /// 【副作用说明】：无。
    public static func planPhasingRendezvous(
        orbitRadiusMeters r: Double,
        targetLeadAngleRad rawLeadAngleRad: Double,
        phasingOrbitsCount kPhasing: Int = 1,
        centralBodyRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> PhasingRendezvousPlan {
        guard r > 1e-9, mu > 0.0 else {
            throw ApsisError.degenerateOrbit(reason: "Phasing orbit radius and mu must be positive")
        }

        let k = max(1, kPhasing)
        let leadAngle = AngleHelper.wrapMinusPiToPi(rawLeadAngleRad)
        let tTarget = AngleHelper.twoPi * sqrt(pow(r, 3.0) / mu)
        let vCircular = sqrt(mu / r)

        if abs(leadAngle) < 1e-9 {
            return PhasingRendezvousPlan(
                orbitRadiusMeters: r,
                targetLeadAngleRad: 0.0,
                phasingOrbitsCount: k,
                targetPeriodSeconds: tTarget,
                phasingPeriodSeconds: tTarget,
                phasingSemiMajorAxisMeters: r,
                phasingEccentricity: 0.0,
                phasingPeriapsisRadiusMeters: r,
                phasingApoapsisRadiusMeters: r,
                firstBurnSignedMetersPerSec: 0.0,
                secondBurnSignedMetersPerSec: 0.0,
                totalDeltaVMetersPerSec: 0.0,
                totalRendezvousTimeSeconds: tTarget,
                isRetrogradeFirstBurn: false,
                isSubsurfaceImpactRisk: false,
                physicalMechanismExplanation: "Chaser and target already share zero phase offset; no phasing burn is required."
            )
        }

        // 若目标超前追逐者 leadAngle > 0，目标还需跑 (2π - leadAngle)/2π 圈还是追逐者在 k 圈少花 leadAngle/2π 圈的时间：
        // 在 k 圈后交会点重合 => k * T_phase = (k - leadAngle / 2π) * T_target => T_phase = T_target * (1 - leadAngle / (2π * k))
        let periodFactor = 1.0 - leadAngle / (AngleHelper.twoPi * Double(k))
        guard periodFactor > 0.05 else {
            throw ApsisError.degenerateOrbit(
                reason: "Requested phasing lead angle is too large for \(k) orbit(s); increase phasingOrbitsCount"
            )
        }

        let tPhase = tTarget * periodFactor
        let aPhase = cbrt(mu * pow(tPhase / AngleHelper.twoPi, 2.0))
        let vEntry = sqrt(max(0.0, mu * (2.0 / r - 1.0 / aPhase)))
        let dv1 = vEntry - vCircular
        let dv2 = -dv1

        let otherApsis = max(1.0, 2.0 * aPhase - r)
        let rp = min(r, otherApsis)
        let ra = max(r, otherApsis)
        let ePhase = (ra - rp) / (ra + rp)
        let impactRisk = rp < centralBodyRadiusMeters + 100_000.0
        let isRetrograde = dv1 < 0.0

        let explanation: String
        if isRetrograde {
            explanation = String(
                format: "To catch a target %.1f° ahead, firing retrograde by %.1f m/s lowers semi-major axis and shrinks orbital period by %.1f s per lap so the chaser laps inside and catches up.",
                AngleHelper.radiansToDegrees(leadAngle),
                abs(dv1),
                tTarget - tPhase
            )
        } else {
            explanation = String(
                format: "Because the target trails %.1f° behind, firing prograde by %.1f m/s climbs to a wider, slower phasing ellipse (%.1f s longer per lap) so the target catches up.",
                abs(AngleHelper.radiansToDegrees(leadAngle)),
                dv1,
                tPhase - tTarget
            )
        }

        return PhasingRendezvousPlan(
            orbitRadiusMeters: r,
            targetLeadAngleRad: leadAngle,
            phasingOrbitsCount: k,
            targetPeriodSeconds: tTarget,
            phasingPeriodSeconds: tPhase,
            phasingSemiMajorAxisMeters: aPhase,
            phasingEccentricity: ePhase,
            phasingPeriapsisRadiusMeters: rp,
            phasingApoapsisRadiusMeters: ra,
            firstBurnSignedMetersPerSec: dv1,
            secondBurnSignedMetersPerSec: dv2,
            totalDeltaVMetersPerSec: abs(dv1) + abs(dv2),
            totalRendezvousTimeSeconds: Double(k) * tPhase,
            isRetrogradeFirstBurn: isRetrograde,
            isSubsurfaceImpactRisk: impactRisk,
            physicalMechanismExplanation: explanation
        )
    }

    // MARK: - Plane Change & Combined Optimization

    /// 【业务意图】：计算定速圆轨道上的纯法向-切向合矢量倾角改变速度增量 $\Delta v = 2 v \sin(\Delta i / 2)$。
    /// 【边界条件】：倾角变化取绝对值并钳制到 $[0, \pi]$。
    /// 【副作用说明】：无。
    public static func purePlaneChangeDeltaV(
        orbitalSpeedMetersPerSec speed: Double,
        inclinationChangeRad deltaI: Double
    ) -> Double {
        let clampedAngle = min(Double.pi, abs(deltaI))
        return 2.0 * max(0.0, speed) * sin(0.5 * clampedAngle)
    }

    /// 【业务意图】：利用黄金分割 1D 最优化在霍曼近拱点与远拱点联合矢量合成最省油倾角分配，并与顺序转移及高远拱点三脉冲对比。
    /// 【边界条件】：半径与 $\mu$ 必须严格为正；当倾角 $\Delta i \approx 0$ 时自动退化为标准霍曼转移；近拱点（升交点 $\nu = 0$）施加负法向 $-\hat{\mathbf{n}}$ 脉冲，远拱点（降交点 $\nu = \pi$）施加正法向 $+\hat{\mathbf{n}}$ 脉冲以共同减小倾角。
    /// 【副作用说明】：无。
    public static func optimizeCombinedTransferAndPlaneChange(
        initialRadiusMeters r1: Double,
        targetRadiusMeters r2: Double,
        inclinationChangeRad rawDeltaI: Double,
        biEllipticApoapsisMultiplier: Double? = 3.5,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> CombinedPlaneChangeOptimization {
        let deltaI = min(Double.pi, abs(rawDeltaI))
        let hohmann = try planHohmannTransfer(
            initialRadiusMeters: r1,
            targetRadiusMeters: r2,
            gravitationalParameterMu: mu
        )

        let vc1 = hohmann.initialCircularSpeedMetersPerSec
        let vc2 = hohmann.targetCircularSpeedMetersPerSec
        let at = hohmann.transferSemiMajorAxisMeters
        let vt1 = sqrt(mu * (2.0 / r1 - 1.0 / at))
        let vt2 = sqrt(mu * (2.0 / r2 - 1.0 / at))

        // 基准：先在低轨 r1 改倾角再升轨（通常代价极其高昂）
        let naiveBaseline = purePlaneChangeDeltaV(orbitalSpeedMetersPerSec: vc1, inclinationChangeRad: deltaI)
            + hohmann.totalDeltaVMetersPerSec

        // 策略 A：先霍曼再在速度较低的高轨 r2 纯换面
        let seqDv2 = sqrt(vt2 * vt2 + vc2 * vc2 - 2.0 * vt2 * vc2 * cos(deltaI))
        let sequentialTotal = abs(hohmann.firstBurnSignedMetersPerSec) + seqDv2
        let seqNodes = [
            ManeuverBurnNode(
                label: "Coplanar Transfer Injection",
                triggerEpochSeconds: 0.0,
                deltaVProgradeMetersPerSec: hohmann.firstBurnSignedMetersPerSec
            ),
            ManeuverBurnNode(
                label: "Combined Apogee Circularize + Plane",
                triggerEpochSeconds: hohmann.transferTimeSeconds,
                deltaVProgradeMetersPerSec: vc2 * cos(deltaI) - vt2,
                deltaVNormalMetersPerSec: vc2 * sin(deltaI)
            )
        ]
        let sequentialPlan = PlaneChangeBurnPlan(
            strategyKind: .hohmannThenTargetPlaneChange,
            planeChangeAngleRad: deltaI,
            initialRadiusMeters: r1,
            targetRadiusMeters: r2,
            firstBurnInclinationShareRad: 0.0,
            secondBurnInclinationShareRad: deltaI,
            totalDeltaVMetersPerSec: sequentialTotal,
            naiveLowAltitudeBaselineDeltaVMetersPerSec: naiveBaseline,
            deltaVSavingsOverNaiveMetersPerSec: naiveBaseline - sequentialTotal,
            burnNodes: seqNodes
        )

        // 策略 B：黄金分割求解使 dv1(theta) + dv2(deltaI - theta) 最小的联合分配比例
        func combinedCost(theta1: Double) -> Double {
            let theta2 = deltaI - theta1
            let dv1 = sqrt(vc1 * vc1 + vt1 * vt1 - 2.0 * vc1 * vt1 * cos(theta1))
            let dv2 = sqrt(vt2 * vt2 + vc2 * vc2 - 2.0 * vt2 * vc2 * cos(theta2))
            return dv1 + dv2
        }

        let phi = 0.5 * (sqrt(5.0) - 1.0)
        var a = 0.0
        var b = deltaI
        var c = b - phi * (b - a)
        var d = a + phi * (b - a)
        var fc = combinedCost(theta1: c)
        var fd = combinedCost(theta1: d)
        for _ in 0..<64 {
            if abs(b - a) < 1e-11 { break }
            if fc < fd {
                b = d
                d = c
                fd = fc
                c = b - phi * (b - a)
                fc = combinedCost(theta1: c)
            } else {
                a = c
                c = d
                fc = fd
                d = a + phi * (b - a)
                fd = combinedCost(theta1: d)
            }
        }
        let bestTheta1 = 0.5 * (a + b)
        let bestTheta2 = deltaI - bestTheta1
        let optCost = combinedCost(theta1: bestTheta1)
        let optNodes = [
            // 近拱点位于升交点（速度指向北半球），需施加反法向 -nHat 脉冲将速度矢量拉向赤道面以减小倾角
            ManeuverBurnNode(
                label: "Perigee Combined Split Burn",
                triggerEpochSeconds: 0.0,
                deltaVProgradeMetersPerSec: vt1 * cos(bestTheta1) - vc1,
                deltaVNormalMetersPerSec: -vt1 * sin(bestTheta1)
            ),
            // 远拱点位于降交点（速度指向南半球），需施加正法向 +nHat 脉冲将速度矢量拉向赤道面完成剩余换面
            ManeuverBurnNode(
                label: "Apogee Combined Split Burn",
                triggerEpochSeconds: hohmann.transferTimeSeconds,
                deltaVProgradeMetersPerSec: vc2 * cos(bestTheta2) - vt2,
                deltaVNormalMetersPerSec: vc2 * sin(bestTheta2)
            )
        ]
        let combinedPlan = PlaneChangeBurnPlan(
            strategyKind: .combinedSplitBurnHohmann,
            planeChangeAngleRad: deltaI,
            initialRadiusMeters: r1,
            targetRadiusMeters: r2,
            firstBurnInclinationShareRad: bestTheta1,
            secondBurnInclinationShareRad: bestTheta2,
            totalDeltaVMetersPerSec: optCost,
            naiveLowAltitudeBaselineDeltaVMetersPerSec: naiveBaseline,
            deltaVSavingsOverNaiveMetersPerSec: naiveBaseline - optCost,
            burnNodes: optNodes
        )

        // 策略 C：可选三脉冲高远拱点借极低轨速换面
        var biPlan: PlaneChangeBurnPlan?
        if let mult = biEllipticApoapsisMultiplier, mult > 1.0 {
            let rb = max(r1, r2) * mult
            let a1 = 0.5 * (r1 + rb)
            let a2 = 0.5 * (r2 + rb)
            let v1p = sqrt(mu * (2.0 / r1 - 1.0 / a1))
            let v1a = sqrt(mu * (2.0 / rb - 1.0 / a1))
            let v2a = sqrt(mu * (2.0 / rb - 1.0 / a2))
            let v2p = sqrt(mu * (2.0 / r2 - 1.0 / a2))

            let dv1 = v1p - vc1
            let dv2 = sqrt(v1a * v1a + v2a * v2a - 2.0 * v1a * v2a * cos(deltaI))
            let dv3 = vc2 - v2p
            let biTotal = abs(dv1) + dv2 + abs(dv3)
            let leg1 = Double.pi * sqrt(pow(a1, 3.0) / mu)
            let leg2 = Double.pi * sqrt(pow(a2, 3.0) / mu)

            biPlan = PlaneChangeBurnPlan(
                strategyKind: .biEllipticApoapsisPlaneChange,
                planeChangeAngleRad: deltaI,
                initialRadiusMeters: r1,
                targetRadiusMeters: r2,
                firstBurnInclinationShareRad: 0.0,
                secondBurnInclinationShareRad: deltaI,
                totalDeltaVMetersPerSec: biTotal,
                naiveLowAltitudeBaselineDeltaVMetersPerSec: naiveBaseline,
                deltaVSavingsOverNaiveMetersPerSec: naiveBaseline - biTotal,
                burnNodes: [
                    ManeuverBurnNode(label: "Super-Synchronous Kick", triggerEpochSeconds: 0.0, deltaVProgradeMetersPerSec: dv1),
                    ManeuverBurnNode(
                        label: "Slow-Apogee Plane Flip",
                        triggerEpochSeconds: leg1,
                        deltaVProgradeMetersPerSec: v2a * cos(deltaI) - v1a,
                        deltaVNormalMetersPerSec: v2a * sin(deltaI)
                    ),
                    ManeuverBurnNode(label: "Target Retrograde Capture", triggerEpochSeconds: leg1 + leg2, deltaVProgradeMetersPerSec: dv3)
                ]
            )
        }

        var bestKind = combinedPlan.strategyKind
        var bestCost = combinedPlan.totalDeltaVMetersPerSec
        if sequentialPlan.totalDeltaVMetersPerSec < bestCost {
            bestKind = sequentialPlan.strategyKind
            bestCost = sequentialPlan.totalDeltaVMetersPerSec
        }
        if let biPlan, biPlan.totalDeltaVMetersPerSec < bestCost {
            bestKind = biPlan.strategyKind
            bestCost = biPlan.totalDeltaVMetersPerSec
        }

        return CombinedPlaneChangeOptimization(
            sequentialPlan: sequentialPlan,
            combinedOptimalPlan: combinedPlan,
            biEllipticPlan: biPlan,
            recommendedStrategy: bestKind,
            minimumDeltaVMetersPerSec: bestCost
        )
    }

    // MARK: - Oberth Effect

    /// 【业务意图】：量化比较同一发动机脉冲 $\Delta v$ 在深引力井高速区（低轨/双曲线近拱点）与高轨低速区点火所获动能与逃逸余速巨大差异。
    /// 【边界条件】：半径与 $\mu$ 必须严格为正，且 `deepWellRadiusMeters <= highAltitudeRadiusMeters`。
    /// 【副作用说明】：无。
    public static func analyzeOberthEffect(
        deepWellRadiusMeters rLow: Double,
        highAltitudeRadiusMeters rHigh: Double,
        burnDeltaVMetersPerSec deltaV: Double,
        initialPeriapsisSpeedOverride: Double? = nil,
        centralBodyRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> OberthEffectAnalysis {
        guard rLow > 1e-9, rHigh >= rLow, mu > 0.0, deltaV >= 0.0 else {
            throw ApsisError.degenerateOrbit(reason: "Oberth analysis requires 0 < rLow <= rHigh and deltaV >= 0")
        }

        func evaluateAt(radius: Double, speedOverride: Double?) -> OberthAltitudeSample {
            let v0 = speedOverride ?? sqrt(mu / radius)
            let vEsc = sqrt(2.0 * mu / radius)
            let vAfter = v0 + deltaV
            let dE = v0 * deltaV + 0.5 * deltaV * deltaV
            let vInf = vAfter > vEsc ? sqrt(vAfter * vAfter - vEsc * vEsc) : 0.0
            return OberthAltitudeSample(
                radiusMeters: radius,
                altitudeMeters: radius - centralBodyRadiusMeters,
                initialSpeedMetersPerSec: v0,
                specificKineticGainJoulesPerKg: dE,
                hyperbolicExcessSpeedMetersPerSec: vInf
            )
        }

        let deep = evaluateAt(radius: rLow, speedOverride: initialPeriapsisSpeedOverride)
        let high = evaluateAt(radius: rHigh, speedOverride: nil)
        let freeSpace = max(1e-9, 0.5 * deltaV * deltaV)
        let magOverFree = deep.specificKineticGainJoulesPerKg / freeSpace
        let deepToHigh = deep.specificKineticGainJoulesPerKg / max(1e-9, high.specificKineticGainJoulesPerKg)
        let bonus = deep.specificKineticGainJoulesPerKg - high.specificKineticGainJoulesPerKg

        let summary = String(
            format: "Firing %.0f m/s at %.0f km altitude (v=%.2f km/s) yields %.2fx more kinetic energy than firing at %.0f km, amplifying thrust work via dE = v * dv.",
            deltaV,
            deep.altitudeMeters / 1_000.0,
            deep.initialSpeedMetersPerSec / 1_000.0,
            deepToHigh,
            high.altitudeMeters / 1_000.0
        )

        return OberthEffectAnalysis(
            burnDeltaVMetersPerSec: deltaV,
            deepWellSample: deep,
            highAltitudeSample: high,
            freeSpaceBaselineEnergyJoulesPerKg: freeSpace,
            magnificationOverFreeSpace: magOverFree,
            deepToHighEnergyRatio: deepToHigh,
            oberthEnergyBonusJoulesPerKg: bonus,
            insightSummary: summary
        )
    }

    /// 【业务意图】：沿海拔梯度批量采样奥伯特动能放大曲线，供可视化曲线图渲染。
    /// 【边界条件】：半径递增且步数至少为 2。
    /// 【副作用说明】：无。
    public static func sampleOberthCurve(
        minRadiusMeters: Double,
        maxRadiusMeters: Double,
        burnDeltaVMetersPerSec deltaV: Double,
        sampleCount: Int = 24,
        centralBodyRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        gravitationalParameterMu mu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) -> [OberthAltitudeSample] {
        let count = max(2, sampleCount)
        let rMin = max(1.0, minRadiusMeters)
        let rMax = max(rMin, maxRadiusMeters)
        var samples: [OberthAltitudeSample] = []
        samples.reserveCapacity(count)

        for idx in 0..<count {
            let frac = Double(idx) / Double(count - 1)
            let r = rMin + (rMax - rMin) * frac
            let v0 = sqrt(mu / r)
            let vEsc = sqrt(2.0 * mu / r)
            let dE = v0 * deltaV + 0.5 * deltaV * deltaV
            let vAfter = v0 + deltaV
            let vInf = vAfter > vEsc ? sqrt(vAfter * vAfter - vEsc * vEsc) : 0.0
            samples.append(
                OberthAltitudeSample(
                    radiusMeters: r,
                    altitudeMeters: r - centralBodyRadiusMeters,
                    initialSpeedMetersPerSec: v0,
                    specificKineticGainJoulesPerKg: dE,
                    hyperbolicExcessSpeedMetersPerSec: vInf
                )
            )
        }
        return samples
    }

    // MARK: - Interplanetary Launch Window

    /// 【业务意图】：利用分段圆锥曲线法求解两颗行星间的日心霍曼发射窗口、会合周期、出发相位角、$C_3$ 特征能量与近地泊车奥伯特注入脉冲。
    /// 【边界条件】：要求两行星具备明确且不相等的日心轨道半长轴；泊车轨道高度必须大于行星本体半径。
    /// 【副作用说明】：无。
    public static func planInterplanetaryWindow(
        departureBody: OrbitalBody,
        arrivalBody: OrbitalBody,
        departureParkingAltitudeMeters: Double = 250_000.0,
        arrivalCapturePeriapsisAltitudeMeters: Double = 300_000.0,
        captureTargetEccentricity: Double = 0.0
    ) throws -> InterplanetaryLaunchWindow {
        let r1 = departureBody.nominalElements.semiMajorAxisMeters
        let r2 = arrivalBody.nominalElements.semiMajorAxisMeters
        let muSun = AstronomicalConstants.solarGravitationalParameterMu
        guard r1 > 1.0e8, r2 > 1.0e8, abs(r1 - r2) > 1.0e6 else {
            throw ApsisError.degenerateOrbit(
                reason: "Interplanetary transfer requires distinct heliocentric planetary orbits"
            )
        }

        let helioHohmann = try planHohmannTransfer(
            initialRadiusMeters: r1,
            targetRadiusMeters: r2,
            gravitationalParameterMu: muSun
        )

        let t1 = AngleHelper.twoPi * sqrt(pow(r1, 3.0) / muSun)
        let t2 = AngleHelper.twoPi * sqrt(pow(r2, 3.0) / muSun)
        let synodicSeconds = 1.0 / abs(1.0 / t1 - 1.0 / t2)
        let synodicDays = synodicSeconds / 86_400.0
        let tofDays = helioHohmann.transferTimeSeconds / 86_400.0

        let vInfDep = abs(helioHohmann.firstBurnSignedMetersPerSec)
        let vInfArr = abs(helioHohmann.secondBurnSignedMetersPerSec)
        let c3Km2 = (vInfDep * vInfDep) / 1_000_000.0

        // 出发行星低轨奥伯特逃逸注入
        let rParkDep = departureBody.equatorialRadiusMeters + max(50_000.0, departureParkingAltitudeMeters)
        let muDep = max(1.0, departureBody.gravitationalParameterMu)
        let vParkDep = sqrt(muDep / rParkDep)
        let vHyperbolicPeriDep = sqrt(vInfDep * vInfDep + 2.0 * muDep / rParkDep)
        let dvInjection = vHyperbolicPeriDep - vParkDep

        // 目标行星低轨捕获（支持圆轨或椭圆捕获）
        let rParkArr = arrivalBody.equatorialRadiusMeters + max(50_000.0, arrivalCapturePeriapsisAltitudeMeters)
        let muArr = max(1.0, arrivalBody.gravitationalParameterMu)
        let capEcc = min(0.95, max(0.0, captureTargetEccentricity))
        let vCapturePeri = sqrt((1.0 + capEcc) * muArr / rParkArr)
        let vHyperbolicPeriArr = sqrt(vInfArr * vInfArr + 2.0 * muArr / rParkArr)
        let dvCapture = vHyperbolicPeriArr - vCapturePeri

        return InterplanetaryLaunchWindow(
            departureBodyName: departureBody.name,
            arrivalBodyName: arrivalBody.name,
            departureHeliocentricRadiusMeters: r1,
            arrivalHeliocentricRadiusMeters: r2,
            synodicPeriodDays: synodicDays,
            transferTimeDays: tofDays,
            requiredPhaseAngleDeg: AngleHelper.radiansToDegrees(helioHohmann.requiredLeadPhaseAngleRad),
            departureHyperbolicExcessMetersPerSec: vInfDep,
            arrivalHyperbolicExcessMetersPerSec: vInfArr,
            characteristicEnergyC3Km2PerSec2: c3Km2,
            parkingOrbitInjectionDeltaVMetersPerSec: dvInjection,
            arrivalCaptureDeltaVMetersPerSec: dvCapture,
            totalPatchedConicDeltaVMetersPerSec: dvInjection + dvCapture
        )
    }

    // MARK: - Gravity Assist Slingshot

    /// 【业务意图】：计算行星无动力引力弹弓（Gravity Assist）的偏转角 $\delta = 2\arcsin(1/(1 + r_p v_\infty^2/\mu_p))$ 及日心速度增益。
    /// 【边界条件】：近拱点必须大于行星本体半径；行星与航天器入轨矢量不能零模长退化；若未显式提供 `orbitalPlaneNormal`，默认由行星日心速度与入轨相对超余速度矢量叉积确定三维交汇面法线，共线时优先回退行星名义角动量法线或正交基准轴（XY 平面退化为 `.unitZ`）。
    /// 【副作用说明】：无。
    public static func analyzeGravityAssist(
        flybyBody: OrbitalBody,
        periapsisAltitudeMeters: Double,
        planetHeliocentricVelocityMetersPerSec vPlanet: Vector3D,
        incomingHeliocentricVelocityMetersPerSec vIn: Vector3D,
        assistSide: GravityAssistSide = .trailingAccelerate,
        orbitalPlaneNormal: Vector3D? = nil
    ) throws -> GravityAssistResult {
        let rp = flybyBody.equatorialRadiusMeters + max(1_000.0, periapsisAltitudeMeters)
        let muP = max(1.0, flybyBody.gravitationalParameterMu)
        let vInfInVec = vIn - vPlanet
        let vInf = vInfInVec.magnitude
        guard vInf > 10.0 else {
            throw ApsisError.degenerateOrbit(reason: "Incoming hyperbolic excess speed must be positive for gravity assist")
        }

        let flybyEcc = 1.0 + (rp * vInf * vInf) / muP
        let sinHalfDelta = min(1.0, max(-1.0, 1.0 / flybyEcc))
        let delta = 2.0 * asin(sinHalfDelta)

        // 确定飞越平面法线，构造与行星切向运动构成顺行加速/减速偏转方向的符号角
        let orbitNormal = resolveGravityAssistPlaneNormal(
            explicitNormal: orbitalPlaneNormal,
            flybyBody: flybyBody,
            planetVelocity: vPlanet,
            incomingExcessVelocity: vInfInVec
        )
        let rotatedPlus = vInfInVec.rotated(aroundAxis: orbitNormal, byRadians: delta)
        let rotatedMinus = vInfInVec.rotated(aroundAxis: orbitNormal, byRadians: -delta)

        let vOutPlus = vPlanet + rotatedPlus
        let vOutMinus = vPlanet + rotatedMinus

        let vOut: Vector3D
        switch assistSide {
        case .trailingAccelerate:
            vOut = vOutPlus.magnitude >= vOutMinus.magnitude ? vOutPlus : vOutMinus
        case .leadingDecelerate:
            vOut = vOutPlus.magnitude <= vOutMinus.magnitude ? vOutPlus : vOutMinus
        }

        let speedIn = vIn.magnitude
        let speedOut = vOut.magnitude
        let speedGain = speedOut - speedIn
        let impulseMag = (vOut - vIn).magnitude
        let energyGain = 0.5 * (speedOut * speedOut - speedIn * speedIn)

        let helioRadius = flybyBody.nominalElements.semiMajorAxisMeters
        let vSolarEscape = sqrt(2.0 * AstronomicalConstants.solarGravitationalParameterMu / max(1.0e8, helioRadius))

        return GravityAssistResult(
            flybyBodyName: flybyBody.name,
            assistSide: assistSide,
            flybyPeriapsisRadiusMeters: rp,
            flybyPeriapsisAltitudeMeters: periapsisAltitudeMeters,
            relativeExcessSpeedMetersPerSec: vInf,
            flybyHyperbolicEccentricity: flybyEcc,
            turningAngleRad: delta,
            planetHeliocentricVelocityMetersPerSec: vPlanet,
            incomingHeliocentricVelocityMetersPerSec: vIn,
            outgoingHeliocentricVelocityMetersPerSec: vOut,
            heliocentricSpeedGainMetersPerSec: speedGain,
            heliocentricImpulseMagnitudeMetersPerSec: impulseMag,
            heliocentricSpecificEnergyGainJoulesPerKg: energyGain,
            achievesSolarSystemEscape: speedOut >= vSolarEscape
        )
    }

    /// 【业务意图】：推导引力弹弓偏转所在三维平面的单位法线向量，避免对倾斜或空间交汇轨道硬编码黄道 Z 轴。
    /// 【边界条件】：若外部传入合法非零法线则直接归一化使用；否则优先取 $\mathbf{v}_p \times \mathbf{v}_\infty^-$ 法线；仅当二者共线（或行星速度为零）时回退行星日心角动量法线或与 $\mathbf{v}_\infty^-$ 正交的参考轴（XY 共线退化为 `.unitZ`）。
    /// 【副作用说明】：纯向量代数运算。
    private static func resolveGravityAssistPlaneNormal(
        explicitNormal: Vector3D?,
        flybyBody: OrbitalBody,
        planetVelocity vPlanet: Vector3D,
        incomingExcessVelocity vInfInVec: Vector3D
    ) -> Vector3D {
        if let explicitNormal, explicitNormal.isFinite, explicitNormal.magnitude > 1e-12 {
            return explicitNormal.normalized
        }

        let vInf = vInfInVec.magnitude
        let vPlanetMag = vPlanet.magnitude
        let encounterCross = vPlanet.cross(vInfInVec)
        if vPlanetMag > 1e-9, encounterCross.magnitude > 1e-9 * vPlanetMag * vInf {
            return encounterCross.normalized
        }

        let bodyOrbitNormal = (flybyBody.nominalElements.perifocalToInertialMatrix * Vector3D.unitZ).normalized
        if bodyOrbitNormal.magnitude > 0.5, abs(bodyOrbitNormal.dot(vInfInVec)) <= 1e-7 * vInf {
            return bodyOrbitNormal
        }

        if abs(vInfInVec.z) <= 1e-9 * vInf {
            return .unitZ
        }
        let fallbackAxis = Vector3D.unitZ.cross(vInfInVec).magnitude > 1e-9 * vInf ? Vector3D.unitZ : Vector3D.unitY
        let orthogonal = fallbackAxis - fallbackAxis.projected(onto: vInfInVec)
        return orthogonal.magnitude > 1e-12 ? orthogonal.normalized : .unitZ
    }
}
