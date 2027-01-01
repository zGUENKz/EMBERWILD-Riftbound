extends Control
## The detective's office and the street outside it: the story hub between expeditions.

const Art = preload("res://scripts/hud_art.gd")
const Story = preload("res://scripts/story_state.gd")
const LoadingScreen = preload("res://scripts/loading_screen.gd")
const RogueliteRun = preload("res://scripts/roguelite_run.gd")
const RogueliteProfileStore = preload("res://scripts/roguelite_save_store.gd")
const PROFILE_PATH := "user://emberwild_roguelite_profile.json"

const SPOTS := [
    ["board", "BOARD", Vector2(142, 59)], ["desk", "DESK", Vector2(199, 96)],
    ["evidence", "EVIDENCE", Vector2(240, 70)], ["files", "FILES", Vector2(201, 38)],
    ["locker", "LOCKER", Vector2(388, 121)], ["sofa", "SOFA", Vector2(286, 156)],
    ["tv", "TV", Vector2(110, 114)], ["door", "DOOR", Vector2(70, 132)],
]
const PEOPLE := [
    ["inspector", "DUARTE", Vector2(44, 206), "TWELVE MISSING THIS MONTH. I CAN'T FOLLOW THEM IN. YOU CAN."],
    ["researcher", "PRIYA", Vector2(108, 206), "A LOST PLACE IS STITCHED FROM OTHER PLACES. DON'T TRUST THE MAP."],
    ["broker", "OMAR", Vector2(172, 206), "SOMEONE SAW YOUR MAN PAST THE DROWNED DISTRICT, RESTING SOMEWHERE SAFE."],
    ["vendor", "VENDOR", Vector2(284, 206), "SKEWERS ARE CHEAPER THAN THE NEWS, AND USUALLY MORE TRUE."],
    ["student", "STUDENT", Vector2(348, 206), "AERIS IS FLOATING LOWER THIS WEEK. NOBODY SAYS WHY."],
    ["rider", "RIDER", Vector2(412, 206), "NERIDA TUNNEL IS SHUT AGAIN. I'M TAKING THE LONG WAY."],
]

var state: Dictionary
var picture: TextureRect
var spots_root: Control
var panel: Panel
var panel_portrait: TextureRect
var panel_title: Label
var panel_body: Label
var panel_action: Button
var header: Label
var view := "office"
var action: Callable

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    state = Story.load_state()
    picture = _texture_rect(self, Vector2.ZERO, Vector2(480, 270))
    spots_root = Control.new()
    spots_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    spots_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(spots_root)
    header = _label(self, Vector2(8, 4), Vector2(360, 14), 8, Color("#ede3c8"))
    var title := _button(self, "TITLE", Vector2(428, 4), Vector2(48, 20))
    title.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
    _build_panel()
    show_office()
    if not bool(state["case_accepted"]):
        _on_spot("sofa")

func show_office() -> void:
    view = "office"
    _close_panel()
    var wear: int = Story.wear_level(int(state["deaths"]))
    picture.texture = load("res://assets/story/office_%d.png" % wear)
    header.text = "DETECTIVE OFFICE  ·  DEATHS %d" % int(state["deaths"])
    _clear_spots()
    var cat := TextureButton.new()
    cat.name = "Cat"
    cat.texture_normal = load("res://assets/story/cat_%d.png" % wear)
    cat.position = Vector2(266, 164)
    cat.size = Vector2(48, 48)
    cat.pressed.connect(_on_spot.bind("cat"))
    spots_root.add_child(cat)
    for spot in SPOTS:
        var button := _button(spots_root, spot[1], Vector2(spot[2]) - Vector2(20, 7), Vector2(40, 13))
        button.add_theme_font_size_override("font_size", 5)
        button.modulate = Color(1, 1, 1, 0.85)
        button.name = "Spot_" + str(spot[0])
        button.pressed.connect(_on_spot.bind(spot[0]))

func show_city() -> void:
    view = "city"
    _close_panel()
    picture.texture = load("res://assets/story/vanta.png")
    header.text = "VANTA CITY"
    _clear_spots()
    for person in PEOPLE:
        var figure := _texture_rect(spots_root, Vector2(person[2]) - Vector2(22, 60), Vector2(44, 58))
        figure.texture = load("res://assets/story/%s.png" % person[0])
        var button := _button(spots_root, person[1], Vector2(person[2]) - Vector2(30, 0), Vector2(60, 20))
        button.pressed.connect(_open.bind(person[1], person[3], person[0]))
    var back := _button(spots_root, "OFFICE", Vector2(8, 244), Vector2(90, 22))
    back.pressed.connect(show_office)
    var enter := _button(spots_root, "ENTER THE LOST PLACE", Vector2(316, 244), Vector2(156, 22))
    enter.name = "EnterLostPlace"
    enter.pressed.connect(enter_lost_place)

func enter_lost_place() -> void:
    var district := 0
    var profile: Dictionary = RogueliteProfileStore.load_profile(PROFILE_PATH, RogueliteRun.SAVE_VERSION)
    if not profile.is_empty():
        district = int(profile.get("stage_index", 0))
    var loading := LoadingScreen.new()
    loading.setup(district, "res://scenes/roguelite_stage_3d.tscn")
    get_tree().root.add_child(loading)

func _on_spot(id: String) -> void:
    var deaths := int(state["deaths"])
    var wear: int = Story.wear_level(deaths)
    var accepted := bool(state["case_accepted"])
    match id:
        "sofa":
            if accepted:
                _open("LINA OKAFOR", "PLEASE. IF HE IS STILL IN THERE, HE IS WAITING SOMEWHERE SAFE.", "client")
            else:
                _open("LINA OKAFOR", "MY BROTHER TUNDE WENT INTO A LOST PLACE AND NEVER CAME OUT. WILL YOU FIND HIM?", "client", "TAKE THE CASE", _accept_case)
        "desk":
            if accepted:
                _open("CASE FILE", "TUNDE OKAFOR, MISSING. LOOK FOR HIM IN A SAFE ROOM, DEEP PAST THE UNDERTOW.")
            else:
                _open("DESK", "ONE CLIENT IS WAITING ON THE SOFA.")
        "board":
            var lead := "FOUND HIM." if bool(state["survivor_found"]) else "STILL MISSING."
            _open("CASE BOARD", "TUNDE OKAFOR: %s  MEMORIES RECOVERED %d / %d." % [lead, (state["memories"] as Array).size(), Story.MEMORY_COUNT])
        "evidence":
            _open("EVIDENCE LOCKER", "FRAGMENTS BROUGHT BACK FROM THE LOST PLACES: %d." % (state["memories"] as Array).size())
        "files":
            var last := str(state["ending"])
            _open("CASE FILES", "NO CLOSED CASES YET." if last.is_empty() else "LAST CASE CLOSED: %s." % Story.ENDINGS[last][0])
        "locker":
            _open("LOCKER", "OLD BELONGINGS. YOU DO NOT REMEMBER BUYING HALF OF THEM.")
        "tv":
            var news := "CITY NEWS: AERIS REPORTS CALM SKIES. NERIDA OPENS A NEW TUNNEL."
            if deaths >= 9:
                news = "CITY NEWS: WHOLE STREETS ARE VANISHING. STAY INDOORS."
            elif deaths >= 7:
                news = "CITY NEWS: A CRACK HAS APPEARED IN THE SKY OVER VANTA."
            _open("TV", news)
        "door":
            if accepted:
                show_city()
            else:
                _open("DOOR", "SOMEONE CAME TO SEE YOU FIRST.")
        "cat":
            var lines := ["THE CAT PURRS AND LEANS INTO YOUR HAND.", "THE CAT WATCHES YOU A LONG TIME, THEN ALLOWS ONE TOUCH.",
                "IT HISSES AND BACKS AWAY, AS IF IT DOES NOT KNOW YOU.", "YOUR HAND PASSES THROUGH IT. ONLY AN ECHO IS LEFT."]
            _open("THE CAT", lines[wear])

func _accept_case() -> void:
    Story.set_value("case_accepted", true)
    state = Story.load_state()
    _open("LINA OKAFOR", "THANK YOU. THE DOOR TO THE CITY IS BY THE COFFEE.", "client")

func _build_panel() -> void:
    panel = Panel.new()
    panel.position = Vector2(60, 178)
    panel.size = Vector2(360, 88)
    panel.z_index = 5
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.04, 0.07, 0.12, 0.96)
    box.border_color = Color("#b8893e")
    box.set_border_width_all(1)
    panel.add_theme_stylebox_override("panel", box)
    add_child(panel)
    panel_portrait = _texture_rect(panel, Vector2(6, 10), Vector2(52, 70))
    panel_title = _label(panel, Vector2(64, 5), Vector2(280, 14), 9, Color("#d9b36a"))
    panel_body = _label(panel, Vector2(64, 21), Vector2(288, 38), 7, Color("#ede3c8"))
    panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var close := _button(panel, "CLOSE", Vector2(286, 62), Vector2(68, 21))
    close.pressed.connect(_close_panel)
    panel_action = _button(panel, "", Vector2(176, 62), Vector2(104, 21))
    panel_action.pressed.connect(func():
        if action.is_valid():
            action.call())

func _open(title: String, body: String, portrait: String = "", action_text: String = "", on_action: Callable = Callable()) -> void:
    panel_title.text = title
    panel_body.text = body
    panel_portrait.texture = null if portrait.is_empty() else load("res://assets/story/%s.png" % portrait)
    action = on_action
    panel_action.visible = not action_text.is_empty()
    panel_action.text = action_text
    panel.visible = true

func _close_panel() -> void:
    panel.visible = false

func _clear_spots() -> void:
    for child in spots_root.get_children():
        spots_root.remove_child(child)
        child.queue_free()

func _texture_rect(parent: Node, at: Vector2, dimensions: Vector2) -> TextureRect:
    var rect := TextureRect.new()
    rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rect.position = at
    rect.size = dimensions
    parent.add_child(rect)
    return rect

func _label(parent: Node, at: Vector2, dimensions: Vector2, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.position = at
    label.size = dimensions
    label.add_theme_font_override("font", Art.font("bold"))
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
    label.add_theme_constant_override("outline_size", 3)
    parent.add_child(label)
    return label

func _button(parent: Node, caption: String, at: Vector2, dimensions: Vector2) -> Button:
    var button := Button.new()
    button.text = caption
    button.position = at
    button.size = dimensions
    button.add_theme_font_override("font", Art.font("bold"))
    button.add_theme_font_size_override("font_size", 7)
    for kind in ["normal", "hover", "pressed", "focus"]:
        var box := StyleBoxFlat.new()
        box.bg_color = Color(0.04, 0.08, 0.14, 0.82) if kind != "pressed" else Color(0.35, 0.25, 0.1, 0.95)
        box.border_color = Color("#b8893e")
        box.set_border_width_all(1)
        box.set_corner_radius_all(3)
        button.add_theme_stylebox_override(kind, box)
    parent.add_child(button)
    return button
