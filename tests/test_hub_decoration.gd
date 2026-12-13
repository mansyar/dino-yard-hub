extends GdToolsTest

## Phase 3 decoration: the storybook dressing added to the bare hub,
## plus the user-directed asset-sourcing fix. Decoration must build
## idempotently with the hub, keep the approved in-yard scenery count
## and bounds untouched, and lead stepping stones to all five doors.
## Vegetation/models are Polyfork kit placements only: the shared
## placements.json (26 entries, proof-yard set) is untouched, the
## hub-local placements file spawns 35 entries outside the fence at
## measured scale 1.0, and no procedural tree/flora builders remain.
## Purely visual: no new behaviour code.

const HUB_SCENE_PATH := "res://scenes/hub.tscn"
const DECORATION_SCRIPT_PATH := "res://scripts/hub_decoration.gd"
const HUB_PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/hub-placements.json"
const SHARED_PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/placements.json"
const MANIFEST_PATH := "res://assets/polyfork/prehistoric-valley/manifest.json"
const EXPECTED_TOTAL_PLACEMENTS := 26
const EXPECTED_HUB_PLACEMENTS := 35
const EXPECTED_IN_YARD := 10
const GROUPS := ["GroundPatches", "Paths", "Bunting", "HillsAndSky"]


func test_build_hub_adds_decoration_layers_and_keeps_counts() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	assert_eq(hub.build_hub(), EXPECTED_IN_YARD, "in-yard scenery count must be unchanged")
	assert_eq(hub.loader.get_child_count(), EXPECTED_IN_YARD, "the loader keeps the in-yard subset")
	var outside := hub.get_node_or_null("OutsideScenery")
	assert_not_null(outside, "the wider layout must be kept as OutsideScenery")
	if outside != null:
		# OutsideScenery holds the shared outside subset plus the
		# HubPlacements loader node; the shared total stays 26 and the
		# hub-local file spawns its own 35 kit placements.
		assert_eq(
			hub.loader.get_child_count() + outside.get_child_count() - 1,
			EXPECTED_TOTAL_PLACEMENTS,
			"no Valley placement may be lost by the decoration pass"
		)
		assert_not_null(hub.hub_loader, "build_hub must create the hub placements loader")
		if hub.hub_loader != null:
			assert_eq(
				hub.hub_loader.get_child_count(),
				EXPECTED_HUB_PLACEMENTS,
				"the hub-local placements file must spawn every entry"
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


func test_hub_placements_are_kit_assets_outside_the_fence_at_measured_scale() -> void:
	var entries := _read_placements(HUB_PLACEMENTS_PATH)
	assert_eq(
		entries.size(), EXPECTED_HUB_PLACEMENTS, "the hub placements file must hold 35 entries"
	)
	var manifest_ids := _read_manifest_asset_ids()
	assert_true(manifest_ids.size() > 0, "the kit manifest must list its assets")
	var tally: Dictionary = {}
	for entry in entries:
		var record := entry as Dictionary
		assert_not_null(record, "every hub placement entry must be an object")
		if record == null:
			continue
		var asset_id := str(record.get("asset_id", ""))
		assert_true(
			manifest_ids.has(asset_id),
			"hub placement %s must be a manifested Polyfork kit asset" % asset_id
		)
		tally[asset_id] = int(tally.get(asset_id, 0)) + 1
		assert_almost_eq(
			float(record.get("scale", -1.0)),
			1.0,
			0.001,
			"hub placement %s must use its measured size, never shrink-to-fit" % asset_id
		)
		var raw_pos: Array = record.get("position", [])
		assert_eq(raw_pos.size(), 3, "hub placement %s must author a 3D position" % asset_id)
		if raw_pos.size() == 3:
			var pos := Vector3(float(raw_pos[0]), float(raw_pos[1]), float(raw_pos[2]))
			assert_almost_eq(
				pos.y, 0.0, 0.001, "hub placement %s must sit on the ground" % asset_id
			)
			assert_false(
				Hub.within_half_extents(pos, Hub.FENCE_HALF_EXTENTS),
				"hub placement %s at %s must stay outside the fence" % [asset_id, str(pos)]
			)
	# Framing species cover the retired palm/tree spots at right sizes:
	# palm-adapted tree ferns, mid magnolias, near cycads. No hub-authored
	# ginkgos: at 11.7 m their crowns project to the top screen edge in the
	# fixed capture camera, so the deep spots use magnolia/tree fern.
	assert_eq(
		int(tally.get("ginkgo-tree-baa895", 0)),
		0,
		"hub-authored tall ginkgos must not crop at the top screen edge"
	)
	assert_true(
		int(tally.get("tree-fern-78320e", 0)) >= 3, "tree ferns must adapt the palm silhouettes"
	)
	assert_true(
		int(tally.get("flowering-magnolia-dd76cb", 0)) >= 3,
		"right-sized magnolias must fill the mid-ground"
	)
	assert_true(
		int(tally.get("cycad-05ad50", 0)) >= 2, "near framing spots must use right-sized cycads"
	)
	assert_eq(
		int(tally.get("dinosaur-nest-2be2b8", 0)),
		3,
		"kit dinosaur nests must replace the procedural egg nests"
	)
	# The shared file the proof yard loads is untouched: still 26 entries.
	var shared := _read_placements(SHARED_PLACEMENTS_PATH)
	assert_eq(
		shared.size(),
		EXPECTED_TOTAL_PLACEMENTS,
		"the shared placements the proof yard spawns must stay unchanged"
	)
	# The built hub spawns every hub entry outside the fence, scale 1.0.
	var hub := _instantiate_hub()
	if hub == null:
		return
	assert_eq(
		hub.build_hub(), EXPECTED_IN_YARD, "in-yard count must stay 10 with hub placements live"
	)
	assert_not_null(hub.hub_loader, "build_hub must create the hub placements loader")
	if hub.hub_loader != null:
		assert_eq(
			hub.hub_loader.get_child_count(),
			entries.size(),
			"the hub loader must spawn every hub-local entry"
		)
		for child in hub.hub_loader.get_children():
			var placed := child as Node3D
			if placed == null:
				continue
			assert_false(
				Hub.within_half_extents(placed.position, Hub.FENCE_HALF_EXTENTS),
				"spawned hub placement %s must sit beyond the fence" % placed.name
			)
			assert_eq(
				placed.scale,
				Vector3.ONE,
				"spawned hub placement %s must keep its measured size" % placed.name
			)
	hub.free()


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
			if child == hub.hub_loader:
				continue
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
		var crater := volcano.get_node_or_null("Crater") as MeshInstance3D
		assert_not_null(crater, "the volcano crater must build")
		if crater != null:
			var crater_mat := (crater.mesh as CylinderMesh).material as StandardMaterial3D
			assert_not_null(crater_mat, "the crater must carry its softened material")
			if crater_mat != null:
				assert_true(
					crater_mat.albedo_color.is_equal_approx(Color(0.70, 0.43, 0.33)),
					"the crater keeps its muted terracotta"
				)
				assert_eq(crater_mat.roughness, 1.0, "the crater material is fully rough")
		var decoration := hub.get_node_or_null("Decoration") as HubDecoration
		assert_not_null(decoration, "the hub decoration must build")
		if decoration != null:
			assert_true(
				absf(decoration._mat(Color(0.70, 0.43, 0.33)).roughness - 0.9) < 0.001,
				"the shared material cache keeps the default roughness"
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


func test_ground_path_and_backdrop_specs() -> void:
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
	# Asset-sourcing fix: procedural vegetation builders are retired in
	# favour of Polyfork kit placements; geometric dressing remains.
	for retired in [
		"func _build_tree",
		"func _build_palm",
		"func _build_flora_spot",
		"func _build_bush",
		"func _build_grass_tuft",
		"func _build_flower_clump",
		"func _build_mushroom",
		"func _build_rock",
		"func _build_vine",
		"func _build_egg_nest",
		"func tree_specs",
		"inside_flora_positions",
		"outside_border_positions",
		"midground_accent_positions",
		"is_extra_flora_position_clear",
		"hilltree",
	]:
		assert_false(
			text.contains(retired), "procedural vegetation must stay retired: %s" % retired
		)
	assert_true(text.contains("func _build_bunting_swag"), "geometric bunting dressing must remain")


func _decoration_child_total(decoration: Node3D) -> int:
	var total := 0
	for group_name in GROUPS:
		var group := decoration.get_node_or_null(group_name)
		if group != null:
			total += group.get_child_count()
	return total


func _read_placements(path: String) -> Array:
	var file := FileAccess.open(path, FileAccess.READ)
	assert_not_null(file, "placements file must be readable: %s" % path)
	if file == null:
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	assert_true(parsed is Dictionary, "placements file %s must be an object" % path)
	if not parsed is Dictionary:
		return []
	var entries: Variant = (parsed as Dictionary).get("placements", [])
	assert_true(entries is Array, "placements file %s must hold a placements array" % path)
	if entries is Array:
		return entries as Array
	return []


func _read_manifest_asset_ids() -> Dictionary:
	var ids := {}
	var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	assert_not_null(file, "the kit manifest must be readable")
	if file == null:
		return ids
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		var assets: Variant = (parsed as Dictionary).get("assets", [])
		if assets is Array:
			for asset in assets:
				if asset is Dictionary:
					ids[str((asset as Dictionary).get("asset_id", ""))] = true
	return ids


func _instantiate_hub() -> Hub:
	var packed_scene := load(HUB_SCENE_PATH) as PackedScene
	assert_not_null(packed_scene, "hub scene must load: %s" % HUB_SCENE_PATH)
	if packed_scene == null:
		return null
	var hub := packed_scene.instantiate() as Hub
	assert_not_null(hub, "hub scene must instantiate as Hub")
	hub.save_profile_path = _temp_profile_path()
	return hub


func _temp_profile_path() -> String:
	## Fresh empty profile per hub build so tests never read or write
	## the real player save.
	var path := "user://test_hub_%d_%d.json" % [Time.get_ticks_msec(), randi() % 1000000]
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return path
