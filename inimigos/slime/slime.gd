extends CharacterBody2D

# Configurações do Slime
@export var velocidade := 70.0
@export var vida_maxima := 10
@export var forca_empurrao := 200.0

# Dano de contato
@export var dano_contato := 10
@export var cooldown_dano_contato := 1.0
#experiencia
@export var experiencia := 10
# Referências
@onready var sprite: AnimatedSprite2D = $slime
@onready var area_contato: Area2D = $Area2D

# Status
var vida_atual: int
var jogador: Node2D = null
var tomando_dano := false
var morto := false
var velocidade_empurrao := Vector2.ZERO
var jogador_em_contato: Node2D = null
var causando_dano_contato := false


func _ready():
	# Inicializa o Slime
	add_to_group("slimes")
	vida_atual = vida_maxima
	jogador = get_tree().get_first_node_in_group("player")
	sprite.animation_finished.connect(_quando_animacao_terminar)


func _physics_process(delta):
	# Movimento e perseguição
	if morto:
		velocity = Vector2.ZERO
		return

	if tomando_dano:
		velocity = velocidade_empurrao
		velocidade_empurrao = velocidade_empurrao.move_toward(Vector2.ZERO, 500.0 * delta)
		move_and_slide()
		return

	if jogador == null:
		jogador = get_tree().get_first_node_in_group("player")
		if jogador == null:
			return

	var direcao := global_position.direction_to(jogador.global_position)
	velocity = direcao * velocidade
	move_and_slide()
	_atualizar_animacao(direcao)


func _atualizar_animacao(direcao: Vector2):
	# Atualiza a animação de movimento
	if abs(direcao.x) > abs(direcao.y):
		if direcao.x > 0:
			sprite.play("andardireita")
		else:
			sprite.play("andaresquerda")
	else:
		if direcao.y > 0:
			sprite.play("andarbaixo")
		else:
			sprite.play("andarcima")


func receber_dano(dano: int, origem: Vector2):
	# Recebe dano e aplica empurrão
	if morto:
		return

	vida_atual -= dano

	print("SLIME RECEBEU DANO | Dano: ", dano, " | Vida: ", vida_atual)

	var direcao_empurrao := origem.direction_to(global_position)
	velocidade_empurrao = direcao_empurrao * forca_empurrao

	if vida_atual <= 0:
		morrer()
		return

	tomando_dano = true
	sprite.play("tomardano")


func morrer():
	# Executa a morte do Slime
	if morto:
		return

	morto = true
	tomando_dano = false
	velocity = Vector2.ZERO
	velocidade_empurrao = Vector2.ZERO

	# Dá XP ao jogador
	if jogador != null and jogador.has_method("ganhar_xp"):
		jogador.ganhar_xp(experiencia)

	sprite.play("morte")


func _quando_animacao_terminar():
	# Finaliza as animações de dano e morte
	if sprite.animation == "morte":
		queue_free()
		return

	if sprite.animation == "tomardano":
		tomando_dano = false


func _on_area_2d_body_entered(body: Node2D):
	# Detecta o jogador entrando no contato
	if body == self:
		return

	if not body.is_in_group("player"):
		return

	if not body.has_method("receber_dano"):
		return

	jogador_em_contato = body
	dar_dano_contato()


func _on_area_2d_body_exited(body: Node2D):
	# Detecta o jogador saindo do contato
	if body == jogador_em_contato:
		jogador_em_contato = null


func dar_dano_contato():
	# Causa dano e controla o cooldown
	if causando_dano_contato:
		return

	if jogador_em_contato == null:
		return

	if morto:
		return

	if not jogador_em_contato.has_method("receber_dano"):
		return

	causando_dano_contato = true

	print("SLIME CAUSOU DANO | Jogador: ", jogador_em_contato.name, " | Dano: ", dano_contato)

	jogador_em_contato.receber_dano(
		dano_contato,
		global_position
	)

	await get_tree().create_timer(cooldown_dano_contato).timeout

	causando_dano_contato = false

	if jogador_em_contato != null and not morto:
		dar_dano_contato()


func _on_area_2d_area_entered(_area: Area2D):
	# Detecta outras áreas
	pass


func _on_area_2d_area_exited(_area: Area2D):
	# Detecta saída de outras áreas
	pass
