class_name Receitas
extends RefCounted
## Craft com madeira, pedra, ferro, cristal e erva.
## O CAVALEIRO usa a FORJA (metal e couro). O MAGO usa o GRIMÓRIO (madeira, cristal e ervas).
## Tipos: "arma" (sobe o tier da arma), "feito" (bônus permanente), "frasco" (+1 frasco máximo),
##        "consumivel" (vai pro inventário).

const LISTA := {
	"cavaleiro": {
		"titulo": "Forja de Doran",
		"itens": [
			{"id": "picareta", "nome": "Picareta Reforçada", "icone": "picareta", "tipo": "feito",
				"custo": {"madeira": 4, "ferro": 3}, "desc": "Minera 50% mais rápido e rende 50% mais."},
			{"id": "arma1", "nome": "Espada Longa", "icone": "espada1", "tipo": "arma", "tier": 1,
				"custo": {"ferro": 6, "madeira": 4}, "desc": "+2 de dano e mais alcance."},
			{"id": "couraca", "nome": "Couraça de Ferro", "icone": "couraca", "tipo": "feito",
				"custo": {"ferro": 10, "pedra": 6}, "desc": "Recebe 15% menos dano."},
			{"id": "arma2", "nome": "Lâmina Glacial", "icone": "espada2", "tipo": "arma", "tier": 2,
				"custo": {"ferro": 12, "cristal": 5}, "desc": "+4 de dano. Golpes deixam os inimigos lentos."},
			{"id": "frasco", "nome": "Frasco Rubro (vazio)", "icone": "frasco", "tipo": "frasco",
				"custo": {"ferro": 3, "erva": 5}, "desc": "+1 Frasco Rubro máximo (até 7)."},
			{"id": "arma3", "nome": "Matadragões", "icone": "espada3", "tipo": "arma", "tier": 3,
				"custo": {"ferro": 20, "cristal": 10, "pedra": 8}, "desc": "+7 de dano. Lentidão e fogo."},
		],
	},
	"mago": {
		"titulo": "Grimório do Mago",
		"itens": [
			{"id": "runa", "nome": "Runa de Extração", "icone": "runa", "tipo": "feito",
				"custo": {"cristal": 3, "pedra": 4}, "desc": "Extrai 50% mais rápido e rende 50% mais."},
			{"id": "arma1", "nome": "Cajado de Gelo", "icone": "cajado1", "tipo": "arma", "tier": 1,
				"custo": {"madeira": 6, "cristal": 4}, "desc": "+2 de dano. Bolas de fogo deixam lento."},
			{"id": "manto", "nome": "Manto Rúnico", "icone": "manto", "tipo": "feito",
				"custo": {"erva": 6, "cristal": 6}, "desc": "Recebe 12% menos dano e regenera vida devagar."},
			{"id": "arma2", "nome": "Cajado Solar", "icone": "cajado2", "tipo": "arma", "tier": 2,
				"custo": {"madeira": 8, "cristal": 10, "ferro": 2}, "desc": "+4 de dano e explosão maior."},
			{"id": "frasco", "nome": "Frasco Destilado", "icone": "frasco", "tipo": "frasco",
				"custo": {"cristal": 2, "erva": 4}, "desc": "+1 Frasco Rubro máximo (até 7)."},
			{"id": "arma3", "nome": "Cajado Arcano", "icone": "cajado3", "tipo": "arma", "tier": 3,
				"custo": {"madeira": 10, "cristal": 18, "ferro": 4}, "desc": "+7 de dano. As bolas atravessam inimigos."},
		],
	},
}


static func lista(classe: String) -> Dictionary:
	return LISTA.get(classe, LISTA["cavaleiro"])


## "feito", "disponivel" ou "bloqueado" (arma de tier acima do próximo)
static func estado(item: Dictionary) -> String:
	match item["tipo"]:
		"arma":
			if Jogo.tier_arma >= item["tier"]:
				return "feito"
			return "disponivel" if Jogo.tier_arma == item["tier"] - 1 else "bloqueado"
		"feito":
			return "feito" if Jogo.feitos.has(item["id"]) else "disponivel"
		"frasco":
			return "feito" if Jogo.frascos_max >= 7 else "disponivel"
	return "disponivel"


static func craftar(item: Dictionary) -> bool:
	if estado(item) != "disponivel":
		return false
	if not Jogo.gastar_recursos(item["custo"]):
		return false
	match item["tipo"]:
		"arma":
			Jogo.tier_arma = item["tier"]
		"feito":
			Jogo.feitos[item["id"]] = true
		"frasco":
			Jogo.frascos_max += 1
			Jogo.frascos += 1
	Jogo.compras_mudaram.emit()
	return true
