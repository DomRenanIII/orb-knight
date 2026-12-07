class_name Roteiro
extends RefCounted
## Todo o texto do Modo História: cinemáticas, diálogos, notas e falas dos chefes.
##
## ORB KNIGHT — O ÚLTIMO FRAGMENTO
## Vael-Mora era iluminada por Orbes: deuses de luz que flutuavam sobre o reino.
## O Bispo Caliban pregou que deuses que sangram não merecem altar — e aprendeu a devorá-los.
## Os Orbes caíram, o reino apodreceu e a Igreja do Eclipse passou a enforcar quem ainda rezava para a luz.
## Você é um fragmento do último Orbe, despertado num altar de brasa. Cada morte arranca um pedaço de você.

const CINEMATICAS := {
	"prologo": [
		{"img": "01_deuses.png", "texto": [
			"Antes do Eclipse, Vael-Mora não conhecia a noite.",
			"Os Orbes pairavam sobre o reino — deuses de luz, mudos e generosos. Não pediam orações. Só ardiam.",
		]},
		{"img": "03_bispo.png", "texto": [
			"Então veio Caliban, bispo da Igreja do Eclipse.",
			"\"Um deus que sangra não é um deus\", pregava. \"É só carne que brilha.\"",
			"E ele aprendeu a devorá-los.",
		]},
		{"img": "02_queda.png", "texto": [
			"Os Orbes caíram como brasas de um incêndio que ninguém viu começar.",
			"Cada um que Caliban engolia deixava o céu um pouco mais escuro — e ele, um pouco menos humano.",
		]},
		{"img": "04_ruina.png", "texto": [
			"Sem luz, as colheitas morreram. Depois os animais. Depois a misericórdia.",
			"A Igreja chamou a fome de penitência. E enforcou quem ainda olhava para o céu.",
		]},
		{"img": "05_despertar.png", "texto": [
			"Mas um Orbe se partiu antes de ser devorado.",
			"Um fragmento rolou até um altar esquecido, entre as cinzas de uma vila sem nome.",
			"E abriu os olhos.",
		]},
	],
	"final_eclipse": [
		{"img": "06_final_eclipse.png", "texto": [
			"Você devorou o Eclipse. Cada deus que Caliban engoliu agora grita dentro de você.",
			"O céu não voltou a brilhar. Mas ninguém mais é enforcado em Vael-Mora.",
			"Não há quem ouse rezar para outro deus.",
			"FIM — O Novo Eclipse",
		]},
	],
	"final_amanhecer": [
		{"img": "07_final_amanhecer.png", "texto": [
			"Você se partiu em mil brasas, e cada uma subiu para o lugar de onde os Orbes caíram.",
			"Pela primeira vez em uma geração, o sol nasceu sobre Vael-Mora.",
			"Ninguém lembra seu nome. Os que sobreviveram só lembram que a manhã voltou vermelha.",
			"FIM — O Amanhecer Rubro",
		]},
	],
}

const REGIOES := {
	"vila": ["Vila de Cinzas", "onde a fé foi enforcada"],
	"bosque": ["Bosque dos Enforcados", "as árvores ainda carregam os frutos da Igreja"],
	"minas": ["Minas que Choram", "eles cavaram até a luz acabar"],
	"catedral": ["Catedral do Eclipse", "o estômago de um deus"],
}

# ------------------------------------------------------------------ diálogos
# Cada fala: [quem, texto]. "quem" escolhe nome e retrato.
const FALAS := {
	"maren_intro": [
		["maren", "Não abra os olhos tão depressa. A primeira coisa que um fragmento vê costuma ser a última coisa que ele quer lembrar."],
		["maren", "Sou Maren. Cuido deste altar desde que a vila tinha nome. Arranquei meus olhos para não ver o que fizeram com ela."],
		["maren", "Você é um pedaço do último Orbe. Caliban não terminou a refeição — e é por isso que você respira."],
		["maren", "Ouça bem: você não pode morrer como nós. Quando cair, voltará a um altar aceso. Mas a Essência que carregava ficará onde você caiu. Volte para buscá-la... se tiver coragem."],
		["maren", "Leve estes Frascos Rubros. São feitos do sangue dos Orbes. Não me pergunte como os conseguimos."],
		["maren", "Descanse nos altares para guardar seu caminho. Mas saiba: tudo o que você matou também volta a andar. A morte aqui não é um fim. É um hábito."],
	],
	"maren_1": [
		["maren", "O Bosque fica a leste. Antes tinha passarinhos. Agora tem cordas."],
		["maren", "Algo apodrece no coração do bosque. Uma mãe que perdeu tantos filhos que começou a fazer outros com a própria carne."],
	],
	"maren_2": [
		["maren", "Você matou a Mãe Podre. Eu senti a vila respirar."],
		["maren", "As minas guardam o Guardião. Ele jurou proteger os mineiros... e cumpre o juramento até hoje. Não deixa ninguém sair."],
	],
	"maren_3": [
		["maren", "Só falta a Catedral. Só falta ele."],
		["maren", "Se encontrar meu irmão lá dentro... diga que eu ainda acendo o altar todas as noites. Ele vai entender o que isso significa."],
	],
	"maren_fim": [
		["maren", "Está feito. Eu senti quando ele parou de gritar dentro do Eclipse."],
		["maren", "Obrigada, fragmento. Seja o que você escolheu ser... ninguém vai te enforcar por isso."],
	],
	"doran_intro": [
		["doran", "Mais um que acorda no altar. O último durou três dias. Era um mago — achava que magia resolvia fome."],
		["doran", "Sou Doran. Era ferreiro. Agora sou o homem que sobrou."],
		["doran", "A Igreja levou minha mulher e meu filho para a forca porque eles guardaram uma vela acesa. Uma vela."],
		["doran", "Quer sobreviver? Junte madeira, pedra, ferro. Aperte E perto das árvores e das rochas. Traga o material e faça o que precisar na forja — abra o menu com TAB."],
		["doran", "Os guerreiros quebram as coisas na pancada. Os magos arrancam a alma delas. Os dois jeitos sujam as mãos."],
	],
	"doran_1": [
		["doran", "Ferro bom só nas Minas. Mas lá embaixo tem coisa que não morre direito."],
		["doran", "Se precisar de alguma coisa que eu ainda tenho, está na aba de Mercador. Pago em Essência. Não pergunte o que eu faço com ela."],
	],
	"doran_2": [
		["doran", "Você voltou das Minas. Viu os mineiros? Eles cavaram atrás da luz que caiu. Acharam."],
		["doran", "Quando chegar na Catedral... a forca da praça foi ideia dele. Do Bispo. Faça doer."],
	],
	"chefe_mae": [
		["mae", "Meus filhos... estão com fome. Você tem cheiro de luz."],
		["mae", "Fique. Fique para sempre. Seja meu."],
	],
	"chefe_guardiao": [
		["guardiao", "JURAMENTO... MANTIDO. NINGUÉM... SAI."],
		["guardiao", "OS MINEIROS... ESTÃO SEGUROS. ESTÃO... TODOS... AQUI."],
	],
	"chefe_bispo": [
		["bispo", "Ah. O fragmento. Eu me perguntava qual pedaço de deus teria a ousadia de andar sozinho."],
		["bispo", "Você me chama de monstro. Eu acabei com a fome de deuses que nunca nos pediram nada e nunca nos deram nada além de luz."],
		["bispo", "A fé era um banquete desperdiçado. Eu apenas... a tornei eficiente."],
		["bispo", "Venha. Deixe-me terminar a refeição."],
	],
	"bispo_morre": [
		["bispo", "...Maren? Ela ainda acende o altar?"],
		["bispo", "Então... ela nunca me perdoou. Ótimo. Alguém precisava não perdoar."],
	],
	"escolha_final": [
		["narrador", "O Eclipse pulsa na sua frente. Todos os deuses que Caliban devorou estão ali dentro, gritando sem boca."],
		["narrador", "Você pode devorá-lo e se tornar o novo Eclipse — imortal, faminto, inquestionável."],
		["narrador", "Ou pode se partir e devolver cada brasa ao céu. Você deixaria de existir."],
	],
}

const PERSONAGENS := {
	"maren": {"nome": "Irmã Maren", "retrato": "res://historia/arte/maren.png", "tam": Vector2i(64, 64), "cor": Color(0.85, 0.82, 0.9)},
	"doran": {"nome": "Doran, o Ferreiro", "retrato": "res://historia/arte/doran.png", "tam": Vector2i(64, 64), "cor": Color(0.95, 0.7, 0.5)},
	"mae": {"nome": "A Mãe Podre", "retrato": "res://inimigos/mae_podre/andar_baixo.png", "tam": Vector2i(64, 64), "cor": Color(0.75, 0.8, 0.45)},
	"guardiao": {"nome": "O Guardião Juramentado", "retrato": "res://inimigos/guardiao/andar_baixo.png", "tam": Vector2i(64, 64), "cor": Color(1.0, 0.4, 0.35)},
	"bispo": {"nome": "Bispo Caliban, o Eclipsado", "retrato": "res://inimigos/bispo/andar_baixo.png", "tam": Vector2i(96, 96), "cor": Color(1.0, 0.8, 0.4)},
	"narrador": {"nome": "", "retrato": "", "tam": Vector2i.ZERO, "cor": Color(0.9, 0.86, 0.8)},
}

# ------------------------------------------------------------------ notas espalhadas pelo mundo
const NOTAS := {
	"nota_forca": ["Édito da Igreja do Eclipse", "Fica proibido manter chama acesa após o toque do sino. A luz pertence ao Bispo. Quem a guardar para si, por roubo será julgado. — Pela graça de Caliban."],
	"nota_crianca": ["Bilhete dobrado, letra de criança", "Mãe, eu escondi a vela debaixo do assoalho como você pediu. Ninguém viu. Quando vocês voltarem da praça a gente acende ela de novo, tá?"],
	"nota_casca": ["Inscrição numa casca vazia", "Morri doze vezes no bosque. Na décima terceira, não lembrava mais o nome da minha mãe. Na décima quarta, parei de voltar ao altar."],
	"nota_bosque": ["Diário de um penitente", "Ela canta para as cordas à noite. Diz que os enforcados são filhos dela. Eu acho que ela tem razão: é a única que ainda chora por eles."],
	"nota_minas": ["Última página do capataz", "Achamos o Orbe no fundo do veio. Brilhava como um coração. O Guardião bloqueou a saída para nos proteger da Igreja. Faz duas semanas. A comida acabou. O Orbe continua brilhando."],
	"nota_minas2": ["Rabiscado na parede", "ELE NÃO DEIXA NINGUÉM SAIR ELE NÃO DEIXA NINGUÉM SAIR ELE NÃO DEIXA"],
	"nota_catedral": ["Carta de Maren ao irmão", "Cal, eu trouxe o primeiro Orbe para você porque você disse que ia curar a fome. Eu vi o que você fez com ele. Hoje arranquei meus olhos. Não quero ver mais nada que você criar."],
	"nota_catedral2": ["Sermão do Eclipse, fragmento", "Não temam a escuridão, filhos. A escuridão é apenas a luz depois de digerida."],
}


static func falas(chave: String) -> Array:
	return FALAS.get(chave, [])
