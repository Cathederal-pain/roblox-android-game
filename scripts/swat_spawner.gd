
extends Node3D

const RESPONSE_DELAY := 420.0
const SWAT_SCENE_PATH := "res://assets/SWAT.tscn"

const SPAWN_POSITIONS := [
    Vector3(-463.622, 2178.2263, 269.83344),
    Vector3(-330.4769, 2178.1611, 301.72736),
    Vector3(-446.33664, 2178.1765, 197.44052),
    Vector3(-442.33664, 2178.1765, 197.44052),
    Vector3(-444.33664, 2178.1765, 203.44052)
]

var timer_started := false
var response_timer := 0.0
var swat_spawned := false

func _ready() -> void:
    add_to_group("swat_spawner")

func start_response_timer() -> void:
    if timer_started:
        return

    timer_started = true
    response_timer = RESPONSE_DELAY
    print("SWAT response timer started: 7 minutes")

func _process(delta: float) -> void:
    if not timer_started or swat_spawned:
        return

    response_timer -= delta

    if response_timer <= 0.0:
        spawn_swat()

func spawn_swat() -> void:
    swat_spawned = true

    if not ResourceLoader.exists(SWAT_SCENE_PATH):
        push_error("Original SWAT scene has not been converted yet.")
        return

    var swat_scene := load(SWAT_SCENE_PATH) as PackedScene

    if swat_scene == null:
        push_error("Could not load SWAT scene.")
        return

    for spawn_position in SPAWN_POSITIONS:
        var swat := swat_scene.instantiate()
        add_child(swat)
        swat.global_position = spawn_position

    print("SWAT units spawned.")
