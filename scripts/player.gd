extends CharacterBody2D

var game: Variant
var move_speed := 92.0
var max_health := 60
var health := 60
var facing := Vector2.RIGHT
var attack_cooldown := 0.0
var invulnerability := 0.0
var touch_direction := Vector2.ZERO
var touch_id := -1
var touch_start := Vector2.ZERO

func _ready() -> void:
    var camera := Camera2D.new()
    camera.rotation = deg_to_rad(45.0)
    camera.zoom = Vector2(1.0, 0.72)
    camera.position_smoothing_enabled = true
    camera.position_smoothing_speed = 8.0
    add_child(camera)
    camera.make_current()

func _physics_process(delta: float) -> void:
    if not game.game_started or game.game_paused:
        velocity = Vector2.ZERO
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    invulnerability = maxf(0.0, invulnerability - delta)
    var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if touch_direction.length() > 0.1:
        direction = touch_direction
    # Camera is rotated 45 degrees for a true elevated 2.5D/isometric presentation.
    # Rotate input back into world space so screen-relative controls remain intuitive.
    direction = direction.rotated(PI / 4.0)
    if direction.length() > 0.1:
        facing = direction.normalized()
    velocity = direction * move_speed
    move_and_slide()
    queue_redraw()
    if Input.is_action_just_pressed("attack"):
        do_attack()
    if Input.is_action_just_pressed("interact"):
        game.return_to_camp()

func do_attack() -> void:
    if attack_cooldown > 0.0 or game.phase != 1:
        return
    attack_cooldown = 0.42
    game.audio_manager.play_sfx("attack")
    for enemy: Node2D in game.enemies.duplicate():
        if not is_instance_valid(enemy):
            continue
        var offset: Vector2 = enemy.global_position - global_position
        if offset.length() <= 46.0 and facing.dot(offset.normalized()) > 0.05:
            enemy.take_damage(26 + (game.weapon_level - 1) * 7 + game.run_damage_bonus)

func take_damage(amount: int) -> void:
    if invulnerability > 0.0:
        return
    health -= amount
    invulnerability = 0.7
    game.audio_manager.play_sfx("hit")
    game.notice = "You took %d damage." % amount
    game.notice_time = 1.0

func _draw() -> void:
    var coat := Color("#d9c6a0")
    if invulnerability > 0.0 and int(Time.get_ticks_msec() / 100) % 2 == 0:
        coat = Color("#fff4d8")
    # Ground shadow and boot silhouettes establish height above the paving.
    draw_colored_polygon(PackedVector2Array([Vector2(-13, 8), Vector2(0, 3), Vector2(14, 8), Vector2(0, 13)]), Color(0.015, 0.035, 0.045, 0.62))
    draw_colored_polygon(PackedVector2Array([Vector2(-8, 3), Vector2(-3, 4), Vector2(-4, 12), Vector2(-10, 11)]), Color("#26323a"))
    draw_colored_polygon(PackedVector2Array([Vector2(3, 4), Vector2(8, 3), Vector2(10, 11), Vector2(4, 12)]), Color("#26323a"))
    # Long tailored coat, split tails and brass piping.
    draw_colored_polygon(PackedVector2Array([Vector2(-8, -5), Vector2(-5, -12), Vector2(5, -12), Vector2(9, -5), Vector2(7, 8), Vector2(2, 12), Vector2(0, 5), Vector2(-3, 12), Vector2(-8, 7)]), coat)
    draw_colored_polygon(PackedVector2Array([Vector2(-8, -5), Vector2(-5, -11), Vector2(-1, -9), Vector2(-3, 8), Vector2(-8, 7)]), Color("#7d3f3e"))
    draw_colored_polygon(PackedVector2Array([Vector2(1, -9), Vector2(5, -11), Vector2(9, -5), Vector2(7, 8), Vector2(2, 12)]), Color("#a17b4b"))
    draw_line(Vector2(0, -8), Vector2(1, 8), Color("#d7b36c"), 1.4)
    draw_circle(Vector2(2, -2), 1.3, Color("#f2d28d"))
    # Head, swept-back cap and respirator lens.
    draw_colored_polygon(PackedVector2Array([Vector2(-5, -13), Vector2(-4, -19), Vector2(2, -21), Vector2(6, -16), Vector2(5, -10), Vector2(-2, -9)]), Color("#b98262"))
    draw_colored_polygon(PackedVector2Array([Vector2(-6, -17), Vector2(-4, -22), Vector2(4, -22), Vector2(7, -18), Vector2(1, -17)]), Color("#273c43"))
    draw_line(Vector2(-4, -17), Vector2(5, -17), Color("#c49a58"), 1.5)
    draw_circle(Vector2(3, -14), 1.5, Color("#8bd2c5"))
    # Brass lantern and weapon are offset toward the facing direction.
    draw_set_transform(Vector2(0, -2), facing.angle(), Vector2.ONE)
    draw_colored_polygon(PackedVector2Array([Vector2(7, -3), Vector2(12, -5), Vector2(14, 0), Vector2(10, 4), Vector2(7, 1)]), Color("#9b7548"))
    draw_line(Vector2(11, -2), Vector2(22, -2), Color("#d9bd7b"), 2.0)
    draw_line(Vector2(14, -4), Vector2(23, -4), Color("#f0d59a"), 1.0)
    draw_circle(Vector2(10, 0), 2.0, Color("#82d8d0"))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
