# Terreno: floresta como massa, serra, degrau e mar

Entrega da frente de terreno, sobre as decisões de `docs/estudio/31-terreno-referencias.md`.
Quatro frentes, na ordem de impacto que o autor pediu: árvore, montanha, mar e custo medido.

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

- Bateria completa (`cmd /c rodar_testes.cmd`): 19 suítes, 3565 provas, `suites com falha: 0`.
- Autoteste de cena (`--autotest`): `provas_ok=507 falhas=0`, `AUTOTEST OK`, incluindo a prova de
  quadro que compara o terreno com textura e o mesmo terreno chapado.
- `tools/teste_textura.gd` ganhou 10 provas de vegetação: nós `"Arvores"`/`"Pedras"` no nível do
  cenário com material único, divisão de instâncias entre os nós, ocupação por tipo de casa,
  pouso exato em `tile_top`, raio dentro de `RAIO_DO_CENARIO`, teto por casa, orçamento de triângulos
  e determinismo na reconstrução. Total da suíte: 81 provas.

## Capturas em `build/`

Pares na mesma câmera, antes (commit `9553fb1`) e depois:

- `antes-floresta.png` / `final-floresta.png` e `final-floresta-sem.png` (casa 7,17, distância 9): a
  massa da copa e o mesmo enquadramento sem vegetação.
- `antes-serra.png` / `final-serra.png` (casa 13,13, distância 10): o tampo pálido e a serra de cumes.
- `antes-mar.png` / `final-mar.png` (casa 4,4, distância 15): o azul chapado e as faixas com marulho.
- `antes-geral.png` / `final-geral.png` (casa 17,12, distância 40): o mapa inteiro.

## O que a integração precisa fazer

`scripts/main.gd` precisa chamar o módulo em `_povoar_cenario()`, depois de criar o `HexGrid`:

```gdscript
var vegetacao = preload("res://scripts/vegetacao3d.gd").new()
vegetacao.construir(cenario_raiz, grade, modelos.material_unico(), Callable(self, "_casa_mostravel"), Callable(self, "_casa_livre"))
```

E chamar `vegetacao.atualizar()` quando a névoa mudar (`_atualizar_nevoa()`), com a mesma assinatura
que o módulo calcula sozinho.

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
