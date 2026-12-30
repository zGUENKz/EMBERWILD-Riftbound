extends Control
## One HUD region. It only draws; all touch handling is central in hud_layer.gd.

var painter: Callable

func _init(node_name: String, paint: Callable) -> void:
	name = node_name
	painter = paint
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _draw() -> void:
	painter.call(self)
