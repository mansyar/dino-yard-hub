class_name HubDoor
extends Node3D

## One station door for the hub: a doorway prop with a chunky one-word
## Fredoka sign along the far yard edge. The PROGRAM door is enterable
## and leads to the Program-a-Dino station; the other four doors stay
## locked — the nearest door in range shows a steady highlight and the
## one button gives a locked door a soft wiggle.
##
## The selection, sign-word, banned-word, highlight, and wiggle rules are
## pure static helpers so they can be tested headlessly without a running
## tree. The wiggle advances through step_wiggle(delta), so tests drive it
## deterministically instead of depending on frame callbacks.

const SIGN_WORDS := ["PROGRAM", "TRUCKS", "SPACE", "FARM", "DRIVE"]
const OPEN_WORD := "PROGRAM"
const STATION_SCENE_PATH := "res://scenes/program_a_dino.tscn"
const BANNED_WORDS := ["wrong", "fail", "game over", "hurry", "try harder"]
const FONT_PATH := "res://assets/fonts/Fredoka-Bold.ttf"
const FIRST_DOOR_X := -8.0
const DOOR_SPACING_X := 4.0
const DOOR_ROW_Z := -8.0
const INTERACT_RANGE := 3.5
const WIGGLE_DURATION := 0.6
const WIGGLE_AMPLITUDE := 0.12
const WIGGLE_FREQUENCY := 20.0
const HIGHLIGHT_ENERGY := 0.65
const DIM_ENERGY := 0.0
const HIGHLIGHT_COLOR := Color(1.0, 0.9, 0.6)

var sign_word := ""
var _highlighted := false
var _wiggle_remaining := 0.0
var _motif_kind := ""
var _panel: MeshInstance3D
var _panel_material: StandardMaterial3D
var _frame_material: StandardMaterial3D
var _sign_material: StandardMaterial3D
var _sign_label: Label3D


func build_visuals(word: String) -> void:
	## Build the doorway prop for this door: chunky colour-coded frame
	## posts and lintel with ball finials, the locked tinted panel with
	## its friendly latch bar and a simple picture motif, a stone step,
	## and the high-contrast sign board carrying the one-word Fredoka
	## label above the doorway. Appearance only: the panel stays shut,
	## the highlight stays steady, and the wiggle is unchanged.
	sign_word = word
	_motif_kind = motif_for_word(word)
	_frame_material = StandardMaterial3D.new()
	_frame_material.albedo_color = frame_color_for_word(word)
	_frame_material.roughness = 0.85
	var finial_material := StandardMaterial3D.new()
	finial_material.albedo_color = frame_color_for_word(word).lightened(0.18)
	finial_material.roughness = 0.8
	_sign_material = StandardMaterial3D.new()
	_sign_material.albedo_color = sign_color_for_word(word)
	_sign_material.roughness = 0.85
	_panel_material = StandardMaterial3D.new()
	_panel_material.albedo_color = panel_color_for_word(word)
	_panel_material.roughness = 0.85
	_panel_material.emission_enabled = true
	_panel_material.emission = HIGHLIGHT_COLOR
	_panel_material.emission_energy_multiplier = emission_energy_for_highlighted(_highlighted)
	_panel = _make_box(
		self, "Panel", Vector3(1.9, 2.6, 0.18), Vector3(0.0, 1.3, 0.0), _panel_material
	)
	var lock_material := StandardMaterial3D.new()
	lock_material.albedo_color = Color(0.93, 0.86, 0.66)
	lock_material.roughness = 0.6
	_make_box(_panel, "LockBar", Vector3(1.6, 0.22, 0.09), Vector3(0.0, -0.82, 0.13), lock_material)
	_make_sphere(
		_panel, "LockKnob", Vector3(0.12, 0.12, 0.08), Vector3(0.0, -0.82, 0.2), _frame_material
	)
	# Richer panel face: a frame-colour inset border and two darker
	# plank grooves so the panel reads built, not a flat tint slab.
	_make_box(
		_panel, "TrimTop", Vector3(1.66, 0.12, 0.05), Vector3(0.0, 1.14, 0.105), _frame_material
	)
	_make_box(
		_panel, "TrimBottom", Vector3(1.66, 0.12, 0.05), Vector3(0.0, -1.14, 0.105), _frame_material
	)
	_make_box(
		_panel, "TrimLeft", Vector3(0.12, 2.4, 0.05), Vector3(-0.83, 0.0, 0.105), _frame_material
	)
	_make_box(
		_panel, "TrimRight", Vector3(0.12, 2.4, 0.05), Vector3(0.83, 0.0, 0.105), _frame_material
	)
	var groove_material := _toy_material(panel_color_for_word(word).darkened(0.22))
	_make_box(
		_panel, "GrooveL", Vector3(0.05, 2.2, 0.03), Vector3(-0.45, 0.0, 0.1), groove_material
	)
	_make_box(_panel, "GrooveR", Vector3(0.05, 2.2, 0.03), Vector3(0.45, 0.0, 0.1), groove_material)
	_build_motif(word)
	_make_box(self, "PostLeft", Vector3(0.44, 3.2, 0.4), Vector3(-1.22, 1.6, 0.0), _frame_material)
	_make_box(self, "PostRight", Vector3(0.44, 3.2, 0.4), Vector3(1.22, 1.6, 0.0), _frame_material)
	_make_box(
		self, "PostBaseL", Vector3(0.62, 0.3, 0.55), Vector3(-1.22, 0.15, 0.02), _frame_material
	)
	_make_box(
		self, "PostBaseR", Vector3(0.62, 0.3, 0.55), Vector3(1.22, 0.15, 0.02), _frame_material
	)
	_make_box(self, "Lintel", Vector3(2.88, 0.42, 0.4), Vector3(0.0, 3.16, 0.0), _frame_material)
	_make_sphere(
		self, "FinialLeft", Vector3(0.24, 0.24, 0.18), Vector3(-1.3, 3.16, 0.24), finial_material
	)
	_make_sphere(
		self, "FinialRight", Vector3(0.24, 0.24, 0.18), Vector3(1.3, 3.16, 0.24), finial_material
	)
	var step_material := StandardMaterial3D.new()
	step_material.albedo_color = Color(0.74, 0.68, 0.56)
	step_material.roughness = 0.95
	_make_box(self, "Step", Vector3(2.1, 0.14, 0.6), Vector3(0.0, 0.07, 0.42), step_material)
	_make_box(
		self, "SignBoard", Vector3(3.3, 1.06, 0.16), Vector3(0.0, 3.82, -0.02), _sign_material
	)
	_sign_label = Label3D.new()
	_sign_label.name = "Sign"
	_sign_label.text = word
	_sign_label.font = load(FONT_PATH) as Font
	_sign_label.font_size = 128
	_sign_label.pixel_size = 0.006
	_sign_label.modulate = Color.WHITE
	_sign_label.outline_size = 16
	_sign_label.outline_modulate = Color(0.12, 0.08, 0.04)
	_sign_label.position = Vector3(0.0, 3.82, 0.15)
	add_child(_sign_label)


func set_highlighted(highlighted: bool) -> void:
	## Steady highlight while selected: a constant emission energy, never
	## pulsing or flashing. Unselected doors stay dim.
	_highlighted = highlighted
	if _panel_material != null:
		_panel_material.emission_energy_multiplier = emission_energy_for_highlighted(highlighted)


func is_highlighted() -> bool:
	return _highlighted


func trigger_wiggle() -> void:
	## Start (or restart) the soft wiggle. Harmless when pressed again
	## mid-wiggle: the remaining time simply resets to the full duration.
	_wiggle_remaining = WIGGLE_DURATION
	_apply_wiggle_rotation()


func step_wiggle(delta: float) -> void:
	## Advance the wiggle by one step and settle the panel rotation back
	## to rest once the duration has elapsed.
	if _wiggle_remaining <= 0.0:
		return
	_wiggle_remaining = maxf(0.0, _wiggle_remaining - delta)
	_apply_wiggle_rotation()


func is_wiggling() -> bool:
	return _wiggle_remaining > 0.0


func wiggle_remaining_time() -> float:
	return _wiggle_remaining


func is_open() -> bool:
	## Only the PROGRAM door opens, leading to the station scene; every
	## other door stays locked and wiggles when pressed.
	return sign_word == OPEN_WORD


func is_locked() -> bool:
	return not is_open()


func get_panel() -> MeshInstance3D:
	return _panel


func get_panel_material() -> StandardMaterial3D:
	return _panel_material


func get_sign_label() -> Label3D:
	return _sign_label


func get_frame_material() -> StandardMaterial3D:
	return _frame_material


func get_sign_material() -> StandardMaterial3D:
	return _sign_material


func get_motif_kind() -> String:
	return _motif_kind


func get_motif() -> Node3D:
	if _panel == null:
		return null
	return _panel.get_node_or_null("Motif") as Node3D


static func door_position_for_index(index: int) -> Vector3:
	## Position of one door in the row along the far yard edge (-Z).
	return Vector3(FIRST_DOOR_X + float(index) * DOOR_SPACING_X, 0.0, DOOR_ROW_Z)


static func all_door_positions() -> Array[Vector3]:
	## The five door positions in sign order, left to right.
	var positions: Array[Vector3] = []
	for index in SIGN_WORDS.size():
		positions.append(door_position_for_index(index))
	return positions


static func nearest_door_index(
	player_position: Vector3, door_positions: Array[Vector3], max_range: float
) -> int:
	## Index of the nearest door within max_range (XZ distance, boundary
	## inclusive), or -1 when no door is in range. Ties keep the first door.
	var best_index := -1
	var best_distance := max_range
	for index in door_positions.size():
		var offset := door_positions[index] - player_position
		var distance := Vector2(offset.x, offset.z).length()
		if distance > max_range:
			continue
		if best_index == -1 or distance < best_distance:
			best_index = index
			best_distance = distance
	return best_index


static func contains_banned_word(text: String) -> bool:
	## True when text contains any banned sign word (case-insensitive).
	## Child-facing copy stays free of pressure and failure language.
	var lowered := text.to_lower()
	for banned in BANNED_WORDS:
		if lowered.contains(banned):
			return true
	return false


static func emission_energy_for_highlighted(highlighted: bool) -> float:
	## The constant emission energy for a highlight state: bright when
	## selected, fully dim otherwise. Constant either way — never strobing.
	return HIGHLIGHT_ENERGY if highlighted else DIM_ENERGY


static func wiggle_angle_for_remaining(remaining: float) -> float:
	## Panel roll for a wiggle with the given remaining time: a decaying
	## oscillation that is exactly at rest outside the wiggle window.
	if remaining <= 0.0 or remaining > WIGGLE_DURATION:
		return 0.0
	var elapsed := WIGGLE_DURATION - remaining
	var envelope := remaining / WIGGLE_DURATION
	return WIGGLE_AMPLITUDE * envelope * sin(elapsed * WIGGLE_FREQUENCY)


static func frame_color_for_word(word: String) -> Color:
	## The chunky frame colour that gives each door its identity:
	## PROGRAM green, TRUCKS orange, SPACE blue-purple, FARM warm
	## yellow, DRIVE teal. Unknown words fall back to plain wood.
	match word:
		"PROGRAM":
			return Color(0.20, 0.62, 0.30)
		"TRUCKS":
			return Color(0.94, 0.50, 0.16)
		"SPACE":
			return Color(0.27, 0.30, 0.70)
		"FARM":
			return Color(0.90, 0.67, 0.18)
		"DRIVE":
			return Color(0.10, 0.56, 0.58)
		_:
			return Color(0.45, 0.32, 0.20)


static func panel_color_for_word(word: String) -> Color:
	## The muted tinted panel colour paired with each frame colour:
	## recognisably the door's own hue, still calm and dim when locked.
	match word:
		"PROGRAM":
			return Color(0.56, 0.68, 0.54)
		"TRUCKS":
			return Color(0.80, 0.61, 0.44)
		"SPACE":
			return Color(0.44, 0.47, 0.64)
		"FARM":
			return Color(0.68, 0.63, 0.41)
		"DRIVE":
			return Color(0.46, 0.63, 0.63)
		_:
			return Color(0.36, 0.40, 0.46)


static func sign_color_for_word(word: String) -> Color:
	## The deep sign-board colour behind each white Fredoka word, a
	## darker shade of the door identity (red for DRIVE) so the word
	## stays legible at desk distance.
	match word:
		"PROGRAM":
			return Color(0.13, 0.44, 0.22)
		"TRUCKS":
			return Color(0.76, 0.35, 0.10)
		"SPACE":
			return Color(0.17, 0.18, 0.48)
		"FARM":
			return Color(0.74, 0.51, 0.11)
		"DRIVE":
			return Color(0.66, 0.24, 0.19)
		_:
			return Color(0.45, 0.32, 0.20)


static func motif_for_word(word: String) -> String:
	## The simple friendly picture-shape on each door panel: a code
	## card with an arrow for PROGRAM, a truck for TRUCKS, a rocket
	## and ringed planet for SPACE, a barn leaf for FARM, and a
	## vanishing road for DRIVE. Unknown words fall back to the card.
	match word:
		"PROGRAM":
			return "card"
		"TRUCKS":
			return "wheel"
		"SPACE":
			return "rocket"
		"FARM":
			return "leaf"
		"DRIVE":
			return "road"
		_:
			return "card"


func _apply_wiggle_rotation() -> void:
	if _panel != null:
		_panel.rotation.z = wiggle_angle_for_remaining(_wiggle_remaining)


func _make_box(
	parent: Node3D, node_name: String, size: Vector3, position: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = position
	parent.add_child(instance)
	return instance


func _toy_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	return material


func _make_cylinder(
	parent: Node3D,
	node_name: String,
	top_radius: float,
	bottom_radius: float,
	height: float,
	position: Vector3,
	material: Material
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 20
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = position
	parent.add_child(instance)
	return instance


func _make_sphere(
	parent: Node3D, node_name: String, radii: Vector3, position: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 16
	mesh.rings = 10
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = position
	instance.scale = radii
	parent.add_child(instance)
	return instance


func _build_motif(word: String) -> void:
	## Attach this door's flat picture motif to the front of the panel:
	## chunky toy shapes in bright colours against the muted panel.
	## The motif root rides on the panel, so it wiggles with the door.
	var motif := Node3D.new()
	motif.name = "Motif"
	motif.position = Vector3(0.0, 0.32, 0.12)
	_panel.add_child(motif)
	match motif_for_word(word):
		"wheel":
			_build_wheel_motif(motif)
		"rocket":
			_build_rocket_motif(motif)
		"leaf":
			_build_leaf_motif(motif)
		"road":
			_build_road_motif(motif)
		_:
			_build_card_motif(motif)


func _build_card_motif(motif: Node3D) -> void:
	# PROGRAM: a big cream code card with three bold coloured blocks
	# (like chunky code bricks) and a friendly green arrow under it.
	_make_box(
		motif,
		"Card",
		Vector3(1.3, 0.85, 0.08),
		Vector3(0.0, 0.22, 0.0),
		_toy_material(Color(0.97, 0.94, 0.85))
	)
	var slot_colors := [Color(0.30, 0.65, 0.35), Color(0.95, 0.55, 0.25), Color(0.35, 0.50, 0.90)]
	for slot in 3:
		_make_box(
			motif,
			"Slot%d" % slot,
			Vector3(0.2, 0.36, 0.04),
			Vector3(-0.36 + float(slot) * 0.36, 0.28, 0.06),
			_toy_material(slot_colors[slot])
		)
	var arrow_material := _toy_material(Color(0.25, 0.62, 0.32))
	_make_box(
		motif, "ArrowShaft", Vector3(0.75, 0.18, 0.07), Vector3(-0.12, -0.52, 0.0), arrow_material
	)
	var arrow_head := _make_cylinder(
		motif, "ArrowHead", 0.01, 0.26, 0.42, Vector3(0.42, -0.52, 0.0), arrow_material
	)
	arrow_head.rotation.z = -PI * 0.5


func _build_wheel_motif(motif: Node3D) -> void:
	# TRUCKS: a chunky truck profile in side view — cargo bed, cab
	# with a cream window, and one big friendly wheel under the bed.
	var body := _toy_material(Color(0.94, 0.50, 0.16))
	var cream := _toy_material(Color(0.96, 0.90, 0.74))
	var dark := _toy_material(Color(0.25, 0.24, 0.26))
	_make_box(motif, "Bed", Vector3(0.8, 0.45, 0.09), Vector3(-0.32, 0.32, 0.0), body)
	_make_box(motif, "Cab", Vector3(0.52, 0.62, 0.09), Vector3(0.38, 0.4, 0.0), body)
	_make_box(motif, "CabWindow", Vector3(0.34, 0.26, 0.03), Vector3(0.4, 0.52, 0.06), cream)
	_make_box(motif, "Chassis", Vector3(1.5, 0.14, 0.07), Vector3(0.0, -0.02, 0.0), dark)
	var tyre := _make_cylinder(motif, "Tyre", 0.34, 0.34, 0.12, Vector3(-0.38, -0.3, 0.02), dark)
	tyre.rotation.x = PI * 0.5
	var hub := _make_cylinder(motif, "Hub", 0.16, 0.16, 0.16, Vector3(-0.38, -0.3, 0.06), cream)
	hub.rotation.x = PI * 0.5
	var dot := _make_cylinder(motif, "HubDot", 0.08, 0.08, 0.06, Vector3(-0.38, -0.3, 0.13), body)
	dot.rotation.x = PI * 0.5
	var tyre2 := _make_cylinder(
		motif, "TyreFront", 0.26, 0.26, 0.12, Vector3(0.45, -0.38, 0.02), dark
	)
	tyre2.rotation.x = PI * 0.5
	var hub2 := _make_cylinder(
		motif, "HubFront", 0.12, 0.12, 0.16, Vector3(0.45, -0.38, 0.06), cream
	)
	hub2.rotation.x = PI * 0.5
	_make_box(motif, "GroundLine", Vector3(1.5, 0.12, 0.06), Vector3(0.0, -0.72, 0.0), cream)


func _build_rocket_motif(motif: Node3D) -> void:
	# SPACE: a big friendly rocket with a round window, red fins, a
	# soft flame puff underneath, and a ringed planet beside it.
	var body := _toy_material(Color(0.96, 0.94, 0.90))
	var red := _toy_material(Color(0.85, 0.34, 0.30))
	_make_cylinder(motif, "Body", 0.27, 0.3, 1.05, Vector3(-0.12, -0.05, 0.0), body)
	_make_cylinder(motif, "Nose", 0.01, 0.27, 0.5, Vector3(-0.12, 0.72, 0.0), red)
	var window := _make_cylinder(
		motif,
		"Window",
		0.13,
		0.13,
		0.06,
		Vector3(-0.12, 0.18, 0.27),
		_toy_material(Color(0.25, 0.35, 0.75))
	)
	window.rotation.x = PI * 0.5
	for side in [-1.0, 1.0]:
		var fin := _make_box(
			motif,
			"FinL" if side < 0.0 else "FinR",
			Vector3(0.42, 0.6, 0.08),
			Vector3(-0.12 + side * 0.4, -0.5, 0.0),
			red
		)
		fin.rotation.z = -side * 0.35
	_make_cylinder(
		motif,
		"Flame",
		0.19,
		0.01,
		0.45,
		Vector3(-0.12, -0.82, 0.0),
		_toy_material(Color(0.98, 0.62, 0.25))
	)
	_make_sphere(
		motif,
		"Planet",
		Vector3(0.24, 0.24, 0.1),
		Vector3(0.58, 0.55, 0.02),
		_toy_material(Color(0.55, 0.45, 0.85))
	)
	var ring := _make_cylinder(
		motif,
		"PlanetRing",
		0.36,
		0.36,
		0.05,
		Vector3(0.58, 0.55, 0.0),
		_toy_material(Color(0.98, 0.62, 0.25))
	)
	ring.rotation.x = 1.25
	var star := _make_sphere(
		motif,
		"StarDot",
		Vector3(0.13, 0.13, 0.05),
		Vector3(-0.62, 0.5, 0.0),
		_toy_material(Color(0.98, 0.82, 0.30))
	)
	star.rotation.z = PI * 0.25


func _build_leaf_motif(motif: Node3D) -> void:
	# FARM: a chunky little barn with a gabled roof and a big green
	# leaf painted on its cream door, plus a warm sun dot.
	var barn := _toy_material(Color(0.72, 0.30, 0.22))
	var roof_mat := _toy_material(Color(0.45, 0.32, 0.20))
	_make_box(motif, "Barn", Vector3(1.05, 0.75, 0.08), Vector3(0.0, -0.18, 0.0), barn)
	var roof_l := _make_box(
		motif, "RoofL", Vector3(0.78, 0.15, 0.09), Vector3(-0.3, 0.42, 0.01), roof_mat
	)
	roof_l.rotation.z = 0.62
	var roof_r := _make_box(
		motif, "RoofR", Vector3(0.78, 0.15, 0.09), Vector3(0.3, 0.42, 0.01), roof_mat
	)
	roof_r.rotation.z = -0.62
	_make_box(
		motif,
		"BarnDoor",
		Vector3(0.42, 0.52, 0.03),
		Vector3(0.0, -0.3, 0.06),
		_toy_material(Color(0.97, 0.93, 0.80))
	)
	var leaf := _make_sphere(
		motif,
		"Leaf",
		Vector3(0.17, 0.27, 0.05),
		Vector3(0.0, -0.26, 0.09),
		_toy_material(Color(0.32, 0.68, 0.32))
	)
	leaf.rotation.z = -0.7
	_make_sphere(
		motif,
		"Sun",
		Vector3(0.18, 0.18, 0.06),
		Vector3(0.64, 0.6, 0.0),
		_toy_material(Color(0.98, 0.80, 0.28))
	)


func _build_road_motif(motif: Node3D) -> void:
	# DRIVE: a road vanishing up the panel — stacked bands narrowing
	# with height, slanted pale edge lines, and shrinking centre
	# dashes so the perspective reads at a glance.
	var road_mat := _toy_material(Color(0.30, 0.29, 0.33))
	var cream := _toy_material(Color(0.97, 0.93, 0.80))
	var widths := [1.45, 1.05, 0.68, 0.4]
	var heights := [-0.55, -0.18, 0.16, 0.46]
	for seg in 4:
		_make_box(
			motif,
			"Seg%d" % seg,
			Vector3(widths[seg], 0.36, 0.06),
			Vector3(0.0, heights[seg], 0.0),
			road_mat
		)
	var edge_l := _make_box(
		motif, "EdgeL", Vector3(0.09, 1.35, 0.04), Vector3(-0.52, -0.05, 0.04), cream
	)
	edge_l.rotation.z = -0.34
	var edge_r := _make_box(
		motif, "EdgeR", Vector3(0.09, 1.35, 0.04), Vector3(0.52, -0.05, 0.04), cream
	)
	edge_r.rotation.z = 0.34
	var dash_widths := [0.2, 0.15, 0.11]
	var dash_heights := [-0.5, -0.05, 0.38]
	for dash in 3:
		_make_box(
			motif,
			"Dash%d" % dash,
			Vector3(dash_widths[dash], 0.22, 0.03),
			Vector3(0.0, dash_heights[dash], 0.05),
			cream
		)
