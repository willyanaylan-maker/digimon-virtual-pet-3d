
extends Node3D

const TrainingSystem = preload("res://scripts/training.gd")
const FeedingSystem = preload("res://systems/feeding.gd")
const EvolutionSystem = preload("res://systems/evolution.gd")
const BattleSystem = preload("res://systems/battle.gd")
const MinigameSystem = preload("res://systems/minigame.gd")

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


func _ready():
    print("DIGIMON: INICIANDO JOGO")

    create_world()
    create_digimon()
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
# DIGIMON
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
# CONTROLES DE MOVIMENTO
# =========================

func create_movement_button(container, button_text: String, direction: Vector2):
    var button = Button.new()

    button.text = button_text
    button.custom_minimum_size = Vector2(60, 60)

    button.button_down.connect(_on_move_button.bind(direction, true))
    button.button_up.connect(_on_move_button.bind(direction, false))

    container.add_child(button)


func _on_move_button(direction: Vector2, pressed: bool):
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
    panel.custom_minimum_size = Vector2(300, 450)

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

    # Painel de movimento no canto inferior direito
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

    # Primeira linha
    grid.add_child(Control.new())
    create_movement_button(grid, "CIMA", Vector2.UP)
    grid.add_child(Control.new())

    # Segunda linha
    create_movement_button(grid, "ESQ", Vector2.LEFT)
    create_movement_button(grid, "BAIXO", Vector2.DOWN)
    create_movement_button(grid, "DIR", Vector2.RIGHT)


# =========================
# ATUALIZAR INTERFACE
# =========================

func update_interface():
    stats_label.text = "Forca: %d\nFome: %d\nEnergia: %d\nNivel: %d\nXP: %d\nEstagio: %s" % [
        training.get_strength(),
        feeding.get_hunger(),
        feeding.get_energy(),
        evolution.get_level(),
        evolution.get_experience(),
        evolution.get_stage()
    ]

    battle_label.text = "Seu HP: %d | Inimigo HP: %d" % [
        battle.get_player_hp(),
        battle.get_enemy_hp()
    ]

    minigame_label.text = "Pontos: %d/10" % minigame.get_score()


# =========================
# TREINAMENTO
# =========================

func _on_train_pressed():
    if feeding.get_energy() < 10:
        message_label.text = "Seu Digimon precisa comer!"
        return

    training.train()
    feeding.energy -= 10

    message_label.text = evolution.gain_experience(25)
    update_interface()


# =========================
# ALIMENTACAO
# =========================

func _on_feed_pressed():
    message_label.text = feeding.feed()
    update_interface()


# =========================
# BATALHA
# =========================

func _on_start_battle():
    battle.reset_battle()
    battle_active = true

    message_label.text = "Uma batalha comecou!"
    update_interface()


func _on_attack_pressed():
    if not battle_active:
        message_label.text = "Inicie uma batalha primeiro!"
        return

    if battle.is_finished():
        battle_active = false
        message_label.text = "Inicie outra batalha!"
        return

    if feeding.get_energy() < 10:
        message_label.text = "Sem energia para lutar!"
        return

    feeding.energy -= 10

    message_label.text = battle.attack(training.get_strength())

    if battle.is_finished():
        battle_active = false

        if battle.get_enemy_hp() <= 0:
            message_label.text += "\n" + evolution.gain_experience(50)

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
# ANIMACAO
# =========================

func _process(delta):
    animation_time += delta

    if is_instance_valid(digimon_body):
        digimon_body.position.y = 1.0 + sin(animation_time * 3.0) * 0.08

    if is_instance_valid(digimon_head):
        digimon_head.position.y = 2.0 + sin(animation_time * 3.0) * 0.08
        digimon_head.rotation.y = sin(animation_time * 1.5) * 0.12
