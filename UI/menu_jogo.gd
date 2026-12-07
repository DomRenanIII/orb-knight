extends CanvasLayer
## Menu dentro do jogo (TAB). Pausa o jogo. Tudo funciona com o mouse.
##  - Habilidades: árvore no estilo God of War Ragnarök (abas, nós ligados, Maestria, nível mínimo)
##  - Equipamento: espaços, atributos e comparação no estilo God of War + Dark Souls
##  - Forja: craft — no modo História só perto de uma bancada (forja, alquimia, bancada de trabalho)
##  - Loja (modo Defesa), Bestiário e Controles

var player
var _painel: PanelContainer
var _abas: TabContainer
var _arvore_ui: ArvoreUI
var _equip_ui: EquipUI
var _loja: VBoxContainer
var _lbl_ouro: Label
var _dica: Label
var _lbl_recursos: Label
var _craft: VBoxContainer
var aberto := false
var estacao := ""   # bancada usada para abrir o menu ("" = nenhuma)


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var fundo := ColorRect.new()
	fundo.color = Color(0.015, 0.01, 0.015, 0.82)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_painel = PanelContainer.new()
	_painel.set_anchors_preset(Control.PRESET_CENTER)
	_painel.position = Vector2(-628, -352)
	_painel.size = Vector2(1256, 704)
	var est := Estilo.caixa(Color(0.045, 0.032, 0.04, 0.97), Estilo.OURO, 2, 12, 18)
	est.content_margin_left = 16
	est.content_margin_right = 16
	est.content_margin_top = 8
	est.content_margin_bottom = 8
	_painel.add_theme_stylebox_override("panel", est)
	add_child(_painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_painel.add_child(v)
	# cabeçalho: título, recursos e Essência
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 14)
	v.add_child(cab)
	var titulo := Jogo.rotulo("Orb of Fury", 30, Estilo.OURO_CLARO, Jogo.FONTE_TITULO)
	cab.add_child(titulo)
	_lbl_recursos = Jogo.rotulo("", 1)
	_recursos_box = HBoxContainer.new()
	_recursos_box.add_theme_constant_override("separation", 14)
	_recursos_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recursos_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cab.add_child(_recursos_box)
	_lbl_ouro = Jogo.rotulo("", 22, Estilo.OURO_CLARO, Jogo.FONTE_TITULO)
	cab.add_child(_lbl_ouro)
	var fechar := Button.new()
	fechar.text = "✕  Voltar (TAB)"
	fechar.focus_mode = Control.FOCUS_NONE
	Estilo.estilo_botao(fechar)
	fechar.pressed.connect(fechar_menu)
	cab.add_child(fechar)
	# abas grandes
	_barra_abas = HBoxContainer.new()
	_barra_abas.add_theme_constant_override("separation", 6)
	v.add_child(_barra_abas)
	var filete := ColorRect.new()
	filete.color = Color(Estilo.OURO, 0.4)
	filete.custom_minimum_size = Vector2(0, 1)
	v.add_child(filete)
	_abas = TabContainer.new()
	_abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_abas.focus_mode = Control.FOCUS_NONE
	_abas.tabs_visible = false
	_abas.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	v.add_child(_abas)
	_arvore_ui = ArvoreUI.new()
	_arvore_ui.name = "Habilidades"
	_arvore_ui.mudou.connect(_atualizar)
	_abas.add_child(_arvore_ui)
	_equip_ui = EquipUI.new()
	_equip_ui.name = "Equipamento"
	_equip_ui.mudou.connect(_atualizar)
	_abas.add_child(_equip_ui)
	_abas.add_child(_aba_craft())
	if Jogo.modo == "defesa":
		_abas.add_child(_aba_loja())
	_abas.add_child(_aba_bestiario())
	_abas.add_child(_aba_controles())
	_abas.tab_changed.connect(func(_i): _montar_abas())
	_montar_abas()
	var rod := Estilo.painel(Color(0.03, 0.02, 0.025, 0.9))
	var est_rod: StyleBoxFlat = rod.get_theme_stylebox("panel")
	est_rod.content_margin_top = 2
	est_rod.content_margin_bottom = 2
	est_rod.content_margin_left = 10
	v.add_child(rod)
	_dica = Estilo.texto("", 15, Estilo.TEXTO, 1180)
	_dica.custom_minimum_size = Vector2(1180, 22)
	rod.add_child(_dica)
	Jogo.ouro_mudou.connect(func(_o):
		if aberto: _atualizar_topo())
	Jogo.recursos_mudaram.connect(func():
		if aberto: _atualizar_topo())


const ICONES_ABA := {"Habilidades": "lamina1", "Equipamento": "couraca", "Forja e Craft": "picareta", "Loja": "espada1",
	"Bestiário": "st_maldicao", "Controles": "recarga"}
var _barra_abas: HBoxContainer
var _recursos_box: HBoxContainer


func _montar_abas() -> void:
	for c in _barra_abas.get_children():
		c.queue_free()
	for i in _abas.get_tab_count():
		var nome := _abas.get_tab_title(i)
		var b := Button.new()
		b.text = " " + nome
		var ic := Loja.icone(ICONES_ABA.get(nome, "recarga"))
		b.icon = _icone_escalado(ic, 2) if ic else null
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Estilo.estilo_aba(b, i == _abas.current_tab)
		var idx := i
		b.pressed.connect(func(): _abas.current_tab = idx)
		_barra_abas.add_child(b)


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
	_montar_abas()
	_arvore_ui.player = player
	_equip_ui.player = player
	_atualizar()
	_painel.scale = Vector2(0.95, 0.95)
	_painel.pivot_offset = _painel.size / 2.0
	var tw := create_tween()
	tw.tween_property(_painel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Aberto por uma bancada do mundo: vai direto para a aba de craft daquela bancada
func abrir_estacao(id: String) -> void:
	estacao = id
	abrir(2)


func fechar_menu() -> void:
	aberto = false
	visible = false
	estacao = ""
	get_tree().paused = false


func _atualizar_topo() -> void:
	_lbl_ouro.text = "%s  %d" % [Jogo.nome_moeda(), Jogo.ouro]
	for c in _recursos_box.get_children():
		c.queue_free()
	for r in ["madeira", "pedra", "ferro", "cristal", "erva", "frasco"]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		var ic := TextureRect.new()
		ic.texture = _icone_escalado(Loja.icone(r), 2)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h.add_child(ic)
		var txt := ("%d/%d" % [Jogo.frascos, Jogo.frascos_max]) if r == "frasco" else str(Jogo.recursos[r])
		var l := Jogo.rotulo(txt, 18, Estilo.TEXTO, Jogo.FONTE_BOTAO)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		_recursos_box.add_child(h)


func _atualizar() -> void:
	if player == null:
		return
	_atualizar_topo()
	_arvore_ui.atualizar()
	_equip_ui.atualizar()
	_montar_craft()
	if _loja:
		_montar_loja()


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

# ------------------------------------------------------------------ CRAFT (nas bancadas)
func _aba_craft() -> Control:
	var sc := ScrollContainer.new()
	sc.name = "Forja e Craft"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_craft = VBoxContainer.new()
	_craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft.add_theme_constant_override("separation", 10)
	sc.add_child(_craft)
	return sc


func _montar_craft() -> void:
	for c in _craft.get_children():
		c.queue_free()
	var livre := Jogo.modo == "defesa"
	if estacao == "" and not livre:
		_craft.add_child(_titulo_secao("Você precisa de uma bancada"))
		var l := Jogo.rotulo("Para criar, vá até uma bancada e aperte E:\n" +
			"• FORJA (armas e armaduras): Doran, na Vila de Cinzas, e a forja do acampamento das Minas.\n" +
			"• MESA DE ALQUIMIA (frascos, cintos e anéis): ao lado do mercado da Vila e no acampamento do Bosque.\n" +
			"• BANCADA DE TRABALHO (ferramentas e couro): na Vila, no acampamento dos lenhadores e no das Minas.\n\n" +
			"Minere com E perto de árvores, rochas, veios de ferro, cristais e ervas. " +
			("O guerreiro rende mais madeira, pedra e ferro." if player.classe == "cavaleiro" else "O mago (segurando E) rende mais cristal e erva."),
			17, Color(0.85, 0.8, 0.72))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(1100, 0)
		_craft.add_child(l)
		return
	var estacoes := [estacao] if estacao != "" else Receitas.ESTACOES.keys()
	for est in estacoes:
		var info: Dictionary = Receitas.ESTACOES[est]
		_craft.add_child(Estilo.secao("%s  —  %s" % [info["nome"], info["desc"]], Estilo.OURO, 18))
		var grade := GridContainer.new()
		grade.columns = 3
		grade.add_theme_constant_override("h_separation", 10)
		grade.add_theme_constant_override("v_separation", 10)
		_craft.add_child(grade)
		for r in Receitas.da_estacao(est, player.classe):
			var st := Receitas.estado(r)
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(380, 76)
			var cor_r: Color = Equip.cor(r["item"]) if r.has("item") else Estilo.OURO
			for st_ in ["normal", "hover", "pressed", "disabled", "focus"]:
				var sb := Estilo.caixa(Color(0.08, 0.06, 0.06, 0.95) if st_ != "hover" else Color(cor_r, 0.18),
					Color(cor_r, 0.9 if st_ == "hover" else 0.55), 2, 8)
				b.add_theme_stylebox_override(st_, sb)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var tex: Texture2D = Equip.icone(r["item"]) if r.has("item") else Loja.icone(r["id"] if r["id"] != "frasco" else "frasco")
			b.icon = _icone_escalado(tex, 2) if tex else null
			b.add_theme_font_size_override("font_size", 15)
			if r.has("item"):
				b.add_theme_color_override("font_color", Equip.cor(r["item"]))
			match st:
				"feito":
					b.text = "%s\nJá feito" % r["nome"]
					b.disabled = true
				"bloqueado":
					b.text = "%s\nCrie a versão anterior" % r["nome"]
					b.disabled = true
				_:
					b.text = "%s\n%s" % [r["nome"], Jogo.texto_custo(r["custo"])]
					if not Jogo.tem_recursos(r["custo"]):
						b.modulate = Color(0.75, 0.65, 0.65)
			var rr: Dictionary = r
			b.mouse_entered.connect(func():
				var txt := Receitas.descricao(rr)
				if rr.has("item"):
					var it := Equip.item(rr["item"])
					var partes := []
					for k in it.get("stats", {}):
						partes.append("%s +%d" % [Equip.NOME_STAT[k], it["stats"][k]])
					txt = "%s (%s, %s): %s" % [it["nome"], Equip.RARIDADE[it["raridade"]][0], ", ".join(partes), txt]
				_dica.text = txt)
			b.pressed.connect(func():
				if Receitas.craftar(rr):
					_dica.text = "Você criou: %s! (veja na aba Equipamento)" % rr["nome"]
					_atualizar()
				else:
					_dica.text = "Falta material para %s (%s)." % [rr["nome"], Jogo.texto_custo(rr["custo"])])
			grade.add_child(b)


# ------------------------------------------------------------------ LOJA (modo Defesa)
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
		var base := "espada" if player.classe == "cavaleiro" else "cajado"
		var estado := "comprada" if Jogo.inventario.has(base + str(i)) else ("disponivel" if Jogo.inventario.has(base + str(i - 1)) else "bloqueada")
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
		elif Jogo.inventario.has({"amuleto": "amuleto_vida", "botas": "anel_vento"}.get(e["id"], "")):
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


func _titulo_secao(t: String) -> Control:
	return Estilo.secao(t, Estilo.OURO, 18)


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
	var base := "espada" if player.classe == "cavaleiro" else "cajado"
	if Jogo.inventario.has(base + str(tier)) or not Jogo.inventario.has(base + str(tier - 1)):
		return
	if not Jogo.gastar_ouro(a["preco"]):
		_dica.text = "Ouro insuficiente para %s." % a["nome"]
		return
	Equip.ganhar(base + str(tier), false)
	Equip.equipar("arma", base + str(tier))
	_dica.text = "Você equipou: %s!" % a["nome"]
	_atualizar()


func _comprar_equip(id: String) -> void:
	for e in Loja.EQUIPAMENTOS:
		if e["id"] != id:
			continue
		if id == "pocao" and Jogo.frascos >= Jogo.frascos_max:
			return
		var peca: String = {"amuleto": "amuleto_vida", "botas": "anel_vento"}.get(id, "")
		if id != "pocao" and Jogo.inventario.has(peca):
			return
		if not Jogo.gastar_ouro(e["preco"]):
			_dica.text = "Ouro insuficiente para %s." % e["nome"]
			return
		if id == "pocao":
			Jogo.frascos += 1
		else:
			Equip.ganhar(peca)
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
		["Q", "POSSESSÃO: com a barra de Fúria cheia, o Orb assume a forma sombria"],
		["1 a 8 ou clique na barra de baixo", "Escolher uma defesa para construir; clique no chão para colocar"],
		["9", "Reparar o castelo"],
		["ESPAÇO", "Começar a próxima onda sem esperar"],
		["TAB", "Abrir/fechar este menu"],
	]
	if ControlesToque.deve_aparecer():
		linhas = [
			["Analógico (lado esquerdo)", "Encoste o dedo na parte de baixo da esquerda e arraste para andar"],
			["ATACAR", "Toque para golpear; segure para emendar golpes. Tocar no chão ataca naquela direção"],
			["ESPECIAL", "Giro ou Nova de Gelo (o anel mostra a recarga)"],
			["ROLAR", "Esquiva com invencibilidade (gasta fôlego)"],
			["USAR", "Interagir / minerar (segure para continuar minerando)"],
			["CURA", "Beber um Frasco Rubro"],
			["FÚRIA", "Pulsa quando a barra enche: toque para a POSSESSÃO"],
			["Barra de baixo + toque no chão", "Escolher e colocar defesas (modo Defesa)"],
			["ONDA", "Começar a próxima onda sem esperar (modo Defesa)"],
			["Botão Menu (canto de cima)", "Abrir este menu; toque em Voltar para fechar"],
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
