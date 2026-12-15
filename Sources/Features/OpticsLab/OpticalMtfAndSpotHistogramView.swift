import Foundation
import SwiftUI

/// 【职责说明】：渲染望远镜衍射与实测调制传递函数（MTF 对比度传递曲线）、径向包围能量分布（Encircled Energy）及费马光程追迹明细表。
/// 【设计模式】：纯渲染光学分析视图（MTF & Encircled Energy View）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯渲染隔离原则，所有 MTF 与 EEF 积分曲线均委托 `OpticsLabViewModel` 门面求解。
public struct OpticalMtfAndSpotHistogramView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OpticsLabViewModel
    private let snapshot: OpticsWorkbenchSnapshot
    @State private var selectedRayWavelengthNm: Double?

    /// 【业务意图】：构建光学系统调制传递函数、包围能量与光程检验面板。
    /// 【边界条件】：无特殊限制；无样本光线时优雅展示空状态提示。
    /// 【副作用说明】：切换光线表筛选波段更新局部状态 `selectedRayWavelengthNm`。
    public init(viewModel: OpticsLabViewModel, snapshot: OpticsWorkbenchSnapshot) {
        self.viewModel = viewModel
        self.snapshot = snapshot
    }

    /// 渲染 MTF 对比度曲线、径向包围能量曲线及单条光线光程明细卡。
    public var body: some View {
        let radii = viewModel.cachedSortedSpotRadii
        let airyR = max(0.5, snapshot.metrics.airyDiskRadiusMicrons)
        let maxPlotR = viewModel.cachedMaxSpotPlotRadiusUm

        VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            if let mtfAndEEF = viewModel.cachedDiffractionMTFAndEEF {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: theme.layout.spacingSM) {
                        modulationTransferFunctionCard(
                            mtfSamples: mtfAndEEF.mtfSamples,
                            cutoffFreqLpPerMM: mtfAndEEF.diffractionCutoffLpPerMM
                        )
                        encircledEnergyFractionCard(
                            eefSamples: mtfAndEEF.eefSamples,
                            sortedSpotRadii: radii,
                            airyRadiusUm: airyR,
                            maxPlotR: maxPlotR
                        )
                    }
                    VStack(spacing: theme.layout.spacingMD) {
                        modulationTransferFunctionCard(
                            mtfSamples: mtfAndEEF.mtfSamples,
                            cutoffFreqLpPerMM: mtfAndEEF.diffractionCutoffLpPerMM
                        )
                        encircledEnergyFractionCard(
                            eefSamples: mtfAndEEF.eefSamples,
                            sortedSpotRadii: radii,
                            airyRadiusUm: airyR,
                            maxPlotR: maxPlotR
                        )
                    }
                }
            }

            rayBundleOpticalPathAuditCard

            if let comparison = viewModel.cachedApertureBucketComparison {
                TelescopeApertureBucketComparisonCard(comparison: comparison)
            }
        }
    }

    // MARK: - 1. 调制传递函数 MTF 曲线（理想无遮拦衍射 vs 中心遮拦衍射 vs 实测像差调制）

    private func modulationTransferFunctionCard(
        mtfSamples: [OpticsDiffractionMTFAndEEFResult.MTFSample],
        cutoffFreqLpPerMM: Double
    ) -> some View {
        let obsRatio = snapshot.paraxialSummary.centralObstructionRatio

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("MODULATION TRANSFER (MTF)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Text(String(format: "Diffraction Cutoff %.0f lp/mm · Strehl %.2f · Obs %.0f%%", cutoffFreqLpPerMM, snapshot.metrics.strehlRatioEstimate, obsRatio * 100.0))
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    .monospacedDigit()
            }

            Canvas(rendersAsynchronously: false) { context, size in
                renderMtfCurves(
                    in: &context,
                    size: size,
                    obstructionRatio: obsRatio,
                    cutoffLpPerMM: cutoffFreqLpPerMM,
                    mtfSamples: mtfSamples
                )
            }
            .apsisOpticsPlotCanvasFrame(height: 174.0, theme: theme)

            HStack(spacing: 10.0) {
                mtfLegendChip(color: theme.colors.accentGold, title: "0% Diff Limit", dashed: true)
                if obsRatio > 0.05 {
                    mtfLegendChip(color: theme.colors.semanticViolet, title: "Obs Diff", dashed: true)
                }
                mtfLegendChip(color: theme.colors.accentCyan, title: "Actual System", dashed: false)
                Spacer()
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func mtfLegendChip(color: Color, title: String, dashed: Bool) -> some View {
        HStack(spacing: 4.0) {
            if dashed {
                Rectangle()
                    .stroke(color, style: StrokeStyle(lineWidth: 1.5, dash: [3.0, 2.0]))
                    .frame(width: 12.0, height: 2.0)
            } else {
                Circle().fill(color).frame(width: 6.0, height: 6.0)
            }
            Text(title)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary, clampDynamicType: true)
        }
    }

    private func renderMtfCurves(
        in context: inout GraphicsContext,
        size: CGSize,
        obstructionRatio: Double,
        cutoffLpPerMM: Double,
        mtfSamples: [OpticsDiffractionMTFAndEEFResult.MTFSample]
    ) {
        let insetL: CGFloat = 32.0
        let insetR: CGFloat = 14.0
        let insetT: CGFloat = 14.0
        let insetB: CGFloat = 24.0
        let w = max(20.0, size.width - insetL - insetR)
        let h = max(20.0, size.height - insetT - insetB)

        func mapPt(nuNorm: Double, mtf: Double) -> CGPoint {
            let x = insetL + CGFloat(min(1.0, max(0.0, nuNorm))) * w
            let y = insetT + CGFloat(1.0 - min(1.0, max(0.0, mtf))) * h
            return CGPoint(x: x, y: y)
        }

        // 参考网格线（0.25, 0.50, 0.75, 1.0）
        for level in [0.0, 0.25, 0.50, 0.75, 1.0] {
            let y = mapPt(nuNorm: 0.0, mtf: level).y
            var line = Path()
            line.move(to: CGPoint(x: insetL, y: y))
            line.addLine(to: CGPoint(x: insetL + w, y: y))
            context.stroke(line, with: .color(theme.colors.gridReticle.opacity(0.45)), lineWidth: 0.7)
            if level > 0.0 && level < 1.0 {
                let txt = Text(String(format: "%.0f%%", level * 100.0))
                    .font(.system(size: 8.0, weight: .medium, design: .monospaced))
                    .foregroundColor(theme.colors.inkMuted)
                context.draw(txt, at: CGPoint(x: insetL - 4.0, y: y), anchor: .trailing)
            }
        }

        var idealPath = Path()
        var obstructedDiffPath = Path()
        var actualPath = Path()

        for (idx, sample) in mtfSamples.enumerated() {
            let pIdeal = mapPt(nuNorm: sample.normalizedFrequency, mtf: sample.idealCircularMTF)
            let pObs = mapPt(nuNorm: sample.normalizedFrequency, mtf: sample.obstructedDiffractionMTF)
            let pActual = mapPt(nuNorm: sample.normalizedFrequency, mtf: sample.systemActualMTF)

            if idx == 0 {
                idealPath.move(to: pIdeal)
                obstructedDiffPath.move(to: pObs)
                actualPath.move(to: pActual)
            } else {
                idealPath.addLine(to: pIdeal)
                obstructedDiffPath.addLine(to: pObs)
                actualPath.addLine(to: pActual)
            }
        }

        context.stroke(
            idealPath,
            with: .color(theme.colors.accentGold.opacity(0.72)),
            style: StrokeStyle(lineWidth: 1.3, dash: [4.0, 3.0])
        )
        if obstructionRatio > 0.05 {
            context.stroke(
                obstructedDiffPath,
                with: .color(theme.colors.semanticViolet.opacity(0.82)),
                style: StrokeStyle(lineWidth: 1.4, dash: [3.0, 2.0])
            )
        }
        context.stroke(actualPath, with: .color(theme.colors.accentCyan), lineWidth: 2.2)

        let footer = Text(String(format: "Spatial Frequency [0 .. %.0f lp/mm]", cutoffLpPerMM))
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .foregroundColor(theme.colors.inkMuted)
        context.draw(footer, at: CGPoint(x: size.width * 0.5, y: size.height - 7.0), anchor: .bottom)
    }

    // MARK: - 2. 径向包围能量比例曲线 (Encircled Energy Fraction)

    private func encircledEnergyFractionCard(
        eefSamples: [OpticsDiffractionMTFAndEEFResult.EEFPoint],
        sortedSpotRadii: [Double],
        airyRadiusUm: Double,
        maxPlotR: Double
    ) -> some View {
        let r80 = sortedSpotRadii.isEmpty
            ? 0.0
            : sortedSpotRadii[min(sortedSpotRadii.count - 1, Int(Double(sortedSpotRadii.count - 1) * 0.80))]
        let insideAiryPct: Double = sortedSpotRadii.isEmpty
            ? 0.0
            : (Double(sortedSpotRadii.filter { $0 <= airyRadiusUm }.count) / Double(sortedSpotRadii.count)) * 100.0

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("ENCIRCLED ENERGY FRACTION")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                Text(String(format: "80%% Energy R80 = %.1f µm · Inside Airy %.0f%%", r80, insideAiryPct))
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    .monospacedDigit()
            }

            Canvas(rendersAsynchronously: false) { context, size in
                renderEncircledEnergyPlot(
                    in: &context,
                    size: size,
                    eefSamples: eefSamples,
                    hasSpotSamples: !sortedSpotRadii.isEmpty,
                    maxRadiusUm: maxPlotR,
                    airyRadiusUm: airyRadiusUm,
                    r80Um: r80
                )
            }
            .apsisOpticsPlotCanvasFrame(height: 174.0, theme: theme)

            HStack(spacing: 10.0) {
                mtfLegendChip(color: theme.colors.semanticEmerald, title: "Geometric EEF", dashed: false)
                mtfLegendChip(color: theme.colors.accentGold, title: "Airy Diffraction", dashed: true)
                Spacer()
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func renderEncircledEnergyPlot(
        in context: inout GraphicsContext,
        size: CGSize,
        eefSamples: [OpticsDiffractionMTFAndEEFResult.EEFPoint],
        hasSpotSamples: Bool,
        maxRadiusUm: Double,
        airyRadiusUm: Double,
        r80Um: Double
    ) {
        let insetL: CGFloat = 32.0
        let insetR: CGFloat = 14.0
        let insetT: CGFloat = 14.0
        let insetB: CGFloat = 24.0
        let w = max(20.0, size.width - insetL - insetR)
        let h = max(20.0, size.height - insetT - insetB)

        func mapPt(rUm: Double, frac: Double) -> CGPoint {
            let x = insetL + CGFloat(min(1.0, max(0.0, rUm / max(1e-4, maxRadiusUm)))) * w
            let y = insetT + CGFloat(1.0 - min(1.0, max(0.0, frac))) * h
            return CGPoint(x: x, y: y)
        }

        // 80% 能量参考横线与第一暗环艾里半径竖线
        let y80 = mapPt(rUm: 0.0, frac: 0.80).y
        var line80 = Path()
        line80.move(to: CGPoint(x: insetL, y: y80))
        line80.addLine(to: CGPoint(x: insetL + w, y: y80))
        context.stroke(line80, with: .color(theme.colors.gridReticle), style: StrokeStyle(lineWidth: 0.9, dash: [3.0, 3.0]))

        let airyX = mapPt(rUm: airyRadiusUm, frac: 0.0).x
        var airyLine = Path()
        airyLine.move(to: CGPoint(x: airyX, y: insetT))
        airyLine.addLine(to: CGPoint(x: airyX, y: insetT + h))
        context.stroke(airyLine, with: .color(theme.colors.accentCyan.opacity(0.65)), style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 3.0]))

        // 绘制由领域门面预积分的理想艾里斑包围能量曲线
        if !eefSamples.isEmpty && snapshot.airyProfile.count >= 2 {
            var airyEEFPath = Path()
            for (idx, pt) in eefSamples.enumerated() {
                let mapped = mapPt(rUm: pt.radiusMicrons, frac: pt.idealAiryEEF)
                if idx == 0 { airyEEFPath.move(to: mapped) } else { airyEEFPath.addLine(to: mapped) }
            }
            context.stroke(
                airyEEFPath,
                with: .color(theme.colors.accentGold.opacity(0.85)),
                style: StrokeStyle(lineWidth: 1.4, dash: [4.0, 3.0])
            )
        }

        // 绘制实测点列图样本累积分布曲线
        if hasSpotSamples && !eefSamples.isEmpty {
            var geoPath = Path()
            var geoFill = Path()
            for (idx, pt) in eefSamples.enumerated() {
                let mapped = mapPt(rUm: pt.radiusMicrons, frac: pt.geometricSpotEEF)
                if idx == 0 {
                    geoPath.move(to: mapped)
                    geoFill.move(to: CGPoint(x: mapped.x, y: insetT + h))
                    geoFill.addLine(to: mapped)
                } else {
                    geoPath.addLine(to: mapped)
                    geoFill.addLine(to: mapped)
                }
            }
            geoFill.addLine(to: CGPoint(x: insetL + w, y: insetT + h))
            geoFill.closeSubpath()

            context.fill(geoFill, with: .color(theme.colors.semanticEmerald.opacity(0.18)))
            context.stroke(geoPath, with: .color(theme.colors.semanticEmerald), lineWidth: 2.1)
        }

        let footer = Text(String(format: "Spot Radius [0 .. %.0f µm] · R80 = %.1f µm", maxRadiusUm, r80Um))
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .foregroundColor(theme.colors.inkMuted)
        context.draw(footer, at: CGPoint(x: size.width * 0.5, y: size.height - 7.0), anchor: .bottom)
    }

    // MARK: - 3. 子午光线束费马光程 (OPL) 与渐晕拦截逐条核查表

    private var rayBundleOpticalPathAuditCard: some View {
        let wavelengths = snapshot.meridionalTracesByWavelength.keys.sorted()
        let activeWave = selectedRayWavelengthNm ?? snapshot.train.primaryWavelengthNm
        let traces = snapshot.meridionalTracesByWavelength.min {
            abs($0.key - activeWave) < abs($1.key - activeWave)
        }?.value ?? []

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    oplHeaderText
                    Spacer()
                    wavelengthChipBar(wavelengths: wavelengths, activeWave: activeWave)
                }
                VStack(alignment: .leading, spacing: 6.0) {
                    oplHeaderText
                    ScrollView(.horizontal, showsIndicators: false) {
                        wavelengthChipBar(wavelengths: wavelengths, activeWave: activeWave)
                    }
                }
            }

            VStack(spacing: 5.0) {
                ForEach(Array(traces.enumerated()), id: \.element.id) { idx, trace in
                    rayTraceAuditRow(index: idx, trace: trace)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private var oplHeaderText: some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("FERMAT OPTICAL PATH LENGTH (OPL) TRACE LOG")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
            Text("Equal OPL across pupil zones signifies zero wavefront error (Fermat's Principle)")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
        }
    }

    private func wavelengthChipBar(wavelengths: [Double], activeWave: Double) -> some View {
        HStack(spacing: 5.0) {
            ForEach(wavelengths, id: \.self) { lam in
                let isSelected = abs(lam - activeWave) < 2.0
                let tint = OpticsGlassVisualDescriptor.spectralRayColor(forWavelengthNm: lam, in: theme)
                Button {
                    selectedRayWavelengthNm = lam
                } label: {
                    Text(String(format: "%.0f nm", lam))
                        .apsisTextStyle(
                            .badgeCounter,
                            color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                            clampDynamicType: true
                        )
                        .apsisOpticsSelectablePillChrome(isSelected: isSelected, accentColor: tint, theme: theme)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func rayTraceAuditRow(index: Int, trace: RayPathTrace) -> some View {
        let py = trace.initialSpec.normalizedPupilCoordinate.y
        let hitText: String
        let statusTone: TelemetryTone
        if trace.terminatedByTotalInternalReflection {
            hitText = "TIR Blocked"
            statusTone = .coral
        } else if trace.vignettedAtSurfaceID != nil {
            hitText = "Vignetted"
            statusTone = .gold
        } else if let hit = trace.finalSensorIntersectionMM {
            hitText = String(format: "y %+.3f mm", hit.y)
            statusTone = .emerald
        } else {
            hitText = "Missed"
            statusTone = .coral
        }
        let cols = statusTone.colorPair(in: theme)

        return HStack(spacing: 8.0) {
            Text("R\(index + 1)")
                .apsisTextStyle(.badgeCounter, color: theme.colors.inkMuted)
                .frame(width: 26.0, alignment: .leading)

            Text(String(format: "Py %+.2f", py))
                .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                .monospacedDigit()

            Spacer()

            Text(String(format: "OPL %.2f mm", trace.opticalPathLengthMM))
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .monospacedDigit()

            Text(hitText)
                .apsisTextStyle(.badgeCounter, color: cols.readable, clampDynamicType: true)
                .frame(width: 84.0, alignment: .trailing)
                .monospacedDigit()
        }
        .padding(.horizontal, 10.0)
        .padding(.vertical, 6.0)
        .background(theme.colors.surfacePrimary.opacity(0.60))
        .clipShape(RoundedRectangle(cornerRadius: 8.0, style: .continuous))
    }
}

/// 【职责说明】：渲染望远镜口径平方集光桶（$D^2$ Photon Bucket）可视化对比卡，定量比对当前口径与入门 60 mm 管径、150 mm 牛顿、200 mm 杜布森及 7 mm 暗适应人眼的通光面积与极限星等增益。
/// 【设计模式】：口径尺度律对比组件（Aperture Scaling Law Comparison Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯数学天文物理呈现规范（呼应 OPT-06）。
public struct TelescopeApertureBucketComparisonCard: View {
    @Environment(\.apsisTheme) private var theme

    private let comparison: OpticsApertureBucketComparison

    /// 【业务意图】：构建口径集光面积平方缩放定量对比卡片，消费门面预计算的通光面积与极限指标。
    /// 【边界条件】：自动扣除当前系统的中心副镜遮拦面积比例以呈现真实有效集光力。
    /// 【副作用说明】：无。
    public init(comparison: OpticsApertureBucketComparison) {
        self.comparison = comparison
    }

    /// 渲染同心口径面积对比圆盘及集光倍数、极限星等定量条形图。
    public var body: some View {
        let rows = comparison.rows

        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    apertureHeader(
                        activeD: comparison.activeDiameterMM,
                        relativeVs60: comparison.relativeVs60mmMultiplier,
                        maxUsefulMag: comparison.maximumUsefulMagnification
                    )
                    Spacer()
                    limitingMagBadge(mag: comparison.theoreticalLimitingMagnitude)
                }
                VStack(alignment: .leading, spacing: 6.0) {
                    apertureHeader(
                        activeD: comparison.activeDiameterMM,
                        relativeVs60: comparison.relativeVs60mmMultiplier,
                        maxUsefulMag: comparison.maximumUsefulMagnification
                    )
                    limitingMagBadge(mag: comparison.theoreticalLimitingMagnitude)
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: theme.layout.spacingMD) {
                    concentricPupilAreaCanvas(rows: rows)
                    benchmarkAreaBars(rows: rows)
                }
                VStack(spacing: theme.layout.spacingSM) {
                    concentricPupilAreaCanvas(rows: rows)
                    benchmarkAreaBars(rows: rows)
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func apertureHeader(activeD: Double, relativeVs60: Double, maxUsefulMag: Double) -> some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("APERTURE PHOTON BUCKET (AREA ∝ D^2)")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
            Text(String(format: "%.0f mm catches %.2fx photons vs 60 mm · Max Useful Mag %.0fx", activeD, relativeVs60, maxUsefulMag))
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                .monospacedDigit()
        }
    }

    private func limitingMagBadge(mag: Double) -> some View {
        Text(String(format: "Limit %.1f mag", mag))
            .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
            .padding(.horizontal, 9.0)
            .padding(.vertical, 5.0)
            .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
    }

    private func concentricPupilAreaCanvas(rows: [OpticsApertureBucketRow]) -> some View {
        let maxDiameter = max(200.0, rows.map(\.diameterMM).max() ?? 200.0)

        return Canvas(rendersAsynchronously: false) { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let maxRadiusPt = min(size.width, size.height) * 0.44

            for row in rows.sorted(by: { $0.diameterMM > $1.diameterMM }) {
                let rPt = max(3.0, maxRadiusPt * CGFloat(row.diameterMM / maxDiameter))
                let rect = CGRect(x: center.x - rPt, y: center.y - rPt, width: rPt * 2.0, height: rPt * 2.0)
                let col: Color = row.isActiveSystem
                    ? theme.colors.accentCyan
                    : (row.id == "eye" ? theme.colors.accentGold : theme.colors.inkMuted)

                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(col.opacity(row.isActiveSystem ? 0.24 : 0.08))
                )
                context.stroke(
                    Path(ellipseIn: rect),
                    with: .color(col.opacity(row.isActiveSystem ? 0.96 : 0.55)),
                    style: StrokeStyle(lineWidth: row.isActiveSystem ? 2.0 : 1.0, dash: row.isActiveSystem ? [] : [3.0, 3.0])
                )

                if row.isActiveSystem && row.obstructionRatio > 0.04 {
                    let obsR = rPt * CGFloat(row.obstructionRatio)
                    let obsRect = CGRect(x: center.x - obsR, y: center.y - obsR, width: obsR * 2.0, height: obsR * 2.0)
                    context.fill(Path(ellipseIn: obsRect), with: .color(theme.colors.canvasVoid))
                    context.stroke(Path(ellipseIn: obsRect), with: .color(theme.colors.accentGold), lineWidth: 1.2)
                }
            }
        }
        .frame(width: 148.0, height: 148.0)
        .background(theme.colors.canvasVoid)
        .clipShape(RoundedRectangle(cornerRadius: 10.0, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10.0, style: .continuous)
                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
        }
    }

    private func benchmarkAreaBars(rows: [OpticsApertureBucketRow]) -> some View {
        let maxArea = max(10.0, rows.map(\.effectiveCollectingAreaCm2).max() ?? 300.0)

        return VStack(alignment: .leading, spacing: 8.0) {
            ForEach(rows) { row in
                let areaCm2 = row.effectiveCollectingAreaCm2
                let fraction = min(1.0, max(0.02, areaCm2 / maxArea))
                let barColor = row.isActiveSystem ? theme.colors.accentCyan : theme.colors.inkMuted

                VStack(alignment: .leading, spacing: 3.0) {
                    HStack {
                        Text(row.label)
                            .apsisTextStyle(
                                .captionMeta,
                                color: row.isActiveSystem ? theme.colors.accentCyanReadable : theme.colors.inkSecondary,
                                clampDynamicType: true
                            )
                            .lineLimit(1)
                        Spacer()
                        Text(String(format: "%.1f cm²", areaCm2))
                            .apsisTextStyle(.badgeCounter, color: theme.colors.inkPrimary, clampDynamicType: true)
                            .monospacedDigit()
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule(style: .continuous)
                                .fill(theme.colors.surfacePrimary)
                            Capsule(style: .continuous)
                                .fill(barColor.opacity(row.isActiveSystem ? 0.90 : 0.45))
                                .frame(width: max(4.0, geo.size.width * CGFloat(fraction)))
                        }
                    }
                    .frame(height: 6.0)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}
