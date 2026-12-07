class_name Construtor
extends Node2D
## Construção em grade (estilo Clash of Clans).
## Teclas 1-8 (ou clique na barra) escolhem a defesa. Clique no chão para construir.
## MUROS: segure o botão e ARRASTE para levantar uma fileira inteira; muros vizinhos se conectam.
## Colocar Muro de Pedra/Espinhos em cima de uma Paliçada troca (reforça) o muro.
## 9 repara o castelo. Botão direito / ESC cancela.

signal selecao_mudou(id: String)

const RAIO_MAX := 820.0

var gerenciador: GerenciadorOndas
var grade: GradeDefesa
var tipo_atual := ""
var _fantasma: Sprite2D
var _alcance: Node2D
var _valido := false
var _arrastando := false
var _inicio_arrasto := Vector2i.ZERO
var _ultima_celula := Vector2i(-999, -999)


func _ready() -> void:
	z_index = 8
	_fantasma = Sprite2D.new()
	_fantasma.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fantasma.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	_fantasma.visible = false
	add_child(_fantasma)
	_alcance = Node2D.new()
	_alcance.draw.connect(_desenhar_alcance)
	add_child(_alcance)


func _unhandled_input(event: InputEvent) -> void:
	if Jogo.partida_acabou or get_tree().paused:
		return
	for i in 8:
		if event.is_action_pressed("construir_%d" % (i + 1)):
			var lista := Loja.defesas_liberadas()
			if i < lista.size():
				selecionar(lista[i]["id"])
			else:
				Jogo.avisar("Desbloqueie mais defesas na loja (TAB)", 1.8)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("construir_9"):
		reparar_castelo()
	elif tipo_atual != "" and (event.is_action_pressed("cancelar") or
			(event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT)):
		cancelar()
		get_viewport().set_input_as_handled()
	elif tipo_atual != "" and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_arrastando = true
			_inicio_arrasto = grade.celula_de(get_global_mouse_position())
			_ultima_celula = Vector2i(-999, -999)
			_colocar_na(_inicio_arrasto, true)
		else:
			_arrastando = false
		get_viewport().set_input_as_handled()


func selecionar(id: String) -> void:
	if tipo_atual == id:
		cancelar()
		return
	var d := Loja.defesa(id)
	if d.is_empty() or not Loja.liberada(id):
		return
	if not Jogo.tem_recursos(d["custo"]):
		Jogo.avisar("Falta material: %s custa %s" % [d["nome"], Jogo.texto_custo(d["custo"])], 2.0)
		return
	tipo_atual = id
	Jogo.construindo = true
	var t: Dictionary = Construcao.TIPOS[id]
	_fantasma.texture = Quadros.primeiro("res://construcoes/" + t["tira"], t["tam"])
	_fantasma.offset = Vector2(0, t["sprite_y"] / Jogo.ESCALA_PIXEL)
	_fantasma.visible = true
	_alcance.queue_redraw()
	selecao_mudou.emit(id)
	if t.get("muro", false):
		Jogo.avisar("Clique e ARRASTE para levantar o muro. Feche o castelo para os inimigos terem que quebrar a muralha!", 3.0)


func cancelar() -> void:
	tipo_atual = ""
	_arrastando = false
	_fantasma.visible = false
	_alcance.queue_redraw()
	selecao_mudou.emit("")
	await get_tree().process_frame
	Jogo.construindo = false


func _process(_delta: float) -> void:
	if tipo_atual == "" or grade == null:
		return
	var c := grade.celula_de(get_global_mouse_position())
	var p := grade.centro_da(c)
	_fantasma.global_position = p
	_alcance.global_position = p
	_valido = _celula_valida(c)
	_fantasma.modulate = Color(0.6, 1.4, 0.6, 0.75) if _valido else Color(1.6, 0.4, 0.4, 0.6)
	if _arrastando and Construcao.TIPOS[tipo_atual].get("muro", false) and c != _ultima_celula:
		# trava no eixo dominante para fazer linhas retas
		var alvo := c
		if absi(c.x - _inicio_arrasto.x) >= absi(c.y - _inicio_arrasto.y):
			alvo.y = _inicio_arrasto.y
		else:
			alvo.x = _inicio_arrasto.x
		var passos := maxi(absi(alvo.x - _inicio_arrasto.x), absi(alvo.y - _inicio_arrasto.y))
		for i in passos + 1:
			var t := float(i) / maxf(passos, 1)
			var cel := Vector2i(roundi(lerpf(_inicio_arrasto.x, alvo.x, t)), roundi(lerpf(_inicio_arrasto.y, alvo.y, t)))
			_colocar_na(cel, false)
		_ultima_celula = c


func _desenhar_alcance() -> void:
	if tipo_atual == "":
		return
	var a: float = Construcao.TIPOS[tipo_atual].get("alcance", 0.0)
	if a > 0.0:
		_alcance.draw_circle(Vector2.ZERO, a, Color(1, 0.9, 0.5, 0.08))
		_alcance.draw_arc(Vector2.ZERO, a, 0, TAU, 64, Color(1, 0.9, 0.5, 0.5), 2.0)


func _celula_valida(c: Vector2i) -> bool:
	if grade == null or gerenciador == null or gerenciador.castelo == null:
		return false
	if not grade.dentro(c) or grade.bloqueio_cenario.has(c):
		return false
	if grade.centro_da(c).distance_to(gerenciador.castelo.global_position) > RAIO_MAX:
		return false
	var o = grade.ocupacao.get(c)
	if o != null and is_instance_valid(o):
		# reforçar muro: pode trocar um muro por outro tipo de muro
		return o.eh_muro() and Construcao.TIPOS[tipo_atual].get("muro", false) and o.tipo != tipo_atual
	var j := get_tree().get_first_node_in_group("player") as Node2D
	if j and tipo_atual != "armadilha" and grade.celula_de(j.global_position) == c:
		return false
	return true


func _colocar_na(c: Vector2i, avisar_erro: bool) -> void:
	if not _celula_valida(c):
		if avisar_erro:
			Jogo.avisar("Não dá pra construir aí", 1.2)
		return
	var custo: Dictionary = Loja.defesa(tipo_atual)["custo"]
	if not Jogo.gastar_recursos(custo):
		if avisar_erro or _arrastando:
			Jogo.avisar("Falta material (%s)" % Jogo.texto_custo(custo), 1.5)
		_arrastando = false
		return
	var antigo = grade.ocupacao.get(c)
	if antigo != null and is_instance_valid(antigo):
		grade.liberar(antigo)
		antigo.queue_free()
	var nova := Construcao.criar(get_parent(), tipo_atual, grade.centro_da(c))
	grade.ocupar(nova, [c])
	if not Jogo.tem_recursos(custo):
		cancelar()


func reparar_castelo() -> void:
	if gerenciador == null or gerenciador.castelo == null or gerenciador.castelo.destruido:
		return
	var c := gerenciador.castelo
	if c.vida_atual >= c.vida_maxima:
		Jogo.avisar("O castelo já está inteiro!", 1.5)
		return
	if not Jogo.gastar_recursos(Loja.REPARO_CUSTO):
		Jogo.avisar("Reparar custa %s" % Jogo.texto_custo(Loja.REPARO_CUSTO), 1.5)
		return
	c.reparar(Loja.REPARO_VALOR)
