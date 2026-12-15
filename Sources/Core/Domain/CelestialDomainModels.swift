import Foundation

/// 【职责说明】：标识全天空与局部天球投影几何变换模型。
/// 【设计模式】：策略模式标识枚举（Strategy Identifier）。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum SkyProjectionKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 保角极射赤平投影（保持星座局部夹角不失真，天空图最常用）。
    case stereographic
    /// 正射半球投影（模拟从无限远太空直视天球穹顶的视觉效果）。
    case orthographic
    /// 等距圆柱投影（全景经纬展平，便于显示黄道带与赤道整体关系）。
    case equirectangular

    /// 面向 UI 控件的纯英文投影名称。
    public var displayTitle: String {
        switch self {
        case .stereographic: return "Stereographic"
        case .orthographic: return "Orthographic Dome"
        case .equirectangular: return "Equirectangular"
        }
    }
}

/// 【职责说明】：描述天球实验室全套观测参数（观测时间儒略日、观测者经纬度、黄赤交角、白道倾角与图层开关）。
/// 【设计模式】：可持久化工作台状态快照。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CelestialRigState: Sendable, Codable, Equatable, Hashable {
    /// 观测参考时刻（力学时/世界时儒略日）。
    public var julianDate: Double
    /// 观测者地理纬度（北正南负，范围 `-90° ~ +90°`）。
    public var observerLatitudeDeg: Double
    /// 观测者地理经度（东正西负，范围 `-180° ~ +180°`）。
    public var observerLongitudeDeg: Double
    /// 观测海拔高度（用于大气折射微调，单位：$\mathrm{m}$）。
    public var observerElevationMeters: Double
    /// 地球自转轴黄赤交角 $\varepsilon$（标称 `23.4393°`，可被调参教学实验改动）。
    public var axialObliquityDeg: Double
    /// 月球白道相对黄道倾角（标称 `5.145°`）。
    public var lunarOrbitInclinationDeg: Double
    /// 投影中心方位角（度，正北 `0°`，正东 `90°`，正南 `180°`）。
    public var skyAimAzimuthDeg: Double
    /// 投影中心仰角（度，地平线 `0°`，天顶 `90°`）。
    public var skyAimAltitudeDeg: Double
    /// 选用的天球投影策略。
    public var projectionKind: SkyProjectionKind
    /// 肉眼/双筒/望远镜星等极限阈值。
    public var limitingMagnitude: Double
    /// 是否绘制星座连线。
    public var showConstellationLines: Bool
    /// 是否绘制黄道与赤道坐标网格。
    public var showEclipticAndEquatorialGrid: Bool
    /// 是否叠加深空梅西耶目标标注。
    public var showDeepSkyCatalog: Bool

    /// 【业务意图】：构建天球实验室状态（默认定位北纬 40.7° 纽约观星基准与 2026 春分前后历元）。
    /// 【边界条件】：地理纬度钳制到 `[-90, 90]`，倾角钳制到 `[0, 90]`。
    /// 【副作用说明】：无。
    public init(
        julianDate: Double = 2_461_120.0,
        observerLatitudeDeg: Double = 40.7128,
        observerLongitudeDeg: Double = -74.0060,
        observerElevationMeters: Double = 25.0,
        axialObliquityDeg: Double = 23.439_291,
        lunarOrbitInclinationDeg: Double = 5.145,
        skyAimAzimuthDeg: Double = 180.0,
        skyAimAltitudeDeg: Double = 45.0,
        projectionKind: SkyProjectionKind = .stereographic,
        limitingMagnitude: Double = 5.5,
        showConstellationLines: Bool = true,
        showEclipticAndEquatorialGrid: Bool = true,
        showDeepSkyCatalog: Bool = true
    ) {
        self.julianDate = julianDate
        self.observerLatitudeDeg = min(90.0, max(-90.0, observerLatitudeDeg))
        self.observerLongitudeDeg = AngleHelper.wrapMinus180To180(observerLongitudeDeg)
        self.observerElevationMeters = max(0.0, observerElevationMeters)
        self.axialObliquityDeg = min(89.9, max(0.0, axialObliquityDeg))
        self.lunarOrbitInclinationDeg = min(45.0, max(0.0, lunarOrbitInclinationDeg))
        self.skyAimAzimuthDeg = AngleHelper.wrapZeroTo360(skyAimAzimuthDeg)
        self.skyAimAltitudeDeg = min(90.0, max(-90.0, skyAimAltitudeDeg))
        self.projectionKind = projectionKind
        self.limitingMagnitude = min(12.0, max(-2.0, limitingMagnitude))
        self.showConstellationLines = showConstellationLines
        self.showEclipticAndEquatorialGrid = showEclipticAndEquatorialGrid
        self.showDeepSkyCatalog = showDeepSkyCatalog
    }
}

/// 【职责说明】：依据摩根-基南恒星光谱分类标识表面温度与黑体色度。
/// 【设计模式】：分类枚举与物理色温映射。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum SpectralClass: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 炽热蓝白超巨星与主序星（> 30,000 K）。
    case O
    /// 蓝白色高温星（10,000 ~ 30,000 K）。
    case B
    /// 纯白色恒星（7,500 ~ 10,000 K）。
    case A
    /// 黄白色恒星（6,000 ~ 7,500 K）。
    case F
    /// 类太阳黄色恒星（5,200 ~ 6,000 K）。
    case G
    /// 橙色低温恒星（3,700 ~ 5,200 K）。
    case K
    /// 红色冷巨星或红矮星（< 3,700 K）。
    case M

    /// 供视觉渲染参考的典型 sRGB 十六进制色值。
    public var starTintHex: String {
        switch self {
        case .O: return "#9BB8FF"
        case .B: return "#B4CCFF"
        case .A: return "#F4F6FF"
        case .F: return "#FFF8E8"
        case .G: return "#FFE5A3"
        case .K: return "#FFC478"
        case .M: return "#FF8F66"
        }
    }
}

/// 【职责说明】：描述基于 Hipparcos J2000 坐标系的真实亮星天文目录条目。
/// 【设计模式】：目录数据实体值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct StarCatalogEntry: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// Hipparcos 编号键（例如 `"HIP_32349"`）。
    public let id: String
    /// 国际天文联合会（IAU）规范英文亮星名。
    public let properName: String
    /// 拜耳命名法编号（例如 `"Alpha Canis Majoris"`）。
    public let bayerDesignation: String
    /// 所属三字母星座缩写（如 `"ORI"`）。
    public let constellationAbbrev: String
    /// J2000 赤经（十进制小时，`0.0 ~ 24.0`）。
    public let rightAscensionHours: Double
    /// J2000 赤纬（十进制度，`-90.0 ~ +90.0`）。
    public let declinationDeg: Double
    /// 约翰逊 V 波段视星等。
    public let apparentMagnitude: Double
    /// $B - V$ 色指数。
    public let colorIndexBV: Double
    /// MK 光谱型大类。
    public let spectralClass: SpectralClass
    /// 距地球精确距离（光年）。
    public let distanceLightYears: Double

    /// 【业务意图】：构建标准 J2000 恒星目录记录。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        properName: String,
        bayerDesignation: String,
        constellationAbbrev: String,
        rightAscensionHours: Double,
        declinationDeg: Double,
        apparentMagnitude: Double,
        colorIndexBV: Double,
        spectralClass: SpectralClass,
        distanceLightYears: Double
    ) {
        self.id = id
        self.properName = properName
        self.bayerDesignation = bayerDesignation
        self.constellationAbbrev = constellationAbbrev
        self.rightAscensionHours = rightAscensionHours
        self.declinationDeg = declinationDeg
        self.apparentMagnitude = apparentMagnitude
        self.colorIndexBV = colorIndexBV
        self.spectralClass = spectralClass
        self.distanceLightYears = distanceLightYears
    }

    /// 根据星等转换为赤道单位球面上的三维笛卡尔单位矢量（J2000 ICRF）。
    public var equatorialUnitVector: Vector3D {
        let raRad = AngleHelper.hoursToRadians(rightAscensionHours)
        let decRad = AngleHelper.degreesToRadians(declinationDeg)
        return Vector3D.fromSpherical(radius: 1.0, azimuthRad: raRad, elevationRad: decRad)
    }
}

/// 【职责说明】：描述星座连线中的单条星际连线段。
/// 【设计模式】：图结构边值对象（Graph Edge）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ConstellationSegment: Sendable, Codable, Equatable, Hashable {
    /// 起始星 ID（对应 `StarCatalogEntry.id`）。
    public let fromStarID: String
    /// 终止星 ID（对应 `StarCatalogEntry.id`）。
    public let toStarID: String

    /// 【业务意图】：构造星座连线线段。
    /// 【边界条件】：两端星体标识符应属于有效目录。
    /// 【副作用说明】：无。
    public init(fromStarID: String, toStarID: String) {
        self.fromStarID = fromStarID
        self.toStarID = toStarID
    }
}

/// 【职责说明】：封装经典星座的完整几何骨架线与天文导航说明。
/// 【设计模式】：复合目录对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ConstellationFigure: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// IAU 三字母星座缩写（如 `"ORI"`）。
    public let id: String
    /// 英文星座名称。
    public let name: String
    /// 拉丁属格名称。
    public let genitiveName: String
    /// 最适宜观测季节与半球指引。
    public let visibilitySeasonNote: String
    /// 构成星图骨架的连线列表。
    public let segments: [ConstellationSegment]
    /// 星座标注中心锚点星 ID。
    public let primaryStarID: String

    /// 【业务意图】：初始化星座图元定义。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        name: String,
        genitiveName: String,
        visibilitySeasonNote: String,
        segments: [ConstellationSegment],
        primaryStarID: String
    ) {
        self.id = id
        self.name = name
        self.genitiveName = genitiveName
        self.visibilitySeasonNote = visibilitySeasonNote
        self.segments = segments
        self.primaryStarID = primaryStarID
    }
}

/// 【职责说明】：区分梅西耶深空天体的物理天体类别。
/// 【设计模式】：枚举标签。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum DeepSkyObjectKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 疏散星团。
    case openCluster
    /// 球状星团。
    case globularCluster
    /// 弥漫发射/反射星云。
    case diffuseNebula
    /// 行星状星云。
    case planetaryNebula
    /// 旋涡星系。
    case spiralGalaxy
    /// 椭圆星系。
    case ellipticalGalaxy
    /// 超新星遗迹。
    case supernovaRemnant

    /// 英文分类显示标签。
    public var displayTitle: String {
        switch self {
        case .openCluster: return "Open Cluster"
        case .globularCluster: return "Globular Cluster"
        case .diffuseNebula: return "Diffuse Nebula"
        case .planetaryNebula: return "Planetary Nebula"
        case .spiralGalaxy: return "Spiral Galaxy"
        case .ellipticalGalaxy: return "Elliptical Galaxy"
        case .supernovaRemnant: return "Supernova Remnant"
        }
    }
}

/// 【职责说明】：刻画梅西耶深空目标天体的真实 J2000 位置、星等、角直径与望远镜观测指引。
/// 【设计模式】：深空目录值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct MessierCatalogEntry: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 梅西耶编号（例如 `"M42"`）。
    public let id: String
    /// 数字索引（1 ~ 110）。
    public let messierNumber: Int
    /// 英文通俗名称。
    public let commonName: String
    /// NGC 交叉编号。
    public let ngcDesignation: String
    /// 深空天体物理分类。
    public let objectKind: DeepSkyObjectKind
    /// 所在星座缩写。
    public let constellationAbbrev: String
    /// J2000 赤经（小时）。
    public let rightAscensionHours: Double
    /// J2000 赤纬（度）。
    public let declinationDeg: Double
    /// 综合视星等。
    public let apparentMagnitude: Double
    /// 视张角尺度（角分）。
    public let angularSizeArcmin: Double
    /// 距离（光年）。
    public let distanceLightYears: Double
    /// 推荐最小望远镜口径（毫米）。
    public let recommendedApertureMM: Double
    /// 英语观测指引说明。
    public let observingNotes: String

    /// 【业务意图】：构建梅西耶深空目标记录。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: String,
        messierNumber: Int,
        commonName: String,
        ngcDesignation: String,
        objectKind: DeepSkyObjectKind,
        constellationAbbrev: String,
        rightAscensionHours: Double,
        declinationDeg: Double,
        apparentMagnitude: Double,
        angularSizeArcmin: Double,
        distanceLightYears: Double,
        recommendedApertureMM: Double,
        observingNotes: String
    ) {
        self.id = id
        self.messierNumber = messierNumber
        self.commonName = commonName
        self.ngcDesignation = ngcDesignation
        self.objectKind = objectKind
        self.constellationAbbrev = constellationAbbrev
        self.rightAscensionHours = rightAscensionHours
        self.declinationDeg = declinationDeg
        self.apparentMagnitude = apparentMagnitude
        self.angularSizeArcmin = angularSizeArcmin
        self.distanceLightYears = distanceLightYears
        self.recommendedApertureMM = recommendedApertureMM
        self.observingNotes = observingNotes
    }
}

/// 【职责说明】：内置经 Hipparcos 与 Messier 星表核对的离线导航亮星、经典星座连线与深空目录。
/// 【设计模式】：静态嵌入式天文星表（Embedded Ephemeris Star Catalog）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯离线确定性。
public enum CelestialReferenceCatalog {
    /// 覆盖南北天极与主要季节标志的 42 颗真实导航与星座骨架亮星（J2000 精确坐标）。
    public static let brightStars: [StarCatalogEntry] = [
        StarCatalogEntry(id: "HIP_32349", properName: "Sirius", bayerDesignation: "Alpha Canis Majoris", constellationAbbrev: "CMA", rightAscensionHours: 6.7525, declinationDeg: -16.7161, apparentMagnitude: -1.46, colorIndexBV: 0.00, spectralClass: .A, distanceLightYears: 8.6),
        StarCatalogEntry(id: "HIP_30438", properName: "Canopus", bayerDesignation: "Alpha Carinae", constellationAbbrev: "CAR", rightAscensionHours: 6.3992, declinationDeg: -52.6957, apparentMagnitude: -0.74, colorIndexBV: 0.15, spectralClass: .F, distanceLightYears: 310.0),
        StarCatalogEntry(id: "HIP_71683", properName: "Rigil Kentaurus", bayerDesignation: "Alpha Centauri", constellationAbbrev: "CEN", rightAscensionHours: 14.6601, declinationDeg: -60.8340, apparentMagnitude: -0.01, colorIndexBV: 0.71, spectralClass: .G, distanceLightYears: 4.37),
        StarCatalogEntry(id: "HIP_69673", properName: "Arcturus", bayerDesignation: "Alpha Bootis", constellationAbbrev: "BOO", rightAscensionHours: 14.2610, declinationDeg: 19.1824, apparentMagnitude: -0.05, colorIndexBV: 1.23, spectralClass: .K, distanceLightYears: 36.7),
        StarCatalogEntry(id: "HIP_91262", properName: "Vega", bayerDesignation: "Alpha Lyrae", constellationAbbrev: "LYR", rightAscensionHours: 18.6156, declinationDeg: 38.7837, apparentMagnitude: 0.03, colorIndexBV: 0.00, spectralClass: .A, distanceLightYears: 25.04),
        StarCatalogEntry(id: "HIP_24608", properName: "Capella", bayerDesignation: "Alpha Aurigae", constellationAbbrev: "AUR", rightAscensionHours: 5.2782, declinationDeg: 45.9980, apparentMagnitude: 0.08, colorIndexBV: 0.80, spectralClass: .G, distanceLightYears: 42.9),
        StarCatalogEntry(id: "HIP_24436", properName: "Rigel", bayerDesignation: "Beta Orionis", constellationAbbrev: "ORI", rightAscensionHours: 5.2423, declinationDeg: -8.2016, apparentMagnitude: 0.13, colorIndexBV: -0.03, spectralClass: .B, distanceLightYears: 863.0),
        StarCatalogEntry(id: "HIP_37279", properName: "Procyon", bayerDesignation: "Alpha Canis Minoris", constellationAbbrev: "CMI", rightAscensionHours: 7.6550, declinationDeg: 5.2250, apparentMagnitude: 0.34, colorIndexBV: 0.42, spectralClass: .F, distanceLightYears: 11.46),
        StarCatalogEntry(id: "HIP_27989", properName: "Betelgeuse", bayerDesignation: "Alpha Orionis", constellationAbbrev: "ORI", rightAscensionHours: 5.9195, declinationDeg: 7.4071, apparentMagnitude: 0.42, colorIndexBV: 1.85, spectralClass: .M, distanceLightYears: 548.0),
        StarCatalogEntry(id: "HIP_97649", properName: "Altair", bayerDesignation: "Alpha Aquilae", constellationAbbrev: "AQL", rightAscensionHours: 19.8464, declinationDeg: 8.8683, apparentMagnitude: 0.76, colorIndexBV: 0.22, spectralClass: .A, distanceLightYears: 16.73),
        StarCatalogEntry(id: "HIP_21421", properName: "Aldebaran", bayerDesignation: "Alpha Tauri", constellationAbbrev: "TAU", rightAscensionHours: 4.5987, declinationDeg: 16.5093, apparentMagnitude: 0.86, colorIndexBV: 1.54, spectralClass: .K, distanceLightYears: 65.3),
        StarCatalogEntry(id: "HIP_80763", properName: "Antares", bayerDesignation: "Alpha Scorpii", constellationAbbrev: "SCO", rightAscensionHours: 16.4901, declinationDeg: -26.4320, apparentMagnitude: 0.96, colorIndexBV: 1.83, spectralClass: .M, distanceLightYears: 550.0),
        StarCatalogEntry(id: "HIP_65474", properName: "Spica", bayerDesignation: "Alpha Virginis", constellationAbbrev: "VIR", rightAscensionHours: 13.4199, declinationDeg: -11.1613, apparentMagnitude: 0.97, colorIndexBV: -0.23, spectralClass: .B, distanceLightYears: 250.0),
        StarCatalogEntry(id: "HIP_37826", properName: "Pollux", bayerDesignation: "Beta Geminorum", constellationAbbrev: "GEM", rightAscensionHours: 7.7553, declinationDeg: 28.0262, apparentMagnitude: 1.14, colorIndexBV: 1.00, spectralClass: .K, distanceLightYears: 33.78),
        StarCatalogEntry(id: "HIP_102098", properName: "Deneb", bayerDesignation: "Alpha Cygni", constellationAbbrev: "CYG", rightAscensionHours: 20.6905, declinationDeg: 45.2803, apparentMagnitude: 1.25, colorIndexBV: 0.09, spectralClass: .A, distanceLightYears: 2615.0),
        StarCatalogEntry(id: "HIP_49669", properName: "Regulus", bayerDesignation: "Alpha Leonis", constellationAbbrev: "LEO", rightAscensionHours: 10.1395, declinationDeg: 11.9672, apparentMagnitude: 1.35, colorIndexBV: -0.11, spectralClass: .B, distanceLightYears: 79.3),
        StarCatalogEntry(id: "HIP_36850", properName: "Castor", bayerDesignation: "Alpha Geminorum", constellationAbbrev: "GEM", rightAscensionHours: 7.5767, declinationDeg: 31.8883, apparentMagnitude: 1.58, colorIndexBV: 0.03, spectralClass: .A, distanceLightYears: 51.0),
        StarCatalogEntry(id: "HIP_25336", properName: "Bellatrix", bayerDesignation: "Gamma Orionis", constellationAbbrev: "ORI", rightAscensionHours: 5.4189, declinationDeg: 6.3497, apparentMagnitude: 1.64, colorIndexBV: -0.22, spectralClass: .B, distanceLightYears: 250.0),
        StarCatalogEntry(id: "HIP_26311", properName: "Alnilam", bayerDesignation: "Epsilon Orionis", constellationAbbrev: "ORI", rightAscensionHours: 5.6036, declinationDeg: -1.2019, apparentMagnitude: 1.69, colorIndexBV: -0.18, spectralClass: .B, distanceLightYears: 1340.0),
        StarCatalogEntry(id: "HIP_25930", properName: "Mintaka", bayerDesignation: "Delta Orionis", constellationAbbrev: "ORI", rightAscensionHours: 5.5334, declinationDeg: -0.2991, apparentMagnitude: 2.23, colorIndexBV: -0.22, spectralClass: .O, distanceLightYears: 1200.0),
        StarCatalogEntry(id: "HIP_26727", properName: "Alnitak", bayerDesignation: "Zeta Orionis", constellationAbbrev: "ORI", rightAscensionHours: 5.6793, declinationDeg: -1.9426, apparentMagnitude: 1.77, colorIndexBV: -0.20, spectralClass: .O, distanceLightYears: 1260.0),
        StarCatalogEntry(id: "HIP_27366", properName: "Saiph", bayerDesignation: "Kappa Orionis", constellationAbbrev: "ORI", rightAscensionHours: 5.7959, declinationDeg: -9.6696, apparentMagnitude: 2.09, colorIndexBV: -0.17, spectralClass: .B, distanceLightYears: 650.0),
        StarCatalogEntry(id: "HIP_11767", properName: "Polaris", bayerDesignation: "Alpha Ursae Minoris", constellationAbbrev: "UMI", rightAscensionHours: 2.5303, declinationDeg: 89.2641, apparentMagnitude: 1.98, colorIndexBV: 0.60, spectralClass: .F, distanceLightYears: 433.0),
        StarCatalogEntry(id: "HIP_54061", properName: "Dubhe", bayerDesignation: "Alpha Ursae Majoris", constellationAbbrev: "UMA", rightAscensionHours: 11.0621, declinationDeg: 61.7510, apparentMagnitude: 1.79, colorIndexBV: 1.07, spectralClass: .K, distanceLightYears: 123.0),
        StarCatalogEntry(id: "HIP_53910", properName: "Merak", bayerDesignation: "Beta Ursae Majoris", constellationAbbrev: "UMA", rightAscensionHours: 11.0307, declinationDeg: 56.3824, apparentMagnitude: 2.37, colorIndexBV: -0.02, spectralClass: .A, distanceLightYears: 79.7),
        StarCatalogEntry(id: "HIP_58001", properName: "Phecda", bayerDesignation: "Gamma Ursae Majoris", constellationAbbrev: "UMA", rightAscensionHours: 11.8972, declinationDeg: 53.6948, apparentMagnitude: 2.44, colorIndexBV: 0.00, spectralClass: .A, distanceLightYears: 83.2),
        StarCatalogEntry(id: "HIP_59774", properName: "Megrez", bayerDesignation: "Delta Ursae Majoris", constellationAbbrev: "UMA", rightAscensionHours: 12.2570, declinationDeg: 57.0326, apparentMagnitude: 3.31, colorIndexBV: 0.08, spectralClass: .A, distanceLightYears: 80.5),
        StarCatalogEntry(id: "HIP_62956", properName: "Alioth", bayerDesignation: "Epsilon Ursae Majoris", constellationAbbrev: "UMA", rightAscensionHours: 12.9005, declinationDeg: 55.9598, apparentMagnitude: 1.77, colorIndexBV: -0.02, spectralClass: .A, distanceLightYears: 82.6),
        StarCatalogEntry(id: "HIP_65378", properName: "Mizar", bayerDesignation: "Zeta Ursae Majoris", constellationAbbrev: "UMA", rightAscensionHours: 13.3988, declinationDeg: 54.9254, apparentMagnitude: 2.27, colorIndexBV: 0.02, spectralClass: .A, distanceLightYears: 82.9),
        StarCatalogEntry(id: "HIP_67301", properName: "Alkaid", bayerDesignation: "Eta Ursae Majoris", constellationAbbrev: "UMA", rightAscensionHours: 13.7923, declinationDeg: 49.3133, apparentMagnitude: 1.86, colorIndexBV: -0.19, spectralClass: .B, distanceLightYears: 103.9),
        StarCatalogEntry(id: "HIP_746", properName: "Caph", bayerDesignation: "Beta Cassiopeiae", constellationAbbrev: "CAS", rightAscensionHours: 0.1529, declinationDeg: 59.1498, apparentMagnitude: 2.27, colorIndexBV: 0.34, spectralClass: .F, distanceLightYears: 54.7),
        StarCatalogEntry(id: "HIP_3179", properName: "Schedar", bayerDesignation: "Alpha Cassiopeiae", constellationAbbrev: "CAS", rightAscensionHours: 0.6751, declinationDeg: 56.5373, apparentMagnitude: 2.24, colorIndexBV: 1.17, spectralClass: .K, distanceLightYears: 228.0),
        StarCatalogEntry(id: "HIP_4427", properName: "Gamma Cassiopeiae", bayerDesignation: "Gamma Cassiopeiae", constellationAbbrev: "CAS", rightAscensionHours: 0.9451, declinationDeg: 60.7167, apparentMagnitude: 2.47, colorIndexBV: -0.15, spectralClass: .B, distanceLightYears: 550.0),
        StarCatalogEntry(id: "HIP_6686", properName: "Ruchbah", bayerDesignation: "Delta Cassiopeiae", constellationAbbrev: "CAS", rightAscensionHours: 1.4303, declinationDeg: 60.2353, apparentMagnitude: 2.68, colorIndexBV: 0.13, spectralClass: .A, distanceLightYears: 99.4),
        StarCatalogEntry(id: "HIP_8886", properName: "Segin", bayerDesignation: "Epsilon Cassiopeiae", constellationAbbrev: "CAS", rightAscensionHours: 1.9066, declinationDeg: 63.6701, apparentMagnitude: 3.37, colorIndexBV: -0.15, spectralClass: .B, distanceLightYears: 410.0),
        StarCatalogEntry(id: "HIP_100453", properName: "Sadr", bayerDesignation: "Gamma Cygni", constellationAbbrev: "CYG", rightAscensionHours: 20.3705, declinationDeg: 40.2567, apparentMagnitude: 2.23, colorIndexBV: 0.67, spectralClass: .F, distanceLightYears: 1800.0),
        StarCatalogEntry(id: "HIP_95947", properName: "Albireo", bayerDesignation: "Beta Cygni", constellationAbbrev: "CYG", rightAscensionHours: 19.5120, declinationDeg: 27.9597, apparentMagnitude: 3.08, colorIndexBV: 1.13, spectralClass: .K, distanceLightYears: 430.0),
        StarCatalogEntry(id: "HIP_97165", properName: "Fawaris", bayerDesignation: "Delta Cygni", constellationAbbrev: "CYG", rightAscensionHours: 19.7496, declinationDeg: 45.1308, apparentMagnitude: 2.87, colorIndexBV: -0.03, spectralClass: .B, distanceLightYears: 165.0),
        StarCatalogEntry(id: "HIP_102488", properName: "Gienah", bayerDesignation: "Epsilon Cygni", constellationAbbrev: "CYG", rightAscensionHours: 20.7702, declinationDeg: 33.9703, apparentMagnitude: 2.48, colorIndexBV: 1.03, spectralClass: .K, distanceLightYears: 72.7),
        StarCatalogEntry(id: "HIP_60718", properName: "Acrux", bayerDesignation: "Alpha Crucis", constellationAbbrev: "CRU", rightAscensionHours: 12.4433, declinationDeg: -63.0991, apparentMagnitude: 0.76, colorIndexBV: -0.24, spectralClass: .B, distanceLightYears: 321.0),
        StarCatalogEntry(id: "HIP_62434", properName: "Mimosa", bayerDesignation: "Beta Crucis", constellationAbbrev: "CRU", rightAscensionHours: 12.7953, declinationDeg: -59.6888, apparentMagnitude: 1.25, colorIndexBV: -0.23, spectralClass: .B, distanceLightYears: 280.0),
        StarCatalogEntry(id: "HIP_61084", properName: "Gacrux", bayerDesignation: "Gamma Crucis", constellationAbbrev: "CRU", rightAscensionHours: 12.5194, declinationDeg: -57.1132, apparentMagnitude: 1.63, colorIndexBV: 1.59, spectralClass: .M, distanceLightYears: 88.6)
    ]

    /// 四大核心导航与几何教学星座骨架连线。
    public static let constellations: [ConstellationFigure] = [
        ConstellationFigure(
            id: "ORI",
            name: "Orion",
            genitiveName: "Orionis",
            visibilitySeasonNote: "Best visible December through March near the celestial equator.",
            segments: [
                ConstellationSegment(fromStarID: "HIP_27989", toStarID: "HIP_25336"),
                ConstellationSegment(fromStarID: "HIP_27989", toStarID: "HIP_26727"),
                ConstellationSegment(fromStarID: "HIP_25336", toStarID: "HIP_25930"),
                ConstellationSegment(fromStarID: "HIP_25930", toStarID: "HIP_26311"),
                ConstellationSegment(fromStarID: "HIP_26311", toStarID: "HIP_26727"),
                ConstellationSegment(fromStarID: "HIP_25930", toStarID: "HIP_24436"),
                ConstellationSegment(fromStarID: "HIP_26727", toStarID: "HIP_27366"),
                ConstellationSegment(fromStarID: "HIP_24436", toStarID: "HIP_27366")
            ],
            primaryStarID: "HIP_26311"
        ),
        ConstellationFigure(
            id: "UMA",
            name: "Ursa Major (Big Dipper)",
            genitiveName: "Ursae Majoris",
            visibilitySeasonNote: "Circumpolar across most mid-northern latitudes year-round; Dubhe and Merak point toward Polaris.",
            segments: [
                ConstellationSegment(fromStarID: "HIP_54061", toStarID: "HIP_53910"),
                ConstellationSegment(fromStarID: "HIP_53910", toStarID: "HIP_58001"),
                ConstellationSegment(fromStarID: "HIP_58001", toStarID: "HIP_59774"),
                ConstellationSegment(fromStarID: "HIP_59774", toStarID: "HIP_54061"),
                ConstellationSegment(fromStarID: "HIP_59774", toStarID: "HIP_62956"),
                ConstellationSegment(fromStarID: "HIP_62956", toStarID: "HIP_65378"),
                ConstellationSegment(fromStarID: "HIP_65378", toStarID: "HIP_67301")
            ],
            primaryStarID: "HIP_54061"
        ),
        ConstellationFigure(
            id: "CAS",
            name: "Cassiopeia",
            genitiveName: "Cassiopeiae",
            visibilitySeasonNote: "Northern circumpolar W-asterism opposing the Big Dipper across Polaris.",
            segments: [
                ConstellationSegment(fromStarID: "HIP_746", toStarID: "HIP_3179"),
                ConstellationSegment(fromStarID: "HIP_3179", toStarID: "HIP_4427"),
                ConstellationSegment(fromStarID: "HIP_4427", toStarID: "HIP_6686"),
                ConstellationSegment(fromStarID: "HIP_6686", toStarID: "HIP_8886")
            ],
            primaryStarID: "HIP_4427"
        ),
        ConstellationFigure(
            id: "CYG",
            name: "Cygnus (Northern Cross)",
            genitiveName: "Cygni",
            visibilitySeasonNote: "High overhead during northern summer and autumn along the Milky Way plane.",
            segments: [
                ConstellationSegment(fromStarID: "HIP_102098", toStarID: "HIP_100453"),
                ConstellationSegment(fromStarID: "HIP_100453", toStarID: "HIP_95947"),
                ConstellationSegment(fromStarID: "HIP_97165", toStarID: "HIP_100453"),
                ConstellationSegment(fromStarID: "HIP_100453", toStarID: "HIP_102488")
            ],
            primaryStarID: "HIP_100453"
        ),
        ConstellationFigure(
            id: "CRU",
            name: "Crux (Southern Cross)",
            genitiveName: "Crucis",
            visibilitySeasonNote: "Signature Southern Hemisphere navigation asterism pointing toward the South Celestial Pole.",
            segments: [
                ConstellationSegment(fromStarID: "HIP_61084", toStarID: "HIP_60718"),
                ConstellationSegment(fromStarID: "HIP_62434", toStarID: "HIP_61084")
            ],
            primaryStarID: "HIP_60718"
        )
    ]

    /// 精选 16 个涵盖星系、星云与星团的经典梅西耶深空天体目录。
    public static let messierObjects: [MessierCatalogEntry] = [
        MessierCatalogEntry(id: "M1", messierNumber: 1, commonName: "Crab Nebula", ngcDesignation: "NGC 1952", objectKind: .supernovaRemnant, constellationAbbrev: "TAU", rightAscensionHours: 5.5755, declinationDeg: 22.0145, apparentMagnitude: 8.4, angularSizeArcmin: 6.0, distanceLightYears: 6500, recommendedApertureMM: 80, observingNotes: "Expanding supernova remnant recorded in 1054 CE; reveals filamentary glow in 100 mm+ apertures."),
        MessierCatalogEntry(id: "M8", messierNumber: 8, commonName: "Lagoon Nebula", ngcDesignation: "NGC 6523", objectKind: .diffuseNebula, constellationAbbrev: "SGR", rightAscensionHours: 18.0633, declinationDeg: -24.3867, apparentMagnitude: 6.0, angularSizeArcmin: 90.0, distanceLightYears: 4100, recommendedApertureMM: 50, observingNotes: "Vast H II emission region bisected by a dark dust lane and embedded open cluster NGC 6530."),
        MessierCatalogEntry(id: "M13", messierNumber: 13, commonName: "Hercules Globular Cluster", ngcDesignation: "NGC 6205", objectKind: .globularCluster, constellationAbbrev: "HER", rightAscensionHours: 16.6950, declinationDeg: 36.4614, apparentMagnitude: 5.8, angularSizeArcmin: 20.0, distanceLightYears: 22200, recommendedApertureMM: 70, observingNotes: "Showcase northern globular cluster containing ~300,000 ancient stars resolvable at 120 mm aperture."),
        MessierCatalogEntry(id: "M27", messierNumber: 27, commonName: "Dumbbell Nebula", ngcDesignation: "NGC 6853", objectKind: .planetaryNebula, constellationAbbrev: "VUL", rightAscensionHours: 19.9933, declinationDeg: 22.7211, apparentMagnitude: 7.5, angularSizeArcmin: 8.0, distanceLightYears: 1360, recommendedApertureMM: 60, observingNotes: "Bright bipolar planetary nebula expelled by a central white dwarf; crisp contrast with O III filters."),
        MessierCatalogEntry(id: "M31", messierNumber: 31, commonName: "Andromeda Galaxy", ngcDesignation: "NGC 224", objectKind: .spiralGalaxy, constellationAbbrev: "AND", rightAscensionHours: 0.7123, declinationDeg: 41.2688, apparentMagnitude: 3.4, angularSizeArcmin: 178.0, distanceLightYears: 2537000, recommendedApertureMM: 35, observingNotes: "Nearest major spiral galaxy, visible to the unaided eye under dark skies and spanning over 3 degrees."),
        MessierCatalogEntry(id: "M42", messierNumber: 42, commonName: "Orion Nebula", ngcDesignation: "NGC 1976", objectKind: .diffuseNebula, constellationAbbrev: "ORI", rightAscensionHours: 5.5881, declinationDeg: -5.3911, apparentMagnitude: 4.0, angularSizeArcmin: 85.0, distanceLightYears: 1344, recommendedApertureMM: 35, observingNotes: "Brilliant stellar nursery south of Orion's Belt; small telescopes cleanly split the Trapezium OB quadruple."),
        MessierCatalogEntry(id: "M44", messierNumber: 44, commonName: "Beehive Cluster", ngcDesignation: "NGC 2632", objectKind: .openCluster, constellationAbbrev: "CNC", rightAscensionHours: 8.6733, declinationDeg: 19.6667, apparentMagnitude: 3.7, angularSizeArcmin: 95.0, distanceLightYears: 577, recommendedApertureMM: 30, observingNotes: "Broad open cluster best framed through binoculars or wide-field short-focus refractors."),
        MessierCatalogEntry(id: "M45", messierNumber: 45, commonName: "Pleiades", ngcDesignation: "Melotte 22", objectKind: .openCluster, constellationAbbrev: "TAU", rightAscensionHours: 3.7900, declinationDeg: 24.1167, apparentMagnitude: 1.6, angularSizeArcmin: 110.0, distanceLightYears: 444, recommendedApertureMM: 25, observingNotes: "Hot blue B-type stars veiled by Merope reflection nebulosity; ideal benchmark for chromatic aberration checks."),
        MessierCatalogEntry(id: "M51", messierNumber: 51, commonName: "Whirlpool Galaxy", ngcDesignation: "NGC 5194", objectKind: .spiralGalaxy, constellationAbbrev: "CVN", rightAscensionHours: 13.4979, declinationDeg: 47.1953, apparentMagnitude: 8.4, angularSizeArcmin: 11.2, distanceLightYears: 23000000, recommendedApertureMM: 130, observingNotes: "Face-on grand-design spiral interacting gravitationally with companion NGC 5195."),
        MessierCatalogEntry(id: "M57", messierNumber: 57, commonName: "Ring Nebula", ngcDesignation: "NGC 6720", objectKind: .planetaryNebula, constellationAbbrev: "LYR", rightAscensionHours: 18.8931, declinationDeg: 33.0292, apparentMagnitude: 8.8, angularSizeArcmin: 1.4, distanceLightYears: 2570, recommendedApertureMM: 90, observingNotes: "Iconic smoke-ring ionized gas shell framed between Sulafat and Sheliak in Lyra."),
        MessierCatalogEntry(id: "M81", messierNumber: 81, commonName: "Bode's Galaxy", ngcDesignation: "NGC 3031", objectKind: .spiralGalaxy, constellationAbbrev: "UMA", rightAscensionHours: 9.9259, declinationDeg: 69.0653, apparentMagnitude: 6.9, angularSizeArcmin: 26.9, distanceLightYears: 11800000, recommendedApertureMM: 70, observingNotes: "High-surface-brightness spiral paired with starburst neighbor M82 in the same wide eyepiece field."),
        MessierCatalogEntry(id: "M87", messierNumber: 87, commonName: "Virgo A", ngcDesignation: "NGC 4486", objectKind: .ellipticalGalaxy, constellationAbbrev: "VIR", rightAscensionHours: 12.5137, declinationDeg: 12.3911, apparentMagnitude: 8.6, angularSizeArcmin: 7.2, distanceLightYears: 53500000, recommendedApertureMM: 100, observingNotes: "Supergiant elliptical core of the Virgo Cluster hosting the Event Horizon Telescope supermassive black hole."),
        MessierCatalogEntry(id: "M104", messierNumber: 104, commonName: "Sombrero Galaxy", ngcDesignation: "NGC 4594", objectKind: .spiralGalaxy, constellationAbbrev: "VIR", rightAscensionHours: 12.6665, declinationDeg: -11.6231, apparentMagnitude: 8.0, angularSizeArcmin: 8.7, distanceLightYears: 29300000, recommendedApertureMM: 100, observingNotes: "Edge-on lenticular-spiral hybrid split sharply by a dark equatorial dust lane.")
    ]
}

/// 【职责说明】：承载某行星在特定观测儒略日和观测地点的日心/地心及地平瞬时星历记录。
/// 【设计模式】：星历计算输出值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PlanetEphemerisRecord: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 行星英文唯一键（如 `"mars"`）。
    public let id: String
    /// 英文天体名。
    public let bodyName: String
    /// 计算参考儒略日。
    public let julianDate: Double
    /// 日心黄道三维坐标（单位：$\mathrm{AU}$）。
    public let heliocentricEclipticPositionAU: Vector3D
    /// 地心距离（单位：$\mathrm{AU}$）。
    public let geocentricDistanceAU: Double
    /// 视赤经（小时）。
    public let rightAscensionHours: Double
    /// 视赤纬（度）。
    public let declinationDeg: Double
    /// 当地地平高度角（度，`-90 ~ +90`）。
    public let altitudeDeg: Double
    /// 当地地平方位角（北 `0°` 顺时针，度）。
    public let azimuthDeg: Double
    /// 估算视星等。
    public let apparentMagnitude: Double
    /// 相位照明比例（`0.0 ~ 1.0`）。
    public let illuminatedFraction: Double
    /// 距太阳角距（度）。
    public let solarElongationDeg: Double
    /// 当前是否处于视逆行期。
    public let isRetrograde: Bool

    /// 判定天体当前是否位于理论地平线之上。
    public var isAboveHorizon: Bool {
        altitudeDeg > 0.0
    }

    /// 【业务意图】：构建行星实时星历计算记录。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        bodyName: String,
        julianDate: Double,
        heliocentricEclipticPositionAU: Vector3D,
        geocentricDistanceAU: Double,
        rightAscensionHours: Double,
        declinationDeg: Double,
        altitudeDeg: Double,
        azimuthDeg: Double,
        apparentMagnitude: Double,
        illuminatedFraction: Double,
        solarElongationDeg: Double,
        isRetrograde: Bool
    ) {
        self.id = id
        self.bodyName = bodyName
        self.julianDate = julianDate
        self.heliocentricEclipticPositionAU = heliocentricEclipticPositionAU
        self.geocentricDistanceAU = geocentricDistanceAU
        self.rightAscensionHours = rightAscensionHours
        self.declinationDeg = declinationDeg
        self.altitudeDeg = altitudeDeg
        self.azimuthDeg = azimuthDeg
        self.apparentMagnitude = apparentMagnitude
        self.illuminatedFraction = min(1.0, max(0.0, illuminatedFraction))
        self.solarElongationDeg = solarElongationDeg
        self.isRetrograde = isRetrograde
    }
}

/// 【职责说明】：表示天球投影后的标准化画布点及反查原始地平/赤道坐标。
/// 【设计模式】：投影转换值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ProjectedSkyPoint: Sendable, Codable, Equatable, Hashable {
    /// 归一化投影平面坐标（标准圆盘半径 `[-1, +1]`）。
    public let normalizedPoint: Vector2D
    /// 原始地平高度角（度）。
    public let altitudeDeg: Double
    /// 原始地平方位角（度）。
    public let azimuthDeg: Double
    /// 是否处于当前视场投影可见半域内。
    public let isVisibleInHemisphere: Bool

    /// 【业务意图】：构造投影平面坐标结果。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        normalizedPoint: Vector2D,
        altitudeDeg: Double,
        azimuthDeg: Double,
        isVisibleInHemisphere: Bool
    ) {
        self.normalizedPoint = normalizedPoint
        self.altitudeDeg = altitudeDeg
        self.azimuthDeg = azimuthDeg
        self.isVisibleInHemisphere = isVisibleInHemisphere
    }
}

/// 【职责说明】：定义日食和月食的物理本影/半影接触分类。
/// 【设计模式】：状态分类枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum EclipseClassification: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 全食（月球本影覆盖地球表面或地球本影完全吞没月球）。
    case total
    /// 环食（月球角半径小于太阳角半径形成伪本影火环）。
    case annular
    /// 全环复合食（沿食带中心线部分地区全食、两端环食）。
    case hybrid
    /// 偏食（仅进入部分本影或盘面部分遮挡）。
    case partial
    /// 半影月食（月球仅掠过地球半影区）。
    case penumbral
    /// 交点偏离过大，无食相发生。
    case none

    /// 面向英语用户的食相名称。
    public var displayTitle: String {
        switch self {
        case .total: return "Total Eclipse"
        case .annular: return "Annular Eclipse"
        case .hybrid: return "Hybrid Eclipse"
        case .partial: return "Partial Eclipse"
        case .penumbral: return "Penumbral Eclipse"
        case .none: return "No Eclipse Alignment"
        }
    }
}

/// 【职责说明】：描述给定瞬间日地月交点对准与圆锥影区投影的完整物理几何快照。
/// 【设计模式】：几何诊断快照值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct EclipseGeometrySnapshot: Sendable, Codable, Equatable, Hashable {
    /// 计算儒略日。
    public let julianDate: Double
    /// 是否为日食几何（否则为月食几何）。
    public let isSolarEclipse: Bool
    /// 食相分类结果。
    public let classification: EclipseClassification
    /// 地心视角下日月中心角距（或反太阳点与月球角距，单位：度）。
    public let centerSeparationDeg: Double
    /// 太阳角半径（或对应高度处地球本影角半径，单位：度）。
    public let primaryDiskAngularRadiusDeg: Double
    /// 月球瞬时视半径（因近地点/远地点距离而变化，单位：度）。
    public let moonAngularRadiusDeg: Double
    /// 地球表面处月球本影/伪本影中心截圆半径（负值表伪本影环食，单位：$\mathrm{km}$）。
    public let umbraRadiusKm: Double
    /// 地球表面处半影半径（单位：$\mathrm{km}$）。
    public let penumbraRadiusKm: Double
    /// 圆面面积遮挡比例（`0.0 ~ 1.0`）。
    public let obscurationFraction: Double
    /// 天文食分（中心距与半径几何比）。
    public let eclipseMagnitude: Double
    /// 月球黄纬绝对值（反映距离黄白交点远近，单位：度）。
    public let lunarEclipticLatitudeDeg: Double

    /// 【业务意图】：构造日食/月食物理几何快照。
    /// 【边界条件】：遮挡率自动钳制至 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        julianDate: Double,
        isSolarEclipse: Bool,
        classification: EclipseClassification,
        centerSeparationDeg: Double,
        primaryDiskAngularRadiusDeg: Double,
        moonAngularRadiusDeg: Double,
        umbraRadiusKm: Double,
        penumbraRadiusKm: Double,
        obscurationFraction: Double,
        eclipseMagnitude: Double,
        lunarEclipticLatitudeDeg: Double
    ) {
        self.julianDate = julianDate
        self.isSolarEclipse = isSolarEclipse
        self.classification = classification
        self.centerSeparationDeg = centerSeparationDeg
        self.primaryDiskAngularRadiusDeg = primaryDiskAngularRadiusDeg
        self.moonAngularRadiusDeg = moonAngularRadiusDeg
        self.umbraRadiusKm = umbraRadiusKm
        self.penumbraRadiusKm = penumbraRadiusKm
        self.obscurationFraction = min(1.0, max(0.0, obscurationFraction))
        self.eclipseMagnitude = max(0.0, eclipseMagnitude)
        self.lunarEclipticLatitudeDeg = lunarEclipticLatitudeDeg
    }
}

/// 【职责说明】：记录全年每日太阳赤纬、白昼时长与日总水平太阳辐射通量曲线上的单个采样点。
/// 【设计模式】：数值曲线采样点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct InsolationCurvePoint: Sendable, Codable, Equatable, Hashable {
    /// 一年中的第几天（`1.0 ~ 365.25`）。
    public let dayOfYear: Double
    /// 当日太阳赤纬 $\delta$（度）。
    public let solarDeclinationDeg: Double
    /// 当地太阳中天正午最大高度角（度）。
    public let solarNoonAltitudeDeg: Double
    /// 理论白昼日照时长（小时，`0.0 ~ 24.0`）。
    public let daylightHours: Double
    /// 大气顶层每日总太阳辐射能流密度（$\mathrm{MJ/m^2}$）。
    public let dailyTopOfAtmosphereInsolationMJPerSqM: Double
    /// 正午瞬时水平面余弦辐照度（$\mathrm{W/m^2}$）。
    public let peakIrradianceWattsPerSqM: Double

    /// 【业务意图】：初始化太阳辐射与昼长曲线采样点。
    /// 【边界条件】：昼长钳制在 `0...24` 小时。
    /// 【副作用说明】：无。
    public init(
        dayOfYear: Double,
        solarDeclinationDeg: Double,
        solarNoonAltitudeDeg: Double,
        daylightHours: Double,
        dailyTopOfAtmosphereInsolationMJPerSqM: Double,
        peakIrradianceWattsPerSqM: Double
    ) {
        self.dayOfYear = dayOfYear
        self.solarDeclinationDeg = solarDeclinationDeg
        self.solarNoonAltitudeDeg = solarNoonAltitudeDeg
        self.daylightHours = min(24.0, max(0.0, daylightHours))
        self.dailyTopOfAtmosphereInsolationMJPerSqM = max(0.0, dailyTopOfAtmosphereInsolationMJPerSqM)
        self.peakIrradianceWattsPerSqM = max(0.0, peakIrradianceWattsPerSqM)
    }
}

/// 【职责说明】：表示全年同一地方平太阳时刻太阳视位置轨迹（8 字形日行迹 Analemma）的单个采样点。
/// 【设计模式】：天文曲线采样点值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AnalemmaPoint: Sendable, Codable, Equatable, Hashable {
    /// 年内天数（`0 ~ 365`）。
    public let dayOfYear: Double
    /// 均时差 $\mathrm{EoT}$（真太阳时减平太阳时，单位：分钟）。
    public let equationOfTimeMinutes: Double
    /// 太阳赤纬（度）。
    public let solarDeclinationDeg: Double
    /// 相对正南中天方位偏移角（度）。
    public let azimuthOffsetDeg: Double
    /// 当日观测时刻的太阳地平高度角（度）。
    public let altitudeDeg: Double

    /// 【业务意图】：构建日行迹曲线采样点。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        dayOfYear: Double,
        equationOfTimeMinutes: Double,
        solarDeclinationDeg: Double,
        azimuthOffsetDeg: Double,
        altitudeDeg: Double
    ) {
        self.dayOfYear = dayOfYear
        self.equationOfTimeMinutes = equationOfTimeMinutes
        self.solarDeclinationDeg = solarDeclinationDeg
        self.azimuthOffsetDeg = azimuthOffsetDeg
        self.altitudeDeg = altitudeDeg
    }
}

/// 【职责说明】：描述地球赤道圆周特定经度点处的引力梯度差（引潮力）矢量分解结果。
/// 【设计模式】：物理矢量采样点。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TidalVectorSample: Sendable, Codable, Equatable, Hashable {
    /// 相对引潮天体连线的地心极角（`0° ~ 360°`）。
    public let surfaceAngleDeg: Double
    /// 地球表面单位归一化坐标。
    public let surfaceUnitPosition: Vector2D
    /// 归一化微分引潮力矢量（指明向天体侧与背天体侧同时隆起的双峰效应）。
    public let differentialAccelerationVector: Vector2D
    /// 径向拉伸分量（正值向外隆起）。
    public let radialComponent: Double
    /// 切向挤压分量（产生向两极大潮隆起区汇聚的水平拖曳力）。
    public let tangentialComponent: Double
    /// 联合太阳与月球（大潮/小潮叠加）平衡潮汐高度估算（米）。
    public let equilibriumTideMeters: Double

    /// 【业务意图】：构建地球表面某点的潮汐力学矢量采样点。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        surfaceAngleDeg: Double,
        surfaceUnitPosition: Vector2D,
        differentialAccelerationVector: Vector2D,
        radialComponent: Double,
        tangentialComponent: Double,
        equilibriumTideMeters: Double
    ) {
        self.surfaceAngleDeg = surfaceAngleDeg
        self.surfaceUnitPosition = surfaceUnitPosition
        self.differentialAccelerationVector = differentialAccelerationVector
        self.radialComponent = radialComponent
        self.tangentialComponent = tangentialComponent
        self.equilibriumTideMeters = equilibriumTideMeters
    }
}

/// 【职责说明】：描述天球与日地月实验室中的故障排查情景配置。
/// 【设计模式】：故障种子值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CelestialFaultScenario: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 故障场景唯一编号。
    public let id: String
    /// 英文故障名称。
    public let title: String
    /// 观测到的反常天象或季节数据症状。
    public let symptomSummary: String
    /// 被篡改的物理参数键。
    public let brokenParameterKey: String
    /// 标称健康值。
    public let nominalValue: Double
    /// 故障注入值。
    public let corruptedValue: Double
    /// 遥测诊断线索列表。
    public let clues: [String]
    /// 排障后揭示的物理机理。
    public let resolutionSummary: String

    /// 【业务意图】：初始化天球几何故障排查场景。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        symptomSummary: String,
        brokenParameterKey: String,
        nominalValue: Double,
        corruptedValue: Double,
        clues: [String],
        resolutionSummary: String
    ) {
        self.id = id
        self.title = title
        self.symptomSummary = symptomSummary
        self.brokenParameterKey = brokenParameterKey
        self.nominalValue = nominalValue
        self.corruptedValue = corruptedValue
        self.clues = clues
        self.resolutionSummary = resolutionSummary
    }
}
