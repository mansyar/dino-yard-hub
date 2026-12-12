class_name HubDoor
extends Node3D

## One locked station door for the hub: a doorway prop with a chunky
## one-word Fredoka sign along the far yard edge. Every door stays locked
## in this track — the nearest door in range shows a steady highlight and
## the one button gives it a soft wiggle; no door opens here (the PROGRAM
## door becomes enterable in RM-4).
##
## The selection, sign-word, banned-word, highlight, and wiggle rules are
## pure static helpers so they can be tested headlessly without a running
## tree. The wiggle advances through step_wiggle(delta), so tests drive it
## deterministically instead of depending on frame callbacks.

const SIGN_WORDS := ["PROGRAM", "TRUCKS", "SPACE", "FARM", "DRIVE"]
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
const PANEL_COLOR := Color(0.36, 0.4, 0.46)
const HIGHLIGHT_COLOR := Color(1.0, 0.9, 0.6)

var sign_word := ""
var _highlighted := false
var _wiggle_remaining := 0.0
var _panel: MeshInstance3D
var _panel_material: StandardMaterial3D
var _sign_label: Label3D


func build_visuals(word: String) -> void:
	## Build the doorway prop for this door: frame posts and lintel, the
	## locked panel with its lock bar, and the sign board carrying the
	## one-word Fredoka label above the doorway.
	sign_word = word
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.45, 0.32, 0.2)
	frame_material.roughness = 0.9
	_panel_material = StandardMaterial3D.new()
	_panel_material.albedo_color = PANEL_COLOR
	_panel_material.roughness = 0.85
	_panel_material.emission_enabled = true
	_panel_material.emission = HIGHLIGHT_COLOR
	_panel_material.emission_energy_multiplier = emission_energy_for_highlighted(_highlighted)
	_panel = _make_box(
		self, "Panel", Vector3(1.9, 2.6, 0.18), Vector3(0.0, 1.3, 0.0), _panel_material
	)
	var lock_material := StandardMaterial3D.new()
	lock_material.albedo_color = Color(0.22, 0.2, 0.18)
	lock_material.roughness = 0.7
	_make_box(_panel, "LockBar", Vector3(1.9, 0.18, 0.08), Vector3(0.0, 0.15, 0.13), lock_material)
	_make_box(self, "PostLeft", Vector3(0.32, 3.1, 0.32), Vector3(-1.15, 1.55, 0.0), frame_material)
	_make_box(self, "PostRight", Vector3(0.32, 3.1, 0.32), Vector3(1.15, 1.55, 0.0), frame_material)
	_make_box(self, "Lintel", Vector3(2.62, 0.32, 0.34), Vector3(0.0, 3.05, 0.0), frame_material)
	_make_box(self, "SignBoard", Vector3(2.9, 0.85, 0.1), Vector3(0.0, 3.65, -0.02), frame_material)
	_sign_label = Label3D.new()
	_sign_label.name = "Sign"
	_sign_label.text = word
	_sign_label.font = load(FONT_PATH) as Font
	_sign_label.font_size = 128
	_sign_label.pixel_size = 0.005
	_sign_label.modulate = Color.WHITE
	_sign_label.outline_size = 12
	_sign_label.outline_modulate = Color(0.15, 0.1, 0.05)
	_sign_label.position = Vector3(0.0, 3.65, 0.08)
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
	## Locked in this track: no door opens here, PROGRAM included (RM-4).
	return false


func is_locked() -> bool:
	return not is_open()


func get_panel() -> MeshInstance3D:
	return _panel


func get_panel_material() -> StandardMaterial3D:
	return _panel_material


func get_sign_label() -> Label3D:
	return _sign_label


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
