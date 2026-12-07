extends CanvasLayer
## Menu dentro do jogo (TAB). Pausa o jogo. Tudo funciona com o mouse.
##  - Habilidades: gaste os pontos ganhos com XP na árvore da sua classe
##  - Loja: gaste ouro em armas, equipamentos e defesas especiais
##  - Bestiário: o que cada inimigo faz e como ele fica mais forte por nível
##  - Controles

var player
var _painel: PanelContainer
var _abas: TabContainer
var _arvore: Control
var _loja: VBoxContainer
var _lbl_pontos: Label
var _lbl_ouro: Label
var _dica: Label
var _lbl_recursos: Label
var _craft: VBoxContainer
var aberto := false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.01, 0.01, 0.72)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_painel = PanelContainer.new()
	_painel.set_anchors_preset(Control.PRESET_CENTER)
	_painel.position = Vector2(-560, -320)
	_painel.size = Vector2(1120, 640)
	add_child(_painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_painel.add_child(v)
	var cab := HBoxContainer.new()
	v.add_child(cab)
	var titulo := Jogo.rotulo("Orb of Fury", 34, Jogo.COR_OURO, Jogo.FONTE_TITULO)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(titulo)
	_lbl_ouro = Jogo.rotulo("", 24, Jogo.COR_OURO_CLARO, Jogo.FONTE_TITULO)
	cab.add_child(_lbl_ouro)
	var fechar := Button.new()
	fechar.text = "Voltar ao jogo"
	fechar.focus_mode = Control.FOCUS_NONE
	fechar.pressed.connect(fechar_menu)
	cab.add_child(fechar)

	_lbl_recursos = Jogo.rotulo("", 17, Jogo.COR_LINHO, Jogo.FONTE_BOTAO)
	v.add_child(_lbl_recursos)
	_abas = TabContainer.new()
	_abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_abas.focus_mode = Control.FOCUS_NONE
	v.add_child(_abas)
	_abas.add_child(_aba_habilidades())
	_abas.add_child(_aba_craft())
	_abas.add_child(_aba_loja())
	_abas.add_child(_aba_bestiario())
	_abas.add_child(_aba_controles())
	_dica = Jogo.rotulo("", 16, Color(0.85, 0.8, 0.72))
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size = Vector2(0, 44)
	v.add_child(_dica)
	Jogo.ouro_mudou.connect(func(_o):
		if aberto: _atualizar())
	Jogo.recursos_mudaram.connect(func():
		if aberto: _atualizar())


func _unhandled_input(event: InputEvent) -> void:
	if Jogo.partida_acabou:
		return
	if event.is_action_pressed("menu"):
		if aberto:
			fechar_menu()
		else:
			abrir()
		get_viewport().set_input_as_handled()
	elif aberto and event.is_action_pressed("cancelar"):
		fechar_menu()
		get_viewport().set_input_as_handled()


func abrir(aba := -1) -> void:
	player = get_tree().get_first_node_in_group("player")
	if player == null or Jogo.partida_acabou:
		return
	var c = get_parent().get_node_or_null("Construtor")
	if c and c.tipo_atual != "":
		c.cancelar()
	aberto = true
	visible = true
	get_tree().paused = true
	if aba >= 0:
		_abas.current_tab = aba
	_atualizar()
	_painel.scale = Vector2(0.95, 0.95)
	_painel.pivot_offset = _painel.size / 2.0
	var tw := create_tween()
	tw.tween_property(_painel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func fechar_menu() -> void:
	aberto = false
	visible = false
	get_tree().paused = false


func _atualizar() -> void:
	if player == null:
		return
	_lbl_ouro.text = "%s: %d   " % [Jogo.nome_moeda(), Jogo.ouro]
	_lbl_recursos.text = "Madeira %d  ·  Pedra %d  ·  Ferro %d  ·  Cristal %d  ·  Erva %d  ·  Frascos %d/%d" % [
		Jogo.recursos["madeira"], Jogo.recursos["pedra"], Jogo.recursos["ferro"], Jogo.recursos["cristal"],
		Jogo.recursos["erva"], Jogo.frascos, Jogo.frascos_max]
	_montar_craft()
	_lbl_pontos.text = "Pontos de habilidade: %d   ·   Nível %d   ·   Ganhe XP derrotando inimigos (1 ponto por nível, 2 a cada 5 níveis)" % [player.pontos, player.nivel]
	_desenhar_arvore()
	_montar_loja()


# ------------------------------------------------------------------ HABILIDADES
func _aba_habilidades() -> Control:
	var v := VBoxContainer.new()
	v.name = "Habilidades"
	v.add_theme_constant_override("separation", 8)
	_lbl_pontos = Jogo.rotulo("", 18, Jogo.COR_OURO_CLARO, Jogo.FONTE_BOTAO)
	v.add_child(_lbl_pontos)
	_arvore = HBoxContainer.new()
	_arvore.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arvore.add_theme_constant_override("separation", 24)
	_arvore.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_arvore)
	return v


func _desenhar_arvore() -> void:
	for c in _arvore.get_children():
		c.queue_free()
	for ramo in Habilidades.ramos(player.classe):
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(320, 0)
		col.alignment = BoxContainer.ALIGNMENT_BEGIN
		col.add_theme_constant_override("separation", 0)
		_arvore.add_child(col)
		var nome := Jogo.rotulo(ramo["nome"], 26, ramo["cor"], Jogo.FONTE_TITULO)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(nome)
		var nos: Array = ramo["nos"]
		for i in nos.size():
			if i > 0:
				var liga := ColorRect.new()
				var comprado_ant: bool = player.habilidades.has(nos[i - 1]["id"])
				liga.color = ramo["cor"] if comprado_ant else Color(0.3, 0.26, 0.22)
				liga.custom_minimum_size = Vector2(4, 14)
				liga.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				col.add_child(liga)
			col.add_child(_no_habilidade(nos[i], ramo["cor"]))


func _no_habilidade(no: Dictionary, cor: Color) -> Control:
	var est := Habilidades.estado(player.classe, no["id"], player.habilidades)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(310, 92)
	b.icon = Habilidades.icone(no["id"])
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", 54)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "%s\n%s" % [no["nome"], ("Aprendida" if est == "comprada" else "Custo: %d ponto%s" % [no["custo"], "" if no["custo"] == 1 else "s"])]
	b.add_theme_font_size_override("font_size", 18)
	var s: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
	var sh: StyleBoxFlat = b.get_theme_stylebox("hover").duplicate()
	match est:
		"comprada":
			s.bg_color = Color(cor.r * 0.3, cor.g * 0.3, cor.b * 0.3, 1)
			s.border_color = cor
			sh.bg_color = s.bg_color.lightened(0.05)
			sh.border_color = cor.lightened(0.3)
		"disponivel":
			s.border_color = Jogo.COR_OURO
			if player.pontos >= no["custo"]:
				s.border_color = Jogo.COR_OURO_CLARO
				s.set_border_width_all(4)
		_:
			b.modulate = Color(0.55, 0.55, 0.55)
	b.add_theme_stylebox_override("normal", s)
	b.add_theme_stylebox_override("hover", sh)
	b.mouse_entered.connect(func(): _dica.text = "%s — %s" % [no["nome"], no["desc"]] + ("" if est != "bloqueada" else "   (aprenda a anterior primeiro)"))
	b.pressed.connect(func():
		if est == "disponivel":
			if player.aprender(no["id"]):
				_dica.text = "Aprendeu %s!" % no["nome"]
				_atualizar()
			else:
				_dica.text = "Pontos insuficientes. Suba de nível derrotando inimigos.")
	# ícone pixelado em escala inteira
	b.icon = _icone_escalado(b.icon, 3)
	return b


var _cache_icones := {}


func _icone_escalado(tex: Texture2D, k: int) -> Texture2D:
	if tex == null:
		return null
	var chave := tex.resource_path + str(k)
	if _cache_icones.has(chave):
		return _cache_icones[chave]
	var img: Image = tex.get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	_cache_icones[chave] = ImageTexture.create_from_image(img)
	return _cache_icones[chave]


# ------------------------------------------------------------------ LOJA
func _aba_loja() -> Control:
	var sc := ScrollContainer.new()
	sc.name = "Loja"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_loja = VBoxContainer.new()
	_loja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loja.add_theme_constant_override("separation", 10)
	sc.add_child(_loja)
	return sc


func _montar_loja() -> void:
	for c in _loja.get_children():
		c.queue_free()
	if Jogo.modo == "historia":
		_loja.add_child(_titulo_secao("Doran vende o que sobrou da vila. Armas, você forja (aba Forja/Grimório)."))
	# armas
	_loja.add_child(_titulo_secao("Armas  ·  mudam o visual e o dano"))
	var linha_armas := HBoxContainer.new()
	linha_armas.add_theme_constant_override("separation", 10)
	_loja.add_child(linha_armas)
	var armas: Array = Loja.ARMAS[player.classe]
	for i in range(1, armas.size() if Jogo.modo != "historia" else 1):
		var a: Dictionary = armas[i]
		var estado := "comprada" if Jogo.tier_arma >= i else ("disponivel" if Jogo.tier_arma == i - 1 else "bloqueada")
		var b := _cartao_item(a["icone"], a["nome"], a["preco"], a["desc"], estado)
		var tier := i
		b.pressed.connect(func(): _comprar_arma(tier))
		linha_armas.add_child(b)
	# equipamentos
	_loja.add_child(_titulo_secao("Equipamentos"))
	var linha_eq := HBoxContainer.new()
	linha_eq.add_theme_constant_override("separation", 10)
	_loja.add_child(linha_eq)
	for e in Loja.EQUIPAMENTOS:
		var estado := "disponivel"
		var desc: String = e["desc"]
		if e["id"] == "pocao":
			desc += "  (tem %d/%d)" % [Jogo.frascos, Jogo.frascos_max]
			if Jogo.frascos >= Jogo.frascos_max:
				estado = "comprada"
		elif Jogo.itens.has(e["id"]):
			estado = "comprada"
		var b := _cartao_item(e["icone"], e["nome"], e["preco"], desc, estado)
		var id: String = e["id"]
		b.pressed.connect(func(): _comprar_equip(id))
		linha_eq.add_child(b)
	if Jogo.modo == "historia":
		return
	# defesas
	_loja.add_child(_titulo_secao("Defesas especiais  ·  desbloqueie uma vez, depois construa pela barra (1-8)"))
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	_loja.add_child(grade)
	for d in Loja.DEFESAS:
		if d["desbloqueio"] == 0:
			continue
		var t: Dictionary = Construcao.TIPOS[d["id"]]
		var estado := "comprada" if Jogo.desbloqueios.has(d["id"]) else "disponivel"
		var b := _cartao_item("", d["nome"], d["desbloqueio"], "%s Construir custa %s." % [d["desc"], Jogo.texto_custo(d["custo"])], estado,
			Quadros.primeiro("res://construcoes/" + t["tira"], t["tam"]))
		var id: String = d["id"]
		b.pressed.connect(func(): _desbloquear(id))
		grade.add_child(b)


func _titulo_secao(t: String) -> Label:
	return Jogo.rotulo(t, 22, Jogo.COR_OURO, Jogo.FONTE_TITULO)


func _cartao_item(icone: String, nome: String, preco: int, desc: String, estado: String, tex: Texture2D = null) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(350, 96)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.icon = tex if tex else Loja.icone(icone)
	if tex == null:
		b.icon = _icone_escalado(b.icon, 3)
	else:
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 56)
	b.add_theme_font_size_override("font_size", 18)
	match estado:
		"comprada":
			b.text = "%s\nComprado" % nome
			b.disabled = true
		"bloqueada":
			b.text = "%s\nCompre a anterior" % nome
			b.disabled = true
		_:
			b.text = "%s\n%d de ouro" % [nome, preco]
			if Jogo.ouro < preco:
				b.modulate = Color(0.8, 0.7, 0.7)
	b.mouse_entered.connect(func(): _dica.text = "%s — %s" % [nome, desc])
	return b


func _comprar_arma(tier: int) -> void:
	var a: Dictionary = Loja.ARMAS[player.classe][tier]
	if Jogo.tier_arma != tier - 1:
		return
	if not Jogo.gastar_ouro(a["preco"]):
		_dica.text = "Ouro insuficiente para %s." % a["nome"]
		return
	Jogo.tier_arma = tier
	Jogo.compras_mudaram.emit()
	_dica.text = "Você equipou: %s!" % a["nome"]
	_atualizar()


func _comprar_equip(id: String) -> void:
	for e in Loja.EQUIPAMENTOS:
		if e["id"] != id:
			continue
		if id == "pocao" and Jogo.frascos >= Jogo.frascos_max:
			return
		if id != "pocao" and Jogo.itens.has(id):
			return
		if not Jogo.gastar_ouro(e["preco"]):
			_dica.text = "Ouro insuficiente para %s." % e["nome"]
			return
		if id == "pocao":
			Jogo.frascos += 1
		else:
			Jogo.itens[id] = true
		Jogo.compras_mudaram.emit()
		_dica.text = "Comprou: %s!" % e["nome"]
	_atualizar()


func _desbloquear(id: String) -> void:
	var d := Loja.defesa(id)
	if Jogo.desbloqueios.has(id):
		return
	if not Jogo.gastar_ouro(d["desbloqueio"]):
		_dica.text = "Ouro insuficiente para desbloquear %s." % d["nome"]
		return
	Jogo.desbloqueios[id] = true
	Jogo.compras_mudaram.emit()
	_dica.text = "%s desbloqueado! Construa pela barra de baixo." % d["nome"]
	_atualizar()


# ------------------------------------------------------------------ BESTIÁRIO
func _aba_bestiario() -> Control:
	var sc := ScrollContainer.new()
	sc.name = "Bestiário"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	sc.add_child(v)
	var intro := Jogo.rotulo("Os inimigos sobem 1 nível a cada 3 ondas (Ondas 1-3 = Nv 1, 4-6 = Nv 2, 7-9 = Nv 3...). " +
		"20% vêm um nível acima. Cada nível: +40% vida, +25% dano, +5% velocidade. " +
		"Elites (borda dourada, a partir da onda 5): vida ×2,2, dano ×1,4, ouro e XP ×3.", 16)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(1060, 0)
	v.add_child(intro)
	var arquivos := {"slime": "andar_baixo.png", "morcego": "voar.png", "golem": "andar_baixo.png",
		"espectro": "andar_baixo.png", "sapador": "andar_baixo.png", "slime_rei": "andar_baixo.png",
		"zumbi": "andar_baixo.png", "esqueleto": "andar_baixo.png", "sombra": "andar_baixo.png"}
	var desde := {"slime": 1, "morcego": 2, "golem": 3, "espectro": 4, "sapador": 3, "slime_rei": 5,
		"zumbi": 2, "esqueleto": 4, "sombra": 6}
	for tipo in ["slime", "morcego", "zumbi", "golem", "sapador", "espectro", "esqueleto", "sombra", "slime_rei"]:
		var d: Dictionary = Inimigo.dados_de(tipo)
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 16)
		v.add_child(linha)
		var area := Control.new()
		area.custom_minimum_size = Vector2(120, 110)
		linha.add_child(area)
		var s := AnimatedSprite2D.new()
		s.sprite_frames = Quadros.tira(d["pasta"].path_join(arquivos[tipo]), Vector2i(64, 64), d["fps"], true)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2(2, 2) * (0.75 if tipo == "slime_rei" else 1.0)
		s.position = Vector2(60, 50)
		s.play("default")
		area.add_child(s)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(info)
		info.add_child(Jogo.rotulo("%s   (aparece a partir da onda %d%s)" % [d["nome"], desde[tipo], " — chefe a cada 5 ondas" if tipo == "slime_rei" else ""], 22, Jogo.COR_OURO, Jogo.FONTE_TITULO))
		var hab := Jogo.rotulo(d["habilidade"], 16)
		hab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hab.custom_minimum_size = Vector2(900, 0)
		info.add_child(hab)
		# tabela de níveis (exemplo)
		var g := GridContainer.new()
		g.columns = 6
		g.add_theme_constant_override("h_separation", 26)
		info.add_child(g)
		for cab in ["", "Nv 1", "Nv 2", "Nv 3", "Nv 4", "Nv 5"]:
			var l := Jogo.rotulo(cab, 15, Inimigo.cor_nivel(int(cab.substr(3))) if cab != "" else Jogo.COR_LINHO, Jogo.FONTE_BOTAO)
			g.add_child(l)
		g.add_child(Jogo.rotulo("Vida", 15, Jogo.COR_LINHO, Jogo.FONTE_BOTAO))
		for nv in range(1, 6):
			g.add_child(Jogo.rotulo(str(int(round(d["vida"] * Inimigo.mult_vida(nv)))), 15))
		g.add_child(Jogo.rotulo("Dano", 15, Jogo.COR_LINHO, Jogo.FONTE_BOTAO))
		for nv in range(1, 6):
			g.add_child(Jogo.rotulo("%.0f" % (d["dano"] * Inimigo.mult_dano(nv)), 15))
	return sc


func _aba_controles() -> Control:
	var v := VBoxContainer.new()
	v.name = "Controles"
	v.add_theme_constant_override("separation", 6)
	var linhas := [
		["WASD / setas", "Andar"],
		["Clique esquerdo / ENTER / J", "Atacar (o clique mira onde está o mouse)"],
		["Clique direito / R / K", "Especial (Giro ou Nova de Gelo)"],
		["SHIFT", "Rolar (esquiva com invencibilidade, gasta fôlego)"],
		["E", "Interagir / minerar (o mago segura E para extrair com magia)"],
		["F", "Beber um Frasco Rubro (cura e para o sangramento)"],
		["1 a 8 ou clique na barra de baixo", "Escolher uma defesa para construir; clique no chão para colocar"],
		["9", "Reparar o castelo"],
		["ESPAÇO", "Começar a próxima onda sem esperar"],
		["TAB", "Abrir/fechar este menu"],
	]
	for l in linhas:
		var h := HBoxContainer.new()
		var a := Jogo.rotulo(l[0], 19, Jogo.COR_OURO_CLARO, Jogo.FONTE_BOTAO)
		a.custom_minimum_size = Vector2(380, 0)
		h.add_child(a)
		h.add_child(Jogo.rotulo(l[1], 19))
		v.add_child(h)
	return v



# ------------------------------------------------------------------ CRAFT (Forja do cavaleiro / Grimório do mago)
func _aba_craft() -> Control:
	var sc := ScrollContainer.new()
	sc.name = "Forja" if Jogo.classe == "cavaleiro" else "Grimório"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_craft = VBoxContainer.new()
	_craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft.add_theme_constant_override("separation", 10)
	sc.add_child(_craft)
	return sc


func _montar_craft() -> void:
	for c in _craft.get_children():
		c.queue_free()
	var dados := Receitas.lista(player.classe)
	_craft.add_child(_titulo_secao(dados["titulo"]))
	var txt := "Minere com E perto de árvores, rochas, veios, cristais e ervas. " + \
		("O cavaleiro rende mais madeira, pedra e ferro." if player.classe == "cavaleiro" else "O mago (segurando E) rende mais cristal e erva.")
	var l := Jogo.rotulo(txt, 16, Color(0.85, 0.8, 0.72))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1060, 0)
	_craft.add_child(l)
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	_craft.add_child(grade)
	for item in dados["itens"]:
		var est := Receitas.estado(item)
		var estado_cartao := "comprada" if est == "feito" else ("bloqueada" if est == "bloqueado" else "disponivel")
		var b := _cartao_item(item["icone"], item["nome"], 0, item["desc"] + "  Custo: " + Jogo.texto_custo(item["custo"]), estado_cartao)
		if estado_cartao == "disponivel":
			b.text = "%s\n%s" % [item["nome"], Jogo.texto_custo(item["custo"])]
			b.add_theme_font_size_override("font_size", 16)
			b.modulate = Color.WHITE if Jogo.tem_recursos(item["custo"]) else Color(0.75, 0.65, 0.65)
		elif estado_cartao == "comprada":
			b.text = "%s\nFeito" % item["nome"]
		var it: Dictionary = item
		b.pressed.connect(func():
			if Receitas.craftar(it):
				_dica.text = "Você criou: %s!" % it["nome"]
				_atualizar()
			else:
				_dica.text = "Falta material para %s (%s)." % [it["nome"], Jogo.texto_custo(it["custo"])])
		grade.add_child(b)
