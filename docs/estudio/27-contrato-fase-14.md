# Contrato da fase 14: a silhueta autoral

Escrito em 02/12/2026, depois do fechamento da fase 13. A fase 13 entregou a cidade
no mapa em malha de código e deixou duas dívidas medidas: nenhum arquivo de modelo
entrou no jogo, e a unidade continuou sendo cápsula com material próprio. A fase 14
ataca as duas pela raiz, com peça autoral em vez de kit comprado.

A virada de método é esta: a geometria das peças passa a vir de texto versionado,
escrito em `ferramentas/forma/*.forma` e convertido para `.glb` pela ferramenta
`forma-3d`, enquanto a cor sai de regra de vértice medida na própria malha, com o
material único do estúdio. A peça entrega a silhueta; o jogo entrega a tinta, o
material e o assentamento no hexágono.

O contrato fixa o orçamento de triângulo, o envelope de projeto, a regra de cor, a
regra de material e as provas. Tudo com número medido em 02/12/2026 e com o nome real
da constante ou da função, para quem ler poder conferir no arquivo.

## 1. Escopo e dono de cada arquivo

| item | onde | dono |
|---|---|---|
| fonte declarativa das nove peças | `ferramentas/forma/*.forma` | arte |
| ferramenta, licença e manual da pasta | `ferramentas/forma/LEIA.md` | arte |
| malha convertida e importada | `assets/modelos/*.glb` | arte |
| módulo de vista de unidade e cenário | `scripts/modelos3d.gd` | lead |
| chamada da vista, cenário e escala | `scripts/main.gd` | lead |
| prova de peça, cor e envelope | `tools/teste_modelos.gd` | qa |
| contagem de suítes na bateria | `rodar_testes.cmd` | qa |
| relatório medido da autoria | `build/relatorio-forma.md` | arte |
| crédito da ferramenta | `CREDITOS.md` | docs |
| este contrato | `docs/estudio/27-contrato-fase-14.md` | docs |

Nenhum arquivo desta lista é escrito por dois donos. Este contrato é o único arquivo
que a rodada de documentação cria, e nenhum arquivo existente foi alterado por ela.

## 2. O problema que a fase resolve

### 2.1 A unidade era uma cápsula com a cor do dono

A fase 12 e a fase 13 cuidaram do terreno e da cidade. A unidade ficou para trás: era
uma primitiva do motor, com material próprio, e os vinte ids de `data/sim/unidades.json`
apareciam com a mesma forma. A 40 pixels de distância, arqueiro e cavaleiro eram a
mesma silhueta com cor diferente, então o mapa não dizia que exército estava ali.

### 2.2 O cenário era o terreno pelado

O mapa tinha terreno e cidade, e nada entre os dois. Uma casa de floresta era o mesmo
prisma de 30 triângulos de uma casa de planície, só mais alta: floresta, colina e
montanha se distinguiam pela cor e pela altura do prisma, e não pelo que estava em cima
delas. Em captura aérea, o mapa lia como tabuleiro vazio.

### 2.3 O kit comprado não resolvia, e a fase 13 já sabia

A fase 13 fechou com o Kenney Castle Kit 2.0 no repositório, CC0, com 64 peças e
11.606 triângulos, e sem nenhuma peça dele no mapa. O motivo está na seção 11.2 do
contrato anterior: peça de kit vem com paleta e material próprios, a bíblia de arte
proíbe modelo com material de terceiro dentro do jogo, e usar o kit exigiria um shader
de paleta que não existe. Em 04/12/2026 o dono recusou o kit: ele saiu do repositório
com a linha de crédito, e a fase 14 já não tem kit guardado para reconciliar.

A fase 14 escolhe o caminho que não depende desse shader: peça autoral, material do
estúdio, cor por regra. Custa mais trabalho de autoria e custa zero de licença.

## 3. O que entra

### 3.1 As nove peças

Sete peças de unidade e duas de cenário, todas em `assets/modelos/`, com a fonte em
`ferramentas/forma/` e uma linha por peça no relatório medido:

| peça | triângulos | altura | teto |
|---|---|---|---|
| guerreiro | 152 | 0,793 | 160 |
| lanceiro | 152 | 0,800 | 160 |
| arqueiro | 146 | 0,798 | 160 |
| civil | 142 | 0,766 | 160 |
| montado | 156 | 0,798 | 160 |
| cerco | 140 | 0,468 | 160 |
| barco | 148 | 0,612 | 160 |
| arvore | 50 | 0,448 | 60 |
| rocha | 36 | 0,200 | 60 |
| **soma** | **1.122** | | |

A altura é o `y` do zero até o topo, e a base já chega em zero: a conversão baixa a
peça, então nenhuma peça precisa saber onde o chão está.

### 3.2 Vinte ids de catálogo em sete arquétipos

O catálogo tem vinte unidades e a fase desenha sete formas. A tabela `ARQUETIPO` de
`scripts/modelos3d.gd` faz o de para, e id desconhecido devolve string vazia em vez de
estourar:

| arquétipo | ids cobertos | quantos |
|---|---|---|
| guerreiro | guerreiro, batedor, fundibulario, espadachim, piqueiro, hussardo | 6 |
| lanceiro | lanceiro | 1 |
| arqueiro | arqueiro, besteiro, mosqueteiro | 3 |
| civil | colono, trabalhador | 2 |
| montado | cavaleiro, cavalaria_leve | 2 |
| cerco | catapulta, bombarda, artilharia | 3 |
| barco | trirreme, galera, caravela | 3 |

Vinte ids em sete formas é a mesma ideia que a cidade usou: o catálogo cresce com
tecnologia e a malha não cresce junto. Diferença de era é estilo, e estilo não é
escopo desta fase.

### 3.3 O conversor: do `.forma` à malha pintada

O caminho tem dois lados, e o jogo só conhece o segundo.

Do lado da build, uma peça por vez, sempre com `--strict`:

```
npx -y forma-3d eval --strict --out assets/modelos/guerreiro.glb \
  --render build/guerreiro.png ferramentas/forma/guerreiro.forma
```

O `--render` grava um PNG de quatro vistas para julgar silhueta, e não é arte final.
O `.glb` e o `.glb.import` que o Godot gera são commitados junto com a fonte, então
quem clona e abre o projeto não precisa de Node.

Do lado do jogo, `_malha_do_glb` carrega `res://assets/modelos/<arquetipo>.glb`,
instancia a cena, percorre a árvore em largura atrás do primeiro `MeshInstance3D` com
`ArrayMesh`, libera o nó e devolve a malha solta. `_pintar` então faz quatro coisas por
triângulo:

1. recalcula a normal da face, somando as três normais de vértice, para a peça ficar
   faceted de propósito: o facetado é o que dá volume à estereotomia no mapa;
2. mede a altura relativa do centro da face dentro do `aabb` da peça, que é o que
   decide a faixa de time;
3. classifica a face por `normal.y` em tampo, lateral ou fundo, e aplica o fator;
4. baixa o vértice para a base em `y=0` antes de montar, então toda peça assenta no
   tampo do hexágono, mesmo que o autor tenha modelado centrada na origem.

O material que vem embutido no `.glb` é descartado no caminho: a vista usa
`material_override` com o material do estúdio. A peça entrega geometria, o jogo entrega
tudo o resto.

### 3.4 O cenário espalhado por MultiMesh

O cenário não é nó por peça. `main.gd` monta um `MultiMesh` para árvore e outro para
rocha, com a malha já pintada, e escreve a transformada de cada instância:

| regra | valor |
|---|---|
| árvore por casa de floresta | 2 |
| pedra por casa de colina | 1 |
| pedra por casa de montanha | 2 |
| raio de espalhamento dentro da casa | 0,52 |
| variação por instância | escala e giro |
| peças na cena do mapa padrão 34 por 24 | 338 |

Sem `MultiMesh`, 338 peças custariam 338 nós de desenho; com ele, custam dois, porque a
malha é a mesma por tipo e o que muda entre as peças é só a transformada da instância.
É a diferença entre desenhar a floresta e desenhar uma árvore trezentas vezes.

### 3.5 A API que a vista passa a ter

| função | o que devolve |
|---|---|
| `arquetipo_de(id)` | o arquétipo do id de catálogo, ou string vazia |
| `malha(arquetipo, cor_do_dono)` | malha pintada, em cache por arquétipo e cor |
| `triangulos(arquetipo)` | triângulos da malha, contados por `get_faces()` |
| `triangulos_do_id(id)` | o mesmo, partindo do id de catálogo |
| `altura(arquetipo)` | o `y` do `aabb` da malha pintada |
| `montar(pai, arquetipo, cor, escala)` | `MeshInstance3D` com o material único |
| `material_unico()` | o `StandardMaterial3D` das unidades, com a textura compartilhada |
| `tem_faixa_de_time(arquetipo)` | falso para `arvore` e `rocha` |

A malha é cacheada por `arquetipo|cor_do_dono`, então trocar de dono gera malha nova e
a mesma unidade do mesmo dono reaproveita a malha. Peça ausente não derruba a cena: a
vista devolve `ArrayMesh` vazio e imprime uma linha de aviso, porque sumir calado é
pior que faltar uma peça.

## 4. As regras de arte, com número

### 4.1 Teto de triângulo por peça

| medida | valor | onde |
|---|---|---|
| teto por unidade | 800 | `TETO_POR_UNIDADE` |
| teto por peça de cenário | 60 | `TETO_CENARIO` |
| maior unidade medida | 776 | legiao, 97% do teto |
| maior peça de cenário medida | 56 | fazenda e serraria, 93% do teto |
| soma das 23 peças de unidade | 4.012 | medido em 09/12/2026 |
| soma das 5 peças de cenário | 252 | medido em 09/12/2026 |
| textura das unidades | 256 por 256, gerada em memória | `TEXTURA_LADO`, `TEXTURA_GRAO` |

O teto fica logo acima do medido de propósito: peça nova que estoure o teto falha na suíte antes
de entrar no mapa, e o número obriga revisão em vez de crescimento silencioso. O teto era 160
enquanto a peça vinha da `forma`; em 09/12/2026 o dono subiu para 800 depois que a legião feita no
Blender mediu 776 e provou que o 160 era limite da ferramenta, não orçamento de jogo (seção 27 de
[60-modelos-3d](60-modelos-3d.md)). As vinte e três peças juntas custam 4.012 triângulos, o mesmo
que 134 casas de terra de 30.

O `LEIA.md` da pasta promete 60 por árvore e 40 por pedra, e o módulo cobra 60 para
qualquer peça de cenário. A pedra medida é 36, então as duas réguas concordam na
prática, e a folga do módulo existe para a próxima peça de cenário não pedir mudança de
constante.

### 4.2 Envelope de projeto

O hexágono tem 0,87 de apótema, e a peça nunca encosta na fronteira dele. **Revisado em 07/12/2026:**
o envelope único de largura, profundidade e altura saiu do módulo. Uma faixa só deixava passar
montaria da altura de um soldado a pé e barco da largura de um homem, e é isso que a captura de
`--vila` mostrava. O portão agora é por classe de arquétipo, em `scripts/modelos3d.gd` (`CLASSE` :23,
`FAIXA_DE_ALTURA` :38, `ENVELOPE` :50):

| classe | arquétipos | altura | envelope (largura por profundidade) |
|---|---|---|---|
| combate | guerreiro, lanceiro, arqueiro | 0,75 a 0,82 | 0,31 por 0,63 |
| civil | civil | 0,72 a 0,80 | 0,31 por 0,63 |
| montado | montado | 0,85 a 0,95 | 0,32 por 0,72 |
| cercado | cerco | 0,42 a 0,55 | 0,32 por 0,63 |
| naval | barco | 0,70 a 0,80 | 0,40 por 0,56 |
| cenário | árvore, rocha | 0,15 a 0,50 | 0,45 por 0,40 |

O medido depois da mudança: montado 0,299 de largura por 0,708 de profundidade e 0,918 de altura;
barco 0,360 por 0,512 e 0,734; lanceiro 0,800 de altura; cerco 0,468. Tudo dentro da faixa da
própria classe, e a montaria agora passa o soldado a pé, que era o defeito.

A tabela antiga desta seção cobrava 0,31 de largura, 0,63 de profundidade e 0,40 a 0,85 de altura
para qualquer peça. Fica registrada como histórica: o `LEIA.md` de autoria continua pedindo 0,30 de
largura e 0,80 de altura para unidade, com a massa principal entre 0,22 e 0,26, porque é isso que a
peça de infantaria deve medir; montaria e casco são maiores por desenho, e a escala relativa entre
arquétipos é do jogo, como a cor (`ESCALA_POR_ARQUETIPO`: montado 1,15, barco 1,20).

A profundidade é o número mais solto, por motivo declarado: o montado é visto de perfil e mede 0,708
de profundidade contra 0,299 de largura, e a classe dele permite 0,72 justamente por isso.

### 4.3 Base em zero e assentamento no hexágono

Toda peça chega com a base em `y=0`, garantido pela conversão e não pela boa vontade do
autor. Na cena, a unidade é montada com escala 0,92 e base 0,02 acima do tampo do
hexágono, e a prova de cena compara a posição com `grid.tile_top(tile)`: peça que
flutua ou afunda falha na prova, não no olho de quem olha a captura.

### 4.4 A cor é regra, não tabela de arte

A malha chega do `.glb` sem cor de vértice. O módulo pinta por regra: uma tinta linear
por arquétipo, um fator por direção de face e, na unidade, uma faixa de time no alto.

| peça da regra | valor | constante |
|---|---|---|
| faixa de tinta por arquétipo | 0,03 a 0,13 em linear | `TINTA` |
| fator de tampo | 1,45 | `FATOR_DE_TOPO` |
| fator de lateral | 1,0 | `FATOR_DE_LATERAL` |
| fator de fundo | 0,42 | `FATOR_DE_FUNDO` |
| corte de normal para tampo | acima de 0,7 | `_cor_da_face` |
| corte de normal para fundo | abaixo de 0,5 negativo | `_cor_da_face` |
| altura relativa da faixa de time | acima de 0,86 | `FAIXA_DE_TIME` |
| peso da faixa sobre a tinta | 0,9 | `PESO_DE_TIME` |
| cor do dono na faixa | multiplicada por 0,50 | `ESCALA_DE_TIME` |

A calibração é a parte que custou medida: a cor de vértice é usada como albedo linear,
sem conversão de sRGB, e a luz da cena é sol 1,25 com ambiente 0,42 vindo do céu. Com
albedo 0,24 a peça renderiza no mesmo branco das muralhas da cidade, então a tinta
desceu para a faixa escura de 0,03 a 0,13. Acima de 0,2 estoura, abaixo de 0,02 vira
silhueta preta.

O tampo claro contra lateral média e fundo escuro é o que separa volume no facetado. A
faixa de time entra acima de 86% da altura, com a cor do dono escurecida para 0,50,
porque `CORES_DONO` já é escura e a faixa no brilho cheio virava brinquedo em cima de um
soldado apagado.

> Em 10/12/2026 (rodada 74) o corte subiu de 0,58 para 0,86 a pedido do dono, que cobrou a peça
> inteira verde em vez de soldado de brinquedo: com 0,58 a cor do dono pintava 59,3% dos triângulos
> do colono e 52,0% do guerreiro, e o rosto sumia. Medido nos `.glb` com 0,86: colono 138 de 832
> triângulos (16,6%), guerreiro 118 de 1024 (11,5%), batedor 118 de 828 (14,3%), espadachim 90 de
> 1032 (8,7%) e arqueiro longo 135 de 792 (17,0%). O registro completo está em
> [60-modelos-3d](60-modelos-3d.md), na nota de 10/12/2026.

### 4.5 Um material só para a cena inteira

`modelos.material_unico()` devolve o mesmo objeto de `construcao.material_unico()`. É um
`StandardMaterial3D` com `vertex_color_use_as_albedo`, compartilhado por cidade, unidade
e cenário, e a prova confere a identidade do objeto, não só a aparência.

> Em 09/12/2026 o material das unidades deixou de ser o mesmo da cidade: ganhou grão gerado em
> memória, projetado em triplanar, e a cidade ficou com o material chapado de `construcao.gd`. O
> registro acima é o contrato da fase 14; o estado de hoje está em [60-modelos-3d](60-modelos-3d.md),
> seção 28.

Isso é a regra 6 da bíblia de arte cumprida por construção: nenhum modelo entra com
material próprio, porque o material que veio no `.glb` é descartado e o `material_override`
cobre a peça inteira. A consequência aceita é que a peça não pode ter duas superfícies
com acabamentos diferentes, e nenhuma das nove peças tem.

## 5. Fora de escopo, de propósito

- **Animação e esqueleto.** As nove peças são malha estática. Marcha, ataque e morte
  exigem esqueleto, peso de vértice e clipe, que é outra rodada.
- **Estilo por era.** Pedra, ferro e aço por era pedem variação de silhueta por
  arquétipo, e a fase entrega uma forma por arquétipo, não uma por era.
- **Cavalo separado do cavaleiro.** O montado é uma peça só. Separar permite cavaleiro
  apeado, e é item próprio.
- **Arma e escudo com troca visível.** A arma faz parte da malha, não é prop acoplado.
- **Shader de paleta de kit.** Saiu desta lista em 04/12/2026 junto com o kit, que foi
  recusado e removido do repositório: sem peça de kit, não há paleta para reconciliar.
- **Água do mapa.** A placa listrada continua placa listrada nesta fase.
- **Colisão de peça de cenário.** Árvore e pedra são decoração, não bloqueiam nada.
- **Variação de bioma.** Só floresta, colina e montanha recebem peça. Pântano, deserto
  e tundra ficam sem prop.
- **LOD por distância.** Cidade e cenário são desenhados inteiros, e a 338 peças
  distância nenhuma troca de malha.
- **Ícone 2D da unidade no painel.** O painel segue com texto e número.
- **Sombra própria por peça.** A sombra é a do `DirectionalLight3D` da cena, sem
  sombra projetada por peça separada.

## 6. Provas e custo

### 6.1 Suíte nova: `tools/teste_modelos.gd`, 65 provas medidas

A suíte segue o formato das outras dezessete. O número é medido, não previsto, então
este contrato não divide as 65 por grupo: o que ele fixa é a cobertura exigida.

- **Peça e orçamento.** As nove peças existem, carregam malha com face e ficam dentro do
  teto do arquétipo; `triangulos()` bate com o medido do `.glb`; `altura()` fica dentro
  do envelope.
- **Catálogo.** Os vinte ids resolvem para sete arquétipos, id desconhecido devolve
  vazio, e todo id de `data/sim/unidades.json` tem arquétipo.
- **Cenário.** Árvore e rocha não recebem faixa de time, e a contagem por casa segue a
  regra de 2, 1 e 2.
- **Cor.** A tinta de cada arquétipo está na faixa de 0,03 a 0,13, o tampo é mais claro
  que a lateral, o fundo é o mais escuro, e a faixa de time só aparece acima de 58%.
- **Material.** `material_unico()` é um objeto só para as 23 unidades, com a textura gerada
  uma vez; a cidade usa o material de `construcao.gd`.
- **Robustez.** Arquétipo vazio e peça ausente não derrubam a montagem.

### 6.2 A bateria depois da fase

| Medida | Antes | Depois |
|---|---|---|
| suítes headless | 17 | 18 |
| provas headless | 2.451 medidas | 2.516 por conta |
| provas de cena no `--autotest` | 224 | 256 |
| provas do validador | 25, sem aviso | 25, sem aviso |

As 2.516 são conta, não medida: 2.451 do fechamento da fase 13 mais as 65 da suíte
nova. As 256 de cena são medidas. A suíte nova entra no laço de `rodar_testes.cmd` como
`modelos`, e o validador não muda porque a fase não mexe em `data/sim/`.

### 6.3 O custo de triângulo, com a conta

| item | conta | triângulos |
|---|---|---|
| uma unidade | 140 a 156 por peça | até 156 |
| as nove peças | soma medida | 1.122 |
| 338 peças de cenário, piso | 338 x 36 | 12.168 |
| 338 peças de cenário, teto | 338 x 50 | 16.900 |
| terreno do mapa, faixa da fase 13 | 15.984 a 16.644 | 15.984 a 16.644 |

O cenário espalhado custa entre 12.168 e 16.900 triângulos, ou seja, algo entre 0,7 e
1,1 vez o terreno do mapa inteiro. A faixa é larga porque o relatório registra as 338
peças e não registra a divisão por tipo, e sem essa divisão o custo exato não existe.
No teto, encher o mapa de prop custa o mesmo que desenhar o terreno.

O custo de desenho não acompanha o de triângulo: são dois nós para as 338 peças de
cenário e um nó por unidade, com malha compartilhada por arquétipo e cor.

### 6.4 O custo de quadro, que não foi medido

O `--bench` de 02/12/2026 mede o quadro de abertura, que começa sem cidade, como a
seção 11.3 do contrato anterior registrou. Nenhuma medida desta fase roda com cidade
cheia mais as 338 peças de cenário, então o custo de quadro da cena completa é
desconhecido, e é a primeira dívida da seção 9.

O portão proposto é o mesmo da fase 13, 236 quadros por segundo, e a meta é 426, que é
90% dos 473 medidos. Enquanto a medida não existir, o portão está aberto e a fase não
pode afirmar que a cena cabe no orçamento de quadro.

### 6.5 O que prova nenhuma prova

Verde na bateria não prova silhueta. Quem decide se o arqueiro lê como arqueiro a 40
pixels é o `--render` de quatro vistas e a captura do mapa, olhados por gente. A suíte
prova orçamento, envelope, cor e material; ela não prova leitura, e a fase não fecha só
com ela.

## 7. Comandos para reproduzir

```
rodar_testes.cmd
```

Roda as dezoito suítes headless e imprime o total de falhas.

```
%GODOT% --headless --path . --script res://tools/teste_modelos.gd --quit
```

Roda só a suíte de peça, cor, envelope e material.

```
%GODOT% --path . --autotest
```

Roda as provas de cena, 256 no total, incluindo o assentamento no tampo do hexágono.

```
%GODOT% --path . --bench
```

Mede o quadro de abertura. Serve de piso, e não substitui a medida com cidade cheia.

```
cd ferramentas/forma
npx -y forma-3d eval --strict --out ../../assets/modelos/<peca>.glb <peca>.forma
```

Gera uma peça. Acrescente `--render ../../build/<peca>.png` para o PNG de quatro
vistas. Exige Node 20 ou mais novo e rede na primeira execução do `npx`; o jogo nunca
chama a ferramenta.

## 8. Medido em 2 de dezembro de 2026

| Medida | Valor |
|---|---|
| peças autorais | 9, sendo 7 de unidade e 2 de cenário |
| triângulos somados nas nove peças | 1.122 |
| maior unidade | 156 de 160 |
| maior peça de cenário | 50 de 60 |
| largura máxima de unidade | 0,294 de 0,31 |
| profundidade máxima de unidade | 0,616 de 0,63 |
| altura de unidade | 0,468 a 0,800 |
| peças de cenário na cena padrão | 338 |
| nós de desenho do cenário | 2 |
| suíte de modelos | 65 provas |
| suítes headless | 18 |
| provas de cena no `--autotest` | 256 |
| material de cena | 2, o da cidade chapado e o das unidades com textura |
| tinta por arquétipo | 0,03 a 0,13 em linear |

A soma de 1.122 é medida peça por peça, no mesmo caminho que a vista usa: importa o `.glb`
e pinta face por face. Houve uma divergência de oito triângulos no arqueiro, 146 contra
154, e a causa era o cache de importação do Godot guardando a exportação anterior: depois
de `--import` o jogo mede o mesmo que o arquivo, 146 e 1.122, e o relatório do `forma`
estava certo desde o começo.

## 9. O que continua ruim

### 9.1 A água do mapa é uma placa listrada e chapada

A casa de água é uma placa de borda listrada, sem onda, sem reflexo e sem transparência.
Agora que existe barco com casco e vela, a água é o pior material do mapa: o barco pousa
numa chapa. Água de verdade pede shader, e é rodada própria.

### 9.2 A cidade e as peças novas não têm a mesma linguagem de forma

A cidade é feita dos `.glb` autorais de `assets/modelos/construcao/`, pintados pela regra de vértice
da seção 4. O kit CC0 que ficava
em `assets/kits/kenney-castelo/` saiu do repositório em 04/12/2026, então não há mais
paleta de kit para reconciliar: o que resta é a diferença de linguagem entre cidade e
unidade, porque o prédio é bloco com telhado e o soldado é silhueta facetada.

### 9.3 O custo de quadro com cidade cheia não foi medido

É a dívida declarada na seção 6.4. A fase tem custo de triângulo medido peça por peça e
custo de quadro desconhecido para a cena completa. Quem abrir o jogo hoje vê a cena
rodar; ninguém mediu quanto ela custa.

### 9.4 O relevo por tile deixa a silhueta da serra reta demais

Cada casa de montanha é um prisma independente, com o pico no centro dela. A serra lê
como escada de prismas alinhados, e a peça de pedra espalhada em cima não corrige a
silhueta do conjunto, porque cada peça é local. Serra contínua pede malha costurada
entre casas, que é outra rodada.

### 9.5 Peça de cenário não tem colisão nem bioma além de três tipos

Árvore e pedra são decoração: não bloqueiam passagem, não dão recurso e não mudam de
regra por bioma. Pântano, deserto e tundra ficam com o chão pelado. Enquanto isso, a
floresta é o único bioma que parece floresta.

### 9.6 A cor é calibrada para uma luz, e a luz pode mudar

A faixa de tinta de 0,03 a 0,13 foi medida contra sol 1,25 e ambiente 0,42. Mudar a luz
da cena, ou acrescentar um segundo sol, muda a leitura de todas as nove peças de uma
vez, porque a cor de vértice é albedo linear e não há correção automática. A calibração
está amarrada à cena de hoje, e a constante não diz isso de forma óbvia.

## 10. Estado da fase em 2 de dezembro de 2026

A fase está em fechamento: as nove peças estão convertidas e medidas, o módulo pinta e
assenta, o cenário roda em dois `MultiMesh`, a suíte de modelos mede 65 provas e a cena
passou de 224 para 256. Falta a medida de quadro com cidade cheia mais cenário. A
reconciliação de paleta com o kit Kenney saiu da lista em 04/12/2026, quando o kit foi
recusado e removido do repositório.
