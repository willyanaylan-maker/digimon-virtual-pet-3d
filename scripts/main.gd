
extends Node3D

const TrainingSystem = preload("res://scripts/training.gd")
const FeedingSystem = preload("res://systems/feeding.gd")
const EvolutionSystem = preload("res://systems/evolution.gd")
const BattleSystem = preload("res://systems/battle.gd")
const MinigameSystem = preload("res://systems/minigame.gd")

const MAX_ENERGY := 100
const ENERGY_RECOVERY := 2
const ENERGY_RECOVERY_INTERVAL := 1.0

const PLAYER_MAX_HP := 100
const ENEMY_DAMAGE := 8
const ENEMY_ATTACK_INTERVAL := 1.5
const ENEMY_SPEED := 1.6
const ENEMY_ATTACK_DISTANCE := 1.7
const ENEMY_DETECTION_DISTANCE := 10.0

const POTION_PRICE := 20
const POTION_HEAL := 30

var training = TrainingSystem.new()
var feeding = FeedingSystem.new()
var evolution = EvolutionSystem.new()
var battle = BattleSystem.new()
var minigame = MinigameSystem.new()

var digimon_root: Node3D
var digimon_body: MeshInstance3D
var digimon_head: MeshInstance3D
var game_camera: Camera3D

var animation_time := 0.0
var move_speed := 4.0
var energy_recovery_timer := 0.0

var player_hp := PLAYER_MAX_HP
var coins := 30
var potions := 1

var move_up := false
var move_down := false
var move_left := false
var move_right := false

var stats_label: Label
var message_label: Label
var battle_label: Label
var minigame_label: Label

var battle_active := false
var minigame_rewarded := false

var enemies: Array[Node3D] = []


func _ready():
    print("DIGIMON: INICIANDO JOGO")

    create_world()
    create_digimon()
    create_enemies()
    create_camera()
    create_lighting()
    create_interface()

    update_interface()

    print("DIGIMON: JOGO INICIADO")


# =========================
# MUNDO
# =========================

func create_world():
    var world_env = WorldEnvironment.new()
    var environment = Environment.new()

    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.35, 0.65, 0.95)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color.WHITE
    environment.ambient_light_energy = 1.0

    world_env.environment = environment
    add_child(world_env)

    var floor = MeshInstance3D.new()
    var mesh = PlaneMesh.new()
    mesh.size = Vector2(30, 30)
    floor.mesh = mesh

    var grass = StandardMaterial3D.new()
    grass.albedo_color = Color(0.12, 0.42, 0.16)
    floor.material_override = grass
    floor.position.y = -0.05
    add_child(floor)

    create_tree(Vector3(-6, 0, -4))
    create_tree(Vector3(6, 0, -5))
    create_tree(Vector3(-8, 0, 3))
    create_tree(Vector3(8, 0, 3))

    create_rock(Vector3(-3, 0, 3))
    create_rock(Vector3(4, 0, 2))


func create_tree(tree_position: Vector3):
    var trunk = MeshInstance3D.new()
    var trunk_mesh = CylinderMesh.new()

    trunk_mesh.top_radius = 0.22
    trunk_mesh.bottom_radius = 0.35
    trunk_mesh.height = 1.8
    trunk.mesh = trunk_mesh

    var trunk_material = StandardMaterial3D.new()
    trunk_material.albedo_color = Color(0.35, 0.18, 0.08)

    trunk.material_override = trunk_material
    trunk.position = tree_position + Vector3(0, 0.9, 0)
    add_child(trunk)

    var leaves = MeshInstance3D.new()
    var leaves_mesh = SphereMesh.new()

    leaves_mesh.radius = 1.0
    leaves.mesh = leaves_mesh

    var leaves_material = StandardMaterial3D.new()
    leaves_material.albedo_color = Color(0.05, 0.35, 0.08)

    leaves.material_override = leaves_material
    leaves.scale = Vector3(1.2, 1.4, 1.2)
    leaves.position = tree_position + Vector3(0, 2.3, 0)
    add_child(leaves)


func create_rock(rock_position: Vector3):
    var rock = MeshInstance3D.new()
    var rock_mesh = SphereMesh.new()

    rock_mesh.radius = 0.5
    rock.mesh = rock_mesh

    var rock_material = StandardMaterial3D.new()
    rock_material.albedo_color = Color(0.35, 0.38, 0.40)

    rock.material_override = rock_material
    rock.scale = Vector3(1.4, 0.8, 1.1)
    rock.position = rock_position + Vector3(0, 0.3, 0)

    add_child(rock)


# =========================
# DIGIMON DO JOGADOR
# =========================

func create_digimon():
    digimon_root = Node3D.new()
    add_child(digimon_root)

    var body = MeshInstance3D.new()
    var body_mesh = CapsuleMesh.new()

    body_mesh.radius = 0.65
    body_mesh.height = 1.5

    body.mesh = body_mesh
    body.position.y = 1.0

    var body_material = StandardMaterial3D.new()
    body_material.albedo_color = Color(0.1, 0.45, 0.95)

    body.material_override = body_material
    digimon_root.add_child(body)

    var head = MeshInstance3D.new()
    var head_mesh = SphereMesh.new()

    head_mesh.radius = 0.65
    head.mesh = head_mesh
    head.position = Vector3(0, 2.0, 0)
    head.material_override = body_material

    digimon_root.add_child(head)

    digimon_body = body
    digimon_head = head

    for side in [-1, 1]:
        var eye = MeshInstance3D.new()
        var eye_mesh = SphereMesh.new()

        eye_mesh.radius = 0.09
        eye.mesh = eye_mesh
        eye.position = Vector3(side * 0.22, 2.1, -0.55)

        var eye_material = StandardMaterial3D.new()
        eye_material.albedo_color = Color.BLACK

        eye.material_override = eye_material
        digimon_root.add_child(eye)


# =========================
# INIMIGOS
# =========================

func create_enemies():
    create_enemy(Vector3(3, 0, -3), "Goblimon", Color(0.85, 0.15, 0.12))
    create_enemy(Vector3(-5, 0, -5), "Betamon", Color(0.1, 0.8, 0.35))
    create_enemy(Vector3(5, 0, 5), "Dracomon", Color(0.9, 0.45, 0.05))


func create_enemy(enemy_position: Vector3, enemy_name: String, enemy_color: Color):
    var enemy = Node3D.new()
    enemy.position = enemy_position
    enemy.set_meta("hp", 60)
    enemy.set_meta("enemy_name", enemy_name)
    enemy.set_meta("attack_timer", ENEMY_ATTACK_INTERVAL)

    var body = MeshInstance3D.new()
    var body_mesh = SphereMesh.new()

    body_mesh.radius = 0.75
    body.mesh = body_mesh

    var material = StandardMaterial3D.new()
    material.albedo_color = enemy_color

    body.material_override = material
    body.position.y = 0.9
    enemy.add_child(body)

    var head = MeshInstance3D.new()
    var head_mesh = SphereMesh.new()

    head_mesh.radius = 0.45
    head.mesh = head_mesh
    head.position.y = 1.65
    head.material_override = material

    enemy.add_child(head)

    var health_label = Label3D.new()
    health_label.name = "HealthLabel"
    health_label.text = enemy_name + "\nHP: 60"
    health_label.position.y = 2.5
    health_label.font_size = 48
    health_label.pixel_size = 0.005

    enemy.add_child(health_label)

    add_child(enemy)
    enemies.append(enemy)


# =========================
# INTELIGENCIA DOS INIMIGOS
# =========================

func update_enemy_ai(delta):
    if not battle_active or player_hp <= 0:
        return

    if not is_instance_valid(digimon_root):
        return

    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy):
            continue

        var distance = enemy.global_position.distance_to(
            digimon_root.global_position
        )

        if distance > ENEMY_DETECTION_DISTANCE:
            continue

        var direction = digimon_root.global_position - enemy.global_position
        direction.y = 0

        if distance > ENEMY_ATTACK_DISTANCE:
            direction = direction.normalized()

            enemy.global_position += direction * ENEMY_SPEED * delta

            enemy.look_at(
                Vector3(
                    digimon_root.global_position.x,
                    enemy.global_position.y,
                    digimon_root.global_position.z
                ),
                Vector3.UP
            )

        else:
            var attack_timer = float(enemy.get_meta("attack_timer"))
            attack_timer -= delta

            if attack_timer <= 0.0:
                player_take_damage(ENEMY_DAMAGE)
                attack_timer = ENEMY_ATTACK_INTERVAL

            enemy.set_meta("attack_timer", attack_timer)


# =========================
# VIDA DO JOGADOR
# =========================

func player_take_damage(amount: int):
    if player_hp <= 0:
        return

    player_hp = maxi(0, player_hp - amount)

    update_interface()

    if player_hp <= 0:
        battle_active = false

        move_up = false
        move_down = false
        move_left = false
        move_right = false

        message_label.text = "SEU DIGIMON FOI DERROTADO!\nToque em INICIAR BATALHA para continuar."
    else:
        message_label.text = "Seu Digimon recebeu %d de dano!" % amount


# =========================
# LOJA E POCOES
# =========================

func _on_buy_potion():
    if coins < POTION_PRICE:
        message_label.text = "Moedas insuficientes! A pocao custa 20 moedas."
        return

    coins -= POTION_PRICE
    potions += 1

    message_label.text = "Voce comprou uma pocao!\nPocoes: %d" % potions

    update_interface()


func _on_use_potion():
    if potions <= 0:
        message_label.text = "Voce nao possui pocoes!"
        return

    if player_hp >= PLAYER_MAX_HP:
        message_label.text = "Seu Digimon ja esta com HP cheio!"
        return

    potions -= 1
    player_hp = mini(PLAYER_MAX_HP, player_hp + POTION_HEAL)

    message_label.text = "Pocao utilizada! +30 HP."

    update_interface()


# =========================
# CAMERA
# =========================

func create_camera():
    game_camera = Camera3D.new()
    game_camera.position = Vector3(0, 4, 7)
    game_camera.current = true

    add_child(game_camera)

    game_camera.look_at(Vector3(0, 1.3, 0), Vector3.UP)


func update_camera(delta):
    if not is_instance_valid(game_camera):
        return

    if not is_instance_valid(digimon_root):
        return

    var target_position = digimon_root.global_position + Vector3(0, 4, 7)

    game_camera.global_position = game_camera.global_position.lerp(
        target_position,
        minf(delta * 5.0, 1.0)
    )

    game_camera.look_at(
        digimon_root.global_position + Vector3(0, 1.2, 0),
        Vector3.UP
    )


# =========================
# ILUMINACAO
# =========================

func create_lighting():
    var light = DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-45, -30, 0)
    light.light_energy = 1.5
    add_child(light)


# =========================
# CONTROLES
# =========================

func create_movement_button(container, button_text: String, direction: Vector2):
    var button = Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(60, 60)

    button.button_down.connect(_on_move_button.bind(direction, true))
    button.button_up.connect(_on_move_button.bind(direction, false))

    container.add_child(button)


func _on_move_button(direction: Vector2, pressed: bool):
    if player_hp <= 0:
        return

    if direction == Vector2.UP:
        move_up = pressed
    elif direction == Vector2.DOWN:
        move_down = pressed
    elif direction == Vector2.LEFT:
        move_left = pressed
    elif direction == Vector2.RIGHT:
        move_right = pressed


func _physics_process(delta):
    if not is_instance_valid(digimon_root):
        return

    if player_hp > 0:
        var horizontal := 0.0
        var vertical := 0.0

        if move_right:
            horizontal += 1.0
        if move_left:
            horizontal -= 1.0
        if move_down:
            vertical += 1.0
        if move_up:
            vertical -= 1.0

        var direction = Vector3(horizontal, 0, vertical)

        if direction.length() > 0:
            direction = direction.normalized()

            digimon_root.position += direction * move_speed * delta

            digimon_root.position.x = clampf(digimon_root.position.x, -13.0, 13.0)
            digimon_root.position.z = clampf(digimon_root.position.z, -13.0, 13.0)

            digimon_root.rotation.y = atan2(direction.x, -direction.z)

    update_camera(delta)


# =========================
# INTERFACE
# =========================

func create_interface():
    var canvas = CanvasLayer.new()
    add_child(canvas)

    var panel = PanelContainer.new()
    panel.position = Vector2(15, 15)
    panel.custom_minimum_size = Vector2(300, 500)
    canvas.add_child(panel)

    var layout = VBoxContainer.new()
    panel.add_child(layout)

    var title = Label.new()
    title.text = "DIGIMON VIRTUAL PET"
    layout.add_child(title)

    stats_label = Label.new()
    layout.add_child(stats_label)

    message_label = Label.new()
    message_label.text = "Seu Digimon esta pronto!"
    layout.add_child(message_label)

    var train_button = Button.new()
    train_button.text = "TREINAR"
    train_button.pressed.connect(_on_train_pressed)
    layout.add_child(train_button)

    var feed_button = Button.new()
    feed_button.text = "COMER"
    feed_button.pressed.connect(_on_feed_pressed)
    layout.add_child(feed_button)

    var start_button = Button.new()
    start_button.text = "INICIAR BATALHA"
    start_button.pressed.connect(_on_start_battle)
    layout.add_child(start_button)

    var attack_button = Button.new()
    attack_button.text = "ATACAR"
    attack_button.pressed.connect(_on_attack_pressed)
    layout.add_child(attack_button)

    battle_label = Label.new()
    layout.add_child(battle_label)

    var shop_title = Label.new()
    shop_title.text = "LOJA DE ITENS"
    layout.add_child(shop_title)

    var buy_potion_button = Button.new()
    buy_potion_button.text = "COMPRAR POCAO - 20 MOEDAS"
    buy_potion_button.pressed.connect(_on_buy_potion)
    layout.add_child(buy_potion_button)

    var use_potion_button = Button.new()
    use_potion_button.text = "USAR POCAO (+30 HP)"
    use_potion_button.pressed.connect(_on_use_potion)
    layout.add_child(use_potion_button)

    var minigame_title = Label.new()
    minigame_title.text = "MINIJOGO DE REFLEXOS"
    layout.add_child(minigame_title)

    minigame_label = Label.new()
    layout.add_child(minigame_label)

    var start_game_button = Button.new()
    start_game_button.text = "INICIAR MINIJOGO"
    start_game_button.pressed.connect(_on_start_minigame)
    layout.add_child(start_game_button)

    var tap_button = Button.new()
    tap_button.text = "TOCAR E MARCAR PONTOS"
    tap_button.pressed.connect(_on_minigame_tap)
    layout.add_child(tap_button)

    # CONTROLES DE MOVIMENTO

    var movement_panel = PanelContainer.new()

    movement_panel.anchor_left = 1.0
    movement_panel.anchor_top = 1.0
    movement_panel.anchor_right = 1.0
    movement_panel.anchor_bottom = 1.0

    movement_panel.offset_left = -220
    movement_panel.offset_top = -155
    movement_panel.offset_right = -15
    movement_panel.offset_bottom = -15

    canvas.add_child(movement_panel)

    var grid = GridContainer.new()
    grid.columns = 3
    movement_panel.add_child(grid)

    grid.add_child(Control.new())
    create_movement_button(grid, "CIMA", Vector2.UP)
    grid.add_child(Control.new())

    create_movement_button(grid, "ESQ", Vector2.LEFT)
    create_movement_button(grid, "BAIXO", Vector2.DOWN)
    create_movement_button(grid, "DIR", Vector2.RIGHT)


# =========================
# ENERGIA AUTOMATICA
# =========================

func recover_energy(delta):
    energy_recovery_timer += delta

    if energy_recovery_timer < ENERGY_RECOVERY_INTERVAL:
        return

    energy_recovery_timer -= ENERGY_RECOVERY_INTERVAL

    var current_energy = feeding.get_energy()

    if current_energy < MAX_ENERGY:
        feeding.energy = mini(
            MAX_ENERGY,
            current_energy + ENERGY_RECOVERY
        )

        update_interface()


func spend_energy(amount: int) -> bool:
    var current_energy = feeding.get_energy()

    if current_energy < amount:
        return false

    feeding.energy = current_energy - amount
    update_interface()

    return true


# =========================
# INTERFACE E STATUS
# =========================

func update_interface():
    if not is_instance_valid(stats_label):
        return

    stats_label.text = "HP: %d/%d\nForca: %d\nFome: %d\nEnergia: %d/%d\nNivel: %d\nXP: %d\nEstagio: %s\nMoedas: %d\nPocoes: %d" % [
        player_hp,
        PLAYER_MAX_HP,
        training.get_strength(),
        feeding.get_hunger(),
        feeding.get_energy(),
        MAX_ENERGY,
        evolution.get_level(),
        evolution.get_experience(),
        evolution.get_stage(),
        coins,
        potions
    ]

    battle_label.text = "Inimigos restantes: %d" % enemies.size()
    minigame_label.text = "Pontos: %d/10" % minigame.get_score()


# =========================
# TREINAMENTO
# =========================

func _on_train_pressed():
    if player_hp <= 0:
        message_label.text = "Seu Digimon foi derrotado!"
        return

    if not spend_energy(10):
        message_label.text = "Sem energia! Aguarde recuperar."
        return

    training.train()

    message_label.text = evolution.gain_experience(25)
    update_interface()


# =========================
# ALIMENTACAO
# =========================

func _on_feed_pressed():
    message_label.text = feeding.feed()
    update_interface()


# =========================
# INICIAR BATALHA
# =========================

func _on_start_battle():
    if enemies.is_empty():
        message_label.text = "Nao existem inimigos no mapa!"
        return

    if player_hp <= 0:
        player_hp = PLAYER_MAX_HP
        message_label.text = "Seu Digimon recuperou toda a vida!"
    else:
        message_label.text = "Batalha iniciada! Os inimigos estao vindo!"

    battle_active = true
    update_interface()


# =========================
# ATACAR INIMIGO
# =========================

func _on_attack_pressed():
    if player_hp <= 0:
        message_label.text = "Seu Digimon foi derrotado!"
        return

    if not battle_active:
        message_label.text = "Toque em INICIAR BATALHA primeiro!"
        return

    if not is_instance_valid(digimon_root):
        return

    var nearest_enemy: Node3D = null
    var nearest_distance := INF

    for enemy in enemies:
        if not is_instance_valid(enemy):
            continue

        var distance = digimon_root.global_position.distance_to(
            enemy.global_position
        )

        if distance < nearest_distance:
            nearest_distance = distance
            nearest_enemy = enemy

    if nearest_enemy == null:
        message_label.text = "Todos os inimigos foram derrotados!"
        battle_active = false
        return

    if nearest_distance > 3.5:
        message_label.text = "Aproxime-se do inimigo para atacar!"
        return

    if not spend_energy(10):
        message_label.text = "Sem energia para atacar! Aguarde recuperar."
        return

    var enemy_hp = int(nearest_enemy.get_meta("hp"))
    var damage = maxi(10, training.get_strength())

    enemy_hp = maxi(0, enemy_hp - damage)
    nearest_enemy.set_meta("hp", enemy_hp)

    var health_label = nearest_enemy.get_node_or_null("HealthLabel") as Label3D
    var enemy_name = str(nearest_enemy.get_meta("enemy_name"))

    if enemy_hp <= 0:
        coins += 10

        message_label.text = enemy_name + " foi derrotado!\n+50 XP\n+10 moedas"

        enemies.erase(nearest_enemy)
        nearest_enemy.queue_free()

        message_label.text += "\n" + evolution.gain_experience(50)

        if enemies.is_empty():
            battle_active = false
            message_label.text += "\nVoce venceu todas as batalhas!"

    else:
        if is_instance_valid(health_label):
            health_label.text = enemy_name + "\nHP: " + str(enemy_hp)

        message_label.text = "Voce causou %d de dano em %s!" % [
            damage,
            enemy_name
        ]

    update_interface()


# =========================
# MINIJOGO
# =========================

func _on_start_minigame():
    minigame_rewarded = false
    message_label.text = minigame.start_game()
    update_interface()


func _on_minigame_tap():
    message_label.text = minigame.tap()

    if minigame.is_finished() and not minigame_rewarded:
        minigame_rewarded = true
        message_label.text += "\n" + evolution.gain_experience(50)

    update_interface()


# =========================
# ANIMACAO E SISTEMAS
# =========================

func _process(delta):
    animation_time += delta

    recover_energy(delta)
    update_enemy_ai(delta)

    if is_instance_valid(digimon_body):
        digimon_body.position.y = 1.0 + sin(animation_time * 3.0) * 0.08

    if is_instance_valid(digimon_head):
        digimon_head.position.y = 2.0 + sin(animation_time * 1.5) * 0.12
