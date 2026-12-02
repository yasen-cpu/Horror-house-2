extends CharacterBody3D

var target: CharacterBody3D
var speed := 2.25
var gravity := 18.0
var detection_range := 10.5
var catch_range := 1.15
var body_mesh: MeshInstance3D

func _ready() -> void:
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.9
    body_mesh = MeshInstance3D.new()
    body_mesh.mesh = capsule
    body_mesh.position.y = 0.95
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.10, 0.12)
    mat.roughness = 1.0
    body_mesh.material_override = mat
    add_child(body_mesh)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.9
    collision.shape = shape
    collision.position.y = 0.95
    add_child(collision)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(target):
        return
    var distance := global_position.distance_to(target.global_position)
    if distance < detection_range:
        var direction := target.global_position - global_position
        direction.y = 0
        direction = direction.normalized()
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
        if direction.length() > 0.1:
            look_at(global_position + direction, Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x, 0, speed * delta)
        velocity.z = move_toward(velocity.z, 0, speed * delta)

    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0
    move_and_slide()

    if distance < catch_range:
        var root := get_parent()
        if root.has_method("player_caught"):
            root.player_caught()
