# Orb of Fury: atualização 5

## Forma sombria: a POSSESSÃO
- O Orb continua vermelho, mas os olhos ficam negros com o centro amarelo brilhando, como no desenho de
  referência, e ele ganha um contorno roxo pulsando, uma aura e uma luz roxa. Não tem a segunda mão.
- **Como usar:** a barra de **FÚRIA** (embaixo do fôlego) enche quando você bate e quando apanha. Com ela cheia,
  aperte **Q**.
- **Efeitos:** +50% de dano, menos dano recebido, roubo de vida e mais velocidade por ~10 segundos.
- **Momento da história:** na primeira vez que o Orb quase morre lutando contra um grande inimigo, o Eclipse dentro
  dele desperta e o possui à força. A partir daí, a Possessão fica aprendida.
- A tela inicial agora mostra o Orb nessa forma.

## Monstros humanoides
- O Zumbi, o Esqueleto e a Criatura Sombria agora têm corpo humano: cabeça, tronco, braços e pernas,
  andando nas 4 direções e atacando virados para você. Os chefes Ossian e A Fome Sem Rosto também.
- Detalhes:
  - Zumbi: roupa rasgada, costelas e sangue seco;
  - Esqueleto: costelas, elmo amassado, escudo e espada enferrujada;
  - Criatura Sombria: alta, com garras longas e três olhos roxos;
  - Ossian: coroa, capa real e espadão;
  - A Fome Sem Rosto: uma bocarra no peito.

## Mapa maior e cheio de coisas para fazer
O mundo ficou 50% mais alto, com estrada de terra, mais inimigos, mais recursos, flores, arbustos e pedras.
Também tem baús escondidos: 3 por região.
- **Vila de Cinzas:**
  - mercado com a comerciante **Ysolde**;
  - mesa de alquimia, bancada, poço e lampiões;
  - a **forja** do Doran;
  - a **Pedreira** (pedra e ferro);
  - cemitério.
- **Bosque:**
  - **acampamento dos lenhadores**, com tendas, fogueira, o comerciante **Andarilho**, bancada e alquimia;
  - um campo de ervas e cogumelos.
- **Minas:**
  - **acampamento mineiro**, com o comerciante **Gaspar**, forja e bancada;
  - o **Veio Profundo**, cheio de cristal e ferro.
- **Catedral:** o comerciante **Penitente**, que vende as peças mais raras, e o cemitério dos fiéis.

**Craft nas bancadas:** no Modo História, só dá para criar itens perto de uma bancada (aperte E nela).
- **Forja:** armas e armaduras.
- **Mesa de Alquimia:** frascos, cintos e anéis.
- **Bancada de Trabalho:** ferramentas e couro.
- O guerreiro e o mago fazem peças diferentes.

**Comerciantes:**
- Vendem materiais, recargas de frasco, Fragmentos de Frasco e peças de equipamento.
- Algumas mercadorias têm estoque limitado.
- A loja mostra a comparação com a peça que você está usando.

## Árvore de habilidades (estilo God of War Ragnarök)
- Cada classe tem **3 árvores em abas**:
  - Guerreiro: Lâmina, Guarda e Fúria;
  - Mago: Fogo, Gelo e Arcano, e Fúria.
- Os nós são ligados por linhas e só abrem depois do anterior. Alguns pedem um **nível mínimo**.
- Cada nó tem até **3 graus de Maestria**.
- Há um painel lateral com descrição, requisitos e custo.

## Equipamento (estilo God of War + Dark Souls)
- **Espaços:** Arma, Peitoral, Braçadeiras, Cinturão, Amuleto e 2 Anéis.
- **Raridades:** Comum, Raro, Épico e Lendário.
- **Atributos de combate** (como no God of War): Força, Rúnico, Defesa, Vitalidade, Sorte e Recarga.
  Passar o mouse numa peça mostra a comparação (+ verde / − vermelho).
- **Atributos de alma** (como no Dark Souls): Vigor, Fôlego, Força, Arcano e Sorte.
  - Sobem no **altar** com Essência: escolha **Fortalecer a alma**.
  - Cada nível custa mais que o anterior.
- **De onde vêm as peças:** baús, chefes, comerciantes e bancadas.
  - As relíquias das masmorras viraram amuletos lendários: Coroa de Ossian e Emblema da Fúria.
- Saves antigos são convertidos: a couraça, o manto, o amuleto e as botas viram peças.

## Controles novos
| Tecla | Ação |
|---|---|
| Q | Possessão (com a barra de Fúria cheia) |
| E | Também usa bancadas, fala com comerciantes e abre baús |
| TAB | Menu: Habilidades, Equipamento, Forja e Craft, Bestiário, Controles |

## Para quem mexe no código
- **Arte:**
  - `_ferramentas_arte/humanos.py`: monstros e NPCs humanoides;
  - `furia_jogador.py`: forma de Possessão;
  - `mundo_v5.py`: bancadas, barracas e estrada;
  - `icones_v5.py`: ícones das peças e da Fúria.
- **Sistemas:**
  - `jogo/equipamento.gd`: peças, atributos e Fortalecer;
  - `jogo/habilidades.gd`: árvore com graus;
  - `jogo/receitas.gd`: craft por bancada.
- **Telas:**
  - `UI/arvore_ui.gd`: árvore de habilidades;
  - `UI/equipamento_ui.gd`: equipamento;
  - `UI/comerciante.gd`: comerciantes;
  - `UI/fortalecer.gd`: Fortalecer a alma.

---

# Orb of Fury: O Último Fragmento (atualização 4)

O jogo agora se chama **Orb of Fury** e aparece com esse nome na janela e na tela inicial.
O nome interno do projeto Godot continua "Orb Knight" para os saves antigos não se perderem.

## Novidades
### Tela inicial nova (atmosfera de God of War e Dark Souls)
- O Orb aparece numa versão sombria: corpo negro com rachaduras roxas, olhos amarelos furiosos, capa
  esfarrapada e uma espada larga envolta em energia roxa, com faíscas.
- O cenário tem um eclipse pulsando, uma estátua colossal ajoelhada, uma catedral em ruínas, espadas
  cravadas no campo de batalha, tempestade com relâmpagos, cinzas caindo e brasas subindo.
- Como em Dark Souls, primeiro aparece "Pressione qualquer tecla" e depois o menu.
- As camadas se movem levemente com o mouse (parallax).

### Câmera do Modo Defesa
A câmera agora tem um script próprio (`personagem/camera_jogo.gd`):
- sempre volta a ser a câmera ativa;
- nunca se solta do jogador;
- se ficar longe dele por qualquer motivo, se reposiciona na hora;
- adianta um pouco na direção em que você anda;
- treme nos impactos sem brigar com outros efeitos.

### Dificuldade maior
- Todos os inimigos têm +25% de vida, +30% de dano, +10% de velocidade, enxergam 35% mais longe e
  atacam 20% mais rápido.
- Quando um inimigo te vê ou apanha, avisa os vizinhos e eles vêm juntos.
- Depois de 3 golpes seguidos, o inimigo fica "firme" por um instante e não é mais interrompido.
  Não dá para travar ninguém só apertando ataque.
- O Modo Defesa tem mais inimigos por onda e elites mais cedo.
- Os chefes atacam com mais frequência.

### Três inimigos novos
| Inimigo | Como luta |
|---|---|
| **Zumbi** | Lento, mas corre quando a sua vida está abaixo da metade. A mordida causa sangramento e lentidão. Às vezes se levanta de novo depois de "morrer". |
| **Esqueleto** | Brilha em vermelho antes de atacar, avança com um corte e recua. Bloqueia 40% dos golpes com o escudo. |
| **Criatura Sombria** | Quase invisível de longe. Se teletransporta para as suas costas e ataca com garras que roubam vida. Role assim que ela sumir. |

Eles aparecem no Modo Defesa (zumbi a partir da onda 2, esqueleto da 4, criatura sombria da 6), nas
regiões do Modo História e nas masmorras.

### Masmorras
No Modo História há duas entradas no mapa:
- **Catacumbas de Vael**, no sul da Vila de Cinzas. O chefe é **Ossian, o Rei Sem Carne**: corte em
  arco, lanças de osso em linha, chama esqueletos e gira com o espadão. A recompensa é a
  **Coroa de Ossian** (+40 de vida e 5% menos dano recebido).
- **O Poço Sem Fundo**, no norte das Minas. A chefe é **A Fome Sem Rosto**: mergulha na sombra e
  surge embaixo de você, solta anéis de tentáculos, chama criaturas sombrias e apaga a luz. A
  recompensa é a **Lâmina da Fúria** (+3 de dano, roubo de vida e golpes com energia roxa).

Cada masmorra tem estes tipos de sala:
- **combate**: grupos de inimigos;
- **desafio**: as grades fecham e vêm 2 hordas, e vencer dá um baú especial com um Frasco a mais;
- **armadilha**: espinhos que sobem em ritmo, com um baú no fundo;
- **tesouro**: um baú guardado por inimigos;
- **chefe**: as grades fecham até a luta acabar.

O mapa das masmorras é sempre o mesmo. Baús abertos e chefes vencidos ficam salvos.
Se você morrer lá dentro, a Essência fica na entrada da masmorra, do lado de fora.

**Masmorra Infinita** (novo modo na tela inicial):
- Cada andar é gerado de novo e fica mais difícil.
- O chefe se alterna entre Ossian e a Fome Sem Rosto.
- O portal do chefe leva ao próximo andar e devolve 1 Frasco.
- Até onde você consegue descer?

## Controles
| Tecla | Ação |
|---|---|
| WASD / setas | Andar |
| Clique esquerdo / ENTER / J | Atacar |
| Clique direito / R / K | Especial |
| SHIFT / L | Rolar (invencível por um instante) |
| E | Interagir: descer na masmorra, abrir baú, falar, minerar |
| F | Frasco Rubro |
| TAB / I | Menu |

## Para quem mexe no código
- A arte nova é gerada por dois scripts em `_ferramentas_arte/`:
  - `fury_arte.py`: inimigos, chefes e tiles das masmorras;
  - `fury_titulo.py`: tela inicial.
- As masmorras ficam em `masmorra/masmorra.gd` (gerador de salas + TileMapLayer com colisão).
- Os inimigos novos ficam em `Inimigo.NOVOS`, e os padrões dos chefes em `historia/chefe.gd`.
- A dificuldade é ajustada em `Inimigo.DIFICULDADE`.

## Atualização 6 — menu novo

- Menu (TAB) redesenhado: moldura dourada, abas grandes com ícones, recursos com ícones no topo e barra de dicas embaixo.
- Árvore de habilidades: ficha da habilidade com prévia animada do golpe, tipo (ativa/passiva/muda movimento), Maestria, efeito "agora → próximo nível" e as seções O que faz / No combate / Como usar.
- Equipamento: painéis organizados, barras de atributo, comparação verde/vermelho ao passar o mouse.
- Novo arquivo UI/estilo.gd centraliza cores e caixas do visual.

## Atualização 7 — controles de celular

- Novo UI/controles_toque.gd: analógico flutuante (esquerda) e botões ATACAR, ESPECIAL, ROLAR, CURA, FÚRIA, USAR e ONDA (só no modo Defesa).
- Só aparecem em celular/tablet (Android, iOS ou navegador de celular). No PC ficam escondidos.
- Para testar no PC: rode o jogo com o argumento `-- --toque` (Projeto > Configurações > Executar > argumentos, ou `godot -- --toque`).
- Os botões disparam as mesmas ações do teclado; somem durante diálogos, menus e lojas.
- A tela gira só na horizontal no celular (project.godot: orientação paisagem com sensor).
- A aba Controles do menu mostra a explicação dos botões de toque quando está no celular.
