extends Node3D
## Disposable isometric test environment with generated pixel-art textures.

const Art := preload("res://ui_sandbox/hud/hud_art.gd")

# Unshaded with baked directional shading. Godot's lit scene shader failed to link on a
# GLES 3.0 device with a low fragment uniform limit, so the test world avoids lights.
const SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color = vec3(1.0);
uniform sampler2D pattern : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform float uv_scale = 1.0;
uniform float glow = 0.0;
varying vec3 world_position;
varying vec3 world_normal;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = abs(world_normal);
	vec2 uv = n.y > 0.5 ? world_position.xz : (n.x > 0.5 ? world_position.zy : world_position.xy);
	float light = 0.6 + 0.4 * max(dot(world_normal, vec3(0.21, 0.79, 0.58)), 0.0);
	ALBEDO = tint * texture(pattern, uv * uv_scale).rgb * mix(light, 1.0, glow);
}
"""

var camera: Camera3D
var player: Node3D
var enemy: Node3D
var terminal: Node3D
var drop_nodes := {}
var shader := Shader.new()

func _ready() -> void:
	name = "World"
	shader.code = SHADER
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b1b20")
	var environment := WorldEnvironment.new()
	environment.environment = env
	add_child(environment)
	var floor_mat := _textured(_tile_texture(Color("#2f5456"), Color("#24434a"), Art.BRASS.darkened(0.25)), 0.5)
	var wall_mat := _textured(_tile_texture(Color("#3b3f3d"), Color("#2b302f"), Color("#6f6248")), 0.8)
	_box(self, Vector3(0, -0.25, 0), Vector3(26, 0.5, 26), floor_mat)
	_box(self, Vector3(0, 1.3, -8.7), Vector3(18, 2.6, 0.6), wall_mat)
	_box(self, Vector3(-8.7, 1.3, 0), Vector3(0.6, 2.6, 18), wall_mat)
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_column(Vector3(x, 0, -8.0))
		_column(Vector3(-8.0, 0, x))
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

func _textured(texture: Texture2D, scale: float) -> ShaderMaterial:
	var material := _flat(Color.WHITE)
	material.set_shader_parameter("pattern", texture)
	material.set_shader_parameter("uv_scale", scale)
	return material

func _flat(color: Color, glow := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("glow", 1.0 if glow else 0.0)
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
	_box(self, at + Vector3(0, 1.6, 0), Vector3(0.45, 2.6, 0.45), _flat(Color("#8d8368")))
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
