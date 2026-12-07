class_name Construcao
extends StaticBody2D
## Castelo (o que você defende) e todas as defesas.
## Básicas: Paliçada e Torre Arcana. Especiais (desbloqueadas com ouro na loja):
## Muro de Pedra, Armadilha, Muro de Espinhos, Torre de Gelo, Totem de Cura e Catapulta.

signal destruida(construcao)
signal vida_mudou(atual, maxima)

const TIPOS := {
	"castelo": {"nome": "Castelo", "vida": 600, "tira": "castelo.png", "tira_dano": "castelo_danificado.png",
		"tam": Vector2i(160, 160), "colisao": Vector2(216, 160), "colisao_y": 0.0, "sprite_y": -84.0, "fps": 8.0},
	"palicada": {"nome": "Paliçada", "vida": 70, "tira": "muros/palicada.png", "tira_dano": "muros/palicada_dano.png",
		"tam": Vector2i(32, 44), "colisao": Vector2(56, 56), "colisao_y": 0.0, "sprite_y": -10.5, "fps": 0.0, "muro": true},
	"muro": {"nome": "Muro de Pedra", "vida": 180, "tira": "muros/muro.png", "tira_dano": "muros/muro_dano.png",
		"tam": Vector2i(32, 44), "colisao": Vector2(56, 56), "colisao_y": 0.0, "sprite_y": -10.5, "fps": 0.0, "muro": true},
	"muro_espinhos": {"nome": "Muro de Espinhos", "vida": 150, "tira": "muros/muro_espinhos.png", "tira_dano": "muros/muro_espinhos_dano.png",
		"tam": Vector2i(32, 44), "colisao": Vector2(56, 56), "colisao_y": 0.0, "sprite_y": -10.5, "fps": 0.0, "muro": true},
	"torre": {"nome": "Torre Arcana", "vida": 70, "tira": "torre.png", "tira_dano": "",
		"tam": Vector2i(56, 88), "colisao": Vector2(52, 52), "colisao_y": 0.0, "sprite_y": -50.0, "fps": 9.0,
		"alcance": 280.0, "recarga": 0.8, "dano": 2, "tiro_y": -102.0},
	"torre_gelo": {"nome": "Torre de Gelo", "vida": 80, "tira": "torre_gelo.png", "tira_dano": "",
		"tam": Vector2i(56, 88), "colisao": Vector2(52, 52), "colisao_y": 0.0, "sprite_y": -50.0, "fps": 8.0,
		"alcance": 250.0, "recarga": 1.1, "dano": 1, "tiro_y": -100.0},
	"catapulta": {"nome": "Catapulta", "vida": 90, "tira": "catapulta.png", "tira_dano": "",
		"tam": Vector2i(64, 64), "colisao": Vector2(52, 52), "colisao_y": 0.0, "sprite_y": -30.0, "fps": 14.0,
		"alcance": 460.0, "alcance_min": 110.0, "recarga": 2.6, "dano": 6, "tiro_y": -60.0},
	"totem": {"nome": "Totem de Cura", "vida": 70, "tira": "totem.png", "tira_dano": "",
		"tam": Vector2i(40, 72), "colisao": Vector2(52, 52), "colisao_y": 0.0, "sprite_y": -38.0, "fps": 6.0,
		"alcance": 170.0},
	"armadilha": {"nome": "Armadilha", "vida": 60, "tira": "armadilha.png", "tira_dano": "",
		"tam": Vector2i(32, 24), "colisao": Vector2.ZERO, "colisao_y": 0.0, "sprite_y": 0.0, "fps": 14.0,
		"alcance": 34.0, "recarga": 1.2, "dano": 4},
}

@export_enum("castelo", "palicada", "muro", "muro_espinhos", "torre", "torre_gelo", "catapulta", "totem", "armadilha") var tipo := "palicada"

var vida_maxima := 80
var vida_atual := 80
var destruido := false
var dados: Dictionary
var _sprite: AnimatedSprite2D
var _barra_frente: ColorRect
var _barra: Node2D
var _largura_barra := 44.0
var _t := 0.0
var _danificado := false
var celulas: Array = []    # células da grade ocupadas (modo defesa)
var _mascara := 0


static func criar(pai: Node, tipo_: String, posicao: Vector2) -> Construcao:
	var c := Construcao.new()
	c.tipo = tipo_
	c.position = posicao
	pai.add_child(c)
	return c


func _ready() -> void:
	dados = TIPOS[tipo]
	add_to_group("construcao")
	if tipo == "castelo":
		add_to_group("castelo")
	vida_maxima = dados["vida"]
	vida_atual = vida_maxima
	collision_layer = 0 if tipo == "armadilha" else Jogo.CAMADA_CONSTRUCOES
	collision_mask = 0
	z_index = -1 if tipo == "armadilha" else 1

	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var anims := {"normal": [dados["tira"], dados["fps"], tipo != "catapulta" and tipo != "armadilha"]}
	if dados["tira_dano"] != "":
		anims["danificado"] = [dados["tira_dano"], dados["fps"], true]
	if eh_muro():
		anims = {"normal": [dados["tira"], 0.0, false], "danificado": [dados["tira_dano"], 0.0, false]}
	_sprite.sprite_frames = Quadros.criar("res://construcoes", anims, dados["tam"])
	_sprite.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	_sprite.position.y = dados["sprite_y"]
	add_child(_sprite)
	if tipo == "catapulta" or tipo == "armadilha" or eh_muro():
		_sprite.animation = "normal"
		_sprite.frame = _mascara if eh_muro() else 0
	else:
		_sprite.play("normal")
		_sprite.frame = randi() % _sprite.sprite_frames.get_frame_count("normal")

	if dados["colisao"] != Vector2.ZERO:
		var col := CollisionShape2D.new()
		var forma := RectangleShape2D.new()
		forma.size = dados["colisao"]
		col.shape = forma
		col.position.y = dados["colisao_y"]
		add_child(col)

	_barra = Node2D.new()
	_largura_barra = 140.0 if tipo == "castelo" else 44.0
	_barra.position = Vector2(-_largura_barra / 2.0, dados["sprite_y"] - dados["tam"].y * Jogo.ESCALA_PIXEL * 0.5 - 10)
	_barra.z_index = 10
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.03, 0.03)
	fundo.size = Vector2(_largura_barra, 6)
	_barra.add_child(fundo)
	_barra_frente = ColorRect.new()
	_barra_frente.color = Color(0.3, 0.85, 0.35)
	_barra_frente.position = Vector2(1, 1)
	_barra_frente.size = Vector2(_largura_barra - 2, 4)
	_barra.add_child(_barra_frente)
	_barra.visible = tipo == "castelo"
	add_child(_barra)

	if tipo != "castelo":
		var final := _sprite.scale
		_sprite.scale = Vector2(final.x * 1.3, final.y * 0.6)
		var tw := create_tween()
		tw.tween_property(_sprite, "scale", final, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var pai := get_parent()
		Efeito.criar(pai, "poeira", global_position + Vector2(-14, 20), 1.4, 0)
		Efeito.criar(pai, "poeira", global_position + Vector2(14, 20), 1.4, 0)


func _process(delta: float) -> void:
	if destruido:
		return
	_t -= delta
	if _t > 0.0:
		return
	match tipo:
		"torre", "torre_gelo":
			var alvo = _inimigo_mais_perto(dados["alcance"], 0.0)
			if alvo:
				_t = dados["recarga"]
				Projetil.orbe_torre(get_parent(), global_position + Vector2(0, dados["tiro_y"]), alvo, dados["dano"], tipo == "torre_gelo")
		"catapulta":
			var alvo = _inimigo_mais_perto(dados["alcance"], dados["alcance_min"])
			if alvo:
				_t = dados["recarga"]
				_sprite.play("normal")
				await get_tree().create_timer(0.25).timeout
				if is_instance_valid(alvo) and not destruido:
					Projetil.pedra(get_parent(), global_position + Vector2(0, dados["tiro_y"]), alvo.global_position, dados["dano"])
		"totem":
			_t = 1.0
			var j = get_tree().get_first_node_in_group("player")
			if j and not j.morto and j.global_position.distance_to(global_position) < dados["alcance"]:
				j.curar(3)
			for c in get_tree().get_nodes_in_group("construcao"):
				if c != self and c.global_position.distance_to(global_position) < dados["alcance"] + 40.0:
					c.reparar(4, false)
		"armadilha":
			var alvos := []
			for e in get_tree().get_nodes_in_group("inimigos"):
				if not e.morto and not e.dados["voa"] and e.global_position.distance_to(global_position) < dados["alcance"]:
					alvos.append(e)
			if not alvos.is_empty():
				_t = dados["recarga"]
				_sprite.play("normal")
				for e in alvos:
					e.receber_dano(dados["dano"], global_position, {"lento": 0.8})


func eh_muro() -> bool:
	return TIPOS[tipo].get("muro", false)


func atualizar_conexoes(mascara: int) -> void:
	_mascara = mascara
	if _sprite and eh_muro():
		_sprite.frame = mascara


func _inimigo_mais_perto(alcance: float, minimo: float):
	var melhor = null
	var melhor_d := alcance
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.morto:
			continue
		var dist: float = global_position.distance_to(e.global_position)
		if dist < melhor_d and dist >= minimo:
			melhor_d = dist
			melhor = e
	return melhor


func receber_dano(valor: int, atacante = null) -> void:
	if destruido:
		return
	vida_atual = maxi(0, vida_atual - valor)
	_atualizar_barra()
	vida_mudou.emit(vida_atual, vida_maxima)
	_sprite.modulate = Color(1.6, 0.6, 0.6)
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.18)
	# muro de espinhos devolve dano
	if tipo == "muro_espinhos" and atacante != null and is_instance_valid(atacante) and not atacante.morto:
		atacante.receber_dano(3 + Jogo.onda / 3, global_position)
	if not _danificado and vida_atual < vida_maxima * 0.5 and _sprite.sprite_frames.has_animation("danificado"):
		_danificado = true
		var q := _sprite.frame
		if eh_muro():
			_sprite.animation = "danificado"
		else:
			_sprite.play("danificado")
		_sprite.frame = q
	if vida_atual <= 0:
		_destruir()


func reparar(valor: int, mostrar := true) -> void:
	if destruido or vida_atual >= vida_maxima:
		return
	vida_atual = mini(vida_maxima, vida_atual + valor)
	_atualizar_barra()
	vida_mudou.emit(vida_atual, vida_maxima)
	if _danificado and vida_atual >= vida_maxima * 0.5:
		_danificado = false
		_sprite.play("normal")
	if mostrar:
		Efeito.numero(get_parent(), "+%d" % valor, global_position + Vector2(0, -60), Color(0.4, 1, 0.45))


func _atualizar_barra() -> void:
	_barra.visible = tipo == "castelo" or vida_atual < vida_maxima
	_barra_frente.size.x = (_largura_barra - 2) * clampf(float(vida_atual) / vida_maxima, 0.0, 1.0)
	var f := float(vida_atual) / vida_maxima
	_barra_frente.color = Color(0.3, 0.85, 0.35) if f > 0.5 else (Color(0.95, 0.8, 0.2) if f > 0.25 else Color(0.9, 0.2, 0.2))


func _destruir() -> void:
	destruido = true
	remove_from_group("construcao")
	collision_layer = 0
	destruida.emit(self)
	var n := 6 if tipo == "castelo" else 2
	for i in n:
		Efeito.criar(get_parent(), "explosao", global_position + Vector2(randf_range(-60, 60), randf_range(-80, 20)) * (1.0 if tipo == "castelo" else 0.4), 1.2)
	if tipo == "castelo":
		_sprite.modulate = Color(0.35, 0.3, 0.3)
		_sprite.stop()
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)
