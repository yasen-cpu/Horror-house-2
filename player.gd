extends CharacterBody3D

@export var move_speed := 4.0
@export var look_sensitivity := 0.004
var gravity := 18.0
var camera: Camera3D
var flashlight: SpotLight3D
var yaw := 0.0
var pitch := 0.0
var touch_move := Vector2.ZERO
var joystick_origin := Vector2.ZERO
var joystick_active := false
var touch_look_id := -1
var last_look := Vector2.ZERO
var game_root: Node

func _ready() -> void:
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    game_root = get_parent()
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.34
    capsule.height = 1.7
    collider.shape = capsule
    collider.position.y = 0.85
    add_child(collider)

    camera = Camera3D.new()
    camera.position.y = 1.55
    camera.current = true
    add_child(camera)

    flashlight = SpotLight3D.new()
    flashlight.position = Vector3(0, -0.08, -0.1)
    flashlight.rotation_degrees.x = -4
    flashlight.light_color = Color(1.0, 0.91, 0.75)
    flashlight.light_energy = 2.2
    flashlight.spot_range = 16.0
    flashlight.spot_angle = 42.0
    flashlight.shadow_enabled = false
    camera.add_child(flashlight)

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0

    var input_dir := Vector2.ZERO
    if joystick_active:
        input_dir = touch_move
    else:
        input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    velocity.x = direction.x * move_speed
    velocity.z = direction.z * move_speed
    move_and_slide()

    if Input.is_action_just_pressed("interact"):
        interact()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.45:
                joystick_active = true
                joystick_origin = event.position
                touch_move = Vector2.ZERO
            else:
                touch_look_id = event.index
                last_look = event.position
        else:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.45:
                joystick_active = false
                touch_move = Vector2.ZERO
            if event.index == touch_look_id:
                touch_look_id = -1
    elif event is InputEventScreenDrag:
        if event.index == touch_look_id:
            _apply_look(event.relative)
        elif joystick_active and event.position.x < get_viewport().get_visible_rect().size.x * 0.45:
            var delta_pos := (event.position - joystick_origin) / 65.0
            touch_move = Vector2(clampf(delta_pos.x, -1, 1), clampf(delta_pos.y, -1, 1))
    elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _apply_look(event.relative)

func _apply_look(relative: Vector2) -> void:
    yaw -= relative.x * look_sensitivity
    pitch = clampf(pitch - relative.y * look_sensitivity, deg_to_rad(-78), deg_to_rad(78))
    rotation.y = yaw
    camera.rotation.x = pitch

func interact() -> void:
    var from := camera.global_position
    var to := from + -camera.global_transform.basis.z * 3.0
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [self]
    var result := get_world_3d().direct_space_state.intersect_ray(query)
    if result and result.collider and result.collider.is_in_group("exit_door"):
        game_root.try_open_exit()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_E:
        interact()
