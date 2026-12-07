extends CanvasLayer
## Tela de fim de jogo: aparece quando o Orb cai ou quando o castelo é destruído.

var player
var tela_morte_ativa := false
var _raiz: Control
var _painel: PanelContainer
var _motivo: Label
var _stats: Label
var _orb: AnimatedSprite2D


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.visible = false
	add_child(_raiz)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.01, 0.01, 0.78)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(fundo)
	_painel = PanelContainer.new()
	_painel.set_anchors_preset(Control.PRESET_CENTER)
	_painel.position = Vector2(-300, -270)
	_painel.size = Vector2(600, 540)
	_raiz.add_child(_painel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	_painel.add_child(v)
	var t := Jogo.rotulo("Fim de Jogo", 64, Jogo.COR_TIJOLO.lightened(0.25), Jogo.FONTE_TITULO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var area := Control.new()
	area.custom_minimum_size = Vector2(560, 150)
	v.add_child(area)
	_orb = AnimatedSprite2D.new()
	_orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_orb.scale = Vector2(3, 3)
	_orb.position = Vector2(280, 60)
	area.add_child(_orb)
	_motivo = Jogo.rotulo("", 28, Jogo.COR_OURO, Jogo.FONTE_TITULO)
	_motivo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_motivo)
	_stats = Jogo.rotulo("", 18)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_stats)
	for item in [["Tentar novamente", _tentar_novamente], ["Voltar ao menu", _voltar_ao_menu]]:
		var b := Button.new()
		b.text = item[0]
		b.custom_minimum_size = Vector2(320, 54)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(item[1])
		v.add_child(b)
	Jogo.fim_de_jogo.connect(_mostrar)
	player = get_tree().get_first_node_in_group("player")
	if player and Jogo.modo == "defesa":
		player.jogador_morreu.connect(func(): Jogo.terminar("Você caiu na onda %d" % maxi(Jogo.onda, 1)))


func _mostrar(motivo: String) -> void:
	if tela_morte_ativa:
		return
	tela_morte_ativa = true
	_motivo.text = motivo
	if player:
		_stats.text = "Nível %d  ·  %d habilidades aprendidas  ·  Ouro guardado: %d" % [player.nivel, player.habilidades.size(), Jogo.ouro]
		_orb.sprite_frames = Quadros.tira("res://personagem/orb/%s/morte.png" % player.classe, Vector2i(100, 100), 8.0, false)
		_orb.play("default")
	await get_tree().create_timer(0.7).timeout
	_raiz.visible = true
	_raiz.modulate.a = 0.0
	_painel.scale = Vector2(0.9, 0.9)
	_painel.pivot_offset = _painel.size / 2.0
	var tw := create_tween()
	tw.tween_property(_raiz, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(_painel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	get_tree().paused = true


func _tentar_novamente() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _voltar_ao_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://UI/tela inicial/telainicial.tscn")
