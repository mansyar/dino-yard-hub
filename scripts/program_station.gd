class_name ProgramStation
extends Node3D

## Program-a-Dino station: rex on chunky tiles; child builds a route, presses GO, and
## watches it act out tile by tile. Executor owns headings/outcomes; this script owns
## dressing, boards, focus, playback, camera. Runs ignore input; bonk edits; nest unlocks next.

const TILE_SIZE_M := 3.0
const HUB_SCENE_PATH := "res://scenes/hub.tscn"
const PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/program-placements.json"
const REX_GLB_PATH := "res://assets/polyfork/tyrannosaurus-rex/tyrannosaurus-rex.glb"
const EGG_ASSET_ID := "dinosaur-nest-2be2b8"
const EGG_GLB_PATH := "res://assets/polyfork/prehistoric-valley/dinosaur-nest-2be2b8.glb"
const LOG_ASSET_ID := "hollow-log-329fd7"
const LOG_GLB_PATH := "res://assets/polyfork/prehistoric-valley/hollow-log-329fd7.glb"
const EGG_NEST_OFFSET := Vector3(0.9, 0.0, 0.9)
const FONT_PATH := "res://assets/fonts/Fredoka-Bold.ttf"
const ACTION_LEFT := "move_left"
const ACTION_RIGHT := "move_right"
const ACTION_UP := "move_up"
const ACTION_DOWN := "move_down"
const ACTION_INTERACT := "interact"
const STATE_EDITING := "editing"
const STATE_RUNNING := "running"
const STATE_CELEBRATE := "celebrate"
const STEP_DURATION := 0.9
const CELEBRATE_DURATION := 1.4
const JUMP_HEIGHT := 1.7
const FOCUS_ENERGY := 0.65
const GLOW_ENERGY := 1.5
const LABEL_FONT_SIZE := 128
const CARD_ROW_CENTER_X := 1.5
const CARD_SPACING := 2.6
const CARD_ROW_Z := 7.5
const LESSON_SIGN_FIRST_X := -4.8
const LESSON_SIGN_SPACING := 2.2
const LESSON_SIGNS_Z := 4.2
const RETURN_SIGN_X := 2.2
const PLANNING_CAMERA_POSITION := Vector3(2.0, 16.0, 22.0)
const PLANNING_LOOK_TARGET := Vector3(2.0, 0.0, -2.5)
const FOLLOW_OFFSET := Vector3(0.0, 15.5, 19.0)
const FOLLOW_MIN_Z := 18.0
const FOLLOW_LOOK_BLEND := 0.35  ## aim blend from rex chest toward the card-row anchor
const TILE_COLOR_PATH := Color(0.93, 0.80, 0.52)
const TILE_COLOR_START := Color(0.35, 0.72, 0.38)
const TILE_COLOR_EGG := Color(0.98, 0.72, 0.30)
const TILE_COLOR_LOG := Color(0.62, 0.42, 0.28)
const HIGHLIGHT_COLOR := Color(1.0, 0.85, 0.35)
const GO_COLOR := Color(0.16, 0.62, 0.26)
const RETURN_COLOR := Color(0.22, 0.42, 0.72)
const SIGN_LOCKED_COLOR := Color(0.42, 0.40, 0.37)
const SIGN_CURRENT_COLOR := Color(0.95, 0.68, 0.22)
const SIGN_UNLOCKED_COLOR := Color(0.30, 0.58, 0.32)

var placements_path := PLACEMENTS_PATH
var save_profile_path := SaveService.DEFAULT_PROFILE_PATH
var exit_requested := false
var cards_state := ProgramCards.new()

var _built := false
var _lesson: Dictionary = {}
var _state := STATE_EDITING
var _camera_mode := "planning"
var _scenery_count := 0

var _camera: Camera3D
var _rex_holder: Node3D
var _anim_player: AnimationPlayer
var _scenery_node: Node3D
var _tiles_node: Node3D
var _cards_node: Node3D
var _signs_node: Node3D
var _props_node: Node3D
var _egg_prop: Node3D
var _log_prop: Node3D

var _card_holders: Array[Node3D] = []
var _card_materials: Array[StandardMaterial3D] = []
var _card_labels: Array[Label3D] = []
var _card_motifs: Array[Node3D] = []
var _go_material: StandardMaterial3D
var _lesson_sign_holders: Array[Node3D] = []
var _lesson_sign_materials: Array[StandardMaterial3D] = []
var _return_material: StandardMaterial3D

var _rex_tile := Vector2i.ZERO
var _rex_heading := ProgramExecutor.Heading.NORTH
var _run_steps: Array = []
var _step_index := 0
var _step_elapsed := 0.0
var _current_step: Dictionary = {}
var _from_pos := Vector3.ZERO
var _to_pos := Vector3.ZERO
var _from_yaw := 0.0
var _to_yaw := 0.0
var _active_card_index := -1
var _celebrate_remaining := 0.0
var _sign_wiggle_remaining := 0.0
var _wiggle_lesson_number := 0
var _held_actions: Dictionary = {}


static func tile_world_position(tile: Vector2i) -> Vector3:
	## The one grid mapping: tile (x, y) to world (x * TILE, 0, y * TILE),
	## so north lessons run toward -Z, away from the planning camera.
	return Vector3(float(tile.x) * TILE_SIZE_M, 0.0, float(tile.y) * TILE_SIZE_M)


static func heading_world_vector(heading: int) -> Vector3:
	var step := ProgramExecutor.heading_step(heading)
	return Vector3(float(step.x), 0.0, float(step.y))


static func yaw_for_program_heading(heading: int) -> float:
	## The rex model faces +Z locally, so its yaw for a heading comes from the shared HubTrex rule.
	return HubTrex.yaw_for_heading(heading_world_vector(heading))


static func card_slot_position(index: int, slot_count: int) -> Vector3:
	var first_x := CARD_ROW_CENTER_X - float(slot_count - 1) * CARD_SPACING * 0.5
	return Vector3(first_x + float(index) * CARD_SPACING, 0.0, CARD_ROW_Z)


static func go_board_position(slot_count: int) -> Vector3:
	return card_slot_position(slot_count - 1, slot_count) + Vector3(CARD_SPACING, 0.0, 0.0)


static func lesson_sign_position(number: int) -> Vector3:
	var offset := float(number - 1) * LESSON_SIGN_SPACING
	return Vector3(LESSON_SIGN_FIRST_X + offset, 0.0, LESSON_SIGNS_Z)


static func return_sign_position() -> Vector3:
	return Vector3(RETURN_SIGN_X, 0.0, LESSON_SIGNS_Z)


static func follow_camera_position(rex_position: Vector3) -> Vector3:
	## Follow cam pulled back, clamped south of the card row, x blended toward planning.
	var x := lerpf(PLANNING_CAMERA_POSITION.x, rex_position.x, 0.5)
	var z := maxf(rex_position.z + FOLLOW_OFFSET.z, FOLLOW_MIN_Z)
	return Vector3(x, rex_position.y + FOLLOW_OFFSET.y, z)


static func follow_look_target(rex_position: Vector3) -> Vector3:
	var chest := rex_position + Vector3(0.0, 1.0, 0.0)
	var anchor := Vector3(CARD_ROW_CENTER_X, 1.0, CARD_ROW_Z)
	return chest.lerp(anchor, FOLLOW_LOOK_BLEND)


static func card_color(card: int) -> Color:
	match card:
		ProgramExecutor.Card.TURN_LEFT:
			return Color(0.20, 0.45, 0.85)
		ProgramExecutor.Card.TURN_RIGHT:
			return Color(0.55, 0.35, 0.85)
		ProgramExecutor.Card.JUMP:
			return Color(0.95, 0.55, 0.15)
		_:
			return Color(0.20, 0.68, 0.30)


static func card_display_text(card: int) -> String:
	## Two short lines for the turn words so every card word stays big.
	return ProgramExecutor.card_name(card).replace(" ", "\n")


static func label_pixel_size(text: String, max_width: float) -> float:
	var widest := 1
	for line in text.split("\n"):
		widest = maxi(widest, line.length())
	return clampf(max_width / (float(widest) * 0.62 * float(LABEL_FONT_SIZE)), 0.002, 0.012)


static func egg_wiggle_angle(remaining: float, duration: float) -> float:
	## A soft decaying rock for the nest while the egg is celebrated.
	if remaining <= 0.0 or remaining > duration or duration <= 0.0:
		return 0.0
	var elapsed := duration - remaining
	var envelope := sin(PI * clampf(elapsed / duration, 0.0, 1.0))
	return 0.18 * envelope * sin(elapsed * 16.0)


func _ready() -> void:
	build_station()


func _process(delta: float) -> void:
	if not _built:
		return
	var edges := _consume_input_edges()
	if not is_editing():
		advance_run(delta)
		return
	step_sign_wiggle(delta)
	BabyDino.step_station_babies(self, delta)
	if bool(edges["back"]):
		move_focus(-1)
	if bool(edges["forward"]):
		move_focus(1)
	if bool(edges["interact"]):
		activate_focused()


func _consume_input_edges() -> Dictionary:
	## Poll every action once (rising edges only); run-time edges are consumed, never acted on.
	var left_edge := _poll_edge(ACTION_LEFT)
	var up_edge := _poll_edge(ACTION_UP)
	var right_edge := _poll_edge(ACTION_RIGHT)
	var down_edge := _poll_edge(ACTION_DOWN)
	var interact_edge := _poll_edge(ACTION_INTERACT)
	return {
		"back": left_edge or up_edge,
		"forward": right_edge or down_edge,
		"interact": interact_edge,
	}


func _poll_edge(action: String) -> bool:
	var held_now := Input.is_action_pressed(action)
	var held_before := bool(_held_actions.get(action, false))
	_held_actions[action] = held_now
	return held_now and not held_before


func build_station() -> int:
	## Build once from placements; dressing failures degrade, never abort.
	if _built:
		return _scenery_count
	_ensure_nodes()
	_ensure_camera()
	_ensure_rex()
	_setup_rex_animation()
	if _rex_holder != null:
		PlacementsLoader.apply_vertex_color_materials(_rex_holder)
	cards_state.attach_save_service(SaveService.new(save_profile_path))
	_lesson = ProgramLessons.get_lesson(1)
	cards_state.setup_lesson(1, _lesson)
	var scenery_loader := PlacementsLoader.new()
	scenery_loader.name = "ProgramPlacements"
	_scenery_node.add_child(scenery_loader)
	_scenery_count = maxi(scenery_loader.load_placements(placements_path), 0)
	var props_loader := PlacementsLoader.new()
	props_loader.name = "PropLoader"
	_props_node.add_child(props_loader)
	var egg_tile: Vector2i = _lesson["egg_tile"]
	_egg_prop = props_loader.spawn_entry(
		_prop_entry(
			EGG_ASSET_ID, EGG_GLB_PATH, tile_world_position(egg_tile) + EGG_NEST_OFFSET, 0.0
		)
	)
	_log_prop = props_loader.spawn_entry(
		_prop_entry(LOG_ASSET_ID, LOG_GLB_PATH, Vector3(0.0, -5.0, 0.0), 90.0)
	)
	_build_foreground()
	_build_tiles()
	_apply_props_for_lesson()
	_reset_rex_to_start()
	_set_planning_camera()
	_built = true  # prime held input: a held door press must not edge
	for action in [ACTION_LEFT, ACTION_RIGHT, ACTION_UP, ACTION_DOWN, ACTION_INTERACT]:
		_held_actions[action] = Input.is_action_pressed(action)
	_refresh_highlights()
	AudioBuses.begin_scene_audio(self, AudioBuses.STATION_PAD, AudioBuses.PRESS_GO_VOICE)
	return _scenery_count


func is_editing() -> bool:
	return _state == STATE_EDITING


func is_running() -> bool:
	return _state == STATE_RUNNING or _state == STATE_CELEBRATE


func run_state() -> String:
	return _state


func camera_mode() -> String:
	return _camera_mode


func active_lesson_number() -> int:
	return cards_state.lesson_number


func active_card_index() -> int:
	return _active_card_index


func rex_tile() -> Vector2i:
	return _rex_tile


func rex_heading() -> int:
	return _rex_heading


func is_egg_wiggling() -> bool:
	return _state == STATE_CELEBRATE and _celebrate_remaining > 0.0


func is_sign_wiggling() -> bool:
	return _sign_wiggle_remaining > 0.0


func set_card(index: int, card: int) -> bool:
	var placed := cards_state.set_card(index, card)
	if placed:
		_refresh_card_visual(index)
	return placed


func select_lesson(number: int) -> bool:
	## Switch lessons mid-edit only (reset all, focus first slot); locked signs unselectable.
	if not _built or not is_editing():
		return false
	if not cards_state.is_unlocked(number):
		return false
	_lesson = ProgramLessons.get_lesson(number)
	cards_state.setup_lesson(number, _lesson)
	_run_steps = []
	_current_step = {}
	_active_card_index = -1
	_celebrate_remaining = 0.0
	_sign_wiggle_remaining = 0.0
	_wiggle_lesson_number = 0
	_build_foreground()
	_build_tiles()
	_apply_props_for_lesson()
	_reset_rex_to_start()
	_set_planning_camera()
	_refresh_highlights()
	return true


func move_focus(delta: int) -> bool:
	## Move the steady focus highlight; ignored outside editing.
	if not _built or not is_editing():
		return false
	cards_state.move_focus(delta)
	_refresh_highlights()
	return true


func activate_focused() -> Dictionary:
	## One-button press on the focused target: cycle a card, run GO,
	## switch lesson, wiggle a locked sign once, or exit to the hub. Ignored during runs.
	if not _built or not is_editing():
		return {"action": "none"}
	var result := cards_state.activate_focused()
	match str(result.get("action", "")):
		"cycle":
			_refresh_card_visual(int(result.get("index", -1)))
			AudioBuses.play_named(self, &"Sfx", AudioBuses.SFX_BUS, AudioBuses.TICK_SFX)
		"go":
			start_run()
		"lesson":
			select_lesson(int(result["number"]))
		"locked_lesson":
			_trigger_sign_wiggle(int(result["number"]))
		"return":
			request_hub_exit()
	_refresh_highlights()
	return result


func request_hub_exit() -> bool:
	## Leave for the hub scene; off-tree tests only record the exit, never crash.
	exit_requested = true
	if is_inside_tree():
		get_tree().change_scene_to_file(HUB_SCENE_PATH)
	return true


func start_run() -> bool:
	## Replay the placed cards through the executor, animating recorded steps; cards never change.
	if not _built or not is_editing():
		return false
	_reset_rex_to_start()
	var result := ProgramExecutor.run_route(_lesson, cards_state.cards)
	_run_steps = result["steps"]
	if _run_steps.is_empty():
		return false
	BabyDino.stage_babies_for_run(self, _rex_holder.position, heading_world_vector(_rex_heading))
	_state = STATE_RUNNING
	_camera_mode = "follow"
	_begin_step(0)
	AudioBuses.play_named(self, &"Sfx", AudioBuses.SFX_BUS, AudioBuses.CHIME_SFX)
	AudioBuses.play_named(self, &"Voice", AudioBuses.VOICE_BUS, AudioBuses.GO_VOICE)
	_refresh_highlights()
	return true


func advance_run(delta: float) -> void:
	## Advance run playback by delta (accumulated step time) so tests can freeze any moment.
	if delta <= 0.0 or _state == STATE_EDITING:
		return
	var remaining_delta := delta
	while remaining_delta > 0.0 and _state != STATE_EDITING:
		if _state == STATE_CELEBRATE:
			var consumed := minf(remaining_delta, _celebrate_remaining)
			_celebrate_remaining -= consumed
			remaining_delta -= consumed
			_apply_egg_wiggle()
			_update_follow_camera(minf(1.0, consumed * 3.0))
			if _celebrate_remaining <= 0.0:
				_end_run_to_editing(true)
			continue
		var step_remaining := STEP_DURATION - _step_elapsed
		if remaining_delta < step_remaining:
			_step_elapsed += remaining_delta
			remaining_delta = 0.0
			_apply_step_pose(_step_elapsed / STEP_DURATION, minf(1.0, delta * 3.0))
		else:
			remaining_delta -= step_remaining
			_step_elapsed = STEP_DURATION
			_apply_step_pose(1.0, 1.0)
			_complete_step()
	BabyDino.step_station_babies(self, delta)


func _trigger_sign_wiggle(number: int) -> void:
	_wiggle_lesson_number = number
	_sign_wiggle_remaining = HubDoor.WIGGLE_DURATION
	step_sign_wiggle(0.0)
	AudioBuses.play_named(self, &"Sfx", AudioBuses.SFX_BUS, AudioBuses.WIGGLE_SFX)


func step_sign_wiggle(delta: float) -> void:
	if _sign_wiggle_remaining <= 0.0:
		return
	_sign_wiggle_remaining = maxf(0.0, _sign_wiggle_remaining - delta)
	var holder := _lesson_sign_holder(_wiggle_lesson_number)
	if holder != null:
		holder.rotation.z = HubDoor.wiggle_angle_for_remaining(_sign_wiggle_remaining)
	if _sign_wiggle_remaining <= 0.0:
		_wiggle_lesson_number = 0


func snap_follow_camera() -> void:
	if _camera == null:
		return
	var rex_position := _rex_holder.position if _rex_holder != null else Vector3.ZERO
	_pose_camera(follow_camera_position(rex_position), follow_look_target(rex_position))


func _prop_entry(
	asset_id: String, glb: String, position: Vector3, rotation_y_deg: float
) -> Dictionary:
	return {
		"asset_id": asset_id,
		"glb": glb,
		"position": [position.x, position.y, position.z],
		"rotation_y_deg": rotation_y_deg,
		"scale": 1.0,
	}


func _ensure_nodes() -> void:
	_scenery_node = _ensure_node("Scenery")
	_tiles_node = _ensure_node("Tiles")
	_cards_node = _ensure_node("Cards")
	_signs_node = _ensure_node("Signs")
	_props_node = _ensure_node("Props")


func _ensure_node(node_name: String) -> Node3D:
	var existing := get_node_or_null(node_name) as Node3D
	if existing != null:
		return existing
	var created := Node3D.new()
	created.name = node_name
	add_child(created)
	return created


func _ensure_camera() -> void:
	var existing := get_node_or_null("Camera3D") as Camera3D
	if existing != null:
		_camera = existing
	else:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		add_child(_camera)
	_camera.current = true
	_camera.fov = 55.0
	_camera.far = 300.0


func _ensure_rex() -> void:
	_rex_holder = get_node_or_null("StationTrex") as Node3D
	if _rex_holder == null:
		_rex_holder = Node3D.new()
		_rex_holder.name = "StationTrex"
		add_child(_rex_holder)
	if _rex_holder.get_child_count() == 0:
		var rex_scene := load(REX_GLB_PATH) as PackedScene
		if rex_scene == null:
			printerr("ProgramStation: could not load the rex GLB from %s" % REX_GLB_PATH)
			return
		_rex_holder.add_child(rex_scene.instantiate())


func _setup_rex_animation() -> void:
	_anim_player = null
	if _rex_holder == null:
		return
	for node in _rex_holder.find_children("*", "AnimationPlayer", true, false):
		_anim_player = node as AnimationPlayer
		break
	if _anim_player == null:
		return
	for clip in ["Idle", "Walk"]:
		if _anim_player.has_animation(clip):
			_enable_clip_looping(clip)


func _enable_clip_looping(clip: String) -> void:
	var sample := _anim_player.get_animation(clip)
	if sample == null:
		return
	var library := _anim_player.get_animation_library("")
	if library == null:
		return
	sample.loop_mode = Animation.LOOP_LINEAR
	var replacements := AnimationLibrary.new()
	for existing in library.get_animation_list():
		if existing == clip:
			replacements.add_animation(existing, sample)
		else:
			replacements.add_animation(existing, library.get_animation(existing))
	_anim_player.remove_animation_library("")
	_anim_player.add_animation_library("", replacements)


func _set_rex_moving(moving: bool) -> void:
	if _anim_player == null:
		return
	var clip := "Walk" if moving else "Idle"
	if not _anim_player.has_animation(clip):
		return
	if _anim_player.current_animation == clip and _anim_player.is_playing():
		return
	_anim_player.play(clip)


func _reset_rex_to_start() -> void:
	if _lesson.is_empty():
		_rex_tile = Vector2i.ZERO
		_rex_heading = ProgramExecutor.Heading.NORTH
	else:
		var start_tile: Vector2i = _lesson["start_tile"]
		_rex_tile = start_tile
		_rex_heading = int(_lesson["start_heading"])
	if _rex_holder != null:
		_rex_holder.position = tile_world_position(_rex_tile)
		_rex_holder.rotation = Vector3(0.0, yaw_for_program_heading(_rex_heading), 0.0)
	_set_rex_moving(false)


func _apply_props_for_lesson() -> void:
	if _egg_prop != null:
		var egg_tile: Vector2i = _lesson["egg_tile"]
		_egg_prop.position = tile_world_position(egg_tile) + EGG_NEST_OFFSET
		_egg_prop.rotation = Vector3.ZERO
		_egg_prop.visible = true
	if _log_prop != null:
		var log_tiles: Array = _lesson.get("log_tiles", [])
		if log_tiles.is_empty():
			_log_prop.visible = false
		else:
			var log_tile: Vector2i = log_tiles[0]
			_log_prop.position = tile_world_position(log_tile)
			_log_prop.rotation = Vector3(0.0, PI * 0.5, 0.0)
			_log_prop.visible = true


func _begin_step(index: int) -> void:
	_current_step = _run_steps[index]
	_step_index = index
	_step_elapsed = 0.0
	_active_card_index = int(_current_step.get("index", index))
	var from_tile: Vector2i = _current_step["from_tile"]
	var to_tile: Vector2i = _current_step["to_tile"]
	_from_pos = tile_world_position(from_tile)
	_to_pos = tile_world_position(to_tile)
	_from_yaw = yaw_for_program_heading(int(_current_step["from_heading"]))
	_to_yaw = yaw_for_program_heading(int(_current_step["to_heading"]))
	_set_rex_moving(not _step_is_turn(_current_step))
	_apply_step_pose(0.0, 0.0)
	if index > 0:
		AudioBuses.play_bonk_sounds(self, _current_step)


func _apply_step_pose(t: float, camera_weight: float) -> void:
	if _rex_holder == null:
		return
	var position := _from_pos
	var yaw := _from_yaw
	if bool(_current_step.get("is_bonk", false)):
		var bump := heading_world_vector(_rex_heading) * TILE_SIZE_M * 0.45 * sin(PI * t)
		position = _from_pos + bump
	elif _step_is_turn(_current_step):
		yaw = _from_yaw + wrapf(_to_yaw - _from_yaw, -PI, PI) * t
	elif bool(_current_step.get("is_jump", false)):
		position = _from_pos.lerp(_to_pos, t)
		position.y += sin(PI * t) * JUMP_HEIGHT
	else:
		position = _from_pos.lerp(_to_pos, t)
	_rex_holder.position = position
	_rex_holder.rotation = Vector3(0.0, yaw, 0.0)
	_update_follow_camera(camera_weight)


func _complete_step() -> void:
	var to_tile: Vector2i = _current_step["to_tile"]
	_rex_tile = to_tile
	_rex_heading = int(_current_step["to_heading"])
	if bool(_current_step.get("is_bonk", false)):
		if _step_index == 0:
			AudioBuses.play_bonk_sounds(self, _current_step)
		_end_run_to_editing(false)
		return
	if bool(_current_step.get("is_egg", false)):
		_start_celebration()
		return
	var next_index := _step_index + 1
	if next_index < _run_steps.size():
		_begin_step(next_index)
		_refresh_highlights()
		return
	_end_run_to_editing(false)


func _start_celebration() -> void:
	_state = STATE_CELEBRATE
	_celebrate_remaining = CELEBRATE_DURATION
	AudioBuses.play_named(self, &"Sfx", AudioBuses.SFX_BUS, AudioBuses.EGG_SFX)
	AudioBuses.play_named(self, &"Voice", AudioBuses.VOICE_BUS, AudioBuses.EGG_VOICE)
	cards_state.unlock_next()
	BabyDino.hatch_following(self)
	_refresh_lesson_sign_looks()
	_set_rex_moving(false)
	_apply_egg_wiggle()
	_refresh_highlights()


func _apply_egg_wiggle() -> void:
	if _egg_prop == null:
		return
	_egg_prop.rotation.z = egg_wiggle_angle(_celebrate_remaining, CELEBRATE_DURATION)


func _end_run_to_editing(reset_rex: bool) -> void:
	_state = STATE_EDITING
	_active_card_index = -1
	_current_step = {}
	_celebrate_remaining = 0.0
	if _egg_prop != null:
		_egg_prop.rotation.z = 0.0
	_set_rex_moving(false)
	if reset_rex:
		_reset_rex_to_start()
	_set_planning_camera()
	_refresh_highlights()


func _step_is_turn(step: Dictionary) -> bool:
	var card := int(step.get("card", ProgramExecutor.Card.WALK))
	return card == ProgramExecutor.Card.TURN_LEFT or card == ProgramExecutor.Card.TURN_RIGHT


func _set_planning_camera() -> void:
	_camera_mode = "planning"
	_pose_camera(PLANNING_CAMERA_POSITION, PLANNING_LOOK_TARGET)


func _update_follow_camera(weight: float) -> void:
	if _camera == null:
		return
	var rex_position := _rex_holder.position if _rex_holder != null else Vector3.ZERO
	var desired := follow_camera_position(rex_position)
	_camera.position = _camera.position.lerp(desired, clampf(weight, 0.0, 1.0))
	var basis := (
		Transform3D
		. IDENTITY
		. looking_at(follow_look_target(rex_position) - _camera.position, Vector3.UP)
		. basis
	)
	_camera.rotation = basis.get_euler()


func _pose_camera(position: Vector3, target: Vector3) -> void:
	if _camera == null:
		return
	_camera.position = position
	var basis := Transform3D.IDENTITY.looking_at(target - position, Vector3.UP).basis
	_camera.rotation = basis.get_euler()


func _build_tiles() -> void:
	_clear_children(_tiles_node)
	var start_tile: Vector2i = _lesson["start_tile"]
	var egg_tile: Vector2i = _lesson["egg_tile"]
	var path_tiles: Array = _lesson["path_tiles"]
	for tile_value in path_tiles:
		var tile: Vector2i = tile_value
		var color := TILE_COLOR_PATH
		if tile == start_tile:
			color = TILE_COLOR_START
		elif tile == egg_tile:
			color = TILE_COLOR_EGG
		_add_tile_slab(tile, color)
	var log_tiles: Array = _lesson.get("log_tiles", [])
	for tile_value in log_tiles:
		var tile: Vector2i = tile_value
		_add_tile_slab(tile, TILE_COLOR_LOG)


func _add_tile_slab(tile: Vector2i, color: Color) -> void:
	var slab := MeshInstance3D.new()
	slab.name = "Tile_%d_%d" % [tile.x, tile.y]
	var box := BoxMesh.new()
	box.size = Vector3(TILE_SIZE_M * 0.92, 0.18, TILE_SIZE_M * 0.92)
	box.material = _plain_material(color)
	slab.mesh = box
	var position := tile_world_position(tile)
	slab.position = Vector3(position.x, 0.09, position.z)
	_tiles_node.add_child(slab)


func _build_foreground() -> void:
	_clear_children(_cards_node)
	_clear_children(_signs_node)
	_card_holders = []
	_card_materials = []
	_card_labels = []
	_card_motifs = []
	_lesson_sign_holders = []
	_lesson_sign_materials = []
	for index in cards_state.slot_count:
		_build_card_board(index)
	_build_go_board()
	for number in range(1, ProgramLessons.lesson_count() + 1):
		_build_lesson_sign(number)
	_build_return_sign()
	_refresh_lesson_sign_looks()


func _build_card_board(index: int) -> void:
	var card := cards_state.card_at(index)
	var built := _make_board(
		_cards_node,
		card_slot_position(index, cards_state.slot_count),
		Vector3(2.4, 3.0, 0.18),
		1.55,
		card_color(card),
		"Card%d" % index
	)
	var holder := built["holder"] as Node3D
	var material := built["material"] as StandardMaterial3D
	var text := card_display_text(card)
	var label := _make_label(holder, text, Vector3(0.0, 2.2, 0.16), label_pixel_size(text, 1.9))
	var motif := Node3D.new()
	motif.name = "Motif"
	motif.position = Vector3(0.0, 0.85, 0.16)
	holder.add_child(motif)
	_build_card_motif(motif, card)
	_card_holders.append(holder)
	_card_materials.append(material)
	_card_labels.append(label)
	_card_motifs.append(motif)


func _build_go_board() -> void:
	var built := _make_board(
		_cards_node,
		go_board_position(cards_state.slot_count),
		Vector3(2.8, 2.2, 0.18),
		1.35,
		GO_COLOR,
		"GoBoard"
	)
	var holder := built["holder"] as Node3D
	_go_material = built["material"] as StandardMaterial3D
	_make_label(holder, "GO", Vector3(0.0, 1.8, 0.16), label_pixel_size("GO", 1.6))
	var motif := Node3D.new()
	motif.name = "Motif"
	motif.position = Vector3(0.0, 0.75, 0.16)
	holder.add_child(motif)
	var arrow_material := _plain_material(Color.WHITE)
	_make_box(motif, Vector3(1.3, 0.22, 0.12), Vector3(-0.2, 0.0, 0.0), arrow_material)
	_make_arrow_head(motif, Vector3(0.72, 0.0, 0.0), -PI * 0.5, arrow_material)


func _build_lesson_sign(number: int) -> void:
	var built := _make_board(
		_signs_node,
		lesson_sign_position(number),
		Vector3(1.9, 1.9, 0.18),
		2.0,
		SIGN_LOCKED_COLOR,
		"LessonSign%d" % number
	)
	var holder := built["holder"] as Node3D
	_make_label(holder, str(number), Vector3(0.0, 2.0, 0.16), 0.0095)
	_lesson_sign_holders.append(holder)
	_lesson_sign_materials.append(built["material"] as StandardMaterial3D)


func _build_return_sign() -> void:
	var built := _make_board(
		_signs_node,
		return_sign_position(),
		Vector3(3.0, 1.7, 0.18),
		1.95,
		RETURN_COLOR,
		"ReturnSign"
	)
	var holder := built["holder"] as Node3D
	_return_material = built["material"] as StandardMaterial3D
	_make_label(holder, "RETURN", Vector3(0.0, 1.95, 0.16), label_pixel_size("RETURN", 2.4))


func _make_board(
	parent: Node3D, pos: Vector3, size: Vector3, center_y: float, color: Color, name: String
) -> Dictionary:
	var holder := Node3D.new()
	holder.name = name
	holder.position = pos
	parent.add_child(holder)
	var material := _board_material(color)
	_make_box(holder, size, Vector3(0.0, center_y, 0.0), material)
	var bottom := center_y - size.y * 0.5
	if bottom > 0.1:
		var post_height := bottom
		_make_box(
			holder,
			Vector3(0.28, post_height, 0.28),
			Vector3(0.0, post_height * 0.5, -0.05),
			_plain_material(Color(0.42, 0.30, 0.18))
		)
	return {"holder": holder, "material": material}


func _build_card_motif(motif: Node3D, card: int) -> void:
	_clear_children(motif)
	var material := _plain_material(Color.WHITE)
	match card:
		ProgramExecutor.Card.TURN_LEFT:
			_make_box(motif, Vector3(1.1, 0.22, 0.12), Vector3(0.15, 0.0, 0.0), material)
			_make_arrow_head(motif, Vector3(-0.62, 0.0, 0.0), PI * 0.5, material)
			_make_box(motif, Vector3(0.55, 0.2, 0.12), Vector3(0.62, 0.2, 0.0), material, 0.6)
		ProgramExecutor.Card.TURN_RIGHT:
			_make_box(motif, Vector3(1.1, 0.22, 0.12), Vector3(-0.15, 0.0, 0.0), material)
			_make_arrow_head(motif, Vector3(0.62, 0.0, 0.0), -PI * 0.5, material)
			_make_box(motif, Vector3(0.55, 0.2, 0.12), Vector3(-0.62, 0.2, 0.0), material, -0.6)
		ProgramExecutor.Card.JUMP:
			for step_index in 5:
				var angle := PI * float(step_index) / 4.0
				var dot_pos := Vector3(cos(angle) * 0.6, sin(angle) * 0.45, 0.0)
				_make_box(motif, Vector3(0.24, 0.24, 0.12), dot_pos, material)
			_make_box(motif, Vector3(1.4, 0.14, 0.12), Vector3(0.0, -0.42, 0.0), material)
		_:
			for center_x in [-0.42, 0.3]:
				for pair in [[0.17, -0.7], [-0.17, 0.7]]:
					var chevron_pos := Vector3(center_x, pair[0], 0.0)
					_make_box(motif, Vector3(0.62, 0.2, 0.12), chevron_pos, material, pair[1])


func _make_arrow_head(parent: Node3D, pos: Vector3, rot_z: float, mat: Material) -> void:
	var head := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.24
	cone.height = 0.55
	cone.material = mat
	head.mesh = cone
	head.position = pos
	head.rotation.z = rot_z
	parent.add_child(head)


func _make_box(
	parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_z := 0.0
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	instance.mesh = box
	instance.position = pos
	instance.rotation.z = rot_z
	parent.add_child(instance)
	return instance


func _make_label(parent: Node, text: String, position: Vector3, pixel_size: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = position
	label.font_size = LABEL_FONT_SIZE
	label.pixel_size = pixel_size
	label.modulate = Color.WHITE
	label.outline_size = 12
	label.outline_modulate = Color(0.16, 0.12, 0.08, 0.9)
	var font := load(FONT_PATH) as Font
	if font != null:
		label.font = font
	parent.add_child(label)
	return label


func _plain_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


func _board_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = HIGHLIGHT_COLOR
	material.emission_energy_multiplier = 0.0
	return material


func _refresh_card_visual(index: int) -> void:
	if index < 0 or index >= _card_labels.size():
		return
	var card := cards_state.card_at(index)
	var text := card_display_text(card)
	_card_labels[index].text = text
	_card_labels[index].pixel_size = label_pixel_size(text, 1.9)
	if index < _card_materials.size():
		_card_materials[index].albedo_color = card_color(card)
	if index < _card_motifs.size():
		_build_card_motif(_card_motifs[index], card)


func _refresh_lesson_sign_looks() -> void:
	for offset in _lesson_sign_materials.size():
		_lesson_sign_materials[offset].albedo_color = _lesson_sign_color(offset + 1)


func _lesson_sign_color(number: int) -> Color:
	if not cards_state.is_unlocked(number):
		return SIGN_LOCKED_COLOR
	if number == cards_state.lesson_number:
		return SIGN_CURRENT_COLOR
	return SIGN_UNLOCKED_COLOR


func _lesson_sign_holder(number: int) -> Node3D:
	var index := number - 1
	if index < 0 or index >= _lesson_sign_holders.size():
		return null
	return _lesson_sign_holders[index]


func _refresh_highlights() -> void:
	var focused := cards_state.focused_target()
	var focused_kind := str(focused.get("kind", ""))
	var focused_index := int(focused.get("index", -1))
	var focused_number := int(focused.get("number", -1))
	for index in _card_materials.size():
		var energy := 0.0
		if is_editing():
			if focused_kind == ProgramCards.TARGET_CARD and focused_index == index:
				energy = FOCUS_ENERGY
		elif _active_card_index == index:
			energy = GLOW_ENERGY
		_card_materials[index].emission_energy_multiplier = energy
	if _go_material != null:
		_go_material.emission_energy_multiplier = (
			FOCUS_ENERGY if is_editing() and focused_kind == ProgramCards.TARGET_GO else 0.0
		)
	for offset in _lesson_sign_materials.size():
		var energy := 0.0
		if (
			is_editing()
			and focused_kind == ProgramCards.TARGET_LESSON
			and focused_number == offset + 1
		):
			energy = FOCUS_ENERGY
		_lesson_sign_materials[offset].emission_energy_multiplier = energy
	if _return_material != null:
		_return_material.emission_energy_multiplier = (
			FOCUS_ENERGY if is_editing() and focused_kind == ProgramCards.TARGET_RETURN else 0.0
		)


func _clear_children(parent: Node) -> void:
	if parent == null:
		return
	for child in parent.get_children():
		parent.remove_child(child)
		child.free()
