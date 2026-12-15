import Foundation
import SwiftUI

/// 【职责说明】：标识天球与天文几何实验室的四大交互工作区子模式，统摄星图穹顶、四季日行迹、日月食潮汐及行星逆行排障。
/// 【设计模式】：强类型模式枚举（Mode Strategy Key）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文界面规范。
public enum CelestialLabMode: String, CaseIterable, Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 实时全天球星图穹顶（148 颗亮星、21 座星座、13 个梅西耶目标、五大行星、日月与游标时间轴）。
    case skyDome
    /// 四季地球昼夜晨昏线球体、365 天日照昼长曲线与实时可拆解 8 字日行迹（Analemma）。
    case seasonsAnalemma
    /// $5.145^\circ$ 黄白交角与日月食本影/伪本影/半影圆锥剖面及 $360^\circ$ 双峰微分引潮力环。
    case eclipseTides
    /// 日心双轨同步传播地心视逆行 S 形环投影与 10 套天球物理故障验尸台。
    case retrogradeMotion

    /// 遵循 `Identifiable` 协议的稳定键。
    public var id: String { rawValue }

    /// 面向窄屏与分段开关的纯英文简洁标签。
    public var shortTitle: String {
        switch self {
        case .skyDome: return "Sky"
        case .seasonsAnalemma: return "Seasons"
        case .eclipseTides: return "Eclipses"
        case .retrogradeMotion: return "Retro"
        }
    }

    /// 面向 iPad 检视面板标题栏的纯英文全称。
    public var fullTitle: String {
        switch self {
        case .skyDome: return "Celestial Sky Dome"
        case .seasonsAnalemma: return "Seasons & Analemma"
        case .eclipseTides: return "Eclipses & Tidal Field"
        case .retrogradeMotion: return "Retrograde & Fault Lab"
        }
    }

    /// 面向英语学习者的简明副标题说明。
    public var summarySubtitle: String {
        switch self {
        case .skyDome: return "148 stars · 21 constellations · Messier"
        case .seasonsAnalemma: return "Sunlight terminator · 365d · Analemma"
        case .eclipseTides: return "5.145° nodes · Umbra cones · Tidal ring"
        case .retrogradeMotion: return "Heliocentric S-loops · 10 fault autopsies"
        }
    }

    /// 匹配的 SF Symbols 矢量图标。
    public var systemImage: String {
        switch self {
        case .skyDome: return "sparkles"
        case .seasonsAnalemma: return "globe.americas.fill"
        case .eclipseTides: return "moonphase.waxing.crescent"
        case .retrogradeMotion: return "arrow.triangle.2.circlepath.circle"
        }
    }

    /// 映射到设计系统画布背景制图风格。
    public var canvasStyle: ObservatoryCanvasStyle {
        switch self {
        case .skyDome: return .celestialNight
        case .seasonsAnalemma: return .orbitalPolar
        case .eclipseTides: return .orbitalPolar
        case .retrogradeMotion: return .orbitalPolar
        }
    }

    /// 对应的 UI 自动化测试无障碍标识符。
    public var accessibilityIdentifier: String {
        "apsis.celestial.mode.\(rawValue)"
    }

    /// 转换为 `PrecisionSegmentedControl` 所需的泛型选项数组。
    ///
    /// - 【业务意图】：保持根视图顶部模式分段控件与强类型枚举单点同步。
    /// - 【边界条件】：始终返回全部四个子模式选项。
    /// - 【副作用说明】：纯构造转换。
    public static var segmentedOptions: [PrecisionSegmentedOption<CelestialLabMode>] {
        allCases.map { mode in
            PrecisionSegmentedOption(
                value: mode,
                title: mode.shortTitle,
                systemImage: mode.systemImage,
                accessibilityIdentifier: mode.accessibilityIdentifier
            )
        }
    }
}

/// 【职责说明】：划分四季与日行迹实验室内部的三大聚焦视图透镜，防止移动端与桌面端单页过度拥挤。
/// 【设计模式】：子视图透镜枚举（Sub-Lens Strategy Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum CelestialSeasonsLens: String, CaseIterable, Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 三维晨昏线地球仪与全年 365 天太阳高度/昼长/辐射曲线。
    case terminatorAndCurves
    /// 实时 8 字日行迹（Analemma）绘测器与均时差双谐波拆解。
    case analemmaPlotter
    /// 24 小时日弧、曙暮光带与节气日出方位角/米兰科维奇对比。
    case twilightAndAlmanac

    /// 遵循 `Identifiable` 唯一标识。
    public var id: String { rawValue }

    /// 英文短标题。
    public var shortTitle: String {
        switch self {
        case .terminatorAndCurves: return "Globe & Curves"
        case .analemmaPlotter: return "Analemma"
        case .twilightAndAlmanac: return "Twilight & Arc"
        }
    }

    /// 转换为 `PrecisionSegmentedControl` 所需的泛型选项数组。
    ///
    /// - 【业务意图】：保持四季与日行迹子模式顶部分段控件与强类型透镜枚举单点同步。
    /// - 【边界条件】：始终返回全部三大观测透镜选项。
    /// - 【副作用说明】：纯构造转换。
    public static var segmentedOptions: [PrecisionSegmentedOption<CelestialSeasonsLens>] {
        allCases.map { lens in
            PrecisionSegmentedOption(
                value: lens,
                title: lens.shortTitle,
                accessibilityIdentifier: "apsis.celestial.seasons.lens.\(lens.rawValue)"
            )
        }
    }
}

/// 【职责说明】：划分日月食与潮汐实验室内部三大观察透镜（影锥交点剖面、360°潮汐矢环、月相与潮汐锁定力矩）。
/// 【设计模式】：子视图透镜枚举（Sub-Lens Strategy Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum EclipseTidesLens: String, CaseIterable, Sendable, Codable, Equatable, Hashable, Identifiable {
    /// $5.145^\circ$ 黄白交角三维环与本影/伪本影/半影圆锥光线剖面。
    case shadowConesAndNodes
    /// 360° 地球双峰微分引潮力矢环与大小潮实时叠加。
    case tidalVectorRing
    /// 月相照明视角几何（非地影成因）与 $1:1$ 潮汐锁定制动扭矩。
    case lunarPhaseAndLocking

    /// 遵循 `Identifiable` 唯一标识。
    public var id: String { rawValue }

    /// 英文短标题。
    public var shortTitle: String {
        switch self {
        case .shadowConesAndNodes: return "Shadow Cones"
        case .tidalVectorRing: return "Tidal Field"
        case .lunarPhaseAndLocking: return "Phases & Lock"
        }
    }

    /// 转换为 `PrecisionSegmentedControl` 所需的泛型选项数组。
    ///
    /// - 【业务意图】：保持日月食与潮汐物理子模式分段控件与强类型透镜枚举单点同步。
    /// - 【边界条件】：始终返回全部三大观测透镜选项。
    /// - 【副作用说明】：纯构造转换。
    public static var segmentedOptions: [PrecisionSegmentedOption<EclipseTidesLens>] {
        allCases.map { lens in
            PrecisionSegmentedOption(
                value: lens,
                title: lens.shortTitle,
                accessibilityIdentifier: "apsis.celestial.eclipse.lens.\(lens.rawValue)"
            )
        }
    }
}

/// 【职责说明】：划分行星视逆行与故障验尸实验室内部两大视角（日心超车视逆行 S 环、10 类天球物理故障验尸台）。
/// 【设计模式】：子视图透镜枚举（Sub-Lens Strategy Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum RetrogradeLabLens: String, CaseIterable, Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 日心双轨超车与地心黄道带逆行 S 形环投影视图。
    case heliocentricSloop
    /// 全 10 套 `CelestialFaultPresets` 天球异常注入、反常遥测比对与参数修复控制台。
    case faultAutopsy

    /// 遵循 `Identifiable` 唯一标识。
    public var id: String { rawValue }

    /// 英文短标题。
    public var shortTitle: String {
        switch self {
        case .heliocentricSloop: return "Retrograde Loops"
        case .faultAutopsy: return "Fault Autopsy"
        }
    }

    /// 转换为 `PrecisionSegmentedControl` 所需的泛型选项数组。
    ///
    /// - 【业务意图】：保持行星逆行与故障验尸子模式分段控件与强类型透镜枚举单点同步。
    /// - 【边界条件】：始终返回全部两大实验透镜选项。
    /// - 【副作用说明】：纯构造转换。
    public static var segmentedOptions: [PrecisionSegmentedOption<RetrogradeLabLens>] {
        allCases.map { lens in
            PrecisionSegmentedOption(
                value: lens,
                title: lens.shortTitle,
                accessibilityIdentifier: "apsis.celestial.retrograde.lens.\(lens.rawValue)"
            )
        }
    }
}

/// 【职责说明】：定义 Sky Guide 风格底部游标时间步进档位，支持从 15 分钟周日运动到 23h 56m 04s 恒星日及朔望月快速步进。
/// 【设计模式】：预设值枚举（Time Step Strategy Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum SkyTimeStepPreset: String, CaseIterable, Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 15 分钟微步（展示周日东升西落细节）。
    case fifteenMinutes
    /// 1 小时标准夜空步进（每小时星座西移 $15^\circ$）。
    case oneHour
    /// 1 个平太阳日（$24\mathrm{h}\ 00\mathrm{m}\ 00\mathrm{s}$）：恒星每夜提前 $3\mathrm{m}\ 56\mathrm{s}$ 升起（对应 `SKY-01`）。
    case oneSolarDay
    /// 1 个恒星日（$23\mathrm{h}\ 56\mathrm{m}\ 04.09\mathrm{s}$）：背景星座精准锁定同一方位，只有太阳/行星微移。
    case oneSiderealDay
    /// 7 天周历步进（观察行星移动与月相弦望流转）。
    case sevenDays
    /// 1 个朔望月（$29.5306\ \mathrm{d}$）：验证月相复原与太阳黄经移动。
    case oneSynodicMonth
    /// 1 个天文季度（$91.31\ \mathrm{d}$）：展示冬夏星空更迭与节气变换。
    case oneSeason

    /// 遵循 `Identifiable` 唯一键。
    public var id: String { rawValue }

    /// 对应儒略日天数增量。
    public var deltaDays: Double {
        switch self {
        case .fifteenMinutes: return 15.0 / 1_440.0
        case .oneHour: return 1.0 / 24.0
        case .oneSolarDay: return 1.0
        case .oneSiderealDay: return 86_164.0905 / 86_400.0
        case .sevenDays: return 7.0
        case .oneSynodicMonth: return LunarTidalConstants.synodicMonthDays
        case .oneSeason: return SolarOrbitalConstants.tropicalYearDays * 0.25
        }
    }

    /// 面向 UI 步进胶囊的英文短标签。
    public var shortLabel: String {
        switch self {
        case .fifteenMinutes: return "15m"
        case .oneHour: return "1h"
        case .oneSolarDay: return "24h Solar"
        case .oneSiderealDay: return "23h56m Sid"
        case .sevenDays: return "7d"
        case .oneSynodicMonth: return "29.5d"
        case .oneSeason: return "91d"
        }
    }

    /// 面向 393pt 紧凑单行时间步进条的极简英文缩写标签。
    public var compactChipLabel: String {
        switch self {
        case .fifteenMinutes: return "15m"
        case .oneHour: return "1h"
        case .oneSolarDay: return "1d"
        case .oneSiderealDay: return "Sid"
        case .sevenDays: return "7d"
        case .oneSynodicMonth: return "29d"
        case .oneSeason: return "91d"
        }
    }

    /// 面向检视器和无障碍播报的完整英文说明。
    public var fullLabel: String {
        switch self {
        case .fifteenMinutes: return "15 Minutes"
        case .oneHour: return "1 Hour"
        case .oneSolarDay: return "1 Solar Day (24h 00m)"
        case .oneSiderealDay: return "1 Sidereal Day (23h 56m)"
        case .sevenDays: return "7 Days"
        case .oneSynodicMonth: return "1 Synodic Month (29.53d)"
        case .oneSeason: return "1 Quarter Year (91.3d)"
        }
    }
}

/// 【职责说明】：预设全球经典天文台与地理纬度教学基准站，方便一键体验极昼、南十字星、赤道等昼与高山低气压低折射环境。
/// 【设计模式】：地理观测站点值对象（Preset Location Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ObserverLocationPreset: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 站点唯一键。
    public let id: String
    /// 英文城市或天文台名。
    public let name: String
    /// 简明地理区域及教学特点提示（英文）。
    public let teachingHighlight: String
    /// 地理纬度（度）。
    public let latitudeDeg: Double
    /// 地理经度（东正西负，度）。
    public let longitudeDeg: Double
    /// 海拔高度（米）。
    public let elevationMeters: Double

    /// 【业务意图】：构造全球观测站点预设条目。
    /// 【边界条件】：纬度钳制在 `[-89.9, +89.9]`，海拔非负。
    /// 【副作用说明】：无。
    public init(
        id: String,
        name: String,
        teachingHighlight: String,
        latitudeDeg: Double,
        longitudeDeg: Double,
        elevationMeters: Double
    ) {
        self.id = id
        self.name = name
        self.teachingHighlight = teachingHighlight
        self.latitudeDeg = min(89.9, max(-89.9, latitudeDeg))
        self.longitudeDeg = AngleHelper.wrapMinus180To180(longitudeDeg)
        self.elevationMeters = max(0.0, elevationMeters)
    }

    /// 全内置 8 座南北半球代表性观测台站点。
    public static let allPresets: [ObserverLocationPreset] = [
        ObserverLocationPreset(
            id: "nyc",
            name: "New York Observatory",
            teachingHighlight: "Mid-northern benchmark (40.7°N); Polaris +40.7° above north",
            latitudeDeg: 40.7128,
            longitudeDeg: -74.0060,
            elevationMeters: 25.0
        ),
        ObserverLocationPreset(
            id: "greenwich",
            name: "Royal Observatory Greenwich",
            teachingHighlight: "Prime Meridian 0° longitude (51.5°N); crisp seasonal swing",
            latitudeDeg: 51.4769,
            longitudeDeg: 0.0,
            elevationMeters: 46.0
        ),
        ObserverLocationPreset(
            id: "tromso",
            name: "Tromso Arctic Station",
            teachingHighlight: "Inside Arctic Circle (69.65°N); Midnight Sun & Polar Night",
            latitudeDeg: 69.6492,
            longitudeDeg: 18.9553,
            elevationMeters: 15.0
        ),
        ObserverLocationPreset(
            id: "maunakea",
            name: "Mauna Kea Summit",
            teachingHighlight: "Tropical high-altitude 4,205 m (19.8°N); thin air low refraction",
            latitudeDeg: 19.8207,
            longitudeDeg: -155.4681,
            elevationMeters: 4205.0
        ),
        ObserverLocationPreset(
            id: "quito",
            name: "Quito Equatorial Dome",
            teachingHighlight: "Equatorial 0.2°S; 12.0h daylight year-round, both poles on horizon",
            latitudeDeg: -0.1807,
            longitudeDeg: -78.4678,
            elevationMeters: 2850.0
        ),
        ObserverLocationPreset(
            id: "sydney",
            name: "Sydney Southern Observatory",
            teachingHighlight: "Southern Hemisphere (33.9°S); Crux circumpolar, Jan summer",
            latitudeDeg: -33.8688,
            longitudeDeg: 151.2093,
            elevationMeters: 39.0
        ),
        ObserverLocationPreset(
            id: "atacama",
            name: "Atacama ALMA Plateau",
            teachingHighlight: "23.0°S Tropic of Capricorn at 5,058 m; overhead Dec solstice Sun",
            latitudeDeg: -23.0234,
            longitudeDeg: -67.7538,
            elevationMeters: 5058.0
        ),
        ObserverLocationPreset(
            id: "northpole",
            name: "Geographic North Pole",
            teachingHighlight: "89.9°N; Polaris overhead, 6-month continuous spiral day",
            latitudeDeg: 89.9,
            longitudeDeg: 0.0,
            elevationMeters: 5.0
        )
    ]

    /// 面向紧凑药丸标签的完整可读观测站简名，避免截取首词出现 `"New"` 或 `"Royal"` 误导简称。
    public var shortChipLabel: String {
        switch id {
        case "nyc": return "New York"
        case "greenwich": return "Greenwich"
        case "tromso": return "Tromso"
        case "maunakea": return "Mauna Kea"
        case "quito": return "Quito"
        case "sydney": return "Sydney"
        case "atacama": return "Atacama"
        case "northpole": return "North Pole"
        default: return name
        }
    }
}

/// 【职责说明】：统一封装天球画布点击拾取后待检视的天体目标（恒星、梅西耶深空、太阳系行星、太阳、月球或空白天球坐标）。
/// 【设计模式】：可检视目标和类型（Inspected Target Sum Type）。
/// 【设计原则】：遵循单一职责原则(SRP)与高内聚展示契约。
public enum SkyInspectedTarget: Sendable, Equatable, Hashable, Identifiable {
    /// 亮星目标（来自 148 颗 Hipparcos 星表）。
    case star(ProjectedSkyStar)
    /// 梅西耶深空目标（来自 13 颗经典深空目录）。
    case messier(ProjectedDeepSkyObject)
    /// 太阳系大行星目标（水金火木土）。
    case planet(ProjectedSkyPlanet)
    /// 太阳视圆面与大气扁率读数。
    case sun(ProjectedSolarDisk)
    /// 月球圆面、月相照明比例与交点状态。
    case moon(ProjectedLunarDisk)
    /// 空白天球背景反投影坐标读数。
    case skyCoordinate(rightAscensionHours: Double, declinationDeg: Double, altitudeDeg: Double, azimuthDeg: Double)

    /// 遵循 `Identifiable` 协议的唯一标识。
    public var id: String {
        switch self {
        case .star(let item): return "star_\(item.id)"
        case .messier(let item): return "messier_\(item.id)"
        case .planet(let item): return "planet_\(item.id)"
        case .sun: return "solar_disk"
        case .moon: return "lunar_disk"
        case .skyCoordinate(let ra, let dec, _, _):
            return String(format: "coord_%.2f_%.2f", ra, dec)
        }
    }

    /// 面向浮动检视卡的英文主标题。
    public var title: String {
        switch self {
        case .star(let item): return item.star.properName
        case .messier(let item): return "\(item.entry.id) · \(item.entry.commonName)"
        case .planet(let item): return item.ephemeris.bodyName
        case .sun: return "Sol (The Sun)"
        case .moon(let item): return "Luna (\(item.orbit.phaseName.displayTitle))"
        case .skyCoordinate: return "Celestial Coordinate Probe"
        }
    }

    /// 英文辅助规格说明（拜耳命名、NGC 编号或相位标签）。
    public var subtitle: String {
        switch self {
        case .star(let item):
            return "\(item.star.bayerDesignation) · \(item.star.constellationAbbrev)"
        case .messier(let item):
            return "\(item.entry.ngcDesignation) · \(item.entry.objectKind.displayTitle)"
        case .planet(let item):
            return item.ephemeris.isRetrograde ? "Planetary Ephemeris · Retrograde Loop" : "Planetary Ephemeris · Prograde"
        case .sun(let disk):
            return String(format: "G2V Star · Ecliptic λ %.1f° · %.4f AU", disk.eclipticLongitudeDeg, disk.earthSunDistanceAU)
        case .moon(let disk):
            let pct = Int((disk.orbit.illuminatedFraction * 100.0).rounded())
            return "Illuminated \(pct)% · Nearest Node \(String(format: "%.1f°", disk.orbit.angularDistanceToNearestNodeDeg))"
        case .skyCoordinate:
            return "Unprojected Celestial Sphere Point"
        }
    }

    /// 格式化赤经与赤纬读数文本（`"RA 06h 45m 09s · Dec -16° 42′ 58″"`）。
    public var formattedEquatorialString: String {
        let ra: Double
        let dec: Double
        switch self {
        case .star(let item):
            ra = item.star.rightAscensionHours
            dec = item.star.declinationDeg
        case .messier(let item):
            ra = item.entry.rightAscensionHours
            dec = item.entry.declinationDeg
        case .planet(let item):
            ra = item.ephemeris.rightAscensionHours
            dec = item.ephemeris.declinationDeg
        case .sun(let disk):
            ra = disk.rightAscensionHours
            dec = disk.declinationDeg
        case .moon(let disk):
            ra = disk.rightAscensionHours
            dec = disk.declinationDeg
        case .skyCoordinate(let coordRA, let coordDec, _, _):
            ra = coordRA
            dec = coordDec
        }
        return "RA \(AngleHelper.formatHMS(ra)) · Dec \(AngleHelper.formatDMS(dec, includePlusSign: true))"
    }

    /// 格式化当地地平高度与方位角读数文本（`"Alt +42.3° · Az 184.1° (S)"`）。
    public var formattedHorizontalString: String {
        let alt: Double
        let az: Double
        switch self {
        case .star(let item):
            alt = item.horizontal.apparentAltitudeDeg
            az = item.horizontal.azimuthDeg
        case .messier(let item):
            alt = item.horizontal.apparentAltitudeDeg
            az = item.horizontal.azimuthDeg
        case .planet(let item):
            alt = item.ephemeris.altitudeDeg
            az = item.ephemeris.azimuthDeg
        case .sun(let disk):
            alt = disk.horizontal.apparentAltitudeDeg
            az = disk.horizontal.azimuthDeg
        case .moon(let disk):
            alt = disk.horizontal.apparentAltitudeDeg
            az = disk.horizontal.azimuthDeg
        case .skyCoordinate(_, _, let coordAlt, let coordAz):
            alt = coordAlt
            az = coordAz
        }
        return String(
            format: "Alt %+.1f° · Az %.1f° (%@)",
            alt,
            az,
            Self.compassCardinalAbbrev(forAzimuthDeg: az)
        )
    }

    /// 视星等文本读数。
    public var magnitudeDisplay: String {
        switch self {
        case .star(let item): return String(format: "%+.2f", item.star.apparentMagnitude)
        case .messier(let item): return String(format: "%.1f", item.entry.apparentMagnitude)
        case .planet(let item): return String(format: "%+.2f", item.ephemeris.apparentMagnitude)
        case .sun: return "-26.74"
        case .moon(let disk):
            let mag = -12.7 + (1.0 - disk.orbit.illuminatedFraction) * 3.8
            return String(format: "%.1f", mag)
        case .skyCoordinate: return "--"
        }
    }

    /// 光谱型或物理类别短标签。
    public var spectralOrTypeDisplay: String {
        switch self {
        case .star(let item):
            let kelvin = Int(item.blackbodyColor.temperatureKelvin.rounded())
            return "Type \(item.star.spectralClass.rawValue) (\(kelvin) K)"
        case .messier(let item):
            return item.entry.objectKind.displayTitle
        case .planet(let item):
            let illum = Int((item.ephemeris.illuminatedFraction * 100.0).rounded())
            return "Phase \(illum)%"
        case .sun(let disk):
            return String(format: "Disk Ratio %.2f", disk.verticalFlatteningRatio)
        case .moon(let disk):
            return disk.orbit.phaseName.displayTitle
        case .skyCoordinate:
            return "Sky Field"
        }
    }

    /// 光年、天文单位或公里距离读数文本。
    public var distanceDisplay: String {
        switch self {
        case .star(let item):
            return formatLightYears(item.star.distanceLightYears)
        case .messier(let item):
            return formatLightYears(item.entry.distanceLightYears)
        case .planet(let item):
            return String(format: "%.3f AU", item.ephemeris.geocentricDistanceAU)
        case .sun(let disk):
            return String(format: "%.4f AU", disk.earthSunDistanceAU)
        case .moon(let disk):
            return String(format: "%.0f km", disk.orbit.moonDistanceKm)
        case .skyCoordinate:
            return "--"
        }
    }

    /// 赤道瞄准坐标 `(RA hours, Dec deg)`，供“居中瞄准”按钮使用。
    public var equatorialAimPair: (raHours: Double, decDeg: Double) {
        switch self {
        case .star(let item): return (item.star.rightAscensionHours, item.star.declinationDeg)
        case .messier(let item): return (item.entry.rightAscensionHours, item.entry.declinationDeg)
        case .planet(let item): return (item.ephemeris.rightAscensionHours, item.ephemeris.declinationDeg)
        case .sun(let disk): return (disk.rightAscensionHours, disk.declinationDeg)
        case .moon(let disk): return (disk.rightAscensionHours, disk.declinationDeg)
        case .skyCoordinate(let ra, let dec, _, _): return (ra, dec)
        }
    }

    /// 供 UI 展示的英文物理注解或观测建议。
    public var observingFootnote: String? {
        switch self {
        case .star(let item):
            let peakNm = Int(item.blackbodyColor.peakWavelengthNanometers.rounded())
            return "\(item.horizontal.circumpolarStatus.displayTitle) · Peak Wien λ \(peakNm) nm · B-V \(String(format: "%+.2f", item.star.colorIndexBV))"
        case .messier(let item):
            return "\(item.entry.observingNotes) (Min aperture \(Int(item.entry.recommendedApertureMM)) mm)"
        case .planet(let item):
            let stateText = item.ephemeris.isRetrograde ? "Moving westward in apparent retrograde." : "Advancing eastward along the ecliptic."
            return String(format: "Solar elongation %.1f°. %@", item.ephemeris.solarElongationDeg, stateText)
        case .sun(let disk):
            return String(
                format: "Atmospheric refraction lifts horizon center by %+.2f° and flattens vertical disk to %.0f%%.",
                disk.horizontal.apparentAltitudeDeg - disk.horizontal.geometricAltitudeDeg,
                disk.verticalFlatteningRatio * 100.0
            )
        case .moon(let disk):
            return String(
                format: "Ecliptic latitude %+.2f° (5.145° tilted orbit) · Angular radius %.3f°.",
                disk.orbit.lunarEclipticLatitudeDeg,
                disk.orbit.moonAngularRadiusDeg
            )
        case .skyCoordinate:
            return "Tap any star, constellation anchor, Messier object, or planet for full physical telemetry."
        }
    }

    /// 规范化十六方位罗盘缩写（N, NNE, NE...）。
    ///
    /// - 【业务意图】：在天球方位角遥测条和浮动指示卡上提供直观罗盘方向文字。
    /// - 【边界条件】：角度自动环绕至 `[0, 360)`。
    /// - 【副作用说明】：纯函数。
    public static func compassCardinalAbbrev(forAzimuthDeg azimuthDeg: Double) -> String {
        let labels = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
        let wrapped = AngleHelper.wrapZeroTo360(azimuthDeg)
        let idx = Int(((wrapped + 11.25) / 22.5).rounded(.down)) % labels.count
        return labels[idx]
    }

    private func formatLightYears(_ ly: Double) -> String {
        if ly >= 1_000_000.0 {
            return String(format: "%.2f Mly", ly / 1_000_000.0)
        }
        if ly >= 1_000.0 {
            return String(format: "%.1f kly", ly / 1_000.0)
        }
        return String(format: "%.1f ly", ly)
    }
}

/// 【职责说明】：封装天球实验室全量可撤销控制状态的备忘录快照，使滑块、拨盘、投影、故障注入与季节分析开关均支持精确 Undo/Redo。
/// 【设计模式】：备忘录模式（Memento Snapshot Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable & Equatable` 值安全契约。
public struct CelestialLabSnapshotMemento: Sendable, Equatable {
    /// 当前活跃子实验台模式。
    public var activeMode: CelestialLabMode
    /// 底层天球仪控制状态（儒略日、观测经纬度、倾角、星等、图层与投影）。
    public var rig: CelestialRigState
    /// 地球轨道离心率（用于四季及 Analemma 教学）。
    public var orbitalEccentricity: Double
    /// 日行迹预设模式。
    public var analemmaMode: AnalemmaComponentMode
    /// 日行迹赤纬倾角开关。
    public var analemmaIncludeObliquityInDeclination: Bool
    /// 日行迹均时差倾角谐波开关。
    public var analemmaIncludeObliquityInEoT: Bool
    /// 日行迹均时差离心率谐波开关。
    public var analemmaIncludeEccentricityInEoT: Bool
    /// 日行迹每日固定观测地方平太阳时（小时）。
    public var analemmaLocalMeanHour: Double
    /// 日月食剖面视角是否为日食（`false` 为月食）。
    public var eclipseIsSolar: Bool
    /// 是否使用参数直接滑块模式评估日月食（对比历表模式）。
    public var eclipseUseParametricControls: Bool
    /// 参数模式下日月中心角距（度）。
    public var eclipseCenterSeparationDeg: Double
    /// 参数模式或故障覆写下的月地距离（公里）。
    public var eclipseMoonDistanceKm: Double
    /// 日地距离（AU）。
    public var eclipseSunDistanceAU: Double
    /// 可选升交点人工覆写经度（度）。
    public var lunarAscendingNodeOverrideDeg: Double?
    /// 潮汐环形力场中的日月夹角（`0°` 大潮 / `90°` 小潮）。
    public var tidalPhaseAngleDeg: Double
    /// 背月侧微分极性开关（`+1.0` 正常双峰，`-1.0` 故障单峰塌陷）。
    public var tidalFarSidePolarity: Double
    /// 潮汐隆起摩擦滞后角（度）。
    public var tidalBulgeLeadAngleDeg: Double
    /// 逆行实验室选中的太阳系行星键。
    public var retrogradePlanetID: String
    /// 地球公转角速率比例因子（正常 `1.0`）。
    public var retrogradeEarthSpeedScale: Double
    /// 当前星图恒星时相对太阳日速率比。
    public var siderealToSolarRateRatio: Double
    /// 大气折射启用开关。
    public var atmosphericRefractionEnabled: Bool
    /// 大气观测温度（摄氏度）。
    public var atmosphericTemperatureCelsius: Double
    /// 大气压强（hPa）。
    public var atmosphericPressureHPa: Double
    /// 当前主动注入的故障场景 ID（无注入时为 `nil`）。
    public var activeFaultScenarioID: String?
    /// 活跃故障相关的仿真级覆写映射。
    public var activeFaultOverrides: [String: Double]

    /// 【业务意图】：构造天球工作台完整状态备忘录。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        activeMode: CelestialLabMode = .skyDome,
        rig: CelestialRigState = CelestialRigState(),
        orbitalEccentricity: Double = SolarOrbitalConstants.nominalEccentricity,
        analemmaMode: AnalemmaComponentMode = .fullFigureEight,
        analemmaIncludeObliquityInDeclination: Bool = true,
        analemmaIncludeObliquityInEoT: Bool = true,
        analemmaIncludeEccentricityInEoT: Bool = true,
        analemmaLocalMeanHour: Double = 12.0,
        eclipseIsSolar: Bool = true,
        eclipseUseParametricControls: Bool = true,
        eclipseCenterSeparationDeg: Double = 0.04,
        eclipseMoonDistanceKm: Double = LunarTidalConstants.perigeeMoonDistanceKm,
        eclipseSunDistanceAU: Double = 1.0,
        lunarAscendingNodeOverrideDeg: Double? = nil,
        tidalPhaseAngleDeg: Double = 0.0,
        tidalFarSidePolarity: Double = 1.0,
        tidalBulgeLeadAngleDeg: Double = 2.1,
        retrogradePlanetID: String = "mars",
        retrogradeEarthSpeedScale: Double = 1.0,
        siderealToSolarRateRatio: Double = 360.985_647_366_29 / 360.0,
        atmosphericRefractionEnabled: Bool = true,
        atmosphericTemperatureCelsius: Double = 10.0,
        atmosphericPressureHPa: Double = 1_010.0,
        activeFaultScenarioID: String? = nil,
        activeFaultOverrides: [String: Double] = [:]
    ) {
        self.activeMode = activeMode
        self.rig = rig
        self.orbitalEccentricity = orbitalEccentricity
        self.analemmaMode = analemmaMode
        self.analemmaIncludeObliquityInDeclination = analemmaIncludeObliquityInDeclination
        self.analemmaIncludeObliquityInEoT = analemmaIncludeObliquityInEoT
        self.analemmaIncludeEccentricityInEoT = analemmaIncludeEccentricityInEoT
        self.analemmaLocalMeanHour = analemmaLocalMeanHour
        self.eclipseIsSolar = eclipseIsSolar
        self.eclipseUseParametricControls = eclipseUseParametricControls
        self.eclipseCenterSeparationDeg = eclipseCenterSeparationDeg
        self.eclipseMoonDistanceKm = eclipseMoonDistanceKm
        self.eclipseSunDistanceAU = eclipseSunDistanceAU
        self.lunarAscendingNodeOverrideDeg = lunarAscendingNodeOverrideDeg
        self.tidalPhaseAngleDeg = tidalPhaseAngleDeg
        self.tidalFarSidePolarity = tidalFarSidePolarity
        self.tidalBulgeLeadAngleDeg = tidalBulgeLeadAngleDeg
        self.retrogradePlanetID = retrogradePlanetID
        self.retrogradeEarthSpeedScale = retrogradeEarthSpeedScale
        self.siderealToSolarRateRatio = siderealToSolarRateRatio
        self.atmosphericRefractionEnabled = atmosphericRefractionEnabled
        self.atmosphericTemperatureCelsius = atmosphericTemperatureCelsius
        self.atmosphericPressureHPa = atmosphericPressureHPa
        self.activeFaultScenarioID = activeFaultScenarioID
        self.activeFaultOverrides = activeFaultOverrides
    }
}

/// 【职责说明】：封装与费曼课程阶段 2 实时联动的量化验证目标及实时达标判定状态。
/// 【设计模式】：展示状态值对象（Verification Banner DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CelestialLessonVerificationStatus: Sendable, Equatable {
    /// 关联的课程 ID（如 `"SEA-01"`, `"LUN-05"`, `"SKY-03"`）。
    public let lessonID: String
    /// 英文目标任务引导说明。
    public let goalDescription: String
    /// 确定性校验谓词。
    public let verificationKind: SimulationVerificationKind
    /// 当前谓词实测验证结果。
    public let result: CelestialPredicateVerificationResult

    /// 【业务意图】：构造课程实验验证横幅状态。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        lessonID: String,
        goalDescription: String,
        verificationKind: SimulationVerificationKind,
        result: CelestialPredicateVerificationResult
    ) {
        self.lessonID = lessonID
        self.goalDescription = goalDescription
        self.verificationKind = verificationKind
        self.result = result
    }
}

/// 【职责说明】：承载由 `CelestialGeometryFacade` 统一计算派生的日月食三维影锥几何与开普勒弦长接触时长展示指标。
/// 【设计模式】：门面衍生展示值对象（Facade-Derived Presenter Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与迪米特法则(LoD)，绝不重复底层影锥或开普勒角速度算法。
public struct EclipseDiagramMetrics: Sendable, Equatable {
    /// 日地月三维圆锥本影、伪本影与半影参数。
    public let shadowCone: ShadowConeParameters
    /// 开普勒弦长推导的偏食/全环食接触持续时长。
    public let contactDurations: EclipseContactDurations

    /// 【业务意图】：构造日月食圆锥剖面及接触时长展示指标。
    /// 【边界条件】：要求参数均来自 `CelestialGeometryFacade` 权威物理推导。
    /// 【副作用说明】：无。
    public init(
        shadowCone: ShadowConeParameters,
        contactDurations: EclipseContactDurations
    ) {
        self.shadowCone = shadowCone
        self.contactDurations = contactDurations
    }

    /// 【业务意图】：委托 `CelestialGeometryFacade.computeEclipseShadowAndDurations` 统一求解影锥尺寸与开普勒弦长持续时长。
    /// 【边界条件】：由外观方法执行物理距离安全钳制，避免表现层重复计算。
    /// 【副作用说明】：纯计算转发。
    public static func compute(
        using facade: CelestialGeometryFacade,
        snapshot: EclipseGeometrySnapshot,
        moonDistanceKm: Double,
        sunDistanceAU: Double = 1.0
    ) -> EclipseDiagramMetrics {
        let derived = facade.computeEclipseShadowAndDurations(
            snapshot: snapshot,
            moonDistanceKm: moonDistanceKm,
            sunDistanceAU: sunDistanceAU
        )
        return EclipseDiagramMetrics(
            shadowCone: derived.shadowCone,
            contactDurations: derived.contactDurations
        )
    }
}

/// 【职责说明】：执行天球星座标签防碰撞贪心排布算法与圆形孔径向心安全区钳制，确保 21 座星座及星体标注在暗夜与浅色画布上零重叠、零圆缘裁切。
/// 【设计模式】：无状态布局求解器（Collision-Free Label Placer）。
/// 【设计原则】：遵循单一职责原则(SRP)与高可读性制图规范。
public struct SkyConstellationLabelPlacement: Sendable, Equatable, Identifiable {
    /// 星座 IAU 缩写编号。
    public let id: String
    /// 英文星座名。
    public let displayName: String
    /// 经过防碰撞微调后的画布中心点。
    public let canvasPosition: CGPoint
    /// 是否为地平线上方可见星座。
    public let isAboveHorizon: Bool

    /// 【业务意图】：验证任意天球标签矩形四角均位于有效矩形边界及圆形天顶孔径安全半径（`domeRadius - rimMargin`）内，必要时沿向心矢量微调进安全域。
    /// 【边界条件】：当 `domeCenter` 或 `domeRadius` 为 `nil`（例如等距全景投影）时仅执行矩形安全域钳制；若锚点超出容忍边距或微调幅度过大则拒绝放置并返回 `nil`。
    /// 【副作用说明】：纯几何函数，无副作用。
    public static func clampedLabelPlacement(
        proposedCenter: CGPoint,
        size: CGSize,
        apertureBounds: CGRect,
        domeCenter: CGPoint?,
        domeRadius: CGFloat?,
        rimMargin: CGFloat = 10.0,
        boundsMargin: CGFloat = 8.0,
        maxRadialNudge: CGFloat = 54.0
    ) -> (center: CGPoint, rect: CGRect)? {
        let safeBounds = apertureBounds.insetBy(dx: boundsMargin, dy: boundsMargin)
        let hw = size.width * 0.5
        let hh = size.height * 0.5
        guard safeBounds.width >= size.width, safeBounds.height >= size.height else {
            return nil
        }

        var center = proposedCenter
        center.x = min(safeBounds.maxX - hw, max(safeBounds.minX + hw, center.x))
        center.y = min(safeBounds.maxY - hh, max(safeBounds.minY + hh, center.y))

        if let domeCenter, let domeRadius {
            let safeRadius = max(24.0, domeRadius - rimMargin)
            let originDist = hypot(proposedCenter.x - domeCenter.x, proposedCenter.y - domeCenter.y)
            guard originDist <= domeRadius + maxRadialNudge else {
                return nil
            }
            guard hypot(hw, hh) <= safeRadius else {
                return nil
            }

            let maxCornerDist = hypot(abs(center.x - domeCenter.x) + hw, abs(center.y - domeCenter.y) + hh)
            if maxCornerDist > safeRadius {
                let vx = center.x - domeCenter.x
                let vy = center.y - domeCenter.y
                let radialDist = hypot(vx, vy)
                if radialDist >= 1.0 {
                    let ux = vx / radialDist
                    let uy = vy / radialDist
                    var low: CGFloat = 0.0
                    var high: CGFloat = radialDist
                    for _ in 0..<12 {
                        let mid = (low + high) * 0.5
                        let cornerRadius = hypot(mid * abs(ux) + hw, mid * abs(uy) + hh)
                        if cornerRadius <= safeRadius {
                            low = mid
                        } else {
                            high = mid
                        }
                    }
                    let nudged = CGPoint(x: domeCenter.x + low * ux, y: domeCenter.y + low * uy)
                    guard hypot(nudged.x - proposedCenter.x, nudged.y - proposedCenter.y) <= maxRadialNudge else {
                        return nil
                    }
                    center = nudged
                }
            }

            let finalMaxCorner = hypot(abs(center.x - domeCenter.x) + hw, abs(center.y - domeCenter.y) + hh)
            guard finalMaxCorner <= safeRadius + 0.1 else {
                return nil
            }
        }

        let finalRect = CGRect(x: center.x - hw, y: center.y - hh, width: size.width, height: size.height)
        guard safeBounds.insetBy(dx: -0.5, dy: -0.5).contains(finalRect) else {
            return nil
        }
        return (center, finalRect)
    }

    /// 【业务意图】：对当前视野内投影星座锚点执行多邻域包围盒碰撞避让及圆形天顶边界防裁切钳制，并在紧凑 iPhone 穹顶按比例缩放字框尺寸与邻域间距以消除标签饥饿。
    /// 【边界条件】：跳过完全位于孔径之外或与高优先级天体标签碰撞无法避让的星座名；支持传入 `seedOccupiedRects` 与全画布共用碰撞追踪表；当 `domeRadius < 180pt` 且未显式传 `labelScale` 时自动应用 `0.78x` 缩放。
    /// 【副作用说明】：纯函数。
    public static func resolvePlacements(
        constellations: [ProjectedConstellationFigure],
        canvasMapper: (Vector2D) -> CGPoint?,
        canvasSize: CGSize,
        apertureBounds: CGRect? = nil,
        domeCenter: CGPoint? = nil,
        domeRadius: CGFloat? = nil,
        seedOccupiedRects: [CGRect] = [],
        avoidSegments: [(CGPoint, CGPoint)] = [],
        avoidCurvePoints: [CGPoint] = [],
        labelScale: CGFloat? = nil
    ) -> [SkyConstellationLabelPlacement] {
        var placedRects: [CGRect] = seedOccupiedRects
        var results: [SkyConstellationLabelPlacement] = []

        let fallbackBounds = CGRect(origin: .zero, size: canvasSize)
        let effectiveBounds = apertureBounds ?? fallbackBounds
        let inferredRadius = domeRadius ?? (min(canvasSize.width, canvasSize.height) * 0.455)
        let isCompactDome = inferredRadius < 180.0
        let effectiveScale: CGFloat = labelScale ?? (isCompactDome ? 0.78 : 1.0)
        let rimMargin: CGFloat = isCompactDome ? 7.0 : 10.0
        let boundsMargin: CGFloat = isCompactDome ? 7.0 : 10.0
        let maxRadialNudge: CGFloat = isCompactDome ? 52.0 : 62.0
        let overlapPadX: CGFloat = isCompactDome ? -1.8 : -3.5
        let overlapPadY: CGFloat = isCompactDome ? -1.5 : -2.5

        // 按可见线段较多和地平线以上优先排列，保证最显著星座优先占位
        let sorted = constellations.sorted { lhs, rhs in
            let lhsAbove = lhs.visibleSegments.contains(where: \.isAboveHorizon)
            let rhsAbove = rhs.visibleSegments.contains(where: \.isAboveHorizon)
            if lhsAbove != rhsAbove {
                return lhsAbove && !rhsAbove
            }
            return lhs.visibleSegments.count > rhs.visibleSegments.count
        }

        let baseOffsets: [CGPoint] = [
            CGPoint(x: 0.0, y: -15.0),
            CGPoint(x: 0.0, y: 16.0),
            CGPoint(x: 24.0, y: -11.0),
            CGPoint(x: -24.0, y: -11.0),
            CGPoint(x: 26.0, y: 14.0),
            CGPoint(x: -26.0, y: 14.0),
            CGPoint(x: 24.0, y: 0.0),
            CGPoint(x: -24.0, y: 0.0),
            CGPoint(x: 0.0, y: -28.0),
            CGPoint(x: 0.0, y: 28.0),
            CGPoint(x: 36.0, y: 0.0),
            CGPoint(x: -36.0, y: 0.0),
            CGPoint(x: 30.0, y: -22.0),
            CGPoint(x: -30.0, y: 22.0),
            CGPoint(x: 0.0, y: -38.0),
            CGPoint(x: 0.0, y: 38.0),
            CGPoint(x: 42.0, y: -18.0),
            CGPoint(x: -42.0, y: 18.0)
        ]
        let offsets = baseOffsets.map {
            CGPoint(x: $0.x * effectiveScale, y: $0.y * effectiveScale)
        }

        for item in sorted {
            guard let anchor = item.labelAnchorPoint,
                  let basePoint = canvasMapper(anchor) else {
                continue
            }
            let shortName = item.figure.name.components(separatedBy: " (").first ?? item.figure.name
            let estWidth = CGFloat(max(40.0, Double(shortName.count) * 6.5 + 9.0)) * effectiveScale
            let estHeight: CGFloat = 15.0 * effectiveScale
            let aboveHorizon = item.visibleSegments.contains(where: \.isAboveHorizon)

            var chosenPlacement: (center: CGPoint, rect: CGRect)?
            // Tier 0 避开主弧线+星座线段；Tier 1 避开主弧线（如 VIRGO 不再横穿 HORIZON）；仅当全邻域无可放位置时略过偏远星座标签
            for tier in 0...1 {
                for offset in offsets {
                    let candidateCenter = CGPoint(x: basePoint.x + offset.x, y: basePoint.y + offset.y)
                    guard let clamped = clampedLabelPlacement(
                        proposedCenter: candidateCenter,
                        size: CGSize(width: estWidth, height: estHeight),
                        apertureBounds: effectiveBounds,
                        domeCenter: domeCenter,
                        domeRadius: domeRadius,
                        rimMargin: rimMargin,
                        boundsMargin: boundsMargin,
                        maxRadialNudge: maxRadialNudge
                    ) else {
                        continue
                    }
                    let overlaps = placedRects.contains { $0.insetBy(dx: overlapPadX, dy: overlapPadY).intersects(clamped.rect) }
                    guard !overlaps else { continue }
                    if !avoidCurvePoints.isEmpty && rect(clamped.rect, isCloseToCurvePoints: avoidCurvePoints, minGap: 2.5) {
                        continue
                    }
                    if tier == 0 && !avoidSegments.isEmpty && rect(clamped.rect.insetBy(dx: -1.5, dy: -1.5), intersectsAnySegment: avoidSegments) {
                        continue
                    }
                    chosenPlacement = clamped
                    break
                }
                if chosenPlacement != nil { break }
            }

            if let placed = chosenPlacement {
                placedRects.append(placed.rect)
                results.append(
                    SkyConstellationLabelPlacement(
                        id: item.id,
                        displayName: shortName,
                        canvasPosition: placed.center,
                        isAboveHorizon: aboveHorizon
                    )
                )
            }
        }
        return results
    }

    /// 【业务意图】：判定标签矩形是否紧贴或跨过任何主要大圆/地平参考曲线采样点，避免星名/星座名被曲线割裂。
    /// 【边界条件】：最小允许净空距离为 `minGap`（通常 `2.2 ~ 2.8 pt`）；空采样返回 `false`。
    /// 【副作用说明】：纯 2D 几何距离检查。
    public static func rect(
        _ rect: CGRect,
        isCloseToCurvePoints points: [CGPoint],
        minGap: CGFloat
    ) -> Bool {
        points.contains { pt in
            let dx = max(rect.minX - pt.x, 0.0, pt.x - rect.maxX)
            let dy = max(rect.minY - pt.y, 0.0, pt.y - rect.maxY)
            return hypot(dx, dy) < minGap
        }
    }

    /// 【业务意图】：判定天球标签矩形是否与给定的一组投影连线段发生几何相交，防止星座或轨道标签被连线横穿。
    /// 【边界条件】：线段端点任一落入矩形或跨越矩形四条边即返回 `true`；空线段组返回 `false`。
    /// 【副作用说明】：纯 2D 几何函数。
    public static func rect(
        _ rect: CGRect,
        intersectsAnySegment segments: [(CGPoint, CGPoint)]
    ) -> Bool {
        for (p1, p2) in segments {
            let minSegX = min(p1.x, p2.x)
            let maxSegX = max(p1.x, p2.x)
            let minSegY = min(p1.y, p2.y)
            let maxSegY = max(p1.y, p2.y)
            if maxSegX < rect.minX || minSegX > rect.maxX || maxSegY < rect.minY || minSegY > rect.maxY {
                continue
            }
            if rect.contains(p1) || rect.contains(p2) {
                return true
            }
            let tl = CGPoint(x: rect.minX, y: rect.minY)
            let tr = CGPoint(x: rect.maxX, y: rect.minY)
            let br = CGPoint(x: rect.maxX, y: rect.maxY)
            let bl = CGPoint(x: rect.minX, y: rect.maxY)
            if segmentsIntersect(p1, p2, tl, tr)
                || segmentsIntersect(p1, p2, tr, br)
                || segmentsIntersect(p1, p2, br, bl)
                || segmentsIntersect(p1, p2, bl, tl) {
                return true
            }
        }
        return false
    }

    private static func segmentsIntersect(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint) -> Bool {
        func cross(_ p: CGPoint, _ q: CGPoint, _ r: CGPoint) -> CGFloat {
            (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x)
        }
        func onSegment(_ p: CGPoint, _ q: CGPoint, _ r: CGPoint) -> Bool {
            q.x <= max(p.x, r.x) && q.x >= min(p.x, r.x) && q.y <= max(p.y, r.y) && q.y >= min(p.y, r.y)
        }
        let d1 = cross(c, d, a)
        let d2 = cross(c, d, b)
        let d3 = cross(a, b, c)
        let d4 = cross(a, b, d)
        if ((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) && ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0)) {
            return true
        }
        if abs(d1) < 1e-6 && onSegment(c, a, d) { return true }
        if abs(d2) < 1e-6 && onSegment(c, b, d) { return true }
        if abs(d3) < 1e-6 && onSegment(a, c, b) { return true }
        if abs(d4) < 1e-6 && onSegment(a, d, b) { return true }
        return false
    }
}

/// 【职责说明】：提供无视图依赖的公历年内天序到英文月日标签格式化能力，供视图模型命令描述与画布统一消费。
/// 【设计模式】：表现状态纯格式化工具（Presentation Date Formatter）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，消除视图模型反向依赖画布视图工具类。
public enum CelestialDateLabelFormatter {
    /// 【业务意图】：将公历年内天序（`1...365`）格式化为简洁纯英文月份日期串（如 `"Jun 21"`、`"Dec 21"`）。
    /// 【边界条件】：支持任意 `1.0...366.0` 环绕天数。
    /// 【副作用说明】：纯函数，无副作用。
    public static func shortMonthDayLabel(forDayOfYear dayOfYear: Double) -> String {
        let monthLengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        let monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        var remaining = Int(dayOfYear.rounded())
        while remaining < 1 { remaining += 365 }
        while remaining > 365 { remaining -= 365 }

        for idx in monthLengths.indices {
            if remaining <= monthLengths[idx] {
                return "\(monthNames[idx]) \(remaining)"
            }
            remaining -= monthLengths[idx]
        }
        return "Dec 31"
    }
}

/// 【职责说明】：将天球故障预设索引映射到最匹配的费曼微课编号，实现一键跳转对应核心理论讲解与复述训练。
/// 【设计模式】：静态策略路由表（Fault-to-Lesson Routing Catalog）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum CelestialFaultLessonBridge {
    /// 【业务意图】：依据 `CelestialFaultScenario.id` 返回最匹配的费曼微课编号。
    /// 【边界条件】：未匹配编号默认回退至 `"SEA-01"`。
    /// 【副作用说明】：纯查找。
    public static func linkedLessonID(forFaultID scenarioID: String) -> String {
        switch scenarioID.uppercased() {
        case "CEL-FAULT-01": return "SEA-01"
        case "CEL-FAULT-02": return "LUN-04"
        case "CEL-FAULT-03": return "LUN-02"
        case "CEL-FAULT-04": return "SEA-06"
        case "CEL-FAULT-05": return "SKY-01"
        case "CEL-FAULT-06": return "LUN-05"
        case "CEL-FAULT-07": return "SKY-06"
        case "CEL-FAULT-08": return "SKY-03"
        case "CEL-FAULT-09": return "SEA-04"
        case "CEL-FAULT-10": return "LUN-04"
        default: return "SEA-01"
        }
    }

    /// 【业务意图】：依据故障参数键将天球实验室自动切换到最适合观察该异常现象的工作台子模式。
    /// 【边界条件】：全量覆盖 `CelestialFaultParameterKey`。
    /// 【副作用说明】：纯查找。
    public static func preferredLabMode(for scenario: CelestialFaultScenario) -> CelestialLabMode {
        guard let key = CelestialFaultParameterKey(rawValue: scenario.brokenParameterKey) else {
            return .retrogradeMotion
        }
        switch key {
        case .axialObliquityDeg, .analemmaObliquityEoTEnabled:
            return .seasonsAnalemma
        case .lunarOrbitInclinationDeg, .farSideDifferentialPolarity, .moonDistanceKm, .lunarEclipticLatitudeDeg:
            return .eclipseTides
        case .siderealToSolarRateRatio, .atmosphericRefractionEnabled:
            return .skyDome
        case .earthOrbitalSpeedScale:
            return .retrogradeMotion
        }
    }
}
