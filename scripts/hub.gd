class_name Hub
extends Node3D

## Bounded yard hub scene root: spawns the Valley placements subset that
## falls inside the fence through PlacementsLoader (vertex-colour materials
## included), builds the fence boundary visuals and the five locked station
## doors with their word signs, and applies vertex-colour materials to the
## scene-authored T. rex. build_hub() is idempotent, like
## ProofYard.build_proof(). The playable clamp lives on HubTrex; the fence
## sits outside it so the T. rex can never visually cross the rails.
##
## Door interaction lives here: each physics step the nearest door in
## range gets a steady highlight, the one button wiggles it, and every
## door stays locked in this track. The selection and stepping rules are
## plain methods over the built doors so tests can drive them headlessly.

const PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/placements.json"
const SCENERY_NODE := "Scenery"
const FENCE_NODE := "Fence"
const DOORS_NODE := "Doors"
const TREX_NODE := "HubTrex"
const ACTION_INTERACT := "interact"
const FENCE_HALF_EXTENTS := Vector2(14.0, 10.0)
const FENCE_POST_SPACING := 2.0
const FENCE_POST_HEIGHT := 1.4
const FENCE_RAIL_HEIGHTS := [0.55, 1.15]

var loader: PlacementsLoader
var placements_path := PLACEMENTS_PATH
var doors: Array[HubDoor] = []
var _built := false
var _spawned := 0


func _ready() -> void:
	build_hub()


func _physics_process(delta: float) -> void:
	if not _built:
		return
	var trex := get_node_or_null(TREX_NODE) as Node3D
	if trex == null:
		return
	step_interaction(delta, trex.position)
	if Input.is_action_just_pressed(ACTION_INTERACT):
		interact_with_nearest_door(trex.position)


func build_hub() -> int:
	## Spawn the in-yard Valley scenery subset, build the fence, and apply
	## vertex-colour materials to the T. rex. Idempotent: a second call
	## spawns nothing new and returns the same scenery count. Returns the
	## spawned scenery count, or -1 when the placements fail to load.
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
	_prune_outside_yard(loader)
	_spawned = loader.get_child_count()
	build_fence()
	build_doors()
	var trex := get_node_or_null(TREX_NODE)
	if trex != null:
		PlacementsLoader.apply_vertex_color_materials(trex)
	_built = true
	return _spawned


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
	for post_position in fence_post_positions(FENCE_HALF_EXTENTS, FENCE_POST_SPACING):
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.position = post_position + Vector3(0.0, FENCE_POST_HEIGHT * 0.5, 0.0)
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
	return selected


func interact_with_nearest_door(player_position: Vector3) -> bool:
	## One-button press at the nearest door: a soft wiggle, and the door
	## stays locked. Returns true when a door was in range to wiggle.
	var selected := refresh_door_highlights(player_position)
	if selected == null:
		return false
	selected.trigger_wiggle()
	return true


func step_interaction(delta: float, player_position: Vector3) -> HubDoor:
	## One interaction step: refresh the proximity highlight and advance
	## every door wiggle by delta. Returns the highlighted door, if any.
	var selected := refresh_door_highlights(player_position)
	for door in doors:
		door.step_wiggle(delta)
	return selected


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


func _ensure_child(node_name: String) -> Node3D:
	var child := get_node_or_null(node_name) as Node3D
	if child == null:
		child = Node3D.new()
		child.name = node_name
		add_child(child)
	return child


func _prune_outside_yard(parent: Node) -> void:
	# The placements file is the wider Valley layout; the hub keeps only the
	# subset inside the fence and removes the rest, freeing their subtrees.
	for child in parent.get_children():
		var child3d := child as Node3D
		if child3d == null:
			continue
		if not within_half_extents(child3d.position, FENCE_HALF_EXTENTS):
			parent.remove_child(child3d)
			child3d.free()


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
