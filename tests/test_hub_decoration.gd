extends GdToolsTest

## Phase 3 fix round 1: the storybook dressing added to the bare hub.
## Decoration must build idempotently with the hub, keep the approved
## in-yard scenery count and bounds untouched, keep every extra plant
## clear of the walked routes and door approaches, keep the wider
## Valley layout as a lush border beyond the fence, and lead stepping
## stones to all five doors. Purely visual: no new behaviour code.

const HUB_SCENE_PATH := "res://scenes/hub.tscn"
const DECORATION_SCRIPT_PATH := "res://scripts/hub_decoration.gd"
const EXPECTED_TOTAL_PLACEMENTS := 26
const EXPECTED_IN_YARD := 10
const GROUPS := [
	"GroundPatches", "Paths", "InsideFlora", "FenceSoftening", "OutsideBorder", "HillsAndSky"
]


func test_build_hub_adds_decoration_layers_and_keeps_counts() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	assert_eq(hub.build_hub(), EXPECTED_IN_YARD, "in-yard scenery count must be unchanged")
	assert_eq(hub.loader.get_child_count(), EXPECTED_IN_YARD, "the loader keeps the in-yard subset")
	var outside := hub.get_node_or_null("OutsideScenery")
	assert_not_null(outside, "the wider layout must be kept as OutsideScenery")
	if outside != null:
		assert_eq(
			hub.loader.get_child_count() + outside.get_child_count(),
			EXPECTED_TOTAL_PLACEMENTS,
			"no Valley placement may be lost by the decoration pass"
		)
	var decoration := hub.get_node_or_null("Decoration")
	assert_not_null(decoration, "build_hub must add the Decoration node")
	if decoration != null:
		for group_name in GROUPS:
			var group := decoration.get_node_or_null(group_name)
			assert_not_null(group, "decoration must build the %s layer" % group_name)
			if group != null:
				assert_true(
					group.get_child_count() > 0, "the %s layer must not be empty" % group_name
				)
	var fence := hub.get_node_or_null("Fence")
	assert_not_null(fence, "the fence must still build")
	if fence != null:
		assert_true(fence.get_child_count() > 48, "fence posts plus rails must still build")
	hub.free()


func test_decoration_build_is_idempotent() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var decoration := hub.get_node_or_null("Decoration") as HubDecoration
	assert_not_null(decoration, "build_hub must add a HubDecoration node")
	if decoration == null:
		hub.free()
		return
	var before := _decoration_child_total(decoration)
	hub.build_decoration()
	decoration.build_decoration()
	assert_eq(
		_decoration_child_total(decoration), before, "rebuilding decoration must add nothing new"
	)
	assert_eq(hub.loader.get_child_count(), EXPECTED_IN_YARD, "in-yard count must survive rebuilds")
	hub.free()


func test_inside_flora_positions_stay_clear_of_play() -> void:
	var positions := HubDecoration.inside_flora_positions()
	assert_true(positions.size() > 0, "inside flora spots must exist")
	var door_positions := HubDoor.all_door_positions()
	for pos in positions:
		assert_true(
			HubDecoration.is_extra_flora_position_clear(pos),
			"flora spot %s must pass the clearance rule" % str(pos)
		)
		assert_true(
			Hub.within_half_extents(pos, Hub.FENCE_HALF_EXTENTS),
			"flora spot %s must sit inside the fence" % str(pos)
		)
		var clamped := HubTrex.clamp_to_yard(pos)
		var penetration := Vector2(pos.x - clamped.x, pos.z - clamped.z).length()
		assert_true(
			penetration >= HubDecoration.CLAMP_MARGIN - 0.001,
			"flora spot %s must sit beyond the walked clamp" % str(pos)
		)
		var on_main_path := absf(pos.x) < 1.8 and pos.z > -6.5 and pos.z < 7.5
		assert_false(on_main_path, "flora spot %s must stay off the centre path" % str(pos))
		for door_position in door_positions:
			if pos.z > door_position.z and pos.z < door_position.z + 3.4:
				assert_true(
					absf(pos.x - door_position.x) >= 1.8,
					"flora spot %s must stay out of a door approach lane" % str(pos)
				)
	assert_false(
		HubDecoration.is_extra_flora_position_clear(Vector3(0.0, 0.0, -5.0)),
		"the centre path must reject extra flora"
	)
	assert_false(
		HubDecoration.is_extra_flora_position_clear(
			HubDoor.all_door_positions()[0] + Vector3(0.0, 0.0, 2.0)
		),
		"a door approach lane must reject extra flora"
	)
	assert_false(
		HubDecoration.is_extra_flora_position_clear(Vector3(0.0, 0.0, 20.0)),
		"spots beyond the fence must reject from the inside set"
	)
	assert_true(
		HubDecoration.is_extra_flora_position_clear(Vector3(12.5, 0.0, 0.0)),
		"a fence-side corner spot must pass the clearance rule"
	)


func test_stepping_stones_lead_to_every_door() -> void:
	var stones := HubDecoration.stepping_stone_positions()
	assert_eq(stones.size(), 10, "two stepping stones must lead to each of the five doors")
	for door_position in HubDoor.all_door_positions():
		var lead_points := [
			door_position + Vector3(0.0, 0.0, 0.85), door_position + Vector3(0.0, 0.0, 1.85)
		]
		for lead in lead_points:
			var found := false
			for stone in stones:
				var offset := Vector2(stone.x - lead.x, stone.z - lead.z)
				found = found or offset.length() < 0.55
			assert_true(found, "a stepping stone must sit near %s" % str(lead))
	for stone in stones:
		assert_true(
			stone.z > HubDoor.DOOR_ROW_Z and stone.z < -3.0,
			"stepping stone %s must sit in front of the door row" % str(stone)
		)


func test_ground_layers_step_up_below_the_stones() -> void:
	assert_true(
		HubDecoration.PATCH_Y < HubDecoration.STEPPING_STONE_Y,
		"ground patches must sit below the stepping stones"
	)
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var main_path := hub.get_node_or_null("Decoration/Paths/MainPath") as Node3D
	var door_row_path := hub.get_node_or_null("Decoration/Paths/DoorRowPath") as Node3D
	assert_not_null(main_path, "the centre sandy path must build")
	assert_not_null(door_row_path, "the door-row sandy path must build")
	if main_path != null and door_row_path != null:
		assert_true(
			main_path.position.y > HubDecoration.PATCH_Y, "the path must sit above the patches"
		)
		assert_true(
			door_row_path.position.y > main_path.position.y,
			"the door-row path must step above the centre path"
		)
		assert_true(
			HubDecoration.STEPPING_STONE_Y > door_row_path.position.y,
			"stepping stones must sit above both paths"
		)
	hub.free()


func test_outside_scenery_and_sky_dressing_stay_beyond_the_fence() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	for child in hub.loader.get_children():
		var child3d := child as Node3D
		if child3d != null:
			assert_true(
				Hub.within_half_extents(child3d.position, Hub.FENCE_HALF_EXTENTS),
				"in-yard scenery %s must stay inside the fence" % child3d.name
			)
	var outside := hub.get_node_or_null("OutsideScenery")
	assert_not_null(outside, "the outside border placements must be kept")
	if outside != null:
		for child in outside.get_children():
			var child3d := child as Node3D
			if child3d != null:
				assert_false(
					Hub.within_half_extents(child3d.position, Hub.FENCE_HALF_EXTENTS),
					"outside scenery %s must stay beyond the fence" % child3d.name
				)
	var volcano := hub.get_node_or_null("Decoration/HillsAndSky/Volcano") as Node3D
	assert_not_null(volcano, "the friendly volcano must build")
	if volcano != null:
		assert_eq(
			volcano.position, HubDecoration.volcano_position(), "the volcano must keep its spot"
		)
		assert_false(
			Hub.within_half_extents(volcano.position, Hub.FENCE_HALF_EXTENTS),
			"the volcano must sit beyond the fence"
		)
	assert_eq(
		HubDecoration.cloud_positions().size(), 5, "five cloud puffs must drift on the horizon"
	)
	var sky_group := hub.get_node_or_null("Decoration/HillsAndSky")
	assert_not_null(sky_group, "the hills and sky layer must build")
	if sky_group != null:
		var cloud_count := 0
		for child in sky_group.get_children():
			if child.name.begins_with("Cloud"):
				cloud_count += 1
		assert_eq(cloud_count, 5, "every cloud puff must build")
	hub.free()


func test_round2_ground_path_flora_and_backdrop_specs() -> void:
	var patches := HubDecoration.ground_patch_specs()
	assert_true(patches.size() >= 90, "round 2 must scatter many small ground patches")
	for index in patches.size():
		var spec: Dictionary = patches[index]
		var patch_scale: Vector2 = spec["scale"]
		assert_true(
			patch_scale.x <= 2.3 and patch_scale.y <= 2.3,
			"patch %d must stay a small irregular disc, never a giant oval" % index
		)
		var pos: Vector3 = spec["pos"]
		if index < 44:
			assert_true(
				Hub.within_half_extents(pos, Hub.FENCE_HALF_EXTENTS + Vector2(1.0, 1.0)),
				"inside patch %d must stay in the yard" % index
			)
		else:
			assert_false(
				Hub.within_half_extents(pos, Hub.FENCE_HALF_EXTENTS),
				"border patch %d must sit beyond the fence" % index
			)
	for spec in HubDecoration.worn_dirt_specs():
		var worn_pos: Vector3 = spec[0]
		var worn_scale: Vector2 = spec[1]
		assert_true(worn_scale.x <= 2.2, "worn dirt must hug the spawn, not flood the yard")
		var spawn_offset := Vector2(worn_pos.x, worn_pos.z - 4.0)
		assert_true(
			spawn_offset.length() <= 4.0, "worn dirt %s must cluster at the spawn" % str(worn_pos)
		)
	var accents := HubDecoration.midground_accent_positions()
	assert_true(accents.size() >= 30, "mid-ground accents must fill the empty quadrants")
	for accent in accents:
		assert_true(
			absf(accent.x) >= 2.1 - 0.001,
			"accent %s must stay off the tree-less centre path" % str(accent)
		)
		assert_true(
			Hub.within_half_extents(accent, Hub.FENCE_HALF_EXTENTS),
			"accent %s must sit inside the fence" % str(accent)
		)
		var from_spawn := Vector2(accent.x, accent.z - 4.0).length()
		assert_true(from_spawn >= 2.4, "accent %s must clear the spawn" % str(accent))
	var pads := HubDecoration.door_pad_positions()
	assert_eq(pads.size(), 5, "every door must get its own sandy pad")
	assert_true(
		(
			HubDecoration.DOOR_ROW_PATH_Y < HubDecoration.DOOR_PAD_Y
			and HubDecoration.DOOR_PAD_Y < HubDecoration.STEPPING_STONE_Y
		),
		"door pads must step between the door-row path and the stones"
	)
	for index in pads.size():
		var door_position := HubDoor.door_position_for_index(index)
		assert_almost_eq(
			pads[index].z, door_position.z + 1.35, 0.001, "pad %d must sit at its door" % index
		)
		assert_almost_eq(pads[index].y, HubDecoration.DOOR_PAD_Y, 0.001, "pad %d height" % index)
	var slabs := HubDecoration.main_path_slab_specs()
	assert_true(slabs.size() >= 26, "the slab path must be built from many sandy slabs")
	var volcano_pos := HubDecoration.volcano_position()
	assert_true(
		volcano_pos.x >= -34.0 and volcano_pos.x <= -24.0,
		"the volcano must sit up-left, inside the fixed frame"
	)
	assert_true(
		volcano_pos.z >= -36.0 and volcano_pos.z <= -26.0, "the volcano must stay fully framed"
	)
	for cloud_pos in HubDecoration.cloud_positions():
		assert_true(cloud_pos.y <= 8.0, "clouds must shrink into the frame, never clip the top")
		var from_volcano := Vector2(cloud_pos.x - volcano_pos.x, cloud_pos.z - volcano_pos.z)
		assert_true(
			from_volcano.length() >= 4.5, "cloud %s must clear the volcano smoke" % str(cloud_pos)
		)
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var volcano := hub.get_node_or_null("Decoration/HillsAndSky/Volcano")
	assert_not_null(volcano, "the volcano must build")
	if volcano != null:
		for part in ["CraterRim", "Crater", "SmokeA", "SmokeB", "SmokeC"]:
			assert_not_null(volcano.get_node_or_null(part), "the volcano must carry its %s" % part)
	hub.free()


func test_bounds_clamp_and_door_row_constants_unchanged() -> void:
	assert_eq(Hub.FENCE_HALF_EXTENTS, Vector2(14.0, 10.0), "fence bounds must be unchanged")
	assert_eq(HubTrex.YARD_HALF_EXTENTS, Vector2(10.0, 6.0), "the walked clamp must be unchanged")
	assert_eq(HubTrex.WALK_SPEED, 3.0, "walk speed must be unchanged")
	assert_eq(HubDoor.DOOR_ROW_Z, -8.0, "the door row depth must be unchanged")
	assert_eq(HubDoor.FIRST_DOOR_X, -8.0, "the first door x must be unchanged")
	assert_eq(HubDoor.DOOR_SPACING_X, 4.0, "door spacing must be unchanged")
	assert_eq(HubDoor.INTERACT_RANGE, 3.5, "interact range must be unchanged")


func test_decoration_source_has_no_behaviour_logic() -> void:
	var file := FileAccess.open(DECORATION_SCRIPT_PATH, FileAccess.READ)
	assert_not_null(file, "the decoration source must be readable")
	if file == null:
		return
	var text := file.get_as_text().to_lower()
	assert_false(text.contains("get_tree().quit"), "decoration must have no quit path")
	assert_false(text.contains("timer"), "decoration must have no timed behaviour")
	assert_false(text.contains("create_timer"), "decoration must have no timed behaviour")
	assert_false(text.contains("score"), "decoration must have no scoring")
	assert_false(text.contains("func _process"), "decoration must not animate per frame")
	assert_false(
		text.contains("func _physics_process"), "decoration must not step per physics frame"
	)
	assert_false(text.contains("input."), "decoration must not read input")


func _decoration_child_total(decoration: Node3D) -> int:
	var total := 0
	for group_name in GROUPS:
		var group := decoration.get_node_or_null(group_name)
		if group != null:
			total += group.get_child_count()
	return total


func _instantiate_hub() -> Hub:
	var packed_scene := load(HUB_SCENE_PATH) as PackedScene
	assert_not_null(packed_scene, "hub scene must load: %s" % HUB_SCENE_PATH)
	if packed_scene == null:
		return null
	var hub := packed_scene.instantiate() as Hub
	assert_not_null(hub, "hub scene must instantiate as Hub")
	return hub
