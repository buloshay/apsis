import Foundation

/// 【职责说明】：标识费曼教学法五阶段掌握流转的各个确定性里程碑。
/// 【设计模式】：有序流程阶段枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum FeynmanStageKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 阶段 1：直觉押注（预测物理行为并声明主观把握度）。
    case predict
    /// 阶段 2：实时仿真实验（操纵参数直到满足目标物理谓词）。
    case simulate
    /// 阶段 3：故障验尸排查（在被破坏遥测中找出违背物理定律的缺陷）。
    case diagnoseFault
    /// 阶段 4：平实英语费曼复述与因果明晰度评测。
    case teachBack
    /// 阶段 5：已掌握认证，可转入高阶受众与间隔记忆复习。
    case mastered

    /// 从 0 开始的阶段序号（0 ~ 4）。
    public var stepIndex: Int {
        switch self {
        case .predict: return 0
        case .simulate: return 1
        case .diagnoseFault: return 2
        case .teachBack: return 3
        case .mastered: return 4
        }
    }

    /// 面向 UI 阶段条与导航栏的英文标题。
    public var displayTitle: String {
        switch self {
        case .predict: return "1. Predict"
        case .simulate: return "2. Simulate"
        case .diagnoseFault: return "3. Diagnose Fault"
        case .teachBack: return "4. Teach Back"
        case .mastered: return "5. Mastered"
        }
    }

    /// 适用于紧凑徽章的纯英文短标签。
    public var shortLabel: String {
        switch self {
        case .predict: return "Predict"
        case .simulate: return "Simulate"
        case .diagnoseFault: return "Fault"
        case .teachBack: return "Teach"
        case .mastered: return "Mastered"
        }
    }

    /// 对应的 SF Symbols 图标名称。
    public var systemSymbolName: String {
        switch self {
        case .predict: return "sparkles.rectangle.stack"
        case .simulate: return "slider.horizontal.below.square.filled.and.square"
        case .diagnoseFault: return "wrench.and.screwdriver"
        case .teachBack: return "text.quote"
        case .mastered: return "checkmark.seal.fill"
        }
    }
}

/// 【职责说明】：划分 Apsis 课程体系的六大物理学与天文学核心主题模块（每模块 6 课，共 36 课）。
/// 【设计模式】：课程拓扑枚举索引。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum FeynmanModuleKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 模块 1：开普勒定律、活力公式与圆锥曲线轨道。
    case keplerianOrbits
    /// 模块 2：霍曼转移、奥伯特效应与多级火箭预算。
    case spaceflightManeuvers
    /// 模块 3：黄赤交角、四季太阳辐射通量与日行迹。
    case seasonsGeometry
    /// 模块 4：潮汐微分引力场、交点周期与日月食几何。
    case moonTidesEclipses
    /// 模块 5：周日视运动、地方恒星时、极射投影与大行星逆行。
    case apparentSky
    /// 模块 6：折射反射望远镜、色散消色差、非球面球差与艾里斑衍射极限。
    case telescopesOptics

    /// 模块英文全称。
    public var title: String {
        switch self {
        case .keplerianOrbits: return "Keplerian Orbits & Energy"
        case .spaceflightManeuvers: return "Spaceflight & Maneuvers"
        case .seasonsGeometry: return "Earth's Tilt & Seasons"
        case .moonTidesEclipses: return "Moon, Tides & Eclipses"
        case .apparentSky: return "Apparent Sky & Ephemeris"
        case .telescopesOptics: return "Telescopes & Ray Optics"
        }
    }

    /// 模块英文副标题摘要。
    public var subtitle: String {
        switch self {
        case .keplerianOrbits:
            return "Ellipses, equal areas in equal times, vis-viva energy, and orbital escape."
        case .spaceflightManeuvers:
            return "Hohmann transfers, Oberth prograde burns, plane changes, and Tsiolkovsky stages."
        case .seasonsGeometry:
            return "Axial obliquity, solar declination, daylight integrals, and the solar analemma."
        case .moonTidesEclipses:
            return "Differential gravity, spring-neap superpositions, lunar nodes, and umbral cones."
        case .apparentSky:
            return "Sidereal vs. solar clocks, sky projections, circumpolar motion, and retrogrades."
        case .telescopesOptics:
            return "Snell ray tracing, Sellmeier chromatic aberration, conic mirrors, and Airy limits."
        }
    }

    /// 该模块关联的主交互物理实验台路由。
    public var workbenchRoute: ObservatorySectionRoute {
        switch self {
        case .keplerianOrbits, .spaceflightManeuvers:
            return .orbitalWorkbench
        case .seasonsGeometry, .moonTidesEclipses, .apparentSky:
            return .celestialLab
        case .telescopesOptics:
            return .opticsLab
        }
    }

    /// 模块序号（1 ~ 6）。
    public var moduleOrder: Int {
        switch self {
        case .keplerianOrbits: return 1
        case .spaceflightManeuvers: return 2
        case .seasonsGeometry: return 3
        case .moonTidesEclipses: return 4
        case .apparentSky: return 5
        case .telescopesOptics: return 6
        }
    }
}

/// 【职责说明】：标识费曼复述（Teach-Back）面向的目标听众画像，决定清晰度评分器的术语容忍度与句式期望。
/// 【设计模式】：策略选择键枚举（Audience Strategy Key）。
/// 【设计原则】：遵循开闭原则(OCP)。
public enum AudienceProfile: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 好奇的中学生（严禁未解释专业术语，重视日常类比与短句因果链）。
    case curiousTeen
    /// 业余后院天文爱好者（允许基础方位与光学词汇，聚焦可观测现象因果关联）。
    case backyardStargazer
    /// 航天任务控制中心工程同行（允许精准物理术语，要求定量比例关系与边界推导严谨）。
    case missionControlPeer

    /// 面向 UI 选择器的英文听众名称。
    public var displayName: String {
        switch self {
        case .curiousTeen: return "Curious Teen"
        case .backyardStargazer: return "Backyard Stargazer"
        case .missionControlPeer: return "Mission Control Peer"
        }
    }

    /// 英文听众需求描述。
    public var personaDescription: String {
        switch self {
        case .curiousTeen:
            return "Explain with vivid everyday analogies, short sentences, and zero unexplained jargon."
        case .backyardStargazer:
            return "Connect visible sky, moon, or eyepiece behavior directly to the underlying geometry."
        case .missionControlPeer:
            return "Use crisp causal physics and explicit proportional trade-offs without hand-waving."
        }
    }
}

/// 【职责说明】：表示第 1 阶段直觉押注问题中的单个可选物理假说。
/// 【设计模式】：选择项值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct IntuitionBetOption: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 选项唯一键（如 `"A"`, `"B"`）。
    public let id: String
    /// 假说选项主标题。
    public let title: String
    /// 简短物理依据或常见误区叙述。
    public let rationale: String
    /// 是否代表正确的物理规律假说。
    public let isCorrectHypothesis: Bool
    /// 若为常见物理迷思，记录其误区分类标签。
    public let misconceptionTag: String?

    /// 【业务意图】：构建直觉押注选项。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        rationale: String,
        isCorrectHypothesis: Bool,
        misconceptionTag: String? = nil
    ) {
        self.id = id
        self.title = title
        self.rationale = rationale
        self.isCorrectHypothesis = isCorrectHypothesis
        self.misconceptionTag = misconceptionTag
    }
}

/// 【职责说明】：封装第 1 阶段直觉押注的情境问题、备选假说以及锁定后的科学揭示文案。
/// 【设计模式】：教学题干聚合值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct IntuitionBetPrompt: Sendable, Codable, Equatable, Hashable {
    /// 英文核心猜想问题。
    public let question: String
    /// 物理背景条件叙述。
    public let scenarioContext: String
    /// 备选物理假说列表（2 ~ 4 项）。
    public let options: [IntuitionBetOption]
    /// 锁定后揭晓的标准物理解析。
    public let revealExplanation: String

    /// 【业务意图】：构建直觉押注题干。
    /// 【边界条件】：至少包含一个正确选项。
    /// 【副作用说明】：无。
    public init(
        question: String,
        scenarioContext: String,
        options: [IntuitionBetOption],
        revealExplanation: String
    ) {
        self.question = question
        self.scenarioContext = scenarioContext
        self.options = options
        self.revealExplanation = revealExplanation
    }
}

/// 【职责说明】：定义第 2 阶段互动仿真实验的量化物理验证谓词类型。
/// 【设计模式】：谓词规格代数数据类型（Verification Predicate ADT）。
/// 【设计原则】：遵循开闭原则(OCP)与可测试验证设计。
public enum SimulationVerificationKind: Sendable, Codable, Equatable, Hashable {
    /// 目标轨道离心率落入规定区间。
    case orbitalEccentricityRange(min: Double, max: Double)
    /// 近拱点与远拱点速率之比达到目标倍数以上。
    case orbitalSpeedRatio(minPeriapsisToApoapsisRatio: Double)
    /// 霍曼转移或变轨达到预期远拱点高度且控制总 $\Delta v$ 误差在范围内。
    case transferTargetAltitude(targetApoapsisKm: Double, toleranceKm: Double)
    /// 观测正午太阳高度跨度或极昼/极夜条件满足要求。
    case seasonalAltitudeSpan(minSummerMinusWinterDeg: Double)
    /// 日食或月食交点角距小于给定容差并形成目标食相。
    case eclipseSeparationBelow(maxSeparationDeg: Double)
    /// 望远镜焦平面 RMS 弥散斑直径收敛至设定微米上限以内。
    case opticalSpotRadiusBelow(maxRmsMicrons: Double)
    /// 色差纵向偏移降至阈值以内（如消色差/复消色差成功）。
    case opticalChromaticShiftBelow(maxLongitudinalMM: Double)
    /// 完成至少 N 次有效参数探索步进。
    case interactiveExplorationRuns(minRunCount: Int)
}

/// 【职责说明】：配置第 2 阶段一键跳往交互物理工作台的种子参数与验收目标。
/// 【设计模式】：工作台预置种子（Workbench Seed）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LessonSimulationSeed: Sendable, Codable, Equatable, Hashable {
    /// 目标工作台路由。
    public let workbenchTarget: ObservatorySectionRoute
    /// 预设情景键值（如 `"hohmann_leo_to_geo"`, `"fraunhofer_doublet"`）。
    public let presetIdentifier: String
    /// 初始工作台注入参数字典。
    public let initialParameters: [String: Double]
    /// 展示给学习者的英文定量通关目标描述。
    public let verificationGoalDescription: String
    /// 确定性校验谓词规格。
    public let verificationKind: SimulationVerificationKind

    /// 【业务意图】：构建仿真实验任务种子。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        workbenchTarget: ObservatorySectionRoute,
        presetIdentifier: String,
        initialParameters: [String: Double] = [:],
        verificationGoalDescription: String,
        verificationKind: SimulationVerificationKind
    ) {
        self.workbenchTarget = workbenchTarget
        self.presetIdentifier = presetIdentifier
        self.initialParameters = initialParameters
        self.verificationGoalDescription = verificationGoalDescription
        self.verificationKind = verificationKind
    }
}

/// 【职责说明】：描述第 3 阶段故障验尸界面中的单条反常遥测比对线索。
/// 【设计模式】：诊断线索值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FaultProbeClue: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 线索标识。
    public let id: String
    /// 遥测字段名（例如 `"Orbital Period"` 或 `"Abbe Number Vd"`）。
    public let telemetryKey: String
    /// 异常实测读数。
    public let observedReading: String
    /// 标称正常参考读数。
    public let expectedReading: String
    /// 英文引导提示。
    public let clueHint: String

    /// 【业务意图】：构造遥测排查比对线索。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: String,
        telemetryKey: String,
        observedReading: String,
        expectedReading: String,
        clueHint: String
    ) {
        self.id = id
        self.telemetryKey = telemetryKey
        self.observedReading = observedReading
        self.expectedReading = expectedReading
        self.clueHint = clueHint
    }
}

/// 【职责说明】：定义第 3 阶段完整故障排查挑战（含被篡改物理量、异常遥测线索与备选修复决策）。
/// 【设计模式】：故障诊断挑战模型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct LessonFaultChallenge: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 故障挑战唯一标识。
    public let id: String
    /// 英文挑战标题。
    public let title: String
    /// 被破坏子系统的场景叙述。
    public let brokenSubsystemDescription: String
    /// 底层被破坏的参数键名。
    public let brokenParameterKey: String
    /// 被注入的错误数值。
    public let injectedValue: Double
    /// 标称恢复后的正常数值。
    public let nominalValue: Double
    /// 遥测证据对比清单。
    public let clues: [FaultProbeClue]
    /// 备选修复动作列表。
    public let candidateFixes: [String]
    /// 正确修复动作索引（0 基）。
    public let correctFixIndex: Int
    /// 排障成功后的深度物理解析。
    public let postMortemExplanation: String

    /// 【业务意图】：构建课程内嵌故障排查挑战。
    /// 【边界条件】：`correctFixIndex` 安全钳制在 `candidateFixes` 有效范围内。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        brokenSubsystemDescription: String,
        brokenParameterKey: String,
        injectedValue: Double,
        nominalValue: Double,
        clues: [FaultProbeClue],
        candidateFixes: [String],
        correctFixIndex: Int,
        postMortemExplanation: String
    ) {
        self.id = id
        self.title = title
        self.brokenSubsystemDescription = brokenSubsystemDescription
        self.brokenParameterKey = brokenParameterKey
        self.injectedValue = injectedValue
        self.nominalValue = nominalValue
        self.clues = clues
        self.candidateFixes = candidateFixes
        self.correctFixIndex = candidateFixes.isEmpty ? 0 : min(candidateFixes.count - 1, max(0, correctFixIndex))
        self.postMortemExplanation = postMortemExplanation
    }
}

/// 【职责说明】：规定第 4 阶段费曼复述清晰度评分引擎使用的课程专属评分标准、概念词根与循环定义黑名单。
/// 【设计模式】：评分规约值对象（Evaluation Rubric）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯离线确定性 NLP 评测原则。
public struct FeynmanRubric: Sendable, Codable, Equatable, Hashable {
    /// 必须涵盖的因果核心概念组（支持同义词根组匹配）。
    public let requiredConceptGroups: [[String]]
    /// 至少需包含的因果连接词数量（如 `because`, `therefore`, `causes`, `so`）。
    public let minimumCausalConnectors: Int
    /// 若未经通俗解释便直接使用则扣分的生僻行话词表。
    public let guardedJargonTerms: [String]
    /// 循环定义检测词根（如只复述术语自身却无任何机理动词）。
    public let circularEchoRoots: [String]
    /// 鼓励提及的直观量化或生活锚点词。
    public let anchorQuantities: [String]
    /// 建议最小字数与最大字数范围。
    public let minimumWordCount: Int
    /// 建议最大字数上限。
    public let maximumWordCount: Int
    /// 供 WordDiff 对比研习用的纯正英语黄金示范复述范文。
    public let modelMasterAnswer: String
    /// 通过掌控认证所需的清晰度总分下限（默认 `70.0`）。
    public let passingThresholdScore: Double

    /// 【业务意图】：构造课程专属费曼明晰度评分标准。
    /// 【边界条件】：自动钳制最小/最大字数及通过分数至合理物理范围。
    /// 【副作用说明】：无。
    public init(
        requiredConceptGroups: [[String]],
        minimumCausalConnectors: Int = 1,
        guardedJargonTerms: [String],
        circularEchoRoots: [String],
        anchorQuantities: [String],
        minimumWordCount: Int = 25,
        maximumWordCount: Int = 180,
        modelMasterAnswer: String,
        passingThresholdScore: Double = 70.0
    ) {
        self.requiredConceptGroups = requiredConceptGroups
        self.minimumCausalConnectors = max(0, minimumCausalConnectors)
        self.guardedJargonTerms = guardedJargonTerms
        self.circularEchoRoots = circularEchoRoots
        self.anchorQuantities = anchorQuantities
        self.minimumWordCount = max(10, minimumWordCount)
        self.maximumWordCount = max(self.minimumWordCount + 20, maximumWordCount)
        self.modelMasterAnswer = modelMasterAnswer
        self.passingThresholdScore = min(98.0, max(40.0, passingThresholdScore))
    }
}

/// 【职责说明】：完整描述一节交互式费曼学习课程（直觉押注、仿真种子、故障验尸、复述规约与核心公式）。
/// 【设计模式】：课程领域聚合实体（Curriculum Lesson Entity）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct FeynmanLesson: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 全局唯一课程 ID（如 `"ORB-01"`, `"OPT-04"`）。
    public let id: String
    /// 所属六大模块枚举。
    public let module: FeynmanModuleKind
    /// 在当前模块内的顺序（1 ~ 6）。
    public let orderInModule: Int
    /// 英文课程标题。
    public let title: String
    /// 核心探究问题。
    public let coreQuestion: String
    /// 费曼式抓人眼球的类比开篇引导语。
    public let feynmanHook: String
    /// 核心物理定律公式展示串。
    public let keyEquationDisplay: String
    /// 第 1 阶段直觉押注题目。
    public let intuitionBet: IntuitionBetPrompt
    /// 第 2 阶段工作台联动种子。
    public let simulationSeed: LessonSimulationSeed
    /// 第 3 阶段故障验尸挑战。
    public let faultChallenge: LessonFaultChallenge
    /// 第 4 阶段清晰度评分规约。
    public let rubric: FeynmanRubric
    /// 默认推荐听众画像。
    public let defaultAudience: AudienceProfile
    /// 预估学习耗时（分钟）。
    public let estimatedMinutes: Int

    /// 【业务意图】：构建标准费曼微课程节点。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: String,
        module: FeynmanModuleKind,
        orderInModule: Int,
        title: String,
        coreQuestion: String,
        feynmanHook: String,
        keyEquationDisplay: String,
        intuitionBet: IntuitionBetPrompt,
        simulationSeed: LessonSimulationSeed,
        faultChallenge: LessonFaultChallenge,
        rubric: FeynmanRubric,
        defaultAudience: AudienceProfile = .curiousTeen,
        estimatedMinutes: Int = 8
    ) {
        self.id = id
        self.module = module
        self.orderInModule = orderInModule
        self.title = title
        self.coreQuestion = coreQuestion
        self.feynmanHook = feynmanHook
        self.keyEquationDisplay = keyEquationDisplay
        self.intuitionBet = intuitionBet
        self.simulationSeed = simulationSeed
        self.faultChallenge = faultChallenge
        self.rubric = rubric
        self.defaultAudience = defaultAudience
        self.estimatedMinutes = max(1, estimatedMinutes)
    }
}

/// 【职责说明】：标识费曼复述明晰度诊断引擎在自然语言文本中标出的修辞或物理逻辑标签类别。
/// 【设计模式】：诊断标签枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum ClarityFlagKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    /// 未先用直观含义界定便堆砌行话术语。
    case jargonUndefended
    /// 空洞敷衍短语（如 `"magic"`, `"basically just"`, `"somehow"`）。
    case handWavingPhrase
    /// 同义反复循环定义（用术语自己解释自己）。
    case circularDefinition
    /// 缺少显式因果连接桥（缺乏机理推导逻辑链）。
    case missingCausalBridge
    /// 遗漏关键物理作用量或几何机理。
    case missingPhysicalMechanism
    /// 精确切中核心机理并伴有良好因果解释的高分亮点片段。
    case verifiedInsight

    /// 面向 UI 诊断高亮气泡的纯英文标签标题。
    public var displayTitle: String {
        switch self {
        case .jargonUndefended: return "Undefended Jargon"
        case .handWavingPhrase: return "Hand-Waving Phrase"
        case .circularDefinition: return "Circular Definition"
        case .missingCausalBridge: return "Missing Causal Bridge"
        case .missingPhysicalMechanism: return "Missing Mechanism"
        case .verifiedInsight: return "Clear Causal Insight"
        }
    }

    /// 是否属于需要改进的扣分项。
    public var isPenaltyFlag: Bool {
        self != .verifiedInsight
    }
}

/// 【职责说明】：表示草稿文本中某个具体字符区间的清晰度诊断高亮标记及改进建议。
/// 【设计模式】：文本标注片段值对象（Text Annotation Span）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ClaritySpanFlag: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 标记唯一标识。
    public let id: UUID
    /// 诊断分类。
    public let kind: ClarityFlagKind
    /// 原文中被命中的短语片段。
    public let matchedPhrase: String
    /// 原文起始 UTF-16/字符索引偏移量。
    public let startCharacterOffset: Int
    /// 原文结束字符索引偏移量。
    public let endCharacterOffset: Int
    /// 英文问题诊断说明。
    public let explanation: String
    /// 英文修改建议。
    public let remediationSuggestion: String

    /// 【业务意图】：构建文本区间诊断标签。
    /// 【边界条件】：结束偏移至少等于起始偏移。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        kind: ClarityFlagKind,
        matchedPhrase: String,
        startCharacterOffset: Int,
        endCharacterOffset: Int,
        explanation: String,
        remediationSuggestion: String
    ) {
        self.id = id
        self.kind = kind
        self.matchedPhrase = matchedPhrase
        self.startCharacterOffset = max(0, startCharacterOffset)
        self.endCharacterOffset = max(self.startCharacterOffset, endCharacterOffset)
        self.explanation = explanation
        self.remediationSuggestion = remediationSuggestion
    }
}

/// 【职责说明】：根据学习者复述遗漏或薄弱处自动生成的苏格拉底式反向追问提示。
/// 【设计模式】：引导式追问值对象（Socratic Prompt）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct SocraticProbePrompt: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 追问卡片唯一标识。
    public let id: UUID
    /// 触发该追问的缺陷分类。
    public let triggerFlagKind: ClarityFlagKind
    /// 直击因果漏洞的英文苏格拉底式反问。
    public let question: String
    /// 简短启发思路线索。
    public let hint: String
    /// 关联缺失的核心概念组名称。
    public let targetConcept: String

    /// 【业务意图】：构建苏格拉底追问条目。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        triggerFlagKind: ClarityFlagKind,
        question: String,
        hint: String,
        targetConcept: String
    ) {
        self.id = id
        self.triggerFlagKind = triggerFlagKind
        self.question = question
        self.hint = hint
        self.targetConcept = targetConcept
    }
}

/// 【职责说明】：汇总单次费曼复述评测的分项得分、文本标注片段、苏格拉底追问以及通过判定。
/// 【设计模式】：诊断评估报告值对象（Diagnostic Report DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ClarityDiagnosticReport: Sendable, Codable, Equatable, Hashable {
    /// 评估完成时间戳。
    public let evaluatedAt: Date
    /// 评估所针对的目标听众画像。
    public let audience: AudienceProfile
    /// 综合清晰度加权得分（0.0 ~ 100.0）。
    public let overallClarityScore: Double
    /// 因果概念覆盖与机制完整度得分（0.0 ~ 100.0）。
    public let causalCompletenessScore: Double
    /// 行话与敷衍措辞扣分（0.0 ~ 50.0）。
    public let jargonPenaltyScore: Double
    /// 循环定义扣分（0.0 ~ 40.0）。
    public let circularityPenaltyScore: Double
    /// 量化锚点与受众适配度得分（0.0 ~ 100.0）。
    public let specificityScore: Double
    /// 原文词数统计。
    public let wordCount: Int
    /// 原文句数统计。
    public let sentenceCount: Int
    /// 已成功覆盖的核心概念描述。
    public let coveredConcepts: [String]
    /// 仍遗漏的关键核心概念描述。
    public let missingConcepts: [String]
    /// 原文区间高亮标注列表。
    public let spanFlags: [ClaritySpanFlag]
    /// 生成的苏格拉底反问卡片列表。
    public let socraticProbes: [SocraticProbePrompt]
    /// 是否达到课程及受众通过门槛。
    public let passed: Bool
    /// 面向界面的简短英文总评结语。
    public let summaryVerdict: String
    /// 触发该次清晰度评测时的完整复述草稿原文（向后兼容旧档，可为空）。
    public let evaluatedDraftText: String?

    /// 【业务意图】：构建完整费曼明晰度诊断报告。
    /// 【边界条件】：总分与分项得分统一钳制到 `[0, 100]`。
    /// 【副作用说明】：无。
    public init(
        evaluatedAt: Date,
        audience: AudienceProfile,
        overallClarityScore: Double,
        causalCompletenessScore: Double,
        jargonPenaltyScore: Double,
        circularityPenaltyScore: Double,
        specificityScore: Double,
        wordCount: Int,
        sentenceCount: Int,
        coveredConcepts: [String],
        missingConcepts: [String],
        spanFlags: [ClaritySpanFlag],
        socraticProbes: [SocraticProbePrompt],
        passed: Bool,
        summaryVerdict: String,
        evaluatedDraftText: String? = nil
    ) {
        self.evaluatedAt = evaluatedAt
        self.audience = audience
        self.overallClarityScore = min(100.0, max(0.0, overallClarityScore))
        self.causalCompletenessScore = min(100.0, max(0.0, causalCompletenessScore))
        self.jargonPenaltyScore = max(0.0, jargonPenaltyScore)
        self.circularityPenaltyScore = max(0.0, circularityPenaltyScore)
        self.specificityScore = min(100.0, max(0.0, specificityScore))
        self.wordCount = max(0, wordCount)
        self.sentenceCount = max(0, sentenceCount)
        self.coveredConcepts = coveredConcepts
        self.missingConcepts = missingConcepts
        self.spanFlags = spanFlags
        self.socraticProbes = socraticProbes
        self.passed = passed
        self.summaryVerdict = summaryVerdict
        self.evaluatedDraftText = evaluatedDraftText
    }
}

/// 【职责说明】：标识学生草稿与黄金范文之间词级 LCS 差异比对的操作类型。
/// 【设计模式】：差异操作枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum WordDiffOperation: String, Sendable, Codable, Equatable, Hashable {
    /// 两版文本共同保持的词汇。
    case unchanged
    /// 范文中补充引入的高清晰度词汇。
    case inserted
    /// 学生草稿中多余或被精简删去的词汇。
    case removed
}

/// 【职责说明】：表示词级对比视图中的单个差分片段。
/// 【设计模式】：差分片段值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WordDiffSegment: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 片段唯一标识。
    public let id: UUID
    /// 差分操作类型。
    public let operation: WordDiffOperation
    /// 对应词或短语文本。
    public let text: String

    /// 【业务意图】：构建词级差分片段。
    /// 【边界条件】：无。
    /// 【副作用说明】：无。
    public init(
        id: UUID = UUID(),
        operation: WordDiffOperation,
        text: String
    ) {
        self.id = id
        self.operation = operation
        self.text = text
    }
}

/// 【职责说明】：持久化单节课程的完整学习状态、押注锁定结果、仿真认证、排障记录与最新复述报告。
/// 【设计模式】：持久化进度备忘录（Lesson Progress Memento）。
/// 【设计原则】：遵循单一职责原则(SRP)与持久化兼容演进设计。
public struct LessonProgressRecord: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// Identifiable 唯一标识，等同于 `lessonID`。
    public var id: String { lessonID }
    /// 关联的课程 ID。
    public var lessonID: String
    /// 当前费曼 5 阶段枚举状态。
    public var currentStage: FeynmanStageKind
    /// 已锁定的直觉押注选项 ID。
    public var lockedPredictionOptionID: String?
    /// 押注信心百分比（0 ~ 100）。
    public var predictionConfidencePercent: Int
    /// 押注物理正确性。
    public var predictionWasCorrect: Bool?
    /// 押注锁定时间戳。
    public var predictionCommittedAt: Date?
    /// 仿真目标谓词是否达标。
    public var simulationPredicateSatisfied: Bool
    /// 仿真运行次数。
    public var simulationRunCount: Int
    /// 故障挑战是否已排障完成。
    public var faultProbeResolved: Bool
    /// 已修复的故障场景 ID。
    public var resolvedFaultID: String?
    /// 故障尝试总次数。
    public var faultAttempts: Int
    /// 最新编辑保存的英文复述草稿。
    public var latestTeachBackDraft: String
    /// 最新评测选择的受众画像。
    public var latestAudience: AudienceProfile
    /// 最近一次清晰度评估诊断报告。
    public var latestDiagnosticReport: ClarityDiagnosticReport?
    /// 历史取得的最佳清晰度得分。
    public var bestClarityScore: Double
    /// 首次达到 Mastered 阶段的时间。
    public var masteredAt: Date?
    /// 本条记录最后更新时间。
    public var updatedAt: Date

    /// 【业务意图】：构建或还原课程持久化进度记录。
    /// 【边界条件】：置信度百分比钳制至 `[0, 100]`。
    /// 【副作用说明】：无。
    public init(
        lessonID: String,
        currentStage: FeynmanStageKind = .predict,
        lockedPredictionOptionID: String? = nil,
        predictionConfidencePercent: Int = 50,
        predictionWasCorrect: Bool? = nil,
        predictionCommittedAt: Date? = nil,
        simulationPredicateSatisfied: Bool = false,
        simulationRunCount: Int = 0,
        faultProbeResolved: Bool = false,
        resolvedFaultID: String? = nil,
        faultAttempts: Int = 0,
        latestTeachBackDraft: String = "",
        latestAudience: AudienceProfile = .curiousTeen,
        latestDiagnosticReport: ClarityDiagnosticReport? = nil,
        bestClarityScore: Double = 0.0,
        masteredAt: Date? = nil,
        updatedAt: Date = Date(timeIntervalSince1970: 1_767_268_800)
    ) {
        self.lessonID = lessonID
        self.currentStage = currentStage
        self.lockedPredictionOptionID = lockedPredictionOptionID
        self.predictionConfidencePercent = min(100, max(0, predictionConfidencePercent))
        self.predictionWasCorrect = predictionWasCorrect
        self.predictionCommittedAt = predictionCommittedAt
        self.simulationPredicateSatisfied = simulationPredicateSatisfied
        self.simulationRunCount = max(0, simulationRunCount)
        self.faultProbeResolved = faultProbeResolved
        self.resolvedFaultID = resolvedFaultID
        self.faultAttempts = max(0, faultAttempts)
        self.latestTeachBackDraft = latestTeachBackDraft
        self.latestAudience = latestAudience
        self.latestDiagnosticReport = latestDiagnosticReport
        self.bestClarityScore = max(0.0, bestClarityScore)
        self.masteredAt = masteredAt
        self.updatedAt = updatedAt
    }
}
