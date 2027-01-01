@tool
extends VBoxContainer

signal picked(scene: PackedScene, title: String)
const FILE := "res://mesh_sketch.cfg"

var config := ConfigFile.new()
var rows := VBoxContainer.new()
var dialog := ConfirmationDialog.new()
var scene := EditorResourcePicker.new()
var icon := EditorResourcePicker.new()
var title := LineEdit.new()
var comment := TextEdit.new()
var error := Label.new()
var remove: Button
var editing := ""


func setup() -> void:
	var add := Button.new()
	add.text = "+ Scene Button"
	add.tooltip_text = "Add your own 3D scene to Maps."
	add.pressed.connect(_edit.bind(""))
	add_child(add)
	add_child(rows)
	add_child(dialog)
	dialog.dialog_hide_on_ok = false
	dialog.confirmed.connect(_save)
	var fields := VBoxContainer.new()
	dialog.add_child(fields)
	scene.base_type = "PackedScene"
	icon.base_type = "Texture2D"
	comment.custom_minimum_size.y = 68 * EditorInterface.get_editor_scale()
	comment.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	for pair in [["3D scene", scene], ["Button name", title], ["Icon  ·  optional", icon], ["Comment  ·  shown on hover", comment]]:
		var label := Label.new()
		label.text = pair[0]
		fields.add_child(label)
		fields.add_child(pair[1])
	error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error.add_theme_color_override("font_color", Color.SALMON)
	fields.add_child(error)
	scene.resource_changed.connect(func(res):
		if res and title.text.strip_edges().is_empty():
			title.text = res.resource_path.get_file().get_basename().capitalize())
	remove = dialog.add_button("Remove button", true, "remove")
	dialog.custom_action.connect(func(_action): _write({}))
	if FileAccess.file_exists(FILE) and config.load(FILE) != OK:
		add.disabled = true
		add.text = "Cannot read mesh_sketch.cfg"
		return
	_refresh()


func _resource(key: String, field: String) -> Resource:
	var path: String = config.get_value(key, field, "") if key else ""
	return load(path) if path and ResourceLoader.exists(path) else null


func _refresh() -> void:
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()
	for key in config.get_sections():
		var row := HBoxContainer.new()
		rows.add_child(row)
		var button := Button.new()
		button.text = config.get_value(key, "title", "Scene")
		button.tooltip_text = config.get_value(key, "comment", "")
		button.icon = _resource(key, "icon") as Texture2D
		if not button.icon:
			button.icon = get_theme_icon(config.get_value(key, "symbol", "PackedScene"), "EditorIcons")
		button.add_theme_constant_override("icon_max_width", roundi(20 * EditorInterface.get_editor_scale()))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(button)
		button.pressed.connect(func():
			var source := _resource(key, "scene") as PackedScene
			if source:
				picked.emit(source, button.text)
			else:
				_edit(key)
				error.text = "Scene missing. Choose a new file.")
		var edit := Button.new()
		edit.icon = get_theme_icon("Edit", "EditorIcons")
		edit.tooltip_text = "Edit or remove " + button.text
		edit.pressed.connect(_edit.bind(key))
		row.add_child(edit)


func _edit(key: String) -> void:
	editing = key
	dialog.title = "Edit Scene Button" if key else "New Scene Button"
	dialog.ok_button_text = "Save" if key else "Add"
	remove.visible = not key.is_empty()
	scene.edited_resource = _resource(key, "scene")
	icon.edited_resource = _resource(key, "icon")
	title.text = config.get_value(key, "title", "") if key else ""
	comment.text = config.get_value(key, "comment", "") if key else ""
	error.text = ""
	dialog.popup_centered_clamped(Vector2i(430, 355) * EditorInterface.get_editor_scale())


func _save() -> void:
	var source := scene.edited_resource as PackedScene
	if not source or not source.can_instantiate() or source.is_built_in() or not source.resource_path.begins_with("res://"):
		error.text = "Choose a saved 3D scene."
		return
	var state := source.get_state()
	while state.get_node_instance(0):
		state = state.get_node_instance(0).get_state()
	if not ClassDB.is_parent_class(state.get_node_type(0), "Node3D"):
		error.text = "The scene root must be a Node3D."
		return
	if title.text.strip_edges().is_empty():
		error.text = "Enter a button name."
		return
	var data := {"scene": ResourceUID.path_to_uid(source.resource_path), "title": title.text.strip_edges(), "comment": comment.text.strip_edges()}
	if icon.edited_resource:
		if icon.edited_resource.is_built_in() or not icon.edited_resource.resource_path.begins_with("res://"):
			error.text = "Save the icon as a project texture first."
			return
		data.icon = ResourceUID.path_to_uid(icon.edited_resource.resource_path)
	_write(data)


func _write(data: Dictionary) -> void:
	var previous := config.encode_to_text()
	var key := editing if editing else str(ResourceUID.create_id())
	if data.is_empty():
		config.erase_section(key)
	else:
		if editing and not data.has("icon"):
			config.set_value(key, "icon", null)
		for field in data:
			config.set_value(key, field, data[field])
	if config.save(FILE) != OK:
		config.clear()
		config.parse(previous)
		error.text = "Cannot save " + FILE
		return
	dialog.hide()
	_refresh()
