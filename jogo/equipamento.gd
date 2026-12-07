class_name Equip
extends RefCounted
## EQUIPAMENTO (no espírito de God of War Ragnarök + Dark Souls)
##  - Espaços: Arma, Peitoral, Braçadeiras, Cinturão, Amuleto e dois Anéis.
##  - Cada peça tem raridade (Comum, Raro, Épico, Lendário) e atributos de combate:
##      Força (dano físico), Rúnico (magia e especial), Defesa, Vitalidade (vida), Sorte (crítico e Essência)
##      e Recarga (especial mais rápido) — iguais aos de God of War.
##  - Os ATRIBUTOS DE ALMA (Dark Souls) sobem no altar gastando Essência: Vigor, Fôlego, Força, Arcano e Sorte.
##  - As peças vêm de baús, chefes, forja/bancadas e comerciantes.

const SLOTS := ["arma", "peitoral", "bracos", "cintura", "amuleto", "anel1", "anel2"]
const NOME_SLOT := {"arma": "Arma", "peitoral": "Peitoral", "bracos": "Braçadeiras", "cintura": "Cinturão",
	"amuleto": "Amuleto", "anel1": "Anel I", "anel2": "Anel II"}
const STATS := ["forca", "runico", "defesa", "vitalidade", "sorte", "recarga"]
const NOME_STAT := {"forca": "Força", "runico": "Rúnico", "defesa": "Defesa", "vitalidade": "Vitalidade",
	"sorte": "Sorte", "recarga": "Recarga"}
const COR_STAT := {"forca": Color(0.95, 0.4, 0.3), "runico": Color(0.6, 0.55, 1.0), "defesa": Color(0.55, 0.75, 0.95),
	"vitalidade": Color(0.45, 0.9, 0.45), "sorte": Color(1.0, 0.85, 0.35), "recarga": Color(0.75, 0.5, 0.95)}
const RARIDADE := {
	"comum": ["Comum", Color(0.78, 0.76, 0.72)], "raro": ["Raro", Color(0.42, 0.66, 1.0)],
	"epico": ["Épico", Color(0.78, 0.46, 1.0)], "lendario": ["Lendário", Color(1.0, 0.7, 0.25)],
}

## efeitos especiais somam direto em player.mods
const ITENS := {
	# ---------------- armas do cavaleiro (o "tier" muda o desenho da espada)
	"espada0": {"nome": "Espada do Orb", "slot": "arma", "classe": "cavaleiro", "tier": 0, "raridade": "comum",
		"stats": {"forca": 10}, "desc": "A espada de sempre, com a fita roxa enrolada."},
	"espada1": {"nome": "Espada Longa", "slot": "arma", "classe": "cavaleiro", "tier": 1, "raridade": "raro",
		"stats": {"forca": 22, "sorte": 4}, "efeitos": {"alcance": 0.15}, "desc": "Lâmina mais longa: 15% mais alcance."},
	"espada2": {"nome": "Lâmina Glacial", "slot": "arma", "classe": "cavaleiro", "tier": 2, "raridade": "epico",
		"stats": {"forca": 32, "runico": 8}, "efeitos": {"alcance": 0.15, "arma_lentidao": 1.0}, "desc": "Os golpes deixam os inimigos lentos."},
	"espada3": {"nome": "Matadragões", "slot": "arma", "classe": "cavaleiro", "tier": 3, "raridade": "lendario",
		"stats": {"forca": 46, "runico": 10, "defesa": 6}, "efeitos": {"alcance": 0.25, "arma_lentidao": 1.0, "arma_queimar": 1.0},
		"desc": "Golpes lentificam e incendeiam."},
	# ---------------- cajados do mago
	"cajado0": {"nome": "Cajado de Safira", "slot": "arma", "classe": "mago", "tier": 0, "raridade": "comum",
		"stats": {"runico": 10}, "desc": "O cajado de sempre."},
	"cajado1": {"nome": "Cajado de Gelo", "slot": "arma", "classe": "mago", "tier": 1, "raridade": "raro",
		"stats": {"runico": 22, "recarga": 6}, "efeitos": {"arma_lentidao": 1.0}, "desc": "As bolas deixam os inimigos lentos."},
	"cajado2": {"nome": "Cajado Solar", "slot": "arma", "classe": "mago", "tier": 2, "raridade": "epico",
		"stats": {"runico": 32, "forca": 6}, "efeitos": {"arma_lentidao": 1.0, "raio_explosao": 0.3}, "desc": "Explosão 30% maior."},
	"cajado3": {"nome": "Cajado Arcano", "slot": "arma", "classe": "mago", "tier": 3, "raridade": "lendario",
		"stats": {"runico": 46, "recarga": 12, "sorte": 6}, "efeitos": {"arma_lentidao": 1.0, "raio_explosao": 0.3, "arma_perfura": 1.0},
		"desc": "As bolas de fogo atravessam os inimigos."},
	# ---------------- peitorais
	"gibao": {"nome": "Gibão de Couro", "slot": "peitoral", "raridade": "comum", "stats": {"defesa": 8, "vitalidade": 4},
		"desc": "Couro curtido da vila. Melhor que nada."},
	"couraca_ferro": {"nome": "Couraça de Ferro", "slot": "peitoral", "raridade": "raro", "stats": {"defesa": 18, "vitalidade": 6},
		"desc": "Forjada por Doran. Pesada e confiável."},
	"manto_arcano": {"nome": "Manto Arcano", "slot": "peitoral", "raridade": "raro", "stats": {"runico": 10, "defesa": 10},
		"efeitos": {"regen": 0.35}, "desc": "Bordado com runas que fecham feridas devagar."},
	"cota_malha": {"nome": "Cota de Malha do Mineiro", "slot": "peitoral", "raridade": "epico", "stats": {"defesa": 26, "vitalidade": 10, "forca": 4},
		"desc": "Anéis de ferro das Minas que Choram."},
	"veste_penitente": {"nome": "Veste do Penitente", "slot": "peitoral", "raridade": "lendario",
		"stats": {"defesa": 20, "runico": 18, "sorte": 10}, "efeitos": {"furia_ganho": 0.2}, "desc": "Quem a vestiu se açoitava em nome do Eclipse."},
	# ---------------- braçadeiras
	"bracos_couro": {"nome": "Braçadeiras de Couro", "slot": "bracos", "raridade": "comum", "stats": {"forca": 4, "defesa": 4},
		"desc": "Protegem os pulsos do Orb (de algum jeito)."},
	"bracos_ferro": {"nome": "Braçadeiras de Ferro", "slot": "bracos", "raridade": "raro", "stats": {"forca": 8, "defesa": 8},
		"desc": "Feitas na bigorna."},
	"bracos_furia": {"nome": "Braçadeiras da Fúria", "slot": "bracos", "raridade": "epico", "stats": {"forca": 14, "recarga": 10},
		"efeitos": {"furia_ganho": 0.25}, "desc": "A Fúria enche 25% mais rápido."},
	"bracos_runas": {"nome": "Braçadeiras Rúnicas", "slot": "bracos", "raridade": "epico", "stats": {"runico": 14, "recarga": 12},
		"desc": "Runas de cristal brilham ao conjurar."},
	# ---------------- cinturões
	"cinto_couro": {"nome": "Cinto de Couro", "slot": "cintura", "raridade": "comum", "stats": {"vitalidade": 6},
		"desc": "Segura o que tiver de segurar."},
	"cinto_alquimista": {"nome": "Cinto do Alquimista", "slot": "cintura", "raridade": "raro", "stats": {"vitalidade": 8, "sorte": 4},
		"efeitos": {"frasco_cura": 15.0}, "desc": "Frascos Rubros curam 15 a mais."},
	"cinto_guerra": {"nome": "Cinturão de Guerra", "slot": "cintura", "raridade": "epico", "stats": {"forca": 10, "vitalidade": 12},
		"desc": "Fivela com o brasão de uma ordem extinta."},
	# ---------------- amuletos
	"amuleto_vida": {"nome": "Amuleto da Vida", "slot": "amuleto", "raridade": "raro", "stats": {"vitalidade": 15},
		"desc": "Uma gota de sangue de Orbe dentro do vidro."},
	"coroa_ossian": {"nome": "Coroa de Ossian", "slot": "amuleto", "raridade": "lendario", "stats": {"vitalidade": 20, "defesa": 10, "forca": 6},
		"desc": "Relíquia do Rei Sem Carne. Pesa como um reino perdido."},
	"lamina_furia": {"nome": "Emblema da Fúria", "slot": "amuleto", "raridade": "lendario", "stats": {"forca": 12, "runico": 12},
		"efeitos": {"roubo": 0.08, "furia_ganho": 0.3, "golpe_roxo": 1.0}, "desc": "Arrancado da Fome Sem Rosto. Seus golpes ficam roxos e roubam vida."},
	# ---------------- anéis
	"anel_ferro": {"nome": "Anel de Ferro", "slot": "anel", "raridade": "comum", "stats": {"defesa": 5}, "desc": "Simples."},
	"anel_sangue": {"nome": "Anel de Sangue", "slot": "anel", "raridade": "raro", "stats": {"forca": 6}, "efeitos": {"roubo": 0.04},
		"desc": "Cura 4% do dano que você causa."},
	"anel_sorte": {"nome": "Anel do Trevo Negro", "slot": "anel", "raridade": "raro", "stats": {"sorte": 15}, "desc": "Mais críticos e mais Essência."},
	"anel_rapidez": {"nome": "Anel da Pressa", "slot": "anel", "raridade": "raro", "stats": {"recarga": 15}, "desc": "Especial volta mais rápido."},
	"anel_vento": {"nome": "Anel do Vento", "slot": "anel", "raridade": "raro", "stats": {"sorte": 4}, "efeitos": {"velocidade": 0.12},
		"desc": "Anda 12% mais rápido."},
	"anel_brasa": {"nome": "Anel de Brasa", "slot": "anel", "raridade": "epico", "stats": {"forca": 8, "runico": 8}, "efeitos": {"arma_queimar": 1.0},
		"desc": "Seus golpes incendeiam."},
	"anel_vigia": {"nome": "Anel do Vigia", "slot": "anel", "raridade": "epico", "stats": {"vitalidade": 10, "defesa": 8}, "desc": "Nunca dorme."},
}

## ATRIBUTOS DE ALMA (Dark Souls): sobem no altar com Essência
const ATRIBUTOS := {
	"vigor": {"nome": "Vigor", "desc": "+5 Vitalidade (vida máxima)", "stat": "vitalidade", "valor": 5},
	"folego": {"nome": "Fôlego", "desc": "+8 de fôlego máximo", "stat": "", "valor": 8},
	"forca": {"nome": "Força", "desc": "+4 Força (dano dos golpes)", "stat": "forca", "valor": 4},
	"arcano": {"nome": "Arcano", "desc": "+4 Rúnico (magia e especial)", "stat": "runico", "valor": 4},
	"sorte": {"nome": "Sorte", "desc": "+3 Sorte (crítico e Essência)", "stat": "sorte", "valor": 3},
}


static func item(id: String) -> Dictionary:
	return ITENS.get(id, {})


static func serve(id: String, slot: String) -> bool:
	var it := item(id)
	if it.is_empty():
		return false
	var s: String = it["slot"]
	if s == "anel":
		return slot in ["anel1", "anel2"]
	return s == slot and (it.get("classe", "") == "" or it["classe"] == Jogo.classe)


static func cor(id: String) -> Color:
	return RARIDADE[item(id).get("raridade", "comum")][1]


static func icone(id: String) -> Texture2D:
	var p := "res://UI/arte/itens/%s.png" % id
	return load(p) if ResourceLoader.exists(p) else null


static func ganhar(id: String, equipar_se_vazio := true) -> void:
	if not ITENS.has(id):
		return
	Jogo.inventario[id] = int(Jogo.inventario.get(id, 0)) + 1
	if equipar_se_vazio:
		for s in SLOTS:
			if serve(id, s) and Jogo.equipado.get(s, "") == "":
				equipar(s, id)
				break
	Jogo.compras_mudaram.emit()


static func equipar(slot: String, id: String) -> void:
	if id != "" and not serve(id, slot):
		return
	# o mesmo anel não vai nos dois dedos
	if slot in ["anel1", "anel2"] and id != "":
		var outro := "anel2" if slot == "anel1" else "anel1"
		if Jogo.equipado.get(outro, "") == id and int(Jogo.inventario.get(id, 0)) < 2:
			Jogo.equipado[outro] = ""
	Jogo.equipado[slot] = id
	if slot == "arma":
		Jogo.tier_arma = int(item(id).get("tier", 0)) if id != "" else 0
	Jogo.compras_mudaram.emit()


## Soma dos atributos de combate: peças equipadas + atributos de alma
static func stats_totais(equipado := {}) -> Dictionary:
	if equipado.is_empty():
		equipado = Jogo.equipado
	var t := {}
	for k in STATS:
		t[k] = 0
	for s in SLOTS:
		var it := item(equipado.get(s, ""))
		for k in it.get("stats", {}):
			t[k] += it["stats"][k]
	for a in ATRIBUTOS:
		var st: String = ATRIBUTOS[a]["stat"]
		if st != "":
			t[st] += int(Jogo.atributos.get(a, 0)) * ATRIBUTOS[a]["valor"]
	return t


static func efeitos_totais(equipado := {}) -> Dictionary:
	if equipado.is_empty():
		equipado = Jogo.equipado
	var e := {}
	for s in SLOTS:
		var it := item(equipado.get(s, ""))
		for k in it.get("efeitos", {}):
			e[k] = e.get(k, 0.0) + it["efeitos"][k]
	return e


## Converte os atributos em números do jogo (usado no jogador e nas comparações do menu)
static func derivados(st: Dictionary, classe: String) -> Dictionary:
	var principal: int = st["forca"] if classe == "cavaleiro" else st["runico"]
	var secundario: int = st["runico"] if classe == "cavaleiro" else st["forca"]
	return {
		"dano": int(principal / 6.0 + secundario / 14.0),
		"especial": 1.0 + st["runico"] / 80.0,
		"reducao": st["defesa"] / (st["defesa"] + 110.0),
		"vida": st["vitalidade"] * 2,
		"critico": st["sorte"] * 0.004,
		"essencia": st["sorte"] * 0.01,
		"recarga": st["recarga"] / (st["recarga"] + 120.0),
	}


## Dark Souls: custo em Essência para subir o próximo nível de alma
static func custo_nivel(nivel_alma: int) -> int:
	return int(40 + nivel_alma * 18 + pow(nivel_alma, 2.0) * 2.4)


static func nivel_alma() -> int:
	var n := 0
	for a in ATRIBUTOS:
		n += int(Jogo.atributos.get(a, 0))
	return n


## Equipamento inicial e conversão de saves antigos (itens/feitos viraram peças)
static func preparar_inicio() -> void:
	var arma := "espada0" if Jogo.classe == "cavaleiro" else "cajado0"
	var base := "espada" if Jogo.classe == "cavaleiro" else "cajado"
	if Jogo.inventario.is_empty():
		for i in range(Jogo.tier_arma + 1):
			Jogo.inventario[base + str(i)] = 1
	for s in SLOTS:
		if not Jogo.equipado.has(s):
			Jogo.equipado[s] = ""
	if Jogo.equipado["arma"] == "" or not Jogo.inventario.has(Jogo.equipado["arma"]):
		var melhor := arma
		for i in range(3, -1, -1):
			if Jogo.inventario.has(base + str(i)):
				melhor = base + str(i)
				break
		Jogo.inventario[melhor] = maxi(1, int(Jogo.inventario.get(melhor, 0)))
		Jogo.equipado["arma"] = melhor
	Jogo.tier_arma = int(item(Jogo.equipado["arma"]).get("tier", 0))
	var conv := {"couraca": "couraca_ferro", "manto": "manto_arcano", "coroa_ossian": "coroa_ossian", "lamina_furia": "lamina_furia"}
	for f in conv:
		if Jogo.feitos.has(f) and not Jogo.inventario.has(conv[f]):
			ganhar(conv[f])
	var conv2 := {"amuleto": "amuleto_vida", "botas": "anel_vento"}
	for f in conv2:
		if Jogo.itens.has(f) and not Jogo.inventario.has(conv2[f]):
			ganhar(conv2[f])
