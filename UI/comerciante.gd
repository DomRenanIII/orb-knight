class_name Comerciante
extends CanvasLayer
## Loja de COMERCIANTE (estilo Dark Souls): lista de mercadorias à esquerda, detalhe e comparação
## com o que você está usando à direita, preço em Essência. Algumas coisas têm estoque limitado.

const MERCADORES := {
	"ysolde": {"nome": "Ysolde, a Mercadora de Cinzas", "fala": "Tudo aqui foi tirado de casas que não têm mais dono. Não pergunte.",
		"itens": [
			{"tipo": "recurso", "id": "madeira", "qtd": 5, "preco": 30},
			{"tipo": "recurso", "id": "pedra", "qtd": 5, "preco": 30},
			{"tipo": "recurso", "id": "erva", "qtd": 3, "preco": 40},
			{"tipo": "frasco", "preco": 50},
			{"tipo": "peca", "id": "gibao", "preco": 90, "estoque": 1},
			{"tipo": "peca", "id": "bracos_couro", "preco": 80, "estoque": 1},
			{"tipo": "peca", "id": "cinto_couro", "preco": 70, "estoque": 1},
			{"tipo": "peca", "id": "anel_ferro", "preco": 60, "estoque": 1},
			{"tipo": "fragmento", "preco": 300, "estoque": 1},
		]},
	"andarilho": {"nome": "O Andarilho de Mochila", "fala": "Ando entre as árvores dos enforcados há anos. Elas não me incomodam. Eu não as incomodo.",
		"itens": [
			{"tipo": "recurso", "id": "erva", "qtd": 5, "preco": 45},
			{"tipo": "recurso", "id": "cristal", "qtd": 2, "preco": 70},
			{"tipo": "peca", "id": "anel_sorte", "preco": 220, "estoque": 1},
			{"tipo": "peca", "id": "anel_vento", "preco": 240, "estoque": 1},
			{"tipo": "peca", "id": "amuleto_vida", "preco": 260, "estoque": 1},
			{"tipo": "peca", "id": "cinto_alquimista", "preco": 200, "estoque": 1},
			{"tipo": "fragmento", "preco": 500, "estoque": 1},
		]},
	"gaspar": {"nome": "Gaspar, o Mineiro Teimoso", "fala": "As minas choram, é verdade. Mas ferro é ferro, e Essência é Essência.",
		"itens": [
			{"tipo": "recurso", "id": "ferro", "qtd": 5, "preco": 60},
			{"tipo": "recurso", "id": "cristal", "qtd": 5, "preco": 120},
			{"tipo": "peca", "id": "bracos_ferro", "preco": 260, "estoque": 1},
			{"tipo": "peca", "id": "cota_malha", "preco": 520, "estoque": 1},
			{"tipo": "peca", "id": "anel_vigia", "preco": 480, "estoque": 1},
			{"tipo": "frasco", "preco": 70},
			{"tipo": "fragmento", "preco": 700, "estoque": 1},
		]},
	"penitente": {"nome": "O Penitente da Catedral", "fala": "Eu servi ao Bispo. Agora vendo as coisas dele para pagar a minha dívida com os mortos.",
		"itens": [
			{"tipo": "peca", "id": "veste_penitente", "preco": 1200, "estoque": 1},
			{"tipo": "peca", "id": "bracos_furia", "preco": 900, "estoque": 1},
			{"tipo": "peca", "id": "anel_rapidez", "preco": 500, "estoque": 1},
			{"tipo": "peca", "id": "anel_brasa", "preco": 700, "estoque": 1},
			{"tipo": "peca", "id": "cinto_guerra", "preco": 650, "estoque": 1},
			{"tipo": "frasco", "preco": 80},
		]},
}

var id := ""
var _lista: VBoxContainer
var _det: Label
var _comp: Label
var _btn: Button
var _lbl_ess: Label
var _sel := -1


static func abrir(arvore: SceneTree, mercador: String) -> void:
	var c := Comerciante.new()
	c.id = mercador
	arvore.current_scene.add_child(c)


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var m: Dictionary = MERCADORES[id]
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.01, 0.02, 0.8)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(110, 70)
	p.size = Vector2(1060, 580)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var cab := HBoxContainer.new()
	v.add_child(cab)
	var retrato := TextureRect.new()
	retrato.texture = load("res://historia/arte/npcs/%s.png" % id)
	retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var at := AtlasTexture.new()
	at.atlas = retrato.texture
	at.region = Rect2(0, 0, 64, 64)
	retrato.texture = at
	retrato.custom_minimum_size = Vector2(96, 96)
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cab.add_child(retrato)
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(cv)
	cv.add_child(Jogo.rotulo(m["nome"], 30, Jogo.COR_OURO, Jogo.FONTE_TITULO))
	var fala := Jogo.rotulo("\"" + m["fala"] + "\"", 16, Color(0.82, 0.76, 0.7))
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.custom_minimum_size = Vector2(760, 0)
	cv.add_child(fala)
	_lbl_ess = Jogo.rotulo("", 22, Jogo.COR_OURO_CLARO, Jogo.FONTE_TITULO)
	cab.add_child(_lbl_ess)
	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 14)
	v.add_child(corpo)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(520, 380)
	corpo.add_child(sc)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 4)
	sc.add_child(_lista)
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir.add_theme_constant_override("separation", 8)
	corpo.add_child(dir)
	_det = Jogo.rotulo("", 18)
	_det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_det.custom_minimum_size = Vector2(480, 120)
	dir.add_child(_det)
	_comp = Jogo.rotulo("", 16, Color(0.82, 0.8, 0.75))
	_comp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comp.custom_minimum_size = Vector2(480, 120)
	dir.add_child(_comp)
	_btn = Button.new()
	_btn.text = "Comprar"
	_btn.custom_minimum_size = Vector2(0, 52)
	_btn.pressed.connect(_comprar)
	dir.add_child(_btn)
	var sair := Button.new()
	sair.text = "Sair (ESC)"
	sair.pressed.connect(_fechar)
	dir.add_child(sair)
	_montar()


func _estoque(i: int) -> int:
	var it: Dictionary = MERCADORES[id]["itens"][i]
	if not it.has("estoque"):
		return 999
	return it["estoque"] - int(Jogo.historia.get("comprou_%s_%d" % [id, i], 0))


func _nome(it: Dictionary) -> String:
	match it["tipo"]:
		"recurso":
			return "%d × %s" % [it["qtd"], it["id"].capitalize()]
		"frasco":
			return "Recarga de Frasco Rubro"
		"fragmento":
			return "Fragmento de Frasco (+1 Frasco)"
		"peca":
			return Equip.item(it["id"])["nome"]
	return "?"


func _montar() -> void:
	_lbl_ess.text = "%s: %d" % [Jogo.nome_moeda(), Jogo.ouro]
	for c in _lista.get_children():
		c.queue_free()
	var itens: Array = MERCADORES[id]["itens"]
	for i in itens.size():
		var it: Dictionary = itens[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(500, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = i == _sel
		var est := _estoque(i)
		var txt := "%s   —   %d" % [_nome(it), it["preco"]]
		if est <= 0:
			txt += "   (esgotado)"
			b.disabled = true
		elif est < 999:
			txt += "   (resta %d)" % est
		b.text = txt
		b.add_theme_font_size_override("font_size", 16)
		if it["tipo"] == "peca":
			b.add_theme_color_override("font_color", Equip.cor(it["id"]))
			var tex := Equip.icone(it["id"])
			if tex:
				b.icon = ArvoreUI._icone_grande(tex, 1)
		if Jogo.ouro < it["preco"]:
			b.modulate = Color(0.8, 0.7, 0.7)
		var idx := i
		b.pressed.connect(func():
			_sel = idx
			_montar())
		b.mouse_entered.connect(func(): _detalhar(idx))
		_lista.add_child(b)
	if _sel >= 0:
		_detalhar(_sel)
	else:
		_det.text = "Escolha algo na lista."
		_comp.text = ""
		_btn.disabled = true


func _detalhar(i: int) -> void:
	var it: Dictionary = MERCADORES[id]["itens"][i]
	_btn.disabled = _sel != i or Jogo.ouro < it["preco"] or _estoque(i) <= 0
	_comp.text = ""
	match it["tipo"]:
		"peca":
			var p := Equip.item(it["id"])
			var linhas := []
			for k in p.get("stats", {}):
				linhas.append("%s +%d" % [Equip.NOME_STAT[k], p["stats"][k]])
			_det.text = "%s  ·  %s\n%s\n%s" % [p["nome"], Equip.RARIDADE[p["raridade"]][0], "   ".join(linhas), p["desc"]]
			# comparação com o que está equipado no mesmo espaço
			var slot: String = p["slot"] if p["slot"] != "anel" else "anel1"
			var eq: Dictionary = Jogo.equipado.duplicate()
			var antes := Equip.stats_totais()
			eq[slot] = it["id"]
			var depois := Equip.stats_totais(eq)
			var comp := []
			for k in Equip.STATS:
				var d: int = depois[k] - antes[k]
				if d != 0:
					comp.append("%s %s%d" % [Equip.NOME_STAT[k], "+" if d > 0 else "", d])
			var atual: String = Equip.item(Jogo.equipado.get(slot, "")).get("nome", "nada")
			_comp.text = "Comparado com %s:\n%s%s" % [atual, "   ".join(comp) if comp.size() else "sem diferença",
				"\n(você já tem esta peça)" if Jogo.inventario.has(it["id"]) else ""]
		"recurso":
			_det.text = "%s\nMaterial para a forja, a alquimia e a bancada." % _nome(it)
		"frasco":
			_det.text = "Recarga de Frasco Rubro\nEnche 1 Frasco (você tem %d/%d)." % [Jogo.frascos, Jogo.frascos_max]
			if Jogo.frascos >= Jogo.frascos_max:
				_btn.disabled = true
		"fragmento":
			_det.text = "Fragmento de Frasco\nAumenta para sempre o número de Frascos Rubros (máximo 7)."
			if Jogo.frascos_max >= 7:
				_btn.disabled = true


func _comprar() -> void:
	if _sel < 0:
		return
	var it: Dictionary = MERCADORES[id]["itens"][_sel]
	if _estoque(_sel) <= 0 or not Jogo.gastar_ouro(it["preco"]):
		return
	match it["tipo"]:
		"recurso":
			Jogo.ganhar_recurso(it["id"], it["qtd"])
		"frasco":
			Jogo.frascos = mini(Jogo.frascos + 1, Jogo.frascos_max)
		"fragmento":
			Jogo.frascos_max = mini(Jogo.frascos_max + 1, 7)
			Jogo.frascos = Jogo.frascos_max
		"peca":
			Equip.ganhar(it["id"])
	if it.has("estoque"):
		var k := "comprou_%s_%d" % [id, _sel]
		Jogo.historia[k] = int(Jogo.historia.get(k, 0)) + 1
	Jogo.compras_mudaram.emit()
	Jogo.avisar("Comprado: " + _nome(it), 1.5)
	_montar()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("cancelar") or e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_fechar()


func _fechar() -> void:
	get_tree().paused = false
	var j = get_tree().get_first_node_in_group("player")
	if j and Jogo.modo == "historia":
		Jogo.salvar_historia(j)
	queue_free()
