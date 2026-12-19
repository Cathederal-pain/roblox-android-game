
extends CharacterBody3D

@export var normal_run_speed := 12.0
@export var panic_run_speed := 20.0
@export var flee_distance := 30.0
@export var hearing_range := 60.0
@export var panic_duration := 3.0
@export var persistence_duration := 2.0
@export var gravity := 22.0

var running := false
var panic_timer := 0.0
var persistence_timer := 0.0
var last_player_position := Vector3.ZERO
var escape_position := Vector3.ZERO
var escape_update_timer := 0.0

func _ready() -> void:
	add_to_group("civilian_npcs")

func hear_gunshot(shooter_position: Vector3) -> void:
	# Only react if the gunshot is close enough.
	if global_position.distance_to(shooter_position) > hearing_range:
		return

	running = true
	last_player_position = shooter_position
	persistence_timer = persistence_duration
	panic_timer = panic_duration
	escape_update_timer = 0.0
	_calculate_escape_position()

func _physics_process(delta: float) -> void:
	var player := _get_closest_player()

	if running and player != null and _can_see_player(player):
		last_player_position = player.global_position
		persistence_timer = persistence_duration
		panic_timer = panic_duration
		escape_update_timer = 0.0

	if persistence_timer > 0.0:
		persistence_timer = maxf(0.0, persistence_timer - delta)
		panic_timer = maxf(0.0, panic_timer - delta)
		escape_update_timer -= delta

		if escape_update_timer <= 0.0:
			escape_update_timer = 1.0
			_calculate_escape_position()

		var speed := normal_run_speed
		if panic_timer > 0.0:
			speed = panic_run_speed

		var direction := escape_position - global_position
		direction.y = 0.0

		if direction.length() > 1.0:
			direction = direction.normalized()
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			look_at(global_position + direction, Vector3.UP)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, normal_run_speed * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, normal_run_speed * 4.0 * delta)

	_apply_gravity(delta)
	move_and_slide()

func _get_closest_player() -> Node3D:
	var closest: Node3D = null
	var shortest_distance := INF

	for candidate in get_tree().get_nodes_in_group("player"):
		if candidate is Node3D:
			var distance := global_position.distance_to(candidate.global_position)
			if distance < shortest_distance:
				shortest_distance = distance
				closest = candidate

	return closest

func _can_see_player(player: Node3D) -> bool:
	var from := global_position + Vector3.UP * 1.4
	var to := player.global_position + Vector3.UP * 1.2

	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]

	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return false

	var hit := result.collider as Node
	while hit != null:
		if hit == player:
			return true
		hit = hit.get_parent()

	return false

func _calculate_escape_position() -> void:
	var away := global_position - last_player_position
	away.y = 0.0

	if away.length_squared() < 0.01:
		away = Vector3.FORWARD

	away = away.normalized()

	var random_offset := Vector3(
		randf_range(-8.0, 8.0),
		0.0,
		randf_range(-8.0, 8.0)
	)

	escape_position = global_position + away * flee_distance + random_offset

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
