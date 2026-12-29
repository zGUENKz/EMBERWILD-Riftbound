extends Control
## The permanent HUD: draws each region and routes every finger independently.

signal action(name: String)
signal pause_requested
signal move_changed(vector: Vector2)

const Art := preload("res://ui_sandbox/hud/hud_art.gd")
const Layout := preload("res://ui_sandbox/hud/hud_layout.gd")
const Widget := preload("res://ui_sandbox/hud/hud_widget.gd")
const State := preload("res://ui_sandbox/hud/hud_state.gd")
# Walls and pillars of the test courtyard (matches hud_world.gd).
const WALLS := [Rect2(-9, -9, 18, 0.7), Rect2(-9, -9, 0.7, 18),
		Rect2(-6.6, -8.6, 1.2, 1.2), Rect2(-2.6, -8.6, 1.2, 1.2), Rect2(1.4, -8.6, 1.2, 1.2), Rect2(5.4, -8.6, 1.2, 1.2),
		Rect2(-8.6, -6.6, 1.2, 1.2), Rect2(-8.6, -2.6, 1.2, 1.2), Rect2(-8.6, 1.4, 1.2, 1.2), Rect2(-8.6, 5.4, 1.2, 1.2)]

var state: State
var rects := {}
var widgets := {}
var touches := {}
var move := Vector2.ZERO
var knob := Vector2.ZERO
var toast := ""
var toast_time := 0.0
var new_pickup := ""
var critical := ""
var pickup_time := 0.0
var critical_time := 0.0
var _seen: State
var _seen_slots := {}
var _was_low := false
var clock := 0.0
var insets_override: Variant = null
var input_enabled := true

func setup(model: State) -> void:
	state = model
	name = "Hud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var regions := {"Minimap": ["minimap", _paint_minimap], "AreaObjective": ["area", _paint_area],
			"Toast": ["toast", _paint_toast], "PauseButton": ["pause", _paint_pause],
			"Joystick": ["joystick", _paint_joystick], "Resources": ["resources", _paint_resources],
			"PickupPrompt": ["prompt", _paint_prompt]}
	for cat in ["gun", "vigor"]:
		regions[cat.capitalize() + "Button"] = [cat + "_button", _paint_group.bind(cat)]
	for key in ["fire", "cast", "dodge", "melee"]:
		regions[key.capitalize() + "Action"] = [key, _paint_action.bind(key)]
	for node_name in regions:
		var widget := Widget.new(node_name, regions[node_name][1])
		add_child(widget)
		widgets[regions[node_name][0]] = widget
	resized.connect(relayout)
	relayout()

func safe_insets() -> Vector4:
	if insets_override != null:
		return insets_override
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var window := Vector2(get_window().size)
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var scale := size / window
	var raw := Vector4(safe.position.x * scale.x, safe.position.y * scale.y,
			(window.x - safe.end.x) * scale.x, (window.y - safe.end.y) * scale.y)
	return raw.clamp(Vector4.ZERO, Vector4(96, 64, 96, 64))

func relayout() -> void:
	release_all()
	rects = Layout.compute(size, safe_insets())
	for key in widgets:
		widgets[key].position = rects[key].position
		widgets[key].size = rects[key].size
	knob = Vector2.ZERO
	redraw()

func redraw() -> void:
	for widget in widgets.values():
		widget.queue_redraw()

func show_toast(message: String) -> void:
	toast = message
	toast_time = 2.4

func _process(delta: float) -> void:
	clock += delta
	_watch_state(delta)
	toast_time = maxf(0.0, toast_time - delta)
	redraw()

## Turns model changes into short-lived "new pickup" and "critical" cues.
func _watch_state(delta: float) -> void:
	pickup_time = maxf(0.0, pickup_time - delta)
	critical_time = maxf(0.0, critical_time - delta)
	if state != _seen:
		_seen = state
		_seen_slots = state.slots.duplicate(true)
		_was_low = false
		pickup_time = 0.0
		critical_time = 0.0
	for cat in state.slots:
		for item in state.slots[cat]:
			if item != "" and not _seen_slots[cat].has(item):
				new_pickup = cat
				pickup_time = 2.5
	_seen_slots = state.slots.duplicate(true)
	var low := float(state.hp) <= state.hp_max * 0.25
	if low and not _was_low:
		critical_time = 3.0
	_was_low = low
	if pickup_time <= 0.0:
		new_pickup = ""
	critical = "HEALTH CRITICAL" if critical_time > 0.0 else ""

# ---------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			_end(event.index, event.position, true)
		elif event.pressed:
			_begin(event.index, event.position)
		else:
			_end(event.index, event.position, false)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		# Real mouse, for desktop testing only. Touch-emulated mouse events are ignored.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_begin(-2, event.position)
			else:
				_end(-2, event.position, false)
		elif event is InputEventMouseMotion:
			_drag(-2, event.position)

func target_at(at: Vector2) -> String:
	for key in ["pause", "gun_button", "vigor_button"]:
		if rects[key].has_point(at):
			return key
	for key in ["fire", "cast", "dodge", "melee"]:
		if at.distance_to(rects[key].get_center()) <= rects[key].size.x / 2 + 3:
			return key
	if at.distance_to(rects.joystick.get_center()) <= rects.joystick.size.x / 2 + 16:
		return "joystick"
	return ""

func _begin(index: int, at: Vector2) -> void:
	var target := target_at(at)
	if target == "":
		return
	for touch in touches.values():
		if touch.target == target:
			return
	touches[index] = {"target": target, "inside": true}
	get_viewport().set_input_as_handled()
	if target == "joystick":
		_steer(at)
	elif target.ends_with("_button"):
		state.press_group(target.get_slice("_", 0))
	elif target == "fire":
		# Resolved at touch-down so a mid-press context change cannot swap the action.
		action.emit(state.context_action())
	elif target in ["cast", "dodge", "melee"]:
		action.emit(target)

func _drag(index: int, at: Vector2) -> void:
	if not touches.has(index):
		return
	var touch: Dictionary = touches[index]
	if touch.target == "joystick":
		_steer(at)
	elif touch.inside and not rects[touch.target].grow(14).has_point(at):
		touch.inside = false
		if touch.target.ends_with("_button"):
			state.abort_group(touch.target.get_slice("_", 0))

func _end(index: int, at: Vector2, canceled: bool) -> void:
	if not touches.has(index):
		return
	_drag(index, at)
	var touch: Dictionary = touches[index]
	touches.erase(index)
	var target: String = touch.target
	if target == "joystick":
		_set_move(Vector2.ZERO)
		knob = Vector2.ZERO
	elif target.ends_with("_button"):
		if canceled:
			state.abort_group(target.get_slice("_", 0))
		else:
			state.release_group(target.get_slice("_", 0))
	elif touch.inside and not canceled and target == "pause":
		pause_requested.emit()

func release_all() -> void:
	for index in touches.keys():
		_end(index, Vector2(-9999, -9999), true)

func _steer(at: Vector2) -> void:
	knob = (at - rects.joystick.get_center()).limit_length(58.0)
	var vector := knob / 58.0
	_set_move(Vector2.ZERO if vector.length() < 0.15 else vector)

func _set_move(vector: Vector2) -> void:
	move = vector
	move_changed.emit(vector)

func is_pressed(target: String) -> bool:
	return touches.values().any(func(t: Dictionary) -> bool: return t.target == target and t.inside)

# ---------------------------------------------------------------- painting

func _paint_minimap(c: Control) -> void:
	var box := Rect2(Vector2.ZERO, c.size)
	Art.frame(c, box, Color(Art.INK, 0.66), Art.BRASS)
	var field := box.grow(-9)
	var scale := field.size.y / 22.0
	var to_map := func(world: Vector2) -> Vector2:
		# Same 45 degree turn as the isometric camera, so "up" matches the screen.
		return field.get_center() + (world - state.player).rotated(PI / 4) * scale
	# Courtyard floor first, so the walkable area reads at a glance.
	var view := PackedVector2Array([field.position, Vector2(field.end.x, field.position.y), field.end, Vector2(field.position.x, field.end.y)])
	var ground := PackedVector2Array([to_map.call(Vector2(-9, -9)), to_map.call(Vector2(11, -9)), to_map.call(Vector2(11, 11)), to_map.call(Vector2(-9, 11))])
	_fill_clipped(c, ground, view, Color(Art.TEAL.lightened(0.12), 0.9))
	for wall in WALLS:
		var a: Vector2 = wall.position
		var b: Vector2 = wall.end
		var poly := PackedVector2Array([to_map.call(a), to_map.call(Vector2(b.x, a.y)), to_map.call(b), to_map.call(Vector2(a.x, b.y))])
		_fill_clipped(c, poly, view, Color(Art.MUTED, 0.75))
	var mark := func(world: Vector2, color: Color, radius: float) -> void:
		var p: Vector2 = to_map.call(world)
		p = p.clamp(field.position + Vector2(5, 5), field.end - Vector2(5, 5))
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -radius), p + Vector2(radius, 0),
				p + Vector2(0, radius), p + Vector2(-radius, 0)]), color)
	mark.call(state.terminal, Art.SHIELD, 5.0)
	if state.enemy_alive:
		mark.call(state.enemy, Art.HP, 5.0)
	for drop in state.drops:
		mark.call(drop.pos, Art.GUN if State.ITEMS[drop.item].cat == "gun" else Art.VIGOR, 4.0)
	var p: Vector2 = field.get_center()
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8), p + Vector2(6, 6), p + Vector2(0, 3), p + Vector2(-6, 6)]), Art.IVORY)
	Art.text(c, Rect2(c.size.x - 24, 6, 14, 14), "N", 11, Art.BRASS, "bold")

## Clipping can leave a zero-area sliver at the edge of the view. It covers no pixels
## and cannot be triangulated, so only pieces with a real surface are drawn.
func _fill_clipped(c: Control, shape: PackedVector2Array, view: PackedVector2Array, color: Color) -> void:
	for piece in Geometry2D.intersect_polygons(shape, view):
		if not Geometry2D.triangulate_polygon(piece).is_empty():
			c.draw_colored_polygon(piece, color)

func _paint_area(c: Control) -> void:
	var box := Rect2(Vector2.ZERO, c.size)
	Art.frame(c, box, Color(Art.INK, 0.72), Color(Art.BRASS, 0.9), 1.5, 14.0)
	Art.text(c, Rect2(8, 5, c.size.x - 16, 26), "THE SUNKEN PROMENADE", 16, Art.IVORY, "title")
	c.draw_line(Vector2(40, 33), Vector2(c.size.x - 40, 33), Color(Art.BRASS, 0.5), 1.0, true)
	Art.text(c, Rect2(8, 35, c.size.x - 16, 20), "Reach the Archive Terminal", 14, Art.MUTED)

func _paint_toast(c: Control) -> void:
	if critical != "":
		Art.frame(c, Rect2(Vector2.ZERO, c.size), Color(Art.HP.darkened(0.5), 0.95), Art.THERMAL, 2.0, 10.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(24, 5), Vector2(36, 26), Vector2(12, 26)]), Art.IVORY)
		c.draw_rect(Rect2(23, 12, 2, 8), Art.HP)
		c.draw_rect(Rect2(23, 22, 2, 2), Art.HP)
		Art.text(c, Rect2(38, 0, c.size.x - 46, c.size.y), critical, 14, Art.IVORY, "bold")
		return
	if toast_time > 0.0:
		var alpha := minf(1.0, toast_time * 2.0)
		c.draw_colored_polygon(Art.chamfer(Rect2(Vector2.ZERO, c.size), 10), Color(Art.INK, 0.7 * alpha))
		Art.text(c, Rect2(8, 0, c.size.x - 16, c.size.y), toast, 14, Color(Art.IVORY, alpha))

func _paint_pause(c: Control) -> void:
	Art.frame(c, Rect2(Vector2.ZERO, c.size), Color(Art.INK, 0.7), Art.BRASS)
	for x in [17.0, 27.0]:
		c.draw_rect(Rect2(x, 14, 5, 20), Art.IVORY)

func _paint_joystick(c: Control) -> void:
	var center := c.size / 2
	c.draw_circle(center, 84, Color(Art.INK, 0.34), true, -1.0, true)
	c.draw_circle(center, 82, Color(Art.BRASS, 0.8), false, 2.0, true)
	c.draw_circle(center, 62, Color(Art.BRASS, 0.25), false, 1.0, true)
	for i in 4:
		var dir := Vector2.UP.rotated(i * PI / 2)
		var side := dir.orthogonal() * 7
		c.draw_colored_polygon(PackedVector2Array([center + dir * 76, center + dir * 66 + side, center + dir * 66 - side]), Color(Art.BRASS, 0.8))
	var at := center + knob
	c.draw_circle(at, 34, Color(Art.TEAL, 0.95), true, -1.0, true)
	c.draw_circle(at, 34, Art.BRASS, false, 3.0, true)
	c.draw_circle(at, 14, Color(Art.BRASS, 0.9), false, 2.0, true)

func _paint_resources(c: Control) -> void:
	var low := float(state.hp) <= state.hp_max * 0.25
	Art.frame(c, Rect2(Vector2.ZERO, c.size), Color(Art.HP.darkened(0.75), 0.85) if low else Color(Art.INK, 0.72),
			Art.HP.lightened(0.15) if low else Color(Art.BRASS, 0.9), 2.5 if low else 1.5)
	var rows := [["heart", "HP", state.hp, state.hp_max, Art.HP],
			["shield", "SHIELD", state.shield, state.shield_max, Art.SHIELD],
			["salt", "SALT", state.salt, state.salt_max, Art.SALT]]
	for i in rows.size():
		var y := 8.0 + i * 23.0
		var row: Array = rows[i]
		Art.draw_icon(c, row[0], Vector2(20, y + 9), 1.3, row[4])
		Art.text(c, Rect2(34, y, 52, 18), "LOW HP" if i == 0 and low else row[1], 12, row[4], "bold", HORIZONTAL_ALIGNMENT_LEFT)
		var bar := Rect2(90, y + 4, c.size.x - 162, 11)
		c.draw_rect(bar, Color(Art.METAL, 0.95))
		c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(row[2]) / float(row[3]), bar.size.y)), row[4])
		c.draw_rect(bar, Color(Art.BRASS, 0.6), false, 1.0)
		if i == 1 and state.shield <= 0:
			for x in range(int(bar.position.x) + 4, int(bar.end.x) - 6, 10):
				c.draw_line(Vector2(x, bar.end.y), Vector2(x + 7, bar.position.y), Color(Art.SHIELD, 0.55), 1.5)
		Art.text(c, Rect2(c.size.x - 68, y, 60, 18), "%d/%d" % [row[2], row[3]], 12, Art.IVORY, "body", HORIZONTAL_ALIGNMENT_RIGHT)

## One switch per category: the held item large, the spare small in the corner.
## Tap swaps between them; hold takes a nearby drop in place of the held one.
func _paint_group(c: Control, cat: String) -> void:
	var tint := Art.GUN
	if cat == "vigor":
		tint = Art.THERMAL if state.selected_item(cat) == "devils_kiss" else Color("#8fd6b4")
	var box := Rect2(Vector2.ZERO, c.size).grow(-1)
	var down := is_pressed(cat + "_button")
	var swappable := state.category_full(cat) and not state.nearest_drop(cat).is_empty()
	var pulse := 0.6 + 0.4 * sin(clock * 6.0)
	Art.frame(c, box, Color(Art.BRASS.darkened(0.45), 0.95) if down else Color(Art.TEAL, 0.92),
			Color(Art.IVORY, pulse) if swappable or new_pickup == cat else Art.BRASS, 3.0 if swappable or down else 2.0, 16.0)
	var held := state.selected_item(cat)
	var spare: String = state.slots[cat][1 - int(state.selected[cat])]
	if held == "":
		Art.text(c, box, "EMPTY", 12, Art.MUTED, "bold")
		return
	Art.draw_icon(c, held, Vector2(c.size.x / 2, 27), 3.0, tint)
	Art.text(c, Rect2(4, 46, c.size.x - 8, 16), "HOLD: TAKE" if swappable else String(State.ITEMS[held].short), 12, Art.IVORY, "bold")
	if spare == "":
		Art.text(c, Rect2(c.size.x - 24, 5, 18, 16), "+", 16, Art.MUTED, "bold")
	else:
		Art.draw_icon(c, spare, Vector2(c.size.x - 18, 13), 1.1, Art.MUTED)
		c.draw_arc(Vector2(15, 15), 7, 0.4, TAU - 0.9, 20, Art.IVORY, 2.0, true)
		c.draw_colored_polygon(PackedVector2Array([Vector2(19, 7), Vector2(26, 11), Vector2(19, 15)]), Art.IVORY)
	if new_pickup == cat:
		Art.frame(c, Rect2(c.size.x / 2 - 22, -2, 44, 16), Art.IVORY, Art.BRASS, 1.0, 5.0)
		c.draw_string(Art.font("bold"), Vector2(c.size.x / 2 - 22, 10), "NEW", HORIZONTAL_ALIGNMENT_CENTER, 44, 11, Art.INK)
	var progress := state.hold_progress(cat)
	if progress > 0.0:
		c.draw_rect(Rect2(10, c.size.y - 8, c.size.x - 20, 5), Color(Art.INK, 0.9))
		c.draw_rect(Rect2(10, c.size.y - 8, (c.size.x - 20) * progress, 5), Art.IVORY)

func _paint_action(c: Control, key: String) -> void:
	var shown := state.context_action() if key == "fire" else key
	var tints := {"fire": Art.GUN, "interact": Art.SHIELD, "cast": Art.THERMAL if state.selected_item("vigor") == "devils_kiss" else Color("#8fd6b4"), "dodge": Art.IVORY, "melee": Art.IVORY}
	var tint: Color = tints[shown]
	var box := Rect2(Vector2.ZERO, c.size).grow(-1)
	var down := is_pressed(key)
	var cut := c.size.x * 0.29
	var off := shown == "cast" and (state.selected_item("vigor") == "" or state.cast_cooldown > 0.0 \
			or state.salt < int(State.ITEMS[state.selected_item("vigor")].get("cost", 0)))
	if off:
		tint = Art.MUTED.darkened(0.25)
	Art.frame(c, box, Color(Art.BRASS.darkened(0.45), 0.95) if down else Color(Art.TEAL, 0.9), Art.BRASS.darkened(0.45) if off else Art.BRASS, 3.5 if down else 2.5, cut)
	var ring := Art.chamfer(box.grow(-6), cut - 3)
	ring.append(ring[0])
	c.draw_polyline(ring, Color(tint, 0.85), 1.5, true)
	var scale := 3.2 if key == "fire" else 2.4
	Art.draw_icon(c, shown, Vector2(c.size.x / 2, c.size.y * 0.41), scale, tint)
	Art.text(c, Rect2(4, c.size.y * 0.65, c.size.x - 8, c.size.y * 0.24), shown.to_upper(), 15 if key == "fire" else 13, Art.IVORY, "bold")
	if key == "cast":
		var item := state.selected_item("vigor")
		if item != "":
			if state.cast_cooldown > 0.0:
				var part := state.cast_cooldown / float(State.ITEMS[item].cd)
				c.draw_arc(c.size / 2, c.size.x / 2 - 7, -PI / 2, -PI / 2 + TAU * part, 40, Art.IVORY, 4.0, true)
			var affordable: bool = state.salt >= State.ITEMS[item].cost
			Art.text(c, Rect2(0, 6, c.size.x, 14), str(State.ITEMS[item].cost) if affordable else "NO SALT", 11, Art.SALT if affordable else Art.HP.lightened(0.25), "bold")
			if state.cast_cooldown > 0.0:
				Art.text(c, Rect2(0, c.size.y * 0.25, c.size.x, c.size.y * 0.35), "%.1f" % state.cast_cooldown, 24, Art.IVORY, "bold")

func _paint_prompt(c: Control) -> void:
	var lines: Array = []
	for cat in ["gun", "vigor"]:
		var drop := state.nearest_drop(cat)
		if not drop.is_empty() and state.category_full(cat):
			lines.append([cat, State.ITEMS[drop.item].name, State.ITEMS[state.selected_item(cat)].name])
	for i in lines.size():
		var row := Rect2(0, c.size.y - (lines.size() - i) * 31, c.size.x, 29)
		var tint := Art.GUN if lines[i][0] == "gun" else Art.VIGOR
		Art.frame(c, row, Color(Art.INK, 0.8), tint, 1.5, 7.0)
		Art.text(c, row.grow_individual(-10, 0, -10, 0), "HOLD %s:  %s  replaces  %s" % [lines[i][0].to_upper(), lines[i][1], lines[i][2]], 14, Art.IVORY, "bold")
