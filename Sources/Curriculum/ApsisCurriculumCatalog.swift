import Foundation

/// 【职责说明】：描述单张预置主动回忆卡片的静态课程种子蓝图，供课程目录按给定起始时间生成带确定性 UUID 的 FSRS `RecallCard`。
/// 【设计模式】：蓝图值对象（Blueprint DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯数据可序列化规范。
public struct RecallCardSeed: Sendable, Codable, Equatable, Hashable {
    /// 关联费曼课程唯一编码（如 `"ORB-01"`）。
    public let lessonID: String
    /// 所属六大模块枚举。
    public let module: FeynmanModuleKind
    /// 考查题型分类。
    public let promptKind: RecallPromptKind
    /// 正面英文提问文案。
    public let frontQuestion: String
    /// 背面英文参考锚点答案。
    public let backAnchorExplanation: String
    /// 目标受众画像尺度。
    public let targetAudience: AudienceProfile
    /// 初始 FSRS 难度估值（`1.0 ~ 10.0`）。
    public let initialDifficulty: Double
    /// 相对课程初始化起点的天数延迟偏移（非负）。
    public let dayOffset: Double

    /// 【业务意图】：构建单张主动回忆卡片蓝图种子。
    /// 【边界条件】：自动钳制初始难度至 `[1.0, 10.0]` 并将延迟天数钳制为非负。
    /// 【副作用说明】：纯值对象构造，无外部副作用。
    public init(
        lessonID: String,
        module: FeynmanModuleKind,
        promptKind: RecallPromptKind,
        frontQuestion: String,
        backAnchorExplanation: String,
        targetAudience: AudienceProfile,
        initialDifficulty: Double,
        dayOffset: Double
    ) {
        self.lessonID = lessonID
        self.module = module
        self.promptKind = promptKind
        self.frontQuestion = frontQuestion
        self.backAnchorExplanation = backAnchorExplanation
        self.targetAudience = targetAudience
        self.initialDifficulty = min(10.0, max(1.0, initialDifficulty))
        self.dayOffset = max(0.0, dayOffset)
    }

    /// 【业务意图】：将静态种子实例化为可入库调度的 FSRS `RecallCard` 实体。
    /// 【边界条件】：始终生成 `dueDate >= startDate` 的 `.newCard` 卡片，不携带历史复习记录。
    /// 【副作用说明】：纯函数转换。
    public func makeRecallCard(id: UUID, startingAt startDate: Date) -> RecallCard {
        let scheduledDueDate = startDate.addingTimeInterval(dayOffset * 86_400.0)
        return RecallCard(
            id: id,
            lessonID: lessonID,
            module: module,
            promptKind: promptKind,
            frontQuestion: frontQuestion,
            backAnchorExplanation: backAnchorExplanation,
            targetAudience: targetAudience,
            dueDate: scheduledDueDate,
            lastReviewedAt: nil,
            stabilityDays: 0.0,
            difficulty: initialDifficulty,
            elapsedDays: 0.0,
            scheduledDays: 0.0,
            repetitions: 0,
            lapses: 0,
            memoryState: .newCard,
            lastConfidencePercent: nil,
            lastWasCorrect: nil
        )
    }
}

/// 【职责说明】：记录定量物理演算例题中的单步公式代换与物理解析。
/// 【设计模式】：不可变教学步骤值对象。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct WorkedDerivationStep: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 步骤唯一标识。
    public let id: String
    /// 步骤序号（从 1 开始）。
    public let stepNumber: Int
    /// 数学公式与数值代入表达式。
    public let expression: String
    /// 物理因果叙事说明（英文）。
    public let narrative: String

    /// 【业务意图】：构造定量物理推导单步条目。
    /// 【边界条件】：步骤序号至少钳制为 `1`。
    /// 【副作用说明】：无。
    public init(
        id: String,
        stepNumber: Int,
        expression: String,
        narrative: String
    ) {
        self.id = id
        self.stepNumber = max(1, stepNumber)
        self.expression = expression
        self.narrative = narrative
    }
}

/// 【职责说明】：扩展每节费曼课程的定量例题演算、科学史背景、前置依赖图与四题型记忆卡片蓝图。
/// 【设计模式】：聚合伴生扩展实体（Curriculum Companion Aggregate）。
/// 【设计原则】：遵循单一职责原则(SRP)与开放扩展隔离原则(OCP)。
public struct LessonStudyExtension: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 遵循 `Identifiable` 契约，等同于 `lessonID`。
    public var id: String { lessonID }
    /// 关联课程唯一编号。
    public let lessonID: String
    /// 英文定量演算题目描述。
    public let workedProblemPrompt: String
    /// 渐进式推导步骤列表。
    public let derivationSteps: [WorkedDerivationStep]
    /// 演算结果总结（英文）。
    public let quantitativeResultSummary: String
    /// 科学发现史与真实天文背景注记（英文）。
    public let historicalBreakthroughNote: String
    /// 前置依赖课程 ID 列表（构成无环学习路径图）。
    public let prerequisiteLessonIDs: [String]
    /// 实操观测与交互实验台指引提示（英文）。
    public let observatoryFieldTip: String
    /// 覆盖四类考察维度的 4 张专属主动回忆卡片蓝图。
    public let recallSeeds: [RecallCardSeed]

    /// 【业务意图】：构造课程伴生深度研习扩展档案。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        lessonID: String,
        workedProblemPrompt: String,
        derivationSteps: [WorkedDerivationStep],
        quantitativeResultSummary: String,
        historicalBreakthroughNote: String,
        prerequisiteLessonIDs: [String],
        observatoryFieldTip: String,
        recallSeeds: [RecallCardSeed]
    ) {
        self.lessonID = lessonID
        self.workedProblemPrompt = workedProblemPrompt
        self.derivationSteps = derivationSteps
        self.quantitativeResultSummary = quantitativeResultSummary
        self.historicalBreakthroughNote = historicalBreakthroughNote
        self.prerequisiteLessonIDs = prerequisiteLessonIDs
        self.observatoryFieldTip = observatoryFieldTip
        self.recallSeeds = recallSeeds
    }
}

/// 【职责说明】：汇总课程关键词加权搜索结果的匹配课程、相关度分值与命中字段列表。
/// 【设计模式】：检索结果数据传输对象（Search Match DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CurriculumSearchMatch: Sendable, Equatable, Identifiable {
    /// 遵循 `Identifiable` 契约，等同于 `lesson.id`。
    public var id: String { lesson.id }
    /// 命中的课程实体。
    public let lesson: FeynmanLesson
    /// 归一化匹配相关度分值（越高越相关）。
    public let relevanceScore: Double
    /// 命中的字段名列表（如 `["title", "equation"]`）。
    public let matchedFields: [String]

    /// 【业务意图】：构造单条课程检索结果记录。
    /// 【边界条件】：相关度分值至少钳制为非负。
    /// 【副作用说明】：无。
    public init(
        lesson: FeynmanLesson,
        relevanceScore: Double,
        matchedFields: [String]
    ) {
        self.lesson = lesson
        self.relevanceScore = max(0.0, relevanceScore)
        self.matchedFields = matchedFields
    }
}

/// 【职责说明】：封装全量 36 课课程结构、拓扑环路、双语漏字与评分规约一致性校验的诊断结果报告。
/// 【设计模式】：自检诊断报告对象（Integrity Report DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与防御性数据契约校验规范。
public struct CurriculumIntegrityReport: Sendable, Codable, Equatable {
    /// 实际收录课程总数。
    public let totalLessons: Int
    /// 实际收录主动回忆卡片蓝图总数。
    public let totalRecallSeeds: Int
    /// 按六大模块统计的课程数分布。
    public let moduleLessonCounts: [FeynmanModuleKind: Int]
    /// 发现的异常清单（为空表示全部 36 课校验通过）。
    public let issues: [String]

    /// 指示课程体系是否通过全部完整性、DAG 与语种校验规则。
    public var isValid: Bool {
        issues.isEmpty
    }

    /// 【业务意图】：构建课程完整性自检诊断报告。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        totalLessons: Int,
        totalRecallSeeds: Int,
        moduleLessonCounts: [FeynmanModuleKind: Int],
        issues: [String]
    ) {
        self.totalLessons = max(0, totalLessons)
        self.totalRecallSeeds = max(0, totalRecallSeeds)
        self.moduleLessonCounts = moduleLessonCounts
        self.issues = issues
    }
}

/// 【职责说明】：Apsis 课程总目录聚合门面，统一整合 6 大模块共 36 节费曼微课、144 张主动回忆种子、DAG 拓扑推荐与完整性自检。
/// 【设计模式】：静态目录聚合器（Aggregate Catalog Facade）。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与纯确定性无状态计算规范。
public enum ApsisCurriculumCatalog {
    /// 全量 36 节费曼微课程，按模块顺序（1 ~ 6）与模块内序号（1 ~ 6）严格排序。
    public static let allLessons: [FeynmanLesson] = (
        Module1KeplerianOrbitsCurriculum.lessons
            + Module2SpaceflightManeuversCurriculum.lessons
            + Module3SeasonsGeometryCurriculum.lessons
            + Module4MoonTidesEclipsesCurriculum.lessons
            + Module5ApparentSkyCurriculum.lessons
            + Module6TelescopesOpticsCurriculum.lessons
    ).sorted { lhs, rhs in
        if lhs.module.moduleOrder != rhs.module.moduleOrder {
            return lhs.module.moduleOrder < rhs.module.moduleOrder
        }
        return lhs.orderInModule < rhs.orderInModule
    }

    /// 全量 36 节伴生研习扩展数据（数值推导步骤、科学史与前置拓扑图）。
    public static let allExtensions: [LessonStudyExtension] = (
        Module1KeplerianOrbitsCurriculum.studyExtensions
            + Module2SpaceflightManeuversCurriculum.studyExtensions
            + Module3SeasonsGeometryCurriculum.studyExtensions
            + Module4MoonTidesEclipsesCurriculum.studyExtensions
            + Module5ApparentSkyCurriculum.studyExtensions
            + Module6TelescopesOpticsCurriculum.studyExtensions
    )

    /// 全量 144 条主动回忆卡片种子（每课 4 题型完整覆盖）。
    public static let allRecallSeeds: [RecallCardSeed] = allExtensions.flatMap(\.recallSeeds)

    /// 按大写课程编码构建的 O(1) 索引字典。
    private static let lessonLookupByID: [String: FeynmanLesson] = Dictionary(
        uniqueKeysWithValues: allLessons.map { ($0.id.uppercased(), $0) }
    )

    /// 按大写课程编码构建的伴生扩展 O(1) 索引字典。
    private static let extensionLookupByID: [String: LessonStudyExtension] = Dictionary(
        uniqueKeysWithValues: allExtensions.map { ($0.lessonID.uppercased(), $0) }
    )

    /// 【业务意图】：按课程编号检索课程定义（忽略前后空白与大小写差异）。
    /// 【边界条件】：传入空串或未知编号时安全返回 `nil`。
    /// 【副作用说明】：纯只读字典查找。
    public static func lesson(id: String) -> FeynmanLesson? {
        let key = id.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !key.isEmpty else { return nil }
        return lessonLookupByID[key]
    }

    /// 【业务意图】：按课程编号检索其伴生定量推导与前置拓扑扩展档案。
    /// 【边界条件】：未命中返回 `nil`。
    /// 【副作用说明】：纯只读字典查找。
    public static func studyExtension(forLessonID id: String) -> LessonStudyExtension? {
        let key = id.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !key.isEmpty else { return nil }
        return extensionLookupByID[key]
    }

    /// 【业务意图】：获取指定物理主题模块内的全部 6 节有序课程。
    /// 【边界条件】：始终按 `orderInModule` 升序返回。
    /// 【副作用说明】：纯过滤操作。
    public static func lessons(in module: FeynmanModuleKind) -> [FeynmanLesson] {
        allLessons.filter { $0.module == module }
    }

    /// 【业务意图】：检索与指定交互实验台（轨道、天球或光学）绑定的全部课程。
    /// 【边界条件】：非实验台路由（如 `.atlas`）返回空数组。
    /// 【副作用说明】：纯过滤操作。
    public static func lessons(forWorkbench route: ObservatorySectionRoute) -> [FeynmanLesson] {
        allLessons.filter { $0.simulationSeed.workbenchTarget == route }
    }

    /// 【业务意图】：按英文关键词检索匹配课程，并依据权重与相关度降序返回。
    /// 【边界条件】：空白查询词直接按标准目录顺序返回全量 36 课。
    /// 【副作用说明】：纯内存字符串检索。
    public static func searchLessons(query: String) -> [FeynmanLesson] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return allLessons }
        return rankedSearch(query: trimmed).map(\.lesson)
    }

    /// 【业务意图】：执行多字段加权词元检索并返回包含命中字段标注与相关度分数的匹配列表。
    /// 【边界条件】：空查询返回空列表；多词查询按分词匹配得分累加，完全命中整串附加奖励权重。
    /// 【副作用说明】：纯内存计算。
    public static func rankedSearch(query: String) -> [CurriculumSearchMatch] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedQuery.isEmpty else { return [] }
        let queryTokens = normalizedQuery
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        guard !queryTokens.isEmpty else { return [] }

        var matches: [CurriculumSearchMatch] = []
        for lesson in allLessons {
            let studyExt = studyExtension(forLessonID: lesson.id)
            let fieldWeights: [(label: String, text: String, weight: Double)] = [
                ("id", lesson.id.lowercased(), 10.0),
                ("title", lesson.title.lowercased(), 6.0),
                ("module", lesson.module.title.lowercased(), 3.5),
                ("equation", lesson.keyEquationDisplay.lowercased(), 4.0),
                ("question", lesson.coreQuestion.lowercased(), 3.0),
                ("hook", lesson.feynmanHook.lowercased(), 2.2),
                ("fault", lesson.faultChallenge.title.lowercased() + " " + lesson.faultChallenge.brokenSubsystemDescription.lowercased(), 1.8),
                ("concepts", lesson.rubric.requiredConceptGroups.flatMap { $0 }.joined(separator: " ").lowercased(), 2.0),
                ("workedExample", (studyExt?.workedProblemPrompt ?? "").lowercased(), 1.5)
            ]

            var score = 0.0
            var matchedFieldLabels: [String] = []
            for entry in fieldWeights {
                var fieldHit = false
                if entry.text.contains(normalizedQuery) {
                    score += entry.weight * 2.0
                    fieldHit = true
                } else {
                    var tokenHits = 0
                    for token in queryTokens where entry.text.contains(token) {
                        tokenHits += 1
                    }
                    if tokenHits > 0 {
                        score += entry.weight * (Double(tokenHits) / Double(queryTokens.count))
                        fieldHit = true
                    }
                }
                if fieldHit {
                    matchedFieldLabels.append(entry.label)
                }
            }

            if score > 0.0 {
                matches.append(
                    CurriculumSearchMatch(
                        lesson: lesson,
                        relevanceScore: score,
                        matchedFields: matchedFieldLabels
                    )
                )
            }
        }

        return matches.sorted { lhs, rhs in
            if abs(lhs.relevanceScore - rhs.relevanceScore) > 1e-6 {
                return lhs.relevanceScore > rhs.relevanceScore
            }
            if lhs.lesson.module.moduleOrder != rhs.lesson.module.moduleOrder {
                return lhs.lesson.module.moduleOrder < rhs.lesson.module.moduleOrder
            }
            return lhs.lesson.orderInModule < rhs.lesson.orderInModule
        }
    }

    /// 【业务意图】：依据输入日期的 UTC 自然日序号确定性地轮换返回当日挑战课程（跨时区/设备一致）。
    /// 【边界条件】：支持任意过去与未来日期，安全处理负数取模回绕至 `[0, 35]`。
    /// 【副作用说明】：纯日历日期计算，不访问系统实时时钟。
    public static func dailyChallengeLesson(for date: Date) -> FeynmanLesson {
        var utcCalendar = Calendar(identifier: .gregorian)
        utcCalendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let dayIndex = Int(floor(date.timeIntervalSince1970 / 86_400.0))
        let count = max(1, allLessons.count)
        let wrappedIndex = ((dayIndex % count) + count) % count
        return allLessons[wrappedIndex]
    }

    /// 【业务意图】：查询指定课程的直接前置基础课程列表。
    /// 【边界条件】：无前置依赖或 ID 无效时返回空数组。
    /// 【副作用说明】：纯查询。
    public static func prerequisiteLessons(forLessonID id: String) -> [FeynmanLesson] {
        guard let ext = studyExtension(forLessonID: id) else { return [] }
        return ext.prerequisiteLessonIDs.compactMap { lesson(id: $0) }
    }

    /// 【业务意图】：查询以指定课程为直接前置基础的后续进阶课程列表。
    /// 【边界条件】：无后续课程时返回空数组。
    /// 【副作用说明】：纯查询。
    public static func dependentLessons(forLessonID id: String) -> [FeynmanLesson] {
        let targetKey = id.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return allLessons.filter { candidate in
            guard let ext = studyExtension(forLessonID: candidate.id) else { return false }
            return ext.prerequisiteLessonIDs.contains { $0.uppercased() == targetKey }
        }
    }

    /// 【业务意图】：根据已完成课程集合筛选当前前置条件全部满足的待解锁或可学习课程。
    /// 【边界条件】：ID 比较忽略大小写差异；尚未掌握的课程才会进入可推进队列。
    /// 【副作用说明】：纯集合过滤。
    public static func unlockedLessons(masteredLessonIDs: Set<String>) -> [FeynmanLesson] {
        let masteredUpper = Set(masteredLessonIDs.map { $0.uppercased() })
        return allLessons.filter { candidate in
            guard !masteredUpper.contains(candidate.id.uppercased()) else { return false }
            let prereqs = studyExtension(forLessonID: candidate.id)?.prerequisiteLessonIDs ?? []
            return prereqs.allSatisfy { masteredUpper.contains($0.uppercased()) }
        }
    }

    /// 【业务意图】：从前置条件已满足的未掌握课程中挑选最佳下一节推荐课程。
    /// 【边界条件】：当全部 36 课均已掌握时返回 `nil`。
    /// 【副作用说明】：纯推荐选择。
    public static func nextRecommendedLesson(masteredLessonIDs: Set<String>) -> FeynmanLesson? {
        unlockedLessons(masteredLessonIDs: masteredLessonIDs).first
    }

    /// 【业务意图】：使用 Kahn 拓扑排序沿前置依赖有向无环图输出全局推荐研习序列。
    /// 【边界条件】：保持同优先级下按模块序号与课程序号稳定升序，若出现异常环路则在末尾补充剩余节点。
    /// 【副作用说明】：纯图排序计算。
    public static func topologicalStudyOrder() -> [FeynmanLesson] {
        var inDegree: [String: Int] = [:]
        var adjacency: [String: [String]] = [:]
        for item in allLessons {
            inDegree[item.id] = 0
            adjacency[item.id] = []
        }
        for ext in allExtensions {
            let uniquePrereqs = Set(ext.prerequisiteLessonIDs)
            inDegree[ext.lessonID] = uniquePrereqs.count
            for prereq in uniquePrereqs where adjacency[prereq] != nil {
                adjacency[prereq, default: []].append(ext.lessonID)
            }
        }

        var available: [FeynmanLesson] = allLessons.filter { (inDegree[$0.id] ?? 0) == 0 }
        var ordered: [FeynmanLesson] = []
        ordered.reserveCapacity(allLessons.count)

        while !available.isEmpty {
            available.sort { lhs, rhs in
                if lhs.module.moduleOrder != rhs.module.moduleOrder {
                    return lhs.module.moduleOrder < rhs.module.moduleOrder
                }
                return lhs.orderInModule < rhs.orderInModule
            }
            let next = available.removeFirst()
            ordered.append(next)
            for dependentID in adjacency[next.id] ?? [] {
                let updated = (inDegree[dependentID] ?? 1) - 1
                inDegree[dependentID] = updated
                if updated == 0, let depLesson = lesson(id: dependentID) {
                    available.append(depLesson)
                }
            }
        }

        if ordered.count < allLessons.count {
            let seen = Set(ordered.map(\.id))
            ordered.append(contentsOf: allLessons.filter { !seen.contains($0.id) })
        }
        return ordered
    }

    /// 【业务意图】：利用 `SplitMix64Generator` 从课程编号与题型生成字节确定性的 RFC-4122 v4 风格 `UUID`。
    /// 【边界条件】：保证不同课程/题型组合不发生碰撞且跨运行结果 100% 一致。
    /// 【副作用说明】：纯确定性哈希构造。
    public static func deterministicCardID(lessonID: String, promptKind: RecallPromptKind) -> UUID {
        var generator = SplitMix64Generator(domainLabel: "apsis.recall.\(lessonID.uppercased()).\(promptKind.rawValue)")
        let high = generator.nextUInt64()
        let low = generator.nextUInt64()
        let bytes: uuid_t = (
            UInt8((high >> 56) & 0xFF),
            UInt8((high >> 48) & 0xFF),
            UInt8((high >> 40) & 0xFF),
            UInt8((high >> 32) & 0xFF),
            UInt8((high >> 24) & 0xFF),
            UInt8((high >> 16) & 0xFF),
            UInt8(((high >> 8) & 0x0F) | 0x40),
            UInt8(high & 0xFF),
            UInt8(((low >> 56) & 0x3F) | 0x80),
            UInt8((low >> 48) & 0xFF),
            UInt8((low >> 40) & 0xFF),
            UInt8((low >> 32) & 0xFF),
            UInt8((low >> 24) & 0xFF),
            UInt8((low >> 16) & 0xFF),
            UInt8((low >> 8) & 0xFF),
            UInt8(low & 0xFF)
        )
        return UUID(uuid: bytes)
    }

    /// 【业务意图】：基于指定参考日期批量生成全量 144 张（36 课 × 4 题型）FSRS 初始主动回忆记忆卡片。
    /// 【边界条件】：所有卡片 `dueDate >= startDate`，并按模块顺位与 `dayOffset` 升序排列。
    /// 【副作用说明】：纯值生成，无持久化写入副作用。
    public static func seedRecallCards(startingAt startDate: Date) -> [RecallCard] {
        allRecallSeeds
            .map { seed in
                let cardID = deterministicCardID(lessonID: seed.lessonID, promptKind: seed.promptKind)
                return seed.makeRecallCard(id: cardID, startingAt: startDate)
            }
            .sorted { lhs, rhs in
                if lhs.dueDate != rhs.dueDate {
                    return lhs.dueDate < rhs.dueDate
                }
                if lhs.module.moduleOrder != rhs.module.moduleOrder {
                    return lhs.module.moduleOrder < rhs.module.moduleOrder
                }
                if lhs.lessonID != rhs.lessonID {
                    return lhs.lessonID < rhs.lessonID
                }
                return lhs.promptKind.rawValue < rhs.promptKind.rawValue
            }
    }

    /// 【业务意图】：为单节课程生成其专属的 4 张全题型主动回忆卡片。
    /// 【边界条件】：未知课程编号返回空数组。
    /// 【副作用说明】：纯值生成。
    public static func seedRecallCards(forLessonID id: String, startingAt startDate: Date) -> [RecallCard] {
        guard let ext = studyExtension(forLessonID: id) else { return [] }
        return ext.recallSeeds.map { seed in
            let cardID = deterministicCardID(lessonID: seed.lessonID, promptKind: seed.promptKind)
            return seed.makeRecallCard(id: cardID, startingAt: startDate)
        }
    }

    /// 【业务意图】：对全套 36 课费曼课程执行严谨的结构、语种纯净度、物理选项、评分标准覆盖度及依赖图无环验证。
    /// 【边界条件】：不依赖外部文件系统或网络；返回可供自动化测试直接断言的结构化 `CurriculumIntegrityReport`。
    /// 【副作用说明】：纯只读扫描校验。
    public static func validateIntegrity() -> CurriculumIntegrityReport {
        var issues: [String] = []
        var moduleCounts: [FeynmanModuleKind: Int] = [:]
        for module in FeynmanModuleKind.allCases {
            moduleCounts[module] = 0
        }

        if allLessons.count != 36 {
            issues.append("Expected 36 total lessons, found \(allLessons.count).")
        }

        var seenLessonIDs: Set<String> = []
        var seenFaultIDs: Set<String> = []
        var seenPresets: Set<String> = []

        for lesson in allLessons {
            moduleCounts[lesson.module, default: 0] += 1
            if !seenLessonIDs.insert(lesson.id).inserted {
                issues.append("Duplicate lesson ID '\(lesson.id)'.")
            }
            if !seenFaultIDs.insert(lesson.faultChallenge.id).inserted {
                issues.append("Duplicate fault ID '\(lesson.faultChallenge.id)'.")
            }
            if !seenPresets.insert(lesson.simulationSeed.presetIdentifier).inserted {
                issues.append("Duplicate simulation preset '\(lesson.simulationSeed.presetIdentifier)'.")
            }
            if lesson.simulationSeed.workbenchTarget != lesson.module.workbenchRoute {
                issues.append("Lesson '\(lesson.id)' simulation target mismatches module route.")
            }
            if lesson.intuitionBet.options.count != 4 {
                issues.append("Lesson '\(lesson.id)' expected 4 intuition options.")
            }
            let correctCount = lesson.intuitionBet.options.filter(\.isCorrectHypothesis).count
            if correctCount != 1 {
                issues.append("Lesson '\(lesson.id)' must have exactly 1 correct intuition option (found \(correctCount)).")
            }
            if lesson.faultChallenge.clues.count < 3 {
                issues.append("Lesson '\(lesson.id)' fault challenge should carry >= 3 telemetry clues.")
            }
            if lesson.faultChallenge.candidateFixes.count != 4 {
                issues.append("Lesson '\(lesson.id)' fault challenge expected 4 candidate fixes.")
            }
            validateRubricSelfConsistency(for: lesson, issues: &issues)
            validateEnglishPurity(for: lesson, issues: &issues)
        }

        for module in FeynmanModuleKind.allCases {
            let moduleLessons = lessons(in: module)
            if moduleLessons.count != 6 {
                issues.append("Module '\(module.rawValue)' expected 6 lessons, found \(moduleLessons.count).")
            }
            let orders = moduleLessons.map(\.orderInModule)
            if orders != Array(1...moduleLessons.count) {
                issues.append("Module '\(module.rawValue)' has non-contiguous lesson ordering: \(orders).")
            }
        }

        validateExtensionsAndDAG(issues: &issues)

        return CurriculumIntegrityReport(
            totalLessons: allLessons.count,
            totalRecallSeeds: allRecallSeeds.count,
            moduleLessonCounts: moduleCounts,
            issues: issues
        )
    }

    /// 【业务意图】：验证单课 `modelMasterAnswer` 是否能稳定命中自身 `requiredConceptGroups`、因果连接词与字数边界。
    /// 【边界条件】：允许词干或小写子串匹配，并确保守卫生僻术语不以裸用方式泄露在示范范文中。
    /// 【副作用说明】：向 `issues` 追加具体违例条目。
    private static func validateRubricSelfConsistency(
        for lesson: FeynmanLesson,
        issues: inout [String]
    ) {
        let lowerMaster = lesson.rubric.modelMasterAnswer.lowercased()
        let words = lowerMaster
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        if words.count < lesson.rubric.minimumWordCount || words.count > lesson.rubric.maximumWordCount {
            issues.append("Lesson '\(lesson.id)' master answer word count (\(words.count)) outside rubric range.")
        }

        for (index, group) in lesson.rubric.requiredConceptGroups.enumerated() {
            let matched = group.contains { root in
                lowerMaster.contains(root.lowercased())
            }
            if !matched {
                issues.append("Lesson '\(lesson.id)' master answer misses required concept group #\(index) (\(group)).")
            }
        }

        let singleWordConnectors = Set(["because", "therefore", "since", "so", "thus", "hence", "consequently", "causes"])
        let phraseConnectors = ["which means", "as a result", "leads to"]
        var matchedConnectors: Set<String> = []
        for word in words where singleWordConnectors.contains(word) {
            matchedConnectors.insert(word)
        }
        for phrase in phraseConnectors where lowerMaster.contains(phrase) {
            matchedConnectors.insert(phrase)
        }
        let connectorHits = matchedConnectors.count
        if connectorHits < lesson.rubric.minimumCausalConnectors {
            issues.append("Lesson '\(lesson.id)' master answer contains fewer causal connectors (\(connectorHits)) than minimum \(lesson.rubric.minimumCausalConnectors).")
        }

        for jargon in lesson.rubric.guardedJargonTerms where lowerMaster.contains(jargon.lowercased()) {
            issues.append("Lesson '\(lesson.id)' master answer contains guarded jargon term '\(jargon)'.")
        }
    }

    /// 【业务意图】：扫描课程内所有用户可见英文文本，严防任何 CJK 汉字字符泄露到 UI 文本中。
    /// 【边界条件】：检验标题、钩子、押注题干选项、故障线索与范文等全部可见字符串。
    /// 【副作用说明】：向 `issues` 追加污染位置提示。
    private static func validateEnglishPurity(
        for lesson: FeynmanLesson,
        issues: inout [String]
    ) {
        var visibleStrings: [String] = [
            lesson.title,
            lesson.coreQuestion,
            lesson.feynmanHook,
            lesson.keyEquationDisplay,
            lesson.intuitionBet.question,
            lesson.intuitionBet.scenarioContext,
            lesson.intuitionBet.revealExplanation,
            lesson.simulationSeed.verificationGoalDescription,
            lesson.faultChallenge.title,
            lesson.faultChallenge.brokenSubsystemDescription,
            lesson.faultChallenge.postMortemExplanation,
            lesson.rubric.modelMasterAnswer
        ]
        visibleStrings.append(contentsOf: lesson.intuitionBet.options.flatMap { [$0.title, $0.rationale] })
        visibleStrings.append(contentsOf: lesson.faultChallenge.clues.flatMap {
            [$0.telemetryKey, $0.observedReading, $0.expectedReading, $0.clueHint]
        })
        visibleStrings.append(contentsOf: lesson.faultChallenge.candidateFixes)

        if let ext = studyExtension(forLessonID: lesson.id) {
            visibleStrings.append(contentsOf: [
                ext.workedProblemPrompt,
                ext.quantitativeResultSummary,
                ext.historicalBreakthroughNote,
                ext.observatoryFieldTip
            ])
            visibleStrings.append(contentsOf: ext.derivationSteps.flatMap { [$0.expression, $0.narrative] })
            visibleStrings.append(contentsOf: ext.recallSeeds.flatMap { [$0.frontQuestion, $0.backAnchorExplanation] })
        }

        for text in visibleStrings where containsCJKCharacters(text) {
            issues.append("Lesson '\(lesson.id)' contains non-English CJK scalar inside visible string: \(text.prefix(40))")
            break
        }
    }

    /// 【业务意图】：验证全部 36 课扩展档案完整性、4 类回忆卡片齐全性以及拓扑依赖图无环性。
    /// 【边界条件】：每课必须恰好包含 4 张覆盖全部 `RecallPromptKind` 的卡片。
    /// 【副作用说明】：向 `issues` 追加拓扑或卡片异常信息。
    private static func validateExtensionsAndDAG(issues: inout [String]) {
        if allExtensions.count != allLessons.count {
            issues.append("Extension count (\(allExtensions.count)) does not match lesson count (\(allLessons.count)).")
        }

        let validIDs = Set(allLessons.map(\.id))
        for lesson in allLessons {
            guard let ext = studyExtension(forLessonID: lesson.id) else {
                issues.append("Missing LessonStudyExtension for '\(lesson.id)'.")
                continue
            }
            for prereq in ext.prerequisiteLessonIDs where !validIDs.contains(prereq) {
                issues.append("Lesson '\(lesson.id)' references unknown prerequisite '\(prereq)'.")
            }
            let promptKinds = Set(ext.recallSeeds.map(\.promptKind))
            if ext.recallSeeds.count != 4 || promptKinds.count != RecallPromptKind.allCases.count {
                issues.append("Lesson '\(lesson.id)' must define 4 distinct recall card prompt kinds.")
            }
        }

        let ordered = topologicalStudyOrder()
        var rank: [String: Int] = [:]
        for (idx, item) in ordered.enumerated() {
            rank[item.id] = idx
        }
        for ext in allExtensions {
            guard let childRank = rank[ext.lessonID] else { continue }
            for prereq in ext.prerequisiteLessonIDs {
                if let parentRank = rank[prereq], parentRank >= childRank {
                    issues.append("Prerequisite cycle or ordering violation: '\(prereq)' -> '\(ext.lessonID)'.")
                }
            }
        }
    }

    /// 【业务意图】：判断给定字符串是否包含任何 CJK 统一表意文字或中文标点 Unicode 标量。
    /// 【边界条件】：遍历 `unicodeScalars` 检查主流 CJK 编码块与全角标点区段。
    /// 【副作用说明】：纯字符检测。
    private static func containsCJKCharacters(_ text: String) -> Bool {
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x4E00...0x9FFF,
                 0x3400...0x4DBF,
                 0x3000...0x303F,
                 0xFF00...0xFFEF:
                return true
            default:
                continue
            }
        }
        return false
    }
}
