extends GdToolsTest

## FR-2 / FR-3: the hub scene boots as the main scene under a fixed wide
## camera, the coloured T. rex is spawned inside the fenced yard, the
## Valley placements subset inside the fence is spawned through the RM-2
## loader approach, and build_hub() is idempotent. The proof yard files are
## covered by their own untouched suites.

const HUB_SCENE_PATH := "res://scenes/hub.tscn"
const EXPECTED_IN_YARD_SCENERY := 10


func test_hub_is_the_main_scene() -> void:
	assert_eq(
		str(ProjectSettings.get_setting("application/run/main_scene")),
		HUB_SCENE_PATH,
		"project.godot must boot scenes/hub.tscn as the main scene"
	)


func test_hub_scene_structure_and_fixed_camera() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	assert_true(hub is Hub, "hub scene root must carry the Hub script")
	var trex_holder := hub.get_node_or_null("HubTrex")
	assert_not_null(trex_holder, "hub scene must contain the HubTrex holder")
	assert_true(trex_holder is HubTrex, "HubTrex holder must carry the HubTrex script")
	var camera := hub.get_node_or_null("Camera3D") as Camera3D
	assert_not_null(camera, "hub scene must contain its fixed camera")
	if camera != null:
		assert_true(camera.current, "the hub camera must be the current camera")
		assert_true(camera.fov >= 50.0, "the hub camera must be wide enough to frame the yard")
	assert_not_null(hub.get_node_or_null("Scenery"), "hub scene must contain the Scenery node")
	assert_not_null(hub.get_node_or_null("Fence"), "hub scene must contain the Fence node")
	assert_true(
		(
			HubTrex.YARD_HALF_EXTENTS.x < Hub.FENCE_HALF_EXTENTS.x
			and HubTrex.YARD_HALF_EXTENTS.y < Hub.FENCE_HALF_EXTENTS.y
		),
		"the playable clamp must sit inside the fence rectangle"
	)
	hub.free()


func test_build_hub_spawns_scenery_fence_and_colours_trex() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	var spawned := hub.build_hub()
	assert_eq(
		spawned,
		EXPECTED_IN_YARD_SCENERY,
		"only placements inside the fence must spawn as hub scenery"
	)
	assert_eq(
		hub.loader.get_child_count(),
		EXPECTED_IN_YARD_SCENERY,
		"the loader must hold the in-yard scenery subset"
	)
	for child in hub.loader.get_children():
		var scenery := child as Node3D
		assert_true(
			Hub.within_half_extents(scenery.position, Hub.FENCE_HALF_EXTENTS),
			"every scenery piece must sit inside the fence"
		)
	var fence := hub.get_node_or_null("Fence")
	assert_not_null(fence, "build_hub must build the Fence node")
	if fence != null:
		var posts := Hub.fence_post_positions(Hub.FENCE_HALF_EXTENTS, Hub.FENCE_POST_SPACING)
		assert_eq(posts.size(), 48, "the fence rectangle must have 48 posts at 2 m spacing")
		assert_true(fence.get_child_count() > posts.size(), "the fence must have posts plus rails")
	var trex_holder := hub.get_node_or_null("HubTrex")
	if trex_holder != null:
		var meshes := trex_holder.find_children("*", "MeshInstance3D", true, false)
		assert_false(meshes.is_empty(), "the T. rex model must be instanced under HubTrex")
		if not meshes.is_empty():
			var mesh_instance := meshes[0] as MeshInstance3D
			var material := mesh_instance.mesh.surface_get_material(0) as StandardMaterial3D
			assert_not_null(material, "the T. rex surfaces must carry materials")
			if material != null:
				assert_true(
					material.vertex_color_use_as_albedo,
					"build_hub must enable vertex-colour albedo on the T. rex"
				)
	hub.free()


func test_build_hub_is_idempotent() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	var first := hub.build_hub()
	var second := hub.build_hub()
	assert_eq(second, first, "a second build_hub call must return the same count")
	assert_eq(hub.loader.get_child_count(), first, "a second build_hub call must spawn nothing new")
	var fence := hub.get_node_or_null("Fence")
	if fence != null:
		var children_after_second := fence.get_child_count()
		hub.build_fence()
		assert_eq(
			fence.get_child_count(),
			children_after_second,
			"build_fence must not duplicate the fence"
		)
	hub.free()


func test_hub_trex_animation_states() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var trex := hub.get_node_or_null("HubTrex") as HubTrex
	assert_not_null(trex, "hub scene must contain the HubTrex controller")
	if trex == null:
		hub.free()
		return
	trex.setup_runtime()
	assert_not_null(trex.animation_player, "setup_runtime must find the T. rex AnimationPlayer")
	if trex.animation_player == null:
		hub.free()
		return
	assert_eq(
		trex.animation_player.current_animation,
		HubTrex.IDLE_CLIP,
		"the T. rex must start in the Idle state"
	)
	trex.apply_animation_state(true)
	assert_eq(
		trex.animation_player.current_animation,
		HubTrex.WALK_CLIP,
		"the moving state must play the Walk clip"
	)
	if trex.animation_player.has_animation(HubTrex.WALK_CLIP):
		assert_eq(
			trex.animation_player.get_animation(HubTrex.WALK_CLIP).loop_mode,
			Animation.LOOP_LINEAR,
			"the Walk clip must loop while walking"
		)
	trex.apply_animation_state(false)
	assert_eq(
		trex.animation_player.current_animation,
		HubTrex.IDLE_CLIP,
		"the stopped state must return to Idle"
	)
	hub.free()


func test_fence_post_positions_cover_perimeter_once() -> void:
	var posts := Hub.fence_post_positions(Vector2(14.0, 10.0), 2.0)
	assert_true(
		posts.has(Vector3(14.0, 0.0, 10.0)) and posts.has(Vector3(-14.0, 0.0, -10.0)),
		"corner posts must be included"
	)
	var seen: Dictionary = {}
	var duplicates := false
	for post in posts:
		duplicates = duplicates or seen.has(post)
		seen[post] = true
	assert_false(duplicates, "each corner post must appear exactly once")


func test_build_hub_on_bare_node_creates_children() -> void:
	var hub := Hub.new()
	hub.save_profile_path = _temp_profile_path()
	hub._ready()
	assert_eq(
		hub.loader.get_child_count(),
		EXPECTED_IN_YARD_SCENERY,
		"_ready must build the hub scenery on a bare Hub node"
	)
	assert_not_null(hub.get_node_or_null("Scenery"), "build_hub must create the Scenery node")
	assert_not_null(hub.get_node_or_null("Fence"), "build_hub must create the Fence node")
	hub.free()


func test_build_hub_with_missing_placements_returns_failure() -> void:
	var hub := Hub.new()
	hub.placements_path = "res://tests/fixtures/does-not-exist.json"
	assert_eq(hub.build_hub(), -1, "a missing placements file must fail the build loudly")
	hub.free()


func test_separate_outside_yard_keeps_inside_and_nonspatial_children() -> void:
	var hub := Hub.new()
	var parent := Node3D.new()
	hub.add_child(parent)
	var inside := Node3D.new()
	inside.position = Vector3(1.0, 0.0, 1.0)
	parent.add_child(inside)
	var outside := Node3D.new()
	outside.position = Vector3(99.0, 0.0, 0.0)
	parent.add_child(outside)
	var plain := Node.new()
	parent.add_child(plain)
	hub._separate_outside_yard(parent)
	assert_true(parent.is_ancestor_of(inside), "in-yard children must stay in the loader")
	assert_false(parent.is_ancestor_of(outside), "outside pieces must leave the loader")
	var keeper := hub.get_node_or_null("OutsideScenery")
	assert_not_null(keeper, "outside pieces must move under OutsideScenery")
	if keeper != null:
		assert_true(keeper.is_ancestor_of(outside), "outside pieces must be kept, not freed")
	assert_true(parent.is_ancestor_of(plain), "non-spatial children must be left alone")
	hub.free()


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
