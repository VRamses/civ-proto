# Terreno: floresta como massa, serra, degrau e mar

Entrega da frente de terreno, sobre as decisões de `docs/estudio/31-terreno-referencias.md`.
Quatro frentes, na ordem de impacto que o autor pediu: árvore, montanha, mar e custo medido.
A integração veio depois e trouxe a névoa sobre o terreno novo: a segunda passada entregou uma chapa
por cima do terreno, reprovada na conferência visual, e a terceira passada pintou a névoa na própria
superfície do terreno, no fragmento do hexágono, sem plano nenhum.

## O que mudou

### 1. Floresta como massa (`scripts/vegetacao3d.gd`, novo)

> Registro da versão de então. A mata de hoje mora em `scripts/arvores.gd`, com peças do `forma`,
> de nove a dezesseis árvores por casa de floresta e raio de 0,66; ver a seção 23 de
> [60-modelos-3d](60-modelos-3d.md). Os números abaixo são os daquela entrega.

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
- O marulho chegava ao quadro com uns 2 % de variação, porque a amplitude já sai reduzida a um terço
  dentro de `padrao_do_bioma` e o fragmento reduzia de novo (fator `0.34`): o mar lia como cor
  chapada mesmo com a textura ligada.
- A primeira resposta a isso, em 03/12/2026, foi subir aquele fator para `0.95`. Estava errado e foi
  desfeito: aquele peso multiplica a **soma** do bioma, que já traz a mancha do tamanho do hexágono,
  então a mancha larga foi de ±5 % para ±14 % do brilho e o azul virou nuvem. Medido no mesmo quadro
  (`build/_ab_agua.gd`, casa 20,12 a distância 24, névoa desligada), 36,4 % dos pixels de água
  mudaram mais de 2 níveis e 16,1 % mais de 6, com salto máximo de 25 níveis, enquanto o detalhe de
  pixel vizinho quase não subiu: 0,70 para 0,80 de 255. Ou seja: mudou o borrão, não a superfície.
- O que ficou: a mancha larga voltou ao peso de sempre (`0.34`) e a superfície entrou como
  componente própria, três vezes mais curta (`textura_escala * 7.8` em vez de `* 2.6`, com deriva
  lenta própria), somada dentro da mesma conta. No mesmo par de quadros, o detalhe de pixel vizinho
  na água vai de 0,70 para 1,65 de 255 (2,3 vezes), com o brilho médio do mar em 88,2 e 89,1 e a
  dispersão entre blocos de 8x8 praticamente igual (16,9 para 15,5): ganhou marca fina sem ganhar
  mancha. A crista da onda fica em `0.30` (era `0.20` no HEAD) e continua estreita, uma faixa que
  acompanha a frente e não uma mancha; é ela que mantém a linha de onda visível de longe.
- A imagem de antes e depois, no mesmo enquadramento e trocando só o shader em memória, está em
  `capturas/agua-marulho.png`. Os quadros saem de `build/_ab_agua.gd` (shader do HEAD em
  `build/_terreno_034.gdshader` contra o da árvore, mesma câmera e névoa desligada) e os números saem
  de `build/medir_detalhe.ps1` (brilho médio, diferença média entre pixel e vizinho da direita dentro
  da máscara de água, dispersão entre blocos de 8x8; em PowerShell com LockBits, porque o mesmo laço
  em GDScript levava minutos por quadro).

## Terceira passada: a névoa é a superfície do terreno

A segunda passada entregou uma chapa por cima do terreno e ela foi reprovada na conferência visual:
entre duas casas cobertas sobrava uma teia de lascas de terreno iluminado, verde, bege, ciano e
branco de neve, de 5 a 20 px, por todo o campo de névoa, e o quadro lia como mosaico com rejunte
brilhante. O que segue registra por que a chapa morreu e o que a substituiu.

### O que a chapa não conseguia fazer

Duas causas somadas, nenhuma delas de ajuste de constante:

- **o avanço é ortográfico e a câmera é perspectiva.** O plano subia `ALTURA_DA_TINTA` e avançava
  `AVANCO_DO_PLANO = ALTURA_DA_TINTA / tan(52°)` para o sul, para cair sobre a projeção da própria
  casa. A conta vale para projeção ortográfica; com fov 38 a 15 de distância, fora do centro do
  quadro o erro era de alguns por cento de casa, o bastante para o plano sair de cima do tampo em
  toda a moldura;
- **a parede do degrau fica acima da tinta baixa.** O plano cobria o tampo da própria casa e não a
  parede que desce até a vizinha, então entre duas casas desconhecidas de alturas diferentes a
  parede da mais alta continuava à vista.

Cobrir a parede pediria esticar o hexágono por casa, que o contrato proíbe. Medido nas capturas da
chapa, em recortes só de névoa: de 0,74 % a 6,97 % dos pixels com tom de terreno, com o pixel mais
claro entre nível 138 e 161 de 255, contra teto de 90 na tinta; num recorte sem degrau, 0,00 % e
nível 69. O ensaio de fator que fixou a tinta em 1,5 %, com `BLEND_MODE_MUL` sobre a chapa, mediu
2,82 % dos pixels acima de 0,06 de luz contra 89,03 % a 10 %, e essa decisão de cor sobreviveu à
troca de mecanismo: hoje o corpo da casa coberta usa exatamente os 1,5 %.

### A névoa pintada no fragmento

Nada de plano: a tinta é pintada dentro de `shaders/terreno.gdshader`, no fragmento do hexágono que
o jogador já vê. Não existe geometria nova, material novo nem nó novo, e não há como haver paralaxe
ou parede acima da tinta, porque não há duas superfícies: a parede do degrau é a superfície da casa
mais alta e recebe a tinta dela.

O estado de cada casa continua em `scripts/nevoa3d.gd`, mas agora numa imagem do tamanho do mapa em
`FORMAT_RG8`, dois bytes por casa: `R` com o estado (0 desconhecida, 128 explorada, 255 em visão) e
`G` com o tom. A casa do pixel chega ao fragmento pelo `UV`, que estava livre (o bioma viaja no
`UV2`), então `(casa + 0.5) / nevoa_tamanho` lê o byte exato da casa com filtro `nearest` e sem
repetição, em qualquer canto do mapa. Os números continuam saindo de `scripts/nevoa3d.gd` e chegando
ao shader como uniformes, e `_material_do_terreno()` é o ponto único que lê
`grid.land_mesh.material_override`, para `sem_nevoa` e `nevoa_ligada` não saírem de sincronia.

| item | valor | por quê |
|---|---|---|
| `RAIO_DA_CASA` | 1.0 | espelho de `HEX_GRID.R` para a conta da borda |
| `RAIO_DO_MIOLO` | 0.985 | onde o corpo chapado termina e o anel de contorno começa |
| `COR_DESCONHECIDA` | `Color(0.015, 0.0165, 0.0195)` | 1,5 % da luz, no corpo da casa coberta |
| `COR_DO_ANEL` | `Color(0.039, 0.0429, 0.0507)` | 2,6 vezes o corpo: é o contorno que faz o mosaico ler |
| `JITTER_MAXIMO` | 0.02 | variação de tom por casa, tirada de uma conta com as coordenadas e guardada no `G` |
| `COR_EXPLORADA` | `Color(0.62, 0.64, 0.68)` | memória multiplica o terreno por 62 % |

Casa desconhecida leva `ALBEDO = 0` e `EMISSION = tinta`: com albedo zero o sol não entra, porque o
motor multiplica o `DIFFUSE_LIGHT` pelo albedo no fim. Isso sozinho não achata o relevo: o ambiente do
céu não multiplica o albedo e o peso que cada face recebe vem da `NORMAL`, então o cume de uma serra
coberta continuava com 46 a 53 de nível dentro da tinta e o relevo aparecia como fantasma. A correção
foi achatar a `NORMAL` em "para cima" do mundo na casa coberta: o ambiente entra igual em toda a
superfície, o miolo fica em 46 a 47 com amplitude zero e a diferença de média entre casa de montanha e
casa plana vizinha cai para 1,0 nível. Custo: uma conta por fragmento, sem leitura de textura a mais.
Casa explorada e fora de visão leva `ALBEDO = cor * COR_EXPLORADA`, mantendo o relevo que o jogador já
conhece. Casa em visão não é tocada.

O anel só vai no tampo: a parede do degrau recebe o corpo da tinta, e não o anel, senão ela virava
uma cunha clara de 20 a 40 px entre duas casas cobertas, que é o rejunte brilhante da chapa. Quem
separa os dois é a normal do mundo no fragmento, sem dado novo na malha: o bisel do tampo sobe 0,03
em 0,12 de raio (`BISEL_ALTURA` e `BISEL_RAIO`), então ele é quase horizontal e cai no anel; a parede
é vertical e cai no corpo.

Medido nas duas capturas entregues, com `build/medir_prova_pixel.gd`, nos mesmos cinco recortes só
de névoa da rodada anterior:

| recorte | pixels com tom de terreno | pixels acima do nível 90 | pixel mais claro |
|---|---|---|---|
| geral, canto noroeste 300x260 | **0,00 %** | **0** | nível 76 |
| geral, faixa sul 420x260 | **0,00 %** | **0** | nível 76 |
| serra, faixa sul 420x260 | **0,00 %** | **0** | nível 76 |
| serra, canto nordeste 420x300 | **0,00 %** | **0** | nível 76 |
| serra, miolo coberto 200x150 | **0,00 %** | **0** | nível 76 |

O pixel mais claro de qualquer área coberta é o próprio anel, nível 76 de 255, contra teto de 90.
Varrendo cada quadro inteiro em recortes de 400x300, a captura da serra dá zero em todos os doze e a
captura geral só acusa tom de terreno onde estão a memória e a visão do jogador, que não são
cobertura. `build/captura_depurar_cor.gd` confirma a classificação num quadro só: corpo em verde,
anel em vermelho, e o que a máscara de tampo tirou do anel aparece sem tinta.

A captura sem névoa continua sendo o controle negativo, e agora é literal: `nevoa_ligada = 0` faz o
fragmento não entrar no bloco da névoa, sem escrever nada em `ALBEDO` nem em `EMISSION`. Os dois
quadros de controle saem na mesma rodada da captura, com o argumento `sem-nevoa` de
`build/captura_limpa.gd`, e estão em `build/limpa-serra3-sem.png` e `build/limpa-geral3-sem.png`.
A comparação byte a byte entre eles e os quadros com névoa foi feita na rodada anterior e é sensível
ao relógio do quadro (água e vegetação animam com `TIME`), então o que vale conferir nela é onde as
diferenças caem: nas áreas de água e de vegetação, nunca na tinta, que é uniforme por construção.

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

- Bateria completa (`cmd /c rodar_testes.cmd`): 19 suítes, **3588 provas**, `suites com falha: 0`.
- Autoteste de cena (`--autotest`): `provas_ok=540 falhas=0`, `AUTOTEST OK`, incluindo a prova de
  quadro que compara o terreno com textura e o mesmo terreno chapado.
- `tools/teste_textura.gd` ganhou 10 provas de vegetação: nós `"Arvores"`/`"Pedras"` no nível do
  cenário com material único, divisão de instâncias entre os nós, ocupação por tipo de casa,
  pouso exato em `tile_top`, raio dentro de `RAIO_DO_CENARIO`, teto por casa, orçamento de triângulos
  e determinismo na reconstrução. Total da suíte na frente 1: 81 provas.
- `tools/teste_textura.gd` ganhou 29 provas em `_conferir_nevoa` e `_conferir_nevoa_explorada`, no
  lugar das 19 da chapa: a imagem de estado tem o tamanho do mapa e `FORMAT_RG8`, o canal `G` é o
  tom, a cena não tem mais nó `Nevoa` nem `NevoaExplorada`, `nevoa_estado` é `ImageTexture`,
  `nevoa_tamanho` bate com a grade, as nove uniformes existem, nenhuma cor viaja com `source_color`
  (o `Color` do GDScript já é linear), o `Shader.code` declara `filter_nearest` e `repeat_disable`, a
  métrica da borda vale 1,0 na aresta e 0,985 no miolo, o anel é o corpo vezes `FATOR_DO_ANEL` e é a
  tinta mais clara, o tom por casa é determinístico, `desligar` zera `nevoa_ligada`, a tabela de
  `cor_do_estado` fecha, os bytes da imagem batem com `estado_da_casa` casa a casa,
  `contar_por_tinta()` soma o que está na imagem e `atualizar` é idempotente. A malha inteira também
  é conferida: todo vértice do terreno tem `UV` que arredonda para uma casa existente e cai a menos
  de `R` do `tile_to_world` dela, que é o que faz o fragmento ler o byte certo. Total da suíte:
  **104 provas, 0 falhas**.

O controle negativo desta rodada é a captura sem névoa (`build/limpa-serra3-sem.png` e
`build/limpa-geral3-sem.png`), feita pela mesma ferramenta e no mesmo enquadramento, com
`nevoa_ligada = 0`. A prova de reversão da chapa saiu junto com a chapa: o código da segunda passada
chama `profundidade_da_casa`, `fundo_da_casa` e `transformacao_da_casa`, que não existem mais em
`scripts/nevoa3d.gd`, então ele falha por função ausente antes de medir qualquer coisa.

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

Névoa pintada na superfície (esta rodada), casa 12,3 distância 15 e casa 17,12 distância 40:

- `limpa-serra4.png` e `limpa-geral4.png`: os dois quadros entregues, sem HUD e sem menu, gerados por
  `build/captura_limpa.gd` (que instancia `scripts/main.gd`, esconde o HUD, chama
  `_perparar_nevoa_para_captura()`, centraliza na casa e salva o quadro). São exatamente os arquivos
  copiados para `capturas/nevoa.png` e `capturas/nevoa-geral.png`.
- `limpa-serra3-sem.png` e `limpa-geral3-sem.png`: o mesmo enquadramento com o argumento `sem-nevoa`,
  que põe `sem_nevoa = true` e chama `_atualizar_nevoa(true)`, ou seja, `nevoa_ligada = 0` no
  material. É o termo de comparação de `build/medir_prova_pixel.gd` (coluna "identicos ao quadro sem
  nevoa" e o tom de terreno).
- `_ab-034.png` e `_ab-atual.png` (casa 20,12, distância 24, névoa desligada): o par da água entre o
  shader do HEAD e o da árvore, gerado por `build/_ab_agua.gd`, que troca o shader do material do
  terreno em memória entre um quadro e outro (o do HEAD fica em `build/_terreno_034.gdshader`). A
  comparação empilhada com rótulo, que é a de `capturas/agua-marulho.png`, é o arquivo
  `build/agua-fina-ab.png`.
- `limpa-serra3.png` e `limpa-geral3.png` e `limpa-serra2.png`/`limpa-geral2.png`: as tentativas da
  chapa, guardadas só como histórico da reprovação.
- `depurar-serra.png`: o quadro de `build/captura_depurar_cor.gd`, que pinta o corpo de verde, o anel
  de vermelho e deixa sem tinta o que a máscara de tampo tirou do anel, para conferir a classificação
  num quadro só.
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

A névoa pintada na superfície também não pede nada novo à integração: `scripts/nevoa3d.gd` é
construído com `construir(grade)`, atualizado com `atualizar(grade, visivel, explorado)` e ligado e
desligado pelo material do terreno com `ligar(material)` e `desligar(material)`. Como não existe mais
nó na cena, o módulo não recebe pai nenhum, e quem manda na pintura é o `ShaderMaterial` que o
`HexGrid` já pôs em `land_mesh.material_override`; em `scripts/main.gd` o acesso passa todo por
`_material_do_terreno()`, para `sem_nevoa` e `nevoa_ligada` não saírem de sincronia. Nada pode tratar
o material do terreno como material de terreno puro: com a névoa ligada ele carrega nove uniformes a
mais, e `altura_da_casa`, `origem_da_casa`, `profundidade_da_casa` e `PROFUNDIDADE_DA_SAIA` não
existem desde que a chapa saiu.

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
- **O fator da tinta desconhecida é constante de gosto e está em 1,5 %.** `docs/estudio/28` registra
  o mesmo número, então os dois textos concordam. Custo da escolha: com 1,5 % o tom do bioma sob a
  tinta não se lê mais, e o que mantém a casa desconhecida legível é o anel de contorno, 2,6 vezes o
  corpo. Não dá para recuperar o tom do bioma reintroduzindo transparência: a cobertura é chapada por
  decisão, e o corpo é `EMISSION` puro.
- **A cobertura é do material do terreno e vale para a malha inteira.** Não existe camada, prisma nem
  nó: quem pinta é o fragmento, guiado pela imagem de estado. Consequência: todo fragmento do terreno
  precisa de `UV` de casa válido (a prova de malha cobre isso) e o material do terreno não pode ser
  trocado sem passar por `_material_do_terreno()`, senão `sem_nevoa` e `nevoa_ligada` saem de
  sincronia e a névoa fica pintada com o jogo dizendo que está desligada.
- **A parede do degrau some porque leva a tinta da casa mais alta, não porque foi apagada.** Ela é
  superfície da casa alta, então recebe o corpo da tinta, e não o anel, pela máscara de normal. Quem
  mexer no bisel (`BISEL_ALTURA`, `BISEL_RAIO`) mexe na inclinação que a máscara usa: bisel muito
  íngreme deixa de cair no anel e o contorno do hexágono afina ou some, e bisel virado parede passa a
  pintar anel no lugar de corpo.
- **A tinta chapada depende de a imagem de estado estar alinhada com a malha.** O `UV` do vértice é
  arredondado em `tile_to_world`, e é isso que faz o fragmento ler o byte da casa certa; malha gerada
  por outro caminho cai no vizinho. A prova de malha da suíte confere casa a casa que o `UV`
  arredonda para uma casa existente e cai a menos de `R` do centro dela.
- **A vegetação não é multiplicada pela tinta**: árvore e pedra estão em nós separados, desenhados
  sem a névoa por cima. O que impede árvore aparecer em casa desconhecida é só o `_casa_mostravel`
  que o `main.gd` passa para `vegetacao3d.construir`. Se a integração deixar de filtrar, a floresta
  acende no meio da névoa e nenhuma prova de névoa acusa, porque a prova olha a imagem de estado e as
  uniformes, não o cenário.
- **A medição de vazamento é manual.** Quem mede pixel de quadro é `build/medir_prova_pixel.gd`, fora
  das dezenove suítes, que são headless e não leem cor final. O teto de 90, a contagem de pixels com
  tom de terreno e a comparação com o quadro sem névoa só existem porque alguém roda a ferramenta nas
  duas capturas; nenhuma prova automática acusa uma lasca de terreno iluminado voltando.
