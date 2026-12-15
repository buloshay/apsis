import Foundation

/// 【职责说明】：提供模块二《航天机动、变轨与推进预算》（SPC-01 ~ SPC-06）全部六节费曼课程、数值推导扩展与主动回忆卡片种子。
/// 【设计模式】：静态嵌入式课程目录模块（Embedded Curriculum Module）。
/// 【设计原则】：遵循单一职责原则(SRP)与天体动力学数值自洽规范。
public enum Module2SpaceflightManeuversCurriculum {
    /// 【业务意图】：SPC-01 课程定义——剖析双脉冲霍曼转移轨道的力学机理与圆化点火必要性。
    /// 【边界条件】：基于 LEO 400 km 至 GEO 35,786 km 经典地心转移基准计算。
    /// 【副作用说明】：纯静态只读常量。
    public static let spc01: FeynmanLesson = FeynmanLesson(
        id: "SPC-01",
        module: .spaceflightManeuvers,
        orderInModule: 1,
        title: "The Two-Burn Hohmann Transfer",
        coreQuestion: "Why do rockets climbing from Low Earth Orbit to Geostationary Orbit fire two separate forward burns five hours apart instead of aiming straight up?",
        feynmanHook: "Imagine hopping between two spinning merry-go-rounds. You leap forward along the inner rim to stretch your flight into a long oval touching the outer ring, coast half a loop, then push forward one more time so you match the outer ring's speed instead of plunging back down.",
        keyEquationDisplay: "Delta v_1 = 2,398 m/s ; Delta v_2 = 1,457 m/s ; t_trans = pi*sqrt(a_t^3 / mu)",
        intuitionBet: IntuitionBetPrompt(
            question: "You launch into a 400 km circular orbit and want to park in a circular Geostationary orbit at 35,786 km using minimum fuel. How should you fire your engine?",
            scenarioContext: "A spacecraft is currently circling Earth eastward at 7.67 km/s.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Point the rocket nose straight away from Earth's center and burn radially outward",
                    rationale: "Radial burns waste fuel fighting gravity directly and leave an eccentric crashing ellipse.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "radial_straight_up_climb"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Fire forward once at LEO; Earth's gravity will naturally round out the orbit at GEO",
                    rationale: "Gravity always returns a Keplerian orbit to its last burn point (perigee at 400 km) unless a second burn raises it.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "single_burn_circularize"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Burn forward at LEO to lift apogee to 35,786 km, coast 5.26 hours, then burn forward again at apogee",
                    rationale: "Tangential Burn 1 lifts opposite apogee; tangential Burn 2 at apogee raises perigee up to match GEO radius.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Burn forward at LEO, then fire backward at apogee to brake into the slower GEO circle",
                    rationale: "At transfer apogee you are moving at 1.62 km/s—far slower than GEO's 3.07 km/s—so braking would drop you into Earth!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "retrograde_at_apoapsis"
                )
            ],
            revealExplanation: "An impulsive burn at one point on an ellipse can never erase that point's altitude from the new path—it only lifts the opposite side. Burn 1 (2,398 m/s) raises apogee to 35,786 km, leaving speed there at just 1.62 km/s. Burn 2 (1,457 m/s) accelerates up to 3.07 km/s to round the circle."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "hohmann_leo_to_geo",
            initialParameters: [
                "initialAltitudeKm": 400.0,
                "targetAltitudeKm": 35786.0,
                "burn1ProgradeMPerS": 2398.0,
                "burn2ProgradeMPerS": 1457.0,
                "transferHalfPeriodSec": 18951.0
            ],
            verificationGoalDescription: "Execute a two-burn Hohmann transfer from 400 km LEO to raise apoapsis to 35,786 ± 500 km and circularize.",
            verificationKind: .transferTargetAltitude(targetApoapsisKm: 35786.0, toleranceKm: 500.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_spc01_missed_apogee_burn",
            title: "Stranded Geostationary Transfer Orbit",
            brokenSubsystemDescription: "A telecom satellite successfully climbed to 35,786 km apogee five hours after launch, yet telemetry flags an uncontrolled plunge back toward dense upper atmosphere.",
            brokenParameterKey: "burn2ProgradeMPerS",
            injectedValue: 0.0,
            nominalValue: 1457.0,
            clues: [
                FaultProbeClue(
                    id: "spc01_clue_apo",
                    telemetryKey: "Apogee Altitude & Speed",
                    observedReading: "35,786 km @ 1.62 km/s",
                    expectedReading: "35,786 km @ 3.07 km/s",
                    clueHint: "Speed at apogee matches the skinny transfer oval rather than a circular GEO ring."
                ),
                FaultProbeClue(
                    id: "spc01_clue_peri",
                    telemetryKey: "Perigee Altitude",
                    observedReading: "400 km",
                    expectedReading: "35,786 km",
                    clueHint: "Without an apogee kick, the orbit inevitably dives right back to its initial burn altitude."
                ),
                FaultProbeClue(
                    id: "spc01_clue_ecc",
                    telemetryKey: "Orbit Eccentricity",
                    observedReading: "0.723",
                    expectedReading: "0.000",
                    clueHint: "Eccentricity remains locked in a Geostationary Transfer Oval."
                )
            ],
            candidateFixes: [
                "Execute prograde Burn 2 (+1,457 m/s) at apogee to raise perigee to 35,786 km",
                "Fire a 1,457 m/s retrograde burn at apogee to match GEO's lower speed",
                "Wait three orbits for Earth's equatorial bulge to circularize the ellipse",
                "Trigger an additional +2,400 m/s prograde burn back down at 400 km perigee"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "At transfer apogee, the satellite is moving 1.46 km/s too slowly for a circular orbit at that height, so gravity pulls it curving back down to 400 km. Firing +1,457 m/s forward at apogee widens the curve until perigee rises to 35,786 km."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["two", "pair", "first", "second"],
                ["oval", "ellipse", "stretch", "opposite"],
                ["coast", "half", "top", "far", "apogee"],
                ["forward", "boost", "round", "circle", "match"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Hohmann transfer", "geostationary transfer orbit", "apsidal line", "tangential impulse"],
            circularEchoRoots: ["hohmann", "transferring"],
            anchorQuantities: ["two", "400 km", "35,786", "half", "3.07"],
            minimumWordCount: 44,
            maximumWordCount: 170,
            modelMasterAnswer: "An engine burn only kicks your path at that exact spot, so a single push from a 400 km circle cannot turn your whole track into a bigger circle. Instead, you fire forward once to stretch the opposite side of your oval all the way out to 35,786 km. Then you turn engines off and coast halfway around that long oval to the top. Because you slowed way down during the climb, you must fire forward a second time at the top to match the 3.07 km/s speed needed to stay round instead of diving back down.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：SPC-02 课程定义——揭开轨道交会对接“先刹车后追上”的反直觉周期悖论。
    /// 【边界条件】：基于 420 km 轨道角相位差 5 度与 ±22 m/s 相位机动步长计算。
    /// 【副作用说明】：纯静态只读常量。
    public static let spc02: FeynmanLesson = FeynmanLesson(
        id: "SPC-02",
        module: .spaceflightManeuvers,
        orderInModule: 2,
        title: "The Rendezvous Paradox: Slow Down to Catch Up",
        coreQuestion: "Your Dragon capsule is chasing the ISS 590 km behind on the exact same 420 km circular orbit—so why does stepping on the gas make you fall EVEN FARTHER behind?",
        feynmanHook: "On a circular orbit, hitting the accelerator does not push you faster along your current lane—it lifts you onto a wider, higher racetrack where laps take LONGER. To overtake the leader ahead of you, tap the brakes, drop onto a tighter faster inner track, and catch up from below.",
        keyEquationDisplay: "Delta T / T_0 ≈ (3/2) * (Delta a / a)  =>  Delta v > 0  increases T",
        intuitionBet: IntuitionBetPrompt(
            question: "A cargo craft trails 5.0° behind the Space Station in the identical 420 km circular orbit. What happens if the pilot fires the forward thrusters (+22 m/s prograde) to 'race ahead'?",
            scenarioContext: "Both spacecraft begin with a 92.97-minute orbital period around Earth.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "It accelerates forward along the 420 km ring and smoothly closes the 5.0° gap",
                    rationale: "Applies highway car intuition where pushing gas speeds you up on the same pavement.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "car_on_road_chasing"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "It rises into a wider orbit with a longer period (+48 s/lap), falling even farther behind",
                    rationale: "Prograde energy lifts semi-major axis by +39 km, extending orbital time so the craft lags ~3.1° per lap.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "It keeps the exact same 92.97-minute period while overtaking via higher eccentricity",
                    rationale: "Kepler's Third Law ties period strictly to semi-major axis a, which increases whenever speed increases.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "period_independent_of_boost"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "The heavier Space Station naturally orbits faster than the light capsule",
                    rationale: "Test-particle orbital period depends only on central planet mass and semi-major axis.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "mass_speed_rendezvous"
                )
            ],
            revealExplanation: "Adding +22 m/s prograde raises the opposite side of the orbit by ~78 km, raising semi-major axis by +39.3 km and stretching orbital period by +48.2 seconds per lap. The capsule drops 3.1° behind every single orbit! Firing -22 m/s retrograde lowers the craft onto a shorter, faster inner ellipse."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "orbital_phasing_rendezvous",
            initialParameters: [
                "altitudeKm": 420.0,
                "phaseLagDeg": -5.0,
                "phasingBurnMPerS": -22.0,
                "nominalPeriodSeconds": 5578.1,
                "orbitalSpeedMPerS": 7657.0
            ],
            verificationGoalDescription: "Run both a +22 m/s prograde burn and a -22 m/s retrograde phasing burn across two runs to verify opposite orbital period shifts.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_spc02_prograde_chasing_error",
            title: "Runaway Phase Lag During Docking Approach",
            brokenSubsystemDescription: "An autonomous resupply ship trailing 5° behind the station fired an automated phasing burn, yet range telemetry shows separation widening by 370 km every 93 minutes.",
            brokenParameterKey: "phasingBurnMPerS",
            injectedValue: 22.0,
            nominalValue: -22.0,
            clues: [
                FaultProbeClue(
                    id: "spc02_clue_period",
                    telemetryKey: "Chaser Orbital Period",
                    observedReading: "93m 46s (+48.2 s)",
                    expectedReading: "92m 10s (-48.2 s)",
                    clueHint: "The chaser now takes 48 seconds longer per revolution than the target station."
                ),
                FaultProbeClue(
                    id: "spc02_clue_apo",
                    telemetryKey: "Chaser Opposite Altitude",
                    observedReading: "498 km",
                    expectedReading: "342 km",
                    clueHint: "Opposite side of the orbit climbed 78 km above the station instead of dipping below."
                ),
                FaultProbeClue(
                    id: "spc02_clue_phase",
                    telemetryKey: "Relative Phase Drift",
                    observedReading: "-3.14° / orbit (widening)",
                    expectedReading: "+3.14° / orbit (closing)",
                    clueHint: "Sign of the phasing impulse boosted energy instead of shedding it."
                )
            ],
            candidateFixes: [
                "Invert phasing impulse to -22 m/s retrograde so the lower 342-km inner ellipse laps faster",
                "Triple the prograde burn to +66 m/s to catch the station sooner",
                "Burn radially outward toward deep space to shorten the orbital arc",
                "Wait until the capsule drifts 180 degrees behind and fire normal to the plane"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "In Keplerian phasing, slowing down first shrinks semi-major axis a, dropping the opposite side to 342 km where gravity speeds the craft along a 48.2-second shorter period. After 1.6 orbits of inner-lane catchup, a +22 m/s prograde match burn lifts perigee right onto the station."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["brake", "slow", "backward", "retrograde"],
                ["drop", "lower", "inner", "smaller", "tighter"],
                ["faster", "shorter", "lap", "period", "overtake", "catch"],
                ["higher", "wider", "longer", "behind"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["phasing maneuver", "Hohmann phasing", "Clohessy-Wiltshire", "synodic drift"],
            circularEchoRoots: ["rendezvous", "paradox"],
            anchorQuantities: ["420 km", "48 seconds", "inner", "22 m/s", "93 minutes"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "Trying to chase a station ahead of you by stepping on the gas backfires because extra forward energy lifts you up into a higher, wider track. Because higher orbits have longer lap times, that gas pedal makes you fall even farther behind. Instead, you tap the brakes backward by just 22 m/s, which drops you down onto a tighter inner oval closer to Earth. Since the inner path is shorter and Earth pulls harder there, your lap time shrinks by 48 seconds so you swiftly overtake the station from underneath.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 9
    )

    /// 【业务意图】：SPC-03 课程定义——推导比霍曼转移更省燃料的三脉冲双椭圆转移临界比 11.94。
    /// 【边界条件】：基于 r1 = 7,000 km 与 r2 = 105,000 km (比值 15.0) 精确比较总 delta-v。
    /// 【副作用说明】：纯静态只读常量。
    public static let spc03: FeynmanLesson = FeynmanLesson(
        id: "SPC-03",
        module: .spaceflightManeuvers,
        orderInModule: 3,
        title: "Bi-Elliptic vs. Hohmann (r2 / r1 > 11.94)",
        coreQuestion: "How can taking a huge detour way PAST your destination into deep space and dropping back down burn LESS fuel than a direct Hohmann transfer?",
        feynmanHook: "Imagine having to turn a heavy train onto a wide distant loop: steering or accelerating out where the track moves slowly near apogee costs pennies compared to fighting deep down near the planet. Once your target radius exceeds 11.94 times your starting radius, overshooting far out makes the outer turn virtually free.",
        keyEquationDisplay: "Critical Ratio r_2 / r_1 = 11.9388 ; Bi-Elliptic saves Delta v above 11.94x",
        intuitionBet: IntuitionBetPrompt(
            question: "You must transfer between two circular orbits where outer radius r2 is 15× inner radius r1 (7,000 km to 105,000 km). Which sequence burns the LEAST total propellant?",
            scenarioContext: "Compare a direct 2-burn Hohmann transfer against a 3-burn bi-elliptic transfer peaking at 350,000 km.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Direct 2-burn Hohmann is ALWAYS the mathematical fuel optimum for any two circles",
                    rationale: "True only when radius ratio stays below 11.94 (or with bounded intermediate radius below 15.58).",
                    isCorrectHypothesis: false,
                    misconceptionTag: "hohmann_always_optimal"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "A 3-burn bi-elliptic detour past r2 saves delta-v because lifting perigee out at 350,000 km is ultra-cheap",
                    rationale: "At 15× radius ratio, bi-elliptic spends 4,000 m/s vs Hohmann's 4,047 m/s because perigee adjustment happens at crawling apogee speed.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Three burns automatically waste 50% more fuel than two burns",
                    rationale: "Total fuel scales with summed impulse magnitude, not the count of engine restarts.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "burn_count_fuel_cost"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Bi-elliptic transfers only save energy if a moon provides a gravity slingshot",
                    rationale: "Bi-elliptic superiority is purely two-body Keplerian mechanics requiring zero third bodies.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "bielliptic_requires_moon"
                )
            ],
            revealExplanation: "Raising perigee from 7,000 km to 105,000 km requires adding orbital angular momentum. At a direct Hohmann apogee of 105,000 km that takes 1,260 m/s. Pushing first out to 350,000 km adds only +229 m/s to Burn 1, drops angular-momentum kick cost to 514 m/s, and requires a tiny 470 m/s brake at arrival—beating Hohmann overall!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "bielliptic_vs_hohmann_15x",
            initialParameters: [
                "r1Km": 7000.0,
                "r2Km": 105000.0,
                "intermediateApoapsisKm": 350000.0,
                "targetRadiusRatio": 15.0,
                "hohmannDeltaVMPerS": 4047.0
            ],
            verificationGoalDescription: "Lift the bi-elliptic apoapsis cleanly past the 15x destination (altitude ~98,622 km) to verify 3-burn delta-v beats direct Hohmann.",
            verificationKind: .transferTargetAltitude(targetApoapsisKm: 98622.0, toleranceKm: 3000.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_spc03_subcritical_ratio",
            title: "Subcritical Bi-Elliptic Fuel Penalty",
            brokenSubsystemDescription: "A trajectory optimizer automatically routed a 3-burn bi-elliptic overshoot for a target orbit at 5.0× initial radius, yet propellant consumption jumped 813 m/s ABOVE Hohmann.",
            brokenParameterKey: "targetRadiusRatio",
            injectedValue: 5.0,
            nominalValue: 15.0,
            clues: [
                FaultProbeClue(
                    id: "spc03_clue_ratio",
                    telemetryKey: "Outer / Inner Radius Ratio",
                    observedReading: "5.00x (35,000 / 7,000 km)",
                    expectedReading: "> 11.94x",
                    clueHint: "Below the 11.94 bifurcation threshold, overshooting costs more at Burn 1 and Burn 3 than Burn 2 saves."
                ),
                FaultProbeClue(
                    id: "spc03_clue_dv",
                    telemetryKey: "Total Bi-Elliptic vs Hohmann Delta-v",
                    observedReading: "4,434 m/s vs 3,621 m/s",
                    expectedReading: "4,000 m/s vs 4,047 m/s",
                    clueHint: "Paying extra energy to overshoot then brake back down wastes 813 m/s at 5x ratio."
                ),
                FaultProbeClue(
                    id: "spc03_clue_time",
                    telemetryKey: "Transfer Flight Time",
                    observedReading: "148 hours vs 4.2 hours",
                    expectedReading: "Justified only above 11.94x",
                    clueHint: "Taking 35× longer while burning MORE fuel signals subcritical routing."
                )
            ],
            candidateFixes: [
                "Use direct 2-burn Hohmann whenever r2/r1 < 11.94 and reserve bi-elliptic for r2/r1 > 11.94 (e.g., 15x)",
                "Push the intermediate apoapsis out to 10 million km at r2/r1 = 5.0",
                "Replace Burn 2 prograde with a retrograde burn at 350,000 km",
                "Increase rocket engine Isp numerically in the fuel display"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Bi-elliptic transfers trade flight time for propellant savings strictly when r2/r1 exceeds 11.94 (or 15.58 for arbitrary finite apoapsis). Below 11.94, the extra speed added at perigee and removed at arrival outweighs the cheap apogee perigee-raise burn."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["11.94", "12", "ratio", "far", "huge", "wide"],
                ["three", "detour", "overshoot", "past", "beyond"],
                ["slow", "crawl", "top", "apogee", "cheap"],
                ["save", "less", "fuel", "beats", "smaller"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["bi-elliptic manifold", "asymptotic parabolic transfer", "radial bifurcation", "tangential apsidal impulse"],
            circularEchoRoots: ["bielliptic", "hohmann"],
            anchorQuantities: ["11.94", "three", "15x", "less fuel"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "Even though flying way past your target seems wasteful, orbits far from a planet move slowly, so tweaking your oval shape way out there takes very little fuel. When your destination circle is more than 11.94 times wider than your starting circle, a three-burn detour actually beats a direct transfer. First you burn slightly harder down low to fling way past the target, because near the far tip you are barely creeping along. Then a tiny cheap push out far lifts your inner loop to the goal, saving fuel overall despite needing a small brake at arrival.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .missionControlPeer,
        estimatedMinutes: 10
    )

    /// 【业务意图】：SPC-04 课程定义——以动能平方律推导深引力井低拱点“奥伯特效应”的物理根源。
    /// 【边界条件】：对比 e = 0.825 轨道近拱点 (10.42 km/s) 与远拱点 (1.00 km/s) 施加快推力的能量增益。
    /// 【副作用说明】：纯静态只读常量。
    public static let spc04: FeynmanLesson = FeynmanLesson(
        id: "SPC-04",
        module: .spaceflightManeuvers,
        orderInModule: 4,
        title: "The Oberth Effect: Burn Fast Where Gravity Is Deep",
        coreQuestion: "A rocket thruster pushes with the exact same force everywhere in vacuum—so why does firing +1.5 km/s deep at perigee fling a probe out of Earth's gravity while firing +1.5 km/s at apogee leaves it trapped?",
        feynmanHook: "Shoving a child on a playground swing gives the same hand push whether at the peak or the bottom—but shoving at the bottom where the swing is already flying fast gives huge extra height, because kinetic energy rises with speed SQUARED and leaving heavy exhaust low down leaves the energy with you.",
        keyEquationDisplay: "Delta E = v * Delta v + (1/2) * (Delta v)^2  =>  Max gain at peak v",
        intuitionBet: IntuitionBetPrompt(
            question: "A spacecraft on a stretched 322 km × 63,622 km orbit carries exactly 1.50 km/s of propellant left to escape Earth. Where should it fire that burn?",
            scenarioContext: "At perigee it travels 10.42 km/s; at apogee it travels 1.00 km/s; specific energy starts at -5.20 MJ/kg.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "At apogee, because Earth's gravity is 100× weaker there and fights the rocket less",
                    rationale: "At apogee v = 1.00 km/s yields only +2.62 MJ/kg—leaving total energy at -2.58 MJ/kg (still bound!).",
                    isCorrectHypothesis: false,
                    misconceptionTag: "burn_weak_gravity_better"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "At perigee, because moving at 10.42 km/s multiplies the v·Delta v energy payoff to +16.76 MJ/kg",
                    rationale: "Kinetic energy varies as v², so adding Delta v atop 10.42 km/s delivers 6.4× more orbital energy than at apogee.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Both places give the exact same orbital energy gain since Delta v = 1.50 km/s is identical",
                    rationale: "Momentum kick Delta v is identical, NOT kinetic energy gain (1/2)[(v + Delta v)² - v²].",
                    isCorrectHypothesis: false,
                    misconceptionTag: "constant_energy_per_dv"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Near perigee thin upper atmosphere compresses the exhaust and boosts nozzle efficiency",
                    rationale: "Actually atmospheric back-pressure REDUCES nozzle Isp; Oberth works cleanly in pure vacuum.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "atmospheric_isp_boost"
                )
            ],
            revealExplanation: "Mechanical energy gain equals force times distance moved during the burn (or v·Delta v + 1/2 Delta v²). Firing +1.50 km/s at 10.42 km/s perigee adds +16.76 MJ/kg, rocketing total energy to +11.56 MJ/kg (v_inf = 4.81 km/s escape). At 1.00 km/s apogee it adds only +2.62 MJ/kg, failing to escape!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "oberth_perigee_kick",
            initialParameters: [
                "periapsisRadiusKm": 6700.0,
                "apoapsisRadiusKm": 70000.0,
                "periapsisSpeedKmPerSec": 10.421,
                "apoapsisSpeedKmPerSec": 0.997,
                "burnDeltaVMPerS": 1500.0
            ],
            verificationGoalDescription: "Shape an eccentric orbit with periapsis/apoapsis speed ratio >= 2.5x and contrast energy jump when burning at periapsis vs. apoapsis.",
            verificationKind: .orbitalSpeedRatio(minPeriapsisToApoapsisRatio: 2.5)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_spc04_apoapsis_escape_burn",
            title: "Starved Hyperbolic Escape Burn",
            brokenSubsystemDescription: "A deep-space probe fired its full 1.50 km/s trans-Mars stage at the top of an elliptical parking orbit, yet failed to escape Earth's gravity well.",
            brokenParameterKey: "burnTriggerPhaseDeg",
            injectedValue: 180.0,
            nominalValue: 0.0,
            clues: [
                FaultProbeClue(
                    id: "spc04_clue_phase",
                    telemetryKey: "Ignition True Anomaly",
                    observedReading: "180.0° (Apoapsis)",
                    expectedReading: "0.0° (Periapsis)",
                    clueHint: "Engine fired where orbital velocity was at its minimum (1.00 km/s)."
                ),
                FaultProbeClue(
                    id: "spc04_clue_energy",
                    telemetryKey: "Post-Burn Specific Energy",
                    observedReading: "-2.58 MJ/kg (Bound)",
                    expectedReading: "+11.56 MJ/kg (Escape)",
                    clueHint: "Gain of +2.62 MJ/kg failed to overcome the initial -5.20 MJ/kg depth."
                ),
                FaultProbeClue(
                    id: "spc04_clue_vinf",
                    telemetryKey: "Hyperbolic Excess Speed",
                    observedReading: "0.00 km/s (e = 0.75)",
                    expectedReading: "4.81 km/s (e = 1.97)",
                    clueHint: "Moving the exact same burn to perigee multiplies v·Delta v by > 10×."
                )
            ],
            candidateFixes: [
                "Reschedule the +1.50 km/s burn to 0.0° periapsis (10.42 km/s) to harness maximum Oberth kinetic leverage",
                "Increase burn duration evenly across the entire 21-hour orbit",
                "Point the thruster radially outward at apoapsis instead of prograde",
                "Wait until the spacecraft moves twice as far out where gravity is even weaker"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Where did the 'extra' energy come from? Conservation still holds! Burning low at 10.42 km/s leaves the spent propellant exhaust trapped deep inside Earth's gravity well with much lower kinetic energy—transferring that saved kinetic energy directly into the lighter payload."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["squared", "square", "kinetic", "energy", "double"],
                ["fast", "fastest", "bottom", "deep", "close", "periapsis"],
                ["same", "push", "kick", "burn"],
                ["exhaust", "propellant", "behind", "swing", "more"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Oberth manifold", "hyperbolic excess velocity", "propulsive work integral", "vis-viva differential"],
            circularEchoRoots: ["oberth", "gravity well"],
            anchorQuantities: ["10.4", "1.5", "squared", "bottom", "more energy"],
            minimumWordCount: 46,
            maximumWordCount: 175,
            modelMasterAnswer: "Even though a rocket gives the same velocity kick everywhere, kinetic energy depends on speed squared, so speed before the burn multiplies your energy gain. If you fire a 1.5 km/s burn out far where you are creeping along at 1 km/s, you barely raise your motion energy. However, if you wait until your craft dives fast past the planet at 10.4 km/s, that identical kick adds onto huge existing speed and multiplies your final kinetic energy dramatically—just like shoving a playground swing right at the bottom. Best of all, your discarded exhaust gets left behind deep down in the well, therefore giving the rocket that extra energy.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 9
    )

    /// 【业务意图】：SPC-05 课程定义——解析轨道倾角平面变轨的矢量三角形定律及其为何应在远拱点执行。
    /// 【边界条件】：基于肯尼迪航天中心 28.5 度倾角至赤道地球静止轨道工程实例计算。
    /// 【副作用说明】：纯静态只读常量。
    public static let spc05: FeynmanLesson = FeynmanLesson(
        id: "SPC-05",
        module: .spaceflightManeuvers,
        orderInModule: 5,
        title: "Inclination Plane Changes at Apoapsis",
        coreQuestion: "Why did spaceports close to the equator hold an enormous fuel advantage for GEO launches, and why do mission controllers wait until the highest slow point to tilt an orbital plane?",
        feynmanHook: "Try redirecting a bullet train onto a track angled 30 degrees sideways versus nudging a slow-rolling freight cart onto that angled track. Turning a velocity arrow without changing speed forms an isosceles triangle whose side—your fuel bill—is 2 * v * sin(tilt/2), directly proportional to how fast you are going.",
        keyEquationDisplay: "Delta v_plane = 2 * v * sin(Delta i / 2)  (28.5°: 3,776 m/s @ LEO vs 796 m/s @ GTO apogee)",
        intuitionBet: IntuitionBetPrompt(
            question: "A satellite in a 28.5°-inclined orbit needs to flatten out to 0° equatorial inclination. Where does a pure plane-change burn cost the LEAST propellant?",
            scenarioContext: "Compare an orbit passing through 400 km perigee (10.07 km/s on GTO) and 35,786 km apogee (1.62 km/s on GTO).",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "At perigee, because the Oberth effect makes all engine burns cheaper down low",
                    rationale: "Oberth boosts kinetic ENERGY magnitude along v; plane changes ROTATE velocity perpendicular to v, paying an opposite penalty!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "oberth_applies_to_normal_burn"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "At apogee, because orbital speed v is 6× slower so rotating the velocity arrow takes 6× less fuel",
                    rationale: "Plane-change Delta v = 2·v·sin(Delta i/2) drops proportionally with v—796 m/s at GTO apogee vs 3,776 m/s at LEO!",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Plane-change cost depends strictly on the degree angle (28.5°), regardless of altitude",
                    rationale: "Confuses geometric turn angle with vector momentum change proportional to speed v.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "altitude_invariant_plane_change"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Earth's spinning equatorial bulge naturally pulls inclined satellites to 0° within days",
                    rationale: "Earth's J2 oblateness precesses the node line around the equator without flattening inclination.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "earth_spin_flattens_orbit"
                )
            ],
            revealExplanation: "Turning a vector of length v by angle Delta i requires sideways kick 2·v·sin(Delta i/2). In 400 km LEO (7.67 km/s), a 28.5° turn costs a devastating 3,776 m/s—nearly half the energy needed to reach orbit! Waiting until GTO apogee (1.62 km/s) slashes the same 28.5° rotation to 796 m/s."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "super_synchronous_plane_change",
            initialParameters: [
                "initialInclinationDeg": 28.5,
                "apoapsisAltitudeKm": 35786.0,
                "periapsisAltitudeKm": 400.0,
                "leoPlaneDeltaVMPerS": 3776.0,
                "apogeePlaneDeltaVMPerS": 796.0
            ],
            verificationGoalDescription: "Compare normal-axis plane-change delta-v at LEO periapsis versus GEO apoapsis across two runs to verify direct proportionality to velocity.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_spc05_leo_plane_change_burnout",
            title: "Premature LEO Plane-Change Propellant Depletion",
            brokenSubsystemDescription: "A flight script scheduled a 28.5° equatorial alignment burn immediately in 400 km parking orbit before raising apogee, draining upper-stage tanks completely.",
            brokenParameterKey: "planeChangeRadiusKm",
            injectedValue: 6778.0,
            nominalValue: 42164.0,
            clues: [
                FaultProbeClue(
                    id: "spc05_clue_dv",
                    telemetryKey: "Normal Burn Delta-v Cost",
                    observedReading: "3,776 m/s",
                    expectedReading: "796 m/s (or 1,824 m/s combined)",
                    clueHint: "Executing a 28.5° normal turn at 7.67 km/s LEO speed burns nearly 5× extra fuel."
                ),
                FaultProbeClue(
                    id: "spc05_clue_budget",
                    telemetryKey: "Remaining GTO Budget",
                    observedReading: "-1,940 m/s Deficit",
                    expectedReading: "+1,040 m/s Margin",
                    clueHint: "Rocket runs dry before even starting the climb to GEO."
                ),
                FaultProbeClue(
                    id: "spc05_clue_speed",
                    telemetryKey: "Local Orbital Speed at Burn",
                    observedReading: "7.67 km/s",
                    expectedReading: "1.62 km/s",
                    clueHint: "Plane-change fuel scales linearly with local velocity vector length."
                )
            ],
            candidateFixes: [
                "Defer the 28.5° plane change until GTO apogee (42,164 km radius, 1.62 km/s) and combine it vectorially with circularization",
                "Perform 28 tiny 1-degree normal burns spread around the 400 km LEO ring",
                "Burn retrograde first down to 150 km altitude before turning the orbital plane",
                "Launch due west instead of due east to cancel orbital inclination"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Combining the 28.5° plane turn with the circularization kick at 42,164 km GTO apogee reduces the combined second burn to sqrt(3.075² + 1.618² - 2·3.075·1.618·cos 28.5°) = 1,824 m/s—saving over 3,400 m/s compared to turning in LEO first!"
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["arrow", "triangle", "sideways", "turn", "vector"],
                ["speed", "fast", "proportional", "scales", "depends"],
                ["slow", "slower", "high", "far", "apogee", "top"],
                ["cheap", "less", "save", "fuel"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["ascending node", "RAAN precession", "impulsive normal vector rotation", "bi-elliptic plane change"],
            circularEchoRoots: ["inclination", "plane change"],
            anchorQuantities: ["28.5", "3,776", "796", "slow", "triangle"],
            minimumWordCount: 44,
            maximumWordCount: 170,
            modelMasterAnswer: "Tilting your orbit's angle means swinging your entire speed arrow sideways into a new plane. If you draw the old arrow, the new arrow, and the sideways kick connecting their tips, they make a triangle whose base grows straight in proportion to how long the speed arrow already is. Down low at 400 km you are screaming along at 7.67 km/s, so turning 28.5 degrees costs a crushing 3,776 m/s of fuel. Because climbing to the slow high top of your transfer oval slows you to 1.62 km/s first, turning the exact same 28.5 degrees drops to just 796 m/s.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .missionControlPeer,
        estimatedMinutes: 9
    )

    /// 【业务意图】：SPC-06 课程定义——剖析齐奥尔科夫斯基火箭对数枷锁、分级丢弃死重与行星引力弹弓借力。
    /// 【边界条件】：覆盖 2 级与单级结构干重对比及木星 13.07 km/s 借力动量交换极限。
    /// 【副作用说明】：纯静态只读常量。
    public static let spc06: FeynmanLesson = FeynmanLesson(
        id: "SPC-06",
        module: .spaceflightManeuvers,
        orderInModule: 6,
        title: "Tsiolkovsky Tyranny, Staging & Gravity Slingshots",
        coreQuestion: "Why do rockets throw away 90% of their body in multi-stage boosters just to put a tiny probe in orbit—and how did Voyager steal speed from Jupiter with zero propellant?",
        feynmanHook: "A rocket has to burn fuel just to haul unburned fuel up the hill, so carrying empty tanks slows you terribly unless you drop dead barrels mid-flight. Meanwhile, flying past the trailing edge of moving Jupiter acts like bouncing a tennis ball off the front of a speeding freight train—stealing cosmic momentum cleanly.",
        keyEquationDisplay: "Delta v = I_sp * g_0 * ln(m_0 / m_f) ; v_out = v_in + 2 * V_planet",
        intuitionBet: IntuitionBetPrompt(
            question: "Suppose an engineering team invents a rocket engine with fixed exhaust speed v_e, and tries to double its mission delta-v by doubling fuel mass while keeping structural tank weight fixed. Why doesn't delta-v double?",
            scenarioContext: "According to Tsiolkovsky's rocket equation, velocity gain grows only with the natural logarithm ln(m_initial / m_final).",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Doubling propellant doubles delta-v linearly unless aerodynamic drag blocks it",
                    rationale: "Linear fuel scaling fails even in deep vacuum because extra fuel must accelerate ALL remaining fuel.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "linear_fuel_scaling"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Added fuel spends most of its thrust lifting that extra fuel itself, forcing an exponential mass penalty",
                    rationale: "Mass ratio m0/mf must grow as e^(Delta v / v_e); shedding empty stages prevents lugging dead tanks upward.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Staging primarily helps rockets cut air friction once engines run faster than Mach 5",
                    rationale: "Even in zero-air vacuum on the Moon, Apollo used a two-stage Lunar Module solely to drop dead descent mass.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "staging_only_aerodynamic"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Gravity assists let probes bypass Tsiolkovsky by extracting energy from a stationary planet's mass",
                    rationale: "A stationary planet gives back zero net speed; gravity assists only gain speed from the planet's ORBITAL motion!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "stationary_planet_slingshot"
                )
            ],
            revealExplanation: "Because velocity gain grows only as ln(m0/mf), reaching 9,400 m/s with v_e = 3,334 m/s demands m0/mf = e^2.82 ≈ 16.8 in a single stage—almost impossible when engines and tanks weigh 7-12%! Dropping empty first-stage tanks early resets m0/mf cleanly. Better yet, swinging behind Jupiter (moving at 13.07 km/s) steals planet orbital speed without burning fuel!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "two_stage_gravity_assist",
            initialParameters: [
                "stage1IspSec": 340.0,
                "stage2IspSec": 388.0,
                "payloadMassKg": 4500.0,
                "stage1DryFraction": 0.07,
                "jupiterSpeedKmPerSec": 13.07
            ],
            verificationGoalDescription: "Adjust stage dry mass fractions and upper-stage Isp across two runs until usable delta-v exceeds 9,400 m/s for orbit insertion.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_spc06_single_stage_deadweight",
            title: "Single-Stage Structural Mass Wall",
            brokenSubsystemDescription: "A single-stage-to-orbit concept uses a sturdy 24% structural dry mass fraction with RP-1/LOX (Isp 340 s), yet simulation crashes short of orbital velocity.",
            brokenParameterKey: "stage1DryMassFraction",
            injectedValue: 0.24,
            nominalValue: 0.07,
            clues: [
                FaultProbeClue(
                    id: "spc06_clue_ratio",
                    telemetryKey: "Maximum Mass Ratio (m0 / mf)",
                    observedReading: "4.17 : 1 (0% payload)",
                    expectedReading: ">= 16.8 : 1 (or 2-Stage)",
                    clueHint: "With 24% structure, even zero payload limits initial-to-final mass ratio to 1 / 0.24."
                ),
                FaultProbeClue(
                    id: "spc06_clue_dv",
                    telemetryKey: "Achieved Ideal Delta-v",
                    observedReading: "4,758 m/s",
                    expectedReading: ">= 9,400 m/s",
                    clueHint: "Rocket reaches barely half the velocity needed for a closed Low Earth Orbit."
                ),
                FaultProbeClue(
                    id: "spc06_clue_ssto",
                    telemetryKey: "Stage Separation Schedule",
                    observedReading: "Disabled (SSTO)",
                    expectedReading: "2 Stages (Drop 70% dead tank)",
                    clueHint: "Hauling empty Stage-1 propellant tanks all the way to orbit crushes ln(m0/mf)."
                )
            ],
            candidateFixes: [
                "Split into two stages shedding spent tank structure (7% dry fraction) and use higher-Isp upper stage",
                "Double first-stage fuel load while keeping the same 24% tank dry ratio",
                "Fire engines horizontally on the launchpad to save gravity loss",
                "Use Jupiter gravity assist immediately from Low Earth Orbit"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Doubling fuel on a fixed 24% structural ratio still leaves m0/mf capped below 4.17—delivering the exact same 4,758 m/s dead end! Splitting into two stages dumps dead tank weight once Stage 1 burns out, allowing the lightweight Stage 2 to start with a fresh mass ratio."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["carry", "haul", "empty", "tank", "drop", "shed"],
                ["ratio", "logarithm", "exponential", "penalty"],
                ["moving", "planet", "train", "bounce", "steal", "momentum"],
                ["exhaust", "speed", "fuel"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Tsiolkovsky differential", "structural mass coefficient", "asymptotic hyperbolic deflection", "B-plane targeting"],
            circularEchoRoots: ["tsiolkovsky", "staging"],
            anchorQuantities: ["9,400", "13 km/s", "empty", "two stages", "logarithm"],
            minimumWordCount: 46,
            maximumWordCount: 180,
            modelMasterAnswer: "A rocket climbs slowly at first because it wastes huge fuel just hauling unburned fuel and heavy metal tanks upward. Because the rocket equation links speed gain only to the logarithm of starting-to-empty weight, carrying dead empty tanks strangles your final speed. Splitting into two stages lets you drop empty lower tanks mid-flight so the light top stage pushes much faster. Beyond orbit, flying behind a moving planet like Jupiter at 13 km/s acts like bouncing off a speeding freight train: you steal a sliver of the planet's orbital momentum for free.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .missionControlPeer,
        estimatedMinutes: 10
    )

    /// 【业务意图】：模块二全部六节课程的顺序集合。
    /// 【边界条件】：严格保持 SPC-01 至 SPC-06 顺序。
    /// 【副作用说明】：无。
    public static let lessons: [FeynmanLesson] = [spc01, spc02, spc03, spc04, spc05, spc06]

    /// 【业务意图】：SPC-01 扩展解析与四张专属记忆卡片种子。
    public static let extSpc01: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SPC-01",
        workedProblemPrompt: "Compute both impulses and half-period flight duration for a Hohmann transfer from 400 km LEO to 35,786 km GEO.",
        derivationSteps: [
            WorkedDerivationStep(id: "spc01_s1", stepNumber: 1, expression: "r_1 = 6,778.14 km, r_2 = 42,164.14 km  =>  a_t = (r_1 + r_2)/2 = 24,471.14 km", narrative: "Transfer ellipse touches LEO at perigee and GEO at apogee."),
            WorkedDerivationStep(id: "spc01_s2", stepNumber: 2, expression: "Delta v_1 = v_t1 - v_c1 = 10.066 - 7.669 = 2.398 km/s", narrative: "Prograde perigee burn stretches apogee upward to 35,786 km altitude."),
            WorkedDerivationStep(id: "spc01_s3", stepNumber: 3, expression: "Delta v_2 = v_c2 - v_t2 = 3.075 - 1.618 = 1.457 km/s ; t = pi*sqrt(a_t^3/mu) = 5.264 h", narrative: "After 5.26 hours of coasting, apogee burn rounds the circle (total 3.855 km/s).")
        ],
        quantitativeResultSummary: "LEO-to-GEO Hohmann takes 2,398 m/s at perigee, a 5.26-hour half-ellipse coast, and 1,457 m/s at apogee (3,855 m/s total).",
        historicalBreakthroughNote: "German engineer Walter Hohmann published this two-tangent ellipse solution in his 1925 monograph 'Die Erreichbarkeit der Himmelskörper'—42 years before rockets routinely used it for Earth-Moon and Mars missions.",
        prerequisiteLessonIDs: ["ORB-03"],
        observatoryFieldTip: "Load the LEO-to-GEO preset and toggle Burn 2 off and on to see how missing the apogee kick plunges the trajectory right back to 400 km.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SPC-01",
                module: .spaceflightManeuvers,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why can't a rocket reach a circular Geostationary orbit with a single engine burn from Low Earth Orbit?",
                backAnchorExplanation: "Any Keplerian burn returns through its own ignition point after one orbit unless altered later. Burn 1 lifts only the opposite side to GEO; you must coast half an orbit and burn forward again at apogee to raise perigee to match.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.1,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "SPC-01",
                module: .spaceflightManeuvers,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A communications satellite reaches 35,786 km apogee moving at 1.62 km/s with eccentricity 0.723 and perigee stuck at 400 km. Which maneuver failed?",
                backAnchorExplanation: "Apogee circularization Burn 2 (+1,457 m/s prograde) failed to fire, leaving the satellite stranded on the elliptical Geostationary Transfer Orbit.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.3,
                dayOffset: 1.5
            ),
            RecallCardSeed(
                lessonID: "SPC-01",
                module: .spaceflightManeuvers,
                promptKind: .quantitativePrediction,
                frontQuestion: "For a Hohmann transfer from 400 km LEO (v = 7.67 km/s) to 35,786 km GEO (v = 3.07 km/s), roughly how long is the half-orbit coast time?",
                backAnchorExplanation: "Transfer semi-major axis a_t = 24,471 km gives period 10.53 hours; half an ellipse from perigee to apogee takes ~5.26 hours (5 hours 16 minutes).",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.0,
                dayOffset: 3.0
            ),
            RecallCardSeed(
                lessonID: "SPC-01",
                module: .spaceflightManeuvers,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why does firing forward at perigee affect the OPPOSITE side of the orbit most strongly instead of pushing you straight outward right away?",
                backAnchorExplanation: "A forward kick boosts tangential speed instantaneously without moving your position, turning your current radius into a sharper bend (perigee) that flings your trajectory wider across the far side 180° ahead.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.8,
                dayOffset: 5.0
            )
        ]
    )

    /// 【业务意图】：SPC-02 扩展解析与四张专属记忆卡片种子。
    public static let extSpc02: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SPC-02",
        workedProblemPrompt: "Determine the orbital period change and phase catchup rate per orbit for a -22 m/s retrograde phasing impulse at 420 km.",
        derivationSteps: [
            WorkedDerivationStep(id: "spc02_s1", stepNumber: 1, expression: "T_0 = 2*pi*sqrt(6,798.14^3 / 398,600.44) = 5,578.1 s (92.97 min)", narrative: "Baseline circular orbital period at 420 km ISS altitude."),
            WorkedDerivationStep(id: "spc02_s2", stepNumber: 2, expression: "Delta v = -22 m/s => a_new = 6,758.88 km (Delta a = -39.26 km)", narrative: "Opposite apside drops 78.5 km to 341.5 km altitude."),
            WorkedDerivationStep(id: "spc02_s3", stepNumber: 3, expression: "Delta T = (3/2)*(Delta a / a)*T_0 = -48.2 s/orbit  =>  +3.14°/orbit catchup", narrative: "Closing 5.0° phase lag takes ~1.59 orbits before firing +22 m/s match burn.")
        ],
        quantitativeResultSummary: "A gentle -22 m/s braking burn cuts orbital period by 48.2 s/lap, closing a 5° (~590 km) gap behind the ISS in under 2.5 hours.",
        historicalBreakthroughNote: "Gemini IV astronaut Jim McDivitt experienced this exact paradox firsthand in 1965—thrusting straight toward his spent Titan booster lifted his orbit and pulled him farther away until orbital phasing was mastered on Gemini VI.",
        prerequisiteLessonIDs: ["ORB-03", "SPC-01"],
        observatoryFieldTip: "Compare a +22 m/s and -22 m/s single-node maneuver in the workbench and watch the trailing spacecraft overtake along the inner blue ring.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SPC-02",
                module: .spaceflightManeuvers,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Use the racetrack lane analogy to explain why an astronaut must tap the brakes to catch a spacecraft ahead.",
                backAnchorExplanation: "Pressing the gas lifts you onto a wider outer orbital track with a slower lap time, dropping you further behind. Tapping the brakes drops you onto a tighter inner track whose shorter lap lets you overtake from underneath.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.2,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SPC-02",
                module: .spaceflightManeuvers,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "During station rendezvous, a chaser's period lengthens by +48.2 seconds and phase lag widens by 3.14° per orbit. What did the flight computer fire?",
                backAnchorExplanation: "It fired a +22 m/s prograde burn instead of a -22 m/s retrograde phasing burn, raising semi-major axis by +39 km instead of lowering it.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.7,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "SPC-02",
                module: .spaceflightManeuvers,
                promptKind: .quantitativePrediction,
                frontQuestion: "If an orbital perturbation raises semi-major axis by +1.0%, by roughly what percentage does the orbital period increase?",
                backAnchorExplanation: "Differentiating T ∝ a^(3/2) gives Delta T / T ≈ (3/2) · (Delta a / a) = +1.5% longer orbital period.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.0,
                dayOffset: 3.5
            ),
            RecallCardSeed(
                lessonID: "SPC-02",
                module: .spaceflightManeuvers,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why did Gemini IV fail when the pilot pointed directly at his target booster and fired thrusters toward it?",
                backAnchorExplanation: "Pointing directly at a target ahead applies a prograde boost, which raises apogee ahead and increases orbital period—curving the spacecraft up and backward away from the target!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.9,
                dayOffset: 5.5
            )
        ]
    )

    /// 【业务意图】：SPC-03 扩展解析与四张专属记忆卡片种子。
    public static let extSpc03: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SPC-03",
        workedProblemPrompt: "Verify quantitatively why a 3-burn bi-elliptic transfer peaking at 350,000 km beats direct Hohmann for r1 = 7,000 km to r2 = 105,000 km.",
        derivationSteps: [
            WorkedDerivationStep(id: "spc03_s1", stepNumber: 1, expression: "Direct Hohmann: Delta v_1 = 2,788 m/s, Delta v_2 = 1,260 m/s  =>  Total = 4,047 m/s", narrative: "Two-burn direct transfer between 15x radius ratio."),
            WorkedDerivationStep(id: "spc03_s2", stepNumber: 2, expression: "Bi-elliptic Burn 1 (to 350,000 km): 3,016 m/s ; Burn 2 (lift perigee): 514 m/s", narrative: "Out at 350,000 km, boosting perigee from 7,000 to 105,000 km costs just 514 m/s."),
            WorkedDerivationStep(id: "spc03_s3", stepNumber: 3, expression: "Bi-elliptic Burn 3 (brake at 105,000 km): 470 m/s  =>  Total = 4,000 m/s", narrative: "Bi-elliptic saves 47 m/s here and up to 91 m/s as intermediate apoapsis grows.")
        ],
        quantitativeResultSummary: "Above r2/r1 = 11.94, a three-burn bi-elliptic transfer out-performs direct Hohmann by lifting perigee slowly at distant apogee.",
        historicalBreakthroughNote: "Ary Sternfeld and later Theodore Edelbaum proved in the 1930s–1950s that Hohmann's two-impulse rule breaks down completely beyond radius ratio 11.9388.",
        prerequisiteLessonIDs: ["SPC-01"],
        observatoryFieldTip: "Compare the 15x preset against a 5x subcritical run in the Orbital Workbench to watch the fuel ledger switch sign across 11.94x.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SPC-03",
                module: .spaceflightManeuvers,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "In simple terms, why does overshooting far past a distant target orbit ever save fuel compared to going straight there?",
                backAnchorExplanation: "At huge radius ratios above 11.94x, adjusting your inner radius out at a super-distant, slow-moving apogee takes far less impulse than raising it at a closer, faster destination circle.",
                targetAudience: .curiousTeen,
                initialDifficulty: 5.8,
                dayOffset: 1.0
            ),
            RecallCardSeed(
                lessonID: "SPC-03",
                module: .spaceflightManeuvers,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A bi-elliptic trajectory from r1 = 7,000 km to r2 = 35,000 km demands 4,434 m/s instead of Hohmann's 3,621 m/s. Why did the optimizer lose fuel?",
                backAnchorExplanation: "The radius ratio r2/r1 = 5.0 lies well below the 11.94 threshold, so the extra energy spent overshooting and braking back exceeds the apogee savings.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.5,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "SPC-03",
                module: .spaceflightManeuvers,
                promptKind: .quantitativePrediction,
                frontQuestion: "What exact dimensionless outer-to-inner radius ratio marks the threshold where an optimal bi-elliptic transfer first beats Hohmann?",
                backAnchorExplanation: "Approximately 11.94 (11.9388) for large intermediate apoapsis; between 11.94 and 15.58, bi-elliptic beats Hohmann once the overshoot radius is large enough.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.4,
                dayOffset: 4.5
            ),
            RecallCardSeed(
                lessonID: "SPC-03",
                module: .spaceflightManeuvers,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why do satellite operators in LEO-to-GEO (ratio 6.22x) still use Hohmann transfers instead of bi-elliptic detours?",
                backAnchorExplanation: "First, 6.22x is far below 11.94x so bi-elliptic costs MORE fuel for pure coplanar LEO-to-GEO; second, bi-elliptic transfers take days or weeks instead of 5.26 hours (though high-inclination launches above ~39° sometimes use supersynchronous apogees to slash plane-change cost!).",
                targetAudience: .missionControlPeer,
                initialDifficulty: 6.0,
                dayOffset: 7.0
            )
        ]
    )

    /// 【业务意图】：SPC-04 扩展解析与四张专属记忆卡片种子。
    public static let extSpc04: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SPC-04",
        workedProblemPrompt: "Compare the specific energy change and final hyperbolic excess speed of a +1.50 km/s burn at perigee (10.42 km/s) vs. apogee (1.00 km/s).",
        derivationSteps: [
            WorkedDerivationStep(id: "spc04_s1", stepNumber: 1, expression: "Initial ellipse (6,700 × 70,000 km): E_0 = -5.197 MJ/kg", narrative: "Start with identical bound orbit and identical 1.50 km/s propellant budget."),
            WorkedDerivationStep(id: "spc04_s2", stepNumber: 2, expression: "Apogee burn (v_a = 1.00 km/s): Delta E = 1.00(1.50) + 0.5(1.50^2) = +2.62 MJ/kg => E = -2.58 MJ/kg", narrative: "Negative post-burn energy traps the spacecraft in an e = 0.75 ellipse."),
            WorkedDerivationStep(id: "spc04_s3", stepNumber: 3, expression: "Perigee burn (v_p = 10.42 km/s): Delta E = 10.42(1.50) + 1.125 = +16.76 MJ/kg => E = +11.56 MJ/kg (v_inf = 4.81 km/s)", narrative: "Firing at perigee yields 6.4x more energy and escapes cleanly at 4.81 km/s excess!")
        ],
        quantitativeResultSummary: "Firing +1.50 km/s at fast perigee yields +16.76 MJ/kg energy (escaping at 4.81 km/s) versus just +2.62 MJ/kg at slow apogee.",
        historicalBreakthroughNote: "Hermann Oberth first explained this kinetic leverage in 1929 in 'Wege zur Raumschiffahrt', demonstrating why Apollo fired its Trans-Lunar Injection low at 185 km perigee instead of climbing higher first.",
        prerequisiteLessonIDs: ["ORB-04", "SPC-01"],
        observatoryFieldTip: "Use the Oberth preset and switch the burn node epoch between 0° periapsis and 180° apoapsis to watch specific energy jump sixfold.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SPC-04",
                module: .spaceflightManeuvers,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "How can burning the exact same propellant deep near a planet yield far more escape energy without violating conservation of energy?",
                backAnchorExplanation: "Because kinetic energy scales as v², adding Delta v while moving fast multiplies v·Delta v—and physically, dumping the spent exhaust deep inside the gravity well leaves the exhaust with less energy, transferring that saved energy to the spacecraft.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.8,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "SPC-04",
                module: .spaceflightManeuvers,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An interplanetary stage delivers full 1.50 km/s delta-v on an eccentric parking orbit, yet post-burn telemetry reports -2.58 MJ/kg energy and no escape. Which burn trigger failed?",
                backAnchorExplanation: "Ignition fired near 180° apoapsis (1.0 km/s) instead of 0° periapsis (10.4 km/s), sacrificing 14.1 MJ/kg of Oberth energy leverage.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.9,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "SPC-04",
                module: .spaceflightManeuvers,
                promptKind: .quantitativePrediction,
                frontQuestion: "A probe flies past Jupiter at 60 km/s periapsis vs. 10 km/s far out. Approximately how much more energy does a tiny 0.5 km/s kick add at periapsis?",
                backAnchorExplanation: "Roughly v·Delta v = 60×0.5 = 30 MJ/kg vs 10×0.5 = 5 MJ/kg—about 6 times more kinetic energy per kilogram of propellant!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.7,
                dayOffset: 3.5
            ),
            RecallCardSeed(
                lessonID: "SPC-04",
                module: .spaceflightManeuvers,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why do engineers sometimes use a 'powered dive' close to the Sun (a solar Oberth maneuver) to reach interstellar speeds?",
                backAnchorExplanation: "Diving to within a few solar radii accelerates the probe past 200+ km/s; firing rockets there multiplies v·Delta v tremendously, sending the probe out of the Solar System many times faster than burning near Earth.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.3,
                dayOffset: 6.0
            )
        ]
    )

    /// 【业务意图】：SPC-05 扩展解析与四张专属记忆卡片种子。
    public static let extSpc05: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SPC-05",
        workedProblemPrompt: "Calculate the 28.5° plane-change fuel cost in 400 km LEO versus at GTO apogee (42,164 km), and with combined circularization.",
        derivationSteps: [
            WorkedDerivationStep(id: "spc05_s1", stepNumber: 1, expression: "LEO (7.669 km/s): Delta v = 2 * 7.669 * sin(14.25°) = 3,776 m/s", narrative: "Pure plane change at low orbital velocity wipes out mission mass ratio."),
            WorkedDerivationStep(id: "spc05_s2", stepNumber: 2, expression: "GTO apogee (1.618 km/s): Pure plane Delta v = 2 * 1.618 * sin(14.25°) = 796 m/s", narrative: "Slow speed at 35,786 km altitude cuts pure turn cost by 79%."),
            WorkedDerivationStep(id: "spc05_s3", stepNumber: 3, expression: "Combined Burn 2: sqrt(3.075² + 1.618² - 2*3.075*1.618*cos 28.5°) = 1,824 m/s", narrative: "Combining circularization + turn adds just +367 m/s above coplanar Burn 2 (1,457 m/s)!")
        ],
        quantitativeResultSummary: "Combining a 28.5° inclination change with apogee circularization costs just +367 m/s extra instead of 3,776 m/s down in LEO.",
        historicalBreakthroughNote: "Because launch sites near 0° latitude (like ESA's Kourou at 5.2°N or Sea Launch at 0°) avoid nearly all plane-change taxes, they can lift substantially heavier GEO satellites on the same rocket than high-latitude sites.",
        prerequisiteLessonIDs: ["SPC-01"],
        observatoryFieldTip: "Drag the normal delta-v slider on a burn node placed at periapsis vs. apoapsis while keeping inclination shift locked at 28.5°.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SPC-05",
                module: .spaceflightManeuvers,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why is tilting an orbit's plane brutal in Low Earth Orbit yet remarkably cheap out at Geostationary apogee?",
                backAnchorExplanation: "Changing orbital tilt requires rotating your velocity vector by Delta i, which costs 2·v·sin(Delta i/2)—directly proportional to your speed. Low orbits move ~5x faster than GTO apogee, so turning there burns ~5x more fuel.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.5,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "SPC-05",
                module: .spaceflightManeuvers,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A Kennedy Space Center GEO mission tries to level inclination to 0° before leaving LEO, draining 3,776 m/s and stalling mid-flight. What scheduling fix rescues it?",
                backAnchorExplanation: "Defer the 28.5° plane change to GTO apogee (1.62 km/s) and combine it vectorially with the apogee circularization burn, cutting plane-change overhead to just ~367 m/s above coplanar transfer.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.0,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "SPC-05",
                module: .spaceflightManeuvers,
                promptKind: .quantitativePrediction,
                frontQuestion: "What is the exact Delta v to execute a 60° pure inclination change on a 3.0 km/s circular orbit (sin 30° = 0.5)?",
                backAnchorExplanation: "Delta v = 2 · v · sin(60°/2) = 2 · 3.0 · 0.5 = 3.0 km/s—turning 60° costs 100% of your orbital speed!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.3,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "SPC-05",
                module: .spaceflightManeuvers,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why does combining a plane change and speed boost into ONE diagonal burn save fuel over executing them as two separate perpendicular burns?",
                backAnchorExplanation: "By the triangle inequality (vector addition), firing along the hypotenuse sqrt(Delta v_prograde² + Delta v_normal²) is strictly shorter than firing along both legs separately!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.3,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：SPC-06 扩展解析与四张专属记忆卡片种子。
    public static let extSpc06: LessonStudyExtension = LessonStudyExtension(
        lessonID: "SPC-06",
        workedProblemPrompt: "Contrast an SSTO rocket with 24% structural dry fraction against a two-stage launcher delivering a 4,500 kg payload to LEO (9,400 m/s budget).",
        derivationSteps: [
            WorkedDerivationStep(id: "spc06_s1", stepNumber: 1, expression: "SSTO (dry 24%, v_e = 3,334 m/s): max m0/mf = 1/0.24 = 4.17 => Delta v = 4,758 m/s", narrative: "Even carrying zero payload, SSTO stalls halfway to orbit."),
            WorkedDerivationStep(id: "spc06_s2", stepNumber: 2, expression: "Two-stage (7% tank dry fractions, Stage 2 Isp = 388 s): Delta v_1 + Delta v_2 = 9,384+ m/s", narrative: "Dropping Stage 1 empty tank structure unlocks high mass ratio for Stage 2."),
            WorkedDerivationStep(id: "spc06_s3", stepNumber: 3, expression: "Jupiter flyby (V_J = 13.07 km/s): max speed boost approaches 2*V_J*sin(delta/2)", narrative: "Elastic gravitational deflection steals orbital momentum from Jupiter's 1.9e27 kg mass.")
        ],
        quantitativeResultSummary: "Multi-stage shedding defeats the logarithmic mass wall to reach 9.4+ km/s, while planetary flybys harvest up to ~2*V_planet in deep space.",
        historicalBreakthroughNote: "In 1903 Konstantin Tsiolkovsky published his rocket equation and proposed multi-stage 'rocket trains', while Michael Minovitch and Gary Flandro unlocked the 1977 Voyager Grand Tour using planetary gravity-assist mathematics.",
        prerequisiteLessonIDs: ["ORB-04", "SPC-04"],
        observatoryFieldTip: "Adjust Stage 1 dry mass fraction and payload mass in the Rocket Budget inspector to see how 100 kg of upper-stage weight requires tons of first-stage fuel.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "SPC-06",
                module: .spaceflightManeuvers,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Explain why dropping empty rocket boosters mid-flight is essential even in airless space, and how gravity slingshots cheat that fuel equation.",
                backAnchorExplanation: "Rockets waste most propellant accelerating their own unburned fuel and heavy tanks, so dropping empty stages keeps upper stages nimble. Out in deep space, flying past a moving planet lets a probe bounce off its moving gravity well and steal orbital speed.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.7,
                dayOffset: 1.0
            ),
            RecallCardSeed(
                lessonID: "SPC-06",
                module: .spaceflightManeuvers,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An orbital launch vehicle with Isp = 340 s caps out at 4,758 m/s ideal delta-v with zero payload due to a 24% structural dry ratio. What architectural rule did it break?",
                backAnchorExplanation: "It omitted staging, forcing the engine to accelerate all 24% empty tank mass up to orbit where Tsiolkovsky's logarithm caps mass ratio at 4.17.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.1,
                dayOffset: 3.0
            ),
            RecallCardSeed(
                lessonID: "SPC-06",
                module: .spaceflightManeuvers,
                promptKind: .quantitativePrediction,
                frontQuestion: "If a single-stage rocket achieves mass ratio m0/mf = e (2.718) with exhaust speed 3,000 m/s, what ideal delta-v does it produce? What if you square mass ratio to e² (7.39)?",
                backAnchorExplanation: "At e, Delta v = 3,000·ln(e) = 3,000 m/s. Squaring mass ratio to 7.39 only DOUBLES delta-v to 6,000 m/s—showing the tyranny of the logarithm!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.0,
                dayOffset: 5.0
            ),
            RecallCardSeed(
                lessonID: "SPC-06",
                module: .spaceflightManeuvers,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "During a Jupiter gravity assist that accelerates Voyager outward by +10 km/s, where does that huge kinetic energy physically come from?",
                backAnchorExplanation: "From Jupiter's orbital motion around the Sun! As Voyager bends behind Jupiter, its pull tugs backward on Jupiter, slowing Jupiter's solar orbit by an imperceptible ~10⁻²⁴ m/s while preserving total Sun-planet-probe momentum.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.4,
                dayOffset: 7.0
            )
        ]
    )

    /// 【业务意图】：模块二全部六节学习扩展集合。
    public static let studyExtensions: [LessonStudyExtension] = [
        extSpc01, extSpc02, extSpc03, extSpc04, extSpc05, extSpc06
    ]
}
