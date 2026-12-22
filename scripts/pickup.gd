extends Node2D

var game: Variant
var kind := "essence"
var amount := 1
var bob := 0.0

func _process(delta: float) -> void:
    if not is_instance_valid(game):
        queue_free()
        return
    if not game.game_started or game.game_paused or game.phase != 1:
        return
    bob += delta
    if is_instance_valid(game.player) and global_position.distance_to(game.player.global_position) < 15.0:
        game.collect_resource(kind, amount)
        game.pickups.erase(self)
        queue_free()
    queue_redraw()

func _draw() -> void:
    var color := Color("#8ee4d0") if kind == "essence" else Color("#c78b55")
    var offset_y := sin(bob * 4.0) * 2.0
    draw_rect(Rect2(Vector2(-4, -4 + offset_y), Vector2(8, 8)), color)
    draw_rect(Rect2(Vector2(-2, -6 + offset_y), Vector2(4, 2)), color.lightened(0.3))
