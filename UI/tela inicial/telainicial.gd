extends Control
## Tela inicial no espírito de Kingdom Two Crowns: paisagem em pixel art vista de lado, camadas que
## deslizam devagar (nuvens, montanhas, florestas), lua carmesim pulsando, o castelo na colina e,
## embaixo, o RIO que reflete tudo com ondulação (shader que espelha a própria tela).
## Na margem, os dois Orbs descansam ao redor de uma fogueira.

const ESC := 4.0          # arte 320x180 ampliada 4x = 1280x720
const HORIZONTE := 496.0  # linha d'água (124 px na arte)

const SHADER_AGUA := """
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform float horizonte = 0.6889;
uniform vec4 tinta : source_color = vec4(0.10, 0.07, 0.16, 1.0);
uniform float tempo_escala = 1.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float prof = (uv.y - horizonte) / (1.0 - horizonte);   // 0 na margem, 1 no fundo
	float t = TIME * tempo_escala;
	// pixels em faixas horizontais, como em Kingdom
	float faixa = floor(uv.y * 180.0);
	float onda = sin(faixa * 0.9 + t * 2.2) * 0.0026 * (0.4 + prof * 1.6)
	           + sin(faixa * 0.37 - t * 1.3) * 0.0018;
	vec2 espelho = vec2(uv.x + onda, horizonte - (uv.y - horizonte) * 1.15);
	espelho.y = clamp(espelho.y, 0.0, horizonte - 0.002);
	vec3 c = texture(tela, espelho).rgb;
	// cintilado: faixas claras que correm
	float brilho = step(0.985, sin(faixa * 3.1 + uv.x * 40.0 + t * 1.7)) * (1.0 - prof) * 0.35;
	c = mix(c, tinta.rgb, 0.38 + prof * 0.4) + vec3(1.0, 0.55, 0.45) * brilho;
	COLOR = vec4(c, 1.0);
}
"""

var _rolagem: Array = []   # [TextureRect, velocidade em px/s]
var _menu: VBoxContainer
var _titulo: Label
var _sub: Label
var _popup: PanelContainer
var _lua: TextureRect
var _halo: TextureRect
var _brilho_fogo: TextureRect
var _t := 0.0
var _saindo := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	get_tree().paused = false
	Jogo.em_dialogo = false
	var base := "res://UI/arte/titulo2/"
	_fixa(base + "ceu.png")
	# lua carmesim (pulsa)
	_lua = TextureRect.new()
	_lua.texture = load(base + "lua.png")
	_lua.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lua.scale = Vector2.ONE * ESC
	_lua.position = Vector2(820, 40)
	_lua.pivot_offset = Vector2(32, 32)
	add_child(_lua)
	_rolante(base + "nuvens.png", -6.0, 0.0, Color(1, 1, 1, 0.9))
	_rolante(base + "montanhas.png", -3.0)
	_fixa(base + "castelo.png")
	_estandarte()
	_rolante(base + "floresta1.png", -9.0)
	_rolante(base + "floresta2.png", -16.0)
	_rolante(base + "nuvens.png", -22.0, 380.0, Color(1, 0.85, 0.85, 0.35)) # névoa baixa
	_fixa(base + "margem.png")
	_acampamento()
	_agua()
	_particulas()

	# escurece a esquerda para o texto
	var sombra := TextureRect.new()
	var grad := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.02, 0.05, 0.78))
	g.set_color(1, Color(0.03, 0.02, 0.05, 0.0))
	grad.gradient = g
	grad.width = 64
	grad.height = 8
	sombra.texture = grad
	sombra.size = Vector2(700, 720)
	sombra.stretch_mode = TextureRect.STRETCH_SCALE
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sombra)

	_titulo = Jogo.rotulo("Orb Knight", 100, Color(0.96, 0.82, 0.62), Jogo.FONTE_TITULO)
	_titulo.add_theme_constant_override("outline_size", 12)
	_titulo.add_theme_color_override("font_outline_color", Color(0.12, 0.03, 0.05))
	_titulo.add_theme_color_override("font_shadow_color", Color(0.5, 0.05, 0.08, 0.6))
	_titulo.add_theme_constant_override("shadow_offset_y", 6)
	_titulo.position = Vector2(70, 46)
	add_child(_titulo)
	_sub = Jogo.rotulo("O Último Fragmento", 30, Color(0.85, 0.35, 0.32), Jogo.FONTE_BOTAO)
	_sub.position = Vector2(84, 166)
	add_child(_sub)

	_menu = VBoxContainer.new()
	_menu.position = Vector2(86, 232)
	_menu.add_theme_constant_override("separation", 8)
	add_child(_menu)
	var itens := []
	if Jogo.tem_save():
		itens.append(["Continuar Jornada", _continuar])
	itens.append(["Nova Jornada", _nova_historia])
	itens.append(["Modo Defesa", _modo_defesa])
	itens.append(["Como jogar", _como_jogar])
	itens.append(["Créditos", _on_creditos_pressed])
	itens.append(["Sair", _on_sair_pressed])
	for item in itens:
		var b := Button.new()
		b.text = item[0]
		b.flat = true
		b.custom_minimum_size = Vector2(330, 50)
		b.add_theme_font_size_override("font_size", 28)
		b.add_theme_color_override("font_color", Color(0.9, 0.85, 0.78))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.72, 0.45))
		b.add_theme_color_override("font_focus_color", Color(1.0, 0.72, 0.45))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(item[1])
		b.mouse_entered.connect(func(): b.grab_focus())
		b.focus_entered.connect(_hover.bind(b, true))
		b.focus_exited.connect(_hover.bind(b, false))
		_menu.add_child(b)
	(_menu.get_child(0) as Button).grab_focus.call_deferred()

	var rodape := Jogo.rotulo("DomRenanIII & taniaserraooficial01-dot", 15, Color(0.85, 0.8, 0.72, 0.7))
	rodape.position = Vector2(88, 682)
	add_child(rodape)

	# entrada: amanhece do preto
	var preto := ColorRect.new()
	preto.color = Color.BLACK
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preto)
	var tw := create_tween()
	tw.tween_property(preto, "color:a", 0.0, 1.6)
	tw.tween_callback(preto.queue_free)
	_titulo.modulate.a = 0.0
	create_tween().tween_property(_titulo, "modulate:a", 1.0, 1.4).set_delay(0.6)
	_sub.modulate.a = 0.0
	create_tween().tween_property(_sub, "modulate:a", 1.0, 1.0).set_delay(1.3)
	for i in _menu.get_child_count():
		var b: Control = _menu.get_child(i)
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 1.0, 0.4).set_delay(1.5 + i * 0.09)


# ------------------------------------------------------------------ montagem do cenário
func _fixa(caminho: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(caminho)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.scale = Vector2.ONE * ESC
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


## Camada tileável que desliza na horizontal (duas larguras, volta sem emenda)
func _rolante(caminho: String, vel: float, y := 0.0, cor := Color.WHITE) -> void:
	var tex: Texture2D = load(caminho)
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.size = Vector2(tex.get_width() * 2, tex.get_height())
	t.scale = Vector2.ONE * ESC
	t.position = Vector2(0, y)
	t.modulate = cor
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	_rolagem.append([t, vel, tex.get_width() * ESC])


func _estandarte() -> void:
	# luzinhas nas janelas do castelo distante
	for p in [Vector2(930, 404), Vector2(952, 398), Vector2(968, 410)]:
		var r := ColorRect.new()
		r.color = Color(1.0, 0.62, 0.3)
		r.size = Vector2(4, 4)
		r.position = p
		add_child(r)
		var tw := r.create_tween().set_loops()
		tw.tween_property(r, "modulate:a", 0.4, randf_range(0.6, 1.4))
		tw.tween_property(r, "modulate:a", 1.0, randf_range(0.6, 1.4))


func _acampamento() -> void:
	var chao := HORIZONTE - 6.0
	# brilho quente da fogueira
	_brilho_fogo = TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.5, 0.2, 0.55))
	gr.set_color(1, Color(1.0, 0.4, 0.15, 0.0))
	gt.gradient = gr
	_brilho_fogo.texture = gt
	_brilho_fogo.size = Vector2(420, 420)
	_brilho_fogo.position = Vector2(860 - 210, chao - 260)
	_brilho_fogo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_brilho_fogo.material = mat
	add_child(_brilho_fogo)
	var fogo := AnimatedSprite2D.new()
	fogo.sprite_frames = Quadros.tira("res://historia/arte/fogueira.png", Vector2i(40, 40), 10.0, true)
	fogo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fogo.scale = Vector2.ONE * 2.0
	fogo.position = Vector2(860, chao - 50)
	fogo.play("default")
	add_child(fogo)
	# faíscas
	var f := CPUParticles2D.new()
	f.position = Vector2(860, chao - 70)
	f.amount = 24
	f.lifetime = 2.2
	f.direction = Vector2(0, -1)
	f.spread = 25.0
	f.gravity = Vector2(6, -10)
	f.initial_velocity_min = 30.0
	f.initial_velocity_max = 70.0
	f.scale_amount_min = 2.0
	f.scale_amount_max = 3.0
	var cr := Gradient.new()
	cr.set_color(0, Color(1, 0.85, 0.4, 1))
	cr.set_color(1, Color(1, 0.25, 0.1, 0))
	f.color_ramp = cr
	add_child(f)
	# os dois orbs sentados ao redor do fogo
	for info in [["cavaleiro", Vector2(770, chao), false], ["mago", Vector2(950, chao), true]]:
		var s := AnimatedSprite2D.new()
		s.sprite_frames = Quadros.tira("res://personagem/orb/%s/idle.png" % info[0], Vector2i(100, 100), 10.0, true)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * 1.3
		s.offset = Vector2(0, -38)
		s.position = info[1]
		s.flip_h = info[2]
		s.play("default")
		s.frame = randi() % 12
		s.modulate = Color(1.0, 0.86, 0.78)
		add_child(s)


func _agua() -> void:
	var agua := ColorRect.new()
	agua.position = Vector2(0, HORIZONTE)
	agua.size = Vector2(1280, 720 - HORIZONTE)
	agua.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_AGUA
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("horizonte", HORIZONTE / 720.0)
	agua.material = m
	add_child(agua)


func _particulas() -> void:
	# vaga-lumes / brasas sobre a água e a floresta
	var p := CPUParticles2D.new()
	p.amount = 46
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(660, 160)
	p.position = Vector2(640, 470)
	p.direction = Vector2(0, -1)
	p.spread = 180
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 4
	p.initial_velocity_max = 16
	p.scale_amount_min = 2
	p.scale_amount_max = 4
	var cor := Gradient.new()
	cor.set_color(0, Color(1, 0.7, 0.4, 0))
	cor.add_point(0.3, Color(1, 0.75, 0.45, 1))
	cor.add_point(0.7, Color(1, 0.5, 0.35, 0.9))
	cor.set_color(cor.get_point_count() - 1, Color(1, 0.4, 0.3, 0))
	p.color_ramp = cor
	add_child(p)


func _hover(b: Button, dentro: bool) -> void:
	var tw := create_tween()
	tw.tween_property(b, "position:x", 16.0 if dentro else 0.0, 0.14).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_t += delta
	for c in _rolagem:
		var t: TextureRect = c[0]
		t.position.x = fposmod(t.position.x + c[1] * delta, c[2]) - c[2]
	var pulso := 1.0 + sin(_t * 1.3) * 0.03
	_lua.scale = Vector2.ONE * ESC * pulso
	_lua.modulate = Color(1, 0.9 + sin(_t * 1.3) * 0.1, 0.9 + sin(_t * 1.3) * 0.1)
	if _brilho_fogo:
		_brilho_fogo.modulate.a = 0.85 + sin(_t * 9.0) * 0.08 + sin(_t * 23.0) * 0.05
	if _titulo:
		_titulo.rotation = sin(_t * 0.7) * 0.005


# ------------------------------------------------------------------ ações
func _ir(cena: String) -> void:
	if _saindo:
		return
	_saindo = true
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.BLACK, 0.6)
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


func _modo_defesa() -> void:
	Jogo.modo = "defesa"
	_ir("res://UI/selecao/selecao_classe.tscn")


func _como_jogar() -> void:
	_mostrar_popup("Como jogar",
		"MODO HISTÓRIA — um soulslike. Explore Vael-Mora, acenda altares (checkpoints), mate os três chefes e decida o destino do Eclipse. " +
		"Ao morrer, sua Essência fica onde você caiu: volte para buscá-la. Descansar no altar salva, cura e enche os Frascos — mas os inimigos voltam.\n\n" +
		"MODO DEFESA — ondas de monstros contra o seu castelo. Erga muralhas (arraste para construir), torres e armadilhas: " +
		"os inimigos procuram o caminho mais curto e só quebram os muros quando não há outro jeito, como no Clash of Clans.\n\n" +
		"• WASD andar   • Clique esq./ENTER atacar   • Clique dir./R especial   • SHIFT rolar (gasta fôlego)\n" +
		"• E minerar / interagir   • F Frasco Rubro   • TAB menu (habilidades, forja, loja, bestiário)\n" +
		"Guerreiros minam e forjam com força bruta; magos arrancam a essência das coisas e escrevem runas.")


func _on_creditos_pressed() -> void:
	_mostrar_popup("Créditos",
		"Orb Knight — O Último Fragmento\n\nDomRenanIII e taniaserraooficial01-dot\n\nArte do Orb baseada no IDLE original desenhado à mão.\n" +
		"Fonte: Playfair Display (Claus Eggers Sørensen, licença SIL Open Font).\n" +
		"Inspirações: Kingdom Two Crowns (tela inicial e reflexo na água), Clash of Clans (muralhas), Dark Souls (altares e Essência).")


func _mostrar_popup(titulo: String, texto: String, extras := []) -> void:
	if _popup:
		_popup.queue_free()
	_popup = PanelContainer.new()
	_popup.position = Vector2(440, 120)
	_popup.custom_minimum_size = Vector2(780, 0)
	add_child(_popup)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_popup.add_child(v)
	v.add_child(Jogo.rotulo(titulo, 38, Jogo.COR_OURO, Jogo.FONTE_TITULO))
	var l := Jogo.rotulo(texto, 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(740, 0)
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
	b.pressed.connect(func():
		_popup.queue_free()
		_popup = null)
	h.add_child(b)
	b.grab_focus.call_deferred()
	_popup.modulate.a = 0.0
	create_tween().tween_property(_popup, "modulate:a", 1.0, 0.2)


func _on_sair_pressed() -> void:
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if _popup and event.is_action_pressed("ui_cancel"):
		_popup.queue_free()
		_popup = null
