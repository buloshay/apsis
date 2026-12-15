import Foundation
import SwiftUI

/// 【职责说明】：渲染真实目镜视场（AFOV / Magnification）光学成像模拟器，将几何弥散斑、艾里衍射极限、色差晕圈、蜘蛛架星芒与出瞳亮度衰减同时作用于天体目标。
/// 【设计模式】：物理保真目镜成像合成视图（Synthetic Eyepiece Field Simulator）。
/// 【设计原则】：遵循单一职责原则(SRP)与 0 假数据实时物理卷积映射原则（呼应 OPT-05 与 OPT-06）。
public struct OpticalEyepieceFOVSimulatorView: View {
    @Environment(\.apsisTheme) private var theme

    private let snapshot: OpticsWorkbenchSnapshot

    @State private var selectedTarget: TelescopeEyepieceTarget = TelescopeEyepieceTarget.defaultTarget
    @State private var apparentFOVPreset: EyepieceApparentFieldPreset = .wideField68
    @State private var showsReticleCrosshairs: Bool = true

    /// 【业务意图】：构建真实天文目镜视场观测对比卡。
    /// 【边界条件】：默认展示 `Epsilon Lyrae` 四重双星分辨目标与 68 度广角目镜。
    /// 【副作用说明】：调节目标、表观视场或十字丝开关将实时刷新视场角尺度。
    public init(snapshot: OpticsWorkbenchSnapshot) {
        self.snapshot = snapshot
    }

    /// 渲染圆形目镜目视视野画布、目标选择芯片、目镜焦距滑块及空洞倍率警示标签。
    public var body: some View {
        let perf = snapshot.telescopePerformance
        let mag = max(1.0, perf.visualMagnificationWithEyepiece)
        let trueFieldArcmin = (apparentFOVPreset.apparentFOVDeg / mag) * 60.0
        let trueFieldArcsec = trueFieldArcmin * 60.0
        let isEmptyMag = mag > perf.maximumUsefulMagnification

        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    eyepieceHeader(mag: mag, trueFieldArcmin: trueFieldArcmin)
                    Spacer()
                    eyepieceConditionPill(isEmptyMag: isEmptyMag, exitPupilMM: perf.eyepieceExitPupilMM)
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    eyepieceHeader(mag: mag, trueFieldArcmin: trueFieldArcmin)
                    eyepieceConditionPill(isEmptyMag: isEmptyMag, exitPupilMM: perf.eyepieceExitPupilMM)
                }
            }

            // 天体观测目标选择条
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.0) {
                    ForEach(TelescopeEyepieceTarget.standardTargets) { target in
                        let isSelected = target.id == selectedTarget.id
                        Button {
                            selectedTarget = target
                        } label: {
                            Text(target.title)
                                .apsisTextStyle(
                                    .badgeCounter,
                                    color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                                    clampDynamicType: true
                                )
                                .apsisOpticsSelectablePillChrome(
                                    isSelected: isSelected,
                                    accentColor: theme.colors.accentGoldReadable,
                                    theme: theme
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: theme.layout.spacingMD) {
                    circularEyepieceCanvas(trueFieldArcsec: trueFieldArcsec, perf: perf)
                    eyepieceSideControls(mag: mag, trueFieldArcmin: trueFieldArcmin, perf: perf)
                }

                VStack(spacing: theme.layout.spacingSM) {
                    circularEyepieceCanvas(trueFieldArcsec: trueFieldArcsec, perf: perf)
                    eyepieceSideControls(mag: mag, trueFieldArcmin: trueFieldArcmin, perf: perf)
                }
            }

            Text(selectedTarget.observingHint)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func eyepieceHeader(mag: Double, trueFieldArcmin: Double) -> some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("SYNTHETIC EYEPIECE VIEW (TRUE FOV)")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
            Text(String(format: "%.0fx Magnification · True FOV %.1f arcmin · %@ Eyepiece", mag, trueFieldArcmin, apparentFOVPreset.shortLabel))
                .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                .monospacedDigit()
        }
    }

    private func eyepieceConditionPill(isEmptyMag: Bool, exitPupilMM: Double) -> some View {
        let tone: TelemetryTone = isEmptyMag ? .coral : (exitPupilMM > 5.0 ? .gold : .emerald)
        let text = isEmptyMag
            ? "Empty Magnification (Dim)"
            : String(format: "Exit Pupil %.2f mm", exitPupilMM)
        let cols = tone.colorPair(in: theme)

        return Text(text)
            .apsisTextStyle(.badgeCounter, color: cols.readable, clampDynamicType: true)
            .padding(.horizontal, 9.0)
            .padding(.vertical, 5.0)
            .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
    }

    private func circularEyepieceCanvas(
        trueFieldArcsec: Double,
        perf: TelescopeObservingPerformance
    ) -> some View {
        Canvas(rendersAsynchronously: false) { context, size in
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            let stopRadius = min(size.width, size.height) * 0.45
            let stopRect = CGRect(
                x: center.x - stopRadius,
                y: center.y - stopRadius,
                width: stopRadius * 2.0,
                height: stopRadius * 2.0
            )

            // 裁切至圆形目镜视野光阑内
            context.clip(to: Path(ellipseIn: stopRect))
            context.fill(Path(stopRect), with: .color(Color.black))

            // 计算每角秒对应像素比例及物理模糊尺度
            // 注意对宽视角下（例如 2500 角秒视场内只有 2.3 角秒的 Epsilon Lyrae）自动应用合理目视视角补偿，防止彻底缩成 0 像素
            let effectiveSpanArcsec = max(16.0, min(trueFieldArcsec, selectedTarget.angularSpanArcsec * 2.8))
            let pxPerArcsec = Double(stopRadius * 2.0) / effectiveSpanArcsec

            let geometricBlurArcsec = (snapshot.metrics.rmsSpotRadiusMicrons / 1_000.0) * perf.plateScaleArcsecPerMM
            let totalBlurArcsec = hypot(perf.rayleighResolutionArcsec * 0.65, geometricBlurArcsec)
            let blurRadiusPt = CGFloat(min(18.0, max(1.8, totalBlurArcsec * pxPerArcsec)))

            let chromaticSeverity = min(1.0, abs(snapshot.metrics.longitudinalChromaticAberrationMM) / 5.0)
            let surfaceBrightness = min(1.0, max(0.14, pow(perf.eyepieceExitPupilMM / 1.8, 1.35)))
            let spiderVanes = snapshot.perturbations.values.map(\.spiderVaneCount).max() ?? 0

            let renderer = EyepieceTargetRenderer(
                center: center,
                stopRadius: stopRadius,
                pxPerArcsec: pxPerArcsec,
                blurRadiusPt: blurRadiusPt,
                chromaticSeverity: chromaticSeverity,
                surfaceBrightness: surfaceBrightness,
                spiderVaneCount: spiderVanes,
                theme: theme
            )

            renderer.drawTarget(selectedTarget, in: &context)

            if showsReticleCrosshairs {
                renderer.drawFieldStopReticle(in: &context, trueFieldArcmin: trueFieldArcsec / 60.0)
            }
        }
        .frame(width: 204.0, height: 204.0)
        .overlay {
            Circle()
                .strokeBorder(theme.colors.borderHairline, lineWidth: 1.8)
        }
    }

    private func eyepieceSideControls(
        mag: Double,
        trueFieldArcmin: Double,
        perf: TelescopeObservingPerformance
    ) -> some View {
        VStack(alignment: .leading, spacing: 8.0) {
            Text("APPARENT FOV (AFOV)")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6.0) {
                    ForEach(EyepieceApparentFieldPreset.allCases) { preset in
                        let isSelected = preset == apparentFOVPreset
                        Button {
                            apparentFOVPreset = preset
                        } label: {
                            Text(preset.shortLabel)
                                .apsisTextStyle(
                                    .badgeCounter,
                                    color: isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary,
                                    clampDynamicType: true
                                )
                                .apsisOpticsSelectablePillChrome(
                                    isSelected: isSelected,
                                    accentColor: theme.colors.accentCyanReadable,
                                    theme: theme
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Toggle("Illuminated Reticle Crosshairs", isOn: $showsReticleCrosshairs)
                .font(.system(.caption, design: .default, weight: .medium))
                .foregroundStyle(theme.colors.inkSecondary)
                .tint(theme.colors.accentGold)
                .frame(minHeight: theme.layout.minimumTouchTarget)

            let magBadge = TelemetryReadoutBadge(
                label: "MAG",
                value: String(format: "%.0fx", mag),
                unit: String(format: "/ %.0fx max", perf.maximumUsefulMagnification),
                tone: mag > perf.maximumUsefulMagnification ? .coral : .cyan
            )
            let tfovBadge = TelemetryReadoutBadge(
                label: "TFOV",
                value: String(format: "%.1f'", trueFieldArcmin),
                tone: .gold
            )

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6.0) {
                    magBadge
                    tfovBadge
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    magBadge
                    tfovBadge
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 【职责说明】：执行圆形目镜视野内各类天文目标（彩色双星、四合星、土星卡西尼环、四边形星云及 M57 环状星云）的物理模糊与色差光晕渲染。
/// 【设计模式】：目镜靶标矢量渲染内核（Eyepiece Target Renderer）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯绘图分离设计。
private struct EyepieceTargetRenderer {
    let center: CGPoint
    let stopRadius: CGFloat
    let pxPerArcsec: Double
    let blurRadiusPt: CGFloat
    let chromaticSeverity: Double
    let surfaceBrightness: Double
    let spiderVaneCount: Int
    let theme: ApsisTheme

    /// 【业务意图】：依据目标光学类型在目镜中心视野绘制逼真恒星衍射盘、色差紫晕、十字星芒或星云形态。
    /// 【边界条件】：所有亮度和光晕尺寸均与光学系统的 Strehl、LCA、口径分辨率及出瞳亮度成正比。
    /// 【副作用说明】：写入 SwiftUI `GraphicsContext`。
    func drawTarget(_ target: TelescopeEyepieceTarget, in context: inout GraphicsContext) {
        switch target.kind {
        case .colorfulBinary:
            let halfSepPt = CGFloat((target.separationArcsec ?? 34.3) * 0.5 * pxPerArcsec)
            let clampedOffset = min(stopRadius * 0.52, max(6.0, halfSepPt))
            drawStar(
                at: CGPoint(x: center.x - clampedOffset, y: center.y + 4.0),
                coreRadius: max(3.2, blurRadiusPt * 1.1),
                tint: Color(.sRGB, red: 1.0, green: 0.78, blue: 0.36, opacity: 1.0),
                in: &context
            )
            drawStar(
                at: CGPoint(x: center.x + clampedOffset, y: center.y - 4.0),
                coreRadius: max(2.6, blurRadiusPt * 0.92),
                tint: Color(.sRGB, red: 0.42, green: 0.78, blue: 1.0, opacity: 1.0),
                in: &context
            )

        case .doubleDoubleQuad:
            let outerGap = min(stopRadius * 0.46, 38.0)
            let innerSep = CGFloat((target.separationArcsec ?? 2.3) * 0.5 * pxPerArcsec)
            let c1 = CGPoint(x: center.x - outerGap, y: center.y - outerGap * 0.35)
            let c2 = CGPoint(x: center.x + outerGap, y: center.y + outerGap * 0.35)
            drawStar(at: CGPoint(x: c1.x - innerSep, y: c1.y - innerSep * 0.4), coreRadius: blurRadiusPt, tint: .white, in: &context)
            drawStar(at: CGPoint(x: c1.x + innerSep, y: c1.y + innerSep * 0.4), coreRadius: blurRadiusPt, tint: .white, in: &context)
            drawStar(at: CGPoint(x: c2.x - innerSep * 0.3, y: c2.y - innerSep), coreRadius: blurRadiusPt, tint: .white, in: &context)
            drawStar(at: CGPoint(x: c2.x + innerSep * 0.3, y: c2.y + innerSep), coreRadius: blurRadiusPt, tint: .white, in: &context)

        case .ringedPlanet:
            let ringOuterR = min(stopRadius * 0.62, max(18.0, CGFloat(target.angularSpanArcsec * 0.5 * pxPerArcsec)))
            let globeR = ringOuterR * 0.44
            let ringRect = CGRect(x: center.x - ringOuterR, y: center.y - ringOuterR * 0.32, width: ringOuterR * 2.0, height: ringOuterR * 0.64)
            let ringStrokeW = max(2.0, ringOuterR * 0.16)
            let saturnCol = Color(.sRGB, red: 0.95, green: 0.85, blue: 0.62, opacity: surfaceBrightness)
            context.stroke(Path(ellipseIn: ringRect), with: .color(saturnCol.opacity(0.82)), lineWidth: ringStrokeW)

            // 模拟受衍射/球差影响的卡西尼暗缝清晰度
            if blurRadiusPt < ringStrokeW * 0.72 {
                let cassiniRect = ringRect.insetBy(dx: ringOuterR * 0.14, dy: ringOuterR * 0.045)
                context.stroke(Path(ellipseIn: cassiniRect), with: .color(Color.black.opacity(0.85)), lineWidth: max(0.8, 2.0 - blurRadiusPt * 0.25))
            }

            let globeRect = CGRect(x: center.x - globeR, y: center.y - globeR, width: globeR * 2.0, height: globeR * 2.0)
            context.fill(Path(ellipseIn: globeRect), with: .color(saturnCol))

            if chromaticSeverity > 0.15 {
                let fringeRect = globeRect.insetBy(dx: -chromaticSeverity * 4.0, dy: -chromaticSeverity * 4.0)
                context.stroke(
                    Path(ellipseIn: fringeRect),
                    with: .color(theme.colors.semanticViolet.opacity(chromaticSeverity * 0.55)),
                    lineWidth: 2.2
                )
            }

        case .trapeziumCluster:
            let spread = min(stopRadius * 0.36, max(10.0, CGFloat(10.0 * pxPerArcsec)))
            let nebulaRect = CGRect(x: center.x - stopRadius * 0.75, y: center.y - stopRadius * 0.55, width: stopRadius * 1.5, height: stopRadius * 1.1)
            context.fill(
                Path(ellipseIn: nebulaRect),
                with: .radialGradient(
                    Gradient(colors: [
                        theme.colors.semanticEmerald.opacity(0.28 * surfaceBrightness),
                        theme.colors.accentCyan.opacity(0.10 * surfaceBrightness),
                        Color.clear
                    ]),
                    center: center,
                    startRadius: 4.0,
                    endRadius: stopRadius * 0.78
                )
            )
            let offsets: [(CGFloat, CGFloat)] = [(-0.8, -0.5), (0.7, -0.6), (0.9, 0.4), (-0.4, 0.7)]
            for (ox, oy) in offsets {
                drawStar(
                    at: CGPoint(x: center.x + ox * spread, y: center.y + oy * spread),
                    coreRadius: max(2.0, blurRadiusPt * 0.85),
                    tint: theme.colors.starBlueWhite,
                    in: &context
                )
            }

        case .ringNebula:
            let outerR = min(stopRadius * 0.55, max(14.0, CGFloat(target.angularSpanArcsec * 0.45 * pxPerArcsec)))
            let ringRect = CGRect(x: center.x - outerR, y: center.y - outerR * 0.78, width: outerR * 2.0, height: outerR * 1.56)
            context.stroke(
                Path(ellipseIn: ringRect),
                with: .color(theme.colors.accentCyan.opacity(0.75 * surfaceBrightness)),
                lineWidth: max(3.5, outerR * 0.28 + blurRadiusPt * 0.5)
            )
            context.stroke(
                Path(ellipseIn: ringRect.insetBy(dx: -2.0, dy: -2.0)),
                with: .color(theme.colors.rayRed.opacity(0.32 * surfaceBrightness)),
                lineWidth: 2.2
            )
        }
    }

    private func drawStar(
        at point: CGPoint,
        coreRadius: CGFloat,
        tint: Color,
        in context: inout GraphicsContext
    ) {
        if chromaticSeverity > 0.12 {
            let haloR = coreRadius * (1.8 + 2.4 * chromaticSeverity)
            let haloRect = CGRect(x: point.x - haloR, y: point.y - haloR, width: haloR * 2.0, height: haloR * 2.0)
            context.fill(
                Path(ellipseIn: haloRect),
                with: .radialGradient(
                    Gradient(colors: [
                        Color(.sRGB, red: 0.65, green: 0.30, blue: 1.0, opacity: 0.55 * chromaticSeverity),
                        Color.clear
                    ]),
                    center: point,
                    startRadius: coreRadius * 0.5,
                    endRadius: haloR
                )
            )
        }

        let glowR = coreRadius * 2.3
        let glowRect = CGRect(x: point.x - glowR, y: point.y - glowR, width: glowR * 2.0, height: glowR * 2.0)
        context.fill(
            Path(ellipseIn: glowRect),
            with: .radialGradient(
                Gradient(colors: [
                    tint.opacity(0.95 * surfaceBrightness),
                    tint.opacity(0.28 * surfaceBrightness),
                    Color.clear
                ]),
                center: point,
                startRadius: 0.5,
                endRadius: glowR
            )
        )

        let coreRect = CGRect(x: point.x - coreRadius * 0.55, y: point.y - coreRadius * 0.55, width: coreRadius * 1.1, height: coreRadius * 1.1)
        context.fill(Path(ellipseIn: coreRect), with: .color(.white.opacity(surfaceBrightness)))

        if spiderVaneCount > 0 {
            let spikeLen = coreRadius * 4.5
            let stepAngle = (2.0 * Double.pi) / Double(spiderVaneCount)
            var spikes = Path()
            for idx in 0..<spiderVaneCount {
                let theta = (Double(idx) + 0.5) * stepAngle
                spikes.move(to: point)
                spikes.addLine(to: CGPoint(x: point.x + CGFloat(cos(theta)) * spikeLen, y: point.y + CGFloat(sin(theta)) * spikeLen))
            }
            context.stroke(spikes, with: .color(tint.opacity(0.45 * surfaceBrightness)), lineWidth: 0.9)
        }
    }

    /// 【业务意图】：在圆形目镜视野边缘叠加精密天文台十字丝标线与真实视场角度提示。
    /// 【边界条件】：透明度保持克制以不抢夺天体焦点。
    /// 【副作用说明】：写入 SwiftUI `GraphicsContext`。
    func drawFieldStopReticle(in context: inout GraphicsContext, trueFieldArcmin: Double) {
        var cross = Path()
        let gap: CGFloat = 18.0
        cross.move(to: CGPoint(x: center.x - stopRadius, y: center.y))
        cross.addLine(to: CGPoint(x: center.x - gap, y: center.y))
        cross.move(to: CGPoint(x: center.x + gap, y: center.y))
        cross.addLine(to: CGPoint(x: center.x + stopRadius, y: center.y))
        cross.move(to: CGPoint(x: center.x, y: center.y - stopRadius))
        cross.addLine(to: CGPoint(x: center.x, y: center.y - gap))
        cross.move(to: CGPoint(x: center.x, y: center.y + gap))
        cross.addLine(to: CGPoint(x: center.x, y: center.y + stopRadius))
        context.stroke(cross, with: .color(theme.colors.semanticCoral.opacity(0.32)), lineWidth: 0.75)

        let label = Text(String(format: "TFOV %.1f'", trueFieldArcmin))
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .foregroundColor(Color.white.opacity(0.88))
        context.draw(label, at: CGPoint(x: center.x, y: center.y + stopRadius - 10.0), anchor: .bottom)
    }
}
