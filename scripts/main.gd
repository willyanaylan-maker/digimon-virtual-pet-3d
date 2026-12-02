extends Node3D

# DIGIMON VIRTUAL PET 3D - RPG OFFLINE
# Godot 4.3 | Script principal independente de outros scripts do projeto.
# Substitua o conteudo de scripts/main.gd por este arquivo.

const SAVE_PATH := "user://digimon_virtual_pet_save.cfg"
const MAX_ENERGY := 100
const MAX_HP := 100
const MAX_HUNGER := 100
const SAVE_INTERVAL := 20.0

var player: Node3D
var player_body: MeshInstance3D
var player_head: MeshInstance3D
var camera_3d: Camera3D
var environment_node: WorldEnvironment

var enemies: Array[Node3D] = []
var stats_label: Label
var message_label: Label
var quest_label: Label
var minigame_label: Label
var shop_panel: PanelContainer
var shop_message: Label
var inventory_label: Label

var move_axis := Vector2.ZERO
var battle_active := false
var shop_open := false
var minigame_active := false
var minigame_taps := 0
var minigame_rewarded := false

var level := 1
var experience := 0
var strength := 12
var defense := 2
var evolution_stage := "Rookie"
var hp := MAX_HP
var energy := MAX_ENERGY
var hunger := MAX_HUNGER
var coins := 30
var kills := 0
var quest_claimed := false
var inventory := {"potion": 1, "super_potion": 0, "food": 2, "energy_drink": 0}
var saved_player_position := Vector3(0, 0, 3)
var defeated_enemy_names := {}

var attack_cooldown := 0.0
var skill_cooldown := 0.0
var energy_timer := 0.0
var hunger_timer := 0.0
var save_timer := 0.0
var animation_time := 0.0


func _ready() -> void:
    load_game()
    create_environment()
    create_world()
    create_player()
    create_enemies()
    create_camera()
    create_interface()
    update_interface()
    message("Bem-vindo ao mundo Digimon! Explore, treine e batalhe.")


func _process(delta: float) -> void:
    animation_time += delta
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    skill_cooldown = maxf(0.0, skill_cooldown - delta)
    update_player_movement(delta)
    update_camera(delta)
    update_enemy_ai(delta)
    update_survival(delta)
    update_animations()
    save_timer += delta
    if save_timer >= SAVE_INTERVAL:
        save_timer = 0.0
        save_game()


func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
        save_game()


# -----------------------------------------------------------------------------
# CENARIO 3D
# -----------------------------------------------------------------------------

func create_environment() -> void:
    environment_node = WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.38, 0.68, 0.96)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.85, 0.9, 1.0)
    env.ambient_light_energy = 0.9
    environment_node.environment = env
    add_child(environment_node)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.light_energy = 1.2
    sun.shadow_enabled = false
    add_child(sun)


func create_world() -> void:
    var ground := MeshInstance3D.new()
    var ground_mesh := PlaneMesh.new()
    ground_mesh.size = Vector2(60.0, 60.0)
    ground.mesh = ground_mesh
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color(0.13, 0.43, 0.18)
    ground.material_override = ground_mat
    ground.position.y = -0.08
    add_child(ground)

    # Caminho central para orientar a exploracao.
    var path := MeshInstance3D.new()
    var path_mesh := PlaneMesh.new()
    path_mesh.size = Vector2(5.0, 60.0)
    path.mesh = path_mesh
    var path_mat := StandardMaterial3D.new()
    path_mat.albedo_color = Color(0.48, 0.39, 0.25)
    path.material_override = path_mat
    path.position = Vector3(0.0, -0.035, 0.0)
    add_child(path)

    var tree_positions := [
        Vector3(-9, 0, -8), Vector3(9, 0, -10), Vector3(-13, 0, 2),
        Vector3(13, 0, 4), Vector3(-8, 0, 12), Vector3(8, 0, 14),
        Vector3(-18, 0, -16), Vector3(18, 0, -18), Vector3(-20, 0, 10),
        Vector3(20, 0, 12), Vector3(-15, 0, 22), Vector3(15, 0, 23)
    ]
    for p in tree_positions:
        create_tree(p)

    var rock_positions := [
        Vector3(-4, 0, -7), Vector3(5, 0, -12), Vector3(-7, 0, 7),
        Vector3(7, 0, 9), Vector3(-12, 0, 16), Vector3(12, 0, -2)
    ]
    for p in rock_positions:
        create_rock(p)


func create_tree(pos: Vector3) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.18
    trunk_mesh.bottom_radius = 0.3
    trunk_mesh.height = 1.8
    trunk.mesh = trunk_mesh
    var trunk_mat := StandardMaterial3D.new()
    trunk_mat.albedo_color = Color(0.34, 0.19, 0.09)
    trunk.material_override = trunk_mat
    trunk.position = pos + Vector3(0, 0.9, 0)
    add_child(trunk)

    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.15
    crown.mesh = crown_mesh
    var crown_mat := StandardMaterial3D.new()
    crown_mat.albedo_color = Color(0.05, 0.3, 0.09)
    crown.material_override = crown_mat
    crown.position = pos + Vector3(0, 2.35, 0)
    crown.scale = Vector3(1.1, 1.25, 1.1)
    add_child(crown)


func create_rock(pos: Vector3) -> void:
    var rock := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.65
    rock.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.36, 0.39, 0.42)
    rock.material_override = mat
    rock.position = pos + Vector3(0, 0.35, 0)
    rock.scale = Vector3(1.4, 0.7, 1.0)
    add_child(rock)


# -----------------------------------------------------------------------------
# JOGADOR E EVOLUCAO VISUAL
# -----------------------------------------------------------------------------

func create_player() -> void:
    player = Node3D.new()
    player.name = "PlayerDigimon"
    player.position = saved_player_position
    add_child(player)

    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.58
    body_mesh.height = 1.45
    body.mesh = body_mesh
    body.position.y = 0.9
    var body_mat := StandardMaterial3D.new()
    body_mat.albedo_color = Color(0.08, 0.42, 0.95)
    body.material_override = body_mat
    player.add_child(body)
    player_body = body

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.58
    head.mesh = head_mesh
    head.position = Vector3(0, 1.85, 0)
    head.material_override = body_mat
    player.add_child(head)
    player_head = head

    for side in [-1.0, 1.0]:
        var eye := MeshInstance3D.new()
        var eye_mesh := SphereMesh.new()
        eye_mesh.radius = 0.085
        eye.mesh = eye_mesh
        eye.position = Vector3(side * 0.2, 1.92, -0.49)
        var eye_mat := StandardMaterial3D.new()
        eye_mat.albedo_color = Color.BLACK
        eye.material_override = eye_mat
        player.add_child(eye)

    apply_evolution_visual()


func apply_evolution_visual() -> void:
    if not is_instance_valid(player_body) or not is_instance_valid(player_head):
        return
    var mat := StandardMaterial3D.new()
    match evolution_stage:
        "Champion":
            mat.albedo_color = Color(0.95, 0.55, 0.08)
            player_body.scale = Vector3(1.08, 1.08, 1.08)
            player_head.scale = Vector3(1.08, 1.08, 1.08)
        "Ultimate":
            mat.albedo_color = Color(0.65, 0.18, 0.9)
            player_body.scale = Vector3(1.16, 1.16, 1.16)
            player_head.scale = Vector3(1.16, 1.16, 1.16)
        "Mega":
            mat.albedo_color = Color(0.95, 0.15, 0.18)
            player_body.scale = Vector3(1.25, 1.25, 1.25)
            player_head.scale = Vector3(1.25, 1.25, 1.25)
        _:
            mat.albedo_color = Color(0.08, 0.42, 0.95)
            player_body.scale = Vector3.ONE
            player_head.scale = Vector3.ONE
    player_body.material_override = mat
    player_head.material_override = mat


func update_animations() -> void:
    if is_instance_valid(player_body):
        player_body.position.y = 0.9 + sin(animation_time * 3.0) * 0.06
    if is_instance_valid(player_head):
        player_head.position.y = 1.85 + sin(animation_time * 2.0) * 0.08


# -----------------------------------------------------------------------------
# INIMIGOS E CHEFE
# -----------------------------------------------------------------------------

func create_enemies() -> void:
    create_enemy(Vector3(4, 0, -5), "Goblimon", Color(0.85, 0.16, 0.12), 65, 9, false)
    create_enemy(Vector3(-6, 0, -7), "Betamon", Color(0.1, 0.75, 0.32), 70, 8, false)
    create_enemy(Vector3(7, 0, 8), "Dracomon", Color(0.95, 0.43, 0.06), 85, 11, false)
    create_enemy(Vector3(-3, 0, -23), "CHEFE: Greymon", Color(0.95, 0.22, 0.08), 300, 18, true)


func create_enemy(pos: Vector3, enemy_name: String, color: Color, max_health: int, damage: int, is_boss: bool) -> void:
    if bool(defeated_enemy_names.get(enemy_name, false)):
        return
    var enemy := Node3D.new()
    enemy.name = enemy_name.replace(" ", "_")
    enemy.position = pos
    enemy.set_meta("enemy_name", enemy_name)
    enemy.set_meta("hp", max_health)
    enemy.set_meta("max_hp", max_health)
    enemy.set_meta("damage", damage)
    enemy.set_meta("attack_timer", 1.5)
    enemy.set_meta("is_boss", is_boss)
    enemy.set_meta("reward", 100 if is_boss else 10)

    var body := MeshInstance3D.new()
    var body_mesh := SphereMesh.new()
    body_mesh.radius = 0.72 if not is_boss else 1.35
    body.mesh = body_mesh
    body.position.y = 0.9 if not is_boss else 1.45
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    body.material_override = mat
    enemy.add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.45 if not is_boss else 0.8
    head.mesh = head_mesh
    head.position.y = 1.55 if not is_boss else 2.75
    head.material_override = mat
    enemy.add_child(head)

    var label := Label3D.new()
    label.name = "HealthLabel"
    label.text = "%s\nHP: %d/%d" % [enemy_name, max_health, max_health]
    label.position.y = 2.35 if not is_boss else 3.8
    label.font_size = 42
    label.pixel_size = 0.006
    enemy.add_child(label)

    if is_boss:
        enemy.scale = Vector3(1.2, 1.2, 1.2)
    add_child(enemy)
    enemies.append(enemy)


func update_enemy_ai(delta: float) -> void:
    if not battle_active or hp <= 0 or not is_instance_valid(player):
        return

    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy):
            enemies.erase(enemy)
            continue

        var distance: float = enemy.global_position.distance_to(player.global_position)
        var is_boss: bool = bool(enemy.get_meta("is_boss", false))
        var detection: float = 18.0 if is_boss else 12.0

        if distance > detection:
            continue

        var direction: Vector3 = player.global_position - enemy.global_position
        direction.y = 0.0

        if distance > 1.9:
            enemy.global_position += direction.normalized() * (1.25 if is_boss else 1.65) * delta
            enemy.look_at(
                Vector3(player.global_position.x, enemy.global_position.y, player.global_position.z),
                Vector3.UP
            )
        else:
            var timer: float = float(enemy.get_meta("attack_timer", 1.5)) - delta

            if timer <= 0.0:
                var enemy_damage: int = int(enemy.get_meta("damage", 8))
                take_damage(maxi(1, enemy_damage - int(defense / 4)))
                timer = 1.5

            enemy.set_meta("attack_timer", timer)


# -----------------------------------------------------------------------------
# CAMERA E MOVIMENTO
# -----------------------------------------------------------------------------

func create_camera() -> void:
    camera_3d = Camera3D.new()
    camera_3d.current = true
    camera_3d.position = Vector3(0, 5, 8)
    add_child(camera_3d)
    camera_3d.look_at(player.global_position + Vector3(0, 1, 0), Vector3.UP)


func update_player_movement(delta: float) -> void:
    if not is_instance_valid(player) or hp <= 0:
        return
    var direction := Vector3(move_axis.x, 0.0, move_axis.y)
    if direction.length() > 0.05:
        direction = direction.normalized()
        player.position += direction * 4.2 * delta
        player.position.x = clampf(player.position.x, -27.0, 27.0)
        player.position.z = clampf(player.position.z, -27.0, 27.0)
        player.rotation.y = atan2(direction.x, direction.z)


func update_camera(delta: float) -> void:
    if not is_instance_valid(camera_3d) or not is_instance_valid(player):
        return
    var target := player.global_position + Vector3(0, 5.0, 8.0)
    camera_3d.global_position = camera_3d.global_position.lerp(target, minf(delta * 5.0, 1.0))
    camera_3d.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)


func set_move_axis(axis: Vector2, pressed: bool) -> void:
    if hp <= 0:
        move_axis = Vector2.ZERO
        return
    if pressed:
        move_axis = axis
    elif move_axis == axis:
        move_axis = Vector2.ZERO


# -----------------------------------------------------------------------------
# COMBATE
# -----------------------------------------------------------------------------

func start_battle() -> void:
    if hp <= 0:
        hp = MAX_HP
        message("Seu Digimon voltou com HP completo!")
    if enemies.is_empty():
        message("Nao ha inimigos vivos no mapa.")
        return
    battle_active = true
    message("Batalha iniciada! Os inimigos estao procurando voce.")
    update_interface()


func find_nearest_enemy() -> Node3D:
    var nearest: Node3D = null
    var nearest_distance := INF
    for enemy in enemies:
        if not is_instance_valid(enemy):
            continue
        var distance := player.global_position.distance_to(enemy.global_position)
        if distance < nearest_distance:
            nearest_distance = distance
            nearest = enemy
    return nearest


func attack_enemy() -> void:
    if hp <= 0:
        message("Seu Digimon esta derrotado. Inicie a batalha para recuperar HP.")
        return
    if not battle_active:
        message("Toque em INICIAR BATALHA primeiro.")
        return
    if attack_cooldown > 0.0:
        message("Aguarde o proximo ataque.")
        return
    var enemy := find_nearest_enemy()
    if enemy == null:
        message("Nao ha inimigos por perto.")
        return
    if player.global_position.distance_to(enemy.global_position) > 3.6:
        message("Aproxime-se do inimigo para atacar.")
        return
    var damage := strength
    damage_enemy(enemy, damage)
    attack_cooldown = 0.65


func use_special_skill() -> void:
    if hp <= 0 or not battle_active:
        message("Inicie uma batalha antes de usar habilidade.")
        return
    if skill_cooldown > 0.0:
        message("Habilidade recarregando.")
        return
    if energy < 25:
        message("Energia insuficiente. A habilidade custa 25.")
        return
    var enemy := find_nearest_enemy()
    if enemy == null or player.global_position.distance_to(enemy.global_position) > 4.5:
        message("Nenhum inimigo ao alcance da habilidade.")
        return
    energy -= 25
    damage_enemy(enemy, strength * 2 + level * 2)
    skill_cooldown = 5.0
    update_interface()


func damage_enemy(enemy: Node3D, damage: int) -> void:
    if not is_instance_valid(enemy):
        return
    var enemy_hp := maxi(0, int(enemy.get_meta("hp", 1)) - damage)
    enemy.set_meta("hp", enemy_hp)
    var enemy_name := str(enemy.get_meta("enemy_name", "Inimigo"))
    var health_label := enemy.get_node_or_null("HealthLabel") as Label3D
    if is_instance_valid(health_label):
        health_label.text = "%s\nHP: %d/%d" % [enemy_name, enemy_hp, int(enemy.get_meta("max_hp", 1))]
    if enemy_hp <= 0:
        defeat_enemy(enemy)
    else:
        message("Voce causou %d de dano em %s!" % [damage, enemy_name])
    update_interface()


func defeat_enemy(enemy: Node3D) -> void:
    var enemy_name := str(enemy.get_meta("enemy_name", "Inimigo"))
    var reward := int(enemy.get_meta("reward", 10))
    var is_boss := bool(enemy.get_meta("is_boss", false))
    enemies.erase(enemy)
    defeated_enemy_names[enemy_name] = true
    enemy.queue_free()
    coins += reward
    kills += 1
    add_experience(100 if is_boss else 35)
    if is_boss:
        coins += 200
        add_experience(300)
        message("CHEFE DERROTADO! +200 moedas e grande recompensa de XP!")
    else:
        message("%s derrotado! +%d moedas e +35 XP." % [enemy_name, reward])
    if kills >= 3 and not quest_claimed:
        quest_label.text = "Missao concluida! Toque em RESGATAR RECOMPENSA."
    if enemies.is_empty():
        battle_active = false
        message("Todos os inimigos foram derrotados! Explore o mapa.")
    save_game()


func take_damage(amount: int) -> void:
    if hp <= 0:
        return
    hp = maxi(0, hp - amount)
    if hp <= 0:
        battle_active = false
        move_axis = Vector2.ZERO
        message("Seu Digimon foi derrotado! Toque em INICIAR BATALHA para recuperar HP.")
    else:
        message("Seu Digimon recebeu %d de dano. HP: %d" % [amount, hp])
    update_interface()


# -----------------------------------------------------------------------------
# TREINAMENTO, XP E EVOLUCAO
# -----------------------------------------------------------------------------

func train_digimon() -> void:
    if hp <= 0:
        message("Recupere seu Digimon antes de treinar.")
        return
    if energy < 10:
        message("Energia insuficiente para treinar.")
        return
    energy -= 10
    strength += 2
    defense += 1
    add_experience(25)
    message("Treinamento concluido! Forca +2, defesa +1 e +25 XP.")
    update_interface()


func add_experience(amount: int) -> void:
    experience += amount
    while level < 50 and experience >= level * 100:
        experience -= level * 100
        level += 1
        strength += 3
        defense += 1
        hp = mini(MAX_HP, hp + 20)
        energy = mini(MAX_ENERGY, energy + 20)
        message("SUBIU DE NIVEL! Agora voce esta no nivel %d." % level)
    var new_stage := "Rookie"
    if level >= 30:
        new_stage = "Mega"
    elif level >= 15:
        new_stage = "Ultimate"
    elif level >= 5:
        new_stage = "Champion"
    if new_stage != evolution_stage:
        evolution_stage = new_stage
        apply_evolution_visual()
        message("EVOLUCAO! Seu Digimon alcancou o estagio %s." % evolution_stage)
    update_interface()


# -----------------------------------------------------------------------------
# ENERGIA, FOME E ITENS
# -----------------------------------------------------------------------------

func update_survival(delta: float) -> void:
    energy_timer += delta
    hunger_timer += delta
    var changed := false
    if energy_timer >= 1.0:
        energy_timer -= 1.0
        var previous_energy := energy
        energy = mini(MAX_ENERGY, energy + 2)
        changed = changed or energy != previous_energy
    if hunger_timer >= 12.0:
        hunger_timer -= 12.0
        var previous_hunger := hunger
        hunger = maxi(0, hunger - 1)
        changed = changed or hunger != previous_hunger
        if hunger <= 0 and hp > 1:
            hp -= 1
            changed = true
    if changed:
        update_interface()


func use_potion() -> void:
    if int(inventory.get("potion", 0)) <= 0:
        message("Voce nao possui pocao.")
        return
    if hp >= MAX_HP:
        message("Seu HP ja esta cheio.")
        return
    inventory["potion"] = int(inventory["potion"]) - 1
    hp = mini(MAX_HP, hp + 40)
    message("Pocao utilizada! +40 HP.")
    update_interface()


func use_super_potion() -> void:
    if int(inventory.get("super_potion", 0)) <= 0:
        message("Voce nao possui super pocao.")
        return
    if hp >= MAX_HP:
        message("Seu HP ja esta cheio.")
        return
    inventory["super_potion"] = int(inventory["super_potion"]) - 1
    hp = mini(MAX_HP, hp + 100)
    message("Super pocao utilizada! HP recuperado.")
    update_interface()


func use_food() -> void:
    if int(inventory.get("food", 0)) <= 0:
        message("Voce nao possui comida.")
        return
    inventory["food"] = int(inventory["food"]) - 1
    hunger = mini(MAX_HUNGER, hunger + 35)
    energy = mini(MAX_ENERGY, energy + 10)
    message("Digimon alimentado! Fome e energia recuperadas.")
    update_interface()


func use_energy_drink() -> void:
    if int(inventory.get("energy_drink", 0)) <= 0:
        message("Voce nao possui bebida de energia.")
        return
    inventory["energy_drink"] = int(inventory["energy_drink"]) - 1
    energy = mini(MAX_ENERGY, energy + 50)
    message("Energia recuperada!")
    update_interface()


# -----------------------------------------------------------------------------
# LOJA E INVENTARIO
# -----------------------------------------------------------------------------

func toggle_shop() -> void:
    shop_open = not shop_open
    if is_instance_valid(shop_panel):
        shop_panel.visible = shop_open
    update_interface()


func buy_item(item_id: String, price: int, display_name: String) -> void:
    if coins < price:
        shop_message.text = "Moedas insuficientes!"
        return
    coins -= price
    inventory[item_id] = int(inventory.get(item_id, 0)) + 1
    shop_message.text = "Comprado: " + display_name
    update_interface()
    save_game()


func buy_potion() -> void:
    buy_item("potion", 20, "Pocao (+40 HP)")


func buy_super_potion() -> void:
    buy_item("super_potion", 45, "Super pocao (+100 HP)")


func buy_food() -> void:
    buy_item("food", 10, "Comida")


func buy_energy_drink() -> void:
    buy_item("energy_drink", 15, "Bebida de energia")


func claim_quest_reward() -> void:
    if kills < 3:
        message("Derrote 3 inimigos para concluir a missao.")
        return
    if quest_claimed:
        message("Voce ja resgatou essa recompensa.")
        return
    quest_claimed = true
    coins += 100
    add_experience(150)
    inventory["potion"] = int(inventory.get("potion", 0)) + 2
    quest_label.text = "Missao concluida! Recompensa resgatada."
    message("Missao concluida! +100 moedas, +150 XP e 2 pocoes.")
    update_interface()
    save_game()


# -----------------------------------------------------------------------------
# MINIJOGO
# -----------------------------------------------------------------------------

func start_minigame() -> void:
    minigame_active = true
    minigame_rewarded = false
    minigame_taps = 0
    minigame_label.text = "Toques: 0/10"
    message("Minijogo iniciado! Toque 10 vezes no botao MARCAR PONTO.")


func minigame_tap() -> void:
    if not minigame_active:
        message("Inicie o minijogo primeiro.")
        return
    minigame_taps += 1
    minigame_label.text = "Toques: %d/10" % minigame_taps
    if minigame_taps >= 10 and not minigame_rewarded:
        minigame_active = false
        minigame_rewarded = true
        coins += 25
        add_experience(50)
        message("Minijogo concluido! +25 moedas e +50 XP.")
        update_interface()
        save_game()


# -----------------------------------------------------------------------------
# INTERFACE ANDROID
# -----------------------------------------------------------------------------

func create_interface() -> void:
    var canvas := CanvasLayer.new()
    canvas.name = "GameUI"
    add_child(canvas)

    var hud := PanelContainer.new()
    hud.position = Vector2(12, 12)
    hud.custom_minimum_size = Vector2(310, 470)
    canvas.add_child(hud)

    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(305, 465)
    hud.add_child(scroll)

    var column := VBoxContainer.new()
    column.custom_minimum_size = Vector2(285, 650)
    scroll.add_child(column)

    var title := Label.new()
    title.text = "DIGIMON RPG 3D"
    title.add_theme_font_size_override("font_size", 22)
    column.add_child(title)

    stats_label = Label.new()
    stats_label.custom_minimum_size = Vector2(285, 145)
    column.add_child(stats_label)

    message_label = Label.new()
    message_label.text = "Aventure-se!"
    message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message_label.custom_minimum_size = Vector2(285, 48)
    column.add_child(message_label)

    add_ui_button(column, "INICIAR BATALHA", start_battle)
    add_ui_button(column, "ATACAR", attack_enemy)
    add_ui_button(column, "HABILIDADE ESPECIAL", use_special_skill)
    add_ui_button(column, "TREINAR", train_digimon)
    add_ui_button(column, "USAR POCAO", use_potion)
    add_ui_button(column, "ALIMENTAR", use_food)
    add_ui_button(column, "ABRIR LOJA", toggle_shop)
    add_ui_button(column, "INVENTARIO: BEBIDA", use_energy_drink)

    quest_label = Label.new()
    quest_label.text = "Missao: derrote 3 inimigos (0/3)."
    quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(quest_label)
    add_ui_button(column, "RESGATAR RECOMPENSA", claim_quest_reward)

    var mini_title := Label.new()
    mini_title.text = "MINIJOGO"
    column.add_child(mini_title)
    minigame_label = Label.new()
    minigame_label.text = "Toques: 0/10"
    column.add_child(minigame_label)
    add_ui_button(column, "INICIAR MINIJOGO", start_minigame)
    add_ui_button(column, "MARCAR PONTO", minigame_tap)

    create_movement_controls(canvas)
    create_shop_window(canvas)


func add_ui_button(parent: Node, button_text: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(270, 34)
    button.focus_mode = Control.FOCUS_NONE
    button.pressed.connect(action)
    parent.add_child(button)
    return button


func create_movement_controls(canvas: CanvasLayer) -> void:
    var panel := PanelContainer.new()
    panel.anchor_left = 1.0
    panel.anchor_top = 1.0
    panel.anchor_right = 1.0
    panel.anchor_bottom = 1.0
    panel.offset_left = -215
    panel.offset_top = -165
    panel.offset_right = -12
    panel.offset_bottom = -12
    canvas.add_child(panel)

    var grid := GridContainer.new()
    grid.columns = 3
    panel.add_child(grid)
    grid.add_child(Control.new())
    add_move_button(grid, "CIMA", Vector2(0, -1))
    grid.add_child(Control.new())
    add_move_button(grid, "ESQ", Vector2(-1, 0))
    add_move_button(grid, "BAIXO", Vector2(0, 1))
    add_move_button(grid, "DIR", Vector2(1, 0))


func add_move_button(parent: Node, text_value: String, axis: Vector2) -> void:
    var button := Button.new()
    button.text = text_value
    button.custom_minimum_size = Vector2(60, 55)
    button.focus_mode = Control.FOCUS_NONE
    button.button_down.connect(set_move_axis.bind(axis, true))
    button.button_up.connect(set_move_axis.bind(axis, false))
    parent.add_child(button)


func create_shop_window(canvas: CanvasLayer) -> void:
    shop_panel = PanelContainer.new()
    shop_panel.anchor_left = 0.5
    shop_panel.anchor_top = 0.5
    shop_panel.anchor_right = 0.5
    shop_panel.anchor_bottom = 0.5
    shop_panel.offset_left = -175
    shop_panel.offset_top = -190
    shop_panel.offset_right = 175
    shop_panel.offset_bottom = 190
    shop_panel.visible = false
    canvas.add_child(shop_panel)

    var column := VBoxContainer.new()
    shop_panel.add_child(column)
    var title := Label.new()
    title.text = "LOJA DE ITENS"
    title.add_theme_font_size_override("font_size", 22)
    column.add_child(title)

    shop_message = Label.new()
    shop_message.text = "Escolha um item para comprar."
    column.add_child(shop_message)

    add_ui_button(column, "POCAO - 20 MOEDAS", buy_potion)
    add_ui_button(column, "SUPER POCAO - 45 MOEDAS", buy_super_potion)
    add_ui_button(column, "COMIDA - 10 MOEDAS", buy_food)
    add_ui_button(column, "BEBIDA DE ENERGIA - 15", buy_energy_drink)
    add_ui_button(column, "FECHAR LOJA", toggle_shop)


func message(text_value: String) -> void:
    if is_instance_valid(message_label):
        message_label.text = text_value


func update_interface() -> void:
    if is_instance_valid(stats_label):
        stats_label.text = "Nivel: %d | XP: %d\nDigimon: %s\nHP: %d/%d | Energia: %d/%d\nFome: %d/%d\nForca: %d | Defesa: %d\nMoedas: %d\nPocao: %d | Super: %d | Comida: %d" % [
            level, experience, evolution_stage, hp, MAX_HP, energy, MAX_ENERGY,
            hunger, MAX_HUNGER, strength, defense, coins,
            int(inventory.get("potion", 0)), int(inventory.get("super_potion", 0)),
            int(inventory.get("food", 0))
        ]
    if is_instance_valid(quest_label):
        if quest_claimed:
            quest_label.text = "Missao: recompensa resgatada."
        else:
            quest_label.text = "Missao: derrote 3 inimigos (%d/3)." % mini(kills, 3)
    if is_instance_valid(inventory_label):
        inventory_label.text = str(inventory)


# -----------------------------------------------------------------------------
# SALVAMENTO AUTOMATICO
# -----------------------------------------------------------------------------

func save_game() -> void:
    var config := ConfigFile.new()
    config.set_value("player", "level", level)
    config.set_value("player", "experience", experience)
    config.set_value("player", "strength", strength)
    config.set_value("player", "defense", defense)
    config.set_value("player", "evolution_stage", evolution_stage)
    config.set_value("player", "hp", hp)
    config.set_value("player", "energy", energy)
    config.set_value("player", "hunger", hunger)
    config.set_value("player", "coins", coins)
    config.set_value("player", "kills", kills)
    config.set_value("player", "quest_claimed", quest_claimed)
    config.set_value("player", "position_x", player.position.x if is_instance_valid(player) else saved_player_position.x)
    config.set_value("player", "position_z", player.position.z if is_instance_valid(player) else saved_player_position.z)
    config.set_value("inventory", "items", inventory)
    config.set_value("world", "defeated_enemy_names", defeated_enemy_names)
    config.save(SAVE_PATH)


func load_game() -> void:
    var config := ConfigFile.new()
    var error := config.load(SAVE_PATH)
    if error != OK:
        return
    level = int(config.get_value("player", "level", 1))
    experience = int(config.get_value("player", "experience", 0))
    strength = int(config.get_value("player", "strength", 12))
    defense = int(config.get_value("player", "defense", 2))
    evolution_stage = str(config.get_value("player", "evolution_stage", "Rookie"))
    hp = clampi(int(config.get_value("player", "hp", MAX_HP)), 1, MAX_HP)
    energy = clampi(int(config.get_value("player", "energy", MAX_ENERGY)), 0, MAX_ENERGY)
    hunger = clampi(int(config.get_value("player", "hunger", MAX_HUNGER)), 0, MAX_HUNGER)
    coins = maxi(0, int(config.get_value("player", "coins", 30)))
    kills = maxi(0, int(config.get_value("player", "kills", 0)))
    quest_claimed = bool(config.get_value("player", "quest_claimed", false))
    saved_player_position = Vector3(
        float(config.get_value("player", "position_x", 0.0)),
        0.0,
        float(config.get_value("player", "position_z", 3.0))
    )
    var saved_inventory = config.get_value("inventory", "items", inventory)
    if saved_inventory is Dictionary:
        inventory = saved_inventory
    var saved_defeated = config.get_value("world", "defeated_enemy_names", {})
    if saved_defeated is Dictionary:
        defeated_enemy_names = saved_defeated

