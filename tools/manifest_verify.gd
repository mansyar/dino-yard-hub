extends SceneTree

## Hard gate for the Polyfork manifests: every asset id resolves to a GLB on
## disk, the recomputed AABB size matches the manifest within tolerance, the
## triangle count matches, and every asset carries a credit line.
##
## Run headlessly: godot --headless --path . -s tools/manifest_verify.gd
## Exits 0 when every manifest verifies, 1 otherwise. The static helpers are
## shared with tests/test_asset_probe.gd so the negative case (corrupted
## manifest) is covered by the test suite.

const MANIFEST_PATHS: Array[String] = [
	"res://assets/polyfork/tyrannosaurus-rex/manifest.json",
	"res://assets/polyfork/prehistoric-valley/manifest.json",
	"res://assets/polyfork/baby-dinosaurs/manifest.json",
]
const SOURCE_URL_TEMPLATE := "https://polyfork.dev/cdn/%s.glb"
const SIZE_TOLERANCE_M := 0.1


static func measure_glb(glb_path: String) -> Dictionary:
	## Instantiate a GLB scene off-tree and measure its merged AABB size,
	## triangle count, skeleton bones, and animation clips.
	var errors: Array[String] = []
	var result: Dictionary = {
		"ok": false,
		"errors": errors,
		"size_m": Vector3.ZERO,
		"triangles": 0,
		"bones": [],
		"clips": [],
		"mesh_instance_count": 0,
		"has_skeleton": false,
		"has_animation_player": false,
	}
	if not FileAccess.file_exists(glb_path):
		errors.append("glb file not found: %s" % glb_path)
		return result
	var packed_scene := load(glb_path) as PackedScene
	if packed_scene == null:
		errors.append("glb failed to load as PackedScene: %s" % glb_path)
		return result
	var instance: Node = packed_scene.instantiate()
	if instance == null:
		errors.append("glb failed to instantiate: %s" % glb_path)
		return result

	var bones: Array = result["bones"]
	var clips: Array = result["clips"]
	var triangles := 0
	var mesh_instance_count := 0
	var found_vertex := false
	var min_point := Vector3(1.0e30, 1.0e30, 1.0e30)
	var max_point := Vector3(-1.0e30, -1.0e30, -1.0e30)
	var stack: Array[Dictionary] = [{"node": instance, "transform": Transform3D.IDENTITY}]
	while not stack.is_empty():
		var entry: Dictionary = stack.pop_back()
		var node: Node = entry["node"]
		var node_transform: Transform3D = entry["transform"]
		if node is Node3D:
			node_transform = node_transform * (node as Node3D).transform
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.mesh != null:
				mesh_instance_count += 1
				var measured := _measure_mesh(
					mesh_instance.mesh, node_transform, min_point, max_point
				)
				triangles += int(measured["triangles"])
				if bool(measured["found_vertex"]):
					found_vertex = true
					min_point = measured["min_point"]
					max_point = measured["max_point"]
		if node is Skeleton3D:
			result["has_skeleton"] = true
			var skeleton := node as Skeleton3D
			for bone_index in range(skeleton.get_bone_count()):
				bones.append(str(skeleton.get_bone_name(bone_index)))
		if node is AnimationPlayer:
			result["has_animation_player"] = true
			var player := node as AnimationPlayer
			for anim_name in player.get_animation_list():
				var animation := player.get_animation(anim_name)
				if animation == null:
					continue
				(
					clips
					. append(
						{
							"name": str(anim_name),
							"length": animation.length,
							"loop_mode": int(animation.loop_mode),
							"track_count": animation.get_track_count(),
						}
					)
				)
		for child in node.get_children():
			stack.append({"node": child, "transform": node_transform})
	instance.free()

	result["triangles"] = triangles
	result["mesh_instance_count"] = mesh_instance_count
	if not found_vertex:
		errors.append("glb has no mesh vertices: %s" % glb_path)
		return result
	result["size_m"] = max_point - min_point
	result["ok"] = true
	return result


static func _measure_mesh(
	mesh: Mesh, transform: Transform3D, min_point: Vector3, max_point: Vector3
) -> Dictionary:
	## Fold one mesh's vertices (transformed) into the running AABB bounds.
	var triangles := 0
	var found_vertex := false
	for surface in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface)
		if arrays.is_empty():
			continue
		var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		if vertices == null or vertices.is_empty():
			continue
		found_vertex = true
		var indices: PackedInt32Array = []
		if arrays.size() > Mesh.ARRAY_INDEX:
			indices = arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		if indices != null and not indices.is_empty():
			triangles += indices.size() / 3
		else:
			triangles += vertices.size() / 3
		for vertex in vertices:
			var world_vertex: Vector3 = transform * vertex
			min_point = min_point.min(world_vertex)
			max_point = max_point.max(world_vertex)
	return {
		"triangles": triangles,
		"found_vertex": found_vertex,
		"min_point": min_point,
		"max_point": max_point,
	}


static func verify_manifest_data(data: Dictionary, manifest_label: String) -> Dictionary:
	## Verify decoded manifest data. Returns {"ok", "errors", "checked"}.
	var errors: Array[String] = []
	var checked := 0
	var assets_value = data.get("assets")
	if assets_value == null:
		errors.append("%s: missing 'assets' array" % manifest_label)
		return {"ok": false, "errors": errors, "checked": checked}
	if not (assets_value is Array):
		errors.append("%s: 'assets' is not an array" % manifest_label)
		return {"ok": false, "errors": errors, "checked": checked}
	var assets: Array = assets_value
	if assets.is_empty():
		errors.append("%s: 'assets' array is empty" % manifest_label)
		return {"ok": false, "errors": errors, "checked": checked}

	var seen_ids: Dictionary = {}
	for entry_value in assets:
		if not (entry_value is Dictionary):
			errors.append("%s: asset entry is not an object" % manifest_label)
			continue
		var entry: Dictionary = entry_value
		var asset_id := str(entry.get("asset_id", "")).strip_edges()
		var prefix := "%s asset '%s'" % [manifest_label, asset_id]
		if asset_id.is_empty():
			errors.append("%s: asset entry missing 'asset_id'" % manifest_label)
			continue
		if seen_ids.has(asset_id):
			errors.append("%s: duplicate asset_id" % prefix)
			continue
		seen_ids[asset_id] = true
		if str(entry.get("credit_line", "")).strip_edges().is_empty():
			errors.append("%s: credit_line is empty or missing" % prefix)
		var glb_path := str(entry.get("glb_path", "")).strip_edges()
		if glb_path.is_empty() or not FileAccess.file_exists(glb_path):
			errors.append("%s: glb_path does not resolve to a file: '%s'" % [prefix, glb_path])
			continue
		var expected_url := SOURCE_URL_TEMPLATE % asset_id
		if str(entry.get("source_url", "")).strip_edges() != expected_url:
			errors.append(
				(
					"%s: source_url '%s' does not resolve from asset_id (expected '%s')"
					% [prefix, str(entry.get("source_url", "")), expected_url]
				)
			)
		var size_value = entry.get("measured_size_m")
		if not (size_value is Dictionary):
			errors.append("%s: measured_size_m missing or not an object" % prefix)
			continue
		var triangles_value = entry.get("triangles")
		if triangles_value == null:
			errors.append("%s: triangles missing" % prefix)
			continue
		var measured := measure_glb(glb_path)
		if not bool(measured["ok"]):
			var measure_errors: Array = measured["errors"]
			for measure_error in measure_errors:
				errors.append("%s: %s" % [prefix, str(measure_error)])
			continue
		checked += 1
		var manifest_size: Dictionary = size_value
		var actual_size: Vector3 = measured["size_m"]
		var actual_axes: Dictionary = {"x": actual_size.x, "y": actual_size.y, "z": actual_size.z}
		for axis in ["x", "y", "z"]:
			if not manifest_size.has(axis):
				errors.append("%s: measured_size_m.%s missing" % [prefix, axis])
				continue
			var expected_value := float(manifest_size[axis])
			var actual_value := float(actual_axes[axis])
			if absf(actual_value - expected_value) > SIZE_TOLERANCE_M:
				errors.append(
					(
						(
							"%s: measured_size_m.%s %.3f differs from measured %.3f "
							% [prefix, axis, expected_value, actual_value]
						)
						+ "by more than %.3f m" % SIZE_TOLERANCE_M
					)
				)
		var manifest_triangles := int(round(float(triangles_value)))
		var actual_triangles := int(measured["triangles"])
		if manifest_triangles != actual_triangles:
			errors.append(
				(
					"%s: triangles %d differs from measured %d"
					% [prefix, manifest_triangles, actual_triangles]
				)
			)
	return {"ok": errors.is_empty(), "errors": errors, "checked": checked}


static func verify_manifest_file(manifest_path: String) -> Dictionary:
	## Load one manifest JSON file and verify its decoded data.
	var errors: Array[String] = []
	if not FileAccess.file_exists(manifest_path):
		errors.append("%s: manifest file not found" % manifest_path)
		return {"ok": false, "errors": errors, "checked": 0}
	var file := FileAccess.open(manifest_path, FileAccess.READ)
	if file == null:
		errors.append("%s: manifest file could not be opened" % manifest_path)
		return {"ok": false, "errors": errors, "checked": 0}
	var json := JSON.new()
	var parse_error := json.parse(file.get_as_text())
	file.close()
	if parse_error != OK:
		errors.append("%s: manifest is not valid JSON (error %d)" % [manifest_path, parse_error])
		return {"ok": false, "errors": errors, "checked": 0}
	var parsed = json.data
	if not (parsed is Dictionary):
		errors.append("%s: manifest is not a JSON object" % manifest_path)
		return {"ok": false, "errors": errors, "checked": 0}
	return verify_manifest_data(parsed, manifest_path)


func _init() -> void:
	var all_ok := true
	var total_checked := 0
	for manifest_path in MANIFEST_PATHS:
		var result := verify_manifest_file(manifest_path)
		total_checked += int(result.get("checked", 0))
		if bool(result.get("ok", false)):
			print(
				(
					"manifest_verify: OK %s (%d assets)"
					% [manifest_path, int(result.get("checked", 0))]
				)
			)
		else:
			all_ok = false
			var errors: Array = result.get("errors", [])
			for error_text in errors:
				printerr("manifest_verify: FAIL %s" % str(error_text))
	if all_ok:
		print("manifest_verify: PASS (%d assets checked)" % total_checked)
		quit(0)
	else:
		printerr("manifest_verify: FAIL")
		quit(1)
