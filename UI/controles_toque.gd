class_name ControlesToque
extends CanvasLayer
## Controles de toque (versão mobile).
## Só é criado quando o jogo roda num celular/tablet (Android, iOS ou navegador
## de celular). No PC dá para testar com:  godot -- --toque
##
## Lado esquerdo: analógico flutuante (encoste o dedo em qualquer lugar da
## metade esquerda de baixo e arraste). Lado direito: botões de ação.
## Os botões disparam as MESMAS ações do teclado (ataque, dash, especial...),
## então o resto do jogo não precisa saber se é toque ou teclado.

const RAIO_ANALOGICO := 92.0
const RAIO_PINO := 40.0
const ZONA_ANALOGICO := Rect2(0, 250, 560, 470)

# id, ação, posição (canto inferior direito), raio, rótulo, cor
const BOTOES := [
	{"id": "ataque", "acao": "ataque", "pos": Vector2(1148, 598), "r": 66.0, "rot": "ATACAR", "cor": Color(0.85, 0.3, 0.22)},
	{"id": "dash", "acao": "dash", "pos": Vector2(1012, 650), "r": 44.0, "rot": "ROLAR", "cor": Color(0.55, 0.75, 0.95)},
	{"id": "especial", "acao": "especial", "pos": Vector2(1022, 528), "r": 44.0, "rot": "ESPECIAL", "cor": Color(0.95, 0.72, 0.3)},
	{"id": "furia", "acao": "furia", "pos": Vector2(1150, 450), "r": 40.0, "rot": "FÚRIA", "cor": Color(0.66, 0.36, 0.95)},
	{"id": "pocao", "acao": "pocao", "pos": Vector2(888, 660), "r": 36.0, "rot": "CURA", "cor": Color(0.9, 0.3, 0.35)},
	{"id": "interagir", "acao": "interagir", "pos": Vector2(1222, 352), "r": 38.0, "rot": "USAR", "cor": Color(0.85, 0.82, 0.6)},
	{"id": "onda", "acao": "comecar_onda", "pos": Vector2(900, 548), "r": 36.0, "rot": "ONDA", "cor": Color(0.45, 0.85, 0.5)},
]

var _tela: Control
var _toque_analogico := -1
var _centro := Vector2.ZERO
var _vetor := Vector2.ZERO
var _botao_do_toque := {} # índice do toque -> id do botão
var _apertados := {}      # id -> true
var _icones := {}
var _ativo := false
var _t := 0.0


static func deve_aparecer() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	return "--toque" in OS.get_cmdline_user_args() or "--toque" in OS.get_cmdline_args()


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_desenhar)
	add_child(_tela)
	visible = false


# ------------------------------------------------------------------ quando aparece
func _jogador() -> Node:
	return get_tree().get_first_node_in_group("player")


func _pode_jogar() -> bool:
	var p := _jogador()
	if p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return false
	if get_tree().paused or Jogo.em_dialogo or Jogo.partida_acabou:
		return false
	return not bool(p.get("morto"))


func _visivel(b: Dictionary) -> bool:
	match b["id"]:
		"onda":
			return Jogo.modo == "defesa"
	return true


func _deslocamento() -> Vector2:
	# no modo defesa a barra de construção ocupa o pé da tela: sobe os botões
	return Vector2(0, -96) if Jogo.modo == "defesa" else Vector2.ZERO


func _pos(b: Dictionary) -> Vector2:
	return Vector2(b["pos"]) + _deslocamento()


func _zona_analogico() -> Rect2:
	var z := ZONA_ANALOGICO
	if Jogo.modo == "defesa":
		z.size.y -= 100
	return z


func _process(delta: float) -> void:
	_t += delta
	var pode := _pode_jogar()
	if pode != _ativo:
		_ativo = pode
		visible = pode
		if not pode:
			_soltar_tudo()
	if _ativo:
		_tela.queue_redraw()


# ------------------------------------------------------------------ entrada
func _input(event: InputEvent) -> void:
	if not _ativo:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_tocou(event.index, event.position)
		else:
			_soltou(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _toque_analogico:
			_mover_analogico(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		# o celular também gera um "clique" falso para cada toque; se ele cair
		# em cima dos controles, some com ele para não atacar duas vezes
		if _botao_em(event.position) != "" or _toque_analogico == 0 \
				or (event.pressed and _zona_analogico().has_point(event.position)):
			get_viewport().set_input_as_handled()


func _botao_em(p: Vector2) -> String:
	for b in BOTOES:
		if not _visivel(b):
			continue
		if p.distance_to(_pos(b)) <= float(b["r"]) + 14.0:
			return b["id"]
	return ""


func _tocou(indice: int, p: Vector2) -> void:
	var id := _botao_em(p)
	if id != "":
		_botao_do_toque[indice] = id
		_apertar(id, true)
		get_viewport().set_input_as_handled()
	elif _toque_analogico == -1 and _zona_analogico().has_point(p):
		_toque_analogico = indice
		_centro = p
		_vetor = Vector2.ZERO
		get_viewport().set_input_as_handled()


func _soltou(indice: int) -> void:
	if indice == _toque_analogico:
		_toque_analogico = -1
		_vetor = Vector2.ZERO
		_aplicar_movimento()
	if _botao_do_toque.has(indice):
		_apertar(_botao_do_toque[indice], false)
		_botao_do_toque.erase(indice)


func _mover_analogico(p: Vector2) -> void:
	var d := p - _centro
	if d.length() > RAIO_ANALOGICO:
		# o centro acompanha o dedo, como nos jogos de celular
		_centro = p - d.normalized() * RAIO_ANALOGICO
		d = p - _centro
	_vetor = d / RAIO_ANALOGICO
	if _vetor.length() < 0.18:
		_vetor = Vector2.ZERO
	_aplicar_movimento()


func _aplicar_movimento() -> void:
	_forca("direita", maxf(_vetor.x, 0.0))
	_forca("esquerda", maxf(-_vetor.x, 0.0))
	_forca("baixo", maxf(_vetor.y, 0.0))
	_forca("cima", maxf(-_vetor.y, 0.0))


func _forca(acao: String, v: float) -> void:
	if v > 0.0:
		Input.action_press(acao, clampf(v, 0.0, 1.0))
	else:
		Input.action_release(acao)


func _apertar(id: String, apertado: bool) -> void:
	var acao := ""
	for b in BOTOES:
		if b["id"] == id:
			acao = b["acao"]
	if acao == "":
		return
	if apertado:
		_apertados[id] = true
	else:
		_apertados.erase(id)
	var ev := InputEventAction.new()
	ev.action = acao
	ev.pressed = apertado
	ev.strength = 1.0 if apertado else 0.0
	Input.parse_input_event(ev)


func _soltar_tudo() -> void:
	for indice in _botao_do_toque.keys():
		_apertar(_botao_do_toque[indice], false)
	_botao_do_toque.clear()
	_toque_analogico = -1
	_vetor = Vector2.ZERO
	_aplicar_movimento()


# ------------------------------------------------------------------ desenho
func _icone(id: String) -> Texture2D:
	var nome := id
	match id:
		"ataque": nome = "cajado1" if Jogo.classe == "mago" else "espada1"
		"dash": nome = "investida"
		"especial": nome = "explosao" if Jogo.classe == "mago" else "giro_amplo"
		"furia": nome = "arvore/possessao"
		"pocao": nome = "frasco"
		"interagir": nome = "picareta"
		"onda": nome = "regeneracao"
	if not _icones.has(nome):
		var c := "res://UI/arte/icones/%s.png" % nome
		_icones[nome] = load(c) if ResourceLoader.exists(c) else null
	return _icones[nome]


func _desenhar() -> void:
	var p := _jogador()
	# analógico
	var zona := _zona_analogico()
	var base := _centro if _toque_analogico != -1 else Vector2(170, zona.end.y - 150)
	var alfa := 0.85 if _toque_analogico != -1 else 0.45
	_tela.draw_circle(base, RAIO_ANALOGICO + 10, Color(0, 0, 0, 0.35 * alfa))
	_tela.draw_arc(base, RAIO_ANALOGICO, 0, TAU, 48, Color(Estilo.OURO, 0.55 * alfa), 3.0, true)
	for i in 4:
		var a := i * PI / 2.0
		var ponta := base + Vector2.from_angle(a) * (RAIO_ANALOGICO - 16)
		_tela.draw_circle(ponta, 4, Color(Estilo.OURO, 0.5 * alfa))
	var pino := base + _vetor * RAIO_ANALOGICO
	_tela.draw_circle(pino, RAIO_PINO, Color(0.12, 0.08, 0.08, 0.8 * alfa))
	_tela.draw_arc(pino, RAIO_PINO, 0, TAU, 40, Color(Estilo.OURO_CLARO, 0.9 * alfa), 3.0, true)
	if _toque_analogico == -1:
		_texto(base + Vector2(0, RAIO_ANALOGICO + 26), "ANDAR", 14, Color(Estilo.TEXTO, 0.6))
	# botões
	for b in BOTOES:
		if not _visivel(b):
			continue
		var id: String = b["id"]
		var c := _pos(b)
		var r: float = b["r"]
		var cor: Color = b["cor"]
		var apertado := _apertados.has(id)
		var pronto := true
		var carga := -1.0
		if p:
			match id:
				"especial":
					var rec: float = maxf(0.01, float(p.get("recarga_especial")))
					carga = 1.0 - clampf(float(p.get("_t_especial")) / rec, 0.0, 1.0)
					pronto = carga >= 1.0
				"furia":
					carga = clampf(float(p.get("furia")) / 100.0, 0.0, 1.0)
					pronto = carga >= 1.0 or bool(p.get("possuido"))
				"pocao":
					pronto = Jogo.frascos > 0
		var fundo := Color(0.06, 0.04, 0.05, 0.72 if pronto else 0.5)
		if apertado:
			fundo = Color(cor.darkened(0.35), 0.9)
		if id == "furia" and pronto:
			var pulso := 0.5 + 0.5 * sin(_t * 6.0)
			_tela.draw_circle(c, r + 10 + 4 * pulso, Color(cor, 0.22 + 0.2 * pulso))
		_tela.draw_circle(c, r, fundo)
		_tela.draw_arc(c, r, 0, TAU, 48, Color(cor, 0.95 if pronto else 0.4), 4.0 if apertado else 3.0, true)
		if carga >= 0.0 and carga < 1.0:
			_tela.draw_arc(c, r - 6, -PI / 2, -PI / 2 + TAU * carga, 40, Color(cor, 0.85), 5.0, true)
		var ic := _icone(id)
		if ic:
			var lado := r * 1.05
			var mod := Color(1, 1, 1, 1.0 if pronto else 0.45)
			_tela.draw_texture_rect(ic, Rect2(c - Vector2(lado, lado) / 2.0 - Vector2(0, 6), Vector2(lado, lado)), false, mod)
		_texto(c + Vector2(0, r * 0.62), b["rot"], 13 if r < 50 else 16, Color(Estilo.TEXTO, 0.95 if pronto else 0.5))
		if id == "pocao":
			_texto(c + Vector2(r * 0.72, -r * 0.62), str(Jogo.frascos), 16, Estilo.OURO_CLARO)


func _texto(centro: Vector2, t: String, tam: int, cor: Color) -> void:
	var f: Font = Jogo.FONTE_BOTAO
	var largura := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos := centro + Vector2(-largura / 2.0, tam * 0.35)
	_tela.draw_string_outline(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, cor.a))
	_tela.draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
