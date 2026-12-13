extends GdToolsTest

## Headless probe of every GLB under assets/polyfork: measures merged AABB
## size and triangle count per asset, lists T. rex skeleton bones and
## animation clips, records the walk-cycle decision, and writes the results
## to conductor/tracks/20261212-retire-asset-risk/verification/probe-assets.json.

const ManifestVerify := preload("res://tools/manifest_verify.gd")

const KIT_DIRS: Dictionary = {
	"tyrannosaurus-rex": "res://assets/polyfork/tyrannosaurus-rex",
	"prehistoric-valley": "res://assets/polyfork/prehistoric-valley",
	"baby-dinosaurs": "res://assets/polyfork/baby-dinosaurs",
}
const EXPECTED_COUNTS: Dictionary = {
	"tyrannosaurus-rex": 1,
	"prehistoric-valley": 22,
	"baby-dinosaurs": 3,
}
const ASSET_ID_OVERRIDES: Dictionary = {
	"tyrannosaurus-rex": "tyrannosaurus-rex-adf79f",
}
const VERIFICATION_DIR := "conductor/tracks/20261212-retire-asset-risk/verification"
const PROBE_OUTPUT_PATH := VERIFICATION_DIR + "/probe-assets.json"
const TREX_CATALOGUE_SIZE_M: Dictionary = {"x": 2.2, "y": 4.5, "z": 7.67}
const TREX_CATALOGUE_TRIANGLES := 2890


func test_probe_all_glbs_writes_probe_json() -> void:
	var probe: Dictionary = {
		"schema": 1,
		"generated_by": "tests/test_asset_probe.gd",
		"kits": {},
	}
	var trex_entry: Dictionary = {}
	for kit_name in _sorted_keys(KIT_DIRS):
		var entries := _probe_kit(kit_name)
		probe["kits"][kit_name] = entries
		probe["kits"][kit_name + "_count"] = entries.size()
		if kit_name == "tyrannosaurus-rex" and not entries.is_empty():
			trex_entry = entries[0]
	assert_false(trex_entry.is_empty(), "T. rex probe entry must exist")
	probe["trex"] = _trex_summary(trex_entry)
	var decision := _walk_cycle_decision(trex_entry)
	probe["walk_cycle_decision"] = decision
	var output_path := ProjectSettings.globalize_path("res://" + PROBE_OUTPUT_PATH)
	var output_dir := output_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(output_dir) != OK:
		fail("could not create probe output directory: %s" % output_dir)
		return
	var file := FileAccess.open(output_path, FileAccess.WRITE)
	assert_not_null(file, "probe output must open for writing: %s" % output_path)
	if file == null:
		return
	file.store_string(JSON.stringify(probe, "\t") + "\n")
	file.close()


func _probe_kit(kit_name: String) -> Array:
	var entries: Array = []
	var dir_path: String = KIT_DIRS[kit_name]
	var filenames := _list_glb_files(dir_path)
	assert_eq(
		filenames.size(), int(EXPECTED_COUNTS.get(kit_name, -1)), "%s GLB count on disk" % kit_name
	)
	for filename in filenames:
		var glb_path := dir_path + "/" + filename
		var measured := ManifestVerify.measure_glb(glb_path)
		assert_true(bool(measured["ok"]), "measure %s: %s" % [glb_path, str(measured["errors"])])
		if not bool(measured["ok"]):
			continue
		var stem := filename.get_basename()
		var asset_id := str(ASSET_ID_OVERRIDES.get(stem, stem))
		var size_m: Vector3 = measured["size_m"]
		assert_gt(int(measured["triangles"]), 0, "%s triangles" % glb_path)
		assert_gt(size_m.x, 0.0, "%s size x" % glb_path)
		assert_gt(size_m.y, 0.0, "%s size y" % glb_path)
		assert_gt(size_m.z, 0.0, "%s size z" % glb_path)
		(
			entries
			. append(
				{
					"asset_id": asset_id,
					"title": _title_from_id(asset_id),
					"glb_path": glb_path,
					"source_url": "https://polyfork.dev/cdn/%s.glb" % asset_id,
					"measured_size_m": _rounded_size(size_m),
					"triangles": int(measured["triangles"]),
					"mesh_instance_count": int(measured["mesh_instance_count"]),
					"bones": measured["bones"],
					"clips": measured["clips"],
					"rig_notes": _rig_notes(measured),
				}
			)
		)
	return entries


func _trex_summary(trex_entry: Dictionary) -> Dictionary:
	if trex_entry.is_empty():
		return {}
	var size_m: Dictionary = trex_entry["measured_size_m"]
	var deltas: Dictionary = {}
	for axis in ["x", "y", "z"]:
		var measured_value := float(size_m.get(axis, 0.0))
		var catalogue_value := float(TREX_CATALOGUE_SIZE_M[axis])
		deltas[axis] = snappedf(measured_value - catalogue_value, 0.001)
	var within_tolerance := true
	for axis in ["x", "y", "z"]:
		if absf(float(deltas[axis])) > 0.1:
			within_tolerance = false
	var triangles_match := int(trex_entry["triangles"]) == TREX_CATALOGUE_TRIANGLES
	var verdict := "corrected"
	if within_tolerance and triangles_match:
		verdict = "confirmed"
	return {
		"asset_id": str(trex_entry["asset_id"]),
		"measured_size_m": size_m,
		"catalogue_size_m": TREX_CATALOGUE_SIZE_M,
		"size_delta_m": deltas,
		"measured_triangles": int(trex_entry["triangles"]),
		"catalogue_triangles": TREX_CATALOGUE_TRIANGLES,
		"catalogue_verdict": verdict,
		"catalogue_reason":
		(
			"post-import measured AABB is the source of truth; catalogue deltas "
			+ "recorded per axis in size_delta_m"
		),
		"bones": trex_entry["bones"],
		"clips": trex_entry["clips"],
		"rig_notes": str(trex_entry["rig_notes"]),
	}


func _walk_cycle_decision(trex_entry: Dictionary) -> String:
	var clips: Array = trex_entry.get("clips", [])
	for clip_value in clips:
		var clip: Dictionary = clip_value
		var clip_name := str(clip.get("name", ""))
		if clip_name.to_lower().contains("walk"):
			return (
				(
					"usable walk clip: '%s' (length %.3fs) "
					% [clip_name, float(clip.get("length", 0.0))]
				)
				+ "-> wire AnimationPlayer playback in Phase 3"
			)
	return "no usable clip -> procedural fallback in Phase 3"


func _list_glb_files(dir_path: String) -> Array[String]:
	var filenames: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	assert_not_null(dir, "kit directory must open: %s" % dir_path)
	if dir == null:
		return filenames
	dir.list_dir_begin()
	var filename := dir.get_next()
	while not filename.is_empty():
		if filename.ends_with(".glb"):
			filenames.append(filename)
		filename = dir.get_next()
	dir.list_dir_end()
	filenames.sort()
	return filenames


func _sorted_keys(values: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for key in values.keys():
		keys.append(str(key))
	keys.sort()
	return keys


func _rounded_size(size_m: Vector3) -> Dictionary:
	return {
		"x": snappedf(size_m.x, 0.001),
		"y": snappedf(size_m.y, 0.001),
		"z": snappedf(size_m.z, 0.001),
	}


func _title_from_id(asset_id: String) -> String:
	var parts := asset_id.split("-")
	if parts.size() > 1:
		var last := parts[parts.size() - 1]
		var hex_regex := RegEx.new()
		hex_regex.compile("^[0-9a-f]{6}$")
		if hex_regex.search(last) != null:
			parts.remove_at(parts.size() - 1)
	var title := ""
	for index in range(parts.size()):
		if index > 0:
			title += " "
		title += parts[index].capitalize()
	return title


func _rig_notes(measured: Dictionary) -> String:
	var bones: Array = measured["bones"]
	var clips: Array = measured["clips"]
	if bones.is_empty() and clips.is_empty():
		return "static mesh; no skeleton, no animation clips"
	var notes := ""
	if not bones.is_empty():
		notes += "skeleton bones (%d): %s" % [bones.size(), ", ".join(bones)]
	if not clips.is_empty():
		if not notes.is_empty():
			notes += "; "
		var clip_summaries: Array[String] = []
		for clip_value in clips:
			var clip: Dictionary = clip_value
			var summary := (
				"%s (%.3fs"
				% [
					str(clip.get("name", "?")),
					float(clip.get("length", 0.0)),
				]
			)
			summary += (
				", loop_mode %d, %d tracks)"
				% [
					int(clip.get("loop_mode", -1)),
					int(clip.get("track_count", 0)),
				]
			)
			clip_summaries.append(summary)
		notes += "animations (%d): %s" % [clips.size(), "; ".join(clip_summaries)]
	return notes


func test_manifests_verify_clean() -> void:
	for manifest_path in ManifestVerify.MANIFEST_PATHS:
		var result: Dictionary = ManifestVerify.verify_manifest_file(manifest_path)
		assert_true(
			bool(result["ok"]), "%s must verify: %s" % [manifest_path, str(result["errors"])]
		)
		var expected_assets := 1
		if manifest_path.contains("prehistoric-valley"):
			expected_assets = 22
		elif manifest_path.contains("baby-dinosaurs"):
			expected_assets = 3
		assert_eq(
			int(result["checked"]), expected_assets, "%s verified asset count" % manifest_path
		)


func test_corrupted_manifest_fails_verify() -> void:
	var trex_manifest := "res://assets/polyfork/tyrannosaurus-rex/manifest.json"
	var file := FileAccess.open(trex_manifest, FileAccess.READ)
	assert_not_null(file, "T. rex manifest must open: %s" % trex_manifest)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	assert_true(parsed is Dictionary, "T. rex manifest must parse to an object: %s" % trex_manifest)
	if not (parsed is Dictionary):
		return
	var base_data: Dictionary = parsed

	var bad_size: Dictionary = base_data.duplicate(true)
	var bad_size_asset: Dictionary = bad_size["assets"][0]
	var bad_size_values: Dictionary = bad_size_asset["measured_size_m"]
	bad_size_values["x"] = float(bad_size_values["x"]) + 5.0
	var size_result: Dictionary = ManifestVerify.verify_manifest_data(bad_size, "corrupted-size")
	assert_false(
		bool(size_result["ok"]), "manifest with corrupted measured_size_m.x must fail the gate"
	)
	assert_gt((Array(size_result["errors"])).size(), 0, "corrupted-size failure must report errors")

	var bad_credit: Dictionary = base_data.duplicate(true)
	var bad_credit_asset: Dictionary = bad_credit["assets"][0]
	bad_credit_asset["credit_line"] = ""
	var credit_result: Dictionary = ManifestVerify.verify_manifest_data(
		bad_credit, "corrupted-credit"
	)
	assert_false(bool(credit_result["ok"]), "manifest with empty credit_line must fail the gate")
	assert_gt(
		(Array(credit_result["errors"])).size(), 0, "corrupted-credit failure must report errors"
	)


func test_verify_rejects_malformed_manifests() -> void:
	var cases: Array = [
		{},
		{"assets": "nope"},
		{"assets": []},
		{"assets": [42]},
		{"assets": [{"glb_path": "res://assets/polyfork/tyrannosaurus-rex/tyrannosaurus-rex.glb"}]},
	]
	for index in range(cases.size()):
		var data: Dictionary = cases[index]
		var result: Dictionary = ManifestVerify.verify_manifest_data(data, "malformed-%d" % index)
		assert_false(bool(result["ok"]), "malformed manifest case %d must fail" % index)
		assert_gt(
			(Array(result["errors"])).size(), 0, "malformed case %d must report errors" % index
		)


func test_verify_rejects_bad_asset_fields() -> void:
	var base_data := _trex_manifest_data()
	assert_false(base_data.is_empty(), "T. rex manifest data must load for field checks")
	if base_data.is_empty():
		return
	var mutations: Array[String] = [
		"duplicate-id",
		"missing-glb",
		"wrong-source-url",
		"missing-size",
		"missing-triangles",
		"wrong-triangles",
		"missing-size-axis",
	]
	for mutation in mutations:
		var data: Dictionary = base_data.duplicate(true)
		var assets: Array = data["assets"]
		var asset: Dictionary = assets[0]
		match mutation:
			"duplicate-id":
				assets.append(asset.duplicate(true))
			"missing-glb":
				asset["glb_path"] = "res://assets/polyfork/tyrannosaurus-rex/nope.glb"
			"wrong-source-url":
				asset["source_url"] = "https://example.invalid/nope.glb"
			"missing-size":
				asset.erase("measured_size_m")
			"missing-triangles":
				asset.erase("triangles")
			"wrong-triangles":
				asset["triangles"] = 9999
			"missing-size-axis":
				var size_values: Dictionary = asset["measured_size_m"]
				size_values.erase("y")
		var result: Dictionary = ManifestVerify.verify_manifest_data(
			data, "bad-field-%s" % mutation
		)
		assert_false(bool(result["ok"]), "mutation %s must fail the gate" % mutation)
		assert_gt((Array(result["errors"])).size(), 0, "mutation %s must report errors" % mutation)


func test_verify_manifest_file_missing_and_unparseable() -> void:
	var missing: Dictionary = ManifestVerify.verify_manifest_file(
		"res://assets/polyfork/does-not-exist.json"
	)
	assert_false(bool(missing["ok"]), "missing manifest file must fail")

	_write_user_file("user://bad_manifest.json", "{ not json")
	var unparseable: Dictionary = ManifestVerify.verify_manifest_file("user://bad_manifest.json")
	assert_false(bool(unparseable["ok"]), "unparseable manifest must fail")

	_write_user_file("user://array_manifest.json", "[]")
	var not_object: Dictionary = ManifestVerify.verify_manifest_file("user://array_manifest.json")
	assert_false(bool(not_object["ok"]), "non-object manifest must fail")


func test_measure_glb_missing_file() -> void:
	var result: Dictionary = ManifestVerify.measure_glb("res://assets/polyfork/nope.glb")
	assert_false(bool(result["ok"]), "measuring a missing glb must fail")
	assert_gt((Array(result["errors"])).size(), 0, "missing glb must report errors")


func _trex_manifest_data() -> Dictionary:
	var trex_manifest := "res://assets/polyfork/tyrannosaurus-rex/manifest.json"
	var file := FileAccess.open(trex_manifest, FileAccess.READ)
	assert_not_null(file, "T. rex manifest must open: %s" % trex_manifest)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	assert_true(parsed is Dictionary, "T. rex manifest must parse to an object")
	if not (parsed is Dictionary):
		return {}
	return parsed


func _write_user_file(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert_not_null(file, "temp manifest must open for writing: %s" % path)
	if file == null:
		return
	file.store_string(content)
	file.close()
