class_name Receitas
extends RefCounted
## CRAFT nas BANCADAS espalhadas pelo mundo (no modo Defesa, a bancada fica sempre à mão no menu).
##   bigorna  — Forja: armas e armaduras (Doran e as forjas das Minas)
##   alquimia — Mesa de Alquimia: frascos, cintos e anéis
##   bancada  — Bancada de Trabalho: ferramentas de coleta e peças de couro
## O guerreiro e o mago fazem coisas diferentes: o guerreiro bate o metal, o mago grava runas.

const ESTACOES := {
	"bigorna": {"nome": "Forja", "desc": "O martelo canta. Armas e armaduras."},
	"alquimia": {"nome": "Mesa de Alquimia", "desc": "Frascos, essências e anéis."},
	"bancada": {"nome": "Bancada de Trabalho", "desc": "Ferramentas e couro."},
}

## resultado: "item" (peça de equipamento), "feito" (melhoria permanente) ou "frasco" (+1 Frasco Rubro)
const LISTA := [
	# ---------------- forja
	{"id": "espada1", "estacao": "bigorna", "classe": "cavaleiro", "nome": "Espada Longa", "custo": {"ferro": 4, "madeira": 3}, "item": "espada1"},
	{"id": "espada2", "estacao": "bigorna", "classe": "cavaleiro", "nome": "Lâmina Glacial", "custo": {"ferro": 8, "cristal": 5, "ouro": 60}, "item": "espada2", "requer": "espada1"},
	{"id": "espada3", "estacao": "bigorna", "classe": "cavaleiro", "nome": "Matadragões", "custo": {"ferro": 14, "cristal": 8, "ouro": 160}, "item": "espada3", "requer": "espada2"},
	{"id": "cajado1", "estacao": "bigorna", "classe": "mago", "nome": "Cajado de Gelo", "custo": {"cristal": 4, "madeira": 4}, "item": "cajado1"},
	{"id": "cajado2", "estacao": "bigorna", "classe": "mago", "nome": "Cajado Solar", "custo": {"cristal": 8, "erva": 4, "ouro": 60}, "item": "cajado2", "requer": "cajado1"},
	{"id": "cajado3", "estacao": "bigorna", "classe": "mago", "nome": "Cajado Arcano", "custo": {"cristal": 14, "ferro": 6, "ouro": 160}, "item": "cajado3", "requer": "cajado2"},
	{"id": "couraca_ferro", "estacao": "bigorna", "classe": "cavaleiro", "nome": "Couraça de Ferro", "custo": {"ferro": 8, "pedra": 6}, "item": "couraca_ferro"},
	{"id": "manto_arcano", "estacao": "bigorna", "classe": "mago", "nome": "Manto Arcano", "custo": {"cristal": 6, "erva": 6}, "item": "manto_arcano"},
	{"id": "bracos_ferro", "estacao": "bigorna", "classe": "", "nome": "Braçadeiras de Ferro", "custo": {"ferro": 5, "pedra": 2}, "item": "bracos_ferro"},
	{"id": "bracos_runas", "estacao": "bigorna", "classe": "mago", "nome": "Braçadeiras Rúnicas", "custo": {"cristal": 9, "ferro": 3, "ouro": 80}, "item": "bracos_runas"},
	{"id": "cinto_guerra", "estacao": "bigorna", "classe": "", "nome": "Cinturão de Guerra", "custo": {"ferro": 7, "madeira": 4, "ouro": 70}, "item": "cinto_guerra"},
	# ---------------- alquimia
	{"id": "frasco", "estacao": "alquimia", "classe": "", "nome": "Fragmento de Frasco", "custo": {"erva": 6, "cristal": 3}, "frasco": 1,
		"desc": "+1 Frasco Rubro (até 7)."},
	{"id": "cinto_alquimista", "estacao": "alquimia", "classe": "", "nome": "Cinto do Alquimista", "custo": {"erva": 8, "madeira": 3}, "item": "cinto_alquimista"},
	{"id": "anel_sangue", "estacao": "alquimia", "classe": "", "nome": "Anel de Sangue", "custo": {"ferro": 3, "erva": 5, "ouro": 40}, "item": "anel_sangue"},
	{"id": "anel_brasa", "estacao": "alquimia", "classe": "", "nome": "Anel de Brasa", "custo": {"cristal": 6, "ferro": 4, "ouro": 90}, "item": "anel_brasa"},
	# ---------------- bancada
	{"id": "picareta", "estacao": "bancada", "classe": "cavaleiro", "nome": "Picareta Reforçada", "custo": {"ferro": 3, "madeira": 4}, "feito": "picareta",
		"desc": "Minera 50% mais rápido e rende mais."},
	{"id": "runa", "estacao": "bancada", "classe": "mago", "nome": "Runa de Extração", "custo": {"cristal": 3, "erva": 3}, "feito": "runa",
		"desc": "Extrai 50% mais rápido e rende mais."},
	{"id": "gibao", "estacao": "bancada", "classe": "", "nome": "Gibão de Couro", "custo": {"madeira": 4, "erva": 2}, "item": "gibao"},
	{"id": "bracos_couro", "estacao": "bancada", "classe": "", "nome": "Braçadeiras de Couro", "custo": {"madeira": 3, "erva": 2}, "item": "bracos_couro"},
	{"id": "cinto_couro", "estacao": "bancada", "classe": "", "nome": "Cinto de Couro", "custo": {"madeira": 2, "erva": 2}, "item": "cinto_couro"},
]


static func da_estacao(estacao: String, classe: String) -> Array:
	var out := []
	for r in LISTA:
		if (estacao == "" or r["estacao"] == estacao) and (r["classe"] == "" or r["classe"] == classe):
			out.append(r)
	return out


static func descricao(r: Dictionary) -> String:
	if r.has("item"):
		return Equip.item(r["item"]).get("desc", "")
	return r.get("desc", "")


## "feito", "disponivel" ou "bloqueado" (falta a receita anterior)
static func estado(r: Dictionary) -> String:
	if r.has("item") and Jogo.inventario.has(r["item"]):
		return "feito"
	if r.has("feito") and Jogo.feitos.has(r["feito"]):
		return "feito"
	if r.has("frasco") and Jogo.frascos_max >= 7:
		return "feito"
	if r.has("requer") and not Jogo.inventario.has(r["requer"]):
		return "bloqueado"
	return "disponivel"


static func craftar(r: Dictionary) -> bool:
	if estado(r) != "disponivel" or not Jogo.gastar_recursos(r["custo"]):
		return false
	if r.has("item"):
		Equip.ganhar(r["item"], false)
		# arma nova já vai para a mão
		if Equip.item(r["item"])["slot"] == "arma":
			Equip.equipar("arma", r["item"])
	elif r.has("feito"):
		Jogo.feitos[r["feito"]] = true
	elif r.has("frasco"):
		Jogo.frascos_max = mini(Jogo.frascos_max + 1, 7)
		Jogo.frascos = Jogo.frascos_max
	Jogo.compras_mudaram.emit()
	return true
