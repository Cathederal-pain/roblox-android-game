
extends CharacterBody3D

@export var walk_speed := 12.0
@export var jump_velocity := 7.0
@export var gravity := 22.0
@export var look_sensitivity := 0.003

var yaw := 0.0
var pitch := -0.08
var move_touch_id := -1
var look_touch_id := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO

var joystick_base: Panel
var joystick_knob: Panel
var jump_button: Button
var fire_button: Button
var reload_button: Button

var camera: Camera3D
var weapon: Node

func _ready() -> void:
    add_to_group("player")

    global_position = Vector3(-220.96, 1973.0, -119.26)
    camera = $Camera3D
    camera.position = Vector3(0, 1.6, 0)
    camera.current = true

    weapon = Node.new()
    weapon.name = "WeaponController"
    weapon.set_script(load("res://scripts/weapon_controller.gd"))
    add_child(weapon)

    weapon.shot_fired.connect(_on_weapon_shot_fired)

    _create_hud()

func _physics_process(delta: float) -> void:
    var input_dir := Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    ) + move_vector

    input_dir = input_dir.limit_length(1.0)
    var direction := (global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

    velocity.x = direction.x * walk_speed
    velocity.z = direction.z * walk_speed

    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = jump_velocity

    move_and_slide()

func _on_weapon_shot_fired(_hit_position: Vector3) -> void:
    for civilian in get_tree().get_nodes_in_group("civilian_npcs"):
        if civilian.has_method("hear_gunshot"):
            civilian.hear_gunshot(global_position)

    for spawner in get_tree().get_nodes_in_group("swat_spawner"):
        if spawner.has_method("start_response_timer"):
            spawner.start_response_timer()

func _create_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    joystick_base = Panel.new()
    joystick_base.position = Vector2(28, get_viewport().get_visible_rect().size.y - 168)
    joystick_base.size = Vector2(140, 140)
    joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(joystick_base)

    joystick_knob = Panel.new()
    joystick_knob.size = Vector2(58, 58)
    joystick_knob.position = joystick_base.position + Vector2(41, 41)
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(joystick_knob)

    jump_button = Button.new()
    jump_button.text = "JUMP"
    jump_button.position = Vector2(get_viewport().get_visible_rect().size.x - 112, get_viewport().get_visible_rect().size.y - 112)
    jump_button.size = Vector2(88, 64)
    jump_button.pressed.connect(_jump)
    layer.add_child(jump_button)

    fire_button = Button.new()
    fire_button.text = "FIRE"
    fire_button.position = Vector2(get_viewport().get_visible_rect().size.x - 112, get_viewport().get_visible_rect().size.y - 196)
    fire_button.size = Vector2(88, 64)
    fire_button.button_down.connect(_start_firing)
    fire_button.button_up.connect(_stop_firing)
    layer.add_child(fire_button)

    reload_button = Button.new()
    reload_button.text = "RELOAD"
    reload_button.position = Vector2(get_viewport().get_visible_rect().size.x - 112, get_viewport().get_visible_rect().size.y - 276)
    reload_button.size = Vector2(88, 58)
    reload_button.pressed.connect(_reload_weapon)
    layer.add_child(reload_button)

    get_viewport().size_changed.connect(_position_hud)

func _position_hud() -> void:
    var size := get_viewport().get_visible_rect().size

    joystick_base.position = Vector2(28, size.y - 168)
    jump_button.position = Vector2(size.x - 112, size.y - 112)
    fire_button.position = Vector2(size.x - 112, size.y - 196)
    reload_button.position = Vector2(size.x - 112, size.y - 276)

    if move_touch_id == -1:
        joystick_knob.position = joystick_base.position + Vector2(41, 41)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_RIGHT:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
        elif event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                _start_firing()
            else:
                _stop_firing()

    elif event is InputEventMouseMotion and Input.mouse_mode == MOUSE_MODE_CAPTURED:
        _look(event.relative)

    elif event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.48 and move_touch_id == -1:
                move_touch_id = event.index
                move_origin = joystick_base.position + joystick_base.size * 0.5
                _update_joystick(event.position)
            elif look_touch_id == -1:
                look_touch_id = event.index
        else:
            if event.index == move_touch_id:
                move_touch_id = -1
                move_vector = Vector2.ZERO
                joystick_knob.position = joystick_base.position + Vector2(41, 41)

            if event.index == look_touch_id:
                look_touch_id = -1

    elif event is InputEventScreenDrag:
        if event.index == move_touch_id:
            _update_joystick(event.position)
        elif event.index == look_touch_id:
            _look(event.relative)

func _update_joystick(position: Vector2) -> void:
    var offset := (position - move_origin).limit_length(48.0)
    move_vector = offset / 48.0
    joystick_knob.position = move_origin + offset - joystick_knob.size * 0.5

func _look(delta_pixels: Vector2) -> void:
    yaw -= delta_pixels.x * look_sensitivity
    pitch = clamp(pitch - delta_pixels.y * look_sensitivity, -1.35, 1.35)
    rotation.y = yaw
    camera.rotation.x = pitch

func _jump() -> void:
    if is_on_floor():
        velocity.y = jump_velocity

func _start_firing() -> void:
    if weapon != null:
        weapon.start_firing()

func _stop_firing() -> void:
    if weapon != null:
        weapon.stop_firing()

func _reload_weapon() -> void:
    if weapon != null:
        weapon.reload()
