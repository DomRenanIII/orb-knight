extends Control
## Escolha de classe: Cavaleiro (padrão, atributos de guerreiro) ou Mago (chapéu + cajado + magias).

const CLASSES := [
	{
		"id": "cavaleiro", "nome": "CAVALEIRO",
		"texto": "O Orb de sempre. Mais vida e golpes de espada em arco.\nEspecial (R): GIRO — gira a espada e acerta todos em volta.",
		"vida": "Vida: 120", "estilo": "Corpo a corpo",
	},
	{
		"id": "mago", "nome": "MAGO",
		"texto": "Chapéu, cajado e muita magia. Menos vida, mas ataca de longe.\nAtaque: BOLA DE FOGO (mira no mouse).\nEspecial (R): NOVA DE GELO — dano em área e congela.",
		"vida": "Vida: 85", "estilo": "À distância",
	},
]

var fonte: Font = Jogo.FONTE_TEXTO
var _indice := 0
var _cartoes: Array = []
var _previews: Array = []
var _t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for camada in ["ceu", "montanhas", "floresta", "colina"]:
		var fundo := TextureRect.new()
		fundo.texture = load("res://UI/arte/titulo/%s.png" % camada)
		fundo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fundo.scale = Vector2(4, 4)
		fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fundo)
	var escurecer := ColorRect.new()
	escurecer.color = Color(0.02, 0.01, 0.02, 0.5)
	escurecer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	escurecer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(escurecer)

	var titulo := _label("Escolha seu Orb", 56, Jogo.COR_OURO, Jogo.FONTE_TITULO)
	titulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	titulo.position = Vector2(-400, 40)
	titulo.size = Vector2(800, 60)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titulo)

	var linha := HBoxContainer.new()
	linha.set_anchors_preset(Control.PRESET_CENTER)
	linha.position = Vector2(-430, -210)
	linha.size = Vector2(860, 440)
	linha.add_theme_constant_override("separation", 40)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(linha)
	for i in CLASSES.size():
		linha.add_child(_cartao(i))

	var dica := _label("Clique num Orb para escolher  ·  clique duas vezes (ou ENTER) para jogar  ·  ESC volta", 18, Color(1, 1, 1, 0.85))
	dica.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dica.position = Vector2(-400, -50)
	dica.size = Vector2(800, 30)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(dica)
	_destacar()


func _label(t: String, tam: int, cor := Color.WHITE, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", f if f else fonte)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _cartao(i: int) -> Control:
	var c: Dictionary = CLASSES[i]
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(400, 440)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.1, 0.07, 0.06, 0.94)
	estilo.border_color = Color(0.02, 0.02, 0.02)
	estilo.set_border_width_all(4)
	estilo.set_corner_radius_all(6)
	painel.add_theme_stylebox_override("panel", estilo)
	painel.mouse_filter = Control.MOUSE_FILTER_STOP
	painel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	painel.mouse_entered.connect(func():
		if _indice != i:
			_indice = i
			_destacar())
	painel.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.double_click:
				_escolher(i)
			else:
				_indice = i
				_destacar())
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_theme_constant_override("separation", 6)
	painel.add_child(v)

	var area := Control.new()
	area.custom_minimum_size = Vector2(380, 215)
	v.add_child(area)
	var spr := AnimatedSprite2D.new()
	var pasta: String = "res://personagem/orb/" + c["id"]
	var anims := {"idle": ["idle.png", 8.0, true], "andar": ["andar_baixo.png", 14.0, true],
		"ataque": ["ataque_direita.png", 16.0, false], "especial": ["especial.png", 16.0, false]}
	spr.sprite_frames = _frames(pasta, anims)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(3.4, 3.4)
	spr.position = Vector2(190, 122)
	spr.play("idle")
	area.add_child(spr)
	_previews.append(spr)

	var nome := _label(c["nome"].capitalize(), 40, Jogo.COR_OURO, Jogo.FONTE_TITULO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nome)
	var info := _label(c["vida"] + "   ·   " + c["estilo"], 16, Color(0.7, 0.95, 0.7))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)
	var txt := _label(c["texto"], 15)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size = Vector2(370, 90)
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(txt)
	var b := Button.new()
	b.text = "Jogar com este"
	b.add_theme_font_size_override("font_size", 24)
	b.custom_minimum_size = Vector2(200, 46)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): _escolher(i))
	v.add_child(b)
	_cartoes.append(painel)
	return painel


func _frames(pasta: String, anims: Dictionary) -> SpriteFrames:
	return Quadros.criar(pasta, anims, Vector2i(100, 100))


func _process(delta: float) -> void:
	# o cartão selecionado mostra um "showreel": anda, ataca, especial, idle
	_t += delta
	for i in _previews.size():
		var s: AnimatedSprite2D = _previews[i]
		if i != _indice:
			if s.animation != "idle":
				s.play("idle")
			continue
		var ciclo := fmod(_t, 4.0)
		var alvo := "idle" if ciclo < 1.2 else ("andar" if ciclo < 2.4 else ("ataque" if ciclo < 3.1 else "especial"))
		if s.animation != alvo:
			s.play(alvo)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("esquerda"):
		_indice = (_indice + CLASSES.size() - 1) % CLASSES.size()
		_destacar()
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("direita"):
		_indice = (_indice + 1) % CLASSES.size()
		_destacar()
	elif event.is_action_pressed("ui_accept"):
		_escolher(_indice)
	elif event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://UI/tela inicial/telainicial.tscn")


func _destacar() -> void:
	_t = 0.0
	for i in _cartoes.size():
		var p: PanelContainer = _cartoes[i]
		var st: StyleBoxFlat = p.get_theme_stylebox("panel")
		st.border_color = Jogo.COR_OURO if i == _indice else Color(0.25, 0.18, 0.12)
		p.modulate = Color.WHITE if i == _indice else Color(0.72, 0.7, 0.68)
		p.pivot_offset = p.size / 2.0
		create_tween().tween_property(p, "scale", Vector2.ONE * (1.03 if i == _indice else 0.97), 0.12)


func _escolher(i: int) -> void:
	Jogo.classe = CLASSES[i]["id"]
	if Jogo.modo == "masmorra":
		Jogo.nova_masmorra_infinita(Jogo.classe)
		get_tree().change_scene_to_file("res://masmorra/masmorra.tscn")
	elif Jogo.modo == "historia":
		Jogo.nova_historia(Jogo.classe)
		Jogo.cinematica = "prologo"
		Jogo.cena_depois = "res://historia/mundo.tscn"
		get_tree().change_scene_to_file("res://historia/cinematica.tscn")
	else:
		get_tree().change_scene_to_file("res://mapa1/mapa.tscn")
