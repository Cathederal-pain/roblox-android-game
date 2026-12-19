extends Camera3D

# Lightweight, non-combat first-person/free-fly environment explorer.
# Left side: virtual joystick. Right side: drag to look.

@export var move_speed: float = 24.0
@export var look_sensitivity: float = 0.003
@export var max_pitch: float = 1.35

var yaw := 0.0
var pitch := -0.25
var move_touch_id := -1
var look_touch_id := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var last_look := Vector2.ZERO
var joystick_base: Panel
var joystick_knob: Panel
var help_label: Label

func _ready() -> void:
    global_position = Vector3(-412.0, 2260.0, 1050.0)
    yaw = 0.0
    pitch = -0.38
    _apply_rotation()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _create_mobile_hud()

func _create_mobile_hud() -> void:
    var layer := CanvasLayer.new()
    layer.name = "MobileHUD"
    add_child(layer)

    joystick_base = Panel.new()
    joystick_base.name = "JoystickBase"
    joystick_base.position = Vector2(28, get_viewport().get_visible_rect().size.y - 168)
    joystick_base.size = Vector2(140, 140)
    joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var base_style := StyleBoxFlat.new()
    base_style.bg_color = Color(0.08, 0.10, 0.13, 0.38)
    base_style.corner_radius_top_left = 70
    base_style.corner_radius_top_right = 70
    base_style.corner_radius_bottom_left = 70
    base_style.corner_radius_bottom_right = 70
    base_style.border_width_left = 2
    base_style.border_width_top = 2
    base_style.border_width_right = 2
    base_style.border_width_bottom = 2
    base_style.border_color = Color(1, 1, 1, 0.35)
    joystick_base.add_theme_stylebox_override("panel", base_style)
    layer.add_child(joystick_base)

    joystick_knob = Panel.new()
    joystick_knob.name = "JoystickKnob"
    joystick_knob.size = Vector2(58, 58)
    joystick_knob.position = joystick_base.position + Vector2(41, 41)
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var knob_style := StyleBoxFlat.new()
    knob_style.bg_color = Color(0.75, 0.85, 1.0, 0.58)
    knob_style.corner_radius_top_left = 29
    knob_style.corner_radius_top_right = 29
    knob_style.corner_radius_bottom_left = 29
    knob_style.corner_radius_bottom_right = 29
    joystick_knob.add_theme_stylebox_override("panel", knob_style)
    layer.add_child(joystick_knob)

    help_label = Label.new()
    help_label.text = "LEFT: MOVE     RIGHT: LOOK"
    help_label.position = Vector2(16, 14)
    help_label.add_theme_font_size_override("font_size", 18)
    help_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
    help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(help_label)

    get_viewport().size_changed.connect(_position_hud)

func _position_hud() -> void:
    if is_instance_valid(joystick_base):
        joystick_base.position = Vector2(28, get_viewport().get_visible_rect().size.y - 168)
        if move_touch_id == -1:
            joystick_knob.position = joystick_base.position + Vector2(41, 41)

func _process(delta: float) -> void:
    var forward := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
    var side := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    var vertical := Input.get_action_strength("move_up") - Input.get_action_strength("move_down")
    var direction := -global_transform.basis.z * (forward + move_vector.y)
    direction += global_transform.basis.x * (side + move_vector.x)
    direction += Vector3.UP * vertical
    if direction.length() > 0.001:
        global_position += direction.normalized() * move_speed * delta

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
    elif event is InputEventScreenTouch:
        if event.pressed:
            var screen_width := get_viewport().get_visible_rect().size.x
            if event.position.x < screen_width * 0.48 and move_touch_id == -1:
                move_touch_id = event.index
                move_origin = joystick_base.position + joystick_base.size * 0.5
                _update_joystick(event.position)
            elif look_touch_id == -1:
                look_touch_id = event.index
                last_look = event.position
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
    var offset := position - move_origin
    var radius := 48.0
    if offset.length() > radius:
        offset = offset.normalized() * radius
    move_vector = Vector2(offset.x / radius, offset.y / radius)
    joystick_knob.position = move_origin + offset - joystick_knob.size * 0.5

func _look(delta_pixels: Vector2) -> void:
    yaw -= delta_pixels.x * look_sensitivity
    pitch = clamp(pitch - delta_pixels.y * look_sensitivity, -max_pitch, max_pitch)
    _apply_rotation()

func _apply_rotation() -> void:
    rotation = Vector3(pitch, yaw, 0.0)
