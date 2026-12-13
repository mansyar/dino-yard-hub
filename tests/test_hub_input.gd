extends GdToolsTest

## FR-1 / AC-1: the hub input actions exist in project.godot with the left
## stick and a gamepad button as primary inputs, WASD/arrows plus
## Space/Enter on the same actions, and a 0.2 move deadzone.


func test_move_and_interact_actions_exist_with_deadzone() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		assert_true(
			InputMap.has_action(action), "InputMap must define the move action '%s'" % action
		)
		if InputMap.has_action(action):
			assert_almost_eq(
				InputMap.action_get_deadzone(action),
				0.2,
				0.001,
				"move action '%s' must use the 0.2 stick deadzone" % action
			)
	assert_true(InputMap.has_action("interact"), "InputMap must define the interact action")


func test_move_actions_bind_keyboard_and_stick() -> void:
	_check_move_action("move_left", KEY_A, KEY_LEFT, 0, -1.0)
	_check_move_action("move_right", KEY_D, KEY_RIGHT, 0, 1.0)
	_check_move_action("move_up", KEY_W, KEY_UP, 1, -1.0)
	_check_move_action("move_down", KEY_S, KEY_DOWN, 1, 1.0)


func test_interact_binds_keyboard_and_gamepad_button() -> void:
	var events := InputMap.action_get_events("interact")
	var has_space := false
	var has_enter := false
	var has_button := false
	for event in events:
		if event is InputEventKey:
			var key_event := event as InputEventKey
			has_space = has_space or key_event.physical_keycode == KEY_SPACE
			has_enter = has_enter or key_event.physical_keycode == KEY_ENTER
		elif event is InputEventJoypadButton:
			has_button = true
	assert_true(has_space, "interact must bind Space")
	assert_true(has_enter, "interact must bind Enter")
	assert_true(has_button, "interact must bind a gamepad button")


func _check_move_action(
	action: String, letter: Key, arrow: Key, axis: int, axis_value: float
) -> void:
	var events := InputMap.action_get_events(action)
	var has_letter := false
	var has_arrow := false
	var has_axis := false
	for event in events:
		if event is InputEventKey:
			var key_event := event as InputEventKey
			has_letter = has_letter or key_event.physical_keycode == letter
			has_arrow = has_arrow or key_event.physical_keycode == arrow
		elif event is InputEventJoypadMotion:
			var motion := event as InputEventJoypadMotion
			has_axis = has_axis or (motion.axis == axis and motion.axis_value == axis_value)
	assert_true(has_letter, "'%s' must bind its WASD letter key" % action)
	assert_true(has_arrow, "'%s' must bind its arrow key" % action)
	assert_true(
		has_axis, "'%s' must bind the left stick axis %d at %f" % [action, axis, axis_value]
	)
