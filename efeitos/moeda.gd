class_name Moeda
extends Node2D
## Moeda (ouro) ou gota de Essência (modo história) que os inimigos derrubam.
## Otimizado: o valor é agrupado em poucas moedas, todas as moedas do chão
## são limitadas e a referência do jogador é guardada (nada de busca a cada quadro).

const MAX_NO_CHAO := 40
static var _no_chao := 0
static var _jogador: Node2D

var valor := 1
var _vel := Vector2.ZERO
var _altura := 0.0
var _vel_altura := 0.0
var _tempo := 0.0
var _sprite: AnimatedSprite2D


## Solta 'total' de ouro dividido em no máximo 4 moedas
static func soltar_total(pai: Node, posicao: Vector2, total: int) -> void:
	if total <= 0:
		return
	var n := clampi(total, 1, 4)
	if _no_chao > MAX_NO_CHAO:
		# chão lotado: entra direto no bolso
		Jogo.ganhar_ouro(total)
		return
	var base := total / n
	var resto := total - base * n
	for i in n:
		soltar(pai, posicao, base + (1 if i < resto else 0))


static func soltar(pai: Node, posicao: Vector2, valor_ := 1) -> void:
	var m := Moeda.new()
	m.valor = valor_
	pai.add_child(m)
	m.global_position = posicao


func _ready() -> void:
	_no_chao += 1
	z_index = 2
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = Quadros.tira("res://efeitos/moeda.png", Vector2i(16, 16), 12.0, true)
	_sprite.scale = Vector2.ONE * Jogo.ESCALA_PIXEL * (1.0 + minf(valor, 10) * 0.04)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if Jogo.modo == "historia":
		_sprite.modulate = Color(1.0, 0.35, 0.4)
	_sprite.play("default")
	_sprite.frame = randi() % 6
	add_child(_sprite)
	_vel = Vector2.from_angle(randf() * TAU) * randf_range(40, 110)
	_vel_altura = randf_range(140, 220)


func _exit_tree() -> void:
	_no_chao -= 1


func _process(delta: float) -> void:
	_tempo += delta
	if _vel_altura != 0.0 or _altura > 0.0:
		_vel_altura -= 600.0 * delta
		_altura = maxf(0.0, _altura + _vel_altura * delta)
		if _altura == 0.0:
			_vel_altura = -_vel_altura * 0.35 if absf(_vel_altura) > 60 else 0.0
		global_position += _vel * delta
		_vel = _vel.move_toward(Vector2.ZERO, 200 * delta)
	_sprite.position.y = -_altura
	if _jogador == null or not is_instance_valid(_jogador):
		_jogador = get_tree().get_first_node_in_group("player")
		if _jogador == null:
			return
	if _jogador.morto:
		return
	var d := global_position.distance_to(_jogador.global_position)
	# depois de um tempo, todas vão sozinhas até o jogador
	var ima := 130.0 if _tempo < 6.0 else 9999.0
	if d < ima and _tempo > 0.35:
		global_position = global_position.move_toward(_jogador.global_position, maxf(520.0 - d * 2.0, 380.0) * delta)
	if d < 24.0 and _tempo > 0.35:
		Jogo.ganhar_ouro(valor)
		queue_free()
