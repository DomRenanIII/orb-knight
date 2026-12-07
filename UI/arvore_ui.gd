class_name ArvoreUI
extends HBoxContainer
## Árvore de habilidades no estilo God of War Ragnarök:
## abas por categoria no topo, nós ligados por linhas (dourado = aprendido, cor da árvore = disponível,
## cinza = trancado), pontinhos de grau (Maestria I-III) e um painel à direita com o detalhe do nó.

signal mudou

const CEL := Vector2(176, 94)
const ORIGEM := Vector2(40, 18)
const TAM_NO := 64.0

var player
var _aba := 0
var _topo: HBoxContainer
var _area: Control
var _linhas: Control
var _sel := ""
var _botoes := {}
var _info_icone: TextureRect
var _info_nome: Label
var _info_grau: Label
var _info_desc: Label
var _info_req: Label
var _btn: Button
var _lbl_pontos: Label


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esq.add_theme_constant_override("separation", 6)
	add_child(esq)
	_lbl_pontos = Jogo.rotulo("", 18, Jogo.COR_OURO_CLARO, Jogo.FONTE_BOTAO)
	esq.add_child(_lbl_pontos)
	_topo = HBoxContainer.new()
	_topo.add_theme_constant_override("separation", 8)
	esq.add_child(_topo)
	_area = Control.new()
	_area.custom_minimum_size = Vector2(620, 480)
	_area.clip_contents = true
	esq.add_child(_area)
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.03, 0.05, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(fundo)
	_linhas = Control.new()
	_linhas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_linhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_linhas.draw.connect(_desenhar_linhas)
	_area.add_child(_linhas)
	# painel de detalhe
	var dir := PanelContainer.new()
	dir.custom_minimum_size = Vector2(420, 0)
	add_child(dir)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	dir.add_child(v)
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	v.add_child(cab)
	_info_icone = TextureRect.new()
	_info_icone.custom_minimum_size = Vector2(72, 72)
	_info_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_info_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_info_icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cab.add_child(_info_icone)
	var cv := VBoxContainer.new()
	cab.add_child(cv)
	_info_nome = Jogo.rotulo("", 26, Jogo.COR_OURO, Jogo.FONTE_TITULO)
	cv.add_child(_info_nome)
	_info_grau = Jogo.rotulo("", 16, Jogo.COR_LINHO, Jogo.FONTE_BOTAO)
	cv.add_child(_info_grau)
	_info_desc = Jogo.rotulo("", 17)
	_info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_desc.custom_minimum_size = Vector2(390, 120)
	v.add_child(_info_desc)
	_info_req = Jogo.rotulo("", 16, Color(0.95, 0.6, 0.5))
	_info_req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_req.custom_minimum_size = Vector2(390, 0)
	v.add_child(_info_req)
	_btn = Button.new()
	_btn.custom_minimum_size = Vector2(0, 52)
	_btn.focus_mode = Control.FOCUS_NONE
	_btn.pressed.connect(_aprender)
	v.add_child(_btn)
	var dica := Jogo.rotulo("Pontos vêm de XP: 1 por nível (2 a cada 5 níveis). Alguns nós pedem um nível mínimo, " +
		"como no God of War. Cada nó pode ter até 3 graus de Maestria.", 14, Color(0.7, 0.66, 0.62))
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.custom_minimum_size = Vector2(390, 0)
	v.add_child(dica)


func atualizar() -> void:
	if player == null:
		return
	_lbl_pontos.text = "Pontos: %d    ·    Nível %d" % [player.pontos, player.nivel]
	for c in _topo.get_children():
		c.queue_free()
	var ramos: Array = Habilidades.ramos(player.classe)
	for i in ramos.size():
		var b := Button.new()
		b.text = "  " + ramos[i]["nome"] + "  "
		b.icon = _icone_grande(Habilidades.icone(ramos[i]["icone"]), 2)
		b.toggle_mode = true
		b.button_pressed = i == _aba
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_color_override("font_color", ramos[i]["cor"].lerp(Color.WHITE, 0.3))
		var idx := i
		b.pressed.connect(func():
			_aba = idx
			_sel = ""
			atualizar())
		_topo.add_child(b)
	for c in _botoes.values():
		c.queue_free()
	_botoes.clear()
	var ramo: Dictionary = ramos[_aba]
	for no in ramo["nos"]:
		_botoes[no["id"]] = _criar_no(no, ramo["cor"])
	if _sel == "" or not _botoes.has(_sel):
		_sel = ramo["nos"][0]["id"]
	_mostrar(_sel)
	_linhas.queue_redraw()


func _centro(no: Dictionary) -> Vector2:
	return ORIGEM + Vector2(no["pos"]) * CEL + Vector2(TAM_NO, TAM_NO) / 2.0 + Vector2(130, 0)


func _criar_no(no: Dictionary, cor: Color) -> Control:
	var est := Habilidades.estado(player.classe, no["id"], player.habilidades, player.nivel)
	var g := Habilidades.grau(player.habilidades, no["id"])
	var caixa := Control.new()
	caixa.position = _centro(no) - Vector2(TAM_NO, TAM_NO) / 2.0
	caixa.size = Vector2(TAM_NO, TAM_NO + 22)
	_area.add_child(caixa)
	var b := Button.new()
	b.size = Vector2(TAM_NO, TAM_NO)
	b.focus_mode = Control.FOCUS_NONE
	b.icon = _icone_grande(Habilidades.icone(no["id"]), 3)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var borda := cor
	if g > 0:
		borda = Color(1.0, 0.8, 0.35)
	elif est in ["bloqueada", "nivel"]:
		borda = Color(0.35, 0.33, 0.35)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.07, 0.1) if st != "hover" else Color(0.16, 0.12, 0.18)
		sb.border_color = borda if not (st == "normal" and no["id"] != _sel) else borda.darkened(0.15)
		sb.set_border_width_all(4 if no["id"] == _sel else 3)
		sb.set_corner_radius_all(10)
		if g > 0:
			sb.shadow_color = Color(1.0, 0.75, 0.3, 0.35)
			sb.shadow_size = 8
		b.add_theme_stylebox_override(st, sb)
	if est in ["bloqueada", "nivel"] and g == 0:
		b.modulate = Color(0.55, 0.55, 0.6)
	var id: String = no["id"]
	b.mouse_entered.connect(func(): _mostrar(id))
	b.pressed.connect(func():
		_sel = id
		_mostrar(id)
		atualizar())
	caixa.add_child(b)
	# graus de Maestria
	var pips := ""
	for k in Habilidades.max_grau(no):
		pips += "◆" if k < g else "◇"
	var l := Jogo.rotulo(pips, 14, Color(1.0, 0.8, 0.35) if g > 0 else Color(0.6, 0.58, 0.6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, TAM_NO + 2)
	l.size = Vector2(TAM_NO, 18)
	caixa.add_child(l)
	return caixa


func _desenhar_linhas() -> void:
	if player == null:
		return
	var ramo: Dictionary = Habilidades.ramos(player.classe)[_aba]
	for no in ramo["nos"]:
		for p in no["pais"]:
			var pai := Habilidades.dados(player.classe, p)
			var a := _centro(pai)
			var b := _centro(no)
			var feito: bool = Habilidades.grau(player.habilidades, p) > 0 and Habilidades.grau(player.habilidades, no["id"]) > 0
			var aberto: bool = Habilidades.grau(player.habilidades, p) > 0
			var cor: Color = Color(1.0, 0.78, 0.32) if feito else (ramo["cor"] if aberto else Color(0.3, 0.28, 0.3))
			var meio := Vector2(b.x, a.y + (b.y - a.y) * 0.5)
			_linhas.draw_polyline(PackedVector2Array([a, Vector2(a.x, meio.y), meio, b]), Color(0, 0, 0, 0.6), 9.0)
			_linhas.draw_polyline(PackedVector2Array([a, Vector2(a.x, meio.y), meio, b]), cor, 4.0)


func _mostrar(id: String) -> void:
	var no := Habilidades.dados(player.classe, id)
	if no.is_empty():
		return
	var g := Habilidades.grau(player.habilidades, id)
	var mx := Habilidades.max_grau(no)
	var est := Habilidades.estado(player.classe, id, player.habilidades, player.nivel)
	_info_icone.texture = Habilidades.icone(id)
	_info_nome.text = no["nome"]
	_info_grau.text = "Maestria %d / %d" % [g, mx]
	_info_desc.text = no["desc"]
	_info_req.text = ""
	_btn.disabled = true
	match est:
		"maximo":
			_btn.text = "Dominada"
		"bloqueada":
			_btn.text = "Trancada"
			var nomes := []
			for p in no["pais"]:
				nomes.append(Habilidades.dados(player.classe, p)["nome"])
			_info_req.text = "Requer: " + " ou ".join(nomes)
		"nivel":
			_btn.text = "Trancada"
			_info_req.text = "Requer nível %d (você está no %d)" % [no["nivel"], player.nivel]
		_:
			var c := Habilidades.custo(player.classe, id, player.habilidades)
			_btn.text = ("Aprender" if g == 0 else "Melhorar para Maestria %d" % (g + 1)) + "  ·  %d ponto%s" % [c, "s" if c > 1 else ""]
			_btn.disabled = player.pontos < c
			if player.pontos < c:
				_info_req.text = "Pontos insuficientes."
	if _sel != id:
		pass


func _aprender() -> void:
	if player.aprender(_sel):
		mudou.emit()
		atualizar()


static var _cache := {}


static func _icone_grande(t: Texture2D, k: int) -> Texture2D:
	if t == null:
		return null
	var chave := "%s_%d" % [t.resource_path, k]
	if _cache.has(chave):
		return _cache[chave]
	var img := t.get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	var tex := ImageTexture.create_from_image(img)
	_cache[chave] = tex
	return tex
