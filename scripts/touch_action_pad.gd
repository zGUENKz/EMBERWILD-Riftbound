extends Node2D
## Multi-touch combat pad. TouchScreenButton is used instead of GUI Buttons because
## it tracks independent touch indices and supports movement + combat simultaneously.

static func make_texture(pressed: bool) -> Texture2D:
    var image := Image.create(96, 96, false, Image.FORMAT_RGBA8)
    var center := Vector2(47.5, 47.5)
    for y in range(96):
        for x in range(96):
            var distance := Vector2(x, y).distance_to(center)
            var color := Color(0, 0, 0, 0)
            if distance <= 43.0:
                color = Color("#d2ad70") if pressed else Color("#18343d")
                color.a = 0.96 if distance > 37.0 else 0.78
            if distance <= 35.0 and distance >= 32.0:
                color = Color("#ead4a6")
            image.set_pixel(x, y, color)
    return ImageTexture.create_from_image(image)

static func add_button(parent: Node, action_name: String, caption: String, center: Vector2, radius: float = 30.0) -> TouchScreenButton:
    var button := TouchScreenButton.new()
    button.name = "Touch_" + action_name
    button.action = action_name
    var shape := CircleShape2D.new()
    shape.radius = 48.0
    button.shape = shape
    button.scale = Vector2.ONE * (radius / 48.0)
    button.texture_normal = make_texture(false)
    button.texture_pressed = make_texture(true)
    button.position = center
    button.passby_press = true
    parent.add_child(button)

    var label := Label.new()
    label.name = "Label_" + action_name
    label.text = caption
    label.position = center - Vector2(radius, 9.0)
    label.size = Vector2(radius * 2.0, 22.0)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_size_override("font_size", 9)
    label.add_theme_color_override("font_color", Color("#F7FBFF"))
    label.add_theme_color_override("font_outline_color", Color("#07151D"))
    label.add_theme_constant_override("outline_size", 2)
    parent.add_child(label)
    return button
