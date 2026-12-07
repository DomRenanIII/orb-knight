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
