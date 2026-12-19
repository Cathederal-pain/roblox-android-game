
extends CharacterBody3D

@export var move_speed := 8.0
@export var detection_range := 120.0
@export var attack_range := 35.0
@export var attack_damage := 10.0
@export var attack_interval := 1.0
@export var gravity := 22.0

var health := 100.0
var attack_timer := 0.0
var target: Node3D
var is_dead := false

func _ready() -> void:
    add_to_group("enemies")

func _physics_process(delta: float) -> void:
    if is_dead:
        return

    attack_timer = maxf(0.0, attack_timer - delta)

    if not is_instance_valid(target):
        target = _find_player()

    if target == null:
        _apply_gravity(delta)
        move_and_slide()
        return

    var distance := global_position.distance_to(target.global_position)

    if distance > detection_range:
        target = null
        _stop_moving(delta)
    elif _can_see_target():
        if distance > attack_range:
            _move_toward_target(delta)
        else:
            _stop_moving(delta)
            _attack()
    else:
        _move_toward_target(delta)

    _apply_gravity(delta)
    move_and_slide()

func _find_player() -> Node3D:
    var closest: Node3D = null
    var shortest := detection_range

    for candidate in get_tree().get_nodes_in_group("player"):
        if candidate is Node3D:
            var distance := global_position.distance_to(candidate.global_position)
            if distance < shortest:
                shortest = distance
                closest = candidate

    return closest

func _can_see_target() -> bool:
    if target == null:
        return false

    var from := global_position + Vector3.UP * 1.5
    var to := target.global_position + Vector3.UP * 1.2

    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [get_rid()]

    var result := get_world_3d().direct_space_state.intersect_ray(query)

    if result.is_empty():
        return false

    var hit := result.collider as Node

    while hit != null:
        if hit == target:
            return true
        hit = hit.get_parent()

    return false

func _move_toward_target(delta: float) -> void:
    var direction := target.global_position - global_position
    direction.y = 0.0

    if direction.length_squared() > 0.01:
        direction = direction.normalized()
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
        look_at(global_position + direction, Vector3.UP)

func _stop_moving(delta: float) -> void:
    velocity.x = move_toward(velocity.x, 0.0, move_speed * 4.0 * delta)
    velocity.z = move_toward(velocity.z, 0.0, move_speed * 4.0 * delta)

func _attack() -> void:
    if attack_timer > 0.0 or target == null:
        return

    attack_timer = attack_interval

    if target.has_method("take_damage"):
        target.take_damage(attack_damage)
    elif target.has_method("apply_damage"):
        target.apply_damage(attack_damage)

func take_damage(amount: float) -> void:
    if is_dead or amount <= 0.0:
        return

    health = maxf(0.0, health - amount)

    if health <= 0.0:
        is_dead = true

        for player in get_tree().get_nodes_in_group("player"):
            if player.has_method("register_kill"):
                player.register_kill()
                break

        queue_free()

func _apply_gravity(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0
