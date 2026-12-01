
extends Node3D

var hunger = 100
var happiness = 100
var energy = 100
var level = 1

func _ready():
    create_world()
    create_digimon()
    create_camera()
    create_lighting()

func create_world():
    var floor = MeshInstance3D.new()
    var mesh = PlaneMesh.new()
    mesh.size = Vector2(20, 20)
    floor.mesh = mesh

    var material = StandardMaterial3D.new()
    material.albedo_color = Color(0.15, 0.45, 0.20)
    floor.material_override = material
    add_child(floor)

func create_digimon():
    var body = MeshInstance3D.new()
    var body_mesh = CapsuleMesh.new()
    body_mesh.radius = 0.65
    body_mesh.height = 1.5
    body.mesh = body_mesh
    body.position.y = 1.0

    var body_material = StandardMaterial3D.new()
    body_material.albedo_color = Color(0.1, 0.45, 0.95)
    body.material_override = body_material
    add_child(body)

    var head = MeshInstance3D.new()
    var head_mesh = SphereMesh.new()
    head_mesh.radius = 0.65
    head.mesh = head_mesh
    head.position = Vector3(0, 2.0, 0)
    head.material_override = body_material
    add_child(head)

    for side in [-1, 1]:
        var eye = MeshInstance3D.new()
        var eye_mesh = SphereMesh.new()
        eye_mesh.radius = 0.09
        eye.mesh = eye_mesh
        eye.position = Vector3(side * 0.22, 2.1, -0.55)

        var eye_material = StandardMaterial3D.new()
        eye_material.albedo_color = Color.BLACK
        eye.material_override = eye_material
        add_child(eye)

func create_camera():
    var camera = Camera3D.new()
    camera.position = Vector3(0, 3, 7)
    camera.look_at(Vector3(0, 1.3, 0), Vector3.UP)
    camera.current = true
    add_child(camera)

func create_lighting():
    var light = DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-45, -30, 0)
    light.light_energy = 1.5
    add_child(light)
