import Foundation
import XCTest
@testable import Apsis

/// 【职责说明】：验证 Apsis 纯离线英文词法/形态分析引擎、费曼清晰度因果诊断、LCS 差分、FSRS v4.5 间隔重复调度、元认知校准与全量 36 课课程体系完整性。
/// 【设计模式】：XCTest 教育算法与课程规约自检套件。
/// 【设计原则】：遵循单一职责原则(SRP)、离线零依赖确定性原则与严密数值/逻辑断言规范。
final class FeynmanAndCurriculumTests: XCTestCase {

    // MARK: - 1. OfflineMorphologyAndTokenizer 词形还原、可读性、偏移对齐与离线一致检验

    /// 【业务意图】：验证纯 Swift 词法引擎对不规则拉丁/希腊天文学复数、物理守恒原型、音节估算、Flesch-Kincaid 指标及含多字节 UTF-16 字符的偏移精确双向对齐。
    /// 【边界条件】：强制检验包含 4 字节天文望远镜表情符号（UTF-16 代理对）、全角破折号及度数符号混排时的 Character <-> UTF-16 无损往返。
    /// 【副作用说明】：纯函数无外部依赖。
    func testOfflineTokenizerLemmatizationReadabilityAndUTF16OffsetAlignment() {
        let tokenizer = OfflineMorphologyAndTokenizer(useSystemNLHints: false)

        // 1) 不规则复数、规则动词及不变物理术语词形还原
        let expectedLemmas: [(token: String, lemma: String)] = [
            ("foci", "focus"),
            ("radii", "radius"),
            ("apses", "apsis"),
            ("perihelia", "perihelion"),
            ("lenses", "lens"),
            ("velocities", "velocity"),
            ("ellipses", "ellipse"),
            ("phenomena", "phenomenon"),
            ("bent", "bend"),
            ("shrank", "shrink"),
            ("refracting", "refract"),
            ("accelerates", "accelerate"),
            ("Snell's", "snell"),
            ("apsis", "apsis"),
            ("focus", "focus"),
            ("lens", "lens"),
            ("optics", "optics")
        ]
        for pair in expectedLemmas {
            XCTAssertEqual(tokenizer.lemmatizeWord(pair.token), pair.lemma, "Failed lemma for '\(pair.token)'")
        }

        // 派生词干提取
        XCTAssertEqual(tokenizer.stemWord("gravitation"), "gravitate")
        XCTAssertEqual(tokenizer.stemWord("eccentricity"), "eccentric")
        XCTAssertEqual(tokenizer.stemWord("brightness"), "bright")
        XCTAssertEqual(tokenizer.stemWord("alignment"), "align")

        // 2) UTF-16 代理对字符（🔭占 2 个 UTF-16 码元但仅占 1 个 Swift Character）精确下标对齐
        let trickyProse = "🔭 Earth's periapsis—at 23.4° tilt—speeds up because gravity pulls inward."
        let analysis = tokenizer.analyze(trickyProse)
        XCTAssertGreaterThanOrEqual(analysis.words.count, 10)

        for word in analysis.words {
            let slicedByChar = analysis.substring(forCharacterRange: word.characterRange)
            XCTAssertEqual(slicedByChar, word.surface)

            let roundTrippedUTF16 = analysis.utf16Range(fromCharacterRange: word.characterRange)
            XCTAssertEqual(roundTrippedUTF16, word.utf16Range)

            let roundTrippedChar = analysis.characterRange(fromUTF16Range: word.utf16Range)
            XCTAssertEqual(roundTrippedChar, word.characterRange)

            // 使用 NSString UTF-16 原生切片交叉核验真实 UTF-16 偏移精度
            let nsString = trickyProse as NSString
            let nsRange = NSRange(location: word.utf16Range.lowerBound, length: word.utf16Range.count)
            XCTAssertEqual(nsString.substring(with: nsRange), word.surface)
        }

        // 3) Flesch-Kincaid 可读性比较：简短大白话必须明显高于晦涩长难句
        let simpleDraft = "The planet falls around the sun. Gravity bends its path inward every second, so it stays in orbit instead of flying straight."
        let denseDraft = "Gravitational perturbations induce non-linear apsidal precession across elliptical trajectories characterized by substantial instantaneous eccentricity gradients and differential orbital momentum distributions."
        let simpleMetrics = tokenizer.analyze(simpleDraft).readability
        let denseMetrics = tokenizer.analyze(denseDraft).readability

        XCTAssertGreaterThan(simpleMetrics.fleschReadingEase, 60.0)
        XCTAssertGreaterThan(simpleMetrics.fleschReadingEase, denseMetrics.fleschReadingEase + 25.0)
        XCTAssertLessThan(simpleMetrics.fleschKincaidGradeLevel, denseMetrics.fleschKincaidGradeLevel)
    }

    /// 【业务意图】：验证 `OfflineMorphologyAndTokenizer` 在关闭系统 `NLTagger` 提示（纯离线模式 `useSystemNLHints: false`，对应无语言资产的 iPad 模拟器）与开启模式（`useSystemNLHints: true`）下产生完全一致的核心物理概念匹配结果。
    /// 【边界条件】：覆盖含复数变形、时态变化及同义词的真实学习者草稿。
    /// 【副作用说明】：纯内存评测对照。
    func testOfflineVsSystemHintTokenizerConceptMatchingParity() throws {
        let offlineTokenizer = OfflineMorphologyAndTokenizer(useSystemNLHints: false)
        let onlineTokenizer = OfflineMorphologyAndTokenizer(useSystemNLHints: true)

        let offlineEngine = FeynmanClarityDiagnosticEngine(tokenizer: offlineTokenizer)
        let onlineEngine = FeynmanClarityDiagnosticEngine(tokenizer: onlineTokenizer)
        let evalDate = Date(timeIntervalSince1970: 1_767_268_800)

        let testDrafts: [(lessonID: String, text: String, audience: AudienceProfile)] = [
            (
                "ORB-01",
                "An orbit works because the craft moves fast sideways while Earth's inward pull continuously bends its straight-line path into a curve, so it keeps missing the ground and falling around the planet.",
                .curiousTeen
            ),
            (
                "OPT-02",
                "Crown glass bends red and blue light rays by slightly different angles, while an opposite flint glass partner bends them back in reverse so the rainbow dispersion cancels and different wavelengths meet at one sharp focal point.",
                .backyardStargazer
            ),
            (
                "SPC-02",
                "A two-burn transfer shifts between circular paths by boosting speed at the first tangent point to climb along an elliptical bridge, because firing along velocity stretches the far peak outward until a second forward kick matches speed at the higher altitude.",
                .curiousTeen
            )
        ]

        for sample in testDrafts {
            let lesson = try XCTUnwrap(ApsisCurriculumCatalog.lesson(id: sample.lessonID))
            let offlineReport = offlineEngine.evaluate(
                explanation: sample.text,
                lesson: lesson,
                audience: sample.audience,
                evaluatedAt: evalDate
            )
            let onlineReport = onlineEngine.evaluate(
                explanation: sample.text,
                lesson: lesson,
                audience: sample.audience,
                evaluatedAt: evalDate
            )

            XCTAssertEqual(offlineReport.coveredConcepts, onlineReport.coveredConcepts)
            XCTAssertEqual(offlineReport.missingConcepts, onlineReport.missingConcepts)
            XCTAssertEqual(offlineReport.passed, onlineReport.passed)
        }
    }

    // MARK: - 2. FeynmanClarityDiagnosticEngine 行话、敷衍、循环定义、受众分级与 WordDiffEngine 测试

    /// 【业务意图】：验证诊断引擎精确识别未界定行话 vs 通俗辩护术语、敷衍套话与迷思捷径、同义反复循环定义、`curiousTeen < missionControlPeer` 分数梯差，以及 `WordDiffEngine` LCS 差分正确性。
    /// 【边界条件】：每项规则均有正反两组物理草稿独立对照隔离变量。
    /// 【副作用说明】：纯无状态诊断计算。
    func testFeynmanDiagnosticEnginePenaltiesCircularityAudiencesAndWordDiff() throws {
        let engine = FeynmanClarityDiagnosticEngine(tokenizer: .shared)
        let evalDate = Date(timeIntervalSince1970: 1_767_268_800)

        let orb02 = try XCTUnwrap(ApsisCurriculumCatalog.lesson(id: "ORB-02"))
        let opt02 = try XCTUnwrap(ApsisCurriculumCatalog.lesson(id: "OPT-02"))
        let sky03 = try XCTUnwrap(ApsisCurriculumCatalog.lesson(id: "SKY-03"))

        // 1) 未解释行话惩罚 vs 通俗语境辩护豁免
        let undefendedJargonDraft = "At periapsis, eccentricity and vis-viva alter angular momentum because apsides change orbital velocity rapidly toward apoapsis."
        let defendedJargonDraft = "At periapsis (the closest point to the central body), gravity pulls strongly, which means the inward fall speeds the planet up so angular momentum (the spin-sweep balance) stays constant and sweeps equal areas in equal time."

        let undefendedTeen = engine.evaluate(explanation: undefendedJargonDraft, lesson: orb02, audience: .curiousTeen, evaluatedAt: evalDate)
        let defendedTeen = engine.evaluate(explanation: defendedJargonDraft, lesson: orb02, audience: .curiousTeen, evaluatedAt: evalDate)

        XCTAssertTrue(undefendedTeen.spanFlags.contains { $0.kind == .jargonUndefended })
        XCTAssertGreaterThan(undefendedTeen.jargonPenaltyScore, defendedTeen.jargonPenaltyScore)
        XCTAssertGreaterThan(defendedTeen.overallClarityScore, undefendedTeen.overallClarityScore)

        // 同篇堆砌术语草稿对 Teen 扣分重于 Mission Control Peer
        let undefendedPeer = engine.evaluate(explanation: undefendedJargonDraft, lesson: orb02, audience: .missionControlPeer, evaluatedAt: evalDate)
        XCTAssertLessThan(undefendedTeen.overallClarityScore, undefendedPeer.overallClarityScore)

        // 2) 敷衍黑盒词与经典物理误区惩罚
        let handWavingDraft = "Planets basically just move faster magically because centrifugal force pushes outward and gravity somehow wants to balance it."
        let handWavingReport = engine.evaluate(explanation: handWavingDraft, lesson: orb02, audience: .curiousTeen, evaluatedAt: evalDate)
        XCTAssertTrue(handWavingReport.spanFlags.contains { $0.kind == .handWavingPhrase })
        XCTAssertGreaterThanOrEqual(handWavingReport.jargonPenaltyScore, 15.0)
        XCTAssertFalse(handWavingReport.passed)

        // 3) 循环定义同义反复检出与阻断放行
        let circularDraft = "Retrograde motion is simply retrograde motion because it is retrograde."
        let circularReport = engine.evaluate(explanation: circularDraft, lesson: sky03, audience: .curiousTeen, evaluatedAt: evalDate)
        XCTAssertTrue(circularReport.spanFlags.contains { $0.kind == .circularDefinition })
        XCTAssertGreaterThanOrEqual(circularReport.circularityPenaltyScore, 14.0)
        XCTAssertFalse(circularReport.passed)
        XCTAssertTrue(circularReport.socraticProbes.contains { $0.triggerFlagKind == .circularDefinition })

        // 4) 高质量大白话因果复述平稳通过并触发 `.verifiedInsight` 锚点高亮
        let clearPlainDraft = opt02.rubric.modelMasterAnswer
        let passingReport = engine.evaluate(explanation: clearPlainDraft, lesson: opt02, audience: opt02.defaultAudience, evaluatedAt: evalDate)
        XCTAssertTrue(passingReport.passed)
        XCTAssertGreaterThanOrEqual(passingReport.overallClarityScore, opt02.rubric.passingThresholdScore)
        XCTAssertTrue(passingReport.missingConcepts.isEmpty)
        XCTAssertTrue(passingReport.spanFlags.contains { $0.kind == .verifiedInsight })

        // 5) WordDiffEngine LCS 文本差异验证
        let diffEngine = WordDiffEngine()
        let studentDraft = "Blue light bends more in glass because light slows down slightly."
        let modelDraft = "Blue light refracts more strongly in crown glass because waves slow down."
        let segments = diffEngine.diff(studentDraft: studentDraft, modelAnswer: modelDraft)

        XCTAssertTrue(segments.contains { $0.operation == .unchanged && $0.text.contains("Blue light") })
        XCTAssertTrue(segments.contains { $0.operation == .removed })
        XCTAssertTrue(segments.contains { $0.operation == .inserted })
        XCTAssertTrue(diffEngine.diff(studentDraft: "", modelAnswer: "").isEmpty)

        // 验证删除段 + 保留段还原学生草稿归一化词键；插入段 + 保留段还原标准范文归一化词键
        let normalizeKeys: ([String]) -> [String] = { tokens in
            tokens.map { $0.trimmingCharacters(in: .punctuationCharacters).lowercased() }
        }
        let reconstructedDraftWords = segments
            .filter { $0.operation != .inserted }
            .flatMap { $0.text.split(separator: " ").map(String.init) }
        let reconstructedModelWords = segments
            .filter { $0.operation != .removed }
            .flatMap { $0.text.split(separator: " ").map(String.init) }
        XCTAssertEqual(
            normalizeKeys(reconstructedDraftWords),
            normalizeKeys(studentDraft.split(separator: " ").map(String.init))
        )
        XCTAssertEqual(
            normalizeKeys(reconstructedModelWords),
            normalizeKeys(modelDraft.split(separator: " ").map(String.init))
        )
    }

    // MARK: - 3. FSRSSchedulerEngine 与 MetacognitiveCalibrationAnalyzer 测试

    /// 【业务意图】：验证 FSRS v4.5 幂律遗忘曲线 $R(S, S) = 0.90$、四档评分（Again < Hard < Good < Easy）严格单调间隔递增，以及校准统计器对理想校准 vs 过度自信样本的精确分解。
    /// 【边界条件】：分别在首次新卡学习、按期到期复习与当日近零间隔重复复习三种情况下验证四档严格单调性；校准统计包含零样本护栏测试。
    /// 【副作用说明】：纯无状态数学计算检验。
    func testFSRSSchedulerMonotonicityPowerLawAndCalibrationMetrics() {
        let scheduler = FSRSSchedulerEngine()
        let startDate = Date(timeIntervalSince1970: 1_767_268_800)

        let freshCard = RecallCard(
            lessonID: "ORB-01",
            module: .keplerianOrbits,
            promptKind: .firstPrinciplesWhy,
            frontQuestion: "Why does tangential speed keep a satellite in orbit without firing thrusters?",
            backAnchorExplanation: "Gravity bends the tangential straight-line path inward at the exact rate Earth curves away.",
            dueDate: startDate
        )

        // 1) 新卡片首次复习：Again < Hard < Good < Easy
        let newAgain = scheduler.previewIntervalDays(for: freshCard, grade: .again, reviewDate: startDate)
        let newHard = scheduler.previewIntervalDays(for: freshCard, grade: .hard, reviewDate: startDate)
        let newGood = scheduler.previewIntervalDays(for: freshCard, grade: .good, reviewDate: startDate)
        let newEasy = scheduler.previewIntervalDays(for: freshCard, grade: .easy, reviewDate: startDate)
        XCTAssertLessThan(newAgain, newHard)
        XCTAssertLessThan(newHard, newGood)
        XCTAssertLessThan(newGood, newEasy)

        // 2) 幂律遗忘曲线 R(t, S) 验证：t=0 -> 1.0；t=S -> 0.90；时间越久单调衰减；intervalDays 反解准确还原 S
        let reviewedGood = scheduler.scheduleNextReview(
            card: freshCard,
            grade: .good,
            confidencePercent: 85,
            reviewDate: startDate
        )
        let s = reviewedGood.stabilityDays
        XCTAssertGreaterThan(s, 1.0)
        XCTAssertEqual(scheduler.retrievability(card: reviewedGood, at: startDate), 1.0, accuracy: 1e-12)
        XCTAssertEqual(
            scheduler.retrievability(card: reviewedGood, at: startDate.addingTimeInterval(s * 86_400.0)),
            0.90,
            accuracy: 1e-12
        )
        let rAt2S = scheduler.retrievability(card: reviewedGood, at: startDate.addingTimeInterval(2.0 * s * 86_400.0))
        let rAt5S = scheduler.retrievability(card: reviewedGood, at: startDate.addingTimeInterval(5.0 * s * 86_400.0))
        XCTAssertLessThan(rAt2S, 0.90)
        XCTAssertLessThan(rAt5S, rAt2S)
        XCTAssertEqual(scheduler.intervalDays(forStability: s, desiredRetention: 0.90), s, accuracy: 1e-10)

        // 到期复习日与当日近零间隔复测：Again < Hard < Good < Easy 始终严格保持
        for reviewOffsetDays in [0.05, s] {
            let reviewDate = startDate.addingTimeInterval(reviewOffsetDays * 86_400.0)
            let again = scheduler.previewIntervalDays(for: reviewedGood, grade: .again, reviewDate: reviewDate)
            let hard = scheduler.previewIntervalDays(for: reviewedGood, grade: .hard, reviewDate: reviewDate)
            let good = scheduler.previewIntervalDays(for: reviewedGood, grade: .good, reviewDate: reviewDate)
            let easy = scheduler.previewIntervalDays(for: reviewedGood, grade: .easy, reviewDate: reviewDate)
            XCTAssertLessThan(again, hard)
            XCTAssertLessThan(hard, good)
            XCTAssertLessThan(good, easy)
        }

        // 3) 元认知校准分析器：零样本安全性、完美校准 vs 极端过度自信
        let calibration = MetacognitiveCalibrationAnalyzer()
        let emptyReport = calibration.analyze([])
        XCTAssertFalse(emptyReport.hasSamples)
        XCTAssertEqual(emptyReport.buckets.count, 10)
        XCTAssertEqual(emptyReport.brierScore, 0.0, accuracy: 1e-12)

        // 完美校准组：10 条 80% 把握中 8 题答对，10 条 20% 把握中 2 题答对
        var calibratedSamples: [CalibrationSampleRecord] = []
        for idx in 0..<10 {
            calibratedSamples.append(
                CalibrationSampleRecord(
                    sourceIdentifier: "cal-high-\(idx)",
                    confidencePercent: 80,
                    wasCorrect: idx < 8,
                    recordedAt: startDate
                )
            )
            calibratedSamples.append(
                CalibrationSampleRecord(
                    sourceIdentifier: "cal-low-\(idx)",
                    confidencePercent: 20,
                    wasCorrect: idx < 2,
                    recordedAt: startDate
                )
            )
        }
        let perfectReport = calibration.analyze(calibratedSamples)
        XCTAssertEqual(perfectReport.expectedCalibrationError, 0.0, accuracy: 1e-12)
        XCTAssertEqual(perfectReport.overconfidenceBias, 0.0, accuracy: 1e-12)
        XCTAssertEqual(perfectReport.calibrationAccuracyPercent, 100)
        XCTAssertEqual(perfectReport.brierScore, 0.16, accuracy: 1e-12)

        // 过度自信组：10 条 95% 把握全部答错
        let overconfidentSamples = (0..<10).map { idx in
            CalibrationSampleRecord(
                sourceIdentifier: "over-\(idx)",
                confidencePercent: 95,
                wasCorrect: false,
                recordedAt: startDate
            )
        }
        let overReport = calibration.analyze(overconfidentSamples)
        XCTAssertEqual(overReport.expectedCalibrationError, 0.95, accuracy: 1e-12)
        XCTAssertEqual(overReport.overconfidenceBias, 0.95, accuracy: 1e-12)
        XCTAssertEqual(overReport.overconfidenceRate, 1.0, accuracy: 1e-12)
        XCTAssertEqual(overReport.brierScore, 0.95 * 0.95, accuracy: 1e-12)
        XCTAssertLessThan(perfectReport.brierScore, overReport.brierScore)
    }

    // MARK: - 4. ApsisCurriculumCatalog 全量 36 课、144 卡片与全范文清晰度自检

    /// 【业务意图】：校验 Apsis 全量课程总目录的静态结构完整性、36 课唯一性、144 张确定性 FSRS 卡片生成、有向无环拓扑排序以及全部 36 篇 `modelMasterAnswer` 通过 `FeynmanClarityDiagnosticEngine` 阈值。
    /// 【边界条件】：严密逐一遍历所有 36 节课程验证纯英文范文质量、分数门槛与零缺失核心概念。
    /// 【副作用说明】：纯静态目录扫描与诊断验证。
    func testCurriculumIntegrity36Lessons144CardsAndAllModelAnswersPassClarityEngine() {
        let integrity = ApsisCurriculumCatalog.validateIntegrity()
        XCTAssertTrue(integrity.isValid, "Integrity issues: \(integrity.issues.joined(separator: "; "))")
        XCTAssertTrue(integrity.issues.isEmpty)
        XCTAssertEqual(integrity.totalLessons, 36)
        XCTAssertEqual(integrity.totalRecallSeeds, 144)

        let lessons = ApsisCurriculumCatalog.allLessons
        XCTAssertEqual(lessons.count, 36)
        XCTAssertEqual(Set(lessons.map(\.id)).count, 36)

        for module in FeynmanModuleKind.allCases {
            let moduleLessons = ApsisCurriculumCatalog.lessons(in: module)
            XCTAssertEqual(moduleLessons.count, 6)
            XCTAssertEqual(moduleLessons.map(\.orderInModule), [1, 2, 3, 4, 5, 6])
        }

        // 验证 144 张确定性 UUID 主动回忆卡片生成完全可复现
        let anchorDate = Date(timeIntervalSince1970: 1_767_268_800)
        let seededA = ApsisCurriculumCatalog.seedRecallCards(startingAt: anchorDate)
        let seededB = ApsisCurriculumCatalog.seedRecallCards(startingAt: anchorDate)
        XCTAssertEqual(seededA.count, 144)
        XCTAssertEqual(Set(seededA.map(\.id)).count, 144)
        XCTAssertEqual(seededA, seededB)

        // 拓扑排序涵盖全部 36 课且搜索与每日挑战函数稳定运行
        let topoOrder = ApsisCurriculumCatalog.topologicalStudyOrder()
        XCTAssertEqual(topoOrder.count, 36)
        XCTAssertEqual(Set(topoOrder.map(\.id)).count, 36)

        let searchHits = ApsisCurriculumCatalog.searchLessons(query: "Hohmann")
        XCTAssertFalse(searchHits.isEmpty)
        XCTAssertEqual(
            ApsisCurriculumCatalog.dailyChallengeLesson(for: anchorDate).id,
            ApsisCurriculumCatalog.dailyChallengeLesson(for: anchorDate.addingTimeInterval(3_600)).id
        )

        // 严格断言：全部 36 节课程的黄金示范解答均必须在自身目标受众下一次通过 FeynmanClarityDiagnosticEngine 门槛
        let diagnosticEngine = FeynmanClarityDiagnosticEngine(tokenizer: .shared)
        for lesson in lessons {
            let report = diagnosticEngine.evaluate(
                explanation: lesson.rubric.modelMasterAnswer,
                lesson: lesson,
                audience: lesson.defaultAudience,
                evaluatedAt: anchorDate
            )
            XCTAssertTrue(
                report.passed,
                "Master answer failed clarity check for \(lesson.id) (\(lesson.defaultAudience.rawValue)): score=\(report.overallClarityScore), missing=\(report.missingConcepts), verdict=\(report.summaryVerdict)"
            )
            XCTAssertGreaterThanOrEqual(
                report.overallClarityScore,
                lesson.rubric.passingThresholdScore,
                "Lesson \(lesson.id) scored \(report.overallClarityScore) < threshold \(lesson.rubric.passingThresholdScore)"
            )
            XCTAssertTrue(
                report.missingConcepts.isEmpty,
                "Lesson \(lesson.id) missed concepts in modelMasterAnswer: \(report.missingConcepts)"
            )
        }
    }
}
