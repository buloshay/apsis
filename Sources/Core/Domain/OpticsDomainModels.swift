import Foundation

/// 【职责说明】：标识光学实验台支持的标准光学玻璃与晶体材料类型，对应精准 Sellmeier 色散系数库。
/// 【设计模式】：材质策略索引枚举（Material Strategy Key）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum OpticalGlassKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 肖特 N-BK7 硼硅冠冕光学玻璃（低色散通用正透镜基准）。
    case nBK7
    /// 肖特 N-F2 燧石火石玻璃（高色散，常与冠冕玻璃配对消色差）。
    case nF2
    /// 氟化钙单晶（极低色散与反常部分色散，用于复消色差 APO 镜组）。
    case caF2
    /// 熔融石英（超低热膨胀，广谱透射紫外至近红外）。
    case fusedSilica
    /// 肖特 N-SF11 高折射率重火石玻璃（适合短焦双胶合物镜匹配）。
    case nSF11
    /// 经典 K9 光学冠冕玻璃。
    case crownK9

    /// 面向 UI 与课程说明的英文材料全称。
    public var displayName: String {
        switch self {
        case .nBK7: return "Schott N-BK7 Crown"
        case .nF2: return "Schott N-F2 Flint"
        case .caF2: return "Calcium Fluoride (CaF2)"
        case .fusedSilica: return "UV Fused Silica"
        case .nSF11: return "Schott N-SF11 Dense Flint"
        case .crownK9: return "Optical Crown K9"
        }
    }

    /// 夫琅禾费 d 线（587.56 nm）基准折射率 $n_d$。
    public var referenceIndexNd: Double {
        switch self {
        case .nBK7: return 1.51680
        case .nF2: return 1.62004
        case .caF2: return 1.43384
        case .fusedSilica: return 1.45846
        case .nSF11: return 1.78472
        case .crownK9: return 1.51630
        }
    }

    /// 阿贝数 $V_d = (n_d - 1) / (n_F - n_C)$，数值越小代表色散越强。
    public var abbeNumberVd: Double {
        switch self {
        case .nBK7: return 64.17
        case .nF2: return 36.37
        case .caF2: return 95.23
        case .fusedSilica: return 67.82
        case .nSF11: return 25.68
        case .crownK9: return 64.06
        }
    }

    /// 玻璃材料密度（$\mathrm{g/cm^3}$）。
    public var densityGramsPerCm3: Double {
        switch self {
        case .nBK7: return 2.51
        case .nF2: return 3.61
        case .caF2: return 3.18
        case .fusedSilica: return 2.20
        case .nSF11: return 4.74
        case .crownK9: return 2.53
        }
    }
}

/// 【职责说明】：定义光学折射/反射面的二次曲面轮廓形状分类。
/// 【设计模式】：几何面型枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum OpticalSurfaceKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 标准球面（圆锥常数 $K = 0$，平行光边缘会产生球差）。
    case spherical
    /// 抛物面（圆锥常数 $K = -1$，轴上无穷远平行光完全消除球差）。
    case parabolic
    /// 双曲面（圆锥常数 $K < -1$，Ritchey-Chrétien 与卡塞格林副镜常用）。
    case hyperbolic
    /// 椭球面（圆锥常数 $-1 < K < 0$ 或 $K > 0$）。
    case elliptical
    /// 光学平面（曲率半径无穷大，如平面折转副镜或滤光片）。
    case flat
    /// 可变孔径光阑（仅截断超界光线，不偏折折射方向）。
    case apertureStop

    /// 面向 UI 显示的英文面型名称。
    public var displayTitle: String {
        switch self {
        case .spherical: return "Spherical"
        case .parabolic: return "Parabolic (K = -1)"
        case .hyperbolic: return "Hyperbolic (K < -1)"
        case .elliptical: return "Elliptical"
        case .flat: return "Optical Flat"
        case .apertureStop: return "Aperture Stop"
        }
    }

    /// 该面型对应的标称二次曲面圆锥常数 $K$。
    public var canonicalConicConstant: Double {
        switch self {
        case .spherical, .flat, .apertureStop: return 0.0
        case .parabolic: return -1.0
        case .hyperbolic: return -1.5
        case .elliptical: return -0.5
        }
    }
}

/// 【职责说明】：精确描述光轴上的单个光学面（曲率半径、圆锥常数、孔径、前后介质及镀膜性质）。
/// 【设计模式】：物理光学面值对象（Optical Surface Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与光学矢高物理自洽性。
public struct OpticalSurface: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 光学面唯一标识。
    public let id: UUID
    /// 英文可读面名称（如 `"Front Crown Surface"`）。
    public var label: String
    /// 二次曲面类型。
    public var surfaceKind: OpticalSurfaceKind
    /// 顶点在光轴 $Z$ 上的位置（单位：$\mathrm{mm}$）。
    public var vertexZMillimeters: Double
    /// 顶点曲率半径 $R$（正值表示曲率中心位于 $+Z$ 右侧；平面或光阑设为 `Double.greatestFiniteMagnitude` 或无穷）。
    public var radiusOfCurvatureMM: Double
    /// 圆锥常数 $K$（0=球面，-1=抛物面）。
    public var conicConstant: Double
    /// 有效通光半孔径（单位：$\mathrm{mm}$）。
    public var clearApertureRadiusMM: Double
    /// 中心遮拦半孔径（牛顿或卡塞格林副镜遮挡，普通透镜为 `0`）。
    public var centralObstructionRadiusMM: Double
    /// 是否为反射镜面。
    public var isReflective: Bool
    /// 光线入射侧介质（`nil` 代表真空/空气 $n=1.0$）。
    public var materialBefore: OpticalGlassKind?
    /// 光线出射侧介质（`nil` 代表空气）。
    public var materialAfter: OpticalGlassKind?
    /// 表面反射率或增透损耗参数（`0.0 ~ 1.0`）。
    public var coatingEfficiency: Double

    /// 【业务意图】：构造单个物理光学表面参数。
    /// 【边界条件】：光阑与通光半径钳制为正；避免非平面表面使用接近 0 的病态曲率半径。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        label: String,
        surfaceKind: OpticalSurfaceKind,
        vertexZMillimeters: Double,
        radiusOfCurvatureMM: Double,
        conicConstant: Double? = nil,
        clearApertureRadiusMM: Double,
        centralObstructionRadiusMM: Double = 0.0,
        isReflective: Bool = false,
        materialBefore: OpticalGlassKind? = nil,
        materialAfter: OpticalGlassKind? = nil,
        coatingEfficiency: Double = 0.985
    ) {
        self.id = id
        self.label = label
        self.surfaceKind = surfaceKind
        self.vertexZMillimeters = vertexZMillimeters
        self.radiusOfCurvatureMM = radiusOfCurvatureMM
        self.conicConstant = conicConstant ?? surfaceKind.canonicalConicConstant
        self.clearApertureRadiusMM = max(0.5, clearApertureRadiusMM)
        self.centralObstructionRadiusMM = max(0.0, min(clearApertureRadiusMM * 0.85, centralObstructionRadiusMM))
        self.isReflective = isReflective
        self.materialBefore = materialBefore
        self.materialAfter = materialAfter
        self.coatingEfficiency = min(1.0, max(0.0, coatingEfficiency))
    }

    /// 曲率 $c = 1 / R$（平面或光阑为 `0.0`）。
    public var curvaturePerMM: Double {
        guard surfaceKind != .flat, surfaceKind != .apertureStop, radiusOfCurvatureMM.isFinite, abs(radiusOfCurvatureMM) > 1e-6 else {
            return 0.0
        }
        return 1.0 / radiusOfCurvatureMM
    }

    /// 【业务意图】：计算径向高度 $r$ 处的精确二次曲面矢高 $z_{\mathrm{sag}}(r) = \frac{c r^2}{1 + \sqrt{1 - (1 + K)c^2 r^2}}$。
    /// 【边界条件】：若根号内小于零（超出圆锥曲面几何定义域）返回 `nil`。
    /// 【副作用说明】：纯函数。
    public func sagittaMillimeters(atRadialHeightMM r: Double) -> Double? {
        let c = curvaturePerMM
        if abs(c) < 1e-12 {
            return 0.0
        }
        let r2 = r * r
        let radicand = 1.0 - (1.0 + conicConstant) * c * c * r2
        guard radicand >= 0.0 else { return nil }
        return (c * r2) / (1.0 + sqrt(radicand))
    }

    /// 【业务意图】：计算与当前光学面同曲率半径基准的标准球面（$K = 0$）在径向高度 $r$ 处的参考矢高，供非球面偏离虚线对比使用。
    /// 【边界条件】：平光面安全返回 `0.0`，根号内小于零（超出球面半孔径几何定义域）时返回 `nil`。
    /// 【副作用说明】：纯函数。
    public func sphericalReferenceSagittaMillimeters(atRadialHeightMM r: Double) -> Double? {
        let c = curvaturePerMM
        if abs(c) < 1e-12 {
            return 0.0
        }
        let r2 = r * r
        let radicand = 1.0 - c * c * r2
        guard radicand >= 0.0 else { return nil }
        return (c * r2) / (1.0 + sqrt(radicand))
    }
}

/// 【职责说明】：标识光学元件在望远镜或光学长凳中的功能定位。
/// 【设计模式】：语义角色枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum OpticalElementRole: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 折射物镜单透镜或胶合组前片。
    case objectiveLens
    /// 消色差负火石匹配透镜。
    case flintCorrectorLens
    /// 主反射镜。
    case primaryMirror
    /// 副反射镜。
    case secondaryMirror
    /// 目镜或焦平面投影镜组。
    case eyepieceGroup
    /// 孔径光阑或遮光挡板。
    case apertureStop
}

/// 【职责说明】：将前后面封装为一个物理望远镜光学元件（如单透镜、反射镜或光阑）。
/// 【设计模式】：组合元件模型（Composite Element）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpticalElement: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 光学元件唯一标识。
    public let id: UUID
    /// 英文元件名称。
    public var name: String
    /// 在系统中的职责角色。
    public var role: OpticalElementRole
    /// 前光学面（光线首先击中）。
    public var frontSurface: OpticalSurface
    /// 后光学面（反射镜或单面光阑为 `nil`）。
    public var backSurface: OpticalSurface?
    /// 主体介质材料（反射镜与光阑为 `nil`）。
    public var glassKind: OpticalGlassKind?
    /// 是否参与当前光线追迹（支持用户隔离单个元件对比像差）。
    public var isEnabled: Bool

    /// 【业务意图】：构建光学镜组元件。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        name: String,
        role: OpticalElementRole,
        frontSurface: OpticalSurface,
        backSurface: OpticalSurface? = nil,
        glassKind: OpticalGlassKind? = nil,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.role = role
        self.frontSurface = frontSurface
        self.backSurface = backSurface
        self.glassKind = glassKind
        self.isEnabled = isEnabled
    }

    /// 元件中心轴向厚度（毫米；单面反射镜返回 `0.0`）。
    public var centerThicknessMM: Double {
        guard let backSurface else { return 0.0 }
        return max(0.0, backSurface.vertexZMillimeters - frontSurface.vertexZMillimeters)
    }

    /// 展开该元件内启用的有序光学面列表。
    public var surfaces: [OpticalSurface] {
        guard isEnabled else { return [] }
        if let backSurface {
            return [frontSurface, backSurface]
        }
        return [frontSurface]
    }
}

/// 【职责说明】：标识光学实验台内建的六大经典望远镜与透镜教学预设。
/// 【设计模式】：预设工厂索引枚举。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum OpticalPresetKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 单片球面冠冕折射镜（强球差与强色差对比基准）。
    case singletSphericalRefractor
    /// 夫琅禾费消色差双胶合/分离双透镜（N-BK7 + N-F2）。
    case achromaticDoubletFraunhofer
    /// 含氟化钙 CaF2 的三片式复消色差物镜（APO）。
    case apochromaticTriplet
    /// 牛顿抛物面主镜反射望远镜（完全无色差、轴上零球差，但具有中心遮拦与衍射十字衍射星芒）。
    case newtonianParabolicReflector
    /// 卡塞格林双曲面折叠反射望远镜（长焦紧凑结构）。
    case cassegrainReflector
    /// 开普勒折射望远镜加目镜放大系统（展示出瞳与角放大率）。
    case keplerianTelescopeWithEyepiece

    /// 面向 UI 菜单的英文预设名称。
    public var displayTitle: String {
        switch self {
        case .singletSphericalRefractor: return "Spherical Singlet Refractor"
        case .achromaticDoubletFraunhofer: return "Fraunhofer Achromatic Doublet"
        case .apochromaticTriplet: return "CaF2 Apochromatic Triplet"
        case .newtonianParabolicReflector: return "Newtonian Parabolic Reflector"
        case .cassegrainReflector: return "Cassegrain Folded Reflector"
        case .keplerianTelescopeWithEyepiece: return "Keplerian Refractor + Eyepiece"
        }
    }
}

/// 【职责说明】：描述可交互调整与序列追迹的完整光学望远镜系统配置。
/// 【设计模式】：系统聚合根值对象（Optical System Aggregate）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpticalTrain: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 光学系统配置唯一标识。
    public let id: UUID
    /// 英文系统标题。
    public var name: String
    /// 预设结构类型。
    public var presetKind: OpticalPresetKind
    /// 按光传播交互顺序排列的光学元件集合。
    public var elements: [OpticalElement]
    /// 入瞳直径（单位：$\mathrm{mm}$）。
    public var entrancePupilDiameterMM: Double
    /// 探测器/焦平面所在的 Z 轴位置（单位：$\mathrm{mm}$）。
    public var focalPlaneZMillimeters: Double
    /// 离轴视场半角（用于观察彗差与场曲，单位：度）。
    public var fieldAngleDeg: Double
    /// 参考设计主波长（单位：$\mathrm{nm}$，默认 e 线 `546.07 nm`）。
    public var primaryWavelengthNm: Double
    /// 是否自动对齐旁轴最佳焦点位置。
    public var isAutoFocusEnabled: Bool

    /// 【业务意图】：构造完整光学系统光路模型。
    /// 【边界条件】：入瞳直径至少 `2.0 mm`，视场角钳制至 `[0, 15]` 度，波长钳制在 `[320, 2200] nm`。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        name: String,
        presetKind: OpticalPresetKind,
        elements: [OpticalElement],
        entrancePupilDiameterMM: Double,
        focalPlaneZMillimeters: Double,
        fieldAngleDeg: Double = 0.0,
        primaryWavelengthNm: Double = 546.07,
        isAutoFocusEnabled: Bool = false
    ) {
        self.id = id
        self.name = name
        self.presetKind = presetKind
        self.elements = elements
        self.entrancePupilDiameterMM = max(2.0, entrancePupilDiameterMM)
        self.focalPlaneZMillimeters = focalPlaneZMillimeters
        self.fieldAngleDeg = min(15.0, max(-15.0, fieldAngleDeg))
        self.primaryWavelengthNm = min(2_200.0, max(320.0, primaryWavelengthNm))
        self.isAutoFocusEnabled = isAutoFocusEnabled
    }

    /// 展开所有已启用元件中的有序追迹表面序列。
    public var activeSurfaces: [OpticalSurface] {
        elements.flatMap(\.surfaces)
    }
}

/// 【职责说明】：描述单条光线的初始入瞳坐标、方向矢量、波长与衍射权重。
/// 【设计模式】：不可变采样光线规格。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RayInitialSpec: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 光线标识。
    public let id: UUID
    /// 发射起始三维坐标（单位：$\mathrm{mm}$）。
    public let originMM: Vector3D
    /// 单位方向矢量。
    public let directionUnit: Vector3D
    /// 单色光波长（单位：$\mathrm{nm}$）。
    public let wavelengthNm: Double
    /// 归一化光瞳坐标 `[-1, 1] x [-1, 1]`。
    public let normalizedPupilCoordinate: Vector2D
    /// 相对能量通量权重。
    public let relativeWeight: Double

    /// 【业务意图】：构建待追迹射线起点参数。
    /// 【边界条件】：内部自动归一化方向矢量。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        originMM: Vector3D,
        directionUnit: Vector3D,
        wavelengthNm: Double,
        normalizedPupilCoordinate: Vector2D,
        relativeWeight: Double = 1.0
    ) {
        self.id = id
        self.originMM = originMM
        self.directionUnit = directionUnit.normalized
        self.wavelengthNm = wavelengthNm
        self.normalizedPupilCoordinate = normalizedPupilCoordinate
        self.relativeWeight = max(0.0, relativeWeight)
    }
}

/// 【职责说明】：记录光线经过相邻两个光学面或到达传感器之间的单段直线传播轨迹。
/// 【设计模式】：不可变几何线段记录。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RaySegment: Sendable, Codable, Equatable, Hashable {
    /// 起点位置（$\mathrm{mm}$）。
    public let startMM: Vector3D
    /// 终点位置（$\mathrm{mm}$）。
    public let endMM: Vector3D
    /// 光线波长（$\mathrm{nm}$）。
    public let wavelengthNm: Double
    /// 本段介质中的折射率。
    public let refractiveIndex: Double
    /// 本段是否由镜面反射产生。
    public let isReflected: Bool
    /// 终止所在光学面 ID（射向传感器末段为 `nil`）。
    public let hitSurfaceID: UUID?

    /// 几何长度（$\mathrm{mm}$）。
    public var geometricLengthMM: Double {
        startMM.distance(to: endMM)
    }

    /// 光程 $\mathrm{OPL} = n \cdot d$（$\mathrm{mm}$）。
    public var opticalPathLengthMM: Double {
        geometricLengthMM * refractiveIndex
    }

    /// 【业务意图】：构建单段光线轨迹。
    /// 【边界条件】：折射率至少为 `1.0`。
    /// 【副作用说明】：无。
    public init(
        startMM: Vector3D,
        endMM: Vector3D,
        wavelengthNm: Double,
        refractiveIndex: Double,
        isReflected: Bool,
        hitSurfaceID: UUID?
    ) {
        self.startMM = startMM
        self.endMM = endMM
        self.wavelengthNm = wavelengthNm
        self.refractiveIndex = max(1.0, refractiveIndex)
        self.isReflected = isReflected
        self.hitSurfaceID = hitSurfaceID
    }
}

/// 【职责说明】：承载单条光线贯穿整个光学系统的完整轨迹、总光程、焦面落点及渐晕/全反射拦截诊断。
/// 【设计模式】：追迹结果值对象（Ray Trace Result）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct RayPathTrace: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 光线路径标识。
    public let id: UUID
    /// 初始发射规格。
    public let initialSpec: RayInitialSpec
    /// 有序几何传播线段列表。
    public let segments: [RaySegment]
    /// 最终落于传感器/焦平面的横向二维偏移（相对光轴，单位：$\mathrm{mm}$；被拦截时为 `nil`）。
    public let finalSensorIntersectionMM: Vector2D?
    /// 累计光程总和（单位：$\mathrm{mm}$）。
    public let opticalPathLengthMM: Double
    /// 若在某光阑或镜面边缘被孔径遮拦（渐晕），记录拦截面 ID。
    public let vignettedAtSurfaceID: UUID?
    /// 是否因全内反射提前终止。
    public let terminatedByTotalInternalReflection: Bool
    /// 射向像面时的会聚半角（单位：弧度）。
    public let exitSlopeAngleRad: Double

    /// 光线是否顺利抵达传感器像面。
    public var reachedSensor: Bool {
        finalSensorIntersectionMM != nil && vignettedAtSurfaceID == nil && !terminatedByTotalInternalReflection
    }

    /// 【业务意图】：初始化完整光线追迹报告。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        initialSpec: RayInitialSpec,
        segments: [RaySegment],
        finalSensorIntersectionMM: Vector2D?,
        opticalPathLengthMM: Double,
        vignettedAtSurfaceID: UUID?,
        terminatedByTotalInternalReflection: Bool,
        exitSlopeAngleRad: Double
    ) {
        self.id = id
        self.initialSpec = initialSpec
        self.segments = segments
        self.finalSensorIntersectionMM = finalSensorIntersectionMM
        self.opticalPathLengthMM = opticalPathLengthMM
        self.vignettedAtSurfaceID = vignettedAtSurfaceID
        self.terminatedByTotalInternalReflection = terminatedByTotalInternalReflection
        self.exitSlopeAngleRad = exitSlopeAngleRad
    }
}

/// 【职责说明】：表示探测器像面点列图（Spot Diagram）中的单个亚微米级光斑落点。
/// 【设计模式】：像面采样点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SpotSamplePoint: Sendable, Codable, Equatable, Hashable {
    /// 相对质心的横向偏移 $x$（单位：$\mu\mathrm{m}$）。
    public let xMicrons: Double
    /// 相对质心的纵向偏移 $y$（单位：$\mu\mathrm{m}$）。
    public let yMicrons: Double
    /// 对应光斑采样波长（$\mathrm{nm}$）。
    public let wavelengthNm: Double
    /// 归一化光瞳径向区域比例（`0.0 ~ 1.0`）。
    public let pupilZoneFraction: Double
    /// 辐射通量相对权重。
    public let intensityWeight: Double

    /// 到像面光斑质心的径向距离（$\mu\mathrm{m}$）。
    public var radialDistanceMicrons: Double {
        hypot(xMicrons, yMicrons)
    }

    /// 【业务意图】：构造点列图采样点。
    /// 【边界条件】：无特殊约束。
    /// 【副作用说明】：无。
    public init(
        xMicrons: Double,
        yMicrons: Double,
        wavelengthNm: Double,
        pupilZoneFraction: Double,
        intensityWeight: Double = 1.0
    ) {
        self.xMicrons = xMicrons
        self.yMicrons = yMicrons
        self.wavelengthNm = wavelengthNm
        self.pupilZoneFraction = min(1.0, max(0.0, pupilZoneFraction))
        self.intensityWeight = max(0.0, intensityWeight)
    }
}

/// 【职责说明】：记录一阶贝塞尔函数 $J_1$ 生成的圆形光阑艾里斑衍射点扩散函数径向强度剖面采样点。
/// 【设计模式】：衍射强度分布采样点。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AiryProfilePoint: Sendable, Codable, Equatable, Hashable {
    /// 距衍射中心的径向距离（$\mu\mathrm{m}$）。
    public let radialDistanceMicrons: Double
    /// 归一化强度 $I(r)/I_0 = [2J_1(u)/u]^2$（`0.0 ~ 1.0`）。
    public let normalizedIntensity: Double
    /// 是否临近第一暗环节点位置。
    public let isFirstDarkRing: Bool

    /// 【业务意图】：初始化艾里斑剖面点。
    /// 【边界条件】：强度钳制在 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        radialDistanceMicrons: Double,
        normalizedIntensity: Double,
        isFirstDarkRing: Bool = false
    ) {
        self.radialDistanceMicrons = radialDistanceMicrons
        self.normalizedIntensity = min(1.0, max(0.0, normalizedIntensity))
        self.isFirstDarkRing = isFirstDarkRing
    }
}

/// 【职责说明】：汇总一次光学追迹得出的全套一阶参数、五种赛德尔像差近似指标与衍射极限达标诊断。
/// 【设计模式】：光学诊断遥测值对象（Metrics Snapshot）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AberrationMetrics: Sendable, Codable, Equatable {
    /// 有效焦距 $f_{\mathrm{eff}}$（单位：$\mathrm{mm}$）。
    public let effectiveFocalLengthMM: Double
    /// 后工作截距 $\mathrm{BFD}$（单位：$\mathrm{mm}$）。
    public let backFocalDistanceMM: Double
    /// 焦比 $f/\# = f_{\mathrm{eff}} / D_{\mathrm{pupil}}$。
    public let fNumber: Double
    /// 第一暗环艾里斑物理半径 $1.22 \lambda N$（单位：$\mu\mathrm{m}$）。
    public let airyDiskRadiusMicrons: Double
    /// 实测几何均方根（RMS）弥散斑半径（单位：$\mu\mathrm{m}$）。
    public let rmsSpotRadiusMicrons: Double
    /// 马雷夏尔近似估算施特雷尔比（Strehl Ratio，`0.0 ~ 1.0`）。
    public let strehlRatioEstimate: Double
    /// 纵向球差（边缘带焦距减去近轴焦距，单位：$\mathrm{mm}$）。
    public let longitudinalSphericalAberrationMM: Double
    /// F 线（486.1 nm）与 C 线（656.3 nm）之间的纵向色差偏移（单位：$\mathrm{mm}$）。
    public let longitudinalChromaticAberrationMM: Double
    /// 离轴彗差矢高（单位：$\mu\mathrm{m}$）。
    public let sagittalComaMicrons: Double
    /// RMS 波前差（以波长倍数 $\lambda$ 计）。
    public let rmsWavefrontErrorWaves: Double
    /// 是否满足瑞利衍射极限判据（$\mathrm{Strehl} \ge 0.80$ 或几何斑落入艾里斑内）。
    public let isDiffractionLimited: Bool

    /// 【业务意图】：构建光学系统像差与衍射评测指标对象。
    /// 【边界条件】：施特雷尔比钳制在 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        effectiveFocalLengthMM: Double,
        backFocalDistanceMM: Double,
        fNumber: Double,
        airyDiskRadiusMicrons: Double,
        rmsSpotRadiusMicrons: Double,
        strehlRatioEstimate: Double,
        longitudinalSphericalAberrationMM: Double,
        longitudinalChromaticAberrationMM: Double,
        sagittalComaMicrons: Double,
        rmsWavefrontErrorWaves: Double,
        isDiffractionLimited: Bool
    ) {
        self.effectiveFocalLengthMM = effectiveFocalLengthMM
        self.backFocalDistanceMM = backFocalDistanceMM
        self.fNumber = max(0.1, fNumber)
        self.airyDiskRadiusMicrons = max(0.0, airyDiskRadiusMicrons)
        self.rmsSpotRadiusMicrons = max(0.0, rmsSpotRadiusMicrons)
        self.strehlRatioEstimate = min(1.0, max(0.0, strehlRatioEstimate))
        self.longitudinalSphericalAberrationMM = longitudinalSphericalAberrationMM
        self.longitudinalChromaticAberrationMM = longitudinalChromaticAberrationMM
        self.sagittalComaMicrons = sagittalComaMicrons
        self.rmsWavefrontErrorWaves = max(0.0, rmsWavefrontErrorWaves)
        self.isDiffractionLimited = isDiffractionLimited
    }
}

/// 【职责说明】：描述光学实验台故障排查挑战中被破坏的镜面曲率、圆锥常数或玻璃牌号。
/// 【设计模式】：故障种子值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct OpticalFaultScenario: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 故障场景唯一编号。
    public let id: String
    /// 英文故障标题。
    public let title: String
    /// 点列图或焦斑呈现的异常症状描述。
    public let symptomSummary: String
    /// 存在缺陷的光学面标签。
    public let faultySurfaceLabel: String
    /// 被篡改的参数名称。
    public let faultParameterKey: String
    /// 标称健康光学参数。
    public let nominalValue: Double
    /// 注入的故障数值。
    public let faultyValue: Double
    /// 面向学习者的诊断抉择题目。
    public let diagnosticQuestion: String
    /// 排障成功后的物理光学原理解析。
    public let resolutionExplanation: String

    /// 【业务意图】：构建光学系统故障注入场景。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        symptomSummary: String,
        faultySurfaceLabel: String,
        faultParameterKey: String,
        nominalValue: Double,
        faultyValue: Double,
        diagnosticQuestion: String,
        resolutionExplanation: String
    ) {
        self.id = id
        self.title = title
        self.symptomSummary = symptomSummary
        self.faultySurfaceLabel = faultySurfaceLabel
        self.faultParameterKey = faultParameterKey
        self.nominalValue = nominalValue
        self.faultyValue = faultyValue
        self.diagnosticQuestion = diagnosticQuestion
        self.resolutionExplanation = resolutionExplanation
    }
}
