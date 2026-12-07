extends Control
## Tela de atributos (aperte Q). Cada nível dá 1 ponto:
## PODER = +1 de dano · TAMANHO = +15 de vida máxima · DESTREZA = mais rápido e recarga menor.

@onready var moldura: TextureRect = $moldura
@onready var rank_poder: Label = $moldura/rankpoder
@onready var rank_tamanho: Label = $moldura/ranktamanho
@onready var rank_destreza: Label = $moldura/rankdestreza
@onready var nao_alocado: Label = $moldura/naoalocado
@onready var up_poder: Button = $moldura/uppoder
@onready var up_tamanho: Button = $moldura/uptamanho
@onready var up_destreza: Button = $moldura/updestreza

var player


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	up_poder.pressed.connect(func(): _subir("poder"))
	up_tamanho.pressed.connect(func(): _subir("tamanho"))
	up_destreza.pressed.connect(func(): _subir("destreza"))
	for b in [up_poder, up_tamanho, up_destreza]:
		b.focus_mode = Control.FOCUS_NONE
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	if player and player.has_signal("atributos_atualizados"):
		player.atributos_atualizados.connect(_atualizar)
	_atualizar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("atributos"):
		visible = not visible
		_atualizar()
		get_viewport().set_input_as_handled()


func _subir(nome: String) -> void:
	if player and player.subir_atributo(nome):
		_atualizar()


func _atualizar() -> void:
	if player == null or not is_instance_valid(player):
		return
	rank_poder.text = "RANK : %d" % player.poder
	rank_tamanho.text = "RANK : %d" % player.tamanho
	rank_destreza.text = "RANK : %d" % player.destreza
	nao_alocado.text = "pontos não alocados : %d" % player.pontos
	var tem: bool = player.pontos > 0
	for b in [up_poder, up_tamanho, up_destreza]:
		b.disabled = not tem
