import Foundation

/// 【职责说明】：提供模块三《黄赤交角、四季辐射通量与日行迹》（SEA-01 ~ SEA-06）全部六节费曼课程、数值推导扩展与主动回忆卡片种子。
/// 【设计模式】：静态嵌入式课程目录模块（Embedded Curriculum Module）。
/// 【设计原则】：遵循单一职责原则(SRP)与天球几何精确性规范。
public enum Module3SeasonsGeometryCurriculum {
    /// 【业务意图】：SEA-01 课程定义——破除“夏近日冬远日”季节误区，以 23.44 度固定倾角与南半球反季节实证阐明四季成因。
    /// 【边界条件】：基于地球 1 月 3 日近日点 (0.983 AU) 与 7 月 4 日远日点 (1.017 AU) 精确几何参数。
    /// 【副作用说明】：纯静态只读常量。
    public static let sea01: FeynmanLesson = FeynmanLesson(
        id: "SEA-01",
        module: .seasonsGeometry,
        orderInModule: 1,
        title: "Axial Tilt vs. the Distance Myth",
        coreQuestion: "Earth actually sweeps closest to the Sun every early January—so why are Northern Hemisphere winters freezing in January and summers scorching in July?",
        feynmanHook: "Picture tilting a dinner plate under a bright kitchen heat lamp versus sliding the plate half an inch closer across the counter. Earth's orbit is nearly a true circle, so being 3% closer in January barely changes total sunshine—whereas our planet's fixed 23.44° spin tilt swings overhead sunlight dramatically between hemispheres.",
        keyEquationDisplay: "r_peri = 0.983 AU (Jan 3) vs r_aph = 1.017 AU (Jul 4) ; epsilon = 23.439 deg",
        intuitionBet: IntuitionBetPrompt(
            question: "Even many Harvard graduates polled in a famous science documentary believed summer happens because Earth orbits closer to the Sun in July. Which fact alone destroys the distance theory?",
            scenarioContext: "Earth orbits the Sun at eccentricity 0.0167 while its spin axis keeps pointing steadily toward Polaris all year.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Earth is 5 million km CLOSER to the Sun in January—yet July is summer in North America and winter in Australia",
                    rationale: "If distance caused seasons, January would be global summer everywhere; instead opposite hemispheres flip seasons while distance changes flux by only ~6.9%.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Earth's spin axis rocks back and forth by 23.4° toward the Sun each summer",
                    rationale: "Earth's axis stays locked in space pointing toward Polaris (aside from 26,000-year precession); orbital motion around the Sun flips which end faces Sun.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "oscillating_axis_myth"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "The tilted summer hemisphere sits one Earth radius closer to the Sun, driving tropical heat",
                    rationale: "Earth's 6,378 km radius is just 0.004% of the 150-million-km Sun distance—completely negligible!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "hemisphere_proximity_myth"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Earth speeds up into an oval loop 30% closer to the Sun every Northern summer",
                    rationale: "Overestimates eccentricity by 18× and gets the perihelion month completely backward.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "private_universe_distance_myth"
                )
            ],
            revealExplanation: "Earth reaches perihelion (147.1 million km) around January 3 and aphelion (152.1 million km) around July 4. What actually drives seasons is Earth's fixed 23.44° axial tilt: in June the Northern Hemisphere tilts toward the Sun for steep noon rays and long days while Australia leans away into winter."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "seasons_tilt_vs_distance",
            initialParameters: [
                "observerLatitudeDeg": 40.71,
                "axialObliquityDeg": 23.439,
                "dayOfYear": 172.0,
                "perihelionDistanceAU": 0.9833,
                "aphelionDistanceAU": 1.0167
            ],
            verificationGoalDescription: "Measure June vs. December solar noon altitude at 40.7°N to confirm a seasonal swing >= 40° driven by the 23.44° axial obliquity.",
            verificationKind: .seasonalAltitudeSpan(minSummerMinusWinterDeg: 40.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sea01_zero_obliquity_planet",
            title: "Perpetual-Equinox Zero-Tilt World",
            brokenSubsystemDescription: "A climate simulation of Earth shows zero seasonal change anywhere on the globe—New York stays stuck at permanent March weather year-round.",
            brokenParameterKey: "axialObliquityDeg",
            injectedValue: 0.0,
            nominalValue: 23.44,
            clues: [
                FaultProbeClue(
                    id: "sea01_clue_alt",
                    telemetryKey: "40.7°N Noon Sun Altitude (Jun vs Dec)",
                    observedReading: "49.3° vs 49.3°",
                    expectedReading: "72.7° vs 25.9°",
                    clueHint: "Solar noon height refuses to climb in June or sink in December."
                ),
                FaultProbeClue(
                    id: "sea01_clue_day",
                    telemetryKey: "40.7°N Daylight Duration",
                    observedReading: "12.0 h year-round",
                    expectedReading: "15.1 h (Jun) / 9.2 h (Dec)",
                    clueHint: "Day and night remain frozen in permanent equinox symmetry."
                ),
                FaultProbeClue(
                    id: "sea01_clue_decl",
                    telemetryKey: "Solar Declination Range",
                    observedReading: "0.0° to 0.0°",
                    expectedReading: "-23.44° to +23.44°",
                    clueHint: "The Sun stays locked directly over Earth's equator every day."
                )
            ],
            candidateFixes: [
                "Restore Earth's axial obliquity parameter from 0.0° back to 23.44°",
                "Increase Earth's orbital eccentricity from 0.017 to 0.35",
                "Move the observer from 40.7°N latitude to 0° equator",
                "Reverse Earth's daily spin direction from eastward to westward"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "With zero axial tilt (0°), Earth's spin axis stands straight upright relative to its orbital plane, locking the Sun over the equator every day (12-hour days everywhere). Restoring the 23.44° tilt generates the 46.88° solar altitude swing and shifting day lengths."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["tilt", "tilted", "lean", "leans", "23.4", "axis"],
                ["fixed", "same", "polaris", "steadily", "points"],
                ["january", "closest", "circle", "distance", "3%"],
                ["opposite", "southern", "hemisphere", "flip", "reverse"],
                ["sunlight", "higher", "angle", "day", "hours"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["axial obliquity", "insolation", "perihelion flux", "celestial declination"],
            circularEchoRoots: ["seasons", "seasonal"],
            anchorQuantities: ["23.4", "january", "closest", "opposite", "47"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "Earth's seasons cannot come from changing distance to the Sun, because Earth actually reaches its closest point in early January—while Northern winters freeze and Australia bakes in summer. Instead, seasons happen because Earth's spin axis stays tilted at 23.4 degrees and points steadily toward the same spot among the stars all year. Therefore, in June the northern half leans toward the Sun, putting the noon Sun 47 degrees higher and stretching daylight hours, while the southern half simultaneously leans away into short, cool winter days.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 7
    )

    /// 【业务意图】：SEA-02 课程定义——以手电筒斜射铺展实验阐明太阳高度角正弦投影（余弦定则）对地表能流密度的影响。
    /// 【边界条件】：涵盖 45°N 夏至 68.44° (93% 几何投影) 与冬至 21.56° (37% 几何投影) 精确比值。
    /// 【副作用说明】：纯静态只读常量。
    public static let sea02: FeynmanLesson = FeynmanLesson(
        id: "SEA-02",
        module: .seasonsGeometry,
        orderInModule: 2,
        title: "Sunbeam Angle & Cosine Spread",
        coreQuestion: "Why does a 68°-high June noon Sun roast dark pavement while a 22°-low December noon Sun barely warms your coat under an equally cloudless sky?",
        feynmanHook: "Shine a flashlight straight down onto a tiled floor: all of its beam packs tightly onto one square tile. Now tilt that flashlight down to 22 degrees—the exact same bundle of light smears across nearly three whole tiles, diluting its heat per square inch.",
        keyEquationDisplay: "I_ground = I_0 * cos(theta_zenith) = I_0 * sin(altitude)",
        intuitionBet: IntuitionBetPrompt(
            question: "At 45°N latitude, a clear noon Sun stands at 68.4° altitude in June versus 21.6° in December. Why does each square meter of level sidewalk receive 2.5× less raw geometric power in December?",
            scenarioContext: "Top-of-atmosphere solar beam power is ~1,361 W/m² perpendicular to the Sun's rays.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "A grazing winter sunbeam spreads its photons across a 2.7× wider ground patch via sin(altitude)",
                    rationale: "Beam footprint area grows as 1/sin(21.6°) = 2.72 tiles vs 1/sin(68.4°) = 1.07 tiles, diluting watts per m².",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Sunbeams cool down traveling the extra half-Earth width to winter hemispheres",
                    rationale: "Distance difference across Earth is tiny and winter air thickness alone is secondary to geometric beam spreading.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "air_distance_cooling"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "The Sun's nuclear core dims slightly during Northern winter months",
                    rationale: "Solar luminosity varies by < 0.1% across years and cannot make summer in Sydney while cooling Chicago.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "solar_output_variation"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Ground receives peak power at 45° grazing angles because rays bounce off twice",
                    rationale: "Maximum projection onto a flat surface occurs strictly perpendicular (90° overhead).",
                    isCorrectHypothesis: false,
                    misconceptionTag: "non_cosine_flux"
                )
            ],
            revealExplanation: "A 1 m² cylinder of sunlight aimed at 68.4° elevation paints a 1.08 m² oval on level ground (delivering 93% of beam intensity, ~1,224 W/m² TOA). At 21.6° elevation, that identical 1 m² cylinder stretches across 2.72 m² (37% intensity, ~517 W/m² TOA)—and steeper atmospheric slant absorbs even more!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "solar_cosine_flux_spread",
            initialParameters: [
                "observerLatitudeDeg": 45.0,
                "axialObliquityDeg": 23.439,
                "dayOfYear": 355.0,
                "summerNoonIrradianceWPerSqM": 1224.0,
                "winterNoonIrradianceWPerSqM": 517.0
            ],
            verificationGoalDescription: "Sweep day-of-year between solstices at 45°N to confirm >= 42° altitude span and 2.5× horizontal irradiance swing.",
            verificationKind: .seasonalAltitudeSpan(minSummerMinusWinterDeg: 42.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sea02_missing_cosine_projection",
            title: "Unphysical Flat-Beam Irradiance Model",
            brokenSubsystemDescription: "A solar farm energy forecaster predicts full 1,406 W/m² noon sunlight at 60°N on December 21—almost matching summer solstice output despite freezing twilight.",
            brokenParameterKey: "cosineProjectionExponent",
            injectedValue: 0.0,
            nominalValue: 1.0,
            clues: [
                FaultProbeClue(
                    id: "sea02_clue_alt",
                    telemetryKey: "60°N Dec 21 Noon Altitude",
                    observedReading: "6.56° above South horizon",
                    expectedReading: "6.56° above South horizon",
                    clueHint: "At barely 6.6° above the horizon, sunbeams skim almost parallel to flat ground."
                ),
                FaultProbeClue(
                    id: "sea02_clue_flux",
                    telemetryKey: "Horizontal TOA Irradiance",
                    observedReading: "1,406 W/m²",
                    expectedReading: "161 W/m²",
                    clueHint: "Raising cos(zenith) to power 0.0 replaces Lambert's cosine projection with 1.0!"
                ),
                FaultProbeClue(
                    id: "sea02_clue_ratio",
                    telemetryKey: "Beam Ground Footprint",
                    observedReading: "1.00 m²",
                    expectedReading: "8.75 m² per 1 m² beam",
                    clueHint: "A grazing 6.56° beam smears across 1 / sin(6.56°) = 8.75× area."
                )
            ],
            candidateFixes: [
                "Restore Lambert projection exponent to 1.0 so horizontal flux scales by sin(solar_altitude) = cos(zenith)",
                "Divide irradiance by the observer's longitude in degrees",
                "Subtract Earth's perihelion distance twice from the solar constant",
                "Force solar altitude to 90° year-round in the climate solver"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Ignoring the geometric sin(altitude) projection factor treats flat ground as if it tilted directly to face the low winter Sun (like a sun-tracking solar panel). On level ground at 60°N, sin(6.56°) = 0.114 cuts beam concentration nearly ninefold to 161 W/m²."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["spread", "spreads", "smear", "smears", "area", "wider"],
                ["angle", "low", "shallow", "high", "steep"],
                ["flashlight", "beam", "same", "light", "photons"],
                ["weak", "weaker", "dilute", "less", "energy"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Lambertian cosine law", "zenith angle", "airmass attenuation", "insolation flux"],
            circularEchoRoots: ["cosine", "sunbeam"],
            anchorQuantities: ["flashlight", "22", "68", "wider", "tiles"],
            minimumWordCount: 42,
            maximumWordCount: 165,
            modelMasterAnswer: "Think about shining a flashlight at the floor: point it straight down and all the light packs onto one tight bright tile, whereas tilting it sideways smears that same beam across three tiles. Sunlight works identically because beams hitting flat ground at a high 68-degree summer angle concentrate energy densely on every square foot. In winter, when the noon Sun sits down at a shallow 22-degree angle, the exact same rays spread thinly over a much wider area of dirt, so each patch receives far less heat.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 7
    )

    /// 【业务意图】：SEA-03 课程定义——推导昼长几何积分与四季热量滞后（热惯性浴缸模型）。
    /// 【边界条件】：基于 45°N 昼长从 8h34m 至 15h26m 精确弧度反余弦计算。
    /// 【副作用说明】：纯静态只读常量。
    public static let sea03: FeynmanLesson = FeynmanLesson(
        id: "SEA-03",
        module: .seasonsGeometry,
        orderInModule: 3,
        title: "Day-Length Integral & Seasonal Thermal Lag",
        coreQuestion: "Why do mid-latitudes swing from 8.6 hours of winter daylight to 15.4 hours of summer sun—and why does the hottest weather strike in late July rather than on June 21?",
        feynmanHook: "Imagine filling a huge swimming pool while water slowly leaks out through a drain. June 21 opens the inflow faucet widest, yet even in early July the open faucet STILL pours heat in faster than space drains it away—so temperature keeps climbing for another month!",
        keyEquationDisplay: "cos(H_0) = -tan(phi) * tan(delta) ; DayLength = (24 / pi) * H_0",
        intuitionBet: IntuitionBetPrompt(
            question: "At 45°N, June 21 brings both the highest Sun angle AND the longest daylight (15h 26m). So why is the warmest week of the year typically 4 to 6 weeks AFTER June 21?",
            scenarioContext: "Earth's oceans and continents absorb solar warmth by day and radiate infrared heat to space 24 hours a day.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Earth's orbit reaches perihelion in late July, pouring extra heat onto beaches",
                    rationale: "Aphelion (farthest point) actually occurs in early July; distance cannot explain late-July heat.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "july_perihelion_lag"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Earth continues gaining more sunlight per day than it loses until late July, storing heat in oceans and soil",
                    rationale: "Temperature peaks when incoming solar flux equals outgoing infrared cooling—well after peak June 21 inflow.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Longest day and hottest day actually happen together on June 21 except in cloudy coastal cities",
                    rationale: "Even dry inland deserts show a 3–5 week seasonal lag due to soil and atmospheric heat capacity.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "zero_thermal_lag"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Earth's 24-hour spin slows slightly in summer to stretch afternoon heating",
                    rationale: "Earth's solar day varies by less than a millisecond over seasons.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "variable_earth_spin"
                )
            ],
            revealExplanation: "Just as 2:00 PM is hotter than 12:00 noon even though the Sun peaks at noon, July is hotter than June 21. On June 21, 15.4 hours of steep sunlight dumps ~41.8 MJ/m²/day into northern oceans (5× winter's 8.4 MJ/m²/day!). As long as daily inflow exceeds infrared loss, temperature climbs until inflow and cooling cross in late July."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "daylight_integral_solstices",
            initialParameters: [
                "observerLatitudeDeg": 45.0,
                "axialObliquityDeg": 23.439,
                "dayOfYear": 172.0,
                "summerDaylightHours": 15.43,
                "winterDaylightHours": 8.57
            ],
            verificationGoalDescription: "Compare equinox (12.0 h) against June and December solstices at 45°N to observe >= 45° altitude span and 6.8-hour daylight shift.",
            verificationKind: .seasonalAltitudeSpan(minSummerMinusWinterDeg: 45.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sea03_equator_shift_error",
            title: "Broken Equinox Symmetry Offset",
            brokenSubsystemDescription: "A planetary ephemeris reports 13.2 hours of daylight at 45°N on the March 20 Vernal Equinox—breaking the universal 12-hour day/night equality.",
            brokenParameterKey: "equinoxDeclinationBiasDeg",
            injectedValue: 9.5,
            nominalValue: 0.0,
            clues: [
                FaultProbeClue(
                    id: "sea03_clue_eq",
                    telemetryKey: "March 20 Day Length (45°N)",
                    observedReading: "13.23 hours",
                    expectedReading: "12.00 hours",
                    clueHint: "At true equinox (declination 0°), cos(H0) = -tan(phi)*tan(0) = 0, forcing exactly 12 hours globally."
                ),
                FaultProbeClue(
                    id: "sea03_clue_dec",
                    telemetryKey: "Equinox Solar Declination",
                    observedReading: "+9.50°",
                    expectedReading: "0.00°",
                    clueHint: "Declination fails to cross Earth's celestial equator at zero ecliptic longitude."
                ),
                FaultProbeClue(
                    id: "sea03_clue_winter",
                    telemetryKey: "Dec 21 Minimum Declination",
                    observedReading: "-13.94°",
                    expectedReading: "-23.44°",
                    clueHint: "The entire seasonal sine wave has been shifted +9.5° northward."
                )
            ],
            candidateFixes: [
                "Zero out the +9.5° declination bias so solar declination oscillates symmetrically between -23.44° and +23.44°",
                "Shift observer latitude to the equator so daylight always stays 12 hours",
                "Shorten the Julian year from 365.25 days to 300 days",
                "Subtract 1.23 hours manually only on March 20"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Equinox literally means 'equal night' because solar declination crosses 0.00° on Earth's celestial equator, splitting every latitude circle smoothly in half (12.0 h lit, 12.0 h dark, plus ~8 min for refraction and solar disk radius). Zeroing the +9.5° declination bias restores exact symmetry."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["arc", "path", "longer", "hours", "15"],
                ["horizon", "higher", "tilt", "lean"],
                ["multiply", "total", "combined", "stack"],
                ["lag", "ocean", "store", "gain", "drain", "faucet", "heat"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["diurnal hour angle", "insolation integral", "thermal inertia", "radiative equilibrium"],
            circularEchoRoots: ["solstices", "daylight"],
            anchorQuantities: ["15.4", "8.6", "july", "june 21", "oceans"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "When Earth's northern half leans toward the Sun in June, the Sun's daily circle lifts higher across the sky, keeping it above our horizon for 15.4 hours instead of winter's 8.6 hours. Multiplying steeper noon rays by nearly twice as many daylight hours produces five times more daily heat. Yet June 21 is not our hottest week because oceans and land store warmth like a giant tub filling under an open faucet; therefore, for weeks after June 21, long sunny days still pour heat in faster than night cools it off, pushing peak warmth into late July.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：SEA-04 课程定义——解析极圈边界 (90° - 23.44° = 66.56°) 与极昼不落太阳的旋转几何。
    /// 【边界条件】：基于特罗姆瑟 69.65°N 夏至正午 43.8° 与午夜 +3.1° 地平高度基准校验。
    /// 【副作用说明】：纯静态只读常量。
    public static let sea04: FeynmanLesson = FeynmanLesson(
        id: "SEA-04",
        module: .seasonsGeometry,
        orderInModule: 4,
        title: "Midnight Sun & the Polar Circles",
        coreQuestion: "Why does the Sun glide cleanly around the entire 360° horizon at midnight without setting north of 66.56° latitude in June—and why is the Arctic Circle placed at that exact number?",
        feynmanHook: "Stick a wooden skewer through an orange tilted 23.4° beside a desk lamp and spin the skewer slowly. Everything inside a cap 23.4° wide around the top stem stays bathed in lamplight around all 360 degrees of spin—and 90° minus 23.44° equals 66.56°!",
        keyEquationDisplay: "|phi_polar| = 90 deg - epsilon = 66.561 deg ; h_midnight = phi + delta - 90 deg",
        intuitionBet: IntuitionBetPrompt(
            question: "At Tromso, Norway (69.65°N) on June 21, what does the Sun literally appear to do over 24 hours?",
            scenarioContext: "Earth turns smoothly eastward once every 24 hours while tilted +23.44° toward the Sun.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "It rises due east, climbs to 43.8° south at noon, and skims +3.1° above due north at midnight without setting",
                    rationale: "Every spin carries Tromso around a tilted circle inside the sunlit half: highest in the south, lowest—but still +3.1° up—in the north.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "It stops moving across the sky and hangs motionless overhead for six months",
                    rationale: "Only at 90° North Pole does solar altitude stay nearly constant around the azimuth; at 69.65°N it swings 40.7° up and down daily.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "stationary_polar_sun"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Midnight sun occurs everywhere north of 45° latitude during June",
                    rationale: "Requires 90° - phi <= 23.44°, placing the true boundary at 66.56° latitude.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "arbitrary_polar_circle"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "The Sun sets normally below the horizon, while arctic air reflects its glow upward like a mirror",
                    rationale: "True geometric midnight Sun sits physically above the mathematical horizon above 66.56°N.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "refraction_causes_midnight_sun"
                )
            ],
            revealExplanation: "Earth's day-night terminator cuts straight down through Earth's center, 23.44° past the North Pole in June. Any latitude within 23.44° of the pole (above 90° - 23.44° = 66.56°N) rotates completely inside the sunlit half—watching the Sun trace a tilted loop from 43.8° south down to +3.1° due north!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "polar_circle_midnight_sun",
            initialParameters: [
                "observerLatitudeDeg": 69.65,
                "axialObliquityDeg": 23.439,
                "dayOfYear": 172.0,
                "midnightAltitudeDeg": 3.09,
                "daylightHours": 24.0
            ],
            verificationGoalDescription: "Observe a latitude inside the Arctic Circle (> 66.56°N) on June 21 with 24.0-hour continuous daylight and summer-winter altitude span >= 45°.",
            verificationKind: .seasonalAltitudeSpan(minSummerMinusWinterDeg: 45.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sea04_misplaced_arctic_circle",
            title: "Shrunken Polar Cap Obliquity Fault",
            brokenSubsystemDescription: "Tromso (69.65°N) reports sunset and 6.4 hours of darkness on June 21 instead of continuous Midnight Sun.",
            brokenParameterKey: "axialObliquityDeg",
            injectedValue: 14.0,
            nominalValue: 23.44,
            clues: [
                FaultProbeClue(
                    id: "sea04_clue_day",
                    telemetryKey: "Tromso (69.65°N) Jun 21 Daylight",
                    observedReading: "17h 38m (Sets due NNW)",
                    expectedReading: "24h 00m (Midnight Sun)",
                    clueHint: "The Sun dips below the northern horizon instead of skimming +3.1° above it."
                ),
                FaultProbeClue(
                    id: "sea04_clue_circle",
                    telemetryKey: "Computed Arctic Circle Latitude",
                    observedReading: "76.00° N",
                    expectedReading: "66.56° N",
                    clueHint: "Polar circle boundary 90° - obliquity jumped northward by 9.4°."
                ),
                FaultProbeClue(
                    id: "sea04_clue_min",
                    telemetryKey: "Midnight Solar Altitude",
                    observedReading: "-6.35° (Dark)",
                    expectedReading: "+3.09° (Lit)",
                    clueHint: "Maximum solar declination only reaches +14.0°, leaving 69.65°N outside the sunlit polar cap."
                )
            ],
            candidateFixes: [
                "Restore planetary axial obliquity to 23.44° so the Arctic Circle returns to 90° - 23.44° = 66.56°N",
                "Rotate observer longitude 180 degrees from Norway to Alaska",
                "Increase observer elevation by 100 meters for horizon dip",
                "Advance the calendar to September 22 autumn equinox"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "The polar circles are defined exclusively by planetary axial tilt: Arctic Circle = 90° - obliquity. Lowering obliquity to 14° shrinks the perpetual-daylight cap to 76°N–90°N, plunging Tromso at 69.65°N back into ordinary day-night cycles."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["90", "66.5", "23.4", "minus", "cap"],
                ["spin", "spins", "turn", "circle", "24", "never"],
                ["lit", "sunlight", "half", "shadow", "line"],
                ["horizon", "skim", "skims", "north", "pole"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["circumpolar solar arc", "Arctic Circle colatitude", "solar terminator", "polar obliquity complement"],
            circularEchoRoots: ["midnight sun", "polar circles"],
            anchorQuantities: ["66.56", "23.4", "90", "24 hours", "cap"],
            minimumWordCount: 44,
            maximumWordCount: 170,
            modelMasterAnswer: "Imagine half of Earth lit by the Sun and half in night shadow. Because our planet leans 23.4 degrees toward the Sun in June, the sunlit half reaches 23.4 degrees past the North Pole, covering a whole northern cap down to latitude 90 minus 23.4, or 66.56 degrees. When Earth spins around once in 24 hours, anyone standing inside that polar cap simply circles around within the permanently lit side—so the Sun sweeps high to the south at noon and skims right along the northern horizon at midnight without ever dipping out of sight.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 8
    )

    /// 【业务意图】：SEA-05 课程定义——分解均时差两大独立谐波（轨道偏心率变速与黄赤交角赤经投影）。
    /// 【边界条件】：验证 2 月中旬 -14.3 分钟与 11 月初 +16.4 分钟双极值相位叠加。
    /// 【副作用说明】：纯静态只读常量。
    public static let sea05: FeynmanLesson = FeynmanLesson(
        id: "SEA-05",
        module: .seasonsGeometry,
        orderInModule: 5,
        title: "Equation of Time: Orbit Speed vs. Tilt",
        coreQuestion: "Why does a backyard sundial cross noon up to 16 minutes AHEAD of your wristwatch in November yet lag 14 minutes BEHIND in February?",
        feynmanHook: "Two separate astronomical clocks disagree with your smooth quartz watch. First, Earth's slightly oval orbit makes it rush past the Sun in January; second, the Sun marches along a 23.4°-tilted highway, so near the solstices its motion points nearly straight east, while at the equinoxes part of its daily march goes north or south instead!",
        keyEquationDisplay: "EoT = Apparent - Mean ≈ -7.66*sin(M) + 9.87*sin(2*lambda_sun) [min]",
        intuitionBet: IntuitionBetPrompt(
            question: "Which mechanism explains why sundial noon shifts up to ±16 minutes against uniform 24-hour clock noon across the year?",
            scenarioContext: "Your wristwatch keeps Mean Solar Time—an imaginary average Sun moving steadily eastward along the equator.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Earth's daily spin rate speeds up in autumn and slows down in winter by 16 minutes",
                    rationale: "Earth's spin speed is rock steady to a millisecond per day; it's the SUN's apparent eastward progress that wobbles!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "variable_earth_rotation_eot"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Two effects add together: elliptical orbital speed changes (±7.7 min) and projecting tilted ecliptic motion onto the equator (±9.9 min)",
                    rationale: "Eccentricity waves once per year while obliquity projection waves twice per year—combining to -14.3 min in Feb and +16.4 min in Nov.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Daylight saving time creates the 16-minute discrepancy between watches and shadows",
                    rationale: "Daylight saving jumps by a clean 60 minutes, completely unrelated to the smooth astronomical Equation of Time.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "dst_confusion"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Cold winter air refracts sunlight sideways at noon by 4 degrees",
                    rationale: "Atmospheric refraction bends light strictly vertically toward the zenith, never east-west along longitude.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "refraction_causes_eot"
                )
            ],
            revealExplanation: "True solar noon requires Earth to spin past the Sun's daily eastward shift. Near January perihelion Earth moves faster, demanding ~1°01' extra spin per day (-7.7 min wave). Independently, the 23.4° tilted ecliptic runs almost east-west at solstices and diagonal at equinoxes (+9.9 min twice-yearly wave). Adding both shifts reaches +16.4 min on Nov 3 and -14.3 min on Feb 11!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "equation_of_time_harmonics",
            initialParameters: [
                "observerLatitudeDeg": 40.71,
                "axialObliquityDeg": 23.439,
                "earthOrbitalEccentricity": 0.016709,
                "februaryPeakMinutes": -14.29,
                "novemberPeakMinutes": 16.40
            ],
            verificationGoalDescription: "Sample the Equation of Time across February (-14.3 min) and early November (+16.4 min) to separate both harmonic waves.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sea05_circular_orbit_eot",
            title: "Symmetric Circular-Orbit EoT Distortion",
            brokenSubsystemDescription: "A sundial calibration app shows completely symmetric equal peaks of +9.9 min and -9.9 min four times a year, missing November's +16.4-min high and February's -14.3-min low.",
            brokenParameterKey: "earthOrbitalEccentricity",
            injectedValue: 0.000,
            nominalValue: 0.0167,
            clues: [
                FaultProbeClue(
                    id: "sea05_clue_nov",
                    telemetryKey: "Nov 3 Equation of Time",
                    observedReading: "+9.77 min",
                    expectedReading: "+16.40 min",
                    clueHint: "Missing +6.63 minutes matches the absent annual eccentricity sine wave."
                ),
                FaultProbeClue(
                    id: "sea05_clue_feb",
                    telemetryKey: "Feb 11 Equation of Time",
                    observedReading: "-9.58 min",
                    expectedReading: "-14.29 min",
                    clueHint: "All four seasonal lobes collapsed into identical ±9.9 min amplitudes."
                ),
                FaultProbeClue(
                    id: "sea05_clue_ecc",
                    telemetryKey: "Orbital Eccentricity Parameter",
                    observedReading: "0.0000",
                    expectedReading: "0.0167",
                    clueHint: "Without elliptical speed variation, only the twice-yearly 23.44° tilt term remains."
                )
            ],
            candidateFixes: [
                "Restore Earth's orbital eccentricity to 0.0167 so Kepler's Second Law contributes the ±7.66 min annual harmonic",
                "Double axial obliquity to 46.8° to stretch the November lobe",
                "Subtract 4 minutes from every sidereal day calculation",
                "Shift geographic longitude 1.5° west across the prime meridian"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Setting orbital eccentricity to zero keeps Earth moving at perfectly uniform speed around the Sun, eliminating the -7.66*sin(M) harmonic. Only the double-frequency obliquity projection +9.87*sin(2*lambda) survives, producing four identical ±9.9-minute waves."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["two", "both", "combine", "twice"],
                ["speed", "oval", "ellipse", "faster", "january"],
                ["tilt", "tilted", "angled", "east", "equator"],
                ["sundial", "clock", "early", "late", "16", "14"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Equation of Time", "mean anomaly", "ecliptic longitude projection", "right ascension differential"],
            circularEchoRoots: ["equation of time", "sundial"],
            anchorQuantities: ["16", "14", "two", "23.4", "faster"],
            minimumWordCount: 46,
            maximumWordCount: 180,
            modelMasterAnswer: "Your wristwatch ticks at a rock-steady average pace, whereas a real sundial runs up to 16 minutes early in November and 14 minutes late in February because two different effects add together. First, Earth travels faster along its slightly oval path around January, shifting when the Sun lines up with noon. Second, since the Sun moves along a 23.4-degree tilted road, near the equinoxes part of its daily travel goes northward or southward instead of straight east, whereas near solstices it moves purely east. Thus, combining those one-year and twice-yearly waves gives the sundial's wiggle.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 9
    )

    /// 【业务意图】：SEA-06 课程定义——解码全年同一平太阳时刻太阳视位置“非对称 8 字形日行迹 (Analemma)”。
    /// 【边界条件】：水平角偏移 EoT * 0.25 deg/min (±4.1°)，垂直高度由赤纬主导 (±23.44°)，冬半环更宽大。
    /// 【副作用说明】：纯静态只读常量。
    public static let sea06: FeynmanLesson = FeynmanLesson(
        id: "SEA-06",
        module: .seasonsGeometry,
        orderInModule: 6,
        title: "Decoding the Figure-8 Solar Analemma",
        coreQuestion: "If you mount a camera pointing south and photograph the Sun at the exact same 12:00 clock time once a week all year, why do the 52 suns trace an asymmetric figure-8?",
        feynmanHook: "The figure-8 is simply a sky graph of the previous two lessons plotted simultaneously! Vertical up-and-down height tracks seasonal tilt (±23.4°), sideways left-and-right wiggle tracks the Equation of Time (±4.1°), and January perihelion swells the winter loop fat while squeezing the summer loop narrow.",
        keyEquationDisplay: "(Delta Azimuth, Declination) ≈ (0.25 deg/min * EoT(t), delta(t))",
        intuitionBet: IntuitionBetPrompt(
            question: "Inspect an authentic Earth solar analemma photographed at 12:00 local mean time throughout a full year. Why is the bottom (winter) loop noticeably wider and taller than the top (summer) loop?",
            scenarioContext: "At 12:00 mean noon, solar elevation matches seasonal declination while east-west offset matches 0.25° per minute of Equation of Time.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Both loops are actually identical mirror twins; camera lens distortion makes the lower one look bigger",
                    rationale: "Even plotted directly on angular spherical coordinates, the winter loop spans 8.2° wide vs summer's 4.5°.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "symmetric_analemma_myth"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Earth rushes past January perihelion right inside the southern winter half, boosting east-west EoT swing across the bottom loop",
                    rationale: "Near Jan 3 perihelion Earth's orbital velocity peaks, amplifying horizontal EoT drift from -14.3 to +16.4 min across autumn-winter.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Earth's spin axis wobbles like a toy top once every 365 days to carve out the 8",
                    rationale: "Axial precession takes 25,772 years; the annual figure-8 comes cleanly from orbital eccentricity and fixed tilt.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "annual_precession_wobble"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Because Earth tilts 23.4°, the analemma lies sideways horizontally at the North Pole",
                    rationale: "The north-south axis of the figure-8 still tracks seasonal altitude everywhere, though rotated along local meridian.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "wrong_orientation"
                )
            ],
            revealExplanation: "Because Equation of Time peaks at +16.4 minutes (Nov 3) and -14.3 minutes (Feb 11)—both while the Sun sits south of the celestial equator—the southern loop sweeps 30.7 minutes (7.7° of sky!) wide. Meanwhile, northern summer's June–August loop spans just +3.7 to -6.4 minutes (2.5° wide), making the top loop visibly slim."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "solar_analemma_figure8",
            initialParameters: [
                "observerLatitudeDeg": 40.71,
                "axialObliquityDeg": 23.439,
                "earthOrbitalEccentricity": 0.016709,
                "perihelionDayOfYear": 3.0,
                "obliquityAnalemmaWeight": 1.0
            ],
            verificationGoalDescription: "Trace the 365-day solar analemma across two checkpoints (June 21 apex and Nov 3 eastern flank) to confirm its asymmetric figure-8 loops.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sea06_collapsed_analemma",
            title: "Collapsed Teardrop Analemma Fault",
            brokenSubsystemDescription: "The annual noon-Sun composite curve collapsed into a single flattened teardrop oval with zero figure-8 crossing point.",
            brokenParameterKey: "obliquityAnalemmaWeight",
            injectedValue: 0.0,
            nominalValue: 1.0,
            clues: [
                FaultProbeClue(
                    id: "sea06_clue_shape",
                    telemetryKey: "Loop Self-Intersection Count",
                    observedReading: "0 crossings (Single Oval)",
                    expectedReading: "1 crossing (Figure-8)",
                    clueHint: "Removing the twice-yearly 2*lambda obliquity term leaves only a single 1-cycle ellipse!"
                ),
                FaultProbeClue(
                    id: "sea06_clue_summer",
                    telemetryKey: "July 26 Westward Swing",
                    observedReading: "+2.9 min (East)",
                    expectedReading: "-6.4 min (West)",
                    clueHint: "Summer loop width flipped sign because the 9.87*sin(2*lambda) tilt term vanished."
                ),
                FaultProbeClue(
                    id: "sea06_clue_weight",
                    telemetryKey: "Obliquity EoT Component Weight",
                    observedReading: "0.00",
                    expectedReading: "1.00",
                    clueHint: "A pure eccentricity analemma on a zero-tilt or unprojected axis forms an ellipse or teardrop, never an 8."
                )
            ],
            candidateFixes: [
                "Restore obliquity projection component (weight 1.00) so the 2-cycles/year tilt wave crosses the 1-cycle eccentricity wave into a figure-8",
                "Set Earth's orbital eccentricity to 0.50 to force a figure-8 intersection",
                "Photograph the Sun at 6:00 PM instead of 12:00 PM",
                "Invert solar declination signs between June and December"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "In geometry, plotting sin(t) vertically against sin(2t) horizontally produces a classic figure-8 Lissajous curve! Zeroing the sin(2*lambda) obliquity component leaves only sin(t) vs cos(t)—a single closed oval/teardrop (like Mars's nearly pure-eccentricity teardrop analemma!)."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["vertical", "up", "down", "height", "season", "tilt"],
                ["sideways", "left", "right", "early", "late", "clock"],
                ["fat", "big", "wide", "small", "narrow", "loop"],
                ["same", "time", "year", "photo", "graph"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["solar analemma", "Lissajous harmonic", "obliquity ephemeris", "mean solar meridian"],
            circularEchoRoots: ["analemma", "figure-8"],
            anchorQuantities: ["52", "same time", "23.4", "wide", "january"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "Taking 52 weekly photos of the Sun at the exact same noon clock time turns the sky into a living graph of Earth's orbit. Up and down, the Sun climbs and drops by plus or minus 23.4 degrees because our tilted axis drives the seasons. Left and right, it drifts slightly early or late across the meridian since orbital speed and tilted motion combine to shift sundial noon. As a result, because Earth whips fastest near January perihelion during southern winter, the bottom winter loop sweeps much wider than the slim upper summer loop, creating an asymmetric figure-8.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 9
    )

    /// 【业务意图】：模块三全部六节课程的顺序集合。
    /// 【边界条件】：严格保持 SEA-01 至 SEA-06 顺序。
    /// 【副作用说明】：无。
    public static let lessons: [FeynmanLesson] = [sea01, sea02, sea03, sea04, sea05, sea06]

    /// 【业务意图】：SEA-01 扩展解析与四张专属记忆卡片种子。
    public static let extSea01: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SEA-01",
        workedProblemPrompt: "Compare Earth's orbital solar flux ratio between January perihelion (0.9833 AU) and July aphelion (1.0167 AU) against the noon altitude swing at 40.7°N.",
        derivationSteps: [
            WorkedDerivationStep(id: "sea01_s1", stepNumber: 1, expression: "F_peri / F_aph = (1.0167 / 0.9833)^2 = 1.0691 (+6.9% in Jan)", narrative: "Distance makes January globally slightly BRIGHTER than July—the exact opposite of Northern winters!"),
            WorkedDerivationStep(id: "sea01_s2", stepNumber: 2, expression: "h_Jun = 90° - 40.7° + 23.44° = 72.74° ; h_Dec = 90° - 40.7° - 23.44° = 25.86°", narrative: "23.44° obliquity drives a 46.88° solar altitude jump between solstices."),
            WorkedDerivationStep(id: "sea01_s3", stepNumber: 3, expression: "Southern Hemisphere flips sign: Jan = Australian Summer, Jul = Australian Winter", narrative: "Simultaneous opposite seasons prove axial tilt, not distance, rules Earth's climate.")
        ],
        quantitativeResultSummary: "Orbit eccentricity changes global solar flux by just ±3.3% (peaking in January), whereas 23.44° tilt swings mid-latitude noon Sun by 46.9°.",
        historicalBreakthroughNote: "The 1987 documentary 'A Private Universe' revealed how widespread the Sun-distance seasons myth remains—making direct perihelion-month comparison one of science teaching's sharpest reality checks.",
        prerequisiteLessonIDs: ["ORB-02"],
        observatoryFieldTip: "In the Celestial Lab, toggle the date slider between January 3 and July 4 while watching both hemispheres and the noon solar elevation gauge.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SEA-01",
                module: .seasonsGeometry,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Give a two-fact knock-out rebuttal to someone claiming Northern summer happens because Earth is closer to the Sun in July.",
                backAnchorExplanation: "First, Earth is actually closest to the Sun in early January (perihelion 0.983 AU vs 1.017 AU in July). Second, January is midsummer in Australia while North America freezes—proving axial tilt, not distance, causes seasons.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.4,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "SEA-01",
                module: .seasonsGeometry,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A planet simulation freezes daylight at 12.0 hours year-round and locks New York noon Sun at 49.3° in both June and December. Which orbital parameter got zeroed?",
                backAnchorExplanation: "Axial obliquity (23.44°) was set to 0.0°, standing the spin axis upright so the Sun stays locked over Earth's equator year-round.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 3.9,
                dayOffset: 1.5
            ),
            RecallCardSeed(
                lessonID: "SEA-01",
                module: .seasonsGeometry,
                promptKind: .quantitativePrediction,
                frontQuestion: "At 40°N latitude on Earth (obliquity 23.44°), what is the exact degree difference between maximum summer noon Sun altitude and minimum winter noon Sun altitude?",
                backAnchorExplanation: "Twice the axial tilt: 2 × 23.44° = 46.88° (from 73.44° in June down to 26.56° in December).",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.1,
                dayOffset: 3.0
            ),
            RecallCardSeed(
                lessonID: "SEA-01",
                module: .seasonsGeometry,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Mars has an eccentricity of 0.0934 (5.6× larger than Earth's) and perihelion during southern summer. How does Mars differ from Earth seasonally?",
                backAnchorExplanation: "On Mars, inverse-square distance swings sunlight by 45% between perihelion and aphelion! Both its 25.19° tilt AND strong eccentricity amplify southern Martian summers into planet-wide dust storms.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.0,
                dayOffset: 5.5
            )
        ]
    )

    /// 【业务意图】：SEA-02 扩展解析与四张专属记忆卡片种子。
    public static let extSea02: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SEA-02",
        workedProblemPrompt: "Compute horizontal TOA solar irradiance and ground footprint expansion at 45°N (June vs. December) and 60°N (December).",
        derivationSteps: [
            WorkedDerivationStep(id: "sea02_s1", stepNumber: 1, expression: "45°N Jun (h = 68.44°): sin(68.44°) = 0.930 => footprint 1.08 m², TOA flux = 1,224 W/m²", narrative: "Near-vertical beams waste under 8% of horizontal concentration."),
            WorkedDerivationStep(id: "sea02_s2", stepNumber: 2, expression: "45°N Dec (h = 21.56°): sin(21.56°) = 0.368 => footprint 2.72 m², TOA flux = 517 W/m²", narrative: "Low beams spread over 2.7× ground area and traverse 2.7× thicker atmosphere."),
            WorkedDerivationStep(id: "sea02_s3", stepNumber: 3, expression: "60°N Dec (h = 6.56°): sin(6.56°) = 0.114 => footprint 8.75 m², TOA flux = 161 W/m²", narrative: "Subarctic winter noon delivers less than one-eighth of perpendicular beam power.")
        ],
        quantitativeResultSummary: "Geometric beam spreading (I = I_0·sin h) slashes winter noon intensity to 37% at 45°N and just 11% at 60°N.",
        historicalBreakthroughNote: "Johann Heinrich Lambert formalized the cosine projection law of illumination in his 1760 'Photometria', explaining everything from solar climate belts to surface shading in 3D rendering.",
        prerequisiteLessonIDs: ["SEA-01"],
        observatoryFieldTip: "Compare the peak irradiance gauge across 20°, 45°, and 65° latitudes on Dec 21 to watch winter beam dilution steepen exponentially toward the poles.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SEA-02",
                module: .seasonsGeometry,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Use the tilted flashlight illustration to explain why low winter noon sunlight feels weak even on a crisp, cloudless afternoon.",
                backAnchorExplanation: "Aiming a flashlight straight down packs all photons onto one floor tile; tilting it low smears the exact same light across several tiles, diluting the watts landing on every square inch.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.5,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SEA-02",
                module: .seasonsGeometry,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A winter solar energy simulator predicts 1,406 W/m² horizontal flux at 60°N on Dec 21 when the Sun stands only 6.6° up. What geometric step was omitted?",
                backAnchorExplanation: "The simulator forgot Lambert's sin(solar_altitude) = cos(zenith) projection factor; multiplying by sin(6.56°) = 0.114 cuts flat-ground irradiance to 161 W/m².",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.4,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "SEA-02",
                module: .seasonsGeometry,
                promptKind: .quantitativePrediction,
                frontQuestion: "When the Sun sits at 30° above the horizon instead of 90° straight overhead, what exact fraction of vertical beam power hits a flat horizontal sidewalk?",
                backAnchorExplanation: "sin(30°) = 0.50 (exactly 50%), because a 30° beam spreads over twice the horizontal area.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 3.8,
                dayOffset: 3.5
            ),
            RecallCardSeed(
                lessonID: "SEA-02",
                module: .seasonsGeometry,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why do snowy mountain slopes facing south stay bare much earlier in spring than flat valley floors beside them?",
                backAnchorExplanation: "A 30° south-facing slope tilts directly toward a 35° winter/spring Sun (combined incidence 65°), receiving ~sin(65°)/sin(35°) ≈ 1.58× higher beam concentration than level valley snow.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.5,
                dayOffset: 6.0
            )
        ]
    )

    /// 【业务意图】：SEA-03 扩展解析与四张专属记忆卡片种子。
    public static let extSea03: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SEA-03",
        workedProblemPrompt: "Calculate solstice daylight hours at 45°N and explain the physical thermal phase lag between June 21 and late July.",
        derivationSteps: [
            WorkedDerivationStep(id: "sea03_s1", stepNumber: 1, expression: "Equinox (delta = 0°): cos(H_0) = -tan(45°)*0 = 0 => H_0 = pi/2 => L = 12.00 h", narrative: "Equatorial solar crossing splits every latitude into equal 12-hour days and nights."),
            WorkedDerivationStep(id: "sea03_s2", stepNumber: 2, expression: "Jun 21 (delta = +23.44°): H_0 = acos(-0.4336) = 2.019 rad => L = 15.43 h (15h 26m)", narrative: "Long tilted arc provides 6.86 more hours of sunlight than winter."),
            WorkedDerivationStep(id: "sea03_s3", stepNumber: 3, expression: "Daily TOA heat: 41.8 MJ/m² (Jun) vs 8.4 MJ/m² (Dec) -> dT/dt > 0 until late Jul", narrative: "Ocean heat capacity delays peak temperature until daily input drops to match cooling loss.")
        ],
        quantitativeResultSummary: "45°N receives 15h 26m daylight in June vs 8h 34m in December—5× total daily solar energy—peaking thermally in late July.",
        historicalBreakthroughNote: "Meteorologists and oceanographers quantify this thermal flywheel via Earth's ~30-day ocean mixed-layer lag—why inland deserts peak in mid-July while ocean-moderated coasts like San Francisco peak in September!",
        prerequisiteLessonIDs: ["SEA-02"],
        observatoryFieldTip: "Plot the annual Insolation Curve at 0°, 45°, and 65° latitude to compare how day length + noon angle multiply together.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SEA-03",
                module: .seasonsGeometry,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Use the bathtub-with-a-drain analogy to explain why the hottest part of summer arrives weeks after June 21.",
                backAnchorExplanation: "June 21 opens the heat faucet widest, yet through July the faucet still pours more energy in every day than Earth radiates away at night—so the 'temperature tub' keeps rising until late July when inflow and outflow match.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.9,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SEA-03",
                module: .seasonsGeometry,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "On March 20 Vernal Equinox, a celestial rig outputs 13.2 hours of daylight at 45°N instead of 12.0 hours. What parameter shifted?",
                backAnchorExplanation: "Solar declination carries a +9.5° bias instead of passing through 0.00° at the celestial equator.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.3,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "SEA-03",
                module: .seasonsGeometry,
                promptKind: .quantitativePrediction,
                frontQuestion: "At the Earth's equator (latitude 0°), how does daylight duration change between June 21 and December 21?",
                backAnchorExplanation: "Since tan(0°) = 0, cos(H_0) = 0 for EVERY declination delta—meaning geometric daylight stays identically 12.0 hours year-round at the equator!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.0,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "SEA-03",
                module: .seasonsGeometry,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why does San Francisco (on the Pacific Ocean) often hit its warmest weather in September while Phoenix (inland desert) peaks in July?",
                backAnchorExplanation: "Water holds over four times more heat per kilogram than dry sand/rock and mixes deeply, giving coastal cities massive thermal inertia and a ~70-day lag compared to ~25-day inland soil lag.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.7,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：SEA-04 扩展解析与四张专属记忆卡片种子。
    public static let extSea04: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SEA-04",
        workedProblemPrompt: "Verify Arctic Circle colatitude and track the June 21 noon and midnight Sun elevations at Tromso (69.65°N).",
        derivationSteps: [
            WorkedDerivationStep(id: "sea04_s1", stepNumber: 1, expression: "Arctic Circle: phi_limit = 90° - 23.439° = 66.561° N", narrative: "Latitude where midnight solar circle becomes tangent to the mathematical horizon."),
            WorkedDerivationStep(id: "sea04_s2", stepNumber: 2, expression: "Tromso noon: h_max = 90° - 69.65° + 23.44° = +43.79° South", narrative: "Sun peaks nearly halfway up the southern sky at local noon."),
            WorkedDerivationStep(id: "sea04_s3", stepNumber: 3, expression: "Tromso midnight: h_min = 69.65° + 23.44° - 90° = +3.09° North", narrative: "Twelve hours later the Sun still clears the northern horizon by over 3 degrees!")
        ],
        quantitativeResultSummary: "Within 23.44° of either pole (above 66.56° latitude), Earth's 24-hour spin remains completely inside the lit hemisphere on solstice.",
        historicalBreakthroughNote: "Greek explorer Pytheas of Massalia sailed north past Britain around 325 BCE and baffled Mediterranean scholars with eyewitness reports of 'Thule', where the summer Sun scarcely set—the first European record of polar geometry.",
        prerequisiteLessonIDs: ["SEA-03"],
        observatoryFieldTip: "Set latitude to 69.65°N and animate the 24-hour clock on June 21 to watch the Sun spiral cleanly above the northern horizon at 00:00.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SEA-04",
                module: .seasonsGeometry,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why does the Arctic Circle sit specifically at 66.56° latitude rather than 60° or 70°?",
                backAnchorExplanation: "Sunlight always covers half the globe (90° from the subsolar point). Because Earth tilts 23.44° toward the Sun in June, the sunlit half reaches 23.44° past the pole down to 90° - 23.44° = 66.56°N.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.1,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SEA-04",
                module: .seasonsGeometry,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "On June 21, a virtual globe puts Tromso (69.65°N) into 6 hours of darkness and moves the Arctic Circle to 76.0°N. What tilt error occurred?",
                backAnchorExplanation: "Axial obliquity was reduced from 23.44° to 14.0°, pushing the polar circle boundary 90° - 14.0° = 76.0°N poleward.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.4,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "SEA-04",
                module: .seasonsGeometry,
                promptKind: .quantitativePrediction,
                frontQuestion: "Uranus lies nearly sideways with an axial tilt of 98° (82° from upright). At what latitude would its 'Arctic Circle' boundary sit?",
                backAnchorExplanation: "At 90° - 82° = 8° latitude! Nearly the entire planet experiences multi-decade polar day and polar night!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.2,
                dayOffset: 4.5
            ),
            RecallCardSeed(
                lessonID: "SEA-04",
                module: .seasonsGeometry,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why do places just OUTSIDE the Arctic Circle (say 66.0°N) still experience Midnight Sun around June 21?",
                backAnchorExplanation: "Two real-sky bonuses lift the Sun's upper limb: atmospheric refraction lifts horizon objects ~0.57° upward, and the Sun's disk radius adds another ~0.27°—pushing visible Midnight Sun ~0.8° south of 66.56°!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.1,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：SEA-05 扩展解析与四张专属记忆卡片种子。
    public static let extSea05: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SEA-05",
        workedProblemPrompt: "Evaluate both harmonic components of the Equation of Time on February 11 and November 3.",
        derivationSteps: [
            WorkedDerivationStep(id: "sea05_s1", stepNumber: 1, expression: "Feb 11 (M ≈ 38°, lambda_sun ≈ 322°): -7.66*sin(38°) = -4.71 min ; +9.87*sin(-76°) = -9.58 min", narrative: "Both eccentricity lag and obliquity projection combine negatively to -14.29 min."),
            WorkedDerivationStep(id: "sea05_s2", stepNumber: 2, expression: "Nov 3 (M ≈ 300°, lambda_sun ≈ 221°): -7.66*sin(300°) = +6.63 min ; +9.87*sin(82°) = +9.77 min", narrative: "Both harmonics align positively to push solar noon +16.40 min ahead of clock noon."),
            WorkedDerivationStep(id: "sea05_s3", stepNumber: 3, expression: "Zero crossings occur ~Apr 15, Jun 14, Sep 1, Dec 25", narrative: "Four dates each year when a calibrated sundial matches mean solar clock noon.")
        ],
        quantitativeResultSummary: "Adding the 1-cycle eccentricity wave (±7.7 min) and 2-cycle obliquity wave (±9.9 min) yields -14.3 min in Feb and +16.4 min in Nov.",
        historicalBreakthroughNote: "Hipparchus and Ptolemy already tabulated the 'equation' (from Latin aequatio, meaning correction) of time in antiquity to reconcile water clocks with sundials, and John Flamsteed published modern tables at Greenwich in 1672.",
        prerequisiteLessonIDs: ["ORB-02", "SEA-01"],
        observatoryFieldTip: "Inspect the dual-harmonic EoT plot in the Celestial Lab to see why earliest sunset happens in early December rather than on December 21!",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SEA-05",
                module: .seasonsGeometry,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why do sundials run 16 minutes fast in November and 14 minutes slow in February even though Earth's daily spin speed stays uniform?",
                backAnchorExplanation: "Two effects shift the Sun's daily eastward progress relative to an average clock: Earth moves faster near January perihelion (changing how far Earth must turn for noon), and the Sun marches along a 23.4°-tilted ecliptic whose eastward projection varies twice a year.",
                targetAudience: .curiousTeen,
                initialDifficulty: 5.3,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SEA-05",
                module: .seasonsGeometry,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An Equation-of-Time curve produces four identical ±9.9 minute peaks and bottoms instead of +16.4 min in Nov and -14.3 min in Feb. What term is missing?",
                backAnchorExplanation: "The annual eccentricity term (-7.66 sin M) dropped out because Earth's orbital eccentricity was zeroed to 0.000.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.2,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "SEA-05",
                module: .seasonsGeometry,
                promptKind: .quantitativePrediction,
                frontQuestion: "Between February 11 (-14.3 min) and November 3 (+16.4 min), what total span of clock time (and equivalent sky degrees) separates the earliest and latest solar noons?",
                backAnchorExplanation: "Total swing = 16.4 - (-14.3) = 30.7 minutes! At 15°/hour (0.25°/min), that spans 7.68 degrees of east-west sky!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.0,
                dayOffset: 4.5
            ),
            RecallCardSeed(
                lessonID: "SEA-05",
                module: .seasonsGeometry,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why does the earliest sunset of winter happen around December 7 (at mid-northern latitudes), two weeks BEFORE the shortest day on December 21?",
                backAnchorExplanation: "In early December the Equation of Time is shifting rapidly eastward (losing ~30 seconds/day from +11 min toward 0), pushing both sunrise and sunset later on your wristwatch faster than day-length shortening pulls sunset earlier!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.9,
                dayOffset: 7.0
            )
        ]
    )

    /// 【业务意图】：SEA-06 扩展解析与四张专属记忆卡片种子。
    public static let extSea06: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SEA-06",
        workedProblemPrompt: "Map Equation of Time and solar declination into the figure-8 analemma coordinate pair and explain its loop width asymmetry.",
        derivationSteps: [
            WorkedDerivationStep(id: "sea06_s1", stepNumber: 1, expression: "Vertical coordinate = delta(t) ∈ [-23.44°, +23.44°] (46.88° tall)", narrative: "Measures seasonal altitude change at fixed local clock time."),
            WorkedDerivationStep(id: "sea06_s2", stepNumber: 2, expression: "Horizontal coordinate = 0.25°/min * EoT(t) ∈ [-3.57°, +4.10°] (7.68° wide)", narrative: "Converts sundial lead/lag minutes directly into angular sky drift."),
            WorkedDerivationStep(id: "sea06_s3", stepNumber: 3, expression: "Crossing point occurs near Apr 15 & Aug 31 (delta ≈ +10°), making southern winter loop larger", narrative: "Perihelion alignment near southern solstice magnifies the winter loop's width and height.")
        ],
        quantitativeResultSummary: "The sky analemma is a 46.9° × 7.7° parametric curve of Declination vs. Equation of Time, with a broader southern loop due to Jan 3 perihelion.",
        historicalBreakthroughNote: "In 1978–1979, amateur astronomer Dennis di Cicco famously captured the world's first single-frame multiple-exposure photograph of a real solar analemma from Massachusetts over 44 exact 8:30 AM exposures.",
        prerequisiteLessonIDs: ["SEA-05"],
        observatoryFieldTip: "Drag the observer latitude toward 0° or change perihelion timing in the Analemma inspector to watch how Mars's tilted teardrop turns into Earth's 8.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SEA-06",
                module: .seasonsGeometry,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "What two astronomical quantities form the vertical and horizontal axes of a year-long noon photograph of the Sun (an analemma)?",
                backAnchorExplanation: "The vertical axis plots Earth's 23.4° seasonal tilt (solar declination), while the horizontal axis plots the Equation of Time—how early or late true solar noon arrives relative to steady wristwatch time.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.6,
                dayOffset: 1.0
            ),
            RecallCardSeed(
                lessonID: "SEA-06",
                module: .seasonsGeometry,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An analemma simulator draws a single oval teardrop without a crossing waist, and July's noon Sun drifts east instead of west. Which harmonic disappeared?",
                backAnchorExplanation: "The twice-yearly 23.44° obliquity projection term (9.87 sin 2*lambda) was zeroed, reducing the figure-8 to a 1-cycle eccentricity oval.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.4,
                dayOffset: 3.0
            ),
            RecallCardSeed(
                lessonID: "SEA-06",
                module: .seasonsGeometry,
                promptKind: .quantitativePrediction,
                frontQuestion: "What is the approximate angular height and angular width in degrees of Earth's solar analemma in the sky?",
                backAnchorExplanation: "Height = 2 × 23.44° ≈ 46.9° vertically; Width = 0.25°/min × 30.7 min ≈ 7.7° horizontally.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.8,
                dayOffset: 5.0
            ),
            RecallCardSeed(
                lessonID: "SEA-06",
                module: .seasonsGeometry,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why does Mars trace a smooth teardrop instead of a figure-8 analemma in its Martian sky?",
                backAnchorExplanation: "Mars's orbital eccentricity (0.0934) is over 5.5× larger than Earth's, so its annual speed-variation swing (±40 min!) completely overwhelms its obliquity wave (±10 min), erasing the secondary crossing loop.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 6.1,
                dayOffset: 7.5
            )
        ]
    )

    /// 【业务意图】：模块三全部六节学习扩展集合。
    public static let studyExtensions: [LessonStudyExtension] = [
        extSea01, extSea02, extSea03, extSea04, extSea05, extSea06
    ]
}
