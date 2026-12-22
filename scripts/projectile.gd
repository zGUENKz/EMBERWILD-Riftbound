extends Node2D

var game: Variant
var direction := Vector2.RIGHT
var speed := 245.0
var damage := 22
var lifetime := 1.6

func _process(delta: float) -> void:
    if not is_instance_valid(game) or not game.game_started or game.phase != 1:
        queue_free()
        return
    if game.game_paused:
        return
    lifetime -= delta
    if lifetime <= 0.0 or not is_instance_valid(game):
        queue_free()
        return
    global_position += direction.normalized() * speed * delta
    for enemy: Node2D in game.enemies.duplicate():
        if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) < (15.0 if enemy.is_boss else 11.0):
            enemy.take_damage(damage)
            queue_free()
            return
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(Vector2(-5, -2), Vector2(10, 4)), Color("#d4a35b"))
    draw_rect(Rect2(Vector2(-2, -1), Vector2(4, 2)), Color("#fff0ad"))
