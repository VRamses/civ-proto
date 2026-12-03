# Arrasto com o botão do meio

Rodada 19. Pedido do autor: "Gostaria de poder me mover pelo mapa ao pressionar e arrastar o
botão do meio (a roda de rolagem) do mouse."

## O que mudou

`scripts/main.gd` ganhou um gesto de pan próprio, independente do arrasto de esquerda da fase 17.

| peça | arquivo:linha | o que faz |
|---|---|---|
| `_meio_armado` e `_meio_ultimo` | `scripts/main.gd:86-87` | estado do gesto: se o meio está apertado e onde o ponteiro estava no último passo |
| roteamento do movimento | `scripts/main.gd:1809-1815` | o meio tem prioridade; com os dois botões apertados, quem anda é o pan puro |
| `_apertar_o_meio` | `scripts/main.gd:1880` | arma o gesto e troca o cursor para mão |
| `_soltar_o_meio` | `scripts/main.gd:1888` | desarma e devolve a seta, menos quando o esquerdo ainda está arrastando |
| `_arrastar_com_o_meio` | `scripts/main.gd:1899` | anda desde o primeiro pixel; cancela se um menu aparecer ou se o botão sumir do `button_mask` |
| `_cancelar_gestos_da_camera` | `scripts/main.gd:1916` | cancela os dois arrastos quando o mapa é trocado de baixo do ponteiro |
| aperto e soltar no `_unhandled_input` | `scripts/main.gd:2121-2128` | o meio entra na cadeia que já tratava esquerdo, direito e roda |

## Por que estado próprio, e não o arrasto do esquerdo

O arrasto do esquerdo carrega um contrato de clique: abaixo de `LIMIAR_DE_ARRASTO` (6 px,
`scripts/main.gd:60`) o soltar é clique e seleciona; acima dele o clique é cancelado e a linha
da rota é apagada. Esse contrato não cabe no botão do meio, que não tem clique nenhum para
preservar. Então o meio tem estado próprio e não encosta em `_arrasto_armado`, `_arrastando`,
`_arrasto_origem` nem `_arrasto_ultimo`.

| comportamento | esquerdo | meio |
|---|---|---|
| limiar para começar a andar | 6 px | 0 px (medido: 2 px já andam 0,0367 no alvo da câmera) |
| soltar curto seleciona | sim | não |
| apaga a linha da rota ao começar | sim | não |
| abre painel de cidade ao soltar sobre cidade | sim | não |

O resto é o mesmo caminho: `_pan_pelo_arrasto` (`scripts/main.gd:1927`) converte os dois pixels
em ponto do plano do chão e move `rig.target` com o mesmo limite de mapa que o teclado e o zoom
usam. Nada de inclinação, giro ou zoom muda: a câmera continua fixa em -52 graus.

## Provas

Nove provas novas no autoteste de cena, dentro de `_autotest_linha_e_arrasto`, em
`scripts/main.gd:5878-5904`. Elas apertam, arrastam e soltam o meio com evento de verdade na
fila de entrada do Godot (`Input.parse_input_event`), no mesmo molde das provas do esquerdo, e
conferem: o aperto do meio não arma o clique do esquerdo; 2 px já andam; o alvo anda no sentido
do arrasto; inclinação, giro e zoom não mudam; o cursor vira mão e volta a seta; a unidade
selecionada continua selecionada; a linha da rota não é apagada; a assinatura da partida não
muda.

Resultado: `log provas_ok=523 falhas=0` e `AUTOTEST OK`, contra 514 provas do autoteste antes
desta rodada.

## Limites

- A dica da barra do topo (`scripts/hud.gd:1004`) só lista teclas e não foi mexida: as duas
  linhas dela têm prova geométrica de largura, e um gesto de mouse a mais ali arrisca quebrar
  a linha. Quem anuncia o gesto é o `README.md` e `docs/estudio/03-ux.md`. Na tela, o gesto é
  descoberto por tentativa.
- A borda da tela como atalho de pan continua sem código.
- `docs/estudio/13-auditoria-entrada.md` é uma auditoria datada de uma versão antiga de
  `main.gd` (1435 linhas) e não ganhou este caminho de entrada.
- O botão do meio apertado sobre um painel da HUD não chega ao mapa, porque o painel consome o
  evento (`MOUSE_FILTER_STOP`): arrastar por cima de um painel aberto não anda.
- Não há prova de preferência do usuário: ninguém de fora jogou ainda, então não se sabe se o
  botão do meio é descoberto sem dica na tela.
