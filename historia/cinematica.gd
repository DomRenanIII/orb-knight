extends Control
## Cinemática em quadros (prólogo e finais): pintura em pixel art com zoom lento (efeito Ken Burns),
## partículas de brasa e texto que aparece letra por letra.
## E / ESPAÇO / clique: avança  ·  ESC: pula tudo.

var _quadros: Array = []
var _i := -1
var _linha := 0
var _img: TextureRect
var _img2: TextureRect
var _texto: Label
var _dica: Label
var _preto: ColorRect
var _digitando := false
var _tw_texto: Tween
var _saindo := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_quadros = Roteiro.CINEMATICAS.get(Jogo.cinematica, [])
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_img = _nova_imagem()
	_img2 = _nova_imagem()
	# brasas subindo
	var p := CPUParticles2D.new()
	p.position = Vector2(640, 760)
	p.amount = 60
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(700, 10)
	p.direction = Vector2(0.15, -1)
	p.spread = 20.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 80.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = Color(1.0, 0.45, 0.25, 0.8)
	add_child(p)
	# faixas de cinema
	for topo in [true, false]:
		var f := ColorRect.new()
		f.color = Color.BLACK
		f.size = Vector2(1280, 70)
		f.position = Vector2(0, 0 if topo else 650)
		add_child(f)
	var degrade := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill_from = Vector2(0.5, 0)
	gt.fill_to = Vector2(0.5, 1)
	var gr := Gradient.new()
	gr.set_color(0, Color(0, 0, 0, 0))
	gr.set_color(1, Color(0, 0, 0, 0.92))
	gt.gradient = gr
	degrade.texture = gt
	degrade.position = Vector2(0, 420)
	degrade.size = Vector2(1280, 300)
	degrade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	degrade.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(degrade)
	_texto = Jogo.rotulo("", 30, Jogo.COR_LINHO, Jogo.FONTE_TEXTO)
	_texto.position = Vector2(140, 500)
	_texto.size = Vector2(1000, 140)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_texto.add_theme_constant_override("shadow_offset_x", 2)
	_texto.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_texto)
	_dica = Jogo.rotulo("E / clique: continuar    ESC: pular", 16, Color(0.7, 0.62, 0.55), Jogo.FONTE_TEXTO)
	_dica.position = Vector2(950, 672)
	_dica.modulate.a = 0.0
	add_child(_dica)
	_preto = ColorRect.new()
	_preto.color = Color.BLACK
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preto)
	create_tween().tween_property(_preto, "color:a", 0.0, 1.2)
	create_tween().tween_property(_dica, "modulate:a", 0.8, 1.0).set_delay(2.0)
	_proximo_quadro()


func _nova_imagem() -> TextureRect:
	var t := TextureRect.new()
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.size = Vector2(1280, 720)
	t.pivot_offset = Vector2(640, 360)
	t.modulate.a = 0.0
	add_child(t)
	return t


func _proximo_quadro() -> void:
	_i += 1
	_linha = 0
	if _i >= _quadros.size():
		_sair()
		return
	var q: Dictionary = _quadros[_i]
	# troca cruzada entre as duas imagens
	var velha := _img
	_img = _img2
	_img2 = velha
	_img.texture = load("res://historia/arte/cinematica/" + q["img"])
	_img.scale = Vector2.ONE * 1.02
	_img.position = Vector2.ZERO
	move_child(_img, 1)
	var dir := Vector2(-18 if _i % 2 == 0 else 18, -8)
	var tw := create_tween().set_parallel()
	tw.tween_property(_img, "modulate:a", 1.0, 1.4)
	tw.tween_property(velha, "modulate:a", 0.0, 1.4)
	var kb := create_tween().set_parallel()
	kb.tween_property(_img, "scale", Vector2.ONE * 1.14, 16.0).set_trans(Tween.TRANS_SINE)
	kb.tween_property(_img, "position", dir, 16.0).set_trans(Tween.TRANS_SINE)
	_mostrar_linha()


func _mostrar_linha() -> void:
	var linhas: Array = _quadros[_i]["texto"]
	var t: String = linhas[_linha]
	_texto.text = t
	_texto.add_theme_font_override("font", Jogo.FONTE_TITULO if t.begins_with("FIM") else Jogo.FONTE_TEXTO)
	_texto.add_theme_font_size_override("font_size", 44 if t.begins_with("FIM") else 30)
	_texto.visible_ratio = 0.0
	_digitando = true
	if _tw_texto:
		_tw_texto.kill()
	_tw_texto = create_tween()
	_tw_texto.tween_property(_texto, "visible_ratio", 1.0, maxf(0.6, t.length() * 0.032))
	_tw_texto.tween_callback(func(): _digitando = false)


func _avancar() -> void:
	if _saindo:
		return
	if _digitando:
		_tw_texto.kill()
		_texto.visible_ratio = 1.0
		_digitando = false
		return
	_linha += 1
	if _linha >= _quadros[_i]["texto"].size():
		_proximo_quadro()
	else:
		_mostrar_linha()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		_sair()
	elif e.is_action_pressed("interagir") or e.is_action_pressed("ui_accept") \
			or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		_avancar()


func _sair() -> void:
	if _saindo:
		return
	_saindo = true
	var tw := create_tween()
	tw.tween_property(_preto, "color:a", 1.0, 1.2)
	tw.tween_callback(func(): get_tree().change_scene_to_file(Jogo.cena_depois))
