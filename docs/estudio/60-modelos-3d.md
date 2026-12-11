# 60 - Modelos 3D: auditoria e escala das peças

Escrito em 07/12/2026 sobre o commit `dcdb3c6`. A frente era "modelos 3D das unidades
melhores" e o pedido tinha uma ordem dura: medir primeiro, mexer só no que a medida
provasse, e sem modelar arte nova. Este documento é o resultado dessa ordem: o que as nove
peças medem hoje, o que estava fora de proporção entre elas, o que foi corrigido em código e
o que continua esperando um modelador.

A peça continua sendo a mesma de `ferramentas/forma/*.forma`, convertida para
`assets/modelos/*.glb` pelo `forma-3d`. Nenhum `.glb` foi reescrito nesta frente, e nenhum
`.forma` foi tocado: a correção é de conversão, em `scripts/modelos3d.gd`, e a medida virou
prova em `tools/teste_modelos.gd`.

> **Atualização de 08/12/2026.** O que este documento chamava de dívida aérea virou peça: o
> jato e o drone desenham o arquétipo `aereo`, o helicóptero desenha `helice`, e o repositório
> passou de nove para onze peças. A seção 9 conta como as duas foram desenhadas e medidas; as
> seções 1 a 8 continuam sendo a auditoria de 07/12/2026 sobre as nove peças, com os números
> daquele dia. A suíte saiu de 88 para 100 provas e a bateria de 7.037 para 7.049, e a tabela
> da seção 5 já traz o total novo.
>
> **Segunda atualização, mesmo dia.** O carro de combate deixou de desenhar o cavalo: o id
> `blindado` ganhou arquétipo, classe, faixa e envelope próprios, e a peça virou a décima
> segunda do repositório. A seção 10 conta a forma, a medida, a cor e a prova. A suíte foi de
> 100 para 108 provas e a bateria de 7.049 para 7.057, e as tabelas das seções 4.2 e 5 também
> já trazem os números novos: dez arquétipos, sete classes de altura e doze peças.
>
> **Terceira atualização, mesmo dia.** O elefante de guerra deixou de desenhar o cavalo: o id
> `elefante_de_guerra` ganhou arquétipo, classe, faixa e envelope próprios, e a peça virou a
> décima terceira do repositório. A seção 11 conta a forma, a medida, a cor e a prova. A suíte foi
> de 108 para 117 provas e a bateria de 7.057 para 7.066, e as tabelas das seções 4.2 e 5 também
> já trazem os números novos: onze arquétipos, oito classes de altura e treze peças.
>
> **Quarta atualização, mesma madrugada.** O carro de guerra egípcio deixou de desenhar o
> cavalo do cavaleiro: o id `carro_de_guerra` ganhou arquétipo, classe, faixa e envelope
> próprios, e a peça virou a décima quarta do repositório. A seção 12 conta a forma, a medida, a
> cor e a prova. A suíte foi de 117 para 125 provas, e as tabelas das seções 4.2 e 5 já trazem os
> números novos: doze arquétipos, nove classes de altura e catorze peças.

> **Quinta atualização, mesma madrugada.** O mecha deixou de desenhar a máquina de cerco: o id
> `mecha` ganhou arquétipo, classe, faixa e envelope próprios, e a peça virou a décima quinta do
> repositório. A seção 13 conta a forma, a medida, a cor e a prova, e também o desenho de frente que
> foi medido e descartado. A suíte foi de 125 para 132 provas e a bateria de 7.074 para 7.081, e as
> tabelas das seções 4.2 e 5 já trazem os números novos: treze arquétipos, dez classes de altura e
> quinze peças.

> **Sexta atualização, mesma madrugada.** O canhão deixou de desenhar a máquina de cerco: os ids
> `bombarda` e `artilharia` ganharam arquétipo, classe, faixa e envelope próprios, e a peça virou a
> décima sexta do repositório. A seção 14 conta a forma, as duas tentativas de tubo deitado que foram
> medidas e descartadas, a cor e a prova. A suíte foi de 132 para 140 provas e a bateria de 7.081 para
> 7.089.

> **Sétima atualização, mesma madrugada.** A caravela e a nau deixaram de desenhar o barco do trirreme:
> o arquétipo `veleiro` nasceu com classe `naval` emprestada, escala e tinta próprias, e a peça virou a
> décima sétima do repositório. A seção 15 conta a forma, as três versões até caber no teto de
> triângulos, a captura que mostrou os dois panos virando um bloco só, a cor e a prova. A suíte foi de
> 140 para 148 provas e a bateria de 7.089 para 7.097, e as tabelas das seções 4.2 e 5 já trazem os
> números novos: quinze arquétipos, onze classes de altura e dezessete peças.

> **Oitava atualização, mesma madrugada.** O mosqueteiro, o fuzileiro e a infantaria deixaram de
> desenhar o arqueiro e o guerreiro: o arquétipo `mosquete` nasceu com a classe `combate` emprestada,
> e a peça virou a décima oitava do repositório. A seção 16 conta a forma, a versão de doze caixas que
> encostou no teto de 160 triângulos, a captura que mostrou o helmo fundido com a cabeça, a cor e a
> prova. A suíte foi de 148 para 155 provas e a bateria de 7.097 para 7.104, e as tabelas das seções
> 4.2 e 5 já trazem os números novos: dezesseis arquétipos, onze classes de altura e dezoito peças.

> **Nona atualização, mesma madrugada.** O hussardo e o guarda imperial deixaram de desenhar o
> guerreiro: o arquétipo `cavalo_leve` nasceu com a classe `montado` emprestada, escala e tinta
> próprias, e a peça virou a décima nona do repositório. Era o pior empréstimo do mapa, porque uma
> unidade de 4 de movimento aparecia como soldado a pé. A seção 17 conta a forma, a lâmina de pé
> que sumia a 2560 de largura, as duas correções que tiraram 36 triângulos e a prova. A suíte foi de
> 155 para 164 provas e a bateria de 7.104 para 7.113, e as tabelas das seções 4.2 e 5 já trazem os
> números novos: dezessete arquétipos, onze classes de altura e dezenove peças.

> **Décima atualização, mesma madrugada.** O trirreme e a galera deixaram de dividir o barco, e a peça
> nova substituiu o arquétipo em vez de nascer ao lado: o `barco` saiu do catálogo, o arquétipo `galera`
> entrou com a classe `naval` emprestada, escala e tinta próprias, e o repositório continua com dezenove
> peças, porque uma saiu e outra entrou. A seção 18 conta a forma, as cinco versões de casco e verga até
> caber no teto de 160 triângulos, a cor e a prova. A suíte foi de 164 para 167 provas e a bateria de
> 7.113 para 7.116, e as tabelas das seções 4.2 e 5 já trazem os números novos: dezessete arquétipos,
> onze classes de altura e dezenove peças.

> **Décima primeira atualização, mesma madrugada.** O drone de combate deixou de desenhar a asa do
> jato: o arquétipo `drone` nasceu com a classe `aereo` emprestada e tinta própria, e a peça virou a
> vigésima do repositório. A seção 20 conta a forma, as duas correções que tiraram 36 triângulos e
> puseram a base em 0, a captura que mede 64 por 35 pixels no lugar dos 63 por 38 do jato e a prova.
> A suíte foi de 183 para 189 provas e a bateria de 7.132 para 7.138, e as tabelas das seções 4.2 e
> 5 já trazem os números novos: dezoito arquétipos, onze classes de altura e vinte peças.

> **Décima segunda atualização, mesma madrugada.** O espadachim, o batedor, o fundibulário e o
> piqueiro deixaram de desenhar o guerreiro: nasceram quatro peças e o repositório foi de dezoito para
> vinte e dois arquétipos de unidade, com a base cobrindo vinte. A seção 24 conta a forma de cada uma,
> os dois estouros do teto de 160 triângulos, um causado por `sphere` e `torus` e outro pela pica que
> atravessava o tronco, as correções que couberam no fundibulário e no piqueiro, e a captura no mapa.
> A suíte foi de 220 para 239 provas, a bateria de 13.377 para 13.396, o autoteste de cena continua em
> 682 provas ok, e as tabelas das seções 4.2 e 5 já trazem os números novos: vinte e dois arquétipos,
> onze classes de altura e as quatro peças novas dentro do teto de 160 triângulos.

> **Décima terceira atualização, mesma madrugada.** A legião deixou de desenhar o guerreiro:
> nasceu `ferramentas/forma/legiao.forma`, a décima peça da conta de 1.122 triângulos da seção 4.1, e
> o catálogo passou a vinte e três arquétipos de unidade, com os 34 ids de `data/sim/unidades.json`
> desenhando malha própria e nenhum empréstimo de malha entre famílias. A seção 26 conta a forma, o
> escudo mais alto que largo, a crista de orelha a orelha e o pilo horizontal, a medida de 154
> triângulos e 89 vértices, a cor e a prova. A suíte foi de 239 para 243 provas e a bateria de 13.396
> para 13.401, o autoteste de cena continua em 682 provas ok, e as tabelas das seções 4.2 e 5 já
> trazem os números novos: vinte e três arquétipos, a legião dentro do teto de 160 triângulos e a
> conta das peças em 1.276 triângulos e 3.455 vértices.

## 1. Como foi medido

Três fontes, nesta ordem:

1. Leitura inteira de `scripts/modelos3d.gd` e `tools/teste_modelos.gd`, para saber como cada
   arquétipo vira cena: catálogo, `ARQUETIPO`, carregamento do GLB, `_pintar`, cache,
   `altura()`, `montar()` e o que a suíte já provava.
2. Leitura binária dos nove `.glb` pelo bloco JSON do glTF, sem o Godot: gerador, versão,
   nós, malhas, materiais, imagens e o `min`/`max` do accessor de posição, que é a caixa do
   arquivo. É a medida que diz se a peça nasce no chão e se algum arquivo é cópia de outro.
3. Medida pela própria suíte, agora impressa no log: a tabela `peca / arquivo x,y,z / jogo
   x,y,z / base / tri / vert / sup / classe`. "arquivo" é o GLB cru; "jogo" é a malha
   pintada com a escala por arquétipo do módulo.

Comando, um Godot por vez:

```
godot --headless --path . --script res://tools/teste_modelos.gd --quit-after 900
```

No dia, a chamada passou por `ferramentas/godot_travado.py` só para pegar a trava de instância
única, porque outra frente estava rodando a bateria ao mesmo tempo. O log ficou em
`logs/modelos3d.txt` da pasta de trabalho do agente, e o final dele é o que a seção 5 cita.

## 2. O que já estava certo (e agora tem prova)

A auditoria do arquivo achou quatro coisas boas, e todas viraram prova para não regredirem:

| o que | medido nas nove peças de então | prova |
|---|---|---|
| base em `y=0` no GLB | `min.y` de `0,0000` nas nove | `_conferir_arquivo` |
| metadado uniforme | gerador `forma-core 0.4`, glTF 2.0, um nó `forma_mesh`, uma malha `forma_mesh`, zero material, zero imagem | `_conferir_arquivo` |
| arquivos distintos | nove `md5` diferentes, nenhum GLB duplicado com nome trocado | `_conferir_arquivo` |
| sem material embutido | a malha pintada não carrega material de superfície; quem manda é `material_unico()` | `_conferir_arquivo` |

O pivô em `x` e `z` fica no centro do corpo e não no meio da caixa: braço, arco, lança e
mastro avançam para a frente, então a caixa cresce mais para um lado. Isso não é defeito de
pivô, é a peça de perfil, e o centro do corpo é o que faz o giro de 60 graus do hexágono
girar em volta da unidade e não em volta do arco.

## 3. Os três defeitos que a medida mostrou

### 3.1 A faixa única de altura não cobria classe nenhuma

O módulo cobrava a mesma faixa para tudo: `ALTURA_MINIMA := 0.40` e `ALTURA_MAXIMA := 0.85`,
mais `LARGURA_MAXIMA := 0.31` e `PROFUNDIDADE_MAXIMA := 0.63`. Com um teto só, o cerco de
0,468 e o lanceiro de 0,800 passavam pela mesma prova, e nada dizia que uma montaria tem de
ser mais alta que um soldado a pé. A prova existia, mas não cobrava proporção nenhuma entre
peças parecidas.

### 3.2 A montaria era do tamanho de um soldado a pé

Medido no arquivo: montado 0,798 de altura contra 0,800 do lanceiro, ou 99,75% dele. E mais
estreito que o soldado: 0,260 contra 0,294. No mapa, cavalo e cavaleiro somados liam como um
infante com outro chapéu, que é exatamente o que o pedido proibia.

### 3.3 O barco era um homem

Barco com 0,300 de largura, a mesma do soldado mais largo (0,294), e 0,612 de altura, logo
abaixo do lanceiro. Em caixa, o barco media 0,0782 de volume contra 0,0819 do arqueiro: o
navio ocupava menos espaço que um homem com arco. Um trirreme que não passa de um infante
deitado no hexágono não tem silhueta de navio.

## 4. A correção: classe, faixa e escala por arquétipo

Tudo em `scripts/modelos3d.gd`, na conversão, sem tocar em `.glb`:

| constante | o que passou a valer |
|---|---|
| `CLASSE` | um arquétipo por classe: combate, civil, montado, cercado, naval, cenário |
| `FAIXA_DE_ALTURA` | faixa de altura pintada por classe, em vez de 0,40 a 0,85 para tudo |
| `ENVELOPE` | largura e profundidade máximas por classe, em vez de 0,31 e 0,63 para tudo |
| `ESCALA_POR_ARQUETIPO` | montado 1,15 e barco 1,20, aplicados em `_pintar` antes de assentar a base |
| `_pintar` | emite `(ponto - Vector3(0, baixo, 0)) * escala`, então a caixa pintada já nasce no tamanho de jogo |

A escala fica no módulo e não no `.forma` por três motivos. O `.forma` é texto de autoria,
dono é arte, e reescrever a peça para ela ficar maior é modelagem, não conserto de conversão.
O módulo já é dono da proporção de jogo, do mesmo jeito que é dono da cor e do material. E
`altura()`, a barra de vida em `main.gd` e o autoteste de cena derivam da malha pintada,
então a escala entra uma vez e tudo que dependia da altura acompanha sem mudar quem chama.

### 4.1 Antes e depois medido

| peça | classe | antes larg/prof/alt | depois larg/prof/alt | fator |
|---|---|---|---|---|
| guerreiro | combate | 0,294/0,219/0,793 | igual | 1,00 |
| lanceiro | combate | 0,294/0,235/0,800 | igual | 1,00 |
| arqueiro | combate | 0,294/0,349/0,798 | igual | 1,00 |
| civil | civil | 0,294/0,265/0,766 | igual | 1,00 |
| montado | montado | 0,260/0,616/0,798 | 0,708/0,299/0,918 | 1,15 |
| cerco | cercado | 0,296/0,381/0,468 | 0,381/0,296/0,468 | 1,00 |
| barco, hoje galera | naval | 0,300/0,426/0,612 | 0,537/0,333/0,771 | 1,26 |
| arvore | cenário | 0,340/0,294/0,448 | igual | 1,00 |
| rocha | cenário | 0,271/0,286/0,200 | igual | 1,00 |

O que as razões passaram a valer, e o que a suíte cobra:

| razão | antes | depois | prova |
|---|---|---|---|
| montaria sobre o soldado a pé mais alto | 0,9975 | 1,147 | pelo menos 1,10 |
| barco sobre o soldado mais largo | 1,020 | 1,827 | pelo menos 1,15 |
| caixa do barco sobre a maior caixa de infante | 0,955 | 1,683 | pelo menos 1,50 |
| soldados a pé entre si | 0,788 a 0,807 | igual | dentro de 5% |
| civil sobre o soldado mais alto | 0,958 | igual | entre 0,90 e 1,00 |
| cerco sobre o soldado mais alto | 0,585 | igual | entre 0,50 e 0,75 |

Somando as nove peças, o custo não mudou: 1.122 triângulos e 3.366 vértices, os mesmos
números da fase 14. A escala não cria geometria, só multiplica posição. Com a legião, a décima peça
desta conta, a soma vai a 1.276 triângulos e 3.455 vértices: são 154 triângulos e 89 vértices da
peça nova sobre os 1.122 e 3.366 da fase 14 (seção 26).

### 4.2 Faixa e envelope por classe

| classe | peças | altura exigida | medido | envelope larg/prof | medido |
|---|---|---|---|---|---|
| combate | guerreiro, espadachim, batedor, fundibulário, piqueiro, lanceiro, arqueiro, mosquete, legião | 0,75 a 0,82 | 0,775 a 0,816 | 0,31/0,63 | 0,308/0,570 |
| civil | civil | 0,72 a 0,80 | 0,766 | 0,31/0,63 | 0,294/0,265 |
| montado | montado, cavalo_leve | 0,85 a 0,95 | 0,918 e 0,895 | 0,74/0,32 | 0,708/0,299 e 0,691/0,252 |
| cercado | cerco | 0,42 a 0,55 | 0,468 | 0,42/0,34 | 0,381/0,296 |
| naval | galera, veleiro | 0,70 a 0,80 | 0,740 e 0,794 | 0,56/0,36 | 0,538/0,341 e 0,510/0,214 |
| aéreo | aereo, helice, drone | 0,28 a 0,42 | 0,300, 0,312 e 0,298 | 0,60/0,46 | 0,550/0,420, 0,590/0,260 e 0,563/0,440 |
| blindado | blindado | 0,26 a 0,40 | 0,290 | 0,62/0,38 | 0,585/0,300 |
| elefante | elefante | 0,88 a 0,98 | 0,924 | 0,86/0,44 | 0,836/0,396 |
| carro | carro | 0,64 a 0,76 | 0,690 | 0,90/0,34 | 0,850/0,310 |
| mecha | mecha | 0,84 a 0,96 | 0,900 | 0,52/0,42 | 0,500/0,400 |
| canhao | canhao | 0,46 a 0,56 | 0,536 | 0,78/0,40 | 0,730/0,385 |
| cenário | arvore, rocha, fazenda, mina, serraria | 0,15 a 0,50 | 0,448, 0,200, 0,185, 0,220 e 0,200 | 0,45/0,40 | 0,415/0,347 |

A folga do envelope existe porque o hexágono tem 0,867 de apótema: o montado de 0,708 de largura
ocupa 0,354 para cada lado, 41% do apótema, a galera de 0,538 ocupa 0,269, 31%, e o carro de
guerra de 0,850 é a peça mais larga do mapa: 0,425 para cada lado, 49%. O elefante vinha sendo a
mais larga com 0,836, 48%. O mecha é o primeiro que não corre no eixo x: os 0,500 de largura são a
frente dele para a câmera, 0,250 para cada lado, 29% do apótema. O canhão de 0,730 é o segundo mais largo, atrás só do carro
de guerra: 0,365 para cada lado, 42% do apótema. Nenhuma peça encosta na
fronteira do tile.

Na cena a unidade é montada com escala 1,28 (`ESCALA_DA_UNIDADE` em `main.gd`), então a altura
de jogo fica: montado 1,175 no mundo, galera 0,947, veleiro 1,016, soldado 1,015, cerco 0,599,
elefante 1,183, carro 0,883, mecha 1,152, canhão 0,686, mosquete 0,992 e cavalo leve 1,146. A barra de vida
é posicionada em `altura() * 1,28 + 0,10`, portanto continua acima da peça mais alta sem
constante nova.

## 5. O que ficou provado

`tools/teste_modelos.gd` passou de 65 para 85 provas em 07/12/2026, para 88 no mesmo dia com a
leitura de lado, para 100 em 08/12/2026 com as duas peças aéreas, para 108 no mesmo dia com o
blindado, para 117 na mesma madrugada com o elefante de guerra, para 125 com o carro de guerra,
para 132 com o mecha, para 140 com o canhão, para 148 com o veleiro, para 155 com o mosquete,
para 164 com o cavalo leve, para 167 com a galera, para 183 com o voo das peças aéreas (seção 19),
para 189 com o drone de combate (seção 20), para 220 com a sombra do voo e as peças de melhoria
e de mata (seções 21 a 23), para 236 com as quatro peças de infantaria (seção 24) e para 240 com a
legião (seção 26). O `TOTAL_ESPERADO` é contrato: se uma prova abortar antes de contar, o total
denuncia. A conta desta seção fecha em 240 e a suíte medida em 09/12/2026 tem 243: as três provas de
diferença já faltavam na rodada da seção 24, quando a suíte tinha 239 e esta tabela fechava em 236.

| seção | provas | o que cobra |
|---|---|---|
| catálogo e cobertura | 10 | 26 ids da base, 8 exclusivas, os 34 ids de `ARQUETIPO` com GLB, todo arquétipo nos vinte e três com peça e a base coberta por vinte, id desconhecido devolve vazio |
| carga, cor e teto | 5 | uma superfície, cor de vértice, triângulo dentro do teto do papel |
| cor por normal | 4 | tampo mais claro que lateral, fundo escuro, faixa de time |
| cache e material | 6 | cache por arquétipo e cor, material único, sem material embutido |
| cor do dono | 5 | time A e B mudam a faixa e não o corpo |
| peça ausente | 4 | GLB que falta degrada sem estourar |
| cenário | 5 | árvore e rocha no MultiMesh, sem faixa de time |
| arquivo | 4 | md5 distintos, base do GLB em 0, um nó de desenho com o mesmo nome, malha pintada sem material |
| classe | 4 | todo arquétipo tem classe, unidades usam as onze classes, cenário tem a sua, toda classe tem faixa e envelope |
| escala | 37 | montaria, casco, soldados entre si, civil, cerco, as três unidades aéreas no arquétipo certo, as duas peças aéreas mais baixas e mais largas que o soldado, o blindado em arquétipo próprio, baixo e comprido como veículo, o elefante em arquétipo próprio, mais alto que o soldado e mais comprido que o cavalo, o carro de guerra em arquétipo próprio, entre o cerco e o soldado em altura e mais comprido que o cavalo, o mecha em arquétipo próprio, mais alto que o soldado e mais alto do que largo, o canhão em arquétipo próprio, mais largo que o cerco e mais alto que
o blindado, o veleiro em arquétipo próprio, mais alto que a galera e mais estreito que ela, o mosquete em arquétipo próprio, mais fundo do que largo e mais fundo que o guerreiro, o cavalo leve em arquétipo próprio, mais alto que o soldado, mais estreito e mais comprido em
relação à própria largura que o cavaleiro, e a galera em arquétipo próprio, mais baixa que o veleiro
e com a boca mais larga que ele |
| envelope | 92 | por classe: largura, profundidade, faixa de altura e base em 0 nas vinte e três unidades, base, tile e faixa de altura nas duas de cenário |
| leitura de lado | 11 | montaria, cavalo leve e carro de guerra 2,0x, canhão 1,8x, cerco 1,2x, galera e veleiro 1,5x, aéreo 1,2x, hélice 1,5x, blindado 1,2x e elefante 1,6x de largura sobre profundidade, para a peça não chegar de proa na tela |
| **total** | **240** | 189 da conta por linha com o voo e o drone, trinta e uma das seções 21 a 23 e vinte do envelope das cinco peças de infantaria (seções 24 e 26) |

A tabela medida sai no começo do log, de propósito: qualquer número deste documento tem
comando que o reproduz.

```
peca      arquivo x/y/z          jogo x/y/z             base   tri  vert  sup classe
guerreiro 0.294/0.793/0.219      0.294/0.793/0.219     0.0000  152  456   1   combate
lanceiro  0.294/0.800/0.235      0.294/0.800/0.235     0.0000  152  456   1   combate
arqueiro  0.294/0.798/0.349      0.294/0.798/0.349     0.0000  146  438   1   combate
mosquete  0.294/0.775/0.357      0.294/0.775/0.357     0.0000  144  432   1   combate
civil     0.294/0.766/0.265      0.294/0.766/0.265     0.0000  142  426   1   civil
montado   0.616/0.798/0.260      0.708/0.918/0.299     0.0000  156  468   1   montado
cavalo_leve 0.617/0.799/0.225      0.691/0.895/0.252     0.0000  146  438   1   montado
cerco     0.381/0.468/0.296      0.381/0.468/0.296     0.0000  140  420   1   cercado
galera    0.448/0.617/0.284      0.538/0.740/0.341     0.0000  150  450   1   naval
veleiro   0.405/0.630/0.170      0.510/0.794/0.214     0.0000  140  420   1   naval
arvore    0.340/0.448/0.294      0.340/0.448/0.294     0.0000   50  150   1   cenario
rocha     0.271/0.200/0.286      0.271/0.200/0.286     0.0000   36  108   1   cenario
```

Final do log, na execução verde:

```
provas: 167 | falhas: 0
TESTE DAS PEÇAS OK
```

## 6. O que continua esperando modelador

A escala resolveu proporção entre peças existentes, não cobertura de catálogo. A cobertura também
fechou, e a legião fechou a conta em 09/12/2026 (seção 26): nenhuma unidade do mapa desenha a
silhueta de outra família. Antes dela, o `trirreme` e a `galera` deixaram de dividir o barco
(seção 18). O barco não existe mais como peça: a galera tomou o arquétipo dele.

A família aérea saiu desta lista em 08/12/2026: jato e drone desenham `aereo`, helicóptero
desenha `helice` (seção 9), e o drone de combate saiu do jato depois, na seção 20: `drone` desenha a
asa reta com hélice impulsora. O carro de combate saiu junto, no mesmo dia: `blindado` desenha a
peça de esteira, casco e torre (seção 10). O elefante de guerra saiu logo depois, na mesma
madrugada: `elefante_de_guerra` desenha corpo, howdah, tromba e presa (seção 11). O carro de
guerra fechou a rodada: `carro_de_guerra` desenha cavalo, vara, caixote, condutor e duas rodas
(seção 12). O mecha saiu na sequência: `mecha` desenha o andarilho de quatro pernas, o corpo baixo e
a torre de comando (seção 13), e com ele a lista de silhueta emprestada ficou só com a catapulta, a
bombarda, a artilharia, as quatro unidades navais e a infantaria de arma de fogo. O canhão saiu na
mesma madrugada: `bombarda` e `artilharia` desenham a peça de tubo (seção 14). A vela redonda saiu em
seguida: `caravela` e `nau` desenham o veleiro de dois panos (seção 15), e a lista ficou só com a
infantaria de arma de fogo. A infantaria de arma de fogo saiu depois: `mosqueteiro`, `fuzileiro` e
`infantaria` desenham o mosquete (seção 16). A cavalaria saiu na mesma madrugada: `hussardo` e
`guarda_imperial` desenham o cavalo leve (seção 17). A galera fechou a lista: `trirreme` e `galera`
desenham a peça de remo e esporão (seção 18). A catapulta fica com a peça de braço de propósito,
porque é a única máquina de braço do catálogo. A cobertura aérea também fechou uma peça por
unidade: o drone deixou a asa do jato em 08/12/2026, na seção 20.

Para cada arquétipo, o que falta de arte de verdade, por camada:

| camada | situação hoje | o que o modelador entrega |
|---|---|---|
| silhueta | uma forma por arquétipo, já proporcional | forma própria por família de unidade, ainda low poly |
| ornamento | nenhum, a peça é lisa | elmo, escudo, vela, brasão, detalhe de casco |
| cor de civilização | resolvida por regra, faixa de time no alto | ornamento por civilização, se a direção pedir identidade além da cor |
| dano | só a barra de vida; a malha não muda com ferimento | segunda malha ou variação de vértice para unidade ferida |
| animação | nenhuma; a unidade é `MeshInstance3D` estático | clipe de andar, atacar e morrer, com esqueleto ou troca de malha |

Por que nada disso foi feito hoje: modelar é autoria, e a frente proibia arte nova. A fonte
`ferramentas/forma/*.forma` é texto versionado de dono arte, e reescrever a peça para mudar
silhueta é exatamente o que não cabia. O que cabia era entregar ao modelador o número que ele
precisa: base em `z=0` na fonte e `y=0` no GLB, alvo de largura e altura por classe da tabela
4.2, teto de 160 triângulos por unidade, sem textura e sem material (o teto virou 800 e a peça passou
a ter cor autoral em 09/12/2026, seção 27), e o comando de
conversão com `--strict`.

Em 08/12/2026 o dono liberou a autoria de peça para esta frente, e as três peças compridas
foram reescritas (seção 8). Depois disso a série foi até a seção 18, com nove peças novas, e a
lista de cobertura desta seção ficou vazia.

Quem for modelar precisa também saber que a escala de jogo multiplica a peça: uma montaria
nova com 0,80 de altura no arquivo vira 0,92 no jogo, e a prova de classe falha se ela sair
da faixa de 0,85 a 0,95. O mesmo vale para a galera em 1,20. Se arte preferir a peça maior no
arquivo e o fator menor no jogo, é decisão de arte, e a prova continua sendo o portão.

## 7. Riscos e dívidas registradas

- O `docs/estudio/02-arte.md` ainda traz a tabela da fase 14 com montado em 0,80 de altura e
  barco em 0,61, e o `docs/estudio/27-contrato-fase-14.md` ainda fala do envelope único de
  0,31, 0,63 e 0,40 a 0,85. Os dois estão fora do escopo desta frente e ficam desatualizados
  nesses números. Este documento é a medida vigente.
- `docs/estudio/05-backlog.md` e `docs/estudio/07-testes.md` citavam "teste_modelos ... 65"
  provas. Os dois foram atualizados em 08/12/2026 e o número agora é 189.
- A escala está na conversão, então o `.glb` continua no tamanho do autor. Quem olhar o
  arquivo no visualizador vê o barco de 0,426 de largura, não o de 0,537 do jogo.
- O `LEIA.md` passou a pedir a peça comprida deitada no eixo x, com o comprimento até 0,74, e
  o barco convertido fica com 0,537. A peça cabe no hexágono e no envelope de 0,56 da classe
  naval, mas o manual de autoria continua valendo para o arquivo: é a conversão que amplia.
- A suíte carrega GLB por `ResourceLoader`, então depende do cache de importação em
  `.godot`. Clone novo sem `--import` antes da suíte falha por recurso ausente, e não por
  peça errada. A bateria já roda `--import` primeiro; a suíte sozinha não.
- A dívida aérea virou cobertura em 08/12/2026: as três unidades aéreas têm arquétipo próprio
  e a suíte exige jato em `aereo`, helicóptero em `helice` e drone em `drone`, peça abaixo de 55% da
  altura do soldado e 50% mais larga que ele. Quem remapear para o arqueiro quebra a prova.
- O giro foi feito na fonte `.forma` e vale para as três peças compridas. Peça nova de outra
  família, como o elefante e como o carro de guerra, nasce na mesma convenção: comprida em x.

## 8. O giro das peças compridas (08/12/2026)

A queixa era de arte: as unidades em 3D estavam feias. A causa não era polígono de menos nem
cor, era o eixo em que a peça estava deitada.

### 8.1 O que a câmera faz

`scripts/camera_rig.gd` põe a câmera no lado **+z** (sul), com `pitch_deg = -52` e
`yaw_deg = 0`, e `scripts/main.gd:1016` monta a unidade sem `rotation`: nenhuma peça gira no
mundo. A convenção do `forma` é frente em **-y**, que chega no glTF como **+z**, o mesmo lado
da câmera. Então toda peça entrega a frente para a tela, sempre.

Isso está certo para um soldado, que é alto e estreito. Fica errado para peça comprida em y:
o comprimento aponta para a câmera, a profundidade se anula na projeção e a silhueta que
sobra é a seção transversal. Medido nas capturas de 2560x1440, recorte da unidade
selecionada:

| peça | lia como | o que estava escondido atrás do corpo |
|---|---|---|
| cavaleiro | soldado com chapéu | pescoço, cabeça e cauda do cavalo |
| trirreme | balde com mastro | proa, popa e o comprimento do casco |
| catapulta | caixa com uma tábua | o braço de lançamento era a tábua de frente |

### 8.2 A correção

O comprimento passou para o eixo **x**, que é o eixo da tela, e a frente continuou em -y:

- `montado.forma` e `cerco.forma` fecham com `| rot(0, 0, -90)`: a peça gira 90 graus no
  plano do chão, então a cabeça do cavalo vai para a esquerda e o braço do cerco aparece de
  perfil.
- `barco.forma` foi reescrito com as seções do casco ao longo de x (proa em x negativo), e o
  mastro, a verga e a vela continuam virados para a câmera, porque esses três são altos e
  finos e ganham com a frente.
- As três fecham com `| align(x, center, 0)` porque a cabeça do cavalo sobra para um lado: sem
  centralizar, a peça sai do centro do tile.

| peça | triângulos | larg/prof/alt no jogo | largura sobre profundidade | antes |
|---|---|---|---|---|
| montado | 156 | 0,708/0,299/0,918 | 2,37x | 0,42x |
| cerco | 140 | 0,381/0,296/0,468 | 1,29x | 0,78x |
| barco | 148 | 0,537/0,333/0,771 | 1,61x | 0,70x |

O custo em geometria não mudou: 156, 140 e 148 triângulos, os mesmos de antes do giro, e a
soma das nove peças continua em 1.122; com a legião, a décima peça da mesma conta, a soma vai a
1.276 triângulos e 3.455 vértices (seção 26).

### 8.3 O barco subiu de escala por causa da caixa

Com o casco deitado, a caixa do barco perdeu profundidade e caiu para 0,119 de volume. A prova
que exige 50% a mais que a maior caixa de infante (0,0818 do arqueiro) reprovou com 1,456x.
A escala do barco foi de 1,20 para 1,26: a altura vai a 0,771, ainda dentro da faixa naval de
0,70 a 0,80, e o volume a 0,138, que dá 1,68x. O envelope da classe naval subiu de 0,40/0,56
para 0,56/0,36, e o do montado de 0,32/0,72 para 0,74/0,32, o do cerco de 0,32/0,63 para
0,42/0,34.

### 8.4 A prova

`tools/teste_modelos.gd` ganhou três provas (`_conferir_leitura_de_lado`): montaria pelo menos
2,0x de largura sobre profundidade, cerco 1,2x e navio 1,5x. O mínimo é por peça porque o cerco
tem as rodas para os lados e é o menos comprido dos três. O total foi de 85 para 88 provas.

A orientação antiga reprova pelo número, não por opinião: com as medidas de 07/12/2026 a
montaria dava 0,42x contra o mínimo de 2,0x, o cerco 0,78x contra 1,2x e o barco 0,70x contra
1,5x.

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/montado.glb --render build/montado.png ferramentas/forma/montado.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
```

E a captura que o dono vê, com a unidade comprida no mapa:

```
<godot> --path . --shot=cap-giro-cavaleiro.png --unidade=cavaleiro
<godot> --path . --shot=cap-giro-trirreme.png --unidade=trirreme
<godot> --path . --shot=cap-giro-catapulta.png --unidade=catapulta
```

Na execução verde: `provas: 88 | falhas: 0`, bateria de 30 suítes com `suites com falha: 0`, e
a bateria de cena com `provas_ok=673 falhas=0`.

### 8.5 O que o giro não resolve

A silhueta das seis famílias sem peça própria (seção 6) continua a mesma: blindado desenha o
montado, mecha desenha o cerco, elefante e carro de guerra desenham o montado, e as quatro
famílias de navio desenham o mesmo casco. O giro deixou as três peças existentes legíveis; não
criou peça nova, ornamento, estado de dano nem animação. A família aérea saiu da lista na
seção 9.

## 9. As duas peças aéreas (08/12/2026)

Até este dia, jato, helicóptero e drone de combate desenhavam o arqueiro a pé: a ficha dizia
uma coisa e o mapa mostrava um soldado. A captura de 2560x1440 com `--unidade=jato` mostrou o
cartão "Jato, Força 36" ao lado de um soldado com capuz. Esta seção conta como as duas peças
foram desenhadas, medidas e provadas.

### 9.1 Duas peças, não três

O drone de combate ficou com a mesma peça do jato. O argumento não é economia de trabalho: os
três ids aéreos do catálogo caem em duas silhuetas de verdade, avião e helicóptero, e o drone
é a mesma família de asa do jato, como trirreme e galera são a mesma família de casco. Peça
própria para cada um dos 26 ids é o que a seção 6 já diz que não se faz por conversão.

### 9.2 O que cada peça desenha

As duas nasceram em `ferramentas/forma/`, no formato texto do `forma-3d` 0.4.1, e seguem a
convenção que o `LEIA.md` passou a exigir em 08/12/2026: comprimento no eixo x (a peça chega de
lado na tela), frente em -y, base em z=0 e fechamento com `| align(x, center, 0)`.

| peça | partes | o que é | vértices | triângulos | tamanho no jogo |
|---|---|---|---|---|---|
| aereo | 7 | fuselagem de perfil hexagonal, asa em delta, estabilizador, deriva, duas naceles | 80 | 156 | 0,550/0,300/0,420 |
| helice | 9 | cabine baixa, cauda comprida, deriva, mastro, duas pás em cruz, dois patins | 84 | 156 | 0,590/0,312/0,260 |

O jato é baixo e largo de propósito: 0,300 de altura contra 0,793 do guerreiro. A hélice tem as
pás em cruz, não em disco: um disco de rotor custaria um cilindro achatado de 32 lados e leria
como uma bolacha vista de cima, enquanto a cruz lê como hélice parada.

### 9.3 O teto de 160

> Em 09/12/2026 o dono subiu o teto por unidade de 160 para 800, depois da peça feita no Blender
> (seção 27). O texto abaixo continua sendo o registro de como o 160 foi usado até ali.

A primeira versão do jato mediu `V=118 F=232`, 72 triângulos acima do teto, mesmo com todas as
partes sendo prisma e caixa simples. A diferença é a união CSG: onde duas partes se atravessam,
o `forma` retriangula a interseção e os triângulos escondidos entram na conta. A correção foi
geométrica, não um `decimate`:

- perfil da fuselagem de 8 pontos para 6 (20 triângulos de `extrude2d` contra 28);
- asa de 6 pontos para 4 em delta (12 triângulos);
- estabilizador de 6 pontos para 4;
- duas naceles de `cyl(segs=6)` (20 triângulos cada) para `box` (12 cada);
- uma cabine em `box` que só existia para dar volume foi removida.

Resultado: 156 triângulos, 4 abaixo do teto, com as partes encostando sem se atravessar. As
duas peças ficam no mesmo 156 do montado, então a folga para detalhe novo é nenhuma: a próxima
modificação pede `segs=6`, `decimate` ou uma decisão medida de subir o `TETO_POR_UNIDADE`.

### 9.4 O que mudou no módulo

`scripts/modelos3d.gd` ganhou a classe `aereo` e dois arquétipos:

| constante | o que passou a valer |
|---|---|
| `CLASSE` | `"aereo": "aereo"` e `"helice": "aereo"`, a sexta classe |
| `FAIXA_DE_ALTURA` | `"aereo": Vector2(0.28, 0.42)`, a única faixa abaixo de 0,50 |
| `ENVELOPE` | `"aereo": Vector2(0.60, 0.46)` |
| `TINTA` | `"aereo": Color(0.040, 0.044, 0.052)` e `"helice": Color(0.058, 0.068, 0.058)` |
| `ARQUETIPO` | `jato` e `drone_de_combate` em `aereo`, `helicoptero` em `helice` |
| `ESCALA_POR_ARQUETIPO` | sem entrada nova: as duas peças já nascem no tamanho de jogo |

A faixa de altura é baixa porque a peça aérea é um planador chato de 0,30, e não porque ela não
pudesse subir. Até 08/12/2026 `main.gd:1016` montava toda unidade em `_unit_position(tile)`, sem
deslocamento em y; desde a seção 19 a classe aérea sobe na vista, com a constante
`DESLOCAMENTO_AEREO`, e o disco de sombra que acompanha o voo. A malha continua com a base em y=0.

### 9.5 A tinta teve de ser mais escura que a da infantaria

A primeira tinta medida foi `Color(0.086, 0.094, 0.106)`, dentro da faixa útil de 0.03 a 0.13,
e mesmo assim a peça saiu lavada no mapa. A causa é que quase toda face do avião é tampo, e o
tampo leva `FATOR_DE_TOPO` de 1,45: a peça inteira chega perto do branco no tile de areia.

| versão | tinta | luminância mediana da peça | contraste contra o tile (132,3) |
|---|---|---|---|
| infantaria do mesmo mapa, para comparar | 0.086 a 0.105 | 99 e 102 | 1,30 e 1,26 |
| aereo, primeira tinta | 0.086/0.094/0.106 | 141 | 1,06, peça mais clara que o próprio tile |
| aereo, tinta intermediária | 0.062/0.068/0.078 | 123 | 1,07 |
| aereo, tinta final | 0.040/0.044/0.052 | 103 | 1,25 |
| helice, primeira tinta | 0.082/0.096/0.084 | 99 | 1,30 |
| helice, tinta final | 0.058/0.068/0.058 | 84 | 1,50 |

A regra que fica: peça deitada e fina pinta no terço de baixo da faixa útil, porque a luz da
cena já a clareia por cima. As medianas foram medidas no recorte da unidade selecionada das
capturas de 2560x1440, contando só pixel de tom neutro, sem a barra de vida e sem o amarelo do
tile, e a comparação usa a mesma fórmula de contraste (luminância relativa com o 0,05 da
norma) em todas as linhas.

### 9.6 As provas

A suíte saiu de 88 para 100 provas, e nenhuma delas é de opinião:

| prova | o que exige | medido |
|---|---|---|
| mapeamento aéreo | jato e drone em `aereo`, helicóptero em `helice` | os três certos, e o drone saiu para `drone` na seção 20 |
| peça aérea baixa | no máximo 55% da altura do soldado mais alto | 0,300 e 0,312 contra 0,800 (37% e 39%) |
| peça aérea larga | ao menos 50% mais larga que o soldado | 0,550 e 0,590 contra 0,349 (1,58x e 1,69x) |
| leitura de lado | aereo 1,2x e helice 1,5x de largura sobre profundidade | 1,31x e 2,27x |
| envelope da classe | faixa de altura, largura e profundidade dentro do envelope | as duas dentro |

As três primeiras substituíram a prova de dívida aérea, que só declarava o problema. A leitura
de lado entrou de graça: `_conferir_leitura_de_lado` percorre `FOLGA_DE_LADO`, então incluir a
chave nova inclui a prova. A mutação confirma que o portão morde: com `aereo` em 3,0x a suíte
reprova com `FALHA: aereo chega de lado na tela, largura sobre profundidade (0.550 sobre 0.420
= 1.31x, minimo 3.00x)`, e o valor voltou para 1,2 depois da medida.

Execução verde de 08/12/2026: `provas: 100 | falhas: 0`, bateria de 30 suítes com 7.049 provas
e `suites com falha: 0`, bateria de cena com `provas_ok=673 falhas=0` e a linha nova "os vinte
e seis ids cabem em nove arquétipos (contados 9)".

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/aereo.glb --render build/aereo.png ferramentas/forma/aereo.forma
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/helice.glb --render build/helice.png ferramentas/forma/helice.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
```

E as duas capturas que o dono vê, com a unidade no mapa:

```
<godot> --path . --shot=cap-aereo-jato3.png --unidade=jato
<godot> --path . --shot=cap-aereo-helice2.png --unidade=helicoptero
```

### 9.7 O que as peças aéreas não resolvem

- O drone de combate desenhava a mesma asa do jato até 08/12/2026. A peça própria chegou na
  seção 20.
- O rotor continua parado, como em toda peça do catálogo: uma pose só, sem animação. A altitude e
  a sombra no tampo entraram em 08/12/2026, na seção 19.
- A folga no teto é de 4 triângulos nas duas peças e no montado. Detalhe novo hoje exige
  `decimate` ou subir o teto com medida.

## 10. O blindado (08/12/2026)

O carro de combate era a mentira mais visível do catálogo: `scripts/modelos3d.gd` mandava o id
`blindado` para o arquétipo `montado`, então uma unidade da era contemporânea aparecia no mapa
como um cavalo com cavaleiro. A peça nova é a décima do mapa e abre a sétima classe.

### 10.1 A forma

`ferramentas/forma/blindado.forma` monta sete partes: duas esteiras, uma barriga, um casco
extrudado, uma torre extrudada e o canhão. Custo medido: **136 triângulos** e 408 vértices,
contra o teto de 160 por unidade.

| parte | forma | por que está lá |
|---|---|---|
| esteira direita e esquerda | `box` de 0,50 x 0,080 x 0,130 | a esteira de perfil é o que faz a peça ler como veículo rastreado |
| barriga | `box` de 0,40 x 0,150 x 0,060 em z=0,045 | sem ela a peça lia como tampo de mesa com duas pernas |
| casco | `extrude2d` de seis pontos, 0,48 de comprimento | a frente inclinada tira o tampo grande e chapado que a luz estoura |
| torre | `extrude2d` de cinco pontos, 0,20 de comprimento | a torre é mais estreita que o casco, recuada 0,03, e o teto dela é inclinado |
| canhão | `cyl` de seis lados, raio 0,020 e comprimento 0,230 no eixo x | é o que aponta a peça para a frente na tela |

A regra de orientação foi respeitada: a peça corre em **x**, com 0,585 de comprimento, porque a
câmera olha do sul com giro zero e peça comprida em y chega de proa. A expressão termina em
`| align(x, center, 0)`.

### 10.2 A medida

| o que | exigido | medido |
|---|---|---|
| altura da classe `blindado` | 0,26 a 0,40 | 0,290 |
| envelope de largura e profundidade | 0,62 e 0,38 | 0,585 e 0,300 |
| base em z=0 | 0,000 | 0,000 |
| leitura de lado, largura sobre profundidade | pelo menos 1,2x | 1,95x |
| triângulos | no máximo 160 | 136 |

### 10.3 A cor

A tinta entrou no terço de baixo da faixa útil, pela mesma razão das peças aéreas: o blindado é
baixo e quase toda a superfície dele pega luz por cima. Medido na captura de 2560x1440, no
recorte da unidade selecionada, sem a barra de vida e sem o amarelo do tile:

| versão | tinta | luminância mediana | contraste contra o tile (177,7) | contraste contra a grama (95,5) |
|---|---|---|---|---|
| primeira | 0.070/0.078/0.058 | 91,3 | 1,83 | 1,04 |
| segunda, que fica | 0.055/0.062/0.048 | 83,0 | 1,99 | 1,13 |
| terceira, descartada | 0.040/0.045/0.034 | 72,7 | 2,23 | 1,27 |

A terceira ficou escura demais para o resto do catálogo, onde a infantaria mede 99 a 102, então
vale a segunda. A peça não vira silhueta preta e continua lendo sobre grama e sobre o tile
amarelo da cidade.

### 10.4 A prova

A suíte foi de 100 para 108 provas:

| prova | o que exige | medido |
|---|---|---|
| mapeamento | `blindado` em arquétipo próprio | `blindado` |
| peça baixa | no máximo 55% da altura do soldado | 0,290 contra 0,800 (36%) |
| peça comprida | ao menos 50% mais larga que o soldado | 0,585 contra 0,349 (1,68x) |
| leitura de lado | 1,2x de largura sobre profundidade | 1,95x |
| envelope da classe | faixa de altura, largura e profundidade dentro | dentro |

A mutação confirma que o portão morde: com o mapeamento de volta em `montado` a suíte reprova
com `FALHA: o blindado desenha peça própria em vez do cavalo (achado montado)`, mais as falhas
de contagem e de faixa de altura, e o valor voltou para `blindado` depois da medida.

Execução verde daquela frente, de 08/12/2026: `provas: 108 | falhas: 0`, bateria de 30 suítes com 7.057 provas
e `suites com falha: 0`, bateria de cena com `provas_ok=673 falhas=0` e a linha nova "os vinte
e seis ids cabem em dez arquétipos (contados 10)".

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/blindado.glb --render build/blindado.png ferramentas/forma/blindado.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=cap-blindado-final.png --unidade=blindado
```

### 10.5 O que o blindado não resolve

- O carro de guerra continua desenhando o cavalo, e o mecha, a catapulta, a bombarda e a
  artilharia continuam desenhando o cerco. O elefante de guerra saiu dessa lista na seção 11. A
  lista do que ainda empresta silhueta está na seção 6.
- Não há recuo de canhão, torre girando nem esteira animada: a peça é estática como as outras.
- A folga no teto é de 24 triângulos, então detalhe novo ainda cabe sem `decimate`.

## 11. O elefante de guerra (08/12/2026)

O elefante de guerra era a segunda mentira da mesma família. O id `elefante_de_guerra` é a
exclusiva da Índia, substitui o `cavaleiro`, e aparecia no mapa como o mesmo cavalo com cavaleiro
que o blindado desenhava. A peça nova é a décima terceira do repositório e abre a oitava classe de
altura.

### 11.1 A forma

`ferramentas/forma/elefante.forma` monta onze partes: corpo, duas patas largas, cabeça, duas
orelhas, tromba, duas presas, howdah e torre. Custo medido: **152 triângulos** e 456 vértices,
contra o teto de 160 por unidade.

| parte | forma | por que está lá |
|---|---|---|
| corpo | `extrude2d` de sete pontos, 0,26 de espessura em y | lombo e garupa em curva, não tampo chapado: a luz da cena dá fator 1,45 em face horizontal e caixa grande no lombo estoura |
| patas | duas `box` de 0,13 x 0,22 x 0,36 em z=0 | duas caixas que atravessam a largura leem como quatro patas de lado e custam 24 triângulos menos que quatro colunas |
| cabeça | `box` de 0,20 x 0,30 x 0,26 em z=0,34 | mais larga que o corpo de 0,26, e é o que separa elefante de cavalo visto de cima |
| orelhas | duas `box` de 0,18 x 0,05 x 0,20 em z=0,40 | placas nas laterais da cabeça alargam a cabeça no alto, que é a silhueta de orelhão |
| tromba | `box` de 0,12 x 0,13 x 0,40 a partir de z=0,12 | cai à frente da pata dianteira e termina 0,12 acima do chão |
| presas | duas `box` de 0,24 x 0,05 x 0,05 em z=0,30, em y de mais e menos 0,10 | o par de barras claras à frente da cabeça |
| howdah e torre | `box` de 0,28 x 0,34 x 0,04 em z=0,66 e de 0,18 x 0,22 x 0,14 em z=0,70 | o carregamento no lombo é o que separa elefante de guerra de animal grande |

A peça corre em **x**, com 0,76 de comprimento, pela mesma razão do montado e do blindado: a câmera
olha do sul com giro zero, e o perfil de elefante (lombo alto, cabeça baixa, tromba caindo) só lê
como elefante de lado. A expressão termina em `| align(x, center, 0)`.

A primeira versão tinha tromba de 0,10 e nenhuma orelha, e a captura no jogo mostrou o problema: no
tamanho em que a peça aparece na tela, a tromba de 0,10 de largura sumia e o bicho lia como caixa
com pernas. A revisão engrossou a tromba para 0,12, tirou o pé dela do chão, porque encostada ela
lia como quinta pata, e acrescentou as duas orelhas. A união das onze partes dá 232 triângulos
crus, com as retalhadas que o booleano deixa, e o `decimate(0.66)` fecha em 152 sem mexer no volume
(0,082).

O que é fino na peça, e fica dito: as orelhas passam só 0,03 para fora da cabeça e a tromba tem
0,12 de espessura. De cima as orelhas leem, de lado a tromba lê, e nenhuma das duas sobrevive a um
zoom menor que o da câmera atual. Orelha dobrada e presa curva pedem modelador, não `decimate`.

### 11.2 A medida

| o que | exigido | medido |
|---|---|---|
| altura da classe `elefante` | 0,88 a 0,98 | 0,924 |
| envelope de largura e profundidade | 0,86 e 0,44 | 0,836 e 0,396 |
| base em z=0 | 0,000 | 0,000 |
| leitura de lado, largura sobre profundidade | pelo menos 1,6x | 2,11x |
| triângulos | no máximo 160 | 152 |

O arquétipo `elefante` tem escala 1,10 em `ESCALA_POR_ARQUETIPO`, então o arquivo de 0,76 de
comprimento chega ao jogo com 0,836, e 0,84 de altura chega com 0,924, um pouco acima do cavalo,
que mede 0,918. É a peça mais larga do mapa: 0,418 para cada lado do centro, 48% do apótema de
0,867.

### 11.3 A cor

A tinta entrou no terço de baixo da faixa útil, como no blindado: o elefante é quase todo lombo e
lateral grande, e a luz da cena clareia tampo. Medido na captura de 2560x1440, no recorte da
unidade, sem a barra de vida e sem o amarelo do tile: a primeira tinta testada,
`0.078/0.074/0.064`, deu 1,82:1 contra o tile amarelo, abaixo do padrão de 1,99 que o catálogo
pratica desde o blindado. A tinta final, `0.062/0.058/0.050`, mede 82,1 de luminância mediana
contra 176,9 do tile, 2,00:1, e 1,15:1 contra a grama de 96,2, o mesmo patamar da infantaria, que
mede 99 a 102.

### 11.4 A prova

A suíte foi de 108 para 117 provas, nove delas com o elefante: uma de catálogo, quatro de envelope,
três de escala e uma de leitura de lado.

| prova | o que exige | medido |
|---|---|---|
| mapeamento | `elefante_de_guerra` em arquétipo próprio | `elefante` |
| peça alta | ao menos 10% mais alta que o soldado a pé | 0,924 contra 0,800 (1,16x) |
| peça comprida | ao menos 10% mais comprida que o cavalo | 0,836 contra 0,708 (1,18x) |
| leitura de lado | 1,6x de largura sobre profundidade | 2,11x |
| envelope e faixa | largura, profundidade, altura e base em 0 | dentro |

A primeira execução da suíte saiu vermelha com 116 provas e 2 falhas, porque a prova de catálogo
ainda cobrava dez arquétipos para o mapa inteiro e o `TOTAL_ESPERADO` ainda era 108. A prova foi
separada em duas, uma para a base cobrindo dez arquétipos e outra para o mapa cobrindo onze, e o
total foi para 117.

Execução verde de 08/12/2026, 01h44: `provas: 117 | falhas: 0`, bateria de 30 suítes com 7.066
provas e `suites com falha: 0`, e `--autotest` com `provas_ok=673 falhas=0` e a linha "os vinte e
seis ids cabem em onze arquétipos (contados 11)".

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/elefante.glb --render build/elefante.png ferramentas/forma/elefante.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=cap-elefante6.png --unidade=elefante_de_guerra
```

A captura não leva `--partida-nova`: com esse argumento o jogo abre a tela de escolha de líder e a
foto sai da tela errada.

### 11.5 O que o elefante não resolve

- O mecha, a catapulta, a bombarda e a artilharia continuam desenhando o cerco, e as quatro
  unidades navais ainda desenhavam o barco. A lista do que ainda emprestava silhueta está na seção 6,
  e a seção 18 fechou o que sobrava.
- A tromba é uma caixa reta e as presas são barras retas: não há orelha dobrada nem presa curva.
- Não há marcha, orelha batendo nem tromba animada: a peça é estática como as outras.
- A folga no teto é de 8 triângulos, então detalhe novo ainda cabe sem `decimate`.
## 12. O carro de guerra (08/12/2026)

O carro de guerra era a terceira mentira da mesma família. O id `carro_de_guerra` é a exclusiva do
Egito, substitui o `batedor` (22 de força, 9 de ataque, 1 de alcance, 3 de movimento, era medieval),
e aparecia no mapa como o mesmo cavalo com cavaleiro que o blindado e o elefante desenhavam. A peça
nova é a décima quarta do repositório e abre a nona classe de altura.

### 12.1 A forma

`ferramentas/forma/carro.forma` monta doze partes: duas rodas de seis lados, caixote, condutor,
cabeça do condutor, vara, corpo do cavalo, duas patas, pescoço, cabeça do cavalo e a união. Custo
medido: **154 triângulos** e 462 vértices, contra o teto de 160 por unidade.

| parte | forma | por que está lá |
|---|---|---|
| rodas | `cyl(0.18, 0.05, segs=6, axis=y)`, uma em y de 0,13 e outra em y de -0,13 | a roda de perfil é o que faz a peça ler como carro: sem ela o conjunto é cavalo com caixa |
| caixote | `extrude2d` de quatro pontos, 0,34 x 0,18, de z=0,28 a z=0,44 | a caçamba em prancha, mais estreita que o eixo das rodas para a roda aparecer de lado |
| condutor | `box` de 0,11 x 0,11 x 0,18 em z=0,44 | o homem de pé na caçamba separa o carro do cavaleiro; no cavaleiro a massa vertical fica sobre o cavalo |
| cabeça do condutor | `box` de 0,10 x 0,09 x 0,07 em z=0,62 | fecha a figura do condutor e leva a peça a 0,69 de altura |
| vara | `box` de 0,36 x 0,04 x 0,04 em z=0,32 | a lança que liga o caixote ao cavalo desenhada como peça, e não como vão |
| corpo do cavalo | `box` de 0,28 x 0,13 x 0,17 em z=0,31 | menor que o corpo do `montado`, de 0,24 x 0,30 x 0,18, porque aqui o cavalo é animal de tração |
| patas | duas `box` de 0,06 x 0,12 x 0,31 em z=0 | duas caixas atravessando a largura leem como quatro patas de lado |
| pescoço e cabeça do cavalo | `box` de 0,10 x 0,10 x 0,22 em z=0,46 e `box` de 0,18 x 0,08 x 0,09 em z=0,60 | duas caixas em L; perfil extrudado fino some na distância de jogo |

A peça corre em **x**, com 0,85 de comprimento, pela mesma razão do montado, do blindado e do
elefante: a câmera olha do sul com giro zero, e o perfil de carro (cavalo à frente, roda no meio,
caixote atrás) só lê de lado. A expressão termina em `| align(x, center, 0)`.

Três decisões vieram da captura no jogo, e não do desenho de gabinete:

1. O caixote passa da roda de propósito. Na primeira versão o caixote era mais baixo que a roda e o
   conjunto virava uma torre só na tela.
2. O caixote é mais estreito que o eixo: 0,18 contra 0,31. Com o caixote da largura do eixo, a roda
   ficava embutida na caixa e a peça perdia a leitura de roda.
3. A cabeça do condutor tem 0,10 de lado, e não 0,07. Com 0,07 o `decimate` colapsava a caixa num
   bico de vela inclinado, visível no render de quatro vistas; com 0,10 a caixa sobrevive.

A união das doze partes dá 186 triângulos crus, com as retalhadas que o booleano deixa. O
`decimate(0.82)` fecha em 154 e deixa 6 de folga sob o teto.

O que é fino na peça, e fica dito: as rodas são disco de seis lados, não toro, e não têm raio
desenhado. O condutor é uma caixa com outra caixa em cima, sem braço nem rédea. Não há cauda no
cavalo nem arreio. De lado a peça lê, e é isso que a distância de jogo pede; detalhe de raio e rédea
pede modelador, não `decimate`.

### 12.2 A medida

| o que | exigido | medido |
|---|---|---|
| altura da classe `carro` | 0,64 a 0,76 | 0,690 |
| envelope de largura e profundidade | 0,90 e 0,34 | 0,850 e 0,310 |
| base em z=0 | 0,000 | 0,000 |
| leitura de lado, largura sobre profundidade | pelo menos 2,0x | 2,74x |
| triângulos | no máximo 160 | 154 |

A classe `carro` não tem entrada em `ESCALA_POR_ARQUETIPO`: o arquivo entra no jogo com a escala que
já tem. De 0,69 de altura contra 0,599 do cerco e 0,800 do soldado a pé, ele fica entre os dois, que
é o lugar de um veículo leve antigo. A largura de 0,850 o faz a peça mais larga do mapa, 0,425 para
cada lado do centro, 49% do apótema de 0,867, um ponto acima do elefante.

### 12.3 A cor

A tinta entrou no terço de baixo da faixa útil, como no blindado e no elefante, e por um motivo
medido: o carro tem muito tampo (teto do caixote, lombo do cavalo, topo das patas) e tampo leva
fator 1,45. A tinta final, `0.055/0.052/0.046`, mede 79,3 de luminância mediana contra 177,7 do tile
amarelo, 2,07:1, acima do padrão de 1,99 do catálogo, e 1,17:1 contra a grama de 95,6, o mesmo
patamar da infantaria.

### 12.4 A prova

A suíte foi de 117 para 125 provas, oito delas com o carro: quatro de envelope, três de escala e uma
de leitura de lado. A prova de catálogo que contava dez arquétipos para a base continua em dez; o
mapa passou a contar doze, e `main.gd` passou a exigir doze arquétipos na cena.

| prova | o que exige | medido |
|---|---|---|
| mapeamento | `carro_de_guerra` em arquétipo próprio | `carro` |
| peça entre cerco e soldado | mais alto que a máquina de cerco e mais baixo que o soldado a pé | 0,690 entre 0,599 e 0,800 |
| peça comprida | ao menos 10% mais comprida que o cavalo | 0,850 contra 0,708 (1,20x) |
| leitura de lado | 2,0x de largura sobre profundidade | 2,74x |
| envelope e faixa | largura, profundidade, altura e base em 0 | dentro |

Execução verde de 08/12/2026, 02h: `provas: 125 | falhas: 0`.

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/carro.glb --render build/carro.png ferramentas/forma/carro.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=cap-carro.png --unidade=carro_de_guerra
```

A captura não leva `--partida-nova`, pela mesma razão da seção 11: com esse argumento o jogo abre a
tela de escolha de líder.

### 12.5 O que o carro não resolve

- O mecha, a catapulta, a bombarda e a artilharia continuam desenhando o cerco, e as quatro unidades
  navais ainda desenhavam o barco. A lista está na seção 6, e a seção 18 fechou o que sobrava.
- A roda não tem raio nem cubo desenhado, e o condutor não tem braço nem rédea.
- Não há cauda, arreio nem roda girando: a peça é estática como as outras.
- De perto o lado escuro do caixote encosta no lado escuro da roda e as duas massas se juntam. Em
  100 pixels de tela a roda lê pelo contorno de baixo; a separação cheia pede cor por face, que o
  catálogo não tem.

## 13. O mecha (08/12/2026)

O id `mecha`, da era do futuro, desenhava a máquina de cerco. É a unidade mais cara do catálogo, 420 de
produção e 42 de força, e só aparece no fim da partida: emprestar a catapulta fazia a peça mais nova do
jogo parecer a mais velha.

### 13.1 A forma

O primeiro desenho foi um humanoide de frente, com dois pés, tronco trapezoidal, dois ombros, canhão,
cabeça e viseira. Ele foi para o mapa antes de entrar no repositório, e a captura de 08/12/2026
(`cap-mecha1.png`) mostrou por que não servia: a câmera olha do sul com 52 graus de inclinação, então a
peça é lida pelo tampo, e não pela frente. Um humanoide visto de cima vira telhados empilhados, sem
silhueta, e o pior: os ombros, o peito e a cabeça ficam todos acima de 0,58 da altura, que é onde a cor
do dono entra, então a peça inteira saía de um verde chapado.

O segundo desenho abriu as pernas para os cantos, mas manteve o corpo alto. De cima já apareciam quatro
pés, só que o tampo do corpo, com 0,26 por 0,22, caía inteiro dentro da faixa de time e a leitura era um
telhado verde com quatro postes (`cap-mecha2.png`).

O desenho que ficou é um andarilho com quinze partes: quatro pés de 0,14 nos cantos, quatro pernas retas,
corpo de 0,26 por 0,22 e 0,18 de altura, torre central, dois motores laterais, cabeça e viseira. O corpo
termina em 0,52, logo abaixo da faixa de time, então pernas e corpo ficam na tinta escura de metal e só
a torre, os motores, a cabeça e a viseira pegam a cor do dono. De cima se lê quatro pés escuros abertos,
um corpo escuro e um bloco colorido no meio: é a única planta assim no catálogo, porque todas as outras
peças são compridas num eixo só.

O perfil foi descartado antes de medir, e não por orçamento: uma peça comprida no eixo x repete a
planta do cavalo, massa alta no meio e patas embaixo, que é a leitura que o carro de guerra já usa. A
decisão foi por quatro pernas e não duas porque duas pernas vistas de cima são dois postes e nada mais.

### 13.2 A medida

| o que | exigido | medido |
|---|---|---|
| altura da classe `mecha` | 0,84 a 0,96 | 0,900 |
| envelope de largura e profundidade | 0,52 e 0,42 | 0,500 e 0,400 |
| base em z=0 | 0,000 | 0,000 |
| triângulos | no máximo 160 | 158 |

A classe `mecha` não tem entrada em `ESCALA_POR_ARQUETIPO`: o arquivo entra no jogo com a escala que já
tem, 1,152 no mundo. De 0,900 de altura ele é a terceira peça mais alta do catálogo, atrás do elefante
de 0,924 e do montado de 0,918, e fica 1,13x acima do soldado a pé. A largura de 0,500 é a frente da
peça para a câmera, e não o comprimento: 0,250 para cada lado, 29% do apótema de 0,867, então sobra
espaço no tile.

### 13.3 A cor

A tinta entrou no terço de baixo da faixa útil, como no blindado, no elefante e no carro, mas aqui a
primeira tentativa ficou clara demais: `0.060/0.058/0.052` mediu 84,5 de luminância mediana contra 177,0
do tile amarelo, 1,95:1, abaixo do padrão de 1,99 do catálogo. A tinta final, `0.056/0.054/0.048`, mede
82,4 contra 177,0, 1,99:1, e 1,14:1 contra a grama de 95,5. O motivo de a peça clarear é o tanto de
tampo: o tampo do corpo, o da torre, o dos motores e o dos pés levam fator 1,45.

### 13.4 A prova

A suíte foi de 125 para 132 provas, sete delas com o mecha: quatro de envelope e três de escala. A prova
de catálogo que contava dez arquétipos para a base passou a contar onze, porque o mecha é o primeiro id
da base que sai do arquétipo emprestado e vira arquétipo próprio; o mapa passou a contar treze, e
`main.gd` passou a exigir treze arquétipos na cena.

| prova | o que exige | medido |
|---|---|---|
| mapeamento | `mecha` em arquétipo próprio | `mecha` |
| peça alta | ao menos 10% mais alta que o soldado a pé | 0,900 contra 0,800 (1,13x) |
| peça vertical | ao menos 1,5x mais alta do que larga | 0,900 contra 0,500 (1,80x) |
| envelope e faixa | largura, profundidade, altura e base em 0 | dentro |

Execução verde de 08/12/2026, 02h32: `provas: 132 | falhas: 0`. A bateria completa fechou em **30
suítes, 7.081 provas e 0 falhas**, e a de cena, `--autotest`, em 673 provas, com a linha `os vinte e
seis ids cabem em treze arquétipos (contados 13)`.

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/mecha.glb --render build/mecha.png ferramentas/forma/mecha.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=cap-mecha.png --unidade=mecha
```

A captura não leva `--partida-nova`, pela mesma razão das seções 11 e 12: com esse argumento o jogo abre
a tela de escolha de líder.

### 13.5 O que o mecha não resolve

- A catapulta continua desenhando o cerco, que é a única máquina de braço do catálogo. As quatro
  unidades navais ainda desenhavam o barco quando esta peça entrou, e a seção 18 fechou o mapa.
- Não tem canhão. O envelope de 0,52 de largura e 0,42 de profundidade não tem folga para um tubo para
  a frente nem para o lado, e aumentar o envelope para caber arma faria a peça encostar na fronteira do
  tile.
- As pernas são caixas retas, sem joelho, e os pés não têm dedo nem garra.
- De perto o corpo e as pernas se juntam numa massa escura só; em 100 pixels de tela quem separa é o
  tampo colorido da torre.
- Não há enfeite, estado de dano nem animação, como em todas as peças.

## 14. O canhão (08/12/2026)

Os ids `bombarda`, da era renascentista, e `artilharia`, da industrial, desenhavam o cerco, a mesma
máquina da catapulta. A bombarda custa 150 e tem 22 de força; a artilharia custa 240, tem 30 de força e
é a única unidade do catálogo com alcance 3. As duas são armas de tubo, e o cerco é uma arma de braço:
o empréstimo fazia a pólvora parecer catapulta até a era industrial.

### 14.1 A forma

A primeira tentativa foi um tubo deitado sobre uma carreta, com duas rodas de 0,15 de raio nas pontas
do eixo, e ela foi para o mapa antes de entrar no repositório. A captura de 08/12/2026
(`cap-canhao1.png`) mostrou o problema: com o tubo deitado no chão, a câmera de 52 graus vê o tampo de
um cilindro, que é uma faixa comprida e fina, e a peça inteira virava um risco verde sobre um caixote
escuro.

A segunda tentativa só aumentou as rodas, de 0,15 para 0,17 de raio, e manteve o tubo deitado
(`cap-canhao2.png`, `cap-canhao3.png` é a versão que ficou). As rodas ganharam presença, mas
continuaram escuras e o tubo continuou uma faixa. A comparação que decidiu foi a captura da catapulta
no mesmo tile, com a mesma câmera e o mesmo zoom (`cap-catapulta1.png`): o cerco lê porque o braço
sobe na diagonal, e uma peça de tubo tem de fazer o mesmo.

O desenho que ficou eleva o tubo em 20 graus. A boca aparece de frente como um disco de 0,156 de
diâmetro e o tubo lê na diagonal, como o braço da catapulta. São sete partes: duas rodas de 0,170 de
raio com 0,045 de espessura nas pontas do eixo, eixo de 0,295 por 0,070, carreta de 0,185 por 0,250,
tubo de oito lados com 0,400 de comprimento e 0,110 de diâmetro, boca de 0,156 e berço. O tubo nasce
dentro da carreta, e não apoiado nela: é a única travessia da peça, e ela custa retalho na união
booleana. Todas as outras partes só se tocam.

A planta de cima é um T deitado: o eixo com as duas rodas forma a barra, e o tubo sai do meio dela em
diagonal. É a única peça do catálogo com o eixo atravessado no tampo. A catapulta continua com a peça
de braço, e as duas famílias de cerco passam a existir no mapa.

### 14.2 A medida

| o que | exigido | medido |
|---|---|---|
| altura da classe `canhao` | 0,46 a 0,56 | 0,536 |
| envelope de largura e profundidade | 0,78 e 0,40 | 0,730 e 0,385 |
| base em z=0 | 0,000 | 0,000 |
| triângulos | no máximo 160 | 144 |

A classe `canhao` também não tem entrada em `ESCALA_POR_ARQUETIPO`: a peça entra no jogo com os 0,536
de altura do arquivo, 0,686 no mundo. É a segunda peça mais larga do catálogo, atrás só do carro de
guerra de 0,850: 0,365 para cada lado, 42% do apótema de 0,867, então sobra espaço no tile. A razão de
1,90 entre largura e profundidade é o que a prova de leitura de lado cobra, com piso de 1,8: o canhão é
comprido, mas não chega de proa na tela.

### 14.3 A cor

A tinta entrou no terço de baixo da faixa útil, como no blindado, no elefante, no carro e no mecha:
`0.058/0.056/0.046` mede 81,4 de luminância mediana contra 177,7 do tile amarelo, **2,02:1**, e 1,15:1
contra a grama de 95,5, dentro do padrão de 1,99 a 2,07 do catálogo. A faixa de time começa em 0,58 da
altura, 0,311, então carreta, eixo e a metade de baixo das rodas ficam na tinta escura, e o tubo, a
boca e o topo das rodas pegam a cor do dono. De perto são duas massas: um tubo verde na diagonal e um
par de rodas escuras em volta dele.

### 14.4 A prova

A suíte foi de 132 para 140 provas, oito delas com o canhão: quatro de envelope, uma de leitura de lado
e três de escala. A prova de catálogo que contava onze arquétipos para a base passou a contar doze,
porque o canhão é o segundo id da base que sai do arquétipo emprestado e vira arquétipo próprio; o
mapa passou a contar catorze, e `main.gd` passou a exigir catorze arquétipos na cena.

| prova | o que exige | medido |
|---|---|---|
| mapeamento | `bombarda` e `artilharia` no arquétipo `canhao` | `canhao` e `canhao` |
| peça comprida | ao menos 1,20x mais larga que o cerco | 0,730 contra 0,381 (1,92x) |
| altura de veículo | mais alta que o blindado e mais baixa que o soldado | 0,536 entre 0,290 e 0,800 |
| lado na tela | ao menos 1,8x mais larga do que funda | 0,730 contra 0,385 (1,90x) |
| envelope e faixa | largura, profundidade, altura e base em 0 | dentro |

Execução verde de 08/12/2026, 02h56: `provas: 140 | falhas: 0`. A bateria completa fechou em **30
suítes, 7.089 provas e 0 falhas**, e a de cena, `--autotest`, em 673 provas, com a linha `os vinte e
seis ids cabem em catorze arquétipos (contados 14)`.

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/canhao.glb --render build/canhao.png ferramentas/forma/canhao.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=cap-canhao.png --unidade=bombarda
```

A captura não leva `--partida-nova`, pela mesma razão das seções 11, 12 e 13: com esse argumento o jogo
abre a tela de escolha de líder.

### 14.5 O que o canhão não resolve

- A catapulta continua desenhando o cerco, e a catapulta é a última peça de braço do catálogo: ela não
  divide mais o desenho com ninguém, mas também não tem par.
- Não tem cangalha, cavalo nem criado: a peça anda sozinha, como todas as outras.
- O tubo é um cilindro de oito lados com um anel de boca; não tem anel de reforço no meio nem alma
  aberta, porque a boca é um tampo e não um furo.
- As rodas são discos de seis lados, sem raio e sem aro, como as do carro de guerra.
- Não há recuo, fumaça nem animação de tiro, como em nenhuma peça do catálogo.

## 15. O veleiro (08/12/2026)

Os ids `caravela`, da era renascentista, e `nau`, exclusiva de Portugal, desenhavam o barco, a mesma
peça do `trirreme` e da `galera`. A caravela custa 120, tem 10 de força e 4 de movimento; a nau
substitui a caravela, custa 138 e tem 14 de força. As quatro são navais e todas precisam de costa,
mas as duas primeiras são de vela redonda e as duas últimas são de remo com escudo na borda: o
empréstimo fazia a caravela parecer um trirreme até a era industrial.

### 15.1 A forma

A peça do barco tem um mastro, um pano e uma fileira de escudos na borda. O veleiro precisava mudar o
que a câmera vê de cima, e o que ela vê é a sombra do casco e a ponta dos mastros: mais um mastro não
muda nada se os dois panos caírem no mesmo lugar da tela.

A primeira versão usava `loft` para o casco, com duas seções de sete pontos, e deu 200 triângulos: o
`loft` sozinho custa 92, mais do que o casco inteiro do barco. A segunda trocou o `loft` por um
`extrude2d` de sete pontos, que é um prisma de 24 triângulos, e ainda assim deu 180, porque tinha
proa, castelo e quatro mastros de quatro lados. A terceira cortou a proa, baixou os mastros para três
lados e fechou em 148. Essa versão foi para o mapa antes de entrar no repositório, e a captura de
08/12/2026 (`cap-veleiro1.png`) mostrou o defeito que só a tela mostra: os dois panos se sobrepunham
em x e em altura, e os dois viravam um bloco verde só, com as vergas parecendo telhado.

A versão que ficou separa os panos em x e em altura. São oito partes: casco de sete pontos extrudado
até 0,16, castelo de popa em cima da popa, dois mastros de três lados e duas vergas, e as duas velas
são caixas de 0,012 de espessura penduradas na frente do mastro. O mastro de proa fica em x −0,110 e o
de popa em x +0,100, 0,210 de distância; o pano de proa vai de 0,25 a 0,41 e o de popa de 0,44 a 0,60,
com 0,03 de folga vertical entre os dois. Nenhuma parte atravessa outra: todas se encostam, porque
travessia na união booleana custa retalho.

O comprimento fica em x, e não em y, pela mesma razão do casco e das outras peças compridas (seção
8): peça comprida em y chega na tela de proa, e um casco de proa é um balde.

### 15.2 A medida

| medida | exigência | veleiro |
|---|---|---|
| arquivo x, y, z | livre | 0,405 por 0,170 por 0,630 |
| escala do arquétipo | `ESCALA_POR_ARQUETIPO` | 1,26 |
| jogo x, y, z | envelope `naval` de 0,56 e 0,36 | 0,510 por 0,214 por 0,794 |
| altura da classe `naval` | 0,70 a 0,80 | 0,794 |
| base em z=0 | 0,000 | 0,000 |
| triângulos | no máximo 160 | 140 |

O veleiro é 7% mais alto que a galera, 0,794 contra 0,740, e essa é a margem que a prova de escala
cobra com piso de 2%: as duas peças navais precisam se separar pela altura, senão o mapa mostra a
mesma silhueta duas vezes. A boca é 37% mais estreita que a da galera, 0,214 contra 0,341, e com
isso os dois panos ficam ao longo do casco em vez de disputar a mesma faixa.

A razão de 2,38 entre largura e profundidade é o que a prova de leitura de lado cobra, com piso de
1,5: o veleiro é comprido, mas não chega de proa na tela. No tile, 0,510 de largura é 0,255 para cada
lado, 29% do apótema de 0,867.

### 15.3 A cor

A tinta entrou no terço de baixo da faixa útil, como no blindado, no elefante, no carro, no mecha e no
canhão: `0.076/0.068/0.052` mede 90,3 de luminância mediana contra 177,7 do tile amarelo, **1,85:1**, e
1,05:1 contra a grama de 95,5. É o número mais claro do catálogo, e ele é claro de propósito: o casco
fica na água, que é escura, e um casco escuro sumiria nela. A faixa de time começa em 0,58 da altura,
0,365, então o casco e o castelo ficam na tinta escura e os dois panos inteiros pegam a cor do dono,
que é o que separa o veleiro da galera a distância: duas velas verdes em alturas diferentes contra
uma vela triangular só.

### 15.4 A prova

A suíte foi de 140 para 148 provas, oito delas com o veleiro: quatro de envelope, uma de leitura de
lado e três de escala. A prova de catálogo que contava doze arquétipos para a base passou a contar
treze, porque o veleiro é o terceiro arquétipo próprio que sai de um empréstimo; o mapa passou a
contar quinze, e `main.gd` passou a exigir quinze arquétipos na cena.

| prova | o que exige | medido |
|---|---|---|
| mapeamento | `caravela` e `nau` no arquétipo `veleiro` | `veleiro` e `veleiro` |
| altura naval | ao menos 2% mais alto que a galera | 0,794 contra 0,740 (1,07x) |
| boca estreita | no máximo 80% da profundidade da galera | 0,214 contra 0,341 (0,63x) |
| lado na tela | ao menos 1,5x mais larga do que funda | 0,510 contra 0,214 (2,38x) |
| envelope e faixa | largura, profundidade, altura e base em 0 | dentro |

Execução verde de 08/12/2026, 03h20: `provas: 148 | falhas: 0`. A bateria completa fechou em **30
suítes, 7.097 provas e 0 falhas**, e a de cena, `--autotest`, em 673 provas, com a linha `os vinte e
seis ids cabem em quinze arquétipos (contados 15)`.

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/veleiro.glb --render build/veleiro.png ferramentas/forma/veleiro.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=cap-veleiro.png --unidade=caravela
<godot> --path . --shot=capturas/cap-galeria.png --unidade=galera
```

A captura não leva `--partida-nova`, pela mesma razão das seções 11 a 14: com esse argumento o jogo
abre a tela de escolha de líder. A captura da caravela e a da nau saem idênticas, byte a byte, porque
as duas caem no mesmo arquétipo; a comparação com a captura da galera (seção 18) é que mostra a
diferença: a galera tem um pano triangular, o esporão na proa e três remos de cada lado, e o veleiro
tem dois panos em alturas diferentes e o castelo de popa, e os dois se distinguem a 2560 de largura
sem zoom.

### 15.5 O que o veleiro não resolve

- Não tem cordame, bandeira, escotilha nem portal de canhão: são oito caixas e dois prismas, e cada
  parte nova custa triângulo do mesmo teto de 160.
- As velas são caixas planas, não panos curvos: de perto a vela é um retângulo de 0,012 de espessura.
- O casco é um prisma de sete pontos com fundo reto, sem quilha, leme nem borda alta.
- A galera, que veio depois (seção 18), é quem separa as duas famílias: o veleiro é de vela redonda
  e a galera é de remo. As duas não dividem mais nada.
- Não há balanço, esteira nem estado de dano, como em nenhuma peça do catálogo.

## 16. O mosquete (08/12/2026)

Os ids `mosqueteiro`, da era renascentista, `fuzileiro`, exclusiva do Brasil que substitui o
mosqueteiro, e `infantaria`, da era moderna, desenhavam duas peças emprestadas: os dois primeiros
usavam o arqueiro, com arco recurvo e capuz, e a infantaria usava o guerreiro, com escudo e lança. O
mosqueteiro custa 130 e tem 20 de força, o fuzileiro custa 148 e tem 23, e a infantaria custa 275 e
tem 30: três preços de três eras, e as três apareciam no mapa como soldado de arco ou de escudo. Esta
é a última peça de infantaria emprestada do catálogo.

### 16.1 A forma

A família de infantaria já tem dois desenhos que a câmera distingue pelo que o soldado carrega: o
guerreiro tem um disco de escudo no braço esquerdo e uma haste comprida, o arqueiro tem um arco
curvo do lado esquerdo e a aljava atrás. O mosquete precisava de um terceiro sinal, e o sinal natural
é o fuzil atravessado no peito: uma linha reta na diagonal, onde os outros dois têm curva.

A primeira versão eram doze caixas, com a cabeça e a aba do helmo separadas. Ela deu exatamente 160
triângulos, o teto do papel, sem margem nenhuma: o cano atravessa o peito e a união booleana cobra
retalho onde as duas peças se cruzam, dezesseis triângulos a mais do que a soma das partes. A
correção foi fundir a aba no helmo, e o helmo virou uma caixa só: onze caixas dão 132 triângulos
crus, a união cobra 12 onde o cano, a mochila e o helmo entram no corpo, e o medido é 144.

A captura de 08/12/2026 mostrou o segundo defeito, que só a tela mostra: com o helmo de 0,120 de
lado, o soldado de arma de fogo lia igual ao guerreiro a 2560 de largura, porque o cano é fino e
some no meio do corpo. A versão que ficou alarga o helmo para 0,150 por 0,140 e sobe o topo dele até
0,775, e engorda o cano para 0,030 por 0,034. De cima, o que se vê agora é uma plataforma clara no
lugar da cabeça e uma barra na diagonal que sai do ombro esquerdo para a frente direita, contra o cone
pequeno do arqueiro e o disco do guerreiro.

São onze partes: duas pernas, quadril, peito, cabeça, helmo, dois braços, cano, coronha e mochila. O
cano e a coronha são caixas giradas 32 graus no plano da peça, e o giro é o que faz a linha sair do
ombro em vez de ficar paralela ao corpo. A mochila é a única massa atrás do soldado em toda a
infantaria, e ela existe para o `envelope` de profundidade ter razão de ser maior que o dos outros
dois: 0,357 contra 0,219 do guerreiro.

O corpo é de propósito o mesmo do guerreiro e do arqueiro, com as mesmas caixas de perna, quadril e
peito. A silhueta de infantaria precisa ler como a mesma família vista de cima, e o que muda de uma
peça para a outra é o que o soldado carrega.

### 16.2 A medida

| medida | exigência | mosquete |
|---|---|---|
| arquivo x, y, z | livre | 0,294 por 0,357 por 0,775 |
| escala do arquétipo | `ESCALA_POR_ARQUETIPO` | 1,00 (padrão) |
| jogo x, y, z | envelope `combate` de 0,31 e 0,63 | 0,294 por 0,775 por 0,357 |
| altura da classe `combate` | 0,75 a 0,82 | 0,775 |
| base em z=0 | 0,000 | 0,000 |
| triângulos | no máximo 160 | 144 |

O mosquete é 2,3% mais baixo que o guerreiro, 0,775 contra 0,793, e essa é a margem que a prova dos
soldados a pé cobra com piso de 5%: a peça entrou na lista dos quatro soldados a pé justamente
porque cabe na faixa. A altura dele é a do arqueiro, 0,798, menos um dedo: o fuzil ocupa o ombro e
não sobe acima da cabeça.

A profundidade é o número que separa a peça: 0,357 contra 0,219 do guerreiro, 1,63 vez mais funda,
mas só 1,02 vez mais funda que o arqueiro, porque a aljava do arqueiro já ia quase tão à frente
quanto o cano. A prova que ficou não compara com o arqueiro, e sim com a própria largura: o mosquete é
mais fundo do que largo, 0,357 contra 0,294, 1,22 vez, enquanto o guerreiro é mais largo do que fundo,
0,294 contra 0,219. De cima, as duas peças não têm a mesma planta.

No tile, 0,294 de largura é 0,147 para cada lado, 17% do apótema de 0,867, e 0,357 de profundidade é
0,179 para cada lado, 21%. A peça é a segunda mais funda do catálogo entre as de infantaria, atrás só
do arqueiro, e não encosta na fronteira do tile.

### 16.3 A cor

A tinta entrou no terço de baixo da faixa útil, como no blindado, no elefante, no carro, no mecha, no
canhão e no veleiro: `0.092/0.094/0.090`, um pouco mais escura que a do arqueiro. Medida na captura
de 08/12/2026, no mesmo recorte de 44 por 84 pixels que mediu o arqueiro, dá 106,6 de luminância
mediana em 1067 pixels neutros contra 177,6 do tile amarelo, **1,59:1**, e 1,10:1 contra a grama de
95,5. O arqueiro, no mesmo recorte, dá 103,4 e 1,64:1.

O mosquete fica 4 pontos mais claro que o arqueiro, e a razão é a plataforma do helmo: 0,150 por 0,140
de tampo virado para a luz pesa mais na mediana do que o cone do capuz. A faixa de time começa em 0,58
da altura, 0,450, então o peito, o cano e a mochila inteiros ficam na tinta escura e a cor do dono
entra na cabeça e no helmo, que é o que separa dois times a distância.

### 16.4 A prova

A suíte foi de 148 para 155 provas, sete delas com o mosquete: quatro de envelope e três de escala.
A prova de catálogo que contava treze arquétipos para a base passou a contar quatorze, porque o
mosquete é o quarto arquétipo próprio que sai de um empréstimo; o mapa passou a contar dezesseis, e
`main.gd` passou a exigir dezesseis arquétipos na cena.

| prova | o que exige | medido |
|---|---|---|
| mapeamento | `mosqueteiro`, `fuzileiro` e `infantaria` no arquétipo `mosquete` | três no `mosquete` |
| fundo maior que o guerreiro | ao menos 1,20x a profundidade do guerreiro | 0,357 contra 0,219 (1,63x) |
| planta diferente | mais fundo do que largo, contra o guerreiro mais largo do que fundo | 0,357 por 0,294 contra 0,219 por 0,294 |
| soldado a pé | altura dentro de 5% dos outros três | 0,775 contra 0,793 (2,3%) |
| envelope e faixa | largura, profundidade, altura e base em 0 | dentro |

Execução verde de 08/12/2026, 03h58: `provas: 155 | falhas: 0`. A bateria completa fechou em **30
suítes, 7.104 provas e 0 falhas**, e a de cena, `--autotest`, em 673 provas, com a linha `os vinte e
seis ids cabem em dezesseis arquétipos (contados 16)`.

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/mosquete.glb --render build/mosquete.png ferramentas/forma/mosquete.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=cap-mosquete.png --unidade=mosqueteiro
<godot> --path . --shot=cap-arqueiro.png --unidade=arqueiro
```

A captura não leva `--partida-nova`, pela mesma razão das seções 11 a 15: com esse argumento o jogo
abre a tela de escolha de líder. As capturas do mosqueteiro e do fuzileiro saem idênticas, byte a
byte, porque os dois caem no mesmo arquétipo; a comparação com a captura do arqueiro é que mostra a
diferença, e ela está em `capturas/infantaria-comparacao.png`: o arqueiro tem arco curvo à esquerda e capuz
pontudo, o mosqueteiro tem barra na diagonal e plataforma larga no lugar da cabeça. A diferença
aparece a 2560 de largura sem zoom, mas é a menor de todas as peças desta série, porque a massa do
soldado é a mesma de propósito.

### 16.5 O que o mosquete não resolve

- Não tem baioneta, correia nem fecho de pederneira: o fuzil são duas caixas giradas, cano e coronha.
- O helmo é uma caixa só, sem aba separada nem crista: a aba foi fundida nele para caber no teto de
  160 triângulos.
- O corpo é o mesmo do guerreiro e do arqueiro, de propósito: as três peças de infantaria se
  distinguem pelo que carregam, não pela massa.
- Não há mira, recuo nem estado de tiro: a peça é estática, como todas as outras do catálogo.
- O `hussardo` e o `guarda_imperial` continuavam desenhando o guerreiro quando esta peça entrou, e a
  cavalaria aparecia como soldado a pé. A seção 17 resolve isso, e a seção 18 fecha o mapa: depois
  dela nenhuma unidade desenha a silhueta de outra família.

## 17. O cavalo leve (08/12/2026)

O `hussardo`, da era industrial, e o `guarda_imperial`, exclusiva do Brasil que substitui o hussardo,
desenhavam o guerreiro. As duas unidades montadas apareciam no mapa como soldado a pé com escudo e
lança, e o hussardo é a unidade mais rápida do catálogo terrestre: custa 200, tem 28 de força e 4 de
movimento, o dobro do soldado a pé. O guarda imperial custa 228 e tem 31. Era o pior empréstimo que
sobrava, porque o erro não era de detalhe: era a peça rápida sem cavalo.

### 17.1 A forma

O cavalo leve sai do montado e não do zero. São as mesmas quatro pernas de caixa, o mesmo lombo
começando em 0,232 de altura e o mesmo pescoço em `extrude2d` de sete pontos, porque um cavalo é um
cavalo e as duas peças precisam ler como a mesma família de montaria. O que muda é o que separa o
cavaleiro de armadura do hussardo:

| parte | montado | cavalo leve |
|---|---|---|
| corpo do cavalo | caixa de 0,240 por 0,300 por 0,180 | caixa de 0,225 por 0,285 por 0,165 |
| cavaleiro | quadril de 0,160 por 0,110 e cabeça de 0,090 | tronco de 0,140 por 0,100 e coluna de 0,080 por 0,080 por 0,135 |
| cabeça do cavaleiro | caixa de 0,090 sob cone de helmo de seis lados | coluna de topo reto, com o shako fundido nela |
| sela | caixa de 0,260 por 0,160 de 0,030 de altura | nenhuma, o tronco assenta no lombo |
| arma | nenhuma | sabre de 0,30 de comprimento deitado a 40 graus |

O sabre é a parte que resolve a leitura de cima. De pé, uma lâmina de 0,022 de largura some no corpo a
2560 de largura de tela: a primeira versão tinha o sabre em pé, inclinado 22 graus, e a captura mostrou
quatro pixels de nada. Deitado a 40 graus para trás, ele vira uma faixa clara de 0,30 de comprimento
atravessada no canto do cavaleiro, e nenhuma outra peça do catálogo tem uma diagonal solta assim. O
giro é para trás e não para a frente de propósito: inclinado para a frente, o sabre cruzaria o pescoço
do cavalo.

A primeira versão tinha dez partes, com shako de cilindro em cima da cabeça e o sabre cruzando o
peito.
Ela mediu 182 triângulos, 22 acima do teto de 160 da peça, por dois motivos medidos: o sabre que cruza
a caixa do tronco cobra 28 triângulos em vez de 12, e o cilindro encostado no topo da cabeça cobra 20.
As duas correções são geométricas, não de orçamento: o sabre subiu para x=0,075, logo ao lado do tronco
de 0,140 de largura, e deixou de cruzar o peito; e a cabeça e o shako viraram uma caixa só, com topo
reto. O medido é 146.

Como no montado, o cavalo corre em +y no arquivo e a peça inteira é girada para x no fim, pela mesma
razão da seção 8: a câmera olha do sul com giro zero, e peça comprida em y chega na tela de frente. As
partes empilhadas ficam com 0,002 de folga, também como no montado, porque face coplanar faz a união
booleana cobrar retalho.

### 17.2 A medida

| medida | exigência | cavalo leve |
|---|---|---|
| arquivo x, y, z | livre | 0,617 por 0,799 por 0,225 |
| escala do arquétipo | `ESCALA_POR_ARQUETIPO` | 1,12 |
| jogo x, y, z | envelope `montado` de 0,74 e 0,32 | 0,691 por 0,895 por 0,252 |
| altura da classe `montado` | 0,85 a 0,95 | 0,895 |
| base em z=0 | 0,000 | 0,000 |
| triângulos | no máximo 160 | 146 |

A escala de 1,12 é o número que a peça pediu. O arquivo entrega 0,799 de altura, então a 1,00 ela
ficaria abaixo da faixa de montaria, que começa em 0,85. A 1,12 chega a 0,895, dentro da faixa e abaixo
do cavaleiro, que mede 0,918. O hussardo é a montaria mais baixa do catálogo, e isso é de propósito:
cavalo leve carrega menos peso que cavalo de armadura.

A régua que separa as duas peças montadas não é a altura, e sim a proporção. O cavalo leve mede 0,252
de largura contra 0,299 do cavaleiro, 16% mais estreito, e a relação comprimento por largura é 2,74
contra 2,37, ou 16% mais comprido em relação à própria largura. De cima, o hussardo é um cavalo fino e
comprido, e o cavaleiro é um bloco.

No tile, 0,691 de largura é 0,346 para cada lado, 40% do apótema de 0,867, e 0,252 de profundidade é
0,126 para cada lado, 15%. A peça é menor que o cavaleiro em todas as dimensões e não encosta na
fronteira do tile.

### 17.3 A cor

A tinta é `0.100/0.094/0.086`, contra `0.110/0.096/0.078` do montado: um pouco mais escura em vermelho
e mais clara em azul, na mesma família de brilho. Aqui a leitura vem da forma e da diagonal do sabre, não
da cor, e por isso a tinta não precisou se afastar. A faixa de time começa em 0,58 da altura, 0,519,
então o corpo do cavalo e as pernas ficam na tinta escura e a cor do dono entra no tronco, na coluna e
no shako.

Medido na captura, pela rotina das seções 10 a 16: o cavalo leve dá 136,6 de luminância média contra
137,0 do cavaleiro na mesma caixa, o que é 1,28:1 contra o tile amarelo e 1,38:1 contra a grama. É a
família montada inteira que é clara, e não esta peça: o lombo é a maior superfície virada para cima e
recebe o fator 1,45 do tampo, enquanto a infantaria mede 99 a 102. A peça lê pela borda escura das
laterais, que ficam no fator 1,00, e pela diagonal clara do sabre, não pelo brilho do corpo.

### 17.4 A prova

A suíte foi de 155 para 164 provas, nove delas com o cavalo leve: quatro de envelope, uma de leitura de
lado e quatro próprias. A prova de catálogo que contava quatorze arquétipos para a base passou a contar
quinze, porque o hussardo saiu do guerreiro, o mapeamento inteiro passou a contar dezessete e `main.gd`
passou a exigir dezessete arquétipos na cena.

| prova | o que exige | medido |
|---|---|---|
| mapeamento | `hussardo` e `guarda_imperial` no arquétipo `cavalo_leve` | os dois no `cavalo_leve` |
| altura de montaria | ao menos 10% mais alto que o guerreiro | 0,895 contra 0,793, 1,13x |
| montaria leve | no máximo 0,92 da largura do cavaleiro | 0,252 contra 0,299, 0,84x |
| proporção | ao menos 1,08x a relação comprimento por largura do cavaleiro | 2,74 contra 2,37, 1,16x |
| envelope e faixa | largura, profundidade, altura e base em 0 | dentro |

Contra o lanceiro, que é a peça mais alta da infantaria com 0,800, o hussardo ainda passa: 0,895 é
1,12x.

Execução verde de 08/12/2026, 04h24: `provas: 164 | falhas: 0`. A bateria completa fechou em **30
suítes, 7.113 provas e 0 falhas**, e a de cena, `--autotest`, em 673 provas, com a linha `os vinte e
seis ids cabem em dezessete arquétipos (contados 17)`.

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/cavalo_leve.glb --render build/cavalo_leve.png ferramentas/forma/cavalo_leve.forma
godot --headless --path . --import
godot --headless --path . --script res://tools/teste_modelos.gd --quit-after 900
godot --path . --shot=capturas/cap-cavalaria-cavaleiro.png --unidade=cavaleiro
godot --path . --shot=capturas/cap-cavalaria-hussardo.png --unidade=hussardo
godot --path . --shot=capturas/cap-cavalaria-guarda.png --unidade=guarda_imperial
```

A captura não leva `--partida-nova`, pela mesma razão das seções 11 a 16: a unidade de teste precisa
aparecer no hexágono amarelo. As capturas do hussardo e do guarda imperial saem quase idênticas porque
os dois caem no mesmo arquétipo; o que muda entre elas é só a cor do dono. A comparação com o cavaleiro
é que mostra a diferença, e as três lado a lado estão em `capturas/cavalaria-comparacao.png`: o
cavaleiro tem cone de helmo e sela, o hussardo tem topo reto e a diagonal clara do sabre atravessada no
canto. A diferença aparece a 2560 de largura sem zoom, ao contrário da diferença de cor entre peças de
infantaria, porque aqui a silhueta muda.

### 17.5 O que o cavalo leve não resolve

- A anatomia do cavalo é a do montado: mesmo pescoço em `extrude2d`, mesmas pernas de caixa, mesmo
  corpo de cinco faces. O que separa as duas peças é o cavaleiro e a espessura, não o animal.
- Cabeça e shako são um bloco só, sem aba, sem plume e sem quepe: a fusão foi o que tirou os 20
  triângulos que estouravam a conta.
- O sabre está solto ao lado do tronco, sem mão e sem braço erguido. Ele existe para a leitura de cima,
  não para a anatomia.
- Não há sela, manta longa, aljava, pistola nem coldre, e a cauda é um cone de quatro lados.
- Uma pose só, sem galope, sem poeira e sem estado de dano, como todas as peças do catálogo.
- O `trirreme` e a `galera` ainda desenhavam o barco quando esta peça entrou: era o último empréstimo
  do mapa, e a seção 18 o resolve.

## 18. A galera (08/12/2026)

O `trirreme` e a `galera` eram o último empréstimo do mapa: os dois desenhavam o `barco`, a peça de um
mastro, um pano e uma fileira de escudos na borda, que nasceu na primeira vez que as peças compridas
foram giradas para o eixo x (seção 8). O trirreme é da era clássica, custa 70, não tem força e anda 4;
a galera é medieval, custa 90, tem 12 de força e anda 3. As duas precisam de costa, como as outras
navais, e as duas apareciam no mapa como a mesma caravela pequena.

A escolha desta frente foi diferente das oito anteriores: em vez de criar um arquétipo novo ao lado, a
peça nova escreve o arquétipo do barco, e o barco sai do catálogo. Um arquétipo a mais custaria prova
de envelope, linha nova na tabela medida e uma peça sem nenhuma unidade desenhando, porque o barco era
a única família de id que caía nele. O saldo é dezenove peças antes e dezenove depois, com um desenho a
menos e uma leitura a mais.

### 18.1 A forma

A galera é a peça naval antiga, de remo, e o veleiro é a moderna, de vela redonda. O que o casco
precisa mostrar de cima, com a câmera a 52 graus, é o banco de remos atravessado e o bico do esporão:
são as duas marcas que nenhuma outra peça do catálogo tem.

São doze partes, todas com 0,002 a 0,014 de folga entre si:

| parte | medida | por que |
|---|---|---|
| casco | `extrude2d` de nove pontos, 0,45 de comprimento por 0,28 de boca, até 0,117 de altura | casco comprido e baixo, com fundo reto |
| esporão | cone de quatro lados, 0,026 de raio e 0,050 de comprimento em x | o bico na proa, que a vela não conta |
| convés de popa | caixa de 0,080 por 0,100 por 0,045 | castelo baixo, o que separa a popa da proa |
| mastro | cilindro de três lados, 0,500 de altura | o mesmo mastro do barco, para a família ler igual |
| vela latina | prisma triangular de 0,220 por 0,285 e 0,012 de espessura | triângulo grande, não o retângulo do veleiro |
| verga | caixa de 0,400 girada 52 graus | a hipotenusa da vela, que de cima é uma diagonal |
| seis remos | caixas de 0,020 por 0,072, três de cada lado | o banco de remos, que o veleiro não tem |

O casco é `extrude2d` e não `loft` pela mesma razão do veleiro: o `loft` de sete pontos custava 92
triângulos sozinho, e o prisma de nove pontos custa 32. A vela é um triângulo de verdade, com o mastro
deitado na borda de vante e a verga na hipotenusa: de cima ela lê como uma cunha, e não como o
retângulo pendurado do veleiro.

O orçamento foi o problema medido desta peça. A primeira versão, com as partes atravessando o casco,
deu 246 triângulos; a segunda, com folga nos remos e no mastro mas com o esporão cruzando a proa, deu
222; a terceira, já com o casco em `extrude2d`, deu 174, porque a verga atravessava o mastro; a quarta,
sem a verga, deu 138 e ficou sem a diagonal; a quinta, com a verga 0,014 à frente do mastro, fechou em
150. A conta de retalho é a mesma das outras peças: parte que atravessa outra custa triângulo em vez de
encostar.

### 18.2 A medida

| medida | exigência | galera |
|---|---|---|
| arquivo x, boca, altura | livre | 0,448 por 0,284 por 0,617 |
| escala do arquétipo | `ESCALA_POR_ARQUETIPO` | 1,20 |
| jogo x, z, y | envelope `naval` de 0,56 e 0,36 | 0,538 por 0,341 por 0,740 |
| altura da classe `naval` | 0,70 a 0,80 | 0,740 |
| base em z=0 | 0,000 | 0,000 |
| triângulos | no máximo 160 | 150 |

A escala caiu de 1,26 para 1,20 em relação ao barco por causa da boca: o arquivo entrega 0,284, que a
1,26 passaria dos 0,36 de profundidade do envelope naval. A 1,20 a peça fica com 0,341, e a altura de
0,740 cai dentro da faixa de 0,70 a 0,80 com 0,06 de margem para os dois lados. A razão entre
comprimento e boca é 1,58, acima do piso de 1,5 da prova de leitura de lado.

A galera é a peça naval mais baixa e mais larga das duas: 0,740 de altura contra 0,794 do veleiro, e
0,341 de boca contra 0,214. É esse par que separa as duas famílias a distância, e não a cor.

### 18.3 A cor

A tinta é a mesma do barco, `0.072/0.064/0.050`, a mais escura das duas navais. Medido na captura de
2560x1440, no recorte de 90 por 90 pixels sobre a unidade, sem a barra de vida e sem o amarelo do
tile: 120,5 de luminância mediana, **1,43:1** contra o tile de 177,7 e **1,23:1** contra a grama de
95,5. O casco é o que fica na água escura, como no veleiro, e a vela é a parte clara que segura a
leitura. A faixa de time começa em 0,58 da altura, 0,429, então o casco e o convés ficam na tinta escura
e a vela inteira pega a cor do dono.

### 18.4 A prova

A suíte foi de 164 para 167 provas. Não entrou prova de envelope: a galera ocupa o lugar do barco na
lista dos dezessete arquétipos, então as quatro provas de envelope e a de leitura de lado já existiam e
continuam contando com o nome novo. Entraram três de escala.

| prova | o que exige | medido |
|---|---|---|
| mapeamento | `trirreme` e `galera` no arquétipo `galera` | `galera` e `galera` |
| altura naval | no máximo 96% da altura do veleiro | 0,740 contra 0,794 (0,93x) |
| boca larga | ao menos 30% mais boca que o veleiro | 0,341 contra 0,214 (1,59x) |
| lado na tela | ao menos 1,5x mais comprida do que funda | 0,538 contra 0,341 (1,58x) |
| envelope e faixa | largura, profundidade, altura e base em 0 | dentro |

Execução verde de 08/12/2026: `provas: 167 | falhas: 0`. A bateria completa fechou em **30 suítes,
7.116 provas e 0 falhas**, e a de cena, `--autotest`, em 673 provas, com a linha `os vinte e seis ids
cabem em dezessete arquétipos (contados 17)`.

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/galera.glb --render build/galera.png ferramentas/forma/galera.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=capturas/cap-galeria.png --unidade=galera
```

A captura não leva `--partida-nova`, pela mesma razão das seções 11 a 17: com esse argumento o jogo abre
a tela de escolha de líder. A captura do trirreme sai idêntica à da galera, byte a byte, porque as duas
caem no mesmo arquétipo.

### 18.5 O que a galera não resolve

- Os seis remos são tocos retos: não há pá coordenada, remador nem movimento de remada.
- A vela é um prisma triangular plano, sem curvatura, faixa de rizo nem cordame.
- A verga é uma caixa reta, sem afinamento nas pontas.
- Não há convés detalhado, escotilha, passadiço nem leme de popa, o gubernaculum das galeras romanas.
- O esporão é um cone de quatro lados, sem ornamento nem curva de proa.
- O casco é uma única silhueta extrudada, então a borda de cima é uma reta sem o arco da quilha.
- Uma pose só, sem balanço, esteira nem estado de dano, como todas as peças do catálogo.
- O teto de 160 deixa 10 triângulos de margem, então detalhe novo na peça pede corte em outro lugar.
- O barco saiu do catálogo. Script antigo que carregue `res://assets/modelos/barco.glb` quebra, e não há
  id no mapa que peça essa peça de volta.

## 19. As peças aéreas voam (08/12/2026)

A seção 9 entregou a geometria das duas peças aéreas e deixou a dívida registrada no fim: a peça
assentava no tampo como o barco, porque `main.gd` montava toda unidade em `_unit_position(tile)`.
Esta frente fecha a altitude e o disco de sombra que a acompanha. O rotor continua parado, e agora
com o motivo dito.

### 19.1 O deslocamento é da vista, não da malha

Levantar a peça dentro do `forma`, empurrando a geometria em y, quebraria a prova que cobra a base
em `y=0` em todas as peças do catálogo, e o GLB deixaria de ser a peça pousada que o render do
`forma` mostra. A altitude ficou onde ela pertence: na montagem da cena.

| constante | arquivo | valor | quem consome |
|---|---|---|---|
| `DESLOCAMENTO_AEREO` | `scripts/modelos3d.gd` | 0,20 | `deslocamento(arquetipo)` |
| `SOMBRA_RAIO` | `scripts/modelos3d.gd` | 0,34 | `malha_da_sombra()` |
| `SOMBRA_ACHATADA` | `scripts/modelos3d.gd` | 0,72 | `malha_da_sombra()` |
| `SOMBRA_ALFA` | `scripts/modelos3d.gd` | 0,45 | `material_da_sombra()` |
| `SOMBRA_MIOLO` | `scripts/modelos3d.gd` | 0,85 | `malha_da_sombra()`, o anel de alfa cheio |
| `SOMBRA_LADOS` | `scripts/modelos3d.gd` | 24 | `malha_da_sombra()` |
| `SOMBRA_DESLOCAMENTO` | `scripts/modelos3d.gd` | 0,10 | `deslocamento_da_sombra()` |
| `ALTURA_DO_ANEL` | `scripts/main.gd` | 0,07 | o anel de gasto |

A seção 21 conta por que o disco deixou o hexágono de seis lados e passou a cair no sentido do sol:
os valores desta tabela são os de hoje, e os da seção 19.2 são os do dia em que o disco nasceu.

`deslocamento(arquetipo)` devolve 0,20 para a classe `aereo` e zero para as outras dezessete
classes, então a regra é a classe e não a peça. `_posicao_da_peca(u)` soma o valor ao ponto do chão
e virou o único lugar que posiciona peça: os três chamadores (`_criar_unidade_view`,
`_sincronizar_pecas` e a cápsula de emergência) leem dele, e `_unit_position` continua sendo o ponto
do chão, que é o que o resto do mapa usa.

O valor saiu da captura, não da conta. Com a escala de 1,28, 0,20 de unidade de jogo viram 12
pixels na captura de 2560x1440: a barra de vida é filha da peça e sobe com ela, então a linha do
topo dela saiu de 93 com o deslocamento em zero e foi para 81 com 0,20. Doze pixels é a altura de
um degrau de relevo e o bastante para a peça não encostar no tampo; mais que isso afastaria a barra
do tile e a peça passaria a disputar espaço com a barra da unidade da casa de cima.

### 19.2 A sombra que o sol não desenha

> Os números desta seção são os do dia em que o disco nasceu, com seis lados e centrado na peça. A
> seção 21 conta o que a captura de 08/12/2026 desmentiu neles e como o disco está hoje.

A expectativa era ganhar a sombra de graça: `main.gd:723` liga `sun.shadow_enabled` e a chave
"Sombras" da configuração já nasce ligada. A captura desmentiu. Em 08/12/2026, o cavaleiro no mapa e
o jato com o deslocamento ligado ficaram com o tampo limpo embaixo da peça: o mapa de sombra
direcional alcança 90 unidades e a peça tem 30 centímetros de altura, então o que sobra é ruído.

Sem sombra, o deslocamento lê como peça pintada mais alto no tile, e não como peça no ar. O disco
escuro entrou como segundo sinal de voo:

| propriedade | valor | por que |
|---|---|---|
| forma | hexágono cheio, 6 triângulos, plano em y=0 | a casa é hexagonal e o disco acompanha o tampo |
| raio | 0,26 de unidade de jogo | 0,52 de largura contra 0,55 do jato: não passa da peça na tela |
| achatamento | 0,72 no eixo z | a peça aérea é mais comprida do que funda, e o disco redondo lia como bola |
| tinta | `Color(0.03, 0.04, 0.03)` com alfa 0,26 | o capim e a estrada continuam aparecendo por baixo |
| material | `SHADING_MODE_UNSHADED`, sem recorte | sombra não escurece de perfil nem some quando o sol vira |

Na captura o disco mede 52 por 23 pixels, contra 63 de largura do avião e 98 do tile amarelo, e
escurece o tampo de (197, 181, 74) para (178, 161, 62). É esse degrau de tom, e não a peça mais
alta, que faz o avião ler como no ar. O disco fica na altura do chão, 0,04, e não na do voo, então é
filho da peça com o deslocamento descontado, como o anel.

### 19.3 O anel e a barra não mudaram de lugar

O anel de gasto marca a casa, não a altura da peça: ele continua no tampo, agora com
`ALTURA_DO_ANEL - voo / 1,28`, então o gasto de uma unidade aérea lê igual ao de um lanceiro. A
barra de vida é filha da peça e sobe junto, sem conta nova.

### 19.4 As provas

> Os números desta seção são os do dia em que o disco nasceu. A seção 21 reescreveu quatro
> delas depois da captura que mostrou o disco escondido atrás do tampo.

A suíte foi de 167 para 183 provas. As dezesseis novas são desta frente: nove do deslocamento e
sete da sombra.

| prova | o que exige | medido |
|---|---|---|
| voo na classe aérea | deslocamento positivo em jato, drone e helicóptero | 0,20 nos três |
| chão nas outras | deslocamento zero nas outras dezoito peças de unidade e de cenário | zero |
| valor da constante | 0,20 é exatamente `DESLOCAMENTO_AEREO` | igual, com tolerância de 0,0001 |
| proporção do voo | ao menos metade da altura da peça aérea | 0,20 contra 0,300 e 0,312 |
| voo menor que o soldado | menos de metade da altura do guerreiro | 0,20 contra 0,793 |
| vista usa a regra | `main.gd` chama `modelos.deslocamento(` | a chamada existe |
| um único lugar posiciona | `_posicao_da_peca(u)` aparece ao menos três vezes | três chamadores |
| anel no chão | `main.gd` desconta o voo do anel | `ALTURA_DO_ANEL - voo / ESCALA_DA_UNIDADE` |
| sombra na classe aérea | `tem_sombra()` verdadeiro nos três ids aéreos | três de três |
| sombra só nela | verdadeiro apenas em `aereo`, `helice` e `drone` | três de dezoito |
| disco plano | 18 vértices, 6 triângulos, altura zero | 0,0000 |
| disco dentro do envelope | 0,52 por 0,3744 contra 0,60 por 0,46 | dentro |
| material da sombra | sem luz, alfa entre 0,12 e 0,40 | alfa 0,26 |
| material único | a segunda chamada devolve a mesma instância | mesma |
| vista monta a sombra | `main.gd` chama `tem_sombra(` e `malha_da_sombra()` | as duas |

Execução verde de 08/12/2026: `provas: 183 | falhas: 0`.

Para reproduzir:

```
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=cap-voo-jato.png --unidade=jato
<godot> --path . --shot=cap-voo-helice.png --unidade=helicoptero
```

A captura abre direto no mapa com a unidade no tile amarelo, sem `--partida-nova`, pela mesma razão
das seções 11 a 18. Para medir o deslocamento em pixel, basta capturar com `DESLOCAMENTO_AEREO` em
zero e comparar a linha do topo da barra de vida.

### 19.5 O que a altitude não resolve

- As pás do helicóptero continuam paradas em cruz. Girar exigiria separar a peça em dois GLBs, e o
  `forma` entrega uma malha só.
- O disco nasceu centrado na peça, sem deslocar no sentido do sol: não existe sombra projetada para
  copiar o ângulo, então o disco imita contato e não direção. A seção 21 passou a deslocá-lo pela luz.
- Não há balanço, inclinação de curva nem subida animada: a peça nasce 0,20 acima do tampo no
  primeiro quadro.
- O drone de combate deixou de desenhar a asa do jato em 08/12/2026, na seção 20.

## 20. O drone de combate ganha peça própria (08/12/2026)

Até este dia o `drone_de_combate` desenhava a asa do jato. No mapa, duas unidades aéreas da mesma era
apareciam com a mesma silhueta, e quem comprava o drone não via drone nenhum na casa. O item estava
escrito como limite na seção 9.7 e repetido na 19.5. A peça nova fecha os dois, e é a vigésima do
repositório, entre dezoito de unidade e duas de cenário. `scripts/modelos3d.gd` a chama de décima
nona porque a narrativa do arquivo conta o barco, que saiu do catálogo quando a galera entrou.

A conta de silhueta do catálogo fecha em três unidades aéreas com três desenhos: avião a jato
(`aereo`), helicóptero (`helice`) e avião de asa reta com hélice impulsora (`drone`).

### 20.1 A forma

`ferramentas/forma/drone.forma` monta sete partes, todas caixa ou perfil extrudado:

| parte | forma | por que está lá |
|---|---|---|
| `fuselagem` | perfil de sete pontos extrudado em 0,096 e virado com `rot(90, 0, 0)` | corpo estreito e comprido, com a boca fina na frente |
| `asa` | perfil hexagonal deitado em `y`, 0,44 de envergadura e 0,18 de corda na raiz | asa reta de ponta a ponta, o sinal que o jato não tem |
| `estabilizador` | perfil triangular atrás da asa | plano de cauda curto, lido de cima |
| `deriva` | perfil triangular no plano vertical | aleta traseira baixa, que separa do jato de perfil |
| `helice_d` e `helice_v` | duas caixas cruzadas atrás | hélice impulsora, que nenhuma outra peça tem |
| `sensor` | caixa de 0,042 quadrada descendo até a base | carga sob o nariz, que dá a leitura de drone |

Custo medido: **152 triângulos** e 456 vértices na malha pintada, contra o teto de 160 por unidade.
Caixa do arquivo: 0,563 de comprimento, 0,298 de altura e 0,440 de envergadura, com a base em
0,0000. A escala de jogo do arquétipo é 1,0, então o arquivo e a cena medem o mesmo.

O arquivo sai igual byte a byte: `assets/modelos/drone.glb` tem 17.356 bytes e md5
`53690B344C12FDACF6CEE73D4C524713`, o mesmo de uma regeneração feita depois do commit.

### 20.2 Duas correções antes de fechar

A primeira versão tinha 188 triângulos, vinte e oito acima do teto: o perfil da fuselagem tinha nove
pontos, a deriva e o estabilizador eram quadriláteros e o sensor era um cilindro de doze lados.
Cortar dois pontos do perfil, virar os dois perfis de cauda em triângulos e trocar o cilindro por uma
caixa levou a peça para 152, com 8 de folga.

A primeira versão também não pousava: a caixa começava em 0,04 e a peça media 0,26 de altura, o que
reprovaria a base em 0 e a faixa da classe aérea, de 0,28 a 0,42. O sensor desce até a base e resolve
as duas de uma vez: base em 0,0000 e altura em 0,298.

A envergadura parou em 0,44 porque o envelope da classe é 0,60 por 0,46. Com as pontas em 0,23 a
medida batia exatamente no limite de 0,46, e comparação de ponto flutuante em cima do limite é prova
que falha sozinha um dia.

### 20.3 O que a captura mostra

As duas capturas foram feitas com o mesmo enquadramento, o drone e o jato no tile amarelo, em 2560
por 1440, e estão em `capturas/cap-jato.png` e `capturas/cap-drone.png`. O recorte das duas lado a
lado, em 1x e em 2x, está em `capturas/drone-comparacao.png`:

| medida | jato (`aereo`) | drone (`drone`) |
|---|---|---|
| largura na tela | 63 px | 64 px |
| altura na tela | 38 px | 35 px |
| pixels de silhueta | 1.242 | 1.155 |
| pixels que mudam de uma peça para a outra | 731, quase metade dos 1.564 desenhados | |

O jato lê de cima como delta de duas naceles com a deriva alta; o drone lê como barra reta cruzando
o corpo, com a cruz da hélice atrás. A 1x, que é o tamanho em que o dono olha, as duas silhuetas
continuam distinguíveis pela direção da asa, e a barra de vida, o disco de sombra e o deslocamento de
voo são os mesmos porque vêm da classe, não da peça. A conta dos pixels é a menor das provas: a máscara
foi recortada numa janela de 145 por 80 em volta do tile, o fundo e o disco de sombra saíram por
inundação a partir da borda e sobrou o maior componente ligado, então o número mede silhueta e não
tinta de hexágono.

### 20.4 As provas

A suíte foi de 183 para 189 provas, e o total de arquétipos de dezessete para dezoito. As seis novas:

| prova | o que exige | medido |
|---|---|---|
| catálogo | `drone` na lista de peças com GLB e um arquivo só | presente |
| mapeamento aéreo | drone em `drone`, jato em `aereo`, helicóptero em `helice` | os três certos |
| malha própria | `arquetipo_de("drone_de_combate")` diferente de `arquetipo_de("jato")` | `drone` contra `aereo` |
| envergadura própria | a caixa do drone difere da do jato em profundidade | 0,440 contra 0,420 |
| envelope da classe | altura, largura e profundidade dentro de 0,60 por 0,46 | dentro, com base em 0 |
| voo e sombra | a peça da classe aérea sobe 0,20 e ganha disco no tampo | 0,20 e disco |

A prova de arquétipo da base também mudou: eram quinze peças cobrindo os arquétipos da base, agora
são dezesseis, e a prova de cena em `main.gd` passou a exigir dezoito arquétipos em vez de dezessete.

Execução verde de 08/12/2026: `provas: 189 | falhas: 0` e `TESTE DAS PEÇAS OK`.

Para reproduzir:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/drone.glb --render build/drone.png ferramentas/forma/drone.forma
& $godot --headless --path . --import
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd
<godot> --path . --shot=capturas/cap-drone.png --unidade=drone_de_combate
<godot> --path . --shot=capturas/cap-jato.png --unidade=jato
```

### 20.5 O que a peça não resolve

- A hélice impulsora é um par de caixas paradas em cruz. Girar continua fora do alcance do `forma`,
  que entrega uma malha só por peça, o mesmo limite das pás do helicóptero.
- O sensor desce até a base do tile, então de perfil a peça parece apoiada num pedestal. É o preço de
  ter base em 0 sem flutuar.
- Não há trem de pouso, antena, câmera nem míssil: a peça é silhueta, e detalhe desse tamanho não
  chega a um pixel na tela de 2560.
- O drone fica fora da lista de leitura de lado (`FOLGA_DE_LADO`), que ainda cobra onze peças. Ele
  mede 1,28 de comprimento sobre envergadura, acima do 1,2 do jato, mas entrar na lista custaria mais
  uma prova e o total fecharia em 190.

## 21. A sombra do voo aparece de fato (08/12/2026)

A seção 19.2 fechou o disco da sombra como aprovado, e o disco não aparecia na tela. A captura desta
madrugada, feita para conferir outra coisa, mostrou uma elipse fraquíssima embaixo do drone: o disco
existia no arquivo e não existia no jogo. Esta seção conta a causa, que não era o tamanho nem o alfa.

### 21.1 A causa: o tampo do tile também é transparente

O tampo da casa é um material transparente, e o disco da sombra também. O Godot desenha as superfícies
transparentes da mais longe para a mais perto, e nesse empate o tampo saía depois do disco e pintava por
cima dele. Sobrava do disco um fio de meia-lua de um lado da peça.

As pistas que passaram por tamanho, alfa e profundidade antes disso:

| teste | o que forçou | o que a captura mostrou |
|---|---|---|
| alfa 0,0 contra 0,30 | só o valor | imagens idênticas pixel a pixel |
| disco em vermelho chapado | `albedo_color` opaco | só a mesma meia-lua, e não o disco inteiro |
| `no_depth_test` ligado | ignorar a profundidade | nada mudou |
| raio de 0,28 a 0,55 | o disco maior que a peça | a mancha crescia junto com o tampo, sempre recortada |

As quatro apontavam para a ordem de desenho, e não para a geometria. A correção é uma linha no material:
`render_priority = 1` põe o disco depois do tampo. Com o mesmo alfa 0,42 da véspera, o escurecimento
medido saltou de 4,8 níveis em 362 pixels para 32,2 níveis em 1.368 pixels. O disco estava certo desde a
seção 19.2; quem estava na frente era o chão.

A lição vale para qualquer decalque transparente no tampo: prioridade de desenho maior que a do tile.

### 21.2 A borda dissolvida por alfa de vértice, agora sim

A tentativa da seção 19.4 tinha sido descartada com a conclusão de que o alfa de vértice não chega à tela.
A conclusão estava errada: o que faltava era a prioridade. Com o disco na frente do tampo, a borda
dissolvida funciona, e o disco passou a ter duas coroas: o centro e um anel interno a 85% do raio com
alfa cheio, e o anel de fora com alfa zero. São 24 lados, 216 vértices e 72 triângulos, contra 72 vértices
e 24 triângulos do disco de uma coroa só.

O detalhe que custou uma captura: com `vertex_color_use_as_albedo`, a cor do vértice vira o albedo, então
vértice branco faz disco branco. A tinta escura tem de ir no RGB do vértice, e o alfa do material fica como
o botão de intensidade.

### 21.3 Os números finais

| grandeza | valor | por que |
|---|---|---|
| raio | 0,34 | 0,28 deixa um fio fora da peça; 0,42 enche o tile e lê como tampo sujo |
| achatamento em z | 0,72 | a peça aérea é mais comprida do que larga |
| lados | 24 | o contorno perde menos de 1% da área da elipse |
| miolo, o anel interno | 0,85 | a dissolução fica nos últimos 15% do raio, cerca de 8 pixels na tela |
| alfa do material | 0,45 | o centro fica escondido pela peça, então a coroa visível precisa de mais alfa |
| deslocamento | 0,10 | sai de baixo da peça sem se soltar dela |
| vértices e triângulos | 216 e 72 | duas coroas de 24 lados cada |

A medida do disco final, na captura do jato em 3440 por 1440 contra a mesma captura com o disco desligado:
1.780 pixels mudam, numa elipse de 87 por 49 pixels, com escurecimento médio de 23,5 níveis e máximo de
32,2 sobre o tampo amarelo. Antes do `render_priority` eram 362 pixels a 4,8 níveis, com o mesmo alfa.

O raio e o alfa foram escolhidos na captura, não na conta. Com raio 0,42 a elipse chega à borda do tile e
lê como tampo sujo; com raio 0,28 a coroa que sobra fora da peça é um fio. Com alfa 0,30 a mancha some
contra a grama, e a grama é a maior parte do mapa.

As placas `capturas/cap-sombra-jato.png`, `capturas/cap-sombra-drone.png` e
`capturas/cap-sombra-helicoptero.png` foram refeitas com o disco novo, no mesmo enquadramento de antes.

### 21.4 As provas

A suíte foi de 189 para 199 provas. As novas e as reescritas desta frente:

| prova | o que exige | medido |
|---|---|---|
| disco plano e duplo | 216 vértices, 72 triângulos, altura zero | 0,0000 |
| borda dissolvida | 72 vértices com alfa zero e 144 com alfa cheio | os dois |
| disco cobre a peça | caixa do disco maior que a do jato nos dois eixos | 0,68 por 0,4896 contra 0,55 por 0,42 |
| contorno redondo | área do contorno acima de 98% da elipse | 98,9% |
| material da sombra | sem luz, alfa entre 0,30 e 0,55, obedece o vértice | alfa 0,45 |
| prioridade de desenho | `render_priority` igual a 1 | 1 |
| sombra no chão | deslocamento com y zero | 0,0000 |
| deslocamento com medida | comprimento igual a `SOMBRA_DESLOCAMENTO` | 0,10 |
| deslocamento com lado | x positivo e z negativo com o sol da cena | os dois |
| luz a pino não move | direção vertical devolve zero | zero |
| disco dentro do tile | disco mais deslocamento dentro do apótema de 0,87 | 0,46 |
| direção lida do sol | `main.gd` lê `-sun.global_transform.basis.z` | a chamada existe |

Para reproduzir:

```
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . \
  --script res://tools/teste_modelos.gd
<godot> --path . --shot=capturas/cap-sombra-jato.png --unidade=jato
```

### 21.5 O que a sombra não resolve

- O disco é uma elipse desenhada, não sombra projetada: ele não muda de forma com o sol, só de lugar, e
  não recebe a sombra das peças vizinhas.
- A coroa visível escurece 23,5 níveis em média. É leitura de altura, não buraco no chão: quem olhar de
  muito perto vê uma elipse.
- A borda é dissolvida por alfa de vértice, sem textura, então a transição tem degraus de 24 lados e não
  um gradiente contínuo.
- A hélice impulsora do drone e as pás do helicóptero continuam paradas, e isso é do `forma`, que entrega
  uma malha por peça, sem osso e sem animação.
- O disco é filho da peça: se a peça girar, o disco gira junto. Hoje nenhuma peça gira na tela, então o
  deslocamento não muda de sentido em jogo.

## 22. As três peças de melhoria de terreno (08/12/2026)

A casa que recebia uma melhoria erguida era o último tampo liso do mapa. O dado, a regra e a
interface existiam desde a frente 55, e a casa melhorada continuava idêntica à casa limpa: nenhuma
peça aparecia. Esta seção cobre a arte e a vista, e não a IA, que é a outra metade declarada em 55.

### 22.1 O que cada peça desenha

As três entram na família do cenário, ao lado da árvore e da rocha: ficam dentro do hexágono, são
lidas de cima pela câmera de 52 graus, não recebem faixa de time, sombra nem deslocamento de voo,
nascem com a base em z=0 no `.forma` (y=0 na cena) e cabem no teto de 60 triângulos do papel.

| peça | o que desenha | triângulos | larg/prof/alt | teto |
|---|---|---|---|---|
| fazenda | casa e celeiro com telhado de duas águas e silo de quatro lados | 56 | 0,415/0,320/0,185 | 60 |
| mina | maciço de pedra com pico, boca funda e viga de madeira | 54 | 0,380/0,347/0,220 | 60 |
| serraria | galpão com telhado de duas águas e duas toras na frente | 56 | 0,320/0,329/0,200 | 60 |

Nenhuma das três entra em `ESCALA_POR_ARQUETIPO`, então a medida da malha pintada é a mesma do
arquivo e a altura de jogo é a do `.forma`. A mais larga é a fazenda, 0,415 de 0,45 do envelope, e a
mais funda é a mina, 0,347 de 0,40; nenhuma encosta na borda do tile.

### 22.2 O custo só não estoura porque as partes não se tocam

O teto de cenário é 60 triângulos, e a conta que vale é a do part `union` do `forma`, não a soma das
partes: peça que encosta ou atravessa outra ganha triângulo novo na união. A fazenda fechou em 56 e
a serraria em 56 depois de separar as toras do galpão; a mina fechou em 54 com o maciço em prisma de
seis lados, o pico em cone de seis lados e a boca cortada dentro do prisma. As versões em que as
partes se tocavam chegaram a 62 e a 76 e foram descartadas. A técnica de modelar é a mesma da árvore
e da rocha: uma linha por parte, uma linha final com a união, cabeçalho de duas linhas com descrição
e custo, e nenhum `mat`.

### 22.3 A vista e o redesenho

`PECA_DA_MELHORIA` em `scripts/modelos3d.gd` é a única tabela que junta o id de
`data/sim/melhorias.json` ao arquétipo desenhado, e `arquetipo_da_melhoria` devolve vazio para id
desconhecido, então melhoria nova sem peça desenha nada em vez de chutar a árvore. `scripts/main.gd`
monta a peça como filha da vista da cidade, com `top_level` e posição em `grid.tile_to_world` mais
`grid.tile_top` da casa, o mesmo ponto que a unidade usa. A assinatura da cidade ganhou o texto das
melhorias erguidas, então a conclusão da obra refaz a cidade e a peça nasce uma vez só; cidade sem
obra mantém a assinatura de antes e não é refeita à toa.

### 22.4 As provas

A suíte foi de 199 para 220 provas: quinze das três peças novas nas provas de cenário (teto, altura,
envelope com base em y=0 e cor do dono) e seis da costura nova, que cobra o catálogo de
`melhorias.json`, o id desconhecido devolvendo vazio e a vista perguntando o arquétipo ao módulo. O
autoteste de cena cobra a peça no tampo da casa melhorada, fora da escala de 1,30 da praça, com o
triângulo do módulo. A seção 5 registra a conta de 189 provas; a 21 levou para 199 e esta leva para
220.

Tabela medida do log:

```
fazenda   0.415/0.185/0.320      0.415/0.185/0.320     0.0000   56  168   1   cenario
mina      0.380/0.220/0.347      0.380/0.220/0.347     0.0000   54  162   1   cenario
serraria  0.320/0.200/0.329      0.320/0.200/0.329     0.0000   56  168   1   cenario
```

### 22.5 O que as três peças não resolvem

- A mina e a serraria dividem o tile com a vegetação procedural: `scripts/vegetacao3d.gd` põe cinco a
  sete árvores em toda floresta e pedra em toda colina, e `_cenario_livre` não exclui a casa
  melhorada, então a peça pode aparecer encostada numa árvore. Excluir a casa melhorada do cenário
  natural exige olhar o estado da simulação dentro de `_cenario_livre` e na assinatura do cenário, e
  ficou fora desta entrega.
- A peça é do terreno, não do prédio: ela não cresce com a população e não muda quando a casa troca
  de dono.
- A peça é estática, como toda peça do mapa: o `forma` entrega uma malha, sem animação, e a obra em
  andamento não aparece no tile.

## 23. As três árvores da floresta (08/12/2026)

A árvore era a última peça de cenário que ainda era uma forma só. A versão anterior desenhava um
ovo de cinco lados com 36 triângulos e tronco escondido, e a câmera de cima lia aquilo como pedra
verde. O dono duvidou da captura, e a resposta não foi maquiar a cor: a peça foi refeita em três
modelos, um para cada silhueta de mata, e cada um entrou no mapa pelo `MultiMesh` de
`scripts/arvores.gd`. As tabelas das seções 4.1, 4.2 e 5 continuam sendo a medição da fase 14,
quando a árvore era uma peça de 50 triângulos e 0,448 de altura; esta seção é o retrato novo.

### 23.1 A forma

São três arquivos, na mesma convenção do resto do `forma`: base em z=0, comprimento no eixo x e
nenhum `mat`. A folhosa (`ferramentas/forma/arvore_folhosa.forma:1-8`) tem tronco de seis lados com
0,21 de altura, miolo de revolução em cinco pontos e sete lados, e dois lobos laterais de seis
lados deslocados; a copa são três volumes altos, e é isso que separa a silhueta dela da outra
peça de copa cheia. O pinheiro (`ferramentas/forma/arvore_pinheiro.forma:1-11`) tem tronco de 0,22
e cinco cones de seis lados empilhados de 0,17 a 0,405, cada um girado 28, 12, 35 e 20 graus, o
que quebra a aresta reta da copa e faz a conífera ler como conífera. A baixa
(`ferramentas/forma/arvore_baixa.forma:1-7`) tem tronco curto de 0,13 e uma copa larga e achatada
de oito lados, com um lobo ao lado deslocado 0,13, para a mata de planície não ser a folhosa
menor.

A primeira versão desta frente ainda era o ovo de cinco lados com 36 triângulos e tronco
escondido. O que mudou não foi só o número: o tronco passou a aparecer entre 0,13 e 0,22 de
altura, a copa ficou estreita, entre 0,31 e 0,42 de largura, e cada peça ganhou uma silhueta
distinta. A folhosa resolve a copa cheia de três lobos, o pinheiro resolve a silhueta alta e
pontuda, e a baixa resolve a copa larga e baixa da planície, que não repete a folhosa menor.

### 23.2 A medida

| peça | arquivo | triângulos | larg/prof/alt | teto |
|---|---|---|---|---|
| folhosa | `ferramentas/forma/arvore_folhosa.forma` | 208 | 0,365/0,312/0,460 | 220 |
| pinheiro | `ferramentas/forma/arvore_pinheiro.forma` | 130 | 0,310/0,268/0,480 | 220 |
| baixa | `ferramentas/forma/arvore_baixa.forma` | 134 | 0,420/0,380/0,340 | 220 |

As três medidas da tabela são em metros. As três somam 472 triângulos. A folhosa é a mais cara e
ainda cabe 12 abaixo do teto; o pinheiro é a mais alta, com 0,48 no `.forma` e 0,495 medidos no
`.glb`; a baixa é a mais larga, com 0,42, e a mais baixa, com 0,34. A diferença de 0,015 na altura
do pinheiro não muda a faixa de prova.

O teto de 220 é por peça e fica em `scripts/arvores.gd:28`, separado do `TETO_CENARIO` de 60 de
`scripts/modelos3d.gd:19`, que continua valendo para pedra, fazenda, mina, serraria e construções.
A razão é o `MultiMesh`: o custo que pesa é triângulo por instância, não chamada de desenho. Com
60, a copa saía como poliedro sem face e a árvore lia como pedra verde da câmera de cima.

A altura final é a da peça mais alta vezes a escala sorteada. A escala da casa vai de 0,82 a 1,30
e o sorteio individual de 0,92 a 1,08, então a conta dá 0,36 a 0,67, dentro da faixa de 0,15 a
0,70 que `tools/teste_arvores.gd:326` cobra. A árvore cresce junto com o tampo que ela pisa, e as
duas travas impedem que a mata de planície vire arbusto e a de serra vire torre.

### 23.3 A cor

Quem pinta é `scripts/arvores.gd`, não o `.glb`. `COR_COPA` é 0,24/0,38/0,19 e `COR_TRONCO` é
0,33/0,24/0,16 (`:60-61`), e cada face recebe fator de topo 1,06, lado 0,82 e fundo 0,52
(`:62-64`), convertidos de sRGB para linear. A regra que separa tronco de copa usa altura
relativa abaixo de 0,40 e raio abaixo de 0,075 (`:68-69`); sem o raio, o ápice da copa sairia
marrom, e sem a altura o colo do tronco sairia verde. A cor de instância multiplica o albedo do
vértice: 0,88 na árvore de dentro da mata e 1,14 na que pegou a beirada (`:73-74`), e é isso que
tira o verde chapado que a vegetação antiga tinha.

### 23.4 A prova

`tools/teste_arvores.gd` tem 92 provas e `TOTAL_ESPERADO := 92` (`:27`). Ela carrega as três
peças e cobra cada uma abaixo de `ARVORES.TETO_DE_TRIANGULOS` (`:108`), a base em y=0, de nove a
dezesseis árvores por casa de floresta, o sorteio semeado pelo endereço da casa, o raio de 0,66, a
altura final entre 0,15 e 0,70 (`:326`) e a tinta de tronco e copa contra a paleta do módulo
(`:365`). Também confere que cada peça tem a própria `MultiMeshInstance3D`, então a mata não
volta a ser uma malha só. A densidade subiu de três a sete para nove a dezesseis depois que o dono
olhou a captura de 08/12/2026 e disse que eram poucas árvores para chamar de floresta; a folga
mínima entre troncos caiu de 0,20 para 0,145 para as copas se encostarem.

Na bateria de 08/12/2026, `teste_arvores` entrou com 92 provas, a bateria fechou em 33 suítes e
13.377 provas com 0 falhas, e o autoteste de cena em 682 provas ok. O detalhe da suíte de
cobertura está em [50-cobertura-de-prova](50-cobertura-de-prova.md), seção 8.

### 23.5 O custo da mata cheia, medido

`build/mata_conta.gd` monta a partida, desliga a névoa, refaz o cenário e lê os números do próprio
nó: no mapa semeado de 34 por 24 casas, 79 casas de floresta (9,7 % do mapa), 970 árvores, média de
12,28 por casa, 1.916 triângulos por casa e 151.374 triângulos na mata inteira. Como a mata é
`MultiMesh`, isso sai em três chamadas de desenho, uma por peça, então o custo de desenho não cresce
com a densidade: cresce só o número de instâncias dentro do mesmo lote. Antes da mudança a média era
de cinco árvores por casa, cerca de 62 mil triângulos; a densidade nova multiplica o triângulo por
2,4 e deixa a chamada de desenho onde estava.

### 23.6 O que as árvores não resolvem

- O tronco é um cilindro de seis lados, sem casca, sem galho e sem raiz. A distância da câmera
  esconde isso, mas quem aproximar vê um poste.
- A silhueta muda entre as três peças e o aperto de copa varia por instância (0,90 a 1,10), mas
  não há variação dentro da mesma peça: duas folhosas têm a mesma copa.
- Não existe árvore caída, toco nem tronco no chão. A mata é só de árvore em pé.
- A peça é estática: o `forma` entrega uma malha, sem osso e sem animação, então o vento não mexe
  na copa.

## 24. Quatro peças de infantaria que não existiam (08/12/2026)

Antes desta madrugada, cinco unidades do catálogo dividiam a malha do guerreiro: batedor,
fundibulário, espadachim, piqueiro e legião. Na tela, um batedor de quatro de movimento aparecia
como soldado de escudo redondo e lança, colado ao guerreiro parado na casa ao lado. As quatro peças
desta seção acabam com quatro desses empréstimos. A legião continua no guerreiro, porque ainda não há
peça própria para ela: sobrou um empréstimo em vez de cinco.

### 24.1 A forma

Cada peça é texto em `ferramentas/forma/`, treze a quinze linhas, e o que separa uma da outra é a
silhueta, não a cor:

| peça | o que a separa do guerreiro |
|---|---|
| espadachim | escudo de torre retangular na frente do peito, espada curta no lugar da lança e crista no alto do capacete |
| batedor | sem capacete, faixa na testa, mochila nas costas e cajado alto na mão direita |
| fundibulário | gorro pontudo, um braço só erguido e o aro da funda com a pedra pendurada |
| piqueiro | pica comprida inclinada a quarenta graus na frente do peito e capacete alto, sem escudo |

A base de todas fica em `z = 0`, como manda `ferramentas/forma/LEIA.md`, então a peça assenta no
tampo da casa sem ajuste na conversão.

### 24.2 O que estourou o teto de triângulos

A primeira versão das três usava `sphere` para cabeça e pedra e um `torus` de doze segmentos para o
aro da funda. A primeira exportação mediu 1.102 triângulos no batedor e 1.424 no fundibulário, contra
o teto de 160 por peça de unidade (`TETO_POR_UNIDADE`, `scripts/modelos3d.gd:18`). A causa é a
primitiva: `sphere(0.05)` nasce com 512 faces, 96 mesmo com `segs=8`, e `torus(0.075, 0.009, segs=12)`
nasce com 144. Depois o `add` da união parte as faces no encontro, então o custo real fica acima da
soma das partes, e uma esfera só come o orçamento da peça inteira.

Duas regras saíram daí: peça de unidade usa só `box`, `cyl` de seis segmentos, `cone` de seis e
`revolve` de seis; e o aro da funda virou um `revolve` de três pontos de perfil, seis segmentos, no
lugar do `torus`.

| versão | espadachim | batedor | fundibulário |
|---|---|---|---|
| primeira, com esfera e toro | 178 | 1.102 | 1.424 |
| só caixa, cone de seis e aro de seis | 146 | 132 | 154 |

Ainda faltaram duas correções no fundibulário. A primeira versão media 0,74 de altura, abaixo do piso
de 0,75 da classe de combate, e por isso a cabeça esférica virou gorro cônico, que levou a peça a
0,78. Depois a largura deu 0,318 contra o envelope de 0,310, e o conserto foi puxar o aro e a pedra de
0,118 para 0,105 em x e encolher o aro de 0,072 para 0,064 de raio. O quadril e o peito também viraram
um bloco só e o braço esquerdo saiu, o que tirou os trinta e seis triângulos que faltavam.

O piqueiro passou por um estouro parecido e por uma armadilha que nenhuma das outras três teve. A
primeira versão media 180 triângulos, vinte acima do teto, porque a pica somava haste de `cyl`, ferro
de `cone` e uma aba redonda no capacete. Tirada a aba, a exportação estrita recusou a peça com
"overlapping/self-intersecting multi-shell mesh": a pica atravessava o tronco a quarenta graus e o
`add` não parte faces em cruzamento, só no encontro, então sobravam quatro cascas se cortando. O
conserto foi mover a pica para a frente do peito, onde ela encosta no tronco em vez de atravessar, e
trocar a haste cilíndrica por uma caixa de dezesseis milímetros de lado. A peça fechou em 128
triângulos, trinta e dois abaixo do teto.

### 24.3 A medida

| peça | `.glb` | triângulos | larg/prof/alt no jogo | faixa de combate |
|---|---|---|---|---|
| espadachim | 32.016 B | 776 | 0,279/0,216/0,782 | 0,75 a 0,82 |
| batedor | 15.196 B | 132 | 0,267/0,248/0,780 | 0,75 a 0,82 |
| fundibulário | 17.576 B | 154 | 0,297/0,200/0,781 | 0,75 a 0,82 |
| piqueiro | 14.772 B | 128 | 0,266/0,530/0,788 | 0,75 a 0,82 |

As quatro entram na faixa e no envelope da classe, com base em 0. A linha do espadachim na tabela é
a peça refeita no Blender, contada na seção 29: a de `forma` tinha 146 triângulos e 0,306/0,187/0,793.
A peça nova é a mais estreita das quatro, 0,279, e ocupa 0,140 para cada lado, 16% do apótema de 0,867
do hexágono.
O piqueiro é a mais funda de todas, 0,530, porque a pica deitada sai pela frente do corpo.

### 24.4 A cor

Quatro tintas em `TINTA`, no mesmo intervalo do guerreiro (0,105/0,098/0,086): espadachim
0,108/0,104/0,096, batedor 0,118/0,104/0,082, fundibulário 0,112/0,100/0,078 e piqueiro
0,104/0,102/0,090. A tinta pinta o corpo,
e a faixa na cor do dono continua sendo o que diz de quem é a peça.

### 24.5 A captura

`build/cap_unidades.gd` monta a partida pelas mesmas duas funções do botão Jogar, cria uma unidade de
cada tipo numa casa de terra livre perto da cidade inicial e captura a 3440 por 1440 com o HUD
escondido e a névoa desligada. O piqueiro entrou depois, e a captura nova é
`build/cap_unidades_c.png`. Na distância de jogo a peça entra na fila sem quebrar a leitura das
outras; o que separa o piqueiro é a pica inclinada, conferida isolada em `build/piqueiro.png`, onde
ela lê como linha na diagonal que sai do peito e passa da altura do capacete. Em `build/cap_unidades_b.png`, no enquadramento de jogo, o escudo do
espadachim lê como retângulo escuro, o cajado do batedor como linha vertical acima do ombro e o aro do
fundibulário como saliência na altura do ombro. Antes disso as três foram conferidas isoladas, em
`build/cap_pecas_unidades.png`, contra guerreiro e lanceiro.

O teste cobra o que a vista cobraria: `tools/teste_modelos.gd` passou a exigir que batedor, espadachim,
fundibulário e piqueiro resolvam para arquétipo próprio, que as cinco peças de infantaria antiga se
separem em caixa por pelo menos 3% numa dimensão e que a legião ainda resolvesse para `guerreiro`,
que era a prova de que o empréstimo diminuiu em vez de só ganhar peça nova; em 09/12/2026 a legião
ganhou peça própria e a prova passou a cobrar o arquétipo `legiao` (seção 26).

### 24.6 O que as quatro peças não resolvem

- A legião desenhava o guerreiro até 09/12/2026. Era o único empréstimo que sobrava, e o mais
  visível deles, porque a legião é a unidade de infantaria mais forte da era clássica. A peça
  própria chegou na seção 26.
- Peça de unidade é malha estática, sem osso e sem animação. Andar, atacar e morrer continuam sendo
  deslocamento e troca de visibilidade, não animação.
- O aro da funda tem seis segmentos e vira caroço a partir da distância de jogo. Um aro redondo de
  verdade pede mais triângulos do que o teto permite hoje.
- A captura é sem HUD, então a barra de vida e o anel de gasto não aparecem nela.

## 26. A legião (09/12/2026)

A seção 24 fechou quatro peças de infantaria antiga e deixou uma dívida escrita: a legião continuava
desenhando o guerreiro. Era o empréstimo mais visível do mapa, porque a legião é a unidade de
infantaria mais forte da era clássica. Esta seção conta a peça que fecha a conta:
`ferramentas/forma/legiao.forma`, a malha em `assets/modelos/legiao.glb`, o arquétipo `legiao` e a
classe `combate`. Com ela os 34 ids de `data/sim/unidades.json` desenham malha própria e nenhuma
unidade do jogo empresta a peça de outra família; a base de 26 ids continua coberta por vinte
arquétipos, e o mapeamento inteiro usa vinte e três. Na conta da seção 4.1 a legião é a décima peça,
e a soma vai de 1.122 triângulos e 3.366 vértices para 1.276 e 3.455.

### 26.1 A forma

A peça tem nove partes: pernas, tronco, cabeça, capacete, crista, escudo, pilo e o ferro da ponta,
todas em `box`, `cyl` e `cone` de seis segmentos, sem `sphere` nem `torus`, que a seção 24.2 tirou do
caminho por causa do custo.

| parte | medida | onde fica |
|---|---|---|
| escudo | 0,19 de largura, 0,05 de espessura e 0,31 de altura | na frente do peito, com a base em z=0,235 |
| crista | 0,20 de comprimento, 0,026 e 0,045 | atravessada no capacete, em z=0,762 |
| pilo | `cyl` de 0,010 de raio e 0,40 de comprimento, inclinado 10 graus | na altura do ombro, com ferro cônico na ponta |

O espadachim já tem escudo, e é por isso que a comparação entre as duas peças importa. O escudo dele
não é mais alto que largo; o da legião tem 0,31 de altura contra 0,19 de largura, então a silhueta é
uma tábua em pé. A crista do espadachim não atravessa a cabeça de orelha a orelha; a da legião corre
nesse eixo, 0,20 no eixo x, e a cabeça lê como capacete com travessa. O terceiro sinal é o pilo: 0,40
de comprimento, quase deitado a 10 graus, saindo do ombro para a frente. Os três sinais separam as
duas peças sem textura nenhuma e sem gastar triângulo que o teto não tenha.

### 26.2 A medida

O exportador imprimiu V=89 e F=154: 154 triângulos e 89 vértices, contra o teto de 160 triângulos por
unidade (`TETO_POR_UNIDADE`, `scripts/modelos3d.gd:18`). Sobram seis triângulos de folga, o mesmo que
o fundibulário tem.

| grandeza | medido | limite da classe `combate` |
|---|---|---|
| largura | 0,260 | 0,310 |
| altura | 0,807 | faixa de 0,75 a 0,82 |
| profundidade | 0,501 | 0,630 |
| base | 0,0000 | 0 |
| triângulos | 154 | 160 |

A linha da tabela medida no log fecha com isso: `legiao 0.260/0.807/0.501 0.260/0.807/0.501 0.0000
154 462 1 combate`. A legião é a peça mais alta da classe de combate, com 0,807, sete milésimos acima
do lanceiro (0,800), e a segunda mais funda, 0,501, atrás só do piqueiro com 0,530. A profundidade vem
do pilo deitado, que sai pela frente do corpo como a pica do piqueiro. Na cena a peça é montada com
escala 1,28, como todas as unidades.

### 26.3 A cor

A tinta é `Color(0.106, 0.100, 0.088)`, no mesmo intervalo do guerreiro (0,105/0,098/0,086) e do
espadachim (0,108/0,104/0,096), um milésimo acima de um e dois abaixo do outro. A tinta pinta o
corpo, e o que separa a legião do espadachim na tela é a silhueta, não o tom; a faixa na cor do dono
continua sendo o que diz de quem é a peça.

### 26.4 A prova

`tools/teste_modelos.gd` foi de 239 para 243 provas. A legião entrou em `DE_UNIDADE`, e por isso a
suíte ganhou quatro provas de envelope, porque ela mede quatro por unidade: largura, profundidade,
faixa de altura e base em 0. A prova de arquétipo trocou de lado em vez de somar: antes ela cobrava
`arquetipo_de("legiao") == "guerreiro"`, agora cobra `"legiao"`, e a caixa da peça entra na separação
de 3% junto com as outras cinco da infantaria antiga, sem reprovar o par mais junto.

O resto da bateria confirma: as 33 suítes somam 13.401 provas com 0 falhas, o autoteste de cena segue
em 682 provas ok, o portão de constantes mede 1200 constantes de arquivo com zero sem uso e o
`validar.cmd` fecha com 0 aviso.

A captura que mostra a peça na fila de unidades é `build/cap_unidades_c.png`, a mesma montagem da
seção 24.5, a 3440 por 1440, com o HUD escondido e a névoa desligada. Isolada, `build/legiao.png` é o
render isométrico do exportador, e nele o escudo em pé e a travessa do capacete aparecem antes de
qualquer detalhe.

### 26.5 O que a legião não resolve

- Peça de unidade é malha estática, sem osso e sem animação. Andar, atacar e morrer continuam sendo
  deslocamento e troca de visibilidade, e o pilo não sai da mão em ataque nenhum.
- A 40 pixels de distância, o que separa a legião do espadachim é a silhueta do escudo, não o
  detalhe: a travessa da crista e o ferro da ponta somem antes disso. A peça acerta a leitura de
  família, não a leitura individual.
- O escudo é uma caixa de 0,05 de espessura, sem curvatura e sem umbo, e a crista é uma caixa reta.
  O teto de 800 paga curvatura, mas ela custa um corte em outro lugar da peça enquanto o material de
  textura compartilhada não chega (seção 27).
- A captura é sem HUD, então a barra de vida e o anel de gasto não aparecem nela.

## 27. O teto de 800, a peça no Blender e a cor autoral (09/12/2026)

A legião da seção 26 provou que o gargalo não era a peça, era o teto: a `forma` só entregava silhueta
de 154 triângulos, e qualquer detalhe a mais estourava o limite de 160. O dono autorizou duas
mudanças na madrugada de 09/12/2026: o teto por unidade foi de 160 para 800 triângulos e a peça
passou a poder carregar cor própria, com material e textura compartilhados numa frente seguinte.

### 27.1 Por que 800

O 160 nasceu do que a `forma` entregava sem `decimate`, não de um orçamento de jogo. O Blender 4.5.3
roda sem interface nesta máquina (`D:\IA\blender-4.5.3-windows-x64\blender.exe --background
--python`), triangula sob medida e exporta GLB com cor de vértice. O mesmo soldado que saía com 154
triângulos e lia como bloco verde saiu com 776 e silhueta legível: crista no alto, escudo vermelho com
aro dourado, pilo em pé e pernas nuas aparecem na captura em tamanho de tela. Com o teto em 800, as 23
peças de unidade somam 4.012 triângulos e 12.036 vértices, custo trivial para a RX 7600.

### 27.2 A peça e as armadilhas do caminho

O construtor é um script Python (`ferramentas/blender/soldadinhos/legiao3_bpy.py`, versionado desde
09/12/2026) que monta a
peça com caixa, cone e esfera de baixa divisão, aplica bisel, triangula com `SHORT_EDGE` e mede antes
de exportar: um laço `while` corta com `DECIMATE COLLAPSE` só quando a contagem passa do teto, e
imprime `corte N: M triangulos`. Três armadilhas custaram rodada e ficam registradas:

- Moeda de fundo: a esfera de oito segmentos por cinco anéis estoura sozinha e leva a peça de 500 para
  900 triângulos. Ela é a única parte que precisa de corte medido, nunca de `decimate` no fim.
- Exportação vazia: criar câmera e luz para o render rouba a seleção, e o `export_scene.gltf` com
  `use_selection=True` gravou um GLB de 132 bytes. O export só vale com seleção limpa e o objeto
  marcado como ativo de novo.
- Nome do nó: a suíte exige um nó de desenho só, com o mesmo nome nas 28 peças. O objeto do Blender
  tem que se chamar `forma_mesh`, senão a prova `todo GLB entrega um nó de desenho só` fica vermelha.

A primeira versão saiu com o pilo deitado atravessando o corpo, com a ponta encostando no chão, o que
lê como erro de montagem. O pilo ficou em pé na frente do braço direito, e a profundidade da peça caiu
de 0,516 para 0,244: a legião é hoje a peça mais alta da classe `combate` (0,816) e a mais estreita em
profundidade. Envelope conferido: 0,308 por 0,244 por 0,816.

### 27.3 A cor autoral e a faixa na cor do dono

Peça pintada e faixa de time brigavam. A regra antiga pintava de verde todo vértice acima de 58 % da
altura, o que apagava o vermelho do escudo e cortava a peça na diagonal. A solução tem dois passos:

- `_ganho_da_cor_autoral` mede a cor de vértice que veio do GLB e devolve zero quando ela é uniforme
  ou ausente. Com ganho zero, a peça usa `TINTA`, como as de `forma`.
- com ganho positivo, a faixa vira um banho suave: peso 0,12 no pé e 0,85 no alto, com
  `smoothstep(0.86, 0.96, relativo)`. O dono continua identificando a peça pelo alto, e o escudo
  mantém a cor de autor.

`FAIXA_DE_TIME_AUTORAL`, `BANHO_DE_TIME_AUTORAL` e `PESO_DE_TIME_AUTORAL` são as três constantes
novas, e a suíte cobra a distância da cor do alto e do pé até a cor do dono em dois donos diferentes.
O banho saiu em 09/12/2026, quando o brilho autoral deixou de ser normalizado: hoje o alto leva corte
reto com peso 1,0 e a constante do banho não existe mais. Ver 32.7.

### 27.4 O que a suíte passou a cobrar

`tools/teste_modelos.gd` foi de 243 para 246 provas: duas de cor autoral (número de matizes da legião
e a distância dela até o guerreiro) e uma de faixa. `TOTAL_ESPERADO` foi para 246. A bateria inteira
foi de 13.401 para 13.404 provas, sem falha; o `--autotest` fechou em 682 provas ok, o portão de
constantes mediu 1203 constantes de arquivo e o `validar.cmd` fechou com zero aviso. A captura de tela
cheia é `build/cap_legiao3.png`, com o recorte de quatro vezes em `build/zoom_legiao3.png`.

### 27.5 A régua da prova de textura do terreno mudou na mesma rodada

A serra nova pôs relevo e sombra na faixa que a prova de textura mede, e a conta de variação fina caiu
de 1,49 para 1,04 sem a textura ter mudado. A prova passou a medir a faixa do meio do quadro chapado e
a cobrar o ganho absoluto, medido em 2,19 de razão e 0,0027 de ganho. O detalhe está em
[07-testes](07-testes.md), na camada 1.

### 27.6 O que esta frente não resolveu

- Vinte e duas das vinte e três peças de unidade continuam as de `forma`, com 160 de teto e sem cor
  autoral. A legião é a única refeita no Blender.
- Material e textura compartilhados foram autorizados pelo dono e ainda não existem: hoje a peça usa
  material único por unidade, como as outras, e a cor vem de vértice.
- A peça é malha estática, sem osso e sem animação; o pilo não sai da mão em ataque nenhum.
- A 40 pixels, o que separa a legião do espadachim continua sendo a crista e o escudo vermelho.

## 28. O material e a textura compartilhados das unidades (09/12/2026)

A seção 27 deixou uma dívida: a legião passou a ter cor autoral, mas o material continuava o da
cidade, chapado e sem textura nenhuma. O dono autorizou material com textura compartilhada na mesma
decisão do teto de 800, e esta frente fez valer para as 23 peças de unidade.

### 28.1 Por que a textura é gerada em memória e em triplanar

Nenhuma das 23 peças traz coordenada de textura: a `forma` e o exportador do Blender gravam posição,
normal e cor de vértice, e nada de UV. Textura em imagem não teria onde cair. Havia duas saídas:
refazer os 23 GLB com UV, ou projetar em triplanar, que usa a posição da peça no espaço local como
coordenada. A segunda resolve as 23 peças com três linhas de material e nenhum reimport.

A imagem também não virou arquivo: ela é montada uma vez, quando a primeira peça é desenhada, numa
imagem de 256 por 256 em `FORMAT_RGBA8`, com três senos de frequência inteira sobre o lado, grosso em
x, médio na diagonal e fino em y. Cada termo fecha em zero e no lado, então o tile repete sem
emenda, o que dispensa gerador de ruído e mantém o resultado igual em qualquer máquina.

### 28.2 O grão medido e o grão descartado

A primeira tentativa usou força 0,30 e escala 2,2. Na captura em tamanho de tela a peça de 40 pixels
virou mancha de camuflagem: o escudo lia como dois tons crus e a coxa parecia suja. A segunda usa
força 0,16 e escala 6,0, e a mesma peça lê plana, com grão fino, que é o que um material faz a essa
distância. A comparação lado a lado está em `build/compara_grao.png`, 0,30 à esquerda e 0,16 à
direita, ampliada cinco vezes.

O grão só escurece: o valor vai de 0,84 a 1,00, então a cor do vértice continua mandando no matiz e
na faixa de time. Material texturizado que clareia estoura o branco no alto da peça, que é justamente
onde o sol bate.

### 28.3 O que a suíte passou a cobrar

`tools/teste_modelos.gd` foi de 246 para 250 provas: a textura é a mesma imagem em duas chamadas, o
material cai em triplanar, o tile fecha em x com a emenda do tamanho de um passo, e o grão escurece
sem apagar. A bateria foi para 13.408 provas, sem falha; o `--autotest` fechou em 682 provas ok, o
portão de constantes mediu 1207 constantes de arquivo e o `validar.cmd` fechou com zero aviso.
Esses números são os da textura, antes das duas provas da seção 29.3.

O material da cidade continua outro, o de `construcao.gd`, sem textura: prédio com grão de tecido lê
como erro de escala, e esta frente é das unidades.

### 28.4 O que ainda não existe

- A textura é cinza e só escurece: não há mapa de normal, nem aspereza variável, nem metal.
- Peça de cenário (árvore, rocha, fazenda, mina, serraria) segue no material da cidade, sem grão. A
  seção 29 conta que a árvore pegou o grão das unidades por engano antes disso ficar valendo.
- Vinte e duas peças de unidade continuam as de `forma`, agora com grão, mas com o desenho antigo.
- O grão é fino de propósito e a 40 pixels ele quase não aparece: quem separa as peças continua sendo
  silhueta e cor, não textura.

## 29. O espadachim ganha corpo orgânico no Blender (09/12/2026)

O dono mandou dois links, o fork `CheshireJCat/blender` e o `AIGODLIKE/GenesisCore`, e perguntou se
ajudavam a modelar melhor, junto com um print em que a árvore aparecia com a textura errada. A
resposta honesta é que nenhum dos dois gera a peça: o fork é o Blender com ajustes de interface e o
GenesisCore é um conjunto de nós de geometria. O que muda o desenho é a base da malha, e foi isso que
esta frente provou, com o espadachim refeito do zero fora do `forma`.

### 29.1 Corpo orgânico por modificador, não por caixas empilhadas

A peça antiga era caixa, cone de seis e aro de seis, 146 triângulos. A nova nasce de vinte pontos
nomeados de esqueleto, com raio lateral e raio de frente por ponto, ligados por dezenove arestas,
sobre os quais entram o modificador `SKIN` e um `SUBSURF` de nível 1, ambos aplicados antes da
exportação. O corpo fica com 466 triângulos e lê como volume contínuo, com cintura, ombro e coxa, em
vez de bloco.

O que o corpo sozinho não dá, entra como peça separada e é o que separa um soldado de um manequim:
greva de ferro na canela, botina com bico, saia curta de túnica abaixo do cinto, ombreira em cada
ombro, elmo com borda e botão de ouro, escudo redondo com umbo e espada com guarda. Tudo isso é
caixa, cone e bola, como nas outras peças, e a diferença é que agora tem um corpo embaixo.

### 29.2 A medida da peça

| item | valor |
|---|---|
| triângulos | 776, dentro do teto de 800 |
| vértices | 435 |
| arquivo | 32.016 B |
| largura / profundidade / altura | 0,279 / 0,216 / 0,782 |

O envelope de combate da classe é 0,310 de largura e a primeira montagem deu 0,419, porque o escudo
ficava ao lado do corpo. Foram cinco correções medidas, não chutadas: escudo de 0,100 para 0,072 de
raio e inclinado 25 graus para projetar menos em x, espada de 0,150 para 0,112, cotovelo de 0,132
para 0,118, mão de 0,140 para 0,118 e ombro de 0,105 para 0,098. Cada passo foi medido no GLB, porque
o `teste_modelos` reprova a peça inteira quando a largura passa.

Havia ainda duas reprovações que não são de desenho. A base da peça ficava 0,0045 acima do chão
porque o `DECIMATE` move vértices depois do nivelamento, e o conserto foi nivelar depois do corte. E
o par guerreiro e espadachim empatava em 2,4% de largura, abaixo dos 3% que a suíte exige para as
seis peças de infantaria antiga se separarem na tela: com 0,279 a peça abre 5% para o guerreiro e 6%
para o fundibulário.

### 29.3 O que a suíte passou a cobrar

`tools/teste_modelos.gd` foi de 250 para 252 provas, e as duas são do material de cenário: uma cobra
que o material de árvore e fazenda é o chapado e não tem textura ligada, a outra cobra o roteamento
de `material_da_peca`, que manda peça de cenário para o chapado e peça de unidade para o texturizado.
A bateria fechou em 33 suítes, 13.410 provas e nenhuma falha, com `teste_modelos` em 252; o
`--autotest` somou 690 provas ok porque `main.gd` ganhou uma prova de cena, o portão de constantes
mediu 1207 e o `validar.cmd` fechou com zero aviso.

### 29.4 A cor autoral e a armadilha do anel

A cor por vértice é pintada por faixa de altura, e a primeira tentativa pintou greva entre 0,105 e
0,300 de altura. Não apareceu no render: o `SKIN` só cria anel nos vinte pontos do esqueleto, então a
faixa pegou dois vértices no meio do osso e o resto interpolou. A pintura passou a usar só cortes que
caem em anel, tornozelo, quadril e pescoço, e o que precisava de faixa estreita virou peça própria.

O render também enganava. O primeiro saiu lavado, com a malha branca e a bota bege, porque o sol
estava em 3,2 e a paleta foi escolhida para 1,0: tudo acima de 0,31 estourava em branco. Com sol em
1,15, preenchimento em 0,42 e transformação de visão `Standard` em vez do AgX padrão, a paleta
aparece como ela é, e é essa a imagem que vale para julgar cor.

### 29.5 A árvore com a textura errada

O print do dono estava certo. Quando o material das unidades ganhou o grão compartilhado, a árvore e
o resto do cenário passaram a receber o mesmo material, porque `main.gd` entregava o material da
unidade para a vegetação. Agora existe `material_do_cenario()`, chapado, sem textura, e
`material_da_peca(arquetipo)` roteia peça de cenário para ele. A captura `build/mini_esp.png` mostra
a copa lisa e a unidade com grão no mesmo quadro.

### 29.6 O que ainda não existe

- Batedor, fundibulário e piqueiro continuam as peças de `forma`, de 132, 154 e 128 triângulos.
- A peça é uma malha só, sem osso: não há caminhada, ataque nem morte animados.
- O elmo esconde o rosto, e a essa distância o rosto não é o que identifica a peça.
- A luz do render dos scripts de `ferramentas/blender/soldadinhos` é de estúdio e não é a do jogo: ela serve para julgar forma e
  paleta, não para prever como a peça aparece no mapa.

## 30. O batedor: capuz, capa e dardo (09/12/2026)

Segunda peça a sair do `forma`, e a primeira feita para ser reconhecida pelo que veste e não pelo que
carrega na mão. O espadachim se identifica pelo escudo redondo; o batedor não tem escudo, não tem
elmo e não tem armadura, então a silhueta dele tinha de ser outra coisa: capuz, capa e um dardo
encostado no ombro.

### 30.1 O que a peça tem

| parte | como foi feita | para que serve |
|---|---|---|
| corpo | esqueleto de 20 pontos com `SKIN` e `SUBSURF` 1, igual ao espadachim | volume contínuo com cintura e ombro |
| capuz | esfera de pano recuada em Y, com ponta caída atrás e gola fina | cabeça coberta, sem elmo |
| abertura | oval escura adiantada em Y | le como rosto na sombra do capuz |
| capa | cone de 12 lados achatado em Y e deslocado para trás | a silhueta que separa do resto |
| dardo | haste de madeira, ponta de ferro e duas voltas de corda no punho | ofício de batedor |
| alça | tira de couro atravessada no peito | explica a bolsa e a capa presas |
| botina e canela | caixa com bico e duas voltas de pano | perna sem greva, que greva é armadura |

A cor por vértice segue a mesma regra do espadachim, faixa por altura: botina de couro abaixo de
0,070, calça de pano até 0,340, gibão de couro até 0,630 e pele acima disso. Nada de ferro no corpo,
porque ferro é do espadachim e do legionário.

### 30.2 A medida da peça

| item | valor |
|---|---|
| triângulos | 776, dentro do teto de 800 |
| vértices | 439 |
| arquivo | 32.416 B |
| largura / profundidade / altura | 0,284 / 0,273 / 0,801 |

A peça anterior, de `forma`, tinha 132 triângulos e media 0,267 por 0,248 por 0,780. A largura nova
cabe no envelope de 0,310 e a altura cabe no teto de 0,82 da classe, com 0,801.

### 30.3 Sete renders até a peça ficar de pé

O primeiro render é o retrato de tudo que estava errado de uma vez, e vale registrar porque cada
conserto foi medido no GLB, não no olho:

1. A capa eram duas tábuas de 0,088 por 0,038 por 0,400 presas nas costas. No render virou painel reto
   flutuando ao lado do corpo. Virou cone de 12 lados achatado em Y.
2. O dardo estava em 0,878 de altura, acima do teto de 0,82, e a inclinação de 9 graus em Z levava a
   largura a 0,310, colada no envelope. Desceu para 0,801 e a inclinação caiu para 2 graus.
3. A profundidade deu 0,243, que empata com os 0,244 da legião e reprova a prova de 3%. A capa recuou
   de 0,048 para 0,078 em Y e a peça fechou em 0,273, doze por cento acima da legião.
4. O cone da capa, com 0,152 de raio, era sozinho responsável pela largura de 0,304. Estreitou para
   0,92 em x e a largura caiu para 0,284.
5. O rosto era uma bola de pele saindo do capuz, lida como focinho. Recuou, achatou e ficou um
   polígono claro solto no pano.
6. Pintada de sombra e encostada no capuz, a oval saía picada, porque a superfície da esfera do capuz
   cortava ela em fatias.
7. Adiantada em Y, a oval inteira aparece e le como a abertura do capuz. É a versão que ficou.

A lição é a mesma da seção 29.4: o que se mede no GLB é a única coisa que não engana, e o render
serve para julgar forma e cor depois que as quatro provas numéricas passam.

### 30.4 A captura no mapa e a cor da peça

`build/cap_batedor.png` é a peça sozinha no mapa, enquadrada em 2560x1440. A silhueta funciona: capa,
capuz e dardo aparecem, e a peça se distingue do espadachim a distância de jogo. Na primeira versão,
porém, a peça saiu preta. A primeira leitura culpou `_pintar()`, que mede a média da peça e reescala
tudo para a tinta da classe, e essa leitura estava errada: medido do mesmo jeito, o batedor e o
espadachim dão a mesma média, porque a normalização preserva a diferença relativa entre as partes
e só muda o brilho absoluto.

O problema era a paleta da própria peça. Capa e gibão estavam a 28% um do outro em luminância, o
que a essa distância some. A correção escureceu capa e capuz e clareou gibão, calça, botina e pele.
A medição é feita no mesmo recorte das duas capturas, com o capim do entorno como referência: o
batedor tinha 49 níveis entre o percentil 10 e o 90, agora tem 88, contra 85 do espadachim, com o
capim em 100 nos três quadros. Ou seja, a peça passou a usar a mesma faixa tonal das outras.

| peça | média | p10 | p90 | faixa p10 a p90 |
|---|---|---|---|---|
| batedor antes | 57,4 | 32,9 | 81,7 | 48,8 |
| batedor depois | 63,5 | 32,2 | 119,8 | 87,7 |
| espadachim | 65,3 | 34,9 | 119,8 | 84,9 |

Os números são níveis de 0 a 255 na captura, e o fundo de capim em volta ficou em 100 nos três, então
a comparação vale. O que a medição também mostrou é que a peça não é mais escura que as outras de
combate: as duas ficam em torno de 64 contra 100 do capim. Se o dono achar a infantaria escura no
mapa, a mudança é de `TINTA` e de luz de cena, que valem para as 23 peças ao mesmo tempo, e essa
sim é uma frente própria.

### 30.5 O que ainda não existe

- Fundibulário e piqueiro continuam as peças de `forma`, de 154 e 128 triângulos.
- A peça é uma malha só, sem osso, então não há passo, ataque nem morte.
- O capuz esconde o rosto de propósito: a essa distância o rosto não identifica ninguém.
- A cor da peça no mapa depende de `_pintar()`, que leva a média da peça para a tinta da classe: a
  diferença relativa entre as partes sobrevive, o brilho absoluto é que fica no da classe.

## 31. O fundibulário: de `forma` para Blender (09/12/2026)

Terceira peça a sair do `forma`, e a primeira em que o problema não foi a forma e sim a cor. O
fundibulário é o soldado que arremessa pedra com funda: não tem elmo, não tem escudo, não tem
armadura e não carrega arma de haste. O que sobra para identificar ele é a funda pendurada na mão e a
perna nua.

### 31.1 O que a peça tem

| parte | como foi feita | para que serve |
|---|---|---|
| corpo | esqueleto de 21 pontos (o queixo é novo), `SKIN` e `SUBSURF` 1 | volume contínuo com cintura e ombro |
| túnica | cone de 12 lados em terracota, barra escura e cinto de couro acima do pano | a peça veste pano curto e não vestido |
| lenço | esfera de couro achatada em Z, com ponta caída atrás | cobre o crânio, que no `Skin` fecha quadrado |
| olhos | duas caixas escuras adiantadas em Y | único rosto legível a 40 px |
| sandália | sola e duas tiras por pé | perna nua contra a botina do batedor |
| bolsa | caixa de couro com três pedras na boca | explica a munição da funda |
| funda | corda clara saindo do punho para a frente e para baixo, bolsa de couro e pedra na ponta | ofício de fundibulário |

A cor por vértice usa faixa por altura e por eixo, porque braço é altura de tronco: pé de couro abaixo
de 0,048, perna de pele até 0,330, túnica de terracota até 0,620 e pele acima; acima de 0,440 e fora
de 0,098 do eixo a cor é pele, que é o braço da túnica sem manga.

### 31.2 A medida da peça

| item | valor |
|---|---|
| triângulos | 776, dentro do teto de 800 |
| vértices | 449 |
| arquivo | 32.136 B |
| largura / profundidade / altura | 0,293 / 0,322 / 0,774 |

A peça anterior, de `forma`, tinha 154 triângulos e media 0,297 por 0,781 por 0,200, com altura no
lugar da profundidade: era uma tábua em pé. A largura nova cabe no envelope de 0,310 e a altura cabe
entre 0,75 e 0,82 da classe.

A profundidade é o que separa a peça das outras cinco. As larguras da infantaria antiga se
amontoam entre 0,266 e 0,308, e 0,310 é teto duro, então largura não serve de separador; as alturas
se amontoam entre 0,764 e 0,816. A profundidade espalha de 0,216 a 0,530. A pedra da funda em -0,248
leva a peça a 0,322, dezoito por cento acima do batedor, trinta e dois por cento acima da legião e
quarenta por cento abaixo do piqueiro. É a única peça de infantaria antiga que se estende para a
frente, e é isso que a prova de 3% mede.

### 31.3 Treze renders, e três diagnósticos errados

Vale registrar o caminho porque três dos treze renders atacaram o problema errado:

1. O primeiro braço de arremesso subia até a altura da cabeça, e as cordas e a pedra ficavam
   enterradas dentro do capuz e da cabeça: o braço virava um cano atravessando o peito.
2. A saia da túnica, com 0,200 de altura e 0,118 de raio, lia como vestido. Encurtou.
3. O cabelo era uma esfera em cima do crânio e lia como capacete de pano.
4. A oval do rosto lia como tapa-olho.
5. O braço cruzava a barriga por mais dois renders. O erro era de posição, não de forma: o punho
   precisa sair do contorno do tronco ou descer ao lado dele.
6. A primeira paleta era 70% de linho claro e a peça inteira saiu como um borrão pálido no render e
   como um bloco marrom no mapa. A paleta virou terracota escura de um lado e pele clara do outro.
7. O cinto ficou soterrado sob o pano da túnica e a cintura desapareceu: o cinto subiu para 0,398 e a
   saia desceu para 0,291.
8. A coxa atravessava a saia de 0,092 de raio e aparecia como uma mancha clara no pano. A saia abriu
   para 0,112.
9. A barra da túnica em vermelho vivo dava três vermelhos na peça, e o acento quente perdia o
   sentido: a barra virou couro escuro.
10. A tira de couro na testa caía na mesma altura dos olhos e o rosto virava três faixas horizontais.
11. O nariz de caixa lia como bico de perfil. Saiu.
12. As mangas em bola de terracota viravam dragonas de uniforme; a túnica virou sem manga.
13. O lenço com anel claro de couro virava boina com aba. O anel saiu e o pano desceu.

O que decidiu a peça foi a pose, não o detalhe: com o braço desceu ao lado do corpo, a corda passou a
aparecer inteira como uma linha clara do punho até a pedra na altura do joelho, e a pedra continuou
dando a profundidade que a prova exige. Enquanto o braço atravessava a frente do tronco, nenhum ajuste
de cor resolvia, porque o problema era a silhueta.

### 31.4 A captura no mapa

`build/cap_fund_solo.png` é a peça sozinha, no mesmo enquadramento e no mesmo recorte usado para o
batedor e o espadachim, com o capim em 100 como referência. A peça ficou em média 76, com faixa de 90
níveis entre o percentil 10 e o 90, contra 63,5 e 88 do batedor: a peça nova não repete o problema de
sair preta.

| peça | média | p10 | p90 | faixa p10 a p90 |
|---|---|---|---|---|
| fundibulário | 76,0 | 38,3 | 127,9 | 89,7 |
| batedor | 63,5 | 32,2 | 119,8 | 87,7 |

O percentil 50 do fundibulário é 72,5, o que confirma que a peça tem metade escura (túnica, lenço,
couro) e um quarto claro (pele), e não uma faixa só.

### 31.5 O que ainda não existe

- O piqueiro continua a peça de `forma`, de 128 triângulos.
- A peça é uma malha só, sem osso, então não há passo, arremesso nem morte.
- A funda é estática: a pedra não sai da bolsa.
- O rosto tem dois olhos e nada mais; a essa distância o rosto não identifica ninguém.

## 32 O soldadinho, e os dois erros que deixavam toda peça preta (09/12/2026)

### 32.1 A virada de estilo

O dono pediu, com a peça de forma na frente: "Que tal mudarmos a abordagem para modelos parecidos com
aqueles soldados de brinquedo? Acredito que isso possa facilitar a modelagem." A ideia resolve o
problema pela raiz: soldado de brinquedo é volume simples, cilindro e caixa, com cor chapada e
contraste alto entre as partes, que é exatamente o que sobrevive a quarenta pixels de tela.

`ferramentas/blender/soldadinhos/fund_brinquedo.py` constrói a peça em 249 linhas com sete primitivas: `caixa`, `cone`,
`cilindro`, `bola` e as três de apoio. A tabela de peças da v3, com altura em metro:

| parte | forma | altura | cor |
|---|---|---|---|
| botas | caixa com chanfro | 0,039 | couro escuro |
| pernas | cone de 10 lados | 0,201 | calça cáqui |
| saia da túnica | cone de 12 lados | 0,360 | terracota |
| cinto e fivela | caixa | 0,414 | couro e amarelo |
| tronco | cone de 12 lados | 0,498 | terracota |
| mangas | cone de 10 lados | 0,522 | terracota clara |
| braços e mãos | cilindro e bola | 0,360 | pele |
| cabeça | bola achatada | 0,664 | pele |
| barrete e pompom | bola achatada | 0,700 e 0,758 | couro e amarelo |
| olhos | duas bolas | 0,672 | quase preto |
| funda e pedra | dois cilindros e uma bola | 0,244 | corda e pedra |

Medida da v3 no diagnóstico de peça: `largura 0,269 altura 0,774 fundura 0,332`, 776 triângulos, 446
vértices, 36.532 bytes. A fundura é o que separa a peça das cinco irmãs, e ela sobreviveu: 17,8 % de
folga contra o batedor, 26,5 % contra a legião, 34,0 % contra o guerreiro, 35,0 % contra o espadachim e
37,4 % contra o piqueiro.

### 32.2 O erro que deixava toda peça preta

A peça foi instalada e capturada no mapa, e saiu preta. Não era a peça: era o material.

`scripts/modelos3d.gd` escrevia `mat.specular = 0.15`. `specular` é nome do Godot 3; no Godot 4 o
campo se chama `metallic_specular`. A atribuição levanta erro de script dentro de `material_unico()`,
a função aborta e devolve nulo, e `main.gd` grava `material_override = null` em toda unidade da
partida. A peça passa a ser desenhada pelo material padrão do GLB, sem cor de vértice e sem grão.

O erro não aparecia em lugar nenhum porque a chamada acontece dentro de uma fábrica com cache, no
meio da montagem da partida: o jogo segue rodando, só que sem material. Cinco capturas seguidas
mediram a coisa errada por causa disso, incluindo o teste de desligar sombra, que devolveu pixels
idênticos e parecia provar que a sombra não tinha culpa.

A prova de que era o material foi uma sonda: com `albedo_color` posto em magenta puro, nenhum pixel
magenta apareceu na captura. Foi trocado por `metallic_specular`, o magenta saiu, e a cor voltou.

### 32.3 O erro que deixava a peça preta só de longe

Com o material aplicado, a peça ficou preta do mesmo jeito, e agora com a medida certa: o corpo saía
com luminância média 52 contra 100 do capim em volta. O material estava sendo usado, a cor de vértice
média era 0,459 e o albedo branco, então sobrava a textura.

`textura_compartilhada()` criava a imagem com `Image.create(lado, lado, true, FORMAT_RGBA8)`, com
mipmaps ligados, pintava só o nível 0 e entregava a imagem assim para `ImageTexture.create_from_image`.
Os níveis abaixo do zero nascem zerados nesse caminho, ou seja, pretos. A seis passos de distância a
tela pede mip baixo e a cor aparece; a dezoito passos, que é a distância de jogo, o triplanar pede mip
alto e amostra a cadeia preta. Era isso o "soldadinho preto": a peça tinha cor, e a distância a comia.

A correção é uma linha, `img.generate_mipmaps()`, antes de criar a textura. Medida da mesma peça no
mesmo enquadramento de dezoito passos:

| estado | luminância p50 do corpo | p10 | p90 |
|---|---|---|---|
| mip preto | 7,1 | 3,0 | 119,0 |
| mipmap gerado | 93,0 | 37,0 | 254,0 |

`build/folha_antes_depois.png` mostra as duas peças, fundibulário e batedor, antes e depois. O batedor
também estava preto, e a correção vale para ele: era o mesmo caminho de material.

### 32.4 O que os testes não pegaram

Nenhuma prova olhava o que a tela mostra. `_conferir_cache_e_material()` compara o ponteiro da textura,
o `vertex_color_use_as_albedo` e o grão do nível 0, e tudo isso estava certo; o que estava errado era o
nível 6 da cadeia de mip. E `_conferir_cor_autoral()` mede a cor de vértice, que também estava certa.

As duas falhas têm a mesma forma: o dado existe e está correto na memória, e o desenho na tela não
usa esse dado. Por isso a regra de conferir o desenho capturado, e não a estrutura, continua valendo
mais que qualquer asserção de objeto.

### 32.5 O que ainda não existe

- O piqueiro ainda é a peça de `forma`, de 128 triângulos, a última da infantaria antiga (fechado na
  seção 33, mesma data).
- O estilo soldadinho existe só no fundibulário: guerreiro, espadachim, legião, batedor e piqueiro
  seguem orgânicos (o piqueiro fechou na seção 33).
- A funda é estática: a pedra não sai da bolsa.
- O rosto tem dois olhos e nada mais.
- A peça é malha única, sem osso, então não há passo, arremesso nem morte.

### 32.6 A base do arquivo, e a origem que o join herda

`_conferir_arquivo()` cobra a base do AABB em y=0 dentro do próprio GLB, justamente para que uma peça
modelada fora do chão não fique escondida pela correção que `_pintar()` faz na hora de desenhar. A v3
falhou nessa prova com `fora fundibulario=0.0390`.

A causa é o `join()`. `juntar()` deixa a primeira peça da lista como ativa, e a primeira peça é a bota
esquerda, criada em `(0,062, -0,014, 0,039)`. O objeto final herda a origem dessa bota, então os
vértices passam a ser medidos a partir dela e o nó do GLB sai com
`translation (-0,062, 0,039, 0,014)`. Dentro do Blender nada parece errado, porque o desenho compensa
a translação; no arquivo, a base fica 3,9 cm acima do chão, e só medindo o nó aparece.

A correção é assar a transformação no dado, com
`bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)`, logo depois do `join()` e
antes do corte de triângulos e de nivelar a base. A v5 sai com o nó sem transformação, `min y = 0,000`
e `0,268 / 0,775 / 0,331` de largura, altura e fundura, com os mesmos 776 triângulos, 446 vértices e
36.532 bytes da v3.

### 32.7 A faixa de time depois do brilho autoral

`GANHO_MAXIMO` mudou o que `_conferir_cor_autoral()` mede. Antes toda peça autoral era normalizada
para a luminância da tinta da classe, cerca de 0,10 em linear; agora ela chega na tela com o brilho que
saiu do Blender, até 0,88. Com a peça mais clara a prova passou a falhar na legião: o pé ficava a
0,097 da cor do dono e o alto a 0,133, ou seja o pé parecia mais time que o alto.

O culpado era o banho de 0,12 no corpo inteiro, que puxa a faixa de baixo na direção da cor do dono.
No lugar dele entrou um corte reto: acima de 0,86 da altura a cor é exatamente a cor do dono, com peso
1,0, e abaixo disso a peça guarda a cor autoral inteira. O corte é reto de propósito, porque qualquer
banho no corpo inteiro entra na média da faixa de baixo e desmancha a separação. A prova passa nas duas
cores de dono.

Na tela isso quer dizer capacete, elmo ou boina inteiros na cor do jogador, que é o que identifica a
unidade a 40 px de altura. `build/folha_time_cheio.png` mostra o fundibulário e o batedor nesse estado,
a 18 passos de câmera.

## 33. O piqueiro soldadinho, e o braço que virava cano (09/12/2026)

O piqueiro era a última peça de infantaria antiga que ainda vinha de `forma`, com 128 triângulos: um
corpo de caixa e uma pica deitada. Ele fecha a lista no mesmo estilo do fundibulário, e com a mesma
base de código: `ferramentas/blender/soldadinhos/piqueiro_brinquedo.py` é o `fund_brinquedo.py` com o corpo igual, elmo
de aço no lugar da boina e a pica empunhada nas duas mãos.

### 33.1 A peça

| o que | valor |
|---|---|
| triângulos | 776, dentro do teto de 800 |
| vértices | 777 |
| arquivo | 36.892 B |
| largura, altura, fundura | 0,263 / 0,777 / 0,570 |
| base do AABB no GLB | 0,0000 |
| nó de desenho | um, `forma_mesh`, sem transformação |
| classe | combate |

A pica é uma haste de 0,480 apontada doze graus abaixo da horizontal, saindo do quadril para a frente
do corpo, com ponta de ferro e contraforte de couro atrás. É ela que faz a fundura: 0,570, contra 0,331
do fundibulário, o que dá 42% de separação no par mais junto da infantaria antiga. A prova de 3% entre
seis peças passa com folga em todos os cinco pares, e o piqueiro vira a peça mais funda da classe de
combate, no lugar do fundibulário.

### 33.2 O que o primeiro render mostrou

Três coisas, todas de leitura e nenhuma de contrato:

- **Braço de um cilindro só.** Do ombro à mão era um tubo comprido, de 0,381, e a peça lia como quem
  carrega um cano. O braço virou dois segmentos com cotovelo para fora e para cima, 0,030 de raio no
  braço e 0,027 no antebraço, e a bolota de ombro entrou para tapar a junta que o corte inclinado do
  cilindro deixava ao lado da manga.
- **Punho a três milímetros da haste.** Com o punho em `x = ±0,045` e a haste em `x = 0`, o render
  mostrava a pica passando por baixo da mão, como se a peça estivesse pendurada no ar. O punho foi para
  `x = ±0,038` e o raio subiu para 0,035, então a haste atravessa a mão de verdade.
- **Crista em quilha.** A caixa de 0,100 de comprimento no alto do elmo virava uma nadadeira no render
  e não aparece a 40 px. Saiu, e no lugar entrou um pináculo de 0,042. De quebra ele resolveu a altura:
  sem ele a peça media 0,757, com 7 mm de folga sobre o piso de 0,750 da faixa de combate.

### 33.3 O que a peça não tem

- A pica é estática: a peça não dá estocada, e o braço não muda de posição.
- Não há escudo. O piqueiro antigo tinha a pica deitada e nada mais, e a peça nova manteve a leitura de
  duas mãos ocupadas com a haste.
- O estilo soldadinho cobria duas das seis peças de infantaria antiga quando esta seção foi escrita,
  fundibulário e piqueiro. Na mesma data o espadachim, o batedor e a legião também passaram para o
  estilo, e o guerreiro fechou a lista na seção 34.

### 33.4 A bateria

Importação ok, trinta e uma suítes com falha 0, autoteste com 690 provas sem falha, 1.207 constantes de
arquivo, nenhuma sem uso, e `validar.cmd` com zero aviso. A contagem de provas do `teste_modelos` não
mudou, 252, porque o piqueiro já estava na lista de peças: o que mudou foi o arquivo que ele desenha.

`build/folha_piqueiro.png` mostra o piqueiro e o fundibulário lado a lado no mapa, a 18 passos de
câmera.

## 34. O guerreiro soldadinho, e o escudo que não passa do peito (09/12/2026)

O guerreiro era o último dos seis infantes antigos a fechar o estilo soldadinho. Ele vinha de `forma`
com 152 triângulos, um corpo de caixa com espada, e era ele que o `teste_modelos` usava como medida de
comparação em três provas de escala. A peça nova sai de `ferramentas/blender/soldadinhos/guerreiro_brinquedo.py`, o
`piqueiro_brinquedo.py` com o corpo igual e o equipamento trocado: elmo de aço com pináculo no lugar da
boina, escudo redondo na mão esquerda e gládio curto na direita.

### 34.1 A peça

| o que | valor |
|---|---|
| triângulos | 776, dentro do teto de 800 |
| vértices | 830 |
| arquivo | 39.012 B |
| largura, altura, fundura | 0,302 / 0,776 / 0,286 |
| base do AABB no GLB | 0,0000 |
| nó de desenho | um, `forma_mesh`, sem transformação |
| classe | combate |

O escudo é o que identifica a peça a distância de jogo: disco de dez lados com aro de couro escuro, face
de ferro e umbo amarelo no centro, plantado na frente do peito. Nenhuma das outras cinco peças antigas
carrega escudo grande, então ele é o sinal de leitura, do mesmo jeito que o capuz e o dardo identificam o
batedor. A coroa do elmo recebe a cor do dono, porque é a parte mais alta da peça e a faixa de time só
aparece acima de 86% da altura.

### 34.2 O que os renders mostraram

Cinco renders, e os três primeiros erraram por leitura:

- **Escudo laranja.** A face do escudo estava em `terracota_clara`, a mesma cor da túnica, e no primeiro
  render o escudo virou uma bolha laranja colada no peito. A face passou para aço e depois para ferro, com
  aro de couro escuro e umbo amarelo.
- **Lâmina cruzando o escudo.** O gládio subia na diagonal e atravessava o escudo no render. A lâmina
  passou a descer na frente da perna direita, longe do escudo.
- **Largura estourando o teto.** Com o escudo em `x = -0,080` e raio 0,093 a peça media 0,312, acima do
  teto de 0,31 da classe de combate. O escudo foi para dentro, raio 0,085 na face e 0,093 no aro, e o
  punho esquerdo foi para `x = -0,058`: 0,302.

### 34.3 A fundura, que é onde a prova manda

Aqui o desenho não era livre. Três provas do `teste_modelos` medem a caixa do guerreiro contra outras
peças, e as três quebraram quando a peça nova chegou:

- O mosquete tem de ser pelo menos 20% mais fundo que o guerreiro, porque o fuzil passa da frente do
  peito. Com o gládio apontado à frente a peça media 0,504 de fundura e derrubava a prova.
- O mosquete tem de ser mais fundo do que largo e o guerreiro mais largo do que fundo, para as duas peças
  não se confundirem vistas de cima.
- A caixa da galera tem de ser pelo menos 50% maior em volume que a do soldado de maior volume. O
  guerreiro passou a ser esse soldado, com 0,118 contra 0,136 da galera, e derrubava a prova também.

A resposta foi encurtar o gládio e baixar o ângulo, não afrouxar prova. A lâmina ficou com 0,190 de
caixa mais ponta, a 140 graus da vertical, saindo do quadril e apontando para o chão na frente da perna.
A fundura caiu de 0,504 para 0,286, o que deixa o mosquete 1,22 vez mais fundo, acima do piso de 1,20, e
devolve a galera ao posto de maior volume, com o guerreiro em 0,068. A separação de 3% entre as seis
peças antigas continua passando em todos os pares, com o menor par em 6,0%, entre guerreiro e batedor.

### 34.4 A prova que mudou de referência

`_conferir_cor_autoral()` provava que a legião carrega mais matiz autoral que a peça de forma, e usava o
guerreiro como essa peça de forma. Com o guerreiro no Blender ele passou a carregar dezoito matizes e a
prova invertia: 8 da legião contra 18 dele. A referência virou o lanceiro, o único infante que ainda sai
de `forma`, com a mesma intenção da prova: a peça modelada tem mais matiz que a peça pintada pela tinta
da classe. A contagem de provas não mudou, 252.

### 34.5 O que a peça não tem

- O gládio e o escudo são estáticos: não há golpe, e o braço não muda de posição.
- O pináculo do elmo é um cone de 0,042. A crista em quilha que o piqueiro tentou virou nadadeira no
  render e não entra na peça.
- A face do escudo lê clara no mapa, quase branca, porque o tampo recebe o fator 1,45 da regra de cor. É o
  preço de manter a mesma regra de luz para as 23 peças.
- O estilo soldadinho agora cobre as seis peças de infantaria antiga: espadachim, batedor, fundibulário,
  guerreiro, legião e piqueiro.

### 34.6 A bateria

Importação ok, trinta e uma suítes com 13.410 provas e falha 0, autoteste com 690 provas sem falha,
1.207 constantes de arquivo, nenhuma sem uso, e `validar.cmd` com zero aviso. O `teste_modelos` fecha em
252 provas, sem falha, porque o guerreiro já estava na lista de peças: o que mudou foi o arquivo que ele
desenha. A prova de separação entre as seis peças antigas mede o par mais junto, guerreiro e batedor,
com 6,0% de diferença numa dimensão, acima do piso de 3%.

`build/folha_guerreiro.png` mostra o guerreiro no render do Blender, no mapa a 8 passos e no mapa a 18
passos, ao lado do espadachim a 18 passos para comparar a leitura das duas peças à distância de jogo.

## 35. As seis fontes dos soldadinhos saem do limbo (09/12/2026)

Os seis `.glb` de infantaria antiga estavam versionados e os scripts que os geram não estavam: eles
moravam em `build/blender/`, que o `.gitignore` ignora, e a documentação dizia "fora do
versionamento" com todas as letras. Quem clonasse o repositório teria as peças e não teria como
refazê-las.

Agora os seis scripts ficam em `ferramentas/blender/soldadinhos/`, com um `leia-me.md` que diz qual
script gera qual peça. Antes de mover, cada script foi rodado de novo no Blender 4.5.3 portátil, em
`--background --factory-startup`, escrevendo num diretório temporário, e o `.glb` regerado foi
comparado com o instalado em `assets/modelos/`:

| Peça | Script | Bytes (instalado e regerado) | Triângulos | Largura x altura x fundura |
|---|---|---|---|---|
| espadachim | `espadachim_bpy.py` | 32.016 | 776 | 0,2788 x 0,7817 x 0,2163 |
| batedor | `batedor_bpy.py` | 32.416 | 776 | 0,2842 x 0,8008 x 0,2729 |
| fundibulário | `fund_brinquedo.py` | 36.692 | 776 | 0,2685 x 0,7753 x 0,3307 |
| piqueiro | `piqueiro_brinquedo.py` | 36.892 | 776 | 0,2629 x 0,7772 x 0,5702 |
| guerreiro | `guerreiro_brinquedo.py` | 39.012 | 776 | 0,3024 x 0,7757 x 0,2857 |
| legião | `legiao3_bpy.py` | 37.692 | 776 | 0,3076 x 0,8161 x 0,2436 |

As seis batem em contagem de triângulos, dimensões até a quarta casa e tamanho em bytes. O hash não
bate, e isso é do exportador: a ordem dos vértices não é estável entre execuções. O que se promete é
a mesma geometria, não o mesmo arquivo byte a byte, e o `leia-me.md` escreve isso.

Duas coisas esta seção não faz. A primeira é virar prova de suíte: nenhuma suíte olha arquivo `.py`,
e o que continua provando as peças é o `teste_modelos`, com 254 provas sobre dimensões, triângulos,
enquadramento e separação. A segunda é cobrir o resto do acervo: as outras dezessete peças de unidade
seguem sem fonte no repositório, com 136 a 158 triângulos cada, e não se sabe qual script as gerou.

Também nesta data: `guerreiro_brinquedo.py` carregava o cabeçalho do piqueiro, copiado e não trocado,
e o texto foi corrigido na versão versionada.

## 36. A cadeia de mip ganha prova, e dois comentários que mentiam (09/12/2026)

O "soldadinho preto" de 09/12/2026 nasceu de um detalhe de API. `Image.create()` com mipmap ligado
cria a cadeia de níveis com os níveis menores em preto, e não com a média do nível zero. A peça tem
0,78 de altura e, a 18 passos de câmera, ocupa perto de 40 px na tela: nesse tamanho o triplanar pede
mip alto, lia preto e a peça sumia no mapa. A correção foi uma linha, `img.generate_mipmaps()`, com um
comentário explicando o caso.

O que não existia era prova. As provas do `teste_modelos` conferiam a emenda do tile e o grão
escurecendo sem apagar, e nenhuma delas olhava os níveis de baixo. Correção com comentário e sem prova
volta na primeira troca de código que ninguém mediu, então esta rodada mediu o que o Godot guarda de
verdade antes de escrever a prova:

| medida | valor |
|---|---|
| `has_mipmaps()` | `true` |
| `get_mipmap_count()` | 8 níveis abaixo do base |
| bytes de `get_data()` | 349.524 |
| bytes só do nível zero | 262.144 |
| nível de 1x1, nos quatro últimos bytes | `235, 235, 235, 255` |

Os 349.524 bytes são a cadeia inteira de 256x256 em RGBA8: 262.144 do nível zero mais 65.536, 16.384,
4.096, 1.024, 256, 64, 16 e 4 dos oito níveis seguintes. O 1x1 vale 235 porque é a média da imagem: o
grão é `1 − 0,16 × soma`, a soma média dos três senos é 0,5, então `1 − 0,08 = 0,92`, que em 255 dá
234,6 e arredonda em 235. Zero ali seria a peça preta de volta.

As duas provas novas, que levam o `teste_modelos` de 252 para 254:

- `a textura traz a cadeia de mip inteira (349524 bytes contra 262144 do nivel zero)`
- `o nivel de 1x1 da cadeia e a media da imagem, nao preto (R 235, G 235, B 235)`

A primeira sozinha não resolveria: `has_mipmaps()` já era verdade no estado defeituoso, porque a
cadeia existia e mentia. A prova que reproduz o defeito é a segunda, que lê o pixel do último nível em
vez de perguntar se ele existe. A conta do tamanho não está fixa no arquivo: sai de `img.get_width()`
num laço que divide por dois até 1, então trocar `TEXTURA_LADO` não quebra a prova, só muda o número
que ela imprime.

### 36.1 O comentário da camada do cartão de inspeção

`scripts/ui/inspecao.gd` dizia, desde a frente do cartão: "Camada acima do HUD (que mora na 1) e abaixo
da tela de título (6): o cartão pousa sobre o mapa e some quando um painel de verdade abre por cima." A
primeira metade é verdade e a segunda nunca foi. O cartão mora na camada 4 e o HUD na 1, então nada do
HUD cobre o cartão: o comentário descrevia a intenção, não o comportamento, e foi por isso que ninguém
estranhou quando o cartão apareceu desenhado por cima do dossiê de diplomacia na captura de 09/12/2026.

O conserto do comportamento ficou onde ele pode ser feito, no chamador: `main._inspecionar()` consulta
`_tela_por_cima()` e não abre o cartão com painel inteiro na frente. O comentário agora diz isso, com a
data do defeito. Descer o cartão para a camada 0 faria o HUD cobri-lo sozinho e tiraria a guarda do
`main`, e ficou de fora porque paga um preço no lugar errado: com o ponteiro perto da barra de baixo, o
cartão passaria a aparecer cortado pela barra, e o corte é pior que a guarda. A guarda custa uma linha
no chamador e não mexe no que o jogador vê.

### 36.2 Duas referências de linha que apontavam para o lugar errado

O `main.gd` tinha dois comentários que mandavam o leitor para um número de linha: `(main.gd:3064)` e
`(main.gd:3120)`. Medidos hoje, o primeiro cai em `move.z -= 1.0`, dentro do movimento por setas, e o
segundo em `_inspecionar(tile)`; nenhum dos dois tem relação com o que o texto dizia. Viraram nome de
função, `_injetar_mouse` e `_cancelar_arrasto()`, que não andam quando uma linha é inserida acima.
Sobram referências de linha em outros oito arquivos, todas anotadas para a próxima rodada de limpeza;
esta rodada só consertou as duas que ela mesma tinha como conferir.

Fora do versionamento, o `build/captura_geral.gd` ainda procurava `jogo.nevoa._no` e
`jogo.nevoa._no_explorada`, nós que não existem desde o `Nevo3d` virar `RefCounted`. Passou a usar
`jogo.sem_nevoa = true` com `_atualizar_nevoa(true)`, que é o caminho das outras capturas.

### 36.3 A conta

`teste_modelos` foi de 252 para 254 provas, a bateria de 33 suítes foi de 13.410 para 13.412 provas e
continuou com zero falha, o `--autotest` repetiu 690 provas ok, o portão de constantes mediu 1.207
constantes de arquivo e o `validar.cmd` fechou com 0 aviso. O autoteste não mudou de tamanho porque
nada de `main.gd` ganhou prova nesta rodada: o que `main.gd` ganhou foi texto de comentário.

### 36.4 O que esta rodada não fez

- A prova lê a imagem no lado da CPU. Ela garante que a cadeia existe e que o menor nível não é preto,
  não garante que um nível específico seja o certo para uma distância específica na tela. Quem responde
  isso é a captura, e a captura de 09/12/2026 mostra as peças com cor a 18 passos.
- Não há prova de anisotropia nem de `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC`; o filtro é
  cobrado pelo valor da propriedade, não pelo que o driver faz com ele.
- As outras dezessete peças de unidade saem do texto `.forma`, que é versionado, e continuam com 136 a
  158 triângulos cada. A fonte existe; o que falta é o mapa entre peça e fonte, e a seção 37 abaixo
  fecha isso com medição.

## 37. A fonte de cada peça passa a ser medida (09/12/2026)

A seção 36.4 fechou com uma frase errada, e ela é o começo desta. O texto dizia que as outras
dezessete peças de unidade continuavam sem fonte versionada, com 136 a 158 triângulos cada. As
dezessete têm fonte: o texto `.forma` de `ferramentas/forma/`, versionado desde a fase 14, com o custo
em triângulos no cabeçalho de cada uma. Conferi arquivo por arquivo, nos 37 `.glb` do repositório.

O que faltava não era a fonte, era o mapa: nada no repositório dizia qual `.glb` vinha da `forma` e
qual vinha do Blender, e seis `.forma` de peças que já eram Blender continuavam na pasta viva. Sem
mapa, a frase "não tem fonte" passou por documentação durante dias. Com mapa, ela cai na primeira
medição.

### 37.1 O que o portão novo mede

`ferramentas/checar_fontes.py` lê o bloco JSON de cada `.glb`, sem Godot e sem Blender, e para cada
peça diz qual fonte a gerou, quanto ela mede e quanto ela declara. Hoje ele fecha assim:

```
FONTES: 37 arquivo(s) de .glb, 37 com fonte versionada, 0 sem fonte, 0 problema(s), 6 fonte(s) aposentada(s), forma presa em 0.4.1
  unidade     23 peca(s)   7180 triangulos  12066 vertices
  cenario      8 peca(s)    724 triangulos   2172 vertices
  construcao   6 peca(s)   1674 triangulos   3314 vertices
RESULTADO: ok
```

As 37 peças se dividem em três fontes: 25 vêm do texto `.forma` vivo, 6 vêm dos scripts de Blender dos
soldadinhos, em `ferramentas/blender/soldadinhos/`, e 6 vêm do `ferramentas/blender/construcoes.py`.
São 23 peças de unidade com 7.180 triângulos e 12.066 vértices, 8 de cenário com 724 e 2.172, e 6 de
construção com 1.674 e 3.314: 9.578 triângulos e 17.552 vértices nos 37 arquivos. A conta de 4.012
triângulos que o backlog repetia era de antes do estilo soldadinho e não valia mais.

O portão entrou como 4c da cadeia de `build/portoes.ps1`, depois do 4b, com `--falhar`. Ele não roda
Godot nem Blender: são 0,3 segundo de leitura de arquivo, ao contrário do minuto e meio do import e
dos doze do resto da cadeia.

### 37.2 A armadilha real: seis fontes aposentadas continuavam vivas

As seis peças de infantaria antiga trocaram de fonte em 09/12/2026, quando o dono pediu o estilo
soldadinho de brinquedo, e passaram de 128 a 154 triângulos para 776. O `.forma` antigo de cada uma
continuou na pasta viva, e o comando de geração do `LEIA.md` continua aceitando qualquer arquivo dela:

| Peça | O `.forma` antigo gera | O `.glb` instalado |
|---|---|---|
| batedor | 132 triângulos | 776 |
| espadachim | 146 | 776 |
| fundibulário | 154 | 776 |
| guerreiro | 152 | 776 |
| legião | 154 | 776 |
| piqueiro | 128 | 776 |

Rodar o comando documentado sobre um desses grava a peça velha por cima da nova, e o jogo perde o
estilo soldadinho sem um erro aparecer, porque o `.glb` regerado é válido. Os seis saíram com
`git mv` para `ferramentas/forma/_aposentado/`, com um `LEIA.md` que conta o motivo e a tabela acima,
e o portão reprova a volta de qualquer um deles para a pasta viva.

### 37.3 A armadilha que eu não esperava: a versão solta da ferramenta

A `LEIA.md` documentava `npx -y forma-3d eval`, sem versão presa, e dizia "forma-3d 0.4.1" no texto.
Sem o `@`, o `npx` pega a última publicada: hoje a 0.4.6. Regenerei as 25 peças vivas em `%TEMP`, sem
tocar em `.glb` do repositório, e cinco não reproduzem a contagem instalada:

| Peça | Com a 0.4.1 | Com a 0.4.6 | `.glb` instalado |
|---|---|---|---|
| blindado | 136 | 142 | 136 |
| drone | 152 | 160 | 152 |
| elefante | 152 | 168 | 152 |
| hélice | 156 | 170 | 156 |
| mecha | 158 | 160 | 158 |

Com a 0.4.1 presa, as 25 batem: 25 de 25, contagem de triângulos. A conclusão prática é que o comando
de geração é parte do contrato da peça, e não detalhe de quem roda: a `LEIA.md` passou a documentar
`npx -y forma-3d@0.4.1 eval`, e o portão reprova comando de geração sem versão presa. Nenhum `.glb`
desta rodada foi regerado; as cinco peças seguem instaladas com a contagem antiga, e o cabeçalho de
cada uma diz, com data, que a ferramenta nova mede outra coisa.

### 37.4 Os cabeçalhos que mentiam

Seis dos 25 cabeçalhos não fechavam com o `.glb` instalado. Três não declaravam número nenhum ("contado
pela ferramenta na geração"), e três declaravam número errado:

- `arvore_baixa.forma` dizia 133 e o `.glb` mede 134.
- `arvore_folhosa.forma` dizia 205 e o `.glb` mede 208.
- `galera.forma` não tinha linha de custo; a prosa conta que a peça fechava em 174 triângulos com a
  verga atravessando o mastro e em 150 com ela só encostada, e o instalado mede 150.

Antes de escrever número novo, regerei as três com a 0.4.1 e contei: 134, 208 e 150. O texto produz
exatamente o que está instalado, então o número do cabeçalho passou a ser o medido no `.glb`, com data.
O caso da galera mostrou um erro do meu próprio leitor: procurar o primeiro número seguido de
"triângulos" pegava o 174 da história, não o custo. A linha vale quando começa com `Custo:`.

### 37.5 A prova de que o portão reprova

Portão que nunca falhou não provou nada. Três casos, cada um com o arquivo restaurado depois:

- custo mentindo, o `arvore.forma` de 50 triângulos declarando 60: `--falhar` sai com código 1 e a
  linha do problema nomeia o arquivo, o número declarado e o medido;
- fonte aposentada de volta na pasta viva, o `guerreiro.forma` movido de `_aposentado/` para
  `ferramentas/forma/`: código 1, com a frase que explica que rodar a `forma` regravaria a peça;
- comando de geração sem `@0.4.1` no `LEIA.md`: código 1.

Restaurados os três, o portão volta a `RESULTADO: ok` com código 0.

### 37.6 O que esta rodada não fez

- Nenhum `.glb` do repositório foi regerado. As cinco peças que a 0.4.6 triangula diferente continuam
  instaladas com a geometria que o dono já viu, e trocá-las é decisão dele, não efeito colateral de
  atualizar ferramenta.
- A comparação é de contagem de triângulos, não de geometria idêntica. As 25 peças batem o número, e
  nem vértice nem hash foram comparados: o `.glb` instalado passa por conversão que parte vértice, e a
  ordem que o exportador escreve não é estável entre execuções.
- O portão não roda a ferramenta, então ele não pega uma peça cujo texto mudou e cujo `.glb` foi
  regerado com a mesma contagem. Pegar isso exige regerar e comparar malha a malha, que é trabalho de
  quem mexe na peça, com rede e com a versão presa.
- As dezessete peças de unidade que saem da `forma` continuam com 136 a 158 triângulos e fora do estilo
  soldadinho. A fonte está versionada e mapeada; o estilo é outra conta, e depende do dono.

## 38. A lei do alcance do braço e o medidor de silhueta no portão (10/12/2026)

### 38.1 O defeito de sistema nos catorze soldadinhos

O Opus 5.5, num lote só de validação dos catorze retratos, reprovou todos os catorze e apontou a
mesma causa em onze: a arma era posicionada por coordenada fixa, sem relação com a mão, e o
antebraço era dobrado contra o peito para a mão chegar perto dela. Resultado que se vê na imagem: a
mão nunca segura nada, e o membro dobra num ângulo que nenhum ombro faz.

Medi o que a imagem mostrava. Cada peça tem duas mãos, então são 28 empunhaduras. Sete delas ficavam
fora da esfera de alcance do braço, medida do ombro até a mão, com o teto anatômico em
`OSSO_BRACO` 0.100 mais `OSSO_ANTEBRACO` 0.115, ou seja 0.215:

| peça / mão | distância ombro-mão | o que era |
|---|---|---|
| piqueiro / esquerda | 0.396 | a pica é um mastro vertical à direita, e a esquerda ia buscar a haste |
| besteiro / esquerda | 0.294 | fuste apontado para a direita e mão esquerda atravessando o peito |
| arqueiro longo / esquerda | 0.274 | arco na direita e corda no centro, sem mão do lado da corda |
| fuzileiro / direita | 0.249 | empunhadura baixa demais no fuste apoiado no ombro |
| colono / direita | 0.228 | punho no fardo abaixo do quadril |
| guerreiro / direita | 0.223 | punho na clava abaixo do quadril |
| civil / direita | 0.221 | punho do cajado abaixo do quadril |

Depois da correção sobrou zero: a maior das 28 empunhaduras é 0.213, e o maior volume caiu para
0.0896 (o fundibulário), contra o teto de 0.0900.

### 38.2 O que mudou de lugar

- **Piqueiro:** a pica passou a ser de uma mão só. Com a haste ao lado do pé direito não existe altura
  em que a mão esquerda a alcance, e era essa a anatomia sem sentido que o dono reprovou. A esquerda
  cai ao lado do corpo, como no fuzil.
- **Besteiro:** o fuste aponta para a esquerda e para a frente, a mão esquerda fecha no fuste a 0.199
  do ombro e a direita fica na coronha. Entrou um virote apontado para a frente, que é o que diz
  "em mira".
- **Arqueiro e arqueiro longo:** o arco foi para a esquerda e a corda passou a fechar em V até a
  direita, junto ao rosto. Antes o arco ficava na direita e a corda no centro, e a mão que a puxava
  não chegava nela.
- **Fuzileiro:** a empunhadura do fuzil apoiado no ombro subiu de 0.38 para 0.44 do comprimento.
- **Colono, guerreiro e civil:** o punho subiu de 0.012 a 0.016, o bastante para entrar na esfera.
- **Legião:** a pica passou a plantar em diagonal. Não foi escolha de pose, foi o medidor de silhueta
  reprovando o par legião e espadachim com 0.931 de sobreposição: os dois eram escudo à esquerda e
  haste fina à direita. A diagonal separa os dois a 40 pixels, e o piqueiro, sem escudo, mantém a pica
  na vertical.

### 38.3 O critério da lei estava errado

A primeira versão da lei flagrava o comprimento do antebraço, e não o alcance. Por isso o civil e o
guerreiro passavam com a mão a 0.221 e 0.223 do ombro, mais longe do que o braço inteiro: o cotovelo
ficava na borda do alcance e o antebraço curto, então a conta do antebraço dava dentro. A lei agora
cobra `(mao - ombro).length > OSSO_BRACO + OSSO_ANTEBRACO` e imprime a peça, a mão, a distância e as
duas coordenadas. Braço que não alcança é empunhadura no lugar errado, e o conserto é mover a arma,
não esticar o osso.

### 38.4 O medidor de silhueta virou portão

`ferramentas/silhuetas.py` projeta cada peça de infantaria no plano X por Y, normaliza a altura para 40
pixels, apoia os pés no fundo de uma tela de 48 e compara as máscaras. `nucleo` é o pixel comum aos
catorze; `assinatura` é o que sobra de cada peça. Reprova quando a assinatura tem menos de 12 % da
área, ou quando duas assinaturas se contêm em 0.80 ou mais e têm IoU de 0.80 ou mais. Medido agora:
14 peças, núcleo de 99 pixels, 0 pares de mesma peça, 0 falhas. Ele entrou como portão **4e** no
`build/portoes.ps1`, depois do portão dos travessões.

O núcleo encolheu de 137 para 99 pixels nesta rodada, e isso não é defeito: ele é o pixel comum aos
catorze, então cada peça que muda de pose o encolhe. O efeito colateral é que a assinatura de todas
cresce e o teste de gêmeos fica mais duro, que foi como o par legião e espadachim apareceu. Esta
seção fala da vista frontal só, e a seção 41 mostra por que ela não bastava: a câmera do jogo inclina
52 graus, e o portão passou a medir as duas vistas em 11/12/2026.

### 38.5 Os quatro defeitos de arte

- **Espadachim:** a lâmina era ferro claro sobre túnica creme, e sumia. Virou ferro escuro, mais
  larga, com guarda e pomo dourados: o contraste é o que faz a peça ler como espada.
- **Besteiro:** os braços do arco transversal eram madeira sobre túnica ocre, e a peça lia como
  cacete atravessado no peito. Viraram ferro escuro, mais grossos, com 0.110 de cada lado.
- **Fundibulário:** a pedra ficava a 0.10 da mão, e a funda lia como martelo. A pedra desceu para a
  altura do quadril e a corda abre num arco de 0.24 para fora.
- **Mosquete:** o cano subiu de 0.014 para 0.018 de raio e a boca de 0.021 para 0.024, senão a arma
  desaparece a 40 pixels.

### 38.6 O que continua ruim

- **Legião:** resolvida em 10/12/2026, na seção 40: a peça trocou a sarissa macedônia e o escudo
  redondo pelo pilum e pelo scutum retangular romanos.
- **Besteiro:** lê como arma longa em mira, não como besta com arco transversal. De frente, o que
  sobra do arco transversal é uma barra horizontal curta.
- **Colono e civil:** silhueta parecida, separados por cor e pelo fardo.
- **A 40 pixels** o que separa as peças é silhueta e cor. Não há normal map nem rugosidade variável,
  e nenhuma dessas peças tem osso: são malha estática única.

Prova desta rodada: 42 `.glb`, 28 peças de unidade com fonte versionada, 15.780 triângulos e 32.115
vértices; 33 suítes com 0 falhas; autoteste ok; peças de modelo 275 provas com 0 falhas; portão de
silhueta 0 falhas; travessões 0.

## 39. A clava do guerreiro e a prancha do atlatlista (10/12/2026)

Duas peças continuavam ilegíveis na folha de catorze depois da rodada 38. A clava do guerreiro
subia colada no corpo e a cabeça encostava na orelha, o que lia como saco no ombro. A prancha do
atlatlista era um sarrafo de 1,5 cm quadrado, invisível ao lado do dardo.

**O que mudou.** A clava passou a subir até a altura do ombro, e não até a orelha: punho em
(0.130, -0.058, 0.350) e topo em (0.168, -0.086, 0.582), com a cabeça de 0.040 de raio em ferro
escuro no lugar da madeira, mais dois anéis de couro, um sob a cabeça e outro no punho. A cor foi
o conserto principal: marrom sobre a túnica marrom não separa a 40 pixels, e pedra escura separa.
A prancha do atlatlista foi de 0.015 por 0.015 por 0.110 para 0.042 por 0.013 por 0.132, tábua
chata no lugar de sarrafo, com o gancho de ferro na ponta.

**O que a lei cobrou de volta.** A caixa do guerreiro foi de 0.441 por 0.249 para 0.453 por 0.247,
e o volume bateu 0.0901 no primeiro corte, acima do teto de 0.0900. O raio da cabeça caiu de 0.042
para 0.040 e o volume fechou em 0.0897. O atlatlista ficou em 0.391 por 0.265 e 0.0829.

**Provas.** Guerreiro com 1024 triângulos e atlatlista com 864; as 28 peças de unidade somam 15.780
triângulos e 32.115 vértices; o medidor de silhueta segue com 14 peças, núcleo de 96 px e 0 pares.

**O que continua ruim.** A prancha do atlatlista ainda lê como remo atrás do punho e não como
alavanca de arremesso com gancho na base. O rolo do colono lê como barril no ombro. E o guerreiro
segue todo marrom, fora a cabeça da clava.

**A besta, 16:40.** O besteiro mirava com o fuste quase deitado no peito, e na vista de jogo isso
colapsava numa barra atravessada: o dono viu e pediu a pose de mira. A coronha subiu para o ombro
direito em (0.078, -0.030, 0.606) e o bico desceu e foi para a esquerda em (-0.030, -0.185, 0.520),
então o fuste aparece como diagonal e as duas hastes do arco transversal saem fora da silhueta do
corpo, com a corda branca em V e o virote apontado para a frente. Braços do arco de 0.110 para
0.118, corda de 0.003 para 0.004. Caixa 0.292 por 0.343 por 0.780, volume 0.0781, 968 triângulos.
Com a peça nova o núcleo do medidor caiu de 99 para 96 pixels, e ele continua com 0 pares e 0
falhas.

## 40. A legião romana, com scutum e pilum (10/12/2026)

A pergunta estava aberta desde a seção 38.6: a legião carregava sarissa macedônia e escudo redondo
grego, que é o equipamento da falange, não da infantaria pesada romana. O dado fecha a questão sem
pedir gosto: `data/povos.json` linha 31 dá `"unidade_exclusiva": "legiao"` a Roma, e
`data/unidades-exclusivas.json` linha 3 declara `"nacao":"roma"` com `"substitui":"espadachim"`.
Unidade exclusiva de Roma vestida de macedônio é erro de leitura, não escolha de arte, então o
construtor passou a montar a legião como ela é.

**O scutum.** `escudo_retangular()` foi reescrito como retângulo curvo de cinco painéis. Raio 0,222 e
passo de 0,30 radiano, com a largura do painel tirada do arco, `2 * raio * sin(passo / 2) * 1,06`, de
modo que os painéis se encostam sem fenda se o raio mudar. Altura 0,520, que é 65 por cento da altura
do corpo: o scutum real tem 1,05 metro num homem de 1,70, então a proporção está certa. Cada painel
ganhou aro de ferro e a espinha central é de ouro.

**O umbo.** A primeira versão era cone truncado de oito lados e reprovou no render ampliado: oito
facetas planas pegam a luz cada uma de um jeito e o conjunto lia como pedra amassada. O umbo passou a
ser prato escuro de 0,052 de raio com 0,008 de espessura e calota clara de dezesseis lados por cima,
base 0,048, frente 0,028 e 0,034 de profundidade. Dezesseis lados leem redondo a 40 pixels, e o prato
escuro em volta dá o anel que faz o centro do escudo ler como peça de metal e não como calombo.

**Os aros.** Cada aro nasceu 10 por cento mais largo que o painel, e as pontas dele saíam do arco nos
painéis das pontas, o que lia como aba largada no canto do escudo. Agora o aro tem a largura exata do
painel.

**O pilum.** `arma_pilum()` põe a haste de madeira no punho direito, o talo de ferro escuro de 0,186
e a ponta piramidal de quatro lados, com luva no encaixe. A mão gira no eixo da haste
(`MAOS_NA_HASTE`), porque pilum se empunha como lança e não se pendura no antebraço. A revisão de
10/12/2026 mudou duas cores e uma forma: a ponta era de ferro claro e sumia contra o fundo claro,
então passou a ferro escuro e de 0,018 para 0,020 de base; e a luva era um cubo de 0,026 de lado
flutuando na altura do peito, então virou colar cônico de oito lados assentado no encaixe do talo.

**Os três tetos cobraram.** O primeiro corte deu `DIMENSOES: 0.474 0.239 0.800`, acima do envelope
de largura de combate de 0,460, e `VOLUME: 0.0905`, acima do teto de 0,0900. O raio do escudo caiu de
0,240 para 0,222 e o centro andou de -0,120 para -0,106. O terceiro teto não é de tamanho: a prova
das seis peças de infantaria antiga exige que duas caixas difiram em pelo menos 3 por cento numa
dimensão, e com o umbo mais fundo a legião ficou a 1,6 por cento do guerreiro (0,450 contra 0,453 de
largura e 0,243 contra 0,247 de profundidade). Com o umbo em 0,034 a peça fechou em `0.450 0.238
0.800`, `VOLUME: 0.0856`, 1284 triângulos, e a distância ao guerreiro voltou a 3,8 por cento.
`ALCANCE OMBRO MAO: dir 0.117 e esq 0.146 de 0.215`, nenhuma mão fora de alcance.

**No medidor.** A legião virou a peça mais distinta das catorze: 22 pixels de largura, 560 de área e
464 de assinatura própria, 0,83 da área, contra 0,70 do besteiro, que é o piso. O pior par dela é
besteiro e legião, com 0,903 de contenção e 0,420 de IoU, e passa porque o portão só reprova quando
os dois passam de 0,80. O par legião e espadachim, que era 0,931 de contenção antes da diagonal na
pica, caiu para 0,890 de contenção e 0,522 de IoU: o escudo largo separou mais do que a diagonal
separa, e sem precisar da pica atravessada que lia como macedônia.

**Provas.** 28 peças de unidade com 15.992 triângulos e 32.529 vértices, 33 suítes com 0 falhas,
autoteste ok, peças de modelo 275 provas com 0 falhas, portão de silhueta com núcleo de 96 pixels e
0 falhas, travessões 0. Folha nova do construtor em `build/sold_legiao.png`, comparação de silhueta a
40 pixels em `build/legiao_40px.png` e o antes e depois do umbo em `build/_antes_depois_legiao.png`.

**A regra que a rodada deixou.** Peça com defeito conhecido não vai para a tela. O dono cobrou isso em
10/12/2026 ao receber um render junto com a lista do que ainda estava errado na mesma imagem: a
correção é fechar os defeitos antes de mostrar, não explicar depois. O que ainda está aberto no
conjunto das catorze é de outras peças: o colono segue todo marrom e a prancha do atlatlista segue
como remo.

## Nota de 10/12/2026: o corte da faixa de time subiu para 0,86

A faixa de time deixou de começar em 0,58 da altura e passou a começar em 0,86 (`FAIXA_DE_TIME`),
com a mesma regra nas peças de cor autoral (`FAIXA_DE_TIME_AUTORAL`). O motivo é medido, não gosto:
com 0,58 a cor do dono pintava 59,3% dos triângulos do colono e 52,0% do guerreiro, e no mapa a peça
inteira ficava verde, sem rosto. Com 0,86 sobram 16,6% no colono (138 de 832 triângulos), 11,5% no
guerreiro (118 de 1024), 14,3% no batedor (118 de 828), 8,7% no espadachim (90 de 1032) e 17,0% no
arqueiro longo (135 de 792): a cor do dono fica na coroa da cabeça e no alto do chapéu, que é o que
se lê de longe, e o rosto volta a ter cor de pele. O pedido do dono foi explícito em 10/12/2026, ao
escolher a opção de subir o corte em vez de repintar as texturas.

Os trechos deste arquivo que dizem "a faixa de time começa em 0,58 da altura" são medições das
rodadas anteriores e ficam como registro do que foi medido naquele dia; a regra de hoje é 0,86. A
contrapartida de cor ainda não tem captura de close de peça em tela, porque nenhum sinalizador de
`--shot` aproxima a câmera de uma unidade; o que existe é a folha do construtor em
`build/sold_legiao.png` e a comparação de silhueta em 40 pixels.

## 41. O portão da silhueta passa a medir os dois ângulos (11/12/2026)

A nota T6 de `build/analise_opus.md` apontou o buraco: o medidor projetava a peça numa vista só, e
essa vista não era a do jogo. `scripts/camera_rig.gd` traz `pitch_deg` -52 na linha 27 e aplica em
`rotation_degrees` na linha 109, então o jogador olha a unidade inclinada, com a profundidade
comprimida na vertical. Medir só a vista frontal deixava passar o par que se separa de frente e se
cola na inclinação, que é justamente a vista que o dono vê.

### 41.1 A conta da segunda vista

A câmera é `rotation_degrees = (pitch_deg, yaw_deg, 0)` com yaw 0, olha pelo -Z local e, nessa
rotação, o eixo de cima dela é `(0, cos a, sin a)`. Como o glTF é Y para cima e a peça entra na cena
sem giro (nenhum `rotate` em `scripts/modelos3d.gd` aplicado à unidade), a tela fica com `u = x` e
`v = y * cos(a) - z * sin(a)`. Com `a = 0` sobra `v = y`, que é a vista frontal que já existia; com
`a = 52` a profundidade entra na vertical e a vista é a do jogo. O sinal negativo em Z é o que põe a
face da peça que está mais perto da câmera mais embaixo na tela, como acontece com qualquer câmera
que olha o chão de cima. A perspectiva não entra na conta: a peça tem 40 pixels de altura e a câmera
fica a 18 unidades, então a diferença de escala dentro da peça fica abaixo de 1 pixel.

Cada vista normaliza a altura para 40 pixels por conta própria, porque a altura projetada muda com a
inclinação. É por isso que a peça fica mais larga a 52 graus: a inclinação encurta a altura projetada
e a escala sobe. O batedor passa de 18 para 23 pixels de largura, o legião de 22 para 31, e o núcleo
comum sobe de 96 para 209 pixels porque a vista inclinada esconde mais o que uma peça tem de
diferente da outra (a fração de assinatura própria cai de 0,70 a 0,83 para 0,62 a 0,71, ainda acima
do piso de 12 %).

### 41.2 A faixa de alerta e a lista de exceções

Entre 0,75 e o limite de gêmeo 0,80 de IoU fica a faixa de alerta: o par não é gêmeo ainda, mas já
perde leitura a 40 pixels. Par nessa faixa só passa se estiver na lista `EXCECOES` do script, com o
IoU medido no dia em que entrou, por vista. A lista é piso, não passe livre: se a medição subir acima
do valor registrado, o portão reprova, porque a peça piorou. Par fora da lista que entre na faixa
reprova na hora, e par que chegue a gêmeo reprova em qualquer das duas vistas.

Medido em 11/12/2026 com as duas vistas: 14 peças, 91 pares, núcleo de 96 pixels na frontal e 209 a
52 graus, 0 pares de mesma peça e 2 pares na faixa de alerta. Os dois entraram na lista com o número
medido, nenhum por escolha:

| par | IoU na frontal | IoU a 52 graus | por que |
|---|---|---|---|
| batedor e colono | 0,792 | 0,631 | capa e fardo em volta do mesmo corpo; a inclinação separa mais, porque a capa sobe e o fardo fica atrás |
| atlatlista e fundibulario | 0,725 | 0,775 | prancha e funda saem do punho para o mesmo lado; de frente passam, na inclinação encostam |

O batedor e colono é o par que a T6 citou com 0,792, e o valor da frontal continua o mesmo de antes:
a vista nova não mexeu na antiga, e a tabela de 10/12/2026 segue valendo para ela. O atlatlista e
fundibulario entrou porque a inclinação o levou a 0,775, e sem o registro a rodada ficaria vermelha
no primeiro dia. Saída do portão nesta árvore:

```text
silhuetas: 14 pecas, nucleo de 96 px no frontal e de 209 px a 52 graus
silhuetas: pares de mesma peca: 0, na faixa de alerta registrada: 2, na faixa sem registro: 0, falhas: 0
4e: PASSOU
```

### 41.3 A prova de que o portão reprova

A prova foi feita fora do repositório, em `%TEMP%\silhuetas-deformado`, com os 14 `.glb` copiados e
só o batedor reescrito: os 1.644 vértices de posição escalados em 1,05 num eixo. Escala uniforme não
serve de prova, porque a normalização por altura cancela o fator e a máscara sai idêntica.

| deformação no batedor | par batedor e colono | resultado |
|---|---|---|
| 5 % em Y | frontal 0,947 de contenção e 0,801 de IoU; 52 graus 0,640 contra 0,631 registrado | `4e: FALHOU`, 2 falhas |
| 5 % em Z | frontal 0,923 e 0,792 (igual); 52 graus 0,639 contra 0,631 registrado | `4e: FALHOU`, 1 falha |
| 5 % em X | frontal 0,880 e 0,773; 52 graus 0,797 e 0,605 | `4e: PASSOU` |

As duas primeiras linhas são o que o portão existe para pegar, e a terceira mostra que ele não
reprova por qualquer mudança: estreitar a peça em X a deixa menos parecida com o colono, e o número
cai. A deformação em Z reprova só na inclinação, e é o argumento da vista nova: na frontal o
batedor deformado mede exatamente o que media antes, 0,923 e 0,792.

### 41.4 O que continua de fora

- A projeção assume yaw 0. Se alguém girar a peça na cena, a conta precisa do yaw, do mesmo jeito que
  `camera_rig.gd` já tem `yaw_deg` pronto atrás de `allow_rotation`.
- A normalização por altura faz a vista inclinada escalar a peça pela altura projetada, não pela
  altura do modelo. É o que o jogador vê, mas significa que o mesmo `.glb` mede larguras diferentes
  nas duas vistas, e a coluna de largura do relatório não é comparável entre elas.
- A lista `EXCECOES` é manual e precisa de manutenção: par que sair da faixa gera `aviso` no portão,
  sem reprovar, e a entrada deve sair na rodada seguinte, senão o teto velho protege um par que já
  não é problema.
- O portão continua sendo de máscara, não de cor: duas peças com silhueta distinta e tinta igual
  passam, como sempre passaram.

