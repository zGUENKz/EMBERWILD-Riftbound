extends RefCounted
## Icons, short names and colours that tell weapons and Vigors apart at a glance.

const NAMES := {
	"broadsider_pistol": "PISTOL", "machine_gun": "M-GUN", "china_broom_shotgun": "SHOTGUN",
	"huntsman_carbine": "CARBINE", "hand_cannon": "CANNON", "repeater": "REPEATER",
	"volley_gun": "VOLLEY", "heater": "HEATER", "birdseye_sniper": "SNIPER", "rpg": "RPG",
	"shock_jockey": "SHOCK", "devils_kiss": "FIRE KISS", "murder_of_crows": "CROWS",
	"possession": "POSSESS", "bucking_bronco": "BRONCO", "undertow": "UNDERTOW",
}

const COLORS := {
	"shock_jockey": Color("#46dcff"), "devils_kiss": Color("#f26828"), "murder_of_crows": Color("#b08ce6"),
	"possession": Color("#74d678"), "bucking_bronco": Color("#ecbe6e"), "undertow": Color("#4aa0e0"),
}

static var _cache := {}

static func icon(id: String) -> Texture2D:
	if not _cache.has(id):
		var path := "res://assets/ui/loadout/%s.png" % id
		_cache[id] = load(path) if ResourceLoader.exists(path) else null
	return _cache[id]

static func short_name(id: String) -> String:
	return str(NAMES.get(id, id.replace("_", " ").to_upper()))

static func color(id: String) -> Color:
	return COLORS.get(id, Color("#d9b36a"))

## Draws the icon as large as the box allows without distorting it.
static func draw(item: CanvasItem, id: String, box: Rect2) -> void:
	var texture := icon(id)
	if texture == null:
		return
	var source := texture.get_size()
	var fit := source * minf(box.size.x / source.x, box.size.y / source.y)
	item.draw_texture_rect(texture, Rect2(box.get_center() - fit / 2.0, fit), false)
