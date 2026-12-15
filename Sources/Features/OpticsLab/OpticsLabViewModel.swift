import Foundation
import Observation

/// 【职责说明】：驱动光学与望远镜实验台全量交互状态的 `@Observable @MainActor` 视图模型，协调门面服务、可逆命令栈、双合求解器与课程验证闭环。
/// 【设计模式】：表现层 MVVM 视图模型（Observable ViewModel）+ 外观消费者 + 命令调用器封装。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与迪米特法则(LoD)，仅通过 `OpticsBenchFacade` 与 `CommandHistoryStack` 交互。
@Observable
@MainActor
public final class OpticsLabViewModel {
    private let facade: OpticsBenchFacade
    private let commandStack: CommandHistoryStack
    private let clock: any ClockProtocol

    private var activeSeedTask: Task<Void, Never>?
    private var activeMutationTask: Task<Void, Never>?
    private var comparisonLoadTask: Task<Void, Never>?
    private var isLoadingComparisonMatrix: Bool = false

    /// 当前光学长凳实时物理追迹与像差分析完整快照。
    public private(set) var snapshot: OpticsWorkbenchSnapshot?
    /// 供界面展示的可恢复物理参数越界或求逆失败英文提示。
    public private(set) var errorBannerMessage: String?
    /// 最近一次成功刷新光学快照的时间戳（严格源自注入的 `ClockProtocol`）。
    public private(set) var lastUpdatedAt: Date

    /// 紧凑设备（iPhone 或窄分屏）检视抽屉的当前展开档位。
    public var inspectorDetent: WorkbenchInspectorDetent = .half
    /// 当前激活的光学检视栏标签页。
    public var selectedInspectorTab: OpticsInspectorTab = .benchControls
    /// 光学长凳画布叠加辅助图层与光谱过滤配置。
    public var overlayOptions: OpticsCanvasOverlayOptions = .standard
    /// 当前在处方编辑器中选中的光学元件索引（默认优先聚焦主物镜或主反射镜）。
    public var selectedElementIndex: Int = 1

    /// 双星极限角分辨滑块当前值（单位：角秒 arcsec）。
    public var doubleStarSeparationArcsec: Double = 1.65
    /// 当前配接的目视目镜焦距（单位：mm）。
    public var eyepieceFocalLengthMM: Double = 25.0

    /// 光学长凳水平与径向辅助缩放倍率（`0.5 ~ 5.0`）。
    public var canvasZoomFactor: Double = 1.0
    /// 光学长凳水平平移偏移（单位：mm）。
    public var canvasPanOffsetZMM: Double = 0.0

    /// 控制“光学 Break-It 故障验尸抽屉”弹窗显示状态。
    public var isFaultAutopsyPresented: Bool = false
    /// 控制“定制夫琅禾费双合消色差求解器”弹窗显示状态。
    public var isDoubletSolverPresented: Bool = false
    /// 控制“六大望远镜性能横向对比矩阵”弹窗显示状态。
    public var isComparisonMatrixPresented: Bool = false

    /// 从费曼课程跃迁进入时记录的课程 ID（例如 `"OPT-04"`）。
    public private(set) var activeLessonID: String?
    /// 关联课程下发的仿真目标种子（用于实时判定 `SimulationVerificationKind`）。
    public private(set) var activeLessonSeed: LessonSimulationSeed?
    /// 第 2 阶段光学仿真目标谓词的实时定量评估结论。
    public private(set) var simulationVerification: OpticsSimulationVerificationResult?
    /// 最近一次提交光学故障修复挑战的物理反馈回执。
    public private(set) var faultResolutionResult: OpticsFaultResolutionResult?

    /// 缓存的六大光学玻璃全可见光波段 Sellmeier 色散曲线报告。
    public private(set) var dispersionProfiles: [GlassDispersionProfile] = []
    /// 缓存的当前系统可见光（`405 ~ 690 nm`）单色焦移曲线采样点（由门面纯计算产出，避免视图 `body` 内追迹）。
    public private(set) var chromaticFocalShiftPoints: [OpticsSpectralFocusPoint] = []
    /// 缓存的当前系统多波段横向光扇曲线序列（以主波长主光线为原点定心）。
    public private(set) var transverseRayFanSeries: [OpticsRayFanSeries] = []
    /// 缓存的双星二维夫琅禾费衍射 PSF 光场采样网格（于快照切换时预计算，避免画布闭包阻塞重算）。
    public private(set) var cachedBinaryAiryField: OpticsAiryFieldResult?
    /// 缓存的斯涅耳/菲涅耳双介质界面偏振反射与折射分布曲线。
    public private(set) var cachedGlassFresnelCurve: OpticsFresnelCurveResult?
    /// 缓存的理想无遮拦圆孔一维艾里对比光强轮廓（于快照切换时预计算）。
    public private(set) var cachedIdealUnobstructedAiryCurve: [OpticsSpectralFocusPoint] = []
    /// 缓存的升序点列弥散半径数组（单位：微米 µm）。
    public private(set) var cachedSortedSpotRadii: [Double] = []
    /// 缓存的包围能量横轴安全绘制半径上限（单位：微米 µm）。
    public private(set) var cachedMaxSpotPlotRadiusUm: Double = 25.0
    /// 缓存的望远镜调制传递函数 MTF 与径向包围能量分布 EEF 结果（于快照切换时预计算）。
    public private(set) var cachedDiffractionMTFAndEEF: OpticsDiffractionMTFAndEEFResult?
    /// 缓存的望远镜有效集光面积口径横向对比结果（于快照切换时预计算）。
    public private(set) var cachedApertureBucketComparison: OpticsApertureBucketComparison?
    /// 缓存的主镜或主物镜相对于标准球面的圆锥矢高偏离曲线簇（于快照切换时预计算）。
    public private(set) var cachedConicSagittaProfiles: (maxMagnitudeMicrons: Double, rimDeltaMicrons: Double, series: [OpticsSagittaCurveSeries])?
    /// 缓存的与望远镜光学实验台直接关联的模块六费曼微课目录（由领域门面解耦提供）。
    public let linkedOpticsLessons: [FeynmanLesson]
    /// 缓存的六大经典望远镜预设横向实测对比矩阵。
    public private(set) var comparisonMatrix: [OpticalPresetComparisonEntry] = []
    /// 当前选中的冠冕/火石玻璃配对二级光谱分析结果。
    public private(set) var crownFlintComparison: CrownFlintPairAnalysis?
    /// 色散对比面板当前选定的冠冕玻璃。
    public var selectedCrownComparisonGlass: OpticalGlassKind = .nBK7
    /// 色散对比面板当前选定的火石玻璃。
    public var selectedFlintComparisonGlass: OpticalGlassKind = .nF2

    /// 定制夫琅禾费消色差双合及 APO 三片求解器工作区表单状态。
    public var doubletFormState: OpticsCustomDoubletFormState = OpticsCustomDoubletFormState()

    /// 【业务意图】：注入光学领域门面、撤销重做命令栈与可控时钟构造主线程视图模型。
    /// 【边界条件】：默认采用 `SystemClock()`；所有异步操作推迟到 `loadInitialState()` 中安全启动。
    /// 【副作用说明】：初始化内部状态与初始双合求解器预览。
    public init(
        facade: OpticsBenchFacade,
        commandStack: CommandHistoryStack,
        clock: any ClockProtocol = SystemClock()
    ) {
        self.facade = facade
        self.commandStack = commandStack
        self.clock = clock
        self.lastUpdatedAt = clock.now
        self.linkedOpticsLessons = facade.linkedOpticsLessons()
        self.cachedGlassFresnelCurve = facade.evaluateGlassFresnelCurve(
            n1: 1.0,
            n2: OpticalGlassKind.nBK7.referenceIndexNd,
            activeIncidenceDeg: 30.0,
            isReflective: false,
            coatingEfficiency: 0.99
        )
        refreshSolverAndComparisonCaches()
    }

    // MARK: - 生命周期加载与课程种子注入

    /// 【业务意图】：异步恢复已持久化的光学系统（若无则加载默认夫琅禾费双合望远镜），并预加载玻璃色散库与对比矩阵。
    /// 【边界条件】：读取失败时记录英文错误提示并安全降级尝试加载默认快照；若任务已被取消或期间已注入课程种子则直接退出，绝不覆盖新状态或吞没真实错误。
    /// 【副作用说明】：更新 `snapshot`、`dispersionProfiles` 与 `comparisonMatrix`。
    public func loadInitialState() async {
        do {
            let loadedSnapshot = try await facade.restorePersistedOrDefaultTrain()
            guard !Task.isCancelled, activeLessonSeed == nil else { return }
            applyLoadedSnapshot(loadedSnapshot)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled, activeLessonSeed == nil else { return }
            errorBannerMessage = error.localizedDescription
            do {
                let fallback = try await facade.currentSnapshot()
                guard !Task.isCancelled, activeLessonSeed == nil else { return }
                applyLoadedSnapshot(fallback)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, activeLessonSeed == nil else { return }
                errorBannerMessage = error.localizedDescription
            }
        }

        guard !Task.isCancelled else { return }
        refreshSolverAndComparisonCaches()
        await loadComparisonMatrixIfNeeded()
    }

    /// 【业务意图】：接收费曼课程下发的 `LessonSimulationSeed`，在光学实验台装载对应望远镜构型与初始实验参数并即时刷新快照。
    /// 【边界条件】：兼容模块六课程种子中的蛇形与驼峰参数键，确保自动匹配焦面、孔径、圆锥常数与双星/目镜参数；随后同步执行后台门面持久化调用。
    /// 【副作用说明】：覆写当前光学预设状态、清空旧故障反馈并刷新目标验收进度条。
    public func applyLessonSeed(_ seed: LessonSimulationSeed, lessonID: String) {
        activeLessonID = lessonID
        activeLessonSeed = seed
        faultResolutionResult = nil
        errorBannerMessage = nil
        canvasZoomFactor = 1.0
        canvasPanOffsetZMM = 0.0

        var mergedParameters = seed.initialParameters
        for (key, value) in Self.normalizeSeedParameters(seed.initialParameters) {
            mergedParameters[key] = value
        }
        activeMutationTask?.cancel()
        activeMutationTask = nil
        activeSeedTask?.cancel()
        activeSeedTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let snap = try await self.facade.applySeededLessonConfiguration(
                    presetIdentifier: seed.presetIdentifier,
                    initialParameters: mergedParameters
                )

                guard !Task.isCancelled else { return }
                self.applyLoadedSnapshot(snap)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                self.errorBannerMessage = error.localizedDescription
            }
        }
    }

    /// 【业务意图】：等待当前由 `applyLessonSeed` 或滑块触发的挂起异步任务执行完毕（供自动化测试确定性同步使用）。
    /// 【边界条件】：无挂起任务时立即返回。
    /// 【副作用说明】：无额外副作用。
    public func awaitPendingOperations() async {
        await activeSeedTask?.value
        await activeMutationTask?.value
    }

    // MARK: - 撤销与重做命令栈代理属性与操作

    /// 当前是否允许撤销上一步光学参数调节。
    public var canUndo: Bool { commandStack.canUndo }

    /// 当前是否允许重做最近撤销的光学调节。
    public var canRedo: Bool { commandStack.canRedo }

    /// 下一步将撤销的操作英文摘要（供长按提示或无障碍播报使用）。
    public var nextUndoDescription: String? { commandStack.nextUndoDescription }

    /// 下一步将重做的操作英文摘要。
    public var nextRedoDescription: String? { commandStack.nextRedoDescription }

    /// 【业务意图】：通过注入的 `CommandHistoryStack` 撤销最近一条光学参数修改并同步刷新快照。
    /// 【边界条件】：历史为空时捕获 `ApsisError.commandHistoryEmpty` 并展示友好提示；任务取消时静默安全退出，避免取消异常污染错误横幅。
    /// 【副作用说明】：触发光路状态恢复、持久化和界面重绘。
    public func undo() async {
        do {
            try await commandStack.undo()
            faultResolutionResult = nil
            let updated = try await facade.currentSnapshot()
            applyLoadedSnapshot(updated)
            errorBannerMessage = nil
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            errorBannerMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：通过 `CommandHistoryStack` 重做最近一条被撤销的光学调节并同步刷新快照。
    /// 【边界条件】：重做栈为空时记录可恢复错误消息；任务取消时安全退出而不覆写快照。
    /// 【副作用说明】：重新应用目标状态并刷新工作台遥测。
    public func redo() async {
        do {
            try await commandStack.redo()
            faultResolutionResult = nil
            let updated = try await facade.currentSnapshot()
            applyLoadedSnapshot(updated)
            errorBannerMessage = nil
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            errorBannerMessage = error.localizedDescription
        }
    }

    // MARK: - 六大经典望远镜预设切换与参数调控

    /// 当前激活光学系统的元件列表。
    public var activeElements: [OpticalElement] {
        snapshot?.train.elements ?? []
    }

    /// 当前处方编辑器聚焦的目标光学元件。
    public var selectedElement: OpticalElement? {
        let elements = activeElements
        guard !elements.isEmpty else { return nil }
        if elements.indices.contains(selectedElementIndex) {
            return elements[selectedElementIndex]
        }
        return preferredPrimaryElementIndex(in: elements).map { elements[$0] } ?? elements.first
    }

    /// 供主控快捷滑块调节的主要非球面/折射元件索引（优先主反射镜或物镜前片）。
    public var primaryOpticalElementIndex: Int {
        let elements = activeElements
        if elements.indices.contains(selectedElementIndex),
           elements[selectedElementIndex].role != .apertureStop {
            return selectedElementIndex
        }
        return preferredPrimaryElementIndex(in: elements) ?? 0
    }

    /// 【业务意图】：切换六大内置光学望远镜预设之一，并将其包装为可撤销命令录入历史栈。
    /// 【边界条件】：切换预设时自动复位视角平移/缩放并智能聚焦新系统的核心主镜或物镜元件。
    /// 【副作用说明】：更新门面光学系统、记录撤销命令并刷新性能对比或验证结论。
    public func selectPreset(_ kind: OpticalPresetKind, autoFocus: Bool = false) async {
        await performCommittedTransition(
            description: "Switch preset to \(kind.displayTitle)",
            clearsFaultResult: true,
            resetsViewport: true
        ) {
            try await facade.switchPreset(kind, autoFocus: autoFocus)
        }
    }

    /// 【业务意图】：选中处方编辑器中的指定序号光学元件。
    /// 【边界条件】：索引超出当前镜组范围时自动钳位至有效边界。
    /// 【副作用说明】：更新 `selectedElementIndex`。
    public func selectElement(at index: Int) {
        let count = activeElements.count
        guard count > 0 else {
            selectedElementIndex = 0
            return
        }
        selectedElementIndex = min(count - 1, max(0, index))
    }

    /// 【业务意图】：修改目标光学元件主表面的二次曲面圆锥常数 $K$（支持球面 $0$、抛物面 $-1$ 与双曲面 $-1.5$ 连续调节）。
    /// 【边界条件】：未指定元件索引时默认修改当前焦点元件（避开纯光阑）。
    /// 【副作用说明】：执行可合并撤销命令并刷新全波段追迹结果。
    public func setConicConstant(
        _ conicConstant: Double,
        forElementAt elementIndex: Int? = nil,
        coalesce: Bool = true
    ) async {
        let targetIdx = elementIndex ?? primaryOpticalElementIndex
        await performUndoableMutation(
            .setConicConstant(elementIndex: targetIdx, conicConstant: conicConstant),
            coalesceKey: coalesce ? "optics.conic.\(targetIdx)" : nil
        )
    }

    /// 【业务意图】：调节指定光学元件前光学面的曲率半径 $R_{\mathrm{front}}$（mm）。
    /// 【边界条件】：安全避开接近 0 的病态奇异半径。
    /// 【副作用说明】：执行可撤销光学参数命令并重算 ABCD 与点列图。
    public func setFrontRadiusOfCurvature(
        _ radiusMM: Double,
        forElementAt elementIndex: Int? = nil,
        coalesce: Bool = true
    ) async {
        let targetIdx = elementIndex ?? primaryOpticalElementIndex
        await performUndoableMutation(
            .setFrontRadiusOfCurvature(elementIndex: targetIdx, radiusMM: radiusMM),
            coalesceKey: coalesce ? "optics.radiusFront.\(targetIdx)" : nil
        )
    }

    /// 【业务意图】：调节指定光学元件后光学面的曲率半径 $R_{\mathrm{back}}$（mm）。
    /// 【边界条件】：若该元件为单面反射镜或光阑则门面自动安全忽略。
    /// 【副作用说明】：执行可撤销光学参数命令并重算像差。
    public func setBackRadiusOfCurvature(
        _ radiusMM: Double,
        forElementAt elementIndex: Int? = nil,
        coalesce: Bool = true
    ) async {
        let targetIdx = elementIndex ?? primaryOpticalElementIndex
        await performUndoableMutation(
            .setBackRadiusOfCurvature(elementIndex: targetIdx, radiusMM: radiusMM),
            coalesceKey: coalesce ? "optics.radiusBack.\(targetIdx)" : nil
        )
    }

    /// 【业务意图】：一键反转指定光学元件前表面或后表面的曲率正负号（用于测试凸凹弯月反转对球差的影响）。
    /// 【边界条件】：无穷大平面曲率反转保持无穷大不变。
    /// 【副作用说明】：记录非合并可撤销命令。
    public func flipSurfaceRadiusSign(isFront: Bool, forElementAt elementIndex: Int? = nil) async {
        let targetIdx = elementIndex ?? primaryOpticalElementIndex
        guard activeElements.indices.contains(targetIdx) else { return }
        let element = activeElements[targetIdx]
        if isFront {
            let current = element.frontSurface.radiusOfCurvatureMM
            guard current.isFinite else { return }
            await setFrontRadiusOfCurvature(-current, forElementAt: targetIdx, coalesce: false)
        } else if let back = element.backSurface, back.radiusOfCurvatureMM.isFinite {
            await setBackRadiusOfCurvature(-back.radiusOfCurvatureMM, forElementAt: targetIdx, coalesce: false)
        }
    }

    /// 【业务意图】：为折射透镜元件切换六大真实光学玻璃牌号之一（N-BK7、N-F2、CaF2、Fused Silica、N-SF11、Crown K9）。
    /// 【边界条件】：单面反射镜或光阑无实体折射介质，不会修改其结构。
    /// 【副作用说明】：执行可撤销命令并重新评估 Sellmeier 色散焦点偏移。
    public func setElementGlass(
        _ glass: OpticalGlassKind,
        forElementAt elementIndex: Int? = nil
    ) async {
        let targetIdx = elementIndex ?? primaryOpticalElementIndex
        await performUndoableMutation(
            .setElementGlass(elementIndex: targetIdx, glassKind: glass),
            coalesceKey: nil
        )
    }

    /// 【业务意图】：调节光学系统入瞳通光直径 $D$（mm），同步更新孔径光阑半孔径。
    /// 【边界条件】：直径钳制在 `[8.0, 260.0] mm` 安全实验区间。
    /// 【副作用说明】：执行可合并命令并重新计算艾里斑直径、道斯分辨极限及焦比。
    public func setApertureDiameterMM(_ diameterMM: Double, coalesce: Bool = true) async {
        let clampedDiameter = min(260.0, max(8.0, diameterMM))
        await performUndoableMutation(
            .setApertureStopRadius(radiusMM: clampedDiameter * 0.5),
            coalesceKey: coalesce ? "optics.apertureDiameter" : nil
        )
    }

    /// 【业务意图】：调节牛顿/卡塞格林反射望远镜中心副镜遮拦半径（mm）。
    /// 【边界条件】：自动受门面限制不超过入瞳直径的 40%。
    /// 【副作用说明】：重新计算环形衍射艾里斑能量分布与有效集光面积。
    public func setCentralObstructionRadiusMM(_ radiusMM: Double, coalesce: Bool = true) async {
        await performUndoableMutation(
            .setCentralObstructionRadius(radiusMM: max(0.0, radiusMM)),
            coalesceKey: coalesce ? "optics.obstructionRadius" : nil
        )
    }

    /// 【业务意图】：调节指定光学元件表面的增透/高反镀膜效率（50% ~ 100%）。
    /// 【边界条件】：效率自动钳制在 `[0.50, 1.0]`。
    /// 【副作用说明】：刷新光路总能量透射率与菲涅耳损耗指标。
    public func setCoatingEfficiency(
        _ efficiency: Double,
        forElementAt elementIndex: Int? = nil,
        coalesce: Bool = true
    ) async {
        let targetIdx = elementIndex ?? primaryOpticalElementIndex
        await performUndoableMutation(
            .setCoatingEfficiency(elementIndex: targetIdx, efficiency: efficiency),
            coalesceKey: coalesce ? "optics.coating.\(targetIdx)" : nil
        )
    }

    /// 【业务意图】：启用或旁路指定索引光学元件（用于单步演示拆掉火石镜后的色散炸裂对比）。
    /// 【边界条件】：至少保留一个激活光学面；索引越界安全忽略。
    /// 【副作用说明】：记录可撤销命令并重算像差。
    public func setElementEnabled(_ isEnabled: Bool, forElementAt elementIndex: Int) async {
        await performUndoableMutation(
            .setElementEnabled(elementIndex: elementIndex, isEnabled: isEnabled),
            coalesceKey: nil
        )
    }

    /// 【业务意图】：调节斜入射星光离轴视场半角（度），直观激发彗差与像散。
    /// 【边界条件】：视场角钳制至 `[-8.0, 8.0]` 度区间。
    /// 【副作用说明】：执行可合并命令并重新生成偏心光扇及点列图。
    public func setFieldAngleDegrees(_ degrees: Double, coalesce: Bool = true) async {
        let clamped = min(8.0, max(-8.0, degrees))
        await performUndoableMutation(
            .setFieldAngle(degrees: clamped),
            coalesceKey: coalesce ? "optics.fieldAngle" : nil
        )
    }

    /// 【业务意图】：切换当前系统的参考设计主波长（如 F 线 486.1 nm、e 线 546.1 nm、d 线 587.6 nm、C 线 656.3 nm）。
    /// 【边界条件】：波长限制在物理安全区间 `[380, 1050] nm`。
    /// 【副作用说明】：执行可撤销命令并刷新波前 OPD 与艾里半径。
    public func setPrimaryWavelengthNm(_ nanometers: Double) async {
        let clamped = min(1_050.0, max(380.0, nanometers))
        await performUndoableMutation(
            .setPrimaryWavelength(nanometers: clamped),
            coalesceKey: nil
        )
    }

    /// 【业务意图】：手动滑动或拖拽探测器焦平面沿光轴的 $Z$ 坐标位置（mm）。
    /// 【边界条件】：支持连续拖拽合并压缩为单个撤销节点，且立即关闭自动对焦锁。
    /// 【副作用说明】：更新焦点截距并重绘聚焦光锥与弥散斑。
    public func setFocalPlaneZ(_ zMillimeters: Double, coalesce: Bool = true) async {
        await performUndoableMutation(
            .setFocalPlaneZ(zMillimeters: zMillimeters),
            coalesceKey: coalesce ? "optics.focalPlaneZ" : nil
        )
    }

    /// 【业务意图】：执行 ABCD + 黄金分割高精度自动对焦吸附，并将对焦变更记录入 `CommandHistoryStack` 以便随时撤销。
    /// 【边界条件】：无焦或无有效表面系统抛出明确错误并提示用户。
    /// 【副作用说明】：对齐最佳焦平面 Z 位置并触发完成事件与快照刷新。
    public func autoFocusSnap() async {
        await performCommittedTransition(
            description: "Auto-Focus Snap to diffraction minimum"
        ) {
            try await facade.autoFocusCurrentTrain()
        }
    }

    /// 【业务意图】：对指定光学表面施加装调偏心、倾角或蜘蛛筋遮拦叶片数量调整。
    /// 【边界条件】：表面 ID 须属于当前光学系统。
    /// 【副作用说明】：执行可撤销扰动命令并重算非对称像差。
    public func setSurfacePerturbation(
        _ perturbation: OpticalSurfacePerturbation,
        forSurfaceID surfaceID: UUID,
        coalesce: Bool = true
    ) async {
        await performUndoableMutation(
            .setSurfacePerturbation(surfaceID: surfaceID, perturbation: perturbation),
            coalesceKey: coalesce ? "optics.perturbation.\(surfaceID.uuidString)" : nil
        )
    }

    /// 【业务意图】：一键清除单个表面的几何装调偏心/倾角误差（保留其所属反射镜默认蜘蛛架叶片数）。
    /// 【边界条件】：若为折射镜，复位至 `.none`。
    /// 【副作用说明】：记录可撤销恢复命令。
    public func resetSurfacePerturbation(forSurfaceID surfaceID: UUID) async {
        let existing = snapshot?.perturbations[surfaceID] ?? .none
        let clean = OpticalSurfacePerturbation(
            decenterXMM: 0.0,
            decenterYMM: 0.0,
            tiltXDeg: 0.0,
            tiltYDeg: 0.0,
            axialOffsetMM: 0.0,
            spiderVaneCount: existing.spiderVaneCount,
            spiderVaneThicknessMM: existing.spiderVaneThicknessMM
        )
        await setSurfacePerturbation(clean, forSurfaceID: surfaceID, coalesce: false)
    }

    /// 【业务意图】：调节道斯/瑞利双星分辨仿真滑块的角距参数（arcsec）。
    /// 【边界条件】：范围钳制在 `[0.10, 6.50]` 角秒。
    /// 【副作用说明】：更新双星交叉强度分布并刷新 `snapshot`。
    public func setDoubleStarSeparationArcsec(_ arcsec: Double) async {
        let clamped = min(6.50, max(0.10, arcsec))
        doubleStarSeparationArcsec = clamped
        do {
            let updated = try await facade.updateDoubleStarSeparation(clamped)
            guard !Task.isCancelled else { return }
            applyLoadedSnapshot(updated)
            errorBannerMessage = nil
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            errorBannerMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：调节开普勒或通用目镜焦距滑块（mm），实时演算视觉放大倍数与出瞳直径。
    /// 【边界条件】：范围钳制在 `[2.5, 45.0] mm`。
    /// 【副作用说明】：更新观测性能分析结果。
    public func setEyepieceFocalLengthMM(_ focalLengthMM: Double) async {
        let clamped = min(45.0, max(2.5, focalLengthMM))
        eyepieceFocalLengthMM = clamped
        do {
            let updated = try await facade.updateEyepieceFocalLength(clamped)
            guard !Task.isCancelled else { return }
            applyLoadedSnapshot(updated)
            errorBannerMessage = nil
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            errorBannerMessage = error.localizedDescription
        }
    }

    // MARK: - SwiftUI 同步触发调度助手（避免滑块拖拽并发竞态）

    /// 【业务意图】：在独立并发槽位调度六大望远镜预设对比矩阵只读加载，避免与滑块防抖取消互相干扰。
    /// 【边界条件】：强制刷新或首次加载均先取消上一次旧的对比查询任务。
    /// 【副作用说明】：更新 `comparisonMatrix`。
    public func scheduleComparisonMatrixLoad(forceRefresh: Bool = false) {
        comparisonLoadTask?.cancel()
        comparisonLoadTask = Task { @MainActor [weak self] in
            await self?.loadComparisonMatrixIfNeeded(forceRefresh: forceRefresh)
        }
    }

    /// 【业务意图】：为 SwiftUI `Slider` 或手势回调提供防竞态的异步变更调度包装。
    /// 【边界条件】：每次新触发会安全取代前一未完成调度占位，保证最终状态收敛于用户最新手势位置。
    /// 【副作用说明】：在主线程生命周期内调度轻量异步任务。
    public func scheduleParameterTask(_ operation: @escaping @MainActor @Sendable () async -> Void) {
        activeMutationTask?.cancel()
        activeMutationTask = Task { @MainActor in
            await operation()
        }
    }

    // MARK: - Break-It 光学故障注入与验尸排障闭环

    /// 【业务意图】：获取全套六大光学故障排查挑战种子（`OPT-FAULT-01..06`）。
    /// 【边界条件】：无。
    /// 【副作用说明】：只读返回。
    public func availableFaultScenarios() -> [OpticalFaultScenario] {
        facade.availableFaultScenarios()
    }

    /// 【业务意图】：将指定光学故障注入当前光学长凳并录入手册可撤销命令流，立即呈现象差崩溃症状。
    /// 【边界条件】：若故障 ID 非法，在错误横幅展示清晰提示。
    /// 【副作用说明】：替换当前系统为带故障系统、清空上一条排障回执并更新 `snapshot`。
    public func injectFault(id faultID: String) async {
        await performCommittedTransition(
            description: "Inject optical fault \(faultID)",
            clearsFaultResult: true,
            resetsViewport: true
        ) {
            try await facade.injectFaultScenario(id: faultID)
        }
    }

    /// 【业务意图】：提交学习者对当前激活故障的参数修复值并验证是否成功恢复衍射极限。
    /// 【边界条件】：若当前无激活故障则返回门面标准提示；修复成功时通过快照记录结果并刷新工作台。
    /// 【副作用说明】：更新 `faultResolutionResult` 与 `snapshot`。
    public func submitFaultRepair(parameterKey: String, proposedValue: Double) async {
        do {
            let beforeState = await facade.currentCommandState()
            guard !Task.isCancelled else { return }
            let resolution = try await facade.resolveActiveFault(
                proposedParameterKey: parameterKey,
                proposedValue: proposedValue
            )
            guard !Task.isCancelled else { return }
            faultResolutionResult = resolution
            if resolution.isResolved {
                let afterState = await facade.currentCommandState()
                guard !Task.isCancelled else { return }
                recordSnapshotCommand(
                    description: "Resolve optical fault \(resolution.scenarioID)",
                    beforeState: beforeState,
                    afterState: afterState
                )
            }
            applyLoadedSnapshot(resolution.updatedSnapshot)
            errorBannerMessage = nil
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            errorBannerMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：直接执行光学故障验尸抽屉中的某项诊断修复选项。
    /// 【边界条件】：委托 `submitFaultRepair` 进行严格物理校验。
    /// 【副作用说明】：更新诊断回执和工作台快照。
    public func applyFaultChoice(_ choice: OpticsFaultDiagnosticChoice) async {
        await submitFaultRepair(
            parameterKey: choice.proposedParameterKey,
            proposedValue: choice.proposedValue
        )
    }

    /// 【业务意图】：一键清除当前故障状态并恢复对应健康望远镜预设。
    /// 【边界条件】：无激活故障时等效重置当前预设至健康出厂基准。
    /// 【副作用说明】：清空故障回执、记录可撤销命令并刷新快照。
    public func clearActiveFault() async {
        await performCommittedTransition(
            description: "Restore healthy optical preset",
            clearsFaultResult: true
        ) {
            try await facade.clearActiveFault()
        }
    }

    // MARK: - 定制夫琅禾费消色差求解器与色散库对比

    /// 【业务意图】：依据 `doubletFormState` 当前选定的玻璃与焦距规格，实时计算薄透镜消色差双合及三片式复消色差处方。
    /// 【边界条件】：若选中玻璃组合阿贝数过于接近或三玻璃共线，会在 `solverStatusMessage` 呈现纯英文物理提示而不崩溃。
    /// 【副作用说明】：更新 `doubletFormState` 与全玻璃色散缓存。
    public func recomputeDoubletSolver() {
        do {
            let rx = try facade.solveAchromaticDoublet(doubletFormState.asRequest)
            doubletFormState.solvedDoublet = rx
            doubletFormState.solverStatusMessage = nil
        } catch {
            doubletFormState.solvedDoublet = nil
            doubletFormState.solverStatusMessage = error.localizedDescription
        }

        do {
            let apo = try facade.solveApochromaticTriplet(
                firstGlass: doubletFormState.apochromatFirstGlass,
                secondGlass: .caF2,
                thirdGlass: doubletFormState.flintGlass,
                targetFocalLengthMM: doubletFormState.targetFocalLengthMM
            )
            doubletFormState.solvedTriplet = apo
        } catch {
            doubletFormState.solvedTriplet = nil
            if doubletFormState.solverStatusMessage == nil {
                doubletFormState.solverStatusMessage = "APO triplet note: \(error.localizedDescription)"
            }
        }
    }

    /// 【业务意图】：自动为当前双合求解器中的冠冕玻璃匹配二级光谱最低、曲率最温和的最优火石玻璃。
    /// 【边界条件】：排除阿贝差不足 8 的无效配对，若异常则写入 `solverStatusMessage`。
    /// 【副作用说明】：更新 `doubletFormState.flintGlass` 并重新解算处方。
    public func selectOptimalFlintMatchForSolver() {
        do {
            let best = try facade.optimalFlintMatch(forCrown: doubletFormState.crownGlass)
            doubletFormState.flintGlass = best.flintGlass
            recomputeDoubletSolver()
        } catch {
            doubletFormState.solverStatusMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：将求解器生成的定制消色差双合透镜直接装配到光学长凳并执行自动对焦与光线追迹，支持一键撤销。
    /// 【边界条件】：若当前尚未产出有效处方，先触发重算；求解失败则提示错误信息。
    /// 【副作用说明】：替换当前工作台镜组为定制双合系统并关闭求解弹窗。
    public func applySolvedDoubletToBench() async {
        if doubletFormState.solvedDoublet == nil {
            recomputeDoubletSolver()
        }
        guard let prescription = doubletFormState.solvedDoublet else {
            errorBannerMessage = doubletFormState.solverStatusMessage ?? "Select a crown and flint pair with distinct Abbe numbers first."
            return
        }

        await performCommittedTransition(
            description: "Mount custom \(prescription.request.crownGlass.displayName) + \(prescription.request.flintGlass.displayName) doublet",
            clearsFaultResult: true,
            resetsViewport: true
        ) {
            let updated = try await facade.applyDoubletPrescription(prescription)
            isDoubletSolverPresented = false
            return updated
        }
    }

    /// 【业务意图】：更新“冠冕 vs 火石”二级光谱对比面板选定玻璃并计算定量配对指标。
    /// 【边界条件】：若玻璃波长超出通带捕获错误并呈现至错误条。
    /// 【副作用说明】：更新 `crownFlintComparison`。
    public func updateCrownFlintComparison(crown: OpticalGlassKind, flint: OpticalGlassKind) {
        selectedCrownComparisonGlass = crown
        selectedFlintComparisonGlass = flint
        do {
            crownFlintComparison = try facade.compareCrownFlintPair(crown: crown, flint: flint)
        } catch {
            errorBannerMessage = error.localizedDescription
        }
    }

    /// 【业务意图】：加载六大经典望远镜预设的实时追迹横向对比矩阵（按需懒加载缓存）。
    /// 【边界条件】：通过 `Task.detached` 禁止捕获非 Sendable UI 状态，直接在后台并发队列调用门面 `nonisolated` 纯计算接口；遇任务取消静默退出。
    /// 【副作用说明】：填充 `comparisonMatrix`。
    public func loadComparisonMatrixIfNeeded(forceRefresh: Bool = false) async {
        if !forceRefresh && !comparisonMatrix.isEmpty {
            return
        }
        guard !isLoadingComparisonMatrix else { return }
        isLoadingComparisonMatrix = true
        defer { isLoadingComparisonMatrix = false }
        let opticsFacade = self.facade
        let computeTask = Task.detached(priority: .userInitiated) {
            try Task.checkCancellation()
            return try opticsFacade.evaluatePresetComparisonMatrix()
        }
        do {
            let entries = try await withTaskCancellationHandler {
                try await computeTask.value
            } onCancel: {
                computeTask.cancel()
            }
            guard !Task.isCancelled else { return }
            comparisonMatrix = entries
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            errorBannerMessage = error.localizedDescription
        }
    }

    // MARK: - 门面背书的光学分析曲线计算代理（彻底解耦视图层底层物理公式）

    /// 【业务意图】：通过光学领域门面评估双介质界面的菲涅尔折射/全内反射指标与 `0°..90°` 全角度偏振反射曲线。
    /// 【边界条件】：覆盖 `[0°, 90°]` 全入射角；纯无状态查询，不改动主光学工作台状态。
    /// 【副作用说明】：无。
    public func glassFresnelCurve(
        n1: Double,
        n2: Double,
        activeIncidenceDeg: Double,
        isReflective: Bool = false,
        coatingEfficiency: Double = 0.99
    ) -> OpticsFresnelCurveResult {
        facade.evaluateGlassFresnelCurve(
            n1: n1,
            n2: n2,
            activeIncidenceDeg: activeIncidenceDeg,
            isReflective: isReflective,
            coatingEfficiency: coatingEfficiency
        )
    }

    /// 【业务意图】：在视图交互参数变动时声明式预刷新缓存的斯涅耳与菲涅耳偏振分布曲线。
    /// 【边界条件】：自动根据 `reverseAirExit` 切换 `air -> glass` 与 `glass -> air` 界面折射率方向。
    /// 【副作用说明】：更新 `cachedGlassFresnelCurve`。
    public func refreshGlassFresnelCurve(
        glass: OpticalGlassKind,
        incidenceDeg: Double,
        reverseAirExit: Bool
    ) {
        let nGlass = glass.referenceIndexNd
        let n1 = reverseAirExit ? nGlass : 1.0
        let n2 = reverseAirExit ? 1.0 : nGlass
        cachedGlassFresnelCurve = glassFresnelCurve(
            n1: n1,
            n2: n2,
            activeIncidenceDeg: incidenceDeg,
            isReflective: false,
            coatingEfficiency: 0.99
        )
    }

    /// 【业务意图】：通过光学领域门面批量采样双星二维夫琅禾费衍射 PSF 光场及无遮拦参考一维艾里剖面。
    /// 【边界条件】：`columns`/`rows` 受门面安全下限约束；画布宽高比自动适配。
    /// 【副作用说明】：纯无状态门面计算。
    public func airyFieldResult(
        for snapshot: OpticsWorkbenchSnapshot,
        aspectRatioHeightOverWidth: Double = 0.62,
        columns: Int = 45,
        rows: Int = 29
    ) -> OpticsAiryFieldResult {
        facade.sample2DAiryField(
            profile: snapshot.doubleStarProfile,
            obstructionRatio: snapshot.paraxialSummary.centralObstructionRatio,
            radialSamples: snapshot.airyProfile.map(\.radialDistanceMicrons),
            airyRadiusUm: snapshot.metrics.airyDiskRadiusMicrons,
            aspectRatioHeightOverWidth: aspectRatioHeightOverWidth,
            columns: columns,
            rows: rows
        )
    }

    /// 【业务意图】：通过光学领域门面求解理想圆孔 MTF、中心遮拦 MTF、系统综合调制传递函数及径向包围能量分布 EEF。
    /// 【边界条件】：自动从快照抽取并排序点列半径；空点列安全按 `2.5 × AiryRadius` 定标横轴范围。
    /// 【副作用说明】：纯无状态门面计算。
    public func diffractionMTFAndEEF(
        for snapshot: OpticsWorkbenchSnapshot,
        maxRadiusUm: Double? = nil,
        sortedSpotRadii: [Double]? = nil
    ) -> OpticsDiffractionMTFAndEEFResult {
        let radii = sortedSpotRadii ?? snapshot.spotSamples.map(\.radialDistanceMicrons).sorted()
        let airyR = max(0.5, snapshot.metrics.airyDiskRadiusMicrons)
        let resolvedMaxR = maxRadiusUm ?? max(airyR * 2.5, (radii.last ?? airyR) * 1.08)
        return facade.computeDiffractionMTFAndEEF(
            snapshot: snapshot,
            maxRadiusUm: resolvedMaxR,
            sortedSpotRadii: radii
        )
    }

    /// 【业务意图】：通过光学领域门面求解给定曲率半径、半孔径及圆锥常数 $K$ 相对于标准球面的微米级矢高偏离曲线簇。
    /// 【边界条件】：曲率半径极小时门面安全返回零偏离曲线以防根号域越界。
    /// 【副作用说明】：纯无状态门面计算。
    public func conicSagittaProfiles(
        radiusOfCurvatureMM: Double,
        semiApertureMM: Double,
        activeConicK: Double,
        sampleSteps: Int = 40
    ) -> (maxMagnitudeMicrons: Double, rimDeltaMicrons: Double, series: [OpticsSagittaCurveSeries]) {
        facade.computeConicSagittaProfiles(
            radiusOfCurvatureMM: radiusOfCurvatureMM,
            semiApertureMM: semiApertureMM,
            activeConicK: activeConicK,
            sampleSteps: sampleSteps
        )
    }

    /// 【业务意图】：通过光学门面求解当前主波长与焦比对应的艾里衍射焦深半宽（mm）。
    /// 【边界条件】：由门面下限钳制保障图表容限带稳定可见。
    /// 【副作用说明】：纯无状态门面计算。
    public func diffractionDepthOfFocusMM(for snapshot: OpticsWorkbenchSnapshot) -> Double {
        facade.diffractionDepthOfFocusMillimeters(for: snapshot)
    }

    /// 【业务意图】：通过光学门面返回指定口径（mm）的道斯极限分辨角（arcsec）。
    /// 【边界条件】：安全下限为 `1.0 mm`。
    /// 【副作用说明】：纯无状态门面计算。
    public func dawesLimitArcsec(forApertureDiameterMM diameterMM: Double) -> Double {
        facade.dawesLimitArcseconds(forApertureDiameterMM: diameterMM)
    }

    /// 【业务意图】：通过光学门面计算口径集光桶横向对比卡片所需的全量通光面积及相对 60 mm 倍率指标。
    /// 【边界条件】：自动计入中心副镜遮拦折损。
    /// 【副作用说明】：纯无状态门面计算。
    public func apertureBucketComparison(for snapshot: OpticsWorkbenchSnapshot) -> OpticsApertureBucketComparison {
        facade.computeApertureBucketComparison(for: snapshot)
    }

    /// 【业务意图】：按快照径向采样点与艾里斑半径求值理想无遮拦圆孔的一维对比光强轮廓（免去冗余二维 PSF 网格计算）。
    /// 【边界条件】：直接沿用快照已有的艾里采样横轴与主艾里半径下限保护。
    /// 【副作用说明】：纯无状态门面计算。
    public func idealUnobstructedAiryRadialCurve(for snapshot: OpticsWorkbenchSnapshot) -> [OpticsSpectralFocusPoint] {
        facade.computeIdealUnobstructedAiryRadialCurve(
            radialSamples: snapshot.airyProfile.map(\.radialDistanceMicrons),
            airyRadiusUm: snapshot.metrics.airyDiskRadiusMicrons
        )
    }

    /// 【业务意图】：获取按主波长主光线定心后的多波段横向光扇曲线序列（优先命中当前缓存）。
    /// 【边界条件】：若传入快照与当前激活快照一致则复用缓存，否则按纯静态转换构造序列。
    /// 【副作用说明】：无。
    public func rayFanSeries(for snapshot: OpticsWorkbenchSnapshot) -> [OpticsRayFanSeries] {
        if snapshot == self.snapshot && !transverseRayFanSeries.isEmpty {
            return transverseRayFanSeries
        }
        return OpticsRayFanSeries.buildSeries(from: snapshot)
    }

    // MARK: - 视口缩放平移与错误横幅管理

    /// 【业务意图】：缩放光学长凳矢量视口，方便检查透镜内部光线弯曲与焦点交叉细节。
    /// 【边界条件】：缩放倍率安全钳制在 `[0.6, 5.0]` 区间。
    /// 【副作用说明】：更新 `canvasZoomFactor`。
    public func adjustZoom(by multiplier: Double) {
        let safeMultiplier = multiplier.isFinite && multiplier > 0.0 ? multiplier : 1.0
        canvasZoomFactor = min(5.0, max(0.6, canvasZoomFactor * safeMultiplier))
    }

    /// 【业务意图】：将光学长凳画布缩放与平移偏移还原为自适应全视野。
    /// 【边界条件】：无。
    /// 【副作用说明】：重置 `canvasZoomFactor = 1.0` 与 `canvasPanOffsetZMM = 0.0`。
    public func resetCanvasViewport() {
        canvasZoomFactor = 1.0
        canvasPanOffsetZMM = 0.0
    }

    /// 【业务意图】：关闭当前展示在工作台顶部的可恢复错误提示条。
    /// 【边界条件】：无。
    /// 【副作用说明】：清空 `errorBannerMessage`。
    public func dismissError() {
        errorBannerMessage = nil
    }

    // MARK: - 内部管线与状态同步助手

    private func performCommittedTransition(
        description: String,
        clearsFaultResult: Bool = false,
        resetsViewport: Bool = false,
        operation: () async throws -> OpticsWorkbenchSnapshot
    ) async {
        do {
            let beforeState = await facade.currentCommandState()
            guard !Task.isCancelled else { return }
            let updated = try await operation()
            let afterState = await facade.currentCommandState()

            recordSnapshotCommand(
                description: description,
                beforeState: beforeState,
                afterState: afterState
            )

            if clearsFaultResult {
                faultResolutionResult = nil
            }
            if resetsViewport {
                resetCanvasViewport()
            }
            applyLoadedSnapshot(updated)
            errorBannerMessage = nil
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            errorBannerMessage = error.localizedDescription
        }
    }

    private func recordSnapshotCommand(
        description: String,
        beforeState: OpticalTrainCommandState,
        afterState: OpticalTrainCommandState
    ) {
        let command = ValueSnapshotCommand(
            commandDescription: description,
            domainTag: "optics",
            beforeState: beforeState,
            afterState: afterState
        ) { [facade] targetState in
            _ = try await facade.applyTrainState(
                targetState,
                incrementExplorationCount: false,
                emitEvents: true
            )
        }
        commandStack.recordCommitted(command)
    }

    private func performUndoableMutation(
        _ mutation: OpticsParameterMutation,
        coalesceKey: String?
    ) async {
        do {
            guard !Task.isCancelled else { return }
            let command = try await facade.makeUndoableMutationCommand(
                mutation,
                coalesceKey: coalesceKey
            )
            guard !Task.isCancelled else { return }
            try await commandStack.perform(command)
            let updated = try await facade.recordExplorationRun()
            applyLoadedSnapshot(updated)
            errorBannerMessage = nil
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            errorBannerMessage = error.localizedDescription
        }
    }

    private func applyLoadedSnapshot(_ newSnapshot: OpticsWorkbenchSnapshot) {
        snapshot = newSnapshot
        lastUpdatedAt = clock.now
        doubleStarSeparationArcsec = newSnapshot.doubleStarProfile.separationArcseconds
        eyepieceFocalLengthMM = newSnapshot.eyepieceFocalLengthMM
        chromaticFocalShiftPoints = facade.computeChromaticFocalShiftCurve(
            for: newSnapshot.train,
            perturbations: newSnapshot.perturbations
        )
        transverseRayFanSeries = OpticsRayFanSeries.buildSeries(from: newSnapshot)
        cachedBinaryAiryField = airyFieldResult(
            for: newSnapshot,
            aspectRatioHeightOverWidth: 146.0 / 320.0,
            columns: 45,
            rows: 29
        )
        cachedIdealUnobstructedAiryCurve = idealUnobstructedAiryRadialCurve(for: newSnapshot)
        let sortedRadii = newSnapshot.spotSamples.map(\.radialDistanceMicrons).sorted()
        let airyR = max(0.5, newSnapshot.metrics.airyDiskRadiusMicrons)
        let maxPlotR = max(airyR * 2.5, (sortedRadii.last ?? airyR) * 1.08)
        cachedSortedSpotRadii = sortedRadii
        cachedMaxSpotPlotRadiusUm = maxPlotR
        cachedDiffractionMTFAndEEF = diffractionMTFAndEEF(
            for: newSnapshot,
            maxRadiusUm: maxPlotR,
            sortedSpotRadii: sortedRadii
        )
        cachedApertureBucketComparison = apertureBucketComparison(for: newSnapshot)
        let primaryFront = newSnapshot.train.elements
            .first(where: { $0.role == .primaryMirror || $0.role == .objectiveLens })?
            .frontSurface
        cachedConicSagittaProfiles = conicSagittaProfiles(
            radiusOfCurvatureMM: primaryFront?.radiusOfCurvatureMM ?? -1_500.0,
            semiApertureMM: primaryFront?.clearApertureRadiusMM ?? 75.0,
            activeConicK: primaryFront?.conicConstant ?? -1.0
        )

        let elementCount = newSnapshot.train.elements.count
        if elementCount == 0 {
            selectedElementIndex = 0
        } else if !newSnapshot.train.elements.indices.contains(selectedElementIndex) {
            selectedElementIndex = preferredPrimaryElementIndex(in: newSnapshot.train.elements) ?? 0
        }

        if let seed = activeLessonSeed {
            simulationVerification = facade.evaluateSimulationPredicate(
                seed.verificationKind,
                against: newSnapshot
            )
        } else {
            simulationVerification = nil
        }
    }

    private func refreshSolverAndComparisonCaches() {
        recomputeDoubletSolver()
        do {
            let grid = stride(from: 400.0, through: 700.0, by: 25.0).map { $0 }
            dispersionProfiles = try facade.allGlassDispersionProfiles(wavelengthsNm: grid)
            crownFlintComparison = try facade.compareCrownFlintPair(
                crown: selectedCrownComparisonGlass,
                flint: selectedFlintComparisonGlass
            )
        } catch {
            errorBannerMessage = error.localizedDescription
        }
    }

    private func preferredPrimaryElementIndex(in elements: [OpticalElement]) -> Int? {
        if let primaryIdx = elements.firstIndex(where: { $0.role == .primaryMirror || $0.role == .objectiveLens }) {
            return primaryIdx
        }
        return elements.firstIndex(where: { $0.role != .apertureStop }) ?? (elements.isEmpty ? nil : 0)
    }

    private static func normalizeSeedParameters(_ raw: [String: Double]) -> [String: Double] {
        var mapped = raw
        if mapped["conic_constant"] == nil, let k = raw["primaryMirrorConicConstant"] {
            mapped["conic_constant"] = k
        }
        if mapped["aperture_radius_mm"] == nil {
            if let diam = raw["entrancePupilDiameterMM"] ?? raw["apertureMM"] {
                mapped["aperture_radius_mm"] = diam * 0.5
            }
        }
        if mapped["field_angle_deg"] == nil, let field = raw["fieldAngleDeg"] {
            mapped["field_angle_deg"] = field
        }
        if mapped["wavelength_nm"] == nil, let wave = raw["primaryWavelengthNm"] {
            mapped["wavelength_nm"] = wave
        }
        return mapped
    }
}
