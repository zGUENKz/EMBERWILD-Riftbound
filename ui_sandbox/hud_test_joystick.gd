extends Control
signal move_changed(value: Vector2)

const RADIUS := 45.0
const KNOB_RADIUS := 14.0
var active_touch := -1
var stick_vector := Vector2.ZERO
var knob_position := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(116, 116)
	knob_position = size * 0.5

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and active_touch == -1:
			active_touch = event.index
			_update_from_position(event.position)
			accept_event()
		elif not event.pressed and event.index == active_touch:
			_reset()
			accept_event()
	elif event is InputEventScreenDrag and event.index == active_touch:
		_update_from_position(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and active_touch == -1:
			active_touch = -2
			_update_from_position(event.position)
		elif not event.pressed and active_touch == -2:
			_reset()
	elif event is InputEventMouseMotion and active_touch == -2 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_update_from_position(event.position)

func _update_from_position(local_position: Vector2) -> void:
	var center := size * 0.5
	var clamped := (local_position - center).limit_length(RADIUS)
	knob_position = center + clamped
	stick_vector = clamped / RADIUS
	if stick_vector.length() < 0.12:
		stick_vector = Vector2.ZERO
	move_changed.emit(stick_vector)
	queue_redraw()

func _reset() -> void:
	active_touch = -1
	stick_vector = Vector2.ZERO
	knob_position = size * 0.5
	move_changed.emit(stick_vector)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS + 4.0, Color(0.035, 0.07, 0.085, 0.38))
	draw_arc(center, RADIUS, 0.0, TAU, 48, Color("#b28a52", 0.72), 1.6, true)
	draw_circle(center, RADIUS - 3.0, Color(0.12, 0.2, 0.22, 0.24))
	draw_circle(knob_position, KNOB_RADIUS + 2.0, Color("#4d7777", 0.72))
	draw_circle(knob_position, KNOB_RADIUS, Color("#d0b47b", 0.9))
	draw_arc(knob_position, KNOB_RADIUS - 3.0, 0.0, TAU, 32, Color("#f4e4c5", 0.85), 1.2, true)
