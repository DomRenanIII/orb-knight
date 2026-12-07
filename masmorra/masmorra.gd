class_name Masmorra
extends Node2D
## MASMORRAS: andares gerados por salas ligadas por corredores (sempre os mesmos para cada masmorra
## do modo história; aleatórios na Masmorra Infinita).
## Tipos de sala:
##   início   — escada de volta (ou de saída)
##   combate  — grupo de inimigos que acordam juntos
##   desafio  — as grades fecham e vêm duas hordas; vencer abre um baú melhor
##   armadilha— chão de espinhos que sobem em ritmo; baú no fundo
##   tesouro  — baú guardado
##   chefe    — as grades fecham; o chefe exclusivo da masmorra; relíquia + portal de saída

const TILE := 56.0          # 32 px x 1.75
const CW := 17              # tamanho de cada célula da grade de salas (em tiles)
const CH := 13
const MW := 5
const MH := 4

const DEFS := {
	"catacumbas": {
		"nome": "Catacumbas de Vael", "sub": "onde os mortos não descansam", "tema": 0,
		"inimigos": ["zumbi", "zumbi", "esqueleto", "esqueleto", "slime"], "nivel": 3,
		"chefe": "rei_ossudo", "salas": 7, "reliquia": "coroa_ossian",
		"reliquia_nome": "Coroa de Ossian", "reliquia_desc": "Amuleto lendário: Vitalidade +20, Defesa +10, Força +6",
		"luz": Color(1.0, 0.6, 0.35), "ambiente": Color(0.40, 0.34, 0.38), "particula": Color(1.0, 0.75, 0.5, 0.5),
		"intro": [["narrador", "Aqui embaixo, Ossian ainda se acha rei. Os súditos dele não têm mais carne, mas obedecem."]],
		"chefe_fala": [["narrador", "Uma coroa de ferro sobre um crânio. O Rei Sem Carne se levanta do trono de ossos."],
			["narrador", '[i]"Mais um súdito."[/i]']],
	},
	"poco": {
		"nome": "O Poço Sem Fundo", "sub": "a escuridão tem fome", "tema": 1,
		"inimigos": ["sombra", "sombra", "esqueleto", "zumbi", "espectro"], "nivel": 5,
		"chefe": "devorador", "salas": 8, "reliquia": "lamina_furia",
		"reliquia_nome": "Emblema da Fúria", "reliquia_desc": "Amuleto lendário: Força e Rúnico +12, roubo de vida e golpes roxos",
		"luz": Color(0.7, 0.45, 1.0), "ambiente": Color(0.28, 0.24, 0.38), "particula": Color(0.75, 0.5, 1.0, 0.6),
		"intro": [["narrador", "Os mineiros cavaram fundo demais. O que encontraram não tinha rosto — só fome."]],
		"chefe_fala": [["narrador", "A escuridão se dobra sobre si mesma. Uma boca se abre onde deveria haver um rosto."]],
	},
}

var defs: Dictionary
var rng := RandomNumberGenerator.new()
var grade := PackedByteArray()   # 1 = chão
var salas: Array = []
var _mapa: TileMapLayer
var _modulo: CanvasModulate
var _sala_atual := -1
var _grades: Array = []
var _chefe: Chefe
var _encerrando := false
var _preto: ColorRect
var _txt: Label
var _espinhos: Array = []
var _t_espinho := 0.0
var _vivos_desafio: Array = []
var id := ""
var andar := 1

@onready var knight: CharacterBody2D = $knight
@onready var hud = $HUDjogador


static func def_infinita(n: int) -> Dictionary:
	var base: Dictionary = (DEFS["catacumbas"] if n % 2 == 1 else DEFS["poco"]).duplicate(true)
	base["nome"] = "Masmorra Infinita — Andar %d" % n
	base["sub"] = base["sub"]
	var todos := ["zumbi", "esqueleto", "sombra", "morcego", "espectro", "golem", "slime"]
	base["inimigos"] = todos.slice(0, mini(3 + n, todos.size()))
	base["nivel"] = 1 + n
	base["salas"] = mini(5 + n, 10)
	base["reliquia"] = ""
	return base


func _ready() -> void:
	add_to_group("masmorra")
	y_sort_enabled = true
	RenderingServer.set_default_clear_color(Color(0.015, 0.01, 0.02))
	id = Jogo.masmorra.get("id", "catacumbas")
	andar = int(Jogo.masmorra.get("andar", 1))
	defs = def_infinita(andar) if id == "infinita" else DEFS.get(id, DEFS["catacumbas"])
	rng.seed = int(Jogo.masmorra.get("seed", 1234)) + andar * 7919
	knight.set_physics_process(false)
	_criar_tela()
	grade.resize(MW * CW * MH * CH)
	_gerar()
	_montar_tiles()
	_popular()
	var s0: Dictionary = salas[0]
	knight.position = _centro_px(s0["rect"]) + Vector2(0, 40)
	_modulo = CanvasModulate.new()
	_modulo.color = defs["ambiente"]
	add_child(_modulo)
	_luz_jogador()
	PosProcesso.adicionar(self, {"saturacao": 1.2, "contraste": 1.18})
	var menu = load("res://UI/menu_jogo.gd").new()
	menu.name = "MenuJogo"
	add_child(menu)
	var dl := Dialogo.new()
	dl.name = "Dialogo"
	add_child(dl)
	knight.jogador_morreu.connect(_morte)
	var cam := knight.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.limit_left = -200
		cam.limit_top = -200
		cam.limit_right = int(MW * CW * TILE) + 200
		cam.limit_bottom = int(MH * CH * TILE) + 200
	await get_tree().create_timer(0.3).timeout
	create_tween().tween_property(_preto, "color:a", 0.0, 1.0)
	knight.set_physics_process(true)
	hud.mostrar_regiao(defs["nome"], defs["sub"])
	if id != "infinita" and not Jogo.historia.get("visitou_" + id, false):
		Jogo.historia["visitou_" + id] = true
		await get_tree().create_timer(1.2).timeout
		await Dialogo.obter(get_tree()).falar(defs["intro"])


# ================================================================== geração
func _idx(x: int, y: int) -> int:
	return y * MW * CW + x


func chao(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= MW * CW or y >= MH * CH:
		return false
	return grade[_idx(x, y)] == 1


func _cavar(r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if x >= 0 and y >= 0 and x < MW * CW and y < MH * CH:
				grade[_idx(x, y)] = 1


func _gerar() -> void:
	var n: int = defs["salas"]
	var caminho: Array[Vector2i] = []
	for tentativa in 80:
		caminho = [Vector2i(rng.randi() % MW, rng.randi() % MH)]
		while caminho.size() < n:
			var ult: Vector2i = caminho[-1]
			var viz := []
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var c: Vector2i = ult + d
				if c.x >= 0 and c.y >= 0 and c.x < MW and c.y < MH and not caminho.has(c):
					viz.append(c)
			if viz.is_empty():
				break
			caminho.append(viz[rng.randi() % viz.size()])
		if caminho.size() >= n:
			break
	var ocupadas: Array[Vector2i] = caminho.duplicate()
	var ligacoes := []
	for i in caminho.size():
		salas.append({"celula": caminho[i], "tipo": "combate", "portas": [], "feita": false})
		if i > 0:
			ligacoes.append([i - 1, i])
	# tipos ao longo do caminho
	salas[0]["tipo"] = "inicio"
	salas[-1]["tipo"] = "chefe"
	var meio := range(1, salas.size() - 1)
	for k in range(meio.size() - 1, 0, -1): # embaralha com o rng da masmorra (layout sempre igual)
		var j := rng.randi() % (k + 1)
		var tmp = meio[k]
		meio[k] = meio[j]
		meio[j] = tmp
	if meio.size() >= 1:
		salas[meio[0]]["tipo"] = "desafio"
	if meio.size() >= 3:
		salas[meio[1]]["tipo"] = "armadilha"
	# salas extras fora do caminho (tesouro)
	for b in 2:
		for tent in 20:
			var origem: int = 1 + rng.randi() % maxi(1, salas.size() - 2)
			var d: Vector2i = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][rng.randi() % 4]
			var c: Vector2i = salas[origem]["celula"] + d
			if c.x >= 0 and c.y >= 0 and c.x < MW and c.y < MH and not ocupadas.has(c):
				ocupadas.append(c)
				salas.append({"celula": c, "tipo": "tesouro", "portas": [], "feita": false})
				ligacoes.append([origem, salas.size() - 1])
				break
	# retângulos
	for s in salas:
		var w := 15 if s["tipo"] == "chefe" else 9 + 2 * (rng.randi() % 3)
		var h := 11 if s["tipo"] == "chefe" else 7 + 2 * (rng.randi() % 2)
		var c: Vector2i = s["celula"]
		var r := Rect2i(c.x * CW + (CW - w) / 2, c.y * CH + (CH - h) / 2, w, h)
		s["rect"] = r
		_cavar(r)
	# corredores retos (3 tiles de largura) entre salas vizinhas
	for l in ligacoes:
		var a: Dictionary = salas[l[0]]
		var b: Dictionary = salas[l[1]]
		var ca := _centro_t(a["rect"])
		var cb := _centro_t(b["rect"])
		if ca.y == cb.y:
			var x0 := mini(ca.x, cb.x)
			var x1 := maxi(ca.x, cb.x)
			_cavar(Rect2i(x0, ca.y - 1, x1 - x0 + 1, 3))
			var esq: Dictionary = a if ca.x < cb.x else b
			var dir: Dictionary = b if ca.x < cb.x else a
			for k in range(-1, 2):
				esq["portas"].append(Vector2i(esq["rect"].end.x, ca.y + k))
				dir["portas"].append(Vector2i(dir["rect"].position.x - 1, ca.y + k))
		else:
			var y0 := mini(ca.y, cb.y)
			var y1 := maxi(ca.y, cb.y)
			_cavar(Rect2i(ca.x - 1, y0, 3, y1 - y0 + 1))
			var cima: Dictionary = a if ca.y < cb.y else b
			var baixo: Dictionary = b if ca.y < cb.y else a
			for k in range(-1, 2):
				cima["portas"].append(Vector2i(ca.x + k, cima["rect"].end.y))
				baixo["portas"].append(Vector2i(ca.x + k, baixo["rect"].position.y - 1))


func _centro_t(r: Rect2i) -> Vector2i:
	return r.position + r.size / 2


func _centro_px(r: Rect2i) -> Vector2:
	return (Vector2(_centro_t(r)) + Vector2(0.5, 0.5)) * TILE


func _tile_px(t: Vector2i) -> Vector2:
	return (Vector2(t) + Vector2(0.5, 0.5)) * TILE


# ------------------------------------------------------------------ tiles (TileMapLayer com colisão nas paredes)
func _montar_tiles() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, Jogo.CAMADA_CENARIO)
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://masmorra/arte/atlas.png")
	src.texture_region_size = Vector2i(32, 32)
	ts.add_source(src, 0)
	var linha: int = defs["tema"] * 2
	var quad := PackedVector2Array([Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)])
	for col in 8:
		for l in [linha, linha + 1]:
			if l == linha + 1 and col >= 4:
				continue
			var c := Vector2i(col, l)
			src.create_tile(c)
			if col >= 4:
				var td := src.get_tile_data(c, 0)
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, quad)
	_mapa = TileMapLayer.new()
	_mapa.tile_set = ts
	_mapa.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	_mapa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mapa.z_index = -10
	_mapa.y_sort_enabled = false
	add_child(_mapa)
	for y in range(-2, MH * CH + 2):
		for x in range(-2, MW * CW + 2):
			if chao(x, y):
				var v := rng.randi() % 8
				_mapa.set_cell(Vector2i(x, y), 0, Vector2i(v % 4, linha + (v / 4)))
			elif _perto_do_chao(x, y):
				if chao(x, y + 1):
					_mapa.set_cell(Vector2i(x, y), 0, Vector2i(6 + rng.randi() % 2, linha))
				else:
					_mapa.set_cell(Vector2i(x, y), 0, Vector2i(4 + rng.randi() % 2, linha))


func _perto_do_chao(x: int, y: int) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if chao(x + dx, y + dy):
				return true
	return false


# ================================================================== conteúdo das salas
func _popular() -> void:
	for i in salas.size():
		var s: Dictionary = salas[i]
		var r: Rect2i = s["rect"]
		# tochas/cristais na parede de cima
		for k in 2:
			var tx := r.position.x + 1 + rng.randi() % maxi(1, r.size.x - 2)
			if chao(tx, r.position.y) and not chao(tx, r.position.y - 1):
				var p := _tile_px(Vector2i(tx, r.position.y - 1)) + Vector2(0, 20)
				if defs["tema"] == 0:
					_prop("res://masmorra/arte/tocha.png", Vector2i(16, 32), p, 10.0)
				else:
					_prop("res://masmorra/arte/cristal.png", Vector2i(24, 32), p, 5.0)
				_luz(p + Vector2(0, -14), defs["luz"], 0.85, 2.2)
		for k in 2:
			var pp := _ponto_livre(r)
			_prop("res://masmorra/arte/pilha_ossos.png", Vector2i(32, 24), pp, 0.0)
		match s["tipo"]:
			"inicio":
				var saida := Interagivel.criar(self, "saida", "", _centro_px(r) + Vector2(0, -TILE * 2))
				saida.z_index = -5
			"combate":
				_grupo(r, 3 + rng.randi() % 3 + (1 if andar > 3 else 0))
			"tesouro":
				_bau(i, _centro_px(r), false)
				_grupo(r, 2)
			"armadilha":
				_armadilhas(r)
				_bau(i, _tile_px(Vector2i(r.end.x - 2, r.position.y + 1)), false)
				_grupo(r, 2)
			"desafio":
				if _feito("desafio", i):
					_bau(i, _centro_px(r), true)
			"chefe":
				if _feito("chefe", i):
					_bau(i, _centro_px(r) + Vector2(0, -TILE), true)
					Interagivel.criar(self, "portal", "", _centro_px(r) + Vector2(0, TILE * 2))
				_luz(_centro_px(r), defs["luz"], 0.6, 5.0)


func _feito(tipo: String, i: int) -> bool:
	if id == "infinita":
		return false
	return Jogo.historia.get("dg_%s_%s_%d" % [id, tipo, i], false)


func _marcar(tipo: String, i: int) -> void:
	if id != "infinita":
		Jogo.historia["dg_%s_%s_%d" % [id, tipo, i]] = true


func _ponto_livre(r: Rect2i) -> Vector2:
	var t := Vector2i(r.position.x + 1 + rng.randi() % maxi(1, r.size.x - 2), r.position.y + 1 + rng.randi() % maxi(1, r.size.y - 2))
	return _tile_px(t) + Vector2(rng.randf_range(-14, 14), rng.randf_range(-14, 14))


func _grupo(r: Rect2i, n: int) -> Array:
	var lista := []
	var tipos: Array = defs["inimigos"]
	for k in n:
		var e := Inimigo.new()
		e.tipo = tipos[rng.randi() % tipos.size()]
		e.nivel = maxi(1, defs["nivel"] + (rng.randi() % 3) - 1)
		e.elite = rng.randf() < 0.12 + andar * 0.02
		e.position = _ponto_livre(r)
		e.casa = e.position
		add_child(e)
		lista.append(e)
	return lista


func _bau(i: int, p: Vector2, especial: bool) -> void:
	var chave := "%s_%d_%d" % [id, andar, i]
	if id == "infinita":
		Jogo.historia.erase("bau_" + chave)
	var b := Interagivel.criar(self, "bau", chave, p)
	b.set_meta("especial", especial)
	b.set_meta("sala", i)


func _armadilhas(r: Rect2i) -> void:
	var sf := Quadros.tira("res://masmorra/arte/espinhos.png", Vector2i(32, 32), 1.0, false)
	for y in range(r.position.y + 1, r.end.y - 1):
		for x in range(r.position.x + 2, r.end.x - 2):
			if (x + y) % 2 == 0 or rng.randf() < 0.25:
				var s := AnimatedSprite2D.new()
				s.sprite_frames = sf
				s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				s.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
				s.position = _tile_px(Vector2i(x, y))
				s.z_index = -9
				s.set_meta("fase", float((x * 3 + y) % 4) * 0.5)
				add_child(s)
				_espinhos.append(s)


func _prop(arq: String, tam: Vector2i, pos: Vector2, fps: float) -> void:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Quadros.tira(arq, tam, maxf(fps, 1.0), fps > 0.0)
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	a.offset = Vector2(0, -tam.y / 2.0 + 4)
	a.position = pos
	if fps > 0.0:
		a.play("default")
		a.frame = rng.randi() % a.sprite_frames.get_frame_count("default")
	add_child(a)


func _luz(pos: Vector2, cor: Color, energia: float, escala: float) -> void:
	var l := PointLight2D.new()
	l.texture = Interagivel._textura_luz()
	l.color = cor
	l.energy = energia
	l.texture_scale = escala
	l.position = pos
	add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "energy", energia * 0.78, rng.randf_range(0.2, 0.45))
	tw.tween_property(l, "energy", energia, rng.randf_range(0.2, 0.45))


func _luz_jogador() -> void:
	var l := PointLight2D.new()
	l.texture = Interagivel._textura_luz()
	l.color = Color(1.0, 0.85, 0.7)
	l.energy = 0.95
	l.texture_scale = 4.2
	l.position = Vector2(0, -12)
	knight.add_child(l)
	var p := CPUParticles2D.new()
	p.amount = 40
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(700, 420)
	p.direction = Vector2(0.2, 1)
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 18.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = defs["particula"]
	p.local_coords = false
	p.z_index = 8
	knight.add_child(p)


func _criar_tela() -> void:
	var c := CanvasLayer.new()
	c.layer = 25
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(c)
	_preto = ColorRect.new()
	_preto.color = Color.BLACK
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_preto)
	_txt = Jogo.rotulo("", 64, Color(0.75, 0.1, 0.12), Jogo.FONTE_TITULO)
	_txt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_txt.modulate.a = 0.0
	c.add_child(_txt)


# ================================================================== laço
func _physics_process(delta: float) -> void:
	if _encerrando or knight == null:
		return
	var t := Vector2i((knight.global_position / TILE).floor())
	var agora := -1
	for i in salas.size():
		if salas[i]["rect"].grow(-1).has_point(t):
			agora = i
			break
	if agora != _sala_atual:
		_sala_atual = agora
		if agora >= 0:
			_entrou(agora)
	_espinhos_tick(delta)
	if not _vivos_desafio.is_empty():
		_vivos_desafio = _vivos_desafio.filter(func(e): return is_instance_valid(e) and not e.morto)
		if _vivos_desafio.is_empty():
			_desafio_proximo()
	# inimigos longe não pensam (desempenho)
	for e in get_tree().get_nodes_in_group("inimigos"):
		var perto: bool = e.global_position.distance_squared_to(knight.global_position) < 1300.0 * 1300.0
		if e is Chefe and e.ativo:
			perto = true
		e.set_physics_process(perto and not Jogo.em_dialogo)


func _espinhos_tick(delta: float) -> void:
	if _espinhos.is_empty():
		return
	_t_espinho += delta
	for s in _espinhos:
		var ciclo := fmod(_t_espinho + s.get_meta("fase"), 2.0)
		var q := 0
		if ciclo > 1.6:
			q = 3
		elif ciclo > 1.5:
			q = 2
		elif ciclo > 1.2:
			q = 1 # aviso: pontinhas aparecendo
		if s.frame != q:
			s.frame = q
		if q >= 2 and not knight.morto and absf(knight.global_position.x - s.global_position.x) < TILE * 0.45 \
				and absf(knight.global_position.y + 9 - s.global_position.y) < TILE * 0.45:
			knight.receber_ataque(8 + defs["nivel"] * 3, s.global_position, {"sangramento": [1.0, 2.0], "empurrao": 120.0})


func _entrou(i: int) -> void:
	var s: Dictionary = salas[i]
	if s["feita"]:
		return
	match s["tipo"]:
		"desafio":
			if _feito("desafio", i):
				return
			s["feita"] = true
			s["onda"] = 0
			_fechar(s)
			hud.mostrar_regiao("DESAFIO", "sobreviva às hordas")
			_desafio_proximo()
		"chefe":
			if _feito("chefe", i):
				return
			s["feita"] = true
			_fechar(s)
			_comecar_chefe(i)


func _fechar(s: Dictionary) -> void:
	for t in s["portas"]:
		var g := StaticBody2D.new()
		g.collision_layer = Jogo.CAMADA_CENARIO
		g.collision_mask = 0
		g.position = _tile_px(t)
		var c := CollisionShape2D.new()
		var f := RectangleShape2D.new()
		f.size = Vector2(TILE, TILE)
		c.shape = f
		g.add_child(c)
		var sp := Sprite2D.new()
		sp.texture = load("res://masmorra/arte/grade.png")
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
		g.add_child(sp)
		add_child(g)
		g.scale = Vector2(1, 0.1)
		create_tween().tween_property(g, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BOUNCE)
		_grades.append(g)
	if knight.has_method("_sacudir_camera"):
		knight._sacudir_camera(6.0)


func _abrir() -> void:
	for g in _grades:
		if is_instance_valid(g):
			var tw := create_tween()
			tw.tween_property(g, "modulate:a", 0.0, 0.5)
			tw.tween_callback(g.queue_free)
	_grades.clear()


func _desafio_proximo() -> void:
	var i := _sala_atual
	if i < 0 or salas[i]["tipo"] != "desafio":
		# o desafio continua valendo para a sala onde começou
		for k in salas.size():
			if salas[k]["tipo"] == "desafio" and salas[k]["feita"]:
				i = k
	var s: Dictionary = salas[i]
	s["onda"] = s.get("onda", 0) + 1
	if s["onda"] > 2:
		_abrir()
		_marcar("desafio", i)
		_bau(i, _centro_px(s["rect"]), true)
		hud.mostrar_regiao("DESAFIO VENCIDO", "um baú surgiu no centro da sala")
		return
	Jogo.avisar("Horda %d de 2" % s["onda"], 2.0)
	var novos := _grupo(s["rect"], 3 + s["onda"] * 2)
	for e in novos:
		e._alerta = 10.0
		var fx := Efeito.criar(self, "explosao", e.position, 1.2, 6)
		if fx:
			fx.modulate = Color(0.6, 0.4, 1.0)
	_vivos_desafio = novos


func _comecar_chefe(i: int) -> void:
	var r: Rect2i = salas[i]["rect"]
	_chefe = Chefe.new()
	_chefe.tipo = defs["chefe"]
	_chefe.nivel = maxi(1, defs["nivel"] - 2 + (andar - 1 if id == "infinita" else 0))
	_chefe.position = _centro_px(r) + Vector2(0, -TILE * 2)
	_chefe.casa = _chefe.position
	add_child(_chefe)
	_chefe.chefe_morto.connect(_chefe_derrotado.bind(i))
	await get_tree().create_timer(0.6).timeout
	if not Jogo.historia.get("viu_" + defs["chefe"], false) or id == "infinita":
		Jogo.historia["viu_" + defs["chefe"]] = true
		await Dialogo.obter(get_tree()).falar(defs["chefe_fala"])
	if not is_instance_valid(_chefe):
		return
	_chefe.ativar()
	hud.mostrar_chefe(_chefe.dados["nome"], _chefe)


func _chefe_derrotado(_c, i: int) -> void:
	hud.esconder_chefe()
	_marcar("chefe", i)
	Jogo.historia["chefe_" + defs["chefe"]] = true
	hud.mostrar_regiao("GRANDE INIMIGO ABATIDO", _chefe.dados["nome"] if is_instance_valid(_chefe) else "")
	_abrir()
	var r: Rect2i = salas[i]["rect"]
	_bau(i, _centro_px(r) + Vector2(0, -TILE), true)
	var p := Interagivel.criar(self, "portal", "", _centro_px(r) + Vector2(0, TILE * 2))
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 1.0)
	if Jogo.modo == "historia":
		Jogo.salvar_historia(knight)


# ================================================================== baús, saída e morte
func abrir_bau(b: Interagivel) -> void:
	Jogo.historia["bau_" + b.id] = true
	var especial: bool = b.get_meta("especial", false)
	var sala: int = b.get_meta("sala", 0)
	var n: int = defs["nivel"]
	var ouro := (30 + rng.randi() % 30) * n * (2 if especial else 1)
	Jogo.ganhar_ouro(ouro)
	var linhas := ["+%d %s" % [ouro, Jogo.nome_moeda()]]
	for k in (3 if especial else 2):
		var rec: String = ["ferro", "cristal", "pedra", "erva", "madeira"][rng.randi() % 5]
		var q := 2 + rng.randi() % 4
		Jogo.ganhar_recurso(rec, q)
		linhas.append("+%d %s" % [q, rec])
	var titulo := "BAÚ ABERTO"
	if salas[sala]["tipo"] == "chefe" and defs["reliquia"] != "" and not Jogo.inventario.has(defs["reliquia"]):
		Equip.ganhar(defs["reliquia"])
		titulo = defs["reliquia_nome"].to_upper()
		linhas = [defs["reliquia_desc"]] + linhas
		knight.pontos += 2
		knight.atributos_atualizados.emit()
		linhas.append("+2 pontos de habilidade")
		knight.recalcular_mods()
	if rng.randf() < (0.6 if especial else 0.3):
		var pecas := Equip.ITENS.keys().filter(func(k): return not k.begins_with("espada") and not k.begins_with("cajado") \
			and Equip.item(k)["raridade"] != "lendario" and not Jogo.inventario.has(k))
		if pecas.size():
			var pid: String = pecas[rng.randi() % pecas.size()]
			Equip.ganhar(pid)
			linhas.append("Peça: " + Equip.item(pid)["nome"])
	if especial or rng.randf() < 0.25:
		if Jogo.modo == "historia" and especial and Jogo.frascos_max < 7:
			Jogo.frascos_max += 1
			linhas.append("Fragmento de Frasco: +1 Frasco Rubro")
		Jogo.frascos = mini(Jogo.frascos + 1, Jogo.frascos_max)
		linhas.append("Frasco reabastecido")
	Jogo.compras_mudaram.emit()
	Efeito.criar(self, "nova_gelo", b.global_position, 0.8, 6)
	hud.mostrar_regiao(titulo, "  ·  ".join(linhas))
	if id != "infinita" and Jogo.modo == "historia":
		Jogo.salvar_historia(knight)


func usar_saida(tipo: String) -> void:
	if _encerrando:
		return
	_encerrando = true
	Jogo.guardar_estado(knight)
	if id == "infinita":
		if tipo == "portal":
			Jogo.masmorra["andar"] = andar + 1
			Jogo.transicao["frascos"] = mini(Jogo.frascos + 1, Jogo.frascos_max)
			_txt.text = "Andar %d" % (andar + 1)
			_txt.add_theme_color_override("font_color", Color(0.8, 0.6, 1.0))
			await _escurecer(1.0)
			get_tree().change_scene_to_file("res://masmorra/masmorra.tscn")
		else:
			_txt.text = "Você foge da masmorra."
			await _escurecer(1.0)
			get_tree().change_scene_to_file("res://UI/tela inicial/telainicial.tscn")
		return
	# modo história: volta para a entrada no mundo
	Jogo.salvar_historia(knight)
	Jogo.retorno_masmorra = Mundo.ENTRADAS.get(id, Vector2(400, 0)) + Vector2(0, 110)
	Jogo.cinematica = ""
	await _escurecer(0.8)
	get_tree().change_scene_to_file("res://historia/mundo.tscn")


func _morte() -> void:
	if _encerrando:
		return
	_encerrando = true
	hud.esconder_chefe()
	if id == "infinita":
		_txt.text = "VOCÊ CAIU\n[ andar %d ]" % andar
		var tw := create_tween()
		tw.tween_interval(0.6)
		tw.tween_property(_txt, "modulate:a", 1.0, 1.0)
		tw.parallel().tween_property(_preto, "color:a", 0.7, 1.0)
		await tw.finished
		await get_tree().create_timer(2.0).timeout
		get_tree().change_scene_to_file("res://UI/tela inicial/telainicial.tscn")
		return
	# modo história: a Essência fica na entrada da masmorra
	Jogo.essencia_perdida = Jogo.ouro
	Jogo.pos_mancha = (Mundo.ENTRADAS.get(id, Vector2(400, 0)) + Vector2(0, 150)) if Jogo.ouro > 0 else Vector2.INF
	Jogo.ouro = 0
	Jogo.salvar_historia(knight)
	_txt.text = "VOCÊ SE PERDEU"
	var tw2 := create_tween()
	tw2.tween_interval(0.6)
	tw2.tween_property(_txt, "modulate:a", 1.0, 1.2)
	tw2.parallel().tween_property(_preto, "color:a", 0.55, 1.2)
	tw2.tween_interval(1.4)
	tw2.tween_property(_preto, "color:a", 1.0, 0.8)
	await tw2.finished
	Jogo.carregar_historia()
	get_tree().change_scene_to_file("res://historia/mundo.tscn")


func _escurecer(t: float) -> void:
	var tw := create_tween()
	tw.tween_property(_preto, "color:a", 1.0, t)
	tw.parallel().tween_property(_txt, "modulate:a", 1.0, t)
	await tw.finished
