import Foundation

/// 【职责说明】：封装 FSRS v4.5 间隔重复调度算法所需的 17 个超参数向量与目标记忆保留率配置。
/// 【设计模式】：不可变参数配置值对象（Configuration Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与开闭原则(OCP)，支持后续版本或个性化遗忘参数无侵入替换。
public struct FSRSModelParameters: Sendable, Codable, Equatable, Hashable {
    /// FSRS v4.5 标准 17 维权重向量 `w[0...16]`。
    public let weights: [Double]
    /// 目标回忆保留率（默认 `0.90`，决定下次间隔天数排期）。
    public let desiredRetention: Double
    /// 单个记忆周期允许排期的最大间隔天数上限（默认 `36500` 天，即 100 年）。
    public let maximumIntervalDays: Double

    /// FSRS v4.5 开源基准默认权重向量（覆盖初始稳定性、初始难度、难度均值回归、成功增长与遗忘衰减）。
    public static let defaultV45Weights: [Double] = [
        0.4872, 1.4003, 3.7145, 13.8206,
        5.1618, 1.2298, 0.8975, 0.031,
        1.6474, 0.1367, 1.0461,
        2.1072, 0.0793, 0.3246, 1.587,
        0.2272, 2.8755
    ]

    /// 标准 FSRS v4.5 默认参数配置（90% 目标保留率）。
    public static let standardV45 = FSRSModelParameters()

    /// 【业务意图】：构建 FSRS v4.5 调度超参数集合。
    /// 【边界条件】：若传入权重数组不足 17 维，将安全补齐默认值；目标保留率钳制至 `[0.70, 0.99]`。
    /// 【副作用说明】：无。
    public init(
        weights: [Double] = FSRSModelParameters.defaultV45Weights,
        desiredRetention: Double = 0.90,
        maximumIntervalDays: Double = 36500.0
    ) {
        if weights.count == 17 {
            self.weights = weights
        } else {
            var padded = Self.defaultV45Weights
            for idx in 0..<min(17, weights.count) {
                padded[idx] = weights[idx]
            }
            self.weights = padded
        }
        self.desiredRetention = min(0.99, max(0.70, desiredRetention))
        self.maximumIntervalDays = max(1.0, maximumIntervalDays)
    }
}

/// 【职责说明】：实现完整的 **FSRS v4.5**（Free Spaced Repetition Scheduler）幂律遗忘曲线与稳定性-难度状态演进引擎。
/// 【设计模式】：策略模式具体实现（Concrete Strategy: FSRS v4.5）。
/// 【设计原则】：遵循开闭原则(OCP)、里氏替换原则(LSP)、单一职责原则(SRP)与纯确定性时钟注入规范。
public struct FSRSSchedulerEngine: SpacedRecallStrategy, Sendable {
    /// 幂律遗忘曲线常量因子 $19 / 81$（确保当 $t = S$ 时 $R(S, S) = 0.90$）。
    public static let powerLawFactor: Double = 19.0 / 81.0
    /// 幂律遗忘曲线衰减指数 $-0.5$。
    public static let powerLawDecay: Double = -0.5
    private static let secondsPerDay: TimeInterval = 86_400.0

    /// 调度策略可读名称。
    public var algorithmName: String { "FSRS v4.5" }

    /// 当前调度器使用的模型权重与保留率配置。
    public let parameters: FSRSModelParameters

    /// 【业务意图】：初始化 FSRS v4.5 间隔重复调度引擎。
    /// 【边界条件】：默认使用标准 `FSRSModelParameters.standardV45`（90% 保留率）。
    /// 【副作用说明】：纯值初始化。
    public init(parameters: FSRSModelParameters = .standardV45) {
        self.parameters = parameters
    }

    /// 【业务意图】：计算记忆卡片在目标时刻的瞬时可回忆概率 $R(t, S) = (1 + \frac{19}{81} \cdot \frac{t}{S})^{-0.5}$。
    /// 【边界条件】：未经过首次复习的新卡片、稳定性非正或尚未记录上次复习时间时返回 `1.0`；早于上次复习时刻的时间输入保护为 `0` 天流逝。
    /// 【副作用说明】：纯函数，无副作用。
    public func retrievability(card: RecallCard, at date: Date) -> Double {
        guard card.memoryState != .newCard,
              card.stabilityDays > 0.0,
              let lastReviewedAt = card.lastReviewedAt else {
            return 1.0
        }
        let elapsedDays = max(0.0, date.timeIntervalSince(lastReviewedAt) / Self.secondsPerDay)
        let denominator = 1.0 + Self.powerLawFactor * (elapsedDays / max(0.01, card.stabilityDays))
        let probability = pow(denominator, Self.powerLawDecay)
        return min(1.0, max(0.0, probability))
    }

    /// 【业务意图】：在不改动卡片持久化对象的前提下，预演各档评分（Again / Hard / Good / Easy）对应的新间隔天数。
    /// 【边界条件】：始终保证返回有限正值且满足单调顺序 `Again <= Hard <= Good <= Easy`。
    /// 【副作用说明】：纯函数。
    public func previewIntervalDays(
        for card: RecallCard,
        grade: RecallGrade,
        reviewDate: Date
    ) -> Double {
        let simulated = scheduleNextReview(
            card: card,
            grade: grade,
            confidencePercent: card.lastConfidencePercent,
            reviewDate: reviewDate
        )
        return simulated.scheduledDays
    }

    /// 【业务意图】：根据学习者本次主动回忆评分与间隔时间，计算更新后的 FSRS 稳定性 $S$、难度 $D$、记忆周期状态及下次到期日期。
    /// 【边界条件】：新卡片初始化稳定性和难度；同日快速复习保持单调间距递增；遗忘复位保留部分记忆痕而非归零。
    /// 【副作用说明】：纯值转换，返回更新后的 `RecallCard` 副本。
    public func scheduleNextReview(
        card: RecallCard,
        grade: RecallGrade,
        confidencePercent: Int?,
        reviewDate: Date
    ) -> RecallCard {
        let w = parameters.weights
        let rating = grade.fsrsRatingValue

        let elapsedDays: Double
        if let lastReviewed = card.lastReviewedAt, card.memoryState != .newCard {
            elapsedDays = max(0.0, reviewDate.timeIntervalSince(lastReviewed) / Self.secondsPerDay)
        } else {
            elapsedDays = 0.0
        }

        let newStability: Double
        let newDifficulty: Double
        let nextMemoryState: RecallCardMemoryState
        let nextRepetitions: Int
        let nextLapses: Int

        if card.memoryState == .newCard || card.stabilityDays <= 0.0 {
            newStability = initialStability(forRating: rating, weights: w)
            newDifficulty = initialDifficulty(forRating: rating, weights: w)
            nextRepetitions = (grade == .again) ? 0 : 1
            nextLapses = (grade == .again) ? card.lapses + 1 : card.lapses
            switch grade {
            case .again:
                nextMemoryState = .learning
            case .hard:
                nextMemoryState = .learning
            case .good, .easy:
                nextMemoryState = .review
            }
        } else {
            let currentR = retrievability(card: card, at: reviewDate)
            newDifficulty = nextDifficulty(currentDifficulty: card.difficulty, rating: rating, weights: w)

            if grade == .again {
                newStability = stabilityAfterLapse(
                    difficulty: newDifficulty,
                    stability: card.stabilityDays,
                    retrievability: currentR,
                    weights: w
                )
                nextRepetitions = card.repetitions
                nextLapses = card.lapses + 1
                nextMemoryState = .relearning
            } else {
                newStability = stabilityAfterSuccess(
                    difficulty: newDifficulty,
                    stability: card.stabilityDays,
                    retrievability: currentR,
                    elapsedDays: elapsedDays,
                    grade: grade,
                    weights: w
                )
                nextRepetitions = card.repetitions + 1
                nextLapses = card.lapses
                nextMemoryState = .review
            }
        }

        let scheduledDays = computeMonotonicScheduledDays(
            card: card,
            grade: grade,
            newStability: newStability,
            newDifficulty: newDifficulty,
            elapsedDays: elapsedDays
        )

        let nextDueDate = reviewDate.addingTimeInterval(scheduledDays * Self.secondsPerDay)
        var updated = card
        updated.dueDate = nextDueDate
        updated.lastReviewedAt = reviewDate
        updated.stabilityDays = newStability
        updated.difficulty = newDifficulty
        updated.elapsedDays = elapsedDays
        updated.scheduledDays = scheduledDays
        updated.repetitions = nextRepetitions
        updated.lapses = nextLapses
        updated.memoryState = nextMemoryState
        if let confidencePercent {
            updated.lastConfidencePercent = min(100, max(0, confidencePercent))
        }
        updated.lastWasCorrect = (grade != .again)
        return updated
    }

    /// 【业务意图】：根据任意稳定性 $S$ 与期望记忆保留率 $r$ 反解幂律遗忘曲线得到计划间隔天数 $I(r, S)$。
    /// 【边界条件】：结果限制在 `[0.01, parameters.maximumIntervalDays]` 区间内。
    /// 【副作用说明】：纯函数。
    public func intervalDays(forStability stabilityDays: Double, desiredRetention: Double? = nil) -> Double {
        let r = min(0.99, max(0.70, desiredRetention ?? parameters.desiredRetention))
        let raw = (stabilityDays / Self.powerLawFactor) * (pow(r, -2.0) - 1.0)
        return min(parameters.maximumIntervalDays, max(0.01, raw))
    }

    /// 【业务意图】：对当前复习卡片集合按记忆紧迫度排序（到期时间越久、可回忆概率 $R$ 越低越靠前）。
    /// 【边界条件】：`includeUpcoming == false` 时仅返回 `dueDate <= date` 的到期卡片。
    /// 【副作用说明】：纯查询排序。
    public func prioritizedCards(
        from cards: [RecallCard],
        at date: Date,
        includeUpcoming: Bool = false
    ) -> [RecallCard] {
        let filtered = includeUpcoming ? cards : cards.filter { $0.dueDate <= date }
        return filtered.sorted { lhs, rhs in
            let rL = retrievability(card: lhs, at: date)
            let rR = retrievability(card: rhs, at: date)
            if abs(rL - rR) > 0.0001 {
                return rL < rR
            }
            if lhs.dueDate != rhs.dueDate {
                return lhs.dueDate < rhs.dueDate
            }
            return lhs.lessonID < rhs.lessonID
        }
    }

    // MARK: - FSRS v4.5 核心数学公式实现

    private func initialStability(forRating rating: Int, weights w: [Double]) -> Double {
        let idx = min(3, max(0, rating - 1))
        return max(0.1, w[idx])
    }

    private func initialDifficulty(forRating rating: Int, weights w: [Double]) -> Double {
        let raw = w[4] - Double(rating - 3) * w[5]
        return clampDifficulty(raw)
    }

    private func nextDifficulty(currentDifficulty d: Double, rating: Int, weights w: [Double]) -> Double {
        let dPrime = d - w[6] * Double(rating - 3)
        let anchorD0 = initialDifficulty(forRating: 4, weights: w)
        let meanReverted = w[7] * anchorD0 + (1.0 - w[7]) * dPrime
        return clampDifficulty(meanReverted)
    }

    private func stabilityAfterSuccess(
        difficulty d: Double,
        stability s: Double,
        retrievability r: Double,
        elapsedDays: Double,
        grade: RecallGrade,
        weights w: [Double]
    ) -> Double {
        let hardPenalty = (grade == .hard) ? w[15] : 1.0
        let easyBonus = (grade == .easy) ? w[16] : 1.0
        let growthTerm = exp(w[8])
            * (11.0 - d)
            * pow(max(0.1, s), -w[9])
            * (exp(w[10] * (1.0 - r)) - 1.0)
            * hardPenalty
            * easyBonus
        var updated = s * (1.0 + growthTerm)

        // 当日近零间隔重复复习保护：当 elapsed 极小使 R≈1 导致增长项趋零时，按评分档位提供平滑微幅阶梯区分
        if elapsedDays < 0.25 && growthTerm < 0.02 {
            let microFactor: Double
            switch grade {
            case .again: microFactor = 0.50
            case .hard: microFactor = 1.02
            case .good: microFactor = 1.15
            case .easy: microFactor = 1.45
            }
            updated = max(updated, s * microFactor)
        }
        return min(parameters.maximumIntervalDays * 2.0, max(0.1, updated))
    }

    private func stabilityAfterLapse(
        difficulty d: Double,
        stability s: Double,
        retrievability r: Double,
        weights w: [Double]
    ) -> Double {
        let decayed = w[11]
            * pow(d, -w[12])
            * (pow(max(0.1, s) + 1.0, w[13]) - 1.0)
            * exp(w[14] * (1.0 - r))
        return max(0.1, min(s, decayed))
    }

    private func computeMonotonicScheduledDays(
        card: RecallCard,
        grade: RecallGrade,
        newStability: Double,
        newDifficulty: Double,
        elapsedDays: Double
    ) -> Double {
        let rawInterval = intervalDays(forStability: newStability)
        if grade == .again {
            // 遗忘卡片排入当日短期再学习步骤（10 分钟 ~ 12 小时内），且严格短于 Hard 间隔
            let relearnStep = min(0.5, max(10.0 / 1440.0, rawInterval * 0.25))
            return relearnStep
        }

        if card.memoryState == .newCard || card.stabilityDays <= 0.0 {
            return rawInterval
        }

        // 确保非遗忘档位保持 Hard < Good < Easy 严格递增单调性
        let w = parameters.weights
        let currentR = retrievability(card: card, at: (card.lastReviewedAt ?? card.dueDate).addingTimeInterval(elapsedDays * Self.secondsPerDay))
        switch grade {
        case .hard:
            return max(0.25, rawInterval)
        case .good:
            let hardStability = stabilityAfterSuccess(
                difficulty: clampDifficulty(newDifficulty + w[6]),
                stability: card.stabilityDays,
                retrievability: currentR,
                elapsedDays: elapsedDays,
                grade: .hard,
                weights: w
            )
            let hardDays = max(0.25, intervalDays(forStability: hardStability))
            return max(hardDays + 0.05, rawInterval)
        case .easy:
            let goodStability = stabilityAfterSuccess(
                difficulty: clampDifficulty(newDifficulty + w[6]),
                stability: card.stabilityDays,
                retrievability: currentR,
                elapsedDays: elapsedDays,
                grade: .good,
                weights: w
            )
            let goodDays = max(0.30, intervalDays(forStability: goodStability))
            return max(goodDays + 0.10, rawInterval)
        case .again:
            return min(0.5, max(10.0 / 1440.0, rawInterval * 0.25))
        }
    }

    private func clampDifficulty(_ value: Double) -> Double {
        min(10.0, max(1.0, value))
    }
}

/// 【职责说明】：汇总元认知自信校准分析的完整指标（布莱尔评分、期望校准误差、过度自信偏差与 10 分桶校准曲线）。
/// 【设计模式】：分析报告数据传输对象（Calibration Analytics DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct CalibrationAnalysisReport: Sendable, Codable, Equatable {
    /// 纳入统计的样本总条数（包含直觉押注与主动回忆主观把握度）。
    public let sampleCount: Int
    /// 全局客观正确率（`0.0 ~ 1.0`）。
    public let overallAccuracyFraction: Double
    /// 全部样本的事前平均自信度（`0.0 ~ 1.0`）。
    public let meanConfidenceFraction: Double
    /// 布莱尔评分 $\frac{1}{N}\sum(p_i - y_i)^2$（`0.0 ~ 1.0`，越低越精准）。
    public let brierScore: Double
    /// 期望校准误差 ECE（按样本量加权的 10 桶偏差均值，`0.0 ~ 1.0`）。
    public let expectedCalibrationError: Double
    /// 最大分桶校准偏差 MCE（非空桶中的最大偏移，`0.0 ~ 1.0`）。
    public let maximumCalibrationError: Double
    /// 自信偏差（`meanConfidence - overallAccuracy`，正值表示过度自信，负值表示低估自己）。
    public let overconfidenceBias: Double
    /// 高把握度盲目失误率（自信 >= 60% 却答错的样本占总样本比例，`0.0 ~ 1.0`）。
    public let overconfidenceRate: Double
    /// 面向组件展示的整数校准精确度（`0 ~ 100`，`100 * (1 - ECE)`，无数据时为 `0`）。
    public let calibrationAccuracyPercent: Int
    /// 固定 10 档置信区间分桶统计（`0-10%` 到 `90-100%`）。
    public let buckets: [CalibrationBucketStats]

    /// 指示是否存在足够样本可供绘制真实曲线。
    public var hasSamples: Bool { sampleCount > 0 }

    /// 【业务意图】：构建元认知自信校准汇总分析报告。
    /// 【边界条件】：所有比率指标均安全钳制至对应数学域 `[0, 1]` 或 `[-1, 1]`。
    /// 【副作用说明】：无。
    public init(
        sampleCount: Int,
        overallAccuracyFraction: Double,
        meanConfidenceFraction: Double,
        brierScore: Double,
        expectedCalibrationError: Double,
        maximumCalibrationError: Double,
        overconfidenceBias: Double,
        overconfidenceRate: Double,
        calibrationAccuracyPercent: Int,
        buckets: [CalibrationBucketStats]
    ) {
        self.sampleCount = max(0, sampleCount)
        self.overallAccuracyFraction = min(1.0, max(0.0, overallAccuracyFraction))
        self.meanConfidenceFraction = min(1.0, max(0.0, meanConfidenceFraction))
        self.brierScore = min(1.0, max(0.0, brierScore))
        self.expectedCalibrationError = min(1.0, max(0.0, expectedCalibrationError))
        self.maximumCalibrationError = min(1.0, max(0.0, maximumCalibrationError))
        self.overconfidenceBias = min(1.0, max(-1.0, overconfidenceBias))
        self.overconfidenceRate = min(1.0, max(0.0, overconfidenceRate))
        self.calibrationAccuracyPercent = min(100, max(0, calibrationAccuracyPercent))
        self.buckets = buckets
    }

    /// 无样本时的纯净空校准报告。
    public static let empty = MetacognitiveCalibrationAnalyzer().analyze([])
}

/// 【职责说明】：计算学习者主观把握度与客观物理验证正误之间的校准曲线、布莱尔评分、ECE 误差与过度自信诊断。
/// 【设计模式】：无状态统计分析器（Stateless Statistical Analyzer）。
/// 【设计原则】：遵循单一职责原则(SRP)与零副作用纯计算规范。
public struct MetacognitiveCalibrationAnalyzer: Sendable {
    /// 【业务意图】：初始化元认知校准分析器。
    /// 【边界条件】：无外部状态依赖。
    /// 【副作用说明】：无。
    public init() {}

    /// 【业务意图】：对 `[CalibrationSampleRecord]` 执行 10 分桶概率校准统计与布莱尔评分分解。
    /// 【边界条件】：空样本集合安全返回 10 个零样本参考分桶及 `0.0` Brier / ECE，绝不出现除零 NaN。
    /// 【副作用说明】：纯函数，无副作用。
    public func analyze(_ samples: [CalibrationSampleRecord]) -> CalibrationAnalysisReport {
        var binSamples: [[CalibrationSampleRecord]] = Array(repeating: [], count: 10)
        for sample in samples {
            let bucketIndex = min(9, max(0, sample.confidencePercent / 10))
            binSamples[bucketIndex].append(sample)
        }

        var buckets: [CalibrationBucketStats] = []
        buckets.reserveCapacity(10)

        var eceAccumulator = 0.0
        var mce = 0.0
        let totalCount = samples.count

        for binIdx in 0..<10 {
            let lower = binIdx * 10
            let upper = (binIdx == 9) ? 100 : (lower + 9)
            let id = "\(lower)-\((binIdx + 1) * 10)"
            let group = binSamples[binIdx]
            let n = group.count

            if n == 0 {
                let nominalMidpoint = (Double(lower) + (binIdx == 9 ? 100.0 : Double(upper + 1))) / 200.0
                buckets.append(
                    CalibrationBucketStats(
                        id: id,
                        confidenceLowerBound: lower,
                        confidenceUpperBound: upper,
                        sampleCount: 0,
                        correctCount: 0,
                        observedAccuracyFraction: 0.0,
                        expectedConfidenceFraction: nominalMidpoint
                    )
                )
            } else {
                let correctCount = group.reduce(0) { $0 + ($1.wasCorrect ? 1 : 0) }
                let observedAcc = Double(correctCount) / Double(n)
                let expectedConf = group.reduce(0.0) { $0 + Double($1.confidencePercent) / 100.0 } / Double(n)
                let gap = abs(expectedConf - observedAcc)
                eceAccumulator += (Double(n) / Double(totalCount)) * gap
                mce = max(mce, gap)

                buckets.append(
                    CalibrationBucketStats(
                        id: id,
                        confidenceLowerBound: lower,
                        confidenceUpperBound: upper,
                        sampleCount: n,
                        correctCount: correctCount,
                        observedAccuracyFraction: observedAcc,
                        expectedConfidenceFraction: expectedConf
                    )
                )
            }
        }

        guard totalCount > 0 else {
            return CalibrationAnalysisReport(
                sampleCount: 0,
                overallAccuracyFraction: 0.0,
                meanConfidenceFraction: 0.0,
                brierScore: 0.0,
                expectedCalibrationError: 0.0,
                maximumCalibrationError: 0.0,
                overconfidenceBias: 0.0,
                overconfidenceRate: 0.0,
                calibrationAccuracyPercent: 0,
                buckets: buckets
            )
        }

        var sumBrier = 0.0
        var sumConfidence = 0.0
        var totalCorrect = 0
        var highConfMisses = 0

        for sample in samples {
            let p = Double(sample.confidencePercent) / 100.0
            let y = sample.wasCorrect ? 1.0 : 0.0
            let diff = p - y
            sumBrier += diff * diff
            sumConfidence += p
            if sample.wasCorrect {
                totalCorrect += 1
            } else if sample.confidencePercent >= 60 {
                highConfMisses += 1
            }
        }

        let nDouble = Double(totalCount)
        let overallAcc = Double(totalCorrect) / nDouble
        let meanConf = sumConfidence / nDouble
        let brier = sumBrier / nDouble
        let bias = meanConf - overallAcc
        let overconfRate = Double(highConfMisses) / nDouble
        let accuracyPct = Int(((1.0 - min(1.0, eceAccumulator)) * 100.0).rounded())

        return CalibrationAnalysisReport(
            sampleCount: totalCount,
            overallAccuracyFraction: overallAcc,
            meanConfidenceFraction: meanConf,
            brierScore: brier,
            expectedCalibrationError: eceAccumulator,
            maximumCalibrationError: mce,
            overconfidenceBias: bias,
            overconfidenceRate: overconfRate,
            calibrationAccuracyPercent: accuracyPct,
            buckets: buckets
        )
    }

    /// 【业务意图】：生成描述学习者元认知校准倾向的英文可读诊断建议摘要。
    /// 【边界条件】：无数据时给出引导押注文案；存在偏差时定量区分过度自信、过度保守或精准校准。
    /// 【副作用说明】：纯函数。
    public func diagnosticSummary(for report: CalibrationAnalysisReport) -> String {
        guard report.sampleCount > 0 else {
            return "Lock predictions in Stage 1 or rate confidence during Recall reviews to plot your calibration curve."
        }
        let biasPct = Int((abs(report.overconfidenceBias) * 100.0).rounded())
        if report.overconfidenceBias > 0.08 {
            return "Overconfidence bias of +\(biasPct)%: your intuition feels slightly surer than physical verification confirms."
        } else if report.overconfidenceBias < -0.08 {
            return "Underconfidence bias of -\(biasPct)%: your physical instincts are outperforming your self-ratings."
        } else {
            return "Well-calibrated intuition (\(report.calibrationAccuracyPercent)% calibration accuracy across \(report.sampleCount) checks)."
        }
    }
}
