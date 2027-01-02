extends CanvasLayer
## District card shown over a scene change, or (with no scene path) over an in-place district change.

const Art = preload("res://scripts/hud_art.gd")
const MIN_SECONDS := 1.4
const PASSAGE_SECONDS := 2.6 # Long enough to take in the crossing picture.
const DISTRICTS := [
    {"art": "cloudreach", "name": "CLOUDREACH", "sub": "THE SKYWARD PARADISE", "tint": Color("#96c8eb"),
        "tip": "SAVE AT A SAFE REST OR THE RIFT SANCTUM. DEATH ENDS THE WHOLE CAMPAIGN."},
    {"art": "gilded", "name": "GILDED WARD", "sub": "THE GOLDEN SPIRE", "tint": Color("#d9b36a"),
        "tip": "THE SHOP ROOM IS SAFE GROUND. HOSTILES CANNOT FOLLOW YOU IN."},
    {"art": "undertow", "name": "THE UNDERTOW", "sub": "THE DROWNED CITY", "tint": Color("#40c8c8"),
        "tip": "HOLD A SWAP BUTTON TO TAKE A NEW FIND WHEN BOTH SLOTS ARE FULL."},
    {"art": "riftscar", "name": "THE RIFT SCAR", "sub": "THE BROKEN THRESHOLD", "tint": Color("#aa7de1"),
        "tip": "RPG ROCKETS BURST. AIM AT THE MIDDLE OF A GROUP."},
]

var district := 0
var passage := "" # Replaces the tip while crossing between districts.
var target_scene := ""
var elapsed := 0.0
var frames := 0
var switched := false
var card: Control
var fill: ColorRect

func setup(district_index: int, scene_path: String) -> void:
    district = clampi(district_index, 0, DISTRICTS.size() - 1)
    target_scene = scene_path
    name = "DistrictCard" if scene_path.is_empty() else "LoadingScreen"
    layer = 120
    process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
    var info: Dictionary = DISTRICTS[district]
    card = Control.new()
    card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    card.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(card)
    var picture := TextureRect.new()
    # Crossings between districts have their own picture of the way travelled.
    var crossing := "res://assets/brand/passage_%d.png" % district
    if not passage.is_empty() and ResourceLoader.exists(crossing):
        picture.texture = load(crossing)
        picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    else:
        picture.texture = load("res://assets/brand/loading_%s.png" % info["art"])
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    card.add_child(picture)
    _band(0.0, 0.22)
    _band(0.72, 1.0)
    _line(info["name"], "title", 24, Color("#d9b36a"), 0.0, 14.0)
    _line(info["sub"], "bold", 8, info["tint"], 0.0, 44.0)
    _line(info["tip"] if passage.is_empty() else passage, "body", 7, Color("#ede3c8"), 1.0, -44.0)
    _line("OPENING THE RIFT", "bold", 6, Color("#8d99a3"), 1.0, -15.0)
    var track := _rect(Color("#24272b"), -120.0, 120.0, -24.0, -20.0)
    fill = _rect(info["tint"], -120.0, -120.0, -24.0, -20.0)
    card.move_child(fill, track.get_index() + 1)

## Soft dark strip behind text, spanning the width between two height fractions.
func _band(top: float, bottom: float) -> void:
    var band := ColorRect.new()
    band.color = Color(0.027, 0.047, 0.078, 0.68)
    band.anchor_right = 1.0
    band.anchor_top = top
    band.anchor_bottom = bottom
    card.add_child(band)

func _line(value: String, kind: String, size: int, color: Color, edge: float, offset: float) -> void:
    var label := Label.new()
    label.text = value
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_override("font", Art.font(kind))
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_outline_color", Art.INK)
    label.add_theme_constant_override("outline_size", 3)
    label.anchor_right = 1.0
    label.anchor_top = edge
    label.anchor_bottom = edge
    label.offset_top = offset
    label.offset_bottom = offset + size + 4.0
    card.add_child(label)

func _rect(color: Color, left: float, right: float, top: float, bottom: float) -> ColorRect:
    var rect := ColorRect.new()
    rect.color = color
    rect.anchor_left = 0.5
    rect.anchor_right = 0.5
    rect.anchor_top = 1.0
    rect.anchor_bottom = 1.0
    rect.offset_left = left
    rect.offset_right = right
    rect.offset_top = top
    rect.offset_bottom = bottom
    card.add_child(rect)
    return rect

func _process(delta: float) -> void:
    frames += 1
    # Let the card reach the screen before the blocking scene load starts.
    if not switched:
        if frames >= 3:
            switched = true
            if not target_scene.is_empty():
                get_tree().change_scene_to_file(target_scene)
        return
    # One slow load frame must not eat the whole minimum display time.
    elapsed += minf(delta, 0.05)
    var duration := MIN_SECONDS if passage.is_empty() else PASSAGE_SECONDS
    fill.offset_right = -120.0 + 240.0 * clampf(elapsed / duration, 0.0, 1.0)
    if elapsed >= duration:
        card.modulate.a = clampf(1.0 - (elapsed - duration) / 0.25, 0.0, 1.0)
        if elapsed >= duration + 0.25:
            queue_free()
