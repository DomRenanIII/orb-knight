class_name Fortalecer
extends CanvasLayer
## FORTALECER (no altar, como subir de nível numa fogueira de Dark Souls):
## gaste Essência para subir Vigor, Fôlego, Força, Arcano e Sorte. Cada nível de alma custa mais.
## Mostra a prévia do que muda antes de confirmar.

signal fechado

var _plano := {}
var _linhas := {}
var _lbl_topo: Label
var _lbl_prev: Label
var _btn_ok: Button


static func abrir(arvore: SceneTree) -> Fortalecer:
	var f := Fortalecer.new()
	arvore.current_scene.add_child(f)
	return f


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	for a in Equip.ATRIBUTOS:
		_plano[a] = 0
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.01, 0.02, 0.82)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var p := PanelContainer.new()
	p.position = Vector2(200, 90)
	p.size = Vector2(880, 540)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Jogo.rotulo("Fortalecer a Alma", 36, Jogo.COR_OURO, Jogo.FONTE_TITULO))
	_lbl_topo = Jogo.rotulo("", 18, Jogo.COR_OURO_CLARO, Jogo.FONTE_BOTAO)
	v.add_child(_lbl_topo)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	v.add_child(h)
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 10)
	h.add_child(g)
	for a in Equip.ATRIBUTOS:
		var info: Dictionary = Equip.ATRIBUTOS[a]
		var nome := Jogo.rotulo(info["nome"], 22, Jogo.COR_LINHO, Jogo.FONTE_TITULO)
		nome.custom_minimum_size = Vector2(120, 0)
		g.add_child(nome)
		var menos := Button.new()
		menos.text = " − "
		menos.focus_mode = Control.FOCUS_NONE
		var at: String = a
		menos.pressed.connect(func(): _mudar(at, -1))
		g.add_child(menos)
		var val := Jogo.rotulo("", 22, Color.WHITE, Jogo.FONTE_TITULO)
		val.custom_minimum_size = Vector2(70, 0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(val)
		var mais := Button.new()
		mais.text = " + "
		mais.focus_mode = Control.FOCUS_NONE
		mais.pressed.connect(func(): _mudar(at, 1))
		g.add_child(mais)
		g.add_child(Jogo.rotulo(info["desc"], 15, Color(0.75, 0.7, 0.66)))
		_linhas[a] = val
	_lbl_prev = Jogo.rotulo("", 17, Color(0.85, 0.82, 0.76))
	_lbl_prev.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_prev.custom_minimum_size = Vector2(820, 0)
	v.add_child(_lbl_prev)
	var bt := HBoxContainer.new()
	bt.add_theme_constant_override("separation", 12)
	v.add_child(bt)
	_btn_ok = Button.new()
	_btn_ok.text = "Confirmar"
	_btn_ok.custom_minimum_size = Vector2(240, 50)
	_btn_ok.pressed.connect(_confirmar)
	bt.add_child(_btn_ok)
	var sair := Button.new()
	sair.text = "Voltar"
	sair.custom_minimum_size = Vector2(200, 50)
	sair.pressed.connect(_fechar)
	bt.add_child(sair)
	_atualizar()


func _custo_total() -> int:
	var n := Equip.nivel_alma()
	var total := 0
	var extra := 0
	for a in _plano:
		extra += _plano[a]
	for k in extra:
		total += Equip.custo_nivel(n + k)
	return total


func _mudar(a: String, d: int) -> void:
	if d > 0:
		var n := Equip.nivel_alma()
		var extra := 0
		for k in _plano:
			extra += _plano[k]
		if _custo_total() + Equip.custo_nivel(n + extra) > Jogo.ouro:
			Jogo.avisar("Essência insuficiente", 1.0)
			return
	_plano[a] = maxi(0, _plano[a] + d)
	_atualizar()


func _atualizar() -> void:
	var extra := 0
	for a in _plano:
		extra += _plano[a]
		var base := int(Jogo.atributos.get(a, 0))
		_linhas[a].text = str(base + _plano[a])
		_linhas[a].modulate = Color(0.5, 1.0, 0.5) if _plano[a] > 0 else Color.WHITE
	var n := Equip.nivel_alma()
	_lbl_topo.text = "%s: %d    ·    Nível de Alma %d → %d    ·    Próximo nível custa %d    ·    Total: %d" % [
		Jogo.nome_moeda(), Jogo.ouro, n, n + extra, Equip.custo_nivel(n + extra), _custo_total()]
	# prévia
	var at_antes: Dictionary = Jogo.atributos.duplicate()
	var st_antes := Equip.stats_totais()
	for a in _plano:
		Jogo.atributos[a] = int(at_antes.get(a, 0)) + _plano[a]
	var st_dep := Equip.stats_totais()
	Jogo.atributos = at_antes
	var partes := []
	for k in Equip.STATS:
		if st_dep[k] != st_antes[k]:
			partes.append("%s %d → %d" % [Equip.NOME_STAT[k], st_antes[k], st_dep[k]])
	if _plano["folego"] > 0:
		partes.append("Fôlego +%d" % (_plano["folego"] * 8))
	_lbl_prev.text = "Prévia: " + ("   ·   ".join(partes) if partes.size() else "nada mudou ainda.") + \
		"\nA Essência gasta aqui não volta. Se você morrer depois, só perde a que estiver carregando."
	_btn_ok.disabled = extra == 0


func _confirmar() -> void:
	var c := _custo_total()
	if c > Jogo.ouro:
		return
	Jogo.ouro -= c
	Jogo.ouro_mudou.emit(Jogo.ouro)
	for a in _plano:
		Jogo.atributos[a] = int(Jogo.atributos.get(a, 0)) + _plano[a]
		_plano[a] = 0
	var j = get_tree().get_first_node_in_group("player")
	if j:
		j.recalcular_mods()
		j.curar(j.vida_maxima, false)
	Jogo.compras_mudaram.emit()
	Jogo.avisar("A alma ficou mais forte", 1.6)
	_atualizar()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("cancelar"):
		get_viewport().set_input_as_handled()
		_fechar()


func _fechar() -> void:
	get_tree().paused = false
	fechado.emit()
	queue_free()
