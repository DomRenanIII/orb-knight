class_name Loja
extends RefCounted
## O que o ouro compra: armas (melhoram o ataque e mudam o visual), equipamentos e defesas especiais.

const ARMAS := {
	"cavaleiro": [
		{"nome": "Espada do Orb", "preco": 0, "dano": 0, "icone": "espada0", "desc": "A espada de sempre."},
		{"nome": "Espada Longa", "preco": 45, "dano": 2, "icone": "espada1", "alcance": 0.15, "desc": "+2 de dano e 15% mais alcance."},
		{"nome": "Lâmina Glacial", "preco": 120, "dano": 4, "icone": "espada2", "alcance": 0.15, "lentidao": true, "desc": "+4 de dano. Os golpes deixam os inimigos lentos."},
		{"nome": "Matadragões", "preco": 260, "dano": 7, "icone": "espada3", "alcance": 0.25, "lentidao": true, "queimar": true, "desc": "+7 de dano. Golpes lentificam e incendeiam."},
	],
	"mago": [
		{"nome": "Cajado de Safira", "preco": 0, "dano": 0, "icone": "cajado0", "desc": "O cajado de sempre."},
		{"nome": "Cajado de Gelo", "preco": 45, "dano": 2, "icone": "cajado1", "lentidao": true, "desc": "+2 de dano. As bolas deixam os inimigos lentos."},
		{"nome": "Cajado Solar", "preco": 120, "dano": 4, "icone": "cajado2", "lentidao": true, "raio_explosao": 0.3, "desc": "+4 de dano e explosão 30% maior."},
		{"nome": "Cajado Arcano", "preco": 260, "dano": 7, "icone": "cajado3", "lentidao": true, "raio_explosao": 0.3, "perfura": true, "desc": "+7 de dano. As bolas atravessam os inimigos."},
	],
}

const EQUIPAMENTOS := [
	{"id": "amuleto", "nome": "Amuleto da Vida", "preco": 60, "icone": "amuleto", "desc": "+30 de vida máxima."},
	{"id": "botas", "nome": "Botas Ligeiras", "preco": 50, "icone": "botas", "desc": "Anda 12% mais rápido."},
	{"id": "pocao", "nome": "Poção de Vida", "preco": 20, "icone": "pocao", "desc": "Cura 50 de vida (tecla F). Máximo de 5."},
]

## Construções: as básicas já vêm liberadas; as especiais são desbloqueadas na loja.
const DEFESAS := [
	{"id": "palicada", "nome": "Paliçada", "custo": {"madeira": 2}, "desbloqueio": 0, "desc": "Muro de estacas. Barato; arraste para construir uma fileira."},
	{"id": "torre", "nome": "Torre Arcana", "custo": {"ouro": 25, "pedra": 4}, "desbloqueio": 0, "desc": "Atira orbes mágicos no inimigo mais próximo."},
	{"id": "muro", "nome": "Muro de Pedra", "custo": {"pedra": 3}, "desbloqueio": 30, "desc": "Muralha resistente. Coloque por cima da paliçada para reforçar."},
	{"id": "armadilha", "nome": "Armadilha de Espinhos", "custo": {"ferro": 2}, "desbloqueio": 35, "desc": "Fica no chão e fere quem pisa."},
	{"id": "muro_espinhos", "nome": "Muro de Espinhos", "custo": {"ferro": 2, "pedra": 1}, "desbloqueio": 55, "desc": "Devolve dano a quem bate nele."},
	{"id": "torre_gelo", "nome": "Torre de Gelo", "custo": {"ouro": 30, "cristal": 4}, "desbloqueio": 70, "desc": "Estilhaços que deixam os inimigos bem lentos."},
	{"id": "totem", "nome": "Totem de Cura", "custo": {"ouro": 30, "erva": 4, "madeira": 4}, "desbloqueio": 80, "desc": "Cura você e as construções por perto."},
	{"id": "catapulta", "nome": "Catapulta", "custo": {"ouro": 40, "madeira": 8, "pedra": 4}, "desbloqueio": 95, "desc": "Arremessa pedras de longe com dano em área."},
]

const REPARO_CUSTO := {"pedra": 5, "madeira": 3}
const REPARO_VALOR := 90
const POCAO_CURA := 50
const POCAO_MAX := 5


static func arma_atual() -> Dictionary:
	return ARMAS[Jogo.classe][Jogo.tier_arma]


static func proxima_arma() -> Dictionary:
	var lista: Array = ARMAS[Jogo.classe]
	return lista[Jogo.tier_arma + 1] if Jogo.tier_arma + 1 < lista.size() else {}


static func defesa(id: String) -> Dictionary:
	for d in DEFESAS:
		if d["id"] == id:
			return d
	return {}


static func liberada(id: String) -> bool:
	var d := defesa(id)
	return not d.is_empty() and (d["desbloqueio"] == 0 or Jogo.desbloqueios.has(id))


## Defesas na ordem da barra de construção (teclas 1..8)
static func defesas_liberadas() -> Array:
	var out: Array = []
	for d in DEFESAS:
		if liberada(d["id"]):
			out.append(d)
	return out


static func icone(nome: String) -> Texture2D:
	return load("res://UI/arte/icones/%s.png" % nome)
