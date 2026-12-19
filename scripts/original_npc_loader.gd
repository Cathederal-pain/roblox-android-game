extends Node3D

const NPC_DATA_PATH := "res://assets/original_npcs.json"
const CIVILIAN_SCRIPT := preload("res://scripts/civilian_fear_ai.gd")

func _ready() -> void:
	load_original_npcs()

func load_original_npcs() -> void:
	if not FileAccess.file_exists(NPC_DATA_PATH):
		push_error("Original NPC data file is missing.")
		return

	var file := FileAccess.open(NPC_DATA_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())

	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("NPC data JSON is invalid.")
		return

	var npcs: Array = parsed.get("npcs", [])

	for npc_data in npcs:
		if typeof(npc_data) != TYPE_DICTIONARY:
			continue

		var npc := CharacterBody3D.new()
		npc.name = str(npc_data.get("name", "OriginalNPC"))
		npc.position = Vector3(
			float(npc_data.get("x", 0.0)),
			float(npc_data.get("y", 0.0)),
			float(npc_data.get("z", 0.0))
		)

		npc.set_script(CIVILIAN_SCRIPT)
		add_child(npc)

		print("Loaded NPC: ", npc.name)
