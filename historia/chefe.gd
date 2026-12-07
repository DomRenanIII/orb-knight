class_name Chefe
extends Inimigo
## Chefes do modo história, com padrões de ataque próprios (e fase 2 abaixo de 50% de vida):
##  - A Mãe Podre: salto esmagador (deixa lento), pare filhotes de slime.
##  - O Guardião Juramentado: esmagada em área, chuva de pedras com aviso, investida.
##  - Bispo Caliban: anel de maldições, invoca espectros, raio do Eclipse, se teleporta na fase 2.

signal chefe_morto(chefe)

var ativo := false
var fase := 1
var _t_padrao := 2.0
var _ocupado := false
var _filhos: Array = []


func _ready() -> void:
	super._ready()
	add_to_group("chefes")
	_barra.visible = false


func ativar() -> void:
	ativo = true
	_t_padrao = 1.5


func _escolher_alvo():
	if not ativo or Jogo.em_dialogo:
		return null
	if _jogador == null or not is_instance_valid(_jogador):
		_jogador = get_tree().get_first_node_in_group("player")
	return _jogador if (_jogador and not _jogador.morto) else null


func _tentar_atacar(alvo) -> void:
	if not ativo or alvo == null or _ocupado or morto:
		return
	if fase == 1 and vida_atual < vida_maxima * 0.5:
		fase = 2
		velocidade *= 1.3
		_sprite.modulate = Color(1.25, 0.85, 0.85)
		Jogo.avisar("%s está furioso!" % dados["nome"], 2.0)
	_t_padrao -= get_physics_process_delta_time()
	# contato também machuca
	if _t_ataque <= 0.0 and global_position.distance_to(alvo.global_position) < dados["raio"] * dados["escala"] + 30.0:
		_t_ataque = 1.0
		_jogador.receber_ataque(dano_contato * 0.5, global_position, {"empurrao": 420.0})
	if _t_padrao > 0.0:
		return
	_ocupado = true
	match tipo:
		"mae_podre":
			if randf() < 0.35 and _filhos.size() < 6:
				await _parir()
			else:
				await _salto(alvo)
		"guardiao":
			var r := randf()
			if r < 0.4:
				await _esmagar_area(alvo)
			elif r < 0.75:
				await _chuva_de_pedras(alvo)
			else:
				await _investida(alvo)
		"bispo":
			var r2 := randf()
			if r2 < 0.4:
				await _anel_maldicao()
			elif r2 < 0.65 and get_tree().get_nodes_in_group("inimigos").size() < 6:
				await _invocar()
			else:
				await _raio_eclipse(alvo)
			if fase == 2 and randf() < 0.5:
				await _teleporte(alvo)
	_t_padrao = (2.2 if fase == 1 else 1.4) * randf_range(0.8, 1.2)
	_ocupado = false


func _aviso_em(p: Vector2, escala: float, duracao: float) -> void:
	var a := Efeito.criar(get_parent(), "aviso", p, escala, 0)
	if a:
		a.speed_scale = 0.4 / maxf(duracao, 0.1)


func _espera(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


# ------------------------------------------------------------------ Mãe Podre
func _salto(alvo) -> void:
	var destino: Vector2 = alvo.global_position
	_aviso_em(destino + Vector2(0, 10), 2.4, 0.8)
	_sprite.play("ataque")
	_atacando = true
	await _espera(0.35)
	var inicio := global_position
	var tw := create_tween()
	tw.tween_method(func(u: float):
		global_position = inicio.lerp(destino, u)
		_sprite.position.y = -10 * dados["escala"] - sin(u * PI) * 120.0, 0.0, 1.0, 0.55)
	await tw.finished
	_atacando = false
	_impacto(destino, 150.0, dano_contato, {"empurrao": 650.0, "lento": [0.5, 2.5]})
	_sacudir(10.0)


func _parir() -> void:
	_sprite.play("ataque")
	_atacando = true
	await _espera(0.6)
	for i in 3:
		var s := Inimigo.new()
		s.tipo = "slime"
		s.nivel = 2 + fase
		s.casa = global_position
		s.position = global_position + Vector2.from_angle(TAU * i / 3.0) * 90.0
		get_parent().add_child(s)
		_filhos.append(s)
		s.tree_exiting.connect(func(): _filhos.erase(s))
	_atacando = false


# ------------------------------------------------------------------ Guardião
func _esmagar_area(alvo) -> void:
	_aviso_em(global_position + Vector2(0, 20), 3.6, 0.8)
	_sprite.play("ataque")
	_atacando = true
	await _espera(0.8)
	_atacando = false
	_impacto(global_position, 190.0, dano_contato + (_jogador.vida_maxima * 0.25 if _jogador else 0.0), {"empurrao": 700.0, "atordoar": 0.7})
	_sacudir(12.0)


func _chuva_de_pedras(alvo) -> void:
	_sprite.play("ataque")
	var pontos := []
	for i in (5 if fase == 1 else 8):
		var p: Vector2 = alvo.global_position + Vector2(randf_range(-180, 180), randf_range(-140, 140))
		pontos.append(p)
		_aviso_em(p, 1.3, 1.0)
	await _espera(1.0)
	for p in pontos:
		Efeito.criar(get_parent(), "explosao", p, 1.3)
		_impacto(p, 60.0, dano_contato * 0.7, {"empurrao": 300.0})
	_sacudir(6.0)


func _investida(alvo) -> void:
	var dir: Vector2 = global_position.direction_to(alvo.global_position)
	_sprite.modulate = Color(1.6, 0.7, 0.6)
	await _espera(0.55)
	_sprite.modulate = Color.WHITE if fase == 1 else Color(1.25, 0.85, 0.85)
	var t := 0.0
	while t < 0.7 and not morto:
		var d := get_physics_process_delta_time()
		t += d
		velocity = dir * 620.0
		move_and_slide()
		if _jogador and global_position.distance_to(_jogador.global_position) < 70.0 * dados["escala"] * 0.6:
			_jogador.receber_ataque(dano_contato, global_position, {"empurrao": 800.0})
			break
		await get_tree().physics_frame
	_sacudir(5.0)


# ------------------------------------------------------------------ Bispo
func _anel_maldicao() -> void:
	_sprite.play("ataque")
	_atacando = true
	await _espera(0.5)
	var n := 10 if fase == 1 else 16
	for i in n:
		var a := TAU * i / n + randf() * 0.2
		var alvo_fake := Node2D.new()
		get_parent().add_child(alvo_fake)
		alvo_fake.global_position = global_position + Vector2.from_angle(a) * 900.0
		var p := Projetil.maldicao(get_parent(), global_position + Vector2(0, 20), alvo_fake, int(dano_contato * 0.5),
			{"maldicao": [1.6, 0.75, 4.0], "empurrao": 160.0})
		p.velocidade = 230.0
		p.alcance = 900.0
		get_tree().create_timer(5.0).timeout.connect(alvo_fake.queue_free)
	_atacando = false


func _invocar() -> void:
	_sprite.play("ataque")
	_atacando = true
	await _espera(0.7)
	for i in (2 if fase == 1 else 3):
		var e := Inimigo.new()
		e.tipo = "espectro"
		e.nivel = 4
		e.casa = global_position
		e.position = global_position + Vector2(randf_range(-160, 160), randf_range(80, 160))
		get_parent().add_child(e)
	_atacando = false


func _raio_eclipse(alvo) -> void:
	var dir: Vector2 = global_position.direction_to(alvo.global_position)
	# aviso em linha
	for k in 8:
		_aviso_em(global_position + dir * (60.0 + k * 70.0), 1.1, 0.9)
	_sprite.play("ataque")
	_atacando = true
	await _espera(0.9)
	var linha := Line2D.new()
	linha.width = 34.0
	linha.default_color = Color(1.0, 0.25, 0.45, 0.85)
	linha.points = [Vector2.ZERO, dir * 620.0]
	linha.z_index = 6
	add_child(linha)
	var tw := create_tween()
	tw.tween_property(linha, "width", 4.0, 0.4)
	tw.tween_callback(linha.queue_free)
	if _jogador and not _jogador.morto:
		var rel: Vector2 = _jogador.global_position - global_position
		var proj := rel.dot(dir)
		if proj > 0.0 and proj < 640.0 and absf(rel.cross(dir)) < 40.0:
			_jogador.receber_ataque(dano_contato * 1.4, global_position, {"empurrao": 500.0, "maldicao": [1.8, 0.7, 5.0]})
	_sacudir(8.0)
	_atacando = false


func _teleporte(alvo) -> void:
	_sprite.modulate.a = 0.2
	await _espera(0.25)
	global_position = alvo.global_position + Vector2.from_angle(randf() * TAU) * 260.0
	Efeito.criar(get_parent(), "nova_gelo", global_position, 1.0, 0)
	_sprite.modulate.a = 1.0


# ------------------------------------------------------------------ util
func _impacto(p: Vector2, raio: float, dano: float, efeitos: Dictionary) -> void:
	Efeito.criar(get_parent(), "poeira", p + Vector2(-30, 10), 2.5, 0)
	Efeito.criar(get_parent(), "poeira", p + Vector2(30, 10), 2.5, 0)
	if _jogador and not _jogador.morto and _jogador.global_position.distance_to(p) < raio:
		_jogador.receber_ataque(dano, p, efeitos)


func _sacudir(forca: float) -> void:
	if _jogador and _jogador.has_method("_sacudir_camera"):
		_jogador._sacudir_camera(forca)


func receber_dano(valor: int, origem: Vector2 = Vector2.INF, efeitos := {}) -> void:
	# chefes não são empurrados nem interrompidos
	if morto:
		return
	if efeitos.has("lento"):
		_lento = maxf(_lento, efeitos["lento"] * 0.5)
	if efeitos.has("queimar"):
		_queimando = maxf(_queimando, efeitos["queimar"])
	_tirar_vida(valor, Color(1, 0.95, 0.5))
	_sprite.self_modulate = Color(2, 2, 2)
	create_tween().tween_property(_sprite, "self_modulate", Color.WHITE, 0.12)


func morrer() -> void:
	if morto:
		return
	for f in _filhos:
		if is_instance_valid(f) and not f.morto:
			f.morrer()
	super.morrer()
	chefe_morto.emit(self)
