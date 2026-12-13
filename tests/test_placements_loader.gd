extends GdToolsTest

## Integration tests for the placements loader and proof yard: the real
## placements JSON is spawned headlessly and every instance's position, yaw,
## and scale must match its JSON entry within tolerance (identity mapping
## measured, AC-4); missing-file and bogus-GLB errors must surface instead of
## spawning silent nulls.

const PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/placements.json"
const PROOF_SCENE_PATH := "res://scenes/proof_yard.tscn"
const TOLERANCE := 0.001


func test_loader_spawns_all_placements_with_identity_transforms() -> void:
	var entries := _placement_entries()
	assert_gt(entries.size(), 0, "placements JSON must contain entries")
	if entries.is_empty():
		return
	var loader := PlacementsLoader.new()
	var spawned := loader.load_placements(PLACEMENTS_PATH)
	assert_eq(spawned, entries.size(), "loader must spawn one instance per placements entry")
	assert_eq(loader.get_child_count(), entries.size(), "loader child count must match placements")
	assert_eq(loader.failures.size(), 0, "real placements must spawn without failures")
	for index in range(entries.size()):
		var entry: Dictionary = entries[index]
		var child := loader.get_child(index) as Node3D
		assert_not_null(child, "spawned child %d must exist" % index)
		if child == null:
			continue
		var position: Array = entry["position"]
		var label := "entry %d (%s)" % [index, str(entry.get("asset_id", "?"))]
		assert_true(
			absf(child.position.x - float(position[0])) <= TOLERANCE,
			"%s position.x must match within %f" % [label, TOLERANCE]
		)
		assert_true(
			absf(child.position.y - float(position[1])) <= TOLERANCE,
			"%s position.y must match within %f" % [label, TOLERANCE]
		)
		assert_true(
			absf(child.position.z - float(position[2])) <= TOLERANCE,
			"%s position.z must match within %f" % [label, TOLERANCE]
		)
		assert_true(
			(
				absf(rad_to_deg(child.rotation.y) - float(entry.get("rotation_y_deg", 0.0)))
				<= TOLERANCE
			),
			"%s rotation.y (degrees) must match within %f" % [label, TOLERANCE]
		)
		var expected_scale := float(entry.get("scale", 1.0))
		assert_true(
			absf(child.scale.x - expected_scale) <= TOLERANCE,
			"%s scale.x must match within %f" % [label, TOLERANCE]
		)
		assert_true(
			absf(child.scale.y - expected_scale) <= TOLERANCE,
			"%s scale.y must match within %f" % [label, TOLERANCE]
		)
		assert_true(
			absf(child.scale.z - expected_scale) <= TOLERANCE,
			"%s scale.z must match within %f" % [label, TOLERANCE]
		)
	loader.free()


func test_spawn_entry_with_bogus_glb_records_failure_and_emits_signal() -> void:
	var loader := PlacementsLoader.new()
	var seen_asset_ids: Array = []
	var seen_glb_paths: Array = []
	loader.placement_failed.connect(
		func(asset_id: String, glb_path: String) -> void:
			seen_asset_ids.append(asset_id)
			seen_glb_paths.append(glb_path)
	)
	var instance := (
		loader
		. spawn_entry(
			{
				"asset_id": "bogus-asset",
				"glb": "res://assets/polyfork/nope.glb",
				"position": [0.0, 0.0, 0.0],
				"rotation_y_deg": 0.0,
				"scale": 1.0,
			}
		)
	)
	assert_true(instance == null, "bogus GLB entry must return null, not spawn silently")
	assert_eq(loader.get_child_count(), 0, "bogus GLB entry must spawn no child")
	assert_eq(loader.failures.size(), 1, "bogus GLB entry must record exactly one failure")
	if loader.failures.size() == 1:
		var failure: Dictionary = loader.failures[0]
		assert_eq(str(failure.get("asset_id", "")), "bogus-asset", "failure must carry asset_id")
		assert_eq(
			str(failure.get("glb_path", "")),
			"res://assets/polyfork/nope.glb",
			"failure must carry glb_path"
		)
	assert_eq(seen_asset_ids.size(), 1, "placement_failed must be emitted once")
	if seen_asset_ids.size() == 1:
		assert_eq(str(seen_asset_ids[0]), "bogus-asset", "signal must carry the asset_id")
		assert_eq(
			str(seen_glb_paths[0]),
			"res://assets/polyfork/nope.glb",
			"signal must carry the glb_path"
		)
	loader.free()

	var unloadable_loader := PlacementsLoader.new()
	var unloadable := (
		unloadable_loader
		. spawn_entry(
			{
				"asset_id": "not-a-scene",
				"glb": PLACEMENTS_PATH,
				"position": [0.0, 0.0, 0.0],
				"rotation_y_deg": 0.0,
				"scale": 1.0,
			}
		)
	)
	assert_true(unloadable == null, "an existing non-PackedScene file must return null")
	assert_eq(
		unloadable_loader.failures.size(), 1, "unloadable GLB must record exactly one failure"
	)
	unloadable_loader.free()


func test_spawn_entry_with_real_glb_spawns_through_resource_path() -> void:
	# Regression guard for the exported-build defect: spawn_entry must gate
	# on ResourceLoader/load(), not raw FileAccess existence, because
	# imported GLBs have no raw file inside an exported PCK.
	var loader := PlacementsLoader.new()
	var instance := (
		loader
		. spawn_entry(
			{
				"asset_id": "dinosaur-nest-2be2b8",
				"glb": "res://assets/polyfork/prehistoric-valley/dinosaur-nest-2be2b8.glb",
				"position": [1.0, 2.0, 3.0],
				"rotation_y_deg": 0.0,
				"scale": 1.0,
			}
		)
	)
	assert_not_null(instance, "a real manifested GLB must spawn through the resource path")
	assert_eq(loader.get_child_count(), 1, "a spawned GLB must become a loader child")
	assert_eq(loader.failures.size(), 0, "a real GLB must spawn without recording a failure")
	if instance != null:
		assert_eq(
			instance.position, Vector3(1.0, 2.0, 3.0), "the instance must take entry position"
		)
	loader.free()


func test_load_placements_missing_file_returns_minus_one() -> void:
	var loader := PlacementsLoader.new()
	assert_eq(
		loader.load_placements("res://does-not-exist.json"),
		-1,
		"missing placements file must return -1"
	)
	loader.free()


func test_load_placements_unparseable_and_shapeless_files_return_minus_one() -> void:
	var loader := PlacementsLoader.new()
	_write_user_file("user://bad_placements.json", "{ not json")
	assert_eq(
		loader.load_placements("user://bad_placements.json"),
		-1,
		"unparseable placements file must return -1"
	)
	_write_user_file("user://array_placements.json", "[]")
	assert_eq(
		loader.load_placements("user://array_placements.json"),
		-1,
		"non-object placements file must return -1"
	)
	_write_user_file("user://shapeless_placements.json", "{}")
	assert_eq(
		loader.load_placements("user://shapeless_placements.json"),
		-1,
		"placements file without a placements array must return -1"
	)
	loader.free()


func test_load_placements_skips_non_object_entries() -> void:
	_write_user_file("user://mixed_placements.json", '{"placements": [42]}')
	var loader := PlacementsLoader.new()
	assert_eq(
		loader.load_placements("user://mixed_placements.json"),
		0,
		"non-object placements entries must be skipped, spawning nothing"
	)
	assert_eq(
		loader.failures.size(),
		1,
		"non-object placements entries must record a failure, never drop silently"
	)
	loader.free()


func test_spawn_entry_malformed_position_records_failure() -> void:
	var entries := _placement_entries()
	assert_gt(entries.size(), 0, "placements JSON must contain entries")
	if entries.is_empty():
		return
	var glb_path := str((entries[0] as Dictionary).get("glb", ""))
	var bad_positions: Array = [[1.0, 2.0], "not-an-array", [1.0, "x", 3.0]]
	for bad_position in bad_positions:
		var loader := PlacementsLoader.new()
		var entry: Dictionary = (entries[0] as Dictionary).duplicate()
		entry["position"] = bad_position
		var spawned := loader.spawn_entry(entry)
		assert_null(spawned, "malformed position entry must spawn nothing: %s" % str(bad_position))
		assert_eq(
			loader.failures.size(),
			1,
			"malformed position entry must record exactly one failure: %s" % str(bad_position)
		)
		assert_eq(loader.get_child_count(), 0, "malformed position entry must add no child")
		loader.free()


func test_spawned_instance_uses_vertex_color_as_albedo() -> void:
	var entries := _placement_entries()
	assert_gt(entries.size(), 0, "placements JSON must contain entries")
	if entries.is_empty():
		return
	var loader := PlacementsLoader.new()
	var spawned := loader.spawn_entry(entries[0])
	assert_not_null(spawned, "first placements entry must spawn for the vertex-color check")
	if spawned != null:
		var found_colored_surface := false
		var mesh_instances := spawned.find_children("*", "MeshInstance3D", true, false)
		for node in mesh_instances:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance == null or mesh_instance.mesh == null:
				continue
			for surface in mesh_instance.mesh.get_surface_count():
				var material := mesh_instance.mesh.surface_get_material(surface)
				if material is StandardMaterial3D and material.vertex_color_use_as_albedo:
					found_colored_surface = true
		assert_true(
			found_colored_surface,
			"spawned instance must carry a vertex-color-as-albedo surface material"
		)
	loader.free()


func test_proof_yard_missing_inputs_return_failure() -> void:
	var packed_scene := load(PROOF_SCENE_PATH) as PackedScene
	assert_not_null(packed_scene, "proof yard scene must load: %s" % PROOF_SCENE_PATH)
	if packed_scene == null:
		return
	var missing_trex_proof = packed_scene.instantiate()
	missing_trex_proof.trex_path = "res://does-not-exist.glb"
	assert_eq(
		int(missing_trex_proof.build_proof()),
		-1,
		"missing T. rex GLB must make build_proof return -1 instead of erroring"
	)
	assert_null(missing_trex_proof.trex, "missing T. rex GLB must spawn no T. rex")
	missing_trex_proof.free()
	var missing_placements_proof = packed_scene.instantiate()
	missing_placements_proof.placements_path = "res://does-not-exist.json"
	assert_eq(
		int(missing_placements_proof.build_proof()),
		-1,
		"missing placements file must make build_proof return -1 instead of masking the failure"
	)
	assert_null(missing_placements_proof.trex, "failed placements load must spawn no T. rex")
	missing_placements_proof.free()


func test_proof_yard_spawns_placements_plus_trex_idempotently() -> void:
	var entries := _placement_entries()
	assert_gt(entries.size(), 0, "placements JSON must contain entries")
	if entries.is_empty():
		return
	var packed_scene := load(PROOF_SCENE_PATH) as PackedScene
	assert_not_null(packed_scene, "proof yard scene must load: %s" % PROOF_SCENE_PATH)
	if packed_scene == null:
		return
	var proof = packed_scene.instantiate()
	assert_not_null(proof, "proof yard scene must instantiate")
	if proof == null:
		return
	assert_true(proof is Node3D, "proof yard root must be a Node3D")
	var total := int(proof.build_proof())
	assert_eq(total, entries.size() + 1, "build_proof must return placements + T. rex count")
	assert_not_null(proof.trex, "build_proof must spawn the T. rex")
	if proof.trex != null:
		assert_eq(str(proof.trex.name), "TRex", "T. rex instance must be named TRex")
		assert_true(proof.trex.position == Vector3.ZERO, "T. rex must spawn at Vector3.ZERO")
		assert_true(
			proof.trex.scale == Vector3.ONE, "T. rex must spawn at measured scale 1.0 on every axis"
		)
	assert_not_null(proof.loader, "build_proof must create a PlacementsLoader child")
	if proof.loader != null:
		assert_eq(
			proof.loader.get_child_count(),
			entries.size(),
			"proof loader must spawn every placements entry"
		)
	var spawned_total := 0
	if proof.loader != null:
		spawned_total += proof.loader.get_child_count()
	if proof.trex != null:
		spawned_total += 1
	assert_eq(
		spawned_total,
		entries.size() + 1,
		"total spawned children must be placements count + T. rex"
	)
	assert_eq(
		proof.get_child_count(),
		5,
		"proof yard scene children must be Sun, Ground, Camera3D, loader, and T. rex"
	)
	var camera := proof.get_node_or_null("Camera3D") as Camera3D
	assert_not_null(camera, "proof yard must carry a Camera3D (blank-screen regression guard)")
	if camera != null:
		assert_true(camera.current, "proof yard camera must be the current camera")
	var second_total := int(proof.build_proof())
	assert_eq(second_total, entries.size() + 1, "second build_proof must return the same total")
	assert_eq(proof.get_child_count(), 5, "second build_proof must not double-spawn proof children")
	if proof.loader != null:
		assert_eq(
			proof.loader.get_child_count(),
			entries.size(),
			"second build_proof must not double-spawn placements"
		)
	proof.free()


func _placement_entries() -> Array:
	var file := FileAccess.open(PLACEMENTS_PATH, FileAccess.READ)
	assert_not_null(file, "placements JSON must open: %s" % PLACEMENTS_PATH)
	if file == null:
		return []
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	assert_true(parsed is Dictionary, "placements JSON must parse to an object")
	if not (parsed is Dictionary):
		return []
	var placements = (parsed as Dictionary).get("placements")
	assert_true(placements is Array, "placements JSON must carry a placements array")
	if not (placements is Array):
		return []
	return placements


func _write_user_file(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert_not_null(file, "temp placements file must open for writing: %s" % path)
	if file == null:
		return
	file.store_string(content)
	file.close()
