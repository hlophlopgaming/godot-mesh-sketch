@tool
extends VBoxContainer

const Palette := preload("res://addons/mesh_sketch/palette.gd")
const Parts := preload("res://addons/mesh_sketch/parts.gd")

var kind := Parts.ROOM
var direction := OptionButton.new()
var base := SpinBox.new()
var rise := SpinBox.new()
var history := EditorInterface.get_editor_undo_redo()


func setup() -> void:
	for label in ["Forward  −Z", "Right  +X", "Back  +Z", "Left  −X"]:
		direction.add_item(label)
	add_child(direction)
	for input in [base, rise]:
		input.min_value = -6 if input == base else 0.25
		input.max_value = 12
		input.step = 0.25
		input.prefix = "Base" if input == base else "Height"
		input.suffix = "m"
		input.value = 0 if input == base else 3
		add_child(input)
		Palette.add_map_slider(input)


func configure(index: int) -> void:
	rise.visible = index != Parts.FLOOR
	direction.visible = index in [Parts.ROOM, Parts.DOOR, Parts.STAIRS, Parts.RAMP, Parts.WALL]


func make(surface: Node3D, bounds: AABB, color: Color, facing := -1) -> String:
	if facing < 0:
		facing = direction.selected
	var error := Parts.validate(kind, bounds.size, facing)
	if not error.is_empty():
		return error
	var group := Parts.build(kind, bounds, facing, color)
	group.transform = surface.global_transform.affine_inverse() * group.transform
	history.create_action("Add Structure", UndoRedo.MERGE_DISABLE, surface)
	_add(surface, group)
	for child in group.get_children():
		history.add_do_method(child, "set_owner", surface)
	history.commit_action()
	return ""


func _add(parent: Node, child: Node) -> void:
	history.add_do_method(parent, "add_child", child, true)
	history.add_do_method(child, "set_owner", parent)
	history.add_do_reference(child)
	history.add_undo_method(parent, "remove_child", child)
