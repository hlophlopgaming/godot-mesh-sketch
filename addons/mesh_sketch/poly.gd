@tool
extends RefCounted

const Geo = preload("res://addons/mesh_sketch/geometry.gd")
const KEY := &"mesh_sketch_polygons"


static func add(d, ids, src = {}) -> int:
	var face = src.duplicate()
	face.i = ids
	d.f.append(face)
	return d.f.size() - 1


static func vertex(d, p) -> int:
	d.v.append(p)
	return d.v.size() - 1


static func shared(d, p, lookup) -> int:
	var key = p.snappedf(0.00001)
	if not lookup.has(key):
		lookup[key] = vertex(d, p)
	return lookup[key]


# Rings use mathematical outward winding. Reverse triangles once for Godot.
static func box(size: Vector3, color: Color) -> Dictionary:
	var d = {v = [], f = []}
	var lookup = {}
	for n in [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var ids = []
		for p in Geo.corners(AABB(-size / 2, size), n):
			ids.append(shared(d, p, lookup))
		if n.dot(Vector3.ONE) < 0:
			ids.reverse()
		add(d, ids, {color = color})
	return d


static func read(node) -> Dictionary:
	if node is MeshInstance3D:
		return node.mesh.get_meta(KEY, {}) if node.mesh else {}
	var mat = node.material
	var color = mat.albedo_color if mat is StandardMaterial3D else Color.WHITE
	var d
	if node is CSGBox3D:
		d = box(node.size, color)
	else:
		var result = node.get_meshes()
		if result.size() < 2 or not result[1]:
			return {}
		d = from_mesh(result[1], color)
	if d and mat is BaseMaterial3D and mat.albedo_texture:
		for face in d.f:
			face.tex = mat
	return d


static func from_mesh(source: Mesh, color: Color) -> Dictionary:
	var d = {v = [], f = []}
	var lookup = {}
	var points = source.get_faces()
	for j in range(0, points.size(), 3):
		var ids = []
		for k in [2, 1, 0]:
			ids.append(shared(d, points[j + k], lookup))
		if normal(d, ids) != Vector3.ZERO:
			add(d, ids, {color = color})
	return d if d.f else {}


static func normal(d, ids) -> Vector3:
	var n = Vector3.ZERO
	var origin = d.v[ids[0]]
	for j in range(2, ids.size()):
		n += (d.v[ids[j - 1]] - origin).cross(d.v[ids[j]] - origin)
	return n.normalized()


static func center(d, ids) -> Vector3:
	var p = Vector3.ZERO
	for i in ids:
		p += d.v[i]
	return p / ids.size()


static func project(d, face) -> PackedVector2Array:
	var n = normal(d, face.i)
	var x = (Vector3.BACK if abs(n.y) > 0.999 else Vector3.UP).cross(n).normalized()
	var y = n.cross(x)
	var out = PackedVector2Array()
	for i in face.i:
		var p = d.v[i]
		out.append(Vector2(p.dot(x), p.dot(y)))
	return out


# Keep the original projection for PNG-only drafts. Materials use upright,
# square pixels at one repeat per metre of width.
static func texture_uv(d, face) -> PackedVector2Array:
	var points = project(d, face)
	var mat = face.get("tex")
	if mat is BaseMaterial3D and mat.albedo_texture:
		var image = mat.albedo_texture
		var scale = Vector2(1.0, -float(image.get_width()) / image.get_height())
		var rect = Rect2(points[0], Vector2.ZERO)
		for pt in points:
			rect = rect.expand(pt)
		var start = Vector2(rect.position.x, rect.end.y)
		if mat.get_meta("fit_face", false) and rect.has_area():
			scale = Vector2(1.0, -1.0) / rect.size
		for i in points.size():
			points[i] = (points[i] - start) * scale
	return points


static func triangles(d, face) -> Array:
	var tri = Geometry2D.triangulate_polygon(project(d, face))
	var out = []
	for j in range(0, tri.size(), 3):
		out.append([face.i[tri[j + 2]], face.i[tri[j + 1]], face.i[tri[j]]])
	return out


static func mesh(d) -> ArrayMesh:
	var groups = {}
	var normals = {}
	for face in d.f:
		var tex = face.get("tex")
		if not groups.has(tex):
			groups[tex] = []
		groups[tex].append(face)
		if face.get("smooth", 0):
			var n = normal(d, face.i)
			for i in face.i:
				var key = Vector2i(i, face.smooth)
				normals[key] = normals.get(key, Vector3.ZERO) + n
	if not groups or groups.size() > 256:
		return null
	var m = ArrayMesh.new()
	for tex in groups:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if tex is Material:
			st.set_material(tex)
		else:
			var mat = StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.87
			mat.albedo_texture = tex
			st.set_material(mat)
		for face in groups[tex]:
			var n = normal(d, face.i)
			var uv = texture_uv(d, face)
			var tris = triangles(d, face)
			if tris.size() != face.i.size() - 2 or n == Vector3.ZERO:
				return null
			for tri in tris:
				for i in tri:
					var coord = uv[face.i.find(i)]
					st.set_uv(face.get("uv", Transform2D.IDENTITY) * coord)
					st.set_color(face.get("color", Color.WHITE) * d.get("paint", {}).get(i, Color.WHITE))
					st.set_normal(normals.get(Vector2i(i, face.get("smooth", 0)), n).normalized())
					st.add_vertex(d.v[i])
		if tex is BaseMaterial3D and tex.normal_enabled:
			st.generate_tangents()
		st.index()
		st.commit(m)
	m.set_meta(KEY, d)
	return m


static func edge(a, b) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))


static func edges(ids) -> Array:
	var out = []
	for j in ids.size():
		out.append(edge(ids[j - 1], ids[j]))
	return out


static func adjacency(d) -> Dictionary:
	var out = {}
	for i in d.f.size():
		for e in edges(d.f[i].i):
			if not out.has(e):
				out[e] = []
			out[e].append(i)
	return out


static func vertices(items) -> Array:
	var seen = {}
	for ids in items:
		for i in ids:
			seen[i] = true
	return seen.keys()


static func extrude(d, faces, distance, inset = 0.0) -> Array:
	var moved = {}
	var boundary = {}
	for index in faces:
		var face = d.f[index]
		var n = normal(d, face.i)
		var c = center(d, face.i)
		for j in face.i.size():
			var a = face.i[j - 1]
			var b = face.i[j]
			var e = edge(a, b)
			if boundary.has(e):
				boundary.erase(e)
			else:
				boundary[e] = [a, b, face]
			if not moved.has(b):
				moved[b] = vertex(d, d.v[b].lerp(c, inset) + n * distance)
				if d.get("paint", {}).has(b):
					d.paint[moved[b]] = d.paint[b]
	for index in faces:
		var face = d.f[index]
		face.i = face.i.map(func(i): return moved[i])
	for side in boundary.values():
		add(d, [side[0], side[1], moved[side[1]], moved[side[0]]], side[2])
	return faces


static func prism(points, height, color) -> Dictionary:
	var d = {v = points.duplicate(), f = []}
	var ids = range(points.size())
	if normal(d, ids).y > 0:
		ids.reverse()
	add(d, ids, {color = color})
	add(d, reverse(ids), {color = color})
	extrude(d, [1], height)
	return d


static func reverse(ids) -> Array:
	var copy = ids.duplicate()
	copy.reverse()
	return copy


static func split_edges(d, selected) -> Dictionary:
	var mid = {}
	for e in selected:
		mid[e] = vertex(d, (d.v[e.x] + d.v[e.y]) / 2)
	for face in d.f:
		var ids = []
		for j in face.i.size():
			var e = edge(face.i[j - 1], face.i[j])
			if mid.has(e):
				ids.append(mid[e])
			ids.append(face.i[j])
		face.i = ids
	return mid


static func connect_points(d, ids) -> Array:
	var cuts = []
	for j in d.f.size():
		var face = d.f[j]
		var pair = face.i.filter(func(i): return ids.has(i))
		if pair.size() != 2:
			continue
		var a = face.i.find(pair[0])
		var b = face.i.find(pair[1])
		if b - a == 1 or b - a == face.i.size() - 1:
			continue
		add(d, face.i.slice(a, b + 1), face)
		face.i = face.i.slice(b) + face.i.slice(0, a + 1)
		cuts.append(edge(pair[0], pair[1]))
	return cuts


static func subdivide(d, faces) -> Array:
	var orig = {}
	var marked = {}
	for i in faces:
		orig[i] = d.f[i].i
		for e in edges(orig[i]):
			marked[e] = true
	var mid = split_edges(d, marked.keys())
	var out = []
	for i in faces:
		var ids = orig[i]
		var c = vertex(d, center(d, ids))
		for j in ids.size():
			var a = ids[j]
			var ring = [a, mid[edge(a, ids[(j + 1) % ids.size()])], c, mid[edge(ids[j - 1], a)]]
			if j == 0:
				d.f[i].i = ring
				out.append(i)
			else:
				out.append(add(d, ring, d.f[i]))
	return out


static func weld(d, ids, at):
	d.v[ids[0]] = at
	for face in d.f:
		var ring = []
		for i in face.i:
			var target = ids[0] if ids.has(i) else i
			if not ring.has(target):
				ring.append(target)
		face.i = ring
	d.f = d.f.filter(func(f): return f.i.size() >= 3)


static func boundary(d, faces) -> Array:
	var links = {}
	for i in faces:
		var ids = d.f[i].i
		for j in ids.size():
			var a = ids[j - 1]
			var b = ids[j]
			var key = edge(a, b)
			if links.has(key):
				links.erase(key)
			else:
				links[key] = [a, b]
	return links.values()


static func ring(links) -> Array:
	if links.size() < 3:
		return []
	var chain = links.pop_back().duplicate()
	while links:
		var count = links.size()
		for pair in links:
			if pair.has(chain.back()):
				chain.append(pair[1] if pair[0] == chain.back() else pair[0])
				links.erase(pair)
				break
		if count == links.size():
			return []
	if chain.pop_back() != chain.front():
		return []
	return chain


static func append(d, other, space: Transform3D):
	var base = d.v.size()
	for p in other.v:
		vertex(d, space * p)
	for face in other.f:
		var ids = face.i.map(func(i): return i + base)
		add(d, reverse(ids) if space.basis.determinant() < 0 else ids, face)
	for i in other.get("paint", {}):
		if not d.has("paint"):
			d.paint = {}
		d.paint[i + base] = other.paint[i]


static func candidates(surface):
	var nodes = surface.find_children("*", "CSGPrimitive3D", true, false)
	for m in surface.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.mesh.has_meta(KEY):
			nodes.append(m)
	return nodes


static func hit(surface, origin, ray, models_only = false) -> Dictionary:
	var best = INF
	var result = {}
	for node in candidates(surface):
		if not node.is_visible_in_tree() or node.owner != surface or node.get_script() or node.scene_file_path:
			continue
		if Engine.is_editor_hint() and node.get_child_count() > 0:
			continue
		if is_zero_approx(node.global_basis.determinant()):
			continue
		if models_only and not node is MeshInstance3D:
			continue
		var inv = node.global_transform.affine_inverse()
		var local = inv * origin
		var dir = inv.basis * ray
		if node.get_aabb().grow(0.001).intersects_ray(local, dir) == null:
			continue
		var d = read(node)
		if not d:
			continue
		for index in d.f.size():
			var face = d.f[index]
			for tri in triangles(d, face):
				var pt = Geometry3D.ray_intersects_triangle(local, dir, d.v[tri[0]], d.v[tri[1]], d.v[tri[2]])
				if pt == null:
					continue
				var world = node.global_transform * pt
				var dist = world.distance_squared_to(origin)
				if dist < best:
					best = dist
					result = {
						node = node,
						data = d,
						index = index,
						point = world,
						normal = (inv.basis.transposed() * normal(d, face.i)).normalized()
					}
	return result


static func strip(d, start, across):
	var adj = adjacency(d)
	var out = [start]
	for e in out:
		if across:
			for index in adj[e]:
				var sides = edges(d.f[index].i)
				if sides.size() == 4:
					var next = sides[(sides.find(e) + 2) % 4]
					if not out.has(next):
						out.append(next)
		else:
			for v in [e.x, e.y]:
				var choices = []
				for side in adj:
					if v not in [side.x, side.y] or side == e:
						continue
					if not adj[side].any(func(i): return adj[e].has(i)):
						choices.append(side)
				if choices.size() == 1 and not out.has(choices[0]):
					out.append(choices[0])
	return out


static func bevel(d, e, fraction):
	var adj = adjacency(d)
	if adj[e].size() != 2:
		return false
	var links = []
	var replacements = {e.x: [], e.y: []}
	for index in adj[e]:
		var ids = d.f[index].i
		var j = edges(ids).find(e)
		var a = ids[j - 1]
		var b = ids[j]
		var u = vertex(d, d.v[a].lerp(d.v[ids[j - 2]], fraction))
		var v = vertex(d, d.v[b].lerp(d.v[ids[(j + 1) % ids.size()]], fraction))
		replacements[a].append([ids[j - 2], u])
		replacements[b].append([ids[(j + 1) % ids.size()], v])
		ids[j - 1] = u
		ids[j] = v
		links.append_array([v, u])
	for key in replacements:
		var pair = replacements[key]
		for face in d.f:
			var j = face.i.find(key)
			if j < 0:
				continue
			if face.i[j - 1] == pair[1][0]:
				pair.reverse()
			if face.i[j - 1] != pair[0][0] or face.i[(j + 1) % face.i.size()] != pair[1][0]:
				return false
			face.i[j] = pair[0][1]
			face.i.insert(j + 1, pair[1][1])
	add(d, links, d.f[adj[e][0]])
	return true


static func boolean(parent, left: Mesh, right: Mesh, transform: Transform3D, operation: int):
	var a = CSGMesh3D.new()
	var b = CSGMesh3D.new()
	a.mesh = left
	b.mesh = right
	b.transform = transform
	b.operation = operation
	a.layers = 0
	a.add_child(b)
	parent.add_child(a, false, Node.INTERNAL_MODE_BACK)
	var tree = parent.get_tree()
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(a):
		return null
	var result = a.bake_static_mesh()
	a.free()
	return result


static func pull_edges(d, selected, offset):
	var adj = adjacency(d)
	var moved = {}
	var out = []
	for e in selected:
		if adj[e].size() != 1:
			return []
		var face = d.f[adj[e][0]]
		var j = edges(face.i).find(e)
		var a = face.i[j - 1]
		var b = face.i[j]
		for i in [a, b]:
			if not moved.has(i):
				moved[i] = vertex(d, d.v[i] + offset)
		add(d, [b, a, moved[a], moved[b]], face)
		out.append(edge(moved[a], moved[b]))
	return out
