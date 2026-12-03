# Terreno: floresta como massa, serra, degrau e mar

Entrega da frente de terreno, sobre as decisões de `docs/estudio/31-terreno-referencias.md`.
Quatro frentes, na ordem de impacto que o autor pediu: árvore, montanha, mar e custo medido.
A integração veio depois e trouxe uma segunda passada, a névoa ligada sobre o terreno novo, que
fecha com dois defeitos medidos e sete provas novas.

## O que mudou

### 1. Floresta como massa (`scripts/vegetacao3d.gd`, novo)

O defeito era a floresta não aparecer: casa verde igual à planície, sem silhueta. Agora cada casa de
floresta recebe um conjunto de árvores, e o que se lê é a massa da copa, não a cor do tampo.

- 5 a 7 árvores por casa de floresta (`ARVORES_MIN`/`ARVORES_MAX`), com piso de distância
  `DISTANCIA_MINIMA = 0.24` para não nascerem coladas.
- Três silhuetas: conífera (tronco + 3 cones), folhosa (tronco + 2 esferas) e alta (tronco + 2 cones),
  sorteadas por casa com semente, para a orla da floresta não virar carimbo.
- Escala 1.15 a 1.50 (`ESCALA_MIN`/`ESCALA_MAX`), raio de ocupação `RAIO_DO_CENARIO = 0.66`, que é o
  teto da faixa 0.52 a 0.66 que a pesquisa autorizou.
- Teto de 26 árvores por casa (`TETO_DE_ARVORE`) e três `MultiMeshInstance3D`: `"Arvores"` com a
  silhueta principal e `"Arvores2"`/`"Arvores3"` aninhados nela, para a prova de cenário de
  `scripts/main.gd` continuar vendo um nó chamado `"Arvores"` com material único.
- Copas em `COR_COPA = Color(0.26, 0.42, 0.21)` em sRGB: é o albedo que a luz do jogo multiplica.
  Abaixo disso a face na sombra fica preta; acima, a copa fica menta.
- Pedras: 1 por colina e 2 por montanha (`PEDRAS_POR_COLINA`/`PEDRAS_POR_MONTANHA`), bloco de 5 lados
  e 25 triângulos, em `"Pedras"`. Mereka o degrau da colina e o pé da serra.
- As instâncias pousam exatamente em `tile_top` da casa, sem folga vertical: a prova de cenário mede
  o desvio e ele é zero.

### 2. Serra no lugar do cone (`scripts/hex_grid.gd`, `_cumes`)

Antes: um cone pálido por casa, com parede preta. A leitura de serra em Civilization V não vem da cor
do pico, vem da silhueta: vários cumes alinhados, face iluminada contra face na sombra, rocha
escurecendo só na base.

- Dois ou três cumes por casa (`CUMES_MIN`/`CUMES_MAX`), sobre uma base só, com passo
  `PASSO_DO_CUME = 0.30` (as bases se sobrepõem) e raio `RAIO_DO_CUME = 0.48`.
- A crista segue um dos três eixos do hexágono (0, 60 ou 120 graus): cumes de casas vizinhas alinham
  e a serra lê como cordilheira, não como fileira de cones soltos.
- Cada cume tem ombro (`OMBRO_DO_CUME = 0.54`, `ALTURA_DO_OMBRO = 0.52`), ápice deslocado
  (`DESVIO_DO_APICE = 0.09`) e altura própria sorteada: o principal chega a `CUME_ALTO = 1.06`, os
  secundários ficam entre 64% e 86% disso. Antes o teto era um cone de altura fixa.
- Cinco lados por cume (`LADOS_DO_CUME = 5`): cada face pega um ângulo de luz próprio e a serra
  ganha facetas de rocha. Custo: `LADOS_DO_CUME * 3 = 15` triângulos por cume.
- Cor de rocha: base escurecida em `ROCHA_BAIXA = 0.42`, ápice clareado em `ROCHA_ALTA = 0.16`, e o
  tampo da casa de montanha escurecido em `ESCURECE_MONTANHA = 0.45`, para o cinza claro do mapa não
  continuar sendo o topo da montanha. Neve só no nível 4 (`NIVEL_DA_NEVE`), em `NEVE`.

### 3. Degrau com faixa de rocha (`_add_tile_geometry`, só cor)

A parede preta do diagnóstico era o degrau lido como parede chapada. Agora a parede tem dois tons:
`ESCURECE_PE_DA_PAREDE = 0.30` no pé e `CLAREIA_TOPO_DA_PAREDE = 0.10` na aresta de cima. É a aresta
clara que desenha o degrau, e a faixa escura no pé é a rocha. Zero triângulo novo: é gradiente de cor
de vértice.

### 4. Mar com profundidade (`scripts/hex_grid.gd` + `shaders/terreno.gdshader`)

- Quatro faixas de profundidade contadas a partir da costa (`FAIXAS_DA_AGUA = 4`), medidas por busca
  em largura em `_medir_faixas_da_agua()`. A faixa viaja no alfa da cor do vértice (`faixa / 5.0`,
  de 0.2 a 0.8) e o continente força alfa 0.0. **Zero triângulo novo**: a borda de cada faixa cai na
  aresta do hexágono.
- No fragmento, três cores (`agua_rasa`, `agua_meia`, `agua_funda`) misturam por essa faixa, e o mar
  não herda o multiplicador de textura do tampo: era ele que virava duna branca na água.
- Marulho em frequência alta (`textura_escala * 2.6`, não a do tampo): na frequência do tampo a
  mancha larga do bioma reaparece na água como faixa clara atravessando o azul.
- Onda direcional de uma frente só (`velocidade_da_onda = 1.35`, `brilho_da_onda = 0.16`), com a
  crista estreita (`smoothstep(0.86, 1.0, onda)`): crista larga num mar de cor quase uniforme não lê
  como onda, lê como faixa clara, que é a duna de novo com outro nome.
- Todo o detalhe do mar multiplica pela força da textura do terreno, para a captura de comparação
  com força zero continuar sendo um mar chapado de verdade.

## Segunda passada: a névoa sobre o terreno novo

Com a névoa ligada, a serra da frente 1 aparecia antes de ser explorada. Em `build/fase18-geral.png`
(casa 17,12, distância 40) cada casa preta mostrava uma cúpula cinza por cima, e no fechamento de
`build/nevoa-antes-serra.png` (casa 12,3, distância 15) algumas casas de serra cobertas mostravam
ainda uma faixa branca na base. São dois defeitos diferentes, e o primeiro não era onde parecia.

### A hipótese testada e refutada

Hipótese: `origem_da_casa` levanta a tinta só pela altura do relevo da própria casa, então o ápice de
um cume deslocado cairia dentro de uma casa vizinha de tinta mais baixa e sairia de cima dela.

Medido com `build/diag_tinta.gd` (semente 20261129, 34x24, 816 casas, 43836 vértices):

- maior alcance horizontal de um cume a partir do centro da própria casa: **0,6276** (casa 25,15)
  contra o apótema **0,8660**. Cume nenhum alcança a casa vizinha.
- vértice de terreno mais alto dentro do miolo da casa contra a tinta da casa onde ele é desenhado:
  **0 violações**, menor folga **0,0600**, que é exatamente a constante `DESLOCAMENTO_Y`. Pior caso,
  casa (11,3) de colina: `topo 1,000 + relevo 0,190 = vértice 1,190`, tinta em `1,250`.

Ou seja: nenhum vértice de relevo fica acima da tinta, e a hipótese está refutada. A prova de captura
fecha o assunto: pintando a tinta desconhecida de preto puro (`--tinta-preta`) e medindo os
1.078.750 pixels cobertos, a área coberta foi de **4880 pixels acima de 0,06 de luz (máximo 0,6235)**
para **0 pixel (máximo 0,0000)**. Antes da correção havia um vazamento geométrico real, mas ele era
pequeno e ficava na base da parede, não no topo do cume.

### A causa medida da cúpula: luz, não geometria

A tinta desconhecida é `BLEND_MODE_MUL`: ela não tapa, escurece. O cume é cerca de 3,5 vezes mais
claro que o chão da casa, e a razão sobrevive à multiplicação, então a 10 % o relevo continuava
legível. Medido sob a mesma máscara de 1.078.750 pixels, mesma câmera (casa 12,3, distância 15),
trocando só o fator da tinta:

| tinta desconhecida | mediana | p90 | média | pixels acima de 0,06 |
|---|---|---|---|---|
| 10 % (antes) | 0,1080 | 0,1605 | 0,1132 | 89,03 % |
| 3 % | 0,0432 | 0,0695 | 0,0519 | 23,82 % |
| **1,5 % (entregue)** | **0,0210** | **0,0381** | **0,0323** | **2,82 %** |

`p99 = 0,4299` e `máximo = 0,5114` são iguais nos três: são os pixels que não estão sob a tinta
(fundo e vegetação), e servem de controle de que a máscara está certa.

`COR_DESCONHECIDA` passou de `Color(0.10, 0.11, 0.13)` para `Color(0.015, 0.0165, 0.0195)`. A casa
desconhecida continua não virando preto absoluto: o que sobra é a aresta clara do hexágono, que é o
ponto mais claro do terreno e por isso a última coisa a apagar (medido em 0,14 de luz em sRGB), e o
tom do bioma fica como dica fraca. O preço está nas fragilidades abaixo.

### O segundo defeito: a saia curta (a saia morreu nesta rodada)

A saia da tinta começava no tampo da casa mais o relevo dela (`tile_top + relevo`) e descia sempre
`PROFUNDIDADE_DA_SAIA = 1.4`. Com a vizinha um nível abaixo (`PASSO_DE_NIVEL = 0.45`), ou dois, o fim
da saia parava acima do tampo da vizinha e a parede do degrau aparecia branca sob a casa coberta.
Medido nas 816 casas: a saia antiga ficava **0,5752 acima** da linha que precisava cobrir (o tampo da
vizinha mais baixa menos `MARGEM_DA_SAIA`), com 66 casas de serra no mapa.

A tentativa da segunda passada foi calcular a profundidade por casa
(`max(PROFUNDIDADE_DA_SAIA, origem.y - tampo_da_vizinha_mais_baixa + MARGEM_DA_SAIA)`), esticando a
instância só em Y em torno do anel de cima: **0 casas com fresta**, **59 de 816 casas esticadas**,
maior escala **1,772** e maior profundidade **2,4815**. Isso resolvia a fresta e cobrava um preço
pior: a tinta deixava de ser um plano, virava um prisma por casa, e um relevo que o jogador nunca viu
era desenhado em relevo pela própria saia.

Nesta rodada a saia foi **apagada**, junto com `profundidade_da_casa`, `fundo_da_casa` e
`transformacao_da_casa`. A casa desconhecida é hoje um hexágono plano, opaco, sem vértice nenhum
abaixo do plano, pousado em `tile_top + ALTURA_DA_TINTA` (`ALTURA_DA_TINTA = BISEL_ALTURA +
CUME_ALTO + SOBRA_DA_NEVE + DESLOCAMENTO_Y = 1,15`), com o plano avançado `AVANCO_DO_PLANO =
ALTURA_DA_TINTA / tan(52°) = 0,90` para o sul, porque a câmera olha de cima e do norte e um plano
levantado aparece deslocado para o norte. As duas provas de geometria que fecham isso medem a malha
do terreno, e não a fórmula: nenhum vértice do terreno fica acima do plano, e nenhum vértice da
tinta fica abaixo dele.

**Limite medido desta geometria:** o plano cobre o tampo da própria casa, e não a parede do degrau.
Entre duas casas desconhecidas vizinhas de alturas diferentes, a parede da mais alta continua à
vista. Medido em `capturas/nevoa.png` e `capturas/nevoa-geral.png`, em recortes só de névoa, com
`build/medir_prova_pixel.gd`:

| recorte | pixels com tom de terreno | pixel mais claro |
|---|---|---|
| geral, canto noroeste 300x260 | 5,97 % | nível 161 de 255 |
| geral, faixa sul 420x260 | 2,18 % | nível 148 |
| serra, faixa sul 420x260 | 6,97 % | nível 150 |
| serra, canto nordeste 420x300 | 0,74 % | nível 138 |
| serra, miolo coberto sem degrau 200x150 | **0,00 %** | **nível 69** |

O teto da tinta é nível 90 (corpo de 38 a 42, anel até 90), então o miolo coberto sem degrau não
passa do próprio anel, e o que passa é sempre parede de degrau ou neve de serra, nunca terreno
chapado lido por baixo da tinta. Cobrir a parede exige esticar o hexágono por casa, que é o desenho
que esta rodada descartou; o número fica registrado como limite aceito, não como pendência escondida.

## Custo medido

Medido com `build/diag_terreno.gd` (semente 20261129, 34x24, 816 casas: 354 água, 149 planície, 116
campo, 82 floresta, 49 colina, 66 montanha). O "antes" é o mesmo script rodado numa árvore de trabalho
no commit `9553fb1`, com a mesma câmera.

| medida | antes | depois | delta |
|---|---|---|---|
| vértices do terreno | 37176 | 43836 | +6660 |
| triângulos do terreno | 12392 | 14612 | +2220 (+18%) |
| geração da malha | 107 a 123 ms | 142 ms | +20 a +35 ms |
| instâncias de vegetação | 0 | 590 | +590 |
| triângulos da vegetação | 0 | 13932 | +13932 |
| árvores / pedras | 0 / 0 | 409 / 181 | |
| montagem da vegetação | | 25 a 30 ms | |

Leitura do delta do terreno: os 2220 triângulos são inteiramente serra. São 33,6 triângulos por casa
de montanha (66 casas), o que fecha com 2 a 3 cumes de 15 triângulos mais o que cada casa já gastava
de tampo e parede. O mar e o degrau custaram zero triângulo, como as decisões 1 e 4 previam.

Custo em fragmento: a faixa da água é um `clamp`, duas misturas, um ruído e um seno, dentro do mesmo
`fragment` que já existia, sem amostra de textura extra. Fica na casa das 20 instruções que a decisão
1 autorizou.

## Provas

- Bateria completa (`cmd /c rodar_testes.cmd`): 19 suítes, **3572 provas**, `suites com falha: 0`.
- Autoteste de cena (`--autotest`): `provas_ok=514 falhas=0`, `AUTOTEST OK`, incluindo a prova de
  quadro que compara o terreno com textura e o mesmo terreno chapado.
- `tools/teste_textura.gd` ganhou 10 provas de vegetação: nós `"Arvores"`/`"Pedras"` no nível do
  cenário com material único, divisão de instâncias entre os nós, ocupação por tipo de casa,
  pouso exato em `tile_top`, raio dentro de `RAIO_DO_CENARIO`, teto por casa, orçamento de triângulos
  e determinismo na reconstrução. Total da suíte na frente 1: 81 provas.
- `tools/teste_textura.gd` ganhou 19 provas no lugar das 7 da saia, em `_conferir_nevoa` e
  `_conferir_nevoa_explorada`: a camada de cobertura monta uma MultiMesh com uma instância por casa
  sem visão, o plano pousa em `tile_top + ALTURA_DA_TINTA`, o avanço do plano é a cotangente da
  inclinação da câmera (conferida contra `scripts/camera_rig.gd`) e toda casa o aplica, nenhum vértice
  do terreno fica acima do plano (medido na malha, com 19/54 da tinta), nenhum vértice da tinta fica
  abaixo do plano, a malha mantém dezenove vértices e cinquenta e quatro índices, toda casa tem anel
  de contorno com miolo e borda, a cor do anel é a mais clara das duas, o tom por casa é o mesmo a
  cada chamada e fica em ±2 %, as casas não saem todas do mesmo tom, a tinta é opaca, chapada e
  `BLEND_MODE_MIX`; e a camada da memória monta uma segunda MultiMesh com material próprio, divide as
  casas com a cobertura, continua `BLEND_MODE_MUL` com alfa, pousa em `tile_top + relevo +
  DESLOCAMENTO_Y` e a `contar_por_tinta()` conta as duas. Total da suíte: **94 provas, 0 falhas**.

A prova de reversão da saia saiu junto com a saia. O código da segunda passada não serve mais como
controle negativo: ele chama `profundidade_da_casa`, `fundo_da_casa` e `transformacao_da_casa`, que
não existem mais em `scripts/nevoa3d.gd`, então a suíte falha por função ausente antes de medir
qualquer coisa. O controle negativo desta rodada é outro, e está no quadro: a captura sem névoa
(`build/limpa-serra-sem.png`, `build/limpa-geral-sem.png`), feita pela mesma ferramenta e no mesmo
enquadramento, é o termo de comparação das medições de tinta da seção anterior.

## Capturas em `build/`

Pares na mesma câmera, antes (commit `9553fb1`) e depois:

- `antes-floresta.png` / `final-floresta.png` e `final-floresta-sem.png` (casa 7,17, distância 9): a
  massa da copa e o mesmo enquadramento sem vegetação.
- `antes-serra.png` / `final-serra.png` (casa 13,13, distância 10): o tampo pálido e a serra de cumes.
- `antes-mar.png` / `final-mar.png` (casa 4,4, distância 15): o azul chapado e as faixas com marulho.
- `antes-geral.png` / `final-geral.png` (casa 17,12, distância 40): o mapa inteiro.

Névoa (segunda passada), sempre com a névoa ligada:

- `fase18-geral.png` (captura do autor, casa 17,12, distância 40, com HUD) e `nevoa-depois-geral.png`
  no mesmo enquadramento: as cúpulas cinzas e o mesmo mapa depois.
- `nevoa-antes-geral.png` / `nevoa-depois-geral.png` (casa 17,12, distância 40): par do código antigo
  contra o entregue, mesma câmera.
- `nevoa-antes-serra.png` / `nevoa-depois-serra.png` (casa 12,3, distância 15): fechamento numa serra
  coberta, com a cúpula e a faixa branca da base no antes.
- `nevoa-depois-serra2.png` (casa 27,13, distância 15): segunda serra coberta.
- `nevoa-depois-geral-poke.png` e `nevoa-depois-serra-poke.png`: a tinta desconhecida pintada de preto
  puro, que é a máscara usada nas medições de luz acima.
- `ab-tinta-10.png`, `ab-tinta-03.png` e `ab-tinta-015.png` (casa 12,3, distância 15): o ensaio de
  fator da tabela, mesma câmera, sem vegetação, só o valor da tinta mudando.
- `z-fog-antes.png` / `z-fog-depois.png` (recorte 2x da casa 17,12) e `z-serra-antes.png` /
  `z-serra-depois.png` (recorte 2x da casa 12,3): os pares ampliados que mostram a cúpula e a faixa
  branca sumindo.

Névoa chapada (esta rodada), casa 12,3 distância 15 e casa 17,12 distância 40:

- `limpa-serra2.png` e `limpa-geral2.png`: os dois quadros entregues, sem HUD e sem menu, gerados por
  `build/captura_limpa.gd` (que instancia `scripts/main.gd`, esconde o HUD, chama
  `_perparar_nevoa_para_captura()`, centraliza na casa e salva o quadro). São exatamente os arquivos
  copiados para `capturas/nevoa.png` e `capturas/nevoa-geral.png`.
- `limpa-serra-sem.png` e `limpa-geral-sem.png`: o mesmo enquadramento com `--sem-textura` desligando a
  névoa, que é o termo de comparação de `build/medir_prova_pixel.gd` (coluna "identicos ao quadro sem
  nevoa" e o tom de terreno).
- `build/medir_prova_pixel.gd` imprime, por recorte: pixels, pixel mais claro com posição e RGB, mais
  escuro, faixas de nível (corpo 39 a 42, anel 43 a 60, anel 61 a 90) e quantos pixels têm tom de
  terreno, quantos passam de 90 e quantos são idênticos ao quadro sem névoa.

## O que a integração precisa fazer

`scripts/main.gd` precisa chamar o módulo em `_povoar_cenario()`, depois de criar o `HexGrid`:

```gdscript
var vegetacao = preload("res://scripts/vegetacao3d.gd").new()
vegetacao.construir(cenario_raiz, grade, modelos.material_unico(), Callable(self, "_casa_mostravel"), Callable(self, "_casa_livre"))
```

E chamar `vegetacao.atualizar()` quando a névoa mudar (`_atualizar_nevoa()`), com a mesma assinatura
que o módulo calcula sozinho.

A névoa chapada também não pede nada novo à integração: `scripts/nevoa3d.gd` continua sendo
construído e atualizado como antes (`construir(pai, grade)` e `atualizar(grade, visivel, explorado)`).
O que mudou foi a API de dentro: `profundidade_da_casa`, `fundo_da_casa` e `transformacao_da_casa`
não existem mais, e quem precisar da altura do plano de cobertura usa `altura_da_casa(grade, p)`
(tampo da casa mais `ALTURA_DA_TINTA`) ou `origem_da_casa(grade, p)`, que já inclui o avanço para o
sul. Nada pode tratar `PROFUNDIDADE_DA_SAIA` como fundo: a saia não existe, e o plano não tem fundo.

Cuidados que a prova de cenário de `scripts/main.gd` impõe, e que o módulo já respeita:

- o nó `"Arvores"` só pode ter casas de floresta, e os outros nós só colina e montanha;
- todo `MultiMeshInstance3D` filho do cenário tem que usar `material_override` igual ao
  `modelos.material_unico()`;
- a instância fica em `tile_top` da casa, sem desvio maior que 0.02.

## Fragilidades

- **O alfa da cor do vértice agora é canal reservado**: ele carrega a faixa da água. Qualquer cor de
  vértice nova precisa sair com alfa 0.0, senão o fragmento entra no ramo do mar. Já aconteceu duas
  vezes nesta frente (neve ciano e moldura azul na costa) e as duas foram corrigidas forçando alfa.
- O `specular_disabled` do topo de `shaders/terreno.gdshader` é do shader do terreno e não foi
  tocado.
- `RAIO_DO_CENARIO` está no teto da faixa autorizada (0.66). Subir mais faz a copa invadir a casa
  vizinha e a prova de raio falha.
- A prova de quadro mede variação fina, então qualquer coisa que aumente a estrutura chapada do
  quadro (faixa de água, aresta de degrau, bisel de espuma) derruba a razão. Foi o que aconteceu
  nesta frente: a razão caiu de 1,66 para 1,20 e só voltou para 1,36 com o grão do terreno mais
  forte (`TEXTURA_CONTRASTE` 1.0 para 1.60, `TEXTURA_ESCALA` 1.6 para 1.9, `TEXTURA_FORCA` 0.85 para
  0.98). Quem for mexer em cor chapada do terreno precisa rodar `--autotest` de novo.
- O item 6 da pesquisa (tom por bioma, com floresta em 0.26 e água em 0.10) **não foi implementado**:
  ficou só a variação global `VARIACAO_TOM = 0.08`. Fica para uma segunda passada, junto com um
  `variacao_tom` por camada no shader.
- **O fator da tinta desconhecida é constante de gosto e agora está em 1,5 %.** `docs/estudio/28` foi
  atualizado nesta rodada e registra o mesmo número, então os dois textos concordam. Custo da escolha:
  com 1,5 % o tom do bioma sob a tinta quase não se lê mais; o que mantém a casa desconhecida legível
  é o anel de contorno do hexágono, que é mais claro que o corpo. A prova de luz que existia aqui
  (limite 0,02) saiu junto com a mistura multiplicada da cobertura: hoje a casa desconhecida é opaca,
  então não sobra relevo nenhum para a luz do cume atravessar, e quem quiser recuperar o tom do bioma
  tem que fazer isso pela cor do corpo ou do anel, não reintroduzindo transparência.
- **A camada de cobertura tem uma altura só e não tem fundo.** O plano pousa em
  `tile_top + ALTURA_DA_TINTA` (1,15) e avança `AVANCO_DO_PLANO` (0,90) para o sul; não existe
  transformação por casa, nem prisma, nem saia. Qualquer coisa que leia a caixa da camada, some
  `PROFUNDIDADE_DA_SAIA` como se fosse o fundo ou assuma um prisma de forma fixa está errada. Use
  `altura_da_casa` e `origem_da_casa`.
- **A tinta chapada deixa a parede do degrau à vista**: entre duas casas desconhecidas de alturas
  diferentes, a parede da mais alta aparece entre as tintas. Medido de 0,74 % a 6,97 % dos pixels com
  tom de terreno em recortes só de névoa, com pixel mais claro entre 138 e 161 de 255 (teto da tinta:
  90). É limite aceito desta geometria, e a alternativa (esticar o hexágono por casa) foi descartada
  por contrato. Num recorte sem degrau, medido 0,00 % e nível máximo 69.
- **A vegetação não é multiplicada pela tinta**: árvore e pedra estão em nós separados, desenhados
  sem a névoa por cima. O que impede árvore aparecer em casa desconhecida é só o `_casa_mostravel`
  que o `main.gd` passa para `vegetacao3d.construir`. Se a integração deixar de filtrar, a floresta
  acende no meio da névoa e nenhuma prova de névoa acusa, porque a prova olha só a malha da tinta.
- A folga de 0,06 entre o ápice e a tinta é fina por construção. A medição dá alcance máximo do cume
  em 0,6276 contra 0,8660 de apótema, ou seja 0,238 de sobra lateral; subir `RAIO_DO_CUME` de 0,48
  para perto de 0,74 come essa sobra e a prova "nenhum vértice acima da tinta" passa a falhar antes
  de o defeito aparecer na tela, que é o comportamento desejado.
