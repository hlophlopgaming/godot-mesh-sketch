@tool
extends EditorPlugin

var model := preload("res://addons/mesh_sketch/modeler.gd").new()
var tabs := TabBar.new()
var shape_inspector = preload("res://addons/mesh_sketch/shape_inspector.gd").new()
var dock := EditorDock.new()
var builder := preload("res://addons/mesh_sketch/builder.gd").new()
var toolbar := Button.new()
var notice := Label.new()


func _enter_tree() -> void:
	toolbar.text = "MeshSketch"
	toolbar.icon = EditorInterface.get_base_control().get_theme_icon("CSGBox3D", "EditorIcons")
	toolbar.pressed.connect(_open_palette)
	add_tool_menu_item(toolbar.text, _open_palette)
	add_control_to_container(CONTAINER_SPATIAL_EDITOR_MENU, toolbar)
	dock.title = "MeshSketch"
	dock.layout_key = "MeshSketch"
	dock.default_slot = EditorDock.DOCK_SLOT_RIGHT_UL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	dock.add_child(column)
	tabs.add_tab("MeshSketch")
	tabs.add_tab("Maps")
	tabs.tab_changed.connect(_switch)
	column.add_child(tabs)
	notice.text = "Open a scene with a Node3D root."
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(notice)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	builder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	model.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(model)
	model.setup()
	shape_inspector.model = model
	add_inspector_plugin(shape_inspector)
	EditorInterface.get_selection().selection_changed.connect(model.choose_from_tree)
	model.changed.connect(update_overlays)
	var viewport := EditorInterface.get_editor_viewport_3d(0).get_parent()
	viewport.add_child(model.bar)
	model.bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	model.bar.offset_top = 12
	model.bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	model.bar.hide()
	get_undo_redo().version_changed.connect(model.sync)
	scroll.add_child(builder)
	builder.setup()
	builder.place_scene.connect(func(source, at):
		builder.choose(builder.SELECT)
		var error = model._insert_asset(at, source)
		if error:
			builder.hint.text = error)
	builder.hide()
	add_dock(dock)
	dock.visibility_changed.connect(_visibility)
	builder.tool_changed.connect(update_overlays)
	scene_changed.connect(_bind)
	set_input_event_forwarding_always_enabled()
	set_force_draw_over_forwarding_enabled()
	_bind(EditorInterface.get_edited_scene_root())


func _switch(index: int) -> void:
	if builder.mode == builder.SCENE:
		builder.choose(builder.SELECT)
	else:
		builder.cancel()
	model.reset()
	model.visible = index == 0 and is_instance_valid(model.surface)
	builder.visible = index == 1 and is_instance_valid(builder.surface)
	notice.visible = not builder.visible and not model.visible
	model.bar.visible = model.visible and dock.is_visible_in_tree()
	update_overlays()


func _exit_tree() -> void:
	if is_instance_valid(shape_inspector):
		remove_inspector_plugin(shape_inspector)
	model._cancel_preview()
	model.bar.queue_free()
	builder.cancel()
	remove_control_from_container(CONTAINER_SPATIAL_EDITOR_MENU, toolbar)
	remove_tool_menu_item(toolbar.text)
	toolbar.queue_free()
	remove_dock(dock)
	dock.queue_free()


func _open_palette() -> void:
	EditorInterface.set_main_screen_editor("3D")
	dock.make_visible()


func _bind(scene: Node) -> void:
	model.surface = scene as Node3D
	builder.surface = model.surface
	builder.choose(builder.SELECT)
	_switch(tabs.current_tab)


func _visibility() -> void:
	model.bar.visible = dock.is_visible_in_tree() and model.visible
	if not dock.is_visible_in_tree():
		builder.cancel()
		update_overlays()


func _forward_3d_gui_input(camera: Camera3D, event: InputEvent) -> int:
	if not dock.is_visible_in_tree() or not (model.visible or builder.visible):
		return AFTER_GUI_INPUT_PASS
	var taken: bool = model.input3d(camera, event) if model.visible else builder.input3d(camera, event)
	update_overlays()
	return AFTER_GUI_INPUT_STOP if taken else AFTER_GUI_INPUT_PASS


func _forward_3d_force_draw_over_viewport(canvas: Control) -> void:
	if dock.is_visible_in_tree() and (model.visible or builder.visible):
		if model.visible:
			model.draw_preview(canvas)
		else:
			builder.draw_preview(canvas)
