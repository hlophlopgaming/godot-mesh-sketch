@tool
extends EditorPlugin

var model = preload("modeler.gd").new()
var shape_inspector = preload("shape_inspector.gd").new()
var dock := EditorDock.new()
var toolbar := Button.new()
var notice := Label.new()


func _enter_tree() -> void:
	toolbar.text = "MeshSketch"
	toolbar.icon = EditorInterface.get_base_control().get_theme_icon("CSGBox3D", "EditorIcons")
	toolbar.pressed.connect(dock.make_visible)
	add_control_to_container(CONTAINER_SPATIAL_EDITOR_MENU, toolbar)
	dock.title = toolbar.text
	dock.layout_key = "MeshSketch"
	dock.default_slot = EditorDock.DOCK_SLOT_RIGHT_UL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock.add_child(scroll)
	notice.text = "Open a scene with a Node3D root."
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(notice)
	model.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(model)
	model.setup()
	shape_inspector.model = model
	add_inspector_plugin(shape_inspector)
	model.changed.connect(update_overlays)
	var viewport := EditorInterface.get_editor_viewport_3d(0).get_parent()
	viewport.add_child(model.bar)
	model.bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	model.bar.offset_top = 12
	model.bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	EditorInterface.get_selection().selection_changed.connect(model.choose_from_tree)
	get_undo_redo().version_changed.connect(model.sync)
	add_dock(dock)
	dock.visibility_changed.connect(_visibility)
	scene_changed.connect(_bind)
	set_input_event_forwarding_always_enabled()
	set_force_draw_over_forwarding_enabled()
	_bind(EditorInterface.get_edited_scene_root())


func _bind(root: Node) -> void:
	model.reset()
	model.surface = root as Node3D
	model.visible = is_instance_valid(model.surface)
	notice.visible = not model.visible
	_visibility()


func _visibility() -> void:
	model.bar.visible = dock.is_visible_in_tree() and model.visible
	if not model.bar.visible:
		model._cancel_preview()
	update_overlays()


func _forward_3d_gui_input(camera: Camera3D, event: InputEvent) -> int:
	if not model.bar.visible:
		return AFTER_GUI_INPUT_PASS
	var taken: bool = model.input3d(camera, event)
	update_overlays()
	return AFTER_GUI_INPUT_STOP if taken else AFTER_GUI_INPUT_PASS


func _forward_3d_force_draw_over_viewport(canvas: Control) -> void:
	if model.bar.visible:
		model.draw_preview(canvas)


func _exit_tree() -> void:
	if is_instance_valid(shape_inspector):
		remove_inspector_plugin(shape_inspector)
	model._cancel_preview()
	model.bar.queue_free()
	remove_control_from_container(CONTAINER_SPATIAL_EDITOR_MENU, toolbar)
	toolbar.queue_free()
	remove_dock(dock)
	dock.queue_free()
