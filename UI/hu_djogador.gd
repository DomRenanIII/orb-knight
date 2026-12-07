extends CanvasLayer
## HUD feita do zero:
##  - Painel de vida em pixel art (moldura de madeira e ouro) com retrato do Orb, barra de vida
##    com "rastro" de dano, barra de XP, nível e pontos de habilidade.
##  - Ícones dos efeitos ruins (lento, sangramento, maldição, atordoado) com tempo.
##  - Onda + vida do castelo (centro), ouro e poções (direita), barra de construção clicável (embaixo).

const ESC := 3.0 # escala dos pixels da HUD

var player
var gerenciador
var construtor

var raiz: Control
var _vida: TextureProgressBar
var _rastro: TextureProgressBar
var _xp: TextureProgressBar
var _lbl_vida: Label
var _lbl_nivel: Label
var _lbl_pontos: Label
var _retrato: TextureRect
var _especial: TextureProgressBar
var _lbl_especial: Label
var _status_box: HBoxContainer
var _lbl_onda: Label
var _lbl_sub: Label
var _lbl_prox: Label
var _barra_castelo: TextureProgressBar
var _lbl_ouro: Label
var _lbl_pocoes: Label
var _folego: TextureProgressBar
var _furia_fundo: ColorRect
var _furia_barra: ColorRect
var _furia_txt: Label
var _lbl_interacao: Label
var _lbl_recursos := {}
var _chefe_caixa: Control
var _chefe_barra: TextureProgressBar
var _chefe_nome: Label
var _chefe
var _topo: Control
var _lbl_regiao: Label
var _lbl_msg: Label
var _barra_construcao: HBoxContainer
var _botoes_construcao := {}
var _t_msg := 0.0
var _alvo_rastro := 100.0
var _t_rastro := 0.0
var _pisca := 0.0


func _ready() -> void:
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_montar_painel_vida()
	_montar_topo()
	_montar_direita()
	_montar_barra_construcao()
	_montar_v3()
	_lbl_msg = Jogo.rotulo("", 26, Jogo.COR_LINHO, Jogo.FONTE_TITULO)
	_lbl_msg.set_anchors_preset(Control.PRESET_CENTER)
	_lbl_msg.position = Vector2(-480, -200)
	_lbl_msg.size = Vector2(960, 70)
	_lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_msg.modulate.a = 0.0
	raiz.add_child(_lbl_msg)

	Jogo.ouro_mudou.connect(_atualizar_ouro)
	Jogo.mensagem.connect(_mostrar_mensagem)
	Jogo.compras_mudaram.connect(_atualizar_compras)
	Jogo.fim_de_jogo.connect(func(_m): raiz.visible = false)
	_atualizar_ouro(Jogo.ouro)
	_atualizar_compras.call_deferred()

	player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	player.vida_atualizada.connect(_atualizar_vida)
	player.xp_atualizada.connect(_atualizar_xp)
	player.nivel_atualizado.connect(func(n): _lbl_nivel.text = str(n))
	player.atributos_atualizados.connect(_atualizar_pontos)
	player.status_mudou.connect(_atualizar_status)
	player.estamina_mudou.connect(func(a, m): _folego.value = 100.0 * a / m)
	player.furia_mudou.connect(_atualizar_furia)
	player.atributos_atualizados.connect(func(): _atualizar_furia(player.furia, player.possuido))
	_atualizar_furia.call_deferred(0.0, false)
	player.interacao_mudou.connect(func(t): _lbl_interacao.text = t)
	Jogo.recursos_mudaram.connect(_atualizar_recursos)
	_atualizar_recursos()
	_retrato.texture = load("res://UI/arte/retrato_%s.png" % player.classe)
	_lbl_especial.text = ("Giro" if player.classe == "cavaleiro" else "Nova de Gelo") + "  ·  R"
	_atualizar_vida(player.vida_atual, player.vida_maxima)
	_rastro.value = _vida.value
	_atualizar_xp(player.xp_atual, player.xp_necessario)
	_atualizar_pontos()

	var mapa = get_parent()
	if mapa and mapa.has_signal("mapa_carregado"):
		mapa.mapa_carregado.connect(_conectar_ondas)


func _conectar_ondas() -> void:
	var mapa = get_parent()
	gerenciador = mapa.get_node_or_null("GerenciadorOndas")
	construtor = mapa.get_node_or_null("Construtor")
	if construtor:
		construtor.selecao_mudou.connect(_destacar_construcao)
	if gerenciador == null:
		return
	gerenciador.estado_mudou.connect(_estado_onda)
	gerenciador.restantes_mudou.connect(func(q): if gerenciador.estado == "onda": _lbl_sub.text = "%d inimigos restantes" % q)
	gerenciador.tempo_mudou.connect(func(t): _lbl_sub.text = "Começa em %d s  ·  ESPAÇO para já" % ceili(t))
	if gerenciador.castelo:
		gerenciador.castelo.vida_mudou.connect(_atualizar_castelo)
		_atualizar_castelo(gerenciador.castelo.vida_atual, gerenciador.castelo.vida_maxima)
	_estado_onda(gerenciador.estado, Jogo.onda + 1)
	_atualizar_compras()


# ------------------------------------------------------------------ montagem
func _textura(caminho: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(caminho)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.scale = Vector2.ONE * ESC
	return t


func _barra_px(caminho: String, rastro := false) -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.texture_progress = load(caminho)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.scale = Vector2.ONE * ESC
	b.step = 0.01
	b.max_value = 100
	b.value = 100
	if rastro:
		b.tint_progress = Color(1, 1, 1, 0.9)
	return b


func _montar_painel_vida() -> void:
	var p := Control.new()
	p.position = Vector2(14, 12)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(p)
	p.add_child(_textura("res://UI/arte/hud_painel.png"))
	# retrato dentro do soquete redondo
	_retrato = TextureRect.new()
	_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_retrato.position = Vector2(5.5, 6) * ESC
	_retrato.scale = Vector2.ONE * ESC
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_retrato)
	_rastro = _barra_px("res://UI/arte/hud_vida_rastro.png", true)
	_rastro.position = Vector2(41, 10) * ESC
	p.add_child(_rastro)
	_vida = _barra_px("res://UI/arte/hud_vida.png")
	_vida.position = Vector2(41, 10) * ESC
	p.add_child(_vida)
	_xp = _barra_px("res://UI/arte/hud_xp.png")
	_xp.position = Vector2(41, 26) * ESC
	_xp.value = 0
	p.add_child(_xp)
	_lbl_vida = Jogo.rotulo("120 / 120", 20, Jogo.COR_LINHO, Jogo.FONTE_TITULO)
	_lbl_vida.position = Vector2(41, 7.5) * ESC
	_lbl_vida.size = Vector2(88, 14) * ESC
	_lbl_vida.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(_lbl_vida)
	# medalhão do nível em cima do retrato
	var med := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Jogo.COR_TIJOLO
	st.border_color = Jogo.COR_OURO
	st.set_border_width_all(3)
	st.set_corner_radius_all(16)
	med.add_theme_stylebox_override("panel", st)
	med.position = Vector2(2, 30) * ESC
	med.size = Vector2(30, 30)
	med.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(med)
	_lbl_nivel = Jogo.rotulo("1", 18, Jogo.COR_OURO_CLARO, Jogo.FONTE_TITULO)
	_lbl_nivel.size = Vector2(30, 30)
	_lbl_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_nivel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	med.add_child(_lbl_nivel)
	_lbl_pontos = Jogo.rotulo("", 15, Jogo.COR_OURO_CLARO, Jogo.FONTE_BOTAO)

	# especial + efeitos
	var linha := HBoxContainer.new()
	linha.position = Vector2(14, 12 + 44 * ESC)
	linha.add_theme_constant_override("separation", 8)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(linha)
	var caixa_esp := Control.new()
	caixa_esp.custom_minimum_size = Vector2(60 * 3 + 8, 34)
	caixa_esp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(caixa_esp)
	var fundo_esp := ColorRect.new()
	fundo_esp.color = Color(0.06, 0.04, 0.03, 0.9)
	fundo_esp.size = Vector2(60 * 3 + 6, 21)
	fundo_esp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa_esp.add_child(fundo_esp)
	_especial = _barra_px("res://UI/arte/hud_especial.png")
	_especial.position = Vector2(3, 3)
	caixa_esp.add_child(_especial)
	_lbl_especial = Jogo.rotulo("Especial · R", 13, Jogo.COR_LINHO, Jogo.FONTE_BOTAO)
	_lbl_especial.position = Vector2(4, 18)
	caixa_esp.add_child(_lbl_especial)
	_status_box = HBoxContainer.new()
	_status_box.add_theme_constant_override("separation", 6)
	_status_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(_status_box)
	_lbl_pontos.position = Vector2(14, 12 + 44 * ESC + 40)
	raiz.add_child(_lbl_pontos)


func _montar_topo() -> void:
	var topo := VBoxContainer.new()
	topo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	topo.position = Vector2(-260, 10)
	topo.size = Vector2(520, 110)
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_theme_constant_override("separation", 2)
	raiz.add_child(topo)
	_topo = topo
	topo.visible = Jogo.modo == "defesa"
	_lbl_onda = Jogo.rotulo("Preparação", 32, Jogo.COR_OURO, Jogo.FONTE_TITULO)
	_lbl_onda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	topo.add_child(_lbl_onda)
	_lbl_sub = Jogo.rotulo("", 17)
	_lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	topo.add_child(_lbl_sub)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(linha)
	var ic := TextureRect.new()
	ic.texture = Quadros.primeiro("res://construcoes/castelo.png", Vector2i(160, 160))
	ic.custom_minimum_size = Vector2(30, 30)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	linha.add_child(ic)
	var caixa := Control.new()
	caixa.custom_minimum_size = Vector2(88 * 2.5 + 8, 30)
	linha.add_child(caixa)
	var f := ColorRect.new()
	f.color = Color(0.06, 0.04, 0.03, 0.9)
	f.size = Vector2(88 * 2.5 + 6, 19)
	f.position = Vector2(0, 6)
	caixa.add_child(f)
	_barra_castelo = _barra_px("res://UI/arte/hud_castelo.png")
	_barra_castelo.scale = Vector2(2.5, 1.4)
	_barra_castelo.position = Vector2(3, 8)
	caixa.add_child(_barra_castelo)
	_lbl_prox = Jogo.rotulo("", 14, Color(0.85, 0.82, 0.75))
	_lbl_prox.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	topo.add_child(_lbl_prox)


func _montar_direita() -> void:
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	caixa.position = Vector2(-230, 14)
	caixa.size = Vector2(216, 120)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(caixa)
	for item in [["res://UI/arte/icones/essencia.png" if Jogo.modo == "historia" else "res://efeitos/moeda.png", Vector2i(18, 18) if Jogo.modo == "historia" else Vector2i(16, 16)], ["res://UI/arte/icones/frasco.png", Vector2i(18, 18)]]:
		var l := HBoxContainer.new()
		l.alignment = BoxContainer.ALIGNMENT_END
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_child(l)
		var lbl := Jogo.rotulo("0", 30, Jogo.COR_OURO_CLARO, Jogo.FONTE_TITULO)
		l.add_child(lbl)
		var ic := TextureRect.new()
		ic.texture = Quadros.primeiro(item[0], item[1])
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		l.add_child(ic)
		if _lbl_ouro == null:
			_lbl_ouro = lbl
		else:
			_lbl_pocoes = lbl
			lbl.add_theme_font_size_override("font_size", 22)
			ic.custom_minimum_size = Vector2(28, 28)
			var dica := Jogo.rotulo("F", 13, Jogo.COR_LINHO, Jogo.FONTE_BOTAO)
			l.add_child(dica)
	var menu := Button.new()
	menu.text = "Menu · TAB"
	menu.add_theme_font_size_override("font_size", 17)
	menu.focus_mode = Control.FOCUS_NONE
	menu.size_flags_horizontal = Control.SIZE_SHRINK_END
	menu.pressed.connect(func():
		var m = get_parent().get_node_or_null("MenuJogo")
		if m: m.abrir())
	caixa.add_child(menu)


func _montar_barra_construcao() -> void:
	_barra_construcao = HBoxContainer.new()
	_barra_construcao.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_barra_construcao.position = Vector2(-450, -92)
	_barra_construcao.size = Vector2(900, 84)
	_barra_construcao.alignment = BoxContainer.ALIGNMENT_CENTER
	_barra_construcao.add_theme_constant_override("separation", 6)
	raiz.add_child(_barra_construcao)


func _atualizar_compras() -> void:
	if _lbl_pocoes:
		_lbl_pocoes.text = "%d/%d" % [Jogo.frascos, Jogo.frascos_max]
	_barra_construcao.visible = Jogo.modo == "defesa"
	for c in _barra_construcao.get_children():
		c.queue_free()
	_botoes_construcao.clear()
	var lista := Loja.defesas_liberadas()
	for i in lista.size():
		var d: Dictionary = lista[i]
		var t: Dictionary = Construcao.TIPOS[d["id"]]
		var b := _botao_construcao(Quadros.primeiro("res://construcoes/" + t["tira"], t["tam"]), str(i + 1), _custo_curto(d["custo"]),
			"%s — %s\n%s" % [d["nome"], Jogo.texto_custo(d["custo"]), d["desc"]])
		var id: String = d["id"]
		b.pressed.connect(func():
			if construtor: construtor.selecionar(id))
		_botoes_construcao[id] = b
		_barra_construcao.add_child(b)
	var rep := _botao_construcao(load("res://UI/arte/icones/regeneracao.png"), "9", _custo_curto(Loja.REPARO_CUSTO),
		"Reparar o castelo (+%d de vida) — %s" % [Loja.REPARO_VALOR, Jogo.texto_custo(Loja.REPARO_CUSTO)])
	rep.pressed.connect(func():
		if construtor: construtor.reparar_castelo())
	_barra_construcao.add_child(rep)


func _botao_construcao(tex: Texture2D, tecla: String, custo: String, dica: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(68, 80)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = dica
	b.icon = tex
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 44)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.text = custo
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Jogo.COR_OURO_CLARO)
	for estilo in ["normal", "hover", "pressed"]:
		var s: StyleBoxFlat = b.get_theme_stylebox(estilo).duplicate()
		s.content_margin_left = 4
		s.content_margin_right = 4
		s.content_margin_top = 4
		s.content_margin_bottom = 2
		b.add_theme_stylebox_override(estilo, s)
	var k := Jogo.rotulo(tecla, 13, Jogo.COR_LINHO, Jogo.FONTE_TITULO)
	k.position = Vector2(5, 1)
	b.add_child(k)
	return b


func _destacar_construcao(id: String) -> void:
	for k in _botoes_construcao:
		_botoes_construcao[k].modulate = Color(1.25, 1.2, 0.8) if k == id else Color.WHITE


# ------------------------------------------------------------------ atualizações
func _process(delta: float) -> void:
	if player and is_instance_valid(player):
		var f: float = player.fracao_especial()
		_especial.value = f * 100.0
		_especial.modulate = Color.WHITE if f >= 1.0 else Color(0.6, 0.55, 0.5)
		# ícones de status com tempo
		for ic in _status_box.get_children():
			var nome: String = ic.get_meta("status")
			if player.status.has(nome):
				var l: Label = ic.get_child(0)
				l.text = "%.0f" % ceilf(player.status[nome]["tempo"])
	# rastro da vida desce devagar (efeito de dano "comido")
	if _rastro.value > _vida.value:
		_t_rastro -= delta
		if _t_rastro <= 0.0:
			_rastro.value = move_toward(_rastro.value, _vida.value, 60.0 * delta)
	else:
		_rastro.value = _vida.value
	# vida baixa pisca
	if _vida.value < 25.0:
		_pisca += delta * 6.0
		_vida.tint_progress = Color(1, 1, 1).lerp(Color(1.5, 1.2, 1.2), (sin(_pisca) + 1.0) * 0.5)
	else:
		_vida.tint_progress = Color.WHITE
	if player and player.pontos > 0:
		_lbl_pontos.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006)
	if _t_msg > 0.0:
		_t_msg -= delta
		if _t_msg <= 0.0:
			var tw := create_tween()
			tw.tween_property(_lbl_msg, "modulate:a", 0.0, 0.4)


func _atualizar_vida(vida_atual, vida_maxima) -> void:
	if vida_maxima <= 0:
		return
	var novo := 100.0 * float(vida_atual) / float(vida_maxima)
	if novo < _vida.value:
		_t_rastro = 0.35
		var tw := create_tween()
		_retrato.modulate = Color(1.8, 0.6, 0.6)
		tw.tween_property(_retrato, "modulate", Color.WHITE, 0.25)
	_vida.value = novo
	_lbl_vida.text = "%d / %d" % [ceili(vida_atual), vida_maxima]


func _atualizar_xp(xp_atual, xp_necessario) -> void:
	if xp_necessario <= 0:
		return
	_xp.value = 100.0 * float(xp_atual) / float(xp_necessario)


func _atualizar_pontos() -> void:
	if player == null:
		return
	_lbl_pontos.text = ("+%d ponto%s de habilidade · TAB" % [player.pontos, "" if player.pontos == 1 else "s"]) if player.pontos > 0 else ""
	_lbl_pontos.modulate.a = 1.0


func _atualizar_status(lista: Dictionary) -> void:
	for c in _status_box.get_children():
		c.queue_free()
	var nomes := {"lento": "Lento", "sangramento": "Sangrando", "maldicao": "Amaldiçoado", "atordoado": "Atordoado"}
	for nome in lista:
		var ic := TextureRect.new()
		ic.texture = load("res://UI/arte/icones/st_%s.png" % nome)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.tooltip_text = nomes.get(nome, nome)
		ic.set_meta("status", nome)
		var l := Jogo.rotulo("", 14, Jogo.COR_LINHO, Jogo.FONTE_TITULO)
		l.position = Vector2(22, 20)
		ic.add_child(l)
		_status_box.add_child(ic)
		ic.pivot_offset = Vector2(18, 18)
		ic.scale = Vector2(1.5, 1.5)
		create_tween().tween_property(ic, "scale", Vector2.ONE, 0.2)


func _atualizar_ouro(valor: int) -> void:
	_lbl_ouro.text = str(valor)
	_lbl_ouro.pivot_offset = _lbl_ouro.size / 2.0
	_lbl_ouro.scale = Vector2(1.2, 1.2)
	create_tween().tween_property(_lbl_ouro, "scale", Vector2.ONE, 0.15)


func _atualizar_castelo(atual, maxima) -> void:
	_barra_castelo.value = 100.0 * float(atual) / float(maxima)


func _estado_onda(estado: String, onda: int) -> void:
	match estado:
		"preparacao":
			_lbl_onda.text = "Preparação · Onda %d" % onda
			if gerenciador:
				_lbl_prox.text = "Próxima: " + gerenciador.descricao_proxima()
		"onda":
			_lbl_onda.text = "Onda %d" % onda
			_lbl_prox.text = "Inimigos Nv %d" % GerenciadorOndas.nivel_base(onda)
		"fim":
			_lbl_onda.text = "Fim de Jogo"
			_lbl_sub.text = ""


func _mostrar_mensagem(texto: String, duracao: float) -> void:
	_lbl_msg.text = texto
	_lbl_msg.modulate.a = 1.0
	_t_msg = duracao


# ------------------------------------------------------------------ v3: fôlego, recursos, interação e chefe
func _custo_curto(custo: Dictionary) -> String:
	var ab := {"ouro": "o", "madeira": "mad", "pedra": "ped", "ferro": "fer", "cristal": "cri", "erva": "erv"}
	var p := []
	for k in custo:
		p.append("%d%s" % [custo[k], ab.get(k, k)])
	return " ".join(p)


func _atualizar_furia(valor: float, possuido: bool) -> void:
	if _furia_fundo == null or player == null:
		return
	_furia_fundo.visible = player.mods.get("furia", 0.0) > 0.0 or Jogo.historia.get("despertou", false)
	_furia_barra.size.x = (60 * ESC - 4) * clampf(valor / 100.0, 0.0, 1.0)
	var cheia := valor >= 100.0 or possuido
	_furia_barra.color = Color(0.85, 0.45, 1.0) if cheia else Color(0.55, 0.22, 0.88)
	_furia_txt.text = "POSSUÍDO" if possuido else ("FÚRIA · Q" if valor >= 100.0 else "FÚRIA")
	_furia_txt.modulate.a = 0.6 + 0.4 * float(cheia)


func _montar_v3() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.06, 0.04, 0.03, 0.9)
	fundo.position = Vector2(14 + 40 * ESC, 12 + 38 * ESC)
	fundo.size = Vector2(90 * ESC, 3 * ESC)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(fundo)
	_folego = _barra_px("res://UI/arte/hud_folego.png")
	_folego.position = fundo.position + Vector2(3, 2)
	_folego.scale = Vector2(ESC, ESC * 0.4)
	raiz.add_child(_folego)
	# barra de FÚRIA (Possessão)
	_furia_fundo = ColorRect.new()
	_furia_fundo.color = Color(0.05, 0.02, 0.07, 0.92)
	_furia_fundo.position = fundo.position + Vector2(0, 3 * ESC + 5)
	_furia_fundo.size = Vector2(60 * ESC, 2 * ESC + 2)
	_furia_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_furia_fundo)
	_furia_barra = ColorRect.new()
	_furia_barra.color = Color(0.6, 0.25, 0.95)
	_furia_barra.position = Vector2(2, 2)
	_furia_barra.size = Vector2(0, 2 * ESC - 2)
	_furia_fundo.add_child(_furia_barra)
	_furia_txt = Jogo.rotulo("FÚRIA · Q", 13, Color(0.82, 0.65, 1.0), Jogo.FONTE_BOTAO)
	_furia_txt.position = Vector2(60 * ESC + 8, -4)
	_furia_fundo.add_child(_furia_txt)
	_furia_fundo.visible = false
	var caixa := HBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	caixa.position = Vector2(-470, 150)
	caixa.size = Vector2(456, 36)
	caixa.alignment = BoxContainer.ALIGNMENT_END
	caixa.add_theme_constant_override("separation", 4)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(caixa)
	for nome in ["madeira", "pedra", "ferro", "cristal", "erva"]:
		var ic := TextureRect.new()
		ic.texture = load("res://UI/arte/icones/%s.png" % nome)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.custom_minimum_size = Vector2(30, 30)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.tooltip_text = nome.capitalize()
		caixa.add_child(ic)
		var l := Jogo.rotulo("0", 18, Jogo.COR_LINHO, Jogo.FONTE_TITULO)
		l.custom_minimum_size = Vector2(34, 0)
		caixa.add_child(l)
		_lbl_recursos[nome] = l
	_lbl_interacao = Jogo.rotulo("", 20, Jogo.COR_OURO_CLARO, Jogo.FONTE_BOTAO)
	_lbl_interacao.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_lbl_interacao.position = Vector2(-300, -136 if Jogo.modo == "defesa" else -70)
	_lbl_interacao.size = Vector2(600, 30)
	_lbl_interacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(_lbl_interacao)
	_chefe_caixa = Control.new()
	_chefe_caixa.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_chefe_caixa.position = Vector2(-410, -112)
	_chefe_caixa.size = Vector2(820, 60)
	_chefe_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chefe_caixa.visible = false
	raiz.add_child(_chefe_caixa)
	_chefe_nome = Jogo.rotulo("", 26, Jogo.COR_LINHO, Jogo.FONTE_TITULO)
	_chefe_caixa.add_child(_chefe_nome)
	var f2 := ColorRect.new()
	f2.color = Color(0.05, 0.02, 0.03, 0.95)
	f2.position = Vector2(0, 36)
	f2.size = Vector2(808, 20)
	_chefe_caixa.add_child(f2)
	_chefe_barra = _barra_px("res://UI/arte/hud_chefe.png")
	_chefe_barra.position = Vector2(4, 40)
	_chefe_barra.scale = Vector2(4.0, 2.0)
	_chefe_caixa.add_child(_chefe_barra)


func _atualizar_recursos() -> void:
	for k in _lbl_recursos:
		_lbl_recursos[k].text = str(Jogo.recursos.get(k, 0))
	for id in _botoes_construcao:
		var d := Loja.defesa(id)
		_botoes_construcao[id].modulate = Color.WHITE if Jogo.tem_recursos(d["custo"]) else Color(0.6, 0.55, 0.55)


func mostrar_chefe(nome: String, chefe) -> void:
	_chefe = chefe
	_chefe_nome.text = nome
	_chefe_caixa.visible = true
	_chefe_caixa.modulate.a = 0.0
	create_tween().tween_property(_chefe_caixa, "modulate:a", 1.0, 0.6)


func esconder_chefe() -> void:
	_chefe = null
	var tw := create_tween()
	tw.tween_property(_chefe_caixa, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func(): _chefe_caixa.visible = false)


func _physics_process(_delta: float) -> void:
	if _chefe != null and is_instance_valid(_chefe):
		_chefe_barra.value = 100.0 * maxf(0.0, _chefe.vida_atual) / _chefe.vida_maxima


## Nome da região aparecendo no terço de baixo da tela (estilo soulslike), com subtítulo e filete
func mostrar_regiao(nome: String, sub := "") -> void:
	if _lbl_regiao == null:
		_lbl_regiao = Jogo.rotulo("", 52, Jogo.COR_LINHO, Jogo.FONTE_TITULO)
		_lbl_regiao.set_anchors_preset(Control.PRESET_CENTER)
		_lbl_regiao.position = Vector2(-600, 70)
		_lbl_regiao.size = Vector2(1200, 150)
		_lbl_regiao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl_regiao.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		_lbl_regiao.add_theme_constant_override("shadow_offset_y", 3)
		raiz.add_child(_lbl_regiao)
		var filete := ColorRect.new()
		filete.name = "filete"
		filete.color = Color(0.85, 0.35, 0.3, 0.9)
		filete.size = Vector2(420, 2)
		filete.position = Vector2(390, 74)
		_lbl_regiao.add_child(filete)
		var lsub := Jogo.rotulo("", 22, Color(0.85, 0.75, 0.68), Jogo.FONTE_TEXTO)
		lsub.name = "sub"
		lsub.position = Vector2(0, 84)
		lsub.size = Vector2(1200, 40)
		lsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl_regiao.add_child(lsub)
	_lbl_regiao.text = nome
	(_lbl_regiao.get_node("sub") as Label).text = sub
	var f := _lbl_regiao.get_node("filete") as ColorRect
	f.scale.x = 0.0
	f.pivot_offset = Vector2(210, 1)
	_lbl_regiao.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_lbl_regiao, "modulate:a", 1.0, 1.2)
	tw.parallel().tween_property(f, "scale:x", 1.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(_lbl_regiao, "modulate:a", 0.0, 1.5)
