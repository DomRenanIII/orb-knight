class_name Efeito
extends AnimatedSprite2D
## Efeito visual de uma vez só (explosão, impacto, poeira, nova de gelo...).

const LISTA := {
	"explosao": ["res://efeitos/explosao.png", Vector2i(40, 40), 16.0],
	"impacto": ["res://efeitos/impacto.png", Vector2i(24, 24), 18.0],
	"poeira": ["res://efeitos/poeira.png", Vector2i(16, 16), 12.0],
	"nova_gelo": ["res://efeitos/nova_gelo.png", Vector2i(96, 96), 14.0],
	"sangue": ["res://efeitos/sangue.png", Vector2i(8, 12), 12.0],
	"gosma": ["res://efeitos/gosma.png", Vector2i(8, 12), 10.0],
	"aviso": ["res://efeitos/aviso.png", Vector2i(48, 24), 10.0],
}


static func criar(pai: Node, nome: String, posicao: Vector2, escala := 1.0, z := 5) -> Efeito:
	if pai == null or not LISTA.has(nome):
		return null
	var info: Array = LISTA[nome]
	var e := Efeito.new()
	e.sprite_frames = Quadros.tira(info[0], info[1], info[2], false)
	e.scale = Vector2.ONE * Jogo.ESCALA_PIXEL * escala
	e.z_index = z
	e.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pai.add_child(e)
	e.global_position = posicao
	e.play("default")
	e.animation_finished.connect(e.queue_free)
	return e


## Gotinhas (sangue / gosma de slime) que caem do personagem
static func gotas(pai: Node, nome: String, posicao: Vector2) -> void:
	for i in 2:
		var e := criar(pai, nome, posicao + Vector2(randf_range(-12, 12), randf_range(-24, -4)), 1.0, 6)
		if e:
			e.speed_scale = randf_range(0.8, 1.3)


## Numerozinho de dano que sobe e some.
static var _numeros_ativos := 0


static func numero(pai: Node, valor, posicao: Vector2, cor := Color.WHITE, tamanho := 18) -> void:
	if pai == null or _numeros_ativos > 30:
		return
	_numeros_ativos += 1
	var l := Label.new()
	l.text = str(valor)
	l.add_theme_font_override("font", Jogo.FONTE_TITULO)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02))
	l.add_theme_constant_override("outline_size", 5)
	l.z_index = 20
	pai.add_child(l)
	l.global_position = posicao + Vector2(randf_range(-8, 8) - 6, -34)
	l.scale = Vector2(0.6, 0.6)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 28, 0.65).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.chain().tween_callback(func():
		_numeros_ativos -= 1
		l.queue_free())
