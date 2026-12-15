import Foundation

/// 【职责说明】：承载光学实验台六大经典望远镜与透镜预设的完整英文教学元数据与设计规格说明。
/// 【设计模式】：预设描述值对象（Preset Metadata Descriptor）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文界面文案规范。
public struct OpticalPresetDescriptor: Sendable, Codable, Equatable, Identifiable {
    /// 关联预设类型标识。
    public var id: OpticalPresetKind { presetKind }
    /// 望远镜预设分类。
    public let presetKind: OpticalPresetKind
    /// 英文可读系统名称。
    public let title: String
    /// 标称口径与焦比速查标签（如 `"80 mm f/7.5"`）。
    public let apertureAndFocalLabel: String
    /// 光学结构原理英文简述。
    public let architectureSummary: String
    /// 核心像差特点与物理教学要点（英文）。
    public let aberrationTeachingNote: String
    /// 默认推荐使用的波段集合（nm）。
    public let recommendedWavelengthsNm: [Double]
    /// 系统包含的光学玻璃或反射面描述。
    public let opticalMaterialsSummary: String
    /// 关联费曼课程编号列表。
    public let linkedFeynmanLessonIDs: [String]

    /// 【业务意图】：构建望远镜预设教学说明书。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        presetKind: OpticalPresetKind,
        title: String,
        apertureAndFocalLabel: String,
        architectureSummary: String,
        aberrationTeachingNote: String,
        recommendedWavelengthsNm: [Double],
        opticalMaterialsSummary: String,
        linkedFeynmanLessonIDs: [String]
    ) {
        self.presetKind = presetKind
        self.title = title
        self.apertureAndFocalLabel = apertureAndFocalLabel
        self.architectureSummary = architectureSummary
        self.aberrationTeachingNote = aberrationTeachingNote
        self.recommendedWavelengthsNm = recommendedWavelengthsNm
        self.opticalMaterialsSummary = opticalMaterialsSummary
        self.linkedFeynmanLessonIDs = linkedFeynmanLessonIDs
    }
}

/// 【职责说明】：声明式描述用户或费曼课程脚本可对光学系统施加的各项参数调整指令，天然适配撤销/重做命令封装。
/// 【设计模式】：参数变更代数数据类型（Declarative Mutation ADT）。
/// 【设计原则】：遵循开闭原则(OCP)与迪米特法则(LoD)。
public enum OpticsParameterMutation: Sendable, Codable, Equatable, Hashable {
    /// 修改指定索引元件前光学面的顶点曲率半径（$\mathrm{mm}$）。
    case setFrontRadiusOfCurvature(elementIndex: Int, radiusMM: Double)
    /// 修改指定索引元件后光学面的顶点曲率半径（$\mathrm{mm}$）。
    case setBackRadiusOfCurvature(elementIndex: Int, radiusMM: Double)
    /// 修改指定索引元件主表面（前表面）的二次曲面圆锥常数 $K$。
    case setConicConstant(elementIndex: Int, conicConstant: Double)
    /// 修改指定索引透镜的光学玻璃牌号（同步更新前后面介质链接）。
    case setElementGlass(elementIndex: Int, glassKind: OpticalGlassKind)
    /// 修改系统孔径光阑通光半孔径（$\mathrm{mm}$），同步自适应入瞳直径。
    case setApertureStopRadius(radiusMM: Double)
    /// 修改中心副镜遮拦半孔径（$\mathrm{mm}$）。
    case setCentralObstructionRadius(radiusMM: Double)
    /// 修改指定索引元件表面的增透/反射镀膜效率（`0.50 ~ 1.0`）。
    case setCoatingEfficiency(elementIndex: Int, efficiency: Double)
    /// 手动微调传感器焦平面的轴向位置 $Z$（$\mathrm{mm}$）。
    case setFocalPlaneZ(zMillimeters: Double)
    /// 调节星体离轴视场半角（度）。
    case setFieldAngle(degrees: Double)
    /// 切换设计主波长（$\mathrm{nm}$）。
    case setPrimaryWavelength(nanometers: Double)
    /// 启用或旁路指定索引光学元件（用于对照实验）。
    case setElementEnabled(elementIndex: Int, isEnabled: Bool)
    /// 修改或清空指定表面 ID 上的装调偏心倾角扰动。
    case setSurfacePerturbation(surfaceID: UUID, perturbation: OpticalSurfacePerturbation)

    /// 供命令历史记录与审计日志使用的简洁纯英文摘要。
    public var englishAuditDescription: String {
        switch self {
        case let .setFrontRadiusOfCurvature(idx, r):
            return String(format: "Adjust element #%d front radius to %.1f mm", idx + 1, r)
        case let .setBackRadiusOfCurvature(idx, r):
            return String(format: "Adjust element #%d rear radius to %.1f mm", idx + 1, r)
        case let .setConicConstant(idx, k):
            return String(format: "Set element #%d conic constant K = %.3f", idx + 1, k)
        case let .setElementGlass(idx, glass):
            return "Swap element #\(idx + 1) glass to \(glass.displayName)"
        case let .setApertureStopRadius(r):
            return String(format: "Set aperture stop radius to %.1f mm", r)
        case let .setCentralObstructionRadius(r):
            return String(format: "Set central obstruction radius to %.1f mm", r)
        case let .setCoatingEfficiency(idx, eff):
            return String(format: "Set element #%d coating efficiency to %.1f%%", idx + 1, eff * 100.0)
        case let .setFocalPlaneZ(z):
            return String(format: "Shift sensor focal plane Z to %.2f mm", z)
        case let .setFieldAngle(deg):
            return String(format: "Set field angle to %.2f°", deg)
        case let .setPrimaryWavelength(nm):
            return String(format: "Select reference wavelength %.1f nm", nm)
        case let .setElementEnabled(idx, enabled):
            return "\(enabled ? "Enable" : "Bypass") optical element #\(idx + 1)"
        case .setSurfacePerturbation:
            return "Update optical surface alignment perturbation"
        }
    }
}

/// 【职责说明】：工厂与故障注入管理器，构建六大经典望远镜真实光学处方、六大光学故障种子并执行精准参数突变与修复校验。
/// 【设计模式】：静态工厂模式（Preset Factory）+ 领域变异服务。
/// 【设计原则】：遵循单一职责原则(SRP)、开闭原则(OCP)与零硬编码假数据物理真实性原则。
public enum OpticalInstrumentPresets {
    /// 全套六大望远镜光学系统教学说明清单。
    public static let allDescriptors: [OpticalPresetDescriptor] = [
        OpticalPresetDescriptor(
            presetKind: .singletSphericalRefractor,
            title: "Spherical Singlet Refractor",
            apertureAndFocalLabel: "48 mm f/10.3 (Unmasked 92 mm)",
            architectureSummary: "A single spherical N-BK7 borosilicate crown biconvex objective behind a removable front aperture mask.",
            aberrationTeachingNote: "Exposes textbook longitudinal spherical aberration and wide F-to-C chromatic focal separation (~8.6 mm), demonstrating why single lenses show purple halos.",
            recommendedWavelengthsNm: FraunhoferSpectralLine.rgbThreeBand.map(\.wavelengthNm),
            opticalMaterialsSummary: "Schott N-BK7 Crown (nd = 1.5168, Vd = 64.17)",
            linkedFeynmanLessonIDs: ["OPT-01", "OPT-02"]
        ),
        OpticalPresetDescriptor(
            presetKind: .achromaticDoubletFraunhofer,
            title: "Fraunhofer Achromatic Doublet",
            apertureAndFocalLabel: "80 mm f/7.4 (EFL 595 mm)",
            architectureSummary: "Air-spaced positive N-BK7 crown front lens paired with a negative N-F2 flint rear corrector following Fraunhofer's bending condition.",
            aberrationTeachingNote: "Cancels primary blue-red longitudinal chromatic aberration and third-order spherical aberration, leaving only mild violet secondary spectrum.",
            recommendedWavelengthsNm: FraunhoferSpectralLine.rgbThreeBand.map(\.wavelengthNm),
            opticalMaterialsSummary: "Schott N-BK7 Crown + Schott N-F2 Flint",
            linkedFeynmanLessonIDs: ["OPT-02", "OPT-03"]
        ),
        OpticalPresetDescriptor(
            presetKind: .apochromaticTriplet,
            title: "CaF2 Apochromatic Triplet",
            apertureAndFocalLabel: "80 mm f/8.1 (EFL 651 mm)",
            architectureSummary: "Air-spaced three-element objective uniting UV Fused Silica, anomalous-dispersion Calcium Fluoride (CaF2), and Schott N-F2 flint.",
            aberrationTeachingNote: "Brings g, F, e, and C Fraunhofer wavelengths within micrometers of a shared diffraction-limited focus by exploiting CaF2's positive delta Pg,F.",
            recommendedWavelengthsNm: FraunhoferSpectralLine.fourBandApochromat.map(\.wavelengthNm),
            opticalMaterialsSummary: "UV Fused Silica + CaF2 Fluorite + Schott N-F2",
            linkedFeynmanLessonIDs: ["OPT-03", "OPT-06"]
        ),
        OpticalPresetDescriptor(
            presetKind: .newtonianParabolicReflector,
            title: "Newtonian Parabolic Reflector",
            apertureAndFocalLabel: "150 mm f/5.0 (EFL 750 mm)",
            architectureSummary: "Paraboloidal primary mirror (K = -1.0) paired with a flat diagonal fold mirror and four-vane secondary spider obstruction.",
            aberrationTeachingNote: "Completely immune to chromatic dispersion and free of on-axis spherical aberration, while central obstruction and spider vanes redistribute Airy energy into rings and spikes.",
            recommendedWavelengthsNm: FraunhoferSpectralLine.rgbThreeBand.map(\.wavelengthNm),
            opticalMaterialsSummary: "Protected Aluminum First-Surface Mirrors (K = -1.0)",
            linkedFeynmanLessonIDs: ["OPT-04", "OPT-05"]
        ),
        OpticalPresetDescriptor(
            presetKind: .cassegrainReflector,
            title: "Cassegrain Folded Reflector",
            apertureAndFocalLabel: "150 mm f/7.3 (EFL 1100 mm)",
            architectureSummary: "Classical Cassegrain pairing a parabolic primary mirror (K1 = -1.0) with a magnifying convex hyperbolic secondary mirror (K2 = -3.0625).",
            aberrationTeachingNote: "Compresses a 1,100 mm focal length into a compact 225 mm mirror separation while strictly cancelling on-axis spherical aberration.",
            recommendedWavelengthsNm: FraunhoferSpectralLine.rgbThreeBand.map(\.wavelengthNm),
            opticalMaterialsSummary: "Parabolic Primary + Hyperbolic Convex Secondary",
            linkedFeynmanLessonIDs: ["OPT-04", "OPT-05"]
        ),
        OpticalPresetDescriptor(
            presetKind: .keplerianTelescopeWithEyepiece,
            title: "Keplerian Refractor + Eyepiece",
            apertureAndFocalLabel: "60 mm Objective · 7.9x Visual",
            architectureSummary: "Achromatic doublet objective forming an inverted prime-focus image, recollimated by a symmetric eyepiece into a 7.6 mm exit pupil and observer eye lens.",
            aberrationTeachingNote: "Visualizes intermediate focus inversion, exit-pupil compression by 1/M, eye relief geometry, and off-axis angular magnification.",
            recommendedWavelengthsNm: FraunhoferSpectralLine.rgbThreeBand.map(\.wavelengthNm),
            opticalMaterialsSummary: "N-BK7/N-F2 Objective + Symmetric N-BK7 Eyepiece",
            linkedFeynmanLessonIDs: ["OPT-01", "OPT-06"]
        )
    ]

    /// 全套六大内置物理故障排查挑战种子（覆盖球差圆锥常数、火石装反、光阑缺失、副镜偏心、无镀膜色散光晕与传感器离焦）。
    public static let allFaultScenarios: [OpticalFaultScenario] = [
        OpticalFaultScenario(
            id: "OPT-FAULT-01",
            title: "Spherical Mirror Wrong Conic (K = 0 vs -1)",
            symptomSummary: "Marginal rays focus 4.7 mm closer to the primary mirror than paraxial rays, inflating the on-axis spot radius above 150 microns and dropping Strehl below 0.15.",
            faultySurfaceLabel: "Parabolic Primary Mirror",
            faultParameterKey: "primary_conic_constant",
            nominalValue: -1.0,
            faultyValue: 0.0,
            diagnosticQuestion: "Which surface figure defect causes outer-zone starlight on this f/5 Newtonian reflector to cross the axis ahead of the central zone?",
            resolutionExplanation: "A spherical surface (K = 0) bends steep outer rays too strongly compared to a paraboloid (K = -1). Restoring conic constant K = -1.0 flattens the mirror rim just enough for all zones to share an exact common focus."
        ),
        OpticalFaultScenario(
            id: "OPT-FAULT-02",
            title: "Reversed Flint/Crown Doublet Orientation",
            symptomSummary: "The refractor exhibits catastrophic longitudinal spherical flare (> 14 mm LSA), back-focus shift of -18 mm, and degraded polychromatic Strehl.",
            faultySurfaceLabel: "N-F2 Flint Corrector",
            faultParameterKey: "flint_orientation_reversed",
            nominalValue: 0.0,
            faultyValue: 1.0,
            diagnosticQuestion: "Why did an otherwise matched Fraunhofer doublet suddenly fail spherical correction and shift focus by 18 mm after reassembly?",
            resolutionExplanation: "The rear N-F2 flint lens was installed backward, breaking the nearly concentric inner air gap (R2 ~ R3). Reversing the flint element restores inner-surface spherical cancellation."
        ),
        OpticalFaultScenario(
            id: "OPT-FAULT-03",
            title: "Missing Aperture Stop Edge Glare",
            symptomSummary: "Outer steep rays flood through the lens periphery, multiplying the spherical blur circle by nearly 8x with bright edge flare rings.",
            faultySurfaceLabel: "Entrance Aperture Stop",
            faultParameterKey: "aperture_stop_radius_mm",
            nominalValue: 24.0,
            faultyValue: 46.0,
            diagnosticQuestion: "Why did widening or removing the front aperture stop cause spherical blur on this crown singlet to explode?",
            resolutionExplanation: "Transverse spherical aberration scales with the cube of aperture radius (r^3). Reinstalling the 24.0 mm stop blocks steep outer marginal rays while preserving crisp central resolution."
        ),
        OpticalFaultScenario(
            id: "OPT-FAULT-04",
            title: "Decentered Cassegrain Secondary Mirror",
            symptomSummary: "On-axis star images distort into a strongly asymmetric, fan-shaped comatic plume displaced laterally across the sensor.",
            faultySurfaceLabel: "Hyperbolic Secondary Mirror",
            faultParameterKey: "secondary_decenter_y_mm",
            nominalValue: 0.0,
            faultyValue: 2.2,
            diagnosticQuestion: "Which alignment fault produces pure axial coma and lateral focal drift on a zero-field-angle reflector?",
            resolutionExplanation: "Even a 2.2 mm transverse decenter of the convex hyperbolic secondary breaks optical-axis symmetry, injecting severe axial coma because the secondary magnifies beam tilt by 3.67x."
        ),
        OpticalFaultScenario(
            id: "OPT-FAULT-05",
            title: "Uncoated Single Crown Chromatic Halo",
            symptomSummary: "Blue F-line and red C-line rays separate axially by over 7 mm while surface ghost reflections trim throughput by ~12%.",
            faultySurfaceLabel: "N-F2 Flint Corrector",
            faultParameterKey: "flint_corrector_enabled",
            nominalValue: 1.0,
            faultyValue: 0.0,
            diagnosticQuestion: "Why does the telescope show intense violet-red color fringing and noticeably dimmer throughput?",
            resolutionExplanation: "Bypassing the N-F2 flint corrector leaves an uncorrected single crown glass whose Abbe dispersion spreads F and C wavelengths apart, while uncoated surfaces double Fresnel reflection losses."
        ),
        OpticalFaultScenario(
            id: "OPT-FAULT-06",
            title: "Wrong Sensor Back-Focus Position",
            symptomSummary: "Despite zero spherical or chromatic aberration in the triplet objective, all wavelengths expand into a uniform geometric defocus disk exceeding 1,100 microns.",
            faultySurfaceLabel: "Focal Plane Sensor",
            faultParameterKey: "sensor_back_focus_offset_mm",
            nominalValue: 0.0,
            faultyValue: 18.0,
            diagnosticQuestion: "All four spectral lines share the same focal point, yet the spot diagram is huge and circular—what must be corrected?",
            resolutionExplanation: "The sensor plane sits 18.0 mm behind the paraxial focal plane. Returning back-focus offset to 0.0 mm (or running ABCD auto-focus) collapses the uniform defocus cone back inside the Airy disk."
        )
    ]

    /// 【业务意图】：检索指定预设的英文教学说明书。
    /// 【边界条件】：所有枚举分支完整覆盖。
    /// 【副作用说明】：纯查询。
    public static func descriptor(for kind: OpticalPresetKind) -> OpticalPresetDescriptor {
        allDescriptors.first { $0.presetKind == kind } ?? allDescriptors[0]
    }

    /// 【业务意图】：构建包含真实 Schott 玻璃材质与精确优化曲率的六大光学系统预设实例。
    /// 【边界条件】：默认焦面精确对齐 ABCD 最佳对焦点；开启 `autoFocus` 标记时同步保留系统配置。
    /// 【副作用说明】：纯值对象构造。
    public static func buildPreset(
        _ kind: OpticalPresetKind,
        autoFocus: Bool = false
    ) -> OpticalTrain {
        switch kind {
        case .singletSphericalRefractor:
            // 最佳形单透镜（Coddington 近似）：48 mm 标称光阑（裸片 92 mm），f = 496.37 mm，z_focus = 508.85 mm
            let stop = OpticalElement(
                name: "Front Aperture Stop",
                role: .apertureStop,
                frontSurface: OpticalSurface(
                    label: "Entrance Aperture Stop",
                    surfaceKind: .apertureStop,
                    vertexZMillimeters: 0.0,
                    radiusOfCurvatureMM: .infinity,
                    clearApertureRadiusMM: 24.0,
                    coatingEfficiency: 1.0
                )
            )
            let lens = OpticalElement(
                name: "N-BK7 Spherical Singlet",
                role: .objectiveLens,
                frontSurface: OpticalSurface(
                    label: "Front Crown Surface (R1)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 5.0,
                    radiusOfCurvatureMM: 300.0,
                    clearApertureRadiusMM: 48.0,
                    materialBefore: nil,
                    materialAfter: .nBK7,
                    coatingEfficiency: 0.985
                ),
                backSurface: OpticalSurface(
                    label: "Rear Crown Surface (R2)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 17.0,
                    radiusOfCurvatureMM: -1_800.0,
                    clearApertureRadiusMM: 48.0,
                    materialBefore: .nBK7,
                    materialAfter: nil,
                    coatingEfficiency: 0.985
                ),
                glassKind: .nBK7
            )
            return OpticalTrain(
                name: kind.displayTitle,
                presetKind: kind,
                elements: [stop, lens],
                entrancePupilDiameterMM: 48.0,
                focalPlaneZMillimeters: 507.40,
                fieldAngleDeg: 0.0,
                primaryWavelengthNm: FraunhoferSpectralLine.eLine546.wavelengthNm,
                isAutoFocusEnabled: autoFocus
            )

        case .achromaticDoubletFraunhofer:
            // 经数值精调的 80 mm f/7.4 夫琅禾费消色差双合透镜：LSA ~ 0.0007 mm, LCA ~ 0.002 mm
            let stop = OpticalElement(
                name: "Objective Aperture Cell",
                role: .apertureStop,
                frontSurface: OpticalSurface(
                    label: "Entrance Aperture Stop",
                    surfaceKind: .apertureStop,
                    vertexZMillimeters: 0.0,
                    radiusOfCurvatureMM: .infinity,
                    clearApertureRadiusMM: 40.0,
                    coatingEfficiency: 1.0
                )
            )
            let crown = OpticalElement(
                name: "N-BK7 Crown Objective",
                role: .objectiveLens,
                frontSurface: OpticalSurface(
                    label: "Front Crown Surface (R1)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 5.0,
                    radiusOfCurvatureMM: 275.932,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: nil,
                    materialAfter: .nBK7,
                    coatingEfficiency: 0.992
                ),
                backSurface: OpticalSurface(
                    label: "Rear Crown Surface (R2)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 15.0,
                    radiusOfCurvatureMM: -256.895,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: .nBK7,
                    materialAfter: nil,
                    coatingEfficiency: 0.992
                ),
                glassKind: .nBK7
            )
            let flint = OpticalElement(
                name: "N-F2 Flint Corrector",
                role: .flintCorrectorLens,
                frontSurface: OpticalSurface(
                    label: "Front Flint Surface (R3)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 15.2,
                    radiusOfCurvatureMM: -256.814,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: nil,
                    materialAfter: .nF2,
                    coatingEfficiency: 0.992
                ),
                backSurface: OpticalSurface(
                    label: "Rear Flint Surface (R4)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 21.2,
                    radiusOfCurvatureMM: -2_871.004,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: .nF2,
                    materialAfter: nil,
                    coatingEfficiency: 0.992
                ),
                glassKind: .nF2
            )
            return OpticalTrain(
                name: kind.displayTitle,
                presetKind: kind,
                elements: [stop, crown, flint],
                entrancePupilDiameterMM: 80.0,
                focalPlaneZMillimeters: 602.118,
                fieldAngleDeg: 0.0,
                primaryWavelengthNm: FraunhoferSpectralLine.eLine546.wavelengthNm,
                isAutoFocusEnabled: autoFocus
            )

        case .apochromaticTriplet:
            // 80 mm CaF2 三片式复消色差 APO（Fused Silica + CaF2 + N-F2）：g/F/d/C 汇聚误差 < 0.04 mm，全波段衍射极限
            let stop = OpticalElement(
                name: "APO Front Baffle Stop",
                role: .apertureStop,
                frontSurface: OpticalSurface(
                    label: "Entrance Aperture Stop",
                    surfaceKind: .apertureStop,
                    vertexZMillimeters: 0.0,
                    radiusOfCurvatureMM: .infinity,
                    clearApertureRadiusMM: 40.0,
                    coatingEfficiency: 1.0
                )
            )
            let frontSilica = OpticalElement(
                name: "UV Fused Silica Front Element",
                role: .objectiveLens,
                frontSurface: OpticalSurface(
                    label: "Silica Front Surface (R1)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 5.0,
                    radiusOfCurvatureMM: 490.538,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: nil,
                    materialAfter: .fusedSilica,
                    coatingEfficiency: 0.995
                ),
                backSurface: OpticalSurface(
                    label: "Silica Rear Surface (R2)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 11.0,
                    radiusOfCurvatureMM: 139.200,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: .fusedSilica,
                    materialAfter: nil,
                    coatingEfficiency: 0.995
                ),
                glassKind: .fusedSilica
            )
            let centerFluorite = OpticalElement(
                name: "CaF2 Fluorite Central Element",
                role: .objectiveLens,
                frontSurface: OpticalSurface(
                    label: "CaF2 Front Surface (R3)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 12.0,
                    radiusOfCurvatureMM: 146.711,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: nil,
                    materialAfter: .caF2,
                    coatingEfficiency: 0.995
                ),
                backSurface: OpticalSurface(
                    label: "CaF2 Rear Surface (R4)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 25.0,
                    radiusOfCurvatureMM: -318.850,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: .caF2,
                    materialAfter: nil,
                    coatingEfficiency: 0.995
                ),
                glassKind: .caF2
            )
            let rearFlint = OpticalElement(
                name: "N-F2 Rear Corrector",
                role: .flintCorrectorLens,
                frontSurface: OpticalSurface(
                    label: "Flint Front Surface (R5)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 26.0,
                    radiusOfCurvatureMM: -734.407,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: nil,
                    materialAfter: .nF2,
                    coatingEfficiency: 0.995
                ),
                backSurface: OpticalSurface(
                    label: "Flint Rear Surface (R6)",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 32.0,
                    radiusOfCurvatureMM: -1_314.284,
                    clearApertureRadiusMM: 42.0,
                    materialBefore: .nF2,
                    materialAfter: nil,
                    coatingEfficiency: 0.995
                ),
                glassKind: .nF2
            )
            return OpticalTrain(
                name: kind.displayTitle,
                presetKind: kind,
                elements: [stop, frontSilica, centerFluorite, rearFlint],
                entrancePupilDiameterMM: 80.0,
                focalPlaneZMillimeters: 653.670,
                fieldAngleDeg: 0.0,
                primaryWavelengthNm: FraunhoferSpectralLine.eLine546.wavelengthNm,
                isAutoFocusEnabled: autoFocus
            )

        case .newtonianParabolicReflector:
            // 150 mm f/5 牛顿抛物面反射望远镜（f = 750 mm，18 mm 副镜中心遮拦 + 平面折转副镜）
            let stop = OpticalElement(
                name: "Tube Front Ring & Spider Mask",
                role: .apertureStop,
                frontSurface: OpticalSurface(
                    label: "Entrance Pupil & Spider Mask",
                    surfaceKind: .apertureStop,
                    vertexZMillimeters: 50.0,
                    radiusOfCurvatureMM: .infinity,
                    clearApertureRadiusMM: 75.0,
                    centralObstructionRadiusMM: 18.0,
                    coatingEfficiency: 1.0
                )
            )
            let primary = OpticalElement(
                name: "Parabolic Primary Mirror",
                role: .primaryMirror,
                frontSurface: OpticalSurface(
                    label: "Parabolic Primary Mirror",
                    surfaceKind: .parabolic,
                    vertexZMillimeters: 750.0,
                    radiusOfCurvatureMM: -1_500.0,
                    conicConstant: -1.0,
                    clearApertureRadiusMM: 77.0,
                    centralObstructionRadiusMM: 18.0,
                    isReflective: true,
                    coatingEfficiency: 0.94
                )
            )
            let secondary = OpticalElement(
                name: "Flat Diagonal Fold Mirror",
                role: .secondaryMirror,
                frontSurface: OpticalSurface(
                    label: "Flat Secondary Mirror",
                    surfaceKind: .flat,
                    vertexZMillimeters: 150.0,
                    radiusOfCurvatureMM: .infinity,
                    conicConstant: 0.0,
                    clearApertureRadiusMM: 22.0,
                    centralObstructionRadiusMM: 0.0,
                    isReflective: true,
                    coatingEfficiency: 0.94
                )
            )
            return OpticalTrain(
                name: kind.displayTitle,
                presetKind: kind,
                elements: [stop, primary, secondary],
                entrancePupilDiameterMM: 150.0,
                focalPlaneZMillimeters: 300.0,
                fieldAngleDeg: 0.0,
                primaryWavelengthNm: FraunhoferSpectralLine.eLine546.wavelengthNm,
                isAutoFocusEnabled: autoFocus
            )

        case .cassegrainReflector:
            // 150 mm f/7.33 经典卡塞格林折返望远镜（EFL = 1100 mm，K1 = -1.0 抛物主镜 + K2 = -3.0625 双曲副镜）
            let stop = OpticalElement(
                name: "Aperture Stop & Secondary Baffle",
                role: .apertureStop,
                frontSurface: OpticalSurface(
                    label: "Cassegrain Entrance Stop",
                    surfaceKind: .apertureStop,
                    vertexZMillimeters: 50.0,
                    radiusOfCurvatureMM: .infinity,
                    clearApertureRadiusMM: 75.0,
                    centralObstructionRadiusMM: 22.0,
                    coatingEfficiency: 1.0
                )
            )
            let primary = OpticalElement(
                name: "Parabolic Primary Mirror",
                role: .primaryMirror,
                frontSurface: OpticalSurface(
                    label: "Parabolic Primary Mirror",
                    surfaceKind: .parabolic,
                    vertexZMillimeters: 420.0,
                    radiusOfCurvatureMM: -600.0,
                    conicConstant: -1.0,
                    clearApertureRadiusMM: 77.0,
                    centralObstructionRadiusMM: 22.0,
                    isReflective: true,
                    coatingEfficiency: 0.95
                )
            )
            let secondary = OpticalElement(
                name: "Hyperbolic Convex Secondary",
                role: .secondaryMirror,
                frontSurface: OpticalSurface(
                    label: "Hyperbolic Secondary Mirror",
                    surfaceKind: .hyperbolic,
                    vertexZMillimeters: 195.0,
                    radiusOfCurvatureMM: -206.25,
                    conicConstant: -3.0625,
                    clearApertureRadiusMM: 24.0,
                    centralObstructionRadiusMM: 0.0,
                    isReflective: true,
                    coatingEfficiency: 0.95
                )
            )
            return OpticalTrain(
                name: kind.displayTitle,
                presetKind: kind,
                elements: [stop, primary, secondary],
                entrancePupilDiameterMM: 150.0,
                focalPlaneZMillimeters: 470.0,
                fieldAngleDeg: 0.0,
                primaryWavelengthNm: FraunhoferSpectralLine.eLine546.wavelengthNm,
                isAutoFocusEnabled: autoFocus
            )

        case .keplerianTelescopeWithEyepiece:
            // 60 mm 7.93x 开普勒折射望远镜（物镜 f_o = 356.7 mm + 倒立中间实像场阑 + 目镜 f_e = 44.6 mm + 观察眼成像组）
            let stop = OpticalElement(
                name: "Objective Aperture Stop",
                role: .apertureStop,
                frontSurface: OpticalSurface(
                    label: "Entrance Aperture Stop",
                    surfaceKind: .apertureStop,
                    vertexZMillimeters: 0.0,
                    radiusOfCurvatureMM: .infinity,
                    clearApertureRadiusMM: 30.0,
                    coatingEfficiency: 1.0
                )
            )
            let objCrown = OpticalElement(
                name: "Keplerian Objective Crown",
                role: .objectiveLens,
                frontSurface: OpticalSurface(
                    label: "Objective Front Surface",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 5.0,
                    radiusOfCurvatureMM: 166.078,
                    clearApertureRadiusMM: 32.0,
                    materialBefore: nil,
                    materialAfter: .nBK7,
                    coatingEfficiency: 0.992
                ),
                backSurface: OpticalSurface(
                    label: "Objective Inner Crown",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 11.0,
                    radiusOfCurvatureMM: -154.031,
                    clearApertureRadiusMM: 32.0,
                    materialBefore: .nBK7,
                    materialAfter: nil,
                    coatingEfficiency: 0.992
                ),
                glassKind: .nBK7
            )
            let objFlint = OpticalElement(
                name: "Keplerian Objective Flint",
                role: .flintCorrectorLens,
                frontSurface: OpticalSurface(
                    label: "Objective Inner Flint",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 11.2,
                    radiusOfCurvatureMM: -154.031,
                    clearApertureRadiusMM: 32.0,
                    materialBefore: nil,
                    materialAfter: .nF2,
                    coatingEfficiency: 0.992
                ),
                backSurface: OpticalSurface(
                    label: "Objective Rear Flint",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 15.2,
                    radiusOfCurvatureMM: -1_745.92,
                    clearApertureRadiusMM: 32.0,
                    materialBefore: .nF2,
                    materialAfter: nil,
                    coatingEfficiency: 0.992
                ),
                glassKind: .nF2
            )
            let fieldStop = OpticalElement(
                name: "Prime-Focus Field Stop",
                role: .apertureStop,
                frontSurface: OpticalSurface(
                    label: "Intermediate Field Stop",
                    surfaceKind: .apertureStop,
                    vertexZMillimeters: 364.888,
                    radiusOfCurvatureMM: .infinity,
                    clearApertureRadiusMM: 22.0,
                    coatingEfficiency: 1.0
                )
            )
            let eyepiece = OpticalElement(
                name: "Symmetric Eyepiece Collimator",
                role: .eyepieceGroup,
                frontSurface: OpticalSurface(
                    label: "Eyepiece Field Lens",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 408.559,
                    radiusOfCurvatureMM: 46.0,
                    clearApertureRadiusMM: 18.0,
                    materialBefore: nil,
                    materialAfter: .nBK7,
                    coatingEfficiency: 0.99
                ),
                backSurface: OpticalSurface(
                    label: "Eyepiece Eye Lens",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 412.559,
                    radiusOfCurvatureMM: -46.0,
                    clearApertureRadiusMM: 18.0,
                    materialBefore: .nBK7,
                    materialAfter: nil,
                    coatingEfficiency: 0.99
                ),
                glassKind: .nBK7
            )
            let observerCornea = OpticalElement(
                name: "Observer Eye Imaging Lens",
                role: .eyepieceGroup,
                frontSurface: OpticalSurface(
                    label: "Exit-Pupil Cornea Surface",
                    surfaceKind: .elliptical,
                    vertexZMillimeters: 461.836,
                    radiusOfCurvatureMM: 24.0,
                    conicConstant: -0.5,
                    clearApertureRadiusMM: 12.0,
                    materialBefore: nil,
                    materialAfter: .nBK7,
                    coatingEfficiency: 0.995
                ),
                backSurface: OpticalSurface(
                    label: "Observer Lens Rear Surface",
                    surfaceKind: .spherical,
                    vertexZMillimeters: 464.836,
                    radiusOfCurvatureMM: -120.0,
                    clearApertureRadiusMM: 12.0,
                    materialBefore: .nBK7,
                    materialAfter: nil,
                    coatingEfficiency: 0.995
                ),
                glassKind: .nBK7
            )
            return OpticalTrain(
                name: kind.displayTitle,
                presetKind: kind,
                elements: [stop, objCrown, objFlint, fieldStop, eyepiece, observerCornea],
                entrancePupilDiameterMM: 60.0,
                focalPlaneZMillimeters: 502.011,
                fieldAngleDeg: 0.0,
                primaryWavelengthNm: FraunhoferSpectralLine.eLine546.wavelengthNm,
                isAutoFocusEnabled: autoFocus
            )
        }
    }

    /// 【业务意图】：为带中心副镜支架的反射式望远镜构造默认四叶片蜘蛛筋衍射遮光扰动映射。
    /// 【边界条件】：折射式望远镜默认无蜘蛛支架遮挡，返回空字典。
    /// 【副作用说明】：纯查找构建。
    public static func defaultPerturbations(
        for train: OpticalTrain
    ) -> [UUID: OpticalSurfacePerturbation] {
        guard train.presetKind == .newtonianParabolicReflector || train.presetKind == .cassegrainReflector else {
            return [:]
        }
        guard let stopSurface = train.elements.first(where: { $0.role == .apertureStop })?.frontSurface else {
            return [:]
        }
        return [
            stopSurface.id: OpticalSurfacePerturbation(
                spiderVaneCount: 4,
                spiderVaneThicknessMM: 1.4
            )
        ]
    }

    /// 【业务意图】：检索特定故障挑战编号对应的基础望远镜预设类型。
    /// 【边界条件】：未知编号默认回退至 `.newtonianParabolicReflector`。
    /// 【副作用说明】：纯查询。
    public static func targetPresetKind(forFaultID faultID: String) -> OpticalPresetKind {
        switch faultID {
        case "OPT-FAULT-01": return .newtonianParabolicReflector
        case "OPT-FAULT-02": return .achromaticDoubletFraunhofer
        case "OPT-FAULT-03": return .singletSphericalRefractor
        case "OPT-FAULT-04": return .cassegrainReflector
        case "OPT-FAULT-05": return .achromaticDoubletFraunhofer
        case "OPT-FAULT-06": return .apochromaticTriplet
        default: return .newtonianParabolicReflector
        }
    }

    /// 【业务意图】：按故障挑战 ID 在对应健康光学系统中精准注入物理缺陷（如错配圆锥常数、翻转火石面、取消光阑或偏心副镜）。
    /// 【边界条件】：未匹配到对应编号时返回原系统。
    /// 【副作用说明】：返回新的 `OpticalTrain` 与扰动映射，不修改原输入。
    public static func injectFault(
        scenarioID: String
    ) -> (scenario: OpticalFaultScenario, train: OpticalTrain, perturbations: [UUID: OpticalSurfacePerturbation])? {
        guard let scenario = allFaultScenarios.first(where: { $0.id == scenarioID }) else {
            return nil
        }
        let baseKind = targetPresetKind(forFaultID: scenario.id)
        var train = buildPreset(baseKind, autoFocus: false)
        var perturbations = defaultPerturbations(for: train)

        switch scenario.id {
        case "OPT-FAULT-01":
            // 球面主镜错误圆锥常数：将牛顿主镜从 K = -1.0 改为球面 K = 0.0
            if let idx = train.elements.firstIndex(where: { $0.role == .primaryMirror }) {
                (train, perturbations) = applyMutation(
                    .setConicConstant(elementIndex: idx, conicConstant: scenario.faultyValue),
                    to: train,
                    perturbations: perturbations
                )
            }

        case "OPT-FAULT-02":
            // 火石透镜前后颠倒装反：交换火石镜前后半径值并取反（相当于物理倒装镜片）
            if let idx = train.elements.firstIndex(where: { $0.role == .flintCorrectorLens }),
               let back = train.elements[idx].backSurface {
                let frontR = train.elements[idx].frontSurface.radiusOfCurvatureMM
                let backR = back.radiusOfCurvatureMM
                // 物理反装：新前曲率 = -原后曲率，新后曲率 = -原前曲率
                (train, perturbations) = applyMutation(
                    .setFrontRadiusOfCurvature(elementIndex: idx, radiusMM: -backR),
                    to: train,
                    perturbations: perturbations
                )
                (train, perturbations) = applyMutation(
                    .setBackRadiusOfCurvature(elementIndex: idx, radiusMM: -frontR),
                    to: train,
                    perturbations: perturbations
                )
            }

        case "OPT-FAULT-03":
            // 缺失孔径光阑引起边缘眩光球差：光阑放宽至 46 mm 裸径且入瞳同步放宽至 92 mm
            (train, perturbations) = applyMutation(
                .setApertureStopRadius(radiusMM: scenario.faultyValue),
                to: train,
                perturbations: perturbations
            )

        case "OPT-FAULT-04":
            // 卡塞格林副镜沿 Y 轴偏心 2.2 mm，注入强烈且在子午剖面清晰可见的轴上彗差
            if let secSurface = train.elements.first(where: { $0.role == .secondaryMirror })?.frontSurface {
                let existing = perturbations[secSurface.id] ?? .none
                let updated = OpticalSurfacePerturbation(
                    decenterXMM: existing.decenterXMM,
                    decenterYMM: scenario.faultyValue,
                    tiltXDeg: existing.tiltXDeg,
                    tiltYDeg: existing.tiltYDeg,
                    axialOffsetMM: existing.axialOffsetMM,
                    spiderVaneCount: existing.spiderVaneCount,
                    spiderVaneThicknessMM: existing.spiderVaneThicknessMM
                )
                perturbations[secSurface.id] = updated
            }

        case "OPT-FAULT-05":
            // 旁路消色差火石校正镜并将前置冠冕降为无镀膜玻璃（0.88 效率）
            if let flintIdx = train.elements.firstIndex(where: { $0.role == .flintCorrectorLens }) {
                (train, perturbations) = applyMutation(
                    .setElementEnabled(elementIndex: flintIdx, isEnabled: false),
                    to: train,
                    perturbations: perturbations
                )
            }
            if let crownIdx = train.elements.firstIndex(where: { $0.role == .objectiveLens }) {
                (train, perturbations) = applyMutation(
                    .setCoatingEfficiency(elementIndex: crownIdx, efficiency: 0.88),
                    to: train,
                    perturbations: perturbations
                )
            }

        case "OPT-FAULT-06":
            // 传感器焦平面错误后移 +18.0 mm 引起严重离焦弥散圆
            (train, perturbations) = applyMutation(
                .setFocalPlaneZ(zMillimeters: train.focalPlaneZMillimeters + scenario.faultyValue),
                to: train,
                perturbations: perturbations
            )

        default:
            break
        }

        return (scenario, train, perturbations)
    }

    /// 【业务意图】：验证学习者提交的光学故障修复参数是否消除故障，并在校验通过后恢复健康系统配置。
    /// 【边界条件】：参数键须匹配场景且修复值接近标称目标值容差范围内；返回纯英文诊断反馈。
    /// 【副作用说明】：纯函数，无全局副作用。
    public static func verifyAndRepairFault(
        scenario: OpticalFaultScenario,
        proposedParameterKey: String,
        proposedValue: Double,
        currentTrain: OpticalTrain,
        currentPerturbations: [UUID: OpticalSurfacePerturbation]
    ) -> (
        isResolved: Bool,
        repairedTrain: OpticalTrain,
        repairedPerturbations: [UUID: OpticalSurfacePerturbation],
        feedbackMessage: String
    ) {
        let normalizedKey = proposedParameterKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalizedKey == scenario.faultParameterKey else {
            return (
                false,
                currentTrain,
                currentPerturbations,
                "Parameter '\(proposedParameterKey)' does not address the optical defect on \(scenario.faultySurfaceLabel)."
            )
        }

        let tolerance: Double
        switch scenario.id {
        case "OPT-FAULT-01": tolerance = 0.08
        case "OPT-FAULT-02": tolerance = 0.25
        case "OPT-FAULT-03": tolerance = 2.0
        case "OPT-FAULT-04": tolerance = 0.15
        case "OPT-FAULT-05": tolerance = 0.25
        case "OPT-FAULT-06": tolerance = 0.8
        default: tolerance = 0.2
        }

        guard abs(proposedValue - scenario.nominalValue) <= tolerance else {
            return (
                false,
                currentTrain,
                currentPerturbations,
                String(
                    format: "Submitted value %.2f is still outside the diffraction-limited tolerance around nominal %.2f.",
                    proposedValue,
                    scenario.nominalValue
                )
            )
        }

        let cleanPreset = buildPreset(targetPresetKind(forFaultID: scenario.id), autoFocus: currentTrain.isAutoFocusEnabled)
        let cleanPerturbations = defaultPerturbations(for: cleanPreset)
        return (
            true,
            cleanPreset,
            cleanPerturbations,
            "Fault resolved: \(scenario.resolutionExplanation)"
        )
    }

    /// 【业务意图】：安全不可变地将单条 `OpticsParameterMutation` 应用于当前望远镜光路及扰动映射。
    /// 【边界条件】：索引越界自动安全忽略；所有半径与孔径数值自动钳制到物理有效非退化区间。
    /// 【副作用说明】：纯函数，返回更新后的值对象副本。
    public static func applyMutation(
        _ mutation: OpticsParameterMutation,
        to train: OpticalTrain,
        perturbations: [UUID: OpticalSurfacePerturbation]
    ) -> (train: OpticalTrain, perturbations: [UUID: OpticalSurfacePerturbation]) {
        var nextTrain = train
        var nextPerturbations = perturbations

        switch mutation {
        case let .setFrontRadiusOfCurvature(idx, radius):
            guard nextTrain.elements.indices.contains(idx), !radius.isNaN else { break }
            let clampedR = radius.isFinite && abs(radius) < 5.0 ? (radius >= 0 ? 5.0 : -5.0) : radius
            nextTrain.elements[idx].frontSurface.radiusOfCurvatureMM = clampedR
            let frontK = nextTrain.elements[idx].frontSurface.conicConstant
            let frontKind = nextTrain.elements[idx].frontSurface.surfaceKind
            if clampedR.isFinite {
                nextTrain.elements[idx].frontSurface.surfaceKind = classifyConicSurfaceKind(
                    conicConstant: frontK,
                    radiusOfCurvatureMM: clampedR,
                    existingKind: frontKind == .flat ? .spherical : frontKind
                )
            } else if frontKind != .apertureStop {
                nextTrain.elements[idx].frontSurface.surfaceKind = .flat
            }

        case let .setBackRadiusOfCurvature(idx, radius):
            guard nextTrain.elements.indices.contains(idx),
                  !radius.isNaN,
                  var back = nextTrain.elements[idx].backSurface
            else { break }
            let clampedR = radius.isFinite && abs(radius) < 5.0 ? (radius >= 0 ? 5.0 : -5.0) : radius
            back.radiusOfCurvatureMM = clampedR
            if clampedR.isFinite {
                back.surfaceKind = classifyConicSurfaceKind(
                    conicConstant: back.conicConstant,
                    radiusOfCurvatureMM: clampedR,
                    existingKind: back.surfaceKind == .flat ? .spherical : back.surfaceKind
                )
            } else if back.surfaceKind != .apertureStop {
                back.surfaceKind = .flat
            }
            nextTrain.elements[idx].backSurface = back

        case let .setConicConstant(idx, conicConstant):
            guard nextTrain.elements.indices.contains(idx), conicConstant.isFinite else { break }
            let clampedK = min(4.0, max(-10.0, conicConstant))
            nextTrain.elements[idx].frontSurface.conicConstant = clampedK
            nextTrain.elements[idx].frontSurface.surfaceKind = classifyConicSurfaceKind(
                conicConstant: clampedK,
                radiusOfCurvatureMM: nextTrain.elements[idx].frontSurface.radiusOfCurvatureMM,
                existingKind: nextTrain.elements[idx].frontSurface.surfaceKind
            )

        case let .setElementGlass(idx, glass):
            guard nextTrain.elements.indices.contains(idx),
                  nextTrain.elements[idx].backSurface != nil
            else { break }
            nextTrain.elements[idx].glassKind = glass
            nextTrain.elements[idx].frontSurface.materialAfter = glass
            nextTrain.elements[idx].backSurface?.materialBefore = glass

        case let .setApertureStopRadius(radius):
            guard radius.isFinite else { break }
            let clampedRadius = max(2.0, min(180.0, radius))
            if let stopIdx = nextTrain.elements.firstIndex(where: { $0.role == .apertureStop }) {
                nextTrain.elements[stopIdx].isEnabled = true
                nextTrain.elements[stopIdx].frontSurface.clearApertureRadiusMM = clampedRadius
            }
            nextTrain.entrancePupilDiameterMM = clampedRadius * 2.0

        case let .setCentralObstructionRadius(radius):
            guard radius.isFinite else { break }
            let clampedObs = max(0.0, min(nextTrain.entrancePupilDiameterMM * 0.4, radius))
            for idx in nextTrain.elements.indices {
                if nextTrain.elements[idx].role == .apertureStop || nextTrain.elements[idx].role == .primaryMirror {
                    let cap = nextTrain.elements[idx].frontSurface.clearApertureRadiusMM * 0.85
                    nextTrain.elements[idx].frontSurface.centralObstructionRadiusMM = min(cap, clampedObs)
                }
            }

        case let .setCoatingEfficiency(idx, efficiency):
            guard nextTrain.elements.indices.contains(idx), efficiency.isFinite else { break }
            let clamped = min(1.0, max(0.5, efficiency))
            nextTrain.elements[idx].frontSurface.coatingEfficiency = clamped
            nextTrain.elements[idx].backSurface?.coatingEfficiency = clamped

        case let .setFocalPlaneZ(zMM):
            guard zMM.isFinite else { break }
            nextTrain.focalPlaneZMillimeters = min(5_000.0, max(-500.0, zMM))
            nextTrain.isAutoFocusEnabled = false

        case let .setFieldAngle(degrees):
            guard degrees.isFinite else { break }
            nextTrain.fieldAngleDeg = min(15.0, max(-15.0, degrees))

        case let .setPrimaryWavelength(nanometers):
            guard nanometers.isFinite else { break }
            nextTrain.primaryWavelengthNm = min(2_200.0, max(320.0, nanometers))

        case let .setElementEnabled(idx, enabled):
            guard nextTrain.elements.indices.contains(idx) else { break }
            nextTrain.elements[idx].isEnabled = enabled

        case let .setSurfacePerturbation(surfaceID, perturbation):
            nextPerturbations[surfaceID] = perturbation
        }

        return (nextTrain, nextPerturbations)
    }

    private static func classifyConicSurfaceKind(
        conicConstant k: Double,
        radiusOfCurvatureMM r: Double,
        existingKind: OpticalSurfaceKind
    ) -> OpticalSurfaceKind {
        if existingKind == .apertureStop || !r.isFinite {
            return existingKind
        }
        if abs(k) < 1e-4 {
            return .spherical
        } else if abs(k + 1.0) < 1e-4 {
            return .parabolic
        } else if k < -1.0 {
            return .hyperbolic
        } else {
            return .elliptical
        }
    }
}
