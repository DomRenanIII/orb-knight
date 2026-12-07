class_name ArvoreUI
extends HBoxContainer
## Árvore de habilidades no estilo God of War Ragnarök.
## Esquerda: abas das árvores, pontos/nível e os nós ligados (dourado = aprendido, cor = disponível,
## cinza = trancado; ◆◇ = graus de Maestria).
## Direita: ficha da habilidade com PRÉVIA ANIMADA do golpe, tipo (passiva/ativa), o que faz,
## como funciona no combate, como usar, o efeito agora → no próximo grau e o botão de aprender.

signal mudou

const CEL := Vector2(178, 72)
const TAM_NO := 52.0
const DESC_RAMO := {
	"Lâmina": "Golpes da espada: mais dano, críticos e a Investida.",
	"Guarda": "Sobreviver: vida, fôlego, defesa, rolamento e Frascos.",
	"Fúria": "A coisa dentro de você. A POSSESSÃO e tudo que a deixa mais forte.",
	"Fogo": "Bolas de fogo: mais dano, explosões, brasas e a Bola Dupla.",
	"Gelo e Arcano": "Nova de Gelo, teleporte, defesa e vida.",
}

var player
var _aba := 0
var _topo: HBoxContainer
var _lbl_pontos: Label
var _lbl_ramo: Label
var _xp: Control
var _area: Control
var _linhas: Control
var _sel := ""
var _botoes := {}
# ficha
var _prev: AnimatedSprite2D
var _prev_caixa: Control
var _f_nome: Label
var _f_selo: HBoxContainer
var _f_pips: Label
var _f_desc: Label
var _f_combate: Label
var _f_uso: Label
var _f_efeito: Label
var _f_req: Label
var _btn: Button


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	# ---------------- árvore
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(650, 0)
	esq.add_theme_constant_override("separation", 6)
	add_child(esq)
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 14)
	esq.add_child(cab)
	_lbl_pontos = Jogo.rotulo("", 20, Estilo.OURO_CLARO, Jogo.FONTE_TITULO)
	cab.add_child(_lbl_pontos)
	_xp = Control.new()
	_xp.custom_minimum_size = Vector2(200, 12)
	_xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(_xp)
	_topo = HBoxContainer.new()
	_topo.add_theme_constant_override("separation", 6)
	esq.add_child(_topo)
	var moldura := Estilo.painel(Color(0.04, 0.03, 0.045, 0.92))
	moldura.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(moldura)
	var mv := VBoxContainer.new()
	moldura.add_child(mv)
	_lbl_ramo = Estilo.texto("", 15, Estilo.TEXTO_FRACO, 600)
	mv.add_child(_lbl_ramo)
	_area = Control.new()
	_area.custom_minimum_size = Vector2(620, 380)
	_area.clip_contents = true
	mv.add_child(_area)
	var brilho := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.45)
	gt.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(0.35, 0.2, 0.25, 0.35))
	gr.set_color(1, Color(0, 0, 0, 0))
	gt.gradient = gr
	brilho.texture = gt
	brilho.set_anchors_preset(Control.PRESET_FULL_RECT)
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(brilho)
	_linhas = Control.new()
	_linhas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_linhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_linhas.draw.connect(_desenhar_linhas)
	_area.add_child(_linhas)
	# ---------------- ficha da habilidade
	var ficha := PanelContainer.new()
	ficha.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.06, 0.045, 0.05, 0.96), Estilo.OURO, 2, 10, 8))
	ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(ficha)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	ficha.add_child(v)
	var linha1 := HBoxContainer.new()
	linha1.add_theme_constant_override("separation", 14)
	v.add_child(linha1)
	_prev_caixa = Panel.new()
	_prev_caixa.custom_minimum_size = Vector2(150, 124)
	_prev_caixa.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.02, 0.015, 0.02, 0.95), Color(Estilo.OURO, 0.5), 1, 8))
	_prev_caixa.clip_contents = true
	linha1.add_child(_prev_caixa)
	var luz := TextureRect.new()
	luz.texture = gt
	luz.set_anchors_preset(Control.PRESET_FULL_RECT)
	luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prev_caixa.add_child(luz)
	_prev = AnimatedSprite2D.new()
	_prev.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_prev.scale = Vector2(2.0, 2.0)
	_prev.position = Vector2(75, 60)
	_prev_caixa.add_child(_prev)
	var prev_txt := Jogo.rotulo("PRÉVIA", 11, Estilo.TEXTO_FRACO, Jogo.FONTE_BOTAO)
	prev_txt.position = Vector2(8, 4)
	_prev_caixa.add_child(prev_txt)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha1.add_child(cv)
	_f_nome = Jogo.rotulo("", 25, Estilo.OURO_CLARO, Jogo.FONTE_TITULO)
	_f_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_f_nome.custom_minimum_size = Vector2(300, 0)
	cv.add_child(_f_nome)
	_f_selo = HBoxContainer.new()
	cv.add_child(_f_selo)
	_f_pips = Jogo.rotulo("", 18, Estilo.OURO, Jogo.FONTE_BOTAO)
	cv.add_child(_f_pips)
	_f_efeito = Estilo.texto("", 15, Color(0.75, 1.0, 0.75), 300)
	cv.add_child(_f_efeito)
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.custom_minimum_size = Vector2(0, 200)
	v.add_child(rol)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 5)
	rol.add_child(sv)
	_f_desc = _bloco(sv, "O que faz", Estilo.OURO)
	_f_combate = _bloco(sv, "No combate", Color(0.95, 0.5, 0.42))
	_f_uso = _bloco(sv, "Como usar", Color(0.55, 0.75, 1.0))
	_f_req = Estilo.texto("", 15, Color(1.0, 0.55, 0.45), 470)
	v.add_child(_f_req)
	_btn = Button.new()
	_btn.custom_minimum_size = Vector2(0, 44)
	_btn.focus_mode = Control.FOCUS_NONE
	_btn.add_theme_font_size_override("font_size", 19)
	_btn.pressed.connect(_aprender)
	v.add_child(_btn)


func _bloco(pai: Control, titulo: String, cor: Color) -> Label:
	pai.add_child(Estilo.secao(titulo, cor, 14))
	var l := Estilo.texto("", 15, Estilo.TEXTO, 470)
	pai.add_child(l)
	return l


func atualizar() -> void:
	if player == null:
		return
	_lbl_pontos.text = "Pontos: %d   ·   Nível %d" % [player.pontos, player.nivel]
	for c in _xp.get_children():
		c.queue_free()
	_xp.add_child(Estilo.barra(float(player.xp_atual) / maxf(1.0, player.xp_necessario), Color(0.45, 0.75, 1.0), 200, 10))
	for c in _topo.get_children():
		c.queue_free()
	var ramos: Array = Habilidades.ramos(player.classe)
	for i in ramos.size():
		var b := Button.new()
		b.text = " " + ramos[i]["nome"]
		b.icon = _icone_grande(Habilidades.icone(ramos[i]["icone"]), 2)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(200, 40)
		Estilo.estilo_aba(b, i == _aba, ramos[i]["cor"])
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
	_lbl_ramo.text = DESC_RAMO.get(ramo["nome"], "")
	for no in ramo["nos"]:
		_botoes[no["id"]] = _criar_no(no, ramo["cor"])
	if _sel == "" or not _botoes.has(_sel):
		_sel = ramo["nos"][0]["id"]
	_mostrar(_sel)
	_linhas.queue_redraw()


func _centro(no: Dictionary) -> Vector2:
	return Vector2(140, 2) + Vector2(no["pos"]) * CEL + Vector2(TAM_NO, TAM_NO) / 2.0


func _criar_no(no: Dictionary, cor: Color) -> Control:
	var est := Habilidades.estado(player.classe, no["id"], player.habilidades, player.nivel)
	var g := Habilidades.grau(player.habilidades, no["id"])
	var caixa := Control.new()
	caixa.position = _centro(no) - Vector2(TAM_NO, TAM_NO) / 2.0
	caixa.size = Vector2(TAM_NO, TAM_NO + 20)
	_area.add_child(caixa)
	var b := Button.new()
	b.size = Vector2(TAM_NO, TAM_NO)
	b.focus_mode = Control.FOCUS_NONE
	b.icon = _icone_grande(Habilidades.icone(no["id"]), 3)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var borda := cor
	var fundo := Color(0.1, 0.07, 0.09)
	if g > 0:
		borda = Color(1.0, 0.8, 0.35)
		fundo = Color(0.2, 0.13, 0.08)
	elif est in ["bloqueada", "nivel"]:
		borda = Color(0.32, 0.3, 0.32)
		fundo = Color(0.06, 0.05, 0.06)
	var selecionado: bool = no["id"] == _sel
	for st in ["normal", "hover", "pressed"]:
		var sb := Estilo.caixa(fundo.lightened(0.08) if st == "hover" else fundo, borda, 4 if selecionado else 2, 12)
		if g > 0 or selecionado:
			sb.shadow_color = Color(borda, 0.45)
			sb.shadow_size = 10 if selecionado else 6
		b.add_theme_stylebox_override(st, sb)
	if est in ["bloqueada", "nivel"] and g == 0:
		b.modulate = Color(0.5, 0.5, 0.55)
	if est == "disponivel" and g == 0:
		var tw := b.create_tween().set_loops()
		tw.tween_property(b, "modulate", Color(1.25, 1.2, 1.1), 0.7)
		tw.tween_property(b, "modulate", Color.WHITE, 0.7)
	var id: String = no["id"]
	b.mouse_entered.connect(func(): _mostrar(id))
	b.mouse_exited.connect(func(): _mostrar(_sel))
	b.pressed.connect(func():
		_sel = id
		atualizar())
	caixa.add_child(b)
	var pips := ""
	for k in Habilidades.max_grau(no):
		pips += "◆" if k < g else "◇"
	var l := Jogo.rotulo(pips, 15, Color(1.0, 0.8, 0.35) if g > 0 else Color(0.55, 0.52, 0.55))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, TAM_NO + 1)
	l.size = Vector2(TAM_NO, 18)
	caixa.add_child(l)
	if est == "nivel" and g == 0:
		var nv := Jogo.rotulo("Nv %d" % no["nivel"], 13, Color(1.0, 0.6, 0.5), Jogo.FONTE_BOTAO)
		nv.position = Vector2(4, 2)
		caixa.add_child(nv)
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
			var aberto: bool = Habilidades.grau(player.habilidades, p) > 0
			var feito: bool = aberto and Habilidades.grau(player.habilidades, no["id"]) > 0
			var cor: Color = Color(1.0, 0.78, 0.32) if feito else (ramo["cor"] if aberto else Color(0.28, 0.26, 0.28))
			var meio_y := a.y + (b.y - a.y) * 0.5
			var pts := PackedVector2Array([a, Vector2(a.x, meio_y), Vector2(b.x, meio_y), b])
			_linhas.draw_polyline(pts, Color(0, 0, 0, 0.7), 10.0)
			_linhas.draw_polyline(pts, cor, 4.0)
			if feito:
				_linhas.draw_polyline(pts, Color(1, 0.95, 0.7, 0.5), 1.5)


func _mostrar(id: String) -> void:
	var no := Habilidades.dados(player.classe, id)
	if no.is_empty():
		return
	var det := Habilidades.detalhes(id)
	var g := Habilidades.grau(player.habilidades, id)
	var mx := Habilidades.max_grau(no)
	var est := Habilidades.estado(player.classe, id, player.habilidades, player.nivel)
	_f_nome.text = no["nome"]
	for c in _f_selo.get_children():
		c.queue_free()
	var ativa: bool = det["tipo"].begins_with("ATIVA")
	_f_selo.add_child(Estilo.selo(det["tipo"], Estilo.ROXO if ativa else Color(0.55, 0.75, 1.0)))
	var pips := ""
	for k in mx:
		pips += "◆ " if k < g else "◇ "
	_f_pips.text = "Maestria  %s  %d/%d" % [pips, g, mx]
	var ef := Habilidades.texto_efeito(no, g)
	_f_efeito.text = ef
	_f_desc.text = no["desc"]
	_f_combate.text = det["combate"]
	_f_uso.text = det["uso"]
	_previa(det["anim"])
	_f_req.text = ""
	_btn.disabled = true
	var cor_btn := Estilo.OURO
	match est:
		"maximo":
			_btn.text = "✔  Dominada"
		"bloqueada":
			_btn.text = "Trancada"
			var nomes := []
			for p in no["pais"]:
				nomes.append(Habilidades.dados(player.classe, p)["nome"])
			_f_req.text = "Requer aprender antes: " + " ou ".join(nomes)
		"nivel":
			_btn.text = "Trancada"
			_f_req.text = "Requer nível %d (você está no %d). Ganhe XP derrotando inimigos." % [no["nivel"], player.nivel]
		_:
			var c := Habilidades.custo(player.classe, id, player.habilidades)
			_btn.text = ("Aprender" if g == 0 else "Melhorar para Maestria %d" % (g + 1)) + "   ·   %d ponto%s" % [c, "s" if c > 1 else ""]
			_btn.disabled = id != _sel or player.pontos < c
			if player.pontos < c:
				_f_req.text = "Pontos insuficientes: você tem %d." % player.pontos
			elif id != _sel:
				_f_req.text = "Clique no nó para selecionar."
			cor_btn = Color(0.95, 0.75, 0.35)
	Estilo.estilo_botao(_btn, cor_btn, not _btn.disabled)


func _previa(anim: String) -> void:
	var pasta := Jogo.pasta_sprites()
	var nome := anim
	var furia := anim.begins_with("furia")
	if furia:
		pasta = "res://personagem/orb/%s_furia" % player.classe
		nome = "ataque_direita" if anim == "furia_ataque" else "idle"
	var arq := pasta + "/" + nome + ".png"
	if not ResourceLoader.exists(arq):
		arq = pasta + "/idle.png"
	_prev.sprite_frames = Quadros.tira(arq, Vector2i(100, 100), 14.0 if nome != "idle" else 10.0, true)
	_prev.play("default")
	_prev.material = player._material_furia() if furia else null


func _aprender() -> void:
	if player.aprender(_sel):
		mudou.emit()
		var b: Control = _botoes.get(_sel)
		atualizar()
		Jogo.avisar("Aprendido: " + Habilidades.dados(player.classe, _sel)["nome"], 1.2)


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
