class_name Inimigo
extends CharacterBody2D
## Inimigos com NÍVEL (Nv) e habilidades próprias:
##  - Slime: deixa o jogador LENTO e EMPURRA longe.
##  - Morcego: SANGRAMENTO (dano contínuo, acumula até 3x) e ROUBO DE VIDA.
##  - Golem: ergue os braços (aviso vermelho no chão) e ARRANCA um bocado de vida (% da vida máxima) + atordoa.
##  - Espectro: de longe, lança MALDIÇÃO: recargas mais lentas e jogador mais lento.
##  - Rei Slime (chefe): tudo do slime, mais forte, e se divide em slimes ao morrer.
## Cada nível a mais: +40% vida, +25% dano, +5% velocidade, mais ouro e XP. Elites: vida x2,2 e dano x1,4.

const TIPOS := {
	"slime": {
		"nome": "Slime", "pasta": "res://inimigos/slime/novo", "vida": 6, "velocidade": 72.0, "dano": 7,
		"xp": 8, "ouro": 2, "escala": 0.8, "raio": 15.0, "aggro": 260.0, "direcional": true, "fps": 11.0,
		"dano_construcao": 0.6, "voa": false, "recarga": 1.0,
		"habilidade": "Gosma: deixa você 45% mais lento e te empurra para longe.",
	},
	"morcego": {
		"nome": "Morcego", "pasta": "res://inimigos/morcego", "vida": 4, "velocidade": 130.0, "dano": 4,
		"xp": 8, "ouro": 1, "escala": 0.75, "raio": 11.0, "aggro": 650.0, "direcional": false, "fps": 12.0,
		"dano_construcao": 0.5, "voa": true, "recarga": 0.9,
		"habilidade": "Mordida: causa sangramento (acumula 3x) e rouba a vida que tira.",
	},
	"golem": {
		"nome": "Golem de Pedra", "pasta": "res://inimigos/golem", "vida": 24, "velocidade": 46.0, "dano": 12,
		"xp": 22, "ouro": 5, "escala": 0.95, "raio": 20.0, "aggro": 170.0, "direcional": true, "fps": 8.0,
		"dano_construcao": 1.0, "voa": false, "recarga": 2.4,
		"habilidade": "Esmagar: avisa no chão e arranca 22% da sua vida máxima + atordoa.",
	},
	"espectro": {
		"nome": "Espectro", "pasta": "res://inimigos/espectro", "vida": 9, "velocidade": 70.0, "dano": 4,
		"xp": 14, "ouro": 3, "escala": 0.85, "raio": 13.0, "aggro": 420.0, "direcional": true, "fps": 9.0,
		"dano_construcao": 0.8, "voa": true, "recarga": 2.6,
		"habilidade": "Maldição (à distância): suas recargas ficam 60% mais lentas e você anda mais devagar.",
	},
	"sapador": {
		"nome": "Sapador", "pasta": "res://inimigos/sapador", "vida": 5, "velocidade": 92.0, "dano": 6,
		"xp": 10, "ouro": 3, "escala": 0.85, "raio": 12.0, "aggro": 0.0, "direcional": true, "fps": 12.0,
		"dano_construcao": 40.0, "voa": false, "recarga": 1.0,
		"habilidade": "Quebra-muros: corre até a muralha e explode o barril. Dano 40x em muros (como no Clash).",
	},
	"mae_podre": {
		"nome": "A Mãe Podre", "pasta": "res://inimigos/mae_podre", "vida": 280, "velocidade": 62.0, "dano": 22,
		"xp": 300, "ouro": 120, "escala": 2.6, "raio": 18.0, "aggro": 900.0, "direcional": true, "fps": 8.0,
		"dano_construcao": 1.0, "voa": false, "recarga": 1.3, "chefe": true,
		"habilidade": "Chefe do Bosque. Salta e esmaga, pare filhos de carne e deixa você lento.",
	},
	"guardiao": {
		"nome": "O Guardião Juramentado", "pasta": "res://inimigos/guardiao", "vida": 480, "velocidade": 52.0, "dano": 30,
		"xp": 600, "ouro": 260, "escala": 2.2, "raio": 20.0, "aggro": 900.0, "direcional": true, "fps": 7.0,
		"dano_construcao": 1.0, "voa": false, "recarga": 2.0, "chefe": true,
		"habilidade": "Chefe das Minas. Esmaga o chão, faz chover pedras e investe em linha reta.",
	},
	"bispo": {
		"nome": "Bispo Caliban, o Eclipsado", "pasta": "res://inimigos/bispo", "vida": 750, "velocidade": 70.0, "dano": 26,
		"xp": 1200, "ouro": 0, "escala": 1.6, "raio": 22.0, "aggro": 1100.0, "direcional": true, "fps": 8.0,
		"dano_construcao": 1.0, "voa": true, "recarga": 1.6, "chefe": true, "tam": 96,
		"habilidade": "O chefe final. Anéis de maldição, servos espectrais e o raio do Eclipse.",
	},
	"slime_rei": {
		"nome": "Rei Slime", "pasta": "res://inimigos/slime_rei", "vida": 80, "velocidade": 56.0, "dano": 16,
		"xp": 110, "ouro": 25, "escala": 1.5, "raio": 26.0, "aggro": 320.0, "direcional": true, "fps": 9.0,
		"dano_construcao": 1.5, "voa": false, "recarga": 1.2,
		"habilidade": "Chefe: lentidão e empurrão fortíssimos. Divide-se em 3 slimes ao morrer.",
	},
}

const CORES_NIVEL := [Color(0.92, 0.92, 0.92), Color(0.5, 0.95, 0.5), Color(0.45, 0.7, 1.0),
	Color(0.8, 0.5, 1.0), Color(1.0, 0.62, 0.2), Color(1.0, 0.3, 0.3)]

signal morreu(inimigo)

@export_enum("slime", "morcego", "golem", "espectro", "sapador", "slime_rei", "mae_podre", "guardiao", "bispo") var tipo := "slime"
@export_range(1, 20) var nivel := 1
@export var elite := false

var vida_maxima := 6
var vida_atual := 6
var velocidade := 70.0
var dano_contato := 7.0
var experiencia := 10
var ouro := 1
var morto := false
var dados: Dictionary

var _sprite: AnimatedSprite2D
var _barra: Node2D
var _barra_frente: ColorRect
var _tomando_dano := false
var _empurrao := Vector2.ZERO
var _t_ataque := 0.0
var _congelado := 0.0
var _lento := 0.0
var _queimando := 0.0
var _t_queima := 0.0
var _atacando := false # golem/espectro durante a animação de ataque
var _jitter := Vector2.ZERO
var _alvo_bloqueio = null
var _castelo
var _jogador
var _alvo_ataque
var _aviso: Node2D
var casa := Vector2.INF   # modo história: posição de origem (volta pra cá se o jogador fugir)
var _grade
var _guia := {}
var _t_guia := 0.0
static var _mat_elite: ShaderMaterial
var _ponto_casa := Node2D.new()


static func mult_vida(nv: int) -> float:
	return 1.0 + 0.4 * (nv - 1)


static func mult_dano(nv: int) -> float:
	return 1.0 + 0.25 * (nv - 1)


static func cor_nivel(nv: int) -> Color:
	return CORES_NIVEL[clampi(nv - 1, 0, CORES_NIVEL.size() - 1)]


func _ready() -> void:
	add_to_group("inimigos")
	dados = TIPOS.get(tipo, TIPOS["slime"])
	var mv := mult_vida(nivel) * (2.2 if elite else 1.0)
	var md := mult_dano(nivel) * (1.4 if elite else 1.0)
	vida_maxima = maxi(1, int(round(dados["vida"] * mv)))
	vida_atual = vida_maxima
	velocidade = dados["velocidade"] * (1.0 + 0.05 * (nivel - 1)) * randf_range(0.92, 1.08)
	dano_contato = dados["dano"] * md
	experiencia = int(round(dados["xp"] * (1.0 + 0.3 * (nivel - 1)) * (3.0 if elite else 1.0)))
	ouro = int((dados["ouro"] + (nivel - 1)) * (3 if elite else 1))
	_jitter = Vector2.from_angle(randf() * TAU) * randf_range(10, 50)

	collision_layer = Jogo.CAMADA_INIMIGOS
	collision_mask = 0 if dados["voa"] else (Jogo.CAMADA_CENARIO | Jogo.CAMADA_CONSTRUCOES)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	z_index = 3 if dados["voa"] else 1
	var esc: float = dados["escala"] * (1.15 if elite else 1.0)

	var col := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = dados["raio"] * esc
	col.shape = forma
	col.position = Vector2(0, 6 * esc)
	add_child(col)

	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var anims := {"dano": ["dano.png", 14.0, false], "morte": ["morte.png", 12.0, false]}
	if dados["direcional"]:
		for d in ["baixo", "cima", "direita", "esquerda"]:
			anims["andar_" + d] = ["andar_%s.png" % d, dados["fps"], true]
	else:
		anims["andar"] = ["voar.png", dados["fps"], true]
	if tipo in ["golem", "espectro", "mae_podre", "guardiao", "bispo"]:
		anims["ataque"] = ["ataque.png", 10.0, false]
	var tq: int = dados.get("tam", 64)
	_sprite.sprite_frames = Quadros.criar(dados["pasta"], anims, Vector2i(tq, tq))
	_sprite.scale = Vector2.ONE * Jogo.ESCALA_PIXEL * esc
	_sprite.position = Vector2(0, -10 * esc)
	_sprite.animation_finished.connect(_animacao_terminou)
	_sprite.frame_changed.connect(_quadro_mudou)
	add_child(_sprite)
	_sprite.play("andar_baixo" if dados["direcional"] else "andar")
	_sprite.frame = randi() % 4
	if elite:
		if _mat_elite == null:
			_mat_elite = _material_elite()
		_sprite.material = _mat_elite
	if casa == Vector2.INF:
		casa = global_position
	_grade = get_tree().get_first_node_in_group("grade")

	_criar_etiqueta(esc)

	_sprite.scale *= 0.2
	var tw := create_tween()
	tw.tween_property(_sprite, "scale", Vector2.ONE * Jogo.ESCALA_PIXEL * esc, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _material_elite() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 cor : source_color = vec4(1.0, 0.8, 0.25, 1.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float a = texture(TEXTURE, UV + vec2(px.x, 0)).a + texture(TEXTURE, UV - vec2(px.x, 0)).a
		+ texture(TEXTURE, UV + vec2(0, px.y)).a + texture(TEXTURE, UV - vec2(0, px.y)).a;
	float brilho = 0.6 + 0.4 * sin(TIME * 5.0);
	if (c.a < 0.1 && a > 0.0) { c = vec4(cor.rgb, brilho); }
	COLOR = c * vec4(1.0, 1.0, 1.0, 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _criar_etiqueta(esc: float) -> void:
	_barra = Node2D.new()
	_barra.z_index = 10
	_barra.position = Vector2(-20, -52 * esc - 12)
	var nome := Jogo.rotulo(("★ " if elite else "") + "Nv %d" % nivel, 13, cor_nivel(nivel), Jogo.FONTE_TITULO)
	nome.position = Vector2(-10, -18)
	nome.size = Vector2(60, 16)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if elite:
		nome.add_theme_color_override("font_color", Color(1, 0.82, 0.3))
	_barra.add_child(nome)
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.03, 0.03)
	fundo.size = Vector2(40, 5)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(fundo)
	_barra_frente = ColorRect.new()
	_barra_frente.color = Color(0.9, 0.15, 0.15)
	_barra_frente.position = Vector2(1, 1)
	_barra_frente.size = Vector2(38, 3)
	_barra_frente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(_barra_frente)
	fundo.visible = false
	_barra_frente.visible = false
	add_child(_barra)


# ------------------------------------------------------------------ comportamento
func _physics_process(delta: float) -> void:
	_t_ataque = maxf(0.0, _t_ataque - delta)
	if morto:
		return
	_processar_efeitos(delta)
	var alvo = _escolher_alvo()
	var dir := Vector2.ZERO
	_alvo_bloqueio = null
	if alvo != null:
		var ponto: Vector2 = alvo.global_position
		if tipo == "sapador" and alvo is Construcao:
			pass
		elif alvo == _castelo and _grade != null and not dados["voa"]:
			_t_guia -= delta
			if _t_guia <= 0.0:
				_t_guia = 0.25
				_guia = _grade.guia(global_position)
			ponto = _guia.get("ponto", ponto)
			var b = _guia.get("bloqueio")
			if b != null and is_instance_valid(b) and not b.destruido:
				_alvo_bloqueio = b
				if global_position.distance_to(b.global_position) < 70.0 * dados["escala"] + 20.0:
					ponto = global_position
		elif alvo == _castelo:
			ponto += _jitter
		if global_position.distance_to(ponto) > 4.0:
			dir = global_position.direction_to(ponto)
		# espectro mantém distância do jogador
		if tipo == "espectro" and alvo == _jogador:
			var d := global_position.distance_to(ponto)
			if d < 110.0:
				dir = Vector2.ZERO # foi alcançado: fica e conjura
			elif d < 190.0:
				dir = -dir * 0.55
			elif d < 250.0:
				dir = dir.orthogonal() * (1.0 if int(_jitter.x) % 2 == 0 else -1.0)
	var vel := velocidade
	if _congelado > 0.0:
		vel *= 0.35
	elif _lento > 0.0:
		vel *= 0.6
	if _tomando_dano or _atacando:
		vel *= 0.1
	velocity = dir * vel + _empurrao
	_empurrao = _empurrao.move_toward(Vector2.ZERO, 900 * delta)
	move_and_slide()
	if not _tomando_dano and not _atacando:
		_animar(dir)
	_tentar_atacar(alvo)


func _processar_efeitos(delta: float) -> void:
	var tinha := _congelado > 0.0 or _lento > 0.0 or _queimando > 0.0
	_congelado = maxf(0.0, _congelado - delta)
	_lento = maxf(0.0, _lento - delta)
	if _queimando > 0.0:
		_queimando -= delta
		_t_queima += delta
		if _t_queima >= 0.5:
			_t_queima = 0.0
			_tirar_vida(1, Color(1, 0.55, 0.15))
	if _congelado > 0.0:
		_sprite.modulate = Color(0.6, 0.85, 1.4)
	elif _queimando > 0.0:
		_sprite.modulate = Color(1.3, 0.8, 0.6)
	elif _lento > 0.0:
		_sprite.modulate = Color(0.8, 0.95, 1.2)
	elif tinha:
		_sprite.modulate = Color.WHITE


func _escolher_alvo():
	if _jogador == null or not is_instance_valid(_jogador):
		_jogador = get_tree().get_first_node_in_group("player")
	if _castelo == null or not is_instance_valid(_castelo):
		_castelo = get_tree().get_first_node_in_group("castelo")
	var jogador_ok: bool = _jogador != null and not _jogador.morto
	if tipo == "sapador" and _grade != null:
		var m = _grade.muro_mais_proximo(global_position)
		if m != null:
			return m
	if jogador_ok and global_position.distance_to(_jogador.global_position) < dados["aggro"] * (1.0 if _castelo != null else 1.4):
		return _jogador
	if _castelo != null and not _castelo.destruido:
		return _castelo
	if Jogo.modo == "historia":
		# sem castelo: volta pra casa
		if global_position.distance_to(casa) > 12.0:
			_ponto_casa.global_position = casa
			return _ponto_casa
		return null
	return _jogador if jogador_ok else null


func _animar(dir: Vector2) -> void:
	if dados["direcional"]:
		var nome := "andar_baixo"
		if dir.length() > 0.1:
			if absf(dir.x) > absf(dir.y):
				nome = "andar_direita" if dir.x > 0 else "andar_esquerda"
			else:
				nome = "andar_baixo" if dir.y > 0 else "andar_cima"
		if _sprite.animation != nome:
			var q := _sprite.frame
			_sprite.play(nome)
			_sprite.frame = q
	else:
		if _sprite.animation != "andar":
			_sprite.play("andar")
		if absf(dir.x) > 0.2:
			_sprite.flip_h = dir.x < 0


func _tentar_atacar(alvo) -> void:
	if _t_ataque > 0.0 or _atacando or _tomando_dano:
		return
	var esc: float = dados["escala"]
	var alcance: float = dados["raio"] * esc + 24.0
	var jogador_perto: bool = _jogador != null and not _jogador.morto \
		and global_position.distance_to(_jogador.global_position) < alcance + 6.0
	match tipo:
		"golem":
			if jogador_perto or (_jogador != null and not _jogador.morto and global_position.distance_to(_jogador.global_position) < 80.0):
				_iniciar_ataque(_jogador)
				return
		"espectro":
			if alvo != null and global_position.distance_to(alvo.global_position) < 330.0:
				_iniciar_ataque(alvo)
				return
		_:
			if jogador_perto:
				_golpear_jogador()
				_t_ataque = dados["recarga"]
				return
	# sapador: explode no muro
	if tipo == "sapador" and alvo is Construcao and global_position.distance_to(alvo.global_position) < 60.0:
		_explodir_barril()
		return
	# bloqueio no caminho (muro/torre): ataca até derrubar
	if _alvo_bloqueio != null and is_instance_valid(_alvo_bloqueio) and not _alvo_bloqueio.destruido \
			and global_position.distance_to(_alvo_bloqueio.global_position) < 76.0 * dados["escala"] + 22.0:
		if tipo == "golem":
			_iniciar_ataque(_alvo_bloqueio)
		else:
			_alvo_bloqueio.receber_dano(int(ceil(dano_contato * dados["dano_construcao"])), self)
			_t_ataque = dados["recarga"]
			_pulinho()
		return
	# bateu numa construção?
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c != null and c.is_in_group("construcao") and c.has_method("receber_dano"):
			if tipo == "golem":
				_iniciar_ataque(c)
			else:
				c.receber_dano(int(ceil(dano_contato * dados["dano_construcao"])), self)
				_t_ataque = dados["recarga"]
				_pulinho()
			return
	if dados["voa"] and tipo != "espectro" and _castelo != null and not _castelo.destruido:
		if global_position.distance_to(_castelo.global_position) < 80.0:
			_castelo.receber_dano(int(ceil(dano_contato * dados["dano_construcao"])), self)
			_t_ataque = dados["recarga"]


## Ataque de contato (slime, morcego, rei slime) com os efeitos de cada um
func _golpear_jogador() -> void:
	var efeitos := {}
	match tipo:
		"slime":
			efeitos = {"empurrao": 520.0, "lento": [0.55, 2.0 + 0.25 * (nivel - 1)]}
		"slime_rei":
			efeitos = {"empurrao": 820.0, "lento": [0.4, 3.0]}
		"morcego":
			efeitos = {"empurrao": 160.0, "sangramento": [1.0 + floorf((nivel - 1) / 2.0), 3.0]}
	var tirado: int = _jogador.receber_ataque(dano_contato, global_position, efeitos)
	if tipo == "morcego" and tirado > 0:
		var cura := mini(tirado, vida_maxima - vida_atual)
		if cura > 0:
			vida_atual += cura
			Efeito.numero(get_parent(), "+%d" % cura, global_position, Color(0.4, 1, 0.45), 14)
			_atualizar_barra()
	_pulinho()


func _iniciar_ataque(alvo) -> void:
	_atacando = true
	_alvo_ataque = alvo
	_sprite.play("ataque")
	_t_ataque = dados["recarga"]
	if tipo == "golem":
		_aviso = Efeito.criar(get_parent(), "aviso", global_position + Vector2(0, 14), 1.25 * dados["escala"], 0)
		if _aviso:
			_aviso.speed_scale = 0.5


func _quadro_mudou() -> void:
	if not _atacando or _sprite.animation != "ataque":
		return
	var q := _sprite.frame
	if tipo == "golem" and q == 5:
		_esmagar()
	elif tipo == "espectro" and q == 4:
		var alvo = _alvo_ataque
		if alvo != null and is_instance_valid(alvo):
			var m := Projetil.maldicao(get_parent(), global_position + Vector2(0, 4), alvo, int(round(dano_contato)),
				{"maldicao": [1.6, 0.75, 4.0 + 0.3 * (nivel - 1)], "empurrao": 120.0})
			if alvo != _jogador:
				m.collision_mask = Jogo.CAMADA_CONSTRUCOES | Jogo.CAMADA_CENARIO


func _esmagar() -> void:
	Efeito.criar(get_parent(), "poeira", global_position + Vector2(-20, 18), 2.0, 0)
	Efeito.criar(get_parent(), "poeira", global_position + Vector2(20, 18), 2.0, 0)
	var raio: float = 86.0 * dados["escala"]
	if _jogador != null and not _jogador.morto and global_position.distance_to(_jogador.global_position) < raio:
		var pedaco: float = dano_contato + _jogador.vida_maxima * 0.22
		_jogador.receber_ataque(pedaco, global_position, {"empurrao": 600.0, "atordoar": 0.6})
	for c in get_tree().get_nodes_in_group("construcao"):
		if c.global_position.distance_to(global_position) < raio + 40.0:
			c.receber_dano(int(ceil(dano_contato * dados["dano_construcao"])), self)


func _explodir_barril() -> void:
	Efeito.criar(get_parent(), "explosao", global_position, 2.0)
	for c in get_tree().get_nodes_in_group("construcao"):
		if c.global_position.distance_to(global_position) < 90.0:
			c.receber_dano(int(dano_contato * (dados["dano_construcao"] if c.eh_muro() else 3.0)), null)
	if _jogador != null and not _jogador.morto and _jogador.global_position.distance_to(global_position) < 90.0:
		_jogador.receber_ataque(dano_contato * 2.0, global_position, {"empurrao": 500.0})
	ouro = 0
	experiencia = 0
	morrer()


func _pulinho() -> void:
	var y0 := _sprite.position.y
	var tw := create_tween()
	tw.tween_property(_sprite, "position:y", y0 - 6, 0.08)
	tw.tween_property(_sprite, "position:y", y0, 0.1)


# ------------------------------------------------------------------ dano
func congelar(tempo: float) -> void:
	_congelado = maxf(_congelado, tempo)


func receber_dano(valor: int, origem: Vector2 = Vector2.INF, efeitos := {}) -> void:
	if morto:
		return
	if efeitos.has("lento"):
		_lento = maxf(_lento, efeitos["lento"])
		if efeitos.get("lento_forte", false):
			_congelado = maxf(_congelado, efeitos["lento"] * 0.5)
	if efeitos.has("queimar"):
		_queimando = maxf(_queimando, efeitos["queimar"])
	if origem != Vector2.INF and tipo != "slime_rei":
		var forca: float = 260.0 / dados["escala"] * (0.4 if tipo == "golem" else 1.0)
		_empurrao = origem.direction_to(global_position) * forca
	_tirar_vida(valor, Color(1, 0.95, 0.5))
	if morto:
		return
	if not _atacando:
		_tomando_dano = true
		_sprite.play("dano")


func _tirar_vida(valor: int, cor: Color) -> void:
	vida_atual -= valor
	Efeito.numero(get_parent(), valor, global_position, cor)
	_atualizar_barra()
	if vida_atual <= 0:
		morrer()


func _atualizar_barra() -> void:
	if _barra_frente == null:
		return
	_barra_frente.get_parent().get_child(1).visible = true
	_barra_frente.visible = true
	_barra_frente.size.x = 38.0 * clampf(float(vida_atual) / vida_maxima, 0, 1)


func morrer() -> void:
	if morto:
		return
	morto = true
	_atacando = false
	remove_from_group("inimigos")
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	_sprite.modulate = Color.WHITE
	if _aviso and is_instance_valid(_aviso):
		_aviso.queue_free()
	_barra.visible = false
	if _jogador != null and is_instance_valid(_jogador) and _jogador.has_method("ganhar_xp"):
		_jogador.ganhar_xp(experiencia)
	var pai := get_parent()
	Moeda.soltar_total(pai, global_position, ouro)
	if tipo == "slime_rei":
		for i in 3:
			var s := Inimigo.new()
			s.tipo = "slime"
			s.nivel = nivel
			s.position = global_position + Vector2.from_angle(i * TAU / 3.0) * 40.0
			pai.call_deferred("add_child", s)
			var g = pai.get_node_or_null("GerenciadorOndas")
			if g:
				g.call_deferred("registrar", s)
	morreu.emit(self)
	_sprite.play("morte")


func _animacao_terminou() -> void:
	var a := String(_sprite.animation)
	if a == "morte":
		queue_free()
	elif a == "dano":
		_tomando_dano = false
		_animar(Vector2.DOWN)
	elif a == "ataque":
		_atacando = false
		_animar(Vector2.DOWN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ponto_casa) and _ponto_casa.get_parent() == null:
		_ponto_casa.free()
