extends Sprite3D
## 8-direction pre-rendered character billboard. Follows its CharacterBody3D
## parent: facing comes from rotation.y and idle/walk from velocity; combat
## code only triggers one-shot animations.

const PIXELS_PER_METRE := 69.6
## Ground-plane direction from a subject towards the game camera.
const VIEW_YAW := PI / 4.0
const ROW_OFFSET := deg_to_rad(20.0)
## Toward-camera shift so feet pixels never sink into the floor. Orthographic
## projection keeps the on-screen position unchanged.
const DEPTH_BIAS := Vector3(10.0, 13.0, 10.0) * 0.6 / 19.22

static var _cache := {}

var sheet := ""
var data: Dictionary = {}
var anim := "idle"
var clock := 0.0
var duration := 0.0
var first_frame := 0
var last_frame := -1
var one_shot := false
var hold_last := false
var loop_clock := 0.0

static func load_sheet(sheet_name: String) -> Dictionary:
    if not _cache.has(sheet_name):
        var base := "res://assets/sprites/" + sheet_name
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
        if not parsed is Dictionary or not ResourceLoader.exists(base + ".png"):
            push_error("Missing sprite sheet: " + sheet_name)
            return {}
        _cache[sheet_name] = {"texture": load(base + ".png"), "anims": parsed["anims"]}
    return _cache[sheet_name]

## Loads sheets up front so the first spawn or death never stalls a fight.
static func warm(sheet_names: Array) -> void:
    for sheet_name in sheet_names:
        load_sheet(str(sheet_name))

static func clear_cache() -> void:
    _cache.clear()

func setup(sheet_name: String, scale_factor: float = 1.0) -> void:
    sheet = sheet_name
    data = load_sheet(sheet_name)
    name = "Sprite"
    top_level = true
    centered = false
    region_enabled = true
    pixel_size = scale_factor / PIXELS_PER_METRE
    billboard = BaseMaterial3D.BILLBOARD_ENABLED
    texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    shaded = false
    if not data.is_empty():
        texture = data["texture"]
    loop_clock = randf()

func _ready() -> void:
    _refresh()

## Plays frames [from, to] of an animation once, spread over `seconds`.
func play(anim_name: String, seconds: float, hold: bool = false, from: int = 0, to: int = -1) -> void:
    if anim == "death" and hold_last:
        return
    anim = anim_name
    duration = maxf(0.01, seconds)
    clock = 0.0
    first_frame = from
    last_frame = to
    one_shot = true
    hold_last = hold
    _refresh()

func revive() -> void:
    one_shot = false
    hold_last = false
    anim = "idle"
    _refresh()

func is_busy() -> bool:
    return one_shot

func _process(delta: float) -> void:
    clock += delta
    loop_clock += delta
    if one_shot and clock >= duration and not hold_last:
        one_shot = false
    _refresh()

func row_for_yaw(yaw: float) -> int:
    return posmod(roundi((yaw - VIEW_YAW - ROW_OFFSET) / (PI / 4.0)), 8)

func _refresh() -> void:
    var body := get_parent() as Node3D
    if body == null or data.is_empty() or not body.is_inside_tree():
        return
    var anims: Dictionary = data["anims"]
    var current := anim
    if not one_shot:
        current = "idle"
        if body is CharacterBody3D:
            var planar := Vector2((body as CharacterBody3D).velocity.x, (body as CharacterBody3D).velocity.z)
            if planar.length() > 0.35 and anims.has("walk"):
                current = "walk"
            if planar.length() > 5.0 and anims.has("run"):
                current = "run"
        anim = current
    if not anims.has(current):
        current = "idle"
    if not anims.has(current):
        return  # effect sheets have no idle pose until play() is called
    var rows: Dictionary = anims[current]
    var row := row_for_yaw(body.global_rotation.y)
    if not rows.has(str(row)):
        row = (row >> 1) << 1
    var frames: Array = rows[str(row)]
    var index := 0
    if one_shot:
        var end := frames.size() - 1 if last_frame < 0 else mini(last_frame, frames.size() - 1)
        var span := end - first_frame + 1
        index = first_frame + mini(span - 1, int(clock / duration * span))
    else:
        index = int(loop_clock * (12.0 if current == "run" else (10.0 if current == "walk" else 4.0))) % frames.size()
    var f: Array = frames[index]
    region_rect = Rect2(f[0], f[1], f[2], f[3])
    offset = Vector2(f[4], -(f[5] + f[3]))
    global_position = body.global_position + DEPTH_BIAS
