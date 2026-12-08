# 60 - Modelos 3D: auditoria e escala das nove peças

Escrito em 07/12/2026 sobre o commit `dcdb3c6`. A frente era "modelos 3D das unidades
melhores" e o pedido tinha uma ordem dura: medir primeiro, mexer só no que a medida
provasse, e sem modelar arte nova. Este documento é o resultado dessa ordem: o que as nove
peças medem hoje, o que estava fora de proporção entre elas, o que foi corrigido em código e
o que continua esperando um modelador.

A peça continua sendo a mesma de `ferramentas/forma/*.forma`, convertida para
`assets/modelos/*.glb` pelo `forma-3d`. Nenhum `.glb` foi reescrito nesta frente, e nenhum
`.forma` foi tocado: a correção é de conversão, em `scripts/modelos3d.gd`, e a medida virou
prova em `tools/teste_modelos.gd`.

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

| o que | medido nas nove peças | prova |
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
| barco | naval | 0,300/0,426/0,612 | 0,537/0,333/0,771 | 1,26 |
| arvore | cenário | 0,340/0,294/0,448 | igual | 1,00 |
| rocha | cenário | 0,271/0,286/0,200 | igual | 1,00 |

O que as razões passaram a valer, e o que a suíte cobra:

| razão | antes | depois | prova |
|---|---|---|---|
| montaria sobre o soldado a pé mais alto | 0,9975 | 1,147 | pelo menos 1,10 |
| barco sobre o soldado mais largo | 1,020 | 1,827 | pelo menos 1,15 |
| caixa do barco sobre a maior caixa de infante | 0,955 | 1,683 | pelo menos 1,50 |
| soldados a pé entre si | 0,793 a 0,800 | igual | dentro de 5% |
| civil sobre o soldado mais alto | 0,958 | igual | entre 0,90 e 1,00 |
| cerco sobre o soldado mais alto | 0,585 | igual | entre 0,50 e 0,75 |

Somando as nove peças, o custo não mudou: 1.122 triângulos e 3.366 vértices, os mesmos
números da fase 14. A escala não cria geometria, só multiplica posição.

### 4.2 Faixa e envelope por classe

| classe | peças | altura exigida | medido | envelope larg/prof | medido |
|---|---|---|---|---|---|
| combate | guerreiro, lanceiro, arqueiro | 0,75 a 0,82 | 0,793 a 0,800 | 0,31/0,63 | 0,294/0,349 |
| civil | civil | 0,72 a 0,80 | 0,766 | 0,31/0,63 | 0,294/0,265 |
| montado | montado | 0,85 a 0,95 | 0,918 | 0,74/0,32 | 0,708/0,299 |
| cercado | cerco | 0,42 a 0,55 | 0,468 | 0,42/0,34 | 0,381/0,296 |
| naval | barco | 0,70 a 0,80 | 0,771 | 0,56/0,36 | 0,537/0,333 |
| cenário | arvore, rocha | 0,15 a 0,50 | 0,448 e 0,200 | 0,45/0,40 | 0,340/0,294 |

A folga do envelope existe porque o hexágono tem 0,867 de apótema: o montado de 0,708 de largura
ocupa 0,354 para cada lado, 41% do apótema, e o barco de 0,537 ocupa 0,268, 31%. Nenhuma peça
encosta na fronteira do tile.

Na cena a unidade é montada com escala 1,28 (`ESCALA_DA_UNIDADE` em `main.gd`), então a altura
de jogo fica: montado 1,175 no mundo, barco 0,987, soldado 1,015, cerco 0,599. A barra de vida
é posicionada em `altura() * 1,28 + 0,10`, portanto continua acima da peça mais alta sem
constante nova.

## 5. O que ficou provado

`tools/teste_modelos.gd` passou de 65 para 85 provas em 07/12/2026, e para 88 em 08/12/2026 com
a leitura de lado. O `TOTAL_ESPERADO` é contrato: se uma prova abortar antes de contar, o total
denuncia.

| seção | provas | o que cobra |
|---|---|---|
| catálogo e cobertura | 9 | 26 ids da base, 8 exclusivas, os 34 ids de `ARQUETIPO` com GLB, todo arquétipo nos sete com peça, id desconhecido devolve vazio |
| carga, cor e teto | 5 | uma superfície, cor de vértice, triângulo dentro do teto do papel |
| cor por normal | 4 | tampo mais claro que lateral, fundo escuro, faixa de time |
| cache e material | 6 | cache por arquétipo e cor, material único, sem material embutido |
| cor do dono | 5 | time A e B mudam a faixa e não o corpo |
| peça ausente | 4 | GLB que falta degrada sem estourar |
| cenário | 5 | árvore e rocha no MultiMesh, sem faixa de time |
| arquivo | 4 | md5 distintos, base do GLB em 0, um nó de desenho com o mesmo nome, malha pintada sem material |
| classe | 4 | todo arquétipo tem classe, unidades usam as cinco classes, cenário tem a sua, toda classe tem faixa e envelope |
| escala | 7 | montaria, barco, soldados entre si, civil, cerco e a dívida aérea declarada |
| envelope | 32 | por classe: largura, profundidade, faixa de altura e base em 0 nas sete unidades, base, tile e faixa de altura nas duas de cenário |
| leitura de lado | 3 | montaria 2,0x, cerco 1,2x e navio 1,5x de largura sobre profundidade, para a peça não chegar de proa na tela |
| **total** | **88** | |

A tabela medida sai no começo do log, de propósito: qualquer número deste documento tem
comando que o reproduz.

```
peca      arquivo x/y/z          jogo x/y/z             base   tri  vert  sup classe
guerreiro 0.294/0.793/0.219      0.294/0.793/0.219     0.0000  152  456   1   combate
lanceiro  0.294/0.800/0.235      0.294/0.800/0.235     0.0000  152  456   1   combate
arqueiro  0.294/0.798/0.349      0.294/0.798/0.349     0.0000  146  438   1   combate
civil     0.294/0.766/0.265      0.294/0.766/0.265     0.0000  142  426   1   civil
montado   0.616/0.798/0.260      0.708/0.918/0.299     0.0000  156  468   1   montado
cerco     0.381/0.468/0.296      0.381/0.468/0.296     0.0000  140  420   1   cercado
barco     0.426/0.612/0.264      0.537/0.771/0.333     0.0000  148  444   1   naval
arvore    0.340/0.448/0.294      0.340/0.448/0.294     0.0000   50  150   1   cenario
rocha     0.271/0.200/0.286      0.271/0.200/0.286     0.0000   36  108   1   cenario
```

Final do log, na execução verde:

```
provas: 88 | falhas: 0
TESTE DAS PEÇAS OK
```

## 6. O que continua esperando modelador

A escala resolveu proporção entre peças existentes, não cobertura de catálogo. Sete famílias
de unidade continuam desenhando uma forma que não é a delas, e isso não se conserta em
conversão:

| id ou família | desenha hoje | o que precisaria |
|---|---|---|
| jato, helicoptero, drone_de_combate | arqueiro a pé | peça aérea, com sombra no chão e leitura de altitude |
| blindado | montado | casco de veículo, sem pernas |
| mecha | cerco | silhueta alta e articulada, não catapulta |
| mosqueteiro, fuzileiro, legiao, guarda_imperial | arqueiro, guerreiro | arma de fogo e formação, se a era pedir estilo |
| elefante_de_guerra, carro_de_guerra | montado | montaria grande e carro de duas rodas |
| catapulta, bombarda, artilharia | o mesmo cerco | três silhuetas de máquina, uma por era |
| nau, trirreme, galera, caravela | o mesmo barco | casco por era, remo e vela |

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
4.2, teto de 160 triângulos por unidade, sem textura e sem material, e o comando de
conversão com `--strict`.

Em 08/12/2026 o dono liberou a autoria de peça para esta frente, e as três peças compridas
foram reescritas (seção 8). As sete famílias de cobertura continuam pendentes: o que mudou foi a
leitura das três peças que já existiam, e não uma silhueta nova por era.

Quem for modelar precisa também saber que a escala de jogo multiplica a peça: uma montaria
nova com 0,80 de altura no arquivo vira 0,92 no jogo, e a prova de classe falha se ela sair
da faixa de 0,85 a 0,95. O mesmo vale para o barco em 1,26. Se arte preferir a peça maior no
arquivo e o fator menor no jogo, é decisão de arte, e a prova continua sendo o portão.

## 7. Riscos e dívidas registradas

- O `docs/estudio/02-arte.md` ainda traz a tabela da fase 14 com montado em 0,80 de altura e
  barco em 0,61, e o `docs/estudio/27-contrato-fase-14.md` ainda fala do envelope único de
  0,31, 0,63 e 0,40 a 0,85. Os dois estão fora do escopo desta frente e ficam desatualizados
  nesses números. Este documento é a medida vigente.
- `docs/estudio/05-backlog.md` e `docs/estudio/07-testes.md` citam "teste_modelos ... 65"
  provas. O número agora é 88.
- A escala está na conversão, então o `.glb` continua no tamanho do autor. Quem olhar o
  arquivo no visualizador vê o barco de 0,426 de largura, não o de 0,537 do jogo.
- O `LEIA.md` passou a pedir a peça comprida deitada no eixo x, com o comprimento até 0,74, e
  o barco convertido fica com 0,537. A peça cabe no hexágono e no envelope de 0,56 da classe
  naval, mas o manual de autoria continua valendo para o arquivo: é a conversão que amplia.
- A suíte carrega GLB por `ResourceLoader`, então depende do cache de importação em
  `.godot`. Clone novo sem `--import` antes da suíte falha por recurso ausente, e não por
  peça errada. A bateria já roda `--import` primeiro; a suíte sozinha não.
- A dívida aérea está declarada em prova: se alguém mapear jato, helicóptero ou drone para
  outro arquétipo sem peça aérea nova, a prova de escala falha de propósito.
- O giro foi feito na fonte `.forma` e vale para as três peças compridas. Peça nova de outra
  família (elefante, carro de guerra) nasce na mesma convenção: comprida em x.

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
soma das nove peças continua em 1.122.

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
python ferramentas/godot_travado.py --log log.txt -- <godot> --headless --path . --script res://tools/teste_modelos.gd --quit-after 900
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

A silhueta das sete famílias sem peça própria (seção 6) continua a mesma: jato, helicóptero e
drone desenham o arqueiro, blindado desenha o montado, mecha desenha o cerco, elefante e carro
de guerra desenham o montado, e as quatro famílias de navio desenham o mesmo casco. O giro
deixou as três peças existentes legíveis; não criou peça nova, ornamento, estado de dano nem
animação.
