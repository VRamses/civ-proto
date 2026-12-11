# 64 - Tela larga e cartão adaptativo

> **Decidido, construído e medido em 11/12/2026.** Repositório `VRamses/civ-proto`, branch
> `main`, motor Godot `4.7.2.stable.official.ed1daf0bf`. As mudanças estão na árvore de
> trabalho, sem commit.
>
> **O que esta rodada entrega.** A altura necessária do HUD desce de 840 para 780 px, e o teto do
> fator de escala deixa de prender a interface em tela larga; o cartão de tecnologia encolhe com
> o quadro lógico e o grafo ganha rolagem vertical; a coluna de avisos deixa de ter x fixo e
> passa a ser ancorada pela borda direita; e as duas suítes de HUD ganham as provas disso.
>
> **Como foi medido.** Leitura estática de `scripts/ui/escala.gd`, `scripts/hud.gd`,
> `scripts/ui/fluxo_pesquisa.gd` e `tools/`, mais medição de pixel nas capturas que já estavam
> em `capturas/` e `build/`. A bateria de suítes foi rodada pelo lead na mesma data. Tela cheia
> não foi medida nesta rodada: a seção 7 diz exatamente o que falta.

## 1. O teto que prendia a interface em 1,0714

`aplicar_fator()` (`scripts/ui/escala.gd`) recebe do rig o fator que o mundo pediu, aplica a
diferença entre o 2D do motor e o 3D desenhado na resolução real, e corta o resultado no teto:

```
teto = (altura da janela / escala do motor) / ALTURA_NECESSARIA
```

O numerador é a altura lógica sem fator nenhum: 900 em toda janela de 16:9 ou mais larga, porque
nelas o motor escala pela altura, e 955 em 2410x1439. Com `ALTURA_NECESSARIA` em 840, o
teto era **900/840 = 1,0714**, e o rig pedia **1,1395** em 3166x1323 e em 3440x1440 de tela
cheia: o fator era preso e a interface crescia 6% menos que o mundo. A relação hexe/barra saía
em **1,787** no lugar dos 1,68 da base, número que `tools/medir_escala.gd` registrou no próprio
cabeçalho desde a rodada anterior.

| Resolução | Altura sem fator | Teto 840 | Teto 780 | Pedido | Antes | Agora |
|---|---|---|---|---|---|---|
| 1600x900 | 900 | 1,0714 | 1,1538 | 1,0 | 1,0 | 1,0 |
| 2560x1440 | 900 | 1,0714 | 1,1538 | 1,0 | 1,0 | 1,0 |
| 3840x2160 | 900 | 1,0714 | 1,1538 | 1,0 | 1,0 | 1,0 |
| 3166x1323 | 900 | 1,0714 | 1,1538 | 1,1395 | 1,0714 | 1,1395 |
| 3440x1440 tela cheia | 900 | 1,0714 | 1,1538 | 1,1395 | 1,0714 | 1,1395 |
| 2410x1439 | 955 | 1,1369 | 1,2244 | 1,0341 | 1,0341 | 1,0341 |

Nas 16:9 o fator já era 1,0 porque o rig não pede nada nelas, então o teto antigo nunca aparecia
ali. Em 2410x1439 o teto antigo já passava do pedido. O problema existia em duas resoluções: as
duas em que o mundo pede 1,1395 e o cartão de 840 segurava a interface em 1,0714.

## 2. Por que 780 e não outro número

O número sai de quem não encolhe: o painel da cidade. Ele começa em `CIDADE_Y` 72 e mede
`CIDADE_ALTURA` 700, então termina em **772**. Somando 8 px de folga para a borda de baixo,
`ALTURA_NECESSARIA` fica em **780**, e o teto vira **900/780 = 1,1538**, que passa dos 1,1395
que o mundo pede. Com isso o fator deixa de ser cortado nas duas resoluções e a relação
hexe/barra volta para 1,68.

Há três razões para 780, e não 772 nem 800:

1. **O cartão de tecnologia não decide mais o teto.** Ele encolhe com o quadro lógico
   (`altura_do_cartao_tec()`, seção 3), então o painel mais alto do HUD passou a ser o da cidade.
   Foi essa troca que derrubou o número: 840 era a altura de um cartão de borda fixa.
2. **Com 8 px de folga o painel da cidade nunca encosta na borda.** Sem folga, um arredondamento
   de meio pixel a mais de um lado tira a borda do painel da tela.
3. **780 preserva a base pixel a pixel.** As medidas derivadas são `altura - 80` e `altura - 58`,
   e em 780 elas devolvem exatamente `TEC_DIVISOR_Y` 700 e `TEC_RODAPE_Y` 722, as duas linhas da
   base 1600x900. Em qualquer outro teto o painel de 1600x900 se mexeria sem necessidade.

## 3. O cartão de tecnologia adaptativo

A altura do cartão deixou de ser const e virou conta, em `scripts/hud.gd`:

```
altura do cartão = min(TEC_ALTURA 780, altura lógica - TEC_Y 60 - margem 16)
divisor do corpo = altura - 80
rodapé           = altura - 58
faixa do grafo   = divisor - TEC_ERA_Y 88
```

Em quadro lógico de 789,8 (3166x1323 e 3440x1440 com fator 1,1395) o cartão fica em
**713,8**, o divisor em **633,8**, o rodapé em **655,8** e a faixa em **545,8**. O pé do cartão
em 60 + 713,8 = 773,8 nunca passa dos 789,8 do quadro, e sobram os mesmos 16 px de margem.

| Medida | 1600x900 | 3440x1440 tela cheia |
|---|---|---|
| Quadro lógico | 1600x900 | 1887x790 |
| Altura do cartão | 780 | 713,8 |
| Divisor do corpo | 700 | 633,8 |
| Rodapé dos botões | 722 | 655,8 |
| Faixa do grafo | 612 | 545,8 |
| Página do eixo vertical | 602 | 535,8 |

**A rolagem vertical entrou em cena.** A era mais alta tem 6 nós e mede 598 px
(20 de cabeçalho + 6 x 88 + 5 x 10). Na faixa de 612 da base isso cabe e não há o que rolar. Na
faixa de 545,8 de tela larga não cabe: descontando os 10 px da barra horizontal, a página do
eixo vertical fica em **535,8** e sobram **62,2** px de rolagem, exatamente a linha 5 do grafo,
que ocupa y 510 a 598. Por isso `vertical_scroll_mode` passou de `SCROLL_MODE_DISABLED` para
`SCROLL_MODE_AUTO`, e a barra vertical, de 10 px de largura, é pintada com os mesmos tokens da
horizontal (`_estilizar_a_rolagem_da_tecnologia`). Sem ela a última linha da árvore ficaria
inalcançável em tela larga.

**Quem reajusta.** `ajustar_a_tecnologia(altura)` reescreve o tamanho do cartão, do corpo e da
faixa, e a posição do divisor, dos dois botões do rodapé e das duas dicas de tecla, tudo a partir
de `_medidas_da_tecnologia()`. `mostrar_tecnologia()` chama `_reajustar_a_tecnologia()` antes de
desenhar o grafo, porque o grafo lê a altura da vista em `_medir()` e com a faixa velha a era
mais alta sairia fora da conta. A janela redimensionada entra por `_ao_mudar_a_tela()`, ligado
em `size_changed` do viewport.

## 4. A pilha de avisos pela borda direita

A coluna de avisos nasce encostada na borda direita, 16 px de margem, e passa a se deslocar para
a esquerda do painel da cidade quando ele abre. O x deixou de ser literal e virou função:

```
x_dos_avisos(largura, cidade_aberta) = largura - (16 + 360)                fechada
                                    = largura - (16 + 360 + 380 + 16)     aberta
```

Em 1600 dá **1224** fechada e **828** aberta. O recuo fechado é o mesmo de antes; o aberto é o
painel da cidade (380) mais 16 de vão mais os 16 de margem, o que garante que as duas peças nunca
se encostem.

**O defeito que a mudança corrigiu.** O x estava escrito em três lugares com três números
diferentes: 1224 na montagem, 1040 em `esconder_cidade()` e 628 em `mostrar_cidade()`. Os dois
últimos vinham de uma coluna de 544 px que não existe mais (1040 = 1600 - 544 - 16), e o
comentário do código registra o efeito: depois de abrir e fechar a cidade numa tela que não é
1600, a coluna voltava para um x que não era o da margem (em 1600, 184 px à esquerda do lugar).
Agora há uma conta só, recalculada nas três portas: montagem, `_posicionar_avisos()` ao abrir e
fechar a cidade, e `_ao_mudar_a_tela()` no redimensionamento.

Além do x, a âncora é a direita (`_ancorar_a_direita`, `anchor_left` e `anchor_right` em 1,0,
`offset_right = -16`): com a janela redimensionada e a coluna no canto, o motor a mantém no canto
sem precisar de conta nenhuma. O `position` só é escrito para o caso de a coluna estar deslocada
para a esquerda do painel.

## 5. A conta que fechou em 3440x1440

Na tela cheia do dono o fator pedido é 1,1395 sobre os 1,6 do motor, o que dá 1,8233 de escala
total do 2D. O quadro lógico sai de **1887x790**, contra os **2006x840** de antes:

| Medida | Antes (teto 840) | Agora (teto 780) |
|---|---|---|
| Fator aplicado | 1,0714 | 1,1395 |
| Quadro lógico | 2006x840 | 1887x790 |
| Relação hexe/barra | 1,787 | 1,68 |

**O botão de turno prova a escala na imagem.** O âmbar do botão mede 278 px na base (280 de
largura menos 1 px de borda de cada lado). Na captura antiga de tela cheia ele mede **476** px,
que são 1,714 vezes os 278, e 1,714 é 1,6 x 1,0714. Com o fator novo a conta prevê
1,6 x 1,1395 = 1,8233, ou **507** px. Esse número é previsão, não medição: a captura
`build/escala-3440x1440-tela-cheia.png` é anterior a esta rodada (seção 7).

**O que a ferramenta de medição passou a cobrar.** `tools/medir_escala.gd --medir-escala` mede a
janela de verdade e falha em quatro condições: o fator medido no quadro lógico não é o que o rig
mandou (tolerância 0,004); o fator passa da capacidade do painel mais alto
(`altura_antes / 772`, que dá 900/772 = 1,1658 nas telas de 900); algum cartão estoura a borda de
baixo (folga menor que -0,5); e a relação hexe/barra foge de 1,68 em mais de 5%. A capacidade usa
772 porque a ferramenta quer saber se algo estoura; `escala.gd` usa 780 porque quer 8 px de
folga. As duas contas convivem de propósito, e a diferença de 0,012 entre 1,1538 e 1,1658 é
exatamente essa folga.

A ferramenta também ganhou a comparação do botão de turno entre o motor e a imagem: a caixa que
o motor declara (`_btn_turno.get_global_rect()` com borda de 1 px descontada) contra a largura do
âmbar contada na captura, com tolerância de 3 px, e a coluna `altura_necessaria` com o painel
fixo mais alto de cada resolução. Ela varre 640x360, 1280x720, 1600x900, 1920x1080, 2560x1440,
3166x1323, 3840x2160 e 2410x1439, e no fim troca para tela cheia em 3440x1440, mede e volta para
a base conferindo que o passo do hexe e a contagem de hexes voltaram.

## 6. A história da prova da seta

A prova da seleção por teclado nasceu com uma exigência certa e um alvo errado: media o nó do
topo da última era, `no_7_0`, e cobrava rolagem vertical maior que zero. O nó do topo ocupa
**y 20 a 108** (`_y_da_linha(l) = 20 + 98 l`), e a página do eixo vertical é 535,8: ele já está
inteiro na vista com a rolagem em zero. O `ensure_control_visible` do `ScrollContainer` respondeu
zero porque zero era a resposta certa, e a prova acusou falha de quem mediu, não de quem rola.

O mesmo pedido de rolagem moveu o eixo horizontal para **816**, e essa conta fecha:
`_x_da_coluna(7) = 24 + 7 x 282 = 1998`, mais os 248 da coluna, borda direita em **2246**; a vista
útil é 1440 menos os 10 px da barra vertical, **1430**; 2246 - 1430 = 816. Os 816 medidos provam
duas coisas ao mesmo tempo: que o pedido de rolagem chegou ao motor e que o motor desconta a
barra do outro eixo antes de decidir.

**A comparação com a rodada 48.** O documento `53-eras-moderna-contemporanea-futuro.md` registrou
806 px na mesma seleção, medido quando o grafo ainda não tinha barra vertical: 2246 - 1440 = 806.
A diferença de 10 px entre 806 e 816 é a barra vertical que nasceu nesta rodada, não um erro de
medida.

**O alvo novo.** A prova passou a mirar `no_7_5`, a **linha 5** da última coluna, que ocupa y 510
a 598 e é o nó que combina as duas rolagens: horizontal de 816 e vertical de 62,2, porque o pé
dele coincide com o pé do conteúdo e a rolagem vertical necessária é a sobra inteira. A prova
exige as duas barras com valor maior que zero e o nó inteiro dentro da página nos quatro lados,
com folga mínima maior ou igual a -0,5 px, medida contra o `page` das duas barras. Se o motor
rolasse sem descontar a barra horizontal, o pé do nó ficaria 10 px escondido e a prova acusaria
folga -10,0.

Na bateria do lead, com essa prova, `tools/teste_pesquisa.gd` deu **212 provas e 0 falhas**, com
folga de **0,0 px**, 816 no eixo horizontal e 62,2 no vertical. Nenhuma linha de
`scripts/ui/fluxo_pesquisa.gd` mudou: o código já rolava nos dois eixos e já chamava
`ensure_control_visible` no botão do nó escolhido. O conserto foi só no que a prova mirava.

## 7. O que as provas medem e o que elas não provam

`tools/teste_pesquisa.gd` tem agora 212 provas, 19 delas no bloco da faixa curta: a altura do
cartão de 713,8, as três medidas derivadas (633,8, 655,8 e 545,8), o conteúdo de 598, a página
de 535,8, a sobra de 62,2, a barra vertical em modo automático, o pé do cartão dentro do quadro,
a última era alcançável depois de rolar até o fim, a seleção pela seta nos dois eixos com o nó
inteiro na vista e a volta do cartão para 780. `tools/teste_acessibilidade.gd` tem 734 provas, 21
delas da coluna de avisos: as âncoras 1 por 1, o x em 1224 e em 828 calculado pela largura, a
borda direita a 16 px da margem, os dois recuos (376 e 772) em quatro larguras, o vaivém real de
`mostrar_cidade()` e `esconder_cidade()`, e o vão de 16 px até o painel da cidade.

**O que a prova da seta não prova:**

- **A roda do mouse no eixo vertical.** A prova de roda que existe empurra `WHEEL_DOWN` com o
  ponteiro sobre o grafo e confere `scroll_horizontal`: ela mede o eixo horizontal. O
  `_gui_input` do grafo repassa a roda ao `ScrollContainer` por código lido, não por medição.
- **O arrasto da barra.** Nenhuma prova segura o polegar e arrasta: elas comparam `max_value`,
  `page` e `value`, que são os números, não o gesto.
- **A tecla de verdade.** A prova chama `_selecionar()` direto. O caminho `_gui_input` ->
  `_passar_para()` -> `_selecionar()` foi lido no código, e o foco real com `grab_focus` não foi
  exercitado nesta rodada.
- **O desenho da barra vertical.** Os 10 px de largura e as cores saem de
  `_estilizar_a_rolagem_da_tecnologia()`, não de pixel contado na captura. O contraste de 3,31:1
  foi medido na barra horizontal, que usa a mesma função de pintura.
- **A aparência do cartão curto.** Não existe captura de tela do cartão de 713,8. O que só a
  imagem mostraria: o rodapé em 655,8 com os dois botões e a dica de teclas sem encostar na barra
  horizontal, o divisor em 633,8, e o grafo com cinco linhas inteiras e o começo da sexta.
  Não conferido.

**O que ainda não foi medido em tela cheia.** Tudo o que a seção 5 chama de conta: os 507 px do
âmbar, o quadro lógico de 1887x790, a relação 1,68 e a folga do painel da cidade em 1440 de
altura. A última captura de tela cheia é anterior ao conserto e mostra 476 px e fator 1,0714.
Falta rodar `tools/medir_escala.gd --medir-escala` numa janela de verdade, com a tela cheia que a
própria ferramenta troca, e recapturar a imagem.

**Uma hipótese registrada.** A página de 535,8 assume que o `ScrollContainer` desconta os 10 px
da barra horizontal ao calcular a vista útil do eixo vertical. O valor saiu 62,2 dentro da
tolerância de 1,5 px da prova, e a conta do horizontal (816 contra 806) mostra que o motor
desconta a barra do outro eixo. Se algum dia o motor mudar de convenção, a prova acusa folga
-10,0 e o remendo é uma linha em `_trazer_para_a_vista()` somando a sobra ao `scroll_vertical`.

## 8. O que fica em aberto

- **`scripts/main.gd` não precisou de número novo.** O decisor de clique do autoteste compara o pé
  do nó com `TEC_RODAPE_Y - 4` (718), mas a posição do botão é a do fluxo, cujo conteúdo mede 598
  de altura: essa condição nunca rejeita nó, nem na base nem no cartão curto. Quem manda um nó
  para o caminho de `pressed.emit()` é a condição horizontal de `TEC_LARGURA` 1440, que já era
  assim antes desta rodada e o cartão curto não muda. Leitura de código, não prova.
- **Três textos desatualizados ficaram para trás**, todos fora do escopo desta rodada:
  `scripts/main.gd` ainda diz que o canvas mede 2006x840 (agora é cerca de 1887x790);
  `scripts/hud.gd` diz que o painel da cidade mede 680 px de altura (mede 700); e
  `docs/estudio/43-escala-de-interface.md` divide pela largura de 219 px da base, que a medição
  de hoje substituiu pelos 278 px reais do âmbar.
- **A captura de tela cheia precisa ser refeita** para a nota ter o número medido no lugar da
  conta.
- **A barra vertical de 10 px rouba 10 px da faixa.** Em tela larga o grafo tem 2270 px de
  conteúdo contra 1430 de vista, então o que ela come não muda a rolagem horizontal, mas o
  polegar tem menos trilho. Nenhuma prova mede a área clicável da barra vertical.
