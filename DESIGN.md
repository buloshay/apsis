# DESIGN.md — Apsis Dual-Theme Visual & Interaction System

## 1. Benchmark Calibration (Derived Directly from Inspected Sky Guide & Brilliant Screenshots)

### Sky Guide (`576588894` — `skyguide_iphone_3/4/6/7`, `skyguide_ipad_2/4/5/7`)
- **Inspected Visual Strengths**:
  - **Atmospheric Night-Sky Depth**: Deep zenith midnight navy (`#060913` → `#0D162C`) where luminous celestial geometry, star magnitude hierarchies, and orbital lines command 100% of attention without noisy card borders.
  - **Translucent Instrument Chrome**: Compact circular glass dock controls (`44pt` touch targets) and precision vernier time-scrubber tick marks (`skyguide_ipad_4`) feel like physical observatory hardware rather than generic UIKit toolbars.
  - **Restrained Monospace Telemetry (`skyguide_iphone_4`)**: Crisp uppercase keys paired with tabular numeric values (`APPEARS`, `PEAK ALTITUDE 70°`) keep dense orbital data scannable at a glance.
  - **Split Observatory Workbench (`skyguide_ipad_5`)**: Full-bleed live astronomical canvas on the left paired with an integrated right inspector rail.

### Brilliant (`913335252` — `brilliant_iphone_2/4/5/6`, `brilliant_ipad_1/3/5`)
- **Inspected Visual Strengths**:
  - **Warm Archival Clarity (Light Mode)**: Off-white stone canvas (`#F5F4F0`) and crisp white elevated cards (`#FFFFFF`) paired with high-contrast serif headlines and clean geometric sans body prose (`brilliant_iphone_5`).
  - **Visual-First Interactive Diagrams (`brilliant_iphone_2`, `brilliant_ipad_3`)**: Vector geometry canvases sit at the focal point with glowing verification arcs, draggable geometric handles, and immediate color-coded feedback.
  - **Structured Concept Progression (`brilliant_iphone_5`)**: Vertical lesson path cards with numbered step pills, concept badges, and zero cognitive clutter.

### Where Apsis Wins Blind Against Both
1. **Unified Dual-Theme Parity**: Unlike Sky Guide (dark-only) and Brilliant (light-only), Apsis renders full scientific instrument precision in BOTH **Observatory Midnight (Dark)** and **Ephemeris Ivory (Light)** with guaranteed WCAG AA `>= 4.5:1` contrast.
2. **Real-Time Simulation + Feynman Teach-Back Loop**: Every orbital ellipse, ecliptic plane, Snell ray bundle, and Spot Diagram isn't a static textbook illustration — it runs live physics on-device and bridges directly into Fault Autopsy + Plain-English Feynman Teach-Back diagnostics.

---

## 2. Dual-Theme Token Specification

### A. Observatory Midnight (Dark Theme)
| Semantic Token | Hex | Role |
| :--- | :--- | :--- |
| `canvasVoid` | `#070B14` | Primary sky, orbital & optics canvas void |
| `surfacePrimary` | `#0E1525` | Inspector panels, split sidebars |
| `surfaceElevated` | `#151F35` | Lesson cards, floating telemetry pills |
| `surfaceOverlay` | `#1C2945` | Popovers, command palette, active dock pills |
| `gridReticle` | `#233352` | Vernier ticks, orbital reference rings, optical bench axis |
| `borderHairline` | `#2A3C60` | 1pt instrument card borders |
| `inkPrimary` | `#F4F0E6` | Warm starlight serif headings & prose (contrast > 15:1) |
| `inkSecondary` | `#B2BED4` | Telemetry labels, axis captions |
| `inkMuted` | `#7484A3` | Subtle grid numerals & timestamps |
| `accentGold` | `#F4B852` | Apsis focal glow, periapsis/apoapsis calipers, active focus |
| `accentCyan` | `#4BD8F0` | Velocity vectors, optical focal planes, active ray controls |
| `semanticEmerald` | `#3CD39A` | Verified prediction / Mastered Feynman stage |
| `semanticCoral` | `#F76E6E` | Injected fault beacon, circular definition, chromatic error |
| `semanticViolet` | `#A78BFA` | Socratic probe highlights, hand-waving detector |
| `onAccentInk` | `#070B14` | High-contrast ink on filled accent buttons |

### B. Ephemeris Ivory (Light Theme)
| Semantic Token | Hex | Role |
| :--- | :--- | :--- |
| `canvasVoid` | `#F6F2E8` | Warm museum ephemeris drafting paper |
| `surfacePrimary` | `#ECE5D6` | Recessed bench & inspector sidebars |
| `surfaceElevated` | `#FFFDF8` | Elevated specimen cards with hairline rule |
| `surfaceOverlay` | `#FAF6ED` | Floating docks, popovers, active pills |
| `gridReticle` | `#D7CEBC` | Drafting grid dots, optical millimeter scales |
| `borderHairline` | `#CFC5B1` | 1pt crisp technical rule |
| `inkPrimary` | `#141E30` | Deep observatory carbon ink (contrast > 14:1) |
| `inkSecondary` | `#48546A` | Secondary captions & parameter units |
| `inkMuted` | `#788399` | Auxiliary grid ticks |
| `accentGold` | `#B86B0B` | Burnished brass gold (WCAG AA compliant on light) |
| `accentCyan` | `#0E6BA8` | Blueprint cobalt cyan (vectors, optical axis, focus) |
| `semanticEmerald` | `#157F58` | Verified proof & mastered badge |
| `semanticCoral` | `#C93B3B` | Fault beacon & circular-logic error |
| `semanticViolet` | `#6441C5` | Socratic probe & hand-waving underline |
| `onAccentInk` | `#FFFDF8` | High-contrast ink on filled accent buttons |

---

## 3. Typography & Responsive Geometry
- **Editorial Titles**: `.system(.title3, design: .serif).weight(.semibold)` (`.title2` on hero headers)
- **Prose & Controls**: `.system(.body, design: .default)` with `5pt` line spacing in Teach-Back essays
- **Instrument Telemetry**: `.system(.caption, design: .monospaced).weight(.semibold)` with `.monospacedDigit()`
- **Adaptive Breakpoints**:
  - **iPad (`horizontalSizeClass == .regular`)**: 3-zone / 2-column split workbench (left live Canvas + right Telemetry/Feynman Inspector + sleek sidebar rail) + `Cmd+K` Command Palette.
  - **iPhone (`horizontalSizeClass == .compact`)**: Full-bleed Canvas or Studio with `.safeAreaInset(edge: .bottom)` frosted observatory dock (`44pt+` targets) and `ViewThatFits` stacked telemetry rows to guarantee zero clipping at `393pt` width.
