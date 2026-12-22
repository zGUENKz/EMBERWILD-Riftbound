extends Node2D

var game: Variant

const IVORY := Color("#c9c0a6")
const LIMESTONE := Color("#a9a18e")
const BRASS := Color("#987247")
const GOLD := Color("#d3ad6c")
const TEAL := Color("#29444a")
const DEEP := Color("#142832")
const GLASS := Color("#79b9b4")
const RIFT := Color("#9163bb")

func _draw() -> void:
    if not is_instance_valid(game):
        return
    var center: Vector2 = game.player.position if is_instance_valid(game.player) else Vector2.ZERO
    var undercity: bool = game.biome_name == "The Undertow"
    var riftland: bool = game.biome_name == "The Rift Scar"
    var base := Color("#172a35") if undercity or riftland else Color("#718e99")
    draw_rect(Rect2(center - Vector2(360, 260), Vector2(720, 520)), base)
    # Isometric paving: the camera's 45-degree rotation turns this diamond lattice
    # into a visible 2.5D floor plane, rather than a flat overhead square grid.
    var tile := 32
    var sx := int(floor((center.x - 360.0) / tile)) * tile
    var sy := int(floor((center.y - 260.0) / tile)) * tile
    for x in range(sx, int(center.x + 360.0) + tile, tile):
        for y in range(sy, int(center.y + 260.0) + tile, tile):
            var p := Vector2(x, y)
            var tile_x := floori(float(x) / float(tile))
            var tile_y := floori(float(y) / float(tile))
            var tint := posmod(tile_x + tile_y, 4) == 0
            var fill := Color("#b6ad98") if tint else IVORY
            if undercity:
                fill = Color("#263d43") if tint else TEAL
            elif riftland:
                fill = Color("#3a3049") if tint else Color("#4a3d59")
            draw_rect(Rect2(p, Vector2(tile - 1, tile - 1)), fill)
            draw_line(p + Vector2(2, 2), p + Vector2(tile - 3, 2), GOLD if not undercity else Color("#526e6c"), 1.0)
            if (int(x / tile) + int(y / tile)) % 5 == 0:
                draw_circle(p + Vector2(8, 9), 1.4, BRASS)
                draw_circle(p + Vector2(24, 22), 1.0, Color("#718a83"))
    # Large architectural plinths with visible vertical faces and stepped cornices.
    var points: Array[Vector2] = [
        center + Vector2(-205, -105), center + Vector2(170, -155),
        center + Vector2(205, 105), center + Vector2(-175, 145)
    ]
    for i in range(points.size()):
        var p: Vector2 = points[i]
        var wall := Color("#273b43") if undercity else Color("#5a5145")
        draw_colored_polygon(PackedVector2Array([p, p + Vector2(70, 0), p + Vector2(70, 42), p + Vector2(0, 42)]), wall)
        draw_colored_polygon(PackedVector2Array([p + Vector2(0, 0), p + Vector2(12, -10), p + Vector2(82, -10), p + Vector2(70, 0)]), GOLD if not undercity else Color("#60716b"))
        draw_colored_polygon(PackedVector2Array([p + Vector2(70, 0), p + Vector2(82, -10), p + Vector2(82, 32), p + Vector2(70, 42)]), Color("#202d34"))
        # Art Deco pilaster, inset window and brass lintel.
        draw_rect(Rect2(p + Vector2(17, -31), Vector2(36, 32)), wall)
        draw_rect(Rect2(p + Vector2(22, -26), Vector2(26, 22)), Color("#182d38"))
        draw_rect(Rect2(p + Vector2(25, -23), Vector2(20, 16)), Color("#d29b5b") if not undercity else GLASS)
        draw_line(p + Vector2(35, -23), p + Vector2(35, -7), GOLD, 2.0)
        draw_line(p + Vector2(22, -29), p + Vector2(48, -29), BRASS, 3.0)
        draw_line(p + Vector2(17, 1), p + Vector2(53, 1), GOLD, 2.0)
    # Grand central Art Deco archway, layered facade and illuminated glass.
    var arch := center + Vector2(-18, -145)
    draw_colored_polygon(PackedVector2Array([arch + Vector2(-52, 48), arch + Vector2(-52, -20), arch + Vector2(-39, -38), arch + Vector2(39, -38), arch + Vector2(52, -20), arch + Vector2(52, 48)]), Color("#534a40") if not undercity else Color("#152a34"))
    draw_colored_polygon(PackedVector2Array([arch + Vector2(-40, 48), arch + Vector2(-40, -16), arch + Vector2(-29, -29), arch + Vector2(29, -29), arch + Vector2(40, -16), arch + Vector2(40, 48)]), Color("#172d37"))
    draw_colored_polygon(PackedVector2Array([arch + Vector2(-28, 42), arch + Vector2(-28, -12), arch + Vector2(-20, -22), arch + Vector2(20, -22), arch + Vector2(28, -12), arch + Vector2(28, 42)]), Color("#d5a35f") if not undercity else Color("#397a79"))
    draw_line(arch + Vector2(-53, -20), arch + Vector2(0, -52), GOLD, 3.0)
    draw_line(arch + Vector2(0, -52), arch + Vector2(53, -20), GOLD, 3.0)
    draw_line(arch + Vector2(-60, 49), arch + Vector2(60, 49), GOLD, 4.0)
    # Elevated transit rail, suspended lamp and propaganda monument.
    var rail_y := center.y - 205.0
    draw_rect(Rect2(center.x - 290.0, rail_y, 580.0, 8.0), Color("#343c3d"))
    draw_rect(Rect2(center.x - 290.0, rail_y - 3.0, 580.0, 3.0), GOLD)
    for i in range(9):
        var rx := center.x - 270.0 + float(i) * 68.0
        draw_rect(Rect2(rx, rail_y + 8.0, 5.0, 35.0), BRASS)
    for i in range(5):
        var lx := center.x - 190.0 + float(i) * 95.0
        draw_rect(Rect2(lx, center.y - 88.0, 3.0, 34.0), BRASS)
        draw_rect(Rect2(lx - 5.0, center.y - 94.0, 13.0, 8.0), Color("#d9b16b"))
        draw_circle(Vector2(lx + 1.0, center.y - 90.0), 4.0, Color("#f4d18b"))
    # Underwater pressure pipes and valves add Rapture-like industrial depth.
    if undercity:
        for i in range(4):
            var py := center.y - 125.0 + float(i) * 76.0
            draw_rect(Rect2(center.x - 315.0, py, 630.0, 8.0), Color("#17252b"))
            draw_rect(Rect2(center.x - 315.0, py, 630.0, 2.0), Color("#a46d43"))
            for j in range(8):
                draw_circle(Vector2(center.x - 270.0 + float(j) * 78.0, py + 4.0), 4.0, Color("#b27d4d"))
    # Rift fractures: angular violet seams across the civic stone.
    if riftland:
        for i in range(7):
            var fx := center.x - 240.0 + float(i) * 76.0
            var fy := center.y - 100.0 + float((i * 43) % 180)
            draw_line(Vector2(fx, fy), Vector2(fx + 19.0, fy - 23.0), RIFT, 2.0)
            draw_line(Vector2(fx + 19.0, fy - 23.0), Vector2(fx + 31.0, fy + 6.0), Color("#c29ae4"), 1.0)
    # Civic banners and bronze reliefs; silhouettes read as architecture, not UI blocks.
    for i in range(3):
        var bx := center.x - 260.0 + float(i) * 250.0
        draw_rect(Rect2(bx, center.y + 110.0, 24.0, 4.0), GOLD)
        draw_colored_polygon(PackedVector2Array([Vector2(bx + 2.0, center.y + 114.0), Vector2(bx + 22.0, center.y + 114.0), Vector2(bx + 20.0, center.y + 143.0), Vector2(bx + 12.0, center.y + 137.0), Vector2(bx + 4.0, center.y + 143.0)]), Color("#783f42"))
        draw_line(Vector2(bx + 12.0, center.y + 119.0), Vector2(bx + 12.0, center.y + 133.0), GOLD, 1.5)
        draw_line(Vector2(bx + 6.0, center.y + 126.0), Vector2(bx + 18.0, center.y + 126.0), GOLD, 1.5)
