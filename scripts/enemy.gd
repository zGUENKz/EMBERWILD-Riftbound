extends Node2D

var target: Variant
var game: Variant
var health := 36
var max_health := 36
var move_speed := 29.0
var is_boss := false
var attack_cooldown := 0.0
var flash_time := 0.0

func _process(delta: float) -> void:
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
    if is_queued_for_deletion():
        return
    health -= amount
    flash_time = 0.12
    if health <= 0:
        game.enemy_defeated(self)
        queue_free()

func _draw() -> void:
    var body := Color("#f0edcf") if flash_time > 0.0 else (Color("#9b6bc4") if is_boss else Color("#a75e58"))
    var sprite_scale: float = 1.8 if is_boss else 1.0
    draw_set_transform(Vector2.ZERO, 0.0, Vector2(sprite_scale, sprite_scale))
    draw_rect(Rect2(Vector2(-7, -5), Vector2(14, 12)), body)
    draw_rect(Rect2(Vector2(-5, -9), Vector2(10, 5)), Color("#49375e") if is_boss else Color("#7d494b"))
    draw_rect(Rect2(Vector2(-5, -1), Vector2(2, 2)), Color("#f8d87c"))
    draw_rect(Rect2(Vector2(3, -1), Vector2(2, 2)), Color("#f8d87c"))
    draw_rect(Rect2(Vector2(-6, 7), Vector2(4, 3)), Color("#593e3a"))
    draw_rect(Rect2(Vector2(2, 7), Vector2(4, 3)), Color("#593e3a"))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if is_boss:
        draw_rect(Rect2(Vector2(-16, -18), Vector2(32, 4)), Color("#211b2b"))
        var health_ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
        draw_rect(Rect2(Vector2(-15, -17), Vector2(30.0 * health_ratio, 2)), Color("#c77be0"))
