class_name Habilidades
extends RefCounted
## Árvore de habilidades (comprada com pontos de XP). Cada classe tem 3 ramos de 4 habilidades;
## dentro de um ramo, cada habilidade exige a anterior.
## "efeito" soma valores em player.mods (veja jogador.gd > recalcular_mods).

const ARVORE := {
	"cavaleiro": [
		{"nome": "Fúria", "cor": Color(0.85, 0.3, 0.25), "nos": [
			{"id": "lamina1", "nome": "Lâmina Afiada", "custo": 1, "desc": "+1 de dano em todos os ataques.", "efeito": {"dano": 1}},
			{"id": "critico", "nome": "Golpe Crítico", "custo": 1, "desc": "15% de chance de causar dano dobrado.", "efeito": {"critico": 0.15}},
			{"id": "lamina2", "nome": "Lâmina Mestra", "custo": 2, "desc": "+2 de dano em todos os ataques.", "efeito": {"dano": 2}},
			{"id": "execucao", "nome": "Execução", "custo": 2, "desc": "Dano triplo em inimigos com menos de 25% de vida.", "efeito": {"execucao": 1}},
		]},
		{"nome": "Guarda", "cor": Color(0.45, 0.6, 0.85), "nos": [
			{"id": "vigor", "nome": "Vigor", "custo": 1, "desc": "+25 de vida máxima.", "efeito": {"vida": 25}},
			{"id": "pele_ferro", "nome": "Pele de Ferro", "custo": 1, "desc": "Recebe 12% menos dano.", "efeito": {"reducao": 0.12}},
			{"id": "regeneracao", "nome": "Regeneração", "custo": 2, "desc": "Recupera 1 de vida a cada 1,5 s.", "efeito": {"regen": 0.67}},
			{"id": "segundo_folego", "nome": "Segundo Fôlego", "custo": 2, "desc": "Uma vez por partida, volta com 40% de vida ao cair.", "efeito": {"reviver": 1}},
		]},
		{"nome": "Técnica", "cor": Color(0.9, 0.75, 0.35), "nos": [
			{"id": "investida", "nome": "Investida", "custo": 1, "desc": "Seu rolamento (SHIFT) atropela e fere os inimigos no caminho.", "efeito": {"dash": 1}},
			{"id": "giro_amplo", "nome": "Giro Amplo", "custo": 1, "desc": "O Giro (R) alcança 35% mais longe.", "efeito": {"raio_especial": 0.35}},
			{"id": "recarga", "nome": "Fôlego de Guerra", "custo": 2, "desc": "Especial recarrega 30% mais rápido.", "efeito": {"recarga_especial": 0.3}},
			{"id": "sede_sangue", "nome": "Sede de Sangue", "custo": 2, "desc": "Cura 12% do dano que você causa.", "efeito": {"roubo": 0.12}},
		]},
	],
	"mago": [
		{"nome": "Fogo", "cor": Color(0.95, 0.5, 0.2), "nos": [
			{"id": "chama1", "nome": "Chama Viva", "custo": 1, "desc": "+1 de dano nas magias.", "efeito": {"dano": 1}},
			{"id": "explosao", "nome": "Grande Explosão", "custo": 1, "desc": "Explosão da bola de fogo 50% maior.", "efeito": {"raio_explosao": 0.5}},
			{"id": "chama2", "nome": "Fogo Ancestral", "custo": 2, "desc": "+2 de dano nas magias.", "efeito": {"dano": 2}},
			{"id": "bola_dupla", "nome": "Bola Dupla", "custo": 2, "desc": "Lança duas bolas de fogo de uma vez.", "efeito": {"bola_dupla": 1}},
		]},
		{"nome": "Gelo", "cor": Color(0.5, 0.8, 1.0), "nos": [
			{"id": "nova_ampla", "nome": "Nova Ampla", "custo": 1, "desc": "A Nova de Gelo (R) alcança 35% mais longe.", "efeito": {"raio_especial": 0.35}},
			{"id": "congelamento", "nome": "Inverno Longo", "custo": 1, "desc": "Inimigos ficam congelados +1,5 s.", "efeito": {"congelar": 1.5}},
			{"id": "armadura_gelo", "nome": "Armadura de Gelo", "custo": 2, "desc": "Recebe 15% menos dano.", "efeito": {"reducao": 0.15}},
			{"id": "recarga_gelo", "nome": "Mente Fria", "custo": 2, "desc": "Especial recarrega 30% mais rápido.", "efeito": {"recarga_especial": 0.3}},
		]},
		{"nome": "Arcano", "cor": Color(0.75, 0.55, 1.0), "nos": [
			{"id": "mente", "nome": "Mente Desperta", "custo": 1, "desc": "+20 de vida máxima.", "efeito": {"vida": 20}},
			{"id": "passo_arcano", "nome": "Passo Arcano", "custo": 1, "desc": "Troca o rolamento (SHIFT) por um teleporte curto.", "efeito": {"dash": 1}},
			{"id": "canalizacao", "nome": "Canalização", "custo": 2, "desc": "Ataca 25% mais rápido.", "efeito": {"recarga_ataque": 0.25}},
			{"id": "regen_arcana", "nome": "Fonte Arcana", "custo": 2, "desc": "Recupera 1 de vida a cada 1,5 s.", "efeito": {"regen": 0.67}},
		]},
	],
}

const ICONES := {
	"recarga_gelo": "recarga", "regen_arcana": "regeneracao",
}


static func ramos(classe: String) -> Array:
	return ARVORE.get(classe, ARVORE["cavaleiro"])


static func icone(id: String) -> Texture2D:
	var nome: String = ICONES.get(id, id)
	return load("res://UI/arte/icones/%s.png" % nome)


## Retorna "comprada", "disponivel" ou "bloqueada"
static func estado(classe: String, id: String, compradas: Dictionary) -> String:
	if compradas.has(id):
		return "comprada"
	for ramo in ramos(classe):
		var nos: Array = ramo["nos"]
		for i in nos.size():
			if nos[i]["id"] == id:
				if i == 0 or compradas.has(nos[i - 1]["id"]):
					return "disponivel"
				return "bloqueada"
	return "bloqueada"


static func dados(classe: String, id: String) -> Dictionary:
	for ramo in ramos(classe):
		for no in ramo["nos"]:
			if no["id"] == id:
				return no
	return {}
