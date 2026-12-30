extends RefCounted
## Pure HUDTEST rules: equipment, pickups, context action and resources. No nodes, no input.

signal event(kind: String, message: String)

const TAP_LIMIT := 0.28
const HOLD_TIME := 0.75
const PICKUP_RANGE := 1.6
const INTERACT_RANGE := 2.4
const ENEMY_RANGE := 6.0

const ITEMS := {
	"pistol": {"cat": "gun", "name": "BROADSIDER", "short": "PISTOL"},
	"machine_gun": {"cat": "gun", "name": "MACHINE GUN", "short": "M.GUN"},
	"shotgun": {"cat": "gun", "name": "CHINA BROOM", "short": "BROOM"},
	"carbine": {"cat": "gun", "name": "HUNTSMAN CARBINE", "short": "CARBINE"},
	"devils_kiss": {"cat": "vigor", "name": "DEVIL'S KISS", "short": "KISS", "cost": 28, "cd": 4.5},
	"possession": {"cat": "vigor", "name": "POSSESSION", "short": "POSSESS", "cost": 32, "cd": 7.0},
	"crows": {"cat": "vigor", "name": "MURDER OF CROWS", "short": "CROWS", "cost": 26, "cd": 5.5},
	"shock": {"cat": "vigor", "name": "SHOCK JOCKEY", "short": "SHOCK", "cost": 22, "cd": 2.8},
}

var slots := {"gun": ["pistol", "machine_gun"], "vigor": ["devils_kiss", "possession"]}
var selected := {"gun": 0, "vigor": 0}
var hp := 80
var hp_max := 100
var shield := 40
var shield_max := 60
var salt := 60
var salt_max := 100
var cast_cooldown := 0.0
var player := Vector2.ZERO
var terminal := Vector2(100, 100)
var enemy_alive := false
var enemy := Vector2.ZERO
var enemy_hp := 3
var drops: Array[Dictionary] = []
var holds := {}
var _next_drop := 0

func add_drop(item: String, at: Vector2) -> Dictionary:
	_next_drop += 1
	var drop := {"uid": _next_drop, "item": item, "pos": at}
	drops.append(drop)
	return drop

func category_full(cat: String) -> bool:
	return not slots[cat].has("")

func selected_item(cat: String) -> String:
	return slots[cat][selected[cat]]

func enemy_actionable() -> bool:
	return enemy_alive and player.distance_to(enemy) <= ENEMY_RANGE

func context_action() -> String:
	if player.distance_to(terminal) <= INTERACT_RANGE and not enemy_actionable():
		return "interact"
	return "fire"

func nearest_drop(cat: String) -> Dictionary:
	var best := {}
	var best_distance := PICKUP_RANGE
	for drop in drops:
		var distance := player.distance_to(drop.pos)
		if ITEMS[drop.item].cat == cat and distance <= best_distance:
			best = drop
			best_distance = distance
	return best

func update(delta: float) -> void:
	cast_cooldown = maxf(0.0, cast_cooldown - delta)
	_auto_collect()
	for cat in holds.keys():
		var hold: Dictionary = holds[cat]
		if hold.done:
			continue
		if hold.drop != 0:
			var drop := nearest_drop(cat)
			if drop.is_empty() or drop.uid != hold.drop:
				hold.done = true
				hold.t = 0.0
				event.emit("cancel", "OUT OF RANGE - SWAP CANCELLED")
				continue
		hold.t += delta
		if hold.drop != 0 and hold.t >= HOLD_TIME:
			hold.done = true
			_swap(cat, nearest_drop(cat))

func _auto_collect() -> void:
	for drop in drops.duplicate():
		var cat: String = ITEMS[drop.item].cat
		var empty: int = slots[cat].find("")
		if empty >= 0 and player.distance_to(drop.pos) <= PICKUP_RANGE:
			slots[cat][empty] = drop.item
			if selected_item(cat) == "":
				selected[cat] = empty
			drops.erase(drop)
			event.emit("collect", "%s COLLECTED - SLOT %d" % [ITEMS[drop.item].name, empty + 1])

func _swap(cat: String, drop: Dictionary) -> void:
	if drop.is_empty() or not category_full(cat):
		return
	var old: String = selected_item(cat)
	slots[cat][selected[cat]] = drop.item
	event.emit("swap", "%s EQUIPPED - %s DROPPED" % [ITEMS[drop.item].name, ITEMS[old].name])
	drop.item = old

func press_group(cat: String) -> void:
	var drop := nearest_drop(cat) if category_full(cat) else {}
	holds[cat] = {"t": 0.0, "done": false, "drop": 0 if drop.is_empty() else drop.uid}

func release_group(cat: String) -> void:
	if not holds.has(cat):
		return
	var hold: Dictionary = holds[cat]
	holds.erase(cat)
	if hold.done:
		return
	# With nothing to replace there is no long press, so any release cycles.
	if hold.drop == 0 or hold.t < TAP_LIMIT:
		cycle(cat)
	else:
		event.emit("cancel", "RELEASED EARLY - SWAP CANCELLED")

func abort_group(cat: String) -> void:
	if holds.has(cat):
		var was_pending: bool = not holds[cat].done and holds[cat].drop != 0
		holds.erase(cat)
		if was_pending:
			event.emit("cancel", "SWAP CANCELLED")

func hold_progress(cat: String) -> float:
	if not holds.has(cat) or holds[cat].drop == 0:
		return 0.0
	return clampf(holds[cat].t / HOLD_TIME, 0.0, 1.0)

func cycle(cat: String) -> void:
	var other := 1 - int(selected[cat])
	if slots[cat][other] != "":
		select(cat, other)

func select(cat: String, index: int) -> void:
	if slots[cat][index] == "":
		return
	selected[cat] = index
	event.emit("select", "%s SELECTED" % ITEMS[slots[cat][index]].name)

func cast() -> bool:
	var item := selected_item("vigor")
	if item == "":
		event.emit("deny", "NO VIGOR EQUIPPED")
		return false
	if cast_cooldown > 0.0:
		event.emit("deny", "VIGOR RECHARGING")
		return false
	var cost: int = ITEMS[item].cost
	if salt < cost:
		event.emit("deny", "NOT ENOUGH SALT")
		return false
	salt -= cost
	cast_cooldown = ITEMS[item].cd
	event.emit("cast", "%s - %d SALT SPENT" % [ITEMS[item].name, cost])
	return true

func hit_enemy() -> void:
	if not enemy_alive:
		return
	enemy_hp -= 1
	if enemy_hp <= 0:
		enemy_alive = false
		event.emit("kill", "HOSTILE DOWN")
