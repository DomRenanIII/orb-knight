class_name GerenciadorOndas
extends Node2D
## Ondas de monstros. A cada onda vem mais gente, e os NÍVEIS sobem:
##   Ondas 1-3 -> Nv 1 · Ondas 4-6 -> Nv 2 · Ondas 7-9 -> Nv 3 ... (+1 nível a cada 3 ondas)
##   20% dos inimigos vêm 1 nível acima. Elites (borda dourada) aparecem a partir da onda 5.
##   Novos tipos entram aos poucos: morcego e zumbi (onda 2), golem (3), espectro e esqueleto (4),
##   criatura sombria (6). Chefe a cada 5 ondas.

signal estado_mudou(estado: String, onda: int)
signal tempo_mudou(segundos: float)
signal restantes_mudou(qtd: int)

@export var tempo_primeira_preparacao := 30.0
@export var tempo_preparacao := 18.0
@export var distancia_spawn_min := 720.0
@export var distancia_spawn_max := 950.0
@export var limite_mundo := Rect2(-2400, -2400, 4800, 4800)

var estado := "esperando" # esperando, preparacao, onda, fim
var castelo: Construcao
var grade: GradeDefesa
var _t := 0.0
var _fila: Array = []
var _t_spawn := 0.0
var _intervalo := 1.0
var _vivos := 0


static func nivel_base(n: int) -> int:
	return 1 + (n - 1) / 3


static func chance_elite(n: int) -> float:
	return clampf((n - 3) * 0.035, 0.0, 0.35)


static func tipos_da_onda(n: int) -> Array:
	var t := ["slime"]
	if n >= 2:
		t.append("morcego")
	if n >= 3:
		t.append("golem")
	if n >= 4:
		t.append("espectro")
	if n >= 3:
		t.append("sapador")
	if n >= 2:
		t.append("zumbi")
	if n >= 4:
		t.append("esqueleto")
	if n >= 6:
		t.append("sombra")
	return t


func iniciar(posicao_castelo: Vector2) -> void:
	Jogo.nova_partida()
	var c0 := grade.celula_de(posicao_castelo)
	var pos := grade.origem + Vector2(c0.x, c0.y + 0.5) * GradeDefesa.CELULA
	castelo = Construcao.criar(get_parent(), "castelo", pos)
	castelo.destruida.connect(func(_c): _castelo_caiu())
	grade.castelo = castelo
	var celulas := []
	for dx in range(-2, 2):
		for dy in range(-1, 2):
			celulas.append(c0 + Vector2i(dx, dy))
	grade.ocupar(castelo, celulas)
	_entrar_preparacao(tempo_primeira_preparacao)
	Jogo.avisar("Junte madeira e pedra (E perto de árvores e rochas) e cerque o castelo com muros (1). ESPAÇO começa a onda.", 8.0)


func _entrar_preparacao(tempo: float) -> void:
	estado = "preparacao"
	_t = tempo
	estado_mudou.emit(estado, Jogo.onda + 1)


func _process(delta: float) -> void:
	match estado:
		"preparacao":
			_t -= delta
			tempo_mudou.emit(maxf(_t, 0.0))
			if _t <= 0.0:
				_comecar_onda()
		"onda":
			if not _fila.is_empty():
				_t_spawn -= delta
				if _t_spawn <= 0.0:
					_t_spawn = _intervalo
					_spawnar(_fila.pop_front())
			elif _vivos <= 0:
				_onda_vencida()


func _unhandled_input(event: InputEvent) -> void:
	if estado == "preparacao" and event.is_action_pressed("comecar_onda"):
		_t = 0.0
		get_viewport().set_input_as_handled()


func _comecar_onda() -> void:
	Jogo.onda += 1
	var n := Jogo.onda
	estado = "onda"
	_fila = montar_onda(n)
	_intervalo = maxf(0.3, 1.15 - n * 0.05)
	_t_spawn = 0.3
	_vivos = 0
	estado_mudou.emit(estado, n)
	restantes_mudou.emit(_fila.size())
	var txt := "ONDA %d  ·  Inimigos Nv %d" % [n, nivel_base(n)]
	if n % 5 == 0:
		txt += "  ·  O REI SLIME CHEGOU!"
	Jogo.avisar(txt, 3.0)


## Cada item: [tipo, nível, elite]
static func montar_onda(n: int) -> Array:
	var lista: Array = []
	var total := mini(7 + int(n * 2.6), 72) # mais inimigos por onda (dificuldade maior)
	var nv := nivel_base(n)
	var tipos := tipos_da_onda(n)
	var pesos := {"slime": 5.0, "morcego": 3.0, "golem": 1.2 + n * 0.08, "espectro": 1.0 + n * 0.06, "sapador": 0.8 + n * 0.05,
		"zumbi": 3.0 + n * 0.1, "esqueleto": 1.6 + n * 0.1, "sombra": 0.9 + n * 0.07}
	for i in total:
		var soma := 0.0
		for t in tipos:
			soma += pesos[t]
		var r := randf() * soma
		var escolhido: String = tipos[0]
		for t in tipos:
			r -= pesos[t]
			if r <= 0.0:
				escolhido = t
				break
		var nivel := nv + (1 if randf() < 0.2 else 0)
		lista.append([escolhido, nivel, randf() < chance_elite(n)])
	if n % 5 == 0:
		for i in maxi(1, n / 10):
			lista.insert(lista.size() / 2, ["slime_rei", nv + 1, n >= 15])
		if n >= 10:
			lista.append(["golem", nv + 1, true])
	return lista


func _spawnar(info: Array) -> void:
	var e := Inimigo.new()
	e.tipo = info[0]
	e.nivel = info[1]
	e.elite = info[2]
	e.position = _ponto_spawn()
	get_parent().add_child(e)
	registrar(e)


func registrar(e: Inimigo) -> void:
	_vivos += 1
	e.morreu.connect(func(_x): _inimigo_morreu())
	restantes_mudou.emit(_vivos + _fila.size())


func _ponto_spawn() -> Vector2:
	var centro := castelo.global_position if castelo else Vector2.ZERO
	var cam := get_viewport().get_camera_2d()
	var vis := Rect2()
	if cam:
		var tam := get_viewport().get_visible_rect().size / cam.zoom
		vis = Rect2(cam.get_screen_center_position() - tam / 2.0, tam).grow(60)
	for i in 30:
		var p := centro + Vector2.from_angle(randf() * TAU) * randf_range(distancia_spawn_min, distancia_spawn_max)
		if limite_mundo.has_point(p) and not vis.has_point(p):
			return p
	return centro + Vector2.from_angle(randf() * TAU) * distancia_spawn_max


func _inimigo_morreu() -> void:
	_vivos -= 1
	restantes_mudou.emit(_vivos + _fila.size())


func _onda_vencida() -> void:
	var bonus := 8 + Jogo.onda * 3
	Jogo.ganhar_ouro(bonus)
	Jogo.ganhar_recurso("madeira", 4 + Jogo.onda)
	Jogo.ganhar_recurso("pedra", 3 + Jogo.onda)
	if Jogo.onda >= 3:
		Jogo.ganhar_recurso("ferro", 1 + Jogo.onda / 3)
	Jogo.frascos = mini(Jogo.frascos + 1, Jogo.frascos_max)
	Jogo.compras_mudaram.emit()
	Jogo.avisar("Onda %d vencida!  +%d de ouro, madeira e pedra, +1 frasco" % [Jogo.onda, bonus], 3.5)
	var j := get_tree().get_first_node_in_group("player")
	if j and j.has_method("curar"):
		j.curar(20)
	_entrar_preparacao(tempo_preparacao)


func _castelo_caiu() -> void:
	estado = "fim"
	estado_mudou.emit(estado, Jogo.onda)
	Jogo.terminar("O castelo caiu na onda %d" % Jogo.onda)


func descricao_proxima() -> String:
	var n := Jogo.onda + 1
	var nomes := []
	for t in tipos_da_onda(n):
		nomes.append(Inimigo.dados_de(t)["nome"])
	var s := "Nv %d  ·  %s" % [nivel_base(n), ", ".join(nomes)]
	if chance_elite(n) > 0.0:
		s += "  ·  Elites %d%%" % int(chance_elite(n) * 100)
	if n % 5 == 0:
		s += "  ·  CHEFE"
	return s
