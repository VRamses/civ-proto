# Identidade dos líderes: cor, emblema e retrato desenhados em código

Os oito rivais já tinham dono, povo e perfil (documento 34). Faltava o que o jogador vê: uma
cor por povo, um emblema por povo e um retrato para a tela de diplomacia. A regra do projeto é
que arte não entra como arquivo: nada de sprite, nada de textura, nada de fonte de ícone. Tudo
aqui é geometria desenhada pelas primitivas do `CanvasItem` (`draw_polygon`, `draw_polyline`,
`draw_arc`, `draw_circle`, `draw_line`, `draw_rect`), com parâmetro de raio, de traço e de cor.

Este documento registra as decisões, as contas e o que não foi feito.

## 1. O contrato

- **Sem imagem.** Os três arquivos novos são GDScript puro. Não existe `.png`, `.svg` nem
  atlas na entrega, e o emblema amplia e reduz sem borrar porque é vetor de verdade.
- **Cor como dado, não como código.** A cor mora no líder, em `data/sim/lideres.json`, e a
  tela só desenha. Trocar a paleta é editar dado, não script.
- **Nenhuma cor escolhida por gosto.** Cada cor tem o papel declarado e o contraste medido
  contra `#242A31`, o cartão do jogo. A conta é a da WCAG 2.x que o projeto já usa em
  `tools/teste_acessibilidade.gd`: lineariza canal, soma `0.2126 r + 0.7152 g + 0.0722 b` e
  compara `(claro + 0.05) / (escuro + 0.05)`.
- **Cor nunca é o único portador.** Emblema, adorno, silhueta e nome do povo são únicos por
  líder, e as provas automáticas recusam repetição de emblema, de adorno ou de silhueta
  justamente para que a cor não seja a única diferença entre duas civilizações.
- **Forma também é dado.** Além da cor, cada líder aponta para uma silhueta de busto, então a
  variação entre povos não depende do desenho estar certo num dia e errado no outro.

## 2. Os cinco campos novos do líder

Todos obrigatórios, todos conferidos por `tools/validar.gd`.

| Campo | Tipo | Vocabulário | Quem lê |
|---|---|---|---|
| `cor` | texto, `^#[0-9A-F]{6}$` | hexadecimal maiúsculo | retrato, emblema, futura HUD |
| `papel_cor` | texto | `texto`, `marca` | validador e vitrine (define o limite de contraste) |
| `emblema` | texto | as 8 formas de `scripts/ui/emblema.gd` | emblema, medalhão do retrato |
| `adorno` | texto | os 8 adornos de `scripts/ui/retrato.gd` | retrato |
| `silhueta` | texto | as 8 silhuetas de `scripts/ui/retrato.gd` | retrato |

Os campos ficam nas linhas 6 a 10 de cada objeto (Egito 6 a 10, Roma 29 a 33, Maias 52 a 56,
Estados Unidos 75 a 79, Portugal 98 a 102, Índia 121 a 125, Inglaterra 144 a 148, Brasil 167 a
171 de `data/sim/lideres.json`). O `id`, o `nome` (o povo), o `titulo` (o líder) e o resto do
perfil não mudaram.

O quinto campo é o que responde à objeção "os oito líderes são a mesma pessoa com chapéu
diferente": adorno muda o que está **em cima** da cabeça; silhueta muda a **cabeça e o busto**,
que é o que se reconhece a 96 px e o que continua reconhecível sem cor nenhuma.

### Por que o papel é dado e não dedução

O papel existe porque a mesma cor pode ser usada de dois jeitos: tinta de texto, que precisa de
4,5:1, ou marca gráfica (emblema, barra, ponto de mapa), que precisa de 3:1. Uma cor de 3,9:1
serve como marca e não serve como texto, e sem o campo a tela não teria como saber o que o
autor da paleta prometeu. Com o campo, o validador cobra o limite certo e ainda recusa a
mentira na outra direção: cor acima de 4,5:1 declarada como "marca" vira erro, porque o papel
declarado estaria subestimando o que a cor aguenta.

## 3. A paleta, com a conta na mesa

Fundo medido: `#242A31`, luminância `0.022527`. Para o papel `texto` a cor precisa de
luminância maior ou igual a `0.274`; para o papel `marca`, maior ou igual a `0.166`. As oito
cores passam com folga no papel declarado:

| `id` | Povo | Cor | Matiz | Papel | Contraste no cartão | Contraste no medalhão | L* |
|---|---|---|---|---|---|---|---|
| `rainha_do_rio` | Egito | `#45C4C0` | 178,1 | texto | 6,83:1 | 7,63:1 | 72,6 |
| `general_de_ferro` | Roma | `#CF5F5A` | 2,6 | marca | 3,75:1 | 4,33:1 | 54,2 |
| `guardia_do_bosque` | Maias | `#4CB97C` | 146,4 | texto | 5,88:1 | 6,62:1 | 67,8 |
| `senhora_das_estradas` | Estados Unidos | `#6E9FE4` | 215,1 | texto | 5,33:1 | 6,02:1 | 64,7 |
| `mestre_dos_astros` | Portugal | `#A68CE6` | 257,3 | texto | 5,18:1 | 5,86:1 | 63,8 |
| `arauto_do_templo` | Índia | `#DE8F49` | 28,2 | texto | 5,60:1 | 6,34:1 | 66,3 |
| `forjador_do_vale` | Inglaterra | `#B96BA6` | 314,6 | marca | 3,94:1 | 4,52:1 | 55,7 |
| `patrono_das_artes` | Brasil | `#D8C468` | 49,3 | texto | 8,28:1 | 9,14:1 | 79,1 |

A coluna "medalhão" é o pior fundo do retrato: o disco escuro `#16191F` misturado com 8 por
cento da própria cor escurecida, que é onde o emblema é desenhado. Ele é mais escuro que o
cartão, então medir nele é o teste difícil, e todas as oito passam de 3:1 nele também.

### Por que cada cor

- **Egito, `#45C4C0`.** Turquesa de faiança, o esmalte dos amuletos e das paredes de faraó.
  Matiz 178 é azul-esverdeado, longe do jade maia (146) e do azul da união (215).
- **Roma, `#CF5F5A`.** Vermelho pompeiano, o do afresco e do manto. É cor de marca e não de
  texto porque, para chegar a 4,5:1, o vermelho teria de clarear até virar rosa e perder o
  barro romano. Fica em 3,75:1, honestamente declarada como marca.
- **Maias, `#4CB97C`.** Jade, a pedra da máscara de Pakal e do machado ritual. Verde é a cor
  mais óbvia para o povo da floresta, e o `id` é `guardia_do_bosque`.
- **Estados Unidos, `#6E9FE4`.** Azul da união da bandeira, sem o vermelho de guerra, porque o
  perfil do povo é expansão sem conquista (militar 3).
- **Portugal, `#A68CE6`.** Violeta astral, a cor do céu das cartas de marear. Ciência 9 e o
  ofício da navegação por estrela pedem uma cor que não é de terra.
- **Índia, `#DE8F49`.** Açafrão, cor de pano e de coluna de Ashoka. É o tom mais quente da
  paleta, e o matiz 28 é o único laranja.
- **Inglaterra, `#B96BA6`.** Malva vitoriana, o tom do vestido da rainha nos retratos de 1880.
  Como o vermelho de Roma, é marca: 3,94:1.
- **Brasil, `#D8C468`.** Ouro imperial, o da coroa fechada de Dom Pedro II. É a cor mais clara
  da paleta, 8,28:1, e por isso é a que mais se destaca como tinta de texto.

### Cores recusadas, com a medida

As candidatas abaixo foram medidas contra `#242A31` e perderam na conta, não no gosto:

| Cor | Contraste | L* | Papel que sobrava | Por que perdeu |
|---|---|---|---|---|
| `#B23A35` | 2,45:1 | 42,4 | nenhum | vermelho de Roma escuro demais para marca |
| `#D9534F` | 3,65:1 | 53,5 | marca | quase o de Roma, sem ganhar o papel texto |
| `#2E8B57` | 3,41:1 | 51,5 | marca | verde de Maias que não passa em texto |
| `#7A5CD6` | 2,98:1 | 47,8 | nenhum | violeta de Portugal escuro demais |
| `#C86B1E` | 3,85:1 | 55,0 | marca | açafrão queimado, perdia o brilho da Índia |
| `#8E5A8C` | 2,75:1 | 45,6 | nenhum | malva de Inglaterra que sumia no cartão |
| `#2F8F8C` | 3,74:1 | 54,2 | marca | turquesa de Egito perto do jade maia |
| `#1F9E8F` | 4,37:1 | 58,7 | marca | turquesa que ficava a 0,13 do limite de texto |
| `#E8D27A` | 9,60:1 | 84,3 | texto | ouro de Brasil que ofusca o texto do HUD ao lado |
| `#4A6FB5` | 2,92:1 | 47,2 | nenhum | azul dos Estados Unidos escuro demais |

## 4. Distinguir oito povos sem depender só da cor

As oito cores são únicas. Os pares de matiz mais próximos são:

| Par | Distância | Como ainda se distinguem |
|---|---|---|
| Índia / Brasil | 21,1 graus | L* 66,3 contra 79,1, emblema e adorno diferentes |
| Roma / Índia | 25,6 graus | vermelho contra açafrão, L* 54,2 contra 66,3 |
| Egito / Maias | 31,7 graus | turquesa contra jade, L* 72,6 contra 67,8, emblema e adorno diferentes |
| Egito / Estados Unidos | 37,0 graus | turquesa contra azul, L* 72,6 contra 64,7 |

A regra de daltonismo do projeto, escrita em `docs/estudio/02-arte.md` (linha 300), pede
paleta segura para deuteranopia. Um par vermelho e verde nunca é o único sinal: Roma é o único
vermelho e Maias o único verde, e os dois têm 143,8 graus de matiz entre si, L* separado por
13,6 pontos, emblema (`chevron_duplo` contra `barra_e_ponto`), adorno (`coroa_de_louros` contra
`penacho`) e nome escrito embaixo. A prova automática cobra matiz e luminosidade separados
quando a distância de matiz cai abaixo de 20 graus.

## 5. Vocabulário de emblemas

Oito formas fechadas, em `scripts/ui/emblema.gd`. `desenhar(alvo, nome, centro, raio, tinta,
traco)` serve qualquer `CanvasItem`, então o mesmo desenho vale para o nó `Control` e para o
`_draw` de outro nó. Traço padrão de 2 px, e `validar(nome)` recusa nome fora da lista antes de
chegar na tela.

| Nome | Função | Como é desenhado | Por que esse povo |
|---|---|---|---|
| `losango_vazado` | `emblema.gd:87` | quatro pontos cardeais, contorno fechado | o losango da bandeira do Brasil |
| `chevron_duplo` | `emblema.gd:99` | dois V empilhados, meia largura 0,82 do raio | o V da insígnia da legião romana |
| `triangulo_duplo` | `emblema.gd:114` | dois triângulos lado a lado, deslocados 0,44 do raio | as duas pirâmides do Egito |
| `circulo_cortado` | `emblema.gd:129` | anel aberto de menos 52 a 232 graus com a alidade atravessada | o limbo do astrolábio de Portugal |
| `roda_de_quatro` | `emblema.gd:138` | anel com quatro raios e miolo cheio | a roda de Ashoka |
| `cruz_grega` | `emblema.gd:151` | doze pontos, braços iguais de 0,17 do raio | a cruz de São Jorge da Inglaterra |
| `barra_e_ponto` | `emblema.gd:166` | barra de 1,56 por 0,20 do raio e quatro pontos de 0,132 em cima | o numeral nove maia, que conta em barras de cinco e pontos de um |
| `estrela_de_quatro` | `emblema.gd:177` | oito pontos alternando raio cheio e 0,30 | a estrela da união, no oeste que Jefferson comprou |

Duas fraquezas medidas na imagem, que ficam registradas: a `estrela_de_quatro` fica tênue em
32 px porque as pontas côncavas comem a área pintada, e o `triangulo_duplo` em 32 px lê como
zigue-zague antes de ler como duas pirâmides. Nenhuma das duas chega a atrapalhar, porque o
emblema anda junto do nome e nunca é o único portador, mas em 16 px o ideal é usar as duas
formas de traço mais grosso.

## 6. O retrato

`scripts/ui/retrato.gd` desenha um busto **de perfil**, em chapas, nesta ordem: placa de fundo,
roupa, pescoço, cabeça, cabelo, plano lateral do rosto, barba, adorno de cabeça, medalhão.
Perfil e não busto frontal: a primeira versão era frontal, com dois pontos de olho e um traço de
boca, e isso é a linguagem de emoji, não a de um jogo de estratégia. Perfil resolve o problema de
outro jeito, sem inventar olho nenhum, porque o que se reconhece na silhueta é testa, nariz,
queixo, nuca e ombro.

O rosto **não tem olhos nem boca**. A leitura vem de três valores e de uma forma:

| Valor | Cor | Onde |
|---|---|---|
| luz | `#F1E7D6` | frente do rosto: testa, dorso do nariz, maçã, queixo |
| meio | `#CBBAA2` | plano lateral do rosto e pescoço |
| sombra | `#887A68` | sombra sob o maxilar, gola da roupa e contorno do ombro |

As proporções são frações do lado, escritas como constante no alto do arquivo (linhas 17 a 27) e
repetidas aqui, medidas no preset `ereto`:

| Peça | Fração do lado | Em 192 px | Em 96 px |
|---|---|---|---|
| crânio, altura | y 0,196 a 0,502 | 59 | 29 |
| crânio, largura | 0,328 a 0,364 | 63 a 70 | 31 a 35 |
| centro do crânio | (0,470; 0,400) | (90,2; 76,8) | (45,1; 38,4) |
| ponta do nariz | (nariz, 0,388), nariz de 0,572 a 0,676 | 110 a 130 | 55 a 65 |
| queixo | (queixo, 0,466), de 0,552 a 0,650 | 106 a 125 | 53 a 62 |
| lábio | 0,042 atrás da ponta do nariz | 8,1 | 4,0 |
| nuca | (0,312; 0,398) | 59,9 | 30,0 |
| pescoço, largura | 0,170 x pescoço (0,88 a 1,24) | 28,8 a 40,5 | 14,4 a 20,2 |
| pescoço, y | 0,400 a 0,700 | 76,8 a 134,4 | 38,4 a 67,2 |
| gola, y | 0,664 a 0,724 | 127,5 a 139,0 | 63,7 a 69,5 |
| ombro, frente | x de 0,776 a 0,936 | 149 a 180 | 74 a 90 |
| ombro, y | 0,792 a 0,840 | 152 a 161 | 76 a 81 |
| placa, raio do canto | 0,12, cor a 12 por cento, borda de 1 px a 45 por cento | 23 | 11,5 |
| medalhão, centro e raio | 0,795, 0,795 e 0,155 | 152,6 e 29,8 | 76,3 e 14,9 |
| emblema dentro do medalhão | 0,105 | 20,2 | 10,1 |

O contorno da cabeça é público (`contorno_da_cabeca`, linha 295) e sai de 21 pontos de controle
interpolados por Catmull-Rom com 5 amostras por trecho, 105 pontos no total. Com aresta viva,
quinze pontos em 60 px viram uma serra de 1 px, e o rosto parecia recortado com tesoura de
picotar; a primeira captura de perfil tinha exatamente esse bico serrilhado.

O traço é `clamp(lado * 0.011, 1.0, 2.5)`, então a 96 px ele fica em 1,06 px e a 192 px em
2,1 px, sem engrossar a linha pequena nem sumir na grande.

### As oito silhuetas

`SILHUETAS` (linha 37) é vocabulário fechado de oito perfis. Cada um muda onze medidas: escala
da cabeça, largura da mandíbula, projeção do queixo e do nariz, largura e altura do pescoço,
altura da gola, largura e inclinação do ombro, massa de cabelo e massa de barba.

| `silhueta` | Povo | Escala | Mandíbula | Queixo | Nariz | Pescoço | Ombro | Cabelo | Barba |
|---|---|---|---|---|---|---|---|---|---|
| `esguio` | Egito | 1,02 | 0,352 | 0,618 | 0,640 | 0,88 | 0,824 | 0,22 | 0 |
| `marcial` | Roma | 1,16 | 0,462 | 0,650 | 0,676 | 1,12 | 0,936 | 0,44 | 0 |
| `compacto` | Maias | 1,11 | 0,418 | 0,590 | 0,612 | 1,18 | 0,896 | 0,90 | 0 |
| `ereto` | Estados Unidos | 1,06 | 0,372 | 0,566 | 0,588 | 0,96 | 0,876 | 0,56 | 0 |
| `curvado` | Portugal | 1,03 | 0,348 | 0,628 | 0,656 | 0,92 | 0,776 | 0,34 | 0 |
| `sereno` | Índia | 1,13 | 0,430 | 0,552 | 0,572 | 1,04 | 0,824 | 0,26 | 0 |
| `robusto` | Inglaterra | 1,08 | 0,440 | 0,646 | 0,668 | 1,24 | 0,916 | 0,62 | 0 |
| `barbado` | Brasil | 1,04 | 0,396 | 0,578 | 0,600 | 1,00 | 0,804 | 0,50 | 1 |

A variação não é declarada, é medida. A vitrine cobra três provas numéricas do conjunto:

- o par de contornos de cabeça mais parecido, `esguio` contra `curvado`, fica a **3,7 px** de
  distância (mínimo exigido 2,0);
- o par de perfis mais parecido, `esguio` contra `sereno`, difere em **8 das 10 medidas** (mínimo
  exigido 4);
- a faixa de ombro entre os oito é de **30,7 px**, a de gola **11,5 px** e a de massa de cabelo
  **0,68** em 192 px.

E prova a mesma silhueta sem cor: um bloco desenha os oito com `so_silhueta`, em tinta escura
sobre fundo claro, sem placa, sem emblema e sem cor do povo. Se o povo só fosse reconhecível pela
cor, esse bloco seria oito vezes a mesma mancha.

### Por que busto de marfim

O marfim é o mesmo para os oito, e é decisão, não preguiça: inventar tom de pele em código para
oito povos e um líder cada seria uma afirmação que o desenho não tem como sustentar, e o
retrato de camafeu resolve a mesma necessidade (silhueta reconhecível, cabeça, ombro, adorno)
sem essa afirmação. A cor do povo entra na placa de fundo, na roupa, na borda do medalhão e no
emblema, que é onde ela carrega informação de jogo. A variação por povo foi para a forma, que é
onde o desenho consegue ser honesto.

O rosto não tem olho nem boca. Os olhos de elipse e a boca em arco da primeira versão davam aos
oito a cara de boneco de aplicativo; tirando os dois, a face passa a ser volume, e volume é o que
o perfil consegue desenhar de verdade.

### Tamanhos

O mesmo `desenhar` serve 96 px (linha da lista), 128 px (cartão) e 192 px (tela cheia de
diplomacia). A vitrine prova os três: o 192 na coluna de cada líder, o 128 e o 96 no bloco
"tamanhos do retrato" no rodapé. Em 96 px a cabeça tem 29 px de altura, então quem carrega a
identidade nesse tamanho é a cor, o emblema e a silhueta do ombro; o adorno fino, como o
`diadema`, é o primeiro a sumir, e por isso ele nunca é o único portador.

## 7. Adornos de cabeça

Oito, em `scripts/ui/retrato.gd`, com `validar_adorno` recusando nome fora da lista.

| Adorno | Povo | O que é | Função |
|---|---|---|---|
| `veu` | Egito | o nemes: faixa listrada sobre o crânio e duas pontas largas que caem no ombro | `retrato.gd:461` |
| `coroa_de_louros` | Roma | a coroa de folhas do triunfo | `retrato.gd:537` |
| `penacho` | Maias | o leque de penas de quetzal | `retrato.gd:660` |
| `gorro` | Estados Unidos | o gorro frígio, símbolo de república | `retrato.gd:602` |
| `chapeu_de_aba` | Portugal | o chapéu de caçador dos retratos de Sagres | `retrato.gd:633` |
| `turbante` | Índia | o pano enrolado, com nó e ponta caída | `retrato.gd:576` |
| `diadema` | Inglaterra | o aro baixo com três contas do retrato oficial | `retrato.gd:560` |
| `coroa` | Brasil | a coroa fechada imperial, com arcos, globo e cruz | `retrato.gd:499` |

Todos são desenhados para a cabeça de perfil: o adorno nasce atrás do plano do rosto e cresce
para trás e para cima, senão ele cobre justamente o nariz e o queixo, que são as duas medidas que
fazem o povo ser reconhecível. Foi o que aconteceu com a primeira versão do `veu` e da
`coroa_de_louros`: os arcos passavam pela frente do rosto e apagavam o perfil.

`elmo` foi desenhado na primeira versão e ficou de fora do vocabulário: os oito líderes
aparecem em traje de corte, não em batalha, e o elmo escondia a silhueta da cabeça justamente
no tamanho de 96 px, que é onde o retrato precisa continuar legível. O nome não existe na
lista, então o dado não pode apontar para ele sem o validador recusar.

## 8. Prova automática

### Vitrine, `tools/vitrine_identidade.gd`

Monta uma tela de 1600 por 900 com os oito líderes lado a lado (retrato de 192 px, nome,
título, emblema de 32 px, amostra da cor, hexadecimal e o contraste medido), mais o rodapé com
os tamanhos de 128 e 96, o bloco de silhuetas sem cor, os oito adornos e o vocabulário de
emblemas, e salva `build/identidade.png` por `Viewport.get_texture().get_image().save_png()`. A pasta
`build/` é gerada e está fora do versionamento, então quem clona o repositório não tem esse PNG: ele
sai de novo a cada execução do comando abaixo. Roda as 32 provas antes de capturar, imprime `ok` ou
`FALHA` linha a linha e fecha com `provas: N | falhas: M`, que também aparece no rodapé da imagem.

Comando e saída de hoje (`$godot` é o executável do Godot 4.7.2, o mesmo que o `rodar_testes.cmd`
resolve sozinho):

```
& $godot --path . --script res://tools/vitrine_identidade.gd
provas: 32 | falhas: 0
vitrine: build/identidade.png erro=0 tamanho=1600x900
```

A última linha está escrita relativa à raiz do projeto: o script imprime o caminho absoluto da máquina
que rodou, e caminho de máquina não serve de prova em outra. O arquivo é o `build/identidade.png` da
raiz, que a execução acima acabou de criar.

As provas cobrem: oito líderes; nenhum campo de identidade faltando; oito cores únicas; papel
no vocabulário; oito emblemas distintos e todos no vocabulário; oito adornos distintos e todos
no vocabulário; oito silhuetas distintas e todas no vocabulário; contraste de cada cor no papel
declarado; conjunto de texto passando em 4,5:1; conjunto de marca passando em 3:1; nenhuma marca
chegando a 4,5:1; cada cor passando dentro do medalhão; par de matizes mais próximo acima de 20
graus; nenhum par dependendo só da cor; a roupa de cada povo passando em 3:1 contra a própria
placa; oito títulos distintos; pior contraste da paleta em 3,75:1; e quatro provas de forma
(contorno de cabeça, medidas que diferem, faixa de ombro e de gola, faixa de massa de cabelo).

### Validador, `tools/validar.gd`

O esquema `data/schema/v2.json` ainda não declara os cinco campos, e sem isso o validador
trataria `cor`, `papel_cor`, `emblema`, `adorno` e `silhueta` como campo desconhecido,
imprimiria `AVISO` e não conferiria nada. Enquanto o esquema não muda, o validador **injeta** as
cinco regras na memória (linhas 87 a 103) e roda as contas de identidade (linhas 291 a 341):
unicidade de cor, contraste no papel declarado, marca que não alcança 4,5:1, contraste no disco
do medalhão, unicidade de emblema, de adorno e de silhueta, e matiz contra luminosidade. O
relatório avisa que a conferência é injetada (linhas 384 a 403).

Prova de que a conferência morde: trocando a cor do Egito por `#2F5A58` no dado, o validador
responde

```
ERRO  lider rainha_do_rio: cor #2F5A58 com 1.88:1 no papel texto, minimo 4.5:1
ERRO  lider rainha_do_rio: cor #2F5A58 com 2.21:1 no disco do medalhao, minimo 3.0:1
RESULTADO: 2 erro(s), 0 aviso(s)
```

e sai com código 1. Com o dado correto:

```
validador de dados v2
tecnologia: 30 itens
edificio: 24 itens
unidade: 20 itens
lider: 8 itens
nota: o esquema ainda nao declara cor, papel_cor, emblema, adorno e silhueta do lider;
      as cinco regras e as contas de contraste foram conferidas aqui na memoria.
RESULTADO: ok, 0 aviso(s)
```

### O que a suíte diz, e uma falha que não é minha

`cmd /c rodar_testes.cmd` hoje termina com `suites com falha: 1`:

- `teste_diplomacia`: 8 falhas, todas `campos exatos do lider`, porque
  `tools/teste_diplomacia.gd` (linha 12) tem a lista `CAMPOS_DO_LIDER` fechada nos sete campos
  antigos. O conserto é de uma linha, em arquivo fora do meu escopo: acrescentar `"cor"`,
  `"papel_cor"`, `"emblema"`, `"adorno"` e `"silhueta"` na constante.

A falha de `teste_acessibilidade` que existia na rodada anterior (`painel @Panel@89 sai da tela`)
desapareceu: era o HUD, que outro agente estava reescrevendo, e o conserto dele chegou. Não tem
nada a ver com este trabalho.

## 9. O que ficou feio na imagem e o que mudou

### Primeira rodada: o retrato frontal foi recusado

A primeira versão era um busto **frontal**, camafeu de marfim, com dois pontos de olho, um traço
de boca e um adorno de cabeça por povo. A revisão do `lead` recusou com três frases que valem
como especificação: "os oito líderes são a mesma pessoa com chapéu diferente"; "busto frontal com
dois pontos e um traço é a linguagem de emoji, não de jogo de estratégia"; e "falta massa e
plano". Estava certo. O busto de frente obriga a desenhar olho e boca, e olho e boca em código,
sem referência, viram emoji. A ordem foi refazer em três quartos ou perfil, sem olhos e sem boca,
com três tons e variação de forma por povo.

### Segunda rodada: perfil

O que mudou de fato, e o que cada captura ampliada mostrou de errado antes de mudar:

- **dois pontos e um traço** saíram. O rosto passou a ter só contorno, plano lateral e sombra,
  e a leitura vem da silhueta.
- **bico serrilhado.** O primeiro perfil usava quinze pontos com aresta viva e, em 192 px, a
  linha do nariz virava uma serra de 1 px. Virou contorno de 21 pontos com Catmull-Rom e 105
  amostras.
- **focinheira.** A sombra do queixo era uma faixa escura atravessada embaixo da boca, e lia como
  focinheira de cachorro. Virou plano lateral do rosto, que é o volume de trás da face.
- **olho falso.** A orelha, desenhada como elipse com buraco, ficava no meio do marfim e lia como
  olho fechado. A orelha saiu: no perfil de camafeu ela não é necessária, e o cabelo cobre o
  lugar dela.
- **cabeça pequena.** A cabeça ocupava 0,40 do lado e o busto parecia um corpo com cabeça de
  boneco. Cresceu 8 por cento (escala de 1,02 a 1,16) e agora tem 59 px de altura em 192 px.
- **oito iguais.** A variação de forma existia, mas era de 9 px no nariz, invisível na fila. A
  faixa do nariz foi para 20 px (0,572 a 0,676) e a da mandíbula para 0,348 a 0,462.
- **pescoço chapado.** O pescoço tinha o mesmo marfim claro do rosto e lia como coluna. Passou a
  ser marfim meio, com faixa de sombra logo abaixo do maxilar, que é onde a luz realmente cai.
- **cabelo anelar.** O cabelo era um arco de traço e parecia aro de capacete. Virou massa cheia,
  com borda de fora e linha de testa, e a massa varia de 0,22 (Egito) a 0,90 (Maias).

### O que continua ruim, sem enfeitar

O desenho melhorou e **não está bom**. Olhando a fila de oito em 192 px ampliada, o que ainda
atrapalha:

- **os oito ainda não são oito pessoas.** A diferença de forma é real e medida (3,7 px no
  contorno mais parecido, 8 de 10 medidas no par mais próximo), mas na leitura rápida o que se vê
  é a mesma cara de marfim com adereços diferentes. O que resolveria é o que o código não tem:
  modelagem com plano de luz de verdade, ou desenho de artista;
- **o plano lateral do rosto lê como faixa vertical**, não como maçã do rosto arredondada, porque
  é um polígono de dez pontos e a fronteira entre luz e meio é dura;
- **o cabelo lê como capuz** em quatro dos oito, principalmente Egito e Portugal, onde a massa
  acompanha o crânio de perto demais;
- **o pescoço é reto** e a passagem para a gola é um degrau;
- **o busto é uma capa triangular**: o ombro da frente e o de trás descem para os cantos e o
  conjunto lê como poncho, não como roupa com volume;
- **em 96 px o nariz quase desaparece** e sobra uma cabeça oval; o que segura a identificação
  nesse tamanho é a cor e o emblema;
- **a linguagem geral é de mascote geométrico**, não de retrato de jogo de estratégia. O padrão
  que o dono do projeto citou como referência não se alcança com polígono de dez pontos e três
  valores.

Registro isso porque a instrução foi dizer a verdade em vez de declarar pronto. O que está
entregue é um retrato de perfil legível, com três valores, oito silhuetas fechadas, provas
numéricas de que as silhuetas diferem e funcionamento em 96, 128 e 192 px. Não é um retrato de
arte.

Também continuam fracos, da rodada anterior e sem mudança: as pontas do `veu` egípcio ainda
lembram aba de gorro em 96 px; a `estrela_de_quatro` some em 32 px e o `triangulo_duplo` lê como
zigue-zague nesse tamanho; e na vitrine a faixa entre o texto da coluna (y 530) e o risco da
seção (y 604) fica vazia.

## 10. O que eu não fiz

- **Não gerei modelos nem imagens em Blender.** O pedido chegou junto com a recusa da imagem, e
  ele conflita com o contrato de arte em vigor deste projeto: `docs/estudio/02-arte.md` fixa
  desenho em código, sem sprite e sem textura, e o `lead` repetiu essa regra no briefing
  ("nenhum sprite, nenhuma textura"). Renderizar busto no Blender e salvar PNG produz exatamente
  sprite e textura, e ainda exige arquivo novo fora do meu escopo (`assets/`), importação com
  configuração de filtro, e troca do caminho de desenho do `retrato.gd` por `TextureRect`. Não é
  ajuste de desenho: é troca de pipeline de arte. Quem decide é o `lead`, com o dono do projeto.
  O que a decisão precisa cobrir: (a) reescrever a regra de arte em `docs/estudio/02-arte.md` para
  permitir imagem importada só nos retratos; (b) definir tamanho e formato de exportação (um PNG
  por líder em 384 px, reduzido por filtro linear para 192, 128 e 96, com margem para o medalhão);
  (c) importar com `Filter` linear e `Mipmaps` ligado, senão o 96 px fica serrilhado; (d) decidir se
  o emblema, a placa e o medalhão continuam em código por cima da imagem, que é o que preserva a
  paleta medida e o contraste já provado; (e) reescrever a prova de silhueta da vitrine, que perde
  o sentido se o retrato deixa de ser procedural. Enquanto essa decisão não existe, o caminho
  procedural fica como entrega, e o desenho é o que está descrito na seção 9.
- Não declarei os cinco campos em `data/schema/v2.json`: arquivo fora do meu escopo. Enquanto
  isso, a injeção de regras em `tools/validar.gd` (linhas 87 a 103) precisa ficar; quando o
  esquema declarar, ela pode sair e o validador continua igual.
- Não consertei `tools/teste_diplomacia.gd` (linha 12), fora do escopo, e por isso a suíte
  termina com 8 falhas de `campos exatos do lider`. O conserto é acrescentar os cinco nomes na
  constante `CAMPOS_DO_LIDER`.
- **Não liguei o retrato no cartão de diplomacia** nesta rodada: `scripts/hud.gd` e
  `scripts/ui/tokens.gd` estavam sendo editados por outro agente. A ligação foi feita depois e está
  na seção 11.
- Não ensinei `scripts/sim/jogo.gd` a carregar os campos novos: `_carregar_lideres()` (linhas
  2343 a 2370) copia só os campos que conhece e `lideres_para_escolha()` (linhas 2394 a 2403)
  devolve só `id`, `nome` e `titulo`. Para a HUD desenhar cor e emblema, essas duas funções
  precisam passar `cor`, `papel_cor`, `emblema`, `adorno` e `silhueta`.
- Não testei o retrato dentro da linha da lista de verdade, só no bloco de tamanhos da vitrine.
- Não mexi em `docs/estudio/02-arte.md`, que já fixa a regra de valor e a paleta segura para
  daltonismo, nem nos outros documentos numerados.

## 11. A placa na tela de diplomacia

O dossiê era a única tela de personagem sem cara: o painel abria com o nome do povo em texto e
nada de quem fala. Desde 06/12/2026 ele abre com uma **placa de papel ao lado do cartão**, do lado
da cortina que sobra, com o retrato de 168 px, o emblema do povo em tinta no canto de baixo e o
nome do povo em caixa alta embaixo.

As decisões, e o que cada uma recusa:

- **A placa é irmã do cartão, não filha.** Ela nasceu filha e a prova de acessibilidade recusou:
  o cartão fica centralizado, então a placa herdava um `x` local negativo (`-192`) e caía fora do
  "todo painel cabe na tela lógica". Como irmã, ancorada no centro com o mesmo recuo, ela mede
  `x` 8 a 192 na tela de 1600, com os 8 px de vão que a constante pede, e o topo acompanha o topo
  do cartão.
- **O PNG entra cru.** A primeira versão passou pelo `RETRATO.desenhar`, que é o desenho pequeno:
  o medalhão escuro de 176 px cobria metade do rosto e a placa tingida com a cor do povo virava um
  halo verde atrás do retrato. A placa usa `draw_texture_rect_region` com o recorte de 6% na
  esquerda e 86% de largura, sem tint e sem medalhão.
- **Nada de campo colorido atrás.** Um `draw_rect` com a cor do povo misturada no papel foi medido
  em 67,1 de saturação (contra 40 a 60 do R9) e lia como negativo de foto. A placa é só papel, e a
  cor do povo aparece na régua de 2 px e no nome.
- **A legenda diz o povo, não o líder.** O título do cartão já escreve "Egito" e o subtítulo já
  escreve o nome do líder, então a legenda da placa repete o povo de propósito: numa tela com oito
  povos, o rosto serve para reconhecer o povo, e o nome do líder está a 200 px de distância. A
  prova mede os dezesseis nomes com a fonte da legenda: o mais largo, "Estados Unidos", ocupa
  115 px dos 149 px disponíveis.

A saturação medida na tela, com o retrato composto sobre o papel, fica entre **40,0 e 58,3** nas
dezesseis placas, dentro dos 40 a 60 do R9. A armadilha está registrada em
`31-sistema-de-arte.md` §8: medir o PNG solto, com o alfa lido como preto, dá 11 a 17 e faz a
placa parecer fora do registro sem estar.

O que a prova automática confere (`scripts/main.gd`, bloco 1b do autoteste de diplomacia): a placa
aparece, escreve o povo em caixa alta, acha o PNG do líder, encosta no topo do cartão, para 8 px
antes dele, cabe na tela e não recebe `segredo`, `eixos` nem `promessa` na identidade. O que ela
não prova é gosto: os dezesseis retratos continuam sendo estênceis de dois tons, e o desenho do
rosto de cada um é trabalho de arte, não de layout.

### O gênero do líder, e a conta de quem fala

O dossiê fala do líder em terceira pessoa, e o catálogo tem três rainhas. Até 06/12/2026 a tela
escrevia "OPINIÃO DELE SOBRE VOCÊ", "Ele pede:" e "Ele ainda guarda um segredo." para as dezesseis,
inclusive para Hatshepsut, que aparece no cartão com o título "Rainha do Nilo". O retrato e o texto
se contradiziam na mesma tela.

O campo `genero` entrou em `data/sim/lideres.json` com duas letras, `m` ou `f`, declarado em
`data/schema/v2.json` como lista fechada. **O id não serve de pista**, e é isso que torna o campo
necessário: `senhora_das_estradas` é o Thomas Jefferson e `forjador_do_vale` é a Rainha Vitória, de
modo que qualquer heurística pelo id erraria nos dois sentidos. A prosa do segredo já concordava
antes do campo existir ("Ela esconde ... dela"), então o dado novo descreve a mesma pessoa que o
texto já descrevia, e a prova confere isso nos dezesseis.

Quem lê o campo é `scripts/sim/diplomacia.gd`, em quatro funções puras:

| função | devolve | onde entra |
|---|---|---|
| `ele(genero)` | "Ele" / "Ela" | começo de frase: "Ela ainda guarda um segredo." |
| `o_ele(genero)` | "ele" / "ela" | meio de frase: "Você já está em guerra com ela." |
| `dele(genero)` | "dele" / "dela" | posse: "perto da fronteira dela" |
| `genero_de(lider)` | "m" / "f" | lê o campo e cai no masculino quando ele falta |

A HUD não carrega tabela de pronome nenhuma: `_dip_feminino()` lê `_lider_dip["genero"]` e os três
títulos do dossiê, o pedido, o tratado e o segredo saem das mesmas três funções. O parâmetro
`genero := "m"` é opcional em todas elas, então save antigo, sem o campo, abre exatamente como
antes.

Duas decisões de texto que acompanham:

- **A faixa e o preço abrem com maiúscula na tela.** `faixa()` continua devolvendo
  `hostil/cauteloso/neutro/cordial/aliado` em minúscula, porque esse valor é chave de save, de
  `CINCO_FAIXAS` e das provas da simulação. Quem sobe a inicial é a tela, por
  `maiuscula_inicial()`, e `texto_da_opiniao()` usa o mesmo caminho, para a frase falada e a
  escrita não divergirem. O mesmo vale para "Sem custo" e "Custa 20 de ouro".
- **O evento da promessa não concorda com o nome do povo.** "A opinião de Roma subiu" funciona,
  mas o adjetivo concordando com o nome da nação quebraria em "Os Estados Unidos ficou satisfeito".
  A frase é impessoal de propósito: "Você cumpriu a promessa: a opinião de Roma subiu."

A prova de gênero não confia em uma amostra: `tools/teste_diplomacia.gd` roda o dossiê dos
dezesseis líderes em três relações (paz, guerra com trava de tratado e opinião baixa o bastante
para a recusa aparecer escrita) e falha se qualquer frase que fala do líder usar o pronome do outro
gênero, com busca por palavra inteira para "tabela" e "aquela" não passarem por "ela". No autoteste
da cena, `scripts/main.gd` desenha o mesmo dossiê duas vezes trocando só o campo, e exige "OPINIÃO
DELA", "POR QUE ELA PENSA ISSO", "O QUE ELA PEDE", "Ela pede:" no feminino e as quatro formas
masculinas na outra metade.

## 12. O rosto de cada líder, e o teto deste pipeline

Depois da placa, a pergunta que sobrava era se cada rosto podia ganhar desenho próprio pelo mesmo
caminho, sem artista e sem cara de IA. Em 06/12/2026 o caminho foi medido até o fim: dois registros
novos, uma ficha de rosto por líder, e três provas de que o que está no jogo continua saindo igual.

**Os três registros.** `gerar.py` ganhou `--registro selo|chapado|pintado` (mais `--faixas`), que
escolhe como a mesma malha vira imagem. O mesmo líder, `general_de_ferro`, 512 px, 96 amostras:

| registro | o que a imagem mostra | saturação | veredito |
|---|---|---|---|
| `selo` | massa de tinta de dois tons, só silhueta, sem olho nem boca | 34,9 | é o que está no jogo |
| `chapado` | 5 degraus de cor e contorno de tinta, olho de botão, túnica vermelha chapada | 44,2 | manequim de vitrine |
| `pintado` | busto iluminado em fundo preto | 36,9 | busto de cera |

A conclusão não é de paleta, e é isso que a torna definitiva: os dois registros novos **cabem** na
faixa 28 a 68 do jogo, ao contrário dos retratos pintados por difusão, recusados em 104 a 131. Eles
perdem por outra razão: a malha base não tem expressão, então com luz o rosto lê como cera e os
olhos colados leem como botão. O selo não é economia de trabalho, é a única forma que essa malha
sustenta. Prancha: `ferramentas/retratos/saidas/piloto/prancha_registros.png`.

**A ficha de rosto.** `--rosto arquivo.json` e `deformar_rosto()` empurram a frente da cabeça de
escultura por campo gaussiano (nariz, arco, asas, testa, maçã do rosto, mandíbula, queixo, lábios,
órbita, idade). `ferramentas/retratos/piloto_rostos.json` traz três líderes com fichas diferentes
de propósito: `patrono_das_artes` envelhecido e de nariz cheio, `general_de_ferro` aquilino e de
mandíbula estreita, `senhor_do_canal` de nariz longo, boca cheia e queixo forte.

Funciona: a silhueta muda, e muda na direção pedida. Mas o número diz o tamanho do ganho: a 168 px,
o tamanho em que a placa aparece no painel, a silhueta muda em **114, 109 e 119 px de 28.224**, ou
0,4 %, nos três líderes. Abaixo do que um jogador lê. Deformar uma cabeça que já é quase a mesma em
onze dos dezesseis não dá rosto a ninguém: dá o mesmo rosto com o nariz um pouco maior.

**A prova de que nada no jogo mudou.** Renderizar `patrono_das_artes` sem `--rosto` e sem
`--registro` continua produzindo a placa publicada: **0 pixels de diferença** contra
`assets/retratos/patrono_das_artes.png`. As dezesseis placas seguem reproduzíveis byte a byte pela
ficha `ficha.json`, e o piloto vive em `saidas/piloto/`, fora do jogo.

**O teto, dito sem rodeio.** Este pipeline chega ao selo. Rosto individual exige desenhar cada um
(os olhos, a boca, o plano da maçã do rosto), ou sair da malha e gerar a imagem por difusão. O que
os dezesseis têm hoje de identidade é silhueta de ombro, cabelo, barba, adorno e cor de pele, e é o
que o painel de diplomacia mostra de fato.

**O que este parágrafo errou, e o §13 corrige.** Dizer que rosto individual era trabalho de
ilustrador foi impreciso em dois pontos. Primeiro, a alternativa já existia nesta máquina: o SDXL
do `sd-cpp` roda na GPU do dono e gerou os três estudos pintados que aparecem recusados acima.
Segundo, a recusa foi um único número, a saturação de 104 a 131 medida na saída crua, e número de
cor se corrige depois da geração, sem gerar de novo. O §13 mede isso e muda o veredito de lugar.

## 13. O rosto gerado por difusão, medido em placa quadrada

Em 06/12/2026 a rota foi reaberta com uma pergunta diferente da do §12. Não era mais se a cor cabia,
porque cor se trava; era se a identidade do líder sobrevive ao tamanho em que a placa aparece,
168 px, e se o desenho conversa com a placa de hoje.

**A receita, para poder ser repetida.** `D:\IA\sd-cpp\sd-cli.exe` com
`D:\IA\models\juggernaut-xl-v9-Q8_0.gguf` (4,05 GB), 832 por 1216, 30 passos, cfg 6,0, semente fixa
por líder, `--backend diffusion=vulkan0`, na GPU da máquina. Uma imagem leva de 73 a 103 segundos. O
assunto sai do título do líder em `data/sim/lideres.json` mais a ficha visual em `ficha.json`, e
nunca de imagem de entrada: a referência histórica orienta o texto, não entra como img2img. Os
pedidos, as sementes, o sha256 e as medidas de cada imagem estão em
`ferramentas/retratos/saidas/teste-sdxl/piloto/piloto_v3.json`; os roteiros são
`travar_sdxl.py`, `piloto_sdxl.py`, `piloto_sdxl_v2.py`, `piloto_sdxl_v3.py` e
`quadrado_gravura.py`.

**A trava de cor.** `travar_sdxl.py` multiplica a saturação do recorte de 176 por 272 até a média
chegar a 48, dentro da faixa 28 a 68 de `31-sistema-de-arte.md` §9, e mede também a área com
saturação acima de 25 %, que é o que faz a imagem parecer colorida demais.

**Primeira passagem, óleo.** Recorte de 176 por 272, o mesmo do painel:

| líder | saturação crua | travada | área acima de 25 % | segundos | o que a imagem mostrou |
|---|---|---|---|---|---|
| `rainha_do_rio` | 122,0 | 47,6 | 94 % para 14 % | 73,5 | mulher de tranças, sem o véu da ficha |
| `general_de_ferro` | 113,7 | 47,4 | 85 % para 22 % | 73,7 | senador velho, sem a coroa de louros |
| `pai_dos_pobres` | 95,9 | 47,9 | 85 % para 23 % | 74,1 | chapéu de feltro, bigode e terno, o mais próximo |

A cor deixou de ser objeção: os três entraram na faixa e o óleo continuou lendo como óleo. O
problema mudou de lugar: quem identifica o líder na placa pequena não é o rosto, é o adorno, e o
modelo descartou o adorno em dois dos três.

**Segunda passagem, adorno na frente do pedido.** Abrir a frase pelo adorno não resolveu: o véu
virou turbante com ornamento (`rainha_v2`, 110,3 travada em 47,5) e a coroa de louros desceu para a
roupa (`general_v2`, 111,4 travada em 47,5). O terceiro teste, trocando óleo por gravura a buril,
foi o primeiro que segurou o adorno na cabeça (`general_gravura`, crua em 68,7, travada em 47,5).

**Terceira passagem, gravura de perfil.** Com o adorno abrindo o pedido e o estilo em gravura:

| líder | saturação crua | travada | segundos | o que a imagem mostrou |
|---|---|---|---|---|
| `rainha_do_rio` | 69,2 | 47,6 | 78,2 | tocado alto com uraeus e véu, reconhecível a 168 px |
| `general_de_ferro` | 76,2 | 47,8 | 79,6 | perfil com coroa de louros, o desenho clássico |
| `pai_dos_pobres` | 74,2 | 47,6 | 90,1 | chapéu de aba, bigode fino, terno |

O número que explica por que a gravura é a rota: ela nasce em 69 a 76 de saturação, contra 96 a 122
do óleo, então a trava quase não tem o que corrigir e não briga com o desenho. E a linguagem combina
com a placa de hoje, que é traço de tinta em duas cores.

**A placa é quadrada, e isso muda o arquivo.** `retrato.gd` linha 137 desenha lado por lado, com
recuo de 2 % e o medalhão do emblema por cima do canto. O PNG do jogo é 512 por 512, não 2 por 3,
então `quadrado_gravura.py` corta o render de 832 por 1216 em quadrado, trava a cor e reduz a 512.

**A prova na tela de verdade.** Troquei os três PNGs em `assets/retratos`, rodei
`Godot --headless --path . --import` (sem o reimport o Godot serve a textura velha do cache) e
capturei `--diplomacia` em 1600 por 900: `capturas/diplomacia-gravura.png`, `erro=0`. A placa da
Hatshepsut aparece com o tocado, o medalhão por cima do canto e o texto do painel intacto. Depois
`git checkout -- assets/retratos` mais `--import`, e a recaptura voltou byte a byte a placa
publicada, sha256 `764ef15`, ou seja, o jogo continua com o selo.

**O custo dos dezesseis.** Oitenta segundos por imagem em média, cerca de 21 minutos de GPU, mais
dezesseis pedidos escritos à mão a partir do título e da ficha de cada um. A GPU não é o gargalo; o
gargalo é escrever o pedido e conferir o adorno em cada placa, porque o modelo erra justamente o
adorno quando ele não abre a frase.

**O que fica em aberto.** A escolha é de gosto e é do dono: trocar dezesseis selos por dezesseis
gravuras geradas, ou manter o selo. Duas ressalvas honestas antes da escolha: os líderes do jogo
têm nome histórico real, então a gravura vira semelhança de pessoa real, e a consistência de estilo
entre dezesseis imagens geradas uma a uma só se prova gerando as dezesseis.

## 14. A cara do jogador entra no dossiê (09/12/2026)

O dossiê abria com **uma** placa, a do outro povo, e essa assimetria tinha um efeito que só apareceu
quando o dono jogou: escolher o líder na tela de partida mostrava um retrato, e a partida nunca mais
mostrava aquele rosto. O jogador negociava com a Hatshepsut de frente e negociava consigo mesmo sem
cara nenhuma na tela. A correção é a placa espelhada à direita do cartão, e ela é simétrica de
propósito: dois iguais negociando, não um painel de leitura sobre o outro.

O que entrou, e por quê:

- **Espelho de verdade, não uma segunda placa desenhada por conta própria.** A placa do jogador é
  irmã do cartão, igual à do rival, com os mesmos argumentos de `_painel`: o mesmo papel, o mesmo
  raio, a **mesma borda** e a mesma sombra. Ela mede 184 por 226, o retrato mede 168, a régua de
  2 px embaixo recebe a cor do povo do jogador e a legenda fica na mesma altura da outra. Na tela de
  1600 ela ocupa `x` de 1408 a 1592, com os mesmos 8 px de vão que a placa da esquerda guarda do
  cartão, e o topo acompanha o topo do cartão como a outra.
- **Irmã do cartão, de novo.** A placa nasceu filha do dossiê e a prova de acessibilidade reprovaria
  pelo mesmo motivo de 06/12/2026: o cartão é centralizado, então um filho com `x` além da metade da
  tela reprova em "todo painel cabe na tela lógica". Como irmã, o `x` é de tela e a prova fecha.
- **A legenda diz "VOCÊ", não o povo.** A placa da esquerda escreve o povo porque há oito povos na
  mesa e o rosto serve para reconhecer qual deles fala. A da direita escreve "VOCÊ" porque a
  pergunta que ela responde é outra: de quem é este rosto. O nome do povo do jogador já está na
  fita de cima, a 40 px da placa. A palavra é literal no código, não é constante nova, então o portão
  de constantes de arquivo continua medindo 1.207.
- **Humor neutro no rosto do jogador.** O rosto do rival muda com a relação (amigo, desconfiado,
  raiva) porque ele é o outro lendo você. O seu próprio rosto não tem por que mudar de humor quando
  você declara guerra, e a prova fixa isso: com a relação em guerra, a placa do jogador continua
  pedindo o PNG sem sufixo de humor.
- **A identidade passa pelo mesmo filtro.** `main.gd` monta o `visao["lider_jogador"]` com
  `_identidade_do_lider`, que copia exatamente os sete campos públicos (`id`, `nome`, `genero`,
  `cor`, `emblema`, `adorno`, `silhueta`). O `segredo` do líder do jogador não chega ao HUD pelo
  mesmo caminho pelo qual o do rival não chega. O dado vem de `jogo.lider_do_jogador()`, função nova
  em `scripts/sim/jogo.gd` ao lado de `lider()`.

**A prova automática.** O bloco 1c do autoteste de diplomacia soma sete provas: a placa aparece; a
legenda diz "VOCÊ"; o retrato é o do líder do jogador e **não** o do outro povo; o PNG do jogador
existe; as duas placas ficam no mesmo vão de 8 px do cartão; a placa cabe na tela; e o humor dela é
vazio mesmo com a relação em guerra. O autoteste foi de 683 para **690 provas ok, 0 falhas**, e a
bateria de suítes não mudou de tamanho: 33 suítes, 13.410 provas, porque nenhuma prova de suíte olha
esta placa.

**Um defeito que só a captura mostrou.** O cartão de inspeção da casa (`scripts/ui/inspecao.gd`) vive
numa `CanvasLayer` de camada 4, mais alta que o HUD, e com o dossiê aberto ele continuava desenhando
por cima do papel: o ponteiro parado sobre o mapa abria "Casa 16, 14" em cima do texto da negociação.
A correção é no chamador, `_inspecionar` em `scripts/main.gd`: com qualquer tela inteira por cima
(diplomacia, cidade, tecnologia, menu, partida nova, painel de fim) o cartão não abre, em vez de
abrir escondido. A captura seguinte saiu sem ele.

**A prova na tela.** `build/cap_diplomacia.gd` abre a partida, marca contato com o rival, abre o
dossiê e salva a janela de verdade: `build/cap_diplomacia.png`, 1600 por 900, `erro=0`. A folha
lado a lado das duas placas, ampliada duas vezes, é `build/folha_diplomacia.png`. As duas placas
aparecem com o mesmo papel, a mesma borda e a mesma sombra, a da esquerda com o povo e a da direita
com "VOCÊ".

**O que continua ruim, sem enfeitar.** Abaixo de 1600 px de largura a placa da direita sai da tela,
como a da esquerda já saía: o dossiê tem 1200 fixos e o jogo é desenhado para 1600 por 900, não para
outra resolução. A placa do jogador não aparece na tela da cidade nem em lugar nenhum além do
dossiê. O rosto é o mesmo PNG já existente, gerado ou estencilado, então não há arte nova aqui: o
que mudou foi o rosto existir na mesa. E "VOCÊ" é literal, sem variação por gênero nem tradução,
porque o jogo tem um idioma só.


