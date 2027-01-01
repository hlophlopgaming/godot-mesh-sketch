@tool
extends RefCounted

# Placement can read linked scenes without making their meshes editable.
static func _pick(root: Node3D, origin: Vector3, ray: Vector3, best: float) -> Dictionary:
	var hit := {}
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if not node.owner or not node.is_visible_in_tree() or is_zero_approx(node.global_basis.determinant()):
			continue
		var inv := node.global_transform.affine_inverse()
		var local := inv * origin
		var dir := (inv.basis * ray).normalized()
		if node.get_aabb().grow(0.0001).intersects_ray(local, dir) == null:
			continue
		var mesh: Mesh
		if node is MeshInstance3D:
			mesh = node.mesh
		elif node is CSGShape3D and node.is_root_shape():
			var meshes: Array = node.get_meshes()
			if meshes.size() == 2:
				mesh = meshes[1]
		if not mesh or not mesh.get_surface_count():
			continue
		var triangles := mesh.generate_triangle_mesh()
		if not triangles:
			continue
		var result := triangles.intersect_ray(local, dir)
		if result.is_empty():
			continue
		var world: Vector3 = node.global_transform * result.position
		var distance := origin.distance_squared_to(world)
		if distance < best:
			best = distance
			hit = {"node": node, "point": world, "normal": (inv.basis.transposed() * result.normal).normalized()}
	return hit


static func placement(root: Node3D, origin: Vector3, ray: Vector3,
		step: float, through: bool, base = null) -> Dictionary:
	var point = Plane(Vector3.UP, 0).intersects_ray(origin, ray)
	var hit := {}
	if not through:
		hit = _pick(root, origin, ray, origin.distance_squared_to(point) if point != null else INF)
		point = hit.get("point", point)
	if hit.is_empty() and base != null and (through or not is_zero_approx(base)):
		point = Plane(Vector3.UP, base).intersects_ray(origin, ray)
	if point == null:
		return {}
	var snapped: Vector3 = point.snapped(Vector3(step, 0, step))
	if not hit.is_empty():
		var normal: Vector3 = hit.normal
		if normal.y > 0.5:
			snapped.y -= normal.dot(snapped - point) / normal.y
		if not hit.node.get_aabb().grow(0.0001).has_point(hit.node.to_local(snapped)):
			snapped = point
	hit.point = snapped
	return hit


static func face(surface: Node3D, origin: Vector3, ray: Vector3) -> Dictionary:
	var hit := {}
	var nearest := INF
	for box in surface.find_children("*", "CSGBox3D", true, false):
		if box.owner != surface or box.scene_file_path or box.get_script() or not box.is_visible_in_tree():
			continue
		var inv: Transform3D = box.global_transform.affine_inverse()
		var bounds := AABB(-box.size / 2.0, box.size)
		var p = bounds.intersects_ray(inv * origin, inv.basis * ray)
		if p == null:
			continue
		var world: Vector3 = box.global_transform * p
		var distance := world.distance_squared_to(origin)
		if distance < nearest:
			nearest = distance
			var ratio: Vector3 = p / box.size
			var axis := ratio.abs().max_axis_index()
			var normal := Vector3.ZERO
			normal[axis] = signf(ratio[axis])
			hit = {"box": box, "point": world, "normal": normal}
	return hit


static func corners(box: AABB, normal: Vector3) -> PackedVector3Array:
	var axis := normal.abs().max_axis_index()
	var center := box.get_center() + normal * box.size / 2.0
	var u := Vector3.ZERO
	var v := Vector3.ZERO
	u[(axis + 1) % 3] = box.size[(axis + 1) % 3] / 2
	v[(axis + 2) % 3] = box.size[(axis + 2) % 3] / 2
	return PackedVector3Array([center - u - v, center + u - v, center + u + v, center - u + v])
