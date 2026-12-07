extends CharacterBody2D


# ============================================================
# MOVIMENTO
# ============================================================

@export var velocidade := 200.0


# ============================================================
# VIDA
# ============================================================

@export var vida_maxima := 100

var vida_atual := 100
var morto := false


# ============================================================
# SINAL DA VIDA
# ============================================================

signal vida_atualizada(vida_atual, vida_maxima)
signal jogador_morreu


# ============================================================
# REFERÊNCIAS
# ============================================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


# ============================================================
# DIREÇÃO
# ============================================================

var ultima_direcao := "baixo"


# ============================================================
# INICIALIZAÇÃO
# ============================================================

func _ready():

	vida_atual = vida_maxima

	sprite.play("IDLE")

	vida_atualizada.emit(
		vida_atual,
		vida_maxima
	)


# ============================================================
# MOVIMENTO
# ============================================================

func _physics_process(_delta):

	if morto:
		return


	# --------------------------------------------------------
	# PEGA A DIREÇÃO DAS TECLAS
	# --------------------------------------------------------

	var direcao := Input.get_vector(
		"esquerda",
		"direita",
		"cima",
		"baixo"
	)


	# --------------------------------------------------------
	# MOVIMENTO
	# --------------------------------------------------------

	velocity = direcao * velocidade

	move_and_slide()


	# --------------------------------------------------------
	# PERSONAGEM PARADO
	# --------------------------------------------------------

	if direcao == Vector2.ZERO:

		tocar_idle()

		return


	# --------------------------------------------------------
	# PERSONAGEM ANDANDO
	# --------------------------------------------------------

	tocar_animacao_movimento(direcao)


# ============================================================
# ANIMAÇÃO DE MOVIMENTO
# ============================================================

func tocar_animacao_movimento(direcao: Vector2):

	# --------------------------------------------------------
	# MOVIMENTO HORIZONTAL
	# --------------------------------------------------------

	if abs(direcao.x) > abs(direcao.y):

		if direcao.x > 0:

			ultima_direcao = "direita"

			tocar_animacao("andardireita")

		else:

			ultima_direcao = "esquerda"

			tocar_animacao("andaresquerda")


	# --------------------------------------------------------
	# MOVIMENTO VERTICAL
	# --------------------------------------------------------

	else:

		if direcao.y > 0:

			ultima_direcao = "baixo"

			tocar_animacao("andarbaixo")

		else:

			ultima_direcao = "cima"

			tocar_animacao("andarcima")


# ============================================================
# TROCAR ANIMAÇÃO
# ============================================================

func tocar_animacao(nome: String):

	# Só troca a animação se ela for diferente.
	# Isso impede que ela reinicie a cada frame.

	if sprite.animation != nome:

		sprite.play(nome)


# ============================================================
# IDLE
# ============================================================

func tocar_idle():

	if sprite.animation != "IDLE":

		sprite.play("IDLE")


# ============================================================
# RECEBER DANO
# ============================================================

func receber_dano(dano: int):

	if morto:
		return


	vida_atual -= dano

	vida_atual = max(vida_atual, 0)


	vida_atualizada.emit(
		vida_atual,
		vida_maxima
	)


	print("Dano recebido: ", dano)
	print("Vida: ", vida_atual, "/", vida_maxima)


	# --------------------------------------------------------
	# MORTE
	# --------------------------------------------------------

	if vida_atual <= 0:

		morrer()


# ============================================================
# MORRER
# ============================================================

func morrer():

	if morto:
		return


	morto = true

	velocity = Vector2.ZERO

	print("Personagem morreu!")

	jogador_morreu.emit()
