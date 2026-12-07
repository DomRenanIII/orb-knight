extends CharacterBody2D
## O Orb! Cavaleiro (espada) ou Mago (chapéu + cajado).
## XP -> pontos da árvore de habilidades · Ouro -> armas, equipamentos e defesas (menu TAB).
## Pode sofrer efeitos dos inimigos: lentidão, sangramento, maldição (recarga maior) e atordoamento.

signal vida_atualizada(vida_atual, vida_maxima)
signal xp_atualizada(xp_atual, xp_necessario)
signal nivel_atualizado(nivel)
signal atributos_atualizados
signal status_mudou(lista)
signal estamina_mudou(atual, maxima)
signal interacao_mudou(texto)
signal jogador_morreu

const DIRECOES := ["baixo", "cima", "direita", "esquerda"]

const CLASSES := {
	"cavaleiro": {"vida": 120, "velocidade": 205.0, "dano": 3, "recarga_ataque": 0.36, "recarga_especial": 5.0},
	"mago": {"vida": 85, "velocidade": 195.0, "dano": 3, "recarga_ataque": 0.42, "recarga_especial": 7.0},
}

@export var classe_forcada := ""

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var classe := "cavaleiro"
var vida_maxima := 100
var vida_atual := 100.0
var velocidade := 200.0
var dano := 3
var recarga_ataque := 0.4
var recarga_especial := 4.0
var morto := false

# XP / nível / habilidades
var nivel := 1
var xp_atual := 0
var xp_necessario := 40
var pontos := 0
var habilidades := {} # id -> grau (1..3)
var stats := {}       # Força, Rúnico, Defesa, Vitalidade, Sorte, Recarga (equipamento + alma)

# POSSESSÃO (forma sombria): a barra de Fúria enche lutando; cheia, Q transforma o Orb
signal furia_mudou(valor, possuido)
var furia := 0.0
var possuido := false
var _t_possessao := 0.0
var _dur_possessao := 10.0
var _aura: CPUParticles2D
var _luz_furia: PointLight2D
var mods := {}        # soma dos efeitos das habilidades e itens
var _ja_reviveu := false

# efeitos negativos: nome -> {tempo, ...}
var status := {}
var _t_sangue := 0.0

# estamina (soulslike): atacar, rolar e usar especial gastam
var estamina := 100.0
var estamina_max := 100.0
var _t_folego := 0.0
var _rolando := false
var _t_rolar := 0.0
var _dir_rolagem := Vector2.ZERO
var _minerando := false
var _alvo_mineracao: Recurso = null
var _t_minerar := 0.0
var _interagivel = null
var _feixe: Line2D
const CUSTO := {"ataque_cavaleiro": 14.0, "ataque_mago": 11.0, "especial": 30.0, "rolar": 24.0}

var ultima_direcao := "baixo"
var _atacando := false
var _usando_especial := false
var _tomando_dano := false
var _invencivel := 0.0
var _t_ataque := 0.0
var _t_especial := 0.0
var _t_dash := 0.0
var _dash_vel := Vector2.ZERO
var _empurrao := Vector2.ZERO
var _mirar := Vector2.ZERO
var _golpes_feitos := 0
var _ultimo_quadro_andar := -1
var _t_regen := 0.0


func _ready() -> void:
	add_to_group("player")
	classe = classe_forcada if classe_forcada != "" else Jogo.classe
	var base: Dictionary = CLASSES.get(classe, CLASSES["cavaleiro"])
	vida_maxima = base["vida"]
	velocidade = base["velocidade"]
	dano = base["dano"]
	recarga_ataque = base["recarga_ataque"]
	recarga_especial = base["recarga_especial"]
	vida_atual = vida_maxima
	if Jogo.modo != "defesa":
		Jogo.aplicar_save_no_jogador(self)
	recalcular_mods()
	vida_atual = vida_maxima
	if not Jogo.transicao.is_empty():
		# passando de cena (entrar/sair de masmorra, próximo andar): mantém vida e frascos
		vida_atual = clampf(Jogo.transicao.get("vida", vida_maxima), 1.0, vida_maxima)
		Jogo.frascos = mini(int(Jogo.transicao.get("frascos", Jogo.frascos)), Jogo.frascos_max)
		Jogo.transicao = {}
	montar_animacoes()
	sprite.frame_changed.connect(_quadro_mudou)
	sprite.animation_finished.connect(_animacao_terminou)
	sprite.play("idle")
	Jogo.compras_mudaram.connect(_compras_mudaram)
	await get_tree().process_frame
	_emitir_tudo()


func montar_animacoes() -> void:
	var pasta := Jogo.pasta_sprites() if Jogo.classe == classe else "res://personagem/orb/" + classe
	if possuido:
		pasta = "res://personagem/orb/%s_furia" % classe
	var cav := classe == "cavaleiro"
	var anims := {
		"idle": ["idle.png", 10.0, true],
		"especial": ["especial.png", 26.0 if cav else 22.0, false],
		"dano": ["dano.png", 16.0, false],
		"morte": ["morte.png", 12.0, false],
		"rolar": ["rolar.png", 26.0, false],
	}
	if not cav:
		anims["canalizar"] = ["canalizar.png", 12.0, true]
	for d in DIRECOES:
		anims["andar_" + d] = ["andar_%s.png" % d, 20.0, true]
		anims["ataque_" + d] = ["ataque_%s.png" % d, 26.0 if cav else 24.0, false]
	var anim_atual := sprite.animation
	var q := sprite.frame
	sprite.sprite_frames = Quadros.criar(pasta, anims, Vector2i(100, 100))
	sprite.scale = Vector2.ONE * Jogo.ESCALA_PIXEL
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sprite.sprite_frames.has_animation(anim_atual):
		sprite.play(anim_atual)
		sprite.frame = q


func _emitir_tudo() -> void:
	vida_atualizada.emit(vida_atual, vida_maxima)
	xp_atualizada.emit(xp_atual, xp_necessario)
	nivel_atualizado.emit(nivel)
	atributos_atualizados.emit()
	status_mudou.emit(status)


# ------------------------------------------------------------------ habilidades e itens
func recalcular_mods() -> void:
	var antes_vida := vida_maxima
	mods = {}
	# árvore de habilidades: cada grau soma o efeito de novo
	for id in habilidades:
		var d := Habilidades.dados(classe, id)
		var g := Habilidades.grau(habilidades, id)
		for k in d.get("efeito", {}):
			mods[k] = mods.get(k, 0.0) + d["efeito"][k] * g
	# equipamento + atributos de alma (God of War / Dark Souls)
	var eq := Jogo.equipado if Jogo.classe == classe else {"arma": "espada0" if classe == "cavaleiro" else "cajado0"}
	var st := Equip.stats_totais(eq)
	var der := Equip.derivados(st, classe)
	stats = st
	mods["dano"] = mods.get("dano", 0.0) + der["dano"]
	mods["reducao"] = mods.get("reducao", 0.0) + der["reducao"]
	mods["vida"] = mods.get("vida", 0.0) + der["vida"]
	mods["critico"] = mods.get("critico", 0.0) + der["critico"]
	mods["recarga_especial"] = mods.get("recarga_especial", 0.0) + der["recarga"]
	mods["especial_mult"] = der["especial"]
	mods["essencia"] = der["essencia"]
	var ef := Equip.efeitos_totais(eq)
	for k in ef:
		mods[k] = mods.get(k, 0.0) + ef[k]
	estamina_max = 100.0 + mods.get("estamina", 0.0) + int(Jogo.atributos.get("folego", 0)) * 8.0
	estamina = minf(estamina, estamina_max)
	var base: Dictionary = CLASSES.get(classe, CLASSES["cavaleiro"])
	vida_maxima = int(base["vida"] + mods.get("vida", 0.0))
	if vida_maxima > antes_vida:
		vida_atual += vida_maxima - antes_vida
	vida_atual = minf(vida_atual, vida_maxima)
	vida_atualizada.emit(vida_atual, vida_maxima)
	estamina_mudou.emit(estamina, estamina_max)


func _compras_mudaram() -> void:
	recalcular_mods()
	montar_animacoes()


func aprender(id: String) -> bool:
	var d := Habilidades.dados(classe, id)
	if d.is_empty() or Habilidades.estado(classe, id, habilidades, nivel) != "disponivel":
		return false
	var c := Habilidades.custo(classe, id, habilidades)
	if pontos < c:
		return false
	pontos -= c
	habilidades[id] = Habilidades.grau(habilidades, id) + 1
	recalcular_mods()
	atributos_atualizados.emit()
	return true


func dano_total() -> int:
	var d := float(dano + int(mods.get("dano", 0.0)))
	if possuido:
		d *= 1.5 + mods.get("furia_dano", 0.0)
	return int(round(d))


func _mult_recarga() -> float:
	var m := 1.0
	if status.has("maldicao"):
		m *= status["maldicao"]["mult"]
	return m


func _calcular_dano_saida(alvo) -> int:
	var d := float(dano_total())
	if randf() < mods.get("critico", 0.0):
		d *= 2.0
	if mods.get("execucao", 0.0) > 0.0 and alvo != null and alvo.vida_atual < alvo.vida_maxima * 0.25:
		d *= 3.0
	return int(round(d))


func _aplicar_golpe(alvo, valor: int, origem: Vector2) -> void:
	var efeitos := {}
	if mods.get("arma_lentidao", 0.0) > 0.0:
		efeitos["lento"] = 1.6
	if mods.get("arma_queimar", 0.0) > 0.0:
		efeitos["queimar"] = 3.0
	alvo.receber_dano(valor, origem, efeitos)
	if mods.get("golpe_roxo", 0.0) > 0.0 or possuido:
		var fx := Efeito.criar(get_parent(), "impacto", alvo.global_position + Vector2(randf_range(-8, 8), -10), 1.3, 6)
		if fx:
			fx.modulate = Color(0.75, 0.4, 1.6)
	ganhar_furia(valor * 1.1)
	var roubo: float = mods.get("roubo", 0.0) + ((0.08 + mods.get("furia_roubo", 0.0)) if possuido else 0.0)
	if roubo > 0.0:
		curar(maxf(1.0, valor * roubo), false)


# ------------------------------------------------------------------ entrada
func _unhandled_input(event: InputEvent) -> void:
	if morto or Jogo.partida_acabou or get_tree().paused or Jogo.em_dialogo:
		return
	if event.is_action_pressed("interagir"):
		interagir()
		return
	if event.is_action_released("interagir"):
		parar_mineracao()
		return
	var do_mouse := event is InputEventMouseButton
	if do_mouse and Jogo.construindo:
		return
	if event.is_action_pressed("ataque"):
		_mirar = (get_global_mouse_position() - global_position) if do_mouse else Vector2.ZERO
		atacar()
	elif event.is_action_pressed("especial"):
		usar_especial()
	elif event.is_action_pressed("dash"):
		rolar()
	elif event.is_action_pressed("pocao"):
		usar_pocao()
	elif event.is_action_pressed("furia"):
		possuir()


# ------------------------------------------------------------------ movimento
func _physics_process(delta: float) -> void:
	var mr := _mult_recarga()
	_t_ataque = maxf(0.0, _t_ataque - delta / mr)
	_t_especial = maxf(0.0, _t_especial - delta / mr)
	_t_dash = maxf(0.0, _t_dash - delta)
	_processar_status(delta)
	if _invencivel > 0.0:
		_invencivel -= delta
		sprite.modulate.a = 0.5 if int(_invencivel * 16.0) % 2 == 0 else 1.0
		if _invencivel <= 0.0:
			sprite.modulate.a = 1.0
	if morto:
		velocity = velocity.move_toward(Vector2.ZERO, 900 * delta)
		move_and_slide()
		return
	# fôlego (estamina) volta depois de um instante sem gastar
	_t_folego -= delta
	if _t_folego <= 0.0 and estamina < estamina_max:
		estamina = minf(estamina_max, estamina + 48.0 * delta * (0.5 if status.has("maldicao") else 1.0))
		estamina_mudou.emit(estamina, estamina_max)
	_procurar_interagivel()
	if _minerando:
		_processar_mineracao(delta)
	_vigiar_travas(delta)
	if possuido:
		_t_possessao -= delta
		furia = maxf(0.0, 100.0 * _t_possessao / _dur_possessao)
		furia_mudou.emit(furia, true)
		if _t_possessao <= 0.0:
			_fim_possessao()
	if Jogo.em_dialogo:
		velocity = Vector2.ZERO
		_rolando = false
		_atacando = false
		_usando_especial = false
		_tomando_dano = false
		_tocar("idle")
		return
	if _rolando:
		velocity = _dir_rolagem * 560.0 * (1.0 - clampf(float(sprite.frame) / 10.0, 0.0, 0.7))
		move_and_slide()
		return
	# regeneração
	if mods.get("regen", 0.0) > 0.0 and vida_atual < vida_maxima:
		_t_regen += delta
		if _t_regen >= 1.0 / mods["regen"]:
			_t_regen = 0.0
			curar(1, false)

	if not Jogo.construindo and Input.is_action_pressed("ataque") and not _atacando and _t_ataque <= 0.0 \
			and not _minerando and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_mirar = Vector2.ZERO
		atacar()

	var entrada := Input.get_vector("esquerda", "direita", "cima", "baixo")
	if status.has("atordoado"):
		entrada = Vector2.ZERO
	var alvo := entrada * velocidade * fator_velocidade()
	if _atacando or _usando_especial:
		alvo *= 0.4
	if _minerando:
		alvo = Vector2.ZERO
	var acel := 2400.0 if entrada != Vector2.ZERO else 2800.0
	velocity = velocity.move_toward(alvo, acel * delta) + _empurrao + _dash_vel
	_empurrao = _empurrao.move_toward(Vector2.ZERO, 1500 * delta)
	_dash_vel = _dash_vel.move_toward(Vector2.ZERO, 4200 * delta)
	move_and_slide()
	velocity -= _empurrao + _dash_vel

	# inclinação suave na direção do movimento (deixa o andar mais vivo)
	var inclina := clampf(velocity.x / maxf(velocidade, 1.0), -1.0, 1.0) * 0.07
	sprite.rotation = lerpf(sprite.rotation, inclina, minf(1.0, delta * 10.0))

	if _atacando or _usando_especial or _tomando_dano:
		return
	if _minerando:
		if classe == "mago":
			_tocar("canalizar")
		return
	if entrada.length() > 0.1:
		ultima_direcao = _direcao_de(entrada)
		_tocar("andar_" + ultima_direcao)
	else:
		_tocar("idle")


func fator_velocidade() -> float:
	var f: float = 1.0 + mods.get("velocidade", 0.0) + (0.15 if possuido else 0.0)
	if status.has("lento"):
		f *= status["lento"]["fator"]
	if status.has("maldicao"):
		f *= status["maldicao"]["lento"]
	return f


func _direcao_de(v: Vector2) -> String:
	if absf(v.x) > absf(v.y) * 1.05:
		return "direita" if v.x > 0.0 else "esquerda"
	return "baixo" if v.y > 0.0 else "cima"


func _vetor_de(dir: String) -> Vector2:
	match dir:
		"cima": return Vector2.UP
		"direita": return Vector2.RIGHT
		"esquerda": return Vector2.LEFT
	return Vector2.DOWN


func _tocar(nome: String) -> void:
	if sprite.animation != nome:
		var q := sprite.frame
		var era_andar := String(sprite.animation).begins_with("andar_")
		sprite.play(nome)
		if era_andar and nome.begins_with("andar_"):
			sprite.frame = q


# ------------------------------------------------------------------ ações
func atacar() -> void:
	if _atacando or _usando_especial or _t_ataque > 0.0 or morto or status.has("atordoado") or _rolando:
		return
	if not _gastar_estamina(CUSTO["ataque_" + classe]):
		return
	parar_mineracao()
	if _mirar.length() > 4.0:
		ultima_direcao = _direcao_de(_mirar)
	_atacando = true
	_tomando_dano = false
	_golpes_feitos = 0
	_t_ataque = recarga_ataque * (1.0 - mods.get("recarga_ataque", 0.0))
	sprite.play("ataque_" + ultima_direcao)
	sprite.speed_scale = 1.0 / _mult_recarga()


func usar_especial() -> void:
	if _atacando or _usando_especial or _t_especial > 0.0 or morto or status.has("atordoado") or _rolando:
		return
	if not _gastar_estamina(CUSTO["especial"]):
		return
	parar_mineracao()
	_usando_especial = true
	_tomando_dano = false
	_golpes_feitos = 0
	_t_especial = recarga_especial_total()
	sprite.play("especial")


func recarga_especial_total() -> float:
	return recarga_especial * (1.0 - minf(mods.get("recarga_especial", 0.0), 0.6))


## Proteção contra travamento: se alguma animação for trocada no meio (dano, diálogo, troca de arma...),
## o sinal de "terminou" nunca chegava e o estado ficava preso para sempre. Agora cada estado só vale
## enquanto a animação dele estiver tocando, e o rolamento tem um tempo máximo.
func _vigiar_travas(delta: float) -> void:
	var anim := String(sprite.animation)
	if _rolando:
		_t_rolar -= delta
		if anim != "rolar" or _t_rolar <= 0.0 or not sprite.is_playing():
			_rolando = false
			sprite.flip_h = false
	if _atacando and (not anim.begins_with("ataque_") or not sprite.is_playing()):
		_atacando = false
	if _usando_especial and (anim != "especial" or not sprite.is_playing()):
		_usando_especial = false
	if _tomando_dano and (anim != "dano" or not sprite.is_playing()):
		_tomando_dano = false


func usar_dash() -> void:
	if mods.get("dash", 0.0) <= 0.0 or _t_dash > 0.0 or morto or status.has("atordoado"):
		return
	var dir := Input.get_vector("esquerda", "direita", "cima", "baixo")
	if dir == Vector2.ZERO:
		dir = _vetor_de(ultima_direcao)
	_t_dash = 1.4
	_invencivel = maxf(_invencivel, 0.3)
	if classe == "mago":
		# teleporte curto
		Efeito.criar(get_parent(), "impacto", global_position, 1.6)
		var destino := global_position + dir.normalized() * 150.0
		var q := PhysicsRayQueryParameters2D.create(global_position, destino, Jogo.CAMADA_CENARIO | Jogo.CAMADA_CONSTRUCOES)
		var r := get_world_2d().direct_space_state.intersect_ray(q)
		if not r.is_empty():
			destino = r["position"] - dir.normalized() * 24.0
		global_position = destino
		Efeito.criar(get_parent(), "impacto", global_position, 1.6)
	else:
		_dash_vel = dir.normalized() * 900.0
		for i in 3:
			Efeito.criar(get_parent(), "poeira", global_position + Vector2(randf_range(-8, 8), 22), 1.2, 0)


func usar_pocao() -> void:
	if morto or Jogo.frascos <= 0 or vida_atual >= vida_maxima or _rolando:
		return
	Jogo.frascos -= 1
	Jogo.compras_mudaram.emit()
	curar(Loja.POCAO_CURA + mods.get("frasco_cura", 0.0))
	sprite.modulate = Color(1.4, 0.8, 0.8)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.4)
	# poção também tira sangramento
	status.erase("sangramento")
	status_mudou.emit(status)


func _quadro_mudou() -> void:
	var anim := String(sprite.animation)
	var q := sprite.frame
	if anim.begins_with("andar_"):
		if q == 0 and _ultimo_quadro_andar != 0:
			Efeito.criar(get_parent(), "poeira", global_position + Vector2(randf_range(-6, 6), 22), 1.0, 0)
		_ultimo_quadro_andar = q
		return
	if anim.begins_with("ataque_"):
		if classe == "cavaleiro" and q == 4 and _golpes_feitos == 0:
			_golpes_feitos = 1
			_golpe_espada()
		elif classe == "mago" and q == 5 and _golpes_feitos == 0:
			_golpes_feitos = 1
			_lancar_bola_de_fogo()
	elif anim == "especial":
		if classe == "cavaleiro" and (q == 5 or q == 10) and _golpes_feitos < (1 if q == 5 else 2):
			_golpes_feitos += 1
			_giro()
		elif classe == "mago" and q == 7 and _golpes_feitos == 0:
			_golpes_feitos = 1
			_nova_de_gelo()


func _golpe_espada() -> void:
	var frente := _mirar.normalized() if _mirar.length() > 4.0 else _vetor_de(ultima_direcao)
	var alcance: float = 92.0 * (1.0 + mods.get("alcance", 0.0))
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.morto:
			continue
		var rel: Vector2 = e.global_position - global_position
		if rel.length() > alcance:
			continue
		if rel.length() > 26.0 and absf(frente.angle_to(rel)) > deg_to_rad(75):
			continue
		_aplicar_golpe(e, _calcular_dano_saida(e), global_position)
		Efeito.criar(get_parent(), "impacto", e.global_position)


func _giro() -> void:
	var raio: float = 110.0 * (1.0 + mods.get("raio_especial", 0.0))
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.morto:
			continue
		if e.global_position.distance_to(global_position) <= raio:
			_aplicar_golpe(e, int((_calcular_dano_saida(e) + 1) * mods.get("especial_mult", 1.0)), global_position)
			Efeito.criar(get_parent(), "impacto", e.global_position)


func _lancar_bola_de_fogo() -> void:
	var dir := _mirar.normalized() if _mirar.length() > 4.0 else _vetor_de(ultima_direcao)
	var dirs := [dir]
	if mods.get("bola_dupla", 0.0) > 0.0:
		dirs = [dir.rotated(-0.16), dir.rotated(0.16)]
	for d in dirs:
		var p := Projetil.bola_de_fogo(get_parent(), global_position + d * 34.0 + Vector2(0, -6), d, _calcular_dano_saida(null))
		p.raio_area *= 1.0 + mods.get("raio_explosao", 0.0)
		p.perfura = mods.get("arma_perfura", 0.0) > 0.0
		if mods.get("arma_lentidao", 0.0) > 0.0:
			p.efeitos["lento"] = 1.6
		p.dono = self


func _nova_de_gelo() -> void:
	var raio: float = 165.0 * (1.0 + mods.get("raio_especial", 0.0))
	Efeito.criar(get_parent(), "nova_gelo", global_position + Vector2(0, 8), 1.3 * raio / 165.0, 0)
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.morto:
			continue
		if e.global_position.distance_to(global_position) <= raio:
			_aplicar_golpe(e, int((_calcular_dano_saida(e) + 1) * mods.get("especial_mult", 1.0)), global_position)
			if is_instance_valid(e) and e.has_method("congelar"):
				e.congelar(2.5 + mods.get("congelar", 0.0))


func _animacao_terminou() -> void:
	var anim := String(sprite.animation)
	sprite.speed_scale = 1.0
	if anim.begins_with("ataque_"):
		_atacando = false
	elif anim == "especial":
		_usando_especial = false
	elif anim == "dano":
		_tomando_dano = false
	elif anim == "rolar":
		_rolando = false
		sprite.flip_h = false
	elif anim == "morte":
		jogador_morreu.emit()


# ------------------------------------------------------------------ dano e efeitos
## Golpe vindo de um inimigo. efeitos: {empurrao, lento:[fator, tempo], sangramento:[dano, tempo],
## maldicao:[mult_recarga, lento, tempo], atordoar: tempo}
## Retorna o dano que realmente entrou (usado pelo roubo de vida do morcego).
func receber_ataque(valor: float, origem: Vector2, efeitos := {}) -> int:
	if morto or _invencivel > 0.0:
		return 0
	parar_mineracao()
	var red: float = minf(mods.get("reducao", 0.0), 0.6) + (0.25 if possuido else 0.0)
	var real := maxf(1.0, valor * (1.0 - minf(red, 0.75)))
	_perder_vida(real, Color(1, 0.35, 0.3))
	_invencivel = 0.7
	ganhar_furia(real * 1.6)
	if possuido and mods.get("inabalavel", 0.0) > 0.0:
		efeitos = efeitos.duplicate()
		efeitos.erase("atordoar")
		efeitos["empurrao"] = 0.0
	var forca: float = efeitos.get("empurrao", 330.0)
	if origem != Vector2.INF:
		_empurrao = origem.direction_to(global_position) * forca
	if efeitos.has("lento"):
		aplicar_status("lento", efeitos["lento"][1], {"fator": efeitos["lento"][0]})
	if efeitos.has("sangramento"):
		var s: Dictionary = status.get("sangramento", {"dano": 0.0, "acumulos": 0})
		var ac := mini(int(s["acumulos"]) + 1, 3)
		aplicar_status("sangramento", efeitos["sangramento"][1], {"dano": efeitos["sangramento"][0] * ac, "acumulos": ac})
	if efeitos.has("maldicao"):
		var m: Array = efeitos["maldicao"]
		aplicar_status("maldicao", m[2], {"mult": m[0], "lento": m[1]})
	if efeitos.has("atordoar"):
		aplicar_status("atordoado", efeitos["atordoar"], {})
	_sacudir_camera(4.0 + real * 0.15)
	if vida_atual <= 0.0:
		morrer()
		return int(real)
	_despertar_na_historia()
	if not _atacando and not _usando_especial and not _rolando and not possuido:
		_tomando_dano = true
		sprite.play("dano")
	return int(real)


## Compatibilidade: dano simples
func receber_dano(valor: int, origem: Vector2 = Vector2.INF) -> void:
	receber_ataque(valor, origem)


func _perder_vida(valor: float, cor: Color) -> void:
	vida_atual = maxf(0.0, vida_atual - valor)
	vida_atualizada.emit(vida_atual, vida_maxima)
	Efeito.numero(get_parent(), int(ceil(valor)), global_position, cor)


func aplicar_status(nome: String, tempo: float, dados: Dictionary) -> void:
	var d := dados.duplicate()
	d["tempo"] = maxf(tempo, status.get(nome, {}).get("tempo", 0.0))
	d["total"] = maxf(tempo, status.get(nome, {}).get("total", 0.0))
	status[nome] = d
	status_mudou.emit(status)
	_atualizar_cor_status()


func _processar_status(delta: float) -> void:
	if status.is_empty():
		return
	var mudou := false
	for nome in status.keys():
		status[nome]["tempo"] -= delta
		if status[nome]["tempo"] <= 0.0:
			status.erase(nome)
			mudou = true
	if status.has("sangramento") and not morto:
		_t_sangue += delta
		if _t_sangue >= 0.5:
			_t_sangue = 0.0
			_perder_vida(status["sangramento"]["dano"], Color(0.85, 0.1, 0.15))
			Efeito.gotas(get_parent(), "sangue", global_position)
			if vida_atual <= 0.0:
				morrer()
	if status.has("lento") and randf() < delta * 4.0:
		Efeito.gotas(get_parent(), "gosma", global_position + Vector2(randf_range(-14, 14), 0))
	if mudou:
		status_mudou.emit(status)
		_atualizar_cor_status()


func _atualizar_cor_status() -> void:
	var c := Color.WHITE
	if status.has("maldicao"):
		c = Color(0.85, 0.7, 1.15)
	elif status.has("lento"):
		c = Color(0.75, 1.1, 0.75)
	elif status.has("sangramento"):
		c = Color(1.1, 0.75, 0.75)
	sprite.self_modulate = c


func curar(valor: float, mostrar := true) -> void:
	if morto or valor <= 0.0:
		return
	var antes := vida_atual
	vida_atual = minf(vida_atual + valor, vida_maxima)
	vida_atualizada.emit(vida_atual, vida_maxima)
	if mostrar and vida_atual > antes:
		Efeito.numero(get_parent(), "+%d" % int(vida_atual - antes), global_position, Color(0.4, 1, 0.45))


func morrer() -> void:
	if morto:
		return
	if mods.get("reviver", 0.0) > 0.0 and not _ja_reviveu:
		_ja_reviveu = true
		vida_atual = vida_maxima * 0.4
		_invencivel = 2.0
		status.clear()
		status_mudou.emit(status)
		vida_atualizada.emit(vida_atual, vida_maxima)
		Efeito.criar(get_parent(), "nova_gelo", global_position, 1.0, 0)
		Jogo.avisar("Segundo Fôlego!", 2.0)
		return
	morto = true
	_atacando = false
	_usando_especial = false
	sprite.modulate.a = 1.0
	sprite.rotation = 0.0
	_invencivel = 0.0
	sprite.play("morte")


func _sacudir_camera(forca: float) -> void:
	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	if cam.has_method("sacudir"):
		cam.sacudir(forca)
		return
	var tw := create_tween()
	for i in 5:
		tw.tween_property(cam, "offset", Vector2(randf_range(-forca, forca), randf_range(-forca, forca)), 0.03)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.04)


# ------------------------------------------------------------------ XP
func ganhar_xp(valor: int) -> void:
	if morto or valor <= 0:
		return
	xp_atual += valor
	while xp_atual >= xp_necessario:
		xp_atual -= xp_necessario
		nivel += 1
		pontos += 2 if nivel % 5 == 0 else 1
		xp_necessario = ceili(xp_necessario * 1.22 + 8)
		nivel_atualizado.emit(nivel)
		curar(vida_maxima * 0.25)
		Jogo.avisar("Nível %d!  Ponto de habilidade disponível (TAB)" % nivel, 2.5)
		atributos_atualizados.emit()
	xp_atualizada.emit(xp_atual, xp_necessario)


func fracao_especial() -> float:
	var total := recarga_especial_total()
	return 1.0 - (_t_especial / total) if total > 0.0 else 1.0


# ------------------------------------------------------------------ v3: fôlego, rolamento, interação e mineração
func _gastar_estamina(valor: float) -> bool:
	if possuido and mods.get("inabalavel", 0.0) > 0.0:
		return true
	if estamina < valor * 0.5:
		Jogo.avisar("Sem fôlego!", 0.6)
		return false
	estamina = maxf(0.0, estamina - valor)
	_t_folego = 0.6
	estamina_mudou.emit(estamina, estamina_max)
	return true


## SHIFT: rolamento de esquiva (fica invencível no meio do rolamento)
func rolar() -> void:
	if morto or _rolando or _atacando or _usando_especial or status.has("atordoado"):
		return
	if mods.get("dash", 0.0) > 0.0 and classe == "mago":
		usar_dash() # Passo Arcano: teleporte
		return
	if not _gastar_estamina(CUSTO["rolar"]):
		return
	parar_mineracao()
	var dir := Input.get_vector("esquerda", "direita", "cima", "baixo")
	if dir == Vector2.ZERO:
		dir = _vetor_de(ultima_direcao)
	_dir_rolagem = dir.normalized()
	_rolando = true
	_tomando_dano = false
	var n := sprite.sprite_frames.get_frame_count("rolar")
	_t_rolar = n / maxf(sprite.sprite_frames.get_animation_speed("rolar"), 1.0) + 0.1
	_invencivel = maxf(_invencivel, 0.32 + mods.get("iframes", 0.0))
	sprite.flip_h = _dir_rolagem.x < -0.1
	sprite.play("rolar")
	Efeito.criar(get_parent(), "poeira", global_position + Vector2(0, 22), 1.3, 0)
	# Investida (cavaleiro): o rolamento machuca quem estiver no caminho
	if mods.get("dash", 0.0) > 0.0:
		for e in get_tree().get_nodes_in_group("inimigos"):
			if not e.morto and e.global_position.distance_to(global_position + _dir_rolagem * 60.0) < 70.0:
				_aplicar_golpe(e, dano_total(), global_position)


func _procurar_interagivel() -> void:
	var melhor = null
	var melhor_d := 78.0
	for g in ["interagiveis", "recursos"]:
		for n in get_tree().get_nodes_in_group(g):
			if g == "recursos" and n.vazio:
				continue
			var d: float = n.global_position.distance_to(global_position)
			if d < melhor_d:
				melhor_d = d
				melhor = n
	if melhor != _interagivel:
		_interagivel = melhor
		var txt := ""
		if melhor != null:
			if melhor is Recurso:
				txt = ("E: Minerar " if classe == "cavaleiro" else "Segure E: Extrair ") + melhor.nome()
			elif melhor.has_method("texto_interacao"):
				txt = melhor.texto_interacao()
		interacao_mudou.emit(txt)


func interagir() -> void:
	if _interagivel == null or not is_instance_valid(_interagivel):
		return
	if _interagivel is Recurso:
		_alvo_mineracao = _interagivel
		_minerando = true
		_t_minerar = 0.0
		ultima_direcao = _direcao_de(_alvo_mineracao.global_position - global_position)
	elif _interagivel.has_method("interagir"):
		_interagivel.interagir(self)


func parar_mineracao() -> void:
	if not _minerando:
		return
	_minerando = false
	_alvo_mineracao = null
	if _feixe:
		_feixe.visible = false
	if classe == "mago" and not _atacando and not _usando_especial:
		_tocar("idle")


func _processar_mineracao(delta: float) -> void:
	if _alvo_mineracao == null or not is_instance_valid(_alvo_mineracao) or _alvo_mineracao.vazio \
			or _alvo_mineracao.global_position.distance_to(global_position) > 95.0:
		parar_mineracao()
		return
	if classe == "cavaleiro":
		# golpes ritmados com a espada/picareta
		_t_minerar -= delta
		if _t_minerar <= 0.0 and not _atacando:
			_t_minerar = 0.42 if Jogo.feitos.has("picareta") else 0.6
			_atacando = true
			_golpes_feitos = 1 # não acerta inimigos
			sprite.play("ataque_" + ultima_direcao)
			await get_tree().create_timer(0.14).timeout
			if _alvo_mineracao and is_instance_valid(_alvo_mineracao):
				_coletar(_alvo_mineracao.minerar(1.0, classe), _alvo_mineracao.global_position)
				Efeito.criar(get_parent(), "impacto", _alvo_mineracao.global_position + Vector2(0, -20), 0.8)
	else:
		# feixe arcano contínuo enquanto segura E
		if not Input.is_action_pressed("interagir") and not OS.has_feature("teste_auto"):
			parar_mineracao()
			return
		if _feixe == null:
			_feixe = Line2D.new()
			_feixe.width = 6.0
			_feixe.default_color = Color(0.55, 0.9, 1.0, 0.8)
			_feixe.z_index = 6
			var g := Gradient.new()
			g.set_color(0, Color(0.7, 0.95, 1.0, 0.9))
			g.set_color(1, Color(0.3, 0.6, 1.0, 0.4))
			_feixe.gradient = g
			add_child(_feixe)
		_feixe.visible = true
		var ponta := Vector2(26, -6)
		var alvo_local := to_local(_alvo_mineracao.global_position + Vector2(0, -18))
		_feixe.clear_points()
		for i in 7:
			var u := i / 6.0
			var p := ponta.lerp(alvo_local, u) + Vector2(0, sin(Time.get_ticks_msec() * 0.02 + i) * 4.0 * sin(u * PI))
			_feixe.add_point(p)
		_feixe.width = 5.0 + sin(Time.get_ticks_msec() * 0.03) * 2.0
		_t_minerar -= delta
		if _t_minerar <= 0.0:
			_t_minerar = 0.25
			var forca := (0.55 if Jogo.feitos.has("runa") else 0.38)
			_coletar(_alvo_mineracao.minerar(forca, classe), _alvo_mineracao.global_position)


func _coletar(ganho: Dictionary, pos: Vector2) -> void:
	var y := 0.0
	for k in ganho:
		Jogo.ganhar_recurso(k, ganho[k])
		Efeito.numero(get_parent(), "+%d %s" % [ganho[k], k], pos + Vector2(0, -30 - y), Color(0.95, 0.88, 0.6), 14)
		y += 14.0



# ------------------------------------------------------------------ POSSESSÃO (forma sombria)
func ganhar_furia(valor: float) -> void:
	if possuido or valor <= 0.0:
		return
	if mods.get("furia", 0.0) <= 0.0 and not Jogo.historia.get("despertou", false):
		return
	var antes := furia
	furia = minf(100.0, furia + valor * (1.0 + mods.get("furia_ganho", 0.0)))
	furia_mudou.emit(furia, false)
	if antes < 100.0 and furia >= 100.0:
		Jogo.avisar("FÚRIA cheia — aperte Q", 1.8)


func possuir(forcado := false) -> void:
	if possuido or morto:
		return
	if not forcado and (furia < 100.0 or mods.get("furia", 0.0) <= 0.0):
		if mods.get("furia", 0.0) > 0.0:
			Jogo.avisar("A Fúria ainda não está cheia", 0.8)
		return
	possuido = true
	_dur_possessao = 10.0 + mods.get("furia_tempo", 0.0)
	_t_possessao = _dur_possessao
	furia = 100.0
	montar_animacoes()
	_sacudir_camera(10.0)
	_invencivel = maxf(_invencivel, 0.6)
	var fx := Efeito.criar(get_parent(), "nova_gelo", global_position + Vector2(0, 6), 1.4, 6)
	if fx:
		fx.modulate = Color(0.7, 0.3, 1.4)
	if _aura == null:
		_aura = CPUParticles2D.new()
		_aura.amount = 36
		_aura.lifetime = 0.9
		_aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		_aura.emission_sphere_radius = 24.0
		_aura.direction = Vector2(0, -1)
		_aura.spread = 25.0
		_aura.gravity = Vector2(0, -60)
		_aura.initial_velocity_min = 10.0
		_aura.initial_velocity_max = 40.0
		_aura.scale_amount_min = 2.0
		_aura.scale_amount_max = 4.5
		var g := Gradient.new()
		g.set_color(0, Color(0.85, 0.6, 1.0, 0.9))
		g.set_color(1, Color(0.35, 0.05, 0.6, 0.0))
		_aura.color_ramp = g
		_aura.position = Vector2(0, -4)
		_aura.z_index = 2
		add_child(_aura)
		_luz_furia = PointLight2D.new()
		_luz_furia.texture = Interagivel._textura_luz()
		_luz_furia.color = Color(0.65, 0.3, 1.0)
		_luz_furia.energy = 1.1
		_luz_furia.texture_scale = 3.0
		add_child(_luz_furia)
	_aura.emitting = true
	_luz_furia.visible = true
	sprite.material = _material_furia()
	# Erupção Sombria
	if mods.get("furia_onda", 0.0) > 0.0:
		for e in get_tree().get_nodes_in_group("inimigos"):
			if not e.morto and e.global_position.distance_to(global_position) < 170.0:
				e.receber_dano(int(dano_total() * 2), global_position, {})
	Jogo.avisar("POSSESSÃO", 1.2)
	furia_mudou.emit(furia, true)


func _fim_possessao() -> void:
	possuido = false
	furia = 0.0
	if _aura:
		_aura.emitting = false
		_luz_furia.visible = false
	sprite.material = null
	montar_animacoes()
	furia_mudou.emit(0.0, false)


static var _mat_furia: ShaderMaterial


func _material_furia() -> ShaderMaterial:
	if _mat_furia:
		return _mat_furia
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
// contorno roxo pulsando em volta do Orb possuído
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float a = 0.0;
	for (int i = -2; i <= 2; i++) {
		a += texture(TEXTURE, UV + vec2(px.x * float(i), 0)).a + texture(TEXTURE, UV + vec2(0, px.y * float(i))).a;
	}
	float pulso = 0.55 + 0.45 * sin(TIME * 7.0);
	if (c.a < 0.1 && a > 0.0) { c = vec4(0.62, 0.25, 1.0, pulso * 0.9); }
	COLOR = c;
}
"""
	_mat_furia = ShaderMaterial.new()
	_mat_furia.shader = sh
	return _mat_furia


## Momento da história: na primeira vez que o Orb quase morre numa luta contra um grande inimigo,
## o Eclipse dentro dele desperta e o possui à força (e a Possessão fica aprendida).
func _despertar_na_historia() -> void:
	if Jogo.modo != "historia" or possuido or Jogo.historia.get("despertou", false):
		return
	if vida_atual > vida_maxima * 0.3:
		return
	var luta := false
	for c in get_tree().get_nodes_in_group("chefes"):
		if c.ativo and not c.morto:
			luta = true
	if not luta:
		return
	Jogo.historia["despertou"] = true
	if Habilidades.grau(habilidades, "possessao") == 0:
		habilidades["possessao"] = 1
		recalcular_mods()
	curar(vida_maxima * 0.35, false)
	possuir(true)
	var d = get_tree().get_first_node_in_group("dialogo")
	if d:
		d.falar([["narrador", "[i]Algo se mexe dentro de você. Seus olhos escurecem.[/i]"],
			["narrador", '[i]"Ainda não. Você ainda me pertence."[/i]'],
			["narrador", "A POSSESSÃO despertou. Encha a barra de Fúria lutando e aperte Q."]])
