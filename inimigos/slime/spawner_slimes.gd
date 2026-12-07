extends Node2D

@export var slime_scene: PackedScene

@export var intervalo_spawn := 2.5
@export var max_slimes := 8

@export var distancia_minima_do_player := 700.0
@export var distancia_maxima_do_player := 1100.0

@export var margem_fora_da_camera := 120.0
@export var tentativas_por_spawn := 40

# Limites do mundo
@export var limite_min_x := -32000.0
@export var limite_max_x := 32000.0
@export var limite_min_y := -32000.0
@export var limite_max_y := 32000.0

# Limites da área inicial dos slimes
@export var area_slime_min_x := -18475.0
@export var area_slime_max_x := 18475.0
@export var area_slime_min_y := -18475.0
@export var area_slime_max_y := 18475.0

@onready var timer: Timer = $Timer

var rng := RandomNumberGenerator.new()
var jogador: Node2D
var camera: Camera2D
var mapa_carregado := false


func _ready():
	rng.randomize()

	jogador = get_tree().get_first_node_in_group("player")
	camera = get_viewport().get_camera_2d()

	timer.wait_time = intervalo_spawn
	timer.timeout.connect(_on_timer_timeout)

	# Procura o gerador do mapa
	var mapa = get_tree().get_first_node_in_group("mapa1")

	if mapa:
		mapa.mapa_carregado.connect(_iniciar_spawn)
	else:
		print("Gerador do mapa não encontrado.")


func _iniciar_spawn():
	if mapa_carregado:
		return

	mapa_carregado = true
	timer.start()


func _on_timer_timeout():

	# Segurança: não permite spawn antes do mapa terminar
	if not mapa_carregado:
		return

	if slime_scene == null:
		print("Slime scene não definida.")
		return

	if jogador == null:
		jogador = get_tree().get_first_node_in_group("player")
		if jogador == null:
			return

	if camera == null:
		camera = get_viewport().get_camera_2d()
		if camera == null:
			return

	if get_tree().get_nodes_in_group("slimes").size() >= max_slimes:
		return

	var posicao := _gerar_posicao_fora_da_camera()

	if posicao == Vector2.INF:
		return

	var slime = slime_scene.instantiate()
	add_child(slime)
	slime.global_position = posicao

	# Para contar quantos slimes vivos existem
	slime.add_to_group("slimes")


func _gerar_posicao_fora_da_camera() -> Vector2:

	var visible_size := get_viewport().get_visible_rect().size * camera.zoom

	var camera_rect := Rect2(
		camera.global_position - (visible_size / 2.0),
		visible_size
	).grow(margem_fora_da_camera)

	for i in range(tentativas_por_spawn):

		var angulo := rng.randf_range(0.0, TAU)

		var distancia := rng.randf_range(
			distancia_minima_do_player,
			distancia_maxima_do_player
		)

		var pos := jogador.global_position + Vector2(
			cos(angulo),
			sin(angulo)
		) * distancia

		# Não permite nascer dentro da câmera
		if camera_rect.has_point(pos):
			continue

		# Limites do mundo
		if pos.x < limite_min_x or pos.x > limite_max_x:
			continue

		if pos.y < limite_min_y or pos.y > limite_max_y:
			continue

		# Limites da área inicial dos slimes
		if pos.x < area_slime_min_x or pos.x > area_slime_max_x:
			continue

		if pos.y < area_slime_min_y or pos.y > area_slime_max_y:
			continue

		return pos

	return Vector2.INF
