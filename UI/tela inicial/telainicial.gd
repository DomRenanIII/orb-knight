extends Control
## Tela inicial de ORB OF FURY — atmosfera sombria e épica (God of War / Dark Souls):
## o Orb na forma de Possessão (olhos negros com o centro amarelo) num penhasco, a espada envolta em energia roxa, um eclipse,
## ruínas colossais, tempestade com relâmpagos, cinzas caindo e brasas subindo.
## Como em Dark Souls: primeiro "Pressione qualquer tecla", depois o menu aparece.

const ESC := 4.0          # arte 320x180 ampliada 4x = 1280x720
const P := "res://UI/arte/fury/"
const POS_HEROI := Vector2(944, 560)

const SHADER_TITULO := """
shader_type canvas_item;
// letras de metal antigo: ouro em cima, bronze queimado embaixo, com um brilho que passa
varying vec2 pos;
uniform float altura = 120.0;
void vertex() { pos = VERTEX; }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float u = clamp(pos.y / altura, 0.0, 1.0);
	vec3 metal = mix(vec3(1.0, 0.88, 0.58), vec3(0.62, 0.30, 0.14), smoothstep(0.25, 0.95, u));
	float faixa = smoothstep(0.06, 0.0, abs(fract(pos.x / 900.0 - TIME * 0.12) - 0.5) - 0.44);
	metal += vec3(0.5, 0.42, 0.3) * faixa;
	COLOR = vec4(mix(c.rgb, metal, step(0.5, c.r + c.g + c.b) * 0.92), c.a);
}
"""

const SHADER_VINHETA := """
shader_type canvas_item;
uniform float forca = 0.85;
void fragment() {
	vec2 d = UV - vec2(0.5);
	d.x *= 1.6;
	float v = smoothstep(0.35, 1.05, length(d));
	COLOR = vec4(0.0, 0.0, 0.0, v * forca);
}
"""

var _cena: Control            # tudo que é cenário (para dar zoom/parallax junto)
var _rolagem: Array = []
var _eclipse: TextureRect
var _heroi: AnimatedSprite2D
var _aura: TextureRect
var _olhos: Array = []
var _flash: ColorRect
var _raio: Line2D
var _titulo: Label
var _sub: Label
var _aperte: Label
var _menu: VBoxContainer
var _marcador: Label
var _popup: PanelContainer
var _t := 0.0
var _t_raio := 4.0
var _no_menu := false
var _saindo := false
var _camadas_parallax: Array = []  # [no, força]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	get_tree().paused = false
	Jogo.em_dialogo = false
	RenderingServer.set_default_clear_color(Color(0.02, 0.01, 0.02))
	_cena = Control.new()
	_cena.size = Vector2(1280, 720)
	_cena.pivot_offset = Vector2(900, 420)
	_cena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cena)

	_camada(P + "ceu.png", 0.0)
	_rolante(P + "nuvens1.png", -5.0, 0.0, 0.004)
	_eclipse = TextureRect.new()
	_eclipse.texture = load(P + "eclipse.png")
	_eclipse.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_eclipse.scale = Vector2.ONE * ESC
	_eclipse.pivot_offset = Vector2(60, 60)
	_eclipse.position = Vector2(230 * ESC - 60, 62 * ESC - 60)
	_eclipse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cena.add_child(_eclipse)
	_camadas_parallax.append([_eclipse, 0.006])
	_rolante(P + "nuvens2.png", -14.0, 120.0, 0.01)
	_camada(P + "ruinas.png", 0.014)
	_relampago()
	_rolante(P + "nuvens2.png", -26.0, 430.0, 0.02, Color(0.55, 0.3, 0.4, 0.5)) # névoa baixa
	_camada(P + "penhasco.png", 0.024)
	_criar_heroi()
	_particulas()
	_vinheta()

	_titulo = Jogo.rotulo("ORB OF FURY", 104, Color.WHITE, Jogo.FONTE_TITULO)
	var sh := Shader.new()
	sh.code = SHADER_TITULO
	var mt := ShaderMaterial.new()
	mt.shader = sh
	_titulo.material = mt
	_titulo.add_theme_constant_override("outline_size", 14)
	_titulo.add_theme_color_override("font_outline_color", Color(0.08, 0.01, 0.03))
	_titulo.add_theme_color_override("font_shadow_color", Color(0.55, 0.12, 0.9, 0.45))
	_titulo.add_theme_constant_override("shadow_offset_y", 0)
	_titulo.add_theme_constant_override("shadow_outline_size", 30)
	_titulo.position = Vector2(64, 60)
	add_child(_titulo)
	_sub = Jogo.rotulo("O  ÚLTIMO  FRAGMENTO", 24, Color(0.78, 0.22, 0.24), Jogo.FONTE_BOTAO)
	_sub.position = Vector2(76, 186)
	add_child(_sub)
	var linha := ColorRect.new()
	linha.color = Color(0.55, 0.16, 0.2, 0.8)
	linha.size = Vector2(430, 2)
	linha.position = Vector2(76, 222)
	_sub.add_child(linha)
	linha.position = Vector2(0, 36)

	_aperte = Jogo.rotulo("Pressione qualquer tecla", 26, Color(0.86, 0.8, 0.72), Jogo.FONTE_BOTAO)
	_aperte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aperte.position = Vector2(0, 600)
	_aperte.size = Vector2(1280, 40)
	add_child(_aperte)

	_menu = VBoxContainer.new()
	_menu.position = Vector2(92, 262)
	_menu.add_theme_constant_override("separation", 4)
	_menu.visible = false
	add_child(_menu)
	var itens := []
	if Jogo.tem_save():
		itens.append(["Continuar Jornada", _continuar])
	itens.append(["Nova Jornada", _nova_historia])
	itens.append(["Masmorra Infinita", _masmorra])
	itens.append(["Modo Defesa", _modo_defesa])
	itens.append(["Como jogar", _como_jogar])
	itens.append(["Créditos", _on_creditos_pressed])
	itens.append(["Sair", _on_sair_pressed])
	for item in itens:
		var b := Button.new()
		b.text = item[0]
		b.flat = true
		b.custom_minimum_size = Vector2(360, 46)
		b.add_theme_font_size_override("font_size", 27)
		b.add_theme_color_override("font_color", Color(0.62, 0.58, 0.56))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.84, 0.52))
		b.add_theme_color_override("font_focus_color", Color(1.0, 0.84, 0.52))
		b.add_theme_color_override("font_pressed_color", Color(0.85, 0.6, 1.0))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_ALL
		for st in ["focus", "hover", "pressed", "normal"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(item[1])
		b.mouse_entered.connect(func(): b.grab_focus())
		b.focus_entered.connect(_foco.bind(b))
		_menu.add_child(b)
	_marcador = Jogo.rotulo("◆", 18, Color(0.75, 0.45, 1.0), Jogo.FONTE_TEXTO)
	_marcador.visible = false
	add_child(_marcador)

	var rodape := Jogo.rotulo("DomRenanIII & taniaserraooficial01-dot", 14, Color(0.7, 0.62, 0.6, 0.6))
	rodape.position = Vector2(92, 690)
	add_child(rodape)

	_flash = ColorRect.new()
	_flash.color = Color(0.85, 0.8, 1.0, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	# entrada: sai do preto, câmera recua devagar, o título surge com um clarão
	var preto := ColorRect.new()
	preto.color = Color.BLACK
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preto)
	var tw := create_tween()
	tw.tween_property(preto, "color:a", 0.0, 2.2)
	tw.tween_callback(preto.queue_free)
	_cena.scale = Vector2.ONE * 1.12
	create_tween().tween_property(_cena, "scale", Vector2.ONE, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_titulo.modulate.a = 0.0
	_sub.modulate.a = 0.0
	_aperte.modulate.a = 0.0
	var tt := create_tween()
	tt.tween_interval(1.6)
	tt.tween_callback(func(): _relampejar(0.55))
	tt.tween_property(_titulo, "modulate:a", 1.0, 0.25)
	tt.tween_property(_sub, "modulate:a", 1.0, 1.2)
	tt.tween_property(_aperte, "modulate:a", 1.0, 0.8)


# ------------------------------------------------------------------ montagem do cenário
func _camada(caminho: String, parallax: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(caminho)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.scale = Vector2.ONE * ESC
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cena.add_child(t)
	if parallax > 0.0:
		_camadas_parallax.append([t, parallax])
	return t


func _rolante(caminho: String, vel: float, y: float, parallax: float, cor := Color.WHITE) -> void:
	var tex: Texture2D = load(caminho)
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.size = Vector2(tex.get_width() * 3, tex.get_height())
	t.scale = Vector2.ONE * ESC
	t.position = Vector2(0, y)
	t.modulate = cor
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cena.add_child(t)
	_rolagem.append([t, vel, tex.get_width() * ESC, y, parallax])


func _criar_heroi() -> void:
	# brilho roxo da lâmina (aditivo, pulsa)
	_aura = _brilho(Vector2(832, 368), 340.0, Color(0.6, 0.25, 1.0, 0.55))
	_camadas_parallax.append([_aura, 0.03])
	_heroi = AnimatedSprite2D.new()
	_heroi.sprite_frames = Quadros.tira(P + "heroi.png", Vector2i(128, 128), 8.0, true)
	_heroi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_heroi.scale = Vector2.ONE * ESC
	_heroi.offset = Vector2(0, -40)
	_heroi.position = POS_HEROI
	_heroi.play("default")
	_cena.add_child(_heroi)
	_camadas_parallax.append([_heroi, 0.03])
	for p in [Vector2(930, 446), Vector2(1010, 446)]:
		var o := _brilho(p, 70.0, Color(1.0, 0.75, 0.2, 0.8))
		_olhos.append(o)
		_camadas_parallax.append([o, 0.03])
	# faíscas roxas saindo da lâmina
	var f := CPUParticles2D.new()
	f.position = Vector2(832, 368)
	f.amount = 46
	f.lifetime = 1.6
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = Vector2(26, 110)
	f.direction = Vector2(0, -1)
	f.spread = 35.0
	f.gravity = Vector2(0, -40)
	f.initial_velocity_min = 20.0
	f.initial_velocity_max = 70.0
	f.scale_amount_min = 3.0
	f.scale_amount_max = 6.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 1.0, 1.0))
	g.add_point(0.35, Color(0.75, 0.4, 1.0, 0.9))
	g.set_color(g.get_point_count() - 1, Color(0.4, 0.1, 0.8, 0.0))
	f.color_ramp = g
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	f.material = m
	_cena.add_child(f)
	_camadas_parallax.append([f, 0.03])


func _brilho(centro: Vector2, tam: float, cor: Color) -> TextureRect:
	var t := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, cor)
	gr.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	gt.gradient = gr
	t.texture = gt
	t.size = Vector2(tam, tam)
	t.position = centro - Vector2(tam, tam) / 2.0
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	t.material = mat
	_cena.add_child(t)
	return t


func _relampago() -> void:
	_raio = Line2D.new()
	_raio.width = 5.0
	_raio.default_color = Color(0.9, 0.85, 1.0, 0.0)
	_raio.joint_mode = Line2D.LINE_JOINT_SHARP
	_cena.add_child(_raio)


func _particulas() -> void:
	# cinzas caindo
	var c := CPUParticles2D.new()
	c.position = Vector2(640, -20)
	c.amount = 90
	c.lifetime = 12.0
	c.preprocess = 12.0
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.emission_rect_extents = Vector2(760, 10)
	c.direction = Vector2(-0.4, 1)
	c.spread = 15.0
	c.gravity = Vector2(0, 6)
	c.initial_velocity_min = 25.0
	c.initial_velocity_max = 60.0
	c.angular_velocity_min = -90
	c.angular_velocity_max = 90
	c.scale_amount_min = 2.0
	c.scale_amount_max = 4.0
	c.color = Color(0.62, 0.56, 0.58, 0.55)
	_cena.add_child(c)
	# brasas subindo do campo de batalha
	var b := CPUParticles2D.new()
	b.position = Vector2(640, 740)
	b.amount = 50
	b.lifetime = 7.0
	b.preprocess = 7.0
	b.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	b.emission_rect_extents = Vector2(700, 10)
	b.direction = Vector2(0.25, -1)
	b.spread = 20.0
	b.gravity = Vector2(10, -6)
	b.initial_velocity_min = 40.0
	b.initial_velocity_max = 110.0
	b.scale_amount_min = 2.0
	b.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.8, 0.4, 1.0))
	g.set_color(1, Color(1.0, 0.2, 0.1, 0.0))
	b.color_ramp = g
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	b.material = m
	_cena.add_child(b)


func _vinheta() -> void:
	var v := ColorRect.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.size = Vector2(1280, 720)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_VINHETA
	var m := ShaderMaterial.new()
	m.shader = sh
	v.material = m
	add_child(v)
	# escurece a esquerda para o menu
	var lado := TextureRect.new()
	var grad := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.0, 0.02, 0.75))
	g.set_color(1, Color(0.02, 0.0, 0.02, 0.0))
	grad.gradient = g
	grad.width = 64
	grad.height = 8
	lado.texture = grad
	lado.size = Vector2(760, 720)
	lado.stretch_mode = TextureRect.STRETCH_SCALE
	lado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lado)


# ------------------------------------------------------------------ animação
func _process(delta: float) -> void:
	_t += delta
	var mouse := (get_viewport().get_mouse_position() - Vector2(640, 360)) * -1.0
	for c in _rolagem:
		var t: TextureRect = c[0]
		var x: float = fposmod(t.position.x + c[1] * delta, c[2]) - c[2]
		t.position = Vector2(x, c[3] + mouse.y * c[4])
	for c in _camadas_parallax:
		var no: CanvasItem = c[0]
		var base: Vector2 = no.get_meta("base", no.position)
		if not no.has_meta("base"):
			no.set_meta("base", base)
		no.position = no.position.lerp(base + mouse * c[1], minf(1.0, delta * 4.0))
	# eclipse respira
	var pulso := 1.0 + sin(_t * 0.9) * 0.025
	_eclipse.scale = Vector2.ONE * ESC * pulso
	_eclipse.rotation = sin(_t * 0.15) * 0.04
	# aura da espada e olhos
	_aura.modulate.a = 0.75 + sin(_t * 5.3) * 0.15 + sin(_t * 13.0) * 0.08
	for o in _olhos:
		o.modulate.a = 0.7 + sin(_t * 3.0) * 0.3
	# relâmpagos de vez em quando
	_t_raio -= delta
	if _t_raio <= 0.0:
		_t_raio = randf_range(5.0, 11.0)
		_relampejar(randf_range(0.25, 0.45))
	if _aperte and not _no_menu:
		_aperte.modulate.a = 0.45 + sin(_t * 2.6) * 0.45
	if _marcador.visible:
		_marcador.modulate.a = 0.7 + sin(_t * 6.0) * 0.3


func _relampejar(forca: float) -> void:
	var x := randf_range(80, 700)
	var pts := PackedVector2Array()
	var p := Vector2(x, -10)
	for i in 9:
		pts.append(p)
		p += Vector2(randf_range(-40, 40), randf_range(30, 55))
	_raio.points = pts
	var tw := create_tween()
	tw.tween_property(_raio, "default_color:a", 0.9, 0.04)
	tw.parallel().tween_property(_flash, "color:a", forca, 0.05)
	tw.tween_property(_flash, "color:a", forca * 0.3, 0.08)
	tw.tween_property(_flash, "color:a", forca * 0.8, 0.05)
	tw.tween_property(_raio, "default_color:a", 0.0, 0.35)
	tw.parallel().tween_property(_flash, "color:a", 0.0, 0.5)


# ------------------------------------------------------------------ menu
func _input(e: InputEvent) -> void:
	if _no_menu or _saindo:
		return
	var apertou: bool = (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed) \
		or (e is InputEventJoypadButton and e.pressed)
	if apertou and _titulo.modulate.a > 0.5:
		get_viewport().set_input_as_handled()
		_abrir_menu()


func _abrir_menu() -> void:
	_no_menu = true
	_relampejar(0.25)
	var tw := create_tween()
	tw.tween_property(_aperte, "modulate:a", 0.0, 0.3)
	_menu.visible = true
	for i in _menu.get_child_count():
		var b: Control = _menu.get_child(i)
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 1.0, 0.35).set_delay(0.1 + i * 0.07)
	(_menu.get_child(0) as Button).grab_focus.call_deferred()


func _foco(b: Button) -> void:
	_marcador.visible = true
	await get_tree().process_frame
	var alvo := b.global_position + Vector2(-26, 12)
	if _marcador.position == Vector2.ZERO:
		_marcador.position = alvo
	create_tween().tween_property(_marcador, "position", alvo, 0.12).set_trans(Tween.TRANS_SINE)
	for c in _menu.get_children():
		create_tween().tween_property(c, "position:x", 14.0 if c == b else 0.0, 0.14)


func _ir(cena: String) -> void:
	if _saindo:
		return
	_saindo = true
	_relampejar(0.4)
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(self, "modulate", Color.BLACK, 0.8)
	tw.tween_callback(func(): get_tree().change_scene_to_file(cena))


func _continuar() -> void:
	if Jogo.carregar_historia():
		_ir("res://historia/mundo.tscn")


func _nova_historia() -> void:
	if Jogo.tem_save():
		_mostrar_popup("Nova Jornada", "Começar de novo apaga a jornada salva. Tudo o que você matou, perdeu e escolheu será esquecido.",
			[["Começar mesmo assim", func():
				Jogo.modo = "historia"
				_ir("res://UI/selecao/selecao_classe.tscn")]])
		return
	Jogo.modo = "historia"
	_ir("res://UI/selecao/selecao_classe.tscn")


func _masmorra() -> void:
	Jogo.modo = "masmorra"
	_ir("res://UI/selecao/selecao_classe.tscn")


func _modo_defesa() -> void:
	Jogo.modo = "defesa"
	_ir("res://UI/selecao/selecao_classe.tscn")


func _como_jogar() -> void:
	_mostrar_popup("Como jogar",
		"MODO HISTÓRIA — um soulslike. Explore Vael-Mora, acenda altares (checkpoints), desça às masmorras, mate os chefes " +
		"e decida o destino do Eclipse. Ao morrer, sua Essência fica para trás: volte para buscá-la. Descansar no altar salva, cura e enche os Frascos — mas os inimigos voltam.\n\n" +
		"MASMORRAS — salas de combate, desafios com hordas (as grades fecham), armadilhas de espinhos, baús e um chefe exclusivo. " +
		"Na MASMORRA INFINITA cada andar é gerado de novo e fica mais difícil. Até onde você desce?\n\n" +
		"MODO DEFESA — ondas de monstros contra o seu castelo. Erga muralhas (arraste para construir), torres e armadilhas.\n\n" +
		"• WASD andar   • Clique esq./ENTER atacar   • Clique dir./R especial   • SHIFT rolar (invencível por um instante)\n" +
		"• E minerar / interagir   • F Frasco Rubro   • TAB menu (habilidades, forja, loja, bestiário)\n" +
		"Os inimigos agora caçam em grupo, avisam os vizinhos e não ficam travados por golpes seguidos. Role na hora certa.")


func _on_creditos_pressed() -> void:
	_mostrar_popup("Créditos",
		"Orb of Fury — O Último Fragmento\n\nDomRenanIII e taniaserraooficial01-dot\n\nArte do Orb baseada no IDLE original desenhado à mão.\n" +
		"Fonte: Playfair Display (Claus Eggers Sørensen, licença SIL Open Font).\n" +
		"Inspirações: God of War e Dark Souls (atmosfera), Kingdom Two Crowns, Clash of Clans (muralhas).")


func _mostrar_popup(titulo: String, texto: String, extras := []) -> void:
	if _popup:
		_popup.queue_free()
	_popup = PanelContainer.new()
	_popup.position = Vector2(440, 100)
	_popup.custom_minimum_size = Vector2(800, 0)
	add_child(_popup)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_popup.add_child(v)
	v.add_child(Jogo.rotulo(titulo, 38, Jogo.COR_OURO, Jogo.FONTE_TITULO))
	var l := Jogo.rotulo(texto, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(760, 0)
	v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for e in extras:
		var be := Button.new()
		be.text = e[0]
		be.pressed.connect(e[1])
		h.add_child(be)
	var b := Button.new()
	b.text = "Fechar"
	b.pressed.connect(_fechar_popup)
	h.add_child(b)
	b.grab_focus.call_deferred()
	_popup.modulate.a = 0.0
	create_tween().tween_property(_popup, "modulate:a", 1.0, 0.2)


func _fechar_popup() -> void:
	if _popup:
		_popup.queue_free()
		_popup = null
	if _menu.get_child_count() > 0:
		(_menu.get_child(0) as Button).grab_focus()


func _on_sair_pressed() -> void:
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if _popup and event.is_action_pressed("ui_cancel"):
		_fechar_popup()
