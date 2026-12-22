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
    var scale_factor := 1.0 if not is_boss else 1.75
    draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale_factor, scale_factor))
    draw_colored_polygon(PackedVector2Array([Vector2(-13, 7), Vector2(0, 2), Vector2(14, 7), Vector2(0, 13)]), Color(0.01, 0.025, 0.035, 0.65))
    var flash := flash_time > 0.0
    if archetype == 0:
        # Splicer: scavenged diving suit, riveted shoulder plates and hooked hands.
        var body := Color("#f1e7cf") if flash else Color("#76504a")
        draw_colored_polygon(PackedVector2Array([Vector2(-9, -8), Vector2(-6, -15), Vector2(6, -15), Vector2(10, -7), Vector2(8, 8), Vector2(-8, 8)]), body)
        draw_colored_polygon(PackedVector2Array([Vector2(-8, -13), Vector2(-6, -20), Vector2(5, -20), Vector2(8, -13)]), Color("#263a42"))
        draw_rect(Rect2(-5, -18, 10, 4), Color("#c28f50"))
        draw_circle(Vector2(-3, -12), 2.0, Color("#f0c77b"))
        draw_circle(Vector2(4, -12), 2.0, Color("#f0c77b"))
        draw_line(Vector2(-8, -3), Vector2(-14, 4), Color("#b47d52"), 3.0)
        draw_line(Vector2(8, -3), Vector2(14, 4), Color("#b47d52"), 3.0)
        draw_line(Vector2(-5, 7), Vector2(-8, 13), Color("#26333b"), 4.0)
        draw_line(Vector2(5, 7), Vector2(8, 13), Color("#26333b"), 4.0)
    elif archetype == 1:
        # Watcher: brass security automaton with a single luminous lens.
        draw_colored_polygon(PackedVector2Array([Vector2(-11, -6), Vector2(-7, -14), Vector2(7, -14), Vector2(11, -6), Vector2(8, 8), Vector2(-8, 8)]), Color("#d9b36c") if flash else Color("#53686a"))
        draw_colored_polygon(PackedVector2Array([Vector2(-8, -15), Vector2(-6, -21), Vector2(6, -21), Vector2(8, -15)]), Color("#283b43"))
        draw_rect(Rect2(-7, -12, 14, 3), Color("#a47b43"))
        draw_circle(Vector2(0, -7), 4.0, Color("#f5d18a") if flash else Color("#e1a85c"))
        draw_circle(Vector2(0, -7), 1.8, Color("#fff1c2"))
        draw_line(Vector2(-10, -2), Vector2(-15, 7), Color("#9e7948"), 3.0)
        draw_line(Vector2(10, -2), Vector2(15, 7), Color("#9e7948"), 3.0)
        draw_line(Vector2(-5, 8), Vector2(-7, 14), Color("#283b43"), 4.0)
        draw_line(Vector2(5, 8), Vector2(7, 14), Color("#283b43"), 4.0)
    else:
        # Rift wraith: broken silhouette suspended above a violet ground shadow.
        draw_colored_polygon(PackedVector2Array([Vector2(-10, 6), Vector2(-13, -5), Vector2(-7, -15), Vector2(0, -20), Vector2(8, -14), Vector2(12, -4), Vector2(8, 7), Vector2(0, 3)]), Color("#f3e8dc") if flash else Color("#694b83"))
        draw_colored_polygon(PackedVector2Array([Vector2(-7, -10), Vector2(-4, -17), Vector2(3, -18), Vector2(8, -10), Vector2(3, -6), Vector2(-5, -6)]), Color("#272638"))
        draw_circle(Vector2(-3, -11), 2.0, Color("#c5a4ef"))
        draw_circle(Vector2(4, -11), 2.0, Color("#c5a4ef"))
        draw_line(Vector2(-8, 3), Vector2(-13, 11), Color("#9d71c3"), 2.0)
        draw_line(Vector2(8, 3), Vector2(13, 11), Color("#9d71c3"), 2.0)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if is_boss:
        draw_colored_polygon(PackedVector2Array([Vector2(-17, -19), Vector2(-12, -30), Vector2(0, -36), Vector2(12, -30), Vector2(17, -19), Vector2(12, -13), Vector2(-12, -13)]), Color("#f2e6d0") if flash else Color("#49334f"))
        draw_arc(Vector2.ZERO, 23.0, PI, TAU, 24, Color("#bd8ee1"), 2.0)
        draw_rect(Rect2(Vector2(-20, -43), Vector2(40, 4)), Color("#211b2b"))
        var health_ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
        draw_rect(Rect2(Vector2(-19, -42), Vector2(38.0 * health_ratio, 2)), Color("#c77be0"))
