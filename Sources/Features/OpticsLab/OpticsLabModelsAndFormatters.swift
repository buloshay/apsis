import Foundation
import SwiftUI

/// 【职责说明】：描述单个波段子午光扇曲线的横向像差采样点列（入瞳高度 $P_y$ 与相对主光线垂轴像差 $\Delta y$）。
/// 【设计模式】：只读光学光扇分析值对象（Ray Fan Series Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `Sendable` 传递规范，将主光线定心逻辑与视图渲染彻底解耦。
public struct OpticsRayFanSeries: Sendable, Equatable, Identifiable {
    /// 【职责说明】：封装单条子午光线的归一化入瞳高度与像面横向偏离（单位：微米 $\mu\mathrm{m}$）。
    /// 【设计模式】：光扇坐标值对（Ray Fan Point DTO）。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public struct RayFanPoint: Sendable, Equatable {
        /// 归一化子午入瞳高度 `[-1.0, +1.0]`。
        public let pupilY: Double
        /// 相对主光线像面落点的横向垂轴像差（$\mu\mathrm{m}$）。
        public let deltaYMicrons: Double

        /// 【业务意图】：构造单个光扇像差样本点。
        /// 【边界条件】：无特殊限制。
        /// 【副作用说明】：无。
        public init(pupilY: Double, deltaYMicrons: Double) {
            self.pupilY = pupilY
            self.deltaYMicrons = deltaYMicrons
        }
    }

    /// 对应采样单色光波长（nm）。
    public let wavelengthNm: Double
    /// 按入瞳高度排序的光扇采样点列表。
    public let points: [RayFanPoint]

    /// 满足 `Identifiable` 的稳定波长标识符。
    public var id: Double { wavelengthNm }

    /// 【业务意图】：构造指定波段的子午光扇曲线采样序列。
    /// 【边界条件】：采样点通常至少包含 2 个有效到达传感器的光迹点。
    /// 【副作用说明】：无。
    public init(wavelengthNm: Double, points: [RayFanPoint]) {
        self.wavelengthNm = wavelengthNm
        self.points = points
    }

    /// 从光学工作台追迹快照提取并按主波长主光线定心生成全波段横向光扇曲线序列。
    ///
    /// - 【业务意图】：将多波长子午追迹数据归一化至主光线参考原点并转换为微米级横向像差序列，供视图层纯绘图使用。
    /// - 【边界条件】：跳过未抵达传感器或有效点不足 2 个的波段；无主光线命中时以 `0.0 mm` 作为轴向基准。
    /// - 【副作用说明】：纯只读变换函数。
    public static func buildSeries(from snapshot: OpticsWorkbenchSnapshot) -> [OpticsRayFanSeries] {
        let sortedWavelengths = snapshot.meridionalTracesByWavelength.keys.sorted()
        let primaryLam = snapshot.train.primaryWavelengthNm
        let primaryTraces = snapshot.meridionalTracesByWavelength.min {
            abs($0.key - primaryLam) < abs($1.key - primaryLam)
        }?.value ?? []
        let chiefYMM = primaryTraces
            .filter { $0.reachedSensor && $0.finalSensorIntersectionMM != nil }
            .min { abs($0.initialSpec.normalizedPupilCoordinate.y) < abs($1.initialSpec.normalizedPupilCoordinate.y) }?
            .finalSensorIntersectionMM?.y ?? 0.0

        return sortedWavelengths.compactMap { lam in
            let traces = snapshot.meridionalTracesByWavelength[lam] ?? []
            let pts: [RayFanPoint] = traces.compactMap { trace in
                guard trace.reachedSensor, let hit = trace.finalSensorIntersectionMM else { return nil }
                return RayFanPoint(
                    pupilY: trace.initialSpec.normalizedPupilCoordinate.y,
                    deltaYMicrons: (hit.y - chiefYMM) * 1_000.0
                )
            }.sorted { $0.pupilY < $1.pupilY }
            guard pts.count >= 2 else { return nil }
            return OpticsRayFanSeries(wavelengthNm: lam, points: pts)
        }
    }
}

/// 【职责说明】：标识光学实验台检视侧栏与底部抽屉的四大切换标签页，覆盖参数调节、点列衍射、表面处方与玻璃对比库。
/// 【设计模式】：标签路由策略枚举（Tab Strategy Enum）。
/// 【设计原则】：遵循单一职责原则(SRP)与接口隔离原则(ISP)。
public enum OpticsInspectorTab: String, CaseIterable, Sendable, Hashable, Codable, Identifiable {
    /// 光学长凳核心主控面板（六大预设、口径、圆锥常数、视场、焦面及目镜调节）。
    case benchControls
    /// 像面点列图、艾里斑 PSF、双星极限分辨与波前分析面板。
    case spotAndAiry
    /// 逐面光学处方编辑器、装调偏心扰动与参数明细面板。
    case prescription
    /// 六大玻璃 Sellmeier 色散曲线、阿贝图与预设性能横向矩阵面板。
    case glassLibrary

    /// 满足 `Identifiable` 协议的唯一标识。
    public var id: String { rawValue }

    /// 面向英语界面的短标签名称。
    public var shortTitle: String {
        switch self {
        case .benchControls: return "Bench"
        case .spotAndAiry: return "Spot"
        case .prescription: return "Surfaces"
        case .glassLibrary: return "Glass"
        }
    }

    /// 对应的 SF Symbols 矢量图标名称。
    public var systemImage: String {
        switch self {
        case .benchControls: return "slider.horizontal.3"
        case .spotAndAiry: return "scope"
        case .prescription: return "circle.lefthalf.filled.righthalf.striped.horizontal"
        case .glassLibrary: return "camera.filters"
        }
    }

    /// 面向 UI 自动化测试的无障碍标识符。
    public var accessibilityIdentifier: String {
        "apsis.optics.tab.\(rawValue)"
    }
}

/// 【职责说明】：标识光学长凳追迹画布上可过滤高亮的波段模式（全光谱多色束或特定单色谱线）。
/// 【设计模式】：策略过滤枚举（Spectral Filter Strategy）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum OpticsSpectralDisplayFilter: String, CaseIterable, Sendable, Hashable, Codable, Identifiable {
    /// 同时渲染多波长色散光束以直观观察色差分离。
    case polychromatic
    /// 仅突出显示蓝光 F 线（486.1 nm）。
    case fLineBlue
    /// 仅突出显示绿光 e 线（546.1 nm）。
    case eLineGreen
    /// 仅突出显示红光 C 线（656.3 nm）。
    case cLineRed

    /// 唯一标识符。
    public var id: String { rawValue }

    /// 英文短标题。
    public var title: String {
        switch self {
        case .polychromatic: return "All Bands"
        case .fLineBlue: return "F 486"
        case .eLineGreen: return "e 546"
        case .cLineRed: return "C 656"
        }
    }

    /// 检查给定波长是否应在当前过滤策略下全亮度呈现。
    ///
    /// - 【业务意图】：允许学习者在画布上对比单色球差与多色色差而无需重新追迹物理光路。
    /// - 【边界条件】：全光谱模式恒返回 `true`；单色过滤模式采用 ±28 nm 宽容匹配。
    /// - 【副作用说明】：纯只读函数。
    public func includes(wavelengthNm: Double) -> Bool {
        switch self {
        case .polychromatic:
            return true
        case .fLineBlue:
            return abs(wavelengthNm - FraunhoferSpectralLine.fLine486.wavelengthNm) < 28.0
        case .eLineGreen:
            return abs(wavelengthNm - FraunhoferSpectralLine.eLine546.wavelengthNm) < 28.0
        case .cLineRed:
            return abs(wavelengthNm - FraunhoferSpectralLine.cLine656.wavelengthNm) < 28.0
        }
    }
}

/// 【职责说明】：配置光学长凳矢量画布的工程图层叠加选项（法向矢量、球面鬼影对照、焦面焦散放大镜、孔径瞳面图与渐晕标记）。
/// 【设计模式】：不可变视图配置值对象（Canvas Overlay Spec）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义不可变传递规范。
public struct OpticsCanvasOverlayOptions: Sendable, Equatable, Codable {
    /// 是否绘制放大焦面焦散显微放大镜窗格。
    public var showsFocalCausticLoupe: Bool
    /// 当圆锥常数偏离球面（K != 0）时，是否绘制虚线理想球面基准轮廓以对比微米修形。
    public var showsSphericalGhostProfile: Bool
    /// 是否显示光轴站位标尺、主点与焦点标记。
    public var showsCardinalMarkers: Bool
    /// 是否在角落展示入瞳孔径与蜘蛛筋遮拦极视图。
    public var showsPupilMaskInset: Bool
    /// 是否显示射线在光阑/反射镜面被遮拦或发生全内反射的截断标记。
    public var showsVignettedRayTerminators: Bool
    /// 当前启用的光谱渲染过滤模式。
    public var spectralFilter: OpticsSpectralDisplayFilter

    /// 默认标准光学工程叠加视图配置。
    public static let standard = OpticsCanvasOverlayOptions()

    /// 【业务意图】：构建光学长凳画布叠加图层开关集合。
    /// 【边界条件】：默认开启焦散放大镜、基点标尺、瞳面遮拦图与渐晕截断标示。
    /// 【副作用说明】：无。
    public init(
        showsFocalCausticLoupe: Bool = true,
        showsSphericalGhostProfile: Bool = true,
        showsCardinalMarkers: Bool = true,
        showsPupilMaskInset: Bool = true,
        showsVignettedRayTerminators: Bool = true,
        spectralFilter: OpticsSpectralDisplayFilter = .polychromatic
    ) {
        self.showsFocalCausticLoupe = showsFocalCausticLoupe
        self.showsSphericalGhostProfile = showsSphericalGhostProfile
        self.showsCardinalMarkers = showsCardinalMarkers
        self.showsPupilMaskInset = showsPupilMaskInset
        self.showsVignettedRayTerminators = showsVignettedRayTerminators
        self.spectralFilter = spectralFilter
    }
}

/// 【职责说明】：封装单一光学故障（`OPT-FAULT-01..06`）的交互式验尸诊断选项，用于引导学习者定位并验证物理修复。
/// 【设计模式】：诊断候选项值对象（Diagnostic Choice DTO）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英语教学文案规范。
public struct OpticsFaultDiagnosticChoice: Sendable, Codable, Equatable, Hashable, Identifiable {
    /// 候选项唯一标识。
    public let id: String
    /// 面向用户呈现的修复举措英文标题。
    public let title: String
    /// 简短的物理解释与预期修复参数摘要。
    public let physicalRationale: String
    /// 提交到 `OpticsBenchFacade.resolveActiveFault` 的参数键。
    public let proposedParameterKey: String
    /// 提交修复的目标参数数值。
    public let proposedValue: Double

    /// 【业务意图】：构建光学故障验尸面板的单条交互式诊断修复选项。
    /// 【边界条件】：确保参数键与目标值严格对应物理修复契约。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        physicalRationale: String,
        proposedParameterKey: String,
        proposedValue: Double
    ) {
        self.id = id
        self.title = title
        self.physicalRationale = physicalRationale
        self.proposedParameterKey = proposedParameterKey
        self.proposedValue = proposedValue
    }
}

/// 【职责说明】：为 `OPT-FAULT-01..06` 全套六大内置光学故障提供结构化验尸诊脉菜单与误区诱饵项。
/// 【设计模式】：静态策略目录工厂（Fault Autopsy Catalog）。
/// 【设计原则】：遵循开闭原则(OCP)与单一职责原则(SRP)。
public enum OpticsFaultAutopsyCatalog {
    /// 为指定故障编号生成四项包含真实修复与典型物理误区的交互式诊断修复选项。
    ///
    /// - 【业务意图】：使 Break-It 故障验尸抽屉既有直接数值调参修复，又提供结构化假设诊断体验。
    /// - 【边界条件】：未知故障 ID 时基于场景本身的 `faultParameterKey` 与 `nominalValue` 动态生成回退项。
    /// - 【副作用说明】：纯查询函数。
    public static func diagnosticChoices(for scenario: OpticalFaultScenario) -> [OpticsFaultDiagnosticChoice] {
        switch scenario.id {
        case "OPT-FAULT-01":
            return [
                OpticsFaultDiagnosticChoice(
                    id: "fix_01_parabolic",
                    title: "Figure primary mirror conic constant to K = -1.00 (Paraboloid)",
                    physicalRationale: "Flattens outer rim zones relative to K = 0 so marginal and paraxial rays unite at a single axial focus.",
                    proposedParameterKey: "primary_conic_constant",
                    proposedValue: -1.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_01_hyperbolic",
                    title: "Over-correct mirror conic to K = -2.20 (Deep Hyperboloid)",
                    physicalRationale: "Over-flattens outer zones, driving marginal focus past the paraxial plane and worsening coma.",
                    proposedParameterKey: "primary_conic_constant",
                    proposedValue: -2.2
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_01_defocus",
                    title: "Shift focal sensor +12.0 mm backward without refiguring the mirror",
                    physicalRationale: "Defocuses the paraxial core without eliminating spherical longitudinal zone separation.",
                    proposedParameterKey: "sensor_back_focus_offset_mm",
                    proposedValue: 12.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_01_flint",
                    title: "Enable rear N-F2 flint corrector",
                    physicalRationale: "A Newtonian reflector has no refractive flint lens and zero chromatic dispersion.",
                    proposedParameterKey: "flint_corrector_enabled",
                    proposedValue: 1.0
                )
            ]

        case "OPT-FAULT-02":
            return [
                OpticsFaultDiagnosticChoice(
                    id: "fix_02_flip_flint",
                    title: "Reverse N-F2 flint element orientation back to nominal Fraunhofer gap",
                    physicalRationale: "Restores near-concentric inner radii (R2 ~ R3) so inner surfaces cancel spherical flare cleanly.",
                    proposedParameterKey: "flint_orientation_reversed",
                    proposedValue: 0.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_02_keep_reversed",
                    title: "Keep current flint orientation and compensate by adjusting conic K = -1.0",
                    physicalRationale: "Adding aspheric conic deformation leaves the severe back-focus mismatch and steep air-gap coma unresolved.",
                    proposedParameterKey: "primary_conic_constant",
                    proposedValue: -1.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_02_stop_down",
                    title: "Widen aperture stop to 46.0 mm to capture more light",
                    physicalRationale: "Opening the entrance pupil amplifies spherical aberration by r^3.",
                    proposedParameterKey: "aperture_stop_radius_mm",
                    proposedValue: 46.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_02_decenter",
                    title: "Decenter the rear lens by 2.2 mm off axis",
                    physicalRationale: "Breaking axial symmetry injects axial coma on top of spherical flare.",
                    proposedParameterKey: "secondary_decenter_y_mm",
                    proposedValue: 2.2
                )
            ]

        case "OPT-FAULT-03":
            return [
                OpticsFaultDiagnosticChoice(
                    id: "fix_03_stop_24",
                    title: "Reinstall 24.0 mm Entrance Aperture Stop (48 mm clear beam)",
                    physicalRationale: "Blocks steep peripheral rays where transverse spherical aberration grows as r^3.",
                    proposedParameterKey: "aperture_stop_radius_mm",
                    proposedValue: 24.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_03_wide_46",
                    title: "Leave entrance pupil wide open at 46.0 mm radius (92 mm beam)",
                    physicalRationale: "Retains the extreme peripheral ray bundle causing 8x spherical blur explosion.",
                    proposedParameterKey: "aperture_stop_radius_mm",
                    proposedValue: 46.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_03_parabolic",
                    title: "Set conic constant to K = -1.0 on the spherical singlet",
                    physicalRationale: "Does not solve the missing stop fault condition on the front aperture baffle.",
                    proposedParameterKey: "primary_conic_constant",
                    proposedValue: -1.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_03_shift",
                    title: "Offset focal sensor by +18.0 mm",
                    physicalRationale: "Defocusing adds geometric cone width to an already badly aberrated singlet.",
                    proposedParameterKey: "sensor_back_focus_offset_mm",
                    proposedValue: 18.0
                )
            ]

        case "OPT-FAULT-04":
            return [
                OpticsFaultDiagnosticChoice(
                    id: "fix_04_collimate",
                    title: "Recollimate hyperbolic secondary decenter Y back to 0.00 mm",
                    physicalRationale: "Re-centers the convex secondary axis onto the parabolic primary axis, eliminating axial coma.",
                    proposedParameterKey: "secondary_decenter_y_mm",
                    proposedValue: 0.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_04_double_decenter",
                    title: "Increase secondary Y decenter to 4.0 mm to clear central shadow",
                    physicalRationale: "Doubles lateral beam tilt and coma plume across the Cassegrain focal plane.",
                    proposedParameterKey: "secondary_decenter_y_mm",
                    proposedValue: 4.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_04_conic",
                    title: "Change primary mirror conic constant to K = 0.0 sphere",
                    physicalRationale: "Breaks primary parabolic correction while leaving the secondary misaligned.",
                    proposedParameterKey: "primary_conic_constant",
                    proposedValue: 0.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_04_focus",
                    title: "Shift back-focus offset by +18.0 mm",
                    physicalRationale: "Axial focus displacement cannot restore broken off-center mirror symmetry.",
                    proposedParameterKey: "sensor_back_focus_offset_mm",
                    proposedValue: 18.0
                )
            ]

        case "OPT-FAULT-05":
            return [
                OpticsFaultDiagnosticChoice(
                    id: "fix_05_restore_flint",
                    title: "Re-enable N-F2 Flint Corrector & restore AR multicoating (99.2%)",
                    physicalRationale: "Re-establishes opposite-sign crown/flint Abbe dispersion cancellation and Fresnel transmission.",
                    proposedParameterKey: "flint_corrector_enabled",
                    proposedValue: 1.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_05_bypass_flint",
                    title: "Keep N-F2 Flint bypassed and stop aperture down to 24.0 mm",
                    physicalRationale: "A single crown lens still exhibits several millimeters of F-to-C axial chromatic spread.",
                    proposedParameterKey: "aperture_stop_radius_mm",
                    proposedValue: 24.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_05_defocus",
                    title: "Move focal plane +18.0 mm rearward",
                    physicalRationale: "Shifting the sensor simply trades red blur for blue blur without merging wavelengths.",
                    proposedParameterKey: "sensor_back_focus_offset_mm",
                    proposedValue: 18.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_05_conic",
                    title: "Figure the front crown surface to conic K = -1.0",
                    physicalRationale: "Aspheric figuring fixes monochromatic spherical aberration, not glass chromatic dispersion.",
                    proposedParameterKey: "primary_conic_constant",
                    proposedValue: -1.0
                )
            ]

        case "OPT-FAULT-06":
            return [
                OpticsFaultDiagnosticChoice(
                    id: "fix_06_zero_defocus",
                    title: "Return sensor back-focus offset to 0.00 mm (Best Focus Z)",
                    physicalRationale: "Collapses all four APO spectral cones back inside the sub-5 µm diffraction Airy ring.",
                    proposedParameterKey: "sensor_back_focus_offset_mm",
                    proposedValue: 0.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_06_more_defocus",
                    title: "Move sensor further rearward to +24.0 mm offset",
                    physicalRationale: "Expands the converging marginal cone even wider across the detector.",
                    proposedParameterKey: "sensor_back_focus_offset_mm",
                    proposedValue: 24.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_06_flint",
                    title: "Reverse rear flint lens orientation",
                    physicalRationale: "The triplet objective already merges g, F, e, and C rays cleanly at the true focal plane.",
                    proposedParameterKey: "flint_orientation_reversed",
                    proposedValue: 1.0
                ),
                OpticsFaultDiagnosticChoice(
                    id: "decoy_06_conic",
                    title: "Set objective conic constant to K = -1.0",
                    physicalRationale: "Does not move the displaced image detector back into the objective focal waist.",
                    proposedParameterKey: "primary_conic_constant",
                    proposedValue: -1.0
                )
            ]

        default:
            return [
                OpticsFaultDiagnosticChoice(
                    id: "fix_generic_nominal",
                    title: "Restore \(scenario.faultySurfaceLabel) nominal value (\(String(format: "%.2f", scenario.nominalValue)))",
                    physicalRationale: scenario.resolutionExplanation,
                    proposedParameterKey: scenario.faultParameterKey,
                    proposedValue: scenario.nominalValue
                )
            ]
        }
    }
}

/// 【职责说明】：承载定制夫琅禾费双合消色差求解器及三片式复消色差对比面板的表单参数与实时解算结果。
/// 【设计模式】：表单状态聚合值对象（Solver Form State）。
/// 【设计原则】：遵循单一职责原则(SRP)与值语义不可变传递规范。
public struct OpticsCustomDoubletFormState: Sendable, Equatable {
    /// 正透镜选用的冠冕玻璃材质。
    public var crownGlass: OpticalGlassKind
    /// 负透镜选用的火石玻璃材质。
    public var flintGlass: OpticalGlassKind
    /// 双合结构构型（密接胶合、夫琅禾费空气隙、火石前置）。
    public var configurationKind: DoubletConfigurationKind
    /// 目标有效焦距（mm）。
    public var targetFocalLengthMM: Double
    /// 目标入瞳通光口径（mm）。
    public var apertureDiameterMM: Double
    /// 冠冕中心厚度（mm）。
    public var crownCenterThicknessMM: Double
    /// 火石中心厚度（mm）。
    public var flintCenterThicknessMM: Double
    /// 三片式 APO 对比使用的第三片晶石材料（中间默认为氟化钙 CaF2）。
    public var apochromatFirstGlass: OpticalGlassKind
    /// 当前求解得到的消色差双合透镜处方（玻璃不可配对时为 `nil`）。
    public var solvedDoublet: AchromaticDoubletPrescription?
    /// 当前求解得到的三片式复消色差光焦度处方（线性相关时为 `nil`）。
    public var solvedTriplet: ApochromaticTripletPrescription?
    /// 求解异常提示（若玻璃阿贝差不足则向用户展示物理原因）。
    public var solverStatusMessage: String?

    /// 【业务意图】：构建定制消色差求解器表单初始状态（默认 N-BK7 + N-F2 80 mm f/600 夫琅禾费配置）。
    /// 【边界条件】：焦距与口径受求解器安全区间约束。
    /// 【副作用说明】：无。
    public init(
        crownGlass: OpticalGlassKind = .nBK7,
        flintGlass: OpticalGlassKind = .nF2,
        configurationKind: DoubletConfigurationKind = .airSpacedFraunhofer,
        targetFocalLengthMM: Double = 600.0,
        apertureDiameterMM: Double = 80.0,
        crownCenterThicknessMM: Double = 10.0,
        flintCenterThicknessMM: Double = 6.0,
        apochromatFirstGlass: OpticalGlassKind = .fusedSilica,
        solvedDoublet: AchromaticDoubletPrescription? = nil,
        solvedTriplet: ApochromaticTripletPrescription? = nil,
        solverStatusMessage: String? = nil
    ) {
        self.crownGlass = crownGlass
        self.flintGlass = flintGlass
        self.configurationKind = configurationKind
        self.targetFocalLengthMM = min(2_000.0, max(120.0, targetFocalLengthMM))
        self.apertureDiameterMM = min(180.0, max(20.0, apertureDiameterMM))
        self.crownCenterThicknessMM = min(28.0, max(3.0, crownCenterThicknessMM))
        self.flintCenterThicknessMM = min(24.0, max(3.0, flintCenterThicknessMM))
        self.apochromatFirstGlass = apochromatFirstGlass
        self.solvedDoublet = solvedDoublet
        self.solvedTriplet = solvedTriplet
        self.solverStatusMessage = solverStatusMessage
    }

    /// 转化为底层求解器输入请求结构体。
    public var asRequest: DoubletPrescriptionRequest {
        DoubletPrescriptionRequest(
            crownGlass: crownGlass,
            flintGlass: flintGlass,
            targetFocalLengthMM: targetFocalLengthMM,
            apertureDiameterMM: apertureDiameterMM,
            configurationKind: configurationKind,
            crownCenterThicknessMM: crownCenterThicknessMM,
            flintCenterThicknessMM: flintCenterThicknessMM
        )
    }
}

/// 【职责说明】：描述光学玻璃材料的视觉色彩编码、物理分类与图表展示辅助属性。
/// 【设计模式】：静态可视化映射辅助器（Visual Descriptor Helper）。
/// 【设计原则】：遵循单一职责原则(SRP)与双主题高对比度规范。
public enum OpticsGlassVisualDescriptor {
    /// 获取对应光学玻璃在暗夜和白昼主题下均具备良好辨识度的特征线条颜色。
    ///
    /// - 【业务意图】：在色散曲线图与镜片剖面填充中清晰区分 N-BK7、N-F2、CaF2、Fused Silica、N-SF11 与 Crown K9。
    /// - 【边界条件】：所有枚举分支穷举覆盖。
    /// - 【副作用说明】：纯函数。
    public static func chartColor(for glass: OpticalGlassKind, in theme: ApsisTheme) -> Color {
        switch glass {
        case .nBK7:
            return theme.colors.accentCyan
        case .nF2:
            return theme.colors.semanticCoral
        case .caF2:
            return theme.colors.semanticEmerald
        case .fusedSilica:
            return theme.colors.semanticViolet
        case .nSF11:
            return theme.colors.accentGold
        case .crownK9:
            return theme.colors.starBlueWhite
        }
    }

    /// 获取适配胶囊标签与实心按钮底色的深饱和玻璃着色，保障反白文本在 `Ephemeris Ivory` 白昼主题下严格满足 WCAG AA `>= 4.5:1`。
    ///
    /// - 【业务意图】：与 `chartColor` 共用六类光学玻璃语义色相，但在实心背景承载 `onAccentInk` 文字时强制选用高对比度可读变体。
    /// - 【边界条件】：穷举覆盖全部分子玻璃种类。
    /// - 【副作用说明】：纯只读映射函数。
    public static func badgeFillColor(for glass: OpticalGlassKind, in theme: ApsisTheme) -> Color {
        switch glass {
        case .nBK7:
            return theme.colors.accentCyanReadable
        case .nF2:
            return theme.colors.semanticCoralReadable
        case .caF2:
            return theme.colors.semanticEmeraldReadable
        case .fusedSilica:
            return theme.colors.semanticVioletReadable
        case .nSF11:
            return theme.colors.accentGoldReadable
        case .crownK9:
            return theme.colors.starBlueWhite
        }
    }

    /// 获取简洁材料类别短标签（如 `"Crown"`、`"Flint"`、`"Fluorite"`）。
    ///
    /// - 【业务意图】：用于紧凑表面卡片及玻璃列表徽章展示。
    /// - 【边界条件】：纯枚举映射。
    /// - 【副作用说明】：无。
    public static func familyBadge(for glass: OpticalGlassKind) -> String {
        switch glass {
        case .nBK7, .crownK9: return "Crown"
        case .nF2: return "Flint"
        case .nSF11: return "Dense Flint"
        case .caF2: return "Fluorite"
        case .fusedSilica: return "Silica"
        }
    }

    /// 获取短代号用于窄屏标题或玻璃卡片角标。
    ///
    /// - 【业务意图】：保证 393pt 窄屏多玻璃按钮不出现截断。
    /// - 【边界条件】：全枚举覆盖。
    /// - 【副作用说明】：无。
    public static func shortCode(for glass: OpticalGlassKind) -> String {
        switch glass {
        case .nBK7: return "N-BK7"
        case .nF2: return "N-F2"
        case .caF2: return "CaF2"
        case .fusedSilica: return "SiO2"
        case .nSF11: return "N-SF11"
        case .crownK9: return "K9"
        }
    }

    /// 依据光波波长解析高对比度双主题自适应光谱线渲染色彩。
    ///
    /// - 【业务意图】：统一所有光线追迹、焦散放大、点列图、光扇曲线与焦移图谱中的光谱着色。
    /// - 【边界条件】：短于 445 nm 紫光、510 nm 蓝光、595 nm 绿光和长红光均保持鲜明对比。
    /// - 【副作用说明】：纯函数。
    public static func spectralRayColor(forWavelengthNm wavelengthNm: Double, in theme: ApsisTheme) -> Color {
        if wavelengthNm < 445.0 {
            return theme.colors.semanticViolet
        } else if wavelengthNm < 510.0 {
            return theme.colors.rayBlue
        } else if wavelengthNm < 595.0 {
            return theme.colors.rayGreen
        } else {
            return theme.colors.rayRed
        }
    }
}

/// 【职责说明】：执行光学物理长凳坐标系 $(z_{\mathrm{mm}}, y_{\mathrm{mm}})$ 与 SwiftUI `Canvas` 屏幕坐标 $(x_{\mathrm{pt}}, y_{\mathrm{pt}})$ 之间的精确双向映射。
/// 【设计模式】：几何坐标映射器（Coordinate Transform Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值非退化安全边界保护原则。
public struct OpticsBenchCoordinateMapper: Sendable, Equatable {
    /// 视口画布像素尺寸（pt）。
    public let canvasSize: CGSize
    /// 光学长凳显示的最小 Z 轴边界（mm）。
    public let minZMM: Double
    /// 光学长凳显示的最大 Z 轴边界（mm）。
    public let maxZMM: Double
    /// 上下对称绘制的最大半孔径高度边界（mm）。
    public let halfHeightMM: Double
    /// 物理轴向与横向之间的显示缩放比（使长焦望远镜折射与折返结构均直观清晰）。
    public let zScalePtPerMM: Double
    /// 径向高度缩放比（pt/mm）。
    public let yScalePtPerMM: Double
    /// 绘图区左右外边距内缩（pt）。
    public let horizontalInsetPt: CGFloat
    /// 绘图区中心光轴 Y 像素坐标（pt）。
    public let opticalAxisYPt: CGFloat

    /// 根据当前光学工作台快照、用户缩放倍率及水平平移构建自适应坐标映射器。
    ///
    /// - 【业务意图】：将 25 mm 厚的透镜、750 mm 长的牛顿镜筒与 650 mm 长焦折射系统自动铺满画布并保持几何纵横比清晰可读。
    /// - 【边界条件】：自动囊括入瞳发射区、全部启用光学面、焦平面以及外部追迹线段端点；防止除零退化。
    /// - 【副作用说明】：纯数学构造。
    public init(
        snapshot: OpticsWorkbenchSnapshot,
        canvasSize: CGSize,
        zoomFactor: Double = 1.0,
        panOffsetZMM: Double = 0.0
    ) {
        self.canvasSize = canvasSize
        let safeWidth = max(120.0, Double(canvasSize.width))
        let safeHeight = max(100.0, Double(canvasSize.height))
        let isCompactWidth = safeWidth < 500.0
        let insetPt: Double = isCompactWidth ? 22.0 : 34.0
        let topSafePt: Double = isCompactWidth ? 114.0 : 110.0
        let bottomSafePt: Double = isCompactWidth ? 96.0 : 160.0
        let availableMiddleHeight = max(64.0, safeHeight - topSafePt - bottomSafePt)
        self.horizontalInsetPt = CGFloat(insetPt)
        self.opticalAxisYPt = CGFloat(
            topSafePt + availableMiddleHeight * (isCompactWidth ? 0.48 : 0.41)
        )

        let surfaces = snapshot.train.activeSurfaces
        let finiteVertices = surfaces.map(\.vertexZMillimeters).filter(\.isFinite)
        let safeFocalPlaneZ = snapshot.train.focalPlaneZMillimeters.isFinite
            ? snapshot.train.focalPlaneZMillimeters
            : 100.0
        var zLo = (finiteVertices.min() ?? 0.0) - 42.0
        var zHi = max(safeFocalPlaneZ + 45.0, (finiteVertices.max() ?? 100.0) + 55.0)
        var yMax = max(snapshot.train.entrancePupilDiameterMM * 0.58, 28.0)

        for surface in surfaces {
            yMax = max(yMax, max(surface.clearApertureRadiusMM * 1.34, surface.clearApertureRadiusMM + 14.0))
        }
        for trace in snapshot.allMeridionalTraces {
            for seg in trace.segments {
                if seg.startMM.z.isFinite {
                    zLo = min(zLo, seg.startMM.z - 8.0)
                    zHi = max(zHi, seg.startMM.z + 8.0)
                }
                if seg.endMM.z.isFinite {
                    zLo = min(zLo, seg.endMM.z - 8.0)
                    zHi = max(zHi, seg.endMM.z + 8.0)
                }
                if seg.startMM.y.isFinite {
                    yMax = max(yMax, abs(seg.startMM.y) * 1.12)
                }
                if seg.endMM.y.isFinite {
                    yMax = max(yMax, abs(seg.endMM.y) * 1.12)
                }
            }
        }

        let baseSpanZ = max(60.0, zHi - zLo)
        let centerZ = 0.5 * (zLo + zHi) + panOffsetZMM
        let effectiveZoom = min(6.0, max(0.5, zoomFactor))
        let halfSpanZ = (baseSpanZ * 0.5) / effectiveZoom

        self.minZMM = centerZ - halfSpanZ
        self.maxZMM = centerZ + halfSpanZ

        let drawableWidth = max(40.0, safeWidth - insetPt * 2.0)
        let drawableHalfHeight = max(22.0, availableMiddleHeight * (isCompactWidth ? 0.43 : 0.38))
        let zoomedHalfHeight = max(12.0, yMax / sqrt(effectiveZoom))

        self.halfHeightMM = zoomedHalfHeight
        self.zScalePtPerMM = drawableWidth / max(10.0, maxZMM - minZMM)
        self.yScalePtPerMM = drawableHalfHeight / zoomedHalfHeight
    }

    /// 将物理坐标 $(z_{\mathrm{mm}}, y_{\mathrm{mm}})$ 映射到 SwiftUI 屏幕点位（$+y$ 向上）。
    ///
    /// - 【业务意图】：将三维追迹射线在子午面 $Y-Z$ 上的点与透镜矢高曲线直接变换为 `Canvas` 像素坐标。
    /// - 【边界条件】：自动拦截 `NaN` / `Infinity` 坐标，回退到安全长凳域内原点以防止 CoreGraphics 渲染异常。
    /// - 【副作用说明】：纯函数。
    public func screenPoint(zMM: Double, yMM: Double) -> CGPoint {
        let safeZ = zMM.isFinite ? zMM : minZMM
        let safeY = yMM.isFinite ? yMM : 0.0
        let x = Double(horizontalInsetPt) + (safeZ - minZMM) * zScalePtPerMM
        let y = Double(opticalAxisYPt) - safeY * yScalePtPerMM
        return CGPoint(x: x, y: y)
    }

    /// 计算适合当前长凳毫米刻度的主网格步长（例如 `10, 25, 50, 100, 200 mm`）。
    ///
    /// - 【业务意图】：防止在长焦距与短焦距预设之间缩放时毫米刻度线过密重叠或过稀。
    /// - 【边界条件】：步长最低为 `5.0 mm`。
    /// - 【副作用说明】：纯函数。
    public func niceZGridStepMM() -> Double {
        let span = max(20.0, maxZMM - minZMM)
        let rawStep = span / 6.0
        let candidates: [Double] = [5, 10, 20, 25, 50, 100, 150, 200, 250]
        return candidates.first { $0 >= rawStep } ?? 250.0
    }
}

/// 【职责说明】：将光学长凳追迹快照格式化为适用于 `TelemetryGridSection` 与 `TelemetryReadoutBadge` 的标准化纯英文遥测条目。
/// 【设计模式】：无状态展示数据映射器（Telemetry Presenter Formatter）。
/// 【设计原则】：遵循单一职责原则(SRP)与 0 中文用户文案规范。
public enum OpticsTelemetryFormatter {
    /// 生成核心一阶旁轴与焦比遥测条目列表。
    ///
    /// - 【业务意图】：向用户呈现有效焦距、后截距、焦比、数值孔径与出入瞳信息。
    /// - 【边界条件】：无穷大焦距或无焦系统自动格式化为 `"Inf (Afocal)"`。
    /// - 【副作用说明】：纯函数。
    public static func paraxialItems(from snapshot: OpticsWorkbenchSnapshot) -> [TelemetryItem] {
        let p = snapshot.paraxialSummary
        let eflText = p.effectiveFocalLengthMM.isFinite
            ? String(format: "%.1f", p.effectiveFocalLengthMM)
            : "Inf (Afocal)"
        let bfdText = p.backFocalDistanceMM.isFinite
            ? String(format: "%.2f", p.backFocalDistanceMM)
            : "Afocal"

        return [
            TelemetryItem(
                id: "opt.efl",
                label: "Effective Focal Length",
                value: eflText,
                unit: p.effectiveFocalLengthMM.isFinite ? "mm" : nil,
                tone: .cyan,
                systemImage: "arrow.left.and.right"
            ),
            TelemetryItem(
                id: "opt.fnum",
                label: "Focal Ratio",
                value: String(format: "f/%.2f", p.fNumber),
                unit: String(format: "NA %.3f", p.numericalAperture),
                tone: .gold,
                systemImage: "camera.aperture"
            ),
            TelemetryItem(
                id: "opt.bfd",
                label: "Back Focal Distance",
                value: bfdText,
                unit: p.backFocalDistanceMM.isFinite ? "mm" : nil,
                tone: .neutral
            ),
            TelemetryItem(
                id: "opt.pupil",
                label: "Entrance / Exit Pupil",
                value: String(format: "%.1f / %.2f", p.entrancePupilDiameterMM, p.exitPupilDiameterMM),
                unit: "mm",
                tone: .neutral
            ),
            TelemetryItem(
                id: "opt.relief",
                label: "Eye Relief",
                value: String(format: "%.1f", p.eyeReliefMM),
                unit: "mm",
                tone: .neutral
            ),
            TelemetryItem(
                id: "opt.obs",
                label: "Central Obstruction",
                value: String(format: "%.1f%%", p.centralObstructionRatio * 100.0),
                unit: p.centralObstructionRatio > 0.35 ? "High" : "Linear",
                tone: p.centralObstructionRatio > 0.35 ? .coral : .neutral
            )
        ]
    }

    /// 生成像差与波前质量遥测条目列表（点列 RMS、艾里斑、Strehl、LSA、LCA、彗差与波前 OPD）。
    ///
    /// - 【业务意图】：把球差、色差、彗差及衍射极限达标评估用精密等宽表格展现。
    /// - 【边界条件】：自动根据 `Strehl >= 0.80` 与 `isDiffractionLimited` 选定 `.emerald` 或 `.coral` 提示色调。
    /// - 【副作用说明】：纯函数。
    public static func aberrationItems(from snapshot: OpticsWorkbenchSnapshot) -> [TelemetryItem] {
        let m = snapshot.metrics
        let w = snapshot.wavefrontOPD
        let isDiff = m.isDiffractionLimited

        return [
            TelemetryItem(
                id: "opt.strehl",
                label: "Strehl Ratio",
                value: String(format: "%.3f", m.strehlRatioEstimate),
                unit: isDiff ? "Diffraction-Limited" : "Aberrated",
                tone: isDiff ? .emerald : .coral,
                systemImage: isDiff ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
            ),
            TelemetryItem(
                id: "opt.rms",
                label: "RMS Spot / Airy Disk",
                value: String(format: "%.2f / %.2f", m.rmsSpotRadiusMicrons, m.airyDiskRadiusMicrons),
                unit: "µm",
                tone: m.rmsSpotRadiusMicrons <= m.airyDiskRadiusMicrons * 1.15 ? .emerald : .gold
            ),
            TelemetryItem(
                id: "opt.lsa",
                label: "Longitudinal Spherical (LSA)",
                value: String(format: "%+.4f", m.longitudinalSphericalAberrationMM),
                unit: "mm",
                tone: abs(m.longitudinalSphericalAberrationMM) < 0.10 ? .emerald : .gold
            ),
            TelemetryItem(
                id: "opt.lca",
                label: "Chromatic Shift (F-C LCA)",
                value: String(format: "%+.4f", m.longitudinalChromaticAberrationMM),
                unit: "mm",
                tone: abs(m.longitudinalChromaticAberrationMM) < 0.25 ? .emerald : .coral
            ),
            TelemetryItem(
                id: "opt.coma",
                label: "Sagittal Coma",
                value: String(format: "%.2f", m.sagittalComaMicrons),
                unit: "µm",
                tone: m.sagittalComaMicrons < 15.0 ? .neutral : .gold
            ),
            TelemetryItem(
                id: "opt.wfe",
                label: "Wavefront RMS / P-V",
                value: String(format: "%.3f / %.3f", m.rmsWavefrontErrorWaves, w.peakToValleyWaves),
                unit: "waves",
                tone: m.rmsWavefrontErrorWaves <= 0.075 ? .emerald : .gold
            ),
            TelemetryItem(
                id: "opt.throughput",
                label: "Bundle Throughput",
                value: String(format: "%.1f%%", snapshot.bundleThroughput * 100.0),
                unit: "\(snapshot.transmittedRayCount) rays",
                tone: .cyan
            )
        ]
    }

    /// 生成目视观测与分辨力遥测条目列表（聚光力、极限星等、道斯/瑞利角分辨、视觉倍率与出瞳）。
    ///
    /// - 【业务意图】：直接呼应 `OPT-05` 与 `OPT-06` 课程关于集光力 $D^2$ 与空洞倍率上限的核心定量推导。
    /// - 【边界条件】：当目镜视觉倍率超过 $2 \times D_{\mathrm{mm}}$ 时标红警示 `"Empty Mag"`。
    /// - 【副作用说明】：纯函数。
    public static func observingPerformanceItems(from snapshot: OpticsWorkbenchSnapshot) -> [TelemetryItem] {
        let perf = snapshot.telescopePerformance
        let isEmptyMag = perf.visualMagnificationWithEyepiece > perf.maximumUsefulMagnification

        return [
            TelemetryItem(
                id: "opt.area",
                label: "Collecting Area",
                value: String(format: "%.1f", perf.effectiveCollectingAreaCm2),
                unit: String(format: "cm² (%.0fx eye)", perf.lightGatheringPowerVsEye),
                tone: .cyan
            ),
            TelemetryItem(
                id: "opt.limmag",
                label: "Limiting Magnitude",
                value: String(format: "%.2f", perf.theoreticalLimitingMagnitude),
                unit: "mag",
                tone: .gold
            ),
            TelemetryItem(
                id: "opt.dawes",
                label: "Dawes / Rayleigh Limit",
                value: String(format: "%.2f\" / %.2f\"", perf.dawesResolutionArcsec, perf.rayleighResolutionArcsec),
                unit: nil,
                tone: .violet
            ),
            TelemetryItem(
                id: "opt.plate",
                label: "Focal Plate Scale",
                value: String(format: "%.1f", perf.plateScaleArcsecPerMM),
                unit: "arcsec/mm",
                tone: .neutral
            ),
            TelemetryItem(
                id: "opt.mag",
                label: "Visual Magnification",
                value: String(format: "%.1fx", perf.visualMagnificationWithEyepiece),
                unit: String(format: "max %.0fx", perf.maximumUsefulMagnification),
                tone: isEmptyMag ? .coral : .emerald
            ),
            TelemetryItem(
                id: "opt.exitpupil",
                label: "Eyepiece Exit Pupil",
                value: String(format: "%.2f", perf.eyepieceExitPupilMM),
                unit: isEmptyMag ? "mm (Dim)" : "mm",
                tone: perf.eyepieceExitPupilMM < 0.5 ? .coral : .emerald
            )
        ]
    }

    /// 生成画布顶部四枚紧凑实时遥测胶囊列表（严格控制在 393pt 窄屏不截断）。
    ///
    /// - 【业务意图】：在光学长凳视口上方随时展示焦比、弥散斑/艾里斑、施特雷尔比与纵向色差核心指标。
    /// - 【边界条件】：数值保持简短紧凑等宽格式。
    /// - 【副作用说明】：纯函数。
    public static func compactHUDBadges(from snapshot: OpticsWorkbenchSnapshot) -> [TelemetryItem] {
        let m = snapshot.metrics
        let eflShort = m.effectiveFocalLengthMM.isFinite
            ? String(format: "%.0f mm", m.effectiveFocalLengthMM)
            : "Afocal"
        let strehlTone: TelemetryTone = m.isDiffractionLimited ? .emerald : .coral
        let lcaTone: TelemetryTone = abs(m.longitudinalChromaticAberrationMM) < 0.25 ? .emerald : .coral
        let rmsText = m.rmsSpotRadiusMicrons >= 100.0
            ? String(format: "%.0f", m.rmsSpotRadiusMicrons)
            : String(format: "%.1f", m.rmsSpotRadiusMicrons)
        let airyText = String(format: "%.1f", m.airyDiskRadiusMicrons)

        return [
            TelemetryItem(
                id: "hud.optics.efl",
                label: "LENS",
                value: eflShort,
                unit: String(format: "f/%.1f", m.fNumber),
                tone: .cyan
            ),
            TelemetryItem(
                id: "hud.optics.rms",
                label: "SPOT",
                value: "\(rmsText)/\(airyText)",
                unit: "µm",
                tone: m.rmsSpotRadiusMicrons <= m.airyDiskRadiusMicrons * 1.15 ? .emerald : .gold
            ),
            TelemetryItem(
                id: "hud.optics.strehl",
                label: "STREHL",
                value: String(format: "%.2f", m.strehlRatioEstimate),
                unit: nil,
                tone: strehlTone
            ),
            TelemetryItem(
                id: "hud.optics.lca",
                label: "LCA",
                value: String(format: "%.2f", abs(m.longitudinalChromaticAberrationMM)),
                unit: "mm",
                tone: lcaTone
            )
        ]
    }
}

/// 【职责说明】：描述天文目镜视场仿真器内置的标准双星、行星与深空观测目标角尺度与光谱色泽规格。
/// 【设计模式】：不可变观测目标值对象（Eyepiece Target Descriptor）。
/// 【设计原则】：遵循单一职责原则(SRP)与天文真实角秒定标原则。
public struct TelescopeEyepieceTarget: Identifiable, Sendable, Equatable, Hashable {
    /// 目标标识。
    public let id: String
    /// 英文目标名称（如 `"Epsilon Lyrae (Double-Double)"`）。
    public let title: String
    /// 目标物理角尺度或双星角距说明（单位：角秒）。
    public let angularSpanArcsec: Double
    /// 伴星角距（若为双星/聚星系统，供分辨参考）。
    public let separationArcsec: Double?
    /// 目标视觉类别（双星、行星光环或行星状星云）。
    public let kind: TargetVisualKind
    /// 目标物理简介与观测难点提示。
    public let observingHint: String

    /// 【职责说明】：区分目镜视场渲染目标的光学形态绘制模式。
    /// 【设计模式】：绘制分支策略枚举。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum TargetVisualKind: String, Sendable, Codable, Equatable, Hashable {
        /// 彩色主伴双星系统（如辇道增七 Albireo 金蓝双星）。
        case colorfulBinary
        /// 四重紧密双双星分辨考验（天琴座 ε）。
        case doubleDoubleQuad
        /// 土星本体及卡西尼环缝行星目标。
        case ringedPlanet
        /// 猎户座 M42 四边形聚星与星云核心。
        case trapeziumCluster
        /// 天琴座 M57 环状行星状星云。
        case ringNebula
    }

    /// 【业务意图】：构造目镜观测基准天体描述。
    /// 【边界条件】：角秒参数强制正值保护。
    /// 【副作用说明】：无。
    public init(
        id: String,
        title: String,
        angularSpanArcsec: Double,
        separationArcsec: Double?,
        kind: TargetVisualKind,
        observingHint: String
    ) {
        self.id = id
        self.title = title
        self.angularSpanArcsec = max(0.5, angularSpanArcsec)
        self.separationArcsec = separationArcsec
        self.kind = kind
        self.observingHint = observingHint
    }

    /// 目镜模拟视图安全显式默认目击目标（天琴座 ε 四重双星，不依赖任何隐式数组下标回退）。
    public static let defaultTarget = TelescopeEyepieceTarget(
        id: "eps_lyrae",
        title: "Epsilon Lyrae (Double-Double)",
        angularSpanArcsec: 208.0,
        separationArcsec: 2.3,
        kind: .doubleDoubleQuad,
        observingHint: "Two pairs separated by 2.3\" and 2.4\": requires >= 60 mm Dawes resolution and steady diffraction optics."
    )

    /// 供光学目镜视场模拟器内置使用的五组经典真实天空检验目标。
    public static let standardTargets: [TelescopeEyepieceTarget] = [
        TelescopeEyepieceTarget(
            id: "albireo",
            title: "Albireo (Beta Cygni)",
            angularSpanArcsec: 34.3,
            separationArcsec: 34.3,
            kind: .colorfulBinary,
            observingHint: "Amber K3 giant + sapphire B8 companion (34.3\" wide): exposes purple chromatic halos in singlets."
        ),
        TelescopeEyepieceTarget(
            id: "eps_lyrae",
            title: "Epsilon Lyrae (Double-Double)",
            angularSpanArcsec: 208.0,
            separationArcsec: 2.3,
            kind: .doubleDoubleQuad,
            observingHint: "Two pairs separated by 2.3\" and 2.4\": requires >= 60 mm Dawes resolution and steady diffraction optics."
        ),
        TelescopeEyepieceTarget(
            id: "saturn",
            title: "Saturn & Cassini Division",
            angularSpanArcsec: 42.0,
            separationArcsec: 0.7,
            kind: .ringedPlanet,
            observingHint: "0.7\" Cassini ring gap tests high-frequency MTF contrast against large secondary obstructions and empty zoom."
        ),
        TelescopeEyepieceTarget(
            id: "trapezium",
            title: "Orion Trapezium (Theta1 Ori)",
            angularSpanArcsec: 22.0,
            separationArcsec: 8.7,
            kind: .trapeziumCluster,
            observingHint: "Four tight OB stars embedded in nebulosity: wide exit pupils preserve faint nebula glow."
        ),
        TelescopeEyepieceTarget(
            id: "m57",
            title: "M57 Ring Nebula",
            angularSpanArcsec: 76.0,
            separationArcsec: nil,
            kind: .ringNebula,
            observingHint: "Faint 8.8-mag glowing shell: demonstrates how pushing magnification drops exit pupil and dims surface brightness."
        )
    ]
}

/// 【职责说明】：标识目镜表观视场（AFOV）常见光学结构规格，决定真实视场 $\mathrm{TFOV} = \mathrm{AFOV} / M$。
/// 【设计模式】：目镜视场角策略枚举。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum EyepieceApparentFieldPreset: String, CaseIterable, Sendable, Equatable, Hashable, Identifiable {
    /// 经典对称普罗素目镜（52° 表观视场）。
    case plossl52
    /// 广角天文学目镜（68° 表观视场）。
    case wideField68
    /// 超广角望远镜目镜（82° 表观视场）。
    case ultraWide82

    /// 唯一标识。
    public var id: String { rawValue }

    /// 表观视场角度数（deg）。
    public var apparentFOVDeg: Double {
        switch self {
        case .plossl52: return 52.0
        case .wideField68: return 68.0
        case .ultraWide82: return 82.0
        }
    }

    /// 面向 UI 胶囊的英文短标签。
    public var shortLabel: String {
        switch self {
        case .plossl52: return "52° Plossl"
        case .wideField68: return "68° Wide"
        case .ultraWide82: return "82° Ultra"
        }
    }
}

/// 【职责说明】：为光学实验台各绘图画布和胶囊选择按钮提供统一无重复的样式封装修饰器。
/// 【设计模式】：组合装饰器扩展（Shared View Stylers）。
/// 【设计原则】：遵循 DRY 原则与单一职责原则(SRP)，消除多视图间相同的圆角边框及胶囊背景重复代码块。
public extension View {
    /// 为科学光学曲线画布应用统一的画布底色、圆角裁切与 1pt 仪器发丝边框。
    ///
    /// - 【业务意图】：统一所有 Spot Diagram、Airy PSF、Sellmeier、Ray Fan 及阿贝图的画布边框视觉规格。
    /// - 【边界条件】：`height` 钳位至少 `60pt`；自动适配暗夜与白昼主题边框线。
    /// - 【副作用说明】：无。
    func apsisOpticsPlotCanvasFrame(height: CGFloat, theme: ApsisTheme) -> some View {
        let safeHeight = max(60.0, height)
        return self
            .frame(height: safeHeight)
            .frame(maxWidth: .infinity)
            .background(theme.colors.canvasVoid)
            .clipShape(RoundedRectangle(cornerRadius: 10.0, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                    .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
            }
    }

    /// 为光学微调标签按钮统一应用紧凑胶囊选中底托、内边距、细边框修饰与至少 `44×44pt` 无障碍可触控包络。
    ///
    /// - 【业务意图】：在预设波长、缩孔口径、圆锥常数等选择行间复用统一硬件推钮样式并消除样板重复。
    /// - 【边界条件】：视觉胶囊高度保持至少 `34pt` 紧凑外观，同时外层透明包络严格满足 `>= 44×44pt` 点击热区。
    /// - 【副作用说明】：无。
    func apsisOpticsSelectablePillChrome(
        isSelected: Bool,
        accentColor: Color,
        theme: ApsisTheme
    ) -> some View {
        self
            .padding(.horizontal, 10.0)
            .padding(.vertical, 6.0)
            .frame(minHeight: 34.0)
            .background {
                Capsule(style: .continuous)
                    .fill(isSelected ? accentColor : theme.colors.surfacePrimary)
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
            }
            .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
            .contentShape(Rectangle())
    }
}

/// 【职责说明】：统一渲染光学工作台水平滚动条内的高触感单选药丸芯片，消除不同控件栏重复的按钮与边框模板代码。
/// 【设计模式】：无状态原子展示组件（Stateless Pill Button Leaf）。
/// 【设计原则】：遵循单一职责原则(SRP)与 DRY 原则，保证最小触控舒适度与一致动态字体表现。
public struct OpticsSelectablePillButton: View {
    @Environment(\.apsisTheme) private var theme

    private let title: String
    private let isSelected: Bool
    private let accentColor: Color
    private let action: () -> Void

    /// 【业务意图】：构建单个可点选光学参数药丸按钮。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：点击触发外部注入动作闭包。
    public init(
        title: String,
        isSelected: Bool,
        accentColor: Color,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.isSelected = isSelected
        self.accentColor = accentColor
        self.action = action
    }

    /// 渲染带选中状态底托的等宽芯片按钮。
    public var body: some View {
        Button(action: action) {
            Text(title)
                .apsisTextStyle(
                    .badgeCounter,
                    color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                    clampDynamicType: true
                )
                .apsisOpticsSelectablePillChrome(
                    isSelected: isSelected,
                    accentColor: accentColor,
                    theme: theme
                )
        }
        .buttonStyle(.plain)
    }
}
