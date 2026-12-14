class_name BabyDino
extends Node3D

## One hatched baby dino: a manifested baby-species GLB (or a simple
## placeholder body when the GLB cannot be loaded) scaled to about
## 1.35 m largest dimension, following a target, settling around an
## anchor spot, and hopping when greeted. Motion is code-driven and
## stepped explicitly through step_behavior(delta), mirroring how Hub
## steps its doors, so tests can drive follow/settle/hop headlessly
## with injected deltas.
## Rigged species play their Idle/Walk clips (found case-insensitively
## and looped like the rex path), with the Walk clip's playback speed
## calibrated to the baby's actual ground speed (see
## calibrated_walk_speed_scale). The stride is two body lengths (see
## STRIDE_FRACTION_OF_BODY_LENGTH) and the FOLLOW ground speed is a
## toddler-like 1.5 m/s (R4), so at full chase the cycle rate is a
## calm ~0.56/s, the overlay bob peaks ~1.1/s, and the baby covers
## ~1.1 body lengths/s instead of sprinting at ~2.2. On top of the clips, a gait overlay
## (bob/pitch/roll on the visual holder) advances by distance actually
## travelled divided by stride length -- never by raw time -- so the
## stepping cadence cannot drift from the translation at any speed,
## and clip-less species step with the same overlay alone. Missing
## clips never error (FR-7).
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
## about 1.35 m (manifest measured sizes: triceratops 6.26 m -> 0.216,
## compsognathus 0.998 m -> 1.35, stegosaurus 6.491 m -> 0.208). The
## manifested GLB sizes/credits are untouched; only this runtime scale
## changed (R1: "a bit larger" so babies read at camera distance).
const SPECIES_SCALES: Dictionary = {
	"triceratops-base": 0.216,
	"compsognathus-base": 1.35,
	"stegosaurus-base": 0.208,
}
const DEFAULT_SCALE := 1.0
const TARGET_MAX_DIMENSION_M := 1.35

## Manifested (adult GLB) largest dimension per species, from the
## baby-dinosaurs manifest. Stride length is derived from these at
## baby scale: one full Walk cycle advances the baby by about two
## body lengths (STRIDE_FRACTION_OF_BODY_LENGTH = 2.0), i.e. ~2.7 m
## for every species at the target scale. The doubled stride (R3,
## dad session 3) calmed the FOLLOW cadence to ~1.11 cycles/s at the
## then 3.0 m/s chase speed, trading some foot-slip for a readable
## step; this one constant drives both the clip calibration and the
## gait overlay phase, so they slow together. R4 halved the ground
## speed instead (see FOLLOW_SPEED), which recalibrates both through
## the same formula; the stride/slip trade is unchanged.
const MANIFESTED_MAX_DIMENSIONS_M: Dictionary = {
	"triceratops-base": 6.26,
	"compsognathus-base": 0.998,
	"stegosaurus-base": 6.491,
}
const STRIDE_FRACTION_OF_BODY_LENGTH := 2.0
const MIN_WALK_SPEED_SCALE := 0.05
const MAX_WALK_SPEED_SCALE := 8.0

const FOLLOW_STOP_DISTANCE := 1.4
const FOLLOW_ARRIVE_EPSILON := 0.02
## R5 measured arrival-band strobe (station lesson 2, final step:
## four Walk/Idle flips in five frames while the rex-baby distance
## hovered at 1.402-1.418 m). Hysteresis: a walking baby stops at
## stop+epsilon (1.42 m); a settled baby only (re)starts beyond this.
const FOLLOW_RESTART_DISTANCE := 1.55
## Baby-specific chase speed (m/s). R4 (dad session 4): at the old
## 3.0 m/s a ~1.35 m baby covered ~2.2 body lengths/s and still read
## "really fast" after R3 halved the leg cadence, because translation
## was the one quantity R3 never changed. 1.5 m/s (~1.1 body
## lengths/s) recalibrates the distance-locked clip/overlay cadences
## down with it (FOLLOW ~0.56 cycles/s). The rex bursts at 3.33 m/s
## (3.0 m tile / 0.9 s step), so babies trail it during runs and close
## the gap while planning; targeting/stop distance are unchanged.
const FOLLOW_SPEED := 1.5
const TURN_SPEED := 4.0
const SETTLE_RADIUS := 0.7
const SETTLE_SPEED := 0.8
## R6 piecewise settle (hub-only jitter, dad session 6): the old
## settle chased a perpetually moving ellipse target against a hard
## 0.08 m arrival test, so a caught-up baby limit-cycled Walk/Idle
## every frame (measured 37.9-42.8 transitions/s, median dwell 1
## frame). Now one fixed waypoint on the same ellipse is held until
## arrival, the baby then idles for SETTLE_MIN_IDLE_S, and the next
## waypoint is picked SETTLE_WAYPOINT_STEP_S further along the ellipse
## (at least SETTLE_RESTART_DISTANCE away). Wander stays alive;
## follow/station motion is unchanged.
const SETTLE_ARRIVE_DISTANCE := 0.08
const SETTLE_RESTART_DISTANCE := 0.35
const SETTLE_MIN_IDLE_S := 1.2
const SETTLE_WAYPOINT_STEP_S := 1.9
const HOP_DURATION := 0.5
const HOP_HEIGHT := 0.35
const HOP_WIGGLE_AMPLITUDE := 0.18
const BOB_HEIGHT := 0.05
const GAIT_PITCH_AMPLITUDE := 0.06
const GAIT_ROLL_AMPLITUDE := 0.05
## Highlight ring radii scaled prop. with the 1.35x larger baby
## (0.62/0.78 at the old ~1 m size -> 0.84/1.05 now) so the ring
## still frames the body.
const HIGHLIGHT_RING_INNER_RADIUS := 0.84
const HIGHLIGHT_RING_OUTER_RADIUS := 1.05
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
var _settle_waypoint := Vector3.ZERO
var _settle_waypoint_elapsed := 0.0
var _settle_has_waypoint := false
var _settle_idle_remaining := 0.0
var _hop_remaining := 0.0
var _gait_distance_m := 0.0
var _walk_clip_length_s := 0.0
var _walk_speed_scale := 1.0
var _ground_speed_m_s := 0.0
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
	## Uniform baby scale for a species (~1.35 m largest dimension).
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


static func stride_length_for_species(species: String) -> float:
	## Ground distance (m) one full Walk cycle should advance the
	## baby: STRIDE_FRACTION_OF_BODY_LENGTH x its manifested largest
	## dimension at runtime baby scale (~2.7 m for every species at
	## the target scale). Unknown species fall back to the target
	## dimension times the same fraction.
	var manifested := float(MANIFESTED_MAX_DIMENSIONS_M.get(species, 0.0))
	if manifested <= 0.0:
		return TARGET_MAX_DIMENSION_M * STRIDE_FRACTION_OF_BODY_LENGTH
	return manifested * scale_for_species(species) * STRIDE_FRACTION_OF_BODY_LENGTH


static func calibrated_walk_speed_scale(
	clip_length_s: float, ground_speed_m_s: float, stride_length_m: float
) -> float:
	## AnimationPlayer speed_scale that makes one Walk cycle cover
	## exactly stride_length_m at ground_speed_m_s: the clip must
	## play clip_length_s of animation per (stride / ground_speed) s
	## of real time, so speed_scale = clip_length_s * ground_speed /
	## stride_length. Clamped to a sane band; 1.0 when any input is
	## unusable (speed_scale 1.0 = the clip's authored cadence).
	if clip_length_s <= 0.0 or ground_speed_m_s <= 0.0 or stride_length_m <= 0.0:
		return 1.0
	var raw := clip_length_s * ground_speed_m_s / stride_length_m
	return clampf(raw, MIN_WALK_SPEED_SCALE, MAX_WALK_SPEED_SCALE)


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
	_gait_distance_m = 0.0
	_walk_clip_length_s = 0.0
	_walk_speed_scale = 1.0
	_ground_speed_m_s = 0.0
	_moving = false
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


func gait_snapshot() -> Dictionary:
	## Gait state for tests/diagnostics, in one snapshot (the class
	## public-method budget is tight): stride_length_m is the ground
	## distance one full Walk cycle advances this baby (~2 body
	## lengths at baby scale);
	## gait_distance_m is the total ground distance actually
	## travelled since setup (the overlay phase derives from it,
	## never from raw time); gait_phase is TAU per stride of travel;
	## walk_clip_length_s is the Walk clip duration at speed_scale
	## 1.0 (0 when clip-less); walk_speed_scale is the speed_scale
	## last applied to the Walk clip (1.0 at rest); ground_speed_m_s
	## is the last moving step's actual advance speed.
	var stride := stride_length_for_species(species_id)
	return {
		"stride_length_m": stride,
		"gait_distance_m": _gait_distance_m,
		"gait_phase": TAU * _gait_distance_m / stride if stride > 0.0 else 0.0,
		"walk_clip_length_s": _walk_clip_length_s,
		"walk_speed_scale": _walk_speed_scale,
		"ground_speed_m_s": _ground_speed_m_s,
	}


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
	_settle_has_waypoint = false
	_settle_idle_remaining = 0.0
	_settle_waypoint_elapsed = _elapsed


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
	## Gate only on the real blockers -- a mapped species and room in
	## the nest: a full nest (or unmapped lesson) records nothing and
	## spawns nothing, and the caller celebration simply plays out
	## with no baby and no error shown to the player (FR-5). The save
	## result of add_baby_for_lesson() is ignored: add_baby() already
	## recorded the baby in memory before saving, and SaveService logs
	## any write failure, so gating on it would hide a visibly hatched
	## baby this session while still counting it in the nest (F2).
	## Returns the baby, or null.
	var service := station.cards_state.save_service
	if service == null:
		return null
	var lesson_number := station.active_lesson_number()
	var species := service.species_for_lesson(lesson_number)
	if species.is_empty() or service.baby_count() >= SaveService.MAX_BABIES:
		return null
	service.add_baby_for_lesson(lesson_number)
	var holder := station.get_node_or_null("Babies") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Babies"
		station.add_child(holder)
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


static func stage_babies_for_run(
	station: ProgramStation, anchor: Vector3, heading: Vector3
) -> void:
	## R5 measured replay pass-through: start_run teleports the rex
	## to the start tile, but a hatched baby was left near the
	## previous run's end tile, so the rex burst straight through
	## it and the baby idled 48 of 161 move frames (distance minimum
	## 0.45 m). Place babies beside the rex start instead (about
	## 2.16 m away, outside the follow-restart band), so they trail
	## on foot from GO. Editing catch-up is untouched.
	var holder := station.get_node_or_null("Babies") as Node3D
	if holder == null:
		return
	var side := Vector3(-heading.z, 0.0, heading.x)
	var index := 0
	for child in holder.get_children():
		var baby := child as BabyDino
		if baby != null:
			var offset := -heading * (1.8 + float(index) * 0.4) + side * (1.2 + float(index) * 0.9)
			baby.position = anchor + offset
			index += 1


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
	if not _moving and distance <= FOLLOW_RESTART_DISTANCE:
		# Hysteresis dead-band: stay settled until the target pulls
		# clearly away instead of strobing at the stop edge (R5).
		_set_moving(false)
		return
	var advance := minf(follow_speed * delta, distance - follow_stop_distance)
	_set_world_position(_self_world_position() + direction * advance)
	_record_advance(advance, delta)
	_set_moving(true)


func _step_settle(delta: float) -> void:
	if _settle_idle_remaining > 0.0:
		_settle_idle_remaining = maxf(_settle_idle_remaining - delta, 0.0)
		_set_moving(false)
		if _settle_idle_remaining > 0.0:
			return
	if not _settle_has_waypoint:
		_pick_settle_waypoint()
	var offset := _settle_waypoint - _self_world_position()
	offset.y = 0.0
	var distance := offset.length()
	if distance <= SETTLE_ARRIVE_DISTANCE:
		_settle_has_waypoint = false
		_settle_waypoint_elapsed += SETTLE_WAYPOINT_STEP_S
		_settle_idle_remaining = SETTLE_MIN_IDLE_S
		_set_moving(false)
		return
	var direction := offset / distance
	_face_direction(direction, delta)
	var advance := minf(SETTLE_SPEED * delta, distance)
	_set_world_position(_self_world_position() + direction * advance)
	_record_advance(advance, delta)
	_set_moving(true)


func _settle_wander_target_at(elapsed: float) -> Vector3:
	var phase := float(maxi(nest_spot, 0)) * 1.37 + float(species_id.length()) * 0.61
	return (
		settle_anchor
		+ (
			Vector3(sin(elapsed * 0.9 + phase), 0.0, cos(elapsed * 0.7 + phase * 1.7))
			* settle_radius
			* 0.75
		)
	)


func _pick_settle_waypoint() -> void:
	## First point along the ellipse (stepping SETTLE_WAYPOINT_STEP_S
	## at a time from the last waypoint clock) at least
	## SETTLE_RESTART_DISTANCE from the baby; fall back to the farthest
	## candidate tried so a walk leg always makes progress.
	var base := _settle_waypoint_elapsed
	var best := _settle_wander_target_at(base)
	var best_elapsed := base
	var best_distance := -1.0
	for attempt in range(8):
		var candidate_elapsed := base + float(attempt) * SETTLE_WAYPOINT_STEP_S
		var candidate := _settle_wander_target_at(candidate_elapsed)
		var offset := candidate - _self_world_position()
		offset.y = 0.0
		var distance := offset.length()
		if distance > best_distance:
			best = candidate
			best_elapsed = candidate_elapsed
			best_distance = distance
		if distance >= SETTLE_RESTART_DISTANCE:
			break
	_settle_waypoint = best
	_settle_waypoint_elapsed = best_elapsed
	_settle_has_waypoint = true


func _face_direction(direction: Vector3, delta: float) -> void:
	## Turn toward a horizontal heading at a bounded rate; the model
	## faces +Z locally, so the target yaw is atan2(x, z).
	if direction.length_squared() <= 0.000001:
		return
	var target_yaw := atan2(direction.x, direction.z)
	rotation.y = HubTrex.turn_toward_yaw(rotation.y, target_yaw, TURN_SPEED * delta)


func _record_advance(advance_m: float, delta: float) -> void:
	## Accumulate actual ground travel for the distance-locked gait
	## phase, and remember the step's real ground speed so the Walk
	## clip cadence can be calibrated to it.
	_gait_distance_m += advance_m
	if delta > 0.0:
		_ground_speed_m_s = advance_m / delta


func _set_moving(moving: bool) -> void:
	_moving = moving
	if not moving:
		_ground_speed_m_s = 0.0
	if _anim_player == null:
		return
	# Calibrate cadence to the actual ground speed BEFORE the
	# already-playing early return, so a speed change mid-Walk (for
	# example FOLLOW handing over to a slower SETTLE) takes effect
	# on the very next step instead of keeping the old cadence.
	if moving and _walk_clip != "" and _walk_clip_length_s > 0.0:
		_walk_speed_scale = calibrated_walk_speed_scale(
			_walk_clip_length_s, _ground_speed_m_s, stride_length_for_species(species_id)
		)
		_anim_player.speed_scale = _walk_speed_scale
	elif not moving:
		_anim_player.speed_scale = 1.0
	var clip := _walk_clip if moving and _walk_clip != "" else _idle_clip
	if clip == "":
		return
	if _anim_player.current_animation == clip and _anim_player.is_playing():
		return
	_anim_player.play(clip)


func _update_visual_offset() -> void:
	## Place the visual holder for the current hop plus the gait
	## overlay. The overlay phase comes from distance actually
	## travelled, never from raw time, so it cannot
	## drift from the translation at any speed; it applies to
	## clip-driven and clip-less babies alike. At rest the overlay
	## only breathes gently (clip-less babies) or sits still
	## (clip-driven babies take their idle from the clip). The hop
	## arc and wiggle ride on top either way.
	if _visual == null:
		return
	var y := hop_height_for_remaining(_hop_remaining)
	var pitch := 0.0
	var roll := hop_wiggle_angle_for_remaining(_hop_remaining)
	if _moving:
		var stride := stride_length_for_species(species_id)
		var phase := TAU * _gait_distance_m / stride if stride > 0.0 else 0.0
		y += absf(sin(phase)) * BOB_HEIGHT
		pitch = sin(phase) * GAIT_PITCH_AMPLITUDE
		roll += sin(phase * 0.5) * GAIT_ROLL_AMPLITUDE
	elif not uses_clips():
		y += sin(_elapsed * 2.0) * 0.02
	_visual.position = Vector3(0.0, y, 0.0)
	_visual.rotation = Vector3(pitch, 0.0, roll)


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
	if _walk_clip != "":
		_walk_clip_length_s = _clip_length_seconds(_walk_clip)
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


func _clip_length_seconds(clip: String) -> float:
	## Duration (s) of a clip on the current player, or 0 when the
	## clip cannot be found.
	if _anim_player == null:
		return 0.0
	for library_name in _anim_player.get_animation_library_list():
		var library := _anim_player.get_animation_library(library_name)
		if library == null or not library.has_animation(clip):
			continue
		var anim := library.get_animation(clip)
		return anim.length if anim != null else 0.0
	return 0.0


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
