extends Control


# ============================================================
# REFERÊNCIAS
# ============================================================

@onready var animacao: AnimatedSprite2D = $transicaoanimada
@onready var escrita: Label = $escrita
@onready var fundo: ColorRect = $fundo


# ============================================================
# MAPA
# ============================================================

var mapa


# ============================================================
# INICIALIZAÇÃO
# ============================================================

func _ready():

	# --------------------------------------------------------
	# ESTADO INICIAL
	# --------------------------------------------------------

	fundo.modulate.a = 0.0
	escrita.modulate.a = 0.0
	animacao.modulate.a = 0.0


	# --------------------------------------------------------
	# ENCONTRA O MAPA
	# --------------------------------------------------------

	mapa = get_parent().get_parent()


	if mapa.has_signal("mapa_carregado"):

		mapa.mapa_carregado.connect(_mapa_carregado)


	# --------------------------------------------------------
	# INICIA A TRANSIÇÃO
	# --------------------------------------------------------

	iniciar_transicao()


# ============================================================
# INICIA TRANSIÇÃO
# ============================================================

func iniciar_transicao():

	# --------------------------------------------------------
	# FUNDO PRETO
	# --------------------------------------------------------

	var entrada := create_tween()

	entrada.tween_property(
		fundo,
		"modulate:a",
		1.0,
		0.2
	)

	await entrada.finished


	# --------------------------------------------------------
	# TEXTO E ANIMAÇÃO
	# --------------------------------------------------------

	escrita.modulate.a = 1.0
	animacao.modulate.a = 1.0

	animacao.play()


# ============================================================
# MAPA CARREGADO
# ============================================================

func _mapa_carregado():

	finalizar_transicao()


# ============================================================
# FINALIZA TRANSIÇÃO
# ============================================================

func finalizar_transicao():

	# --------------------------------------------------------
	# PARA ANIMAÇÃO
	# --------------------------------------------------------

	animacao.stop()


	# --------------------------------------------------------
	# TEXTO + ANIMAÇÃO DESAPARECEM JUNTOS
	# --------------------------------------------------------

	var saida := create_tween()

	saida.set_parallel(true)

	saida.tween_property(
		escrita,
		"modulate:a",
		0.0,
		0.2
	)

	saida.tween_property(
		animacao,
		"modulate:a",
		0.0,
		0.2
	)

	await saida.finished


	# --------------------------------------------------------
	# FUNDO PRETO DESAPARECE
	# --------------------------------------------------------

	var fundo_saida := create_tween()

	fundo_saida.tween_property(
		fundo,
		"modulate:a",
		0.0,
		0.2
	)

	await fundo_saida.finished
