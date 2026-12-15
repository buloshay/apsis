import Foundation
import SwiftUI

/// 【职责说明】：渲染天球穹顶点击拾取后弹出的浮动天体规格检视卡，展示赤道坐标、地平高度方位角、视星等、光谱色温、光年距离及居中瞄准按钮。
/// 【设计模式】：展示卡片视图组件（Floating Specimen Callout Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与 393pt 窄屏零截断原则，严格使用主题设计令牌与 44pt 触控按钮。
public struct SkyDomeFloatingInspectionCard: View {
    @Environment(\.apsisTheme) private var theme

    private let target: SkyInspectedTarget
    private let onCenter: () -> Void
    private let onOpenCatalog: () -> Void
    private let onDismiss: () -> Void

    /// 【业务意图】：构建天球浮动目标检视卡片。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：按钮点击触发居中瞄准、打开目录或关闭卡片回调。
    public init(
        target: SkyInspectedTarget,
        onCenter: @escaping () -> Void,
        onOpenCatalog: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.target = target
        self.onCenter = onCenter
        self.onOpenCatalog = onOpenCatalog
        self.onDismiss = onDismiss
    }

    /// 渲染具备光谱色珠、等宽星历坐标、物理注记与居中/关闭操作条的浮动卡片。
    ///
    /// - 【业务意图】：在暗夜天文台与白昼星历纸面下均能一目了然地检视选中恒星、梅西耶天体、太阳、月球或行星。
    /// - 【边界条件】：利用 `ViewThatFits` 在窄屏中自动整理规格芯片排列防止溢出。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(alignment: .top, spacing: theme.layout.spacingXS) {
                targetColorChip

                VStack(alignment: .leading, spacing: 2.0) {
                    Text(target.title)
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                        .lineLimit(1)

                    Text(target.subtitle)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: theme.layout.spacingXS)

                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12.0, weight: .bold))
                        .foregroundStyle(theme.colors.inkSecondary)
                        .frame(
                            width: theme.layout.minimumTouchTarget,
                            height: theme.layout.minimumTouchTarget
                        )
                        .background {
                            Circle().fill(theme.colors.surfacePrimary)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss Target Card")
                .accessibilityIdentifier("apsis.celestial.inspectDismiss")
            }

            // 赤道坐标与当地地平坐标等宽读数行
            VStack(alignment: .leading, spacing: 3.0) {
                Text(target.formattedEquatorialString)
                    .apsisTextStyle(.telemetryValue, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(target.formattedHorizontalString)
                    .apsisTextStyle(.telemetryValue, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }

            // 视星等 / 光谱型 / 距离三合一规格芯片
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6.0) {
                    metricChip(title: "MAG", value: target.magnitudeDisplay)
                    metricChip(title: "CLASS", value: target.spectralOrTypeDisplay)
                    metricChip(title: "DIST", value: target.distanceDisplay)
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    HStack(spacing: 6.0) {
                        metricChip(title: "MAG", value: target.magnitudeDisplay)
                        metricChip(title: "DIST", value: target.distanceDisplay)
                    }
                    metricChip(title: "CLASS", value: target.spectralOrTypeDisplay)
                }
            }

            if let footnote = target.observingFootnote {
                Text(footnote)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    .lineLimit(2)
            }

            HStack(spacing: theme.layout.spacingXS) {
                Button(action: onCenter) {
                    HStack(spacing: 5.0) {
                        Image(systemName: "scope")
                            .font(.system(size: 12.0, weight: .semibold))
                        Text("Center Sky")
                            .apsisTextStyle(.controlLabel, color: theme.colors.onAccentInk, clampDynamicType: true)
                    }
                    .padding(.horizontal, 12.0)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous).fill(theme.colors.accentCyanReadable)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Center Sky Dome on \(target.title)")

                Button(action: onOpenCatalog) {
                    HStack(spacing: 5.0) {
                        Image(systemName: "star.circle")
                            .font(.system(size: 12.0, weight: .semibold))
                        Text("Catalog & Precession")
                            .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary, clampDynamicType: true)
                    }
                    .padding(.horizontal, 12.0)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open Sky Catalog and Precession Sheet")
            }
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .overlay, cornerRadius: theme.layout.radiusCard, showCornerTicks: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apsis.celestial.floatingInspectCard")
    }

    private var targetColorChip: some View {
        let swatchColor: Color
        switch target {
        case .star(let item):
            swatchColor = CelestialCanvasDrawingUtilities.displayColor(forStar: item.blackbodyColor, in: theme)
        case .messier:
            swatchColor = theme.colors.semanticViolet
        case .planet(let item):
            swatchColor = Color(apsisHex: item.accentHexColor)
        case .sun:
            swatchColor = theme.colors.accentGold
        case .moon:
            swatchColor = theme.colors.starBlueWhite
        case .skyCoordinate:
            swatchColor = theme.colors.accentCyan
        }

        return Circle()
            .fill(swatchColor)
            .frame(width: 14.0, height: 14.0)
            .overlay {
                Circle().strokeBorder(theme.colors.borderHairline, lineWidth: 1.0)
            }
            .padding(.top, 4.0)
    }

    private func metricChip(title: String, value: String) -> some View {
        HStack(spacing: 4.0) {
            Text(title)
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)
            Text(value)
                .apsisTextStyle(.badgeCounter, color: theme.colors.inkPrimary, clampDynamicType: true)
        }
        .padding(.horizontal, 8.0)
        .padding(.vertical, 4.0)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusMicro, style: .continuous)
                .fill(theme.colors.surfacePrimary)
                .overlay {
                    RoundedRectangle(cornerRadius: theme.layout.radiusMicro, style: .continuous)
                        .strokeBorder(theme.colors.borderHairline, lineWidth: 0.7)
                }
        }
    }
}

/// 【职责说明】：提供 148 颗导航亮星、13 个梅西耶深空目标与五大行星的可检索天文目录面板，并内置 25,772 年北天极岁差极点轨迹与地平太阳折射对比仪器。
/// 【设计模式】：模态检视工作单视图（Sheet Catalog & Ephemeris Analyzer）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯英文界面文本规范，支持双向搜索定位与交互式岁差历元推演。
public struct SkyCatalogAndPrecessionSheet: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    /// 绑定主视图模型。
    @Bindable public var viewModel: CelestialLabViewModel

    @State private var activeTab: CatalogSheetTab = .targets

    /// 【职责说明】：标识目录面板内部的三大深层天文探索子标签。
    /// 【设计模式】：内部视图标签枚举。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    private enum CatalogSheetTab: String, CaseIterable, Hashable, Sendable {
        case targets
        case precession
        case refraction

        var title: String {
            switch self {
            case .targets: return "Sky Catalog"
            case .precession: return "25,772y Precession"
            case .refraction: return "Horizon Refraction"
            }
        }

        static var options: [PrecisionSegmentedOption<CatalogSheetTab>] {
            allCases.map { PrecisionSegmentedOption(value: $0, title: $0.title) }
        }
    }

    /// 【业务意图】：初始化天体目录与岁差折射工作单。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(viewModel: CelestialLabViewModel) {
        self.viewModel = viewModel
    }

    /// 渲染包含目标检索列表、25,772 年极点进动画布及地平大气扁日分析器的完整模态页。
    ///
    /// - 【业务意图】：把全扩展星表（148 亮星 / 13 梅西耶）和 `SKY-02` / `SKY-06` 物理规律融合到高效单手操作面板中。
    /// - 【边界条件】：适配深浅主题，支持一键跳转瞄准任意目标后自动关闭弹窗。
    /// - 【副作用说明】：无副作用。
    public var body: some View {
        NavigationStack {
            VStack(spacing: theme.layout.spacingSM) {
                PrecisionSegmentedControl(
                    options: CatalogSheetTab.options,
                    selection: $activeTab,
                    accentTone: .cyan,
                    accessibilityTitle: "Catalog Analyzer Mode"
                )
                .padding(.horizontal, theme.layout.spacingMD)
                .padding(.top, theme.layout.spacingSM)

                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: theme.layout.spacingMD) {
                        switch activeTab {
                        case .targets:
                            targetSearchSection
                        case .precession:
                            axialPrecessionSection
                        case .refraction:
                            horizonRefractionSection
                        }
                    }
                    .padding(theme.layout.spacingMD)
                }
            }
            .apsisObservatoryCanvas(style: .celestialNight, ignoresSafeArea: true)
            .navigationTitle("Observatory Ephemeris")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(theme.colors.accentCyanReadable)
                }
            }
        }
    }

    // MARK: - 1. 148 亮星与 13 梅西耶目录检索

    private var targetSearchSection: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(theme.colors.inkMuted)
                TextField("Search stars, constellations, or Messier (e.g. Vega, M42, ORI)", text: $viewModel.searchQuery)
                    .textFieldStyle(.plain)
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                    .autocorrectionDisabled()
                if !viewModel.searchQuery.isEmpty {
                    Button {
                        viewModel.searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(theme.colors.inkMuted)
                            .frame(
                                width: theme.layout.minimumTouchTarget,
                                height: theme.layout.minimumTouchTarget
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear Search")
                }
            }
            .padding(.horizontal, 12.0)
            .padding(.vertical, 10.0)
            .apsisInstrumentBezel(tone: .elevated, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)

            // 太阳系五大行星快捷跳转行
            VStack(alignment: .leading, spacing: 8.0) {
                Text("SOLAR SYSTEM PLANETS (LIVE EPHEMERIS)")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8.0) {
                        ForEach(viewModel.skyScene.planets) { planet in
                            Button {
                                viewModel.centerOnTarget(
                                    raHours: planet.ephemeris.rightAscensionHours,
                                    decDeg: planet.ephemeris.declinationDeg,
                                    label: planet.ephemeris.bodyName
                                )
                                viewModel.inspectTarget(.planet(planet))
                                dismiss()
                            } label: {
                                HStack(spacing: 6.0) {
                                    Circle()
                                        .fill(Color(apsisHex: planet.accentHexColor))
                                        .frame(width: 9.0, height: 9.0)
                                    Text(planet.ephemeris.bodyName)
                                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                                    Text(String(format: "%+.1f", planet.ephemeris.apparentMagnitude))
                                        .apsisTextStyle(.badgeCounter, color: theme.colors.inkSecondary)
                                }
                                .padding(.horizontal, 12.0)
                                .frame(minHeight: theme.layout.minimumTouchTarget)
                                .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // 搜索命中恒星及深空天体清单
            if viewModel.searchHits.isEmpty {
                EmptyObservatoryStateView(
                    kind: .celestialDome,
                    eyebrow: "NO CATALOG MATCHES",
                    title: "Target Not Found",
                    message: "Try searching by IAU star name (Sirius, Polaris, Arcturus), Messier ID (M31, M42, M57), or constellation code (ORI, CYG, SCO).",
                    primaryActionTitle: "Reset Filter",
                    onPrimaryAction: {
                        viewModel.searchQuery = ""
                    }
                )
            } else {
                VStack(spacing: 8.0) {
                    ForEach(viewModel.searchHits.prefix(40)) { hit in
                        Button {
                            viewModel.selectSearchHit(hit)
                            dismiss()
                        } label: {
                            HStack(spacing: theme.layout.spacingSM) {
                                VStack(alignment: .leading, spacing: 2.0) {
                                    Text(hit.title)
                                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                                        .lineLimit(1)
                                    Text(hit.subtitle)
                                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: theme.layout.spacingXS)
                                VStack(alignment: .trailing, spacing: 2.0) {
                                    Text(hit.categoryLabel.uppercased())
                                        .apsisTextStyle(
                                            .telemetryAxis,
                                            color: hit.categoryLabel == "Deep Sky"
                                                ? theme.colors.semanticVioletReadable
                                                : theme.colors.accentGoldReadable
                                        )
                                    Text("RA \(AngleHelper.formatHMS(hit.rightAscensionHours))")
                                        .apsisTextStyle(.badgeCounter, color: theme.colors.inkMuted)
                                }
                            }
                            .padding(theme.layout.spacingSM)
                            .apsisInstrumentBezel(tone: .elevated, cornerRadius: theme.layout.radiusControl, showCornerTicks: false)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 2. 25,772 年轴向岁差极点轨迹可视化（SKY-02 深度延伸）

    private var axialPrecessionSection: some View {
        let samples = viewModel.precessionPoleTrack
        let active = viewModel.activePrecessionSample

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            VStack(alignment: .leading, spacing: 4.0) {
                Text("North Celestial Pole Precession Cycle")
                    .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)
                Text("Earth's tilted spin axis wobbles clockwise around the North Ecliptic Pole once every 25,772 years, passing Polaris (today), Vega (~14,000 CE), and Thuban (~2,600 BCE).")
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
            }

            Canvas(rendersAsynchronously: false) { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let scaleRadius = min(size.width, size.height) * 0.34
                let eclipticCenter = CGPoint(x: center.x, y: center.y)

                // 绘制参考圆环（围绕北黄极的 23.44° 进动轨迹圈）
                let trackRect = CGRect(
                    x: eclipticCenter.x - scaleRadius,
                    y: eclipticCenter.y - scaleRadius,
                    width: scaleRadius * 2.0,
                    height: scaleRadius * 2.0
                )
                context.stroke(
                    Path(ellipseIn: trackRect),
                    with: .color(theme.colors.gridReticle),
                    style: StrokeStyle(lineWidth: 1.0, dash: [4.0, 4.0])
                )

                let nepRect = CGRect(x: eclipticCenter.x - 2.5, y: eclipticCenter.y - 2.5, width: 5.0, height: 5.0)
                context.fill(Path(ellipseIn: nepRect), with: .color(theme.colors.inkMuted))
                CelestialCanvasDrawingUtilities.drawCrispText(
                    in: &context,
                    text: "NEP",
                    at: CGPoint(x: eclipticCenter.x, y: eclipticCenter.y + 10.0),
                    color: theme.colors.inkMuted,
                    fontSize: 8.5,
                    weight: .semibold,
                    design: .monospaced
                )

                // 将岁差循环采样通过领域门面投影至以北黄极为圆心的极坐标轨迹
                var polePath = Path()
                for (index, sample) in samples.enumerated() {
                    let pt = precessionCanvasPoint(
                        raHours: sample.northPoleRightAscensionHours,
                        decDeg: sample.northPoleDeclinationDeg,
                        center: center,
                        radius: scaleRadius
                    )
                    if index == 0 {
                        polePath.move(to: pt)
                    } else {
                        polePath.addLine(to: pt)
                    }
                }
                context.stroke(polePath, with: .color(theme.colors.accentCyan.opacity(0.75)), lineWidth: 1.8)

                // 标注三大历史北极星锚点（由领域门面提供历元参数）
                for anchor in viewModel.historicalPoleStarAnchors() {
                    let color = poleStarColor(forAnchorID: anchor.id)
                    let pt = precessionCanvasPoint(
                        raHours: anchor.rightAscensionHours,
                        decDeg: anchor.declinationDeg,
                        center: center,
                        radius: scaleRadius
                    )
                    let rect = CGRect(x: pt.x - 4.0, y: pt.y - 4.0, width: 8.0, height: 8.0)
                    context.fill(Path(ellipseIn: rect), with: .color(color))
                    CelestialCanvasDrawingUtilities.drawPillCaption(
                        in: &context,
                        text: anchor.label,
                        at: CGPoint(x: pt.x, y: pt.y - 12.0),
                        theme: theme,
                        textColor: poleStarTextColor(forAnchorID: anchor.id),
                        fontSize: 9.0
                    )
                }

                // 绘制当前年份选定北天极实时指示点
                if let active {
                    let curPt = precessionCanvasPoint(
                        raHours: active.northPoleRightAscensionHours,
                        decDeg: active.northPoleDeclinationDeg,
                        center: center,
                        radius: scaleRadius
                    )
                    let halo = CGRect(x: curPt.x - 10.0, y: curPt.y - 10.0, width: 20.0, height: 20.0)
                    context.fill(Path(ellipseIn: halo), with: .color(theme.colors.accentGold.opacity(0.28)))
                    let dot = CGRect(x: curPt.x - 5.0, y: curPt.y - 5.0, width: 10.0, height: 10.0)
                    context.fill(Path(ellipseIn: dot), with: .color(theme.colors.accentGold))
                    context.stroke(Path(ellipseIn: dot), with: .color(theme.colors.onAccentInk), lineWidth: 1.2)
                }
            }
            .frame(height: 250.0)
            .apsisInstrumentBezel(tone: .recessed, showCornerTicks: true)

            DeltaVThrottleSlider(
                title: "Precession Epoch Year",
                value: $viewModel.selectedPrecessionYear,
                range: -4_000.0...22_000.0,
                step: 250.0,
                unitSymbol: "CE",
                negativePoleLabel: "4000 BCE",
                positivePoleLabel: "22000 CE",
                detentValue: 2_000.0,
                decimalPlaces: 0,
                showPlusSignForPositive: false
            )

            if let active {
                TelemetryGridSection(
                    title: "Pole Star Alignment Telemetry",
                    items: [
                        TelemetryItem(label: "Epoch Year", value: formatEpochYear(active.calendarYear), tone: .gold),
                        TelemetryItem(label: "Nearest Pole Star", value: active.nearestPoleStarName, tone: .cyan),
                        TelemetryItem(label: "Offset from Polaris", value: String(format: "%.2f", active.separationFromPolarisDeg), unit: "deg"),
                        TelemetryItem(label: "Offset from Vega", value: String(format: "%.2f", active.separationFromVegaDeg), unit: "deg")
                    ],
                    badgeText: "25,772 YR CYCLE"
                )
            }
        }
    }

    private func poleStarColor(forAnchorID id: String) -> Color {
        switch id {
        case "polaris": return theme.colors.accentGold
        case "thuban": return theme.colors.semanticEmerald
        default: return theme.colors.semanticViolet
        }
    }

    private func poleStarTextColor(forAnchorID id: String) -> Color {
        switch id {
        case "polaris": return theme.colors.accentGoldReadable
        case "thuban": return theme.colors.semanticEmeraldReadable
        default: return theme.colors.semanticVioletReadable
        }
    }

    private func precessionCanvasPoint(
        raHours: Double,
        decDeg: Double,
        center: CGPoint,
        radius: CGFloat
    ) -> CGPoint {
        let normalized = viewModel.projectPrecessionNormalizedPoint(raHours: raHours, decDeg: decDeg)
        return CGPoint(
            x: center.x + CGFloat(normalized.x) * radius,
            y: center.y - CGFloat(normalized.y) * radius
        )
    }

    private func formatEpochYear(_ year: Double) -> String {
        let rounded = Int(year.rounded())
        return rounded < 0 ? "\(abs(rounded)) BCE" : "\(rounded) CE"
    }

    // MARK: - 3. 地平线 Bennett 大气折射与扁平太阳分析器（SKY-06 深度延伸）

    private var horizonRefractionSection: some View {
        let sun = viewModel.skyScene.sun
        let isAirOn = viewModel.atmosphericRefractionEnabled
        let ratio = viewModel.horizonSolarFlatteningRatio
        let liftArcmin = viewModel.currentHorizonRefractionArcminutes
        let liftDeg = liftArcmin / 60.0

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            VStack(alignment: .leading, spacing: 4.0) {
                Text("Atmospheric Refraction & Flattened Sunset")
                    .apsisTextStyle(.editorialTitle, color: theme.colors.inkPrimary)
                Text("Sea-level air bends horizontal rays downward by ~34 arcminutes (0.57°)—lifting the entire setting Sun above the geometric horizon while squashing its lower rim faster than its upper rim.")
                    .apsisTextStyle(.bodyProse, color: theme.colors.inkSecondary)
            }

            Canvas(rendersAsynchronously: false) { context, size in
                let horizonY = size.height * 0.56
                let oceanRect = CGRect(x: 0.0, y: horizonY, width: size.width, height: size.height - horizonY)
                context.fill(
                    Path(oceanRect),
                    with: .color(theme.colors.accentCyan.opacity(theme.isDark ? 0.14 : 0.12))
                )

                var horizonLine = Path()
                horizonLine.move(to: CGPoint(x: 12.0, y: horizonY))
                horizonLine.addLine(to: CGPoint(x: size.width - 12.0, y: horizonY))
                context.stroke(horizonLine, with: .color(theme.colors.semanticEmerald), lineWidth: 1.5)

                CelestialCanvasDrawingUtilities.drawCrispText(
                    in: &context,
                    text: "TRUE GEOMETRIC HORIZON (0.00°)",
                    at: CGPoint(x: size.width * 0.5, y: horizonY + 12.0),
                    color: theme.colors.semanticEmeraldReadable,
                    fontSize: 9.0,
                    weight: .bold,
                    design: .monospaced
                )

                // 左侧绘制真实物理位置（在真空无折射时平齐真实几何地平线，有折射时则演示沉入地平线下方仍被托起）
                let rx: CGFloat = 24.0
                let trueCenterY = isAirOn ? (horizonY + 28.0) : horizonY
                let trueCenter = CGPoint(x: size.width * 0.30, y: trueCenterY)
                let trueRect = CGRect(x: trueCenter.x - rx, y: trueCenter.y - rx, width: rx * 2.0, height: rx * 2.0)
                context.stroke(
                    Path(ellipseIn: trueRect),
                    with: .color(theme.colors.inkMuted),
                    style: StrokeStyle(lineWidth: 1.4, dash: [4.0, 3.0])
                )
                CelestialCanvasDrawingUtilities.drawPillCaption(
                    in: &context,
                    text: isAirOn ? String(format: "Physical Sun (-%.2f°)", liftDeg) : "Geometric Horizon (0.00°)",
                    at: CGPoint(x: trueCenter.x, y: trueCenter.y + rx + 14.0),
                    theme: theme,
                    textColor: theme.colors.inkSecondary,
                    fontSize: 9.0
                )

                // 右侧绘制大气折射抬升后的视太阳像（真空模式下与几何位置同高无折弯）
                let apparentRY = rx * CGFloat(isAirOn ? ratio : 1.0)
                let apparentY = isAirOn ? (horizonY - apparentRY) : trueCenter.y
                let apparentCenter = CGPoint(x: size.width * 0.70, y: apparentY)
                let apparentRect = CGRect(
                    x: apparentCenter.x - rx,
                    y: apparentCenter.y - apparentRY,
                    width: rx * 2.0,
                    height: apparentRY * 2.0
                )
                context.fill(Path(ellipseIn: apparentRect), with: .color(theme.colors.accentGold))
                context.stroke(Path(ellipseIn: apparentRect), with: .color(theme.colors.accentGoldReadable), lineWidth: 1.3)

                CelestialCanvasDrawingUtilities.drawVectorArrow(
                    in: &context,
                    from: CGPoint(x: trueCenter.x + rx + 8.0, y: trueCenter.y),
                    to: CGPoint(x: apparentCenter.x - rx - 8.0, y: apparentCenter.y),
                    color: theme.colors.accentCyanReadable,
                    lineWidth: 1.5,
                    dashed: true
                )

                CelestialCanvasDrawingUtilities.drawPillCaption(
                    in: &context,
                    text: isAirOn ? String(format: "Apparent Mirage (%.0f%% tall)", ratio * 100.0) : "Vacuum Disk (0' Lift)",
                    at: CGPoint(x: apparentCenter.x, y: apparentCenter.y - apparentRY - 14.0),
                    theme: theme,
                    textColor: theme.colors.accentGoldReadable,
                    borderColor: theme.colors.accentGold,
                    fontSize: 9.0
                )
            }
            .frame(height: 195.0)
            .apsisInstrumentBezel(tone: .recessed, showCornerTicks: true)

            Button {
                viewModel.toggleAtmosphericRefraction()
            } label: {
                HStack {
                    Image(systemName: isAirOn ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    Text(isAirOn ? "Bennett Atmospheric Refraction: ON" : "Vacuum Mode (Refraction Disabled)")
                        .apsisTextStyle(.controlLabel, color: theme.colors.onAccentInk)
                }
                .frame(maxWidth: .infinity)
                .frame(minHeight: theme.layout.minimumTouchTarget)
                .background {
                    RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                        .fill(isAirOn ? theme.colors.accentCyanReadable : theme.colors.semanticCoralReadable)
                }
            }
            .buttonStyle(.plain)

            TelemetryGridSection(
                title: "Refraction & Flattening Metrics",
                items: [
                    TelemetryItem(
                        label: "Horizon Compression Ratio",
                        value: String(format: "%.3f", ratio),
                        tone: isAirOn ? .emerald : .coral
                    ),
                    TelemetryItem(
                        label: "Live Sun Geometric Alt",
                        value: String(format: "%+.2f", sun.horizontal.geometricAltitudeDeg),
                        unit: "deg"
                    ),
                    TelemetryItem(
                        label: "Live Sun Apparent Alt",
                        value: String(format: "%+.2f", sun.horizontal.apparentAltitudeDeg),
                        unit: "deg",
                        tone: .gold
                    ),
                    TelemetryItem(
                        label: "Barometric Pressure",
                        value: String(format: "%.0f", viewModel.atmosphericPressureHPa),
                        unit: "hPa"
                    )
                ],
                badgeText: isAirOn ? String(format: "%.0f' LIFT", liftArcmin) : "0' LIFT"
            )
        }
    }
}
