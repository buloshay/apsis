import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 【职责说明】：提供观测台系统设置、实时主题切换（Midnight / Ivory / System）、物理仿真默认策略、感官开关及 Study Dossier Markdown 导出预览工作单。
/// 【设计模式】：模态设置与档案导出工作单（Settings & Export Dossier Sheet）。
/// 【设计原则】：遵循单一职责原则(SRP)、依赖倒置原则(DIP)与双主题 WCAG 对比度合规标准。
public struct ObservatorySettingsDossierSheet: View {
    @Environment(\.apsisTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Bindable private var viewModel: ObservatoryAtlasViewModel
    private let currentThemeMode: ApsisThemeMode
    private let onApplyThemePreference: (ThemeAppearancePreference) -> Void

    @State private var copiedFeedbackText: String?

    /// 【业务意图】：构建设置与研究档案导出模态面板。
    /// 【边界条件】：通过 `onApplyThemePreference` 回调实时通知根视口刷新主题，同时写入 `viewModel` 持久化设置。
    /// 【副作用说明】：在设置更改时异步持久化偏好并触发事件总线。
    public init(
        viewModel: ObservatoryAtlasViewModel,
        currentThemeMode: ApsisThemeMode,
        onApplyThemePreference: @escaping (ThemeAppearancePreference) -> Void
    ) {
        self.viewModel = viewModel
        self.currentThemeMode = currentThemeMode
        self.onApplyThemePreference = onApplyThemePreference
    }

    /// 渲染主题外观卡片、感官与算法参数卡、Study Dossier Markdown 导出与归档健康检查区块。
    ///
    /// - 【业务意图】：集约化管理全部天文台硬件级参数与个人学习成果档案分享，杜绝系统默认灰底 `Form` 的同质化观感。
    /// - 【边界条件】：所有开关、步进器与导出按钮均可独立触发且在 393pt 屏幕无截断。
    /// - 【副作用说明】：无。
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.layout.spacingMD) {
                    if let banner = copiedFeedbackText ?? viewModel.statusBannerMessage {
                        statusFeedbackStrip(message: banner, isError: false)
                    }
                    if let error = viewModel.errorMessage {
                        statusFeedbackStrip(message: error, isError: true)
                    }

                    appearanceThemeCard
                    sensoryControlsCard
                    physicsDefaultsCard
                    studyDossierCard
                    integrityAndArchiveCard
                }
                .padding(theme.layout.spacingMD)
            }
            .apsisObservatoryCanvas(style: .archivalDraft, configuration: .quietEditorial, ignoresSafeArea: true)
            .navigationTitle("Settings & Study Dossier")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .accessibilityIdentifier("apsis.settings.doneButton")
                }
            }
            .alert(
                "Reset All Observatory Progress?",
                isPresented: $viewModel.isResetConfirmationPresented
            ) {
                Button("Cancel", role: .cancel) {}
                Button("Clear Progress", role: .destructive) {
                    Task {
                        await viewModel.resetAllObservatoryProgress()
                    }
                }
            } message: {
                Text("This permanently clears all 36 lesson mastery stages, Teach-Back drafts, FSRS recall intervals, and calibration samples while keeping your visual theme.")
            }
        }
    }

    // MARK: - 1. 双主题即时切换与对比度预览卡片

    private var appearanceThemeCard: some View {
        let options: [PrecisionSegmentedOption<ThemeAppearancePreference>] = [
            .init(
                value: .dark,
                title: "Midnight",
                systemImage: "moon.stars.fill",
                accessibilityIdentifier: "apsis.settings.theme.dark"
            ),
            .init(
                value: .light,
                title: "Ivory",
                systemImage: "sun.max.fill",
                accessibilityIdentifier: "apsis.settings.theme.light"
            ),
            .init(
                value: .system,
                title: "System",
                systemImage: "circle.lefthalf.filled",
                accessibilityIdentifier: "apsis.settings.theme.system"
            )
        ]

        let themeBinding = Binding<ThemeAppearancePreference>(
            get: { effectiveThemePreference },
            set: { applyThemeSelection($0) }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            if horizontalSizeClass == .regular {
                HStack {
                    Text("OBSERVATORY APPEARANCE")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                    Spacer()
                    Text("Active: \(resolvedThemeMode.displayTitle)")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("OBSERVATORY APPEARANCE")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                    Text("Active: \(resolvedThemeMode.displayTitle)")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                }
            }

            PrecisionSegmentedControl(
                options: options,
                selection: themeBinding,
                accentTone: .gold,
                accessibilityTitle: "Theme Appearance Preference"
            )

            themePalettePreviewStrip
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private var resolvedThemeMode: ApsisThemeMode {
        currentThemeMode
    }

    private var effectiveThemePreference: ThemeAppearancePreference {
        if viewModel.activeThemePreference == .system {
            return .system
        }
        return resolvedThemeMode == .ivory ? .light : .dark
    }

    private func applyThemeSelection(_ newPreference: ThemeAppearancePreference) {
        onApplyThemePreference(newPreference)
        Task {
            await viewModel.applyThemePreference(newPreference)
        }
    }

    private var themePalettePreviewStrip: some View {
        HStack(spacing: theme.layout.spacingXS) {
            swatchChip(label: "Midnight", mode: .midnight)
            swatchChip(label: "Ivory", mode: .ivory)
        }
    }

    private func swatchChip(label: String, mode: ApsisThemeMode) -> some View {
        let previewTheme = ApsisThemeRegistry.factory(for: mode).makeTheme()
        let isActive = resolvedThemeMode == mode
        return Button {
            applyThemeSelection(mode == .midnight ? .dark : .light)
        } label: {
            HStack(spacing: 8.0) {
                HStack(spacing: 3.0) {
                    Circle().fill(previewTheme.colors.canvasVoid).frame(width: 12.0, height: 12.0)
                    Circle().fill(previewTheme.colors.accentGold).frame(width: 10.0, height: 10.0)
                    Circle().fill(previewTheme.colors.accentCyan).frame(width: 10.0, height: 10.0)
                }
                Text(label)
                    .font(.system(.caption, design: .default, weight: isActive ? .bold : .medium))
                    .foregroundStyle(previewTheme.colors.inkPrimary)
                Spacer(minLength: 0.0)
                if isActive {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13.0))
                        .foregroundStyle(previewTheme.colors.semanticEmeraldReadable)
                }
            }
            .padding(.horizontal, 10.0)
            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(previewTheme.colors.surfaceElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(
                        isActive ? previewTheme.colors.accentGold : previewTheme.colors.borderHairline,
                        lineWidth: isActive ? 1.5 : 1.0
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.settings.swatch.\(mode.rawValue)")
    }

    // MARK: - 2. 多感官触觉、声学与每日目标配置

    private var sensoryControlsCard: some View {
        let hapticsBinding = Binding<Bool>(
            get: { viewModel.settings.hapticsEnabled },
            set: { newValue in
                Task { await viewModel.updateHapticsEnabled(newValue) }
            }
        )
        let acousticsBinding = Binding<Bool>(
            get: { viewModel.settings.acousticsEnabled },
            set: { newValue in
                Task { await viewModel.updateAcousticsEnabled(newValue) }
            }
        )
        let advancedUnitsBinding = Binding<Bool>(
            get: { viewModel.settings.showAdvancedTelemetryUnits },
            set: { newValue in
                Task { await viewModel.updateAdvancedTelemetryUnits(newValue) }
            }
        )
        let goalBinding = Binding<Int>(
            get: { viewModel.settings.dailyRecallGoalCount },
            set: { newValue in
                Task { await viewModel.updateDailyRecallGoal(newValue) }
            }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("SENSORY & INSTRUMENTATION")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentCyanReadable)

            instrumentToggleRow(
                title: "CoreHaptics Tactile Detents",
                subtitle: "Orbital burn pulses, vernier ticks & mastery waveforms",
                systemImage: "iphone.radiowaves.left.and.right",
                isOn: hapticsBinding,
                identifier: "apsis.settings.hapticsToggle"
            )

            dividerLine

            instrumentToggleRow(
                title: "Procedural Observatory Acoustics",
                subtitle: "Synthesized harmonic focus chimes & caliper clicks",
                systemImage: "waveform",
                isOn: acousticsBinding,
                identifier: "apsis.settings.acousticsToggle"
            )

            dividerLine

            instrumentToggleRow(
                title: "Full SI & Ephemeris Precision Units",
                subtitle: "Show extended orbital energy, GVD & Julian telemetry",
                systemImage: "ruler",
                isOn: advancedUnitsBinding,
                identifier: "apsis.settings.unitsToggle"
            )

            dividerLine

            Stepper(value: goalBinding, in: 1...100, step: 2) {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text("Daily FSRS Recall Target: \(viewModel.settings.dailyRecallGoalCount) cards")
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                    Text("Drives daily mastery ring and reminder pace")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                }
            }
            .tint(theme.colors.accentGold)
            .accessibilityIdentifier("apsis.settings.dailyGoalStepper")
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    // MARK: - 3. 数值积分器、天空投影与费曼受众默认策略

    private var physicsDefaultsCard: some View {
        let integratorBinding = Binding<OrbitalIntegratorKind>(
            get: { viewModel.settings.preferredIntegrator },
            set: { newValue in
                Task { await viewModel.updatePreferredIntegrator(newValue) }
            }
        )
        let projectionBinding = Binding<SkyProjectionKind>(
            get: { viewModel.settings.preferredSkyProjection },
            set: { newValue in
                Task { await viewModel.updatePreferredSkyProjection(newValue) }
            }
        )
        let audienceBinding = Binding<AudienceProfile>(
            get: { viewModel.settings.defaultAudience },
            set: { newValue in
                Task { await viewModel.updateDefaultAudience(newValue) }
            }
        )

        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("SIMULATION & PEDAGOGY DEFAULTS")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)

            strategyRow(
                title: "Orbital Integrator",
                subtitle: "Symplectic Yoshida 4 preserves energy across long propagations",
                selectionTitle: viewModel.settings.preferredIntegrator.displayTitle
            ) {
                Picker("Orbital Integrator", selection: integratorBinding) {
                    ForEach(OrbitalIntegratorKind.allCases, id: \.self) { kind in
                        Text(kind.displayTitle).tag(kind)
                    }
                }
                .pickerStyle(.menu)
                .tint(theme.colors.accentCyanReadable)
                .accessibilityIdentifier("apsis.settings.integratorPicker")
            }

            dividerLine

            strategyRow(
                title: "Sky Dome Projection",
                subtitle: "Coordinate mapping used in Celestial Lab star dome",
                selectionTitle: viewModel.settings.preferredSkyProjection.displayTitle
            ) {
                Picker("Sky Projection", selection: projectionBinding) {
                    ForEach(SkyProjectionKind.allCases, id: \.self) { kind in
                        Text(kind.displayTitle).tag(kind)
                    }
                }
                .pickerStyle(.menu)
                .tint(theme.colors.accentCyanReadable)
                .accessibilityIdentifier("apsis.settings.projectionPicker")
            }

            dividerLine

            strategyRow(
                title: "Default Teach-Back Audience",
                subtitle: "Sets jargon tolerance and causal rubric expectations",
                selectionTitle: viewModel.settings.defaultAudience.displayName
            ) {
                Picker("Default Audience", selection: audienceBinding) {
                    ForEach(AudienceProfile.allCases, id: \.self) { profile in
                        Text(profile.displayName).tag(profile)
                    }
                }
                .pickerStyle(.menu)
                .tint(theme.colors.accentCyanReadable)
                .accessibilityIdentifier("apsis.settings.audiencePicker")
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: false)
    }

    // MARK: - 4. Study Dossier Markdown 导出与实时预览

    private var studyDossierCard: some View {
        VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    VStack(alignment: .leading, spacing: 2.0) {
                        Text("FEYNMAN STUDY DOSSIER (MARKDOWN)")
                            .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                        Text("Export Mastery Audit & Calibration Curve Report")
                            .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                    }
                    Spacer()
                    if viewModel.isGeneratingDossier {
                        ProgressView()
                            .tint(theme.colors.accentGoldReadable)
                    }
                }

                VStack(alignment: .leading, spacing: 4.0) {
                    Text("FEYNMAN STUDY DOSSIER (MARKDOWN)")
                        .apsisTextStyle(.telemetryAxis, color: theme.colors.accentGoldReadable)
                    Text("Export Mastery Audit & Calibration Curve Report")
                        .apsisTextStyle(.sectionHeader, color: theme.colors.inkPrimary)
                }
            }

            Text("Compiles a portable English Markdown portfolio covering all 36 lessons, your best clarity scores, FSRS spaced-recall load, and 10-bin Brier calibration diagnostics.")
                .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                Task {
                    await viewModel.generateStudyDossier()
                }
            } label: {
                dossierPrimaryActionLabel(
                    title: viewModel.studyDossierPayload == nil ? "Compile Study Dossier" : "Refresh Study Dossier",
                    systemImage: "doc.text.magnifyingglass",
                    fillColor: theme.isDark ? theme.colors.accentGold : theme.colors.accentGoldReadable
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("apsis.settings.compileDossierButton")

            if let payload = viewModel.studyDossierPayload {
                dossierSummaryAndPreview(payload)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .elevated, showCornerTicks: true)
    }

    private func dossierSummaryAndPreview(_ payload: StudyDossierPayload) -> some View {
        let columns = [GridItem(.adaptive(minimum: 112.0, maximum: 220.0), spacing: 8.0)]
        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            LazyVGrid(columns: columns, spacing: 8.0) {
                TelemetryReadoutBadge(
                    label: "Mastered",
                    value: "\(payload.masteredLessonsCount)/\(payload.totalLessons)",
                    tone: .emerald
                )
                TelemetryReadoutBadge(
                    label: "Mean Clarity",
                    value: String(format: "%.1f%%", payload.averageClarityScore),
                    tone: .cyan
                )
                TelemetryReadoutBadge(
                    label: "Brier",
                    value: String(format: "%.3f", payload.calibrationBrierScore),
                    tone: .gold
                )
            }

            ScrollView(.vertical, showsIndicators: true) {
                Text(payload.markdownReport)
                    .font(.system(size: 11.5, weight: .regular, design: .monospaced))
                    .foregroundStyle(theme.colors.inkSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .padding(10.0)
            }
            .frame(height: 185.0)
            .background {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .fill(theme.isDark ? theme.colors.canvasVoid : theme.colors.surfacePrimary)
            }
            .overlay {
                RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                    .strokeBorder(theme.colors.borderHairline, lineWidth: theme.layout.hairlineWidth)
            }
            .accessibilityIdentifier("apsis.settings.dossierMarkdownPreview")

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    copyDossierButton(markdown: payload.markdownReport)
                    shareDossierLink(markdown: payload.markdownReport)
                }

                VStack(spacing: theme.layout.spacingXS) {
                    copyDossierButton(markdown: payload.markdownReport)
                    shareDossierLink(markdown: payload.markdownReport)
                }
            }
        }
    }

    private func copyDossierButton(markdown: String) -> some View {
        Button {
            #if canImport(UIKit)
            UIPasteboard.general.string = markdown
            #endif
            copiedFeedbackText = "Study Dossier Markdown copied to clipboard."
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: "doc.on.doc")
                Text("Copy Markdown")
            }
            .font(.system(.subheadline, design: .default, weight: .medium))
            .foregroundStyle(theme.colors.inkPrimary)
            .frame(maxWidth: .infinity)
            .apsisTactileControlChrome(theme: theme, isCapsule: true)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.settings.copyDossierButton")
    }

    private func shareDossierLink(markdown: String) -> some View {
        ShareLink(
            item: markdown,
            subject: Text("Apsis Observatory Study Dossier"),
            message: Text("Feynman Orbital & Optics Observatory Mastery Report")
        ) {
            dossierPrimaryActionLabel(
                title: "Share Dossier",
                systemImage: "square.and.arrow.up",
                fillColor: theme.isDark ? theme.colors.accentCyan : theme.colors.accentCyanReadable
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.settings.shareDossierLink")
    }

    private func dossierPrimaryActionLabel(title: String, systemImage: String, fillColor: Color) -> some View {
        Label(title, systemImage: systemImage)
            .font(.system(.subheadline, design: .default, weight: .semibold))
            .foregroundStyle(theme.colors.onAccentInk)
            .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
            .background(Capsule(style: .continuous).fill(fillColor))
    }

    // MARK: - 5. 课程完整性自检、JSON 归档备份与重置保护

    private var integrityAndArchiveCard: some View {
        let report = viewModel.curriculumIntegrity
        return VStack(alignment: .leading, spacing: theme.layout.spacingSM) {
            Text("CURRICULUM INTEGRITY & VAULT ARCHIVE")
                .apsisTextStyle(.telemetryAxis, color: theme.colors.inkMuted)

            HStack(spacing: 8.0) {
                Image(systemName: report.isValid ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(report.isValid ? theme.colors.semanticEmeraldReadable : theme.colors.semanticCoralReadable)

                VStack(alignment: .leading, spacing: 2.0) {
                    Text(report.isValid ? "Curriculum & DAG Verified" : "Integrity Warning Detected")
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                    Text("\(report.totalLessons) lessons · \(report.totalRecallSeeds) FSRS recall seeds · \(report.issues.count) anomalies")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.layout.spacingXS) {
                    exportJSONButton
                    resetProgressButton
                }
                VStack(spacing: theme.layout.spacingXS) {
                    exportJSONButton
                    resetProgressButton
                }
            }

            if let jsonArchive = viewModel.exportedArchiveJSONText {
                ShareLink(
                    item: jsonArchive,
                    subject: Text("Apsis Observatory Sealed Archive"),
                    message: Text("SHA-256 verified JSON observatory backup")
                ) {
                    HStack(spacing: 6.0) {
                        Image(systemName: "externaldrive.badge.checkmark")
                        Text("Share Sealed JSON Archive")
                    }
                    .font(.system(.caption, design: .default, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .frame(maxWidth: .infinity, minHeight: theme.layout.minimumTouchTarget)
                    .background {
                        Capsule(style: .continuous)
                            .fill(theme.colors.surfacePrimary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(theme.layout.spacingMD)
        .apsisInstrumentBezel(tone: .primary, showCornerTicks: false)
    }

    private var exportJSONButton: some View {
        Button {
            Task {
                await viewModel.exportFullArchiveJSON()
            }
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: "lock.doc")
                Text("Export JSON Backup")
            }
            .font(.system(.caption, design: .default, weight: .semibold))
            .foregroundStyle(theme.colors.inkPrimary)
            .frame(maxWidth: .infinity)
            .apsisTactileControlChrome(theme: theme, isCapsule: true)
        }
        .buttonStyle(.plain)
    }

    private var resetProgressButton: some View {
        Button {
            viewModel.isResetConfirmationPresented = true
        } label: {
            HStack(spacing: 6.0) {
                Image(systemName: "arrow.counterclockwise")
                Text("Reset Progress")
            }
            .font(.system(.caption, design: .default, weight: .semibold))
            .foregroundStyle(theme.colors.semanticCoralReadable)
            .frame(maxWidth: .infinity)
            .frame(minHeight: theme.layout.minimumTouchTarget)
            .background {
                Capsule(style: .continuous)
                    .fill(theme.colors.semanticCoral.opacity(theme.isDark ? 0.12 : 0.08))
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(theme.colors.semanticCoral.opacity(0.45), lineWidth: theme.layout.hairlineWidth)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("apsis.settings.resetProgressButton")
    }

    // MARK: - 私有排版辅助组件

    private func instrumentToggleRow(
        title: String,
        subtitle: String,
        systemImage: String,
        isOn: Binding<Bool>,
        identifier: String
    ) -> some View {
        Toggle(isOn: isOn) {
            HStack(alignment: .top, spacing: 10.0) {
                Image(systemName: systemImage)
                    .font(.system(size: 14.0, weight: .semibold))
                    .foregroundStyle(theme.colors.accentCyanReadable)
                    .frame(width: 20.0)
                    .padding(.top, 2.0)

                VStack(alignment: .leading, spacing: 2.0) {
                    Text(title)
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                    Text(subtitle)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .tint(theme.colors.accentCyan)
        .accessibilityIdentifier(identifier)
    }

    private func strategyRow<Control: View>(
        title: String,
        subtitle: String,
        selectionTitle: String,
        @ViewBuilder picker: () -> Control
    ) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: theme.layout.spacingSM) {
                VStack(alignment: .leading, spacing: 2.0) {
                    Text(title)
                        .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                    Text(subtitle)
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: theme.layout.spacingXS)
                picker()
            }

            VStack(alignment: .leading, spacing: 6.0) {
                Text(title)
                    .apsisTextStyle(.controlLabel, color: theme.colors.inkPrimary)
                Text(subtitle)
                    .apsisTextStyle(.captionMeta, color: theme.colors.inkSecondary)
                HStack {
                    Text("Selected: \(selectionTitle)")
                        .apsisTextStyle(.captionMeta, color: theme.colors.inkMuted)
                    Spacer()
                    picker()
                }
            }
        }
    }

    private func statusFeedbackStrip(message: String, isError: Bool) -> some View {
        let tint = isError ? theme.colors.semanticCoralReadable : theme.colors.semanticEmeraldReadable
        return HStack(spacing: 8.0) {
            Image(systemName: isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                .foregroundStyle(tint)
            Text(message)
                .apsisTextStyle(.captionMeta, color: tint)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(theme.layout.spacingSM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: theme.layout.radiusControl, style: .continuous)
                .fill(tint.opacity(theme.isDark ? 0.14 : 0.08))
        }
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(theme.colors.borderHairline.opacity(0.65))
            .frame(height: theme.layout.hairlineWidth)
    }
}
