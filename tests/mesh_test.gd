extends SceneTree

const Poly = preload("res://addons/mesh_sketch/poly.gd")


func _initialize():
	create_timer(15).timeout.connect(func(): quit(1))
	_geometry()
	var shapes = preload("res://addons/mesh_sketch/shapes.gd")
	_settings(shapes)
	for name in shapes.NAMES:
		assert(shapes.thumbnail(name, 1.0), name)
	for kind in shapes.NAMES.slice(0, -1):
		var data = shapes.build(kind, Vector3(2, 2, 2), 8, Color.WHITE)
		assert(Poly.mesh(data), kind)
		if kind != "Plane":
			assert(Poly.boundary(data, range(data.f.size())).is_empty(), kind)
	var d = Poly.box(Vector3.ONE * 2, Color.WHITE)
	assert(d.v.size() == 8 and d.f.size() == 6)
	var cap = Poly.extrude(d, [0], 1.0)
	assert(d.v.size() == 12 and d.f.size() == 10 and cap.size() == 1)
	assert(Poly.mesh(d).get_faces().size() == 60)
	assert(Poly.normal(d, d.f[0].i) == Vector3.UP)
	var m = Poly.mesh(d)
	var path = "user://mesh_sketch_%s.res" % ResourceUID.create_id()
	assert(ResourceSaver.save(m, path) == OK)
	var model = MeshInstance3D.new()
	model.mesh = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert(Poly.read(model) == d)
	var surface = Node3D.new()
	surface.add_child(model)
	model.owner = surface
	call_deferred("_walk", surface)
	var sub = Poly.subdivide(d, [0])
	assert(sub.size() == 4 and Poly.mesh(d))
	var q = Poly.prism([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK], 2.0, Color.WHITE)
	assert(Poly.mesh(q) and q.f.size() == 5)


func _walk(surface):
	root.add_child(surface)
	assert(Poly.hit(surface, Vector3.UP * 4, Vector3.DOWN).index == 0)
	print("PASS poly, reload, picking")
	var box = Poly.mesh(Poly.box(Vector3.ONE * 2, Color.WHITE))
	for op in [0, 1, 2]:
		var result = await Poly.boolean(surface, box, box, Transform3D(Basis.IDENTITY, Vector3.ONE), op)
		assert(result and result.get_surface_count())
		assert(Poly.mesh(Poly.from_mesh(result, Color.WHITE)))
	print("PASS union, intersection, subtraction")
	surface.queue_free()
	quit()


func _geometry():
	var d = Poly.box(Vector3.ONE * 2, Color.WHITE)
	var edge = Poly.edges(d.f[0].i)[0]
	var loop = Poly.strip(d, edge, true)
	assert(loop.size() == 4)
	var cut = Poly.connect_points(d, Poly.split_edges(d, loop).values())
	assert(cut.size() == 4 and Poly.mesh(d))
	assert(Poly.boundary(d, range(d.f.size())).is_empty())
	d = Poly.box(Vector3.ONE * 2, Color.WHITE)
	assert(Poly.bevel(d, edge, 0.25) and Poly.mesh(d))
	assert(Poly.boundary(d, range(d.f.size())).is_empty())
	d = Poly.box(Vector3.ONE * 2, Color.WHITE)
	Poly.extrude(d, [0], 0, 0.2)
	assert(Poly.mesh(d))
	Poly.extrude(d, [0], -0.25)
	assert(Poly.mesh(d))
	var plane = preload("res://addons/mesh_sketch/shapes.gd").build("Plane", Vector3.ONE, 4, Color.WHITE)
	assert(Poly.pull_edges(plane, [Vector2i(0, 1)], Vector3.UP) and Poly.mesh(plane))
	print("PASS ring, connect, bevel, inset, extrusion")


func _settings(shapes):
	for kind in shapes.OPTIONS:
		var params = {
			"sides": 9,
			"steps": 9,
			"cuts": 2,
			"columns": 2,
			"rows": 3,
			"depth": 4,
			"rings": 6,
			"smooth": true,
			"bend": -95,
			"inner": 30,
			"degrees": 240,
			"wall": 24,
			"top": 15,
			"jamb": 26,
			"lintel": 14,
			"flat": 33
		}
		var size = Vector3(4, 3, 2)
		var d = shapes.build(kind, size, 9, Color.WHITE, params)
		var m = Poly.mesh(d)
		assert(m and shapes.bounds(d).size.is_equal_approx(Vector3(4, 0, 2) if kind == "Plane" else size), kind)
		if kind != "Plane":
			for adj in Poly.adjacency(d).values():
				assert(adj.size() == 2, kind)
		var path = "user://mesh_sketch_%s.res" % ResourceUID.create_id()
		assert(ResourceSaver.save(m, path) == OK)
		var saved = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE).get_meta(Poly.KEY)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		var edited = shapes.resize(saved, Vector3(6, 4, 3), params)
		assert(edited.shape.kind == kind and Poly.mesh(edited), kind)
	var cube = shapes.build("Cube", Vector3.ONE, 8, Color.WHITE, {"rows": 1})
	cube.f[0].color = Color.RED
	assert(shapes.resize(cube, Vector3.ONE * 2, {"rows": 1}).f[0].color == Color.RED)
	assert(shapes.resize(cube, Vector3.ONE, {"rows": 2}).is_empty())
	var manual = Poly.box(Vector3(1.5, 3, 2.5), Color.WHITE)
	manual.f.resize(4)
	manual.v[0].y = 0
	manual.v[1].y = 0
	var scaled = shapes.resize(manual, Vector3(3, 6, 5), {})
	assert(scaled.f == manual.f and scaled.v[0].y == 1.5 and scaled.v[3].y == 4.5)
	assert(manual.v[0].y == 0 and Poly.mesh(scaled))
	print("PASS shape options, stored parameters, paint protection, custom mesh resize")
