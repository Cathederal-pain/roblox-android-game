extends Node3D

const GEOMETRY_FILE := "res://assets/original_map_geometry.json"

func _ready() -> void:
    _load_original_geometry()

func _load_original_geometry() -> void:
    if not FileAccess.file_exists(GEOMETRY_FILE):
        push_error("Original map geometry JSON is missing.")
        return

    var file := FileAccess.open(GEOMETRY_FILE, FileAccess.READ)
    var parsed = JSON.parse_string(file.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("objects"):
        push_error("Original map geometry JSON is invalid.")
        return

    var groups: Dictionary = {}
    for item in parsed["objects"]:
        var size_data: Array = item.get("size", [1.0, 1.0, 1.0])
        var frame: Array = item.get("cframe", [])
        if size_data.size() != 3 or frame.size() != 12:
            continue

        var size := Vector3(float(size_data[0]), float(size_data[1]), float(size_data[2]))
        var key := "%0.3f,%0.3f,%0.3f" % [size.x, size.y, size.z]

        var basis := Basis(
            Vector3(float(frame[3]), float(frame[6]), float(frame[9])),
            Vector3(float(frame[4]), float(frame[7]), float(frame[10])),
            Vector3(float(frame[5]), float(frame[8]), float(frame[11]))
        )
        var position := Vector3(float(frame[0]), float(frame[1]), float(frame[2]))
        var transform := Transform3D(basis, position)

        if not groups.has(key):
            groups[key] = {"size": size, "transforms": []}
        groups[key]["transforms"].append(transform)

    var total := 0
    for key in groups:
        var group: Dictionary = groups[key]
        var transforms: Array = group["transforms"]
        var box := BoxMesh.new()
        box.size = group["size"]

        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.mesh = box
        multimesh.instance_count = transforms.size()

        for i in range(transforms.size()):
            multimesh.set_instance_transform(i, transforms[i])

        var visual := MultiMeshInstance3D.new()
        visual.name = "MapParts_" + str(total)
        visual.multimesh = multimesh
        add_child(visual)
        total += transforms.size()

    print("Loaded ", total, " original Roblox map objects in ", groups.size(), " batches.")
