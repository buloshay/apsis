import SwiftUI

/// 【职责说明】：渲染轨道机动脉冲、12 项任务预设轮播、游标时间轴、四积分器守恒对比以及费曼课程实测验收横幅。
/// 【设计模式】：复合仪表控制台视图（Composite Instrument Console View）。
/// 【设计原则】：遵循单一职责原则(SRP)与迪米特法则(LoD)，全部控件事件经由 `OrbitalWorkbenchViewModel` 与 `CommandHistoryStack` 闭环调度。
public struct ManeuverBurnConsoleView: View {
    @Environment(\.apsisTheme) private var theme

    @Bindable private var viewModel: OrbitalWorkbenchViewModel
    private let onOpenFeynmanLesson: (String) -> Void

    @State private var targetHohmannAltitudeKm: Double = 35_786.0

    /// 【业务意图】：初始化机动变轨控制台面板。
    /// 【边界条件】：传入视图模型与费曼回流跳转闭包。
    /// 【副作用说明】：无。
    public init(
        viewModel: OrbitalWorkbenchViewModel,
        onOpenFeynmanLesson: @escaping (String) -> Void
    ) {
        self.viewModel = viewModel
        self.onOpenFeynmanLesson = onOpenFeynmanLesson
    }

    /// 渲染机动控制台全套交互仪表区块，并在窄屏（393pt）及 iPad 380pt 侧栏下自动折叠适配避免文本裁剪。
    ///
    /// - 【业务意图】：把“直观滑块 -> 物理轨道即时重算 -> 撤销/重做 -> 验收验证”集成为连贯的实验室操纵台。
    /// - 【边界条件】：使用 `ViewThatFits` 与等宽数字防止数值变化引起的布局抖动。
    /// - 【副作用说明】：交互动作直接写入可撤销命令历史栈。
    public var body: some View {
        VStack(alignment: .leading, spacing: 8.0) {
            if let lessonID = viewModel.activeLessonID,
               let seed = viewModel.activeLessonSeed {
                verificationGoalBanner(lessonID: lessonID, seed: seed)
            }

            missionPresetCarouselSection

            burnNodeControlSection

            vernierTimeScrubberCard

            integratorComparisonSection

            analyticalTransferPlannerCard
        }
    }

    // MARK: - 1. Live Verification Goal Banner (Launched from Feynman Lesson)

    private func verificationGoalBanner(lessonID: String, seed: LessonSimulationSeed) -> some View {
        let eval = viewModel.verificationResult
        let passed = eval?.passed ?? false
        let statusColor = passed ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable
        let borderColor = passed ? theme.colors.semanticEmerald : theme.colors.accentGold

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(spacing: theme.layout.spacingXS) {
                Image(systemName: passed ? "checkmark.seal.fill" : "target")
                    .font(.system(size: 15.0, weight: .semibold))
                    .foregroundStyle(statusColor)

                Text("\(lessonID) · LIVE VERIFICATION GOAL")
                    .apsisTextStyle(.telemetryAxis, color: statusColor, clampDynamicType: true)
                    .lineLimit(1)

                Spacer(minLength: theme.layout.spacingXS)

                Text(passed ? "VERIFIED" : "IN PROGRESS")
                    .apsisTextStyle(.badgeCounter, color: statusColor, clampDynamicType: true)
                    .padding(.horizontal, 8.0)
                    .padding(.vertical, 3.0)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }
            }

            Text(seed.verificationGoalDescription)
                .apsisTextStyle(.bodyProse, color: theme.colors.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)

            if let eval {
                Text(eval.diagnosticSummary)
                    .apsisTextStyle(.captionMeta, color: statusColor)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: theme.layout.spacingXS) {
                Button {
                    onOpenFeynmanLesson(lessonID)
                } label: {
                    HStack(spacing: 6.0) {
                        Image(systemName: "text.bubble.fill")
                            .font(.system(size: 12.0, weight: .semibold))
                        Text(passed ? "Continue to Teach-Back" : "Return to \(lessonID) Studio")
                            .font(.system(.subheadline, design: .default, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(theme.colors.onAccentInk)
                    .padding(.horizontal, 14.0)
                    .frame(minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous)
                            .fill(passed ? theme.colors.semanticEmeraldReadable : theme.colors.accentGoldReadable)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("apsis.orbital.returnToFeynman")

                Spacer(minLength: 0.0)
            }
            .padding(.top, 2.0)
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(
            tone: .elevated,
            showCornerTicks: true,
            accentBorderColor: borderColor.opacity(0.75)
        )
        .apsisGlow(
            color: borderColor,
            isActive: passed,
            intensity: .verified,
            pulse: false,
            cornerRadius: theme.layout.radiusCard
        )
    }

    // MARK: - 2. 12 Mission Catalog Presets Carousel

    private var activeCategoryShortLabel: String {
        switch viewModel.selectedPresetCategory {
        case nil: return "All"
        case .earthOrbitOperations: return "Earth Orbit"
        case .orbitalTransfers: return "Transfers"
        case .deepSpaceAndInterplanetary: return "Deep Space"
        }
    }

    private var activeCategorySubtitle: String {
        switch viewModel.selectedPresetCategory {
        case nil: return "All Categories"
        case .earthOrbitOperations: return "Earth Orbit"
        case .orbitalTransfers: return "Transfers"
        case .deepSpaceAndInterplanetary: return "Deep Space"
        }
    }

    private func categoryPillTitle(for category: MissionPresetCategory) -> String {
        switch category {
        case .earthOrbitOperations: return "Earth Orbit"
        case .orbitalTransfers: return "Transfers"
        case .deepSpaceAndInterplanetary: return "Deep Space"
        }
    }

    private var missionPresetCarouselSection: some View {
        VStack(alignment: .leading, spacing: 5.0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6.0) {
                    Text("MISSIONS (12)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)

                    Text("· \(activeCategoryShortLabel)")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)

                    Spacer(minLength: 4.0)

                    Text(viewModel.workbenchState.missionProfile.spacecraftName)
                        .apsisTextStyle(.captionMeta, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }

                VStack(alignment: .leading, spacing: 2.0) {
                    HStack(spacing: theme.layout.spacingXS) {
                        Text("MISSIONS (12)")
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary, clampDynamicType: true)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)

                        Spacer(minLength: 4.0)

                        Text(activeCategorySubtitle)
                            .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted, clampDynamicType: true)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    Text(viewModel.workbenchState.missionProfile.spacecraftName)
                        .apsisTextStyle(.captionMeta, color: theme.colors.accentGoldReadable, clampDynamicType: true)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            // 分类筛选胶囊行
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5.0) {
                    categoryFilterPill(title: "All (12)", category: nil)
                    ForEach(MissionPresetCategory.allCases, id: \.self) { category in
                        categoryFilterPill(title: categoryPillTitle(for: category), category: category)
                    }
                }
            }

            // 12 项任务水平卡片滑廊
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: theme.layout.spacingXS) {
                    ForEach(viewModel.filteredMissionPresets) { preset in
                        presetPillCard(preset)
                    }
                }
                .padding(.vertical, 1.0)
            }
        }
        .padding(.horizontal, theme.layout.spacingSM)
        .padding(.vertical, 7.0)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func categoryFilterPill(title: String, category: MissionPresetCategory?) -> some View {
        let isSelected = viewModel.selectedPresetCategory == category
        return Button {
            viewModel.selectedPresetCategory = category
        } label: {
            Text(title)
                .font(.system(size: 11.0, weight: .semibold, design: .default))
                .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkSecondary)
                .padding(.horizontal, 9.0)
                .frame(minHeight: 24.0)
                .background {
                    Capsule(style: .continuous)
                        .fill(isSelected ? theme.colors.accentCyanReadable : theme.colors.surfacePrimary)
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                        }
                }
        }
        .buttonStyle(.plain)
    }

    private func presetPillCard(_ preset: MissionPresetDescriptor) -> some View {
        let isSelected = viewModel.selectedPresetID.lowercased() == preset.id.lowercased()
            || viewModel.workbenchState.missionProfile.name == preset.title
        let accent = isSelected ? theme.colors.accentGold : theme.colors.borderHairline

        return Button {
            viewModel.selectMissionPreset(preset.id)
        } label: {
            VStack(alignment: .leading, spacing: 2.0) {
                HStack(spacing: 5.0) {
                    Circle()
                        .fill(isSelected ? theme.colors.accentGold : theme.colors.accentCyan.opacity(0.65))
                        .frame(width: 6.0, height: 6.0)

                    Text(preset.category.displayTitle.uppercased())
                        .apsisTextStyle(.telemetryAxis, color: isSelected ? theme.colors.accentGoldReadable : theme.colors.inkMuted, clampDynamicType: true)
                        .lineLimit(1)
                }

                Text(preset.title)
                    .font(.system(size: 14.0, weight: .semibold, design: .serif))
                    .foregroundStyle(theme.colors.inkPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Text(preset.subtitle)
                    .font(.system(size: 10.5, weight: .regular, design: .default))
                    .foregroundStyle(theme.colors.inkSecondary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: 256.0, alignment: .topLeading)
            .padding(.horizontal, 10.0)
            .padding(.vertical, 5.5)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(isSelected ? theme.colors.surfaceOverlay : theme.colors.surfacePrimary)
            }
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(accent, lineWidth: isSelected ? 1.5 : theme.layout.hairlineWidth)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Load mission preset \(preset.title)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("apsis.orbital.preset.\(preset.id)")
    }

    // MARK: - 4. Vernier Time Scrubber & Playback Control

    private var vernierTimeScrubberCard: some View {
        let totalDur = viewModel.workbenchState.missionProfile.simulationDurationSeconds
        let currentSec = viewModel.workbenchState.scrubberFraction * totalDur
        let nodes = viewModel.workbenchState.missionProfile.burnNodes

        return VStack(alignment: .leading, spacing: 6.0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    Text("EPHEMERIS TIME SCRUBBER")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                    Spacer(minLength: 4.0)

                    Text("T+ \(OrbitalFormattingHelpers.formatDuration(currentSec)) / \(OrbitalFormattingHelpers.formatDuration(totalDur))")
                        .apsisTextStyle(.telemetryValue, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .fixedSize(horizontal: true, vertical: false)
                }

                VStack(alignment: .leading, spacing: 3.0) {
                    Text("EPHEMERIS TIME SCRUBBER")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)
                    Text("T+ \(OrbitalFormattingHelpers.formatDuration(currentSec)) / \(OrbitalFormattingHelpers.formatDuration(totalDur))")
                        .apsisTextStyle(.telemetryValue, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                }
            }

            HStack(spacing: theme.layout.spacingXS) {
                // Play/Pause 44pt 按钮
                Button {
                    viewModel.togglePlayback()
                } label: {
                    Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 14.0, weight: .bold))
                        .foregroundStyle(theme.colors.onAccentInk)
                        .frame(width: theme.layout.minimumTouchTarget, height: theme.layout.minimumTouchTarget)
                        .background {
                            Circle()
                                .fill(viewModel.isPlaying ? theme.colors.accentGoldReadable : theme.colors.accentCyanReadable)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.isPlaying ? "Pause Orbit Playback" : "Play Orbit Playback")
                .accessibilityIdentifier("apsis.orbital.playbackToggle")

                // 游标卡尺时间滑动轨
                vernierTimelineTrack(
                    fraction: viewModel.workbenchState.scrubberFraction,
                    durationSeconds: totalDur,
                    burnNodes: nodes
                )

                // 倍速按钮
                Button {
                    viewModel.cyclePlaybackSpeed()
                } label: {
                    Text(viewModel.playbackSpeed.badgeLabel)
                        .apsisTextStyle(.badgeCounter, color: theme.colors.inkPrimary, clampDynamicType: true)
                        .padding(.horizontal, 10.0)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Cycle Playback Speed, currently \(viewModel.playbackSpeed.badgeLabel)")
            }
        }
        .padding(.horizontal, theme.layout.spacingMD)
        .padding(.vertical, 10.0)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func vernierTimelineTrack(
        fraction: Double,
        durationSeconds: Double,
        burnNodes: [ManeuverBurnNode]
    ) -> some View {
        GeometryReader { geometry in
            let width = max(geometry.size.width, 40.0)
            let inset: CGFloat = 10.0
            let span = max(width - inset * 2.0, 20.0)
            let cursorX = inset + CGFloat(min(1.0, max(0.0, fraction))) * span

            Canvas(rendersAsynchronously: false) { context, size in
                let midY = size.height * 0.5
                let railRect = CGRect(x: inset, y: midY - 3.5, width: span, height: 7.0)
                let railPath = RoundedRectangle(cornerRadius: 3.5, style: .continuous).path(in: railRect)
                context.fill(railPath, with: .color(theme.colors.surfacePrimary))
                context.stroke(railPath, with: .color(theme.colors.borderHairline), lineWidth: 0.85)

                // 进度激活条
                let fillW = max(0.0, cursorX - inset)
                if fillW > 1.0 {
                    let activeRect = CGRect(x: inset, y: midY - 3.5, width: fillW, height: 7.0)
                    context.fill(
                        RoundedRectangle(cornerRadius: 3.5, style: .continuous).path(in: activeRect),
                        with: .color(theme.colors.accentCyan.opacity(0.85))
                    )
                }

                // 游标细刻度线
                let tickCount = 24
                for idx in 0...tickCount {
                    let tx = inset + (CGFloat(idx) / CGFloat(tickCount)) * span
                    let isMajor = idx % 6 == 0
                    var tick = Path()
                    tick.move(to: CGPoint(x: tx, y: midY + 6.0))
                    tick.addLine(to: CGPoint(x: tx, y: midY + (isMajor ? 12.0 : 9.0)))
                    context.stroke(
                        tick,
                        with: .color(isMajor ? theme.colors.inkMuted : theme.colors.gridReticle),
                        lineWidth: isMajor ? 1.0 : 0.7
                    )
                }

                // 机动节点点火时间菱形标记
                for node in burnNodes where durationSeconds > 1.0 {
                    let f = min(1.0, max(0.0, node.triggerEpochSeconds / durationSeconds))
                    let nx = inset + CGFloat(f) * span
                    var marker = Path()
                    marker.move(to: CGPoint(x: nx, y: midY - 12.0))
                    marker.addLine(to: CGPoint(x: nx + 3.5, y: midY - 7.0))
                    marker.addLine(to: CGPoint(x: nx - 3.5, y: midY - 7.0))
                    marker.closeSubpath()
                    context.fill(
                        marker,
                        with: .color(node.isEnabled ? theme.colors.accentGold : theme.colors.inkMuted)
                    )
                }

                // 机械游标卡尺指针
                let thumbRect = CGRect(x: cursorX - 7.0, y: midY - 11.0, width: 14.0, height: 22.0)
                let thumbShape = RoundedRectangle(cornerRadius: 4.5, style: .continuous).path(in: thumbRect)
                context.fill(thumbShape, with: .color(theme.colors.surfaceOverlay))
                context.stroke(thumbShape, with: .color(theme.colors.accentCyan), lineWidth: 1.6)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0.0, coordinateSpace: .local)
                    .onChanged { value in
                        let raw = Double((value.location.x - inset) / span)
                        viewModel.updateScrubberFraction(raw)
                    }
            )
        }
        .frame(height: theme.layout.minimumTouchTarget)
        .accessibilityLabel("Orbital Time Scrubber")
        .accessibilityValue("\(Int((fraction * 100.0).rounded())) percent")
    }

    // MARK: - 5. Burn Node Selector & Delta-V Instrument Sliders

    private var burnNodeControlSection: some View {
        let nodes = viewModel.workbenchState.missionProfile.burnNodes
        let activeNode = viewModel.activeBurnNode
        let maxEpoch = max(120.0, viewModel.workbenchState.missionProfile.simulationDurationSeconds)

        let progradeBinding = Binding<Double>(
            get: { viewModel.activeBurnNode.deltaVProgradeMetersPerSec },
            set: { viewModel.updateProgradeDeltaV($0) }
        )
        let normalBinding = Binding<Double>(
            get: { viewModel.activeBurnNode.deltaVNormalMetersPerSec },
            set: { viewModel.updateNormalDeltaV($0) }
        )
        let radialBinding = Binding<Double>(
            get: { viewModel.activeBurnNode.deltaVRadialMetersPerSec },
            set: { viewModel.updateRadialDeltaV($0) }
        )
        let epochBinding = Binding<Double>(
            get: { viewModel.activeBurnNode.triggerEpochSeconds },
            set: { viewModel.updateSelectedBurnTriggerEpoch($0) }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            HStack(spacing: theme.layout.spacingXS) {
                Text("MANEUVER NODES")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer(minLength: 0.0)

                Button {
                    viewModel.addManeuverBurnNode()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13.0, weight: .bold))
                        .foregroundStyle(theme.colors.accentCyanReadable)
                        .apsisTactileControlChrome(theme: theme)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add Maneuver Burn Node")

                Button {
                    viewModel.toggleSelectedBurnNodeEnabled()
                } label: {
                    Image(systemName: activeNode.isEnabled ? "bolt.fill" : "bolt.slash")
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(activeNode.isEnabled ? theme.colors.semanticEmeraldReadable : theme.colors.inkMuted)
                        .apsisTactileControlChrome(theme: theme)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(activeNode.isEnabled ? "Bypass Burn Node" : "Enable Burn Node")

                Button {
                    viewModel.removeSelectedBurnNode()
                } label: {
                    Image(systemName: nodes.count > 1 ? "trash" : "arrow.counterclockwise")
                        .font(.system(size: 13.0, weight: .semibold))
                        .foregroundStyle(theme.colors.semanticCoralReadable)
                        .apsisTactileControlChrome(theme: theme)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(nodes.count > 1 ? "Remove Burn Node" : "Zero Burn Node")
            }

            if !nodes.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6.0) {
                        ForEach(Array(nodes.enumerated()), id: \.element.id) { idx, node in
                            burnNodeChip(index: idx, node: node)
                        }
                    }
                }
            }

            // 顺行/逆行 Δv 精密游标滑块
            DeltaVThrottleSlider(
                title: "Prograde / Retrograde Δv",
                value: progradeBinding,
                range: -4_000.0...4_500.0,
                step: 5.0,
                unitSymbol: "m/s",
                negativePoleLabel: "RETROGRADE",
                positivePoleLabel: "PROGRADE",
                detentValue: 0.0,
                decimalPlaces: 0
            )

            // 法向轨道倾角变面 Δv 滑块
            DeltaVThrottleSlider(
                title: "Normal (Plane-Change) Δv",
                value: normalBinding,
                range: -2_500.0...2_500.0,
                step: 5.0,
                unitSymbol: "m/s",
                negativePoleLabel: "ANTI-NORMAL",
                positivePoleLabel: "NORMAL",
                detentValue: 0.0,
                decimalPlaces: 0
            )

            // 径向 Δv 滑块
            DeltaVThrottleSlider(
                title: "Radial Axis Δv",
                value: radialBinding,
                range: -2_000.0...2_000.0,
                step: 5.0,
                unitSymbol: "m/s",
                negativePoleLabel: "RADIAL IN",
                positivePoleLabel: "RADIAL OUT",
                detentValue: 0.0,
                decimalPlaces: 0
            )

            // 点火时刻旋钮（演示奥伯特近拱点 vs 远拱点点火触发相位）
            OrbitalDialControl(
                title: "Burn Trigger Epoch",
                subtitle: "Shift ignition between fast periapsis and slow apoapsis",
                value: epochBinding,
                range: 0.0...maxEpoch,
                step: max(10.0, maxEpoch / 120.0),
                fineStep: max(5.0, maxEpoch / 240.0),
                wrapsAround: false,
                unitSymbol: "s",
                decimalPlaces: 0,
                diameter: 146.0
            )
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: true)
    }

    private func burnNodeChip(index: Int, node: ManeuverBurnNode) -> some View {
        let isSelected = index == viewModel.selectedBurnNodeIndex
        let dvTotal = OrbitalFormattingHelpers.groupedInteger(node.totalDeltaVMetersPerSec)

        return Button {
            viewModel.selectBurnNode(at: index, jumpScrubberToNode: true)
        } label: {
            VStack(alignment: .leading, spacing: 2.0) {
                Text("NODE #\(index + 1) · \(node.isEnabled ? "ACTIVE" : "BYPASS")")
                    .apsisTextStyle(.telemetryAxis, color: isSelected ? theme.colors.onAccentInk : theme.colors.inkMuted, clampDynamicType: true)
                Text("\(node.label) (\(dvTotal) m/s)")
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? theme.colors.onAccentInk : theme.colors.inkPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 11.0)
            .padding(.vertical, 7.0)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(isSelected ? theme.colors.accentCyanReadable : theme.colors.surfaceElevated)
                    .overlay {
                        RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                            .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
                    }
            }
        }
        .buttonStyle(.plain)
        .opacity(node.isEnabled ? 1.0 : 0.65)
    }

    // MARK: - 6. 4-Integrator Selector & Yoshida-4 vs RK4 Drift Comparison

    private var integratorComparisonSection: some View {
        let integratorBinding = Binding<OrbitalIntegratorKind>(
            get: { viewModel.workbenchState.missionProfile.integratorKind },
            set: { viewModel.selectIntegrator($0) }
        )
        let options: [PrecisionSegmentedOption<OrbitalIntegratorKind>] = [
            PrecisionSegmentedOption(value: .keplerAnalytic, title: "Kepler", systemImage: "function"),
            PrecisionSegmentedOption(value: .velocityVerlet, title: "Verlet", systemImage: "waveform.path"),
            PrecisionSegmentedOption(value: .rk4, title: "RK4", systemImage: "chart.line.uptrend.xyaxis"),
            PrecisionSegmentedOption(value: .yoshidaSymplectic4, title: "Yoshida-4", systemImage: "atom")
        ]

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            HStack {
                Text("NUMERICAL INTEGRATOR STRATEGY")
                    .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

                Spacer()

                Button {
                    viewModel.runIntegratorBenchmark()
                } label: {
                    Text(viewModel.isBenchmarkExpanded ? "Refresh Drift" : "Compare All 4")
                        .apsisTextStyle(.badgeCounter, color: theme.colors.accentCyanReadable, clampDynamicType: true)
                        .padding(.horizontal, 10.0)
                        .padding(.vertical, 5.0)
                        .apsisTactileControlChrome(theme: theme, isCapsule: true, enforceMinimumTouchTarget: false)
                }
                .buttonStyle(.plain)
            }

            PrecisionSegmentedControl(
                options: options,
                selection: integratorBinding,
                accentTone: .cyan,
                accessibilityTitle: "Orbital Numerical Integrator"
            )

            if let report = viewModel.integratorBenchmarkReport {
                integratorSummaryCallout(report: report)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func integratorSummaryCallout(report: IntegratorBenchmarkReport) -> some View {
        let yoshida = report.entries.first(where: { $0.kind == .yoshidaSymplectic4 })
        let rk4 = report.entries.first(where: { $0.kind == .rk4 })

        return VStack(alignment: .leading, spacing: theme.layout.spacingXS) {
            Text(report.summaryNote)
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let yoshida, let rk4 {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: theme.layout.spacingXS) {
                        TelemetryReadoutBadge(
                            label: "Yoshida-4 ΔE",
                            value: OrbitalFormattingHelpers.formatScientificDrift(yoshida.invariantReport.maxRelativeEnergyDrift),
                            tone: .emerald
                        )
                        TelemetryReadoutBadge(
                            label: "RK4 ΔE",
                            value: OrbitalFormattingHelpers.formatScientificDrift(rk4.invariantReport.maxRelativeEnergyDrift),
                            tone: .coral
                        )
                    }

                    VStack(alignment: .leading, spacing: 6.0) {
                        TelemetryReadoutBadge(
                            label: "Yoshida-4 Max Energy Drift",
                            value: OrbitalFormattingHelpers.formatScientificDrift(yoshida.invariantReport.maxRelativeEnergyDrift),
                            tone: .emerald
                        )
                        TelemetryReadoutBadge(
                            label: "Non-Symplectic RK4 Drift",
                            value: OrbitalFormattingHelpers.formatScientificDrift(rk4.invariantReport.maxRelativeEnergyDrift),
                            tone: .coral
                        )
                    }
                }
            }

            if viewModel.isBenchmarkExpanded {
                VStack(spacing: 0.0) {
                    ForEach(Array(report.entries.enumerated()), id: \.element.kind) { idx, entry in
                        let driftStr = OrbitalFormattingHelpers.formatScientificDrift(entry.invariantReport.maxRelativeEnergyDrift)
                        let hStr = OrbitalFormattingHelpers.formatScientificDrift(entry.invariantReport.maxRelativeAngularMomentumDrift)
                        TelemetryReadoutRow(
                            item: TelemetryItem(
                                id: "bench.\(entry.kind.rawValue)",
                                label: "\(entry.displayName) (O\(entry.accuracyOrder))",
                                value: "ΔE \(driftStr)",
                                unit: "Δh \(hStr)",
                                tone: entry.isSymplectic ? .emerald : .coral
                            ),
                            showsBottomHairline: idx < report.entries.count - 1
                        )
                    }
                }
                .padding(.top, 4.0)
            }
        }
        .padding(theme.layout.spacingSM)
        .apsisInstrumentBezel(tone: .recessed, showCornerTicks: false)
    }

    // MARK: - 7. Analytical Hohmann / Bi-Elliptic & Oberth Quick Planner

    private var analyticalTransferPlannerCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("ORBITAL TRANSFER & OBERTH PLANNER")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkSecondary)

            if let comp = viewModel.maneuverComparison {
                Text(comp.transferRegimeSummary)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Hohmann 2-Burn Total Δv",
                        value: OrbitalFormattingHelpers.groupedInteger(comp.hohmannDeltaVMps),
                        unit: "m/s",
                        tone: .cyan
                    )
                )

                TelemetryReadoutRow(
                    item: TelemetryItem(
                        label: "Bi-Elliptic 3-Burn Total Δv",
                        value: OrbitalFormattingHelpers.groupedInteger(comp.biEllipticDeltaVMps),
                        unit: "m/s",
                        tone: comp.biEllipticSavingsMps > 0.0 ? .emerald : .gold
                    )
                )

                if let oberth = comp.oberthAnalysis {
                    TelemetryReadoutRow(
                        item: TelemetryItem(
                            label: "Oberth Deep/High Energy Ratio",
                            value: String(format: "%.2f×", oberth.deepToHighEnergyRatio),
                            unit: "gain",
                            tone: .gold
                        ),
                        showsBottomHairline: false
                    )
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    plannerActionButton(
                        title: "Inject Hohmann GEO",
                        systemImage: "arrow.up.right.circle.fill",
                        tone: theme.colors.accentCyanReadable
                    ) {
                        viewModel.applyPlannedHohmannTransfer(targetAltitudeKm: targetHohmannAltitudeKm)
                    }

                    plannerActionButton(
                        title: "Inject 20× Bi-Elliptic",
                        systemImage: "arrow.triangle.branch",
                        tone: theme.colors.accentGoldReadable
                    ) {
                        viewModel.applyPlannedBiEllipticTransfer(targetRadiusMultiple: 20.0, intermediateMultiplier: 2.0)
                    }
                }

                VStack(spacing: theme.layout.spacingXS) {
                    plannerActionButton(
                        title: "Inject Hohmann LEO→GEO",
                        systemImage: "arrow.up.right.circle.fill",
                        tone: theme.colors.accentCyanReadable
                    ) {
                        viewModel.applyPlannedHohmannTransfer(targetAltitudeKm: targetHohmannAltitudeKm)
                    }

                    plannerActionButton(
                        title: "Inject 20× Bi-Elliptic Detour",
                        systemImage: "arrow.triangle.branch",
                        tone: theme.colors.accentGoldReadable
                    ) {
                        viewModel.applyPlannedBiEllipticTransfer(targetRadiusMultiple: 20.0, intermediateMultiplier: 2.0)
                    }
                }
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func plannerActionButton(
        title: String,
        systemImage: String,
        tone: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6.0) {
                Image(systemName: systemImage)
                    .font(.system(size: 13.0, weight: .semibold))
                Text(title)
                    .font(.system(.caption, design: .default, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(theme.colors.onAccentInk)
            .padding(.horizontal, 12.0)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(tone)
            }
        }
        .buttonStyle(.plain)
    }
}
