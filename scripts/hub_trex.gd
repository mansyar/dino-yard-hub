class_name HubTrex
extends Node3D

## Player controller for the hub T. rex: camera-relative movement from the
## move actions, smooth turning toward the heading, a constant comfortable
## speed, and a hard clamp inside the fenced yard every step. Walk plays
## while moving and Idle while stopped; a missing clip (or a missing
## AnimationPlayer) is a no-op, following the ProofYard precedent.
##
## The movement rules are pure static helpers so they can be tested
## headlessly without a running tree: heading mapping, yaw, turn
## convergence, the yard clamp, and animation-state selection.

const ACTION_LEFT := "move_left"
const ACTION_RIGHT := "move_right"
const ACTION_UP := "move_up"
const ACTION_DOWN := "move_down"
const DEADZONE := 0.2
const WALK_SPEED := 3.0
const TURN_SPEED := 3.5
const YARD_HALF_EXTENTS := Vector2(10.0, 6.0)
const WALK_CLIP := "Walk"
const IDLE_CLIP := "Idle"

var animation_player: AnimationPlayer
var _moving := false


func _ready() -> void:
	setup_runtime()


func _physics_process(delta: float) -> void:
	var input := input_vector_from_strengths(
		Input.get_action_strength(ACTION_LEFT),
		Input.get_action_strength(ACTION_RIGHT),
		Input.get_action_strength(ACTION_UP),
		Input.get_action_strength(ACTION_DOWN)
	)
	move_with_input(input, delta)


func setup_runtime() -> void:
	## Find the T. rex AnimationPlayer under this holder, give the Walk and
	## Idle clips looping playback, and start in the Idle state. Safe to call
	## when no player exists yet (the state selection stays a no-op).
	var players := find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	animation_player = players[0] as AnimationPlayer
	_enable_clip_looping(WALK_CLIP)
	_enable_clip_looping(IDLE_CLIP)
	apply_animation_state(false)


func move_with_input(input: Vector2, delta: float) -> void:
	## Advance one movement step from a camera-relative input vector:
	## turn toward the heading at TURN_SPEED, move at WALK_SPEED scaled by
	## stick magnitude, and clamp the result inside the yard. A vector under
	## the deadzone stops the T. rex (Idle).
	var heading := heading_for_input(input)
	var moving := heading != Vector3.ZERO
	if moving:
		var target_yaw := yaw_for_heading(heading)
		rotation.y = turn_toward_yaw(rotation.y, target_yaw, TURN_SPEED * delta)
		var magnitude := clampf(input.length(), 0.0, 1.0)
		position = clamp_to_yard(position + heading * magnitude * WALK_SPEED * delta)
	apply_animation_state(moving)


func apply_animation_state(moving: bool) -> void:
	## Play Walk while moving and Idle while stopped. No-op safe when the
	## player or the clip is missing.
	_moving = moving
	if animation_player == null:
		return
	var clip := animation_for_moving(moving)
	if not animation_player.has_animation(clip):
		return
	if animation_player.current_animation != clip:
		animation_player.play(clip)


func is_moving() -> bool:
	return _moving


static func input_vector_from_strengths(
	left: float, right: float, up: float, down: float
) -> Vector2:
	## Combine per-action strengths into one input vector: x grows rightward,
	## y grows downward (screen "down"), matching Input.get_vector.
	return Vector2(right - left, down - up)


static func heading_for_input(input: Vector2) -> Vector3:
	## Map a camera-relative input vector onto a world heading: stick up
	## (negative y) walks away from the fixed camera toward -Z, stick right
	## walks toward +X. Vectors shorter than the deadzone stop the T. rex.
	if input.length() < DEADZONE:
		return Vector3.ZERO
	return Vector3(input.x, 0.0, input.y).normalized()


static func yaw_for_heading(heading: Vector3) -> float:
	## Yaw that faces the model along heading. The T. rex model faces +Z in
	## its local space (Head bone at global rest z +2.50, TailTip at -2.63),
	## so the yaw is atan2 of the heading components.
	return atan2(heading.x, heading.z)


static func turn_toward_yaw(current_yaw: float, target_yaw: float, max_step: float) -> float:
	## Turn current_yaw toward target_yaw along the shortest arc, moving at
	## most max_step radians. Never overshoots the target.
	var difference := wrapf(target_yaw - current_yaw, -PI, PI)
	return current_yaw + clampf(difference, -max_step, max_step)


static func clamp_to_yard(position: Vector3, half_extents: Vector2 = YARD_HALF_EXTENTS) -> Vector3:
	## Clamp a position inside the playable yard rectangle on all sides;
	## the y coordinate passes through unchanged.
	return Vector3(
		clampf(position.x, -half_extents.x, half_extents.x),
		position.y,
		clampf(position.z, -half_extents.y, half_extents.y)
	)


static func animation_for_moving(moving: bool) -> String:
	## Animation state selection: Walk while moving, Idle while stopped.
	return WALK_CLIP if moving else IDLE_CLIP


func _enable_clip_looping(clip: String) -> void:
	# The imported Animation and AnimationLibrary resources are shared with
	# every instance of the GLB scene, so neither is mutated in place: the
	# library holding the clip is duplicated with a LOOP_LINEAR copy of that
	# clip (other clips carried over by reference) and the copy is swapped
	# in on this player only. Mirrors the ProofYard precedent.
	for library_name in animation_player.get_animation_library_list():
		var library := animation_player.get_animation_library(library_name)
		if not library.has_animation(clip):
			continue
		var looping_library := AnimationLibrary.new()
		for anim_name in library.get_animation_list():
			var animation := library.get_animation(anim_name)
			if anim_name == clip:
				var looping := animation.duplicate() as Animation
				looping.loop_mode = Animation.LOOP_LINEAR
				looping_library.add_animation(anim_name, looping)
			else:
				looping_library.add_animation(anim_name, animation)
		animation_player.remove_animation_library(library_name)
		animation_player.add_animation_library(library_name, looping_library)
		return
