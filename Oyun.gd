extends Node3D

# KARANLIK KRALLIK - tek oyunculu, mobil MMORPG tarzı oynanabilir prototip.
const MOVE_SPEED := 5.2
const JUMP_POWER := 7.0
const GRAVITY := 20.0
const MAX_HP := 100
const MAX_MP := 50

var player: CharacterBody3D
var camera: Camera3D
var enemies: Array[CharacterBody3D] = []
var move_input := Vector2.ZERO
var jump_queued := false
var attack_cooldown := 0.0
var player_hp := MAX_HP
var player_mp := MAX_MP
var level := 1
var xp := 0
var gold := 0
var potions := 3
var kills := 0
var quest_active := true
var quest_complete := false
var inventory_open := false
var status_label: Label
var quest_label: Label
var message_label: Label
var inventory_panel: Panel
var hp_bar: ProgressBar
var mp_bar: ProgressBar
var xp_bar: ProgressBar
var enemy_counter := 0
var touch_buttons: Array[Button] = []

func _ready() -> void:
    _build_world()
    _build_player()
    _build_camera()
    _build_enemies()
    _build_hud()
    _say("Karanlık Krallık'a hoş geldin! 5 yaratık yenerek ilk görevini tamamla.")

func _build_world() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.42, 0.48, 0.58)
    env.ambient_light_energy = 0.75
    env_node.environment = env
    add_child(env_node)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -28, 0)
    sun.light_energy = 1.25
    add_child(sun)

    _make_box(self, "Ana Zemin", Vector3(0, -0.5, 0), Vector3(70, 1, 70), Color(0.12, 0.20, 0.15), true)
    # Taş yol
    _make_box(self, "Taş Yol", Vector3(0, 0.015, 0), Vector3(7, 0.08, 46), Color(0.28, 0.27, 0.25), false)
    # Ağaçlar ve kayalar ile basit orman atmosferi
    for i in range(22):
        var x := randf_range(-27, 27)
        var z := randf_range(-27, 27)
        if absf(x) < 5.0:
            x += 8.0 if x >= 0.0 else -8.0
        _make_tree(Vector3(x, 0, z), i)
    for i in range(12):
        var rock := _make_box(self, "Kaya", Vector3(randf_range(-25,25), 0.45, randf_range(-25,25)), Vector3(randf_range(1,2.5), randf_range(0.7,1.5), randf_range(1,2.5)), Color(0.27,0.29,0.31), true)
        rock.rotation.y = randf_range(0, TAU)

    # Başlangıç kampı
    _make_box(self, "Kamp Ateşi", Vector3(0,0.35,-8), Vector3(1.1,0.7,1.1), Color(0.95,0.32,0.06), false)
    _make_box(self, "Kamp Çadırı", Vector3(-5,1.2,-9), Vector3(3.2,2.4,3.2), Color(0.34,0.20,0.12), false)

func _make_box(parent: Node3D, label: String, pos: Vector3, size: Vector3, color: Color, collision: bool) -> MeshInstance3D:
    var mesh_node := MeshInstance3D.new()
    mesh_node.name = label
    var box := BoxMesh.new()
    box.size = size
    mesh_node.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.9
    mesh_node.material_override = mat
    mesh_node.position = pos
    parent.add_child(mesh_node)
    if collision:
        var body := StaticBody3D.new()
        parent.remove_child(mesh_node)
        parent.add_child(body)
        body.position = pos
        body.add_child(mesh_node)
        mesh_node.position = Vector3.ZERO
        var shape_node := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        shape_node.shape = shape
        body.add_child(shape_node)
    return mesh_node

func _make_tree(pos: Vector3, index: int) -> void:
    var trunk := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.22
    cylinder.bottom_radius = 0.34
    cylinder.height = 2.3
    trunk.mesh = cylinder
    trunk.position = pos + Vector3(0,1.15,0)
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color(0.22,0.12,0.07)
    trunk.material_override = wood
    add_child(trunk)
    var crown := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 1.35 if index % 3 == 0 else 1.05
    sphere.height = sphere.radius * 2.0
    crown.mesh = sphere
    crown.position = pos + Vector3(0,2.9,0)
    var leaf := StandardMaterial3D.new()
    leaf.albedo_color = Color(0.07,0.20 + float(index%3)*0.025,0.11)
    crown.material_override = leaf
    add_child(crown)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Oyuncu"
    player.position = Vector3(0,0,5)
    add_child(player)
    var col := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.42
    capsule.height = 1.8
    col.shape = capsule
    col.position.y = 0.9
    player.add_child(col)

    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.42
    body_mesh.height = 1.8
    body.mesh = body_mesh
    body.position.y = 0.9
    var armor := StandardMaterial3D.new()
    armor.albedo_color = Color(0.12,0.22,0.42)
    armor.metallic = 0.35
    body.material_override = armor
    player.add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.29
    head_mesh.height = 0.58
    head.mesh = head_mesh
    head.position.y = 1.98
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.78,0.58,0.42)
    head.material_override = skin
    player.add_child(head)

    # Kılıç
    var sword := MeshInstance3D.new()
    var sword_mesh := BoxMesh.new()
    sword_mesh.size = Vector3(0.12,0.9,0.16)
    sword.mesh = sword_mesh
    sword.position = Vector3(0.48,1.0,-0.05)
    sword.rotation.z = -0.25
    var steel := StandardMaterial3D.new()
    steel.albedo_color = Color(0.72,0.78,0.86)
    steel.metallic = 0.8
    sword.material_override = steel
    player.add_child(sword)

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.current = true
    camera.position = player.position + Vector3(0,8,11)
    add_child(camera)
    camera.look_at(player.position + Vector3(0,1,0), Vector3.UP)

func _spawn_enemy(pos: Vector3, kind: int = 0) -> void:
    var enemy := CharacterBody3D.new()
    enemy.name = "GolgeYaratik"
    enemy.position = pos
    enemy.set_meta("hp", 45 if kind == 0 else 70)
    enemy.set_meta("attack_timer", randf_range(0.5,2.0))
    enemy.set_meta("kind", kind)
    add_child(enemy)
    var col := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.48 if kind == 0 else 0.62
    shape.height = 1.7 if kind == 0 else 2.1
    col.shape = shape
    col.position.y = shape.height * 0.5
    enemy.add_child(col)
    var mesh := MeshInstance3D.new()
    var m := CapsuleMesh.new()
    m.radius = shape.radius
    m.height = shape.height
    mesh.mesh = m
    mesh.position.y = shape.height * 0.5
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.28,0.58,0.22) if kind == 0 else Color(0.42,0.12,0.16)
    mat.roughness = 0.7
    mesh.material_override = mat
    enemy.add_child(mesh)
    var eyes := MeshInstance3D.new()
    var eye_mesh := SphereMesh.new()
    eye_mesh.radius = 0.09
    eyes.mesh = eye_mesh
    eyes.position = Vector3(0.18,shape.height*0.72,-0.39)
    var eye_mat := StandardMaterial3D.new()
    eye_mat.albedo_color = Color(1,0.12,0.05)
    eyes.material_override = eye_mat
    enemy.add_child(eyes)
    enemies.append(enemy)

func _build_enemies() -> void:
    for i in range(8):
        var angle := TAU * float(i) / 8.0
        _spawn_enemy(Vector3(cos(angle)*randf_range(10,18),0,sin(angle)*randf_range(10,18)), 0 if i < 6 else 1)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    if not player.is_on_floor():
        player.velocity.y -= GRAVITY * delta
    elif jump_queued:
        player.velocity.y = JUMP_POWER
    jump_queued = false
    var dir := Vector3(move_input.x,0,move_input.y).normalized()
    player.velocity.x = dir.x * MOVE_SPEED
    player.velocity.z = dir.z * MOVE_SPEED
    if dir.length() > 0.05:
        player.rotation.y = atan2(-dir.x,-dir.z)
    player.move_and_slide()
    player.position.x = clampf(player.position.x,-32,32)
    player.position.z = clampf(player.position.z,-32,32)
    camera.position = camera.position.lerp(player.position + Vector3(0,8,11), minf(1.0,delta*5.0))
    camera.look_at(player.position + Vector3(0,1,0), Vector3.UP)
    _update_enemies(delta)

func _update_enemies(delta: float) -> void:
    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy):
            enemies.erase(enemy)
            continue
        var distance := enemy.global_position.distance_to(player.global_position)
        if distance < 15.0:
            var toward := player.global_position - enemy.global_position
            toward.y = 0
            if distance > 1.55:
                var d := toward.normalized()
                enemy.velocity.x = d.x * (2.0 if enemy.get_meta("kind") == 0 else 2.6)
                enemy.velocity.z = d.z * (2.0 if enemy.get_meta("kind") == 0 else 2.6)
                enemy.rotation.y = atan2(-d.x,-d.z)
            else:
                enemy.velocity.x = 0
                enemy.velocity.z = 0
                var timer: float = enemy.get_meta("attack_timer")
                timer -= delta
                if timer <= 0.0:
                    _damage_player(6 if enemy.get_meta("kind") == 0 else 10)
                    timer = 1.8
                enemy.set_meta("attack_timer",timer)
        if not enemy.is_on_floor():
            enemy.velocity.y -= GRAVITY * delta
        enemy.move_and_slide()

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    layer.name = "MobilArayuz"
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)

    var top := Panel.new()
    top.position = Vector2(18,16)
    top.size = Vector2(310,132)
    root.add_child(top)
    var v := VBoxContainer.new()
    v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    v.add_theme_constant_override("separation",3)
    top.add_child(v)
    status_label = Label.new()
    status_label.text = "KARANLIK KRALLIK  |  Seviye 1"
    status_label.add_theme_font_size_override("font_size",18)
    v.add_child(status_label)
    hp_bar = _make_bar(v,"CAN",MAX_HP,Color(0.75,0.12,0.12))
    mp_bar = _make_bar(v,"MANA",MAX_MP,Color(0.12,0.35,0.85))
    xp_bar = _make_bar(v,"DENEYİM",100,Color(0.82,0.65,0.12))

    quest_label = Label.new()
    quest_label.position = Vector2(18,158)
    quest_label.size = Vector2(340,55)
    quest_label.add_theme_font_size_override("font_size",16)
    root.add_child(quest_label)

    message_label = Label.new()
    message_label.position = Vector2(360,20)
    message_label.size = Vector2(560,44)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size",18)
    root.add_child(message_label)

    _add_move_button(root,"◀",Vector2(25,-105),Vector2(76,76),"left")
    _add_move_button(root,"▶",Vector2(185,-105),Vector2(76,76),"right")
    _add_move_button(root,"▲",Vector2(105,-185),Vector2(76,76),"forward")
    _add_move_button(root,"▼",Vector2(105,-25),Vector2(76,76),"back")
    _add_action_button(root,"SALDIR",Vector2(-150,-115),Vector2(125,78),Callable(self,"_attack"))
    _add_action_button(root,"ZIPLA",Vector2(-150,-205),Vector2(105,70),Callable(self,"_jump"))
    _add_action_button(root,"İKSİR",Vector2(-275,-115),Vector2(105,70),Callable(self,"_use_potion"))
    _add_action_button(root,"ÇANTA",Vector2(-275,-195),Vector2(105,70),Callable(self,"_toggle_inventory"))
    inventory_panel = Panel.new()
    inventory_panel.position = Vector2(390,170)
    inventory_panel.size = Vector2(330,260)
    inventory_panel.visible = false
    root.add_child(inventory_panel)
    _refresh_hud()

func _make_bar(parent: VBoxContainer, title_text: String, maximum: int, tint: Color) -> ProgressBar:
    var row := HBoxContainer.new()
    parent.add_child(row)
    var label := Label.new()
    label.text = title_text
    label.custom_minimum_size.x = 75
    row.add_child(label)
    var bar := ProgressBar.new()
    bar.max_value = maximum
    bar.value = maximum
    bar.show_percentage = false
    bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bar.custom_minimum_size.y = 18
    bar.add_theme_stylebox_override("fill",_flat_style(tint))
    row.add_child(bar)
    return bar

func _flat_style(color: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.corner_radius_top_left = 5
    s.corner_radius_top_right = 5
    s.corner_radius_bottom_left = 5
    s.corner_radius_bottom_right = 5
    return s

func _add_move_button(parent: Control, caption: String, offset: Vector2, size: Vector2, direction: String) -> void:
    var b := Button.new()
    b.text = caption
    b.size = size
    b.position = Vector2(20,0) + offset
    b.position.y = get_viewport().get_visible_rect().size.y + offset.y - size.y
    b.add_theme_font_size_override("font_size",27)
    b.modulate = Color(1,1,1,0.82)
    parent.add_child(b)
    b.button_down.connect(func(): _set_move(direction,true))
    b.button_up.connect(func(): _set_move(direction,false))

func _add_action_button(parent: Control, caption: String, offset: Vector2, size: Vector2, action: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.size = size
    b.position = Vector2(get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y) + offset
    b.add_theme_font_size_override("font_size",17)
    b.modulate = Color(0.9,0.75,0.42,0.94)
    parent.add_child(b)
    b.pressed.connect(action)

func _set_move(direction: String, pressed: bool) -> void:
    match direction:
        "left": move_input.x = -1.0 if pressed else (0.0 if move_input.x < 0.0 else move_input.x)
        "right": move_input.x = 1.0 if pressed else (0.0 if move_input.x > 0.0 else move_input.x)
        "forward": move_input.y = -1.0 if pressed else (0.0 if move_input.y < 0.0 else move_input.y)
        "back": move_input.y = 1.0 if pressed else (0.0 if move_input.y > 0.0 else move_input.y)

func _jump() -> void:
    jump_queued = true

func _attack() -> void:
    if attack_cooldown > 0.0:
        return
    attack_cooldown = 0.55
    var target: CharacterBody3D = null
    var best := 3.2
    for enemy in enemies:
        if is_instance_valid(enemy):
            var d := player.global_position.distance_to(enemy.global_position)
            if d < best:
                best = d
                target = enemy
    if target == null:
        _say("Vuracak kadar yakında yaratık yok.")
        return
    var hp: int = target.get_meta("hp") - (22 + level * 3)
    target.set_meta("hp",hp)
    target.position.y += 0.12
    if hp <= 0:
        _kill_enemy(target)
    else:
        _say("Vuruş! Yaratığın kalan canı: %d" % hp)

func _kill_enemy(enemy: CharacterBody3D) -> void:
    enemies.erase(enemy)
    enemy.queue_free()
    kills += 1
    xp += 25
    gold += randi_range(3,12)
    _say("Yaratık yenildi! +25 XP, altın kazandın.")
    if quest_active and kills >= 5:
        quest_active = false
        quest_complete = true
        gold += 50
        xp += 50
        _say("Görev tamamlandı! Ödül: 50 altın ve 50 XP.")
    _check_level()
    if enemies.size() < 5:
        for i in range(3):
            _spawn_enemy(Vector3(randf_range(-20,20),0,randf_range(-20,20)),0)
    _refresh_hud()

func _check_level() -> void:
    while xp >= level * 100:
        xp -= level * 100
        level += 1
        player_hp = MAX_HP
        player_mp = MAX_MP
        _say("SEVİYE ATLADIN! Yeni seviye: %d" % level)

func _damage_player(amount: int) -> void:
    player_hp = maxi(0,player_hp-amount)
    if player_hp <= 0:
        player_hp = MAX_HP
        player.position = Vector3(0,0,5)
        _say("Yenildin! Kamp alanında yeniden doğdun.")
    _refresh_hud()

func _use_potion() -> void:
    if potions <= 0:
        _say("İksirin kalmadı.")
        return
    if player_hp >= MAX_HP:
        _say("Canın zaten dolu.")
        return
    potions -= 1
    player_hp = mini(MAX_HP,player_hp+45)
    _say("Can iksiri kullanıldı. Kalan iksir: %d" % potions)
    _refresh_hud()

func _toggle_inventory() -> void:
    inventory_open = not inventory_open
    inventory_panel.visible = inventory_open
    for child in inventory_panel.get_children():
        child.queue_free()
    if inventory_open:
        var v := VBoxContainer.new()
        v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        inventory_panel.add_child(v)
        var title := Label.new()
        title.text = "ENVANTER"
        title.add_theme_font_size_override("font_size",22)
        v.add_child(title)
        _add_inventory_line(v,"Can İksiri",potions)
        _add_inventory_line(v,"Altın",gold)
        _add_inventory_line(v,"Kılıç","+%d saldırı" % (level*3))
        _add_inventory_line(v,"Seviye",level)
        var close := Button.new()
        close.text = "KAPAT"
        close.pressed.connect(_toggle_inventory)
        v.add_child(close)

func _add_inventory_line(parent: VBoxContainer, item_name: String, amount: Variant) -> void:
    var label := Label.new()
    label.text = "%s: %s" % [item_name,str(amount)]
    parent.add_child(label)

func _refresh_hud() -> void:
    if not is_instance_valid(status_label):
        return
    status_label.text = "KARANLIK KRALLIK  |  Seviye %d  |  Altın %d" % [level,gold]
    hp_bar.value = player_hp
    mp_bar.value = player_mp
    xp_bar.max_value = level * 100
    xp_bar.value = xp
    if quest_complete:
        quest_label.text = "GÖREV: Orman tehdidi temizlendi ✓"
    else:
        quest_label.text = "GÖREV: 5 yaratık yen (%d/5)" % mini(kills,5)

func _say(message: String) -> void:
    if is_instance_valid(message_label):
        message_label.text = message
    print(message)
    _refresh_hud()
