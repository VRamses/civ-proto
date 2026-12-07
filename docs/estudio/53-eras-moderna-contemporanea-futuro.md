# As eras depois da industrial

> **Decidido e construído em 07/12/2026.** Repositório `VRamses/civ-proto`, branch
> `main`, motor Godot `4.7.2.stable.official.ed1daf0bf`, tudo `--headless`.
>
> **Rodada 48:** o dono perguntou por que o jogo para na idade industrial e mandou
> seguir com a moderna, a contemporânea e o futuro. Este documento responde a
> pergunta (seção 1), mostra o que a extensão exigiu (seções 2 a 6), a medição de
> balance com as eras novas (seção 7) e o que fica em aberto (seção 8).

## 1. Por que a árvore parava na industrial

Nada no motor limitava a árvore. `scripts/sim/tecnologias.gd` não tem lista de eras
escrita à mão: `eras(tecnologias)` devolve as eras na ordem em que aparecem pela
primeira vez no arquivo, e `arvore(tecnologias)` agrupa por era. A tela de pesquisa
desenha uma coluna por item dessa lista. Se amanhã o arquivo tiver doze eras, o
motor devolve doze.

O que parava a árvore eram três coisas fora do motor e uma decisão de escopo:

1. **O vocabulário do contrato.** Em `data/schema/v2.json` a era é um enum fechado
   em cada uma das três entidades que têm era (tecnologia, edificio, unidade).
   `moderna` não estava no enum, então uma tecnologia dessa era era dado inválido.
2. **A faixa de custo.** O custo não é número solto: a regra é `faixa_por: era`, com
   uma faixa por era. Era sem faixa é era sem preço válido, e a industrial fechava
   em 650, então nada podia custar mais que isso sem furar a regra.
3. **O cartão da tela.** O grafo da pesquisa desenha as colunas dentro de um cartão
   de 1440 por 780, com coluna de 248 e vão de 34: as cinco eras mediam 1424 e
   cabiam nos 1440, e a sexta levaria o grafo a 1706. Era um limite de desenho, não
   de dado.
4. **A matriz de conteúdo.** A v1 foi escrita com 30 tecnologias, 25 edifícios e 20
   unidades, e a última era com conteúdo era a industrial. Uma coluna nova sem
   prédio e sem unidade para destravar seria uma coluna de nomes bonitos que não
   mudam o jogo.

Parar na industrial, então, foi uma decisão de escopo herdada da v1, não um limite
técnico. Destravar custava justamente aquelas quatro coisas: enum, faixa, coluna e
conteúdo. As quatro estão feitas.

## 2. As três eras novas

| Era | Tecnologias | Faixa de custo da tecnologia no contrato | Faixa real usada |
|---|---|---|---|
| Moderna | 6 | 660 a 920 | 680 a 875 |
| Contemporânea | 6 | 930 a 1250 | 950 a 1210 |
| Futuro | 6 | 1260 a 1600 | 1280 a 1580 |

**Por que seis tecnologias por era.** A altura do grafo é 612 pixels e cada nó mede
88 com 10 de espaço, mais 20 de cabeçalho: seis nós por coluna enchem a coluna e o
sétimo sai do cartão. As cinco eras antigas já eram seis por era, então a extensão
manteve a regra que o desenho já impunha, em vez de inventar uma coluna mais alta
que o cartão.

**Por que as faixas começam onde a industrial termina.** O custo de tecnologia é
monotônico com a era, e isso é provado em `tools/teste_tecnologias.gd`. A industrial
fecha em 650 no contrato, então a moderna começa em 660, a contemporânea em 930 e o
futuro em 1260. Nenhuma faixa nova encosta no `teto_peca_unica` de 480 dos
edifícios, que continua valendo só para a nave.

**Por que a última era se chama Futuro e não outra coisa.** As outras eras são
períodos históricos com nome próprio; depois da contemporânea não existe nome
fechado, e o dono pediu "o futuro" com essas palavras. O id no dado é `futuro`, sem
acento, como todos os ids.

## 3. A matriz nova

O catálogo saiu de 30 para 48 tecnologias, de 25 para 34 edifícios e de 20 para 26
unidades. Nenhuma linha antiga mudou: os 30 ids de tecnologia, 25 de edifício e 20
de unidade continuam com o mesmo custo, o mesmo `requer` e o mesmo `desbloqueia`.
As contas abaixo são lidas do JSON, não escritas à mão.

### Faixa de custo por entidade, medida no contrato

| Era | Tecnologia | Edifício | Unidade |
|---|---|---|---|
| Moderna | 660 a 920 | 330 a 370 | 250 a 320 |
| Contemporânea | 930 a 1250 | 380 a 420 | 330 a 400 |
| Futuro | 1260 a 1600 | 430 a 470 | 410 a 490 |

Tecnologias novas: 18. Custo real: 680 a 1580.

### As 18 tecnologias novas

| Tecnologia | Era | Custo | Requer | Desbloqueia |
|---|---|---|---|---|
| Motor a Combustão | Moderna | 680 | Máquina a Vapor, Eletricidade | Tanque, Usina Termelétrica |
| Química | Moderna | 705 | Medicina, Pólvora | Infantaria, Hospital |
| Telecomunicações | Moderna | 745 | Eletricidade, Economia Política | Escola Técnica |
| Aviação | Moderna | 785 | Motor a Combustão, Matemática | nada direto |
| Física | Moderna | 830 | Astronomia, Eletricidade | nada direto |
| Propaganda | Moderna | 875 | Nacionalismo, Economia Política | nada direto |
| Computação | Contemporânea | 950 | Física, Telecomunicações | Laboratório |
| Energia Nuclear | Contemporânea | 1005 | Física, Química | Reator Nuclear |
| Satélite | Contemporânea | 1060 | Aviação, Computação | Caça a Jato, Helicóptero |
| Genética | Contemporânea | 1110 | Química, Medicina | nada direto |
| Internet | Contemporânea | 1160 | Computação, Satélite | Arranha-Céu |
| Globalização | Contemporânea | 1210 | Internet, Economia Política | nada direto |
| Robótica | Futuro | 1280 | Computação, Motor a Combustão | Mecha, Domo Habitacional |
| Fusão | Futuro | 1335 | Energia Nuclear, Física | Laboratório Orbital |
| Biotecnologia | Futuro | 1390 | Genética, Química | nada direto |
| Viagem Espacial | Futuro | 1450 | Satélite, Fusão | Porto Espacial |
| Inteligência Artificial | Futuro | 1520 | Computação, Internet | Drone de Combate |
| Colônia Orbital | Futuro | 1580 | Viagem Espacial, Biotecnologia | nada direto |

Seis das dezoito não destravam item nenhum direto, e isso é o contrato da v1
funcionando: Aviação, Física, Propaganda, Genética, Biotecnologia e Colônia Orbital.
Cinco delas são degrau de outra (Aviação abre Satélite, Física abre Computação e
Energia Nuclear, Genética abre Biotecnologia, Biotecnologia junto com Viagem Espacial
abre Colônia Orbital, que é folha final da árvore). A sexta, Propaganda, não abre
tecnologia nem item: é degrau de custo e de era dentro do ramo de cultura e
nacionalismo, e existe para o ramo não virar um atalho barato até Computação.

### Os 9 edifícios novos

| Edifício | Era | Custo | Rendimento | Manutenção | Tecnologia |
|---|---|---|---|---|---|
| Usina Termelétrica | Moderna | 340 | ouro 1, produção 5 | 1 | Motor a Combustão |
| Hospital | Moderna | 350 | ciência 2, felicidade 3 | 1 | Química |
| Escola Técnica | Moderna | 365 | ciência 5, cultura 1 | 1 | Telecomunicações |
| Laboratório | Contemporânea | 390 | ciência 5, cultura 1 | 1 | Computação |
| Reator Nuclear | Contemporânea | 405 | ouro 2, produção 5 | 1 | Energia Nuclear |
| Arranha-Céu | Contemporânea | 420 | ouro 4, felicidade 2 | 1 | Internet |
| Laboratório Orbital | Futuro | 440 | ouro 2, ciência 5 | 1 | Fusão |
| Domo Habitacional | Futuro | 455 | produção 2, felicidade 4 | 1 | Robótica |
| Porto Espacial | Futuro | 470 | ouro 3, ciência 1, produção 4 | 1 | Viagem Espacial |

O Domo Habitacional é o único que rende felicidade alta sem defesa: defesa continua sendo
exclusividade do muro e do quartel, e a prova de `tools/teste_conteudo.gd` confere
isso em todos os 34.

### As 6 unidades novas

| Unidade | Era | Custo | Força | Alcance | Movimento | Manutenção |
|---|---|---|---|---|---|---|
| Tanque | Moderna | 260 | 32 | 1 | 3 | 1 |
| Infantaria | Moderna | 275 | 30 | 1 | 2 | 1 |
| Caça a Jato | Contemporânea | 340 | 36 | 2 | 4 | 1 |
| Helicóptero | Contemporânea | 360 | 34 | 2 | 4 | 1 |
| Mecha | Futuro | 420 | 42 | 2 | 3 | 1 |
| Drone de Combate | Futuro | 450 | 40 | 2 | 4 | 1 |

Nenhuma delas passa de 42 de força, que é o teto que a infantaria de elite do
catálogo antigo já ocupava: a era nova alonga o custo, não explode a escala de
combate. A infantaria se chama `infantaria` e não `fuzileiro` porque `fuzileiro` já
era o id da unidade exclusiva dos Estados Unidos em `unidades-exclusivas.json`: dois
ids iguais em arquivos diferentes quebram a exclusividade sem quebrar o JSON.

### Contagem total por era

| Era | Tecnologias | Edifícios | Unidades |
|---|---|---|---|
| Antiga | 6 | 8 | 5 |
| Clássica | 6 | 4 | 5 |
| Medieval | 6 | 5 | 5 |
| Renascentista | 6 | 5 | 3 |
| Industrial | 6 | 3 | 2 |
| Moderna | 6 | 3 | 2 |
| Contemporânea | 6 | 3 | 2 |
| Futuro | 6 | 3 | 2 |
| **Total** | **48** | **34** | **26** |

A coluna de edifícios cai de 8 na antiga para 3 por era no fim, e a de unidades cai
de 5 para 2. É o desenho do jogo, não uma falta: o começo precisa de escolha curta e
barata para o jogador aprender o que cada prédio faz, e o fim precisa de poucas
peças caras que mudam o número. As três eras novas seguem a mesma proporção da
industrial.

## 4. O que o contrato ganhou

`data/schema/v2.json` mudou em quatro pontos, e só neles:

1. O enum de era das três entidades passou a ter as oito eras, na ordem do tempo.
2. A regra de custo da tecnologia ganhou as três faixas novas: `moderna` 660 a 920,
   `contemporanea` 930 a 1250, `futuro` 1260 a 1600.
3. A do edifício ganhou 330 a 370, 380 a 420 e 430 a 470.
4. A da unidade ganhou 250 a 320, 330 a 400 e 410 a 490.

O `teto_peca_unica` de 480 não mudou: ele continua acima de toda faixa comum de
edifício, inclusive as novas, e continua valendo só para item marcado `peca_unica`,
que hoje é a nave.

**Um defeito que a extensão expôs.** O validador `tools/validar.gd` tem uma lista
própria de eras, `const ERAS`, além do enum do esquema, e ela é quem confere a
regra `era_nao_regride` (uma tecnologia não pode requerer tecnologia de era
posterior). Com o esquema atualizado e a lista do validador não, `validar.cmd`
passou a acusar 13 erros, todos do tipo `requer "eletricidade", de era posterior`:
a era nova não estava na lista, `ERAS.find()` devolvia -1 e todo pré-requisito
antigo virava "posterior". A lista do validador foi para as oito eras e o
`validar.cmd` voltou a `RESULTADO: ok, 0 aviso(s)` com 48 tecnologias, 34 edifícios,
26 unidades, 16 líderes e 8 povos conferidos.

## 5. A tela de pesquisa com oito colunas

O grafo da pesquisa desenha uma coluna por era. Com cinco eras ele media 1424 px e cabia nos 1440
do cartão; com oito ele mede 2270 px, e essa conta é a razão de a tela ter mudado:

```
2 * MARGEM + 8 * COLUNA + 7 * VAO = 2*24 + 8*248 + 7*34 = 2270 px de conteúdo
faixa visível do cartão                                            = 1440 px
rolagem horizontal                                                 =  830 px
```

**Por que a coluna não encolhe.** O grafo já sabia encolher: `_medir()` reduzia a coluna de 248 até o
piso de `COLUNA_MINIMA` (200) e o vão de 34 até `VAO_MINIMO` (24) para caber mais era na mesma
largura. Esse recurso tinha teto, e o teto era seis eras:

```
6 eras no piso:   2*24 + 6*200 + 5*24 = 1368 px   cabe nos 1440
8 eras no piso:   2*24 + 8*200 + 7*24 = 1816 px   passa por 376 px
```

Ou seja, com oito eras nem o piso de 200 resolvia, e descer abaixo de 200 não é opção: a coluna é
quem segura o texto do nó, e o desenho foi feito para nunca encolher a fonte nem cortar nome. A
escolha foi manter a coluna em 248 e dar rolagem horizontal ao grafo.

**Como a rolagem aparece.** A faixa do grafo virou um `ScrollContainer` com a rolagem vertical
desligada (a era mais alta, de seis nós, mede 598 px dentro dos 612 da faixa) e a horizontal em
automático. A barra tem 10 px de altura, fica logo abaixo do grafo e é desenhada com os tokens do
tema, não com o cinza do motor: trilho no `CARTAO_ALTO`, polegar no `CONTROLE` e um degrau acima no
ponteiro. O contraste medido do polegar contra o trilho é 3,31:1, que passa o piso de 3:1 de peça de
interface. A roda do mouse rola para o lado, que é o gesto que o jogador de mouse já tenta.

**Teclado.** O foco continua no grafo inteiro, não em cada nó, então as setas andam de nó em nó sem o
Tab parar em 48 botões. A cada seta o grafo chama `ensure_control_visible` no botão escolhido, e o
`ScrollContainer` rola até ele: medido, escolher o nó da oitava era traz a caixa para 1192 a 1440 com
a rolagem em 806. O `follow_focus` do `ScrollContainer` ficou desligado de propósito: o filho focado
é o grafo inteiro, e com 2270 px ele saltava 830 px para o fim da árvore a cada tecla.

A captura `capturas/tecnologia-oito-eras.png` mostra o resultado numa janela de 1600 por 900: cinco
colunas inteiras, o começo da moderna na beirada, a última linha de nós terminando em 745 e a barra
na faixa de 750 a 759, com nada cortado na vertical.

**O que a prova mede.** `tools/teste_pesquisa.gd` passou de 100 para 121 provas: as três contagens que
mudaram (8 eras, 48 nós e o `6 de 48 concluídas` do rodapé, agora conferidas contra o catálogo
carregado em vez de contra literal, para a próxima era nova não quebrar prova) e dezoito provas novas
da janela, entre elas a largura de conteúdo de 2270 contra 1440 visíveis, o vão maior que zero entre
colunas, a última era terminando exatamente em 2270, a altura de 598, o grafo dentro do
`ScrollContainer`, a vertical desligada, a barra com `max_value` maior que `page`, o contraste do
polegar, a abertura em rolagem zero, a roda rolando para o lado e o nó da oitava era vindo para a
vista.

**Limites declarados.** Cada era nova acrescenta 282 px de rolagem, e a rolagem horizontal absorve
isso. A vertical está desligada por decisão, então uma era com mais de seis tecnologias passaria a
cortar embaixo: se o catálogo crescer em altura, a decisão de rolagem muda junto.

## 6. O que a matriz nova obrigou a corrigir

Cinco invariantes de conteúdo que valiam para a matriz antiga e que a nova furou, e
todas as cinco foram consertadas no dado, não afrouxando a prova:

| Invariante | O que a matriz nova fez | Conserto |
|---|---|---|
| Edifício acima de custo 100 paga 1 de manutenção, o resto paga 0 | os nove novos nasceram com 2 a 4 | todos os nove com 1 |
| Só muralha e quartel têm defesa | o Domo Habitacional nasceu com 4 | Domo Habitacional com defesa 0 e felicidade 4 |
| Unidade civil paga 0 e militar ou naval paga 1 | as seis novas nasceram com 2 e 3 | todas as seis com 1 |
| Só a artilharia atira mais longe do que enxerga | o Drone nasceu com alcance 3 | Drone com alcance 2 |
| O motivo da vitória por ciência cita o tamanho da árvore | `TOTAL_DE_TECNOLOGIAS` dizia 30 | 48, e a prova passou a comparar com a constante |

Também foi preciso declarar arquétipo para todo id novo em duas tabelas que o
desenho usa: `scripts/construcao.gd` (qual dos seis `.glb` de prédio cada um dos
nove usa) e `scripts/modelos3d.gd` (qual das sete formas de unidade cada uma das
seis usa). Nenhum `.glb` novo foi criado: a cidade desenha no máximo três prédios
por cidade e a peça é a mesma, só muda a cor e o tamanho, e as unidades novas
reaproveitam as sete formas que já existiam.

## 7. A medição

O instrumento é o de sempre, `tools/balance.gd`, com a IA do rival comandando os dois lados e as
mesmas sementes do histórico (base 20261201, passo 7, e segundo bloco base 20262101, passo 7). As
três eras novas mudam o catálogo, não a regra da vitória: a meta de ciência continua 14, o teto por
cidade continua 4 e a ciência por turno continua em 1,5 vez. A pergunta da medição é se a árvore de
30 para 48 tecnologias encurtou ou esticou a partida.

Foram dois lotes, porque são dois jogos diferentes no mesmo código:

### Modo de contagem, que é o padrão do jogo

40 partidas, dois blocos de 20 com sementes próprias.

| Medida | Valor |
|---|---|
| Vitórias do jogador e do rival | 20 e 20 |
| Partidas fechadas por cultura | 26 |
| Partidas fechadas por ciência | 14 |
| Partidas fechadas por dominação | 0 |
| Turno mediano | 102 |
| Turno menor, maior e média | 85, 148 e 107,7 |
| Tecnologias do jogador no fim | mediana 13, máximo 14 |

### Modo de obras, a escada Biblioteca, Academia, Nave Espacial

20 partidas com `--construcao`, a mesma escada da rodada 46 e a nave em 400. Aqui "ciência" na saída
do instrumento quer dizer partida fechada pela corrida de obras, e a linha da rodada 46 é a mesma
medição com o catálogo antigo, que é o par honesto para comparar.

| Medida | Rodada 48, 48 tecnologias | Rodada 46, 30 tecnologias |
|---|---|---|
| Partidas | 20 | 40 |
| Vitórias do jogador e do rival | 10 e 10 | 20 e 20 |
| Fechadas pela corrida de obras | 8 | 19 |
| Fechadas por cultura | 12 | 19 |
| Fechadas por dominação | 0 | 2 |
| Turno mediano | 106 | 104 |

### O que os dois números dizem

A partida não encurtou nem esticou de forma material: a mediana foi 102 no modo de contagem e 106 no
modo de obras, contra 104 da rodada 46, e o placar segue empatado em todos os lotes. No modo de obras
a divisão entre corrida e cultura ficou em 8 contra 12 aqui e em 19 contra 19 lá, o que é a diferença
de uma amostra de 20 partidas contra 40 e não uma mudança de regime: a corrida de obras não depende
de era nem de tecnologia nova, ela depende de produção, e a produção não mudou.

O efeito real das dezoito tecnologias novas aparece no fim da partida. Na medição antiga de contagem,
com 30 tecnologias, o jogador terminava com mediana 11 e máximo 13 (`21-relatorio-balance.md`); agora
termina com mediana 13 e máximo 14 no modo de contagem e mediana 14 com máximo 16 no modo de obras,
que é o lote que tem partida de 196 turnos. Ninguém precisa passar da era industrial para vencer,
porque a meta de ciência é 14 e ela cabe inteira nas eras antigas; as eras novas são caminho
alternativo, banco de prédio caro para quem já ganhou a corrida de produção, e o lugar onde a partida
longa gasta ciência em vez de ficar parada.

## 8. O que fica em aberto

- **As eras novas não têm doutrina, evento nem bônus de era próprios.** O jogo não
  tem o conceito de "bônus de era": era hoje é custo e ordem da coluna de pesquisa.
  Se a era nova tiver que mudar número do jogo, é um contrato novo, não um campo.
- **A meta de ciência continua 14.** Ela não acompanhou a árvore de 30 para 48 por
  decisão: quem vence por ciência é quem chega a 14, e a árvore maior só dá mais
  caminho até lá. A seção 7 mede o efeito disso no comprimento da partida.
- **A corrida por obras não olha era nenhuma.** A escada Biblioteca, Academia, Nave Espacial
  continua a mesma da rodada 46, e a nave continua industrial. Se o dono quiser um
  degrau contemporâneo ou de futuro na escada, é a próxima conversa.
- **A era não muda o mapa nem a aparência do mundo.** Terreno, bioma e cor de cidade
  não sabem em que era o jogador está.
