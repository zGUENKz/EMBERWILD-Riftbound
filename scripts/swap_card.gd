extends Control
## Face of a swap button: shows what one tap will switch to (or what a hold will take).

const Art = preload("res://scripts/hud_art.gd")
const Loadout = preload("res://scripts/loadout_art.gd")

var stage: Node
var kind := "firearm"

func _init(owner_stage: Node, item_kind: String) -> void:
	stage = owner_stage
	kind = item_kind
	name = "SwapCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
	queue_redraw()

## {id, hold}: the pickup waiting for a hold, otherwise the stowed slot.
func offer() -> Dictionary:
	if bool(stage.call("_has_pending_full_equipment_pickup", kind)):
		return {"id": str(stage.get("pending_equipment_pickup").get("item_id")), "hold": true}
	var current := str(stage.get("current_%s_id" % kind))
	for id in stage.get("equipped_%ss" % kind):
		if str(id) != current:
			return {"id": str(id), "hold": false}
	return {"id": "", "hold": false}

func _draw() -> void:
	var next := offer()
	var id: String = next["id"]
	if id.is_empty():
		return
	var tint := Loadout.color(id)
	var down: bool = (get_parent() as Button).get_draw_mode() == BaseButton.DRAW_PRESSED
	Art.frame(self, Rect2(Vector2.ZERO, size), Color(Art.TEAL if down else Art.INK, 0.8), Color(tint, 0.85), 1.0, 4.0)
	# A small icon is enough; a waiting pickup adds the word HOLD.
	if not next["hold"]:
		Loadout.draw(self, id, Rect2(5, 4, size.x - 10, size.y - 8))
		return
	Loadout.draw(self, id, Rect2(5, 2, size.x - 10, size.y - 11))
	draw_string(Art.font("bold"), Vector2(0, size.y - 3), "HOLD", HORIZONTAL_ALIGNMENT_CENTER, size.x, 6, Art.IVORY)
