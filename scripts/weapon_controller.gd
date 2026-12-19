extends Node

signal ammo_changed(current_ammo: int, reserve_ammo: int)
signal shot_fired(hit_position: Vector3)

@export var magazine_size := 30
@export var reserve_ammo := 120
@export var damage := 25.0
@export var fire_rate := 0.12
@export var reload_time := 1.8
@export var weapon_range := 500.0

var ammo_in_magazine := 30
var is_reloading := false
var trigger_held := false
var fire_cooldown := 0.0
var reload_timer := 0.0
var camera: Camera3D

func _ready() -> void:
	ammo_in_magazine = magazine_size
	camera = get_parent().get_node_or_null("Camera3D")
	ammo_changed.emit(ammo_in_magazine, reserve_ammo)

func _process(delta: float) -> void:
	fire_cooldown = maxf(0.0, fire_cooldown - delta)

	if is_reloading:
		reload_timer -= delta
		if reload_timer <= 0.0:
			_finish_reload()
	elif trigger_held:
		fire()

func start_firing() -> void:
	trigger_held = true
	fire()

func stop_firing() -> void:
	trigger_held = false

func fire() -> void:
	if is_reloading or fire_cooldown > 0.0:
		return

	if ammo_in_magazine <= 0:
		reload()
		return

	if camera == null:
		camera = get_parent().get_node_or_null("Camera3D")

	if camera == null:
		return

	ammo_in_magazine -= 1
	fire_cooldown = fire_rate

	var origin := camera.global_position
	var direction := -camera.global_transform.basis.z

	var query := PhysicsRayQueryParameters3D.create(
		origin,
		origin + direction * weapon_range
	)

	query.exclude = [get_parent().get_rid()]

	var space_state := get_viewport().world_3d.direct_space_state
	var result := space_state.intersect_ray(query)

	if not result.is_empty():
		var target := result.collider as Node

		while target != null and not target.is_in_group("enemies"):
			target = target.get_parent()

		if target != null:
			if target.has_method("take_damage"):
				target.take_damage(damage)
			elif target.has_method("apply_damage"):
				target.apply_damage(damage)

		shot_fired.emit(result.position)
	else:
		shot_fired.emit(origin + direction * weapon_range)

	ammo_changed.emit(ammo_in_magazine, reserve_ammo)

func reload() -> void:
	if is_reloading:
		return

	if ammo_in_magazine >= magazine_size or reserve_ammo <= 0:
		return

	trigger_held = false
	is_reloading = true
	reload_timer = reload_time

func _finish_reload() -> void:
	var needed := magazine_size - ammo_in_magazine
	var loaded := mini(needed, reserve_ammo)

	ammo_in_magazine += loaded
	reserve_ammo -= loaded
	is_reloading = false

	ammo_changed.emit(ammo_in_magazine, reserve_ammo)
