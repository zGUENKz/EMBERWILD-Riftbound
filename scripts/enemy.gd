extends Node2D

var target: Variant
var game: Variant
var health := 36
var max_health := 36
var move_speed := 29.0
var is_boss := false
var archetype := 0
var attack_cooldown := 0.0
var flash_time := 0.0

func _process(delta: float) -> void:
    if not is_instance_valid(game):
        queue_free()
        return
    if not game.game_started or game.game_paused or game.phase != 1:
        return
    if not is_instance_valid(target):
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    flash_time = maxf(0.0, flash_time - delta)
    var offset: Vector2 = target.global_position - global_position
    if offset.length() > 19.0:
        global_position += offset.normalized() * move_speed * delta
    elif attack_cooldown <= 0.0:
        target.take_damage(15 if is_boss else 8)
        attack_cooldown = 1.15
    queue_redraw()

func take_damage(amount: int) -> void:
    if not is_instance_valid(game) or game.phase != 1 or is_queued_for_deletion():
        return
    health -= amount
    flash_time = 0.12
    if health <= 0:
        game.enemy_defeated(self)
        queue_free()

func _draw() -> void:
    var body := Color("#f0edcf") if flash_time > 0.0 else Color("#8b4c91") if is_boss else Color("#a65d4f") if archetype == 0 else Color("#687c7c") if archetype == 1 else Color("#76528a")
    var sprite_scale: float = 1.8 if is_boss else 1.0
    draw_set_transform(Vector2.ZERO, 0.0, Vector2(sprite_scale, sprite_scale))
    draw_rect(Rect2(Vector2(-8, -6), Vector2(16, 13)), body)
    draw_rect(Rect2(Vector2(-6, -11), Vector2(12, 7)), Color("#273d49"))
    draw_rect(Rect2(Vector2(-5, -9), Vector2(10, 3)), Color("#c28e50"))
    draw_rect(Rect2(Vector2(-5, -2), Vector2(3, 3)), Color("#f5d98a"))
    draw_rect(Rect2(Vector2(3, -2), Vector2(3, 3)), Color("#f5d98a"))
    draw_rect(Rect2(Vector2(-7, 7), Vector2(5, 4)), Color("#303943"))
    draw_rect(Rect2(Vector2(2, 7), Vector2(5, 4)), Color("#303943"))
    draw_rect(Rect2(Vector2(-10, 0), Vector2(3, 5)), Color("#c28e50"))
    draw_rect(Rect2(Vector2(7, 0), Vector2(3, 5)), Color("#c28e50"))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if is_boss:
        draw_rect(Rect2(Vector2(-16, -18), Vector2(32, 4)), Color("#211b2b"))
        var health_ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
        draw_rect(Rect2(Vector2(-15, -17), Vector2(30.0 * health_ratio, 2)), Color("#c77be0"))
