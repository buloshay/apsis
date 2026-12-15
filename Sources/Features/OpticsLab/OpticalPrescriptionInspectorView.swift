import Foundation
import SwiftUI

/// 【职责说明】：承载光学实验台的控制台主视图、逐面处方编辑器、六预设对比矩阵、定制消色差求解弹窗及六大光学故障验尸弹窗。
/// 【设计模式】：复合检视控制器视图（Composite Prescription & Diagnostics View）。
/// 【设计原则】：遵循单一职责原则(SRP)与接口隔离原则(ISP)，仅消费 `OpticsLabViewModel` 对外暴露的状态与动作契约。
public struct OpticalPrescriptionInspectorView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: OpticsLabViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：构建光学实验台右侧检视栏 / 紧凑抽屉全功能内容区。
    /// 【边界条件】：通过 `onOpenFeynmanLesson` 回调实现与费曼学习工作区的一键跨模块跳转。
    /// 【副作用说明】：交互动作直接驱动 `OpticsLabViewModel` 执行可撤销参数修改或故障诊断。
    public init(
        viewModel: OpticsLabViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染分段导航标签页与对应的光学控制、点列图、表面处方及玻璃对比面板。
    public var body: some View {
        VStack(alignment: .leading, spacing: horizontalSizeClass == .compact ? 6.0 : theme.layout.spacingMD) {
            PrecisionSegmentedControl(
                options: OpticsInspectorTab.allCases.map { tab in
                    PrecisionSegmentedOption(
                        value: tab,
                        title: tab.shortTitle,
                        systemImage: tab.systemImage,
                        accessibilityIdentifier: tab.accessibilityIdentifier
                    )
                },
                selection: $viewModel.selectedInspectorTab,
                accentTone: .cyan,
                accessibilityTitle: "Optics Inspector Section"
            )

            if let errorMessage = viewModel.errorBannerMessage, !errorMessage.isEmpty {
                OpticsErrorBannerCard(message: errorMessage) {
                    viewModel.dismissError()
                }
            }

            if let snapshot = viewModel.snapshot {
                switch viewModel.selectedInspectorTab {
                case .benchControls:
                    BenchControlsAndTelemetrySection(
                        viewModel: viewModel,
                        snapshot: snapshot,
                        onOpenFeynmanLesson: onOpenFeynmanLesson
                    )
                case .spotAndAiry:
                    SpotDiagramAndAiryPanelView(viewModel: viewModel)
                case .prescription:
                    SurfaceBySurfacePrescriptionSection(
                        viewModel: viewModel,
                        snapshot: snapshot,
                        onOpenFeynmanLesson: onOpenFeynmanLesson
                    )
                case .glassLibrary:
                    GlassAndComparisonSection(
                        viewModel: viewModel,
                        snapshot: snapshot,
                        onOpenFeynmanLesson: onOpenFeynmanLesson
                    )
                }
            } else {
                EmptyObservatoryStateView(
                    kind: .opticalPrism,
                    eyebrow: "OPTICAL PRESCRIPTION",
                    title: "Loading Telescope Prescription",
                    message: "Preparing optical surfaces, glass dispersion indices, and aberration metrics."
                )
            }
        }
        .padding(.bottom, horizontalSizeClass == .compact ? 96.0 : 0.0)
    }
}

/// 【职责说明】：渲染可关闭的光学可恢复参数错误提示卡，替代静默失败。
/// 【设计模式】：提示横幅叶子组件（Advisory Banner Leaf）。
/// 【设计原则】：遵循单一职责原则(SRP)与 WCAG AA 可读性标准。
internal struct OpticsErrorBannerCard: View {
    @Environment(\.apsisTheme) private var theme

    let message: String
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10.0) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14.0, weight: .semibold))
                .foregroundStyle(theme.colors.semanticCoralReadable)
                .padding(.top, 2.0)

            Text(message)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12.0, weight: .bold))
                    .foregroundStyle(theme.colors.inkSecondary)
                    .frame(
                        minWidth: theme.layout.minimumTouchTarget,
                        minHeight: theme.layout.minimumTouchTarget
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss Error Banner")
        }
        .padding(12.0)
        .apsisInstrumentBezel(
            tone: .overlay,
            cornerRadius: 12.0,
            showCornerTicks: false,
            accentBorderColor: theme.colors.semanticCoral
        )
    }
}

/// 【职责说明】：提供六大经典望远镜预设切换条、基础孔径/圆锥常数/视场/焦面滑块、一线遥测表及费曼课程直达条。
/// 【设计模式】：控制台分段容器（Bench Controls Section）。
/// 【设计原则】：遵循单一职责原则(SRP)与 393pt 窄屏零挤压规范。
private struct BenchControlsAndTelemetrySection: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable var viewModel: OpticsLabViewModel
    let snapshot: OpticsWorkbenchSnapshot
    let onOpenFeynmanLesson: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: horizontalSizeClass == .compact ? theme.layout.spacingSM : theme.layout.spacingMD) {
            OpticalPresetSwitcherCard(viewModel: viewModel, snapshot: snapshot)

            if let activeFault = snapshot.activeFaultScenario {
                activeFaultQuickBanner(scenario: activeFault)
            }

            primaryOpticsParametersDeck

            TelemetryGridSection(
                title: "ABERRATION & WAVEFRONT DIAGNOSTICS",
                items: OpticsTelemetryFormatter.aberrationItems(from: snapshot),
                badgeText: snapshot.metrics.isDiffractionLimited ? "DIFF LIMITED" : "ABERRATED"
            )

            TelemetryGridSection(
                title: "PARAXIAL ABCD & PUPIL GEOMETRY",
                items: OpticsTelemetryFormatter.paraxialItems(from: snapshot),
                badgeText: snapshot.paraxialSummary.isAfocalSystem ? "AFOCAL" : "FOCUSING"
            )

            TelemetryGridSection(
                title: "OBSERVING PERFORMANCE & EXIT PUPIL",
                items: OpticsTelemetryFormatter.observingPerformanceItems(from: snapshot),
                badgeText: String(format: "D %.0f mm", snapshot.train.entrancePupilDiameterMM)
            )

            LinkedFeynmanLessonsCard(
                descriptor: snapshot.presetDescriptor,
                lessons: viewModel.linkedOpticsLessons,
                onOpenFeynmanLesson: onOpenFeynmanLesson
            )
        }
    }

    private func activeFaultQuickBanner(scenario: OpticalFaultScenario) -> some View {
        VStack(alignment: .leading, spacing: 8.0) {
            HStack {
                Text("ACTIVE FAULT: \(scenario.title)")
                    .apsisTextStyle(.sectionHeader, color: theme.colors.semanticCoralReadable)
                Spacer()
            }
            Text(scenario.symptomSummary)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)

            HStack(spacing: 8.0) {
                Button {
                    viewModel.isFaultAutopsyPresented = true
                } label: {
                    Text("Open Fault Autopsy")
                        .apsisTextStyle(.controlLabel, color: theme.colors.onAccentInk)
                        .padding(.horizontal, 12.0)
                        .frame(minHeight: theme.layout.minimumTouchTarget)
                        .background {
                            Capsule(style: .continuous)
                                .fill(theme.colors.semanticCoralReadable)
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.scheduleParameterTask {
                        await viewModel.clearActiveFault()
                    }
                } label: {
                    Text("Restore Healthy")
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                        .padding(.horizontal, 12.0)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .overlay,
            showCornerTicks: false,
            accentBorderColor: theme.colors.semanticCoral
        )
        .apsisFaultBeacon(isActive: true, severity: .faultActive, badgeLabel: scenario.id)
    }

    private var primaryOpticsParametersDeck: some View {
        let primaryIdx = viewModel.primaryOpticalElementIndex
        let primaryElement = snapshot.train.elements.indices.contains(primaryIdx)
            ? snapshot.train.elements[primaryIdx]
            : nil
        let currentK = primaryElement?.frontSurface.conicConstant ?? 0.0
        let focalZ = snapshot.train.focalPlaneZMillimeters
        let safeFocalZ = focalZ.isFinite ? min(5_000.0, max(-500.0, focalZ)) : 100.0
        let anchorZ = snapshot.paraxialSummary.optimalFocalPlaneZMM.isFinite
            ? min(5_000.0, max(-500.0, snapshot.paraxialSummary.optimalFocalPlaneZMM))
            : safeFocalZ
        let focalLower = max(-500.0, min(anchorZ - 60.0, safeFocalZ - 10.0))
        let focalUpper = max(focalLower + 1.0, min(5_000.0, max(anchorZ + 60.0, safeFocalZ + 10.0)))

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    Text("OPTICAL BENCH CONTROLS")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 4.0)
                    openDoubletSolverButton
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    Text("OPTICAL BENCH CONTROLS")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                        .lineLimit(1)
                    openDoubletSolverButton
                }
            }

            // 1. 入瞳通光口径 D 滑块
            DeltaVThrottleSlider(
                title: "Aperture Diameter (D)",
                value: Binding(
                    get: { snapshot.train.entrancePupilDiameterMM },
                    set: { newDiam in
                        viewModel.scheduleParameterTask {
                            await viewModel.setApertureDiameterMM(newDiam, coalesce: true)
                        }
                    }
                ),
                range: 12.0...220.0,
                step: 2.0,
                unitSymbol: "mm",
                negativePoleLabel: "SMALL 12 mm",
                positivePoleLabel: "WIDE 220 mm",
                detentValue: nil,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )

            // 2. 圆锥常数 K 滑块与经典二次曲面快速档位
            VStack(alignment: .leading, spacing: 8.0) {
                DeltaVThrottleSlider(
                    title: "Primary Conic Constant (K)",
                    value: Binding(
                        get: { currentK },
                        set: { newK in
                            viewModel.scheduleParameterTask {
                                await viewModel.setConicConstant(newK, forElementAt: primaryIdx, coalesce: true)
                            }
                        }
                    ),
                    range: -3.50...1.00,
                    step: 0.05,
                    unitSymbol: "",
                    negativePoleLabel: "HYPERBOLA -3.5",
                    positivePoleLabel: "OBLATE +1.0",
                    detentValue: -1.0,
                    decimalPlaces: 2,
                    showPlusSignForPositive: true
                )

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6.0) {
                        ForEach(
                            [
                                ("Sphere (0)", 0.0),
                                ("Ellipse (-0.5)", -0.5),
                                ("Parabola (-1.0)", -1.0),
                                ("Hyperbola (-1.5)", -1.5)
                            ],
                            id: \.0
                        ) { title, targetK in
                            let isActive = abs(currentK - targetK) < 0.04
                            Button {
                                viewModel.scheduleParameterTask {
                                    await viewModel.setConicConstant(targetK, forElementAt: primaryIdx, coalesce: false)
                                }
                            } label: {
                                Text(title)
                                    .apsisTextStyle(
                                        .badgeCounter,
                                        color: isActive ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                                        clampDynamicType: true
                                    )
                                    .apsisOpticsSelectablePillChrome(
                                        isSelected: isActive,
                                        accentColor: theme.colors.accentGoldReadable,
                                        theme: theme
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // 3. 传感器焦平面 Z 坐标与自动对焦按钮
            VStack(alignment: .leading, spacing: 6.0) {
                DeltaVThrottleSlider(
                    title: "Focal Plane Position (Z)",
                    value: Binding(
                        get: { focalZ },
                        set: { newZ in
                            viewModel.scheduleParameterTask {
                                await viewModel.setFocalPlaneZ(newZ, coalesce: true)
                            }
                        }
                    ),
                    range: focalLower...focalUpper,
                    step: 0.25,
                    unitSymbol: "mm",
                    negativePoleLabel: String(format: "%.0f", focalLower),
                    positivePoleLabel: String(format: "%.0f", focalUpper),
                    detentValue: snapshot.paraxialSummary.optimalFocalPlaneZMM.isFinite
                        ? snapshot.paraxialSummary.optimalFocalPlaneZMM
                        : nil,
                    decimalPlaces: 2,
                    showPlusSignForPositive: false
                )

                HStack(spacing: 8.0) {
                    Button {
                        viewModel.scheduleParameterTask {
                            await viewModel.autoFocusSnap()
                        }
                    } label: {
                        HStack(spacing: 6.0) {
                            Image(systemName: "scope")
                            Text(snapshot.train.isAutoFocusEnabled ? "Auto-Focus Locked" : "Auto-Focus Snap")
                        }
                        .apsisTextStyle(.controlLabel, color: theme.colors.onAccentInk)
                        .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                        .background {
                            Capsule(style: .continuous)
                                .fill(theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("apsis.optics.inspectorAutoFocus")

                    Button {
                        viewModel.isFaultAutopsyPresented = true
                    } label: {
                        HStack(spacing: 6.0) {
                            Image(systemName: "wrench.and.screwdriver.fill")
                            Text("Break-It Faults")
                        }
                        .apsisTextStyle(.controlLabel, color: theme.colors.semanticCoralReadable)
                        .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("apsis.optics.openFaultAutopsy")
                }
            }

            // 4. 离轴视场角滑块（观察彗差与场曲）
            DeltaVThrottleSlider(
                title: "Off-Axis Field Angle",
                value: Binding(
                    get: { snapshot.train.fieldAngleDeg },
                    set: { deg in
                        viewModel.scheduleParameterTask {
                            await viewModel.setFieldAngleDegrees(deg, coalesce: true)
                        }
                    }
                ),
                range: -5.0...5.0,
                step: 0.25,
                unitSymbol: "°",
                negativePoleLabel: "-5.0°",
                positivePoleLabel: "+5.0°",
                detentValue: 0.0,
                decimalPlaces: 2,
                showPlusSignForPositive: true
            )

            // 5. 参考设计波长快捷按钮（g / F / e / d / C）
            VStack(alignment: .leading, spacing: 6.0) {
                Text("PRIMARY DESIGN WAVELENGTH")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6.0) {
                        ForEach(FraunhoferSpectralLine.fiveBandFullSpectrum, id: \.self) { line in
                            let isCurrent = abs(snapshot.train.primaryWavelengthNm - line.wavelengthNm) < 4.0
                            OpticsSelectablePillButton(
                                title: "\(line.symbol) \(String(format: "%.0f nm", line.wavelengthNm))",
                                isSelected: isCurrent,
                                accentColor: theme.colors.accentCyanReadable
                            ) {
                                viewModel.scheduleParameterTask {
                                    await viewModel.setPrimaryWavelengthNm(line.wavelengthNm)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var openDoubletSolverButton: some View {
        Button {
            viewModel.isDoubletSolverPresented = true
        } label: {
            HStack(spacing: 4.0) {
                Image(systemName: "wand.and.stars")
                    .font(.system(size: 11.0, weight: .semibold))
                Text("Doublet Solver")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    .lineLimit(1)
            }
            .padding(.horizontal, 9.0)
            .padding(.vertical, 5.0)
            .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
            .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.optics.openDoubletSolver")
    }
}

/// 【职责说明】：渲染六大经典光学望远镜预设切换面板及当前预设的光学架构和像差教学注释。
/// 【设计模式】：预设选择器与教研卡片（Preset Switcher Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文科普教学呈现规范。
public struct OpticalPresetSwitcherCard: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: OpticsLabViewModel
    private let snapshot: OpticsWorkbenchSnapshot

    /// 【业务意图】：构建六大望远镜预设快速切换卡。
    /// 【边界条件】：高亮当前活跃预设并实时渲染教学背景说明。
    /// 【副作用说明】：点选预设触发可撤销切换操作。
    public init(viewModel: OpticsLabViewModel, snapshot: OpticsWorkbenchSnapshot) {
        self.viewModel = viewModel
        self.snapshot = snapshot
    }

    /// 渲染六大光学预设按钮网格与架构教学摘要。
    public var body: some View {
        let descriptor = snapshot.presetDescriptor
        let isCompact = horizontalSizeClass == .compact

        VStack(alignment: .leading, spacing: isCompact ? 4.0 : theme.layout.spacingSM) {
            HStack {
                Text(isCompact ? "TELESCOPE PRESETS (6)" : "TELESCOPE PRESETS (6 ARCHITECTURES)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    .lineLimit(1)
                Spacer()
                Button {
                    viewModel.isComparisonMatrixPresented = true
                    viewModel.scheduleComparisonMatrixLoad()
                } label: {
                    Text("Compare All")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                        .padding(.horizontal, 8.0)
                        .padding(.vertical, 4.0)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                        .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138.0), spacing: 8.0)], spacing: isCompact ? 4.0 : 8.0) {
                ForEach(OpticalPresetKind.allCases, id: \.self) { kind in
                    let isSelected = snapshot.train.presetKind == kind
                    Button {
                        viewModel.scheduleParameterTask {
                            await viewModel.selectPreset(kind, autoFocus: false)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: isCompact ? 1.5 : 3.0) {
                            Text(shortPresetLabel(for: kind))
                                .apsisTextStyle(
                                    .controlLabel,
                                    color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                                    clampDynamicType: true
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.86)
                                .allowsTightening(true)
                            Text(shortPresetSubtitle(for: kind))
                                .apsisTextStyle(
                                    .captionMeta,
                                    color: isSelected ? theme.colors.onAccentInk : theme.colors.inkMuted,
                                    clampDynamicType: true
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.86)
                                .allowsTightening(true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 9.0)
                        .padding(.vertical, isCompact ? 3.0 : 8.0)
                        .frame(minHeight: isCompact ? 44.0 : 48.0)
                        .background {
                            RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                .fill(isSelected ? theme.colors.accentCyanReadable : theme.colors.surfacePrimary)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                        .strokeBorder(
                                            isSelected ? theme.colors.accentCyan : theme.colors.borderHairline,
                                            lineWidth: theme.layout.hairlineWidth
                                        )
                                }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("apsis.optics.preset.\(kind.rawValue)")
                }
            }

            VStack(alignment: .leading, spacing: 4.0) {
                Text(descriptor.title)
                    .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                Text("\(descriptor.apertureAndFocalLabel) · \(descriptor.opticalMaterialsSummary)")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable)
                Text(descriptor.architectureSummary)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                Text(descriptor.aberrationTeachingNote)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            }
            .padding(10.0)
            .background(theme.colors.surfacePrimary.opacity(0.62))
            .clipShape(RoundedRectangle(cornerRadius: 10.0, style: .continuous))
        }
        .padding(.horizontal, isCompact ? 10.0 : theme.layout.spacingMD)
        .padding(.vertical, isCompact ? 5.0 : theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func shortPresetLabel(for kind: OpticalPresetKind) -> String {
        switch kind {
        case .singletSphericalRefractor: return "Spherical Singlet"
        case .achromaticDoubletFraunhofer: return "Fraunhofer f/7.4"
        case .apochromaticTriplet: return "CaF2 APO Triplet"
        case .newtonianParabolicReflector: return "Newtonian f/5"
        case .cassegrainReflector: return "Cassegrain f/7.3"
        case .keplerianTelescopeWithEyepiece: return "Keplerian + Eye"
        }
    }

    private func shortPresetSubtitle(for kind: OpticalPresetKind) -> String {
        switch kind {
        case .singletSphericalRefractor: return "N-BK7 · LSA & LCA"
        case .achromaticDoubletFraunhofer: return "N-BK7 + N-F2"
        case .apochromaticTriplet: return "SiO2 · CaF2 · N-F2"
        case .newtonianParabolicReflector: return "K = -1 · No Color"
        case .cassegrainReflector: return "K1 -1 · K2 -3.06"
        case .keplerianTelescopeWithEyepiece: return "7.9x · Exit Pupil"
        }
    }
}

/// 【职责说明】：逐面光学处方检视与精密编辑器：支持单元件隔离旁路、前后表面曲率半径、圆锥常数、六大玻璃选材、镀膜效率与偏心装调调节。
/// 【设计模式】：表面列表详情交互视图（Master-Detail Prescription Editor）。
/// 【设计原则】：遵循单一职责原则(SRP)与直观工业仪表盘交互规范。
private struct SurfaceBySurfacePrescriptionSection: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable var viewModel: OpticsLabViewModel
    let snapshot: OpticsWorkbenchSnapshot
    let onOpenFeynmanLesson: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            VStack(alignment: .leading, spacing: 8.0) {
                Text("ELEMENT SEQUENCE (\(snapshot.train.elements.count) COMPONENTS)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                ForEach(Array(snapshot.train.elements.enumerated()), id: \.element.id) { index, element in
                    elementRowCard(index: index, element: element)
                }
            }

            if let selected = viewModel.selectedElement {
                let idx = snapshot.train.elements.firstIndex(where: { $0.id == selected.id }) ?? 0
                selectedElementDetailEditor(index: idx, element: selected)
            }

            LinkedFeynmanLessonsCard(
                descriptor: snapshot.presetDescriptor,
                lessons: viewModel.linkedOpticsLessons,
                onOpenFeynmanLesson: onOpenFeynmanLesson
            )
        }
    }

    private func elementRowCard(index: Int, element: OpticalElement) -> some View {
        let isSelected = index == viewModel.selectedElementIndex
        let front = element.frontSurface
        let rText = front.radiusOfCurvatureMM.isFinite
            ? String(format: "R1 %.1f mm", front.radiusOfCurvatureMM)
            : "Flat / Stop"

        return HStack(spacing: 10.0) {
            Button {
                viewModel.selectElement(at: index)
            } label: {
                HStack(spacing: 10.0) {
                    Text("#\(index + 1)")
                        .apsisTextStyle(.badgeCounter, color: isSelected ? theme.colors.onAccentInk : theme.colors.accentCyanReadable)
                        .frame(width: 28.0, height: 28.0)
                        .background {
                            Circle()
                                .fill(isSelected ? theme.colors.accentCyanReadable : theme.colors.surfacePrimary)
                        }

                    VStack(alignment: .leading, spacing: 2.0) {
                        HStack(spacing: 6.0) {
                            Text(element.name)
                                .apsisTextStyle(.controlLabel, color: element.isEnabled ? theme.colors.inkPrimary : theme.colors.inkSecondary)
                                .lineLimit(1)

                            if !element.isEnabled {
                                Text("BYPASSED")
                                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary, clampDynamicType: true)
                                    .padding(.horizontal, 6.0)
                                    .padding(.vertical, 2.0)
                                    .background {
                                        Capsule(style: .continuous)
                                            .fill(theme.colors.surfacePrimary)
                                            .overlay {
                                                Capsule(style: .continuous)
                                                    .strokeBorder(
                                                        theme.colors.borderHairline,
                                                        style: StrokeStyle(lineWidth: theme.layout.hairlineWidth, dash: [3.0, 2.5])
                                                    )
                                            }
                                    }
                            }
                        }
                        Text("\(rText) · K = \(String(format: "%.2f", front.conicConstant)) · Z \(String(format: "%.1f", front.vertexZMillimeters)) mm")
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                            .monospacedDigit()
                    }
                    Spacer(minLength: 4.0)
                }
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Toggle("", isOn: Binding(
                get: { element.isEnabled },
                set: { enabled in
                    viewModel.scheduleParameterTask {
                        await viewModel.setElementEnabled(enabled, forElementAt: index)
                    }
                }
            ))
            .labelsHidden()
            .tint(theme.colors.accentCyan)
            .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
            .accessibilityLabel("Enable \(element.name)")
        }
        .padding(10.0)
        .apsisInstrumentBezel(
            tone: isSelected ? .overlay : .elevated,
            cornerRadius: 12.0,
            showCornerTicks: false,
            accentBorderColor: isSelected ? theme.colors.accentGold : nil
        )
        .overlay {
            if !element.isEnabled && !isSelected {
                RoundedRectangle(cornerRadius: 12.0, style: .continuous)
                    .strokeBorder(
                        theme.colors.inkSecondary.opacity(0.6),
                        style: StrokeStyle(lineWidth: 1.0, dash: [5.0, 3.0])
                    )
                    .allowsHitTesting(false)
            }
        }
    }

    private func selectedElementDetailEditor(index: Int, element: OpticalElement) -> some View {
        let front = element.frontSurface
        let pert = snapshot.perturbations[front.id] ?? .none

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("PRESCRIPTION INSPECTOR · #\(index + 1)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                    Text(element.name)
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                }
                Spacer()
                if let glass = element.glassKind {
                    Text(OpticsGlassVisualDescriptor.shortCode(for: glass))
                        .apsisTextStyle(.badgeCounter, color: theme.colors.onAccentInk)
                        .padding(.horizontal, 9.0)
                        .padding(.vertical, 4.0)
                        .background {
                            Capsule(style: .continuous)
                                .fill(OpticsGlassVisualDescriptor.badgeFillColor(for: glass, in: theme))
                        }
                }
            }

            if element.role == .apertureStop {
                DeltaVThrottleSlider(
                    title: "Stop Clear Radius",
                    value: Binding(
                        get: { front.clearApertureRadiusMM },
                        set: { newR in
                            viewModel.scheduleParameterTask {
                                await viewModel.setApertureDiameterMM(newR * 2.0, coalesce: true)
                            }
                        }
                    ),
                    range: 4.0...120.0,
                    step: 1.0,
                    unitSymbol: "mm",
                    negativePoleLabel: "4 mm",
                    positivePoleLabel: "120 mm",
                    detentValue: nil,
                    decimalPlaces: 1,
                    showPlusSignForPositive: false
                )
            } else {
                // 前表面曲率半径微调（有限曲率范围自适应）
                surfaceCurvatureControl(
                    label: "Front Radius (R1)",
                    currentRadiusMM: front.radiusOfCurvatureMM,
                    onUpdate: { rMM in
                        await viewModel.setFrontRadiusOfCurvature(rMM, forElementAt: index, coalesce: true)
                    },
                    onFlipSign: {
                        await viewModel.flipSurfaceRadiusSign(isFront: true, forElementAt: index)
                    }
                )

                // 后表面曲率半径（双面折射镜组显示）
                if let back = element.backSurface {
                    surfaceCurvatureControl(
                        label: "Rear Radius (R2)",
                        currentRadiusMM: back.radiusOfCurvatureMM,
                        onUpdate: { rMM in
                            await viewModel.setBackRadiusOfCurvature(rMM, forElementAt: index, coalesce: true)
                        },
                        onFlipSign: {
                            await viewModel.flipSurfaceRadiusSign(isFront: false, forElementAt: index)
                        }
                    )
                }

                // 光学玻璃材质 6 选 1 切换网格
                if element.backSurface != nil {
                    VStack(alignment: .leading, spacing: 6.0) {
                        Text("OPTICAL GLASS MATERIAL (SELLMEIER)")
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 102.0), spacing: 6.0)], spacing: 6.0) {
                            ForEach(OpticalGlassKind.allCases, id: \.self) { glass in
                                let isSelected = element.glassKind == glass
                                let col = OpticsGlassVisualDescriptor.badgeFillColor(for: glass, in: theme)
                                Button {
                                    viewModel.scheduleParameterTask {
                                        await viewModel.setElementGlass(glass, forElementAt: index)
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 1.0) {
                                        Text(OpticsGlassVisualDescriptor.shortCode(for: glass))
                                            .apsisTextStyle(
                                                .badgeCounter,
                                                color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                                                clampDynamicType: true
                                            )
                                        Text(String(format: "Vd %.1f", glass.abbeNumberVd))
                                            .apsisTextStyle(
                                                .captionMeta,
                                                color: isSelected ? theme.colors.onAccentInk : theme.colors.inkMuted,
                                                clampDynamicType: true
                                            )
                                            .monospacedDigit()
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 8.0)
                                    .padding(.vertical, 6.0)
                                    .frame(minHeight: theme.layout.minimumTouchTarget)
                                    .background {
                                        RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                                            .fill(isSelected ? col : theme.colors.surfacePrimary)
                                            .overlay {
                                                RoundedRectangle(cornerRadius: 8.0, style: .continuous)
                                                    .strokeBorder(isSelected ? col : theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                                            }
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("apsis.optics.glass.\(glass.rawValue)")
                            }
                        }
                    }
                }

                // 圆锥常数微调
                DeltaVThrottleSlider(
                    title: "Element Conic Constant (K)",
                    value: Binding(
                        get: { front.conicConstant },
                        set: { k in
                            viewModel.scheduleParameterTask {
                                await viewModel.setConicConstant(k, forElementAt: index, coalesce: true)
                            }
                        }
                    ),
                    range: -4.00...1.50,
                    step: 0.05,
                    unitSymbol: "",
                    negativePoleLabel: "HYPER -4.0",
                    positivePoleLabel: "OBLATE +1.5",
                    detentValue: -1.0,
                    decimalPlaces: 2,
                    showPlusSignForPositive: true
                )

                // 增透/高反镀膜效率滑块
                DeltaVThrottleSlider(
                    title: "Surface Coating Efficiency",
                    value: Binding(
                        get: { front.coatingEfficiency * 100.0 },
                        set: { pct in
                            viewModel.scheduleParameterTask {
                                await viewModel.setCoatingEfficiency(pct / 100.0, forElementAt: index, coalesce: true)
                            }
                        }
                    ),
                    range: 55.0...100.0,
                    step: 1.0,
                    unitSymbol: "%",
                    negativePoleLabel: "UNCOATED 55%",
                    positivePoleLabel: "AR 100%",
                    detentValue: 99.0,
                    decimalPlaces: 1,
                    showPlusSignForPositive: false
                )
            }

            // 中心遮拦半径及装调偏心扰动面板
            if snapshot.train.presetKind == .newtonianParabolicReflector || snapshot.train.presetKind == .cassegrainReflector {
                DeltaVThrottleSlider(
                    title: "Central Obstruction Radius",
                    value: Binding(
                        get: { snapshot.paraxialSummary.centralObstructionRatio * snapshot.train.entrancePupilDiameterMM * 0.5 },
                        set: { newObs in
                            viewModel.scheduleParameterTask {
                                await viewModel.setCentralObstructionRadiusMM(newObs, coalesce: true)
                            }
                        }
                    ),
                    range: 0.0...(snapshot.train.entrancePupilDiameterMM * 0.35),
                    step: 1.0,
                    unitSymbol: "mm",
                    negativePoleLabel: "0 mm",
                    positivePoleLabel: "LARGE",
                    detentValue: 0.0,
                    decimalPlaces: 1,
                    showPlusSignForPositive: false
                )
            }

            // 装调偏心、倾角与蜘蛛筋调节折叠卡片
            VStack(alignment: .leading, spacing: 8.0) {
                HStack {
                    Text("ALIGNMENT PERTURBATION & SPIDER")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)
                    Spacer()
                    if pert.hasGeometricAlignmentOffset {
                        Button {
                            viewModel.scheduleParameterTask {
                                await viewModel.resetSurfacePerturbation(forSurfaceID: front.id)
                            }
                        } label: {
                            Text("Reset Align")
                                .apsisTextStyle(.badgeCounter, color: theme.colors.semanticCoralReadable)
                                .padding(.horizontal, 8.0)
                                .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                DeltaVThrottleSlider(
                    title: "Surface Y-Decenter",
                    value: Binding(
                        get: { pert.decenterYMM },
                        set: { dy in
                            var updated = pert
                            updated.decenterYMM = dy
                            viewModel.scheduleParameterTask {
                                await viewModel.setSurfacePerturbation(updated, forSurfaceID: front.id, coalesce: true)
                            }
                        }
                    ),
                    range: -3.5...3.5,
                    step: 0.1,
                    unitSymbol: "mm",
                    negativePoleLabel: "-3.5 mm",
                    positivePoleLabel: "+3.5 mm",
                    detentValue: 0.0,
                    decimalPlaces: 2,
                    showPlusSignForPositive: true
                )

                DeltaVThrottleSlider(
                    title: "Surface X-Tilt",
                    value: Binding(
                        get: { pert.tiltXDeg },
                        set: { tx in
                            var updated = pert
                            updated.tiltXDeg = tx
                            viewModel.scheduleParameterTask {
                                await viewModel.setSurfacePerturbation(updated, forSurfaceID: front.id, coalesce: true)
                            }
                        }
                    ),
                    range: -6.0...6.0,
                    step: 0.25,
                    unitSymbol: "°",
                    negativePoleLabel: "-6.0°",
                    positivePoleLabel: "+6.0°",
                    detentValue: 0.0,
                    decimalPlaces: 2,
                    showPlusSignForPositive: true
                )
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func surfaceCurvatureControl(
        label: String,
        currentRadiusMM: Double,
        onUpdate: @escaping @MainActor @Sendable (Double) async -> Void,
        onFlipSign: @escaping @MainActor @Sendable () async -> Void
    ) -> some View {
        let isFlat = !currentRadiusMM.isFinite || abs(currentRadiusMM) > 50_000.0
        let boundedR = isFlat ? 1_200.0 : min(3_000.0, max(-3_000.0, currentRadiusMM))

        return VStack(alignment: .leading, spacing: 6.0) {
            HStack {
                Text(label.uppercased())
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)
                Spacer()
                Button {
                    viewModel.scheduleParameterTask {
                        await onFlipSign()
                    }
                } label: {
                    Text("Flip +/-")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .padding(.horizontal, 8.0)
                        .padding(.vertical, 4.0)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                        .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.scheduleParameterTask {
                        await onUpdate(isFlat ? 400.0 : .infinity)
                    }
                } label: {
                    Text(isFlat ? "Make Curved" : "Set Flat")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                        .padding(.horizontal, 8.0)
                        .padding(.vertical, 4.0)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                        .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            if isFlat {
                Text("Optical Flat (R = Infinity)")
                    .apsisTextStyle(.telemetryValue, color: theme.colors.inkSecondary)
                    .padding(.vertical, 6.0)
            } else {
                DeltaVThrottleSlider(
                    title: label,
                    value: Binding(
                        get: { boundedR },
                        set: { val in
                            let safeVal = abs(val) < 25.0 ? (val >= 0 ? 25.0 : -25.0) : val
                            viewModel.scheduleParameterTask {
                                await onUpdate(safeVal)
                            }
                        }
                    ),
                    range: -3_000.0...3_000.0,
                    step: 10.0,
                    unitSymbol: "mm",
                    negativePoleLabel: "-3000",
                    positivePoleLabel: "+3000",
                    detentValue: nil,
                    decimalPlaces: 1,
                    showPlusSignForPositive: true
                )
            }
        }
    }
}

/// 【职责说明】：渲染玻璃色散曲线与六大经典望远镜性能横向对比矩阵组合面板。
/// 【设计模式】：分析视图组合器（Glass & Matrix Composite View）。
/// 【设计原则】：遵循单一职责原则(SRP)与复用原则。
private struct GlassAndComparisonSection: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable var viewModel: OpticsLabViewModel
    let snapshot: OpticsWorkbenchSnapshot
    let onOpenFeynmanLesson: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            SellmeierDispersionChartCard(viewModel: viewModel)

            OpticalGlassCatalogAndAbbeMapView(viewModel: viewModel)

            OpticalPresetComparisonMatrixCard(viewModel: viewModel, activePreset: snapshot.train.presetKind)
                .task {
                    await viewModel.loadComparisonMatrixIfNeeded()
                }

            LinkedFeynmanLessonsCard(
                descriptor: snapshot.presetDescriptor,
                lessons: viewModel.linkedOpticsLessons,
                onOpenFeynmanLesson: onOpenFeynmanLesson
            )
        }
    }
}

/// 【职责说明】：以精密横向表盘展示六大经典望远镜预设（单透镜、夫琅禾费双合、氟化钙三合、牛顿、卡塞格林、开普勒）实测光路对比矩阵。
/// 【设计模式】：多维性能基准对比矩阵卡（Benchmark Comparison Matrix Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与零硬编码实测数据原则（全部源自 `OpticsBenchFacade.evaluatePresetComparisonMatrix()`）。
public struct OpticalPresetComparisonMatrixCard: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    private let activePreset: OpticalPresetKind

    /// 【业务意图】：构建六大望远镜预设实测性能对比卡片。
    /// 【边界条件】：未完成计算时自动展示可点击刷新提示；点击任意行可一键切换至对应望远镜。
    /// 【副作用说明】：点击对比行会触发 `viewModel.selectPreset`。
    public init(viewModel: OpticsLabViewModel, activePreset: OpticalPresetKind) {
        self.viewModel = viewModel
        self.activePreset = activePreset
    }

    /// 渲染所有 6 个预设的 EFL、f/#、RMS 点列斑、LSA、LCA 与施特雷尔比对比表。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("PRESET PERFORMANCE COMPARISON MATRIX")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    Text("Live ray-traced benchmark across all 6 classic optical architectures")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                }
                Spacer()
                Button {
                    viewModel.scheduleComparisonMatrixLoad(forceRefresh: true)
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(theme.colors.accentCyanReadable)
                        .frame(width: 34.0, height: 34.0)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                        .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Recompute Preset Comparison Matrix")
            }

            if viewModel.comparisonMatrix.isEmpty {
                Text(
                    viewModel.errorBannerMessage != nil
                        ? "Comparison benchmark unavailable. Tap Refresh to retry."
                        : "Computing multi-wavelength comparison benchmarks..."
                )
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .padding(.vertical, 12.0)
            } else {
                VStack(spacing: 8.0) {
                    ForEach(viewModel.comparisonMatrix) { entry in
                        comparisonRow(entry)
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func comparisonRow(_ entry: OpticalPresetComparisonEntry) -> some View {
        let isActive = entry.presetKind == activePreset
        let strehlColor = entry.isDiffractionLimited ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable
        let eflLabel = entry.effectiveFocalLengthMM.isFinite
            ? String(format: "%.0f mm", entry.effectiveFocalLengthMM)
            : "Afocal"

        return Button {
            viewModel.isComparisonMatrixPresented = false
            viewModel.scheduleParameterTask {
                await viewModel.selectPreset(entry.presetKind, autoFocus: false)
            }
        } label: {
            VStack(alignment: .leading, spacing: 6.0) {
                HStack {
                    Text(entry.title)
                        .apsisTextStyle(.controlLabel, color: isActive ? theme.colors.accentCyanReadable : theme.colors.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .allowsTightening(true)
                    Spacer()
                    Text(String(format: "S %.2f", entry.strehlRatioEstimate))
                        .apsisTextStyle(.badgeCounter, color: strehlColor, clampDynamicType: true)
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12.0) {
                        metricPair(k: "EFL", v: eflLabel)
                        metricPair(k: "f/#", v: String(format: "f/%.1f", entry.fNumber))
                        metricPair(k: "RMS", v: String(format: "%.1f µm", entry.rmsSpotRadiusMicrons))
                        metricPair(k: "LSA", v: String(format: "%.2f mm", entry.longitudinalSphericalAberrationMM))
                        metricPair(k: "LCA", v: String(format: "%.2f mm", entry.longitudinalChromaticAberrationMM))
                    }

                    VStack(alignment: .leading, spacing: 4.0) {
                        HStack(spacing: 12.0) {
                            metricPair(k: "EFL", v: eflLabel)
                            metricPair(k: "f/#", v: String(format: "f/%.1f", entry.fNumber))
                            metricPair(k: "RMS", v: String(format: "%.1f µm", entry.rmsSpotRadiusMicrons))
                        }
                        HStack(spacing: 12.0) {
                            metricPair(k: "LSA", v: String(format: "%.2f mm", entry.longitudinalSphericalAberrationMM))
                            metricPair(k: "LCA", v: String(format: "%.2f mm", entry.longitudinalChromaticAberrationMM))
                        }
                    }
                }
            }
            .padding(10.0)
            .background {
                RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                    .fill(isActive ? theme.colors.surfaceOverlay : theme.colors.surfacePrimary)
                    .overlay {
                        RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                            .strokeBorder(
                                isActive ? theme.colors.accentCyan : theme.colors.borderHairline,
                                lineWidth: theme.layout.hairlineWidth
                            )
                    }
            }
        }
        .buttonStyle(.plain)
    }

    private func metricPair(k: String, v: String) -> some View {
        HStack(spacing: 3.0) {
            Text(k)
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
            Text(v)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                .monospacedDigit()
        }
    }
}

/// 【职责说明】：渲染当前光学预设关联费曼微课程的一键直达卡片与模块六全套 `OPT-01..06` 快捷入口。
/// 【设计模式】：跨工作区导航连接卡片（Cross-Workbench Lesson Linker）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，仅消费上层传入的解耦课程数组，不直连静态课程目录。
public struct LinkedFeynmanLessonsCard: View {
    @Environment(\.apsisTheme) private var theme

    private let descriptor: OpticalPresetDescriptor
    private let lessons: [FeynmanLesson]
    private let onOpenFeynmanLesson: (String) -> Void

    /// 【业务意图】：允许用户在做完实验后一键跳转回对应费曼课程进行直觉检验或明晰度复述。
    /// 【边界条件】：全部六课 ID 与 Module 6 严格对齐。
    /// 【副作用说明】：点击触发外部注入的 `onOpenFeynmanLesson` 路由闭包。
    public init(
        descriptor: OpticalPresetDescriptor,
        lessons: [FeynmanLesson],
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.descriptor = descriptor
        self.lessons = lessons
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染关联课程主推按钮与其余 OPT 课程快速芯片。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("LINKED FEYNMAN LESSONS")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            ForEach(lessons.filter { descriptor.linkedFeynmanLessonIDs.contains($0.id) }) { lesson in
                Button {
                    onOpenFeynmanLesson(lesson.id)
                } label: {
                    HStack(spacing: 10.0) {
                        Text(lesson.id)
                            .apsisTextStyle(.badgeCounter, color: theme.colors.onAccentInk)
                            .padding(.horizontal, 8.0)
                            .padding(.vertical, 4.0)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(theme.colors.accentGoldReadable)
                            }

                        VStack(alignment: .leading, spacing: 2.0) {
                            Text(lesson.title)
                                .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                                .lineLimit(1)
                            Text("Jump to Feynman Teach-Back Studio")
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                        }

                        Spacer()
                        Image(systemName: "arrow.up.right.circle.fill")
                            .font(.system(size: 16.0))
                            .foregroundStyle(theme.colors.accentCyanReadable)
                    }
                    .padding(10.0)
                    .apsisTactileControlChrome(theme: theme, enforceMinimumTouchTarget: true)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("apsis.optics.openLesson.\(lesson.id)")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.0) {
                    ForEach(lessons) { lesson in
                        if !descriptor.linkedFeynmanLessonIDs.contains(lesson.id) {
                            Button {
                                onOpenFeynmanLesson(lesson.id)
                            } label: {
                                Text("\(lesson.id): \(lesson.title)")
                                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
                                    .lineLimit(1)
                                    .padding(.horizontal, 10.0)
                                    .padding(.vertical, 6.0)
                                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                                    .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }
}

/// 【职责说明】：定制夫琅禾费消色差双合透镜求解器与三片式复消色差（APO）对比模态工作台，支持求解后一键装配上台追迹。
/// 【设计模式】：表单驱动领域求解器模态弹窗（Solver Modal Sheet）。
/// 【设计原则】：遵循单一职责原则(SRP)与实时定量工程解算规范。
public struct CustomDoubletSolverSheetView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Bindable private var viewModel: OpticsLabViewModel

    /// 【业务意图】：创建夫琅禾费消色差双合求解器界面。
    /// 【边界条件】：参数改动自动重算光焦度分裂与四面曲率半径。
    /// 【副作用说明】：点击“Mount Doublet on Optical Bench”将修改实验台光路。
    public init(viewModel: OpticsLabViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染双合材料组合选择器、焦距口径滑块、求解曲率读数与上台按钮。
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                    if let errorMessage = viewModel.errorBannerMessage, !errorMessage.isEmpty {
                        OpticsErrorBannerCard(message: errorMessage) {
                            viewModel.dismissError()
                        }
                    }
                    configurationCard
                    geometrySlidersCard
                    solvedDoubletResultsCard
                    apochromaticTripletComparisonCard
                }
                .padding(theme.layout.spacingMD)
            }
            .background(theme.colors.canvasVoid.ignoresSafeArea())
            .navigationTitle("Fraunhofer Doublet Solver")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            viewModel.recomputeDoubletSolver()
        }
    }

    private var configurationCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("GLASS PAIR & ARCHITECTURE")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Spacer()
                Button {
                    viewModel.selectOptimalFlintMatchForSolver()
                } label: {
                    Text("Optimal Flint")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable)
                        .padding(.horizontal, 8.0)
                        .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8.0) {
                glassMenu(title: "POSITIVE CROWN", selection: $viewModel.doubletFormState.crownGlass)
                glassMenu(title: "NEGATIVE FLINT", selection: $viewModel.doubletFormState.flintGlass)
            }

            PrecisionSegmentedControl(
                options: [
                    PrecisionSegmentedOption(value: DoubletConfigurationKind.airSpacedFraunhofer, title: "Fraunhofer"),
                    PrecisionSegmentedOption(value: DoubletConfigurationKind.cementedContact, title: "Cemented"),
                    PrecisionSegmentedOption(value: DoubletConfigurationKind.steinheilFlintFirst, title: "Steinheil")
                ],
                selection: Binding(
                    get: { viewModel.doubletFormState.configurationKind },
                    set: { newKind in
                        viewModel.doubletFormState.configurationKind = newKind
                        viewModel.recomputeDoubletSolver()
                    }
                ),
                accentTone: .cyan,
                accessibilityTitle: "Doublet Configuration"
            )
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func glassMenu(title: String, selection: Binding<OpticalGlassKind>) -> some View {
        Menu {
            ForEach(OpticalGlassKind.allCases, id: \.self) { glass in
                Button("\(glass.displayName) (Vd \(String(format: "%.1f", glass.abbeNumberVd)))") {
                    selection.wrappedValue = glass
                    viewModel.recomputeDoubletSolver()
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 2.0) {
                Text(title)
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
                Text(OpticsGlassVisualDescriptor.shortCode(for: selection.wrappedValue))
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary, clampDynamicType: true)
                Text(String(format: "nd %.3f · Vd %.1f", selection.wrappedValue.referenceIndexNd, selection.wrappedValue.abbeNumberVd))
                    .apsisTextStyle(.captionMeta, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10.0)
            .apsisTactileControlChrome(theme: theme)
        }
    }

    private var geometrySlidersCard: some View {
        VStack(spacing: theme.layout.spacingSM) {
            DeltaVThrottleSlider(
                title: "Target Focal Length",
                value: Binding(
                    get: { viewModel.doubletFormState.targetFocalLengthMM },
                    set: { fMM in
                        viewModel.doubletFormState.targetFocalLengthMM = fMM
                        viewModel.recomputeDoubletSolver()
                    }
                ),
                range: 180.0...1_400.0,
                step: 20.0,
                unitSymbol: "mm",
                negativePoleLabel: "180 mm",
                positivePoleLabel: "1400 mm",
                detentValue: 600.0,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )

            DeltaVThrottleSlider(
                title: "Objective Aperture",
                value: Binding(
                    get: { viewModel.doubletFormState.apertureDiameterMM },
                    set: { dMM in
                        viewModel.doubletFormState.apertureDiameterMM = dMM
                        viewModel.recomputeDoubletSolver()
                    }
                ),
                range: 40.0...150.0,
                step: 5.0,
                unitSymbol: "mm",
                negativePoleLabel: "40 mm",
                positivePoleLabel: "150 mm",
                detentValue: 80.0,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )
        }
    }

    @ViewBuilder
    private var solvedDoubletResultsCard: some View {
        if let rx = viewModel.doubletFormState.solvedDoublet {
            let items: [TelemetryItem] = [
                TelemetryItem(label: "Crown Focal Length (f1)", value: String(format: "%+.1f", rx.crownFocalLengthMM), unit: "mm", tone: .cyan),
                TelemetryItem(label: "Flint Focal Length (f2)", value: String(format: "%+.1f", rx.flintFocalLengthMM), unit: "mm", tone: .coral),
                TelemetryItem(label: "Surface Radii R1 / R2", value: String(format: "%.1f / %.1f", rx.radiusR1MM, rx.radiusR2MM), unit: "mm", tone: .neutral),
                TelemetryItem(label: "Surface Radii R3 / R4", value: String(format: "%.1f / %.1f", rx.radiusR3MM, rx.radiusR4MM), unit: "mm", tone: .neutral),
                TelemetryItem(label: "Coddington Shape Factor", value: String(format: "%.3f", rx.crownCoddingtonShapeFactor), unit: nil, tone: .gold),
                TelemetryItem(label: "Predicted Secondary Shift", value: String(format: "%.3f", rx.predictedSecondarySpectrumMM), unit: "mm (g-F/C)", tone: .emerald)
            ]

            VStack(spacing: theme.layout.spacingSM) {
                TelemetryGridSection(
                    title: "SOLVED ACHROMATIC PRESCRIPTION",
                    items: items,
                    badgeText: String(format: "f/%.1f", rx.request.targetFocalLengthMM / rx.request.apertureDiameterMM)
                )

                Button {
                    viewModel.scheduleParameterTask {
                        await viewModel.applySolvedDoubletToBench()
                    }
                } label: {
                    HStack(spacing: 8.0) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Mount Custom Doublet on Bench")
                    }
                    .apsisTextStyle(.controlLabel, color: theme.colors.onAccentInk)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 46.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("apsis.optics.mountCustomDoubletButton")
            }
        } else if let status = viewModel.doubletFormState.solverStatusMessage {
            OpticsErrorBannerCard(message: status) {
                viewModel.doubletFormState.solverStatusMessage = nil
            }
        }
    }

    @ViewBuilder
    private var apochromaticTripletComparisonCard: some View {
        if let apo = viewModel.doubletFormState.solvedTriplet {
            VStack(alignment: .leading, spacing: 6.0) {
                Text("3-GLASS APOCHROMATIC TRIPLET COMPARISON")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.semanticEmeraldReadable)
                Text("\(OpticsGlassVisualDescriptor.shortCode(for: apo.firstGlass)) + \(OpticsGlassVisualDescriptor.shortCode(for: apo.secondGlass)) + \(OpticsGlassVisualDescriptor.shortCode(for: apo.thirdGlass))")
                    .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                if apo.elementFocalLengthsMM.count >= 3 {
                    Text(String(format: "Element Focal Lengths: %.1f mm / %.1f mm / %.1f mm · Stress %.2f", apo.elementFocalLengthsMM[0], apo.elementFocalLengthsMM[1], apo.elementFocalLengthsMM[2], apo.powerStressRatio))
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .monospacedDigit()
                }
                Text(apo.summaryNote)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
            }
            .padding(theme.layout.spacingMD)
            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
        }
    }
}

/// 【职责说明】：光学 Break-It 故障验尸交互工作台弹窗，覆盖全部六大内置故障场景（`OPT-FAULT-01..06`）的故障注入、遥测诊脉与修复验证。
/// 【设计模式】：故障诊断工作台模态视图（Fault Autopsy Modal Sheet）。
/// 【设计原则】：遵循单一职责原则(SRP)与高对比度故障警示原则。
public struct OpticalFaultAutopsySheetView: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Bindable private var viewModel: OpticsLabViewModel
    @State private var manualProposedValue: Double = -1.0

    /// 【业务意图】：构建光学故障验尸与修复练习面板。
    /// 【边界条件】：自动同步当前激活故障的默认值范围，提供一键选项诊断与手动微调数值提交双通道。
    /// 【副作用说明】：注入或修复故障会更新工作台实时追迹与撤销命令栈。
    public init(viewModel: OpticsLabViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染六大故障注入选择器、激活故障遥测证物、四项诊断修复方案及手动数值提交控件。
    public var body: some View {
        let scenarios = viewModel.availableFaultScenarios()
        let activeFault = viewModel.snapshot?.activeFaultScenario

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                    if let errorMessage = viewModel.errorBannerMessage, !errorMessage.isEmpty {
                        OpticsErrorBannerCard(message: errorMessage) {
                            viewModel.dismissError()
                        }
                    }
                    faultScenarioPickerDeck(scenarios: scenarios, activeFault: activeFault)

                    if let resolution = viewModel.faultResolutionResult {
                        faultResolutionFeedbackBanner(resolution: resolution)
                    }

                    if let fault = activeFault {
                        activeFaultDiagnosisCard(fault: fault)
                    } else {
                        EmptyObservatoryStateView(
                            kind: .opticalPrism,
                            eyebrow: "BREAK-IT AUTOPSY",
                            title: "Select an Optical Fault to Inject",
                            message: "Pick any of the six classic telescope assembly and figuring faults above to corrupt the live optical bench and diagnose it from ray-traced evidence.",
                            primaryActionTitle: "Inject OPT-FAULT-01 (K = 0 Sphere)",
                            onPrimaryAction: {
                                viewModel.scheduleParameterTask {
                                    await viewModel.injectFault(id: "OPT-FAULT-01")
                                }
                            }
                        )
                    }
                }
                .padding(theme.layout.spacingMD)
            }
            .background(theme.colors.canvasVoid.ignoresSafeArea())
            .navigationTitle("Optical Break-It Fault Autopsy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
        .onChange(of: activeFault?.id) { _, _ in
            if let fault = activeFault {
                manualProposedValue = fault.faultyValue
            }
        }
        .onAppear {
            if let fault = activeFault {
                manualProposedValue = fault.faultyValue
            }
        }
    }

    private func faultScenarioPickerDeck(
        scenarios: [OpticalFaultScenario],
        activeFault: OpticalFaultScenario?
    ) -> some View {
        VStack(alignment: .leading, spacing: 8.0) {
            HStack {
                Text("INJECT FAULT SCENARIO (OPT-FAULT-01..06)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Spacer()
                if activeFault != nil {
                    Button {
                        viewModel.scheduleParameterTask {
                            await viewModel.clearActiveFault()
                        }
                    } label: {
                        Text("Restore Clean")
                            .apsisTextStyle(.badgeCounter, color: theme.colors.semanticEmeraldReadable)
                            .padding(.horizontal, 8.0)
                            .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 152.0), spacing: 8.0)], spacing: 8.0) {
                ForEach(scenarios) { scenario in
                    let isCurrent = activeFault?.id == scenario.id
                    Button {
                        viewModel.scheduleParameterTask {
                            await viewModel.injectFault(id: scenario.id)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 3.0) {
                            Text(scenario.id)
                                .apsisTextStyle(
                                    .badgeCounter,
                                    color: isCurrent ? theme.colors.onAccentInk : theme.colors.semanticCoralReadable,
                                    clampDynamicType: true
                                )
                            Text(scenario.title)
                                .apsisTextStyle(
                                    .captionMeta,
                                    color: isCurrent ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                                    clampDynamicType: true
                                )
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10.0)
                        .frame(minHeight: 62.0)
                        .background {
                            RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                .fill(isCurrent ? theme.colors.semanticCoralReadable : theme.colors.surfaceElevated)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                        .strokeBorder(
                                            isCurrent ? theme.colors.semanticCoral : theme.colors.borderHairline,
                                            lineWidth: theme.layout.hairlineWidth
                                        )
                                }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("apsis.optics.injectFault.\(scenario.id)")
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func activeFaultDiagnosisCard(fault: OpticalFaultScenario) -> some View {
        let choices = OpticsFaultAutopsyCatalog.diagnosticChoices(for: fault)

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            VStack(alignment: .leading, spacing: 6.0) {
                Text(fault.title)
                    .apsisTextStyle(.editorialTitle, color: theme.colors.semanticCoralReadable)
                Text("Suspect Surface: \(fault.faultySurfaceLabel) · Parameter: \(formattedFaultParameterTitle(for: fault.faultParameterKey))")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary)
                Text(fault.symptomSummary)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)

                if let snap = viewModel.snapshot {
                    HStack(spacing: 8.0) {
                        TelemetryReadoutBadge(
                            label: "RMS SPOT",
                            value: String(format: "%.1f", snap.metrics.rmsSpotRadiusMicrons),
                            unit: "µm",
                            tone: .coral
                        )
                        TelemetryReadoutBadge(
                            label: "STREHL",
                            value: String(format: "%.2f", snap.metrics.strehlRatioEstimate),
                            tone: snap.metrics.isDiffractionLimited ? .emerald : .coral
                        )
                    }
                    .padding(.top, 4.0)
                }
            }
            .padding(theme.layout.spacingMD)
            .apsisInstrumentBezel(
                tone: .overlay,
                showCornerTicks: false,
                accentBorderColor: theme.colors.semanticCoral
            )
            .apsisFaultBeacon(isActive: true, severity: .faultActive, badgeLabel: "FAULT ACTIVE")

            VStack(alignment: .leading, spacing: 8.0) {
                Text("DIAGNOSTIC HYPOTHESIS")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                Text(fault.diagnosticQuestion)
                    .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)

                ForEach(choices) { choice in
                    Button {
                        viewModel.scheduleParameterTask {
                            await viewModel.applyFaultChoice(choice)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4.0) {
                            Text(choice.title)
                                .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                                .multilineTextAlignment(.leading)
                            Text(choice.physicalRationale)
                                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12.0)
                        .apsisTactileControlChrome(theme: theme)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("apsis.optics.faultChoice.\(choice.id)")
                }
            }
            .padding(theme.layout.spacingMD)
            .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)

            // 直接数值参数提交修复控件
            directNumericRepairCard(fault: fault)
        }
    }

    private func faultResolutionFeedbackBanner(resolution: OpticsFaultResolutionResult) -> some View {
        let isSolved = resolution.isResolved
        return VStack(alignment: .leading, spacing: 6.0) {
            HStack(spacing: 6.0) {
                Image(systemName: isSolved ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 13.0, weight: .semibold))
                    .foregroundStyle(isSolved ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable)

                Text(isSolved ? "FAULT VERIFIED & REPAIRED" : "DIAGNOSTIC MISMATCH")
                    .apsisTextStyle(
                        .telemetryAxis,
                        color: isSolved ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable
                    )

                Spacer()
            }

            Text(resolution.feedbackMessage)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .overlay,
            showCornerTicks: false,
            accentBorderColor: isSolved ? theme.colors.semanticEmerald : theme.colors.semanticCoral
        )
        .accessibilityIdentifier("apsis.optics.faultResolutionBanner")
    }

    private func directNumericRepairCard(fault: OpticalFaultScenario) -> some View {
        let parameterTitle = formattedFaultParameterTitle(for: fault.faultParameterKey)
        let isBinaryFlag = abs(fault.nominalValue - fault.faultyValue) <= 1.0
            && (fault.nominalValue == 0.0 || fault.nominalValue == 1.0)
            && (fault.faultyValue == 0.0 || fault.faultyValue == 1.0)
        let minVal = min(fault.nominalValue, fault.faultyValue) - 5.0
        let maxVal = max(fault.nominalValue, fault.faultyValue) + 5.0

        return VStack(alignment: .leading, spacing: 8.0) {
            Text("DIRECT PARAMETER OVERRIDE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            if isBinaryFlag {
                Text(parameterTitle)
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8.0) {
                        binaryRepairChoiceButtons(fault: fault)
                    }
                    VStack(spacing: 8.0) {
                        binaryRepairChoiceButtons(fault: fault)
                    }
                }
            } else {
                DeltaVThrottleSlider(
                    title: parameterTitle,
                    value: $manualProposedValue,
                    range: minVal...maxVal,
                    step: abs(maxVal - minVal) > 20.0 ? 0.5 : 0.05,
                    unitSymbol: "",
                    negativePoleLabel: String(format: "%.1f", minVal),
                    positivePoleLabel: String(format: "%.1f", maxVal),
                    detentValue: fault.nominalValue,
                    decimalPlaces: 2,
                    showPlusSignForPositive: false
                )
            }

            Button {
                viewModel.scheduleParameterTask {
                    await viewModel.submitFaultRepair(
                        parameterKey: fault.faultParameterKey,
                        proposedValue: manualProposedValue
                    )
                }
            } label: {
                Text("Verify & Apply Parameter")
                    .apsisTextStyle(.controlLabel, color: theme.colors.onAccentInk)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.optics.submitNumericRepair")
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    @ViewBuilder
    private func binaryRepairChoiceButtons(fault: OpticalFaultScenario) -> some View {
        let choices: [(label: String, value: Double)] = [
            ("Nominal (Restored)", fault.nominalValue),
            ("Corrupted (Faulty)", fault.faultyValue)
        ]
        ForEach(choices, id: \.label) { item in
            let isSelected = abs(manualProposedValue - item.value) < 0.1
            Button {
                manualProposedValue = item.value
            } label: {
                Text(item.label)
                    .apsisTextStyle(
                        .controlLabel,
                        color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                        clampDynamicType: true
                    )
                    .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                            .fill(isSelected ? theme.colors.accentCyanReadable : theme.colors.surfacePrimary)
                            .overlay {
                                RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? theme.colors.accentCyan : theme.colors.borderHairline,
                                        lineWidth: theme.layout.hairlineWidth
                                    )
                            }
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func formattedFaultParameterTitle(for key: String) -> String {
        switch key {
        case "primary_conic_constant":
            return "Primary Conic Constant (K)"
        case "flint_orientation_reversed":
            return "Flint Lens Orientation"
        case "aperture_stop_radius_mm":
            return "Aperture Stop Radius (mm)"
        case "secondary_decenter_y_mm":
            return "Secondary Mirror Decenter Y (mm)"
        case "flint_corrector_enabled":
            return "N-F2 Flint Corrector State"
        case "sensor_back_focus_offset_mm":
            return "Sensor Back-Focus Offset (mm)"
        default:
            if key.hasSuffix("_mm") {
                let prefix = String(key.dropLast(3))
                    .split(separator: "_")
                    .map { $0.capitalized }
                    .joined(separator: " ")
                return "\(prefix) (mm)"
            }
            return key
                .split(separator: "_")
                .map { $0.capitalized }
                .joined(separator: " ")
        }
    }
}
