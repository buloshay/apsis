import Foundation
import XCTest
@testable import Apsis

/// 【职责说明】：验证 Apsis 轨道天体力学与航天机动计算引擎（开普勒求解器、辛几何积分、变轨优化、拉格朗日平衡点与多级火箭齐奥尔科夫斯基预算）的物理准确性。
/// 【设计模式】：XCTest 物理仿真数值验证套件。
/// 【设计原则】：遵循单一职责原则(SRP)与高紧缩数值误差门限规范。
final class OrbitalEngineTests: XCTestCase {

    // MARK: - 1. KeplerSolver 全圆锥曲线求解、状态往返、等面积扇区与 Lambert 问题

    /// 【业务意图】：验证 `KeplerSolver` 在椭圆（$0 \le e < 1$）、抛物线（$e = 1$）与双曲线（$e > 1$）三大圆锥曲线下的方程残差均严控于 `1e-12` 以内。
    /// 【边界条件】：覆盖正圆、高偏心率莫尔尼亚/月球自由返回轨道（$e = 0.967$）以及双曲线逃逸正负平近点角区段。
    /// 【副作用说明】：纯数学无状态测试。
    func testKeplerSolverConicRegimeResidualsWithinTolerance() throws {
        // 1) 椭圆开普勒方程 E - e*sin(E) - M = 0
        let ellipticalEccentricities = [0.0, 0.25, 0.74, 0.9673]
        let ellipticalMeanAnomalies = stride(from: -Double.pi, through: 2.0 * Double.pi, by: 0.41)
        for ecc in ellipticalEccentricities {
            for meanAnomaly in ellipticalMeanAnomalies {
                let solution = try KeplerSolver.solveEllipticalAnomaly(
                    meanAnomalyRad: meanAnomaly,
                    eccentricity: ecc
                )
                let expectedRegime: ConicOrbitRegime = (ecc < 1e-12) ? .circular : .elliptical
                XCTAssertEqual(solution.regime, expectedRegime)
                XCTAssertLessThan(solution.residualError, 1e-12)
                let eccentricAnomaly = solution.eccentricOrHyperbolicAnomalyRad
                let equationCheck = abs(eccentricAnomaly - ecc * sin(eccentricAnomaly) - solution.meanAnomalyRad)
                XCTAssertLessThan(equationCheck, 1e-12)

                let wrappedM = AngleHelper.wrapZeroToTwoPi(meanAnomaly)
                let roundTripM = KeplerSolver.trueToMeanAnomaly(
                    trueAnomalyRad: solution.trueAnomalyRad,
                    eccentricity: ecc
                )
                let angularDelta = abs(AngleHelper.wrapMinusPiToPi(roundTripM - wrappedM))
                XCTAssertLessThan(angularDelta, 1e-12)
            }
        }

        // 2) 抛物线 Barker 方程 D + D^3/3 - 2*Mp = 0
        for barkerMean in [-6.5, -1.2, 0.0, 0.75, 4.8, 12.0] {
            let parabolic = try KeplerSolver.solveParabolicBarker(barkerMeanAnomaly: barkerMean)
            XCTAssertEqual(parabolic.regime, .parabolic)
            XCTAssertLessThan(parabolic.residualError, 1e-12)
            let d = parabolic.eccentricOrHyperbolicAnomalyRad
            XCTAssertEqual(d + (d * d * d) / 3.0, 2.0 * barkerMean, accuracy: 1e-12)

            let unified = try KeplerSolver.solveAnomaly(meanAnomalyRad: barkerMean, eccentricity: 1.0)
            XCTAssertEqual(unified.regime, .parabolic)
            XCTAssertLessThan(unified.residualError, 1e-12)
        }

        // 3) 双曲线开普勒方程 e*sinh(H) - H - Mh = 0
        for ecc in [1.12, 1.45, 3.2] {
            for mh in [-12.0, -2.5, 0.0, 1.7, 9.4] {
                let hyperbolic = try KeplerSolver.solveHyperbolicAnomaly(
                    meanAnomalyRad: mh,
                    eccentricity: ecc
                )
                XCTAssertEqual(hyperbolic.regime, .hyperbolic)
                XCTAssertLessThan(hyperbolic.residualError, 1e-12)
                let h = hyperbolic.eccentricOrHyperbolicAnomalyRad
                XCTAssertEqual(ecc * sinh(h) - h, mh, accuracy: 1e-12)

                let unified = try KeplerSolver.solveAnomaly(meanAnomalyRad: mh, eccentricity: ecc)
                XCTAssertEqual(unified.regime, .hyperbolic)
                XCTAssertLessThan(unified.residualError, 1e-12)
            }
        }
    }

    /// 【业务意图】：验证开普勒六根数与惯性系三维状态矢量的双向无损转换（`stateVector` <-> `orbitalElements`）、等面积面积守恒以及通用 Lambert 求解器精度。
    /// 【边界条件】：同时检验倾斜三维椭圆轨与高偏心率双曲线轨的状态双向还原误差与时间平移一致性。
    /// 【副作用说明】：纯计算函数测试。
    func testKeplerStateRoundTripEqualAreaAndLambertSolver() throws {
        let earthMu = AstronomicalConstants.earthGravitationalParameterMu
        let referenceElements = OrbitalElements(
            semiMajorAxisMeters: 26_561_760.0,
            eccentricity: 0.74,
            inclinationRad: AngleHelper.degreesToRadians(63.434_9),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(112.5),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(270.0),
            meanAnomalyAtEpochRad: AngleHelper.degreesToRadians(42.0),
            gravitationalParameterMu: earthMu
        )

        let stateAtEpoch = try KeplerSolver.stateVector(from: referenceElements, atElapsedSeconds: 0.0)
        let recoveredAtEpoch = try KeplerSolver.orbitalElements(from: stateAtEpoch)
        XCTAssertEqual(recoveredAtEpoch.semiMajorAxisMeters, referenceElements.semiMajorAxisMeters, accuracy: 1e-5)
        XCTAssertEqual(recoveredAtEpoch.eccentricity, referenceElements.eccentricity, accuracy: 1e-11)
        XCTAssertEqual(recoveredAtEpoch.inclinationRad, referenceElements.inclinationRad, accuracy: 1e-11)
        XCTAssertEqual(
            AngleHelper.wrapMinusPiToPi(recoveredAtEpoch.longitudeOfAscendingNodeRad - referenceElements.longitudeOfAscendingNodeRad),
            0.0,
            accuracy: 1e-11
        )
        XCTAssertEqual(
            AngleHelper.wrapMinusPiToPi(recoveredAtEpoch.argumentOfPeriapsisRad - referenceElements.argumentOfPeriapsisRad),
            0.0,
            accuracy: 1e-11
        )

        // 前进四分之一轨道周期后再次转换并比对状态矢量与普适变量传播结果
        let period = try XCTUnwrap(referenceElements.orbitalPeriodSeconds)
        let dt = 0.25 * period
        let stateQuarter = try KeplerSolver.stateVector(from: referenceElements, atElapsedSeconds: dt)
        let stateUniversal = try KeplerSolver.propagateUniversalVariable(state: stateAtEpoch, deltaTimeSeconds: dt)
        XCTAssertEqual((stateQuarter.positionMeters - stateUniversal.positionMeters).magnitude, 0.0, accuracy: 1e-4)
        XCTAssertEqual((stateQuarter.velocityMetersPerSecond - stateUniversal.velocityMetersPerSecond).magnitude, 0.0, accuracy: 1e-7)

        // 双曲线六根数 <-> 状态矢量往返测试
        let hyperbolicElements = OrbitalElements(
            semiMajorAxisMeters: -18_500_000.0,
            eccentricity: 1.55,
            inclinationRad: AngleHelper.degreesToRadians(28.5),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(48.0),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(75.0),
            meanAnomalyAtEpochRad: -0.6,
            gravitationalParameterMu: earthMu
        )
        let hypState = try KeplerSolver.stateVector(from: hyperbolicElements, atElapsedSeconds: 1_800.0)
        let recoveredHyp = try KeplerSolver.orbitalElements(from: hypState)
        XCTAssertEqual(recoveredHyp.semiMajorAxisMeters, hyperbolicElements.semiMajorAxisMeters, accuracy: 1e-4)
        XCTAssertEqual(recoveredHyp.eccentricity, hyperbolicElements.eccentricity, accuracy: 1e-11)

        // 验证开普勒第二定律：相同时间窗口在近地点、象限与远地点扫过的面积严格守恒
        let wedges = try KeplerSolver.equalAreaWedges(from: referenceElements, windowDurationSeconds: period / 12.0, arcSubdivisions: 1500)
        XCTAssertEqual(wedges.count, 3)
        for wedge in wedges {
            XCTAssertLessThan(wedge.areaDiscrepancyRelative, 1e-6)
        }
        let periWedge = try XCTUnwrap(wedges.first(where: { $0.isPeriapsisWindow }))
        let apoWedge = try XCTUnwrap(wedges.first(where: { $0.isApoapsisWindow }))
        let areaDiffRel = abs(periWedge.analyticalSweptAreaMeters2 - apoWedge.analyticalSweptAreaMeters2)
            / max(1.0, periWedge.analyticalSweptAreaMeters2)
        XCTAssertLessThan(areaDiffRel, 1e-10)
        XCTAssertGreaterThan(periWedge.averageSpeedMetersPerSec, apoWedge.averageSpeedMetersPerSec * 3.0)

        let fullWedges = try KeplerSolver.fullOrbitEqualAreaWedges(from: referenceElements, sectorCount: 12, arcSubdivisions: 240)
        XCTAssertEqual(fullWedges.count, 12)
        for sector in fullWedges {
            XCTAssertLessThan(sector.areaDiscrepancyRelative, 3e-5)
        }

        // Lambert 两点边值反演：从真近点角 20° 到 135° 精确恢复出发与到达三维速度矢量
        let stateStart = try KeplerSolver.stateVector(from: referenceElements, atElapsedSeconds: 1_500.0)
        let tofSeconds = 6_400.0
        let stateEnd = try KeplerSolver.stateVector(from: referenceElements, atElapsedSeconds: 1_500.0 + tofSeconds)
        let lambert = try KeplerSolver.solveLambertUniversal(
            initialPositionMeters: stateStart.positionMeters,
            finalPositionMeters: stateEnd.positionMeters,
            timeOfFlightSeconds: tofSeconds,
            gravitationalParameterMu: earthMu,
            isRetrograde: false
        )
        XCTAssertLessThan(lambert.timeResidualSeconds, 1e-7)
        XCTAssertEqual((lambert.departureVelocityMetersPerSec - stateStart.velocityMetersPerSecond).magnitude, 0.0, accuracy: 1e-3)
        XCTAssertEqual((lambert.arrivalVelocityMetersPerSec - stateEnd.velocityMetersPerSecond).magnitude, 0.0, accuracy: 1e-3)
    }

    // MARK: - 2. OrbitalIntegrators 辛几何长时能量守恒与 J2 升交点进动速率测试

    /// 【业务意图】：验证四阶吉田辛积分器（`YoshidaSymplectic4`）在多圈椭圆轨道传播下长期机械能与角动量漂移严格优于经典非辛 `RK4` 积分器。
    /// 【边界条件】：在具有中等偏心率（$e = 0.42$）的多圈高能长周期传播下固定 60 秒离散步长触发非辛耗散。
    /// 【副作用说明】：纯数值积分基准测试。
    func testYoshidaSymplectic4StrictlyOutperformsRK4OverMultiOrbitPropagation() throws {
        let elements = OrbitalElements(
            semiMajorAxisMeters: 12_000_000.0,
            eccentricity: 0.42,
            inclinationRad: AngleHelper.degreesToRadians(28.5),
            longitudeOfAscendingNodeRad: 0.0,
            argumentOfPeriapsisRad: 0.0,
            meanAnomalyAtEpochRad: 0.0,
            gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu
        )
        let initialState = try KeplerSolver.stateVector(from: elements, atElapsedSeconds: 0.0)
        let period = try XCTUnwrap(elements.orbitalPeriodSeconds)

        // 跨越 80 圈轨道以大步长放大非辛长期阻尼与保结构差异（Yoshida 振幅有界，RK4 线性单调漂移）
        let registry = OrbitalIntegratorRegistry(perturbationModel: .pureTwoBody)
        let report = try registry.benchmarkIntegrators(
            initialState: initialState,
            durationSeconds: period * 80.0,
            stepSizeSeconds: 45.0,
            kinds: [.yoshidaSymplectic4, .rk4]
        )

        let yoshida = try XCTUnwrap(report.entries.first(where: { $0.kind == .yoshidaSymplectic4 }))
        let rk4 = try XCTUnwrap(report.entries.first(where: { $0.kind == .rk4 }))

        XCTAssertTrue(yoshida.isSymplectic)
        XCTAssertFalse(rk4.isSymplectic)
        XCTAssertLessThan(
            yoshida.invariantReport.maxRelativeEnergyDrift,
            rk4.invariantReport.maxRelativeEnergyDrift
        )
        XCTAssertLessThan(
            yoshida.invariantReport.finalRelativeEnergyDrift,
            rk4.invariantReport.finalRelativeEnergyDrift
        )
        XCTAssertLessThan(
            yoshida.invariantReport.maxRelativeAngularMomentumDrift,
            rk4.invariantReport.maxRelativeAngularMomentumDrift
        )
        XCTAssertLessThan(yoshida.invariantReport.maxRelativeEnergyDrift, 1e-6)
    }

    /// 【业务意图】：验证 $J_2$ 地球扁率摄动数值积分产生的升交点长期退行/进动率与高斯摄动解析解一致，并验证太阳同步倾角设计精度的日进动率。
    /// 【边界条件】：在 $i = 51.64^\circ$ 顺行轨向西退行（$\dot{\Omega} < 0$），在太阳同步 $i \approx 98.19^\circ$ 逆行轨每年精准向东进动 $360^\circ$。
    /// 【副作用说明】：纯动力学积分校验。
    func testJ2NodalPrecessionMatchesAnalyticRateAndSunSynchronousRate() throws {
        let model = OrbitalPerturbationModel.earthJ2Only
        let elements = OrbitalElements(
            semiMajorAxisMeters: AstronomicalConstants.earthEquatorialRadiusMeters + 550_000.0,
            eccentricity: 0.002,
            inclinationRad: AngleHelper.degreesToRadians(51.64),
            longitudeOfAscendingNodeRad: AngleHelper.degreesToRadians(40.0),
            argumentOfPeriapsisRad: AngleHelper.degreesToRadians(20.0),
            meanAnomalyAtEpochRad: 0.0,
            gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu
        )
        let analyticRateRadPerSec = try XCTUnwrap(model.secularNodalPrecessionRateRadPerSec(elements: elements))
        XCTAssertLessThan(analyticRateRadPerSec, 0.0)

        let period = try XCTUnwrap(elements.orbitalPeriodSeconds)
        let propagationDuration = period * 10.0
        let initialState = try KeplerSolver.stateVector(from: elements, atElapsedSeconds: 0.0)

        let strategy = YoshidaSymplectic4IntegratorStrategy(perturbationModel: model)
        let samples = try strategy.integrateTrajectory(
            initialState: initialState,
            durationSeconds: propagationDuration,
            stepSizeSeconds: 15.0,
            centralBodyRadiusMeters: AstronomicalConstants.earthEquatorialRadiusMeters,
            burnNodes: []
        )
        let finalSample = try XCTUnwrap(samples.last)
        let finalState = OrbitalStateVector(
            positionMeters: finalSample.positionMeters,
            velocityMetersPerSecond: finalSample.velocityMetersPerSecond,
            gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu
        )
        let finalElements = try KeplerSolver.orbitalElements(from: finalState)
        let observedDeltaOmegaRad = AngleHelper.wrapMinusPiToPi(
            finalElements.longitudeOfAscendingNodeRad - elements.longitudeOfAscendingNodeRad
        )
        let expectedDeltaOmegaRad = analyticRateRadPerSec * propagationDuration

        XCTAssertLessThan(observedDeltaOmegaRad, 0.0)
        let relativeRateError = abs(observedDeltaOmegaRad - expectedDeltaOmegaRad) / max(1e-12, abs(expectedDeltaOmegaRad))
        XCTAssertLessThan(relativeRateError, 0.03)

        // 太阳同步轨道每年 360° 向东进动验证（0.9856°/day）
        let ssoSMA = AstronomicalConstants.earthEquatorialRadiusMeters + 700_000.0
        let ssoInclinationDeg = try XCTUnwrap(
            model.sunSynchronousInclinationDeg(semiMajorAxisMeters: ssoSMA, eccentricity: 0.001)
        )
        XCTAssertGreaterThan(ssoInclinationDeg, 96.0)
        let ssoElements = OrbitalElements(
            semiMajorAxisMeters: ssoSMA,
            eccentricity: 0.001,
            inclinationRad: AngleHelper.degreesToRadians(ssoInclinationDeg),
            longitudeOfAscendingNodeRad: 0.0,
            argumentOfPeriapsisRad: 0.0,
            meanAnomalyAtEpochRad: 0.0,
            gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu
        )
        let ssoRateRadPerSec = try XCTUnwrap(model.secularNodalPrecessionRateRadPerSec(elements: ssoElements))
        let ssoDegPerTropicalYear = AngleHelper.radiansToDegrees(ssoRateRadPerSec) * 86_400.0 * 365.242_19
        XCTAssertEqual(ssoDegPerTropicalYear, 360.0, accuracy: 0.05)
    }

    // MARK: - 3. AstrodynamicsManeuverPlanner & LagrangePotentialAnalyzer 测试

    /// 【业务意图】：验证 LEO 到 GEO 霍曼转移 $\Delta v$、双椭圆超越霍曼的临界半径比（11.94 / $20\times$）、调相交会逆行加速悖论、奥伯特深井放大及引力弹弓偏转角。
    /// 【边界条件】：所有机动均与解析活力公式及几何三角关系对齐。
    /// 【副作用说明】：纯计算函数测试。
    func testAstrodynamicsManeuversHohmannBiEllipticPhasingOberthAndGravityAssist() throws {
        let earthR = AstronomicalConstants.earthEquatorialRadiusMeters
        let earthMu = AstronomicalConstants.earthGravitationalParameterMu

        // 1) LEO (200 km) -> GEO 霍曼双脉冲转移
        let rLeo = earthR + 200_000.0
        let rGeo = 42_164_169.0
        let hohmann = try AstrodynamicsManeuverPlanner.planHohmannTransfer(
            initialRadiusMeters: rLeo,
            targetRadiusMeters: rGeo,
            gravitationalParameterMu: earthMu
        )
        let v1 = sqrt(earthMu / rLeo)
        let v2 = sqrt(earthMu / rGeo)
        let aT = 0.5 * (rLeo + rGeo)
        let expectedDv1 = sqrt(earthMu * (2.0 / rLeo - 1.0 / aT)) - v1
        let expectedDv2 = v2 - sqrt(earthMu * (2.0 / rGeo - 1.0 / aT))
        XCTAssertEqual(hohmann.firstBurnSignedMetersPerSec, expectedDv1, accuracy: 1e-9)
        XCTAssertEqual(hohmann.secondBurnSignedMetersPerSec, expectedDv2, accuracy: 1e-9)
        XCTAssertEqual(hohmann.totalDeltaVMetersPerSec, expectedDv1 + expectedDv2, accuracy: 1e-9)
        XCTAssertGreaterThan(hohmann.totalDeltaVMetersPerSec, 3_850.0)
        XCTAssertLessThan(hohmann.totalDeltaVMetersPerSec, 4_000.0)

        // 2) 双椭圆 vs 霍曼临界比率 11.94 及 r2/r1 = 20 优势反转验证
        XCTAssertEqual(BiEllipticTransferPlan.asymptoticCrossoverRadiusRatio, 11.938_765_475_3, accuracy: 1e-9)
        XCTAssertNil(AstrodynamicsManeuverPlanner.criticalIntermediateRatioToBeatHohmann(radiusRatioR2OverR1: 8.0))

        let ratio8BiElliptic = try AstrodynamicsManeuverPlanner.planBiEllipticTransfer(
            initialRadiusMeters: rLeo,
            targetRadiusMeters: rLeo * 8.0,
            intermediateApoapsisRadiusMeters: rLeo * 20.0,
            gravitationalParameterMu: earthMu
        )
        XCTAssertFalse(ratio8BiElliptic.beatsHohmann)

        let critical13 = AstrodynamicsManeuverPlanner.criticalIntermediateRatioToBeatHohmann(radiusRatioR2OverR1: 13.0)
        XCTAssertNotNil(critical13)

        let ratio20BiElliptic = try AstrodynamicsManeuverPlanner.planBiEllipticTransfer(
            initialRadiusMeters: rLeo,
            targetRadiusMeters: rLeo * 20.0,
            intermediateApoapsisRadiusMeters: rLeo * 40.0,
            gravitationalParameterMu: earthMu
        )
        XCTAssertTrue(ratio20BiElliptic.beatsHohmann)
        XCTAssertGreaterThan(ratio20BiElliptic.deltaVSavingsVsHohmannMetersPerSec, 0.0)
        XCTAssertLessThan(ratio20BiElliptic.totalDeltaVMetersPerSec, ratio20BiElliptic.hohmannTotalDeltaVMetersPerSec)

        // 3) 调相交会悖论：追赶前方 24° 目标必须先“逆行减速”落入周期更短的内椭圆
        let phasing = try AstrodynamicsManeuverPlanner.planPhasingRendezvous(
            orbitRadiusMeters: earthR + 400_000.0,
            targetLeadAngleRad: AngleHelper.degreesToRadians(24.0),
            phasingOrbitsCount: 2,
            centralBodyRadiusMeters: earthR,
            gravitationalParameterMu: earthMu
        )
        XCTAssertTrue(phasing.isRetrogradeFirstBurn)
        XCTAssertLessThan(phasing.firstBurnSignedMetersPerSec, 0.0)
        XCTAssertGreaterThan(phasing.secondBurnSignedMetersPerSec, 0.0)
        XCTAssertLessThan(phasing.phasingPeriodSeconds, phasing.targetPeriodSeconds)
        XCTAssertLessThan(phasing.phasingSemiMajorAxisMeters, phasing.orbitRadiusMeters)

        // 4) 奥伯特效应：深重力井高初速区施加同量级 Δv 带来远高于高轨的比动能收益
        let oberth = try AstrodynamicsManeuverPlanner.analyzeOberthEffect(
            deepWellRadiusMeters: earthR + 250_000.0,
            highAltitudeRadiusMeters: earthR + 35_786_000.0,
            burnDeltaVMetersPerSec: 3_600.0,
            gravitationalParameterMu: earthMu
        )
        XCTAssertGreaterThan(oberth.deepToHighEnergyRatio, 1.5)
        XCTAssertGreaterThan(oberth.magnificationOverFreeSpace, 2.0)
        XCTAssertGreaterThan(
            oberth.deepWellSample.specificKineticGainJoulesPerKg,
            oberth.freeSpaceBaselineEnergyJoulesPerKg
        )

        // 5) 行星引力弹弓：垂直追尾逼近木星尾部（相对速度顺向偏转对齐行星航向）加速并精确检验 δ = 2*arcsin(1/e)
        let jupiterOrbitSpeed = sqrt(AstronomicalConstants.solarGravitationalParameterMu / OrbitalBodyCatalog.jupiter.nominalElements.semiMajorAxisMeters)
        let planetVel = Vector3D(x: 0.0, y: jupiterOrbitSpeed, z: 0.0)
        let incomingVel = Vector3D(x: -7_000.0, y: jupiterOrbitSpeed - 1_500.0, z: 0.0)
        let trailingAssist = try AstrodynamicsManeuverPlanner.analyzeGravityAssist(
            flybyBody: OrbitalBodyCatalog.jupiter,
            periapsisAltitudeMeters: 350_000_000.0,
            planetHeliocentricVelocityMetersPerSec: planetVel,
            incomingHeliocentricVelocityMetersPerSec: incomingVel,
            assistSide: .trailingAccelerate
        )
        let expectedTurnRad = 2.0 * asin(1.0 / trailingAssist.flybyHyperbolicEccentricity)
        XCTAssertEqual(trailingAssist.turningAngleRad, expectedTurnRad, accuracy: 1e-12)
        XCTAssertGreaterThan(trailingAssist.heliocentricSpeedGainMetersPerSec, 0.0)

        let leadingBrake = try AstrodynamicsManeuverPlanner.analyzeGravityAssist(
            flybyBody: OrbitalBodyCatalog.jupiter,
            periapsisAltitudeMeters: 350_000_000.0,
            planetHeliocentricVelocityMetersPerSec: planetVel,
            incomingHeliocentricVelocityMetersPerSec: incomingVel,
            assistSide: .leadingDecelerate
        )
        XCTAssertLessThan(leadingBrake.heliocentricSpeedGainMetersPerSec, 0.0)
    }

    /// 【业务意图】：验证地月系统全套五个拉格朗日平衡点 $L_1 \dots L_5$ 均收敛至有效势梯度残差低于 `1e-12` 并正确区隔稳定性。
    /// 【边界条件】：验证共线点 $L_1, L_2, L_3$ 位于地月轴线上（$y = 0$）且线性不稳定；等边三角点 $L_4, L_5$ 满足 $y = \pm \sqrt{3}/2$ 且线性稳定。
    /// 【副作用说明】：纯无量纲势场求解测试。
    func testEarthMoonLagrangeEquilibriumPointsResidualsUnderTolerance() {
        let points = LagrangePotentialAnalyzer.solveEquilibriumPoints(for: .earthMoon)
        XCTAssertEqual(points.count, 5)
        XCTAssertEqual(Set(points.map(\.kind)), Set(LagrangePointKind.allCases))

        for point in points {
            XCTAssertLessThan(point.gradientResidual, 1e-12)
            switch point.kind {
            case .l1, .l2, .l3:
                XCTAssertFalse(point.isLinearlyStable)
                XCTAssertEqual(point.dimensionlessPosition.y, 0.0, accuracy: 1e-14)
            case .l4, .l5:
                XCTAssertTrue(point.isLinearlyStable)
                let expectedYAbs = sqrt(3.0) * 0.5
                XCTAssertEqual(abs(point.dimensionlessPosition.y), expectedYAbs, accuracy: 1e-12)
                XCTAssertEqual(point.dimensionlessPosition.x, 0.5 - LagrangeSystemSpec.earthMoon.massRatioMuStar, accuracy: 1e-12)
            }
        }
    }

    // MARK: - 4. TsiolkovskyAndEnergyAnalyzer、Virial 定理与全部 12 项任务预设验证

    /// 【业务意图】：验证多级运载火箭齐奥尔科夫斯基公式精确累加、闭合轨维里比 $\langle e_k \rangle / |\langle e_p \rangle| = 0.5$ 以及全套 12 个任务预设的仿真与谓词达标能力。
    /// 【边界条件】：遍历全部 `MissionCatalogPresets.allPresets` 并校验对应物理谓词与典型轨道故障判别逻辑。
    /// 【副作用说明】：在内存构造 `OrbitalSimulationFacade`（使用静默感官替身与内存仓库）。
    func testTsiolkovskyVirialAndAllTwelveMissionPresets() throws {
        // 1) 齐奥尔科夫斯基两级火箭精确验证
        let g0 = AstronomicalConstants.standardGravityMetersPerSec2
        let booster = RocketStageSpec(
            stageName: "Booster",
            dryMassKg: 24_000.0,
            propellantMassKg: 400_000.0,
            specificImpulseSeconds: 310.0,
            thrustNewtons: 7_600_000.0
        )
        let upper = RocketStageSpec(
            stageName: "Upper Stage",
            dryMassKg: 4_200.0,
            propellantMassKg: 110_000.0,
            specificImpulseSeconds: 455.0,
            thrustNewtons: 980_000.0
        )
        let payload = 5_000.0
        let budget = RocketMissionBudget(
            payloadMassKg: payload,
            stages: [booster, upper],
            gravityLossReserveFraction: 0.14
        )
        let staging = TsiolkovskyAndEnergyAnalyzer.analyzeStaging(budget: budget)

        let upperStartMass = payload + upper.dryMassKg + upper.propellantMassKg
        let upperEndMass = payload + upper.dryMassKg
        let expectedUpperDv = upper.specificImpulseSeconds * g0 * log(upperStartMass / upperEndMass)

        let boosterStartMass = upperStartMass + booster.dryMassKg + booster.propellantMassKg
        let boosterEndMass = upperStartMass + booster.dryMassKg
        let expectedBoosterDv = booster.specificImpulseSeconds * g0 * log(boosterStartMass / boosterEndMass)

        let expectedTotalIdeal = expectedBoosterDv + expectedUpperDv
        XCTAssertEqual(staging.idealTotalDeltaVMetersPerSec, expectedTotalIdeal, accuracy: 1e-7)
        XCTAssertEqual(staging.usableDeltaVMetersPerSec, expectedTotalIdeal * (1.0 - 0.14), accuracy: 1e-7)
        XCTAssertGreaterThan(staging.liftoffThrustToWeight, 1.3)
        XCTAssertTrue(staging.meetsOrbitalLaunchCriteria)

        // 2) 维里定理验证：<Ek> / |<Ep>| == 0.500
        let ellipticalOrbit = OrbitalElements(
            semiMajorAxisMeters: 16_000_000.0,
            eccentricity: 0.52,
            inclinationRad: 0.0,
            longitudeOfAscendingNodeRad: 0.0,
            argumentOfPeriapsisRad: 0.0,
            meanAnomalyAtEpochRad: 0.0,
            gravitationalParameterMu: AstronomicalConstants.earthGravitationalParameterMu
        )
        let energySummary = try OrbitalEnergyAnalyzer.analyzeEnergyCurve(from: ellipticalOrbit, sampleCount: 360)
        XCTAssertEqual(energySummary.virialTheoremRatio, 0.5, accuracy: 5e-3)
        XCTAssertLessThan(energySummary.energyRelativeVariation, 1e-11)
        XCTAssertGreaterThan(energySummary.maxKineticEnergyJoulesPerKg, energySummary.minKineticEnergyJoulesPerKg)

        // 3) 全部 12 个 MissionCatalogPresets 仿真、遥测完备性与谓词验证
        XCTAssertEqual(MissionCatalogPresets.allPresets.count, 12)
        let presetIDs = Set(MissionCatalogPresets.allPresets.map(\.id))
        XCTAssertEqual(presetIDs.count, 12)

        let facade = OrbitalSimulationFacade(
            eventBus: DomainEventBus(clock: FixedTestClock()),
            draftPersistence: InMemoryObservatoryRepository(),
            tactileEngine: SilentNoOpTactileEngine(),
            acousticSynth: SilentNoOpAcousticSynth(),
            clock: FixedTestClock()
        )

        var resultsByPresetID: [String: OrbitalSimulationResult] = [:]
        for preset in MissionCatalogPresets.allPresets {
            let result = try facade.simulateMission(
                preset.profile,
                stepSizeSeconds: preset.recommendedStepSizeSeconds,
                perturbationModel: preset.recommendedPerturbation
            )
            XCTAssertGreaterThan(result.samples.count, 10)
            XCTAssertTrue(result.telemetryAtEnd.speedMetersPerSecond.isFinite)
            XCTAssertTrue(result.telemetryAtEnd.specificEnergy.isFinite)
            if preset.profile.burnNodes.isEmpty && !preset.recommendedPerturbation.hasActivePerturbations && preset.profile.integratorKind != .rk4 {
                XCTAssertLessThan(result.invariantReport.maxRelativeEnergyDrift, 1e-4)
            }
            if preset.id == "gps_meo_12h" {
                XCTAssertLessThan(result.invariantReport.maxRelativeEnergyDrift, 1e-7)
            }
            resultsByPresetID[preset.id] = result
        }

        // 针对代表性任务预设执行仿真定量谓词检验
        let issCheck = facade.evaluateSimulationPredicate(
            .orbitalEccentricityRange(min: 0.0, max: 0.05),
            simulationResult: try XCTUnwrap(resultsByPresetID["iss_leo"])
        )
        XCTAssertTrue(issCheck.passed)

        let molniyaCheck = facade.evaluateSimulationPredicate(
            .orbitalSpeedRatio(minPeriapsisToApoapsisRatio: 3.5),
            simulationResult: try XCTUnwrap(resultsByPresetID["molniya_12h"])
        )
        XCTAssertTrue(molniyaCheck.passed)

        let hohmannGeoCheck = facade.evaluateSimulationPredicate(
            .transferTargetAltitude(targetApoapsisKm: 35_786.0, toleranceKm: 750.0),
            simulationResult: try XCTUnwrap(resultsByPresetID["hohmann_leo_to_geo"])
        )
        XCTAssertTrue(hohmannGeoCheck.passed)

        let escapeCheck = facade.evaluateSimulationPredicate(
            .orbitalEccentricityRange(min: 1.0, max: 2.0),
            simulationResult: try XCTUnwrap(resultsByPresetID["escape_hyperbolic"])
        )
        XCTAssertTrue(escapeCheck.passed)
        XCTAssertTrue(try XCTUnwrap(resultsByPresetID["escape_hyperbolic"]).telemetryAtEnd.isEscapeTrajectory)

        let explorationCheck = facade.evaluateSimulationPredicate(
            .interactiveExplorationRuns(minRunCount: 2),
            simulationResult: try XCTUnwrap(resultsByPresetID["phasing_catch_up"]),
            explorationRunCount: 2
        )
        XCTAssertTrue(explorationCheck.passed)

        // 校验全部 8 个内建轨道故障诊断场景均可被正确判定
        XCTAssertEqual(OrbitalFaultCatalog.allScenarios.count, 8)
        for scenario in OrbitalFaultCatalog.allScenarios {
            let validDiag = facade.evaluateFaultDiagnostic(
                scenario: scenario,
                selectedOptionIndex: 0,
                proposedCorrectedValue: scenario.nominalValue
            )
            XCTAssertTrue(validDiag.isResolved)
            XCTAssertTrue(validDiag.hypothesisMatched)
            XCTAssertTrue(validDiag.parameterRestored)

            let wrongHypDiag = facade.evaluateFaultDiagnostic(
                scenario: scenario,
                selectedOptionIndex: 1,
                proposedCorrectedValue: scenario.nominalValue
            )
            XCTAssertFalse(wrongHypDiag.isResolved)
            XCTAssertFalse(wrongHypDiag.hypothesisMatched)
        }
    }
}
