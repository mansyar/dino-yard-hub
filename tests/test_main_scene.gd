extends GdToolsTest


func test_main_scene_instantiates_with_node3d_root_and_label3d_child() -> void:
	var packed_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	assert_not_null(packed_scene, "scenes/main.tscn should load")
	if packed_scene == null:
		return
	var instance: Node = packed_scene.instantiate()
	assert_not_null(instance, "main scene should instantiate")
	if instance == null:
		return
	assert_true(instance is Node3D, "main scene root should be a Node3D")
	var label: Node = instance.get_node_or_null("Label3D")
	assert_not_null(label, "main scene should have a Label3D child")
	assert_true(label is Label3D, "Label3D child should be a Label3D")
	instance.free()
