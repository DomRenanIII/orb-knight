extends Node2D
## Mapa principal: chão de grama, limites do mundo, castelo, ondas e construção.

signal mapa_carregado

@export var tamanho_mundo := 4800.0 # largura/altura do mundo em pixels
@export var posicao_castelo := Vector2.ZERO

@onready var knight: CharacterBody2D = $knight
@onready var decoracao: Node2D = $"Decoraçao"

var gerenciador: GerenciadorOndas
var construtor: Construtor
var grade: GradeDefesa


func _ready() -> void:
	Jogo.modo = "defesa"
	if knight != null:
		knight.set_physics_process(false)
	_criar_chao()
	_criar_limites()
	grade = GradeDefesa.new()
	grade.name = "Grade"
	grade.add_to_group("grade")
	grade.iniciar(posicao_castelo)
	add_child(grade)
	if decoracao and decoracao.has_method("gerar_decoracao"):
		decoracao.grade = grade
		decoracao.gerar_decoracao(Rect2(-tamanho_mundo / 2, -tamanho_mundo / 2, tamanho_mundo, tamanho_mundo), posicao_castelo)
	PosProcesso.adicionar(self)

	gerenciador = GerenciadorOndas.new()
	gerenciador.name = "GerenciadorOndas"
	gerenciador.limite_mundo = Rect2(-tamanho_mundo / 2 + 60, -tamanho_mundo / 2 + 60, tamanho_mundo - 120, tamanho_mundo - 120)
	gerenciador.grade = grade
	add_child(gerenciador)
	construtor = Construtor.new()
	construtor.name = "Construtor"
	construtor.gerenciador = gerenciador
	construtor.grade = grade
	add_child(construtor)
	var menu = load("res://UI/menu_jogo.gd").new()
	menu.name = "MenuJogo"
	add_child(menu)

	# espera um pouquinho para a tela de transição aparecer
	await get_tree().create_timer(0.6).timeout
	gerenciador.iniciar(posicao_castelo)
	if knight != null:
		knight.set_physics_process(true)
		var cam := knight.get_node_or_null("Camera2D") as Camera2D
		if cam:
			var m := int(tamanho_mundo / 2)
			cam.limit_left = -m
			cam.limit_top = -m
			cam.limit_right = m
			cam.limit_bottom = m
	print("MAPA CARREGADO!")
	mapa_carregado.emit()


func _criar_chao() -> void:
	var chao := Sprite2D.new()
	chao.name = "Chao"
	chao.texture = load("res://mapa1/novo/grama.png")
	chao.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chao.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	chao.region_enabled = true
	var px := tamanho_mundo / Jogo.ESCALA_PIXEL
	chao.region_rect = Rect2(0, 0, px, px)
	chao.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	chao.z_index = -10
	add_child(chao)
	move_child(chao, 0)


func _criar_limites() -> void:
	var corpo := StaticBody2D.new()
	corpo.name = "LimitesDoMundo"
	corpo.collision_layer = Jogo.CAMADA_CENARIO
	corpo.collision_mask = 0
	var m := tamanho_mundo / 2.0
	var esp := 200.0
	for r in [Rect2(-m - esp, -m - esp, tamanho_mundo + esp * 2, esp), Rect2(-m - esp, m, tamanho_mundo + esp * 2, esp),
			Rect2(-m - esp, -m, esp, tamanho_mundo), Rect2(m, -m, esp, tamanho_mundo)]:
		var c := CollisionShape2D.new()
		var forma := RectangleShape2D.new()
		forma.size = r.size
		c.shape = forma
		c.position = r.get_center()
		corpo.add_child(c)
	add_child(corpo)
