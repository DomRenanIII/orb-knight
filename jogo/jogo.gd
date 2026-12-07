extends Node
## Autoload "Jogo": estado global da partida (classe, ouro, onda, compras),
## fontes/tema da interface e registro dos controles.

signal ouro_mudou(valor: int)
signal mensagem(texto: String, duracao: float)
signal fim_de_jogo(motivo: String)
signal compras_mudaram
signal recursos_mudaram

# Camadas de colisão (Projeto > Configurações > Nomes de camadas 2D)
const CAMADA_JOGADOR := 1
const CAMADA_CENARIO := 2
const CAMADA_INIMIGOS := 4
const CAMADA_ATAQUES := 8
const CAMADA_CONSTRUCOES := 16

## Escala padrão de TODOS os sprites (mantém o tamanho do pixel igual em tudo)
const ESCALA_PIXEL := 1.75

# Fontes serifadas estilo "steakhouse" (Playfair Display — licença OFL, livre para jogos)
const FONTE_TITULO: Font = preload("res://fontes/titulo.tres")
const FONTE_BOTAO: Font = preload("res://fontes/botao.tres")
const FONTE_TEXTO: Font = preload("res://fontes/texto.tres")

# Cores da interface (madeira, tijolo, ouro e linho)
const COR_OURO := Color(0.93, 0.78, 0.45)
const COR_OURO_CLARO := Color(1.0, 0.92, 0.66)
const COR_LINHO := Color(0.96, 0.92, 0.84)
const COR_MADEIRA := Color(0.11, 0.075, 0.06)
const COR_MADEIRA_CLARA := Color(0.2, 0.135, 0.1)
const COR_TIJOLO := Color(0.62, 0.17, 0.13)
const COR_VERDE := Color(0.45, 0.85, 0.45)

var classe := "cavaleiro" # "cavaleiro" ou "mago"
var modo := "defesa"      # "historia" (soulslike) ou "defesa" (ondas)
var ouro := 0             # no modo história se chama Essência
var em_dialogo := false
var onda := 0
var construindo := false
var partida_acabou := false

# compras da loja (valem para a partida atual)
var tier_arma := 0
var itens := {} # "amuleto": true, "botas": true
var frascos := 3       # Frascos Rubros (cura, tecla F)
var frascos_max := 3
var desbloqueios := {} # defesas especiais compradas: "muro": true, "torre_gelo": true...
var recursos := {"madeira": 0, "pedra": 0, "ferro": 0, "cristal": 0, "erva": 0}
var feitos := {}       # melhorias permanentes: "picareta", "runa"
var inventario := {}   # peças de equipamento: id -> quantidade (veja Equip)
var equipado := {}     # espaço -> id da peça
var atributos := {"vigor": 0, "folego": 0, "forca": 0, "arcano": 0, "sorte": 0} # nível de alma (Dark Souls)

# ---- modo história
var historia := {}     # flags: falou_maren, chefe_mae, chefe_guardiao, chefe_bispo, altares...
var altar_atual := "altar_vila"
var essencia_perdida := 0
var pos_mancha := Vector2.INF
const ARQUIVO_SAVE := "user://orb_knight_historia.json"
var masmorra := {}   # masmorra atual: {"id", "andar", "seed"}
var retorno_masmorra := Vector2.INF  # onde reaparecer no mundo ao sair da masmorra
var cinematica := "prologo"   # qual cinemática a cena res://historia/cinematica.tscn vai tocar
var cena_depois := "res://historia/mundo.tscn"

var tema: Theme


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# o nome do projeto continua "Orb Knight" para não perder os saves; a janela mostra o nome novo
	DisplayServer.window_set_title("Orb of Fury")
	_registrar_controles()
	# controles de toque: só aparecem no celular/tablet (ou no PC com "-- --toque")
	if ControlesToque.deve_aparecer():
		add_child(ControlesToque.new())
	# o tema fica salvo em res://fontes/tema.tres (Projeto > Configurações > GUI > Tema),
	# assim vale para TODA a interface, inclusive dentro de CanvasLayers
	tema = load("res://fontes/tema.tres") if ResourceLoader.exists("res://fontes/tema.tres") else criar_tema()


func nova_partida() -> void:
	ouro = 30
	onda = 0
	construindo = false
	partida_acabou = false
	em_dialogo = false
	tier_arma = 0
	itens = {}
	frascos = 2
	frascos_max = 3
	desbloqueios = {}
	feitos = {}
	inventario = {}
	equipado = {}
	atributos = {"vigor": 0, "folego": 0, "forca": 0, "arcano": 0, "sorte": 0}
	recursos = {"madeira": 10, "pedra": 6, "ferro": 0, "cristal": 0, "erva": 0}
	if modo == "historia":
		ouro = 0
		frascos = 3
		recursos = {"madeira": 0, "pedra": 0, "ferro": 0, "cristal": 0, "erva": 0}
	Equip.preparar_inicio()
	ouro_mudou.emit(ouro)
	compras_mudaram.emit()


func ganhar_ouro(valor: int) -> void:
	ouro += valor
	ouro_mudou.emit(ouro)


func gastar_ouro(valor: int) -> bool:
	if ouro < valor:
		return false
	ouro -= valor
	ouro_mudou.emit(ouro)
	return true


func nome_moeda() -> String:
	return "Essência" if modo == "historia" else "Ouro"


func ganhar_recurso(nome: String, qtd: int) -> void:
	recursos[nome] = recursos.get(nome, 0) + qtd
	recursos_mudaram.emit()


func tem_recursos(custo: Dictionary) -> bool:
	for k in custo:
		if k == "ouro":
			if ouro < custo[k]:
				return false
		elif recursos.get(k, 0) < custo[k]:
			return false
	return true


func gastar_recursos(custo: Dictionary) -> bool:
	if not tem_recursos(custo):
		return false
	for k in custo:
		if k == "ouro":
			gastar_ouro(custo[k])
		else:
			recursos[k] -= custo[k]
	recursos_mudaram.emit()
	return true


static func texto_custo(custo: Dictionary) -> String:
	var nomes := {"ouro": "ouro", "madeira": "madeira", "pedra": "pedra", "ferro": "ferro", "cristal": "cristal", "erva": "erva"}
	var partes := []
	for k in custo:
		partes.append("%d %s" % [custo[k], nomes.get(k, k)])
	return ", ".join(partes)


# ------------------------------------------------------------------ save do modo história
func salvar_historia(jogador) -> void:
	var d := {
		"classe": classe, "ouro": ouro, "tier_arma": tier_arma, "itens": itens, "frascos_max": frascos_max,
		"recursos": recursos, "feitos": feitos, "historia": historia, "altar_atual": altar_atual,
		"inventario": inventario, "equipado": equipado, "atributos": atributos,
		"essencia_perdida": essencia_perdida,
		"mancha": [pos_mancha.x, pos_mancha.y] if pos_mancha != Vector2.INF else [],
	}
	if jogador:
		d["nivel"] = jogador.nivel
		d["xp"] = jogador.xp_atual
		d["xp_nec"] = jogador.xp_necessario
		d["pontos"] = jogador.pontos
		d["habilidades"] = jogador.habilidades
	var f := FileAccess.open(ARQUIVO_SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func tem_save() -> bool:
	return FileAccess.file_exists(ARQUIVO_SAVE)


var _save_carregado := {}


func carregar_historia() -> bool:
	if not tem_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_SAVE))
	if typeof(d) != TYPE_DICTIONARY:
		return false
	modo = "historia"
	classe = d.get("classe", "cavaleiro")
	nova_partida()
	ouro = int(d.get("ouro", 0))
	tier_arma = int(d.get("tier_arma", 0))
	itens = d.get("itens", {})
	frascos_max = int(d.get("frascos_max", 3))
	frascos = frascos_max
	for k in d.get("recursos", {}):
		recursos[k] = int(d["recursos"][k])
	feitos = d.get("feitos", {})
	inventario = {}
	for k in d.get("inventario", {}):
		inventario[k] = int(d["inventario"][k])
	equipado = d.get("equipado", {})
	for k in d.get("atributos", {}):
		atributos[k] = int(d["atributos"][k])
	historia = d.get("historia", {})
	altar_atual = d.get("altar_atual", "altar_vila")
	essencia_perdida = int(d.get("essencia_perdida", 0))
	var m: Array = d.get("mancha", [])
	pos_mancha = Vector2(m[0], m[1]) if m.size() == 2 else Vector2.INF
	_save_carregado = d
	Equip.preparar_inicio()
	return true


## O jogador chama isso no _ready para recuperar nível e habilidades do save
func aplicar_save_no_jogador(j) -> void:
	if _save_carregado.is_empty():
		return
	var d := _save_carregado
	j.nivel = int(d.get("nivel", 1))
	j.xp_atual = int(d.get("xp", 0))
	j.xp_necessario = int(d.get("xp_nec", 40))
	j.pontos = int(d.get("pontos", 0))
	var hs = d.get("habilidades", [])
	if typeof(hs) == TYPE_DICTIONARY:
		for h in hs:
			j.habilidades[h] = int(hs[h]) if typeof(hs[h]) != TYPE_BOOL else 1
	else:
		for h in hs:
			j.habilidades[h] = 1
	_save_carregado = {}


var transicao := {}


## Guarda o progresso do jogador em memória para a próxima cena (masmorras), sem mexer no save.
func guardar_estado(j) -> void:
	_save_carregado = {"nivel": j.nivel, "xp": j.xp_atual, "xp_nec": j.xp_necessario, "pontos": j.pontos,
		"habilidades": j.habilidades.duplicate()}
	transicao = {"vida": j.vida_atual, "frascos": frascos}


func nova_masmorra_infinita(cls: String) -> void:
	modo = "masmorra"
	classe = cls
	historia = {}
	_save_carregado = {}
	transicao = {}
	nova_partida()
	frascos_max = 4
	frascos = 4
	masmorra = {"id": "infinita", "andar": 1, "seed": randi()}


func nova_historia(cls: String) -> void:
	modo = "historia"
	classe = cls
	historia = {}
	altar_atual = "altar_vila"
	essencia_perdida = 0
	pos_mancha = Vector2.INF
	_save_carregado = {}
	nova_partida()


func avisar(texto: String, duracao := 2.5) -> void:
	mensagem.emit(texto, duracao)


func terminar(motivo: String) -> void:
	if partida_acabou:
		return
	partida_acabou = true
	fim_de_jogo.emit(motivo)


func pasta_sprites() -> String:
	return "res://personagem/orb/" + classe + ("" if tier_arma == 0 else "_%d" % tier_arma)


# ------------------------------------------------------------------ tema da interface
func _caixa(fundo: Color, borda: Color, espessura := 3, raio := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(espessura)
	s.set_corner_radius_all(raio)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s


func criar_tema() -> Theme:
	var t := Theme.new()
	t.default_font = FONTE_TEXTO
	t.default_font_size = 18
	# botões: madeira escura com filete dourado
	t.set_font("font", "Button", FONTE_BOTAO)
	t.set_font_size("font_size", "Button", 22)
	t.set_color("font_color", "Button", COR_LINHO)
	t.set_color("font_hover_color", "Button", COR_OURO_CLARO)
	t.set_color("font_pressed_color", "Button", COR_OURO)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.5, 0.45))
	t.set_color("font_outline_color", "Button", Color(0.04, 0.02, 0.02))
	t.set_constant("outline_size", "Button", 4)
	t.set_stylebox("normal", "Button", _caixa(COR_MADEIRA, COR_OURO.darkened(0.35)))
	t.set_stylebox("hover", "Button", _caixa(COR_MADEIRA_CLARA, COR_OURO))
	t.set_stylebox("pressed", "Button", _caixa(COR_MADEIRA.darkened(0.3), COR_OURO_CLARO))
	t.set_stylebox("disabled", "Button", _caixa(Color(0.09, 0.07, 0.07, 0.8), Color(0.3, 0.26, 0.22)))
	var foco := _caixa(Color(0, 0, 0, 0), COR_OURO_CLARO)
	foco.draw_center = false
	t.set_stylebox("focus", "Button", foco)
	# painéis
	var painel := _caixa(Color(0.09, 0.06, 0.05, 0.96), COR_OURO.darkened(0.25), 3, 6)
	t.set_stylebox("panel", "PanelContainer", painel)
	t.set_stylebox("panel", "Panel", painel)
	# rótulos
	t.set_color("font_color", "Label", COR_LINHO)
	t.set_color("font_outline_color", "Label", Color(0.04, 0.02, 0.02))
	t.set_constant("outline_size", "Label", 5)
	t.set_color("default_color", "RichTextLabel", COR_LINHO)
	# dicas (tooltip)
	t.set_stylebox("panel", "TooltipPanel", _caixa(Color(0.07, 0.05, 0.04, 0.97), COR_OURO, 2, 4))
	t.set_color("font_color", "TooltipLabel", COR_LINHO)
	t.set_font("font", "TooltipLabel", FONTE_TEXTO)
	# abas
	t.set_font("font", "TabBar", FONTE_BOTAO)
	t.set_font_size("font_size", "TabBar", 22)
	t.set_color("font_selected_color", "TabBar", COR_OURO_CLARO)
	t.set_color("font_unselected_color", "TabBar", COR_LINHO.darkened(0.3))
	t.set_color("font_hovered_color", "TabBar", COR_OURO)
	t.set_stylebox("tab_selected", "TabBar", _caixa(COR_MADEIRA_CLARA, COR_OURO, 2, 4))
	t.set_stylebox("tab_unselected", "TabBar", _caixa(COR_MADEIRA, COR_OURO.darkened(0.5), 2, 4))
	t.set_stylebox("tab_hovered", "TabBar", _caixa(COR_MADEIRA_CLARA, COR_OURO.darkened(0.2), 2, 4))
	return t


## Rótulo com a fonte do jogo e contorno escuro (atalho usado por toda a interface)
func rotulo(texto: String, tamanho := 18, cor := COR_LINHO, fonte: Font = null) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", fonte if fonte else FONTE_TEXTO)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02))
	l.add_theme_constant_override("outline_size", maxi(4, tamanho / 4))
	return l


# ------------------------------------------------------------------ controles
func _registrar_controles() -> void:
	_tecla("cima", [KEY_W, KEY_UP])
	_tecla("baixo", [KEY_S, KEY_DOWN])
	_tecla("esquerda", [KEY_A, KEY_LEFT])
	_tecla("direita", [KEY_D, KEY_RIGHT])
	_tecla("ataque", [KEY_ENTER, KEY_KP_ENTER, KEY_J])
	_mouse("ataque", MOUSE_BUTTON_LEFT)
	_tecla("especial", [KEY_R, KEY_K])
	_mouse("especial", MOUSE_BUTTON_RIGHT)
	_tecla("dash", [KEY_SHIFT, KEY_L])
	_tecla("interagir", [KEY_E])
	_tecla("pocao", [KEY_F])
	_tecla("furia", [KEY_Q])
	_tecla("menu", [KEY_TAB, KEY_I])
	_tecla("cancelar", [KEY_ESCAPE])
	_tecla("comecar_onda", [KEY_SPACE])
	var numeros := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
	for i in numeros.size():
		_tecla("construir_%d" % (i + 1), [numeros[i]])


func _tecla(acao: String, teclas: Array) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao, 0.2)
	for k in teclas:
		var ja_tem := false
		for e in InputMap.action_get_events(acao):
			if e is InputEventKey and (e.physical_keycode == k or e.keycode == k):
				ja_tem = true
		if not ja_tem:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(acao, ev)


func _mouse(acao: String, botao: MouseButton) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao, 0.2)
	for e in InputMap.action_get_events(acao):
		if e is InputEventMouseButton and e.button_index == botao:
			return
	var ev := InputEventMouseButton.new()
	ev.button_index = botao
	InputMap.action_add_event(acao, ev)
