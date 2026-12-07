class_name Interagivel
extends StaticBody2D
## Coisas do modo história com que o jogador interage (tecla E):
## NPCs (Maren, Doran), altares de brasa (checkpoint), notas de lore e a mancha de Essência.

@export_enum("npc", "altar", "nota", "mancha") var tipo := "npc"
@export var id := ""

var _sprite: AnimatedSprite2D
var _ocupado := false


static func criar(pai: Node, tipo_: String, id_: String, pos: Vector2) -> Interagivel:
	var i := Interagivel.new()
	i.tipo = tipo_
	i.id = id_
	i.position = pos
	pai.add_child(i)
	return i


func _ready() -> void:
	add_to_group("interagiveis")
	collision_layer = Jogo.CAMADA_CENARIO if tipo in ["npc", "altar"] else 0
	collision_mask = 0
	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	add_child(_sprite)
	match tipo:
		"npc":
			var p: Dictionary = Roteiro.PERSONAGENS[id]
			_sprite.sprite_frames = Quadros.tira(p["retrato"], p["tam"], 6.0, true)
			_sprite.offset = Vector2(0, -20)
			_colisao(16.0)
		"altar":
			var aceso: bool = Jogo.historia.get("aceso_" + id, false)
			_sprite.sprite_frames = Quadros.tira("res://historia/arte/%s.png" % ("altar" if aceso else "altar_apagado"), Vector2i(48, 72), 8.0, true)
			_sprite.offset = Vector2(0, -30)
			_colisao(18.0)
			if aceso:
				var luz := PointLight2D.new()
				luz.texture = _textura_luz()
				luz.color = Color(1.0, 0.55, 0.3)
				luz.energy = 0.9
				luz.texture_scale = 2.5
				luz.position = Vector2(0, -60)
				add_child(luz)
		"nota":
			_sprite.sprite_frames = Quadros.tira("res://historia/arte/nota.png", Vector2i(24, 24), 2.0, true)
		"mancha":
			_sprite.sprite_frames = Quadros.tira("res://historia/arte/mancha.png", Vector2i(40, 32), 8.0, true)
			z_index = -1
	_sprite.play("default")


func _colisao(r: float) -> void:
	var c := CollisionShape2D.new()
	var f := CircleShape2D.new()
	f.radius = r
	c.shape = f
	add_child(c)


static var _luz_cache: Texture2D


static func _textura_luz() -> Texture2D:
	if _luz_cache:
		return _luz_cache
	var g := GradientTexture2D.new()
	g.width = 128
	g.height = 128
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	_luz_cache = g
	return g


func texto_interacao() -> String:
	match tipo:
		"npc":
			return "E: Falar com " + Roteiro.PERSONAGENS[id]["nome"]
		"altar":
			return "E: " + ("Descansar no altar" if Jogo.historia.get("aceso_" + id, false) else "Acender o altar")
		"nota":
			return "E: Ler"
	return ""


func _process(_d: float) -> void:
	if tipo == "mancha":
		var j = get_tree().get_first_node_in_group("player")
		if j and not j.morto and j.global_position.distance_to(global_position) < 34.0:
			Jogo.ganhar_ouro(Jogo.essencia_perdida)
			Efeito.numero(get_parent(), "+%d Essência recuperada" % Jogo.essencia_perdida, global_position, Color(1, 0.4, 0.45), 18)
			Jogo.essencia_perdida = 0
			Jogo.pos_mancha = Vector2.INF
			queue_free()


func interagir(jogador) -> void:
	if _ocupado:
		return
	_ocupado = true
	var mundo = get_tree().get_first_node_in_group("mundo")
	match tipo:
		"npc":
			if mundo:
				await mundo.conversar(id)
		"nota":
			var n: Array = Roteiro.NOTAS.get(id, ["", ""])
			await Dialogo.obter(get_tree()).falar([["narrador", "[i]" + n[0] + "[/i]\n" + n[1]]])
		"altar":
			if mundo:
				await mundo.usar_altar(id, self, jogador)
	_ocupado = false
