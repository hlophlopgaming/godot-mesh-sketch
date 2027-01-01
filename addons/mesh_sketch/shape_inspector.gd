@tool
extends EditorInspectorPlugin

var model


func _can_handle(object: Object) -> bool:
	return is_instance_valid(model) and model.is_local_shape(object)


func _parse_begin(object: Object) -> void:
	var panel = ShapePanel.new()
	panel.setup(model, object)
	add_custom_control(panel)


class ShapePanel:
	extends VBoxContainer
	var model
	var node: MeshInstance3D
	var inputs = {}
	var smooth = CheckBox.new()
	var title = Label.new()
	var warning = Label.new()
	var updating = false
	var dragging = false

	func setup(editor, shape):
		model = editor
		node = shape
		name = "MeshSketchShape"
		add_theme_constant_override("separation", 2)
		title.add_theme_color_override("font_color", model.ORANGE)
		add_child(title)
		for source in model.size_inputs + model.fields.values():
			var box = model._slider(
				self,
				SpinBox.new(),
				source.accessibility_name,
				source.value,
				source.min_value,
				source.max_value,
				source.step
			)
			box.suffix = source.suffix
			box.exp_edit = source.exp_edit
			var slider = box.get_parent().get_child(1)
			slider.drag_started.connect(func(): dragging = true)
			slider.drag_ended.connect(_finish)
			box.value_changed.connect(_change.bind(source))
			inputs[source] = box
		smooth.text = "Smooth"
		smooth.toggled.connect(_change.bind(model.smooth))
		add_child(smooth)
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.add_theme_color_override("font_color", Color("ffb66b"))
		add_child(warning)
		model.changed.connect(_sync)
		_sync()

	func _sync():
		if dragging or updating:
			return
		visible = is_instance_valid(model) and model.is_local_shape(node)
		if not visible:
			return
		updating = true
		var d = model.P.read(node)
		var spec = d.get("shape", {})
		var kind = spec.get("kind", "Mesh")
		var dimensions = spec.size if spec else model.S.bounds(d).size
		var params = spec.get("params", {})
		var keys = model.S.OPTIONS.get(kind, [])
		title.text = "MeshSketch   ·   " + kind
		for i in 3:
			var box = inputs[model.size_inputs[i]]
			box.get_parent().visible = dimensions[i] > 0.00001
			box.value = dimensions[i]
		for key in model.fields:
			var box = inputs[model.fields[key]]
			box.get_parent().visible = key in keys
			if key in keys:
				box.value = params.get(key, model.field_default(kind, key))
		smooth.visible = "smooth" in keys
		smooth.set_pressed_no_signal(params.get("smooth", kind in ["Sphere", "Torus"]))
		warning.visible = model.target == node and model.shape_notice.visible
		warning.text = model.shape_notice.text
		updating = false

	func _change(value, source):
		if updating or not is_instance_valid(model) or not model.is_local_shape(node) or model.pending:
			return
		updating = true
		# The inspector can remain pinned while another shape is selected in the dock.
		if model.target != node or model.mode or model.extra or model.data != model.P.read(node):
			model.focus_shape(node)
		model.sliding = dragging
		if source == model.smooth:
			source.button_pressed = value
		else:
			source.value = value
		updating = false
		_sync()

	func _finish(changed):
		dragging = false
		if is_instance_valid(model) and model.target == node and model.is_local_shape(node):
			model._end_slider(changed)
		_sync()

	func _exit_tree():
		if dragging and is_instance_valid(model) and model.target == node:
			model._cancel_preview()
			model.sync()
