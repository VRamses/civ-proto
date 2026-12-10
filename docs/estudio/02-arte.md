# Arte: decisão de estilo e bíblia v0.1

## A pergunta: cel shading cai bem?

Cai, mas **não do jeito clássico**. Cel shading com contorno preto em tudo, do tipo anime, briga com o nosso mapa por três motivos concretos:

1. O hexágono já tem aresta. Contorno preto em cada hexágono desenha a grade duas vezes e o mapa vira uma colcha de retalhos.
2. Contorno engole relevo. A leitura de altura depende de sombra e de gradiente; traço duro achata a montanha em adesivo.
3. Em zoom afastado o contorno vira ruído e serrilhado, e a grade já tem linha própria.

O alvo é outro: **cel shading suave, de duas a três bandas, sem contorno no terreno, com contorno fino só em unidade e edifício**. A luz continua fazendo volume, a cor fica chapada e limpa, e o modelo barato não denuncia o próprio polígono, que é exatamente o que você pediu: modelo simples, cenário e textura caprichados.

Vale registrar o que o Civ VI realmente faz, porque a memória engana: ele **não é cel shading**. É PBR estilizado, com proporção exagerada, paleta saturada, sombra suave, textura pintada à mão e quase nenhum contorno. O que dá a impressão de "desenho" é a silhueta e a cor, não a banda de luz. Ou seja, o seu instinto de "Civ VI, mas com modelo menos detalhado" leva naturalmente para o híbrido, não para o toon puro.

## As três opções

| Opção | Como fica | Custo de arte | Risco | Veredito |
|---|---|---|---|---|
| A. Realista estilizado (PBR) | Volume realista, textura pintada, sem banda | Alto: textura 1k a 2k por bioma, normal map, muito retrabalho | Alto: modelo simples fica feio ao lado de textura realista | Descartado |
| B. Toon puro com contorno | Chapado, traço preto em tudo, cara de anime | Baixo em textura, alto em consistência de traço | Alto no mapa: grade duplicada, relevo achatado | Descartado |
| **C. Cel shading suave, sem contorno no terreno** | 2 a 3 bandas de luz, cor chapada, contorno fino em unidade | Médio e previsível | Baixo | **Escolhido** |

## Decisão

Adotamos a opção C, com estas regras fixas:

- **Terreno:** shader com rampa de 3 bandas (sombra, meio-tom, luz), sem contorno, rugosidade alta, padrão procedural gerado no fragmento (sem arquivo de imagem e sem tiling) com variação por cor de vértice.
- **Água:** exceção consciente. Brilho especular, duas cores (raso e fundo) e espuma na costa. Água chapada demais parece plástico.
- **Unidade e edifício:** mesma rampa, mais contorno por casco invertido (inverted hull) de 1,5 px, mais rim light. É o que separa a peça do chão.
- **Sombra:** suave e direcional, uma só fonte de luz. Sem segunda luz colorida.
- **Nada de normal map na versão 1.** Detalhe vem de silhueta e de cor, não de mapa.

## Implementação no Godot

O caminho é um `ShaderMaterial` com `spatial`, uma textura de rampa de 3 pixels e a luz difusa quantizada:

```glsl
shader_type spatial;
uniform sampler2D ramp : hint_default_white, filter_nearest;
uniform sampler2D tex : hint_default_white, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);

void fragment() {
    vec3 base = texture(tex, UV).rgb * COLOR.rgb * tint;
    ALBEDO = base;
    ROUGHNESS = 0.85;
    SPECULAR = 0.1;
}

void light() {
    float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
    float banda = texture(ramp, vec2(ndl, 0.5)).r;
    DIFFUSE_LIGHT += banda * ATTENUATION * LIGHT_COLOR / PI;
}
```

O contorno é um segundo passe com `cull_front`, material `unshaded` preto e vértice deslocado na normal, aplicado só no `MultiMesh` de unidades. O custo é baixo e o ganho de leitura é grande.

### O que está de fato no jogo

O shader do terreno é `shaders/terreno.gdshader`. Ele não usa textura de rampa: as três bandas são decididas por comparação com dois limiares, e a cor vem do vértice já em espaço linear. Os valores que estão no arquivo hoje:

| Uniforme | Valor | Para que serve |
|---|---|---|
| `banda_baixa` | 0,30 | onde termina a sombra |
| `banda_alta` | 0,68 | onde começa a luz cheia |
| `forca_baixa`, `forca_media`, `forca_alta` | 0,50, 0,80, 0,96 | quanto cada banda recebe |
| `saturacao` | 0,78 | 1 é a cor original, 0 é cinza |
| `ganho_cor` | 1,0 | clareia sem estourar |

A saturação ficou abaixo de 1 porque a primeira versão com as cores originais do vértice ficou ácida demais na tela. Com 0,78 o verde de campo vira sálvia e a água continua legível como água. Para voltar ao visual anterior, basta subir `saturacao` para 1,0 no arquivo do shader.

### A textura do terreno é procedural, não imagem

A textura do terreno entrou na fase 12 e ela **não é imagem**. Não existe arquivo de textura de terreno no projeto: nada de atlas, nada de `Texture2DArray` (lista de texturas empilhadas para a placa de vídeo), nada de UV de repetição (o tiling, a repetição da mesma imagem pelo mapa). O padrão é calculado por conta no fragmento de `shaders/terreno.gdshader`, a partir da posição de mundo, da normal de mundo e de um par de números que cada vértice leva no UV2. O contrato da rodada está em [25-contrato-fase-12.md](25-contrato-fase-12.md).

**O UV2 não é coordenada de imagem.** O UV2 é o segundo conjunto de coordenadas que a malha carrega por vértice, e aqui ele guarda o par (camada do bioma, variação de tom do hexágono). O primeiro componente escolhe a família de padrão do bioma na função `padrao_do_bioma` do shader; o segundo entra como ajuste leve de tom do hexágono, multiplicando a cor por `1 + (variação - 0,5) * 0,20`. A variação não desloca o padrão, e é isso que evita corte de padrão na divisa entre duas casas vizinhas do mesmo bioma. As camadas estão em `scripts/hex_grid.gd`, const `CAMADAS`, na mesma ordem do shader:

| Camada | Bioma |
|---|---|
| 0 | água |
| 1 | planície |
| 2 | campo |
| 3 | floresta |
| 4 | colina |
| 5 | montanha |

Tipo desconhecido cai em planície (camada 1), que é o terreno neutro, em vez de virar buraco preto.

**Uma família de padrão por bioma**, cada uma com duas ou três ideias somadas:

| Bioma | Família de padrão |
|---|---|
| Água | marulho largo e lento mais mancha de fundo em escala de dezenas de hexágonos |
| Planície | capim fino e quase uniforme mais tufo escuro escasso |
| Campo | sulco de lavoura reto e fino, só em parte do campo, mais mancha leve |
| Floresta | copa clara com vão escuro entre as copas |
| Colina | terra com pedra escassa e separada |
| Montanha | crista de rocha com direção mais falha escura |

A regra que a revisão de 2 de dezembro fixou: **marca esparsa e com direção lê como terreno, marca
densa de dois tons lê como camuflagem**. Foi por isso que o sulco do campo e a crista da montanha
ganharam direção, e a planície passou a ter tufo escasso em vez de mancha por toda parte.

**Projeção triplanar e domínio contínuo.** O detalhe é aplicado em projeção triplanar, ou seja, projetado em três planos a partir da normal de mundo, na função `detalhe_triplanar`, com peso `pow(abs(normal), 4.0)`: o tampo do hexágono pesa no plano horizontal e a parede vertical pesa no plano que contém a altura, então o padrão não escorrega na lateral do morro. O domínio é contínuo no mapa inteiro, sem deslocamento por hexágono, para não aparecer emenda de coordenada entre duas casas vizinhas.

**A força cai com a distância.** Perto, `perto = clamp(1.0 - distancia/85.0, 0.0, 1.0)`; a força final é `forca = textura_forca * mix(textura_longe, 1.0, perto)`. Na distância 0 a textura entra inteira, a 42,5 o fator `perto` vale 0,5 e a 85 ou mais sobra só `textura_longe`, que é 0,30. Sem essa queda o mapa aberto vira chuvisco.

**Os dez uniformes**, com o valor que está no arquivo. O ajuste fino mora nas constantes equivalentes de `scripts/hex_grid.gd`, porque é de lá que o material da cena é escrito e a prova headless consegue ler o que de fato chegou ao shader:

| Uniforme | Valor | Constante em `scripts/hex_grid.gd` | Para que serve |
|---|---|---|---|
| `textura_forca` | 0,98 | `TEXTURA_FORCA` | quanto da textura entra no albedo; 0 devolve o visual chapado anterior |
| `textura_escala` | 1,9 | `TEXTURA_ESCALA` | tamanho do padrão no mundo |
| `textura_contraste` | 0,64 | `TEXTURA_CONTRASTE` | quanto o padrão pesa na cor |
| `textura_longe` | 0,30 | `TEXTURA_LONGE` | quanto da textura fica no fundo do mapa, longe da câmera |
| `ondulacao` | 0,16 | `ONDULACAO` | velocidade da ondulação da água: desloca o padrão com o tempo, e 0 congela a superfície |
| `relevo` | 0,00 | `RELEVO` | falso relevo aposentado em 08/12/2026: agora é atenuador do grão, e o material manda zero |
| `relevo_escala` | 4,2 | `RELEVO_ESCALA` | frequência do grão do falso relevo; sem uso no desenho de hoje, mantida pelo contrato |
| `variacao_tom` | 0,08 | `VARIACAO_TOM` | diferença de tom entre um hexágono e o vizinho |
| `mancha_regional` | 0,06 | `MANCHA_REGIONAL` | brilho em escala de província, uns 18 hexágonos de diâmetro |
| `exposicao` | 0,45 | `EXPOSICAO` | exposição da rampa de luz; 1,0 devolve o valor que deixava a planície em 69% |

O termo albedo é a cor base que o objeto devolve à luz, antes de a luz entrar na conta. O shader multiplica o albedo por `0,55 + detalhe * 0,90`, aplica saturação 0,78 (a mesma da fase anterior) e mantém as três bandas de luz.

**Bisel no tampo.** Cada casa de terra tem o miolo do tampo levantado em 0,10 sobre um anel de raio 0,70, então cada um dos seis lados do tampo ganha normal inclinada própria: a face que olha para o sol mede `dot(NORMAL, LIGHT)` 0,86 e a que olha contra mede 0,60, o que põe uma na banda alta e a outra na média. Sem o bisel todo tampo é horizontal, cai na mesma banda, e o mapa inteiro tem o mesmo valor de luz. A água não tem bisel, de propósito, para a superfície continuar sendo um plano. O miolo fica acima do anel, e não abaixo: na primeira conta ele ia para `h + peak + 0,02` com o anel em `h + 0,10`, então todo tampo de terra saía como prato com lábio levantado.

**Normal por face, não por média.** O `SurfaceTool` agrupa por padrão no grupo suave 0, e a normal sai da média das faces que dividem o vértice; o tampo e a parede do mesmo canto dividiam, e cada hexágono saía como bolha acolchoada. `_add_tile_geometry` chama `st.set_smooth_group(-1)` e a normal passa a ser por face. O preço é que o tampo inteiro recebe a mesma banda de luz, então o relevo do mapa não vem mais do vértice: vem do falso relevo do shader e, quando entrar, da altura por hex.

**Altura por hex.** A casa deixou de ser prisma de altura zero. O modelo do mapa dá a cada casa um nível de relevo de 0 a 4, o nível do bioma (planície 0, campo 1, floresta 1, colina 2, montanha 3) mais ou menos um degrau de um ruído lento, e a vista levanta o prisma para `0,10 + nível * 0,45`: a casa mais alta fica a 1,90 do mar. A água fica sempre em nível 0, para a superfície continuar um plano. O degrau vira parede de prisma com a cor do bioma escurecida em 0,10, então o relevo lê por valor e por linha de silhueta. A montanha ganha um pico sobre o nível dela, de 0,60 a 1,05, e o ápice sai até 0,24 do centro da casa, tirado do mesmo ruído: com o pico no meio geométrico vinte casas de serra leem como fileira de tendas, e com 0,85 a 1,55 de pico a serra ficava com 2,90 de altura e escondia a diferença entre o nível 3 e o nível 4. A altura é derivada de semente mais posição, não vai para o save, e a mesma semente devolve o mesmo mapa. A conta, as sementes medidas e o que continua ruim estão em `25-contrato-fase-12.md`, seção 8.

Com `textura_forca` em 0 o terreno volta a ser chapado, que é o visual anterior à fase 12. É assim que o par de captura é feito: o mesmo quadro com a textura ligada e desligada, no mesmo enquadramento. A captura de referência é `capturas/textura.png`.

**Por que procedural em vez de imagem:**

1. Não existe etapa de importação: nenhum arquivo para importar, nenhum mipmap (cópia reduzida da textura para usar ao longe) para gerar e nenhum tempo de carregamento de textura.
2. O padrão é contínuo no espaço do mundo, então não desliza quando a câmera se move.
3. O projeto cumpre a decisão de ter o máximo de código próprio, sem sprite nem textura de terceiro.

**O que foi medido** na prova de quadro, com o enquadramento de abertura e uma faixa de terreno sem HUD:

| Medida | Resultado |
|---|---|
| Pixels da faixa que mudam de cor acima de 0,008 | 43,2% |
| Diferença média de cor | 0,0114 |
| Variação fina (diferença média entre pixels vizinhos) com textura, contra o mesmo terreno chapado | 1,36 vezes |
| Bench com vsync desligado | 461 quadros por segundo sem textura e 473 com textura |

Os três primeiros números são de 08/12/2026, depois do rework da marca, e substituem os da captura
da fase 12 (62,7%, 0,0173 e 1,41 vezes), que eram de quando a marca grande e o falso relevo ainda
estavam no desenho. O limiar da prova é 1,3 e o autoteste mediu 1,3571.

O limiar de 0,008 está acima do ruído de dithering da tela, que é de 1/255. A diferença de 461 para 473 quadros por segundo fica dentro do ruído da medida e não é ganho de velocidade. O custo veio em duas parcelas: o bisel levou o tampo plano de 540 para 480 quadros por segundo com os doze triângulos a mais por casa de terra, e o relevo por hex levou de 480 para 461 porque o mapa passou de 24% para 56,6% de terra, e terra desenha 30 triângulos contra 6 da água. Os três números de quadro subiram na mesma captura porque mais casa de terra e mais parede de degrau entram na conta da variação fina.

Valor medido no render, a maior componente do pixel médio em sRGB, contra a faixa de 25% a 55% que este documento fixa:

| Bioma | Antes da revisão | Depois da revisão |
|---|---|---|
| planície | 69% | 44% |
| campo | 70% | 54% |
| floresta | 49% | 37% |
| colina | 59% | 49% |
| água | 53% | 34% |

A montanha não estava na tabela porque o mapa não gerava nenhuma casa de montanha antes da correção da forma do continente. Com o mapa novo ela entra com 52% de albedo, logo abaixo do campo, e é a casa de terra mais clara do quadro: rocha clara lê melhor que cinza neutro, que lia como gelo.

### O rework da textura do terreno em 08/12/2026

A textura continua procedural: não existe arquivo de imagem no projeto. O padrão mora em
`shaders/terreno.gdshader`, com os uniforms de controle, e as cores de bioma chegam de
`scripts/hex_grid.gd` pela cor de vértice da malha. Nesta rodada mudou o desenho da marca:

| Ajuste | Antes | Depois |
|---|---|---|
| Amplitude da marca grande | mais ou menos 45% | mais ou menos 27% |
| Grão fino por cima da marca | não existia | duas escalas, 3 a 5 px na câmera de abertura |
| `textura_contraste` | 1,60 | 0,64 |
| `textura_escala` | 1,6 | 1,9 |
| Marca do bioma | uma marca grande, de 100 px | marca por bioma, de 8 a 40 px, com direção própria |
| Falso relevo | o gradiente do grão virava luz | retirado |

O motivo declarado pelo autor: a marca anterior lia como camuflagem de pântano. A marca nova é
menor e entra dentro de cada talhão, com divisa reta de 1,5 px, em vez de atravessar a casa
vizinha. É a mesma ideia que a revisão de 2 de dezembro fixou, levada ao tamanho da marca: marca
densa lê como camuflagem, marca esparsa e com direção lê como terreno.

Cada bioma tem padrão próprio: veio de rocha na montanha, sulco curto na colina e folha miúda na
floresta. O falso relevo saiu junto: o gradiente do grão não vira mais luz, então a marca é só cor
e não finge volume.

**O defeito que a captura pegou: anel concêntrico.** Três padrões somavam ruído lento à fase de um
seno, e a curva de nível desse ruído virava anel em volta de cada nodo: no campo o passo do sulco
era sorteado (`18 + 10 * valor(p * 0,34)`, então a fase se integrava no ruído e o arco atravessava
três casas), na colina o risco somava `terra * 3,0` à fase e na montanha o estrato somava
`valor(p * 0,9) * 2,6`. A regra que ficou: **ruído lento nunca entra na fase de um seno, entra na
altura dele**. Hoje a fase é limpa nos três e a quebra vem da amplitude, que não desenha curva de
nível. O campo ficou com passo fixo de 22 dentro do talhão.

**A correção da prova.** A prova da cena em `scripts/main.gd` captura o enquadramento de abertura e
mede a razão entre a variação fina do terreno com textura e sem textura. O limiar é 1,3 e a razão
tinha caído para 1,1745 depois do rework, porque a marca grande perdeu amplitude e o falso relevo
saiu, e as duas coisas eram metade da variação medida. O que devolveu o número foi o grão fino: duas
escalas de ruído de valor por cima da marca, com amplitude de 0,36 e 0,20 multiplicada por
`nitidez`, sem seno e portanto sem anel. Medido em 08/12/2026 no autoteste, 3440x1440: pixels
diferentes 43,2%, diferença média 0,0114, variação fina **1,3571 vezes**, com a prova verde e 681
provas sem falha.

### O cume da montanha em 08/12/2026

A textura não conserta silhueta. A captura de 08/12/2026, no mapa aberto, mostrou a serra inteira
como um campo de capacetes iguais: cada casa de montanha desenhava um cone liso com a mesma altura
e a mesma coroa, então vinte casas vizinhas liam como vinte objetos repetidos, e não como uma
cordilheira. Três coisas mudaram em `scripts/hex_grid.gd`, todas na geometria:

| Ajuste | Antes | Depois |
|---|---|---|
| Altura do cume | só a tendência do ruído lento, que muda pouco de casa para casa | tendência lenta mais um sorteio por casa |
| Coroa do cume | face inteira na mesma altura e ombro estreito, 0,24 do raio | altura por vértice e ombro de 0,34 do raio |
| Pé do cume | círculo perfeito | cada vértice cai um pouco para dentro do círculo |

A altura era `CUME_BAIXO + (CUME_ALTO - CUME_BAIXO) * (0,25 + 0,75 * n1)`, com `n1` de ruído de
escala 2,0: como o passo entre casas é pequeno, casas vizinhas recebiam quase o mesmo número e a
serra ficava plana no topo. Agora a conta é `0,18 + 0,44 * n1 + 0,38 * sorteio`, com o sorteio saindo
de `abs(sin(c.x * 12,9898 + c.z * 78,233))`, e as três parcelas somam 1,0, então o cume continua
dentro de `CUME_BAIXO` e `CUME_ALTO`, que é o que a prova da serra confere.

A coroa era uma face só com a mesma altura nos dois cantos e largura fixa de 0,24 do raio. Com
ombro estreito o cume vira ponta de tenda. Agora a altura do ombro é do vértice
(`_onda_do_ombro`, de 0,80 a 1,16 da altura declarada) e a largura também (`_raio_do_ombro`, de 0,80
a 1,35 de `OMBRO_DO_CUME`, que subiu para 0,34): a coroa sai serrilhada e o cume lê como pedra. Altura
por vértice também fecha uma fresta que existia antes, porque a face vizinha começava no mesmo ponto
com outra altura.

O pé ganhou a mesma ideia em `_raio_do_lado`, de 0,87 a 1,00 do raio, sempre para dentro, porque a
prova da serra exige que o pé de cada cume caiba no miolo da casa (`BISEL_RAIO`).

O que isso não resolve: cada casa continua sendo um pedestal hexagonal com o cume dentro, e a aresta
entre duas casas de montanha continua visível como degrau. É de propósito, porque é o que faz a
montanha ler como peça de tabuleiro em vez de paisagem contínua, mas quem quiser uma cordilheira sem
degrau vai ter de mexer na prova do pé, que hoje prende o cume dentro da casa.

### A serra contínua em 09/12/2026

O autor olhou a captura do mapa aberto e escreveu "a montanha ainda está horrível". A imagem que ele
mandou mostrava o que o parágrafo acima já avisava: placas hexagonais cinzentas com costura escura
entre elas, facetas rasas, bolas de rocha escuras soltas e um retângulo bege atravessado na encosta.
O pedestal por casa era o diagnóstico certo e a solução foi abandonar o pedestal.

**Uma superfície, não vinte cones.** `altura_no_ponto(ponto, y_topo)` passou a ser função da posição
do mundo, e não do índice da casa: um campo de massa (`_massa_da_serra`) desenha a lomba larga de
duas a três casas, os picos somam por `max` e a aspereza (`_crista`, soma de três oitavas de |ruído|)
dá ranhura. Duas casas vizinhas calculam o mesmo número na divisa, então a costura escura sumiu sem
nenhum remendo na malha. A prova da emenda compara casa com casa e exige diferença de até 0,001.

**Normal do campo, não do triângulo.** A normal plana dava a cada face um tom de luz próprio e a
encosta virava caleidoscópio na captura de 09/12/2026. `normal_da_serra` tira a normal do gradiente
do próprio campo de altura, por diferença central, e o SurfaceTool recebe essa normal por vértice.

**Resolução.** A casa de serra saiu de doze lados e três anéis para `SERRA_LADOS` 36 e `SERRA_ANEIS`
4: 145 pontos e 252 faces por casa. `SERRA_PONTOS` e `SERRA_FACES` passaram a ser conta, e não
número escrito à mão, porque a lista de raios fixa em três anéis estourava com o quarto
(`_raios_dos_aneis` agora monta a lista).

**A ponta.** Domo com rugas não lê como montanha por mais sombreamento que ganhe: o que desenha
montanha é a silhueta. Entrou a agulha, um espinho de `CUME_AGULHA` 0,62 da altura do pico dentro de
0,34 de raio, com queda de expoente 1,70. O raio cabe no apótema da casa, então a agulha nunca chega
na divisa. O teto `CUME_ALTO` continua valendo e a prova "nada acima do teto" segue verde.

**Luz e padrão.** No shader, a rampa de luz da rocha ficou dura
(`mix(0.34, 1.46, pow(smoothstep(0.14, 0.86, sol), 1.40))`), com grão fino e estrato por altura do
mundo. A camada de textura da montanha trocou mancha grande por rede de junta fina: o padrão largo
lia como decalque colado na encosta e reaparecia igual a cada casa.

**Neve.** Só acima de `NEVE_ALTURA_MINIMA` 1,02, com faixa de `NEVE_FAIXA` 0,05: gorro de ponta, não
manto. Antes a neve pintava a face inteira e o branco virava o elemento mais forte do quadro.

Medido depois destas mudanças: `tools/teste_textura.gd` com 109 provas e nenhuma falha, bateria dos
cinco portões verde (nenhuma suíte falhando, autotest 682 provas, zero constante sem uso). O que
continua feio na captura: a borda da cordilheira ainda mostra parede vertical cinzenta no degrau da
casa, e o cinza sai frio, puxado para lavanda, em vez de rocha quente. O autor ainda não julgou esta
versão.

### O teto que achatava a serra em 09/12/2026

A primeira resposta ao "a montanha ainda está horrível" foi de cor: paleta da montanha mais quente
(`(0,50, 0,455, 0,375)` em vez de `(0,52, 0,50, 0,46)`), `ESCURECE_MONTANHA` de 0,12 para 0,24, a faixa
de rocha mais aberta e um degrau novo de tom na parede da casa (`ESCURECE_PAREDE_DA_SERRA`, 0,24).
Captura nova no mesmo enquadramento e medição nos mesmos recortes: o maciço andou de 0,437 para 0,418
de brilho, a razão maciço sobre planície de 0,970 para 0,926 e a parede sobre o maciço de 0,879 para
0,822. Quatro por cento na tela. Cor de vértice não é a alavanca deste defeito, e fica registrado
assim para ninguém gastar outra rodada nisso.

O defeito era outro e estava numa linha: `altura_no_ponto` fechava com `minf(alto, CUME_ALTO)`, e
`CUME_ALTO` valia 1,17. Todo pico que o campo de altura pedia acima disso era cortado no mesmo plano:
numa cordilheira de 83 casas, com o hexágono medindo 2 unidades de lado a lado, o resultado é um platô
com bolinhas, que é exatamente o que a captura mostrava. O teto não protegia nada: a prova da serra
compara com a constante, então subir o teto mantém a prova verde.

| Ajuste | Antes | Depois | Por quê |
|---|---|---|---|
| `CUME_ALTO` | 1,17 | 2,60 | o teto era o achatamento |
| `CUME_BAIXO` | 0,78 | 0,98 | pico baixo sobe junto, senão a cordilheira vira só picos altos |
| `CUME_RAIO_MIN` | 1,25 | 1,45 | pico de 2,60 sobre raio 1,25 é agulha de 64 graus; 1,45 dá 61 e ainda cabe na casa |
| `CUME_AGULHA` | 0,62 | 0,44 | o espinho somado ao pico novo virava chifre |
| `ROCHA_BAIXA` | 0,38 | 0,30 | pé da rocha volta ao cinza de pedra, sem lavanda |
| `ROCHA_ALTA` | 0,30 | 0,12 | o alto estava branqueado e a neve perdia o contraste |
| `ESCURECE_MONTANHA` | 0,24 | 0,30 | o tampo da casa de serra é rocha, não o cinza claro do mapa |
| `NEVE_ALTURA_MINIMA` | 1,02 | 1,85 | a linha de neve sobe com o teto: gorro nos mais altos, não manto |
| `NEVE_FAIXA` | 0,05 | 0,34 | a faixa agora cobre a ponta de um pico três vezes mais alto |

O plano da casa de nível 4 fica em 1,90 de altura, então um pico no teto chega a 4,50 unidades de
mundo: era isso que faltava para a silhueta existir. Medido na captura de 09/12/2026, câmera a 18
unidades (o zoom de abertura do jogo), 1600x900: a cordilheira passou a mostrar de quatro a cinco
picos com gorro de neve, crista contra o céu e faces escuras separando os cumes, em vez do campo de
capacete.

O que continua feio: o lado de fora da cordilheira ainda mostra a parede vertical do degrau da casa,
que nenhuma cor resolve porque é geometria do prisma hexagonal, e a rocha ainda puxa para o azul nas
faces que só recebem ambiente do céu. O autor ainda não julgou esta versão.



A cidade entrou no mapa na fase 13: fundar cidade passou a desenhar um povoado de três dimensões
sobre o hexágono, em vez de só acender um ícone no painel. A vista mora em `scripts/construcao.gd` e
não decide nada: ela lê `dono`, `populacao` e a lista `edificios` que a simulação já guarda, e
devolve prédios. `_criar_cidade_view` em `scripts/main.gd` assenta essa lista no tampo da casa. O
contrato com as provas e o orçamento é [26-contrato-fase-13.md](26-contrato-fase-13.md).

**Seis arquétipos para vinte e quatro edifícios.** O catálogo `data/sim/edificios.json` tem 24 ids e
o desenho tem seis formas: torre, muro, mercado, oficina, estudo e casa. O mapa entre id e arquétipo
está em `construcao.gd`, const `ARQUETIPO`, e nenhum id do catálogo fica sem forma. A população vira
casa, até três; cada edifício da lista vira um arquétipo, até três, no lugar fixo do hexágono que a
ordem da lista dá. O resto da lista continua só no painel, para o mapa não virar metrópole.

**Cor por vértice e um material só.** Cada prédio tem paredes claras, telhado escuro com um toque da
cor do dono e chaminé de pedra. Nada de textura: a cor viaja no vértice da malha, e a cidade inteira
sai com um `StandardMaterial3D` só, com `vertex_color_use_as_albedo` ligado. Custa uma chamada de
desenho por cidade, não uma por prédio.

**A praça é hexagonal, de propósito.** O primeiro desenho tinha um tabuleiro quadrado de terra
batida, e ele lia como uma placa estrangeira em cima de um mapa de hexágonos. Hoje é um prisma
hexagonal de dezoito triângulos, a `PRACA_ALTURA` 0,15, acima do miolo do tampo que fica em 0,12,
com o piso puxado para a cor do dono. É o piso que diz de quem é a cidade, e é por isso que o dono
entra na assinatura que decide refazer a peça.

**Medido, não estimado.** Os números abaixo saíram da malha montada, contando
`get_faces().size() / 3`, no medidor `build/sonda_construcao.gd` (script local, em pasta gerada e
fora do versionamento):

| Peça | Triângulos |
|---|---|
| casa | 196 |
| torre | 270 |
| muro | 540 |
| mercado | 194 |
| oficina | 148 |
| estudo | 326 |
| praça hexagonal | 18 |

Seis dessas peças vêm de `assets/modelos/construcao/*.glb`; a praça continua sendo gerada em código.

| Cidade | Prédios | Triângulos |
|---|---|---|
| população 1, sem edifício | 1 | 196 |
| cidade com três edifícios | 6 | 1.994, com três casas, dois muros e um estudo |

O teto do arquivo é `TETO_POR_PREDIO` 600 e `TETO_TRIANGULOS` 2190 por cidade
(`scripts/construcao.gd:17-18`), e a faixa medida vai de 196 a 1.994. A captura de referência é
`capturas/cidade-3d.png`, feita com `--vila`, população 3 e os
edifícios monumento, biblioteca e mercado.

**A lição de cor desta fase.** Cor de vértice é linear e a luz da cena é forte: o que se escreve no
arquivo aparece bem mais claro na tela. A primeira paleta de parede, 0,55, saía branca estourada, e a
parede só leu como massa creme com 0,30. Telhado e praça foram pelo mesmo caminho, e a praça ficou em
0,115 puxada para o dono. Quem for ajustar cor aqui não deve confiar no valor escrito: o caminho
curto é `build/vista_quadro.gd` (script local, fora do versionamento), que desenha três cidades
isoladas, sem terreno nem HUD, num Godot sem janela de jogo.

**O kit foi recusado e a construção passou a ser autoral.** Em 04/12/2026 o dono do projeto recusou o
Kenney Castle Kit 2.0, que estava importado e medido em `assets/kits/kenney-castelo/`: o pedido foi
que as construções fossem novas e feitas no estúdio. O kit saiu do repositório na mesma data, junto do
crédito dele em `CREDITOS.md`. O caminho que substitui o kit é o mesmo das unidades: fonte versionada
e `.glb` gerado. A fonte é `ferramentas/blender/construcoes.py`, rodada no Blender 5.3.0 sem
interface, e ela escreve um arquivo por arquétipo em `assets/modelos/construcao/`. A regra de material
continua valendo sem shader novo: o Blender exporta só geometria, sem textura e sem material, e quem
pinta é `scripts/construcao.gd`, por regra de vértice, com a cor do dono no telhado.

O primeiro jogo de peças mediu, em triângulos, no checkout `CivProto-malha`: casa 92, oficina 122,
mercado 126, torre 270, estudo 326 e muro 588. Os `.glb` deste repositório são outros: casa 196,
oficina 148, mercado 194, torre 270, estudo 326 e muro 540, e só torre e estudo coincidem com aquelas
contagens. A geometria dos seis prédios vem de `assets/modelos/construcao/*.glb`, e a malha em código
só entra quando o arquivo falta.

**O que a fase não resolveu.** A água continua placa listrada e chapada, o relevo por tile deixa a
silhueta da serra reta demais, a peça de cenário não tem colisão nem variação de bioma além de
floresta, colina e montanha, e o custo de quadro com cidade cheia ainda não foi medido no `--bench`.

### O disco de seleção lia como placa de terreno (09/12/2026)

A placa clara que aparecia em cima da serra, perto da casa 13,16, e que ficou anotada como defeito de
terreno, não era terreno. `build/diag_quad.gd` varre os nós de desenho e imprime os que têm cor de
material puxada para o amarelo: o único achado foi um `MeshInstance3D` de albedo `(1,00, 0,86, 0,30)`
em `(39,84, 0,61, 18,00)` no mundo, que é o `select_marker` de `scripts/main.gd:952`, filho da própria
cena e não do tabuleiro. O marcador nascia de `_build_disc_mesh(0,92)`: hexágono cheio, sem sombra
(`UNSHADED`), 0,35 de alfa, posto 0,06 acima do tampo da casa. No capim ele lê como realce; em cima da
rocha da serra lê como placa solta, e foi o que a revisão de 09/12/2026 confundiu com a montanha.

**O que mudou.** `_make_marker()` ganhou um segundo parâmetro opcional de malha, e a seleção passou a
usar `_build_ring_mesh(0,94, 0,80)`, o mesmo anel hexagonal de seis trapézios que a faixa de alcance já
usava (`scripts/main.gd:1148`), com 0,62 de alfa em vez de 0,35. A casa selecionada agora é contornada,
e o tampo dela, a água ou a pedra continuam à vista. Ponteiro e alvo não mudaram.

**A medida.** Na mesma caixa de 180 por 120 pixels em volta do marcador, com o mesmo enquadramento
(casa 13,16 a distância 26), a contagem de pixels dourados caiu de 991 para 408, queda de 59 por cento,
e o que sobra é a borda do hexágono em vez do miolo. As capturas são `build/cap_serra_longe.png`
(antes) e `build/cap_serra_anel.png` (depois), e a comparação recortada e ampliada é
`build/folha_selecao.png`. O enquadramento das duas vem do script local `build/cap_serra.gd`, que
recebe a casa e a distância por argumento, liga `sem_nevoa` e esconde o HUD.

**O que continua de pé.** A silhueta da serra segue com a parede vertical reta na borda do maciço e o
cinza frio da pedra, que é o que o dono recusou; o anel não muda nada disso, só deixa de mentir sobre o
que é terreno. Nenhuma prova de suíte olhava a geometria do marcador, só `visible` e `position`
(`scripts/main.gd:8395` e `:8734`), então a bateria não mudou de tamanho: 33 suítes, 13.410 provas,
`provas_ok` 690, 1.207 constantes de arquivo e zero aviso no `validar`.

### As unidades e o cenário, peças autorais (fase 14)

Até a fase 13 a unidade no mapa era uma `CapsuleMesh` colorida: um guerreiro verde sumia dentro da
floresta, e o terreno não tinha objeto nenhum além da textura do solo. A fase 14 troca as duas coisas
por peças autorais, escritas à mão em texto `.forma` e convertidas em `.glb`, com a cor pintada
pelo jogo e não pela peça: nove na fase 14, onze desde 08/12/2026 com o aéreo e a hélice,
doze com o blindado, treze com o elefante de guerra, catorze com o carro de guerra, quinze com o
mecha, dezesseis com o canhão, dezessete com o veleiro, dezoito com o mosquete, dezenove com o
cavalo leve e vinte com o drone de combate. A galera não muda a conta: ela saiu do barco e o barco
saiu do catálogo, e a conta ficou em dezenove até o drone entrar como peça nova. A tabela lista as
unidades e, no fim, as três árvores do cenário; as árvores não entram na conta das vinte unidades,
porque são peça de terreno e não de exército.

A tabela abaixo é o registro da fase 14, com as peças escritas em texto `.forma`. Ela não vale
mais como estado: as catorze peças de infantaria foram substituídas pelos soldadinhos do Blender em
09 e 10/12/2026 e o custo atual está na seção **A lei do braço e o medidor de silhueta**, mais abaixo.

| Peça | Triângulos | Altura | Largura no jogo |
|---|---|---|---|
| guerreiro | 152 | 0.79 | 0.29 |
| lanceiro | 152 | 0.80 | 0.29 |
| arqueiro | 146 | 0.80 | 0.29 |
| civil | 142 | 0.77 | 0.29 |
| montado | 156 | 0.92 | 0.71 (0.30 de fundo) |
| cerco | 140 | 0.47 | 0.38 (0.30 de fundo) |
| galera (trirreme, galera) | 150 | 0.74 | 0.54 (0.34 de fundo) |
| aéreo (jato) | 156 | 0.30 | 0.55 (0.42 de fundo) |
| drone (drone de combate) | 152 | 0.30 | 0.56 (0.44 de fundo) |
| hélice (helicóptero) | 156 | 0.31 | 0.59 (0.26 de fundo) |
| blindado (carro de combate) | 136 | 0.29 | 0.58 (0.30 de fundo) |
| elefante (elefante de guerra) | 152 | 0.92 | 0.84 (0.40 de fundo) |
| carro (carro de guerra) | 154 | 0.69 | 0.85 (0.31 de fundo) |
| mecha | 158 | 0.90 | 0.50 (0.40 de fundo) |
| canhão (bombarda, artilharia) | 144 | 0.54 | 0.73 (0.38 de fundo) |
| veleiro (caravela, nau) | 140 | 0.79 | 0.51 (0.21 de fundo) |
| mosquete (mosqueteiro, fuzileiro, infantaria) | 144 | 0.78 | 0.29 (0.36 de fundo) |
| cavalo leve (hussardo, guarda imperial) | 146 | 0.90 | 0.69 (0.25 de fundo) |
| árvore folhosa | 208 | 0.46 | 0.37 (0.31 de fundo) |
| árvore pinheiro | 130 | 0.48 | 0.31 (0.27 de fundo) |
| árvore baixa | 134 | 0.34 | 0.42 (0.38 de fundo) |
| rocha | 36 | 0.20 | 0.27 |

**A árvore deixou de ser um poliedro.** A versão anterior era uma peça só, um ovo de cinco lados
com 36 triângulos e tronco escondido, que de cima lia como pedra verde. Em 08/12/2026 virou três
peças com tronco à mostra, escolhidas por casa: a folhosa de três lobos, com 208 triângulos; o
pinheiro de cinco camadas giradas, com 130; e a baixa, larga e achatada de propósito, com 134. O
tronco aparece entre 0,13 e 0,22 de altura e a copa fica estreita, entre 0,31 e 0,42 de largura; a
silhueta muda de peça para peça, e é isso que faz a mata ler como mata. Cada peça tem teto próprio
de 220 triângulos (`scripts/arvores.gd:28`), separado do teto de 60 do cenário: a árvore entra numa
`MultiMeshInstance3D`, e o custo que pesa é triângulo por instância, não chamada de desenho. Aos 60
triângulos a copa virava poliedro sem face e a árvore lia como pedra verde da câmera de cima. O
teto de 60 continua valendo para pedra, fazenda, mina, serraria e construções
(`scripts/modelos3d.gd:19`). O detalhe de cada peça está em
[60-modelos-3d](60-modelos-3d.md), seção 23.

As alturas de montado e de barco mudaram em 07/12/2026: a peça bruta media 0,616 e 0,612 e ficava
abaixo da infantaria, o que lia errado no mapa, porque cavalo e casco são peças maiores que um
soldado a pé. O arquétipo passou a ter escala própria (`scripts/modelos3d.gd`, `ESCALA_POR_ARQUETIPO`:
montado 1,15 e barco 1,26) e a medida virou 0,92 e 0,77. Em 08/12/2026 as três peças compridas
foram giradas para o eixo x, e a largura passou a ser 0,71 no montado e 0,54 no barco, que a galera
herdou com 0,34 de fundo. Em
08/12/2026 entraram mais duas peças, o aéreo do jato e a hélice do helicóptero, as primeiras com
altura abaixo de 0,32. No mesmo dia entrou o blindado, com 0,29 de altura,
0,58 de comprimento e arquétipo próprio: até então o carro de combate desenhava o cavalo. Logo
depois entrou o elefante de guerra, com 0,92 de altura, 0,84 de comprimento e arquétipo próprio,
que desenhava o mesmo cavalo. Depois entrou o carro de guerra, com 0,69 de altura, 0,85 de
comprimento e duas rodas, que desenhava o cavalo do cavaleiro sem a roda, e a suíte foi para 125
provas. Por último entrou o mecha, com 0,90 de altura e 0,50 de largura, o primeiro andarilho de
quatro pernas do catálogo, e a suíte foi para 132 provas. Na mesma madrugada entrou o canhão, com
0,54 de altura e 0,73 de comprimento, a primeira peça de tubo, que elevou o tubo em 20 graus para não
chegar deitado na tela, e a suíte foi para 140 provas. Fechou a madrugada o veleiro, com 0,79 de
altura e 0,51 de comprimento, a primeira peça de dois panos: a caravela e a nau deixaram de
desenhar o barco do trirreme, e a suíte foi para 148 provas. A última peça da madrugada foi o
mosquete, com 0,78 de altura e 0,36 de fundo, o primeiro soldado de arma de fogo: o mosqueteiro e
o fuzileiro deixaram de desenhar o arqueiro, a infantaria deixou de desenhar o guerreiro, e a
suíte foi para 155 provas. A peça que fechou a madrugada foi o cavalo leve, com 0,90 de altura e
0,25 de fundo, a primeira montaria leve: o hussardo e o guarda imperial deixaram de desenhar o
guerreiro e passaram a aparecer a cavalo, com sabre erguido na diagonal, e a suíte foi para 164
provas. Depois entrou a galera, com 0,74 de altura e 0,34 de fundo, a primeira peça que substitui
outra em vez de nascer ao lado: o trirreme e a galera dividiam o barco, o barco saiu do catálogo e a
suíte foi para 167 provas. A última peça da madrugada foi o drone de combate, com 0,30 de altura,
0,56 de comprimento e asa reta de 0,44, que deixou de desenhar a asa do jato, e a suíte foi para 189
provas. Ver
`docs/estudio/60-modelos-3d.md`, que traz a tabela antes e depois dos arquétipos, o giro das
peças compridas, as duas peças aéreas, o blindado, o elefante, o carro de guerra, o mecha, o
canhão, o veleiro, o mosquete, o cavalo leve, a galera, o drone de combate e as 189 provas da suíte.

O teto que a suíte cobra é 1.200 por peça de unidade, 2.500 por peça de infantaria e 60 por peça de
cenário, logo acima do medido de propósito. O teto de infantaria veio em 10/12/2026 (ver a seção **A lei
do braço e o medidor de silhueta**): a peça de infantaria aparece em tamanho grande na tela de
recrutamento e é a única que o dono julga de perto, então ela gastou orçamento primeiro. A árvore não entra nessa conta: ela tem teto próprio de 220 triângulos por peça
(`scripts/arvores.gd:28`), porque o custo dela é por instância de `MultiMesh` e a mata cheia pesa
em triângulo, não em chamada de desenho. A conta das unidades continua a mesma: vinte unidades
dão perto de 3.000 triângulos, num mapa onde o relevo sozinho já custa mais que isso.

**A cor é do jogo, a geometria é da peça.** O `.glb` chega sem cor de vértice, com o material embutido
descartado na importação, e o módulo `scripts/modelos3d.gd` pinta face por face: tampo mais claro,
lateral média, fundo escuro, e faixa na cor do dono acima de 58% da altura. O material é o mesmo
`StandardMaterial3D` da cidade, então o mapa inteiro continua com um material só.

**A calibração de tinta, medida.** A primeira paleta saiu lavada: com albedo 0,24 a peça renderizava
no mesmo branco-creme da muralha, e o guerreiro lia como mancha clara. A causa é a mesma que a cidade
já tinha documentado: cor de vértice é usada como albedo linear, sem conversão de sRGB, e a luz da
cena é sol 1,25 com ambiente 0,42 vindo do céu. A faixa utilizável ficou entre 0,03 e 0,13, com a
árvore em 0,030 de verde e o guerreiro em 0,105. Quem for ajustar cor aqui mede na captura, não no
arquivo.

**A escala da peça na cena também foi medida.** Em 0,92 a unidade ocupava uns 20 px no hexágono de
120 px e lia como caroço; subiu para 1,28, o que dá 1,01 de altura, ainda abaixo da colina de nível
1. O cenário varia de 1,25 a 1,70 por instância, por hash do tile, e não aleatório: a captura de ontem
compara com a de hoje.

**O que a fase não resolveu.** A água continua placa listrada e chapada, o relevo por tile deixa a
silhueta da serra reta demais, a peça de cenário não tem colisão nem variação de bioma além de
floresta, colina e montanha, e o custo de quadro com cidade cheia ainda não foi medido no `--bench`.
O custo de quadro com cidade cheia ainda não foi medido no `--bench`, e as peças de unidade e cenário
seguem sendo as únicas com forma autoral fora da cidade: as construções entraram no mesmo caminho em
04/12/2026, pela seção acima.


### A lei do braço e o medidor de silhueta (10/12/2026)

A rodada de 09/12/2026 refez as catorze peças de infantaria em Blender, com
`ferramentas/blender/soldadinhos/soldadinho.py`, e o dono mandou a folha para o Opus 5.5 validar. Ele
reprovou as catorze, e a causa era de sistema, não de gosto: a arma era posicionada por coordenada fixa
e o antebraço dobrava contra o peito para a mão ficar perto dela. A mão nunca segurava nada. Medido na
época: 7 das 28 empunhaduras ficavam fora do alcance do braço.

**A lei.** O braço virou duas cadeiras de osso com comprimento fixo, `OSSO_BRACO` 0,100 e
`OSSO_ANTEBRACO` 0,115, e a mão passou a ser a entrada do sistema, não a saída: a peça declara onde a
mão fecha, o cotovelo é resolvido por cinemática inversa de dois ossos com vetor polo, e o construtor
cobra três coisas a cada empunhadura. Primeiro, `(mao - ombro).length` menor ou igual a 0,215, que é a
soma dos dois ossos; a maior das 28 ficou em 0,213. Segundo, antebraço e mão fora do volume do tronco,
`TRONCO_X` 0,104, `TRONCO_Y` 0,092 e `TRONCO_Z` entre 0,330 e 0,600. Terceiro, punho fechado sempre no
eixo da arma. O construtor imprime `ALCANCE OMBRO MAO` e `MAO FORA DE ALCANCE` a cada peça, e a suíte
`tools/teste_modelos.gd` cobra a mesma conta em 275 provas.

**O medidor de silhueta.** O olho do dono julga a 40 pixels, então o teste passou a julgar também:
`ferramentas/silhuetas.py --portao` projeta as catorze peças de infantaria no plano X-Z, normaliza a
altura para 40 pixels com os pés no fundo de uma tela de 48, e compara as máscaras. `nucleo` é o pixel
comum a todas, `assinatura` é o que sobra de cada uma depois de tirar o núcleo. O portão reprova por
dois caminhos: peça com assinatura menor que 12 por cento da própria área, ou par de peças com 0,80 ou
mais de sobreposição ao mesmo tempo em contenção e em IoU. Ele entrou como **4e** em
`build/portoes.ps1` e pegou o par legião e espadachim com 0,931 de contenção; o conserto foi a pica em
diagonal, e a diagonal depois esbarrou no envelope de largura de combate de 0,460, que é o que manda no
tamanho dessas peças.

**Números de 10/12/2026, todos medidos.** 28 peças de unidade com **15.780 triângulos e 32.115
vértices**, teto de 2.500 por peça de infantaria e 1.200 para o resto, cenário em 60. Medidor de
silhueta com 14 peças, núcleo de 96 pixels, 0 pares de mesma peça e 0 falhas. Suíte de modelos em 275
provas e 0 falhas, 33 suítes e 0 falhas, autoteste com 690 provas, travessões 0. Os portões rodam
inteiros em `build/portoes.txt`.

**A lei do volume.** Peça de combate também é medida por caixa alinhada aos eixos: `larg * prof * alt`
menor ou igual a 0,0900, conferido pelo próprio construtor, que imprime
`FORA DO VOLUME: <v>, o teto e 0.0900`. Ela é só aviso, não portão, e pegou a clava do guerreiro em
0,0901 no primeiro corte de 10/12/2026; o conserto foi baixar o raio da cabeça de 0,042 para 0,040, e a
peça fechou em 0,0897.

**O que continua ruim, medido a 40 pixels.** A prancha do atlatlista lê como remo atrás do punho e não
como alavanca de arremesso; o rolo do colono lê como barril no ombro; o guerreiro é marrom inteiro fora
a cabeça da clava; a besta melhorou de pose, com o arco transversal fora da silhueta do corpo, mas
segue a peça mais fraca. A legião saiu da lista: desde 10/12/2026 ela carrega pilum e scutum
retangular romanos, na seção abaixo.

### A legião romana, com scutum e pilum (10/12/2026)

A legião é unidade exclusiva de Roma, e o dado prova antes de qualquer gosto: `data/povos.json` linha
31 dá `"unidade_exclusiva": "legiao"` a Roma, e `data/unidades-exclusivas.json` declara
`"nacao":"roma"` e `"substitui":"espadachim"`. A peça, no entanto, saía com a sarissa macedônia (a
pica longa da falange) e o escudo redondo grego, que é o equipamento do inimigo que a legião venceu.
O construtor passou a montar a infantaria pesada romana.

**O scutum.** O escudo virou retângulo curvo de cinco painéis: `escudo_retangular()` em
`ferramentas/blender/soldadinhos/soldadinho.py` usa raio 0,222 e passo de 0,30 radiano, com a largura
de cada painel tirada do arco (`2 * raio * sin(passo / 2) * 1,06`), então os painéis se encostam sem
fenda mesmo que o raio mude. Altura 0,520, que é 65 por cento da altura do corpo, perto do scutum
real de 1,05 metro num homem de 1,70. Cada painel tem aro de ferro da largura do painel, a espinha
central é de ouro e o umbo é um prato escuro de 0,052 de raio com calota de dezesseis lados por cima.

**O pilum.** `arma_pilum()` põe a haste de madeira no punho direito, talo de ferro escuro de 0,186 e
ponta piramidal de quatro lados em ferro escuro, com luva cônica de ferro no encaixe do talo. A mão
passou a girar no eixo da haste (`MAOS_NA_HASTE`), porque pilum se empunha como lança, e não no eixo
do antebraço.

**Os dois tetos cobraram.** O primeiro corte deu `DIMENSOES: 0.474 0.239 0.800`, acima do envelope de
largura de combate de 0,460, e `VOLUME: 0.0905`, acima do teto de 0,0900. O raio do escudo caiu de
0,240 para 0,222 e o centro andou de -0,120 para -0,106: a peça fechou em 0,450 por 0,238 por 0,800,
volume 0,0856, com 1284 triângulos e as duas mãos dentro do alcance (direita 0,117 e esquerda 0,146
de 0,215).

**A revisão de 10/12/2026.** A peça pronta ainda tinha quatro defeitos que só aparecem com o render
ampliado, e os quatro foram corrigidos antes de a peça ir para a tela. O umbo era cone truncado de
oito lados: oito facetas planas pegam a luz cada uma de um jeito e o conjunto lia como pedra
amassada. Virou umbo de dezesseis lados sobre prato escuro de 0,052 de raio, que a 40 pixels lê
redondo e o escuro em volta dá o anel de metal. A ponta do pilum era de ferro claro e sumia contra o
fundo claro: passou a ferro escuro e de 0,018 para 0,020 de base. A luva do pilum era um cubo de
0,026 de lado flutuando na altura do peito: virou colar cônico de oito lados. E o aro de cada painel
do escudo era 10 por cento mais largo que o painel, então as pontas dele saíam do arco nos cantos e
liam como aba; agora o aro tem a largura exata do painel.

**A regra.** Peça com defeito conhecido não vai para a tela. O dono cobrou isso em 10/12/2026 ao ver
um render entregue junto com a lista do que ainda estava errado, e a correção foi fechar os quatro
defeitos acima antes de mostrar, não explicar depois.

**O que a verificação independente corrigiu na regra.** Os quatro consertos são reais e medidos: a
comparação pixel a pixel entre o render do `HEAD` e o revisado acusa 5.951 pixels diferentes, 0,6 por
cento da imagem, e o mapa da diferença cai exatamente nas quatro peças mexidas (ponta do pilum, luva,
umbo e aros). Só que a 40 pixels de altura, a escala em que o jogo mostra a peça, nada disso muda a
leitura: o umbo cabe em 4 pixels, a luva em menos de 1 e o aro em 1. O parecer independente do Opus
5.5 sobre os dois renders foi o mesmo do dono, que olhou e disse que estavam iguais. A lição não anula
a regra, ela a completa: conserto que não muda o que se vê na tela não é conserto de arte, é limpeza de
malha. A ordem certa é atacar primeiro o que sobrevive à escala, que o parecer listou como contraste de
valor da cabeça contra o fundo, tronco contra pernas e espessura da haste do pilum, e deixar o detalhe
sub-pixel para quando a peça já lê bem de longe.

**O terceiro teto apareceu no meio.** O corte de profundidade de 0,239 para 0,238 foi preciso porque
a prova das seis peças de infantaria antiga exige que duas caixas difiram em pelo menos 3 por cento
numa dimensão: com o umbo mais fundo a legião chegou a 1,6 por cento de distância do guerreiro
(0,450 contra 0,453 de largura e 0,243 contra 0,247 de profundidade) e a suíte reprovou. Com a
profundidade em 0,238 a distância voltou a 3,8 por cento.

**No medidor.** A legião virou a peça mais distinta das catorze: 22 pixels de largura, 560 de área e
464 de assinatura própria, 0,83 da área, contra 0,70 do besteiro, que é o piso. O pior par dela é
besteiro e legião, com 0,903 de contenção e 0,420 de IoU, e passa porque o portão só reprova quando
os dois passam de 0,80 ao mesmo tempo. O par legião e espadachim caiu de 0,931 de contenção para
0,890 com 0,522 de IoU: o escudo largo separou mais do que a diagonal na pica separava, e sem a pica
atravessada que lia como macedônia.

## Bíblia de arte v0.1

### Paleta de bioma

Valores já em uso no protótipo, com o hexadecimal equivalente e a luminância aproximada. A coluna de luminância existe para o teste de leitura em preto e branco.

| Bioma | RGB | Hex | Luminância | Papel |
|---|---|---|---|---|
| Água | 0.10, 0.30, 0.42 | `#1A4D6B` | 0.25 | Fundo, nunca protagonista |
| Planície | 0.42, 0.52, 0.24 | `#6B853D` | 0.45 | Terreno neutro, base de comida |
| Campo | 0.56, 0.55, 0.29 | `#8F8C4A` | 0.55 | Terreno bom, mais claro que a planície |
| Floresta | 0.17, 0.32, 0.15 | `#2B5226` | 0.28 | Terreno fechado, produção |
| Colina | 0.44, 0.40, 0.28 | `#706647` | 0.40 | Relevo médio |
| Montanha | 0.52, 0.50, 0.46 | `#857F75` | 0.51 | Barreira, rocha clara |

A coluna de RGB é o valor de projeto. O código carrega uma escada de valor um pouco mais clara em colina, 0,60 / 0,54 / 0,40, porque na primeira medição a colina com o valor de projeto ficava a dois pontos de luminância da floresta e as duas se confundiam no quadro. Corrigir um dos dois lados é decisão de arte: ou a bíblia sobe, ou a escada volta ao valor de projeto e aceita a colina perto da floresta.

Problema conhecido: floresta e água têm luminância parecida. A montanha deixou de empatar com a colina quando a forma do continente passou a gerar montanha de verdade: ela ficou em 0,51 contra 0,40, acima de tudo que é chão, mas ainda depende de silhueta para não ler como planalto claro. A correção não é mudar a cor, é mudar a **textura e a silhueta**: floresta ganha árvores em relevo, água ganha brilho e costa clara, montanha ganha pico nevado acima de certa altura. Cor sozinha não resolve leitura; silhueta resolve.

### Regra de valor

Terreno fica entre 25% e 55% de valor. Unidade e edifício ficam entre 65% e 90%. Interface fica acima de 90% sobre fundo de 10% a 20%. Isso garante que a peça que se move é sempre o ponto mais claro da tela, que é a hierarquia que o olho precisa.

### Cores de jogador

Oito cores, todas distinguíveis em deuteranopia, cada uma com um ícone próprio porque **cor nunca vai sozinha**:

`#3E8E41` verde, `#C0392B` vermelho, `#2E5FA3` azul, `#B8860B` dourado, `#7D3C98` roxo, `#16796B` turquesa, `#D35400` laranja, `#4A4A4A` grafite.

### Tipografia e componentes

Uma família só, sem serifa, com dois pesos. Tamanho mínimo 14 px na interface, 16 px em painel de leitura, 28 px em título de tela. Raio de canto 8 px em cartão e 6 px em botão. Sombra única: deslocamento 0 2 px, desfoque 6 px, preto a 35%.

### Orçamento de modelo

| Tipo | Triângulos | Textura |
|---|---|---|
| Unidade | 300 a 900, medido 142 a 156 na fase 14 | Atlas compartilhado de 1024 px, ou nenhuma: a cor vem de vértice |
| Edifício de cidade | 200 a 600, medido 148 a 540 em 04/12/2026 | Nenhuma: a cor vem de vértice, aplicada por `scripts/construcao.gd` |
| Maravilha | 1.500 a 3.000 | Textura própria de 512 px |
| Prop de terreno (árvore, rocha) | 50 a 220, medido 36 a 208 em 08/12/2026 | Nenhuma: a cor vem de vértice |
| Hexágono de terreno | 12 a 40 | Nenhuma textura de imagem: o padrão é procedural no shader, sem arquivo |

O orçamento escrito na primeira versão desta bíblia pressupunha malha de kit com atlas, e por isso
pedia de 300 a 900 triângulos por unidade. A malha autoral da fase 14 ficou cinco vezes mais barata e
não usa atlas nenhum: geometria grosseira com bevel, normal de face e cor de vértice. O número antigo
fica como teto de kit, não como meta.

Três das seis peças de prédio ficam abaixo do piso de 200 por decisão de modelagem: casa 196, mercado
194 e oficina 148. Elas ficam como estão nesta rodada, porque engordar qualquer uma exige reexportar
o `.glb` no Blender.

Somando: 1 atlas de unidade, 1 atlas de prop, 6 texturas de maravilha e zero textura de terreno.

### Fonte de asset

Sem artista contratado (decisão 001), a arte vem de três fontes, sempre nesta ordem:

1. **Modelo próprio, e a partir de 04/12/2026 só ele.** O dono do projeto recusou o kit CC0 de construção, então a cidade entrou no mesmo caminho das unidades: peça autoral modelada no estúdio, fonte versionada e `.glb` commitado junto. As unidades e o cenário saem de texto `.forma` gerado por ferramenta MIT; as construções saem de `ferramentas/blender/construcoes.py`, rodado no Blender sem interface. Nenhum arquivo de modelo de terceiro entra no jogo.
2. **Prop procedural:** árvore, rocha e campo gerados por script com semente. Dá variação sem custo e resolve o defeito clássico de kit, que é repetir o mesmo objeto no mapa inteiro.
3. **Kit comprado ou CC0:** rota descartada em 04/12/2026, mantida aqui como registro. Foi pesquisada (Kenney, KayKit, Quaternius, Poly Pizza), medida e recusada pelo dono: o pedido é que a construção seja nova e feita aqui.

Três regras valem para qualquer asset:

- Nada de CC-BY nem de "grátis para uso pessoal". Só CC0 ou comprado com uso comercial, enquanto a decisão do dono for de não usar terceiro.
- Todo asset entra em `CREDITOS.md` no mesmo commit, senão a opção de abrir o código no futuro morre sem aviso.
- O teto de triângulo vale para o que for gerado aqui também: peça autoral não é desculpa para estourar orçamento.

## Consistência entre telas

Toda tela, do mapa ao menu de salvar, obedece a estas oito regras. A revisão de arte reprova a tela que violar qualquer uma:

1. **Mesma paleta, e ela vem de um lugar só.** Os valores moram em `scripts/ui/tokens.gd`, gerado por `ferramentas/paleta/paletas.py` na direção "PAPEL" com 21 provas de contraste: fundo `#1C1711`, cartão `#F5EEE0`, borda `#CFC3A8`, destaque de ação `#84550F`, perda `#A42112`, ganho `#316528`, e a tinta da barra do topo em `#F3EEE6` sobre `#1C1711`. Nenhuma tela escreve hexadecimal à mão; a revisão reprova constante de cor solta em `hud.gd`, `main.gd` ou `.tscn`.
2. **Seis degraus de tipo, e é a diferença entre eles que separa legenda de título.** 13 Inter 400 para legenda, 14 para nota, 17 Inter 600 para corpo e cabeçalho de grupo, 19 Inter 500 para destaque, 23 Source Serif 600 para título e 28 para a marca (`tokens.gd` em `TEXTO_1` a `TEXTO_6`, aplicados por `tema.gd`, `fonte_para`). Nenhuma tela escreve tamanho solto: 12, 15, 16 e 22 px saíram do HUD em 05/12/2026, porque um degrau fora da escala é o que faz o texto parecer de outra tela. Tela em que tudo fica entre 14 e 16 px não tem hierarquia, por melhor que seja a paleta, e é o defeito que a barra do topo tinha até 05/12/2026.
3. **Um gesto gráfico por família de cartão: a lombada de 3 px na borda esquerda.** Âmbar na pesquisa, verde na unidade, vermelho na prévia de ataque (`_faixa_do_cartao`). São três famílias, não quatro: os recados levam a cor do próprio aviso numa faixa montada por eles, e o cartão do tutorial e da vitória e o painel da cidade não são família de lombada, porque se identificam por sombra dura e texto, no cartão, e por título de 17 px e fio de 1 px, no painel. Não existe quinta cor livre na paleta para inventar uma quarta família: o azul já é ciência, o roxo já é cultura, e o que sobra fica abaixo do piso de diferença de cor do projeto.
4. **Papel pousa sobre o tabuleiro.** Todo cartão leva sombra dura, deslocamento de 2 a 3 px e sem desfoque, porque o mapa é 3D iluminado e papel sem sombra flutua sobre ele. Sombra difusa e escura demais viraria sombra de app; dura e curta lê como recorte apoiado.
5. **Mesmos raios em toda parte:** 2 px em barra, 4 px em controle e nota, 6 px em cartão, 8 px em tela cheia.
6. **Ícone desenhado em código, nunca pacote de terceiro** (`scripts/ui/icones.gd`), traço de 1,5 na grade de 16 (cerca de 2 px num ícone de 20), monocromático e colorido só por estado. É a mesma regra que já valia para emblema, marca e retrato.
7. **Nenhum modelo entra com material próprio:** todo asset recebe o shader do estúdio, mesmo que perca detalhe na conversão. É o que faz um kit genérico parecer do jogo.
8. **Nenhuma tela usa imagem de fundo diferente do padrão do jogo.**

## Teste de leitura

Antes de aprovar qualquer marco visual, a captura passa por três provas:

1. **Preto e branco:** converter a captura para escala de cinza e conferir se terreno, unidade e interface continuam separáveis.
2. **Miniatura:** reduzir para 320 px de largura e conferir se ainda se entende onde tem terra, onde tem água e onde tem peça.
3. **Olho novo:** alguém que nunca viu o jogo descreve a cena em uma frase. Se a frase não bater com a intenção, a culpa é da arte, não do observador.
