class_name Scenery
## Dressing for maps: view only. Anything solid is placed by Map (its walls and
## props), so the sim collides with it where it is drawn; `props` draws those.

static func _mat(col: Color, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = rough
	return m

static func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size
	mi.mesh = b; mi.material_override = mat; mi.position = at; mi.rotation = rot
	parent.add_child(mi)

## A rough stone the size of `size`: one of a few lumpy, flat-faced rocks (a box
## read as a stack of cut blocks, not a dry-stone wall).
static var _rocks: Array = []
static func _stone(parent: Node3D, size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	if _rocks.is_empty():
		var rng := RandomNumberGenerator.new(); rng.seed = 91
		for k in 6:
			var sm := SphereMesh.new(); sm.radial_segments = 5; sm.rings = 3; sm.radius = 0.5; sm.height = 1.0
			var arr := sm.get_mesh_arrays()
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			# Jitter by position, so the copies of a vertex on the seam move together.
			var moved := {}
			for i in v.size():
				var key := v[i].snapped(Vector3.ONE * 0.001)
				if not moved.has(key):
					moved[key] = v[i] * Vector3(rng.randf_range(0.7, 1.35), rng.randf_range(0.75, 1.25), rng.randf_range(0.7, 1.35)) + Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
				v[i] = moved[key]
			# Flatten the bottom and top a little: stones laid in courses sit on faces.
			for i in v.size():
				v[i].y = clampf(v[i].y, -0.4, 0.5)
			arr[Mesh.ARRAY_VERTEX] = v
			var raw := ArrayMesh.new(); raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var st := SurfaceTool.new(); st.create_from(raw, 0); st.deindex(); st.generate_normals()
			_rocks.append(st.commit())
	var mi := MeshInstance3D.new(); mi.mesh = _rocks[(int(absf(at.x) * 7.0) + int(absf(at.z) * 13.0)) % _rocks.size()]
	mi.material_override = mat; mi.position = at; mi.rotation = rot + Vector3(0, float(int(absf(at.x * 11.0)) % 7) * 0.9, 0); mi.scale = size * 1.15
	parent.add_child(mi)

static func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, Terrain.height(x, z), z)

## A watch-fire: logs, flame, and the only warm light in the pass.
static func fire(g: Node3D, at: Vector3) -> void:
	var wood := _mat(Color(0.12, 0.08, 0.05))
	for i in 5:
		_box(g, Vector3(0.14, 0.14, 1.1), at + Vector3(0, 0.25, 0), wood, Vector3(0.9, i * TAU / 5.0, 0))
	var f := Weavefx.flame(26, 0.42, 1.5, Vector3(0.25, 0.05, 0.25))
	g.add_child(f); f.position = at + Vector3(0, 0.3, 0)
	var sm := Weavefx.smoke_column(8, 1.2, at)
	g.add_child(sm); sm.position = at + Vector3(0, 1.4, 0)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.55, 0.25); l.light_energy = 3.5; l.omni_range = 14.0
	l.shadow_enabled = false
	g.add_child(l); l.position = at + Vector3(0, 1.4, 0)

## A torch on a pole driven into the ground.
static func torch(g: Node3D, at: Vector3) -> void:
	_box(g, Vector3(0.07, 2.2, 0.07), at + Vector3(0, 1.1, 0), _mat(Color(0.14, 0.1, 0.06)), Vector3(0.05, 0, 0.04))
	var f := Weavefx.flame(14, 0.2, 0.9)
	g.add_child(f); f.position = at + Vector3(0, 2.25, 0)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.58, 0.28); l.light_energy = 2.4; l.omni_range = 10.0
	g.add_child(l); l.position = at + Vector3(0, 2.4, 0)

## A standing stone doorway for the camp: two posts, a lintel, and a surface of
## folding light in the colour of where it leads (dark when it may not be passed).
## The node faces +z; the caller turns it toward the camp.
## scene: what shows through it (1 a mountain pass, 2 a ring of wagons, 3 a yard
## of posts, 4 stars).
static func doorway(g: Node3D, at: Vector3, yaw: float, tint: Color, lit: bool, title: String, sub: String, scene := 0) -> Node3D:
	var n := Node3D.new(); g.add_child(n)
	n.position = at; n.rotation.y = yaw
	# Old stones set on one another without mortar: each post a stack of rough
	# blocks, no two alike, under a lintel of three with a taller one at the middle.
	var rng := RandomNumberGenerator.new(); rng.seed = int(absf(at.x) * 31.0 + absf(at.z) * 17.0) + 3
	var shades := []
	for k in 4:
		shades.append(_mat(Color(0.2, 0.2, 0.215) * (0.75 + k * 0.14)))
	for sx: float in [-1.0, 1.0]:
		var y := 0.0
		_box(n, Vector3(0.95, 0.28, 1.0), Vector3(sx * 1.25, 0.06, 0), shades[1], Vector3(0, rng.randf_range(-0.1, 0.1), 0))
		y = 0.2
		while y < 3.2:
			var h := minf(rng.randf_range(0.42, 0.7), 3.3 - y)
			var wide := lerpf(0.72, 0.56, y / 3.2)
			_box(n, Vector3(wide * rng.randf_range(0.92, 1.08), h * 0.98, wide * rng.randf_range(0.95, 1.12)), Vector3(sx * 1.25 + rng.randf_range(-0.035, 0.035), y + h * 0.5, rng.randf_range(-0.03, 0.03)),
				shades[rng.randi() % 4], Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.09, 0.09), rng.randf_range(-0.02, 0.02)))
			y += h
	for k in 3:
		var big := k == 1
		_box(n, Vector3(1.28, 0.62 if big else 0.5, 0.86 if big else 0.78), Vector3((k - 1) * 1.24, 3.56 + (0.05 if big else 0.0), 0), shades[(k + 1) % 4],
			Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.05, 0.05), (k - 1) * -0.03))
	# Stones that have come down, or were never raised.
	for k in 3:
		var sz := rng.randf_range(0.3, 0.55)
		_box(n, Vector3(sz * 1.3, sz * 0.7, sz), Vector3((2.2 + rng.randf() * 0.9) * (1.0 if k % 2 == 0 else -1.0), sz * 0.25, rng.randf_range(-0.9, 0.4)), shades[k], Vector3(rng.randf() * 0.3, rng.randf() * TAU, rng.randf() * 0.3))
	bake(n)    # the stones, before the live surface goes in
	var q := QuadMesh.new(); q.size = Vector2(1.9, 3.3)
	var mi := MeshInstance3D.new(); mi.mesh = q; mi.position = Vector3(0, 1.65, 0)
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/portal.gdshader")
	sm.set_shader_parameter("tint", tint); sm.set_shader_parameter("lit", 1.0 if lit else 0.0)
	sm.set_shader_parameter("scene", scene)
	mi.material_override = sm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	if lit:
		var l := OmniLight3D.new(); l.light_color = tint; l.light_energy = 2.5; l.omni_range = 9.0
		n.add_child(l); l.position = Vector3(0, 1.8, 1.2)
		var motes := Weavefx._particles(tint, 26, 1.6, 0.1, 0.5, 0.5, 180.0)
		n.add_child(motes); motes.position = Vector3(0, 1.6, 0.2)
		(motes.process_material as ParticleProcessMaterial).emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		(motes.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(0.9, 1.5, 0.1)
	return n

## Build every wall the map says is there (Map.walls), each by its look, so that
## what is drawn is exactly what the sim blocks on.
static func walls(g: Node3D) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var wood := _mat(Color(0.2, 0.14, 0.09))
	var dark := _mat(Color(0.1, 0.08, 0.06))
	var stones := []
	for k in 5:
		stones.append(_mat(Color(0.23, 0.215, 0.2) * (0.65 + k * 0.17)))
	for w0 in Map.walls():
		# Each wall in its own node, so one torn down by a weave can be taken away.
		var wg := Node3D.new(); wg.name = "wall_%d" % int(w0.get("wid", 0)); g.add_child(wg)
		_wall(wg, w0, rng, stones, wood, dark)
		bake(wg)

## Merge every plain mesh under `g` into one mesh per material, in g's own space, and
## drop the pieces: a wall of forty stones or a wagon of sixty boards becomes a few
## draw calls (each drawn again in every shadow cascade). Only for things that never
## move apart afterwards.
static func bake(g: Node3D) -> void:
	var tools := {}     # material -> SurfaceTool
	var shadow := {}    # material -> cast_shadow
	var mats := {}      # key -> the material itself
	var pieces := []
	var stack: Array = [[g, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var top: Array = stack.pop_back()
		var n: Node = top[0]; var xf: Transform3D = top[1]
		for c in n.get_children():
			if c is Node3D:
				stack.append([c, xf * (c as Node3D).transform])
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.skin != null or not mi.visible:
			continue
		for si in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override if mi.material_override else mi.mesh.surface_get_material(si)
			# Plain materials made afresh for each box but looking the same share a mesh.
			var key: Variant = mat
			if mat is StandardMaterial3D:
				var sm := mat as StandardMaterial3D
				key = "%s|%.2f|%.2f|%s|%s|%.1f" % [sm.albedo_color, sm.roughness, sm.metallic, sm.emission_enabled, sm.emission, sm.emission_energy_multiplier]
			if not tools.has(key):
				var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[key] = st; shadow[key] = mi.cast_shadow; mats[key] = mat
			(tools[key] as SurfaceTool).append_from(mi.mesh, si, xf)
		pieces.append(mi)
	if pieces.size() < 2:
		return
	for mi in pieces:
		mi.get_parent().remove_child(mi)
		mi.free()
	# Empty holders left behind (wheels, wagons) go too.
	for c in g.get_children():
		if c is Node3D and not c is VisualInstance3D and c.get_child_count() == 0:
			g.remove_child(c); c.free()
	for key in tools:
		var out := MeshInstance3D.new()
		out.mesh = (tools[key] as SurfaceTool).commit()
		out.material_override = mats[key]
		out.cast_shadow = shadow[key]
		g.add_child(out)

static func _wall(g: Node3D, w: Dictionary, rng: RandomNumberGenerator, stones: Array, wood: Material, dark: Material) -> void:
		if w.look == "rubble":
			# Earth thrown up in a ridge: broken rock heaped along a line.
			var along := Vector3(sin(float(w.rot)), 0, cos(float(w.rot)))
			var s := -float(w.hz)
			while s < float(w.hz):
				var p := _ground(w.x + along.x * s, w.z + along.z * s)
				var sz := rng.randf_range(0.45, 0.9)
				_stone(g, Vector3(sz, sz * rng.randf_range(0.7, 1.3), sz), p + Vector3(rng.randf_range(-0.2, 0.2), sz * 0.35, 0),
					stones[rng.randi() % 5], Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
				s += sz * 0.6
		elif w.look == "stone":
			# Courses of rough stones, each a little shorter than the one below.
			var courses := int(round(w.h / 0.32))
			for course in courses:
				var sx: float = w.x - w.hx + course * 0.2
				while sx < w.x + w.hx - course * 0.2:
					var sw := rng.randf_range(0.45, 0.85)
					var p := _ground(sx + sw * 0.5, w.z)
					var shade := rng.randf_range(0.8, 1.15)
					_stone(g, Vector3(sw, 0.36, rng.randf_range(0.55, 0.76)), p + Vector3(0, 0.15 + course * 0.31, rng.randf_range(-0.05, 0.05)),
						stones[rng.randi() % 5], Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.12, 0.12), rng.randf_range(-0.05, 0.05)))
					sx += sw + 0.03
		elif w.look == "wagon":
			# A merchant's wagon, end-on to its neighbours: bed, tilt, four wheels.
			var n := Node3D.new(); g.add_child(n)
			n.position = _ground(w.x, w.z); n.rotation.y = w.yaw + PI * 0.5
			_box(n, Vector3(1.5, 0.75, 4.2), Vector3(0, 1.05, 0), wood)
			_box(n, Vector3(1.4, 0.12, 4.0), Vector3(0, 0.66, 0), dark)
			var tilt := _mat(Color(0.62, 0.58, 0.5) * rng.randf_range(0.8, 1.05), 1.0)
			for k in 5:
				var a := lerpf(-1.1, 1.1, k / 4.0)
				_box(n, Vector3(0.52, 0.05, 4.0), Vector3(sin(a) * 0.72, 1.45 + cos(a) * 0.62, 0), tilt, Vector3(0, 0, -a))
			# Side boards along the bed, so it reads as planks and not one block.
			for sx in [-0.76, 0.76]:
				for k in 3:
					_box(n, Vector3(0.05, 0.2, 4.2), Vector3(sx, 0.8 + k * 0.22, 0), dark if k == 1 else wood)
			# Spoked wheels: an iron-shod rim, a hub and ten spokes (a solid disc read
			# as a cart from a child's drawing).
			for wx in [-0.85, 0.85]:
				for wz in [-1.4, 1.4]:
					var wheel := Node3D.new(); n.add_child(wheel)
					wheel.position = Vector3(wx, 0.6, wz)
					var rim := MeshInstance3D.new(); var tor := TorusMesh.new(); tor.inner_radius = 0.52; tor.outer_radius = 0.62; tor.rings = 24; tor.ring_segments = 6
					rim.mesh = tor; rim.material_override = dark; rim.rotation.z = PI * 0.5; wheel.add_child(rim)
					var hub := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.12; c.bottom_radius = 0.12; c.height = 0.2
					hub.mesh = c; hub.material_override = dark; hub.rotation.z = PI * 0.5; wheel.add_child(hub)
					for k in 10:
						var a := k * TAU / 10.0
						_box(wheel, Vector3(0.04, 0.5, 0.05), Vector3(0, cos(a) * 0.32, sin(a) * 0.32), wood, Vector3(a, 0, 0))
			_box(n, Vector3(0.08, 0.08, 2.4), Vector3(0, 0.7, 3.2), wood, Vector3(0.18, 0, 0))

# --- props ---------------------------------------------------------------------------

static func _cyl(parent: Node3D, r0: float, r1: float, h: float, at: Vector3, mat: Material, rot := Vector3.ZERO, seg := 12) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.bottom_radius = r0; c.top_radius = r1; c.height = h; c.radial_segments = seg; c.rings = 1
	var mi := MeshInstance3D.new(); mi.mesh = c; mi.material_override = mat; mi.position = at; mi.rotation = rot
	parent.add_child(mi)
	return mi

## Everything Map placed as a prop, drawn where the sim has it.
## A place in the camp you walk up to (Map.STATIONS): the armoury (a rack of arms
## and an armour stand), the tailor (a rail of clothes and a long mirror), the study
## (a table of books under a lantern). Built facing +z, turned to the camp.
static func station(g: Node3D, at: Vector3, kind: String, yaw: float) -> void:
	var n := Node3D.new(); g.add_child(n); n.position = at; n.rotation.y = yaw
	var wood := _mat(Color(0.24, 0.16, 0.09)); var dark := _mat(Color(0.12, 0.08, 0.05))
	var steel := _mat(Color(0.55, 0.56, 0.6), 0.35); steel.metallic = 0.85
	match kind:
		"armoury":
			# The rack: two posts, two rails, blades and hafts leaning in it.
			for sx in [-0.95, 0.95]:
				_box(n, Vector3(0.1, 1.6, 0.1), Vector3(sx, 0.8, 0), wood)
			for y in [0.55, 1.4]:
				_box(n, Vector3(2.0, 0.07, 0.08), Vector3(0, y, 0), wood)
			for k in 7:
				var x := -0.78 + k * 0.26
				if k % 3 == 0:
					# A spear: a long haft and a leaf of steel.
					_cyl(n, 0.022, 0.022, 2.1, Vector3(x, 1.05, 0.1), _mat(Color(0.36, 0.27, 0.16)), Vector3(-0.08, 0, 0), 6)
					_box(n, Vector3(0.05, 0.28, 0.012), Vector3(x, 2.2, 0.0), steel, Vector3(-0.08, 0, 0))
				else:
					# A sword point down: blade, cross-guard, grip and pommel.
					_box(n, Vector3(0.045, 0.85, 0.01), Vector3(x, 0.55, 0.1), steel, Vector3(-0.1, 0, 0))
					_box(n, Vector3(0.2, 0.03, 0.03), Vector3(x, 1.0, 0.06), dark, Vector3(-0.1, 0, 0))
					_cyl(n, 0.017, 0.017, 0.2, Vector3(x, 1.12, 0.05), _mat(Color(0.3, 0.18, 0.1)), Vector3(-0.1, 0, 0), 6)
					_cyl(n, 0.03, 0.03, 0.04, Vector3(x, 1.24, 0.04), steel, Vector3(-0.1, 0, 0), 8)
			# An armour stand beside it: a cross of wood wearing a mail shirt and a helm.
			var stand := Node3D.new(); n.add_child(stand); stand.position = Vector3(1.6, 0, 0.2)
			_box(stand, Vector3(0.08, 1.55, 0.08), Vector3(0, 0.78, 0), wood)
			_box(stand, Vector3(0.75, 0.07, 0.07), Vector3(0, 1.38, 0), wood)
			var mail := _mat(Color(0.62, 0.63, 0.66), 0.5); mail.metallic = 0.75
			_cyl(stand, 0.26, 0.3, 0.72, Vector3(0, 1.02, 0), mail, Vector3.ZERO, 14)
			for sx in [-0.3, 0.3]:
				_cyl(stand, 0.11, 0.13, 0.12, Vector3(sx, 1.36, 0), steel, Vector3(0, 0, PI * 0.5), 10)
			_cyl(stand, 0.13, 0.15, 0.2, Vector3(0, 1.62, 0), steel, Vector3.ZERO, 14)
			_cyl(stand, 0.2, 0.2, 0.02, Vector3(0, 1.53, 0), steel, Vector3.ZERO, 14)
		"tailor":
			# A rail on two stands with clothes hung from it in a dozen colours.
			for sx in [-1.0, 1.0]:
				_box(n, Vector3(0.07, 1.8, 0.07), Vector3(sx, 0.9, 0), wood)
				_box(n, Vector3(0.5, 0.06, 0.06), Vector3(sx, 0.03, 0), wood)
			_cyl(n, 0.02, 0.02, 2.0, Vector3(0, 1.75, 0), dark, Vector3(0, 0, PI * 0.5), 6)
			var cols := [Color(0.1, 0.17, 0.11), Color(0.58, 0.19, 0.21), Color(0.85, 0.85, 0.82), Color(0.06, 0.06, 0.09), Color(0.3, 0.23, 0.16), Color(0.5, 0.36, 0.08), Color(0.12, 0.2, 0.42), Color(0.45, 0.1, 0.3)]
			for k in cols.size():
				var x := -0.85 + k * 0.24
				var cloth := _mat(cols[k], 1.0)
				# Each hung facing out, fanned a little, a shirt's shoulders over a dress's length.
				var hgt := 1.05 + (k % 3) * 0.12
				_box(n, Vector3(0.3, hgt, 0.04), Vector3(x, 1.72 - hgt * 0.5, (k % 2) * 0.06), cloth, Vector3(0, 0.3 * (k % 2 * 2 - 1), 0))
				_box(n, Vector3(0.36, 0.08, 0.05), Vector3(x, 1.68, (k % 2) * 0.06), cloth, Vector3(0, 0.3 * (k % 2 * 2 - 1), 0))
			# A long mirror in a frame, a little apart, tilted back.
			var m := Node3D.new(); n.add_child(m); m.position = Vector3(1.7, 0, 0.35); m.rotation = Vector3(-0.08, -0.4, 0)
			_box(m, Vector3(0.7, 1.75, 0.06), Vector3(0, 0.95, 0), wood)
			var glass := _mat(Color(0.75, 0.78, 0.82), 0.04); glass.metallic = 1.0
			_box(m, Vector3(0.58, 1.6, 0.02), Vector3(0, 0.95, 0.035), glass)
			_box(m, Vector3(0.6, 0.06, 0.5), Vector3(0, 0.03, -0.1), wood)
		"study":
			# A table with books open and stacked, a lantern, a stool.
			_box(n, Vector3(1.5, 0.07, 0.8), Vector3(0, 0.78, 0), wood)
			for sx in [-0.65, 0.65]:
				for sz in [-0.32, 0.32]:
					_box(n, Vector3(0.07, 0.76, 0.07), Vector3(sx, 0.38, sz), wood)
			var bc := [Color(0.45, 0.12, 0.1), Color(0.12, 0.25, 0.15), Color(0.15, 0.15, 0.35), Color(0.4, 0.3, 0.12)]
			for k in 4:
				_box(n, Vector3(0.3, 0.06, 0.22), Vector3(-0.5, 0.845 + k * 0.062, -0.1), _mat(bc[k]), Vector3(0, 0.15 * k, 0))
			# An open book: two pale pages on a cover.
			_box(n, Vector3(0.46, 0.02, 0.32), Vector3(0.1, 0.825, 0.05), _mat(Color(0.3, 0.12, 0.08)))
			for sx in [-0.11, 0.11]:
				_box(n, Vector3(0.21, 0.015, 0.29), Vector3(0.1 + sx, 0.842, 0.05), _mat(Color(0.88, 0.84, 0.72), 1.0), Vector3(0, 0, -sx * 0.6))
			var lantern := _mat(Color(1.0, 0.8, 0.45)); lantern.emission_enabled = true; lantern.emission = Color(1.0, 0.7, 0.35); lantern.emission_energy_multiplier = 2.0
			_box(n, Vector3(0.12, 0.18, 0.12), Vector3(0.55, 0.92, -0.15), lantern)
			var lt := OmniLight3D.new(); lt.light_color = Color(1.0, 0.75, 0.4); lt.light_energy = 1.2; lt.omni_range = 4.0
			lt.position = Vector3(0.55, 1.05, -0.15); n.add_child(lt)
			_cyl(n, 0.2, 0.2, 0.05, Vector3(0, 0.48, 0.7), wood, Vector3.ZERO, 10)
			for k in 3:
				var a := k * TAU / 3.0
				_box(n, Vector3(0.05, 0.46, 0.05), Vector3(sin(a) * 0.14, 0.23, 0.7 + cos(a) * 0.14), wood)

	bake(n)
static func props(g: Node3D) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 41
	var wood := _mat(Color(0.16, 0.11, 0.07))
	var trees := Map.trees()
	for ti in trees.size():
		var t: Dictionary = trees[ti]
		var at := _ground(t.x, t.z)
		if t.get("gone", false):
			continue
		# Each prop in a node of its own ("prop_<index>"), so what a fight does to it (a
		# torch knocked flat, a crate shoved or burnt) can be shown on it alone (Env).
		var pn := Node3D.new(); pn.name = "prop_%d" % ti; g.add_child(pn)
		match t.get("prop", ""):
			"fire":
				# In a node of its own, so a weave that puts it out can take its flame.
				var fn := Node3D.new(); fn.name = "propfire_%d" % ti; g.add_child(fn)
				fire(fn, at)
			"torch": torch(pn, at)
			"crate":
				crate(pn, at, rng); pn.get_child(pn.get_child_count() - 1).rotation.y = t.yaw
			"barrel":
				barrel(pn, at, rng, t.get("lying", false)); pn.get_child(pn.get_child_count() - 1).rotation.y = t.yaw
			"sacks": sacks(pn, at, rng, t.get("count", 3))
			"armoury", "tailor", "study": station(pn, at, t.prop, t.yaw)
			"bale": bale(pn, at, t.yaw)
			"stake":
				# Driven in at the near end, leaning out at whatever comes.
				_box(pn, Vector3(0.09, 2.0, 0.09), at + Vector3(0, 0.6, 0), wood, Vector3(-0.85, t.yaw, 0))
			"banner", "banner_camp":
				var hgt: float = t.h
				_box(pn, Vector3(0.1, hgt, 0.1), at + Vector3(0, hgt * 0.5, 0), wood)
				# The cloth streams downwind from the pole and waves in it.
				var wv := Wind.way("camp" if t.prop == "banner_camp" else Map.id)
				var fl := Node3D.new(); pn.add_child(fl)
				fl.position = at + Vector3(0, hgt - 1.0, 0)
				fl.rotation.y = atan2(wv.x, wv.z) - PI * 0.5
				var q := QuadMesh.new(); q.size = Vector2(1.3, 1.6); q.subdivide_width = 10; q.subdivide_depth = 4
				var fm := ShaderMaterial.new(); fm.shader = preload("res://shaders/flag.gdshader")
				fm.set_shader_parameter("cloth", Color(0.55, 0.1, 0.08) if t.prop == "banner" else Color(0.5, 0.09, 0.07))
				var qi := MeshInstance3D.new(); qi.mesh = q; qi.material_override = fm; fl.add_child(qi)
				qi.position = Vector3(0.7, 0, 0)
		# Each prop's boards, staves and stones as one mesh per material (it moves, falls
		# and goes as a whole node, so nothing needs the pieces). Not a banner: its cloth
		# waves in its own space.
		if t.get("prop", "") in ["crate", "barrel", "sacks", "bale", "stake", "torch"]:
			bake(pn)
		elif t.get("prop", "") == "fire":
			bake(g.get_node("propfire_%d" % ti))
		# Drawn as it stands now (someone joining a fight already going): lying where it
		# fell, put out, burning.
		if t.get("fallen", false):
			var pivot := Node3D.new(); pivot.name = "pivot"; pn.add_child(pivot); pivot.position = at
			for c in pn.get_children():
				if c != pivot and c is Node3D:
					var gt: Transform3D = (c as Node3D).transform
					pn.remove_child(c); pivot.add_child(c)
					(c as Node3D).transform = Transform3D(Basis.IDENTITY, -at) * gt
			var fy := float(t.get("fall_yaw", 0.0))
			pivot.basis = Basis(Vector3(cos(fy), 0, -sin(fy)), PI * 0.47)
		if t.get("out", false) and t.get("prop", "") == "torch":
			for c in pn.find_children("*", "", true, false):
				if c is GPUParticles3D or c is OmniLight3D:
					c.queue_free()
		if t.has("burn_until"):
			var f := Weavefx.flame(18, 0.35, 1.0)
			pn.add_child(f); f.position = at + Vector3(0, 0.4, 0)

## A cask: staves bulging at the middle, two iron hoops.
static func barrel(g: Node3D, at: Vector3, rng: RandomNumberGenerator, lying := false) -> void:
	var n := Node3D.new(); g.add_child(n); n.position = at; n.rotation.y = rng.randf() * TAU
	var k := rng.randf_range(0.85, 1.1)
	var wood := _mat(Color(0.3, 0.2, 0.11) * rng.randf_range(0.8, 1.1)); var iron := _mat(Color(0.09, 0.09, 0.1), 0.6)
	var b := Node3D.new(); n.add_child(b)
	if lying:
		b.rotation.z = PI * 0.5; b.position.y = 0.33 * k
	_cyl(b, 0.27 * k, 0.33 * k, 0.42 * k, Vector3(0, 0.21 * k, 0), wood)
	_cyl(b, 0.33 * k, 0.27 * k, 0.42 * k, Vector3(0, 0.63 * k, 0), wood)
	_cyl(b, 0.25 * k, 0.25 * k, 0.02, Vector3(0, 0.83 * k, 0), _mat(Color(0.2, 0.13, 0.07)))
	for y in [0.2, 0.64]:
		_cyl(b, 0.325 * k, 0.325 * k, 0.05, Vector3(0, y * k, 0), iron)
	bake(n)

## A packing crate: boards with a frame of battens and one across each face.
static func crate(g: Node3D, at: Vector3, rng: RandomNumberGenerator) -> void:
	var n := Node3D.new(); g.add_child(n); n.position = at; n.rotation.y = rng.randf() * TAU
	var w := rng.randf_range(0.6, 0.95); var h := rng.randf_range(0.5, 0.75); var d := rng.randf_range(0.55, 0.8)
	var board := _mat(Color(0.42, 0.31, 0.19) * rng.randf_range(0.8, 1.1)); var batten := _mat(Color(0.24, 0.17, 0.1))
	_box(n, Vector3(w, h, d), Vector3(0, h * 0.5, 0), board)
	var t := 0.06
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(n, Vector3(t, h + 0.02, t), Vector3(sx * (w - t) * 0.5, h * 0.5, sz * (d - t) * 0.5) * Vector3(1.03, 1, 1.03), batten)
	for sy in [0.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(n, Vector3(w + 0.03, t, t), Vector3(0, sy * (h - t) + t * 0.5, sz * (d - t) * 0.515), batten)
		for sx in [-1.0, 1.0]:
			_box(n, Vector3(t, t, d + 0.03), Vector3(sx * (w - t) * 0.515, sy * (h - t) + t * 0.5, 0), batten)
	for sz in [-1.0, 1.0]:
		_box(n, Vector3(t, sqrt(w * w + h * h) - 0.1, 0.03), Vector3(0, h * 0.5, sz * d * 0.51), batten, Vector3(0, 0, atan2(w, h)))
	bake(n)

## Sacks of grain slumped on one another.
static func sacks(g: Node3D, at: Vector3, rng: RandomNumberGenerator, count := 3) -> void:
	var cloth := _mat(Color(0.52, 0.45, 0.32) * rng.randf_range(0.85, 1.05), 1.0)
	for i in count:
		var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 10; s.rings = 6
		var mi := MeshInstance3D.new(); mi.mesh = s; mi.material_override = cloth
		var top := i == count - 1 and count > 2
		mi.position = at + (Vector3(0, 0.42, 0) if top else Vector3((i - (count - 2) * 0.5) * 0.62, 0.17, rng.randf_range(-0.1, 0.1)))
		mi.scale = Vector3(rng.randf_range(0.75, 0.9), 0.36, rng.randf_range(0.5, 0.6))
		mi.rotation = Vector3(0, rng.randf_range(-0.5, 0.5), rng.randf_range(-0.12, 0.12))
		g.add_child(mi)

## A bale of hay.
static func bale(g: Node3D, at: Vector3, yaw: float) -> void:
	var n := Node3D.new(); g.add_child(n); n.position = at; n.rotation.y = yaw
	_box(n, Vector3(1.1, 0.5, 0.6), Vector3(0, 0.25, 0), _mat(Color(0.62, 0.5, 0.22), 1.0))
	for sx in [-0.3, 0.3]:
		_box(n, Vector3(0.03, 0.52, 0.62), Vector3(sx, 0.25, 0), _mat(Color(0.3, 0.22, 0.1)))
	bake(n)

## A practice post: a man-high pell, hacked about, bound in rope where blows
## land, a crossbar for arms and a straw-stuffed sack for a head.
static func practice_post(seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var n := Node3D.new()
	var wood := _mat(Color(0.3, 0.21, 0.13) * rng.randf_range(0.85, 1.1)); var rope := _mat(Color(0.55, 0.47, 0.3), 1.0)
	_cyl(n, 0.13, 0.11, 1.9, Vector3(0, 0.95, 0), wood, Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03)), 8)
	_cyl(n, 0.2, 0.15, 0.25, Vector3(0, 0.12, 0), _mat(Color(0.2, 0.19, 0.18)), Vector3.ZERO, 7)
	_cyl(n, 0.145, 0.14, 0.5, Vector3(0, 1.2, 0), rope, Vector3.ZERO, 10)
	_cyl(n, 0.05, 0.045, 1.2, Vector3(0, 1.5, 0), wood, Vector3(0, rng.randf_range(-0.3, 0.3), PI * 0.5 + rng.randf_range(-0.08, 0.08)), 6)
	var s := SphereMesh.new(); s.radius = 0.17; s.height = 0.4; s.radial_segments = 10; s.rings = 6
	var head := MeshInstance3D.new(); head.mesh = s; head.material_override = _mat(Color(0.5, 0.43, 0.3), 1.0); head.position = Vector3(0, 2.02, 0)
	n.add_child(head)
	_cyl(n, 0.1, 0.12, 0.05, Vector3(0, 1.84, 0), rope, Vector3.ZERO, 8)
	return n

## A ridge tent: canvas over a pole, the flap open and dark inside.
static func tent(g: Node3D, at: Vector3, yaw: float, rng: RandomNumberGenerator, k := 1.0) -> void:
	var n := Node3D.new(); g.add_child(n); n.position = at; n.rotation.y = yaw
	var canvas := _mat(Color(0.6, 0.55, 0.44) * rng.randf_range(0.8, 1.05), 1.0)
	var pr := PrismMesh.new(); pr.size = Vector3(2.6 * k, 1.9 * k, 3.4 * k)
	var mi := MeshInstance3D.new(); mi.mesh = pr; mi.material_override = canvas; mi.position.y = 0.95 * k
	n.add_child(mi)
	var dark := PrismMesh.new(); dark.size = Vector3(1.0 * k, 1.5 * k, 0.05)
	var d := MeshInstance3D.new(); d.mesh = dark; d.material_override = _mat(Color(0.04, 0.035, 0.03)); d.position = Vector3(0, 0.75 * k, 1.7 * k + 0.01)
	n.add_child(d)
	var wood := _mat(Color(0.22, 0.15, 0.09))
	for sz: float in [-1.0, 1.0]:
		_box(n, Vector3(0.07, 2.1 * k, 0.07), Vector3(0, 1.05 * k, sz * 1.72 * k), wood)
		# Guy ropes from the pole top down and out to pegs (the top leans in, over
		# the ridge; it used to lean out, the rope upside down).
		for sx: float in [-1.0, 1.0]:
			_box(n, Vector3(0.02, 2.9 * k, 0.02), Vector3(sx * 0.95 * k, 1.05 * k, sz * 2.1 * k), _mat(Color(0.5, 0.44, 0.3)), Vector3(sz * -0.25, 0, sx * 0.72))
			_box(n, Vector3(0.05, 0.25, 0.05), Vector3(sx * 1.9 * k, 0.08, sz * 2.48 * k), wood)
	bake(n)

## What stands about the camp behind the doorways' ground: tents, the stores by
## the fire, logs to sit on, a banner.
static func camp(g: Node3D) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 29
	var wood := _mat(Color(0.2, 0.14, 0.09))
	for w in Map.walls():
		if w.look == "tent":
			tent(g, _ground(w.x, w.z), w.yaw, rng, w.k)
		elif w.look == "log":
			_cyl(g, 0.17, 0.15, 1.7, _ground(w.x, w.z) + Vector3(0, 0.16, 0), wood, Vector3(PI * 0.5, w.rot, 0), 8)
	props(g)
	palisade(g, CAMP_WALL, rng)

## How far the camp's ground reaches before its palisade (camp.gd keeps you inside).
const CAMP_WALL := 42.0

## A ring of sharpened stakes round the camp: where it ends, seen from anywhere in it.
static func palisade(g: Node3D, r: float, rng: RandomNumberGenerator) -> void:
	var stake := CylinderMesh.new(); stake.top_radius = 0.04; stake.bottom_radius = 0.17; stake.height = 2.8; stake.radial_segments = 6; stake.rings = 1
	stake.material = _mat(Color(0.25, 0.18, 0.11))
	var xfs := []
	var n := int(TAU * r / 0.34)
	for i in n:
		var a := TAU * i / n
		var at := Vector3(sin(a) * r, 0, cos(a) * r)
		var hgt := rng.randf_range(0.85, 1.12)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * TAU, rng.randf_range(-0.05, 0.05))).scaled(Vector3(1, hgt, 1))
		xfs.append(Transform3D(b, _ground(at.x, at.z) + Vector3(0, 1.4 * hgt - 0.3, 0)))
	_multi(g, stake, xfs, true)
	# A rail lashed along the inside, at waist height and near the top.
	var rails := []
	var rail := CylinderMesh.new(); rail.top_radius = 0.06; rail.bottom_radius = 0.06; rail.height = 1.0; rail.radial_segments = 5; rail.rings = 1
	rail.material = _mat(Color(0.22, 0.16, 0.1))
	var segs := 120
	for i in segs:
		var a0 := TAU * i / segs; var a1 := TAU * (i + 1) / segs
		var p0 := Vector3(sin(a0), 0, cos(a0)) * (r - 0.22); var p1 := Vector3(sin(a1), 0, cos(a1)) * (r - 0.22)
		for y in [0.9, 2.0]:
			var q0 := _ground(p0.x, p0.z) + Vector3(0, y, 0); var q1 := _ground(p1.x, p1.z) + Vector3(0, y, 0)
			var d := q1 - q0
			var bb := Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1))
			rails.append(Transform3D(bb, (q0 + q1) * 0.5))
	_multi(g, rail, rails, true)

## The training yard: a rail fence round the ground, with what a yard has at its
## edges. Nothing here is solid, so it is all kept out of the way of the fighting.
static func yard(g: Node3D) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 19
	var wood := _mat(Color(0.27, 0.19, 0.11))
	var c := Vector3(0, 0, -6.0); var r := 21.0; var n := 30
	for i in n:
		var a0 := i * TAU / n; var a1 := (i + 1) * TAU / n
		var p0 := _ground(c.x + sin(a0) * r, c.z + cos(a0) * r); var p1 := _ground(c.x + sin(a1) * r, c.z + cos(a1) * r)
		_box(g, Vector3(0.11, 1.25, 0.11), p0 + Vector3(0, 0.55, 0), wood, Vector3(rng.randf_range(-0.05, 0.05), a0, rng.randf_range(-0.05, 0.05)))
		if i == 0 or i == n - 1:
			continue   # the gate, behind where you come in
		var mid := (p0 + p1) * 0.5; var d := p1 - p0
		for y in [0.45, 0.9]:
			var rail := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.07, 0.09, d.length() + 0.15)
			rail.mesh = b; rail.material_override = wood; g.add_child(rail)
			rail.look_at_from_position(mid + Vector3(0, y + rng.randf_range(-0.03, 0.03), 0), p1 + Vector3(0, y, 0), Vector3.UP)
	# Archery butts on the far side.
	for i in 3:
		var a := PI + (i - 1) * 0.16
		var p := _ground(c.x + sin(a) * (r - 2.0), c.z + cos(a) * (r - 2.0))
		var t := Node3D.new(); g.add_child(t); t.position = p; t.rotation.y = a + PI
		_cyl(t, 0.62, 0.62, 0.28, Vector3(0, 1.05, 0), _mat(Color(0.66, 0.56, 0.3), 1.0), Vector3(PI * 0.5 - 0.15, 0, 0), 18)
		_cyl(t, 0.4, 0.4, 0.29, Vector3(0, 1.05, 0), _mat(Color(0.75, 0.72, 0.62), 1.0), Vector3(PI * 0.5 - 0.15, 0, 0), 18)
		_cyl(t, 0.14, 0.14, 0.3, Vector3(0, 1.05, 0), _mat(Color(0.5, 0.1, 0.08)), Vector3(PI * 0.5 - 0.15, 0, 0), 12)
		for sx in [-0.4, 0.4]:
			_box(t, Vector3(0.07, 1.7, 0.07), Vector3(sx, 0.8, -0.3), wood, Vector3(-0.3, 0, 0))
		_box(t, Vector3(0.07, 1.7, 0.07), Vector3(0, 0.75, -0.75), wood, Vector3(0.45, 0, 0))
	# A weapon rack, bales, a water butt and a bench along the sides.
	for side: float in [-1.0, 1.0]:
		var a: float = side * 1.35
		var p := _ground(c.x + sin(a) * (r - 1.5), c.z + cos(a) * (r - 1.5))
		var rack := Node3D.new(); g.add_child(rack); rack.position = p; rack.rotation.y = a + PI
		for sx in [-0.9, 0.9]:
			_box(rack, Vector3(0.09, 1.5, 0.09), Vector3(sx, 0.75, 0), wood)
		for y in [0.5, 1.35]:
			_box(rack, Vector3(1.9, 0.07, 0.07), Vector3(0, y, 0), wood)
		for k in 6:
			var x := -0.7 + k * 0.28
			_cyl(rack, 0.02, 0.02, 1.6 + (k % 3) * 0.25, Vector3(x, 0.85 + (k % 3) * 0.12, 0.12), _mat(Color(0.36, 0.27, 0.16)), Vector3(-0.1, 0, 0), 5)
			if k % 2 == 0:
				_box(rack, Vector3(0.05, 0.3, 0.015), Vector3(x, 1.78 + (k % 3) * 0.24, 0.04), _mat(Color(0.45, 0.46, 0.5), 0.4), Vector3(-0.1, 0, 0))
		for k in 3:
			var a2: float = a + side * (0.2 + (k if k < 2 else 0.5) * 0.085)
			bale(g, _ground(c.x + sin(a2) * (r - 1.2), c.z + cos(a2) * (r - 1.2)) + Vector3(0, 0.5 if k == 2 else 0.0, 0), a2 + PI * 0.5)
		barrel(g, _ground(c.x + sin(a - side * 0.14) * (r - 1.2), c.z + cos(a - side * 0.14) * (r - 1.2)), rng)
		var bp := _ground(c.x + sin(a - side * 0.3) * (r - 1.4), c.z + cos(a - side * 0.3) * (r - 1.4))
		var bench := Node3D.new(); g.add_child(bench); bench.position = bp; bench.rotation.y = a - side * 0.3 + PI
		_box(bench, Vector3(1.8, 0.07, 0.32), Vector3(0, 0.45, 0), wood)
		for sx in [-0.75, 0.75]:
			_box(bench, Vector3(0.08, 0.45, 0.28), Vector3(sx, 0.22, 0), wood)

## The caravan's ground: a fire in the middle of the ring and a few bales and casks.
static func wagon_ring(g: Node3D) -> void:
	walls(g)
	props(g)

## The ponds and streams of the map (Map.water): a flat sheet of water at each
## one's surface, a disc at each end and a strip between for a stream. (The wet
## bank round each is the ground shader's: Terrain.build_mesh tells it where.)
static func water(g: Node3D) -> void:
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/water.gdshader")
	for w: Dictionary in Map.water():
		var a := Vector3(w.x1, w.y, w.z1); var b := Vector3(w.x2, w.y, w.z2)
		for c in [a, b] if a.distance_to(b) > 0.1 else [a]:
			var cm := CylinderMesh.new(); cm.top_radius = w.r + 0.3; cm.bottom_radius = w.r + 0.3; cm.height = 0.02; cm.radial_segments = 48; cm.rings = 1
			var mi := MeshInstance3D.new(); mi.mesh = cm; mi.material_override = sm; mi.position = c
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(mi)
		if a.distance_to(b) > 0.1:
			var qm := BoxMesh.new(); qm.size = Vector3((w.r + 0.3) * 2.0, 0.02, a.distance_to(b))
			var mi2 := MeshInstance3D.new(); mi2.mesh = qm; mi2.material_override = sm
			mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(mi2)
			mi2.look_at_from_position((a + b) * 0.5, b, Vector3.UP)

static func tarwins_gap(g: Node3D, night := false) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var stone := _mat(Color(0.2, 0.19, 0.18))
	var wood := _mat(Color(0.16, 0.11, 0.07))
	var z0 := Map.line_z()
	var w := Map.half_width(z0)
	walls(g)
	props(g)
	# Boulders shed by the cliffs, kept to the edges of the pass.
	var rocks: Array = []
	for i in 40:
		var z := rng.randf_range(-Map.m.length, Map.m.back)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var bx := side * (Map.half_width(z) + rng.randf_range(-0.5, 3.0))
		var s := rng.randf_range(0.6, 2.4)
		rocks.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(s, s * rng.randf_range(0.55, 0.9), s * rng.randf_range(0.7, 1.3))), _ground(bx, z) + Vector3(0, s * 0.15, 0)))
	# Fallen rock is angular: a ball of very few faces, turned and squashed.
	var rm := SphereMesh.new(); rm.radius = 0.6; rm.height = 1.1; rm.radial_segments = 5; rm.rings = 2
	rm.material = _mat(Color(0.24, 0.225, 0.2))
	_multi(g, rm, rocks, true)

# --- scatter: grass, loose stone, dead trees ---------------------------------------------

static func _tuft_mesh() -> ArrayMesh:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var col := PackedColorArray()
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for b in 11:
		var a := rng.randf() * TAU; var lean := rng.randf_range(0.05, 0.3); var hgt := rng.randf_range(0.16, 0.38)
		var base := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.14)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.022
		var tip := base + Vector3(cos(a) * lean, hgt, sin(a) * lean)
		var shade := Color(rng.randf(), 0, 0)
		for p in [[base - side, 0.0], [base + side, 0.0], [tip, 1.0]]:
			v.append(p[0]); uv.append(Vector2(0.5, p[1])); col.append(shade)
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/grass.gdshader")
	m.surface_set_material(0, mat)
	return m

static func _multi(g: Node3D, mesh: Mesh, xfs: Array, shadows := false) -> void:
	# Quality: grass is thinned by taking every other (or every third) tuft.
	var mat0 := mesh.surface_get_material(0) if mesh is ArrayMesh and mesh.get_surface_count() > 0 else null
	if mat0 is ShaderMaterial and (mat0 as ShaderMaterial).shader.resource_path.ends_with("grass.gdshader") and Settings.grass_stride() > 1:
		var keep := []
		for i in range(0, xfs.size(), Settings.grass_stride()):
			keep.append(xfs[i])
		xfs = keep
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
	if mat0 is ShaderMaterial and (mat0 as ShaderMaterial).shader.resource_path.ends_with("grass.gdshader"):
		mi.layers = 1 | 4    # the ground's layer (Terrain.build_mesh)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)

## A leafless tree: this close to the Blight nothing is in leaf. Built as one mesh
## (trunk, limbs and twigs together): as separate pieces, each tree was a dozen and
## more draw calls in every shadow cascade.
static func dead_tree(g: Node3D, at: Vector3, rng: RandomNumberGenerator, hgt := 5.0) -> void:
	if _bark == null:
		_bark = _mat(Color(0.12, 0.1, 0.085))
	var root := MeshInstance3D.new(); g.add_child(root); root.position = at; root.rotation.y = rng.randf() * TAU
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each limb: a tapered cylinder standing on `from` (in its parent's frame), along
	# `dir`; returns its own frame, for what grows from it.
	var limb := func(parent: Transform3D, from: Vector3, dir: Vector3, len: float, r: float) -> Transform3D:
		var c := CylinderMesh.new()
		c.top_radius = r * 0.45; c.bottom_radius = r; c.height = len; c.radial_segments = 6; c.rings = 1
		var frame := parent * Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), from)
		st.append_from(c, 0, frame * Transform3D(Basis.IDENTITY, Vector3(0, len * 0.5, 0)))
		return frame
	var trunk: Transform3D = limb.call(Transform3D.IDENTITY, Vector3.ZERO, Vector3(rng.randf_range(-0.15, 0.15), 1, rng.randf_range(-0.15, 0.15)), hgt, 0.3)
	for i in rng.randi_range(4, 7):
		var y := hgt * rng.randf_range(0.4, 0.98)
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), rng.randf_range(0.3, 0.9), sin(a))
		var len := rng.randf_range(1.0, 2.4)
		var br: Transform3D = limb.call(trunk, Vector3(0, y, 0), d, len, 0.09)
		for k in 2:
			var a2 := rng.randf() * TAU
			limb.call(br, Vector3(0, len * rng.randf_range(0.5, 0.95), 0), Vector3(cos(a2), 0.8, sin(a2)), len * 0.5, 0.04)
	root.mesh = st.commit()
	root.material_override = _bark

static var _bark: StandardMaterial3D

## Dress whatever map is loaded: grass where the ground is flat and off the road,
## stones everywhere, dead trees at the margins.
static func scatter(g: Node3D, tree: SceneTree = null) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 23
	var patch := FastNoiseLite.new(); patch.seed = 5; patch.frequency = 0.05
	var gap := Map.corridor()
	var camp := Map.id == "open" and Terrain.amp < 0.5
	var grass: Array = []; var stones: Array = []
	# Over the whole walkable ground (the camp only its own clearing), as thick as ever.
	var ex: Rect2 = Rect2(-46, -46, 92, 92) if camp else Map.extents().grow(3.0)
	var tries := int(clampf(60000.0 * ex.get_area() / 12900.0, 20000.0, 150000.0))
	for i in tries:
		if tree and i % 4000 == 0:
			await tree.process_frame
		var x := rng.randf_range(ex.position.x, ex.end.x); var z := rng.randf_range(ex.position.y, ex.end.y)
		if Map.bound_dist(x, z) > 1.5 or (gap and absf(x) < 3.5):
			continue
		# Keep a clearing where the camp's character stands.
		if not gap and Vector2(x, z).length() < 3.0:
			continue
		if patch.get_noise_2d(x, z) < -0.05 or Terrain.normal(x, z).y < 0.9 or Map.water_depth(x, z) > 0:
			continue
		var s := rng.randf_range(0.7, 1.5)
		grass.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.3), s)), _ground(x, z)))
	_multi(g, _tuft_mesh(), grass)
	var stone := SphereMesh.new(); stone.radius = 0.5; stone.height = 0.8; stone.radial_segments = 7; stone.rings = 4
	stone.material = _mat(Color(0.23, 0.22, 0.2))
	for i in int(900.0 * tries / 60000.0):
		var x := rng.randf_range(ex.position.x, ex.end.x); var z := rng.randf_range(ex.position.y, ex.end.y)
		if Map.bound_dist(x, z) > 4.0 or Map.water_depth(x, z) > 0:
			continue
		# Bigger stones gather at the foot of the cliffs; the road is kept clear.
		var edge := 0.0 if camp else smoothstep(-6.0, 0.0, Map.bound_dist(x, z))
		if absf(x) < 4.0 and gap:
			continue
		var s := rng.randf_range(0.12, 0.4) + edge * rng.randf_range(0.2, 1.3)
		var b := Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(s, s * rng.randf_range(0.5, 0.9), s * rng.randf_range(0.7, 1.3)))
		stones.append(Transform3D(b, _ground(x, z) + Vector3(0, s * 0.12, 0)))
	_multi(g, stone, stones, true)
	# Trees stand where the map says, because the sim collides with them there.
	for t in Map.trees():
		if t.has("prop"):
			continue
		if tree:
			await tree.process_frame
		dead_tree(g, _ground(t.x, t.z) - Vector3(0, 0.2, 0), rng, t.h)
