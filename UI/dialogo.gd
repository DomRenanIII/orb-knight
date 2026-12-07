class_name Dialogo
extends CanvasLayer
## Caixa de diálogo com retrato animado, nome e texto que aparece letra por letra.
## E / clique / ENTER avança (ou completa a frase). Também mostra escolhas clicáveis.
##   await dialogo.falar(Roteiro.falas("maren_intro"))
##   var i = await dialogo.escolher(["Devorar", "Quebrar-se"])

signal _avancar
signal _escolheu(i: int)

var _caixa: PanelContainer
var _retrato: AnimatedSprite2D
var _area_retrato: Control
var _nome: Label
var _texto: RichTextLabel
var _dica: Label
var _escolhas: VBoxContainer
var _digitando := false
var _ativo := false


static func obter(arvore: SceneTree) -> Dialogo:
	return arvore.get_first_node_in_group("dialogo")


func _ready() -> void:
	add_to_group("dialogo")
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	_caixa = PanelContainer.new()
	_caixa.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caixa.position = Vector2(-560, -210)
	_caixa.size = Vector2(1120, 190)
	_caixa.visible = false
	add_child(_caixa)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	_caixa.add_child(h)
	_area_retrato = Control.new()
	_area_retrato.custom_minimum_size = Vector2(150, 150)
	h.add_child(_area_retrato)
	_retrato = AnimatedSprite2D.new()
	_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_retrato.position = Vector2(75, 70)
	_area_retrato.add_child(_retrato)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_nome = Jogo.rotulo("", 28, Jogo.COR_OURO, Jogo.FONTE_TITULO)
	v.add_child(_nome)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.fit_content = true
	_texto.scroll_active = false
	_texto.custom_minimum_size = Vector2(880, 100)
	_texto.add_theme_font_override("normal_font", Jogo.FONTE_TEXTO)
	_texto.add_theme_font_size_override("normal_font_size", 21)
	_texto.add_theme_color_override("default_color", Jogo.COR_LINHO)
	_texto.add_theme_constant_override("outline_size", 4)
	_texto.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02))
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_texto)
	_dica = Jogo.rotulo("E / clique para continuar", 14, Color(0.8, 0.75, 0.68), Jogo.FONTE_BOTAO)
	_dica.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(_dica)
	_escolhas = VBoxContainer.new()
	_escolhas.set_anchors_preset(Control.PRESET_CENTER)
	_escolhas.position = Vector2(-260, -60)
	_escolhas.size = Vector2(520, 100)
	_escolhas.add_theme_constant_override("separation", 12)
	_escolhas.visible = false
	add_child(_escolhas)


func _input(event: InputEvent) -> void:
	if not _ativo or _escolhas.visible:
		return
	var apertou: bool = event.is_action_pressed("interagir") or event.is_action_pressed("ui_accept") \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if apertou:
		get_viewport().set_input_as_handled()
		if _digitando:
			_digitando = false
			_texto.visible_ratio = 1.0
		else:
			_avancar.emit()


func falar(linhas: Array) -> void:
	if linhas.is_empty():
		return
	_ativo = true
	Jogo.em_dialogo = true
	_caixa.visible = true
	_caixa.modulate.a = 0.0
	create_tween().tween_property(_caixa, "modulate:a", 1.0, 0.2)
	for l in linhas:
		_mostrar(l[0], l[1])
		await _avancar
	_caixa.visible = false
	_ativo = false
	# deixa o "E" desta tecla não virar interação no mesmo quadro
	await get_tree().process_frame
	Jogo.em_dialogo = false


func _mostrar(quem: String, texto: String) -> void:
	var p: Dictionary = Roteiro.PERSONAGENS.get(quem, Roteiro.PERSONAGENS["narrador"])
	_nome.text = p["nome"]
	_nome.add_theme_color_override("font_color", p["cor"])
	if p["retrato"] != "":
		_area_retrato.visible = true
		_retrato.sprite_frames = Quadros.tira(p["retrato"], p["tam"], 8.0, true)
		_retrato.play("default")
		var esc := 2.2 if p["tam"].x <= 64 else 1.5
		_retrato.scale = Vector2(esc, esc)
	else:
		_area_retrato.visible = false
	_texto.text = texto
	_texto.visible_ratio = 0.0
	_digitando = true
	var dur := texto.length() * 0.022
	var tw := create_tween()
	tw.tween_property(_texto, "visible_ratio", 1.0, dur)
	tw.tween_callback(func(): _digitando = false)


func escolher(opcoes: Array) -> int:
	Jogo.em_dialogo = true
	_ativo = true
	for c in _escolhas.get_children():
		c.queue_free()
	for i in opcoes.size():
		var b := Button.new()
		b.text = opcoes[i]
		b.custom_minimum_size = Vector2(520, 60)
		b.add_theme_font_size_override("font_size", 24)
		var idx := i
		b.pressed.connect(func(): _escolheu.emit(idx))
		_escolhas.add_child(b)
	_escolhas.visible = true
	var r: int = await _escolheu
	_escolhas.visible = false
	_ativo = false
	Jogo.em_dialogo = false
	return r
