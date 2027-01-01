@tool
extends RefCounted

enum { ROOM, FLOOR, STAIRS, RAMP, DOOR, WALL, COLUMN }
const STEP_RISE := 0.25
const FOOTPRINTS := [Vector2(6, 6), Vector2(6, 6), Vector2(2, 6), Vector2(2, 6), Vector2(4, 0.2), Vector2(4, 0.2), Vector2(1, 1)]
const IDS := ["Room", "Floor", "Stairs", "Ramp", "Doorway", "Wall", "Column"]


static func validate(kind: int, size: Vector3, direction: int) -> String:
	var width := size.x if direction % 2 == 0 else size.z
	var length := size.z if direction % 2 == 0 else size.x
	if kind in [ROOM, DOOR] and (width < 3 or size.y < 2.4):
		return "An opening must be at least 3 m wide and 2.4 m high."
	if kind == ROOM and length < 3:
		return "Room depth must be at least 3 m."
	if width <= 0 or (length <= 0 and kind not in [DOOR, WALL]):
		return "Drag to set structure size."
	# Leave the player's collider enough clearance from the next riser.
	var minimum := ceili(size.y / STEP_RISE) * 0.36 if kind == STAIRS else size.y
	if kind in [RAMP, STAIRS] and (length < minimum or width < 1):
		return "Extend the run to at least %.2f m. Minimum width is 1 m." % minimum
	return ""


static func build(kind: int, rect: AABB, direction: int, tint: Color) -> Node3D:
	var group := Node3D.new()
	group.name = IDS[kind]
	group.position = rect.get_center() - Vector3.UP * rect.size.y * 0.5
	group.rotation.y = -direction * PI / 2
	var w := rect.size.x if direction % 2 == 0 else rect.size.z
	var d := rect.size.z if direction % 2 == 0 else rect.size.x
	var h := rect.size.y
	match kind:
		ROOM, DOOR:
			if kind == ROOM:
				_box(group, "Deck", Vector3(0, 0.01, 0), Vector3(w, 0.02, d), tint.darkened(0.25))
				for side in [-1, 1]:
					_box(group, "Side", Vector3((w * 0.5 - 0.1) * side, h / 2, 0), Vector3(0.2, h, d - 0.4), tint)
			var span := (w - 1.8) / 2
			for z in ([-d / 2 + 0.1, d / 2 - 0.1] if kind == ROOM else [0.0]):
				for side in [-1, 1]:
					_box(group, "Jamb", Vector3((0.9 + span / 2) * side, h / 2, z), Vector3(span, h, 0.2), tint)
				_box(group, "Lintel", Vector3(0, (h + 2.2) / 2, z), Vector3(1.8, h - 2.2, 0.2), tint)
		FLOOR:
			_box(group, "Deck", Vector3(0, h / 2, 0), Vector3(w, h, d), tint)
		STAIRS:
			var count := ceili(h / STEP_RISE)
			var rise := h / count
			var run := d / count
			for i in count:
				var pos := Vector3(0, (i + 0.5) * rise, d / 2 - run * (i + 0.5))
				_box(group, "Step", pos, Vector3(w, rise, run), tint.lightened(0.07 * (i % 2)))
		RAMP:
			var angle := atan2(h, d)
			var normal := Vector3.UP.rotated(Vector3.RIGHT, angle)
			var ramp := _box(group, "Slope", Vector3.UP * (h / 2) - normal * 0.08, Vector3(w, 0.16, Vector2(h, d).length()), tint)
			ramp.rotation.x = angle
		WALL, COLUMN:
			_box(group, IDS[kind], Vector3.UP * h / 2, Vector3(w, h, 0.2 if kind == WALL else d), tint)
	return group


static func _box(parent: Node3D, label: String, at: Vector3, size: Vector3, color: Color) -> CSGBox3D:
	var box := CSGBox3D.new()
	box.name = label
	box.size = size
	box.position = at
	box.use_collision = true
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	box.material = material
	parent.add_child(box, true)
	return box


# Rooms are open at the top. Clicking their deck should still reach the next storey.
static func upper_room(node: Node3D, height: float) -> Dictionary:
	var room := node.get_parent_node_3d()
	if not room or not room.has_node("Side") or not room.has_node("Lintel"):
		return {}
	var deck := room.get_node_or_null("Deck") as GeometryInstance3D
	if not deck:
		return {}
	var basis := room.global_basis.orthonormalized()
	if not basis.y.is_equal_approx(Vector3.UP) or not basis.z.is_equal_approx(basis.z.round()):
		return {}
	var bounds := deck.global_transform * deck.get_aabb()
	var top := bounds.end.y
	for part in room.get_children():
		if part is GeometryInstance3D and part.visible:
			var area: AABB = part.global_transform * part.get_aabb()
			top = maxf(top, area.end.y)
	bounds.position.y = top
	bounds.size.y = height
	return {"bounds": bounds, "direction": posmod(roundi(-room.global_rotation.y / (PI / 2)), 4)}


# Fit a straight flight to the closest edge of a horizontal, grid-aligned block.
static func approach(box: CSGBox3D, point: Vector3, base: float, step: float) -> Dictionary:
	var basis := box.global_basis.orthonormalized()
	if not basis.is_equal_approx(Basis(basis.x.round(), basis.y.round(), basis.z.round())):
		return {}
	var area := box.global_transform * AABB(-box.size / 2, box.size)
	var height := area.end.y - base
	if height < STEP_RISE:
		return {}
	var distances := [area.end.z - point.z, point.x - area.position.x, point.z - area.position.z, area.end.x - point.x]
	if distances.min() > maxf(0.25, step * 0.5):
		return {}
	var direction := distances.find(distances.min())
	var axis := Vector3.AXIS_Z if direction % 2 == 0 else Vector3.AXIS_X
	var across := Vector3.AXIS_X if direction % 2 == 0 else Vector3.AXIS_Z
	var width := minf(2.0, area.size[across])
	if width < 1.0:
		return {}
	var length := ceilf(height * 2 / step) * step
	var size := Vector3.UP * height
	size[axis] = length
	size[across] = width
	var start := Vector3.UP * base
	start[axis] = area.end[axis] if direction in [0, 3] else area.position[axis] - length
	start[across] = clampf(snappedf(point[across] - width / 2, step), area.position[across], area.end[across] - width)
	return {"bounds": AABB(start, size), "direction": direction}
