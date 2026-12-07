class_name Mundo
extends Node2D
## MODO HISTÓRIA — "O Último Fragmento".
## Um mundo contínuo de 4 regiões (estilo soulslike), da esquerda para a direita:
##   Vila de Cinzas → Bosque dos Enforcados → Minas que Choram → Catedral do Eclipse
## Altares de brasa são checkpoints (descansar = salvar, curar, encher frascos e os inimigos voltam).
## Morrer derruba a sua Essência no chão (mancha). Chefes trancam a passagem com névoa.

signal mapa_carregado

const LARG_ZONA := 2400.0
const ALTURA := 1200.0 # o mundo vai de -1200 a 1200 em y (mapa amplo)
const ZONAS := ["vila", "bosque", "minas", "catedral"]

const AMBIENTE := {
	"vila": {"luz": Color(0.80, 0.68, 0.66), "chao": "chao_vila", "particula": Color(1.0, 0.55, 0.3, 0.8), "sobe": true},
	"bosque": {"luz": Color(0.56, 0.66, 0.58), "chao": "chao_bosque", "particula": Color(0.75, 1.0, 0.5, 0.9), "sobe": true},
	"minas": {"luz": Color(0.46, 0.46, 0.58), "chao": "chao_minas", "particula": Color(0.7, 0.7, 0.75, 0.5), "sobe": false},
	"catedral": {"luz": Color(0.55, 0.38, 0.46), "chao": "chao_catedral", "particula": Color(1.0, 0.3, 0.4, 0.8), "sobe": true},
}

const ALTARES := {
	"altar_vila": Vector2(420, 40),
	"altar_bosque": Vector2(2680, 40),
	"altar_minas": Vector2(5080, 40),
	"altar_catedral": Vector2(7480, 40),
}

# chefe -> [posição, flag no save, falas de entrada]
const CHEFES := {
	"mae_podre": [Vector2(4250, 0), "chefe_mae", "chefe_mae"],
	"guardiao": [Vector2(6650, 0), "chefe_guardiao", "chefe_guardiao"],
	"bispo": [Vector2(9050, 0), "chefe_bispo", "chefe_bispo"],
}

# portões de névoa: x da passagem -> flag que abre
const PORTOES := {4800.0: "chefe_mae", 7200.0: "chefe_guardiao"}

# inimigos por região: [tipo, nível, quantidade, chance de elite]
const HORDA := {
	"vila": [["slime", 1, 5, 0.0], ["morcego", 1, 4, 0.0], ["zumbi", 1, 5, 0.05], ["slime", 2, 3, 0.1]],
	"bosque": [["slime", 3, 5, 0.1], ["morcego", 3, 6, 0.1], ["zumbi", 3, 5, 0.1], ["espectro", 2, 4, 0.0],
		["sombra", 3, 3, 0.0], ["golem", 2, 2, 0.0]],
	"minas": [["golem", 4, 5, 0.15], ["morcego", 4, 6, 0.1], ["esqueleto", 4, 6, 0.15], ["espectro", 4, 3, 0.1],
		["zumbi", 4, 3, 0.2]],
	"catedral": [["espectro", 6, 6, 0.2], ["esqueleto", 6, 6, 0.25], ["sombra", 6, 5, 0.2], ["golem", 6, 3, 0.25],
		["morcego", 6, 4, 0.2]],
}

const RECURSOS := {
	"vila": {"arvore": 34, "rocha": 16, "erva": 16, "ferro": 4},
	"bosque": {"arvore": 46, "erva": 24, "cristal": 6, "rocha": 9},
	"minas": {"rocha": 22, "ferro": 22, "cristal": 12},
	"catedral": {"cristal": 14, "ferro": 9, "erva": 6},
}

# entradas das masmorras (dungeons) no mundo
const ENTRADAS := {"catacumbas": Vector2(1850, 560), "poco": Vector2(5950, -590)}

const NOTAS_POS := {
	"nota_forca": Vector2(980, -300), "nota_crianca": Vector2(1560, 380), "nota_casca": Vector2(2050, -520),
	"nota_bosque": Vector2(3420, 430), "nota_minas": Vector2(5620, -430), "nota_minas2": Vector2(6260, 400),
	"nota_catedral": Vector2(8000, -390), "nota_catedral2": Vector2(8560, 330),
}

@onready var knight: CharacterBody2D = $knight
@onready var hud = $HUDjogador

var rng := RandomNumberGenerator.new()
var _modulo: CanvasModulate
var _particulas: CPUParticles2D
var _zona := -1
var _chefes := {}       # tipo -> Chefe
var _portoes := {}      # flag -> Node2D
var _ocupados: Array[Vector2] = []
var _t_cull := 0.0
var _encerrando := false
var _tela: CanvasLayer
var _preto: ColorRect
var _txt_grande: Label


func _ready() -> void:
	add_to_group("mundo")
	y_sort_enabled = true
	Jogo.modo = "historia"
	rng.seed = 20260917
	if not Jogo.historia.get("aceso_altar_vila", false):
		Jogo.historia["aceso_altar_vila"] = true
	knight.set_physics_process(false)
	knight.position = ALTARES.get(Jogo.altar_atual, ALTARES["altar_vila"]) + Vector2(0, 110)
	if Jogo.retorno_masmorra != Vector2.INF:
		knight.position = Jogo.retorno_masmorra
		Jogo.retorno_masmorra = Vector2.INF

	_criar_tela()
	_criar_chao()
	_criar_limites()
	for a in ALTARES:
		_ocupar(ALTARES[a], 260)
		Interagivel.criar(self, "altar", a, ALTARES[a])
	for t in CHEFES:
		_ocupar(CHEFES[t][0], 520)
	for m in ENTRADAS:
		_ocupar(ENTRADAS[m], 170)
		Interagivel.criar(self, "entrada", m, ENTRADAS[m])
	_criar_pois()
	_criar_vila()
	_criar_bosque()
	_criar_minas()
	_criar_catedral()
	for n in NOTAS_POS:
		Interagivel.criar(self, "nota", n, NOTAS_POS[n])
	_baus()
	for i in ZONAS.size():
		_povoar(i)
		_decorar(i)
	_criar_chefes()
	if Jogo.pos_mancha != Vector2.INF and Jogo.essencia_perdida > 0:
		Interagivel.criar(self, "mancha", "", Jogo.pos_mancha)

	_modulo = CanvasModulate.new()
	add_child(_modulo)
	_criar_luz_jogador()
	PosProcesso.adicionar(self, {"saturacao": 1.22, "contraste": 1.15})
	var menu = load("res://UI/menu_jogo.gd").new()
	menu.name = "MenuJogo"
	add_child(menu)
	var dl := Dialogo.new()
	dl.name = "Dialogo"
	add_child(dl)
	knight.jogador_morreu.connect(_morte)

	var cam := knight.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.limit_left = 0
		cam.limit_right = int(LARG_ZONA * ZONAS.size())
		cam.limit_top = int(-ALTURA)
		cam.limit_bottom = int(ALTURA)
	_atualizar_zona(true)
	await get_tree().create_timer(0.35).timeout
	var tw := create_tween()
	tw.tween_property(_preto, "color:a", 0.0, 1.2)
	knight.set_physics_process(true)
	mapa_carregado.emit()
	if not Jogo.historia.get("falou_maren", false):
		await get_tree().create_timer(0.8).timeout
		await conversar("maren")


# ================================================================== construção do mundo
func _criar_tela() -> void:
	_tela = CanvasLayer.new()
	_tela.layer = 25
	_tela.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_tela)
	_preto = ColorRect.new()
	_preto.color = Color(0, 0, 0, 1)
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(_preto)
	_txt_grande = Jogo.rotulo("", 72, Color(0.75, 0.1, 0.12), Jogo.FONTE_TITULO)
	_txt_grande.set_anchors_preset(Control.PRESET_FULL_RECT)
	_txt_grande.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_txt_grande.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_txt_grande.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_txt_grande.modulate.a = 0.0
	_tela.add_child(_txt_grande)


func _criar_chao() -> void:
	for i in ZONAS.size():
		var s := Sprite2D.new()
		s.texture = load("res://historia/arte/%s.png" % AMBIENTE[ZONAS[i]]["chao"])
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, (LARG_ZONA + 40) / Jogo.ESCALA_PIXEL, ALTURA * 2 / Jogo.ESCALA_PIXEL)
		s.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
		s.position = Vector2(i * LARG_ZONA - 20, -ALTURA)
		s.z_index = -10
		add_child(s)
	# estrada de terra batida atravessando a vila e o bosque, tapete na catedral, trilhos na mina
	_faixa("res://historia/arte/v5/estrada.png", Rect2(0, -42, 7250, 84), -9)
	_faixa("res://historia/arte/tapete.png", Rect2(7300, -48, 2300, 96), -9)
	_faixa("res://historia/arte/trilho.png", Rect2(4800, -230, 2400, 42), -9)
	_faixa("res://historia/arte/trilho.png", Rect2(4800, 250, 2400, 42), -9)


func _faixa(arq: String, r: Rect2, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = load(arq)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, r.size.x / Jogo.ESCALA_PIXEL, r.size.y / Jogo.ESCALA_PIXEL)
	s.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	s.position = r.position
	s.z_index = z
	add_child(s)


func _criar_limites() -> void:
	var corpo := StaticBody2D.new()
	corpo.collision_layer = Jogo.CAMADA_CENARIO
	corpo.collision_mask = 0
	var w := LARG_ZONA * ZONAS.size()
	var rets := [Rect2(-200, -ALTURA - 200, w + 400, 200), Rect2(-200, ALTURA - 30, w + 400, 230),
		Rect2(-200, -ALTURA, 200, ALTURA * 2), Rect2(w, -ALTURA, 200, ALTURA * 2)]
	# muralhas entre as regiões, com uma passagem no meio
	for i in range(1, ZONAS.size()):
		var x := i * LARG_ZONA
		rets.append(Rect2(x - 30, -ALTURA, 60, ALTURA - 170))
		rets.append(Rect2(x - 30, 170, 60, ALTURA - 170))
		var arq := "res://historia/arte/arvore_morta.png" if i == 1 else ("res://historia/arte/viga.png" if i == 2 else "res://historia/arte/pilar.png")
		var tam := Vector2i(64, 104) if i == 1 else (Vector2i(64, 80) if i == 2 else Vector2i(48, 112))
		var y := -ALTURA + 30
		while y < ALTURA:
			if absf(y) > 190:
				_prop(arq, tam, Vector2(x + rng.randf_range(-12, 12), y), 0.0)
			y += 64
		if PORTOES.has(x) and not Jogo.historia.get(PORTOES[x], false):
			_portao(x, PORTOES[x])
	for r in rets:
		var c := CollisionShape2D.new()
		var f := RectangleShape2D.new()
		f.size = r.size
		c.shape = f
		c.position = r.get_center()
		corpo.add_child(c)
	add_child(corpo)


func _portao(x: float, flag: String) -> void:
	var p := StaticBody2D.new()
	p.position = Vector2(x, 0)
	p.collision_layer = Jogo.CAMADA_CENARIO
	p.collision_mask = 0
	var c := CollisionShape2D.new()
	var f := RectangleShape2D.new()
	f.size = Vector2(56, 360)
	c.shape = f
	p.add_child(c)
	for k in 4:
		var s := AnimatedSprite2D.new()
		s.sprite_frames = Quadros.tira("res://historia/arte/nevoa.png", Vector2i(32, 64), 9.0, true)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
		s.position = Vector2(0, -168 + k * 112)
		s.play("default")
		s.frame = k * 2
		s.z_index = 4
		p.add_child(s)
	add_child(p)
	_portoes[flag] = p


## Objeto de cenário com o pé na posição (y-sort correto). raio > 0 = bloqueia passagem
func _prop(arq: String, tam: Vector2i, pos: Vector2, raio := 14.0, fps := 0.0, variante := -1) -> Node2D:
	var tex: Texture2D = load(arq)
	var no: Node2D
	if fps > 0.0:
		var a := AnimatedSprite2D.new()
		a.sprite_frames = Quadros.tira(arq, tam, fps, true)
		a.play("default")
		a.frame = rng.randi() % a.sprite_frames.get_frame_count("default")
		a.offset = Vector2(0, -tam.y / 2.0 + 4)
		a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		a.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
		no = a
	else:
		var s := Sprite2D.new()
		s.texture = tex
		s.hframes = maxi(1, tex.get_width() / tam.x)
		s.frame = variante if variante >= 0 else rng.randi() % s.hframes
		s.offset = Vector2(0, -tam.y / 2.0 + 4)
		s.flip_h = rng.randf() < 0.5
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
		no = s
	if raio > 0.0:
		var corpo := StaticBody2D.new()
		corpo.collision_layer = Jogo.CAMADA_CENARIO
		corpo.collision_mask = 0
		var c := CollisionShape2D.new()
		var f := CircleShape2D.new()
		f.radius = raio
		c.shape = f
		corpo.add_child(c)
		corpo.position = pos
		corpo.add_child(no)
		no.position = Vector2.ZERO
		add_child(corpo)
		_ocupar(pos, raio + 30)
		return corpo
	no.position = pos
	add_child(no)
	return no


func _luz(pos: Vector2, cor: Color, energia := 0.9, escala := 2.5) -> void:
	var l := PointLight2D.new()
	l.texture = Interagivel._textura_luz()
	l.color = cor
	l.energy = energia
	l.texture_scale = escala
	l.position = pos
	add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "energy", energia * 0.8, rng.randf_range(0.25, 0.5))
	tw.tween_property(l, "energy", energia, rng.randf_range(0.25, 0.5))


func _ocupar(p: Vector2, r: float) -> void:
	_ocupados.append(Vector2(p.x, p.y))
	_ocupados.append(Vector2(r, 0)) # par (posição, raio)


func _livre(p: Vector2, r: float) -> bool:
	for i in range(0, _ocupados.size(), 2):
		if p.distance_to(_ocupados[i]) < _ocupados[i + 1].x + r:
			return false
	return true


func _ponto(zona: int, margem := 120.0, r := 30.0) -> Vector2:
	for t in 40:
		var p := Vector2(rng.randf_range(zona * LARG_ZONA + margem, (zona + 1) * LARG_ZONA - margem),
			rng.randf_range(-ALTURA + margem, ALTURA - margem))
		if absf(p.y) < 70.0 and rng.randf() < 0.7:
			continue # deixa a estrada livre
		if _livre(p, r):
			return p
	return Vector2.INF


func _espalhar(zona: int, arq: String, tam: Vector2i, qtd: int, raio := 14.0, fps := 0.0) -> void:
	for i in qtd:
		var p := _ponto(zona, 90.0, raio + 20.0)
		if p != Vector2.INF:
			_prop(arq, tam, p, raio, fps)


# ------------------------------------------------------------------ regiões
# ================================================================== lugares para fazer coisas
## Vilarejos, mercados, forjas, acampamentos, pedreiras e veios: comerciantes, bancadas de craft
## e áreas de mineração concentrada.
func _poi(arq: String, tam: Vector2i, pos: Vector2, raio := 18.0, fps := 0.0, variante := -1) -> void:
	_prop("res://historia/arte/v5/" + arq, tam, pos, raio, fps, variante)


func _estacao(id: String, pos: Vector2) -> void:
	Interagivel.criar(self, "estacao", id, pos)
	_ocupar(pos, 70)


func _mercador(id: String, pos: Vector2) -> void:
	Interagivel.criar(self, "mercador", id, pos)
	_ocupar(pos, 60)


func _veio(tipos: Array, centro: Vector2, raio: float, n: int) -> void:
	for k in n:
		for t in 12:
			var p := centro + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20, raio)
			if _livre(p, 34):
				var r := Recurso.new()
				r.tipo = tipos[k % tipos.size()]
				r.tempo_renascer = 0.0
				r.position = p
				add_child(r)
				_ocupar(p, 26)
				break


func _criar_pois() -> void:
	# ---- VILA DE CINZAS: praça do mercado, forja do Doran, pedreira e cemitério
	var praca := Vector2(1180, -430)
	_poi("barraca.png", Vector2i(88, 76), praca + Vector2(0, -40), 40.0, 0.0, 0)
	_mercador("ysolde", praca + Vector2(0, 30))
	_estacao("alquimia", praca + Vector2(190, -20))
	_estacao("bancada", praca + Vector2(-200, 10))
	_poi("poco.png", Vector2i(48, 52), praca + Vector2(-80, 150), 26.0)
	_poi("caixotes.png", Vector2i(40, 36), praca + Vector2(110, -70), 18.0)
	_poi("barril.png", Vector2i(24, 32), praca + Vector2(140, -60), 10.0)
	_poi("barril.png", Vector2i(24, 32), praca + Vector2(-120, -60), 10.0)
	_ocupar(praca, 260)
	_estacao("bigorna", Vector2(930, 250))
	_poi("toras.png", Vector2i(56, 36), Vector2(1010, 330), 20.0)
	_poi("caixotes.png", Vector2i(40, 36), Vector2(720, 320), 18.0)
	for x in [300.0, 800.0, 1300.0, 1800.0, 2250.0]:
		_poi("lampiao.png", Vector2i(16, 52), Vector2(x, -80), 6.0, 2.0)
		_luz(Vector2(x + 10, -110), Color(1.0, 0.7, 0.4), 0.7, 1.8)
	var pedreira := Vector2(560, -920)
	_poi("placa.png", Vector2i(32, 40), pedreira + Vector2(220, 180), 8.0)
	_poi("caixotes.png", Vector2i(40, 36), pedreira + Vector2(-200, 120), 18.0)
	_veio(["rocha", "rocha", "ferro"], pedreira, 230.0, 14)
	for k in 6:
		_poi("cerca.png", Vector2i(56, 28), Vector2(1550 + k * 96, 600), 0.0)
	# ---- BOSQUE: acampamento dos lenhadores, jardim de ervas e cogumelos
	var acamp := Vector2(3150, -720)
	_poi("tenda.png", Vector2i(72, 60), acamp + Vector2(-130, -60), 34.0, 0.0, 0)
	_poi("tenda.png", Vector2i(72, 60), acamp + Vector2(120, -80), 34.0, 0.0, 1)
	_prop("res://historia/arte/fogueira.png", Vector2i(40, 40), acamp + Vector2(0, 40), 16.0, 10.0)
	_luz(acamp + Vector2(0, 20), Color(1.0, 0.55, 0.25), 1.0, 3.0)
	_mercador("andarilho", acamp + Vector2(70, 90))
	_estacao("bancada", acamp + Vector2(-170, 110))
	_estacao("alquimia", acamp + Vector2(210, 70))
	for k in 3:
		_poi("toras.png", Vector2i(56, 36), acamp + Vector2(-300 + k * 70, 200), 20.0)
	_ocupar(acamp, 240)
	_veio(["erva", "erva", "arvore"], Vector2(2900, 820), 260.0, 14)
	for k in 14:
		var p := _ponto(1, 100, 10)
		if p != Vector2.INF:
			_poi("cogumelos.png", Vector2i(20, 16), p, 0.0)
	# ---- MINAS: acampamento mineiro (forja + Gaspar) e o Veio Profundo
	var mina := Vector2(5450, 720)
	_poi("tenda.png", Vector2i(72, 60), mina + Vector2(-160, -40), 34.0, 0.0, 1)
	_poi("tenda.png", Vector2i(72, 60), mina + Vector2(170, -60), 34.0, 0.0, 0)
	_mercador("gaspar", mina + Vector2(0, -20))
	_estacao("bigorna", mina + Vector2(-60, 140))
	_estacao("bancada", mina + Vector2(120, 130))
	_poi("caixotes.png", Vector2i(40, 36), mina + Vector2(260, 60), 18.0)
	_poi("barril.png", Vector2i(24, 32), mina + Vector2(-260, 70), 10.0)
	_prop("res://historia/arte/carrinho.png", Vector2i(48, 40), mina + Vector2(-240, 170), 18.0)
	for k in 3:
		_poi("lampiao.png", Vector2i(16, 52), mina + Vector2(-200 + k * 200, 250), 6.0, 2.0)
	_luz(mina, Color(1.0, 0.7, 0.4), 0.9, 4.0)
	_ocupar(mina, 280)
	var veio := Vector2(6600, -900)
	_veio(["cristal", "ferro", "cristal", "rocha"], veio, 280.0, 18)
	for k in 4:
		_luz(veio + Vector2.from_angle(k * 1.6) * 150.0, Color(0.5, 0.75, 1.0), 0.7, 2.4)
	# ---- CATEDRAL: o Penitente e o cemitério dos fiéis
	_mercador("penitente", Vector2(7720, 420))
	_prop("res://historia/arte/candelabro.png", Vector2i(24, 56), Vector2(7650, 400), 8.0, 8.0)
	_prop("res://historia/arte/candelabro.png", Vector2i(24, 56), Vector2(7790, 400), 8.0, 8.0)
	_luz(Vector2(7720, 360), Color(1.0, 0.5, 0.4), 0.8, 2.4)
	_ocupar(Vector2(7720, 420), 120)
	for k in 18:
		var p := Vector2(8000 + (k % 6) * 140, 760 + (k / 6) * 130) + Vector2(rng.randf_range(-20, 20), rng.randf_range(-10, 10))
		_prop("res://historia/arte/tumulo.png", Vector2i(32, 40), p, 10.0)


## Baús escondidos pelo mapa (3 por região): Essência, materiais e, às vezes, peças de equipamento
func _baus() -> void:
	for i in ZONAS.size():
		for k in 3:
			var p := _ponto(i, 200, 40)
			if p != Vector2.INF:
				var b := Interagivel.criar(self, "bau", "mundo_%d_%d" % [i, k], p)
				b.set_meta("zona", i)
				_ocupar(p, 40)


func abrir_bau(b: Interagivel) -> void:
	Jogo.historia["bau_" + b.id] = true
	var z: int = b.get_meta("zona", 0)
	var ouro := 40 + z * 60 + rng.randi() % 40
	Jogo.ganhar_ouro(ouro)
	var linhas := ["+%d %s" % [ouro, Jogo.nome_moeda()]]
	var rec: String = [["madeira", "pedra"], ["erva", "madeira"], ["ferro", "cristal"], ["cristal", "ferro"]][z][randi() % 2]
	var q := 3 + randi() % 4
	Jogo.ganhar_recurso(rec, q)
	linhas.append("+%d %s" % [q, rec])
	var raridades: Array = [["comum"], ["comum", "raro"], ["raro"], ["raro", "epico"]][z]
	var pecas := Equip.ITENS.keys().filter(func(k): return Equip.item(k)["raridade"] in raridades \
		and not Jogo.inventario.has(k) and not k.begins_with("espada") and not k.begins_with("cajado"))
	if pecas.size() and randf() < 0.7:
		var pid: String = pecas[randi() % pecas.size()]
		Equip.ganhar(pid)
		linhas.append("Peça: " + Equip.item(pid)["nome"])
	Efeito.criar(self, "nova_gelo", b.global_position, 0.8, 6)
	hud.mostrar_regiao("BAÚ ABERTO", "  ·  ".join(linhas))
	Jogo.salvar_historia(knight)


## Grama, flores, arbustos, pedrinhas: o chão nunca fica vazio
func _decorar(i: int) -> void:
	var zona: String = ZONAS[i]
	var flores: int = {"vila": 40, "bosque": 70, "minas": 6, "catedral": 10}[zona]
	var arbustos: int = {"vila": 30, "bosque": 50, "minas": 6, "catedral": 12}[zona]
	var pedras: int = {"vila": 20, "bosque": 18, "minas": 50, "catedral": 30}[zona]
	for k in flores:
		var p := Vector2(rng.randf_range(i * LARG_ZONA + 40, (i + 1) * LARG_ZONA - 40), rng.randf_range(-ALTURA + 40, ALTURA - 40))
		var f := _animado("res://mapa1/novo/flor%d.png" % rng.randi_range(0, 3), Vector2i(16, 20), p, Vector2(0, -9))
		f.z_index = -1
	for k in arbustos:
		var p := _ponto(i, 60, 20)
		if p != Vector2.INF:
			_animado("res://mapa1/novo/arbusto.png", Vector2i(40, 28), p, Vector2(0, -10))
	for k in pedras:
		var p := _ponto(i, 60, 16)
		if p != Vector2.INF:
			_prop("res://mapa1/novo/pedra%d.png" % rng.randi_range(0, 1), Vector2i(40, 32), p, 0.0)


func _animado(arq: String, tam: Vector2i, p: Vector2, desloc: Vector2) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = Quadros.tira(arq, tam, 3.5, true)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	s.offset = desloc
	s.position = p
	s.speed_scale = rng.randf_range(0.7, 1.2)
	add_child(s)
	s.play("default")
	s.frame = rng.randi() % s.sprite_frames.get_frame_count("default")
	return s


func _criar_vila() -> void:
	var A := "res://historia/arte/"
	var fog: Vector2 = ALTARES["altar_vila"] + Vector2(150, 40)
	_prop(A + "fogueira.png", Vector2i(40, 40), fog, 16.0, 10.0)
	_luz(fog + Vector2(0, -20), Color(1.0, 0.55, 0.25), 1.1, 3.2)
	Interagivel.criar(self, "npc", "maren", ALTARES["altar_vila"] + Vector2(-110, -40))
	Interagivel.criar(self, "npc", "doran", Vector2(820, 220))
	_ocupar(Vector2(820, 220), 140)
	_prop(A + "forca.png", Vector2i(56, 96), Vector2(1250, -60), 16.0)
	_prop(A + "forca.png", Vector2i(56, 96), Vector2(1380, -70), 16.0)
	_prop(A + "forca.png", Vector2i(56, 96), Vector2(1310, 150), 16.0)
	_prop(A + "casca.png", Vector2i(48, 48), Vector2(2050, -470), 0.0, 0.0, 1)
	_espalhar(0, A + "casa_ruina.png", Vector2i(96, 88), 8, 44.0)
	_espalhar(0, A + "tumulo.png", Vector2i(32, 40), 14, 10.0)
	_espalhar(0, A + "ossos.png", Vector2i(32, 16), 10, 0.0)


func _criar_bosque() -> void:
	var A := "res://historia/arte/"
	_espalhar(1, A + "arvore_forca.png", Vector2i(64, 104), 18, 16.0)
	_espalhar(1, A + "arvore_morta.png", Vector2i(64, 104), 30, 16.0)
	_espalhar(1, A + "tumulo.png", Vector2i(32, 40), 6, 10.0)
	_espalhar(1, A + "ossos.png", Vector2i(32, 16), 12, 0.0)
	_espalhar(1, A + "casca.png", Vector2i(48, 48), 4, 0.0)


func _criar_minas() -> void:
	var A := "res://historia/arte/"
	_espalhar(2, A + "viga.png", Vector2i(64, 80), 16, 18.0)
	_espalhar(2, A + "carrinho.png", Vector2i(48, 40), 6, 18.0)
	_espalhar(2, A + "ossos.png", Vector2i(32, 16), 14, 0.0)
	_espalhar(2, A + "casca.png", Vector2i(48, 48), 3, 0.0)
	for i in 6:
		var p := _ponto(2, 200, 40)
		if p != Vector2.INF:
			_luz(p, Color(0.5, 0.75, 1.0), 0.6, 2.2) # veios de cristal brilhando


func _criar_catedral() -> void:
	var A := "res://historia/arte/"
	var x := 7400.0
	while x < 9500.0:
		for y in [-300.0, 300.0]:
			_prop(A + "pilar.png", Vector2i(48, 112), Vector2(x, y), 20.0)
		if int(x) % 480 < 240:
			for y in [-160.0, 160.0]:
				_prop(A + "candelabro.png", Vector2i(24, 56), Vector2(x + 120, y), 8.0, 8.0)
				if absf(x - 8400) < 1200:
					_luz(Vector2(x + 120, y - 60), Color(1.0, 0.45, 0.35), 0.7, 1.8)
		x += 240.0
	_espalhar(3, A + "estatua.png", Vector2i(56, 96), 6, 20.0)
	_espalhar(3, A + "tumulo.png", Vector2i(32, 40), 5, 10.0)
	_espalhar(3, A + "ossos.png", Vector2i(32, 16), 10, 0.0)


func _povoar(i: int) -> void:
	var zona: String = ZONAS[i]
	for tipo in RECURSOS[zona]:
		for k in RECURSOS[zona][tipo]:
			var p := _ponto(i, 100, 30)
			if p == Vector2.INF:
				continue
			var r := Recurso.new()
			r.tipo = tipo
			r.tempo_renascer = 0.0
			r.position = p
			add_child(r)
			_ocupar(p, 26)
	for h in HORDA[zona]:
		for k in int(h[2] * 1.4):
			var p := _ponto(i, 150, 30)
			if p == Vector2.INF or (i == 0 and p.x < 900):
				continue
			var e := Inimigo.new()
			e.tipo = h[0]
			e.nivel = h[1]
			e.elite = rng.randf() < h[3]
			e.casa = p
			e.position = p
			add_child(e)


func _criar_chefes() -> void:
	for t in CHEFES:
		var info: Array = CHEFES[t]
		if Jogo.historia.get(info[1], false):
			continue
		var c := Chefe.new()
		c.tipo = t
		c.nivel = 1
		c.casa = info[0]
		c.position = info[0]
		add_child(c)
		c.chefe_morto.connect(_chefe_derrotado.bind(t))
		_chefes[t] = c


func _criar_luz_jogador() -> void:
	# o próprio orb é a luz do mundo
	var l := PointLight2D.new()
	l.texture = Interagivel._textura_luz()
	l.color = Color(1.0, 0.86, 0.7)
	l.energy = 0.85
	l.texture_scale = 5.0
	l.position = Vector2(0, -12)
	knight.add_child(l)
	_particulas = CPUParticles2D.new()
	_particulas.amount = 70
	_particulas.lifetime = 6.0
	_particulas.preprocess = 6.0
	_particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particulas.emission_rect_extents = Vector2(760, 460)
	_particulas.direction = Vector2(0.3, -1)
	_particulas.spread = 30.0
	_particulas.gravity = Vector2.ZERO
	_particulas.initial_velocity_min = 8.0
	_particulas.initial_velocity_max = 26.0
	_particulas.scale_amount_min = 2.0
	_particulas.scale_amount_max = 4.0
	_particulas.local_coords = false
	_particulas.z_index = 8
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.2, Color(1, 1, 1, 1))
	g.add_point(0.8, Color(1, 1, 1, 0.8))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	_particulas.color_ramp = g
	knight.add_child(_particulas)


# ================================================================== laço
func _process(delta: float) -> void:
	if _encerrando or knight == null:
		return
	_atualizar_zona(false)
	_t_cull -= delta
	if _t_cull <= 0.0:
		_t_cull = 0.4
		var pj := knight.global_position
		for e in get_tree().get_nodes_in_group("inimigos"):
			var perto: bool = e.global_position.distance_squared_to(pj) < 1500.0 * 1500.0
			if e is Chefe and e.ativo:
				perto = true
			e.set_physics_process(perto and not Jogo.em_dialogo)
		for r in get_tree().get_nodes_in_group("recursos"):
			r.set_process(r.global_position.distance_squared_to(pj) < 1300.0 * 1300.0)
	_vigiar_chefes()


func _atualizar_zona(forcar: bool) -> void:
	var z := clampi(int(knight.global_position.x / LARG_ZONA), 0, ZONAS.size() - 1)
	if z == _zona and not forcar:
		return
	_zona = z
	var amb: Dictionary = AMBIENTE[ZONAS[z]]
	if forcar:
		_modulo.color = amb["luz"]
	else:
		create_tween().tween_property(_modulo, "color", amb["luz"], 2.0)
	_particulas.color = amb["particula"]
	_particulas.direction = Vector2(0.3, -1) if amb["sobe"] else Vector2(0.2, 1)
	var nome: Array = Roteiro.REGIOES[ZONAS[z]]
	if hud and hud.has_method("mostrar_regiao"):
		hud.mostrar_regiao(nome[0], nome[1])


func _vigiar_chefes() -> void:
	for t in _chefes.keys():
		var c = _chefes[t]
		if not is_instance_valid(c) or c.morto:
			_chefes.erase(t)
			continue
		var d := knight.global_position.distance_to(c.global_position)
		if not c.ativo and d < 560.0 and not knight.morto and not Jogo.em_dialogo:
			_iniciar_chefe(t, c)
		elif c.ativo and knight.global_position.distance_to(c.casa) > 1250.0:
			# fugiu da arena: o chefe volta e se recompõe
			c.ativo = false
			c.vida_atual = c.vida_maxima
			c.global_position = c.casa
			hud.esconder_chefe()


func _iniciar_chefe(t: String, c: Chefe) -> void:
	c.ativo = true # evita disparar duas vezes
	c.set_physics_process(false)
	var vistos := "viu_" + t
	if not Jogo.historia.get(vistos, false):
		Jogo.historia[vistos] = true
		await Dialogo.obter(get_tree()).falar(Roteiro.falas(CHEFES[t][2]))
	if not is_instance_valid(c):
		return
	c.set_physics_process(true)
	c.ativar()
	hud.mostrar_chefe(c.dados["nome"], c)


func _chefe_derrotado(_c, t: String) -> void:
	var flag: String = CHEFES[t][1]
	Jogo.historia[flag] = true
	hud.esconder_chefe()
	hud.mostrar_regiao("GRANDE INIMIGO ABATIDO", Inimigo.dados_de(t)["nome"])
	Jogo.frascos_max = mini(Jogo.frascos_max + 1, 7)
	Jogo.frascos = Jogo.frascos_max
	Jogo.ganhar_recurso("cristal", 4)
	Jogo.ganhar_recurso("ferro", 4)
	Jogo.avisar("Um Frasco Rubro a mais. A névoa se dissipa.", 3.5)
	if _portoes.has(flag):
		var p: Node2D = _portoes[flag]
		_portoes.erase(flag)
		var tw := create_tween()
		tw.tween_property(p, "modulate:a", 0.0, 1.6)
		tw.tween_callback(p.queue_free)
	Jogo.salvar_historia(knight)
	if t == "bispo":
		_final()


func _final() -> void:
	_encerrando = true
	await get_tree().create_timer(2.5).timeout
	var dl := Dialogo.obter(get_tree())
	await dl.falar(Roteiro.falas("bispo_morre"))
	await dl.falar(Roteiro.falas("escolha_final"))
	var i: int = await dl.escolher(["Devorar o Eclipse", "Partir-se e devolver a luz"])
	Jogo.historia["final"] = "eclipse" if i == 0 else "amanhecer"
	Jogo.salvar_historia(knight)
	Jogo.cinematica = "final_eclipse" if i == 0 else "final_amanhecer"
	Jogo.cena_depois = "res://UI/tela inicial/telainicial.tscn"
	await _escurecer(1.5)
	get_tree().change_scene_to_file("res://historia/cinematica.tscn")


# ================================================================== NPCs, altares, morte
func conversar(id: String) -> void:
	var h := Jogo.historia
	var chave := ""
	match id:
		"maren":
			if not h.get("falou_maren", false):
				chave = "maren_intro"
				h["falou_maren"] = true
			elif h.get("chefe_bispo", false):
				chave = "maren_fim"
			elif h.get("chefe_guardiao", false):
				chave = "maren_3"
			elif h.get("chefe_mae", false):
				chave = "maren_2"
			else:
				chave = "maren_1"
		"doran":
			if not h.get("falou_doran", false):
				chave = "doran_intro"
				h["falou_doran"] = true
			elif h.get("chefe_guardiao", false):
				chave = "doran_2"
			else:
				chave = "doran_1"
	await Dialogo.obter(get_tree()).falar(Roteiro.falas(chave))
	if id == "doran":
		var m = get_node_or_null("MenuJogo")
		if m and m.has_method("abrir_estacao"):
			m.abrir_estacao("bigorna")


func entrar_masmorra(id: String) -> void:
	if _encerrando:
		return
	_encerrando = true
	Jogo.salvar_historia(knight)
	Jogo.guardar_estado(knight)
	Jogo.masmorra = {"id": id, "andar": 1, "seed": 7000 + (1 if id == "catacumbas" else 2) * 131}
	_txt_grande.text = Masmorra.DEFS[id]["nome"]
	_txt_grande.add_theme_color_override("font_color", Color(0.85, 0.75, 0.68))
	_txt_grande.add_theme_font_size_override("font_size", 48)
	await _escurecer(0.9)
	get_tree().change_scene_to_file("res://masmorra/masmorra.tscn")


func usar_altar(id: String, altar: Node, jogador) -> void:
	if not Jogo.historia.get("aceso_" + id, false):
		Jogo.historia["aceso_" + id] = true
		Jogo.altar_atual = id
		Efeito.criar(self, "nova_gelo", altar.global_position + Vector2(0, -20), 1.2, 6)
		hud.mostrar_regiao("ALTAR ACESO", "a brasa guarda o seu caminho")
		Jogo.salvar_historia(jogador)
		var novo := Interagivel.criar(self, "altar", id, altar.position)
		altar.queue_free()
		novo.modulate.a = 0.0
		create_tween().tween_property(novo, "modulate:a", 1.0, 0.6)
		return
	# menu do altar (como a fogueira de Dark Souls)
	var op: int = await Dialogo.obter(get_tree()).escolher(["Descansar", "Fortalecer a alma (%s: %d)" % [Jogo.nome_moeda(), Jogo.ouro], "Sair"])
	if op == 1:
		var f := Fortalecer.abrir(get_tree())
		await f.fechado
		return
	if op != 0:
		return
	# descansar
	_encerrando = true
	Jogo.em_dialogo = true
	Jogo.altar_atual = id
	jogador.curar(jogador.vida_maxima, false)
	Jogo.salvar_historia(jogador)
	_txt_grande.text = "Você descansa.\nO que morreu volta a andar."
	_txt_grande.add_theme_color_override("font_color", Color(1.0, 0.78, 0.55))
	_txt_grande.add_theme_font_size_override("font_size", 44)
	await _escurecer(1.0)
	await get_tree().create_timer(1.4).timeout
	_recarregar()


func _morte() -> void:
	if _encerrando:
		return
	_encerrando = true
	Jogo.essencia_perdida = Jogo.ouro # a mancha antiga se perde (como em Dark Souls)
	Jogo.pos_mancha = knight.global_position if Jogo.ouro > 0 else Vector2.INF
	Jogo.ouro = 0
	Jogo.salvar_historia(knight)
	hud.esconder_chefe()
	_txt_grande.text = "VOCÊ SE PERDEU"
	_preto.color = Color(0, 0, 0, 0)
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(_txt_grande, "modulate:a", 1.0, 1.2)
	tw.parallel().tween_property(_preto, "color:a", 0.55, 1.2)
	tw.tween_interval(1.6)
	tw.tween_property(_preto, "color:a", 1.0, 0.8)
	await tw.finished
	_recarregar()


func _escurecer(t: float) -> void:
	var tw := create_tween()
	tw.tween_property(_preto, "color:a", 1.0, t)
	tw.parallel().tween_property(_txt_grande, "modulate:a", 1.0, t)
	await tw.finished


func _recarregar() -> void:
	Jogo.em_dialogo = false
	Jogo.carregar_historia()
	get_tree().reload_current_scene()
