# Direção de arte: quatro linguagens, uma regra escrita

Data: 05/12/2026. Papéis: direção de arte (4) e design de UX/UI (3), em revisão conjunta, como manda `01-equipe.md`. Este documento responde ao pedido do fundador: analisar a estrutura do jogo inteiro e fixar uma direção da qual não se desvia. Ele não substitui `02-arte.md`, ele corrige: a seção "Consistência entre telas" de `02-arte.md:356` descreve uma interface escura com uma família tipográfica só, e o jogo que existe hoje é papel marfim com serifa nos títulos.

## 0. O veredito

O jogo não tem uma direção de arte. Tem quatro linguagens visuais convivendo, e só uma delas tem regra escrita e provada:

1. o **tabuleiro** 3D, com cor chapada por vértice, textura procedural, nenhum contorno e luz própria;
2. o **papel**, a interface, com paleta gerada e 21 pares de contraste provados (`scripts/ui/tokens.gd`, gerado por `ferramentas/paleta/paletas.py`);
3. a **capa**, a barra do topo e o menu, quase pretos, que pertencem ao papel mas com valor 13 contra 87;
4. a **placa pintada**, os retratos de líder, ainda fora do jogo, com saturação 104 a 131 contra 28 a 68 de tudo o que está dentro.

A prova mais dura não é estética, é de identidade: **a cor de um mesmo dono tem três valores diferentes no código**, tirados de três tabelas que não se conhecem. O dono 2 é verde no retrato, azul na peça e azul na faixa (ΔE 84 e 77). O dono 3 é azul no retrato e ocre na peça (ΔE 88). Em um jogo 4X, onde a cor é o principal portador de posse, isso não é inconsistência de estilo: é informação errada.

## 1. Como foi medido

Sete capturas de 1600x900 pela própria via de captura do jogo (`--shot`, `--res=1600x900`), em `ferramentas/arte/saidas/tela_*.png`, mais duas capturas de controle do mesmo enquadramento com `--sem-textura`. Três scripts medem e desenham, e todos são reproduzíveis:

| script | o que mede | saída |
|---|---|---|
| `ferramentas/arte/prancha_registros.py` | saturação, valor, famílias de matiz e as 6 cores dominantes de cada tela | `saidas/prancha_registros.png` |
| `ferramentas/arte/medir_costuras.py` | valor médio de cada camada, área e cor da faixa de fronteira | console |
| `ferramentas/arte/prancha_donos.py` | ΔE76 entre as três tabelas de cor de dono, lidas do código | `saidas/prancha_donos.png` |

As duas lentes que assinam este documento são os papéis 3 e 4 do estúdio, não personas inventadas:

- **Lente de UX (papel 3).** Pergunta: o que o jogador entende primeiro, e a que custo? Olha hierarquia, contraste, densidade, estado e escala de leitura. Recusa o que só se explica em tooltip.
- **Lente de direção de arte (papel 4).** Pergunta: qual é o sistema, e o que está fora dele? Olha paleta, linha, luz, silhueta e textura. Recusa exceção sem motivo escrito.

## 2. O que está na tela, com número

Cada linha é uma captura real. Saturação e valor em 0 a 100 (valor = luminância média). "Famílias" conta faixas de matiz que ocupam 3% ou mais da tela.

| tela | saturação | valor | famílias | cores dominantes |
|---|---|---|---|---|
| Mapa aberto | 58 | 30 | 4 | `#292D34` 24%, `#2B2F36` 23%, `#D1CCB9` 14% |
| Vila em close | 54 | 44 | 5 | `#878265` 16%, `#434942` 14%, `#92937A` 14% |
| Painel de cidade | 53 | 40 | 2 | `#292D34` 26%, `#F7F1E3` 18% |
| Lista de unidades | 53 | 40 | 2 | as mesmas do painel: só o painel da direita muda |
| Árvore de tecnologia | 39 | 72 | 1 | `#F5EEE0` 30%, `#1D1914` 17% |
| Combate | 56 | 33 | 3 | `#292D34` 22%, `#E7E0D0` 16% |
| Menu | 100 | 13 | 1 | `#1C1711` 89%, `#A28359` 4% |

Duas conclusões saem direto da tabela. Primeira: o mundo 3D vive entre valor 30 e 44 com 4 a 5 famílias de matiz, e as telas de papel medem 72 a 87 com uma. São dois mundos de cor, não dois materiais do mesmo mundo. Segunda: a árvore de tecnologia é o papel sem imagem, 30 tecnologias em cartões de texto e nenhum glifo, e é a tela de valor mais alto do jogo.

## 3. A costura tem endereço no código

### 3.1 A cor do dono tem três donos

| dono | no papel (`lideres.json`) | na peça (`main.gd:26`) | na faixa (`fronteira3d.gd:41`) | ΔE peça | ΔE faixa |
|---|---|---|---|---|---|
| Egito | `#45C4C0` | `#2E7338` | `#59C76B` | 45 | 48 |
| Roma | `#CF5F5A` | `#8C2E2E` | `#E0615C` | 21 | 7 |
| Maias | `#4CB97C` | `#3866A8` | `#6B9EE0` | 84 | 77 |
| Estados Unidos | `#6E9FE4` | `#9E7A29` | `#DBB257` | 88 | 92 |
| Portugal | `#A68CE6` | `#664285` | `#AD80D1` | 31 | 9 |
| Índia | `#DE8F49` | `#297070` | `#61C2BD` | 75 | 77 |

ΔE acima de 20 já é outra cor para o olho. Cinco dos seis donos têm duas cores de identidade, e o comentário de `main.gd:24` comemora "distância mínima 25,7" como se o problema fosse só separar dois donos entre si. Ninguém mediu a distância entre o mesmo dono em camadas diferentes. A prancha `saidas/prancha_donos.png` mostra as três fileiras lado a lado.

### 3.2 O valor não forma hierarquia

Valor médio medido na mesma captura:

| camada | cor | valor |
|---|---|---|
| barra do topo | `#26211B` | 13 |
| terreno, chão do mapa | `#6E7563` | 44 |
| **faixa de fronteira** | `#6ED27F` | **72** |
| cartão de papel | `#D4C5AA` | 78 |
| árvore de tecnologia | `#E6DFD0` | 87 |

A fronteira é o elemento mais claro e mais saturado do mapa (valor 72, saturação 122), fica 28 pontos acima do chão que delimita e ocupa a faixa que `02-arte.md:309` reserva a unidade e edifício (65 a 90). O contorno do território é mais importante que a cidade dentro dele. A causa está em uma linha: `fronteira3d.gd:156` põe o material em `SHADING_MODE_UNSHADED`, então a faixa não recebe o sol com exposição 0,45 que o terreno recebe e sai com a cor crua. O papel da interface, que deveria ser o topo da hierarquia, fica 6 pontos acima dela.

### 3.3 O contorno prometido nunca foi construído

`02-arte.md:29` promete "contorno por casco invertido (inverted hull) de 1,5 px". O método tem nome, e não tem código. O projeto tem um único shader, `shaders/terreno.gdshader`, e a busca por `cull_front` em `scripts/` não devolve nada. Os únicos contornos do jogo estão em três lugares de interface: `ui/retrato.gd` (`draw_polyline`), `ui/emblema.gd:188` e o anel da névoa em `nevoa3d.gd`. Ou seja: o jogo desenha contorno no papel e não desenha no mundo 3D.

### 3.4 A textura é ruído, não marca

`hex_grid.gd:63-70` liga `TEXTURA_FORCA 0.98`, `TEXTURA_CONTRASTE 1.60`, `RELEVO 0.30`. A captura com `--sem-textura` prova o que essa textura entrega: com ela, o chão mede valor 44 e saturação 45; sem ela, valor 45 e saturação 45. Ela não muda a linguagem, só acrescenta variação fina (1,41x, medido em `02-arte.md:146`). Na tela ela lê como mancha suja, e mancha suja é o oposto de cor chapada.

### 3.5 Papel e tabuleiro não compartilham luz

A interface é iluminada por nada: cor de token, chapada. O tabuleiro é iluminado por um sol de intensidade 1,25 com ambiente 0,42 (`02-arte.md:272`), com piso de luz 0,55 no shader. O papel é creme quente (`#F5EEE0`, matiz 38 graus) e a névoa do mapa é azul-fria (`#292D34`, matiz 215). A Interface parece colada por cima porque ela está, de fato, em outra temperatura de luz.

## 4. O que a lente de UX vê

1. **O primeiro elemento lido da tela é a fronteira**, e ele não é o que o jogador precisa decidir. Onde ele deveria ler "minha cidade cresceu", ele lê "meu território tem borda".
2. **O mapa tem 4 a 5 famílias de matiz contra 1 do papel.** Não há como o olho agrupar a cena: cada hexágono é uma cor nova, e a interface é uma só. O jogador precisa reaprender a paleta a cada tela.
3. **A cor do dono não é confiável** (seção 3.1), então a única pista estável de posse é a forma. Isso viola o princípio 6 de `03-ux.md:12` ("cor nunca sozinha") pelo avesso: a cor existe, está sozinha e mente.
4. **A árvore de tecnologia não tem hierarquia visual**: 30 cartões de texto com o mesmo peso, sem glifo, sem cor de estado, sem agrupamento por era visível. É a tela mais longa de leitura do jogo e a de menor apoio visual.
5. **A escala de leitura não foi testada no mapa**: a 320 px de largura (o teste de miniatura de `02-arte.md:372`), o que sobra são manchas de terreno e a faixa verde. As peças somem.

## 5. O que a lente de direção de arte vê

1. **Não existe sistema de linha.** O papel desenha contorno com 1 a 2 px de tinta em tudo (`retrato.gd`, `emblema.gd`, `marca.gd`); o mundo 3D não desenha contorno em nada. Duas gramáticas de desenho no mesmo produto.
2. **Três luzes na mesma tela**: o sol do terreno, o material sem luz da faixa e a luz nenhuma do papel. Nenhuma delas foi reconciliada.
3. **Paleta sem governo**: uma tabela gerada e provada (`tokens.gd`, 21 pares de contraste) contra três tabelas escritas à mão (`hex_grid.gd:15`, `main.gd:26`, `fronteira3d.gd:41`) e uma quarta em `modelos3d.gd:38`. A interface não pode divergir porque um script a gera e testa. O mapa diverge porque ninguém o impede.
4. **A silhueta não foi desenhada.** Árvore é cartão sobreposto em três escalas, cidade é seis arquétipos em uma escala, unidade é 1,28 fixo. Sem contorno e sem silhueta própria, o que separa uma peça da outra é só a cor.
5. **O detalhe não informa.** A textura procedural não diz bioma, não diz altitude, não diz nada: o bioma já vem da cor por vértice. É custo de shader sem função de leitura.

## 6. A direção: tabuleiro impresso

Uma frase: **o jogo é um jogo de tabuleiro impresso sobre a mesa, e a interface é o livro de regras que veio na caixa.**

O mapa é a prancha impressa: cor chapada, trama de impressão, linha de tinta. As unidades, as árvores e a cidade são peças de papelão em pé: silhueta sólida, contorno de tinta, sombra dura. A interface é o livro: papel marfim, tinta de nanquim, ocre de carimbo, serifa nos títulos. Os líderes são as placas retratadas no começo de cada capítulo.

Por que esta direção e não outra:

- **Aproveita 100% do que já existe.** A paleta do papel é gerada e provada; o shader de três bandas já está escrito; a cor por vértice já está em todo modelo; não há textura de imagem em lugar nenhum; nenhum asset de terceiro entra.
- **Resolve o medo original de `02-arte.md:5`.** O texto recusa contorno porque "o hexágono já tem aresta" e "contorno preto em cada hexágono desenha a grade duas vezes" (`02-arte.md:7`). Em um tabuleiro impresso, a grade já é uma linha impressa, e o contorno fica só nas peças, nunca na grade. O problema deixa de existir em vez de ser contornado.
- **Resolve a hierarquia de valor por construção.** Prancha 35 a 55, peça 60 a 75, papel 85 a 95, tinta acima de 90 mas em menos de 3% da área. A fronteira deixa de ser luz e passa a ser tinta.
- **Dá função à textura.** A trama de impressão não é enfeite: ela diz "isto é impresso" e para de competir com a cor. Onde hoje há ruído, passa a haver marca.
- **Torna o retrato pintado impossível e a placa nativa.** Saturação 104 a 131 não cabe em um sistema de 28 a 68. A placa de iluminura com paleta travada mede 48 e cabe.

## 7. As dez regras

Cada regra tem um teste. Regra sem teste é opinião.

| # | regra | teste |
|---|---|---|
| R1 | Toda cor do mundo vem de token gerado, nenhum `Color(` literal em `hex_grid.gd`, `fronteira3d.gd`, `main.gd`, `modelos3d.gd`, `construcao.gd`, `vegetacao3d.gd` | grep no CI: zero ocorrências fora de `tokens.gd` |
| R2 | Escada de valor: prancha 35 a 55, peça 60 a 75, papel 85 a 95, tinta ≥90 em ≤3% da área | medir a captura, como em `medir_costuras.py` |
| R3 | Nenhuma superfície `UNSHADED` maior que 0,5% da tela | a faixa mede 2,8% hoje |
| R4 | Peça tem contorno de tinta de 1,5 a 2 px na resolução de 1600x900 | comparar a borda da peça com a do papel |
| R5 | Textura é marca impressa, nunca ruído: trama de linhas com passo constante em pixels de tela | A/B com e sem textura muda a leitura, não só o detalhe |
| R6 | Uma luz só: sol único, sombra dura, ambiente na cor do papel | sombra sem gradiente; ambiente quente |
| R7 | Nenhum gradiente dentro de superfície: três bandas e nada entre elas | medir a variação dentro de uma face |
| R8 | Papel: ocre só na ação primária, serifa só a partir de 23 px, ícone sempre com traço de 2 px | `tokens.gd` já garante metade; falta o ícone |
| R9 | Retrato é placa: paleta travada, saturação entre 40 e 60 | medir a placa, como em `medir_placas.py` |
| R10 | Em preto e branco, prancha, peça e papel continuam separados por 12 pontos de valor ou mais | converter a captura para L e medir |

## 8. Matriz de aderência

| elemento | regras | hoje | custo de corrigir |
|---|---|---|---|
| Terreno e hexágonos | R1, R5, R7 | textura 0,98 e relevo 0,30 fora de regra, 4 a 5 famílias de matiz | 2 h no shader e nas constantes |
| Faixa de fronteira | R1, R3 | `UNSHADED`, valor 72, 2,8% da tela, cor de tabela paralela | 30 min |
| Peças (unidade, árvore, prédio) | R4, R6 | sem contorno nenhum, sombra suave | 4 h no invólucro invertido |
| Cor de dono | R1 | três tabelas, ΔE até 92 no mesmo dono | 3 h, uma tabela só, gerada |
| Névoa | R2 | valor baixo e dessaturado, obedece em espírito | 0 |
| Papel e cartões | R8 | gerado, 21 pares provados | 0 |
| Barra do topo e menu | R2, R8 | valor 13, capa da mesma caixa | 0 |
| Árvore de tecnologia | R8 | 30 cartões de texto, zero glifo | 1 dia |
| Retratos | R9 | aplicado em 06/12/2026: 16 placas no painel de diplomacia, medidas na tela entre 40,0 e 58,3 de saturação | 0 |

A placa do líder se mede **na tela**, com o retrato composto sobre o papel do cartão, que é como o jogador a vê. Medir o PNG solto engana: o arquivo tem alfa, e o pixel transparente lido como preto derruba o valor para 8 a 22 e a saturação para 11 a 17, número que já fez a placa parecer fora do registro sem estar. A receita é a de `medir_placas.py`: recortar o quadrado de 168 px do retrato na captura de 1600x900 e medir a saturação média em 0 a 255. Em 06/12/2026 as dezesseis placas ficaram entre 40,0 (`general_de_ferro`) e 58,3 (`rainha_do_rio`), com o papel do cartão medindo 21,0 no mesmo instrumento.

## 9. Ordem de execução

Cada passo muda o que aparece na tela e tem prova própria. Nenhum passo depende de asset novo.

1. **A fronteira vira tinta** (30 min). Tirar o `UNSHADED`, pintar a faixa com a cor do dono escurecida e o contorno em tinta. Prova: a mesma captura de vila, com a escada de valor refeita; a faixa desce de 72 para a faixa da peça.
2. **O tabuleiro para de fingir textura** (2 h). `TEXTURA_FORCA` para 0,15, `RELEVO` para 0, trama de linhas no lugar do ruído, luz e ambiente na cor do papel. Prova: A/B contra a captura de hoje.
3. **A peça ganha contorno** (4 h). Uma passada invertida reaproveitável para unidade, prédio e árvore, com tinta de `tokens.gd`. Prova: close da vila com as peças destacadas do chão.
4. **Uma tabela de dono só** (3 h). `ferramentas/paleta/paletas.py` passa a emitir as seis cores de dono, e as três camadas leem dela. Prova: `prancha_donos.py` com ΔE zero nas três fileiras.
5. **Tokens do tabuleiro no gerador** (3 h). Biomas, tinta e papel de luz saem de `ferramentas/paleta/paletas.py` junto com a interface, com teste de ΔE na captura.
6. **A árvore ilustrada** (1 dia). Um glifo por tecnologia, grade com linhas de tinta, era como faixa.
7. **As placas** (feito em 06/12/2026). As dezesseis no registro travado, aplicadas no painel de diplomacia como placa de papel ao lado do dossiê, com o povo escrito em caixa alta embaixo do retrato. A saturação medida na tela fica entre 40,0 e 58,3, dentro dos 40 a 60 do R9. O que resta é o desenho de cada rosto (três studies pintados continuam fora do jogo, em `ferramentas/retratos/saidas`: `hatshepsut.png`, `nasser.png` e `pakal.png`, mais um recusado), não o registro nem a aplicação. O teto deste pipeline está medido em `42-identidade-dos-lideres.md` §12.

Os passos 1 a 4 cabem em um dia de trabalho e são os que o jogador vê de imediato: a tela de mapa do turno 1 passa a ter uma hierarquia só.

## 10. O que fica proibido

- Textura de imagem no mundo 3D. O orçamento diz "Nenhuma textura de imagem" (`02-arte.md:329`) e continua valendo.
- Material sem luz fora de um caso com motivo escrito.
- Contorno na grade de hexágonos. A grade é impressa, a peça é recortada.
- Segunda luz, sombra colorida, gradiente dentro de face.
- Asset de terceiro, foto projetada, retrato com saturação acima de 60.
- Qualquer cor nova fora de `ferramentas/paleta/paletas.py`.

## 11. O que este documento pede

Aprovação da direção **tabuleiro impresso** e das dez regras. Com o aval, a execução começa pelo passo 1, que é o de maior ganho por minuto investido e o único que hoje faz o jogador olhar para o lugar errado da tela. Sem o aval, os retratos ficam parados, porque a decisão de registro deles depende desta direção.
