## The shape of every weapon in the Armory, one function each, named after its
## id. Made with the parts in WeaponArt: grip at the origin, up along +y, the
## leading edge toward -z, metres. Original designs; provenance in docs/armory.md.
class_name WeaponShapes
extends WeaponArt

const IRON := Color("6c6e74")
const BRONZE_ := Color("a8743e")
const BRONZE_EDGE := Color("dcb070")
const GOLD_ := Color("d9ae4e")
const BONE := Color("d8cdb2")
const BONE_DARK := Color("a8977a")
const GREEN := Color("4e7048")
const VERDIGRIS := Color("5f8f80")
const ICE := Color("9cc4d4")
const ICE_EDGE := Color("e4f4f8")
const EMBER := Color("d8622c")
const COAL := Color("33313a")
const VIOLET := Color("8a62b8")
const AMBER := Color("e0983a")
const STONE := Color("8c8a84")
const YEW := Color("a8683c")
const HORN := Color("463630")
const LINEN := Color("c9b994")
const NAVY := Color("33466a")
const PEARL := Color("e2d8d0")


static func _p2(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


static func _p3(flat: Array) -> PackedVector3Array:  # (y, z) pairs, in the plane of the edge
	var out := PackedVector3Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector3(0, flat[i], flat[i + 1]))
	return out


static func _even(n: int, r: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	out.fill(r)
	return out


static func _round(n: int, wide: float, tall: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(Vector2(cos(TAU * i / n) * wide, sin(TAU * i / n) * tall))
	return out


func _bands(places: Array, r: float, colour: Color) -> void:
	for y: float in places:
		_ring(y, r, 0.012, colour)


## Shaft of a long arm: wood with a shod foot and two bound grips.
func _haft(from: float, to: float, r: float, wood: Color, wrap: Color, foot := IRON) -> void:
	_rod(from, to, r * 1.04, r * 0.94, "wood", wood, 0.0)
	_rod(from - 0.05, from + 0.05, r * 0.6, r * 1.25, "metal", foot, 1.0)
	for y: float in [-0.10, 0.34]:
		_rod(y, y + 0.18, r * 1.13, r * 1.13, "weave", wrap, 0.0)
		_bands([y, y + 0.18], r * 1.24, foot)


## Two iron straps down the sides of a haft, below its head.
func _straps(from: float, to: float, r: float, colour: Color) -> void:
	for x in [1.0, -1.0]:
		_face([Vector3(x * r * 1.08, from, r * 0.5), Vector3(x * r * 1.08, to, r * 0.5), Vector3(x * r * 1.08, to, -r * 0.5), Vector3(x * r * 1.08, from, -r * 0.5)], Vector3(x, 0, 0), "metal", colour, 1.0)
		_ball(Vector3(x * r * 1.0, lerpf(from, to, 0.3), 0), 0.0045, colour.lightened(0.25))


func _ball(at: Vector3, r: float, colour: Color) -> void:
	if at.x == 0.0 and at.z == 0.0:
		super(at, r, colour)
		return
	_gem(at, r, r, r, colour)


# --- Daggers -------------------------------------------------------------------------------

func _galley_knife() -> void:
	_rod(-0.060, 0.058, 0.0125, 0.0140, "wood", OAK, 0.0)
	_bands([-0.045, 0.0, 0.045], 0.0150, IRON)
	_fang([[0.058, 0.012, -0.014, 0.0040], [0.075, 0.014, -0.036, 0.0038], [0.18, 0.015, -0.038, 0.0034], [0.235, 0.014, -0.030, 0.0028], [0.285, 0.010, 0.004, 0.0012]])


func _quay_stiletto() -> void:
	_grip_wrap(-0.055, 0.052, 0.0105, COAL)
	_ball(Vector3(0, -0.070, 0), 0.0165, IRON)
	_guard(0.060, 0.090, 0.0075, IRON)
	_lathe([Vector2(0.066, 0.0105), Vector2(0.10, 0.0085), Vector2(0.36, 0.0032), Vector2(0.415, 0.0005)] as Array[Vector2], 3, "metal", STEEL, 1.0)


func _reef_tooth() -> void:
	_grip_wrap(-0.060, 0.050, 0.0130, TEAL)
	_tube(_p3([-0.060, 0.0, -0.082, 0.008, -0.094, 0.024]), PackedFloat32Array([0.014, 0.011, 0.003]), 7, "plain", BONE_DARK, 0.0)
	_rod(0.045, 0.075, 0.018, 0.021, "weave", LINEN, 0.0)
	_fang([[0.070, 0.022, -0.018, 0.010], [0.13, 0.020, -0.028, 0.0095], [0.20, 0.004, -0.044, 0.0075], [0.27, -0.026, -0.066, 0.0050], [0.325, -0.066, -0.084, 0.0025], [0.355, -0.104, -0.104, 0.0008]], BONE_DARK, BONE)


func _moth_kris() -> void:
	_grip_wrap(-0.058, 0.050, 0.0125, VIOLET.darkened(0.35))
	_ball(Vector3(0, -0.070, 0), 0.015, GOLD_)
	for z in [1.0, -1.0]:  # wings for a guard
		_plate(_p2([0.0, 0.052, 0.030 * z, 0.050, 0.066 * z, 0.074, 0.058 * z, 0.094, 0.030 * z, 0.088, 0.0, 0.080]), 0.0045, [], 0.0, GOLD_)
	var rows := []
	for i in 13:
		var u := i / 12.0
		rows.append([lerpf(0.074, 0.375, u), lerpf(0.021, 0.0135, u) if i < 12 else 0.0006, lerpf(0.0055, 0.0028, u), sin(u * TAU * 2.0) * 0.012 * (1.0 - u * 0.5)])
	_blade(rows, 0.0, Color("8f8aa0"), Color("dcd4e6"))


# --- Shortswords -----------------------------------------------------------------------------

func _watch_shortsword() -> void:
	_grip_wrap(-0.065, 0.055, 0.0135, NAVY)
	_lathe([Vector2(-0.100, 0.0005), Vector2(-0.098, 0.020), Vector2(-0.076, 0.025), Vector2(-0.064, 0.014)] as Array[Vector2], 6, "metal", BRASS, 1.0)
	_guard(0.066, 0.150, 0.011, BRASS)
	_blade([[0.074, 0.027, 0.0058], [0.20, 0.026, 0.0056], [0.46, 0.0235, 0.0048], [0.56, 0.018, 0.0040], [0.635, 0.0008, 0.0006]], 0.55)


func _canopy_leafblade() -> void:
	_grip_wrap(-0.060, 0.052, 0.0135, GREEN)
	_plate(_p2([-0.020, -0.062, 0.020, -0.062, 0.032, -0.092, 0.0, -0.112, -0.032, -0.092]), 0.0085, [], 0.0, BRONZE_)
	_plate(_p2([-0.060, 0.082, -0.036, 0.056, 0.036, 0.056, 0.060, 0.082, 0.0, 0.072]), 0.0095, [], 0.0, BRONZE_)
	_blade([[0.070, 0.022, 0.0070], [0.16, 0.017, 0.0068], [0.30, 0.025, 0.0064], [0.42, 0.034, 0.0056], [0.52, 0.027, 0.0044], [0.615, 0.0008, 0.0006]], 0.0, BRONZE_, BRONZE_EDGE)


func _harbor_hanger() -> void:
	_grip_wrap(-0.062, 0.050, 0.0135, LEATHER)
	_tube(_p3([0.058, -0.012, 0.050, -0.058, 0.0, -0.074, -0.056, -0.056, -0.074, -0.006]), PackedFloat32Array([0.007, 0.010, 0.011, 0.009, 0.007]), 7, "metal", BRASS, 1.0, 0.6)
	_guard(0.060, 0.100, 0.009, BRASS)
	_ball(Vector3(0, -0.074, 0), 0.0165, BRASS)
	_fang([[0.066, 0.020, -0.022, 0.0052], [0.22, 0.022, -0.026, 0.0050], [0.40, 0.024, -0.040, 0.0046], [0.52, 0.026, -0.054, 0.0040], [0.585, 0.030, -0.044, 0.0032], [0.625, 0.034, 0.020, 0.0014]])


# --- Longswords ---------------------------------------------------------------------------------

func _crossing_longsword() -> void:
	_grip_wrap(-0.215, 0.058, 0.0145, NAVY)
	_bands([-0.215, -0.080, 0.058], 0.0175, IRON)
	_tube(_p3([-0.232, 0.0, -0.246, 0.026, -0.272, 0.026, -0.286, 0.0, -0.272, -0.026, -0.246, -0.026, -0.232, 0.0]), _even(7, 0.0068), 6, "metal", IRON, 1.0)
	_guard(0.070, 0.250, 0.011, IRON)
	for x in [1.0, -1.0]:  # side rings over the hand
		_tube(PackedVector3Array([Vector3(0, 0.070, -0.040), Vector3(x * 0.034, 0.082, -0.022), Vector3(x * 0.044, 0.088, 0.0), Vector3(x * 0.034, 0.082, 0.022), Vector3(0, 0.070, 0.040)]), _even(5, 0.0052), 6, "metal", IRON, 1.0)
	_blade([[0.078, 0.024, 0.0066], [0.20, 0.0235, 0.0066], [0.60, 0.0205, 0.0056], [0.92, 0.0145, 0.0042], [1.045, 0.0008, 0.0006]], 0.34)


func _glacier_longsword() -> void:
	_grip_wrap(-0.210, 0.056, 0.0145, Color("50606c"))
	_gem(Vector3(0, -0.250, 0), 0.022, 0.034, 0.046, ICE)
	_plate(_p2([-0.115, 0.108, -0.085, 0.066, 0.0, 0.054, 0.085, 0.066, 0.115, 0.108, 0.050, 0.086, 0.0, 0.092, -0.050, 0.086]), 0.0085, [], 0.0, Color("8d9aa4"))
	_blade([[0.082, 0.021, 0.0066], [0.13, 0.034, 0.0062], [0.20, 0.0225, 0.0060], [0.70, 0.0235, 0.0052], [0.90, 0.026, 0.0044], [1.01, 0.0008, 0.0006]], 0.72, ICE, ICE_EDGE)


func _bell_tongue() -> void:
	_grip_wrap(-0.205, 0.056, 0.0145, CRIMSON)
	_bands([-0.205, -0.075, 0.056], 0.0180, BRONZE_)
	_lathe([Vector2(-0.285, 0.0005), Vector2(-0.280, 0.036), Vector2(-0.268, 0.030), Vector2(-0.240, 0.022), Vector2(-0.222, 0.018), Vector2(-0.212, 0.010)] as Array[Vector2], 12, "metal", BRONZE_, 1.0)
	_ball(Vector3(0, -0.290, 0), 0.0095, IRON)
	_tube(_p3([0.092, -0.118, 0.072, -0.095, 0.066, 0.0, 0.072, 0.095, 0.092, 0.118]), PackedFloat32Array([0.013, 0.010, 0.014, 0.010, 0.013]), 8, "metal", BRONZE_, 1.0)
	_blade([[0.078, 0.022, 0.0070], [0.30, 0.0205, 0.0068], [0.62, 0.0215, 0.0062], [0.82, 0.0290, 0.0056], [0.90, 0.0290, 0.0050], [0.985, 0.0008, 0.0008]], 0.78, BRONZE_, BRONZE_EDGE)


# --- Curved swords -----------------------------------------------------------------------------------

## A bowed blade of `steps` sections: how far it swings back, and its width along the way.
func _bow_blade(from: float, to: float, sweep: float, wide: Array, thick: float, steel := STEEL, bright := EDGE) -> void:
	var rows := []
	for i in 11:
		var u := i / 10.0
		var w: float = lerpf(lerpf(wide[0], wide[1], minf(u * 2.0, 1.0)), wide[2], maxf(u * 2.0 - 1.0, 0.0))
		var middle := sweep * u * u - sweep * 0.12 * sin(u * PI)
		rows.append([lerpf(from, to, u) - absf(sweep) * 0.35 * u * u * u, middle + w * 0.45, middle - w * 0.55 if i < 10 else middle + w * 0.40, thick * (1.0 - 0.55 * u)])
	_fang(rows, steel, bright)


func _caravan_scimitar() -> void:
	_grip_wrap(-0.062, 0.050, 0.0130, CRIMSON)
	_tube(_p3([-0.062, 0.0, -0.082, -0.006, -0.096, -0.026]), PackedFloat32Array([0.014, 0.016, 0.009]), 7, "metal", BRASS, 1.0)
	_guard(0.060, 0.135, 0.0085, BRASS)
	_bow_blade(0.066, 0.76, 0.215, [0.032, 0.036, 0.024], 0.0052)


func _reed_cutter() -> void:
	_tube(_p3([0.056, 0.0, 0.0, 0.002, -0.050, -0.006, -0.082, -0.030]), PackedFloat32Array([0.0145, 0.0135, 0.0145, 0.0105]), 8, "wood", ASH, 0.0)
	_bands([0.050], 0.0175, BRASS)
	_fang([[0.056, 0.014, -0.012, 0.0062], [0.16, 0.022, -0.008, 0.0060], [0.27, 0.016, -0.026, 0.0056], [0.39, -0.012, -0.076, 0.0050], [0.49, -0.044, -0.108, 0.0042], [0.565, -0.084, -0.122, 0.0030], [0.61, -0.128, -0.130, 0.0010]])


func _noon_crescent() -> void:
	_grip_wrap(-0.060, 0.050, 0.0130, LINEN)
	for i in 7:  # a small sun for a pommel
		var a := TAU * i / 7.0
		_spike(Vector3(0, -0.082, 0), Vector3(0, sin(a), cos(a)), 0.034, 0.0065, GOLD_)
	_ball(Vector3(0, -0.082, 0), 0.018, GOLD_)
	_plate(_p2([-0.075, 0.040, -0.030, 0.052, 0.030, 0.052, 0.075, 0.082, 0.030, 0.074, -0.030, 0.074]), 0.008, [], 0.0, GOLD_)
	_bow_blade(0.070, 0.80, 0.30, [0.028, 0.050, 0.030], 0.0050, Color("c8b080"), Color("f2e2b2"))


# --- Rapiers ---------------------------------------------------------------------------------------------

func _council_rapier() -> void:
	_grip_wrap(-0.065, 0.050, 0.0110, COAL)
	_ball(Vector3(0, -0.086, 0), 0.020, GOLD_)
	_guard(0.062, 0.200, 0.0065, GOLD_)
	for x in [1.0, -1.0]:  # the swept cage
		_tube(PackedVector3Array([Vector3(0, 0.062, -0.045), Vector3(x * 0.042, 0.080, -0.030), Vector3(x * 0.052, 0.094, 0.0), Vector3(x * 0.040, 0.078, 0.030), Vector3(0, 0.062, 0.045)]), _even(5, 0.0042), 6, "metal", GOLD_, 1.0)
		_tube(PackedVector3Array([Vector3(x * 0.052, 0.094, 0.0), Vector3(x * 0.046, 0.060, -0.040), Vector3(x * 0.020, 0.010, -0.066), Vector3(0, -0.075, -0.018)]), _even(4, 0.0040), 6, "metal", GOLD_, 1.0)
	_tube(_p3([0.062, -0.030, 0.040, -0.064, -0.010, -0.072, -0.060, -0.046, -0.080, -0.010]), _even(5, 0.0048), 6, "metal", GOLD_, 1.0)
	_blade([[0.066, 0.0125, 0.0060], [0.30, 0.0110, 0.0055], [0.80, 0.0080, 0.0042], [1.06, 0.0052, 0.0030], [1.12, 0.0006, 0.0006]], 0.22)


func _briar_estoc() -> void:
	_grip_wrap(-0.070, 0.050, 0.0115, GREEN.darkened(0.2))
	_gem(Vector3(0, -0.092, 0), 0.019, 0.026, 0.026, Color("b04058"))
	for i in 5:  # petals for a hand guard
		var a := TAU * i / 5.0 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var over := Vector3(cos(a + 0.62), 0, sin(a + 0.62))
		_face([out * 0.012 + Vector3.UP * 0.052, over * 0.012 + Vector3.UP * 0.052, over * 0.050 + Vector3.UP * 0.080, out * 0.056 + Vector3.UP * 0.066], Vector3.UP + out, "plain", Color("8e2c44"), 0.4)
	_blade([[0.056, 0.0100, 0.0085], [0.40, 0.0085, 0.0072], [0.86, 0.0060, 0.0050], [1.07, 0.0006, 0.0006]], 0.0, Color("7f8c80"), Color("cdd8c8"))
	for i in 5:
		var y := 0.14 + i * 0.085
		_spike(Vector3(0, y, 0.006 * (1 if i % 2 else -1)), Vector3(0, 0.55, 1.0 if i % 2 else -1.0).normalized(), 0.026, 0.0050, Color("7f8c80"))


# --- Greatswords ---------------------------------------------------------------------------------------------

func _tidebreaker() -> void:
	_grip_wrap(-0.300, 0.060, 0.0165, TEAL)
	_bands([-0.300, -0.120, 0.060], 0.0205, VERDIGRIS)
	_tube(_p3([-0.312, 0.0, -0.345, 0.012, -0.366, 0.040, -0.350, 0.060, -0.330, 0.046]), PackedFloat32Array([0.018, 0.016, 0.012, 0.009, 0.005]), 8, "metal", VERDIGRIS, 1.0)
	for z in [1.0, -1.0]:  # two breaking waves
		_tube(_p3([0.076, 0.0, 0.082, 0.070 * z, 0.110, 0.130 * z, 0.150, 0.138 * z, 0.158, 0.108 * z, 0.136, 0.100 * z]), PackedFloat32Array([0.018, 0.016, 0.013, 0.010, 0.007, 0.003]), 8, "metal", VERDIGRIS, 1.0)
	_blade([[0.090, 0.034, 0.0090], [0.20, 0.036, 0.0090], [0.30, 0.046, 0.0086], [0.42, 0.038, 0.0082], [0.60, 0.044, 0.0076], [0.76, 0.036, 0.0070], [0.94, 0.042, 0.0062], [1.10, 0.030, 0.0050], [1.27, 0.0010, 0.0008]], 0.46, Color("74908c"), Color("bcd0c6"))
	for y: float in [0.26, 0.50, 0.70]:  # barnacles
		_gem(Vector3(0.009, y, 0.012), 0.008, 0.007, 0.004, BONE, Vector3.RIGHT)


func _cinder_flamberge() -> void:
	_grip_wrap(-0.290, 0.060, 0.0160, COAL)
	_bands([-0.290, -0.110, 0.060], 0.0200, EMBER.darkened(0.3))
	_gem(Vector3(0, -0.330, 0), 0.026, 0.034, 0.050, EMBER)
	_plate(_p2([-0.150, 0.060, -0.120, 0.100, -0.040, 0.084, 0.0, 0.110, 0.040, 0.084, 0.120, 0.100, 0.150, 0.060, 0.050, 0.062, -0.050, 0.062]), 0.011, [], 0.0, COAL)
	var rows := []
	for i in 19:
		var u := i / 18.0
		rows.append([lerpf(0.090, 1.24, u), (0.033 + 0.007 * sin(u * TAU * 4.5)) * (1.0 - 0.45 * u * u) if i < 18 else 0.0008, lerpf(0.0080, 0.0040, u), sin(u * TAU * 4.5 + 1.2) * 0.010 * smoothstep(0.0, 0.2, u)])
	_blade(rows, 0.60, COAL.lightened(0.08), EMBER.lightened(0.15))


func _ploughshare() -> void:
	_grip_wrap(-0.280, 0.056, 0.0170, LEATHER)
	_ball(Vector3(0, -0.305, 0), 0.028, IRON)
	_rod(0.052, 0.082, 0.026, 0.030, "metal", IRON, 1.0)
	_guard(0.072, 0.190, 0.015, IRON)
	_fang([[0.080, 0.034, -0.040, 0.0098], [0.30, 0.038, -0.046, 0.0092], [0.72, 0.042, -0.054, 0.0080], [1.00, 0.044, -0.060, 0.0068], [1.13, 0.040, -0.034, 0.0050], [1.155, 0.036, 0.010, 0.0020]], Color("85807c"), Color("c8c4bc"))


# --- Axes ---------------------------------------------------------------------------------------------------------

func _wood_axe_haft(from: float, to: float, r: float, colour: Color) -> void:
	_tube(_p3([from, 0.012, from + 0.05, 0.004, 0.0, 0.0, to * 0.55, 0.008, to, 0.0]), PackedFloat32Array([r * 1.35, r * 1.1, r, r, r * 1.08]), 8, "wood", colour, 0.0, 0.78)


func _shore_axe() -> void:
	_wood_axe_haft(-0.120, 0.50, 0.0145, ASH)
	_grip_wrap(-0.060, 0.060, 0.0160, LEATHER)
	_plate(_p2([0.030, 0.400, 0.030, 0.470, -0.010, 0.475, -0.070, 0.482, -0.128, 0.508, -0.146, 0.440, -0.148, 0.360, -0.134, 0.292, -0.104, 0.322, -0.072, 0.386, -0.012, 0.400]), 0.0095, [4, 5, 6, 7], 0.022)
	_rod(0.395, 0.475, 0.021, 0.021, "metal", IRON, 1.0)


func _ranger_hatchet() -> void:
	_wood_axe_haft(-0.100, 0.42, 0.0135, OAK)
	_grip_wrap(-0.055, 0.050, 0.0150, GREEN)
	_plate(_p2([0.058, 0.366, 0.058, 0.392, 0.020, 0.398, -0.010, 0.402, -0.060, 0.418, -0.104, 0.432, -0.112, 0.374, -0.102, 0.318, -0.060, 0.344, -0.010, 0.356, 0.020, 0.358]), 0.0090, [5, 6, 7], 0.018)
	_rod(0.352, 0.404, 0.0185, 0.0185, "metal", IRON, 1.0)


func _ember_crescent() -> void:
	_rod(-0.130, 0.52, 0.0150, 0.0150, "wood", COAL.lightened(0.05), 0.0)
	_grip_wrap(-0.065, 0.060, 0.0165, CRIMSON)
	_bands([-0.125, 0.25, 0.30], 0.0185, BRONZE_)
	_plate(_p2([0.0, 0.412, 0.0, 0.470, -0.050, 0.486, -0.096, 0.548, -0.146, 0.566, -0.178, 0.500, -0.186, 0.430, -0.172, 0.362, -0.136, 0.304, -0.090, 0.330, -0.050, 0.396]), 0.0100, [4, 5, 6, 7, 8], 0.020, COAL, Color("7c7a92"))
	_spike(Vector3(0, 0.44, 0.010), Vector3(0, 0.15, 1).normalized(), 0.075, 0.012, BRONZE_)
	_rod(0.400, 0.480, 0.021, 0.021, "metal", BRONZE_, 1.0)


# --- Greataxes --------------------------------------------------------------------------------------------------------

func _timber_greataxe() -> void:
	_haft(-0.34, 1.06, 0.0165, OAK, LEATHER)
	for z in [1.0, -1.0]:
		_plate(_p2([0.0, 0.900, 0.0, 1.000, -0.060 * z, 1.004, -0.130 * z, 1.040, -0.172 * z, 1.062, -0.192 * z, 0.990, -0.192 * z, 0.910, -0.172 * z, 0.836, -0.130 * z, 0.860, -0.060 * z, 0.896]), 0.0125, [4, 5, 6, 7], 0.026)
	_rod(0.885, 1.015, 0.025, 0.025, "metal", IRON, 1.0)
	_straps(0.70, 0.89, 0.0165, IRON)


func _long_moon() -> void:
	_haft(-0.36, 1.10, 0.0155, COAL.lightened(0.10), NAVY, Color("8d9aa4"))
	var rows := []
	for i in 13:  # one tall crescent held at its waist and its horn
		var u := i / 12.0
		var out := -0.020 - 0.115 * sin(PI * clampf(u * 0.92 + 0.08, 0, 1))
		rows.append([lerpf(0.66, 1.34, u), lerpf(-0.012, -0.030, absf(u - 0.35) * 1.6) - 0.055 * smoothstep(0.55, 1.0, u), out - 0.045 * smoothstep(0.55, 1.0, u), 0.0070 * (1.0 - 0.5 * u)])
	_fang(rows, Color("8d9aa4"), Color("e6eef2"))
	for y: float in [0.72, 0.98]:
		_rod(y, y + 0.05, 0.021, 0.021, "metal", Color("8d9aa4"), 1.0)
		_plate(_p2([0.0, y + 0.01, 0.0, y + 0.04, -0.040, y + 0.04, -0.040, y + 0.01]), 0.008, [], 0.0, Color("8d9aa4"))


# --- Maces and clubs ---------------------------------------------------------------------------------------------------

func _gate_mace() -> void:
	_rod(-0.110, 0.44, 0.0125, 0.0125, "metal", IRON, 1.0)
	_grip_wrap(-0.075, 0.060, 0.0155, NAVY)
	_ball(Vector3(0, -0.118, 0), 0.020, IRON)
	for i in 6:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / 6.0), Vector3.ZERO)
		_plate(_p2([-0.010, 0.380, -0.040, 0.402, -0.064, 0.450, -0.040, 0.500, -0.010, 0.520]), 0.0052, [1, 2, 3], 0.010, STEEL, EDGE, "metal", 1.0, turn)
	_lathe([Vector2(0.37, 0.013), Vector2(0.385, 0.020), Vector2(0.52, 0.020), Vector2(0.54, 0.012), Vector2(0.57, 0.0005)] as Array[Vector2], 8, "metal", IRON, 1.0)


func _clapper_mace() -> void:
	_rod(-0.110, 0.42, 0.0135, 0.0120, "wood", OAK, 0.0)
	_grip_wrap(-0.070, 0.060, 0.0155, CRIMSON)
	_ring(-0.108, 0.020, 0.018, BRONZE_)
	_lathe([Vector2(0.320, 0.054), Vector2(0.332, 0.062), Vector2(0.345, 0.060), Vector2(0.375, 0.046), Vector2(0.430, 0.040), Vector2(0.462, 0.034), Vector2(0.480, 0.016), Vector2(0.500, 0.012), Vector2(0.505, 0.0005)] as Array[Vector2], 14, "metal", BRONZE_, 1.0)
	_lathe([Vector2(0.322, 0.054), Vector2(0.40, 0.030)] as Array[Vector2], 14, "metal", BRONZE_.darkened(0.5), 1.0)
	_ring(0.362, 0.054, 0.010, BRASS)
	_ring(0.445, 0.041, 0.008, BRASS)


func _choir_mace() -> void:
	_rod(-0.110, 0.40, 0.0125, 0.0135, "metal", Color("a49ab0"), 1.0)
	_grip_wrap(-0.070, 0.060, 0.0150, VIOLET.darkened(0.45))
	_gem(Vector3(0, -0.118, 0), 0.016, 0.018, 0.026, VIOLET)
	_lathe([Vector2(0.37, 0.014), Vector2(0.40, 0.034), Vector2(0.415, 0.030)] as Array[Vector2], 6, "metal", Color("a49ab0"), 1.0)
	_gem(Vector3(0, 0.44, 0), 0.026, 0.120, 0.050, VIOLET.lightened(0.15))
	for i in 7:
		var a := TAU * i / 7.0
		_gem(Vector3(cos(a), 0, sin(a)) * 0.022 + Vector3.UP * 0.43, 0.016, 0.066 + 0.018 * (i % 3), 0.024, VIOLET.lightened(0.05 * (i % 3)), Vector3(cos(a), 0.55 + 0.25 * (i % 2), sin(a)).normalized())


func _driftwood_club() -> void:
	_tube(PackedVector3Array([Vector3(0, -0.10, 0.006), Vector3(0, 0.0, 0), Vector3(0.006, 0.18, 0.012), Vector3(-0.004, 0.34, -0.002), Vector3(0.004, 0.48, 0.010), Vector3(0, 0.57, 0.004)]), PackedFloat32Array([0.017, 0.015, 0.019, 0.030, 0.042, 0.026]), 9, "wood", Color("b0a48e"), 0.0)
	for k: Array in [[0.30, 1.0, 0.4], [0.40, -0.6, 1.0], [0.47, 0.8, -0.8], [0.24, -0.9, -0.2]]:
		_tube(PackedVector3Array([Vector3(0, k[0], 0), Vector3(k[1] * 0.045, k[0] + 0.018, k[2] * 0.045)]), PackedFloat32Array([0.018, 0.010]), 6, "wood", Color("9a8d78"), 0.0)
	_grip_wrap(-0.055, 0.055, 0.0175, LINEN)


func _oar_breaker() -> void:
	_rod(-0.120, 0.34, 0.0155, 0.0165, "wood", ASH, 0.0)
	_grip_wrap(-0.060, 0.060, 0.0175, TEAL)
	_plate(_p2([-0.018, 0.30, 0.018, 0.30, 0.056, 0.38, 0.062, 0.60, 0.044, 0.632, 0.010, 0.612, -0.022, 0.640, -0.060, 0.606, -0.056, 0.38]), 0.0125, [], 0.0, ASH.lightened(0.05), ASH, "wood", 0.0)
	for y: float in [0.42, 0.54]:
		_plate(_p2([-0.063, y, 0.063, y, 0.063, y + 0.026, -0.063, y + 0.026]), 0.0150, [], 0.0, IRON)
		for z in [-0.040, 0.0, 0.040]:
			for x in [1.0, -1.0]:
				_spike(Vector3(0.014 * x, y + 0.013, z), Vector3(x, 0, 0), 0.016, 0.006, IRON)


func _root_cudgel() -> void:
	for i in 3:  # three roots grown round one another
		var pts := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 12:
			var u := k / 11.0
			var a := TAU * i / 3.0 + u * 7.0
			var wide := 0.008 + 0.030 * smoothstep(0.55, 0.9, u) * (1.0 - 0.7 * smoothstep(0.92, 1.0, u))
			pts.append(Vector3(cos(a) * wide, lerpf(-0.11, 0.54, u), sin(a) * wide))
			radii.append(0.0095 + 0.013 * smoothstep(0.5, 0.88, u) * (1.0 - 0.6 * smoothstep(0.93, 1.0, u)))
		_tube(pts, radii, 7, "wood", [OAK, Color("6a5236"), Color("7c6242")][i], 0.0)
	_gem(Vector3(0, 0.47, 0), 0.026, 0.030, 0.030, AMBER)
	_grip_wrap(-0.055, 0.055, 0.0185, GREEN)


# --- Warhammers --------------------------------------------------------------------------------------------------------------

func _hammer_head(y: float, back: float, front: float, r0: float, r1: float, colour: Color) -> void:
	var lay := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, y, 0))
	_lathe([Vector2(-back, 0.0005), Vector2(-back, r0), Vector2(-back + 0.014, r0 * 1.14), Vector2(-back + 0.030, r0), Vector2(front - 0.034, r1), Vector2(front - 0.016, r1 * 1.16), Vector2(front, r1 * 1.06), Vector2(front, 0.0005)] as Array[Vector2], 8, "metal", colour, 1.0, 1.0, lay)


func _long_sledge() -> void:
	_haft(-0.32, 0.92, 0.0170, ASH, LEATHER)
	_hammer_head(0.92, 0.105, 0.105, 0.046, 0.046, IRON)
	_rod(0.86, 0.985, 0.028, 0.028, "metal", IRON.lightened(0.1), 1.0)


func _beaked_hammer() -> void:
	_haft(-0.34, 1.00, 0.0155, OAK, NAVY)
	_hammer_head(0.97, 0.020, 0.100, 0.024, 0.030, STEEL)
	_tube(_p3([0.975, 0.010, 0.985, 0.070, 0.970, 0.120, 0.930, 0.165]), PackedFloat32Array([0.020, 0.016, 0.010, 0.0012]), 6, "metal", STEEL, 1.0, 0.7)
	_rod(0.93, 1.02, 0.022, 0.020, "metal", IRON, 1.0)
	_spike(Vector3(0, 1.015, 0), Vector3.UP, 0.13, 0.012, STEEL)
	_straps(0.74, 0.93, 0.0155, IRON)


func _masons_verdict() -> void:
	_haft(-0.34, 0.98, 0.0175, COAL.lightened(0.12), LINEN, BRONZE_)
	var block := _p2([-0.118, 0.862, -0.130, 0.880, -0.130, 1.000, -0.118, 1.018, 0.108, 1.018, 0.120, 1.000, 0.120, 0.880, 0.108, 0.862])
	_plate(block, 0.058, [], 0.0, STONE, STONE, "plain", 0.0)
	for z: float in [-0.085, 0.075]:
		_plate(_p2([z - 0.013, 0.856, z + 0.013, 0.856, z + 0.013, 1.024, z - 0.013, 1.024]), 0.063, [], 0.0, BRONZE_)
	_plate(_p2([-0.030, 0.940, 0.0, 0.900, 0.030, 0.940, 0.0, 0.980]), 0.062, [], 0.0, GOLD_)
	_rod(1.010, 1.045, 0.024, 0.018, "metal", BRONZE_, 1.0)



## A knuckle of black stone with the fire still in its cracks.
func _gatekeeper() -> void:
	_haft(-0.34, 0.96, 0.0175, COAL, LEATHER, IRON)
	var rock := COAL.lightened(0.05)
	_plate(_p2([-0.112, 0.880, -0.140, 0.925, -0.128, 0.990, -0.084, 1.026, 0.052, 1.040, 0.118, 1.004, 0.134, 0.930, 0.098, 0.868, -0.020, 0.852]), 0.060, [], 0.0, rock, rock.lightened(0.2), "plain", 0.0)
	var hot := Color(1.0, 0.46, 0.12)
	for crack: PackedVector2Array in [_p2([-0.100, 0.950, -0.050, 0.932, -0.012, 0.958, -0.050, 0.946]), _p2([0.004, 0.900, 0.046, 0.944, 0.036, 1.004, 0.030, 0.950]), _p2([0.060, 0.930, 0.110, 0.952, 0.082, 0.950])]:
		_plate(crack, 0.0625, [], 0.0, hot, hot, "plain", 0.0)
	for z: float in [-0.060, 0.064]:
		_plate(_p2([z - 0.010, 0.848, z + 0.010, 0.848, z + 0.010, 1.036, z - 0.010, 1.036]), 0.066, [], 0.0, IRON)
	_rod(1.020, 1.060, 0.024, 0.016, "metal", IRON, 1.0)


# --- Spears --------------------------------------------------------------------------------------------------------------------

func _spear_haft(colour: Color, wrap: Color, foot := IRON) -> void:
	_rod(-0.78, 1.12, 0.0145, 0.0130, "wood", colour, 0.0)
	_rod(-0.85, -0.76, 0.005, 0.0175, "metal", foot, 1.0)
	for y: float in [-0.10, 0.36]:
		_rod(y, y + 0.16, 0.0163, 0.0163, "weave", wrap, 0.0)


func _boar_spear() -> void:
	_spear_haft(OAK, LEATHER)
	_rod(1.06, 1.18, 0.0185, 0.0125, "metal", IRON, 1.0)
	for z in [1.0, -1.0]:
		_tube(_p3([1.150, 0.010 * z, 1.158, 0.050 * z, 1.185, 0.078 * z]), PackedFloat32Array([0.010, 0.0085, 0.005]), 6, "metal", IRON, 1.0)
	_blade([[1.17, 0.014, 0.0080], [1.22, 0.040, 0.0075], [1.30, 0.043, 0.0068], [1.42, 0.026, 0.0050], [1.50, 0.0008, 0.0006]], 0.0)


func _lake_trident() -> void:
	_spear_haft(ASH, TEAL, VERDIGRIS)
	_rod(1.05, 1.16, 0.0185, 0.0150, "metal", VERDIGRIS, 1.0)
	_tube(_p3([1.250, -0.082, 1.185, -0.070, 1.160, 0.0, 1.185, 0.070, 1.250, 0.082]), PackedFloat32Array([0.0095, 0.0105, 0.0125, 0.0105, 0.0095]), 7, "metal", VERDIGRIS, 1.0)
	for z in [-0.082, 0.0, 0.082]:
		var tall := 1.46 if z == 0.0 else 1.40
		_rod(1.16 if z == 0.0 else 1.25, 1.20, 0.0095, 0.0095, "metal", VERDIGRIS, 1.0)
		_blade([[1.24, 0.0080, 0.0070, z], [tall - 0.085, 0.0070, 0.0060, z], [tall - 0.080, 0.0190, 0.0055, z], [tall, 0.0008, 0.0006, z]], 0.0, VERDIGRIS.lightened(0.15), Color("cfe0d4"))


func _glass_needle() -> void:
	_spear_haft(Color("b8b4ac"), NAVY, Color("8d9aa4"))
	_rod(1.04, 1.12, 0.0180, 0.0220, "metal", Color("8d9aa4"), 1.0)
	_gem(Vector3(0, 1.18, 0), 0.026, 0.330, 0.090, ICE)
	for i in 3:
		var a := TAU * i / 3.0
		_gem(Vector3(cos(a) * 0.020, 1.13, sin(a) * 0.020), 0.011, 0.100, 0.030, ICE.lightened(0.2), Vector3(cos(a) * 0.35, 1, sin(a) * 0.35).normalized())


# --- Polearms and scythes ----------------------------------------------------------------------------------------------------------

func _watch_halberd() -> void:
	_haft(-0.72, 1.12, 0.0155, OAK, NAVY)
	_plate(_p2([-0.010, 1.060, -0.010, 1.180, -0.060, 1.192, -0.120, 1.236, -0.150, 1.250, -0.158, 1.150, -0.140, 1.040, -0.110, 0.990, -0.070, 1.036]), 0.0085, [3, 4, 5, 6, 7], 0.020)
	_plate(_p2([0.010, 1.080, 0.010, 1.150, 0.060, 1.136, 0.118, 1.082, 0.066, 1.096]), 0.0080, [2, 3, 4], 0.008)
	_rod(1.03, 1.21, 0.0205, 0.0185, "metal", IRON, 1.0)
	_blade([[1.20, 0.014, 0.0085], [1.26, 0.021, 0.0075], [1.40, 0.013, 0.0055], [1.53, 0.0008, 0.0006]], 0.0)
	_straps(0.82, 1.03, 0.0155, IRON)


func _boathook_bill() -> void:
	_haft(-0.70, 1.10, 0.0155, ASH, TEAL)
	_rod(1.02, 1.12, 0.0205, 0.0170, "metal", IRON, 1.0)
	_fang([[1.10, 0.018, -0.020, 0.0085], [1.22, 0.022, -0.030, 0.0080], [1.32, 0.012, -0.046, 0.0070], [1.40, -0.024, -0.084, 0.0056], [1.43, -0.070, -0.112, 0.0040], [1.405, -0.116, -0.128, 0.0020]])
	_spike(Vector3(0, 1.34, 0.006), Vector3(0, 1, 0.12).normalized(), 0.150, 0.012, STEEL)
	_spike(Vector3(0, 1.18, 0.016), Vector3(0, 0.25, 1).normalized(), 0.085, 0.010, STEEL)


func _river_glaive() -> void:
	_haft(-0.70, 1.00, 0.0155, OAK, TEAL, BRASS)
	_rod(0.93, 1.02, 0.0210, 0.0240, "metal", BRASS, 1.0)
	_fang([[1.00, 0.022, -0.020, 0.0080], [1.10, 0.026, -0.036, 0.0076], [1.24, 0.026, -0.052, 0.0068], [1.36, 0.030, -0.046, 0.0056], [1.46, 0.046, -0.018, 0.0042], [1.53, 0.066, 0.058, 0.0014]])
	_rod(0.86, 0.93, 0.0180, 0.0300, "weave", CRIMSON, 0.0)


func _heron_glaive() -> void:
	_haft(-0.72, 1.02, 0.0140, Color("5c4a58"), LINEN, Color("a49ab0"))
	_plate(_p2([-0.018, 0.990, 0.018, 0.990, 0.060, 1.030, 0.016, 1.050, -0.016, 1.050, -0.060, 1.030]), 0.0110, [], 0.0, Color("a49ab0"))
	_fang([[1.04, 0.010, -0.014, 0.0070], [1.16, 0.004, -0.030, 0.0066], [1.30, 0.004, -0.030, 0.0058], [1.44, 0.020, -0.012, 0.0046], [1.56, 0.052, 0.032, 0.0030], [1.62, 0.080, 0.078, 0.0010]], Color("a4a0b0"), Color("ece8f4"))
	for i in 5:  # feathers tied below the blade
		var a := lerpf(-0.9, 0.9, i / 4.0)
		var out := Vector3(sin(a), -1.4, cos(a)).normalized()
		_tube(PackedVector3Array([Vector3(0, 0.985, 0.014), Vector3(0, 0.985, 0.014) + out * 0.07, Vector3(0, 0.985, 0.014) + out * 0.15]), PackedFloat32Array([0.003, 0.012, 0.002]), 5, "plain", [PEARL, NAVY, Color("8d9aa4")][i % 3], 0.0, 0.3)


func _harvest_scythe() -> void:
	_tube(_p3([-0.62, 0.05, -0.30, 0.012, 0.0, 0.0, 0.40, 0.0, 0.80, 0.022, 1.10, 0.020]), PackedFloat32Array([0.015, 0.0155, 0.0155, 0.0155, 0.015, 0.0165]), 8, "wood", ASH, 0.0)
	for y: float in [-0.10, 0.34]:
		_rod(y, y + 0.16, 0.0176, 0.0176, "weave", LEATHER, 0.0)
	_rod(1.04, 1.14, 0.0215, 0.0215, "metal", IRON, 1.0)
	_scythe_blade(1.09, 0.62, 0.16, STEEL, EDGE)


## A long hooked blade leaving the haft at `y` toward -z and drooping.
func _scythe_blade(y: float, far: float, droop: float, steel: Color, bright: Color) -> void:
	var points := PackedVector2Array()
	var n := 9
	for i in n:
		var u := i / float(n - 1)
		points.append(Vector2(0.010 - far * u, y + 0.030 + 0.050 * sin(u * PI * 0.8) - droop * u * u))
	for i in n - 1:
		var u := 1.0 - (i + 1) / float(n - 1)
		points.append(Vector2(0.010 - far * u, y + 0.030 + 0.050 * sin(u * PI * 0.8) - droop * u * u - 0.066 * (1.0 - u * 0.75)))
	_plate(points, 0.0052, range(n - 1, 2 * n - 2), 0.016, steel, bright)


func _dusk_scythe() -> void:
	_haft(-0.62, 1.10, 0.0150, COAL.lightened(0.06), VIOLET.darkened(0.4), Color("a49ab0"))
	_rod(1.04, 1.16, 0.0220, 0.0220, "metal", Color("a49ab0"), 1.0)
	_scythe_blade(1.11, 0.70, 0.30, Color("6a6478"), Color("d8ccea"))
	for i in 3:
		_gem(Vector3(0, 1.17 + i * 0.012, 0.012 + i * 0.020), 0.011, 0.066 - i * 0.012, 0.018, VIOLET.lightened(0.1), Vector3(0, 1, 0.35 + i * 0.35).normalized())


# --- Staves and what casts ----------------------------------------------------------------------------------------------------------

func _pilgrim_staff() -> void:
	_rod(-0.68, 1.10, 0.0150, 0.0145, "wood", YEW, 0.0)
	_rod(-0.74, -0.64, 0.0120, 0.0185, "metal", BRASS, 1.0)
	for y: float in [-0.10, 0.36]:
		_rod(y, y + 0.17, 0.0170, 0.0170, "weave", LINEN, 0.0)
	_lathe([Vector2(1.06, 0.018), Vector2(1.09, 0.022), Vector2(1.12, 0.014), Vector2(1.16, 0.0005)] as Array[Vector2], 8, "metal", BRASS, 1.0)
	_tube(_p3([1.085, 0.0, 1.140, -0.062, 1.215, -0.066, 1.262, 0.0, 1.215, 0.066, 1.140, 0.062, 1.085, 0.0]), _even(7, 0.0062), 6, "metal", BRASS, 1.0)
	for z in [1.0, -1.0]:  # loose rings that chime
		for k in 2:
			var c := Vector3(0, 1.150 - k * 0.012 + 0.012, (0.066 + 0.004 * k) * z)
			var loop := PackedVector3Array()
			for i in 9:
				loop.append(c + Vector3(sin(TAU * i / 8.0), cos(TAU * i / 8.0) - 1.0, 0) * 0.022)
			_tube(loop, _even(9, 0.0028), 5, "metal", GOLD_, 1.0)


func _river_cane() -> void:
	for i in 9:
		var y := lerpf(-0.70, 1.00, i / 9.0)
		var h := 1.70 / 9.0
		_lathe([Vector2(y, 0.0190), Vector2(y + 0.012, 0.0160), Vector2(y + h - 0.012, 0.0160), Vector2(y + h, 0.0190)] as Array[Vector2], 9, "wood", Color("a89a58") if i % 2 else Color("9a8c50"), 0.0)
	for y: float in [-0.70, 1.00]:
		_ball(Vector3(0, y, 0), 0.0195, VERDIGRIS)
	for y: float in [-0.08, 0.38]:
		_rod(y, y + 0.14, 0.0200, 0.0200, "weave", TEAL, 0.0)


func _willow_crook() -> void:
	_tube(PackedVector3Array([Vector3(0, -0.66, 0), Vector3(0.006, -0.3, 0.006), Vector3(0, 0, 0), Vector3(0.004, 0.40, -0.004), Vector3(0, 0.80, 0.004), Vector3(0, 0.98, 0.022), Vector3(0, 1.10, 0.020), Vector3(0, 1.19, -0.026), Vector3(0, 1.18, -0.088), Vector3(0, 1.105, -0.104), Vector3(0, 1.055, -0.072), Vector3(0, 1.065, -0.040)]),
		PackedFloat32Array([0.012, 0.015, 0.0155, 0.0155, 0.017, 0.019, 0.019, 0.017, 0.014, 0.011, 0.008, 0.004]), 8, "wood", Color("7c6848"), 0.0)
	_gem(Vector3(0, 1.115, -0.038), 0.023, 0.034, 0.034, AMBER)
	for k: Array in [[1.00, 0.030, 0.9], [1.14, 0.012, 0.6], [0.84, 0.010, -0.9]]:  # a few leaves still growing
		_tube(PackedVector3Array([Vector3(0, k[0], k[1]), Vector3(k[2] * 0.020, k[0] + 0.030, k[1] + 0.024), Vector3(k[2] * 0.034, k[0] + 0.050, k[1] + 0.050)]), PackedFloat32Array([0.003, 0.012, 0.001]), 5, "plain", GREEN.lightened(0.15), 0.0, 0.25)
	for y: float in [-0.10, 0.36]:
		_rod(y, y + 0.16, 0.0178, 0.0178, "weave", GREEN, 0.0)


func _choir_staff() -> void:
	_haft(-0.64, 1.02, 0.0145, Color("4a4256"), VIOLET.darkened(0.4), Color("a49ab0"))
	for i in 3:
		var a := TAU * i / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		_tube(PackedVector3Array([Vector3.UP * 0.98, Vector3.UP * 1.04 + out * 0.042, Vector3.UP * 1.12 + out * 0.050, Vector3.UP * 1.19 + out * 0.030]), PackedFloat32Array([0.010, 0.008, 0.0065, 0.0025]), 6, "metal", Color("a49ab0"), 1.0)
	_gem(Vector3(0, 1.10, 0), 0.030, 0.150, 0.070, VIOLET.lightened(0.18))


func _hazel_wand() -> void:
	_tube(PackedVector3Array([Vector3(0, -0.07, 0.004), Vector3(0, 0, 0), Vector3(0.003, 0.10, -0.003), Vector3(-0.002, 0.22, 0.003), Vector3(0, 0.34, 0)]), PackedFloat32Array([0.0115, 0.0100, 0.0085, 0.0065, 0.0030]), 7, "wood", Color("8a6440"), 0.0)
	_grip_wrap(-0.045, 0.045, 0.0118, GREEN)
	_tube(PackedVector3Array([Vector3(0, 0.15, 0), Vector3(0.018, 0.185, 0.008), Vector3(0.030, 0.205, 0.016)]), PackedFloat32Array([0.0055, 0.0040, 0.0010]), 5, "wood", Color("8a6440"), 0.0)
	_ring(0.06, 0.0125, 0.010, BRASS)


func _tide_wand() -> void:
	_grip_wrap(-0.060, 0.045, 0.0110, TEAL)
	_ball(Vector3(0, -0.070, 0), 0.013, PEARL)
	_rod(0.040, 0.26, 0.0100, 0.0065, "plain", PEARL, 0.35)
	var pts := PackedVector3Array()  # a shell wound at the tip
	var radii := PackedFloat32Array()
	for i in 22:
		var u := i / 21.0
		var a := u * TAU * 2.4
		var r := 0.040 * pow(1.0 - u, 1.1) + 0.002
		pts.append(Vector3(0.012 * u, 0.300 + sin(a - PI / 2) * r, cos(a - PI / 2) * r))
		radii.append(0.017 * (1.0 - u) + 0.002)
	_tube(pts, radii, 7, "plain", Color("d8b8a8"), 0.35)


# --- Bows and crossbows ----------------------------------------------------------------------------------------------------------------

## Limbs from points (y, z) of the upper half, mirrored. The archer is at +z.
func _limbs(upper: Array, radii: Array, colour: Color, pattern := "wood", flat_ := 1.5) -> void:
	for side in [1.0, -1.0]:
		var pts := PackedVector3Array()
		for i in range(0, upper.size(), 2):
			pts.append(Vector3(0, upper[i] * side, upper[i + 1]))
		_tube(pts, PackedFloat32Array(radii), 7, pattern, colour, 0.0, flat_)
		_tips.append(pts[-1])


func _ash_shortbow() -> void:
	_limbs([0.0, 0.0, 0.10, -0.004, 0.26, 0.016, 0.42, 0.066, 0.54, 0.132], [0.0115, 0.0110, 0.0095, 0.0075, 0.0045], ASH)
	_grip_wrap(-0.055, 0.055, 0.0165, LEATHER)
	for y: float in [0.24, -0.24]:
		_ring(y, 0.0165, 0.024, LINEN)


func _horn_recurve() -> void:
	_limbs([0.0, 0.0, 0.08, 0.004, 0.18, -0.018, 0.32, 0.010, 0.44, 0.074, 0.52, 0.100, 0.60, 0.082, 0.64, 0.050], [0.0135, 0.0125, 0.0115, 0.0105, 0.0085, 0.0070, 0.0060, 0.0035], HORN, "plain", 1.7)
	for side in [1.0, -1.0]:
		_tube(PackedVector3Array([Vector3(0, 0.18 * side, -0.027), Vector3(0, 0.32 * side, 0.001), Vector3(0, 0.44 * side, 0.066)]), PackedFloat32Array([0.0060, 0.0062, 0.0040]), 6, "plain", AMBER.darkened(0.15), 0.0, 2.2)
		_ring(0.10 * side, 0.0205, 0.022, BRASS)
	_grip_wrap(-0.060, 0.060, 0.0175, CRIMSON)
	_tips = PackedVector3Array([Vector3(0, 0.60, 0.086), Vector3(0, -0.60, 0.086)])


func _yew_longbow() -> void:
	_limbs([0.0, 0.0, 0.12, 0.0, 0.34, 0.022, 0.58, 0.076, 0.78, 0.152], [0.0135, 0.0130, 0.0115, 0.0090, 0.0050], YEW, "wood", 1.25)
	_grip_wrap(-0.060, 0.060, 0.0175, NAVY)
	for side in [1.0, -1.0]:
		_tube(PackedVector3Array([Vector3(0, 0.755 * side, 0.141), Vector3(0, 0.80 * side, 0.160), Vector3(0, 0.825 * side, 0.158)]), PackedFloat32Array([0.0065, 0.0060, 0.0015]), 6, "plain", BONE, 0.0)
		for y: float in [0.30, 0.52]:
			_tube(_p3([y * side, lerpf(0.017, 0.062, (y - 0.30) / 0.22), (y + 0.02) * side, lerpf(0.019, 0.067, (y - 0.30) / 0.22)]), _even(2, 0.0125), 7, "weave", GREEN, 0.0, 1.2)


## Stock along +y, the bow across it at `at`, its top toward +z.
func _tiller(at: float, wood: Color, metal: Color) -> void:
	_plate(_p2([-0.030, -0.300, 0.018, -0.300, 0.022, -0.060, 0.022, at + 0.02, -0.008, at + 0.02, -0.016, 0.10, -0.022, -0.04, -0.052, -0.17, -0.062, -0.28]), 0.018, [], 0.0, wood, wood, "wood", 0.0)
	_plate(_p2([0.022, 0.02, 0.028, 0.02, 0.028, at, 0.022, at]), 0.009, [], 0.0, metal)
	_tube(_p3([0.02, -0.018, -0.03, -0.050, -0.10, -0.062]), _even(3, 0.0045), 5, "metal", metal, 1.0)
	_lathe([Vector2(-0.012, 0.012), Vector2(0.012, 0.012)] as Array[Vector2], 8, "metal", metal, 1.0, 1.0, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.06, 0.026)))


func _cross_limbs(at: float, half: float, back: float, r: float, colour: Color, pattern: String, metal: float) -> void:
	for x in [1.0, -1.0]:
		_tube(PackedVector3Array([Vector3(0, at, 0.012), Vector3(x * half * 0.5, at + 0.006, 0.014), Vector3(x * half * 0.86, at - back * 0.5, 0.016), Vector3(x * half, at - back, 0.016)]), PackedFloat32Array([r, r * 0.92, r * 0.7, r * 0.4]), 6, pattern, colour, metal)
		_tube(PackedVector3Array([Vector3(x * half * 0.98, at - back, 0.017), Vector3(0, 0.075, 0.030)]), _even(2, 0.0022), 4, "weave", LINEN, 0.0)
	_rod(at - 0.030, at + 0.030, 0.0, 0.0, "weave", LEATHER, 0.0)
	_plate(_p2([-0.012, at - 0.026, 0.026, at - 0.026, 0.026, at + 0.026, -0.012, at + 0.026]), 0.022, [], 0.0, LEATHER, LEATHER, "weave", 0.0)


func _hunting_crossbow() -> void:
	_tiller(0.36, OAK, BRASS)
	_cross_limbs(0.36, 0.30, 0.095, 0.0135, YEW, "wood", 0.0)
	_tube(PackedVector3Array([Vector3(-0.030, 0.385, 0.008), Vector3(-0.034, 0.44, 0.008), Vector3(0, 0.46, 0.008), Vector3(0.034, 0.44, 0.008), Vector3(0.030, 0.385, 0.008)]), _even(5, 0.0048), 5, "metal", IRON, 1.0)


func _dock_winch() -> void:
	_tiller(0.42, Color("4e3a2c"), IRON)
	_cross_limbs(0.42, 0.36, 0.110, 0.0150, STEEL, "metal", 1.0)
	for x in [1.0, -1.0]:  # the winch at the butt
		_lathe([Vector2(-0.006, 0.030), Vector2(0.006, 0.030)] as Array[Vector2], 10, "metal", BRASS, 1.0, 1.0, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x * 0.030, -0.22, 0.012)))
		_tube(PackedVector3Array([Vector3(x * 0.034, -0.22, 0.012), Vector3(x * 0.042, -0.18, 0.050), Vector3(x * 0.066, -0.18, 0.050)]), _even(3, 0.0045), 5, "metal", IRON, 1.0)
	_tube(PackedVector3Array([Vector3(0.012, -0.20, 0.034), Vector3(0.010, 0.05, 0.034)]), _even(2, 0.0030), 4, "weave", LINEN, 0.0)


# --- Fist weapons -------------------------------------------------------------------------------------------------------------------------

func _dockers_bands() -> void:
	_plate(_p2([-0.018, -0.046, -0.040, -0.048, -0.050, -0.020, -0.050, 0.020, -0.040, 0.048, -0.018, 0.046]), 0.024, [], 0.0, IRON)
	for y: float in [-0.034, -0.012, 0.012, 0.034]:
		_gem(Vector3(0, y, -0.050), 0.0105, 0.012, 0.004, STEEL, Vector3(0, 0, -1))
	_tube(_p3([-0.046, -0.016, -0.050, 0.020, 0.0, 0.034, 0.050, 0.020, 0.046, -0.016]), _even(5, 0.0085), 6, "weave", LEATHER, 0.0, 2.0)


func _lynx_claws() -> void:
	_plate(_p2([-0.014, -0.050, -0.034, -0.050, -0.040, 0.0, -0.034, 0.050, -0.014, 0.050]), 0.022, [], 0.0, BRONZE_)
	_tube(_p3([-0.048, -0.014, -0.050, 0.024, 0.0, 0.036, 0.050, 0.024, 0.048, -0.014]), _even(5, 0.0085), 6, "weave", CRIMSON, 0.0, 2.0)
	var out := Basis(Vector3.RIGHT, -PI / 2)  # claws run along the fingers
	for y: float in [-0.036, 0.0, 0.036]:
		_fang([[0.030, 0.007, -0.008, 0.0042], [0.110, 0.012, -0.008, 0.0038], [0.180, 0.004, -0.013, 0.0030], [0.235, -0.018, -0.020, 0.0008]], STEEL, EDGE, Transform3D(out, Vector3(0, y, 0)))


# --- Shields ---------------------------------------------------------------------------------------------------------------------------------

func _board_shield() -> void:
	_board(_round(24, 0.29, 0.29), 0.030, "wood", 0.0, func(u: float, a: float, p: Vector2) -> Color:
		if u < 0.2:
			return IRON
		return (TEAL if int(a * 8.0) % 2 else LINEN).darkened(0.08 * (int((p.x + 1.0) * 16.0) % 2)), IRON)
	_lathe([Vector2(0.074, 0.072), Vector2(0.094, 0.062), Vector2(0.112, 0.036), Vector2(0.120, 0.0005)] as Array[Vector2], 12, "metal", IRON, 1.0, 1.0, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO))


func _crossing_kite() -> void:
	_board(_p2([0.0, 0.34, 0.12, 0.335, 0.20, 0.30, 0.235, 0.22, 0.235, 0.10, 0.215, -0.04, 0.175, -0.18, 0.11, -0.32, 0.045, -0.42, 0.0, -0.46, -0.045, -0.42, -0.11, -0.32, -0.175, -0.18, -0.215, -0.04, -0.235, 0.10, -0.235, 0.22, -0.20, 0.30, -0.12, 0.335]), 0.055, "metal", 0.45, func(_u: float, _a: float, p: Vector2) -> Color:
		if absf(p.y - 0.06 - absf(p.x) * -0.5) < 0.055:  # one arch over the water
			return GOLD_
		return NAVY if p.y > 0.03 - absf(p.x) * 0.5 else Color("5c7c94"), BRASS)


func _shellback_buckler() -> void:
	_board(_round(20, 0.185, 0.205), 0.060, "plain", 0.25, func(u: float, a: float, _p: Vector2) -> Color:
		if u < 0.3:
			return Color("7a8a5c")
		return [Color("5c7050"), Color("6e7c4c"), Color("4e6450")][(int(a * 10.0) + int(u * 5.0)) % 3], BRONZE_)
	for i in 6:
		var a := TAU * i / 6.0
		_gem(Vector3(-0.092, sin(a) * 0.095, cos(a) * 0.095), 0.022, 0.014, 0.006, Color("8a9464"), Vector3(-1, 0, 0))


# --- Loose things -------------------------------------------------------------------------------------------------------------------------------

func _arrow() -> void:
	_rod(0.0, 0.70, 0.0040, 0.0040, "wood", ASH, 0.0)
	_blade([[0.695, 0.0040, 0.0036], [0.705, 0.0115, 0.0030], [0.755, 0.0006, 0.0005]], 0.0)
	for i in 3:
		var a := TAU * i / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		_face([out * 0.004 + Vector3.UP * 0.02, out * 0.016 + Vector3.UP * 0.025, out * 0.013 + Vector3.UP * 0.09, out * 0.004 + Vector3.UP * 0.12], out.cross(Vector3.UP), "plain", CRIMSON if i == 0 else LINEN, 0.0)


func _bolt() -> void:
	_rod(0.0, 0.34, 0.0050, 0.0050, "wood", OAK, 0.0)
	_blade([[0.335, 0.0050, 0.0045], [0.350, 0.0110, 0.0040], [0.400, 0.0006, 0.0005]], 0.0)
	for x in [1.0, -1.0]:
		_face([Vector3(x * 0.005, 0.01, 0), Vector3(x * 0.018, 0.012, 0), Vector3(x * 0.015, 0.075, 0), Vector3(x * 0.005, 0.10, 0)], Vector3.BACK, "plain", TEAL, 0.0)
