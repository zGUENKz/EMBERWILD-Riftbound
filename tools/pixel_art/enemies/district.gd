extends SceneTree

var mats := {}
var tris := {}

func mat(hex: String, glow := false, grain := 0.16) -> StandardMaterial3D:
	var metal := 0.8 if hex in ["#b8893e", "#d9b36a", "#5c6770"] else 0.0
	return pbr(hex, 0.38 if metal > 0.0 else 0.85, metal, 0.0, 1.6 if glow else 0.0)

func add(p: Node, mesh: Mesh, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.rotation_degrees = rot
	p.add_child(n)
	return n

func box(p, at, size, m, rot := Vector3.ZERO):
	var b := BoxMesh.new()
	b.size = size
	return add(p, b, at, m, rot)

## Tapered prism: low segment counts keep the faceted look.
func cyl(p, at, top, bottom, h, m, seg := 8, rot := Vector3.ZERO):
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg * 2
	c.rings = 1
	return add(p, c, at, m, rot)

func ball(p, at, r, m, seg := 8):
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = seg * 2
	s.rings = 8
	return add(p, s, at, m)

const SKIN := "#d2a47c"
const BRASS := "#b8893e"
const GOLD := "#d9b36a"
const IVORY := "#e6dcc0"
const LEATHER := "#7a4a2c"
const CHAR := "#2a2e35"
const STEEL := "#5c6770"
const INK := "#141820"

func legs(p, x, cloth, boot, h := 0.8):
	for s in [-1.0, 1.0]:
		cyl(p, Vector3(s * x, h / 2 + 0.05, 0), 0.11, 0.09, h, mat(cloth), 6)
		box(p, Vector3(s * x, 0.08, 0.05), Vector3(0.2, 0.16, 0.32), mat(boot))

func detective() -> Node3D:
	var p := Node3D.new()
	legs(p, 0.15, "#1d2430", "#3a2418")
	cyl(p, Vector3(0, 0.82, 0), 0.25, 0.42, 0.72, mat("#243650"), 8)          # coat skirt
	cyl(p, Vector3(0, 1.36, 0), 0.34, 0.25, 0.46, mat("#243650"), 8)          # chest
	cyl(p, Vector3(0, 1.11, 0), 0.265, 0.265, 0.09, mat(LEATHER), 8)          # belt
	box(p, Vector3(0, 1.11, 0.26), Vector3(0.12, 0.09, 0.04), mat(GOLD))
	box(p, Vector3(0, 0.82, 0.335), Vector3(0.05, 0.66, 0.02), mat(INK), Vector3(-13, 0, 0))
	for y in [1.24, 1.38, 1.5]:
		box(p, Vector3(0.09, y, 0.3 + (y - 1.2) * 0.06), Vector3(0.045, 0.045, 0.03), mat(GOLD))
	for s in [-1.0, 1.0]:
		box(p, Vector3(s * 0.13, 1.55, 0.22), Vector3(0.12, 0.2, 0.07), mat("#31486a"), Vector3(0, 0, s * 28))
	cyl(p, Vector3(0, 1.62, 0), 0.17, 0.2, 0.12, mat(IVORY), 8)               # scarf
	box(p, Vector3(-0.1, 1.42, 0.3), Vector3(0.11, 0.36, 0.04), mat(IVORY), Vector3(-6, 0, -8))
	ball(p, Vector3(0, 1.79, 0), 0.165, mat(SKIN))
	for s in [-1.0, 1.0]:
		box(p, Vector3(s * 0.06, 1.8, 0.155), Vector3(0.035, 0.025, 0.02), mat(INK))
	cyl(p, Vector3(0, 1.9, 0), 0.31, 0.31, 0.035, mat("#3b3430"), 12)         # hat
	cyl(p, Vector3(0, 2.0, 0), 0.14, 0.18, 0.18, mat("#3b3430"), 10)
	cyl(p, Vector3(0, 1.945, 0), 0.182, 0.184, 0.05, mat(BRASS), 10)
	# left arm: pistol
	cyl(p, Vector3(0.41, 1.28, 0), 0.1, 0.075, 0.62, mat("#243650"), 6, Vector3(0, 0, 10))
	ball(p, Vector3(0.47, 0.94, 0), 0.07, mat(LEATHER), 6)
	box(p, Vector3(0.48, 0.91, 0.14), Vector3(0.07, 0.1, 0.3), mat(STEEL))
	box(p, Vector3(0.48, 0.93, 0.3), Vector3(0.05, 0.05, 0.08), mat(GOLD))
	# right arm: vial injector gauntlet (the Vigor is equipment, not magic)
	cyl(p, Vector3(-0.41, 1.34, 0), 0.1, 0.085, 0.46, mat("#243650"), 6, Vector3(0, 0, -10))
	cyl(p, Vector3(-0.47, 1.03, 0), 0.115, 0.1, 0.34, mat(BRASS), 8, Vector3(0, 0, -10))
	cyl(p, Vector3(-0.58, 1.06, 0), 0.045, 0.045, 0.26, mat("#f2762e", true), 8, Vector3(0, 0, -10))
	for y in [0.92, 1.2]:
		cyl(p, Vector3(-0.58 + (y - 1.06) * 0.17, y, 0), 0.055, 0.055, 0.05, mat(STEEL), 8, Vector3(0, 0, -10))
	ball(p, Vector3(-0.51, 0.82, 0), 0.075, mat(SKIN), 6)
	# satchel and strap
	box(p, Vector3(0.3, 0.93, -0.22), Vector3(0.3, 0.3, 0.16), mat(LEATHER), Vector3(0, 30, 0))
	box(p, Vector3(0.02, 1.34, 0.31), Vector3(0.07, 0.72, 0.025), mat(LEATHER), Vector3(-4, 0, -36))
	box(p, Vector3(0.02, 1.34, -0.31), Vector3(0.07, 0.72, 0.025), mat(LEATHER), Vector3(4, 0, 36))
	return p

func merchant() -> Node3D:
	var p := Node3D.new()
	legs(p, 0.16, "#3b3026", "#2a1c14", 0.62)
	cyl(p, Vector3(0, 0.95, 0), 0.3, 0.36, 0.66, mat("#6b5238"), 8)
	box(p, Vector3(0, 0.86, 0.34), Vector3(0.4, 0.5, 0.05), mat("#3f6a63"))
	for x in [-0.11, 0.11]:
		box(p, Vector3(x, 0.8, 0.375), Vector3(0.15, 0.13, 0.03), mat(LEATHER))
	ball(p, Vector3(0, 1.45, 0.03), 0.18, mat(SKIN))
	cyl(p, Vector3(0, 1.32, 0.12), 0.14, 0.02, 0.2, mat("#b9b2a4"), 6)        # beard
	cyl(p, Vector3(0, 1.6, 0.03), 0.16, 0.2, 0.14, mat("#8c3b2c"), 8)
	for s in [-1.0, 1.0]:
		cyl(p, Vector3(s * 0.07, 1.48, 0.19), 0.045, 0.045, 0.04, mat(BRASS), 8, Vector3(90, 0, 0))
		cyl(p, Vector3(s * 0.4, 1.0, 0.03), 0.09, 0.075, 0.54, mat("#6b5238"), 6, Vector3(0, 0, s * 14))
		ball(p, Vector3(s * 0.47, 0.72, 0.03), 0.07, mat(SKIN), 6)
	# tall pack frame: the silhouette that says "shop"
	for s in [-1.0, 1.0]:
		box(p, Vector3(s * 0.34, 1.35, -0.34), Vector3(0.06, 1.5, 0.06), mat(BRASS))
	box(p, Vector3(0, 0.95, -0.45), Vector3(0.66, 0.42, 0.3), mat(LEATHER))
	box(p, Vector3(0, 1.38, -0.45), Vector3(0.58, 0.36, 0.28), mat("#8a6a42"))
	box(p, Vector3(0.05, 1.72, -0.45), Vector3(0.46, 0.28, 0.24), mat("#3f6a63"))
	cyl(p, Vector3(0, 2.02, -0.45), 0.13, 0.13, 0.78, mat("#a5503a"), 8, Vector3(0, 0, 90))
	box(p, Vector3(0.46, 1.62, -0.3), Vector3(0.14, 0.2, 0.14), mat("#ffc878", true))
	box(p, Vector3(0.46, 1.74, -0.3), Vector3(0.17, 0.04, 0.17), mat(BRASS))
	return p

func guard() -> Node3D:
	var p := Node3D.new()
	legs(p, 0.2, "#2f3b4a", INK, 0.78)
	cyl(p, Vector3(0, 0.98, 0), 0.26, 0.28, 0.3, mat(CHAR), 8)
	cyl(p, Vector3(0, 1.38, 0), 0.5, 0.28, 0.55, mat("#2f3b4a"), 8)
	box(p, Vector3(0, 1.4, 0.36), Vector3(0.44, 0.34, 0.1), mat(STEEL), Vector3(8, 0, 0))
	box(p, Vector3(0, 1.4, 0.43), Vector3(0.1, 0.24, 0.02), mat(GOLD))
	box(p, Vector3(0, 1.82, 0.02), Vector3(0.3, 0.26, 0.3), mat(STEEL))
	box(p, Vector3(0, 1.82, 0.175), Vector3(0.24, 0.05, 0.02), mat("#c93a2c", true))
	box(p, Vector3(0, 1.98, 0.02), Vector3(0.06, 0.09, 0.34), mat(BRASS))
	for s in [-1.0, 1.0]:
		box(p, Vector3(s * 0.55, 1.62, 0), Vector3(0.34, 0.2, 0.42), mat(BRASS), Vector3(0, 0, s * -18))
		cyl(p, Vector3(s * 0.6, 1.24, 0), 0.11, 0.09, 0.55, mat("#2f3b4a"), 6, Vector3(0, 0, s * 8))
		ball(p, Vector3(s * 0.65, 0.92, 0), 0.09, mat(INK), 6)
	box(p, Vector3(0.74, 1.05, 0.14), Vector3(0.09, 0.95, 0.56), mat("#39465a"))   # shield
	box(p, Vector3(0.8, 0.8, 0.14), Vector3(0.035, 0.07, 0.4), mat(GOLD))
	box(p, Vector3(0.8, 1.2, 0.14), Vector3(0.035, 0.2, 0.2), mat(GOLD), Vector3(45, 0, 0))
	cyl(p, Vector3(-0.66, 0.9, 0.3), 0.035, 0.035, 0.66, mat(INK), 6, Vector3(70, 0, 0))
	cyl(p, Vector3(-0.66, 1.0, 0.58), 0.06, 0.06, 0.16, mat("#3fd0e0", true), 6, Vector3(70, 0, 0))
	return p

func rifted() -> Node3D:
	var p := Node3D.new()
	legs(p, 0.15, "#4a4238", "#2a211a", 0.74)
	cyl(p, Vector3(0, 0.98, 0), 0.24, 0.26, 0.34, mat("#6d5f4a"), 8)
	# upper body is slid sideways from the hips: displaced by the Rift
	var up := Node3D.new()
	up.position = Vector3(0.17, 0.05, 0)
	up.rotation_degrees = Vector3(12, 0, -7)
	p.add_child(up)
	cyl(up, Vector3(0, 1.38, 0), 0.34, 0.24, 0.46, mat("#6d5f4a"), 7)
	box(up, Vector3(-0.1, 1.36, 0.29), Vector3(0.14, 0.34, 0.03), mat("#8c6f4a"))
	ball(up, Vector3(0.03, 1.77, 0.08), 0.17, mat("#6f6472"), 7)
	box(up, Vector3(-0.03, 1.79, 0.245), Vector3(0.05, 0.035, 0.02), mat("#f4f8ff", true))
	box(up, Vector3(0.11, 1.84, 0.2), Vector3(0.09, 0.14, 0.06), mat("#9a5be0", true), Vector3(20, 30, 25))
	cyl(up, Vector3(0.4, 1.2, 0.05), 0.09, 0.06, 0.74, mat("#9a8f98"), 6, Vector3(0, 0, 14))
	cyl(up, Vector3(-0.46, 1.32, 0), 0.16, 0.12, 0.42, mat("#433457"), 6, Vector3(0, 0, -30))
	cyl(up, Vector3(-0.62, 0.92, 0.1), 0.2, 0.09, 0.56, mat("#433457"), 5, Vector3(-12, 0, -6))
	for c in [[-0.66, 0.62, 0.16, 0.14], [-0.74, 0.95, 0.12, 0.1], [-0.5, 1.58, 0.0, 0.13], [-0.36, 1.66, -0.14, 0.09]]:
		cyl(up, Vector3(c[0], c[1], c[2]), 0.0, c[3] * 0.6, c[3] * 2.6, mat("#9a5be0", true), 4, Vector3(20, 40, 35 if c[1] > 1.2 else 160))
	for c in [[0.02, 1.13, 0.1, 0.11], [-0.3, 1.02, -0.05, 0.07], [0.52, 1.72, -0.1, 0.1], [-0.6, 1.9, 0.1, 0.06]]:
		box(p, Vector3(c[0], c[1], c[2]), Vector3.ONE * c[3], mat("#9a5be0", true), Vector3(30, 40, 20))
	return p

func warden() -> Node3D:
	var p := Node3D.new()
	# three stabiliser legs, like a surveyor's tripod
	for a in [0.0, 130.0, 230.0]:
		var leg := Node3D.new()
		leg.rotation_degrees.y = a
		p.add_child(leg)
		cyl(leg, Vector3(0, 0.95, 0.42), 0.13, 0.1, 0.85, mat(STEEL), 6, Vector3(-40, 0, 0))
		ball(leg, Vector3(0, 0.66, 0.7), 0.15, mat(BRASS), 6)
		cyl(leg, Vector3(0, 0.34, 0.78), 0.1, 0.07, 0.66, mat(CHAR), 6, Vector3(-12, 0, 0))
		cyl(leg, Vector3(0, 0.05, 0.85), 0.12, 0.22, 0.1, mat(BRASS), 6)
	cyl(p, Vector3(0, 1.25, 0), 0.34, 0.2, 0.28, mat(CHAR), 10)
	cyl(p, Vector3(0, 1.82, 0), 0.62, 0.42, 0.9, mat("#31505a"), 10)         # boiler torso
	for y in [1.45, 2.245]:
		cyl(p, Vector3(0, y, 0), 0.66 if y > 2 else 0.48, 0.66 if y > 2 else 0.48, 0.1, mat(BRASS), 10)
	cyl(p, Vector3(0, 1.85, 0.53), 0.27, 0.27, 0.1, mat(BRASS), 8, Vector3(90, 0, 0))
	cyl(p, Vector3(0, 1.85, 0.6), 0.18, 0.18, 0.05, mat("#3fd0e0", true), 8, Vector3(90, 0, 0))
	for x in [-0.07, 0.07]:
		box(p, Vector3(x, 1.85, 0.64), Vector3(0.035, 0.4, 0.03), mat(BRASS))
	ball(p, Vector3(0, 2.38, 0), 0.3, mat(BRASS), 10)
	box(p, Vector3(0, 2.46, 0.27), Vector3(0.3, 0.07, 0.06), mat("#f4f8ff", true))
	for y in [2.62, 2.73]:
		cyl(p, Vector3(0, y, 0), 0.19 if y < 2.7 else 0.11, 0.21 if y < 2.7 else 0.13, 0.09, mat(STEEL), 8)
	for x in [-0.34, 0.34]:
		cyl(p, Vector3(x, 2.4, -0.38), 0.11, 0.11, 0.8, mat(CHAR), 8)
		cyl(p, Vector3(x, 2.83, -0.38), 0.14, 0.14, 0.08, mat(BRASS), 8)
	for s in [-1.0, 1.0]:
		ball(p, Vector3(s * 0.74, 2.12, 0), 0.24, mat(BRASS), 8)
		cyl(p, Vector3(s * 0.92, 1.72, 0.04), 0.13, 0.11, 0.7, mat(STEEL), 7, Vector3(0, 0, s * 20))
		cyl(p, Vector3(s * 1.05, 1.18, 0.1), 0.2, 0.15, 0.55, mat("#31505a"), 8)
		cyl(p, Vector3(s * 1.05, 1.42, 0.1), 0.22, 0.22, 0.08, mat(BRASS), 8)
	# right: anchor spike it drives into the floor
	cyl(p, Vector3(-1.05, 0.62, 0.1), 0.07, 0.07, 0.62, mat(CHAR), 6)
	cyl(p, Vector3(-1.05, 0.22, 0.1), 0.14, 0.0, 0.34, mat(GOLD), 4)
	box(p, Vector3(-1.05, 0.48, 0.1), Vector3(0.52, 0.09, 0.09), mat(GOLD))
	for s in [-1.0, 1.0]:
		box(p, Vector3(1.05 + s * 0.13, 0.76, 0.1), Vector3(0.08, 0.36, 0.14), mat(GOLD), Vector3(0, 0, s * 10))
	return p

func count(n: Node) -> int:
	var t := 0
	if n is MeshInstance3D:
		var arr: Array = n.mesh.surface_get_arrays(0)
		t += (arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] != null else arr[Mesh.ARRAY_VERTEX].size()) / 3
	for c in n.get_children():
		t += count(c)
	return t

func _old_init() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(600, 600)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8ba3c4")
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l in [[Vector3(-45, 10, 0), "#ffe0b0", 1.25], [Vector3(-20, 190, 0), "#3fd0e0", 0.8]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = Color(l[1])
		sun.light_energy = l[2]
		vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.6
	vp.add_child(cam)
	var dir := Vector3(0, sin(deg_to_rad(28)), cos(deg_to_rad(28)))
	cam.look_at_from_position(Vector3(0, 1.4, 0) + dir * 10.0, Vector3(0, 1.4, 0), Vector3.UP)
	var models := {"detective": detective(), "merchant": merchant(), "guard": guard(), "rifted": rifted(), "warden": warden()}
	for key in models:
		var m: Node3D = models[key]
		vp.add_child(m)
		print("TRIS ", key, " ", count(m))
		cam.size = 4.5 if key == "warden" else 3.6
		for view in [["hero", 30.0], ["front", 0.0], ["side", 90.0], ["back", 180.0]]:
			m.rotation_degrees.y = view[1]
			for i in 4:
				await process_frame
			vp.get_texture().get_image().save_png("/tmp/models/out/%s_%s.png" % [key, view[0]])
		vp.remove_child(m)
	quit()

var grime_cache := {}
var flat := false

func grime() -> Array:
	if grime_cache.is_empty():
		var n := FastNoiseLite.new()
		n.frequency = 0.012
		n.fractal_octaves = 5
		var a := n.get_seamless_image(256, 256)
		a.convert(Image.FORMAT_RGBA8)
		var nm := a.duplicate() as Image
		nm.bump_map_to_normal_map(2.5)
		for y in 256:
			for x in 256:
				var f := clampf(0.68 + a.get_pixel(x, y).r * 0.64, 0.7, 1.08)
				a.set_pixel(x, y, Color(f, f * 0.98, f * 0.95))
		a.generate_mipmaps()
		nm.generate_mipmaps()
		grime_cache = {"a": ImageTexture.create_from_image(a), "n": ImageTexture.create_from_image(nm)}
	return [grime_cache.a, grime_cache.n]

func pbr(hex: String, rough := 0.8, metal := 0.0, weave := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var c := Color(hex)
	if glow <= 0.0:
		c = Color.from_hsv(c.h, c.s * (1.0 if c.b > c.r else 0.72), c.v * (0.72 if c.b > c.r else 0.86))
	m.albedo_color = c
	m.roughness = minf(rough + 0.05, 1.0)
	m.metallic = metal * 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	elif flat:
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_TOON
		m.albedo_color = Color.from_hsv(c.h, minf(c.s * 1.1, 1.0), minf(c.v * 1.18, 1.0))
		m.roughness = maxf(m.roughness * 0.8, 0.3)
		m.metallic = m.metallic * 0.6
	else:
		var g := grime()
		m.albedo_texture = g[0]
		m.normal_enabled = true
		m.normal_texture = g[1]
		m.normal_scale = 0.8
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 1.1
	return m

## Smooth loft through elliptical rings [center, radius_x, radius_z].
func loft(p: Node3D, rings: Array, m: Material, seg := 28) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var pts := []
	for i in rings.size():
		var r: Array = rings[i]
		var axis: Vector3 = (rings[min(i + 1, rings.size() - 1)][0] - rings[max(i - 1, 0)][0]).normalized()
		if axis.y < 0: axis = -axis
		var side := axis.cross(Vector3.BACK).normalized()
		var front := side.cross(axis).normalized()
		var row := []
		for k in seg:
			var a := TAU * k / seg
			row.append(r[0] + side * cos(a) * r[1] + front * sin(a) * r[2])
		pts.append(row)
	for i in rings.size() - 1:
		for k in seg:
			var n := (k + 1) % seg
			for v in [pts[i][k], pts[i + 1][k], pts[i + 1][n], pts[i][k], pts[i + 1][n], pts[i][n]]:
				st.add_vertex(v)
	for end in [0, rings.size() - 1]:
		for k in seg:
			for v in [rings[end][0], pts[end][k], pts[end][(k + 1) % seg]]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	add(p, st.commit(), Vector3.ZERO, m)

func v(x, y, z) -> Vector3:
	return Vector3(x, y, z)

## Same design, adult proportions, smooth forms, physical materials.
func modern() -> Node3D:
	var p := Node3D.new()
	var coat := pbr("#2b3f5c", 0.82, 0.0, 0.16)
	var coat2 := pbr("#384f70", 0.75, 0.0, 0.14)
	var cloth := pbr("#232a35", 0.9, 0.0, 0.14)
	var leather := pbr("#6e432a", 0.5, 0.0, 0.2)
	var boot := pbr("#38261c", 0.38, 0.0, 0.16)
	var brass := pbr("#c29448", 0.32, 0.85, 0.1)
	var steel := pbr("#59626c", 0.3, 0.8, 0.1)
	var skin := pbr("#c9966f", 0.6)
	var ivory := pbr("#ded3b8", 0.9, 0.0, 0.12)
	var felt := pbr("#342d2a", 0.95, 0.0, 0.18)
	var ink := pbr("#15171d", 0.6)
	for s in [-1.0, 1.0]:
		loft(p, [[v(s*.13,.16,0),.075,.08], [v(s*.14,.48,.0),.082,.09], [v(s*.13,.6,.01),.085,.092], [v(s*.095,1.0,0),.09,.1]], cloth)
		loft(p, [[v(s*.13,.04,.06),.09,.17], [v(s*.13,.1,.05),.092,.165], [v(s*.13,.17,0),.085,.095], [v(s*.135,.42,0),.092,.1]], boot)
		loft(p, [[v(s*.13,.012,.062),.094,.175], [v(s*.13,.045,.062),.096,.178]], ink)
	# coat: flared skirt, nipped waist, broad chest, one continuous form
	loft(p, [[v(0,.56,0),.34,.27], [v(0,.8,0),.27,.21], [v(0,1.02,0),.21,.155], [v(0,1.13,0),.185,.14], [v(0,1.3,0),.23,.165], [v(0,1.46,.0),.29,.165], [v(0,1.55,-.01),.26,.13], [v(0,1.62,-.01),.11,.09]], coat)
	loft(p, [[v(0,1.085,0),.197,.152], [v(0,1.165,0),.197,.152]], leather)
	box(p, v(0,1.125,.155), v(.09,.07,.02), brass)
	box(p, v(0,.8,.222), v(.012,.52,.012), ink, v(-12,0,0))
	for y in [1.24,1.33,1.42]:
		ball(p, v(.07,y,.168+(y-1.24)*.03), .018, brass, 16)
	for s in [-1.0, 1.0]:
		box(p, v(s*.095,1.44,.165), v(.085,.24,.025), coat2, v(-6,s*-12,s*24))
		box(p, v(s*.11,1.6,.04), v(.07,.11,.11), coat2, v(0,0,s*-18))
		box(p, v(s*.14,.9,.21), v(.11,.025,.02), coat2, v(-12,s*14,0))
	loft(p, [[v(0,1.54,.015),.11,.1], [v(0,1.6,.01),.098,.092], [v(0,1.66,.005),.072,.072]], ivory)
	loft(p, [[v(-.02,1.3,.175),.03,.012], [v(-.03,1.46,.17),.052,.015], [v(0,1.56,.115),.04,.02]], ivory, 12)
	loft(p, [[v(0,1.6,0),.056,.058], [v(0,1.7,0),.054,.056]], skin)
	loft(p, [[v(0,1.655,.025),.04,.045], [v(0,1.69,.015),.078,.085], [v(0,1.75,.005),.092,.1], [v(0,1.82,0),.096,.106], [v(0,1.88,-.005),.08,.09]], skin)
	loft(p, [[v(0,1.75,-.035),.092,.078], [v(0,1.84,-.02),.104,.1]], ink)
	loft(p, [[v(0,1.73,.102),.016,.016], [v(0,1.79,.098),.01,.012]], skin, 10)
	for s in [-1.0, 1.0]:
		box(p, v(s*.036,1.79,.101), v(.026,.01,.008), ink)
		box(p, v(s*.038,1.81,.102), v(.042,.01,.008), ink, v(0,0,s*-7))
		ball(p, v(s*.098,1.765,0), .022, skin, 10)
	# fedora with a curved brim
	var hat := Node3D.new()
	hat.position = v(0,1.855,0)
	hat.rotation_degrees = v(-6,0,-4)
	p.add_child(hat)
	loft(hat, [[v(0,-.012,0),.105,.115], [v(0,0,0),.2,.215], [v(0,.012,0),.198,.212], [v(0,.02,0),.11,.12]], felt, 36)
	loft(hat, [[v(0,.02,0),.11,.12], [v(0,.1,0),.1,.112], [v(0,.15,0),.092,.1], [v(0,.156,0),.075,.085], [v(0,.153,0),.02,.025]], felt)
	loft(hat, [[v(0,.028,0),.113,.123], [v(0,.064,0),.109,.119]], brass)
	# left arm with pistol
	loft(p, [[v(.25,1.49,0),.085,.09], [v(.34,1.36,0),.07,.075], [v(.39,1.19,-.02),.055,.058], [v(.42,.99,.05),.05,.052]], coat)
	loft(p, [[v(.42,1.01,.045),.055,.057], [v(.423,.965,.06),.055,.057]], coat2)
	loft(p, [[v(.425,.96,.065),.036,.038], [v(.43,.9,.085),.045,.04]], leather, 14)
	box(p, v(.43,.885,.16), v(.052,.075,.25), steel)
	box(p, v(.43,.93,.19), v(.045,.035,.3), steel)
	box(p, v(.43,.93,.35), v(.03,.025,.025), brass)
	# right arm: injector gauntlet with a lit thermal vial
	loft(p, [[v(-.25,1.49,0),.085,.09], [v(-.34,1.36,0),.07,.075], [v(-.39,1.19,-.01),.056,.06], [v(-.41,1.11,.01),.053,.056]], coat)
	loft(p, [[v(-.405,1.15,.005),.068,.072], [v(-.42,1.05,.03),.074,.076], [v(-.435,.95,.055),.056,.058]], brass)
	for y in [1.14,1.0]:
		loft(p, [[v(-.405-(1.14-y)*.19,y,.005+(1.14-y)*.3),.079,.082], [v(-.409-(1.14-y)*.19,y-.02,.011+(1.14-y)*.3),.079,.082]], leather)
	loft(p, [[v(-.505,1.12,.015),.028,.028], [v(-.53,.98,.055),.028,.028]], pbr("#ff7a2e",0.2,0.0,0.0,2.2), 16)
	for q in [v(-.503,1.135,.011), v(-.533,.962,.06)]:
		ball(p, q, .035, steel, 14)
	loft(p, [[v(-.437,.945,.058),.036,.038], [v(-.45,.87,.08),.046,.03], [v(-.452,.83,.088),.026,.022]], skin, 14)
	# satchel and strap across the chest
	loft(p, [[v(.27,.82,-.14),.11,.06], [v(.27,.86,-.14),.14,.085], [v(.27,1.04,-.14),.13,.08], [v(.27,1.07,-.14),.1,.05]], leather)
	box(p, v(.27,1.0,-.05), v(.2,.09,.012), boot)
	box(p, v(.01,1.34,.182), v(.05,.6,.014), leather, v(-2,0,-36))
	box(p, v(.01,1.34,-.178), v(.05,.6,.014), leather, v(2,0,36))
	return p

func _cmp_init() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 900)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#14233a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7f97bd")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l in [[v(-42, 32, 0), "#ffdcae", 1.05, true], [v(-22, 205, 0), "#3fd0e0", 0.8, false], [v(-10, -60, 0), "#8fa6d0", 0.35, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = Color(l[1])
		sun.light_energy = l[2]
		sun.shadow_enabled = l[3]
		sun.directional_shadow_max_distance = 20.0
		sun.shadow_blur = 1.5
		vp.add_child(sun)
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 0.75
	floor_mesh.bottom_radius = 0.8
	floor_mesh.height = 0.06
	floor_mesh.radial_segments = 48
	add(vp, floor_mesh, v(0, -0.035, 0), pbr("#15464b", 0.8, 0.0, 0.2))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.4
	vp.add_child(cam)
	var dir := Vector3(0, sin(deg_to_rad(20)), cos(deg_to_rad(20)))
	cam.look_at_from_position(v(0, 1.03, 0) + dir * 8.0, v(0, 1.03, 0), Vector3.UP)
	for entry in [["old", detective()], ["new", modern()]]:
		var m: Node3D = entry[1]
		vp.add_child(m)
		m.rotation_degrees.y = 28
		print("TRIS ", entry[0], " ", count(m))
		for i in 8:
			await process_frame
		vp.get_texture().get_image().save_png("/tmp/models/out/cmp_%s.png" % entry[0])
		vp.remove_child(m)
	quit()

## Extra gear and wear layered on the modern body.
func arpg() -> Node3D:
	var p := modern()
	var hide := pbr("#4a3020", 0.6)
	var dark := pbr("#1c2534", 0.9)
	var iron := pbr("#6a6660", 0.45, 0.9)
	var brass := pbr("#a98445", 0.42, 0.9)
	# short shoulder cape with a torn hem
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 32
	var hem := [1.24, 1.3, 1.2, 1.33, 1.17, 1.27, 1.31, 1.22]
	for k in seg:
		var quad := []
		for j in [k, k + 1]:
			var a: float = TAU * int(j) / seg + PI / 2
			var front := maxf(0.0, sin(a))
			var y: float = lerpf(hem[j % hem.size()], 1.46, front)
			quad.append(Vector3(cos(a) * 0.13, 1.63, sin(a) * 0.11))
			quad.append(Vector3(cos(a) * 0.37, y, sin(a) * 0.24 - 0.02))
		var mid := fposmod(TAU * (k + 0.5) / seg + PI / 2, TAU)
		if absf(mid - PI / 2) < 0.55:
			continue
		for q in [quad[0], quad[1], quad[3], quad[0], quad[3], quad[2]]:
			st.add_vertex(q)
	st.generate_normals()
	add(p, st.commit(), Vector3.ZERO, dark)
	# pauldron, bandolier, pouches, chain, knee guards
	loft(p, [[v(-.26,1.56,0),.06,.07], [v(-.33,1.52,0),.115,.125], [v(-.37,1.43,0),.105,.115]], hide)
	loft(p, [[v(-.27,1.55,0),.075,.085], [v(-.335,1.515,0),.128,.138]], iron)
	for i in 6:
		var t := i / 5.0
		cyl(p, v(lerpf(-.14, .15, t), lerpf(1.18, 1.47, t), .215 - t * .012), .017, .017, .085, brass, 6, v(0, 0, 36))
	for x in [-.17, -.07, .14]:
		loft(p, [[v(x,1.0,.19),.042,.028], [v(x,1.09,.185),.045,.03]], hide, 10)
		box(p, v(x,1.075,.218), v(.05,.022,.012), brass)
	for i in 9:
		var t := i / 8.0
		ball(p, v(lerpf(.04, .24, t), 1.06 - sin(t * PI) * .15, .215 - t * .05), .017, iron, 5)
	for s in [-1.0, 1.0]:
		box(p, v(s*.135,.47,.085), v(.13,.15,.045), iron, v(-6,0,0))
		for y in [.2,.3]:
			box(p, v(s*.136,y,.102), v(.15,.022,.02), hide)
	# hand lantern on the belt
	box(p, v(.29,.9,.12), v(.07,.1,.07), pbr("#ffb45a", 0.3, 0.0, 0.0, 2.6))
	box(p, v(.29,.96,.12), v(.095,.025,.095), brass)
	box(p, v(.29,.84,.12), v(.095,.025,.095), brass)
	return p

func light_omni(p: Node, at: Vector3, color: String, energy: float, reach: float, shadow := false) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(color)
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.3
	l.shadow_enabled = shadow
	p.add_child(l)

func dungeon(p: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var stones := [pbr("#4a4c4e", 0.75), pbr("#42474b", 0.6), pbr("#514b45", 0.85)]
	for x in range(-8, 9):
		for z in range(-8, 9):
			box(p, v(x * .9 + rng.randf_range(-.02,.02), -.12 - rng.randf() * .025, z * .9), v(.86, .2, .86), stones[rng.randi() % 3])
	box(p, v(0,-.3,0), v(16,.1,16), pbr("#14161a", 1.0))
	var wall := pbr("#3a3f45", 0.85)
	var trim := pbr("#8a6c38", 0.45, 0.9)
	for i in range(-6, 7):
		for h in 4:
			box(p, v(i * 1.0 + (h % 2) * .5, .25 + h * .5, -4.3), v(.96, .47, .5), wall)
	box(p, v(0,2.06,-4.25), v(14,.1,.62), trim)
	for x in [-4.2, -1.4, 1.4, 4.2]:
		cyl(p, v(x,1.3,-3.75), .24, .28, 2.6, wall, 6)
		for y in [.12, 2.45]:
			cyl(p, v(x,y,-3.75), .36, .36, .2, trim, 6)
	for i in 140:
		var at := v(rng.randf_range(-6,6), .02, rng.randf_range(-3.9,5))
		if Vector2(at.x, at.z).length() < .9: continue
		var r := rng.randf_range(.02,.11)
		box(p, at, v(r, r * .6, r * 1.3), stones[rng.randi() % 3], v(rng.randf()*40, rng.randf()*180, rng.randf()*40))
	for bx in [[-3.3,-2.6],[-2.6,-3.0],[3.4,-2.4]]:
		box(p, v(bx[0],.35,bx[1]), v(.7,.7,.7), pbr("#4a3626", 0.8), v(0, rng.randf()*40, 0))
		for y in [.1,.6]:
			box(p, v(bx[0],y,bx[1]), v(.73,.06,.73), trim, v(0,0,0))

func _old3_init() -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#05070a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#57687f")
	env.ambient_light_energy = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = v(-50, 35, 0)
	sun.light_color = Color("#d9c3a2")
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	vp.add_child(sun)
	var cam := Camera3D.new()
	vp.add_child(cam)
	var world := Node3D.new()
	vp.add_child(world)
	dungeon(world)
	var hero := arpg()
	hero.rotation_degrees.y = 25
	world.add_child(hero)
	light_omni(world, v(.9,1.6,.9), "#ffaf5c", 1.6, 4.5, true)
	light_omni(world, v(-1.2,1.9,-1.0), "#3fd0e0", 2.0, 4.0)
	light_omni(world, v(-2.8,1.6,-3.0), "#ff8a3a", 2.2, 4.0)
	light_omni(world, v(2.8,1.6,-3.0), "#ff8a3a", 2.2, 4.0)
	# close-up
	vp.size = Vector2i(900, 1100)
	cam.fov = 26
	cam.look_at_from_position(v(0, 2.15, 5.0), v(0, .98, 0), Vector3.UP)
	for i in 10:
		await process_frame
	vp.get_texture().get_image().save_png("/tmp/models/out/arpg_close.png")
	# in-game camera: high isometric-style view
	hero.rotation_degrees.y = 140
	var foes := [[rifted(), v(-2.3,0,-.9), 70], [rifted(), v(-1.2,0,-2.3), 30], [guard(), v(2.4,0,-1.4), -50]]
	for f in foes:
		f[0].position = f[1]
		f[0].rotation_degrees.y = f[2]
		world.add_child(f[0])
	light_omni(world, v(-2,1.4,-1.2), "#9a5be0", 1.8, 3.0)
	vp.size = Vector2i(1340, 800)
	cam.fov = 32
	var dir := Vector3(.55, 1.0, .75).normalized()
	cam.look_at_from_position(v(0,.6,-.5) + dir * 12.5, v(0,.6,-.5), Vector3.UP)
	for i in 10:
		await process_frame
	vp.get_texture().get_image().save_png("/tmp/models/out/arpg_game.png")
	quit()

func shadows_only(n: Node, on: bool) -> void:
	if n is GeometryInstance3D:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in n.get_children():
		shadows_only(c, on)

func snap(vp: SubViewport, file: String) -> void:
	for i in 6:
		await process_frame
	vp.get_texture().get_image().save_png("/tmp/models/out/" + file)

func _old4_init() -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#05070a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#66789a")
	env.ambient_light_energy = 0.42
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l in [[v(-42,30,0), "#d9c0a0", 0.5, true], [v(-18,200,0), "#3fd0e0", 0.5, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = Color(l[1])
		sun.light_energy = l[2]
		sun.shadow_enabled = l[3]
		vp.add_child(sun)
	var cam := Camera3D.new()
	vp.add_child(cam)
	var world := Node3D.new()
	vp.add_child(world)
	var scenery := Node3D.new()
	world.add_child(scenery)
	dungeon(scenery)
	var lamps := Node3D.new()
	world.add_child(lamps)
	flat = true
	var actors := Node3D.new()
	world.add_child(actors)
	var hero := arpg()
	actors.add_child(hero)
	# 1) hero sprite, eight directions (brighter key so the sprite stays readable)
	var suns := vp.get_children().filter(func(n): return n is DirectionalLight3D)
	suns[0].light_energy = 1.1
	suns[1].light_energy = 0.9
	scenery.visible = false
	vp.transparent_bg = true
	vp.size = Vector2i(128, 160)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.3
	var d := v(0, sin(deg_to_rad(28)), cos(deg_to_rad(28)))
	cam.look_at_from_position(v(0, .98, 0) + d * 8.0, v(0, .98, 0), Vector3.UP)
	for i in 8:
		hero.rotation_degrees.y = i * 45 + 20
		await snap(vp, "px_hero_%d.png" % i)
	suns[0].light_energy = 0.55
	suns[1].light_energy = 0.55
	# 2) game view: actors and scenery as separate layers
	hero.rotation_degrees.y = 135
	for f in [[rifted(), v(-2.0,0,-.7), 70], [rifted(), v(-1.0,0,-2.0), 25], [guard(), v(2.1,0,-1.2), -50]]:
		f[0].position = f[1]
		f[0].rotation_degrees.y = f[2]
		actors.add_child(f[0])
	light_omni(lamps, v(.8,1.5,.8), "#ffaf5c", 1.3, 4.5, true)
	light_omni(lamps, v(-2.8,1.6,-3.0), "#ff8a3a", 1.7, 4.0)
	light_omni(lamps, v(2.8,1.6,-3.0), "#ff8a3a", 1.7, 4.0)
	light_omni(lamps, v(-1.8,1.4,-1.1), "#9a5be0", 0.9, 3.0)
	vp.size = Vector2i(480, 270)
	cam.size = 5.4
	var dir := v(.55, .75, .75).normalized()
	cam.look_at_from_position(v(0,.7,-.7) + dir * 14.0, v(0,.7,-.7), Vector3.UP)
	await snap(vp, "px_actors.png")
	scenery.visible = true
	vp.transparent_bg = false
	shadows_only(actors, true)
	await snap(vp, "px_scene.png")
	quit()

func arm(p: Node, s: float, m: Material, hand: Material, sh := Vector3(.25,1.49,0), el := Vector3(.39,1.19,-.01), wr := Vector3(.42,.97,.05), r := .085) -> void:
	var a := v(sh.x*s, sh.y, sh.z)
	var b := v(el.x*s, el.y, el.z)
	var c := v(wr.x*s, wr.y, wr.z)
	loft(p, [[a,r,r*1.05], [a.lerp(b,.5),r*.85,r*.9], [b,r*.68,r*.72], [c,r*.58,r*.6]], m, 20)
	var d := (c - b).normalized()
	loft(p, [[c,r*.45,r*.5], [c+d*.07,r*.6,r*.5], [c+d*.13,r*.35,r*.3]], hand, 14)

func legs2(p: Node, x: float, cloth: Material, boot: Material, hip := 1.0, thick := 1.0) -> void:
	for s in [-1.0, 1.0]:
		loft(p, [[v(s*x,.16,0),.075*thick,.08*thick], [v(s*x*1.05,.48,0),.082*thick,.09*thick], [v(s*x,.6,.01),.085*thick,.092*thick], [v(s*x*.75,hip,0),.1*thick,.11*thick]], cloth)
		loft(p, [[v(s*x,.04,.06),.095*thick,.175*thick], [v(s*x,.1,.05),.095*thick,.17*thick], [v(s*x,.17,0),.088*thick,.098*thick], [v(s*x*1.04,.4,0),.096*thick,.105*thick]], boot)

func head(p: Node, at: Vector3, skin: Material, eye: Material) -> void:
	loft(p, [[at+v(0,-.1,.02),.04,.045], [at+v(0,-.065,.01),.08,.088], [at,.096,.106], [at+v(0,.06,-.005),.098,.108], [at+v(0,.12,-.01),.07,.08]], skin)
	loft(p, [[at+v(0,-.02,.1),.018,.018], [at+v(0,.035,.098),.01,.012]], skin, 8)
	for s in [-1.0, 1.0]:
		box(p, at+v(s*.037,.035,.103), v(.028,.016,.012), eye)

func merchant2() -> Node3D:
	var p := Node3D.new()
	var coat := pbr("#7a5c3a", .85); var apron := pbr("#3f6a63", .8); var leather := pbr("#6e432a", .6)
	var brass := pbr("#c29448", .35, .85); var skin := pbr("#c9966f", .6); var beard := pbr("#c9c2b2", .9)
	var ink := pbr("#15171d", .6); var red := pbr("#9c4434", .85)
	legs2(p, .15, pbr("#3b3026", .9), pbr("#38261c", .5), .78, 1.15)
	loft(p, [[v(0,.55,0),.3,.25], [v(0,.82,0),.27,.23], [v(0,1.0,0),.26,.22], [v(0,1.2,0),.28,.22], [v(0,1.36,0),.26,.18], [v(0,1.45,0),.11,.1]], coat)
	loft(p, [[v(0,.6,.17),.19,.1], [v(0,.95,.16),.17,.09], [v(0,1.14,.175),.12,.05]], apron, 20)
	loft(p, [[v(0,.95,0),.275,.235], [v(0,1.02,0),.273,.232]], leather)
	for x in [-.11,.1]:
		box(p, v(x,.82,.262), v(.12,.12,.04), leather)
		box(p, v(x,.86,.286), v(.04,.025,.01), brass)
	head(p, v(0,1.54,.03), skin, ink)
	loft(p, [[v(0,1.33,.17),.015,.012], [v(0,1.42,.15),.08,.04], [v(0,1.5,.11),.1,.05], [v(0,1.52,.09),.06,.04]], beard, 16)
	loft(p, [[v(0,1.615,.02),.115,.125], [v(0,1.67,.015),.11,.118], [v(0,1.71,.01),.06,.07]], red)
	for s in [-1.0, 1.0]:
		cyl(p, v(s*.042,1.575,.14), .028, .028, .015, brass, 8, v(90,0,0))
		arm(p, s, coat, skin, v(.23,1.34,0), v(.36,1.06,0), v(.34,.85,.12), .095)
		box(p, v(s*.3,1.3,-.3), v(.045,1.3,.045), brass)
		box(p, v(s*.15,1.22,.19), v(.045,.42,.02), leather, v(-8,0,s*8))
	for b in [[v(0,.98,-.34),v(.58,.34,.26),leather], [v(0,1.34,-.34),v(.5,.32,.24),pbr("#8a6a42",.85)], [v(.04,1.65,-.34),v(.4,.24,.2),apron]]:
		box(p, b[0], b[1], b[2])
		box(p, b[0]+v(0,b[1].y*.3,0), v(b[1].x+.02,.035,b[1].z+.02), ink)
		for s in [-1.0, 1.0]:
			box(p, b[0]+v(s*b[1].x*.28,0,0), v(.035,b[1].y+.02,b[1].z+.02), brass)
	cyl(p, v(0,1.9,-.34), .11, .11, .7, red, 12, v(0,0,90))
	for x in [-.22,.22]:
		cyl(p, v(x,1.9,-.34), .118, .118, .045, leather, 12, v(0,0,90))
	ball(p, v(-.36,.9,-.24), .1, brass, 10)
	box(p, v(.4,1.55,-.2), v(.11,.16,.11), pbr("#ffc878", .3, 0, 0, 2.4))
	for y in [1.45,1.65]:
		box(p, v(.4,y,-.2), v(.15,.035,.15), brass)
	return p

func guard2() -> Node3D:
	var p := Node3D.new()
	var suit := pbr("#2f3b4a", .85); var plate := pbr("#59626c", .35, .8); var brass := pbr("#b8893e", .4, .85)
	var dark := pbr("#1c2029", .7); var red := pbr("#ff4a35", .3, 0, 0, 2.2)
	legs2(p, .19, suit, dark, 1.02, 1.35)
	for s in [-1.0, 1.0]:
		loft(p, [[v(s*.2,.18,.02),.115,.13], [v(s*.205,.4,.02),.125,.14], [v(s*.2,.52,.02),.1,.11]], plate, 16)
		ball(p, v(s*.19,.57,.085), .07, brass, 8)
		box(p, v(s*.17,.84,.11), v(.15,.24,.05), plate, v(-4,0,s*3))
	loft(p, [[v(0,.92,0),.25,.18], [v(0,1.1,0),.23,.17], [v(0,1.32,0),.33,.22], [v(0,1.54,0),.4,.22], [v(0,1.66,0),.3,.16], [v(0,1.72,0),.12,.1]], suit)
	loft(p, [[v(0,1.2,.04),.21,.17], [v(0,1.4,.07),.3,.2], [v(0,1.58,.05),.27,.16]], plate)
	loft(p, [[v(0,1.02,0),.255,.195], [v(0,1.11,0),.252,.192]], dark)
	for x in [-.15,.0,.15]:
		box(p, v(x,1.06,.2), v(.09,.1,.05), brass if x == 0.0 else dark)
	for i in 3:
		box(p, v(0,1.3+i*.09,.27), v(.26-i*.03,.02,.02), brass)
	loft(p, [[v(0,1.68,0),.13,.13], [v(0,1.8,0),.145,.155], [v(0,1.92,0),.13,.14], [v(0,1.98,0),.06,.07]], plate)
	box(p, v(0,1.82,.15), v(.18,.03,.02), red)
	for x in [-.05,0.0,.05]:
		box(p, v(x,1.74,.145), v(.015,.06,.02), dark)
	box(p, v(0,1.99,0), v(.035,.07,.26), brass)
	for s in [-1.0, 1.0]:
		loft(p, [[v(s*.34,1.68,0),.11,.14], [v(s*.46,1.62,0),.18,.19], [v(s*.53,1.5,0),.15,.17]], brass)
		loft(p, [[v(s*.5,1.5,0),.155,.17], [v(s*.54,1.43,0),.14,.155]], plate)
		arm(p, s, suit, dark, v(.42,1.52,0), v(.55,1.22,0), v(.6,.95,.1), .115)
		loft(p, [[v(s*.55,1.2,.005),.1,.1], [v(s*.595,.99,.085),.085,.085]], plate, 16)
	# tower shield: stepped Art Deco top, riveted
	box(p, v(.72,.93,.24), v(.07,.98,.5), pbr("#39465a", .5, .6))
	for st in [[1.46,.36],[1.53,.2]]:
		box(p, v(.72,st[0],.24), v(.07,.08,st[1]), pbr("#39465a", .5, .6))
	for y in [.47,1.39]:
		box(p, v(.762,y,.24), v(.02,.05,.5), brass)
	box(p, v(.765,1.02,.24), v(.025,.2,.2), brass, v(45,0,0))
	for y in [.6,.76,1.24]:
		for z in [.04,.44]:
			ball(p, v(.762,y,z), .022, brass, 6)
	cyl(p, v(-.63,.92,.3), .03, .03, .62, dark, 8, v(70,0,0))
	cyl(p, v(-.63,1.02,.57), .055, .055, .17, pbr("#3fd0e0", .2, 0, 0, 2.4), 8, v(70,0,0))
	return p

func rifted2() -> Node3D:
	var p := Node3D.new()
	var rag := pbr("#5f5340", .95); var pants := pbr("#3f3a33", .95); var flesh := pbr("#8b7f86", .7)
	var sick := pbr("#4a3a60", .6); var crystal := pbr("#8a45e0", .25, .2, 0, 0.45); var ink := pbr("#15171d", .7)
	legs2(p, .14, pants, pbr("#2a211a", .7), .95)
	loft(p, [[v(0,.86,0),.19,.14], [v(0,1.0,0),.18,.13], [v(0,1.1,0),.14,.1]], rag)
	var up := Node3D.new()
	up.position = v(.14,.03,0)
	up.rotation_degrees = v(16,0,-8)
	p.add_child(up)
	loft(up, [[v(0,1.14,0),.14,.1], [v(0,1.3,0),.23,.15], [v(0,1.48,0),.3,.17], [v(0,1.6,0),.22,.13], [v(0,1.65,0),.09,.08]], rag)
	for i in 4:
		box(up, v(-.14+i*.09,1.13,.11), v(.06,.14+(i%2)*.08,.015), rag, v(-8,0,(i-1.5)*9))
		box(up, v(-.02,1.28+i*.07,.165), v(.2-i*.02,.018,.02), flesh, v(0,0,12))
	head(up, v(.02,1.74,.09), flesh, pbr("#f4f8ff", .2, 0, 0, 3.0))
	box(up, v(.02,1.67,.185), v(.07,.022,.02), ink)
	arm(up, 1.0, flesh, flesh, v(.27,1.52,.02), v(.42,1.18,.1), v(.4,.82,.22), .08)
	for i in 3:
		box(up, v(.39+i*.025,.66,.25+i*.012), v(.012,.13,.012), ink, v(-10,0,8+i*6))
	loft(up, [[v(-.24,1.54,0),.13,.13], [v(-.45,1.3,.02),.16,.17], [v(-.55,1.02,.08),.12,.13], [v(-.62,.74,.14),.2,.2], [v(-.66,.56,.18),.11,.12]], sick)
	for c in [[-.72,.56,.2,.11,150],[-.6,.46,.26,.08,180],[-.76,.8,.14,.1,110],[-.56,1.5,-.02,.13,25],[-.42,1.66,-.1,.09,12],[-.66,1.26,0.0,.08,75]]:
		cyl(up, v(c[0],c[1],c[2]), 0.0, c[3]*.55, c[3]*2.6, crystal, 5, v(15,30,c[4]))
	for c in [[.0,1.16,.08,.09], [-.26,1.04,-.04,.06], [.46,1.82,-.1,.08], [-.5,1.92,.1,.05]]:
		box(p, v(c[0],c[1],c[2]), Vector3.ONE*c[3], crystal, v(30,40,20))
	return p

func warden2() -> Node3D:
	var p := warden()
	var brass := pbr("#c29448", .35, .85); var dark := pbr("#1c2029", .6, .5); var glow := pbr("#3fd0e0", .2, 0, 0, 2.6)
	for i in 14:
		var a := TAU * i / 14
		ball(p, v(sin(a)*.66,2.245,cos(a)*.66), .035, dark, 5)
		ball(p, v(sin(a)*.49,1.45,cos(a)*.49), .03, dark, 5)
	for s in [-1.0, 1.0]:
		for i in 3:
			box(p, v(s*.36,1.68+i*.13,.44), v(.14,.045,.05), dark, v(0,s*38,0))
		cyl(p, v(s*.56,1.9,-.14), .04, .04, .8, brass, 8, v(0,0,s*14))
		cyl(p, v(s*1.05,1.18,.3), .07, .07, .06, glow, 10, v(90,0,0))
		box(p, v(s*.74,2.37,0), v(.3,.06,.32), dark, v(0,0,s*-20))
	cyl(p, v(0,2.1,.57), .09, .09, .05, brass, 10, v(90,0,0))
	box(p, v(0,2.1,.61), v(.015,.11,.01), dark, v(0,0,-35))
	box(p, v(0,1.5,.52), v(.34,.07,.05), dark)
	return p

func scav() -> Node3D:
	var p := Node3D.new()
	var rag := pbr("#6e4a32", .95); var hood := pbr("#5f6b4a", .95); var skin := pbr("#a89a90", .7)
	var iron := pbr("#6d747c", .4, .8); var dark := pbr("#22252c", .8); var eye := pbr("#ffb03a", .3, 0, 0, 2.6)
	legs2(p, .15, pbr("#4a4238", .95), dark, .82)
	var up := Node3D.new(); up.position = v(0,.82,0); up.rotation_degrees = v(30,0,0); p.add_child(up)
	loft(up, [[v(0,0,0),.19,.15], [v(0,.2,0),.22,.17], [v(0,.42,0),.31,.22], [v(0,.55,0),.22,.17], [v(0,.6,0),.09,.08]], rag)
	for i in 5:
		box(up, v(-.16+i*.08,-.06,.12), v(.06,.16+(i%2)*.09,.015), rag, v(-25,0,(i-2)*8))
	head(up, v(0,.66,.14), skin, dark)
	loft(up, [[v(0,.58,.08),.14,.13], [v(0,.72,.08),.135,.14], [v(0,.82,.04),.08,.09]], hood)
	box(up, v(0,.63,.255), v(.13,.09,.06), dark)
	cyl(up, v(0,.59,.29), .045,.045,.07, iron, 8, v(90,0,0))
	for s in [-1.0, 1.0]:
		ball(up, v(s*.045,.69,.25), .026, eye, 8)
		arm(up, s, rag, skin, v(.28,.46,0), v(.42,.16,.08), v(.4,-.16,.24), .09)
	cyl(up, v(-.42,-.16,.52), .03,.03,.62, iron, 8, v(90,0,0))
	for y in [.07,-.07]:
		box(up, v(-.42,-.16+y,.84), v(.07,.06,.14), iron)
	box(up, v(-.42,-.23,.79), v(.07,.14,.05), iron)
	return p

func gunner() -> Node3D:
	var p := Node3D.new()
	var coat := pbr("#6e2f2c", .85); var leather := pbr("#4a3020", .6); var brass := pbr("#b8893e", .4, .85)
	var iron := pbr("#59626c", .35, .8); var dark := pbr("#22252c", .8); var lens := pbr("#ff4a35", .3, 0, 0, 2.6)
	legs2(p, .14, pbr("#33302e", .9), dark, .98)
	loft(p, [[v(0,.6,0),.3,.23], [v(0,.9,0),.23,.17], [v(0,1.1,0),.18,.14], [v(0,1.34,0),.26,.17], [v(0,1.52,0),.27,.14], [v(0,1.6,0),.1,.09]], coat)
	loft(p, [[v(0,1.08,0),.195,.155], [v(0,1.15,0),.195,.155]], leather)
	box(p, v(.02,1.34,.19), v(.07,.56,.02), leather, v(-2,0,34))
	head(p, v(0,1.74,.02), pbr("#a89a90", .7), dark)
	loft(p, [[v(0,1.79,.01),.115,.125], [v(0,1.87,0),.1,.11], [v(0,1.91,0),.05,.06]], iron)
	box(p, v(0,1.69,.11), v(.15,.09,.06), leather)
	cyl(p, v(.04,1.775,.13), .04,.04,.05, brass, 8, v(90,0,0))
	cyl(p, v(.04,1.775,.16), .028,.028,.02, lens, 8, v(90,0,0))
	for x in [-.1,.1]:
		cyl(p, v(x,1.3,-.25), .085,.085,.52, brass, 12)
		ball(p, v(x,1.56,-.25), .085, iron, 10)
	arm(p, 1.0, coat, leather, v(.26,1.46,0), v(.36,1.16,.04), v(.16,1.1,.3))
	arm(p, -1.0, coat, leather, v(.26,1.46,0), v(.4,1.18,-.06), v(.28,1.05,.1))
	var gun := Node3D.new(); gun.position = v(-.1,1.08,.28); gun.rotation_degrees = v(0,22,0); p.add_child(gun)
	box(gun, v(0,0,-.08), v(.09,.13,.36), leather)
	cyl(gun, v(0,.03,.38), .04,.04,.62, iron, 8, v(90,0,0))
	cyl(gun, v(0,.03,.7), .065,.05,.09, brass, 10, v(90,0,0))
	cyl(gun, v(0,-.1,.14), .085,.085,.09, brass, 12, v(0,0,90))
	return p

func crawler() -> Node3D:
	var p := Node3D.new()
	var hide := pbr("#6d6478", .7); var sick := pbr("#4a3a60", .6); var bone := pbr("#cfc6b4", .8)
	var crystal := pbr("#8a45e0", .25, .2, 0, 0.45); var eye := pbr("#f4f8ff", .2, 0, 0, 3.0); var dark := pbr("#22252c", .8)
	loft(p, [[v(0,.46,-.46),.1,.1], [v(0,.55,-.28),.2,.17], [v(0,.55,0),.18,.15], [v(0,.66,.24),.28,.22], [v(0,.58,.44),.14,.13]], hide)
	for s in [-1.0, 1.0]:
		loft(p, [[v(s*.2,.68,.24),.1,.1], [v(s*.46,.6,.32),.075,.075], [v(s*.5,.28,.46),.055,.055], [v(s*.48,.05,.56),.09,.11]], sick, 14)
		loft(p, [[v(s*.15,.52,-.3),.11,.11], [v(s*.36,.56,-.22),.075,.075], [v(s*.34,.24,-.48),.05,.05], [v(s*.36,.04,-.38),.075,.1]], sick, 14)
		for i in 3:
			cyl(p, v(s*(.43+i*.055),.025,.67), 0.0,.022,.13, bone, 5, v(90,0,0))
	head(p, v(0,.55,.6), bone, dark)
	for s in [-1.0, 1.0]:
		ball(p, v(s*.042,.59,.7), .03, eye, 8)
		cyl(p, v(s*.04,.47,.68), .016,0.0,.1, bone, 5)
	box(p, v(0,.49,.69), v(.1,.035,.03), dark)
	for c in [[0,.9,.24,.12,0],[-.14,.84,.12,.09,30],[.14,.83,.14,.085,-30],[0,.76,-.06,.08,-10],[.04,.72,-.24,.065,-20]]:
		cyl(p, v(c[0],c[1],c[2]), 0.0, c[3]*.55, c[3]*2.8, crystal, 5, v(-18,0,c[4]))
	return p

func radio() -> Node3D:
	var p := Node3D.new()
	var wood := pbr("#7a4a2c", .6); var brass := pbr("#c29448", .35, .85); var dark := pbr("#1c2029", .7)
	var cloth := pbr("#cfc3a2", .9); var eye := pbr("#3fd0e0", .2, 0, 0, 2.8); var crystal := pbr("#8a45e0", .25, .2, 0, 0.45)
	var b := Node3D.new(); b.position = v(0,1.18,0); b.rotation_degrees = v(6,0,-8); p.add_child(b)
	box(b, v(0,0,0), v(.62,.5,.34), wood)
	cyl(b, v(0,.25,0), .31,.31,.34, wood, 16, v(90,0,0))
	box(b, v(0,-.27,0), v(.7,.07,.4), brass)
	cyl(b, v(0,.22,.19), .2,.2,.04, brass, 16, v(90,0,0))
	cyl(b, v(0,.22,.21), .16,.16,.03, cloth, 16, v(90,0,0))
	ball(b, v(0,.22,.23), .065, eye, 10)
	for x in [-.13,-.065,0,.065,.13]:
		box(b, v(x,-.11,.175), v(.028,.17,.02), brass)
	for s in [-1.0, 1.0]:
		cyl(b, v(s*.2,-.21,.19), .04,.04,.05, dark, 8, v(90,0,0))
		cyl(b, v(s*.38,.05,0), .04,.05,.16, brass, 8, v(0,0,90))
		cyl(b, v(s*.52,.05,0), .19,.07,.16, brass, 14, v(0,0,-s*90))
		cyl(b, v(s*.6,.05,0), .14,.14,.02, dark, 14, v(0,0,90))
	cyl(b, v(.18,.66,0), .012,.012,.4, brass, 6, v(0,0,-22))
	ball(b, v(.255,.85,0), .035, eye, 8)
	for c in [[-.2,-.16,.06],[-.03,-.06,-.1],[.17,.14,.02]]:
		var x: float = c[0]
		loft(p, [[v(x+c[1]*.5,.34+absf(c[2]),c[2]),.018,.018], [v(x+c[1],.6,c[2]),.028,.028], [v(x,.92,c[2]),.035,.035]], dark, 8)
		ball(p, v(x+c[1]*.5,.34+absf(c[2]),c[2]), .04, brass, 8)
	for c in [[-.48,1.62,0,.07],[.46,.82,.14,.055],[-.4,.74,-.1,.045]]:
		box(p, v(c[0],c[1],c[2]), Vector3.ONE*c[3], crystal, v(30,40,20))
	return p

func foreman() -> Node3D:
	var p := Node3D.new()
	var apron := pbr("#5a3a28", .7); var skin := pbr("#3f4a56", .8); var iron := pbr("#59626c", .35, .8)
	var brass := pbr("#b8893e", .4, .85); var dark := pbr("#22252c", .8); var fire := pbr("#ff7a2e", .3, 0, 0, 2.4)
	legs2(p, .28, pbr("#33302e", .9), dark, .9, 1.7)
	loft(p, [[v(0,.82,0),.36,.3], [v(0,1.1,0),.44,.38], [v(0,1.45,0),.54,.38], [v(0,1.8,0),.62,.36], [v(0,1.95,0),.42,.27], [v(0,2.02,0),.16,.15]], skin)
	loft(p, [[v(0,.6,.1),.4,.3], [v(0,.95,.1),.42,.34], [v(0,1.12,.1),.4,.32]], apron)
	cyl(p, v(0,1.45,.36), .27,.27,.12, iron, 12, v(90,0,0))
	cyl(p, v(0,1.45,.43), .19,.19,.03, fire, 12, v(90,0,0))
	for x in [-.09,0,.09]:
		box(p, v(x,1.45,.46), v(.03,.42,.03), dark)
	loft(p, [[v(0,1.05,0),.45,.39], [v(0,1.16,0),.46,.4]], brass)
	head(p, v(0,2.12,.08), pbr("#9a7462", .8), fire)
	loft(p, [[v(0,2.16,.07),.14,.15], [v(0,2.27,.05),.12,.13], [v(0,2.33,.05),.05,.06]], brass)
	box(p, v(0,2.07,.18), v(.2,.11,.07), dark)
	for s in [-1.0, 1.0]:
		box(p, v(s*.66,1.9,0), v(.4,.16,.46), iron, v(0,0,s*-22))
		arm(p, s, skin, dark, v(.6,1.76,0), v(.82,1.36,0), v(.84,.98,.14), .19)
		loft(p, [[v(s*.83,1.3,.01),.15,.16], [v(s*.845,1.02,.12),.13,.13]], iron, 16)
	for x in [-.24,.24]:
		cyl(p, v(x,2.05,-.36), .1,.1,.7, dark, 10)
		cyl(p, v(x,2.42,-.36), .13,.13,.07, brass, 10)
	cyl(p, v(-.92,.9,.5), .05,.05,1.1, apron, 8, v(58,0,0))
	box(p, v(-.92,1.2,.98), v(.3,.36,.42), iron, v(58,0,0))
	for d in [-.14,.14]:
		box(p, v(-.92,1.2+d*.85,.98+d*.53), v(.33,.37,.06), brass, v(58,0,0))
	return p

const ANIMS := {"idle": 4, "walk": 8, "attack": 6, "hurt": 3, "death": 8}

# hip, knee, shoulder height, arm |x| threshold, weapon side
const CFG := {
	"detective": {"hip": 1.0, "knee": .52, "sh": 1.49, "ax": .295, "side": 1.0, "kind": "shoot"},
	"merchant": {"hip": .8, "knee": .42, "sh": 1.36, "ax": .3, "side": 1.0, "kind": "greet"},
	"guard": {"hip": 1.0, "knee": .54, "sh": 1.52, "ax": .36, "side": -1.0, "kind": "swing"},
	"rifted": {"hip": .95, "knee": .5, "sh": 1.52, "ax": .28, "side": -1.0, "kind": "swing"},
	"warden": {"hip": 1.25, "knee": .66, "sh": 2.12, "ax": .66, "side": -1.0, "kind": "slam"},
	"scav": {"hip": .82, "knee": .44, "sh": 1.2, "ax": .26, "side": -1.0, "kind": "swing"},
	"gunner": {"hip": .98, "knee": .5, "sh": 1.46, "ax": 9.0, "side": 1.0, "kind": "rifle"},
	"crawler": {"hip": .55, "knee": .3, "sh": .6, "ax": 9.0, "side": 1.0, "kind": "lunge"},
	"radio": {"hip": .9, "knee": .5, "sh": 1.2, "ax": 9.0, "side": 1.0, "kind": "pulse"},
	"foreman": {"hip": .9, "knee": .48, "sh": 1.76, "ax": .56, "side": -1.0, "kind": "swing"},
}

var parts := []

func rel(root: Node, n: Node) -> Transform3D:
	var t := Transform3D()
	while n != root:
		t = n.transform * t
		n = n.get_parent()
	return t

func gather(root: Node3D, n: Node) -> void:
	if n is MeshInstance3D:
		var base: Transform3D = rel(root, n)
		var c: Vector3 = base * n.get_aabb().get_center()

		var leg := -1
		var q := n.get_parent()
		while q != root:
			if q.has_meta("leg"): leg = q.get_meta("leg")
			q = q.get_parent()
		parts.append({"n": n, "base": base, "c": c, "leg": leg, "parent": rel(root, n.get_parent())})
	for ch in n.get_children():
		gather(root, ch)

func rot(pivot: Vector3, axis: Vector3, a: float) -> Transform3D:
	return Transform3D(Basis(), pivot) * Transform3D(Basis(axis, a), Vector3.ZERO) * Transform3D(Basis(), -pivot)

func mv(x, y, z) -> Transform3D:
	return Transform3D(Basis(), Vector3(x, y, z))

func keyed(keys: Array, t: float) -> float:
	var x: float = t * (keys.size() - 1)
	var i := mini(int(x), keys.size() - 2)
	return lerpf(keys[i], keys[i + 1], x - i)

func pose(key: String, anim: String, f: int, count: int) -> void:
	var g: Dictionary = NEW[key]
	var rig: String = g.get("rig", "")
	var t := float(f) / count
	var u := float(f) / maxi(count - 1, 1)
	var ph := t * TAU
	var side: float = g.side
	var body := Transform3D()
	var arm_a := {1.0: 0.0, -1.0: 0.0}
	var breathe := 0.0
	if anim == "idle":
		breathe = sin(ph) * .015
		arm_a[1.0] = sin(ph) * .03
		arm_a[-1.0] = sin(ph) * .03
	elif anim == "walk":
		breathe = absf(cos(ph)) * .045 - .02
		arm_a[1.0] = sin(ph) * .42
		arm_a[-1.0] = -sin(ph) * .42
		body = rot(v(0, g.hip, 0), Vector3.RIGHT, .06)
	elif anim == "attack":
		if g.kind == "shoot":
			arm_a[side] = -keyed([0.3, 1.25, 1.5, 1.3, .8, .2], u)
			body = rot(v(0, g.hip, 0), Vector3.RIGHT, keyed([0, 0, -.12, -.06, 0, 0], u))
		elif g.kind == "swing":
			arm_a[side] = keyed([-.5, -2.0, -2.6, -.9, -.45, -.2], u)
			body = rot(v(0, g.hip, 0), Vector3.RIGHT, keyed([0, -.14, -.2, .3, .26, .1], u))
		elif g.kind == "slam":
			arm_a[1.0] = keyed([-.4, -1.9, -2.5, -.6, -.3, -.1], u)
			arm_a[-1.0] = arm_a[1.0]
			body = mv(0, keyed([0, .08, .12, -.22, -.18, -.05], u), 0)
		elif g.kind == "rifle":
			body = mv(0, 0, keyed([0, .02, -.14, -.08, -.03, 0], u)) * rot(v(0, g.hip, 0), Vector3.RIGHT, keyed([.04, .08, -.16, -.09, -.03, 0], u))
		elif g.kind == "lunge":
			body = mv(0, keyed([0, -.08, .25, .18, 0, 0], u), keyed([0, -.14, .18, .38, .2, 0], u)) * rot(v(0, .5, 0), Vector3.RIGHT, keyed([0, .18, -.45, .2, .08, 0], u))
		elif g.kind == "pulse":
			var k := keyed([1.0, .9, .84, 1.18, 1.08, 1.0], u)
			body = Transform3D(Basis(), v(0, 1.18, 0)) * Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO) * Transform3D(Basis(), -v(0, 1.18, 0))
		elif g.kind == "greet":
			arm_a[side] = keyed([0, -1.3, -2.1, -1.8, -2.1, -.6], u)
	elif anim == "hurt":
		var k: float = [1.0, .65, .25][f]
		body = mv(0, 0, -.14 * k) * rot(v(0, .1, 0), Vector3.RIGHT, -.2 * k)
		arm_a[1.0] = -.6 * k
		arm_a[-1.0] = -.6 * k
	elif anim == "death":
		var k := pow(u, 1.6)
		var mid := v(0, g.sh * .7, 0)
		var squash := func(s: Vector3) -> Transform3D:
			return Transform3D(Basis().scaled(s), Vector3.ZERO)
		match g.die:
			"back": body = mv(0, .12*k, .1*k) * rot(v(0,.05,0), Vector3.RIGHT, -1.45*k)
			"face": body = mv(0, .1*k, -.2*k) * rot(v(0,.05,0), Vector3.RIGHT, 1.45*k)
			"kneel": body = mv(0, -g.knee*.8*minf(1.0,k*1.6), 0) * rot(v(0,g.knee,0), Vector3.RIGHT, maxf(0.0,k-.45)*1.9)
			"spin": body = mv(0, -.85*k, 0) * rot(mid, Vector3.UP, u*9.0) * rot(mid, Vector3.BACK, 1.3*k)
			"tip": body = mv(0, -.35*k, 0) * rot(v(.9,.1,0), Vector3.BACK, -1.15*k)
			"roll": body = mv(0, -.12*k, 0) * rot(v(0,.3,0), Vector3.BACK, 2.6*k)
			"implode": body = Transform3D(Basis(), mid) * squash.call(Vector3.ONE*(1.0-.72*k)) * Transform3D(Basis(Vector3.UP, u*5.0), Vector3.ZERO) * Transform3D(Basis(), -mid)
			"split": body = Transform3D()
		arm_a[1.0] = -1.1 * sin(u * PI)
		arm_a[-1.0] = -1.1 * sin(u * PI)
	for p in parts:
		var c: Vector3 = p.c
		var s := 1.0 if c.x >= 0.0 else -1.0
		var x := Transform3D()
		var is_leg: bool = c.y < g.hip * .92 and absf(c.x) > .08 and absf(c.x) < g.get("legw", .25)
		var is_arm: bool = not is_leg and absf(c.x) > g.ax and c.y > .15 and c.z > -.19
		if rig == "quad":
			is_arm = false
			is_leg = absf(c.x) > .12 and c.y < .7
		if key == "warden":
			is_arm = absf(c.x) > g.ax
			is_leg = false
		if rig == "float":
			is_arm = absf(c.x) > g.ax
			is_leg = false
		if rig == "never":
			is_arm = false
			is_leg = false
			if anim != "death":
				x = mv(0, sin(ph) * .06, 0)
				if c.y < .9 and not is_arm: x = x * rot(v(c.x, .9, c.z), Vector3.RIGHT, sin(ph + c.x * 6.0) * (.4 if anim == "walk" else .15))
		if p.leg >= 0:
			if anim == "walk":
				var w: float = ph + p.leg * TAU / 3.0
				x = mv(0, maxf(0.0, sin(w)) * .16, sin(w) * .1)
		elif is_leg:
			var w := ph + (0.0 if s > 0 else PI)
			if rig == "quad" and c.z < 0.0: w += PI
			if anim == "walk":
				var swing := sin(w) * (.32 if rig == "quad" else .46)
				x = rot(v(0, g.hip, c.z if rig == "quad" else 0.0), Vector3.RIGHT, -swing)
				x = mv(0, maxf(0.0, cos(w)) * .09, 0) * x
				if c.y < g.knee and rig != "quad":
					var knee := v(0, g.knee, sin(swing) * (g.hip - g.knee))
					x = rot(knee, Vector3.RIGHT, maxf(0.0, cos(w)) * .6) * x
		elif is_arm:
			var a: float = arm_a[s]
			var pivot := v(0, g.sh, 0)
			var gun: bool = key == "detective" and s > 0 and c.z > .12 and c.y < 1.0
			if gun:
				var moved: Vector3 = rot(pivot, Vector3.RIGHT, a) * v(c.x, c.y, .06)
				x = Transform3D(Basis(), moved - v(c.x, c.y, .06))
			else:
				x = rot(pivot, Vector3.RIGHT, a)
			x = mv(0, breathe + (sin(ph) * .06 if rig == "float" and anim != "death" else 0.0), 0) * x
		elif rig != "float" and c.y >= g.hip * .92:
			x = mv(0, breathe, 0)
		var side_body := body
		if anim == "death" and g.die == "split":
			side_body = mv(s * .25 * u, 0, 0) * rot(v(0,.05,0), Vector3.BACK, -s * 1.35 * pow(u,1.6))
		var full: Transform3D = side_body * x * p.base
		p.n.transform = p.parent.affine_inverse() * full

const NEW := {
	"sky_porter": {"hip": 1.0, "knee": .52, "sh": 1.49, "ax": .27, "side": -1.0, "kind": "swing", "die": "back"},
	"cherub": {"hip": .9, "knee": .5, "sh": 1.2, "ax": 9.0, "side": 1.0, "kind": "pulse", "rig": "float", "die": "spin"},
	"valet": {"hip": 1.1, "knee": .58, "sh": 1.64, "ax": .27, "side": -1.0, "kind": "swing", "die": "kneel"},
	"auctioneer": {"hip": .98, "knee": .5, "sh": 1.46, "ax": 9.0, "side": 1.0, "kind": "rifle", "die": "back"},
	"appraiser": {"hip": .9, "knee": .48, "sh": 1.76, "ax": .57, "side": -1.0, "kind": "swing", "die": "kneel", "legw": .45},
	"magnate": {"hip": 1.2, "knee": .64, "sh": 2.3, "ax": .72, "side": -1.0, "kind": "slam", "die": "kneel", "legw": .55},
	"diver": {"hip": .9, "knee": .48, "sh": 1.42, "ax": .4, "side": -1.0, "kind": "swing", "die": "face"},
	"angler": {"hip": .92, "knee": .48, "sh": 1.36, "ax": 9.0, "side": 1.0, "kind": "rifle", "die": "face"},
	"dredger": {"hip": .9, "knee": .48, "sh": 1.76, "ax": .6, "side": -1.0, "kind": "swing", "die": "face", "legw": .46},
	"tidebell": {"hip": 1.0, "knee": .5, "sh": 1.9, "ax": .95, "side": -1.0, "kind": "slam", "rig": "float", "die": "tip"},
	"stalker": {"hip": .7, "knee": .36, "sh": .8, "ax": 9.0, "side": 1.0, "kind": "lunge", "rig": "quad", "die": "roll"},
	"acolyte": {"hip": .9, "knee": .5, "sh": 1.4, "ax": 9.0, "side": 1.0, "kind": "pulse", "rig": "float", "die": "implode"},
	"twin": {"hip": .9, "knee": .48, "sh": 1.82, "ax": .58, "side": -1.0, "kind": "swing", "die": "split", "legw": .46},
	"threshold": {"hip": 1.0, "knee": .5, "sh": 2.0, "ax": 1.1, "side": -1.0, "kind": "slam", "rig": "float", "die": "implode"},
}
# ---------------- district roster ----------------
func M(hex: String, glow := 0.0, metal := 0.0) -> StandardMaterial3D:
	return pbr(hex, .35 if metal > 0.0 else .75, metal, 0.0, glow)

## Elliptical blob/tube helper: rings given as [x, y, z, radius]
func tube(p, rings: Array, m, seg := 16):
	var r := []
	for a in rings:
		r.append([v(a[0], a[1], a[2]), a[3], a[3]])
	loft(p, r, m, seg)

func sky_porter() -> Node3D:
	var p := Node3D.new()
	var suit := M("#d9d2bc"); var blue := M("#4f86b0"); var brass := M("#c29448",0,.85); var skin := M("#c9966f")
	legs2(p, .14, blue, M("#3a2a20"), 1.0, .95)
	tube(p, [[0,.96,0,.2],[0,1.2,0,.19],[0,1.45,0,.27],[0,1.6,0,.1]], suit)
	for s in [-1.0, 1.0]:
		arm(p, s, suit, skin)
		# canvas glider wings on a brass frame
		box(p, v(s*.34,1.62,-.3), v(.66,.05,.04), brass, v(0,0,s*26))
		for i in 3:
			box(p, v(s*(.26+i*.17),1.46+i*.11,-.31), v(.14,.5-i*.09,.02), M("#eef4f8"), v(0,0,s*26))
	head(p, v(0,1.76,0), skin, M("#1a1d24"))
	tube(p, [[0,1.84,0,.15],[0,1.93,0,.14],[0,1.95,0,.02]], blue)
	box(p, v(0,1.84,.13), v(.2,.025,.1), brass)
	cyl(p, v(-.47,1.05,.3), .025,.025,1.1, brass, 6, v(55,0,0))
	box(p, v(-.47,1.42,.82), v(.22,.06,.07), M("#59626c",0,.8), v(-35,0,0))
	return p

func cherub() -> Node3D:
	var p := Node3D.new()
	var brass := M("#d9b36a",0,.85); var white := M("#eae6d8"); var glow := M("#8fd8ff",2.6)
	ball(p, v(0,1.12,0), .24, brass, 16)
	ball(p, v(0,1.47,.02), .17, white, 16)
	cyl(p, v(0,1.68,0), .2,.2,.025, M("#ffe08a",1.6), 16)
	for s in [-1.0, 1.0]:
		ball(p, v(s*.06,1.49,.17), .03, glow, 8)
		for i in 4:
			box(p, v(s*(.3+i*.12),1.3-i*.02+i*.07,-.12), v(.13,.4-i*.06,.03), white, v(0,0,s*-(35+i*12)))
	cyl(p, v(0,1.12,.3), .13,.035,.34, brass, 12, v(90,0,0))
	ball(p, v(0,1.12,.45), .06, glow, 10)
	cyl(p, v(0,.8,0), .09,.02,.3, brass, 10)
	return p

func valet() -> Node3D:
	var p := Node3D.new()
	var coat := M("#8c2434"); var black := M("#1b1a22"); var gold := M("#e0b550",0,.9); var white := M("#e8e2d0")
	legs2(p, .12, black, black, 1.1, .85)
	tube(p, [[0,1.04,0,.17],[0,1.3,0,.16],[0,1.6,0,.25],[0,1.74,0,.09]], coat)
	box(p, v(0,1.42,.19), v(.1,.44,.03), white)
	for s in [-1.0, 1.0]:
		box(p, v(s*.13,.86,-.14), v(.13,.52,.03), coat, v(10,0,s*6))
		arm(p, s, coat, white, v(.23,1.64,0), v(.36,1.3,0), v(.4,1.0,.06), .075)
	head(p, v(0,1.9,0), gold, black)
	cyl(p, v(0,2.02,0), .21,.21,.025, black, 14)
	cyl(p, v(0,2.18,0), .12,.12,.3, black, 14)
	cyl(p, v(0,2.07,0), .125,.125,.05, coat, 14)
	cyl(p, v(-.45,.8,.22), .022,.022,.95, gold, 6, v(30,0,0))
	ball(p, v(-.45,1.22,-.01), .07, gold, 8)
	return p

func auctioneer() -> Node3D:
	var p := Node3D.new()
	var vest := M("#4a2a58"); var gold := M("#e0b550",0,.9); var dark := M("#22202a"); var skin := M("#c9966f")
	legs2(p, .2, dark, dark, .98, 1.2)
	tube(p, [[0,.92,0,.3],[0,1.15,.03,.36],[0,1.42,0,.29],[0,1.55,0,.1]], vest)
	for s in [-1.0, 1.0]:
		arm(p, s, vest, skin, v(.3,1.46,0), v(.42,1.2,.08), v(.26,1.12,.3), .095)
		ball(p, v(s*.08,1.72,.12), .045, gold, 8)
	head(p, v(0,1.7,0), skin, dark)
	tube(p, [[0,1.8,0,.16],[0,1.86,0,.13],[0,1.88,0,.02]], gold)
	# gramophone horn carried as a long gun
	cyl(p, v(.19,1.11,.55), .04,.04,.6, gold, 8, v(90,0,0))
	cyl(p, v(.19,1.11,.92), .2,.05,.24, gold, 14, v(90,0,0))
	box(p, v(.19,1.02,.28), v(.14,.16,.3), M("#6e432a"))
	return p

func appraiser() -> Node3D:
	var p := Node3D.new()
	var robe := M("#5c1f30"); var gold := M("#e0b550",0,.9); var dark := M("#201a22"); var skin := M("#b98a6c")
	legs2(p, .28, dark, gold, .9, 1.6)
	tube(p, [[0,.62,0,.48],[0,1.1,0,.42],[0,1.5,0,.55],[0,1.82,0,.5],[0,2.0,0,.16]], robe, 24)
	tube(p, [[0,1.04,0,.46],[0,1.15,0,.46]], gold, 24)
	for i in 5:
		ball(p, v(0,1.25+i*.15,.5), .045, gold, 8)
	for s in [-1.0, 1.0]:
		arm(p, s, robe, gold, v(.56,1.76,0), v(.8,1.38,0), v(.84,1.0,.12), .17)
		tube(p, [[s*.6,1.86,0,.18],[s*.7,1.96,0,.24],[s*.66,2.06,0,.05]], gold)
	head(p, v(0,2.14,.06), skin, dark)
	cyl(p, v(.07,2.16,.21), .07,.07,.03, gold, 14, v(90,0,0))
	ball(p, v(.07,2.16,.23), .035, M("#8fe0ff",2.4), 8)
	tube(p, [[0,2.26,0,.2],[0,2.5,0,.16],[0,2.56,0,.04]], dark)
	# balance scales carried over the back, gavel in hand
	box(p, v(0,2.5,-.42), v(1.5,.06,.06), gold)
	cyl(p, v(0,2.1,-.42), .04,.04,.85, gold, 8)
	for s in [-1.0, 1.0]:
		cyl(p, v(s*.7,2.3,-.42), .008,.008,.4, gold, 4)
		cyl(p, v(s*.7,2.08,-.42), .2,.08,.07, gold, 14)
	cyl(p, v(-.9,.95,.5), .05,.05,1.0, dark, 8, v(58,0,0))
	cyl(p, v(-.9,1.22,.94), .22,.22,.55, gold, 12, v(0,0,90))
	return p

func magnate() -> Node3D:
	var p := Node3D.new()
	var gold := M("#e0b550",0,.9); var marble := M("#d8d0c0"); var velvet := M("#6e1a30"); var lit := M("#ffe9a0",2.4)
	legs2(p, .34, velvet, gold, 1.2, 2.0)
	tube(p, [[0,1.1,0,.42],[0,1.6,0,.38],[0,2.1,0,.66],[0,2.45,0,.52],[0,2.6,0,.18]], marble, 28)
	for y in [1.25,1.75]:
		tube(p, [[0,y,0,.47],[0,y+.1,0,.46]], gold, 24)
	cyl(p, v(0,2.06,.6), .2,.2,.08, lit, 16, v(90,0,0))
	for s in [-1.0, 1.0]:
		ball(p, v(s*.78,2.42,0), .28, gold, 12)
		arm(p, s, gold, marble, v(.76,2.3,0), v(1.04,1.75,0), v(1.06,1.2,.16), .22)
		ball(p, v(s*1.08,1.1,.18), .24, gold, 12)
		box(p, v(s*.34,.9,-.3), v(.34,1.5,.06), velvet, v(-8,0,s*8))
	head(p, v(0,2.82,.04), marble, lit)
	for i in 7:
		var x := -.2 + i * .066
		cyl(p, v(x,3.08 + (.06 if i % 2 == 0 else 0.0),0), 0.0,.045,.2, gold, 6)
	for i in 13:
		var a := deg_to_rad(-20 + i * 18.3)
		box(p, v(cos(a)*.75,2.72+sin(a)*.62,-.42), v(.5,.06,.04), gold, v(0,0,rad_to_deg(a)))
	return p

func diver() -> Node3D:
	var p := Node3D.new()
	var canvas := M("#6d7458"); var copper := M("#b06a3c",0,.8); var dark := M("#26302f"); var glass := M("#3fd0c0",1.6)
	legs2(p, .2, canvas, copper, .9, 1.45)
	tube(p, [[0,.84,0,.27],[0,1.1,0,.27],[0,1.38,0,.36],[0,1.5,0,.2]], canvas)
	tube(p, [[0,1.46,0,.3],[0,1.54,0,.27]], copper)
	for s in [-1.0, 1.0]:
		arm(p, s, canvas, dark, v(.34,1.42,0), v(.48,1.14,0), v(.5,.86,.1), .11)
	ball(p, v(0,1.73,0), .24, copper, 18)
	cyl(p, v(0,1.73,.22), .12,.12,.06, copper, 14, v(90,0,0))
	ball(p, v(0,1.73,.23), .085, glass, 10)
	for x in [-.12,.12]:
		cyl(p, v(x,1.3,-.33), .09,.09,.5, copper, 10)
	cyl(p, v(-.54,.9,.34), .035,.035,.65, dark, 6, v(70,0,0))
	box(p, v(-.54,1.03,.66), v(.2,.1,.1), M("#59626c",0,.8), v(-20,0,0))
	return p

func angler() -> Node3D:
	var p := Node3D.new()
	var slick := M("#1f4a4c"); var skin := M("#7a9c8c"); var rust := M("#8a5436",0,.6); var lure := M("#c8ff7a",3.0)
	legs2(p, .16, slick, M("#14201f"), .92, 1.05)
	tube(p, [[0,.86,0,.2],[0,1.1,-.04,.22],[0,1.36,0,.3],[0,1.46,.08,.1]], slick)
	for s in [-1.0, 1.0]:
		arm(p, s, slick, skin, v(.28,1.36,.05), v(.38,1.12,.14), v(.24,1.1,.34), .08)
	head(p, v(0,1.54,.2), skin, lure)
	for s in [-1.0, 1.0]:
		box(p, v(s*.19,1.56,.16), v(.02,.16,.14), skin, v(0,s*30,0))
	tube(p, [[0,1.66,.14,.025],[0,2.0,.2,.02],[0,2.06,.45,.016],[0,1.86,.6,.012]], slick, 8)
	ball(p, v(0,1.82,.62), .075, lure, 10)
	cyl(p, v(.19,1.11,.55), .055,.055,.75, rust, 8, v(90,0,0))
	cyl(p, v(.19,1.11,1.02), 0.0,.06,.22, M("#c8d0d4",0,.9), 6, v(90,0,0))
	return p

func dredger() -> Node3D:
	var p := Node3D.new()
	var iron := M("#3f5a58",0,.6); var rust := M("#9a5a38",0,.6); var dark := M("#1c2626"); var glow := M("#3fe0c8",2.4)
	legs2(p, .3, iron, dark, .9, 1.8)
	tube(p, [[0,.82,0,.34],[0,1.3,0,.46],[0,1.75,0,.6],[0,1.98,0,.3]], rust, 24)
	for y in [1.2,1.72]:
		tube(p, [[0,y,0,.58 if y > 1.5 else .47],[0,y+.08,0,.57 if y > 1.5 else .47]], iron, 24)
	for s in [-1.0, 1.0]:
		arm(p, s, iron, dark, v(.6,1.76,0), v(.84,1.36,0), v(.86,.98,.14), .2)
	ball(p, v(0,2.08,.1), .24, iron, 14)
	box(p, v(0,2.1,.33), v(.26,.07,.04), glow)
	# crane jib over one shoulder, anchor in the fist
	cyl(p, v(.45,2.4,-.2), .06,.06,.9, dark, 8, v(0,0,-35))
	cyl(p, v(.72,2.45,-.2), .012,.012,.7, iron, 4)
	cyl(p, v(-.9,1.05,.55), .06,.06,1.1, dark, 8, v(65,0,0))
	box(p, v(-.9,1.3,1.02), v(.75,.12,.12), rust, v(-25,0,0))
	for s in [-1.0, 1.0]:
		cyl(p, v(-.9+s*.36,1.42,.96), 0.0,.09,.28, rust, 6, v(-25,0,0))
	return p

func tidebell() -> Node3D:
	var p := Node3D.new()
	var bronze := M("#5a7a66",0,.75); var dark := M("#1c2a2a"); var flesh := M("#8a4a66"); var glow := M("#c8ff7a",2.6)
	tube(p, [[0,1.15,0,.98],[0,1.35,0,.82],[0,2.0,0,.72],[0,2.55,0,.58],[0,2.85,0,.3],[0,2.95,0,.04]], bronze, 32)
	tube(p, [[0,1.13,0,1.02],[0,1.24,0,.98]], M("#a8864a",0,.85), 32)
	for i in 3:
		var x := -.34 + i * .34
		ball(p, v(x,1.92 + (.14 if i == 1 else 0.0),.68), .15 if i == 1 else .1, glow, 12)
		cyl(p, v(x,1.92 + (.14 if i == 1 else 0.0),.64), .19 if i == 1 else .13,.19 if i == 1 else .13,.07, dark, 14, v(90,0,0))
	cyl(p, v(0,3.05,0), .16,.16,.09, dark, 12, v(90,0,0))
	for k in 6:
		var a := TAU * k / 6.0 + .5
		tube(p, [[cos(a)*.5,1.2,sin(a)*.5,.17],[cos(a)*.75,.7,sin(a)*.75,.13],[cos(a)*.9,.28,sin(a)*.9,.1],[cos(a)*1.15,.08,sin(a)*1.15,.05]], flesh, 12)
	for s in [-1.0, 1.0]:
		tube(p, [[s*.72,1.9,.1,.17],[s*1.18,1.65,.25,.14],[s*1.25,1.15,.45,.11],[s*1.1,.95,.75,.08]], flesh, 12)
		ball(p, v(s*1.08,.95,.82), .13, dark, 10)
	return p

func stalker() -> Node3D:
	var p := Node3D.new()
	var void_ := M("#231a35"); var bone := M("#cfc6b4"); var crystal := M("#c060ff",1.8)
	tube(p, [[0,.62,-.5,.08],[0,.72,-.3,.19],[0,.76,.05,.15],[0,.9,.3,.24],[0,.82,.48,.1]], void_)
	for s in [-1.0, 1.0]:
		tube(p, [[s*.18,.86,.28,.09],[s*.4,.58,.4,.06],[s*.34,.04,.6,.045]], void_, 10)
		tube(p, [[s*.15,.7,-.32,.09],[s*.34,.46,-.5,.06],[s*.3,.04,-.36,.045]], void_, 10)
	head(p, v(0,.86,.66), void_, crystal)
	for s in [-1.0, 1.0]:
		cyl(p, v(s*.1,1.04,.62), 0.0,.035,.34, bone, 5, v(-35,0,s*-22))
	for i in 5:
		cyl(p, v(0,1.12-absf(i-1)*.05,.3-i*.19), 0.0,.07,.46-i*.04, crystal, 4, v(-28,0,0))
	tube(p, [[0,.66,-.48,.06],[0,.92,-.74,.04],[0,1.18,-.72,.02]], void_, 8)
	cyl(p, v(0,1.24,-.68), 0.0,.06,.24, crystal, 4, v(40,0,0))
	return p

func acolyte() -> Node3D:
	var p := Node3D.new()
	var robe := M("#31244a"); var trim := M("#b9a0e8"); var dark := M("#0d0a14"); var crystal := M("#c060ff",2.4)
	tube(p, [[0,.34,0,.08],[0,.62,0,.3],[0,1.1,0,.19],[0,1.42,0,.28],[0,1.54,0,.1]], robe)
	tube(p, [[0,1.52,-.02,.13],[0,1.74,-.02,.19],[0,1.92,-.06,.12],[0,2.0,-.1,.02]], robe)
	ball(p, v(0,1.7,.09), .12, dark, 10)
	box(p, v(0,1.72,.21), v(.1,.03,.02), crystal)
	box(p, v(0,1.0,.2), v(.07,.8,.02), trim, v(-6,0,0))
	for s in [-1.0, 1.0]:
		tube(p, [[s*.26,1.42,0,.08],[s*.42,1.24,.1,.1],[s*.44,1.14,.26,.05]], robe, 10)
		cyl(p, v(s*.46,1.32,.34), 0.0,.06,.2, crystal, 4)
		cyl(p, v(s*.46,1.14,.34), .06,0.0,.2, crystal, 4)
	for i in 8:
		var a := TAU * i / 8.0
		box(p, v(cos(a)*.34,1.72+sin(a)*.34,-.26), v(.09,.09,.05), crystal, v(0,0,rad_to_deg(a)+45))
	return p

func twin() -> Node3D:
	var p := Node3D.new()
	var flesh := M("#6a5a74"); var cloth := M("#2a2236"); var crystal := M("#c060ff",2.0); var white := M("#f4f0ff",2.6)
	legs2(p, .3, cloth, M("#141018"), .9, 1.65)
	tube(p, [[0,.82,0,.34],[0,1.15,0,.3],[0,1.35,0,.36]], cloth)
	for s in [-1.0, 1.0]:
		tube(p, [[s*.12,1.3,0,.26],[s*.34,1.65,0,.3],[s*.4,1.95,0,.2],[s*.4,2.05,0,.08]], flesh)
		head(p, v(s*.4,2.18,.06), flesh, white)
		arm(p, s, flesh, cloth, v(.62,1.82,0), v(.84,1.4,0), v(.86,1.0,.14), .17)
	# the Rift seam that split one body into two
	for i in 7:
		cyl(p, v(0,1.35+i*.17,.14-i*.015), 0.0,.09,.3, crystal, 4, v(15,0,(i%3-1)*30))
	cyl(p, v(-.9,1.15,.6), 0.0,.16,1.2, crystal, 4, v(62,0,0))
	return p

func threshold() -> Node3D:
	var p := Node3D.new()
	var slab := M("#2a2238",0,.4); var edge := M("#8a6ac8",0,.5); var core := M("#f4eaff",3.2); var crystal := M("#c060ff",2.2)
	for i in 12:
		var a := TAU * i / 12.0
		var r := 1.0 + (.1 if i % 3 == 0 else 0.0)
		box(p, v(cos(a)*r,2.0+sin(a)*r,0), v(.24,.48,.28), slab, v(0,0,rad_to_deg(a)))
		box(p, v(cos(a)*(r-.14),2.0+sin(a)*(r-.14),.04), v(.05,.44,.24), edge, v(0,0,rad_to_deg(a)))
	ball(p, v(0,2.0,0), .34, core, 18)
	for i in 6:
		var a := TAU * i / 6.0 + .3
		cyl(p, v(cos(a)*.56,2.0+sin(a)*.56,0), 0.0,.09,.36, crystal, 4, v(0,0,rad_to_deg(a)-90))
	for s in [-1.0, 1.0]:
		tube(p, [[s*1.3,1.75,.2,.13],[s*1.4,1.3,.35,.2],[s*1.36,1.05,.45,.14]], slab, 8)
		for f in [-.12,0.0,.12]:
			cyl(p, v(s*(1.36+f),.82,.5), .06,0.0,.4, edge, 5)
	for c in [[0,.65,0,.3],[-.3,.35,.2,.18],[.34,.28,-.15,.14],[0,3.4,0,.2]]:
		cyl(p, v(c[0],c[1],c[2]), 0.0,c[3]*.5,c[3]*2.2, crystal, 4, v(180 if c[1] < 2 else 0,0,c[0]*40))
	return p
func _init() -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#66789a")
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l in [[v(-42,30,0), "#ffd9a8", 1.05], [v(-18,200,0), "#3fd0e0", 0.9]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = Color(l[1])
		sun.light_energy = l[2]
		sun.shadow_enabled = l[2] > 1.0
		vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	flat = true
	var models := {}
	for k in NEW:
		models[k] = call(k)
	var d := v(0, sin(deg_to_rad(28)), cos(deg_to_rad(28)))
	var flash := StandardMaterial3D.new()
	flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash.albedo_color = Color(1, .95, .9, .65)
	for key in models:
		var m: Node3D = models[key]
		var boss: bool = key in ["appraiser", "magnate", "dredger", "tidebell", "twin", "threshold"]
		vp.size = Vector2i(448, 448) if boss else Vector2i(288, 288)
		cam.size = vp.size.y * 2.3 / 160.0
		var mid := v(0, 1.4 if boss else (.7 if key == "stalker" else .98), 0)
		cam.look_at_from_position(mid + d * 8.0, mid, Vector3.UP)
		vp.add_child(m)
		parts = []
		gather(m, m)
		for p in parts:
			p["model"] = m
		var muzzle: Node3D = null
		if NEW[key].kind == "rifle":
			muzzle = Node3D.new()
			m.add_child(muzzle)
			var fm := pbr("#ffd27a", .2, 0, 0, 3.0)
			ball(muzzle, Vector3.ZERO, .07, fm, 6)
			box(muzzle, Vector3.ZERO, v(.26, .03, .03), fm)
			box(muzzle, Vector3.ZERO, v(.03, .26, .03), fm)
			muzzle.visible = false
		var list: Dictionary = ANIMS.duplicate()
		if key == "detective": list["dodge"] = 8
		for anim in list:
			for dir in 8:
				m.rotation_degrees.y = dir * 45 + 20
				for f in list[anim]:
					if anim == "dodge":
						pose(key, "idle", 0, 4)
						var u: float = float(f) / (list[anim] - 1)
						var tuck := Basis().scaled(Vector3(1, 1.0 - .4 * sin(u * PI), 1))
						var roll := rot(v(0, .7, 0), Vector3.RIGHT, u * TAU)
						var y := -.2 * sin(u * PI)
						for p in parts:
							var full: Transform3D = mv(0, y, .2 * sin(u * PI)) * roll * Transform3D(tuck, Vector3.ZERO) * p.base
							p.n.transform = p.parent.affine_inverse() * full
					else:
						pose(key, anim, f, list[anim])
					for p in parts:
						p.n.material_overlay = flash if anim == "hurt" and f == 0 else null
					if muzzle:
						muzzle.visible = anim == "attack" and f == 2
						muzzle.position = v(.19, 1.11, 1.12)
					for i in 2:
						await process_frame
					vp.get_texture().get_image().save_png("/tmp/models/anim2/%s_%s_%d_%d.png" % [key, anim, dir, f])
		vp.remove_child(m)
		print("done ", key)
	quit()
