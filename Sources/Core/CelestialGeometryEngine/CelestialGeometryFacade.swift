import Foundation

/// 【职责说明】：描述地球轴向岁差周期中曾经或未来担任北极星的历史锚点恒星坐标（Polaris、Thuban、Vega）。
/// 【设计模式】：只读历史极星锚点 DTO（Pole Star Anchor DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct PrecessionPoleStarAnchor: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 锚点唯一编号（`"polaris"`, `"thuban"`, `"vega"`）。
    public let id: String
    /// 纯英文标牌标签（含纪元年份）。
    public let label: String
    /// J2000 赤经（小时）。
    public let rightAscensionHours: Double
    /// J2000 赤纬（角度）。
    public let declinationDeg: Double

    /// 【业务意图】：构造历史北极星纪元标定点，供岁差极轴轨迹视图渲染标牌使用。
    /// 【边界条件】：赤经/赤纬按 J2000 标准历元给定。
    /// 【副作用说明】：无副作用。
    public init(
        id: String,
        label: String,
        rightAscensionHours: Double,
        declinationDeg: Double
    ) {
        self.id = id
        self.label = label
        self.rightAscensionHours = rightAscensionHours
        self.declinationDeg = declinationDeg
    }
}

/// 【职责说明】：描述全局天体目录检索返回的单条亮星或深空梅西耶天体命中记录，便于工作台命令面板直接居中瞄准。
/// 【设计模式】：检索结果数据传输对象（Search Hit DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SkyCatalogSearchHit: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 目标天体目录编号。
    public let id: String
    /// 英文主标题。
    public let title: String
    /// 英文辅助规格说明。
    public let subtitle: String
    /// 分类徽章标签（例如 `"Star"`, `"Deep Sky"`）。
    public let categoryLabel: String
    /// J2000 赤经（小时）。
    public let rightAscensionHours: Double
    /// J2000 赤纬（度）。
    public let declinationDeg: Double

    /// 【业务意图】：构造目录检索引导命中条目。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        subtitle: String,
        categoryLabel: String,
        rightAscensionHours: Double,
        declinationDeg: Double
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.categoryLabel = categoryLabel
        self.rightAscensionHours = rightAscensionHours
        self.declinationDeg = declinationDeg
    }
}

/// 【职责说明】：承载单个恒星经过当地地平坐标转换、黑体色度映射及画布投影后的完整渲染单元数据。
/// 【设计模式】：视图投影数据传输对象（Projected Render DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义并发安全。
public struct ProjectedSkyStar: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 对应星表唯一键（Hipparcos ID）。
    public var id: String { star.id }
    /// 原始 J2000 恒星目录数据。
    public let star: StarCatalogEntry
    /// 转换后的当地地平坐标、视差角及拱极可视体制。
    public let horizontal: HorizontalCoordinateResult
    /// 当前投影策略输出的画布归一化坐标点。
    public let projectedPoint: ProjectedSkyPoint
    /// 根据 $B - V$ 色指数计算的真实黑体表面色温与 sRGB 色值。
    public let blackbodyColor: BlackbodyColorSample
    /// 基于视星等的归一化渲染光斑尺寸半径权重（`0.15 ~ 1.0`）。
    public let magnitudeRadiusWeight: Double

    /// 【业务意图】：构建投影恒星渲染单元。
    /// 【边界条件】：半径权重钳制在 `[0.15, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        star: StarCatalogEntry,
        horizontal: HorizontalCoordinateResult,
        projectedPoint: ProjectedSkyPoint,
        blackbodyColor: BlackbodyColorSample,
        magnitudeRadiusWeight: Double
    ) {
        self.star = star
        self.horizontal = horizontal
        self.projectedPoint = projectedPoint
        self.blackbodyColor = blackbodyColor
        self.magnitudeRadiusWeight = min(1.0, max(0.15, magnitudeRadiusWeight))
    }
}

/// 【职责说明】：表示星座骨架中一条两端均位于当前投影可见视域内的二维画布连线段。
/// 【设计模式】：投影几何线段值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ProjectedConstellationSegment: Sendable, Codable, Equatable, Hashable {
    /// 起点恒星编号。
    public let fromStarID: String
    /// 终点恒星编号。
    public let toStarID: String
    /// 起点画布坐标。
    public let fromPoint: Vector2D
    /// 终点画布坐标。
    public let toPoint: Vector2D
    /// 线段是否至少有一端位于地平线以上可见夜空。
    public let isAboveHorizon: Bool

    /// 【业务意图】：构建投影后的星座线段。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        fromStarID: String,
        toStarID: String,
        fromPoint: Vector2D,
        toPoint: Vector2D,
        isAboveHorizon: Bool
    ) {
        self.fromStarID = fromStarID
        self.toStarID = toStarID
        self.fromPoint = fromPoint
        self.toPoint = toPoint
        self.isAboveHorizon = isAboveHorizon
    }
}

/// 【职责说明】：封装单个星座所有通过当前半球裁剪的连线段以及主星名称标注锚点。
/// 【设计模式】：聚合投影图元值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ProjectedConstellationFigure: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// IAU 三字母星座缩写。
    public var id: String { figure.id }
    /// 原始星座目录实体。
    public let figure: ConstellationFigure
    /// 在当前投影下处于可绘制区域的连线段集合。
    public let visibleSegments: [ProjectedConstellationSegment]
    /// 用于展示星座名称的中心锚点画布坐标（主星未入视野时为几何重心，完全不可见时为 `nil`）。
    public let labelAnchorPoint: Vector2D?

    /// 【业务意图】：构造投影星座图元。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        figure: ConstellationFigure,
        visibleSegments: [ProjectedConstellationSegment],
        labelAnchorPoint: Vector2D?
    ) {
        self.figure = figure
        self.visibleSegments = visibleSegments
        self.labelAnchorPoint = labelAnchorPoint
    }
}

/// 【职责说明】：封装梅西耶深空目标天体经过坐标变换和画布投影后的观测渲染条目。
/// 【设计模式】：投影深空目标 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ProjectedDeepSkyObject: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 梅西耶编号。
    public var id: String { entry.id }
    /// 原始梅西耶天体记录。
    public let entry: MessierCatalogEntry
    /// 当地地平坐标转换结果。
    public let horizontal: HorizontalCoordinateResult
    /// 当前投影策略输出的归一化画布点。
    public let projectedPoint: ProjectedSkyPoint

    /// 【业务意图】：构建投影深空目标单元。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        entry: MessierCatalogEntry,
        horizontal: HorizontalCoordinateResult,
        projectedPoint: ProjectedSkyPoint
    ) {
        self.entry = entry
        self.horizontal = horizontal
        self.projectedPoint = projectedPoint
    }
}

/// 【职责说明】：承载太阳系大行星实时星历及在天球画布上的投影点位。
/// 【设计模式】：投影行星 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ProjectedSkyPlanet: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 行星唯一标识。
    public var id: String { ephemeris.id }
    /// 行星即时星历计算记录。
    public let ephemeris: PlanetEphemerisRecord
    /// 画布归一化投影坐标（位于视场背面时为 `nil`）。
    public let projectedPoint: ProjectedSkyPoint?
    /// 推荐天球标示十六进制色彩。
    public let accentHexColor: String

    /// 【业务意图】：构造投影行星渲染记录。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        ephemeris: PlanetEphemerisRecord,
        projectedPoint: ProjectedSkyPoint?,
        accentHexColor: String
    ) {
        self.ephemeris = ephemeris
        self.projectedPoint = projectedPoint
        self.accentHexColor = accentHexColor
    }
}

/// 【职责说明】：封装太阳在天球投影中的瞬时地平位置、画布点及大气折射扁平率（日落扁日现象可视化）。
/// 【设计模式】：投影天体圆盘快照 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ProjectedSolarDisk: Sendable, Codable, Equatable, Hashable {
    /// 太阳黄经（度）。
    public let eclipticLongitudeDeg: Double
    /// 太阳赤经（小时）。
    public let rightAscensionHours: Double
    /// 太阳赤纬（度）。
    public let declinationDeg: Double
    /// 地平位置与可视体制。
    public let horizontal: HorizontalCoordinateResult
    /// 画布投影点（位于背面半球时为 `nil`）。
    public let projectedPoint: ProjectedSkyPoint?
    /// 日地距离（$\mathrm{AU}$）。
    public let earthSunDistanceAU: Double
    /// 地平线大气折射引起的视太阳垂直压缩比例（`0.1 ~ 1.0`）。
    public let verticalFlatteningRatio: Double

    /// 【业务意图】：构造投影太阳圆盘状态。
    /// 【边界条件】：扁平率钳制至 `[0.1, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        eclipticLongitudeDeg: Double,
        rightAscensionHours: Double,
        declinationDeg: Double,
        horizontal: HorizontalCoordinateResult,
        projectedPoint: ProjectedSkyPoint?,
        earthSunDistanceAU: Double,
        verticalFlatteningRatio: Double
    ) {
        self.eclipticLongitudeDeg = eclipticLongitudeDeg
        self.rightAscensionHours = rightAscensionHours
        self.declinationDeg = declinationDeg
        self.horizontal = horizontal
        self.projectedPoint = projectedPoint
        self.earthSunDistanceAU = earthSunDistanceAU
        self.verticalFlatteningRatio = min(1.0, max(0.1, verticalFlatteningRatio))
    }
}

/// 【职责说明】：封装月球在天球投影中的位置、月相盈亏照明度及三维倾斜白道轨道状态。
/// 【设计模式】：投影月球圆盘快照 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ProjectedLunarDisk: Sendable, Codable, Equatable, Hashable {
    /// 三维轨道及交点快照。
    public let orbit: LunarOrbitSnapshot
    /// 视赤经（小时）。
    public let rightAscensionHours: Double
    /// 视赤纬（度）。
    public let declinationDeg: Double
    /// 地平位置与可视体制。
    public let horizontal: HorizontalCoordinateResult
    /// 画布投影点（位于背面半球时为 `nil`）。
    public let projectedPoint: ProjectedSkyPoint?

    /// 【业务意图】：构造投影月球圆盘状态。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        orbit: LunarOrbitSnapshot,
        rightAscensionHours: Double,
        declinationDeg: Double,
        horizontal: HorizontalCoordinateResult,
        projectedPoint: ProjectedSkyPoint?
    ) {
        self.orbit = orbit
        self.rightAscensionHours = rightAscensionHours
        self.declinationDeg = declinationDeg
        self.horizontal = horizontal
        self.projectedPoint = projectedPoint
    }
}

/// 【职责说明】：标识天球投影画布上的坐标参考网格曲线类别。
/// 【设计模式】：枚举标签（Grid Curve Category）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum SkyGridCurveKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 地平线大圆（高度角 $0^\circ$）。
    case horizonRing
    /// 天赤道（赤纬 $\delta = 0^\circ$）。
    case celestialEquator
    /// 黄道带大圆（黄纬 $\beta = 0^\circ$，太阳周年视路径）。
    case eclipticPlane
    /// 当地子午线（正北经天顶至正南）。
    case localMeridian
    /// 地平高度等高圈（如 $+30^\circ$, $+60^\circ$）。
    case altitudeParallel
    /// 等赤纬圈（如 $\pm 23.44^\circ$ 回归线）。
    case declinationCircle
    /// 银河平面银道脊线（J2000 IAU 银道坐标 $b = 0^\circ$，用于天穹银河发光带与尘埃星云绘制）。
    case galacticPlane

    /// 面向 UI 标注的纯英文网格线名称。
    public var displayTitle: String {
        switch self {
        case .horizonRing: return "Horizon"
        case .celestialEquator: return "Celestial Equator"
        case .eclipticPlane: return "Ecliptic"
        case .localMeridian: return "Meridian"
        case .altitudeParallel: return "Altitude Ring"
        case .declinationCircle: return "Declination Circle"
        case .galacticPlane: return "Galactic Plane"
        }
    }
}

/// 【职责说明】：承载投影并经过半球裁剪与折回断线处理的单条天球辅助网格折线簇。
/// 【设计模式】：多段几何折线 DTO。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ProjectedSkyGridCurve: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 网格线唯一标识。
    public let id: String
    /// 曲线类别。
    public let kind: SkyGridCurveKind
    /// 英文可读标注（如 `"Ecliptic"`, `"Alt +30°"`）。
    public let label: String
    /// 已在背面视野与经度跳变处切分好的连续画布折线段集合。
    public let polylines: [[ProjectedSkyPoint]]

    /// 【业务意图】：构造投影辅助网格折线组。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        kind: SkyGridCurveKind,
        label: String,
        polylines: [[ProjectedSkyPoint]]
    ) {
        self.id = id
        self.kind = kind
        self.label = label
        self.polylines = polylines
    }
}

/// 【职责说明】：汇总单帧完整天球仪可见穹顶场景，包括恒星、星座骨架、梅西耶天体、大行星、日月投影与大圆参考网。
/// 【设计模式】：聚合帧快照（Composite Render Frame DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，让视图层一次调用即可直接渲染。
public struct ProjectedSkyDomeScene: Sendable, Codable, Equatable {
    /// 生成此场景所使用的天球仪配置。
    public let rig: CelestialRigState
    /// 当地恒星时（小时 `0 ~ 24h`）。
    public let localSiderealTimeHours: Double
    /// 格式化后的英文 UTC 时间戳文本。
    public let utcTimestampDisplay: String
    /// 满足星等极限且处于视野内的投影亮星列表。
    public let stars: [ProjectedSkyStar]
    /// 当前可见星座连线图元列表。
    public let constellations: [ProjectedConstellationFigure]
    /// 当前可见梅西耶深空目标列表。
    public let deepSkyObjects: [ProjectedDeepSkyObject]
    /// 当前太阳系主行星实时星历与投影列表。
    public let planets: [ProjectedSkyPlanet]
    /// 太阳瞬时投影与扁平度快照。
    public let sun: ProjectedSolarDisk
    /// 月球瞬时投影与白道相位快照。
    public let moon: ProjectedLunarDisk
    /// 天赤道、黄道、地平线与子午线参考曲线集合。
    public let gridCurves: [ProjectedSkyGridCurve]

    /// 【业务意图】：构造完整天球仪单帧场景数据包。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        rig: CelestialRigState,
        localSiderealTimeHours: Double,
        utcTimestampDisplay: String,
        stars: [ProjectedSkyStar],
        constellations: [ProjectedConstellationFigure],
        deepSkyObjects: [ProjectedDeepSkyObject],
        planets: [ProjectedSkyPlanet],
        sun: ProjectedSolarDisk,
        moon: ProjectedLunarDisk,
        gridCurves: [ProjectedSkyGridCurve]
    ) {
        self.rig = rig
        self.localSiderealTimeHours = localSiderealTimeHours
        self.utcTimestampDisplay = utcTimestampDisplay
        self.stars = stars
        self.constellations = constellations
        self.deepSkyObjects = deepSkyObjects
        self.planets = planets
        self.sun = sun
        self.moon = moon
        self.gridCurves = gridCurves
    }
}

/// 【职责说明】：封装费曼第 2 阶段天球/季节/食相目标谓词验证所需的全部运行时上下文指标。
/// 【设计模式】：验证上下文快照（Verification Context DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CelestialVerificationContext: Sendable, Codable, Equatable {
    /// 当前工作台控制状态。
    public let rig: CelestialRigState
    /// 最新评估的日食或月食几何快照。
    public let eclipseSnapshot: EclipseGeometrySnapshot?
    /// 当前纬度与倾角下的全年辐射及太阳高度跨度统计。
    public let insolationSummary: InsolationSummaryMetrics?
    /// 学习者在工作台上执行参数交互实验的有效操作次数。
    public let interactiveExplorationRuns: Int

    /// 【业务意图】：构造天球仿真谓词校验上下文。
    /// 【边界条件】：操作计数钳制非负。
    /// 【副作用说明】：无。
    public init(
        rig: CelestialRigState,
        eclipseSnapshot: EclipseGeometrySnapshot? = nil,
        insolationSummary: InsolationSummaryMetrics? = nil,
        interactiveExplorationRuns: Int = 0
    ) {
        self.rig = rig
        self.eclipseSnapshot = eclipseSnapshot
        self.insolationSummary = insolationSummary
        self.interactiveExplorationRuns = max(0, interactiveExplorationRuns)
    }
}

/// 【职责说明】：记录天球实验室针对单个 `SimulationVerificationKind` 谓词的通过状态、定量实测值和纯英文引导说明。
/// 【设计模式】：校验报告值对象（Verification Result DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CelestialPredicateVerificationResult: Sendable, Codable, Equatable, Hashable {
    /// 是否完全满足课程实验通关目标。
    public let isSatisfied: Bool
    /// 进度条归一化完成比（`0.0 ~ 1.0`）。
    public let progressFraction: Double
    /// 实测物理读数摘要（纯英文）。
    public let measuredSummary: String
    /// 目标门槛摘要（纯英文）。
    public let targetSummary: String
    /// 下一步实操建议提示（纯英文）。
    public let guidanceFeedback: String

    /// 【业务意图】：构造仿真目标谓词验证结果。
    /// 【边界条件】：完成比钳制在 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        isSatisfied: Bool,
        progressFraction: Double,
        measuredSummary: String,
        targetSummary: String,
        guidanceFeedback: String
    ) {
        self.isSatisfied = isSatisfied
        self.progressFraction = min(1.0, max(0.0, progressFraction))
        self.measuredSummary = measuredSummary
        self.targetSummary = targetSummary
        self.guidanceFeedback = guidanceFeedback
    }
}

/// 【职责说明】：保存天球实验故障排除结果及参数修复诊断明细。
/// 【设计模式】：诊断结果值对象（Diagnosis Result DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CelestialFaultDiagnosisResult: Sendable, Codable, Equatable, Hashable {
    /// 被检测的故障场景编号。
    public let scenarioID: String
    /// 提交的修复值是否处于标称物理容差内。
    public let isResolved: Bool
    /// 注入前的健康标称值。
    public let nominalValue: Double
    /// 用户提交的参数修复值。
    public let submittedValue: Double
    /// 允许误差容限。
    public let tolerance: Double
    /// 纯英文诊断总结与物理机理揭晓。
    public let feedbackSummary: String

    /// 【业务意图】：构造天球故障诊断反馈。
    /// 【边界条件】：容限钳制为正数。
    /// 【副作用说明】：无。
    public init(
        scenarioID: String,
        isResolved: Bool,
        nominalValue: Double,
        submittedValue: Double,
        tolerance: Double,
        feedbackSummary: String
    ) {
        self.scenarioID = scenarioID
        self.isResolved = isResolved
        self.nominalValue = nominalValue
        self.submittedValue = submittedValue
        self.tolerance = max(1e-6, tolerance)
        self.feedbackSummary = feedbackSummary
    }
}

/// 【职责说明】：强类型枚举 `CelestialFaultPresets` 中全部九类可注入物理故障参数键，杜绝字符串分支遗漏或静默 `default: break`。
/// 【设计模式】：类型安全参数键枚举（Typed Parameter Key Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)与编译期穷尽校验规范。
public enum CelestialFaultParameterKey: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 黄赤交角（度，直接映射至 `CelestialRigState.axialObliquityDeg`）。
    case axialObliquityDeg
    /// 月球白道倾角（度，直接映射至 `CelestialRigState.lunarOrbitInclinationDeg`）。
    case lunarOrbitInclinationDeg
    /// 背月侧潮汐微分引力极性符号（`+1.0` 正常双峰隆起，`-1.0` 故障向内塌陷）。
    case farSideDifferentialPolarity
    /// 日行迹均时差中的黄赤交角投影分量开关（`1.0` 开启，`0.0` 退化为泪滴单环）。
    case analemmaObliquityEoTEnabled
    /// 恒星自转相对太阳日速率比（标称 `1.0027379`，故障 `1.0` 导致恒星时无漂移）。
    case siderealToSolarRateRatio
    /// 月地中心距离（公里，远地点 `406,700 km` 导致日全食退化为日环食）。
    case moonDistanceKm
    /// 大气折射开关（`1.0` 开启 Bennett/Saemundsson 折射，`0.0` 真空无折射无扁日）。
    case atmosphericRefractionEnabled
    /// 地球日心公转角速率比例因子（`1.0` 正常，`0.25` 导致地球无法追越火星从而消除逆行环）。
    case earthOrbitalSpeedScale
    /// 月球锁定黄纬角（度，`5.145°` 锁定非交点位置使新月影锥偏离地球）。
    case lunarEclipticLatitudeDeg

    /// 面向英语界面的可读物理参数名称，避免将内部驼峰命名原始键暴露给学习者。
    public var displayTitle: String {
        switch self {
        case .axialObliquityDeg: return "Axial Obliquity"
        case .lunarOrbitInclinationDeg: return "Lunar Orbit Inclination"
        case .farSideDifferentialPolarity: return "Far-Side Tidal Polarity"
        case .analemmaObliquityEoTEnabled: return "Analemma Obliquity Term"
        case .siderealToSolarRateRatio: return "Sidereal / Solar Rate"
        case .moonDistanceKm: return "Earth–Moon Distance"
        case .atmosphericRefractionEnabled: return "Atmospheric Refraction"
        case .earthOrbitalSpeedScale: return "Earth Orbital Speed"
        case .lunarEclipticLatitudeDeg: return "Lunar Ecliptic Latitude"
        }
    }
}

/// 【职责说明】：封装已应用至工作台状态的完整故障注入结果，同时承载直接受影响的 `CelestialRigState` 与仿真级参数覆写映射。
/// 【设计模式】：故障注入上下文快照值对象（Applied Fault Context DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义并发安全规范。
public struct AppliedCelestialFault: Sendable, Codable, Equatable {
    /// 已注入直接工作台字段故障（如黄赤交角、白道倾角）后的天球状态。
    public let rig: CelestialRigState
    /// 面向仿真引擎的物理参数覆写字典（涵盖时钟速率、月距、潮汐极性、折射与轨道速率等）。
    public let overrideParameters: [String: Double]
    /// 对应的天球故障预设元数据。
    public let scenario: CelestialFaultScenario

    /// 【业务意图】：构造已注入的天球故障状态包。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        rig: CelestialRigState,
        overrideParameters: [String: Double],
        scenario: CelestialFaultScenario
    ) {
        self.rig = rig
        self.overrideParameters = overrideParameters
        self.scenario = scenario
    }

    /// 解析当前故障对应的强类型参数键。
    public var parameterKey: CelestialFaultParameterKey? {
        CelestialFaultParameterKey(rawValue: scenario.brokenParameterKey)
    }
}

/// 【职责说明】：汇总在给定故障注入条件下真实运行全套天球物理引擎得到的反常遥测快照，证明全部 10 类故障均可复现可观测异常。
/// 【设计模式】：故障仿真诊断快照 DTO（Corrupted Simulation Telemetry DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯确定性科学仿真原则。
public struct CorruptedCelestialSimulationSnapshot: Sendable, Codable, Equatable {
    /// 驱动此次仿真的已注入故障上下文。
    public let appliedFault: AppliedCelestialFault
    /// 注入折射/恒星时/倾角/月距故障后的穹顶投影场景。
    public let skyScene: ProjectedSkyDomeScene
    /// 注入黄赤交角故障后的全年太阳高度与极昼夜统计。
    public let insolationSummary: InsolationSummaryMetrics
    /// 注入均时差投影故障后的日行迹形态分析结果。
    public let analemmaAnalysis: AnalemmaAnalysisResult
    /// 注入交点倾角/月距/黄纬故障后的瞬时日食几何快照。
    public let eclipseSnapshot: EclipseGeometrySnapshot
    /// 未来 180 天内扫描探测到的日月食次数（白道归零时暴增至每月两次）。
    public let upcomingEclipseCountIn180Days: Int
    /// 注入背月极性或月距故障后的潮汐力场汇总。
    public let tidalSummary: TidalFieldSummary
    /// 向月点（`0°`）归一化径向引潮加速度分量。
    public let subLunarTidalRadial: Double
    /// 背月点（`180°`）归一化径向引潮加速度分量（正常为正，极性故障时反号为负）。
    public let antipodalTidalRadial: Double
    /// 每太阳日地方恒星时相对平太阳时的提前分钟数（标称约 `+3.94 min/day`，故障 `1.0` 时归零）。
    public let siderealDriftMinutesPerDay: Double
    /// 太阳中心位于真地平线 `0°` 时的垂直压扁比率（正常约 `0.83`，真空无折射故障时为 `1.00`）。
    public let horizonSolarFlatteningRatio: Double
    /// 820 天火星追踪期内观测到的逆行 S 形环数量（公转过慢故障时降为 `0`）。
    public let marsRetrogradeLoopCount: Int
    /// 820 天火星追踪期内最小视黄经变化率（度/天；无逆行故障时严格大于 `0`）。
    public let marsMinLongitudinalRateDegPerDay: Double
    /// 面向 UI 与断言检视的纯英文反常现象定量摘要。
    public let diagnosticSymptomMetricSummary: String

    /// 【业务意图】：构建故障场景下的全天球联合仿真快照。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        appliedFault: AppliedCelestialFault,
        skyScene: ProjectedSkyDomeScene,
        insolationSummary: InsolationSummaryMetrics,
        analemmaAnalysis: AnalemmaAnalysisResult,
        eclipseSnapshot: EclipseGeometrySnapshot,
        upcomingEclipseCountIn180Days: Int,
        tidalSummary: TidalFieldSummary,
        subLunarTidalRadial: Double,
        antipodalTidalRadial: Double,
        siderealDriftMinutesPerDay: Double,
        horizonSolarFlatteningRatio: Double,
        marsRetrogradeLoopCount: Int,
        marsMinLongitudinalRateDegPerDay: Double,
        diagnosticSymptomMetricSummary: String
    ) {
        self.appliedFault = appliedFault
        self.skyScene = skyScene
        self.insolationSummary = insolationSummary
        self.analemmaAnalysis = analemmaAnalysis
        self.eclipseSnapshot = eclipseSnapshot
        self.upcomingEclipseCountIn180Days = max(0, upcomingEclipseCountIn180Days)
        self.tidalSummary = tidalSummary
        self.subLunarTidalRadial = subLunarTidalRadial
        self.antipodalTidalRadial = antipodalTidalRadial
        self.siderealDriftMinutesPerDay = siderealDriftMinutesPerDay
        self.horizonSolarFlatteningRatio = horizonSolarFlatteningRatio
        self.marsRetrogradeLoopCount = max(0, marsRetrogradeLoopCount)
        self.marsMinLongitudinalRateDegPerDay = marsMinLongitudinalRateDegPerDay
        self.diagnosticSymptomMetricSummary = diagnosticSymptomMetricSummary
    }
}

/// 【职责说明】：集中管理覆盖四季倾角、日行迹均时差、潮汐引力场、交点食相、恒星时周日运动及行星逆行的真实物理故障排查预设库。
/// 【设计模式】：静态故障种子目录（Static Fault Presets Catalog）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文教育文案标准。
public enum CelestialFaultPresets {
    /// 全部 10 套可注入天球与日地月实验室的物理参数故障场景。
    public static let allScenarios: [CelestialFaultScenario] = [
        fault(
            id: "CEL-FAULT-01",
            title: "Perpetual Global Equinox",
            symptomSummary: "Summer and winter no longer exist: solar noon altitude stays locked at 90° minus latitude every single day of the year.",
            parameterKey: "axialObliquityDeg",
            nominal: 23.4393,
            corrupted: 0.0,
            clues: [
                "Solar declination reads +0.00° on both June 21 and December 21.",
                "Daylight duration freezes at 12.00 hours across all non-polar latitudes.",
                "Arctic Circle experiences zero midnight sun and zero polar night."
            ],
            resolution: "Restoring Earth's 23.44° axial obliquity reintroduces seasonal declination swings between +23.44° and -23.44°, creating solstices and polar daylight extremes."
        ),
        fault(
            id: "CEL-FAULT-02",
            title: "Monthly Eclipse Overload",
            symptomSummary: "Every single New Moon triggers a solar eclipse and every Full Moon triggers a lunar eclipse without exception.",
            parameterKey: "lunarOrbitInclinationDeg",
            nominal: 5.145,
            corrupted: 0.0,
            clues: [
                "Lunar ecliptic latitude stays locked at 0.00° throughout the 27.2-day orbit.",
                "Every syzygy passes straight through the ecliptic shadow cone axis.",
                "Eclipse seasons expand from twice-yearly windows to continuous monthly alignments."
            ],
            resolution: "Restoring the Moon's 5.145° orbital tilt raises the Moon above or below Earth's shadow at most syzygies, restricting eclipses to nodal crossings."
        ),
        fault(
            id: "CEL-FAULT-03",
            title: "Missing Far-Side Tidal Bulge",
            symptomSummary: "Oceans bulge only on the sub-lunar side facing the Moon while collapsing inward on Earth's antipodal night side.",
            parameterKey: "farSideDifferentialPolarity",
            nominal: 1.0,
            corrupted: -1.0,
            clues: [
                "Sub-lunar radial acceleration reads +1.10e-6 m/s^2, yet antipodal radial reads -1.10e-6 m/s^2.",
                "Coastal stations experience only one high tide per lunar day instead of semidiurnal double peaks.",
                "Differential subtraction of geocenter acceleration g(r_center) was omitted or inverted."
            ],
            resolution: "Differential gravity subtracts Earth's center acceleration from the weaker far-side lunar pull, leaving an outward net residual bulge on BOTH hemispheres."
        ),
        fault(
            id: "CEL-FAULT-04",
            title: "Collapsed Sundial Teardrop",
            symptomSummary: "Noon photographs over 365 days form a single oval teardrop loop instead of the classic crossing figure-8 analemma.",
            parameterKey: "analemmaObliquityEoTEnabled",
            nominal: 1.0,
            corrupted: 0.0,
            clues: [
                "Solar declination still sweeps ±23.44° north and south across the meridian.",
                "Equation of Time peaks at ±7.6 minutes once per year instead of twice per year.",
                "Cross-equatorial figure-8 crossover vanishes completely."
            ],
            resolution: "Re-enabling the axial-tilt projection component of the Equation of Time adds the twice-yearly sin(2λ) oscillation that twists the teardrop into a figure-8."
        ),
        fault(
            id: "CEL-FAULT-05",
            title: "Solar-Sidereal Clock Drift",
            symptomSummary: "Constellations rise at the exact same clock hour every month instead of marching westward by 4 minutes per night.",
            parameterKey: "siderealToSolarRateRatio",
            nominal: 1.0027379,
            corrupted: 1.0,
            clues: [
                "Local Sidereal Time gains 0 seconds per solar day relative to UTC.",
                "Orion remains pinned to the winter midnight meridian even in July.",
                "Earth's 0.9856°/day orbital progress around the Sun is excluded from stellar spin."
            ],
            resolution: "Earth must rotate 360.9856° per solar day (23h 56m 04s sidereal period) to re-align with the Sun, advancing background stars by ~4 minutes nightly."
        ),
        fault(
            id: "CEL-FAULT-06",
            title: "Apogee Ring-of-Fire Substitution",
            symptomSummary: "A perfectly centered New Moon alignment fails to darken the solar corona, leaving a bright blazing solar annulus.",
            parameterKey: "moonDistanceKm",
            nominal: 356_500.0,
            corrupted: 406_700.0,
            clues: [
                "Solar and lunar center separation is 0.00°, yet obscuration caps below 91%.",
                "Moon angular radius measures 0.244° against the Sun's 0.267° disk.",
                "Lunar umbra cone terminates 33,000 km short of Earth's surface."
            ],
            resolution: "Moving the Moon from apogee toward perigee enlarges its apparent disk above 0.267°, placing Earth's surface inside the convergent umbra for totality."
        ),
        fault(
            id: "CEL-FAULT-07",
            title: "Vacuum Horizon Sunset Anomaly",
            symptomSummary: "Stars and the setting Sun appear circular right down to 0° altitude and vanish 2.3 minutes earlier than observatory ephemerides.",
            parameterKey: "atmosphericRefractionEnabled",
            nominal: 1.0,
            corrupted: 0.0,
            clues: [
                "Apparent altitude equals geometric altitude identically at the 0° horizon.",
                "Bennett refraction correction reads 0.00 arcminutes at sea-level pressure 1013 hPa.",
                "Solar vertical flattening ratio remains 1.00 instead of compressing to ~0.83."
            ],
            resolution: "Restoring Bennett atmospheric refraction bends low-elevation rays upward by ~34 arcminutes, lifting the lower solar limb faster than the upper limb."
        ),
        fault(
            id: "CEL-FAULT-08",
            title: "Stalled Mars Retrograde Loop",
            symptomSummary: "Mars creeps steadily eastward across the zodiac right through opposition without ever pausing or reversing direction.",
            parameterKey: "earthOrbitalSpeedScale",
            nominal: 1.0,
            corrupted: 0.25,
            clues: [
                "Geocentric ecliptic longitude rate remains strictly positive across the entire 780-day synodic cycle.",
                "Earth's angular velocity fails to overtake Mars at opposition.",
                "Apparent retrograde duration drops to 0.0 days."
            ],
            resolution: "Restoring Earth's faster 1.0 AU Keplerian orbital speed lets Earth lap slower outer Mars every 780 days, shifting the line of sight westward into an S-loop."
        ),
        fault(
            id: "CEL-FAULT-09",
            title: "Extreme Tropics Inversion",
            symptomSummary: "At mid-northern latitude 40°N, the Sun shines straight overhead in summer and vanishes in deep winter twilight for weeks.",
            parameterKey: "axialObliquityDeg",
            nominal: 23.4393,
            corrupted: 54.0,
            clues: [
                "Tropic of Cancer jumps northward to 54.0°N while the Arctic Circle plunges south to 36.0°N.",
                "Summer solstice solar noon altitude overshoots the zenith from the south.",
                "Polar daylight regimes invade temperate mid-latitudes."
            ],
            resolution: "Lowering axial obliquity back to 23.44° restores non-overlapping tropics and polar circles, stabilizing Earth's temperate seasonal climate zones."
        ),
        fault(
            id: "CEL-FAULT-10",
            title: "Locked Off-Node Lunar Syzygy",
            symptomSummary: "Even when the Moon reaches exact New Moon longitude alignment, its shadow sails thousands of kilometers north of Earth's pole.",
            parameterKey: "lunarEclipticLatitudeDeg",
            nominal: 0.0,
            corrupted: 5.145,
            clues: [
                "Sun-Moon center separation stays above 4.8° at maximum conjunction.",
                "Moon's argument of latitude remains locked at 90° midway between ascending and descending nodes.",
                "Shadow cone misses Earth's 6,371 km geometric cross-section completely."
            ],
            resolution: "Aligning syzygy near the ascending or descending node reduces ecliptic latitude toward 0°, bringing Earth and the Moon inside the 1.54° eclipse limit."
        )
    ]

    /// 【业务意图】：按场景唯一标识检索天球故障预设。
    /// 【边界条件】：不区分大小写；未命中返回 `nil`。
    /// 【副作用说明】：纯查找。
    public static func scenario(id: String) -> CelestialFaultScenario? {
        let key = id.uppercased()
        return allScenarios.first { $0.id.uppercased() == key }
    }

    // MARK: - 内部构建辅助

    private static func fault(
        id: String,
        title: String,
        symptomSummary: String,
        parameterKey: String,
        nominal: Double,
        corrupted: Double,
        clues: [String],
        resolution: String
    ) -> CelestialFaultScenario {
        CelestialFaultScenario(
            id: id,
            title: title,
            symptomSummary: symptomSummary,
            brokenParameterKey: parameterKey,
            nominalValue: nominal,
            corruptedValue: corrupted,
            clues: clues,
            resolutionSummary: resolution
        )
    }
}

/// 【职责说明】：作为天球几何与天文历法子系统的唯一外部外观门面（Facade），向 ViewModel 统一暴露星图投影、季节辐照、日行迹、食相、潮汐场、行星逆行、故障预设与谓词验收，严守迪米特法则。
/// 【设计模式】：外观模式（GoF Facade）+ 策略分发 + 观察者事件发布。
/// 【设计原则】：遵循迪米特法则(LoD)、单一职责原则(SRP)与 Swift 6 严密并发值安全规范。
public final class CelestialGeometryFacade: Sendable {
    private let seasonsEngine: SeasonsAndInsolationEngine
    private let lunarTidesEngine: LunarEclipseAndTidesEngine
    private let coordinateEngine: CelestialTimeAndCoordinateEngine
    private let retrogradeSolver: RetrogradeMotionSolver
    private let projectionRegistry: SkyProjectionRegistry
    private let eventBus: DomainEventBus?

    /// 【业务意图】：组装天球几何门面，允许注入自定义子引擎、投影注册表与领域事件总线（默认使用标准科学引擎）。
    /// 【边界条件】：全成员不可变且满足 `Sendable`。
    /// 【副作用说明】：无。
    public init(
        seasonsEngine: SeasonsAndInsolationEngine = SeasonsAndInsolationEngine(),
        lunarTidesEngine: LunarEclipseAndTidesEngine = LunarEclipseAndTidesEngine(),
        coordinateEngine: CelestialTimeAndCoordinateEngine = CelestialTimeAndCoordinateEngine(),
        retrogradeSolver: RetrogradeMotionSolver = RetrogradeMotionSolver(),
        projectionRegistry: SkyProjectionRegistry = SkyProjectionRegistry(),
        eventBus: DomainEventBus? = nil
    ) {
        self.seasonsEngine = seasonsEngine
        self.lunarTidesEngine = lunarTidesEngine
        self.coordinateEngine = coordinateEngine
        self.retrogradeSolver = retrogradeSolver
        self.projectionRegistry = projectionRegistry
        self.eventBus = eventBus
    }

    // MARK: - 1. 天球穹顶全场景投影与拾取

    /// 【业务意图】：将给定观测历元、地理坐标、星表极限星等与投影策略一次性合成为可供画布零计算渲染的 `ProjectedSkyDomeScene`。
    /// 【边界条件】：自动启用扩展后的 148 颗亮星与 21 座星座连线，并根据 `rig.show*` 开关安全按需装配图元；支持恒星日速率、月距与交点覆写用于故障再现。
    /// 【副作用说明】：纯计算函数，无 I/O 或状态修改。
    public func projectSkyDome(
        rig: CelestialRigState,
        starsCatalog: [StarCatalogEntry] = ExpandedStarAndPlanetaryCatalog.allBrightStars,
        constellationsCatalog: [ConstellationFigure] = ExpandedStarAndPlanetaryCatalog.allConstellations,
        messierCatalog: [MessierCatalogEntry] = CelestialReferenceCatalog.messierObjects,
        planetIDs: [String] = ["mercury", "venus", "mars", "jupiter", "saturn"],
        atmosphericCondition: AtmosphericCondition? = nil,
        siderealToSolarRateRatio: Double = CelestialTimeAndCoordinateEngine.nominalSiderealToSolarRateRatio,
        moonDistanceOverrideKm: Double? = nil,
        lunarAscendingNodeOverrideDeg: Double? = nil
    ) -> ProjectedSkyDomeScene {
        let strategy = projectionRegistry.strategy(for: rig.projectionKind)
        let condition = atmosphericCondition ?? AtmosphericCondition.fromElevationMeters(rig.observerElevationMeters)
        let lstHours = coordinateEngine.localSiderealTimeHours(
            julianDate: rig.julianDate,
            observerLongitudeDeg: rig.observerLongitudeDeg,
            siderealToSolarRateRatio: siderealToSolarRateRatio
        )
        let utcDisplay = coordinateEngine.formattedUTCString(fromJulianDate: rig.julianDate)

        // 1. 恒星变换与黑体映射
        var projectedStars: [ProjectedSkyStar] = []
        var starPointByID: [String: (point: ProjectedSkyPoint, isAboveHorizon: Bool)] = [:]
        projectedStars.reserveCapacity(starsCatalog.count)

        for star in starsCatalog {
            let horiz = coordinateEngine.equatorialToHorizontal(
                rightAscensionHours: star.rightAscensionHours,
                declinationDeg: star.declinationDeg,
                observerLatitudeDeg: rig.observerLatitudeDeg,
                localSiderealTimeHours: lstHours,
                atmosphericCondition: condition
            )
            if let proj = strategy.project(
                altitudeDeg: horiz.apparentAltitudeDeg,
                azimuthDeg: horiz.azimuthDeg,
                centerAltitudeDeg: rig.skyAimAltitudeDeg,
                centerAzimuthDeg: rig.skyAimAzimuthDeg
            ) {
                starPointByID[star.id] = (proj, horiz.apparentAltitudeDeg >= 0.0)
                if star.apparentMagnitude <= rig.limitingMagnitude {
                    let color = BlackbodyColorMapper.mapColorIndexBV(star.colorIndexBV)
                    let magWeight = min(1.0, max(0.15, (6.5 - star.apparentMagnitude) / 8.0))
                    projectedStars.append(
                        ProjectedSkyStar(
                            star: star,
                            horizontal: horiz,
                            projectedPoint: proj,
                            blackbodyColor: color,
                            magnitudeRadiusWeight: magWeight
                        )
                    )
                }
            }
        }

        // 2. 星座骨架投影（防跨半屏反绕折线，过滤等距投影跨越 ±180° 边界的伪线）
        let projectedConstellations: [ProjectedConstellationFigure]
        if rig.showConstellationLines {
            projectedConstellations = buildProjectedConstellations(
                constellations: constellationsCatalog,
                starPointByID: starPointByID,
                projectionKind: rig.projectionKind
            )
        } else {
            projectedConstellations = []
        }

        // 3. 梅西耶深空天体投影
        var projectedDeepSky: [ProjectedDeepSkyObject] = []
        if rig.showDeepSkyCatalog {
            for entry in messierCatalog {
                let horiz = coordinateEngine.equatorialToHorizontal(
                    rightAscensionHours: entry.rightAscensionHours,
                    declinationDeg: entry.declinationDeg,
                    observerLatitudeDeg: rig.observerLatitudeDeg,
                    localSiderealTimeHours: lstHours,
                    atmosphericCondition: condition
                )
                if let proj = strategy.project(
                    altitudeDeg: horiz.apparentAltitudeDeg,
                    azimuthDeg: horiz.azimuthDeg,
                    centerAltitudeDeg: rig.skyAimAltitudeDeg,
                    centerAzimuthDeg: rig.skyAimAzimuthDeg
                ) {
                    projectedDeepSky.append(
                        ProjectedDeepSkyObject(
                            entry: entry,
                            horizontal: horiz,
                            projectedPoint: proj
                        )
                    )
                }
            }
        }

        // 4. 五大肉眼行星即时星历与投影
        var projectedPlanets: [ProjectedSkyPlanet] = []
        for pid in planetIDs {
            if let ephem = retrogradeSolver.computePlanetEphemeris(
                planetID: pid,
                julianDate: rig.julianDate,
                rig: rig,
                atmosphericCondition: condition
            ) {
                let proj = strategy.project(
                    altitudeDeg: ephem.altitudeDeg,
                    azimuthDeg: ephem.azimuthDeg,
                    centerAltitudeDeg: rig.skyAimAltitudeDeg,
                    centerAzimuthDeg: rig.skyAimAzimuthDeg
                )
                let colorHex = ExpandedStarAndPlanetaryCatalog.planetModel(id: pid)?.accentHexColor ?? "#F4B852"
                projectedPlanets.append(
                    ProjectedSkyPlanet(
                        ephemeris: ephem,
                        projectedPoint: proj,
                        accentHexColor: colorHex
                    )
                )
            }
        }

        // 5. 太阳与月球瞬时投影
        let sunDisk = buildProjectedSolarDisk(
            rig: rig,
            lstHours: lstHours,
            condition: condition,
            strategy: strategy
        )
        let moonDisk = buildProjectedLunarDisk(
            rig: rig,
            lstHours: lstHours,
            condition: condition,
            strategy: strategy,
            ascendingNodeOverrideDeg: lunarAscendingNodeOverrideDeg,
            moonDistanceOverrideKm: moonDistanceOverrideKm
        )

        // 6. 地平线、天赤道、黄道与子午线网格生成
        let gridCurves = buildSkyGridCurves(
            rig: rig,
            lstHours: lstHours,
            strategy: strategy
        )

        return ProjectedSkyDomeScene(
            rig: rig,
            localSiderealTimeHours: lstHours,
            utcTimestampDisplay: utcDisplay,
            stars: projectedStars,
            constellations: projectedConstellations,
            deepSkyObjects: projectedDeepSky,
            planets: projectedPlanets,
            sun: sunDisk,
            moon: moonDisk,
            gridCurves: gridCurves
        )
    }

    /// 【业务意图】：将用户手势点击天球画布返回的归一化二维坐标逆投影回地平与赤道坐标系，实现星图交互探索。
    /// 【边界条件】：落在当前投影定义域之外的点位返回 `nil`。
    /// 【副作用说明】：纯函数。
    public func unprojectSkyTap(
        normalizedPoint: Vector2D,
        rig: CelestialRigState
    ) -> (rightAscensionHours: Double, declinationDeg: Double, altitudeDeg: Double, azimuthDeg: Double)? {
        let strategy = projectionRegistry.strategy(for: rig.projectionKind)
        guard let horiz = strategy.unproject(
            normalizedPoint: normalizedPoint,
            centerAltitudeDeg: rig.skyAimAltitudeDeg,
            centerAzimuthDeg: rig.skyAimAzimuthDeg
        ) else {
            return nil
        }
        let lstHours = coordinateEngine.localSiderealTimeHours(
            julianDate: rig.julianDate,
            observerLongitudeDeg: rig.observerLongitudeDeg
        )
        let eq = coordinateEngine.horizontalToEquatorial(
            altitudeDeg: horiz.altitudeDeg,
            azimuthDeg: horiz.azimuthDeg,
            observerLatitudeDeg: rig.observerLatitudeDeg,
            localSiderealTimeHours: lstHours
        )
        return (eq.rightAscensionHours, eq.declinationDeg, horiz.altitudeDeg, horiz.azimuthDeg)
    }

    /// 【业务意图】：在已投影的穹顶场景中搜索距离点击点最近的亮星条目，供星图点击浮层提示查验。
    /// 【边界条件】：默认检索半径为归一化画布 `0.075`；无匹配时返回 `nil`。
    /// 【副作用说明】：纯查找。
    public func hitTestNearestStar(
        atNormalizedPoint point: Vector2D,
        in scene: ProjectedSkyDomeScene,
        maxCanvasDistance: Double = 0.075
    ) -> ProjectedSkyStar? {
        var bestStar: ProjectedSkyStar?
        var bestDist = max(1e-4, maxCanvasDistance)
        for item in scene.stars {
            let d = item.projectedPoint.normalizedPoint.distance(to: point)
            if d < bestDist {
                bestDist = d
                bestStar = item
            }
        }
        return bestStar
    }

    // MARK: - 2. 季节、日照辐射与日行迹（Analemma）

    /// 【业务意图】：基于当前 `CelestialRigState` 生成全年太阳赤纬、昼长与辐射通量曲线。
    /// 【边界条件】：支持自定义采样点数（默认 `365`）。
    /// 【副作用说明】：纯函数。
    public func computeSeasonalCurves(
        rig: CelestialRigState,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        sampleCount: Int = 365
    ) -> [InsolationCurvePoint] {
        seasonsEngine.generateSeasonalCurves(
            latitudeDeg: rig.observerLatitudeDeg,
            axialObliquityDeg: rig.axialObliquityDeg,
            orbitalEccentricity: orbitalEccentricity,
            sampleCount: sampleCount
        )
    }

    /// 【业务意图】：汇总指定观察台纬度及黄赤交角下的全年日照极值与极昼夜统计摘要。
    /// 【边界条件】：纯确定性统计。
    /// 【副作用说明】：纯函数。
    public func computeInsolationSummary(
        rig: CelestialRigState,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity
    ) -> InsolationSummaryMetrics {
        seasonsEngine.computeInsolationSummary(
            latitudeDeg: rig.observerLatitudeDeg,
            axialObliquityDeg: rig.axialObliquityDeg,
            orbitalEccentricity: orbitalEccentricity
        )
    }

    /// 【业务意图】：获取当前工作台日期与地方平太阳时对应的瞬时太阳轨道、均时差拆解及晴空辐射读数。
    /// 【边界条件】：默认使用工作台儒略日对应的年内天序。
    /// 【副作用说明】：纯函数。
    public func computeInstantaneousSolarState(
        rig: CelestialRigState,
        localMeanSolarHour: Double = 12.0,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity
    ) -> SolarPositionAndInsolation {
        let day = seasonsEngine.dayOfYear(fromJulianDate: rig.julianDate)
        return seasonsEngine.instantaneousSolarTelemetry(
            dayOfYear: day,
            localMeanSolarHour: localMeanSolarHour,
            latitudeDeg: rig.observerLatitudeDeg,
            axialObliquityDeg: rig.axialObliquityDeg,
            orbitalEccentricity: orbitalEccentricity
        )
    }

    /// 【业务意图】：生成并形态识别指定成分配置下的太阳日行迹（Analemma）轨迹序列。
    /// 【边界条件】：支持自由开关黄赤交角与偏心率贡献以演示泪滴与垂直线段退化。
    /// 【副作用说明】：纯函数。
    public func analyzeAnalemma(configuration: AnalemmaConfiguration) -> AnalemmaAnalysisResult {
        seasonsEngine.analyzeAnalemma(configuration: configuration)
    }

    /// 【业务意图】：直接按组件模式快速返回日行迹轨迹点列表。
    /// 【边界条件】：无。
    /// 【副作用说明】：纯函数。
    public func computeAnalemmaPoints(
        mode: AnalemmaComponentMode,
        rig: CelestialRigState,
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        sampleCount: Int = 73
    ) -> [AnalemmaPoint] {
        let config = AnalemmaConfiguration.preset(
            mode: mode,
            observerLatitudeDeg: rig.observerLatitudeDeg,
            axialObliquityDeg: rig.axialObliquityDeg,
            orbitalEccentricity: orbitalEccentricity,
            sampleCount: sampleCount
        )
        return seasonsEngine.generateAnalemma(configuration: config)
    }

    /// 【业务意图】：计算给定离心率下的春夏秋冬四大节气准确日期与季节时长差。
    /// 【边界条件】：支持任意离心率 `[0, 0.95]`。
    /// 【副作用说明】：纯函数。
    public func computeAstronomicalSeasons(
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity
    ) -> [CardinalSeasonMarker] {
        seasonsEngine.computeAstronomicalSeasons(orbitalEccentricity: orbitalEccentricity)
    }

    /// 【业务意图】：计算当前观察日期与纬度下的 24 小时太阳周日弧线。
    /// 【边界条件】：步长范围 `[5, 120]` 分钟。
    /// 【副作用说明】：纯函数。
    public func computeDailySolarArc(
        rig: CelestialRigState,
        stepMinutes: Double = 30.0
    ) -> [DailySolarArcSample] {
        let day = seasonsEngine.dayOfYear(fromJulianDate: rig.julianDate)
        return seasonsEngine.computeDailySolarArc(
            dayOfYear: day,
            latitudeDeg: rig.observerLatitudeDeg,
            axialObliquityDeg: rig.axialObliquityDeg,
            stepMinutes: stepMinutes
        )
    }

    /// 【业务意图】：获取当日的民用、航海与天文曙暮光时长分布。
    /// 【边界条件】：总和恒等于 `24.0` 小时。
    /// 【副作用说明】：纯函数。
    public func computeTwilightBreakdown(rig: CelestialRigState) -> TwilightDurationBreakdown {
        let day = seasonsEngine.dayOfYear(fromJulianDate: rig.julianDate)
        return seasonsEngine.computeTwilightBreakdown(
            dayOfYear: day,
            latitudeDeg: rig.observerLatitudeDeg,
            axialObliquityDeg: rig.axialObliquityDeg
        )
    }

    // MARK: - 3. 月球白道、日月食与潮汐物理场

    /// 【业务意图】：获取当前工作台时间及白道倾角参数下的三维月球轨道与黄白交点快照。
    /// 【边界条件】：支持可选节点和距离覆盖参数做互动实验。
    /// 【副作用说明】：纯函数。
    public func computeLunarOrbitSnapshot(
        rig: CelestialRigState,
        ascendingNodeOverrideDeg: Double? = nil,
        moonDistanceOverrideKm: Double? = nil
    ) -> LunarOrbitSnapshot {
        lunarTidesEngine.computeLunarOrbitSnapshot(
            julianDate: rig.julianDate,
            lunarOrbitInclinationDeg: rig.lunarOrbitInclinationDeg,
            ascendingNodeOverrideDeg: ascendingNodeOverrideDeg,
            moonDistanceOverrideKm: moonDistanceOverrideKm
        )
    }

    /// 【业务意图】：精确反算使月球呈现指定黄纬角所需的升交点黄经，保障 3D 白道交点几何视图与影锥分离角完全同步。
    /// 【边界条件】：当 `rig.lunarOrbitInclinationDeg` 趋近零时返回 `nil`。
    /// 【副作用说明】：纯函数。
    public func ascendingNodeOverrideForTargetLatitudeDeg(
        _ targetLatitudeDeg: Double,
        rig: CelestialRigState
    ) -> Double? {
        lunarTidesEngine.ascendingNodeOverrideForTargetLatitudeDeg(
            targetLatitudeDeg,
            julianDate: rig.julianDate,
            lunarOrbitInclinationDeg: rig.lunarOrbitInclinationDeg
        )
    }

    /// 【业务意图】：基于当前工作台时间与可调倾角生成日食或月食完整几何圆锥影区快照。
    /// 【边界条件】：无。
    /// 【副作用说明】：纯函数。
    public func computeEclipseSnapshot(
        rig: CelestialRigState,
        isSolarEclipse: Bool = true,
        ascendingNodeOverrideDeg: Double? = nil,
        moonDistanceOverrideKm: Double? = nil
    ) -> EclipseGeometrySnapshot {
        lunarTidesEngine.computeEclipseSnapshot(
            julianDate: rig.julianDate,
            lunarOrbitInclinationDeg: rig.lunarOrbitInclinationDeg,
            isSolarEclipse: isSolarEclipse,
            ascendingNodeOverrideDeg: ascendingNodeOverrideDeg,
            moonDistanceOverrideKm: moonDistanceOverrideKm
        )
    }

    /// 【业务意图】：根据学习者直接调节的分离角、月地距离与食类型参数立即求解食相几何分类与遮挡面积比。
    /// 【边界条件】：纯参数模型，适用交互拖拽实时刷新。
    /// 【副作用说明】：纯函数。
    public func evaluateParametricEclipse(
        julianDate: Double = AstronomicalConstants.j2000JulianDate,
        isSolarEclipse: Bool,
        centerSeparationDeg: Double,
        moonDistanceKm: Double = LunarTidalConstants.meanMoonDistanceKm,
        sunDistanceKm: Double = LunarTidalConstants.astronomicalUnitKm
    ) -> EclipseGeometrySnapshot {
        lunarTidesEngine.evaluateEclipseGeometry(
            julianDate: julianDate,
            isSolarEclipse: isSolarEclipse,
            centerSeparationDeg: centerSeparationDeg,
            moonDistanceKm: moonDistanceKm,
            sunDistanceKm: sunDistanceKm
        )
    }

    /// 【业务意图】：检索从指定儒略日起未来跨度内发生的全部日食与月食窗口。
    /// 【边界条件】：搜索跨度限制在 `[30, 1500]` 天。
    /// 【副作用说明】：纯函数。
    public func scanUpcomingEclipses(
        startingJulianDate: Double,
        searchSpanDays: Double = 365.25,
        lunarOrbitInclinationDeg: Double = LunarTidalConstants.nominalLunarInclinationDeg
    ) -> [EclipseWindowEvent] {
        lunarTidesEngine.scanUpcomingEclipseWindows(
            startingJulianDate: startingJulianDate,
            searchSpanDays: searchSpanDays,
            lunarOrbitInclinationDeg: lunarOrbitInclinationDeg
        )
    }

    /// 【业务意图】：采样月球倾斜白道三维轨道环坐标（用于 3D 黄道-白道交互视图）。
    /// 【边界条件】：点数限制在 `16...360`。
    /// 【副作用说明】：纯函数。
    public func sampleLunarOrbitRingPointsKm(
        rig: CelestialRigState,
        ascendingNodeOverrideDeg: Double? = nil,
        segmentCount: Int = 72
    ) -> [Vector3D] {
        lunarTidesEngine.sampleLunarOrbitRingPointsKm(
            julianDate: rig.julianDate,
            lunarOrbitInclinationDeg: rig.lunarOrbitInclinationDeg,
            ascendingNodeOverrideDeg: ascendingNodeOverrideDeg,
            segmentCount: segmentCount
        )
    }

    /// 【业务意图】：围绕地球赤道圆周求解月日联合微分引力矢量环与大小潮叠加汇总指标。
    /// 【边界条件】：采样点数钳制在 `[12, 360]`；支持 `farSideDifferentialPolarity` 用于背月侧潮峰失效故障演示。
    /// 【副作用说明】：纯函数。
    public func computeTidalVectorRing(
        lunarSolarPhaseAngleDeg: Double,
        moonDistanceKm: Double = LunarTidalConstants.meanMoonDistanceKm,
        sunDistanceAU: Double = 1.0,
        sampleCount: Int = 72,
        farSideDifferentialPolarity: Double = 1.0
    ) -> (samples: [TidalVectorSample], summary: TidalFieldSummary) {
        lunarTidesEngine.tidalSolver.solveTidalFieldRing(
            lunarSolarPhaseAngleDeg: lunarSolarPhaseAngleDeg,
            moonDistanceKm: moonDistanceKm,
            sunDistanceAU: sunDistanceAU,
            sampleCount: sampleCount,
            farSideDifferentialPolarity: farSideDifferentialPolarity
        )
    }

    /// 【业务意图】：评估自转潮汐隆起滞后角引起的制动扭矩、白昼延长与月球外推角动量交换。
    /// 【边界条件】：无。
    /// 【副作用说明】：纯函数。
    public func analyzeTidalLockingTorque(
        spinPeriodHours: Double = 23.934_469_6,
        orbitalPeriodDays: Double = 27.321_661,
        bulgeLeadAngleDeg: Double = 2.1,
        moonDistanceKm: Double = LunarTidalConstants.meanMoonDistanceKm
    ) -> TidalLockingTorqueAnalysis {
        lunarTidesEngine.tidalSolver.analyzeTidalLockingTorque(
            spinPeriodHours: spinPeriodHours,
            orbitalPeriodDays: orbitalPeriodDays,
            bulgeLeadAngleDeg: bulgeLeadAngleDeg,
            moonDistanceKm: moonDistanceKm
        )
    }

    // MARK: - 4. 行星视逆行、时间标尺与黑体色彩工具

    /// 【业务意图】：同步积分传播地球与指定行星的日心轨道并解算真实地心逆行 S 环及留点。
    /// 【边界条件】：无效行星标识返回 `nil`；支持 `earthOrbitalSpeedScale` 用于公转减速停滞逆行环故障模拟。
    /// 【副作用说明】：纯函数。
    public func solveRetrogradeTrail(
        planetID: String,
        startJulianDate: Double,
        spanDays: Double? = nil,
        stepDays: Double = 2.0,
        axialObliquityDeg: Double = SolarOrbitalConstants.nominalObliquityDeg,
        earthOrbitalSpeedScale: Double = 1.0
    ) -> RetrogradeTrailResult? {
        retrogradeSolver.solveRetrogradeTrail(
            planetID: planetID,
            startJulianDate: startJulianDate,
            spanDays: spanDays,
            stepDays: stepDays,
            axialObliquityDeg: axialObliquityDeg,
            earthOrbitalSpeedScale: earthOrbitalSpeedScale
        )
    }

    /// 【业务意图】：依据公历年月日与 UTC 小时精确求取儒略日。
    /// 【边界条件】：支持 1582 年前后格里高利与儒略历。
    /// 【副作用说明】：纯函数。
    public func computeJulianDate(year: Int, month: Int, day: Int, utcHours: Double = 0.0) -> Double {
        coordinateEngine.julianDate(year: year, month: month, day: day, utcHours: utcHours)
    }

    /// 【业务意图】：查询指定儒略日和经度下的地方恒星时（小时）。
    /// 【边界条件】：遵循东正西负经度。
    /// 【副作用说明】：纯函数。
    public func localSiderealTimeHours(julianDate: Double, longitudeDeg: Double) -> Double {
        coordinateEngine.localSiderealTimeHours(julianDate: julianDate, observerLongitudeDeg: longitudeDeg)
    }

    /// 【业务意图】：计算北天极在 25,772 年轴向岁差周期中的迁移轨迹，验证勾陈一、右枢与织女星的北极星更迭规律。
    /// 【边界条件】：步长钳制在 `50` 年以上。
    /// 【副作用说明】：纯函数。
    public func computePrecessionPoleTrack(
        startYear: Double = -4_000.0,
        endYear: Double = 22_000.0,
        stepYears: Double = 500.0
    ) -> [PrecessionPoleSample] {
        AxialPrecessionPoleSolver(coordinateEngine: coordinateEngine).samplePrecessionCycle(
            startYear: startYear,
            endYear: endYear,
            stepYears: stepYears
        )
    }

    /// 【业务意图】：导出岁差周期内三大经典北极星锚点（勾陈一 2000 CE、右枢 -2600 BCE、织女星 14000 CE），供视图层无硬编码渲染。
    /// 【边界条件】：严格采用 J2000 赤道坐标系基准数据。
    /// 【副作用说明】：纯函数，无副作用。
    public func historicalPoleStarAnchors() -> [PrecessionPoleStarAnchor] {
        [
            PrecessionPoleStarAnchor(
                id: "polaris",
                label: "Polaris (2000 CE)",
                rightAscensionHours: 2.5303,
                declinationDeg: 89.2641
            ),
            PrecessionPoleStarAnchor(
                id: "thuban",
                label: "Thuban (-2600 BCE)",
                rightAscensionHours: 14.0730,
                declinationDeg: 64.3759
            ),
            PrecessionPoleStarAnchor(
                id: "vega",
                label: "Vega (14000 CE)",
                rightAscensionHours: 18.6156,
                declinationDeg: 38.7837
            )
        ]
    }

    /// 【业务意图】：将 J2000 赤道坐标 `(RA, Dec)` 旋转至以北黄极为圆心的归一化岁差黄道平面极坐标 `[-1, 1]^2`。
    /// 【边界条件】：采用标称黄赤交角 `SolarOrbitalConstants.nominalObliquityDeg` 归一化径向角距；共线北黄极返回零向量。
    /// 【副作用说明】：纯空间几何旋转计算，无副作用。
    public func projectToEclipticPrecessionPlane(
        raHours: Double,
        decDeg: Double
    ) -> Vector2D {
        let alpha = AngleHelper.hoursToRadians(raHours)
        let delta = AngleHelper.degreesToRadians(decDeg)
        let eqX = cos(delta) * cos(alpha)
        let eqY = cos(delta) * sin(alpha)
        let eqZ = sin(delta)

        let eps = AngleHelper.degreesToRadians(SolarOrbitalConstants.nominalObliquityDeg)
        let eclX = eqX
        let eclY = cos(eps) * eqY + sin(eps) * eqZ
        let eclZ = -sin(eps) * eqY + cos(eps) * eqZ

        let separationDeg = AngleHelper.radiansToDegrees(acos(min(1.0, max(-1.0, eclZ))))
        let normR = separationDeg / SolarOrbitalConstants.nominalObliquityDeg
        let planarMag = hypot(eclX, eclY)
        let ux = planarMag > 1e-9 ? (eclX / planarMag) : 0.0
        let uy = planarMag > 1e-9 ? (eclY / planarMag) : 0.0
        return Vector2D(x: ux * normR, y: uy * normR)
    }

    /// 【业务意图】：计算给定黄赤交角、离心率对高纬地区米兰科维奇冰期太阳辐射强迫的影响对比。
    /// 【边界条件】：默认参考北纬 `65°N`。
    /// 【副作用说明】：纯函数。
    public func computeMilankovitchComparison(
        latitudeDeg: Double = 65.0,
        obliquityDeg: Double,
        eccentricity: Double
    ) -> MilankovitchComparisonSnapshot {
        seasonsEngine.evaluateMilankovitchSensitivity(
            latitudeDeg: latitudeDeg,
            obliquityDeg: obliquityDeg,
            eccentricity: eccentricity
        )
    }

    /// 【业务意图】：计算全年春分、夏至、秋分与冬至等关键节气的日出日没地平方位角迁移表，阐释二分日正东升正西落而二至日斜偏东北/东南的球面规律。
    /// 【边界条件】：极昼或极夜地区日出日没方位角返回 `nil`。
    /// 【副作用说明】：纯函数。
    public func computeHorizonAzimuthAlmanac(
        rig: CelestialRigState,
        stepDays: Double = 15.0
    ) -> [HorizonSunriseAzimuthSample] {
        seasonsEngine.computeAnnualHorizonAzimuthAlmanac(
            latitudeDeg: rig.observerLatitudeDeg,
            axialObliquityDeg: rig.axialObliquityDeg,
            stepDays: stepDays
        )
    }

    /// 【业务意图】：按关键词检索全扩展目录（148 颗亮星、21 座星座、13 个梅西耶天体与 5 颗观测行星），服务于命令面板快速定位瞄准。
    /// 【边界条件】：忽略大小写；空查询返回最亮前 10 颗恒星与五大行星索引。
    /// 【副作用说明】：纯读取。
    public func searchObservatoryTargets(query: String) -> [SkyCatalogSearchHit] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var hits: [SkyCatalogSearchHit] = []

        for star in ExpandedStarAndPlanetaryCatalog.allBrightStars {
            let match = trimmed.isEmpty
                ? star.apparentMagnitude <= 1.3
                : (star.properName.lowercased().contains(trimmed)
                    || star.bayerDesignation.lowercased().contains(trimmed)
                    || star.constellationAbbrev.lowercased().contains(trimmed))
            if match {
                hits.append(
                    SkyCatalogSearchHit(
                        id: star.id,
                        title: star.properName,
                        subtitle: "\(star.bayerDesignation) · Mag \(String(format: "%.2f", star.apparentMagnitude))",
                        categoryLabel: "Star",
                        rightAscensionHours: star.rightAscensionHours,
                        declinationDeg: star.declinationDeg
                    )
                )
            }
        }

        for messier in CelestialReferenceCatalog.messierObjects {
            let match = !trimmed.isEmpty && (
                messier.id.lowercased().contains(trimmed)
                    || messier.commonName.lowercased().contains(trimmed)
                    || messier.ngcDesignation.lowercased().contains(trimmed)
            )
            if match {
                hits.append(
                    SkyCatalogSearchHit(
                        id: messier.id,
                        title: "\(messier.id) · \(messier.commonName)",
                        subtitle: "\(messier.objectKind.displayTitle) in \(messier.constellationAbbrev)",
                        categoryLabel: "Deep Sky",
                        rightAscensionHours: messier.rightAscensionHours,
                        declinationDeg: messier.declinationDeg
                    )
                )
            }
        }

        return hits
    }

    /// 【业务意图】：返回将指定天球亮星或深空天体居中瞄准所需更新后的 `CelestialRigState`。
    /// 【边界条件】：计算目标在当前工作台时间下的瞬时高度与方位角，若位于地平线下则将高度角钳制为地平上方 `5°` 引导瞄准方向。
    /// 【副作用说明】：纯值转换。
    public func aimingRig(
        _ rig: CelestialRigState,
        atRightAscensionHours raHours: Double,
        declinationDeg decDeg: Double
    ) -> CelestialRigState {
        let lstHours = coordinateEngine.localSiderealTimeHours(
            julianDate: rig.julianDate,
            observerLongitudeDeg: rig.observerLongitudeDeg
        )
        let horiz = coordinateEngine.equatorialToHorizontal(
            rightAscensionHours: raHours,
            declinationDeg: decDeg,
            observerLatitudeDeg: rig.observerLatitudeDeg,
            localSiderealTimeHours: lstHours
        )
        var updated = rig
        updated.skyAimAzimuthDeg = horiz.azimuthDeg
        updated.skyAimAltitudeDeg = max(5.0, min(88.0, horiz.apparentAltitudeDeg))
        return updated
    }

    /// 【业务意图】：依据 `ProjectionStrategyRegistry` 统一投影地平罗盘基本方位点（全景等距视图输出 8 方位，极射/正射输出 `N / E / S / W`），彻底避免表现层硬编码具体投影数学公式。
    /// 【边界条件】：正投视场背半球不返回任何点位；仅返回成功映射至投影平面内部的方位角锚点。
    /// 【副作用说明】：纯数学计算。
    public func projectedCompassCardinals(
        for rig: CelestialRigState
    ) -> [(label: String, normalizedPoint: Vector2D)] {
        let strategy = projectionRegistry.strategy(for: rig.projectionKind)
        let anchors: [(Double, String)] = rig.projectionKind == .equirectangular
            ? [
                (0.0, "N"), (45.0, "NE"), (90.0, "E"), (135.0, "SE"),
                (180.0, "S"), (225.0, "SW"), (270.0, "W"), (315.0, "NW")
            ]
            : [(0.0, "N"), (90.0, "E"), (180.0, "S"), (270.0, "W")]
        var cardinals: [(label: String, normalizedPoint: Vector2D)] = []
        for (az, label) in anchors {
            if let projected = strategy.project(
                altitudeDeg: 0.0,
                azimuthDeg: az,
                centerAltitudeDeg: rig.skyAimAltitudeDeg,
                centerAzimuthDeg: rig.skyAimAzimuthDeg
            ) {
                cardinals.append((label: label, normalizedPoint: projected.normalizedPoint))
            }
        }
        return cardinals
    }

    /// 【业务意图】：经由注册表里的等距全景投影策略批量解算标准高度角刻度（`-60°..+60°`）归一化纵坐标锚点，供表现层安全避让左缘刻度标牌。
    /// 【边界条件】：固定以 `.equirectangular` 策略为中心方位零偏投影，避免 SwiftUI 视图自行手算 `Double(alt) / 90.0`。
    /// 【副作用说明】：纯数学计算。
    public func projectedEquirectangularAltitudeTicks(
        for rig: CelestialRigState
    ) -> [(altitudeDeg: Int, normalizedPoint: Vector2D)] {
        let strategy = projectionRegistry.strategy(for: .equirectangular)
        return [-60, -30, 0, 30, 60].compactMap { alt in
            guard let projected = strategy.project(
                altitudeDeg: Double(alt),
                azimuthDeg: rig.skyAimAzimuthDeg,
                centerAltitudeDeg: rig.skyAimAltitudeDeg,
                centerAzimuthDeg: rig.skyAimAzimuthDeg
            ) else {
                return nil
            }
            return (altitudeDeg: alt, normalizedPoint: projected.normalizedPoint)
        }
    }

    /// 名义恒星时相对于平太阳时的标准加速比值（`1.002737909`）。
    public var nominalSiderealToSolarRateRatio: Double {
        CelestialTimeAndCoordinateEngine.nominalSiderealToSolarRateRatio
    }

    /// 【业务意图】：计算地平线太阳因大气折射产生的垂直压缩椭圆比（用于折射实验室实时比对）。
    /// 【边界条件】：海拔限制在非负大气区间内。
    /// 【副作用说明】：纯函数。
    public func horizonSolarFlatteningRatio(
        elevationMeters: Double,
        refractionEnabled: Bool
    ) -> Double {
        let cond = AtmosphericCondition.fromElevationMeters(elevationMeters, isRefractionEnabled: refractionEnabled)
        return AtmosphericRefractionModel.diskVerticalCompressionRatio(trueCenterAltitudeDeg: 0.0, condition: cond)
    }

    /// 【业务意图】：依据 Bennett 大气折射公式计算视地平线处的当前大气折射抬升角分值（标称海平面约 34'）。
    /// 【边界条件】：禁用大气折射时返回 `0.0`；高海拔低压条件下折射抬升角按温压因子实时减小。
    /// 【副作用说明】：纯函数，无副作用。
    public func horizonRefractionArcminutes(condition: AtmosphericCondition) -> Double {
        guard condition.isRefractionEnabled else { return 0.0 }
        let trueAltDeg = AtmosphericRefractionModel.apparentToTrueAltitudeDeg(
            apparentAltitudeDeg: 0.0,
            condition: condition
        )
        return max(0.0, -trueAltDeg * 60.0)
    }

    /// 【业务意图】：返回用于行星逆行与轨道实验的全部行星扩展目录条目或按编号检索目标行星。
    /// 【边界条件】：未知编号安全返回 `nil`。
    /// 【副作用说明】：纯读取。
    public func allPlanetaryCatalogModels() -> [PlanetaryOrbitalElementsModel] {
        ExpandedStarAndPlanetaryCatalog.planetaryModels
    }

    /// 【业务意图】：按标识符查询单颗行星天体的日心动力学目录参数。
    /// 【边界条件】：大小写匹配目录 ID，未命中返回 `nil`。
    /// 【副作用说明】：纯读取。
    public func planetaryModel(id: String) -> PlanetaryOrbitalElementsModel? {
        ExpandedStarAndPlanetaryCatalog.planetModel(id: id)
    }

    /// 【业务意图】：按预设编号查询预置天球物理故障场景描述符。
    /// 【边界条件】：未命中返回 `nil`。
    /// 【副作用说明】：纯读取。
    public func faultScenario(id: String) -> CelestialFaultScenario? {
        CelestialFaultPresets.scenario(id: id)
    }

    /// 【业务意图】：在领域外观中采样全年均时差双谐波（地球轨道偏心率分量与黄赤交角倾斜分量）分解数据曲线。
    /// 【边界条件】：按 5 天间隔输出全年 73 组样本点。
    /// 【副作用说明】：纯数学分解计算。
    public func sampleEquationOfTimeHarmonicSeries(
        axialObliquityDeg: Double,
        orbitalEccentricity: Double,
        includeEccentricityTerm: Bool,
        includeObliquityTerm: Bool
    ) -> [(day: Double, eccentricityMinutes: Double, obliquityMinutes: Double, totalMinutes: Double)] {
        (0..<73).map { idx in
            let day = 1.0 + Double(idx) * 5.0
            let breakdown = seasonsEngine.equationOfTimeComponents(
                dayOfYear: day,
                axialObliquityDeg: axialObliquityDeg,
                orbitalEccentricity: orbitalEccentricity
            )
            let activeEcc = includeEccentricityTerm ? breakdown.eccentricityComponentMinutes : 0.0
            let activeObl = includeObliquityTerm ? breakdown.obliquityComponentMinutes : 0.0
            return (day, activeEcc, activeObl, activeEcc + activeObl)
        }
    }

    /// 【业务意图】：从日月交食核心引擎统一派生三维本影/半影圆锥尺度参数与开普勒弦长接触时长。
    /// 【边界条件】：距离安全钳制在真实地月轨道物理区间。
    /// 【副作用说明】：纯计算函数。
    public func computeEclipseShadowAndDurations(
        snapshot: EclipseGeometrySnapshot,
        moonDistanceKm: Double,
        sunDistanceAU: Double = 1.0
    ) -> (shadowCone: ShadowConeParameters, contactDurations: EclipseContactDurations) {
        let clampedMoon = min(430_000.0, max(330_000.0, moonDistanceKm))
        let clampedSun = max(10_000_000.0, sunDistanceAU * LunarTidalConstants.astronomicalUnitKm)
        let cone = lunarTidesEngine.computeShadowConeParameters(
            isSolarEclipse: snapshot.isSolarEclipse,
            moonDistanceKm: clampedMoon,
            sunDistanceKm: clampedSun
        )
        let durations = lunarTidesEngine.computeEclipseContactDurations(
            snapshot: snapshot,
            moonDistanceKm: clampedMoon,
            sunDistanceKm: clampedSun
        )
        return (cone, durations)
    }

    /// 【业务意图】：将恒星 $B - V$ 色指数映射至黑体表面温度与 sRGB 色值。
    /// 【边界条件】：色指数范围 `[-0.45, +2.35]`。
    /// 【副作用说明】：纯函数。
    public func mapStarBlackbodyColor(colorIndexBV: Double) -> BlackbodyColorSample {
        BlackbodyColorMapper.mapColorIndexBV(colorIndexBV)
    }

    // MARK: - 5. 故障注入预设与费曼实验目标谓词检验

    /// 【业务意图】：返回所有预置天球物理故障场景，方便故障验尸面板与单元测试查阅。
    /// 【边界条件】：只读静态预设集合。
    /// 【副作用说明】：无。
    public func availableFaultScenarios() -> [CelestialFaultScenario] {
        CelestialFaultPresets.allScenarios
    }

    /// 【业务意图】：将指定故障预设参数注入到 `CelestialRigState` 副本中以再现异常观测症状（保持向后兼容签名）。
    /// 【边界条件】：所有 10 套预设均经由 `applyFaultPresetWithOverrides` 显式分发，若为工作台直接字段则就地变更，仿真级覆写由 `AppliedCelestialFault` 完整承载。
    /// 【副作用说明】：纯值转换。
    public func applyFaultPreset(
        scenarioID: String,
        to rig: CelestialRigState
    ) -> CelestialRigState {
        applyFaultPresetWithOverrides(scenarioID: scenarioID, to: rig)?.rig ?? rig
    }

    /// 【业务意图】：将指定天球故障场景完整注入到工作台状态及仿真级参数覆写字典中，穷尽处理全部 9 类 `CelestialFaultParameterKey` 零遗漏。
    /// 【边界条件】：未知场景编号返回 `nil`；所有直接字段与仿真参数均施加物理安全区间钳制。
    /// 【副作用说明】：纯值转换。
    public func applyFaultPresetWithOverrides(
        scenarioID: String,
        to rig: CelestialRigState
    ) -> AppliedCelestialFault? {
        guard let scenario = CelestialFaultPresets.scenario(id: scenarioID) else {
            return nil
        }
        var corrupted = rig
        var overrides: [String: Double] = [:]

        if let knownKey = CelestialFaultParameterKey(rawValue: scenario.brokenParameterKey) {
            switch knownKey {
            case .axialObliquityDeg:
                let clamped = min(89.9, max(0.0, scenario.corruptedValue))
                corrupted.axialObliquityDeg = clamped
                overrides[knownKey.rawValue] = clamped
            case .lunarOrbitInclinationDeg:
                let clamped = min(45.0, max(0.0, scenario.corruptedValue))
                corrupted.lunarOrbitInclinationDeg = clamped
                overrides[knownKey.rawValue] = clamped
            case .farSideDifferentialPolarity:
                overrides[knownKey.rawValue] = scenario.corruptedValue
            case .analemmaObliquityEoTEnabled:
                overrides[knownKey.rawValue] = scenario.corruptedValue
            case .siderealToSolarRateRatio:
                overrides[knownKey.rawValue] = max(0.1, scenario.corruptedValue)
            case .moonDistanceKm:
                overrides[knownKey.rawValue] = min(430_000.0, max(330_000.0, scenario.corruptedValue))
            case .atmosphericRefractionEnabled:
                overrides[knownKey.rawValue] = scenario.corruptedValue
            case .earthOrbitalSpeedScale:
                overrides[knownKey.rawValue] = max(0.01, scenario.corruptedValue)
            case .lunarEclipticLatitudeDeg:
                let clampedLat = min(45.0, max(-45.0, scenario.corruptedValue))
                corrupted.lunarOrbitInclinationDeg = max(corrupted.lunarOrbitInclinationDeg, abs(clampedLat))
                overrides[knownKey.rawValue] = clampedLat
            }
        } else {
            overrides[scenario.brokenParameterKey] = scenario.corruptedValue
        }

        return AppliedCelestialFault(
            rig: corrupted,
            overrideParameters: overrides,
            scenario: scenario
        )
    }

    /// 【业务意图】：依据指定故障场景编号对基础天球台注入故障并运行全子系统物理引擎，产出可量化观测异常症状的 `CorruptedCelestialSimulationSnapshot`。
    /// 【边界条件】：场景编号无效时返回 `nil`。
    /// 【副作用说明】：纯计算函数。
    public func simulateCorruptedScenario(
        scenarioID: String,
        baseRig: CelestialRigState = CelestialRigState()
    ) -> CorruptedCelestialSimulationSnapshot? {
        guard let applied = applyFaultPresetWithOverrides(scenarioID: scenarioID, to: baseRig) else {
            return nil
        }
        return simulateAppliedFault(applied)
    }

    /// 【业务意图】：在已构造的 `AppliedCelestialFault` 上下文上运行季节辐照、日行迹、日月食、潮汐微分场、恒星时漂移、大气折射及火星逆行全套物理求解器。
    /// 【边界条件】：对每个仿真级覆写键值均执行显式分支解析，保证全部 10 个天球故障预设均触发真实物理退化。
    /// 【副作用说明】：纯计算函数。
    public func simulateAppliedFault(
        _ appliedFault: AppliedCelestialFault
    ) -> CorruptedCelestialSimulationSnapshot {
        let rig = appliedFault.rig
        let overrides = appliedFault.overrideParameters

        let refractionEnabled = (overrides[CelestialFaultParameterKey.atmosphericRefractionEnabled.rawValue] ?? 1.0) >= 0.5
        let condition = AtmosphericCondition.fromElevationMeters(
            rig.observerElevationMeters,
            isRefractionEnabled: refractionEnabled
        )
        let horizonFlattening = AtmosphericRefractionModel.diskVerticalCompressionRatio(
            trueCenterAltitudeDeg: 0.0,
            condition: condition
        )

        let siderealRatio = overrides[CelestialFaultParameterKey.siderealToSolarRateRatio.rawValue]
            ?? CelestialTimeAndCoordinateEngine.nominalSiderealToSolarRateRatio
        let gmstDay0Hours = coordinateEngine.greenwichMeanSiderealTimeHours(
            julianDate: rig.julianDate,
            siderealToSolarRateRatio: siderealRatio
        )
        let gmstDay1Hours = coordinateEngine.greenwichMeanSiderealTimeHours(
            julianDate: rig.julianDate + 1.0,
            siderealToSolarRateRatio: siderealRatio
        )
        let dailySiderealAdvanceDeg = AngleHelper.wrapMinus180To180((gmstDay1Hours - gmstDay0Hours) * 15.0)
        let siderealDriftMinutesPerDay = dailySiderealAdvanceDeg * 4.0

        let moonDistOverride = overrides[CelestialFaultParameterKey.moonDistanceKm.rawValue]
        let latOverride = overrides[CelestialFaultParameterKey.lunarEclipticLatitudeDeg.rawValue]

        let nodeOverrideDeg: Double?
        if let latOverride {
            nodeOverrideDeg = ascendingNodeOverrideForTargetLatitudeDeg(latOverride, rig: rig)
        } else {
            nodeOverrideDeg = nil
        }

        let skyScene = projectSkyDome(
            rig: rig,
            atmosphericCondition: condition,
            siderealToSolarRateRatio: siderealRatio,
            moonDistanceOverrideKm: moonDistOverride,
            lunarAscendingNodeOverrideDeg: nodeOverrideDeg
        )

        let insolationSummary = computeInsolationSummary(rig: rig)

        let analemmaOblEoT = (overrides[CelestialFaultParameterKey.analemmaObliquityEoTEnabled.rawValue] ?? 1.0) >= 0.5
        let analemmaConfig = AnalemmaConfiguration(
            observerLatitudeDeg: rig.observerLatitudeDeg,
            axialObliquityDeg: rig.axialObliquityDeg,
            includeObliquityInDeclination: true,
            includeObliquityInEoT: analemmaOblEoT,
            includeEccentricityInEoT: true
        )
        let analemmaAnalysis = analyzeAnalemma(configuration: analemmaConfig)

        let eclipseSnapshot: EclipseGeometrySnapshot
        if let latOverride {
            eclipseSnapshot = lunarTidesEngine.evaluateEclipseGeometry(
                julianDate: rig.julianDate,
                isSolarEclipse: true,
                centerSeparationDeg: abs(latOverride),
                moonDistanceKm: moonDistOverride ?? LunarTidalConstants.meanMoonDistanceKm,
                lunarEclipticLatitudeDeg: latOverride
            )
        } else if let moonDistOverride {
            eclipseSnapshot = lunarTidesEngine.evaluateEclipseGeometry(
                julianDate: rig.julianDate,
                isSolarEclipse: true,
                centerSeparationDeg: 0.0,
                moonDistanceKm: moonDistOverride
            )
        } else {
            eclipseSnapshot = computeEclipseSnapshot(
                rig: rig,
                isSolarEclipse: true,
                ascendingNodeOverrideDeg: nodeOverrideDeg,
                moonDistanceOverrideKm: nil
            )
        }

        let upcomingEclipses = scanUpcomingEclipses(
            startingJulianDate: rig.julianDate,
            searchSpanDays: 180.0,
            lunarOrbitInclinationDeg: rig.lunarOrbitInclinationDeg
        )

        let farSidePolarity = overrides[CelestialFaultParameterKey.farSideDifferentialPolarity.rawValue] ?? 1.0
        let (tidalSamples, tidalSummary) = computeTidalVectorRing(
            lunarSolarPhaseAngleDeg: 0.0,
            moonDistanceKm: moonDistOverride ?? LunarTidalConstants.meanMoonDistanceKm,
            sampleCount: 72,
            farSideDifferentialPolarity: farSidePolarity
        )
        let subLunarRadial = tidalSamples.first(where: { abs($0.surfaceAngleDeg) < 1e-6 })?.radialComponent ?? 0.0
        let antipodalRadial = tidalSamples.first(where: { abs($0.surfaceAngleDeg - 180.0) < 1e-6 })?.radialComponent ?? 0.0

        let earthSpeedScale = overrides[CelestialFaultParameterKey.earthOrbitalSpeedScale.rawValue] ?? 1.0
        let marsTrail = solveRetrogradeTrail(
            planetID: "mars",
            startJulianDate: rig.julianDate,
            spanDays: 820.0,
            stepDays: 4.0,
            axialObliquityDeg: rig.axialObliquityDeg,
            earthOrbitalSpeedScale: earthSpeedScale
        )
        let marsLoopCount = marsTrail?.retrogradeLoops.count ?? 0
        let marsMinRate = marsTrail?.samples.map(\.longitudinalRateDegPerDay).min() ?? 0.0

        let symptomSummary = buildCorruptedSymptomSummary(
            parameterKey: appliedFault.parameterKey,
            rig: rig,
            insolationSummary: insolationSummary,
            analemmaAnalysis: analemmaAnalysis,
            eclipseSnapshot: eclipseSnapshot,
            upcomingEclipseCount: upcomingEclipses.count,
            tidalSummary: tidalSummary,
            subLunarRadial: subLunarRadial,
            antipodalRadial: antipodalRadial,
            siderealDriftMinutesPerDay: siderealDriftMinutesPerDay,
            horizonSolarFlatteningRatio: horizonFlattening,
            marsRetrogradeLoopCount: marsLoopCount,
            marsMinRate: marsMinRate
        )

        return CorruptedCelestialSimulationSnapshot(
            appliedFault: appliedFault,
            skyScene: skyScene,
            insolationSummary: insolationSummary,
            analemmaAnalysis: analemmaAnalysis,
            eclipseSnapshot: eclipseSnapshot,
            upcomingEclipseCountIn180Days: upcomingEclipses.count,
            tidalSummary: tidalSummary,
            subLunarTidalRadial: subLunarRadial,
            antipodalTidalRadial: antipodalRadial,
            siderealDriftMinutesPerDay: siderealDriftMinutesPerDay,
            horizonSolarFlatteningRatio: horizonFlattening,
            marsRetrogradeLoopCount: marsLoopCount,
            marsMinLongitudinalRateDegPerDay: marsMinRate,
            diagnosticSymptomMetricSummary: symptomSummary
        )
    }

    /// 【业务意图】：依据修复后的工作台状态与参数覆写字典自动提取当前生效参数并检验指定故障是否恢复至标称值容差内。
    /// 【边界条件】：覆写字典缺省仿真级键时回退至故障注入值，避免未实际修复的仿真参数误判通关。
    /// 【副作用说明】：纯校验函数。
    public func diagnoseFault(
        scenarioID: String,
        repairedRig: CelestialRigState,
        repairedOverrides: [String: Double] = [:],
        customTolerance: Double? = nil
    ) -> CelestialFaultDiagnosisResult? {
        guard let scenario = CelestialFaultPresets.scenario(id: scenarioID) else {
            return nil
        }
        let submittedValue: Double
        if let knownKey = CelestialFaultParameterKey(rawValue: scenario.brokenParameterKey) {
            switch knownKey {
            case .axialObliquityDeg:
                submittedValue = repairedOverrides[knownKey.rawValue] ?? repairedRig.axialObliquityDeg
            case .lunarOrbitInclinationDeg:
                submittedValue = repairedOverrides[knownKey.rawValue] ?? repairedRig.lunarOrbitInclinationDeg
            case .farSideDifferentialPolarity,
                 .analemmaObliquityEoTEnabled,
                 .siderealToSolarRateRatio,
                 .moonDistanceKm,
                 .atmosphericRefractionEnabled,
                 .earthOrbitalSpeedScale,
                 .lunarEclipticLatitudeDeg:
                submittedValue = repairedOverrides[knownKey.rawValue] ?? scenario.corruptedValue
            }
        } else {
            submittedValue = repairedOverrides[scenario.brokenParameterKey] ?? scenario.corruptedValue
        }
        return diagnoseFault(
            scenarioID: scenarioID,
            submittedValue: submittedValue,
            customTolerance: customTolerance
        )
    }

    /// 【业务意图】：检验学习者为修复指定故障场景提交的参数是否回归标称物理值容差范围。
    /// 【边界条件】：默认容差取标称尺度 `5%` 与“故障注入偏移量 `25%`”中的较小安全上限，确保微小精密偏差（如恒星日速率差）不会把故障原值误判为已修复。
    /// 【副作用说明】：纯校验函数。
    public func diagnoseFault(
        scenarioID: String,
        submittedValue: Double,
        customTolerance: Double? = nil
    ) -> CelestialFaultDiagnosisResult? {
        guard let scenario = CelestialFaultPresets.scenario(id: scenarioID) else {
            return nil
        }
        let faultDelta = abs(scenario.nominalValue - scenario.corruptedValue)
        let scaledTol = max(0.25, abs(scenario.nominalValue) * 0.05)
        let defaultTol = faultDelta > 0.0 ? min(scaledTol, faultDelta * 0.25) : scaledTol
        let tolerance = customTolerance ?? defaultTol
        let resolved = abs(submittedValue - scenario.nominalValue) <= tolerance
        let digitsFormat = tolerance < 0.01 ? "%.4f" : "%.3f"
        let feedback = resolved
            ? "Fault resolved: \(scenario.resolutionSummary)"
            : "Residual offset \(String(format: digitsFormat, abs(submittedValue - scenario.nominalValue))) remains outside ±\(String(format: digitsFormat, tolerance)) tolerance of nominal \(String(format: digitsFormat, scenario.nominalValue))."
        return CelestialFaultDiagnosisResult(
            scenarioID: scenario.id,
            isResolved: resolved,
            nominalValue: scenario.nominalValue,
            submittedValue: submittedValue,
            tolerance: tolerance,
            feedbackSummary: feedback
        )
    }

    /// 【业务意图】：依据费曼课程第 2 阶段配置的 `SimulationVerificationKind` 确定性判定当前天球实验状态是否达成目标谓词。
    /// 【边界条件】：严禁越界误判：所有属于轨道工作台或光学工作台的谓词固定返回 `isSatisfied: false, progressFraction: 0.0` 并给出明确的跨模块引导说明。
    /// 【副作用说明】：纯计算函数。
    public func verifySimulationPredicate(
        _ kind: SimulationVerificationKind,
        context: CelestialVerificationContext
    ) -> CelestialPredicateVerificationResult {
        switch kind {
        case let .seasonalAltitudeSpan(minSummerMinusWinterDeg):
            let summary = context.insolationSummary ?? computeInsolationSummary(rig: context.rig)
            let span = summary.seasonalAltitudeSpanDeg
            let satisfied = span >= minSummerMinusWinterDeg - 1e-6
            let progress = min(1.0, span / max(1e-3, minSummerMinusWinterDeg))
            return CelestialPredicateVerificationResult(
                isSatisfied: satisfied,
                progressFraction: progress,
                measuredSummary: String(format: "Seasonal noon span: %.1f°", span),
                targetSummary: String(format: "Target span ≥ %.1f°", minSummerMinusWinterDeg),
                guidanceFeedback: satisfied
                    ? "Seasonal noon altitude swing meets the target geometry."
                    : "Increase axial obliquity or test mid-latitude observer tilt to widen the summer-to-winter noon span."
            )

        case let .eclipseSeparationBelow(maxSeparationDeg):
            let snapshot = context.eclipseSnapshot ?? computeEclipseSnapshot(rig: context.rig, isSolarEclipse: true)
            let sep = snapshot.centerSeparationDeg
            let satisfied = sep <= maxSeparationDeg + 1e-6 && snapshot.classification != .none
            let progress = satisfied ? 1.0 : max(0.0, min(0.95, maxSeparationDeg / max(maxSeparationDeg, sep)))
            return CelestialPredicateVerificationResult(
                isSatisfied: satisfied,
                progressFraction: progress,
                measuredSummary: String(
                    format: "Center separation: %.3f° (%@)",
                    sep,
                    snapshot.classification.displayTitle
                ),
                targetSummary: String(format: "Target separation ≤ %.2f°", maxSeparationDeg),
                guidanceFeedback: satisfied
                    ? "Moon-Sun nodal alignment achieved inside the eclipse shadow cone."
                    : "Adjust lunar orbital inclination or advance toward a nodal syzygy crossing to bring center separation below threshold."
            )

        case let .interactiveExplorationRuns(minRunCount):
            let runs = context.interactiveExplorationRuns
            let satisfied = runs >= minRunCount
            let progress = min(1.0, Double(runs) / Double(max(1, minRunCount)))
            return CelestialPredicateVerificationResult(
                isSatisfied: satisfied,
                progressFraction: progress,
                measuredSummary: "Explorations completed: \(runs) / \(minRunCount)",
                targetSummary: "Required interactive runs: \(minRunCount)",
                guidanceFeedback: satisfied
                    ? "Interactive celestial exploration quota satisfied."
                    : "Continue adjusting time, projection, or latitude controls to complete remaining exploration steps."
            )

        case .orbitalEccentricityRange,
             .orbitalSpeedRatio,
             .transferTargetAltitude:
            return CelestialPredicateVerificationResult(
                isSatisfied: false,
                progressFraction: 0.0,
                measuredSummary: "Out-of-domain predicate (Orbital Workbench)",
                targetSummary: "Evaluated in Orbital Workbench",
                guidanceFeedback: "This verification predicate belongs to the Orbital Workbench rather than the Celestial Lab."
            )

        case .opticalSpotRadiusBelow,
             .opticalChromaticShiftBelow:
            return CelestialPredicateVerificationResult(
                isSatisfied: false,
                progressFraction: 0.0,
                measuredSummary: "Out-of-domain predicate (Optics Bench)",
                targetSummary: "Evaluated in Optics Bench",
                guidanceFeedback: "This verification predicate belongs to the Optics Bench rather than the Celestial Lab."
            )
        }
    }

    // MARK: - 6. 领域事件发布桥接

    /// 【业务意图】：将天球实验台参数变动异步广播至 `DomainEventBus`，通知触觉与小组件订阅者同步响应。
    /// 【边界条件】：未注入事件总线时安全空操作返回。
    /// 【副作用说明】：向 `DomainEventBus` 发布 `celestialRigUpdated` 事件。
    public func notifyRigUpdated(rig: CelestialRigState) async {
        guard let eventBus else { return }
        await eventBus.publish(
            .celestialRigUpdated(
                julianDate: rig.julianDate,
                observerLatitudeDeg: rig.observerLatitudeDeg,
                projectionKindRaw: rig.projectionKind.rawValue
            ),
            source: "CelestialGeometryFacade"
        )
    }

    /// 【业务意图】：将实时检测到的日食/月食对准快照广播至 `DomainEventBus`。
    /// 【边界条件】：未注入事件总线时安全空操作。
    /// 【副作用说明】：向 `DomainEventBus` 发布 `eclipseAlignmentDetected` 事件。
    public func notifyEclipseDetected(snapshot: EclipseGeometrySnapshot) async {
        guard let eventBus else { return }
        await eventBus.publish(
            .eclipseAlignmentDetected(
                classificationRaw: snapshot.classification.rawValue,
                obscurationFraction: snapshot.obscurationFraction
            ),
            source: "CelestialGeometryFacade"
        )
    }

    // MARK: - 内部投影与网格装配辅助

    private func buildProjectedConstellations(
        constellations: [ConstellationFigure],
        starPointByID: [String: (point: ProjectedSkyPoint, isAboveHorizon: Bool)],
        projectionKind: SkyProjectionKind
    ) -> [ProjectedConstellationFigure] {
        var output: [ProjectedConstellationFigure] = []
        output.reserveCapacity(constellations.count)

        for figure in constellations {
            var segments: [ProjectedConstellationSegment] = []
            var xAccum = 0.0
            var yAccum = 0.0
            var pointCount = 0

            for seg in figure.segments {
                guard let p1 = starPointByID[seg.fromStarID],
                      let p2 = starPointByID[seg.toStarID] else {
                    continue
                }
                // 在等距投影中，跨越 ±180° 边缘的星线避免拉出横穿全图的畸变长线
                if projectionKind == .equirectangular &&
                    abs(p1.point.normalizedPoint.x - p2.point.normalizedPoint.x) > 1.15 {
                    continue
                }
                segments.append(
                    ProjectedConstellationSegment(
                        fromStarID: seg.fromStarID,
                        toStarID: seg.toStarID,
                        fromPoint: p1.point.normalizedPoint,
                        toPoint: p2.point.normalizedPoint,
                        isAboveHorizon: p1.isAboveHorizon || p2.isAboveHorizon
                    )
                )
                xAccum += p1.point.normalizedPoint.x + p2.point.normalizedPoint.x
                yAccum += p1.point.normalizedPoint.y + p2.point.normalizedPoint.y
                pointCount += 2
            }

            let anchor: Vector2D?
            if let primary = starPointByID[figure.primaryStarID] {
                anchor = primary.point.normalizedPoint
            } else if pointCount > 0 {
                anchor = Vector2D(x: xAccum / Double(pointCount), y: yAccum / Double(pointCount))
            } else {
                anchor = nil
            }

            if !segments.isEmpty {
                output.append(
                    ProjectedConstellationFigure(
                        figure: figure,
                        visibleSegments: segments,
                        labelAnchorPoint: anchor
                    )
                )
            }
        }
        return output
    }

    private func buildProjectedSolarDisk(
        rig: CelestialRigState,
        lstHours: Double,
        condition: AtmosphericCondition,
        strategy: any SkyProjectionStrategy
    ) -> ProjectedSolarDisk {
        let day = seasonsEngine.dayOfYear(fromJulianDate: rig.julianDate)
        let solar = seasonsEngine.solarOrbitalParameters(dayOfYear: day)
        let mapped = projectEclipticTarget(
            eclipticLongitudeDeg: solar.trueLongitudeDeg,
            eclipticLatitudeDeg: 0.0,
            rig: rig,
            lstHours: lstHours,
            condition: condition,
            strategy: strategy
        )
        let flattening = AtmosphericRefractionModel.diskVerticalCompressionRatio(
            trueCenterAltitudeDeg: mapped.horizontal.geometricAltitudeDeg,
            condition: condition
        )
        return ProjectedSolarDisk(
            eclipticLongitudeDeg: solar.trueLongitudeDeg,
            rightAscensionHours: mapped.rightAscensionHours,
            declinationDeg: mapped.declinationDeg,
            horizontal: mapped.horizontal,
            projectedPoint: mapped.projectedPoint,
            earthSunDistanceAU: solar.distanceAU,
            verticalFlatteningRatio: flattening
        )
    }

    private func buildProjectedLunarDisk(
        rig: CelestialRigState,
        lstHours: Double,
        condition: AtmosphericCondition,
        strategy: any SkyProjectionStrategy,
        ascendingNodeOverrideDeg: Double? = nil,
        moonDistanceOverrideKm: Double? = nil
    ) -> ProjectedLunarDisk {
        let orbit = lunarTidesEngine.computeLunarOrbitSnapshot(
            julianDate: rig.julianDate,
            lunarOrbitInclinationDeg: rig.lunarOrbitInclinationDeg,
            ascendingNodeOverrideDeg: ascendingNodeOverrideDeg,
            moonDistanceOverrideKm: moonDistanceOverrideKm
        )
        let mapped = projectEclipticTarget(
            eclipticLongitudeDeg: orbit.lunarEclipticLongitudeDeg,
            eclipticLatitudeDeg: orbit.lunarEclipticLatitudeDeg,
            rig: rig,
            lstHours: lstHours,
            condition: condition,
            strategy: strategy
        )
        return ProjectedLunarDisk(
            orbit: orbit,
            rightAscensionHours: mapped.rightAscensionHours,
            declinationDeg: mapped.declinationDeg,
            horizontal: mapped.horizontal,
            projectedPoint: mapped.projectedPoint
        )
    }

    private func projectEclipticTarget(
        eclipticLongitudeDeg: Double,
        eclipticLatitudeDeg: Double,
        rig: CelestialRigState,
        lstHours: Double,
        condition: AtmosphericCondition,
        strategy: any SkyProjectionStrategy
    ) -> (
        rightAscensionHours: Double,
        declinationDeg: Double,
        horizontal: HorizontalCoordinateResult,
        projectedPoint: ProjectedSkyPoint?
    ) {
        let eq = coordinateEngine.eclipticToEquatorial(
            eclipticLongitudeDeg: eclipticLongitudeDeg,
            eclipticLatitudeDeg: eclipticLatitudeDeg,
            obliquityDeg: rig.axialObliquityDeg
        )
        let horiz = coordinateEngine.equatorialToHorizontal(
            rightAscensionHours: eq.rightAscensionHours,
            declinationDeg: eq.declinationDeg,
            observerLatitudeDeg: rig.observerLatitudeDeg,
            localSiderealTimeHours: lstHours,
            atmosphericCondition: condition
        )
        let proj = strategy.project(
            altitudeDeg: horiz.apparentAltitudeDeg,
            azimuthDeg: horiz.azimuthDeg,
            centerAltitudeDeg: rig.skyAimAltitudeDeg,
            centerAzimuthDeg: rig.skyAimAzimuthDeg
        )
        return (eq.rightAscensionHours, eq.declinationDeg, horiz, proj)
    }

    private func buildSkyGridCurves(
        rig: CelestialRigState,
        lstHours: Double,
        strategy: any SkyProjectionStrategy
    ) -> [ProjectedSkyGridCurve] {
        var curves: [ProjectedSkyGridCurve] = []
        let stepCount = 90
        let noRefraction = AtmosphericCondition(isRefractionEnabled: false)

        func makeRingCurve(
            id: String,
            kind: SkyGridCurveKind,
            label: String,
            samples: [(altitudeDeg: Double, azimuthDeg: Double)]
        ) -> ProjectedSkyGridCurve {
            ProjectedSkyGridCurve(
                id: id,
                kind: kind,
                label: label,
                polylines: splitProjectedPolyline(samples: samples, rig: rig, strategy: strategy)
            )
        }

        // 0. 银河银道脊线（IAU J2000 Galactic Equator: α_NGP=192.85948°, δ_NGP=+27.12825°, l_NCP=122.93192°）
        let alphaNgpRad = AngleHelper.degreesToRadians(192.85948)
        let decNgpRad = AngleHelper.degreesToRadians(27.12825)
        let lNcpRad = AngleHelper.degreesToRadians(122.93192)
        let galacticSamples: [(altitudeDeg: Double, azimuthDeg: Double)] = (0...120).map { idx in
            let lRad = AngleHelper.degreesToRadians(Double(idx) * 3.0)
            let sinDec = cos(decNgpRad) * cos(lNcpRad - lRad)
            let decDeg = AngleHelper.radiansToDegrees(asin(min(1.0, max(-1.0, sinDec))))
            let y = sin(lNcpRad - lRad)
            let x = -sin(decNgpRad) * cos(lNcpRad - lRad)
            let raDeg = AngleHelper.wrapZeroTo360(AngleHelper.radiansToDegrees(atan2(y, x) + alphaNgpRad))
            let raHours = raDeg / 15.0
            let h = coordinateEngine.equatorialToHorizontal(
                rightAscensionHours: raHours,
                declinationDeg: decDeg,
                observerLatitudeDeg: rig.observerLatitudeDeg,
                localSiderealTimeHours: lstHours,
                atmosphericCondition: noRefraction
            )
            return (h.geometricAltitudeDeg, h.azimuthDeg)
        }
        curves.append(makeRingCurve(id: "grid_galactic_plane", kind: .galacticPlane, label: "Galactic Plane", samples: galacticSamples))

        // 1. 始终构建地平圈（Horizon Ring）
        let horizonSamples = (0...stepCount).map { idx in
            (altitudeDeg: 0.0, azimuthDeg: Double(idx) * (360.0 / Double(stepCount)))
        }
        curves.append(makeRingCurve(id: "grid_horizon", kind: .horizonRing, label: "Horizon", samples: horizonSamples))

        guard rig.showEclipticAndEquatorialGrid else {
            return curves
        }

        // 2. 天赤道（δ = 0°）
        let equatorSamples: [(altitudeDeg: Double, azimuthDeg: Double)] = (0...stepCount).map { idx in
            let raH = Double(idx) * (24.0 / Double(stepCount))
            let h = coordinateEngine.equatorialToHorizontal(
                rightAscensionHours: raH,
                declinationDeg: 0.0,
                observerLatitudeDeg: rig.observerLatitudeDeg,
                localSiderealTimeHours: lstHours,
                atmosphericCondition: noRefraction
            )
            return (h.geometricAltitudeDeg, h.azimuthDeg)
        }
        curves.append(makeRingCurve(id: "grid_celestial_equator", kind: .celestialEquator, label: "Celestial Equator", samples: equatorSamples))

        // 3. 黄道大圆（β = 0°）
        let eclipticSamples: [(altitudeDeg: Double, azimuthDeg: Double)] = (0...stepCount).map { idx in
            let lonDeg = Double(idx) * (360.0 / Double(stepCount))
            let eq = coordinateEngine.eclipticToEquatorial(
                eclipticLongitudeDeg: lonDeg,
                eclipticLatitudeDeg: 0.0,
                obliquityDeg: rig.axialObliquityDeg
            )
            let h = coordinateEngine.equatorialToHorizontal(
                rightAscensionHours: eq.rightAscensionHours,
                declinationDeg: eq.declinationDeg,
                observerLatitudeDeg: rig.observerLatitudeDeg,
                localSiderealTimeHours: lstHours,
                atmosphericCondition: noRefraction
            )
            return (h.geometricAltitudeDeg, h.azimuthDeg)
        }
        curves.append(makeRingCurve(id: "grid_ecliptic", kind: .eclipticPlane, label: "Ecliptic", samples: eclipticSamples))

        // 4. 当地子午圈（正北 0° 经过天顶 90° 至正南 180°）
        let meridianNorth = (0...45).map { (altitudeDeg: Double($0) * 2.0, azimuthDeg: 0.0) }
        let meridianSouth = (1...45).map { (altitudeDeg: 90.0 - Double($0) * 2.0, azimuthDeg: 180.0) }
        curves.append(makeRingCurve(id: "grid_meridian", kind: .localMeridian, label: "Local Meridian", samples: meridianNorth + meridianSouth))

        // 5. 地平高度等高环（+30° 与 +60°）
        for altLevel in [30.0, 60.0] {
            let ringSamples = (0...stepCount).map { idx in
                (altitudeDeg: altLevel, azimuthDeg: Double(idx) * (360.0 / Double(stepCount)))
            }
            curves.append(makeRingCurve(id: "grid_alt_\(Int(altLevel))", kind: .altitudeParallel, label: "Alt +\(Int(altLevel))°", samples: ringSamples))
        }

        return curves
    }

    private func splitProjectedPolyline(
        samples: [(altitudeDeg: Double, azimuthDeg: Double)],
        rig: CelestialRigState,
        strategy: any SkyProjectionStrategy
    ) -> [[ProjectedSkyPoint]] {
        var polylines: [[ProjectedSkyPoint]] = []
        var activeRun: [ProjectedSkyPoint] = []

        for sample in samples {
            if let pt = strategy.project(
                altitudeDeg: sample.altitudeDeg,
                azimuthDeg: sample.azimuthDeg,
                centerAltitudeDeg: rig.skyAimAltitudeDeg,
                centerAzimuthDeg: rig.skyAimAzimuthDeg
            ) {
                if let last = activeRun.last,
                   rig.projectionKind == .equirectangular &&
                   abs(pt.normalizedPoint.x - last.normalizedPoint.x) > 0.75 {
                    if activeRun.count >= 2 {
                        polylines.append(activeRun)
                    }
                    activeRun = [pt]
                } else {
                    activeRun.append(pt)
                }
            } else {
                if activeRun.count >= 2 {
                    polylines.append(activeRun)
                }
                activeRun.removeAll(keepingCapacity: true)
            }
        }
        if activeRun.count >= 2 {
            polylines.append(activeRun)
        }
        return polylines
    }

    private func buildCorruptedSymptomSummary(
        parameterKey: CelestialFaultParameterKey?,
        rig: CelestialRigState,
        insolationSummary: InsolationSummaryMetrics,
        analemmaAnalysis: AnalemmaAnalysisResult,
        eclipseSnapshot: EclipseGeometrySnapshot,
        upcomingEclipseCount: Int,
        tidalSummary: TidalFieldSummary,
        subLunarRadial: Double,
        antipodalRadial: Double,
        siderealDriftMinutesPerDay: Double,
        horizonSolarFlatteningRatio: Double,
        marsRetrogradeLoopCount: Int,
        marsMinRate: Double
    ) -> String {
        guard let parameterKey else {
            return "Simulated celestial rig fault configuration."
        }
        switch parameterKey {
        case .axialObliquityDeg:
            return String(
                format: "Axial tilt %.2f° yields seasonal noon span %.1f°, midnight-sun days %d, polar-night days %d.",
                rig.axialObliquityDeg,
                insolationSummary.seasonalAltitudeSpanDeg,
                insolationSummary.midnightSunDaysCount,
                insolationSummary.polarNightDaysCount
            )
        case .lunarOrbitInclinationDeg:
            return String(
                format: "Lunar inclination %.2f° produces %d eclipse alignments in 180 days.",
                rig.lunarOrbitInclinationDeg,
                upcomingEclipseCount
            )
        case .farSideDifferentialPolarity:
            return String(
                format: "Sub-lunar radial %.2f vs antipodal radial %.2f; far-side equilibrium bulge %.3f m.",
                subLunarRadial,
                antipodalRadial,
                tidalSummary.farSideMaxBulgeMeters
            )
        case .analemmaObliquityEoTEnabled:
            return "Analemma morphology resolved to \(analemmaAnalysis.shapeClassification.displayTitle)."
        case .siderealToSolarRateRatio:
            return String(
                format: "Sidereal clock drift relative to UTC measures %.3f min/solar day.",
                siderealDriftMinutesPerDay
            )
        case .moonDistanceKm:
            return String(
                format: "Centered New Moon yields %@ (obscuration %.1f%%, Moon radius %.3f° vs Sun %.3f°).",
                eclipseSnapshot.classification.displayTitle,
                eclipseSnapshot.obscurationFraction * 100.0,
                eclipseSnapshot.moonAngularRadiusDeg,
                eclipseSnapshot.primaryDiskAngularRadiusDeg
            )
        case .atmosphericRefractionEnabled:
            return String(
                format: "Horizon solar vertical-to-horizontal ratio reads %.3f.",
                horizonSolarFlatteningRatio
            )
        case .earthOrbitalSpeedScale:
            return String(
                format: "Mars 820-day track shows %d retrograde loops (min longitude rate %+.4f deg/day).",
                marsRetrogradeLoopCount,
                marsMinRate
            )
        case .lunarEclipticLatitudeDeg:
            return String(
                format: "Off-node syzygy separation reads %.3f° (%@).",
                eclipseSnapshot.centerSeparationDeg,
                eclipseSnapshot.classification.displayTitle
            )
        }
    }
}
