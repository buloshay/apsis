import Foundation

/// 【职责说明】：实现纯离线、确定性的费曼清晰度因果诊断引擎，完成概念覆盖、因果桥接、未界定行话、敷衍话术、循环定义与苏格拉底反问生成。
/// 【设计模式】：策略消费器 + 管线分析器（Pipeline Evaluator）+ 外观内部计算引擎。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与零外部网络依赖原则。
public struct FeynmanClarityDiagnosticEngine: FeynmanClarityEvaluating, Sendable {
    private let tokenizer: OfflineMorphologyAndTokenizer
    private let lexicon: AstronomyOpticsJargonLexicon
    private let rubricRegistry: AudienceRubricRegistry
    private let synonyms: SynonymEquivalenceTable

    /// 【业务意图】：初始化费曼复述明晰度诊断引擎并注入分词器、术语词典、受众策略注册表及同义词库。
    /// 【边界条件】：全部依赖均提供高内聚默认单例，可替换为测试定制实例。
    /// 【副作用说明】：纯值初始化。
    public init(
        tokenizer: OfflineMorphologyAndTokenizer = .shared,
        lexicon: AstronomyOpticsJargonLexicon = .shared,
        rubricRegistry: AudienceRubricRegistry = .shared,
        synonyms: SynonymEquivalenceTable = .shared
    ) {
        self.tokenizer = tokenizer
        self.lexicon = lexicon
        self.rubricRegistry = rubricRegistry
        self.synonyms = synonyms
    }

    /// 【业务意图】：对学习者的英文复述草稿按指定课程规约与目标受众进行全维度确定性清晰度剖析。
    /// 【边界条件】：空草稿或纯空白串稳定返回 `0.0` 分与全部缺失概念提示；保证所有高亮下标严格对齐原字符串。
    /// 【副作用说明】：纯函数，无任何持久化或网络副作用。
    public func evaluate(
        explanation: String,
        lesson: FeynmanLesson,
        audience: AudienceProfile,
        evaluatedAt: Date
    ) -> ClarityDiagnosticReport {
        let trimmed = explanation.trimmingCharacters(in: .whitespacesAndNewlines)
        let rubric = lesson.rubric
        let policy = rubricRegistry.diagnosticPolicy(for: audience)

        guard !trimmed.isEmpty else {
            let missing = rubric.requiredConceptGroups.map { Self.conceptGroupLabel($0) }
            let initialProbes = buildEmptyDraftProbes(for: lesson, missingConcepts: missing, audience: audience)
            return ClarityDiagnosticReport(
                evaluatedAt: evaluatedAt,
                audience: audience,
                overallClarityScore: 0.0,
                causalCompletenessScore: 0.0,
                jargonPenaltyScore: 0.0,
                circularityPenaltyScore: 0.0,
                specificityScore: 0.0,
                wordCount: 0,
                sentenceCount: 0,
                coveredConcepts: [],
                missingConcepts: missing,
                spanFlags: [],
                socraticProbes: initialProbes,
                passed: false,
                summaryVerdict: "Write a plain-English explanation of \(lesson.title) to run your Feynman diagnostic.",
                evaluatedDraftText: explanation
            )
        }

        let analysis = tokenizer.analyze(explanation)
        let wordCount = analysis.readability.wordCount
        let sentenceCount = analysis.readability.sentenceCount

        // 1. 概念组匹配与句子覆盖追踪
        let conceptResult = evaluateConceptGroups(rubric.requiredConceptGroups, in: analysis)

        // 2. 显式因果连接桥接扫描
        let causalResult = detectCausalBridges(in: analysis)
        let requiredBridges = policy.requiredCausalBridgeCount(baseMinimum: rubric.minimumCausalConnectors)

        // 3. 专业行话扫描与通俗语境辩护判定
        let jargonResult = evaluateJargonUsage(
            in: analysis,
            lesson: lesson,
            policy: policy
        )

        // 4. 敷衍话术、拟人目的论与物理误区扫描
        let handWavingResult = detectHandWavingPhrases(in: analysis)

        // 5. 循环定义（同义反复）诊断
        let circularResult = detectCircularDefinitions(in: analysis, lesson: lesson)

        // 6. 受众语气、量化锚点与正向因果洞察提取
        let toneEvaluation = policy.evaluateTone(
            wordCount: wordCount,
            averageSentenceWords: analysis.readability.averageWordsPerSentence,
            undefendedJargonCount: jargonResult.undefendedCount
        )
        let anchorHits = countAnchorQuantities(rubric.anchorQuantities, in: analysis)

        // 7. 汇总高亮片段并消解重叠区间
        var rawFlags: [(priority: Int, flag: ClaritySpanFlag)] = []
        for flag in circularResult.flags {
            rawFlags.append((4, flag))
        }
        for flag in handWavingResult.flags {
            rawFlags.append((3, flag))
        }
        for flag in jargonResult.flags {
            rawFlags.append((2, flag))
        }

        if causalResult.bridgeCount < requiredBridges,
           let bridgeFlag = buildMissingCausalBridgeFlag(in: analysis, causalSentenceIndices: causalResult.sentenceIndices) {
            rawFlags.append((1, bridgeFlag))
        }

        let positiveInsights = buildVerifiedInsightFlags(
            in: analysis,
            conceptSentenceMap: conceptResult.sentenceIndicesByGroup,
            causalSentenceIndices: causalResult.sentenceIndices,
            circularSentenceIndices: circularResult.sentenceIndices,
            handWavingSentenceIndices: handWavingResult.sentenceIndices
        )
        for flag in positiveInsights {
            rawFlags.append((0, flag))
        }

        let resolvedFlags = resolveNonOverlappingFlags(rawFlags, totalCharCount: explanation.count)

        // 8. 各项维度精确计分
        let totalConceptCount = max(1, rubric.requiredConceptGroups.count)
        let rawConceptCoverageRatio = Double(conceptResult.covered.count) / Double(totalConceptCount)
        let weightedMissingRatio = (1.0 - rawConceptCoverageRatio) * policy.missingMechanismPenaltyWeight
        let conceptCoverageRatio = max(0.0, 1.0 - weightedMissingRatio)
        let bridgeAdequacyRatio = min(1.0, Double(causalResult.bridgeCount) / Double(max(1, requiredBridges)))
        let causalCompletenessScore = min(100.0, (0.76 * conceptCoverageRatio + 0.24 * bridgeAdequacyRatio) * 100.0)

        let anchorRatio: Double = rubric.anchorQuantities.isEmpty
            ? 0.5
            : min(1.0, Double(anchorHits) / Double(max(1, min(3, rubric.anchorQuantities.count))))
        let defendedJargonBonus = min(14.0, Double(jargonResult.explainedCount) * 7.0)
        let readabilityFitBonus = policy.readabilityBonus(for: analysis.readability)

        let rawSpecificity = (0.45 * toneEvaluation.wordCountAdequacy
            + 0.30 * toneEvaluation.sentenceClarityFactor
            + 0.25 * anchorRatio) * 100.0 + defendedJargonBonus * 0.5 + readabilityFitBonus
        let specificityScore = min(100.0, max(0.0, rawSpecificity))

        let jargonBasePenalty = policy.jargonBasePenalty(undefendedCount: jargonResult.undefendedCount)
        let jargonPenaltyScore = min(50.0, jargonBasePenalty + handWavingResult.totalPenalty)
        let circularityPenaltyScore = min(40.0, circularResult.totalPenalty)

        var overallScore = 0.62 * causalCompletenessScore + 0.38 * specificityScore - jargonPenaltyScore - circularityPenaltyScore
        // 硬性护栏：字数极少、存在严重循环定义或零概念覆盖时，限制虚高分数
        if wordCount < 10 {
            overallScore = min(overallScore, 35.0)
        } else if circularityPenaltyScore >= 14.0 && conceptResult.covered.count < max(2, totalConceptCount) {
            overallScore = min(overallScore, 52.0)
        }
        if conceptResult.covered.isEmpty {
            overallScore = min(overallScore, 38.0)
        }
        overallScore = min(100.0, max(0.0, overallScore))

        let minWordFloor = Self.minimumWordFloor(for: rubric)
        let effectivePassingThreshold = min(100.0, max(0.0, rubric.passingThresholdScore + policy.passingScoreAdjustment))
        let passed = overallScore >= effectivePassingThreshold
            && circularityPenaltyScore < 14.0
            && wordCount >= minWordFloor
            && causalCompletenessScore >= 50.0
            && policy.satisfiesJargonPassingGate(undefendedCount: jargonResult.undefendedCount)

        // 9. 生成高针对性苏格拉底式反向追问卡片
        let probes = synthesizeSocraticProbes(
            lesson: lesson,
            audience: audience,
            missingConcepts: conceptResult.missing,
            undefendedEntries: jargonResult.undefendedEntries,
            handWavingMatches: handWavingResult.matches,
            circularMatches: circularResult.sentences,
            missingBridge: causalResult.bridgeCount < requiredBridges,
            toneNotes: toneEvaluation.guidanceNotes
        )

        let verdict = buildSummaryVerdict(
            overallScore: overallScore,
            passed: passed,
            policy: policy,
            missingConcepts: conceptResult.missing,
            undefendedJargonCount: jargonResult.undefendedCount,
            hasCircular: circularityPenaltyScore >= 10.0,
            hasHandWaving: handWavingResult.totalPenalty > 0.0
        )

        return ClarityDiagnosticReport(
            evaluatedAt: evaluatedAt,
            audience: audience,
            overallClarityScore: overallScore,
            causalCompletenessScore: causalCompletenessScore,
            jargonPenaltyScore: jargonPenaltyScore,
            circularityPenaltyScore: circularityPenaltyScore,
            specificityScore: specificityScore,
            wordCount: wordCount,
            sentenceCount: sentenceCount,
            coveredConcepts: conceptResult.covered,
            missingConcepts: conceptResult.missing,
            spanFlags: resolvedFlags,
            socraticProbes: probes,
            passed: passed,
            summaryVerdict: verdict,
            evaluatedDraftText: explanation
        )
    }

    // MARK: - 1. 核心物理概念组覆盖检测

    /// 【职责说明】：汇总课程必须覆盖的核心概念组命中、缺失及命中句子索引分布。
    /// 【设计模式】：内部诊断中间载体。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct ConceptEvaluationResult {
        let covered: [String]
        let missing: [String]
        let sentenceIndicesByGroup: [Int: Set<Int>]
    }

    private func evaluateConceptGroups(
        _ groups: [[String]],
        in analysis: TokenizedTextAnalysis
    ) -> ConceptEvaluationResult {
        var covered: [String] = []
        var missing: [String] = []
        var sentenceMap: [Int: Set<Int>] = [:]

        for (groupIdx, group) in groups.enumerated() {
            let label = Self.conceptGroupLabel(group)
            var matchedSentences: Set<Int> = []

            for candidate in group {
                let sentencesHit = sentencesMatchingCandidate(candidate, in: analysis)
                matchedSentences.formUnion(sentencesHit)
            }

            if !matchedSentences.isEmpty {
                covered.append(label)
                sentenceMap[groupIdx] = matchedSentences
            } else {
                missing.append(label)
            }
        }
        return ConceptEvaluationResult(
            covered: covered,
            missing: missing,
            sentenceIndicesByGroup: sentenceMap
        )
    }

    private func sentencesMatchingCandidate(_ candidate: String, in analysis: TokenizedTextAnalysis) -> Set<Int> {
        let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return [] }

        var matchedSentences: Set<Int> = []
        let candidateAnalysis = tokenizer.analyze(trimmed)
        let candidateLemmas = candidateAnalysis.words.filter { !$0.isStopword }.map { $0.lemma }

        // 1) 直接或同义等价扩展（先尝试短语边界查找，再尝试词元及同义词）
        let expandedForms = synonyms.equivalents(for: trimmed)
        for sentence in analysis.sentences {
            let lowerSentence = sentence.text.lowercased()
            let sentWords = analysis.words(in: sentence)

            for form in expandedForms {
                if form.contains(" ") || form.contains("-") {
                    if containsPhraseBoundary(form, in: lowerSentence) {
                        matchedSentences.insert(sentence.index)
                        break
                    }
                } else {
                    let formLemma = tokenizer.lemmatizeWord(form)
                    let formStem = tokenizer.stemWord(formLemma)
                    let hit = sentWords.contains { word in
                        word.normalized == form
                            || word.lemma == formLemma
                            || word.stem == formStem
                            || word.subComponents.contains(formLemma)
                            || synonyms.areEquivalent(word.lemma, formLemma)
                    }
                    if hit {
                        matchedSentences.insert(sentence.index)
                        break
                    }
                }
            }

            // 2) 多词候选允许在同句内以合理词序变体共现（所有实词词元或其同义词均出现在同一句内）
            if !matchedSentences.contains(sentence.index) && candidateLemmas.count >= 2 {
                let allPresent = candidateLemmas.allSatisfy { targetLemma in
                    let equivs = synonyms.equivalents(for: targetLemma)
                    return sentWords.contains { word in
                        word.lemma == targetLemma
                            || equivs.contains(word.lemma)
                            || equivs.contains(word.normalized)
                            || word.subComponents.contains(targetLemma)
                    }
                }
                if allPresent {
                    matchedSentences.insert(sentence.index)
                }
            }
        }
        return matchedSentences
    }

    /// 【业务意图】：将课程因果概念组的多同义词根格式化为简洁统一的概念标签供追问和缺失雷达复用。
    /// 【边界条件】：空数组安全返回 `"Core Mechanism"`；过长次要同义词自动省略拼接。
    /// 【副作用说明】：纯函数，无副作用。
    public static func conceptGroupLabel(_ group: [String]) -> String {
        let cleaned = group
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard let first = cleaned.first else { return "Core Mechanism" }
        if cleaned.count >= 2 && first.count <= 14 && cleaned[1].count <= 18 {
            return "\(first) / \(cleaned[1])"
        }
        return first
    }

    // MARK: - 2. 显式因果逻辑连接桥接检测

    /// 【职责说明】：记录原文中检测到的显式因果连接桥总数量及命中句子编号集合。
    /// 【设计模式】：内部诊断中间载体。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct CausalBridgeResult {
        let bridgeCount: Int
        let sentenceIndices: Set<Int>
    }

    private func detectCausalBridges(in analysis: TokenizedTextAnalysis) -> CausalBridgeResult {
        var count = 0
        var hitSentences: Set<Int> = []

        for sentence in analysis.sentences {
            let lower = sentence.text.lowercased()
            let sentWords = analysis.words(in: sentence)
            var foundInSentence = false

            for phrase in Self.explicitCausalPhrases {
                if containsPhraseBoundary(phrase, in: lower) {
                    count += 1
                    foundInSentence = true
                    break
                }
            }

            // 检查因果意义的 "so"（避免把程度副词 "so fast / so close" 误当因果连词）
            if !foundInSentence && hasCausalConjunctionSo(in: sentence.text, words: sentWords) {
                count += 1
                foundInSentence = true
            }

            // 检查物理因果动词驱动（例如 "causes", "forces", "drives", "leads to", "trades", "converts"）
            if !foundInSentence {
                let hasCausalVerb = sentWords.contains { Self.causalMechanismVerbs.contains($0.lemma) }
                if hasCausalVerb && sentWords.count >= 5 {
                    count += 1
                    foundInSentence = true
                }
            }

            // 检查条件协变结构（"when ... ," / "if ... then" / "the closer ... the faster"）
            if !foundInSentence && hasCovariationStructure(in: lower, words: sentWords) {
                count += 1
                foundInSentence = true
            }

            if foundInSentence {
                hitSentences.insert(sentence.index)
            }
        }

        return CausalBridgeResult(bridgeCount: count, sentenceIndices: hitSentences)
    }

    private func hasCausalConjunctionSo(in sentenceText: String, words: ArraySlice<TokenizedWord>) -> Bool {
        let wordArray = Array(words)
        for idx in wordArray.indices {
            if wordArray[idx].normalized == "so" {
                let nextIndex = idx + 1
                guard nextIndex < wordArray.count else { continue }
                let nextWord = wordArray[nextIndex]
                // 跳过程度副词用法 `"so fast"`, `"so steep"`, `"so far"`, `"so small"`, `"so much"`, `"so many"`
                if nextWord.partOfSpeech == .adjective || nextWord.partOfSpeech == .adverb || ["much", "many", "few", "little"].contains(nextWord.normalized) {
                    continue
                }
                // 前接逗号或句首 `"So"` 且后接主语或动作
                if idx == 0 || nextWord.normalized == "that" || sentenceText.contains(", so ") || sentenceText.contains("; so ") {
                    return true
                }
                if [.noun, .pronoun, .determiner].contains(nextWord.partOfSpeech) {
                    return true
                }
            }
        }
        return false
    }

    private func hasCovariationStructure(in lowerSentence: String, words: ArraySlice<TokenizedWord>) -> Bool {
        if (containsPhraseBoundary("when", in: lowerSentence) || containsPhraseBoundary("whenever", in: lowerSentence) || containsPhraseBoundary("if", in: lowerSentence))
            && (lowerSentence.contains(",") || containsPhraseBoundary("then", in: lowerSentence))
            && words.count >= 6 {
            return true
        }
        if lowerSentence.contains("the closer") || lowerSentence.contains("the farther") || lowerSentence.contains("the faster")
            || lowerSentence.contains("the slower") || lowerSentence.contains("the larger") || lowerSentence.contains("the smaller")
            || lowerSentence.contains("the steeper") || lowerSentence.contains("the wider") || lowerSentence.contains("the higher")
            || lowerSentence.contains("inversely") || lowerSentence.contains("proportional") {
            return true
        }
        return false
    }

    private func buildMissingCausalBridgeFlag(
        in analysis: TokenizedTextAnalysis,
        causalSentenceIndices: Set<Int>
    ) -> ClaritySpanFlag? {
        let candidate = analysis.sentences
            .filter { !causalSentenceIndices.contains($0.index) && $0.wordCount >= 4 }
            .max(by: { $0.wordCount < $1.wordCount })
            ?? analysis.sentences.first
        guard let target = candidate else { return nil }
        return ClaritySpanFlag(
            kind: .missingCausalBridge,
            matchedPhrase: target.text,
            startCharacterOffset: target.characterRange.lowerBound,
            endCharacterOffset: target.characterRange.upperBound,
            explanation: "This statement describes an outcome without showing the step-by-step causal link ('because', 'therefore', 'which causes', or 'when ... then').",
            remediationSuggestion: "Connect the physical cause to the visible effect explicitly using 'because' or 'when X changes, Y responds by...'."
        )
    }

    // MARK: - 3. 行话陷阱与通俗解释护盾检测

    /// 【职责说明】：记录单个术语在学习者正文中的命中区间及所处句子上下文定位信息。
    /// 【设计模式】：内部匹配定位值对象。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct JargonOccurrence {
        let entry: JargonTermEntry
        let charRange: Range<Int>
        let matchedText: String
        let sentenceIndex: Int
    }

    /// 【职责说明】：汇总专业术语检查结果，区分已通过通俗解释辩护与未解释黑盒行话。
    /// 【设计模式】：内部诊断中间载体。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct JargonEvaluationResult {
        let undefendedCount: Int
        let explainedCount: Int
        let undefendedEntries: [JargonTermEntry]
        let flags: [ClaritySpanFlag]
    }

    private func evaluateJargonUsage(
        in analysis: TokenizedTextAnalysis,
        lesson: FeynmanLesson,
        policy: any AudienceDiagnosticPolicyStrategy
    ) -> JargonEvaluationResult {
        var occurrences: [JargonOccurrence] = []
        var occupiedRanges: [Range<Int>] = []

        // A. 优先扫描课程 rubric 明确监管的专业词与词典中的多词专业短语
        var candidateEntriesByID: [String: JargonTermEntry] = [:]
        let defaultDomain = domainForModule(lesson.module)
        for term in lesson.rubric.guardedJargonTerms {
            let entry = lexicon.entryOrFallback(for: term, defaultDomain: defaultDomain)
            candidateEntriesByID[entry.id] = entry
        }
        for entry in lexicon.entries {
            candidateEntriesByID[entry.id] = entry
        }

        // 先匹配多词术语（长短语优先）
        let multiWordAliases = lexicon.multiWordAliasesDescending
        let source = analysis.sourceText
        for alias in multiWordAliases {
            guard let entry = lexicon.entryByNormalizedAlias[alias] else { continue }
            let ranges = findWordBoundaryCharacterRanges(ofPhrase: alias, in: source)
            for range in ranges where !overlapsAny(range, with: occupiedRanges) {
                let sentIdx = analysis.sentence(containingCharacterOffset: range.lowerBound)?.index ?? 0
                let matched = analysis.substring(forCharacterRange: range)
                occurrences.append(JargonOccurrence(entry: entry, charRange: range, matchedText: matched, sentenceIndex: sentIdx))
                occupiedRanges.append(range)
            }
        }

        // 同时匹配可能来自 lesson.rubric.guardedJargonTerms 但不在内置多词表中的短语
        for term in lesson.rubric.guardedJargonTerms where term.contains(" ") || term.contains("-") {
            let lower = term.lowercased()
            guard let entry = candidateEntriesByID[lower] else { continue }
            let ranges = findWordBoundaryCharacterRanges(ofPhrase: lower, in: source)
            for range in ranges where !overlapsAny(range, with: occupiedRanges) {
                let sentIdx = analysis.sentence(containingCharacterOffset: range.lowerBound)?.index ?? 0
                let matched = analysis.substring(forCharacterRange: range)
                occurrences.append(JargonOccurrence(entry: entry, charRange: range, matchedText: matched, sentenceIndex: sentIdx))
                occupiedRanges.append(range)
            }
        }

        // B. 再按词元匹配单词级专业术语
        let guardedSet = Set(lesson.rubric.guardedJargonTerms.map { $0.lowercased() })
        for word in analysis.words {
            guard !overlapsAny(word.characterRange, with: occupiedRanges) else { continue }
            // 查找直接词表或受监管单术语
            let matchedEntry: JargonTermEntry? = lexicon.lookup(term: word.normalized)
                ?? lexicon.lookup(term: word.lemma)
                ?? (guardedSet.contains(word.normalized) ? candidateEntriesByID[word.normalized] : nil)
                ?? (guardedSet.contains(word.lemma) ? candidateEntriesByID[word.lemma] : nil)

            guard let entry = matchedEntry else { continue }
            occurrences.append(
                JargonOccurrence(
                    entry: entry,
                    charRange: word.characterRange,
                    matchedText: word.surface,
                    sentenceIndex: word.sentenceIndex
                )
            )
            occupiedRanges.append(word.characterRange)
        }

        // 按出现顺序去重评估同一术语，判定是否已用通俗语言解释
        occurrences.sort { $0.charRange.lowerBound < $1.charRange.lowerBound }
        var seenCanonicalIDs: Set<String> = []
        var undefendedEntries: [JargonTermEntry] = []
        var explainedCount = 0
        var flags: [ClaritySpanFlag] = []

        for occurrence in occurrences {
            guard seenCanonicalIDs.insert(occurrence.entry.id).inserted else {
                continue
            }
            if isJargonExplainedInContext(occurrence, in: analysis) {
                explainedCount += 1
                continue
            }
            let rankAboveCeiling = undefendedEntries.count >= policy.undefendedJargonCeiling
            if policy.requiresPlainDefense(
                for: occurrence.entry,
                occurrenceRankAboveCeiling: rankAboveCeiling
            ) {
                undefendedEntries.append(occurrence.entry)
                flags.append(
                    ClaritySpanFlag(
                        kind: .jargonUndefended,
                        matchedPhrase: occurrence.matchedText,
                        startCharacterOffset: occurrence.charRange.lowerBound,
                        endCharacterOffset: occurrence.charRange.upperBound,
                        explanation: "'\(occurrence.matchedText)' is used without unpacking what it physically means for a \(policy.audience.displayName.lowercased()) audience.",
                        remediationSuggestion: "Briefly define it in plain words (for example: \(occurrence.entry.plainEnglishSuggestion))."
                    )
                )
            }
        }

        return JargonEvaluationResult(
            undefendedCount: undefendedEntries.count,
            explainedCount: explainedCount,
            undefendedEntries: undefendedEntries,
            flags: flags
        )
    }

    private func isJargonExplainedInContext(
        _ occurrence: JargonOccurrence,
        in analysis: TokenizedTextAnalysis
    ) -> Bool {
        // 检查当前句和紧邻前后句形成的局部解释上下文窗口
        let sentRangeStart = max(0, occurrence.sentenceIndex - 1)
        let sentRangeEnd = min(analysis.sentences.count - 1, occurrence.sentenceIndex + 1)
        guard sentRangeStart <= sentRangeEnd, !analysis.sentences.isEmpty else {
            return false
        }

        let sameSentence = analysis.sentences[occurrence.sentenceIndex]
        let lowerSame = sameSentence.text.lowercased()

        // 1) 同句内若术语后附有括号解释 `( ... )` 或破折号同位解释 `— ...` 且至少含 2 个词
        if hasParentheticalOrDashGloss(around: occurrence.charRange, in: analysis.sourceText) {
            return true
        }

        // 2) 同句中出现明示解释/类比桥接词（如 `"means"`, `"which is"`, `"in other words"`, `"like a"`），且存在实际解释词
        let sameSentWords = analysis.words(in: sameSentence)
        let hasExplanatoryBridge = lexicon.explanatoryBridgeMarkers.contains { marker in
            containsPhraseBoundary(marker, in: lowerSame)
        }
        if hasExplanatoryBridge && sameSentWords.filter({ !$0.isStopword }).count >= 4 {
            return true
        }

        // 3) 上下文窗口内命中该术语专属的通俗替换表达（例如 `periapsis` 附近出现了 `"closest point"` 或 `"nearest"`）
        var contextTextParts: [String] = []
        var contextWords: [TokenizedWord] = []
        for idx in sentRangeStart...sentRangeEnd {
            let s = analysis.sentences[idx]
            contextTextParts.append(s.text.lowercased())
            contextWords.append(contentsOf: analysis.words(in: s))
        }
        let contextText = contextTextParts.joined(separator: " ")
        let outsideWords = contextWords.filter { !occurrence.charRange.overlaps($0.characterRange) }

        for indicator in occurrence.entry.plainEnglishExplanationIndicators {
            if indicator.contains(" ") || indicator.contains("-") {
                if containsPhraseBoundary(indicator, in: contextText) {
                    return true
                }
            } else {
                let indLemma = tokenizer.lemmatizeWord(indicator)
                if outsideWords.contains(where: { $0.normalized == indicator || $0.lemma == indLemma }) {
                    return true
                }
            }
        }
        return false
    }

    private func hasParentheticalOrDashGloss(around termRange: Range<Int>, in sourceText: String) -> Bool {
        let total = sourceText.count
        let lookaheadEnd = min(total, termRange.upperBound + 80)
        guard termRange.upperBound < lookaheadEnd else { return false }
        let startIdx = sourceText.index(sourceText.startIndex, offsetBy: termRange.upperBound)
        let endIdx = sourceText.index(sourceText.startIndex, offsetBy: lookaheadEnd)
        let tail = String(sourceText[startIdx..<endIdx]).trimmingCharacters(in: .whitespaces)

        if tail.hasPrefix("("), let closeParen = tail.firstIndex(of: ")") {
            let inner = tail[tail.index(after: tail.startIndex)..<closeParen]
            let words = inner.split(whereSeparator: { $0.isWhitespace })
            if words.count >= 2 { return true }
        }
        if tail.hasPrefix("—") || tail.hasPrefix("--") || tail.hasPrefix(",") {
            let words = tail.split(whereSeparator: { $0.isWhitespace })
            if words.count >= 3 && (tail.contains("—") || tail.contains("which is") || tail.contains("meaning") || tail.contains("or ")) {
                return true
            }
        }
        return false
    }

    // MARK: - 4. 敷衍短语与常见物理误区检测

    /// 【职责说明】：封装单条敷衍表达或常见物理误区的匹配规则与原文子串。
    /// 【设计模式】：内部匹配结果记录。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct HandWavingMatch {
        let pattern: HandWavingPatternEntry
        let matchedPhrase: String
        let sentenceIndex: Int
    }

    /// 【职责说明】：汇总敷衍短语检测总扣分、高亮标记列表及涉及的句子序号。
    /// 【设计模式】：内部诊断中间载体。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct HandWavingResult {
        let totalPenalty: Double
        let matches: [HandWavingMatch]
        let flags: [ClaritySpanFlag]
        let sentenceIndices: Set<Int>
    }

    private func detectHandWavingPhrases(in analysis: TokenizedTextAnalysis) -> HandWavingResult {
        var totalPenalty = 0.0
        var matches: [HandWavingMatch] = []
        var flags: [ClaritySpanFlag] = []
        var hitSentences: Set<Int> = []
        var matchedRanges: [Range<Int>] = []

        for pattern in lexicon.handWavingPatterns {
            for phrase in pattern.phrases {
                let ranges = findWordBoundaryCharacterRanges(ofPhrase: phrase, in: analysis.sourceText)
                for range in ranges where !overlapsAny(range, with: matchedRanges) {
                    let sentIdx = analysis.sentence(containingCharacterOffset: range.lowerBound)?.index ?? 0
                    let sentence = sentIdx < analysis.sentences.count ? analysis.sentences[sentIdx] : nil
                    let sentWords = sentence.map { Array(analysis.words(in: $0)) } ?? []
                    let lowerSentence = sentence?.text.lowercased() ?? ""

                    // 若同句存在具体物理机理解释豁免词，则允许通过（避免误杀扎实解释）
                    if !pattern.mechanismContextExemptions.isEmpty {
                        let exempted = pattern.mechanismContextExemptions.contains { exemption in
                            if exemption.contains(" ") {
                                return containsPhraseBoundary(exemption, in: lowerSentence)
                            }
                            let exLemma = tokenizer.lemmatizeWord(exemption)
                            return sentWords.contains { !$0.characterRange.overlaps(range) && ($0.normalized == exemption || $0.lemma == exLemma) }
                        }
                        if exempted {
                            continue
                        }
                    }

                    matchedRanges.append(range)
                    let surfaceSlice = analysis.substring(forCharacterRange: range)
                    totalPenalty += pattern.penaltyPoints
                    hitSentences.insert(sentIdx)
                    matches.append(HandWavingMatch(pattern: pattern, matchedPhrase: surfaceSlice, sentenceIndex: sentIdx))
                    flags.append(
                        ClaritySpanFlag(
                            kind: .handWavingPhrase,
                            matchedPhrase: surfaceSlice,
                            startCharacterOffset: range.lowerBound,
                            endCharacterOffset: range.upperBound,
                            explanation: pattern.explanation,
                            remediationSuggestion: pattern.remediationSuggestion
                        )
                    )
                }
            }
        }
        return HandWavingResult(
            totalPenalty: totalPenalty,
            matches: matches,
            flags: flags,
            sentenceIndices: hitSentences
        )
    }

    // MARK: - 5. 循环定义（同义反复）检测

    /// 【职责说明】：汇总同义反复循环定义检测的总扣分、涉事句子及高亮标记。
    /// 【设计模式】：内部诊断中间载体。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct CircularDetectionResult {
        let totalPenalty: Double
        let sentences: [TokenizedSentence]
        let flags: [ClaritySpanFlag]
        let sentenceIndices: Set<Int>
    }

    private func detectCircularDefinitions(
        in analysis: TokenizedTextAnalysis,
        lesson: FeynmanLesson
    ) -> CircularDetectionResult {
        let echoRoots = Set(
            lesson.rubric.circularEchoRoots
                .flatMap { tokenizer.analyze($0).words.map { $0.lemma } }
                .filter { $0.count >= 3 }
        )
        let titleRoots = Set(
            tokenizer.analyze(lesson.title).words
                .filter { !$0.isStopword && $0.lemma.count >= 4 }
                .map { $0.lemma }
        )
        let allTargetRoots = echoRoots.union(titleRoots)

        var totalPenalty = 0.0
        var badSentences: [TokenizedSentence] = []
        var flags: [ClaritySpanFlag] = []
        var hitIndices: Set<Int> = []

        for sentence in analysis.sentences {
            let words = Array(analysis.words(in: sentence))
            guard words.count >= 3 else { continue }

            let isExplicitTautology = matchesExplicitTautologyPattern(words: words, targetRoots: allTargetRoots)
            let isEchoWithoutMechanism = matchesEchoWithoutMechanism(words: words, targetRoots: allTargetRoots)

            if isExplicitTautology || isEchoWithoutMechanism {
                totalPenalty += isExplicitTautology ? 18.0 : 14.0
                badSentences.append(sentence)
                hitIndices.insert(sentence.index)
                flags.append(
                    ClaritySpanFlag(
                        kind: .circularDefinition,
                        matchedPhrase: sentence.text,
                        startCharacterOffset: sentence.characterRange.lowerBound,
                        endCharacterOffset: sentence.characterRange.upperBound,
                        explanation: "This sentence defines or explains the phenomenon using its own label rather than explaining the underlying physical cause.",
                        remediationSuggestion: "Try rewriting this sentence without using the title word—describe what physically moves, bends, pulls, or speeds up."
                    )
                )
            }
        }

        return CircularDetectionResult(
            totalPenalty: totalPenalty,
            sentences: badSentences,
            flags: flags,
            sentenceIndices: hitIndices
        )
    }

    private func matchesExplicitTautologyPattern(
        words: [TokenizedWord],
        targetRoots: Set<String>
    ) -> Bool {
        // 检测 `"X ... is/happens/occurs/means ... X"` 同词根跨越因果/定义系动词反复回声且几乎无外部机理解释
        var lemmaCounts: [String: Int] = [:]
        var repeatedNonStopContentLemmas: Set<String> = []
        for word in words where !word.isStopword && word.lemma.count >= 4 {
            let updated = (lemmaCounts[word.lemma] ?? 0) + 1
            lemmaCounts[word.lemma] = updated
            if updated >= 2 {
                repeatedNonStopContentLemmas.insert(word.lemma)
            }
        }
        guard !repeatedNonStopContentLemmas.isEmpty else { return false }

        let hasDefinitionalBridge = words.contains { word in
            ["be", "mean", "happen", "occur", "cause", "define", "make"].contains(word.lemma)
        }
        guard hasDefinitionalBridge else { return false }

        let echoedTarget = !repeatedNonStopContentLemmas.isDisjoint(with: targetRoots)
        let nonEchoMechanismWords = words.filter { word in
            !word.isStopword
                && !repeatedNonStopContentLemmas.contains(word.lemma)
                && !targetRoots.contains(word.lemma)
                && !Self.tautologyCopulaFillers.contains(word.lemma)
        }
        return (echoedTarget && nonEchoMechanismWords.count <= 3) || nonEchoMechanismWords.count <= 1
    }

    private func matchesEchoWithoutMechanism(
        words: [TokenizedWord],
        targetRoots: Set<String>
    ) -> Bool {
        let echoHits = words.filter { targetRoots.contains($0.lemma) }
        guard !echoHits.isEmpty else { return false }
        let nonEchoMechanismWords = words.filter { word in
            !word.isStopword
                && !targetRoots.contains(word.lemma)
                && !Self.tautologyCopulaFillers.contains(word.lemma)
        }
        // 仅当句中含有 >= 2 个回声词且其它实质机制词汇不超过 2 个时判定为纯空转同义反复
        return echoHits.count >= 2 && nonEchoMechanismWords.count <= 2
    }

    // MARK: - 6. 锚点定量词、正向亮点与分数辅助

    private func countAnchorQuantities(_ anchors: [String], in analysis: TokenizedTextAnalysis) -> Int {
        Self.matchAnchorQuantities(anchors, in: analysis, tokenizer: tokenizer)
            .filter { $0 }
            .count
    }

    /// 【业务意图】：使用统一词干归一与多词边界规则判定草稿文本中各定量锚点（如 `7.66`、`420 km`）的命中状态。
    /// 【边界条件】：空草稿或空锚点安全返回对应数量的 `false` 布尔数组。
    /// 【副作用说明】：纯函数，无副作用。
    public static func matchAnchorQuantities(
        _ anchors: [String],
        in analysis: TokenizedTextAnalysis,
        tokenizer: OfflineMorphologyAndTokenizer
    ) -> [Bool] {
        guard !anchors.isEmpty else { return [] }
        let lowerText = analysis.sourceText.lowercased()
        let lemmaSet = Set(analysis.lemmaSequence)
        return anchors.map { anchor in
            let lower = anchor.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !lower.isEmpty else { return false }
            if lower.contains(" ") || lower.contains("-") || lower.contains("/") || lower.contains("°") {
                return lowerText.contains(lower)
            }
            let anchorLemma = tokenizer.lemmatizeWord(lower)
            return lemmaSet.contains(anchorLemma) || lowerText.contains(lower)
        }
    }

    private func buildVerifiedInsightFlags(
        in analysis: TokenizedTextAnalysis,
        conceptSentenceMap: [Int: Set<Int>],
        causalSentenceIndices: Set<Int>,
        circularSentenceIndices: Set<Int>,
        handWavingSentenceIndices: Set<Int>
    ) -> [ClaritySpanFlag] {
        var sentenceConceptCounts: [Int: Int] = [:]
        for (_, sentSet) in conceptSentenceMap {
            for sIdx in sentSet {
                sentenceConceptCounts[sIdx, default: 0] += 1
            }
        }

        let rankedSentences = analysis.sentences.filter { sentence in
            let sIdx = sentence.index
            return (sentenceConceptCounts[sIdx] ?? 0) >= 1
                && causalSentenceIndices.contains(sIdx)
                && !circularSentenceIndices.contains(sIdx)
                && !handWavingSentenceIndices.contains(sIdx)
                && sentence.wordCount >= 6
        }.sorted { lhs, rhs in
            let lCount = sentenceConceptCounts[lhs.index] ?? 0
            let rCount = sentenceConceptCounts[rhs.index] ?? 0
            if lCount != rCount { return lCount > rCount }
            return lhs.index < rhs.index
        }

        return rankedSentences.prefix(2).map { sentence in
            ClaritySpanFlag(
                kind: .verifiedInsight,
                matchedPhrase: sentence.text,
                startCharacterOffset: sentence.characterRange.lowerBound,
                endCharacterOffset: sentence.characterRange.upperBound,
                explanation: "Strong causal link connecting the physical mechanism directly to the observed outcome.",
                remediationSuggestion: "Keep this clear cause-and-effect framing as your structural anchor."
            )
        }
    }

    private func resolveNonOverlappingFlags(
        _ rawFlags: [(priority: Int, flag: ClaritySpanFlag)],
        totalCharCount: Int
    ) -> [ClaritySpanFlag] {
        let sorted = rawFlags.sorted { lhs, rhs in
            if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
            return lhs.flag.startCharacterOffset < rhs.flag.startCharacterOffset
        }

        var accepted: [ClaritySpanFlag] = []
        var usedRanges: [Range<Int>] = []

        for item in sorted {
            let s = min(totalCharCount, max(0, item.flag.startCharacterOffset))
            let e = min(totalCharCount, max(s, item.flag.endCharacterOffset))
            guard e > s else { continue }
            let candidateRange = s..<e
            guard !overlapsAny(candidateRange, with: usedRanges) else { continue }
            usedRanges.append(candidateRange)
            accepted.append(item.flag)
        }
        return accepted.sorted { $0.startCharacterOffset < $1.startCharacterOffset }
    }

    // MARK: - 7. 苏格拉底反向追问生成器

    private func buildEmptyDraftProbes(
        for lesson: FeynmanLesson,
        missingConcepts: [String],
        audience: AudienceProfile
    ) -> [SocraticProbePrompt] {
        let primaryConcept = missingConcepts.first ?? "Core Mechanism"
        return [
            SocraticProbePrompt(
                triggerFlagKind: .missingPhysicalMechanism,
                question: "Imagine a \(audience.displayName.lowercased()) asks: '\(lesson.coreQuestion)' What is the very first physical push, angle, or energy change you would point to?",
                hint: "Start with \(primaryConcept) and trace one clear step using 'because' or 'so'.",
                targetConcept: primaryConcept
            )
        ]
    }

    private func synthesizeSocraticProbes(
        lesson: FeynmanLesson,
        audience: AudienceProfile,
        missingConcepts: [String],
        undefendedEntries: [JargonTermEntry],
        handWavingMatches: [HandWavingMatch],
        circularMatches: [TokenizedSentence],
        missingBridge: Bool,
        toneNotes: [String]
    ) -> [SocraticProbePrompt] {
        var probes: [SocraticProbePrompt] = []

        if let circular = circularMatches.first {
            let forbiddenWords = lesson.rubric.circularEchoRoots.prefix(2).joined(separator: "' or '")
            let banPhrase = forbiddenWords.isEmpty ? "the lesson title words" : "'\(forbiddenWords)'"
            probes.append(
                SocraticProbePrompt(
                    triggerFlagKind: .circularDefinition,
                    question: "In '\(circular.text)', how would you re-explain what actually happens physically if you were banned from saying \(banPhrase)?",
                    hint: "Point to what speeds up, bends, stretches, or tilts before naming the phenomenon.",
                    targetConcept: "Non-Circular Mechanism"
                )
            )
        }

        if let hw = handWavingMatches.first {
            probes.append(
                SocraticProbePrompt(
                    triggerFlagKind: .handWavingPhrase,
                    question: "You wrote '\(hw.matchedPhrase)'—what concrete force, angle, or energy trade replaces that black box?",
                    hint: hw.pattern.remediationSuggestion,
                    targetConcept: hw.pattern.category.displayTitle
                )
            )
        }

        if missingBridge {
            probes.append(
                SocraticProbePrompt(
                    triggerFlagKind: .missingCausalBridge,
                    question: "Your notes list facts, but what connects them—why does step A physically force step B to happen?",
                    hint: "Bridge two clauses explicitly with 'because', 'which causes', or 'when X shrinks, Y increases'.",
                    targetConcept: "Causal Chain"
                )
            )
        }

        for concept in missingConcepts.prefix(2) {
            probes.append(
                SocraticProbePrompt(
                    triggerFlagKind: .missingPhysicalMechanism,
                    question: "How does '\(concept)' play a decisive role in \(lesson.title.lowercased())?",
                    hint: "Add one sentence explaining how '\(concept)' changes the outcome in the simulation.",
                    targetConcept: concept
                )
            )
        }

        if let jargon = undefendedEntries.first {
            probes.append(
                SocraticProbePrompt(
                    triggerFlagKind: .jargonUndefended,
                    question: "If your \(audience.displayName.lowercased()) asks what '\(jargon.canonicalTerm)' actually means in everyday life, how do you unpack it in six words?",
                    hint: "Try adding: '\(jargon.canonicalTerm), which means \(jargon.plainEnglishSuggestion)'.",
                    targetConcept: jargon.canonicalTerm
                )
            )
        }

        if probes.isEmpty, let firstNote = toneNotes.first {
            probes.append(
                SocraticProbePrompt(
                    triggerFlagKind: .verifiedInsight,
                    question: "Your core physics mechanism is solid. Could you refine it even further for a \(audience.displayName.lowercased())?",
                    hint: firstNote,
                    targetConcept: "Audience Polish"
                )
            )
        }

        return Array(probes.prefix(4))
    }

    private func buildSummaryVerdict(
        overallScore: Double,
        passed: Bool,
        policy: any AudienceDiagnosticPolicyStrategy,
        missingConcepts: [String],
        undefendedJargonCount: Int,
        hasCircular: Bool,
        hasHandWaving: Bool
    ) -> String {
        if passed {
            if overallScore >= 88.0 {
                return "Crystal-clear Feynman explanation for a \(policy.audience.displayName) listener—causal mechanism and intuition align cleanly."
            }
            return "Mastery threshold cleared for \(policy.audience.displayName). Tightening one detail could make it unforgettable."
        }
        if hasCircular {
            return "Circular logic detected: rebuild the explanation using concrete physical actions instead of repeating the term."
        }
        if hasHandWaving {
            return "Replace hand-waving phrases with the exact physical force, angle, or energy exchange."
        }
        if let jargonVerdict = policy.undefendedJargonFailureVerdict(undefendedCount: undefendedJargonCount) {
            return jargonVerdict
        }
        if let firstMissing = missingConcepts.first {
            return "Missing key causal link around '\(firstMissing)'. Connect how that quantity drives the outcome."
        }
        return "Expand your cause-and-effect chain and concrete quantities to cross the mastery threshold."
    }

    // MARK: - 精确子串扫描辅助方法

    private func findWordBoundaryCharacterRanges(ofPhrase phrase: String, in text: String) -> [Range<Int>] {
        guard !phrase.isEmpty, !text.isEmpty else { return [] }
        var results: [Range<Int>] = []
        var searchStart = text.startIndex

        while searchStart < text.endIndex,
              let foundRange = text.range(of: phrase, options: [.caseInsensitive, .diacriticInsensitive], range: searchStart..<text.endIndex) {
            let validLeft: Bool
            if foundRange.lowerBound == text.startIndex {
                validLeft = true
            } else {
                let prev = text[text.index(before: foundRange.lowerBound)]
                validLeft = !prev.isLetter && !prev.isNumber
            }

            let validRight: Bool
            if foundRange.upperBound == text.endIndex {
                validRight = true
            } else {
                let next = text[foundRange.upperBound]
                validRight = !next.isLetter && !next.isNumber
            }

            if validLeft && validRight {
                let startChar = text.distance(from: text.startIndex, to: foundRange.lowerBound)
                let endChar = text.distance(from: text.startIndex, to: foundRange.upperBound)
                results.append(startChar..<endChar)
            }
            searchStart = foundRange.upperBound
        }
        return results
    }

    private func containsPhraseBoundary(_ phrase: String, in text: String) -> Bool {
        !findWordBoundaryCharacterRanges(ofPhrase: phrase, in: text).isEmpty
    }

    private func overlapsAny(_ candidate: Range<Int>, with existing: [Range<Int>]) -> Bool {
        existing.contains { $0.overlaps(candidate) }
    }

    private func domainForModule(_ module: FeynmanModuleKind) -> JargonDomain {
        Self.domain(for: module)
    }

    /// 【业务意图】：将课程所属物理模块映射为专业术语词典的受管领域分组。
    /// 【边界条件】：覆盖全部 6 大核心课程模块枚举分支，绝不遗漏。
    /// 【副作用说明】：纯映射函数，供诊断引擎与教学教练门面共享单一真源。
    nonisolated public static func domain(for module: FeynmanModuleKind) -> JargonDomain {
        switch module {
        case .keplerianOrbits: return .astrodynamics
        case .spaceflightManeuvers: return .spaceflight
        case .seasonsGeometry: return .celestialGeometry
        case .moonTidesEclipses: return .tidesAndEclipses
        case .apparentSky: return .apparentSky
        case .telescopesOptics: return .opticsAndWave
        }
    }

    /// 【业务意图】：计算费曼解释稿允许进入及格判定和完整字数评估的最小下限字数。
    /// 【边界条件】：在保证至少 12 词底线的同时将门槛封顶在 16 词，确保 UI 与引擎判定完全同步。
    /// 【副作用说明】：纯函数，无副作用。
    nonisolated public static func minimumWordFloor(for rubric: FeynmanRubric) -> Int {
        max(12, min(rubric.minimumWordCount / 2, 16))
    }

    private static let explicitCausalPhrases: [String] = [
        "because of", "because", "therefore", "thus", "hence", "consequently",
        "as a result", "this means", "which means", "meaning that", "which causes",
        "caused by", "leads to", "results in", "so that", "in order to"
    ]

    private static let causalMechanismVerbs: Set<String> = [
        "cause", "force", "drive", "produce", "create", "prevent", "trade", "convert",
        "transfer", "accelerate", "decelerate", "bend", "refract", "stretch", "curve", "focus"
    ]

    private static let tautologyCopulaFillers: Set<String> = [
        "be", "mean", "happen", "occur", "cause", "define", "make", "thing", "way",
        "effect", "phenomenon", "process", "simply", "just", "only", "really", "actually"
    ]
}

/// 【职责说明】：执行基于词级最长公共子序列（LCS）的文本差分算法，用于比较学习者复述草稿与费曼黄金范文。
/// 【设计模式】：无状态文本差分引擎（Stateless LCS Diff Engine）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义并发安全规范。
public struct WordDiffEngine: Sendable {
    /// 【业务意图】：初始化词级差分比对引擎。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：对比学习者草稿与参考示范文本，生成按相邻同类型操作归并的 `[WordDiffSegment]` 序列。
    /// 【边界条件】：双方为空返回空数组；单方为空返回全插入或全删除片段；比较时忽略大小写与尾部标点差异，展示时保留对应文本风格。
    /// 【副作用说明】：纯函数。
    public func diff(studentDraft: String, modelAnswer: String) -> [WordDiffSegment] {
        let draftTokens = tokenizeDisplayWords(studentDraft)
        let modelTokens = tokenizeDisplayWords(modelAnswer)

        if draftTokens.isEmpty && modelTokens.isEmpty {
            return []
        }
        if draftTokens.isEmpty {
            return [WordDiffSegment(operation: .inserted, text: modelTokens.map(\.display).joined(separator: " "))]
        }
        if modelTokens.isEmpty {
            return [WordDiffSegment(operation: .removed, text: draftTokens.map(\.display).joined(separator: " "))]
        }

        // 若单篇极其冗长，按合理边界截断 DP 表以保证实时交互毫秒级响应
        let maxTokens = 450
        let left = Array(draftTokens.prefix(maxTokens))
        let right = Array(modelTokens.prefix(maxTokens))

        let m = left.count
        let n = right.count
        var dp = Array(repeating: Array(repeating: 0, count: n + 1), count: m + 1)

        for i in stride(from: m - 1, through: 0, by: -1) {
            for j in stride(from: n - 1, through: 0, by: -1) {
                if left[i].key == right[j].key {
                    dp[i][j] = 1 + dp[i + 1][j + 1]
                } else {
                    dp[i][j] = max(dp[i + 1][j], dp[i][j + 1])
                }
            }
        }

        var rawOps: [(WordDiffOperation, String)] = []
        rawOps.reserveCapacity(m + n)

        var i = 0
        var j = 0
        while i < m && j < n {
            if left[i].key == right[j].key {
                rawOps.append((.unchanged, right[j].display))
                i += 1
                j += 1
            } else if dp[i + 1][j] >= dp[i][j + 1] {
                rawOps.append((.removed, left[i].display))
                i += 1
            } else {
                rawOps.append((.inserted, right[j].display))
                j += 1
            }
        }
        while i < m {
            rawOps.append((.removed, left[i].display))
            i += 1
        }
        while j < n {
            rawOps.append((.inserted, right[j].display))
            j += 1
        }

        // 追加截断尾部（仅当极长文本超过 450 词时）
        if draftTokens.count > maxTokens {
            let tail = draftTokens.dropFirst(maxTokens).map(\.display).joined(separator: " ")
            rawOps.append((.removed, tail))
        }
        if modelTokens.count > maxTokens {
            let tail = modelTokens.dropFirst(maxTokens).map(\.display).joined(separator: " ")
            rawOps.append((.inserted, tail))
        }

        return coalesceSegments(rawOps)
    }

    /// 【职责说明】：承载词级差分引擎用于 LCS 对比的展示词形与小写比较键。
    /// 【设计模式】：内部差分词元结构。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct DiffToken {
        let display: String
        let key: String
    }

    private func tokenizeDisplayWords(_ text: String) -> [DiffToken] {
        text
            .split(whereSeparator: { $0.isWhitespace || $0.isNewline })
            .map { slice in
                let display = String(slice)
                let key = display
                    .trimmingCharacters(in: .punctuationCharacters)
                    .lowercased()
                return DiffToken(display: display, key: key.isEmpty ? display.lowercased() : key)
            }
    }

    private func coalesceSegments(_ ops: [(WordDiffOperation, String)]) -> [WordDiffSegment] {
        guard !ops.isEmpty else { return [] }
        var segments: [WordDiffSegment] = []
        var currentOp = ops[0].0
        var buffer: [String] = [ops[0].1]

        for idx in 1..<ops.count {
            let (op, token) = ops[idx]
            if op == currentOp {
                buffer.append(token)
            } else {
                segments.append(WordDiffSegment(operation: currentOp, text: buffer.joined(separator: " ")))
                currentOp = op
                buffer = [token]
            }
        }
        segments.append(WordDiffSegment(operation: currentOp, text: buffer.joined(separator: " ")))
        return segments
    }
}
