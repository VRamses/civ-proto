# Terreno por referência: árvore, montanha e mar

Documento de pesquisa visual aberto em 03/12/2026, a pedido do autor: "busque ideias para entender como o
terreno é mostrado, principalmente árvores, montanhas e mar". Ele alimenta a frente de terreno da fase 18,
descrita em [32-contrato-fase-18.md](32-contrato-fase-18.md), cujo alvo de leitura é: floresta lê por
silhueta e agrupamento, serra lê por crista com face iluminada e face na sombra, mar lê raso, fundo e
faixa de espuma.

Este documento não escolhe paleta, não define preço de arte e não substitui a bíblia de arte de
[02-arte.md](02-arte.md). Ele responde a três perguntas, nesta ordem: o que cada referência faz com árvore,
montanha e mar; o que se repete entre elas; e o que disso cabe num jogo sem textura de imagem, com câmera
fixa, malha gerada por código e um shader só.

## 1. Como ler as marcas de origem

Cada afirmação leva uma marca, para ninguém confundir o que foi lido com o que foi deduzido:

- `[fonte]`: texto publicado na página citada na seção 6.
- `[captura]`: leitura minha de uma captura oficial do jogo, contando a olho sobre a imagem em 1920 por
  1080. Não é medição de pixel: as razões que eu dou (fração da casa, número de copas) têm erro de mais ou
  menos 20 por cento e servem para ordem de grandeza, não para copiar número.
- `[repo]`: conta feita sobre o código deste repositório, verificável por quem for implementar.
- `[inferência]`: dedução minha a partir de captura, manual ou vídeo, sem frase que a sustente.
- `[hipótese]`: ideia minha sem fonte nenhuma. Aparece pouco e sempre marcada.

O ponto de partida do projeto, para comparar com as referências:

| Medida | Valor | Origem |
|---|---|---|
| Raio do hexágono | 1,0 unidade | `R` em `scripts/hex_grid.gd` |
| Largura entre faces | 1,732 | 2 x cos(30°) x R |
| Área da casa | 2,598 | (3 x raiz de 3 / 2) x R ao quadrado |
| Altura do tampo | 0,10 mais 0,45 por nível, até 1,90 no nível 4 | `scripts/hex_grid.gd` |
| Pico da serra | 0,60 mais até 0,45 de ruído, topo entre 2,05 e 2,50 | `scripts/hex_grid.gd` |
| Triângulos | 30 por casa de terra, 40 na serra, 6 na água | `25-contrato-fase-12.md`, seção 9.1 |
| Árvore | 2 por casa de floresta, 0,34 por 0,45 na escala 1, escala 1,25 a 1,70 | `scripts/main.gd`, `scripts/modelos3d.gd` |
| Copa hoje | 11% a 20% da área da casa | `[repo]`, duas copas de 0,212 a 0,289 de raio |
| Água | plano no nível 0, camada 0 do shader, sem faixa de raso, sem espuma | `shaders/terreno.gdshader` |
| Canais livres no shader | `UV` inteiro e `COLOR.a`, porque ele só lê `UV2.x` e `UV2.y` | `[repo]`, `shaders/terreno.gdshader` linha 186 |

Todos esses números foram lidos em 03/12/2026, antes de a frente de terreno da fase 18 começar a mexer no
código. No momento em que fechei este documento já havia alteração não commitada em `scripts/hex_grid.gd`,
em `shaders/terreno.gdshader` e em `scripts/nevoa3d.gd` que implementa parte do que a seção 5 pede (crista
de dois ou três cumes, piso de luz nas encostas, névoa subindo com o relevo). Onde este documento diz
"hoje", leia-se o estado anterior a essa implementação, que é a base de comparação da pesquisa.

Um detalhe que vale para todas as decisões da seção 5: o `render_mode` do shader de terreno carrega
`specular_disabled` (`shaders/terreno.gdshader` linha 2), e a água usa o mesmo material da terra. Qualquer
brilho de água pedido por `02-arte.md` exige mexer nessa linha ou separar material, o que é decisão do lead,
não da frente de terreno.

## 2. Uma referência por vez

As seis dimensões pedidas aparecem sempre na mesma ordem: silhueta, escala contra a casa, paleta e variação
de tom, agrupamento e densidade, tratamento de borda, e como a altura é comunicada sem contar casa.

### 2.1 Civilization V (2010)

Base: captura oficial da loja com a grade hexagonal ligada, lida em 03/12/2026, mais o anúncio do Strategic
View reproduzido no fórum da CivFanatics.

- **Silhueta.** A floresta não é coleção de objetos: é uma massa escura que cobre a casa inteira e vaza
  para a casa vizinha, com copas em cone e em bola e tronco quase invisível. `[captura]`
- **Escala.** Na captura, a casa tem cerca de 150 px de largura e a copa individual de 10 a 15 px, ou seja
  de 8% a 10% da largura da casa, com 15 a 25 copas por casa de floresta e cobertura de 90% a 100% do
  tampo. É o oposto do nosso caso: copa pequena, muitas por casa, sem chão visível. `[captura]`
- **Paleta.** Verde escuro e dessaturado, com pouca variação por casa e escurecimento forte na base das
  copas; o mapa inteiro parece puxado para o oliva. `[captura]`
- **Agrupamento.** A floresta forma blocos de várias casas, com borda de copas soltas invadindo a casa
  vizinha, o que faz a mancha ter contorno irregular em vez de seguir a grade. `[captura]`
- **Borda.** A costa tem faixa de areia estreita e, do lado da água, uma faixa de raso mais clara com cerca
  de meia casa de largura; a água funda é verde-azulada escura com pontilhado branco de brilho. Não há
  espuma desenhada como anel contínuo na captura. `[captura]`
- **Altura.** Não há nível mecânico por casa. A altura vem da sombra projetada, do branco da neve no pico e
  do amarelo seco da encosta. A serra tem um cume por casa, com cerca de 1,5 vez a largura da casa em
  altura na tela, e a cadeia nasce de casas vizinhas com o mesmo bioma. `[captura]`
- **O que a Firaxis declarou.** O Strategic View foi anunciado, em tradução minha, como uma forma "muito
  limpa e fácil de ler" de ver o império, em que cada hexágono mostra ícones de recurso, melhoria e unidade,
  com filtro por tipo de ícone. É o reconhecimento oficial de que o mapa em 3D não bastava para leitura
  rápida. `[fonte]`
- **O que fica.** Duas ideias: copa pequena e numerosa lê como massa, e a leitura de altura pode ser
  delegada a um modo alternativo se a cena 3D não der conta. A segunda é caríssima e fica fora.

### 2.2 Civilization VI (2016)

Base: entrevista do diretor de arte Brian Busatti sobre a direção de arte, a resposta oficial no fórum da
Steam, uma captura oficial de mapa com cidade e uma discussão da comunidade sobre cor de água.

- **Silhueta.** A árvore tem copa larga e baixa, quase um guarda-chuva, com tronco visível, e é reconhecível
  pelos contornos mesmo a distância. Busatti declarou que a legibilidade a distância foi critério de
  direção: forma e silhueta antes de detalhe. `[fonte]`
- **Escala.** Na captura, a casa tem cerca de 130 px e a copa de 22 a 26 px, de 17% a 20% da largura da
  casa, com 5 a 8 árvores por casa de floresta e cobertura de 50% a 70% do tampo, com chão verde visível
  entre elas. `[captura]`
- **Paleta.** Dois ou três verdes por casa, com claro no topo e escuro embaixo, e o bioma de floresta pinta
  o tampo de verde mais escuro que o campo aberto, o que dá contraste entre casas. `[captura]`
- **Agrupamento.** A floresta é feita de moitas: as árvores se encostam dentro da casa e a mancha termina
  numa borda de copas isoladas que atravessa a divisa. `[captura]`
- **Borda.** A costa é o ponto mais didático do jogo: anel branco de espuma contínuo na linha d'água, faixa
  de raso em turquesa claro logo depois, e água funda em azul quase preto. Onde a terra é alta, a borda vira
  parede de rocha escura com topo de grama. `[captura]`
- **Água e profundidade.** A comunidade resume a regra: "há diferença de cor entre água rasa e mar aberto;
  as casas rasas são um azul mais claro, as fundas um azul mais escuro", e o gerador nunca coloca mar fundo
  encostado em terra, então a faixa clara funciona como moldura da costa. `[fonte]`
- **Altura.** Terraços com penhasco, rio correndo no fundo do vale, e montanha de um cume por casa com
  encosta rochosa e neve no topo, chegando a quase duas larguras de casa em altura na tela. O que diz o
  nível é a parede do terraço, não a cor do tampo. `[captura]`
- **O que fica.** A receita de costa em três bandas e a ideia de que a parede do degrau é o que comunica
  altura. As duas entram nas decisões 1 e 4.

### 2.3 Humankind (2021)

Base: reportagem do PCGamesN com o programador 3D chefe Timothée Raulin sobre o foco em terreno, anúncio
oficial "Reimagining Terrain" e uma captura oficial de campo de batalha em terreno alto.

- **Silhueta.** A árvore é uma bola macia com tronco curto, e a leitura vem do agrupamento: moitas de 4 a 8
  árvores sobre chão pintado de tom diferente, não de uma árvore isolada. `[captura]`
- **Escala.** Na captura a câmera está mais baixa que a nossa, então a razão não é comparável; o que se vê
  é que a copa ocupa de 25% a 35% da largura da casa e que a floresta cobre de 30% a 50% do tampo, com
  mancha de terreno por baixo. `[captura]`
- **Paleta.** Verde-oliva e ocre, com variação regional forte (o mesmo bioma muda de tom entre territórios)
  e sombra colorida em vez de cinza. `[captura]`
- **Agrupamento.** A vegetação acompanha a borda dos planaltos: a linha de árvores marca a quebra do
  terreno, o que reforça a leitura de altura de graça. `[captura]`
- **Borda.** Falésia vertical com estratos visíveis, topo de grama e paredão de pedra, às vezes com 2 a 4
  níveis empilhados na mesma vista. A costa tem praia larga e gradiente de turquesa para azul profundo.
  `[captura]`
- **Altura.** É o pilar declarado do jogo: o relevo muda linha de visão, dá vantagem a quem ataca de cima e
  decide onde a cidade pode nascer, e o bioma de cada território é escolhido por elevação e posição no
  planeta. `[fonte]`
- **O que fica.** Uma só: árvore na borda do planalto comunica altura sem custo nenhum de malha. Cabe na
  decisão 3.

### 2.4 Old World (2021)

Base: captura oficial de mapa aberto com grade e nomes de rio, thread longa do Quarter to Three com
jogadores analisando o mapa, e a página de episódios do podcast da própria Mohawk, que apresenta Adam
Garland como artista de ambiente responsável por modelar terreno e melhorias rurais.

- **Silhueta.** Árvore pequena e redonda, plantada em moita, e a floresta aparece como pontilhado de copas
  sobre chão visível, mais parecida com Civilization VI do que com Civilization V. `[captura]`
- **Escala.** Na captura, a casa tem cerca de 90 a 100 px e a copa de 15 a 20 px, de 18% a 22% da largura da
  casa, com 6 a 10 árvores por casa e cobertura de 40% a 60% do tampo. `[captura]`
- **Paleta.** Verde seco e amarelo de trigo, com manchas de bioma grandes, e o mapa tem cara de mapa
  desenhado, com nomes de rio e de serra escritos por cima. `[captura]`
- **Agrupamento.** A floresta forma manchas soltas de 2 a 5 casas, e a montanha forma cadeia contínua de
  várias casas, com o mesmo pico repetido em escalas diferentes. `[captura]`
- **Borda.** A costa é marcada por um anel de água turquesa com cerca de uma casa de largura e uma linha
  branca fina na arrebentação; a grade hexagonal é desenhada por cima da água, o que deixa a costa legível
  como casas e não como desenho. `[captura]`
- **Altura.** Terraço com parede de rocha, sombra longa, neve no cume e uma nuvem de fumaça no vulcão. O
  gerador tem sombra de chuva: a encosta a favor do vento e a encosta oposta recebem biomas diferentes, o
  que é o exemplo mais radical de "o relevo escreve o bioma" entre as referências. `[fonte]`
- **O que fica.** A linha branca fina da arrebentação, mais barata que a espuma larga de Civilization VI,
  e a ideia de que a mancha de bioma pode seguir a encosta. A primeira entra na decisão 1, a segunda fica
  para quando houver geração de bioma por relevo, que hoje não existe.

### 2.5 Endless Legend (2014)

Base: entrevista da MCV sobre a tecnologia de terreno, o manual oficial em PDF e uma captura oficial de
cidade em terreno de inverno. Não usei captura de costa deste jogo, e o que é leitura visual está marcado.

- **Silhueta.** Árvore fina e alta, tipo conífera de desenho, e a montanha é agulha de rocha, não cone:
  massa vertical estreita com lascas. `[captura]`
- **Escala.** Na captura de inverno a casa tem cerca de 110 px e a árvore de 15 a 25 px de largura com 40 a
  55 px de altura, então a árvore é alta e estreita, o contrário da nossa copa baixa. `[captura]`
- **Paleta.** Tons frios e um tratamento pintado, com contraste alto entre rocha escura e neve. No inverno
  o mapa inteiro troca de paleta e a água costeira congela. `[fonte]`
- **Agrupamento.** Vegetação em tufos esparsos, com muito chão aparente; a floresta lê pelo número de tufos
  por casa, não pela cobertura. `[captura]`
- **Borda.** O jogo tem sete altitudes por casa, e a regra publicada no manual é que, quando duas casas
  diferem em mais de uma unidade de altitude, aparece falésia entre elas, com vantagem de combate para quem
  está em cima. `[fonte]`
- **Altura.** É o sistema mais explícito das sete referências: sete níveis, falésia como marcador de
  desnível e bônus mecânico. A Amplitude declarou que precisou de cerca de 15 meses e de tecnologia própria,
  porque "nada do que existe na Unity" resolvia hexágonos com sete camadas de altitude. `[fonte]`
- **O que fica.** O vocabulário de falésia como sinal de nível, que é exatamente o que falta no nosso degrau
  de 0,45. Entra na decisão 4.

### 2.6 Before We Leave (2020)

Base: matéria do 4Gamer no lançamento, blog de desenvolvimento do artista principal Tom republicado fora da
Steam, e a página do podcast Lightmap com os dois criadores. Não usei captura própria deste jogo; o que não
tem marca de fonte é inferência.

- **Silhueta.** Mundo pequeno, de planeta, com casas e árvores em escala de brinquedo e contorno suave.
  `[fonte]`
- **Escala.** A grade hexagonal é o chão do planeta inteiro, e o mapa é pequeno de propósito: dá para ver o
  planeta todo. A árvore é um objeto pequeno em cima da casa, não uma massa. `[fonte]`
- **Paleta.** Pastel, com pouca saturação e contraste baixo, coerente com o tom calmo do jogo. `[fonte]`
- **Agrupamento.** As construções precisam caber "num grupo de hexágonos", e o artista conta que voltava
  para o Maya porque a casa precisa ficar boa de todos os ângulos e o hexágono é forma difícil de preencher.
  `[fonte]`
- **Borda.** Borda de casa limpa, sem espuma nem orla, porque a costa é uma transição de cor entre casas.
  `[inferência]`
- **Altura.** Terraço baixo e arredondado, montanha com cara de cone de brinquedo, e a leitura de altura é
  fraca: é um jogo de cidade, não de relevo. `[inferência]`
- **O que fica.** Uma ideia de composição: o objeto pode ser pequeno e ainda legível se a casa tem contraste
  de tom. Não serve para floresta, onde a massa é que resolve. `[hipótese]`

### 2.7 Anno 1800 (2019)

Base: análise de quadro do blog do Thomas Poulet, guia de configuração gráfica do CheckFPS e uma captura
oficial de cidade grande com mar ao fundo.

- **Silhueta.** Árvore é adereço de rua, plantada em fileira, com copa redonda e tronco alto; a leitura não
  é de floresta, é de arborização urbana. `[captura]`
- **Escala.** Não há casa hexagonal: a unidade é o quarteirão, então a razão com a nossa casa não existe.
  `[inferência]`
- **Paleta.** Naturalista, com céu e luz dirigindo o tom, e o mar ao longe vira gradiente liso de azul com
  clareamento no horizonte. `[captura]`
- **Agrupamento.** As árvores acompanham avenida e praça, e a densidade é decisão urbanística, não de bioma.
  `[captura]`
- **Borda.** A costa tem praia, molhe e construção; a água encosta na geometria e o contato é tratado com
  interação de água: o motor marca no estêncil "água de construção" para fonte e lago e "barco", classes que
  recebem tratamento próprio depois do passe de profundidade. `[fonte]`
- **Custo de água.** O guia de configuração registra que baixar a qualidade de reflexo da água quase não
  muda a imagem a partir da câmera isométrica padrão: é o preço que o realismo de água cobra e que a nossa
  câmera também não precisa pagar. `[fonte]`
- **Altura.** Não comunica altura de terreno, porque não há terreno com nível; a altura é do edifício.
  `[inferência]`
- **O que fica.** A confirmação de que água realista com reflexo é caro e rende pouco na nossa câmera. O que
  rende é a cor por profundidade e a linha de contato, que é a decisão 1.

## 3. O que se repete em cada elemento

Esta seção junta as sete referências e converte o que se repete em número para este projeto. Onde o número
é escolha minha e não medida de outra referência, está dito.

### 3.1 Árvore

- **Número por casa.** As referências caem em dois campos. Campo da massa: Civilization V com 15 a 25 copas
  por casa e cobertura de 90% a 100%. Campo da moita: Civilization VI com 5 a 8, Old World com 6 a 10,
  Humankind com 4 a 8, Endless Legend com tufos esparsos. Nenhuma das sete usa menos de 4 por casa.
  `[captura]`
- **Copa contra a casa.** De 8% a 10% da largura da casa em Civilization V (muitas copas), de 17% a 22% em
  Civilization VI e Old World (poucas copas), de 25% a 35% em Humankind (câmera baixa). `[captura]`
- **Cobertura de silhueta.** O mínimo para ler floresta nas referências é cerca de 40% do tampo coberto
  quando há chão de bioma contrastado por baixo (Old World), e cerca de 90% quando o chão é da mesma cor da
  copa (Civilization V). `[captura]`
- **Silhueta.** Todas usam de 2 a 3 formas de copa no mesmo bioma, e a variação é de altura e de largura, não
  de espécie desenhada. `[captura]`
- **Grupo e borda.** Em todas, a mancha de floresta atravessa a divisa da casa: a copa mais externa passa do
  limite geométrico, e é isso que impede a floresta de virar coleção de casas verdes. `[captura]`
- **Paleta.** Sempre 2 ou 3 valores do mesmo verde na mesma casa, com claro em cima e escuro embaixo, e o
  tampo da casa de floresta mais escuro que o campo aberto. `[captura]`
- **Altura da árvore.** Entre 0,25 e 0,45 da largura da casa nas referências de câmera parecida com a nossa.
  `[inferência]`
- **Conta para nós.** Com 6 árvores por casa, copa de 0,44 a 0,50 de diâmetro e dispersão de 0,66, a conta dá
  de 0,9 a 1,4 metro quadrado de copa sobre 2,598 de área da casa, ou 35% a 55% de área, e de 55% a 70% de
  cobertura de silhueta por sobreposição. Hoje são 11% a 20%, o que explica a leitura de "dois arbustos".
  `[repo]`

### 3.2 Montanha

- **Cumes por casa.** Civilization V, Civilization VI, Old World e Endless Legend usam um cume por casa e
  deixam a cadeia nascer da repetição em casas vizinhas. Humankind usa crista contínua, com 2 a 4 quebras de
  nível na mesma vista. Nenhuma usa três cumes dentro da mesma casa como regra, e é por isso que a decisão
  5.3 é desvio consciente: se a casa de serra aparecer isolada no mapa gerado, cume único lê como tenda.
  `[captura]`
- **Altura contra largura.** De 1,5 a 2 vezes a largura da casa nas referências com câmera parecida. Acima
  disso a montanha começa a esconder o que está atrás, o que é aceitável em jogo com câmera que gira e ruim
  no nosso caso, em que a casa de trás fica sempre escondida. `[captura]`
- **O que diz o nível.** Em todas as referências com nível, o marcador é a parede vertical entre dois
  patamares, com topo de vegetação e base de rocha. A cor do tampo ajuda, mas não é o sinal principal.
  `[captura]`
- **Face iluminada contra face na sombra.** As sete têm duas faces visíveis com valores bem diferentes, de
  modo que a montanha tem lado claro e lado escuro mesmo sem contar casa. `[captura]`
- **Neve e detalhe.** Civilization V, Civilization VI, Old World e Humankind usam branco no topo como
  reforço de altura. Endless Legend usa lasca de rocha clara. É reforço, não substituto da silhueta.
  `[inferência]`
- **Borda.** A montanha encosta na casa vizinha sem moldura: a base se funde com a encosta, e a divisa é
  escondida por vegetação ou por sombra. `[captura]`
- **Conta para nós.** O topo hoje chega a 2,50, o que já é 1,44 vez a largura da casa, então a altura está
  no limite certo e não deve subir. O que falta é a crista: três cumes de 0,55, 0,85 e 1,10 sobre a mesma
  base, com deslocamento lateral de 0,20 a 0,30 cada, mantendo o topo em 2,45, que é o teto adotado na
  decisão 5.3. `[repo]`

### 3.3 Mar

- **Bandas.** As cinco referências com mar visível marcam a costa com duas ou três bandas: espuma ou linha
  branca na linha d'água, raso claro com cerca de meia casa a uma casa de largura, e fundo escuro. `[captura]`
- **Cor.** O raso é o mesmo azul clareado e levemente esverdeado, e o fundo é dessaturado e escuro; a
  diferença de valor entre os dois é grande, de 30% a 50% de brilho. `[captura]`
- **Espuma.** Civilization VI tem anel branco contínuo; Old World tem linha branca fina; Civilization V tem
  só brilho pontilhado; Anno 1800 tem rebentação que depende do trecho de costa e da configuração de
  qualidade. Em todas, a espuma fica do lado da água, encostada na terra, e nunca do lado da terra.
  `[captura]`, `[fonte]`
- **Largura da espuma.** De 2 a 4 px na captura de Civilization VI, o que na escala daquela casa dá de 2% a
  3% da largura. Traduzido para 1,732 de largura, dá de 0,03 a 0,05, ou seja uma faixa muito fina, não um
  anel grosso. `[captura]`
- **Onda.** Civilization VI e Old World têm onda quase parada, com brilho em vez de movimento. Anno 1800
  tem onda animada, e é o único que precisa dela porque a câmera chega perto. `[captura]`
- **Custo.** Anno 1800 paga reflexo de água em tela cheia e a própria comunidade desliga esse reflexo sem
  perda visível na câmera isométrica. `[fonte]`
- **Conta para nós.** Faixa de raso de 0,55 de largura no mundo, espuma de 0,10 a 0,12 encostada na divisa,
  três valores de água (raso, médio, fundo) com 0,22 de clareamento no raso e 0,28 de escurecimento no fundo,
  e nada de reflexo. `[hipótese]`

## 4. O que não se aplica a este projeto

- **Textura pintada à mão.** Civilization VI, Humankind e Anno 1800 pintam o chão em atlas de imagem; aqui
  não há arquivo de imagem nenhum, e o padrão do shader é procedural. Copiar a pintura seria trocar a regra
  do projeto por asset.
- **Textura fotográfica e PBR com albedo, rugosidade e normal em 2k.** Exige mapa autoral e tiling; o nosso
  padrão é contínuo por construção, e textura em 2k num terreno de 1,732 de lado vira ruído sem sentido.
- **Normal map de terceiro.** As referências ganham relevo de pedra e casca com normal map; aqui a normal é
  por face, calculada da própria malha, e um normal map falso brigaria com ela.
- **Cartão de vegetação com alpha.** Quase todo 4X desenha folhagem em plano com recorte alfa; sem textura,
  o recorte teria que ser geométrico e o custo em triângulo explode.
- **Iluminação por hora do dia.** Anno 1800 e Humankind mudam sol, exposição e neblina conforme a hora; o
  nosso sol é fixo em (-48°, -38°) e a paleta é constante, então qualquer referência que dependa de luz
  variável não transfere.
- **Câmera que gira.** Civilization V, Civilization VI, Humankind, Old World, Endless Legend e Anno 1800
  permitem girar ou inclinar. Eles podem gastar detalhe em todas as faces; nós temos uma face só, o que é
  vantagem, mas significa que número de detalhe por casa deles não serve de meta.
- **Profundidade de campo e desfoque.** Endless Legend e Anno 1800 usam desfoque para separar planos; a nossa
  câmera é fixa e distante, e o desfoque só custaria quadro por segundo e comeria a leitura da borda.
- **Terreno esculpido por heightmap e textura virtual.** Anno 1800 tem terreno contínuo com textura virtual
  em mosaico; aqui o chão é prisma por casa, e não existe malha contínua para esculpir.
- **Variante sazonal de terreno.** Endless Legend troca a paleta inteira no inverno e congela a água costeira;
  aqui seria uma segunda paleta por bioma e uma máquina de estado, sem ganho de leitura no mapa de 250 turnos.
- **Ícone por casa como no Strategic View.** Resolve leitura e destrói o visual 3D; o projeto já rejeitou
  ícone no terreno em [02-arte.md](02-arte.md).

## 5. Seis decisões, em ordem de impacto na leitura

Cada decisão traz o que fazer, a constante inicial, o custo estimado e o risco. Todas cabem na frente de
terreno da fase 18, com uma ressalva que vale registrar: três delas (5.1, 5.4 e 5.5) mexem no
`shaders/terreno.gdshader`, que não está na lista de arquivos do contrato da fase 18 e portanto precisa
entrar como arquivo da frente antes de alguém editar, e a linha `specular_disabled` desse shader é do lead.

### 5.1 Costa em três bandas: espuma, raso e fundo

- **O que fazer.** Pintar a água em três bandas por distância à terra, sem malha nova: faixa de espuma
  encostada na divisa da casa de água que tem terra vizinha, faixa de raso depois dela, e fundo no resto.
  A distância vem de um canal livre do vértice (`UV.x`, porque o shader só lê `UV2`), preenchido em
  `scripts/hex_grid.gd` com a vizinhança já calculada na geração da casa.
- **Constante inicial.** `LARGURA_RASO = 0.55`, `LARGURA_ESPUMA = 0.12`, `ESPUMA_FORCA = 0.85`,
  `CLAREAR_RASO = 0.22`, `ESCURECER_FUNDO = 0.28`, `ESPUMA_COR = branco levemente azulado`.
- **Custo.** Zero triângulo, um atributo por vértice já existente e de 15 a 25 instruções no fragmento da
  água. É o maior ganho de leitura por menor custo do documento.
- **Risco.** A interpolação entre os 6 vértices da borda pode fazer a espuma entrar torta na casa; se
  acontecer, o caminho é gravar a máscara por canto em vez de por vértice. Segundo risco: `specular_disabled`
  no shader, que precisa de decisão do lead para a água ter brilho.

### 5.2 Floresta como massa: 6 árvores, copa maior, grupo atravessando a divisa

- **O que fazer.** Subir `ARVORES_POR_FLORESTA` de 2 para 6, aumentar a copa da peça e o raio de dispersão
  para a copa mais externa passar da divisa, com duas ou três alturas diferentes por casa tiradas do mesmo
  hash determinístico que já existe.
- **Constante inicial.** `ARVORES_POR_FLORESTA = 6`, copa de 0,44 a 0,50 de diâmetro na escala 1,
  `ESCALA_ARVORE = 1.15` a `1.50` (hoje 1,25 a 1,70), `RAIO_DO_CENARIO = 0.66` (hoje 0,52).
- **Custo.** 300 triângulos por casa de floresta (6 peças de 50), contra 100 hoje. Num mapa de 400 casas com
  12% de floresta são 48 casas e 288 instâncias, o que continua sendo uma chamada de desenho só no
  `MultiMesh`. Medir no mesmo banco da fase 12, que fechou em 461 e 473 quadros por segundo.
- **Risco.** Overdraw de copa e a floresta engolir a unidade em cima dela. Mitigação: árvore mais baixa que
  hoje, para a cápsula da unidade continuar aparecendo por cima.

### 5.3 Serra de dois ou três cumes, com crista e face de sombra

- **O que fazer.** Trocar o cone único por uma crista de três cumes sobre a mesma base, com alturas
  diferentes, deslocamento lateral diferente e uma face virada para a sombra, mantendo o topo abaixo do teto
  atual para a névoa não ser atravessada.
- **Constante inicial.** Cumes de `0.55`, `0.85` e `1.10` acima do nível da casa, deslocamento lateral de
  `0.20` a `0.30`, `TETO_PICO = 2.45` (hoje o topo chega a 2,50), raio de cada cume de 0,28 a 0,40.
- **Custo.** De 10 a 12 triângulos por cume, então a casa de serra vai de 40 para 62 a 66 triângulos, mais
  50% na malha só das casas de serra. Não muda contagem de vértice do resto do mapa.
- **Risco.** Três cumes podem virar três tendas alinhadas, que é o mesmo defeito do ápice no centro
  geométrico já corrigido na fase 12; o deslocamento lateral precisa sair de hash, não de senoide. Segundo
  risco: pico acima do teto da névoa entrega terreno escondido, que é invariante do contrato.
- **Estado em curso.** Quando fechei este documento, `scripts/hex_grid.gd` já tinha, sem commit, uma crista
  de 2 a 3 cumes com `CUME_BAIXO = 0.55`, `CUME_ALTO = 0.92`, `PASSO_DO_CUME = 0.28`, `RAIO_DO_CUME = 0.44`,
  cinco lados por cume e desvio de ápice de 0,09, com o eixo da crista preso a 0, 60 ou 120 graus. A
  diferença para o que eu proponho aqui é o teto (eles param em 0,92 acima do tampo, eu sugeria até 1,10) e
  a face de sombra explícita, que lá ainda depende só da luz.

### 5.4 Degrau com talude e aresta clara

- **O que fazer.** Marcar o desnível de 0,45 com uma faixa de rocha na base da parede e uma aresta de valor
  claro no topo, para o olho ler altura pela forma e não pela cor do bioma escurecida.
- **Constante inicial.** Faixa de rocha de `0.09` de altura na base da parede, `ESCURECE_LATERAL = 0.16`
  (hoje 0,10), aresta de `0.02` de altura com valor 1,12, tudo no shader.
- **Custo.** Primeiro passo sem triângulo nenhum, só no fragmento, usando a normal da parede. Se a captura
  mostrar que ainda falta relevo, o segundo passo é talude de verdade: mais 12 triângulos por casa de terra,
  de 30 para 42, e aí sim mexe em geometria.
- **Risco.** A aresta clara em toda casa vira grade desenhada, que é justamente o que a fase 12 removeu do
  tampo; a aresta só deve aparecer onde a casa tem vizinha mais baixa, o que dá para fazer pela mesma
  vizinhança da decisão 5.1.
- **Estado em curso.** O código sem commit já mudou o caminho: `ESCURECE_LATERAL` e `ESCURECE_BISEL` foram a
  zero, com o comentário de que quem separa a parede é a luz e não o tom, e o shader ganhou `piso_de_luz`
  em 0,14 com `EMISSION` proporcional ao albedo nas faces inclinadas. Isso resolve a parede preta; a aresta
  clara e a faixa de rocha na base continuam sem equivalente.

### 5.5 Onda direcional em vez de ruído isotrópico

- **O que fazer.** Trocar o padrão de água que anda em duas direções por uma onda com direção e comprimento
  fixos, com brilho na crista e achatamento com a distância, para a água não ferver no zoom afastado.
- **Constante inicial.** Direção `(0.86, 0.50)` normalizada, comprimento de `0.9` no mundo, amplitude de
  brilho de `0.06`, e o mesmo fator `perto` que o shader já usa em `textura_longe` para achatar a onda
  depois de 85 unidades.
- **Custo.** Nenhum triângulo, de 10 a 15 instruções no fragmento, e possivelmente menos que hoje, porque a
  onda direcional substitui duas amostras do padrão.
- **Risco.** Aliasing nas bordas de onda quando a casa está muito inclinada na tela; mitiga com derivada ou
  com o achatamento por distância.

### 5.6 Tom por casa e por bioma: floresta mais variada, tampo de floresta mais escuro

- **O que fazer.** Diferenciar a variação de tom por bioma em vez de usar `variacao_tom` único, e escurecer
  o tampo da casa de floresta em relação ao campo aberto, que é o que as sete referências fazem para a
  mancha de floresta se destacar do chão sem precisar de árvore maior.
- **Constante inicial.** `variacao_tom` de `0.26` na floresta, `0.20` no campo, `0.14` na planície e
  `0.10` na água; `ESCURECE_TAMPO_FLORESTA = 0.08`; `DESATURA_FUNDO = 0.28` no mar fundo, como já pede a
  seção 3.3. Tudo com o mesmo sorteio por casa que já existe (`_sobra`).
- **Custo.** Zero triângulo, uma tabela de quatro valores no shader, e nenhum vértice novo, porque
  `variacao` já chega em `UV2.y`.
- **Risco.** Aumentar contraste por casa na floresta pode virar xadrez de casas verdes, que é o defeito que
  a fase 12 evitou ao usar diferença de brilho e não de matiz; e escurecer o tampo de floresta reduz o
  contraste contra a névoa, então o valor tem que ser conferido com a névoa ligada. Manter a regra de
  brilho.

## 6. Fontes

Todas as páginas foram abertas em 03/12/2026 e respondem em navegador. Quatro páginas bloqueiam leitura
automática (a da CivFanatics responde com limite de requisição, as duas wikis do Fandom e a do Podtail
respondem com 403 para robô), então o conteúdo delas foi lido por trecho de busca ou por página espelho, e é
o que está dito em cada uso.

1. Civilization V, captura oficial com grade hexagonal: <https://store.steampowered.com/app/8930/>
2. Civilization V, anúncio do Strategic View reproduzido no fórum: <https://forums.civfanatics.com/showthread.php?t=371765>
3. Civilization V, terreno e recursos por casa: <https://civilization.fandom.com/wiki/Terrain_(Civ5)>
4. Civilization VI, direção de arte por Brian Busatti: <https://www.ign.com/articles/2016/05/13/how-firaxis-will-redefine-civilizations-art-style-in-civ-6-ign-first>
5. Civilization VI, a mesma entrevista republicada: <https://www.jikguard.com/news/making-civilization-vi-both-playable-and-beautiful/>
6. Civilization VI, resposta oficial sobre silhueta e cor de distrito: <https://steamcommunity.com/app/289070/discussions/0/135510557007145201/>
7. Civilization VI, cor de água rasa contra mar fundo, discussão da comunidade: <https://steamcommunity.com/app/289070/discussions/0/4553785323974412760/>
8. Civilization VI, capturas oficiais: <https://store.steampowered.com/app/289070/>
9. Humankind, terreno com o programador 3D chefe Timothée Raulin: <https://www.pcgamesn.com/humankind/terrain>
10. Humankind, anúncio oficial do foco em terreno: <https://store.steampowered.com/news/app/1124300>
11. Humankind, capturas oficiais: <https://store.steampowered.com/app/1124300/>
12. Old World, capturas oficiais: <https://store.steampowered.com/app/597180/>
13. Old World, discussão longa sobre leitura do mapa e sombra de chuva: <https://forum.quartertothree.com/t/old-world-pka-ten-crowns-from-soren-johnson/134746>
14. Old World, página de episódios do podcast da Mohawk com o artista de ambiente: <https://podtail.nl/podcast/mohawk-games/old-world-s-pharaohs-of-the-nile-dlc/>
15. Endless Legend, entrevista da MCV sobre a tecnologia de terreno: <https://mcvuk.com/development-news/unity-focus-crafting-an-endless-legend/>
16. Endless Legend, manual oficial em PDF: <https://cdn.akamai.steamstatic.com/steam/apps/289130/manuals/User%27sManual.pdf>
17. Endless Legend, terreno e inverno: <https://endlesslegend.fandom.com/wiki/Terrain>
18. Before We Leave, matéria de lançamento: <https://www.4gamer.net/games/568/G056815/20210514011/>
19. Before We Leave, blog do artista principal sobre caber no hexágono: <https://gamehypes.com/news/designing-and-directing>
20. Before We Leave, podcast Lightmap com os criadores: <https://www.iheart.com/podcast/1300-lightmap-conversations-wi-83903958/episode/before-we-leave-a-real-time-strategy-game-without-the-conquest-83906454/>
21. Anno 1800, análise de quadro: <https://blog.thomaspoulet.fr/posts/anno-1800-frame-analysis/>
22. Anno 1800, guia de configuração gráfica: <https://checkfps.io/en/optimize-fps/anno-1800>
23. Anno 1800, capturas oficiais: <https://store.steampowered.com/app/916440/>

## 7. O que não deu para confirmar

- **Contagem de árvore por casa em Endless Legend e Before We Leave.** Não usei captura de floresta dos
  dois, e as páginas oficiais não publicam densidade. O que está no documento para esses dois é inferência.
- **Largura exata da faixa de raso em todas as referências.** Minha leitura é a olho sobre captura, com erro
  de mais ou menos 20 por cento, e nenhuma delas publica número.
- **A regra de falésia do Endless Legend.** O manual foi lido por trecho, e a frase publicada está
  incompleta na parte em que fala da diferença de altitude; a formulação usada aqui, de mais de uma unidade
  de diferença, é a que aparece no trecho disponível e não foi conferida na página inteira.
- **Anno 1800, comportamento da rebentação.** A resposta de representante da Ubisoft sobre a onda depender
  do trecho de costa e da qualidade gráfica foi lida em rastreador de posts oficiais, não na página original,
  e não tem número de configuração associado.
- **Se o brilho de água de Civilization VI é especular ou pintado.** A captura não permite separar, e a
  página da Firaxis não trata do assunto.
- **Número de cumes por casa em Humankind.** A captura é de crista contínua, o que impede contar casa por
  casa; o documento fala de 2 a 4 quebras de nível na mesma vista, que é o que a imagem mostra.
