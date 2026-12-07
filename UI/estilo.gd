class_name Estilo
extends RefCounted
## Visual dos menus (dark fantasy): painéis escuros translúcidos com filete dourado, cabeçalhos com
## ornamento, abas grandes com ícone e barras com fundo. Tudo num lugar só para ficar consistente.

const OURO := Color(0.86, 0.68, 0.36)
const OURO_CLARO := Color(1.0, 0.86, 0.55)
const TEXTO := Color(0.9, 0.86, 0.8)
const TEXTO_FRACO := Color(0.66, 0.62, 0.58)
const FUNDO := Color(0.055, 0.04, 0.05, 0.94)
const FUNDO_2 := Color(0.09, 0.07, 0.08, 0.9)
const ROXO := Color(0.72, 0.42, 1.0)


static func caixa(fundo := FUNDO, borda := OURO, larg := 2, raio := 8, sombra := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(larg)
	s.set_corner_radius_all(raio)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	if sombra > 0:
		s.shadow_color = Color(0, 0, 0, 0.55)
		s.shadow_size = sombra
	return s


static func painel(fundo := FUNDO_2, borda := Color(OURO, 0.55), raio := 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", caixa(fundo, borda, 1, raio))
	return p


## Cabeçalho de seção: ◆ TÍTULO ───────
static func secao(texto: String, cor := OURO, tam := 17) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := Jogo.rotulo("◆  " + texto.to_upper(), tam, cor, Jogo.FONTE_BOTAO)
	h.add_child(l)
	var linha := ColorRect.new()
	linha.color = Color(cor, 0.35)
	linha.custom_minimum_size = Vector2(20, 1)
	linha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(linha)
	return h


static func texto(t: String, tam := 16, cor := TEXTO, largura := 0.0) -> Label:
	var l := Jogo.rotulo(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if largura > 0.0:
		l.custom_minimum_size = Vector2(largura, 0)
	return l


## Selo pequeno colorido (ex.: "PASSIVA", "ATIVA · Q")
static func selo(t: String, cor: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := caixa(Color(cor, 0.18), Color(cor, 0.8), 1, 10)
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	s.content_margin_left = 10
	s.content_margin_right = 10
	p.add_theme_stylebox_override("panel", s)
	p.add_child(Jogo.rotulo(t.to_upper(), 13, cor.lightened(0.25), Jogo.FONTE_BOTAO))
	return p


## Barra horizontal com fundo e brilho no topo
static func barra(fracao: float, cor: Color, largura := 220.0, altura := 10.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(largura, altura)
	var f := ColorRect.new()
	f.color = Color(0.02, 0.015, 0.02, 0.9)
	f.size = Vector2(largura, altura)
	c.add_child(f)
	var b := ColorRect.new()
	b.color = cor
	b.position = Vector2(1, 1)
	b.size = Vector2((largura - 2) * clampf(fracao, 0.0, 1.0), altura - 2)
	c.add_child(b)
	var brilho := ColorRect.new()
	brilho.color = Color(1, 1, 1, 0.22)
	brilho.position = Vector2(1, 1)
	brilho.size = Vector2(b.size.x, 2)
	c.add_child(brilho)
	return c


## Botão de aba grande (com ícone e sublinhado quando ativo)
static func estilo_aba(b: Button, ativo: bool, cor := OURO) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		var s := caixa(Color(0.12, 0.08, 0.08, 0.95) if ativo else Color(0.06, 0.045, 0.05, 0.85),
			cor if ativo else Color(cor, 0.25), 0, 6)
		s.border_width_bottom = 3 if ativo else 1
		if st == "hover" and not ativo:
			s.bg_color = Color(0.1, 0.07, 0.07, 0.95)
			s.border_color = Color(cor, 0.6)
		b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", OURO_CLARO if ativo else TEXTO_FRACO)
	b.add_theme_color_override("font_hover_color", OURO_CLARO)
	b.add_theme_color_override("font_pressed_color", OURO_CLARO)
	b.add_theme_font_size_override("font_size", 18)


static func estilo_botao(b: Button, cor := OURO, destaque := false) -> void:
	var n := caixa(Color(cor, 0.22) if destaque else Color(0.08, 0.06, 0.06, 0.95), cor, 2, 6)
	var h := caixa(Color(cor, 0.35), cor.lightened(0.2), 2, 6)
	var d := caixa(Color(0.06, 0.05, 0.05, 0.7), Color(0.35, 0.32, 0.32), 1, 6)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", n)
	b.add_theme_stylebox_override("disabled", d)
	b.add_theme_color_override("font_color", OURO_CLARO)
	b.add_theme_color_override("font_disabled_color", TEXTO_FRACO)
