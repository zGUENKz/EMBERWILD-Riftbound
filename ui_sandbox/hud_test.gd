extends Control
## HUDTEST boot. Deliberately depends on nothing else, so that a broken HUD script
## produces a readable diagnostic screen instead of Godot's blank gray clear color.

class ErrorTap extends Logger:
	var lines: Array[String] = []
	var lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		var text := "%s:%d %s() %s" % [file, line, function, rationale if rationale != "" else code]
		lock.lock()
		if lines.size() < 30:
			lines.append(text)
		lock.unlock()

	func snapshot() -> Array[String]:
		lock.lock()
		var copy := lines.duplicate()
		lock.unlock()
		return copy

var app_path := "res://ui_sandbox/hud/hud_app.gd"
var app: Node
var diagnostic: CanvasLayer
var tap := ErrorTap.new()
var _shown := 0

func _ready() -> void:
	OS.add_logger(tap)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var window := get_window()
	window.content_scale_size = Vector2i(960, 540)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	print("HUDTEST BOOT godot=%s renderer=%s window=%s" % [Engine.get_version_info().string,
			RenderingServer.get_video_adapter_name(), window.size])
	var script := load(app_path) as GDScript
	if script == null or not script.can_instantiate():
		_show_diagnostic("HUD script failed to load: " + app_path)
		return
	app = script.new()
	app.name = "HudApp"
	add_child(app)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(app) or not app.get("boot_ok"):
		_show_diagnostic("HUD initialisation did not finish")

func _exit_tree() -> void:
	OS.remove_logger(tap)

func _process(_delta: float) -> void:
	# Errors raised after startup must stay visible too.
	var lines := tap.snapshot()
	if lines.size() != _shown:
		_shown = lines.size()
		if is_instance_valid(app) and app.get("boot_ok"):
			_show_banner()
		else:
			_show_diagnostic("Runtime error detected")

## The HUD is already running: report the error without covering the controls.
func _show_banner() -> void:
	if is_instance_valid(diagnostic):
		diagnostic.queue_free()
	diagnostic = CanvasLayer.new()
	diagnostic.name = "Diagnostic"
	diagnostic.layer = 100
	add_child(diagnostic)
	var back := ColorRect.new()
	back.color = Color(0.45, 0.04, 0.04, 0.9)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.anchor_left = 0.2
	back.anchor_right = 0.8
	back.offset_top = 150
	back.offset_bottom = 210
	diagnostic.add_child(back)
	var label := Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.add_theme_font_size_override("font_size", 12)
	var lines := tap.snapshot()
	label.text = "HUDTEST runtime error (%d): %s" % [lines.size(), lines[-1]]
	back.add_child(label)
	print("HUDTEST DIAGNOSTIC: " + label.text)

func _show_diagnostic(reason: String) -> void:
	if is_instance_valid(diagnostic):
		diagnostic.queue_free()
	diagnostic = CanvasLayer.new()
	diagnostic.name = "Diagnostic"
	diagnostic.layer = 100
	add_child(diagnostic)
	var back := ColorRect.new()
	back.color = Color(0.16, 0.02, 0.02, 0.96)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	diagnostic.add_child(back)
	var label := Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.add_theme_font_size_override("font_size", 16)
	label.text = "HUDTEST DIAGNOSTIC\n%s\n\n%s" % [reason, "\n".join(tap.snapshot())]
	back.add_child(label)
	print("HUDTEST DIAGNOSTIC: " + reason)
