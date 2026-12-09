# Peças em forma

Esta pasta guarda a fonte da arte 3D do jogo: texto `.forma`, um arquivo por peça. O `.glb`
correspondente fica em `assets/modelos/` e é o que o Godot importa.

## Por que o forma

O estúdio não tem artista de modelagem, e a regra é que o máximo possível seja código próprio. O
forma é um motor de modelagem por código: a peça é uma lista de primitivas e operações booleanas, o
que dá três coisas que o caminho de asset comprado não dava.

- A arte é texto versionado, revisável em diff e escrita por agente. Cada peça é autoral e não tem
  licença de terceiro a carregar.
- A malha sai fechada e manifold, com contagem de triângulo impressa na hora do build. O orçamento
  de `docs/estudio/02-arte.md` vira medida, não estimativa.
- O material é do jogo, não da peça. O `.glb` entrega só geometria; a cor vem de regra de vértice em
  `scripts/modelos3d.gd` com o mesmo material da cidade. Era o que o kit CC0 da Kenney não fazia: a
  peça do kit chega com material e paleta próprios, e usá-la exigiria shader de paleta. O kit foi
  medido em 02/12/2026, o dono o recusou e ele saiu do repositório em 04/12/2026, então a arte do
  jogo é só esta.

A ferramenta é MIT, versão `forma-3d` 0.4.1, roda em Node por `npx` e **não entra no executável**:
o jogo lê o `.glb` já gerado. O texto da licença está em `LICENSE-forma.txt`, e o crédito em
`CREDITOS.md`.

## Como gerar

Na raiz do repositório, uma peça por vez:

```
npx -y forma-3d@0.4.1 eval --strict --out assets/modelos/arqueiro.glb --render build/arqueiro.png ferramentas/forma/arqueiro.forma
```

**A versão vai presa**, e isso não é preciosismo: `npx -y forma-3d` sem o `@` pega a última publicada,
e a 0.4.6 triangula diferente da 0.4.1 em cinco peças desta pasta (o blindado de 136 para 142, o drone
de 152 para 160, o elefante de 152 para 168, o helicóptero de 156 para 170 e o mecha de 158 para 160).
Regerar com a versão solta troca a geometria de cinco peças do mapa sem erro nenhum aparecer, e o
`.glb` continua válido. Com a 0.4.1 presa, as 25 peças desta pasta reproduzem a contagem de triângulos
do `.glb` instalado. Quem tiver motivo para subir de versão regera uma peça, mede as duas e olha na
tela antes de aceitar as outras.

O `--render` é conferência, não arte final: sai um PNG de quatro vistas para julgar silhueta, em
`build/`, pasta gerada e fora do versionamento. A gramática inteira sai com `npx -y forma-3d@0.4.1 spec`.

Pré-requisito: Node 20 ou mais novo, com rede na primeira execução do `npx`. A máquina de
desenvolvimento tem Node 24.21.0 e npm 11.17.0.

O repositório **compila sem a ferramenta**: o `.glb` é commitado junto com a fonte, e o `.glb.import`
que o Godot gera também. Quem só clona e abre no Godot não precisa de Node. Quem muda uma peça roda
o comando acima e commita a fonte e o `.glb` no mesmo commit.

## Regras da peça

- Base em `z=0` e Z para cima. A conversão para Y para cima é da importação do glTF, e a vista baixa
  a peça para a base em `y=0` de qualquer forma.
- Unidade cabe em 0.30 de largura e 0.80 de altura, com a massa principal entre 0.22 e 0.26 de
  largura: a leitura no mapa vem do contraste entre massa grossa e detalhe fino.
- Peça comprida (montaria, cerco, barco, veleiro) deita no **eixo x**, com o comprimento até 0.74, e
  nunca no eixo y: a câmera do jogo olha do sul com giro zero, então peça comprida em y chega
  na tela de proa e perde a silhueta. A frente continua em -y. Depois de girar, fecha com
  `| align(x, center, 0)` para a peça ficar no centro do tile. Medido em 08/12/2026.
  O barco e o veleiro passam do 0.30 de largura da regra acima porque o eixo comprido é o deles
  (0.426 e 0.405), e quem cobra o limite é o envelope da classe `naval` em `scripts/modelos3d.gd`.
- Teto cobrado pela suíte: 800 triângulos por unidade e 60 por peça de cenário (árvore e pedra, a
  pedra medida em 36). O teto era 160 até 09/12/2026: quem desenha na `forma` continua mirando os
  160, porque a `forma` não tem `decimate` barato e a peça de 152 triângulos já lê bem de longe; os
  800 existem para a peça feita no Blender, que triangula sob medida (a legião medida em 776,
  seção 27 de `docs/estudio/60-modelos-3d.md`). A árvore do mapa é a exceção: as três silhuetas de
  `scripts/arvores.gd` são montadas em código e o teto delas é 220, cobrado por
  `tools/teste_arvores.gd`. Passou, simplifica
  segmento (`segs=6`) ou usa `| decimate(0.6)` antes de aceitar.
- Peça de unidade não usa `sphere` nem `torus`: a esfera nasce com 512 faces (96 com `segs=8`) e o
  toro de doze segmentos com 144, e a união `add` ainda parte as faces no encontro. Caixa, cone de
  seis segmentos e `revolve` de seis cabem no teto; foi assim que as cinco peças de infantaria antiga
  fecharam em 146, 132, 154, 128 e 154 triângulos, medidos em 08/12/2026 os quatro primeiros e em
  09/12/2026 a legião. Essas cinco saíram da `forma` no mesmo dia e hoje vêm do Blender, com 776
  triângulos; o texto delas está em `_aposentado/`, e o motivo também.
- Comentário no topo do arquivo dizendo o que a peça é e o custo em triângulos. A linha do custo
  começa com `Custo:` e traz o número que o `.glb` instalado mede: `ferramentas/checar_fontes.py`
  compara os dois e reprova quando divergem, então texto mexido sem regerar o `.glb` (ou `.glb`
  regerado sem atualizar o custo) não passa calado.
- Sem textura e sem `mat` com cor: o material é do jogo.

## A pasta `_aposentado`

Fonte que deixou de gerar a peça instalada sai da pasta viva e vai para `_aposentado/`, com o motivo
escrito. Fonte viva que ninguém tira é armadilha: o comando de geração continua aceitando o arquivo e
regrava o `.glb` por cima da peça nova, sem erro nenhum. Hoje há seis arquivos lá, os de infantaria
antiga, e `ferramentas/checar_fontes.py` reprova a volta de qualquer um deles para cá.

