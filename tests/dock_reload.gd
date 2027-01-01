@tool
extends EditorScript

# Run from the Godot script editor. Only the temporary dock is modified.
func _run():
	var scroll = ScrollContainer.new()
	var model = preload("res://addons/mesh_sketch/modeler.gd").new()
	scroll.add_child(model)
	scroll.add_child(model.bar)
	model.setup()
	model._place(2)
	model.fields.sides.value = 17

	# A live v1.0.0 dock has the original labels and separate slider rows.
	model.geometry_label = null
	model.selection_label = null
	for row in model.modifiers.get_children():
		row.reparent(model, false)
	model.modifiers.free()
	model.modifiers = null
	model.refresh()
	assert(model.edit_kind == "Cylinder" and model.fields.sides.value == 17)
	assert(not model.geometry_label.visible and not model.amount.get_parent().visible)
	model.set_mode(3)
	assert(model.geometry_label.visible and model.selection_label.visible)
	assert(model.amount.get_parent().visible)
	model.set_mode(0)
	assert(not model.selection_label.visible)
	# Custom scenes use their own Inspector, including when placed repeatedly.
	model.surface = Node3D.new()
	scroll.add_child(model.surface)
	model._pick_scene("res://beacon.tscn")
	assert(model.placing and model.edit_kind == "Custom" and model.asset_row.visible)
	var instance = model.asset.edited_resource.instantiate()
	assert(instance.scene_file_path == "res://beacon.tscn")
	assert(not model.is_local_shape(instance))
	instance.free()
	scroll.free()
	print("PASS dock reload and mode changes")
