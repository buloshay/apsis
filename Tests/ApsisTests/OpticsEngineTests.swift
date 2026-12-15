import Foundation
import XCTest
@testable import Apsis

/// 【职责说明】：基于简单 Cauchy 公式构建的不依赖 `SellmeierDispersionModeling` 协议的自定义光学色散策略，用于验证注册表与光线追迹对抽象 `OpticalDispersionStrategy` 的开闭原则扩展能力。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循开闭原则(OCP)与依赖倒置原则(DIP)。
private struct CustomCauchyFlintStrategy: OpticalDispersionStrategy {
    let glassKind: OpticalGlassKind
    let cauchyA: Double
    let cauchyBNmSquared: Double

    /// 【业务意图】：构造二项式柯西色散玻璃策略。
    /// 【边界条件】：假设透明光学波段输入为正有限波长（单位 nm）。
    /// 【副作用说明】：无。
    init(glassKind: OpticalGlassKind = .nF2, cauchyA: Double = 1.660, cauchyBNmSquared: Double = 8_500.0) {
        self.glassKind = glassKind
        self.cauchyA = cauchyA
        self.cauchyBNmSquared = cauchyBNmSquared
    }

    /// 【业务意图】：按柯西方程 $n(\lambda) = A + B/\lambda^2$ 返回指定波长折射率。
    /// 【边界条件】：非有限或非正波长抛出 `ApsisError.invalidWavelength`。
    /// 【副作用说明】：纯计算函数。
    func refractiveIndex(wavelengthNanometers: Double) throws -> Double {
        guard wavelengthNanometers.isFinite && wavelengthNanometers > 0.0 else {
            throw ApsisError.invalidWavelength(nanometers: wavelengthNanometers)
        }
        return cauchyA + cauchyBNmSquared / (wavelengthNanometers * wavelengthNanometers)
    }

    /// 【业务意图】：返回柯西色散解析斜率 $dn/d\lambda = -2B/\lambda^3$。
    /// 【边界条件】：非正波长抛出异常。
    /// 【副作用说明】：纯计算函数。
    func dispersionSlopePerNm(wavelengthNanometers: Double) throws -> Double {
        guard wavelengthNanometers.isFinite && wavelengthNanometers > 0.0 else {
            throw ApsisError.invalidWavelength(nanometers: wavelengthNanometers)
        }
        return -2.0 * cauchyBNmSquared / (wavelengthNanometers * wavelengthNanometers * wavelengthNanometers)
    }

    /// 【业务意图】：计算该柯西材料在可见光 F/d/C 谱线下的阿贝数 $V_d$。
    /// 【边界条件】：纯有限公式。
    /// 【副作用说明】：无。
    func abbeNumberVd() -> Double {
        let ld = FraunhoferSpectralLine.dLine588.wavelengthNm
        let lf = FraunhoferSpectralLine.fLine486.wavelengthNm
        let lc = FraunhoferSpectralLine.cLine656.wavelengthNm
        let nd = cauchyA + cauchyBNmSquared / (ld * ld)
        let nf = cauchyA + cauchyBNmSquared / (lf * lf)
        let nc = cauchyA + cauchyBNmSquared / (lc * lc)
        return (nd - 1.0) / (nf - nc)
    }
}

/// 【职责说明】：验证 Apsis 光学色散玻璃库、三维非球面/抛物面光线追迹、旁轴 ABCD 矩阵、贝塞尔衍射斑、双星角分辨及六大预设与故障排查闭环。
/// 【设计模式】：XCTest 几何与波动光学数值验证套件。
/// 【设计原则】：遵循单一职责原则(SRP)与高精物理公式对照规范。
final class OpticsEngineTests: XCTestCase {

    // MARK: - 1. SellmeierDispersionCatalog 玻璃折射率、阿贝数、导数与双合消色差检验

    /// 【业务意图】：验证全套 6 种光学玻璃的 Sellmeier $n_d$、阿贝数 $V_d$、解析色散导数 $dn/d\lambda$ 与居中有限差分（`< 1e-10`）以及夫琅禾费消色差光焦度分配条件。
    /// 【边界条件】：在可见光 C/d/e/F/g 谱线全部透明通带范围内验证，居中差分步长 $h = 10^{-3}\ \mathrm{nm}$。
    /// 【副作用说明】：纯静态计算验证。
    func testSellmeierDispersionDerivativesAndFraunhoferDoubletSplitting() throws {
        let registry = OpticalDispersionRegistry.standard
        XCTAssertEqual(OpticalGlassKind.allCases.count, 6)

        let hNm = 1e-3
        let testWavelengths = [486.1327, 546.074, 587.5618, 656.2725]

        for glass in OpticalGlassKind.allCases {
            let strategy = registry.strategy(for: glass)

            // 1) d 线折射率与手册标称值一致（< 5e-4）
            let ndComputed = try strategy.refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.dLine588.wavelengthNm)
            XCTAssertEqual(ndComputed, glass.referenceIndexNd, accuracy: 5e-4)

            // 2) 阿贝数 Vd = (nd - 1)/(nF - nC) 校验
            let nF = try strategy.refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.fLine486.wavelengthNm)
            let nC = try strategy.refractiveIndex(wavelengthNanometers: FraunhoferSpectralLine.cLine656.wavelengthNm)
            let expectedVd = (ndComputed - 1.0) / (nF - nC)
            XCTAssertEqual(strategy.abbeNumberVd(), expectedVd, accuracy: 1e-12)
            XCTAssertEqual(strategy.abbeNumberVd(), glass.abbeNumberVd, accuracy: 0.4)

            // 3) 解析一阶导数 dn/dλ 与居中有限差分误差 < 1e-10（且全波段正常色散 < 0）
            for lambda in testWavelengths {
                let analyticSlope = try strategy.dispersionSlopePerNm(wavelengthNanometers: lambda)
                let nPlus = try strategy.refractiveIndex(wavelengthNanometers: lambda + hNm)
                let nMinus = try strategy.refractiveIndex(wavelengthNanometers: lambda - hNm)
                let finiteDiffSlope = (nPlus - nMinus) / (2.0 * hNm)

                XCTAssertLessThan(analyticSlope, 0.0)
                XCTAssertEqual(analyticSlope, finiteDiffSlope, accuracy: 1e-10)
            }
        }

        // 4) 夫琅禾费双合消色差光焦度分配方程：P1 + P2 == Phi 且 P1/V1 + P2/V2 == 0
        let doubletSolver = AchromaticDoubletSolver(registry: registry)
        let pairs: [(crown: OpticalGlassKind, flint: OpticalGlassKind)] = [
            (.nBK7, .nF2),
            (.caF2, .nF2),
            (.nBK7, .nSF11)
        ]

        for (crown, flint) in pairs {
            let rx = try doubletSolver.solve(
                DoubletPrescriptionRequest(
                    crownGlass: crown,
                    flintGlass: flint,
                    targetFocalLengthMM: 600.0,
                    apertureDiameterMM: 80.0
                )
            )
            XCTAssertEqual(
                rx.crownPowerPerMM + rx.flintPowerPerMM,
                rx.totalPowerPerMM,
                accuracy: 1e-12
            )
            let v1 = registry.strategy(for: crown).abbeNumberVd()
            let v2 = registry.strategy(for: flint).abbeNumberVd()
            let residualChromaticPower = (rx.crownPowerPerMM / v1) + (rx.flintPowerPerMM / v2)
            XCTAssertEqual(residualChromaticPower, 0.0, accuracy: 1e-12)
            XCTAssertGreaterThan(rx.crownPowerPerMM, 0.0)
            XCTAssertLessThan(rx.flintPowerPerMM, 0.0)
        }

        // 5) 自定义非 SellmeierDispersionModeling 策略接入注册表、旁轴求解器与光线追迹器测试
        let customFlint = CustomCauchyFlintStrategy(glassKind: .nF2, cauchyA: 1.660, cauchyBNmSquared: 8_500.0)
        let customRegistry = OpticalDispersionRegistry.standard.registering(customFlint)
        let dLineNm = FraunhoferSpectralLine.dLine588.wavelengthNm
        let expectedCustomNd = 1.660 + 8_500.0 / (dLineNm * dLineNm)
        XCTAssertEqual(try customRegistry.refractiveIndex(for: .nF2, atWavelengthNm: dLineNm), expectedCustomNd, accuracy: 1e-12)
        XCTAssertEqual(customRegistry.strategy(for: .nF2).abbeNumberVd(), customFlint.abbeNumberVd(), accuracy: 1e-12)

        let doubletTrain = OpticalInstrumentPresets.buildPreset(.achromaticDoubletFraunhofer, autoFocus: false)
        let standardParaxial = try ParaxialABCDAnalyzer(dispersionRegistry: .standard).analyze(train: doubletTrain, wavelengthNm: dLineNm)
        let customParaxial = try ParaxialABCDAnalyzer(dispersionRegistry: customRegistry).analyze(train: doubletTrain, wavelengthNm: dLineNm)
        XCTAssertNotEqual(standardParaxial.effectiveFocalLengthMM, customParaxial.effectiveFocalLengthMM, accuracy: 5.0)

        let probeRay = RayInitialSpec(
            originMM: Vector3D(x: 0.0, y: 12.0, z: -10.0),
            directionUnit: Vector3D(x: 0.0, y: 0.0, z: 1.0),
            wavelengthNm: dLineNm,
            normalizedPupilCoordinate: Vector2D(x: 0.0, y: 0.25)
        )
        let standardTrace = try ConicSurfaceRayTracer(dispersionRegistry: .standard).traceRayStrict(probeRay, through: doubletTrain)
        let customTrace = try ConicSurfaceRayTracer(dispersionRegistry: customRegistry).traceRayStrict(probeRay, through: doubletTrain)
        let standardHit = try XCTUnwrap(standardTrace.finalSensorIntersectionMM)
        let customHit = try XCTUnwrap(customTrace.finalSensorIntersectionMM)
        XCTAssertNotEqual(standardHit.y, customHit.y, accuracy: 1e-3)
    }

    // MARK: - 2. ConicSurfaceRayTracer 抛物面消除球差、斯涅尔定律、全内反射与多色束色散检验

    /// 【业务意图】：验证抛物面反射镜（$K=-1$）几乎彻底消除轴上球差（对比球面镜 $K=0$）、出射玻璃半球折射的精确斯涅尔定律及全内反射阈值，并检验单透镜的蓝近红远纵向色差。
    /// 【边界条件】：对纯抛物主镜通过垂直入射与无偏折折叠镜分离球差；构造平入球出的高折射 `.nSF11` 介质验证 $\sin\theta_i > 1/n$ 必然触发 TIR。
    /// 【副作用说明】：纯无状态光线追迹检验。
    func testConicRayTracerParabolicVsSphericalSnellTIRAndChromaticBundle() throws {
        let tracer = ConicSurfaceRayTracer()
        let facade = OpticsBenchFacade()

        // 1) 抛物面反射镜（K = -1）vs 球面反射镜（K = 0）轴上球差对比
        let parabolicTrain = OpticalInstrumentPresets.buildPreset(.newtonianParabolicReflector, autoFocus: false)
        let parabolicSnap = try facade.computeSnapshot(for: parabolicTrain)

        let (sphericalTrain, _) = OpticalInstrumentPresets.applyMutation(
            .setConicConstant(elementIndex: 1, conicConstant: 0.0),
            to: parabolicTrain,
            perturbations: [:]
        )
        let sphericalSnap = try facade.computeSnapshot(for: sphericalTrain)

        XCTAssertLessThan(parabolicSnap.metrics.rmsSpotRadiusMicrons, 1e-3)
        XCTAssertGreaterThan(sphericalSnap.metrics.rmsSpotRadiusMicrons, 40.0)
        XCTAssertGreaterThan(
            sphericalSnap.metrics.rmsSpotRadiusMicrons,
            max(1e-6, parabolicSnap.metrics.rmsSpotRadiusMicrons) * 10_000.0
        )
        XCTAssertLessThan(
            abs(parabolicSnap.metrics.longitudinalSphericalAberrationMM),
            abs(sphericalSnap.metrics.longitudinalSphericalAberrationMM) * 0.01
        )
        XCTAssertTrue(parabolicSnap.metrics.isDiffractionLimited)
        XCTAssertFalse(sphericalSnap.metrics.isDiffractionLimited)

        // 2) 斯涅尔定律定量精确检验与全内反射（TIR）中断验证
        let flatEntry = OpticalElement(
            name: "Flat Entry Window",
            role: .objectiveLens,
            frontSurface: OpticalSurface(
                label: "Air to nSF11 Flat",
                surfaceKind: .flat,
                vertexZMillimeters: 0.0,
                radiusOfCurvatureMM: .infinity,
                clearApertureRadiusMM: 45.0,
                isReflective: false,
                materialBefore: nil,
                materialAfter: .nSF11
            ),
            glassKind: .nSF11
        )
        let curvedExit = OpticalElement(
            name: "Hemispherical Exit",
            role: .objectiveLens,
            frontSurface: OpticalSurface(
                label: "nSF11 to Air Convex Exit",
                surfaceKind: .spherical,
                vertexZMillimeters: 30.0,
                radiusOfCurvatureMM: -25.0,
                clearApertureRadiusMM: 24.5,
                isReflective: false,
                materialBefore: .nSF11,
                materialAfter: nil
            ),
            glassKind: nil
        )
        let tirTestTrain = OpticalTrain(
            name: "Snell & TIR Hemispherical Exit",
            presetKind: .singletSphericalRefractor,
            elements: [flatEntry, curvedExit],
            entrancePupilDiameterMM: 48.0,
            focalPlaneZMillimeters: 100.0
        )

        let wavelength = 587.5618
        let nGlass = try OpticalDispersionRegistry.standard.refractiveIndex(
            for: .nSF11,
            atWavelengthNm: wavelength
        )

        // (a) 内部小倾角光线 y = 5 mm（sinθ_i = 5/25 = 0.20 < 1/nGlass）：必按精确 Snell 定律偏折出射
        let moderateSpec = RayInitialSpec(
            originMM: Vector3D(x: 0.0, y: 5.0, z: -10.0),
            directionUnit: Vector3D(x: 0.0, y: 0.0, z: 1.0),
            wavelengthNm: wavelength,
            normalizedPupilCoordinate: Vector2D(x: 0.0, y: 5.0 / 24.0)
        )
        let snellTrace = try tracer.traceRayStrict(moderateSpec, through: tirTestTrain)
        XCTAssertFalse(snellTrace.terminatedByTotalInternalReflection)
        let exitSegment = try XCTUnwrap(snellTrace.segments.last)
        let exitDir = (exitSegment.endMM - exitSegment.startMM).normalized
        // 入射角 θ_1 = asin(0.20)，局部法向（指向球心 z=5）偏折后出射方向相对法线夹角 θ_2 满足 sin(θ_2) = n_glass * 0.20
        let normalAtExit = Vector3D(x: 0.0, y: 5.0, z: sqrt(25.0 * 25.0 - 25.0)).normalized
        let cosTheta2 = abs(exitDir.dot(normalAtExit))
        let sinTheta2 = sqrt(max(0.0, 1.0 - cosTheta2 * cosTheta2))
        XCTAssertEqual(sinTheta2, nGlass * 0.20, accuracy: 1e-10)

        // (b) 临界角外光线 y = 20 mm（sinθ_i = 20/25 = 0.80 > 1/nGlass ≈ 0.56）：必触发全内反射
        let tirSpec = RayInitialSpec(
            originMM: Vector3D(x: 0.0, y: 20.0, z: -10.0),
            directionUnit: Vector3D(x: 0.0, y: 0.0, z: 1.0),
            wavelengthNm: wavelength,
            normalizedPupilCoordinate: Vector2D(x: 0.0, y: 20.0 / 24.0)
        )
        let softTirTrace = try tracer.traceSingleRay(tirSpec, through: tirTestTrain)
        XCTAssertTrue(softTirTrace.terminatedByTotalInternalReflection)
        XCTAssertNil(softTirTrace.finalSensorIntersectionMM)

        let expectedTIRIncidenceDeg = asin(20.0 / 25.0) * 180.0 / Double.pi
        do {
            _ = try tracer.traceRayStrict(tirSpec, through: tirTestTrain)
            XCTFail("Expected ApsisError.totalInternalReflection on steep internal glass-to-air exit")
        } catch let error as ApsisError {
            guard case .totalInternalReflection(let thrownWavelengthNm, let incidenceDeg) = error else {
                return XCTFail("Unexpected ApsisError: \(error)")
            }
            XCTAssertEqual(thrownWavelengthNm, wavelength, accuracy: 1e-12)
            XCTAssertEqual(incidenceDeg, expectedTIRIncidenceDeg, accuracy: 1e-9)
            XCTAssertNotEqual(incidenceDeg, 55.0, accuracy: 0.5)
        }

        // 3) 单片球面折射镜多色光束色散：蓝光 F 线聚焦在光轴更前方，红光 C 线聚焦更远
        let singlet = OpticalInstrumentPresets.buildPreset(.singletSphericalRefractor, autoFocus: false)
        let bundle = try tracer.tracePolychromaticBundle(
            train: singlet,
            configuration: RayTraceBundleConfiguration(
                wavelengthsNm: FraunhoferSpectralLine.rgbThreeBand.map(\.wavelengthNm),
                fieldAngleDeg: 0.0,
                spotSamplingPattern: .hexapolarRings(ringCount: 4),
                meridionalFanCount: 9
            )
        )
        let redFocusZ = try XCTUnwrap(bundle.paraxialFocusZByWavelength[FraunhoferSpectralLine.cLine656.wavelengthNm])
        let greenFocusZ = try XCTUnwrap(bundle.paraxialFocusZByWavelength[FraunhoferSpectralLine.eLine546.wavelengthNm])
        let blueFocusZ = try XCTUnwrap(bundle.paraxialFocusZByWavelength[FraunhoferSpectralLine.fLine486.wavelengthNm])
        XCTAssertGreaterThan(redFocusZ, greenFocusZ)
        XCTAssertGreaterThan(greenFocusZ, blueFocusZ)
    }

    // MARK: - 3. ParaxialABCDAnalyzer、Bessel J1 零点、Airy 斑与 Dawes 双星分辨

    /// 【业务意图】：验证一阶近轴 ABCD 矩阵（EFL 与 BFD）与真实近轴光线追迹的高度一致性、贝塞尔 $J_1$ 第一零点与艾里斑主峰强度 `1.0`，以及道斯极限双星分辨判据单调响应。
    /// 【边界条件】：选取微小入瞳高度（$0.25\ \mathrm{mm}$）近轴光线消弭球差以精确核对 ABCD 高斯焦距与后截距。
    /// 【副作用说明】：纯数值计算验证。
    func testParaxialABCDAgreementBesselAiryAndDawesResolution() throws {
        let abcdAnalyzer = ParaxialABCDAnalyzer()
        let tracer = ConicSurfaceRayTracer()
        let facade = OpticsBenchFacade()

        // 1) ABCD 矩阵 EFL/BFD 与真实近轴微量光线追迹吻合
        for kind in [OpticalPresetKind.singletSphericalRefractor, .achromaticDoubletFraunhofer, .apochromaticTriplet] {
            let train = OpticalInstrumentPresets.buildPreset(kind, autoFocus: false)
            let wavelength = train.primaryWavelengthNm
            let paraxial = try abcdAnalyzer.analyze(train: train, wavelengthNm: wavelength)

            let y0 = 0.20
            let paraxialRay = RayInitialSpec(
                originMM: Vector3D(x: 0.0, y: y0, z: -25.0),
                directionUnit: Vector3D(x: 0.0, y: 0.0, z: 1.0),
                wavelengthNm: wavelength,
                normalizedPupilCoordinate: Vector2D(x: 0.0, y: y0 / max(1.0, train.entrancePupilDiameterMM * 0.5))
            )
            let trace = try tracer.traceRayStrict(paraxialRay, through: train)
            let finalSegment = try XCTUnwrap(trace.segments.last)
            let dir = (finalSegment.endMM - finalSegment.startMM).normalized
            // 从末光学面交点外推到光轴 y == 0 的交点 Z
            let rayFocusZ = finalSegment.startMM.z - finalSegment.startMM.y * (dir.z / dir.y)
            let rayEffectiveFocalLength = -y0 / (dir.y / dir.z)

            XCTAssertEqual(rayFocusZ, paraxial.optimalFocalPlaneZMM, accuracy: 0.15)
            XCTAssertEqual(rayEffectiveFocalLength, paraxial.effectiveFocalLengthMM, accuracy: 0.15)
            XCTAssertGreaterThan(paraxial.backFocalDistanceMM, 100.0)
        }

        // 2) 一阶第一类贝塞尔函数 J1 第一零点 u1 = 3.83170597 & Airy 斑中心强度 == 1.0
        let firstZeroU = BesselSpecialFunctions.circularAiryFirstZeroU
        XCTAssertEqual(firstZeroU, 3.8317, accuracy: 1e-4)
        XCTAssertEqual(BesselSpecialFunctions.besselJ1(0.0), 0.0, accuracy: 1e-15)
        XCTAssertEqual(BesselSpecialFunctions.besselJ1(firstZeroU), 0.0, accuracy: 1e-12)
        XCTAssertEqual(BesselSpecialFunctions.airyNormalizedIntensity(u: 0.0, obstructionRatio: 0.0), 1.0, accuracy: 1e-15)
        XCTAssertEqual(BesselSpecialFunctions.airyNormalizedIntensity(u: firstZeroU, obstructionRatio: 0.0), 0.0, accuracy: 1e-12)

        // 3) Dawes 极限 116 / D(mm) 与双星分辨临界行为
        let apertureMM = 100.0
        let wavelengthNm = 550.0
        let unresolvedDouble = facade.evaluateDoubleStarResolution(
            apertureDiameterMM: apertureMM,
            separationArcseconds: 0.50,
            wavelengthNm: wavelengthNm
        )
        let dawesBorderDouble = facade.evaluateDoubleStarResolution(
            apertureDiameterMM: apertureMM,
            separationArcseconds: 1.20,
            wavelengthNm: wavelengthNm
        )
        let cleanSplitDouble = facade.evaluateDoubleStarResolution(
            apertureDiameterMM: apertureMM,
            separationArcseconds: 2.00,
            wavelengthNm: wavelengthNm
        )

        XCTAssertEqual(unresolvedDouble.dawesLimitArcsec, 116.0 / apertureMM, accuracy: 1e-9)
        XCTAssertFalse(unresolvedDouble.isDawesResolved)
        XCTAssertFalse(unresolvedDouble.isRayleighResolved)

        XCTAssertTrue(dawesBorderDouble.isDawesResolved)
        XCTAssertFalse(dawesBorderDouble.isRayleighResolved)

        XCTAssertTrue(cleanSplitDouble.isDawesResolved)
        XCTAssertTrue(cleanSplitDouble.isRayleighResolved)
        XCTAssertGreaterThan(cleanSplitDouble.contrastDipPercent, 26.0)
    }

    // MARK: - 4. OpticsBenchFacade 全部六大光学预设与六大光学故障闭环检验

    /// 【业务意图】：校验 `OpticsBenchFacade` 在全部 6 种望远镜预设下均顺利完成实时光线追迹与矩阵对照，并完成全部 6 个 `OPT-FAULT-01...06` 故障的注入与修复闭环。
    /// 【边界条件】：验证反光镜预设无色差、消色差与复消色差显著压缩色差以及错误修复参数不会解除当前激活故障。
    /// 【副作用说明】：操作无持久化关联的纯内存 `OpticsBenchFacade` 实例。
    func testOpticsBenchFacadeAllSixPresetsAndAllSixFaultScenarios() async throws {
        let bus = DomainEventBus(clock: FixedTestClock())
        let facade = OpticsBenchFacade(
            initialPreset: .achromaticDoubletFraunhofer,
            eventBus: bus
        )

        // 1) 六大经典光学预设定量对比矩阵
        let matrix = try facade.evaluatePresetComparisonMatrix()
        XCTAssertEqual(matrix.count, OpticalPresetKind.allCases.count)
        XCTAssertEqual(Set(matrix.map(\.presetKind)), Set(OpticalPresetKind.allCases))

        let byKind = Dictionary(uniqueKeysWithValues: matrix.map { ($0.presetKind, $0) })
        let singlet = try XCTUnwrap(byKind[.singletSphericalRefractor])
        let doublet = try XCTUnwrap(byKind[.achromaticDoubletFraunhofer])
        let triplet = try XCTUnwrap(byKind[.apochromaticTriplet])
        let newtonian = try XCTUnwrap(byKind[.newtonianParabolicReflector])
        let cassegrain = try XCTUnwrap(byKind[.cassegrainReflector])

        XCTAssertGreaterThan(abs(singlet.longitudinalChromaticAberrationMM), 5.0)
        XCTAssertLessThan(abs(doublet.longitudinalChromaticAberrationMM), abs(singlet.longitudinalChromaticAberrationMM) * 0.25)
        XCTAssertLessThan(abs(triplet.longitudinalChromaticAberrationMM), abs(doublet.longitudinalChromaticAberrationMM) + 0.2)
        XCTAssertEqual(newtonian.longitudinalChromaticAberrationMM, 0.0, accuracy: 1e-10)
        XCTAssertEqual(cassegrain.longitudinalChromaticAberrationMM, 0.0, accuracy: 1e-10)

        for kind in OpticalPresetKind.allCases {
            let snap = try await facade.switchPreset(kind)
            XCTAssertEqual(snap.train.presetKind, kind)
            XCTAssertGreaterThan(snap.transmittedRayCount, 0)
            XCTAssertTrue(snap.metrics.effectiveFocalLengthMM.isFinite)
        }

        // 2) 全套六大光学故障注入与修复验证（OPT-FAULT-01 ... 06）
        let scenarios = facade.availableFaultScenarios()
        XCTAssertEqual(scenarios.count, 6)
        XCTAssertEqual(Set(scenarios.map(\.id)).count, 6)

        for scenario in scenarios {
            let corruptedSnap = try await facade.injectFaultScenario(id: scenario.id)
            XCTAssertEqual(corruptedSnap.activeFaultScenario?.id, scenario.id)

            // 错误参数名无法修复
            let wrongKey = try await facade.resolveActiveFault(
                proposedParameterKey: "non_existent_key",
                proposedValue: scenario.nominalValue
            )
            XCTAssertFalse(wrongKey.isResolved)
            XCTAssertEqual(wrongKey.scenarioID, scenario.id)

            // 提交坏损值无法修复
            let wrongValue = try await facade.resolveActiveFault(
                proposedParameterKey: scenario.faultParameterKey,
                proposedValue: scenario.faultyValue
            )
            XCTAssertFalse(wrongValue.isResolved)

            // 提交正确参数名与健康标称值：成功恢复并解除 activeFaultScenario
            let repaired = try await facade.resolveActiveFault(
                proposedParameterKey: scenario.faultParameterKey,
                proposedValue: scenario.nominalValue
            )
            XCTAssertTrue(repaired.isResolved)
            XCTAssertNil(repaired.updatedSnapshot.activeFaultScenario)
        }
    }
}
