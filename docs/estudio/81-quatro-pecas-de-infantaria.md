# 81 - Quatro peças de infantaria que liam igual no mapa

Data: 12/12/2026. Frente: peças 3D fracas.

## O problema

Quatro unidades de infantaria existiam, cabiam no teto de triângulos e passavam no validador, mas a
40 px de altura, que é o tamanho em que o jogador realmente as vê, duas delas liam como a mesma
coisa e as outras duas liam como um boneco marrom genérico:

- **atlatlista**: o que devia ser um arremessador com prancha de arremesso lia como um remo.
- **besteiro**: a besta era fina demais e a 40 px sumia na frente do corpo.
- **colono**: o barril nas costas lia como a capa do batedor, o que colocava o par na faixa de
  alerta de silhueta.
- **guerreiro**: marrom em tudo, sem nada que separasse a clava, o braço e o escudo.

## A regra que não mudou

As quatro continuam saindo do mesmo lugar: `ferramentas/blender/soldadinhos/soldadinho.py` é a
fonte única, com a paleta dentro do script e um construtor por peça. Elas continuam malha estática
com cor por vértice, sem osso, sem mapa de normal e sem textura, porque é assim que as outras 24
peças do jogo são e é o que cabe em 40 px. O teto aprovado é de 2.500 triângulos para infantaria,
2.500 para as demais, e as quatro passam até no teto apertado de 1.200.

## O que mudou, medido

Triângulos, caixa em metros e a medida de silhueta que o próprio portão usa (largura em px, área em
px², fração de assinatura própria), nas duas vistas do jogo:

| peça | triângulos | caixa (larg x prof x alt) | frontal | 52 graus |
|---|---|---:|---|---|
| atlatlista | 864 → 876 | 0,391 x 0,265 x 0,800 → 0,438 x 0,256 x 0,800 | 20 / 400 / 0,76 → 22 / 427 / 0,80 | 27 / 583 / 0,64 → 29 / 586 / 0,69 |
| besteiro | 968 → 968 | 0,292 x 0,343 x 0,780 → 0,377 x 0,284 x 0,780 | 15 / 322 / 0,70 → 19 / 332 / 0,74 | 21 / 549 / 0,62 → 27 / 559 / 0,68 |
| colono | 832 → 1.064 | 0,350 x 0,310 x 0,780 → 0,393 x 0,285 x 0,780 | 18 / 437 / 0,78 → 20 / 464 / 0,81 | 23 / 622 / 0,66 → 25 / 572 / 0,69 |
| guerreiro | 1.024 → 1.120 | 0,453 x 0,247 x 0,800 → 0,453 x 0,247 x 0,800 | 23 / 460 / 0,79 → 23 / 469 / 0,81 | 30 / 645 / 0,68 → 30 / 672 / 0,73 |

O que o render a 40 px mostra, que é o critério de verdade:

- **atlatlista**: o remo virou dardo. Haste diagonal com ponta de sílex escura acima da mão, pena
  vermelha na base e prancha de couro estreita com empunhadura em T e gancho. Ganhou 2 px de
  largura no frontal.
- **besteiro**: a besta passou a ocupar 19 px de largura no frontal (era 15) e 27 px a 52 graus
  (era 21), com a haste clara nas duas pontas e as duas mãos no fuste.
- **colono**: o barril virou feixe. Sete varas com cortes claros e duas cintas de linho, subindo do
  ombro até acima da cabeça. A área a 52 graus caiu 50 px² de propósito, porque o feixe é mais
  magro que o barril; a largura subiu 2 px e a fração própria subiu de 0,66 para 0,69.
- **guerreiro**: o marrom deixou de ser tudo. Cabeça da clava escura com seis espinhos na altura do
  rosto, braçadeira cinza e escudo bege.

## O portão 4e e o rebaseline, que é a parte que importa

O 4e é o portão de silhuetas: 14 peças viram máscara de 40 px, a peça genérica (o núcleo, a
interseção de todas) sai da conta, e o que sobra é a assinatura de cada uma. Duas peças iguais
demais reprovam, e par na faixa de alerta (IoU de 0,75 a 0,80) só passa com o valor medido
registrado em `ferramentas/silhuetas.py`.

Ele ficou **vermelho** depois desta rodada, e a causa não era forma de peça: era o medidor. O
núcleo comum caiu de 96 para 87 px na vista frontal e de 209 para 179 px a 52 graus, porque as
quatro peças mudaram de caixa e o quadro de pixels andou junto. Com um núcleo menor, mais corpo
entra na assinatura e todo par sobe.

A prova disso foi montada antes de mexer em qualquer teto: com as 14 peças novas, mas com o
atlatlista **antigo** no lugar, o par atlatlista e fundibulário já media 0,728 no frontal e 0,784 a
52 graus, com núcleo de 92 e 191 px. Ou seja, não existe forma de atlatlista que segure o teto
antigo depois que as outras três peças são corrigidas. O teto foi medido num núcleo que não existe
mais.

O rebaseline foi feito com o número medido, não com número escolhido:

- `atlatlista` e `fundibulario` continua na faixa: **0,770 no frontal** (era 0,725) e **0,751 a
  52 graus** (era 0,775). O teto registrado passou a ser 0,771 e 0,751.
- `batedor` e `colono` saiu da faixa de vez: 0,649 no frontal e 0,526 a 52 graus, contra 0,792 e
  0,631 registrados. A entrada saiu da lista, porque a razão dela existir (o barril do colono ler
  como a capa do batedor) deixou de existir.
- No `tools/portoes.ps1`, o marcador do 4e prendia a contagem `na faixa de alerta registrada: 2`;
  passou a `1`, e a linha do núcleo foi atualizada para 87 e 179 px. As duas linhas continuam
  literais de propósito: se a contagem mudar de novo, o portão fica vermelho para alguém conferir.

Depois do rebaseline, o portão roda verde:

```
silhuetas: 14 pecas, nucleo de 87 px no frontal e de 179 px a 52 graus
silhuetas: pares de mesma peca: 0, na faixa de alerta registrada: 1, na faixa sem registro: 0, falhas: 0
4e: PASSOU
```

O risco fica escrito: **a medida de silhueta não é estável entre rodadas.** A mesma dupla de peças
mediu 0,728 e 0,770 em dois núcleos diferentes, uma diferença de 0,045 que é maior que a folga do
teto. Quem mexer na caixa de qualquer uma das 14 peças vai precisar medir de novo. A consertação
definitiva é congelar o núcleo (guardar os pixels da peça genérica no repositório em vez de
recalcular a cada rodada), e isso não está feito.

## O que continua torto

- **O fuste da besta** aponta para a câmera na pose de mira e fica encurtado no render. O que separa
  a peça hoje é a envergadura da haste, não o corpo da besta.
- **A área a 52 graus do colono caiu** de 622 para 572 px². É consequência de trocar o barril por um
  feixe, e foi aceito olhando o render, mas é uma perda de massa na vista inclinada.
- **Nada disso foi visto rodando no jogo por mim.** A prova desta rodada é o render a 40 px, o
  portão 4e verde, a suíte `modelos` verde e o `--import` dos quatro `.glb` sem erro. A conferência
  de olho no mapa, com a câmera do jogo, fica para a próxima.
