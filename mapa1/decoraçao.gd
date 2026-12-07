extends Node2D
## Espalha recursos mineráveis (árvores, rochas, veios de ferro, cristais, ervas), arbustos e flores.
## Deixa uma clareira em volta do castelo para construir; recursos perto do castelo ficam
## raros e os valiosos (ferro e cristal) ficam mais longe — sair pra minerar tem risco.

@export var quantidade_arvores := 170
@export var quantidade_rochas := 70
@export var quantidade_ferro := 26
@export var quantidade_cristais := 18
@export var quantidade_ervas := 40
@export var quantidade_arbustos := 60
@export var quantidade_flores := 300
@export var raio_clareira := 520.0

const PASTA := "res://mapa1/novo/"

var rng := RandomNumberGenerator.new()
var grade # GradeDefesa (modo defesa)
var _ocupados: Array[Vector2] = []


func gerar_decoracao(area: Rect2, centro_livre: Vector2) -> void:
	rng.randomize()
	for f in get_children():
		f.queue_free()
	_ocupados.clear()
	area = area.grow(-80)
	_espalhar("arvore", quantidade_arvores, area, centro_livre, raio_clareira, 90.0)
	_espalhar("rocha", quantidade_rochas, area, centro_livre, raio_clareira, 70.0)
	_espalhar("ferro", quantidade_ferro, area, centro_livre, raio_clareira * 1.8, 70.0)
	_espalhar("cristal", quantidade_cristais, area, centro_livre, raio_clareira * 2.2, 70.0)
	_espalhar("erva", quantidade_ervas, area, centro_livre, raio_clareira * 1.2, 50.0)
	# alguns recursos garantidos perto do castelo, para começar
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		_criar_recurso("arvore" if i % 2 == 0 else "rocha", centro_livre + Vector2.from_angle(a) * rng.randf_range(560, 680))
	for i in quantidade_arbustos:
		var p := _posicao(area, centro_livre, raio_clareira * 0.9, 50.0)
		if p != Vector2.INF:
			_animado(p, "arbusto.png", Vector2i(40, 28), 3.0, Vector2(0, -10))
	for i in quantidade_flores:
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if p.distance_to(centro_livre) < 300.0:
			continue
		var f := _animado(p, "flor%d.png" % rng.randi_range(0, 3), Vector2i(16, 20), 4.0, Vector2(0, -9))
		f.z_index = -1


func _espalhar(tipo: String, qtd: int, area: Rect2, centro: Vector2, raio: float, dist: float) -> void:
	for i in qtd:
		var p := _posicao(area, centro, raio, dist)
		if p != Vector2.INF:
			_criar_recurso(tipo, p)


func _criar_recurso(tipo: String, p: Vector2) -> void:
	var r := Recurso.new()
	r.tipo = tipo
	r.position = p
	r.tempo_renascer = 150.0
	add_child(r)
	if grade:
		grade.marcar_cenario(p, Recurso.TIPOS[tipo]["raio"])


func _posicao(area: Rect2, centro: Vector2, raio: float, dist: float) -> Vector2:
	for t in 40:
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if p.distance_to(centro) < raio:
			continue
		var ok := true
		for o in _ocupados:
			if o.distance_squared_to(p) < dist * dist:
				ok = false
				break
		if ok:
			_ocupados.append(p)
			return p
	return Vector2.INF


func _animado(p: Vector2, arquivo: String, tam: Vector2i, fps: float, desloc: Vector2) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = Quadros.tira(PASTA + arquivo, tam, fps, true)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	s.offset = desloc
	s.position = p
	s.speed_scale = rng.randf_range(0.7, 1.2)
	add_child(s)
	s.play("default")
	s.frame = rng.randi() % 4
	return s
