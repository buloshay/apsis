import Foundation

/// 【职责说明】：提供模块五《周日视运动、北极星导航、行星逆行、投影与大气折射》（SKY-01 ~ SKY-06）全部六节费曼课程、数值推导扩展与主动回忆卡片种子。
/// 【设计模式】：静态嵌入式课程目录模块（Embedded Curriculum Module）。
/// 【设计原则】：遵循单一职责原则(SRP)与实测球面天文学精度规范。
public enum Module5ApparentSkyCurriculum {
    /// 【业务意图】：SKY-01 课程定义——区分 23 小时 56 分恒星自转周期与 24 小时太阳日，解释星座为何每夜提前 4 分钟升起并随季节更替。
    /// 【边界条件】：基于地球每日绕日公转约 0.9856° 与自转角速度 15.041°/h 精准核算 235.91 秒差值。
    /// 【副作用说明】：纯静态只读常量。
    public static let sky01: FeynmanLesson = FeynmanLesson(
        id: "SKY-01",
        module: .apparentSky,
        orderInModule: 1,
        title: "Solar Day (24h) vs. 23h 56m Sidereal Day",
        coreQuestion: "Earth completes a full 360° spin every 23 hours 56 minutes—so why is your wristwatch day 24 hours long, and why does Orion creep 4 minutes earlier every night?",
        feynmanHook: "Imagine spinning around once on a moving carousel while marching forward around a flagpole in the yard. By the time your nose points straight back at the distant mountains (a 360° sidereal turn in 23h 56m), the carousel has carried you 1° sideways around the flagpole—so you must spin an extra 4 minutes to face the flagpole again!",
        keyEquationDisplay: "T_sidereal = 23h 56m 04s (86,164 s) vs T_solar = 24h 00m 00s (86,400 s)",
        intuitionBet: IntuitionBetPrompt(
            question: "Suppose Orion crosses due south tonight at exactly 10:00 PM on your wristwatch. At what wristwatch time will Orion cross due south tomorrow night?",
            scenarioContext: "Earth turns eastward 360° relative to the stars in 23h 56m 04s while orbiting 0.986° eastward around the Sun every day.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "At 10:00 PM again, because Earth takes 24.00 hours for one complete 360° rotation",
                    rationale: "Confuses solar noon alignment with true 360° rotation relative to inertial star coordinates.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "sidereal_equals_solar"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "About 4 minutes EARLIER (~9:56 PM), because Earth faces the same stars in 23h 56m before finishing the extra 4m turn to noon",
                    rationale: "Each 24-hour clock day turns 360.986°, making fixed stars march westward 0.986° (3.93 minutes) per night.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "About 4 minutes LATER (~10:04 PM) because stars revolve slowly around Earth",
                    rationale: "Reverses the sign of Earth's eastward revolution; stars actually shift earlier by 2 hours every month!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "stars_orbit_faster"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "At random times each autumn as Earth's spin brakes slightly",
                    rationale: "The 3m 56s shift stays constant year-round due to orbital motion, not variable spin braking.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "slowing_earth_spin"
                )
            ],
            revealExplanation: "Earth completes 366.26 true 360° rotations relative to distant stars every 365.26 solar days! Because Earth advances ~1° per day around the Sun, a 24-hour solar day requires rotating ~361° (taking 23h 56m + 4m). So every 24-hour tick of your clock, Orion rises 4 minutes earlier—totalling 2 hours per month and sweeping out winter versus summer constellations!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "sidereal_vs_solar_clock",
            initialParameters: [
                "observerLatitudeDeg": 40.71,
                "siderealSolarRatio": 1.0027379,
                "dailyShiftMinutes": 3.932,
                "dayStepDays": 30.0,
                "julianDate": 2461120.0
            ],
            verificationGoalDescription: "Step the Celestial Lab time scrubber forward by 24h solar-day increments across at least two runs and watch Orion shift ~1° west per night.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sky01_frozen_sidereal_offset",
            title: "Frozen Seasonal Star Map Drift",
            brokenSubsystemDescription: "A star-chart app keeps Orion due south at 10:00 PM in July just as in January—showing identical night skies every month of the year.",
            brokenParameterKey: "siderealSolarRatio",
            injectedValue: 1.000000,
            nominalValue: 1.002738,
            clues: [
                FaultProbeClue(
                    id: "sky01_clue_shift",
                    telemetryKey: "24h Star Shift Rate",
                    observedReading: "0.00 min / night",
                    expectedReading: "3.93 min earlier / night",
                    clueHint: "Constellations fail to drift westward by 0.986° per solar day."
                ),
                FaultProbeClue(
                    id: "sky01_clue_rot",
                    telemetryKey: "Sidereal / Solar Spin Ratio",
                    observedReading: "1.000000 (365.25 turns/yr)",
                    expectedReading: "1.002738 (366.25 turns/yr)",
                    clueHint: "App sets Earth's 360° spin period equal to 86,400 s instead of 86,164.09 s."
                ),
                FaultProbeClue(
                    id: "sky01_clue_jul",
                    telemetryKey: "July 10 PM Sky Meridian",
                    observedReading: "Orion (Winter)",
                    expectedReading: "Cygnus & Vega (Summer)",
                    clueHint: "Ignoring orbital revolution freezes Earth's night side facing the wrong half of the galaxy."
                )
            ],
            candidateFixes: [
                "Use Earth's true 86,164.09 s sidereal rotation (ratio 1.0027379 solar/sidereal) so stars gain 3m 56s per solar day",
                "Rotate the Hipparcos star catalog 180 degrees manually in June",
                "Invert observer latitude from +40.7° to -40.7°",
                "Multiply star right ascensions by orbital eccentricity 0.0167"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Local Sidereal Time advances 366.256 times per 365.256 solar days (factor 1.0027379). Treating a solar day as 360° instead of ~360.986° leaves Orion permanently stuck at 10 PM instead of slipping behind the Sun into daylight by summer."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["360", "stars", "spin", "23", "56"],
                ["orbit", "move", "around", "sun", "1 degree"],
                ["extra", "catch", "4 minutes", "longer", "24"],
                ["earlier", "shift", "night", "seasons", "month"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Greenwich Mean Sidereal Time", "hour angle differential", "precession of equinoxes", "solar ephemeris transit"],
            circularEchoRoots: ["sidereal day", "solar day"],
            anchorQuantities: ["23 hours 56", "4 minutes", "360", "2 hours", "month"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "Earth finishes a full 360-degree turn relative to the distant stars in just 23 hours 56 minutes—not 24 hours. Why does your clock day need 4 extra minutes? Because while Earth spins once, it also travels roughly 1 degree forward along its orbit around the Sun. That means after one true star turn, Earth has to spin 1 extra degree—about 4 minutes longer—to line your town back up with noon. Therefore, every single 24-hour clock day lets the stars peek back into view 4 minutes earlier, totaling 2 hours every month!",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：SKY-02 课程定义——用平行光直角三角形几何证明北极星高度角等于观测者地理纬度。
    /// 【边界条件】：采信 Hipparcos HIP_11767 精确赤纬 +89.2641°（与真北天极偏差 0.736°），区分纬度与经度测量。
    /// 【副作用说明】：纯静态只读常量。
    public static let sky02: FeynmanLesson = FeynmanLesson(
        id: "SKY-02",
        module: .apparentSky,
        orderInModule: 2,
        title: "Why Polaris Altitude Equals Your Latitude",
        coreQuestion: "How can a sailor standing on a pitching ship deck sight a single dim star—Polaris—with a handheld sextant and immediately read off their latitude north of the equator?",
        feynmanHook: "Think of a star painted on a huge ceiling directly above the axle of a spinning merry-go-round. Stand on the equator edge (0°), and the ceiling pole star hugs the horizon; walk all the way up to the North Pole (90°), and it climbs straight overhead—making the angle up from the flat ground equal your latitude angle cleanly.",
        keyEquationDisplay: "Altitude(North Celestial Pole) = Latitude phi  (Polaris = phi ± 0.74 deg)",
        intuitionBet: IntuitionBetPrompt(
            question: "An explorer sails south toward the equator and watches Polaris sink steadily lower toward the northern horizon each week. Why does Polaris sit at ~40.7° above north in New York and disappear below the horizon past 0°?",
            scenarioContext: "Polaris lies 433 light-years away within 0.74° of Earth's rotational north pole axis.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Polaris is the brightest star in the entire sky and always hangs overhead for northern travelers",
                    rationale: "Polaris is actually only ~48th brightest (mag +1.98), and it hangs at 90° overhead ONLY at the North Pole!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "polaris_brightest_zenith"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Parallel starlight along Earth's spin axis tilts relative to your local tangent horizon by exact complement angles, making pole height equal latitude",
                    rationale: "By alternate interior angles on parallel rays 433 ly away, your horizon plane tilts (90° - phi) from Earth's axis, putting Polaris phi degrees up.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Measuring Polaris altitude tells navigators BOTH north-south latitude and east-west longitude",
                    rationale: "Polaris circles the pole axis identically at all longitudes, giving latitude only (longitude requires an accurate clock!).",
                    isCorrectHypothesis: false,
                    misconceptionTag: "polaris_gives_longitude"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Polaris drops completely below the horizon once you travel south of 45°N",
                    rationale: "Polaris stays visible above the northern horizon all the way down to 0° equator (and even ~0.7° south).",
                    isCorrectHypothesis: false,
                    misconceptionTag: "polaris_45deg_horizon"
                )
            ],
            revealExplanation: "Because Polaris sits 433 light-years away nearly collinear with Earth's rotation axis (+89.26° declination), every ray reaching Earth is parallel. At latitude phi, your flat ground tangent is tilted phi degrees away from Earth's spin axis—so measuring Polaris's angle above the northern horizon directly reveals your latitude within 0.74°!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "polaris_latitude_sextant",
            initialParameters: [
                "observerLatitudeDeg": 51.51,
                "observerLongitudeDeg": 0.0,
                "skyAimAzimuthDeg": 0.0,
                "skyAimAltitudeDeg": 51.51,
                "axialPrecessionOffsetDeg": 0.0
            ],
            verificationGoalDescription: "Vary observer latitude across at least two locations (e.g., 15°N, 51.5°N, 75°N) and confirm Polaris altitude tracks latitude within 0.8°.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sky02_misaligned_pole_star",
            title: "Precession-Shifted Pole Star Drift",
            brokenSubsystemDescription: "A celestial navigation trainer shows Polaris swinging wildly between 17° and 64° altitude overnight in New York (40.7°N)—useless as a fixed latitude gauge.",
            brokenParameterKey: "axialPrecessionOffsetDeg",
            injectedValue: 23.5,
            nominalValue: 0.0,
            clues: [
                FaultProbeClue(
                    id: "sky02_clue_alt",
                    telemetryKey: "Polaris Overnight Altitude Swing (40.7°N)",
                    observedReading: "17.2° to 64.2°",
                    expectedReading: "40.0° to 41.5°",
                    clueHint: "Polaris is tracing a huge 47°-wide circle around the North Celestial Pole every 24 hours!"
                ),
                FaultProbeClue(
                    id: "sky02_clue_dec",
                    telemetryKey: "Effective Pole Offset",
                    observedReading: "23.5° from Celestial Pole",
                    expectedReading: "0.74° from Celestial Pole",
                    clueHint: "A 23.5° axial precession angle corresponds to ~12,000 CE (near Vega), NOT epoch J2000."
                ),
                FaultProbeClue(
                    id: "sky02_clue_zenith",
                    telemetryKey: "Pivot Center of Star Trails",
                    observedReading: "Still fixed at 40.7°N due North",
                    expectedReading: "40.7°N due North",
                    clueHint: "The true North Celestial Pole sits steadily at your latitude—only the star catalog was precessed 10,000 years away!"
                )
            ],
            candidateFixes: [
                "Reset axial precession offset to 0.0° (epoch J2000) so Earth's spin pole points within 0.74° of Polaris",
                "Move the observer 23.5 degrees east in longitude",
                "Rotate the stereographic camera toward due south",
                "Set observer elevation to 4,000 meters above sea level"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Earth's axis wobbles slowly like a top around the ecliptic pole every 25,772 years (precession). Injecting a 23.5° precession offset moves the North Celestial Pole away from Polaris (as will happen by year 14,000 CE when bright Vega becomes our Pole Star!). Resetting to J2000 restores Polaris's 0.74° lock."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["north pole", "axis", "spin", "aligned", "above"],
                ["latitude", "angle", "horizon", "equal", "match"],
                ["parallel", "far", "distance", "light-years"],
                ["equator", "zero", "overhead", "90"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["celestial meridian altitude", "axial lunisolar precession", "declination complement", "sextant dip index"],
            circularEchoRoots: ["polaris altitude", "latitude"],
            anchorQuantities: ["equator", "90", "0.74", "horizon", "axis"],
            minimumWordCount: 44,
            maximumWordCount: 170,
            modelMasterAnswer: "Polaris sits hundreds of light-years away almost straight along the extension of Earth's North Pole spin axis. Because the star is so enormously far away, every ray of light arriving from Polaris hits Earth in perfectly parallel lines. Imagine standing at the equator—the pole axis runs parallel to the ground right beneath your feet, so Polaris hugs the horizon at 0 degrees. Walk north to 40 degrees latitude, and your flat ground tilts 40 degrees away from that axis, lifting Polaris to 40 degrees (within 0.74 degrees) above north, rising all the way to 90 degrees straight overhead at the North Pole.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 7
    )

    /// 【业务意图】：SKY-03 课程定义——用快慢车道超车视差模型揭示外行星（火星）每 780 天“逆行画圈”的几何真相。
    /// 【边界条件】：基于地球 29.78 km/s 与火星 24.08 km/s 日心速度及 779.9 天会合周期解析验证。
    /// 【副作用说明】：纯静态只读常量。
    public static let sky03: FeynmanLesson = FeynmanLesson(
        id: "SKY-03",
        module: .apparentSky,
        orderInModule: 3,
        title: "Why Mars Appears to Loop Backward (Retrograde)",
        coreQuestion: "Mars normally marches steadily eastward through the zodiac stars night after night—so why does it pause, slide backward toward the west for 72 days, and loop forward again?",
        feynmanHook: "Drive in the fast inside lane of a curving highway overtaking a slower truck in the outside lane. As you pull up beside and pass that truck, looking across at it against distant mountain peaks makes the truck appear to slide backward—even though BOTH vehicles keep rolling smoothly forward!",
        keyEquationDisplay: "v_Earth = 29.78 km/s > v_Mars = 24.08 km/s  =>  T_synodic = 779.9 days",
        intuitionBet: IntuitionBetPrompt(
            question: "Around Mars opposition (when Earth passes directly between the Sun and Mars), astronomers chart Mars moving westward relative to fixed stars for ~10 weeks. What physically happens in space?",
            scenarioContext: "Earth orbits the Sun at 1.00 AU in 365 days; Mars orbits at 1.52 AU in 687 days.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Mars physically slows to a halt in its orbit, backs up along its path, and resumes forward",
                    rationale: "Conserving angular momentum forbids a planet from reversing orbital direction.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "physical_orbit_reversal"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Faster inner Earth overtakes slower outer Mars, sweeping our line of sight backward against distant stars",
                    rationale: "Just like passing a slower car on an inner track, Earth's higher 29.8 km/s speed causes apparent backward projection near opposition.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Mars actually traces tiny physical loops called epicycles around an empty point in space",
                    rationale: "Ptolemy invented epicycles solely to patch a stationary-Earth model; Copernicus replaced them with simple overtaking!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "ptolemaic_epicycle_real"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Earth's 24-hour spin swings Mars westward across the night sky",
                    rationale: "Earth's spin carries ALL stars and planets westward together overnight; retrograde refers specifically to Mars's multi-week motion RELATIVE to fixed stars.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "diurnal_retrograde_confusion"
                )
            ],
            revealExplanation: "Every 780 days (~26 months), Earth at 29.78 km/s catches up with Mars cruising along outside us at 24.08 km/s. While Earth overtakes Mars across opposition, the arrow pointing from Earth to Mars pivots backward toward the west against background constellations, before turning eastward again once Earth pulls ahead!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "mars_opposition_retrograde",
            initialParameters: [
                "julianDate": 2460689.0,
                "observerLatitudeDeg": 40.71,
                "marsSemiMajorAxisAU": 1.523679,
                "earthSpeedKmPerSec": 29.78,
                "marsSpeedKmPerSec": 24.08
            ],
            verificationGoalDescription: "Advance the Celestial Ephemeris across Mars opposition (two runs spanning pre-opposition and opposition) until retrograde motion activates (isRetrograde == true).",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sky03_slower_earth_kepler_violation",
            title: "Inside-Out Mars Orbit Velocity Inversion",
            brokenSubsystemDescription: "A heliocentric planetarium placed Mars inside Earth's orbit at 0.85 AU, destroying opposition retrograde loops and causing Mars to behave like an evening star that never rises at midnight.",
            brokenParameterKey: "marsSemiMajorAxisAU",
            injectedValue: 0.850,
            nominalValue: 1.524,
            clues: [
                FaultProbeClue(
                    id: "sky03_clue_elong",
                    telemetryKey: "Maximum Solar Elongation of Mars",
                    observedReading: "58.2° (Inner Crescent Only)",
                    expectedReading: "180.0° (Opposition Midnight Peak)",
                    clueHint: "Planets inside Earth's orbit can never reach 180° opposite the Sun!"
                ),
                FaultProbeClue(
                    id: "sky03_clue_vel",
                    telemetryKey: "Mars Orbital Speed",
                    observedReading: "32.3 km/s (Faster than Earth)",
                    expectedReading: "24.1 km/s (Slower than Earth)",
                    clueHint: "At 0.85 AU Mars laps Earth every 1,680 days instead of Earth lapping Mars every 780 days."
                ),
                FaultProbeClue(
                    id: "sky03_clue_sma",
                    telemetryKey: "Mars Semi-Major Axis",
                    observedReading: "0.850 AU",
                    expectedReading: "1.524 AU",
                    clueHint: "Superior outer-planet retrograde requires semi-major axis > 1.000 AU."
                )
            ],
            candidateFixes: [
                "Restore Mars semi-major axis to 1.524 AU outside Earth's 1.000 AU track so Earth overtakes Mars every 780 days",
                "Reverse Earth's orbital direction to clockwise around the Sun",
                "Raise Mars's orbital inclination to 45 degrees",
                "Slow Earth's spin rate to 48 hours per day"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Outer planets (superior planets) orbit slower than Earth and reach 180° opposition when Earth passes between them and the Sun, showing retrograde loops against midnight skies. Placing Mars at 0.85 AU turns it into an inferior planet (like Venus!) capped inside 58° of the Sun."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["faster", "inner", "earth", "30", "track"],
                ["overtake", "pass", "passing", "catch"],
                ["line of sight", "arrow", "background", "stars", "angle"],
                ["backward", "west", "loop", "illusion", "forward"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Ptolemaic epicycle", "synodic opposition", "right ascension reversal", "inferior conjunction"],
            circularEchoRoots: ["retrograde", "looping backward"],
            anchorQuantities: ["780", "29.8", "24.1", "inside lane", "stars"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "Mars never actually stops or reverses in space; instead, it looks like it loops backward because Earth is overtaking it on an inside lane. Earth travels around the Sun at roughly 29.8 km/s, while farther-out Mars moves at only 24.1 km/s. Every 780 days, fast Earth pulls up beside slower Mars and passes between Mars and the Sun. Therefore, as we pass, our line of sight pointing out to Mars swings temporarily westward against the distant background stars—just like passing a slow truck on a highway makes it look like it slides backward against faraway mountains.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：SKY-04 课程定义——阐释黄道平面（太阳系原行星盘）与天球赤道 23.44° 交角及黄道十二宫行星走廊成因。
    /// 【边界条件】：验证黄纬与赤纬三角变换 sin(delta) = sin(obliquity)*sin(lambda)，行进跨度不超 ±23.44°。
    /// 【副作用说明】：纯静态只读常量。
    public static let sky04: FeynmanLesson = FeynmanLesson(
        id: "SKY-04",
        module: .apparentSky,
        orderInModule: 4,
        title: "The Ecliptic Plane vs. Celestial Equator",
        coreQuestion: "Why do the Sun, Moon, Venus, Mars, Jupiter, and Saturn always travel along one single tilted highway across the zodiac constellations instead of scattering near Polaris?",
        feynmanHook: "The entire Solar System collapsed out of one giant spinning pancake of gas and dust, leaving every major planet circling in nearly the exact same flat table. Earth happens to spin crooked by 23.4° inside that pancake—so when you project our tilted equator onto the star dome, the flat planet highway traces a wavy 23.4° sine ribbon across it!",
        keyEquationDisplay: "sin(declination) = sin(23.44 deg) * sin(ecliptic_longitude)",
        intuitionBet: IntuitionBetPrompt(
            question: "When you view the full celestial sphere flattened by latitude/longitude (RA/Dec), the Sun's yearly path (the ecliptic) forms a smooth 23.44°-tall sine wave crossing the celestial equator twice. Why?",
            scenarioContext: "Earth orbits the Sun in a flat plane, while Earth's equatorial plane is tilted 23.44° to that orbital plane.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "The ecliptic IS Earth's equator; the Sun only curves up and down because of gravity",
                    rationale: "The ecliptic is Earth's ORBITAL plane around the Sun; Earth's equator is a separate plane tilted 23.44° to it!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "ecliptic_equals_equator"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Two flat great circles tilted by 23.44° intersect at two equinoxes and spread ±23.44° apart between them, unrolling into a sine wave",
                    rationale: "Tilting one circle relative to the equatorial coordinate frame yields sin(delta) = sin(23.44°)·sin(lambda) with crossings at 0h and 12h RA.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Zodiac constellations exert magnetic forces keeping planets corralled in a narrow ring",
                    rationale: "Zodiac stars are unrelated background suns light-years away; planetary alignment comes purely from shared angular momentum of the protoplanetary disk.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "zodiac_magnetic_ring"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Planets wander randomly over the entire sky from Polaris to the Southern Cross",
                    rationale: "Major planets stay within a few degrees of the ecliptic; none ever pass overhead at Polaris!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "isotropic_planet_paths"
                )
            ],
            revealExplanation: "All eight planets orbit within a few degrees of Earth's flat orbital plane (the ecliptic) because conservation of angular momentum flattened the Sun's birth cloud into a disk. Since Earth's own equator tilts 23.44° relative to that disk, plotting the ecliptic in Earth-equator coordinates forms a crisp ±23.44° sine wave crossing zero at the March (0h) and September (12h) equinoxes."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "ecliptic_equator_intersection",
            initialParameters: [
                "axialObliquityDeg": 23.439,
                "planetOrbitalInclinationLimitDeg": 3.4,
                "projectionKindIndex": 2.0,
                "vernalEquinoxRAHours": 0.0,
                "autumnalEquinoxRAHours": 12.0
            ],
            verificationGoalDescription: "Toggle the Equirectangular sky projection across two runs with the Ecliptic & Equatorial Grids enabled to trace the ±23.44° intersection sine wave.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sky04_inverted_ecliptic_tilt",
            title: "Wildly Scattered High-Inclination Planets",
            brokenSubsystemDescription: "A planetary sky chart renders Venus and Jupiter skimming close to Polaris at +71° declination—far outside the zodiac ecliptic corridor.",
            brokenParameterKey: "planetOrbitalInclinationLimitDeg",
            injectedValue: 48.0,
            nominalValue: 3.4,
            clues: [
                FaultProbeClue(
                    id: "sky04_clue_dec",
                    telemetryKey: "Venus / Mars Peak Declination",
                    observedReading: "+71.4° (Near Ursa Minor)",
                    expectedReading: "±26.8° (Within Zodiac Belt)",
                    clueHint: "True Venus (inclination 3.39°) can never wander past 23.44° + 3.4° declination!"
                ),
                FaultProbeClue(
                    id: "sky04_clue_inc",
                    telemetryKey: "Planetary Inclination Scatter",
                    observedReading: "Up to 48.0° to Ecliptic",
                    expectedReading: "< 3.4° (Major Planets)",
                    clueHint: "Solar System planets share the flat protoplanetary pancake plane."
                ),
                FaultProbeClue(
                    id: "sky04_clue_line",
                    telemetryKey: "Moon-Planet Conjunction Band",
                    observedReading: "Broken (Random All-Sky)",
                    expectedReading: "Aligned along ±8° Ecliptic Band",
                    clueHint: "In the real sky, Moon and bright planets routinely line up because they share one flat road."
                )
            ],
            candidateFixes: [
                "Clamp planetary orbital inclinations to real J2000 values (< 3.4° for Venus/Mars/Jupiter) around the flat ecliptic disk",
                "Increase Earth's axial tilt to 65 degrees so Polaris joins the ecliptic",
                "Project the sky onto a stereographic hemisphere centered on Vega",
                "Delete zodiac constellation lines from the sky dome"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Because the Solar System formed from one rotating gas pancake, all major planets orbit within 3.4° of Earth's ecliptic plane (Mercury is highest at 7.0°). Combining 23.44° axial tilt with 3.4° planetary tilt confines bright planets permanently inside ±27° declination—never near Polaris!"
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["flat", "disk", "pancake", "plane", "same"],
                ["sun", "ecliptic", "planets", "highway", "zodiac"],
                ["equator", "tilt", "23.4", "tilted", "cross"],
                ["twice", "equinox", "wave", "above", "below"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["protoplanetary accretion disk", "ecliptic obliquity sine", "celestial colure", "zodiacal band"],
            circularEchoRoots: ["ecliptic", "celestial equator"],
            anchorQuantities: ["23.4", "pancake", "twice", "0h", "12h"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "Our Solar System grew from one spinning flat pancake of dust and gas, so the Sun, Moon, and every bright planet travel along nearly the exact same flat plane in space—which we call the ecliptic. However, Earth spins tilted at 23.4 degrees inside that flat pancake. Because our sky equator leans 23.4 degrees relative to the planet highway, the two great circles cross twice at the equinoxes and swing 23.4 degrees above and below each other like a smooth wave across the zodiac stars.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 8
    )

    /// 【业务意图】：SKY-05 课程定义——对比极射赤平投影（保角但边缘放大）与正射半球投影（太空直视但地平压扁）的几何失真取舍。
    /// 【边界条件】：基于 R_stereo = 2*tan(theta/2) 保角定律与 R_ortho = sin(theta) 径向压缩规律分析。
    /// 【副作用说明】：纯静态只读常量。
    public static let sky05: FeynmanLesson = FeynmanLesson(
        id: "SKY-05",
        module: .apparentSky,
        orderInModule: 5,
        title: "Stereographic Sky Maps vs. True Angles",
        coreQuestion: "Why do stargazing apps use stereographic projection so Orion keeps its exact corner angles everywhere—while looking at the sky dome from space (orthographic) squashes horizon constellations flat?",
        feynmanHook: "Imagine shining a tiny point-bulb from the South Pole of a transparent glass celestial globe onto a flat sheet of glass touching the North Pole. Remarkably, every circle on the globe projects as an exact circle and every tiny corner angle stays 100% faithful—even though sizes near the rim swell bigger!",
        keyEquationDisplay: "R_stereo = 2 * tan(theta / 2) [Conformal]  vs  R_ortho = sin(theta) [Foreshortened]",
        intuitionBet: IntuitionBetPrompt(
            question: "You aim your sky dome straight overhead and spot Cassiopeia's crisp 'W' near the edge of the field. How do Stereographic vs. Orthographic projections distort that 'W'?",
            scenarioContext: "A sphere has positive Gaussian curvature and can never be flattened onto a 2D iPhone screen without trading off shape, size, or distances.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Stereographic preserves Cassiopeia's exact local angles and shapes (expanding size near rim), whereas Orthographic squashes its radial thickness flat",
                    rationale: "Stereographic stretches radial and tangential scales equally by sec²(theta/2), keeping shapes conformal while Orthographic compresses radial scale by cos(theta).",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Stereographic preserves equal areas across the whole sky at the cost of twisting constellation angles",
                    rationale: "Stereographic is CONFORMAL (angle-preserving), NOT equal-area—areas swell up to 4× larger at 90° from center!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "stereo_equal_area_myth"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Orthographic preserves exact constellation shapes all the way to the horizon rim",
                    rationale: "At 80° from center, Orthographic foreshortens radial star spacing to cos(80°) = 17%, crushing shapes into thin pancakes.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "ortho_conformal_myth"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "It is mathematically impossible for ANY flat sky map to preserve local star angles everywhere",
                    rationale: "Gauss's theorem forbids preserving DISTANCES/AREAS and angles simultaneously—yet conformal stereographic preserves ALL local angles cleanly!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "conformal_impossible"
                )
            ],
            revealExplanation: "You cannot flatten an orange peel without tearing or stretching it—you must pick what to keep pure. Stargazers navigate by recognizing constellation shapes and star-hop angles! Stereographic projection stretches both directions equally by 1/(1+cos theta), preserving every circle and angle flawlessly while only swelling scale toward the rim."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "stereographic_vs_orthographic_dome",
            initialParameters: [
                "skyAimAltitudeDeg": 45.0,
                "skyAimAzimuthDeg": 180.0,
                "axialObliquityDeg": 23.439,
                "stereographicMinDenom": 0.0001,
                "edgeAngleDeg": 85.0
            ],
            verificationGoalDescription: "Switch SkyProjectionStrategy between Stereographic and Orthographic across two runs while moving Orion toward the horizon rim to contrast conformality vs. foreshortening.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sky05_singular_tan_blowup",
            title: "Antipodal Projection Division Singularity",
            brokenSubsystemDescription: "Panning a full-sky stereographic projection near the opposite antipodal pole (180° away from center) crashes the star canvas with NaN coordinates.",
            brokenParameterKey: "stereographicMinDenom",
            injectedValue: 0.0,
            nominalValue: 0.0001,
            clues: [
                FaultProbeClue(
                    id: "sky05_clue_denom",
                    telemetryKey: "Stereographic Divisor (1 + cos theta)",
                    observedReading: "0.000000 at Nadir (theta = 180°)",
                    expectedReading: "Clamped or culled behind horizon",
                    clueHint: "Rays leaving the South Pole tangent to itself shoot horizontally to infinity!"
                ),
                FaultProbeClue(
                    id: "sky05_clue_tan",
                    telemetryKey: "tan(theta / 2) at 180°",
                    observedReading: "+Infinity / NaN canvas vector",
                    expectedReading: "Safely culled outside visible disk",
                    clueHint: "The single antipodal point directly behind your viewing center maps to infinity in stereographic geometry."
                ),
                FaultProbeClue(
                    id: "sky05_clue_clip",
                    telemetryKey: "Back-Hemisphere Visibility Guard",
                    observedReading: "Disabled",
                    expectedReading: "Clip or clamp denom >= 1e-4",
                    clueHint: "Projecting points below the horizon without a hemisphere cutoff feeds unbounded coordinates to CoreGraphics."
                )
            ],
            candidateFixes: [
                "Enforce back-hemisphere visibility clipping and clamp stereographic denominator (1 + z) >= 1e-4 away from the 180° singularity",
                "Switch permanently to flat Equirectangular projection for all angles",
                "Multiply star magnitudes by cos(theta) to hide bright stars",
                "Replace tan(theta/2) with sin(theta) while calling it stereographic"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Stereographic projection sends the point 180° directly opposite the projection center (the light bulb's own pole!) to infinity because 1 + cos(180°) = 0. Clipping behind the desired hemisphere or clamping denominator >= 1e-4 keeps every star coordinate finite and fast."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["angles", "shape", "shapes", "preserve", "true"],
                ["stretch", "bigger", "size", "edge", "rim"],
                ["squash", "flatten", "flat", "horizon", "space"],
                ["sphere", "flat", "impossible", "trade"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["conformal diffeomorphism", "Gaussian curvature", "antipodal singularity", "orthographic foreshortening"],
            circularEchoRoots: ["stereographic", "orthographic"],
            anchorQuantities: ["angles", "circles", "rim", "squash", "flat"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "You can never flatten a curved sky dome onto a flat screen without stretching something, because a sphere curves in two directions at once. Different sky maps choose different trade-offs. Viewing the globe straight from outer space—orthographic—keeps center sizes natural, yet near the horizon edge it squashes constellations sideways into flat stripes. Stereographic projection instead shines lines from the opposite pole onto a flat sheet: it swells sizes bigger near the rim, so sizes distort, yet every tiny corner angle and circle stays 100% faithful so Orion always keeps its true recognizable shape.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .missionControlPeer,
        estimatedMinutes: 9
    )

    /// 【业务意图】：SKY-06 课程定义——剖析大气层渐变折射率弯曲星光的“日落虚像错觉”（太阳已完全沉入真地平线下方）。
    /// 【边界条件】：采信 Bennett 地平折射约 34 角分 (0.567°)，大于太阳视直径 0.533°，同时阐明底边升得比顶边多造成扁平太阳。
    /// 【副作用说明】：纯静态只读常量。
    public static let sky06: FeynmanLesson = FeynmanLesson(
        id: "SKY-06",
        module: .apparentSky,
        orderInModule: 6,
        title: "Atmospheric Refraction & the Sunset Timing Illusion",
        coreQuestion: "When you watch the bottom edge of a glowing squashed red Sun kiss the ocean horizon at sunset, why has the real Sun ALREADY sunk completely below the geometric horizon?",
        feynmanHook: "Earth's atmosphere acts like a giant curved lens thickest right against the sea. As horizontal sunlight slices sideways through denser air near the ground, the lower side slows slightly more and bends the ray downward into your eyes—letting you peek around Earth's curve and lifting the Sun up by more than its entire half-degree width!",
        keyEquationDisplay: "R_refract(h=0°) ≈ 34 arcmin (0.567°)  >  Solar Diameter = 32 arcmin (0.533°)",
        intuitionBet: IntuitionBetPrompt(
            question: "At the exact moment the bottom edge of the setting Sun touches a flat sea horizon, where is the ACTUAL physical Sun relative to your true geometric tangent plane?",
            scenarioContext: "Standard sea-level air bends horizon rays downward by ~34 arcminutes (0.567°), whereas the Sun's disk spans ~32 arcminutes (0.533°).",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Halfway above and halfway below the geometric horizon—refraction is tiny (< 1 arcmin)",
                    rationale: "At 45° up refraction is ~1 arcmin, yet right at 0° horizon rays plow through 38× more air, jumping refraction to 34 arcminutes!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "negligible_horizon_refraction"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "The ENTIRE physical Sun has already dropped completely below the geometric horizon—you are watching an optical mirage bent around Earth's curve",
                    rationale: "Because 34' horizon lift exceeds the Sun's 32' diameter, true bottom and top edges both sit geometrically below 0° while appearing above it!",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Light slows down inside Earth's air so we are seeing 5-minute-old delayed sunlight",
                    rationale: "Air slows light by 0.03% (nanoseconds across 100 km of air)—sunset timing shifts purely due to ray BENDING, not light delay!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "speed_of_light_delay_sunset"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Atmospheric refraction stretches the Sun taller vertically like a towering pillar",
                    rationale: "Refraction lifts the lower rim ~5' more than the upper rim, SQUASHING the solar disk vertically into a flattened oval!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "vertical_stretch_sunset"
                )
            ],
            revealExplanation: "Air gets denser downward, bending incoming horizon light beams along a smooth downward arc toward Earth's surface. Because your brain assumes light travels in straight lines, you project that bent beam straight outward—making the Sun appear 34 arcminutes (~0.57°) higher than it really is! And because rays grazing the bottom edge pass through denser air and lift ~5' more than the top edge, the setting Sun looks visibly squashed like a pumpkin!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .celestialLab,
            presetIdentifier: "atmospheric_refraction_horizon",
            initialParameters: [
                "observerLatitudeDeg": 40.71,
                "observerElevationMeters": 0.0,
                "solarTrueAltitudeDeg": -0.53,
                "refractionSign": 1.0,
                "horizonRefractionArcmin": 34.0
            ],
            verificationGoalDescription: "Compare geometric altitude vs. Bennett apparent refracted altitude between 0° and 15° horizon across two runs to observe the 34' lift and disk flattening.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_sky06_inverted_refraction_sign",
            title: "Inverted Sub-Horizon Mirage Sign",
            brokenSubsystemDescription: "A twilight ephemeris subtracts atmospheric refraction instead of adding it, predicting stars vanish 2.3 minutes BEFORE they reach the true horizon.",
            brokenParameterKey: "refractionSign",
            injectedValue: -1.0,
            nominalValue: 1.0,
            clues: [
                FaultProbeClue(
                    id: "sky06_clue_app",
                    telemetryKey: "Apparent Altitude at 0.00° Geometric",
                    observedReading: "-0.57° (Already Set)",
                    expectedReading: "+0.57° (Still Visible Above Sea)",
                    clueHint: "Standard sea-level air density increases downward, bending rays convex-upward so objects appear HIGHER."
                ),
                FaultProbeClue(
                    id: "sky06_clue_day",
                    telemetryKey: "Equinox Observed Daylight Length",
                    observedReading: "11h 54m (Shortened)",
                    expectedReading: "12h 08m (Lengthened)",
                    clueHint: "Refraction plus solar semi-diameter ALWAYS lengthens apparent daylight globally by ~6–8 minutes at equinoxes!"
                ),
                FaultProbeClue(
                    id: "sky06_clue_sign",
                    telemetryKey: "Bennett Refraction Sign",
                    observedReading: "-1.0 (Downward Shift)",
                    expectedReading: "+1.0 (Upward Apparent Lift)",
                    clueHint: "Light curves down toward denser ground air, lifting apparent sky positions up toward the zenith."
                )
            ],
            candidateFixes: [
                "Flip refraction sign to +1.0 so downward ray bending adds +34 arcmin apparent lift near 0° horizon",
                "Delete atmospheric refraction completely above 500 meters elevation",
                "Add 34 degrees instead of 34 arcminutes to horizon altitude",
                "Invert solar semi-diameter from positive to negative"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Because air refractive index increases smoothly from vacuum (n = 1.00000) to sea level (n = 1.00029), Fermat's principle bends horizontal light curves slightly downward around Earth's curve—raising apparent elevation by +34' and adding ~4–8 minutes of bonus daylight every day!"
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["air", "atmosphere", "denser", "thicker", "bend", "bends"],
                ["down", "downward", "curve", "eye", "peek"],
                ["below", "already", "set", "0.5", "width", "diameter"],
                ["squash", "flatten", "flattened", "bottom", "more"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Bennett empirical formula", "airmass Snell gradient", "refractive index stratification", "solar semi-diameter"],
            circularEchoRoots: ["atmospheric refraction", "refraction"],
            anchorQuantities: ["34", "0.5", "already set", "flattened", "denser"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "Air gets thicker and denser closer to the ocean, so sunlight skimming horizontally through the atmosphere bends gently downward toward the ground—curving slightly around Earth's round belly into your eyes. Because your brain always traces light backward in straight lines, that bent beam makes the setting Sun appear lifted up by roughly 34 arcminutes, which is actually wider than the Sun's entire 0.5-degree width! Therefore, when the bottom rim touches the sea, the real Sun has already dropped completely below the true horizon, and the extra bending on its bottom rim squashes it flat.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 8
    )

    /// 【业务意图】：模块五全部六节课程的顺序集合。
    /// 【边界条件】：严格保持 SKY-01 至 SKY-06 顺序。
    /// 【副作用说明】：无。
    public static let lessons: [FeynmanLesson] = [sky01, sky02, sky03, sky04, sky05, sky06]

    /// 【业务意图】：SKY-01 扩展解析与四张专属记忆卡片种子。
    public static let extSky01: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SKY-01",
        workedProblemPrompt: "Derive the exact 3m 55.91s difference between sidereal and mean solar days from Earth's 365.256-day orbital revolution.",
        derivationSteps: [
            WorkedDerivationStep(id: "sky01_s1", stepNumber: 1, expression: "Daily solar orbit sweep = 360° / 365.2564 days = 0.98561° / day", narrative: "Each solar day Earth advances roughly one degree along its track around the Sun."),
            WorkedDerivationStep(id: "sky01_s2", stepNumber: 2, expression: "Earth must spin 360.98561° in 86,400 s => T_sid = 86,400 * (360 / 360.98561) = 86,164.09 s", narrative: "True 360° spin relative to distant stars takes 23h 56m 04.09s."),
            WorkedDerivationStep(id: "sky01_s3", stepNumber: 3, expression: "Delta t = 86,400 - 86,164.09 = 235.91 s ≈ 3m 56s earlier per night", narrative: "Accumulates to 118 min (~2 hours) per month and 24 hours (1 extra turn!) per year.")
        ],
        quantitativeResultSummary: "Earth spins 366.256 times per 365.256 solar days, shifting stars 3m 56s (~1°) earlier every clock night.",
        historicalBreakthroughNote: "Early observatory clocks built for transit telescopes were famously tuned to 'sidereal time'—ticking 3m 56s faster every day so astronomers could match Right Ascension hours straight onto a clock face!",
        prerequisiteLessonIDs: ["ORB-01"],
        observatoryFieldTip: "Step the Celestial Lab sky dome forward by exactly 24.00 hours ten times and watch Orion march ~10° westward toward the sunset horizon.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SKY-01",
                module: .apparentSky,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why do winter constellations like Orion vanish from evening skies by summer, appearing 4 minutes earlier every night?",
                backAnchorExplanation: "Earth completes a full 360° spin relative to the stars in 23h 56m, yet needs ~4 extra minutes per day to turn an extra 1° and face the Sun shifted by Earth's orbit. Every 24-hour clock day lets stars drift 4 minutes (2 hours/month) earlier.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.7,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "SKY-01",
                module: .apparentSky,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A planetarium shows Orion culminating due south at 10:00 PM year-round from January to July with 0.00 min/day shift. What ratio was locked to 1.000?",
                backAnchorExplanation: "Sidereal-to-solar day ratio was locked to 1.000000 (86,400 s) instead of 1.0027379 (86,164.09 s), omitting Earth's 0.986°/day orbital advance.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.1,
                dayOffset: 1.5
            ),
            RecallCardSeed(
                lessonID: "SKY-01",
                module: .apparentSky,
                promptKind: .quantitativePrediction,
                frontQuestion: "How many complete 360° rotations relative to the distant stars does Earth perform over one 365-day year?",
                backAnchorExplanation: "Exactly 365 + 1 = 366 true 360° rotations (more precisely 366.256 sidereal days in 365.256 solar days)!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.3,
                dayOffset: 3.5
            ),
            RecallCardSeed(
                lessonID: "SKY-01",
                module: .apparentSky,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "What would happen to the length of a solar day compared to a sidereal day if Earth revolved around the Sun in the OPPOSITE direction to its spin (retrograde orbit)?",
                backAnchorExplanation: "Spinning opposite to orbital advance would bring the Sun back into noon alignment BEFORE a full 360° star turn—making the solar day ~4 minutes SHORTER than the sidereal day!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.2,
                dayOffset: 6.0
            )
        ]
    )

    /// 【业务意图】：SKY-02 扩展解析与四张专属记忆卡片种子。
    public static let extSky02: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SKY-02",
        workedProblemPrompt: "Prove geometrically why North Celestial Pole altitude equals observer latitude and bound Polaris's diurnal sweep at +89.264° declination.",
        derivationSteps: [
            WorkedDerivationStep(id: "sky02_s1", stepNumber: 1, expression: "Zenith angle from North Pole axis = 90° - phi", narrative: "Standing at latitude phi puts your plumb-line zenith (90° - phi) away from the spin axis."),
            WorkedDerivationStep(id: "sky02_s2", stepNumber: 2, expression: "Horizon lies 90° from Zenith => Alt(NCP) = 90° - (90° - phi) = phi", narrative: "Because Polaris rays are parallel across Earth's tiny 6,378 km radius, NCP height equals phi identically."),
            WorkedDerivationStep(id: "sky02_s3", stepNumber: 3, expression: "Polaris Dec = +89.264° => Altitude(Polaris) ∈ [phi - 0.736°, phi + 0.736°]", narrative: "Polaris sweeps a tight 1.47°-wide circle centered strictly on your latitude!")
        ],
        quantitativeResultSummary: "Horizon tangent geometry equates North Celestial Pole elevation to geographic latitude; Polaris stays within ±0.74° of true north.",
        historicalBreakthroughNote: "Centuries before marine chronometers solved longitude at sea, open-ocean navigators from Polynesian star-compass wayfinders to 15th-century mariners 'ran down the latitude' simply by keeping Polaris pinned at constant fist/sextant elevation.",
        prerequisiteLessonIDs: [],
        observatoryFieldTip: "Drag observer latitude between 0°, 40.7°, and 80° in the Celestial Lab while tracking Polaris (HIP 11767) above the North azimuth tick.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SKY-02",
                module: .apparentSky,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why does Polaris's height above the northern horizon directly tell sailors their latitude without knowing the time of night?",
                backAnchorExplanation: "Polaris sits 433 light-years away nearly on top of Earth's spin axis. Because your flat horizon tilts away from Earth's axis by your latitude angle, Polaris's elevation above due north stays locked at your latitude all night long.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.4,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SKY-02",
                module: .apparentSky,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "At 40.7°N, a simulated Polaris swings from 17.2° to 64.2° elevation every 24 hours instead of staying near 40.7°. What setting drifted?",
                backAnchorExplanation: "Axial precession was shifted 23.5° away from J2000 (matching Earth's pole orientation ~10,000 years in the future near Vega instead of Polaris).",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.3,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "SKY-02",
                module: .apparentSky,
                promptKind: .quantitativePrediction,
                frontQuestion: "You measure the Southern Cross center near -60° declination crossing directly overhead (90° zenith) from a ship. What latitude are you sailing near?",
                backAnchorExplanation: "A star culminating at the zenith has declination equal to your latitude: roughly 60° South!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.2,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "SKY-02",
                module: .apparentSky,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "If you stand at 40°N latitude, what range of star declinations NEVER sets below your northern horizon ('circumpolar')?",
                backAnchorExplanation: "Any star within 40° of the North Celestial Pole—namely declination >= +(90° - 40°) = +50°—circles completely above the horizon 24 hours a day (like the Big Dipper and Cassiopeia!).",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.6,
                dayOffset: 6.0
            )
        ]
    )

    /// 【业务意图】：SKY-03 扩展解析与四张专属记忆卡片种子。
    public static let extSky03: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SKY-03",
        workedProblemPrompt: "Compute Earth-Mars synodic opposition cadence and explain apparent angular velocity reversal during inner-lane overtaking.",
        derivationSteps: [
            WorkedDerivationStep(id: "sky03_s1", stepNumber: 1, expression: "1/T_syn = 1/365.256 - 1/686.980 => T_syn = 779.94 days (25.6 months)", narrative: "Earth laps slower outer Mars roughly once every two years and two months."),
            WorkedDerivationStep(id: "sky03_s2", stepNumber: 2, expression: "At opposition (r_E = 1.00 AU, r_M = 1.524 AU), relative speed = 29.78 - 24.08 = +5.70 km/s", narrative: "Earth surges ahead of Mars along nearly parallel orbital tangents."),
            WorkedDerivationStep(id: "sky03_s3", stepNumber: 3, expression: "Sightline angular shift d(RA)/dt = -(v_E - v_M)/(r_M - r_E) < 0 (Westward ~72 days)", narrative: "Overtaking flips apparent planetary motion backward across ~15° of zodiac stars.")
        ],
        quantitativeResultSummary: "Every 780 days, Earth overtakes Mars by +5.70 km/s at opposition, reversing Mars's sky track westward for ~10 weeks.",
        historicalBreakthroughNote: "Galileo, Kepler, and Copernicus pointed to outer-planet retrograde loops as nature's cleanest geometric clue that Earth itself moves rapidly around the Sun inside Mars and Jupiter.",
        prerequisiteLessonIDs: ["ORB-03"],
        observatoryFieldTip: "Step Julian Date by 7-day intervals across Mars opposition in the Celestial Ephemeris inspector and watch the retrograde badge turn emerald while RA ticks backward.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SKY-03",
                module: .apparentSky,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Use the highway passing-lane picture to explain why Mars looks like it backs up across the stars every two years.",
                backAnchorExplanation: "Earth moves faster on an inner circle (29.8 km/s) than Mars on its wider track (24.1 km/s). Every 780 days, Earth overtakes Mars on the inside—making our line of sight sweep backward across distant stars like a slower truck passed on a highway.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.5,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "SKY-03",
                module: .apparentSky,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A planet simulation confines Mars to within 58° of the Sun and removes midnight oppositions. Which Mars orbital element was wrongly shrunk below 1.00 AU?",
                backAnchorExplanation: "Mars's semi-major axis was shrunk to 0.85 AU inside Earth's 1.00 AU orbit, converting Mars into an inferior inner planet unable to reach 180° opposition.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.3,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "SKY-03",
                module: .apparentSky,
                promptKind: .quantitativePrediction,
                frontQuestion: "Jupiter takes 11.86 years to orbit the Sun. Roughly how often does Earth overtake Jupiter and see it go retrograde?",
                backAnchorExplanation: "1/T_syn = 1/1.000 - 1/11.862 = 0.9157/yr => T_syn ≈ 1.092 years, or every ~399 days (13 months)!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.8,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "SKY-03",
                module: .apparentSky,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Do inner planets like Venus also show retrograde motion—and if so, does Venus go retrograde at midnight opposition or between Earth and the Sun?",
                backAnchorExplanation: "Yes! Venus moves faster than Earth (35.0 km/s vs 29.8 km/s), so VENUS overtakes Earth on the inside track during inferior conjunction (right between Earth and the Sun), never at midnight opposition.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.9,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：SKY-04 扩展解析与四张专属记忆卡片种子。
    public static let extSky04: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SKY-04",
        workedProblemPrompt: "Evaluate the ecliptic-to-equatorial declination sine relation at 0h, 6h, 12h, and 18h Right Ascension and bound planetary declination spread.",
        derivationSteps: [
            WorkedDerivationStep(id: "sky04_s1", stepNumber: 1, expression: "Vernal (lambda=0°) & Autumnal (lambda=180°) equinoxes: sin(delta) = 0 => delta = 0.00°", narrative: "Ecliptic crosses celestial equator at 0h RA (Pisces) and 12h RA (Virgo)."),
            WorkedDerivationStep(id: "sky04_s2", stepNumber: 2, expression: "Solstices (lambda=90°, 270°): delta = ±23.439° (Max northern/southern Sun)", narrative: "Ecliptic peaks at +23.44° near 6h RA (Gemini) and -23.44° near 18h RA (Sagittarius)."),
            WorkedDerivationStep(id: "sky04_s3", stepNumber: 3, expression: "All major planets have i < 3.4° (Mercury 7°) => |delta_planet| <= 23.44° + i ≈ ±27°", narrative: "Confines Sun, Moon, and bright planets forever to the zodiac sky belt.")
        ],
        quantitativeResultSummary: "Solar System disk flatness plus Earth's 23.44° tilt creates a ±23.44° sine highway crossing the celestial equator twice yearly.",
        historicalBreakthroughNote: "Kant and Laplace recognized in the 1700s that the coplanar alignment of every planet's orbit along the ecliptic is a fossil imprint of the rotating nebula from which the Solar System condensed 4.5 billion years ago.",
        prerequisiteLessonIDs: ["SEA-01"],
        observatoryFieldTip: "Turn on Equirectangular mode with Ecliptic & Equatorial grids enabled in the Celestial Lab: notice how Mars, Venus, Jupiter, and the Moon always hug the gold ecliptic wave!",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SKY-04",
                module: .apparentSky,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why do you never see Jupiter, Mars, or the Moon anywhere near the Big Dipper or Polaris?",
                backAnchorExplanation: "All planets formed inside one flat spinning dust pancake, so they orbit in nearly the same plane (the ecliptic). Earth's sky equator leans only 23.4° against that flat disk, keeping planets inside a tilted ±27° band far from Polaris (+89°).",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.6,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SKY-04",
                module: .apparentSky,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A star dome renders Mars and Venus climbing above +71° declination next to the Little Dipper. Which solar-system geometric limit was broken?",
                backAnchorExplanation: "Planetary orbital inclination relative to the ecliptic was inflated to ~48° instead of realistic < 3.4° flat-disk inclinations.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.1,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "SKY-04",
                module: .apparentSky,
                promptKind: .quantitativePrediction,
                frontQuestion: "Because the Moon's orbit tilts 5.145° relative to the 23.44°-tilted ecliptic, what are the extreme maximum northern and southern declinations the Moon can reach?",
                backAnchorExplanation: "When the lunar ascending node aligns with the Vernal Equinox ('Major Lunar Standstill' every 18.6 years), inclinations add: ±(23.44° + 5.15°) = ±28.59°!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.5,
                dayOffset: 4.5
            ),
            RecallCardSeed(
                lessonID: "SKY-04",
                module: .apparentSky,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why can you easily spot which side of the ecliptic the night sky faces in winter versus summer from mid-northern latitudes?",
                backAnchorExplanation: "Because winter midnight faces the part of the ecliptic opposite the winter Sun (+23.4° high in Taurus/Gemini!), winter midnight stars, full Moons, and planets ride dramatically high overhead—whereas summer full Moons ride low at -23.4° in Sagittarius!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.3,
                dayOffset: 7.0
            )
        ]
    )

    /// 【业务意图】：SKY-05 扩展解析与四张专属记忆卡片种子。
    public static let extSky05: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SKY-05",
        workedProblemPrompt: "Compare radial, tangential, and area scale distortions at 60° and 90° from projection center between Stereographic and Orthographic maps.",
        derivationSteps: [
            WorkedDerivationStep(id: "sky05_s1", stepNumber: 1, expression: "Stereographic r(theta) = 2*tan(theta/2) => radial dr/dtheta = tangential r/sin(theta) = sec²(theta/2)", narrative: "Equal radial and tangential stretching guarantees 100% angle conformality everywhere!"),
            WorkedDerivationStep(id: "sky05_s2", stepNumber: 2, expression: "At theta = 90° horizon: stereographic scale = 2.00x (area = 4.00x), true shapes intact", narrative: "Constellation triangles expand smoothly in size without warping corner angles."),
            WorkedDerivationStep(id: "sky05_s3", stepNumber: 3, expression: "Orthographic r(theta) = sin(theta) => radial scale = cos(theta) (0.50x at 60°, 0.00x at 90°)", narrative: "Radial compression collapses horizon circles into zero-thickness lines at the rim.")
        ],
        quantitativeResultSummary: "Stereographic maps sacrifice uniform size (4× area at 90°) to keep every constellation angle exact; Orthographic squashes rim shapes flat.",
        historicalBreakthroughNote: "Hipparchus applied stereographic projection around 150 BCE to build the brass Planispheric Astrolabe—still relying on the theorem that every circle on the celestial sphere projects as an exact circle or straight line!",
        prerequisiteLessonIDs: ["SKY-02"],
        observatoryFieldTip: "Drag Orion near the screen boundary in the Celestial Lab while toggling Stereographic vs. Orthographic projection to watch Belt angles hold crisp in Stereographic.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SKY-05",
                module: .apparentSky,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why do star-gazing apps prefer Stereographic projection over looking at the sky dome from space (Orthographic)?",
                backAnchorExplanation: "Stereographic projection guarantees that local angles and constellation shapes stay 100% undistorted all the way to the rim (at the cost of slightly larger shapes at the edge), whereas Orthographic squashes stars near the horizon flat.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.5,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SKY-05",
                module: .apparentSky,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A full-sky stereographic renderer emits NaN vectors when projecting a star at theta = 180° opposite the camera center. Which formula divisor hit zero?",
                backAnchorExplanation: "The stereographic denominator (1 + cos theta) drops to 0.0 at 180° antipode (the projection light pole), requiring hemisphere clipping or denominator clamping.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.9,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "SKY-05",
                module: .apparentSky,
                promptKind: .quantitativePrediction,
                frontQuestion: "In stereographic projection r = 2·tan(theta/2), how much wider does a small 1° star pair look at 90° from the map center compared to at 0° center?",
                backAnchorExplanation: "Linear conformal scale factor is sec²(90°/2) = sec²(45°) = (sqrt(2))² = 2.0 times wider (and 4.0× larger in area)!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.2,
                dayOffset: 4.5
            ),
            RecallCardSeed(
                lessonID: "SKY-05",
                module: .apparentSky,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "According to Gauss's Theorema Egregium, why can NO sky map simultaneously preserve both true angular star shapes AND equal sky areas?",
                backAnchorExplanation: "A sphere has constant positive Gaussian curvature (+1/R²) while a flat screen has curvature 0; bending one into the other forces radial and tangential metric scale factors to trade off either shape (conformal) or area (equal-area).",
                targetAudience: .missionControlPeer,
                initialDifficulty: 6.0,
                dayOffset: 7.0
            )
        ]
    )

    /// 【业务意图】：SKY-06 扩展解析与四张专属记忆卡片种子。
    public static let extSky06: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SKY-06",
        workedProblemPrompt: "Compare Bennett atmospheric refraction at 0° and 0.5° altitude against the Sun's 32-arcminute apparent diameter.",
        derivationSteps: [
            WorkedDerivationStep(id: "sky06_s1", stepNumber: 1, expression: "R(0.0°) ≈ 34.0 arcmin = 0.567° ; R(0.5°) ≈ 29.0 arcmin = 0.483°", narrative: "Grazing rays through sea-level air bend downward by slightly over half a degree."),
            WorkedDerivationStep(id: "sky06_s2", stepNumber: 2, expression: "Solar disk diameter = 32.0 arcmin (0.533°) < R(0.0°) = 34.0 arcmin", narrative: "When bottom limb touches 0.00° sea horizon, top limb is only at -0.03°—entire disk sits below geometric horizon!"),
            WorkedDerivationStep(id: "sky06_s3", stepNumber: 3, expression: "Differential lift = 34' (bottom) - 29' (top) = 5' vertical squash (16% flattened)", narrative: "Bottom rim lifts 5 arcminutes more than top rim, squashing the circular Sun into an oval.")
        ],
        quantitativeResultSummary: "Horizon refraction lifts the Sun +34' (exceeding its 32' width), keeping it visible after geometric sunset while squashing it 16% flat.",
        historicalBreakthroughNote: "Arctic explorers stranded on Novaya Zemlya in 1597 witnessed the famous 'Novaya Zemlya effect'—thermal inversion layers bent sunlight around Earth's curve so strongly the Sun appeared days ahead of astronomical schedule!",
        prerequisiteLessonIDs: ["OPT-01"],
        observatoryFieldTip: "Zoom down to 0° horizon elevation in the Celestial Lab with refraction toggled on vs. off to see true geometric sunset happen 2+ minutes before the visual disk disappears.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SKY-06",
                module: .apparentSky,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why is the physical Sun already completely below Earth's geometric horizon when its lower rim kisses the ocean at sunset?",
                backAnchorExplanation: "Denser air near the ground bends horizontal sunlight downward around Earth's curve toward your eyes, lifting the apparent image up by ~34 arcminutes—slightly more than the Sun's entire 32-arcminute width!",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.1,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SKY-06",
                module: .apparentSky,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A horizon visibility tool shows a geometric 0.0° star sinking to -0.57° apparent elevation and cuts equinox daylight short to 11h 54m. What sign flipped?",
                backAnchorExplanation: "Atmospheric refraction sign was flipped negative (-1), bending light upward away from Earth instead of downward into denser ground air.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.4,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "SKY-06",
                module: .apparentSky,
                promptKind: .quantitativePrediction,
                frontQuestion: "Standard sea-level horizon refraction lifts a setting Sun +34' at its lower limb (0° apparent) and +29' at its upper limb (0.5° apparent). How flat does the 32'-wide Sun appear vertically?",
                backAnchorExplanation: "Vertical apparent diameter shrinks by 34' - 29' = 5', leaving 32' - 5' = 27' vertically versus 32' horizontally (~16% flattened oval)!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.1,
                dayOffset: 4.5
            ),
            RecallCardSeed(
                lessonID: "SKY-06",
                module: .apparentSky,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why do observatories notice stars near the horizon twinkling in rainbow colors while overhead zenith stars glow much steadier?",
                backAnchorExplanation: "Horizon rays slice obliquely through ~38 airmasses of turbulent thermal pockets (magnifying atmospheric dispersion and scintillation), whereas zenith rays penetrate just 1.0 airmass straight down.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.7,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：模块五全部六节学习扩展集合。
    public static let studyExtensions: [LessonStudyExtension] = [
        extSky01, extSky02, extSky03, extSky04, extSky05, extSky06
    ]
}
