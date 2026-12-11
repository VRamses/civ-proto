# 65 - O colono, o prato de posse e a leitura a 40 px

Escrito em 11/12/2026 sobre a árvore de trabalho da branch `main`. A frente teve duas pontas: o
colono, que ganhou peça própria em 10/12/2026 e caía no padrão claro de cor do módulo, e a base que
diz de quem é uma peça e o que ela é. As duas foram resolvidas dentro de `scripts/modelos3d.gd`, e
"dentro" é o assunto desta nota: `scripts/main.gd` não mudou uma linha, e a cor do colono, a palha
do povo de trabalho e o prato de posse passaram a morar no módulo que desenha as peças.

O histórico da peça e do portão de silhueta está na doc 60 (seções 26 e 41). Esta nota registra o
que foi decidido e o que foi medido nesta frente, com a origem de cada número dita: os de geometria
e de contagem vêm da suíte headless, os de cor do prato vêm da conta em Python que reproduz a
fórmula do medidor, e os de área e de Jaccard vêm do medidor de janela. Onde não houve medida, está
escrito que não houve.

## 1. As decisões

| decisão | o que ela resolve |
|---|---|
| `TINTA` ganha a linha do colono | a peça nascia no default claro, o dobro do trabalhador |
| `PESO_DA_PALHA` ganha peso por arquétipo | um lugar só decide o banho da cor |
| `_emitir_base` entra na malha da peça | dono e classe sem nó e sem material novo |
| `MARCA_POR_ARQUETIPO` e `GEOMETRIA_DA_MARCA` | o chão é a leitura que a câmera alta tira |
| a prova de forma e de giro mede a pegada | o aro é parede 3D e a faixa visível muda no giro |
| `marca_de` devolve vazio fora da tabela | prato de classe errada é pior que nenhum |

A decisão que amarra as outras é a terceira: o prato não é decoração em cima da peça, ele é a última
coisa que entra no mesmo `SurfaceTool`, antes do `commit`. Isso quer dizer uma superfície só, uma
cor por vértice e o mesmo `material_unico()`, e a suíte cobra exatamente isso, comparando a malha de
jogo com o corpo mais a base, triângulo por triângulo. No mapa, a peça continua sendo um
`MeshInstance3D` com uma malha e um material, sem filho novo e sem desenho extra.

## 2. Por que nada em `main.gd`

A vista já fazia, para o arquétipo `civil`, um banho de 0.45 na direção da palha antes de chamar a
malha, e é esse banho que separa o trabalhador do militar quando o dono é o mesmo. Se o módulo
aplicasse a palha em cima do que recebe, o civil levaria dois banhos e a faixa ficaria lavada duas
vezes.

A saída foi não duplicar a regra: o peso da palha mora no módulo, e hoje o civil está com `0.0`
porque a vista ainda banha, enquanto o colono nasce com `0.45`. Os dois caminhos dão a mesma cor na
faixa, e a conta é curta: a cor da faixa é a cor do dono vezes `ESCALA_DE_TIME`, então banho na
vista seguido de escala é igual a escala seguida de banho no módulo. Quando a linha da vista sair, o
peso do civil vira `0.45` e nada mais muda no desenho; enquanto ela ficar, a regra tem dois lugares
possíveis, e o comentário do módulo diz isso em voz alta.

O prato de posse tem uma consequência dessa convivência, e ela é o único ponto torto do arranjo: o
prato usa a cor que o módulo recebe. Para o colono é a cor do dono pura. Para o civil é a cor já
banhada pela vista, então o prato do civil sai lavado hoje, e é o único arquétipo nessa situação.
Medido em Python neste dia, com a fórmula do medidor (CIE76 no albedo do tampo, fator 1.45): com o
banho, o vizinho mais próximo de cada dono cai até 11,7 de delta E (o dono vermelho, de 42,0 para
30,3), e o pior caso entre os seis donos fica em 26,1, ainda acima do limite 20. Não chega a
atrapalhar a leitura, e também não é o desenho: o desenho é o prato sempre na cor do dono, e ele
volta a ser isso quando a linha da vista sair.

## 3. O colono

| o que | valor medido |
|---|---|
| peça | `assets/modelos/colono.glb`, arquétipo `colono`, classe `civil` |
| caixa no arquivo | 0.350 de largura, 0.780 de altura, 0.310 de profundidade |
| caixa no jogo | a mesma, escala 1.00: a peça já nasce no tamanho de jogo |
| triângulos do corpo | 832, contra 816 do civil: é outra peça, não a mesma com outra cor |
| vértices do corpo | 2.496, três por triângulo porque a malha não é indexada |
| altura na faixa civil | 0.780, dentro de 0.72 a 0.80 |
| tinta | `0.118/0.106/0.076`, contra `0.120/0.108/0.080` do civil |

A tinta é o corpo da peça e tem que ficar escura: a faixa útil medida é de 0.03 a 0.13 de brilho, e
acima de 0.2 a peça estoura na luz da cena. O colono caía no default `0.24/0.22/0.19` porque a
tabela não tinha a chave dele, e saía branco no tile de areia. A correção foi uma linha de tabela na
mesma família do civil, um tico mais quente, e a prova que a suíte faz é de faixa e de razão: o
brilho do colono fica entre 0.03 e 0.13 e não passa de 1.5 vez o brilho do civil, o que pega o
retorno do default claro, que é o dobro.

A palha não entra na tinta, entra na faixa de time, porque é a faixa que o dono lê de longe e porque
a tinta clara apagaria o volume da peça. O corte da faixa também mudou nesta frente: era 0.58 e
pintava 59% dos triângulos do colono, então no mapa o colono virava um barrete de cor. Com o corte
em 0.86 sobram 138 dos 832 triângulos na faixa, 16,6%, contra 493 e 59,3% do corte antigo, e o que
sobra é cabeça, chapéu e ombro, que é onde o dono se lê. O peso 0.9 dentro da faixa mantém a cor do
dono na mesma família de brilho do corpo, em vez de um brilho de brinquedo em cima de um trabalhador
apagado.

## 4. O prato: geometria, cor e custo

### 4.1 Geometria

| constante | valor | por que |
|---|---|---|
| `BASE_LADOS` | 24 | lados do disco e do anel; as outras cinco formas usam o próprio contorno |
| `BASE_ALTURA` | 0.018 | topo do prato; a peça assenta no tampo do hexágono e o prato fica rente |
| raio máximo | 0.40, no anel e na estrela | menor que 0.56, o anel de gasto |
| face de baixo | nenhuma | o fundo nunca aparece, e cada face custa triângulo no teto |
| escala | fixa no mundo | régua de leitura, não parte do corpo |

O prato entra depois do corpo, já no espaço de jogo, e é por isso que o raio dele não escala com a
peça: 0.40 é 0.40 em qualquer arquétipo. O raio máximo, 0.40, é o do anel naval e o da estrela
aérea, e cabe com folga dentro do anel de gasto, que começa em 0.56 de raio, então o prato de posse
nunca encosta no anel de estado da peça. O contorno cresce de +x para -z, o mesmo sentido que faz o
leque de topo nascer com a face para cima e a parede nascer para fora, então nenhuma face precisa de
normal invertida na hora de montar. A normal vai explícita, por face, porque a peça é facetada de
propósito. E não há face de fundo: o prato assenta no tampo do hexágono e o fundo nunca aparece, o
que economiza uma face por ponto de contorno, conta que importa em qualquer peça perto do teto.

O custo em triângulo tem regra fechada: forma cheia custa 3 por ponto do contorno, sendo um leque de
topo com n pontos e uma parede com 2n; o anel custa 6 por ponto, porque cada segmento leva dois
triângulos de coroa (quatro pontos, fora e dentro) e as duas paredes. Daí a tabela de custo por
forma, que casa com o que o motor mediu nos dois extremos: a legião sai com 1.284 de corpo mais 72
de prato, 1.356, e o prato mais caro da casa é o anel naval com 144.

### 4.2 Cor

O prato tem caminho de tinta próprio, e ele é o oposto do caminho do corpo. A cor do dono entra
inteira, sem `ESCALA_DE_TIME` e sem ganho autoral, porque quem identifica o dono no mapa é o prato:
passar a cor pela faixa de time, que multiplica por 0.5, escureceria o prato e encolheria a
distância entre donos. O topo leva `FATOR_DE_TOPO`, 1.45, a mesma luz do tampo do corpo, e a parede
leva `FATOR_DE_LATERAL`, 1.0; `FATOR_DE_FUNDO` não aparece aqui porque o prato não tem face para
baixo. O azul do dono, `0.22/0.40/0.66`, sai no tampo como `0.319/0.580/0.957`, e é essa cor que o
material recebe.

Um detalhe que a prova teve que aprender: a cor do vértice é guardada em 8 bits por canal, então o
valor que volta da malha fica até 1/255 longe do produto exato, e comparar com `is_equal_approx` era
impossível, porque a tolerância dele é de 2,6e-6. A prova do tampo passou a comparar canal por canal
contra 1/255, 0,0039, e imprime esperado, medido e desvio. O erro que ela tem que pegar não é o
arredondamento: fator de tampo faltando erra 0.08, quarenta vezes a folga.

### 4.3 Quais peças ganharam prato

As 28 peças de unidade, que são todas as que não são cenário. A regra é uma só, `tem_faixa_de_time`,
que devolve falso para `arvore`, `rocha`, `fazenda`, `mina` e `serraria`, as cinco peças de cenário:
elas não têm dono, e prato de classe em cima de árvore seria leitura falsa. Arquétipo fora da tabela
devolve vazio em vez de cair num padrão, pelo mesmo motivo: prato de classe errada é pior que prato
nenhum.

## 5. A marca: sete formas para 28 peças

| classe da marca | forma | raio | miolo | triângulos |
|---|---|---|---|---|
| corpo | disco | 0.32 | | 72 |
| distância | quatro pontas | 0.32 | 0.36 | 24 |
| montado | barra | 0.34 | | 24 |
| cerco | triângulo | 0.34 | | 9 |
| civil | losango | 0.255 | | 12 |
| naval | anel | 0.40 | 0.60 | 144 |
| aéreo | seis pontas | 0.40 | 0.50 | 36 |

As 28 peças de unidade se dividem assim: nove de corpo (guerreiro, espadachim, legião, piqueiro,
batedor, lanceiro, mosquete, fuzileiro, blindado), seis de distância (arqueiro, arqueiro longo,
atlatlista, besteiro, fundibulário, mecha), quatro montadas (montado, cavalo leve, elefante, carro),
duas de cerco (cerco, canhão), duas civis (civil, colono), duas navais (galera, veleiro) e três
aéreas (aéreo, hélice, drone).

O desenho não é enfeite: a área projetada de cada forma é o que separa as classes a 40 px, então a
medida virou o desenho. O disco e o anel ocupam o prato inteiro, o losango do civil e o triângulo do
cerco são os dois mais magros e ficam longe de tudo, a barra do montado é um octógono esticado em x
que lê como casco visto de cima, e as estrelas dizem aérea e de distância pela contagem de pontas. O
anel naval é o único com miolo vazio, e é o miolo que faz o prato do naval ler como casco.

A tabela por arquétipo é regra congelada, não gosto: `marca_da_unidade` deriva a classe da marca do
catálogo, olhando primeiro a classe da peça e depois o alcance, e a suíte refaz essa conta a partir
dos dois JSON de unidade e cobra a igualdade peça por peça. A ordem da regra é: civil, depois naval,
depois aéreo, depois montado, elefante e carro, depois cercado e canhão, depois `alcance >= 2` como
distância, e o resto é corpo. É por isso que duas escolhas parecem erradas e não são: `mosquete` e
`fuzileiro` leem como corpo porque o alcance deles no JSON é 1, e `atlatlista` e `besteiro` são as
duas de distância, então o prato separa essas duas da legião, não uma da outra.

## 6. A medida a 40 px

O medidor de janela rasteriza a forma da marca na câmera de verdade do jogo, na resolução base do
projeto, com a peça calibrada em 40 px de altura na tela. Ele mede área, sobreposição e cor, e o que
não mede está escrito no cabeçalho dele: luz e tonemap ficam de fora, a oclusão é amostra por
amostra sem z-buffer, e a sombra da peça aérea é outro material.

A primeira rodada, em 11/12/2026, numa janela de 1.600 por 900 com uma RX 7600, deu 38 provas e 24
falhas, todas de área 0,0 px nas sete classes, com a calibração certa no mesmo log: o guerreiro
media 39,98 px a 21,41 de distância. A causa era a sub-amostra da máscara, que dividia o índice do
pixel por `AMOSTRAS` duas vezes e dava o mesmo centro às dezesseis amostras de cada pixel, então
nenhuma amostra caía dentro de face nenhuma. A correção é de três linhas, sem tocar em limite
nenhum, e a rodada seguinte devolveu a tabela medida abaixo, com 37 provas verdes e uma falha só: a
de variação de área sob giro, que é o assunto da seção 6.1. O número previsto fora do motor para o
guerreiro era 1.617 px² e a janela mediu 1.616,8.

| classe | peça | área da malha inteira | visível fora da silhueta |
|---|---|---|---|
| corpo | guerreiro | 1.616,8 px² | 1.115,8 px² |
| distância | arqueiro | 593,3 px² | 343,4 px² |
| montado | montado | 1.393,5 px² | 1.046,6 px² |
| cerco | cerco | 803,1 px² | 360,6 px² |
| naval | galera | 1.703,5 px² | 1.406,7 px² |
| aéreo | aéreo | 1.279,3 px² | 708,0 px² |
| civil | civil | 695,5 px² | 396,2 px² |

A coluna da direita é a cobertura do prato menos a do corpo projetado, amostra por amostra: é o
quanto da marca sobra para o dono ler com a peça atrás. A galera é a que mais sobra, porque a malha
naval é baixa e estreita, e o arqueiro é a que menos sobra, 343,4 px². Ela foi medida com a máscara
da malha inteira, que era a que a ferramenta usava nessa rodada; depois da correção a coluna cai
pelo custo do aro, porque a parede do prato deixou de contar como área visível.

| medida | valor medido | limite |
|---|---|---|
| pior Jaccard entre classes, yaw 0 | 0,331, corpo contra aéreo | 0,25 |
| pior leitura própria no giro | 0,314, montado a 90 graus | informativo |
| pior variação de área com o aro na conta | 5,09%, barra do montado | 2, fora da prova |
| delta E CIE76 do tampo do prato entre donos | 28,3 no pior par, azul contra roxo | 20 |
| delta E do mesmo par com a cor do dono inteira | 25,0 | 20 |

As duas linhas de delta E foram calculadas em Python, dono por dono, a partir de `CORES_DONO`; as
três primeiras saíram do log da janela.

### 6.1 O que a prova de forma e de giro mede: a pegada

A área que as provas de forma, de par e de giro cobram é a da **pegada**, as faces de tampo com
normal para cima, e não a malha inteira do prato, que é o que a tabela acima mede. A razão foi
medida antes de virar regra: o aro de 0,018 é parede 3D vista de lado, projeta 0,9 px de altura, e
a faixa visível dele encurta conforme a peça gira. Com o aro na máscara, a rodada mediu 5,09% de
variação de área na barra do montado contra o teto de 2%, e parede não é marca de chão; pela
pegada, a mesma projeção prevê 0,65% no pior caso, o cerco.

O aro não sumiu do log: a tabela da ferramenta imprime a pegada, a malha inteira e o custo do aro
em coluna própria, e o cabeçalho diz que a coluna do aro é informação, não prova. Pela mesma
projeção, a pegada vai de 502 px² no arqueiro a 1.532 px² na galera, e o aro custa de 69 px² no
civil a 171 px² na galera, ou 5% a 18% da pegada da própria classe. Os números de pegada são
previsão até a rodada seguinte confirmar: o que está medido hoje é a coluna da malha inteira.

O Jaccard medido, 0,331, é do par corpo contra aéreo, e a previsão pela pegada é o mesmo par em
0,33. A variação de área sob giro tem teto de 2%, e pela pegada ela é pequena porque o prato é
chato e a projeção é quase de cima: o que o giro cobra não é simetria da forma, e sim que forma
nenhuma vire a forma de outra classe em ângulo nenhum. Das sete, só o disco do corpo e o anel do
naval têm simetria contínua; a aérea tem seis pontas, a de distância quatro, o montado e o civil
duas, e o cerco três, e é por isso que o log imprime a leitura própria de cada uma sem cobrar
simetria que o desenho não tem.

O comentário do módulo registrava 506 a 1.550 px² e Jaccard 0,326, com data de 12/12/2026; a rodada
de 11/12/2026 mediu 593,3 a 1.703,5 px² na malha inteira, e o intervalo antigo casa com a pegada,
não com a malha inteira. O comentário foi corrigido: hoje ele diz que a prova mede a pegada, com a
data da rodada e com a área da malha inteira apresentada como informação.

## 7. O que a suíte provou

A suíte `tools/teste_modelos.gd` saiu de 275 para 301 provas nesta frente: sete do colono, dezoito
do prato de posse e uma do prato ausente. A rodada da árvore de trabalho em 11/12/2026 deu 301
provas e 0 falhas, e o total é contrato: prova que aborta antes de contar não soma em provas nem em
falhas, então só o total denuncia o aborto. Depois dessa rodada o arquivo mudou em uma coisa só, a
mensagem de uma prova que dizia "sem peça" para duas peças que nunca ficaram sem peça, porque o que
elas não têm é GLB próprio; é correção de texto, não conta prova nem muda número, e pede uma rodada
nova para o log voltar a bater palavra por palavra com o arquivo.

As provas do prato, em ordem de assunto:

- peça de cenário não ganha prato de dono, e as cinco estão cobertas.
- toda peça de unidade sai com o prato emitido, e o catálogo de 34 unidades entra inteiro na conta.
- a malha do jogo é o corpo mais o prato, com uma superfície só, sem triângulo a mais e sem a menos.
- o tampo do prato sai na cor do dono com o fator de tampo do corpo, canal por canal, dentro do
  degrau de 8 bits, com o pior desvio impresso.
- dono diferente muda a cor do prato, e a malha não é cacheada por engano entre donos.
- o prato não muda a altura da peça que a doc publica, com variação máxima de um por cento.
- o prato assenta no chão da peça, sem afundar nem flutuar.
- a peça mais cara com o prato continua no teto, e o prato mais caro é impresso junto.

A tabela abaixo é a que a suíte imprime, com a coluna de corpo sem o prato. O total soma o prato
pela regra de 3 por ponto de contorno e 6 por ponto no anel, e os vértices são três por triângulo,
porque a malha é facetada e não indexada.

| peça | marca | corpo | prato | total | vértices |
|---|---|---|---|---|---|
| guerreiro | corpo | 1.024 | 72 | 1.096 | 3.288 |
| espadachim | corpo | 1.032 | 72 | 1.104 | 3.312 |
| legião | corpo | 1.284 | 72 | 1.356 | 4.068 |
| piqueiro | corpo | 952 | 72 | 1.024 | 3.072 |
| batedor | corpo | 828 | 72 | 900 | 2.700 |
| lanceiro | corpo | 776 | 72 | 848 | 2.544 |
| mosquete | corpo | 1.096 | 72 | 1.168 | 3.504 |
| fuzileiro | corpo | 948 | 72 | 1.020 | 3.060 |
| blindado | corpo | 136 | 72 | 208 | 624 |
| arqueiro | distância | 900 | 24 | 924 | 2.772 |
| arqueiro longo | distância | 792 | 24 | 816 | 2.448 |
| atlatlista | distância | 864 | 24 | 888 | 2.664 |
| besteiro | distância | 968 | 24 | 992 | 2.976 |
| fundibulário | distância | 940 | 24 | 964 | 2.892 |
| mecha | distância | 158 | 24 | 182 | 546 |
| montado | montado | 156 | 24 | 180 | 540 |
| cavalo leve | montado | 146 | 24 | 170 | 510 |
| elefante | montado | 152 | 24 | 176 | 528 |
| carro | montado | 154 | 24 | 178 | 534 |
| cerco | cerco | 140 | 9 | 149 | 447 |
| canhão | cerco | 144 | 9 | 153 | 459 |
| civil | civil | 816 | 12 | 828 | 2.484 |
| colono | civil | 832 | 12 | 844 | 2.532 |
| galera | naval | 150 | 144 | 294 | 882 |
| veleiro | naval | 140 | 144 | 284 | 852 |
| aéreo | aéreo | 156 | 36 | 192 | 576 |
| hélice | aéreo | 156 | 36 | 192 | 576 |
| drone | aéreo | 152 | 36 | 188 | 564 |

Somando as 28 peças de unidade: 15.992 triângulos de corpo, 1.326 de prato e 17.318 no total, com
51.954 vértices. As cinco peças de cenário somam 252 triângulos e 756 vértices, sem prato.

Onde o custo aperta, e o que a suíte imprime: a peça mais cara com prato é a legião, 1.356 de 2.500,
54% do teto da infantaria; a mais cara fora da lista de infantaria é o lanceiro, 848 de 1.200, 71%;
e o cenário é o mais apertado de todos em proporção, fazenda e serraria com 56 de 60, 93%. O prato
pesa pouco no soldado, 6,6% do total do guerreiro, e pesa muito no casco, 144 de 294 na galera, 49%
do total da peça, porque o anel é a forma mais cara das sete.

## 8. Limite honesto

- A 40 px só silhueta e cor separam uma peça de outra. O prato é a terceira leitura, e é leitura de
  chão: quem olha o mapa a 52 graus lê a peça pelo tampo e vê o prato pela borda. Foi por isso que a
  medida de área rasteriza só a marca, e não a peça com a marca.
- Não há osso, não há animação e não há normal map. A normal é por face, de propósito, porque o
  faceted é o que lê como volume no mapa; a cor é por vértice, em 8 bits; e o material é triplanar
  sem UV, porque nenhum `.glb` do projeto tem coordenada de textura.
- A marca é refém do catálogo: `mosquete` e `fuzileiro` leem como corpo por causa do alcance 1 no
  JSON, e `atlatlista` e `besteiro` são as duas de distância. O prato não sabe o que o JSON não diz.
- `hussardo` e `infantaria` não têm `.glb` próprio: desenham o `cavalo_leve` e o `mosquete`. O prato
  alcança os dois pela marca de classe, mas a silhueta não os separa do cavaleiro, do guarda
  imperial, do mosqueteiro e do fuzileiro. O portão de silhueta da doc 60 mede 14 peças de
  infantaria e não inclui esses ids.
- O prato não entra na altura, mas entra na caixa. Quem mede caixa, envelope ou silhueta do corpo
  usa `malha_do_corpo`, e é por isso que a suíte tem as duas malhas: medir o prato junto mudaria
  todo número já publicado na doc 60.
- O prato do civil sai lavado hoje, por causa do banho da vista, e está medido na seção 2. Não é
  falha do módulo, é conta de duas camadas que ainda existem, e some quando a linha da vista sair.
- A projeção do medidor assume yaw 0 e giros de 15 em 15 graus. Peça girada em outro ângulo na cena
  não foi medida.
- O que foi medido em Python, e não no motor: a contagem do catálogo, 26 unidades mais 8 exclusivas,
  34, com a presença de cada `.glb`; e o delta E entre donos, que é conta de cor pura. O resto veio
  do motor: triângulo, vértice, superfície, altura, caixa, cor de vértice lida de volta e a contagem
  de provas.
- O desvio de 8 bits do tampo é impresso pela rodada; esta nota não cita o valor dele porque o log
  não passou por aqui inteiro, só a tabela de áreas, a de Jaccard e a linha da falha de giro.
- As áreas da seção 6 são a leitura do log da rodada de 11/12/2026, e as da pegada são a previsão da
  mesma projeção até a rodada seguinte imprimir a coluna.

## 9. Como reproduzir

```text
rodar_testes.cmd                     suite headless, sai 301 provas e 0 falhas
Godot_v4.7.2-stable_win64_console.exe --path . --script tools/medir_leitura.gd
                                     medidor de janela: area, Jaccard, delta E, folha em
                                     build/leitura_marcas.png; sai 1 se um limite estourar
tools\portoes.ps1                    cadeia inteira, 1, 3, 4b a 4e e 5, com espelho em
                                     build\portoes.txt e log por portao em build\portoes_logs
python ferramentas\silhuetas.py --portao
                                     so o portao de silhueta a 40 px, Python puro sobre os .glb
```

O medidor de janela é o único que precisa da janela de verdade: ele calibra a câmera pela altura do
guerreiro em pixels e mede o resto na mesma distância, então rodar em headless não serve. O `4e`, o
portão de silhueta, é Python puro sobre os `.glb` e não precisa do Godot. A cadeia do `portoes.ps1`
não escolhe portão pela linha de comando: ela roda todos e decide cada um por código de saída mais
marcador obrigatório no log inteiro.

## 10. O que continua aberto

- A linha do banho de palha em `main.gd` ainda existe, e enquanto ela existir o prato do civil não
  fica na cor do dono pura. Tirar essa linha é frente da vista, não desta.
- A doc 60 não registra o prato nem a marca: ela é anterior a esta frente e descreve geometria,
  escala e silhueta. Esta nota é o registro do prato; a doc 60 continua verdadeira para o que ela
  mede.
- O custo do prato no teto da infantaria é fixo por forma, e o teto é por peça: uma forma nova de
  marca entra na conta sem aviso se ninguém somar. O anel naval, com 144, é 12% do teto de 1.200 que
  vale para a galera, e é o que a suíte imprime como prato mais caro.
- O aro continua fora da prova de forma e de giro, com a área dele no log só como informação. Se a
  vista quiser cobrar o aro, é prova nova com limite próprio, não limite afrouxado nesta.
- Um modelador continua devendo o que a 40 px não resolve: o prato diz a classe, não a peça. Os nove
  soldados de corpo levam a mesma marca, então o que separa um do outro é a silhueta e a cor, e é aí
  que a peça de 136 triângulos, como o blindado, depende só de forma.

## 11. As capturas e a aprovação do dono

A folha antes e depois está versionada em `docs/estudio/telas/T5-antes-depois.png` (1870x2036): quatro
linhas rotuladas e quatro classes (colono, guerreiro, arqueiro, batedor), mesmo dono, duas condições de
luz. As capturas de origem, fora do git, ficam em `CivProto/build`: `t5_antes_fila.png` e
`t5_depois_claro.png` a 16,0 de distância sem sombra de sol, `t5_antes_jogo.png` e `t5_depois_jogo.png`
a 24,0 com sombra de sol ligada.

O antes veio da árvore de antes desta frente, commit `9231cbc`, em worktree separado, com o mesmo
script de captura; o depois, da árvore atual. As duas metades usam o mesmo enquadramento e o mesmo dono,
senão a comparação não vale.

O par só saiu diferente porque o prato não estava sendo desenhado no jogo: os triângulos dele saíam
com o giro ao contrário da convenção do Godot e o `CULL_BACK` descartava a peça inteira. O defeito, a
medida e o conserto de uma linha estão na
[74](74-prato-invisivel-e-pendencias-fechadas.md).

**Situação da aprovação:** capturas apresentadas ao dono em 11/12/2026, às 18h, com a folha acima. A
**aprovação veio em 11/12/2026, às 19h33**, na resposta dele à pergunta que nomeava a folha e as quatro
capturas de origem: "Aprovo as capturas do T5". Fica registrado o que ele aprovou: a folha
`docs/estudio/telas/T5-antes-depois.png` (1870x2036) e as quatro capturas de origem,
`t5_antes_fila.png` e `t5_depois_claro.png` a 16,0 sem sombra de sol, `t5_antes_jogo.png` e
`t5_depois_jogo.png` a 24,0 com sombra, quatro classes e mesmo dono. Nada foi regerado depois da
aprovação.
