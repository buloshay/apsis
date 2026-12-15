import Foundation

/// 【职责说明】：定义天文台全域检索的分类筛选作用域，涵盖全部课程、导航亮星、梅西耶深空天体、轨道任务预设与望远镜光学方案。
/// 【设计模式】：策略过滤键枚举（Search Scope Strategy Key）。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)。
public enum AtlasSearchScope: String, CaseIterable, Sendable, Hashable, Codable, Identifiable {
    /// 跨五大知识域的全量联合检索。
    case all
    /// 36 节费曼交互物理微课程。
    case lessons
    /// 148 颗 Hipparcos J2000 导航亮星。
    case stars
    /// 13 个经典梅西耶深空天体。
    case messier
    /// 12 项经典航天与天体力学任务预设。
    case orbitalPresets
    /// 6 套望远镜与透镜光学基准方案。
    case opticsPresets

    /// 遵循 `Identifiable` 的唯一标识符。
    public var id: String { rawValue }

    /// 面向 UI 筛选胶囊的简洁英文名称。
    public var displayTitle: String {
        switch self {
        case .all: return "All"
        case .lessons: return "Lessons"
        case .stars: return "Stars"
        case .messier: return "Sky"
        case .orbitalPresets: return "Orbits"
        case .opticsPresets: return "Optics"
        }
    }

    /// 对应的 SF Symbols 图标名。
    public var systemImage: String {
        switch self {
        case .all: return "sparkles.magnifyingglass"
        case .lessons: return "book.pages"
        case .stars: return "star.fill"
        case .messier: return "aqi.medium"
        case .orbitalPresets: return "atom"
        case .opticsPresets: return "scope"
        }
    }
}

/// 【职责说明】：标识单条图谱检索条目所属的天文/学科数据源类型及其强类型详情载荷。
/// 【设计模式】：强类型代数和（Tagged Union Search Payload）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义不可变契约。
public enum AtlasSearchPayload: Sendable, Equatable {
    /// 匹配到的费曼微课与命中字段标注。
    case lesson(lesson: FeynmanLesson, matchedFields: [String])
    /// 匹配到的 J2000 导航亮星及其黑体辐射样本。
    case star(star: StarCatalogEntry, blackbody: BlackbodyColorSample)
    /// 匹配到的梅西耶深空天体条目。
    case messier(object: MessierCatalogEntry)
    /// 匹配到的航天轨道力学任务预设。
    case orbitalPreset(preset: MissionPresetDescriptor)
    /// 匹配到的望远镜光学结构方案。
    case opticsPreset(preset: OpticalPresetDescriptor)
}

/// 【职责说明】：统一封装图谱多域搜索结果的展示标题、副标题、遥测徽章、相关度分值与跳转工作台目标。
/// 【设计模式】：视图投影数据传输对象（Search Result Presentation DTO）。
/// 【设计原则】：遵循迪米特法则(LoD)与单一职责原则(SRP)，视图层无需直接解析原始多源异构目录。
public struct AtlasSearchResultItem: Identifiable, Sendable, Equatable {
    /// 全局去重唯一标识符。
    public let id: String
    /// 条目所属搜索作用域分类。
    public let scope: AtlasSearchScope
    /// 主展示英文标题。
    public let title: String
    /// 次级描述或天体分类副标题。
    public let subtitle: String
    /// 紧凑型右侧等宽物理遥测值（如 `"mag -1.46"`, `"f/7.4"`, `"4.1 km/s"`）。
    public let telemetryBadge: String
    /// 辅助信息标签列表（如星座、命中字段或关联课程编号）。
    public let metadataTags: [String]
    /// 归一化匹配相关性分值（越大越靠前）。
    public let relevanceScore: Double
    /// 用于色温点阵或标识徽章的十六进制辅助色串。
    public let accentHexColor: String
    /// 推荐直达的实验台路由。
    public let targetWorkbenchRoute: ObservatorySectionRoute
    /// 若直接关联某一费曼课程，提供课程 ID。
    public let linkedLessonID: String?
    /// 强类型原始数据载荷，供详情检查表单展开完整科学档案。
    public let payload: AtlasSearchPayload

    /// 【业务意图】：构建统一多域检索展示项。
    /// 【边界条件】：相关度分值自动钳制为非负。
    /// 【副作用说明】：无。
    public init(
        id: String,
        scope: AtlasSearchScope,
        title: String,
        subtitle: String,
        telemetryBadge: String,
        metadataTags: [String],
        relevanceScore: Double,
        accentHexColor: String,
        targetWorkbenchRoute: ObservatorySectionRoute,
        linkedLessonID: String?,
        payload: AtlasSearchPayload
    ) {
        self.id = id
        self.scope = scope
        self.title = title
        self.subtitle = subtitle
        self.telemetryBadge = telemetryBadge
        self.metadataTags = metadataTags
        self.relevanceScore = max(0.0, relevanceScore)
        self.accentHexColor = accentHexColor
        self.targetWorkbenchRoute = targetWorkbenchRoute
        self.linkedLessonID = linkedLessonID
        self.payload = payload
    }
}

/// 【职责说明】：汇总单个天体、深空目标或物理系统预设的完整科学检视详情，用于图谱详情抽屉弹窗。
/// 【设计模式】：只读详情检视模型（Inspector Detail DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文学术描述规范。
public struct AtlasSpecimenDetailPayload: Identifiable, Sendable, Equatable {
    /// 标本唯一标识符。
    public let id: String
    /// 顶部英文眉标（如 `"HIPPARCOS BRIGHT STAR"`, `"MESSIER DEEP SKY"`）。
    public let eyebrow: String
    /// 主展示名称。
    public let title: String
    /// 编号或工程型号副标题。
    public let designation: String
    /// 科普与物理规律详述。
    public let summary: String
    /// 对应 16 进制物理特征标色（例如恒星黑体色温色值）。
    public let accentHexColor: String
    /// 结构化遥测键值列表，供 `TelemetryGridSection` 直接渲染。
    public let telemetryMetrics: [SpecimenMetricEntry]
    /// 关联的费曼课程编码列表（点击可直接跳往费曼工作坊）。
    public let relatedLessonIDs: [String]
    /// 关联交互实验台路由。
    public let launchWorkbenchRoute: ObservatorySectionRoute
    /// 启动实验台按钮的纯英文动作标签。
    public let launchButtonTitle: String

    /// 【职责说明】：描述图谱标本详情表单中的单条物理量度读数条目。
    /// 【设计模式】：轻量值对象（Metric Entry DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public struct SpecimenMetricEntry: Identifiable, Sendable, Equatable {
        /// 条目唯一标识。
        public let id: String
        /// 参数英文键名。
        public let label: String
        /// 参数格式化数值。
        public let value: String
        /// 可选单位。
        public let unit: String?

        /// 【业务意图】：构建详情表单的单行物理遥测项。
        /// 【边界条件】：未显式传入 `id` 时回退到键名。
        /// 【副作用说明】：无。
        public init(id: String? = nil, label: String, value: String, unit: String? = nil) {
            self.id = id ?? label
            self.label = label
            self.value = value
            self.unit = unit
        }
    }

    /// 【业务意图】：构建天体或仪器标本科学检视载荷。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        id: String,
        eyebrow: String,
        title: String,
        designation: String,
        summary: String,
        accentHexColor: String,
        telemetryMetrics: [SpecimenMetricEntry],
        relatedLessonIDs: [String],
        launchWorkbenchRoute: ObservatorySectionRoute,
        launchButtonTitle: String
    ) {
        self.id = id
        self.eyebrow = eyebrow
        self.title = title
        self.designation = designation
        self.summary = summary
        self.accentHexColor = accentHexColor
        self.telemetryMetrics = telemetryMetrics
        self.relatedLessonIDs = relatedLessonIDs
        self.launchWorkbenchRoute = launchWorkbenchRoute
        self.launchButtonTitle = launchButtonTitle
    }
}

/// 【职责说明】：封装 6 模块星图星座画布中单颗模块恒星节点的几何坐标、掌握度亮度与卫星子课节点状态。
/// 【设计模式】：星图星座投影模型（Constellation Node Projection）。
/// 【设计原则】：遵循单一职责原则(SRP)与确定性渲染原则。
public struct ModuleConstellationNode: Identifiable, Sendable, Equatable {
    /// 遵循 `Identifiable`，等于对应 `FeynmanModuleKind`。
    public var id: FeynmanModuleKind { module }
    /// 对应物理学主题模块。
    public let module: FeynmanModuleKind
    /// 星座画布中的归一化横向坐标（`0.0 ~ 1.0`）。
    public let normalizedX: Double
    /// 星座画布中的归一化纵向坐标（`0.0 ~ 1.0`）。
    public let normalizedY: Double
    /// 星座画布标签显示偏移方向（避免标签与连线或相邻星重叠）。
    public let labelPlacementAngleDeg: Double
    /// 该模块包含课程总数（通常为 6）。
    public let totalLessons: Int
    /// 已达到 `.mastered` 状态的课程数量。
    public let masteredLessons: Int
    /// 已进入学习但尚未掌握的课程数量。
    public let activeInProgressLessons: Int
    /// 该模块内有分记录课程的平均明晰度得分（`0 ~ 100`）。
    public let averageClarityScore: Double
    /// 各子课（按 `orderInModule` 1~6 排序）的卫星点状态。
    public let satelliteStates: [SatelliteLessonDot]

    /// 【职责说明】：描述星座主星周围 6 颗卫星课程微点的阶段完成度。
    /// 【设计模式】：轻量值对象（Satellite Dot DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public struct SatelliteLessonDot: Identifiable, Sendable, Equatable {
        /// 课程 ID。
        public let id: String
        /// 模块内顺序号（1~6）。
        public let orderInModule: Int
        /// 当前阶段。
        public let stage: FeynmanStageKind
        /// 是否已完成掌握。
        public var isMastered: Bool { stage == .mastered }
        /// 是否已产生任何学习交互。
        public var isActive: Bool { stage != .predict }

        /// 【业务意图】：构建卫星课程圆点状态。
        /// 【边界条件】：无。
        /// 【副作用说明】：无。
        public init(id: String, orderInModule: Int, stage: FeynmanStageKind) {
            self.id = id
            self.orderInModule = orderInModule
            self.stage = stage
        }
    }

    /// 掌握度归一化比例（`0.0 ~ 1.0`），控制恒星辐射光环亮度与进度弧扫掠角度。
    public var masteredFraction: Double {
        guard totalLessons > 0 else { return 0.0 }
        return min(1.0, max(0.0, Double(masteredLessons) / Double(totalLessons)))
    }

    /// 综合活跃进度比例（含已解锁未掌握的推进度）。
    public var engagementFraction: Double {
        guard totalLessons > 0 else { return 0.0 }
        let weighted = satelliteStates.reduce(0.0) { partial, dot in
            partial + (Double(dot.stage.stepIndex) / 4.0)
        }
        return min(1.0, max(0.0, weighted / Double(totalLessons)))
    }

    /// 【业务意图】：构建星图星座模块恒星节点快照。
    /// 【边界条件】：归一化坐标自动钳制到 `[0.06, 0.94]` 以避免边缘裁切。
    /// 【副作用说明】：无。
    public init(
        module: FeynmanModuleKind,
        normalizedX: Double,
        normalizedY: Double,
        labelPlacementAngleDeg: Double,
        totalLessons: Int,
        masteredLessons: Int,
        activeInProgressLessons: Int,
        averageClarityScore: Double,
        satelliteStates: [SatelliteLessonDot]
    ) {
        self.module = module
        self.normalizedX = min(0.94, max(0.06, normalizedX))
        self.normalizedY = min(0.94, max(0.06, normalizedY))
        self.labelPlacementAngleDeg = labelPlacementAngleDeg
        self.totalLessons = max(1, totalLessons)
        self.masteredLessons = min(self.totalLessons, max(0, masteredLessons))
        self.activeInProgressLessons = max(0, activeInProgressLessons)
        self.averageClarityScore = min(100.0, max(0.0, averageClarityScore))
        self.satelliteStates = satelliteStates
    }
}

/// 【职责说明】：描述课程路线图中的单节课程行状态，整合课程实体、持久化进度、前置满足与推荐标记。
/// 【设计模式】：视图组合模型（Track Row View Model DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)。
public struct AtlasLessonTrackItem: Identifiable, Sendable, Equatable {
    /// 课程唯一 ID。
    public var id: String { lesson.id }
    /// 课程主实体。
    public let lesson: FeynmanLesson
    /// 伴生研习扩展数据（含定量推导例题、科学史与前置拓扑）。
    public let studyExtension: LessonStudyExtension?
    /// 当前持久化进度（尚未开始时为 `nil`）。
    public let progressRecord: LessonProgressRecord?
    /// 全部前置依赖课程是否均已掌握。
    public let prerequisitesSatisfied: Bool
    /// 尚未满足的前置课程编码列表。
    public let pendingPrerequisiteIDs: [String]
    /// 是否为全局拓扑流推荐的下一节最佳研习课程。
    public let isRecommendedNext: Bool

    /// 当前所处的费曼五阶段状态。
    public var currentStage: FeynmanStageKind {
        progressRecord?.currentStage ?? .predict
    }

    /// 历史最高明晰度得分（`0.0 ~ 100.0`）。
    public var bestClarityScore: Double {
        progressRecord?.bestClarityScore ?? 0.0
    }

    /// 阶段完成百分比（`0.0 ~ 1.0`）。
    public var stageProgressFraction: Double {
        Double(currentStage.stepIndex) / 4.0
    }

    /// 格式化课程编号标签（如 `"1.2"`）。
    public var moduleStepCode: String {
        "\(lesson.module.moduleOrder).\(lesson.orderInModule)"
    }

    /// 【业务意图】：构建图谱路线图单课条目视图模型。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        lesson: FeynmanLesson,
        studyExtension: LessonStudyExtension?,
        progressRecord: LessonProgressRecord?,
        prerequisitesSatisfied: Bool,
        pendingPrerequisiteIDs: [String],
        isRecommendedNext: Bool
    ) {
        self.lesson = lesson
        self.studyExtension = studyExtension
        self.progressRecord = progressRecord
        self.prerequisitesSatisfied = prerequisitesSatisfied
        self.pendingPrerequisiteIDs = pendingPrerequisiteIDs
        self.isRecommendedNext = isRecommendedNext
    }
}

/// 【职责说明】：汇总图谱顶部遥测条与概览英雄卡片所需的全盘学习度量数据。
/// 【设计模式】：摘要聚合值对象（Telemetry Summary DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AtlasHeroTelemetrySummary: Sendable, Equatable {
    /// 已完全掌握的课程数量。
    public let masteredCount: Int
    /// 课程总数（标称 36）。
    public let totalLessonsCount: Int
    /// 已开始探索但尚未完全掌握的课程数。
    public let inProgressCount: Int
    /// 历史已打分课程的平均最佳明晰度分值（`0 ~ 100`）。
    public let meanClarityScore: Double
    /// 当前到期等待 FSRS 主动回忆的卡片数量。
    public let dueRecallCount: Int
    /// 连续学习打卡天数。
    public let studyStreakDays: Int
    /// 元认知自信度校准准确度百分比（`0 ~ 100`）。
    public let calibrationAccuracyPercent: Int
    /// 全局总体掌握百分比（`0.0 ~ 1.0`）。
    public var overallMasteryFraction: Double {
        guard totalLessonsCount > 0 else { return 0.0 }
        return min(1.0, max(0.0, Double(masteredCount) / Double(totalLessonsCount)))
    }

    /// 【业务意图】：构建观测台图谱概览摘要指标。
    /// 【边界条件】：数值钳制在安全区间。
    /// 【副作用说明】：无。
    public init(
        masteredCount: Int = 0,
        totalLessonsCount: Int = 36,
        inProgressCount: Int = 0,
        meanClarityScore: Double = 0.0,
        dueRecallCount: Int = 0,
        studyStreakDays: Int = 0,
        calibrationAccuracyPercent: Int = 0
    ) {
        self.totalLessonsCount = max(1, totalLessonsCount)
        self.masteredCount = min(self.totalLessonsCount, max(0, masteredCount))
        self.inProgressCount = max(0, inProgressCount)
        self.meanClarityScore = min(100.0, max(0.0, meanClarityScore))
        self.dueRecallCount = max(0, dueRecallCount)
        self.studyStreakDays = max(0, studyStreakDays)
        self.calibrationAccuracyPercent = min(100, max(0, calibrationAccuracyPercent))
    }
}

/// 【职责说明】：聚合单门课程深度研习预览弹窗所需的课程本体、伴生推导档案与实时进度快照。
/// 【设计模式】：弹窗载荷值对象（Preview Sheet DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct AtlasLessonStudyPreview: Identifiable, Sendable, Equatable {
    /// 课程唯一 ID。
    public var id: String { lesson.id }
    /// 课程定义。
    public let lesson: FeynmanLesson
    /// 伴生扩展档案（含定量推导步骤、科学史与实地观测贴士）。
    public let studyExtension: LessonStudyExtension?
    /// 当前持久化进度。
    public let progressRecord: LessonProgressRecord?
    /// 直接前置基础课程列表。
    public let prerequisites: [FeynmanLesson]
    /// 依赖本课作为前置的后续进阶课程列表。
    public let dependents: [FeynmanLesson]

    /// 【业务意图】：构建课程深度预习卡载荷。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        lesson: FeynmanLesson,
        studyExtension: LessonStudyExtension?,
        progressRecord: LessonProgressRecord?,
        prerequisites: [FeynmanLesson],
        dependents: [FeynmanLesson]
    ) {
        self.lesson = lesson
        self.studyExtension = studyExtension
        self.progressRecord = progressRecord
        self.prerequisites = prerequisites
        self.dependents = dependents
    }
}

/// 【职责说明】：提供天文与工程数值格式化工具以及将五大知识域转换为统一 `AtlasSearchResultItem` 与 `AtlasSpecimenDetailPayload` 的无状态汇编器。
/// 【设计模式】：领域汇编器（Catalog Projection Assembler）。
/// 【设计原则】：遵循单一职责原则(SRP)与代码零重复原则。
public enum AtlasCatalogSearchAssembler {
    /// 【业务意图】：对五大目录（课程、亮星、梅西耶天体、轨道任务预设、望远镜光学方案）执行多维度加权检索与排序。
    /// 【边界条件】：空检索串在 `.all` 作用域下返回精选代表条目（前 12 条高价值锚点），在单一作用域下返回该域全集有序浏览列表。
    /// 【副作用说明】：纯内存计算，无 I/O。
    public static func search(
        query: String,
        scope: AtlasSearchScope,
        lessons: [FeynmanLesson]
    ) -> [AtlasSearchResultItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = trimmed.lowercased()
        var items: [AtlasSearchResultItem] = []

        if scope == .all || scope == .lessons {
            items.append(contentsOf: searchLessons(normalizedQuery: normalized, lessons: lessons))
        }
        if scope == .all || scope == .stars {
            items.append(contentsOf: searchStars(normalizedQuery: normalized))
        }
        if scope == .all || scope == .messier {
            items.append(contentsOf: searchMessier(normalizedQuery: normalized))
        }
        if scope == .all || scope == .orbitalPresets {
            items.append(contentsOf: searchOrbitalPresets(normalizedQuery: normalized))
        }
        if scope == .all || scope == .opticsPresets {
            items.append(contentsOf: searchOpticsPresets(normalizedQuery: normalized))
        }

        if normalized.isEmpty {
            if scope == .all {
                return Array(items.prefix(15))
            }
            return items
        }

        return items.sorted { lhs, rhs in
            if abs(lhs.relevanceScore - rhs.relevanceScore) > 1e-6 {
                return lhs.relevanceScore > rhs.relevanceScore
            }
            return lhs.title < rhs.title
        }
    }

    /// 【业务意图】：将任意检索条目转换为可供科学检视抽屉展示的完整 `AtlasSpecimenDetailPayload`。
    /// 【边界条件】：覆盖全部 5 种 `AtlasSearchPayload` 分支，确保所有天文坐标、星等、色温、比冲与光路参数完整格式化。
    /// 【副作用说明】：纯函数转换。
    public static func makeSpecimenDetail(from item: AtlasSearchResultItem) -> AtlasSpecimenDetailPayload {
        switch item.payload {
        case let .lesson(lesson, matchedFields):
            let matchedLabel = matchedFields.isEmpty ? "Curriculum Track" : matchedFields.joined(separator: ", ")
            return AtlasSpecimenDetailPayload(
                id: item.id,
                eyebrow: "FEYNMAN MICRO-LESSON · \(lesson.id)",
                title: lesson.title,
                designation: "Module \(lesson.module.moduleOrder): \(lesson.module.title)",
                summary: "\(lesson.coreQuestion)\n\n\(lesson.feynmanHook)",
                accentHexColor: "#F4B852",
                telemetryMetrics: [
                    .init(label: "Key Relation", value: lesson.keyEquationDisplay),
                    .init(label: "Target Audience", value: lesson.defaultAudience.displayName),
                    .init(label: "Estimated Time", value: "\(lesson.estimatedMinutes)", unit: "min"),
                    .init(label: "Simulation Goal", value: lesson.simulationSeed.verificationGoalDescription),
                    .init(label: "Matched Index", value: matchedLabel)
                ],
                relatedLessonIDs: [lesson.id],
                launchWorkbenchRoute: lesson.simulationSeed.workbenchTarget,
                launchButtonTitle: "Open \(lesson.simulationSeed.workbenchTarget.displayTitle)"
            )

        case let .star(star, blackbody):
            return AtlasSpecimenDetailPayload(
                id: item.id,
                eyebrow: "HIPPARCOS J2000 STAR · \(star.id)",
                title: star.properName,
                designation: "\(star.bayerDesignation) · Constellation \(star.constellationAbbrev)",
                summary: "Spectral Class \(star.spectralClass.rawValue) star shining at apparent visual magnitude \(String(format: "%.2f", star.apparentMagnitude)) from \(formatDistanceLightYears(star.distanceLightYears)). Blackbody inversion estimates a photospheric effective temperature near \(Int(blackbody.temperatureKelvin.rounded())) K with Wien peak emission at \(Int(blackbody.peakWavelengthNanometers.rounded())) nm.",
                accentHexColor: blackbody.hexString,
                telemetryMetrics: [
                    .init(label: "Visual Magnitude", value: String(format: "%.2f", star.apparentMagnitude), unit: "mag"),
                    .init(label: "Right Ascension", value: formatHoursMinutes(star.rightAscensionHours)),
                    .init(label: "Declination", value: formatSignedDegrees(star.declinationDeg)),
                    .init(label: "Color Index (B-V)", value: String(format: "%+.2f", star.colorIndexBV)),
                    .init(label: "Effective Temp", value: "\(Int(blackbody.temperatureKelvin.rounded()))", unit: "K"),
                    .init(label: "Distance", value: formatDistanceLightYears(star.distanceLightYears))
                ],
                relatedLessonIDs: ["SKY-01", "SKY-03", "OPT-06"],
                launchWorkbenchRoute: .celestialLab,
                launchButtonTitle: "Locate in Celestial Lab"
            )

        case let .messier(object):
            return AtlasSpecimenDetailPayload(
                id: item.id,
                eyebrow: "MESSIER DEEP-SKY · \(object.id)",
                title: object.commonName,
                designation: "\(object.ngcDesignation) · \(object.objectKind.displayTitle) in \(object.constellationAbbrev)",
                summary: object.observingNotes,
                accentHexColor: "#4BD8F0",
                telemetryMetrics: [
                    .init(label: "Integrated Mag", value: String(format: "%.1f", object.apparentMagnitude), unit: "mag"),
                    .init(label: "Angular Span", value: String(format: "%.1f", object.angularSizeArcmin), unit: "arcmin"),
                    .init(label: "Min Aperture", value: "\(Int(object.recommendedApertureMM.rounded()))", unit: "mm"),
                    .init(label: "Right Ascension", value: formatHoursMinutes(object.rightAscensionHours)),
                    .init(label: "Declination", value: formatSignedDegrees(object.declinationDeg)),
                    .init(label: "Distance", value: formatDistanceLightYears(object.distanceLightYears))
                ],
                relatedLessonIDs: ["OPT-05", "OPT-06", "SKY-02"],
                launchWorkbenchRoute: .celestialLab,
                launchButtonTitle: "Inspect in Celestial Lab"
            )

        case let .orbitalPreset(preset):
            let profile = preset.profile
            let elements = profile.initialElements
            let periodText = elements.orbitalPeriodSeconds.map { formatDurationSeconds($0) } ?? "Hyperbolic Escape"
            return AtlasSpecimenDetailPayload(
                id: item.id,
                eyebrow: "ASTRODYNAMICS PRESET · \(preset.category.displayTitle.uppercased())",
                title: preset.title,
                designation: "\(profile.spacecraftName) · Central Body: \(profile.centralBodyID.capitalized)",
                summary: preset.subtitle,
                accentHexColor: "#F4B852",
                telemetryMetrics: [
                    .init(label: "Eccentricity", value: String(format: "%.4f", elements.eccentricity)),
                    .init(label: "Inclination", value: String(format: "%.2f°", elements.inclinationRad * 180.0 / .pi)),
                    .init(label: "Planned Delta-V", value: String(format: "%.0f", profile.plannedTotalDeltaVMetersPerSec), unit: "m/s"),
                    .init(label: "Rocket Budget", value: String(format: "%.0f", profile.rocketBudget.usableDeltaVMetersPerSec), unit: "m/s"),
                    .init(label: "Initial Period", value: periodText),
                    .init(label: "Recommended Solver", value: profile.integratorKind.displayTitle)
                ],
                relatedLessonIDs: ["ORB-01", "SPC-01", "SPC-02"],
                launchWorkbenchRoute: .orbitalWorkbench,
                launchButtonTitle: "Launch Orbital Workbench"
            )

        case let .opticsPreset(preset):
            return AtlasSpecimenDetailPayload(
                id: item.id,
                eyebrow: "OPTICAL BENCH PRESET · \(preset.apertureAndFocalLabel.uppercased())",
                title: preset.title,
                designation: preset.opticalMaterialsSummary,
                summary: "\(preset.architectureSummary)\n\n\(preset.aberrationTeachingNote)",
                accentHexColor: "#3CD39A",
                telemetryMetrics: [
                    .init(label: "Aperture & Ratio", value: preset.apertureAndFocalLabel),
                    .init(label: "Materials", value: preset.opticalMaterialsSummary),
                    .init(label: "Wavebands", value: preset.recommendedWavelengthsNm.map { "\(Int($0.rounded()))" }.joined(separator: " / "), unit: "nm"),
                    .init(label: "Linked Lessons", value: preset.linkedFeynmanLessonIDs.joined(separator: ", "))
                ],
                relatedLessonIDs: preset.linkedFeynmanLessonIDs,
                launchWorkbenchRoute: .opticsLab,
                launchButtonTitle: "Open Optics Lab"
            )
        }
    }

    /// 【业务意图】：将赤经十进制小时格式化为天文通用 `"06h 45.1m"` 读数。
    /// 【边界条件】：规范化取模至 `[0, 24)` 小时范围。
    /// 【副作用说明】：纯函数。
    public static func formatHoursMinutes(_ hours: Double) -> String {
        let wrapped = ((hours.truncatingRemainder(dividingBy: 24.0)) + 24.0).truncatingRemainder(dividingBy: 24.0)
        let wholeHours = Int(wrapped)
        let minutes = (wrapped - Double(wholeHours)) * 60.0
        return String(format: "%02dh %04.1fm", wholeHours, minutes)
    }

    /// 【业务意图】：将赤纬角度格式化为带正负号的标准天文度数（如 `"-16.72°"`, `"+38.78°"`）。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：纯函数。
    public static func formatSignedDegrees(_ degrees: Double) -> String {
        String(format: "%+.2f°", degrees)
    }

    /// 【业务意图】：依据光年尺度自动选择 `"ly"`, `"kly"`, 或 `"Mly"` 格式化深空距离。
    /// 【边界条件】：负距离安全钳制为非负。
    /// 【副作用说明】：纯函数。
    public static func formatDistanceLightYears(_ lightYears: Double) -> String {
        let d = max(0.0, lightYears)
        if d >= 1_000_000.0 {
            return String(format: "%.2f Mly", d / 1_000_000.0)
        } else if d >= 1_000.0 {
            return String(format: "%.1f kly", d / 1_000.0)
        } else {
            return String(format: "%.1f ly", d)
        }
    }

    /// 【业务意图】：将轨道周期或仿真时长（秒）格式化为紧凑英文时长（`min`, `h`, `d`）。
    /// 【边界条件】：非正秒数安全显示 `0m`。
    /// 【副作用说明】：纯函数。
    public static func formatDurationSeconds(_ seconds: Double) -> String {
        let safe = max(0.0, seconds)
        if safe < 3_600.0 {
            return String(format: "%.1f min", safe / 60.0)
        } else if safe < 172_800.0 {
            return String(format: "%.2f h", safe / 3_600.0)
        } else {
            return String(format: "%.1f d", safe / 86_400.0)
        }
    }

    // MARK: - 私有各域检索映射实现

    private static func searchLessons(normalizedQuery: String, lessons: [FeynmanLesson]) -> [AtlasSearchResultItem] {
        if normalizedQuery.isEmpty {
            return lessons.prefix(6).map { lesson in
                makeLessonItem(lesson: lesson, matchedFields: [], score: 10.0 - Double(lesson.module.moduleOrder))
            }
        }
        return ApsisCurriculumCatalog.rankedSearch(query: normalizedQuery).map { match in
            makeLessonItem(
                lesson: match.lesson,
                matchedFields: match.matchedFields,
                score: match.relevanceScore
            )
        }
    }

    private static func makeLessonItem(
        lesson: FeynmanLesson,
        matchedFields: [String],
        score: Double
    ) -> AtlasSearchResultItem {
        let tags: [String] = [lesson.id, "Module \(lesson.module.moduleOrder)"]
            + matchedFields.prefix(2).map { "Hit: \($0)" }
        return AtlasSearchResultItem(
            id: "lesson::\(lesson.id)",
            scope: .lessons,
            title: lesson.title,
            subtitle: "\(lesson.module.title) · \(lesson.coreQuestion)",
            telemetryBadge: "\(lesson.estimatedMinutes)m",
            metadataTags: tags,
            relevanceScore: score,
            accentHexColor: "#F4B852",
            targetWorkbenchRoute: lesson.simulationSeed.workbenchTarget,
            linkedLessonID: lesson.id,
            payload: .lesson(lesson: lesson, matchedFields: matchedFields)
        )
    }

    private static func searchStars(normalizedQuery: String) -> [AtlasSearchResultItem] {
        let stars = CelestialReferenceCatalog.expandedBrightStars
        if normalizedQuery.isEmpty {
            return stars.prefix(6).map { star in
                makeStarItem(star: star, score: 5.0 - star.apparentMagnitude)
            }
        }
        let tokens = tokenize(normalizedQuery)
        var results: [AtlasSearchResultItem] = []
        for star in stars {
            let haystack = "\(star.properName) \(star.bayerDesignation) \(star.constellationAbbrev) \(star.spectralClass.rawValue) \(star.id)".lowercased()
            let score = computeMatchScore(
                normalizedQuery: normalizedQuery,
                tokens: tokens,
                primaryTitle: star.properName.lowercased(),
                haystack: haystack,
                baseWeight: 5.5
            )
            if score > 0.0 {
                results.append(makeStarItem(star: star, score: score))
            }
        }
        return results
    }

    private static func makeStarItem(star: StarCatalogEntry, score: Double) -> AtlasSearchResultItem {
        let blackbody = BlackbodyColorMapper.mapColorIndexBV(star.colorIndexBV)
        return AtlasSearchResultItem(
            id: "star::\(star.id)",
            scope: .stars,
            title: star.properName,
            subtitle: "\(star.bayerDesignation) · Class \(star.spectralClass.rawValue) (\(Int(blackbody.temperatureKelvin.rounded())) K)",
            telemetryBadge: String(format: "mag %.2f", star.apparentMagnitude),
            metadataTags: [star.constellationAbbrev, formatDistanceLightYears(star.distanceLightYears)],
            relevanceScore: score,
            accentHexColor: blackbody.hexString,
            targetWorkbenchRoute: .celestialLab,
            linkedLessonID: "SKY-01",
            payload: .star(star: star, blackbody: blackbody)
        )
    }

    private static func searchMessier(normalizedQuery: String) -> [AtlasSearchResultItem] {
        let catalog = CelestialReferenceCatalog.messierObjects
        if normalizedQuery.isEmpty {
            return catalog.prefix(5).map { entry in
                makeMessierItem(entry: entry, score: 6.0)
            }
        }
        let tokens = tokenize(normalizedQuery)
        var results: [AtlasSearchResultItem] = []
        for entry in catalog {
            let haystack = "\(entry.id) \(entry.commonName) \(entry.ngcDesignation) \(entry.objectKind.displayTitle) \(entry.constellationAbbrev) \(entry.observingNotes)".lowercased()
            let score = computeMatchScore(
                normalizedQuery: normalizedQuery,
                tokens: tokens,
                primaryTitle: "\(entry.id) \(entry.commonName)".lowercased(),
                haystack: haystack,
                baseWeight: 6.0
            )
            if score > 0.0 {
                results.append(makeMessierItem(entry: entry, score: score))
            }
        }
        return results
    }

    private static func makeMessierItem(entry: MessierCatalogEntry, score: Double) -> AtlasSearchResultItem {
        AtlasSearchResultItem(
            id: "messier::\(entry.id)",
            scope: .messier,
            title: "\(entry.id) — \(entry.commonName)",
            subtitle: "\(entry.objectKind.displayTitle) in \(entry.constellationAbbrev) · \(entry.ngcDesignation)",
            telemetryBadge: String(format: "mag %.1f", entry.apparentMagnitude),
            metadataTags: [
                "\(Int(entry.recommendedApertureMM.rounded()))mm+ scope",
                formatDistanceLightYears(entry.distanceLightYears)
            ],
            relevanceScore: score,
            accentHexColor: "#4BD8F0",
            targetWorkbenchRoute: .celestialLab,
            linkedLessonID: "OPT-06",
            payload: .messier(object: entry)
        )
    }

    private static func searchOrbitalPresets(normalizedQuery: String) -> [AtlasSearchResultItem] {
        let presets = MissionCatalogPresets.allPresets
        if normalizedQuery.isEmpty {
            return presets.map { preset in
                makeOrbitalPresetItem(preset: preset, score: 5.0)
            }
        }
        let tokens = tokenize(normalizedQuery)
        var results: [AtlasSearchResultItem] = []
        for preset in presets {
            let p = preset.profile
            let haystack = "\(preset.id) \(preset.title) \(preset.subtitle) \(preset.category.displayTitle) \(p.centralBodyID) \(p.spacecraftName) \(p.integratorKind.displayTitle)".lowercased()
            let score = computeMatchScore(
                normalizedQuery: normalizedQuery,
                tokens: tokens,
                primaryTitle: preset.title.lowercased(),
                haystack: haystack,
                baseWeight: 6.2
            )
            if score > 0.0 {
                results.append(makeOrbitalPresetItem(preset: preset, score: score))
            }
        }
        return results
    }

    private static func makeOrbitalPresetItem(preset: MissionPresetDescriptor, score: Double) -> AtlasSearchResultItem {
        let deltaV = preset.profile.plannedTotalDeltaVMetersPerSec
        let badge = deltaV > 0.0 ? String(format: "%.0f m/s", deltaV) : "Free-Orbit"
        return AtlasSearchResultItem(
            id: "orbit::\(preset.id)",
            scope: .orbitalPresets,
            title: preset.title,
            subtitle: preset.subtitle,
            telemetryBadge: badge,
            metadataTags: [preset.category.displayTitle, preset.profile.centralBodyID.capitalized],
            relevanceScore: score,
            accentHexColor: "#F4B852",
            targetWorkbenchRoute: .orbitalWorkbench,
            linkedLessonID: "SPC-02",
            payload: .orbitalPreset(preset: preset)
        )
    }

    private static func searchOpticsPresets(normalizedQuery: String) -> [AtlasSearchResultItem] {
        let descriptors = OpticalInstrumentPresets.allDescriptors
        if normalizedQuery.isEmpty {
            return descriptors.map { descriptor in
                makeOpticsPresetItem(descriptor: descriptor, score: 5.0)
            }
        }
        let tokens = tokenize(normalizedQuery)
        var results: [AtlasSearchResultItem] = []
        for descriptor in descriptors {
            let haystack = "\(descriptor.title) \(descriptor.apertureAndFocalLabel) \(descriptor.architectureSummary) \(descriptor.aberrationTeachingNote) \(descriptor.opticalMaterialsSummary)".lowercased()
            let score = computeMatchScore(
                normalizedQuery: normalizedQuery,
                tokens: tokens,
                primaryTitle: descriptor.title.lowercased(),
                haystack: haystack,
                baseWeight: 6.2
            )
            if score > 0.0 {
                results.append(makeOpticsPresetItem(descriptor: descriptor, score: score))
            }
        }
        return results
    }

    private static func makeOpticsPresetItem(descriptor: OpticalPresetDescriptor, score: Double) -> AtlasSearchResultItem {
        AtlasSearchResultItem(
            id: "optics::\(descriptor.presetKind.rawValue)",
            scope: .opticsPresets,
            title: descriptor.title,
            subtitle: descriptor.architectureSummary,
            telemetryBadge: descriptor.apertureAndFocalLabel,
            metadataTags: descriptor.linkedFeynmanLessonIDs,
            relevanceScore: score,
            accentHexColor: "#3CD39A",
            targetWorkbenchRoute: .opticsLab,
            linkedLessonID: descriptor.linkedFeynmanLessonIDs.first,
            payload: .opticsPreset(preset: descriptor)
        )
    }

    private static func tokenize(_ query: String) -> [String] {
        query
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }

    private static func computeMatchScore(
        normalizedQuery: String,
        tokens: [String],
        primaryTitle: String,
        haystack: String,
        baseWeight: Double
    ) -> Double {
        if primaryTitle == normalizedQuery {
            return baseWeight * 3.0
        }
        if primaryTitle.contains(normalizedQuery) {
            return baseWeight * 2.2
        }
        if haystack.contains(normalizedQuery) {
            return baseWeight * 1.5
        }
        guard !tokens.isEmpty else { return 0.0 }
        let hitCount = tokens.reduce(0) { count, token in
            haystack.contains(token) ? count + 1 : count
        }
        guard hitCount > 0 else { return 0.0 }
        return baseWeight * (Double(hitCount) / Double(tokens.count))
    }
}
