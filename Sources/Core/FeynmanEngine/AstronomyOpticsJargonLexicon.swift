import Foundation

/// 【职责说明】：划分科学术语所属的观测台学科知识域，用于受众分级容忍度控制与苏格拉底提示归因。
/// 【设计模式】：学科知识域枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum JargonDomain: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 开普勒轨道与天体力学。
    case astrodynamics
    /// 航天机动、变轨与火箭推进。
    case spaceflight
    /// 黄赤交角、四季与日行迹几何。
    case celestialGeometry
    /// 潮汐引力梯度、月球交点与日月食本影。
    case tidesAndEclipses
    /// 天球坐标系、视运动与投影。
    case apparentSky
    /// 几何光线追迹、色散玻璃与衍射波动光学。
    case opticsAndWave

    /// 英文学科可读标题。
    public var displayTitle: String {
        switch self {
        case .astrodynamics: return "Astrodynamics"
        case .spaceflight: return "Spaceflight Mechanics"
        case .celestialGeometry: return "Solar & Axial Geometry"
        case .tidesAndEclipses: return "Tides & Eclipses"
        case .apparentSky: return "Apparent Sky & Ephemeris"
        case .opticsAndWave: return "Ray & Wave Optics"
        }
    }
}

/// 【职责说明】：标识技术术语对普通非专业听众的认知晦涩度等级。
/// 【设计模式】：分层复杂度枚举。
/// 【设计原则】：遵循单一职责原则(SRP)与受众分层策略联动设计。
public enum JargonComplexityTier: Int, Sendable, Codable, CaseIterable, Comparable, Hashable {
    /// 入门级天文观测词（如 `zenith`, `azimuth`, `umbra`），业余天文爱好者策略可部分宽容。
    case introductory = 1
    /// 中级物理力学与几何光学词（如 `eccentricity`, `refractive index`, `obliquity`）。
    case intermediate = 2
    /// 高阶专业公式或工程专有术语（如 `vis-viva`, `sellmeier dispersion`, `strehl ratio`, `syzygy`）。
    case advanced = 3

    /// 【业务意图】：比较两个术语复杂度的严格大小顺序。
    /// 【边界条件】：遵循枚举原始整型序。
    /// 【副作用说明】：纯函数。
    public static func < (lhs: JargonComplexityTier, rhs: JargonComplexityTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// 【职责说明】：描述单条物理/天文/光学专业术语的识别别名、通俗自解释线索及面向中学生的降维类比建议。
/// 【设计模式】：领域词典条目值对象（Lexicon Entry DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct JargonTermEntry: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 规范化唯一标识符（小写标准形）。
    public let id: String
    /// 首选英文规范展示名。
    public let canonicalTerm: String
    /// 需被捕获的单词或短语别名变体列表。
    public let aliases: [String]
    /// 所属物理学科域。
    public let domain: JargonDomain
    /// 专业晦涩度分级。
    public let complexityTier: JargonComplexityTier
    /// 通俗自解释判定词线索：若学习者在术语附近写出这些平实表述，则判定为“已用通俗语言解释”，不予扣分。
    public let plainEnglishExplanationIndicators: [String]
    /// 面向 `curiousTeen` 受众推荐的通俗替换或直观类比说法。
    public let plainEnglishSuggestion: String
    /// 用于诊断提示卡的简明单句科学定义。
    public let conciseDefinition: String

    /// 【业务意图】：构建受监管专业术语词条。
    /// 【边界条件】：自动小写规范化别名数组并去重。
    /// 【副作用说明】：无。
    public init(
        id: String,
        canonicalTerm: String,
        aliases: [String],
        domain: JargonDomain,
        complexityTier: JargonComplexityTier,
        plainEnglishExplanationIndicators: [String],
        plainEnglishSuggestion: String,
        conciseDefinition: String
    ) {
        self.id = id.lowercased()
        self.canonicalTerm = canonicalTerm
        let lowered = ([id] + aliases)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }
        var seen: Set<String> = []
        self.aliases = lowered.filter { seen.insert($0).inserted }
        self.domain = domain
        self.complexityTier = complexityTier
        self.plainEnglishExplanationIndicators = plainEnglishExplanationIndicators.map { $0.lowercased() }
        self.plainEnglishSuggestion = plainEnglishSuggestion
        self.conciseDefinition = conciseDefinition
    }
}

/// 【职责说明】：划分费曼复述中被判定为“敷衍带过”或“物理迷思捷径”的修辞缺陷类别。
/// 【设计模式】：缺陷分类枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum HandWavingCategory: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 模糊垫词或蒙混修饰语（如 `"basically"`, `"somehow"`, `"magic"`）。
    case vagueFiller
    /// 拟人化目的论伪解释（如 `"gravity wants"`, `"nature tries to balance"`）。
    case teleologicalAnthropomorphism
    /// 未给出作用机制便空喊定律名称（如孤立的 `"because of gravity"`, `"because of physics"`）。
    case bareForceInvocation
    /// 流行但违背物理定律的常见错误直觉捷径（如 `"centrifugal force pushes"`, `"closer to the sun in summer"`）。
    case misconceptionShortcut

    /// 面向 UI 提示的纯英文分类名。
    public var displayTitle: String {
        switch self {
        case .vagueFiller: return "Vague Hedge"
        case .teleologicalAnthropomorphism: return "Teleological Trap"
        case .bareForceInvocation: return "Mechanism-Free Law Name"
        case .misconceptionShortcut: return "Physics Misconception"
        }
    }
}

/// 【职责说明】：描述单条敷衍表达或错误直觉模式及其上下文化判定约束和修复提问。
/// 【设计模式】：反敷衍模式规范对象（Anti-Hand-Waving Pattern DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct HandWavingPatternEntry: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 模式唯一键。
    public let id: String
    /// 要匹配的英文小写短语列表。
    public let phrases: [String]
    /// 所属敷衍修辞分类。
    public let category: HandWavingCategory
    /// 当同句已出现列表中的具体机理解释词时，免除误判（例如 `"because of gravity"` 与 `"pulls inward"` 同在则合法）。
    public let mechanismContextExemptions: [String]
    /// 单次命中施加的清晰度扣分权重。
    public let penaltyPoints: Double
    /// 面向学习者的英文诊断原因说明。
    public let explanation: String
    /// 面向学习者的苏格拉底式修改指导建议。
    public let remediationSuggestion: String

    /// 【业务意图】：构建敷衍修辞与常见误区匹配条目。
    /// 【边界条件】：扣分权重钳制在 `[2.0, 20.0]`。
    /// 【副作用说明】：无。
    public init(
        id: String,
        phrases: [String],
        category: HandWavingCategory,
        mechanismContextExemptions: [String] = [],
        penaltyPoints: Double = 7.0,
        explanation: String,
        remediationSuggestion: String
    ) {
        self.id = id
        self.phrases = phrases.map { $0.lowercased() }
        self.category = category
        self.mechanismContextExemptions = mechanismContextExemptions.map { $0.lowercased() }
        self.penaltyPoints = min(20.0, max(2.0, penaltyPoints))
        self.explanation = explanation
        self.remediationSuggestion = remediationSuggestion
    }
}

/// 【职责说明】：集中管理 170+ 天文/天体力学/光学专业术语词典、通俗自解释桥接标志及反敷衍/循环论证规则库。
/// 【设计模式】：领域词典仓库 + 享元索引（Lexicon Repository & Flyweight Index）。
/// 【设计原则】：遵循单一职责原则(SRP)与开放扩展设计，确保零外部联网即可精准区分“黑盒术语”与“已解释概念”。
public struct AstronomyOpticsJargonLexicon: Sendable {
    /// 全量受监管专业术语条目数组（超过 150 条）。
    public let entries: [JargonTermEntry]
    /// 通过归一化别名（含词元原型）快速检索词条的映射表。
    public let entryByNormalizedAlias: [String: JargonTermEntry]
    /// 预排好序的多词短语列表（按字符长度降序，优先匹配最长复合术语）。
    public let multiWordAliasesDescending: [String]
    /// 敷衍表达、拟人目的论与物理误区模式库。
    public let handWavingPatterns: [HandWavingPatternEntry]
    /// 在专业术语前后出现即代表学习者正主动进行通俗界定或类比的“解释性桥接短语”。
    public let explanatoryBridgeMarkers: [String]

    /// 全局共享的 Apsis 天体力学与光学领域词典单例。
    public static let shared = AstronomyOpticsJargonLexicon()

    /// 【业务意图】：初始化领域术语与反敷衍模式库并预建快速多词短语索引。
    /// 【边界条件】：默认装载内置全量 170+ 条目与反敷衍规则，亦可传入自定义扩展词集。
    /// 【副作用说明】：纯内存索引构建。
    public init(
        entries: [JargonTermEntry] = AstronomyOpticsJargonLexicon.buildDefaultEntries(),
        handWavingPatterns: [HandWavingPatternEntry] = AstronomyOpticsJargonLexicon.buildDefaultHandWavingPatterns(),
        explanatoryBridgeMarkers: [String] = AstronomyOpticsJargonLexicon.defaultExplanatoryBridgeMarkers
    ) {
        self.entries = entries
        var aliasMap: [String: JargonTermEntry] = [:]
        var multiWords: Set<String> = []
        for entry in entries {
            for alias in entry.aliases {
                if aliasMap[alias] == nil {
                    aliasMap[alias] = entry
                }
                if alias.contains(" ") || alias.contains("-") {
                    multiWords.insert(alias)
                }
            }
        }
        self.entryByNormalizedAlias = aliasMap
        self.multiWordAliasesDescending = multiWords.sorted {
            if $0.count != $1.count { return $0.count > $1.count }
            return $0 < $1
        }
        self.handWavingPatterns = handWavingPatterns
        self.explanatoryBridgeMarkers = explanatoryBridgeMarkers.map { $0.lowercased() }
    }

    /// 【业务意图】：根据字面或词元检索对应的专业术语词条。
    /// 【边界条件】：大小写不敏感；未收录术语返回 `nil`。
    /// 【副作用说明】：纯查询。
    public func lookup(term: String) -> JargonTermEntry? {
        let key = term.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return entryByNormalizedAlias[key]
    }

    /// 【业务意图】：为课程 `guardedJargonTerms` 中可能存在的新增词汇构造兜底词条，确保所有课程规约均可被诊断。
    /// 【边界条件】：若主词典已收录则直接返回规范词条；否则生成默认中级兜底词条。
    /// 【副作用说明】：纯查询/构造。
    public func entryOrFallback(for term: String, defaultDomain: JargonDomain = .astrodynamics) -> JargonTermEntry {
        let normalized = term.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let exact = entryByNormalizedAlias[normalized] {
            return exact
        }
        return JargonTermEntry(
            id: normalized,
            canonicalTerm: term,
            aliases: [normalized],
            domain: defaultDomain,
            complexityTier: .intermediate,
            plainEnglishExplanationIndicators: ["means", "which is", "defined as", "like"],
            plainEnglishSuggestion: "Unpack '\(term)' using everyday physical actions (push, pull, speed, distance, or bending).",
            conciseDefinition: "Technical domain term '\(term)' that should be unpacked in plain language for the listener."
        )
    }

    /// 用于判定紧邻术语出现即代表已进行口语界定或类比的明示解释桥接短语。
    public static let defaultExplanatoryBridgeMarkers: [String] = [
        "means", "meaning", "which is", "that is", "in other words", "defined as",
        "in plain english", "in simple terms", "simply put", "think of it as",
        "think of", "imagine a", "imagine", "similar to", "just like", "acts like",
        "known as", "called", "i.e.", "e.g.", "also called", "referred to as",
        "stands for", "translates to", "where", "meaning that"
    ]

    // MARK: - 170+ 精选天文、天体力学与光学词库构建器

    private typealias RawSpec = (
        term: String,
        aliases: [String],
        tier: JargonComplexityTier,
        indicators: [String],
        suggestion: String,
        definition: String
    )

    private static func mapSpecs(_ specs: [RawSpec], domain: JargonDomain) -> [JargonTermEntry] {
        specs.map { spec in
            JargonTermEntry(
                id: spec.term.lowercased(),
                canonicalTerm: spec.term,
                aliases: spec.aliases,
                domain: domain,
                complexityTier: spec.tier,
                plainEnglishExplanationIndicators: spec.indicators,
                plainEnglishSuggestion: spec.suggestion,
                conciseDefinition: spec.definition
            )
        }
    }

    /// 【业务意图】：构建覆盖观测台六大知识模块的 170+ 条专业物理术语全集。
    /// 【边界条件】：所有文本保持地道英文学术与费曼通俗类比风格，零中文字符。
    /// 【副作用说明】：纯静态数据组装。
    public static func buildDefaultEntries() -> [JargonTermEntry] {
        var all: [JargonTermEntry] = []
        all.append(contentsOf: mapSpecs(astrodynamicsSpecs, domain: .astrodynamics))
        all.append(contentsOf: mapSpecs(spaceflightSpecs, domain: .spaceflight))
        all.append(contentsOf: mapSpecs(celestialGeometrySpecs, domain: .celestialGeometry))
        all.append(contentsOf: mapSpecs(tidesAndEclipsesSpecs, domain: .tidesAndEclipses))
        all.append(contentsOf: mapSpecs(apparentSkySpecs, domain: .apparentSky))
        all.append(contentsOf: mapSpecs(opticsAndWaveSpecs, domain: .opticsAndWave))
        return all
    }

    // 1. 天体力学与开普勒轨道（30 条）
    private static let astrodynamicsSpecs: [RawSpec] = [
        ("Apsis", ["apsis", "apses"], .intermediate,
         ["nearest", "farthest", "turning point", "extreme point", "closest or farthest"],
         "either the closest or farthest point along an orbit",
         "An extreme radial turning point in an elliptical orbit, either closest or farthest from the central body."),
        ("Periapsis", ["periapsis", "periapses"], .intermediate,
         ["closest point", "nearest point", "closest approach", "lowest point", "closest to", "nearest to", "minimum distance"],
         "the closest point to the central planet or star",
         "The point along an orbit where the spacecraft passes closest to the central body."),
        ("Apoapsis", ["apoapsis", "apoapses"], .intermediate,
         ["farthest point", "furthest point", "highest point", "peak altitude", "farthest from", "maximum distance"],
         "the farthest high-point along the orbit",
         "The orbital point farthest from the central gravitating body."),
        ("Perigee", ["perigee", "perigees"], .introductory,
         ["closest to earth", "lowest point", "nearest point"],
         "the lowest, closest point above Earth",
         "The point of closest approach in an Earth-centered orbit."),
        ("Apogee", ["apogee", "apogees"], .introductory,
         ["farthest from earth", "highest point", "furthest point"],
         "the highest, farthest point above Earth",
         "The orbital point farthest from Earth."),
        ("Perihelion", ["perihelion", "perihelia"], .intermediate,
         ["closest to the sun", "nearest the sun", "closest point to sun"],
         "the orbit's closest point to the Sun",
         "The point in a solar orbit closest to the Sun."),
        ("Aphelion", ["aphelion", "aphelia"], .intermediate,
         ["farthest from the sun", "furthest from the sun"],
         "the orbit's farthest point from the Sun",
         "The point in a solar orbit farthest from the Sun."),
        ("Eccentricity", ["eccentricity", "eccentricities", "eccentric"], .intermediate,
         ["stretched", "squashed", "oval", "out of round", "how elongated", "off-center", "flatness"],
         "how stretched out the oval is compared to a circle",
         "A dimensionless measure of how much an orbit deviates from a perfect circle."),
        ("Semi-Major Axis", ["semi-major axis", "semimajor axis", "semi major axis"], .advanced,
         ["average radius", "half the long width", "half the longest diameter", "orbit size"],
         "half the longest span across the oval orbit (its average size)",
         "Half of the longest diameter of an elliptical orbit, which fixes both orbital energy and period."),
        ("Semi-Minor Axis", ["semi-minor axis", "semiminor axis"], .advanced,
         ["half the narrow width", "shortest half-width"],
         "half the narrowest width across the oval orbit",
         "Half of the shortest diameter perpendicular to the major axis of an ellipse."),
        ("Vis-Viva Equation", ["vis-viva", "vis viva", "vis-viva equation"], .advanced,
         ["energy trade", "speed and distance", "kinetic plus potential", "speed depends on radius"],
         "the energy bookkeeping rule linking altitude to speed",
         "The orbital energy conservation law relating orbital speed directly to radial distance and semi-major axis."),
        ("Angular Momentum", ["angular momentum", "specific angular momentum"], .intermediate,
         ["lever arm", "radius times speed", "rotational momentum", "spin", "sweeps equal area", "skater pulls arms"],
         "how hard the orbit is to spin-stop, combining distance and sideways speed",
         "The conserved product of orbital radius and perpendicular velocity keeping equal areas swept in equal times."),
        ("Specific Mechanical Energy", ["specific mechanical energy", "orbital energy", "total specific energy"], .advanced,
         ["kinetic plus potential", "height and speed total", "energy per kilogram"],
         "the combined height-energy and speed-energy budget per kilogram",
         "The sum of kinetic and gravitational potential energy per unit mass, remaining constant along a Keplerian orbit."),
        ("Areal Velocity", ["areal velocity"], .advanced,
         ["area swept per second", "equal areas in equal times", "triangle slice rate"],
         "the area swept out by the tether line each second",
         "The rate at which the radius vector sweeps out area across an orbital plane."),
        ("Conic Section", ["conic section", "conic sections", "conic"], .advanced,
         ["circle, oval, or escape curve", "sliced cone", "family of gravity paths"],
         "the mathematical family covering circles, ovals, and escape curves",
         "Any planar curve formed by slicing a cone, describing all two-body gravitational trajectories."),
        ("Parabolic Trajectory", ["parabolic", "parabolic trajectory", "parabola"], .intermediate,
         ["exact escape threshold", "zero total energy", "barely escapes"],
         "the knife-edge path where a craft barely escapes forever",
         "A trajectory with eccentricity exactly 1 and zero total energy, marking the minimum boundary for escape."),
        ("Hyperbolic Trajectory", ["hyperbolic", "hyperbolic trajectory", "hyperbola"], .intermediate,
         ["flyby", "unbound escape", "excess speed left over", "open curve"],
         "an open flyby path with speed to spare even far away",
         "An unbound trajectory with positive total energy where the craft escapes with non-zero residual speed."),
        ("Hyperbolic Excess Velocity", ["hyperbolic excess velocity", "v-infinity"], .advanced,
         ["leftover speed far away", "coast speed after escape"],
         "the speed still left over long after escaping the planet",
         "The asymptotic speed a spacecraft retains infinitely far from a planet on a hyperbolic escape trajectory."),
        ("Escape Velocity", ["escape velocity", "escape speed"], .introductory,
         ["break free", "never fall back", "leave gravity well", "minimum launch speed"],
         "the minimum launch speed needed to coast away without ever falling back",
         "The threshold speed at a given radius where kinetic energy balances gravitational binding energy."),
        ("Orbital Period", ["orbital period"], .introductory,
         ["time for one full loop", "lap time", "time around once"],
         "the time it takes to complete one full loop around the planet",
         "The duration required for an orbiting body to return to the same position relative to the central mass."),
        ("True Anomaly", ["true anomaly"], .advanced,
         ["angle from closest point", "orbital position angle"],
         "the compass angle measuring how far past closest approach the craft has traveled",
         "The polar angle between periapsis and the current orbital position along the focus."),
        ("Mean Anomaly", ["mean anomaly"], .advanced,
         ["uniform clock angle", "fraction of the lap time"],
         "an imaginary steady clock angle ticking evenly around the orbit",
         "A fictitious angle advancing linearly with time to track orbital phase."),
        ("Eccentric Anomaly", ["eccentric anomaly"], .advanced,
         ["auxiliary circle angle", "geometric helper angle"],
         "a geometric helper angle projected onto a circle framing the ellipse",
         "An auxiliary angle linking elapsed time to true position via Kepler's equation."),
        ("Gravitational Parameter", ["gravitational parameter", "standard gravitational parameter"], .advanced,
         ["planet mass times G", "strength of central pull"],
         "the central body's gravitational pull strength (G times mass)",
         "The product of Newton's gravitational constant and the central body's mass."),
        ("Radial Velocity", ["radial velocity", "radial speed"], .intermediate,
         ["inward or outward speed", "speed toward or away"],
         "how fast the craft moves directly toward or away from the planet",
         "The velocity component directed along the line connecting the orbiting body and the focus."),
        ("Tangential Velocity", ["tangential velocity", "transverse velocity"], .intermediate,
         ["sideways speed", "along-track speed", "speed around the circle"],
         "the sideways speed carrying the craft around the planet rather than straight down",
         "The velocity component perpendicular to the radial vector from the central body."),
        ("Barycenter", ["barycenter", "barycentric"], .intermediate,
         ["balance point", "shared center of mass", "seesaw fulcrum"],
         "the seesaw balance point in space that both bodies orbit together",
         "The common center of mass around which two or more gravitating bodies revolve."),
        ("Centripetal Acceleration", ["centripetal acceleration", "centripetal force"], .intermediate,
         ["inward bending acceleration", "pulls path into a curve", "tug toward center"],
         "the inward tug that bends a straight-line motion into a curved path",
         "The inward acceleration perpendicular to motion required to curve a trajectory around a center."),
        ("Inverse-Square Law", ["inverse-square", "inverse square"], .intermediate,
         ["drops by four when distance doubles", "spreads over sphere", "one over distance squared"],
         "the rule where doubling distance weakens pull or brightness fourfold",
         "A physical scaling law in which field strength falls proportionally to the square of distance."),
        ("Osculating Orbit", ["osculating orbit", "osculating"], .advanced,
         ["instantaneous tangent orbit", "snapshot ellipse"],
         "the clean ideal oval the craft would follow right now if all disturbances stopped",
         "The instantaneous Keplerian orbit tangent to a perturbed spacecraft's position and velocity.")
    ]

    // 2. 航天机动与火箭推进（28 条）
    private static let spaceflightSpecs: [RawSpec] = [
        ("Hohmann Transfer", ["hohmann", "hohmann transfer"], .intermediate,
         ["two burns", "two-burn", "bridge oval", "tangent ellipse", "half-ellipse"],
         "a fuel-saving two-kick oval bridge kissing both the starting and target orbits",
         "The most fuel-efficient two-impulse elliptical trajectory tangent to two coplanar circular orbits."),
        ("Bi-Elliptic Transfer", ["bi-elliptic", "bi-elliptic transfer"], .advanced,
         ["three burns", "swing far out first", "giant outer loop"],
         "a three-burn detour swinging way out high where turning is super cheap",
         "A three-impulse orbital transfer that climbs past the target radius before circularizing."),
        ("Oberth Effect", ["oberth", "oberth effect"], .intermediate,
         ["burn when moving fastest", "deep in gravity well", "rate of kinetic energy", "already fast"],
         "the speed-multiplier payoff from firing engines when already flying fastest near the bottom",
         "The principle that a rocket burn produces greater kinetic energy gain when executed at high speed deep in a gravity well."),
        ("Delta-V", ["delta-v", "delta v", "Δv"], .introductory,
         ["speed change", "velocity budget", "total push available", "change in velocity"],
         "your spacecraft's total speed-change budget",
         "The scalar measure of total velocity impulse required for a maneuver or available from propellant."),
        ("Specific Impulse", ["specific impulse", "isp"], .advanced,
         ["fuel efficiency", "exhaust speed", "miles per gallon of rocket"],
         "rocket fuel mileage—how much push each kilogram of propellant buys",
         "Thrust generated per unit propellant weight flow rate, directly proportional to effective exhaust velocity."),
        ("Tsiolkovsky Rocket Equation", ["tsiolkovsky", "rocket equation", "tsiolkovsky rocket equation"], .advanced,
         ["logarithm", "carrying fuel to lift fuel", "exponential fuel penalty", "mass ratio"],
         "the harsh compounding rule where extra fuel needs extra fuel just to carry itself",
         "The fundamental rocket equation relating delta-v logarithmically to exhaust velocity and wet-to-dry mass ratio."),
        ("Mass Ratio", ["mass ratio"], .intermediate,
         ["loaded mass divided by empty mass", "full vs empty weight"],
         "how heavy the rocket starts compared to its empty weight after burning all fuel",
         "The ratio of a vehicle's initial fueled mass to its final dry mass after propellant depletion."),
        ("Propellant Mass Fraction", ["propellant mass fraction"], .advanced,
         ["fraction of weight that is fuel", "percentage of fuel"],
         "the share of the rocket's launch weight made up of burnable fuel",
         "The ratio of propellant mass to total initial vehicle mass."),
        ("Plane Change", ["plane change", "inclination change"], .intermediate,
         ["tilt the orbit", "turn sideways", "steer velocity angle", "cross-track"],
         "tilting the entire orbital ring sideways by steering your flight path",
         "An out-of-plane maneuver rotating the orbital plane angle around the line of nodes."),
        ("Orbital Inclination", ["inclination", "orbital inclination"], .introductory,
         ["tilt angle", "angle from equator", "how tilted the orbit is"],
         "how steeply the orbital track is tilted away from the equator",
         "The dihedral angle between the orbital plane and the reference equatorial or ecliptic plane."),
        ("Ascending Node", ["ascending node"], .intermediate,
         ["crosses equator northward", "upward crossing point"],
         "the spot where an orbit crosses the equator heading north",
         "The orbital node where a satellite passes from the southern to the northern hemisphere."),
        ("Descending Node", ["descending node"], .intermediate,
         ["crosses equator southward", "downward crossing point"],
         "the spot where an orbit crosses the equator heading south",
         "The orbital node where a satellite passes from the northern to the southern hemisphere."),
        ("Line of Nodes", ["line of nodes"], .advanced,
         ["intersection hinge", "axis where planes cross"],
         "the straight hinge line where two tilted orbital planes slice through each other",
         "The line formed by the intersection of an orbital plane and its reference plane."),
        ("Phasing Orbit", ["phasing orbit"], .intermediate,
         ["catch-up loop", "shorter or longer lap", "rendezvous timing"],
         "a slightly smaller or bigger loop used to catch up with or wait for a target",
         "An intermediate orbit chosen so two spacecraft arrive at the same point simultaneously."),
        ("Prograde Burn", ["prograde", "prograde burn"], .introductory,
         ["push forward", "along direction of travel", "boost forward"],
         "firing the engine forward in your direction of motion to raise the opposite side",
         "A thruster impulse applied parallel to the instantaneous velocity vector."),
        ("Retrograde Burn", ["retrograde burn"], .introductory,
         ["fire backward", "brake", "slow down", "against motion"],
         "firing against your direction of motion to shed speed and drop the far side",
         "A thruster impulse applied opposite to the velocity vector to lower orbital energy."),
        ("Normal Burn", ["normal burn", "anti-normal"], .intermediate,
         ["push sideways", "perpendicular to track", "tilt plane"],
         "pushing purely sideways to tilt the orbit without speeding up or slowing down",
         "An impulse perpendicular to the orbital plane used to alter inclination."),
        ("Radial Burn", ["radial burn", "radial-in", "radial-out"], .intermediate,
         ["push straight toward or away from planet", "inward or outward kick"],
         "firing straight toward or away from the planet, rotating the oval",
         "A maneuver directed along the radius vector connecting spacecraft and central body."),
        ("Impulsive Burn", ["impulsive burn", "impulsive maneuver"], .advanced,
         ["instant speed kick", "short sharp burst"],
         "idealizing an engine firing as an instant speed kick at one point",
         "An analytical approximation treating finite thruster burns as instantaneous velocity changes."),
        ("Gravity Assist", ["gravity assist", "slingshot"], .introductory,
         ["planet swingby", "steal orbital momentum", "bounce off moving planet"],
         "swinging past a moving planet to borrow a slice of its orbital speed",
         "A trajectory maneuver exchanging momentum with a moving planet's gravitational field."),
        ("Aerobraking", ["aerobraking", "aerocapture"], .intermediate,
         ["skim upper atmosphere", "air drag braking", "dip into air"],
         "gently brushing the upper air to bleed off speed without spending rocket fuel",
         "Using controlled upper-atmospheric drag passes to lower apoapsis with minimal propellant."),
        ("Geostationary Orbit", ["geostationary", "geostationary orbit"], .introductory,
         ["matches earth spin", "hangs motionless above equator", "24-hour equatorial"],
         "a high circular equatorial orbit taking 24 hours so it hovers over one spot",
         "A circular zero-inclination orbit with period matching Earth's sidereal rotation."),
        ("Geosynchronous Orbit", ["geosynchronous", "geosynchronous orbit"], .intermediate,
         ["once per day orbit", "matches spin period"],
         "any orbit matching Earth's spin period so it returns over the same longitude daily",
         "An orbit whose period equals one sidereal rotation of Earth."),
        ("Low Earth Orbit", ["low earth orbit", "leo"], .introductory,
         ["just above atmosphere", "close-in orbit", "90-minute loop"],
         "the fast 90-minute orbital lane skimming just above the atmosphere",
         "An Earth-centered orbit with altitude typically below 2,000 kilometers."),
        ("Parking Orbit", ["parking orbit"], .intermediate,
         ["temporary staging loop", "waiting orbit"],
         "a temporary waiting orbit before firing for the deep-space leg",
         "An interim circular orbit used to align launch timing prior to a departure injection burn."),
        ("Staging", ["staging", "rocket stage", "multi-stage"], .introductory,
         ["drop empty tanks", "shed dead weight", "discard spent booster"],
         "dropping empty fuel tanks mid-flight so later engines stop hauling dead metal",
         "Jettisoning expended propellant tanks and engines during ascent to reduce dry mass."),
        ("Exhaust Velocity", ["exhaust velocity", "effective exhaust velocity"], .intermediate,
         ["gas jet speed", "speed gas shoots out nozzle"],
         "how fast hot gas blasts backward out of the rocket nozzle",
         "The effective speed of expelled reaction mass governing rocket thrust per unit mass flow."),
        ("Injection Burn", ["injection burn", "trans-lunar injection"], .intermediate,
         ["kick onto transfer path", "departure burn"],
         "the final engine kick pushing a craft out of parking orbit onto its highway",
         "The propulsive burn transferring a spacecraft from a parking orbit onto its mission trajectory.")
    ]

    // 3. 黄赤交角、四季与日行迹（26 条）
    private static let celestialGeometrySpecs: [RawSpec] = [
        ("Obliquity", ["obliquity"], .intermediate,
         ["axial tilt", "tilted axis", "23.4", "23.5", "spin tilt", "leaning axis"],
         "Earth's 23.4-degree sideways lean relative to its orbit around the Sun",
         "The tilt angle between a planet's rotational spin axis and the normal to its orbital plane."),
        ("Axial Tilt", ["axial tilt"], .introductory,
         ["planet leans sideways", "tilted spin axis", "23.4"],
         "the steady lean of Earth's spin pole as it travels around the Sun",
         "The inclination of a planet's rotational axis relative to its orbital plane."),
        ("Ecliptic", ["ecliptic", "ecliptic plane"], .intermediate,
         ["earth's orbital plane", "sun's yearly path", "flat disk of the orbit"],
         "the flat dinner-plate plane of Earth's orbit around the Sun",
         "The geometric plane of Earth's orbit around the Sun, and the Sun's apparent annual path on the sky."),
        ("Celestial Equator", ["celestial equator"], .intermediate,
         ["earth's equator projected onto sky", "sky equator"],
         "Earth's equator stretched outward like a giant hoop across the starry sky",
         "The great circle on the celestial sphere coplanar with Earth's geographic equator."),
        ("Vernal Equinox", ["vernal equinox", "spring equinox", "equinox"], .introductory,
         ["equal day and night", "sun crosses equator", "spring balance day"],
         "the day when the Sun crosses the sky equator and day nearly equals night",
         "The orbital point where the Sun crosses the celestial equator northward, yielding roughly equal daylight and darkness."),
        ("Autumnal Equinox", ["autumnal equinox"], .introductory,
         ["fall equinox", "sun crosses southward", "equal day and night"],
         "the autumn balance day as the Sun heads back south across the equator",
         "The orbital moment when the Sun crosses the celestial equator southward."),
        ("Summer Solstice", ["summer solstice", "solstice"], .introductory,
         ["longest day", "highest midday sun", "tilted toward sun"],
         "the longest day of the year when your hemisphere leans most directly toward the Sun",
         "The orbital point of maximum axial tilt toward the Sun, producing peak solar elevation and daylight."),
        ("Winter Solstice", ["winter solstice"], .introductory,
         ["shortest day", "lowest midday sun", "tilted away from sun"],
         "the shortest day of the year when your hemisphere leans farthest away from the Sun",
         "The orbital point of maximum axial tilt away from the Sun."),
        ("Solar Declination", ["solar declination", "declination"], .intermediate,
         ["sun latitude on sky", "how far north or south of equator", "angle above equator"],
         "how high north or south of Earth's equator the Sun sits on a given date",
         "The angular distance of the Sun north or south of the celestial equator."),
        ("Right Ascension", ["right ascension"], .advanced,
         ["sky longitude", "eastward celestial coordinate"],
         "celestial east-west longitude measured in hours around the starry sky",
         "The angular coordinate measured eastward along the celestial equator from the vernal equinox."),
        ("Insolation", ["insolation"], .intermediate,
         ["sunlight power per square meter", "concentrated sunlight", "solar heating per area", "sunbeam concentration"],
         "how tightly packed the incoming sunlight lands on each patch of ground",
         "Incoming solar radiant energy received per unit horizontal surface area."),
        ("Solar Flux", ["solar flux"], .intermediate,
         ["sunlight energy flow", "watts per square meter", "beam intensity"],
         "the amount of sunlight energy pouring through each square meter",
         "The rate of solar energy transfer passing through a unit area."),
        ("Cosine Projection", ["cosine projection", "cosine law", "lambert cosine"], .advanced,
         ["slanted beam spreads out", "tilted flashlight", "spread over larger ground"],
         "the tilted-flashlight spreading effect when sunlight hits ground at a shallow angle",
         "The geometric reduction of surface flux by the cosine of the solar zenith angle as an angled beam spreads over wider terrain."),
        ("Air Mass", ["air mass", "atmospheric path"], .intermediate,
         ["more atmosphere", "thicker air layer", "low sun passes through more air"],
         "the extra thickness of hazy air low-angle sunlight must punch through",
         "The relative atmospheric path length traversed by sunlight compared with a vertical zenith ray."),
        ("Analemma", ["analemma"], .intermediate,
         ["figure-eight", "figure eight", "sun's daily noon loop"],
         "the figure-eight loop traced by snapping the Sun's position at the exact same clock hour all year",
         "The figure-eight curve traced on the sky by the Sun's position at a fixed mean solar time throughout a year."),
        ("Equation of Time", ["equation of time"], .advanced,
         ["sundial vs clock", "sun fast or slow", "noon drift"],
         "the few-minute gap between real sundial noon and steady wristwatch noon",
         "The discrepancy between apparent solar time and uniform mean solar time caused by eccentricity and obliquity."),
        ("Tropical Year", ["tropical year"], .advanced,
         ["season-to-season year", "equinox to equinox"],
         "the calendar year from spring equinox back to spring equinox",
         "The time taken for the Sun to return to the same seasonal position relative to the equinoxes."),
        ("Sidereal Year", ["sidereal year"], .advanced,
         ["star-to-star orbit year", "full 360 orbit"],
         "the true 360-degree trip around the Sun measured against distant background stars",
         "Earth's true orbital period relative to fixed inertial reference stars."),
        ("Axial Precession", ["precession", "axial precession"], .intermediate,
         ["wobble like a spinning top", "slow pole circle", "26,000 year wobble"],
         "the slow spinning-top wobble of Earth's axis over 26,000 years",
         "The slow conical wobble of Earth's rotational axis driven by solar and lunar torques on the equatorial bulge."),
        ("Nutation", ["nutation"], .advanced,
         ["tiny nodding wiggle", "small ripple on precession"],
         "a subtle nodding ripple layered on top of Earth's slow spinning-top wobble",
         "Short-period periodic oscillations superimposed upon Earth's steady axial precession."),
        ("Subsolar Point", ["subsolar point"], .intermediate,
         ["directly overhead sun spot", "sun at 90 degrees"],
         "the exact spot on Earth where the Sun shines straight down overhead",
         "The geographic point on a planet where the Sun stands directly at the zenith."),
        ("Zenith Angle", ["zenith angle"], .intermediate,
         ["angle away from straight up", "tilt from overhead"],
         "the angle between straight overhead and where the Sun actually sits",
         "The angular separation between a celestial object and the observer's local zenith."),
        ("Tropic of Cancer", ["tropic of cancer"], .introductory,
         ["northernmost overhead sun line", "23.4 north latitude"],
         "the northern latitude line where the Sun reaches straight overhead on the June solstice",
         "The northernmost latitude circle where the Sun can appear directly overhead at zenith."),
        ("Arctic Circle", ["arctic circle"], .introductory,
         ["midnight sun boundary", "24-hour daylight line"],
         "the polar latitude line where summer brings a 24-hour midnight Sun",
         "The latitude above which the Sun remains continuously above or below the horizon for at least one full day."),
        ("Solstitial Colure", ["solstitial colure"], .advanced,
         ["sky circle through poles and solstices"],
         "the great meridian hoop passing through the sky poles and both solstice points",
         "The celestial meridian passing through the celestial poles and the June and December solstices."),
        ("Perihelion Offset", ["perihelion offset"], .advanced,
         ["closest to sun happens in january", "tilt beats orbit distance"],
         "the fact that Earth actually passes closest to the Sun in early January, proving tilt—not distance—makes seasons",
         "The angular mismatch between Earth's perihelion passage and the seasonal solstices.")
    ]

    // 4. 潮汐、月球交点与日月食（28 条）
    private static let tidesAndEclipsesSpecs: [RawSpec] = [
        ("Tidal Bulge", ["tidal bulge", "tidal bulges"], .introductory,
         ["two opposite ocean humps", "stretched ocean shell", "pull stretches both sides"],
         "the two opposite water swellings on the near and far sides caused by uneven gravity",
         "The elongated ellipsoidal deformation of oceans and crust produced by differential gravitational attraction."),
        ("Differential Gravity", ["differential gravity", "tidal force"], .intermediate,
         ["pull stronger on near side than center", "gravity difference across planet", "stretching difference"],
         "the difference in gravity's tugging strength between the near side, center, and far side",
         "The spatial variation in gravitational acceleration across a finite body's diameter, creating net stretching tension."),
        ("Tidal Gradient", ["tidal gradient", "gravity gradient"], .advanced,
         ["change in pull per meter", "inverse cube falloff", "slope of gravity"],
         "how steeply gravity weakens from one side of Earth to the other",
         "The spatial derivative of gravitational acceleration scaling inversely with the cube of separation distance."),
        ("Tidal Locking", ["tidal locking", "tidally locked", "synchronous rotation"], .introductory,
         ["same face always points", "spin matches orbit", "rotates once per lap"],
         "when friction slows a moon's spin until it always shows the same face to its planet",
         "Gravitational synchronization in which a body's rotational period equals its orbital period."),
        ("Tidal Friction", ["tidal friction", "tidal braking"], .intermediate,
         ["drag from rotating bulge", "energy lost as heat", "slowing spin"],
         "friction as Earth rotates through ocean bulges, slowly braking our day and pushing the Moon outward",
         "Dissipative drag between a rotating body and its lagged tidal bulge that transfers spin angular momentum to the orbit."),
        ("Spring Tide", ["spring tide", "spring tides"], .introductory,
         ["sun and moon line up", "pulls add together", "biggest tide swing"],
         "extra-high and extra-low tides when the Sun and Moon pull along the same line",
         "Maximum tidal range occurring near new and full moons when lunar and solar tidal bulges align constructively."),
        ("Neap Tide", ["neap tide", "neap tides"], .introductory,
         ["right angle", "perpendicular", "tides partly cancel", "smallest tide"],
         "gentler tides when the Sun and Moon pull at right angles and partially cancel",
         "Minimum tidal range occurring at quarter moons when solar and lunar tidal forces act orthogonally."),
        ("Syzygy", ["syzygy", "syzygies"], .advanced,
         ["three bodies in a straight line", "lined up", "aligned"],
         "a straight-line meetup of Sun, Earth, and Moon",
         "Nearly collinear alignment of three gravitating celestial bodies such as Sun, Earth, and Moon."),
        ("Quadrature", ["quadrature"], .advanced,
         ["90-degree angle", "right angle", "quarter moon geometry"],
         "a 90-degree L-shaped arrangement between Earth, Moon, and Sun",
         "An orbital configuration in which two celestial bodies form a 90-degree angle as seen from a third."),
        ("Lunar Node", ["lunar node", "lunar nodes", "node"], .intermediate,
         ["tilt intersection", "orbit crosses ecliptic", "crossing point"],
         "either of the two intersection gates where the Moon's tilted path crosses Earth's orbital plane",
         "One of the two points where the Moon's 5.14-degree inclined orbit pierces the ecliptic plane."),
        ("Draconic Month", ["draconic month", "nodal month"], .advanced,
         ["node-to-node cycle", "27.2 days"],
         "the 27.2-day cycle for the Moon to return to the same ecliptic crossing gate",
         "The time between consecutive passages of the Moon through the same lunar node."),
        ("Synodic Month", ["synodic month", "lunation"], .intermediate,
         ["new moon to new moon", "29.5 days", "phase cycle"],
         "the 29.5-day full phase cycle from one New Moon to the next",
         "The period between identical lunar phases as viewed from Earth."),
        ("Sidereal Month", ["sidereal month"], .intermediate,
         ["27.3 days", "star-to-star lunar orbit"],
         "the Moon's true 27.3-day trip around Earth measured against distant stars",
         "The Moon's orbital period relative to fixed background stars."),
        ("Anomalistic Month", ["anomalistic month"], .advanced,
         ["perigee to perigee", "supermoon cycle"],
         "the 27.5-day cycle from one lunar closest approach to the next",
         "The time elapsed between consecutive lunar passages through perigee."),
        ("Saros Cycle", ["saros", "saros cycle"], .advanced,
         ["18-year eclipse repeat", "eclipse rhythm"],
         "the 18-year, 11-day beat when lunar phase, distance, and crossing gate align again",
         "An eclipse cycle of approximately 18 years 11.3 days synchronizing synodic, draconic, and anomalistic months."),
        ("Umbra", ["umbra", "umbrae"], .introductory,
         ["total dark shadow", "inner shadow cone", "completely blocked sun"],
         "the pitch-black inner shadow cone where the Sun is completely hidden",
         "The innermost fully shaded conical region of an eclipse shadow where all direct light is blocked."),
        ("Penumbra", ["penumbra", "penumbrae"], .introductory,
         ["partial shadow", "outer soft shadow", "partly blocked"],
         "the fuzzy outer half-shadow where only part of the Sun is covered",
         "The outer partially illuminated shadow region surrounding the umbra."),
        ("Antumbra", ["antumbra", "antumbrae"], .intermediate,
         ["ring of fire shadow", "beyond shadow cone tip", "moon looks smaller"],
         "the shadow zone past the dark cone's tip where the Moon looks too small to cover the Sun, leaving a bright ring",
         "The shadow region extending beyond the umbral apex where an eclipsing body appears smaller than the light source."),
        ("Totality", ["totality"], .introductory,
         ["completely covered", "100% blocked", "corona visible"],
         "the brief minutes when the Sun's bright disk is 100% covered",
         "The phase of a solar or lunar eclipse during which the eclipsed body lies completely inside the umbra."),
        ("Annularity", ["annularity", "annular eclipse"], .intermediate,
         ["ring of fire", "thin sunlit ring", "moon slightly too small"],
         "a 'ring of fire' eclipse when the Moon sits slightly farther away and leaves a bright border",
         "An eclipse state occurring inside the antumbra where an outer ring of the solar disk remains visible."),
        ("Angular Diameter", ["angular diameter", "apparent size"], .intermediate,
         ["apparent width in sky", "size divided by distance", "half-degree width"],
         "how wide an object appears across the sky from our viewpoint",
         "The angle subtended by an object's physical diameter at the observer's eye."),
        ("Ecliptic Latitude", ["ecliptic latitude"], .advanced,
         ["height above or below orbital plane", "5-degree tilt offset"],
         "how far north or south of Earth's orbital plane the Moon sits",
         "Angular elevation above or below the ecliptic plane."),
        ("Libration", ["libration"], .advanced,
         ["apparent gentle rocking", "peek around lunar edge"],
         "the slight apparent nodding that lets us peek around 59% of the Moon's surface over time",
         "Apparent oscillatory tilting of the Moon due to orbital eccentricity and inclination."),
        ("Roche Limit", ["roche limit"], .advanced,
         ["tidal shred radius", "gravity rips moon apart"],
         "the danger zone where a planet's stretching gravity tears a loose moon into rings",
         "The minimum orbital radius within which tidal stresses exceed a satellite's self-gravity."),
        ("Sub-Lunar Point", ["sub-lunar point", "sublunar point"], .intermediate,
         ["spot directly under the moon", "moon overhead point"],
         "the spot on Earth directly underneath the Moon",
         "The geographic point on Earth where the Moon sits directly overhead at zenith."),
        ("Antipodal Bulge", ["antipodal bulge", "far-side bulge"], .intermediate,
         ["opposite side water hump", "left behind water", "weaker pull on far side"],
         "the second ocean bulge on Earth's far side because Earth's center gets pulled away slightly more than the far ocean",
         "The tidal bulge on the hemisphere facing away from the Moon caused by weaker gravitational pull than at Earth's center."),
        ("Lunar Terminator", ["terminator", "lunar terminator"], .introductory,
         ["day-night shadow line", "dawn or dusk line on moon"],
         "the crisp shadow border separating sunlit lunar day from dark lunar night",
         "The moving line dividing the illuminated and dark hemispheres of a celestial body."),
        ("Earthshine", ["earthshine"], .introductory,
         ["earthlight", "sunlight bouncing off earth onto dark moon"],
         "faint sunlight bouncing off Earth that softly lights up the Moon's dark side",
         "Faint illumination of the Moon's unlit disk by sunlight reflected from Earth.")
    ]

    // 5. 天球视运动与历法星历（24 条）
    private static let apparentSkySpecs: [RawSpec] = [
        ("Sidereal Day", ["sidereal day"], .intermediate,
         ["23 hours 56 minutes", "star-to-star rotation", "true 360 spin"],
         "Earth's true 360-degree spin time against distant stars (23h 56m)",
         "The 23h 56m 4s interval required for Earth to complete one 360-degree rotation relative to distant stars."),
        ("Solar Day", ["solar day"], .introductory,
         ["24 hours", "noon to noon", "extra 1 degree turn"],
         "the 24-hour noon-to-noon day, 4 minutes longer because Earth moved along its orbit and must turn a bit extra",
         "The 24-hour interval between successive local meridian crossings of the Sun."),
        ("Local Sidereal Time", ["local sidereal time", "lst"], .advanced,
         ["star clock", "right ascension overhead"],
         "the observatory star clock showing which sky strip is passing straight overhead",
         "The right ascension currently aligned with the observer's local celestial meridian."),
        ("Meridian", ["meridian", "celestial meridian"], .introductory,
         ["north-south sky arc", "highest overhead line"],
         "the imaginary north-south arch across the sky dividing east from west",
         "The great circle passing through the north pole, zenith, and south horizon point."),
        ("Zenith", ["zenith"], .introductory,
         ["straight overhead", "90 degrees up", "directly above your head"],
         "the sky point straight above the top of your head",
         "The point on the celestial sphere directly above an observer."),
        ("Nadir", ["nadir"], .introductory,
         ["straight beneath your feet", "directly below"],
         "the point straight down through Earth beneath your feet",
         "The direction pointing directly downward opposite the zenith."),
        ("Azimuth", ["azimuth"], .introductory,
         ["compass bearing", "compass direction", "north east south west angle"],
         "your compass direction along the horizon (north, east, south, west)",
         "The horizontal compass angle measured clockwise from true north along the horizon."),
        ("Horizon Altitude", ["altitude angle", "elevation angle"], .introductory,
         ["height above horizon", "degrees above ground"],
         "how many degrees up from the flat horizon a star sits",
         "The angular elevation of a celestial object above the local horizontal plane."),
        ("Hour Angle", ["hour angle"], .advanced,
         ["hours west of meridian", "time since transit"],
         "how long ago a star crossed your north-south overhead arch",
         "The westward angular distance of a celestial body from the local meridian."),
        ("Circumpolar", ["circumpolar"], .intermediate,
         ["never sets", "loops around pole star", "stays above horizon"],
         "stars close enough to the sky pole that their nightly circle never dips below the horizon",
         "Celestial objects whose diurnal circle stays permanently above an observer's horizon."),
        ("Celestial Sphere", ["celestial sphere"], .introductory,
         ["imaginary starry dome", "sky bowl"],
         "the giant imaginary glass dome we picture stars painted onto",
         "An imaginary concentric sphere of arbitrary radius used to map sky directions."),
        ("Upper Culmination", ["culmination", "upper culmination", "transit"], .intermediate,
         ["highest point across meridian", "peak altitude"],
         "the moment a star reaches its highest climb as it crosses the north-south line",
         "The instant a celestial body crosses the upper meridian at maximum altitude."),
        ("Stereographic Projection", ["stereographic", "stereographic projection"], .advanced,
         ["preserves local shapes and circles", "conformal sky map"],
         "a dome-flattening map that keeps constellations undistorted in shape and circles truly circular",
         "A conformal spherical projection mapping circles on the sky dome to circles or lines on a flat canvas."),
        ("Orthographic Projection", ["orthographic", "orthographic projection"], .advanced,
         ["looks like a 3d globe from afar", "parallel view"],
         "viewing the sky sphere from very far outside so it looks like a 3D marble",
         "An azimuthal parallel projection resembling an external distant view of a sphere."),
        ("Azimuthal Equidistant", ["azimuthal equidistant"], .advanced,
         ["even distance rings from center", "linear angle steps"],
         "a flat star chart where steps from the center match equal degree steps on the sky",
         "A projection preserving true angular distance along radial lines from the map center."),
        ("Apparent Retrograde", ["apparent retrograde", "retrograde motion", "retrograde loop"], .intermediate,
         ["planet loops backward", "overtaking", "lapping on inside lane"],
         "the temporary backward loop an outer planet seems to trace when faster Earth laps it on the inside track",
         "Apparent westward drift of a planet against background stars as Earth overtakes or is overtaken in orbit."),
        ("Epicycle", ["epicycle"], .intermediate,
         ["circle riding on a circle", "ancient geocentric patch"],
         "the small 'wheel-on-a-wheel' patch ancient skywatchers added before realizing Earth overtakes Mars",
         "A small circular orbit centered on a larger deferent circle in Ptolemaic planetary models."),
        ("Opposition", ["opposition"], .introductory,
         ["opposite the sun", "earth sits between sun and planet", "brightest all night"],
         "when Earth sits directly between the Sun and an outer planet, putting it up all night",
         "The alignment where an outer planet lies 180 degrees opposite the Sun in Earth's sky."),
        ("Conjunction", ["conjunction"], .introductory,
         ["close together in sky", "lined up near sun"],
         "when two sky objects appear side-by-side along roughly the same line of sight",
         "An apparent close alignment of two celestial bodies at equal ecliptic longitude or right ascension."),
        ("Elongation", ["elongation"], .intermediate,
         ["angle from sun", "apparent separation from sun"],
         "the angular gap in our sky between a planet and the Sun",
         "The angular separation between the Sun and a planet as viewed from Earth."),
        ("Synodic Period", ["synodic period"], .intermediate,
         ["time between alignments", "lapping interval"],
         "the time from one Earth-planet overtaking alignment to the next",
         "The elapsed time between successive identical planetary configurations relative to the Sun and Earth."),
        ("Diurnal Arc", ["diurnal arc", "diurnal circle"], .intermediate,
         ["daily sky path", "nightly spin circle"],
         "the daily tilted ring a star traces across the sky as Earth spins",
         "The circular path an object appears to follow around the celestial pole over one sidereal day."),
        ("Celestial Pole", ["celestial pole", "north celestial pole"], .introductory,
         ["sky pivot point", "polaris hub"],
         "the stationary hub in the sky directly above Earth's spinning North or South Pole",
         "Either projection of Earth's rotational axis onto the celestial sphere."),
        ("Parallactic Angle", ["parallactic angle"], .advanced,
         ["field rotation angle", "sky orientation tilt"],
         "the tilt angle between sky-north and straight-up horizon-up as a star swings across the dome",
         "The angle between the great circle toward the zenith and the hour circle toward the celestial pole.")
    ]

    // 6. 望远镜、折射色散与衍射光学（36 条）
    private static let opticsAndWaveSpecs: [RawSpec] = [
        ("Snell's Law", ["snell's law", "snell law", "snell"], .intermediate,
         ["wavefront slows at boundary", "marching band turns", "sine ratio bends ray", "angle depends on speed"],
         "the turning rule where light bends because one side of the wave slows down first upon hitting glass",
         "The refraction law relating incidence and transmission angles via the ratio of refractive indices."),
        ("Refractive Index", ["refractive index", "index of refraction"], .intermediate,
         ["slowdown factor", "light speed ratio in glass", "optical thickness"],
         "how many times slower light travels inside glass compared with empty space",
         "The dimensionless ratio of the speed of light in vacuum to its phase speed inside an optical medium."),
        ("Critical Angle", ["critical angle"], .intermediate,
         ["skims along surface", "maximum escape angle", "90-degree refraction limit"],
         "the steepest inside angle beyond which light cannot escape glass and bounces completely back",
         "The minimum angle of incidence inside a denser medium at which total internal reflection begins."),
        ("Total Internal Reflection", ["total internal reflection", "tir"], .intermediate,
         ["100% bounce inside glass", "trapped inside", "acts like perfect mirror"],
         "when light hits the inside glass wall too flatly to exit and bounces 100% back inside like a prism mirror",
         "Complete reflection of a light ray back into a higher-index medium when incidence exceeds the critical angle."),
        ("Sellmeier Dispersion", ["sellmeier", "sellmeier dispersion", "sellmeier equation"], .advanced,
         ["wavelength formula", "index changes smoothly with color", "uv resonance curve"],
         "the precision glass curve describing how much slower blue light moves than red light",
         "An empirical wavelength-dependent dispersion relation computing refractive index across glass passbands."),
        ("Optical Dispersion", ["dispersion", "dispersive"], .intermediate,
         ["colors bend different amounts", "wavelength split", "prism rainbow spread", "blue bends more"],
         "glass slowing blue wavelengths slightly more than red wavelengths so colors split apart",
         "Variation of a material's refractive index with optical wavelength, separating polychromatic light."),
        ("Abbe Number", ["abbe number", "abbe value", "vd"], .advanced,
         ["low-vs-high color spread score", "color spread rating", "inverse dispersion"],
         "a glass scorecard number telling you how gently or violently it splits red from blue",
         "A dimensionless glass dispersion metric comparing yellow refractive deviation against blue-red spread."),
        ("Chromatic Aberration", ["chromatic aberration", "color fringing"], .intermediate,
         ["colors focus at different spots", "purple or red fringe", "rainbow blur", "blue focuses closer"],
         "rainbow color fringing around stars because glass bends blue light tighter than red light",
         "Color-dependent focal shift caused by optical dispersion in refractive elements."),
        ("Longitudinal Chromatic Aberration", ["longitudinal chromatic aberration", "axial color"], .advanced,
         ["focus shift along optical axis", "blue and red land at different depths"],
         "blue rays coming to a focus slightly in front of red rays along the tube",
         "Variation of axial focal distance with wavelength along the optical axis."),
        ("Lateral Chromatic Aberration", ["lateral chromatic aberration", "transverse color"], .advanced,
         ["different magnification per color", "off-axis rainbow smear"],
         "edge stars stretching into tiny radial rainbows because colors magnify slightly differently",
         "Wavelength-dependent change in image magnification away from the optical axis."),
        ("Achromatic Doublet", ["achromatic doublet", "achromat", "fraunhofer doublet"], .intermediate,
         ["crown plus flint", "two glued glasses cancel color", "opposite pair"],
         "pairing two different glasses (crown + flint) whose color errors push opposite ways and cancel at two wavelengths",
         "A two-lens combination pairing low-dispersion crown and high-dispersion flint glass to unite red and blue foci."),
        ("Apochromatic Triplet", ["apochromat", "apochromatic", "apochromatic triplet"], .advanced,
         ["three-lens color match", "ed glass", "three colors meet"],
         "a three-element lens using exotic glass so red, green, and blue all snap to one sharp focus",
         "A multi-element lens system bringing three widely spaced wavelengths to a common focal plane."),
        ("Crown Glass", ["crown glass", "n-bk7", "bk7"], .intermediate,
         ["low dispersion glass", "gentle color spread"],
         "clear low-dispersion glass that bends light strongly relative to how little it splits colors",
         "An optical glass family characterized by low refractive index and high Abbe number (low dispersion)."),
        ("Flint Glass", ["flint glass", "n-sf11", "sf11"], .intermediate,
         ["high dispersion glass", "strong color spread"],
         "dense high-dispersion glass used as the negative partner to cancel a crown lens's color error",
         "A high-index, low-Abbe optical glass exhibiting strong chromatic dispersion."),
        ("Spherical Aberration", ["spherical aberration"], .intermediate,
         ["outer edge bends too strongly", "edge rays cross early", "round mirror fails"],
         "blur where light hitting the outer edge of a round lens or mirror crosses too early in front of center rays",
         "Monochromatic aberration in spherical surfaces where marginal rays focus at a different distance from paraxial rays."),
        ("Parabolic Mirror", ["parabolic mirror", "paraboloid"], .introductory,
         ["flattened edges", "curves gentler toward edge", "all parallel rays meet at one point"],
         "a mirror whose outer rim curves slightly flatter than a sphere so edge and center rays hit one pinpoint focus",
         "An aspheric mirror with conic constant -1 eliminating on-axis spherical aberration for collimated light."),
        ("Conic Constant", ["conic constant"], .advanced,
         ["shape parameter", "sphere 0 parabola -1"],
         "the single shape slider dialing a mirror from spherical (0) to parabolic (-1) to hyperbolic",
         "A geometric parameter specifying the eccentricity squared of a conic optical surface."),
        ("Coma Aberration", ["coma", "coma aberration"], .advanced,
         ["off-axis comet tails", "v-shaped star flare"],
         "a comet-shaped smudge on off-center stars caused by outer zones magnifying differently",
         "Off-axis aberration producing asymmetric comet-like flares on point sources."),
        ("Astigmatism", ["astigmatism"], .intermediate,
         ["horizontal and vertical lines focus differently", "crosshair split"],
         "an off-center error where horizontal lines focus at a different depth than vertical lines",
         "An optical aberration causing sagittal and tangential ray fans to focus at distinct axial distances."),
        ("Field Curvature", ["field curvature", "petzval curvature"], .advanced,
         ["focus lies on curved bowl", "center sharp edge blurry"],
         "when sharp focus sits on a curved bowl rather than a flat camera sensor",
         "An aberration causing the best-focus surface of a planar object to curve spherically."),
        ("Caustic", ["caustic", "caustics"], .intermediate,
         ["bright concentrated envelope", "crossed ray web", "coffee-cup cusp"],
         "the glowing sharp rib formed where overlapping crooked rays crowd together instead of meeting at one point",
         "The bright envelope surface formed by intersecting tangent rays undergoing spherical or other aberrations."),
        ("Paraxial Approximation", ["paraxial", "paraxial approximation"], .advanced,
         ["tiny angle near centerline", "small-angle ray"],
         "assuming light rays hug close to the centerline at tiny angles where sine equals angle",
         "First-order Gaussian optics valid for rays near the optical axis at small angles."),
        ("Marginal Ray", ["marginal ray", "edge ray"], .intermediate,
         ["rim ray", "outer edge ray", "outermost ray"],
         "a light ray grazing the very outer edge of the telescope mirror or lens",
         "An axial object ray passing through the outer edge of the optical system's entrance pupil."),
        ("Chief Ray", ["chief ray", "principal ray"], .advanced,
         ["center-of-pupil tilted ray", "middle of aperture"],
         "the slanted ray from an off-center star passing right through the center of the lens opening",
         "An off-axis ray passing through the exact center of the aperture stop."),
        ("Entrance Pupil", ["entrance pupil"], .advanced,
         ["effective front opening", "light-catching window"],
         "the effective clear window size seen from the front that catches incoming starlight",
         "The image of the aperture stop as viewed from object space."),
        ("Exit Pupil", ["exit pupil"], .intermediate,
         ["light cone leaving eyepiece", "bright disk behind eyepiece"],
         "the little beam of concentrated light exiting the eyepiece into your eye",
         "The image of the aperture stop formed behind the eyepiece where the observer's eye rests."),
        ("Focal Ratio", ["focal ratio", "f-number", "f-ratio"], .introductory,
         ["focal length divided by width", "cone steepness"],
         "how stubby or long the telescope's light cone is (length divided by mirror width)",
         "The dimensionless ratio of effective focal length to clear aperture diameter."),
        ("Effective Focal Length", ["effective focal length"], .intermediate,
         ["distance to sharp image", "bending power length"],
         "how far behind the front glass parallel starlight converges to a sharp star image",
         "The distance from the rear principal plane to the paraxial focal point."),
        ("Airy Disk", ["airy disk", "airy disc", "airy pattern"], .intermediate,
         ["diffraction bullseye", "central bright spot plus rings", "wave spread spot"],
         "the tiny bullseye ripple pattern every star turns into because light waves spread when squeezing through an opening",
         "The central bright diffraction disk surrounded by concentric rings formed by a circular aperture."),
        ("Diffraction Limit", ["diffraction limit", "diffraction-limited"], .intermediate,
         ["wave spreading wall", "aperture sets sharpness ceiling", "smaller opening blurs wider"],
         "physics' built-in sharpness limit set purely by wave spreading through your telescope's opening",
         "The fundamental angular resolution ceiling imposed by wave diffraction across an aperture of finite diameter."),
        ("Rayleigh Criterion", ["rayleigh criterion", "rayleigh limit"], .advanced,
         ["peak sits on first dark ring", "double star split threshold"],
         "the rule of thumb for splitting twin stars when one star's bright center sits in the other's first dark ring",
         "The angular resolution threshold where the central Airy maximum of one source falls on the first minimum of another."),
        ("Strehl Ratio", ["strehl", "strehl ratio"], .advanced,
         ["peak brightness compared to ideal", "percent of perfect peak", "0.80 benchmark"],
         "how tall a star's pinpoint peak glows compared to an imaginary zero-error mirror (0.80+ means razor-sharp)",
         "The ratio of observed peak focal intensity in a point-spread function to the ideal aberration-free diffraction peak."),
        ("Wavefront Error", ["wavefront error", "opd error"], .advanced,
         ["ripple bump in light wave", "fraction of wavelength bump"],
         "tiny bumps or dents in the flat incoming light sheet measured in fractions of a wavelength",
         "The spatial deviation of an actual aberrated wavefront from a perfect spherical reference surface."),
        ("Numerical Aperture", ["numerical aperture"], .advanced,
         ["light-gathering cone angle", "sine of half-cone"],
         "a measure of how wide a cone of light a lens can scoop up",
         "The product of medium refractive index and the sine of the maximum acceptance half-angle."),
        ("Fraunhofer Diffraction", ["fraunhofer diffraction"], .advanced,
         ["far-field wave pattern", "parallel wavefront spreading"],
         "the crisp ripple pattern light waves make at infinity or focus after squeezing through an opening",
         "Far-field optical diffraction occurring when both incident and diffracted waves behave as plane waves."),
        ("Optical Path Difference", ["optical path difference", "opd"], .advanced,
         ["wave arrival time mismatch", "phase lag", "extra glass delay"],
         "how far out of step two light waves arrive because one took a slower or longer route",
         "The difference in optical length (refractive index times geometric path) between two interfering rays.")
    ]

    // MARK: - 敷衍表达、拟人目的论与物理误区规则库

    /// 【业务意图】：构建覆盖“空洞敷衍词”、“拟人目的论”、“无机制定律名”与“经典天文学迷思”的检查库。
    /// 【边界条件】：对包含正当物理学解释语境的表达通过 `mechanismContextExemptions` 自动豁免。
    /// 【副作用说明】：纯静态数据组装。
    public static func buildDefaultHandWavingPatterns() -> [HandWavingPatternEntry] {
        [
            HandWavingPatternEntry(
                id: "hw-magic",
                phrases: ["magic", "magically", "by magic", "like magic"],
                category: .vagueFiller,
                penaltyPoints: 10.0,
                explanation: "Invoking 'magic' hides the real physical mechanism inside a black box.",
                remediationSuggestion: "Replace 'magic' with the specific force, angle, or energy exchange driving the change."
            ),
            HandWavingPatternEntry(
                id: "hw-somehow",
                phrases: ["somehow", "for some reason", "in some way", "some kind of way"],
                category: .vagueFiller,
                penaltyPoints: 8.5,
                explanation: "'Somehow' signals a missing causal link between cause and physical effect.",
                remediationSuggestion: "Spell out exactly what pushes, bends, speeds up, or slows down at that moment."
            ),
            HandWavingPatternEntry(
                id: "hw-basically-just",
                phrases: ["basically just", "basically", "it just does", "just happens", "sort of just", "kind of just"],
                category: .vagueFiller,
                penaltyPoints: 6.5,
                explanation: "Filler hedging ('basically', 'just happens') glosses over how the physical variables interact.",
                remediationSuggestion: "Drop the hedge and state the concrete cause-and-effect relationship directly."
            ),
            HandWavingPatternEntry(
                id: "hw-just-pulls-harder",
                phrases: ["just pulls harder", "pulls harder just because", "gravity just pulls"],
                category: .vagueFiller,
                mechanismContextExemptions: ["closer", "distance", "radius", "inverse", "square", "speed", "faster"],
                penaltyPoints: 8.0,
                explanation: "Saying it 'just pulls harder' skips why the pull strengthens or how that changes the motion.",
                remediationSuggestion: "Connect shorter distance to stronger inward pull and show how that accelerates or curves the path."
            ),
            HandWavingPatternEntry(
                id: "hw-naturally-balances",
                phrases: ["naturally balances", "balances itself out", "balances out naturally", "perfectly balances itself", "cancels out naturally"],
                category: .teleologicalAnthropomorphism,
                mechanismContextExemptions: ["kinetic", "potential", "angular", "crown", "flint", "opposite", "dispersion", "perpendicular"],
                penaltyPoints: 8.5,
                explanation: "Physical systems do not 'naturally balance themselves' without an explicit restoring trade-off or opposing pair.",
                remediationSuggestion: "Identify the exact two competing effects (such as speed vs. gravity or crown vs. flint dispersion)."
            ),
            HandWavingPatternEntry(
                id: "hw-teleology-wants",
                phrases: ["wants to", "tries to", "nature wants", "the universe wants", "decides to", "likes to", "prefers to", "knows how to"],
                category: .teleologicalAnthropomorphism,
                penaltyPoints: 7.5,
                explanation: "Attributing desires ('wants to', 'tries to') to planets, rays, or forces substitutes anthropomorphism for mechanism.",
                remediationSuggestion: "Describe the local force, wave speed shift, or momentum constraint instead of intentions."
            ),
            HandWavingPatternEntry(
                id: "hw-centrifugal-push",
                phrases: ["centrifugal force pushes", "centrifugal force throws", "centrifugal pushes", "centrifugal force balances"],
                category: .misconceptionShortcut,
                penaltyPoints: 10.0,
                explanation: "In an inertial frame, no outward centrifugal force pushes an orbiting craft outward—sideways inertia keeps it missing the planet while gravity pulls inward.",
                remediationSuggestion: "Explain that the craft's forward inertia wants to fly straight off tangentially while gravity curves its path inward."
            ),
            HandWavingPatternEntry(
                id: "hw-zero-gravity-orbit",
                phrases: ["no gravity in space", "gravity stops working", "zero gravity in orbit", "escapes gravity completely in orbit"],
                category: .misconceptionShortcut,
                penaltyPoints: 10.0,
                explanation: "Orbital altitude still has ~89% of surface gravity; astronauts float because they and their station fall around Earth together.",
                remediationSuggestion: "Clarify that gravity is still strong in orbit, continuously curving the craft's sideways fall."
            ),
            HandWavingPatternEntry(
                id: "hw-seasons-distance",
                phrases: ["closer to the sun in summer", "earth gets closer in summer", "closer to the sun makes summer", "farther from the sun in winter"],
                category: .misconceptionShortcut,
                mechanismContextExemptions: ["not because", "myth", "contrary", "doesn't", "does not", "actually"],
                penaltyPoints: 11.0,
                explanation: "Earth is actually closest to the Sun in early January; seasons come from axial tilt changing sun angle and daylight hours.",
                remediationSuggestion: "Connect Earth's 23.4° axial tilt to steeper beam angles (concentrated insolation) and longer daylight arcs."
            ),
            HandWavingPatternEntry(
                id: "hw-bare-gravity",
                phrases: ["because of gravity", "due to gravity", "gravity does it"],
                category: .bareForceInvocation,
                mechanismContextExemptions: ["pull", "attract", "inward", "closer", "distance", "speed", "faster", "slower", "accelerate", "curve", "fall", "differential", "gradient", "far side", "stretch", "kinetic", "potential"],
                penaltyPoints: 7.5,
                explanation: "Simply ending with 'because of gravity' names an actor without explaining how the pull operates in this scenario.",
                remediationSuggestion: "State how gravity changes speed, direction, or stretching across near vs. far sides."
            ),
            HandWavingPatternEntry(
                id: "hw-bare-physics",
                phrases: ["because of physics", "by the laws of physics", "due to optics", "due to geometry", "because of science"],
                category: .bareForceInvocation,
                mechanismContextExemptions: ["angle", "cosine", "refract", "wavelength", "conservation", "momentum", "energy"],
                penaltyPoints: 8.5,
                explanation: "Naming 'physics' or 'geometry' as the cause is an empty tautology.",
                remediationSuggestion: "Identify the concrete geometric angle, conservation quantity, or wave-speed behavior."
            ),
            HandWavingPatternEntry(
                id: "hw-vague-etc",
                phrases: ["and stuff", "and things like that", "you know", "whatever happens"],
                category: .vagueFiller,
                penaltyPoints: 6.0,
                explanation: "Colloquial placeholders leave the causal chain unfinished.",
                remediationSuggestion: "Replace trailing placeholders with the specific observable result."
            )
        ]
    }
}
