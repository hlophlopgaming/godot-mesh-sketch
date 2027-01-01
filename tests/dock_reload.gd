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

	var panel = preload("res://addons/mesh_sketch/scene_buttons.gd").new()
	panel.setup()
	panel.config.clear()
	panel.config.set_value("beacon", "title", "Checkpoint")
	panel.config.set_value("beacon", "scene", "uid://dbno3ot05khun")
	panel.config.set_value("beacon", "icon", "res://beacon.svg")
	panel.config.set_value("beacon", "comment", "Mark the next checkpoint.")
	panel._refresh()
	var button = panel.rows.get_child(0).get_child(0)
	assert(button.icon == load("res://beacon.svg"))
	assert(button.tooltip_text == "Mark the next checkpoint.")
	var result = []
	panel.picked.connect(func(scene, title): result.append([scene, title]))
	button.pressed.emit()
	assert(result == [[load("res://beacon.tscn"), "Checkpoint"]])
	panel.free()
	print("PASS Maps scene button, icon, comment and scene selection")
