extends Node3D

const GEOMETRY_FILE := "res://assets/original_map_geometry.json"
const CHUNK_SIZE := 128.0

const BOX_FACES := [
    [0, 3, 2, 1],
    [4, 5, 6, 7],
    [0, 4, 7, 3],
    [1, 2, 6, 5],
    [0, 1, 5, 4],
    [3, 7, 6, 2]
]

func _ready() -> void:
    _load_original_geometry()

func _load_original_geometry() -> void:
    if not FileAccess.file_exists(GEOMETRY_FILE):
        push_error("Original map geometry JSON is missing.")
        return

    var file := FileAccess.open(GEOMETRY_FILE, FileAccess.READ)
    if file == null:
        push_error("Could not open original map geometry.")
        return

    var parsed = JSON.parse_string(file.get_as_text())

    if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("objects"):
        push_error("Original map geometry JSON is invalid.")
        return

    var visual_groups := {}
    var collision_groups := {}
    var total := 0

    for item in parsed["objects"]:
        var size_data: Array = item.get("size", [1.0, 1.0, 1.0])
        var frame: Array = item.get("cframe", [])

        if size_data.size() != 3 or frame.size() != 12:
            continue

        var size := Vector3(
            abs(float(size_data[0])),
            abs(float(size_data[1])),
            abs(float(size_data[2]))
        )

        var basis := Basis(
            Vector3(float(frame[3]), float(frame[6]), float(frame[9])),
            Vector3(float(frame[4]), float(frame[7]), float(frame[10])),
            Vector3(float(frame[5]), float(frame[8]), float(frame[11]))
        )

        var position := Vector3(
            float(frame[0]),
            float(frame[1]),
            float(frame[2])
        )

        var transform := Transform3D(basis, position)
        var key := "%0.3f,%0.3f,%0.3f" % [size.x, size.y, size.z]

        if not visual_groups.has(key):
            visual_groups[key] = {
                "size": size,
                "transforms": []
            }

        visual_groups[key]["transforms"].append(transform)

        if max(size.x, max(size.y, size.z)) >= 0.5 and min(size.x, min(size.y, size.z)) >= 0.05:
            _add_collision_box(collision_groups, size, transform)

        total += 1

    _create_visuals(visual_groups)
    _create_collisions(collision_groups)

    print("Loaded ", total, " map objects.")
    print("Created ", collision_groups.size(), " collision chunks.")

func _add_collision_box(groups: Dictionary, size: Vector3, transform: Transform3D) -> void:
    var cell := Vector3i(
        floori(transform.origin.x / CHUNK_SIZE),
        floori(transform.origin.y / CHUNK_SIZE),
        floori(transform.origin.z / CHUNK_SIZE)
    )

    var key := str(cell)
    var faces: PackedVector3Array = groups.get(key, PackedVector3Array())

    var half := size * 0.5
    var corners := [
        Vector3(-half.x, -half.y, -half.z),
        Vector3(half.x, -half.y, -half.z),
        Vector3(half.x, half.y, -half.z),
        Vector3(-half.x, half.y, -half.z),
        Vector3(-half.x, -half.y, half.z),
        Vector3(half.x, -half.y, half.z),
        Vector3(half.x, half.y, half.z),
        Vector3(-half.x, half.y, half.z)
    ]

    var world_corners: Array[Vector3] = []
    for corner in corners:
        world_corners.append(transform * corner)

    for face in BOX_FACES:
        faces.append(world_corners[face[0]])
        faces.append(world_corners[face[1]])
        faces.append(world_corners[face[2]])

        faces.append(world_corners[face[0]])
        faces.append(world_corners[face[2]])
        faces.append(world_corners[face[3]])

    groups[key] = faces

func _create_visuals(groups: Dictionary) -> void:
    var batch_number := 0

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
        visual.name = "MapParts_" + str(batch_number)
        visual.multimesh = multimesh
        add_child(visual)

        batch_number += 1

func _create_collisions(groups: Dictionary) -> void:
    var chunk_number := 0

    for key in groups:
        var faces: PackedVector3Array = groups[key]

        if faces.is_empty():
            continue

        var shape := ConcavePolygonShape3D.new()
        shape.set_faces(faces)

        var body := StaticBody3D.new()
        body.name = "MapCollision_" + str(chunk_number)

        var collision := CollisionShape3D.new()
        collision.shape = shape

        body.add_child(collision)
        add_child(body)

        chunk_number += 1
