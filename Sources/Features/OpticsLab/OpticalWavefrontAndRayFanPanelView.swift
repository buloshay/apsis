import Foundation
import SwiftUI

/// 【职责说明】：渲染光学工程师级别的横向光线扇像差图（Ray Fan $\Delta y$ vs $P_y$）、出瞳波前差扇图（OPD Fan）与逐表面矢高弯度表。
/// 【设计模式】：专业工程诊断图表组（Ray Fan & Surface Geometry Diagnostics View）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯渲染解耦原则，光扇主光线定心与非球面矢高偏离曲线均通过 `OpticsLabViewModel` 消费预计算序列。
public struct OpticalWavefrontAndRayFanPanelView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    private let snapshot: OpticsWorkbenchSnapshot
    private let focalShiftPoints: [OpticsSpectralFocusPoint]

    /// 【业务意图】：构建光扇像差与表面矢高工程诊断面板。
    /// 【边界条件】：无特殊限制；直接读取视图模型门面预计算的横向光扇、色焦移点列与非球面矢高剖面。
    /// 【副作用说明】：无。
    public init(
        viewModel: OpticsLabViewModel,
        snapshot: OpticsWorkbenchSnapshot,
        focalShiftPoints: [OpticsSpectralFocusPoint] = []
    ) {
        self.viewModel = viewModel
        self.snapshot = snapshot
        self.focalShiftPoints = focalShiftPoints
    }

    /// 渲染横向光扇图、OPD 波前扇图与逐面矢高参数表。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: theme.layout.spacingSM) {
                    transverseRayFanCard
                    opdWavefrontFanCard
                }
                VStack(spacing: theme.layout.spacingMD) {
                    transverseRayFanCard
                    opdWavefrontFanCard
                }
            }

            surfaceGeometryAuditCard

            ChromaticFocalShiftCurveCard(
                snapshot: snapshot,
                focalShiftPoints: focalShiftPoints,
                diffractionDepthOfFocusMM: viewModel.diffractionDepthOfFocusMM(for: snapshot)
            )

            ConicProfileOpticalPathLabCard(viewModel: viewModel, snapshot: snapshot)
        }
    }

    // MARK: - 1. 横向光扇像差曲线图 (Transverse Ray Fan: dy vs Py)

    private var transverseRayFanCard: some View {
        let fanSeries = viewModel.rayFanSeries(for: snapshot)
        let maxErrUm = max(12.0, fanSeries.flatMap { $0.points.map { abs($0.deltaYMicrons) } }.max() ?? 20.0)

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("TRANSVERSE RAY FAN (dy vs Py)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Text(String(format: "Scale ±%.0f µm · Flat = Zero Aberration · S-Curve = Spherical", maxErrUm))
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    .monospacedDigit()
            }

            Canvas(rendersAsynchronously: false) { context, size in
                renderFanPlot(
                    in: &context,
                    size: size,
                    maxAbsValue: maxErrUm,
                    toleranceBandValue: snapshot.metrics.airyDiskRadiusMicrons,
                    series: fanSeries.map { entry in
                        (
                            color: OpticsGlassVisualDescriptor.spectralRayColor(forWavelengthNm: entry.wavelengthNm, in: theme),
                            points: entry.points.map { ($0.pupilY, $0.deltaYMicrons) }
                        )
                    },
                    footerLabel: "Pupil Py [-1 .. +1] · Dashed = Airy Radius"
                )
            }
            .apsisOpticsPlotCanvasFrame(height: 172.0, theme: theme)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - 2. 波前光程差扇图 (OPD Fan: W(Py) in waves)

    private var opdWavefrontFanCard: some View {
        let opdSamples = snapshot.wavefrontOPD.samples
            .filter { $0.normalizedPupil.x >= -0.001 && $0.normalizedPupil.x < 0.14 }
            .sorted { $0.normalizedPupil.y < $1.normalizedPupil.y }
        let maxWaves = max(0.35, opdSamples.map { abs($0.opdWaves) }.max() ?? 0.35)

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("WAVEFRONT OPD FAN (W vs Py)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Text(String(format: "Scale ±%.2f waves · Dashed Band = ±0.25 Rayleigh Limit", maxWaves))
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    .monospacedDigit()
            }

            Canvas(rendersAsynchronously: false) { context, size in
                renderFanPlot(
                    in: &context,
                    size: size,
                    maxAbsValue: maxWaves,
                    toleranceBandValue: 0.25,
                    series: [
                        (
                            color: theme.colors.accentCyan,
                            points: opdSamples.map { ($0.normalizedPupil.y, $0.opdWaves) }
                        )
                    ],
                    footerLabel: "Pupil Py [-1 .. +1] · Wavelength \(String(format: "%.0f nm", snapshot.wavefrontOPD.wavelengthNm))"
                )
            }
            .apsisOpticsPlotCanvasFrame(height: 172.0, theme: theme)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    // MARK: - 3. 逐表面几何矢高与透射能量核查表

    private var surfaceGeometryAuditCard: some View {
        let surfaces = snapshot.train.activeSurfaces

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("ACTIVE SURFACE GEOMETRY & SAGITTA")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    Text("Exact conic sagitta depth z(R_ap) computed at clear aperture rim")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                }
                Spacer()
                Text("\(surfaces.count) Surfaces")
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable)
            }

            VStack(spacing: 6.0) {
                ForEach(Array(surfaces.enumerated()), id: \.element.id) { idx, surface in
                    surfaceAuditRow(index: idx, surface: surface)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func surfaceAuditRow(index: Int, surface: OpticalSurface) -> some View {
        let rimSag = surface.sagittaMillimeters(atRadialHeightMM: surface.clearApertureRadiusMM)
        let sagText = rimSag.map { String(format: "%+.3f mm", $0) } ?? "Domain Err"
        let rText = surface.radiusOfCurvatureMM.isFinite
            ? String(format: "%+.1f mm", surface.radiusOfCurvatureMM)
            : "Inf (Flat)"
        let mediumDesc: String
        if surface.isReflective {
            mediumDesc = "Reflective Mirror"
        } else if surface.surfaceKind == .apertureStop {
            mediumDesc = "Aperture Baffle"
        } else {
            let left = surface.materialBefore.map { OpticsGlassVisualDescriptor.shortCode(for: $0) } ?? "Air"
            let right = surface.materialAfter.map { OpticsGlassVisualDescriptor.shortCode(for: $0) } ?? "Air"
            mediumDesc = "\(left) -> \(right)"
        }

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 8.0) {
                surfaceTitleGroup(index: index, surface: surface, mediumDesc: mediumDesc)
                Spacer()
                surfaceNumbersGroup(rText: rText, conic: surface.conicConstant, sagText: sagText)
            }

            VStack(alignment: .leading, spacing: 4.0) {
                surfaceTitleGroup(index: index, surface: surface, mediumDesc: mediumDesc)
                surfaceNumbersGroup(rText: rText, conic: surface.conicConstant, sagText: sagText)
            }
        }
        .padding(9.0)
        .background(theme.colors.surfacePrimary.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 8.0, style: .continuous))
    }

    private func surfaceTitleGroup(index: Int, surface: OpticalSurface, mediumDesc: String) -> some View {
        HStack(spacing: 7.0) {
            Text("S\(index + 1)")
                .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable)
                .frame(width: 24.0, alignment: .leading)
            VStack(alignment: .leading, spacing: 1.0) {
                Text(surface.label)
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                    .lineLimit(1)
                Text("\(mediumDesc) · Z \(String(format: "%.1f", surface.vertexZMillimeters)) mm")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    .monospacedDigit()
            }
        }
    }

    private func surfaceNumbersGroup(rText: String, conic: Double, sagText: String) -> some View {
        HStack(spacing: 10.0) {
            VStack(alignment: .trailing, spacing: 1.0) {
                Text("R: \(rText)")
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                Text(String(format: "K %.2f · Sag %@", conic, sagText))
                    .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable)
            }
            .monospacedDigit()
        }
    }

    // MARK: - 绘图矢量辅助器

    private func renderFanPlot(
        in context: inout GraphicsContext,
        size: CGSize,
        maxAbsValue: Double,
        toleranceBandValue: Double,
        series: [(color: Color, points: [(Double, Double)])],
        footerLabel: String
    ) {
        let insetL: CGFloat = 16.0
        let insetR: CGFloat = 16.0
        let insetT: CGFloat = 16.0
        let insetB: CGFloat = 24.0
        let plotW = max(20.0, size.width - insetL - insetR)
        let plotH = max(20.0, size.height - insetT - insetB)

        func mapPt(py: Double, val: Double) -> CGPoint {
            let tx = 0.5 + 0.5 * min(1.0, max(-1.0, py))
            let ty = 0.5 - 0.5 * min(1.15, max(-1.15, val / max(1e-6, maxAbsValue)))
            return CGPoint(x: insetL + CGFloat(tx) * plotW, y: insetT + CGFloat(ty) * plotH)
        }

        // 正交十字中心轴线 (Py = 0, Error = 0)
        var axes = Path()
        let zeroY = insetT + plotH * 0.5
        let zeroX = insetL + plotW * 0.5
        axes.move(to: CGPoint(x: insetL, y: zeroY))
        axes.addLine(to: CGPoint(x: insetL + plotW, y: zeroY))
        axes.move(to: CGPoint(x: zeroX, y: insetT))
        axes.addLine(to: CGPoint(x: zeroX, y: insetT + plotH))
        context.stroke(axes, with: .color(theme.colors.gridReticle), lineWidth: 0.9)

        // 绘制上下衍射容限虚线带（例如艾里半径或 ±lambda/4）
        if toleranceBandValue < maxAbsValue {
            for sign in [-1.0, 1.0] {
                let tolY = mapPt(py: 0.0, val: sign * toleranceBandValue).y
                var band = Path()
                band.move(to: CGPoint(x: insetL, y: tolY))
                band.addLine(to: CGPoint(x: insetL + plotW, y: tolY))
                context.stroke(
                    band,
                    with: .color(theme.colors.semanticEmerald.opacity(0.65)),
                    style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 3.0])
                )
            }
        }

        for entry in series where entry.points.count >= 2 {
            var line = Path()
            for (idx, pt) in entry.points.enumerated() {
                let mapped = mapPt(py: pt.0, val: pt.1)
                if idx == 0 {
                    line.move(to: mapped)
                } else {
                    line.addLine(to: mapped)
                }
            }
            context.stroke(line, with: .color(entry.color), lineWidth: 1.8)
        }

        let footer = Text(footerLabel)
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .foregroundColor(theme.colors.inkMuted)
        context.draw(footer, at: CGPoint(x: size.width * 0.5, y: size.height - 7.0), anchor: .bottom)
    }
}

/// 【职责说明】：渲染 `405 nm ~ 690 nm` 全可见光波段的轴向焦点位置 $\Delta z_{\mathrm{focus}}(\lambda)$ 并叠加衍射焦深容限带，直观揭露单透镜斜率、双合抛物二级光谱与 CaF2 三次平直复消色差曲线。
/// 【设计模式】：无状态光谱焦移绘图组件（Stateless Chromatic Focal Shift Plotter）。
/// 【设计原则】：遵循单一职责原则(SRP)与依赖倒置原则(DIP)，仅消费视图模型由门面预计算的色焦移曲线缓存。
public struct ChromaticFocalShiftCurveCard: View {
    @Environment(\.apsisTheme) private var theme

    private let snapshot: OpticsWorkbenchSnapshot
    private let focalShiftPoints: [OpticsSpectralFocusPoint]
    private let diffractionDepthOfFocusMM: Double

    /// 【业务意图】：构建可见光波段色散焦移曲线诊断卡。
    /// 【边界条件】：无特殊限制；传入空点列或无焦系统时自动安全渲染参考基准带。
    /// 【副作用说明】：纯视图渲染，不在 `body` 内执行物理光线追迹。
    public init(
        snapshot: OpticsWorkbenchSnapshot,
        focalShiftPoints: [OpticsSpectralFocusPoint] = [],
        diffractionDepthOfFocusMM: Double = 0.05
    ) {
        self.snapshot = snapshot
        self.focalShiftPoints = focalShiftPoints
        self.diffractionDepthOfFocusMM = diffractionDepthOfFocusMM
    }

    /// 渲染色散焦移曲线、衍射焦深绿带及 g/F/e/d/C 夫琅禾费定标线。
    public var body: some View {
        let samples = focalShiftPoints
        let dofHalfWidthMM = diffractionDepthOfFocusMM
        let maxShift = max(dofHalfWidthMM * 1.8, (samples.map { abs($0.focusShiftMM) }.max() ?? 0.2), 0.15)
        let fToCSpan = abs(snapshot.metrics.longitudinalChromaticAberrationMM)

        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    headerLabels(fToCSpan: fToCSpan, dofHalfWidthMM: dofHalfWidthMM)
                    Spacer()
                    correctionClassBadge(fToCSpan: fToCSpan, dofHalfWidthMM: dofHalfWidthMM)
                }
                VStack(alignment: .leading, spacing: 6.0) {
                    headerLabels(fToCSpan: fToCSpan, dofHalfWidthMM: dofHalfWidthMM)
                    correctionClassBadge(fToCSpan: fToCSpan, dofHalfWidthMM: dofHalfWidthMM)
                }
            }

            Canvas(rendersAsynchronously: false) { context, size in
                renderFocalShiftPlot(
                    in: &context,
                    size: size,
                    samples: samples,
                    maxAbsShiftMM: maxShift,
                    dofHalfWidthMM: dofHalfWidthMM
                )
            }
            .apsisOpticsPlotCanvasFrame(height: 176.0, theme: theme)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func headerLabels(fToCSpan: Double, dofHalfWidthMM: Double) -> some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("CHROMATIC FOCAL SHIFT (405 - 690 nm)")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
            Text(String(format: "F-C Span %.3f mm · Airy Depth of Focus ±%.3f mm", fToCSpan, dofHalfWidthMM))
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                .monospacedDigit()
        }
    }

    private func correctionClassBadge(fToCSpan: Double, dofHalfWidthMM: Double) -> some View {
        let label: String
        let tone: TelemetryTone
        if fToCSpan < 0.002 {
            label = "Mirror / Zero Color"
            tone = .emerald
        } else if fToCSpan <= dofHalfWidthMM * 2.2 {
            label = "Apochromatic Class"
            tone = .emerald
        } else if fToCSpan < 0.8 {
            label = "Achromatic Doublet"
            tone = .cyan
        } else {
            label = "Uncorrected Singlet"
            tone = .coral
        }
        let cols = tone.colorPair(in: theme)
        return Text(label)
            .apsisTextStyle(.badgeCounter, color: cols.readable, clampDynamicType: true)
            .padding(.horizontal, 8.0)
            .padding(.vertical, 4.0)
            .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
    }

    private func renderFocalShiftPlot(
        in context: inout GraphicsContext,
        size: CGSize,
        samples: [OpticsSpectralFocusPoint],
        maxAbsShiftMM: Double,
        dofHalfWidthMM: Double
    ) {
        let insetL: CGFloat = 34.0
        let insetR: CGFloat = 14.0
        let insetT: CGFloat = 16.0
        let insetB: CGFloat = 24.0
        let plotW = max(20.0, size.width - insetL - insetR)
        let plotH = max(20.0, size.height - insetT - insetB)

        let minLam = 405.0
        let maxLam = 690.0

        func mapPt(shiftMM: Double, lam: Double) -> CGPoint {
            let tx = 0.5 + 0.5 * min(1.05, max(-1.05, shiftMM / max(1e-6, maxAbsShiftMM)))
            let ty = 1.0 - (lam - minLam) / (maxLam - minLam)
            return CGPoint(x: insetL + CGFloat(tx) * plotW, y: insetT + CGFloat(ty) * plotH)
        }

        // 衍射焦深容限绿带（±2 lambda N^2）
        let bandLeftX = mapPt(shiftMM: -dofHalfWidthMM, lam: minLam).x
        let bandRightX = mapPt(shiftMM: dofHalfWidthMM, lam: minLam).x
        let dofRect = CGRect(x: bandLeftX, y: insetT, width: max(2.0, bandRightX - bandLeftX), height: plotH)
        context.fill(Path(dofRect), with: .color(theme.colors.semanticEmerald.opacity(0.14)))

        // 零焦移基准竖线
        let zeroX = insetL + plotW * 0.5
        var zeroAxis = Path()
        zeroAxis.move(to: CGPoint(x: zeroX, y: insetT))
        zeroAxis.addLine(to: CGPoint(x: zeroX, y: insetT + plotH))
        context.stroke(zeroAxis, with: .color(theme.colors.gridReticle), lineWidth: 1.0)

        // 绘制夫琅禾费谱线水平标尺
        let refLines: [(FraunhoferSpectralLine, Color)] = [
            (.gLine436, theme.colors.semanticViolet),
            (.fLine486, theme.colors.rayBlue),
            (.eLine546, theme.colors.rayGreen),
            (.cLine656, theme.colors.rayRed)
        ]
        for (line, color) in refLines {
            let y = mapPt(shiftMM: 0.0, lam: line.wavelengthNm).y
            var hLine = Path()
            hLine.move(to: CGPoint(x: insetL, y: y))
            hLine.addLine(to: CGPoint(x: insetL + plotW, y: y))
            context.stroke(
                hLine,
                with: .color(color.opacity(0.32)),
                style: StrokeStyle(lineWidth: 0.85, dash: [3.0, 3.0])
            )
            let lbl = Text(line.symbol)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            context.draw(lbl, at: CGPoint(x: insetL - 6.0, y: y), anchor: .trailing)
        }

        if samples.count >= 2 {
            var curve = Path()
            for (idx, pt) in samples.enumerated() {
                let mapped = mapPt(shiftMM: pt.focusShiftMM, lam: pt.wavelengthNm)
                if idx == 0 {
                    curve.move(to: mapped)
                } else {
                    curve.addLine(to: mapped)
                }
            }
            context.stroke(curve, with: .color(theme.colors.accentCyan), lineWidth: 2.2)

            for pt in samples {
                let mapped = mapPt(shiftMM: pt.focusShiftMM, lam: pt.wavelengthNm)
                let col = OpticsGlassVisualDescriptor.spectralRayColor(forWavelengthNm: pt.wavelengthNm, in: theme)
                context.fill(
                    Path(ellipseIn: CGRect(x: mapped.x - 3.0, y: mapped.y - 3.0, width: 6.0, height: 6.0)),
                    with: .color(col)
                )
            }
        }

        let footer = Text(String(format: "Axial Focus Shift Δz [±%.2f mm] · Shaded = Airy DOF", maxAbsShiftMM))
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .foregroundColor(theme.colors.inkMuted)
        context.draw(footer, at: CGPoint(x: size.width * 0.5, y: size.height - 7.0), anchor: .bottom)
    }
}

/// 【职责说明】：对比球面（K=0）、椭球（K=-0.5）、抛物面（K=-1）与双曲面（K=-1.5）从中心到边缘的微米级矢高偏离 $\Delta z_{\mathrm{sag}}(r)$，揭示 OPT-04 哈勃 2.2 微米修形深度物理实质。
/// 【设计模式】：二次曲面矢高物理教学实验卡（Conic Sagitta Deviation Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与门面计算隔离原则，矢高剖面由 `OpticsLabViewModel` 委托门面求值。
public struct ConicProfileOpticalPathLabCard: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    private let snapshot: OpticsWorkbenchSnapshot

    /// 【业务意图】：构建非球面微米级修形矢高对比实验卡。
    /// 【边界条件】：自动取当前系统主光学面口径与曲率半径委托门面计算真实微米级 $\Delta z_{\mathrm{sag}}$。
    /// 【副作用说明】：无。
    public init(viewModel: OpticsLabViewModel, snapshot: OpticsWorkbenchSnapshot) {
        self.viewModel = viewModel
        self.snapshot = snapshot
    }

    /// 渲染不同圆锥常数相对标准球面的矢高偏离曲线及边缘微米偏差定量读数。
    public var body: some View {
        let primarySurface = snapshot.train.elements
            .first(where: { $0.role == .primaryMirror || $0.role == .objectiveLens })?
            .frontSurface
        let apertureR = primarySurface?.clearApertureRadiusMM ?? 75.0
        let activeK = primarySurface?.conicConstant ?? -1.0
        let sagittaProfiles = viewModel.cachedConicSagittaProfiles ?? (
            maxMagnitudeMicrons: 1.0,
            rimDeltaMicrons: 0.0,
            series: []
        )

        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("CONIC ASPHERICITY DEVIATION VS SPHERE (µm)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Text(String(format: "Rim sagitta departure at r = %.0f mm (K = %.2f): %+.2f µm", apertureR, activeK, sagittaProfiles.rimDeltaMicrons))
                    .apsisTextStyle(.captionMeta, color: theme.colors.accentGoldReadable)
                    .monospacedDigit()
            }

            Canvas(rendersAsynchronously: false) { context, size in
                renderConicDeviationPlot(
                    in: &context,
                    size: size,
                    apertureR: apertureR,
                    maxMagUm: sagittaProfiles.maxMagnitudeMicrons,
                    series: sagittaProfiles.series
                )
            }
            .apsisOpticsPlotCanvasFrame(height: 158.0, theme: theme)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func renderConicDeviationPlot(
        in context: inout GraphicsContext,
        size: CGSize,
        apertureR: Double,
        maxMagUm: Double,
        series: [OpticsSagittaCurveSeries]
    ) {
        let insetL: CGFloat = 16.0
        let insetR: CGFloat = 16.0
        let insetT: CGFloat = 16.0
        let insetB: CGFloat = 24.0
        let plotW = max(20.0, size.width - insetL - insetR)
        let plotH = max(20.0, size.height - insetT - insetB)

        func mapPt(rFrac: Double, deltaUm: Double) -> CGPoint {
            let tx = 0.5 + 0.5 * rFrac
            let ty = 0.5 - 0.5 * min(1.05, max(-1.05, deltaUm / (maxMagUm * 1.1)))
            return CGPoint(x: insetL + CGFloat(tx) * plotW, y: insetT + CGFloat(ty) * plotH)
        }

        // 零线（球面基准）
        var centerAxis = Path()
        centerAxis.move(to: CGPoint(x: insetL, y: insetT + plotH * 0.5))
        centerAxis.addLine(to: CGPoint(x: insetL + plotW, y: insetT + plotH * 0.5))
        context.stroke(centerAxis, with: .color(theme.colors.gridReticle), lineWidth: 0.9)

        for entry in series where entry.points.count >= 2 {
            var path = Path()
            for (idx, ptSample) in entry.points.enumerated() {
                let pt = mapPt(rFrac: ptSample.wavelengthNm, deltaUm: ptSample.focusShiftMM)
                if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            let isCustom = entry.label == "Active K"
            let strokeColor: Color
            if isCustom {
                strokeColor = theme.colors.accentGold
            } else if abs(entry.conicConstantK) < 0.05 {
                strokeColor = theme.colors.inkMuted
            } else if abs(entry.conicConstantK + 1.0) < 0.05 {
                strokeColor = theme.colors.semanticEmerald
            } else {
                strokeColor = theme.colors.semanticViolet
            }
            context.stroke(
                path,
                with: .color(strokeColor),
                style: StrokeStyle(
                    lineWidth: isCustom ? 2.4 : 1.3,
                    dash: entry.conicConstantK == 0.0 && !isCustom ? [4.0, 3.0] : []
                )
            )
        }

        let footer = Text(String(format: "Radial Aperture [-%.0f .. +%.0f mm] · Max Δz ±%.1f µm", apertureR, apertureR, maxMagUm))
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .foregroundColor(theme.colors.inkMuted)
        context.draw(footer, at: CGPoint(x: size.width * 0.5, y: size.height - 7.0), anchor: .bottom)
    }
}
