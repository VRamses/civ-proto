# Contrato da fase 12: a textura do terreno é conta, não imagem

Escrito em 02/12/2026, depois da fase 11 fechada. A textura do terreno estava adiada desde
30/11/2026, quando o autor parou o trabalho e fixou a ordem de retomada: textura, depois altura por
hex, depois kit de asset. Esta fase fecha o primeiro item da ordem, e fecha sem nenhum arquivo de
imagem: o padrão de cada bioma é calculado no fragmento de `shaders/terreno.gdshader`.

O documento de arte (`02-arte.md`) prometia "1 textura tiling por bioma, 512 px" no orçamento de
modelo. Essa promessa saiu: o orçamento do hexágono continua sendo de 12 a 40 triângulos, e a coluna
de textura passou a dizer que o terreno não usa textura de imagem.

## 1. Escopo e dono de cada arquivo

| item | onde | dono |
|---|---|---|
| seis famílias de padrão, projeção triplanar e queda com a distância | `shaders/terreno.gdshader` | agente render |
| camada por bioma e variação por hexágono no UV2 | `scripts/hex_grid.gd` | agente render |
| constantes de ajuste da textura e da ondulação | `scripts/hex_grid.gd` | agente render |
| prova headless de 39 provas | `tools/teste_textura.gd` | qa |
| provas de cena, `--so-textura` e `--sem-textura` | `scripts/main.gd` | lead |
| suíte nova na bateria | `rodar_testes.cmd` | qa |
| documentação da rodada | `02-arte.md`, `05-backlog.md` e este contrato | docs |

## 2. O que entrou

### 2.1 O padrão é calculado, não amostrado

Não existe arquivo de textura de terreno no projeto: nada de atlas, nada de `Texture2DArray` (lista
de texturas empilhadas para a placa de vídeo), nada de mipmap (cópia reduzida da textura para usar ao
longe) e nada de UV de repetição, o tiling. O detalhe sai da função `padrao_do_bioma(p, camada)` do
shader, escrita com ruído de valor e `fbm` (ruído fractal de três oitavas, a soma de ruídos em escalas
cada vez menores). O detalhe nunca pinta cor nova: ele multiplica a cor que já vem do vértice, então
quando a cor do bioma muda em `scripts/hex_grid.gd` a textura acompanha sem ajuste nenhum.

### 2.2 UV2: camada do bioma e variação do hexágono

Cada vértice leva no UV2 o par (camada do bioma, variação de tom do hexágono). O primeiro componente
escolhe a família de padrão do bioma; o segundo entra no fim do fragmento como ajuste leve de tom,
com `cor *= 1.0 + (variação - 0.5) * 0.06`. A variação muda o brilho do hexágono e não a posição do
padrão, e é isso que evita corte de padrão na divisa entre duas casas vizinhas do mesmo bioma.

As camadas estão em `scripts/hex_grid.gd`, const `CAMADAS`, na mesma ordem do shader:

| Camada | Bioma |
|---|---|
| 0 | água |
| 1 | planície |
| 2 | campo |
| 3 | floresta |
| 4 | colina |
| 5 | montanha |

Tipo desconhecido cai em planície (camada 1), que é o terreno neutro, em vez de virar buraco preto.

### 2.3 Uma família de padrão por bioma

Cada família soma duas ou três ideias:

| Bioma | Família de padrão |
|---|---|
| Água | uma família de onda só (duas famílias cruzadas pareciam mármore) |
| Planície | fbm mais fio mais tufo |
| Campo | fbm mais ponto mais sulco |
| Floresta | copa mais folha |
| Colina | fbm mais pedra mais barranco |
| Montanha | estria mais falha |

O tamanho de cada mancha foi acertado na tela a 1600 por 900 com a câmera em 24: a mancha grande fica
em volta de 8 a 15 px e a marca fina perto de 3 px, que é o menor tamanho que ainda sobrevive à
resolução sem virar chuvisco cinza.

### 2.4 Projeção triplanar e domínio contínuo

O detalhe é aplicado em projeção triplanar, ou seja, projetado em três planos a partir da normal de
mundo, na função `detalhe_triplanar`, com peso `pow(abs(normal), 4.0)`. O tampo do hexágono pesa no
plano horizontal e a parede vertical pesa no plano que contém a altura, então o padrão não escorrega
na lateral do morro. O domínio é contínuo no mapa inteiro, sem deslocamento por hexágono, para não
aparecer emenda de coordenada entre duas casas vizinhas.

### 2.5 A conta final do albedo

O albedo é a cor base que o objeto devolve à luz, antes de a luz entrar na conta. Depois do detalhe,
o shader faz três operações, nesta ordem:

1. `detalhe = clamp(0.5 + (detalhe - 0.5) * textura_contraste, 0.0, 1.0)`, o contraste em torno de 0,5;
2. `multiplicador = 0.65 + detalhe * 0.70`, que devolve 1,0 para o detalhe neutro;
3. `cor *= mix(1.0, multiplicador, forca)`, com a força já amortecida pela distância.

A saturação de 0,78 da fase anterior continua e as três bandas de luz continuam sendo decididas por
`banda_baixa` e `banda_alta`, sem textura de rampa.

### 2.6 Os cinco uniformes novos e as constantes

O ajuste mora em `scripts/hex_grid.gd`, e não só no shader, porque é de lá que o material da cena é
escrito e a prova headless consegue ler o que de fato chegou ao material. O shader declara os mesmos
nomes com os mesmos valores de partida:

| Uniforme | Valor | Constante em `scripts/hex_grid.gd` | Para que serve |
|---|---|---|---|
| `textura_forca` | 0,75 | `TEXTURA_FORCA` | quanto da textura entra no albedo; 0 devolve o visual chapado anterior |
| `textura_escala` | 2,6 | `TEXTURA_ESCALA` | tamanho do padrão no mundo |
| `textura_contraste` | 1,5 | `TEXTURA_CONTRASTE` | quanto o padrão pesa na cor |
| `textura_longe` | 0,35 | `TEXTURA_LONGE` | quanto da textura fica no fundo do mapa, longe da câmera |
| `ondulacao` | 0,22 | `ONDULACAO` | quanto a ondulação pesa no padrão; no arquivo, desloca as faixas de água com o tempo e 0 congela a superfície |

A força cai com a distância em `perto = clamp(1.0 - distancia/85.0, 0.0, 1.0)` e
`forca = textura_forca * mix(textura_longe, 1.0, perto)`. Na distância 0 a textura entra inteira, a
42,5 o fator `perto` vale 0,5 e a 85 ou mais sobra só `textura_longe`.

### 2.7 Com `textura_forca` em 0 o terreno volta ao visual anterior

Zero é a chave do par de captura: o mesmo quadro, no mesmo enquadramento, com a textura ligada e
desligada. `ajustar_textura(0.0)` muda só o parâmetro do material, sem recarregar cena nem malha, e a
captura com a textura desligada mostra o terreno chapado de antes da fase. A captura de referência com
a textura ligada é `capturas/textura.png`.

### 2.8 Modos novos de linha de comando

| Modo | O que faz |
|---|---|
| `--so-textura` | roda só a prova de quadro da textura e sai, em segundos, sem esperar o `--autotest` inteiro |
| `--sem-textura` | serve à captura: desliga a textura do terreno antes do quadro, para montar o par antes e depois |

O `--so-textura` imprime `log provas_ok=` e `falhas=`, e devolve código de saída 0 quando as nove
provas passam.

## 3. O que ficou de fora, de propósito

- **Textura de imagem.** Foi descartada, e não adiada. Arquivo de imagem traria etapa de importação,
  mipmap e tempo de carregamento; o padrão deixaria de ser contínuo no espaço do mundo e deslizaria
  quando a câmera se move; e o projeto quer o máximo de código próprio, sem sprite nem textura de
  terceiro.
- **Altura por hex.** É o próximo item da ordem de retomada. A textura desta fase não mexe na altura
  do tile: ela multiplica cor, não geometria.
- **Kit de asset.** O E1.6 do Sprint 1 continua pendente, depois da altura por hex.

## 4. Provas

### 4.1 Headless: 39 provas em `tools/teste_textura.gd`

A suíte nova cobre, sem abrir janela:

- o shader carrega e continua declarando a rampa de três bandas, as três forças de banda e a saturação;
- os cinco uniformes novos estão declarados, e a faixa de `textura_escala` cobre o valor que o código usa;
- as seis camadas: água 0, planície 1, campo 2, floresta 3, colina 4, montanha 5, cada bioma com camada
  própria, e tipo desconhecido caindo em planície;
- a malha do terreno tem UV2 em todo vértice, a quantidade de camadas que chega ao shader é a mesma do
  mapa, toda camada usada aparece no UV2 e a variação por hexágono fica entre 0 e 1 e muda de casa para
  casa;
- a cor de vértice continua saindo da cor do bioma, sem cor inventada e sem transparência;
- o material da cena aponta para o shader e recebe os cinco valores das constantes;
- `ajustar_textura` desliga a textura em 0 e prende o teto em 1;
- determinismo por semente: duas gerações com a mesma semente devolvem o mesmo UV2.

A suíte entra na bateria: `rodar_testes.cmd` passou a rodar dezesseis suítes, com `textura` na lista.

### 4.2 Cena: 9 provas dentro do `--autotest`

1. o terreno da cena usa material de shader;
2. o shader do material é `res://shaders/terreno.gdshader`;
3. a força da textura no material é a constante `TEXTURA_FORCA`;
4. a malha da cena carrega UV2 no tamanho dos vértices;
5. o mapa da cena tem pelo menos três biomas;
6. todo bioma do mapa da cena chega ao shader pelo UV2;
7. a textura muda a cor de boa parte da faixa de terreno (acima de 15% dos pixels);
8. o terreno com textura tem mais variação fina que o mesmo terreno chapado (razão acima de 1,3);
9. a prova devolve a textura que a partida usa, ou seja, o parâmetro volta ao valor de `TEXTURA_FORCA`
   depois da comparação.

As provas 7 e 8 comparam duas capturas da mesma câmera, com a textura ligada e desligada, e esperam o
quadro assentar antes de medir, porque o quadro logo depois da troca de parâmetro sai sem a luz do sol.

## 5. Comandos para reproduzir

Com o executável do Godot 4.7.2 desta máquina, sempre a partir da raiz do projeto:

```
rodar_testes.cmd
Godot --headless --path . --script tools/teste_textura.gd --quit
Godot --path . --autotest
Godot --path . --so-textura
Godot --path . --shot=capturas/textura.png
Godot --path . --shot=build/textura_sem.png --sem-textura
```

O primeiro comando roda a bateria inteira de suítes headless; o segundo roda só a suíte da textura. O
terceiro roda as nove provas de cena dentro do autoteste completo. O quarto roda só a prova de quadro
da textura. Os dois últimos montam o par de captura: um quadro com a textura e o mesmo quadro com
`--sem-textura`.

## 6. Resultado medido

Prova de quadro com o enquadramento de abertura e uma faixa de terreno sem HUD:

| Medida | Resultado |
|---|---|
| Pixels da faixa que mudam de cor acima de 0,008 | 34,7% |
| Diferença média de cor | 0,0072 |
| Variação fina (diferença média entre pixels vizinhos) com textura, contra o mesmo terreno chapado | 1,66 vez |
| Bench com vsync desligado | 543 quadros por segundo sem textura e 554 com textura |

O limiar de 0,008 está acima do ruído de dithering da tela, que é de 1/255. A diferença de 543 para
554 quadros por segundo fica dentro do ruído da medida, então a textura não é ganho de velocidade: o
ganho é de leitura do terreno, que é o que a faixa medida mostra.

A captura de referência é `capturas/textura.png`, e o par antes e depois sai de
`--shot=capturas/textura.png` com `--shot=build/textura_sem.png --sem-textura`.
