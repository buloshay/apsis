import Foundation

/// 【职责说明】：提供模块一《开普勒定律、能量与圆锥曲线轨道》（ORB-01 ~ ORB-06）全部六节费曼课程、数值推导扩展与主动回忆卡片种子。
/// 【设计模式】：静态嵌入式课程目录模块（Embedded Curriculum Module）。
/// 【设计原则】：遵循单一职责原则(SRP)与纯数据零外部依赖规范。
public enum Module1KeplerianOrbitsCurriculum {
    /// 【业务意图】：ORB-01 课程定义——揭示轨道航天器持续自由落体却不断错过地球曲率的物理机理。
    /// 【边界条件】：所有参数与 NASA/WGS-84 近地低轨标称基准保持一致。
    /// 【副作用说明】：纯静态只读常量。
    public static let orb01: FeynmanLesson = FeynmanLesson(
        id: "ORB-01",
        module: .keplerianOrbits,
        orderInModule: 1,
        title: "Why Orbiters Are Falling & Missing",
        coreQuestion: "If Earth still pulls on the International Space Station with 88% of surface gravity, why doesn't it fall straight down and crash?",
        feynmanHook: "Picture Isaac Newton firing a cannon from a tall mountaintop. Fire softly and the ball drops into the valley; fire sideways at 7.66 km/s at 420 km altitude and Earth curves away 5 meters for every 8 kilometers you travel—so you fall forever and keep missing the ground.",
        keyEquationDisplay: "v_circ = sqrt(mu / r) ≈ 7.66 km/s at 420 km",
        intuitionBet: IntuitionBetPrompt(
            question: "Suppose we magically switch off the Space Station's maneuvering thrusters forever while leaving it at 420 km altitude moving sideways at 7.66 km/s. What happens next?",
            scenarioContext: "At 420 km above Earth's surface, local gravity is 8.63 m/s² (88% of sea-level gravity), and atmospheric drag is tiny over a single orbit.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "It slowly sinks straight toward Earth because engines stopped pushing it up",
                    rationale: "Confuses orbital flight with airplanes that need continuous thrust to generate lift.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "impetus_engine_sustained"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "It hovers in place because Earth's gravity ends above the atmosphere",
                    rationale: "Assumes the Karman line marks the edge of gravity rather than the edge of thick air.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "space_zero_gravity_vacuum"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "It keeps falling toward Earth while its sideways speed curves its path around the globe",
                    rationale: "Free-fall acceleration bends the straight inertial tangent into a closed circular path matching Earth's curvature.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Earth's spinning magnetic field buoys it up like a spinning top",
                    rationale: "Attributes orbital motion to electromagnetism rather than universal gravitation.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "earth_spin_levitation"
                )
            ],
            revealExplanation: "Orbiting is not escaping gravity—it is falling sideways fast enough to miss Earth continuously. Gravity supplies the exact inward bend v²/r = 8.63 m/s² needed to curve a straight 7.66 km/s trajectory into a closed ring around our curved planet."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "iss_circular_freefall",
            initialParameters: [
                "centralRadiusKm": 6378.137,
                "altitudeKm": 420.0,
                "eccentricity": 0.0006,
                "tangentialVelocityKmPerSec": 7.657,
                "muKm3PerS2": 398600.4418
            ],
            verificationGoalDescription: "Trim tangential speed at 420 km altitude until eccentricity stays below 0.05 without intersecting Earth's radius.",
            verificationKind: .orbitalEccentricityRange(min: 0.0, max: 0.05)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_orb01_low_tangential_velocity",
            title: "Suborbital Cannonball Crash",
            brokenSubsystemDescription: "A launch upper stage deployed a payload at 420 km altitude, yet telemetry predicts ocean impact less than 25 minutes after engine cutoff.",
            brokenParameterKey: "tangentialVelocityKmPerSec",
            injectedValue: 5.80,
            nominalValue: 7.66,
            clues: [
                FaultProbeClue(
                    id: "orb01_clue_speed",
                    telemetryKey: "Insertion Speed",
                    observedReading: "5.80 km/s",
                    expectedReading: "7.66 km/s",
                    clueHint: "Sideways kinetic momentum falls 1.86 km/s short of circular curvature."
                ),
                FaultProbeClue(
                    id: "orb01_clue_periapsis",
                    telemetryKey: "Predicted Periapsis Altitude",
                    observedReading: "-3,644 km (Subsurface)",
                    expectedReading: "+416 km",
                    clueHint: "The trajectory ellipse intersects Earth's solid interior before completing half a turn."
                ),
                FaultProbeClue(
                    id: "orb01_clue_ecc",
                    telemetryKey: "Eccentricity",
                    observedReading: "0.426",
                    expectedReading: "0.001",
                    clueHint: "Low tangential velocity turns deployment point into a high apoapsis above a crashing perigee."
                )
            ],
            candidateFixes: [
                "Boost tangential deployment speed to 7.66 km/s so gravitational bending matches Earth's curvature",
                "Rotate the spacecraft nose downward to burn radially away from Earth's surface",
                "Vent propellant sideways to reduce spacecraft mass below 500 kg",
                "Double the orbital inclination to 90 degrees over the poles"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "At 420 km altitude, gravity always pulls inward at 8.63 m/s². Moving at only 5.80 km/s curves the path tighter than Earth's 6,378 km radius, driving periapsis 3,644 km below the surface. Restoring tangential velocity to 7.66 km/s widens the turn radius to match the orbit."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["gravity", "pulls", "pull", "attract"],
                ["fall", "falls", "falling", "drop", "drops"],
                ["sideways", "forward", "tangential", "horizontal", "across"],
                ["curve", "curves", "curvature", "round", "bend", "bends"],
                ["miss", "misses", "missing", "surface", "ground"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["centripetal force", "centrifugal force", "geodesic", "ballistic coefficient"],
            circularEchoRoots: ["orbiting", "circularity"],
            anchorQuantities: ["7.66", "420 km", "5 meters", "8 km", "88%"],
            minimumWordCount: 40,
            maximumWordCount: 165,
            modelMasterAnswer: "A satellite in orbit is not floating outside gravity, because Earth still pulls it inward at 88% of surface strength at 420 km altitude. What keeps it up is huge sideways speed, around 7.66 km/s. While gravity makes the craft fall about 5 meters toward the ground every second, that forward speed carries it nearly 8 km sideways across the sky. Because our planet is round, the ground curves downward by the exact same 5 meters over that distance, so the satellite keeps falling and missing Earth forever.",
            passingThresholdScore: 70.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 7
    )

    /// 【业务意图】：ORB-02 课程定义——以角动量守恒解释开普勒第二定律（等面积定律）。
    /// 【边界条件】：使用莫尔尼亚大椭圆轨道基准进行远近拱点速度比校验。
    /// 【副作用说明】：纯静态只读常量。
    public static let orb02: FeynmanLesson = FeynmanLesson(
        id: "ORB-02",
        module: .keplerianOrbits,
        orderInModule: 2,
        title: "Kepler's 2nd Law: Equal Areas in Equal Times",
        coreQuestion: "Why does an eccentric comet whip past the Sun at blazing speed near perihelion yet crawl almost motionless far out at aphelion?",
        feynmanHook: "Watch a spinning figure skater pull her outstretched arms tightly into her chest. Nobody pushes her sideways, yet shrinking her radius forces her spin speed up so her total rotational twist stays locked—and a planet's line to the Sun sweeps identical pie wedges every second.",
        keyEquationDisplay: "h = r × v = const  =>  dA / dt = h / 2",
        intuitionBet: IntuitionBetPrompt(
            question: "On a stretched Molniya orbit with eccentricity 0.72, a satellite sweeps out a triangular wedge of sky area in 10 minutes near Earth. How big an area does it sweep in 10 minutes out at its far apogee?",
            scenarioContext: "Central gravity points strictly toward Earth's center of mass throughout the entire elliptical orbit.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "A much larger area at apogee because the radius arm r is over 6× longer",
                    rationale: "Forgets that tangential speed shrinks inversely with distance at apsides.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "long_arm_larger_area"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "A smaller area at apogee because gravity gets too weak to pull the craft quickly",
                    rationale: "Assumes slower orbital speed also reduces the swept sector area.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "slow_speed_smaller_area"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "The exact same area because radial gravity exerts zero sideways twist",
                    rationale: "Zero torque locks specific angular momentum h = 2(dA/dt) everywhere along the ellipse.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Zero change in speed occurs; ellipses only look faster from Earth's viewpoint",
                    rationale: "Treats orbital speed as constant instead of exchanging height and speed.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "constant_orbital_speed"
                )
            ],
            revealExplanation: "Because gravity pulls straight along the line joining satellite and Earth, it never twists the orbit sideways. That zero-torque pull preserves h = r * v_perp, meaning the area swept per second (h/2) is strictly identical at perigee, apogee, and every point between."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "molniya_equal_areas",
            initialParameters: [
                "semiMajorAxisKm": 26560.0,
                "eccentricity": 0.72,
                "inclinationDeg": 63.4,
                "periapsisKm": 7436.8,
                "apoapsisKm": 45683.2
            ],
            verificationGoalDescription: "Shape an eccentric orbit whose periapsis speed exceeds apoapsis speed by at least 3.5x and inspect equal-time sector areas.",
            verificationKind: .orbitalSpeedRatio(minPeriapsisToApoapsisRatio: 3.5)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_orb02_non_central_perturbation",
            title: "Precessing Non-Keplerian Sector Drift",
            brokenSubsystemDescription: "Navigators reviewing an eccentric orbit integrator notice successive equal-time area wedges drifting wider while the ellipse rotates into an open rosette.",
            brokenParameterKey: "radialForceExponent",
            injectedValue: 2.35,
            nominalValue: 2.00,
            clues: [
                FaultProbeClue(
                    id: "orb02_clue_ratio",
                    telemetryKey: "Apoapsis / Periapsis Area Rate",
                    observedReading: "1.142 : 1.000",
                    expectedReading: "1.000 : 1.000",
                    clueHint: "Non-Keplerian tangential thrust or numerical drift is violating area conservation."
                ),
                FaultProbeClue(
                    id: "orb02_clue_h",
                    telemetryKey: "Specific Angular Momentum Drift",
                    observedReading: "6.4% per orbit",
                    expectedReading: "< 0.001% per orbit",
                    clueHint: "True central inverse-square gravity preserves angular momentum vector h strictly constant."
                ),
                FaultProbeClue(
                    id: "orb02_clue_closure",
                    telemetryKey: "Apsidal Precession",
                    observedReading: "+18.4° / rev",
                    expectedReading: "0.0° / rev",
                    clueHint: "An inverse-square exponent differing from 2.00 breaks closed Bertrand ellipses."
                )
            ],
            candidateFixes: [
                "Restore pure inverse-square gravity exponent 2.00 and switch to symplectic integration",
                "Increase orbital semi-major axis until eccentricity drops below zero",
                "Disable velocity vector visualization in the HUD overlay",
                "Flip the sign of radial gravitational attraction at apoapsis"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Only a pure central force preserves angular momentum h and equal-area sweeps, and only an inverse-square force (exponent 2.00) closes every bound trajectory into a stationary ellipse. Restoring exponent 2.00 with a symplectic integrator eliminates sector drift."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["gravity", "pull", "pulls", "center", "toward"],
                ["straight", "twist", "sideways", "torque", "inward"],
                ["closer", "close", "near", "radius", "short", "shorter"],
                ["faster", "fast", "speed", "speeds", "quick"],
                ["area", "areas", "wedge", "wedges", "equal", "same"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["conservation of angular momentum", "periapsis", "apoapsis", "Bertrand theorem", "Keplerian manifold"],
            circularEchoRoots: ["kepler", "areas"],
            anchorQuantities: ["equal", "same", "6x", "0.72", "two"],
            minimumWordCount: 42,
            maximumWordCount: 170,
            modelMasterAnswer: "Gravity always pulls straight toward the center of the Sun or planet, so it never gives an orbiting body any sideways twist. Because nothing twists its spin around the center, its sideways speed must speed up whenever its distance gets closer, just like a spinning skater pulling her arms inward. Out far away the long radius sweeps a skinny long triangle slowly, whereas up close the short radius sweeps a fat wide triangle quickly. Therefore every equal tick of the clock carves out the exact same wedge area.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：ORB-03 课程定义——用活力公式与位力关系剖析为何高轨道总能量更高而速度更慢。
    /// 【边界条件】：覆盖 ISS (7.66 km/s)、GPS (3.87 km/s) 与 GEO (3.07 km/s) 实测轨道数据。
    /// 【副作用说明】：纯静态只读常量。
    public static let orb03: FeynmanLesson = FeynmanLesson(
        id: "ORB-03",
        module: .keplerianOrbits,
        orderInModule: 3,
        title: "Vis-Viva & Why Higher Means Slower",
        coreQuestion: "If boosting a satellite from ISS altitude to Geostationary Orbit costs enormous rocket energy, why does the GEO satellite travel at just 3.07 km/s instead of 7.66 km/s?",
        feynmanHook: "Climbing out of a steep canyon trades pocket cash (kinetic speed) for elevation savings (potential energy). Even after a rocket deposits huge new energy into your account, gravity's canyon wall takes DOUBLE that drop in altitude debt—leaving less speed in your pocket.",
        keyEquationDisplay: "v^2 = mu * (2/r - 1/a) ; varepsilon = -mu / (2a)",
        intuitionBet: IntuitionBetPrompt(
            question: "Compare a 420 km ISS satellite (7.66 km/s) against a 35,786 km Geostationary satellite (3.07 km/s). Which one holds MORE total mechanical energy per kilogram?",
            scenarioContext: "Total specific mechanical energy is kinetic energy (v²/2) plus gravitational potential energy (-mu/r), where zero energy sits at infinite distance.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "The ISS holds more total energy because 7.66 km/s means over 6× higher kinetic energy",
                    rationale: "Ignores the massive negative gravitational potential energy well deep near Earth.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "higher_orbit_lower_energy"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Both orbits have identical total energy since gravity cancels speed changes",
                    rationale: "Assumes circular orbits all share one constant energy level.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "altitude_speed_independence"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "GEO holds far more total energy (-4.73 vs -29.32 MJ/kg), even though it moves slower",
                    rationale: "Climbing out of the gravity well raises potential energy by +49.18 MJ/kg while speed drops by half that energy (-24.59 MJ/kg).",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Thin air drags LEO satellites into speeding up automatically",
                    rationale: "Actually atmospheric drag drains energy, causing orbital decay into lower, faster circles.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "drag_accelerates"
                )
            ],
            revealExplanation: "Bound orbits live inside a negative energy well (-mu/2a). Raising a satellite from 420 km (-29.32 MJ/kg) to 35,786 km (-4.73 MJ/kg) adds +24.59 MJ/kg of net energy! Yet potential energy climbed by +49.18 MJ/kg, forcing kinetic energy down from 29.32 to 4.73 MJ/kg (3.07 km/s)."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "leo_meo_geo_visviva",
            initialParameters: [
                "semiMajorAxisKm": 42164.17,
                "eccentricity": 0.0002,
                "altitudeKm": 35786.0,
                "circularSpeedKmPerSec": 3.075,
                "specificEnergyMJPerKg": -4.727
            ],
            verificationGoalDescription: "Climb from LEO to Geostationary altitude (35,786 ± 750 km) and verify circular speed falling to ~3.07 km/s as specific energy rises toward zero.",
            verificationKind: .transferTargetAltitude(targetApoapsisKm: 35786.0, toleranceKm: 750.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_orb03_sign_error_visviva",
            title: "Inverted Energy Sign Telemetry",
            brokenSubsystemDescription: "A flight dynamics dashboard displays a Geostationary relay hovering calmly over one meridian, yet its speed calculator screams 10.11 km/s and positive specific energy.",
            brokenParameterKey: "specificEnergySign",
            injectedValue: 1.0,
            nominalValue: -1.0,
            clues: [
                FaultProbeClue(
                    id: "orb03_clue_speed",
                    telemetryKey: "Calculated GEO Speed",
                    observedReading: "10.11 km/s",
                    expectedReading: "3.07 km/s",
                    clueHint: "Adding +1/a instead of subtracting -1/a inside vis-viva inflates speed past escape!"
                ),
                FaultProbeClue(
                    id: "orb03_clue_energy",
                    telemetryKey: "Specific Orbital Energy",
                    observedReading: "+4.73 MJ/kg",
                    expectedReading: "-4.73 MJ/kg",
                    clueHint: "A bound closed ellipse must strictly carry negative specific energy."
                ),
                FaultProbeClue(
                    id: "orb03_clue_period",
                    telemetryKey: "Measured Orbital Period",
                    observedReading: "23h 56m 04s",
                    expectedReading: "23h 56m 04s",
                    clueHint: "Observed sidereal period matches a true 42,164 km radius; only the energy equation sign is flipped."
                )
            ],
            candidateFixes: [
                "Restore negative bound-orbit sign (-1/a) in vis-viva: v = sqrt(mu * (2/r - 1/a))",
                "Increase Earth's gravitational constant mu by a factor of ten",
                "Lower GEO altitude to 420 km to match the 10.11 km/s readout",
                "Switch orbital integrator from RK4 to Euler forward steps"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "In any closed elliptical orbit, specific energy is negative (-mu / 2a), which produces the minus sign inside vis-viva v² = mu(2/r - 1/a). Flipping -1/a to +1/a falsely treats the GEO satellite as an unbound hyperbola instead of a bound 3.07 km/s circle."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["climb", "lift", "higher", "height", "up"],
                ["potential", "well", "gravity", "deep", "cost", "debt"],
                ["kinetic", "speed", "slower", "slow", "drops"],
                ["total", "energy", "more", "higher", "less negative"],
                ["twice", "double", "trade", "exchange", "converts"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["vis-viva", "specific orbital energy", "virial theorem", "semi-major axis"],
            circularEchoRoots: ["higher", "slower"],
            anchorQuantities: ["3.07", "7.66", "35,786", "twice", "negative"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "Climbing to a higher orbit costs huge rocket fuel because you are lifting the satellite up out of Earth's deep gravity well. As you climb higher, most of the new energy you paid goes into gravitational height potential, so the total energy becomes higher—less negative—than down low. Because lifting out of the well costs twice as much height energy as the extra energy you added, your kinetic motion drops to pay the rest of the bill. Therefore, a 35,786 km satellite holds more total energy yet cruises at 3.07 km/s instead of 7.66 km/s.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 9
    )

    /// 【业务意图】：ORB-04 课程定义——阐释抛物线逃逸门槛 e=1、零比能与 sqrt(2) 普适比例律。
    /// 【边界条件】：验证任意质量探测器的逃逸速度恒等于当地圆轨速度的 1.4142 倍。
    /// 【副作用说明】：纯静态只读常量。
    public static let orb04: FeynmanLesson = FeynmanLesson(
        id: "ORB-04",
        module: .keplerianOrbits,
        orderInModule: 4,
        title: "Escape Velocity (e = 1) & Zero Energy",
        coreQuestion: "Why is escape velocity from any altitude always sqrt(2) (about 1.414x) the circular orbital speed there—whether you launch a tiny CubeSat or a 3,000-ton rocket?",
        feynmanHook: "Think of gravity as a bottomless pit whose walls flatten out smoothly as you climb away. Moving in a circle pays off exactly half your depth debt; simply doubling your kinetic energy—boosting speed by sqrt(2)—wipes the rest of your debt to zero so you coast away forever.",
        keyEquationDisplay: "v_esc = sqrt(2 * mu / r) = sqrt(2) * v_circ  (e = 1, E = 0)",
        intuitionBet: IntuitionBetPrompt(
            question: "A 1-kg micro-probe and a 10,000-kg interplanetary flagship both coast unpowered past 400 km altitude (where circular speed is 7.67 km/s). What initial speed does each need to escape Earth completely?",
            scenarioContext: "Assume engines shut off instantly after the kick and atmospheric drag above 400 km is negligible.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Both escape at 10.85 km/s (sqrt(2) × 7.67 km/s) because spacecraft mass cancels out",
                    rationale: "Both kinetic energy (1/2 m v²) and gravity well depth (-G M m / r) scale linearly with spacecraft mass m.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "The 10,000-kg ship needs a much higher speed because Earth pulls it 10,000× harder",
                    rationale: "Forgets that larger mass also stores 10,000× more kinetic inertia at the same velocity.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "mass_dependent_escape"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Both need 15.34 km/s (double circular speed) to break free",
                    rationale: "Doubles speed instead of doubling kinetic energy v².",
                    isCorrectHypothesis: false,
                    misconceptionTag: "double_speed_escape"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "No unpowered coast can ever escape; engines must keep firing until gravity is zero",
                    rationale: "Overlooks that 1/r² gravity drops rapidly enough that finite energy reaches infinity.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "continuous_thrust_escape"
                )
            ],
            revealExplanation: "In a circular orbit, kinetic energy equals +mu/(2r) and potential energy equals -mu/r, summing to -mu/(2r). Doubling kinetic energy—which only requires multiplying speed by sqrt(2) ≈ 1.414—raises total specific energy to exactly zero (e = 1), regardless of mass."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "escape_parabolic_threshold",
            initialParameters: [
                "altitudeKm": 400.0,
                "circularSpeedKmPerSec": 7.669,
                "escapeSpeedKmPerSec": 10.845,
                "eccentricity": 1.005,
                "specificEnergyMJPerKg": 0.25
            ],
            verificationGoalDescription: "Fire a prograde escape burn from 400 km LEO until orbital eccentricity crosses e = 1.00 and trajectory turns open.",
            verificationKind: .orbitalEccentricityRange(min: 1.00, max: 1.65)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_orb04_underpowered_tli",
            title: "Trapped Bailout Ellipse",
            brokenSubsystemDescription: "Mission control expected an interplanetary probe at 400 km altitude to reach escape conditions (e >= 1.0), yet deep-space tracking shows it slowing and falling back toward Earth.",
            brokenParameterKey: "escapeVelocityMultiplier",
            injectedValue: 1.32,
            nominalValue: 1.4142,
            clues: [
                FaultProbeClue(
                    id: "orb04_clue_vel",
                    telemetryKey: "Burnout Velocity at 400 km",
                    observedReading: "10.12 km/s",
                    expectedReading: ">= 10.85 km/s",
                    clueHint: "Speed reached only 1.32× circular velocity, short of the sqrt(2) threshold."
                ),
                FaultProbeClue(
                    id: "orb04_clue_energy",
                    telemetryKey: "Specific Mechanical Energy",
                    observedReading: "-7.60 MJ/kg",
                    expectedReading: ">= 0.00 MJ/kg",
                    clueHint: "Negative specific energy traps the probe on a long 52,448 km major-axis ellipse."
                ),
                FaultProbeClue(
                    id: "orb04_clue_ecc",
                    telemetryKey: "Measured Eccentricity",
                    observedReading: "0.742",
                    expectedReading: "1.000",
                    clueHint: "Eccentricity remains below 1.0, guaranteeing an eventual return to perigee."
                )
            ],
            candidateFixes: [
                "Increase prograde burn by +0.73 km/s to reach 10.85 km/s (sqrt(2) × v_circ) and zero specific energy",
                "Jettison scientific instruments so lower spacecraft mass lowers escape velocity",
                "Wait until apoapsis and fire a 0.2 km/s radial burn toward Earth",
                "Switch telemetry display from meters per second to AU per year"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Shedding payload mass never changes escape speed because gravitational potential and kinetic energy both scale linearly with mass. Missing escape by 0.73 km/s leaves -7.60 MJ/kg of binding energy, trapping the craft in an e = 0.742 ellipse until velocity hits sqrt(2) × 7.67 = 10.85 km/s."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["1.414", "sqrt", "square root", "41%", "double", "twice"],
                ["energy", "zero", "break even", "cancel", "debt"],
                ["mass", "weight", "heavy", "light", "cancels"],
                ["weaker", "shrinks", "fades", "infinity", "forever", "never"],
                ["coast", "unpowered", "engine", "shut off", "free"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["parabolic trajectory", "hyperbolic excess velocity", "specific orbital energy", "escape asymptote"],
            circularEchoRoots: ["escaping", "escape"],
            anchorQuantities: ["1.414", "10.85", "7.67", "zero", "double"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "Gravity fades as you climb farther away, so escaping Earth never requires infinite speed—just enough kinetic energy to reach zero total energy. Down in a circular orbit at 7.67 km/s, your motion energy already balances half the depth of the gravity well. Because kinetic energy grows with speed squared, boosting speed by the square root of 2—about 1.414 times, to 10.85 km/s—doubles your motion energy and clears the entire depth debt to zero. Since both weight and inertia grow together with mass, any heavy or light probe coasts away forever at that exact same speed.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：ORB-05 课程定义——纠正太空失重误区，阐明空间站内飘浮源于共加速自由落体而非零重力。
    /// 【边界条件】：实测 420 km 处重力加速度 8.63 m/s²（地面重力的 88%）。
    /// 【副作用说明】：纯静态只读常量。
    public static let orb05: FeynmanLesson = FeynmanLesson(
        id: "ORB-05",
        module: .keplerianOrbits,
        orderInModule: 5,
        title: "Why ISS Astronauts Float (Free-Fall, Not Zero-G)",
        coreQuestion: "If Earth's gravity at the Space Station's altitude is still 88% as strong as right here on the ground, why do astronauts and water drops float effortlessly inside?",
        feynmanHook: "Step onto a bathroom scale inside a skyscraper elevator and imagine the cable snapping. You, the cabin walls, and the scale all plummet at the exact same downward acceleration, so your feet stop pressing the scale and it reads zero—even though gravity is pulling you hard the whole time.",
        keyEquationDisplay: "g(420 km) = mu_E / (R_E + 420 km)^2 = 8.63 m/s^2 (88% of g_0)",
        intuitionBet: IntuitionBetPrompt(
            question: "An astronaut inside the ISS at 420 km releases a metal wrench in midair. Why does the wrench hover motionless right in front of her nose?",
            scenarioContext: "Local gravitational field strength at 420 km is 8.63 m/s², while the station travels sideways at 7.66 km/s.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Above the 100 km Karman line, Earth's gravitational pull drops essentially to zero",
                    rationale: "Confuses vacuum altitude with vanishing gravity; gravity decays slowly as 1/r².",
                    isCorrectHypothesis: false,
                    misconceptionTag: "karman_line_zero_g"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Cabin air pressure and life-support fans keep objects suspended weightlessly",
                    rationale: "Even inside a vacuum chamber falling in orbit, the wrench still floats identically.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "cabin_pressure_buoyancy"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Wrench, astronaut, and station walls all fall toward Earth together at 8.63 m/s²",
                    rationale: "Weightlessness is absence of floor support force during shared free-fall, not absence of gravity.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "The station rotates gently to cancel Earth's downward gravity field inside",
                    rationale: "Rotation produces small outward pseudo-acceleration rather than canceling gravity.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "station_spin_antigravity"
                )
            ],
            revealExplanation: "True weightlessness inside the ISS has nothing to do with leaving gravity behind—88% of surface gravity is actively bending both station and astronaut around Earth at 8.63 m/s². Because the cabin accelerates downward at the exact same rate as the astronaut, the floor never pushes back."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "iss_microgravity_freefall",
            initialParameters: [
                "altitudeKm": 420.0,
                "localGravityMPerS2": 8.625,
                "surfaceGravityFraction": 0.880,
                "orbitalSpeedKmPerSec": 7.657,
                "eccentricity": 0.0006
            ],
            verificationGoalDescription: "Observe ISS acceleration vectors across at least two orbital quarters to verify ~8.63 m/s² inward gravity bending both crew and station together.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_orb05_fictitious_zero_g_sensor",
            title: "Misinterpreted Accelerometer Zero-G Readout",
            brokenSubsystemDescription: "A student telemetry display labels Earth's gravitational field at the ISS as 0.00 m/s² because an onboard internal accelerometer reads zero.",
            brokenParameterKey: "localGravityMPerS2",
            injectedValue: 0.00,
            nominalValue: 8.63,
            clues: [
                FaultProbeClue(
                    id: "orb05_clue_accel",
                    telemetryKey: "Cabin IMU Proper Acceleration",
                    observedReading: "0.00 m/s²",
                    expectedReading: "0.00 m/s² (contact force only)",
                    clueHint: "An internal spring accelerometer only measures non-gravitational floor push, not gravity itself!"
                ),
                FaultProbeClue(
                    id: "orb05_clue_centrip",
                    telemetryKey: "Required Orbit Bend (v²/r)",
                    observedReading: "8.63 m/s²",
                    expectedReading: "8.63 m/s²",
                    clueHint: "Curving 7.66 km/s around a 6,798 km radius mathematically demands 8.63 m/s² inward pull."
                ),
                FaultProbeClue(
                    id: "orb05_clue_period",
                    telemetryKey: "Orbital Revolution Time",
                    observedReading: "92.9 min",
                    expectedReading: "92.9 min",
                    clueHint: "Without 8.63 m/s² gravity, the station would fly off in a straight line into deep space!"
                )
            ],
            candidateFixes: [
                "Separate true gravitational field mu/r² (8.63 m/s²) from proper contact acceleration (0.00 m/s²)",
                "Multiply accelerometer readout by cabin air density to recover gravity",
                "Lower ISS altitude to 50 km where gravity reaches 9.8 m/s²",
                "Spin the station centrifuge at 1 RPM to restore local gravitational field"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "An onboard accelerometer measures only contact forces pushing against its proof mass—just like a bathroom scale. In free-fall, gravity accelerates the casing and proof mass equally, so proper acceleration is zero even while Earth's 8.63 m/s² field holds the station in its 92.9-minute orbit."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["88%", "8.6", "strong", "still", "pulls", "gravity"],
                ["together", "same", "rate", "side", "both"],
                ["fall", "falling", "free-fall", "drop", "elevator"],
                ["push", "floor", "scale", "support", "press"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["proper acceleration", "equivalence principle", "microgravity tensor", "centrifugal force"],
            circularEchoRoots: ["floating", "weightless"],
            anchorQuantities: ["88%", "8.63", "420 km", "93 min", "zero"],
            minimumWordCount: 40,
            maximumWordCount: 165,
            modelMasterAnswer: "Astronauts do not float because gravity disappeared, since Earth still pulls on the station at 420 km with 88% of ground gravity—about 8.63 m/s². They float because the station, the air, and their bodies are all in continuous free-fall around Earth at the exact same rate. Think of riding inside an elevator when the cable snaps: you and the floor drop together, so the floor stops pushing up against your feet. Without any floor push to squeeze you, you feel completely weightless even while falling hard every second.",
            passingThresholdScore: 70.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 7
    )

    /// 【业务意图】：ORB-06 课程定义——剖析三体拉格朗日平衡点（JWST L2 共转）与潮汐撕裂洛希极限。
    /// 【边界条件】：L2 距地球约 150 万公里，流体制洛希极限系数 2.44。
    /// 【副作用说明】：纯静态只读常量。
    public static let orb06: FeynmanLesson = FeynmanLesson(
        id: "ORB-06",
        module: .keplerianOrbits,
        orderInModule: 6,
        title: "Lagrange Equilibrium & Tidal Roche Zones",
        coreQuestion: "How does the James Webb Space Telescope orbit the Sun in exact 1-year lockstep 1.5 million km behind Earth at L2—while moons venturing inside a planet's Roche limit shred into rings?",
        feynmanHook: "Normally an outer racetrack lane takes longer per lap unless a tow rope pulls you harder around the bend. At L2, Earth and the Sun pull together in the SAME direction, giving JWST the extra inward tug to match Earth's 365-day lap—whereas near a giant planet, gravity pulls the near side of a moon so much harder than its far side that the moon rips apart.",
        keyEquationDisplay: "Omega^2*(R+r_L2) = mu_S/(R+r_L2)^2 + mu_E/r_L2^2 ; d_Roche ≈ 2.44*R_M*(rho_M/rho_m)^(1/3)",
        intuitionBet: IntuitionBetPrompt(
            question: "Wait—at the Sun-Earth L2 point 1.5 million km farther out from the Sun than Earth is, why doesn't JWST fall behind Earth in a slower outer solar orbit?",
            scenarioContext: "Sun, Earth, and L2 sit along a straight radial line, with Earth between the Sun and L2.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Earth's pull and the Sun's pull point in opposite directions and cancel out at L2",
                    rationale: "Both Earth and the Sun lie on the SAME side of L2, so their pulls add together rather than cancel.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "l2_gravity_cancellation"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Earth's gravity adds to the Sun's pull, supplying the extra inward force to finish the wider orbit in 1 year",
                    rationale: "Combined Sun + Earth pull increases centripetal Omega²(R + r_L2) enough to match Earth's 365.25-day angular speed.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "JWST stays locked inside Earth's total shadow umbra, where solar light pressure pushes it along",
                    rationale: "Earth's umbra ends before L2, and JWST orbits L2 in a wide halo specifically to keep sunlight on its solar array.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "l2_total_shadow"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Inside the Roche zone, planetary gravity reverses outward and blows moons into rings",
                    rationale: "Gravity remains strictly attractive; it is the DIFFERENCE in pull across the moon's diameter that stretches it apart.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "roche_repulsive_gravity"
                )
            ],
            revealExplanation: "At L2, Earth and the Sun both pull JWST sunward. That extra Earth tug compensates for the wider 1.01 AU radius, locking JWST's orbital period to 365.25 days. Conversely, close to a massive planet, that same gravitational gradient stretches the near face faster than the far face until tidal strain exceeds a moon's self-gravity inside the Roche limit."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .orbitalWorkbench,
            presetIdentifier: "lagrange_l2_roche_balance",
            initialParameters: [
                "sunEarthDistanceAU": 1.0,
                "l2DistanceMillionKm": 1.50,
                "rocheMultiplier": 2.44,
                "orbitalPeriodDays": 365.25,
                "hillRadiusMillionKm": 1.497
            ],
            verificationGoalDescription: "Sweep the L2 offset and Roche proximity ratio across at least two runs to pinpoint co-orbital period locking and tidal ring formation.",
            verificationKind: .interactiveExplorationRuns(minRunCount: 2)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_orb06_l2_period_mismatch",
            title: "Co-Orbital L2 Station-Keeping Drift",
            brokenSubsystemDescription: "A mission planner placed a space telescope 2.35 million km beyond Earth expecting passive co-orbital locking, yet it drifts steadily behind Earth every month.",
            brokenParameterKey: "l2DistanceMillionKm",
            injectedValue: 2.35,
            nominalValue: 1.50,
            clues: [
                FaultProbeClue(
                    id: "orb06_clue_period",
                    telemetryKey: "Heliocentric Period",
                    observedReading: "371.4 days",
                    expectedReading: "365.25 days",
                    clueHint: "At 2.35 million km behind Earth, Earth's extra inward pull drops by more than half."
                ),
                FaultProbeClue(
                    id: "orb06_clue_hill",
                    telemetryKey: "Earth Hill Sphere Ratio",
                    observedReading: "1.57× r_Hill",
                    expectedReading: "1.00× r_Hill",
                    clueHint: "Equilibrium sits right near the Hill radius (~1.50 million km), where solar and terrestrial gradients balance."
                ),
                FaultProbeClue(
                    id: "orb06_clue_drift",
                    telemetryKey: "Synodic Phase Drift",
                    observedReading: "-6.0° / year",
                    expectedReading: "0.0° / year (Halo locked)",
                    clueHint: "Without Earth's boost, Kepler's third law slows outer solar orbits."
                )
            ],
            candidateFixes: [
                "Relocate halo orbit center inward to 1.50 million km (Hill radius) where Earth's pull synchronizes the 365.25-day period",
                "Reverse the telescope's sunshield orientation to catch photon drag from Jupiter",
                "Move the telescope inside Earth's 2.44-radius Roche limit for tighter gravity lock",
                "Double spacecraft solar panel area to match the 371-day period"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Earth's assistive gravitational tug scales as 1/r². Moving outward from 1.50 million km to 2.35 million km slashes Earth's inward help by (1.50/2.35)² = 41% while increasing required centrifugal speed, dropping the telescope into a slower 371.4-day Keplerian orbit."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["team", "add", "combine", "both", "extra"],
                ["farther", "outer", "wider", "behind"],
                ["year", "pace", "match", "same", "lock"],
                ["stretch", "stretches", "pull", "near", "far", "apart"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Lagrange manifold", "Hill sphere", "Roche limit", "restricted three-body potential"],
            circularEchoRoots: ["lagrange", "roche"],
            anchorQuantities: ["1.5 million", "365", "2.44", "rings"],
            minimumWordCount: 45,
            maximumWordCount: 175,
            modelMasterAnswer: "Normally an outer track around the Sun takes longer than one year, so a telescope placed behind Earth should lag behind. However, at the L2 spot 1.5 million km outside Earth's path, both the Sun and Earth pull inward in the exact same direction. Because Earth teams up with the Sun, their combined tug bends the telescope harder around the track so its wider loop matches Earth's 365-day year. Meanwhile, close inside a planet's ring zone, gravity pulls the near edge of a moon way harder than its far edge, which stretches loose rock apart into rings.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .missionControlPeer,
        estimatedMinutes: 10
    )

    /// 【业务意图】：模块一全部六节课程的顺序集合。
    /// 【边界条件】：严格保持 ORB-01 至 ORB-06 顺序。
    /// 【副作用说明】：无。
    public static let lessons: [FeynmanLesson] = [orb01, orb02, orb03, orb04, orb05, orb06]

    /// 【业务意图】：ORB-01 扩展解析与四张专属记忆卡片种子。
    public static let extOrb01: LessonStudyExtension = LessonStudyExtension(
        lessonID: "ORB-01",
        workedProblemPrompt: "Compute the circular speed and inward free-fall acceleration of the ISS at 420 km altitude above WGS-84 Earth.",
        derivationSteps: [
            WorkedDerivationStep(id: "orb01_s1", stepNumber: 1, expression: "r = R_E + h = 6,378.137 km + 420 km = 6,798.137 km", narrative: "Measure orbital radius from Earth's center of mass, never from the surface."),
            WorkedDerivationStep(id: "orb01_s2", stepNumber: 2, expression: "v_circ = sqrt(398,600.44 / 6,798.137) = 7.657 km/s", narrative: "Balance gravitational pull mu/r² against required circular bend v²/r."),
            WorkedDerivationStep(id: "orb01_s3", stepNumber: 3, expression: "g(420 km) = 398,600.44 / 6,798.137² = 8.625 m/s² (88.0% of g_0)", narrative: "Confirm gravity stays nearly nine-tenths as strong as on Earth's surface.")
        ],
        quantitativeResultSummary: "ISS falls continuously at 8.63 m/s² while moving 7.66 km/s sideways, completing an orbit every 92.9 minutes.",
        historicalBreakthroughNote: "In his 1687 Principia, Newton unified falling apples and orbiting moons with his famous mountain cannonball thought experiment—proving the same force law governs both.",
        prerequisiteLessonIDs: [],
        observatoryFieldTip: "Toggle velocity and radial calipers in the Orbital Workbench to watch the tangent arrow stay perpendicular to Earth's pull around the whole ring.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "ORB-01",
                module: .keplerianOrbits,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "In two crisp sentences without jargon, explain to a friend why the Space Station never hits Earth when gravity at 420 km is still 88% as strong.",
                backAnchorExplanation: "The Space Station is falling toward Earth at 8.63 m/s², but it flies sideways at 7.66 km/s. Every second it drops ~5 meters while moving ~8 km horizontally—matching Earth's curved surface drop—so it continuously misses the ground.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.6,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "ORB-01",
                module: .keplerianOrbits,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A 420-km LEO deployment reports eccentricity e = 0.426 and periapsis altitude -3,644 km right after upper-stage cutoff. Which launch quantity fell short?",
                backAnchorExplanation: "Tangential insertion speed fell to ~5.80 km/s instead of 7.66 km/s. Too little sideways speed tightens the gravitational curve inside Earth's 6,378 km radius.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.4,
                dayOffset: 1.0
            ),
            RecallCardSeed(
                lessonID: "ORB-01",
                module: .keplerianOrbits,
                promptKind: .quantitativePrediction,
                frontQuestion: "Estimate how many meters Earth's curved horizon drops across an 8 km horizontal tangent (R_Earth ≈ 6,378 km), and compare with 1 second of free-fall.",
                backAnchorExplanation: "Geometric drop h ≈ d²/(2R) = 64,000,000 / 12,756,274 ≈ 5.0 meters, matching free-fall 0.5·g·t² ≈ 4.9 meters in 1 second.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.8,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "ORB-01",
                module: .keplerianOrbits,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why do airplanes need continuous engine thrust to stay aloft, while satellites coast for years with engines shut off?",
                backAnchorExplanation: "Airplanes fly far below 7.9 km/s and lose energy pushing air out of the way for lift; satellites coast above dense air at orbital speed where gravity's pull simply curves their path around the planet.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 3.9,
                dayOffset: 4.0
            )
        ]
    )

    /// 【业务意图】：ORB-02 扩展解析与四张专属记忆卡片种子。
    public static let extOrb02: LessonStudyExtension = LessonStudyExtension(
        lessonID: "ORB-02",
        workedProblemPrompt: "For a Molniya orbit (a = 26,560 km, e = 0.72), find periapsis and apoapsis speeds and verify identical specific angular momentum.",
        derivationSteps: [
            WorkedDerivationStep(id: "orb02_s1", stepNumber: 1, expression: "r_p = a(1 - e) = 7,436.8 km ; r_a = a(1 + e) = 45,683.2 km", narrative: "Compute closest and farthest center-to-center radii from semi-major axis and eccentricity."),
            WorkedDerivationStep(id: "orb02_s2", stepNumber: 2, expression: "v_p / v_a = (1 + e)/(1 - e) = 1.72 / 0.28 = 6.143x", narrative: "At apsides, velocity is purely perpendicular so h = r_p·v_p = r_a·v_a gives the exact speed ratio."),
            WorkedDerivationStep(id: "orb02_s3", stepNumber: 3, expression: "v_p = 9.602 km/s, v_a = 1.563 km/s  =>  h = 71,406 km²/s", narrative: "Check swept area rate dA/dt = h/2 = 35,703 km²/s stays identical at both ends.")
        ],
        quantitativeResultSummary: "A Molniya satellite lingers slowly for ~8 hours near its high northern apogee while whipping past southern perigee 6.14x faster.",
        historicalBreakthroughNote: "Johannes Kepler uncovered his Area Law empirically in 1609 from Tycho Brahe's Mars tables; 78 years later Newton proved it holds for ANY central force regardless of radial power law.",
        prerequisiteLessonIDs: ["ORB-01"],
        observatoryFieldTip: "Turn on equal-area wedges in the Molniya preset and watch the narrow tall apogee slice match the wide squat perigee slice.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "ORB-02",
                module: .keplerianOrbits,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Explain why Kepler's Equal-Area Law still holds true even if gravity didn't obey an inverse-square law—as long as the force points straight at the Sun.",
                backAnchorExplanation: "A force aimed directly at the center applies zero sideways twist (zero torque), locking angular momentum h = r × v constant—and areal sweep speed dA/dt equals h/2 for every central force.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.9,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "ORB-02",
                module: .keplerianOrbits,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An orbital integrator outputs equal-time apogee/perigee sector ratios of 1.14 : 1.00 and an 18° apsidal rotation per orbit. What law was broken?",
                backAnchorExplanation: "Both central-force angular momentum conservation (sector area rate) and the 1/r² radial force exponent (closed ellipse symmetry) were violated.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.5,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "ORB-02",
                module: .keplerianOrbits,
                promptKind: .quantitativePrediction,
                frontQuestion: "A comet has eccentricity e = 0.80. How many times faster does it fly at perihelion than at aphelion?",
                backAnchorExplanation: "Since r_p·v_p = r_a·v_a, v_p / v_a = (1 + e)/(1 - e) = 1.80 / 0.20 = 9.0 times faster at perihelion.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.5,
                dayOffset: 3.5
            ),
            RecallCardSeed(
                lessonID: "ORB-02",
                module: .keplerianOrbits,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "How do communications engineers exploit Kepler's Second Law to cover Arctic Russia using elliptical Molniya orbits?",
                backAnchorExplanation: "At apogee over the Northern Hemisphere, the satellite drops to ~1.56 km/s and hangs nearly stationary high overhead for ~8 hours of its 12-hour period, unlike fast low orbits.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.2,
                dayOffset: 5.0
            )
        ]
    )

    /// 【业务意图】：ORB-03 扩展解析与四张专属记忆卡片种子。
    public static let extOrb03: LessonStudyExtension = LessonStudyExtension(
        lessonID: "ORB-03",
        workedProblemPrompt: "Compare kinetic, gravitational potential, and total specific mechanical energy between LEO (420 km) and GEO (35,786 km).",
        derivationSteps: [
            WorkedDerivationStep(id: "orb03_s1", stepNumber: 1, expression: "LEO: r = 6,798.1 km -> K = +29.32 MJ/kg, U = -58.63 MJ/kg, E = -29.32 MJ/kg", narrative: "Circular orbits always satisfy K = -E and U = 2E (the Virial Theorem)."),
            WorkedDerivationStep(id: "orb03_s2", stepNumber: 2, expression: "GEO: r = 42,164.2 km -> K = +4.73 MJ/kg, U = -9.45 MJ/kg, E = -4.73 MJ/kg", narrative: "Total energy climbs from -29.32 to -4.73 MJ/kg (+24.59 MJ/kg gain)."),
            WorkedDerivationStep(id: "orb03_s3", stepNumber: 3, expression: "v_GEO = sqrt(398,600.44 / 42,164.17) = 3.075 km/s", narrative: "Potential energy rose by +49.18 MJ/kg, forcing kinetic energy down by -24.59 MJ/kg.")
        ],
        quantitativeResultSummary: "Raising from LEO to GEO adds +24.59 MJ/kg total energy while slowing orbital speed from 7.66 km/s down to 3.07 km/s.",
        historicalBreakthroughNote: "The Latin phrase 'vis viva' (living force, mv²) coined by Leibniz in 1686 survives today in astrodynamics' master energy equation relating radius, semi-major axis, and speed.",
        prerequisiteLessonIDs: ["ORB-01", "ORB-02"],
        observatoryFieldTip: "Drag the semi-major axis slider up toward 42,164 km while watching the telemetry bar: negative specific energy rises toward 0 as speed slows down.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "ORB-03",
                module: .keplerianOrbits,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Resolve the orbital energy paradox in plain English: why does lifting a satellite to a higher-energy orbit make it move slower?",
                backAnchorExplanation: "Climbing out of Earth's gravity well puts twice as much energy into height (potential energy) as your rockets added in total, so kinetic energy—and speed—must fall to cover the rest of the height cost.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.7,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "ORB-03",
                module: .keplerianOrbits,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A GEO relay sits at 42,164 km radius with a 23h 56m period, yet telemetry displays v = 10.11 km/s and specific energy +4.73 MJ/kg. Spot the software bug.",
                backAnchorExplanation: "The vis-viva sign on (-1/a) was inverted to (+1/a), turning negative bound energy (-4.73 MJ/kg) positive and inflating circular 3.07 km/s speed past escape.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.2,
                dayOffset: 1.5
            ),
            RecallCardSeed(
                lessonID: "ORB-03",
                module: .keplerianOrbits,
                promptKind: .quantitativePrediction,
                frontQuestion: "Moon distance (384,400 km) is ~9.12× GEO radius (42,164 km, speed 3.07 km/s). Estimate the Moon's orbital speed around Earth.",
                backAnchorExplanation: "Circular speed scales as 1/sqrt(r): 3.075 / sqrt(9.117) = 3.075 / 3.019 ≈ 1.02 km/s (actual mean lunar speed: 1.022 km/s!).",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.0,
                dayOffset: 3.0
            ),
            RecallCardSeed(
                lessonID: "ORB-03",
                module: .keplerianOrbits,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why does subtle upper-atmosphere drag actually cause a decaying LEO satellite to SPEED UP before burning up?",
                backAnchorExplanation: "Drag steals total mechanical energy (making E more negative), shrinking semi-major axis a; half of the potential energy released drops into lower altitude while the other half accelerates orbital velocity!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.4,
                dayOffset: 6.0
            )
        ]
    )

    /// 【业务意图】：ORB-04 扩展解析与四张专属记忆卡片种子。
    public static let extOrb04: LessonStudyExtension = LessonStudyExtension(
        lessonID: "ORB-04",
        workedProblemPrompt: "Derive the parabolic escape speed and required delta-v starting from a 400 km circular Earth parking orbit.",
        derivationSteps: [
            WorkedDerivationStep(id: "orb04_s1", stepNumber: 1, expression: "r = 6,778.14 km -> v_circ = sqrt(mu/r) = 7.669 km/s", narrative: "Start from circular velocity where kinetic energy equals half the magnitude of potential energy."),
            WorkedDerivationStep(id: "orb04_s2", stepNumber: 2, expression: "E = (1/2)v_esc² - mu/r = 0  =>  v_esc = sqrt(2*mu/r) = sqrt(2)*v_circ = 10.845 km/s", narrative: "Setting total mechanical energy to zero defines the exact e = 1 parabolic threshold."),
            WorkedDerivationStep(id: "orb04_s3", stepNumber: 3, expression: "Delta v_esc = (sqrt(2) - 1)*v_circ = 0.4142 * 7.669 = 3.176 km/s", narrative: "From LEO you only need 41.4% more speed—not double—to escape Earth permanently.")
        ],
        quantitativeResultSummary: "Escaping from 400 km LEO requires 10.85 km/s total speed—only +3.18 km/s beyond circular orbital velocity.",
        historicalBreakthroughNote: "Robert Goddard and Konstantin Tsiolkovsky proved in the early 1900s that spaceflight is an energy-well problem, where reaching LEO already pays roughly 70% of the velocity cost of escaping Earth completely.",
        prerequisiteLessonIDs: ["ORB-03"],
        observatoryFieldTip: "Raise the prograde burn slider past +3.18 km/s from LEO and watch the closed cyan ellipse snap open into a golden parabolic/hyperbolic escape arc.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "ORB-04",
                module: .keplerianOrbits,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why is escape speed always 1.414 times circular speed—not twice as fast—and why does rocket weight not change that number?",
                backAnchorExplanation: "Circular motion already has half the kinetic energy needed to wipe out the gravity well's depth to zero. Doubling kinetic energy multiplies speed by sqrt(2) ≈ 1.414, and spacecraft mass cancels out of both energy terms.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.3,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "ORB-04",
                module: .keplerianOrbits,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An escape probe accelerates to 10.12 km/s at 400 km altitude, yet tracking reports specific energy -7.60 MJ/kg and eccentricity 0.742. What went wrong?",
                backAnchorExplanation: "Burnout stopped 0.73 km/s below the 10.85 km/s escape threshold (sqrt(2) × 7.67 km/s), leaving negative binding energy and trapping the probe in an e = 0.742 ellipse.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.9,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "ORB-04",
                module: .keplerianOrbits,
                promptKind: .quantitativePrediction,
                frontQuestion: "Earth orbits the Sun at 29.78 km/s. Without using planetary gravity assists, what heliocentric speed at 1 AU escapes the Solar System?",
                backAnchorExplanation: "Multiply circular solar orbital speed by sqrt(2): 29.78 × 1.4142 ≈ 42.12 km/s relative to the Sun.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.1,
                dayOffset: 3.5
            ),
            RecallCardSeed(
                lessonID: "ORB-04",
                module: .keplerianOrbits,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Can a rocket traveling at only 1 km/s escape Earth if its engines keep burning gently for weeks?",
                backAnchorExplanation: "Yes, in principle—escape velocity applies only to an UNPOWERED coast after engine shutdown. Continuous thrust keeps adding energy until total specific energy crosses zero at whatever altitude you reach.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.6,
                dayOffset: 5.5
            )
        ]
    )

    /// 【业务意图】：ORB-05 扩展解析与四张专属记忆卡片种子。
    public static let extOrb05: LessonStudyExtension = LessonStudyExtension(
        lessonID: "ORB-05",
        workedProblemPrompt: "Calculate Earth's gravitational acceleration at 420 km ISS altitude and the tidal gradient across a 2-meter astronaut.",
        derivationSteps: [
            WorkedDerivationStep(id: "orb05_s1", stepNumber: 1, expression: "g(420 km) / g_0 = (6,378.14 / 6,798.14)² = 0.880  =>  g = 8.625 m/s²", narrative: "Inverse-square decay across 420 km reduces Earth's pull by just 12%."),
            WorkedDerivationStep(id: "orb05_s2", stepNumber: 2, expression: "a_centripetal = v² / r = 7,657² / 6,798,137 = 8.625 m/s²", narrative: "The exact 8.63 m/s² pull curves both astronaut and ISS together along the identical orbital arc."),
            WorkedDerivationStep(id: "orb05_s3", stepNumber: 3, expression: "Delta g_tidal ≈ (2*g / r) * Delta r ≈ 2.54e-6 * 2 m = 5.1e-6 m/s² (~0.5 micro-g)", narrative: "Only tiny tidal differences across the cabin create residual 'microgravity' drift.")
        ],
        quantitativeResultSummary: "ISS gravity is 8.63 m/s² (88% of sea level); weightlessness arises from shared free-fall reducing floor reaction force to ~0.5 micro-g.",
        historicalBreakthroughNote: "Einstein called realizing that a person falling freely feels no weight—canceling gravity locally inside a falling frame—'the happiest thought of my life', anchoring General Relativity.",
        prerequisiteLessonIDs: ["ORB-01"],
        observatoryFieldTip: "Compare the inward gravity arrow (8.63 m/s²) with the onboard proper-acceleration readout (0.00 m/s²) around all four orbital quarters.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "ORB-05",
                module: .keplerianOrbits,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "In everyday words, use the snapped-elevator analogy to explain why astronauts float even though Earth pulls them at 88% gravity.",
                backAnchorExplanation: "Both astronauts and the Space Station fall toward Earth at the exact same 8.63 m/s² rate, just like passengers inside a free-falling elevator—so the floor never pushes upward against their feet.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.5,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "ORB-05",
                module: .keplerianOrbits,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An outreach dashboard displays local gravity at the ISS as 0.00 m/s² because an internal spring sensor inside the cabin reads 0.00. Explain the sensor fallacy.",
                backAnchorExplanation: "Spring accelerometers detect only non-gravitational contact support forces. Since gravity pulls sensor casing and proof mass equally during free-fall, zero proper acceleration proves free-fall, not zero gravity.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.5,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "ORB-05",
                module: .keplerianOrbits,
                promptKind: .quantitativePrediction,
                frontQuestion: "If you built a motionless tower 420 km tall into space and stepped onto a scale at the top, roughly what fraction of your Earth weight would it read?",
                backAnchorExplanation: "At radius 6,798 km vs 6,378 km, (6378/6798)² ≈ 0.880—you would weigh 88% of your ground weight, proving stillness (not altitude) restores weight.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.1,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "ORB-05",
                module: .keplerianOrbits,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why do aerospace engineers call ISS conditions 'microgravity' instead of strict 'zero gravity'?",
                backAnchorExplanation: "Objects displaced vertically or horizontally from the station's center of mass experience ~0.5 micro-g tidal gradients and tiny aerodynamic drag deceleration, causing gentle relative drift over minutes.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.2,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：ORB-06 扩展解析与四张专属记忆卡片种子。
    public static let extOrb06: LessonStudyExtension = LessonStudyExtension(
        lessonID: "ORB-06",
        workedProblemPrompt: "Compute the Sun-Earth L2 Hill distance and Saturn's fluid Roche disruption limit for an icy moon (rho = 1.0 g/cm³ vs Saturn rho = 0.687 g/cm³).",
        derivationSteps: [
            WorkedDerivationStep(id: "orb06_s1", stepNumber: 1, expression: "r_L2 ≈ R * (M_Earth / (3 * M_Sun))^(1/3) = 1.496e8 * (1.001e-6)^(1/3) ≈ 1.497e6 km", narrative: "Sun and Earth pulls sum sunward at 1.50 million km behind Earth, matching Earth's 1-year angular speed."),
            WorkedDerivationStep(id: "orb06_s2", stepNumber: 2, expression: "d_Roche = 2.44 * R_Saturn * (0.687 / 1.00)^(1/3) = 2.15 * R_Saturn ≈ 129,600 km", narrative: "Inside 2.15 Saturn radii, tidal stretch overwhelms self-gravity of an icy satellite."),
            WorkedDerivationStep(id: "orb06_s3", stepNumber: 3, expression: "Saturn Main Ring A outer edge ≈ 136,775 km", narrative: "Saturn's brilliant ring system sits directly inside the tidal Roche disruption zone.")
        ],
        quantitativeResultSummary: "Sun-Earth L2 balances at ~1.50 million km behind Earth, while tidal gradients inside ~2.15 planet radii shred loosely bound icy moons into rings.",
        historicalBreakthroughNote: "Joseph-Louis Lagrange discovered the collinear L1–L3 points in 1772, and Edouard Roche derived his tidal breakup limit in 1848—dramatically demonstrated in 1994 when Comet Shoemaker-Levy 9 shattered inside Jupiter's Roche zone.",
        prerequisiteLessonIDs: ["ORB-01", "ORB-03"],
        observatoryFieldTip: "Adjust the Roche density ratio and observe how lower-density comets break apart much farther out from giant planets than dense iron bodies.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "ORB-06",
                module: .keplerianOrbits,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why doesn't JWST at L2 take longer than 365 days to circle the Sun even though it orbits 1.5 million km farther from the Sun than Earth?",
                backAnchorExplanation: "At L2, Earth lies between the Sun and JWST, so Earth's pull and the Sun's pull add together inward—supplying the extra centripetal yank needed for the outer track to match Earth's 1-year lap.",
                targetAudience: .curiousTeen,
                initialDifficulty: 5.3,
                dayOffset: 1.0
            ),
            RecallCardSeed(
                lessonID: "ORB-06",
                module: .keplerianOrbits,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A mission planner places a telescope 2.35 million km beyond Earth expecting passive co-orbital locking, yet its heliocentric period drifts to 371.4 days. Why?",
                backAnchorExplanation: "Earth's assistive pull weakens as 1/r², dropping ~59% when offset jumps from 1.50 to 2.35 million km; without enough combined inward tug, Kepler's Third Law slows the outer orbit.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 6.1,
                dayOffset: 3.0
            ),
            RecallCardSeed(
                lessonID: "ORB-06",
                module: .keplerianOrbits,
                promptKind: .quantitativePrediction,
                frontQuestion: "For a fluid satellite sharing the same density as its host planet (rho_M = rho_m), at roughly how many planetary radii does the Roche limit sit?",
                backAnchorExplanation: "Since (rho_M / rho_m)^(1/3) = 1, the fluid Roche limit sits at approximately 2.44 planetary radii from the planet's center.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.6,
                dayOffset: 5.0
            ),
            RecallCardSeed(
                lessonID: "ORB-06",
                module: .keplerianOrbits,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why did Comet Shoemaker-Levy 9 break into 21 fragments near Jupiter while solid spacecraft in low orbit survive inside the Roche limit?",
                backAnchorExplanation: "The classical Roche limit marks where tidal forces exceed GRAVITATIONAL self-attraction; small spacecraft and rocky monoliths hold together using chemical tensile strength rather than self-gravity.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.4,
                dayOffset: 7.0
            )
        ]
    )

    /// 【业务意图】：模块一全部六节学习扩展集合。
    public static let studyExtensions: [LessonStudyExtension] = [
        extOrb01, extOrb02, extOrb03, extOrb04, extOrb05, extOrb06
    ]
}
