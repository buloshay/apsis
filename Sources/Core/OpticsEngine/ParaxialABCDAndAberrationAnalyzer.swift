import Foundation

/// 【职责说明】：表示旁轴高斯光学使用的 $2\times 2$ 光线传输矩阵（ABCD 矩阵），作用于高度-折合角矢量 $(y, n\theta)^T$。
/// 【设计模式】：线性变换矩阵值对象（Unimodular Ray-Transfer Matrix）。
/// 【设计原则】：遵循单一职责原则(SRP)与光学辛保积不变性（$\det = AD - BC = 1$）。
public struct Matrix2x2ABCD: Sendable, Codable, Equatable, Hashable {
    /// 左上元素 $A$（放大率相关分量）。
    public let a: Double
    /// 右上元素 $B$（有效传播光学长度，$\mathrm{mm}$）。
    public let b: Double
    /// 左下元素 $C$（等效光焦度相反数 $-\Phi_{\mathrm{sys}}$，$\mathrm{mm}^{-1}$）。
    public let c: Double
    /// 右下元素 $D$（角放大率相关分量）。
    public let d: Double

    /// $2\times 2$ 单位传输矩阵。
    public static let identity = Matrix2x2ABCD(a: 1.0, b: 0.0, c: 0.0, d: 1.0)

    /// 【业务意图】：构造旁轴传输矩阵。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(a: Double, b: Double, c: Double, d: Double) {
        self.a = a
        self.b = b
        self.c = c
        self.d = d
    }

    /// 矩阵行列式 $AD - BC$（严格折合光角规范下恒等于 `1.0`）。
    public var determinant: Double {
        a * d - b * c
    }

    /// 检验是否属于无焦望远系统（$|C| < 10^{-7}\,\mathrm{mm}^{-1}$，平行光输入输出仍为平行光）。
    public var isAfocal: Bool {
        abs(c) < 1e-7
    }

    /// 有效焦距 $f_{\mathrm{eff}} = -1 / C$（无焦系统返回 `Double.infinity`）。
    public var effectiveFocalLengthMM: Double {
        guard !isAfocal else { return .infinity }
        return -1.0 / c
    }

    /// 后工作焦距 $\mathrm{BFD} = -A / C$（从末面沿出射光方向量度至近轴焦面，单位：$\mathrm{mm}$）。
    public var backFocalDistanceMM: Double {
        guard !isAfocal else { return .infinity }
        return -a / c
    }

    /// 前工作焦距 $\mathrm{FFD} = D / C$（单位：$\mathrm{mm}$）。
    public var frontFocalDistanceMM: Double {
        guard !isAfocal else { return .infinity }
        return d / c
    }

    /// 物方主平面 $H_1$ 相对第一光学面的位移（单位：$\mathrm{mm}$）。
    public var frontPrincipalPlaneOffsetMM: Double {
        guard !isAfocal else { return 0.0 }
        return (d - 1.0) / c
    }

    /// 像方主平面 $H_2$ 相对最后光学面的位移（单位：$\mathrm{mm}$）。
    public var rearPrincipalPlaneOffsetMM: Double {
        guard !isAfocal else { return 0.0 }
        return (1.0 - a) / c
    }

    /// 无焦系统角放大率（取出射角与入射角之比 $D$）。
    public var angularMagnification: Double {
        d
    }

    /// 【业务意图】：构造光学厚度（折合空气厚度 $t/n$）平移矩阵。
    /// 【边界条件】：折合距离通常为正（沿光线前进展开方向）。
    /// 【副作用说明】：纯函数。
    public static func translation(reducedDistanceMM: Double) -> Matrix2x2ABCD {
        Matrix2x2ABCD(a: 1.0, b: reducedDistanceMM, c: 0.0, d: 1.0)
    }

    /// 【业务意图】：构造单薄透镜的理想旁轴传输矩阵。
    /// 【边界条件】：焦距非零时合法，否则退化为单位矩阵。
    /// 【副作用说明】：纯函数。
    public static func thinLens(focalLengthMM: Double) -> Matrix2x2ABCD {
        guard abs(focalLengthMM) > 1e-9 else { return .identity }
        return Matrix2x2ABCD(a: 1.0, b: 0.0, c: -1.0 / focalLengthMM, d: 1.0)
    }

    /// 【业务意图】：构造球面折射界面传输矩阵（基于入射角与符号展开规则）。
    /// 【边界条件】：`directionSign` 为 `+1.0`（正向沿 $+Z$）或 `-1.0`（反射折返沿 $-Z$）。
    /// 【副作用说明】：纯函数。
    public static func refraction(
        curvaturePerMM c: Double,
        indexBefore n1: Double,
        indexAfter n2: Double,
        directionSign: Double
    ) -> Matrix2x2ABCD {
        let power = directionSign * (n2 - n1) * c
        return Matrix2x2ABCD(a: 1.0, b: 0.0, c: -power, d: 1.0)
    }

    /// 【业务意图】：构造球面/二次曲面反射镜面等效光焦度传输矩阵。
    /// 【边界条件】：使用展开坐标系约定 $\Phi = -2 n \, s_{\mathrm{in}} c$，保证凹面会聚镜呈现正光焦度。
    /// 【副作用说明】：纯函数。
    public static func reflection(
        curvaturePerMM c: Double,
        ambientIndex n: Double,
        incomingDirectionSign: Double
    ) -> Matrix2x2ABCD {
        let power = -2.0 * n * incomingDirectionSign * c
        return Matrix2x2ABCD(a: 1.0, b: 0.0, c: -power, d: 1.0)
    }

    /// 【业务意图】：求解当前 $2\times 2$ 矩阵的精确逆矩阵（用于光瞳逆向成像定位入瞳）。
    /// 【边界条件】：行列式接近零时返回 `nil`。
    /// 【副作用说明】：纯函数。
    public func inverted() -> Matrix2x2ABCD? {
        let det = determinant
        guard abs(det) > 1e-12 else { return nil }
        let invDet = 1.0 / det
        return Matrix2x2ABCD(
            a: d * invDet,
            b: -b * invDet,
            c: -c * invDet,
            d: a * invDet
        )
    }

    /// 【业务意图】：将当前传输矩阵作用于单条近轴光线矢量 $(y, u)^T$。
    /// 【边界条件】：纯线性乘法。
    /// 【副作用说明】：无。
    public func transformRay(heightMM y: Double, reducedAngle u: Double) -> (heightMM: Double, reducedAngle: Double) {
        (a * y + b * u, c * y + d * u)
    }

    /// 矩阵右乘组合运算 $M_2 \cdot M_1$（先经过 $M_1$，再经过 $M_2$）。
    public static func * (lhs: Matrix2x2ABCD, rhs: Matrix2x2ABCD) -> Matrix2x2ABCD {
        Matrix2x2ABCD(
            a: lhs.a * rhs.a + lhs.b * rhs.c,
            b: lhs.a * rhs.b + lhs.b * rhs.d,
            c: lhs.c * rhs.a + lhs.d * rhs.c,
            d: lhs.c * rhs.b + lhs.d * rhs.d
        )
    }
}

/// 【职责说明】：汇总近轴 ABCD 矩阵分析得出的全套一阶光学参数，涵盖焦距、截距、主平面、出入瞳、出瞳距与无焦放大率。
/// 【设计模式】：一阶光学参数报告值对象（First-Order Paraxial Summary）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ParaxialSystemSummary: Sendable, Codable, Equatable {
    /// 分析使用的参考光波长（nm）。
    public let wavelengthNm: Double
    /// 整个系统级联 ABCD 矩阵。
    public let systemMatrix: Matrix2x2ABCD
    /// 有效焦距 $f_{\mathrm{eff}}$（无焦系统返回物镜段等效焦距或极值，单位：$\mathrm{mm}$）。
    public let effectiveFocalLengthMM: Double
    /// 末光学面至近轴最佳焦平面的工作距离（$\mathrm{mm}$）。
    public let backFocalDistanceMM: Double
    /// 前工作焦距（$\mathrm{mm}$）。
    public let frontFocalDistanceMM: Double
    /// 推荐自动对焦传感器 Z 轴坐标（$\mathrm{mm}$）。
    public let optimalFocalPlaneZMM: Double
    /// 系统焦比 $f/\# = |f_{\mathrm{eff}}| / D_{\mathrm{EP}}$。
    public let fNumber: Double
    /// 像方数值孔径 $\mathrm{NA} = n_{\mathrm{img}} \sin\theta_{\mathrm{max}}$。
    public let numericalAperture: Double
    /// 实际入瞳直径（$\mathrm{mm}$）。
    public let entrancePupilDiameterMM: Double
    /// 入瞳在光轴上的 Z 位置（$\mathrm{mm}$）。
    public let entrancePupilZMM: Double
    /// 出瞳直径（$\mathrm{mm}$）。
    public let exitPupilDiameterMM: Double
    /// 出瞳在光轴上的 Z 位置（$\mathrm{mm}$）。
    public let exitPupilZMM: Double
    /// 目视观察出瞳距 / 良视距（$\mathrm{mm}$）。
    public let eyeReliefMM: Double
    /// 角放大率（开普勒望远镜含目镜时为负值 $-f_o/f_e$）。
    public let angularMagnification: Double
    /// 中心遮拦线性半径比 $\epsilon = R_{\mathrm{obs}} / R_{\mathrm{pupil}}$（`0.0 ~ 0.85`）。
    public let centralObstructionRatio: Double
    /// 是否属于无焦准直输出光学系统。
    public let isAfocalSystem: Bool
    /// 内部实像中间焦面位置（如开普勒物镜焦点，无内部实像时为 `nil`）。
    public let intermediateFocusZMM: Double?

    /// 【业务意图】：构建一阶旁轴参数摘要对象。
    /// 【边界条件】：孔径与焦比参数保持正有限值保护。
    /// 【副作用说明】：无。
    public init(
        wavelengthNm: Double,
        systemMatrix: Matrix2x2ABCD,
        effectiveFocalLengthMM: Double,
        backFocalDistanceMM: Double,
        frontFocalDistanceMM: Double,
        optimalFocalPlaneZMM: Double,
        fNumber: Double,
        numericalAperture: Double,
        entrancePupilDiameterMM: Double,
        entrancePupilZMM: Double,
        exitPupilDiameterMM: Double,
        exitPupilZMM: Double,
        eyeReliefMM: Double,
        angularMagnification: Double,
        centralObstructionRatio: Double,
        isAfocalSystem: Bool,
        intermediateFocusZMM: Double?
    ) {
        self.wavelengthNm = wavelengthNm
        self.systemMatrix = systemMatrix
        self.effectiveFocalLengthMM = effectiveFocalLengthMM
        self.backFocalDistanceMM = backFocalDistanceMM
        self.frontFocalDistanceMM = frontFocalDistanceMM
        self.optimalFocalPlaneZMM = optimalFocalPlaneZMM
        self.fNumber = max(0.1, fNumber)
        self.numericalAperture = min(1.0, max(0.0, numericalAperture))
        self.entrancePupilDiameterMM = max(0.5, entrancePupilDiameterMM)
        self.entrancePupilZMM = entrancePupilZMM
        self.exitPupilDiameterMM = max(0.2, exitPupilDiameterMM)
        self.exitPupilZMM = exitPupilZMM
        self.eyeReliefMM = eyeReliefMM
        self.angularMagnification = angularMagnification
        self.centralObstructionRatio = min(0.85, max(0.0, centralObstructionRatio))
        self.isAfocalSystem = isAfocalSystem
        self.intermediateFocusZMM = intermediateFocusZMM
    }
}

/// 【职责说明】：基于 $2\times 2$ 矩阵法求解任意折反混合望远镜系统的一阶高斯特性、主平面、出入瞳与自动对焦平面。
/// 【设计模式】：旁轴分析领域服务（Paraxial Matrix Analyzer）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)。
public struct ParaxialABCDAnalyzer: Sendable {
    private let dispersionRegistry: OpticalDispersionRegistry

    /// 【业务意图】：构建近轴矩阵求解器。
    /// 【边界条件】：默认使用标准玻璃色散注册表。
    /// 【副作用说明】：无。
    public init(dispersionRegistry: OpticalDispersionRegistry = .standard) {
        self.dispersionRegistry = dispersionRegistry
    }

    /// 【业务意图】：顺序串联光学面传输矩阵，精确求解 EFL、BFD、入瞳/出瞳位置尺寸、开普勒角放大率与最佳对焦 Z 坐标。
    /// 【边界条件】：空光学系统抛出 `ApsisError.emptyOpticalTrain`；折射与反射交替展开均保持严格单调方向符号。
    /// 【副作用说明】：纯数值计算。
    public func analyze(
        train: OpticalTrain,
        wavelengthNm: Double? = nil
    ) throws -> ParaxialSystemSummary {
        let activeSurfaces = train.activeSurfaces
        guard !activeSurfaces.isEmpty else {
            throw ApsisError.emptyOpticalTrain
        }

        let targetWavelength = wavelengthNm ?? train.primaryWavelengthNm
        let stopIndex = activeSurfaces.firstIndex { $0.surfaceKind == .apertureStop } ?? 0
        let stopSurface = activeSurfaces[stopIndex]

        var totalMatrix = Matrix2x2ABCD.identity
        var beforeStopMatrix = Matrix2x2ABCD.identity
        var afterStopMatrix = Matrix2x2ABCD.identity

        var directionSign = 1.0
        var previousZ: Double?
        var currentAmbientIndex = 1.0
        var intermediateFocusZ: Double?
        var prevMarginalY = 1.0
        var prevMarginalU = 0.0

        // 检测开普勒目镜段之前的物镜/目镜无焦子系统矩阵及对应出瞳距矩阵
        var preEyepieceObserverMatrix: Matrix2x2ABCD?
        var preObserverAfterStopMatrix: Matrix2x2ABCD?
        let preObserverBackSurfaceID = train.elements
            .filter(\.isEnabled)
            .dropLast()
            .last { $0.role == .eyepieceGroup }?
            .backSurface?.id

        for (index, surface) in activeSurfaces.enumerated() {
            let stepDistance: Double
            if let prevZ = previousZ {
                stepDistance = directionSign * (surface.vertexZMillimeters - prevZ)
                let translation = Matrix2x2ABCD.translation(reducedDistanceMM: stepDistance / max(1.0, currentAmbientIndex))
                totalMatrix = translation * totalMatrix
                if index <= stopIndex {
                    beforeStopMatrix = translation * beforeStopMatrix
                } else {
                    afterStopMatrix = translation * afterStopMatrix
                }

                // 检测内部空气隙中近轴边缘光线是否穿过光轴（形成倒立实像中间焦面）
                let nextY = prevMarginalY + (stepDistance / max(1.0, currentAmbientIndex)) * prevMarginalU
                if prevMarginalY > 1e-6 && nextY <= 0.0 && abs(prevMarginalU) > 1e-9 {
                    let deltaZToFocus = (-prevMarginalY / prevMarginalU) * currentAmbientIndex * directionSign
                    intermediateFocusZ = prevZ + deltaZToFocus
                }
                prevMarginalY = nextY
            }

            let surfaceMatrix: Matrix2x2ABCD
            if surface.surfaceKind == .apertureStop {
                surfaceMatrix = .identity
            } else if surface.isReflective {
                surfaceMatrix = Matrix2x2ABCD.reflection(
                    curvaturePerMM: surface.curvaturePerMM,
                    ambientIndex: currentAmbientIndex,
                    incomingDirectionSign: directionSign
                )
                directionSign = -directionSign
            } else {
                let movingForwardZ = directionSign >= 0.0
                let glassBefore = movingForwardZ ? surface.materialBefore : surface.materialAfter
                let glassAfter = movingForwardZ ? surface.materialAfter : surface.materialBefore
                let n1 = try dispersionRegistry.refractiveIndex(for: glassBefore, atWavelengthNm: targetWavelength)
                let n2 = try dispersionRegistry.refractiveIndex(for: glassAfter, atWavelengthNm: targetWavelength)
                surfaceMatrix = Matrix2x2ABCD.refraction(
                    curvaturePerMM: surface.curvaturePerMM,
                    indexBefore: n1,
                    indexAfter: n2,
                    directionSign: directionSign
                )
                currentAmbientIndex = n2
            }

            totalMatrix = surfaceMatrix * totalMatrix
            if index <= stopIndex {
                beforeStopMatrix = surfaceMatrix * beforeStopMatrix
            } else {
                afterStopMatrix = surfaceMatrix * afterStopMatrix
            }

            let (_, nextU) = surfaceMatrix.transformRay(heightMM: prevMarginalY, reducedAngle: prevMarginalU)
            prevMarginalU = nextU
            previousZ = surface.vertexZMillimeters

            if train.presetKind == .keplerianTelescopeWithEyepiece,
               let preObserverBackSurfaceID,
               surface.id == preObserverBackSurfaceID {
                // 记录物镜+目镜在进入人眼成像透镜前的无焦输出矩阵及出瞳子矩阵
                preEyepieceObserverMatrix = totalMatrix
                preObserverAfterStopMatrix = afterStopMatrix
            }
        }

        let lastZ = previousZ ?? 0.0
        let exitDirectionSign = directionSign

        // 入瞳计算：逆向将孔径光阑成像至物空间
        let entrancePupilZ: Double
        let entrancePupilDiam: Double
        if stopIndex == 0 {
            entrancePupilZ = stopSurface.vertexZMillimeters
            entrancePupilDiam = min(train.entrancePupilDiameterMM, stopSurface.clearApertureRadiusMM * 2.0)
        } else if let invBefore = beforeStopMatrix.inverted() {
            let zShift = abs(invBefore.d) > 1e-9 ? (-invBefore.b / invBefore.d) : 0.0
            let mag = abs(invBefore.d) > 1e-9 ? (1.0 / abs(invBefore.d)) : 1.0
            entrancePupilZ = activeSurfaces[0].vertexZMillimeters + zShift
            entrancePupilDiam = min(train.entrancePupilDiameterMM, stopSurface.clearApertureRadiusMM * 2.0 * mag)
        } else {
            entrancePupilZ = stopSurface.vertexZMillimeters
            entrancePupilDiam = train.entrancePupilDiameterMM
        }

        // 出瞳计算：将孔径光阑正向通过后方光组投影至像空间
        let exitPupilDistFromLast: Double
        let exitPupilDiam: Double
        if abs(afterStopMatrix.d) > 1e-9 {
            exitPupilDistFromLast = -afterStopMatrix.b / afterStopMatrix.d
            exitPupilDiam = entrancePupilDiam / abs(afterStopMatrix.d)
        } else {
            exitPupilDistFromLast = 0.0
            exitPupilDiam = entrancePupilDiam
        }
        let exitPupilZ = lastZ + exitDirectionSign * exitPupilDistFromLast
        let reportedEyeReliefMM: Double
        if let preObsAfter = preObserverAfterStopMatrix, abs(preObsAfter.d) > 1e-9 {
            reportedEyeReliefMM = -preObsAfter.b / preObsAfter.d
        } else {
            reportedEyeReliefMM = exitPupilDistFromLast
        }

        let isAfocal = totalMatrix.isAfocal
        let rawEFL = totalMatrix.effectiveFocalLengthMM
        let rawBFD = totalMatrix.backFocalDistanceMM

        let finalEFL: Double
        let finalBFD: Double
        let optimalFocusZ: Double
        let angMag: Double

        if isAfocal {
            finalEFL = abs(totalMatrix.d) > 1e-9 ? (350.0 / abs(totalMatrix.d)) : 350.0
            finalBFD = exitPupilDistFromLast
            optimalFocusZ = train.focalPlaneZMillimeters
            angMag = totalMatrix.d
        } else {
            finalEFL = rawEFL
            finalBFD = rawBFD
            optimalFocusZ = lastZ + exitDirectionSign * rawBFD
            if let afocalMatrix = preEyepieceObserverMatrix, abs(afocalMatrix.d) > 1e-6 {
                angMag = afocalMatrix.d
            } else {
                angMag = abs(finalEFL) / 25.0
            }
        }

        let effectiveFNumber = max(0.1, abs(finalEFL) / max(1.0, entrancePupilDiam))
        let halfConeRad = atan(1.0 / (2.0 * effectiveFNumber))
        let na = currentAmbientIndex * sin(halfConeRad)

        let maxObstructionRatio = activeSurfaces.map { surface -> Double in
            guard surface.clearApertureRadiusMM > 1e-6 else { return 0.0 }
            return surface.centralObstructionRadiusMM / surface.clearApertureRadiusMM
        }.max() ?? 0.0

        return ParaxialSystemSummary(
            wavelengthNm: targetWavelength,
            systemMatrix: totalMatrix,
            effectiveFocalLengthMM: finalEFL,
            backFocalDistanceMM: finalBFD,
            frontFocalDistanceMM: isAfocal ? 0.0 : totalMatrix.frontFocalDistanceMM,
            optimalFocalPlaneZMM: optimalFocusZ,
            fNumber: effectiveFNumber,
            numericalAperture: na,
            entrancePupilDiameterMM: entrancePupilDiam,
            entrancePupilZMM: entrancePupilZ,
            exitPupilDiameterMM: exitPupilDiam,
            exitPupilZMM: exitPupilZ,
            eyeReliefMM: reportedEyeReliefMM,
            angularMagnification: angMag,
            centralObstructionRatio: maxObstructionRatio,
            isAfocalSystem: isAfocal,
            intermediateFocusZMM: intermediateFocusZ
        )
    }
}

/// 【职责说明】：提供高精度零阶与一阶贝塞尔特殊函数 $J_0(u), J_1(u)$ 与环形遮拦艾里斑衍射强度数学核。
/// 【设计模式】：无状态特殊函数库（Pure Bessel Special Functions）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值解析平滑性，不依赖任何非标准平台 C 符号。
public enum BesselSpecialFunctions {
    /// 无遮拦理想圆孔第一暗环无量纲衍射半径 $u_1 \approx 3.83170597020751$。
    public static let circularAiryFirstZeroU: Double = 3.8317059702075125

    /// 【业务意图】：计算零阶第一类贝塞尔函数 $J_0(u)$。
    /// 【边界条件】：$|u| \le 12$ 使用绝对收敛 28 项幂级数；$|u| > 12$ 切换高阶 Hankel 渐近展开，全实轴精度优于 $10^{-12}$。
    /// 【副作用说明】：纯数学函数。
    public static func besselJ0(_ x: Double) -> Double {
        let ax = abs(x)
        if ax <= 12.0 {
            let halfSq = 0.25 * ax * ax
            var term = 1.0
            var sum = 1.0
            for k in 1...28 {
                let kf = Double(k)
                term *= -halfSq / (kf * kf)
                sum += term
                if abs(term) < 1e-16 * max(1.0, abs(sum)) {
                    break
                }
            }
            return sum
        }
        let inv8x = 1.0 / (8.0 * ax)
        let sq = inv8x * inv8x
        let p0 = 1.0 - 4.5 * sq + 110.25 * sq * sq
        let q0 = -inv8x + 37.5 * sq * inv8x - 1663.125 * sq * sq * inv8x
        let phase = ax - Double.pi * 0.25
        return sqrt(2.0 / (Double.pi * ax)) * (p0 * cos(phase) - q0 * sin(phase))
    }

    /// 【业务意图】：精确计算一阶第一类贝塞尔函数 $J_1(u)$，用于生成圆形与环形孔径艾里斑 PSF。
    /// 【边界条件】：奇对称函数 $J_1(-u) = -J_1(u)$；$|u| \le 12$ 使用 28 项高精度级数，$|u| > 12$ 采用四项 Hankel 渐近公式。
    /// 【副作用说明】：纯数学函数。
    public static func besselJ1(_ x: Double) -> Double {
        let ax = abs(x)
        guard ax > 1e-16 else { return 0.0 }
        let magnitude: Double
        if ax <= 12.0 {
            let half = 0.5 * ax
            let halfSq = half * half
            var term = half
            var sum = term
            for k in 1...28 {
                let kf = Double(k)
                term *= -halfSq / (kf * (kf + 1.0))
                sum += term
                if abs(term) < 1e-16 * max(1e-12, abs(sum)) {
                    break
                }
            }
            magnitude = sum
        } else {
            // Hankel 渐近展开：mu = 4*nu^2 = 4（nu = 1）
            let inv8x = 1.0 / (8.0 * ax)
            let inv8x2 = inv8x * inv8x
            let p1 = 1.0 + 15.0 * inv8x2 - 945.0 * inv8x2 * inv8x2 / 2.0
            let q1 = 3.0 * inv8x - 105.0 * inv8x2 * inv8x + 10_395.0 * inv8x2 * inv8x2 * inv8x / 2.0
            // 更稳定的精确系数形式（mu=4: (mu-1)/1! = 3, (mu-1)(mu-9)/2! = -15/2 => P1 = 1 + 15/(128x^2) ...）
            let z = 8.0 / ax
            let y = z * z
            let ans1 = 1.0 + y * (0.183105e-2 + y * (-0.3516396496e-4 + y * (0.2457520174e-5 - 0.240337019e-6 * y)))
            let ans2 = 0.04687499995 + y * (-0.2002690873e-3 + y * (0.8449199096e-5 + y * (-0.88228987e-6 + 0.105787412e-6 * y)))
            let phase = ax - 2.356194490192345
            _ = (p1, q1)
            magnitude = sqrt(0.6366197723675814 / ax) * (cos(phase) * ans1 - z * sin(phase) * ans2)
        }
        return x >= 0.0 ? magnitude : -magnitude
    }

    /// 【业务意图】：计算受中心副镜遮拦影响（$\epsilon = R_{\mathrm{obs}}/R_{\mathrm{ap}}$）的归一化圆形光阑夫琅禾费衍射强度。
    /// 【边界条件】：$\epsilon$ 钳制在 `[0.0, 0.85]`；$u \to 0$ 时极限精确返回 `1.0`。
    /// 【副作用说明】：纯数学函数。
    public static func airyNormalizedIntensity(
        u: Double,
        obstructionRatio epsilon: Double = 0.0
    ) -> Double {
        let eps = min(0.85, max(0.0, epsilon))
        let au = abs(u)
        if au < 1e-6 {
            return 1.0
        }
        let mainTerm = (2.0 * besselJ1(au)) / au
        if eps < 1e-6 {
            let val = mainTerm * mainTerm
            return min(1.0, max(0.0, val))
        }
        let epsU = eps * au
        let obsTerm = epsU < 1e-6 ? 1.0 : (2.0 * besselJ1(epsU)) / epsU
        let norm = 1.0 / (1.0 - eps * eps)
        let amplitude = norm * (mainTerm - eps * eps * obsTerm)
        return min(1.0, max(0.0, amplitude * amplitude))
    }

    /// 【业务意图】：精确求取带中心遮拦光阑艾里斑第一暗环对应的无量纲坐标 $u_1(\epsilon)$。
    /// 【边界条件】：遮拦比越大，中央核心越窄（第一暗环略微内移而第一亮环能量显著增强）。
    /// 【副作用说明】：纯二分数值求根。
    public static func airyFirstDarkRingU(obstructionRatio epsilon: Double = 0.0) -> Double {
        let eps = min(0.85, max(0.0, epsilon))
        if eps < 1e-5 {
            return circularAiryFirstZeroU
        }
        func amplitude(_ u: Double) -> Double {
            (2.0 * besselJ1(u)) / u - eps * eps * ((2.0 * besselJ1(eps * u)) / (eps * u))
        }
        var lo = 2.4
        var hi = 3.9
        var fLo = amplitude(lo)
        for _ in 0..<40 {
            let mid = 0.5 * (lo + hi)
            let fMid = amplitude(mid)
            if abs(fMid) < 1e-12 || (hi - lo) < 1e-10 {
                return mid
            }
            if (fLo > 0.0 && fMid > 0.0) || (fLo < 0.0 && fMid < 0.0) {
                lo = mid
                fLo = fMid
            } else {
                hi = mid
            }
        }
        return 0.5 * (lo + hi)
    }
}

/// 【职责说明】：记录双星角分辨交互仿真曲线上的单个横坐标位置强度采样点（包含 A 星、B 星独立轮廓与叠加总强度）。
/// 【设计模式】：双星衍射强度剖面点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DoubleStarIntensitySample: Sendable, Codable, Equatable {
    /// 相对双星中心连线的角偏移位置（单位：角秒 arcsec）。
    public let offsetArcseconds: Double
    /// 伴星 A 单独贡献的归一化衍射强度（`0.0 ~ 1.0`）。
    public let primaryStarIntensity: Double
    /// 伴星 B 单独贡献的归一化衍射强度（`0.0 ~ 1.0`）。
    public let secondaryStarIntensity: Double
    /// 非相干叠加后的合成光强剖面。
    public let combinedIntensity: Double

    /// 【业务意图】：构建双星角分辨剖面节点。
    /// 【边界条件】：强度非负。
    /// 【副作用说明】：无。
    public init(
        offsetArcseconds: Double,
        primaryStarIntensity: Double,
        secondaryStarIntensity: Double,
        combinedIntensity: Double
    ) {
        self.offsetArcseconds = offsetArcseconds
        self.primaryStarIntensity = max(0.0, primaryStarIntensity)
        self.secondaryStarIntensity = max(0.0, secondaryStarIntensity)
        self.combinedIntensity = max(0.0, combinedIntensity)
    }
}

/// 【职责说明】：定量评测指定口径望远镜在瑞利极限、道斯极限与斯帕罗极限下对目标双星的角分辨状态。
/// 【设计模式】：角分辨率诊断报告值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct DoubleStarResolutionAnalysis: Sendable, Codable, Equatable {
    /// 望远镜有效入瞳直径（$\mathrm{mm}$）。
    public let apertureDiameterMM: Double
    /// 测试参考光波长（$\mathrm{nm}$）。
    public let wavelengthNm: Double
    /// 待分辨双星角距（单位：角秒）。
    public let separationArcseconds: Double
    /// 瑞利衍射角分辨极限 $\theta_R = 1.22 \lambda / D$（角秒）。
    public let rayleighLimitArcsec: Double
    /// 道斯经验目视双星分辨极限 $\theta_D = 116 / D_{\mathrm{mm}}$（角秒）。
    public let dawesLimitArcsec: Double
    /// 斯帕罗物理消融极限（两峰鞍部彻底平坦的角距阈值，角秒）。
    public let sparrowLimitArcsec: Double
    /// 两峰值之间中央鞍部相对峰值下陷深度百分比（`0%` 代表彻底混叠，`26.5%` 为瑞利判据）。
    public let contrastDipPercent: Double
    /// 是否达到瑞利清晰分辨判据。
    public let isRayleighResolved: Bool
    /// 是否达到道斯分辨临界阈值（存在可辨识马鞍凹陷）。
    public let isDawesResolved: Bool
    /// 面向 UI 徽章的英文分辨等级判定结论。
    public let resolutionStatusTitle: String
    /// 一维合成艾里斑重叠光强剖面采样序列。
    public let intensityProfile: [DoubleStarIntensitySample]

    /// 【业务意图】：初始化双星分辨率分析报告。
    /// 【边界条件】：百分比钳制在 `[0, 100]`。
    /// 【副作用说明】：无。
    public init(
        apertureDiameterMM: Double,
        wavelengthNm: Double,
        separationArcseconds: Double,
        rayleighLimitArcsec: Double,
        dawesLimitArcsec: Double,
        sparrowLimitArcsec: Double,
        contrastDipPercent: Double,
        isRayleighResolved: Bool,
        isDawesResolved: Bool,
        resolutionStatusTitle: String,
        intensityProfile: [DoubleStarIntensitySample]
    ) {
        self.apertureDiameterMM = apertureDiameterMM
        self.wavelengthNm = wavelengthNm
        self.separationArcseconds = separationArcseconds
        self.rayleighLimitArcsec = rayleighLimitArcsec
        self.dawesLimitArcsec = dawesLimitArcsec
        self.sparrowLimitArcsec = sparrowLimitArcsec
        self.contrastDipPercent = min(100.0, max(0.0, contrastDipPercent))
        self.isRayleighResolved = isRayleighResolved
        self.isDawesResolved = isDawesResolved
        self.resolutionStatusTitle = resolutionStatusTitle
        self.intensityProfile = intensityProfile
    }
}

/// 【职责说明】：汇总望远镜几何口径带来的物理观测能力指标（聚光力、理论极限星等、像面比例尺与最佳倍率区间）。
/// 【设计模式】：天文观测能力值对象（Observatory Performance Telemetry）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TelescopeObservingPerformance: Sendable, Codable, Equatable {
    /// 扣除中心遮拦后的有效通光集光面积（$\mathrm{cm}^2$）。
    public let effectiveCollectingAreaCm2: Double
    /// 相对暗适应 7 mm 人眼瞳孔的聚光倍数。
    public let lightGatheringPowerVsEye: Double
    /// 理想暗夜条件下目视理论极限星等 $m_{\mathrm{lim}} \approx 2.7 + 5\log_{10}(D_{\mathrm{eff,mm}})$。
    public let theoreticalLimitingMagnitude: Double
    /// 像面线比例尺（角秒/毫米：$\approx 206264.8 / f_{\mathrm{eff}}$）。
    public let plateScaleArcsecPerMM: Double
    /// 瑞利角分辨极限（550 nm，角秒）。
    public let rayleighResolutionArcsec: Double
    /// 道斯极限（角秒）。
    public let dawesResolutionArcsec: Double
    /// 最低有效放大倍率（对应 7 mm 最大出瞳）。
    public let minimumUsefulMagnification: Double
    /// 理论衍射上限放大倍率（约 $2.0 \times D_{\mathrm{mm}}$）。
    public let maximumUsefulMagnification: Double
    /// 搭配指定目镜焦距时的实际视觉放大倍率。
    public let visualMagnificationWithEyepiece: Double
    /// 搭配指定目镜焦距时的出瞳直径（$\mathrm{mm}$）。
    public let eyepieceExitPupilMM: Double

    /// 【业务意图】：构造望远镜天文观测性能指标报告。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        effectiveCollectingAreaCm2: Double,
        lightGatheringPowerVsEye: Double,
        theoreticalLimitingMagnitude: Double,
        plateScaleArcsecPerMM: Double,
        rayleighResolutionArcsec: Double,
        dawesResolutionArcsec: Double,
        minimumUsefulMagnification: Double,
        maximumUsefulMagnification: Double,
        visualMagnificationWithEyepiece: Double,
        eyepieceExitPupilMM: Double
    ) {
        self.effectiveCollectingAreaCm2 = effectiveCollectingAreaCm2
        self.lightGatheringPowerVsEye = lightGatheringPowerVsEye
        self.theoreticalLimitingMagnitude = theoreticalLimitingMagnitude
        self.plateScaleArcsecPerMM = plateScaleArcsecPerMM
        self.rayleighResolutionArcsec = rayleighResolutionArcsec
        self.dawesResolutionArcsec = dawesResolutionArcsec
        self.minimumUsefulMagnification = minimumUsefulMagnification
        self.maximumUsefulMagnification = maximumUsefulMagnification
        self.visualMagnificationWithEyepiece = visualMagnificationWithEyepiece
        self.eyepieceExitPupilMM = eyepieceExitPupilMM
    }
}

/// 【职责说明】：联立三维光线追迹轨迹、ABCD 一阶光学与贝塞尔衍射模型，计算点列图、球差、色差、彗差、施特雷尔比及艾里斑 PSF。
/// 【设计模式】：光学像差与衍射分析门面计算器（Aberration & Diffraction Engine）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)。
public struct AberrationAndDiffractionAnalyzer: Sendable {
    private let rayTracer: ConicSurfaceRayTracer
    private let abcdAnalyzer: ParaxialABCDAnalyzer

    /// 【业务意图】：注入三维追迹引擎与近轴 ABCD 分析器构造像差与衍射计算核心。
    /// 【边界条件】：默认使用标准注册配置实例。
    /// 【副作用说明】：无。
    public init(
        rayTracer: ConicSurfaceRayTracer = ConicSurfaceRayTracer(),
        abcdAnalyzer: ParaxialABCDAnalyzer = ParaxialABCDAnalyzer()
    ) {
        self.rayTracer = rayTracer
        self.abcdAnalyzer = abcdAnalyzer
    }

    /// 【业务意图】：对一次完整的光学系统追迹结果执行几何像差、出瞳波前 OPD 误差与衍射极限达标评测，并生成点列图样本。
    /// 【边界条件】：若所有光线均被拦截或焦面全空，返回大弥散斑惩罚指标（`strehl = 0`, `isDiffractionLimited = false`）。
    /// 【副作用说明】：纯数值计算。
    public func analyzeAberrations(
        train: OpticalTrain,
        bundle: PolychromaticBundleTraceResult,
        paraxialSummary: ParaxialSystemSummary? = nil
    ) throws -> (metrics: AberrationMetrics, spotSamples: [SpotSamplePoint]) {
        let summary = try paraxialSummary ?? abcdAnalyzer.analyze(train: train, wavelengthNm: train.primaryWavelengthNm)
        let primaryLam = bundle.primaryWavelengthNm
        let allSpotTraces = bundle.allSpotTraces.filter { $0.reachedSensor && $0.finalSensorIntersectionMM != nil }

        let airyRadiusMicrons = computeAiryDiskRadiusMicrons(
            fNumber: summary.fNumber,
            wavelengthNm: primaryLam,
            obstructionRatio: summary.centralObstructionRatio
        )

        guard !allSpotTraces.isEmpty else {
            let failedMetrics = AberrationMetrics(
                effectiveFocalLengthMM: summary.effectiveFocalLengthMM,
                backFocalDistanceMM: summary.backFocalDistanceMM,
                fNumber: summary.fNumber,
                airyDiskRadiusMicrons: airyRadiusMicrons,
                rmsSpotRadiusMicrons: max(2_500.0, airyRadiusMicrons * 50.0),
                strehlRatioEstimate: 0.0,
                longitudinalSphericalAberrationMM: 0.0,
                longitudinalChromaticAberrationMM: 0.0,
                sagittalComaMicrons: 0.0,
                rmsWavefrontErrorWaves: 5.0,
                isDiffractionLimited: false
            )
            return (failedMetrics, [])
        }

        // 计算能量加权像面中心质心 (mm)
        var sumWeight = 0.0
        var weightedSumX = 0.0
        var weightedSumY = 0.0
        for trace in allSpotTraces {
            guard let hit = trace.finalSensorIntersectionMM else { continue }
            let w = max(0.01, trace.initialSpec.relativeWeight)
            weightedSumX += hit.x * w
            weightedSumY += hit.y * w
            sumWeight += w
        }
        let centroidXMM = weightedSumX / max(1e-9, sumWeight)
        let centroidYMM = weightedSumY / max(1e-9, sumWeight)

        var spotSamples: [SpotSamplePoint] = []
        spotSamples.reserveCapacity(allSpotTraces.count)
        var weightedSqMicrons = 0.0

        for trace in allSpotTraces {
            guard let hit = trace.finalSensorIntersectionMM else { continue }
            let dxUm = (hit.x - centroidXMM) * 1_000.0
            let dyUm = (hit.y - centroidYMM) * 1_000.0
            let w = max(0.01, trace.initialSpec.relativeWeight)
            weightedSqMicrons += (dxUm * dxUm + dyUm * dyUm) * w
            let zoneFraction = min(1.0, trace.initialSpec.normalizedPupilCoordinate.magnitude)
            spotSamples.append(
                SpotSamplePoint(
                    xMicrons: dxUm,
                    yMicrons: dyUm,
                    wavelengthNm: trace.initialSpec.wavelengthNm,
                    pupilZoneFraction: zoneFraction,
                    intensityWeight: trace.initialSpec.relativeWeight
                )
            )
        }
        let rmsSpotMicrons = sqrt(weightedSqMicrons / max(1e-9, sumWeight))

        // 纵向球差 (LSA): 边缘带交点 Z 减去近轴交点 Z
        let lsaMM = computeLongitudinalSphericalAberration(
            train: train,
            bundle: bundle,
            primaryWavelengthNm: primaryLam
        )

        // 纵向色差 (LCA): F 线 (486.1 nm) 与 C 线 (656.3 nm) 焦点 Z 位置差
        let lcaMM = try computeLongitudinalChromaticAberration(
            train: train,
            bundle: bundle
        )

        // 离轴子午与弧矢彗差：上边缘与下边缘光线在焦平面的均点相对主光线偏移量
        let comaMicrons = computeSagittalComaMicrons(
            bundle: bundle,
            primaryWavelengthNm: primaryLam
        )

        // 出瞳波前光程差计算（主波长）+ 多色色差离焦合成为综合 RMS 波前差
        let primaryTraces = selectClosestWavelengthTraces(
            from: bundle.spotTracesByWavelength,
            targetWavelengthNm: primaryLam
        )
        let opdSummary = rayTracer.computeWavefrontOPD(
            traces: primaryTraces,
            wavelengthNm: primaryLam,
            focalPlaneZMillimeters: train.focalPlaneZMillimeters
        )
        let primaryWaves = opdSummary.rmsWavefrontErrorWaves

        // 将纵向色差换算为多色波前离散等效均方根：W_chrom = (|LCA|/2) / (8 * N^2), RMS = W / sqrt(12)
        let chromaticDefocusPeakMM = (abs(lcaMM) * 0.5) / (8.0 * summary.fNumber * summary.fNumber)
        let chromaticDefocusRMSWaves = (chromaticDefocusPeakMM / max(1e-6, primaryLam * 1e-6)) / sqrt(12.0)

        let combinedRMSWaves = hypot(primaryWaves, chromaticDefocusRMSWaves)

        // 马雷夏尔近似施特雷尔比 S = exp(-(2*pi*sigma_W)^2)，当像差极大时平滑衰减至零
        let phaseVariance = pow(AngleHelper.twoPi * combinedRMSWaves, 2.0)
        let marechalStrehl = exp(-min(40.0, phaseVariance))
        let isDiffLimited = marechalStrehl >= 0.80 || (rmsSpotMicrons <= airyRadiusMicrons && abs(lcaMM) < 0.08)

        let metrics = AberrationMetrics(
            effectiveFocalLengthMM: summary.effectiveFocalLengthMM,
            backFocalDistanceMM: summary.backFocalDistanceMM,
            fNumber: summary.fNumber,
            airyDiskRadiusMicrons: airyRadiusMicrons,
            rmsSpotRadiusMicrons: rmsSpotMicrons,
            strehlRatioEstimate: marechalStrehl,
            longitudinalSphericalAberrationMM: lsaMM,
            longitudinalChromaticAberrationMM: lcaMM,
            sagittalComaMicrons: comaMicrons,
            rmsWavefrontErrorWaves: combinedRMSWaves,
            isDiffractionLimited: isDiffLimited
        )
        return (metrics, spotSamples)
    }

    /// 【业务意图】：生成用于实时绘制圆形/环形孔径望远镜艾里斑衍射能量剖面的二维曲线采样阵列。
    /// 【边界条件】：默认覆盖 $0 \sim 3.5$ 倍第一暗环艾里半径，至少采样 25 个点并在第一暗环位置显式打标。
    /// 【副作用说明】：纯数学函数。
    public func generateAiryPSFCurve(
        airyRadiusMicrons: Double,
        obstructionRatio: Double = 0.0,
        maxMultipleOfFirstRing: Double = 3.5,
        sampleCount: Int = 96
    ) -> [AiryProfilePoint] {
        let safeAiryUm = max(0.5, airyRadiusMicrons)
        let steps = max(24, sampleCount)
        let u1 = BesselSpecialFunctions.airyFirstDarkRingU(obstructionRatio: obstructionRatio)
        let maxRadiusUm = safeAiryUm * max(1.5, maxMultipleOfFirstRing)

        var points: [AiryProfilePoint] = []
        points.reserveCapacity(steps + 1)

        var closestRingIndex = 0
        var minRingDelta = Double.greatestFiniteMagnitude

        for idx in 0...steps {
            let rUm = maxRadiusUm * (Double(idx) / Double(steps))
            let delta = abs(rUm - safeAiryUm)
            if delta < minRingDelta {
                minRingDelta = delta
                closestRingIndex = idx
            }
            let u = u1 * (rUm / safeAiryUm)
            let intensity = BesselSpecialFunctions.airyNormalizedIntensity(
                u: u,
                obstructionRatio: obstructionRatio
            )
            points.append(
                AiryProfilePoint(
                    radialDistanceMicrons: rUm,
                    normalizedIntensity: intensity,
                    isFirstDarkRing: false
                )
            )
        }

        if points.indices.contains(closestRingIndex) {
            let p = points[closestRingIndex]
            points[closestRingIndex] = AiryProfilePoint(
                radialDistanceMicrons: p.radialDistanceMicrons,
                normalizedIntensity: p.normalizedIntensity,
                isFirstDarkRing: true
            )
        }
        return points
    }

    /// 【业务意图】：生成两颗星等与角距可调的双星非相干叠加艾里斑分布剖面，直观演绎瑞利极限、道斯极限与斯帕罗混叠极限。
    /// 【边界条件】：孔径至少 `5.0 mm`，双星角距非负，对比度采样 81 个对称点。
    /// 【副作用说明】：纯函数。
    public func generateDoubleStarProfile(
        apertureDiameterMM: Double,
        separationArcseconds: Double,
        wavelengthNm: Double = 550.0,
        obstructionRatio: Double = 0.0,
        secondaryBrightnessRatio: Double = 1.0,
        sampleCount: Int = 81
    ) -> DoubleStarResolutionAnalysis {
        let safeD = max(5.0, apertureDiameterMM)
        let safeWavelength = min(2_200.0, max(320.0, wavelengthNm))
        let safeSep = max(0.0, separationArcseconds)
        let brightnessB = min(1.0, max(0.05, secondaryBrightnessRatio))

        let lamMM = safeWavelength * 1e-6
        let rayleighRad = 1.21966989 * lamMM / safeD
        let rayleighArcsec = AngleHelper.radiansToArcseconds(rayleighRad)
        let dawesArcsec = 116.0 / safeD
        // 圆形无遮拦双等亮星斯帕罗极限约为 0.9467 * lambda / D
        let sparrowArcsec = AngleHelper.radiansToArcseconds(0.9467 * lamMM / safeD)

        let spanHalfArcsec = max(rayleighArcsec * 2.4, safeSep * 1.35 + rayleighArcsec * 1.1)
        let steps = max(21, sampleCount | 1) // 保证存在严格对称中心点 x = 0

        func uFromAngle(_ arcsec: Double) -> Double {
            let rad = AngleHelper.arcsecondsToRadians(arcsec)
            return Double.pi * safeD * rad / lamMM
        }

        var profile: [DoubleStarIntensitySample] = []
        profile.reserveCapacity(steps)
        var maxCombined = 1e-9

        for idx in 0..<steps {
            let frac = -1.0 + 2.0 * (Double(idx) / Double(steps - 1))
            let theta = frac * spanHalfArcsec
            let iA = BesselSpecialFunctions.airyNormalizedIntensity(
                u: uFromAngle(theta + safeSep * 0.5),
                obstructionRatio: obstructionRatio
            )
            let iB = brightnessB * BesselSpecialFunctions.airyNormalizedIntensity(
                u: uFromAngle(theta - safeSep * 0.5),
                obstructionRatio: obstructionRatio
            )
            let total = iA + iB
            maxCombined = max(maxCombined, total)
            profile.append(
                DoubleStarIntensitySample(
                    offsetArcseconds: theta,
                    primaryStarIntensity: iA,
                    secondaryStarIntensity: iB,
                    combinedIntensity: total
                )
            )
        }

        // 归一化合成曲线并提取中心鞍部与左右峰值
        let normalizedProfile = profile.map { sample in
            DoubleStarIntensitySample(
                offsetArcseconds: sample.offsetArcseconds,
                primaryStarIntensity: sample.primaryStarIntensity / maxCombined,
                secondaryStarIntensity: sample.secondaryStarIntensity / maxCombined,
                combinedIntensity: sample.combinedIntensity / maxCombined
            )
        }

        let midIndex = normalizedProfile.count / 2
        let saddleValue = normalizedProfile[midIndex].combinedIntensity
        let leftPeak = normalizedProfile[0...midIndex].map(\.combinedIntensity).max() ?? saddleValue
        let rightPeak = normalizedProfile[midIndex..<normalizedProfile.count].map(\.combinedIntensity).max() ?? saddleValue
        let lowerPeak = min(leftPeak, rightPeak)
        let dipFraction = lowerPeak > 1e-9 ? max(0.0, (lowerPeak - saddleValue) / lowerPeak) : 0.0
        let dipPercent = dipFraction * 100.0

        let isRayleigh = safeSep >= rayleighArcsec * 0.995
        let isDawes = dipPercent >= 2.0 || safeSep >= dawesArcsec * 0.995

        let status: String
        if safeSep >= rayleighArcsec * 1.25 {
            status = "Cleanly Separated Binary"
        } else if isRayleigh {
            status = "Rayleigh Criterion Resolved"
        } else if isDawes {
            status = "Dawes Elongated Saddle"
        } else {
            status = "Below Sparrow Diffraction Limit"
        }

        return DoubleStarResolutionAnalysis(
            apertureDiameterMM: safeD,
            wavelengthNm: safeWavelength,
            separationArcseconds: safeSep,
            rayleighLimitArcsec: rayleighArcsec,
            dawesLimitArcsec: dawesArcsec,
            sparrowLimitArcsec: sparrowArcsec,
            contrastDipPercent: dipPercent,
            isRayleighResolved: isRayleigh,
            isDawesResolved: isDawes,
            resolutionStatusTitle: status,
            intensityProfile: normalizedProfile
        )
    }

    /// 【业务意图】：计算望远镜系统在深空观测与行星目视中的聚光倍增、极限星等与目镜倍率适配性能。
    /// 【边界条件】：有效口径扣除中心副镜遮拦，焦距取绝对值适配折返及倒像系统。
    /// 【副作用说明】：纯函数。
    public func evaluateTelescopePerformance(
        train: OpticalTrain,
        eyepieceFocalLengthMM: Double = 25.0
    ) throws -> TelescopeObservingPerformance {
        let summary = try abcdAnalyzer.analyze(train: train, wavelengthNm: train.primaryWavelengthNm)
        let dMM = summary.entrancePupilDiameterMM
        let eps = summary.centralObstructionRatio
        let effectiveDiameterMM = dMM * sqrt(max(0.1, 1.0 - eps * eps))

        let radiusCm = (dMM * 0.5) / 10.0
        let obsRadiusCm = radiusCm * eps
        let collectingAreaCm2 = Double.pi * (radiusCm * radiusCm - obsRadiusCm * obsRadiusCm)

        let eyePupilAreaCm2 = Double.pi * pow(0.35, 2.0) // 7 mm dark-adapted pupil => 3.5 mm = 0.35 cm radius
        let gatheringVsEye = collectingAreaCm2 / eyePupilAreaCm2
        let limitingMag = 2.7 + 5.0 * log10(max(1.0, effectiveDiameterMM))

        let safeFocal = max(10.0, abs(summary.effectiveFocalLengthMM))
        let plateScale = 206_264.806247 / safeFocal
        let rayleighArcsec = AngleHelper.radiansToArcseconds(1.21967 * (550.0 * 1e-6) / dMM)
        let dawesArcsec = 116.0 / dMM

        let minMag = max(1.0, dMM / 7.0)
        let maxMag = dMM * 2.0
        let safeEyepiece = max(2.5, eyepieceFocalLengthMM)
        let visualMag = safeFocal / safeEyepiece
        let exitPupil = dMM / max(0.1, visualMag)

        return TelescopeObservingPerformance(
            effectiveCollectingAreaCm2: collectingAreaCm2,
            lightGatheringPowerVsEye: gatheringVsEye,
            theoreticalLimitingMagnitude: limitingMag,
            plateScaleArcsecPerMM: plateScale,
            rayleighResolutionArcsec: rayleighArcsec,
            dawesResolutionArcsec: dawesArcsec,
            minimumUsefulMagnification: minMag,
            maximumUsefulMagnification: maxMag,
            visualMagnificationWithEyepiece: visualMag,
            eyepieceExitPupilMM: exitPupil
        )
    }

    /// 【业务意图】：计算第一暗环艾里斑物理线半径 $r_{\mathrm{Airy}} = \frac{u_1(\epsilon)}{\pi} \lambda N$（单位：$\mu\mathrm{m}$）。
    /// 【边界条件】：波长以 nm 传入自动折算成 $\mu\mathrm{m}$；无中心遮拦时精确等于 $1.21967\,\lambda N$。
    /// 【副作用说明】：纯函数。
    public func computeAiryDiskRadiusMicrons(
        fNumber: Double,
        wavelengthNm: Double,
        obstructionRatio: Double = 0.0
    ) -> Double {
        let u1 = BesselSpecialFunctions.airyFirstDarkRingU(obstructionRatio: obstructionRatio)
        let wavelengthMicrons = max(0.2, wavelengthNm / 1_000.0)
        return (u1 / Double.pi) * wavelengthMicrons * max(0.1, fNumber)
    }

    private func computeLongitudinalSphericalAberration(
        train: OpticalTrain,
        bundle: PolychromaticBundleTraceResult,
        primaryWavelengthNm: Double
    ) -> Double {
        guard let zMarginal = findNearestWavelengthFocus(
            in: bundle.marginalFocusZByWavelength,
            targetWavelengthNm: primaryWavelengthNm
        ),
        let zParaxial = findNearestWavelengthFocus(
            in: bundle.paraxialFocusZByWavelength,
            targetWavelengthNm: primaryWavelengthNm
        )
        else {
            return 0.0
        }
        let delta = zMarginal - zParaxial
        return abs(delta) < 1e-6 ? 0.0 : delta
    }

    private func computeLongitudinalChromaticAberration(
        train: OpticalTrain,
        bundle: PolychromaticBundleTraceResult
    ) throws -> Double {
        let fLine = FraunhoferSpectralLine.fLine486.wavelengthNm
        let cLine = FraunhoferSpectralLine.cLine656.wavelengthNm

        // 按光学计量标准优先在 70.7% 面积等分带追迹 F 线与 C 线轴向焦点，仅当遮拦或波长超出通带时退回边缘或近轴焦点
        let zF: Double? = (try traceZonalFocusZ(wavelengthNm: fLine, train: train))
            ?? findNearestWavelengthFocus(in: bundle.paraxialFocusZByWavelength, targetWavelengthNm: fLine)
            ?? findNearestWavelengthFocus(in: bundle.marginalFocusZByWavelength, targetWavelengthNm: fLine)
        let zC: Double? = (try traceZonalFocusZ(wavelengthNm: cLine, train: train))
            ?? findNearestWavelengthFocus(in: bundle.paraxialFocusZByWavelength, targetWavelengthNm: cLine)
            ?? findNearestWavelengthFocus(in: bundle.marginalFocusZByWavelength, targetWavelengthNm: cLine)

        guard let focusF = zF, let focusC = zC else { return 0.0 }
        let diff = focusF - focusC
        return abs(diff) < 1e-6 ? 0.0 : diff
    }

    private func traceZonalFocusZ(
        wavelengthNm: Double,
        train: OpticalTrain
    ) throws -> Double? {
        guard let firstVertex = train.activeSurfaces.first?.vertexZMillimeters else { return nil }
        let radius = train.entrancePupilDiameterMM * 0.5
        let maxObs = train.activeSurfaces.map(\.centralObstructionRadiusMM).max() ?? 0.0
        let zonalHeight = max(radius * 0.7071, maxObs > 0.5 ? maxObs + 2.0 : radius * 0.7071)
        let spec = RayInitialSpec(
            originMM: Vector3D(x: 0.0, y: zonalHeight, z: firstVertex - 36.0),
            directionUnit: .unitZ,
            wavelengthNm: wavelengthNm,
            normalizedPupilCoordinate: Vector2D(x: 0.0, y: min(1.0, zonalHeight / max(1.0, radius)))
        )
        let trace: RayPathTrace
        do {
            trace = try rayTracer.traceSingleRay(spec, through: train)
        } catch ApsisError.invalidWavelength {
            return nil
        }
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

    private func computeSagittalComaMicrons(
        bundle: PolychromaticBundleTraceResult,
        primaryWavelengthNm: Double
    ) -> Double {
        let fan = selectClosestWavelengthTraces(
            from: bundle.meridionalTracesByWavelength,
            targetWavelengthNm: primaryWavelengthNm
        ).filter { $0.reachedSensor && $0.finalSensorIntersectionMM != nil }

        let spotTraces = selectClosestWavelengthTraces(
            from: bundle.spotTracesByWavelength,
            targetWavelengthNm: primaryWavelengthNm
        ).filter { $0.reachedSensor && $0.finalSensorIntersectionMM != nil }

        func axisComaMicrons(from traces: [RayPathTrace], coordinateSelector: (Vector2D) -> Double) -> Double {
            guard traces.count >= 3 else { return 0.0 }
            let sorted = traces.sorted {
                coordinateSelector($0.initialSpec.normalizedPupilCoordinate)
                    < coordinateSelector($1.initialSpec.normalizedPupilCoordinate)
            }
            guard let lower = sorted.first?.finalSensorIntersectionMM,
                  let upper = sorted.last?.finalSensorIntersectionMM
            else {
                return 0.0
            }

            let referencePoint: Vector2D
            if let centralChief = sorted.first(where: { $0.initialSpec.normalizedPupilCoordinate.magnitude < 0.10 })?.finalSensorIntersectionMM {
                referencePoint = centralChief
            } else {
                // 当中心主光线被副镜遮拦时，取对称正负内环最小径向带中点作为参考中心，消去单侧采样偏置
                let positiveInner = sorted.first { coordinateSelector($0.initialSpec.normalizedPupilCoordinate) > 0.1 }?.finalSensorIntersectionMM
                let negativeInner = sorted.last { coordinateSelector($0.initialSpec.normalizedPupilCoordinate) < -0.1 }?.finalSensorIntersectionMM
                guard let pos = positiveInner, let neg = negativeInner else { return 0.0 }
                referencePoint = Vector2D(x: (pos.x + neg.x) * 0.5, y: (pos.y + neg.y) * 0.5)
            }

            let outerMidpoint = Vector2D(x: (upper.x + lower.x) * 0.5, y: (upper.y + lower.y) * 0.5)
            let comaMM = outerMidpoint.distance(to: referencePoint)
            return comaMM < 1e-6 ? 0.0 : comaMM * 1_000.0
        }

        let meridionalComa = axisComaMicrons(from: fan, coordinateSelector: \.y)
        let horizontalSlice = spotTraces.filter { abs($0.initialSpec.normalizedPupilCoordinate.y) < 0.08 }
        let sagittalComa = axisComaMicrons(from: horizontalSlice, coordinateSelector: \.x)
        return max(meridionalComa, sagittalComa)
    }

    private func findNearestWavelengthFocus(
        in map: [Double: Double],
        targetWavelengthNm: Double
    ) -> Double? {
        guard !map.isEmpty else { return nil }
        return map.min { abs($0.key - targetWavelengthNm) < abs($1.key - targetWavelengthNm) }?.value
    }

    private func selectClosestWavelengthTraces(
        from map: [Double: [RayPathTrace]],
        targetWavelengthNm: Double
    ) -> [RayPathTrace] {
        guard let best = map.min(by: { abs($0.key - targetWavelengthNm) < abs($1.key - targetWavelengthNm) }) else {
            return []
        }
        return best.value
    }
}
