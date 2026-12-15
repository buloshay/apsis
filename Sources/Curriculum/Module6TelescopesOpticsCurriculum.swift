import Foundation

/// 【职责说明】：提供模块六《折射反射望远镜、色散消色差、非球面球差与衍射极限》（OPT-01 ~ OPT-06）全部六节费曼课程、数值推导扩展与主动回忆卡片种子。
/// 【设计模式】：静态嵌入式课程目录模块（Embedded Curriculum Module）。
/// 【设计原则】：遵循单一职责原则(SRP)与光学追迹及波动衍射物理自洽规范。
public enum Module6TelescopesOpticsCurriculum {
    /// 【业务意图】：OPT-01 课程定义——以“行进乐队踏入泥地”类比揭示斯涅尔折射定律与费马最短时间原理。
    /// 【边界条件】：基于肖特 N-BK7 冠冕玻璃基准折射率 nd = 1.51680 与双凸对称单透镜焦距 193.5 mm 验证。
    /// 【副作用说明】：纯静态只读常量。
    public static let opt01: FeynmanLesson = FeynmanLesson(
        id: "OPT-01",
        module: .telescopesOptics,
        orderInModule: 1,
        title: "Snell's Marching Band & Principle of Least Time",
        coreQuestion: "Why does a beam of starlight bend sharply toward the surface perpendicular when entering optical glass—and how does a curved lens steer parallel rays to a single focus?",
        feynmanHook: "Imagine a marching band walking shoulder-to-shoulder at an angle from crisp dry pavement onto thick muddy grass. The right flank steps into the mud first and slows down while the left flank keeps striding fast across pavement—automatically pivoting the whole straight row inward!",
        keyEquationDisplay: "n_1 * sin(theta_1) = n_2 * sin(theta_2) ; v_glass = c / n",
        intuitionBet: IntuitionBetPrompt(
            question: "A laser beam in air (n = 1.000) hits flat Schott N-BK7 crown glass (n = 1.517) at a 30° angle from the surface perpendicular normal. How does the wave behave inside the glass?",
            scenarioContext: "Light slows from 299,792 km/s in air down to 197,648 km/s inside N-BK7 glass.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "It slows to c / 1.517 and bends toward the normal (19.25°) because the first edge entering glass slows down first",
                    rationale: "Wavefront pivoting turns the beam inward so n1·sin(theta1) = n2·sin(theta2), minimizing total travel time.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "It speeds up inside denser glass and bends away from the normal to 49°",
                    rationale: "Confuses light with sound waves in solids; light waves travel SLOWER in higher-index optical glass.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "higher_n_faster_light"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Photons are absorbed and immediately re-emitted straight along the normal at 0°",
                    rationale: "Coherent wavefront interference bends the beam strictly according to Snell's ratio—not straight along the normal.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "absorption_reemission_straight"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "It slows down inside glass yet bends away from the normal",
                    rationale: "Reverses wavefront geometry: slowing down inside a medium ALWAYS pulls the wave toward the perpendicular normal.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "inverted_snell_direction"
                )
            ],
            revealExplanation: "Just like a lifeguard running quickly along sandy beach before diving into slower ocean water to rescue a swimmer in the LEAST TIME, light bends inward toward the perpendicular normal when slowing down in glass (sin 19.25° = sin 30° / 1.517). Shaping glass into a convex lens puts thicker slow glass at the center so outer edges race ahead and the wavefront curves inward to a sharp focal point!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .opticsLab,
            presetIdentifier: "snell_singlet_refraction",
            initialParameters: [
                "entrancePupilDiameterMM": 60.0,
                "primaryWavelengthNm": 546.07,
                "glassRefractiveIndex": 1.5168,
                "frontRadiusMM": 200.0,
                "focalPlaneZMM": 193.5
            ],
            verificationGoalDescription: "Trace monochromatic 546 nm rays through the N-BK7 convex lens and slide the focal plane until geometric RMS spot radius converges below 90 µm.",
            verificationKind: .opticalSpotRadiusBelow(maxRmsMicrons: 90.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_opt01_inverted_snell_ratio",
            title: "Diverging Phantom-Index Glass",
            brokenSubsystemDescription: "A ray-trace bench loaded a positive biconvex lens that unexpectedly sprays parallel incoming starlight outward like a negative diverging lens.",
            brokenParameterKey: "glassRefractiveIndex",
            injectedValue: 0.72,
            nominalValue: 1.5168,
            clues: [
                FaultProbeClue(
                    id: "opt01_clue_index",
                    telemetryKey: "Material Index n_d",
                    observedReading: "0.720 (v > c!)",
                    expectedReading: "1.517 (N-BK7 Crown)",
                    clueHint: "Index below 1.0 implies light phase moves faster inside solid glass than vacuum."
                ),
                FaultProbeClue(
                    id: "opt01_clue_bfd",
                    telemetryKey: "Effective Focal Length",
                    observedReading: "-357.1 mm (Virtual Diverging)",
                    expectedReading: "+193.5 mm (Converging)",
                    clueHint: "Inverting the lensmaker sign (n - 1) turns a thick-centered convex lens diverging."
                ),
                FaultProbeClue(
                    id: "opt01_clue_bend",
                    telemetryKey: "Refraction Angle vs Normal",
                    observedReading: "Bends away from normal on entry",
                    expectedReading: "Bends toward normal on entry",
                    clueHint: "Normal transparent optical glass always has n > 1.0, slowing light inside."
                )
            ],
            candidateFixes: [
                "Restore the lens glass refractive index to Schott N-BK7 nominal n_d = 1.5168",
                "Flip the front curved surface from convex to flat glass",
                "Move the sensor backward to -357 mm behind the incoming beam",
                "Increase entrance pupil diameter to 200 mm"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "In Lensmaker's equation 1/f = (n - 1)(1/R1 - 1/R2), optical glass focuses parallel rays precisely because n > 1.0 makes thick center glass slow the wavefront more than thin edges. Setting n = 0.72 makes (n - 1) negative, flipping a convex lens diverging!"
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["slow", "slows", "slower", "speed"],
                ["marching", "side", "edge", "first", "wave"],
                ["bend", "bends", "turn", "pivot", "inward", "normal"],
                ["focus", "thick", "middle", "curve", "time"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Fermat variational principle", "eikonal wavefront", "Sellmeier refractive tensor", "paraxial Snell invariant"],
            circularEchoRoots: ["snell", "refracts"],
            anchorQuantities: ["1.52", "19", "30", "slower", "marching band"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "Light bends when entering glass because glass slows light down to roughly two-thirds of its speed in air. Picture a marching band walking sideways from paved ground into sticky mud: the side stepping into mud first slows down while the side still on pavement keeps striding faster, so the entire line pivots inward toward the perpendicular! At a 30-degree hit into N-BK7 glass (index 1.52), the beam turns neatly inward to 19 degrees. Thus, shaping glass thick in the middle delays the center of the wave most, curving flat starlight into a sharp focal point.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：OPT-02 课程定义——以原子电子弹簧共振模型阐明 Sellmeier 色散方程与阿贝数如何决定单透镜紫红晕圈。
    /// 【边界条件】：基于 N-BK7 (Vd = 64.17)、N-SF11 (Vd = 25.68) 与萤石 CaF2 (Vd = 95.23) 的 F 线/C 线纵向色差定量比对。
    /// 【副作用说明】：纯静态只读常量。
    public static let opt02: FeynmanLesson = FeynmanLesson(
        id: "OPT-02",
        module: .telescopesOptics,
        orderInModule: 2,
        title: "Why Glass Splits Rainbows (Sellmeier & Abbe)",
        coreQuestion: "Why does a simple glass magnifying lens surround bright stars like Sirius with glaring purple and red fringes?",
        feynmanHook: "Inside transparent glass, tiny bound electrons jiggle on atomic springs whose natural ringing frequency sits up in the ultraviolet. High-frequency blue light shakes those springs way harder than lazy red light—slowing blue light down more, giving blue a higher refractive index, and bringing blue stars to focus closer to the lens than red!",
        keyEquationDisplay: "V_d = (n_d - 1) / (n_F - n_C)  ;  Delta f_chrom ≈ f / V_d",
        intuitionBet: IntuitionBetPrompt(
            question: "You aim an uncorrected N-BK7 glass singlet lens (f = 200 mm, Abbe number V_d = 64.2) at white star Vega. How do blue (486 nm F-line) and red (656 nm C-line) photons focus?",
            scenarioContext: "In N-BK7 glass, refractive index is 1.5224 at 486 nm blue versus 1.5143 at 656 nm red.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Red photons travel slower and bend more sharply, focusing closer to the lens than blue photons",
                    rationale: "Reverses optical dispersion: shorter ultraviolet-adjacent blue wavelengths interact stronger with glass electrons, giving n_blue > n_red.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "red_bends_more"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Blue photons encounter higher glass index (1.522 vs 1.514), bending tighter and focusing ~3.1 mm closer than red",
                    rationale: "Since f ∝ 1/(n - 1), Delta f ≈ f / V_d = 200 / 64.17 = 3.12 mm longitudinal rainbow spread!",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Higher Abbe number V_d means stronger rainbow spreading and worse color halos",
                    rationale: "Abbe number puts color spread (n_F - n_C) in the DENOMINATOR—so HIGHER V_d (like CaF2 95.2) means LESS dispersion!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "abbe_number_inverted"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Rainbows only appear because trace metal impurities stain the glass edges",
                    rationale: "Even ultra-pure fused silica obeys Sellmeier electron-resonance dispersion and splits white light into colors.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "glass_dye_colors"
                )
            ],
            revealExplanation: "Glass does not slow all colors equally! Because bound electrons resonate in the ultraviolet, short-wavelength blue light sits closer to resonance and slows down more than long-wavelength red light. In N-BK7, that 0.0081 index difference pulls blue focus 3.1 mm ahead of red on a 200-mm lens, turning sharp stars into purple-haloed blurs."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .opticsLab,
            presetIdentifier: "chromatic_singlet_dispersion",
            initialParameters: [
                "entrancePupilDiameterMM": 80.0,
                "fieldAngleDeg": 0.0,
                "objectiveGlassAbbeVd": 64.17,
                "focalLengthMM": 200.0,
                "longitudinalChromaticMM": 3.12
            ],
            verificationGoalDescription: "Swap optical glass materials between high-dispersion N-F2/N-SF11 and low-dispersion CaF2 until F-to-C longitudinal chromatic focal spread drops below 4.5 mm.",
            verificationKind: .opticalChromaticShiftBelow(maxLongitudinalMM: 4.5)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_opt02_high_dispersion_flint_singlet",
            title: "Dense Flint Objective Halo Catastrophe",
            brokenSubsystemDescription: "A 200-mm focal length singlet refractor suffers severe 7.8-mm longitudinal color smear—nearly 2.5× worse than standard crown glass—drowning stars in violet halos.",
            brokenParameterKey: "objectiveGlassAbbeVd",
            injectedValue: 25.68,
            nominalValue: 64.17,
            clues: [
                FaultProbeClue(
                    id: "opt02_clue_abbe",
                    telemetryKey: "Loaded Glass Abbe Number V_d",
                    observedReading: "25.68 (Schott N-SF11 Dense Flint)",
                    expectedReading: "64.17 (N-BK7) or 95.23 (CaF2)",
                    clueHint: "Low Abbe number V_d indicates ferocious blue-vs-red refractive index spread!"
                ),
                FaultProbeClue(
                    id: "opt02_clue_lca",
                    telemetryKey: "F-to-C Longitudinal Shift",
                    observedReading: "7.79 mm",
                    expectedReading: "3.12 mm (N-BK7) / 2.10 mm (CaF2)",
                    clueHint: "Longitudinal chromatic blur scales as f / V_d—swapping V_d 64 -> 25.7 inflates blur 2.5x."
                ),
                FaultProbeClue(
                    id: "opt02_clue_spot",
                    telemetryKey: "Polychromatic Spot Spectrum",
                    observedReading: "486 nm focal waist 7.8 mm short of 656 nm",
                    expectedReading: "Tighter focus with CaF2 or doublet",
                    clueHint: "Dense flint makes a disastrous single-element lens despite its high nd = 1.785!"
                )
            ],
            candidateFixes: [
                "Swap the single objective lens from N-SF11 flint (Vd 25.7) to low-dispersion crown N-BK7 (Vd 64.2) or CaF2 fluorite (Vd 95.2)",
                "Double the lens diameter to 160 mm while keeping N-SF11 glass",
                "Apply a dark anti-reflection coating to erase blue light",
                "Use only a monochromatic green filter without fixing the glass choice"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "While dense N-SF11 flint bends light sharply (nd = 1.785), its steep ultraviolet resonance gives an Abbe number of just 25.68—making f / Vd explode to 7.79 mm of chromatic separation! Choosing low-dispersion CaF2 (Vd = 95.23) slashes color spread by 3.7×."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["blue", "violet", "shorter", "more"],
                ["red", "longer", "less", "farther"],
                ["slow", "slower", "index", "electron", "spring", "shake"],
                ["focus", "different", "halo", "closer", "rainbow"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Sellmeier resonance", "Abbe dispersion reciprocal", "longitudinal chromatic aberration", "ultraviolet absorption band"],
            circularEchoRoots: ["dispersion", "sellmeier"],
            anchorQuantities: ["blue", "red", "closer", "3.1 mm", "springs"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "White starlight is a mix of colors with different wave frequencies, and glass atoms respond differently to each color. Inside glass, tiny electrons sit on atomic springs that ring naturally up in ultraviolet light. Because higher-frequency blue waves vibrate closer to that natural ring, blue shakes the electrons harder and slows down more than lazy red waves. Because blue slows more, the glass bends blue tighter so blue focuses roughly 3.1 mm closer to the lens than red, creating glowing purple and red halos around bright stars.",
            passingThresholdScore: 72.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：OPT-03 课程定义——推导夫琅禾费消色差双胶合镜组“正低色散冠冕 + 负高色散火石”功率抵消设计法。
    /// 【边界条件】：基于 N-BK7 (Vd=64.17) + N-F2 (Vd=36.37) 在 600 mm 总焦距下 phi1/V1 + phi2/V2 = 0 联立解析验证。
    /// 【副作用说明】：纯静态只读常量。
    public static let opt03: FeynmanLesson = FeynmanLesson(
        id: "OPT-03",
        module: .telescopesOptics,
        orderInModule: 3,
        title: "Fraunhofer Achromatic Doublets",
        coreQuestion: "How did Dollond and Fraunhofer make red and blue starlight land on the EXACT same focal plane using two lenses that BOTH split white light into rainbows?",
        feynmanHook: "Pair a strong focusing crown lens (mild color split) with a gentler spreading flint lens (fierce color split). Because the negative flint lens only subtracts part of the focusing power yet applies full opposite rainbow punch, the two color smears cancel dead even while net focusing stays strongly positive!",
        keyEquationDisplay: "phi_1 / V_1 + phi_2 / V_2 = 0  and  phi_1 + phi_2 = 1 / f",
        intuitionBet: IntuitionBetPrompt(
            question: "Newton famously feared all refracting lenses were doomed by chromatic halos because changing glass never stops rainbow splitting. How does pairing N-BK7 crown (Vd = 64.2) with N-F2 flint (Vd = 36.4) beat Newton's dilemma?",
            scenarioContext: "A 600-mm achromatic doublet combines a strong positive N-BK7 front lens (f1 = +260 mm) with a weaker negative N-F2 rear lens (f2 = -459 mm).",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Glue two identical positive N-BK7 crown lenses back-to-back so each reverses the other's color error",
                    rationale: "Two positive lenses of the same glass simply DOUBLE both focusing power and chromatic dispersion!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "identical_doublet_cancel"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Match a strong positive low-dispersion crown with a weaker negative high-dispersion flint so optical powers add to +1/600 mm while color spreads subtract to zero",
                    rationale: "Different Abbe numbers (64.2 vs 36.4) decouple focusing power from dispersion, bringing F (486 nm) and C (656 nm) to one focus.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Coat the front crown glass with green magnesium fluoride to erase red-blue focal separation",
                    rationale: "Thin-film AR coatings reduce surface reflections, not bulk Sellmeier glass dispersion.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "ar_coating_fixes_ca"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "The rear flint element reflects blue rays backward out of the telescope tube",
                    rationale: "Both elements transmit all visible colors to the focal plane—focusing red and blue together without discarding blue!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "flint_reflects_blue"
                )
            ],
            revealExplanation: "Newton tested only water and crown glass whose dispersions matched too closely. By combining low-dispersion crown (Vd 64.2, +2.31x focal power) with high-dispersion negative flint (Vd 36.4, -1.31x focal power), net power equals +1.00x (f = 600 mm) while (+2.31/64.2) - (1.31/36.4) = 0.00! Red and blue converge cleanly together, cutting chromatic focus shift > 25×!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .opticsLab,
            presetIdentifier: "fraunhofer_achromatic_doublet",
            initialParameters: [
                "entrancePupilDiameterMM": 80.0,
                "focalPlaneZMillimeters": 604.0,
                "crownAbbeVd": 64.17,
                "flintAbbeVd": 36.37,
                "flintBackRadiusMM": -940.0
            ],
            verificationGoalDescription: "Optimize the N-BK7 + N-F2 Fraunhofer doublet focal plane until longitudinal F-to-C chromatic focal separation falls below 0.45 mm.",
            verificationKind: .opticalChromaticShiftBelow(maxLongitudinalMM: 0.45)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_opt03_wrong_flint_curvature_sign",
            title: "Positive-Curvature Flint Collapse",
            brokenSubsystemDescription: "During assembly of an 80-mm Fraunhofer doublet, the N-F2 flint rear lens was ground convex-positive instead of concave-negative, destroying color correction completely.",
            brokenParameterKey: "flintBackRadiusMM",
            injectedValue: 380.0,
            nominalValue: -940.0,
            clues: [
                FaultProbeClue(
                    id: "opt03_clue_lca",
                    telemetryKey: "F-to-C Longitudinal Color Shift",
                    observedReading: "14.2 mm (Severe Rainbow)",
                    expectedReading: "< 0.35 mm (Achromatic)",
                    clueHint: "Color error jumped ABOVE even a single crown lens because both glasses add dispersion in the same direction!"
                ),
                FaultProbeClue(
                    id: "opt03_clue_power",
                    telemetryKey: "System Back Focal Distance",
                    observedReading: "198 mm (Over-powered)",
                    expectedReading: "600 mm",
                    clueHint: "Flint element is adding positive converging power instead of negative diverging power."
                ),
                FaultProbeClue(
                    id: "opt03_clue_flint",
                    telemetryKey: "Flint Element Focal Sign",
                    observedReading: "Positive (+520 mm)",
                    expectedReading: "Negative (-459 mm)",
                    clueHint: "Achromatic condition phi1/V1 + phi2/V2 = 0 demands opposite focal signs."
                )
            ],
            candidateFixes: [
                "Restore negative diverging power on the high-dispersion N-F2 flint element so phi1/V1 + phi2/V2 = 0 cancels color spread",
                "Replace the rear N-F2 flint with a second identical positive N-BK7 crown",
                "Stop down the aperture to 10 mm without fixing the flint curvature",
                "Swap blue and red wavelength values inside the ray-tracer"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Because Abbe numbers V1 and V2 are always positive, satisfying phi1/V1 + phi2/V2 = 0 mathematically requires phi1 and phi2 to carry OPPOSITE signs! Making the weaker high-dispersion flint element negative (-459 mm) opposes the strong positive crown (+260 mm), canceling chromatic dispersion while preserving +600 mm net focus."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["two", "pair", "crown", "flint", "different"],
                ["positive", "negative", "inward", "outward", "converg", "diverg"],
                ["strong", "weak", "dispersion", "color", "power"],
                ["cancel", "oppose", "same", "red", "blue", "focus"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Fraunhofer achromatic condition", "secondary spectrum residual", "CaF2 apochromatic triplet", "Abbe dispersive power"],
            circularEchoRoots: ["achromatic", "doublet"],
            anchorQuantities: ["two", "64", "36", "red", "blue"],
            minimumWordCount: 45,
            maximumWordCount: 180,
            modelMasterAnswer: "To cancel color fringes without losing your magnifying focus, you pair two glasses that respond to colors at different strengths. First, use a strong positive lens made of mild crown glass (Abbe 64) that bends rays steeply inward while making only a modest rainbow. Right behind it, add a gentler negative lens made of high-dispersion flint glass (Abbe 36) that spreads rays outward only slightly—yet because flint splits colors so fiercely, it packs an equal rainbow punch in the opposite direction! Thus, their opposite color spreads cancel cleanly while the stronger positive lens still focuses red and blue together.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .missionControlPeer,
        estimatedMinutes: 10
    )

    /// 【业务意图】：OPT-04 课程定义——剖析球面反射镜边缘过聚焦球差（1990 哈勃微米级曲率误差）与抛物面 K=-1 精确聚焦几何。
    /// 【边界条件】：基于 150 mm f/4 主镜球差横斑 ~146 µm 与抛物面微米级修形深度 2.29 µm 计算校验。
    /// 【副作用说明】：纯静态只读常量。
    public static let opt04: FeynmanLesson = FeynmanLesson(
        id: "OPT-04",
        module: .telescopesOptics,
        orderInModule: 4,
        title: "Spherical Aberration vs. Parabolic Mirrors (K = -1)",
        coreQuestion: "A round circle is far easier to grind and polish—so why does a fast spherical mirror smear starlight into blurry halos until opticians deepen its curve by mere micrometers into a parabola (K = -1)?",
        feynmanHook: "Picture a half-circle skate ramp: near its center it curves gently, yet out toward its rim the wall curls steeper and steeper! Parallel starlight hitting the over-steep rim bounces inward too hard and crosses the axis early—until you shave just 2 micrometers off the outer rim to turn the circle into a parabola (K = -1) where every zone hits one pinpoint.",
        keyEquationDisplay: "z(r) = c*r^2 / (1 + sqrt(1 - (1 + K)*c^2*r^2)) ; K = -1 => Exact axial focus",
        intuitionBet: IntuitionBetPrompt(
            question: "In 1990, the Hubble Space Telescope launched with a flawless polished finish—yet its 2.4-meter mirror was mistakenly ground slightly too flat near the edges by just 2.2 micrometers (~1/50th a human hair). Why couldn't stars come to a single crisp focus?",
            scenarioContext: "On a fast f/4 mirror (conic K = 0 spherical vs K = -1 parabolic), center paraxial rays and outer marginal rays strike different surface angles.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Outer rim zones curve differently from the center, sending edge rays to a different focal distance than center rays",
                    rationale: "Spherical aberration spreads zones along the optical axis (1.17 mm on a 150-mm f/4 sphere!), making EVERY focus setting show either a bright core plus fuzzy halo or vice versa.",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "A spherical mirror scatters blue light to a different focus than red light",
                    rationale: "Mirrors reflect all wavelengths identically by angle of reflection = angle of incidence, with ZERO chromatic aberration!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "mirror_chromatic_error"
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Spherical mirrors focus parallel infinity rays cleanly; Hubble's 1990 blur was purely launch dust",
                    rationale: "Only parabolic mirrors (K = -1) focus collimated axial infinity rays cleanly without spherical aberration.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "spherical_mirror_perfect"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Parabolic mirrors eliminate spherical aberration by eliminating diffraction rings",
                    rationale: "Parabolic mirrors fix GEOMETRIC ray convergence; wave diffraction Airy rings still remain around bright stars.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "parabola_fixes_diffraction"
                )
            ],
            revealExplanation: "Only a parabola (conic constant K = -1) equalizes total optical path length from a flat incoming wavefront across every mirror radius! On a 150-mm f/4 spherical mirror (K = 0), marginal outer rays bend too strongly and cross the axis 1.17 mm in front of paraxial rays—inflating geometric RMS spot radius past 50 µm instead of 0 µm!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .opticsLab,
            presetIdentifier: "newtonian_parabolic_vs_spherical",
            initialParameters: [
                "apertureMM": 150.0,
                "focalLengthMM": 600.0,
                "primaryMirrorConicConstant": -1.0,
                "primaryWavelengthNm": 546.07,
                "fieldAngleDeg": 0.0
            ],
            verificationGoalDescription: "Tune the Newtonian primary mirror conic constant to K = -1.00 and align the sensor at 600 mm until RMS spot radius shrinks below 12 µm.",
            verificationKind: .opticalSpotRadiusBelow(maxRmsMicrons: 12.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_opt04_hubble_conic_error",
            title: "Hubble-Style Under-Corrected Primary Mirror",
            brokenSubsystemDescription: "A 150-mm f/4 Newtonian reflector fails to focus stars tightly at any eyepiece position—every focus knob tweak swaps a sharp pinprick center inside a wide misty halo.",
            brokenParameterKey: "primaryMirrorConicConstant",
            injectedValue: -0.68,
            nominalValue: -1.00,
            clues: [
                FaultProbeClue(
                    id: "opt04_clue_conic",
                    telemetryKey: "Measured Conic Constant K",
                    observedReading: "-0.68 (Under-corrected Ellipsoid)",
                    expectedReading: "-1.00 (True Paraboloid)",
                    clueHint: "Mirror lies 32% short of full parabolic correction (like a null-corrector error)."
                ),
                FaultProbeClue(
                    id: "opt04_clue_lsa",
                    telemetryKey: "Longitudinal Spherical Focus Spread",
                    observedReading: "-0.38 mm (Rim focuses early)",
                    expectedReading: "0.00 mm across all zones",
                    clueHint: "Outer mirror zones converge ahead of the inner mirror core."
                ),
                FaultProbeClue(
                    id: "opt04_clue_rms",
                    telemetryKey: "Axial RMS Spot Radius / Strehl",
                    observedReading: "19.5 µm (Strehl 0.24)",
                    expectedReading: "0.0 µm geometric (Strehl > 0.99)",
                    clueHint: "Geometric spot blows far outside the 2.7 µm diffraction Airy core."
                )
            ],
            candidateFixes: [
                "Figure the primary mirror conic constant precisely to K = -1.00 (parabolic profile) so marginal and paraxial zones share one focus",
                "Swap the mirror glass type from Pyrex to fused silica",
                "Add a yellow chromatic filter ahead of the sensor",
                "Tilt the primary mirror 5 degrees off-axis"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "A mirror's optical reflection depends strictly on its surface geometry—NOT its internal glass material or wavelength! Because an under-corrected ellipsoid (K = -0.68) still bends rim rays tighter than center rays, figuring the surface to an exact paraboloid (K = -1.00) unites every zone at a single diffraction-limited focus."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["edge", "rim", "outer", "outside"],
                ["steep", "too much", "early", "short", "closer", "ahead"],
                ["center", "middle", "inner"],
                ["parabola", "flatten", "-1", "same", "point", "pinpoint"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["conic aspheric sagitta", "longitudinal spherical aberration", "Strehl ratio", "null corrector metrology"],
            circularEchoRoots: ["spherical aberration", "parabolic"],
            anchorQuantities: ["-1", "2 micrometers", "rim", "early", "same point"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "A round circle feels natural to polish, yet a circular mirror curves too steeply near its outer rim. Because the outer wall leans inward faster than the center, incoming parallel starlight bouncing off the rim turns too sharply and crosses the axis early—closer to the mirror than rays bouncing off the middle. Therefore, there is nowhere to put an eyepiece where both middle and rim rays look sharp together. Shaving just 2 micrometers off the rim flattens the circle gently into a parabola (K = -1), sending every zone cleanly to the exact same pinpoint.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .missionControlPeer,
        estimatedMinutes: 9
    )

    /// 【业务意图】：OPT-05 课程定义——以波动干涉与一阶贝塞尔函数艾里斑（Airy Disk）阐明瑞利/道斯衍射极限与中心遮拦对比度退化。
    /// 【边界条件】：基于 120 mm f/7.5 (900 mm 焦距) 望远镜在 550 nm 波长下 5.03 µm 艾里斑物理半径及 0.97″ 道斯极限计算。
    /// 【副作用说明】：纯静态只读常量。
    public static let opt05: FeynmanLesson = FeynmanLesson(
        id: "OPT-05",
        module: .telescopesOptics,
        orderInModule: 5,
        title: "Diffraction, Airy Disks & Dawes Limit",
        coreQuestion: "Even with a mathematically perfect parabolic mirror floating in outer space, why is every point-like star ALWAYS imaged as a blurry bullseye disk surrounded by faint rings?",
        feynmanHook: "Light is not tiny paintball pellets—it is waves sloshing through a round doorway! Slice a flat sea wave through the circular mouth of a telescope and ripples bend around the aperture rim, interfering into a central bright spot surrounded by bullseye rings whose width shrinks ONLY when you build a wider mirror.",
        keyEquationDisplay: "theta_Rayleigh = 1.22 * lambda / D  ;  R_Dawes = 116 / D_mm [arcsec]",
        intuitionBet: IntuitionBetPrompt(
            question: "Two equally bright close binary stars sit 1.0 arcsecond apart. An amateur points a flawless diffraction-limited 60-mm refractor at them (Dawes limit = 1.93″). What happens when he swaps in a stronger eyepiece to double magnification?",
            scenarioContext: "Green starlight (550 nm) diffracts at the 60-mm circular entrance pupil before ever reaching the eyepiece.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Higher magnification eventually separates the two stars cleanly once big enough for the eye",
                    rationale: "Eyepieces only enlarge the overlapping Airy disks already formed at the objective focal plane—never separating merged disks!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "magnification_beats_diffraction"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "Both stars remain merged as one elongated blob because diffraction at the 60-mm pupil physically overlaps their Airy peaks",
                    rationale: "Minimum angular blur 1.22·lambda/D is baked into the wave physics of the 60-mm diameter; only increasing D above ~120 mm shrinks the Airy disks apart!",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "The rings disappear if the mirror glass is repolished to a finer smoothness",
                    rationale: "Airy diffraction rings occur even for a theoretically zero-error mathematical aperture in vacuum.",
                    isCorrectHypothesis: false,
                    misconceptionTag: "airy_is_polish_defect"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Using a smaller 30-mm mask produces sharper pinpoint stars because fewer edge rays overlap",
                    rationale: "Halving aperture DOUBLES the angular width of the Airy disk, making stars 2× blurrier!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "smaller_aperture_sharper"
                )
            ],
            revealExplanation: "When a light wave passes through an opening of width D, wavefront portions separated by D interfere cleanly to a dark trough at angle ~1.22 lambda/D (described by the first-order Bessel function [2J1(u)/u]²). A 60-mm scope paints 2.3″ wide Rayleigh disks regardless of magnification, merging a 1.0″ double star forever until a >= 120-mm aperture shrinks each Airy bullseye below 1.0″!"
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .opticsLab,
            presetIdentifier: "airy_diffraction_limit",
            initialParameters: [
                "entrancePupilDiameterMM": 120.0,
                "focalLengthMM": 900.0,
                "primaryWavelengthNm": 550.0,
                "airyRadiusMicrons": 5.03,
                "secondaryObstructionRatio": 0.22
            ],
            verificationGoalDescription: "Align the diffraction-limited 120-mm f/7.5 Newtonian reflector until geometric spot radius converges inside the 5.0 µm Airy disk (<= 8 µm RMS).",
            verificationKind: .opticalSpotRadiusBelow(maxRmsMicrons: 8.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_opt05_central_obstruction_oversized",
            title: "Oversized Secondary Contrast Loss",
            brokenSubsystemDescription: "A reflector telescope shows pinpoint geometry geometrically, yet planetary belts and close binary companions drown in bright circular diffraction rings.",
            brokenParameterKey: "secondaryObstructionRatio",
            injectedValue: 0.62,
            nominalValue: 0.22,
            clues: [
                FaultProbeClue(
                    id: "opt05_clue_obs",
                    telemetryKey: "Secondary Mirror Diameter Ratio",
                    observedReading: "62% of Primary Aperture",
                    expectedReading: "20% – 25% of Primary",
                    clueHint: "Huge central block punches a wide donut hole into the circular pupil wavefront."
                ),
                FaultProbeClue(
                    id: "opt05_clue_ring",
                    telemetryKey: "Energy in Central Airy Disk vs Rings",
                    observedReading: "48% Core / 52% Rings",
                    expectedReading: "82% Core / 18% Rings",
                    clueHint: "Half the star's photons got dumped out of the center spot into blinding outer diffraction rings!"
                ),
                FaultProbeClue(
                    id: "opt05_clue_strehl",
                    telemetryKey: "Effective Diffraction Contrast (Strehl)",
                    observedReading: "0.56 (Degraded Contrast)",
                    expectedReading: "0.91 (Crisp)",
                    clueHint: "High central obstruction wrecks mid-frequency contrast just like moderate spherical error."
                )
            ],
            candidateFixes: [
                "Reduce secondary mirror obstruction ratio from 62% down to ~22% so >= 80% of diffracted light stays in the central Airy peak",
                "Switch primary mirror wavelength to 900 nm infrared",
                "Add a 2x Barlow lens ahead of the sensor to double magnification",
                "Change mirror coating reflectivity from 98% to 50%"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "Normally an unobstructed circular aperture packs 83.8% of star energy into the central Airy peak and just 7.2% into the first bright ring. Blocking 62% of the center diameter forces wave diffraction to spill half the energy into bloated diffraction rings—reducing companion contrast and planetary detail."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["wave", "waves", "ripple", "ripples"],
                ["hole", "opening", "doorway", "edge", "cut"],
                ["spread", "interfere", "rings", "bullseye", "blurry", "disk"],
                ["wider", "bigger", "larger", "shrink", "sharper"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["Bessel function J1", "Fourier pupil transform", "modulation transfer function", "Rayleigh criterion"],
            circularEchoRoots: ["diffraction", "airy disk"],
            anchorQuantities: ["wave", "rings", "1.22", "wider", "bullseye"],
            minimumWordCount: 44,
            maximumWordCount: 175,
            modelMasterAnswer: "Even with a flawless parabolic mirror in empty space, light behaves like ocean ripples rather than tiny paintballs. When a wide flat light wave squeezes through the circular mouth of a telescope, its edges spill and interfere with each other into a bright central spot ringed by faint bullseye halos—the Airy disk. Because that spreading angle grows as 1.22 times wavelength divided by mirror width, cranking up magnification merely zooms in on the same blurry rings. So only building a wider mirror packs more wave crests across the opening and shrinks the rings sharper.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .backyardStargazer,
        estimatedMinutes: 9
    )

    /// 【业务意图】：OPT-06 课程定义——终结课程主线，揭示口径面积平方集光力 (D²) 与极限分辨率为何远胜空洞倍率（Exit Pupil 退化规律）。
    /// 【边界条件】：对比 150 mm 口径与 60 mm 玩具望远镜 583x 空洞倍率下的出瞳直径（0.10 mm vs 1.50 mm）与表面亮度衰减。
    /// 【副作用说明】：纯静态只读常量。
    public static let opt06: FeynmanLesson = FeynmanLesson(
        id: "OPT-06",
        module: .telescopesOptics,
        orderInModule: 6,
        title: "Why Aperture Beats Raw Magnification",
        coreQuestion: "Why do department-store telescopes scream '675x Power!' on a tiny 60-mm tube—while experienced astronomers happily pay extra for a wide 150-mm or 200-mm mirror and moderate magnification?",
        feynmanHook: "Zooming in endlessly on a low-resolution thumbnail photo does not magically create sharp eyelashes—it just turns a small blurry square into a giant dim blurry poster! Your telescope's front aperture acts as both a photon bucket (growing as D²) and a sharpness ruler (1/D); pushing magnification past 2× aperture millimeters hits empty blur.",
        keyEquationDisplay: "M = f_obj / f_eye ; Collecting Area ∝ D^2 ; Exit Pupil = D / M ; M_max ≈ 2*D_mm",
        intuitionBet: IntuitionBetPrompt(
            question: "Compare a 60-mm telescope set to 150× magnification against a 150-mm telescope ALSO set to 150× magnification pointing at the Andromeda Galaxy (M31).",
            scenarioContext: "Magnification is identical (150×) on both telescopes; only front aperture diameter D differs by 2.5×.",
            options: [
                IntuitionBetOption(
                    id: "A",
                    title: "Both show M31 at identical brightness and sharpness because magnification is 150× on both",
                    rationale: "Confuses angular size with photon collection; the 150-mm scope grabs 6.25× more photons per second!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "magnification_brightens_galaxies"
                ),
                IntuitionBetOption(
                    id: "B",
                    title: "The 150-mm telescope packs 6.25× more light (surface brightness) into a 1.0-mm exit pupil vs 0.4-mm, with 2.5× sharper Airy resolution",
                    rationale: "At matching magnification, image brightness scales with D² (2.5² = 6.25×) and resolving limit scales with D (2.5× finer detail).",
                    isCorrectHypothesis: true
                ),
                IntuitionBetOption(
                    id: "C",
                    title: "Magnification is permanently fixed by a telescope's objective mirror and cannot be matched",
                    rationale: "Swapping eyepieces freely changes magnification M = f_obj / f_eye on any telescope!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "fixed_telescope_magnification"
                ),
                IntuitionBetOption(
                    id: "D",
                    title: "Longer focal length alone—even on a 60-mm tube—makes faint galaxies shine brighter",
                    rationale: "Longer focal length INCREASES magnification and SPREADS fixed photons over a wider area, making faint nebulae DIMMER!",
                    isCorrectHypothesis: false,
                    misconceptionTag: "longer_focal_brighter"
                )
            ],
            revealExplanation: "You can squeeze 600× magnification out of ANY soda-straw telescope just by popping in a tiny 1-mm eyepiece—turning galaxies pitch black and fuzzing Saturn into soup! Front aperture D alone sets BOTH light-gathering bucket area (pi D²/4, 6.25× brighter on 150 mm vs 60 mm) and sharpest diffraction detail (116/D arcseconds)."
        ),
        simulationSeed: LessonSimulationSeed(
            workbenchTarget: .opticsLab,
            presetIdentifier: "keplerian_aperture_vs_magnification",
            initialParameters: [
                "entrancePupilDiameterMM": 150.0,
                "objectiveFocalMM": 750.0,
                "eyepieceFocalMM": 10.0,
                "magnification": 75.0,
                "exitPupilMM": 2.0
            ],
            verificationGoalDescription: "Configure the 150-mm f/5 Keplerian telescope + eyepiece train to keep exit pupil >= 0.5 mm and RMS sensor spot under 18 µm.",
            verificationKind: .opticalSpotRadiusBelow(maxRmsMicrons: 18.0)
        ),
        faultChallenge: LessonFaultChallenge(
            id: "fault_opt06_empty_magnification_eyepiece",
            title: "Empty-Magnification Toy Eyepiece Trap",
            brokenSubsystemDescription: "A 60-mm f/11.7 beginner telescope is fitted with a 1.2-mm ultra-short eyepiece (plus Barlow) claiming 583× magnification, yet Jupiter turns dim, washed-out gray mush.",
            brokenParameterKey: "eyepieceFocalMM",
            injectedValue: 1.2,
            nominalValue: 10.0,
            clues: [
                FaultProbeClue(
                    id: "opt06_clue_mag",
                    telemetryKey: "Magnification vs Max Useful (2×D_mm)",
                    observedReading: "583x (Nearly 5× over 120x ceiling!)",
                    expectedReading: "70x (Optimal 10 mm eyepiece)",
                    clueHint: "Exceeding ~2x per millimeter of aperture merely blows up the blurred Airy diffraction pattern."
                ),
                FaultProbeClue(
                    id: "opt06_clue_pupil",
                    telemetryKey: "Exit Pupil Diameter (D / M)",
                    observedReading: "0.10 mm (Severe Eye Floaters & Dimness)",
                    expectedReading: "0.86 mm (Crisp High Contrast)",
                    clueHint: "Squeezing exit light into a 0.10 mm pinhole slashes extended surface brightness ~74x!"
                ),
                FaultProbeClue(
                    id: "opt06_clue_dawes",
                    telemetryKey: "60 mm True Resolution Limit",
                    observedReading: "1.93″ (Unchanged by eyepiece)",
                    expectedReading: "1.93″ (Needs wider D for finer detail)",
                    clueHint: "No eyepiece can add information the 60-mm objective never resolved."
                )
            ],
            candidateFixes: [
                "Swap to a practical 10-mm eyepiece (70x, 0.86 mm exit pupil) within the 2×D_mm ceiling—or upgrade aperture D to 150 mm",
                "Stack an extra 3× Barlow lens to push magnification to 1,750x",
                "Extend telescope tube length to 3,000 mm without widening the 60-mm front lens",
                "Use a blue colored filter to double photon capture"
            ],
            correctFixIndex: 0,
            postMortemExplanation: "A telescope collects photons strictly with its front lens/mirror area (D²) and resolves detail strictly by front diameter D. On a 60-mm lens, useful magnification caps around 120×; using a 10-mm eyepiece yields a bright, razor-sharp 70× view instead of dark empty magnification."
        ),
        rubric: FeynmanRubric(
            requiredConceptGroups: [
                ["area", "bucket", "collect", "photons", "bright", "squared"],
                ["detail", "resolve", "sharp", "blur", "diffraction"],
                ["empty", "dim", "spread", "poster", "zoom"],
                ["eyepiece", "magnification", "aperture", "mirror", "wide"]
            ],
            minimumCausalConnectors: 2,
            guardedJargonTerms: ["empty magnification threshold", "exit pupil irradiance", "Dawes diffraction ceiling", "etendue conservation"],
            circularEchoRoots: ["magnification", "aperture"],
            anchorQuantities: ["bucket", "squared", "2x", "poster", "150 mm"],
            minimumWordCount: 45,
            maximumWordCount: 180,
            modelMasterAnswer: "Magnification is cheap—you can force any tiny telescope to magnify 600 times simply by changing the eyepiece, just like zooming in forever on a blurry phone snapshot! Doing that merely blows up a faint blurry poster because a telescope's front mirror or lens is your photon bucket. Light collection grows with mirror area (width squared), so a 150 mm mirror catches over six times more light than a 60 mm scope, while its wider width simultaneously shrinks diffraction blur sharper. Beyond roughly 2x magnification per millimeter of width, extra zoom yields only dim empty blur.",
            passingThresholdScore: 73.0
        ),
        defaultAudience: .curiousTeen,
        estimatedMinutes: 8
    )

    /// 【业务意图】：模块六全部六节课程的顺序集合。
    /// 【边界条件】：严格保持 OPT-01 至 OPT-06 顺序。
    /// 【副作用说明】：无。
    public static let lessons: [FeynmanLesson] = [opt01, opt02, opt03, opt04, opt05, opt06]

    /// 【业务意图】：OPT-01 扩展解析与四张专属记忆卡片种子。
    public static let extOpt01: LessonStudyExtension = LessonStudyExtension(
        lessonID: "OPT-01",
        workedProblemPrompt: "Compute Snell refracted angle for 30° incidence into N-BK7 glass (n_d = 1.51680) and focal length of a symmetric R1 = +200 mm, R2 = -200 mm singlet.",
        derivationSteps: [
            WorkedDerivationStep(id: "opt01_s1", stepNumber: 1, expression: "v_glass = 299,792.5 / 1.51680 = 197,648 km/s (65.9% of c)", narrative: "Wave phase slows by a factor of 1/n inside optical crown glass."),
            WorkedDerivationStep(id: "opt01_s2", stepNumber: 2, expression: "sin(theta_2) = sin(30°) / 1.51680 = 0.32964 => theta_2 = 19.25°", narrative: "Ray pivots 10.75° inward toward the surface normal upon entry."),
            WorkedDerivationStep(id: "opt01_s3", stepNumber: 3, expression: "1/f = (1.51680 - 1)*(1/200 - 1/(-200)) = 0.005168 mm⁻¹ => f = 193.50 mm", narrative: "Thick lens center delays central wavefront phase so parallel waves converge at 193.5 mm.")
        ],
        quantitativeResultSummary: "In N-BK7 glass (n = 1.517), 30° incident rays bend to 19.25° toward the normal, focusing a symmetric 200-mm radius singlet at 193.5 mm.",
        historicalBreakthroughNote: "Willebrord Snellius discovered the sine law experimentally in 1621, and Pierre de Fermat later proved in 1662 that it emerges automatically whenever light picks the path of stationary (least) travel time!",
        prerequisiteLessonIDs: [],
        observatoryFieldTip: "Slide the refractive index and lens curvature inside the Optics Lab while inspecting wavefront optical path length (OPL = n · d) along center vs. edge rays.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "OPT-01",
                module: .telescopesOptics,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Use the marching-band analogy to explain why light bends toward the normal when entering glass from air—and how a convex lens makes rays meet.",
                backAnchorExplanation: "Light slows down in glass (v = c/n). When an angled wave enters glass, the first flank slows while the side still in air marches ahead, pivoting the ray inward. A thick-centered lens delays middle rays most, curving flat wavefronts into a focus.",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.6,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "OPT-01",
                module: .telescopesOptics,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A biconvex lens with +200 mm / -200 mm radii unexpectedly acts as a -357 mm diverging lens spraying rays outward. What material value broke?",
                backAnchorExplanation: "Refractive index dropped below 1.0 (to ~0.72), making (n - 1) negative in the lensmaker formula and bending rays away from the normal on entry.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.1,
                dayOffset: 1.5
            ),
            RecallCardSeed(
                lessonID: "OPT-01",
                module: .telescopesOptics,
                promptKind: .quantitativePrediction,
                frontQuestion: "Estimate the focal length of a symmetric thin glass lens (n = 1.50) whose front radius is +100 mm and back radius is -100 mm.",
                backAnchorExplanation: "1/f = (1.50 - 1)(1/100 + 1/100) = 0.50 × 0.020 = 0.010 mm⁻¹ => f = +100 mm (for n = 1.5, symmetric biconvex focal length equals R!).",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.4,
                dayOffset: 3.5
            ),
            RecallCardSeed(
                lessonID: "OPT-01",
                module: .telescopesOptics,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why can light undergo Total Internal Reflection when trying to exit glass back into air at shallow grazing angles, yet NEVER when entering glass from air?",
                backAnchorExplanation: "From slow glass into fast air, rays bend AWAY from the normal (sin theta_air = n·sin theta_glass). Once n·sin theta_glass exceeds 1.0 (past ~41.3° in N-BK7), no real air refraction angle satisfies Snell's law, trapping 100% of light inside!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.0,
                dayOffset: 6.0
            )
        ]
    )

    /// 【业务意图】：OPT-02 扩展解析与四张专属记忆卡片种子。
    public static let extOpt02: LessonStudyExtension = LessonStudyExtension(
        lessonID: "OPT-02",
        workedProblemPrompt: "Compare F-line (486.1 nm) to C-line (656.3 nm) longitudinal focal spread of a 200-mm singlet across N-BK7, N-SF11, and CaF2.",
        derivationSteps: [
            WorkedDerivationStep(id: "opt02_s1", stepNumber: 1, expression: "N-BK7 (Vd = 64.17): Delta f ≈ 200 / 64.17 = 3.12 mm", narrative: "Moderate crown dispersion still separates blue and red by over 3 millimeters!"),
            WorkedDerivationStep(id: "opt02_s2", stepNumber: 2, expression: "N-SF11 (Vd = 25.68): Delta f ≈ 200 / 25.68 = 7.79 mm", narrative: "Dense flint triples focal color smear when used alone as a singlet."),
            WorkedDerivationStep(id: "opt02_s3", stepNumber: 3, expression: "CaF2 Fluorite (Vd = 95.23): Delta f ≈ 200 / 95.23 = 2.10 mm", narrative: "Calcium fluoride crystal has ultra-high Abbe number, minimizing chromatic drift.")
        ],
        quantitativeResultSummary: "Single-lens longitudinal color error equals f / V_d (3.12 mm in N-BK7 vs 7.79 mm in N-SF11), with blue focusing closer due to UV electron resonance.",
        historicalBreakthroughNote: "Wolfgang von Sellmeier formulated his multi-pole oscillator dispersion equation in 1871 from classical Lorentz atomic-spring resonance, achieving five-decimal accuracy across visible and near-IR wavelengths.",
        prerequisiteLessonIDs: ["OPT-01"],
        observatoryFieldTip: "Toggle F-line (486 nm), d-line (588 nm), and C-line (656 nm) rays together in the Optics Lab to watch blue rays cross the optical axis ahead of red rays.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "OPT-02",
                module: .telescopesOptics,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why does blue light bend harder than red light through a simple glass lens, and what does a high Abbe number tell you?",
                backAnchorExplanation: "Bound glass electrons naturally resonate in the ultraviolet, so high-frequency blue waves shake them harder and slow down more than red—making blue focus closer to the lens. Higher Abbe number V_d means LESS color separation.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.3,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "OPT-02",
                module: .telescopesOptics,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A 200-mm singlet objective produces an extreme 7.79-mm separation between blue and red foci with Abbe number V_d = 25.68. Which inappropriate glass was loaded?",
                backAnchorExplanation: "Dense flint N-SF11 (Vd = 25.68) was mistakenly used for a singlet instead of crown N-BK7 (64.17) or fluorite CaF2 (95.23).",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.6,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "OPT-02",
                module: .telescopesOptics,
                promptKind: .quantitativePrediction,
                frontQuestion: "Using Delta f ≈ f / V_d, estimate the F-to-C longitudinal chromatic focal separation of a classic long 1,280-mm f/16 N-BK7 crown singlet (V_d = 64).",
                backAnchorExplanation: "1,280 / 64 = 20.0 mm! (Which explains why 17th-century astronomers like Huygens had to build giant 30-meter aerial crown telescopes to shrink f/# blur circles!)",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.9,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "OPT-02",
                module: .telescopesOptics,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "If longitudinal focal shift is f / V_d, why did 17th-century single-lens refractors need extraordinarily long focal lengths (f/30+) to tame purple halos?",
                backAnchorExplanation: "Wait—longitudinal shift f / V_d gets LARGER with f, so why does long f help? Because angular blur spot diameter at best focus is D / (2 · V_d) in width, which subtends a smaller ANGULAR halo (D / (2 f V_d)) when f grows huge!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 6.2,
                dayOffset: 7.0
            )
        ]
    )

    /// 【业务意图】：OPT-03 扩展解析与四张专属记忆卡片种子。
    public static let extOpt03: LessonStudyExtension = LessonStudyExtension(
        lessonID: "OPT-03",
        workedProblemPrompt: "Design an f = 600 mm Fraunhofer achromatic doublet combining N-BK7 crown (V1 = 64.17) and N-F2 flint (V2 = 36.37).",
        derivationSteps: [
            WorkedDerivationStep(id: "opt03_s1", stepNumber: 1, expression: "V1 - V2 = 64.17 - 36.37 = 27.80  ;  phi_total = 1/600 mm⁻¹", narrative: "Dispersion contrast between crown and flint enables simultaneous power and zero net dispersion."),
            WorkedDerivationStep(id: "opt03_s2", stepNumber: 2, expression: "phi_1 = (64.17/27.80)*phi = +2.308/600 => f_1 = +259.9 mm (Positive N-BK7)", narrative: "Crown element provides 2.31× net focal power with mild positive dispersion."),
            WorkedDerivationStep(id: "opt03_s3", stepNumber: 3, expression: "phi_2 = -(36.37/27.80)*phi = -1.308/600 => f_2 = -458.6 mm (Negative N-F2)", narrative: "Weaker negative flint cancels F–C dispersion identically: +2.308/64.17 - 1.308/36.37 = 0!")
        ],
        quantitativeResultSummary: "A +260 mm N-BK7 crown paired with a -459 mm N-F2 flint yields a 600 mm telescope objective uniting F and C rays within < 0.35 mm.",
        historicalBreakthroughNote: "Chester Moor Hall secretly crafted the first achromatic doublet in 1733 and John Dollond patented it in 1758 before Joseph von Fraunhofer refined precision glass melts in 1817—overturning Newton's pessimism about refractors.",
        prerequisiteLessonIDs: ["OPT-02"],
        observatoryFieldTip: "Switch preset from Spherical Singlet to Fraunhofer Achromatic Doublet to watch blue, green, and red rays collapse onto a single focal plane, then test CaF2 APO Triplet!",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "OPT-03",
                module: .telescopesOptics,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "How do two lenses made of dispersive glass cancel rainbow focus errors while still focusing starlight positively?",
                backAnchorExplanation: "You pair a strong positive mild-dispersion crown lens with a gentler negative high-dispersion flint lens. Because the negative flint carries higher dispersion per unit power, it cancels the crown's color spread completely while leaving plenty of net converging power.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.8,
                dayOffset: 0.5
            ),
            RecallCardSeed(
                lessonID: "OPT-03",
                module: .telescopesOptics,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An 80-mm doublet focuses at 198 mm instead of 600 mm and balloons F-to-C color spread to 14.2 mm. Which optical mistake occurred on the N-F2 flint?",
                backAnchorExplanation: "The N-F2 flint element was given positive convex curvature instead of negative concave diverging power, breaking the opposite-sign phi1/V1 + phi2/V2 = 0 condition.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.1,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "OPT-03",
                module: .telescopesOptics,
                promptKind: .quantitativePrediction,
                frontQuestion: "In an N-BK7 (V1=64) + N-F2 (V2=36) doublet of total focal length 600 mm, roughly how strong must the positive crown lens alone be (f1 = ?)?",
                backAnchorExplanation: "phi1/phi = V1/(V1 - V2) = 64 / 28 = 2.29 => f1 ≈ 600 / 2.29 ≈ +262 mm (balanced by a negative flint of f2 ≈ -467 mm)!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.7,
                dayOffset: 4.5
            ),
            RecallCardSeed(
                lessonID: "OPT-03",
                module: .telescopesOptics,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why do high-end telescope builders add a THIRD lens with fluorite (CaF2) to turn an achromat into an apochromat (APO)?",
                backAnchorExplanation: "An ordinary two-glass crown+flint doublet forces blue (F) and red (C) to meet, yet green (e) still sits slightly displaced ('secondary spectrum' ~f/2200) because glasses have mismatched nonlinear dispersion curves; adding CaF2 aligns THREE wavelengths cleanly.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 5.6,
                dayOffset: 7.0
            )
        ]
    )

    /// 【业务意图】：OPT-04 扩展解析与四张专属记忆卡片种子。
    public static let extOpt04: LessonStudyExtension = LessonStudyExtension(
        lessonID: "OPT-04",
        workedProblemPrompt: "Compute marginal longitudinal spherical aberration and rim polishing depth between a sphere (K=0) and parabola (K=-1) for a 150-mm f/4 mirror.",
        derivationSteps: [
            WorkedDerivationStep(id: "opt04_s1", stepNumber: 1, expression: "f = 600 mm => R = 2*f = 1,200 mm ; edge zone y = D/2 = 75 mm", narrative: "Fast f/4 primary mirror reflects rays across steep edge angles."),
            WorkedDerivationStep(id: "opt04_s2", stepNumber: 2, expression: "Spherical LSA (K=0): Delta f ≈ -y²/(8*f) = -5,625 / 4,800 = -1.17 mm", narrative: "Outer 75 mm rim focuses over a millimeter ahead of center rays, creating a 50+ µm RMS blur!"),
            WorkedDerivationStep(id: "opt04_s3", stepNumber: 3, expression: "Parabolic deepening (K=-1): Delta z = y⁴/(8*R³) = 3.16e7 / 1.38e10 = 2.29 µm", narrative: "Deepening the edge by just 2.29 microns unifies all radial zones to 0.00 µm geometric error.")
        ],
        quantitativeResultSummary: "Removing just 2.29 microns from the rim converts an f/4 150-mm sphere (1.17 mm focal smear) into an exact K=-1 paraboloid.",
        historicalBreakthroughNote: "Hubble's 2.4-m mirror suffered a nearly identical 2.2-micron edge conic error in 1990 due to a misspaced reflective null corrector—cured heroically in 1993 by installing COSTAR corrective optics in orbit!",
        prerequisiteLessonIDs: ["OPT-01"],
        observatoryFieldTip: "Load the Newtonian Parabolic Reflector preset and toggle Conic Constant from -1.0 to 0.0 while inspecting both marginal ray crossovers and the Spot Diagram.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "OPT-04",
                module: .telescopesOptics,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why can't a fast spherical mirror bring stars to a crisp focus—and what exact shape cures it?",
                backAnchorExplanation: "A circular sphere curves too steeply near its outer rim, over-bending edge rays to cross the axis early ahead of center rays. Flattening the rim gently into a parabola (K = -1) puts every zone's focus onto one exact point.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.1,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "OPT-04",
                module: .telescopesOptics,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "An axial Newtonian reflector shows a sharp core inside a 20 µm halo at every focus position, with measured conic constant K = -0.68. Diagnose the mirror defect.",
                backAnchorExplanation: "Under-corrected spherical aberration: rim mirror zones lag 32% short of full K = -1.00 parabolic figuring, focusing marginal rays 0.38 mm ahead of paraxial focus.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 4.7,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "OPT-04",
                module: .telescopesOptics,
                promptKind: .quantitativePrediction,
                frontQuestion: "Longitudinal spherical aberration scales as D² / f and transverse blur diameter scales as D³ / f² (∝ 1 / f/#³). How much worse is spherical blur on an f/4 mirror vs an f/8 mirror?",
                backAnchorExplanation: "Blur diameter scales inversely with (f/#)³: cutting f/8 to f/4 increases spherical blur by (8/4)³ = 8 times larger (which is why slow f/10 mirrors can stay spherical while fast f/4 mirrors MUST be parabolic)!",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.6,
                dayOffset: 4.5
            ),
            RecallCardSeed(
                lessonID: "OPT-04",
                module: .telescopesOptics,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Does a single parabolic primary mirror stay completely aberration-free for stars located far off-center near the edge of a wide eyepiece field?",
                backAnchorExplanation: "No! K = -1 eliminates axial spherical aberration strictly on-axis; off-axis rays tilt across the curved parabola and develop comet-shaped asymmetric flare called COMA (which Ritchey-Chretien telescopes tame using twin hyperboloids!).",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.5,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：OPT-05 扩展解析与四张专属记忆卡片种子。
    public static let extOpt05: LessonStudyExtension = LessonStudyExtension(
        lessonID: "OPT-05",
        workedProblemPrompt: "Compute physical Airy disk radius and Rayleigh/Dawes angular resolution for a 120-mm f/7.5 mirror at 550 nm green light.",
        derivationSteps: [
            WorkedDerivationStep(id: "opt05_s1", stepNumber: 1, expression: "r_Airy = 1.22 * lambda * (f/D) = 1.22 * 0.55 um * 7.5 = 5.03 um", narrative: "First Bessel dark ring sets a 10.1 µm bullseye floor on the focal sensor."),
            WorkedDerivationStep(id: "opt05_s2", stepNumber: 2, expression: "theta_Rayleigh = 1.22 * 550e-9 / 0.120 = 5.59e-6 rad = 1.15″", narrative: "Minimum angle where peak of star B lands on first dark ring of star A."),
            WorkedDerivationStep(id: "opt05_s3", stepNumber: 3, expression: "R_Dawes = 116 / 120 = 0.97″ (Empirical equal-star notch separation)", narrative: "Confirms aperture diameter D alone sets absolute angular resolving power.")
        ],
        quantitativeResultSummary: "A 120-mm f/7.5 scope produces a 5.03 µm Airy core radius and resolves ~1.0″ double stars regardless of magnification.",
        historicalBreakthroughNote: "George Biddell Airy derived the circular Bessel diffraction pattern in 1835 and W. R. Dawes empirically measured visual binary star limits in 1867—giving telescope makers the timeless 116 / D_mm benchmark.",
        prerequisiteLessonIDs: ["OPT-04"],
        observatoryFieldTip: "Inspect the Airy Radial Intensity plot alongside the geometric Spot Diagram in Optics Lab: diffraction-limited optics focus inside the Airy circle with Strehl >= 0.80.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "OPT-05",
                module: .telescopesOptics,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why does even a mathematically perfect mirror in space turn point-like stars into tiny bullseye disks with rings?",
                backAnchorExplanation: "Light travels as waves, and chopping a wavefront with a circular telescope opening causes wave diffraction around the rim. Those waves interfere into an Airy bullseye disk whose angular width 1.22·lambda/D shrinks only when you widen the mirror.",
                targetAudience: .curiousTeen,
                initialDifficulty: 4.2,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "OPT-05",
                module: .telescopesOptics,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A reflector passes geometric ray-tracing cleanly yet drops Strehl contrast to 0.56 and throws 52% of star energy out into diffraction rings. What mechanical ratio is oversized?",
                backAnchorExplanation: "Secondary central obstruction ratio is far too large (62% of primary diameter instead of ~22%), redirecting energy out of the central Airy peak into bright diffraction rings.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.0,
                dayOffset: 2.5
            ),
            RecallCardSeed(
                lessonID: "OPT-05",
                module: .telescopesOptics,
                promptKind: .quantitativePrediction,
                frontQuestion: "Using Dawes' limit (116 / D_mm arcseconds), roughly what aperture diameter is needed to split the famous 0.6″ binary star Gamma Virginis?",
                backAnchorExplanation: "D_mm ≈ 116 / 0.6 ≈ 193 mm (an 8-inch / 200-mm telescope cleanly resolves 0.58″ under steady seeing!).",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.5,
                dayOffset: 4.0
            ),
            RecallCardSeed(
                lessonID: "OPT-05",
                module: .telescopesOptics,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why does the Event Horizon Telescope need an array of radio dishes spanning Earth's 12,000-km diameter just to resolve a black hole shadow that Hubble (in optical light) cannot see?",
                backAnchorExplanation: "Diffraction angle equals 1.22·lambda/D! Radio waves at 1.3 mm are ~2,400× longer than 550-nm visible light, so achieving micro-arcsecond sharpness requires D thousands of kilometers wide via interferometry.",
                targetAudience: .missionControlPeer,
                initialDifficulty: 5.3,
                dayOffset: 6.5
            )
        ]
    )

    /// 【业务意图】：OPT-06 扩展解析与四张专属记忆卡片种子。
    public static let extOpt06: LessonStudyExtension = LessonStudyExtension(
        lessonID: "OPT-06",
        workedProblemPrompt: "Compare exit pupil, light collection area, and useful magnification cap between a 60-mm department-store refractor and a 150-mm f/5 reflector.",
        derivationSteps: [
            WorkedDerivationStep(id: "opt06_s1", stepNumber: 1, expression: "Area ratio = (150 / 60)^2 = 6.25x photon flux (+2.0 visual magnitudes deeper!)", narrative: "Photon bucket scales quadratically with front aperture diameter."),
            WorkedDerivationStep(id: "opt06_s2", stepNumber: 2, expression: "60 mm @ 583x (1.2 mm eye): Exit pupil = 60 / 583 = 0.10 mm (< 0.5 mm floor!)", narrative: "Empty magnification spreads fixed photons 74x dimmer across blown-up diffraction soup."),
            WorkedDerivationStep(id: "opt06_s3", stepNumber: 3, expression: "150 mm @ 75x (10 mm eye): Exit pupil = 150 / 75 = 2.00 mm ; M_max ≈ 2*150 = 300x", narrative: "Healthy 2 mm exit pupil balances crisp Airy resolution and bright deep-sky contrast.")
        ],
        quantitativeResultSummary: "A 150-mm aperture gathers 6.25× more photons and resolves 2.5× finer detail than 60 mm; pushing any telescope past 2× D_mm enters dim empty blur.",
        historicalBreakthroughNote: "From Galileo's 37-mm spyglass to William Herschel's 1.2-meter speculum reflector and today's 39-meter ELT, every major leap in astronomy was driven by aperture area D²—never eyepiece magnification!",
        prerequisiteLessonIDs: ["OPT-05"],
        observatoryFieldTip: "Test swapping eyepiece focal length and entrance pupil diameter in the Keplerian Refract + Eyepiece preset to watch exit pupil drop and Airy blur swell past useful bounds.",
        recallSeeds: [
            RecallCardSeed(
                lessonID: "OPT-06",
                module: .telescopesOptics,
                promptKind: .teachBackMicroPrompt,
                frontQuestion: "Why is a '675x Power!' sticker on a small 60-mm telescope a marketing trap—and why does aperture D win every time?",
                backAnchorExplanation: "Cranking magnification beyond ~2× aperture millimeters simply blows up a dim, already-blurred Airy disk like zooming endlessly on a tiny photo. Only wider aperture collects more light (D²) and shrinks diffraction blur sharper (1/D).",
                targetAudience: .curiousTeen,
                initialDifficulty: 3.6,
                dayOffset: 0.0
            ),
            RecallCardSeed(
                lessonID: "OPT-06",
                module: .telescopesOptics,
                promptKind: .faultSymptomIdentification,
                frontQuestion: "A 60-mm f/11.7 telescope fitted with an extreme eyepiece outputs 583x power and a 0.10-mm exit pupil, turning Saturn dark gray and blurry. What parameter needs swapping?",
                backAnchorExplanation: "Eyepiece focal length (1.2 mm) pushed magnification nearly 5× past the 120× useful limit; switching to a 10-mm eyepiece restores a bright 0.86-mm exit pupil at 70×.",
                targetAudience: .backyardStargazer,
                initialDifficulty: 4.1,
                dayOffset: 2.0
            ),
            RecallCardSeed(
                lessonID: "OPT-06",
                module: .telescopesOptics,
                promptKind: .quantitativePrediction,
                frontQuestion: "A backyard astronomer upgrades from an 80-mm refractor to a 240-mm Dobsonian reflector (3× wider diameter). How many times more starlight does the new mirror collect?",
                backAnchorExplanation: "Light-collecting area scales with D²: (240 / 80)² = 3² = 9.0 times more photons per second—making galaxies nearly 2.4 magnitudes brighter!",
                targetAudience: .backyardStargazer,
                initialDifficulty: 3.7,
                dayOffset: 3.5
            ),
            RecallCardSeed(
                lessonID: "OPT-06",
                module: .telescopesOptics,
                promptKind: .firstPrinciplesWhy,
                frontQuestion: "Why does NO optical telescope—not even a giant 10-meter Keck mirror—ever make an extended nebula's surface brightness brighter than what your unaided dark-adapted eye sees?",
                backAnchorExplanation: "By conservation of etendue (optical radiance), as aperture enlarges light flux by D², minimum magnification yielding an exit pupil matching your 7-mm dark-adapted eye pupil ALSO scales angular image area by D²—so surface brightness never exceeds naked-eye brightness (telescopes simply make faint tiny objects LARGE enough for your retina to detect!).",
                targetAudience: .missionControlPeer,
                initialDifficulty: 6.4,
                dayOffset: 7.5
            )
        ]
    )

    /// 【业务意图】：模块六全部六节学习扩展集合。
    public static let studyExtensions: [LessonStudyExtension] = [
        extOpt01, extOpt02, extOpt03, extOpt04, extOpt05, extOpt06
    ]
}
