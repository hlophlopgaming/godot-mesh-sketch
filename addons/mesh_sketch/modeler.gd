@tool
extends VBoxContainer

const P = preload("res://addons/mesh_sketch/poly.gd")
const S = preload("res://addons/mesh_sketch/shapes.gd")
const UI = preload("res://addons/mesh_sketch/palette.gd")
const Geo = preload("res://addons/mesh_sketch/geometry.gd")
const MODES = ["Object", "Vertex", "Edge", "Face"]
const HELP = ["Object • G for elements", "Vertex • H for edges", "Edge • H for faces", "Face • Shift + drag to extrude"]
const ORANGE = Color("ff9927")
const BLUE = Color("43c8ff")
const AXES = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
const TOOLS = {
	"New Shape": "Place a shape • Ctrl+Shift+K",
	"Poly Shape": "Draw a polygon • Enter to close",
	"Convert CSG": "Convert CSG to an editable mesh",
	"UV Editor": "Adjust UV projection, scale, offset and rotation",
	"Paint": "Apply color or material to the selection",
	"Export OBJ": "Export geometry with UVs and normals",
	"Grow": "Grow selection to neighbors",
	"Shrink": "Shrink selection",
	"Loop": "Select loop • Alt+L",
	"Ring": "Select ring • Alt+R",
	"Invert": "Invert selection",
	"All": "Select all",
	"Clear": "Clear selection",
	"Match Color": "Select faces of the same color",
	"Extrude": "Extrude along the normal • Ctrl+E",
	"Inset": "Inset selected faces",
	"Delete": "Delete selection",
	"Flip": "Flip normals",
	"Split": "Subdivide selection",
	"Triangulate": "Triangulate faces",
	"Merge": "Merge adjacent faces or objects",
	"Weld": "Weld vertices at their center",
	"Connect": "Connect two vertices or edge midpoints",
	"Bridge": "Bridge two boundary edges",
	"Fill": "Fill the selected loop",
	"Mirror": "Mirror along the selected axis",
	"Center Pivot": "Center the pivot on the mesh",
	"Move": "Move by the set distance",
	"Rotate": "Rotate by the set angle",
	"Scale": "Scale selection",
	"Smooth": "Assign smoothing group",
	"Hard": "Clear smoothing group",
	"Duplicate": "Duplicate with offset",
	"Detach": "Detach as a new object",
	"Collapse": "Collapse to center",
	"Cut Loop": "Split the edge ring in half",
	"Bevel": "Bevel an edge"
}
const ACTIONS = [
	["Center Pivot", "Mirror", "Duplicate", "Merge", "Flip", "Triangulate", "Split", "Smooth", "Hard"],
	["Weld", "Connect", "Delete"],
	["Extrude", "Connect", "Split", "Cut Loop", "Bevel", "Bridge", "Fill", "Collapse", "Delete"],
	[
		"Extrude",
		"Inset",
		"Split",
		"Triangulate",
		"Merge",
		"Flip",
		"Duplicate",
		"Detach",
		"Delete",
		"Smooth",
		"Hard",
		"Match Color"
	]
]
var surface: Node3D
var history = EditorInterface.get_editor_undo_redo()
var bar = HBoxContainer.new()
var mode = 0
var last_mode = 3
var target
var data = {}
var selection = []
var extra = []
var hover = {}
var camera: Camera3D
var cursor = Vector2.ZERO
var start = Vector2.ZERO
var drag = ""
var delta = Vector3.ZERO
var axis = Vector3.ZERO
var start_shift = false
var anchor = Vector3.ZERO
var extent = Vector3.ONE
var scene_button = Button.new()
var boolean_menu = MenuButton.new()
var pending = false
var placing = false
var point = null
var contour = []
var status = Label.new()
var info = Label.new()
var buttons = {}
var actions = GridContainer.new()
var selection_label: Label
var geometry_label: Label
var modifiers = VBoxContainer.new()
var settings = VBoxContainer.new()
var gallery = GridContainer.new()
var asset = EditorResourcePicker.new()
var asset_row: HBoxContainer
var size_inputs = []
const FIELDS = {
	"columns": ["X divisions", 1, 1, 16],
	"rows": ["Y divisions", 1, 1, 16],
	"depth": ["Z divisions", 1, 1, 16],
	"sides": ["Sides", 12, 3, 48],
	"cuts": ["Y cuts", 0, 0, 12],
	"rings": ["Rings", 8, 3, 24],
	"top": ["Top, %", 0, 0, 100],
	"wall": ["Wall, %", 30, 1, 95],
	"degrees": ["Arc, °", 180, 15, 350],
	"jamb": ["Jambs, %", 30, 1, 95],
	"lintel": ["Lintel, %", 20, 1, 95],
	"steps": ["Steps", 8, 1, 32],
	"bend": ["Turn, °", 0, -330, 330],
	"inner": ["Inner, %", 30, 5, 90],
	"flat": ["Landing, %", 0, 0, 90]
}
var fields = {}
var finish = Button.new()
var smooth = CheckBox.new()
var mesh_title = Label.new()
var mesh_count = Label.new()
var edit_kind = ""
var adjusting = false
var sliding = false
var preview_mesh: ArrayMesh
var preview_target
var shape_notice = Label.new()
var snap = OptionButton.new()
var direction = OptionButton.new()
var amount = SpinBox.new()
var ratio = SpinBox.new()
var angle = SpinBox.new()
var group = SpinBox.new()
var color = ColorPickerButton.new()
var texture = EditorResourcePicker.new()
var uv_panel = VBoxContainer.new()
var uv_view = Control.new()
var uv_fields = []
var export_dialog = EditorFileDialog.new()
var text_mode = false
var step = 0.5
signal changed


func _row(parent):
	var row = HBoxContainer.new()
	parent.add_child(row)
	return row


func _spin(parent, box, title, value, low, high, inc):
	box.min_value = low
	box.max_value = high
	box.step = inc
	box.value = value
	box.prefix = title
	box.custom_minimum_size.x = 68
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(box)
	return box


func _slider(parent, box, title, value, low, high, inc, edit = false):
	var row = _row(parent)
	var label = Label.new()
	label.text = title
	label.custom_minimum_size.x = 80 * EditorInterface.get_editor_scale()
	label.add_theme_font_size_override("font_size", roundi(13 * EditorInterface.get_editor_scale()))
	row.add_child(label)
	_spin(row, box, "", value, low, high, inc)
	box.size_flags_horizontal = SIZE_SHRINK_END
	box.custom_minimum_size.x = 80 * EditorInterface.get_editor_scale()
	box.accessibility_name = title
	var slider = UI.slider_for(box, title, ORANGE if edit else BLUE)
	row.add_child(slider)
	row.move_child(slider, 1)
	if edit:
		slider.drag_started.connect(func(): sliding = true)
		slider.drag_ended.connect(_end_slider)
		box.value_changed.connect(_adjust)
	return box


func _setup_shapes():
	var header = _row(settings)
	mesh_title.clip_text = true
	mesh_title.size_flags_horizontal = SIZE_EXPAND_FILL
	mesh_title.add_theme_color_override("font_color", ORANGE)
	header.add_child(mesh_title)
	mesh_count.add_theme_font_size_override("font_size", roundi(12 * EditorInterface.get_editor_scale()))
	header.add_child(mesh_count)
	var inspect = Button.new()
	inspect.text = "Inspect"
	inspect.tooltip_text = "Edit the selected node in the Godot Inspector."
	inspect.pressed.connect(func(): _inspect(target))
	header.add_child(inspect)
	settings.add_theme_constant_override("separation", 2)
	gallery.add_theme_constant_override("h_separation", 2)
	gallery.add_theme_constant_override("v_separation", 2)
	gallery.columns = 3
	settings.add_child(gallery)
	var group_buttons = ButtonGroup.new()
	for kind in S.NAMES:
		var tile = Button.new()
		tile.text = "Poly" if kind == "Poly Shape" else kind
		tile.tooltip_text = kind
		tile.accessibility_name = kind
		tile.icon = S.thumbnail(kind, 0.52 * EditorInterface.get_editor_scale())
		UI.style_button(tile, ORANGE)
		tile.add_theme_constant_override("h_separation", 2)
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tile.size_flags_horizontal = SIZE_EXPAND_FILL
		tile.add_theme_font_size_override("font_size", roundi(11 * EditorInterface.get_editor_scale()))
		tile.toggle_mode = true
		tile.button_group = group_buttons
		tile.pressed.connect(_place.bind(gallery.get_child_count()))
		gallery.add_child(tile)
	asset_row = _row(settings)
	var asset_label = Label.new()
	asset_label.text = "Scene / Mesh"
	asset_label.add_theme_font_size_override("font_size", roundi(12 * EditorInterface.get_editor_scale()))
	asset_row.add_child(asset_label)
	asset.base_type = "PackedScene,Mesh"
	asset.size_flags_horizontal = SIZE_EXPAND_FILL
	asset.tooltip_text = "Drag a 3D scene or mesh here from FileSystem, or load a project resource."
	asset_row.add_child(asset)
	var place = Button.new()
	place.text = "Place"
	place.hide()
	place.tooltip_text = "Place the selected scene or mesh in the 3D viewport."
	place.pressed.connect(_place_asset)
	asset_row.add_child(place)
	asset.resource_changed.connect(
		func(resource):
			place.visible = resource != null
			_place_asset()
	)
	settings.add_child(shape_notice)
	for title in ["Width X", "Height Y", "Depth Z"]:
		var input = _slider(settings, SpinBox.new(), title, 2, 0.01, 48, 0.01, true)
		input.suffix = "m"
		input.exp_edit = true
		size_inputs.append(input)
	for key in FIELDS:
		var f = FIELDS[key]
		fields[key] = _slider(settings, SpinBox.new(), f[0], f[1], f[2], f[3], 1, true)
	smooth.text = "Smooth"
	smooth.toggled.connect(_adjust)
	settings.add_child(smooth)
	finish.text = "Close polygon   ↵"
	finish.pressed.connect(_finish)
	settings.add_child(finish)
	shape_notice.hide()
	shape_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shape_notice.add_theme_color_override("font_color", Color("ffb66b"))
	settings.visibility_changed.connect(_cancel_preview)


func field_default(kind, key):
	return 3 if kind == "Prism" and key == "sides" else FIELDS[key][1]


func _configure(kind, dimensions, params):
	adjusting = true
	edit_kind = kind
	var poly = kind == "Poly Shape"
	var keys = S.OPTIONS.get(kind, [])
	gallery.visible = placing
	asset_row.visible = placing
	finish.visible = poly and placing
	mesh_title.get_parent().visible = not placing
	mesh_title.text = kind
	mesh_count.text = "" if placing else "%d faces" % data.f.size()
	shape_notice.hide()
	for i in 3:
		var input = size_inputs[i]
		input.get_parent().visible = (
			kind != "Custom"
			and (not poly or i == 1)
			and (i != 1 or kind != "Plane")
			and (placing or dimensions[i] > 0.00001)
		)
		if not placing:
			input.value = dimensions[i]
	for key in fields:
		var field = fields[key]
		field.get_parent().visible = key in keys
		if key in keys:
			field.value = params.get(key, field_default(kind, key))
	smooth.visible = "smooth" in keys
	smooth.set_pressed_no_signal(params.get("smooth", kind in ["Sphere", "Torus"]))
	settings.show()
	adjusting = false


func _show_settings():
	if placing:
		return
	if mode or extra or not data or not (target is MeshInstance3D or target is CSGBox3D):
		settings.hide()
		return
	if target is CSGBox3D:
		_configure("Block", target.size, {})
	elif data.has("shape"):
		var spec = data.shape
		_configure(spec.kind, spec.size, spec.params)
	else:
		_configure("Mesh", S.bounds(data).size, {})


func _params():
	var params = {}
	for key in S.OPTIONS.get(edit_kind, []):
		params[key] = smooth.button_pressed if key == "smooth" else int(fields[key].value)
	return params


func _generate():
	var params = _params()
	return S.build(edit_kind, extent, int(params.get("steps", params.get("sides", 8))), color.color, params)


func _cancel_preview():
	if is_instance_valid(preview_target) and preview_target.mesh:
		RenderingServer.instance_set_base(preview_target.get_instance(), preview_target.mesh.get_rid())
	preview_target = null
	preview_mesh = null
	sliding = false


func _end_slider(_changed):
	if not sliding:
		return
	_cancel_preview()
	_adjust()


func _adjust(_value = null):
	if adjusting or pending:
		return
	if placing:
		changed.emit()
		return
	if mode or not settings.visible or not is_instance_valid(target) or not target.is_inside_tree():
		return
	var dims = _size()
	var original = data.shape.size if data.has("shape") else S.bounds(data).size
	for i in 3:
		if not size_inputs[i].get_parent().visible or is_equal_approx(dims[i], snappedf(original[i], 0.01)):
			dims[i] = original[i]
	if target is CSGBox3D:
		if dims.is_equal_approx(target.size):
			shape_notice.hide()
			changed.emit()
			return
		var space = target.transform.translated_local(Vector3.UP * (dims.y - target.size.y) / 2)
		shape_notice.hide()
		if sliding:
			changed.emit()
			return
		history.create_action("Resize Block", UndoRedo.MERGE_DISABLE, surface)
		history.add_do_property(target, "size", dims)
		history.add_do_property(target, "transform", space)
		history.add_undo_property(target, "size", target.size)
		history.add_undo_property(target, "transform", target.transform)
		history.commit_action()
		sync()
		return
	var params = _params()
	if dims.is_equal_approx(original) and params == data.get("shape", {}).get("params", {}):
		if sliding and preview_mesh:
			RenderingServer.instance_set_base(target.get_instance(), target.mesh.get_rid())
			preview_mesh = null
		shape_notice.hide()
		mesh_count.text = "%d faces" % data.f.size()
		changed.emit()
		return
	var d = S.resize(data, dims, params)
	var m = P.mesh(d) if d else null
	if not d or not _valid(m):
		var error = status.text if d else "Mixed paint or UVs. Face count is locked."
		if not sliding:
			_show_settings()
		shape_notice.text = error
		shape_notice.show()
		return
	shape_notice.hide()
	if sliding:
		# Only change the rendered surface until release. A save during the drag keeps the committed mesh.
		preview_target = target
		RenderingServer.instance_set_base(target.get_instance(), m.get_rid())
		preview_mesh = m
		mesh_count.text = "%d faces" % d.f.size()
		changed.emit()
	else:
		commit("Edit Shape", d, [], {}, null, m)


func _group(title):
	var label = Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", roundi(12 * EditorInterface.get_editor_scale()))
	label.add_theme_color_override("font_color", Color("c4c8ce"))
	add_child(label)
	return label


func _grid(grid, list, accent):
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	add_child(grid)
	for title in list:
		var b = UI.button(title, accent, TOOLS[title], action.bind(title))
		grid.add_child(b)
		buttons[title] = b


func setup():
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_theme_constant_override("separation", 3)
	var bg = ButtonGroup.new()
	for i in 4:
		var b = UI.button(MODES[i], "#ff9f30", HELP[i], set_mode.bind(i))
		b.add_theme_color_override("icon_pressed_color", Color.WHITE)
		b.toggle_mode = true
		b.button_group = bg
		bar.add_child(b)
	bar.add_theme_constant_override("separation", 1)
	var top = _row(self)
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.clip_text = true
	top.add_child(info)
	scene_button.text = "Place Scene"
	scene_button.tooltip_text = "Pick a scene and click in 3D. If it is missing from search, drag it onto New Shape → Scene / Mesh."
	scene_button.pressed.connect(func(): EditorInterface.popup_quick_open(_pick_scene, [&"PackedScene"]))
	top.add_child(scene_button)
	boolean_menu.text = "Boolean"
	boolean_menu.tooltip_text = "Ctrl + click a second shape. The result uses the palette color."
	for label in ["Union   ∪", "Intersect   ∩", "Subtract   −"]:
		boolean_menu.get_popup().add_item(label)
	boolean_menu.get_popup().index_pressed.connect(_boolean)
	top.add_child(boolean_menu)
	var view = Button.new()
	view.text = "☷"
	view.tooltip_text = "Show command names"
	view.toggle_mode = true
	view.toggled.connect(
		func(v):
			text_mode = v
			_layout()
	)
	top.add_child(view)
	_grid(
		GridContainer.new(), ["New Shape", "Poly Shape", "Convert CSG", "UV Editor", "Paint", "Export OBJ"], "#f2a440"
	)
	add_child(settings)
	_setup_shapes()
	selection_label = _group("Selection")
	_grid(GridContainer.new(), ["All", "Clear", "Invert", "Grow", "Shrink", "Loop", "Ring"], "#54bbff")
	geometry_label = _group("Geometry")
	_grid(
		actions,
		[
			"Move",
			"Rotate",
			"Scale",
			"Center Pivot",
			"Mirror",
			"Duplicate",
			"Merge",
			"Flip",
			"Triangulate",
			"Split",
			"Smooth",
			"Hard",
			"Weld",
			"Connect",
			"Delete",
			"Cut Loop",
			"Bevel",
			"Bridge",
			"Fill",
			"Collapse",
			"Extrude",
			"Inset",
			"Detach",
			"Match Color"
		],
		"#ff8865"
	)
	var controls = _row(self)
	for a in ["X", "Y", "Z", "Normal"]:
		direction.add_item(a)
	direction.select(1)
	controls.add_child(direction)

	for v in [0.0, 0.05, 0.1, 0.25, 0.5, 1.0, 2.0]:
		snap.add_item("Free" if v == 0 else str(v) + " m")
	snap.select(4)
	snap.item_selected.connect(
		func(i):
			step = [0.0, 0.05, 0.1, 0.25, 0.5, 1.0, 2.0][i]
	)
	controls.add_child(snap)
	for option in [snap, direction]:
		option.fit_to_longest_item = false
		option.clip_text = true
		option.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(modifiers)
	modifiers.add_theme_constant_override("separation", 2)
	_slider(modifiers, amount, "Offset, m", 0.5, -48, 48, 0.05)
	_slider(modifiers, angle, "Turn, °", 45, -360, 360, 1)
	_slider(modifiers, ratio, "Size, %", 25, 1, 500, 1)
	_slider(modifiers, group, "Group", 1, 1, 64, 1)
	for pair in [
		[amount, "Move and extrusion distance in meters"],
		[ratio, "Scale, inset and bevel as a percentage"],
		[group, "Smoothing group number"],
		[angle, "Rotation angle"],
		[direction, "Local axis for move, rotate and mirror"],
		[snap, "Grid spacing"]
	]:
		pair[0].tooltip_text = pair[1]
	var row = _row(self)
	var label = Label.new()
	label.text = "Material"
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(label)
	row = _row(self)
	color.color = Color("9fa9b6")
	color.edit_alpha = false
	color.custom_minimum_size.x = 54
	row.add_child(color)
	texture.base_type = "Material,Texture2D"
	texture.tooltip_text = "Drop a material or texture. Clear it to paint with color only."
	texture.resource_selected.connect(func(res, _inspect): EditorInterface.edit_resource(res))
	texture.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(texture)
	var paint = Button.new()
	paint.text = "Apply"
	paint.pressed.connect(action.bind("Paint"))
	row.add_child(paint)
	row = _row(self)
	for c in ["f3f3f3", "939ba6", "444d5c", "e66b47", "e7b052", "49ac95", "5298cd", "9877c7"]:
		var b = Button.new()
		var style = StyleBoxFlat.new()
		style.bg_color = Color(c)
		style.set_corner_radius_all(2)
		b.add_theme_stylebox_override("normal", style)
		b.custom_minimum_size.y = 20
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.tooltip_text = "#" + c
		b.pressed.connect(func(): color.color = Color(c))
		row.add_child(b)
	add_child(uv_panel)
	uv_view.clip_contents = true
	uv_view.custom_minimum_size.y = 155
	uv_panel.add_child(uv_view)
	uv_view.draw.connect(_draw_uv)
	uv_view.gui_input.connect(_uv_input)
	uv_view.tooltip_text = "Drag to pan. Scroll to change texture scale."

	for a in ["U offset", "V offset", "Scale X", "Scale Y", "Turn, °"]:
		var box = _slider(
			uv_panel,
			SpinBox.new(),
			a,
			1 if a.begins_with("Scale") else 0,
			-360 if a.ends_with("°") else -10,
			360 if a.ends_with("°") else 10,
			0.05
		)
		box.allow_greater = true
		box.allow_lesser = true
		uv_fields.append(box)
	row = _row(uv_panel)
	for title in ["Apply UV", "Reset"]:
		var b = Button.new()
		b.text = title
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(action.bind(title))
		row.add_child(b)
	for box in uv_fields:
		box.value_changed.connect(func(_v): uv_view.queue_redraw())
	uv_panel.hide()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x = 158
	add_child(status)
	export_dialog.file_mode = EditorFileDialog.FILE_MODE_SAVE_FILE
	export_dialog.access = EditorFileDialog.ACCESS_FILESYSTEM
	export_dialog.filters = PackedStringArray(["*.obj ; Wavefront OBJ"])
	export_dialog.file_selected.connect(_export)
	add_child(export_dialog)
	get_parent().resized.connect(_layout)
	resized.connect(_layout)
	set_mode(0)


func _layout():
	var width = minf(size.x, get_parent().size.x) / EditorInterface.get_editor_scale()
	gallery.columns = clampi(int(width / 78), 3, 6)
	for grid in get_children():
		if grid is GridContainer:
			grid.columns = 2 if text_mode else clampi(int(width / 34), 4, 8)
	for title in buttons:
		var b = buttons[title]
		b.text = title if text_mode else ""
		b.clip_text = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if text_mode else HORIZONTAL_ALIGNMENT_CENTER


func is_local_shape(node) -> bool:
	return (
		is_instance_valid(node)
		and node is MeshInstance3D
		and node.is_inside_tree()
		and is_instance_valid(surface)
		and surface.is_ancestor_of(node)
		and node.owner == EditorInterface.get_edited_scene_root()
		and not node.scene_file_path
		and not node.get_script()
		and not node.get_child_count()
		and node.mesh
		and node.mesh.has_meta(P.KEY)
		and not P.read(node).is_empty()
	)


func choose_from_tree():
	if not visible or placing or pending or not is_instance_valid(surface):
		return
	var nodes = EditorInterface.get_selection().get_selected_nodes()
	if nodes.size() != 1 or nodes[0] == target:
		return
	var node = nodes[0]
	if (
		not node in P.candidates(surface)
		or node.owner != surface
		or node.get_script()
		or node.scene_file_path
		or node.get_child_count()
	):
		if target:
			reset()
		return
	focus_shape(node)


func focus_shape(node):
	var geometry = P.read(node)
	if not geometry:
		return
	target = node
	data = geometry
	extra = []
	set_mode(0)


func reset():
	target = null
	data = {}
	extra = []
	set_mode(0)


func set_mode(i):
	_cancel_preview()
	mode = i
	if i:
		last_mode = i
	selection = []
	drag = ""
	hover = {}
	placing = false
	settings.hide()
	contour = []
	bar.get_child(i).button_pressed = true
	for title in buttons:
		var b = buttons[title]
		if b.get_parent() == actions:
			b.visible = title in ACTIONS[i] or title in ["Move", "Rotate", "Scale"]
		if title in ["Loop", "Ring"]:
			b.visible = i in [2, 3]
		if title in ["Grow", "Shrink", "Invert", "All", "Clear"]:
			b.visible = i > 0
	status.text = HELP[i] + "\nClick to select. Ctrl adds to selection. Drag an axis to move."
	refresh()


func refresh():
	if not is_instance_valid(target) or not target.is_inside_tree():
		extra = []
		target = null
		selection = []
		data = {}
	# Godot keeps the old dock on script reload without running setup() again.
	if not is_instance_valid(geometry_label) or not is_instance_valid(selection_label):
		for child in get_children():
			if child is Label and child.text == "Geometry":
				geometry_label = child
			elif child is Label and child.text == "Selection":
				selection_label = child
	if is_instance_valid(selection_label):
		selection_label.visible = mode > 0
	if is_instance_valid(geometry_label):
		geometry_label.visible = not placing
	actions.visible = not placing
	if is_instance_valid(modifiers):
		modifiers.visible = not placing
	else:
		for box in [amount, angle, ratio, group]:
			box.get_parent().visible = not placing
	direction.visible = not placing
	if is_instance_valid(scene_button):
		scene_button.visible = mode == 0 and not placing and not extra
	boolean_menu.visible = mode == 0 and not placing and not extra.is_empty()
	boolean_menu.disabled = extra.size() != 1 or pending
	if placing:
		info.text = "New Shape   ·   " + edit_kind
		if edit_kind == "Custom" and asset.edited_resource:
			info.text = asset.edited_resource.resource_path.get_file()
	elif mode and data:
		info.text = "%s   ·   %d / %d" % [MODES[mode], selection.size(), _all().size()]
	elif data:
		info.text = "Object   ·   %d" % (1 + extra.size())
	else:
		info.text = MODES[mode]
	for title in buttons:
		buttons[title].disabled = not data and title not in ["New Shape", "Poly Shape", "UV Editor"]
	buttons["Convert CSG"].disabled = not (is_instance_valid(target) and target is CSGPrimitive3D)
	_show_settings()
	uv_view.queue_redraw()
	changed.emit()


func sync():
	_cancel_preview()
	hover = {}
	drag = ""
	if is_instance_valid(target) and target.is_inside_tree():
		var current = P.read(target)
		if current != data:
			data = current
			selection = []
	extra = extra.filter(func(n): return is_instance_valid(n) and n.is_inside_tree())
	refresh()


func _all():
	match mode:
		1:
			return P.vertices(data.f.map(func(f): return f.i))
		2:
			return P.adjacency(data).keys()
		_:
			return range(data.f.size())


func _ids():
	if not data:
		return []
	match mode:
		0:
			return P.vertices(data.f.map(func(f): return f.i))
		1:
			return selection.duplicate()
		2:
			return P.vertices(selection.map(func(e): return [e.x, e.y]))
		_:
			return P.vertices(selection.map(func(i): return data.f[i].i))


func _faces():
	if not data:
		return []
	if mode == 0:
		return range(data.f.size())
	if mode == 3:
		return selection.duplicate()
	return range(data.f.size()).filter(func(i): return _items(i).any(func(e): return selection.has(e)))


func _items(i):
	match mode:
		1:
			return data.f[i].i
		2:
			return P.edges(data.f[i].i)
		_:
			return [i]


func _inspect(node):
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var selected = EditorInterface.get_selection()
	selected.clear()
	selected.add_node(node)
	EditorInterface.edit_node(node)
	var inspector = EditorInterface.get_dock_by_name("Inspector")
	if inspector:
		inspector.make_visible()


func _pick_scene(path: String):
	if path.is_empty() or not is_instance_valid(surface):
		return
	var scene = load(path)
	if scene is PackedScene:
		asset.edited_resource = scene
		asset.resource_changed.emit(scene)


func _place_asset():
	var resource = asset.edited_resource
	if (
		not (resource is PackedScene or resource is Mesh)
		or not resource.resource_path.begins_with("res://")
		or resource.is_built_in()
	):
		if edit_kind == "Custom":
			_place(0)
		shape_notice.text = "Choose a saved 3D scene or mesh from FileSystem."
		shape_notice.show()
		return
	reset()
	point = null
	placing = true
	for tile in gallery.get_children():
		tile.set_pressed_no_signal(false)
	_configure("Custom", _size(), {})
	status.text = "Click to place the origin. Esc cancels."
	refresh()


func _insert_asset(at, source = asset.edited_resource):
	var node
	if source is PackedScene and source.can_instantiate():
		node = source.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	elif source is Mesh:
		node = MeshInstance3D.new()
		node.name = source.resource_path.get_file().get_basename().validate_node_name()
		node.mesh = source
	if not node is Node3D:
		if node:
			node.free()
		shape_notice.text = "Choose a mesh or a scene with a Node3D root."
		shape_notice.show()
		return shape_notice.text
	var root = EditorInterface.get_edited_scene_root()
	if root.scene_file_path:
		for child in [node] + node.find_children("*", "Node", true, false):
			if child.scene_file_path == root.scene_file_path:
				node.free()
				shape_notice.text = "A scene cannot contain itself."
				shape_notice.show()
				return shape_notice.text
	var space = node.transform
	if source is Mesh:
		at.y -= source.get_aabb().position.y
	space.origin = at if node.top_level else root.to_local(at)
	history.create_action("Place " + str(node.name), UndoRedo.MERGE_DISABLE, surface)
	_attach(node, root, space)
	history.commit_action()
	reset()
	_inspect(node)
	status.text = "Placed " + str(node.name) + "   ·   Ctrl+Z to undo"
	return ""


func _place(i):
	set_mode(0)
	point = null
	target = null
	data = {}
	extra = []
	gallery.get_child(i).button_pressed = true
	edit_kind = S.NAMES[i]
	placing = true
	var poly = edit_kind == "Poly Shape"
	_configure(edit_kind, _size(), {})
	status.text = (
		"Click to add points. Enter closes. Backspace removes the last point."
		if poly
		else "Click to place, or drag the base and click to set height."
	)
	refresh()


func _size():
	return Vector3(size_inputs[0].value, size_inputs[1].value, size_inputs[2].value)


func _build():
	_create(_generate(), point)


func _finish():
	if contour.size() < 3:
		status.text = "At least three points are required."
		return
	var local = []
	for pt in contour:
		local.append(pt - contour[0])
	_create(P.prism(local, size_inputs[1].value, color.color), contour[0])


func _create(d, at):
	if d and texture.edited_resource:
		for face in d.f:
			face.tex = texture.edited_resource
	var m = P.mesh(d)
	if not _valid(m):
		return
	history.create_action("New " + edit_kind, UndoRedo.MERGE_DISABLE, surface)
	target = _add(m, surface, surface.global_transform.affine_inverse() * Transform3D(Basis.IDENTITY, at), edit_kind.replace(" ", ""))
	data = d
	history.commit_action()
	set_mode(0)


func _valid(m):
	if not m:
		status.text = "This would create a degenerate face. Change the selection or size."
		return false
	return true


func _add(m, parent, space, title, old = null):
	var node = MeshInstance3D.new()
	node.mesh = m
	node.name = title
	return _attach(node, parent, space, old)


func _attach(node, parent, space, old = null):
	node.transform = space
	if old:
		history.add_undo_method(parent, "remove_child", node)
		_remove(old)
	history.add_do_method(parent, "add_child", node, true)
	history.add_do_method(node, "set_owner", surface)
	history.add_do_reference(node)
	if not old:
		history.add_undo_method(parent, "remove_child", node)
	return node


func _remove(node):
	var parent = node.get_parent()
	history.add_do_method(parent, "remove_child", node)
	history.add_undo_method(parent, "add_child", node, true)
	history.add_undo_method(node, "set_owner", node.owner)
	history.add_undo_method(parent, "move_child", node, node.get_index())
	history.add_undo_reference(node)


func _boolean(operation):
	if pending or not is_instance_valid(target) or extra.size() != 1:
		return
	var first = target
	var second = extra[0]
	var source = data
	var other = P.read(second)
	for obj in [data, other]:
		if P.boundary(obj, range(obj.f.size())):
			status.text = "Boolean operations require two closed solids."
			return
	pending = true
	refresh()
	var result = await P.boolean(
		surface,
		P.mesh(data),
		P.mesh(other),
		target.global_transform.affine_inverse() * second.global_transform,
		operation
	)
	pending = false
	refresh()
	if target != first or extra != [second] or data != source or mode != 0:
		return
	if not result or not result.get_surface_count():
		status.text = "No result. Check that the shapes overlap."
		return
	var d = P.from_mesh(result, color.color)
	if d:
		commit("Boolean", d)


func commit(title, d, sel = [], other = {}, space = null, m = null):
	# Topology edits keep the edited mesh, never replay an obsolete shape recipe.
	if title not in ["Edit Shape", "Paint", "Apply UV", "Reset", "Smooth", "Hard", "Convert CSG"]:
		if mode or title not in ["Move", "Rotate", "Scale", "Mirror", "Center Pivot", "Duplicate"]:
			d.erase("shape")
			if other:
				other.erase("shape")
	if m == null:
		m = P.mesh(d)
	if space == null:
		space = target.transform
	var parent = target.get_parent()
	if not _valid(m):
		return
	var detached = null
	if other:
		detached = P.mesh(other)
		if not _valid(detached):
			return
	history.create_action(title, UndoRedo.MERGE_DISABLE, surface)
	if title in ["Merge", "Boolean"] and mode == 0:
		for node in extra:
			_remove(node)
		extra = []
	if other:
		_add(detached, parent, space, "Part")
	if target is CSGPrimitive3D:
		var old = target
		target = _add(m, parent, space, old.name, old)
		target.layers = old.layers
		history.add_do_method(parent, "move_child", target, old.get_index())
	else:
		history.add_do_property(target, "mesh", m)
		history.add_undo_property(target, "mesh", target.mesh)
		if space != target.transform:
			history.add_do_property(target, "transform", space)
			history.add_undo_property(target, "transform", target.transform)
	data = d
	selection = sel
	history.commit_action()
	status.text = title + "   ·   Ctrl+Z to undo"
	refresh()


func _select(title):
	var all = _all()
	match title:
		"Clear":
			selection = []
			if mode == 0:
				target = null
				extra = []
		"All":
			selection = all
		"Invert":
			selection = all.filter(func(i): return not selection.has(i))
		"Match Color":
			if selection:
				var col = data.f[selection[0]].get("color")
				selection = all.filter(func(i): return data.f[i].get("color") == col)
		"Grow", "Shrink":
			var affected = {}
			if mode == 3:
				var adj = P.adjacency(data)
				for e in adj:
					if (
						adj[e].any(func(i): return selection.has(i))
						and adj[e].any(func(i): return not selection.has(i))
					):
						for i in adj[e]:
							affected[i] = true
			else:
				for i in data.f.size():
					var items = _items(i)
					if items.any(func(e): return selection.has(e)) and items.any(func(e): return not selection.has(e)):
						for e in items:
							affected[e] = true
			selection = (
				all.filter(func(e): return selection.has(e) or affected.has(e))
				if title == "Grow"
				else selection.filter(func(e): return not affected.has(e))
			)
		"Loop", "Ring":
			if not selection:
				return
			if mode == 2:
				selection = P.strip(data, selection[0], title == "Ring")
			else:
				var sides = P.edges(data.f[selection[0]].i)
				var adj = P.adjacency(data)
				selection = P.vertices(P.strip(data, sides[int(title == "Ring")], true).map(func(e): return adj[e]))
	refresh()


func _direction():
	if direction.selected < 3:
		return AXES[direction.selected]
	var faces = _faces()
	return P.normal(data, data.f[faces[0]].i) if faces else Vector3.UP


func _offset(d, ids, value):
	if not mode and d.has("shape"):
		d.shape.frame = d.shape.frame.translated(value)
	for i in ids:
		d.v[i] += value


func action(title):
	match title:
		"New Shape":
			_place(0)
			return
		"Poly Shape":
			_place(S.NAMES.size() - 1)
			return
		"UV Editor":
			uv_panel.visible = not uv_panel.visible
			if uv_panel.visible:
				get_parent().ensure_control_visible.call_deferred(uv_panel)
			return
	if not data or not is_instance_valid(target):
		status.text = "Select a shape first."
		return
	if title in ["All", "Clear", "Invert", "Grow", "Shrink", "Loop", "Ring", "Match Color"]:
		_select(title)
		return
	if title == "Export OBJ":
		export_dialog.current_file = str(target.name) + ".obj"
		export_dialog.popup_centered_ratio(0.6)
		return
	var d = data.duplicate(true)
	var ids = _ids()
	var faces = _faces()
	var sel = selection.duplicate()
	var space = target.transform
	var other = {}
	var dir = _direction()
	var pct = ratio.value * 0.01
	if title == "Convert CSG":
		commit(title, d, sel)
		return
	if not ids:
		status.text = "Select elements for this command."
		return
	var center = P.center(d, ids)
	status.text = "Change selection for " + title
	match title:
		"Move":
			_offset(d, ids, dir * amount.value)
		"Rotate", "Scale", "Mirror":
			if not mode and d.has("shape"):
				var basis = Basis(dir, deg_to_rad(angle.value))
				if title == "Mirror":
					basis = Basis(Vector3.RIGHT.bounce(dir), Vector3.UP.bounce(dir), Vector3.BACK.bounce(dir))
				if title == "Scale":
					basis = Basis.from_scale(Vector3.ONE * pct)
					d.shape.size *= pct
					d.shape.frame.basis = d.shape.frame.basis.orthonormalized().scaled(Vector3.ONE / pct)
				d.shape.frame = Transform3D(basis, center - basis * center) * d.shape.frame
			for i in ids:
				var p = d.v[i] - center
				if title == "Rotate":
					p = p.rotated(dir, deg_to_rad(angle.value))
				elif title == "Mirror":
					p = p.bounce(dir)
				else:
					p *= pct
				d.v[i] = center + p
			if title == "Mirror":
				for face in d.f:
					face.i.reverse()
		"Center Pivot":
			center = target.get_aabb().get_center()
			space = space.translated_local(center)
			_offset(d, range(d.v.size()), -center)
		"Extrude":
			if is_zero_approx(amount.value):
				return
			if mode == 2:
				sel = P.pull_edges(d, sel, dir * amount.value)
				if not sel:
					status.text = "Only boundary edges can be extruded."
					return
			else:
				P.extrude(d, faces, amount.value)
		"Inset":
			if pct >= 1:
				return
			for i in faces:
				P.extrude(d, [i], 0, pct)
		"Duplicate", "Detach":
			other = d.duplicate(true)
			other.f = faces.map(func(i): return d.f[i])
			if title == "Duplicate":
				_offset(other, ids, dir * amount.value)
			else:
				d.f = range(d.f.size()).filter(func(i): return not faces.has(i)).map(func(i): return d.f[i])
			sel = []
		"Split", "Cut Loop":
			if mode == 2:
				var selected = P.strip(d, sel[0], true) if title == "Cut Loop" else sel
				var mid = P.split_edges(d, selected)
				sel = P.connect_points(d, mid.values()) if title == "Cut Loop" else []
			else:
				var children = P.subdivide(d, faces)
				sel = children if mode else []
		"Connect":
			var points = P.split_edges(d, selection).values() if mode == 2 else ids
			var cuts = P.connect_points(d, points)
			if not cuts:
				return
			sel = cuts if mode == 2 else []
		"Collapse", "Weld":
			if ids.size() < 2:
				return
			P.weld(d, ids, center)
			sel = []
		"Bevel":
			if sel.size() != 1 or pct >= 1 or not P.bevel(d, sel[0], pct):
				status.text = "Select one interior edge with three edges at each endpoint. Use a bevel below 100%."
				return
			sel = []
		"Bridge", "Fill":
			var links = P.boundary(d, range(d.f.size())).filter(func(link): return sel.has(P.edge(link[0], link[1])))
			if links.size() != sel.size():
				return
			var ring = []
			if title == "Bridge" and links.size() == 2:
				ring = links[0] + links[1]
			elif title == "Fill":
				ring = P.ring(links)
			if not ring:
				return
			P.add(d, P.reverse(ring), {color = color.color})
			sel = []
		"Merge":
			if mode == 0:
				if not extra:
					status.text = "Ctrl + click to add a second object."
					return
				for node in extra:
					P.append(d, P.read(node), target.global_transform.affine_inverse() * node.global_transform)
			else:
				var ring = P.ring(P.boundary(d, faces))
				if not ring or faces.size() < 2:
					return
				var src = d.f[faces[0]]
				d.f = range(d.f.size()).filter(func(i): return not faces.has(i)).map(func(i): return d.f[i])
				sel = [P.add(d, ring, src)]
		"Triangulate":
			for i in faces:
				var src = d.f[i]
				var tris = P.triangles(d, src)
				src.i = P.reverse(tris.pop_back())
				for tri in tris:
					P.add(d, P.reverse(tri), src)
			sel = []
		"Delete":
			if mode == 0:
				return
			d.f = range(d.f.size()).filter(func(i): return not faces.has(i)).map(func(i): return d.f[i])
			sel = []
		"Paint":
			if mode == 1:
				if not d.has("paint"):
					d.paint = {}
				for i in ids:
					d.paint[i] = color.color
			else:
				for i in faces:
					d.f[i].color = color.color
					d.f[i].tex = texture.edited_resource
		"Apply UV", "Reset":
			var uv = Transform2D.IDENTITY
			if title == "Apply UV":
				uv = _uv_transform()
			for i in faces:
				d.f[i].uv = uv
		"Smooth", "Hard":
			for i in faces:
				d.f[i].smooth = int(group.value) if title == "Smooth" else 0
		"Flip":
			for i in faces:
				d.f[i].i.reverse()
		_:
			return
	commit(title, d, sel, other, space)


func _uv_input(e):
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		uv_fields[0].value += e.relative.x / 32.0
		uv_fields[1].value -= e.relative.y / 32.0
		uv_view.accept_event()
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		for j in [2, 3]:
			uv_fields[j].value *= 1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.2
		uv_view.accept_event()


func _uv_transform():
	return Transform2D(
		deg_to_rad(uv_fields[4].value),
		Vector2(uv_fields[2].value, uv_fields[3].value),
		0,
		Vector2(uv_fields[0].value, uv_fields[1].value)
	)


func _draw_uv():
	uv_view.draw_rect(Rect2(Vector2.ZERO, uv_view.size), Color("25262a"))
	var origin = uv_view.size / 2
	for i in range(-8, 9):
		for v in [Vector2.RIGHT, Vector2.DOWN]:
			var p = origin + v * i * 20
			uv_view.draw_line(
				p - v.orthogonal() * 200, p + v.orthogonal() * 200, Color("606167") if i % 4 == 0 else Color("38393e")
			)
	for i in _faces():
		var f = data.f[i]
		var line = PackedVector2Array()
		var preview = PackedVector2Array()
		for p in P.texture_uv(data, f):
			preview.append(origin + (_uv_transform() * p) * Vector2(32, -32))
			line.append(origin + (f.get("uv", Transform2D.IDENTITY) * p) * Vector2(32, -32))
		line.append(line[0])
		uv_view.draw_polyline(line, BLUE, 1.5, true)
		preview.append(preview[0])
		uv_view.draw_polyline(preview, ORANGE, 1.5, true)


func _export(path):
	if not is_instance_valid(target):
		return
	if path.get_extension().to_lower() != "obj":
		status.text = "Choose a file ending in .obj."
		return
	var mesh = P.mesh(data)
	if not mesh:
		return
	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		status.text = error_string(FileAccess.get_open_error())
		return
	var base = 1
	for s in mesh.get_surface_count():
		var a = mesh.surface_get_arrays(s)
		for p in a[Mesh.ARRAY_VERTEX]:
			file.store_line("v %s %s %s" % [p.x, p.y, p.z])
		for p in a[Mesh.ARRAY_TEX_UV]:
			file.store_line("vt %s %s" % [p.x, p.y])
		for p in a[Mesh.ARRAY_NORMAL]:
			file.store_line("vn %s %s %s" % [p.x, p.y, p.z])
		var idx = a[Mesh.ARRAY_INDEX]
		for j in range(0, idx.size(), 3):
			var line = "f"
			for k in [2, 1, 0]:
				var i = idx[j + k] + base
				line += " %d/%d/%d" % [i, i, i]
			file.store_line(line)
		base += a[Mesh.ARRAY_VERTEX].size()
	file.flush()
	status.text = path.get_file() if file.get_error() == OK else error_string(file.get_error())
	file.close()


func _screen(p):
	return camera.unproject_position(target.global_transform * p)


func _hit_element(hit):
	if mode == 3:
		return hit.index
	var best = INF
	var result = null
	var ids = hit.data.f[hit.index].i
	var world = hit.node.global_transform
	for j in ids.size():
		var a = camera.unproject_position(world * hit.data.v[ids[j]])
		var b = camera.unproject_position(world * hit.data.v[ids[j - 1]])
		var pt = a if mode == 1 else Geometry2D.get_closest_point_to_segment(cursor, a, b)
		var dist = pt.distance_to(cursor)
		if dist < best:
			best = dist
			result = ids[j] if mode == 1 else P.edge(ids[j], ids[j - 1])
	return result


func _axis_line(c, v):
	var a = _screen(c)
	var b = _screen(c + v) - a
	return a + b.normalized() * 74 if b.length() > 0.5 else a


func _axis_at():
	var ids = _ids()
	if not ids:
		return Vector3.ZERO
	var c = P.center(data, ids)
	var a = _screen(c)
	if a.distance_to(cursor) < 12:
		return Vector3.ZERO
	for v in AXES:
		if Geometry2D.get_closest_point_to_segment(cursor, a, _axis_line(c, v)).distance_to(cursor) < 9:
			return v
	return Vector3.ZERO


func _key(e):
	if e.echo or not e.pressed or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return false
	if e.ctrl_pressed and e.keycode not in [KEY_E, KEY_K, KEY_A, KEY_D]:
		return false
	match e.keycode:
		KEY_ESCAPE:
			if drag:
				drag = ""
			else:
				set_mode(0)
		KEY_D:
			if not e.ctrl_pressed or not data or mode not in [0, 3]:
				return false
			action("Duplicate")
		KEY_G:
			set_mode(0 if mode else last_mode)
		KEY_H:
			set_mode(mode % 3 + 1)
		KEY_K:
			if not e.ctrl_pressed or not e.shift_pressed:
				return false
			_place(0)
		KEY_E:
			if e.alt_pressed and mode in [1, 2]:
				action("Connect")
			elif e.ctrl_pressed and mode in [2, 3]:
				action("Extrude")
			else:
				return false
		KEY_L, KEY_R:
			if not e.alt_pressed or mode < 2:
				return false
			action("Loop" if e.keycode == KEY_L else "Ring")
		KEY_ENTER, KEY_KP_ENTER:
			if not placing or edit_kind != "Poly Shape":
				return false
			_finish()
		KEY_DELETE, KEY_BACKSPACE:
			if placing:
				if contour:
					contour.pop_back()
			elif mode:
				action("Delete")
			elif data:
				history.create_action("Delete Shape", UndoRedo.MERGE_DISABLE, surface)
				for node in extra + [target]:
					_remove(node)
				history.commit_action()
				reset()
			else:
				return false
		KEY_A:
			if not e.ctrl_pressed or not mode:
				return false
			action("All")
		_:
			return false
	return true


func input3d(view, event):
	if not is_instance_valid(surface):
		return false
	if pending:
		return true
	camera = view
	if event is InputEventKey:
		return _key(event)
	if not event is InputEventMouse or event.alt_pressed or event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		return false
	var click = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if not click and not event is InputEventMouseMotion:
		return false
	cursor = event.position
	if bar.visible and not drag:
		var pos = camera.get_viewport().get_parent().get_global_rect().position + cursor
		for i in 4:
			if bar.get_child(i).get_global_rect().has_point(pos):
				if click and event.pressed:
					set_mode(i)
				return true
	var origin = view.project_ray_origin(cursor)
	var ray = view.project_ray_normal(cursor)
	var down = click and event.pressed
	var up = click and not event.pressed
	if drag:
		if drag == "base":
			var p = Plane(Vector3.UP, anchor.y).intersects_ray(origin, ray)
			if p != null:
				p = p.snapped(Vector3(step, 0, step))
				point = (anchor + p) * 0.5
				extent = (p - anchor).abs()
				extent.y = size_inputs[1].value
			if up:
				drag = ""
				if cursor.distance_to(start) < 5:
					point = anchor
					extent = _size()
				elif extent.x < 0.05 or extent.z < 0.05:
					status.text = "Width and depth must be nonzero."
					return true
				elif edit_kind != "Plane":
					drag = "height"
					start = cursor
					return true
				_build()
			return true
		if drag == "height":
			var scale = camera.unproject_position(point + Vector3.UP) - camera.unproject_position(point)
			var h = (
				(cursor - start).dot(scale) / scale.length_squared()
				if scale.length() > 3
				else (start.y - cursor.y) / 40
			)
			extent.y = clampf(snappedf(h, step), maxf(step, 0.1), 48)
			if down:
				drag = ""
				_build()
			return true
		if drag == "box":
			if up:
				var rect = Rect2(start, cursor - start).abs()
				for item in _all():
					var local = (
						data.v[item]
						if mode == 1
						else (P.center(data, [item.x, item.y]) if mode == 2 else P.center(data, data.f[item].i))
					)
					if rect.has_point(_screen(local)) and not selection.has(item):
						selection.append(item)
				drag = ""
				refresh()
			return true
		var ids = _ids()
		if not ids:
			drag = ""
			return true
		var c = P.center(data, ids)
		var line = _screen(c + axis) - _screen(c)
		if line.length() < 4:
			line = Vector2(0, -55)
		var distance = (cursor - start).dot(line) / line.length_squared()
		delta = axis * (snappedf(distance, step) if step else distance)
		if up:
			if delta.length() > 0.0001 and start.distance_to(cursor) > 3:
				var d = data.duplicate(true)
				var title = "Move"
				var sel = selection.duplicate()
				if start_shift and mode == 3:
					P.extrude(d, sel, 0)
					ids = P.vertices(sel.map(func(i): return d.f[i].i))
					title = "Extrude"
				if start_shift and mode == 2:
					sel = P.pull_edges(d, sel, delta)
					if not sel:
						status.text = "Shift extrudes boundary edges only."
						drag = ""
						return true
					title = "Extrude"
				else:
					_offset(d, ids, delta)
				commit(title, d, sel)
			drag = ""
		return true
	if not is_instance_valid(target) or not target.is_inside_tree():
		extra = []
		target = null
		data = {}
		selection = []
	if placing:
		if contour:
			point = Plane(Vector3.UP, contour[0].y).intersects_ray(origin, ray)
			if point != null:
				point = point.snapped(Vector3(step, 0, step))
		else:
			point = Geo.placement(surface, origin, ray, step, event.ctrl_pressed).get("point")
		if point != null:
			if down:
				if edit_kind == "Custom":
					_insert_asset(point)
				elif edit_kind == "Poly Shape":
					if contour.size() >= 3 and contour[0].is_equal_approx(point):
						_finish()
					elif not contour.has(point):
						contour.append(point)
				else:
					anchor = point
					start = cursor
					extent = _size()
					drag = "base"
		return click
	hover = P.hit(surface, origin, ray)
	if not down:
		return click and (mode != 0 or not hover.is_empty())
	start = cursor
	start_shift = event.shift_pressed
	delta = Vector3.ZERO
	axis = _axis_at()
	if axis != Vector3.ZERO:
		drag = "axis"
		return true
	if not hover:
		if mode and target:
			if not event.ctrl_pressed:
				selection = []
			drag = "box"
		elif not mode:
			reset()
			return false
		refresh()
		return true
	if mode == 0 and event.ctrl_pressed and target and target != hover.node:
		if extra.has(hover.node):
			extra.erase(hover.node)
		else:
			extra.append(hover.node)
		refresh()
		return true
	if target != hover.node:
		target = hover.node
		data = hover.data
		selection = []
	extra = []
	if mode:
		var item = _hit_element(hover)
		if event.ctrl_pressed or (event.shift_pressed and mode != 3):
			if selection.has(item):
				selection.erase(item)
			else:
				selection.append(item)
		elif not selection.has(item):
			selection = [item]
		if event.double_click:
			if mode == 2:
				_select("Loop")
			else:
				selection = _all()
		if mode in [1, 2] and selection.has(item):
			axis = _direction()
			drag = "axis"
		if mode == 3 and selection.has(item):
			axis = P.normal(data, data.f[item].i)
			drag = "normal"
	refresh()
	return true


func _draw_node(canvas, node, d, active):
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var points = []
	var moving = _ids() if active and drag in ["axis", "normal"] else []
	for i in d.v.size():
		var p = node.global_transform * (d.v[i] + (delta if moving.has(i) else Vector3.ZERO))
		if camera.is_position_behind(p):
			return
		points.append(camera.unproject_position(p))
	var hot = hover and hover.node == node and not drag
	var item = _hit_element(hover) if hot and mode else null
	for i in d.f.size():
		var ids = d.f[i].i
		var p = points[ids[0]]
		var front = (points[ids[1]] - p).cross(points[ids[2]] - p) < 0
		var chosen = active and mode == 3 and selection.has(i)
		if mode == 3 and (chosen or item == i):
			for tri in P.triangles(d, d.f[i]):
				var a = points[tri[0]]
				var b = points[tri[1]]
				var c = points[tri[2]]
				if abs((b - a).cross(c - a)) > 0.2:
					canvas.draw_colored_polygon(PackedVector2Array([a, b, c]), Color(ORANGE if chosen else BLUE, 0.48))
		for j in ids.size():
			var a = points[ids[j - 1]]
			var b = points[ids[j]]
			var e = P.edge(ids[j - 1], ids[j])
			var selected = active and mode == 2 and selection.has(e)
			var tint = (
				ORANGE
				if selected or chosen or (mode == 0 and not hot)
				else (BLUE if (mode == 2 and item == e) or (mode == 0 and hot) else Color("263340", 0.8))
			)
			if front or selected or chosen:
				canvas.draw_line(a, b, tint, 3.5 if selected or (mode == 2 and item == e) else 1.6, true)
	if mode == 1:
		for i in P.vertices(d.f.map(func(f): return f.i)):
			var tint = ORANGE if active and selection.has(i) else BLUE if item == i else Color.WHITE
			canvas.draw_circle(points[i], 5.5, Color("18202b"))
			canvas.draw_circle(points[i], 4, tint)
	if start_shift and moving and mode == 3:
		for i in moving:
			canvas.draw_line(_screen(d.v[i]), points[i], ORANGE, 2)


func draw_preview(canvas):
	if not is_instance_valid(camera) or not is_instance_valid(surface):
		return
	if (
		camera.get_viewport().get_parent().get_global_rect().get_center().distance_to(
			canvas.get_global_rect().get_center()
		)
		> 50
	):
		return
	if placing:
		if point == null:
			return
		if edit_kind == "Custom":
			var center = camera.unproject_position(point)
			canvas.draw_arc(center, 10, 0, TAU, 32, BLUE, 2, true)
			canvas.draw_circle(center, 3, ORANGE)
			return
		var line = PackedVector2Array()
		for pt in contour + [point]:
			line.append(camera.unproject_position(pt))
			canvas.draw_circle(line[-1], 4, ORANGE)
		if edit_kind == "Poly Shape":
			if line.size() > 1:
				line.append(line[0])
				canvas.draw_polyline(line, ORANGE, 2)
		else:
			if not drag:
				extent = _size()
			if extent.x < 0.05 or extent.z < 0.05:
				return
			var label = "%.2f × %.2f × %.2f m" % [extent.x, extent.y, extent.z]
			canvas.draw_string(
				canvas.get_theme_default_font(),
				cursor + Vector2(15, -14),
				label,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				14,
				Color.WHITE
			)
			var d = _generate()
			for e in P.adjacency(d):
				canvas.draw_line(
					camera.unproject_position(point + d.v[e.x]),
					camera.unproject_position(point + d.v[e.y]),
					BLUE,
					1.4,
					true
				)
		return
	if sliding and is_instance_valid(target) and target is CSGBox3D:
		_draw_node(canvas, target, S.resize(data, _size(), {}), false)
		return
	if preview_mesh and is_instance_valid(preview_target):
		_draw_node(canvas, preview_target, preview_mesh.get_meta(P.KEY), false)
		return
	if data and is_instance_valid(target) and target.is_inside_tree():
		_draw_node(canvas, target, data, true)
		for n in extra:
			if is_instance_valid(n):
				_draw_node(canvas, n, P.read(n), false)
		var ids = _ids()
		if ids:
			var c = P.center(data, ids)
			if drag in ["axis", "normal"]:
				c += delta
			var a = _screen(c)
			for j in 3:
				var b = _axis_line(c, AXES[j])
				if b == a:
					continue
				var tint = [Color("ff5252"), Color("89e85c"), Color("3b96ff")][j]
				var v = (b - a).normalized()
				canvas.draw_line(a, b, tint, 3, true)
				canvas.draw_colored_polygon(
					PackedVector2Array([b + v * 5, b - v * 10 + v.orthogonal() * 5, b - v * 10 - v.orthogonal() * 5]),
					tint
				)
			canvas.draw_circle(a, 4, Color.WHITE)
			if drag in ["axis", "normal"]:
				canvas.draw_string(
					canvas.get_theme_default_font(),
					cursor + Vector2(14, -10),
					"%.3f m" % delta.length(),
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					15,
					ORANGE
				)
	if hover and hover.node != target:
		_draw_node(canvas, hover.node, hover.data, false)
	if drag == "box":
		var rect = Rect2(start, cursor - start).abs()
		canvas.draw_rect(rect, Color(BLUE, 0.12))
		canvas.draw_rect(rect, BLUE, false, 1)
