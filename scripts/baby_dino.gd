class_name BabyDino
extends Node3D

## One hatched baby dino: a manifested baby-species GLB (or a simple
## placeholder body when the GLB cannot be loaded) scaled to about a
## metre, following a target, settling around an anchor spot, and
## hopping when greeted. Motion is code-driven and stepped explicitly
## through step_behavior(delta), mirroring how Hub steps its doors, so
## tests can drive follow/settle/hop headlessly with injected deltas.
## Rigged species play their Idle/Walk clips (found case-insensitively
## and looped like the rex path); species without a usable player or
## clip fall back to a gentle procedural bob. Missing clips never
## error (FR-7).
##
## The station owns station babies (FOLLOW the rex) and the hub owns
## nest babies (SETTLE at their nest spot); this class only moves
## itself. A steady ground ring marks the walk-up highlight, the same
## steady-never-pulsing rule as the hub doors.

const MODE_FOLLOW := "follow"
const MODE_SETTLE := "settle"

const GLB_PATHS: Dictionary = {
	"triceratops-base": "res://assets/polyfork/baby-dinosaurs/triceratops-base.glb",
	"compsognathus-base": "res://assets/polyfork/baby-dinosaurs/compsognathus-base.glb",
	"stegosaurus-base": "res://assets/polyfork/baby-dinosaurs/stegosaurus-base.glb",
}

## Uniform per-species scale so the baby's largest dimension lands at
## about 1 m (manifest measured sizes: triceratops 6.26 m -> 0.16,
## compsognathus 0.998 m -> 1.0, stegosaurus 6.491 m -> 0.154).
const SPECIES_SCALES: Dictionary = {
	"triceratops-base": 0.16,
	"compsognathus-base": 1.0,
	"stegosaurus-base": 0.154,
}
const DEFAULT_SCALE := 1.0
const TARGET_MAX_DIMENSION_M := 1.0

const FOLLOW_STOP_DISTANCE := 1.4
const FOLLOW_ARRIVE_EPSILON := 0.02
const FOLLOW_SPEED := 3.0
const TURN_SPEED := 4.0
const SETTLE_RADIUS := 0.7
const SETTLE_SPEED := 0.8
const HOP_DURATION := 0.5
const HOP_HEIGHT := 0.35
const HOP_WIGGLE_AMPLITUDE := 0.18
const BOB_HEIGHT := 0.06
const HIGHLIGHT_RING_INNER_RADIUS := 0.62
const HIGHLIGHT_RING_OUTER_RADIUS := 0.78
const HIGHLIGHT_COLOR := Color(1.0, 0.85, 0.35)

var species_id := ""
var nest_spot := -1
var mode := MODE_SETTLE
var follow_target: Node3D
var settle_anchor := Vector3.ZERO
var follow_stop_distance := FOLLOW_STOP_DISTANCE
var follow_speed := FOLLOW_SPEED
var settle_radius := SETTLE_RADIUS

var _visual: Node3D
var _model: Node3D
var _anim_player: AnimationPlayer
var _idle_clip := ""
var _walk_clip := ""
var _moving := false
var _highlighted := false
var _highlight_ring: MeshInstance3D
var _elapsed := 0.0
var _hop_remaining := 0.0
var _bob_phase := 0.0
var _aabb_found := false
var _aabb_result := AABB()


func _init(p_species: String = "") -> void:
	_build_highlight_ring()
	if p_species != "":
		setup_species(p_species)


static func glb_path_for_species(species: String) -> String:
	## Manifested GLB path for a species asset_id, or "" when unmapped.
	return str(GLB_PATHS.get(species, ""))


static func scale_for_species(species: String) -> float:
	## Uniform baby scale for a species (about 1 m largest dimension).
	return float(SPECIES_SCALES.get(species, DEFAULT_SCALE))


static func hop_height_for_remaining(remaining: float) -> float:
	## Hop arc height for a hop with the given remaining time: a soft
	## sine arc that is exactly at rest outside the hop window.
	if remaining <= 0.0 or remaining > HOP_DURATION:
		return 0.0
	var elapsed := HOP_DURATION - remaining
	var envelope := sin(PI * clampf(elapsed / HOP_DURATION, 0.0, 1.0))
	return HOP_HEIGHT * envelope


static func hop_wiggle_angle_for_remaining(remaining: float) -> float:
	## Body roll while hopping: a bounded decaying wiggle, at rest
	## outside the hop window.
	if remaining <= 0.0 or remaining > HOP_DURATION:
		return 0.0
	var elapsed := HOP_DURATION - remaining
	var envelope := sin(PI * clampf(elapsed / HOP_DURATION, 0.0, 1.0))
	return HOP_WIGGLE_AMPLITUDE * envelope * sin(elapsed * 18.0)


func setup_species(species: String) -> bool:
	## Load the species GLB under the visual holder at baby scale and
	## set up its clips. An unknown species (or an unloadable GLB)
	## gets a simple placeholder body instead, so spawning never
	## errors; the motion then uses the procedural fallback.
	species_id = species
	if _visual != null:
		remove_child(_visual)
		_visual.free()
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_model = null
	_anim_player = null
	_idle_clip = ""
	_walk_clip = ""
	var glb_path := glb_path_for_species(species)
	if glb_path != "" and ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			_model = packed.instantiate() as Node3D
	if _model == null:
		_model = _build_placeholder_body()
	_model.scale = Vector3.ONE * scale_for_species(species)
	_visual.add_child(_model)
	PlacementsLoader.apply_vertex_color_materials(_model)
	_setup_animation()
	_set_moving(false)
	_update_visual_offset()
	return _model != null


func scale_factor() -> float:
	## The uniform scale currently applied to the model holder.
	if _model != null:
		return _model.scale.x
	return scale_for_species(species_id)


func scaled_max_dimension() -> float:
	## Largest dimension (m) of the visible model at baby scale,
	## measured from the runtime mesh AABBs under the visual holder.
	if _visual == null:
		return 0.0
	_aabb_found = false
	_aabb_result = AABB()
	_accumulate_aabb(_visual, Transform3D.IDENTITY)
	if not _aabb_found:
		return 0.0
	var size := _aabb_result.size
	return maxf(size.x, maxf(size.y, size.z))


func uses_clips() -> bool:
	## True when a rigged player with an Idle or Walk clip drives the
	## motion; false means the procedural bob fallback is in use.
	return _anim_player != null and (_idle_clip != "" or _walk_clip != "")


func current_clip_name() -> String:
	if _anim_player == null:
		return ""
	return _anim_player.current_animation


func is_moving() -> bool:
	return _moving


func is_following() -> bool:
	return mode == MODE_FOLLOW


func is_settled() -> bool:
	return mode == MODE_SETTLE


func set_follow_target(target: Node3D) -> void:
	## Follow a moving target (the station rex) at a small offset.
	follow_target = target
	mode = MODE_FOLLOW


func set_settle_anchor(anchor: Vector3) -> void:
	## Settle around an anchor spot (the assigned nest spot).
	settle_anchor = anchor
	mode = MODE_SETTLE


func set_highlighted(highlighted: bool) -> void:
	## Steady walk-up highlight: the ground ring shows at a constant
	## state while selected and hides otherwise, never pulsing.
	_highlighted = highlighted
	if _highlight_ring != null:
		_highlight_ring.visible = highlighted


func is_highlighted() -> bool:
	return _highlighted


func hop() -> void:
	## Start (or restart) the short walk-up hop/wiggle. Harmless when
	## repeated mid-hop: the remaining time resets to full.
	_hop_remaining = HOP_DURATION
	_update_visual_offset()


func is_hopping() -> bool:
	return _hop_remaining > 0.0


func hop_remaining_time() -> float:
	return _hop_remaining


func step_behavior(delta: float) -> void:
	## Advance follow/settle motion and the hop by one step. Owners
	## call this with their frame or physics delta (station run
	## steps, hub interaction steps), so behaviour is deterministic
	## under test deltas with no rendering or physics body needed.
	if delta <= 0.0:
		return
	_elapsed += delta
	match mode:
		MODE_FOLLOW:
			_step_follow(delta)
		_:
			_step_settle(delta)
	if _hop_remaining > 0.0:
		_hop_remaining = maxf(0.0, _hop_remaining - delta)
	if not uses_clips():
		_bob_phase += delta * (10.0 if _moving else 2.0)
	_update_visual_offset()


func distance_to_follow_target() -> float:
	## XZ distance to the follow target, or -1 when there is none.
	if follow_target == null:
		return -1.0
	var offset := _world_position_of(follow_target) - _self_world_position()
	offset.y = 0.0
	return offset.length()


func distance_to_settle_anchor() -> float:
	## XZ distance from the settle anchor spot (its own spot is 0).
	var offset := settle_anchor - _self_world_position()
	offset.y = 0.0
	return offset.length()


static func hatch_following(station: ProgramStation) -> BabyDino:
	## Record the station's active-lesson baby in its saved profile
	## and hatch it beside the egg nest following the rex (FR-2).
	## A full nest records nothing and spawns nothing: the caller
	## celebration simply plays out with no baby and no error
	## shown to the player (FR-5). Returns the baby, or null.
	var service := station.cards_state.save_service
	if service == null:
		return null
	if not service.add_baby_for_lesson(station.active_lesson_number()):
		return null
	var holder := station.get_node_or_null("Babies") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Babies"
		station.add_child(holder)
	var species := service.species_for_lesson(station.active_lesson_number())
	var baby := BabyDino.new(species)
	holder.add_child(baby)
	if station._egg_prop != null:
		baby.position = station._egg_prop.position + Vector3(1.2, 0.0, 0.0)
	else:
		baby.position = Vector3(1.2, 0.0, 0.0)
	baby.set_follow_target(station._rex_holder)
	baby.hop()
	return baby


static func step_station_babies(station: ProgramStation, delta: float) -> void:
	## Step every hatched station baby once (their "Babies" holder).
	var holder := station.get_node_or_null("Babies") as Node3D
	if holder == null:
		return
	for child in holder.get_children():
		var baby := child as BabyDino
		if baby != null:
			baby.step_behavior(delta)


static func station_baby_count(station: ProgramStation) -> int:
	## How many babies this station has hatched so far.
	var holder := station.get_node_or_null("Babies") as Node3D
	return 0 if holder == null else holder.get_child_count()


func _step_follow(delta: float) -> void:
	if follow_target == null:
		_set_moving(false)
		return
	var offset := _world_position_of(follow_target) - _self_world_position()
	offset.y = 0.0
	var distance := offset.length()
	if distance <= 0.001:
		_set_moving(false)
		return
	var direction := offset / distance
	_face_direction(direction, delta)
	if distance <= follow_stop_distance + FOLLOW_ARRIVE_EPSILON:
		# Arrival band: sub-epsilon remainders cannot advance the
		# float32 position any closer, so treat them as arrived.
		_set_moving(false)
		return
	var advance := minf(follow_speed * delta, distance - follow_stop_distance)
	_set_world_position(_self_world_position() + direction * advance)
	_set_moving(true)


func _step_settle(delta: float) -> void:
	var phase := float(maxi(nest_spot, 0)) * 1.37 + float(species_id.length()) * 0.61
	var wander_target := (
		settle_anchor
		+ (
			Vector3(sin(_elapsed * 0.9 + phase), 0.0, cos(_elapsed * 0.7 + phase * 1.7))
			* settle_radius
			* 0.75
		)
	)
	var offset := wander_target - _self_world_position()
	offset.y = 0.0
	var distance := offset.length()
	if distance <= 0.08:
		_set_moving(false)
		return
	var direction := offset / distance
	_face_direction(direction, delta)
	var advance := minf(SETTLE_SPEED * delta, distance)
	_set_world_position(_self_world_position() + direction * advance)
	_set_moving(true)


func _face_direction(direction: Vector3, delta: float) -> void:
	## Turn toward a horizontal heading at a bounded rate; the model
	## faces +Z locally, so the target yaw is atan2(x, z).
	if direction.length_squared() <= 0.000001:
		return
	var target_yaw := atan2(direction.x, direction.z)
	rotation.y = HubTrex.turn_toward_yaw(rotation.y, target_yaw, TURN_SPEED * delta)


func _set_moving(moving: bool) -> void:
	_moving = moving
	if _anim_player == null:
		return
	var clip := _walk_clip if moving and _walk_clip != "" else _idle_clip
	if clip == "":
		return
	if _anim_player.current_animation == clip and _anim_player.is_playing():
		return
	_anim_player.play(clip)


func _update_visual_offset() -> void:
	## Place the visual holder for the current hop and fallback bob.
	## Clip-driven babies idle at rest height; the hop arc rides on
	## top either way, and clip-less babies bob while moving.
	if _visual == null:
		return
	var y := hop_height_for_remaining(_hop_remaining)
	if not uses_clips():
		y += absf(sin(_bob_phase)) * BOB_HEIGHT if _moving else sin(_elapsed * 2.0) * 0.02
	_visual.position = Vector3(0.0, y, 0.0)
	_visual.rotation = Vector3(0.0, 0.0, hop_wiggle_angle_for_remaining(_hop_remaining))


func _self_world_position() -> Vector3:
	if is_inside_tree():
		return global_position
	return position


func _world_position_of(node: Node3D) -> Vector3:
	if node == null:
		return Vector3.ZERO
	if node.is_inside_tree():
		return node.global_position
	return node.position


func _set_world_position(world_position: Vector3) -> void:
	if is_inside_tree():
		global_position = world_position
	else:
		position = world_position


func _build_placeholder_body() -> Node3D:
	## Fallback body when no GLB is available: a rounded body and a
	## head sphere so the baby still reads as a creature and moves
	## with the procedural bob.
	var holder := Node3D.new()
	holder.name = "Placeholder"
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.45, 0.65, 0.35)
	material.roughness = 0.9
	var body := MeshInstance3D.new()
	body.name = "Body"
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.35
	body_mesh.height = 0.7
	body_mesh.material = material
	body.mesh = body_mesh
	body.position = Vector3(0.0, 0.35, 0.0)
	holder.add_child(body)
	var head := MeshInstance3D.new()
	head.name = "Head"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head_mesh.material = material
	head.mesh = head_mesh
	head.position = Vector3(0.0, 0.62, 0.42)
	holder.add_child(head)
	return holder


func _build_highlight_ring() -> void:
	## The steady walk-up ground ring, hidden until highlighted. It
	## sits outside the visual holder so a hop never lifts it.
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = HIGHLIGHT_RING_INNER_RADIUS
	ring_mesh.outer_radius = HIGHLIGHT_RING_OUTER_RADIUS
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 8
	var material := StandardMaterial3D.new()
	material.albedo_color = HIGHLIGHT_COLOR
	material.emission_enabled = true
	material.emission = HIGHLIGHT_COLOR
	material.emission_energy_multiplier = 0.65
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mesh.material = material
	_highlight_ring = MeshInstance3D.new()
	_highlight_ring.name = "HighlightRing"
	_highlight_ring.mesh = ring_mesh
	_highlight_ring.position = Vector3(0.0, 0.04, 0.0)
	_highlight_ring.visible = false
	add_child(_highlight_ring)


func _setup_animation() -> void:
	_anim_player = null
	_idle_clip = ""
	_walk_clip = ""
	if _model == null:
		return
	for node in _model.find_children("*", "AnimationPlayer", true, false):
		_anim_player = node as AnimationPlayer
		break
	if _anim_player == null:
		return
	_idle_clip = _find_clip("idle")
	_walk_clip = _find_clip("walk")
	if _idle_clip != "":
		_enable_clip_looping(_idle_clip)
	if _walk_clip != "":
		_enable_clip_looping(_walk_clip)


func _find_clip(wanted_lower: String) -> String:
	## Exact animation name matching a clip word case-insensitively,
	## or "" when the player carries no such clip.
	if _anim_player == null:
		return ""
	for library_name in _anim_player.get_animation_library_list():
		var library := _anim_player.get_animation_library(library_name)
		if library == null:
			continue
		for anim_name in library.get_animation_list():
			if anim_name.to_lower() == wanted_lower:
				return anim_name
	return ""


func _enable_clip_looping(clip: String) -> void:
	# Mirror the rex path: the imported animation is shared across
	# instances, so swap in a looping copy on this player only.
	if _anim_player == null:
		return
	for library_name in _anim_player.get_animation_library_list():
		var library := _anim_player.get_animation_library(library_name)
		if library == null or not library.has_animation(clip):
			continue
		var sample := library.get_animation(clip).duplicate() as Animation
		if sample == null:
			continue
		sample.loop_mode = Animation.LOOP_LINEAR
		var replacements := AnimationLibrary.new()
		for existing in library.get_animation_list():
			if existing == clip:
				replacements.add_animation(existing, sample)
			else:
				replacements.add_animation(existing, library.get_animation(existing))
		_anim_player.remove_animation_library(library_name)
		_anim_player.add_animation_library(library_name, replacements)
		return


func _accumulate_aabb(node: Node, parent_xform: Transform3D) -> void:
	var xform := parent_xform
	var node3d := node as Node3D
	if node3d != null:
		xform = parent_xform * node3d.transform
	var mesh_instance := node as MeshInstance3D
	if mesh_instance != null and mesh_instance.mesh != null:
		var local := xform * mesh_instance.mesh.get_aabb()
		if _aabb_found:
			_aabb_result = _aabb_result.merge(local)
		else:
			_aabb_result = local
			_aabb_found = true
	for child in node.get_children():
		_accumulate_aabb(child, xform)
