extends Camera2D
## Câmera do jogador (modo Defesa, História e Masmorras).
## Correção do bug da câmera parada: a câmera sempre volta a ser a câmera ativa, nunca se solta
## do jogador e, se por algum motivo ficar longe dele, se reposiciona na hora.
## Também faz o "olhar à frente" (adianta um pouco na direção do movimento) e o tremor de impacto.

var _trauma := 0.0
var _longe := 0.0
var _frente := Vector2.ZERO


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	top_level = false
	enabled = true
	position_smoothing_enabled = true
	position_smoothing_speed = 7.5
	make_current()


func _physics_process(delta: float) -> void:
	var dono := get_parent() as Node2D
	if dono == null:
		return
	if not enabled:
		enabled = true
	if not is_current():
		make_current()
	if top_level:
		top_level = false
	# olhar à frente
	var vel: Vector2 = dono.velocity if "velocity" in dono else Vector2.ZERO
	var alvo_frente := vel.limit_length(260.0) * 0.22
	_frente = _frente.lerp(alvo_frente, minf(1.0, delta * 3.0))
	position = _frente
	# tremor
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - delta * 2.2)
		var f := _trauma * _trauma * 14.0
		offset = Vector2(randf_range(-f, f), randf_range(-f, f))
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO
	# vigia: se a câmera ficou longe do jogador (fora dos limites do mapa não conta), reposiciona
	var centro := get_screen_center_position()
	var esperado := _limitar(dono.global_position)
	if centro.distance_to(esperado) > 420.0:
		_longe += delta
		if _longe > 0.35:
			reset_smoothing()
			force_update_scroll()
			_longe = 0.0
	else:
		_longe = 0.0


func _limitar(p: Vector2) -> Vector2:
	var meia := get_viewport_rect().size / zoom / 2.0
	var x := p.x
	var y := p.y
	if limit_right - limit_left > meia.x * 2.0:
		x = clampf(x, limit_left + meia.x, limit_right - meia.x)
	if limit_bottom - limit_top > meia.y * 2.0:
		y = clampf(y, limit_top + meia.y, limit_bottom - meia.y)
	return Vector2(x, y)


func sacudir(forca: float) -> void:
	_trauma = clampf(_trauma + forca / 14.0, 0.0, 1.0)
