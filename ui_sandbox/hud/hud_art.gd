extends RefCounted
## Palette, fonts, Art Deco frames and hand-authored pixel icons (no external textures).

const INK := Color("#05100f")
const TEAL := Color("#0d2b2c")
const METAL := Color("#1a2628")
const BRASS := Color("#c29a55")
const IVORY := Color("#eee4c8")
const MUTED := Color("#93a49b")
const HP := Color("#c23a30")
const SHIELD := Color("#46b9d6")
const SALT := Color("#d8cfb0")
const GUN := Color("#e0b253")
const VIGOR := Color("#a377e0")

# '#' body, 'o' highlight, '.' transparent
const ICONS := {
	"pistol": ["................", "..##########o...", "..###########...", "..####..........", "..###.#.........", ".####..#........", ".###...#........", ".###............", "####............", "###............."],
	"machine_gun": ["................", "...o............", "..###########o..", "#############...", "####.###........", "###..####.......", "##...#.##.......", ".....#.##.......", "......##........", "................"],
	"shotgun": ["................", "................", "..############o.", "################", "#####.######....", "####...####.....", "###....#........", "##..............", "................", "................"],
	"carbine": ["......####......", "......o##o......", ".......##.......", "################", "##############..", "#####..#........", "####...##.......", "###.............", "##..............", "................"],
	"devils_kiss": [".......#........", "......##........", ".....###..#.....", "..#..####.##....", "..##.########...", ".####ooo#####...", ".###ooooo####...", ".###oo.oo###....", "..###ooo###.....", "....######......"],
	"possession": ["................", ".....######.....", "...##......##...", "..#...oooo...#..", ".#...oo##oo...#.", ".#...oo##oo...#.", "..#...oooo...#..", "...##......##...", ".....######.....", "................"],
	"crows": ["................", "##..........##..", ".###......###...", "..####..####....", "....######......", ".....#oo#.......", "......##..#...#.", "..#..#..#..###..", "...##.......#...", "................"],
	"shock": [".........###....", "........###.....", ".......###......", "......###.......", ".....#######....", "........##o.....", ".......##.......", "......##........", ".....##.........", "....#..........."],
	"fire": [".......##.......", ".......##.......", "....########....", "...##..##..##...", "####...oo...####", "####...oo...####", "...##..##..##...", "....########....", ".......##.......", ".......##......."],
	"interact": ["......##........", "......##........", "......##........", "......##.##.....", "......#####.##..", "..##..########..", "..###.########..", "...###########..", "....#########...", ".....#######...."],
	"cast": [".......##.......", ".......##.......", "...#...##...#...", "....#.####.#....", "..####oooo####..", "..####oooo####..", "....#.####.#....", "...#...##...#...", ".......##.......", ".......##......."],
	"dodge": ["................", "....##....##....", ".....##....##...", "......##....##..", "##.....##....##.", "##.....##....##.", "......##....##..", ".....##....##...", "....##....##....", "................"],
	"melee": ["....######......", "..##......##....", ".##........##...", ".##.........#...", ".##..........o..", "..##.....###....", "......#####.....", "....#####.......", "..#####.........", ".####..........."],
	"gun_group": ["................", "..##########o...", "..###########...", "..####..........", "..###.#.........", ".####..#........", ".###...#........", ".###............", "####............", "###............."],
	"heart": ["................", "...###....###...", "..#ooo#..#####..", "..#o##########..", "..############..", "...##########...", "....########....", ".....######.....", "......####......", ".......##......."],
	"shield": ["..############..", "..#oo#########..", "..#o##########..", "..############..", "..############..", "...##########...", "...##########...", "....########....", "......####......", ".......##......."],
	"salt": [".......##.......", "......#oo#......", ".....#oo###.....", "....#oo#####....", "...#oo#######...", "...##########...", "....########....", ".....######.....", "......####......", ".......##......."],
}

static var _textures := {}
static var _fonts := {}

static func icon(key: String) -> Texture2D:
	if not _textures.has(key):
		var rows: Array = ICONS[key]
		var image := Image.create_empty(16, rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in 16:
				var pixel: String = rows[y][x]
				if pixel != ".":
					image.set_pixel(x, y, Color.WHITE if pixel == "o" else Color(0.82, 0.82, 0.82))
		_textures[key] = ImageTexture.create_from_image(image)
	return _textures[key]

static func font(kind: String) -> Font:
	if not _fonts.has(kind):
		var files := {"title": "limelight-latin-400-normal", "body": "josefin-sans-latin-600-normal", "bold": "josefin-sans-latin-700-normal"}
		var base := load("res://ui_sandbox/hud/fonts/%s.woff2" % files[kind]) as Font
		if base == null:
			push_error("Missing HUD font: " + files[kind])
			return ThemeDB.fallback_font
		var variation := FontVariation.new()
		variation.base_font = base
		variation.fallbacks = [ThemeDB.fallback_font]
		_fonts[kind] = variation
	return _fonts[kind]

static func text(item: CanvasItem, rect: Rect2, value: String, size: int, color: Color, kind := "body",
		align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var face := font(kind)
	while size > 9 and face.get_string_size(value, align, -1, size).x > rect.size.x:
		size -= 1
	var baseline := rect.position.y + (rect.size.y - face.get_height(size)) / 2 + face.get_ascent(size)
	var at := Vector2(rect.position.x, baseline)
	item.draw_string_outline(face, at, value, align, rect.size.x, size, 4, Color(INK, 0.9))
	item.draw_string(face, at, value, align, rect.size.x, size, color)

static func chamfer(rect: Rect2, cut: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut),
			Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y),
			Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])

static func frame(item: CanvasItem, rect: Rect2, fill: Color, edge: Color, width := 1.5, cut := 8.0) -> void:
	var points := chamfer(rect, cut)
	item.draw_colored_polygon(points, fill)
	points.append(points[0])
	item.draw_polyline(points, edge, width, true)
	# Art Deco inner corner ticks
	var inner := rect.grow(-4)
	for corner in [[inner.position, Vector2(1, 1)], [Vector2(inner.end.x, inner.position.y), Vector2(-1, 1)],
			[inner.end, Vector2(-1, -1)], [Vector2(inner.position.x, inner.end.y), Vector2(1, -1)]]:
		var p: Vector2 = corner[0]
		var s: Vector2 = corner[1]
		item.draw_line(p + Vector2(cut * s.x, 0), p + Vector2(0, cut * s.y), Color(edge, edge.a * 0.55), 1.0, true)

static func draw_icon(item: CanvasItem, key: String, center: Vector2, scale: float, color: Color) -> void:
	var texture := icon(key)
	var size := texture.get_size() * scale
	item.draw_texture_rect(texture, Rect2((center - size / 2).round() + Vector2(1, 2), size), false, Color(INK, 0.8))
	item.draw_texture_rect(texture, Rect2((center - size / 2).round(), size), false, color)
