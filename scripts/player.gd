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
    var suit := Color("#e0d2ae")
    if invulnerability > 0.0 and int(Time.get_ticks_msec() / 100) % 2 == 0:
        suit = Color("#ffffff")
    draw_rect(Rect2(Vector2(-8, 7), Vector2(16, 4)), Color(0.02, 0.06, 0.09, 0.7))
    # Riftbound pathfinder: tailored coat, brass harness and Rift lantern.
    draw_rect(Rect2(Vector2(-7, 3), Vector2(5, 7)), Color("#293943"))
    draw_rect(Rect2(Vector2(2, 3), Vector2(5, 7)), Color("#293943"))
    draw_rect(Rect2(Vector2(-8, -3), Vector2(16, 10)), suit)
    draw_rect(Rect2(Vector2(-6, -1), Vector2(12, 3)), Color("#b88a4d"))
    draw_rect(Rect2(Vector2(-5, -12), Vector2(10, 10)), Color("#bd8d68"))
    draw_rect(Rect2(Vector2(-7, -14), Vector2(14, 5)), Color("#8f7148"))
    draw_rect(Rect2(Vector2(-5, -11), Vector2(10, 7)), Color("#344b52"))
    draw_rect(Rect2(Vector2(-3, -9), Vector2(6, 3)), Color("#b5e4d4"))
    draw_rect(Rect2(Vector2(-9, -3), Vector2(18, 3)), Color("#a65d4f"))
    draw_rect(Rect2(Vector2(-9, -5), Vector2(3, 6)), Color("#b88a4d"))
    draw_rect(Rect2(Vector2(6, -5), Vector2(3, 6)), Color("#b88a4d"))
    draw_rect(Rect2(Vector2(-8, 4), Vector2(16, 3)), Color("#a65d4f"))
    draw_set_transform(Vector2(0, -1), facing.angle(), Vector2.ONE)
    draw_rect(Rect2(Vector2(4, -2), Vector2(12, 4)), Color("#c99a58"))
    draw_rect(Rect2(Vector2(13, -1), Vector2(8, 2)), Color("#e5c17c"))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
