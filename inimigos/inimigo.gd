class_name Inimigo
extends CharacterBody2D
## Inimigos com NÍVEL (Nv) e habilidades próprias:
##  - Slime: deixa o jogador LENTO e EMPURRA longe.
##  - Morcego: SANGRAMENTO (dano contínuo, acumula até 3x) e ROUBO DE VIDA.
##  - Golem: ergue os braços (aviso vermelho no chão) e ARRANCA um bocado de vida (% da vida máxima) + atordoa.
##  - Espectro: de longe, lança MALDIÇÃO: recargas mais lentas e jogador mais lento.
##  - Rei Slime (chefe): tudo do slime, mais forte, e se divide em slimes ao morrer.
##  - Zumbi: lento, mas corre quando você está ferido. Mordida com sangramento e lentidão. Às vezes se levanta de novo.
##  - Esqueleto: avisa (brilho vermelho), avança com um corte e recua. Bloqueia golpes com o escudo.
##  - Criatura Sombria: quase invisível de longe, se teleporta para as suas costas e ataca com garras (rouba vida).
## Dificuldade: todos têm mais vida, dano, velocidade e alcance de visão (DIFICULDADE), avisam os vizinhos
## quando te veem ou apanham, e resistem a ser travados por golpes seguidos.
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

const DIFICULDADE := {"vida": 1.25, "dano": 1.3, "velocidade": 1.1, "aggro": 1.35, "recarga": 0.8}

const NOVOS := {
	"zumbi": {
		"nome": "Zumbi", "pasta": "res://inimigos/zumbi", "vida": 15, "velocidade": 50.0, "dano": 9,
		"xp": 12, "ouro": 2, "escala": 0.9, "raio": 15.0, "aggro": 300.0, "direcional": true, "fps": 7.0,
		"dano_construcao": 1.2, "voa": false, "recarga": 1.5,
		"habilidade": "Mordida: sangramento e lentidão. Corre quando você está ferido e às vezes se levanta de novo.",
	},
	"esqueleto": {
		"nome": "Esqueleto", "pasta": "res://inimigos/esqueleto", "vida": 11, "velocidade": 96.0, "dano": 11,
		"xp": 16, "ouro": 3, "escala": 0.9, "raio": 13.0, "aggro": 380.0, "direcional": true, "fps": 11.0,
		"dano_construcao": 1.0, "voa": false, "recarga": 1.3,
		"habilidade": "Corte com avanço (brilha vermelho antes). Bloqueia 40% dos golpes com o escudo: ataque pelos lados.",
	},
	"sombra": {
		"nome": "Criatura Sombria", "pasta": "res://inimigos/sombra", "vida": 10, "velocidade": 112.0, "dano": 10,
		"xp": 20, "ouro": 4, "escala": 0.9, "raio": 13.0, "aggro": 420.0, "direcional": true, "fps": 9.0,
		"dano_construcao": 0.8, "voa": true, "recarga": 2.4,
		"habilidade": "Quase invisível de longe. Se teleporta para as suas costas e rasga com garras que roubam vida.",
	},
	"rei_ossudo": {
		"nome": "Ossian, o Rei Sem Carne", "pasta": "res://inimigos/rei_ossudo", "vida": 420, "velocidade": 74.0, "dano": 24,
		"xp": 700, "ouro": 300, "escala": 1.5, "raio": 20.0, "aggro": 900.0, "direcional": true, "fps": 9.0,
		"dano_construcao": 1.0, "voa": false, "recarga": 1.6, "chefe": true, "tam": 96,
		"habilidade": "Chefe das Catacumbas. Corte em arco, lanças de osso, chama esqueletos e gira com o espadão.",
	},
	"devorador": {
		"nome": "A Fome Sem Rosto", "pasta": "res://inimigos/devorador", "vida": 620, "velocidade": 82.0, "dano": 26,
		"xp": 1000, "ouro": 420, "escala": 1.5, "raio": 22.0, "aggro": 1000.0, "direcional": true, "fps": 8.0,
		"dano_construcao": 1.0, "voa": true, "recarga": 1.6, "chefe": true, "tam": 96,
		"habilidade": "Chefe do Poço. Mergulha na sombra e surge embaixo de você, anel de tentáculos, apaga a luz.",
	},
}

const HUMANOIDES := ["zumbi", "esqueleto", "sombra", "rei_ossudo", "devorador"]

const CORES_NIVEL := [Color(0.92, 0.92, 0.92), Color(0.5, 0.95, 0.5), Color(0.45, 0.7, 1.0),
	Color(0.8, 0.5, 1.0), Color(1.0, 0.62, 0.2), Color(1.0, 0.3, 0.3)]

signal morreu(inimigo)

@export_enum("slime", "morcego", "golem", "espectro", "sapador", "slime_rei", "mae_podre", "guardiao", "bispo", "zumbi", "esqueleto", "sombra", "rei_ossudo", "devorador") var tipo := "slime"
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
var _alerta := 0.0          # avisado por um vizinho: enxerga muito mais longe
var _hits: Array[float] = []
var _firme := 0.0           # resistência a travamento (não interrompe com golpes)
var _ja_levantou := false   # zumbi
var _caido := false
var _recuo := 0.0           # esqueleto recuando depois do corte


static func dados_de(t: String) -> Dictionary:
	if TIPOS.has(t):
		return TIPOS[t]
	return NOVOS.get(t, TIPOS["slime"])


static func mult_vida(nv: int) -> float:
	return 1.0 + 0.4 * (nv - 1)


static func mult_dano(nv: int) -> float:
	return 1.0 + 0.25 * (nv - 1)


static func cor_nivel(nv: int) -> Color:
	return CORES_NIVEL[clampi(nv - 1, 0, CORES_NIVEL.size() - 1)]


func _ready() -> void:
	add_to_group("inimigos")
	dados = dados_de(tipo).duplicate()
	dados["aggro"] = dados["aggro"] * DIFICULDADE["aggro"]
	dados["recarga"] = dados["recarga"] * DIFICULDADE["recarga"]
	var mv := mult_vida(nivel) * (2.2 if elite else 1.0) * DIFICULDADE["vida"]
	var md := mult_dano(nivel) * (1.4 if elite else 1.0) * DIFICULDADE["dano"]
	vida_maxima = maxi(1, int(round(dados["vida"] * mv)))
	vida_atual = vida_maxima
	velocidade = dados["velocidade"] * (1.0 + 0.05 * (nivel - 1)) * randf_range(0.92, 1.08) * DIFICULDADE["velocidade"]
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
	if tipo in ["golem", "espectro", "mae_podre", "guardiao", "bispo", "zumbi", "esqueleto", "sombra", "rei_ossudo", "devorador"]:
		anims["ataque"] = ["ataque.png", 12.0 if tipo in ["esqueleto", "sombra"] else 10.0, false]
	var humano: bool = tipo in HUMANOIDES
	if humano:
		# humanoides atacam virados para o alvo (4 direções)
		for d in ["baixo", "cima", "direita", "esquerda"]:
			anims["ataque_" + d] = ["ataque_%s.png" % d, 12.0, false]
	if tipo == "zumbi":
		anims["levantar"] = ["levantar.png", 6.0, false]
	if tipo == "esqueleto":
		anims["bloqueio"] = ["bloqueio.png", 8.0, false]
	var tq: int = dados.get("tam", 64)
	_sprite.sprite_frames = Quadros.criar(dados["pasta"], anims, Vector2i(tq, tq))
	_sprite.scale = Vector2.ONE * Jogo.ESCALA_PIXEL * esc
	_sprite.position = Vector2(0, -10 * esc)
	if humano:
		# figura em pé: pés perto da colisão
		_sprite.offset = Vector2(0, -16.0 if tq == 64 else -30.0)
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
	_alerta = maxf(0.0, _alerta - delta)
	_firme = maxf(0.0, _firme - delta)
	if morto or _caido:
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
	if tipo == "zumbi" and alvo == _jogador and _jogador.vida_atual < _jogador.vida_maxima * 0.5:
		vel *= 1.55 # sente o cheiro de sangue
	if tipo == "esqueleto" and alvo == _jogador:
		var dj := global_position.distance_to(_jogador.global_position)
		if _recuo > 0.0:
			_recuo -= delta
			dir = -global_position.direction_to(_jogador.global_position)
		elif dj < 70.0 and _t_ataque > 0.0:
			dir = dir.orthogonal() * (1.0 if int(_jitter.x) % 2 == 0 else -1.0) # circula esperando a brecha
	if tipo == "sombra":
		var longe: bool = alvo != _jogador or global_position.distance_to(_jogador.global_position) > 210.0
		var a_alvo := 0.16 if (longe and not _atacando) else 1.0
		_sprite.self_modulate.a = move_toward(_sprite.self_modulate.a, a_alvo, delta * 3.0)
		_barra.visible = _sprite.self_modulate.a > 0.5 and _barra_frente.visible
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
	var aggro: float = dados["aggro"] * (1.0 if _castelo != null else 1.4) * (2.4 if _alerta > 0.0 else 1.0)
	if jogador_ok and global_position.distance_to(_jogador.global_position) < aggro and _enxerga():
		if _alerta <= 0.0:
			_alertar_vizinhos()
		_alerta = maxf(_alerta, 3.0)
		return _jogador
	if _castelo != null and not _castelo.destruido:
		return _castelo
	if Jogo.modo != "defesa":
		# sem castelo: volta pra casa
		if global_position.distance_to(casa) > 12.0:
			_ponto_casa.global_position = casa
			return _ponto_casa
		return null
	return _jogador if jogador_ok else null


var _ve := true
var _t_ve := 0.0
static var _masmorra_cache := -1


## Nas masmorras os inimigos precisam de linha de visão (não te veem através das paredes).
func _enxerga() -> bool:
	if dados.get("chefe", false):
		return true
	if _masmorra_cache == -1 or Engine.get_physics_frames() % 120 == 0:
		_masmorra_cache = 1 if get_tree().get_first_node_in_group("masmorra") != null else 0
	if _masmorra_cache == 0:
		return true
	_t_ve -= get_physics_process_delta_time()
	if _t_ve <= 0.0:
		_t_ve = 0.3
		var q := PhysicsRayQueryParameters2D.create(global_position, _jogador.global_position, Jogo.CAMADA_CENARIO)
		_ve = get_world_2d().direct_space_state.intersect_ray(q).is_empty()
	return _ve or (_alerta > 0.0 and global_position.distance_to(_jogador.global_position) < 200.0)


## Um inimigo que te vê (ou apanha) chama os que estão por perto.
func _alertar_vizinhos() -> void:
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e != self and not e.morto and e.global_position.distance_squared_to(global_position) < 340.0 * 340.0:
			e._alerta = maxf(e._alerta, 5.0)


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
		"zumbi":
			if jogador_perto or (_jogador != null and not _jogador.morto and global_position.distance_to(_jogador.global_position) < alcance + 18.0):
				_iniciar_ataque(_jogador)
				return
		"esqueleto":
			if _jogador != null and not _jogador.morto and _recuo <= 0.0 \
					and global_position.distance_to(_jogador.global_position) < alcance + 70.0:
				_iniciar_ataque(_jogador)
				return
		"sombra":
			if _jogador != null and not _jogador.morto and alvo == _jogador:
				var d := global_position.distance_to(_jogador.global_position)
				if d < 330.0 and d > alcance + 10.0:
					_teleportar_atras()
					return
				if d <= alcance + 10.0:
					_iniciar_ataque(_jogador)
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
	if dados["voa"] and tipo != "espectro" and tipo != "sombra" and _castelo != null and not _castelo.destruido:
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
	tocar_ataque(alvo)
	_t_ataque = dados["recarga"]
	if tipo == "golem":
		_aviso = Efeito.criar(get_parent(), "aviso", global_position + Vector2(0, 14), 1.25 * dados["escala"], 0)
		if _aviso:
			_aviso.speed_scale = 0.5
	elif tipo == "esqueleto":
		# brilho vermelho de aviso antes do corte
		_sprite.modulate = Color(1.8, 0.6, 0.6)
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.3)


## Toca a animação de ataque virada para o alvo (humanoides) ou a única que existir
func tocar_ataque(alvo = null) -> void:
	if _sprite.sprite_frames.has_animation("ataque_baixo"):
		var dir := Vector2.DOWN
		if alvo != null and is_instance_valid(alvo):
			dir = global_position.direction_to(alvo.global_position)
		var nome := "ataque_baixo"
		if absf(dir.x) > absf(dir.y):
			nome = "ataque_direita" if dir.x > 0 else "ataque_esquerda"
		elif dir.y < 0:
			nome = "ataque_cima"
		_sprite.play(nome)
	else:
		_sprite.play("ataque")


func _quadro_mudou() -> void:
	if not _atacando or not String(_sprite.animation).begins_with("ataque"):
		return
	var q := _sprite.frame
	if tipo == "golem" and q == 5:
		_esmagar()
	elif tipo == "zumbi" and q == 4:
		_morder()
	elif tipo == "esqueleto" and q == 4 and _jogador != null:
		_empurrao = global_position.direction_to(_jogador.global_position) * 420.0
	elif tipo == "esqueleto" and q == 5:
		_cortar()
	elif tipo == "sombra" and (q == 3 or q == 5):
		_garras()
	elif tipo == "espectro" and q == 4:
		var alvo = _alvo_ataque
		if alvo != null and is_instance_valid(alvo):
			var m := Projetil.maldicao(get_parent(), global_position + Vector2(0, 4), alvo, int(round(dano_contato)),
				{"maldicao": [1.6, 0.75, 4.0 + 0.3 * (nivel - 1)], "empurrao": 120.0})
			if alvo != _jogador:
				m.collision_mask = Jogo.CAMADA_CONSTRUCOES | Jogo.CAMADA_CENARIO


func _alcance_corpo() -> float:
	return dados["raio"] * dados["escala"] + 24.0


func _morder() -> void:
	if _jogador == null or _jogador.morto:
		return
	if global_position.distance_to(_jogador.global_position) < _alcance_corpo() + 26.0:
		_jogador.receber_ataque(dano_contato, global_position,
			{"empurrao": 180.0, "lento": [0.55, 1.6], "sangramento": [1.0 + floorf(nivel / 3.0), 3.0]})


func _cortar() -> void:
	if _jogador == null or _jogador.morto:
		return
	Efeito.criar(get_parent(), "impacto", global_position + global_position.direction_to(_jogador.global_position) * 34.0, 1.3, 6)
	if global_position.distance_to(_jogador.global_position) < _alcance_corpo() + 34.0:
		_jogador.receber_ataque(dano_contato * 1.15, global_position, {"empurrao": 360.0})
	_recuo = 0.45


func _garras() -> void:
	if _jogador == null or _jogador.morto:
		return
	if global_position.distance_to(_jogador.global_position) < _alcance_corpo() + 30.0:
		var tirado: int = _jogador.receber_ataque(dano_contato * 0.7, global_position,
			{"empurrao": 200.0, "maldicao": [1.3, 0.85, 2.5]})
		if tirado > 0 and vida_atual < vida_maxima:
			var cura := mini(tirado, vida_maxima - vida_atual)
			vida_atual += cura
			Efeito.numero(get_parent(), "+%d" % cura, global_position, Color(0.75, 0.5, 1.0), 14)
			_atualizar_barra()


## Criatura sombria: some e reaparece nas costas do jogador
func _teleportar_atras() -> void:
	_t_ataque = dados["recarga"]
	var j = _jogador
	var tras: Vector2 = -j.velocity.normalized() if j.velocity.length() > 20.0 else Vector2.from_angle(randf() * TAU)
	var destino: Vector2 = j.global_position + tras * 64.0
	var fx := Efeito.criar(get_parent(), "impacto", global_position, 1.4, 0)
	if fx:
		fx.modulate = Color(0.6, 0.3, 1.0)
	_sprite.self_modulate.a = 0.0
	global_position = destino
	var fx2 := Efeito.criar(get_parent(), "impacto", destino, 1.4, 0)
	if fx2:
		fx2.modulate = Color(0.6, 0.3, 1.0)
	await get_tree().create_timer(0.28, false).timeout # janela para reagir (rolar!)
	if not morto and not _caido and is_instance_valid(_jogador):
		_sprite.self_modulate.a = 1.0
		_iniciar_ataque(_jogador)
		_t_ataque = dados["recarga"]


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
	if morto or _caido:
		return
	_alerta = maxf(_alerta, 4.0)
	if tipo == "esqueleto" and not _atacando and not _tomando_dano and randf() < 0.4:
		# escudo na frente: bloqueia quase tudo
		valor = maxi(1, int(valor * 0.2))
		Efeito.numero(get_parent(), "BLOQUEIO", global_position + Vector2(0, -30), Color(0.8, 0.85, 1.0), 14)
		_sprite.play("bloqueio")
		_tomando_dano = true
		_tirar_vida(valor, Color(0.7, 0.7, 0.8))
		return
	# resistência: 3 golpes seguidos e ele para de ser interrompido por um tempo
	var agora := Time.get_ticks_msec() / 1000.0
	_hits.append(agora)
	while _hits.size() > 0 and agora - _hits[0] > 1.4:
		_hits.pop_front()
	if _hits.size() >= 3 and _firme <= 0.0:
		_firme = 1.6
		_hits.clear()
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
	if not _atacando and _firme <= 0.0:
		_tomando_dano = true
		_sprite.play("dano")
	elif _firme > 0.0:
		_sprite.self_modulate = Color(1.6, 1.6, 1.6)
		create_tween().tween_property(_sprite, "self_modulate", Color.WHITE, 0.1)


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
	if morto or _caido:
		return
	if tipo == "zumbi" and not _ja_levantou and randf() < 0.4:
		_cair_e_levantar()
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
	var bonus := 1.0
	if _jogador != null and is_instance_valid(_jogador) and "mods" in _jogador:
		bonus += _jogador.mods.get("essencia", 0.0)
	Moeda.soltar_total(pai, global_position, int(ouro * bonus))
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


func _cair_e_levantar() -> void:
	_ja_levantou = true
	_caido = true
	_atacando = false
	_tomando_dano = false
	collision_layer = 0
	_barra.visible = false
	_sprite.play("morte")
	await get_tree().create_timer(2.2, false).timeout
	if not is_instance_valid(self):
		return
	_sprite.play("levantar")
	Efeito.numero(get_parent(), "Ele se levanta...", global_position + Vector2(0, -40), Color(0.6, 0.9, 0.5), 14)
	await _sprite.animation_finished
	vida_atual = maxi(1, vida_maxima / 2)
	collision_layer = Jogo.CAMADA_INIMIGOS
	_caido = false
	_barra.visible = true
	_atualizar_barra()
	_alerta = 6.0
	_animar(Vector2.DOWN)


func _animacao_terminou() -> void:
	var a := String(_sprite.animation)
	if a == "morte":
		if _caido:
			return
		queue_free()
	elif a == "bloqueio":
		_tomando_dano = false
		_animar(Vector2.DOWN)
	elif a == "levantar":
		return
	elif a == "dano":
		_tomando_dano = false
		_animar(Vector2.DOWN)
	elif a.begins_with("ataque"):
		_atacando = false
		_animar(Vector2.DOWN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ponto_casa) and _ponto_casa.get_parent() == null:
		_ponto_casa.free()
