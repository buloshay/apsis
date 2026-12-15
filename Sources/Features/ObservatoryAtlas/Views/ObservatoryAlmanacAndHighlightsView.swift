import Foundation
import SwiftUI

/// 【职责说明】：渲染对标 Sky Guide “Explore” 栏目的天文台精选天体、亮星、深空星云与经典航天器横向卡片带，以及可点击打开的物理参考年鉴弹窗。
/// 【设计模式】：纯展示策展卡片带与模态年鉴视图（Explore Highlights & Reference Almanac）。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与依赖倒置原则(DIP)，所有目录与天体投影计算均由视图模型通过门面预先装配注入。
public struct AtlasCelestialExploreHighlightsView: View {
    @Environment(\.apsisTheme) private var theme

    private let highlights: [AtlasSearchResultItem]
    private let onInspectResult: (AtlasSearchResultItem) -> Void
    private let onOpenAlmanac: () -> Void

    /// 【业务意图】：初始化 Sky Guide 风格天文与物理精选策展卡片带。
    /// 【边界条件】：仅接收由 `ObservatoryAtlasViewModel` 预计算并缓存的精选标本列表，零视图内同步检索或外部请求。
    /// 【副作用说明】：点击卡片触发 `onInspectResult` 弹出科学档案，点击年鉴入口触发 `onOpenAlmanac`。
    public init(
        highlights: [AtlasSearchResultItem],
        onInspectResult: @escaping (AtlasSearchResultItem) -> Void,
        onOpenAlmanac: @escaping () -> Void
    ) {
        self.highlights = highlights
        self.onInspectResult = onInspectResult
        self.onOpenAlmanac = onOpenAlmanac
    }

    /// 渲染横向滚动的天文精选卡片与参考年鉴入口条。
    ///
    /// - 【业务意图】：让用户即使不进入搜索框也能像翻阅 Sky Guide Explore 一样发现真实恒星光谱、星云口径要求与深空变轨计划。
    /// - 【边界条件】：严格保持所有按钮 >= 44pt 触控热区，在 393pt 窄屏及 iPad 上顺畅滚动。
    /// - 【副作用说明】：无。
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center) {
                    sectionTitleCluster
                    Spacer(minLength: theme.layout.spacingXS)
                    almanacButton
                }

                VStack(alignment: .leading, spacing: 6.0) {
                    sectionTitleCluster
                    almanacButton
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: theme.layout.spacingSM) {
                    ForEach(highlights) { item in
                        highlightCard(item)
                    }
                }
                .padding(.vertical, 4.0)
            }
        }
    }

    private var sectionTitleCluster: some View {
        VStack(alignment: .leading, spacing: 2.0) {
            Text("CELESTIAL & BENCHMARK EXPLORE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable)
            Text("Featured Stars, Deep Sky & Reference Instruments")
                .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
        }
    }

    private var almanacButton: some View {
        Button(action: onOpenAlmanac) {
            HStack(spacing: 6.0) {
                Image(systemName: "books.vertical.fill")
                    .font(.system(size: 12.0, weight: .semibold))
                Text("Constants & Glass Almanac")
                    .font(.system(.caption, design: .default, weight: .semibold))
            }
            .foregroundStyle(theme.colors.accentGoldReadable)
            .padding(.horizontal, 12.0)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.accentGold.opacity(theme.isDark ? 0.14 : 0.10))
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(theme.colors.accentGold.opacity(0.40), lineWidth: theme.layout.hairlineWidth)
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.atlas.openAlmanacButton")
    }

    private func highlightCard(_ item: AtlasSearchResultItem) -> some View {
        Button {
            onInspectResult(item)
        } label: {
            VStack(alignment: .leading, spacing: 8.0) {
                HStack(spacing: 6.0) {
                    Circle()
                        .fill(Color(apsisHex: item.accentHexColor))
                        .frame(width: 10.0, height: 10.0)
                        .overlay {
                            Circle()
                                .strokeBorder(theme.colors.borderHairline, lineWidth: 0.75)
                        }

                    Text(item.scope.displayTitle.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted, clampDynamicType: true)

                    Spacer(minLength: 4.0)

                    Text(item.telemetryBadge)
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                }

                Text(item.title)
                    .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                    .lineLimit(1)

                Text(item.subtitle)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0.0)

                HStack(spacing: 6.0) {
                    if let firstTag = item.metadataTags.first {
                        Text(firstTag)
                            .apsisTextStyle(.captionMeta, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.system(size: 13.0))
                        .foregroundStyle(theme.colors.inkMuted)
                }
            }
            .padding(theme.layout.spacingSM)
            .frame(width: 234.0, height: 152.0, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
        .accessibilityIdentifier("apsis.atlas.exploreHighlight.\(item.id)")
    }
}

/// 【职责说明】：渲染观测台物理常数、光学玻璃 Sellmeier 色散系数、行星轨道参量与星座投影只读科学参考年鉴弹窗。
/// 【设计模式】：分页参考年鉴模态页（Reference Almanac Modal Sheet）。
/// 【设计原则】：遵循单一职责原则(SRP)、迪米特法则(LoD)与复用 `TelemetryGridSection` / `PrecisionSegmentedControl` 零重复原则，不直连底层领域星表与光学注册表。
public struct ObservatoryReferenceAlmanacSheet: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    /// 【职责说明】：定义科学参考年鉴弹窗内部的四大分页主题。
    /// 【设计模式】：分页枚举键。
    /// 【设计原则】：遵循单一职责原则(SRP)。
    public enum AlmanacSection: String, CaseIterable, Sendable, Hashable, Identifiable {
        /// IAU 与 CODATA 基准天文物理学常数。
        case constants
        /// 六大标准光学玻璃材料折射率与阿贝数色散谱表。
        case opticalGlasses
        /// 太阳系行星与典型卫星轨道参量速查。
        case solarSystem
        /// 二十一座经典南北半球与黄道星座骨架星图集。
        case constellations

        /// 唯一标识。
        public var id: String { rawValue }

        /// 面向界面分段开关的英文标题。
        public var displayTitle: String {
            switch self {
            case .constants: return "Constants"
            case .opticalGlasses: return "Glass Index"
            case .solarSystem: return "Planets"
            case .constellations: return "Constellations"
            }
        }
    }

    @State private var selectedSection: AlmanacSection = .constants

    private let snapshot: AlmanacReferenceSnapshot
    private let onSelectLesson: (String) -> Void

    /// 【业务意图】：构建观测台只读科学常数、玻璃材料与星座星图参考年鉴视图。
    /// 【边界条件】：所有数据与预投影坐标均经由 `AlmanacReferenceSnapshot` 注入，视图层零数学投影与底层目录查找。
    /// 【副作用说明】：无。
    public init(
        snapshot: AlmanacReferenceSnapshot,
        onSelectLesson: @escaping (String) -> Void
    ) {
        self.snapshot = snapshot
        self.onSelectLesson = onSelectLesson
    }

    /// 渲染分段导航栏及对应天体物理常数、玻璃色散或行星参量表格。
    ///
    /// - 【业务意图】：为正在推导公式或编写费曼讲解的学生提供高权威度、零联网的常数核对表。
    /// - 【边界条件】：所有数字启用 `.monospacedDigit()`，确保在 393pt 窄屏上折行整齐。
    /// - 【副作用说明】：无。
    public var body: some View {
        let options = AlmanacSection.allCases.map { section in
            PrecisionSegmentedOption(
                value: section,
                title: section.displayTitle,
                accessibilityIdentifier: "apsis.almanac.tab.\(section.rawValue)"
            )
        }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                    PrecisionSegmentedControl(
                        options: options,
                        selection: $selectedSection,
                        accentTone: .gold,
                        accessibilityTitle: "Almanac Reference Section"
                    )

                    switch selectedSection {
                    case .constants:
                        constantsContent
                    case .opticalGlasses:
                        opticalGlassesContent
                    case .solarSystem:
                        solarSystemContent
                    case .constellations:
                        constellationsContent
                    }
                }
                .padding(theme.layout.spacingMD)
            }
            .apsisObservatoryCanvas(style: .archivalDraft, configuration: .quietEditorial, ignoresSafeArea: true)
            .navigationTitle("Observatory Reference Almanac")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(theme.colors.accentCyanReadable)
                }
            }
        }
    }

    private var constantsContent: some View {
        let fundamentalItems: [TelemetryItem] = [
            TelemetryItem(label: "Gravitational G", value: String(format: "%.5e", snapshot.gravitationalConstant), unit: "m3/kg/s2", tone: .gold),
            TelemetryItem(label: "Speed of Light c", value: String(format: "%.0f", snapshot.speedOfLightMetersPerSec), unit: "m/s", tone: .cyan),
            TelemetryItem(label: "1 Astronomical Unit", value: String(format: "%.0f", snapshot.astronomicalUnitMeters), unit: "m", tone: .cyan),
            TelemetryItem(label: "Standard Gravity g0", value: String(format: "%.5f", snapshot.standardGravityMetersPerSec2), unit: "m/s2", tone: .neutral),
            TelemetryItem(label: "Solar Constant", value: String(format: "%.0f", snapshot.solarConstantWattsPerSqM), unit: "W/m2", tone: .gold),
            TelemetryItem(label: "J2000.0 Epoch", value: String(format: "%.1f", snapshot.j2000JulianDate), unit: "JD", tone: .neutral)
        ]

        let muItems: [TelemetryItem] = [
            TelemetryItem(label: "Solar GM (mu)", value: String(format: "%.4e", snapshot.solarMu), unit: "m3/s2", tone: .gold),
            TelemetryItem(label: "Earth GM (mu)", value: String(format: "%.4e", snapshot.earthMu), unit: "m3/s2", tone: .cyan),
            TelemetryItem(label: "Lunar GM (mu)", value: String(format: "%.4e", snapshot.moonMu), unit: "m3/s2", tone: .neutral),
            TelemetryItem(label: "Mars GM (mu)", value: String(format: "%.4e", snapshot.marsMu), unit: "m3/s2", tone: .coral),
            TelemetryItem(label: "Jupiter GM (mu)", value: String(format: "%.4e", snapshot.jupiterMu), unit: "m3/s2", tone: .gold)
        ]

        return VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
            TelemetryGridSection(
                title: "IAU / CODATA Fundamental Constants",
                items: fundamentalItems,
                badgeText: "SI EXACT"
            )
            TelemetryGridSection(
                title: "Standard Gravitational Parameters (GM)",
                items: muItems,
                badgeText: "JPL DE"
            )
        }
    }

    private var opticalGlassesContent: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("Sellmeier dispersion profiles pair low-dispersion crowns (high Abbe Vd) with high-dispersion flints (low Vd) to cancel chromatic focus drift.")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(snapshot.glasses) { glass in
                let items: [TelemetryItem] = [
                    TelemetryItem(label: "Refractive Index nd", value: String(format: "%.5f", glass.referenceIndexNd), unit: "587.6 nm", tone: .cyan),
                    TelemetryItem(label: "Abbe Number Vd", value: String(format: "%.2f", glass.abbeNumberVd), unit: glass.abbeNumberVd > 55 ? "Low disp" : "High disp", tone: glass.abbeNumberVd > 60 ? .emerald : .gold),
                    TelemetryItem(label: "Density", value: String(format: "%.2f", glass.densityGramsPerCm3), unit: "g/cm3", tone: .neutral)
                ]
                TelemetryGridSection(
                    title: glass.displayName,
                    items: items,
                    badgeText: "Vd \(String(format: "%.1f", glass.abbeNumberVd))"
                )
            }

            Button {
                dismiss()
                onSelectLesson("OPT-02")
            } label: {
                Text("Study Chromatic Dispersion in OPT-02 →")
                    .font(.system(.subheadline, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.onAccentInk)
                    .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable)
                    }
            }
            .buttonStyle(.plain)
        }
    }

    private var solarSystemContent: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ForEach(snapshot.planets) { planet in
                let synodicText = planet.synodicPeriodDays.map { String(format: "%.1f d", $0) } ?? "Observer Ref"
                let items: [TelemetryItem] = [
                    TelemetryItem(label: "Semi-Major Axis", value: String(format: "%.4f", planet.semiMajorAxisAU), unit: "AU", tone: .cyan),
                    TelemetryItem(label: "Eccentricity", value: String(format: "%.4f", planet.eccentricity), tone: .gold),
                    TelemetryItem(label: "Sidereal Period", value: String(format: "%.2f", planet.siderealPeriodDays), unit: "d", tone: .neutral),
                    TelemetryItem(label: "Synodic Period", value: synodicText, tone: .emerald)
                ]
                TelemetryGridSection(
                    title: "\(planet.planetOrder). \(planet.name)",
                    items: items,
                    badgeText: String(format: "i = %.2f°", planet.inclinationDeg)
                )
            }
        }
    }

    private var constellationsContent: some View {
        let constellations = snapshot.constellations
        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("All \(constellations.count) embedded IAU constellation asterisms plotted directly from Hipparcos J2000 right ascension and declination coordinates.")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(constellations) { projection in
                ConstellationReferenceCard(projection: projection)
            }
        }
    }
}

/// 【职责说明】：根据核心层预投影的 `AlmanacConstellationProjection` 绘制单个星座的微型星图骨架线与黑体色温亮星点。
/// 【设计模式】：Canvas 矢量天图小卡（Constellation Asterism Reference Card）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，视图只消费归一化预投影坐标与黑体色值而不参与球面天体数学。
private struct ConstellationReferenceCard: View {
    @Environment(\.apsisTheme) private var theme
    let projection: AlmanacConstellationProjection

    var body: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text("\(projection.name) (\(projection.genitiveName))")
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                    Spacer()
                    Text(projection.id)
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable)
                }

                VStack(alignment: .leading, spacing: 2.0) {
                    Text("\(projection.name) (\(projection.genitiveName))")
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                    Text(projection.id)
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentGoldReadable)
                }
            }

            HStack(spacing: theme.layout.spacingSM) {
                asterismCanvas
                    .frame(width: 112.0, height: 84.0)
                    .background {
                        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                            .fill(theme.isDark ? theme.colors.canvasVoid : theme.colors.surfacePrimary)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }

                VStack(alignment: .leading, spacing: 4.0) {
                    Text(projection.visibilitySeasonNote)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let anchorName = projection.anchorStarName,
                       let anchorMag = projection.anchorStarMagnitude {
                        Text("Anchor: \(anchorName) (mag \(String(format: "%.2f", anchorMag)))")
                            .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                    }
                }
            }
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    private var asterismCanvas: some View {
        Canvas(rendersAsynchronously: false) { context, size in
            guard !projection.starPoints.isEmpty else { return }

            let pad: CGFloat = 14.0
            let usableW = max(10.0, size.width - pad * 2.0)
            let usableH = max(10.0, size.height - pad * 2.0)
            let spanX = max(1.0, CGFloat(projection.coordinateAspectSpanX))
            let spanY = max(1.0, CGFloat(projection.coordinateAspectSpanY))
            let scale = min(usableW / spanX, usableH / spanY)
            let drawnW = spanX * scale
            let drawnH = spanY * scale
            let originX = (size.width - drawnW) * 0.5
            let originY = (size.height - drawnH) * 0.5

            var canvasPointsByID: [String: CGPoint] = [:]
            canvasPointsByID.reserveCapacity(projection.starPoints.count)
            for star in projection.starPoints {
                canvasPointsByID[star.id] = CGPoint(
                    x: originX + CGFloat(star.normalizedX) * drawnW,
                    y: originY + CGFloat(star.normalizedY) * drawnH
                )
            }

            var lines = Path()
            for edge in projection.edges {
                guard let p1 = canvasPointsByID[edge.fromStarID],
                      let p2 = canvasPointsByID[edge.toStarID] else { continue }
                lines.move(to: p1)
                lines.addLine(to: p2)
            }
            context.stroke(
                lines,
                with: .color(theme.colors.accentCyan.opacity(theme.isDark ? 0.72 : 0.78)),
                style: StrokeStyle(lineWidth: 1.3, lineCap: .round)
            )

            for star in projection.starPoints {
                guard let pt = canvasPointsByID[star.id] else { continue }
                let radius = max(1.8, min(4.0, CGFloat(3.6 - star.apparentMagnitude * 0.42)))
                let starColor = theme.isDark ? Color(apsisHex: star.blackbodyHexString) : theme.colors.inkPrimary
                context.fill(
                    Path(ellipseIn: CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2.0, height: radius * 2.0)),
                    with: .color(starColor)
                )
            }
        }
    }
}
