import Foundation

/// 【职责说明】：提供完全确定性的 64 位 SplitMix64 伪随机数生成器与科研采样工具，服务于物理扰动、光线蒙特卡洛瞳孔采样与参数扫描。
/// 【设计模式】：值语义生成器（Deterministic PRNG Value Type）。
/// 【设计原则】：遵循单一职责原则(SRP)与可复现科学计算规范，避免依赖系统非确定随机源。
public struct SplitMix64Generator: Sendable, Hashable, Codable {
    /// 内部 64 位状态寄存值。
    public private(set) var state: UInt64

    /// 【业务意图】：使用给定 64 位种子初始化确定性 PRNG。
    /// 【边界条件】：当 `seed == 0` 时自动应用黄金比例偏移量，防止退化停滞。
    /// 【副作用说明】：无外部副作用。
    public init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    /// 【业务意图】：使用稳定字符串标识派生确定性种子（采用 FNV-1a 64 位哈希）。
    /// 【边界条件】：空字符串映射到标准 FNV 偏移基值后再经 SplitMix 混淆一次。
    /// 【副作用说明】：纯计算构造。
    public init(domainLabel: String) {
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in domainLabel.utf8 {
            hash ^= UInt64(byte)
            hash &*= 0x0000_0100_0000_01B3
        }
        self.init(seed: hash)
    }

    /// 【业务意图】：步进状态并输出下一个均匀分布的 64 位无符号整数。
    /// 【边界条件】：覆盖完整 `0...UInt64.max` 值域，周期为 $2^{64}$。
    /// 【副作用说明】：推进内部 `state`。
    public mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// 【业务意图】：生成半开区间 `[0.0, 1.0)` 上具备 53 位 IEEE-754 尾数精度的均匀分布浮点数。
    /// 【边界条件】：返回值严格满足 `0.0 <= value < 1.0`。
    /// 【副作用说明】：推进内部 `state`。
    public mutating func nextUnitDouble() -> Double {
        let top53 = nextUInt64() >> 11
        return Double(top53) * (1.0 / 9_007_199_254_740_992.0)
    }

    /// 【业务意图】：生成指定闭区间内的均匀分布双精度浮点数。
    /// 【边界条件】：若区间下界等于上界，仍会消耗一次随机步进以维持流同步，并返回下界。
    /// 【副作用说明】：推进内部 `state`。
    public mutating func nextDouble(in range: ClosedRange<Double>) -> Double {
        let u = nextUnitDouble()
        let span = range.upperBound - range.lowerBound
        return span <= 0 ? range.lowerBound : range.lowerBound + u * span
    }

    /// 【业务意图】：在给定整数闭区间内使用无偏差拒绝采样生成均匀随机整数。
    /// 【边界条件】：单元素区间直接返回唯一值；避免传统取模造成的低位偏差。
    /// 【副作用说明】：推进内部 `state` 至少一次。
    public mutating func nextInt(in range: ClosedRange<Int>) -> Int {
        let span = UInt64(bitPattern: Int64(range.upperBound) &- Int64(range.lowerBound))
        guard span > 0 else {
            _ = nextUInt64()
            return range.lowerBound
        }
        let bucketCount = span &+ 1
        if bucketCount == 0 {
            return Int(bitPattern: UInt(truncatingIfNeeded: nextUInt64()))
        }
        let threshold = (0 &- bucketCount) % bucketCount
        while true {
            let candidate = nextUInt64()
            if candidate >= threshold {
                let offset = candidate % bucketCount
                return Int(Int64(range.lowerBound) &+ Int64(bitPattern: offset))
            }
        }
    }

    /// 【业务意图】：按指定成功概率生成伯努利布尔样本。
    /// 【边界条件】：概率裁剪在 `[0.0, 1.0]` 区间内。
    /// 【副作用说明】：推进内部 `state`。
    public mutating func nextBool(probability: Double = 0.5) -> Bool {
        let clamped = min(1.0, max(0.0, probability))
        return nextUnitDouble() < clamped
    }

    /// 【业务意图】：使用 Box-Muller 极坐标变换生成一对独立标准正态分布随机变量 $N(0, 1)$。
    /// 【边界条件】：将 `u1` 钳制至最小正阈值 `1e-15`，防止 `log(0)` 产生无穷大。
    /// 【副作用说明】：推进内部 `state` 两次。
    public mutating func nextGaussianPair() -> (Double, Double) {
        let u1 = max(1e-15, nextUnitDouble())
        let u2 = nextUnitDouble()
        let radius = sqrt(-2.0 * log(u1))
        let theta = 2.0 * Double.pi * u2
        return (radius * cos(theta), radius * sin(theta))
    }

    /// 【业务意图】：生成指定均值与标准差的高斯正态分布随机数。
    /// 【边界条件】：标准差非正时仍步进流并返回均值。
    /// 【副作用说明】：推进内部 `state` 两次。
    public mutating func nextGaussian(mean: Double = 0.0, standardDeviation: Double = 1.0) -> Double {
        let (z0, _) = nextGaussianPair()
        guard standardDeviation > 0 else { return mean }
        return mean + z0 * standardDeviation
    }

    /// 【业务意图】：生成入瞳圆形光阑内的均匀随机坐标（用于光学蒙特卡洛点列图采样）。
    /// 【边界条件】：使用平方根径向映射保证面积密度均匀；`apertureRadius <= 0` 时返回原点。
    /// 【副作用说明】：推进内部 `state` 两次。
    public mutating func nextCircularPupilOffset(apertureRadius: Double) -> (x: Double, y: Double) {
        let uRadius = nextUnitDouble()
        let uAngle = nextUnitDouble()
        guard apertureRadius > 0 else { return (0.0, 0.0) }
        let r = apertureRadius * sqrt(uRadius)
        let theta = 2.0 * Double.pi * uAngle
        return (r * cos(theta), r * sin(theta))
    }

    /// 【业务意图】：构建多层拉丁超立方采样矩阵，用于敏感度分析与故障参数清扫。
    /// 【边界条件】：`dimensions <= 0` 或 `strataCount <= 0` 时返回空数组。
    /// 【副作用说明】：按维度进行分层洗牌，推进内部 `state`。
    public mutating func latinHypercubeSamples(dimensions: Int, strataCount: Int) -> [[Double]] {
        guard dimensions > 0, strataCount > 0 else { return [] }
        var columns: [[Double]] = []
        columns.reserveCapacity(dimensions)
        let invStrata = 1.0 / Double(strataCount)
        for _ in 0..<dimensions {
            var strataValues = (0..<strataCount).map { stratum in
                (Double(stratum) + nextUnitDouble()) * invStrata
            }
            strataValues = shuffled(strataValues)
            columns.append(strataValues)
        }
        return (0..<strataCount).map { row in
            (0..<dimensions).map { col in columns[col][row] }
        }
    }

    /// 【业务意图】：为轨道初始条件生成物理扰动三元组（半长轴相对微扰、离心率微扰、倾角角度微扰）。
    /// 【边界条件】：所有抖动幅值取绝对值，确保标准差非负。
    /// 【副作用说明】：推进内部 `state`。
    public mutating func nextOrbitalPerturbation(
        semiMajorRelativeSigma: Double,
        eccentricitySigma: Double,
        inclinationDegSigma: Double
    ) -> (semiMajorMultiplier: Double, eccentricityDelta: Double, inclinationDeltaDeg: Double) {
        let smaNoise = nextGaussian(mean: 0.0, standardDeviation: abs(semiMajorRelativeSigma))
        let eccNoise = nextGaussian(mean: 0.0, standardDeviation: abs(eccentricitySigma))
        let incNoise = nextGaussian(mean: 0.0, standardDeviation: abs(inclinationDegSigma))
        return (
            semiMajorMultiplier: max(0.1, 1.0 + smaNoise),
            eccentricityDelta: eccNoise,
            inclinationDeltaDeg: incNoise
        )
    }

    /// 【业务意图】：采用 Fisher-Yates 算法对任意数组执行确定性原地等价洗牌。
    /// 【边界条件】：元素少于 2 个时直接原样返回。
    /// 【副作用说明】：推进内部 `state`。
    public mutating func shuffled<Element>(_ items: [Element]) -> [Element] {
        guard items.count > 1 else { return items }
        var copy = items
        for idx in stride(from: copy.count - 1, through: 1, by: -1) {
            let swapIdx = nextInt(in: 0...idx)
            if idx != swapIdx {
                copy.swapAt(idx, swapIdx)
            }
        }
        return copy
    }

    /// 【业务意图】：在不改变父生成器的情况下，根据盐值派生彼此独立的子随机流。
    /// 【边界条件】：支持任意 `UInt64` 盐值，保证雪崩混淆充分。
    /// 【副作用说明】：纯函数，无副作用。
    public func forked(salt: UInt64) -> SplitMix64Generator {
        var temp = SplitMix64Generator(seed: state ^ (salt &* 0xD6E8_FEB8_6659_FD93))
        let derivedSeed = temp.nextUInt64() ^ temp.nextUInt64().rotateLeft(by: 17)
        return SplitMix64Generator(seed: derivedSeed)
    }
}

private extension UInt64 {
    /// 循环左移辅助函数，用于子流雪崩扩散。
    func rotateLeft(by bits: Int) -> UInt64 {
        let shift = bits & 63
        return (self << shift) | (self >> (64 - shift))
    }
}
