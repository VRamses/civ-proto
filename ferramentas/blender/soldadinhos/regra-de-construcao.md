# Regra de construção dos soldadinhos

Escrita em 09/12/2026, depois de o dono olhar o mosquete e dizer que a peça estava deformada. A
análise mostrou que o defeito não é textura nem decimação: é a construção. As oito peças feitas até
aqui montam primitivas soltas em coordenadas e confiam na decimação para fundir tudo num corpo só.
Isso produz tronco de saco, membros que terminam em toco, alças flutuando fora do peito e arma que
ninguém segura.

Esta folha é a regra. Script novo de peça que não seguir os itens abaixo é reprovado na revisão,
mesmo que feche em 776 triângulos.

## 1. Nada de decimar para chegar ao orçamento

O `DECIMATE` do tipo `COLLAPSE` come a geometria fina primeiro: alça, mão, fivela, ponta de arma. A
peça de 2.394 triângulos ficou pior que a de 776 no mesmo desenho. Portanto: **construir já dentro
do orçamento**, com primitiva de poucos lados, e nunca decimar no fim.

- cilindro e cone: 8 lados
- esfera (cabeça, mão, ombro): 8 segmentos e 5 anéis
- caixa: bevel 0,006 com 1 segmento
- sem `SUBSURF` em nenhuma parte
- sem `SKIN` para o tronco: ele dá o tronco de saco. Tronco é caixa afunilada, montada por dois
  troncos de cone ou por caixa com escala por anel

Orçamento: 776 triângulos é a meta, 800 é o teto. Se estourar, tire lado do cilindro, nunca
decime.

## 2. Proporção de brinquedo, não de adulto

Altura total H = 0,78, com a base em y = 0. Todas as medidas abaixo são absolutas nessa escala.

| parte | medida |
|---|---|
| cabeça | 0,17 de altura, centro em y 0,695, largura 0,135 |
| pescoço | cilindro de raio 0,032, de y 0,600 a 0,630 |
| ombros | largura total 0,280, topo do tronco em y 0,575 |
| peito | 0,200 de largura por 0,145 de fundura, em y 0,470 |
| cintura | 0,165 de largura por 0,115 de fundura, em y 0,375 |
| saia ou avental | de y 0,280 a 0,400, largura 0,230 |
| braço | ombro em y 0,560, cotovelo em y 0,450, mão em y 0,335 |
| perna | quadril em y 0,360, joelho em y 0,185, bota de 0 a 0,090 |
| pé | comprimento 0,115, largura 0,075, sola de 0,018 |

Cabeça é um quinto da altura. Foi o que mais pesou no julgamento do dono: a peça anterior tinha
cara de adulto esguio com cabeça pequena.

## 3. Membro tem articulação e ponta

- braço: dois segmentos, braço e antebraço, com esfera de ombro no topo e **esfera de mão na ponta**
- perna: coxa e canela com cilindro, bota como caixa afunilada e **sola** como caixa fina embaixo
- nada de membro que termina em cone solto no ar

## 4. Acessório toca o corpo

Alça, bandoleira, cinto, cartucheira e cantil não podem flutuar. Regra prática: monte a alça em
**três trechos** de caixa rotacionada, cada um sobrepondo o seguinte em 0,012, com o trecho do meio
encostado no peito. Se a peça de acessório não cruzar a superfície do corpo em pelo menos duas
faces, ela está solta e volta para a mesa.

O mesmo vale para arma: **as duas mãos fecham na arma**. A mão é esfera de raio 0,038 e o cabo ou
cano passa pelo centro dela.

## 5. Sombreado chato e cor por vértice

- `shade_flat` em tudo: o soldadinho de brinquedo é facetado, e o sombreado suave é o que dá o ar de
  boneco derretido nos renders anteriores
- cor por vértice, sem material no GLB, sete cores da paleta: pele, ferro, ferro_escuro, tecido,
  tecido_claro, couro, ouro
- uma única malha, um único nó, base em y = 0

## 6. Caixa e volume, os limites que as suítes cobram

- altura entre 0,75 e 0,82, e todas as peças de infantaria dentro de 5 % uma da outra
- largura até 0,31, profundidade até 0,63 no envelope da classe, mas ver abaixo
- **volume da caixa (largura x profundidade x altura) abaixo de 0,0900**: a prova exige que a caixa
  da galera seja 50 % maior que a do soldado a pé mais volumoso
- peça que carrega arma comprida sai da comparação de volume, e isso está escrito na prova, não é
  desculpa para estourar a caixa

## 7. Conferência obrigatória antes de dizer pronto

1. rodar o script e ler no print `TRIANGULOS`, `VERTICES`, `DIMENSOES`, `BASE Z`
2. abrir o png do render e olhar: cabeça proporcional, membro com mão, acessório encostado, arma
   presa nas duas mãos
3. comparar com a peça antiga no mesmo ângulo e dizer o que mudou

## 8. Armadilhas que ja custaram uma peca inteira

- `--factory-startup` carrega o cubo padrao de 2 x 2 x 2: ele engole a peca e o render sai branco ou
  com facetas cinzas gigantes. A primeira linha de `principal()` apaga todos os objetos.
- O atributo `Col` do tipo FLOAT_COLOR guarda **linear**, e a paleta esta em sRGB. Escrever sRGB
  direto faz 0,20 renderizar como 0,48, que e o motivo de as pecas antigas sairem lavadas. Sempre
  `[c ** 2.2 for c in PALETA[cor]]`.
- Braco posicionado por angulo chutado sai errado: posicione por dois pontos (ombro e mao) e, quando
  o braco cruza o corpo, passe o **cotovelo** explicito para o braco aparecer na frente do peito.

## 9. O visual que o dono aprovou nas referencias de 09/12/2026

- correias brancas cruzadas no peito em X, com placa dourada no cruzamento
- ombreira dourada, punho vermelho curto no fim da manga azul, casaca azul
- pluma vermelha no chapeu e fita dourada na copa
- arma comprida **em pe**, colada no lado direito, com a boca do cano entre a cintura e a aba do
  chapeu: a baioneta nunca entra na aba
- as duas maos chegam de **lados diferentes**: a mao alta vem do braco do mesmo lado, a mao baixa vem
  do braco que cruza o peito
- sem base oval: o dono usou a base apenas para explicar a pose

## 10. Roupa que veste o corpo (correia, cinto, talim)

Acessorio de tecido tem de ficar na frente da superficie, medindo o raio do cone:

- tronco: cone de raio 0,086 embaixo a 0,100 em cima, de z 0,376 a 0,576
- saia: raio 0,104 no alto, em z 0,302 a 0,394
- correia em y -0,118 com 0,016 de fundura passa limpa; em y -0,100 ela fica dentro do pano e
  aparece quebrada
- cinto em volta do corpo e **anel de 8 lados**, nao caixa: caixa de 0,120 de fundura desaparece
  dentro do tronco e so as pontas aparecem nos quadris

## 11. Orcamento na pratica

- caixa custa 12 triangulos, cilindro de 6 lados custa 20, esfera 5x3 custa 20, cone de 6 lados custa 20
- para pagar um acessorio novo, corte o que a distancia de jogo nao le (nariz, caixa de cartuchos,
  pederneira) antes de cortar silhueta ou membro
- teto do dono: 800 triangulos; faixa aceita por `checar_fontes.py`: 700 a 800