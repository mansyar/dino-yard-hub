class_name Hub
extends Node3D

## Bounded yard hub scene root: spawns the Valley placements through
## PlacementsLoader (vertex-colour materials included), keeps the subset
## inside the fence as in-yard scenery and the wider layout beyond it as
## the lush outside border, then spawns the hub-local placements file
## (hub-placements.json, all outside the fence) under OutsideScenery so
## the shared placements.json the proof yard loads stays untouched.
## Builds the fence boundary visuals, the five locked station doors with
## their word signs, and the storybook decoration layers
## (HubDecoration), and applies vertex-colour materials to the
## scene-authored T. rex. build_hub() is idempotent, like
## ProofYard.build_proof(). The playable clamp lives on HubTrex; the fence
## sits outside it so the T. rex can never visually cross the rails.
##
## Door interaction lives here: each physics step the nearest door in
## range gets a steady highlight, the one button wiggles a locked door
## or opens the PROGRAM door to the station. The selection and stepping
## rules are plain methods over the built doors so tests can drive them
## headlessly.

const PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/placements.json"
const HUB_PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/hub-placements.json"
const SCENERY_NODE := "Scenery"
const OUTSIDE_SCENERY_NODE := "OutsideScenery"
const HUB_PLACEMENTS_NODE := "HubPlacements"
const DECORATION_NODE := "Decoration"
const FENCE_NODE := "Fence"
const DOORS_NODE := "Doors"
const TREX_NODE := "HubTrex"
const ACTION_INTERACT := "interact"
const FENCE_HALF_EXTENTS := Vector2(14.0, 10.0)
const FENCE_POST_SPACING := 2.0
const FENCE_POST_HEIGHT := 1.4
const FENCE_RAIL_HEIGHTS := [0.55, 1.15]
const NEST_NODE := "Nest"
const NEST_MARKERS_NODE := "NestMarkers"
const NEST_PROPS_NODE := "NestProps"
const NEST_BABIES_NODE := "NestBabies"
const NEST_SPOT_COUNT := 12
const NEST_GRID_COLS := 4
const NEST_GRID_ORIGIN := Vector3(5.9, 0.0, 2.9)
const NEST_GRID_SPACING := 1.7
const BABY_INTERACT_RANGE := 3.0
const MUSIC_PLAYER_NODE := "HubMusic"
const SFX_PLAYER_NODE := "HubSfx"
const VOICE_PLAYER_NODE := "HubVoice"

var loader: PlacementsLoader
var hub_loader: PlacementsLoader
var placements_path := PLACEMENTS_PATH
var hub_placements_path := HUB_PLACEMENTS_PATH
var doors: Array[HubDoor] = []
var save_profile_path := SaveService.DEFAULT_PROFILE_PATH
var save_service: SaveService
var nest_babies: Array[BabyDino] = []
var _built := false
var _nest_spots: Array[Vector3] = []
var _nest_props: Array = []
var _nest_built := false
var _spawned := 0
var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var _spoken_door_word := ""


func _ready() -> void:
	AudioBuses.apply_buses()
	build_hub()


func _physics_process(delta: float) -> void:
	if not _built:
		return
	var trex := get_node_or_null(TREX_NODE) as Node3D
	if trex == null:
		return
	step_interaction(delta, trex.position)
	if Input.is_action_just_pressed(ACTION_INTERACT):
		if not interact_with_nearest_baby(trex.position):
			interact_with_nearest_door(trex.position)


func build_hub() -> int:
	## Spawn the in-yard Valley scenery subset, keep the wider layout
	## outside the fence, build the fence, doors, and decoration, and
	## apply vertex-colour materials to the T. rex. Idempotent: a second
	## call spawns nothing new and returns the same scenery count. Returns
	## the in-yard spawned scenery count, or -1 when placements fail.
	if _built:
		return _spawned
	var scenery := _ensure_child(SCENERY_NODE)
	loader = PlacementsLoader.new()
	scenery.add_child(loader)
	var spawned := loader.load_placements(placements_path)
	if spawned < 0:
		printerr(
			"Hub: placements failed to load from '%s'; hub scenery not built" % placements_path
		)
		return -1
	_separate_outside_yard(loader)
	_spawned = loader.get_child_count()
	# Hub-local kit placements (framing/border trees and plants replacing
	# the retired procedural vegetation) load under OutsideScenery from
	# their own file, so the shared placements the proof yard spawns —
	# and therefore the in-yard count above — stay unchanged. Every hub
	# entry is authored outside the fence at measured scale 1.0.
	hub_loader = PlacementsLoader.new()
	hub_loader.name = HUB_PLACEMENTS_NODE
	_ensure_child(OUTSIDE_SCENERY_NODE).add_child(hub_loader)
	if hub_loader.load_placements(hub_placements_path) < 0:
		printerr(
			(
				"Hub: hub placements failed to load from '%s'; hub scenery not built"
				% hub_placements_path
			)
		)
		return -1
	build_fence()
	build_doors()
	build_decoration()
	build_nest_corner()
	load_saved_babies()
	var trex := get_node_or_null(TREX_NODE)
	if trex != null:
		PlacementsLoader.apply_vertex_color_materials(trex)
	_start_music()
	_built = true
	return _spawned


func build_decoration() -> HubDecoration:
	## Build the storybook dressing (ground layers, paths, bunting, hills
	## and sky) as the Decoration child. Idempotent: an
	## already-built decoration is returned untouched.
	var decoration := get_node_or_null(DECORATION_NODE) as HubDecoration
	if decoration == null:
		decoration = HubDecoration.new()
		decoration.name = DECORATION_NODE
		add_child(decoration)
	decoration.build_decoration()
	return decoration


func build_fence() -> void:
	## Build the fence boundary visuals: posts around the yard rectangle
	## plus two rails per side. Idempotent: an already-built fence is left
	## untouched.
	var fence := _ensure_child(FENCE_NODE)
	if fence.get_child_count() > 0:
		return
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.45, 0.32, 0.2)
	wood.roughness = 0.9
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.18, FENCE_POST_HEIGHT, 0.18)
	post_mesh.material = wood
	var post_positions := fence_post_positions(FENCE_HALF_EXTENTS, FENCE_POST_SPACING)
	for post_index in post_positions.size():
		# Slight deterministic height and tilt variation so the fence
		# reads hand-built; positions, bounds, and rails are unchanged.
		var height_scale := 1.0 + float(post_index % 3 - 1) * 0.045
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.scale = Vector3(1.0, height_scale, 1.0)
		post.position = (
			post_positions[post_index] + Vector3(0.0, FENCE_POST_HEIGHT * height_scale * 0.5, 0.0)
		)
		post.rotation.z = float(post_index % 5 - 2) * 0.02
		fence.add_child(post)
	_add_rail(fence, Vector3(0.0, 0.0, -FENCE_HALF_EXTENTS.y), FENCE_HALF_EXTENTS.x * 2.0, wood)
	_add_rail(fence, Vector3(0.0, 0.0, FENCE_HALF_EXTENTS.y), FENCE_HALF_EXTENTS.x * 2.0, wood)
	_add_rail(
		fence, Vector3(-FENCE_HALF_EXTENTS.x, 0.0, 0.0), FENCE_HALF_EXTENTS.y * 2.0, wood, PI * 0.5
	)
	_add_rail(
		fence, Vector3(FENCE_HALF_EXTENTS.x, 0.0, 0.0), FENCE_HALF_EXTENTS.y * 2.0, wood, PI * 0.5
	)


func build_doors() -> int:
	## Build the five locked station doors along the far yard edge, each
	## with its one-word sign. Idempotent: an already-built row is collected
	## and left untouched. Returns the door count.
	var doors_node := _ensure_child(DOORS_NODE)
	if doors_node.get_child_count() > 0:
		_collect_doors()
		return doors.size()
	for index in HubDoor.SIGN_WORDS.size():
		var word: String = HubDoor.SIGN_WORDS[index]
		var door := HubDoor.new()
		door.name = "Door_" + word
		door.position = HubDoor.door_position_for_index(index)
		doors_node.add_child(door)
		door.build_visuals(word)
	_collect_doors()
	return doors.size()


func selected_door_for(player_position: Vector3) -> HubDoor:
	## The nearest built door within interaction range of the player, or
	## null when no door is in range (or no doors have been built).
	var positions: Array[Vector3] = []
	for door in doors:
		positions.append(door.position)
	var index := HubDoor.nearest_door_index(player_position, positions, HubDoor.INTERACT_RANGE)
	if index < 0:
		return null
	return doors[index]


func refresh_door_highlights(player_position: Vector3) -> HubDoor:
	## Point the steady highlight at the nearest door in range: exactly
	## that door is highlighted and every other door stays dim. Returns
	## the selected door, or null when nothing is in range.
	var selected := selected_door_for(player_position)
	for door in doors:
		door.set_highlighted(door == selected)
	_speak_selected_door(selected)
	return selected


func interact_with_nearest_door(player_position: Vector3) -> bool:
	## One-button press at the nearest door: the PROGRAM door opens to
	## the station scene; a locked door gives a soft wiggle and stays shut.
	## Returns true when a door was in range to respond.
	var selected := refresh_door_highlights(player_position)
	if selected == null:
		return false
	if selected.is_open():
		if is_inside_tree():
			get_tree().change_scene_to_file(HubDoor.STATION_SCENE_PATH)
		return true
	selected.trigger_wiggle()
	_sfx_player = AudioBuses.ensure_player(self, SFX_PLAYER_NODE, AudioBuses.SFX_BUS)
	AudioBuses.play_on(_sfx_player, AudioBuses.WIGGLE_SFX)
	return true


func step_interaction(delta: float, player_position: Vector3) -> HubDoor:
	## One interaction step: refresh the proximity highlights, advance
	## every door wiggle and settled nest baby by delta. Returns the
	## highlighted door, if any.
	var selected := refresh_door_highlights(player_position)
	refresh_baby_highlights(player_position)
	for door in doors:
		door.step_wiggle(delta)
	for baby in nest_babies:
		baby.step_behavior(delta)
	return selected


func build_nest_corner() -> int:
	## Build the nest corner inside the fence: a marker disc per nest
	## spot plus the manifested nest props from the hub placements
	## file. Spot order comes from the file's nest_spots entries (each
	## index is a SaveService nest_spot), falling back to the computed
	## grid. Idempotent. Returns the spot count.
	if _nest_built:
		return _nest_spots.size()
	var nest := _ensure_child(NEST_NODE)
	_load_nest_layout()
	var markers := Node3D.new()
	markers.name = NEST_MARKERS_NODE
	nest.add_child(markers)
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = 0.55
	disc_mesh.bottom_radius = 0.55
	disc_mesh.height = 0.07
	disc_mesh.radial_segments = 20
	var disc_material := StandardMaterial3D.new()
	disc_material.albedo_color = Color(0.85, 0.72, 0.45)
	disc_material.roughness = 1.0
	disc_mesh.material = disc_material
	for spot in _nest_spots:
		var disc := MeshInstance3D.new()
		disc.mesh = disc_mesh
		disc.position = spot + Vector3(0.0, 0.035, 0.0)
		markers.add_child(disc)
	var props_loader := PlacementsLoader.new()
	props_loader.name = NEST_PROPS_NODE
	nest.add_child(props_loader)
	for entry_value in _nest_props:
		if entry_value is Dictionary:
			props_loader.spawn_entry(entry_value as Dictionary)
	var holder := Node3D.new()
	holder.name = NEST_BABIES_NODE
	nest.add_child(holder)
	_nest_built = true
	return _nest_spots.size()


func load_saved_babies() -> int:
	## Spawn one settled baby per record in the save profile, each at
	## its saved nest spot. Re-running rebuilds the nest babies from
	## the profile, so a fresh profile yields an empty nest. Returns
	## the number of babies spawned.
	save_service = SaveService.new(save_profile_path)
	var holder := _nest_babies_holder()
	for child in holder.get_children():
		holder.remove_child(child)
		child.free()
	nest_babies.clear()
	if _nest_spots.is_empty():
		_nest_spots = _default_nest_spots()
	for record in save_service.babies():
		var spot := int(record.get("nest_spot", -1))
		if spot < 0 or spot >= _nest_spots.size():
			continue
		var baby := BabyDino.new(str(record.get("species", "")))
		baby.name = "NestBabySpot%d" % spot
		holder.add_child(baby)
		baby.position = _nest_spots[spot]
		baby.nest_spot = spot
		baby.set_settle_anchor(_nest_spots[spot])
		nest_babies.append(baby)
	return nest_babies.size()


func selected_baby_for(player_position: Vector3) -> BabyDino:
	## The nearest settled baby within walk-up range, or null when no
	## baby is in range (or none have been loaded).
	var positions: Array[Vector3] = []
	for baby in nest_babies:
		positions.append(baby.position)
	var index := HubDoor.nearest_door_index(player_position, positions, BABY_INTERACT_RANGE)
	if index < 0:
		return null
	return nest_babies[index]


func refresh_baby_highlights(player_position: Vector3) -> BabyDino:
	## Point the steady highlight ring at the nearest baby in range:
	## exactly that baby is highlighted and every other stays dim.
	## Returns the selected baby, or null when nothing is in range.
	var selected := selected_baby_for(player_position)
	for baby in nest_babies:
		baby.set_highlighted(baby == selected)
	return selected


func interact_with_nearest_baby(player_position: Vector3) -> bool:
	## One-button press at the nearest baby: the baby hops. Returns
	## true when a baby was in range to respond.
	var selected := refresh_baby_highlights(player_position)
	if selected == null:
		return false
	selected.hop()
	return true


func _start_music() -> void:
	## Start the gentle hub pad loop on the Music bus. The stream is a
	## looping copy so the shared preload keeps its default settings.
	_music_player = AudioBuses.ensure_player(self, MUSIC_PLAYER_NODE, AudioBuses.MUSIC_BUS)
	_music_player.stream = AudioBuses.make_looping(AudioBuses.HUB_PAD)
	if is_inside_tree() and not _music_player.playing:
		_music_player.play()


func _speak_selected_door(selected: HubDoor) -> void:
	## Speak the selected door's name once per selection change. The
	## last spoken word resets when no door is in range, so walking
	## away and back speaks the name again.
	var word := "" if selected == null else selected.sign_word
	if word == _spoken_door_word:
		return
	_spoken_door_word = word
	if word == "":
		return
	var stream := AudioBuses.door_voice_stream(word)
	if stream == null:
		return
	_voice_player = AudioBuses.ensure_player(self, VOICE_PLAYER_NODE, AudioBuses.VOICE_BUS)
	AudioBuses.play_on(_voice_player, stream)


func _collect_doors() -> void:
	doors.clear()
	var doors_node := get_node_or_null(DOORS_NODE) as Node3D
	if doors_node == null:
		return
	for child in doors_node.get_children():
		if child is HubDoor:
			doors.append(child as HubDoor)


static func fence_post_positions(half_extents: Vector2, spacing: float) -> Array[Vector3]:
	## Post positions around the yard rectangle perimeter, corners included
	## exactly once. Spacing is approximate: each side is divided into whole
	## steps of at most the requested spacing.
	var positions: Array[Vector3] = []
	var steps_x := maxi(1, int(round(half_extents.x * 2.0 / spacing)))
	var steps_z := maxi(1, int(round(half_extents.y * 2.0 / spacing)))
	for step in steps_x + 1:
		var x := -half_extents.x + (2.0 * half_extents.x * float(step) / float(steps_x))
		positions.append(Vector3(x, 0.0, -half_extents.y))
		positions.append(Vector3(x, 0.0, half_extents.y))
	for step in range(1, steps_z):
		var z := -half_extents.y + (2.0 * half_extents.y * float(step) / float(steps_z))
		positions.append(Vector3(-half_extents.x, 0.0, z))
		positions.append(Vector3(half_extents.x, 0.0, z))
	return positions


static func within_half_extents(position: Vector3, half_extents: Vector2) -> bool:
	## True when position lies inside the rectangle centred on the origin
	## (boundary inclusive).
	return absf(position.x) <= half_extents.x and absf(position.z) <= half_extents.y


static func nest_spot_position(index: int) -> Vector3:
	## Computed nest-corner spot for a SaveService nest_spot index: a
	## 4-by-3 grid inside the fence, mirroring the nest_spots entries
	## in hub-placements.json (the file is what build_nest_corner reads).
	var clamped := clampi(index, 0, NEST_SPOT_COUNT - 1)
	var row := clamped / NEST_GRID_COLS
	var col := clamped % NEST_GRID_COLS
	return (
		NEST_GRID_ORIGIN
		+ Vector3(float(col) * NEST_GRID_SPACING, 0.0, float(row) * NEST_GRID_SPACING)
	)


func _default_nest_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for index in NEST_SPOT_COUNT:
		spots.append(nest_spot_position(index))
	return spots


func _load_nest_layout() -> void:
	## Read nest_spots and nest_props from the hub placements file.
	## Any malformed or missing data falls back to the computed grid
	## with no props, so the corner still builds.
	_nest_spots = _default_nest_spots()
	_nest_props = []
	var file := FileAccess.open(hub_placements_path, FileAccess.READ)
	if file == null:
		return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return
	file.close()
	if not (json.data is Dictionary):
		return
	var data := json.data as Dictionary
	var entries = data.get("nest_spots", [])
	if entries is Array and (entries as Array).size() == NEST_SPOT_COUNT:
		var loaded: Array[Vector3] = []
		for entry_value in entries:
			if not (entry_value is Dictionary):
				return
			var position = (entry_value as Dictionary).get("position", [])
			if not (position is Array) or (position as Array).size() != 3:
				return
			loaded.append(Vector3(float(position[0]), float(position[1]), float(position[2])))
		_nest_spots = loaded
	var props = data.get("nest_props", [])
	if props is Array:
		_nest_props = props as Array


func _nest_babies_holder() -> Node3D:
	var nest := _ensure_child(NEST_NODE)
	var holder := nest.get_node_or_null(NEST_BABIES_NODE) as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = NEST_BABIES_NODE
		nest.add_child(holder)
	return holder


func _ensure_child(node_name: String) -> Node3D:
	var child := get_node_or_null(node_name) as Node3D
	if child == null:
		child = Node3D.new()
		child.name = node_name
		add_child(child)
	return child


func _separate_outside_yard(parent: Node) -> void:
	# The placements file is the wider Valley layout: pieces inside the
	# fence stay under the loader as in-yard scenery, and the rest are
	# kept beyond the fence as the lush outside border instead of being
	# freed. Both parents sit at the hub origin, so positions carry over
	# unchanged; non-spatial children are left alone.
	var outside := _ensure_child(OUTSIDE_SCENERY_NODE)
	for child in parent.get_children():
		var child3d := child as Node3D
		if child3d == null:
			continue
		if not within_half_extents(child3d.position, FENCE_HALF_EXTENTS):
			parent.remove_child(child3d)
			outside.add_child(child3d)


func _add_rail(
	fence: Node3D, center: Vector3, length: float, material: Material, yaw: float = 0.0
) -> void:
	for rail_height in FENCE_RAIL_HEIGHTS:
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(length, 0.12, 0.08)
		rail_mesh.material = material
		var rail := MeshInstance3D.new()
		rail.mesh = rail_mesh
		rail.position = center + Vector3(0.0, float(rail_height), 0.0)
		rail.rotation.y = yaw
		fence.add_child(rail)
