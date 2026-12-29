extends Control
## Pause overlay. The HUD state test scenarios live here so gameplay HUD stays clean.

signal resume_requested
signal scenario_requested(number: int)

const Art := preload("res://ui_sandbox/hud/hud_art.gd")
const Widget := preload("res://ui_sandbox/hud/hud_widget.gd")

const SCENARIOS := ["Normal combat", "Nearby interactable", "Enemy beats interact",
		"Gun: empty slot", "Vigor: empty slot", "Gun: both full", "Vigor: both full",
		"Short-press cycling", "Long-press pickup", "Pause and resume", "Vigor resources",
		"Critical state"]

var buttons := {}
var _pressed := {}

func _init() -> void:
	name = "PauseOverlay"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	var card := Widget.new("Card", _paint_card)
	add_child(card)
	buttons["resume"] = Widget.new("Resume", _paint_button.bind("RESUME", true))
	add_child(buttons["resume"])
	for i in SCENARIOS.size():
		buttons[i + 1] = Widget.new("Scenario%d" % (i + 1), _paint_button.bind("%d. %s" % [i + 1, SCENARIOS[i]], false))
		add_child(buttons[i + 1])
	resized.connect(_relayout)
	_relayout()

func _relayout() -> void:
	var card := get_node("Card") as Control
	card.size = Vector2(660, 430)
	card.position = ((size - card.size) / 2).round()
	buttons["resume"].position = card.position + Vector2(210, 62)
	buttons["resume"].size = Vector2(240, 60)
	for i in SCENARIOS.size():
		buttons[i + 1].position = card.position + Vector2(20 + (i % 3) * 210, 164 + int(i / 3.0) * 62)
		buttons[i + 1].size = Vector2(200, 52)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Art.INK, 0.72))

func _paint_card(c: Control) -> void:
	Art.frame(c, Rect2(Vector2.ZERO, c.size), Color(Art.TEAL, 0.98), Art.BRASS, 2.0, 18.0)
	Art.text(c, Rect2(0, 14, c.size.x, 40), "PAUSED", 30, Art.BRASS, "title")
	Art.text(c, Rect2(0, 134, c.size.x, 22), "HUDTEST SCENARIOS", 13, Art.MUTED, "bold")

func _paint_button(c: Control, caption: String, primary: bool) -> void:
	Art.frame(c, Rect2(Vector2.ZERO, c.size), Art.BRASS.darkened(0.5) if primary else Art.METAL, Art.BRASS)
	Art.text(c, Rect2(8, 0, c.size.x - 16, c.size.y), caption, 20 if primary else 14, Art.IVORY, "title" if primary else "body")

func _input(event: InputEvent) -> void:
	var index := -2
	var pressed := false
	if event is InputEventScreenTouch and not event.canceled:
		index = event.index
		pressed = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		pressed = event.pressed
	else:
		return
	get_viewport().set_input_as_handled()
	var hit: Variant = null
	for key in buttons:
		if buttons[key].get_rect().has_point(event.position):
			hit = key
	if pressed:
		_pressed[index] = hit
	elif _pressed.has(index):
		# Activate only when the same finger went down and up on the same button.
		var started: Variant = _pressed[index]
		_pressed.erase(index)
		if hit != null and typeof(started) == typeof(hit) and started == hit:
			if str(hit) == "resume":
				resume_requested.emit()
			else:
				scenario_requested.emit(int(hit))
