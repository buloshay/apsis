import Foundation
import NaturalLanguage

/// 【职责说明】：标识纯 Swift 启发式词性标注系统输出的语法词类类别。
/// 【设计模式】：词法分类枚举（POS Tag Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)与离线确定性原则。
public enum HeuristicPartOfSpeech: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 名词或物理实体概念词。
    case noun
    /// 动词或物理作用机理词。
    case verb
    /// 形容词或定量特征修饰词。
    case adjective
    /// 副词或变化速率修饰词。
    case adverb
    /// 介词（如 `toward`, `across`, `near`）。
    case preposition
    /// 连词或因果逻辑桥接词（如 `because`, `therefore`）。
    case conjunction
    /// 代词（如 `it`, `this`, `which`）。
    case pronoun
    /// 限定词（如 `the`, `each`, `every`）。
    case determiner
    /// 数值与物理量级字面量。
    case number
    /// 物理或数学符号（如 `Δv`, `λ`）。
    case symbol
    /// 无法归类的未登录词。
    case unknown
}

/// 【职责说明】：记录当前运行环境中系统 `NaturalLanguage` 语言资源包可用性及离线引擎配置状态。
/// 【设计模式】：运行环境诊断值对象（Environment Capability DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与可观测性原则。
public struct MorphologyEnvironmentStatus: Sendable, Codable, Equatable, Hashable {
    /// 系统 `NLTagger` 是否报告支持英语词元化（iPad 模拟器离线镜像可能为 `false`）。
    public let systemNLLemmaAvailable: Bool
    /// 系统 `NLTagger` 是否报告支持英语词性标注。
    public let systemNLPartOfSpeechAvailable: Bool
    /// 是否启用了系统 `NLTagger` 作为未知词的补充提示。
    public let systemNLHintsEnabled: Bool

    /// 【业务意图】：构建词法运行环境状态快照。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        systemNLLemmaAvailable: Bool,
        systemNLPartOfSpeechAvailable: Bool,
        systemNLHintsEnabled: Bool
    ) {
        self.systemNLLemmaAvailable = systemNLLemmaAvailable
        self.systemNLPartOfSpeechAvailable = systemNLPartOfSpeechAvailable
        self.systemNLHintsEnabled = systemNLHintsEnabled
    }
}

/// 【职责说明】：封装单个英文词汇在原文中的精确字符/UTF-16 偏移范围、词元原型、音节数及启发式词性。
/// 【设计模式】：不可变词法单元值对象（Lexical Token DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与零越界偏移安全规范。
public struct TokenizedWord: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 词元在整篇文稿中的顺序索引（0 基）。
    public let id: Int
    /// 保留原文大小写的精确字面切片。
    public let surface: String
    /// 剥离外围标点并小写的标准化词形。
    public let normalized: String
    /// 经过不规则词典与词缀归并后的确定性词元原型（lemma）。
    public let lemma: String
    /// 用于宽容概念匹配的物理安全词干（stem）。
    public let stem: String
    /// 若为连字符复合词（如 `semi-major`），保存拆解后的子词元原型。
    public let subComponents: [String]
    /// 启发式词性标注。
    public let partOfSpeech: HeuristicPartOfSpeech
    /// 估算英语音节数（至少为 1）。
    public let syllableCount: Int
    /// 是否属于高频功能停用词。
    public let isStopword: Bool
    /// 原文 Swift `Character` 索引区间（直接对齐 `InlineHighlightedProseView`）。
    public let characterRange: Range<Int>
    /// 原文 UTF-16 码元索引区间。
    public let utf16Range: Range<Int>
    /// 所属句子索引（0 基）。
    public let sentenceIndex: Int

    /// 【业务意图】：构造词法分析输出词元。
    /// 【边界条件】：音节数至少钳制为 1。
    /// 【副作用说明】：无。
    public init(
        id: Int,
        surface: String,
        normalized: String,
        lemma: String,
        stem: String,
        subComponents: [String],
        partOfSpeech: HeuristicPartOfSpeech,
        syllableCount: Int,
        isStopword: Bool,
        characterRange: Range<Int>,
        utf16Range: Range<Int>,
        sentenceIndex: Int
    ) {
        self.id = id
        self.surface = surface
        self.normalized = normalized
        self.lemma = lemma
        self.stem = stem
        self.subComponents = subComponents
        self.partOfSpeech = partOfSpeech
        self.syllableCount = max(1, syllableCount)
        self.isStopword = isStopword
        self.characterRange = characterRange
        self.utf16Range = utf16Range
        self.sentenceIndex = max(0, sentenceIndex)
    }
}

/// 【职责说明】：描述切分后的单个英文句子及其对应字符偏移、UTF-16 偏移与词元子区间。
/// 【设计模式】：句子切分值对象（Sentence Segment DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct TokenizedSentence: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// Identifiable 唯一键，等同于句子序号。
    public var id: Int { index }
    /// 句子顺序索引（0 基）。
    public let index: Int
    /// 句子的精确原文内容（已去除首尾空白）。
    public let text: String
    /// 句子在原文中的 `Character` 偏移区间。
    public let characterRange: Range<Int>
    /// 句子在原文中的 UTF-16 偏移区间。
    public let utf16Range: Range<Int>
    /// 本句包含的词元在 `words` 数组中的下标区间。
    public let wordRange: Range<Int>

    /// 本句包含的词元数量。
    public var wordCount: Int {
        wordRange.count
    }

    /// 【业务意图】：构造带精确字符及词元索引映射的句子切分记录。
    /// 【边界条件】：区间下界不高于上界。
    /// 【副作用说明】：无。
    public init(
        index: Int,
        text: String,
        characterRange: Range<Int>,
        utf16Range: Range<Int>,
        wordRange: Range<Int>
    ) {
        self.index = index
        self.text = text
        self.characterRange = characterRange
        self.utf16Range = utf16Range
        self.wordRange = wordRange
    }
}

/// 【职责说明】：汇总文本的词数、句数、音节数及 Flesch-Kincaid 可读性客观指标。
/// 【设计模式】：可读性统计值对象（Readability Metrics DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ReadabilityMetrics: Sendable, Codable, Equatable, Hashable {
    /// 有效词汇数量。
    public let wordCount: Int
    /// 有效句子数量。
    public let sentenceCount: Int
    /// 总音节数量。
    public let syllableCount: Int
    /// 平均每句词数。
    public let averageWordsPerSentence: Double
    /// 平均每词音节数。
    public let averageSyllablesPerWord: Double
    /// Flesch 阅读易度分数（越高越通俗易懂，典型值 `0 ~ 100`）。
    public let fleschReadingEase: Double
    /// Flesch-Kincaid 对应美式年级可读性水平（如 `7.5` 表示初中二年级）。
    public let fleschKincaidGradeLevel: Double

    /// 【业务意图】：构造文稿可读性统计汇总。
    /// 【边界条件】：所有计数非负，易度分数钳制到 `[0, 100]`。
    /// 【副作用说明】：无。
    public init(
        wordCount: Int,
        sentenceCount: Int,
        syllableCount: Int,
        averageWordsPerSentence: Double,
        averageSyllablesPerWord: Double,
        fleschReadingEase: Double,
        fleschKincaidGradeLevel: Double
    ) {
        self.wordCount = max(0, wordCount)
        self.sentenceCount = max(0, sentenceCount)
        self.syllableCount = max(0, syllableCount)
        self.averageWordsPerSentence = max(0.0, averageWordsPerSentence)
        self.averageSyllablesPerWord = max(0.0, averageSyllablesPerWord)
        self.fleschReadingEase = min(100.0, max(0.0, fleschReadingEase))
        self.fleschKincaidGradeLevel = max(0.0, fleschKincaidGradeLevel)
    }
}

/// 【职责说明】：承载单篇学习者草稿的完整词法切分、句子边界、词元原型及偏移互转索引。
/// 【设计模式】：文稿分析聚合结果（Text Analysis Aggregate）。
/// 【设计原则】：遵循单一职责原则(SRP)与字符偏移不可变一致性原则。
public struct TokenizedTextAnalysis: Sendable, Codable, Equatable {
    /// 原始输入正文。
    public let sourceText: String
    /// 全量顺序切分词元列表。
    public let words: [TokenizedWord]
    /// 切分句子列表。
    public let sentences: [TokenizedSentence]
    /// 文本可读性指标。
    public let readability: ReadabilityMetrics
    /// 空格连接的标准化小写文本。
    public let normalizedText: String
    /// 顺序排列的词元原型序列。
    public let lemmaSequence: [String]
    /// 本次分析使用的离线语言环境诊断状态。
    public let environmentStatus: MorphologyEnvironmentStatus
    /// 从 Swift `Character` 边界索引 `0...count` 到 UTF-16 码元边界偏移的 O(1) 映射表。
    private let characterToUTF16Offsets: [Int]

    /// 【业务意图】：初始化完整的文本形态与分词分析结果。
    /// 【边界条件】：若外部未显式提供映射表，将自动根据 `sourceText` 构建一次字符/UTF-16 边界表。
    /// 【副作用说明】：纯值构建。
    public init(
        sourceText: String,
        words: [TokenizedWord],
        sentences: [TokenizedSentence],
        readability: ReadabilityMetrics,
        normalizedText: String,
        lemmaSequence: [String],
        environmentStatus: MorphologyEnvironmentStatus,
        characterToUTF16Offsets: [Int]? = nil
    ) {
        self.sourceText = sourceText
        self.words = words
        self.sentences = sentences
        self.readability = readability
        self.normalizedText = normalizedText
        self.lemmaSequence = lemmaSequence
        self.environmentStatus = environmentStatus
        if let provided = characterToUTF16Offsets, provided.count == sourceText.count + 1 {
            self.characterToUTF16Offsets = provided
        } else {
            self.characterToUTF16Offsets = Self.buildOffsetTable(for: sourceText)
        }
    }

    /// 【业务意图】：根据 Swift `Character` 偏移区间精确截取原文子串，校验高亮标注对齐度。
    /// 【边界条件】：自动钳制越界下标，空区间返回空字符串。
    /// 【副作用说明】：纯查询。
    public func substring(forCharacterRange range: Range<Int>) -> String {
        let total = sourceText.count
        guard total > 0 else { return "" }
        let lower = min(total, max(0, range.lowerBound))
        let upper = min(total, max(lower, range.upperBound))
        guard lower < upper else { return "" }
        let startIdx = sourceText.index(sourceText.startIndex, offsetBy: lower)
        let endIdx = sourceText.index(sourceText.startIndex, offsetBy: upper)
        return String(sourceText[startIdx..<endIdx])
    }

    /// 【业务意图】：将 Swift `Character` 偏移区间无损换算为 UTF-16 码元偏移区间。
    /// 【边界条件】：越界输入返回 `nil`。
    /// 【副作用说明】：纯查询，时间复杂度 O(1)。
    public func utf16Range(fromCharacterRange range: Range<Int>) -> Range<Int>? {
        guard range.lowerBound >= 0,
              range.upperBound >= range.lowerBound,
              range.upperBound < characterToUTF16Offsets.count else {
            return nil
        }
        return characterToUTF16Offsets[range.lowerBound]..<characterToUTF16Offsets[range.upperBound]
    }

    /// 【业务意图】：将 UTF-16 码元偏移区间反查回 Swift `Character` 偏移区间。
    /// 【边界条件】：若区间落在多码元字符内部，向外安全对齐到字符边界。
    /// 【副作用说明】：纯查询，使用二分查找。
    public func characterRange(fromUTF16Range utf16Range: Range<Int>) -> Range<Int>? {
        guard let maxUTF16 = characterToUTF16Offsets.last,
              utf16Range.lowerBound >= 0,
              utf16Range.upperBound >= utf16Range.lowerBound,
              utf16Range.upperBound <= maxUTF16 else {
            return nil
        }
        let lowerChar = Self.binarySearchCharOffset(forUTF16: utf16Range.lowerBound, in: characterToUTF16Offsets, roundUp: false)
        let upperChar = Self.binarySearchCharOffset(forUTF16: utf16Range.upperBound, in: characterToUTF16Offsets, roundUp: true)
        return lowerChar..<max(lowerChar, upperChar)
    }

    /// 【业务意图】：查找包含指定 `Character` 偏移的词元。
    /// 【边界条件】：空白或标点处返回 `nil`。
    /// 【副作用说明】：纯查询。
    public func word(atCharacterOffset offset: Int) -> TokenizedWord? {
        words.first { $0.characterRange.contains(offset) }
    }

    /// 【业务意图】：查找包含指定 `Character` 偏移的句子。
    /// 【边界条件】：文末越界返回 `nil`。
    /// 【副作用说明】：纯查询。
    public func sentence(containingCharacterOffset offset: Int) -> TokenizedSentence? {
        sentences.first { $0.characterRange.contains(offset) }
    }

    /// 【业务意图】：返回属于指定句子的全部词元切片。
    /// 【边界条件】：句子越界返回空切片。
    /// 【副作用说明】：纯查询。
    public func words(in sentence: TokenizedSentence) -> ArraySlice<TokenizedWord> {
        guard sentence.wordRange.lowerBound >= 0,
              sentence.wordRange.upperBound <= words.count,
              sentence.wordRange.lowerBound <= sentence.wordRange.upperBound else {
            return []
        }
        return words[sentence.wordRange]
    }

    private static func buildOffsetTable(for text: String) -> [Int] {
        var table: [Int] = []
        table.reserveCapacity(text.count + 1)
        var runningUTF16 = 0
        table.append(0)
        for char in text {
            runningUTF16 += char.utf16.count
            table.append(runningUTF16)
        }
        return table
    }

    private static func binarySearchCharOffset(
        forUTF16 target: Int,
        in table: [Int],
        roundUp: Bool
    ) -> Int {
        var low = 0
        var high = table.count - 1
        while low < high {
            let mid = (low + high) / 2
            if table[mid] < target {
                low = mid + 1
            } else {
                high = mid
            }
        }
        if !roundUp && low > 0 && table[low] > target {
            return low - 1
        }
        return low
    }
}

/// 【职责说明】：提供天文、轨道动力学、航天机动与波粒光学领域的高覆盖率同义词簇与物理概念等价展开表。
/// 【设计模式】：共享享元查询表（Flyweight Equivalence Table）。
/// 【设计原则】：遵循单一职责原则(SRP)与开放扩展设计，避免在评分引擎中硬编码散落字符串比较。
public struct SynonymEquivalenceTable: Sendable {
    private let clusterByTerm: [String: Int]
    private let clusters: [Set<String>]

    /// 默认内置的物理学、天体力学与光学同义词等价库。
    public static let shared = SynonymEquivalenceTable(rawClusters: defaultClusters)

    /// 【业务意图】：由一组同义概念集合构建快速双向查表索引。
    /// 【边界条件】：自动小写化所有词条并合并有交集或重复映射的词簇。
    /// 【副作用说明】：纯内存初始化。
    public init(rawClusters: [[String]]) {
        var normalizedClusters: [Set<String>] = []
        var lookup: [String: Int] = [:]
        for group in rawClusters {
            let normalizedSet = Set(
                group
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                    .filter { !$0.isEmpty }
            )
            guard !normalizedSet.isEmpty else { continue }
            let index = normalizedClusters.count
            normalizedClusters.append(normalizedSet)
            for term in normalizedSet where lookup[term] == nil {
                lookup[term] = index
            }
        }
        self.clusters = normalizedClusters
        self.clusterByTerm = lookup
    }

    /// 【业务意图】：返回指定词条或其原型在物理领域内的全套同义词集合。
    /// 【边界条件】：未知词条返回仅含自身（小写）的单元素集合。
    /// 【副作用说明】：纯查询。
    public func equivalents(for term: String) -> Set<String> {
        let lower = term.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !lower.isEmpty else { return [] }
        guard let clusterIdx = clusterByTerm[lower] else {
            return [lower]
        }
        return clusters[clusterIdx].union([lower])
    }

    /// 【业务意图】：判断两个词汇或短语在物理学教学语义上是否属于同一等价概念簇。
    /// 【边界条件】：完全相同的词条始终返回 `true`。
    /// 【副作用说明】：纯查询。
    public func areEquivalent(_ lhs: String, _ rhs: String) -> Bool {
        let l = lhs.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let r = rhs.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if l == r { return true }
        guard let li = clusterByTerm[l], let ri = clusterByTerm[r] else {
            return false
        }
        return li == ri
    }

    private static let defaultClusters: [[String]] = [
        ["periapsis", "perigee", "perihelion", "closest point", "closest approach", "nearest point", "lowest point", "minimum distance"],
        ["apoapsis", "apogee", "aphelion", "farthest point", "furthest point", "highest point", "maximum distance", "peak altitude"],
        ["velocity", "speed", "fast", "faster", "rapid", "quick", "quicker", "swift", "rate", "pace"],
        ["slow", "slower", "slows", "decelerate", "deceleration", "sluggish", "brake", "braking"],
        ["accelerate", "acceleration", "speed up", "speeds up", "boost", "gain speed", "picks up speed"],
        ["gravity", "gravitational", "attraction", "attract", "inward pull", "pull", "pulls", "central force", "weight"],
        ["angular momentum", "sweep", "sweeps", "equal area", "equal areas", "lever arm", "rotational momentum", "spin momentum"],
        ["conserve", "conserved", "conservation", "constant", "stays the same", "unchanged", "preserved"],
        ["energy", "kinetic", "potential", "vis-viva", "mechanical energy", "height-speed trade", "altitude trade"],
        ["ellipse", "elliptical", "oval", "stretched circle", "elongated", "eccentric", "eccentricity"],
        ["circle", "circular", "round", "uniform radius"],
        ["escape", "unbind", "break free", "leave orbit", "zero total energy", "parabolic", "hyperbolic"],
        ["hohmann", "transfer ellipse", "two-burn", "two-impulse", "bridge orbit", "efficient transfer"],
        ["oberth", "deep gravity well", "low-altitude burn", "work rate", "force times velocity", "kinetic leverage"],
        ["delta-v", "velocity change", "speed budget", "impulse", "velocity budget"],
        ["propellant", "fuel", "reaction mass", "exhaust", "exhaust velocity", "specific impulse", "rocket equation"],
        ["plane change", "inclination", "tilt change", "turn velocity vector", "cross-track burn", "node burn"],
        ["obliquity", "axial tilt", "earth's tilt", "tilted axis", "23.4", "23.5", "spin axis tilt"],
        ["insolation", "sunlight concentration", "solar flux", "sun angle", "steep rays", "direct sunlight", "spreading", "beam angle"],
        ["daylight", "day length", "hours of sun", "long days", "short nights", "daytime arc"],
        ["equinox", "equal day and night", "crossing equator", "zero declination"],
        ["solstice", "maximum tilt", "longest day", "shortest day", "extreme declination"],
        ["analemma", "figure-eight", "figure eight", "equation of time", "solar noon drift"],
        ["tidal", "tide", "tidal bulge", "differential gravity", "gravity gradient", "stretching", "stretch", "far side"],
        ["spring tide", "aligned", "syzygy", "add together", "reinforce", "new or full moon"],
        ["neap tide", "right angle", "quadrature", "perpendicular", "cancel partly", "quarter moon"],
        ["eclipse", "shadow", "block sunlight", "lunar node", "alignment", "node crossing"],
        ["umbra", "dark core shadow", "total shadow", "inner shadow cone", "complete blockage"],
        ["penumbra", "partial shadow", "outer shadow", "soft shadow"],
        ["antumbra", "ring of fire", "annular shadow", "beyond shadow tip", "too small to cover"],
        ["sidereal", "star-relative", "distant stars", "360 degrees", "true rotation", "23h 56m"],
        ["solar day", "noon to noon", "sun-relative", "extra rotation", "24 hours"],
        ["retrograde", "backward loop", "apparent reversal", "overtake", "lapping", "inner planet passes"],
        ["circumpolar", "never sets", "above horizon", "pole star circle", "all night"],
        ["refraction", "refract", "bend", "bends", "bending", "change direction", "slows in glass", "snell"],
        ["refractive index", "optical density", "slowdown factor", "speed ratio", "index of refraction"],
        ["dispersion", "chromatic", "color split", "prism", "rainbow", "wavelength", "blue bends more", "red bends less", "sellmeier"],
        ["achromat", "achromatic", "crown and flint", "cancel dispersion", "opposite dispersion", "two-glass doublet"],
        ["spherical aberration", "edge rays focus closer", "spherical curve error", "marginal overshoot", "parabolic"],
        ["parabola", "parabolic", "paraboloid", "single focus", "zero spherical aberration"],
        ["diffraction", "airy", "airy disk", "wave spread", "aperture", "aperture size", "wave interference", "blur limit"],
        ["resolution", "resolve", "sharpness", "detail", "strehl", "separate close stars", "rayleigh"],
        ["radius", "distance", "separation", "altitude", "height", "far", "near", "close"],
        ["increase", "grow", "rise", "higher", "larger", "more", "greater", "wider", "stronger"],
        ["decrease", "shrink", "drop", "fall", "lower", "smaller", "less", "narrower", "weaker"]
    ]
}

/// 【职责说明】：提供 100% 离线确定性的纯 Swift 英文分词、UTF-16/字符偏移映射、音节估算与词形还原引擎，并在可选条件下融合 `NLTagger` 补充提示。
/// 【设计模式】：无状态文本处理器（Stateless Linguistic Pipeline）+ 可选系统框架适配器。
/// 【设计原则】：遵循单一职责原则(SRP)、离线零网络原则与 Swift 6 并发安全规范，在缺少 Apple 语言资源包的 iPad 模拟器上输出完全一致的结果。
public struct OfflineMorphologyAndTokenizer: Sendable {
    /// 控制是否查询系统 `NaturalLanguage` 框架为未登录词补充词性提示（默认 `false` 以确保所有仿真器 100% 确定性输出）。
    public let useSystemNLHints: Bool

    /// 全局共享的纯离线默认分词与词形还原实例。
    public static let shared = OfflineMorphologyAndTokenizer(useSystemNLHints: false)

    /// 【业务意图】：构建离线词法与词形还原引擎实例。
    /// 【边界条件】：无论是否开启 `useSystemNLHints`，核心分词、音节计数及物理学词形归并逻辑均完全由纯 Swift 确定性管线主控。
    /// 【副作用说明】：无。
    public init(useSystemNLHints: Bool = false) {
        self.useSystemNLHints = useSystemNLHints
    }

    /// 【业务意图】：查询当前宿主机或模拟器是否预装了苹果系统级英语语言资源包。
    /// 【边界条件】：在离线或缺失语音/语言资产包的模拟器上安全返回 `false` 而不会崩溃。
    /// 【副作用说明】：只读探测 `NLTagger.availableTagSchemes`。
    public func probeEnvironmentStatus() -> MorphologyEnvironmentStatus {
        let schemes = NLTagger.availableTagSchemes(for: .word, language: .english)
        return MorphologyEnvironmentStatus(
            systemNLLemmaAvailable: schemes.contains(.lemma),
            systemNLPartOfSpeechAvailable: schemes.contains(.lexicalClass),
            systemNLHintsEnabled: useSystemNLHints
        )
    }

    /// 【业务意图】：对输入英文文稿执行全套分词、分句、词形还原、音节计算及精确偏移表构建。
    /// 【边界条件】：空字符串或纯空白文稿返回零词元及零指标的安全分析结构，绝不崩溃。
    /// 【副作用说明】：纯函数，无外部 I/O。
    public func analyze(_ text: String) -> TokenizedTextAnalysis {
        let env = probeEnvironmentStatus()
        guard !text.isEmpty else {
            return TokenizedTextAnalysis(
                sourceText: text,
                words: [],
                sentences: [],
                readability: ReadabilityMetrics(
                    wordCount: 0,
                    sentenceCount: 0,
                    syllableCount: 0,
                    averageWordsPerSentence: 0.0,
                    averageSyllablesPerWord: 0.0,
                    fleschReadingEase: 0.0,
                    fleschKincaidGradeLevel: 0.0
                ),
                normalizedText: "",
                lemmaSequence: [],
                environmentStatus: env,
                characterToUTF16Offsets: [0]
            )
        }

        let indexMap = buildCharacterIndexMap(for: text)
        let rawWordSpans = extractRawWordSpans(from: text, indexMap: indexMap)
        let rawSentenceSpans = segmentSentences(from: text, rawWords: rawWordSpans, indexMap: indexMap)
        let optionalHints = useSystemNLHints ? queryOptionalNLHints(for: text, env: env) : [:]

        var tokenizedWords: [TokenizedWord] = []
        tokenizedWords.reserveCapacity(rawWordSpans.count)

        var sentenceStartWordIndex = 0
        var tokenizedSentences: [TokenizedSentence] = []
        tokenizedSentences.reserveCapacity(rawSentenceSpans.count)

        var totalSyllables = 0
        var normalizedTokens: [String] = []
        var lemmaTokens: [String] = []

        for (sentIdx, rawSentence) in rawSentenceSpans.enumerated() {
            let sentWordStart = tokenizedWords.count
            while sentenceStartWordIndex < rawWordSpans.count {
                let rawWord = rawWordSpans[sentenceStartWordIndex]
                if rawWord.charRange.lowerBound >= rawSentence.charRange.upperBound {
                    break
                }
                if rawWord.charRange.upperBound <= rawSentence.charRange.lowerBound {
                    sentenceStartWordIndex += 1
                    continue
                }

                let normalized = normalizeWordSurface(rawWord.surface)
                if !normalized.isEmpty {
                    let lemma = lemmatizeWord(normalized, nlHint: optionalHints[rawWord.charRange.lowerBound]?.lemma)
                    let stem = stemWord(lemma)
                    let subParts = extractHyphenSubComponents(normalized)
                    let pos = classifyPartOfSpeech(
                        normalized: normalized,
                        lemma: lemma,
                        tokenIndexInSentence: tokenizedWords.count - sentWordStart,
                        nlHint: optionalHints[rawWord.charRange.lowerBound]?.pos
                    )
                    let syllables = countSyllables(in: normalized)
                    let stopword = Self.stopwordSet.contains(normalized) || Self.stopwordSet.contains(lemma)

                    totalSyllables += syllables
                    normalizedTokens.append(normalized)
                    lemmaTokens.append(lemma)

                    tokenizedWords.append(
                        TokenizedWord(
                            id: tokenizedWords.count,
                            surface: rawWord.surface,
                            normalized: normalized,
                            lemma: lemma,
                            stem: stem,
                            subComponents: subParts,
                            partOfSpeech: pos,
                            syllableCount: syllables,
                            isStopword: stopword,
                            characterRange: rawWord.charRange,
                            utf16Range: rawWord.utf16Range,
                            sentenceIndex: sentIdx
                        )
                    )
                }
                sentenceStartWordIndex += 1
            }

            let sentWordEnd = tokenizedWords.count
            if sentWordEnd > sentWordStart {
                tokenizedSentences.append(
                    TokenizedSentence(
                        index: tokenizedSentences.count,
                        text: rawSentence.surface,
                        characterRange: rawSentence.charRange,
                        utf16Range: rawSentence.utf16Range,
                        wordRange: sentWordStart..<sentWordEnd
                    )
                )
            }
        }

        // 若文本极短或未形成常规句子边界但存在词汇，保底生成单句记录。
        if tokenizedSentences.isEmpty && !tokenizedWords.isEmpty {
            let trimmedRange = trimmedCharacterRange(of: text, indexMap: indexMap)
            let utf16Start = indexMap.charToUTF16[trimmedRange.lowerBound]
            let utf16End = indexMap.charToUTF16[trimmedRange.upperBound]
            let slice = sliceString(text, charRange: trimmedRange, indexMap: indexMap)
            tokenizedSentences.append(
                TokenizedSentence(
                    index: 0,
                    text: slice,
                    characterRange: trimmedRange,
                    utf16Range: utf16Start..<utf16End,
                    wordRange: 0..<tokenizedWords.count
                )
            )
        }

        let wordCount = tokenizedWords.count
        let sentenceCount = max(tokenizedSentences.count, wordCount > 0 ? 1 : 0)
        let avgWordsPerSentence = sentenceCount > 0 ? Double(wordCount) / Double(sentenceCount) : 0.0
        let avgSyllablesPerWord = wordCount > 0 ? Double(totalSyllables) / Double(wordCount) : 0.0

        let rawEase = wordCount > 0
            ? 206.835 - (1.015 * avgWordsPerSentence) - (84.6 * avgSyllablesPerWord)
            : 0.0
        let rawGrade = wordCount > 0
            ? max(0.0, (0.39 * avgWordsPerSentence) + (11.8 * avgSyllablesPerWord) - 15.59)
            : 0.0

        let readability = ReadabilityMetrics(
            wordCount: wordCount,
            sentenceCount: sentenceCount,
            syllableCount: totalSyllables,
            averageWordsPerSentence: avgWordsPerSentence,
            averageSyllablesPerWord: avgSyllablesPerWord,
            fleschReadingEase: rawEase,
            fleschKincaidGradeLevel: rawGrade
        )

        return TokenizedTextAnalysis(
            sourceText: text,
            words: tokenizedWords,
            sentences: tokenizedSentences,
            readability: readability,
            normalizedText: normalizedTokens.joined(separator: " "),
            lemmaSequence: lemmaTokens,
            environmentStatus: env,
            characterToUTF16Offsets: indexMap.charToUTF16
        )
    }

    /// 【业务意图】：对单个英语单词执行不规则词典查表及确定性屈折变化还原（覆盖复数、动词时态与副词）。
    /// 【边界条件】：自动剥离英语名词所有格 `'s`；对物理术语保持精准单数原型。
    /// 【副作用说明】：纯函数。
    public func lemmatizeWord(_ rawToken: String, nlHint: String? = nil) -> String {
        var word = normalizeWordSurface(rawToken)
        guard !word.isEmpty else { return "" }

        // 1. 剥离名词所有格后缀 (`snell's` -> `snell`, `earth's` -> `earth`, `lenses'` -> `lenses`)
        if word.hasSuffix("'s") && word.count > 2 {
            word = String(word.dropLast(2))
        } else if word.hasSuffix("’s") && word.count > 2 {
            word = String(word.dropLast(2))
        } else if word.hasSuffix("s'") && word.count > 2 {
            word = String(word.dropLast(1))
        }

        // 2. 连字符复合词逐段归并，优先查整词映射表
        if let irregular = Self.irregularLemmaMap[word] {
            return irregular
        }
        if Self.canonicalInvariantWords.contains(word) {
            return word
        }
        if word.contains("-") {
            let parts = word.split(separator: "-", omittingEmptySubsequences: false)
            if parts.count >= 2 && parts.allSatisfy({ !$0.isEmpty }) {
                let lastPart = String(parts[parts.count - 1])
                let lemmatizedLast = lemmatizeSingleWord(lastPart)
                var rebuilt = parts.dropLast().map { String($0) }
                rebuilt.append(lemmatizedLast)
                return rebuilt.joined(separator: "-")
            }
        }

        let deterministic = lemmatizeSingleWord(word)
        if deterministic != word {
            return deterministic
        }
        if let nlHint = nlHint?.lowercased(), !nlHint.isEmpty, nlHint != word, nlHint.count >= 2 {
            if !Self.canonicalInvariantWords.contains(word) {
                return nlHint
            }
        }
        return deterministic
    }

    /// 【业务意图】：对英文单词估算音节数量，支撑 Flesch-Kincaid 通俗度与中学生阅读门槛评估。
    /// 【边界条件】：任何非空词元至少返回 `1` 个音节；覆盖常用天文与光学专有名词特例表。
    /// 【副作用说明】：纯函数。
    public func countSyllables(in rawWord: String) -> Int {
        let word = normalizeWordSurface(rawWord)
        guard !word.isEmpty else { return 0 }
        if let exact = Self.syllableOverrides[word] {
            return exact
        }
        if word.contains("-") {
            let sum = word.split(separator: "-").reduce(0) { partial, part in
                partial + countSyllables(in: String(part))
            }
            return max(1, sum)
        }
        let letters = word.filter { $0.isLetter }
        guard !letters.isEmpty else { return 1 }
        if letters.count <= 3 { return 1 }

        let chars = Array(letters)
        let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]
        var count = 0
        var prevWasVowel = false

        for ch in chars {
            let isV = vowels.contains(ch)
            if isV && !prevWasVowel {
                count += 1
            }
            prevWasVowel = isV
        }

        // 处理静默词尾 `-e` 与成音节 `-le`（如 `angle`, `circle`, `little`, `eclipse`）
        if letters.hasSuffix("e") {
            let secondLast = chars[chars.count - 2]
            if letters.hasSuffix("le") && chars.count >= 3 && !vowels.contains(chars[chars.count - 3]) {
                // `angle` / `circle` 保留 `-le` 音节
            } else if secondLast != "e" && count > 1 {
                count -= 1
            }
        }

        // 常见非独立音节的 `-ed` / `-es` 词尾修正（仅当不接在 t/d 或擦音后）
        if letters.hasSuffix("ed") && chars.count >= 4 {
            let stemLast = chars[chars.count - 3]
            if stemLast != "t" && stemLast != "d" && count > 1 && !vowels.contains(stemLast) {
                count -= 1
            }
        }
        if letters.hasSuffix("es") && chars.count >= 4 {
            let stemLast = chars[chars.count - 3]
            let prevTwo = String(chars[(chars.count - 4)..<(chars.count - 2)])
            if !["s", "x", "z"].contains(stemLast) && !["ch", "sh"].contains(prevTwo) && count > 1 && !vowels.contains(stemLast) {
                count -= 1
            }
        }

        return max(1, count)
    }

    /// 【业务意图】：生成轻量且对物理术语无破坏性的词汇词干，用于概念同义聚类检索。
    /// 【边界条件】：先经过精确词形还原，再剥离常见派生词缀（`-tion`, `-ness`, `-ment`, `-ity`）。
    /// 【副作用说明】：纯函数。
    public func stemWord(_ word: String) -> String {
        let lemma = lemmatizeWord(word)
        guard lemma.count > 5 else { return lemma }
        let suffixRules: [(String, String)] = [
            ("ization", "ize"),
            ("ational", "ate"),
            ("fulness", "ful"),
            ("iveness", "ive"),
            ("alities", "al"),
            ("ability", "able"),
            ("ibility", "ible"),
            ("ically", "ic"),
            ("ations", "ate"),
            ("ation", "ate"),
            ("ition", "ite"),
            ("ment", ""),
            ("ness", ""),
            ("less", ""),
            ("ity", "")
        ]
        for (suffix, replacement) in suffixRules where lemma.hasSuffix(suffix) {
            let baseLen = lemma.count - suffix.count
            if baseLen >= 4 {
                return String(lemma.dropLast(suffix.count)) + replacement
            }
        }
        return lemma
    }

    // MARK: - 内部字符偏移与分词管线

    /// 【职责说明】：保存原字符串索引、UTF-16 码元偏移和字符序列的同步查找映射表。
    /// 【设计模式】：内部索引映射结构（Index Map DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct CharacterIndexMap {
        let stringIndices: [String.Index]
        let charToUTF16: [Int]
        let characters: [Character]
    }

    /// 【职责说明】：承载初步切分出的原始词汇或句子表层片段及其精确双索引范围。
    /// 【设计模式】：内部切片值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct RawSpan {
        let surface: String
        let charRange: Range<Int>
        let utf16Range: Range<Int>
    }

    /// 【职责说明】：暂存可选系统 `NLTagger` 提供的补充词元与词性参考提示。
    /// 【设计模式】：内部辅助提示载体。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct OptionalNLHint {
        let lemma: String?
        let pos: HeuristicPartOfSpeech?
    }

    private func buildCharacterIndexMap(for text: String) -> CharacterIndexMap {
        let estimated = text.count
        var indices: [String.Index] = []
        var utf16Offsets: [Int] = []
        var chars: [Character] = []
        indices.reserveCapacity(estimated + 1)
        utf16Offsets.reserveCapacity(estimated + 1)
        chars.reserveCapacity(estimated)

        var currentIndex = text.startIndex
        var currentUTF16 = 0
        while currentIndex < text.endIndex {
            let ch = text[currentIndex]
            indices.append(currentIndex)
            utf16Offsets.append(currentUTF16)
            chars.append(ch)
            currentUTF16 += ch.utf16.count
            currentIndex = text.index(after: currentIndex)
        }
        indices.append(text.endIndex)
        utf16Offsets.append(currentUTF16)
        return CharacterIndexMap(stringIndices: indices, charToUTF16: utf16Offsets, characters: chars)
    }

    private func sliceString(_ text: String, charRange: Range<Int>, indexMap: CharacterIndexMap) -> String {
        guard charRange.lowerBound >= 0,
              charRange.upperBound <= indexMap.characters.count,
              charRange.lowerBound < charRange.upperBound else {
            return ""
        }
        let s = indexMap.stringIndices[charRange.lowerBound]
        let e = indexMap.stringIndices[charRange.upperBound]
        return String(text[s..<e])
    }

    private func trimmedCharacterRange(of text: String, indexMap: CharacterIndexMap) -> Range<Int> {
        var low = 0
        var high = indexMap.characters.count
        while low < high && isWhitespaceOrNewline(indexMap.characters[low]) {
            low += 1
        }
        while high > low && isWhitespaceOrNewline(indexMap.characters[high - 1]) {
            high -= 1
        }
        return low..<high
    }

    private func extractRawWordSpans(from text: String, indexMap: CharacterIndexMap) -> [RawSpan] {
        let chars = indexMap.characters
        let count = chars.count
        var spans: [RawSpan] = []
        var i = 0

        while i < count {
            if !isTokenInteriorStart(chars[i]) {
                i += 1
                continue
            }

            let start = i
            i += 1
            while i < count {
                let ch = chars[i]
                if isAlphaNumericOrGreek(ch) {
                    i += 1
                    continue
                }
                // 允许词内撇号（`don't`, `earth's`）、词内连字符（`vis-viva`, `semi-major`），但排除双连字符 `--` 与破折号
                if (ch == "'" || ch == "’" || ch == "-") && i + 1 < count && isAlphaNumericOrGreek(chars[i + 1]) {
                    if ch == "-" && chars[i - 1] == "-" {
                        break
                    }
                    i += 1
                    continue
                }
                // 允许数值小数点或斜杠比例（`23.4`, `1/r^2` 拆或保数字小数）
                if ch == "." && i > start && chars[i - 1].isNumber && i + 1 < count && chars[i + 1].isNumber {
                    i += 1
                    continue
                }
                break
            }

            // 清除尾部意外附带的标点符号
            var end = i
            while end > start && !isValidTokenEdge(chars[end - 1]) {
                end -= 1
            }

            if end > start {
                let surface = sliceString(text, charRange: start..<end, indexMap: indexMap)
                let utf16Range = indexMap.charToUTF16[start]..<indexMap.charToUTF16[end]
                spans.append(RawSpan(surface: surface, charRange: start..<end, utf16Range: utf16Range))
            }
        }
        return spans
    }

    private func segmentSentences(
        from text: String,
        rawWords: [RawSpan],
        indexMap: CharacterIndexMap
    ) -> [RawSpan] {
        let chars = indexMap.characters
        let count = chars.count
        var sentences: [RawSpan] = []
        var sentenceStart = 0
        var i = 0

        func emitSentence(upTo endBoundary: Int) {
            var low = sentenceStart
            var high = endBoundary
            while low < high && isWhitespaceOrNewline(chars[low]) { low += 1 }
            while high > low && isWhitespaceOrNewline(chars[high - 1]) { high -= 1 }
            if high > low {
                let surface = sliceString(text, charRange: low..<high, indexMap: indexMap)
                if !surface.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    let utf16 = indexMap.charToUTF16[low]..<indexMap.charToUTF16[high]
                    sentences.append(RawSpan(surface: surface, charRange: low..<high, utf16Range: utf16))
                }
            }
            sentenceStart = endBoundary
        }

        while i < count {
            let ch = chars[i]
            if ch == "\n" || ch == "\r" {
                // 换行分段作为自然句子终结（忽略空行）
                emitSentence(upTo: i)
                sentenceStart = i + 1
                i += 1
                continue
            }

            if ch == "!" || ch == "?" {
                var end = i + 1
                while end < count && (chars[end] == "!" || chars[end] == "?" || chars[end] == "\"" || chars[end] == "”" || chars[end] == ")") {
                    end += 1
                }
                emitSentence(upTo: end)
                i = end
                continue
            }

            if ch == "." {
                if isDecimalPoint(at: i, chars: chars) || isAbbreviationDot(at: i, text: text, indexMap: indexMap, rawWords: rawWords) {
                    i += 1
                    continue
                }
                // 忽略 `...` 省略号内部的点，停在最后一个点之后
                if i + 1 < count && chars[i + 1] == "." {
                    var dotsEnd = i + 1
                    while dotsEnd < count && chars[dotsEnd] == "." { dotsEnd += 1 }
                    // 若省略号紧接小写字母，则不切断句子
                    var nextNonSpace = dotsEnd
                    while nextNonSpace < count && chars[nextNonSpace] == " " { nextNonSpace += 1 }
                    if nextNonSpace < count && chars[nextNonSpace].isLowercase {
                        i = dotsEnd
                        continue
                    }
                    emitSentence(upTo: dotsEnd)
                    i = dotsEnd
                    continue
                }

                var end = i + 1
                while end < count && (chars[end] == "\"" || chars[end] == "”" || chars[end] == ")") {
                    end += 1
                }
                emitSentence(upTo: end)
                i = end
                continue
            }
            i += 1
        }

        if sentenceStart < count {
            emitSentence(upTo: count)
        }
        return sentences
    }

    private func isDecimalPoint(at index: Int, chars: [Character]) -> Bool {
        guard index > 0 && index + 1 < chars.count else { return false }
        return chars[index - 1].isNumber && chars[index + 1].isNumber
    }

    private func isAbbreviationDot(
        at dotIndex: Int,
        text: String,
        indexMap: CharacterIndexMap,
        rawWords: [RawSpan]
    ) -> Bool {
        let chars = indexMap.characters
        // 检查形如 `e.g.` 或 `i.e.` 的点隔缩写
        if dotIndex >= 3 && chars[dotIndex - 2] == "." {
            let pair = String([chars[dotIndex - 3], chars[dotIndex - 2], chars[dotIndex - 1], chars[dotIndex]]).lowercased()
            if pair == "e.g." || pair == "i.e." || pair == "a.m." || pair == "p.m." || pair == "u.s." {
                return true
            }
        }
        if dotIndex + 2 < chars.count && chars[dotIndex + 2] == "." {
            let pair = String([chars[max(0, dotIndex - 1)], chars[dotIndex], chars[dotIndex + 1], chars[dotIndex + 2]]).lowercased()
            if pair == "e.g." || pair == "i.e." {
                return true
            }
        }
        // 查找紧贴句号左侧的词
        if let prevWord = rawWords.last(where: { $0.charRange.upperBound == dotIndex }) {
            let lower = prevWord.surface.lowercased()
            if Self.abbreviations.contains(lower) {
                return true
            }
        }
        return false
    }

    private func queryOptionalNLHints(
        for text: String,
        env: MorphologyEnvironmentStatus
    ) -> [Int: OptionalNLHint] {
        guard env.systemNLLemmaAvailable || env.systemNLPartOfSpeechAvailable else {
            return [:]
        }
        var schemes: [NLTagScheme] = []
        if env.systemNLLemmaAvailable { schemes.append(.lemma) }
        if env.systemNLPartOfSpeechAvailable { schemes.append(.lexicalClass) }
        let tagger = NLTagger(tagSchemes: schemes)
        tagger.string = text

        var hints: [Int: OptionalNLHint] = [:]
        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .word,
            scheme: schemes.first ?? .tokenType,
            options: [.omitWhitespace, .omitPunctuation]
        ) { _, range in
            let charOffset = text.distance(from: text.startIndex, to: range.lowerBound)
            let lemmaTag = env.systemNLLemmaAvailable ? tagger.tag(at: range.lowerBound, unit: .word, scheme: .lemma).0?.rawValue : nil
            let posTag = env.systemNLPartOfSpeechAvailable ? tagger.tag(at: range.lowerBound, unit: .word, scheme: .lexicalClass).0 : nil
            let mappedPOS: HeuristicPartOfSpeech? = {
                switch posTag {
                case .noun: return .noun
                case .verb: return .verb
                case .adjective: return .adjective
                case .adverb: return .adverb
                case .preposition: return .preposition
                case .conjunction: return .conjunction
                case .pronoun: return .pronoun
                case .determiner: return .determiner
                case .number: return .number
                default: return nil
                }
            }()
            hints[charOffset] = OptionalNLHint(lemma: lemmaTag, pos: mappedPOS)
            return true
        }
        return hints
    }

    // MARK: - 确定性词形还原与词性规则

    private func lemmatizeSingleWord(_ word: String) -> String {
        if let irregular = Self.irregularLemmaMap[word] {
            return irregular
        }
        if Self.canonicalInvariantWords.contains(word) {
            return word
        }
        if word.count <= 3 {
            return word
        }

        // 1. 副词 `-ily`, `-bly`, `-ically`, `-ly`
        if word.hasSuffix("ically") && word.count > 7 {
            return String(word.dropLast(4))
        }
        if word.hasSuffix("ily") && word.count > 4 {
            return String(word.dropLast(3)) + "y"
        }
        if word.hasSuffix("bly") && word.count > 4 {
            return String(word.dropLast(1)) + "e"
        }
        if word.hasSuffix("ly") && word.count > 4 && !Self.nonAdverbLYWords.contains(word) {
            let trimmed = String(word.dropLast(2))
            if Self.knownAdjectiveOrNounRoots.contains(trimmed) {
                return trimmed
            }
            if trimmed.hasSuffix("l") && Self.knownAdjectiveOrNounRoots.contains(trimmed + "l") {
                return trimmed + "l"
            }
        }

        // 2. 复数/三单 `-ies` -> `-y`（排除如 `series`, `species`）
        if word.hasSuffix("ies") && word.count > 4 && word != "series" && word != "species" {
            let base = String(word.dropLast(3)) + "y"
            return base
        }

        // 3. 过去式 `-ied` -> `-y`
        if word.hasSuffix("ied") && word.count > 4 {
            return String(word.dropLast(3)) + "y"
        }

        // 4. `-ves` -> `-f` / `-fe`
        if word.hasSuffix("ves") && word.count > 4 {
            let fBase = String(word.dropLast(3)) + "f"
            if Self.fEndingNouns.contains(fBase) { return fBase }
            let feBase = String(word.dropLast(3)) + "fe"
            if Self.fEndingNouns.contains(feBase) { return feBase }
        }

        // 5. 现在分词 `-ing`
        if word.hasSuffix("ing") && word.count > 5 {
            let base = String(word.dropLast(3))
            if let resolved = resolveVerbStemAfterDroppingSuffix(base, originalWord: word) {
                return resolved
            }
        }

        // 6. 过去式 `-ed`
        if word.hasSuffix("ed") && word.count > 4 {
            let base = String(word.dropLast(2))
            let baseWithE = String(word.dropLast(1))
            if Self.silentEVerbAndNounRoots.contains(baseWithE) {
                return baseWithE
            }
            if let resolved = resolveVerbStemAfterDroppingSuffix(base, originalWord: word) {
                return resolved
            }
        }

        // 7. 规则复数与动词三单 `-es` / `-s`
        if word.hasSuffix("ses") || word.hasSuffix("xes") || word.hasSuffix("zes") || word.hasSuffix("ches") || word.hasSuffix("shes") {
            let droppedES = String(word.dropLast(2))
            if Self.silentEVerbAndNounRoots.contains(droppedES + "e") {
                return droppedES + "e"
            }
            if word.hasSuffix("sses") {
                return String(word.dropLast(2))
            }
            if word.hasSuffix("ses") {
                // `eclipses` -> `eclipse`, `lenses` -> `lens`, `ellipses` -> `ellipse`, `pulses` -> `pulse`
                let dropS = String(word.dropLast(1))
                if Self.silentEVerbAndNounRoots.contains(dropS) {
                    return dropS
                }
                if Self.canonicalInvariantWords.contains(droppedES) || droppedES.hasSuffix("lens") {
                    return droppedES
                }
                return dropS
            }
            return droppedES
        }

        if word.hasSuffix("s") && !word.hasSuffix("ss") && !word.hasSuffix("us") && !word.hasSuffix("is") && !word.hasSuffix("ics") {
            let dropS = String(word.dropLast(1))
            if let irregularBase = Self.irregularLemmaMap[dropS] {
                return irregularBase
            }
            if !Self.nonPluralSEndingWords.contains(word) {
                return dropS
            }
        }

        return word
    }

    private func resolveVerbStemAfterDroppingSuffix(_ base: String, originalWord: String) -> String? {
        // 先检查是否为以不发音 `-e` 结尾的已知科学/动作词根（如 `accelerating -> accelerate`, `curving -> curve`, `eclipsing -> eclipse`）
        let withSilentE = base + "e"
        if Self.silentEVerbAndNounRoots.contains(withSilentE) {
            return withSilentE
        }
        if Self.canonicalVerbAndPhysicsRoots.contains(base) {
            return base
        }

        // 检查双写辅音收缩（如 `spinning -> spin`, `dropping -> drop`, `stopping -> stop`），排除本来就双写结尾的词（`falling -> fall`, `pulling -> pull`, `passing -> pass`）
        if base.count >= 4 {
            let chars = Array(base)
            let last = chars[chars.count - 1]
            let secondLast = chars[chars.count - 2]
            if last == secondLast && !["l", "s", "z", "f"].contains(String(last)) {
                let singleConsonant = String(base.dropLast(1))
                if Self.doublingConsonantRoots.contains(singleConsonant) || singleConsonant.count >= 3 {
                    return singleConsonant
                }
            }
        }

        // 检查 `-y` 还原 (`lying -> lie`, `tying -> tie`)
        if base.hasSuffix("y") && base.count <= 3 {
            let ieCandidate = String(base.dropLast(1)) + "ie"
            if Self.silentEVerbAndNounRoots.contains(ieCandidate) {
                return ieCandidate
            }
        }

        // 若音节模版高度符合 `C + singleVowel + singleConsonant` (例如 `make`, `take`, `move`, `bend` vs `pull`)
        if shouldRestoreSilentE(forStem: base) && !Self.nonSilentEVowelConsonantRoots.contains(base) {
            return withSilentE
        }

        if base.count >= 3 {
            return base
        }
        return originalWord
    }

    private func shouldRestoreSilentE(forStem stem: String) -> Bool {
        let chars = Array(stem)
        guard chars.count >= 3 && chars.count <= 7 else { return false }
        let vowels: Set<Character> = ["a", "e", "i", "o", "u"]
        let last = chars[chars.count - 1]
        let prev = chars[chars.count - 2]
        let prev2 = chars[chars.count - 3]
        // 模式：`辅音 + 单元音 + 单辅音`（且末辅音不是 w, x, y, k, n 在双音节非重读结尾如 `orbit`, `focus`）
        if !vowels.contains(last) && vowels.contains(prev) && !vowels.contains(prev2) {
            if ["c", "g", "v", "z"].contains(last) {
                return true
            }
            if ["t", "d", "k", "m", "n", "p", "r", "s"].contains(last) && chars.count <= 4 {
                return !["bend", "pull", "push", "spin", "stop", "drop", "plan", "trap", "step", "slit", "set", "get", "put", "cut", "let", "run", "sit", "hit", "fit", "hot", "wet", "dim"].contains(stem)
            }
        }
        if stem.hasSuffix("at") || stem.hasSuffix("iz") || stem.hasSuffix("ut") || stem.hasSuffix("uc") {
            return true
        }
        return false
    }

    private func classifyPartOfSpeech(
        normalized: String,
        lemma: String,
        tokenIndexInSentence: Int,
        nlHint: HeuristicPartOfSpeech?
    ) -> HeuristicPartOfSpeech {
        if Self.numberPatternMatches(normalized) { return .number }
        if Self.symbolSet.contains(normalized) { return .symbol }
        if Self.conjunctionSet.contains(normalized) { return .conjunction }
        if Self.determinerSet.contains(normalized) { return .determiner }
        if Self.pronounSet.contains(normalized) { return .pronoun }
        if Self.prepositionSet.contains(normalized) { return .preposition }
        if Self.knownAdverbSet.contains(normalized) || (normalized.hasSuffix("ly") && normalized.count > 4 && !Self.nonAdverbLYWords.contains(normalized)) {
            return .adverb
        }
        if Self.knownVerbSet.contains(normalized) || Self.knownVerbSet.contains(lemma) {
            return .verb
        }
        if Self.knownAdjectiveSet.contains(normalized) || Self.knownAdjectiveSet.contains(lemma) {
            return .adjective
        }
        if normalized.hasSuffix("ing") || normalized.hasSuffix("ed") {
            return tokenIndexInSentence == 0 ? .adjective : .verb
        }
        if normalized.hasSuffix("tion") || normalized.hasSuffix("sion") || normalized.hasSuffix("ity") || normalized.hasSuffix("ment") || normalized.hasSuffix("ness") {
            return .noun
        }
        if normalized.hasSuffix("al") || normalized.hasSuffix("ic") || normalized.hasSuffix("ous") || normalized.hasSuffix("ive") || normalized.hasSuffix("er") && Self.comparativeAdjectives.contains(normalized) {
            return .adjective
        }
        if let nlHint, nlHint != .unknown {
            return nlHint
        }
        return .noun
    }

    private func normalizeWordSurface(_ token: String) -> String {
        let trimmed = token.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters.subtracting(CharacterSet(charactersIn: "-'’"))))
        return trimmed.lowercased()
    }

    private func extractHyphenSubComponents(_ normalized: String) -> [String] {
        guard normalized.contains("-") else { return [] }
        return normalized
            .split(separator: "-")
            .map { lemmatizeSingleWord(String($0)) }
            .filter { !$0.isEmpty }
    }

    private func isTokenInteriorStart(_ ch: Character) -> Bool {
        isAlphaNumericOrGreek(ch)
    }

    private func isAlphaNumericOrGreek(_ ch: Character) -> Bool {
        if ch.isLetter || ch.isNumber { return true }
        return ch == "Δ" || ch == "λ" || ch == "μ" || ch == "θ" || ch == "π"
    }

    private func isValidTokenEdge(_ ch: Character) -> Bool {
        isAlphaNumericOrGreek(ch) || ch == "%" || ch == "°"
    }

    private func isWhitespaceOrNewline(_ ch: Character) -> Bool {
        ch.isWhitespace || ch.isNewline
    }

    private static func numberPatternMatches(_ word: String) -> Bool {
        var sawDigit = false
        for ch in word {
            if ch.isNumber {
                sawDigit = true
            } else if !".-%°/".contains(ch) {
                return false
            }
        }
        return sawDigit
    }

    // MARK: - 确定性词典与停用词表

    private static let abbreviations: Set<String> = [
        "e.g", "i.e", "vs", "approx", "fig", "eq", "dr", "prof", "mr", "ms", "km", "au", "deg", "sec", "min", "hr"
    ]

    private static let symbolSet: Set<String> = ["Δv", "δv", "λ", "μ", "θ", "π", "vd", "rms"]

    private static let stopwordSet: Set<String> = [
        "a", "an", "the", "and", "or", "but", "if", "then", "than", "of", "in", "on", "at", "to", "for",
        "from", "by", "with", "about", "as", "into", "through", "during", "before", "after", "above",
        "below", "between", "under", "is", "am", "are", "was", "were", "be", "been", "being", "have",
        "has", "had", "do", "does", "did", "will", "would", "shall", "should", "can", "could", "may",
        "might", "must", "it", "its", "they", "them", "their", "this", "that", "these", "those", "which",
        "who", "whom", "what", "where", "when", "why", "how", "there", "here", "all", "any", "both",
        "each", "more", "most", "other", "some", "such", "no", "nor", "not", "only", "own", "same",
        "so", "too", "very", "just", "also", "up", "out", "off", "over", "while"
    ]

    private static let conjunctionSet: Set<String> = [
        "because", "since", "therefore", "thus", "hence", "consequently", "so", "and", "or", "but",
        "yet", "for", "nor", "although", "though", "while", "whereas", "unless", "until", "when",
        "whenever", "if", "whether"
    ]

    private static let determinerSet: Set<String> = [
        "a", "an", "the", "this", "that", "these", "those", "every", "each", "some", "any", "no",
        "both", "half", "all", "another", "much", "many", "several"
    ]

    private static let pronounSet: Set<String> = [
        "i", "you", "he", "she", "it", "we", "they", "me", "him", "her", "us", "them", "itself",
        "themselves", "which", "who", "whom", "whose", "something", "anything", "nothing", "everything"
    ]

    private static let prepositionSet: Set<String> = [
        "in", "on", "at", "by", "for", "with", "about", "against", "between", "into", "through",
        "during", "before", "after", "above", "below", "to", "from", "up", "down", "over", "under",
        "toward", "towards", "across", "around", "near", "past", "away", "beyond", "along", "per"
    ]

    private static let knownAdverbSet: Set<String> = [
        "faster", "slower", "closer", "farther", "further", "inward", "outward", "forward", "backward",
        "slightly", "directly", "steeply", "tangentially", "radially", "proportionally", "inversely",
        "strongly", "weakly", "equally", "simultaneously", "gradually", "rapidly", "briefly", "always",
        "never", "often", "sometimes", "almost", "nearly", "instead", "more", "less", "most", "least"
    ]

    private static let nonAdverbLYWords: Set<String> = [
        "only", "early", "daily", "fly", "sky", "supply", "apply", "rely", "reply", "multiply",
        "family", "anomaly", "jelly", "belly", "rally", "ally", "bully", "holy", "silly", "ugly"
    ]

    private static let nonPluralSEndingWords: Set<String> = [
        "always", "perhaps", "towards", "backwards", "forwards", "besides", "sometimes", "lens",
        "mass", "glass", "less", "across", "loss", "focus", "radius", "apsis", "periapsis",
        "apoapsis", "axis", "basis", "analysis", "cosmos", "chaos", "optics", "physics",
        "mechanics", "dynamics", "astrophysics", "astrodynamics", "geometry", "ephemeris", "versus"
    ]

    private static let fEndingNouns: Set<String> = ["half", "leaf", "shelf", "self", "knife", "life", "wife"]

    private static let canonicalInvariantWords: Set<String> = [
        "periapsis", "apoapsis", "apsis", "axis", "radius", "focus", "eclipse", "ellipse",
        "lens", "optics", "physics", "dynamics", "mechanics", "cosmos", "mass", "glass",
        "parallax", "equinox", "solstice", "syzygy", "analemma", "umbra", "penumbra", "antumbra",
        "coma", "caustic", "strehl", "abbe", "snell", "kepler", "newton", "oberth", "hohmann",
        "sellmeier", "vis-viva", "delta-v", "retrograde", "prograde", "sidereal", "obliquity",
        "ecliptic", "eccentricity", "barycenter", "zenith", "nadir", "azimuth", "meridian"
    ]

    private static let irregularLemmaMap: [String: String] = [
        // 天文与光学拉丁/希腊不规则复数
        "foci": "focus", "focuses": "focus", "focusses": "focus",
        "radii": "radius", "radiuses": "radius",
        "axes": "axis",
        "ellipses": "ellipse",
        "eclipses": "eclipse",
        "apses": "apsis",
        "periapses": "periapsis",
        "apoapses": "apoapsis",
        "apogees": "apogee",
        "perigees": "perigee",
        "perihelia": "perihelion",
        "aphelia": "aphelion",
        "phenomena": "phenomenon",
        "spectra": "spectrum",
        "media": "medium",
        "criteria": "criterion",
        "indices": "index",
        "indexes": "index",
        "vertices": "vertex",
        "vortices": "vortex",
        "matrices": "matrix",
        "umbrae": "umbra",
        "penumbrae": "penumbra",
        "antumbrae": "antumbra",
        "nebulae": "nebula",
        "coronae": "corona",
        "novae": "nova",
        "equinoxes": "equinox",
        "solstices": "solstice",
        "syzygies": "syzygy",
        "parallaxes": "parallax",
        "lenses": "lens",
        "glasses": "glass",
        "haloes": "halo",
        "halos": "halo",
        "orbits": "orbit",
        "energies": "energy",
        "velocities": "velocity",
        "rays": "ray",
        "quantities": "quantity",
        "frequencies": "frequency",
        "intensities": "intensity",
        "eccentricities": "eccentricity",
        "obliquities": "obliquity",
        "trajectories": "trajectory",
        "gravities": "gravity",
        "masses": "mass",
        "mirrors": "mirror",
        "prisms": "prism",
        "waves": "wave",
        "bulges": "bulge",
        "tides": "tide",
        "seasons": "season",
        "shadows": "shadow",
        "areas": "area",
        "ratios": "ratio",
        "angles": "angle",
        "colors": "color",
        "colours": "color",
        "wavelengths": "wavelength",
        "aberrations": "aberration",

        // 不规则动词变位
        "bent": "bend", "bends": "bend", "bending": "bend",
        "fell": "fall", "fallen": "fall", "falls": "fall", "falling": "fall",
        "sped": "speed", "speeds": "speed", "speeding": "speed",
        "spun": "spin", "spins": "spin", "spinning": "spin",
        "swung": "swing", "swings": "swing", "swinging": "swing",
        "flew": "fly", "flown": "fly", "flies": "fly", "flying": "fly",
        "rose": "rise", "risen": "rise", "rises": "rise", "rising": "rise",
        "set": "set", "sets": "set", "setting": "set",
        "shone": "shine", "shines": "shine", "shining": "shine",
        "struck": "strike", "strikes": "strike", "striking": "strike",
        "split": "split", "splits": "split", "splitting": "split",
        "spread": "spread", "spreads": "spread", "spreading": "spread",
        "lost": "lose", "loses": "lose", "losing": "lose",
        "won": "win", "wins": "win", "winning": "win",
        "grew": "grow", "grown": "grow", "grows": "grow", "growing": "grow",
        "shrank": "shrink", "shrunk": "shrink", "shrinks": "shrink", "shrinking": "shrink",
        "held": "hold", "holds": "hold", "holding": "hold",
        "kept": "keep", "keeps": "keep", "keeping": "keep",
        "brought": "bring", "brings": "bring", "bringing": "bring",
        "led": "lead", "leads": "lead", "leading": "lead",
        "made": "make", "makes": "make", "making": "make",
        "took": "take", "taken": "take", "takes": "take", "taking": "take",
        "gave": "give", "given": "give", "gives": "give", "giving": "give",
        "got": "get", "gotten": "get", "gets": "get", "getting": "get",
        "became": "become", "becomes": "become", "becoming": "become",
        "came": "come", "comes": "come", "coming": "come",
        "went": "go", "gone": "go", "goes": "go", "going": "go",
        "is": "be", "am": "be", "are": "be", "was": "be", "were": "be", "been": "be", "being": "be",
        "has": "have", "had": "have", "having": "have",
        "does": "do", "did": "do", "done": "do", "doing": "do",
        "could": "can", "would": "will", "should": "shall",
        "saw": "see", "seen": "see", "sees": "see", "seeing": "see",
        "drew": "draw", "drawn": "draw", "draws": "draw", "drawing": "draw",
        "threw": "throw", "thrown": "throw", "throws": "throw", "throwing": "throw",
        "sent": "send", "sends": "send", "sending": "send",
        "meant": "mean", "means": "mean", "meaning": "mean",
        "caught": "catch", "catches": "catch", "catching": "catch",
        "taught": "teach", "teaches": "teach", "teaching": "teach",
        "found": "find", "finds": "find", "finding": "find",
        "felt": "feel", "feels": "feel", "feeling": "feel",
        "left": "leave", "leaves": "leave", "leaving": "leave",
        "kept-out": "keep-out",

        // 常见物理规则词明确映射，避免词干回退误判
        "accelerates": "accelerate", "accelerated": "accelerate", "accelerating": "accelerate",
        "decelerates": "decelerate", "decelerated": "decelerate", "decelerating": "decelerate",
        "pulls": "pull", "pulled": "pull", "pulling": "pull",
        "pushes": "push", "pushed": "push", "pushing": "push",
        "refracts": "refract", "refracted": "refract", "refracting": "refract",
        "reflects": "reflect", "reflected": "reflect", "reflecting": "reflect",
        "diffracts": "diffract", "diffracted": "diffract", "diffracting": "diffract",
        "disperses": "disperse", "dispersed": "disperse", "dispersing": "disperse",
        "converges": "converge", "converged": "converge", "converging": "converge",
        "diverges": "diverge", "diverged": "diverge", "diverging": "diverge",
        "orbited": "orbit", "orbiting": "orbit",
        "rotates": "rotate", "rotated": "rotate", "rotating": "rotate",
        "revolves": "revolve", "revolved": "revolve", "revolving": "revolve",
        "tilts": "tilt", "tilted": "tilt", "tilting": "tilt",
        "cancels": "cancel", "canceled": "cancel", "cancelled": "cancel", "canceling": "cancel", "cancelling": "cancel",
        "transfers": "transfer", "transferred": "transfer", "transferring": "transfer",
        "escapes": "escape", "escaped": "escape", "escaping": "escape",
        "stretches": "stretch", "stretched": "stretch", "stretching": "stretch",
        "curves": "curve", "curved": "curve", "curving": "curve",
        "increases": "increase", "increased": "increase", "increasing": "increase",
        "decreases": "decrease", "decreased": "decrease", "decreasing": "decrease",
        "changes": "change", "changed": "change", "changing": "change",
        "moves": "move", "moved": "move", "moving": "move",
        "causes": "cause", "caused": "cause", "causing": "cause",
        "trades": "trade", "traded": "trade", "trading": "trade",
        "aligns": "align", "aligned": "align", "aligning": "align",
        "blocks": "block", "blocked": "block", "blocking": "block",
        "overtakes": "overtake", "overtook": "overtake", "overtaken": "overtake", "overtaking": "overtake",
        "laps": "lap", "lapped": "lap", "lapping": "lap"
    ]

    private static let silentEVerbAndNounRoots: Set<String> = [
        "accelerate", "decelerate", "disperse", "converge", "diverge", "eclipse", "rotate",
        "revolve", "escape", "curve", "increase", "decrease", "change", "move", "cause",
        "trade", "create", "produce", "drive", "force", "balance", "reduce", "define",
        "require", "graze", "shine", "collide", "combine", "divide", "separate", "shape",
        "lose", "share", "save", "waste", "make", "take", "give", "come", "rise", "slide",
        "measure", "observe", "compare", "compute", "simulate", "analyze", "lie", "tie",
        "pulse", "ellipse", "phase", "angle", "plane", "cone", "wave", "tide", "distance"
    ]

    private static let canonicalVerbAndPhysicsRoots: Set<String> = [
        "orbit", "focus", "refract", "reflect", "diffract", "pull", "push", "bend", "tilt",
        "stretch", "squash", "align", "block", "cover", "sweep", "swing", "drop", "slow",
        "speed", "burn", "boost", "climb", "fall", "pass", "lap", "transfer", "cancel",
        "spread", "collect", "gather", "focus", "magnify", "resolve", "scatter", "absorb",
        "attract", "travel", "enter", "exit", "hit", "strike", "reach", "point", "lean",
        "aim", "shift", "drift", "cross", "match", "equal", "sum", "add", "subtract", "double",
        "halve", "shrink", "grow", "expand", "contract", "depend", "determine", "govern"
    ]

    private static let nonSilentEVowelConsonantRoots: Set<String> = [
        "orbit", "focus", "limit", "visit", "enter", "travel", "cancel", "offer", "cover",
        "happen", "listen", "open", "fasten", "weaken", "darken", "brighten", "shorten",
        "lengthen", "broaden", "strengthen", "alter", "gather", "scatter", "deliver"
    ]

    private static let doublingConsonantRoots: Set<String> = [
        "spin", "drop", "stop", "plan", "trap", "step", "lap", "slip", "skip", "clip",
        "wrap", "snap", "drag", "lag", "tip", "dip", "dim", "thin", "span", "sum", "cut", "set"
    ]

    private static let knownAdjectiveOrNounRoots: Set<String> = [
        "direct", "steep", "equal", "inverse", "proportional", "radial", "tangential",
        "elliptical", "circular", "parabolic", "hyperbolic", "slight", "rapid", "gradual",
        "strong", "weak", "exact", "near", "close", "high", "low", "wide", "narrow",
        "short", "long", "heavy", "light", "clear", "simple", "natural", "physical",
        "total", "partial", "annular", "spherical", "chromatic", "optical", "axial",
        "mutual", "net", "effective", "apparent", "true", "constant", "consistent", "basic",
        "magic", "essential", "actual", "relative", "continuous", "sharp", "blurry", "tight"
    ]

    private static let knownVerbSet: Set<String> = canonicalVerbAndPhysicsRoots.union(silentEVerbAndNounRoots).union([
        "is", "be", "have", "do", "go", "keep", "hold", "bring", "lead", "find", "feel",
        "seem", "appear", "stay", "remain", "become", "mean", "show", "explain", "describe",
        "happen", "occur", "exist", "work", "act", "vary", "carry", "multiply", "allow", "prevent"
    ])

    private static let knownAdjectiveSet: Set<String> = knownAdjectiveOrNounRoots.union([
        "fast", "faster", "fastest", "slow", "slower", "slowest", "closer", "closest",
        "farther", "farthest", "further", "furthest", "higher", "highest", "lower", "lowest",
        "larger", "largest", "smaller", "smallest", "greater", "greatest", "lesser",
        "deeper", "deepest", "steep", "steeper", "steepest", "red", "blue", "violet", "green",
        "bright", "dark", "cold", "warm", "hot", "tilted", "curved", "flat", "straight",
        "perpendicular", "parallel", "opposite", "same", "different", "differential", "retrograde", "prograde"
    ])

    private static let comparativeAdjectives: Set<String> = [
        "faster", "slower", "closer", "farther", "further", "higher", "lower", "larger", "smaller",
        "greater", "longer", "shorter", "wider", "narrower", "stronger", "weaker", "deeper", "steeper",
        "brighter", "darker", "warmer", "cooler", "sharper", "blurrier", "tighter", "looser", "heavier", "lighter"
    ]

    private static let syllableOverrides: [String: Int] = [
        "apsis": 2, "periapsis": 4, "apoapsis": 4, "perigee": 3, "apogee": 3,
        "perihelion": 5, "aphelion": 4, "eccentricity": 5, "obliquity": 4,
        "eclipse": 2, "ellipse": 2, "optics": 2, "area": 3, "ratio": 3,
        "radial": 3, "sidereal": 4, "analemma": 4, "umbra": 2, "penumbra": 3,
        "antumbra": 3, "syzygy": 3, "caustic": 2, "aberration": 4, "chromatic": 3,
        "spherical": 3, "diffraction": 3, "refraction": 3, "reflection": 3,
        "dispersion": 3, "parabolic": 4, "hyperbolic": 4, "heliocentric": 5,
        "retrograde": 3, "azimuth": 3, "celestial": 3, "meridian": 4,
        "declination": 4, "equinox": 3, "solstice": 2, "ephemeris": 4,
        "velocity": 4, "acceleration": 5, "gravity": 3, "gravitational": 5,
        "momentum": 3, "angular": 3, "mechanical": 4, "differential": 4,
        "wavelength": 2, "aperture": 3, "telescope": 3, "eyepiece": 2,
        "magnification": 5, "resolution": 4, "interference": 4, "stereographic": 5,
        "orthographic": 4, "geostationary": 5, "geosynchronous": 4, "tsiolkovsky": 4,
        "sellmeier": 3, "vis-viva": 3, "abbe": 2, "strehl": 1, "airy": 2,
        "hohmann": 2, "oberth": 2, "keplerian": 4, "circumpolar": 4,
        "insolation": 4, "libration": 3, "annularity": 5, "totality": 4,
        "achromatic": 4, "apochromatic": 5, "paraxial": 4, "astigmatism": 4
    ]
}
