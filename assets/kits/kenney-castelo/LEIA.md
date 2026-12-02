# Kit de construção Kenney Castle Kit 2.0

Pasta de trabalho das peças de construção do jogo. Tudo aqui é CC0, medido e importado pelo Godot 4.7.2.

- Origem: https://kenney.nl/assets/castle-kit
- Autor: Kenney (www.kenney.nl)
- Versão: 2.0, criada em 27/03/2024
- Licença: Creative Commons Zero 1.0, escrita na página oficial e repetida em `LICENSE-kenney.txt`, que veio dentro do pacote original
- Pacote original: `castle-kit.zip`, 2.232.589 bytes, SHA-256 `921F3F73927BB23106CAE34BC21D5AB4B033A9FC120475E96F714A406E3169DF`
- Crédito obrigatório no jogo: linha na tabela de `CREDITOS.md`, na raiz do projeto

## O que está nesta pasta

64 peças em `.glb`, a textura de paleta em `Textures/colormap.png`, os dois PNG de paleta que o importador extraiu das peças decimadas, e o arquivo de licença original. O `.glb` é o formato de intercâmbio de cena do glTF, que o Godot importa sem conversor externo.

Cada peça é um módulo de 1 unidade de largura, feito para empilhar e encaixar na grade. O kit não traz casa pronta: traz base, corpo, telhado, porta, muralha e bandeira separados, e o edifício é a composição.

Ficaram fora do repositório, por não terem uso no jogo:

- 10 peças `siege-*` (aríete, catapulta, trabuco, torre de cerco, balista, com as versões demolida). O combate do jogo é abstrato por casa de hexágono e não tem cerco modelado, e essas peças passam do teto de triângulo: de 618 a 1598 triângulos cada uma.
- `ground.glb` e `ground-hills.glb`. O terreno é procedural e mora em `scripts/hex_grid.gd`; um plano de chão do kit só duplicaria a superfície.

## Escala

Uma unidade do kit é uma unidade do Godot, e o raio do hexágono do jogo vale 1,0 (`R` em `scripts/hex_grid.gd`). Com isso:

- O hexágono tem 2,0 de largura de vértice a vértice e 1,73 de diâmetro do círculo inscrito, então o módulo de 1,00 de largura cabe dentro da casa com folga.
- Uma torre de três peças (base, corpo e telhado) tem cerca de 3,3 de altura, mais de três vezes o raio do hexágono. Para edifício de cidade, a sugestão é escala de 0,6 a 0,75 no nó da cena; muralha e maravilha podem ficar em 1,0.

## Orçamento de triângulo

O teto vem de `docs/estudio/02-arte.md`: edifício de cidade de 200 a 600 triângulos, prop de terreno de 50 a 200. Peça componente pode ficar abaixo de 50, porque ela não aparece sozinha na cena: ela é parte de um edifício montado. O que tem de caber na faixa é o modelo final.

Medição: sonda headless que carrega a cena e soma `get_faces().size() / 3` de cada superfície de cada `MeshInstance3D` (`build/sonda_kits.gd`).

Total da pasta: 64 arquivos, 11.606 triângulos, uma superfície por arquivo. Peça menor 16 triângulos, peça maior 556.

### Torre quadrada

| Peça | Triângulos | Largura x altura x profundidade |
|---|---|---|
| `tower-square-base` | 28 | 1,00 x 1,01 x 1,00 |
| `tower-square-base-color` | 68 | 1,00 x 1,01 x 1,00 |
| `tower-square-base-border` | 20 | 1,00 x 0,45 x 1,00 |
| `tower-square-mid` | 76 | 0,93 x 1,01 x 0,93 |
| `tower-square-mid-color` | 52 | 0,93 x 0,20 x 0,93 |
| `tower-square-mid-door` | 344 | 0,93 x 1,01 x 0,93 |
| `tower-square-mid-open` | 240 | 0,93 x 1,01 x 0,93 |
| `tower-square-mid-open-simple` | 176 | 0,93 x 0,88 x 0,93 |
| `tower-square-mid-windows` | 364 | 0,93 x 1,01 x 0,93 |
| `tower-square-arch` | 308 | 0,93 x 1,01 x 0,93 |
| `tower-square` | 176 | 1,00 x 1,31 x 1,00 |
| `tower-square-top` | 148 | 1,00 x 0,30 x 1,00 |
| `tower-square-top-color` | 156 | 1,00 x 0,38 x 1,00 |
| `tower-square-roof` | 144 | 1,00 x 2,01 x 1,00 |
| `tower-square-top-roof` | 116 | 1,00 x 1,00 x 1,00 |
| `tower-square-top-roof-high` | 116 | 1,00 x 1,35 x 1,00 |
| `tower-square-top-roof-high-windows` | 258 | 1,00 x 1,08 x 1,00 |
| `tower-square-top-roof-rounded` | 116 | 1,00 x 0,95 x 1,00 |

### Torre grande e torre hexagonal

| Peça | Triângulos | Largura x altura x profundidade |
|---|---|---|
| `tower-base` | 332 | 1,00 x 1,31 x 1,00 |
| `tower-top` | 320 | 1,00 x 0,13 x 1,00 |
| `tower-slant-roof` | 534 | 1,17 x 2,14 x 1,14 |
| `tower-hexagon-base` | 68 | 0,90 x 1,31 x 0,78 |
| `tower-hexagon-mid` | 404 | 0,95 x 0,46 x 0,82 |
| `tower-hexagon-roof` | 68 | 0,98 x 0,83 x 0,85 |
| `tower-hexagon-roof-secondary` | 114 | 0,98 x 0,75 x 0,85 |
| `tower-hexagon-top` | 168 | 0,86 x 0,13 x 0,75 |
| `tower-hexagon-top-wood` | 164 | 0,86 x 0,46 x 0,75 |

### Muralha, portão e escada

| Peça | Triângulos | Largura x altura x profundidade |
|---|---|---|
| `wall` | 178 | 1,00 x 1,31 x 1,00 |
| `wall-half` | 126 | 1,00 x 1,31 x 1,00 |
| `wall-half-modular` | 80 | 0,60 x 1,31 x 1,00 |
| `wall-to-narrow` | 214 | 1,00 x 1,31 x 1,00 |
| `wall-pillar` | 186 | 1,00 x 1,31 x 1,00 |
| `wall-stud` | 16 | 0,27 x 1,11 x 0,17 |
| `wall-corner` | 168 | 1,00 x 1,31 x 1,00 |
| `wall-corner-half` | 144 | 1,00 x 1,31 x 1,00 |
| `wall-corner-slant` | 140 | 1,00 x 1,31 x 1,00 |
| `wall-corner-half-tower` | 556 | 1,50 x 1,44 x 1,50 |
| `wall-doorway` | 500 | 0,50 x 1,31 x 1,00 |
| `wall-narrow` | 126 | 0,50 x 1,31 x 1,00 |
| `wall-narrow-corner` | 96 | 0,50 x 1,31 x 0,50 |
| `wall-narrow-gate` | 192 | 0,63 x 1,31 x 1,00 |
| `wall-narrow-stairs` | 262 | 0,96 x 1,31 x 1,00 |
| `wall-narrow-stairs-rail` | 430 | 1,00 x 1,45 x 1,03 |
| `wall-narrow-wood` | 266 | 1,00 x 1,31 x 1,00 |
| `wall-narrow-wood-fence` | 326 | 1,05 x 1,45 x 1,00 |
| `gate` | 146 | 0,15 x 0,91 x 0,66 |
| `metal-gate` | 190 | 0,07 x 0,73 x 0,70 |
| `door` | 188 | 0,15 x 0,61 x 0,36 |
| `stairs-stone` | 104 | 0,23 x 0,67 x 0,82 |
| `stairs-stone-square` | 100 | 0,23 x 0,67 x 0,82 |

### Ponte, bandeira e prop

| Peça | Triângulos | Largura x altura x profundidade |
|---|---|---|
| `bridge-straight` | 192 | 0,93 x 1,18 x 0,93 |
| `bridge-straight-pillar` | 156 | 0,93 x 1,18 x 0,93 |
| `bridge-draw` | 40 | 1,00 x 0,10 x 0,83 |
| `flag` | 144 | 0,11 x 0,87 x 0,43 |
| `flag-wide` | 256 | 0,11 x 0,87 x 0,55 |
| `flag-pennant` | 118 | 0,11 x 0,87 x 0,57 |
| `flag-banner-long` | 68 | 0,04 x 2,17 x 0,63 |
| `flag-banner-short` | 68 | 0,04 x 0,78 x 0,63 |
| `tree-large` | 196 | 0,89 x 1,85 x 0,89 |
| `tree-small` | 164 | 0,74 x 1,35 x 0,72 |
| `tree-trunk` | 38 | 0,40 x 0,38 x 0,34 |
| `tree-log` | 64 | 0,25 x 0,28 x 1,00 |
| `rocks-large` | 150 | 1,20 x 0,50 x 1,35 |
| `rocks-small` | 140 | 1,03 x 0,50 x 1,11 |

## Composição que cabe no teto

Somas conferidas com os números acima. Toda composição da tabela fica entre 200 e 600 triângulos.

| Edifício | Peças | Triângulos |
|---|---|---|
| Torre de janelas | `tower-square-base` + `tower-square-mid-windows` + `tower-square-top-roof` | 508 |
| Torre de guarnição | `tower-square-base` + `tower-square-mid-door` + `tower-square-top-roof-high` | 488 |
| Templo hexagonal | `tower-hexagon-base` + `tower-hexagon-mid` + `tower-hexagon-roof` | 540 |
| Mercado | `tower-square-base-border` + `tower-square-mid-open` + `tower-square-top-roof` + `flag` | 520 |
| Torre alta pontuda | `tower-square-mid-color` + `tower-slant-roof` | 586 |
| Praça de entrada | `wall-doorway` | 500 |
| Canto de muralha com torre | `wall-corner-half-tower` | 556 |
| Muralha reta | `wall` + `wall-pillar` | 364 |
| Muralha com passagem estreita | `wall-to-narrow` + `wall-narrow-gate` | 406 |
| Ponte | `bridge-straight` + `bridge-straight-pillar` | 348 |
| Árvore grande | `tree-large` | 196 |
| Pedra grande | `rocks-large` | 150 |

Duas combinações óbvias passam do teto e devem ser evitadas ou trocadas por peça mais leve:

- `tower-base` + `tower-top` = 652, sete por cento acima do teto.
- `wall-doorway` + `gate` = 646, seis por cento acima. A folha `gate` já vem junto do `wall-narrow-gate` (192), que é a opção barata.

## Decimação

Só duas peças passavam do teto da própria faixa, e as duas foram decimadas com `@gltf-transform/cli` 4.5.1, comando `simplify`, que usa a biblioteca meshoptimizer. Antes do `simplify` a malha passou por `weld`, que junta vértice duplicado.

| Peça | Antes | Depois | Faixa | Redução |
|---|---|---|---|---|
| `wall-corner-half-tower` | 632 | 556 | edifício, 600 | 12,0 por cento |
| `tree-large` | 229 | 196 | prop, 200 | 14,4 por cento |

Não houve perda de silhueta: a caixa envolvente de cada peça decimada ficou idêntica antes e depois (`wall-corner-half-tower` 1,50 x 1,44 x 1,50; `tree-large` 0,89 x 1,85 x 0,89), e as duas continuam com material e textura.

Comando usado, com as duas peças partindo da pasta do kit:

```
npx @gltf-transform/cli@4 weld peca.glb peca.weld.glb
npx @gltf-transform/cli@4 simplify peca.weld.glb peca.glb --ratio 0.88 --error 0.02
```

A proporção (`--ratio`) foi de 0,88 para `wall-corner-half-tower` e de 0,80 para `tree-large`, e o erro máximo (`--error`) foi de 0,02 do raio da malha nas duas.

## Regra de material

As peças entram com o material e a paleta do kit, que existem para conferir a peça no editor. Nenhum edifício do jogo usa esse material: a cena aplica o shader do estúdio por cima, como manda `docs/estudio/02-arte.md`, que também proíbe modelo com material próprio no jogo.

A paleta é uma única imagem de 512 x 512, `Textures/colormap.png`, apontada por 62 das 64 peças. As duas peças decimadas, `tree-large` e `wall-corner-half-tower`, saíram do `gltf-transform` com a paleta embutida dentro do `.glb`, e o importador do Godot extrai essa imagem para `tree-large_colormap.png` e `wall-corner-half-tower_colormap.png` na primeira importação. Esses dois arquivos fazem parte do kit: apagar quebra a cena importada das duas peças. A cena depende deles, então eles ficam versionados junto.

## Como medir de novo

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://build/sonda_kits.gd -- res://assets/kits/kenney-castelo
```

A sonda e os scripts de decimação ficam em `build/`, que é pasta de trabalho fora do controle de versão.
