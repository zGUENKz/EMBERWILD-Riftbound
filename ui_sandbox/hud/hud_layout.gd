extends RefCounted
## All HUD rectangles, derived from the viewport size and safe-area insets.
## insets = Vector4(left, top, right, bottom) in canvas units.

const M := 16.0

static func compute(size: Vector2, insets: Vector4) -> Dictionary:
	var safe := Rect2(insets.x, insets.y, size.x - insets.x - insets.z, size.y - insets.y - insets.w)
	var left := safe.position.x + M
	var top := safe.position.y + M
	var right := safe.end.x - M
	var bottom := safe.end.y - M
	var center := safe.get_center().x
	var r := {"safe": safe}
	r.minimap = Rect2(left, top, 150, 112)
	for pair in [["vigor", right - 136], ["gun", right - 280]]:
		var x: float = pair[1]
		r[pair[0] + "_button"] = Rect2(x, top, 136, 48)
		r[pair[0] + "_slot0"] = Rect2(x, top + 54, 65, 66)
		r[pair[0] + "_slot1"] = Rect2(x + 71, top + 54, 65, 66)
	r.pause = Rect2(r.gun_button.position.x - 56, top, 48, 48)
	var area_width := minf(250.0, r.pause.position.x - r.minimap.end.x - 20.0)
	var area_x := clampf(center - area_width / 2, r.minimap.end.x + 10, r.pause.position.x - 10 - area_width)
	r.area = Rect2(area_x, top, area_width, 58)
	# Toast fits between the minimap and the equipment tiles.
	var toast_width := minf(350.0, r.gun_button.position.x - r.minimap.end.x - 16.0)
	var toast_x := clampf(center - toast_width / 2, r.minimap.end.x + 8, r.gun_button.position.x - 8 - toast_width)
	r.toast = Rect2(toast_x, top + 68, toast_width, 30)
	r.joystick = Rect2(left + 8, bottom - 176, 176, 176)
	# name: [offset from bottom-right of the margin box, diameter]
	var actions := {
		"fire": [Vector2(-56, -56), 112.0], "melee": [Vector2(-170, -44), 88.0],
		"dodge": [Vector2(-160, -148), 84.0], "cast": [Vector2(-52, -170), 92.0],
	}
	for key in actions:
		var d: float = actions[key][1]
		r[key] = Rect2(Vector2(right, bottom) + actions[key][0] - Vector2(d, d) / 2, Vector2(d, d))
	var res_width := 270.0
	var res_x := clampf(center - res_width / 2, r.joystick.end.x + 12, r.melee.position.x - 12 - res_width)
	r.resources = Rect2(res_x, bottom - 80, res_width, 80)
	var prompt_width := minf(390.0, r.dodge.position.x - r.joystick.end.x - 16.0)
	var prompt_x := clampf(center - prompt_width / 2, r.joystick.end.x + 8, r.dodge.position.x - 8 - prompt_width)
	r.prompt = Rect2(prompt_x, r.resources.position.y - 72, prompt_width, 62)
	return r
