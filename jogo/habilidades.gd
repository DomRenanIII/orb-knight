class_name Habilidades
extends RefCounted
## ÁRVORE DE HABILIDADES no estilo God of War Ragnarök:
##  - Cada classe tem 3 árvores (abas). A última, FÚRIA, é a da Possessão (forma sombria) e é igual para as duas.
##  - Os nós ficam numa grade (coluna, linha) ligados aos "pais": só abre quando um pai foi aprendido.
##  - Alguns nós pedem um NÍVEL mínimo do personagem (como no God of War).
##  - Cada nó tem até 3 graus (Maestria I, II, III): cada grau custa pontos e soma o efeito de novo.
## "efeito" soma valores em player.mods (veja jogador.gd > recalcular_mods).

const FURIA := {"nome": "Fúria", "cor": Color(0.72, 0.35, 1.0), "icone": "possessao", "nos": [
	{"id": "possessao", "nome": "Possessão", "pos": Vector2i(1, 0), "pais": [], "nivel": 1, "custos": [1],
		"desc": "Desperta a coisa dentro de você. Com a barra de Fúria cheia, aperte Q: seus olhos escurecem, o dano sobe 50%, você rouba vida e aguenta mais pancada.",
		"efeito": {"furia": 1}},
	{"id": "furia_tempo", "nome": "Ira Duradoura", "pos": Vector2i(0, 1), "pais": ["possessao"], "nivel": 2, "custos": [1, 2, 2],
		"desc": "A Possessão dura +3 s por grau.", "efeito": {"furia_tempo": 3.0}},
	{"id": "furia_ganho", "nome": "Sangue Quente", "pos": Vector2i(2, 1), "pais": ["possessao"], "nivel": 2, "custos": [1, 2],
		"desc": "A barra de Fúria enche 30% mais rápido por grau.", "efeito": {"furia_ganho": 0.3}},
	{"id": "furia_roubo", "nome": "Fome Sombria", "pos": Vector2i(0, 2), "pais": ["furia_tempo"], "nivel": 5, "custos": [2, 2],
		"desc": "Possuído, você rouba +6% do dano por grau.", "efeito": {"furia_roubo": 0.06}},
	{"id": "furia_onda", "nome": "Erupção Sombria", "pos": Vector2i(2, 2), "pais": ["furia_ganho"], "nivel": 5, "custos": [2],
		"desc": "Ao ser possuído, uma onda roxa explode à sua volta, ferindo e empurrando os inimigos.", "efeito": {"furia_onda": 1}},
	{"id": "furia_dano", "nome": "Fúria Plena", "pos": Vector2i(1, 3), "pais": ["furia_roubo", "furia_onda"], "nivel": 8, "custos": [2, 3, 3],
		"desc": "Possuído, +20% de dano por grau.", "efeito": {"furia_dano": 0.2}},
	{"id": "inabalavel", "nome": "Inabalável", "pos": Vector2i(1, 4), "pais": ["furia_dano"], "nivel": 12, "custos": [3],
		"desc": "Possuído, nada te derruba: sem empurrões, sem atordoamento e o fôlego não acaba.", "efeito": {"inabalavel": 1}},
]}

const ARVORE := {
	"cavaleiro": [
		{"nome": "Lâmina", "cor": Color(0.9, 0.35, 0.28), "icone": "lamina1", "nos": [
			{"id": "lamina1", "nome": "Lâmina Afiada", "pos": Vector2i(1, 0), "pais": [], "nivel": 1, "custos": [1, 1, 2],
				"desc": "+1 de dano por grau em todos os ataques.", "efeito": {"dano": 1}},
			{"id": "critico", "nome": "Golpe Crítico", "pos": Vector2i(0, 1), "pais": ["lamina1"], "nivel": 2, "custos": [1, 2],
				"desc": "+8% de chance de dano dobrado por grau.", "efeito": {"critico": 0.08}},
			{"id": "investida", "nome": "Investida", "pos": Vector2i(2, 1), "pais": ["lamina1"], "nivel": 2, "custos": [1],
				"desc": "Seu rolamento (SHIFT) atropela e fere os inimigos no caminho.", "efeito": {"dash": 1}},
			{"id": "lamina2", "nome": "Lâmina Mestra", "pos": Vector2i(0, 2), "pais": ["critico"], "nivel": 5, "custos": [2, 2],
				"desc": "+2 de dano por grau.", "efeito": {"dano": 2}},
			{"id": "giro_amplo", "nome": "Giro Amplo", "pos": Vector2i(2, 2), "pais": ["investida"], "nivel": 4, "custos": [1, 2],
				"desc": "O Giro (R) alcança 20% mais longe por grau.", "efeito": {"raio_especial": 0.2}},
			{"id": "execucao", "nome": "Execução", "pos": Vector2i(0, 3), "pais": ["lamina2"], "nivel": 8, "custos": [3],
				"desc": "Dano triplo em inimigos com menos de 25% de vida.", "efeito": {"execucao": 1}},
			{"id": "recarga", "nome": "Fôlego de Guerra", "pos": Vector2i(2, 3), "pais": ["giro_amplo"], "nivel": 6, "custos": [1, 2],
				"desc": "Especial recarrega 15% mais rápido por grau.", "efeito": {"recarga_especial": 0.15}},
			{"id": "sede_sangue", "nome": "Sede de Sangue", "pos": Vector2i(1, 4), "pais": ["execucao", "recarga"], "nivel": 10, "custos": [2, 3],
				"desc": "Cura 6% do dano que você causa por grau.", "efeito": {"roubo": 0.06}},
		]},
		{"nome": "Guarda", "cor": Color(0.45, 0.62, 0.9), "icone": "vigor", "nos": [
			{"id": "vigor", "nome": "Vigor", "pos": Vector2i(1, 0), "pais": [], "nivel": 1, "custos": [1, 1, 2],
				"desc": "+20 de vida máxima por grau.", "efeito": {"vida": 20}},
			{"id": "pele_ferro", "nome": "Pele de Ferro", "pos": Vector2i(0, 1), "pais": ["vigor"], "nivel": 2, "custos": [1, 2],
				"desc": "Recebe 7% menos dano por grau.", "efeito": {"reducao": 0.07}},
			{"id": "folego", "nome": "Pulmões de Fole", "pos": Vector2i(2, 1), "pais": ["vigor"], "nivel": 2, "custos": [1, 1, 2],
				"desc": "+15 de fôlego máximo por grau.", "efeito": {"estamina": 15}},
			{"id": "regeneracao", "nome": "Regeneração", "pos": Vector2i(0, 2), "pais": ["pele_ferro"], "nivel": 5, "custos": [2, 2],
				"desc": "Recupera vida aos poucos (mais rápido a cada grau).", "efeito": {"regen": 0.4}},
			{"id": "esquiva", "nome": "Esquiva Perfeita", "pos": Vector2i(2, 2), "pais": ["folego"], "nivel": 4, "custos": [1, 2],
				"desc": "O rolamento te deixa invencível por mais tempo.", "efeito": {"iframes": 0.08}},
			{"id": "gole", "nome": "Gole Profundo", "pos": Vector2i(2, 3), "pais": ["esquiva"], "nivel": 6, "custos": [1, 2],
				"desc": "Frascos Rubros curam +15 por grau.", "efeito": {"frasco_cura": 15.0}},
			{"id": "segundo_folego", "nome": "Segundo Fôlego", "pos": Vector2i(0, 3), "pais": ["regeneracao"], "nivel": 10, "custos": [3],
				"desc": "Uma vez por vida, volta com 40% de vida ao cair.", "efeito": {"reviver": 1}},
		]},
		FURIA,
	],
	"mago": [
		{"nome": "Fogo", "cor": Color(0.95, 0.5, 0.2), "icone": "chama1", "nos": [
			{"id": "chama1", "nome": "Chama Viva", "pos": Vector2i(1, 0), "pais": [], "nivel": 1, "custos": [1, 1, 2],
				"desc": "+1 de dano nas magias por grau.", "efeito": {"dano": 1}},
			{"id": "explosao", "nome": "Grande Explosão", "pos": Vector2i(0, 1), "pais": ["chama1"], "nivel": 2, "custos": [1, 2],
				"desc": "Explosão da bola de fogo 25% maior por grau.", "efeito": {"raio_explosao": 0.25}},
			{"id": "faisca", "nome": "Faísca Crítica", "pos": Vector2i(2, 1), "pais": ["chama1"], "nivel": 2, "custos": [1, 2],
				"desc": "+8% de chance de dano dobrado por grau.", "efeito": {"critico": 0.08}},
			{"id": "chama2", "nome": "Fogo Ancestral", "pos": Vector2i(0, 2), "pais": ["explosao"], "nivel": 5, "custos": [2, 2],
				"desc": "+2 de dano nas magias por grau.", "efeito": {"dano": 2}},
			{"id": "brasas", "nome": "Brasas", "pos": Vector2i(2, 2), "pais": ["faisca"], "nivel": 4, "custos": [2],
				"desc": "Suas magias incendeiam os inimigos.", "efeito": {"arma_queimar": 1}},
			{"id": "bola_dupla", "nome": "Bola Dupla", "pos": Vector2i(1, 3), "pais": ["chama2", "brasas"], "nivel": 8, "custos": [3],
				"desc": "Lança duas bolas de fogo de uma vez.", "efeito": {"bola_dupla": 1}},
			{"id": "canalizacao", "nome": "Canalização", "pos": Vector2i(1, 4), "pais": ["bola_dupla"], "nivel": 10, "custos": [2, 3],
				"desc": "Ataca 12% mais rápido por grau.", "efeito": {"recarga_ataque": 0.12}},
		]},
		{"nome": "Gelo e Arcano", "cor": Color(0.5, 0.8, 1.0), "icone": "nova_ampla", "nos": [
			{"id": "mente", "nome": "Mente Desperta", "pos": Vector2i(1, 0), "pais": [], "nivel": 1, "custos": [1, 1, 2],
				"desc": "+15 de vida máxima por grau.", "efeito": {"vida": 15}},
			{"id": "nova_ampla", "nome": "Nova Ampla", "pos": Vector2i(0, 1), "pais": ["mente"], "nivel": 2, "custos": [1, 2],
				"desc": "A Nova de Gelo (R) alcança 20% mais longe por grau.", "efeito": {"raio_especial": 0.2}},
			{"id": "passo_arcano", "nome": "Passo Arcano", "pos": Vector2i(2, 1), "pais": ["mente"], "nivel": 3, "custos": [1],
				"desc": "Troca o rolamento (SHIFT) por um teleporte curto.", "efeito": {"dash": 1}},
			{"id": "congelamento", "nome": "Inverno Longo", "pos": Vector2i(0, 2), "pais": ["nova_ampla"], "nivel": 4, "custos": [1, 2],
				"desc": "Inimigos ficam congelados +0,8 s por grau.", "efeito": {"congelar": 0.8}},
			{"id": "armadura_gelo", "nome": "Armadura de Gelo", "pos": Vector2i(2, 2), "pais": ["passo_arcano"], "nivel": 5, "custos": [2, 2],
				"desc": "Recebe 8% menos dano por grau.", "efeito": {"reducao": 0.08}},
			{"id": "recarga_gelo", "nome": "Mente Fria", "pos": Vector2i(0, 3), "pais": ["congelamento"], "nivel": 7, "custos": [1, 2],
				"desc": "Especial recarrega 15% mais rápido por grau.", "efeito": {"recarga_especial": 0.15}},
			{"id": "regen_arcana", "nome": "Fonte Arcana", "pos": Vector2i(2, 3), "pais": ["armadura_gelo"], "nivel": 8, "custos": [2, 2],
				"desc": "Recupera vida aos poucos (mais rápido a cada grau).", "efeito": {"regen": 0.4}},
		]},
		FURIA,
	],
}

const ICONES := {"recarga_gelo": "recarga", "regen_arcana": "regeneracao", "faisca": "critico", "brasas": "chama2",
	"folego": "vigor", "esquiva": "investida", "gole": "regeneracao"}


static func ramos(classe: String) -> Array:
	return ARVORE.get(classe, ARVORE["cavaleiro"])


static func icone(id: String) -> Texture2D:
	var p := "res://UI/arte/icones/%s.png" % ICONES.get(id, id)
	if ResourceLoader.exists(p):
		return load(p)
	return load("res://UI/arte/icones/arvore/%s.png" % id) if ResourceLoader.exists("res://UI/arte/icones/arvore/%s.png" % id) else null


static func dados(classe: String, id: String) -> Dictionary:
	for ramo in ramos(classe):
		for no in ramo["nos"]:
			if no["id"] == id:
				return no
	return {}


## Grau aprendido (0 = nenhum). Saves antigos guardavam "true".
static func grau(compradas: Dictionary, id: String) -> int:
	var v = compradas.get(id, 0)
	if typeof(v) == TYPE_BOOL:
		return 1 if v else 0
	return int(v)


static func max_grau(no: Dictionary) -> int:
	return no["custos"].size()


## "maximo", "disponivel", "nivel" (falta nível), "bloqueada" (falta o pai)
static func estado(classe: String, id: String, compradas: Dictionary, nivel := 99) -> String:
	var no := dados(classe, id)
	if no.is_empty():
		return "bloqueada"
	var g := grau(compradas, id)
	if g >= max_grau(no):
		return "maximo"
	if g == 0:
		var ok: bool = no["pais"].is_empty()
		for p in no["pais"]:
			if grau(compradas, p) > 0:
				ok = true
		if not ok:
			return "bloqueada"
	if nivel < no["nivel"]:
		return "nivel"
	return "disponivel"


static func custo(classe: String, id: String, compradas: Dictionary) -> int:
	var no := dados(classe, id)
	var g := grau(compradas, id)
	return no["custos"][mini(g, no["custos"].size() - 1)] if not no.is_empty() else 0


## Ficha de cada habilidade para o painel do menu: tipo, como funciona no combate, como usar e
## qual animação mostrar na prévia (como os vídeos curtos da árvore do God of War).
const DETALHES := {
	# ---------------- guerreiro: Lâmina
	"lamina1": {"tipo": "Passiva", "anim": "ataque_direita", "uso": "Sempre ativa. Vale para o ataque normal (clique esquerdo / ENTER), o Giro e a Investida.",
		"combate": "Cada golpe da espada tira mais vida. Com 3 graus, um slime de nível 1 cai em um golpe a menos."},
	"critico": {"tipo": "Passiva", "anim": "ataque_direita", "uso": "Sempre ativa. Acontece sozinha, por sorte, em qualquer golpe.",
		"combate": "De vez em quando um golpe causa DANO DOBRADO (o número aparece maior). A Sorte dos equipamentos aumenta a chance."},
	"investida": {"tipo": "Muda um movimento", "anim": "rolar", "uso": "Role com SHIFT na direção dos inimigos.",
		"combate": "O rolamento vira um ataque: quem estiver no caminho leva o dano da sua espada. Ótimo para atravessar um grupo e sair do cerco."},
	"lamina2": {"tipo": "Passiva", "anim": "ataque_baixo", "uso": "Sempre ativa.",
		"combate": "Mais +2 de dano por grau em todos os golpes. É o maior aumento de dano da árvore."},
	"giro_amplo": {"tipo": "Melhora o Especial", "anim": "especial", "uso": "Use o Giro com R ou clique direito.",
		"combate": "O Giro pega inimigos mais longe. Bom quando você está cercado: espere eles chegarem e gire."},
	"execucao": {"tipo": "Passiva", "anim": "ataque_direita", "uso": "Sempre ativa. Funciona contra inimigos quase mortos (barra de vida no fim).",
		"combate": "Inimigos com menos de 25% de vida levam DANO TRIPLO: termina lutas longas e chefes na fase final."},
	"recarga": {"tipo": "Melhora o Especial", "anim": "especial", "uso": "Passiva. Veja a barrinha do Giro embaixo da vida.",
		"combate": "O Giro volta mais rápido, então você pode usá-lo muito mais vezes por luta."},
	"sede_sangue": {"tipo": "Passiva", "anim": "ataque_direita", "uso": "Sempre ativa. Bata para se curar.",
		"combate": "Parte do dano que você causa vira vida. Quanto mais agressivo, mais você aguenta."},
	# ---------------- guerreiro: Guarda
	"vigor": {"tipo": "Passiva", "anim": "idle", "uso": "Sempre ativa.", "combate": "Mais vida máxima: você aguenta mais pancadas antes de precisar de um Frasco."},
	"pele_ferro": {"tipo": "Passiva", "anim": "dano", "uso": "Sempre ativa.", "combate": "Todo dano que você recebe diminui. Soma com a Defesa das armaduras."},
	"folego": {"tipo": "Passiva", "anim": "rolar", "uso": "Sempre ativa. A barra verde embaixo da vida é o fôlego.",
		"combate": "Mais fôlego = mais ataques e rolamentos seguidos antes de ficar cansado."},
	"regeneracao": {"tipo": "Passiva", "anim": "idle", "uso": "Sempre ativa, mesmo lutando.", "combate": "A vida volta sozinha aos pouquinhos. Economiza Frascos entre as lutas."},
	"esquiva": {"tipo": "Melhora o rolamento", "anim": "rolar", "uso": "Role com SHIFT bem na hora em que o inimigo atacar.",
		"combate": "Você fica invencível por mais tempo no rolamento: fica mais fácil passar por dentro de um golpe sem tomar dano."},
	"gole": {"tipo": "Melhora os Frascos", "anim": "idle", "uso": "Beba um Frasco Rubro com F.", "combate": "Cada Frasco cura mais. Também para o sangramento, como antes."},
	"segundo_folego": {"tipo": "Passiva (1x por vida)", "anim": "morte", "uso": "Acontece sozinha quando sua vida chega a zero.",
		"combate": "Em vez de morrer, você volta com 40% da vida. Só uma vez até descansar ou morrer de verdade."},
	# ---------------- mago: Fogo
	"chama1": {"tipo": "Passiva", "anim": "ataque_direita", "uso": "Sempre ativa. Vale para a bola de fogo (clique esquerdo) e a Nova de Gelo.",
		"combate": "Cada magia tira mais vida."},
	"explosao": {"tipo": "Melhora o ataque", "anim": "ataque_direita", "uso": "Atire a bola de fogo no meio de um grupo.",
		"combate": "A explosão da bola de fogo fica maior e atinge mais inimigos de uma vez."},
	"faisca": {"tipo": "Passiva", "anim": "ataque_direita", "uso": "Sempre ativa.", "combate": "Chance de a magia causar DANO DOBRADO."},
	"chama2": {"tipo": "Passiva", "anim": "ataque_baixo", "uso": "Sempre ativa.", "combate": "Mais +2 de dano por grau em todas as magias."},
	"brasas": {"tipo": "Passiva", "anim": "ataque_direita", "uso": "Sempre ativa.", "combate": "Inimigos atingidos pegam fogo e perdem vida por alguns segundos."},
	"bola_dupla": {"tipo": "Melhora o ataque", "anim": "ataque_direita", "uso": "Ataque normalmente (clique esquerdo).",
		"combate": "Cada ataque lança DUAS bolas de fogo em leque: o dobro de dano em quem estiver na frente."},
	"canalizacao": {"tipo": "Passiva", "anim": "canalizar", "uso": "Sempre ativa.", "combate": "Você ataca mais rápido."},
	# ---------------- mago: Gelo e Arcano
	"mente": {"tipo": "Passiva", "anim": "idle", "uso": "Sempre ativa.", "combate": "Mais vida máxima."},
	"nova_ampla": {"tipo": "Melhora o Especial", "anim": "especial", "uso": "Use a Nova de Gelo com R ou clique direito.",
		"combate": "A Nova congela inimigos mais longe. Use quando estiver cercado e fuja ou bata neles congelados."},
	"passo_arcano": {"tipo": "Muda um movimento", "anim": "rolar", "uso": "Aperte SHIFT: em vez de rolar, você se teleporta.",
		"combate": "Um teleporte curto e invencível: atravessa inimigos e ataques e não para em paredes finas."},
	"congelamento": {"tipo": "Melhora o Especial", "anim": "especial", "uso": "Use a Nova de Gelo (R).", "combate": "Os inimigos ficam congelados por mais tempo."},
	"armadura_gelo": {"tipo": "Passiva", "anim": "dano", "uso": "Sempre ativa.", "combate": "Todo dano recebido diminui."},
	"recarga_gelo": {"tipo": "Melhora o Especial", "anim": "especial", "uso": "Passiva.", "combate": "A Nova de Gelo volta mais rápido."},
	"regen_arcana": {"tipo": "Passiva", "anim": "idle", "uso": "Sempre ativa.", "combate": "A vida volta sozinha aos pouquinhos."},
	# ---------------- Fúria (as duas classes)
	"possessao": {"tipo": "ATIVA · tecla Q", "anim": "furia", "uso": "Lute para encher a barra roxa de FÚRIA (embaixo do fôlego). Cheia, aperte Q.",
		"combate": "Por ~10 s: olhos negros e amarelos, +50% de dano, -25% de dano recebido, rouba vida e fica mais rápido. Use contra chefes e grupos grandes."},
	"furia_tempo": {"tipo": "Melhora a Possessão", "anim": "furia", "uso": "Passiva.", "combate": "A Possessão dura mais. A barra roxa esvazia mais devagar."},
	"furia_ganho": {"tipo": "Melhora a Possessão", "anim": "furia_ataque", "uso": "Passiva: bata e apanhe para encher a barra.",
		"combate": "A barra de Fúria enche mais rápido: você entra em Possessão mais vezes por luta."},
	"furia_roubo": {"tipo": "Melhora a Possessão", "anim": "furia_ataque", "uso": "Passiva, só possuído.", "combate": "Possuído, você rouba ainda mais vida a cada golpe."},
	"furia_onda": {"tipo": "Melhora a Possessão", "anim": "furia", "uso": "Aperte Q perto dos inimigos.",
		"combate": "Ao ser possuído, uma onda roxa explode à sua volta e fere todos por perto. Use cercado!"},
	"furia_dano": {"tipo": "Melhora a Possessão", "anim": "furia_ataque", "uso": "Passiva, só possuído.", "combate": "Possuído, seu dano sobe ainda mais."},
	"inabalavel": {"tipo": "Melhora a Possessão", "anim": "furia", "uso": "Passiva, só possuído.",
		"combate": "Possuído, ninguém te empurra nem te atordoa e o fôlego não acaba: ataque e role sem parar."},
}

const NOMES_EFEITO := {
	"dano": ["Dano", "+%d", 1.0], "critico": ["Chance de crítico", "+%d%%", 100.0], "dash": ["", "", 0.0],
	"raio_especial": ["Alcance do especial", "+%d%%", 100.0], "execucao": ["", "", 0.0],
	"recarga_especial": ["Recarga do especial", "-%d%% tempo", 100.0], "roubo": ["Roubo de vida", "%d%% do dano", 100.0],
	"vida": ["Vida máxima", "+%d", 1.0], "reducao": ["Dano recebido", "-%d%%", 100.0], "estamina": ["Fôlego", "+%d", 1.0],
	"regen": ["Regeneração", "+%.1f/s", 1.0], "iframes": ["Invencível no rolamento", "+%.2f s", 1.0],
	"frasco_cura": ["Cura do Frasco", "+%d", 1.0], "reviver": ["", "", 0.0], "raio_explosao": ["Tamanho da explosão", "+%d%%", 100.0],
	"arma_queimar": ["", "", 0.0], "bola_dupla": ["", "", 0.0], "recarga_ataque": ["Velocidade de ataque", "+%d%%", 100.0],
	"congelar": ["Tempo congelado", "+%.1f s", 1.0], "furia": ["", "", 0.0], "furia_tempo": ["Duração da Possessão", "+%d s", 1.0],
	"furia_ganho": ["Ganho de Fúria", "+%d%%", 100.0], "furia_roubo": ["Roubo de vida possuído", "+%d%%", 100.0],
	"furia_onda": ["", "", 0.0], "furia_dano": ["Dano possuído", "+%d%%", 100.0], "inabalavel": ["", "", 0.0],
}


static func detalhes(id: String) -> Dictionary:
	return DETALHES.get(id, {"tipo": "Passiva", "anim": "idle", "uso": "", "combate": ""})


## "Dano: +2 → +3" (total no grau atual e no próximo)
static func texto_efeito(no: Dictionary, g: int) -> String:
	var linhas := []
	for k in no.get("efeito", {}):
		var info: Array = NOMES_EFEITO.get(k, ["", "", 0.0])
		if info[0] == "":
			continue
		var v: float = no["efeito"][k] * info[2]
		var agora: String = (info[1] % (v * g)) if g > 0 else "—"
		if g >= max_grau(no):
			linhas.append("%s: %s" % [info[0], agora])
		else:
			linhas.append("%s: %s  →  %s" % [info[0], agora, info[1] % (v * (g + 1))])
	return "\n".join(linhas)
