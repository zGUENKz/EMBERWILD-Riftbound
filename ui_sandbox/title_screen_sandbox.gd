extends Control
## Isolated, presentation-only title screen sandbox.
## This scene is intentionally not referenced by project.godot or the live game flow.

const INK := Color("#071820")
const DEEP_TEAL := Color("#102b33")
const PANEL := Color("#0b2029")
const BRASS := Color("#c6a16a")
const IVORY := Color("#f0e4c8")
const MUTED := Color("#9bafa8")
const RIFT := Color("#9872c4")

var feedback_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_backdrop()
	_build_title()
	_build_menu()
	_build_footer()

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	# Atmospheric sky glow and distant Rift.
	draw_circle(Vector2(w * 0.69, h * 0.31), h * 0.34, Color(0.29, 0.43, 0.43, 0.12))
	draw_circle(Vector2(w * 0.69, h * 0.31), h * 0.20, Color(0.70, 0.53, 0.34, 0.10))
	var tear := PackedVector2Array([
		Vector2(w * 0.69, h * 0.04), Vector2(w * 0.72, h * 0.19),
		Vector2(w * 0.70, h * 0.32), Vector2(w * 0.735, h * 0.46),
		Vector2(w * 0.70, h * 0.57), Vector2(w * 0.675, h * 0.40),
		Vector2(w * 0.685, h * 0.25)
	])
	draw_colored_polygon(tear, Color(RIFT, 0.24))
	draw_polyline(tear, Color(RIFT, 0.68), 1.0, true)
	# Layered civic skyline: intentionally abstract placeholder geometry.
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h * .70), Vector2(0, h * .57), Vector2(w * .10, h * .57),
		Vector2(w * .10, h * .46), Vector2(w * .14, h * .46), Vector2(w * .14, h * .62),
		Vector2(w * .23, h * .62), Vector2(w * .23, h * .40), Vector2(w * .28, h * .40),
		Vector2(w * .28, h * .61), Vector2(w * .39, h * .61), Vector2(w * .39, h * .48),
		Vector2(w * .44, h * .48), Vector2(w * .44, h * .66), Vector2(w * .56, h * .66),
		Vector2(w * .56, h * .54), Vector2(w * .61, h * .54), Vector2(w * .61, h * .69),
		Vector2(w, h * .69), Vector2(w, h), Vector2(0, h)
	]), Color("#142f37"))
	for x in range(12, int(w * .60), 18):
		for y in [int(h * .73), int(h * .80), int(h * .87)]:
			draw_rect(Rect2(Vector2(x, y), Vector2(4, 6)), Color(BRASS, .34 if (x + y) % 3 else .62))
	# Quiet brass frame and horizon.
	draw_line(Vector2(12, 12), Vector2(w - 12, 12), Color(BRASS, .48), 1.0)
	draw_line(Vector2(12, 12), Vector2(12, h - 12), Color(BRASS, .28), 1.0)
	draw_line(Vector2(w - 12, 12), Vector2(w - 12, h - 12), Color(BRASS, .28), 1.0)
	draw_line(Vector2(0, h * .70), Vector2(w, h * .70), Color(BRASS, .34), 1.0)

func _build_backdrop() -> void:
	queue_redraw()
	resized.connect(queue_redraw)

func _build_title() -> void:
	var eyebrow := _label("A WORLD BETWEEN WORLDS", 9, MUTED)
	eyebrow.position = Vector2(28, 38)
	eyebrow.size = Vector2(250, 16)
	add_child(eyebrow)

	var title := _label("EMBERWILD", 31, IVORY)
	title.position = Vector2(24, 58)
	title.size = Vector2(260, 42)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .72))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 3)
	add_child(title)

	var subtitle := _label("R I F T B O U N D", 12, BRASS)
	subtitle.position = Vector2(29, 100)
	subtitle.size = Vector2(230, 22)
	add_child(subtitle)

	var story := _label("THE CITY ABOVE WAS BUILT\nTO FORGET WHAT LIES BELOW.", 9, Color("#c0cbc2"))
	story.position = Vector2(30, 139)
	story.size = Vector2(220, 34)
	story.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(story)

func _build_menu() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = .60
	panel.anchor_right = .94
	panel.anchor_top = .13
	panel.anchor_bottom = .87
	panel.offset_left = 0
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(PANEL, .96)
	panel_style.border_color = BRASS
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(0)
	panel_style.shadow_color = Color(0, 0, 0, .42)
	panel_style.shadow_size = 8
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	panel.add_child(content)
	var heading := _label("EXPEDITION", 11, BRASS)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)
	var rule := HSeparator.new()
	rule.add_theme_color_override("separator", BRASS)
	content.add_child(rule)

	_add_menu_button(content, "NEW EXPEDITION", "NEW EXPEDITION")
	_add_menu_button(content, "CONTINUE", "CONTINUE")
	_add_menu_button(content, "SETTINGS", "SETTINGS")
	_add_menu_button(content, "CONTROLS", "CONTROLS")
	_add_menu_button(content, "RETURN", "RETURN")
	var note := _label("OFFLINE  /  SINGLE PLAYER", 7, MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(note)

func _build_footer() -> void:
	var footer := _label("CLOUDREACH  /  THE FIRST DESCENT", 7, MUTED)
	footer.position = Vector2(28, 246)
	footer.size = Vector2(260, 12)
	add_child(footer)
	feedback_label = _label("VISUAL SANDBOX  •  NO GAMEPLAY ACTIONS CONNECTED", 7, BRASS)
	feedback_label.anchor_left = .02
	feedback_label.anchor_right = .98
	feedback_label.anchor_top = .91
	feedback_label.anchor_bottom = .98
	feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(feedback_label)

func _add_menu_button(parent: VBoxContainer, caption: String, action: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 27)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(DEEP_TEAL, .92)
	normal.border_color = Color(BRASS, .72)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(0)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#23434a")
	hover.border_color = IVORY
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#31454a")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_color_override("font_color", IVORY)
	button.add_theme_color_override("font_hover_color", Color("#fff2d5"))
	button.add_theme_font_size_override("font_size", 9)
	button.pressed.connect(_on_menu_action.bind(action))
	parent.add_child(button)

func _on_menu_action(action: String) -> void:
	feedback_label.text = action + "  /  PREVIEW ONLY — LIVE GAME FLOW IS UNCHANGED"

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
