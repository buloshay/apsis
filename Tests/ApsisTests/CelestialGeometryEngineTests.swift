import Foundation
import XCTest
@testable import Apsis

/// 【职责说明】：验证 Apsis 天球几何、季节日照、日行迹、日月食交点、双峰潮汐场、天球投影、火星逆行及全量星表与故障预设的科学精度。
/// 【设计模式】：XCTest 天体几何与球面投影验证套件。
/// 【设计原则】：遵循单一职责原则(SRP)与高严谨天文学物理对照规范。
final class CelestialGeometryEngineTests: XCTestCase {

    // MARK: - 1. SeasonsAndInsolationEngine 均时差、极昼极夜与日行迹解析检验

    /// 【业务意图】：验证 `SeasonsAndInsolationEngine` 的均时差可加性分解、夏冬至极值赤纬、极圈 24h 极昼/0h 极夜体制及日行迹四类物理模式形态识别。
    /// 【边界条件】：在偏心率与倾角独立清零、北极圈内（+70°N）及赤道（0°）极限边界下校核几何闭式结论。
    /// 【副作用说明】：纯函数无状态计算验证。
    func testSeasonsInsolationEquationOfTimePolarRegimesAndAnalemmaModes() throws {
        let engine = SeasonsAndInsolationEngine()

        // 1) 均时差恒等式校验：totalMinutes == eccentricityComponentMinutes + obliquityComponentMinutes
        for day in stride(from: 1.0, through: 365.0, by: 12.0) {
            let eot = engine.equationOfTimeComponents(dayOfYear: day)
            XCTAssertEqual(
                eot.totalMinutes,
                eot.eccentricityComponentMinutes + eot.obliquityComponentMinutes,
                accuracy: 1e-12
            )

            // 归零偏心率：偏心率分项严格为零
            let eotZeroEcc = engine.equationOfTimeComponents(dayOfYear: day, orbitalEccentricity: 0.0)
            XCTAssertEqual(eotZeroEcc.eccentricityComponentMinutes, 0.0, accuracy: 1e-10)

            // 归零黄赤交角：倾角投影分项严格为零
            let eotZeroObl = engine.equationOfTimeComponents(dayOfYear: day, axialObliquityDeg: 0.0)
            XCTAssertEqual(eotZeroObl.obliquityComponentMinutes, 0.0, accuracy: 1e-10)
        }

        // 2) 夏至（90°）与冬至（270°）太阳赤纬精确等于 ±ε
        let summerDec = engine.solarDeclinationDeg(solarLongitudeDeg: 90.0)
        let winterDec = engine.solarDeclinationDeg(solarLongitudeDeg: 270.0)
        let vernalDec = engine.solarDeclinationDeg(solarLongitudeDeg: 0.0)
        XCTAssertEqual(summerDec, SolarOrbitalConstants.nominalObliquityDeg, accuracy: 1e-9)
        XCTAssertEqual(winterDec, -SolarOrbitalConstants.nominalObliquityDeg, accuracy: 1e-9)
        XCTAssertEqual(vernalDec, 0.0, accuracy: 1e-12)

        // 3) 北极圈内（70°N > 66.56°N）夏至 24.0h 极昼、冬至 0.0h 极夜；赤道全年 12.0h 昼夜平分
        let arcticMidnightSun = engine.daylightHours(latitudeDeg: 70.0, solarDeclinationDeg: summerDec)
        let arcticPolarNight = engine.daylightHours(latitudeDeg: 70.0, solarDeclinationDeg: winterDec)
        let equatorSummerDay = engine.daylightHours(latitudeDeg: 0.0, solarDeclinationDeg: summerDec)
        XCTAssertEqual(arcticMidnightSun, 24.0, accuracy: 1e-12)
        XCTAssertEqual(arcticPolarNight, 0.0, accuracy: 1e-12)
        XCTAssertEqual(equatorSummerDay, 12.0, accuracy: 1e-12)

        // 4) 日行迹模式拆解：标准非对称 8 字形 vs 零偏心率对称 8 字形 vs 零均时差垂直线 vs 零倾角水平赤道弧
        let fullAnalemma = engine.analyzeAnalemma(configuration: .preset(mode: .fullFigureEight, sampleCount: 181))
        XCTAssertEqual(fullAnalemma.shapeClassification, .asymmetricFigureEight)
        XCTAssertNotEqual(abs(fullAnalemma.maxEquationOfTimeMinutes), abs(fullAnalemma.minEquationOfTimeMinutes), accuracy: 0.5)

        let symmetricEight = engine.analyzeAnalemma(configuration: .preset(mode: .obliquityOnlySymmetricEight, sampleCount: 181))
        XCTAssertEqual(symmetricEight.shapeClassification, .symmetricFigureEight)
        XCTAssertEqual(symmetricEight.maxEquationOfTimeMinutes + symmetricEight.minEquationOfTimeMinutes, 0.0, accuracy: 0.25)
        XCTAssertEqual(symmetricEight.crossoverDeclinationDeg ?? 999.0, 0.0, accuracy: 1e-9)

        let verticalLine = engine.analyzeAnalemma(configuration: .preset(mode: .declinationOnlyVerticalLine, sampleCount: 181))
        XCTAssertEqual(verticalLine.shapeClassification, .verticalMeridianLine)
        XCTAssertEqual(verticalLine.maxEquationOfTimeMinutes, 0.0, accuracy: 1e-12)
        XCTAssertEqual(verticalLine.minEquationOfTimeMinutes, 0.0, accuracy: 1e-12)
        XCTAssertGreaterThan(verticalLine.maxDeclinationDeg - verticalLine.minDeclinationDeg, 46.0)

        let horizontalArc = engine.analyzeAnalemma(configuration: .preset(mode: .horizontalEquatorialArc, sampleCount: 181))
        XCTAssertEqual(horizontalArc.shapeClassification, .horizontalEquatorialArc)
        XCTAssertEqual(horizontalArc.maxDeclinationDeg, 0.0, accuracy: 1e-12)
        XCTAssertEqual(horizontalArc.minDeclinationDeg, 0.0, accuracy: 1e-12)

        // 5) 高离心率导致 8 字交颈消失时退化为单环泪滴椭圆；非正午时段真实 2D 交叉点满足地平球面投影一致
        XCTAssertNotNil(fullAnalemma.crossoverPoint)
        let highEccConfig = AnalemmaConfiguration(
            observerLatitudeDeg: 40.7128,
            observationLocalMeanHour: 12.0,
            axialObliquityDeg: 23.44,
            orbitalEccentricity: 0.12,
            perihelionLongitudeDeg: SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg,
            includeObliquityInDeclination: true,
            includeObliquityInEoT: true,
            includeEccentricityInEoT: true,
            sampleCount: 181
        )
        let highEccAnalemma = engine.analyzeAnalemma(configuration: highEccConfig)
        XCTAssertEqual(highEccAnalemma.shapeClassification, .ovalTeardrop)
        XCTAssertNil(highEccAnalemma.crossoverDeclinationDeg)
        XCTAssertNil(highEccAnalemma.crossoverPoint)

        let morningConfig = AnalemmaConfiguration(
            observerLatitudeDeg: 40.7128,
            observationLocalMeanHour: 9.0,
            axialObliquityDeg: 23.44,
            orbitalEccentricity: SolarOrbitalConstants.nominalEccentricity,
            perihelionLongitudeDeg: SolarOrbitalConstants.nominalSolarPerihelionLongitudeDeg,
            includeObliquityInDeclination: true,
            includeObliquityInEoT: true,
            includeEccentricityInEoT: true,
            sampleCount: 181
        )
        let morningAnalemma = engine.analyzeAnalemma(configuration: morningConfig)
        XCTAssertEqual(morningAnalemma.shapeClassification, .asymmetricFigureEight)
        let morningCross = try XCTUnwrap(morningAnalemma.crossoverPoint)
        XCTAssertEqual(morningCross.solarDeclinationDeg, try XCTUnwrap(morningAnalemma.crossoverDeclinationDeg), accuracy: 1e-9)
        XCTAssertLessThan(morningCross.azimuthOffsetDeg, 0.0)
        XCTAssertGreaterThan(morningCross.altitudeDeg, 20.0)
    }

    // MARK: - 2. LunarEclipseAndTidesEngine 交食几何分类与双峰大小潮力学检验

    /// 【业务意图】：验证 `LunarEclipseAndTidesEngine` 对日全食/环食/全环复合食/偏食及圆重叠面积的严格分类精度，以及 `TidalForceFieldSolver` 在 `0°` 与 `180°` 两侧同时产生向外隆起双潮峰的微分引力物理真实性。
    /// 【边界条件】：在近地点、远地点及本影锥尖穿透地球半径的精确几何距离下覆盖四类日食；潮汐场对比朔望大潮与上下弦小潮。
    /// 【副作用说明】：纯静态几何与力学计算。
    func testLunarEclipseClassificationOverlapAndDualOppositeTidalBulges() throws {
        let engine = LunarEclipseAndTidesEngine()
        let jd = 2_461_120.0

        // 1) 四类日食分类精确验证
        let totalSolar = engine.evaluateEclipseGeometry(
            julianDate: jd,
            isSolarEclipse: true,
            centerSeparationDeg: 0.0,
            moonDistanceKm: LunarTidalConstants.perigeeMoonDistanceKm
        )
        XCTAssertEqual(totalSolar.classification, .total)
        XCTAssertEqual(totalSolar.obscurationFraction, 1.0, accuracy: 1e-12)

        let annularSolar = engine.evaluateEclipseGeometry(
            julianDate: jd,
            isSolarEclipse: true,
            centerSeparationDeg: 0.0,
            moonDistanceKm: LunarTidalConstants.apogeeMoonDistanceKm
        )
        XCTAssertEqual(annularSolar.classification, .annular)
        XCTAssertGreaterThan(annularSolar.obscurationFraction, 0.75)
        XCTAssertLessThan(annularSolar.obscurationFraction, 1.0)

        // 全环复合食（本影锥尖落在地球近地面到地心之间，约 375,800 km）
        let hybridSolar = engine.evaluateEclipseGeometry(
            julianDate: jd,
            isSolarEclipse: true,
            centerSeparationDeg: 0.0,
            moonDistanceKm: 375_800.0
        )
        XCTAssertEqual(hybridSolar.classification, .hybrid)

        let partialSolar = engine.evaluateEclipseGeometry(
            julianDate: jd,
            isSolarEclipse: true,
            centerSeparationDeg: 0.25,
            moonDistanceKm: LunarTidalConstants.meanMoonDistanceKm
        )
        XCTAssertEqual(partialSolar.classification, .partial)
        XCTAssertGreaterThan(partialSolar.obscurationFraction, 0.1)
        XCTAssertLessThan(partialSolar.obscurationFraction, 0.8)

        // 2) 圆盘交叠面积解析公式校验：完全分离、全包含、等圆圆心距等于半径（经典鱼鳔面积）
        XCTAssertEqual(engine.circleOverlapArea(radiusA: 2.0, radiusB: 1.5, centerDistance: 4.0), 0.0, accuracy: 1e-12)
        XCTAssertEqual(engine.circleOverlapArea(radiusA: 3.0, radiusB: 1.2, centerDistance: 1.0), Double.pi * 1.2 * 1.2, accuracy: 1e-12)
        let equalRadius = 2.0
        let expectedVesicaArea = equalRadius * equalRadius * ((2.0 * Double.pi / 3.0) - sqrt(3.0) * 0.5)
        XCTAssertEqual(
            engine.circleOverlapArea(radiusA: equalRadius, radiusB: equalRadius, centerDistance: equalRadius),
            expectedVesicaArea,
            accuracy: 1e-12
        )

        // 3) 潮汐双峰物理验证：向月点（0°）与背月点（180°）径向分化加速度同时严格为正，且正交点（90°/270°）向内挤压（< 0）
        let tidalSolver = TidalForceFieldSolver()
        let springField = tidalSolver.solveTidalFieldRing(lunarSolarPhaseAngleDeg: 0.0, sampleCount: 72)
        let neapField = tidalSolver.solveTidalFieldRing(lunarSolarPhaseAngleDeg: 90.0, sampleCount: 72)

        let subLunar = try XCTUnwrap(springField.samples.first(where: { abs($0.surfaceAngleDeg - 0.0) < 1e-6 }))
        let antiLunar = try XCTUnwrap(springField.samples.first(where: { abs($0.surfaceAngleDeg - 180.0) < 1e-6 }))
        let northPoleOrthogonal = try XCTUnwrap(springField.samples.first(where: { abs($0.surfaceAngleDeg - 90.0) < 1e-6 }))

        XCTAssertGreaterThan(subLunar.radialComponent, 0.0)
        XCTAssertGreaterThan(antiLunar.radialComponent, 0.0)
        XCTAssertGreaterThan(subLunar.equilibriumTideMeters, 0.0)
        XCTAssertGreaterThan(antiLunar.equilibriumTideMeters, 0.0)
        XCTAssertLessThan(northPoleOrthogonal.radialComponent, 0.0)

        XCTAssertGreaterThan(springField.summary.nearSideMaxBulgeMeters, 0.0)
        XCTAssertGreaterThan(springField.summary.farSideMaxBulgeMeters, 0.0)
        XCTAssertTrue(springField.summary.isSpringTide)
        XCTAssertTrue(neapField.summary.isNeapTide)
        XCTAssertGreaterThan(springField.summary.peakTidalRangeMeters, neapField.summary.peakTidalRangeMeters)
    }

    // MARK: - 3. CelestialCoordinateAndProjectionEngine 历元转换、三重投影与火星逆行环检验

    /// 【业务意图】：验证儒略日/格林尼治平恒星时精度、赤道-地平无折射互转可逆性、三大天球投影（立体/正射/等距柱状）往返误差及火星冲日附近真逆行负黄经速度环。
    /// 【边界条件】：对赤道-地平变换采用真几何地平高度消除折射单向畸变误差；覆盖正南北东中西各象限球面方向。
    /// 【副作用说明】：纯历法与球面投影计算。
    func testCoordinateConversionsAllThreeProjectionsAndMarsRetrogradeLoop() throws {
        let coordEngine = CelestialTimeAndCoordinateEngine()

        // 1) J2000.0 儒略日与格林尼治恒星时精密检验（IAU 标准：2000-01-01 12:00 UT -> 2451545.0, GMST ≈ 18.697374558h）
        let jd2000 = coordEngine.julianDate(year: 2000, month: 1, day: 1, utcHours: 12.0)
        XCTAssertEqual(jd2000, 2_451_545.0, accuracy: 1e-12)
        let gmstJ2000 = coordEngine.greenwichMeanSiderealTimeHours(julianDate: jd2000)
        XCTAssertEqual(gmstJ2000, 18.697_374_558, accuracy: 1e-5)

        // 2) 赤道坐标 <-> 地平坐标双向闭环往返（使用真几何高度 geometricAltitudeDeg）
        let obsLat = 40.7128
        let lstHours = 14.35
        let testCoords: [(ra: Double, dec: Double)] = [
            (18.615, 38.784), // 织女星 Vega
            (5.919, 7.407),   // 参宿四 Betelgeuse
            (2.530, 89.264)   // 北极星 Polaris
        ]
        for target in testCoords {
            let horiz = coordEngine.equatorialToHorizontal(
                rightAscensionHours: target.ra,
                declinationDeg: target.dec,
                observerLatitudeDeg: obsLat,
                localSiderealTimeHours: lstHours
            )
            let restored = coordEngine.horizontalToEquatorial(
                altitudeDeg: horiz.geometricAltitudeDeg,
                azimuthDeg: horiz.azimuthDeg,
                observerLatitudeDeg: obsLat,
                localSiderealTimeHours: lstHours
            )
            let deltaRaHours = AngleHelper.wrapMinus180To180((restored.rightAscensionHours - target.ra) * 15.0) / 15.0
            XCTAssertEqual(deltaRaHours, 0.0, accuracy: 1e-8)
            XCTAssertEqual(restored.declinationDeg, target.dec, accuracy: 1e-8)
        }

        // 3) 全部 3 种 SkyProjectionStrategy（立体/正射/等距柱状）正逆投影闭环
        let registry = SkyProjectionRegistry()
        let centerAlt = 45.0
        let centerAz = 180.0
        let skyProbes: [(alt: Double, az: Double)] = [
            (45.0, 180.0),
            (62.0, 155.0),
            (32.5, 212.0),
            (74.0, 200.0)
        ]

        for kind in SkyProjectionKind.allCases {
            let strategy = registry.strategy(for: kind)
            XCTAssertEqual(strategy.kind, kind)
            for probe in skyProbes {
                let projected = try XCTUnwrap(
                    strategy.project(
                        altitudeDeg: probe.alt,
                        azimuthDeg: probe.az,
                        centerAltitudeDeg: centerAlt,
                        centerAzimuthDeg: centerAz
                    )
                )
                let unprojected = try XCTUnwrap(
                    strategy.unproject(
                        normalizedPoint: projected.normalizedPoint,
                        centerAltitudeDeg: centerAlt,
                        centerAzimuthDeg: centerAz
                    )
                )
                XCTAssertEqual(unprojected.altitudeDeg, probe.alt, accuracy: 1e-7)
                let deltaAz = AngleHelper.wrapMinus180To180(unprojected.azimuthDeg - probe.az)
                XCTAssertEqual(deltaAz, 0.0, accuracy: 1e-7)
            }
        }

        // 4) 火星逆行 S 形环轨迹验证（覆盖完整 780 天会合周期必现冲日与负视黄经变化率）
        let retrogradeSolver = RetrogradeMotionSolver()
        let marsTrail = try XCTUnwrap(
            retrogradeSolver.solveRetrogradeTrail(
                planetID: "mars",
                startJulianDate: 2_460_500.0,
                spanDays: 820.0,
                stepDays: 2.0
            )
        )
        XCTAssertFalse(marsTrail.retrogradeLoops.isEmpty)
        let retrogradeSamples = marsTrail.samples.filter(\.isRetrograde)
        XCTAssertFalse(retrogradeSamples.isEmpty)
        XCTAssertTrue(retrogradeSamples.allSatisfy { $0.longitudinalRateDegPerDay < 0.0 })
        // 冲日期间火星背离太阳角距处于 155° ~ 180° 高位区间
        let maxRetroElongation = retrogradeSamples.map(\.solarElongationDeg).max() ?? 0.0
        XCTAssertGreaterThan(maxRetroElongation, 160.0)
    }

    // MARK: - 4. CelestialGeometryFacade 全量星表完整性、天球拾取与故障预设测试

    /// 【业务意图】：校验星表资产规模与 ID 唯一性（148 颗亮星、21 个星座、13+ 梅西耶天体）、`projectSkyDome` 与 `hitTestNearestStar` 空间拾取以及全部 10 个天球故障注入修复闭环。
    /// 【边界条件】：保证所有星座骨架引用两端均存在于 `allBrightStars` 字典中；遍历全部内置故障预设场景。
    /// 【副作用说明】：纯星表及无持久化门面计算。
    func testCelestialFacadeCatalogIntegrityHitTestingAndAllFaultScenarios() throws {
        // 1) 目录数量与零重复 ID 严格校验
        let stars = ExpandedStarAndPlanetaryCatalog.allBrightStars
        XCTAssertEqual(stars.count, 148)
        XCTAssertEqual(Set(stars.map(\.id)).count, 148)

        let constellations = ExpandedStarAndPlanetaryCatalog.allConstellations
        XCTAssertEqual(constellations.count, 21)
        XCTAssertEqual(Set(constellations.map(\.id)).count, 21)

        let messier = CelestialReferenceCatalog.messierObjects
        XCTAssertGreaterThanOrEqual(messier.count, 13)
        XCTAssertEqual(Set(messier.map(\.id)).count, messier.count)

        let starIDs = Set(stars.map(\.id))
        for figure in constellations {
            for segment in figure.segments {
                XCTAssertTrue(starIDs.contains(segment.fromStarID), "Missing start star \(segment.fromStarID)")
                XCTAssertTrue(starIDs.contains(segment.toStarID), "Missing end star \(segment.toStarID)")
            }
        }

        // 2) CelestialGeometryFacade 投影与空间点选拾取测试
        let facade = CelestialGeometryFacade()
        let rig = CelestialRigState(
            julianDate: 2_461_040.0,
            observerLatitudeDeg: 40.7128,
            observerLongitudeDeg: -74.0060,
            skyAimAzimuthDeg: 180.0,
            skyAimAltitudeDeg: 45.0,
            projectionKind: .stereographic,
            limitingMagnitude: 6.0
        )
        let scene = facade.projectSkyDome(rig: rig)
        XCTAssertFalse(scene.stars.isEmpty)
        XCTAssertFalse(scene.planets.isEmpty)

        // 对视野正中附近一颗亮星进行精确二维点选，应准确命中同一颗星
        let probeStar = try XCTUnwrap(
            scene.stars
                .filter { $0.projectedPoint.normalizedPoint.magnitude < 0.8 }
                .min { $0.projectedPoint.normalizedPoint.magnitude < $1.projectedPoint.normalizedPoint.magnitude }
        )
        let hitStar = facade.hitTestNearestStar(
            atNormalizedPoint: probeStar.projectedPoint.normalizedPoint,
            in: scene,
            maxCanvasDistance: 0.05
        )
        XCTAssertEqual(hitStar?.id, probeStar.id)

        // 3) 全部天球故障场景（CEL-FAULT-01 ... 10）注入与修复校验
        let faults = facade.availableFaultScenarios()
        XCTAssertEqual(faults.count, 10)
        XCTAssertEqual(Set(faults.map(\.id)).count, 10)

        for scenario in faults {
            let applied = try XCTUnwrap(facade.applyFaultPresetWithOverrides(scenarioID: scenario.id, to: rig))
            let corruptedSnapshot = try XCTUnwrap(facade.simulateCorruptedScenario(scenarioID: scenario.id, baseRig: rig))
            XCTAssertFalse(corruptedSnapshot.diagnosticSymptomMetricSummary.isEmpty)

            // 校验全部 10 个故障预设在全物理引擎运行后确实产出各自对应的反常遥测数值
            switch scenario.id {
            case "CEL-FAULT-01":
                XCTAssertEqual(applied.rig.axialObliquityDeg, 0.0, accuracy: 1e-12)
                XCTAssertEqual(corruptedSnapshot.insolationSummary.seasonalAltitudeSpanDeg, 0.0, accuracy: 1e-6)
                XCTAssertEqual(corruptedSnapshot.insolationSummary.maxDaylightHours, 12.0, accuracy: 0.05)
            case "CEL-FAULT-02":
                XCTAssertEqual(applied.rig.lunarOrbitInclinationDeg, 0.0, accuracy: 1e-12)
                XCTAssertGreaterThanOrEqual(corruptedSnapshot.upcomingEclipseCountIn180Days, 10)
            case "CEL-FAULT-03":
                XCTAssertGreaterThan(corruptedSnapshot.subLunarTidalRadial, 0.0)
                XCTAssertLessThan(corruptedSnapshot.antipodalTidalRadial, 0.0)
            case "CEL-FAULT-04":
                XCTAssertEqual(corruptedSnapshot.analemmaAnalysis.shapeClassification, .ovalTeardrop)
                XCTAssertNil(corruptedSnapshot.analemmaAnalysis.crossoverDeclinationDeg)
            case "CEL-FAULT-05":
                XCTAssertEqual(corruptedSnapshot.siderealDriftMinutesPerDay, 0.0, accuracy: 1e-4)
            case "CEL-FAULT-06":
                XCTAssertEqual(corruptedSnapshot.eclipseSnapshot.classification, .annular)
                XCTAssertLessThan(corruptedSnapshot.eclipseSnapshot.obscurationFraction, 0.92)
            case "CEL-FAULT-07":
                XCTAssertEqual(corruptedSnapshot.horizonSolarFlatteningRatio, 1.0, accuracy: 1e-6)
            case "CEL-FAULT-08":
                XCTAssertEqual(corruptedSnapshot.marsRetrogradeLoopCount, 0)
                XCTAssertGreaterThan(corruptedSnapshot.marsMinLongitudinalRateDegPerDay, 0.0)
            case "CEL-FAULT-09":
                XCTAssertEqual(applied.rig.axialObliquityDeg, 54.0, accuracy: 1e-12)
                XCTAssertGreaterThan(corruptedSnapshot.insolationSummary.seasonalAltitudeSpanDeg, 90.0)
                XCTAssertEqual(corruptedSnapshot.insolationSummary.maxDaylightHours, 24.0, accuracy: 1e-6)
            case "CEL-FAULT-10":
                XCTAssertGreaterThan(corruptedSnapshot.eclipseSnapshot.centerSeparationDeg, 4.5)
                XCTAssertEqual(corruptedSnapshot.eclipseSnapshot.classification, .none)
            default:
                XCTFail("Unhandled fault scenario ID: \(scenario.id)")
            }

            let solved = try XCTUnwrap(
                facade.diagnoseFault(scenarioID: scenario.id, submittedValue: scenario.nominalValue)
            )
            XCTAssertTrue(solved.isResolved)

            let unresolved = try XCTUnwrap(
                facade.diagnoseFault(scenarioID: scenario.id, submittedValue: scenario.corruptedValue)
            )
            XCTAssertFalse(unresolved.isResolved)
        }

        // 4) 跨域仿真谓词守卫检验：即使传入健康高活跃度的天球上下文，轨道或光学谓词必须严格拒绝返回 false
        let richInsolation = facade.computeInsolationSummary(rig: rig)
        let richEclipse = facade.computeEclipseSnapshot(rig: rig, isSolarEclipse: true)
        let richContext = CelestialVerificationContext(
            rig: rig,
            eclipseSnapshot: richEclipse,
            insolationSummary: richInsolation,
            interactiveExplorationRuns: 24
        )
        let orbitalOutOfDomain = facade.verifySimulationPredicate(
            .orbitalEccentricityRange(min: 0.0, max: 0.95),
            context: richContext
        )
        XCTAssertFalse(orbitalOutOfDomain.isSatisfied)
        XCTAssertEqual(orbitalOutOfDomain.progressFraction, 0.0, accuracy: 1e-12)

        let opticsOutOfDomain = facade.verifySimulationPredicate(
            .opticalSpotRadiusBelow(maxRmsMicrons: 100.0),
            context: richContext
        )
        XCTAssertFalse(opticsOutOfDomain.isSatisfied)
        XCTAssertEqual(opticsOutOfDomain.progressFraction, 0.0, accuracy: 1e-12)
    }
}
