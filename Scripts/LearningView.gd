class_name BathysLearningView
extends MarginContainer

const BOYLE_SOURCE := "https://www.grc.nasa.gov/www/BGH/boyle.html"
const SNELL_SOURCE := "https://openstax.org/books/university-physics-volume-3/pages/1-4-total-internal-reflection"
const SCENARIO := "one_more_poi"
const TOPICS := [[SCENARIO, "One more POI?"], ["boyle", "Boyle’s law"], ["snell", "Snell’s law"], ["dalton", "Dalton’s law"], ["henry", "Henry’s law"], ["density", "Water density"], ["gas_density", "Gas density"], ["diving_gases", "Scuba diving gases"], ["oxygen", "Oxygen toxicity"], ["narcosis", "Nitrogen narcosis"], ["buhlmann", "Bühlmann model"], ["cressi_rgbm", "Cressi RGBM"], ["counterdiffusion", "Counterdiffusion"], ["buoyancy", "Archimedes & buoyancy"], ["colour", "Colour underwater"], ["charles", "Charles’s law"], ["ideal_gas", "Ideal gas law"], ["real_gas", "Real gases & compressibility"], ["joule_thomson", "Joule–Thomson & cooling"], ["fick", "Fick’s law & gas exchange"], ["viscosity", "Dynamic viscosity"], ["flow", "Laminar & turbulent flow"], ["heat_transfer", "Heat transfer"], ["thermal_properties", "Heat capacity & conductivity"], ["sound", "Sound in water"], ["caustics", "Water caustics"], ["venturi", "Venturi effect"], ["diaphragm", "Diaphragms & springs"], ["restriction", "Restrictions & check valves"], ["compression", "Compression & heat"], ["first_stage", "Regulator first stage"], ["second_stage", "Regulator second stage"], ["spg", "SPG & Bourdon tube"], ["bcd_inflator", "BCD inflator"], ["compressor", "Scuba compressor"], ["repeat_dives", "Repeat dives"], ["altitude_dives", "Altitude dives"], ["gas_redundancy", "Thirds & backup"]]
const CATEGORIES := [["Physics of diving", ["boyle", "charles", "ideal_gas", "real_gas", "joule_thomson", "snell", "colour", "caustics", "dalton", "henry", "density", "buoyancy", "diving_gases", "gas_density", "viscosity", "flow", "heat_transfer", "thermal_properties", "sound"]], ["Physiology", ["fick", "oxygen", "narcosis"]], ["Models & risk", ["buhlmann", "cressi_rgbm", "counterdiffusion", "repeat_dives", "altitude_dives", "gas_redundancy"]], ["Scuba equipment", ["venturi", "diaphragm", "restriction", "compression", "first_stage", "second_stage", "spg", "bcd_inflator", "compressor"]]]
const REGULATOR_SOURCE := "https://scubapro.johnsonoutdoors.com/sites/default/files/2022-08/SP_17642_RevM_Reg_Manual_202107_EN.pdf#page=6"
const PHYSICS_SECTIONS := {
	"Gases & pressure": ["diving_gases", "boyle", "dalton", "henry", "gas_density", "ideal_gas", "real_gas"],
	"Optics": ["snell", "colour", "caustics"],
	"Density & buoyancy": ["density", "buoyancy"],
	"Flow & sound": ["viscosity", "flow", "sound"],
	"Heat & temperature": ["charles", "joule_thomson", "heat_transfer", "thermal_properties"],
}
const REPEAT_DIVES := {
	"diagram": preload("res://Scripts/RepeatDivesDiagram.gd"),
	"title": "Repeat dives",
	"hint": "Drag the profile corners to edit. Move the marker to inspect Dive 2.",
	"formula": "CNS remaining = previous CNS × 0.5^(surface minutes / 90)",
	"explanation": "Each dive has its own depth, bottom time and gas. Dive 2 is identical in both comparison columns. Carryover keeps the nitrogen and oxygen exposure from Dive 1. Fresh start resets the tissues to equilibrium and the CNS index to zero. If you treat the second dive as independent, the fresh-start traces can understate both modeled exposures.",
	"connection": "During the surface interval each tissue off-gasses at its own rate. A longer break also reduces the modeled CNS index. The dashed traces show only Dive 2 with a fresh start. The three timeline sections use separate time scales so the shorter dives stay readable.",
	"limits": "Illustrative profiles with a fixed two-minute descent and four-minute ascent. The tissue plot shows total nitrogen plus helium in compartment 5. Amber profile values flag oxygen outside the lesson limits of 0.16–1.60 bar. The ceiling uses Bühlmann ZH-L16C at a fixed 85% gradient factor. The profile keeps drawing past any ceiling. CNS uses the app’s oxygen exposure rates and an assumed 90-minute surface half-life. These values do not predict an individual diver’s risk or establish a safe surface interval.",
	"extra_source": ["CNS recovery model", "https://www.shearwater.com/wp-content/uploads/2019/01/Perdix-Operating-Instructions-Manual.pdf#page=24"],
}
const RISK_LESSONS := {
	"counterdiffusion": {
		"diagram": preload("res://Scripts/CounterdiffusionDiagram.gd"),
		"title": "Isobaric counterdiffusion",
		"hint": "Pick a switch, then play or scrub the exchange.",
		"formula": "Dissolved concentration = solubility × gas tension\n\nNitrogen pressure step = |change in N₂ fraction| × ambient pressure",
		"explanation": "Isobaric means constant ambient pressure. After a helium-to-nitrogen switch, N₂ may enter while He leaves. When their effective transfer times differ, the sum of gas tensions can rise temporarily. Try equal exchange rates for the same mixtures and compare the white trace with ambient pressure.\n\nIn the Burton-only example, N₂ rises by 10 percentage points and the pressure step is 0.40 bar. Drag the diver deeper to see that step grow. The BSAC-only example reverses the same switch at 50 m. The step is 0.60 bar, and a fall in N₂ is outside Burton’s rule.",
		"connection": "Diffusivity describes how fast a gas spreads through a medium. Solubility describes how much dissolves at a given tension. The bars compare coefficients from a published aqueous inner-ear model. Helium diffuses faster in that medium. The slower helium washout setting represents effective transport through different paths, not an intrinsic diffusion coefficient. Burton’s heuristic uses lipid solubility, which differs from the aqueous example.",
		"limits": "The exchange uses one illustrative compartment, initial equilibrium and fixed effective half-times of 2 min for N₂ and 2 or 12 min for He. The plotted sum includes only these two inert gases and is a teaching example. Burton compares an N₂ rise with one fifth of the He drop in percentage points. The BSAC open-circuit mixed-gas guidance uses an approximately 0.5 bar N₂ partial-pressure differential at the switch. These checks are heuristics. They do not determine whether a switch is safe.",
		"extra_sources": [
			["Steve Burton’s 1:5 rule", "https://scubaengineer.com/isobaric_counter_diffusion.htm"],
			["BSAC open-circuit mixed-gas guidance", "https://www.bsac.com/advice-and-support/technical-diving/gas-density-tables/bsac-recommended-diving-gas-mixtures-for-open-circuit-diving/"],
		],
	},
	"diving_gases": {
		"diagram": preload("res://Scripts/DivingGasesDiagram.gd"),
		"title": "Scuba diving gases",
		"hint": "Pick a gas, then move the diver to compare it at depth.",
		"formula": "Partial pressure = gas fraction × absolute pressure\n\nIdeal gas density = absolute pressure × molar mass ÷ (R × absolute temperature)",
		"explanation": "Air is mostly nitrogen and oxygen, with about 0.93% argon and smaller traces. The air preset rounds this to 21% O₂ and 79% N₂. Nitrox raises the oxygen fraction. Trimix contains O₂, N₂ and He. Heliox contains O₂ and He. Equal oxygen fractions give equal oxygen partial pressures at the same depth, even as helium lowers density.",
		"connection": "Hydrogen and neon mixes have been studied for deep diving. Hydrogen is very light and flammable, and the evidence from a deep rebreather case is limited. Crude neon is a historical neon–helium feedstock whose composition can vary. Argon is a drysuit inflation gas, separate from breathing gas. Lower conductivity alone does not establish a whole-suit warmth benefit.",
		"limits": "The trace samples are illustrative concentrations. The same ppm gives a higher partial pressure as ambient pressure rises. Carbon dioxide retention or rebreathing is a separate source of exposure. Gas quality also includes moisture, oil mist, hydrocarbons and particles. The scene uses an ideal gas at 20 °C and a rounded depth-to-pressure conversion. It gives neither gas-quality limits nor dive planning outputs.",
		"extra_sources": [
			["Hydrogen case report", "https://pubmed.ncbi.nlm.nih.gov/38507913/"],
			["U.S. Navy crude neon research", "https://diving-rov-specialists.com/index_htm_files/scient-a_72-neon-decompression.pdf#page=6"],
			["Argon drysuit study", "https://pmc.ncbi.nlm.nih.gov/articles/PMC3710141/"],
			["Breathing-gas contamination", "https://world.dan.org/safety-prevention/diver-safety/psa/breathing-gas-contamination/"],
		],
	},
	"cressi_rgbm": {
		"diagram": preload("res://Scripts/RgbmDiagram.gd"),
		"title": "Cressi RGBM · Michelangelo",
		"hint": "Drag the amber corner to change the dive. Set the gas at the cylinder.",
		"formula": "At constant inspired pressure:\n\nP(t) = Pᵢ + (P₀ − Pᵢ) × 2^(−t/T½)\n\nSupersaturation gradient = tissue inert-gas pressure − ambient pressure",
		"explanation": "Cressi describes a Haldane-based model with nine compartments spanning 2.5 to 480 minutes. The bars show dissolved nitrogen and the dashed line shows inspired nitrogen. The history buttons show residual dissolved gas at the start. Wienke’s RGBM also models how some repetitive and multiday exposures can reduce the allowable gradient. The gas selector uses one air or nitrox mix. Previous dives use air.",
		"connection": "The violet reference ceiling uses Bathys’s Bühlmann ZH-L16C model at GF 100/100 on the same exposure. Increase bottom time or depth until the direct ascent crosses the line. That is the transition to decompression for this benchmark. SF0 is Cressi’s default. SF0, SF1 and SF2 affect the illustrative allowance. The Michelangelo can suggest an optional, profile-dependent deep stop during dives with decompression. Here, drag the teal corner to compare a pause with the dashed alternative. Some compartments release gas during a pause while others still absorb it.",
		"limits": "Cressi publishes the compartment count and half-time range. The intermediate half-times, SF reductions, histories and optional pause in this lesson are teaching examples. The violet line is a Bühlmann benchmark. The lesson provides conceptual comparisons, and the editable profile is independent of the dive planner.",
		"extra_source": ["Wienke’s RGBM paper", "https://doi.org/10.1016/0020-7101(90)90048-Y"],
	},
	"altitude_dives": {
		"diagram": preload("res://Scripts/AltitudeDiveDiagram.gd"),
		"title": "Altitude dives",
		"hint": "Lift the lake or move the diver",
		"formula": "Pressure at depth = surface pressure + water pressure\n\nAscent pressure ratio = absolute pressure at depth ÷ surface pressure",
		"explanation": "Raise the lake and compare the same depth with sea level. The water adds the same pressure in both lakes. At altitude, the lower starting pressure makes the change on ascent larger in relative terms, even though absolute pressure at depth is lower.",
		"connection": "Both the drive up to a high lake and a climb to higher altitude after a dive change the pressure around the diver. Tissue inert gas takes time to adjust. Altitude diving also changes the reference pressure used by depth gauges and decompression models.",
		"limits": "Standard atmosphere and fresh water at 1,000 kg/m³. Weather can change actual surface pressure. The pressure ratio illustrates the physics. Acclimatization, tissue loading and decompression schedules are outside this experiment.",
		"extra_source": ["Standard atmosphere", "https://www1.grc.nasa.gov/beginners-guide-to-aeronautics/earth-atmosphere-equation-metric/"],
	},
	"gas_redundancy": {
		"diagram": preload("res://Scripts/GasRedundancyDiagram.gd"),
		"title": "Thirds & gas redundancy",
		"hint": "Move the team. Try losing a supply, then add a backup.",
		"formula": "Gas margin = usable team gas at the turn − gas required for both divers to exit",
		"explanation": "Thirds allocate gas to the outbound leg, the return and a reserve. Drag the team to see its gas fall. Trigger a failure at the turn: Diver B loses their primary supply, then uses a separate backup if one is available. Diver A supplies any remaining shortfall for as long as their own gas lasts.",
		"connection": "Switch on the slower exit to see how each diver’s extra demand eats into the reserve. A genuinely independent supply stays available when the primary supply fails. Two second stages fed by the same cylinder still share that cylinder’s gas. The team must be able to supply both divers through an exit. Different cylinder sizes, breathing rates or exit conditions can call for a more conservative approach.",
		"limits": "The divers start with equal gas amounts in abstract units. The backup option splits the same total between two supplies, and the model draws from them evenly until the failure. The slower exit uses 50% more gas per diver. Real gas matching, stress, depth, ascent and decompression are outside the experiment.",
		"extra_source": ["Team gas requirements", "https://gue.com/files/Standards_and_Procedures/GUE-Standards-v10.4.pdf#page=13"],
	},
}
const EQUIPMENT := {
	"compressor": {
		"diagram": preload("res://Scripts/CompressorDiagram.gd"),
		"title": "Scuba compressor",
		"hint": "Scrub the pistons or play. Tap the fan to compare.",
		"formula": "During a closed stroke: p V^γ = constant",
		"explanation": "As a piston moves down, the gas left in the cylinder expands. Once cylinder pressure reaches the inlet pressure, the intake valve admits air. On the upstroke the intake valve closes and the piston compresses the trapped air. The discharge valve opens when cylinder pressure reaches the downstream pressure.",
		"connection": "The intercooler removes heat from the first stage’s discharge before it reaches the smaller second stage. Switch the fan off to compare the inlet temperatures. The two cylinders show the first two stages of a larger breathing-air compressor.",
		"limits": "Illustrative ideal-air model with fixed pressure ratios and receiver pressures. The crank phases and cooling strength are schematic. Filtration, final cylinder filling, and the dynamics of the valves and connecting pipes are outside the model.",
		"extra_source": ["Breathing-air compressor example", "https://www.bauercomp.com/products/breathing-air/engine-driven"],
	},
	"bcd_inflator": {
		"diagram": preload("res://Scripts/BcdInflatorDiagram.gd"),
		"title": "BCD inflator",
		"hint": "Change depth, then hold + or −",
		"formula": "With both valves shut and the bladder slack: p V ≈ constant",
		"explanation": "The inflate button opens the spring-loaded supply valve. Air from the regulator’s low-pressure hose flows into the bladder. The deflate button opens a separate path from the bladder to the vent. Releasing either button lets its spring close the valve.",
		"connection": "At depth, higher water pressure compresses the trapped air. If the bladder is full, more air or an ascent can raise the internal pressure above the water pressure. The spring-loaded relief valve opens automatically when that difference reaches its threshold.",
		"limits": "Isothermal model with an approximate pressure gain of one bar per ten metres. The 12 L capacity, fabric pressure and relief threshold are illustrative. Both readings are absolute pressures. This scene assumes gas can reach the vents.",
	},
	"spg": {
		"diagram": preload("res://Scripts/SpgDiagram.gd"),
		"title": "SPG & Bourdon tube",
		"hint": "Turn the cylinder dial and follow the tube tip",
		"formula": "Pressure difference = pressure inside the tube − pressure in the case",
		"explanation": "The high-pressure hose feeds the fixed end of the hollow tube. As the pressure increases, the oval cross-section rounds out and the curved tube straightens slightly. Its sealed tip pulls the link, swinging the toothed sector. The sector turns the smaller pinion and the needle on its shaft. Lowering pressure lets the tube spring back.",
		"connection": "An SPG is a submersible pressure gauge. The cutaway uses the classic curved tube and gear arrangement. Actual high-pressure SPGs may use a spiral, helical or other tube geometry.",
		"limits": "The cutaway exaggerates the motion and uses an illustrative 0–300 bar scale. The link keeps its length and the gear ratio sets the needle rotation. The model omits damping, friction and calibration tolerances.",
		"extra_source": ["Scuba gauge example", "https://www.wika.com/media/Data-sheets/Pressure/Pressure-gauges/ds_pm0231_en_co.pdf"],
	},
	"first_stage": {
		"diagram": preload("res://Scripts/FirstStageDiagram.gd"),
		"title": "Regulator first stage",
		"hint": "Move the diver, turn the dial or scrub the breath",
		"formula": "Hose pressure = ambient pressure + intermediate pressure above ambient",
		"explanation": "Inhalation draws gas from the hose. As hose pressure dips, water pressure and the main spring move the diaphragm inward. The pin unseats the high-pressure valve. Gas enters the hose, and when demand ends the recovered pressure lets the valve close.",
		"connection": "Move deeper and compare the absolute hose and water pressures. The hose follows the ambient pressure so it can feed the second stage. Change cylinder pressure to see why the outlet of this balanced design stays near the same pressure at the same depth.",
		"limits": "Simplified balanced diaphragm design. A nominal 9.5 bar above ambient and the small breathing-related pressure drop are illustrative. The chart shows absolute pressures. The cutaway exaggerates the travel of the parts and omits low-supply behaviour.",
	},
	"second_stage": {
		"diagram": preload("res://Scripts/SecondStageDiagram.gd"),
		"title": "Regulator second stage",
		"hint": "Scrub a breath or hold the purge button",
		"formula": "Pressure difference = case pressure − ambient pressure",
		"explanation": "On inhalation, pressure inside the case falls slightly below the surrounding water pressure. The diaphragm pushes the lever, opening the spring-loaded demand valve. As the pressure difference falls back toward zero, the spring reseats the valve.",
		"connection": "On exhalation the case pressure rises above ambient and opens a separate one-way exhaust flap. The inlet stays shut. The dashed lines mark the two breathing thresholds. Pressing purge mechanically pushes the diaphragm inward; the incoming air then pushes water out through the exhaust. Use the droplet button to refill the case.",
		"limits": "Illustrative demand valve with a scripted breath cycle. Depth shifts the absolute case and water pressures together. The pressure differences and part travel are illustrative. This model omits Venturi assistance, diaphragm orientation and the effect of flow on breathing effort.",
	},
	"diaphragm": {
		"diagram": preload("res://Scripts/DiaphragmDiagram.gd"),
		"title": "Pressure differences, diaphragms & springs",
		"hint": "Move either pressure grip or stiffen the spring",
		"formula": "F = (pL − pR) A\n\nx = F / k",
		"explanation": "The diaphragm moves towards the lower pressure. At equal pressures the forces cancel. Increasing the spring stiffness reduces the movement for the same pressure difference. At a travel stop, the housing carries the remaining load.",
		"connection": "A first stage senses intermediate pressure relative to the surrounding water. A second stage responds to a small difference across its diaphragm. An SPG measures cylinder pressure above its reference. The same idea of comparing two pressures applies to all three.",
		"limits": "The two chamber values are absolute pressures. This model uses a 1,000 mm² effective area, a linear centring spring and hard travel stops. It omits gas flow, friction and regulator valve feedback.",
		"extra_source": ["Pressure and force ↗", "https://openstax.org/books/university-physics-volume-1/pages/14-1-fluids-density-and-pressure"],
	},
	"restriction": {
		"diagram": preload("res://Scripts/RestrictionDiagram.gd"),
		"title": "Flow restrictions & check valves",
		"hint": "Drag the opening or backpressure grip",
		"formula": "Flow through an orifice: Q = C A √(2 Δp / ρ)",
		"explanation": "A smaller opening passes less flow. Raise backpressure above supply pressure to reverse the flow through an open restriction. With the check valve in place, reverse flow stops. Forward flow starts once supply exceeds backpressure by more than the cracking pressure.",
		"connection": "The openings in inflator and purge valves limit flow. Check valves in a piston compressor open during the appropriate part of each stroke and block flow in the other direction.",
		"limits": "Steady, incompressible water with fixed supply pressure, a discharge coefficient of 0.62 and an ideal check valve modelled with a 2 kPa cracking threshold. Real gas flow can also depend on density changes and can choke.",
		"extra_source": ["Check valve reference ↗", "https://www.swagelok.com/downloads/webcatalogs/EN/MS-13-226.pdf"],
	},
	"compression": {
		"diagram": preload("res://Scripts/CompressionDiagram.gd"),
		"title": "Compression & heat",
		"hint": "Push the piston, then let the gas cool",
		"formula": "Fast stroke: p V^γ = constant\n\nAt room temperature: p V = constant",
		"explanation": "Pushing the piston does work on the gas. During a fast stroke, its temperature and pressure rise. Release the piston and it stays in place: heat leaves the gas and pressure drops while the volume stays fixed. The warmer and cooler paths are both shown on the chart.",
		"connection": "Compressors can split a large pressure rise into stages and cool the gas between them. After a warm fill, a rigid cylinder can show a lower pressure once the gas cools, even with the same amount of gas inside.",
		"limits": "A sealed 1 L ideal air sample starts at 20 °C and 1 bar absolute. Piston motion is modelled as reversible and adiabatic (γ = 1.4). With the piston still, the gas returns exponentially to room temperature. The animation uses an illustrative cooling time.",
	},
}
const SOURCES := {
	"counterdiffusion": "https://pubmed.ncbi.nlm.nih.gov/12562679/",
	"diving_gases": "https://dan.org/alert-diver/article/breathing-gases/",
	"cressi_rgbm": "https://www.cressiusa.com/easyUp/file/instructions/Cressi_michelRaffa_EN.pdf",
	"altitude_dives": "https://dan.org/alert-diver/article/altitude-and-decompression-sickness/",
	"gas_redundancy": "https://dan.org/alert-diver/article/dive-safety-its-no-accident/",
	"repeat_dives": "https://dan.org/health-medicine/health-resource/dive-medical-reference-books/decompression-sickness/use-of-dive-computers/",
	"compressor": "https://www.atlascopco.com/content/dam/brands/ABAC/manuals/ABAC%20TECH_ATH_2-20_Instruction_Book_EN_Robassomero_2920721420.pdf#page=18",
	"bcd_inflator": "https://scubapro.johnsonoutdoors.com/sites/default/files/2022-09/sp_stek_manual_en.pdf#page=34",
	"spg": "https://www.wika.com/media/Technical-information/English/ds_in0001_en_co.pdf",
	"first_stage": REGULATOR_SOURCE,
	"second_stage": "https://patents.google.com/patent/US5035238A/en",
	"diaphragm": "https://openstax.org/books/university-physics-volume-1/pages/12-4-elasticity-and-plasticity",
	"restriction": "https://www.usbr.gov/tsc/techreferences/mands/wmm/chap09_05.html",
	"compression": "https://openstax.org/books/university-physics-volume-2/pages/3-6-adiabatic-processes-for-an-ideal-gas",
	"venturi": "https://openstax.org/books/university-physics-volume-1/pages/14-6-bernoullis-equation",
	"caustics": "https://graphics.stanford.edu/~renng/class/cs348b/",
	"viscosity": "https://www.grc.nasa.gov/WWW/winddocs/user/keywords/viscosity.html",
	"flow": "https://openstax.org/books/university-physics-volume-1/pages/14-7-viscosity-and-turbulence",
	"heat_transfer": "https://openstax.org/books/university-physics-volume-2/pages/1-6-mechanisms-of-heat-transfer",
	"thermal_properties": "https://openstax.org/books/chemistry-atoms-first/pages/9-1-energy-basics",
	"sound": "https://resource.npl.co.uk/acoustics/techguides/soundseawater/",
	"fick": "https://openstax.org/books/anatomy-and-physiology-2e/pages/22-4-gas-exchange",
	"charles": "https://openstax.org/books/chemistry/pages/9-2-relating-pressure-volume-amount-and-temperature-the-ideal-gas-law",
	"ideal_gas": "https://openstax.org/books/college-physics/pages/13-3-the-ideal-gas-law",
	"real_gas": "https://openstax.org/books/chemistry-2e/pages/9-6-non-ideal-gas-behavior",
	"joule_thomson": "https://interaktiv.chemie.uni-mainz.de/vpcgp/jt-man.en.html",
	"colour": "https://openaccess.thecvf.com/content_cvpr_2018/html/Akkaynak_A_Revised_Underwater_CVPR_2018_paper.html",
	"buoyancy": "https://openstax.org/books/university-physics-volume-1/pages/14-4-archimedes-principle-and-buoyancy",
	"boyle": BOYLE_SOURCE, "snell": SNELL_SOURCE,
	"dalton": "https://openstax.org/books/chemistry-2e/pages/9-3-stoichiometry-of-gaseous-substances-mixtures-and-reactions",
	"henry": "https://openstax.org/books/chemistry/pages/11-3-solubility",
	"density": "https://www.vliz.be/imisdocs/publications/ocrd/122840.pdf",
	"oxygen": "https://dan.org/health-medicine/health-resources/diseases-conditions/oxygen-toxicity/",
	"narcosis": "https://dan.org/alert-diver/article/breathing-gases/",
	"gas_density": "https://dan.org/alert-diver/article/performance-under-pressure/",
	"buhlmann": "https://www.shearwater.com/wp-content/uploads/2022/05/Petrel-3_Technical_Manual_RevB.pdf"}
var dalton_depth: float = 20.0
var oxygen_percent: float = 21.0
var helium_percent: float = 0.0
var gas_pressure: float = 3.0
var half_times: float = 1.0
var temperature_c: float = 20.0
var salinity: float = 0.0
var extra_controls: Dictionary = {}
var extra_sliders: Dictionary = {}
var extra_values: Dictionary = {}
var presentation: BathysLessonPresentation
var navigation_heading: Label
var topic_scroll: ScrollContainer
var lesson_scroll: ScrollContainer
var topic_stack: VBoxContainer
var topic_picker: OptionButton
var exchange_view: BathysExchangeLesson
var mask_view: BathysMaskLesson
var snell_mask: bool = false
var snell_tabs: HFlowContainer
var snell_buttons: Array[Button] = []
var transport_view: BathysTransportLessons
var thermal_view: BathysThermalLessons
var optics_view: BathysOpticsLesson
var buoyancy_view: BathysBuoyancyLesson
var breathing_view: BathysBreathingLessons
var buhlmann_view: BathysBuhlmannLesson
var caustics_view: BathysCausticsLesson
var venturi_view: VBoxContainer
var venturi_diagram: BathysLessonDiagram
var venturi_notes: Array[Control] = []
var equipment_views: Dictionary = {}
var repeat_view: Dictionary
var risk_views: Dictionary = {}
var site: BathysSite
var scenario_view: BathysPoiScenarioView
var standard_sections: Array[Control] = []
var lesson: String = "boyle"
var depth_m: float = 10.0
var angle_deg: float = 30.0
var from_water: bool = false
var layout: BoxContainer
var navigation: PanelContainer
var topic_buttons: Dictionary = {}
var topic_section_headers: Dictionary = {}
var topic_sections: Dictionary = {}
var title_label: Label
var intro_label: Label
var diagram: BathysScienceLessonDiagram
var control_label: Label
var control_value: Label
var slider: HSlider
var presets: HBoxContainer
var direction_picker: OptionButton
var critical_button: Button
var readouts: GridContainer
var readout_titles: Array[Label] = []
var readout_values: Array[Label] = []
var formula_label: Label
var insight_label: Label
var relevance_label: Label
var assumptions_label: Label
var source_button: LinkButton

func _ready() -> void:
	name = "LearningView"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		add_theme_constant_override("margin_" + side, 8)
	layout = BoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	add_child(layout)
	navigation = BathysUiStyle.panel(BathysUiStyle.PANEL, 12)
	layout.add_child(navigation)
	var nav := BathysUiStyle.column(navigation, 12)
	navigation_heading = label("LEARN & EXPLORE", 12, BathysUiStyle.AQUA)
	nav.add_child(navigation_heading)
	var group := ButtonGroup.new()
	topic_scroll = ScrollContainer.new()
	topic_scroll.name = "LessonNavigationScroll"
	topic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	topic_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	topic_scroll.follow_focus = true
	nav.add_child(topic_scroll)
	topic_stack = BathysUiStyle.column(topic_scroll, 8)
	topic_picker = OptionButton.new()
	topic_picker.name = "CompactTopics"
	topic_picker.fit_to_longest_item = false
	topic_picker.clip_text = true
	topic_picker.item_selected.connect(func(index: int) -> void: select_lesson(str(TOPICS[topic_picker.get_item_id(index)][0])))
	nav.add_child(topic_picker)
	add_topic_group("Scenarios", [SCENARIO], topic_stack, group)
	for category: Array in CATEGORIES:
		var caption: Label = BathysUiStyle.wrapped(str(category[0]), 12, BathysUiStyle.AQUA)
		caption.name = "Category_" + str(category[0]).replace(" ", "_")
		topic_stack.add_child(caption)
		if str(category[0]) == "Physics of diving":
			for section: String in PHYSICS_SECTIONS:
				var header := Button.new()
				header.text = section
				header.alignment = HORIZONTAL_ALIGNMENT_LEFT
				header.toggle_mode = true
				header.custom_minimum_size.y = 36
				topic_stack.add_child(header)
				var block := VBoxContainer.new()
				block.add_theme_constant_override("separation", 6)
				topic_stack.add_child(block)
				header.toggled.connect(func(open: bool) -> void:
					set_topic_section_open(header, block, open))
				set_topic_section_open(header, block, false)
				topic_section_headers[section] = header
				add_topic_group(section, PHYSICS_SECTIONS[section], block, group)
				for key: String in PHYSICS_SECTIONS[section]:
					topic_sections[key] = header
		else:
			add_topic_group(category[0], category[1], topic_stack, group)
	lesson_scroll = ScrollContainer.new()
	lesson_scroll.name = "LessonContentScroll"
	lesson_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lesson_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	lesson_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lesson_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(lesson_scroll)
	var lesson_panel: PanelContainer = BathysUiStyle.panel(BathysUiStyle.PANEL, 16)
	lesson_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lesson_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lesson_scroll.add_child(lesson_panel)
	var body := BathysUiStyle.column(lesson_panel, 10)
	title_label = BathysUiStyle.wrapped("", 26, BathysUiStyle.TEXT)
	body.add_child(title_label)
	intro_label = BathysUiStyle.wrapped("", 14, BathysUiStyle.TEXT)
	body.add_child(intro_label)
	scenario_view = BathysPoiScenarioView.new()
	scenario_view.site = site
	scenario_view.hide()
	body.add_child(scenario_view)
	caustics_view = BathysCausticsLesson.new()
	caustics_view.hide()
	body.add_child(caustics_view)
	build_venturi(body)
	for key: String in EQUIPMENT: equipment_views[key] = build_spec_lesson(body, EQUIPMENT[key])
	repeat_view = build_spec_lesson(body, REPEAT_DIVES)
	for key: String in RISK_LESSONS: risk_views[key] = build_spec_lesson(body, RISK_LESSONS[key])
	buhlmann_view = BathysBuhlmannLesson.new()
	buhlmann_view.hide()
	body.add_child(buhlmann_view)
	breathing_view = BathysBreathingLessons.new()
	breathing_view.hide()
	body.add_child(breathing_view)
	buoyancy_view = BathysBuoyancyLesson.new()
	buoyancy_view.hide()
	body.add_child(buoyancy_view)
	optics_view = BathysOpticsLesson.new()
	optics_view.hide()
	body.add_child(optics_view)
	thermal_view = BathysThermalLessons.new()
	thermal_view.hide()
	body.add_child(thermal_view)
	exchange_view = BathysExchangeLesson.new()
	exchange_view.hide()
	body.add_child(exchange_view)
	transport_view = BathysTransportLessons.new()
	transport_view.hide()
	body.add_child(transport_view)
	snell_tabs = HFlowContainer.new()
	snell_tabs.hide()
	body.add_child(snell_tabs)
	var snell_group := ButtonGroup.new()
	for index: int in 2:
		var button := Button.new()
		button.text = "Boundary & rays" if index == 0 else "Mask & apparent size"
		button.toggle_mode = true
		button.button_group = snell_group
		button.pressed.connect(set_snell_stage.bind(index == 1))
		snell_tabs.add_child(button)
		snell_buttons.append(button)
	mask_view = BathysMaskLesson.new()
	mask_view.hide()
	body.add_child(mask_view)
	diagram = BathysScienceLessonDiagram.new()
	diagram.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(diagram)
	diagram.oxygen_changed.connect(func(value: float) -> void: (extra_sliders["oxygen"] as HSlider).value = value)
	diagram.helium_changed.connect(func(value: float) -> void: (extra_sliders["helium"] as HSlider).value = value)
	diagram.depth_changed.connect(func(value: float) -> void: slider.value = value)
	diagram.angle_changed.connect(func(value: float) -> void: slider.value = value)
	diagram.time_changed.connect(func(value: float) -> void: (extra_sliders["time"] as HSlider).value = value)
	diagram.temperature_changed.connect(func(value: float) -> void: slider.value = value)
	var controls: PanelContainer = BathysUiStyle.panel(BathysUiStyle.CARD, 10)
	body.add_child(controls)
	var controls_stack := BathysUiStyle.column(controls, 6)
	var row := HBoxContainer.new()
	controls_stack.add_child(row)
	control_label = BathysUiStyle.wrapped("", 13, BathysUiStyle.TEXT)
	control_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control_label)
	control_value = label("", 18, BathysUiStyle.AQUA)
	row.add_child(control_value)
	slider = HSlider.new()
	slider.name = "LessonSlider"
	slider.step = 0.1
	slider.custom_minimum_size.y = 24
	slider.value_changed.connect(func(value: float) -> void:
		match lesson:
			"boyle": depth_m = value
			"snell": angle_deg = value
			"dalton": dalton_depth = value
			"henry": gas_pressure = value
			"density": temperature_c = value
		update_values())
	controls_stack.add_child(slider)
	presets = HBoxContainer.new()
	controls_stack.add_child(presets)
	for depth: int in [0, 10, 20, 30, 40]:
		var button := Button.new()
		button.text = "%d m" % depth
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: slider.value = depth)
		presets.add_child(button)
	var optics_controls := HFlowContainer.new()
	optics_controls.name = "OpticsControls"
	controls_stack.add_child(optics_controls)
	direction_picker = OptionButton.new()
	direction_picker.name = "LightDirection"
	direction_picker.add_item("Air → water")
	direction_picker.add_item("Water → air")
	direction_picker.item_selected.connect(func(index: int) -> void: from_water = index == 1; update_values())
	optics_controls.add_child(direction_picker)
	critical_button = Button.new()
	critical_button.text = "Explore the critical angle"
	critical_button.pressed.connect(func() -> void:
		from_water = true
		direction_picker.select(1)
		slider.value = BathysLessonDiagram.critical_angle()
		update_values())
	optics_controls.add_child(critical_button)
	add_extra_slider(controls_stack, "oxygen", "Oxygen fraction", 100, 0.1, func(value: float) -> void:
		oxygen_percent = value
		helium_percent = minf(helium_percent, 100 - value)
		update_values())
	add_extra_slider(controls_stack, "helium", "Helium fraction", 100, 0.1, func(value: float) -> void:
		helium_percent = value
		oxygen_percent = minf(oxygen_percent, 100 - value)
		update_values())
	add_extra_slider(controls_stack, "time", "Elapsed half-times · exchange example", 5, 0.1, func(value: float) -> void:
		half_times = value
		update_values())
	add_extra_slider(controls_stack, "salinity", "Salinity · approximately g/kg", 40, 0.1, func(value: float) -> void:
		salinity = value
		update_values())
	add_presets(controls_stack, "mixtures", [["Air · 21/0", 21.0, 0.0], ["Nitrox · 32/0", 32.0, 0.0], ["Trimix · 18/45", 18.0, 45.0]], func(entry: Array) -> void:
		oxygen_percent = float(entry[1])
		helium_percent = float(entry[2])
		update_values())
	add_presets(controls_stack, "pressure_steps", [["1 → 4 bar", 4.0], ["1 → 0.5 bar", 0.5]], func(entry: Array) -> void:
		half_times = 0
		slider.value = float(entry[1])
		update_values())
	add_presets(controls_stack, "waters", [["Fresh · 4°C", 4.0, 0.0], ["Fresh · 20°C", 20.0, 0.0], ["Sea · 20°C", 20.0, 35.0]], func(entry: Array) -> void:
		salinity = float(entry[2])
		slider.value = float(entry[1])
		update_values())
	readouts = GridContainer.new()
	readouts.columns = 3
	body.add_child(readouts)
	for i: int in 4:
		var card: PanelContainer = BathysUiStyle.panel(BathysUiStyle.CARD, 8)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		readouts.add_child(card)
		var stack := BathysUiStyle.column(card, 2)
		var caption: Label = BathysUiStyle.wrapped("", 11)
		stack.add_child(caption)
		readout_titles.append(caption)
		var value: Label = label("", 20, BathysUiStyle.AQUA)
		stack.add_child(value)
		readout_values.append(value)
	formula_label = label("", 17, BathysUiStyle.AQUA)
	formula_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(formula_label)
	var insight: PanelContainer = BathysUiStyle.panel(Color("143c43"), 10)
	body.add_child(insight)
	var insight_stack := BathysUiStyle.column(insight, 5)
	insight_label = BathysUiStyle.wrapped("", 14, BathysUiStyle.TEXT)
	insight_stack.add_child(insight_label)
	relevance_label = BathysUiStyle.wrapped("", 12)
	insight_stack.add_child(relevance_label)
	assumptions_label = BathysUiStyle.wrapped("", 11)
	body.add_child(assumptions_label)
	source_button = LinkButton.new()
	source_button.text = "Model reference ↗"
	source_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	source_button.pressed.connect(func() -> void: OS.shell_open(str(SOURCES[lesson])))
	body.add_child(source_button)
	resized.connect(adapt_layout)
	get_node("/root/I18n").language_changed.connect(update_values)
	standard_sections.assign([diagram, controls, readouts, formula_label, insight, assumptions_label])
	presentation = BathysLessonPresentation.new()
	add_child(presentation)
	presentation.setup(self, body)
	select_lesson(SCENARIO)
	call_deferred("adapt_layout")

func set_topic_section_open(header: Button, block: VBoxContainer, open: bool) -> void:
	block.visible = open
	header.icon = preload("res://Assets/Icons/section-down.svg") if open else preload("res://Assets/Icons/section-right.svg")

func add_topic_group(caption: String, keys: Array, parent: VBoxContainer, group: ButtonGroup) -> void:
	topic_picker.add_separator(caption)
	topic_picker.set_item_id(topic_picker.item_count - 1, -100 - topic_picker.item_count)
	for key: String in keys:
		var topic_index: int = -1
		for index: int in TOPICS.size():
			if str(TOPICS[index][0]) == key: topic_index = index
		var button := Button.new()
		button.name = "Topic_" + key
		button.text = str(TOPICS[topic_index][1])
		button.clip_text = true
		button.tooltip_text = button.text
		button.icon = load("res://Assets/Icons/law-" + key + ".svg")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 45
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(select_lesson.bind(key))
		parent.add_child(button)
		topic_buttons[key] = button
		topic_picker.add_icon_item(button.icon, button.text, topic_index)

func build_venturi(body: VBoxContainer) -> void:
	venturi_view = VBoxContainer.new()
	venturi_view.hide()
	body.add_child(venturi_view)
	venturi_diagram = preload("res://Scripts/VenturiDiagram.gd").new()
	venturi_view.add_child(venturi_diagram)
	venturi_notes.append(BathysUiStyle.wrapped("A₁v₁ = A₂v₂     p₁ + ½ρv₁² = p₂ + ½ρv₂²", 15, BathysUiStyle.AQUA))
	venturi_notes.append(BathysUiStyle.wrapped("At fixed flow, water speeds up in the narrow throat. Its static pressure falls, so the water column above the throat is shorter. The pressure recovers as the pipe widens in this ideal model.", 13))
	venturi_notes.append(BathysUiStyle.wrapped("In some second stages, a directed air jet lowers the pressure near the diaphragm after the demand valve opens. This helps hold the valve open during inhalation. The water experiment shows the pressure–speed relationship. A real regulator uses a gas jet and depends on its valve and flow geometry.", 13))
	venturi_notes.append(BathysUiStyle.wrapped("Model: steady incompressible water in a horizontal pipe with a circular cross-section, fixed inlet flow and no friction. The manometers show static gauge pressure. Real pressure recovery is incomplete.", 11))
	var regulator_source := LinkButton.new()
	regulator_source.text = "Second-stage example ↗"
	regulator_source.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	regulator_source.pressed.connect(func() -> void:
		OS.shell_open("https://scubapro.johnsonoutdoors.com/sites/default/files/scp_productmanual_regulator_vL2020-07_en.pdf"))
	venturi_notes.append(regulator_source)
	for note: Control in venturi_notes: venturi_view.add_child(note)

func build_spec_lesson(body: VBoxContainer, spec: Dictionary) -> Dictionary:
	var owner := VBoxContainer.new()
	owner.hide()
	body.add_child(owner)
	var scene: BathysLessonDiagram = spec["diagram"].new()
	owner.add_child(scene)
	var notes: Array[Control] = [
		BathysUiStyle.wrapped(spec["formula"], 14, BathysUiStyle.AQUA),
		BathysUiStyle.wrapped(spec["explanation"], 13),
		BathysUiStyle.wrapped(spec["connection"], 13),
		BathysUiStyle.wrapped(spec["limits"], 11),
	]
	var sources: Array = spec.get("extra_sources", [])
	if spec.has("extra_source"): sources = [spec["extra_source"]]
	for source: Array in sources:
		var link := LinkButton.new()
		link.text = source[0]
		link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		link.pressed.connect(func() -> void: OS.shell_open(source[1]))
		notes.append(link)
	for note: Control in notes: owner.add_child(note)
	return {"owner": owner, "diagram": scene, "notes": notes}


func add_extra_slider(parent: Node, key: String, caption: String, maximum: float, step_size: float, callback: Callable) -> void:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 2)
	parent.add_child(block)
	extra_controls[key] = block
	var row := HBoxContainer.new()
	block.add_child(row)
	var caption_label: Label = BathysUiStyle.wrapped(caption, 12, BathysUiStyle.TEXT)
	caption_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption_label)
	var value: Label = label("", 14, BathysUiStyle.AQUA)
	row.add_child(value)
	extra_values[key] = value
	var input := HSlider.new()
	input.name = "Lesson_" + key
	input.max_value = maximum
	input.step = step_size
	input.custom_minimum_size.y = 24
	input.tooltip_text = caption
	input.value_changed.connect(callback)
	block.add_child(input)
	extra_sliders[key] = input

func add_presets(parent: Node, key: String, entries: Array, callback: Callable) -> void:
	var row := HFlowContainer.new()
	parent.add_child(row)
	extra_controls[key] = row
	for entry: Array in entries:
		var button := Button.new()
		button.text = str(entry[0])
		button.pressed.connect(func() -> void: callback.call(entry))
		row.add_child(button)

func label(value: String, font_size: int = 14, color: Color = BathysUiStyle.TEXT) -> Label:
	var result := Label.new()
	result.text = value
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	return result

func adapt_layout() -> void:
	layout.vertical = size.x < 760
	navigation.custom_minimum_size = Vector2(0, 60) if layout.vertical else Vector2(228, 0)
	navigation_heading.visible = not layout.vertical
	topic_picker.add_theme_constant_override("icon_max_width", 22 if layout.vertical else 32)
	navigation.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if layout.vertical else Control.SIZE_EXPAND_FILL
	topic_scroll.visible = not layout.vertical
	topic_stack.visible = not layout.vertical
	topic_picker.visible = layout.vertical
	readouts.columns = 1 if size.x < 450 else (4 if lesson == "dalton" else 3)
	diagram.adapt()
	buhlmann_view.adapt()
	breathing_view.adapt()
	buoyancy_view.adapt()
	optics_view.adapt()
	thermal_view.adapt()
	exchange_view.adapt()
	mask_view.adapt()
	transport_view.adapt()
	caustics_view.diagram.adapt()

func select_lesson(key: String) -> void:
	if key not in SOURCES and key != SCENARIO:
		return
	lesson = key
	if topic_sections.has(key):
		(topic_sections[key] as Button).button_pressed = true
	source_button.visible = lesson not in ["colour", SCENARIO]
	scenario_view.visible = lesson == SCENARIO
	lesson_scroll.set_deferred("scroll_vertical", 0)
	transport_view.visible = lesson in BathysTransportLessons.KINDS
	caustics_view.visible = lesson == "caustics"
	venturi_view.visible = lesson == "venturi"
	(repeat_view["owner"] as Control).visible = lesson == "repeat_dives"
	for topic: String in risk_views: risk_views[topic]["owner"].visible = topic == lesson
	for topic: String in equipment_views: equipment_views[topic]["owner"].visible = topic == lesson
	buhlmann_view.visible = lesson == "buhlmann"
	buoyancy_view.visible = lesson == "buoyancy"
	optics_view.visible = lesson == "colour"
	thermal_view.visible = lesson in BathysThermalLessons.KINDS
	exchange_view.visible = lesson == "fick"
	breathing_view.visible = lesson in ["oxygen", "narcosis", "gas_density"]
	var uses_standard: bool = lesson in ["boyle", "snell", "dalton", "henry", "density"]
	for section: Control in standard_sections: section.visible = uses_standard
	sync_snell_sections()
	for index: int in TOPICS.size():
		if str(TOPICS[index][0]) == lesson: topic_picker.select(topic_picker.get_item_index(index))
	for topic: String in topic_buttons:
		(topic_buttons[topic] as Button).set_pressed_no_signal(topic == lesson)
	if not uses_standard:
		if lesson in BathysTransportLessons.KINDS: transport_view.activate(lesson)
		if lesson in ["oxygen", "narcosis", "gas_density"]: breathing_view.set_lesson(lesson)
		if lesson == "colour": optics_view.activate()
		if lesson in BathysThermalLessons.KINDS: thermal_view.activate(lesson)
		update_values()
		adapt_layout()
		return
	slider.set_block_signals(true)
	slider.max_value = {"boyle": 40.0, "snell": 89.0, "dalton": 40.0, "henry": 5.0, "density": 35.0}[lesson]
	slider.value = {"boyle": depth_m, "snell": angle_deg, "dalton": dalton_depth, "henry": gas_pressure, "density": temperature_c}[lesson]
	slider.set_block_signals(false)
	presets.visible = lesson == "boyle"
	direction_picker.get_parent().visible = lesson == "snell"
	for control_key: String in extra_controls:
		(extra_controls[control_key] as Control).visible = control_key in {"boyle": [], "snell": [], "dalton": ["oxygen", "helium", "mixtures"], "henry": ["time", "pressure_steps"], "density": ["salinity", "waters"]}[lesson]
	readout_values[3].get_parent().get_parent().visible = lesson == "dalton"
	diagram.lesson = lesson
	diagram.adapt()
	update_values()
	adapt_layout()

func set_snell_stage(use_mask: bool) -> void:
	snell_mask = use_mask
	sync_snell_sections()
	if use_mask: mask_view.refresh()
	lesson_scroll.set_deferred("scroll_vertical", 0)
	update_values()
	adapt_layout()

func sync_snell_sections() -> void:
	snell_tabs.visible = lesson == "snell"
	mask_view.visible = lesson == "snell" and snell_mask
	for index: int in 2: snell_buttons[index].set_pressed_no_signal((index == 1) == snell_mask)
	if lesson == "snell":
		for section: Control in standard_sections: section.visible = not snell_mask

func update_values() -> void:
	if lesson == SCENARIO:
		title_label.text = "One more POI?"
		intro_label.text = ""
		return
	if lesson in RISK_LESSONS:
		title_label.text = RISK_LESSONS[lesson]["title"]
		intro_label.text = ""
		return
	if lesson == "repeat_dives":
		title_label.text = REPEAT_DIVES["title"]
		intro_label.text = ""
		return
	if lesson in EQUIPMENT:
		title_label.text = EQUIPMENT[lesson]["title"]
		intro_label.text = ""
		return
	if lesson == "venturi":
		title_label.text = "Venturi effect"
		intro_label.text = "Narrow the pipe and watch how the flow speed and static pressure change together."
		return
	if lesson == "caustics":
		title_label.text = "Water caustics"
		intro_label.text = "Follow sunlight through ripples. Change the surface and depth, then watch light collect into moving bright patches."
		return
	if lesson in BathysTransportLessons.KINDS:
		title_label.text = BathysTransportLessons.TITLES[lesson]
		intro_label.text = BathysTransportLessons.INTROS[lesson]
		return
	if lesson == "fick":
		title_label.text = "Fick’s law & gas exchange"
		intro_label.text = "Follow a gas across an alveolar or tissue barrier. Change the pressure gradient and the barrier, then watch a finite receiver equilibrate."
		return
	if lesson == "snell" and snell_mask:
		title_label.text = "Snell’s law · the diving mask"
		intro_label.text = "Trace light through water, a flat window and the mask’s air pocket. Compare the same target’s real geometry and angular size."
		return
	if lesson in BathysThermalLessons.KINDS:
		title_label.text = {"charles": "Charles’s law", "ideal_gas": "The ideal gas law", "real_gas": "Real gases & compressibility", "joule_thomson": "Joule–Thomson effect & gas cooling"}[lesson]
		intro_label.text = {"charles": "Warm a fixed gas sample without changing its pressure. Follow its volume and discover why temperature ratios use kelvin.", "ideal_gas": "Connect pressure, volume, temperature and gas amount. Choose what responds, then change one input at a time.", "real_gas": "Explore where PV = nRT departs from a real-gas model. Compare equal moles, then ask how much gas fits in a rigid cylinder.", "joule_thomson": "Follow gas through a pressure drop. Compare real and ideal throttling with expansion that delivers work."}[lesson]
		return
	if lesson == "colour":
		title_label.text = "Colour underwater"
		intro_label.text = "Follow the light from the surface or torch to a coloured target, then through the water to your eye. Separate colour loss, blur and the veil of scattered light."
		return
	if lesson == "buoyancy":
		title_label.text = "Archimedes’ principle & buoyancy"
		intro_label.text = "Displacing water creates an upward force. Explore what changes that force, then add a compressible gas space at depth."
		return
	if lesson in ["oxygen", "narcosis", "gas_density"]:
		title_label.text = {"oxygen": "Oxygen toxicity", "narcosis": "Nitrogen narcosis", "gas_density": "Gas density & breathing"}[lesson]
		intro_label.text = {"oxygen": "Oxygen pressure and exposure time both matter. Explore the brain and lung exposure indexes separately.", "narcosis": "Depth changes gas partial pressures. Compare a mixture with air and explore the assumptions behind equivalent narcotic depth.", "gas_density": "Pressure packs more gas mass into each litre. Explore depth, helium and temperature, then compare with air."}[lesson]
		return
	if lesson == "buhlmann":
		title_label.text = "Bühlmann ZH-L16C"
		intro_label.text = "Sixteen compartments track dissolved inert gas. Explore their half-times, then see how gradient factors change the model’s limits."
		return
	for value: Label in readout_values:
		value.add_theme_font_size_override("font_size", 20)
	for key: String in extra_sliders:
		var number: float = {"oxygen": oxygen_percent, "helium": helium_percent, "time": half_times, "salinity": salinity}[key]
		(extra_sliders[key] as HSlider).set_value_no_signal(number)
		(extra_values[key] as Label).text = "%.1f%%" % number if key in ["oxygen", "helium"] else "%.1f" % number
	diagram.dalton_depth = dalton_depth
	diagram.oxygen_percent = oxygen_percent
	diagram.helium_percent = helium_percent
	diagram.gas_pressure = gas_pressure
	diagram.half_times = half_times
	diagram.temperature_c = temperature_c
	diagram.salinity = salinity
	diagram.queue_redraw()
	if lesson in ["dalton", "henry", "density"]:
		update_science_values()
		return
	var boyle: bool = lesson == "boyle"
	title_label.text = "Boyle’s law" if boyle else "Snell’s law"
	intro_label.text = "Take the same trapped gas deeper. More pressure squeezes it into less space." if boyle else "Light changes direction at the water surface. Change its angle and follow the ray."
	control_label.text = "Depth" if boyle else "Angle of incidence · from the normal"
	slider.tooltip_text = "Depth · Left/Right to adjust" if boyle else "Angle of incidence · Left/Right to adjust"
	control_value.text = "%.1f m" % depth_m if boyle else "%.1f°" % angle_deg
	diagram.depth_m = depth_m
	diagram.angle_deg = angle_deg
	diagram.from_water = from_water
	diagram.queue_redraw()
	readout_values[1].add_theme_font_size_override("font_size", 20)
	if boyle:
		var pressure: float = BathysLessonDiagram.pressure_at(depth_m)
		var volume: float = BathysLessonDiagram.volume_at(depth_m)
		readout_titles[0].text = "Absolute pressure"
		readout_titles[1].text = "Gas volume"
		readout_titles[2].text = "Surface volume remaining"
		readout_values[0].text = "%.2f bar" % pressure
		readout_values[1].text = "%.2f L" % volume
		readout_values[2].text = "%.0f%%" % (volume * 100)
		formula_label.text = "P₁ × V₁ = P₂ × V₂"
		insight_label.text = tr("At %.1f m, pressure is %.1f× the surface pressure and the gas occupies %.0f%% of its original volume.") % [depth_m, pressure, volume * 100]
		relevance_label.text = "On ascent, trapped gas expands. This explains changes in buoyancy and why divers must never hold their breath. Try moving from 20 m back to the surface."
		assumptions_label.text = "Model: fixed gas amount and temperature, flexible gas space. Starts at 1 L and 1 bar absolute; adds approximately 1 bar per 10 m. Independent of the lake scenario."
	else:
		var result: Dictionary = BathysLessonDiagram.refraction(angle_deg, from_water)
		var tir: bool = bool(result["tir"])
		readout_titles[0].text = "Incident angle θ₁"
		readout_titles[1].text = "Refracted angle θ₂"
		readout_titles[2].text = "Critical angle · water → air"
		readout_values[0].text = "%.1f°" % angle_deg
		readout_values[1].text = tr("No transmitted ray") if tir else "%.1f°" % float(result["angle"])
		readout_values[1].add_theme_font_size_override("font_size", 14 if tir else 20)
		readout_values[2].text = "%.1f°" % BathysLessonDiagram.critical_angle()
		formula_label.text = "n₁ sin θ₁ = n₂ sin θ₂"
		if tir:
			insight_label.text = "Total internal reflection: the light stays in the water and reflects at the same angle."
		elif from_water:
			insight_label.text = "Water → air: the ray bends away from the normal. Beyond 48.6°, it reflects back into the water."
		else:
			insight_label.text = "Air → water: the ray bends toward the normal. At 0°, it continues straight."
		relevance_label.text = "Looking up underwater, the world above fits inside Snell’s window, a cone about 97° wide. Outside it, the surface acts like a mirror."
		assumptions_label.text = "Model: flat air–water boundary; n = 1.000 in air and 1.333 in water. Angles are measured from the normal (dashed line). Partial reflection below the critical angle is omitted."

func update_science_values() -> void:
	match lesson:
		"dalton":
			title_label.text = "Dalton’s law"
			intro_label.text = "Each gas contributes part of the pressure. Change depth or the mixture and watch the parts add up."
			control_label.text = "Depth"
			slider.tooltip_text = "Depth · Left/Right to adjust"
			control_value.text = "%.1f m" % dalton_depth
			var pressures: Dictionary = BathysLearningModels.partial_pressures(dalton_depth, oxygen_percent, helium_percent)
			for index: int in 4:
				readout_titles[index].text = ["Total pressure", "Oxygen · ppO₂", "Nitrogen · ppN₂", "Helium · ppHe"][index]
				readout_values[index].text = "%.2f bar" % float(pressures[["total", "o2", "n2", "he"][index]])
			formula_label.text = "pᵢ = Fᵢ × P\n\nP = Σpᵢ"
			insight_label.text = tr("Oxygen stays at %.1f%% of the mixture, but at %.1f m its partial pressure is %.2f bar.") % [oxygen_percent, dalton_depth, pressures["o2"]]
			relevance_label.text = "A percentage alone does not describe gas exposure: depth matters too. Compare air and nitrox at the same depth. Nitrogen fills the fraction left after oxygen and helium."
			assumptions_label.text = "Model: ideal, dry O₂/N₂/He mixture; percentages always total 100%. Uses 1 bar at the surface plus 1 bar per 10 m. These are ambient partial pressures, not cylinder pressure or humidified lung gas."
		"henry":
			title_label.text = "Henry’s law"
			intro_label.text = "Higher gas partial pressure raises the equilibrium amount dissolved in a liquid. Give the gas time to move toward that target."
			control_label.text = "Gas partial pressure above the liquid"
			slider.tooltip_text = "Gas partial pressure · Left/Right to adjust"
			control_value.text = "%.1f bar" % gas_pressure
			readout_titles[0].text = "Gas partial pressure"
			readout_titles[1].text = "Equilibrium concentration"
			readout_titles[2].text = "Concentration now"
			readout_values[0].text = "%.1f bar" % gas_pressure
			readout_values[1].text = "%.2f × ref." % BathysLearningModels.equilibrium(gas_pressure)
			readout_values[2].text = "%.2f × ref." % BathysLearningModels.dissolved(gas_pressure, half_times)
			formula_label.text = "Cₑq = k × pgas"
			insight_label.text = "Henry’s law sets the equilibrium target, not the speed. After each half-time, half of the remaining gap to the target is closed in this exchange example."
			relevance_label.text = "This helps explain inert-gas uptake and release during diving. Try a pressure rise, then a pressure drop. The dots represent dissolved molecules; this is not a bubble or decompression-risk model."
			assumptions_label.text = "Model: fixed temperature, gas and liquid; dilute solution. Reference concentration is equilibrium at 1 bar, with k normalised to 1 reference unit/bar. Time uses a separate one-compartment exponential model, starting at that reference."
		"density":
			title_label.text = "Water density & pressure"
			intro_label.text = "Denser water adds pressure faster with depth. Change temperature and salinity to see how much water gives one extra bar."
			control_label.text = "Water temperature"
			slider.tooltip_text = "Water temperature · Left/Right to adjust"
			control_value.text = "%.1f°C" % temperature_c
			var properties: Dictionary = BathysLearningModels.water_properties(temperature_c, salinity)
			readout_titles[0].text = "Density · kg/m³"
			readout_titles[1].text = "Metres per additional bar"
			readout_titles[2].text = "Water pressure at 10 m · bar"
			readout_values[0].text = "%.2f" % float(properties["density"])
			readout_values[1].text = "%.3f m" % float(properties["metres_per_bar"])
			readout_values[2].text = "%.3f" % float(properties["pressure_at_10m"])
			formula_label.text = "Δp = ρgh\n\nh₁bar = 100000 / (ρg)"
			insight_label.text = "Adding salt increases density and reduces metres per bar. Fresh water is densest near 4°C: cooling it below that makes it slightly less dense."
			relevance_label.text = "One bar is not exactly 10 m in every body of water. The dashed line compares fresh water at 20°C, on the same depth scale. The curve shows temperature effects at your selected salinity."
			assumptions_label.text = "Model: app’s EOS-80 surface-density approximation, salinity approximately g/kg; uniform water, no compression or layering. Uses g = 9.80665 m/s² and 1 bar = 100000 Pa. Pressure increments exclude atmospheric pressure."
