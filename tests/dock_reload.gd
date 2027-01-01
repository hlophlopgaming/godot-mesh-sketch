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
	scroll.free()
	print("PASS dock reload and mode changes")
