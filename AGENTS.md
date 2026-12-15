# AGENTS.md — Apsis Engineering & Architecture Charter

> **Product**: **Apsis** (*Feynman Orbital & Optics Observatory*)  
> **Target Audience**: Western English-speaking learners (US / UK / EU / Canada / Australia — curious amateurs, STEM undergrads, pilot/engineering candidates, astronomy & spaceflight enthusiasts)  
> **Platform**: Universal Native iOS 17.0+ & iPadOS 17.0+ (`Swift 6.0`, `SWIFT_STRICT_CONCURRENCY: complete`, zero third-party dependencies, zero server/API cost)  
> **Visual Benchmark Bar**: **Sky Guide** (night-sky instrumentation & dark cosmos craft) × **Brilliant** (tactile interactive physics pedagogy & crisp light-mode clarity)

---

## 1. Non-Negotiable Product & Quality Redlines

1. **100% Idiomatic English UI (Zero Chinese Leakage in User Strings)**
   - Every user-visible string (navigation titles, telemetry readouts, Socratic probes, intuition bets, fault diagnostics, curriculum lessons, widget labels, accessibility hints, App Intent phrases) MUST be sharp, natural US/UK English.
   - Automated audit enforces **0 CJK characters inside string literals** across `Sources/` and `WidgetExtension/`.

2. **100% Simplified Chinese Documentation Comments (`///`)**
   - Strictly honoring the root workspace charter, every `class`, `struct`, `enum`, `protocol`, `actor`, `public` member (`init`, `func`, `let`, `var`), and key algorithmic branch MUST have Simplified Chinese `///` documentation:
     - **Type-level `///` comments** MUST contain:
       - `【职责说明】：...`
       - `【设计模式】：...`
       - `【设计原则】：...`
     - **Core method `///` comments** MUST contain:
       - `【业务意图】：...`
       - `【边界条件】：...`
       - `【副作用说明】：...`

3. **Zero Code Padding / Genuine Scientific & Architectural Substance (> 80,000 LOC)**
   - Production Swift code (`Sources/` + `WidgetExtension/`) MUST exceed **80,000 non-padded lines**, backed by real numerical physics, celestial coordinate transforms, conic Snell ray-tracing, Sellmeier dispersion, Airy diffraction, deterministic Feynman NLP diagnostics, FSRS v4.5 memory scheduling, custom SwiftUI `Canvas` visualizations, and 36 full interactive Feynman lessons.
   - **Hard Automated Audit Gates**:
     - Production Swift LOC > `80,000`
     - 8-line normalized sliding-window duplicate block ratio < `2.0%`
     - Tiny stub files (`< 25` code lines) == `0`
     - Chinese `///` type & public member coverage == `100.0%`
     - `@unchecked Sendable` in `Sources/` == `0`
     - `xcodebuild build` errors == `0` on both `iPhone 17` and `iPad (A16)`

4. **Anti-Homogenization & Dual-Theme Craft**
   - Never rely on generic unstyled system `List`/`Form`/`TabView` chrome for core canvases and workbenches.
   - Both **Dark (`Observatory Midnight`)** and **Light (`Ephemeris Ivory`)** themes must achieve WCAG AA `>= 4.5:1` contrast, custom vector reticles, crisp pill callouts, CoreHaptics tactile feedback, and procedural `AVAudioEngine` acoustic feedback.

---

## 2. Six Mandatory Design Principles (SOLID + Law of Demeter)

1. **Single Responsibility Principle (SRP)**: SwiftUI views (`Features/*/Views`) only render and dispatch user intent; `@Observable @MainActor` ViewModels orchestrate presentation state; domain engines (`Core/*Engine`) run pure deterministic math/NLP without UI or I/O dependencies; `Core/Persistence` isolates sealed atomic storage.
2. **Open-Closed Principle (OCP)**: Orbital integrators (`OrbitalIntegratorStrategy`), sky projections (`SkyProjectionStrategy`), optical glass dispersion (`OpticalDispersionStrategy`), Feynman audience rubrics (`FeynmanAudienceRubricStrategy`), FSRS schedulers (`SpacedRecallStrategy`), and theme factories (`ApsisThemeFactory`) MUST extend via protocol conformance, never monolithic switches.
3. **Liskov Substitution Principle (LSP)**: Concrete repositories (`AtomicFileObservatoryRepository` vs `InMemoryObservatoryRepository`) and sensory engines (`CoreHapticsTactileEngine` vs `SilentNoOpTactileEngine`) honor identical contracts and degrade gracefully on simulators lacking hardware sensors/assets.
4. **Interface Segregation Principle (ISP)**: Focused fine-grained protocols: `ObservatoryRepositoryProtocol`, `DraftPersisting`, `RecallPersisting`, `TactileEngineProtocol`, `AcousticSynthProtocol`, `WidgetSnapshotSyncing`, `OrbitalIntegratorStrategy`, `SkyProjectionStrategy`, `OpticalDispersionStrategy`, `FeynmanClarityEvaluating`.
5. **Dependency Inversion Principle (DIP)**: `Sources/App/ApsisDependencyContainer.swift` is the sole composition root. High-level ViewModels and domain facades depend exclusively on protocols.
6. **Law of Demeter (LoD)**: Zero cross-layer dot-chains like `container.repo.cache.load()`. Views talk to their ViewModel; ViewModels talk exclusively to dedicated Facades (`OrbitalSimulationFacade`, `CelestialGeometryFacade`, `OpticsBenchFacade`, `FeynmanCoachingFacade`, `ObservatoryRecallFacade`) and `DomainEventBus`.

---

## 3. Six Mandatory Design Patterns

| Pattern | Application in Apsis | Primary Symbols |
| :--- | :--- | :--- |
| **Abstract Factory** | Dual-theme instrument token & chrome generation | `ApsisThemeFactory`, `ObservatoryMidnightThemeFactory`, `EphemerisIvoryThemeFactory` |
| **Strategy** | Physics integrators, projections, Sellmeier glass, audience rubrics, FSRS, tactile waveforms | `OrbitalIntegratorStrategy`, `SkyProjectionStrategy`, `OpticalDispersionStrategy`, `FeynmanAudienceRubricStrategy`, `SpacedRecallStrategy`, `TactileWaveformStrategy` |
| **State** | Guarded 5-stage Feynman mastery flow (`Predict -> Simulate -> Diagnose Fault -> Teach Back -> Mastered`) | `FeynmanMasteryStateMachine`, `FeynmanStageState`, concrete state types |
| **Observer (Pub-Sub)** | Decoupled telemetry, haptics, procedural acoustics, calibration stats, and Widget snapshots | `DomainEventBus`, `ObservatoryDomainEvent` |
| **Decorator** | Composable SwiftUI surface & reticle modifiers | `ObservatoryCanvasDecorator`, `InstrumentBezelDecorator`, `ApsisGlowDecorator`, `FaultHazardBeaconDecorator`, `ReticleScaleDecorator` |
| **Command** | Full Undo/Redo for orbital burn nodes, optical elements, sky rigs, and teach-back drafts | `UndoableObservatoryCommand`, `CommandHistoryStack` |

---

## 4. Swift 6 Strict Concurrency & Responsive Layout Rules

- `SWIFT_STRICT_CONCURRENCY: complete`: All cross-actor models are `Sendable`; ViewModels are `@Observable @MainActor`; zero `@unchecked Sendable` in `Sources/`.
- `OfflineMorphologyAndTokenizer` MUST remain 100% deterministic even on simulators lacking Apple `NLTagger` language models.
- Launch overrides (`-ui-theme dark|light`, `-ui-screen ...`) MUST lock theme state against late async hydration overwrites.
- iPhone floating dock MUST use `.safeAreaInset(edge: .bottom)` so content never hides behind chrome; telemetry rows on 393pt screens MUST use `ViewThatFits` or right-aligned stacked readouts to prevent clipping.
