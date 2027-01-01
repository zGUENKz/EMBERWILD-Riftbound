extends CharacterBody3D
## 3D combat body for hostiles; the visual is an 8-direction sprite actor.

const SpriteActor = preload("res://scripts/sprite_actor.gd")
const SpriteFx = preload("res://scripts/sprite_fx.gd")
const Vfx = preload("res://scripts/vfx.gd")
const AttackZone = preload("res://scripts/attack_zone.gd")
## District rosters, indexed by stage. Looks are cosmetic only: behaviour is set
## by the role. Guard, gunner and a few others are shared between districts.
const FRONTLINE_LOOKS := [
    ["sky_porter", "guard", "scav", "sky_porter"],
    ["valet", "guard", "rifted", "valet"],
    ["diver", "crawler", "guard", "diver"],
    ["stalker", "rifted", "crawler", "stalker"]]
const RANGED_LOOKS := [["cherub", "gunner"], ["auctioneer", "gunner"], ["angler", "radio"], ["acolyte", "radio"]]
const MINIBOSS_LOOKS := ["foreman", "appraiser", "dredger", "twin"]
const BOSS_LOOKS := ["warden", "magnate", "tidebell", "threshold"]
const MINIBOSS_NAMES := ["ROAMING FOREMAN", "THE APPRAISER", "THE DREDGE HAND", "THE FRACTURED TWIN"]
const BOSS_NAMES := ["RIFT WARDEN", "THE GILDED MAGNATE", "THE TIDE BELL", "THE THRESHOLD"]

var game: Variant
var target: CharacterBody3D
var health := 48
## Highest health seen, for the guardian bar.
var peak_health := 0
var is_boss := false
var is_miniboss := false
var is_ranged := false
var encounter_role_id := "frontline"
var firearm_id := ""
var archetype_id := "cloudreach_guard"
var stage_index := 0
var vigor_id := ""
var ranged_attack_damage := 7
var enemy_damage_scale := 1.0
var stun_time := 0.0
var burn_time := 0.0
var burn_tick := 0.0
var possessed_time := 0.0
var move_speed := 2.25
var attack_cooldown := 0.0
var vigor_cast_windup := 0.0
var vigor_cast_pending := false
var attack_windup := 0.0
var pending_attack_kind := ""
var pending_attack_direction := Vector3.ZERO
var attack_telegraph: MeshInstance3D
var attack_telegraph_material: StandardMaterial3D
var melee_threat_indicator: MeshInstance3D
var melee_threat_material: StandardMaterial3D
var flash_time := 0.0
var hit_reaction_time := 0.0
var body_visual: Sprite3D
var sprite_name := "guard"
var sprite_scale := 1.0
var look_variant := 0
var status_fx := {}
var attack_zone: MeshInstance3D
var last_damage_feedback: Label3D
var damage_feedback_burst_time := 0.0
var damage_feedback_index := 0
var spawn_locked := false
var elite_pattern_index := 0
var elite_moves_since_vigor := 0
var melee_stun_immunity := 0.0
var home_position := Vector3.ZERO
var home_recorded := false
const MINIBOSS_ATTACK_PATTERNS := ["elite_sweep", "elite_charge", "elite_slam"]
const BOSS_ATTACK_PATTERNS := ["elite_slam", "elite_charge", "elite_sweep", "elite_volley"]

static func damage_feedback_text(amount: int) -> String:
    return "-%d" % maxi(0, amount)

func _ready() -> void:
    if is_boss:
        _build_boss()
    else:
        _build_regular()
    _build_shadow(1.1 if is_boss else 0.55)
    _build_sprite()
    _build_attack_telegraph()

## Every sprite sheet (body and effects) a district can spawn.
static func district_sheets(district: int) -> Array:
    var i := clampi(district, 0, BOSS_LOOKS.size() - 1)
    var sheets := []
    for look in FRONTLINE_LOOKS[i] + RANGED_LOOKS[i] + [MINIBOSS_LOOKS[i], BOSS_LOOKS[i]]:
        if not sheets.has(look):
            sheets.append(look)
            sheets.append(look + "_fx")
    return sheets

func display_name() -> String:
    var names: Array = BOSS_NAMES if is_boss else MINIBOSS_NAMES
    return names[clampi(stage_index, 0, names.size() - 1)]

func _build_sprite() -> void:
    var district := clampi(stage_index, 0, BOSS_LOOKS.size() - 1)
    if is_boss:
        sprite_name = BOSS_LOOKS[district]
    elif is_miniboss:
        sprite_name = MINIBOSS_LOOKS[district]
        sprite_scale = 0.74
    else:
        var looks: Array = RANGED_LOOKS[district] if is_ranged else FRONTLINE_LOOKS[district]
        sprite_name = looks[look_variant % looks.size()]
    var actor: Sprite3D = SpriteActor.new()
    actor.setup(sprite_name, sprite_scale)
    body_visual = actor
    add_child(actor)

func _build_shadow(radius: float) -> void:
    var shadow := MeshInstance3D.new()
    shadow.name = "ContactShadow"
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = 0.02
    shadow.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.03, 0.05, 0.08, 0.45)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    shadow.material_override = material
    shadow.position.y = 0.02
    add_child(shadow)

func _exit_tree() -> void:
    if is_instance_valid(melee_threat_indicator):
        melee_threat_indicator.queue_free()

func _build_regular() -> void:
    _build_collider(0.42, 1.6)

func _build_boss() -> void:
    _build_collider(0.68, 2.65)

func _build_collider(radius: float, height: float) -> void:
    var collider := CollisionShape3D.new()
    collider.name = "CollisionShape3D"
    var capsule := CapsuleShape3D.new()
    capsule.radius = radius
    capsule.height = height
    collider.shape = capsule
    collider.position.y = height * 0.5
    add_child(collider)

func _keep_out_of_sanctuary() -> void:
    if is_instance_valid(game) and game.has_method("outside_sanctuary"):
        global_position = game.call("outside_sanctuary", global_position)

func _physics_process(delta: float) -> void:
    if spawn_locked:
        return
    if not is_instance_valid(game) or not is_instance_valid(target):
        queue_free()
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    melee_stun_immunity = maxf(0.0, melee_stun_immunity - delta)
    if not home_recorded:
        home_recorded = true
        home_position = global_position
    elif global_position.y < -6.0:
        # Return rather than kill, so a Guardian's rewards can never be lost.
        global_position = home_position + Vector3(0, 0.3, 0)
        velocity = Vector3.ZERO
    _keep_out_of_sanctuary()
    flash_time = maxf(0.0, flash_time - delta)
    hit_reaction_time = maxf(0.0, hit_reaction_time - delta)
    damage_feedback_burst_time = maxf(0.0, damage_feedback_burst_time - delta)
    if damage_feedback_burst_time <= 0.0:
        damage_feedback_index = 0
    _update_sprite_tint()
    _update_status_fx()
    _update_attack_zone()
    if (is_miniboss or is_boss) and vigor_cast_pending:
        vigor_cast_windup = maxf(0.0, vigor_cast_windup - delta)
        if vigor_cast_windup <= 0.0:
            vigor_cast_pending = false
            if game.has_method("miniboss_vigor_attack"):
                game.call("miniboss_vigor_attack", vigor_id, global_position, is_boss)
            attack_cooldown = 5.2 if is_boss else 4.8
    if burn_time > 0.0:
        burn_time = maxf(0.0, burn_time - delta)
        burn_tick -= delta
        if burn_tick <= 0.0:
            take_damage(4)
            burn_tick = 0.85
            if health <= 0:
                return

    if stun_time > 0.0:
        stun_time = maxf(0.0, stun_time - delta)
        velocity.x = 0.0
        velocity.z = 0.0
        velocity.y -= 18.0 * delta
        move_and_slide()
        return

    if possessed_time > 0.0 and not is_boss and not is_miniboss:
        possessed_time = maxf(0.0, possessed_time - delta)
        var rival := _find_nearest_rival()
        if is_instance_valid(rival):
            var rival_offset := rival.global_position - global_position
            rival_offset.y = 0.0
            var rival_distance := rival_offset.length()
            if is_ranged:
                # Possessed ranged archetypes preserve their normal spacing and firing style.
                if rival_distance > 9.0:
                    _hide_attack_telegraph()
                    var approach := rival_offset.normalized()
                    velocity.x = approach.x * move_speed
                    velocity.z = approach.z * move_speed
                elif rival_distance < 5.0:
                    _hide_attack_telegraph()
                    var retreat := -rival_offset.normalized()
                    velocity.x = retreat.x * move_speed * 0.75
                    velocity.z = retreat.z * move_speed * 0.75
                else:
                    velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 4.0)
                    velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 4.0)
                    if attack_cooldown <= 0.0 and attack_windup <= 0.0:
                        _begin_attack_windup("possessed_ranged", 0.48, rival_offset)
                rotation.y = atan2(rival_offset.x, rival_offset.z)
                if attack_windup > 0.0:
                    attack_windup = maxf(0.0, attack_windup - delta)
                    _update_attack_telegraph()
                    if attack_windup <= 0.0:
                        _resolve_pending_attack()
            else:
                if rival_distance > 1.55:
                    var possessed_direction := rival_offset.normalized()
                    velocity.x = possessed_direction.x * move_speed * 1.1
                    velocity.z = possessed_direction.z * move_speed * 1.1
                    rotation.y = atan2(possessed_direction.x, possessed_direction.z)
                else:
                    velocity.x = 0.0
                    velocity.z = 0.0
                    if attack_cooldown <= 0.0:
                        rival.call("take_damage", int(round(10.0 * enemy_damage_scale)))
                        attack_cooldown = 1.2
        else:
            velocity.x = 0.0
            velocity.z = 0.0
            _hide_attack_telegraph()
        if possessed_time <= 0.0:
            # Do not let a possessed attack wind-up fire after control has ended.
            _hide_attack_telegraph()
        velocity.y -= 18.0 * delta
        move_and_slide()
        return

    var offset := target.global_position - global_position
    offset.y = 0.0
    var distance := offset.length()
    if is_miniboss or is_boss:
        _process_elite_combat(delta, offset, distance)
    elif is_ranged:
        if distance > 9.0:
            _hide_attack_telegraph()
            var approach := offset.normalized()
            velocity.x = approach.x * move_speed
            velocity.z = approach.z * move_speed
        elif distance < 5.0:
            _hide_attack_telegraph()
            var retreat := -offset.normalized()
            velocity.x = retreat.x * move_speed * 0.75
            velocity.z = retreat.z * move_speed * 0.75
        else:
            velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 4.0)
            velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 4.0)
            if attack_cooldown <= 0.0 and attack_windup <= 0.0:
                _begin_attack_windup("ranged", 0.48, offset)
        if distance > 0.1:
            rotation.y = atan2(offset.x, offset.z)
    elif distance > 1.35:
        var direction := offset.normalized()
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
        rotation.y = atan2(direction.x, direction.z)
        _hide_attack_telegraph()
    else:
        velocity.x = 0.0
        velocity.z = 0.0
        if attack_cooldown <= 0.0 and attack_windup <= 0.0:
            _begin_attack_windup("melee", 0.42, offset)
    if attack_windup > 0.0:
        attack_windup = maxf(0.0, attack_windup - delta)
        _update_attack_telegraph()
        if attack_windup <= 0.0:
            _resolve_pending_attack()
    velocity.y -= 18.0 * delta
    move_and_slide()

func _update_status_fx() -> void:
    var head := 2.9 if is_boss else (2.3 if is_miniboss else 1.9)
    _set_status("burn", burn_time > 0.0, "status_burn", 1.3, Vector3(0, 0.9, 0))
    _set_status("stun", stun_time > 0.0, "status_stun", 1.3, Vector3(0, head, 0))
    _set_status("possess", possessed_time > 0.0, "status_possess", 1.2, Vector3(0, head + 0.2, 0))

func _set_status(key: String, active: bool, fx_name: String, width: float, offset: Vector3) -> void:
    var existing: Variant = status_fx.get(key)
    if active and not is_instance_valid(existing) and is_inside_tree():
        var fx: Sprite3D = Vfx.make(fx_name, width, false)
        fx.top_level = true
        fx.seconds = 0.7
        add_child(fx)
        fx.attach(self, offset)
        status_fx[key] = fx
    elif not active and is_instance_valid(existing):
        existing.queue_free()
        status_fx.erase(key)

func _show_attack_zone(pattern: String, seconds: float) -> void:
    _clear_attack_zone()
    var shape: Mesh = AttackZone.build(pattern, is_boss)
    if shape == null or not is_inside_tree():
        return
    attack_zone = AttackZone.new()
    attack_zone.setup(shape, seconds)
    add_child(attack_zone)
    _update_attack_zone()

## The zone stays on the committed direction while the attacker keeps turning.
func _update_attack_zone() -> void:
    if not is_instance_valid(attack_zone):
        return
    if attack_windup <= 0.0 or not pending_attack_kind.begins_with("elite_"):
        _clear_attack_zone()
        return
    attack_zone.global_position = global_position + Vector3(0, 0.06, 0)
    attack_zone.global_rotation = Vector3(0, atan2(pending_attack_direction.x, pending_attack_direction.z), 0)

func _clear_attack_zone() -> void:
    if is_instance_valid(attack_zone):
        attack_zone.queue_free()
    attack_zone = null

func _update_sprite_tint() -> void:
    if not is_instance_valid(body_visual):
        return
    var tint := Color.WHITE
    if flash_time > 0.0:
        tint = Color(2.6, 2.4, 2.1)
    elif possessed_time > 0.0:
        tint = Color(0.75, 1.25, 0.8)
    elif burn_time > 0.0:
        tint = Color(1.35, 0.85, 0.65)
    elif stun_time > 0.0:
        tint = Color(0.75, 0.9, 1.4)
    body_visual.modulate = tint

func _animate(anim_name: String, seconds: float, hold: bool = false, from: int = 0, to: int = -1) -> void:
    if is_instance_valid(body_visual):
        body_visual.call("play", anim_name, seconds, hold, from, to)

func _process_elite_combat(delta: float, offset: Vector3, distance: float) -> void:
    var preferred_range := 5.6 if is_boss else 4.8
    if distance > preferred_range + 2.4:
        var approach := offset.normalized()
        velocity.x = approach.x * move_speed
        velocity.z = approach.z * move_speed
    elif distance < 2.0:
        var retreat := -offset.normalized()
        velocity.x = retreat.x * move_speed * 0.45
        velocity.z = retreat.z * move_speed * 0.45
    else:
        velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 4.5)
        velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 4.5)
        if attack_cooldown <= 0.0 and attack_windup <= 0.0 and not vigor_cast_pending:
            var patterns: Array = BOSS_ATTACK_PATTERNS if is_boss else MINIBOSS_ATTACK_PATTERNS
            var vigor_interval := 4 if is_boss else 3
            if not vigor_id.is_empty() and elite_moves_since_vigor >= vigor_interval - 1:
                elite_moves_since_vigor = 0
                vigor_cast_pending = true
                vigor_cast_windup = 0.9 if is_boss else 0.72
                if game.has_method("miniboss_vigor_telegraph"):
                    game.call("miniboss_vigor_telegraph", vigor_id, is_boss)
            else:
                var pattern := str(patterns[elite_pattern_index % patterns.size()])
                var windup := 0.9 if pattern == "elite_slam" else (0.82 if pattern == "elite_charge" else (0.72 if pattern == "elite_volley" else 0.58))
                _begin_attack_windup(pattern, windup, offset)
                if game.has_method("elite_attack_telegraph"):
                    game.call("elite_attack_telegraph", pattern, is_boss)
                elite_pattern_index += 1
                elite_moves_since_vigor += 1
    if distance > 0.1:
        rotation.y = atan2(offset.x, offset.z)

func _build_attack_telegraph() -> void:
    var marker_material := StandardMaterial3D.new()
    marker_material.albedo_color = Color(1.0, 0.58, 0.20, 0.48)
    marker_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    marker_material.emission_enabled = true
    marker_material.emission = Color("#ff9a42")
    marker_material.emission_energy_multiplier = 1.15
    marker_material.no_depth_test = true
    attack_telegraph_material = marker_material
    if is_ranged and not is_miniboss and not is_boss:
        attack_telegraph = MeshInstance3D.new()
        attack_telegraph.name = "AttackTelegraph"
        var line_mesh := BoxMesh.new()
        line_mesh.size = Vector3(0.18, 0.035, 1.0)
        attack_telegraph.mesh = line_mesh
        attack_telegraph.material_override = marker_material
        attack_telegraph.visible = false
        add_child(attack_telegraph)
        attack_telegraph.position.y = 0.055
    else:
        # Melee warnings are displayed above the player's character, not under the attacker.
        _build_melee_threat_indicator()

func _build_melee_threat_indicator() -> void:
    if not is_instance_valid(target):
        return
    var indicator_root := target.get_node_or_null("MeleeThreatIndicators") as Node3D
    if indicator_root == null:
        indicator_root = Node3D.new()
        indicator_root.name = "MeleeThreatIndicators"
        target.add_child(indicator_root)
    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    var vertices := PackedVector3Array([
        Vector3(0.0, 0.0, 0.42),
        Vector3(-0.24, 0.0, -0.22),
        Vector3(0.24, 0.0, -0.22)
    ])
    arrays[Mesh.ARRAY_VERTEX] = vertices
    var arrow_mesh := ArrayMesh.new()
    arrow_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    melee_threat_indicator = MeshInstance3D.new()
    melee_threat_indicator.name = "ThreatFrom_%s" % str(get_instance_id())
    melee_threat_indicator.mesh = arrow_mesh
    melee_threat_material = StandardMaterial3D.new()
    melee_threat_material.albedo_color = Color(1.0, 0.24, 0.12, 0.95)
    melee_threat_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    melee_threat_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    melee_threat_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    melee_threat_material.no_depth_test = true
    melee_threat_material.emission_enabled = true
    melee_threat_material.emission = Color("#ff351f")
    melee_threat_material.emission_energy_multiplier = 1.8
    melee_threat_indicator.material_override = melee_threat_material
    melee_threat_indicator.visible = false
    indicator_root.add_child(melee_threat_indicator)

func _update_melee_threat_indicator() -> void:
    if not is_instance_valid(melee_threat_indicator) or not is_instance_valid(target):
        return
    melee_threat_indicator.visible = (pending_attack_kind == "melee" or pending_attack_kind.begins_with("elite_")) and attack_windup > 0.0
    if not melee_threat_indicator.visible:
        return
    var direction := target.to_local(global_position)
    direction.y = 0.0
    if direction.length_squared() < 0.001:
        direction = Vector3.FORWARD
    direction = direction.normalized()
    var threat_root := melee_threat_indicator.get_parent() as Node3D
    var active_index := 0
    for sibling in threat_root.get_children():
        if sibling == melee_threat_indicator:
            continue
        if sibling is MeshInstance3D and sibling.visible:
            active_index += 1
    var radius := 0.92 + minf(float(active_index), 2.0) * 0.22
    melee_threat_indicator.position = direction * radius + Vector3(0.0, 2.05 + minf(float(active_index), 2.0) * 0.12, 0.0)
    melee_threat_indicator.rotation.y = atan2(direction.x, direction.z)
    var pulse := 0.78 + 0.22 * sin(Time.get_ticks_msec() * 0.024)
    melee_threat_material.albedo_color.a = 0.72 + 0.23 * pulse
    melee_threat_material.emission_energy_multiplier = 1.3 + 0.8 * pulse

func _begin_attack_windup(kind: String, duration: float, direction: Vector3) -> void:
    pending_attack_kind = kind
    pending_attack_direction = direction.normalized()
    attack_windup = duration
    _animate("attack", duration, true, 0, 1)
    if kind.begins_with("elite_"):
        _show_attack_zone(kind, duration)
    if kind == "melee":
        rotation.y = atan2(direction.x, direction.z)
    _update_attack_telegraph()

func _update_attack_telegraph() -> void:
    _update_melee_threat_indicator()
    if is_instance_valid(attack_telegraph):
        attack_telegraph.visible = (pending_attack_kind == "ranged" or pending_attack_kind == "possessed_ranged") and attack_windup > 0.0
    if (pending_attack_kind == "ranged" or pending_attack_kind == "possessed_ranged") and attack_windup > 0.0 and is_instance_valid(attack_telegraph):
        var aim := target.global_position - global_position
        if pending_attack_kind == "possessed_ranged":
            var rival := _find_nearest_rival()
            if is_instance_valid(rival):
                aim = rival.global_position - global_position
        aim.y = 0.0
        if aim.length() > 0.01:
            attack_telegraph.rotation.y = 0.0
            attack_telegraph.position = Vector3(0.0, 0.055, aim.length() * 0.5)
            attack_telegraph.scale.z = aim.length()
        var pulse := 0.78 + 0.22 * sin(Time.get_ticks_msec() * 0.018)
        attack_telegraph_material.albedo_color.a = 0.35 + 0.3 * pulse

func _hide_attack_telegraph() -> void:
    if is_instance_valid(attack_telegraph):
        attack_telegraph.visible = false
    if is_instance_valid(melee_threat_indicator):
        melee_threat_indicator.visible = false
    if pending_attack_kind != "":
        pending_attack_kind = ""
        attack_windup = 0.0
        _clear_attack_zone()
        if is_instance_valid(body_visual):
            body_visual.call("revive")

func _resolve_pending_attack() -> void:
    var attack_kind := pending_attack_kind
    pending_attack_kind = ""
    _animate("attack", 0.3, false, 2, 5)
    _clear_attack_zone()
    if is_instance_valid(attack_telegraph):
        attack_telegraph.visible = false
    if is_instance_valid(melee_threat_indicator):
        melee_threat_indicator.visible = false
    if not is_instance_valid(target) or not is_instance_valid(game):
        return
    var offset := target.global_position - global_position
    offset.y = 0.0
    if attack_kind.begins_with("elite_"):
        var attack_origin := global_position
        if game.has_method("elite_attack"):
            game.call("elite_attack", attack_kind, attack_origin, pending_attack_direction, is_boss, enemy_damage_scale)
        if attack_kind == "elite_charge":
            # The charge is a real committed lunge after its readable wind-up.
            global_position += pending_attack_direction.normalized() * (4.0 if is_boss else 2.8)
        attack_cooldown = (2.15 if is_boss else 1.7) if attack_kind != "elite_volley" else 2.4
        return
    if attack_kind == "melee":
        var reach := 1.7 if not is_boss else 2.35
        if offset.length() <= reach:
            var base_damage := 8 if not is_miniboss and not is_boss else (12 if not is_boss else 18)
            game.take_player_damage(int(round(float(base_damage) * enemy_damage_scale)))
            attack_cooldown = 1.15 if not is_miniboss and not is_boss else (1.35 if not is_boss else 1.8)
        else:
            attack_cooldown = 0.35
    elif attack_kind == "ranged":
        if offset.length() <= 12.0:
            _fire_ranged_attack(offset)
        attack_cooldown = 1.85
    elif attack_kind == "possessed_ranged":
        var rival := _find_nearest_rival()
        if is_instance_valid(rival):
            var rival_offset := rival.global_position - global_position
            rival_offset.y = 0.0
            if rival_offset.length() <= 12.0:
                _fire_ranged_attack(rival_offset, true)
        attack_cooldown = 1.85

func _find_nearest_rival() -> Node3D:
    var nearest: Node3D
    var nearest_distance := 14.0
    for candidate in game.enemies:
        if candidate == self or not is_instance_valid(candidate):
            continue
        if float(candidate.get("possessed_time")) > 0.0:
            continue
        var offset: Vector3 = candidate.global_position - global_position
        offset.y = 0.0
        if offset.length() < nearest_distance:
            nearest_distance = offset.length()
            nearest = candidate
    return nearest

func apply_stun(duration: float) -> void:
    if duration <= 0.0:
        return
    stun_time = maxf(stun_time, duration)
    # Crowd control interrupts committed attacks; stale windups must not fire
    # after the stun expires.
    _hide_attack_telegraph()
    vigor_cast_pending = false
    vigor_cast_windup = 0.0

## Sky-Hook stun: short on the Guardian, and never re-applied back to back.
func apply_melee_stun(duration: float) -> void:
    if melee_stun_immunity > 0.0:
        return
    var applied := duration * (0.4 if is_boss else 1.0)
    melee_stun_immunity = applied + 2.5
    apply_stun(applied)

func apply_burning(duration: float) -> void:
    burn_time = maxf(burn_time, duration)
    burn_tick = minf(burn_tick, 0.15) if burn_tick > 0.0 else 0.15

func apply_possession(duration: float) -> bool:
    if is_boss or is_miniboss or duration <= 0.0:
        return false
    # Taking control interrupts the hostile's previous attack commitment.
    # Otherwise a frozen windup could resume and strike after possession ends.
    _hide_attack_telegraph()
    vigor_cast_pending = false
    vigor_cast_windup = 0.0
    possessed_time = maxf(possessed_time, duration)
    return true

func apply_launch(upward_speed: float) -> void:
    velocity.y = maxf(velocity.y, upward_speed)
    apply_stun(0.65)
func _fire_ranged_attack(offset: Vector3, against_enemies: bool = false) -> void:
    var projectile := Node3D.new()
    projectile.set_script(load("res://scripts/projectile_3d.gd"))
    projectile.game = game
    projectile.is_enemy_projectile = not against_enemies
    projectile.is_possessed_projectile = against_enemies
    projectile.source_enemy = self
    projectile.damage = ranged_attack_damage
    projectile.speed = 13.0
    projectile.direction = offset.normalized()
    game.add_child(projectile)
    projectile.global_position = global_position + Vector3(0, 1.0, 0) + projectile.direction * 0.65
func begin_environmental_spawn(entry_position: Vector3, reveal_position: Vector3) -> void:
    spawn_locked = true
    if is_instance_valid(body_visual):
        body_visual.visible = false
        SpriteFx.spawn_at(game if is_instance_valid(game) else get_parent(), sprite_name + "_fx", "spawn", entry_position, rotation.y, 0.62, sprite_scale, self)
    var final_scale := scale
    global_position = entry_position
    scale = final_scale * 0.08
    var collider := get_node_or_null("CollisionShape3D") as CollisionShape3D
    if collider != null:
        collider.disabled = true
    var tween: Tween = create_tween()
    tween.set_parallel(true)
    tween.tween_property(self, "global_position", reveal_position, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(self, "scale", final_scale, 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tween.chain().tween_callback(_finish_environmental_spawn)

func _finish_environmental_spawn() -> void:
    var collider := get_node_or_null("CollisionShape3D") as CollisionShape3D
    if collider != null:
        collider.disabled = false
    spawn_locked = false
    if is_instance_valid(body_visual):
        body_visual.visible = true

func _spawn_damage_feedback(amount: int) -> void:
    var feedback := Label3D.new()
    feedback.name = "DamageNumber"
    feedback.text = damage_feedback_text(amount)
    feedback.font_size = 22 if not is_miniboss and not is_boss else (30 if is_miniboss else 34)
    feedback.outline_size = 4
    feedback.outline_modulate = Color("#17232a")
    feedback.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    feedback.no_depth_test = true
    feedback.fixed_size = true
    feedback.pixel_size = 0.010
    feedback.modulate = Color("#f2d18a") if not is_boss and not is_miniboss else Color("#d7a5f0")
    if is_boss:
        feedback.modulate = Color("#ffbd83")
    var float_height := 3.45 if is_boss else (2.75 if is_miniboss else 2.05)
    var camera_right := Vector3.RIGHT
    var camera: Camera3D = game.get("camera") as Camera3D
    if is_instance_valid(camera):
        camera_right = camera.global_transform.basis.x
        camera_right.y = 0.0
        if camera_right.length_squared() > 0.001:
            camera_right = camera_right.normalized()
        else:
            camera_right = Vector3.RIGHT
    var burst_offsets := [-0.34, 0.34, -0.18, 0.18]
    var horizontal_offset: float = burst_offsets[damage_feedback_index % burst_offsets.size()]
    var vertical_offset := float(damage_feedback_index / burst_offsets.size()) * 0.16
    damage_feedback_index += 1
    damage_feedback_burst_time = 0.42
    game.add_child(feedback)
    feedback.global_position = global_position + Vector3(0, float_height + vertical_offset, 0) + camera_right * horizontal_offset
    last_damage_feedback = feedback
    var tween: Tween = game.create_tween()
    tween.set_parallel(true)
    tween.tween_property(feedback, "global_position:y", feedback.global_position.y + 0.8, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(feedback, "modulate:a", 0.0, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
    tween.chain().tween_callback(feedback.queue_free)

func take_damage(amount: int) -> void:
    if amount <= 0 or health <= 0 or not is_instance_valid(game):
        return
    peak_health = maxi(peak_health, health)
    health -= amount
    flash_time = 0.14
    hit_reaction_time = 0.12
    if is_instance_valid(body_visual) and attack_windup <= 0.0:
        _animate("hurt", 0.18)
    _spawn_damage_feedback(amount)
    if health <= 0:
        if is_inside_tree() and is_instance_valid(body_visual):
            SpriteFx.spawn_at(game, sprite_name + "_fx", "shatter", global_position, rotation.y, 1.3, sprite_scale)
        game.enemy_defeated(self)
        queue_free()
