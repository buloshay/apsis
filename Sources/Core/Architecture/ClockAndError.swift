import Foundation
import os

/// 【职责说明】：为领域计算、状态流转与持久化时间线提供可替换的时钟抽象。
/// 【设计模式】：依赖倒置抽象接口（Protocol Abstraction）+ 策略替换。
/// 【设计原则】：遵循依赖倒置原则(DIP)与里氏替换原则(LSP)，消除视图和引擎对系统全局时钟的隐式耦合。
public protocol ClockProtocol: Sendable {
    /// 获取当前绝对时间戳。
    var now: Date { get }

    /// 获取用于性能采样与耗时间隔测量的单调纳秒计数。
    var monotonicNanoseconds: UInt64 { get }

    /// 计算在当前时钟基准上偏移指定秒数后的日期。
    func date(addingSeconds seconds: TimeInterval) -> Date

    /// 计算从较早时间点到当前时刻经过的秒数。
    func elapsedSeconds(since earlier: Date) -> TimeInterval
}

/// 【职责说明】：为 `ClockProtocol` 提供基于主时钟的相对偏移与经过时长通用扩展运算。
/// 【设计模式】：协议扩展默认实现（Protocol Extension）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public extension ClockProtocol {
    /// 【业务意图】：提供统一的相对时间偏移计算，避免调用方手写时间戳算术。
    /// 【边界条件】：允许正负秒数输入，返回标准 `Date` 值。
    /// 【副作用说明】：纯函数，无副作用。
    func date(addingSeconds seconds: TimeInterval) -> Date {
        now.addingTimeInterval(seconds)
    }

    /// 【业务意图】：计算给定历史日期至当前时刻的时间跨度（秒）。
    /// 【边界条件】：若 `earlier` 晚于当前时间，将返回负值。
    /// 【副作用说明】：纯函数，无副作用。
    func elapsedSeconds(since earlier: Date) -> TimeInterval {
        now.timeIntervalSince(earlier)
    }
}

/// 【职责说明】：生产环境使用的系统真实时钟实现。
/// 【设计模式】：无状态适配器（Stateless Adapter）。
/// 【设计原则】：遵循单一职责原则(SRP)与里氏替换原则(LSP)。
public struct SystemClock: ClockProtocol, Sendable {
    /// 【业务意图】：初始化生产环境系统真实时钟适配器实例。
    /// 【边界条件】：无外部状态或持久化依赖。
    /// 【副作用说明】：纯值构造，无副作用。
    public init() {}

    /// 【业务意图】：向核心调度与进度模块提供标准系统墙上时钟快照。
    /// 【边界条件】：可能受系统校时与时区切换影响，不可用于高频精度计时。
    /// 【副作用说明】：只读访问系统时钟，无副作用。
    public var now: Date {
        Date()
    }

    /// 【业务意图】：向交互层提供单调递增的内核级运行时间基准，用于防抖与延迟遥测。
    /// 【边界条件】：不受系统墙上时间回拨影响，跨重启清零。
    /// 【副作用说明】：只读系统运行计数，无副作用。
    public var monotonicNanoseconds: UInt64 {
        DispatchTime.now().uptimeNanoseconds
    }
}

/// 【职责说明】：用于确定性单元测试与物理重放的受控测试时钟。
/// 【设计模式】：可控替身（Controlled Test Double）+ 互斥锁状态封装。
/// 【设计原则】：遵循里氏替换原则(LSP)与并发安全规范，不使用 `@unchecked Sendable`。
public final class FixedTestClock: ClockProtocol, Sendable {
    /// 【职责说明】：封装测试时钟内部可变状态，确保跨线程受锁保护。
    /// 【设计模式】：值对象状态载体。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private struct ClockState: Sendable {
        /// 当前模拟时间戳。
        var currentDate: Date
        /// 当前模拟单调纳秒计数器。
        var monotonicNs: UInt64
    }

    private let stateLock: OSAllocatedUnfairLock<ClockState>

    /// 【业务意图】：以指定初始时间和单调计数器创建确定性测试时钟。
    /// 【边界条件】：默认使用固定参考纪元 `2026-01-01T12:00:00Z`，确保测试完全可复现。
    /// 【副作用说明】：在内存中分配互斥锁状态。
    public init(
        initialDate: Date = Date(timeIntervalSince1970: 1_767_268_800),
        initialMonotonicNanoseconds: UInt64 = 1_000_000_000
    ) {
        self.stateLock = OSAllocatedUnfairLock(
            initialState: ClockState(
                currentDate: initialDate,
                monotonicNs: initialMonotonicNanoseconds
            )
        )
    }

    /// 线程安全地读取当前模拟日期。
    public var now: Date {
        stateLock.withLock { $0.currentDate }
    }

    /// 线程安全地读取当前模拟单调纳秒计数。
    public var monotonicNanoseconds: UInt64 {
        stateLock.withLock { $0.monotonicNs }
    }

    /// 【业务意图】：将模拟时钟向前或向后推进指定秒数，并同步推进单调纳秒计数器。
    /// 【边界条件】：若 `seconds` 为正数则单调计数器同步累加；若为负数则保持单调计数器不倒退。
    /// 【副作用说明】：原子更新内部受锁保护的模拟时间状态。
    public func advance(by seconds: TimeInterval) {
        stateLock.withLock { state in
            state.currentDate = state.currentDate.addingTimeInterval(seconds)
            if seconds > 0 {
                let deltaNs = UInt64((seconds * 1_000_000_000.0).rounded())
                state.monotonicNs &+= deltaNs
            }
        }
    }

    /// 【业务意图】：直接重置模拟时钟到指定的绝对日期。
    /// 【边界条件】：不影响单调计数器除非显式传入新计数。
    /// 【副作用说明】：原子覆写当前模拟日期。
    public func setNow(_ newDate: Date, monotonicNanoseconds: UInt64? = nil) {
        stateLock.withLock { state in
            state.currentDate = newDate
            if let monotonicNanoseconds {
                state.monotonicNs = monotonicNanoseconds
            }
        }
    }

    /// 【业务意图】：按固定步长批量推进多个物理/间隔滴答并触发回调。
    /// 【边界条件】：`count <= 0` 时不执行任何操作。
    /// 【副作用说明】：按步长推进内部时钟状态并顺序执行采样闭包。
    public func stepTicks(
        count: Int,
        intervalSeconds: TimeInterval,
        observer: (Int, Date) -> Void = { _, _ in }
    ) {
        guard count > 0 else { return }
        for index in 0..<count {
            observer(index, now)
            advance(by: intervalSeconds)
        }
    }
}

/// 【职责说明】：统一描述 Apsis 全域（轨道仿真、天球几何、光学追踪、费曼状态机、持久化与感官引擎）的结构化领域错误。
/// 【设计模式】：强类型错误代数和（Sum Type Error）。
/// 【设计原则】：遵循单一职责原则(SRP)与显式错误契约，所有用户可读文案保持纯正英文。
public enum ApsisError: Error, Sendable, Equatable, LocalizedError {
    /// 轨道参数退化（如半长轴非正、离心率非法或位置速度共线）。
    case degenerateOrbit(reason: String)
    /// 数值积分步进发散或超出安全容差。
    case numericalDivergence(step: Int, residual: Double)
    /// 特定轨道约束下比机械能或角动量无效。
    case invalidOrbitalState(detail: String)
    /// 机动脉冲节点配置无效。
    case invalidBurnNode(nodeID: UUID, reason: String)
    /// 火箭多级推进剂预算不足以支撑当前机动计划。
    case insufficientDeltaVBudget(requiredMetersPerSec: Double, availableMetersPerSec: Double)

    /// 天文儒略日超出当前星历拟合安全范围。
    case invalidJulianDate(julianDate: Double)
    /// 天球投影点超出几何定义域（如正射投影背面不可见或极点奇异）。
    case projectionOutOfDomain(projectionName: String, detail: String)
    /// 日月食几何参数非法或缺失。
    case degenerateEclipseGeometry(detail: String)

    /// 光学系统缺少有效光学面。
    case emptyOpticalTrain
    /// 光线波长超出玻璃 Sellmeier 色散公式有效透射波段。
    case invalidWavelength(nanometers: Double)
    /// 光学面曲率或焦距参数非法。
    case invalidOpticalSurface(surfaceLabel: String, reason: String)
    /// 光线在折射界面发生全反射导致无法继续透射。
    case totalInternalReflection(wavelengthNm: Double, incidenceDeg: Double)
    /// 光线未与预期光学面相交或超出孔径。
    case missedOpticalSurface(surfaceIndex: Int, surfaceLabel: String)

    /// 费曼掌握状态机拒绝非法跨阶段跃迁。
    case stateTransitionDenied(fromStage: String, attemptedStage: String, reason: String)
    /// 直觉押注尚未锁定，无法解锁仿真或后续阶段。
    case predictionNotLocked(lessonID: String)
    /// 交互仿真目标谓词尚未达成。
    case simulationGoalUnmet(lessonID: String, predicateHint: String)
    /// 故障诊断挑战尚未完成排障验证。
    case faultNotResolved(lessonID: String)
    /// 费曼复述清晰度得分未达到通过阈值。
    case teachBackInsufficientClarity(score: Double, minimumRequired: Double)
    /// 课程编号不存在。
    case lessonNotFound(lessonID: String)

    /// 命令历史栈为空，无法执行撤销或重做。
    case commandHistoryEmpty(operation: String)
    /// 命令执行或撤销回调发生故障。
    case commandExecutionFailed(commandDescription: String, reason: String)

    /// 持久化存档 SHA-256 校验和验证失败，检测到数据损坏或篡改。
    case corruptedArchive(fileName: String, expectedChecksum: String, actualChecksum: String)
    /// 持久化归档版本与当前应用不兼容。
    case schemaVersionMismatch(foundVersion: Int, supportedVersion: Int)
    /// 文件系统写入或原子替换失败。
    case persistenceWriteFailed(fileName: String, detail: String)
    /// 文件读取或 JSON 反序列化失败。
    case persistenceReadFailed(fileName: String, detail: String)

    /// 触觉或声学硬件子系统不可用。
    case sensorySubsystemUnavailable(subsystem: String)
    /// 小组件快照同步失败。
    case widgetSyncFailed(detail: String)

    /// 面向用户与测试断言的英文可读错误描述。
    public var errorDescription: String? {
        switch self {
        case let .degenerateOrbit(reason):
            return "Orbital geometry is degenerate: \(reason)."
        case let .numericalDivergence(step, residual):
            return "Numerical integration diverged at step \(step) with residual \(String(format: "%.4g", residual))."
        case let .invalidOrbitalState(detail):
            return "Invalid orbital state vector: \(detail)."
        case let .invalidBurnNode(nodeID, reason):
            return "Maneuver node \(nodeID.uuidString) is invalid: \(reason)."
        case let .insufficientDeltaVBudget(required, available):
            return String(
                format: "Insufficient delta-v budget: %.1f m/s required, %.1f m/s available.",
                required,
                available
            )
        case let .invalidJulianDate(julianDate):
            return String(format: "Julian Date %.2f lies outside the supported ephemeris epoch.", julianDate)
        case let .projectionOutOfDomain(projectionName, detail):
            return "Sky projection '\(projectionName)' failed: \(detail)."
        case let .degenerateEclipseGeometry(detail):
            return "Eclipse geometry calculation encountered a degenerate configuration: \(detail)."
        case .emptyOpticalTrain:
            return "The optical train contains no active surfaces to trace."
        case let .invalidWavelength(nanometers):
            return String(format: "Wavelength %.1f nm falls outside the optical dispersion passband.", nanometers)
        case let .invalidOpticalSurface(surfaceLabel, reason):
            return "Optical surface '\(surfaceLabel)' has an invalid parameter: \(reason)."
        case let .totalInternalReflection(wavelengthNm, incidenceDeg):
            return String(
                format: "Total internal reflection occurred at %.1f nm with %.2f° incidence.",
                wavelengthNm,
                incidenceDeg
            )
        case let .missedOpticalSurface(surfaceIndex, surfaceLabel):
            return "Ray missed optical surface #\(surfaceIndex) ('\(surfaceLabel)')."
        case let .stateTransitionDenied(fromStage, attemptedStage, reason):
            return "Cannot advance from '\(fromStage)' to '\(attemptedStage)': \(reason)"
        case let .predictionNotLocked(lessonID):
            return "Commit and lock your intuition bet for '\(lessonID)' before running the simulation."
        case let .simulationGoalUnmet(lessonID, predicateHint):
            return "Complete the live simulation objective for '\(lessonID)' first: \(predicateHint)"
        case let .faultNotResolved(lessonID):
            return "Diagnose and resolve the injected system fault for '\(lessonID)' before teaching back."
        case let .teachBackInsufficientClarity(score, minimumRequired):
            return String(
                format: "Teach-back clarity score %.1f%% is below the %.1f%% mastery threshold.",
                score,
                minimumRequired
            )
        case let .lessonNotFound(lessonID):
            return "Lesson '\(lessonID)' could not be found in the observatory curriculum."
        case let .commandHistoryEmpty(operation):
            return "Cannot perform \(operation): command history is empty."
        case let .commandExecutionFailed(commandDescription, reason):
            return "Command '\(commandDescription)' failed: \(reason)"
        case let .corruptedArchive(fileName, expectedChecksum, actualChecksum):
            return "Archive '\(fileName)' failed SHA-256 integrity verification (expected \(expectedChecksum.prefix(12)), got \(actualChecksum.prefix(12)))."
        case let .schemaVersionMismatch(foundVersion, supportedVersion):
            return "Archive schema version \(foundVersion) is incompatible with supported version \(supportedVersion)."
        case let .persistenceWriteFailed(fileName, detail):
            return "Failed to save '\(fileName)': \(detail)"
        case let .persistenceReadFailed(fileName, detail):
            return "Failed to load '\(fileName)': \(detail)"
        case let .sensorySubsystemUnavailable(subsystem):
            return "Sensory hardware subsystem '\(subsystem)' is unavailable on this device."
        case let .widgetSyncFailed(detail):
            return "Failed to synchronize observatory widget snapshot: \(detail)"
        }
    }

    /// 结构化错误分类编码，便于遥测与自动化回归断言。
    public var errorCode: String {
        switch self {
        case .degenerateOrbit: return "APSIS-ORB-001"
        case .numericalDivergence: return "APSIS-ORB-002"
        case .invalidOrbitalState: return "APSIS-ORB-003"
        case .invalidBurnNode: return "APSIS-ORB-004"
        case .insufficientDeltaVBudget: return "APSIS-ORB-005"
        case .invalidJulianDate: return "APSIS-CEL-001"
        case .projectionOutOfDomain: return "APSIS-CEL-002"
        case .degenerateEclipseGeometry: return "APSIS-CEL-003"
        case .emptyOpticalTrain: return "APSIS-OPT-001"
        case .invalidWavelength: return "APSIS-OPT-002"
        case .invalidOpticalSurface: return "APSIS-OPT-003"
        case .totalInternalReflection: return "APSIS-OPT-004"
        case .missedOpticalSurface: return "APSIS-OPT-005"
        case .stateTransitionDenied: return "APSIS-FEY-001"
        case .predictionNotLocked: return "APSIS-FEY-002"
        case .simulationGoalUnmet: return "APSIS-FEY-003"
        case .faultNotResolved: return "APSIS-FEY-004"
        case .teachBackInsufficientClarity: return "APSIS-FEY-005"
        case .lessonNotFound: return "APSIS-FEY-006"
        case .commandHistoryEmpty: return "APSIS-CMD-001"
        case .commandExecutionFailed: return "APSIS-CMD-002"
        case .corruptedArchive: return "APSIS-STO-001"
        case .schemaVersionMismatch: return "APSIS-STO-002"
        case .persistenceWriteFailed: return "APSIS-STO-003"
        case .persistenceReadFailed: return "APSIS-STO-004"
        case .sensorySubsystemUnavailable: return "APSIS-SEN-001"
        case .widgetSyncFailed: return "APSIS-WID-001"
        }
    }

    /// 指示错误是否属于用户可通过修正参数直接恢复的预期异常。
    public var isUserRecoverable: Bool {
        switch self {
        case .corruptedArchive, .schemaVersionMismatch, .persistenceWriteFailed, .persistenceReadFailed:
            return false
        default:
            return true
        }
    }
}
