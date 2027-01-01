@tool
extends RefCounted

const Poly = preload("res://addons/mesh_sketch/poly.gd")
const NAMES = [
	"Cube",
	"Plane",
	"Cylinder",
	"Prism",
	"Cone",
	"Sphere",
	"Torus",
	"Pipe",
	"Arch",
	"Door",
	"Stairs",
	"Ramp",
	"Poly Shape"
]

const OPTIONS = {
	"Cube": ["columns", "rows", "depth"],
	"Plane": ["columns", "depth"],
	"Cylinder": ["sides", "cuts", "smooth"],
	"Prism": ["sides", "cuts"],
	"Cone": ["sides", "cuts", "top", "smooth"],
	"Sphere": ["sides", "rings", "smooth"],
	"Torus": ["sides", "rings", "wall", "smooth"],
	"Pipe": ["sides", "wall", "cuts", "smooth"],
	"Arch": ["sides", "degrees", "wall"],
	"Door": ["jamb", "lintel"],
	"Stairs": ["steps", "bend", "inner"],
	"Ramp": ["flat"]
}


static func build(kind: String, size: Vector3, segments: int, color: Color, params = {}) -> Dictionary:
	var d = {v = [], f = []}
	var x = size.x / 2
	var z = size.z / 2
	var y = size.y
	var path = []
	var wall = params.get("wall", 30) * 0.01
	var cuts = int(params.get("cuts", 0))
	var smooth = params.get("smooth", kind in ["Torus", "Sphere"])
	match kind:
		"Cube", "Plane":
			if kind == "Cube":
				d = Poly.box(size, color)
				for i in d.v.size():
					d.v[i].y += y / 2
			else:
				d.v = [Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(-x, 0, -z)]
				Poly.add(d, [0, 1, 2, 3], {color = color})
			if params.get("columns", 1) > 1 or params.get("rows", 1) > 1 or params.get("depth", 1) > 1:
				var grid = {v = [], f = []}
				var lookup = {}
				var counts = [params.get("columns", 1), params.get("rows", 1), params.get("depth", 1)]
				for face in d.f:
					var origin = d.v[face.i[0]]
					var u = d.v[face.i[1]] - origin
					var v = d.v[face.i[3]] - origin
					var nx = counts[u.abs().max_axis_index()]
					var ny = counts[v.abs().max_axis_index()]
					for i in nx:
						for j in ny:
							var ring = []
							for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
								var pos = origin + u * ((i + corner.x) / nx) + v * ((j + corner.y) / ny)
								ring.append(Poly.shared(grid, pos, lookup))
							Poly.add(grid, ring, face)
				d = grid
		"Cylinder", "Cone", "Prism":
			var n = segments if kind != "Prism" else int(params.get("sides", 3))
			for i in n:
				path.append(Vector3(x * cos(TAU * i / n), 0, z * sin(TAU * i / n)))
			d = Poly.prism(path, y / (cuts + 1), color)
			for i in cuts:
				Poly.extrude(d, [1], y / (cuts + 1))
			if smooth:
				for i in range(2, d.f.size()):
					d.f[i].smooth = 1
			if kind == "Cone":
				var top = params.get("top", 0) * 0.01
				for i in d.v.size():
					var factor = lerpf(1, top, d.v[i].y / y)
					d.v[i] *= Vector3(factor, 1, factor)
				if not top:
					Poly.weld(d, d.f[1].i, Vector3.UP * y)
		"Stairs", "Ramp":
			if kind == "Stairs" and params.get("bend", 0) != 0:
				d = _curved(size, segments, color, params)
			else:
				path = [Vector3(0, 0, -z), Vector3(0, 0, z)]
				if kind == "Stairs":
					for i in segments:
						var h = y * (i + 1) / segments
						path.append(Vector3(0, h, z - size.z * i / segments))
						path.append(Vector3(0, h, z - size.z * (i + 1) / segments))
				else:
					var flat = params.get("flat", 0) * 0.01
					if flat > 0:
						path.append(Vector3(0, y, -z + size.z * flat))
					path.append(Vector3(0, y, -z))
				for i in path.size():
					path[i] = Vector3(path[i].y, 0, path[i].z)
				d = Poly.prism(path, size.x, color)
				for i in d.v.size():
					var p = d.v[i]
					d.v[i] = Vector3(x - p.y, p.x, p.z)
		"Arch", "Door":
			if kind == "Arch":
				var angle = deg_to_rad(params.get("degrees", 180))
				for i in segments + 1:
					var a = (PI - angle) / 2 + angle * i / segments
					path.append(Vector3(x * cos(a), 0, y * sin(a)))
				for i in range(segments, -1, -1):
					path.append(path[i] * (1 - wall))
			else:
				var w = 1 - params.get("jamb", 30) * 0.01
				var h = 1 - params.get("lintel", 20) * 0.01
				for p in [
					Vector2(-1, 0),
					Vector2(-1, 1),
					Vector2(1, 1),
					Vector2(1, 0),
					Vector2(w, 0),
					Vector2(w, h),
					Vector2(-w, h),
					Vector2(-w, 0)
				]:
					path.append(Vector3(x * p.x, 0, y * p.y))
			d = Poly.prism(path, size.z, color)
			for i in d.v.size():
				var p = d.v[i]
				d.v[i] = Vector3(p.x, p.z, z - p.y)
		"Pipe", "Torus", "Sphere":
			var lookup = {}
			var count = int(params.get("rings", maxi(4, segments / 2)))
			var profile = []
			if kind == "Pipe":
				for i in cuts + 2:
					profile.append(Vector2(1, y * i / (cuts + 1)))
				for i in range(cuts + 1, -1, -1):
					profile.append(Vector2(1 - wall, y * i / (cuts + 1)))
				count = profile.size()
			for i in segments:
				for j in count:
					var ids = []
					for k in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
						var a = TAU * ((i + k.x) % segments) / segments
						var b = TAU * (j + k.y) / count
						var r = 1.0 - wall * 0.5 * (1 - cos(b))
						var h = (sin(b) + 1) * y / 2
						if kind == "Pipe":
							var section = profile[(j + k.y) % count]
							r = section.x
							h = section.y
						if kind == "Sphere":
							r = sin(b / 2)
							h = (1 - cos(b / 2)) * y / 2
						var id = Poly.shared(d, Vector3(r * x * cos(a), h, r * z * sin(a)), lookup)
						if not ids.has(id):
							ids.append(id)
					var soften = smooth and not (kind == "Pipe" and j in [cuts + 1, count - 1])
					Poly.add(d, ids, {color = color, smooth = int(soften)})
	if not d.f:
		return {}
	# Fit odd side counts and partial arcs to the requested bounds.
	if kind not in ["Cube", "Plane", "Door", "Ramp", "Stairs"]:
		fit(d, size, Vector3(-x, 0, -z))
	d.shape = {kind = kind, size = size, segments = segments, params = params.duplicate(), frame = Transform3D.IDENTITY}
	return d


static func bounds(d):
	var box = AABB(d.v[d.f[0].i[0]], Vector3.ZERO)
	for f in d.f:
		for i in f.i:
			box = box.expand(d.v[i])
	return box


static func fit(d, size, origin):
	var box = bounds(d)
	var scale = Vector3.ONE
	for axis in 3:
		if box.size[axis] > 0.00001:
			scale[axis] = size[axis] / box.size[axis]
	for i in d.v.size():
		d.v[i] = origin + (d.v[i] - box.position) * scale


static func _curved(size, steps, color, params):
	var d = {v = [], f = []}
	var lookup = {}
	var angle = deg_to_rad(minf(absf(params.bend), steps * 170.0))
	var inner = params.get("inner", 30) * 0.01
	var rise = size.y / steps
	# Every riser shares its lower corners with the preceding tread.
	for i in steps:
		var rings = []
		for j in [i, i + 1]:
			var a = angle * j / steps
			var ring = []
			for r in [inner, 1.0]:
				var p = Vector3(cos(a) * r, 0, -sin(a) * r)
				ring.append(Poly.shared(d, p, lookup))
				ring.append(Poly.shared(d, p + Vector3.UP * rise * (i + 1), lookup))
			rings.append(ring)
		var a = rings[0]
		var b = rings[1]
		var prev = [a[0], a[2]]
		if i:
			for k in 2:
				prev[k] = Poly.shared(d, d.v[a[k * 2]] + Vector3.UP * rise * i, lookup)
		var faces = [
			[a[1], a[3], b[3], b[1]],
			[b[0], b[2], a[2], a[0]],
			[prev[0], prev[1], a[3], a[1]],
			[a[0], a[1], b[1], b[0]],
			[a[2], b[2], b[3], a[3]]
		]
		if i:
			faces[3].insert(1, prev[0])
			faces[4].append(prev[1])
		if i == steps - 1:
			faces.append([b[0], b[1], b[3], b[2]])
		for ids in faces:
			Poly.add(d, ids, {color = color})
	if params.bend < 0:
		for i in d.v.size():
			d.v[i].x *= -1
		for f in d.f:
			f.i.reverse()
	fit(d, size, Vector3(-size.x / 2, 0, -size.z / 2))
	return d


static func resize(source, size: Vector3, params):
	if not source.has("shape"):
		var custom = source.duplicate(true)
		var box = bounds(source)
		var base = box.get_center() - Vector3.UP * box.size.y / 2
		fit(custom, size, base - Vector3(size.x, 0, size.z) / 2)
		return custom
	var spec = source.shape
	var sides = int(params.get("steps", params.get("sides", spec.segments)))
	var d = build(spec.kind, size, sides, source.f[0].color, params)
	if not d:
		return {}
	d.shape.frame = spec.frame
	var reverse_winding = spec.frame.basis.determinant() < 0
	for i in d.v.size():
		d.v[i] = spec.frame * d.v[i]
	var identical = d.v.size() == source.v.size() and d.f.size() == source.f.size()
	for j in d.f.size():
		if reverse_winding:
			d.f[j].i.reverse()
		if identical and d.f[j].i != source.f[j].i:
			identical = false
	if source.has("paint"):
		if not identical:
			return {}
		d.paint = source.paint.duplicate()
	var same_smooth = params.get("smooth") == spec.params.get("smooth")
	for key in ["color", "tex", "uv", "smooth"]:
		if key == "smooth" and not same_smooth:
			continue
		var first = source.f[0].get(key)
		if not identical and source.f.any(func(f): return f.get(key) != first):
			if key == "smooth" and spec.kind in ["Pipe", "Cylinder", "Cone"]:
				continue
			return {}
		for j in d.f.size():
			var value = source.f[j].get(key) if identical else first
			if value != null:
				d.f[j][key] = value
	return d


# Use the same geometry as the viewport, with a fixed three-quarter view for the palette.
static func thumbnail(kind: String, scale: float) -> Texture2D:
	var d
	if kind == "Poly Shape":
		var path = [Vector3.ZERO, Vector3.RIGHT, Vector3(1, 0, 1), Vector3(0, 0, 2), Vector3(-1, 0, 1)]
		d = Poly.prism(path, 0.7, Color.WHITE)
	else:
		var size = Vector3(2, 0.7 if kind == "Torus" else 2, 2)
		d = build(kind, size, 6 if kind == "Stairs" else 14, Color.WHITE, {"rings": 10})
	var view = Basis.looking_at(Vector3(-0.62, -0.68, -1)).transposed()
	var points = d.v.map(func(p): return view * p)
	var rect = Rect2(Vector2(points[0].x, -points[0].y), Vector2.ZERO)
	for p in points:
		rect = rect.expand(Vector2(p.x, -p.y))
	var zoom = minf(46.0 / rect.size.x, 35.0 / rect.size.y)
	var layers = []
	for face in d.f:
		var normal = view * Poly.normal(d, face.i)
		if normal.z < 0.001:
			continue
		var path = ""
		for i in face.i:
			var p = points[i]
			var xy = (Vector2(p.x, -p.y) - rect.get_center()) * zoom + Vector2(25, 19)
			path += "%.2f,%.2f " % [xy.x, xy.y]
		var light = normal.dot(Vector3(-0.45, 0.8, 0.4))
		var tint = Color("617699").lerp(Color("ffe0a4"), (light + 0.55) / 1.55)
		layers.append(
			[(view * Poly.center(d, face.i)).z, '<polygon points="%s" fill="#%s"/>' % [path, tint.to_html(false)]]
		)
	layers.sort_custom(func(a, b): return a[0] < b[0])
	var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="50" height="38" viewBox="0 0 50 38"><g stroke="#253140" stroke-width="0.4" stroke-linejoin="round">'
	for layer in layers:
		svg += layer[1]
	var image = Image.new()
	if image.load_svg_from_string(svg + "</g></svg>", scale) != OK:
		return null
	return ImageTexture.create_from_image(image)
