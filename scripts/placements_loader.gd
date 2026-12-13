class_name PlacementsLoader
extends Node3D

## Spawns a placements JSON (three.js y-up metres) as GLB instances under an
## identity three.js y-up -> Godot y-up mapping: position metres and yaw
## degrees are copied verbatim, so correctness is measured by tests rather
## than assumed. A placement whose GLB cannot be loaded records a failure,
## emits placement_failed, and spawns nothing (never a silent null child).

signal placement_failed(asset_id: String, glb_path: String)

var failures: Array = []


func load_placements(placements_path: String) -> int:
	## Parse placements_path and spawn every entry as a child of this node.
	## Returns the spawned count, or -1 (recording the failure) when the file
	## is missing, unparseable, not an object, or has no placements array.
	if not FileAccess.file_exists(placements_path):
		return _record_load_failure(placements_path, "placements file not found")
	var file := FileAccess.open(placements_path, FileAccess.READ)
	if file == null:
		return _record_load_failure(placements_path, "placements file could not be opened")
	var json := JSON.new()
	var parse_error := json.parse(file.get_as_text())
	file.close()
	if parse_error != OK:
		return _record_load_failure(placements_path, "placements file is not valid JSON")
	var data = json.data
	if not (data is Dictionary):
		return _record_load_failure(placements_path, "placements file is not a JSON object")
	var placements = (data as Dictionary).get("placements")
	if not (placements is Array):
		return _record_load_failure(placements_path, "placements array is missing")
	var spawned := 0
	for entry_value in placements:
		if not (entry_value is Dictionary):
			printerr(
				"PlacementsLoader: skipping non-object placement entry: %s" % [str(entry_value)]
			)
			failures.append(
				{"asset_id": "", "glb_path": "", "reason": "non-object placement entry"}
			)
			placement_failed.emit("", "")
			continue
		if spawn_entry(entry_value) != null:
			spawned += 1
	return spawned


func spawn_entry(entry: Dictionary) -> Node3D:
	## Load entry.glb, place the instance identity-mapped at entry.position
	## with entry.rotation_y_deg yaw and entry.scale (default 1.0), add it as
	## a child, and return it. On a missing or unloadable GLB, record the
	## failure, emit placement_failed, and return null without spawning.
	var asset_id := str(entry.get("asset_id", ""))
	var glb_path := str(entry.get("glb", ""))
	# ResourceLoader, not FileAccess: imported GLBs have no raw file inside
	# an exported PCK, so FileAccess.file_exists is false there while
	# load() still works. The load() null check below stays the real gate.
	if glb_path.is_empty() or not ResourceLoader.exists(glb_path):
		return _record_placement_failure(asset_id, glb_path)
	var packed_scene := load(glb_path) as PackedScene
	if packed_scene == null:
		return _record_placement_failure(asset_id, glb_path)
	var position = entry.get("position", [0.0, 0.0, 0.0])
	if not _is_valid_position(position):
		return _record_placement_failure(asset_id, glb_path)
	var instance := packed_scene.instantiate() as Node3D
	if instance == null:
		return _record_placement_failure(asset_id, glb_path)
	apply_vertex_color_materials(instance)
	instance.position = Vector3(float(position[0]), float(position[1]), float(position[2]))
	instance.rotation.y = deg_to_rad(float(entry.get("rotation_y_deg", 0.0)))
	instance.scale = Vector3.ONE * float(entry.get("scale", 1.0))
	add_child(instance)
	return instance


static func apply_vertex_color_materials(root: Node) -> void:
	## Enable vertex_color_use_as_albedo on every StandardMaterial3D surface
	## under root: Polyfork GLBs carry their colour as vertex colors, which
	## the Godot importer does not map to albedo by default (models otherwise
	## render white/gray). Imported materials are shared resources; the flag
	## is set in place and never saved back, so the change is process-local.
	var instances: Array = []
	if root is MeshInstance3D:
		instances.append(root)
	instances.append_array(root.find_children("*", "MeshInstance3D", true, false))
	for node in instances:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(surface)
			if material is StandardMaterial3D:
				(material as StandardMaterial3D).vertex_color_use_as_albedo = true


func _is_valid_position(position) -> bool:
	if not (position is Array):
		return false
	var values: Array = position
	if values.size() < 3:
		return false
	return _is_number(values[0]) and _is_number(values[1]) and _is_number(values[2])


func _is_number(value) -> bool:
	return value is int or value is float


func _record_placement_failure(asset_id: String, glb_path: String) -> Node3D:
	# printerr, not push_error: gd-tools escalates any engine ERROR line to a
	# run failure, so the required headless negative cases must surface their
	# clear error via stderr plus the failures record and signal instead.
	printerr("PlacementsLoader: failed to load placement '%s' from '%s'" % [asset_id, glb_path])
	failures.append({"asset_id": asset_id, "glb_path": glb_path})
	placement_failed.emit(asset_id, glb_path)
	return null


func _record_load_failure(placements_path: String, reason: String) -> int:
	printerr("PlacementsLoader: %s: %s" % [reason, placements_path])
	failures.append({"asset_id": "", "glb_path": placements_path})
	return -1
