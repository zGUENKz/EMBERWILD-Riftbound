extends CharacterBody3D
## Lightweight 3D Splicer/Watcher proxy for the vertical-slice combat test.

var game: Variant
var target: CharacterBody3D
var health := 48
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
var body_material: StandardMaterial3D
var body_visual: MeshInstance3D
var last_damage_feedback: Label3D
var damage_feedback_burst_time := 0.0
var damage_feedback_index := 0
var spawn_locked := false
var elite_pattern_index := 0
const MINIBOSS_ATTACK_PATTERNS := ["elite_sweep", "elite_charge", "elite_slam"]
const BOSS_ATTACK_PATTERNS := ["elite_slam", "elite_charge", "elite_sweep", "elite_volley"]

static func damage_feedback_text(amount: int) -> String:
    return "-%d" % maxi(0, amount)
var base_body_color := Color('#76504a')

func _ready() -> void:
    if is_boss:
        _build_boss()
        if not firearm_id.is_empty():
            _add_box("Warden firearm receiver", Vector3(0.9, 1.62, -0.42), Vector3(0.28, 0.34, 0.9), Color("#b58b53"), 0.35)
            _add_box("Warden firearm barrel", Vector3(0.9, 1.62, -0.92), Vector3(0.12, 0.12, 0.55), Color("#293a42"), 0.25)
        elif not vigor_id.is_empty():
            _add_sphere("Warden Vigor focus", Vector3(0.92, 1.55, -0.48), 0.24, Color("#b47be4"), 0.0, true)
    else:
        _build_regular()
        if is_miniboss:
            _build_miniboss_details()
        elif is_ranged:
            _add_box("Ranged weapon stock", Vector3(0.46, 1.0, -0.1), Vector3(0.8, 0.18, 0.22), Color("#b58b53"), 0.45)
    _build_attack_telegraph()

func _exit_tree() -> void:
    if is_instance_valid(melee_threat_indicator):
        melee_threat_indicator.queue_free()

func _build_regular() -> void:
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.42
    capsule.height = 1.6
    collider.shape = capsule
    collider.position.y = 0.8
    add_child(collider)

    var archetype_colors := {
        "cloudreach_guard": Color("#76504a"),
        "cloudreach_marksman": Color("#596b72"),
        "cinder_champion": Color("#8b4e3b"),
        "gilded_enforcer": Color("#8a704d"),
        "gilded_gunhand": Color("#566a70"),
        "undertow_raider": Color("#3e6970"),
        "undertow_harpooner": Color("#466d78"),
        "riftbound_stalker": Color("#594565"),
        "riftbound_marksman": Color("#4a506d"),
        "rift_warden": Color("#493654")
    }
    base_body_color = archetype_colors.get(archetype_id, Color("#76504a"))
    body_material = _material(base_body_color)
    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.42
    body_mesh.height = 1.35
    body.mesh = body_mesh
    body.material_override = body_material
    body.position.y = 0.82
    body_visual = body
    add_child(body)
    _add_sphere("Mask", Vector3(0, 1.62, 0), 0.25, Color("#293a42"), 0.45)
    var lens_color := Color("#e2ae62") if stage_index == 0 else (Color("#79c5c9") if stage_index < 3 else Color("#c28bea"))
    _add_sphere("Amber lens", Vector3(0, 1.62, -0.22), 0.09, lens_color, 0.0, true)
    if stage_index >= 1:
        _add_box("District armor sash", Vector3(0, 1.12, -0.34), Vector3(0.72, 0.18, 0.12), base_body_color.lightened(0.28), 0.55)
    if stage_index >= 2:
        _add_box("Pressureworks shoulder guard", Vector3(0.48, 1.34, 0), Vector3(0.32, 0.52, 0.62), Color("#9b805b"), 0.62)

func _build_miniboss_details() -> void:
    base_body_color = Color("#59485f")
    body_material.albedo_color = base_body_color
    _add_box("Mini-boss left pauldron", Vector3(-0.52, 1.28, 0), Vector3(0.42, 0.48, 0.68), Color("#9c774d"), 0.48)
    _add_box("Mini-boss right pauldron", Vector3(0.52, 1.28, 0), Vector3(0.42, 0.48, 0.68), Color("#9c774d"), 0.48)
    _add_sphere("Mini-boss Rift sigil", Vector3(0, 1.05, -0.44), 0.17, Color("#bb79dc"), 0.0, true)
    _add_cone("Mini-boss crest", Vector3(0, 2.0, 0), 0.18, 0.55, Color("#d4b16c"))

func _build_boss() -> void:
    # Rift Warden: a readable armored silhouette with crown, broad shoulders,
    # exposed violet core and a monumental cleaver. No generic scaled cube.
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.68
    capsule.height = 2.65
    collider.shape = capsule
    collider.position.y = 1.3
    add_child(collider)

    base_body_color = Color("#493654")
    body_material = _material(base_body_color)
    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.68
    torso_mesh.height = 2.15
    torso.mesh = torso_mesh
    torso.material_override = body_material
    torso.position.y = 1.32
    body_visual = torso
    add_child(torso)

    _add_sphere("Warden helm", Vector3(0, 2.58, 0), 0.48, Color("#252d3a"), 0.72)
    _add_box("Left pauldron", Vector3(-0.82, 2.05, 0), Vector3(0.82, 0.62, 0.78), Color("#92704f"), 0.68)
    _add_box("Right pauldron", Vector3(0.82, 2.05, 0), Vector3(0.82, 0.62, 0.78), Color("#92704f"), 0.68)
    _add_box("Chest plate", Vector3(0, 1.62, -0.54), Vector3(0.95, 0.9, 0.22), Color("#293e4b"), 0.5)
    _add_sphere("Rift heart", Vector3(0, 1.68, -0.7), 0.25, Color("#b47be4"), 0.0, true)
    _add_box("Belt", Vector3(0, 0.72, -0.03), Vector3(1.0, 0.25, 0.8), Color("#b58b53"), 0.45)
    _add_box("Left greave", Vector3(-0.36, 0.28, 0), Vector3(0.42, 0.62, 0.55), Color("#303a48"), 0.7)
    _add_box("Right greave", Vector3(0.36, 0.28, 0), Vector3(0.42, 0.62, 0.55), Color("#303a48"), 0.7)
    _add_cone("Crown left", Vector3(-0.31, 3.12, 0), 0.22, 0.9, Color("#bd965c"))
    _add_cone("Crown right", Vector3(0.31, 3.12, 0), 0.22, 0.9, Color("#bd965c"))
    _add_box("Warden cleaver haft", Vector3(1.28, 1.28, -0.12), Vector3(0.18, 2.0, 0.18), Color("#67483d"), 0.8)
    _add_box("Warden cleaver blade", Vector3(1.28, 2.28, -0.12), Vector3(0.85, 0.85, 0.24), Color("#9c80b8"), 0.35)
    _add_sphere("Eye left", Vector3(-0.18, 2.63, -0.43), 0.075, Color("#e9a85f"), 0.0, true)
    _add_sphere("Eye right", Vector3(0.18, 2.63, -0.43), 0.075, Color("#e9a85f"), 0.0, true)

func _add_box(node_name: String, at: Vector3, dimensions: Vector3, tint: Color, roughness: float) -> void:
    var part := MeshInstance3D.new()
    part.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    part.mesh = mesh
    part.material_override = _material(tint, roughness)
    part.position = at
    add_child(part)

func _add_sphere(node_name: String, at: Vector3, radius: float, tint: Color, metallic: float, glow: bool = false) -> void:
    var part := MeshInstance3D.new()
    part.name = node_name
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    part.mesh = mesh
    var material := _material(tint, 0.35)
    material.metallic = metallic
    if glow:
        material.emission_enabled = true
        material.emission = tint
        material.emission_energy_multiplier = 1.8
    part.material_override = material
    part.position = at
    add_child(part)

func _add_cone(node_name: String, at: Vector3, radius: float, height: float, tint: Color) -> void:
    var part := MeshInstance3D.new()
    part.name = node_name
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.015
    mesh.bottom_radius = radius
    mesh.height = height
    part.mesh = mesh
    part.material_override = _material(tint, 0.4)
    part.position = at
    part.rotation.z = -0.18 if at.x < 0 else 0.18
    add_child(part)

func _material(tint: Color, roughness: float = 0.8) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = roughness
    return material

func _physics_process(delta: float) -> void:
    if spawn_locked:
        return
    if not is_instance_valid(game) or not is_instance_valid(target):
        queue_free()
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    flash_time = maxf(0.0, flash_time - delta)
    hit_reaction_time = maxf(0.0, hit_reaction_time - delta)
    damage_feedback_burst_time = maxf(0.0, damage_feedback_burst_time - delta)
    if damage_feedback_burst_time <= 0.0:
        damage_feedback_index = 0
    if is_instance_valid(body_visual):
        var reaction_progress := hit_reaction_time / 0.12
        var reaction_pulse := sin(reaction_progress * PI) if reaction_progress > 0.0 else 0.0
        body_visual.scale = Vector3(1.0 + reaction_pulse * 0.10, 1.0 - reaction_pulse * 0.055, 1.0 + reaction_pulse * 0.10)
    if (is_miniboss or is_boss) and vigor_cast_pending:
        vigor_cast_windup = maxf(0.0, vigor_cast_windup - delta)
        if vigor_cast_windup <= 0.0:
            vigor_cast_pending = false
            if game.has_method("miniboss_vigor_attack"):
                game.call("miniboss_vigor_attack", vigor_id, global_position, is_boss)
            attack_cooldown = 5.2 if is_boss else 4.8
    if is_instance_valid(body_material):
        body_material.albedo_color = Color("#f1e7cf") if flash_time > 0.0 else base_body_color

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
            if not vigor_id.is_empty() and elite_pattern_index > 0 and elite_pattern_index % vigor_interval == vigor_interval - 1:
                vigor_cast_pending = true
                vigor_cast_windup = 0.9 if is_boss else 0.72
                if game.has_method("miniboss_vigor_telegraph"):
                    game.call("miniboss_vigor_telegraph", vigor_id, is_boss)
                elite_pattern_index += 1
            else:
                var pattern := str(patterns[elite_pattern_index % patterns.size()])
                var windup := 0.9 if pattern == "elite_slam" else (0.82 if pattern == "elite_charge" else (0.72 if pattern == "elite_volley" else 0.58))
                _begin_attack_windup(pattern, windup, offset)
                if game.has_method("elite_attack_telegraph"):
                    game.call("elite_attack_telegraph", pattern, is_boss)
                elite_pattern_index += 1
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

func _resolve_pending_attack() -> void:
    var attack_kind := pending_attack_kind
    pending_attack_kind = ""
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
    health -= amount
    flash_time = 0.14
    hit_reaction_time = 0.12
    _spawn_damage_feedback(amount)
    if health <= 0:
        game.enemy_defeated(self)
        queue_free()
