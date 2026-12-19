
extends Node3D

const NPC_DATA_PATH := "res://assets/original_npcs.json"
const CIVILIAN_SCRIPT = preload("res://scripts/civilian_fear_ai.gd")

func _ready() -> void:
	load_original_npcs()

func load_original_npcs() -> void:
	if not FileAccess.file_exists(NPC_DATA_PATH):
		push_error("Missing file: original_npcs.json")
		return

	var file := FileAccess.open(NPC_DATA_PATH, FileAccess.READ)

	if file == null:
		push_error("Could not open NPC data.")
		return

	var data = JSON.parse_string(file.get_as_text())

	if typeof(data) != TYPE_DICTIONARY:
		push_error("NPC JSON is invalid.")
		return

	var npcs = data.get("npcs", [])

	if typeof(npcs) != TYPE_ARRAY:
		push_error("NPC list is invalid.")
		return

	var loaded := 0

	for entry in npcs:
		if typeof(entry) != TYPE_DICTIONARY:
			continue

		var npc := CharacterBody3D.new()
		npc.name = str(entry.get("name", "OriginalNPC"))

		var npc_position = entry.get("position", [0, 0, 0])
		npc.position = to_vector3(npc_position)

		var collision := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.65
		capsule.height = 5.0
		collision.shape = capsule
		collision.position.y = 1.5
		npc.add_child(collision)

		var parts = entry.get("parts", [])

		if typeof(parts) == TYPE_ARRAY:
			for part in parts:
				if typeof(part) != TYPE_DICTIONARY:
					continue

				if str(part.get("name", "")) == "HumanoidRootPart":
					continue

				var mesh_instance := MeshInstance3D.new()
				var box := BoxMesh.new()

				box.size = to_vector3(
					part.get("size", [1, 1, 1])
				)

				mesh_instance.mesh = box
				mesh_instance.name = str(
					part.get("name", "BodyPart")
				)

				var part_position = to_vector3(
					part.get("position", [0, 0, 0])
				)

				mesh_instance.position = (
					part_position - npc_position_to_vector(npc_position)
				)

				npc.add_child(mesh_instance)

		npc.set_script(CIVILIAN_SCRIPT)
		add_child(npc)
		loaded += 1

	print("Original NPCs loaded: ", loaded)

func to_vector3(values) -> Vector3:
	if typeof(values) != TYPE_ARRAY or values.size() < 3:
		return Vector3.ZERO

	return Vector3(
		float(values[0]),
		float(values[1]),
		float(values[2])
	)

func npc_position_to_vector(values) -> Vector3:
	return to_vector3(values)
