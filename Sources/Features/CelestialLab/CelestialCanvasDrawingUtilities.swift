import Foundation
import SwiftUI

/// 【职责说明】：集中封装天球四大交互物理画布共享的矢量绘制原语（矢量箭头、准星刻环、星体芒线、文本胶囊标注与图表轴线），彻底消除画布间重复代码。
/// 【设计模式】：静态渲染工具命名空间（Stateless Canvas Primitives Utility）。
/// 【设计原则】：遵循单一职责原则(SRP)与 DRY 零重复原则，全面适配 Observatory Midnight 暗夜冷光与 Ephemeris Ivory 白昼碳墨双主题。
public enum CelestialCanvasDrawingUtilities {
    /// 【业务意图】：在 SwiftUI `GraphicsContext` 中绘制带三角箭头的物理矢量线段（用于潮汐微分引力场、视线矢量、切向拖曳力等）。
    /// 【边界条件】：若起点与终点间距小于 `2pt` 则安全跳过；双主题自动调整线宽与箭头填充对比度。
    /// 【副作用说明】：在给定图形上下文中执行矢量描边与填充。
    public static func drawVectorArrow(
        in context: inout GraphicsContext,
        from start: CGPoint,
        to end: CGPoint,
        color: Color,
        lineWidth: CGFloat = 1.6,
        headLength: CGFloat = 7.0,
        headHalfWidth: CGFloat = 3.6,
        dashed: Bool = false
    ) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length >= 2.0 else { return }

        let ux = dx / length
        let uy = dy / length
        let effectiveHead = min(headLength, length * 0.48)
        let shaftEnd = CGPoint(x: end.x - ux * effectiveHead * 0.72, y: end.y - uy * effectiveHead * 0.72)

        var shaft = Path()
        shaft.move(to: start)
        shaft.addLine(to: shaftEnd)

        let style = StrokeStyle(
            lineWidth: lineWidth,
            lineCap: .round,
            dash: dashed ? [4.0, 3.0] : []
        )
        context.stroke(shaft, with: .color(color), style: style)

        let px = -uy
        let py = ux
        var head = Path()
        head.move(to: end)
        head.addLine(
            to: CGPoint(
                x: end.x - ux * effectiveHead + px * headHalfWidth,
                y: end.y - uy * effectiveHead + py * headHalfWidth
            )
        )
        head.addLine(
            to: CGPoint(
                x: end.x - ux * effectiveHead - px * headHalfWidth,
                y: end.y - uy * effectiveHead - py * headHalfWidth
            )
        )
        head.closeSubpath()
        context.fill(head, with: .color(color))
    }

    /// 【业务意图】：在画布任意坐标处绘制带背景胶囊垫层的清晰可读英文标签，确保在星场或轨道交叉线上仍满足高对比度。
    /// 【边界条件】：自动适配暗夜深底透明玻璃垫与白昼纸白描边垫；忽略空字符串。
    /// 【副作用说明】：在给定 `GraphicsContext` 绘制带胶囊底托的文字。
    public static func drawPillCaption(
        in context: inout GraphicsContext,
        text: String,
        at center: CGPoint,
        theme: ApsisTheme,
        textColor: Color,
        borderColor: Color? = nil,
        fontSize: CGFloat = 10.5,
        isMonospaced: Bool = false,
        weight: Font.Weight = .semibold
    ) {
        guard !text.isEmpty else { return }
        let font = Font.system(
            size: fontSize,
            weight: weight,
            design: isMonospaced ? .monospaced : .default
        )
        let resolvedText = context.resolve(
            Text(text)
                .font(font)
                .foregroundColor(textColor)
        )
        let measured = resolvedText.measure(in: CGSize(width: 240.0, height: 40.0))
        let pillWidth = measured.width + 10.0
        let pillHeight = measured.height + 4.0
        let pillRect = CGRect(
            x: center.x - pillWidth * 0.5,
            y: center.y - pillHeight * 0.5,
            width: pillWidth,
            height: pillHeight
        )
        let shape = Capsule(style: .continuous).path(in: pillRect)
        let fillAlpha = theme.isDark ? 0.78 : 0.90
        context.fill(shape, with: .color(theme.colors.surfaceOverlay.opacity(fillAlpha)))
        if let borderColor {
            context.stroke(shape, with: .color(borderColor.opacity(0.55)), lineWidth: 0.8)
        }
        context.draw(resolvedText, at: center, anchor: .center)
    }

    /// 【业务意图】：在星图或轨道图上直接绘制无胶囊轻量标注文字（适用于星座名称或网格曲线标签）。
    /// 【边界条件】：允许选择对齐方式及透明度。
    /// 【副作用说明】：绘制文本。
    public static func drawCrispText(
        in context: inout GraphicsContext,
        text: String,
        at point: CGPoint,
        color: Color,
        fontSize: CGFloat = 10.0,
        weight: Font.Weight = .medium,
        design: Font.Design = .default,
        anchor: UnitPoint = .center
    ) {
        guard !text.isEmpty else { return }
        let resolved = context.resolve(
            Text(text)
                .font(.system(size: fontSize, weight: weight, design: design))
                .foregroundColor(color)
        )
        context.draw(resolved, at: point, anchor: anchor)
    }

    /// 【业务意图】：绘制星体黑体辐射点光斑与亮星衍射四芒星芒，白昼档案模式下自动加绘细炭黑轮廓防白底隐身。
    /// 【边界条件】：半径安全钳制至少 `1.0pt`；仅当 `drawsSpikes` 为真时绘制四向十字衍射芒线。
    /// 【副作用说明】：在画布绘制光晕、星核及可选芒线。
    public static func drawStarBody(
        in context: inout GraphicsContext,
        center: CGPoint,
        coreRadius: CGFloat,
        starColor: Color,
        theme: ApsisTheme,
        drawsHalo: Bool,
        drawsSpikes: Bool,
        isSelected: Bool
    ) {
        let r = max(1.0, coreRadius)

        if isSelected {
            let ringRadius = r + 7.5
            let ringRect = CGRect(
                x: center.x - ringRadius,
                y: center.y - ringRadius,
                width: ringRadius * 2.0,
                height: ringRadius * 2.0
            )
            context.stroke(
                Path(ellipseIn: ringRect),
                with: .color(theme.colors.accentGold),
                lineWidth: 1.4
            )
        }

        if drawsHalo && theme.isDark {
            let haloR = r * 3.1
            let haloRect = CGRect(
                x: center.x - haloR,
                y: center.y - haloR,
                width: haloR * 2.0,
                height: haloR * 2.0
            )
            let gradient = Gradient(colors: [
                starColor.opacity(0.42),
                starColor.opacity(0.12),
                Color.clear
            ])
            context.fill(
                Path(ellipseIn: haloRect),
                with: .radialGradient(
                    gradient,
                    center: center,
                    startRadius: r * 0.4,
                    endRadius: haloR
                )
            )
        }

        if drawsSpikes {
            let spikeSpan = r * (theme.isDark ? 3.8 : 2.8)
            var spikes = Path()
            spikes.move(to: CGPoint(x: center.x - spikeSpan, y: center.y))
            spikes.addLine(to: CGPoint(x: center.x + spikeSpan, y: center.y))
            spikes.move(to: CGPoint(x: center.x, y: center.y - spikeSpan))
            spikes.addLine(to: CGPoint(x: center.x, y: center.y + spikeSpan))
            let spikeColor = theme.isDark
                ? starColor.opacity(0.68)
                : theme.colors.inkPrimary.opacity(0.45)
            context.stroke(spikes, with: .color(spikeColor), lineWidth: 0.75)
        }

        let coreRect = CGRect(
            x: center.x - r,
            y: center.y - r,
            width: r * 2.0,
            height: r * 2.0
        )
        if theme.isDark {
            context.fill(Path(ellipseIn: coreRect), with: .color(starColor))
        } else {
            // 白昼星历图下外圈保留碳墨边，内芯保真呈现恒星黑体色度
            context.fill(Path(ellipseIn: coreRect), with: .color(starColor))
            context.stroke(
                Path(ellipseIn: coreRect),
                with: .color(theme.colors.inkPrimary.opacity(0.68)),
                lineWidth: 0.75
            )
        }
    }

    /// 【业务意图】：在曲线图中绘制带有横纵参考刻度网格及零基线的直角坐标系。
    /// 【边界条件】：矩形区域宽高小于 `20pt` 时安全跳过。
    /// 【副作用说明】：绘制参考网格与零值线。
    public static func drawChartCoordinateGrid(
        in context: inout GraphicsContext,
        plotRect: CGRect,
        horizontalDivisions: Int,
        verticalDivisions: Int,
        theme: ApsisTheme,
        zeroLineY: CGFloat? = nil
    ) {
        guard plotRect.width >= 20.0, plotRect.height >= 20.0 else { return }
        let gridColor = theme.colors.gridReticle.opacity(theme.isDark ? 0.50 : 0.70)

        var gridPath = Path()
        if verticalDivisions > 1 {
            for idx in 0...verticalDivisions {
                let t = CGFloat(idx) / CGFloat(verticalDivisions)
                let x = plotRect.minX + plotRect.width * t
                gridPath.move(to: CGPoint(x: x, y: plotRect.minY))
                gridPath.addLine(to: CGPoint(x: x, y: plotRect.maxY))
            }
        }
        if horizontalDivisions > 1 {
            for idx in 0...horizontalDivisions {
                let t = CGFloat(idx) / CGFloat(horizontalDivisions)
                let y = plotRect.minY + plotRect.height * t
                gridPath.move(to: CGPoint(x: plotRect.minX, y: y))
                gridPath.addLine(to: CGPoint(x: plotRect.maxX, y: y))
            }
        }
        context.stroke(
            gridPath,
            with: .color(gridColor),
            style: StrokeStyle(lineWidth: 0.65, dash: [3.0, 4.0])
        )

        if let zeroLineY, zeroLineY >= plotRect.minY && zeroLineY <= plotRect.maxY {
            var zeroPath = Path()
            zeroPath.move(to: CGPoint(x: plotRect.minX, y: zeroLineY))
            zeroPath.addLine(to: CGPoint(x: plotRect.maxX, y: zeroLineY))
            context.stroke(
                zeroPath,
                with: .color(theme.colors.borderHairline),
                lineWidth: 1.0
            )
        }

        context.stroke(
            Path(plotRect),
            with: .color(theme.colors.borderHairline.opacity(0.8)),
            lineWidth: 0.85
        )
    }

    /// 【业务意图】：将月相照明度比例与太阳位置方向绘制为逼真的 2D 阴影月面圆盘（月相弦望凸亏与月食暗影一致呈现）。
    /// 【边界条件】：照明率 `illuminatedFraction` 钳制在 `[0, 1]`。
    /// 【副作用说明】：绘制月相几何图形。
    public static func drawLunarPhaseDisk(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        illuminatedFraction: Double,
        isWaxing: Bool,
        theme: ApsisTheme,
        tintColor: Color? = nil
    ) {
        let r = max(3.0, radius)
        let k = min(1.0, max(0.0, illuminatedFraction))
        let moonRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2.0, height: r * 2.0)

        let darkFace = theme.isDark ? Color(apsisHex: "#182238") : Color(apsisHex: "#364158")
        let litFace = tintColor ?? (theme.isDark ? Color(apsisHex: "#F4F0E6") : Color(apsisHex: "#FFF4D6"))

        context.fill(Path(ellipseIn: moonRect), with: .color(darkFace))

        // 计算月面昼夜晨昏界线椭圆的水平半轴（cos(elongation) = 1 - 2k）
        if k > 0.01 {
            let cosElong = 1.0 - 2.0 * k
            let rx = r * abs(cosElong)
            var litPath = Path()
            let sampleSteps = 28

            // 根据盈亏方向选择东缘（右）或西缘（左）为亮边缘
            let edgeSign: CGFloat = isWaxing ? 1.0 : -1.0
            for idx in 0...sampleSteps {
                let theta = -Double.pi * 0.5 + (Double(idx) / Double(sampleSteps)) * Double.pi
                let px = center.x + edgeSign * r * CGFloat(cos(theta))
                let py = center.y + r * CGFloat(sin(theta))
                if idx == 0 {
                    litPath.move(to: CGPoint(x: px, y: py))
                } else {
                    litPath.addLine(to: CGPoint(x: px, y: py))
                }
            }

            // 晨昏线内侧或凸月膨胀侧
            let terminatorSign: CGFloat = k < 0.5 ? edgeSign : -edgeSign
            for idx in stride(from: sampleSteps, through: 0, by: -1) {
                let theta = -Double.pi * 0.5 + (Double(idx) / Double(sampleSteps)) * Double.pi
                let px = center.x + terminatorSign * rx * CGFloat(cos(theta))
                let py = center.y + r * CGFloat(sin(theta))
                litPath.addLine(to: CGPoint(x: px, y: py))
            }
            litPath.closeSubpath()
            context.fill(litPath, with: .color(litFace))
        }

        context.stroke(
            Path(ellipseIn: moonRect),
            with: .color(theme.isDark ? litFace.opacity(0.65) : theme.colors.inkPrimary.opacity(0.65)),
            lineWidth: 1.0
        )
    }

    /// 【业务意图】：根据恒星 `BlackbodyColorSample` 和当前主题生成具备足够可见度的 SwiftUI `Color`。
    /// 【边界条件】：在 Ephemeris Ivory 浅色主题下对高亮度纯白恒星适当压暗对比以防丢失。
    /// 【副作用说明】：纯值映射。
    public static func displayColor(
        forStar sample: BlackbodyColorSample,
        in theme: ApsisTheme
    ) -> Color {
        if theme.isDark {
            return Color(.sRGB, red: sample.sRGB.x, green: sample.sRGB.y, blue: sample.sRGB.z, opacity: 1.0)
        } else {
            // 白昼档案纸面上稍微加深亮度，保证蓝白星与黄白星色调可辨
            let r = sample.sRGB.x * 0.78 + 0.08
            let g = sample.sRGB.y * 0.76 + 0.08
            let b = sample.sRGB.z * 0.80 + 0.08
            return Color(.sRGB, red: min(1.0, r), green: min(1.0, g), blue: min(1.0, b), opacity: 1.0)
        }
    }

    /// 【业务意图】：将公历年内天序（1...365）格式化为简洁纯英文月份日期串（如 `"Jun 21"`、`"Dec 21"`）。
    /// 【边界条件】：支持任意 `1.0...366.0` 环绕天数。
    /// 【副作用说明】：纯函数。
    public static func shortMonthDayLabel(forDayOfYear dayOfYear: Double) -> String {
        CelestialDateLabelFormatter.shortMonthDayLabel(forDayOfYear: dayOfYear)
    }

    /// 【业务意图】：将十进制度小数小时（如 `15.43`）格式化为 `15h 26m` 纯英文时钟长度文本。
    /// 【边界条件】：小时数钳制在 `[0, 24]`。
    /// 【副作用说明】：纯函数。
    public static func formatHoursMinutes(_ decimalHours: Double) -> String {
        let clamped = min(24.0, max(0.0, decimalHours))
        let totalMinutes = Int((clamped * 60.0).rounded())
        let h = totalMinutes / 60
        let m = totalMinutes % 60
        return String(format: "%dh %02dm", h, m)
    }
}

/// 【职责说明】：为天球实验室多个绘图画布提供统一的圆角框、背景底色与高对比描边修饰能力，消除跨子视图重复样式链。
/// 【设计模式】：SwiftUI 视图装饰器扩展（Shared View Modifier Extension）。
/// 【设计原则】：遵循 DRY 零重复与开闭原则(OCP)。
public extension View {
    /// 【业务意图】：将任意天球物理 `Canvas` 封装为高度一致的微凹视口边框（支持高亮故障警报框）。
    /// 【边界条件】：`height` 安全兜底不少于 `80pt`；自动适配双主题画布底色透明度。
    /// 【副作用说明】：无。
    @MainActor
    func apsisLabCanvasViewport(
        height: CGFloat,
        theme: ApsisTheme,
        borderColor: Color? = nil,
        borderWidth: CGFloat = 0.85
    ) -> some View {
        self
            .frame(height: max(80.0, height))
            .background(theme.colors.canvasVoid.opacity(theme.isDark ? 0.65 : 0.85))
            .clipShape(RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(borderColor ?? theme.colors.borderHairline, lineWidth: borderWidth)
            )
    }

    /// 【业务意图】：将紧凑按钮标签包装为统一的天文台触控药丸徽章，兼顾激活高亮与闲置微灰对比。
    /// 【边界条件】：垂直内边距与描边宽度固定协调。
    /// 【副作用说明】：无。
    @MainActor
    func apsisLabPillChipChrome(
        theme: ApsisTheme,
        isHighlighted: Bool,
        accentColor: Color,
        horizontalPadding: CGFloat = 12.0,
        verticalPadding: CGFloat = 7.0
    ) -> some View {
        self
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background(
                Capsule(style: .continuous)
                    .fill(isHighlighted ? theme.colors.surfaceElevated : theme.colors.surfacePrimary)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(isHighlighted ? accentColor : theme.colors.borderHairline, lineWidth: isHighlighted ? 1.2 : 0.85)
            )
            .frame(minWidth: theme.layout.minimumTouchTarget, minHeight: theme.layout.minimumTouchTarget)
            .contentShape(Rectangle())
    }
}
