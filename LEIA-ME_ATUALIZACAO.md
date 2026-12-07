# Orb Knight: O Último Fragmento (atualização 3)

O jogo agora tem dois modos, escolhidos na tela inicial:
- **Modo História**: um soulslike top-down com mineração e craft. É o modo principal.
- **Modo Defesa**: as ondas de antes, agora com muralhas no estilo Clash of Clans.

## Controles
| Tecla | Ação |
|---|---|
| WASD / setas | Andar |
| Clique esquerdo / ENTER / J | Atacar (gasta fôlego) |
| Clique direito / R / K | Especial |
| SHIFT / L | Rolar com invencibilidade (gasta fôlego). Com a habilidade aprendida, o Mago se teletransporta |
| E | Interagir: falar, ler, acender ou descansar no altar, minerar (o Mago segura o E para canalizar) |
| F | Frasco Rubro (cura) |
| TAB / I | Menu: Habilidades, Forja/Grimório, Loja, Bestiário e Controles |
| 1 a 9, ESPAÇO | Só no Modo Defesa: construir e começar a onda |

## Modo História: "O Último Fragmento"
Vael-Mora era iluminada pelos Orbes, deuses de luz. O Bispo Caliban aprendeu a devorá-los, e o reino apodreceu.
Você é um fragmento do último Orbe e acorda num altar de brasa.

- **Quatro regiões em sequência**: Vila de Cinzas, Bosque dos Enforcados, Minas que Choram e Catedral do Eclipse.
  Cada região tem chão, luz, partículas e inimigos próprios.
- **Personagens**: a Irmã Maren (a freira cega do altar, irmã do Bispo) e Doran, o ferreiro. As falas deles mudam conforme você avança.
- **Oito notas de lore** espalhadas pelo mapa contam o que aconteceu.
- **Três chefes com padrões de ataque**:
  - A Mãe Podre: pula e esmaga, deixa você lento e pare filhotes.
  - O Guardião Juramentado: esmaga em área, faz chover pedras com aviso no chão e investe.
  - Bispo Caliban: lança anéis de maldição, invoca espectros e dispara o raio do Eclipse. Na fase 2 se teletransporta.
  Os chefes ficam mais rápidos abaixo de 50% de vida. Uma névoa tranca a próxima região até você vencer o chefe.
- **Dois finais**, decididos por uma escolha depois do último chefe.
- **Regras soulslike**:
  - Descansar num altar salva o jogo, cura, enche os frascos e faz os inimigos voltarem.
  - Ao morrer, a Essência fica no chão. Se você morrer de novo antes de pegá-la, ela se perde.
  - Cada chefe derrotado dá um Frasco Rubro a mais.
- **Mineração e craft**: aperte E perto de árvores, rochas, ferro, cristal e ervas.
  - O Guerreiro bate e rende mais madeira, pedra e ferro.
  - O Mago canaliza um feixe e rende mais cristal e erva.
  - No menu, a **Forja de Doran** (Guerreiro) e o **Grimório** (Mago) fazem armas, armaduras, ferramentas e frascos.

## Modo Defesa (estilo Clash of Clans)
- O mapa é dividido em uma grade. Para construir muralhas, **arraste**: elas se ligam sozinhas.
  Colocar pedra em cima de uma paliçada melhora a muralha.
- Os inimigos calculam o caminho mais curto até o castelo e só quebram muros quando dar a volta sai mais caro.
  O **Sapador** (a partir da onda 3) explode muros com dano 40x.
- As construções custam ouro e recursos (madeira, pedra, ferro, cristal, erva). Você coleta esses recursos minerando
  o mapa, e cada onda também dá alguns.

## Desempenho
- O menu só se atualiza quando está aberto. Antes ele se reconstruía a cada moeda e era a causa principal dos travamentos.
- O chão tem no máximo 40 moedas. Quando passa disso, o ouro vai direto para a bolsa.
- No máximo 30 números de dano aparecem na tela ao mesmo tempo.
- No Modo História, os inimigos longe da câmera ficam parados.

## Visual
- A paleta foi revista: cores mais fortes e mais adultas. Um filtro de pós-processo aumenta saturação e contraste
  e adiciona vinheta e grão.
- A tela inicial foi inspirada em Kingdom Two Crowns:
  - camadas que deslizam;
  - lua carmesim pulsando;
  - rio que reflete a paisagem com ondulação (um shader espelha a própria tela);
  - os dois Orbs ao redor de uma fogueira.
- As cinemáticas têm quadros em pixel art com zoom lento, brasas e texto aparecendo letra por letra.

O save fica em `user://orb_knight_historia.json`.
Os backups das versões anteriores estão em `_backup_antes_claude/`.
