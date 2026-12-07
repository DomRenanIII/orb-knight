class_name EquipUI
extends HBoxContainer
## Tela de EQUIPAMENTO no espírito de God of War Ragnarök + Dark Souls:
##  esquerda: espaços (arma, peitoral, braçadeiras, cinturão, amuleto, anéis)
##  meio: o Orb em pé, nível de alma e atributos de alma
##  direita: os 6 atributos de combate com barras e a comparação (+ verde / − vermelho) da peça
##           que está sob o mouse; embaixo, as peças que cabem no espaço escolhido.

signal mudou

const DESC_STAT := {
	"forca": "Força: aumenta o dano dos golpes (o principal do guerreiro).",
	"runico": "Rúnico: aumenta o dano das magias e do Especial (o principal do mago).",
	"defesa": "Defesa: diminui o dano que você recebe.",
	"vitalidade": "Vitalidade: +2 de vida máxima por ponto.",
	"sorte": "Sorte: mais críticos e mais Essência dos inimigos.",
	"recarga": "Recarga: o Especial volta mais rápido.",
}

var player
var _slot := "arma"
var _slots_box: VBoxContainer
var _preview: AnimatedSprite2D
var _lbl_alma: Label
var _stats_box: GridContainer
var _deriv: Label
var _lista: GridContainer
var _detalhe: Label
var _candidato := ""


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	# ---------------- espaços
	var col_slots := Estilo.painel()
	add_child(col_slots)
	var cs := VBoxContainer.new()
	col_slots.add_child(cs)
	cs.add_child(Estilo.secao("Equipado", Estilo.OURO, 15))
	_slots_box = VBoxContainer.new()
	_slots_box.custom_minimum_size = Vector2(270, 0)
	_slots_box.add_theme_constant_override("separation", 5)
	cs.add_child(_slots_box)
	# ---------------- personagem
	var meio_p := Estilo.painel()
	add_child(meio_p)
	var meio := VBoxContainer.new()
	meio.custom_minimum_size = Vector2(220, 0)
	meio.add_theme_constant_override("separation", 6)
	meio_p.add_child(meio)
	meio.add_child(Estilo.secao("Personagem", Estilo.OURO, 15))
	var palco := Panel.new()
	palco.custom_minimum_size = Vector2(210, 220)
	palco.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.02, 0.015, 0.02, 0.95), Color(Estilo.OURO, 0.4), 1, 8))
	meio.add_child(palco)
	_preview = AnimatedSprite2D.new()
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.scale = Vector2(3.4, 3.4)
	_preview.position = Vector2(105, 110)
	palco.add_child(_preview)
	_lbl_alma = Jogo.rotulo("", 15, Jogo.COR_LINHO, Jogo.FONTE_BOTAO)
	_lbl_alma.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_alma.custom_minimum_size = Vector2(210, 0)
	meio.add_child(_lbl_alma)
	# ---------------- atributos e peças
	var dir_p := Estilo.painel()
	dir_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(dir_p)
	var dir := VBoxContainer.new()
	dir.add_theme_constant_override("separation", 6)
	dir_p.add_child(dir)
	dir.add_child(Estilo.secao("Atributos de combate", Estilo.OURO, 15))
	_stats_box = GridContainer.new()
	_stats_box.columns = 4
	_stats_box.add_theme_constant_override("h_separation", 10)
	_stats_box.add_theme_constant_override("v_separation", 3)
	dir.add_child(_stats_box)
	_deriv = Jogo.rotulo("", 15, Color(0.85, 0.8, 0.74))
	_deriv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deriv.custom_minimum_size = Vector2(430, 0)
	dir.add_child(_deriv)
	dir.add_child(Estilo.secao("Peças (mouse compara · clique equipa)", Estilo.OURO, 14))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 150)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dir.add_child(sc)
	_lista = GridContainer.new()
	_lista.columns = 2
	_lista.add_theme_constant_override("h_separation", 8)
	_lista.add_theme_constant_override("v_separation", 6)
	sc.add_child(_lista)
	_detalhe = Jogo.rotulo("", 15, Color(0.85, 0.8, 0.72))
	_detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detalhe.custom_minimum_size = Vector2(430, 40)
	dir.add_child(_detalhe)


func atualizar() -> void:
	if player == null:
		return
	# espaços
	for c in _slots_box.get_children():
		c.queue_free()
	for s in Equip.SLOTS:
		var id: String = Jogo.equipado.get(s, "")
		var b := Button.new()
		b.custom_minimum_size = Vector2(270, 52)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.button_pressed = s == _slot
		b.expand_icon = false
		var tex := Equip.icone(id)
		b.icon = ArvoreUI._icone_grande(tex, 2) if tex else null
		b.text = "%s\n%s" % [Equip.NOME_SLOT[s], Equip.item(id).get("nome", "— vazio —")]
		b.add_theme_font_size_override("font_size", 15)
		var cor_s: Color = Equip.cor(id) if id != "" else Color(0.4, 0.38, 0.4)
		for st in ["normal", "hover", "pressed", "focus"]:
			var ativo: bool = s == _slot
			b.add_theme_stylebox_override(st, Estilo.caixa(Color(cor_s, 0.16) if (ativo or st == "hover") else Color(0.07, 0.05, 0.06, 0.95),
				cor_s if ativo else Color(cor_s, 0.5), 3 if ativo else 1, 8))
		b.add_theme_color_override("font_color", cor_s.lightened(0.15) if id != "" else Estilo.TEXTO_FRACO)
		b.add_theme_color_override("font_pressed_color", cor_s.lightened(0.3))
		b.add_theme_color_override("font_hover_color", cor_s.lightened(0.3))
		var slot: String = s
		b.pressed.connect(func():
			_slot = slot
			_candidato = ""
			atualizar())
		_slots_box.add_child(b)
	# personagem
	var pasta := "res://personagem/orb/%s_furia" % player.classe if player.possuido else Jogo.pasta_sprites()
	_preview.sprite_frames = Quadros.tira(pasta + "/idle.png", Vector2i(100, 100), 10.0, true)
	_preview.play("default")
	var at := Jogo.atributos
	_lbl_alma.text = "Nível %d   ·   Nível de Alma %d\nVigor %d · Fôlego %d · Força %d\nArcano %d · Sorte %d\n(Suba a alma descansando num altar: Fortalecer)" % [
		player.nivel, Equip.nivel_alma(), at["vigor"], at["folego"], at["forca"], at["arcano"], at["sorte"]]
	_montar_stats()
	# peças disponíveis
	for c in _lista.get_children():
		c.queue_free()
	var tem := false
	for id in Jogo.inventario:
		if not Equip.serve(id, _slot):
			continue
		tem = true
		var it := Equip.item(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(240, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		var tex := Equip.icone(id)
		b.icon = ArvoreUI._icone_grande(tex, 2) if tex else null
		var equipado: bool = Jogo.equipado.get(_slot, "") == id
		b.text = ("E  " if equipado else "") + it["nome"]
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", Equip.cor(id))
		var pid: String = id
		b.mouse_entered.connect(func():
			_candidato = pid
			_montar_stats())
		b.mouse_exited.connect(func():
			_candidato = ""
			_montar_stats())
		b.pressed.connect(func():
			Equip.equipar(_slot, pid)
			_candidato = ""
			mudou.emit()
			atualizar())
		_lista.add_child(b)
	if _slot != "arma" and Jogo.equipado.get(_slot, "") != "":
		var r := Button.new()
		r.text = "Remover peça"
		r.custom_minimum_size = Vector2(240, 44)
		r.focus_mode = Control.FOCUS_NONE
		r.pressed.connect(func():
			Equip.equipar(_slot, "")
			mudou.emit()
			atualizar())
		_lista.add_child(r)
	if not tem:
		_lista.add_child(Jogo.rotulo("Nenhuma peça. Encontre em baús, chefes, comerciantes ou na forja.", 15, Color(0.7, 0.66, 0.62)))


func _montar_stats() -> void:
	for c in _stats_box.get_children():
		c.queue_free()
	var atual := Equip.stats_totais()
	var teste := atual
	if _candidato != "":
		var eq: Dictionary = Jogo.equipado.duplicate()
		eq[_slot] = _candidato
		teste = Equip.stats_totais(eq)
	for k in Equip.STATS:
		var nome := Jogo.rotulo(Equip.NOME_STAT[k], 17, Equip.COR_STAT[k], Jogo.FONTE_BOTAO)
		nome.custom_minimum_size = Vector2(110, 0)
		nome.tooltip_text = DESC_STAT[k]
		nome.mouse_filter = Control.MOUSE_FILTER_PASS
		_stats_box.add_child(nome)
		var barra := Estilo.barra(atual[k] / 120.0, Equip.COR_STAT[k], 180, 12)
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_stats_box.add_child(barra)
		_stats_box.add_child(Jogo.rotulo(str(atual[k]), 18, Estilo.TEXTO, Jogo.FONTE_TITULO))
		var dif: int = teste[k] - atual[k]
		var d := Jogo.rotulo(("+%d" % dif) if dif > 0 else (str(dif) if dif < 0 else ""), 16,
			Color(0.45, 1.0, 0.45) if dif > 0 else Color(1.0, 0.4, 0.35), Jogo.FONTE_BOTAO)
		d.custom_minimum_size = Vector2(46, 0)
		_stats_box.add_child(d)
	var der := Equip.derivados(teste, player.classe)
	var eft := Equip.efeitos_totais()
	_deriv.text = "Vida máx. %d   ·   Fôlego %d   ·   Dano +%d   ·   Defesa %d%%   ·   Crítico %d%%   ·   Recarga %d%%   ·   Essência +%d%%" % [
		player.vida_maxima, int(player.estamina_max), der["dano"], int(der["reducao"] * 100), int((der["critico"] + 0.0) * 100),
		int(der["recarga"] * 100), int(der["essencia"] * 100)]
	if _candidato != "":
		var it := Equip.item(_candidato)
		var r: Array = Equip.RARIDADE[it["raridade"]]
		_detalhe.text = "%s  ·  %s\n%s" % [it["nome"], r[0], it["desc"]]
	else:
		var it2 := Equip.item(Jogo.equipado.get(_slot, ""))
		_detalhe.text = "" if it2.is_empty() else "%s  ·  %s\n%s" % [it2["nome"], Equip.RARIDADE[it2["raridade"]][0], it2["desc"]]
	if eft.has("roubo") and _candidato == "":
		_deriv.text += "   ·   Roubo de vida %d%%" % int(eft["roubo"] * 100)
