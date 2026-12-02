extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")

var player
var enemy
var status_label: Label
var message_label: Label
var key_found := false
var game_over := false
var exit_door: StaticBody3D

func _ready() -> void:
    _setup_input()
    _build_world()
    _build_player()
    _build_enemy()
    _build_ui()
    _say("ابحث عن المفتاح وافتح باب الخروج. لا تصدر ضوضاء!")

func _setup_input() -> void:
    var actions := {
        "move_left": KEY_A, "move_right": KEY_D,
        "move_forward": KEY_W, "move_back": KEY_S,
        "interact": KEY_E
    }
    for action in actions:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
        var event := InputEventKey.new()
        event.physical_keycode = actions[action]
        InputMap.action_add_event(action, event)

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.008, 0.01, 0.016)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.22, 0.24, 0.30)
    env.ambient_light_energy = 0.35
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = env
    add_child(world_env)

    _make_box("Floor", Vector3(0, -0.25, 0), Vector3(24, 0.5, 24), Color(0.12, 0.115, 0.105))
    _make_box("Ceiling", Vector3(0, 4.2, 0), Vector3(24, 0.3, 24), Color(0.055, 0.052, 0.05))
    # Outer walls with a corridor-like interior layout.
    _make_box("NorthWall", Vector3(0, 2, -12), Vector3(24, 4, 0.5), Color(0.16, 0.14, 0.13))
    _make_box("SouthWall", Vector3(0, 2, 12), Vector3(24, 4, 0.5), Color(0.16, 0.14, 0.13))
    _make_box("WestWall", Vector3(-12, 2, 0), Vector3(0.5, 4, 24), Color(0.16, 0.14, 0.13))
    _make_box("EastWall", Vector3(12, 2, 0), Vector3(0.5, 4, 24), Color(0.16, 0.14, 0.13))
    _make_box("DividerA", Vector3(-4, 2, -3), Vector3(0.35, 4, 12), Color(0.13, 0.11, 0.10))
    _make_box("DividerB", Vector3(4, 2, 3), Vector3(0.35, 4, 12), Color(0.13, 0.11, 0.10))
    _make_box("DividerC", Vector3(0, 2, 0), Vector3(8, 4, 0.35), Color(0.13, 0.11, 0.10))
    _make_box("OldTable", Vector3(-8, 0.55, -7), Vector3(2.4, 1.1, 1.2), Color(0.19, 0.105, 0.055))
    _make_box("Cabinet", Vector3(8, 1.1, 8), Vector3(2.0, 2.2, 1.0), Color(0.12, 0.075, 0.05))

    exit_door = _make_box("ExitDoor", Vector3(0, 1.7, -11.55), Vector3(2.2, 3.4, 0.35), Color(0.22, 0.075, 0.045))
    exit_door.add_to_group("exit_door")

    _add_light(Vector3(-8, 3.4, -8), Color(1.0, 0.72, 0.42), 2.0, 8.0)
    _add_light(Vector3(7, 3.4, 7), Color(0.55, 0.65, 1.0), 1.2, 7.0)
    _add_light(Vector3(0, 3.2, 0), Color(1.0, 0.25, 0.18), 0.7, 5.0)

    _spawn_key(Vector3(8.5, 0.65, -7.5))

func _make_box(label: String, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.95
    mesh.material_override = mat
    body.add_child(mesh)
    var shape := CollisionShape3D.new()
    var box_shape := BoxShape3D.new()
    box_shape.size = size
    shape.shape = box_shape
    body.add_child(shape)
    add_child(body)
    return body

func _add_light(pos: Vector3, tint: Color, energy: float, distance: float) -> void:
    var light := OmniLight3D.new()
    light.position = pos
    light.light_color = tint
    light.light_energy = energy
    light.omni_range = distance
    light.shadow_enabled = false
    add_child(light)

func _spawn_key(pos: Vector3) -> void:
    var key_area := Area3D.new()
    key_area.name = "BrassKey"
    key_area.position = pos
    key_area.set_script(load("res://scripts/pickup.gd"))
    var mesh := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.22
    sphere.height = 0.44
    mesh.mesh = sphere
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(1.0, 0.68, 0.12)
    mat.metallic = 0.8
    mesh.material_override = mat
    key_area.add_child(mesh)
    var shape := CollisionShape3D.new()
    var sphere_shape := SphereShape3D.new()
    sphere_shape.radius = 0.75
    shape.shape = sphere_shape
    key_area.add_child(shape)
    key_area.body_entered.connect(_on_key_body_entered)
    add_child(key_area)

func _on_key_body_entered(body: Node3D) -> void:
    if body == player and not key_found:
        key_found = true
        _say("حصلت على المفتاح! ارجع إلى باب الخروج.")
        _update_status()

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(-8, 0.15, 8)
    player.set_script(PLAYER_SCRIPT)
    add_child(player)

func _build_enemy() -> void:
    enemy = CharacterBody3D.new()
    enemy.name = "TheWatcher"
    enemy.position = Vector3(7, 0.15, -7)
    enemy.set_script(ENEMY_SCRIPT)
    enemy.target = player
    add_child(enemy)

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)

    status_label = Label.new()
    status_label.position = Vector2(22, 18)
    status_label.add_theme_font_size_override("font_size", 24)
    status_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78))
    root.add_child(status_label)

    message_label = Label.new()
    message_label.anchor_left = 0.15
    message_label.anchor_right = 0.85
    message_label.anchor_top = 0.12
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 22)
    message_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.55))
    root.add_child(message_label)

    var hint := Label.new()
    hint.text = "يسار الشاشة: حركة   |   اسحب يمين الشاشة: نظر   |   اقترب من الباب بعد إيجاد المفتاح"
    hint.anchor_top = 1.0
    hint.anchor_bottom = 1.0
    hint.offset_left = 18
    hint.offset_top = -48
    hint.offset_right = -18
    hint.offset_bottom = -12
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", 16)
    hint.add_theme_color_override("font_color", Color(0.72, 0.72, 0.72))
    root.add_child(hint)

    var interact_button := Button.new()
    interact_button.text = "تفاعل"
    interact_button.anchor_left = 1.0
    interact_button.anchor_top = 1.0
    interact_button.anchor_right = 1.0
    interact_button.anchor_bottom = 1.0
    interact_button.offset_left = -160
    interact_button.offset_top = -145
    interact_button.offset_right = -25
    interact_button.offset_bottom = -65
    interact_button.add_theme_font_size_override("font_size", 22)
    interact_button.pressed.connect(func(): player.interact())
    root.add_child(interact_button)
    _update_status()

func _update_status() -> void:
    if status_label:
        status_label.text = "المفتاح: " + ("معك" if key_found else "مفقود")

func _say(text: String) -> void:
    if message_label:
        message_label.text = text
    else:
        call_deferred("_say", text)

func try_open_exit() -> void:
    if game_over:
        return
    if key_found:
        game_over = true
        _say("نجحت في الهروب من المنزل! 🎉")
        if enemy:
            enemy.set_physics_process(false)
    else:
        _say("الباب مغلق... ابحث عن المفتاح أولاً.")

func player_caught() -> void:
    if game_over:
        return
    game_over = true
    _say("لقد أمسك بك الحارس! أعد المحاولة.")
    if player:
        player.set_physics_process(false)
