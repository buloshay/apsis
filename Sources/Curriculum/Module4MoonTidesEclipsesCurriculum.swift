import Foundation

/// 【职责说明】：提供模块四《月相、潮汐力学、黄白交点与日月食几何》（LUN-01 ~ LUN-06）全部六节费曼课程、数值推导扩展与主动回忆卡片种子。
/// 【设计模式】：静态嵌入式课程目录模块（Embedded Curriculum Module）。
/// 【设计原则】：遵循单一职责原则(SRP)与天体潮汐/交食几何严密性规范。
public enum Module4MoonTidesEclipsesCurriculum {
    /// 【业务意图】：LUN-01 课程定义——破除“地球影子遮住月亮产生月相”迷思，以半明月球的观测视角几何阐明 29.5 天朔望变化。
    /// 【边界条件】：区分恒星月 27.32 天与朔望月 29.53 天，照明率公式为 (1 - cos(elongation)) / 2。
    /// 【副作用说明】：纯静态只读常量。
    public static let lun01: FeynmanLesson = FeynmanLesson(
        id: "LUN-01",
        module: .moonTidesEclipses,
        orderInModule: 1,
        title: "Why Moon Phases Aren't Earth's Shadow",
        coreQuestion: "You can often spot a bright Quarter Moon floating high in broad afternoon daylight alongside the Sun—so why do so many people still think Earth's shadow causes Moon phases?",
        feynmanHook: "Hold an orange at arm's length under a bright lamp in a dark room and spin slowly around on your heels. Half of the orange is ALWAYS sunlit bright orange—all that changes from crescent to half to full is what fraction of that lit side happens to point back toward your eyes.",
        keyEquationDisplay: "Illum = (1 - cos(elongation)) / 2 ; T_synodic = 29.53 d vs T_sidereal = 27.32 d",
        intuitionBet: IntuitionBetPrompt(
            question: "At First Quarter Moon, the Moon sits 90° east of the Sun in the afternoon sky and looks cleanly sliced down the middle in half-light. What casts that dark half?",
            scenarioContext: "Sun, Earth, and Moon form a 90° right angle—Earth is nowhere between the Sun and the Moon.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Earth's round shadow clips half of the Moon as it passes behind us",
                    rationale: "Earth's shadow always points 180° opposite the Sun—never 90° sideways where Quarter Moon sits!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "earth_shadow_causes_phases"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Half the Moon is simply the Moon's own night side facing away from the Sun",
                    rationale: "We are looking side-on at the lit ball, seeing 50% sunlit day side and 50% lunar night side.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Earth's dense cloud deck blocks sunlight from hitting the Moon's dark half",
                    rationale: "Earth sits far off to the side of the 90° Sun-Moon beam and blocks zero light.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "cloud_shadow_phases"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "The Moon rotates its permanently dark painted hemisphere toward Earth every two weeks",
                    rationale: "The Moon always keeps the same face toward Earth; sunlight sweeps all around the Moon once every 29.5 days.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "painted_dark_side"
                )
            ],
            revealExplanation: "Earth's shadow ONLY touches the Moon during rare lunar eclipses at Full Moon! Every ordinary night, exactly 50% of the lunar globe is bathed in sunlight. As the Moon orbits Earth every 29.53 days, our changing viewing angle lets us see anywhere from 0% (New) to 50% (Quarter) to 100% (Full) of that lit hemisphere."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "lunar_phases_geometry",
            initialParameters: [
                "lunarElongationDeg": 90.0,
                "synodicPeriodDays": 29.5306,
                "siderealPeriodDays": 27.3217,
                "phaseShadowModel": 0.0,
                "illuminatedFraction": 0.50
            ],
            verificationGoalDescription: "Step the lunar elongation angle across at least two phase checkpoints (Crescent, Quarter 50%, Full 100%) while verifying Earth's shadow stays opposite the Sun.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_lun01_shadow_mask_confusion",
            title: "False Eclipse-Shadow Phase Renderer",
            brokenSubsystemDescription: "A planetarium renderer erroneously models Moon phases by sliding Earth's dark umbra silhouette across the Moon every night instead of computing 3D solar illumination.",
            brokenParameterKey: "phaseShadowModel",
            injectedValue: 1.0,
            nominalValue: 0.0,
            clues: [
                FaultProbeClue(
                    id: "lun01_clue_qtr",
                    telemetryKey: "90° First Quarter Geometry",
                    observedReading: "Curved Earth-shadow bite (0% day)",
                    expectedReading: "Straight vertical terminator (50% lit)",
                    clueHint: "At 90° solar elongation, a spherical lit half projected edge-on MUST produce a straight dividing line."
                ),
                FaultProbeClue(
                    id: "lun01_clue_dir",
                    telemetryKey: "Anti-Solar Shadow Axis",
                    observedReading: "Pointing 90° sideways",
                    expectedReading: "Strictly 180° opposite Sun",
                    clueHint: "Physical shadows only point straight away from the light source!"
                ),
                FaultProbeClue(
                    id: "lun01_clue_cres",
                    telemetryKey: "Gibbous vs Crescent Curve",
                    observedReading: "Concave black cookie-bite",
                    expectedReading: "Half-ellipse of sunlit sphere",
                    clueHint: "Only a round eclipsing shadow cuts a concave bite out of a bright Full Moon."
                )
            ],
            candidateFixes: [
                "Replace shadow-projection mask with 3D Sun-to-Moon unit dot product: (1 - cos elongation) / 2",
                "Tilt Earth's shadow cone 90 degrees toward the evening sky",
                "Shorten lunar distance to 10,000 km so Earth's shadow covers every phase",
                "Freeze Moon phases permanently at Full Moon"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Shadows always fall strictly behind Earth at 180° from the Sun. Computing lunar brightness from the Sun-Moon-Earth viewing angle (1 - cos elongation)/2 generates true 3D spherical lighting: curved crescents, straight-line Quarters, and bulging Gibbous phases."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["half", "always", "sunlit", "lit", "sun"],
                ["angle", "view", "viewpoint", "look", "orbit", "around"],
                ["shadow", "not", "rare", "eclipse"],
                ["29.5", "month", "cycle", "repeat"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["synodic lunation", "lunar terminator", "solar elongation", "anti-solar umbra"],
            circularEchoRoots: ["moon phases", "phasing"],
            anchorQuantities: ["half", "90", "29.5", "orange", "50%"],
            minimumWordCount: 44,
            maximumWordCount: 170,
            modelMasterAnswer: "Moon phases do not come from Earth casting its shadow onto the Moon, because Earth's shadow only points straight away from the Sun and rarely touches the Moon. Instead, just like an orange held near a bright lamp, half of the Moon is always bathed in sunshine while its back half sits in its own night shadow. As the Moon circles Earth over a 29.5-day month, our viewing angle around that half-lit ball changes, so we see a thin curved slice, a crisp 50% half at 90 degrees, or the whole bright face.",
            passingThresholdScore: 71.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 7
    )

    /// 【业务意图】：LUN-02 课程定义——阐明地球两侧双潮汐隆起成因（1/r³ 微分引潮力梯度与切向挤压拖曳）。
    /// 【边界条件】：基于月球 384,400 km 距离处表面潮汐加速度 ~1.10 µm/s² 与 0.54 m 平衡潮振幅建立矢量模型。
    /// 【副作用说明】：纯静态只读常量。
    public static let lun02: FeynmanLesson = FeynmanLesson(
        id: "LUN-02",
        module: .moonTidesEclipses,
        orderInModule: 2,
        title: "Why There Are TWO Opposite Tidal Bulges",
        coreQuestion: "Water piling up directly underneath the Moon makes intuitive sense—so why does a second nearly identical high tide bulge outward on the exact OPPOSITE side of Earth?",
        feynmanHook: "Imagine three skydivers falling hand-in-hand vertically toward the Moon: the lowest skydiver feels stronger gravity and drops slightly ahead, while the middle skydiver falls slightly faster than the top one. Seen from the middle person, BOTH the near skydiver AND the far skydiver drift outward away from center!",
        keyEquationDisplay: "a_tidal ≈ 2 * mu_Moon * R_Earth / d^3 ≈ 1.10 um/s^2  (Twin 0° & 180° bulges)",
        intuitionBet: IntuitionBetPrompt(
            question: "Coastal cities typically experience TWO high tides every ~24h 50m—one when the Moon passes overhead and a second ~12h 25m later when the Moon is directly beneath your feet. What pushes water out on Earth's far side?",
            scenarioContext: "Moon's gravity pulls across Earth's 12,756 km diameter, dropping steadily by 1/r² from near ocean to solid core to far ocean.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "There is actually only one lunar bulge; the second high tide comes from the Sun on the opposite side",
                    rationale: "Even at New Moon when Sun and Moon sit on the SAME side of Earth, TWO opposite high tides still occur!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "sun_pulls_opposite_bulge"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "The Moon pulls Earth's center harder than the far ocean, effectively pulling Earth away and leaving far water bulging behind",
                    rationale: "Differential gravity (local pull minus center pull) points radially outward on BOTH the 0° near side and 180° far side, while 45° water slides horizontally toward both peaks.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Earth's 24-hour rotation alone piles ocean water into twin east-west lumps",
                    rationale: "Daily spin creates one permanent symmetric equatorial bulge around all longitudes, never moving 12.4-hour tidal waves.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "spin_creates_tides"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Only one high tide occurs each lunar day along open oceans",
                    rationale: "While coastlines reshape local timing, the pure astronomical tidal force is strictly quadrupole with two opposite peaks.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "single_tidal_bulge"
                )
            ],
            revealExplanation: "Tides never come from raw gravity—they come from DIFFERENCES in gravity across Earth's radius. Near-side water (378,000 km from Moon) is pulled 3.4% harder than Earth's core (384,400 km), while far-side water (390,800 km) is pulled 3.2% weaker. Subtracting Earth's core fall leaves twin 1.10 µm/s² outward stretches—plus horizontal squeezing along the sides that slides water smoothly into BOTH bulges!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "dual_tidal_differential_field",
            initialParameters: [
                "moonDistanceKm": 384400.0,
                "lunarPhaseDeg": 0.0,
                "earthRadiusKm": 6378.14,
                "tidalExponent": 3.0,
                "equilibriumAmplitudeMeters": 0.54
            ],
            verificationGoalDescription: "Sample the tidal differential field around Earth across two test runs to confirm positive radial outward vectors at both 0° and 180° plus tangential squeeze at 45°/135°.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_lun02_constant_gravity_field",
            title: "Uniform Parallel-Gravity Tide Collapse",
            brokenSubsystemDescription: "An ocean tidal simulator treats the Moon's gravitational field as spatially uniform across Earth's diameter, reducing predicted global ocean tides everywhere to dead flat zero.",
            brokenParameterKey: "tidalExponent",
            injectedValue: 0.0,
            nominalValue: 3.0,
            clues: [
                FaultProbeClue(
                    id: "lun02_clue_amp",
                    telemetryKey: "Equilibrium Lunar Tide Range",
                    observedReading: "0.00 m everywhere",
                    expectedReading: "0.54 m twin quadrupole",
                    clueHint: "If every drop of water and rock receives identical acceleration, nothing stretches relative to Earth's core."
                ),
                FaultProbeClue(
                    id: "lun02_clue_grad",
                    telemetryKey: "Near vs. Far Moon Pull Difference",
                    observedReading: "0.00 µm/s²",
                    expectedReading: "2.20 µm/s² peak-to-center",
                    clueHint: "Tidal potential scales inversely with distance CUBED (1/d³), NOT constant across the planet."
                ),
                FaultProbeClue(
                    id: "lun02_clue_tang",
                    telemetryKey: "45° Horizontal Tractive Squeeze",
                    observedReading: "0.00 µm/s²",
                    expectedReading: "0.83 µm/s² toward poles of alignment",
                    clueHint: "Tangential sideways forces are actually what slide ocean water into high-tide bulges."
                )
            ],
            candidateFixes: [
                "Restore 1/d³ differential gravity gradient (local lunar pull vector minus Earth-center lunar pull vector)",
                "Multiply total Moon gravity uniformly by 100 across Earth",
                "Delete the far hemisphere from the ocean grid",
                "Shift Earth's spin period to 12 hours"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "A uniform gravitational field simply free-falls an entire planet together with zero internal stretching (just like astronauts inside the ISS!). Only subtracting Earth's center acceleration from each surface point exposes the 1/d³ differential gradient that produces twin opposing tidal bulges."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["difference", "weaker", "harder", "gradient", "varies"],
                ["near", "closer", "ahead", "stronger"],
                ["center", "core", "middle", "earth"],
                ["far", "opposite", "behind", "left"],
                ["stretch", "two", "bulges", "squeeze", "slide"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["quadrupole tidal potential", "antipodal bulge", "tractive horizontal tensor", "barycentric centrifugal"],
            circularEchoRoots: ["tidal bulges", "tides"],
            anchorQuantities: ["two", "opposite", "3%", "12 hours", "squeeze"],
            minimumWordCount: 46,
            maximumWordCount: 180,
            modelMasterAnswer: "Tides happen not from gravity itself, but from the difference in the Moon's pull across Earth's width. Because gravity gets weaker with distance, water on the near side gets pulled roughly 3% harder than Earth's solid center, pulling that water ahead into one bulge. Meanwhile, Earth's center gets pulled roughly 3% harder than ocean water on the exact opposite far side, so that far water lags behind into a second bulge! Even more importantly, water along Earth's top and bottom edges gets squeezed sideways into both high bulges roughly every 12 hours.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 9
    )

    /// 【业务意图】：LUN-03 课程定义——剖析大潮与小潮的日月潮汐波相干叠加律（1.00 ± 0.46 倍率）。
    /// 【边界条件】：基于太阳相对月球 45.9% 引潮力比（由 1/d³ 距地 389 倍距离比压低）精确计算。
    /// 【副作用说明】：纯静态只读常量。
    public static let lun03: FeynmanLesson = FeynmanLesson(
        id: "LUN-03",
        module: .moonTidesEclipses,
        orderInModule: 3,
        title: "Spring vs. Neap Tidal Superposition",
        coreQuestion: "The Sun pulls on Earth 179 times harder than the Moon does—so why does the Moon rule our tides while the Sun adds a 46% boost at New and Full Moon?",
        feynmanHook: "Because the Sun sits 389 times farther away than the Moon, its gravity barely changes across Earth's tiny width—shrinking its tidal stretch by distance CUBED down to 46% of the Moon's! Line Sun and Moon up at New or Full Moon and their bulges stack (1 + 0.46); cross them at Quarter Moons and they partially cancel (1 - 0.46).",
        keyEquationDisplay: "Solar / Lunar Tide = (M_S/d_S^3) / (M_M/d_M^3) = 0.459 ; Spring = 1.46 vs Neap = 0.54",
        intuitionBet: IntuitionBetPrompt(
            question: "Compare global ocean tides during New Moon (0° elongation), First Quarter (90°), and Full Moon (180°). Which pairing produces the tallest 'Spring' high tides?",
            scenarioContext: "Remember both the Sun and the Moon each create two opposite tidal bulges around Earth.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Both New Moon (0°) AND Full Moon (180°), because opposite twin bulges align identically at 0° and 180°",
                    rationale: "Whether Sun and Moon sit on the same side or opposite sides, their elongated football-shaped tidal bulges overlap peak-to-peak to reach 1.46× lunar amplitude.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Only Full Moon produces extreme tides; New Moon creates weak tides because Sun and Moon pull opposite",
                    rationale: "At New Moon they are on the SAME side; moreover, tidal ellipsoids align symmetrically along the Sun-Earth-Moon axis at BOTH New and Full Moon.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "full_moon_stronger_than_new"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Spring tides occur solely during March–May regardless of Moon phase",
                    rationale: "'Spring' refers to water 'springing forth' twice every lunar month—completely unrelated to the spring season.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "spring_season_tides"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "The Sun is too far to affect ocean tides meaningfully, so tides stay uniform all month",
                    rationale: "Solar tides are ~46% as large as lunar tides, driving a massive 2.7× jump between neap and spring ranges!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "sun_zero_tide"
                )
            ],
            revealExplanation: "Raw solar gravity is 179× stronger than the Moon's, yet tidal STRETCH scales as M/d³ rather than M/d². Multiplying mass ratio 27 million by (1/389)³ drops the Sun's tidal strength to 46% of the Moon's. When aligned at New or Full Moon, 1.00 + 0.46 = 1.46 (0.79 m equilibrium); at 90° Quarters, 1.00 - 0.46 = 0.54 (0.29 m)!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "spring_neap_superposition",
            initialParameters: [
                "lunarPhaseDeg": 0.0,
                "solarToLunarTideRatio": 0.459,
                "moonDistanceKm": 384400.0,
                "springAmplitudeMeters": 0.79,
                "neapAmplitudeMeters": 0.29
            ],
            verificationGoalDescription: "Compare lunar phase 0°/180° (Spring tide ~0.79 m) against 90° Quarter Moon (Neap tide ~0.29 m) across two simulation steps.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_lun03_inverted_solar_tide_ratio",
            title: "Solar-Dominated Hyper-Tide Fault",
            brokenSubsystemDescription: "A harbor tide predictor switched tidal scaling from 1/d³ to 1/d², claiming solar tides overpower lunar tides and erasing standard spring-neap behavior.",
            brokenParameterKey: "solarToLunarTideRatio",
            injectedValue: 2.20,
            nominalValue: 0.459,
            clues: [
                FaultProbeClue(
                    id: "lun03_clue_ratio",
                    telemetryKey: "Solar / Lunar Tidal Ratio",
                    observedReading: "2.20 : 1",
                    expectedReading: "0.46 : 1",
                    clueHint: "Solar tidal influence must be LESS than half of lunar tidal force."
                ),
                FaultProbeClue(
                    id: "lun03_clue_neap",
                    telemetryKey: "Quarter-Moon High Tide Alignment",
                    observedReading: "Tracks Sun instead of Moon",
                    expectedReading: "Tracks Moon with 0.54× damped range",
                    clueHint: "In reality, high tide timing always stays anchored to the Moon's 12h 25m clock—even during neap tides!"
                ),
                FaultProbeClue(
                    id: "lun03_clue_spring",
                    telemetryKey: "Spring Tide Equilibrium Range",
                    observedReading: "1.73 m",
                    expectedReading: "0.79 m",
                    clueHint: "Inflated solar gradient overstates equilibrium surge more than twofold."
                )
            ],
            candidateFixes: [
                "Compute tidal ratio using inverse-CUBE distance (M_Sun/d_Sun³) / (M_Moon/d_Moon³) = 0.459",
                "Invert lunar phase by 90 degrees so neap tides occur at Full Moon",
                "Double Earth's equatorial radius inside the tidal solver",
                "Ignore lunar distance variations between perigee and apogee"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Direct gravitational force scales as M/d² (Sun wins 179×), whereas DIFFERENTIAL tidal stretching scales as M/d³ (Moon wins 2.18×, leaving Sun at 0.459). Restoring inverse-cube scaling recovers authentic 1.46× spring and 0.54× neap cycles."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["sun", "solar", "46%", "half"],
                ["align", "line", "new", "full", "add", "stack"],
                ["90", "quarter", "right angle", "cancel", "subtract"],
                ["cubed", "distance", "farther", "change"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["syzygy", "quadrature", "spring-neap beat", "semidiurnal superposition"],
            circularEchoRoots: ["spring tide", "neap tide"],
            anchorQuantities: ["46%", "new", "full", "90", "0.79"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "Even though the Sun is far heavier than the Moon, it is 389 times farther away, and because tidal stretching fades with distance cubed, the Sun's tide is only about 46% as strong as the Moon's. Twice every month, at both New and Full Moon, the Sun and Moon line up in a straight line, so their tidal bulges add together (1.0 plus 0.46) into extra-tall spring tides around 0.79 meters in equilibrium. At the 90-degree Quarter Moons, their pulls sit at right angles and partially cancel (1.0 minus 0.46) into gentle neap tides.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 8
    )

    /// 【业务意图】：LUN-04 课程定义——揭开 5.145 度白道倾角与 173 天交点食季之谜，解释为何不是每月都发生日食月食。
    /// 【边界条件】：基于白道倾角 5.145 度与太阳日食黄纬上限 1.54 度推导 346.62 天食年与每年双食季。
    /// 【副作用说明】：纯静态只读常量。
    public static let lun04: FeynmanLesson = FeynmanLesson(
        id: "LUN-04",
        module: .moonTidesEclipses,
        orderInModule: 4,
        title: "The 5.145° Nodal Lock: Why No Monthly Eclipses",
        coreQuestion: "If there is a New Moon and a Full Moon every 29.5 days, why doesn't the Moon's shadow cross Earth every single month?",
        feynmanHook: "Picture two tilted hula hoops sharing the same center, angled 5.1 degrees apart. One hoop is Earth's track around the Sun; the other is the Moon's path around Earth. Almost every New Moon finds the Moon riding comfortably above or below the Sun's hoop—only near the two spots where the hoops cross every ~173 days can shadows actually hit!",
        keyEquationDisplay: "i_Moon = 5.145 deg  =>  |z_offset| up to 34,470 km ; Eclipse Season every 173.3 d",
        intuitionBet: IntuitionBetPrompt(
            question: "At 384,400 km from Earth, the Moon's orbital plane is tilted 5.145° relative to Earth's ecliptic plane. Roughly how far above or below the Sun-Earth line can a New Moon pass?",
            scenarioContext: "Earth's full diameter is 12,756 km, while the solar disk is only 0.53° wide.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Up to ±34,470 km (nearly three Earth diameters!), easily sending its shadow completely past Earth",
                    rationale: "384,400 × sin(5.145°) = 34,470 km, missing Earth unless New Moon falls within ~17° of an orbital node.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Only ~500 km, so monthly eclipses actually occur over Antarctica or the oceans unseen",
                    rationale: "Underestimates 5.145° over 384,400 km by 68×; most months no umbra or penumbra hits ANY part of Earth.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "eclipses_monthly_polar"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "The Moon orbits in the exact same flat plane as Earth, and clouds block monthly eclipses",
                    rationale: "Even from orbiting space telescopes, most New Moons miss the Sun by several degrees.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "flat_orbit_myth"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Earth's 23.4° axial tilt prevents monthly eclipses by tilting the planet away",
                    rationale: "Earth's spin tilt decides WHICH continents face the Moon's shadow, not whether the Moon's shadow hits Earth at all.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "axial_tilt_eclipse_cause"
                )
            ],
            revealExplanation: "5.145° sounds small, yet across 384,400 km it swings the Moon ±34,470 km north or south of the Sun-Earth line—ten times wider than the Moon itself and nearly three Earths wide! Only during two ~34-day 'eclipse seasons' every 173.3 days (when the crossing nodes aim at the Sun) can New or Full Moon strike a target."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "lunar_nodes_eclipse_season",
            initialParameters: [
                "lunarOrbitInclinationDeg": 5.145,
                "nodeSeparationDeg": 0.4,
                "moonDistanceKm": 384400.0,
                "eclipseYearDays": 346.62,
                "solarEclipseLatLimitDeg": 1.54
            ],
            verificationGoalDescription: "Align the lunar orbital node until Sun-Moon ecliptic angular separation at New Moon shrinks below 1.50°, unlocking an eclipse season.",
            verificationKind: .eclipseSeparationBelow(maxSeparationDeg: 1.50)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_lun04_coplanar_lunar_orbit",
            title: "Coplanar Monthly Eclipse Deluge",
            brokenSubsystemDescription: "An ephemeris engine schedules 12 total or annular solar eclipses and 12 total lunar eclipses every single calendar year.",
            brokenParameterKey: "lunarOrbitInclinationDeg",
            injectedValue: 0.0,
            nominalValue: 5.145,
            clues: [
                FaultProbeClue(
                    id: "lun04_clue_lat",
                    telemetryKey: "Lunar Ecliptic Latitude Range",
                    observedReading: "0.00° to 0.00°",
                    expectedReading: "-5.15° to +5.15°",
                    clueHint: "Moon never departs from the Sun-Earth ecliptic plane."
                ),
                FaultProbeClue(
                    id: "lun04_clue_count",
                    telemetryKey: "Annual Solar Eclipses",
                    observedReading: "12 to 13 per year",
                    expectedReading: "2 to 5 per year (173.3 d seasons)",
                    clueHint: "Every New Moon crosses dead center in front of the solar disk."
                ),
                FaultProbeClue(
                    id: "lun04_clue_inc",
                    telemetryKey: "Lunar Orbit Inclination",
                    observedReading: "0.000°",
                    expectedReading: "5.145°",
                    clueHint: "Tilt relative to Earth's orbital plane was flattened to zero."
                )
            ],
            candidateFixes: [
                "Restore lunar orbital inclination relative to the ecliptic to 5.145° so shadows miss Earth outside the two nodal crossing windows",
                "Increase Earth's axial obliquity from 23.4° to 45°",
                "Double the Moon's orbital radius to 768,000 km",
                "Extend synodic month length from 29.5 days to 60 days"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "If the Moon's orbit lay flat in the ecliptic (0.00°), every New Moon would cast a central shadow onto Earth and every Full Moon would plunge through Earth's umbra. Restoring the true 5.145° lunar tilt restricts alignments to two annual nodal seasons spaced ~173.3 days apart."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["5", "tilt", "tilted", "angled", "plane"],
                ["above", "below", "miss", "misses", "shadow"],
                ["cross", "crossing", "twice", "173", "six months"],
                ["line", "align", "straight", "exact"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["ascending node", "nodal regression", "draconic month", "ecliptic latitude limit"],
            circularEchoRoots: ["nodal lock", "eclipses"],
            anchorQuantities: ["5.1", "34,000", "above", "twice", "173"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "We do not see eclipses every month because the Moon's track around Earth is tilted by about 5.1 degrees compared to Earth's track around the Sun. Because the Moon sits 384,000 km away, that small tilt lifts or drops the New Moon up to 34,000 km above or below the Sun's beam—so its shadow usually misses Earth cleanly into empty space. Only twice a year, roughly every 173 days, do the two tilted circles cross in exact alignment with the Sun so shadows can actually strike home.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 8
    )

    /// 【业务意图】：LUN-05 课程定义——剖析日全食本影与日环食伪本影成因（太阳与月球 400 倍几何巧合及月球椭圆轨道视直径波动）。
    /// 【边界条件】：月球近地点视直径 0.548° (363,300 km) 大于太阳 0.533°，远地点 0.491° (405,500 km) 小于太阳，呈现火环。
    /// 【副作用说明】：纯静态只读常量。
    public static let lun05: FeynmanLesson = FeynmanLesson(
        id: "LUN-05",
        module: .moonTidesEclipses,
        orderInModule: 5,
        title: "Total vs. Annular Eclipses & the Antumbra",
        coreQuestion: "How can a small Moon completely cover the giant Sun in a total eclipse one year, yet leave a blazing Ring of Fire around its rim in an annular eclipse the next?",
        feynmanHook: "By cosmic coincidence, the Sun is 400 times wider than the Moon AND 400 times farther away, so both look half a degree wide in our sky. Because the Moon orbits in a slightly squashed oval (eccentricity 0.055), a close perigee Moon covers the Sun completely, whereas a far apogee Moon looks 10% smaller and lets a glowing ring peek out around it!",
        keyEquationDisplay: "theta_Moon = [0.491° .. 0.548°] vs theta_Sun = [0.524° .. 0.542°]  (400x scale match)",
        intuitionBet: IntuitionBetPrompt(
            question: "During an Annular 'Ring of Fire' solar eclipse, observers inside the central shadow path see the dark Moon framed inside a bright solar ring. Where is Earth positioned along the Moon's shadow cone?",
            scenarioContext: "The Moon's tapered dark umbra cone is roughly 373,000 km long on average, while lunar distance swings from 363,300 km to 405,500 km.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Earth sits beyond the umbra's pointed tip inside the widening antumbra while the Moon is near apogee",
                    rationale: "When lunar distance (~405,500 km) exceeds shadow length (~373,000 km), Moon covers only 0.49° of the 0.53° Sun, placing observers in the antumbra.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "The Moon misses center alignment slightly sideways so sunlight leaks around one rim",
                    rationale: "Off-center alignment produces an asymmetric crescent PARTIAL eclipse, never a concentric Ring of Fire.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "sideways_ring_of_fire"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Earth's shadow falls backward onto the Sun, dimming its inner core",
                    rationale: "Sunlight shines outward from Sun toward Earth; Earth's shadow can only hit the Moon.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "earth_shadow_on_sun"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "The Moon's apparent disk is always smaller than the Sun; total eclipses are atmospheric optical illusions",
                    rationale: "At perigee (363,300 km) the Moon spans 0.548°—genuinely wider than the Sun's 0.533°, revealing the solar corona!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "moon_always_smaller"
                )
            ],
            revealExplanation: "Earth happens to live at the exact era in cosmic history where Sun diameter / Moon diameter (400.9) matches Sun distance / Moon distance (~389 mean, swinging ~356 to ~412 across seasons and lunar oval!). When the Moon approaches apogee (~405,500 km), its umbra tip terminates in empty space 30,000 km above Earth—so viewers in the antumbra behind the apex see an annular ring!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "solar_total_vs_annular_antumbra",
            initialParameters: [
                "moonDistanceKm": 405500.0,
                "lunarOrbitInclinationDeg": 5.145,
                "lunarEccentricity": 0.0549,
                "centerSeparationDeg": 0.02,
                "umbraRadiusKm": -120.0
            ],
            verificationGoalDescription: "Align Moon-Sun center separation below 0.10° and contrast perigee (363,300 km -> Total) against apogee (405,500 km -> Annular) shadow cone widths.",
            verificationKind: .eclipseSeparationBelow(maxSeparationDeg: 0.10)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_lun05_circular_lunar_distance",
            title: "Frozen Circular-Orbit Annular Lock",
            brokenSubsystemDescription: "A historical eclipse simulator accurately aligns nodes, yet classifies EVERY central solar eclipse in history as Annular—failing to reproduce the 2024 or 2017 Total Solar Eclipses.",
            brokenParameterKey: "lunarEccentricity",
            injectedValue: 0.000,
            nominalValue: 0.0549,
            clues: [
                FaultProbeClue(
                    id: "lun05_clue_diam",
                    telemetryKey: "Simulated Lunar Angular Diameter",
                    observedReading: "0.518° (Constant)",
                    expectedReading: "0.491° (Apogee) .. 0.548° (Perigee)",
                    clueHint: "At mean 384,400 km circular radius, Moon spans slightly LESS than mean solar 0.533°!"
                ),
                FaultProbeClue(
                    id: "lun05_clue_umbra",
                    telemetryKey: "Surface Umbra Cone Sign",
                    observedReading: "Negative (-58 km Antumbra)",
                    expectedReading: "Positive (+85 km Umbra at Perigee)",
                    clueHint: "Because mean umbra length is ~373,000 km, a frozen 384,400 km Moon can never reach Earth's surface!"
                ),
                FaultProbeClue(
                    id: "lun05_clue_ecc",
                    telemetryKey: "Lunar Orbital Eccentricity",
                    observedReading: "0.0000",
                    expectedReading: "0.0549",
                    clueHint: "Without 5.5% orbital ovality, the Moon never swings inside 373,000 km perigee."
                )
            ],
            candidateFixes: [
                "Restore lunar orbital eccentricity to 0.0549 so perigee approaches 363,300 km and casts a true positive umbra",
                "Shrink the Sun's physical radius by 15% in the simulation",
                "Lower Earth's atmosphere thickness to expose total eclipse shadows",
                "Set lunar orbit inclination to 0.0°"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Fascinating astronomical fact: at its average 384,400 km distance, the Moon is actually ~11,000 km too far away for its 373,000-km shadow cone to reach Earth! Only the Moon's 0.0549 orbital eccentricity brings it inside ~373,000 km around perigee to create Total Solar Eclipses."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["400", "same", "size", "coincidence", "half a degree"],
                ["oval", "ellipse", "closer", "farther", "distance"],
                ["far", "smaller", "ring", "fire", "short"],
                ["close", "bigger", "cover", "total", "shadow"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["antumbral convergence", "lunar perigee", "solar corona chromosphere", "saros resonance"],
            circularEchoRoots: ["annular", "antumbra"],
            anchorQuantities: ["400", "363,000", "405,000", "ring", "oval"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "By sheer coincidence, the Sun is roughly 400 times wider than the Moon and also 400 times farther away, so both look the exact same half-degree width in Earth's sky. However, because the Moon travels along a slight oval path whose distance changes between 363,000 km up close and 405,000 km far out, its apparent size shifts noticeably. When a solar eclipse catches the Moon close, its apparent circle grows larger than the Sun and blots it out totally. When an eclipse catches the Moon far out, its shadow cone tip stops short in space, leaving a glowing ring of fire.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 8
    )

    /// 【业务意图】：LUN-06 课程定义——破除“月球不自转”常见迷思，推导潮汐锁定的 1:1 同步自转及天平动让我们看到 59% 月面的几何机理。
    /// 【边界条件】：基于 27.32 天同步周期、±7.9° 经度天平动与 6.69° 倾角纬度天平动计算。
    /// 【副作用说明】：纯静态只读常量。
    public static let lun06: FeynmanLesson = FeynmanLesson(
        id: "LUN-06",
        module: .moonTidesEclipses,
        orderInModule: 6,
        title: "Tidal Locking & the Synchronous Moon",
        coreQuestion: "Earth always stares at the exact same Man-in-the-Moon face every night—does that mean the Moon doesn't rotate on its axis at all?",
        feynmanHook: "Stand in the middle of a room while a friend walks around a circular chair holding their nose pointed squarely at you the entire lap. Wait—as they circle you, their nose faces north, then west, then south, then east! To keep showing you the same front face, they HAD to spin exactly once per orbit!",
        keyEquationDisplay: "T_spin = T_orbit = 27.3217 days ; Libration exposes 59% of lunar sphere",
        intuitionBet: IntuitionBetPrompt(
            question: "Suppose a magic wrench suddenly froze the Moon's spin relative to distant stars (0 rotations per orbit) while it kept orbiting Earth every 27.3 days. What would backyard observers on Earth see?",
            scenarioContext: "With zero axial rotation, the Moon's face keeps pointing steadily toward one fixed constellation in space.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Nothing changes—we already see the same face because the Moon does not spin",
                    rationale: "Confuses orbital lock with zero inertial spin; fixed orientation in space would expose ALL sides to Earth!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "non_rotating_moon"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "We would watch the Moon slowly reveal its entire 360° surface—near side AND far side—every month",
                    rationale: "Inertially non-spinning objects keep facing fixed stars, so circling Earth once rotates every side past our line of sight.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "The Moon's dark side would turn permanently black because it never catches sunlight",
                    rationale: "Sunlight hits all sides as the Moon orbits the Sun; 'far side' is NOT a 'dark side'!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "permanent_dark_side"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Earth's magnetic north pole snaps the Moon's iron core like a compass needle",
                    rationale: "Lunar tidal locking comes purely from gravitational tidal torque dissipation, not magnetism.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "magnetic_tidal_locking"
                )
            ],
            revealExplanation: "Inertially, the Moon rotates counter-clockwise once every 27.32 days—perfectly synchronized with its 27.32-day orbital revolution! Billions of years ago, Earth raised huge rock tides on the young fast-spinning Moon; tidal friction bled away excess spin until the Moon's elongated tidal bulge locked pointing straight at Earth. Even better, elliptical speed variations (Kepler's 2nd Law!) let the Moon wobble slightly so we glimpse 59% of its globe over time!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "synchronous_tidal_locking",
            initialParameters: [
                "lunarEccentricity": 0.0549,
                "lunarSpinToOrbitRatio": 1.0,
                "librationLongitudeDeg": 7.9,
                "visibleSurfacePercent": 59.0,
                "siderealPeriodDays": 27.3217
            ],
            verificationGoalDescription: "Compare 1:1 synchronous lunar spin against 0:1 non-rotating spin across half an orbit to observe fixed-face locking vs. full 360° exposure.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_lun06_unlocked_spin_rate",
            title: "Unlocked Inertial-Zero Lunar Spin",
            brokenSubsystemDescription: "A Moon ephemeris simulation set lunar spin rate to 0.0°/day ('non-rotating'), causing Earth telescopes to see Mare Moscoviense on the far side rotate straight into view two weeks later.",
            brokenParameterKey: "lunarSpinToOrbitRatio",
            injectedValue: 0.0,
            nominalValue: 1.0,
            clues: [
                FaultProbeClue(
                    id: "lun06_clue_sub",
                    telemetryKey: "Sub-Earth Lunar Longitude (14 Days)",
                    observedReading: "180° (Far Side Facing Earth)",
                    expectedReading: "0° ± 7.9° (Near Side Locked)",
                    clueHint: "After half an orbit without spin, the hemisphere opposite Earth now faces us directly."
                ),
                FaultProbeClue(
                    id: "lun06_clue_ratio",
                    telemetryKey: "Spin-to-Orbit Frequency Ratio",
                    observedReading: "0.00 : 1",
                    expectedReading: "1.00 : 1 (Synchronous)",
                    clueHint: "Maintaining one face toward Earth demands 1 full inertial rotation per orbital lap."
                ),
                FaultProbeClue(
                    id: "lun06_clue_cov",
                    telemetryKey: "Cumulative Observable Surface",
                    observedReading: "100% every month",
                    expectedReading: "59% (via libration)",
                    clueHint: "True libration exposes only thin 9% slivers past the edge—never the central far side."
                )
            ],
            candidateFixes: [
                "Set lunar spin-to-orbit ratio to 1:1 (one 27.32-day inertial rotation per orbit) so the tidal bulge stays locked Earthward",
                "Set lunar orbital inclination to 0.0° to hide the far side",
                "Reverse the Moon's orbital revolution around Earth",
                "Freeze Earth's 24-hour spin to match the Moon"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "To keep one face fixed toward an interior observer while walking a circle, you must rotate once per circle (1:1 synchronous lock). Setting spin rate to zero makes the Moon point steadily toward distant stars, sweeping 100% of its surface past Earth in 27.3 days."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["spin", "rotate", "turn", "once"],
                ["orbit", "lap", "circle", "same time", "27"],
                ["bulge", "gravity", "friction", "slow", "lock"],
                ["same face", "59%", "wobble", "far side", "edge"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["synchronous spin-orbit resonance", "optical libration", "viscoelastic tidal dissipation", "sub-terrestrial meridian"],
            circularEchoRoots: ["tidally locked", "synchronous"],
            anchorQuantities: ["once", "27.3", "59%", "same face", "wobble"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "The Moon definitely spins—it simply spins exactly once in the same 27.3 days it takes to circle Earth. Picture walking around a chair while keeping your nose aimed at the chair: by the time you complete one circle, your nose has faced every wall in the room, so you clearly turned once on your heel. Early in history, Earth's tidal pull stretched a rock bulge on the Moon and dragged like a brake until its spin locked cleanly to its orbit. Better yet, because the Moon's orbital speed wobbles slightly along an oval, we actually peek around its edges to see 59% over time.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：模块四全部六节课程的顺序集合。
    /// 【边界条件】：严格保持 LUN-01 至 LUN-06 顺序。
    /// 【副作用说明】：无。
    public static let lessons: [FeynmanLesson] = [lun01, lun02, lun03, lun04, lun05, lun06]

    /// 【业务意图】：LUN-01 扩展解析与四张专属记忆卡片种子。
    public static let extLun01: LessonStudyExtension = LessonStudyExtension(
        lessonID: "LUN-01",
        workedProblemPrompt: "Relate lunar elongation angle to illuminated disk fraction and compute why a synodic month lasts 2.21 days longer than a sidereal orbit.",
        derivationSteps: [
            WorkedDerivationStep(id: "lun01_s1", stepNumber: 1, expression: "k = (1 - cos elongation)/2 : 0° -> 0%, 90° -> 50%, 180° -> 100%", narrative: "Viewed from side angles, half of the uniformly sunlit hemisphere projects as crescents, straight quarters, or gibbous ovals."),
            WorkedDerivationStep(id: "lun01_s2", stepNumber: 2, expression: "1/T_syn = 1/T_sid - 1/T_year = 1/27.3217 - 1/365.256 => T_syn = 29.5306 d", narrative: "Earth advances ~27° around the Sun each lunar orbit, requiring 2.21 extra days to catch up with the Sun."),
            WorkedDerivationStep(id: "lun01_s3", stepNumber: 3, expression: "During First Quarter (90° E), Sun sets at 18:00 while Moon culminates overhead", narrative: "Seeing both Sun and half-lit Moon simultaneously in blue sky disproves Earth's shadow immediately.")
        ],
        quantitativeResultSummary: "Half the Moon is permanently lit; phases sweep from 0% to 100% over a 29.53-day synodic cycle as viewing geometry changes.",
        historicalBreakthroughNote: "Anaxagoras in 5th-century BCE Athens correctly deduced that the Moon shines purely by reflected sunlight and that phases come from geometry—risking exile for teaching the Moon was an ordinary rocky body rather than a deity.",
        prerequisiteLessonIDs: [],
        observatoryFieldTip: "Test the 'Orange & Lamp' geometry right inside the Celestial Lab by watching the sunlit lunar phase disk match Earth-Moon-Sun angle as you scrub the date.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "LUN-01",
                module: .moonTidesEclipses,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Give a rapid observational proof anyone can check in afternoon daylight showing Earth's shadow does NOT make Moon phases.",
                backAnchorExplanation: "Step outside in mid-afternoon during First Quarter Moon: both the Sun and the half-lit Moon are visible high above the horizon together—meaning Earth cannot possibly sit between them casting a shadow!",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.3,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "LUN-01",
                module: .moonTidesEclipses,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A sky simulation depicts a First Quarter Moon with a concave black bite instead of a straight central terminator line. What physical bug was introduced?",
                backAnchorExplanation: "It rendered Earth's eclipse umbra across the Moon instead of computing 3D solar illumination angle (1 - cos elongation)/2.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 3.8,
                dayOffset: 1.5
            ),
            RecallCardSeed(
                lessonID: "LUN-01",
                module: .moonTidesEclipses,
                promptKind: .quantitativePrediction,
                frontQuestion: "When the Moon stands 120° away from the Sun in the evening sky (cos 120° = -0.5), what exact percentage of its Earth-facing disk is sunlit?",
                backAnchorExplanation: "Illumination = (1 - cos 120°) / 2 = (1 - (-0.5)) / 2 = 0.75, or 75% (a waxing gibbous Moon).",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.1,
                dayOffset: 3.0
            ),
            RecallCardSeed(
                lessonID: "LUN-01",
                module: .moonTidesEclipses,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why does a full cycle of Moon phases take 29.53 days when the Moon completes a 360° orbit around Earth in only 27.32 days?",
                backAnchorExplanation: "While the Moon orbits Earth once in 27.32 days, Earth orbits ~27° around the Sun—so the Sun has shifted eastward in our sky and the Moon needs 2.21 extra days to catch back up to the same Sun-Moon alignment.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.4,
                dayOffset: 5.0
            )
        ]
    )

    /// 【业务意图】：LUN-02 扩展解析与四张专属记忆卡片种子。
    public static let extLun02: LessonStudyExtension = LessonStudyExtension(
        lessonID: "LUN-02",
        workedProblemPrompt: "Derive the lunar differential tidal acceleration at Earth's near and far surfaces and evaluate equilibrium lunar tide height.",
        derivationSteps: [
            WorkedDerivationStep(id: "lun02_s1", stepNumber: 1, expression: "a_near - a_center ≈ +2*mu_M*R_E / d^3 = +1.102 um/s² (toward Moon)", narrative: "Near ocean feels stronger gravitational attraction than Earth's solid center."),
            WorkedDerivationStep(id: "lun02_s2", stepNumber: 2, expression: "a_far - a_center ≈ -2*mu_M*R_E / d^3 = -1.102 um/s² (away from Moon!)", narrative: "Earth's center falls slightly ahead of the far ocean, creating an identical outward stretch relative to Earth."),
            WorkedDerivationStep(id: "lun02_s3", stepNumber: 3, expression: "Delta h_lunar = (3/2)*(M_M/M_E)*(R_E/d)^3 * R_E = 0.537 m", narrative: "45° tractive shear slides oceans horizontally toward both 0° and 180° bulges.")
        ],
        quantitativeResultSummary: "1/d³ differential gravity yields ~1.10 µm/s² outward acceleration on both near and far sides, producing a 0.54 m equilibrium twin tide.",
        historicalBreakthroughNote: "Isaac Newton solved the twin-bulge mystery in 1687 by subtracting central planetary acceleration from surface attraction—explaining why high tide arrives every 12h 25m rather than once every 24h 50m.",
        prerequisiteLessonIDs: ["ORB-01", "ORB-06"],
        observatoryFieldTip: "Enable the Tidal Vector Field ring in the Celestial Lab to see arrows pointing radially OUT at 0° and 180°, IN at 90°/270°, and sliding sideways at 45°.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "LUN-02",
                module: .moonTidesEclipses,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why do ocean coasts experience TWO high tides per lunar day—including one when the Moon is straight below our feet on Earth's opposite side?",
                backAnchorExplanation: "Gravity weakens with distance, so the Moon pulls the near ocean harder than Earth's core and pulls Earth's core harder than the far ocean—leaving the far ocean trailing behind into an opposite second bulge.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.3,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "LUN-02",
                module: .moonTidesEclipses,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A marine physics model applies the Moon's exact center-to-center gravitational pull uniformly to every ocean grid cell and predicts 0.00 m tides worldwide. What went wrong?",
                backAnchorExplanation: "Uniform acceleration drops Earth and oceans together identically; tides require the 1/d³ spatial DIFFERENCE between local pull and Earth-center pull.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.6,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "LUN-02",
                module: .moonTidesEclipses,
                promptKind: .quantitativePrediction,
                frontQuestion: "If the Moon had stayed at 1/2 its current distance (192,200 km) earlier in Earth's geological history, how many times taller would ocean tides have been?",
                backAnchorExplanation: "Tidal height scales as 1/d³: halving distance multiplies tidal forces and equilibrium heights by 2³ = 8 times larger!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.7,
                dayOffset: 3.5
            ),
            RecallCardSeed(
                lessonID: "LUN-02",
                module: .moonTidesEclipses,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Lunar tidal lifting is only 1/9,000,000th of Earth's downward gravity—why doesn't Earth's gravity squash that tiny upward tug down to microscopic millimeters?",
                backAnchorExplanation: "Vertical tidal lifting barely changes sea level directly; instead, the HORIZONTAL tangential squeeze component at 45° latitudes slides ocean water sideways unopposed by vertical gravity across entire ocean basins!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.8,
                dayOffset: 6.0
            )
        ]
    )

    /// 【业务意图】：LUN-03 扩展解析与四张专属记忆卡片种子。
    public static let extLun03: LessonStudyExtension = LessonStudyExtension(
        lessonID: "LUN-03",
        workedProblemPrompt: "Contrast the Sun-to-Moon direct gravity ratio against the Sun-to-Moon tidal gradient ratio, then compute spring and neap equilibrium ranges.",
        derivationSteps: [
            WorkedDerivationStep(id: "lun03_s1", stepNumber: 1, expression: "Direct gravity ratio: (mu_S/d_S²) / (mu_M/d_M²) = 5.93 mm/s² / 0.0332 mm/s² = 179x", narrative: "Raw solar attraction dominates orbital motion around the Sun."),
            WorkedDerivationStep(id: "lun03_s2", stepNumber: 2, expression: "Tidal gradient ratio: (mu_S/d_S³) / (mu_M/d_M³) = 179 / 389.2 = 0.459 (45.9%)", narrative: "Dividing by the 389x distance ratio leaves the Moon 2.18x stronger tidally than the Sun."),
            WorkedDerivationStep(id: "lun03_s3", stepNumber: 3, expression: "Spring (0°/180°) = 0.54*(1 + 0.46) = 0.79 m ; Neap (90°) = 0.54*(1 - 0.46) = 0.29 m", narrative: "Superposition switches tidal range by 2.7x twice each synodic month.")
        ],
        quantitativeResultSummary: "Solar tides equal 46% of lunar tides, generating 1.46× spring highs at New/Full Moon and 0.54× neap lows at Quarter Moons.",
        historicalBreakthroughNote: "George Darwin (son of Charles Darwin) pioneered harmonic tidal decomposition in the late 1800s—separating lunar M2, solar S2, and elliptical N2 wave frequencies still used to predict coastal harbor tables today.",
        prerequisiteLessonIDs: ["LUN-01", "LUN-02"],
        observatoryFieldTip: "Rotate lunar phase from 0° to 90° to 180° in the Celestial Lab while watching the overlapping cyan (Moon) and gold (Sun) tidal ellipses reinforce and cancel.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "LUN-03",
                module: .moonTidesEclipses,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why does the tiny Moon rule ocean tides more strongly than the huge Sun, and when do they team up vs. fight each other?",
                backAnchorExplanation: "Tides fade with distance CUBED, so the Sun's 389× larger distance cuts its tidal pull to 46% of the Moon's. At New and Full Moon they line up to boost big spring tides (1.46×); at Quarter Moons they cross at 90° and cancel down to neap tides (0.54×).",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.4,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "LUN-03",
                module: .moonTidesEclipses,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A tidal simulator computes solar tide = 2.20× lunar tide and claims high tide follows noon/midnight during neap tides instead of the Moon. What power law broke?",
                backAnchorExplanation: "It scaled tides by 1/d² instead of 1/d³ (or overstated solar tidal ratio), forgetting that dividing by 389× Sun-Moon distance drops solar tide to 0.46× lunar.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.8,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "LUN-03",
                module: .moonTidesEclipses,
                promptKind: .quantitativePrediction,
                frontQuestion: "What is the equilibrium ratio between a Spring tide range and a Neap tide range if solar tide equals 0.46 of lunar tide?",
                backAnchorExplanation: "Spring / Neap = (1.00 + 0.46) / (1.00 - 0.46) = 1.46 / 0.54 = 2.70 times larger during Spring tides!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.6,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "LUN-03",
                module: .moonTidesEclipses,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why do 'Perigean Spring Tides' (popularly called King Tides) occur slightly after New or Full Moon rather than on the exact astronomical hour?",
                backAnchorExplanation: "Friction against shallow continental shelves and Coriolis rotation across ocean basins introduces a 1–2 day phase lag between peak gravitational forcing and peak coastal wave arrival.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.1,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：LUN-04 扩展解析与四张专属记忆卡片种子。
    public static let extLun04: LessonStudyExtension = LessonStudyExtension(
        lessonID: "LUN-04",
        workedProblemPrompt: "Calculate maximum ecliptic offset of the tilted lunar orbit and derive the 173.3-day interval between eclipse seasons.",
        derivationSteps: [
            WorkedDerivationStep(id: "lun04_s1", stepNumber: 1, expression: "z_max = 384,400 km * sin(5.145°) = 34,470 km (vs Earth radius 6,378 km)", narrative: "At 90° from nodes, Moon passes 5.4 Earth radii above or below the Sun-Earth line."),
            WorkedDerivationStep(id: "lun04_s2", stepNumber: 2, expression: "Node regression = -19.35°/yr => Sun crosses same node every 346.62 days (Eclipse Year)", narrative: "Sun overtakes the backward-precessing lunar nodes slightly earlier each calendar year."),
            WorkedDerivationStep(id: "lun04_s3", stepNumber: 3, expression: "Eclipse season interval = 346.62 / 2 = 173.31 days (~5.7 months)", narrative: "Every 173 days, a ~34-day window opens where New/Full Moon passes inside ±1.54° ecliptic latitude.")
        ],
        quantitativeResultSummary: "A 5.145° orbital tilt separates New Moon up to 34,470 km from the ecliptic, confining eclipses to two ~34-day seasons every 173.3 days.",
        historicalBreakthroughNote: "Ancient Babylonian astronomers noticed the 18-year 11-day Saros resonance—where 223 synodic months nearly match 242 draconic node-crossing months and 239 anomalistic distance months—predicting eclipses centuries before Kepler!",
        prerequisiteLessonIDs: ["LUN-01"],
        observatoryFieldTip: "Drag the lunar node longitude slider in the Celestial Lab to watch the Moon-Sun separation drop inside the 1.5° eclipse bulls-eye twice every eclipse year.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "LUN-04",
                module: .moonTidesEclipses,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why don't we get a solar eclipse every New Moon and a lunar eclipse every Full Moon?",
                backAnchorExplanation: "The Moon's orbital ring is tilted 5.1° relative to Earth's ring around the Sun, swinging New Moons up to 34,000 km above or below Earth's line to the Sun—so eclipses only occur twice a year near the two crossing nodes.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.7,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "LUN-04",
                module: .moonTidesEclipses,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A simulator forecasts 12 solar eclipses and 12 lunar eclipses every year, locking lunar ecliptic latitude strictly to 0.00°. Which lunar element was wiped?",
                backAnchorExplanation: "Lunar orbital inclination (5.145° to the ecliptic) was flattened to 0.0°, turning every New and Full Moon into a central eclipse.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.1,
                dayOffset: 1.5
            ),
            RecallCardSeed(
                lessonID: "LUN-04",
                module: .moonTidesEclipses,
                promptKind: .quantitativePrediction,
                frontQuestion: "Why do eclipse seasons arrive roughly 19 days EARLIER each calendar year (moving through the seasons over 18.6 years)?",
                backAnchorExplanation: "Solar gravity torques the Moon's tilted orbit backward by 19.35°/year, shortening the Eclipse Year to 346.62 days—about 18.6 days shorter than a 365.25-day solar year!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.5,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "LUN-04",
                module: .moonTidesEclipses,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why can EVERY observer on Earth's night side see a total lunar eclipse, whereas a total solar eclipse covers only a skinny ~150 km path?",
                backAnchorExplanation: "Earth is 3.7× wider than the Moon, casting a huge ~9,000 km-wide umbra at lunar distance that swallows the entire Moon; the tiny Moon's pointed shadow barely grazes Earth as a narrow ~150 km spot!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.2,
                dayOffset: 5.5
            )
        ]
    )

    /// 【业务意图】：LUN-05 扩展解析与四张专属记忆卡片种子。
    public static let extLun05: LessonStudyExtension = LessonStudyExtension(
        lessonID: "LUN-05",
        workedProblemPrompt: "Compare lunar apparent angular diameter at perigee (363,300 km) vs. apogee (405,500 km) against solar disk limits and umbra length.",
        derivationSteps: [
            WorkedDerivationStep(id: "lun05_s1", stepNumber: 1, expression: "Solar disk: 2*R_Sun/d_Earth ∈ [0.524° (Jul), 0.542° (Jan)], mean = 0.533°", narrative: "Earth's slight eccentricity shifts Sun's apparent width by ±1.7%."),
            WorkedDerivationStep(id: "lun05_s2", stepNumber: 2, expression: "Perigee Moon (363,300 km): 2*1737.4/363300 = 0.548° > Sun -> Umbra hits Earth (Total)", narrative: "Moon's ~373,000 km shadow cone reaches Earth's surface cleanly at perigee."),
            WorkedDerivationStep(id: "lun05_s3", stepNumber: 3, expression: "Apogee Moon (405,500 km): 2*1737.4/405500 = 0.491° < Sun -> Antumbra hits Earth (Annular)", narrative: "Shadow apex stops ~32,500 km short of Earth, exposing a 0.04° bright Ring of Fire!")
        ],
        quantitativeResultSummary: "Moon's 0.0549 eccentricity flips central solar eclipses between Total (0.548° perigee) and Annular (0.491° apogee).",
        historicalBreakthroughNote: "Because tidal friction slowly pushes the Moon away from Earth by 3.8 cm/year, in roughly 600 million years the Moon will permanently shrink smaller than the Sun in our sky—ending Total Solar Eclipses on Earth forever!",
        prerequisiteLessonIDs: ["LUN-04"],
        observatoryFieldTip: "Sweep lunar distance between 363,300 km and 405,500 km in the Celestial Eclipse geometry view and watch the umbra cone tip cross Earth's surface into negative antumbra.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "LUN-05",
                module: .moonTidesEclipses,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Explain why Earth gets BOTH total solar eclipses and Ring-of-Fire annular eclipses depending on when the alignment falls.",
                backAnchorExplanation: "Sun and Moon both span roughly 0.53° in the sky, yet the Moon travels an oval orbit between 363,000 km and 405,000 km away. Close to Earth it looks big enough to blot out the Sun completely; far from Earth it looks slightly too small, leaving a blazing edge ring.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.0,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "LUN-05",
                module: .moonTidesEclipses,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An orbital eclipse calculator classifies 100% of central solar eclipses as Annular and freezes Moon angular diameter at 0.518°. Which lunar orbital element was zeroed?",
                backAnchorExplanation: "Lunar orbital eccentricity (0.0549) was zeroed to circular 384,400 km, which falls slightly beyond the Moon's 373,000 km umbra cone tip!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.9,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "LUN-05",
                module: .moonTidesEclipses,
                promptKind: .quantitativePrediction,
                frontQuestion: "Why is a solar eclipse at 384,400 km mean lunar distance slightly too narrow to cover the Sun? Compare mean Moon shadow length (~373,000 km) to surface distance.",
                backAnchorExplanation: "Earth's surface on the Moon-facing side sits at 384,400 - 6,378 = 378,022 km—still ~5,000 km BEYOND the 373,000 km umbra apex—making mean-distance solar eclipses annular unless the Moon is closer toward perigee!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.4,
                dayOffset: 4.5
            ),
            RecallCardSeed(
                lessonID: "LUN-05",
                module: .moonTidesEclipses,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why can a single rare 'Hybrid' solar eclipse appear Annular at sunrise/sunset and Total along the middle of its path at noon?",
                backAnchorExplanation: "Earth's curved surface bulges ~6,378 km closer to the Moon right underneath the sub-lunar noon point than out at the dawn/dusk horizon limbs—just enough for the umbra apex to miss at the horizon yet touch Earth at noon!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.7,
                dayOffset: 7.0
            )
        ]
    )

    /// 【业务意图】：LUN-06 扩展解析与四张专属记忆卡片种子。
    public static let extLun06: LessonStudyExtension = LessonStudyExtension(
        lessonID: "LUN-06",
        workedProblemPrompt: "Demonstrate 1:1 synchronous spin geometry and compute longitudinal optical libration from lunar eccentricity e = 0.0549.",
        derivationSteps: [
            WorkedDerivationStep(id: "lun06_s1", stepNumber: 1, expression: "omega_spin = 2*pi / 27.3217 d = omega_orbit_mean = 13.176° / day", narrative: "Equal spin and orbital periods lock the Moon's average near-side meridian toward Earth."),
            WorkedDerivationStep(id: "lun06_s2", stepNumber: 2, expression: "Longitudinal libration ≈ ±2*e*(180°/pi) + (1/4)e²... ≈ ±6.3° orbital + ±1.6° parallax ≈ ±7.9°", narrative: "Constant spin vs. variable Keplerian speed around oval orbit lets us peek nearly 8° past east/west limbs."),
            WorkedDerivationStep(id: "lun06_s3", stepNumber: 3, expression: "Combined latitudinal (±6.7°) + longitudinal (±7.9°) libration => 59% total visible globe", narrative: "Only 41% of the Moon stays hidden from Earth permanently—not 50%.")
        ],
        quantitativeResultSummary: "Synchronized 27.32-day spin locks the near face Earthward via tidal dissipation, while orbital speed and tilt librations reveal 59% of the Moon.",
        historicalBreakthroughNote: "Galileo spotted lunar libration shortly after building his 1609 telescope, and Soviet Luna 3 photographed the remaining hidden 41% lunar far side for the first time in October 1959.",
        prerequisiteLessonIDs: ["ORB-02", "LUN-02"],
        observatoryFieldTip: "Toggle lunar spin ratio between 1.0 (locked) and 0.0 (non-rotating) in the Celestial Lab to see instantaneously how 0:1 non-spin would spin the entire Moon before our eyes.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "LUN-06",
                module: .moonTidesEclipses,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Refute the claim that 'the Moon doesn't rotate on its axis because we always see the same side.'",
                backAnchorExplanation: "Walk around a lamp while keeping your face pointed at it: you must turn once on your heels during each lap to keep facing inward. Likewise, the Moon spins exactly once every 27.3 days to stay locked toward Earth.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.6,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "LUN-06",
                module: .moonTidesEclipses,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A lunar globe sim sets spin-to-orbit ratio to 0.0:1, causing Earth observers to watch the lunar far side rotate straight past every two weeks. Why?",
                backAnchorExplanation: "Zero inertial rotation keeps the Moon facing fixed background stars, so circling Earth exposes 100% of its longitudes once per 27.3-day orbit instead of locking at 1:1.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.2,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "LUN-06",
                module: .moonTidesEclipses,
                promptKind: .quantitativePrediction,
                frontQuestion: "What fraction of the Moon's entire spherical surface is eventually visible from Earth over many months thanks to optical libration (not just 50%)?",
                backAnchorExplanation: "Approximately 59% of the Moon's surface becomes visible from Earth over time via ±7.9° longitudinal, ±6.7° latitudinal, and diurnal parallax librations.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.5,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "LUN-06",
                module: .moonTidesEclipses,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "How does Kepler's Second Law directly drive the Moon's ±7.9° longitudinal libration wobble?",
                backAnchorExplanation: "The Moon spins at a rock-steady constant angular rate, whereas its elliptical orbital speed speeds up near perigee and slows near apogee—causing orbital sweep angle to temporarily outrun or lag spin angle!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.3,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：模块四全部六节学习扩展集合。
    public static let studyExtensions: [LessonStudyExtension] = [
        extLun01, extLun02, extLun03, extLun04, extLun05, extLun06
    ]
}
