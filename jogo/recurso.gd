class_name Recurso
extends StaticBody2D
## Nó de recurso que pode ser minerado (tecla E perto dele).
## O CAVALEIRO bate com a espada/picareta: rende mais madeira, pedra e ferro.
## O MAGO extrai com magia (segura E): rende mais cristal e erva, e pega um pouco de tudo.

signal esgotado(recurso)

const TIPOS := {
	"arvore": {"nome": "Árvore", "vida": 6, "solta": {"madeira": 3}, "raio": 14.0, "tam": Vector2i(64, 96), "offset": -40.0,
		"arquivo": "arvore%d.png", "vazio": "toco.png", "fps": 2.5, "variantes": 3},
	"rocha": {"nome": "Rocha", "vida": 7, "solta": {"pedra": 3}, "raio": 18.0, "tam": Vector2i(48, 40), "offset": -10.0,
		"arquivo": "rocha.png", "vazio": "escombro.png", "fps": 1.0, "variantes": 1},
	"ferro": {"nome": "Veio de Ferro", "vida": 9, "solta": {"ferro": 2, "pedra": 1}, "raio": 18.0, "tam": Vector2i(48, 40), "offset": -10.0,
		"arquivo": "ferro.png", "vazio": "escombro.png", "fps": 1.0, "variantes": 1},
	"cristal": {"nome": "Cristal Arcano", "vida": 8, "solta": {"cristal": 2}, "raio": 14.0, "tam": Vector2i(40, 48), "offset": -14.0,
		"arquivo": "cristal.png", "vazio": "cristal_vazio.png", "fps": 5.0, "variantes": 1},
	"erva": {"nome": "Erva Rubra", "vida": 3, "solta": {"erva": 2}, "raio": 10.0, "tam": Vector2i(32, 28), "offset": -8.0,
		"arquivo": "erva.png", "vazio": "erva_vazia.png", "fps": 3.0, "variantes": 1},
}

# quanto cada classe rende de cada material
const BONUS := {
	"cavaleiro": {"madeira": 1.5, "pedra": 1.5, "ferro": 1.5, "cristal": 0.5, "erva": 1.0},
	"mago": {"madeira": 1.0, "pedra": 0.8, "ferro": 0.7, "cristal": 1.8, "erva": 1.6},
}

@export_enum("arvore", "rocha", "ferro", "cristal", "erva") var tipo := "arvore"
@export var tempo_renascer := 120.0 # 0 = só volta ao descansar no altar (modo história)

var dados: Dictionary
var vida := 6.0
var vazio := false
var _sprite: AnimatedSprite2D
var _variante := 0
var _t_renascer := 0.0
var _acumulado := 0.0


func _ready() -> void:
	add_to_group("recursos")
	dados = TIPOS[tipo]
	vida = dados["vida"]
	collision_layer = Jogo.CAMADA_CENARIO
	collision_mask = 0
	_variante = randi() % int(dados["variantes"])
	var col := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = dados["raio"]
	col.shape = forma
	col.position = Vector2(0, -4)
	add_child(col)
	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	_sprite.offset = Vector2(0, dados["offset"])
	add_child(_sprite)
	_montar()


func _montar() -> void:
	var pasta := "res://mapa1/recursos/"
	var arq: String = dados["vazio"] if vazio else (dados["arquivo"] % _variante if "%d" in dados["arquivo"] else dados["arquivo"])
	_sprite.sprite_frames = Quadros.tira(pasta + arq, dados["tam"], dados["fps"], true)
	_sprite.play("default")
	_sprite.frame = randi() % _sprite.sprite_frames.get_frame_count("default")
	_sprite.speed_scale = randf_range(0.7, 1.2)
	if tipo == "arvore":
		# toco não bloqueia tanto
		(get_child(0) as CollisionShape2D).disabled = false


func _process(delta: float) -> void:
	if vazio and tempo_renascer > 0.0:
		_t_renascer -= delta
		if _t_renascer <= 0.0:
			renascer()


func nome() -> String:
	return dados["nome"]


## Chamado pelo jogador. 'forca' = dano do golpe ou da extração. Retorna o que foi coletado.
func minerar(forca: float, classe: String) -> Dictionary:
	if vazio:
		return {}
	vida -= forca
	_acumulado += forca
	_tremer()
	var ganho := {}
	# solta um pouco a cada "ponto de vida" tirado, e o resto quando esgota
	var total_vida: float = dados["vida"]
	var partes := int(_acumulado / (total_vida / 3.0))
	if partes > 0 or vida <= 0.0:
		_acumulado = 0.0
		var frac := 1.0 / 3.0
		for k in dados["solta"]:
			var base: float = dados["solta"][k] * frac * maxi(partes, 1) * BONUS[classe].get(k, 1.0)
			var bonus_item := 1.0
			if classe == "cavaleiro" and Jogo.feitos.has("picareta"):
				bonus_item = 1.5
			elif classe == "mago" and Jogo.feitos.has("runa"):
				bonus_item = 1.5
			var qtd := int(round(base * bonus_item + randf() * 0.6))
			if qtd > 0:
				ganho[k] = qtd
		# o mago sempre tira uma lasquinha de cristal de pedras e veios
		if classe == "mago" and (tipo == "rocha" or tipo == "ferro") and randf() < 0.35:
			ganho["cristal"] = ganho.get("cristal", 0) + 1
	if vida <= 0.0:
		_esgotar()
	return ganho


func _tremer() -> void:
	var tw := create_tween()
	tw.tween_property(_sprite, "position:x", 3.0, 0.04)
	tw.tween_property(_sprite, "position:x", -3.0, 0.05)
	tw.tween_property(_sprite, "position:x", 0.0, 0.04)
	_sprite.modulate = Color(1.5, 1.4, 1.2)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.15)


func _esgotar() -> void:
	vazio = true
	_t_renascer = tempo_renascer
	Efeito.criar(get_parent(), "poeira", global_position + Vector2(-10, 0), 1.6, 0)
	Efeito.criar(get_parent(), "poeira", global_position + Vector2(10, 0), 1.6, 0)
	_montar()
	if tipo == "erva" or tipo == "cristal":
		(get_child(0) as CollisionShape2D).set_deferred("disabled", true)
	esgotado.emit(self)


func renascer() -> void:
	if not vazio:
		return
	vazio = false
	vida = dados["vida"]
	(get_child(0) as CollisionShape2D).set_deferred("disabled", false)
	_montar()
	_sprite.scale = Vector2.ONE * Jogo.ESCALA_PIXEL * 0.3
	create_tween().tween_property(_sprite, "scale", Vector2.ONE * Jogo.ESCALA_PIXEL, 0.4).set_trans(Tween.TRANS_BACK)
