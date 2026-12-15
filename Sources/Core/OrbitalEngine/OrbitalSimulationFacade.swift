import Foundation

/// 【职责说明】：区分十二大内置航天飞行任务预设的物理教学与工程应用场景分类。
/// 【设计模式】：枚举分类标识。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum MissionPresetCategory: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 近地与低轨基础力学（空间站、太阳同步、交会调相）。
    case earthOrbitOperations
    /// 高效变轨机动（霍曼、双椭圆、倾角联合转移、莫尔尼亚）。
    case orbitalTransfers
    /// 深空逃逸与行星际任务（月球自由返回、火星注入、木星弹弓、太阳系逃逸）。
    case deepSpaceAndInterplanetary

    /// 面向英语界面的任务分类标签。
    public var displayTitle: String {
        switch self {
        case .earthOrbitOperations: return "Earth Orbit Operations"
        case .orbitalTransfers: return "Transfer & Plane Mechanics"
        case .deepSpaceAndInterplanetary: return "Deep Space & Escape"
        }
    }
}

/// 【职责说明】：完整包装单个内置航天任务预设的物理档案、教学背景说明、目标提示及预设标识符。
/// 【设计模式】：任务目录条目值对象（Catalog Descriptor DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英语 UI 文案规范。
public struct MissionPresetDescriptor: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 稳定字符串标识符（与课程 `LessonSimulationSeed.presetIdentifier` 对齐）。
    public let id: String
    /// 任务所属分类。
    public let category: MissionPresetCategory
    /// 简明英文任务标题。
    public let title: String
    /// 一句话物理亮眼结论摘要。
    public let subtitle: String
    /// 推荐初始积分步长（单位：$\mathrm{s}$）。
    public let recommendedStepSizeSeconds: Double
    /// 关联的摄动力学环境建议。
    public let recommendedPerturbation: OrbitalPerturbationModel
    /// 完整仿真任务档案。
    public let profile: MissionProfile

    /// 【业务意图】：构建内置任务预设条目。
    /// 【边界条件】：推荐步长至少钳制为 `1.0` 秒。
    /// 【副作用说明】：无。
    public init(
        id: String,
        category: MissionPresetCategory,
        title: String,
        subtitle: String,
        recommendedStepSizeSeconds: Double,
        recommendedPerturbation: OrbitalPerturbationModel = .pureTwoBody,
        profile: MissionProfile
    ) {
        self.id = id
        self.category = category
        self.title = title
        self.subtitle = subtitle
        self.recommendedStepSizeSeconds = max(1.0, recommendedStepSizeSeconds)
        self.recommendedPerturbation = recommendedPerturbation
        self.profile = profile
    }
}

/// 【职责说明】：内置十二大真实航天与天体力学标杆任务目录（ISS、LEO-GEO 霍曼、20x 双椭圆、逆行调相、莫尔尼亚 12h、TMI、旅行者木星弹弓、月球自由返回、太阳系逃逸、太阳同步、GTO 倾角优化、GPS MEO）。
/// 【设计模式】：静态目录与参数化工厂（Catalog Factory）。
/// 【设计原则】：遵循单一职责原则(SRP)与 DRY 原则，所有机动脉冲均由解析引擎实时推导生成。
public enum MissionCatalogPresets {
    private static let earthR = AstronomicalConstants.earthEquatorialRadiusMeters
    private static let earthMu = AstronomicalConstants.earthGravitationalParameterMu
    private static let sunMu = AstronomicalConstants.solarGravitationalParameterMu

    /// 【业务意图】：执行内置标杆任务静态参数推导；若数学前提或规划器发生退化异常则立即中止并暴露缺陷，杜绝静默 `try?` 吞错。
    /// 【边界条件】：仅用于编译期已知物理合法的静态目录常量构造。
    /// 【副作用说明】：前置条件违背时触发 `preconditionFailure`。
    private static func resolvePresetComputation<T>(
        presetID: String,
        operation: () throws -> T
    ) -> T {
        do {
            return try operation()
        } catch {
            preconditionFailure("Invariant violation while initializing built-in mission preset '\(presetID)': \(error)")
        }
    }

    /// 【业务意图】：构造可复用的两级运载火箭任务预算模板，避免在 12 个任务间散落重复结构体初始化。
    /// 【边界条件】：所有质量、比冲参数通过正区间保护。
    /// 【副作用说明】：无。
    private static func makeLauncherBudget(
        payloadKg: Double,
        boosterDryKg: Double,
        boosterPropKg: Double,
        boosterIsp: Double,
        boosterThrustN: Double,
        upperDryKg: Double,
        upperPropKg: Double,
        upperIsp: Double,
        upperThrustN: Double,
        reserveFraction: Double = 0.12
    ) -> RocketMissionBudget {
        RocketMissionBudget(
            payloadMassKg: payloadKg,
            stages: [
                RocketStageSpec(
                    stageName: "Core Booster Stage 1",
                    dryMassKg: boosterDryKg,
                    propellantMassKg: boosterPropKg,
                    specificImpulseSeconds: boosterIsp,
                    thrustNewtons: boosterThrustN
                ),
                RocketStageSpec(
                    stageName: "Cryogenic Upper Stage",
                    dryMassKg: upperDryKg,
                    propellantMassKg: upperPropKg,
                    specificImpulseSeconds: upperIsp,
                    thrustNewtons: upperThrustN
                )
            ],
            gravityLossReserveFraction: reserveFraction
        )
    }

    /// 【业务意图】：构造通用任务预设描述条目的精炼辅助函数。
    /// 【边界条件】：所有角度以度输入，内部自动转换为弧度并封装进 `OrbitalElements`。
    /// 【副作用说明】：无。
    private static func makeDescriptor(
        id: String,
        category: MissionPresetCategory,
        title: String,
        subtitle: String,
        centralBodyID: String = "earth",
        spacecraftName: String,
        semiMajorAxisMeters: Double,
        eccentricity: Double,
        inclinationDeg: Double,
        argPeriapsisDeg: Double = 0.0,
        meanAnomalyDeg: Double = 0.0,
        mu: Double = earthMu,
        burnNodes: [ManeuverBurnNode] = [],
        durationSeconds: Double,
        stepSizeSeconds: Double,
        integrator: OrbitalIntegratorKind = .yoshidaSymplectic4,
        perturbation: OrbitalPerturbationModel = .pureTwoBody,
        budget: RocketMissionBudget
    ) -> MissionPresetDescriptor {
        let elements = OrbitalElements(
            semiMajorAxisMeters: semiMajorAxisMeters,
            eccentricity: eccentricity,
            inclinationRad: AngleHelper.degreesToRadians(inclinationDeg),
            longitudeOfAscendingNodeRad: 0.0,
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(argPeriapsisDeg),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(meanAnomalyDeg),
            gravitationalParameterMu: mu
        )
        let profile = MissionProfile(
            name: title,
            centralBodyID: centralBodyID,
            spacecraftName: spacecraftName,
            initialElements: elements,
            burnNodes: burnNodes,
            simulationDurationSeconds: durationSeconds,
            integratorKind: integrator,
            rocketBudget: budget
        )
        return MissionPresetDescriptor(
            id: id,
            category: category,
            title: title,
            subtitle: subtitle,
            recommendedStepSizeSeconds: stepSizeSeconds,
            recommendedPerturbation: perturbation,
            profile: profile
        )
    }

    /// 1. 国际空间站 420 km 近地轨道（含周期性阻力补偿微推力脉冲）。
    public static let issLowEarthOrbit: MissionPresetDescriptor = makeDescriptor(
        id: "iss_leo",
        category: .earthOrbitOperations,
        title: "ISS Low-Earth Orbit",
        subtitle: "420 km outpost at 51.64° inclination circling Earth every 92.9 minutes with reboost.",
        spacecraftName: "International Space Station",
        semiMajorAxisMeters: earthR + 420_000.0,
        eccentricity: 0.000_6,
        inclinationDeg: 51.64,
        argPeriapsisDeg: 115.0,
        burnNodes: [
            ManeuverBurnNode(
                label: "Orbital Reboost Trim",
                triggerEpochSeconds: 2_780.0,
                deltaVProgradeMetersPerSec: 2.5
            )
        ],
        durationSeconds: 11_140.0,
        stepSizeSeconds: 10.0,
        perturbation: .earthLEOFullPerturbed,
        budget: makeLauncherBudget(
            payloadKg: 14_500.0,
            boosterDryKg: 26_000.0, boosterPropKg: 410_000.0, boosterIsp: 311.0, boosterThrustN: 7_600_000.0,
            upperDryKg: 4_500.0, upperPropKg: 108_000.0, upperIsp: 348.0, upperThrustN: 981_000.0
        )
    )

    /// 2. LEO 至 GEO 经典双脉冲霍曼转移（200 km 停泊轨 -> 35,786 km 静止轨）。
    public static let leoToGeoHohmann: MissionPresetDescriptor = {
        let r1 = earthR + 200_000.0
        let r2 = 42_164_169.0
        let hohmann = resolvePresetComputation(presetID: "hohmann_leo_to_geo") {
            try AstrodynamicsManeuverPlanner.planHohmannTransfer(
                initialRadiusMeters: r1,
                targetRadiusMeters: r2,
                gravitationalParameterMu: earthMu
            )
        }
        let nodes = hohmann.burnNodes(startingAtEpochSeconds: 450.0)
        let totalTime = 900.0 + hohmann.transferTimeSeconds + 18_000.0
        return makeDescriptor(
            id: "hohmann_leo_to_geo",
            category: .orbitalTransfers,
            title: "LEO-to-GEO Hohmann Transfer",
            subtitle: "Minimum-energy two-impulse ellipse climbing from 200 km parking orbit to 35,786 km GEO.",
            spacecraftName: "Geostationary Relay Bus",
            semiMajorAxisMeters: r1,
            eccentricity: 0.0,
            inclinationDeg: 0.2,
            burnNodes: nodes,
            durationSeconds: totalTime,
            stepSizeSeconds: 20.0,
            budget: makeLauncherBudget(
                payloadKg: 4_200.0,
                boosterDryKg: 28_000.0, boosterPropKg: 440_000.0, boosterIsp: 312.0, boosterThrustN: 8_200_000.0,
                upperDryKg: 5_200.0, upperPropKg: 120_000.0, upperIsp: 452.0, upperThrustN: 1_100_000.0
            )
        )
    }()

    /// 3. 三脉冲 20x 双椭圆转移对照（$r_2/r_1 = 20 > 11.94$，节省推进剂胜出霍曼）。
    public static let biEllipticTwentyXTransfer: MissionPresetDescriptor = {
        let r1 = earthR + 200_000.0
        let r2 = r1 * 20.0
        let rb = r1 * 40.0
        let biPlan = resolvePresetComputation(presetID: "bi_elliptic_20x") {
            try AstrodynamicsManeuverPlanner.planBiEllipticTransfer(
                initialRadiusMeters: r1,
                targetRadiusMeters: r2,
                intermediateApoapsisRadiusMeters: rb,
                gravitationalParameterMu: earthMu
            )
        }
        let nodes = biPlan.burnNodes(startingAtEpochSeconds: 300.0)
        let totalTime = 600.0 + biPlan.totalTransferTimeSeconds
        return makeDescriptor(
            id: "bi_elliptic_20x",
            category: .orbitalTransfers,
            title: "Bi-Elliptic 20x vs. Hohmann",
            subtitle: "Three-burn deep apoapsis transfer outperforming Hohmann fuel cost beyond r2/r1 = 11.94.",
            spacecraftName: "High-Orbit Explorer",
            semiMajorAxisMeters: r1,
            eccentricity: 0.0,
            inclinationDeg: 0.5,
            burnNodes: nodes,
            durationSeconds: totalTime,
            stepSizeSeconds: 90.0,
            integrator: .keplerAnalytic,
            budget: makeLauncherBudget(
                payloadKg: 2_600.0,
                boosterDryKg: 28_000.0, boosterPropKg: 440_000.0, boosterIsp: 312.0, boosterThrustN: 8_200_000.0,
                upperDryKg: 5_800.0, upperPropKg: 135_000.0, upperIsp: 462.0, upperThrustN: 1_050_000.0
            )
        )
    }()

    /// 4. 同轨逆行调相追赶交会（400 km 轨道，目标领先 $24^\circ$，先逆行再顺行回轨）。
    public static let phasingRendezvousCatchUp: MissionPresetDescriptor = {
        let r = earthR + 400_000.0
        let plan = resolvePresetComputation(presetID: "phasing_catch_up") {
            try AstrodynamicsManeuverPlanner.planPhasingRendezvous(
                orbitRadiusMeters: r,
                targetLeadAngleRad: AngleHelper.degreesToRadians(24.0),
                phasingOrbitsCount: 2,
                centralBodyRadiusMeters: earthR,
                gravitationalParameterMu: earthMu
            )
        }
        let nodes = plan.burnNodes(startingAtEpochSeconds: 300.0)
        let dur = 1_200.0 + plan.totalRendezvousTimeSeconds
        return makeDescriptor(
            id: "phasing_catch_up",
            category: .earthOrbitOperations,
            title: "Retrograde Phasing Rendezvous",
            subtitle: "Chaser fires retrograde to drop into a faster lower-period ellipse and catch a station 24° ahead.",
            spacecraftName: "Orbital Crew Ferry",
            semiMajorAxisMeters: r,
            eccentricity: 0.0,
            inclinationDeg: 51.6,
            burnNodes: nodes,
            durationSeconds: dur,
            stepSizeSeconds: 10.0,
            budget: makeLauncherBudget(
                payloadKg: 12_000.0,
                boosterDryKg: 25_000.0, boosterPropKg: 405_000.0, boosterIsp: 311.0, boosterThrustN: 7_500_000.0,
                upperDryKg: 4_200.0, upperPropKg: 105_000.0, upperIsp: 348.0, upperThrustN: 980_000.0
            )
        )
    }()

    /// 5. 莫尔尼亚 12 小时大偏心临界倾角轨道（$i = 63.435^\circ$ 消除 $J_2$ 近地点进动）。
    public static let molniyaTwelveHourElliptical: MissionPresetDescriptor = makeDescriptor(
        id: "molniya_12h",
        category: .orbitalTransfers,
        title: "Molniya 12h Critical Orbit",
        subtitle: "Highly eccentric (e = 0.74) 63.4° orbit freezing apsidal precession to loiter over high latitudes.",
        spacecraftName: "Molniya Polar Relay",
        semiMajorAxisMeters: 26_561_760.0,
        eccentricity: 0.74,
        inclinationDeg: OrbitalPerturbationModel.molniyaCriticalInclinationDeg,
        argPeriapsisDeg: 270.0,
        durationSeconds: 43_082.0 * 1.5,
        stepSizeSeconds: 30.0,
        perturbation: .earthJ2Only,
        budget: makeLauncherBudget(
            payloadKg: 2_800.0,
            boosterDryKg: 22_000.0, boosterPropKg: 320_000.0, boosterIsp: 310.0, boosterThrustN: 6_200_000.0,
            upperDryKg: 3_600.0, upperPropKg: 82_000.0, upperIsp: 358.0, upperThrustN: 740_000.0
        )
    )

    /// 6. 地球 250 km 低轨火星转移逃逸注入（利用奥伯特深井点火达成正双曲线 $C_3$）。
    public static let transMarsInjection: MissionPresetDescriptor = makeDescriptor(
        id: "trans_mars_injection",
        category: .deepSpaceAndInterplanetary,
        title: "Trans-Mars Injection (TMI)",
        subtitle: "3,650 m/s Oberth prograde kick deep in Earth's gravity well launching into a hyperbolic departure.",
        spacecraftName: "Ares Mars Probe",
        semiMajorAxisMeters: earthR + 250_000.0,
        eccentricity: 0.002,
        inclinationDeg: 28.5,
        burnNodes: [
            ManeuverBurnNode(
                label: "Perigee Oberth TMI Burn",
                triggerEpochSeconds: 600.0,
                deltaVProgradeMetersPerSec: 3_650.0
            )
        ],
        durationSeconds: 18_000.0,
        stepSizeSeconds: 15.0,
        budget: makeLauncherBudget(
            payloadKg: 4_800.0,
            boosterDryKg: 34_000.0, boosterPropKg: 540_000.0, boosterIsp: 315.0, boosterThrustN: 9_800_000.0,
            upperDryKg: 6_200.0, upperPropKg: 145_000.0, upperIsp: 462.0, upperThrustN: 1_200_000.0
        )
    )

    /// 7. 旅行者 2 号木星日心引力弹弓飞越（在 5.20 AU 处借助木星尾随偏转突破太阳系逃逸门槛）。
    public static let voyagerJupiterGravityAssist: MissionPresetDescriptor = {
        let rJupiter = OrbitalBodyCatalog.jupiter.nominalElements.semiMajorAxisMeters
        let vCircularJup = sqrt(sunMu / rJupiter)
        let transfer = resolvePresetComputation(presetID: "voyager_jupiter_flyby") {
            try AstrodynamicsManeuverPlanner.planHohmannTransfer(
                initialRadiusMeters: OrbitalBodyCatalog.earth.nominalElements.semiMajorAxisMeters,
                targetRadiusMeters: rJupiter,
                gravitationalParameterMu: sunMu
            )
        }
        let arrSpeed = vCircularJup - abs(transfer.secondBurnSignedMetersPerSec)
        // 入射携带轻微内向径向分量模拟双行星交汇几何，再用尾随弹弓偏转获取显著日心加速
        let vIn = Vector3D(x: -5_200.0, y: arrSpeed + 4_800.0, z: 0.0)
        let vPlanet = Vector3D(x: 0.0, y: vCircularJup, z: 0.0)
        let flyby = resolvePresetComputation(presetID: "voyager_jupiter_flyby") {
            try AstrodynamicsManeuverPlanner.analyzeGravityAssist(
                flybyBody: OrbitalBodyCatalog.jupiter,
                periapsisAltitudeMeters: 650_000_000.0,
                planetHeliocentricVelocityMetersPerSec: vPlanet,
                incomingHeliocentricVelocityMetersPerSec: vIn,
                assistSide: .trailingAccelerate
            )
        }
        let dvImpulse = flyby.outgoingHeliocentricVelocityMetersPerSec - vIn
        let dvPro = dvImpulse.dot(vIn.normalized)
        let dvRad = dvImpulse.dot(vIn.normalized.cross(.unitZ))

        return makeDescriptor(
            id: "voyager_jupiter_flyby",
            category: .deepSpaceAndInterplanetary,
            title: "Voyager Jupiter Gravity Assist",
            subtitle: "Unpowered planetary slingshot bending relative velocity around Jupiter to achieve solar escape.",
            centralBodyID: "sun",
            spacecraftName: "Voyager Outer Probe",
            semiMajorAxisMeters: 3.102 * AstronomicalConstants.astronomicalUnitMeters,
            eccentricity: 0.676,
            inclinationDeg: 1.3,
            meanAnomalyDeg: 165.0,
            mu: sunMu,
            burnNodes: [
                ManeuverBurnNode(
                    label: "Jupiter Slingshot Equivalent",
                    triggerEpochSeconds: 2_592_000.0,
                    deltaVProgradeMetersPerSec: max(2_800.0, dvPro),
                    deltaVRadialMetersPerSec: dvRad
                )
            ],
            durationSeconds: 63_072_000.0,
            stepSizeSeconds: 86_400.0,
            integrator: .keplerAnalytic,
            budget: makeLauncherBudget(
                payloadKg: 825.0,
                boosterDryKg: 42_000.0, boosterPropKg: 680_000.0, boosterIsp: 318.0, boosterThrustN: 11_500_000.0,
                upperDryKg: 4_800.0, upperPropKg: 110_000.0, upperIsp: 465.0, upperThrustN: 950_000.0
            )
        )
    }()

    /// 8. 阿波罗地月自由返回极高离心率椭圆（$e \approx 0.967$ 验证高速近地与低速月球远地点极端尺度律）。
    public static let apolloLunarFreeReturn: MissionPresetDescriptor = makeDescriptor(
        id: "lunar_free_return",
        category: .deepSpaceAndInterplanetary,
        title: "Apollo Lunar Free-Return",
        subtitle: "Extreme e = 0.967 cislunar ellipse testing Halley Kepler convergence and 60x speed swing.",
        spacecraftName: "Cislunar Command Craft",
        semiMajorAxisMeters: 200_781_500.0,
        eccentricity: 0.967_3,
        inclinationDeg: 28.5,
        durationSeconds: 518_400.0,
        stepSizeSeconds: 180.0,
        integrator: .keplerAnalytic,
        budget: makeLauncherBudget(
            payloadKg: 43_000.0,
            boosterDryKg: 130_000.0, boosterPropKg: 2_160_000.0, boosterIsp: 304.0, boosterThrustN: 34_500_000.0,
            upperDryKg: 28_000.0, upperPropKg: 540_000.0, upperIsp: 421.0, upperThrustN: 5_100_000.0
        )
    )

    /// 9. 太阳系日心双曲线逃逸轨（$e = 1.45$，展示正比能与无穷远渐近张角）。
    public static let solarEscapeHyperbolic: MissionPresetDescriptor = makeDescriptor(
        id: "escape_hyperbolic",
        category: .deepSpaceAndInterplanetary,
        title: "Escape Hyperbolic Trajectory",
        subtitle: "Unbound e = 1.45 solar flyout with positive total mechanical energy and finite excess speed.",
        centralBodyID: "sun",
        spacecraftName: "Interstellar Pathfinder",
        semiMajorAxisMeters: -AstronomicalConstants.astronomicalUnitMeters / (1.45 - 1.0),
        eccentricity: 1.45,
        inclinationDeg: 4.0,
        meanAnomalyDeg: -22.0,
        mu: sunMu,
        durationSeconds: 31_557_600.0,
        stepSizeSeconds: 43_200.0,
        integrator: .keplerAnalytic,
        budget: makeLauncherBudget(
            payloadKg: 750.0,
            boosterDryKg: 45_000.0, boosterPropKg: 720_000.0, boosterIsp: 315.0, boosterThrustN: 12_000_000.0,
            upperDryKg: 5_400.0, upperPropKg: 140_000.0, upperIsp: 465.0, upperThrustN: 1_100_000.0
        )
    )

    /// 10. 700 km 逆行太阳同步轨道（$i \approx 98.19^\circ$ 利用 $J_2$ 进动每年精准旋转 $360^\circ$）。
    public static let sunSynchronousDawnDusk: MissionPresetDescriptor = {
        let sma = earthR + 700_000.0
        let ssoInc = OrbitalPerturbationModel.earthJ2Only.sunSynchronousInclinationDeg(
            semiMajorAxisMeters: sma,
            eccentricity: 0.001
        ) ?? 98.19
        return makeDescriptor(
            id: "sun_synchronous_700km",
            category: .earthOrbitOperations,
            title: "Sun-Synchronous 700 km SSO",
            subtitle: "Retrograde 98.19° inclination harnessing Earth's J2 bulge to precess 0.986° eastward per day.",
            spacecraftName: "Earth Radiometer Sat",
            semiMajorAxisMeters: sma,
            eccentricity: 0.001,
            inclinationDeg: ssoInc,
            durationSeconds: 17_800.0,
            stepSizeSeconds: 15.0,
            perturbation: .earthJ2Only,
            budget: makeLauncherBudget(
                payloadKg: 1_800.0,
                boosterDryKg: 14_000.0, boosterPropKg: 210_000.0, boosterIsp: 308.0, boosterThrustN: 3_800_000.0,
                upperDryKg: 2_100.0, upperPropKg: 48_000.0, upperIsp: 345.0, upperThrustN: 420_000.0
            )
        )
    }()

    /// 11. 肯尼迪 $28.5^\circ$ GTO 至静止轨道倾角联合最优恢复机动。
    public static let gtoInclinationDogleg: MissionPresetDescriptor = {
        let r1 = earthR + 200_000.0
        let r2 = 42_164_169.0
        let opt = resolvePresetComputation(presetID: "gto_plane_change") {
            try AstrodynamicsManeuverPlanner.optimizeCombinedTransferAndPlaneChange(
                initialRadiusMeters: r1,
                targetRadiusMeters: r2,
                inclinationChangeRad: AngleHelper.degreesToRadians(28.5),
                biEllipticApoapsisMultiplier: nil,
                gravitationalParameterMu: earthMu
            )
        }
        let nodes = opt.combinedOptimalPlan.burnNodes
        return makeDescriptor(
            id: "gto_plane_change",
            category: .orbitalTransfers,
            title: "GEO Combined Plane Recovery",
            subtitle: "Splits 28.5° inclination change across perigee and slow apogee to minimize total delta-v.",
            spacecraftName: "Equatorial Telecom Sat",
            semiMajorAxisMeters: r1,
            eccentricity: 0.0,
            inclinationDeg: 28.5,
            burnNodes: nodes,
            durationSeconds: 42_000.0,
            stepSizeSeconds: 25.0,
            budget: makeLauncherBudget(
                payloadKg: 3_900.0,
                boosterDryKg: 28_000.0, boosterPropKg: 440_000.0, boosterIsp: 312.0, boosterThrustN: 8_200_000.0,
                upperDryKg: 5_200.0, upperPropKg: 122_000.0, upperIsp: 452.0, upperThrustN: 1_100_000.0
            )
        )
    }()

    /// 12. GPS 20,180 km 中圆导航半同步轨道（11h 58m 周期，适合多积分器长时漂移 benchmark）。
    public static let gpsMeoConstellation: MissionPresetDescriptor = makeDescriptor(
        id: "gps_meo_12h",
        category: .earthOrbitOperations,
        title: "GPS MEO 12-Hour Constellation",
        subtitle: "Semi-synchronous 26,560 km radius orbit at 55° inclination repeating ground tracks twice daily.",
        spacecraftName: "GPS Block III Navstar",
        semiMajorAxisMeters: 26_560_000.0,
        eccentricity: 0.005,
        inclinationDeg: 55.0,
        argPeriapsisDeg: 35.0,
        meanAnomalyDeg: 25.0,
        durationSeconds: 86_164.0,
        stepSizeSeconds: 45.0,
        budget: makeLauncherBudget(
            payloadKg: 2_200.0,
            boosterDryKg: 22_000.0, boosterPropKg: 350_000.0, boosterIsp: 312.0, boosterThrustN: 6_900_000.0,
            upperDryKg: 3_900.0, upperPropKg: 94_000.0, upperIsp: 448.0, upperThrustN: 920_000.0
        )
    )

    /// 全部十二项真实航天任务目录。
    public static let allPresets: [MissionPresetDescriptor] = [
        issLowEarthOrbit,
        leoToGeoHohmann,
        biEllipticTwentyXTransfer,
        phasingRendezvousCatchUp,
        molniyaTwelveHourElliptical,
        transMarsInjection,
        voyagerJupiterGravityAssist,
        apolloLunarFreeReturn,
        solarEscapeHyperbolic,
        sunSynchronousDawnDusk,
        gtoInclinationDogleg,
        gpsMeoConstellation
    ]

    /// 【业务意图】：根据唯一预设标识检索航天任务模板（支持课程 `presetIdentifier` 同义键映射），未命中时安全回退 ISS 基准或返回 `nil`。
    /// 【边界条件】：忽略大小写匹配；空字符串返回 `nil`。
    /// 【副作用说明】：无。
    public static func preset(id: String) -> MissionPresetDescriptor? {
        let key = id.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return nil }
        if let exact = allPresets.first(where: { $0.id.lowercased() == key }) {
            return exact
        }
        // 兼容课程种子常见简称映射
        switch key {
        case "kepler_ellipse", "kepler_second_law":
            return molniyaTwelveHourElliptical
        case "hohmann", "leo_to_geo":
            return leoToGeoHohmann
        case "oberth", "oberth_tmi":
            return transMarsInjection
        case "phasing", "rendezvous":
            return phasingRendezvousCatchUp
        case "bi_elliptic", "bielliptic":
            return biEllipticTwentyXTransfer
        default:
            return nil
        }
    }
}

/// 【职责说明】：描述第 2 阶段仿真物理验证谓词求值结果（是否达标及详细量化对比说明）。
/// 【设计模式】：谓词验证结论 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SimulationVerificationResult: Sendable, Codable, Equatable {
    /// 目标课程或校验项判定是否达标。
    public let passed: Bool
    /// 被检验的量化谓词。
    public let verificationKind: SimulationVerificationKind
    /// 实测物理特征数值（视谓词而定，如离心率、速度比或远地点高度 km）。
    public let measuredValue: Double
    /// 面向学习者界面展示的纯英文即时反馈消息。
    public let diagnosticSummary: String

    /// 【业务意图】：构建仿真目标校验结论。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        passed: Bool,
        verificationKind: SimulationVerificationKind,
        measuredValue: Double,
        diagnosticSummary: String
    ) {
        self.passed = passed
        self.verificationKind = verificationKind
        self.measuredValue = measuredValue
        self.diagnosticSummary = diagnosticSummary
    }
}

/// 【职责说明】：聚合单次轨道任务完整仿真产物，包含轨迹样本、终点开普勒根数、守恒漂移诊断、能谱曲线、面积扇区与遥测快照。
/// 【设计模式】：复合仿真输出数据包（Simulation Output Aggregate）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义不可变原则。
public struct OrbitalSimulationResult: Sendable, Codable, Equatable {
    /// 被仿真的任务档案副本。
    public let missionProfile: MissionProfile
    /// 实际使用的中心天体信息。
    public let centralBody: OrbitalBody
    /// 离散时间采样轨迹点列。
    public let samples: [OrbitalTrajectorySample]
    /// 轨迹末端时刻反演得到的瞬时开普勒六根数。
    public let finalElements: OrbitalElements
    /// 轨迹末端圆锥曲线几何剖析。
    public let finalGeometry: OrbitalGeometrySummary
    /// 数值积分能量与角动量不变量漂移审计报告。
    public let invariantReport: IntegratorInvariantReport
    /// 轨迹能量交换（动能/势能/维里定理）剖析摘要。
    public let energySummary: OrbitalEnergyCurveSummary
    /// 开普勒第二定律对比扇区（仅闭合轨道非空）。
    public let equalAreaWedges: [KeplerEqualAreaWedge]
    /// 火箭多级推进剂预算剖析。
    public let stagingAnalysis: RocketStagingAnalysis
    /// 轨迹末端时刻的实时遥测快照。
    public let telemetryAtEnd: OrbitalTelemetrySnapshot

    /// 【业务意图】：构建完整轨道仿真输出汇总。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        missionProfile: MissionProfile,
        centralBody: OrbitalBody,
        samples: [OrbitalTrajectorySample],
        finalElements: OrbitalElements,
        finalGeometry: OrbitalGeometrySummary,
        invariantReport: IntegratorInvariantReport,
        energySummary: OrbitalEnergyCurveSummary,
        equalAreaWedges: [KeplerEqualAreaWedge],
        stagingAnalysis: RocketStagingAnalysis,
        telemetryAtEnd: OrbitalTelemetrySnapshot
    ) {
        self.missionProfile = missionProfile
        self.centralBody = centralBody
        self.samples = samples
        self.finalElements = finalElements
        self.finalGeometry = finalGeometry
        self.invariantReport = invariantReport
        self.energySummary = energySummary
        self.equalAreaWedges = equalAreaWedges
        self.stagingAnalysis = stagingAnalysis
        self.telemetryAtEnd = telemetryAtEnd
    }
}

/// 【职责说明】：作为轨道力学与航天动力学子系统的唯一高阶外观入口，解耦 ViewModel 与底层数值求解器、积分注册表、总线及持久化服务。
/// 【设计模式】：外观模式（Facade Pattern）+ 依赖注入（DI）+ 观察者广播联动。
/// 【设计原则】：遵循迪米特法则(LoD)、依赖倒置原则(DIP)、单一职责原则(SRP)与 Swift 6 严格并发安全规范（零 `@unchecked Sendable`）。
public final class OrbitalSimulationFacade: Sendable {
    private let integratorRegistry: OrbitalIntegratorRegistry
    private let eventBus: DomainEventBus
    private let draftPersistence: any DraftPersisting
    private let tactileEngine: any TactileEngineProtocol
    private let acousticSynth: any AcousticSynthProtocol
    private let clock: any ClockProtocol
    private let defaultPerturbationModel: OrbitalPerturbationModel

    /// 【业务意图】：通过显式协议与注册表注入组装轨道仿真外观服务。
    /// 【边界条件】：全部依赖项均严格满足 `Sendable` 并发安全契约。
    /// 【副作用说明】：仅保存不可变引用，不主动启动异步任务或更改持久化数据。
    public init(
        integratorRegistry: OrbitalIntegratorRegistry = OrbitalIntegratorRegistry(),
        eventBus: DomainEventBus,
        draftPersistence: any DraftPersisting,
        tactileEngine: any TactileEngineProtocol,
        acousticSynth: any AcousticSynthProtocol,
        clock: any ClockProtocol = SystemClock(),
        defaultPerturbationModel: OrbitalPerturbationModel = .pureTwoBody
    ) {
        self.integratorRegistry = integratorRegistry
        self.eventBus = eventBus
        self.draftPersistence = draftPersistence
        self.tactileEngine = tactileEngine
        self.acousticSynth = acousticSynth
        self.clock = clock
        self.defaultPerturbationModel = defaultPerturbationModel
    }

    // MARK: - Pure Synchronous Physics & Telemetry Entry Points

    /// 【业务意图】：使用内置全部 12 项航天任务预设列表初始化或渲染任务选择器。
    /// 【边界条件】：恒定返回按目录顺序排列的纯值数组。
    /// 【副作用说明】：无。
    public func availableMissionPresets() -> [MissionPresetDescriptor] {
        MissionCatalogPresets.allPresets
    }

    /// 【业务意图】：执行单次完整轨道任务仿真，计算轨迹、末端轨道根数、守恒漂移、能谱曲线、面积扇区与遥测快照。
    /// 【边界条件】：当激活节点总 $\Delta v$ 超过可用推进剂预算且启用了预算校验开关时抛出 `ApsisError.insufficientDeltaVBudget`。
    /// 【副作用说明】：纯计算无副作用，不主动写盘或触发总线事件。
    public func simulateMission(
        _ profile: MissionProfile,
        stepSizeSeconds: Double? = nil,
        perturbationModel: OrbitalPerturbationModel? = nil,
        enforceDeltaVBudget: Bool = false
    ) throws -> OrbitalSimulationResult {
        let body = OrbitalBodyCatalog.body(id: profile.centralBodyID) ?? OrbitalBodyCatalog.earth
        let staging = TsiolkovskyAndEnergyAnalyzer.analyzeStaging(budget: profile.rocketBudget)
        let requiredDv = profile.plannedTotalDeltaVMetersPerSec

        if enforceDeltaVBudget && requiredDv > staging.usableDeltaVMetersPerSec + 1e-6 {
            throw ApsisError.insufficientDeltaVBudget(
                requiredMetersPerSec: requiredDv,
                availableMetersPerSec: staging.usableDeltaVMetersPerSec
            )
        }

        let initialState = try KeplerSolver.stateVector(
            from: profile.initialElements,
            atElapsedSeconds: 0.0
        )

        let autoStep = stepSizeSeconds ?? max(5.0, min(600.0, profile.simulationDurationSeconds / 480.0))
        let strategy: any OrbitalIntegratorStrategy
        if let explicitPerturbation = perturbationModel {
            strategy = integratorRegistry.strategy(for: profile.integratorKind, perturbation: explicitPerturbation)
        } else if defaultPerturbationModel.hasActivePerturbations {
            strategy = integratorRegistry.strategy(for: profile.integratorKind, perturbation: defaultPerturbationModel)
        } else {
            strategy = integratorRegistry.strategy(for: profile.integratorKind)
        }

        let samples = try strategy.integrateTrajectory(
            initialState: initialState,
            durationSeconds: profile.simulationDurationSeconds,
            stepSizeSeconds: autoStep,
            centralBodyRadiusMeters: body.equatorialRadiusMeters,
            burnNodes: profile.burnNodes
        )

        let mu = profile.initialElements.gravitationalParameterMu
        let lastSample = samples.last
        let finalState = OrbitalStateVector(
            positionMeters: lastSample?.positionMeters ?? initialState.positionMeters,
            velocityMetersPerSecond: lastSample?.velocityMetersPerSecond ?? initialState.velocityMetersPerSecond,
            epochJulianDate: initialState.epochJulianDate + profile.simulationDurationSeconds / 86_400.0,
            gravitationalParameterMu: mu
        )
        let finalElements = try KeplerSolver.orbitalElements(from: finalState)
        let finalGeometry = KeplerSolver.geometrySummary(for: finalElements)
        let invariant = IntegratorInvariantReport.analyze(
            samples: samples,
            integratorKind: profile.integratorKind,
            gravitationalParameterMu: mu
        )
        let energyCurve = OrbitalEnergyAnalyzer.analyzeEnergyCurve(
            fromTrajectory: samples,
            gravitationalParameterMu: mu
        )
        let wedges: [KeplerEqualAreaWedge]
        if finalElements.isBoundElliptical {
            wedges = try KeplerSolver.equalAreaWedges(from: finalElements)
        } else {
            wedges = []
        }
        let endTelemetry = try telemetrySnapshot(
            fromSamples: samples,
            atScrubberFraction: 1.0,
            missionProfile: profile,
            centralBody: body,
            usableDeltaVBudget: staging.usableDeltaVMetersPerSec
        )

        return OrbitalSimulationResult(
            missionProfile: profile,
            centralBody: body,
            samples: samples,
            finalElements: finalElements,
            finalGeometry: finalGeometry,
            invariantReport: invariant,
            energySummary: energyCurve,
            equalAreaWedges: wedges,
            stagingAnalysis: staging,
            telemetryAtEnd: endTelemetry
        )
    }

    /// 【业务意图】：依据时间游标进度（`0.0 ~ 1.0`）从已计算好的轨迹采样列表中快速插值并反演实时轨道遥测快照，满足 60/120Hz 拖动零卡顿需求。
    /// 【边界条件】：游标超出范围时安全钳制到 `[0.0, 1.0]`；空采样数组返回安全初始估计值；若插值采样处于奇异退化状态（如零半径或零角动量），向上抛出 `ApsisError.degenerateOrbit`。
    /// 【副作用说明】：纯内存计算。
    public func telemetrySnapshot(
        fromSamples samples: [OrbitalTrajectorySample],
        atScrubberFraction rawFraction: Double,
        missionProfile: MissionProfile,
        centralBody: OrbitalBody? = nil,
        usableDeltaVBudget: Double? = nil
    ) throws -> OrbitalTelemetrySnapshot {
        let fraction = min(1.0, max(0.0, rawFraction))
        let body = centralBody ?? OrbitalBodyCatalog.body(id: missionProfile.centralBodyID) ?? OrbitalBodyCatalog.earth
        let usableBudget = usableDeltaVBudget ?? missionProfile.rocketBudget.usableDeltaVMetersPerSec

        guard !samples.isEmpty else {
            let geom = KeplerSolver.geometrySummary(for: missionProfile.initialElements)
            return OrbitalTelemetrySnapshot(
                elapsedSeconds: 0.0,
                altitudeMeters: geom.periapsisRadiusMeters - body.equatorialRadiusMeters,
                speedMetersPerSecond: geom.periapsisSpeedMetersPerSec,
                apoapsisAltitudeMeters: geom.apoapsisRadiusMeters.map { $0 - body.equatorialRadiusMeters },
                periapsisAltitudeMeters: geom.periapsisRadiusMeters - body.equatorialRadiusMeters,
                eccentricity: missionProfile.initialElements.eccentricity,
                orbitalPeriodSeconds: geom.orbitalPeriodSeconds,
                specificEnergy: geom.specificEnergyJoulesPerKg,
                energyDriftRelative: 0.0,
                angularMomentumDriftRelative: 0.0,
                appliedDeltaVMetersPerSec: 0.0,
                remainingDeltaVBudgetMetersPerSec: usableBudget,
                isSubsurfaceImpactWarning: geom.periapsisRadiusMeters < body.equatorialRadiusMeters,
                isEscapeTrajectory: !missionProfile.initialElements.isBoundElliptical
            )
        }

        let targetTime = samples[0].elapsedSeconds + (samples[samples.count - 1].elapsedSeconds - samples[0].elapsedSeconds) * fraction
        let sample = sampleNearest(in: samples, targetElapsedSeconds: targetTime)
        let mu = missionProfile.initialElements.gravitationalParameterMu
        let state = OrbitalStateVector(
            positionMeters: sample.positionMeters,
            velocityMetersPerSecond: sample.velocityMetersPerSecond,
            gravitationalParameterMu: mu
        )
        let instElements = try KeplerSolver.orbitalElements(from: state)
        let periRadius = instElements.periapsisRadiusMeters
        let apoRadius = instElements.apoapsisRadiusMeters

        let baselineSample = samples[0]
        let eScale = max(1.0, abs(baselineSample.specificEnergy))
        let hScale = max(1.0, baselineSample.angularMomentumMagnitude)
        let eDrift = abs(sample.specificEnergy - baselineSample.specificEnergy) / eScale
        let hDrift = abs(sample.angularMomentumMagnitude - baselineSample.angularMomentumMagnitude) / hScale

        let appliedDv = missionProfile.burnNodes
            .filter { $0.isEnabled && $0.triggerEpochSeconds <= sample.elapsedSeconds + 1e-6 }
            .reduce(0.0) { $0 + $1.totalDeltaVMetersPerSec }

        return OrbitalTelemetrySnapshot(
            elapsedSeconds: sample.elapsedSeconds,
            altitudeMeters: sample.altitudeMeters,
            speedMetersPerSecond: state.speedMetersPerSecond,
            apoapsisAltitudeMeters: apoRadius.map { $0 - body.equatorialRadiusMeters },
            periapsisAltitudeMeters: periRadius - body.equatorialRadiusMeters,
            eccentricity: instElements.eccentricity,
            orbitalPeriodSeconds: instElements.orbitalPeriodSeconds,
            specificEnergy: sample.specificEnergy,
            energyDriftRelative: eDrift,
            angularMomentumDriftRelative: hDrift,
            appliedDeltaVMetersPerSec: appliedDv,
            remainingDeltaVBudgetMetersPerSec: usableBudget - appliedDv,
            isSubsurfaceImpactWarning: periRadius < body.equatorialRadiusMeters,
            isEscapeTrajectory: instElements.eccentricity >= 1.0 - 1e-8
        )
    }

    /// 【业务意图】：直接对工作台上的当前仿真状态判定是否满足课程指定的定量物理验证谓词（`SimulationVerificationKind`）。
    /// 【边界条件】：天球或光学模块专属谓词在本外观中安全返回未达标并给出清晰指引。
    /// 【副作用说明】：无。
    public func evaluateSimulationPredicate(
        _ kind: SimulationVerificationKind,
        simulationResult: OrbitalSimulationResult,
        explorationRunCount: Int = 1
    ) -> SimulationVerificationResult {
        switch kind {
        case let .orbitalEccentricityRange(minEcc, maxEcc):
            let e = simulationResult.telemetryAtEnd.eccentricity
            let ok = e >= minEcc && e <= maxEcc
            let msg = ok
                ? String(format: "Verified: target eccentricity %.3f lies inside [%.3f, %.3f].", e, minEcc, maxEcc)
                : String(format: "Adjust orbital burns so eccentricity (currently %.3f) enters [%.3f, %.3f].", e, minEcc, maxEcc)
            return SimulationVerificationResult(
                passed: ok,
                verificationKind: kind,
                measuredValue: e,
                diagnosticSummary: msg
            )

        case let .orbitalSpeedRatio(minRatio):
            let ratio = simulationResult.finalGeometry.periapsisToApoapsisSpeedRatio ?? 1.0
            let ok = ratio >= minRatio
            let msg = ok
                ? String(format: "Verified: periapsis/apoapsis speed ratio %.2fx meets %.2fx minimum.", ratio, minRatio)
                : String(format: "Increase eccentricity so periapsis-to-apoapsis speed ratio (%.2fx) reaches %.2fx.", ratio, minRatio)
            return SimulationVerificationResult(
                passed: ok,
                verificationKind: kind,
                measuredValue: ratio,
                diagnosticSummary: msg
            )

        case let .transferTargetAltitude(targetKm, toleranceKm):
            let apoKm = (simulationResult.telemetryAtEnd.apoapsisAltitudeMeters ?? -1_000.0) / 1_000.0
            let ok = apoKm >= 0.0 && abs(apoKm - targetKm) <= toleranceKm
            let msg = ok
                ? String(format: "Verified: apoapsis altitude %.1f km is within ±%.1f km of target %.1f km.", apoKm, toleranceKm, targetKm)
                : String(format: "Target apoapsis is %.1f ± %.1f km; current apoapsis reads %.1f km.", targetKm, toleranceKm, apoKm)
            return SimulationVerificationResult(
                passed: ok,
                verificationKind: kind,
                measuredValue: apoKm,
                diagnosticSummary: msg
            )

        case let .interactiveExplorationRuns(minRunCount):
            let ok = explorationRunCount >= minRunCount
            let msg = ok
                ? "Verified: completed \(explorationRunCount) interactive simulation explorations."
                : "Run \(minRunCount - explorationRunCount) more parameter variation(s) to verify."
            return SimulationVerificationResult(
                passed: ok,
                verificationKind: kind,
                measuredValue: Double(explorationRunCount),
                diagnosticSummary: msg
            )

        case .seasonalAltitudeSpan, .eclipseSeparationBelow, .opticalSpotRadiusBelow, .opticalChromaticShiftBelow:
            return SimulationVerificationResult(
                passed: false,
                verificationKind: kind,
                measuredValue: 0.0,
                diagnosticSummary: "This simulation predicate belongs to the Celestial or Optics laboratory rather than the Orbital Workbench."
            )
        }
    }

    /// 【业务意图】：计算多积分器在同一初始条件下的长期不变量对比基准报表。
    /// 【边界条件】：若初始轨道无效则透传领域错误。
    /// 【副作用说明】：无。
    public func compareIntegrators(
        for profile: MissionProfile,
        stepSizeSeconds: Double = 30.0
    ) throws -> IntegratorBenchmarkReport {
        let body = OrbitalBodyCatalog.body(id: profile.centralBodyID) ?? OrbitalBodyCatalog.earth
        let initialState = try KeplerSolver.stateVector(from: profile.initialElements, atElapsedSeconds: 0.0)
        return try integratorRegistry.benchmarkIntegrators(
            initialState: initialState,
            durationSeconds: profile.simulationDurationSeconds,
            stepSizeSeconds: stepSizeSeconds,
            centralBodyRadiusMeters: body.equatorialRadiusMeters
        )
    }

    /// 【业务意图】：透传霍曼转移规划计算以供轨道工作台直接构造一键自动转移方案。
    /// 【边界条件】：同 `AstrodynamicsManeuverPlanner.planHohmannTransfer`。
    /// 【副作用说明】：无。
    public func planHohmannTransfer(
        initialAltitudeMeters: Double,
        targetAltitudeMeters: Double,
        centralBodyID: String = "earth"
    ) throws -> HohmannTransferPlan {
        let body = OrbitalBodyCatalog.body(id: centralBodyID) ?? OrbitalBodyCatalog.earth
        return try AstrodynamicsManeuverPlanner.planHohmannTransfer(
            initialRadiusMeters: body.equatorialRadiusMeters + initialAltitudeMeters,
            targetRadiusMeters: body.equatorialRadiusMeters + targetAltitudeMeters,
            gravitationalParameterMu: body.gravitationalParameterMu
        )
    }

    /// 【业务意图】：透传双椭圆转移与霍曼对比计算。
    /// 【边界条件】：同 `AstrodynamicsManeuverPlanner.planBiEllipticTransfer`。
    /// 【副作用说明】：无。
    public func planBiEllipticTransfer(
        initialAltitudeMeters: Double,
        targetAltitudeMeters: Double,
        intermediateAltitudeMeters: Double,
        centralBodyID: String = "earth"
    ) throws -> BiEllipticTransferPlan {
        let body = OrbitalBodyCatalog.body(id: centralBodyID) ?? OrbitalBodyCatalog.earth
        return try AstrodynamicsManeuverPlanner.planBiEllipticTransfer(
            initialRadiusMeters: body.equatorialRadiusMeters + initialAltitudeMeters,
            targetRadiusMeters: body.equatorialRadiusMeters + targetAltitudeMeters,
            intermediateApoapsisRadiusMeters: body.equatorialRadiusMeters + intermediateAltitudeMeters,
            gravitationalParameterMu: body.gravitationalParameterMu
        )
    }

    /// 【业务意图】：透传计算 CR3BP 拉格朗日有效势能网格及五个平衡点（支持地月与日地系统）。
    /// 【边界条件】：默认采用 `64×64` 平衡分辨率。
    /// 【副作用说明】：无。
    public func computeLagrangeField(
        system: LagrangeSystemSpec = .earthMoon,
        gridResolution: Int = 64
    ) -> LagrangePotentialFieldGrid {
        LagrangePotentialAnalyzer.samplePotentialField(
            system: system,
            columns: gridResolution,
            rows: gridResolution
        )
    }

    /// 【业务意图】：透传计算开普勒速度正交分量分解（径向/横向/顺行速率及当地圆轨/逃逸速度比率）。
    /// 【边界条件】：同 `KeplerSolver.decomposeVelocity`。
    /// 【副作用说明】：无。
    public func decomposeVelocity(sample: OrbitalTrajectorySample, mu: Double) -> OrbitalVelocityDecomposition {
        let state = OrbitalStateVector(
            positionMeters: sample.positionMeters,
            velocityMetersPerSecond: sample.velocityMetersPerSecond,
            gravitationalParameterMu: mu
        )
        return KeplerSolver.decomposeVelocity(state: state)
    }

    /// 【业务意图】：验证故障排查结果但不触发总线事件与触觉反馈（适合纯计算断言）。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public func evaluateFaultDiagnostic(
        scenario: OrbitalFaultScenario,
        selectedOptionIndex: Int,
        proposedCorrectedValue: Double? = nil
    ) -> FaultDiagnosticEvaluation {
        OrbitalFaultVerifier.evaluateDiagnostic(
            scenario: scenario,
            selectedOptionIndex: selectedOptionIndex,
            proposedCorrectedValue: proposedCorrectedValue
        )
    }

    // MARK: - 迪米特法则统一透传计算入口（解除视图层与底层求解器直连）

    /// 标准近地圆轨入轨基准速率需求（$\mathrm{m/s}$）。
    public var nominalLeoAscentDeltaVRequirement: Double {
        TsiolkovskyAndEnergyAnalyzer.nominalLeoAscentDeltaVRequirement
    }

    /// 【业务意图】：计算多级火箭推进剂预算与各分级质量比分析，供火箭控制台实时展示。
    /// 【边界条件】：同 `TsiolkovskyAndEnergyAnalyzer.analyzeStaging`。
    /// 【副作用说明】：纯计算函数。
    public func analyzeStaging(budget: RocketMissionBudget) -> RocketStagingAnalysis {
        TsiolkovskyAndEnergyAnalyzer.analyzeStaging(budget: budget)
    }

    /// 【业务意图】：求解两级火箭最优级间质量比配分方案。
    /// 【边界条件】：目标速率与载荷质量需为正，非法参数向上抛出领域错误。
    /// 【副作用说明】：纯计算函数。
    public func optimizeTwoStageDesign(
        payloadMassKg: Double,
        targetDeltaVMetersPerSec: Double
    ) throws -> OptimalTwoStageDesign {
        try TsiolkovskyAndEnergyAnalyzer.optimizeTwoStageDesign(
            payloadMassKg: payloadMassKg,
            targetDeltaVMetersPerSec: targetDeltaVMetersPerSec
        )
    }

    /// 【业务意图】：在指定载荷质量区间内扫描齐奥尔科夫斯基总起飞质量与 $\Delta v$ 敏感度曲线。
    /// 【边界条件】：样本数至少 2 点。
    /// 【副作用说明】：纯计算函数。
    public func sweepPayloadSensitivity(
        baseBudget: RocketMissionBudget,
        payloadMassRangeKg: ClosedRange<Double>,
        sampleCount: Int = 20
    ) -> [PayloadSensitivityPoint] {
        TsiolkovskyAndEnergyAnalyzer.sweepPayloadSensitivity(
            baseBudget: baseBudget,
            payloadMassRangeKg: payloadMassRangeKg,
            sampleCount: sampleCount
        )
    }

    /// 【业务意图】：根据大气稀薄模型评估低轨航天器自然衰减再入寿命曲线。
    /// 【边界条件】：起始高度自动钳制在再入界线之上。
    /// 【副作用说明】：纯计算函数。
    public func estimateCircularOrbitLifetime(
        initialAltitudeMeters: Double,
        ballisticCoefficientM2PerKg: Double = 0.022,
        reentryAltitudeMeters: Double = 100_000.0,
        maxHorizonDays: Double = 3_650.0,
        centralBodyRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        gravitationalParameterMu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) -> OrbitalDecayLifetimeReport {
        OrbitalDecayLifetimeAnalyzer.estimateCircularOrbitLifetime(
            initialAltitudeMeters: initialAltitudeMeters,
            ballisticCoefficientM2PerKg: ballisticCoefficientM2PerKg,
            reentryAltitudeMeters: reentryAltitudeMeters,
            maxHorizonDays: maxHorizonDays,
            centralBodyRadiusMeters: centralBodyRadiusMeters,
            gravitationalParameterMu: gravitationalParameterMu
        )
    }

    /// 【业务意图】：联合优化转移变轨与倾角变更脉冲分布方案。
    /// 【边界条件】：半径与引力度量参数需有效。
    /// 【副作用说明】：纯计算函数。
    public func optimizeCombinedTransferAndPlaneChange(
        initialRadiusMeters: Double,
        targetRadiusMeters: Double,
        inclinationChangeRad: Double,
        biEllipticApoapsisMultiplier: Double? = 3.5,
        gravitationalParameterMu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> CombinedPlaneChangeOptimization {
        try AstrodynamicsManeuverPlanner.optimizeCombinedTransferAndPlaneChange(
            initialRadiusMeters: initialRadiusMeters,
            targetRadiusMeters: targetRadiusMeters,
            inclinationChangeRad: inclinationChangeRad,
            biEllipticApoapsisMultiplier: biEllipticApoapsisMultiplier,
            gravitationalParameterMu: gravitationalParameterMu
        )
    }

    /// 【业务意图】：规划共面调相交会轨道及追赶圈数冲量表。
    /// 【边界条件】：半径、引力系数为正值。
    /// 【副作用说明】：纯计算函数。
    public func planPhasingRendezvous(
        orbitRadiusMeters: Double,
        targetLeadAngleRad: Double,
        phasingOrbitsCount: Int = 1,
        centralBodyRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        gravitationalParameterMu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> PhasingRendezvousPlan {
        try AstrodynamicsManeuverPlanner.planPhasingRendezvous(
            orbitRadiusMeters: orbitRadiusMeters,
            targetLeadAngleRad: targetLeadAngleRad,
            phasingOrbitsCount: phasingOrbitsCount,
            centralBodyRadiusMeters: centralBodyRadiusMeters,
            gravitationalParameterMu: gravitationalParameterMu
        )
    }

    /// 【业务意图】：生成双椭圆转移相对霍曼转移的总 $\Delta v$ 盈亏平衡扫描样本点列。
    /// 【边界条件】：半径比率需大于 `1.0`。
    /// 【副作用说明】：纯计算函数。
    public func sweepBiEllipticVsHohmann(
        initialRadiusMeters: Double,
        targetRadiusRatios: [Double],
        intermediateMultiplierOverTarget: Double = 2.0,
        gravitationalParameterMu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> [BiEllipticBreakevenPoint] {
        try AstrodynamicsManeuverPlanner.sweepBiEllipticVsHohmann(
            initialRadiusMeters: initialRadiusMeters,
            targetRadiusRatios: targetRadiusRatios,
            intermediateMultiplierOverTarget: intermediateMultiplierOverTarget,
            gravitationalParameterMu: gravitationalParameterMu
        )
    }

    /// 【业务意图】：分析不同引力势阱深度下的奥伯特动能放大效应。
    /// 【边界条件】：同 `AstrodynamicsManeuverPlanner.analyzeOberthEffect`。
    /// 【副作用说明】：纯计算函数。
    public func analyzeOberthEffect(
        deepWellRadiusMeters: Double,
        highAltitudeRadiusMeters: Double,
        burnDeltaVMetersPerSec: Double,
        initialPeriapsisSpeedOverride: Double? = nil,
        centralBodyRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        gravitationalParameterMu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) throws -> OberthEffectAnalysis {
        try AstrodynamicsManeuverPlanner.analyzeOberthEffect(
            deepWellRadiusMeters: deepWellRadiusMeters,
            highAltitudeRadiusMeters: highAltitudeRadiusMeters,
            burnDeltaVMetersPerSec: burnDeltaVMetersPerSec,
            initialPeriapsisSpeedOverride: initialPeriapsisSpeedOverride,
            centralBodyRadiusMeters: centralBodyRadiusMeters,
            gravitationalParameterMu: gravitationalParameterMu
        )
    }

    /// 【业务意图】：采样一定高度区间内的奥伯特效率增幅响应曲线。
    /// 【边界条件】：样本数至少 2 点。
    /// 【副作用说明】：纯计算函数。
    public func sampleOberthCurve(
        minRadiusMeters: Double,
        maxRadiusMeters: Double,
        burnDeltaVMetersPerSec: Double,
        sampleCount: Int = 24,
        centralBodyRadiusMeters: Double = AstronomicalConstants.earthEquatorialRadiusMeters,
        gravitationalParameterMu: Double = AstronomicalConstants.earthGravitationalParameterMu
    ) -> [OberthAltitudeSample] {
        AstrodynamicsManeuverPlanner.sampleOberthCurve(
            minRadiusMeters: minRadiusMeters,
            maxRadiusMeters: maxRadiusMeters,
            burnDeltaVMetersPerSec: burnDeltaVMetersPerSec,
            sampleCount: sampleCount,
            centralBodyRadiusMeters: centralBodyRadiusMeters,
            gravitationalParameterMu: gravitationalParameterMu
        )
    }

    /// 【业务意图】：规划行星际霍曼转移发射窗口、特征能量 $C_3$ 与会合周期。
    /// 【边界条件】：起始和抵达行星必须为不同日心轨道天体。
    /// 【副作用说明】：纯计算函数。
    public func planInterplanetaryWindow(
        departureBody: OrbitalBody,
        arrivalBody: OrbitalBody,
        departureParkingAltitudeMeters: Double = 250_000.0,
        arrivalCapturePeriapsisAltitudeMeters: Double = 300_000.0,
        captureTargetEccentricity: Double = 0.0
    ) throws -> InterplanetaryLaunchWindow {
        try AstrodynamicsManeuverPlanner.planInterplanetaryWindow(
            departureBody: departureBody,
            arrivalBody: arrivalBody,
            departureParkingAltitudeMeters: departureParkingAltitudeMeters,
            arrivalCapturePeriapsisAltitudeMeters: arrivalCapturePeriapsisAltitudeMeters,
            captureTargetEccentricity: captureTargetEccentricity
        )
    }

    /// 【业务意图】：评估无动力行星引力弹弓飞越偏转角及日心速率增益。
    /// 【边界条件】：来流双曲超速必须大于 `10 m/s`。
    /// 【副作用说明】：纯计算函数。
    public func analyzeGravityAssist(
        flybyBody: OrbitalBody,
        periapsisAltitudeMeters: Double,
        planetHeliocentricVelocityMetersPerSec: Vector3D,
        incomingHeliocentricVelocityMetersPerSec: Vector3D,
        assistSide: GravityAssistSide = .trailingAccelerate
    ) throws -> GravityAssistResult {
        try AstrodynamicsManeuverPlanner.analyzeGravityAssist(
            flybyBody: flybyBody,
            periapsisAltitudeMeters: periapsisAltitudeMeters,
            planetHeliocentricVelocityMetersPerSec: planetHeliocentricVelocityMetersPerSec,
            incomingHeliocentricVelocityMetersPerSec: incomingHeliocentricVelocityMetersPerSec,
            assistSide: assistSide
        )
    }

    /// 【业务意图】：求解通用变量兰伯特边界边值转移问题。
    /// 【边界条件】：半径、飞行时间与引力常数为正。
    /// 【副作用说明】：纯计算函数。
    public func solveLambertUniversal(
        initialPositionMeters: Vector3D,
        finalPositionMeters: Vector3D,
        timeOfFlightSeconds: Double,
        gravitationalParameterMu: Double = AstronomicalConstants.earthGravitationalParameterMu,
        isRetrograde: Bool = false
    ) throws -> LambertTransferSolution {
        try KeplerSolver.solveLambertUniversal(
            initialPositionMeters: initialPositionMeters,
            finalPositionMeters: finalPositionMeters,
            timeOfFlightSeconds: timeOfFlightSeconds,
            gravitationalParameterMu: gravitationalParameterMu,
            isRetrograde: isRetrograde
        )
    }

    /// 【业务意图】：使用 Marching Squares 从拉格朗日有效势网格中提取指定雅可比能级的零速度曲线轮廓。
    /// 【边界条件】：网格点数不足 `2×2` 时返回空线段集。
    /// 【副作用说明】：纯几何等值线抽取，隔离界面模型层对核心 `LagrangePotentialAnalyzer` 的直接依赖。
    public nonisolated func extractLagrangeZeroVelocityContours(
        grid: LagrangePotentialFieldGrid,
        jacobiLevelCJ targetCJ: Double
    ) -> [LagrangeContourSegment] {
        LagrangePotentialAnalyzer.extractZeroVelocityContours(
            grid: grid,
            jacobiLevelCJ: targetCJ
        )
    }

    /// 【业务意图】：基于主天体质量和半径及伴星体密度，评估刚体制（`1.26x`）与流体制（`2.44x`）洛希潮汐碎裂极限。
    /// 【边界条件】：天体平均密度和伴星密度安全钳制在 `[0.3, 12.0]` / `[0.3, 8.0] g/cm³`。
    /// 【副作用说明】：纯物理算式求值。
    public nonisolated func evaluateRocheLimitBalance(
        primaryMassKg: Double,
        primaryRadiusMeters: Double,
        periapsisRadiusMeters: Double,
        satelliteDensityGPerCm3: Double
    ) -> (
        primaryDensityGPerCm3: Double,
        clampedSatelliteDensityGPerCm3: Double,
        rigidRocheMultiple: Double,
        fluidRocheMultiple: Double,
        currentPeriapsisMultiple: Double
    ) {
        let safeRadius = max(1_000.0, primaryRadiusMeters)
        let volume = (4.0 / 3.0) * Double.pi * pow(safeRadius, 3.0)
        let rhoPrimary = min(12.0, max(0.3, (primaryMassKg / volume) / 1_000.0))
        let rhoSat = min(8.0, max(0.3, satelliteDensityGPerCm3))
        let densityCubeRoot = cbrt(rhoPrimary / rhoSat)
        let rigid = 1.26 * densityCubeRoot
        let fluid = 2.44 * densityCubeRoot
        let periMultiple = periapsisRadiusMeters / safeRadius
        return (
            primaryDensityGPerCm3: rhoPrimary,
            clampedSatelliteDensityGPerCm3: rhoSat,
            rigidRocheMultiple: rigid,
            fluidRocheMultiple: fluid,
            currentPeriapsisMultiple: periMultiple
        )
    }

    /// 【业务意图】：对兰伯特转移轨道进行弧长离散采样并生成矢量端点序列。
    /// 【边界条件】：同 `KeplerSolver.orbitalElements(from:)` 与 `sampleConicCurve`。
    /// 【副作用说明】：纯计算函数。
    public func sampleLambertArc(
        initialPositionMeters: Vector3D,
        finalPositionMeters: Vector3D,
        departureVelocityMetersPerSec: Vector3D,
        gravitationalParameterMu: Double,
        sampleCount: Int = 65
    ) -> [Vector3D] {
        let initialState = OrbitalStateVector(
            positionMeters: initialPositionMeters,
            velocityMetersPerSecond: departureVelocityMetersPerSec,
            epochJulianDate: AstronomicalConstants.j2000JulianDate,
            gravitationalParameterMu: gravitationalParameterMu
        )
        do {
            let elements = try KeplerSolver.orbitalElements(from: initialState)
            let startVec = initialPositionMeters.normalized
            let endVec = finalPositionMeters.normalized
            let startTheta = atan2(startVec.y, startVec.x)
            var sweepAngle = atan2(endVec.y, endVec.x) - startTheta
            if sweepAngle < 0.0 {
                sweepAngle += AngleHelper.twoPi
            }
            let hSign = (initialPositionMeters.cross(departureVelocityMetersPerSec)).z >= 0.0 ? 1.0 : -1.0
            if hSign < 0.0 {
                sweepAngle = -(AngleHelper.twoPi - sweepAngle)
            }
            let p = elements.semiLatusRectumMeters
            let e = elements.eccentricity
            let omega = elements.argumentOfPeriapsisRad + elements.longitudeOfAscendingNodeRad
            var pts: [Vector3D] = []
            let count = max(8, sampleCount)
            pts.reserveCapacity(count)
            for idx in 0..<count {
                let frac = Double(idx) / Double(count - 1)
                let phi = startTheta + sweepAngle * frac
                let r = p / max(0.08, 1.0 + e * cos(phi - omega))
                pts.append(Vector3D(x: r * cos(phi), y: r * sin(phi), z: 0.0))
            }
            return pts
        } catch {
            return []
        }
    }

    /// 【业务意图】：将开普勒六根数离散采样为二维/三维圆锥参考曲线点列。
    /// 【边界条件】：半通径需为正值。
    /// 【副作用说明】：纯计算函数。
    public func sampleConicCurve(
        from elements: OrbitalElements,
        sampleCount: Int = 180
    ) throws -> [OrbitalConicPoint] {
        try KeplerSolver.sampleConicCurve(from: elements, sampleCount: sampleCount)
    }

    /// 【业务意图】：在给定轨道故障场景下对比健康基线与被注入故障后的轨迹偏差并生成症状摘要。
    /// 【边界条件】：透传求解器奇异或退化异常。
    /// 【副作用说明】：纯计算函数。
    public func simulateNominalVsFaulty(
        profile: MissionProfile,
        scenario: OrbitalFaultScenario,
        stepSizeSeconds: Double = 30.0
    ) throws -> (
        nominalSamples: [OrbitalTrajectorySample],
        faultySamples: [OrbitalTrajectorySample],
        discrepancySummary: String
    ) {
        try OrbitalFaultVerifier.simulateNominalVsFaulty(
            profile: profile,
            scenario: scenario,
            stepSizeSeconds: stepSizeSeconds,
            integratorRegistry: integratorRegistry
        )
    }

    // MARK: - Asynchronous Orchestration (Bus + Persistence + Sensory)

    /// 【业务意图】：向任务档案添加或更新机动节点、重运行仿真、发布领域事件并联动引擎点火触觉与声学泛音反馈。
    /// 【边界条件】：机动节点无效或预算超支时抛出错误，不广播成功事件。
    /// 【副作用说明】：向 `DomainEventBus` 发布事件，触发 `TactileEngineProtocol` 与 `AcousticSynthProtocol`。
    public func applyManeuverAndSimulate(
        node: ManeuverBurnNode,
        to profile: MissionProfile,
        stepSizeSeconds: Double? = nil,
        enforceDeltaVBudget: Bool = false
    ) async throws -> OrbitalSimulationResult {
        var updatedProfile = profile
        if let existingIdx = updatedProfile.burnNodes.firstIndex(where: { $0.id == node.id }) {
            updatedProfile.burnNodes[existingIdx] = node
        } else {
            updatedProfile.burnNodes.append(node)
        }
        updatedProfile.burnNodes.sort { $0.triggerEpochSeconds < $1.triggerEpochSeconds }

        let result = try simulateMission(
            updatedProfile,
            stepSizeSeconds: stepSizeSeconds,
            enforceDeltaVBudget: enforceDeltaVBudget
        )

        let dv = node.totalDeltaVMetersPerSec
        let intensity = min(1.0, max(0.2, dv / 3_500.0))

        await eventBus.publish(
            .orbitalBurnExecuted(
                missionID: updatedProfile.id,
                nodeID: node.id,
                deltaVMetersPerSecond: dv,
                resultingEccentricity: result.telemetryAtEnd.eccentricity
            ),
            source: "OrbitalSimulationFacade"
        )

        await tactileEngine.playCue(.orbitalBurnImpulse, intensity: intensity)
        await acousticSynth.playHarmonicCue(
            .thrusterBurn,
            frequencyHz: 110.0 + min(220.0, dv * 0.04),
            amplitude: min(0.75, 0.25 + intensity * 0.45)
        )

        return result
    }

    /// 【业务意图】：切换参考天体或任务预设，计算新基线轨迹并向总线广播 `orbitalBodySelected` 事件及游标卡尺反馈。
    /// 【边界条件】：未匹配的天体编号安全回退地球参考系。
    /// 【副作用说明】：广播领域事件与轻触觉滴答声。
    public func selectCentralBodyAndSimulate(
        bodyID: String,
        workbenchState: OrbitalWorkbenchState
    ) async throws -> (updatedState: OrbitalWorkbenchState, result: OrbitalSimulationResult) {
        let body = OrbitalBodyCatalog.body(id: bodyID) ?? OrbitalBodyCatalog.earth
        var updatedState = workbenchState
        updatedState.selectedBodyID = body.id
        updatedState.missionProfile.centralBodyID = body.id

        // 若所选目标拥有专属父星或轨道参数且原轨道比相差过大，按该目标轨道重构演示基线
        if body.id == OrbitalBodyCatalog.iss.id || body.id == OrbitalBodyCatalog.gps.id || body.id == OrbitalBodyCatalog.geostationary.id {
            updatedState.missionProfile.centralBodyID = "earth"
            updatedState.missionProfile.initialElements = body.nominalElements
            updatedState.missionProfile.simulationDurationSeconds = body.nominalElements.orbitalPeriodSeconds ?? 7_200.0
        } else if body.id == OrbitalBodyCatalog.moon.id {
            updatedState.missionProfile.centralBodyID = "earth"
            updatedState.missionProfile.initialElements = body.nominalElements
            updatedState.missionProfile.simulationDurationSeconds = body.nominalElements.orbitalPeriodSeconds ?? 2_360_000.0
        } else if body.id == OrbitalBodyCatalog.mars.id || body.id == OrbitalBodyCatalog.venus.id || body.id == OrbitalBodyCatalog.jupiter.id || body.id == OrbitalBodyCatalog.earth.id {
            if body.id != "earth" {
                updatedState.missionProfile.centralBodyID = "sun"
                updatedState.missionProfile.initialElements = body.nominalElements
                updatedState.missionProfile.simulationDurationSeconds = (body.nominalElements.orbitalPeriodSeconds ?? 31_557_600.0) * 0.5
            }
        }

        let simResult = try simulateMission(updatedState.missionProfile)
        let apo = simResult.telemetryAtEnd.apoapsisAltitudeMeters ?? simResult.telemetryAtEnd.altitudeMeters
        let peri = simResult.telemetryAtEnd.periapsisAltitudeMeters

        await eventBus.publish(
            .orbitalBodySelected(
                bodyID: body.id,
                apoapsisMeters: apo,
                periapsisMeters: peri
            ),
            source: "OrbitalSimulationFacade"
        )
        await tactileEngine.playCue(.vernierSnapDetent, intensity: 0.6)
        await acousticSynth.playHarmonicCue(.caliperTick, frequencyHz: 880.0, amplitude: 0.35)

        return (updatedState, simResult)
    }

    /// 【业务意图】：验证第 2 阶段交互仿真目标谓词并在达成时向事件总线发布认证事件与锁定反馈。
    /// 【边界条件】：仅在 `passed == true` 时触发庆祝广播；未达成返回指导性反馈。
    /// 【副作用说明】：可发布 `feynmanSimulationPredicateVerified` 事件与触觉/声学提示。
    public func verifySimulationGoalAndPublish(
        lessonID: String,
        verificationKind: SimulationVerificationKind,
        simulationResult: OrbitalSimulationResult,
        explorationRunCount: Int = 1
    ) async -> SimulationVerificationResult {
        let evaluation = evaluateSimulationPredicate(
            verificationKind,
            simulationResult: simulationResult,
            explorationRunCount: explorationRunCount
        )

        if evaluation.passed {
            await eventBus.publish(
                .feynmanSimulationPredicateVerified(
                    lessonID: lessonID,
                    moduleRaw: FeynmanModuleKind.keplerianOrbits.rawValue
                ),
                source: "OrbitalSimulationFacade"
            )
            await tactileEngine.playCue(.predicateLockConfirm, intensity: 0.85)
            await acousticSynth.playHarmonicCue(.focusHarmonic, frequencyHz: 660.0, amplitude: 0.5)
        }
        return evaluation
    }

    /// 【业务意图】：校验第 3 阶段故障验尸作答，并联动总线 `faultProbeResolved` 事件及成功/警示感官波形。
    /// 【边界条件】：无论成败均通过时钟 `clock` 记录耗时参数。
    /// 【副作用说明】：发布总线事件并触发触觉和声音反馈。
    public func verifyFaultDiagnosticAndPublish(
        lessonID: String,
        scenario: OrbitalFaultScenario,
        selectedOptionIndex: Int,
        proposedCorrectedValue: Double? = nil,
        attemptsCount: Int = 1,
        startedAt: Date? = nil
    ) async -> FaultDiagnosticEvaluation {
        let evaluation = evaluateFaultDiagnostic(
            scenario: scenario,
            selectedOptionIndex: selectedOptionIndex,
            proposedCorrectedValue: proposedCorrectedValue
        )
        let elapsed = startedAt.map { max(0.0, clock.elapsedSeconds(since: $0)) } ?? 0.0

        if evaluation.isResolved {
            await eventBus.publish(
                .faultProbeResolved(
                    lessonID: lessonID,
                    faultID: scenario.id,
                    attempts: max(1, attemptsCount),
                    elapsedSeconds: elapsed
                ),
                source: "OrbitalSimulationFacade"
            )
            await tactileEngine.playCue(.predicateLockConfirm, intensity: 0.9)
            await acousticSynth.playHarmonicCue(.focusHarmonic, frequencyHz: 784.0, amplitude: 0.55)
        } else {
            await tactileEngine.playCue(.faultHazardPulse, intensity: 0.8)
            await acousticSynth.playHarmonicCue(.faultChime, frequencyHz: 293.66, amplitude: 0.5)
        }

        return evaluation
    }

    /// 【业务意图】：将轨道工作台当前状态原子化保存至持久化切面。
    /// 【边界条件】：透传仓库写入错误。
    /// 【副作用说明】：调用 `DraftPersisting.saveOrbitalWorkbenchState`。
    public func saveWorkbenchState(_ state: OrbitalWorkbenchState) async throws {
        try await draftPersistence.saveOrbitalWorkbenchState(state)
    }

    /// 【业务意图】：从持久化切面恢复上一次保存的轨道工作台状态；若尚无记录则按预设 ISS 轨道构造默认初始状态。
    /// 【边界条件】：透传仓库读取异常（如文件损坏）。
    /// 【副作用说明】：读取持久化记录。
    public func loadOrCreateInitialWorkbenchState() async throws -> OrbitalWorkbenchState {
        if let saved = try await draftPersistence.loadOrbitalWorkbenchState() {
            return saved
        }
        return OrbitalWorkbenchState(
            selectedBodyID: "earth",
            missionProfile: MissionCatalogPresets.issLowEarthOrbit.profile,
            scrubberFraction: 0.25,
            showVelocityVectors: true,
            showApsisCalipers: true,
            showEnergyDiagnostics: false,
            activeFaultID: nil
        )
    }

    // MARK: - Private Lookup Helpers

    private func sampleNearest(
        in samples: [OrbitalTrajectorySample],
        targetElapsedSeconds target: Double
    ) -> OrbitalTrajectorySample {
        guard samples.count > 1 else { return samples[0] }
        var low = 0
        var high = samples.count - 1
        while low < high {
            let mid = (low + high) / 2
            if samples[mid].elapsedSeconds < target {
                low = mid + 1
            } else {
                high = mid
            }
        }
        if low == 0 { return samples[0] }
        let prev = samples[low - 1]
        let curr = samples[low]
        return abs(target - prev.elapsedSeconds) <= abs(curr.elapsedSeconds - target) ? prev : curr
    }
}
