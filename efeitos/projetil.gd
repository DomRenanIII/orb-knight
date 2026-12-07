class_name Projetil
extends Area2D
## Projéteis: bola de fogo (mago), orbes e estilhaços das torres, pedra da catapulta
## e a maldição do espectro (que vai no jogador).

var direcao := Vector2.RIGHT
var velocidade := 420.0
var dano := 3
var dano_area := 0
var raio_area := 0.0
var alcance := 520.0
var efeito_final := "impacto"
var alvo: Node2D = null
var perfura := false
var efeitos := {}          # efeitos aplicados nos inimigos atingidos (lento, queimar)
var dono: Node = null
var contra_jogador := false # maldição do espectro
var efeitos_jogador := {}
var _ja_atingidos := {}
var _percorrido := 0.0
var _acabou := false
# arco (catapulta)
var _arco := false
var _origem := Vector2.ZERO
var _destino := Vector2.ZERO
var _t_arco := 0.0
var _dur_arco := 1.0
var _sprite: AnimatedSprite2D


static func bola_de_fogo(pai: Node, origem: Vector2, dir: Vector2, dano_base: int) -> Projetil:
	var p := Projetil.new()
	p.direcao = dir.normalized()
	p.dano = dano_base
	p.dano_area = maxi(1, dano_base / 2)
	p.raio_area = 46.0
	p.efeito_final = "explosao"
	p._montar(pai, origem, "res://efeitos/bola_de_fogo.png", Vector2i(24, 24), 7.0)
	return p


static func orbe_torre(pai: Node, origem: Vector2, alvo_: Node2D, dano_base: int, gelo := false) -> Projetil:
	var p := Projetil.new()
	p.alvo = alvo_
	p.direcao = origem.direction_to(alvo_.global_position)
	p.velocidade = 400.0
	p.dano = dano_base
	p.alcance = 720.0
	if gelo:
		p.efeitos["lento"] = 2.2
		p.efeitos["lento_forte"] = true
	p._montar(pai, origem, "res://efeitos/orbe_torre.png", Vector2i(12, 12), 5.0)
	if gelo:
		p._sprite.modulate = Color(0.75, 1.0, 1.3)
	return p


static func pedra(pai: Node, origem: Vector2, destino: Vector2, dano_base: int) -> Projetil:
	var p := Projetil.new()
	p._arco = true
	p._origem = origem
	p._destino = destino
	p._dur_arco = clampf(origem.distance_to(destino) / 360.0, 0.5, 1.3)
	p.dano = dano_base
	p.dano_area = dano_base
	p.raio_area = 64.0
	p.efeito_final = "explosao"
	p._montar(pai, origem, "res://efeitos/orbe_torre.png", Vector2i(12, 12), 1.0)
	p._sprite.modulate = Color(0.55, 0.5, 0.5)
	p._sprite.scale *= 1.5
	p.monitoring = false
	return p


static func maldicao(pai: Node, origem: Vector2, alvo_: Node2D, dano_base: int, efeitos_: Dictionary) -> Projetil:
	var p := Projetil.new()
	p.contra_jogador = true
	p.alvo = alvo_
	p.direcao = origem.direction_to(alvo_.global_position)
	p.velocidade = 210.0
	p.dano = dano_base
	p.alcance = 600.0
	p.efeitos_jogador = efeitos_
	p._montar(pai, origem, "res://efeitos/maldicao.png", Vector2i(16, 16), 6.0)
	return p


func _montar(pai: Node, origem: Vector2, tira: String, tam: Vector2i, raio: float) -> void:
	collision_layer = Jogo.CAMADA_ATAQUES
	if contra_jogador:
		collision_mask = Jogo.CAMADA_JOGADOR | Jogo.CAMADA_CENARIO | Jogo.CAMADA_CONSTRUCOES
	else:
		collision_mask = Jogo.CAMADA_INIMIGOS | Jogo.CAMADA_CENARIO
	monitorable = false
	z_index = 4
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = Quadros.tira(tira, tam, 14.0, true)
	_sprite.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.play("default")
	add_child(_sprite)
	var c := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = raio * Jogo.ESCALA_PIXEL * 0.7
	c.shape = forma
	add_child(c)
	if not _arco:
		rotation = direcao.angle()
	body_entered.connect(_bateu)
	pai.add_child(self)
	global_position = origem


func _physics_process(delta: float) -> void:
	if _acabou:
		return
	if _arco:
		_t_arco += delta
		var u := clampf(_t_arco / _dur_arco, 0.0, 1.0)
		var altura := sin(u * PI) * 120.0
		global_position = _origem.lerp(_destino, u) + Vector2(0, -altura)
		_sprite.rotation += delta * 8.0
		if u >= 1.0:
			global_position = _destino
			_explodir(null)
		return
	if alvo != null and is_instance_valid(alvo) and not alvo.get("morto"):
		direcao = direcao.lerp(global_position.direction_to(alvo.global_position), 0.12 if contra_jogador else 0.25).normalized()
		rotation = direcao.angle()
	var passo := direcao * velocidade * delta
	global_position += passo
	_percorrido += passo.length()
	if _percorrido > alcance:
		_explodir(null)


func _bateu(corpo: Node) -> void:
	if _acabou:
		return
	if contra_jogador:
		if corpo.is_in_group("player"):
			corpo.receber_ataque(dano, global_position, efeitos_jogador)
			_explodir(null)
		elif corpo is StaticBody2D:
			if corpo.has_method("receber_dano") and corpo.is_in_group("construcao"):
				corpo.receber_dano(dano)
			_explodir(null)
		return
	if corpo.is_in_group("inimigos"):
		if _ja_atingidos.has(corpo):
			return
		_ja_atingidos[corpo] = true
		corpo.receber_dano(dano, global_position - direcao * 10.0, efeitos)
		_roubo(dano)
		if perfura:
			Efeito.criar(get_parent(), "impacto", global_position)
			if dano_area > 0:
				_dano_em_area(corpo)
			return
		_explodir(corpo)
	elif corpo is StaticBody2D or corpo is TileMapLayer:
		_explodir(null)


func _roubo(valor: int) -> void:
	if dono != null and is_instance_valid(dono) and dono.mods.get("roubo", 0.0) > 0.0:
		dono.curar(maxf(1.0, valor * dono.mods["roubo"]), false)


func _dano_em_area(atingido: Node) -> void:
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e == atingido or e.morto:
			continue
		if e.global_position.distance_to(global_position) <= raio_area:
			e.receber_dano(dano_area, global_position, efeitos)


func _explodir(atingido: Node) -> void:
	_acabou = true
	if dano_area > 0 and raio_area > 0.0:
		_dano_em_area(atingido)
	var esc := 1.0
	if efeito_final == "explosao":
		esc = raio_area / 46.0
	elif efeito_final == "impacto":
		esc = 0.8
	Efeito.criar(get_parent(), efeito_final, global_position, esc)
	queue_free()
