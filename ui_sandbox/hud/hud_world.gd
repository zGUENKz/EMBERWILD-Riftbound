extends Node3D
## Disposable isometric test environment with generated pixel-art textures.

const Art := preload("res://ui_sandbox/hud/hud_art.gd")

var camera: Camera3D
var player: Node3D
var enemy: Node3D
var terminal: Node3D
var drop_nodes := {}

func _ready() -> void:
	name = "World"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070c14")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6c8aa0")
	env.ambient_light_energy = 0.75
	var environment := WorldEnvironment.new()
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 20, 0)
	sun.light_color = Color("#ffd9a0")
	sun.light_energy = 1.1
	add_child(sun)
	var floor_mat := _textured(_tile_texture(Color("#1f5e63"), Color("#194a52"), Color("#7a5230")), Vector3(0.5, 0.5, 0.5))
	var wall_mat := _textured(_tile_texture(Color("#2c3542"), Color("#1f2733"), Color("#5c6770")), Vector3(0.8, 0.8, 0.8))
	_box(self, Vector3(0, -0.25, 0), Vector3(26, 0.5, 26), floor_mat)
	_box(self, Vector3(0, 1.3, -8.7), Vector3(18, 2.6, 0.6), wall_mat)
	_box(self, Vector3(-8.7, 1.3, 0), Vector3(0.6, 2.6, 18), wall_mat)
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_column(Vector3(x, 0, -8.0))
		_column(Vector3(-8.0, 0, x))
	var gold := _flat(Art.BRASS)
	_box(self, Vector3(0, 2.66, -8.6), Vector3(18, 0.12, 0.7), gold)
	_box(self, Vector3(-8.6, 2.66, 0), Vector3(0.7, 0.12, 18), gold)
	for t in [-6.0, -2.0, 2.0, 6.0]:
		_box(self, Vector3(t, 2.0, -7.55), Vector3(0.18, 0.3, 0.1), _flat(Color("#ffc878"), true))
		_box(self, Vector3(-7.55, 2.0, t), Vector3(0.1, 0.3, 0.18), _flat(Color("#ffc878"), true))
	terminal = Node3D.new()
	add_child(terminal)
	_box(terminal, Vector3(0, 0.2, 0), Vector3(1.1, 0.4, 1.1), _flat(Art.BRASS))
	_box(terminal, Vector3(0, 0.95, 0), Vector3(0.7, 1.1, 0.7), _flat(Color("#1d3a3f")))
	_box(terminal, Vector3(0, 1.65, 0), Vector3(0.9, 0.3, 0.9), _flat(Art.SHIELD, true))
	player = _figure(Color("#2f7a73"), Art.BRASS)
	enemy = _figure(Color("#8c2f2b"), Color("#3c3f40"))
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 11.0
	camera.rotation_degrees = Vector3(-35.26, 45, 0)
	add_child(camera)
	camera.current = true

func _tile_texture(a: Color, b: Color, seam: Color) -> ImageTexture:
	var image := Image.create_empty(32, 32, false, Image.FORMAT_RGB8)
	var noise := RandomNumberGenerator.new()
	noise.seed = 1912
	for y in 32:
		for x in 32:
			var color := a if (x / 16 + y / 16) % 2 == 0 else b
			color = color.darkened(noise.randf() * 0.14)
			if x % 16 == 0 or y % 16 == 0:
				color = color.darkened(0.35)
			if x == 0 or y == 0 or absi(x - 16) + absi(y - 16) == 4:
				color = seam
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _textured(texture: Texture2D, scale: Vector3) -> StandardMaterial3D:
	var material := _flat(Color.WHITE)
	material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = scale
	return material

func _flat(color: Color, glow := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	if glow:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _box(parent: Node3D, at: Vector3, dimensions: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)

func _column(at: Vector3) -> void:
	_box(self, at + Vector3(0, 0.15, 0), Vector3(0.8, 0.3, 0.8), _flat(Art.BRASS))
	_box(self, at + Vector3(0, 1.6, 0), Vector3(0.45, 2.6, 0.45), _flat(Color("#b7ad93")))
	_box(self, at + Vector3(0, 3.0, 0), Vector3(0.7, 0.2, 0.7), _flat(Art.BRASS))

func _figure(coat: Color, trim: Color) -> Node3D:
	var figure := Node3D.new()
	add_child(figure)
	_box(figure, Vector3(0, 0.55, 0), Vector3(0.55, 0.8, 0.4), _flat(coat))
	_box(figure, Vector3(0, 1.0, 0), Vector3(0.8, 0.18, 0.46), _flat(trim))
	_box(figure, Vector3(0, 1.3, 0), Vector3(0.36, 0.36, 0.36), _flat(Color("#c9ab86")))
	for x in [-0.15, 0.15]:
		_box(figure, Vector3(x, 0.08, 0), Vector3(0.2, 0.3, 0.28), _flat(Color("#17201f")))
	return figure

func sync(state: RefCounted, delta: float, snap := false) -> void:
	player.position = Vector3(state.player.x, 0, state.player.y)
	enemy.visible = state.enemy_alive
	enemy.position = Vector3(state.enemy.x, 0, state.enemy.y)
	terminal.position = Vector3(state.terminal.x, 0, state.terminal.y)
	var focus := player.position + Vector3(0, 0.6, 0) + camera.transform.basis.z * 20.0
	camera.position = focus if snap else camera.position.lerp(focus, minf(1.0, delta * 6.0))
	var live := {}
	for drop in state.drops:
		var key := "%d_%s" % [drop.uid, drop.item]
		live[key] = true
		if not drop_nodes.has(key):
			var sprite := Sprite3D.new()
			sprite.texture = Art.icon(drop.item)
			sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sprite.pixel_size = 0.065
			sprite.modulate = Art.GUN if state.ITEMS[drop.item].cat == "gun" else Art.VIGOR
			add_child(sprite)
			drop_nodes[key] = sprite
		drop_nodes[key].position = Vector3(drop.pos.x, 0.65, drop.pos.y)
	for key in drop_nodes.keys():
		if not live.has(key):
			drop_nodes[key].queue_free()
			drop_nodes.erase(key)
