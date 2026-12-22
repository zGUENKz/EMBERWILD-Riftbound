extends Control
## Original illustrated title-screen backdrop: floating civic skyline above the abyss.

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    queue_redraw()

func _draw() -> void:
    var w := size.x
    var h := size.y
    draw_rect(Rect2(Vector2.ZERO, size), Color("#081923"))
    # Distant sky glow and cloud bands.
    draw_circle(Vector2(w * 0.72, h * 0.28), 78.0, Color(0.22, 0.39, 0.42, 0.12))
    draw_circle(Vector2(w * 0.72, h * 0.28), 48.0, Color(0.57, 0.48, 0.32, 0.12))
    for i in range(22):
        var x := float((i * 73 + 19) % int(maxf(w, 1.0)))
        var y := float((i * 37 + 11) % 112)
        draw_circle(Vector2(x, y), 0.8 if i % 3 else 1.2, Color("#c6c7ad", 0.42))

    # Rift wound in the distant cloudbank.
    var rift := PackedVector2Array([
        Vector2(w * 0.72, 20), Vector2(w * 0.755, 48),
        Vector2(w * 0.735, 74), Vector2(w * 0.77, 104),
        Vector2(w * 0.75, 125), Vector2(w * 0.705, 91),
        Vector2(w * 0.72, 65), Vector2(w * 0.695, 42)
    ])
    draw_colored_polygon(rift, Color(0.55, 0.35, 0.77, 0.42))
    draw_polyline(rift, Color("#b68bdf"), 1.5, true)

    # Distant floating city silhouette.
    draw_colored_polygon(PackedVector2Array([
        Vector2(0, 150), Vector2(0, 129), Vector2(42, 129),
        Vector2(42, 112), Vector2(58, 112), Vector2(58, 130),
        Vector2(83, 130), Vector2(83, 99), Vector2(103, 99),
        Vector2(103, 121), Vector2(129, 121), Vector2(129, 108),
        Vector2(151, 108), Vector2(151, 139), Vector2(190, 139),
        Vector2(190, 117), Vector2(211, 117), Vector2(211, 142),
        Vector2(w, 142), Vector2(w, 190), Vector2(0, 190)
    ]), Color("#172e35"))
    # Foreground Art Deco facades with visible vertical divisions.
    draw_colored_polygon(PackedVector2Array([
        Vector2(0, 163), Vector2(22, 163), Vector2(22, 137),
        Vector2(31, 137), Vector2(31, 163), Vector2(43, 163),
        Vector2(43, 119), Vector2(55, 119), Vector2(55, 163),
        Vector2(69, 163), Vector2(69, 145), Vector2(83, 145),
        Vector2(83, 163), Vector2(105, 163), Vector2(105, 133),
        Vector2(117, 133), Vector2(117, 163), Vector2(143, 163),
        Vector2(143, 149), Vector2(158, 149), Vector2(158, 163),
        Vector2(184, 163), Vector2(184, 128), Vector2(199, 128),
        Vector2(199, 163), Vector2(224, 163), Vector2(224, 150),
        Vector2(239, 150), Vector2(239, 163), Vector2(w, 163),
        Vector2(w, h), Vector2(0, h)
    ]), Color("#0c222b"))
    # Golden lit windows and facade trim.
    for x in range(8, 260, 17):
        for y in [174, 190, 206, 222]:
            var flicker := 0.48 if (x + y) % 3 == 0 else 0.22
            draw_rect(Rect2(Vector2(x, y), Vector2(4, 7)), Color(0.82, 0.64, 0.37, flicker))
    draw_line(Vector2(0, 163), Vector2(w, 163), Color("#9e7b4b", 0.7), 1.0)

    # Monumental elevated bridge receding into the haze.
    draw_colored_polygon(PackedVector2Array([
        Vector2(0, 235), Vector2(88, 210), Vector2(214, 201),
        Vector2(320, 206), Vector2(w, 224), Vector2(w, 235),
        Vector2(320, 218), Vector2(214, 213), Vector2(88, 222),
        Vector2(0, 247)
    ]), Color("#253b3d"))
    draw_line(Vector2(0, 235), Vector2(w, 224), Color("#c29a60", 0.75), 1.5)
    for i in range(12):
        var x := float(i * 42)
        var y := lerpf(235.0, 224.0, x / maxf(w, 1.0))
        draw_line(Vector2(x, y), Vector2(x + 1, y - 10), Color("#a98451", 0.65), 1.0)

    # Abyssal lower band and subtle brass frame.
    draw_rect(Rect2(Vector2(0, h - 14), Vector2(w, 14)), Color("#06131b", 0.94))
    draw_line(Vector2(0, h - 14), Vector2(w, h - 14), Color("#9c784a", 0.8), 1.0)
    draw_line(Vector2(12, 12), Vector2(w - 12, 12), Color("#a98755", 0.48), 1.0)
    draw_line(Vector2(12, 12), Vector2(12, h - 12), Color("#a98755", 0.32), 1.0)
    draw_line(Vector2(w - 12, 12), Vector2(w - 12, h - 12), Color("#a98755", 0.32), 1.0)
