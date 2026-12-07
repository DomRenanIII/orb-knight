class_name GradeDefesa
extends Node2D
## Grade de construção do modo Defesa, no estilo Clash of Clans:
##  - Tudo é construído em células (56 px). Muros vizinhos se CONECTAM sozinhos.
##  - Os inimigos de chão seguem um "mapa de fluxo" até o castelo. Muros e construções
##    não são intransponíveis: custam caro para atravessar. Se dar a volta for muito longo,
##    o inimigo prefere QUEBRAR o muro no caminho (igual às tropas do Clash).
##  - Se você fechar o castelo, eles têm que derrubar a muralha para entrar.

const CELULA := 56.0
const TAM := 44 # 44x44 células em volta do castelo

var origem := Vector2.ZERO    # canto superior esquerdo da grade (mundo)
var ocupacao := {}            # Vector2i -> Construcao
var bloqueio_cenario := {}    # Vector2i -> true (árvores e pedras)
var castelo: Construcao
var _proximo := {}            # Vector2i -> Vector2i (próxima célula rumo ao castelo)
var _custo := {}
var versao := 0
var _sujo := true
var _t_recalcular := 0.0


func iniciar(centro: Vector2) -> void:
	origem = centro - Vector2(TAM, TAM) * CELULA / 2.0
	origem = (origem / CELULA).floor() * CELULA


func celula_de(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - origem.x) / CELULA), floori((p.y - origem.y) / CELULA))


func centro_da(c: Vector2i) -> Vector2:
	return origem + (Vector2(c) + Vector2(0.5, 0.5)) * CELULA


func dentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < TAM and c.y < TAM


func livre(c: Vector2i) -> bool:
	return dentro(c) and not ocupacao.has(c) and not bloqueio_cenario.has(c)


func ocupar(c: Construcao, celulas: Array) -> void:
	for cel in celulas:
		ocupacao[cel] = c
	c.celulas = celulas
	if not c.destruida.is_connected(_construcao_caiu):
		c.destruida.connect(_construcao_caiu)
	_marcar_sujo()
	_atualizar_muros_em_volta(celulas)


func liberar(c: Construcao) -> void:
	for cel in c.celulas:
		if ocupacao.get(cel) == c:
			ocupacao.erase(cel)
	_marcar_sujo()
	_atualizar_muros_em_volta(c.celulas)


func _construcao_caiu(c) -> void:
	if c == castelo:
		return
	liberar(c)


func marcar_cenario(p: Vector2, raio: float) -> void:
	var c0 := celula_de(p - Vector2(raio, raio))
	var c1 := celula_de(p + Vector2(raio, raio))
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			var c := Vector2i(x, y)
			if dentro(c) and centro_da(c).distance_to(p) < raio + CELULA * 0.4:
				bloqueio_cenario[c] = true
	_marcar_sujo()


func desmarcar_cenario(p: Vector2, raio: float) -> void:
	var c0 := celula_de(p - Vector2(raio, raio))
	var c1 := celula_de(p + Vector2(raio, raio))
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			bloqueio_cenario.erase(Vector2i(x, y))
	_marcar_sujo()


func _marcar_sujo() -> void:
	_sujo = true


func eh_muro(c: Vector2i) -> bool:
	var o = ocupacao.get(c)
	return o != null and is_instance_valid(o) and o.eh_muro()


func mascara_muro(c: Vector2i) -> int:
	var m := 0
	if eh_muro(c + Vector2i(0, -1)): m |= 1
	if eh_muro(c + Vector2i(1, 0)): m |= 2
	if eh_muro(c + Vector2i(0, 1)): m |= 4
	if eh_muro(c + Vector2i(-1, 0)): m |= 8
	return m


func _atualizar_muros_em_volta(celulas: Array) -> void:
	var vistos := {}
	for cel in celulas:
		for d in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var c: Vector2i = cel + d
			if vistos.has(c):
				continue
			vistos[c] = true
			if eh_muro(c):
				ocupacao[c].atualizar_conexoes(mascara_muro(c))


# ------------------------------------------------------------------ mapa de fluxo (Dijkstra a partir do castelo)
func _process(delta: float) -> void:
	_t_recalcular -= delta
	if _sujo and _t_recalcular <= 0.0:
		_sujo = false
		_t_recalcular = 0.2
		recalcular()


func _custo_celula(c: Vector2i) -> float:
	if bloqueio_cenario.has(c):
		return INF
	var o = ocupacao.get(c)
	if o == null or not is_instance_valid(o) or o.destruido:
		return 1.0
	if o == castelo:
		return 0.0
	if o.tipo == "armadilha":
		return 1.0
	# custo proporcional à vida: muro fraco é atravessado (quebrado), muralha forte faz dar a volta
	return 4.0 + o.vida_atual / 12.0


func recalcular() -> void:
	if castelo == null:
		return
	_custo.clear()
	_proximo.clear()
	var hc: Array[float] = [] # heap binária de custos
	var hn: Array[Vector2i] = []
	for cel in castelo.celulas:
		_custo[cel] = 0.0
		_push(hc, hn, 0.0, cel)
	var vizinhos := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	while not hc.is_empty():
		var cc: float = hc[0]
		var cel: Vector2i = hn[0]
		_pop(hc, hn)
		if cc > _custo.get(cel, INF):
			continue
		for d in vizinhos:
			var n: Vector2i = cel + d
			if not dentro(n):
				continue
			# diagonal só se os dois lados estiverem livres (não corta quina de muro)
			if d.x != 0 and d.y != 0:
				if _custo_celula(cel + Vector2i(d.x, 0)) > 1.0 or _custo_celula(cel + Vector2i(0, d.y)) > 1.0:
					continue
			var cn := _custo_celula(n)
			if cn == INF:
				continue
			var passo := (1.414 if d.x != 0 and d.y != 0 else 1.0) * maxf(cn, 1.0)
			var novo := cc + passo
			if novo < _custo.get(n, INF):
				_custo[n] = novo
				_proximo[n] = cel
				_push(hc, hn, novo, n)
	versao += 1


func _push(hc: Array[float], hn: Array[Vector2i], c: float, n: Vector2i) -> void:
	hc.append(c)
	hn.append(n)
	var i := hc.size() - 1
	while i > 0:
		var pai := (i - 1) >> 1
		if hc[pai] <= hc[i]:
			break
		var tc := hc[pai]; hc[pai] = hc[i]; hc[i] = tc
		var tn := hn[pai]; hn[pai] = hn[i]; hn[i] = tn
		i = pai


func _pop(hc: Array[float], hn: Array[Vector2i]) -> void:
	var ultimo := hc.size() - 1
	hc[0] = hc[ultimo]
	hn[0] = hn[ultimo]
	hc.pop_back()
	hn.pop_back()
	var n := hc.size()
	var i := 0
	while true:
		var e := i * 2 + 1
		if e >= n:
			break
		var m := e
		if e + 1 < n and hc[e + 1] < hc[e]:
			m = e + 1
		if hc[i] <= hc[m]:
			break
		var tc := hc[m]; hc[m] = hc[i]; hc[i] = tc
		var tn := hn[m]; hn[m] = hn[i]; hn[i] = tn
		i = m


## Para onde o inimigo deve andar e o que ele deve atacar no caminho.
## Retorna {"ponto": Vector2, "bloqueio": Construcao ou null}
func guia(p: Vector2) -> Dictionary:
	var c := celula_de(p)
	if not dentro(c) or not _proximo.has(c):
		var o = ocupacao.get(c)
		if o != null and is_instance_valid(o) and not o.destruido and o != castelo and o.tipo != "armadilha":
			return {"ponto": p, "bloqueio": o}
		return {"ponto": castelo.global_position if castelo else p, "bloqueio": null}
	var prox: Vector2i = _proximo[c]
	var o2 = ocupacao.get(prox)
	if o2 != null and is_instance_valid(o2) and not o2.destruido and o2.tipo != "armadilha":
		return {"ponto": centro_da(prox), "bloqueio": o2}
	return {"ponto": centro_da(prox), "bloqueio": null}


## Muro mais próximo que cerca o castelo (para o Sapador)
func muro_mais_proximo(p: Vector2):
	var melhor = null
	var md := INF
	for c in ocupacao:
		var o = ocupacao[c]
		if o != null and is_instance_valid(o) and not o.destruido and o.eh_muro():
			var d := centro_da(c).distance_squared_to(p)
			if d < md:
				md = d
				melhor = o
	return melhor
