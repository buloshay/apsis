import Foundation

/// 【职责说明】：描述星历参考星座图中单颗成员星的归一化二维坐标（范围 `0.0 ~ 1.0`）与黑体渲染色调信息。
/// 【设计模式】：只读投影视图数据传输对象（Projection Point DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，把球面赤经赤纬余弦投影计算隔离在核心层。
public struct AlmanacConstellationStarPoint: Sendable, Hashable, Identifiable {
    /// 恒星唯一标识。
    public let id: String
    /// 标准化水平投影坐标（0.0 ~ 1.0，方向遵循仰视星图赤经向左递增习惯）。
    public let normalizedX: Double
    /// 标准化垂直投影坐标（0.0 ~ 1.0，北天在上）。
    public let normalizedY: Double
    /// 视星等，供绘制圆点半径。
    public let apparentMagnitude: Double
    /// 黑体色温十六进制 sRGB 颜色串。
    public let blackbodyHexString: String

    /// 【业务意图】：构造星历图投影后的单个成员星绘图点。
    /// 【边界条件】：归一化坐标范围 `[0.0, 1.0]`。
    /// 【副作用说明】：无。
    public init(
        id: String,
        normalizedX: Double,
        normalizedY: Double,
        apparentMagnitude: Double,
        blackbodyHexString: String
    ) {
        self.id = id
        self.normalizedX = normalizedX
        self.normalizedY = normalizedY
        self.apparentMagnitude = apparentMagnitude
        self.blackbodyHexString = blackbodyHexString
    }
}

/// 【职责说明】：描述星历参考星座骨架线段在归一化画布坐标系中的起止节点编号。
/// 【设计模式】：只读连线索引值对象（Segment Index DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AlmanacConstellationEdge: Sendable, Hashable {
    /// 起点恒星编号。
    public let fromStarID: String
    /// 终点恒星编号。
    public let toStarID: String

    /// 【业务意图】：构造星历星座连线拓扑描述。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(fromStarID: String, toStarID: String) {
        self.fromStarID = fromStarID
        self.toStarID = toStarID
    }
}

/// 【职责说明】：封装单个 IAU 星座在 Almanac 参考图册中的完整预计算投影模型与主键主星摘要。
/// 【设计模式】：聚合只读值对象（Constellation Projection Aggregate）。
/// 【设计原则】：遵循迪米特法则(LoD)，视图层仅需按比例映射到当前画布尺寸即可绘制。
public struct AlmanacConstellationProjection: Sendable, Hashable, Identifiable {
    /// IAU 三字母星座缩写。
    public let id: String
    /// 英文星座名称。
    public let name: String
    /// 拉丁属格名称。
    public let genitiveName: String
    /// 季节观测说明。
    public let visibilitySeasonNote: String
    /// 主星专有英文名。
    public let anchorStarName: String?
    /// 主星视星等。
    public let anchorStarMagnitude: Double?
    /// 归一化投影后成员星点列表。
    public let starPoints: [AlmanacConstellationStarPoint]
    /// 成员星之间的骨架连接线。
    public let edges: [AlmanacConstellationEdge]
    /// 未归一化坐标水平跨度比（用于等比居留缩放）。
    public let coordinateAspectSpanX: Double
    /// 未归一化坐标垂直跨度比。
    public let coordinateAspectSpanY: Double

    /// 【业务意图】：构造供观测参考图册直接渲染的星座预投影快照。
    /// 【边界条件】：跨 `0h/24h` 赤经边界的星座已于核心层完成展开和 $\cos(\delta)$ 投影矫正。
    /// 【副作用说明】：无。
    public init(
        id: String,
        name: String,
        genitiveName: String,
        visibilitySeasonNote: String,
        anchorStarName: String?,
        anchorStarMagnitude: Double?,
        starPoints: [AlmanacConstellationStarPoint],
        edges: [AlmanacConstellationEdge],
        coordinateAspectSpanX: Double,
        coordinateAspectSpanY: Double
    ) {
        self.id = id
        self.name = name
        self.genitiveName = genitiveName
        self.visibilitySeasonNote = visibilitySeasonNote
        self.anchorStarName = anchorStarName
        self.anchorStarMagnitude = anchorStarMagnitude
        self.starPoints = starPoints
        self.edges = edges
        self.coordinateAspectSpanX = coordinateAspectSpanX
        self.coordinateAspectSpanY = coordinateAspectSpanY
    }
}

/// 【职责说明】：承载光学玻璃色散图鉴条目的纯值视图对象，隔离视图对 `OpticalGlassKind` 与 Sellmeier 注册表的直连。
/// 【设计模式】：只读领域视图投影（Glass Almanac DTO）。
/// 【设计原则】：遵循依赖倒置原则(DIP)。
public struct AlmanacGlassDescriptor: Sendable, Hashable, Identifiable {
    /// 玻璃材料唯一键。
    public let id: String
    /// 显示名与工程分类。
    public let displayName: String
    /// $n_d$ 参考折射率（$587.6\,\mathrm{nm}$）。
    public let referenceIndexNd: Double
    /// 阿贝数 $V_d$。
    public let abbeNumberVd: Double
    /// 密度（$\mathrm{g/cm^3}$）。
    public let densityGramsPerCm3: Double
    /// 光学特性简述。
    public let glassSummary: String

    /// 【业务意图】：构造光学材料参考条目。
    /// 【边界条件】：数值直接来自光学材料领域枚举。
    /// 【副作用说明】：无。
    public init(
        id: String,
        displayName: String,
        referenceIndexNd: Double,
        abbeNumberVd: Double,
        densityGramsPerCm3: Double,
        glassSummary: String
    ) {
        self.id = id
        self.displayName = displayName
        self.referenceIndexNd = referenceIndexNd
        self.abbeNumberVd = abbeNumberVd
        self.densityGramsPerCm3 = densityGramsPerCm3
        self.glassSummary = glassSummary
    }
}

/// 【职责说明】：统一封装观测台图册的参考天体常数值、光学玻璃目录、行星模型以及 21 座投影完毕的星座星图。
/// 【设计模式】：外观聚合响应快照（Almanac Reference Snapshot DTO）。
/// 【设计原则】：遵循迪米特法则(LoD)与单一职责原则(SRP)。
public struct AlmanacReferenceSnapshot: Sendable, Hashable {
    /// IAU/CODATA 基础物理常数列表（名称、数值、单位、语气等级）。
    public let gravitationalConstant: Double
    /// 真空光速（$\mathrm{m/s}$）。
    public let speedOfLightMetersPerSec: Double
    /// 天文单位（$\mathrm{m}$）。
    public let astronomicalUnitMeters: Double
    /// 标准重力加速度（$\mathrm{m/s^2}$）。
    public let standardGravityMetersPerSec2: Double
    /// 太阳常数（$\mathrm{W/m^2}$）。
    public let solarConstantWattsPerSqM: Double
    /// J2000 基准儒略日。
    public let j2000JulianDate: Double
    /// 日地月火木标准引力参数 GM。
    public let solarMu: Double
    /// 地球标准引力参数 GM。
    public let earthMu: Double
    /// 月球标准引力参数 GM。
    public let moonMu: Double
    /// 火星标准引力参数 GM。
    public let marsMu: Double
    /// 木星标准引力参数 GM。
    public let jupiterMu: Double
    /// 光学玻璃图鉴条目。
    public let glasses: [AlmanacGlassDescriptor]
    /// 太阳系六大参考行星开普勒要素模型。
    public let planets: [PlanetaryOrbitalElementsModel]
    /// 全部预投影完成的多星座参考星图。
    public let constellations: [AlmanacConstellationProjection]

    /// 【业务意图】：封装 Almanac 参考表展示所需的全部领域快照数据。
    /// 【边界条件】：全量字段不可变且可跨线程安全传递。
    /// 【副作用说明】：无。
    public init(
        gravitationalConstant: Double,
        speedOfLightMetersPerSec: Double,
        astronomicalUnitMeters: Double,
        standardGravityMetersPerSec2: Double,
        solarConstantWattsPerSqM: Double,
        j2000JulianDate: Double,
        solarMu: Double,
        earthMu: Double,
        moonMu: Double,
        marsMu: Double,
        jupiterMu: Double,
        glasses: [AlmanacGlassDescriptor],
        planets: [PlanetaryOrbitalElementsModel],
        constellations: [AlmanacConstellationProjection]
    ) {
        self.gravitationalConstant = gravitationalConstant
        self.speedOfLightMetersPerSec = speedOfLightMetersPerSec
        self.astronomicalUnitMeters = astronomicalUnitMeters
        self.standardGravityMetersPerSec2 = standardGravityMetersPerSec2
        self.solarConstantWattsPerSqM = solarConstantWattsPerSqM
        self.j2000JulianDate = j2000JulianDate
        self.solarMu = solarMu
        self.earthMu = earthMu
        self.moonMu = moonMu
        self.marsMu = marsMu
        self.jupiterMu = jupiterMu
        self.glasses = glasses
        self.planets = planets
        self.constellations = constellations
    }
}

/// 【职责说明】：统一封装观测台全局偏好设置、外观主题事件发布、SHA-256 JSON 全量档案导出及学习进度安全重置的高阶外观门面。
/// 【设计模式】：外观模式（Facade Pattern）+ 依赖倒置（DIP）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与迪米特法则(LoD)，使 `ObservatoryAtlasViewModel` 与启动协调器无需直接接触底层持久化仓库实例。
public actor ObservatorySettingsFacade {
    private let repository: any ObservatoryRepositoryProtocol
    private let eventBus: DomainEventBus

    /// 【业务意图】：注入抽象仓库协议与领域事件总线，构建观测台设置与档案管理门面。
    /// 【边界条件】：全部依赖项均为不可变抽象协议或 `Sendable` 执行器。
    /// 【副作用说明】：仅保存依赖引用，不触发磁盘读取。
    public init(
        repository: any ObservatoryRepositoryProtocol,
        eventBus: DomainEventBus
    ) {
        self.repository = repository
        self.eventBus = eventBus
    }

    /// 【业务意图】：安全加载已持久化的天文台全局设置，缺省时返回标准默认设置。
    /// 【边界条件】：仓库读取失败（如签名损坏）按原错误向上抛出，不使用静默 `try?`。
    /// 【副作用说明】：执行一次只读存储查询。
    public func loadSettingsOrDefault() async throws -> ObservatorySettings {
        try await repository.loadSettings() ?? ObservatorySettings()
    }

    /// 【业务意图】：读取原始持久化设置供协调器判断首次冷启动是否已有历史配置。
    /// 【边界条件】：首次未写盘时返回 `nil`；异常严格向上传播。
    /// 【副作用说明】：只读仓库访问。
    public func loadPersistedSettingsIfPresent() async throws -> ObservatorySettings? {
        try await repository.loadSettings()
    }

    /// 【业务意图】：原子保存更新后的观测台全局设置；若主题外观发生变动则广播 `.themeChanged` 领域事件。
    /// 【边界条件】：写盘失败时原样抛出错误且不发布虚构成功事件。
    /// 【副作用说明】：覆写设置切面并可能向 `DomainEventBus` 发布外观变更事件。
    public func saveSettings(_ updated: ObservatorySettings, previousThemePreference: ThemeAppearancePreference? = nil) async throws {
        try await repository.saveSettings(updated)
        if previousThemePreference != updated.themePreference {
            await eventBus.publish(
                .themeChanged(
                    preferenceRaw: updated.themePreference.rawValue,
                    resolvedIsDark: updated.themePreference == .dark
                ),
                source: "ObservatorySettingsFacade"
            )
        }
    }

    /// 【业务意图】：导出带 SHA-256 完整性校验证书的完整观测台归档 JSON 字节负载。
    /// 【边界条件】：序列化或签名失败时严格向上抛错。
    /// 【副作用说明】：只读组装归档数据。
    public func exportFullArchiveData() async throws -> Data {
        try await repository.exportFullArchiveData()
    }

    /// 【业务意图】：清空全部课程进度、复习卡片与校准历史样本，并立即恢复当前保留的外观及感官设置快照。
    /// 【边界条件】：先完成全库擦除再写回保留设置，保证主题与声音开关稳定连续。
    /// 【副作用说明】：清空历史学习记录并保留核心用户偏好配置。
    public func resetProgressPreservingSettings(_ preservedSettings: ObservatorySettings) async throws {
        try await repository.resetAllPersistedData()
        try await repository.saveSettings(preservedSettings)
    }

    /// 【业务意图】：读取并组装观测参考图册所需的常数表、光学玻璃清单、行星根数以及跨 0h/24h 投影完毕的星座星图。
    /// 【边界条件】：只读访问嵌入式星表与常数字典；投影数学与黑体色值完全在核心层完成。
    /// 【副作用说明】：纯只读计算，无任何持久化修改。
    public nonisolated func loadAlmanacReferenceSnapshot() -> AlmanacReferenceSnapshot {
        let glasses = OpticalGlassKind.allCases.map { glass in
            AlmanacGlassDescriptor(
                id: glass.rawValue,
                displayName: glass.displayName,
                referenceIndexNd: glass.referenceIndexNd,
                abbeNumberVd: glass.abbeNumberVd,
                densityGramsPerCm3: glass.densityGramsPerCm3,
                glassSummary: glass.abbeNumberVd > 55.0 ? "Low-dispersion crown glass" : "High-dispersion flint glass"
            )
        }

        let starsByID = ExpandedStarAndPlanetaryCatalog.starByID
        let projections: [AlmanacConstellationProjection] = ExpandedStarAndPlanetaryCatalog.allConstellations.map { figure in
            let primaryStar = starsByID[figure.primaryStarID]
            let uniqueStarIDs = Array(Set(figure.segments.flatMap { [$0.fromStarID, $0.toStarID] }))
            let memberStars = uniqueStarIDs.compactMap { starsByID[$0] }
            let projected = projectConstellationStars(memberStars: memberStars)
            let edges = figure.segments.map { AlmanacConstellationEdge(fromStarID: $0.fromStarID, toStarID: $0.toStarID) }
            return AlmanacConstellationProjection(
                id: figure.id,
                name: figure.name,
                genitiveName: figure.genitiveName,
                visibilitySeasonNote: figure.visibilitySeasonNote,
                anchorStarName: primaryStar?.properName,
                anchorStarMagnitude: primaryStar?.apparentMagnitude,
                starPoints: projected.points,
                edges: edges,
                coordinateAspectSpanX: projected.spanX,
                coordinateAspectSpanY: projected.spanY
            )
        }

        return AlmanacReferenceSnapshot(
            gravitationalConstant: AstronomicalConstants.gravitationalConstant,
            speedOfLightMetersPerSec: AstronomicalConstants.speedOfLightMetersPerSec,
            astronomicalUnitMeters: AstronomicalConstants.astronomicalUnitMeters,
            standardGravityMetersPerSec2: AstronomicalConstants.standardGravityMetersPerSec2,
            solarConstantWattsPerSqM: AstronomicalConstants.solarConstantWattsPerSqM,
            j2000JulianDate: AstronomicalConstants.j2000JulianDate,
            solarMu: AstronomicalConstants.solarGravitationalParameterMu,
            earthMu: AstronomicalConstants.earthGravitationalParameterMu,
            moonMu: AstronomicalConstants.moonGravitationalParameterMu,
            marsMu: AstronomicalConstants.marsGravitationalParameterMu,
            jupiterMu: AstronomicalConstants.jupiterGravitationalParameterMu,
            glasses: glasses,
            planets: ExpandedStarAndPlanetaryCatalog.planetaryModels,
            constellations: projections
        )
    }

    /// 【业务意图】：将恒星约翰逊 $B - V$ 色指数直接映射为十六进制黑体 sRGB 色彩字串。
    /// 【边界条件】：极端蓝巨星或红矮星由黑体谱映射器自动边界钳制。
    /// 【副作用说明】：纯函数。
    public nonisolated func starBlackbodyHex(bvColorIndex: Double) -> String {
        BlackbodyColorMapper.mapColorIndexBV(bvColorIndex).hexString
    }

    private nonisolated func projectConstellationStars(
        memberStars: [StarCatalogEntry]
    ) -> (points: [AlmanacConstellationStarPoint], spanX: Double, spanY: Double) {
        guard !memberStars.isEmpty else {
            return ([], 1.0, 1.0)
        }
        let raHours = memberStars.map(\.rightAscensionHours)
        let spansZeroHour = (raHours.max() ?? 0.0) - (raHours.min() ?? 0.0) > 12.0
        let avgDecRad = (memberStars.map(\.declinationDeg).reduce(0.0, +) / Double(memberStars.count)) * .pi / 180.0
        let cosDec = max(0.25, cos(avgDecRad))

        let rawCoords: [(star: StarCatalogEntry, x: Double, y: Double)] = memberStars.map { star in
            let adjustedRA = (spansZeroHour && star.rightAscensionHours < 12.0)
                ? star.rightAscensionHours + 24.0
                : star.rightAscensionHours
            let x = -adjustedRA * 15.0 * cosDec
            let y = star.declinationDeg
            return (star, x, y)
        }

        let xs = rawCoords.map(\.x)
        let ys = rawCoords.map(\.y)
        let minX = xs.min() ?? 0.0
        let maxX = xs.max() ?? 1.0
        let minY = ys.min() ?? 0.0
        let maxY = ys.max() ?? 1.0
        let spanX = max(1.0, maxX - minX)
        let spanY = max(1.0, maxY - minY)

        let points = rawCoords.map { entry in
            let nx = (entry.x - minX) / spanX
            let ny = 1.0 - (entry.y - minY) / spanY
            let hex = BlackbodyColorMapper.mapColorIndexBV(entry.star.colorIndexBV).hexString
            return AlmanacConstellationStarPoint(
                id: entry.star.id,
                normalizedX: nx,
                normalizedY: ny,
                apparentMagnitude: entry.star.apparentMagnitude,
                blackbodyHexString: hex
            )
        }
        return (points, spanX, spanY)
    }
}
