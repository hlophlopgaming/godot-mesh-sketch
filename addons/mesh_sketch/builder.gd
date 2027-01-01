@tool
extends VBoxContainer

const Palette := preload("res://addons/mesh_sketch/palette.gd")
const Parts := preload("res://addons/mesh_sketch/parts.gd")
const Geo := preload("res://addons/mesh_sketch/geometry.gd")
enum { SELECT, BOX, FACE, BUILD, SCENE, SPHERE, CYLINDER, CONE, PRISM, TORUS }
enum { IDLE, BASE, HEIGHT, PULL }
const TINT := Color("64ead6")
const PALETTE := [Color("b9bdc0"), Color("536379"), Color("c78357"), Color("498f92"), Color("d4ba73")]
const STEPS := [0.25, 0.5, 1.0, 2.0]
const HINTS := [
	"Use Godot tools to select, move, rotate and duplicate.",
	"Click for a 2 m cube. Or drag the base, release, then click to set height.",
	"Drag a face to resize. Hold Shift at the start to extrude a separate block.",
	"Click a surface or drag to size. Ctrl uses the Base plane.",
]

var construction := preload("res://addons/mesh_sketch/construction.gd").new()
var surface: Node3D
signal place_scene(source: PackedScene, at: Vector3)
var scenes := preload("res://addons/mesh_sketch/scene_buttons.gd").new()
var selected_scene: PackedScene
var scene_title := ""
var mode := BOX
var phase := IDLE
var camera: Camera3D
var cursor := Vector2.ZERO
var point: Variant
var hit := {}
var anchor := Vector3.ZERO
var press := Vector2.ZERO
var proposed := AABB()
var original := AABB()
var frame := Transform3D.IDENTITY
var axis_start := Vector2.ZERO
var axis_screen := Vector2.ZERO
var extrude := false
var step := 0.5
var tint: Color = PALETTE[0]
var snap := OptionButton.new()
signal tool_changed
var buttons := {}
var tools := ButtonGroup.new()
var diameter := SpinBox.new()
var shape_height := SpinBox.new()
var colors := HBoxContainer.new()
var hint := Label.new()
var history := EditorInterface.get_editor_undo_redo()


func _section(title: String) -> GridContainer:
	var label := Label.new()
	label.text = title
	label.add_theme_color_override("font_color", TINT)
	add_child(label)
	var grid := GridContainer.new()
	grid.columns = 2
	add_child(grid)
	return grid


func _button(grid: GridContainer, label: String, icon: String, tool: int, part := -1) -> void:
	var b := Button.new()
	b.text = label
	b.icon = EditorInterface.get_base_control().get_theme_icon(icon, "EditorIcons")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.toggle_mode = true
	b.button_group = tools
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_color_override("font_pressed_color", TINT)
	b.pressed.connect(choose.bind(tool, part))
	grid.add_child(b)
	buttons[Vector2i(tool, part)] = b


func setup() -> void:
	add_theme_constant_override("separation", 5)
	var grid := _section("Tools")
	_button(grid, "Select", "ToolSelect", SELECT)
	_button(grid, "Face", "Edit", FACE)
	add_child(scenes)
	scenes.setup()
	scenes.dialog.about_to_popup.connect(choose.bind(SELECT))
	scenes.picked.connect(func(source, label):
		selected_scene = source
		scene_title = label
		choose(SCENE))
	grid = _section("Shapes")
	_button(grid, "Block", "CSGBox3D", BOX)
	_button(grid, "Sphere", "CSGSphere3D", SPHERE)
	_button(grid, "Cylinder", "CSGCylinder3D", CYLINDER)
	_button(grid, "Cone", "CSGCylinder3D", CONE)
	_button(grid, "Prism", "PrismMesh", PRISM)
	_button(grid, "Torus", "CSGTorus3D", TORUS)
	grid = _section("Structures")
	_button(grid, "Room", "PackedScene", BUILD, Parts.ROOM)
	_button(grid, "Floor", "PlaneMesh", BUILD, Parts.FLOOR)
	_button(grid, "Wall", "CSGBox3D", BUILD, Parts.WALL)
	_button(grid, "Opening", "CSGCombiner3D", BUILD, Parts.DOOR)
	_button(grid, "Stairs", "GridMap", BUILD, Parts.STAIRS)
	_button(grid, "Ramp", "PrismMesh", BUILD, Parts.RAMP)
	_button(grid, "Column", "BoxMesh", BUILD, Parts.COLUMN)
	add_child(HSeparator.new())
	for value in STEPS:
		snap.add_item("Grid   %s m" % value)
	snap.select(1)
	snap.item_selected.connect(func(i): step = STEPS[i])
	add_child(snap)
	add_child(construction)
	construction.setup()
	for field in [diameter, shape_height]:
		field.min_value = 0.5
		field.max_value = 24
		field.step = 0.25
		field.value = 2
		field.prefix = "Diameter" if field == diameter else "Height"
		field.suffix = "m"
		add_child(field)
		Palette.add_map_slider(field)
	add_child(colors)
	var group := ButtonGroup.new()
	for color in PALETTE:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = color == tint
		b.pressed.connect(func(): tint = color)
		var fill := ColorRect.new()
		fill.color = color
		fill.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(fill)
		fill.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 5)
		colors.add_child(b)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 170
	add_child(hint)
	choose(BOX)


func choose(tool: int, part := -1) -> void:
	cancel()
	mode = tool
	if tool == BUILD:
		construction.kind = part
	if tool == SCENE:
		var active := tools.get_pressed_button()
		if active:
			active.set_pressed_no_signal(false)
	else:
		selected_scene = null
		buttons[Vector2i(tool, part)].button_pressed = true
	diameter.visible = tool >= SPHERE
	shape_height.visible = tool in [CYLINDER, CONE, PRISM]
	construction.visible = tool == BUILD
	if construction.visible:
		construction.configure(part)
	colors.visible = tool >= SPHERE or tool in [BOX, FACE, BUILD]
	snap.visible = tool >= SPHERE or tool in [BOX, FACE, BUILD, SCENE]
	hint.text = _hint()
	tool_changed.emit()


func _hint() -> String:
	if mode == SCENE:
		return "Click to place %s. Esc cancels." % scene_title
	if mode >= SPHERE:
		return "Click the ground or a block. Select a shape to edit it in the Inspector. Esc returns to selection."
	if mode == BUILD and construction.kind == Parts.ROOM:
		return "Click a surface or drag to size. Click a room to stack a storey. Shift skips stacking. Ctrl uses Base."
	if mode == BUILD and construction.kind in [Parts.STAIRS, Parts.RAMP]:
		return "Click a block edge to fit the run. Shift places on the surface. Ctrl uses Base."
	return HINTS[mode]


func cancel() -> void:
	phase = IDLE
	hint.text = _hint()
	hit.clear()
	point = null


func _axis(at: Vector3, dir: Vector3) -> void:
	axis_start = cursor
	axis_screen = camera.unproject_position(at + dir) - camera.unproject_position(at)
	if axis_screen.length() < 5:
		axis_screen = Vector2(0, -40)


func _distance() -> float:
	return snappedf((cursor - axis_start).dot(axis_screen) / axis_screen.length_squared(), step)


func _footprint(center: Vector3) -> AABB:
	var size: Vector2 = Parts.FOOTPRINTS[construction.kind]
	if construction.kind in [Parts.STAIRS, Parts.RAMP]:
		size.y = construction.rise.value * 2
	if construction.direction.visible and construction.direction.selected % 2:
		size = Vector2(size.y, size.x)
	var height := 0.2 if construction.kind == Parts.FLOOR else construction.rise.value
	return AABB(center - Vector3(size.x, 0, size.y) / 2, Vector3(size.x, height, size.y))


func input3d(view: Camera3D, event: InputEvent) -> bool:
	if not is_instance_valid(surface) or mode == SELECT:
		return false
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if phase == IDLE:
			choose(SELECT)
		else:
			cancel()
		return true
	if not event is InputEventMouse or event.alt_pressed or event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		return false
	camera = view
	cursor = event.position
	var origin := view.project_ray_origin(cursor)
	var ray := view.project_ray_normal(cursor)
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	var down: bool = click and event.pressed
	var up: bool = click and not event.pressed
	if phase == HEIGHT:
		proposed.size.y = clampf(_distance(), step, 48.0)
		if down:
			_create(proposed, frame)
			cancel()
	elif phase == PULL:
		if not is_instance_valid(hit.box) or not hit.box.is_inside_tree():
			cancel()
			return false
		var normal: Vector3 = hit.normal
		var amount := _distance() / (frame.basis * normal).length()
		var size_axis: float = original.size.dot(normal.abs())
		amount = maxf(0 if extrude else step - size_axis, amount)
		proposed = original
		if extrude:
			proposed.size += normal.abs() * (amount - size_axis)
			proposed.position = original.get_center() + normal * (size_axis + amount) / 2 - proposed.size / 2
		else:
			proposed.size += normal.abs() * amount
			if normal.dot(Vector3.ONE) < 0:
				proposed.position -= normal.abs() * amount
		if up:
			if extrude and amount > 0:
				_create(proposed, frame)
			elif not extrude and amount != 0:
				_resize(hit.box)
			cancel()
	elif phase == BASE:
		var end = Plane(Vector3.UP, anchor.y).intersects_ray(origin, ray)
		if end != null:
			end = end.snapped(Vector3(step, 0, step))
			proposed = AABB(anchor.min(end), (end - anchor).abs())
		if up and mode == BOX and proposed.size.x == 0 and proposed.size.z == 0:
			var cube := AABB(anchor - Vector3(1, 0, 1), Vector3.ONE * 2)
			cancel()
			_create(cube, Transform3D.IDENTITY)
			return true
		if mode == BUILD:
			if cursor.distance_to(press) < 5 or proposed.size.is_zero_approx():
				proposed = _footprint(anchor)
			else:
				proposed.size.y = 0.2 if construction.kind == Parts.FLOOR else construction.rise.value
		if up:
			if mode == BUILD:
				var error := construction.make(surface, proposed, tint)
				cancel()
				hint.text = error if error else _hint()
			elif proposed.size.x > 0 and proposed.size.z > 0:
				phase = HEIGHT
				_axis(anchor, Vector3.UP)
			else:
				cancel()
	elif mode == FACE:
		hit = Geo.face(surface, origin, ray)
		if down and not hit.is_empty():
			frame = hit.box.global_transform
			original = AABB(-hit.box.size / 2, hit.box.size)
			proposed = original
			extrude = event.shift_pressed
			_axis(hit.point, frame.basis * hit.normal)
			phase = PULL
	else:
		hit.clear()
		var base = construction.base.value if mode == BUILD else null
		var pick := Geo.placement(surface, origin, ray, step, event.ctrl_pressed, base)
		point = pick.get("point")
		if mode == BUILD and point != null:
			frame = Transform3D.IDENTITY
			if pick.has("node") and not event.shift_pressed:
				if construction.kind == Parts.ROOM:
					hit = Parts.upper_room(pick.node, construction.rise.value)
				elif construction.kind in [Parts.STAIRS, Parts.RAMP] and pick.node is CSGBox3D:
					hit = Parts.approach(pick.node, point, construction.base.value, step)
			if not hit.is_empty():
				proposed = hit.bounds
				if down:
					var error := construction.make(surface, proposed, tint, hit.direction)
					cancel()
					hint.text = error if error else _hint()
				return click
			proposed = _footprint(point)
		if pick.has("node") and pick.normal.y <= 0.5:
			point = null
			hint.text = "Aim at the top surface or hold Ctrl to ignore objects."
			return click
		if point == null:
			return click
		hint.text = _hint()
		if down and mode == SCENE:
			place_scene.emit(selected_scene, point)
		elif down and mode >= SPHERE:
			var radius_m := diameter.value / 2
			_place_shape(point, radius_m)
		elif down and mode in [BOX, BUILD]:
			anchor = point
			press = cursor
			if mode == BOX:
				proposed = AABB(anchor, Vector3.ZERO)
			frame = Transform3D.IDENTITY
			phase = BASE
	return click


func _height() -> float:
	if mode == SPHERE:
		return diameter.value
	if mode == TORUS:
		return diameter.value * 0.25
	return shape_height.value


func _place_shape(at: Vector3, r: float) -> void:
	var shape: CSGPrimitive3D
	match mode:
		SPHERE:
			var sphere := CSGSphere3D.new()
			sphere.radius = r
			shape = sphere
		TORUS:
			var torus := CSGTorus3D.new()
			torus.inner_radius = r * 0.5
			torus.outer_radius = r
			torus.sides = 24
			torus.ring_sides = 12
			shape = torus
		_:
			var cylinder := CSGCylinder3D.new()
			cylinder.radius = r
			cylinder.height = _height()
			cylinder.sides = 3 if mode == PRISM else 24
			cylinder.cone = mode == CONE
			shape = cylinder
	shape.name = ["Sphere", "Cylinder", "Cone", "Prism", "Torus"][mode - SPHERE]
	shape.transform = surface.global_transform.affine_inverse() * Transform3D(Basis.IDENTITY, at + Vector3.UP * _height() / 2)
	_add_shape(shape)


func _create(bounds: AABB, space: Transform3D) -> void:
	var box := CSGBox3D.new()
	box.name = "Block"
	box.size = bounds.size
	box.transform = surface.global_transform.affine_inverse() * space.translated_local(bounds.get_center())
	_add_shape(box)


func _add_shape(shape: CSGPrimitive3D) -> void:
	shape.use_collision = true
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.87
	shape.material = mat
	history.create_action("Add Shape", UndoRedo.MERGE_DISABLE, surface)
	history.add_do_method(surface, "add_child", shape, true)
	history.add_do_method(shape, "set_owner", surface)
	history.add_do_reference(shape)
	history.add_undo_method(surface, "remove_child", shape)
	history.commit_action()


func _resize(box: CSGBox3D) -> void:
	history.create_action("Move Face", UndoRedo.MERGE_DISABLE, box)
	history.add_do_property(box, "size", proposed.size)
	history.add_do_property(box, "position", box.transform * proposed.get_center())
	history.add_undo_property(box, "size", box.size)
	history.add_undo_property(box, "position", box.position)
	history.commit_action()


func draw_preview(canvas: Control) -> void:
	if not is_instance_valid(surface) or not is_instance_valid(camera) or mode == SELECT:
		return
	if camera.get_viewport().get_parent().get_global_rect().get_center().distance_to(canvas.get_global_rect().get_center()) > 50:
		return
	var attached := mode == BUILD and hit.has("direction")
	if phase in [BASE, HEIGHT, PULL] or (mode == BUILD and point != null):
		var size := proposed.size
		for side: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			if size.y == 0 and side != Vector3.UP:
				continue
			_outline(canvas, frame * Geo.corners(proposed, side), side == Vector3.UP or (phase == PULL and side == hit.normal))
		if mode == BUILD and construction.direction.visible:
			var facing: int = hit.direction if attached else construction.direction.selected
			var dir := Vector3.FORWARD.rotated(Vector3.UP, -facing * PI / 2)
			if attached and construction.kind in [Parts.RAMP, Parts.STAIRS]:
				var side := dir.cross(Vector3.UP) * size * 0.5
				var flight := (dir + Vector3.UP) * size * 0.5
				var mid := proposed.get_center()
				_outline(canvas, PackedVector3Array([mid - flight - side, mid - flight + side, mid + flight + side, mid + flight - side]), true)
			var move := dir * proposed.size * 0.45
			var center := proposed.get_center()
			var tip := camera.unproject_position(center + move)
			var tail := camera.unproject_position(center - move)
			canvas.draw_line(tail, tip, Color.WHITE, 2)
			for side in [-1, 1]:
				canvas.draw_line(tip, tip + (tail - tip).normalized().rotated(side * 0.6) * 12, Color.WHITE, 2)
		var label := "%.2f × %.2f × %.2f m" % [size.x, size.z, size.y]
		if mode == BUILD:
			label += "   ·   Y %.2f m" % proposed.position.y
		_label(canvas, label)
	elif mode == FACE and not hit.is_empty() and is_instance_valid(hit.box):
		var bounds := AABB(-hit.box.size / 2, hit.box.size)
		_outline(canvas, hit.box.global_transform * Geo.corners(bounds, hit.normal), true)
		_label(canvas, "Shift  ·  Extrude")
	elif point != null:
		if mode >= SPHERE:
			var r := diameter.value / 2
			var h := _height()
			var count := 3 if mode == PRISM else 32
			var bottom := PackedVector3Array()
			var top := PackedVector3Array()
			for i in count:
				var radial := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / count) * r
				if mode == SPHERE:
					bottom.append(point + Vector3.UP * r + radial)
					top.append(point + Vector3.UP * r + Vector3(radial.x, radial.z, 0))
				elif mode == TORUS:
					bottom.append(point + Vector3.UP * h / 2 + radial)
					top.append(point + Vector3.UP * h / 2 + radial / 2)
				else:
					bottom.append(point + radial)
					top.append(point + Vector3.UP * h + (Vector3.ZERO if mode == CONE else radial))
					if count == 3 or i % 8 == 0:
						canvas.draw_line(camera.unproject_position(bottom[i]), camera.unproject_position(top[i]), TINT, 1.5)
			_outline(canvas, bottom, false)
			if mode != CONE:
				_outline(canvas, top, false)
		if mode == SCENE:
			_label(canvas, scene_title)
		var at := camera.unproject_position(point)
		canvas.draw_circle(at, 6, Color("182329"))
		canvas.draw_circle(at, 4, TINT)


func _outline(canvas: Control, corners: PackedVector3Array, fill: bool) -> void:
	var poly := PackedVector2Array()
	for corner in corners:
		if camera.is_position_behind(corner):
			return
		poly.append(camera.unproject_position(corner))
	if fill and absf((poly[1] - poly[0]).cross(poly[2] - poly[0])) > 1:
		canvas.draw_colored_polygon(poly, Color(TINT, 0.29))
	poly.append(poly[0])
	canvas.draw_polyline(poly, TINT, 2, true)


func _label(canvas: Control, text: String) -> void:
	var font := canvas.get_theme_default_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var pos := (cursor + Vector2(16, 16)).min(canvas.size - Vector2(width + 22, 32))
	canvas.draw_rect(Rect2(pos, Vector2(width + 16, 26)), Color("17252f"))
	canvas.draw_string(font, pos + Vector2(8, 18), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TINT)
