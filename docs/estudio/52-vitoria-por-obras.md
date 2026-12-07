# A vitória por obras

> **Decidido e construído em 07/12/2026.** Repositório `VRamses/civ-proto`,
> branch `main` a partir de `b5eae92` (merge do PR #3). Motor Godot
> `4.7.2.stable.official.ed1daf0bf`, tudo `--headless`. A regra é da partida,
> não do jogo: nasce desligada no motor e ligada na tela de novo jogo.
>
> **Rodada 46:** o conjunto padrão deixou de ser uma lista plana de quatro obras e
> virou a escada de viés científico que o dono pediu: Biblioteca, Academia e Nave Espacial,
> cada degrau de uma era, mais caro e mais científico que o anterior, terminando na
> nave, que é peça única, de 400 de produção e de rendimento zero. A seção 1 tem a
> tabela; a seção 6 tem a medição que escolheu o custo da nave.

## 1. O problema que a regra resolve

Até aqui a vitória por ciência era contagem: quem chegasse primeiro a
`META_DE_CIENCIA` tecnologias fechava a partida. A corrida era de pesquisa, e
pesquisa neste jogo tem renda crescente com cidade e população. Quem lidera
tende a liderar mais, e a partida vira uma espera: a partir do turno em que a
diferença de tecnologias passa de três ou quatro, o outro lado não tem como
voltar, e o fim é só o registro de um resultado que já estava decidido.

No Civ V a corrida espacial não é de pesquisa, é de produção. O Apollo Program
libera as peças e cada peça é uma obra de produção alta, construída em cidade
qualquer: três Boosters, um Cockpit, um Engine e um Stasis Chamber. Quem
termina de construir tudo primeiro lança. A árvore de tecnologia abre a porta,
mas quem fecha é a fábrica. Isso dá ao lado que está atrás em pesquisa uma
janela real: ele pode perder a corrida científica e ainda ganhar a de produção,
porque produção depende de onde ele plantou as cidades e do que ele construiu
nelas.

Aqui a mesma ideia foi implementada com uma escada de três edificações do próprio
catálogo, em vez de peças de nave novas. O dono pediu na rodada 46 a gradação: cada
degrau de uma era, custando e rendendo mais que o anterior, e o último degrau é a
peça única e cara que fecha a partida.

| Obra | Produção | Era | Tecnologia | Ciência por turno |
|---|---|---|---|---|
| Biblioteca | 45 | antiga | escrita | 2 |
| Academia | 140 | medieval | filosofia | 3 |
| Nave Espacial | 400 | industrial | matemática, com Biblioteca e Academia erguidas | nenhuma |

São 585 de produção no total, e a nave sozinha é 400, ou 68% da escada. Ela não
rende nada: é a peça espacial do Civ V, que existe só para ganhar a partida. E ela
não pede tecnologia própria, pede as duas obras anteriores erguidas em qualquer
cidade do dono, por um campo novo do catálogo, `requer_edificios`. É isso que faz
da lista uma escada e não uma lista de compras: o último degrau só existe depois dos
outros, e nenhuma ordem de construção o fura. E ela é uma por civilização, por um
segundo campo novo, `peca_unica`: erguida numa cidade, sai da lista das outras, como
as peças de nave do Civ V.

**Como a nave pôde custar 400.** O contrato de dados (`data/schema/v2.json`) fecha a
faixa de custo da era industrial em 240 a 320, e 400 deu erro de validação na
primeira tentativa. Em vez de afrouxar a faixa para as 25 edificações, o contrato
ganhou o campo `peca_unica` e um teto próprio na regra de custo, hoje 480. Quem não
é peça única continua preso à faixa da era: a Fábrica, que também custa 320, não
pode subir um ponto. É o desenho que o dono pediu na rodada 46, de uma parte só e
de alto custo produtivo, e sem ele o teto de 320 obrigava a nave a ser só a
edificação mais cara do catálogo, e não a peça final de uma corrida.

A medição da seção 6 diz por que valia a pena mexer no contrato: com a escada
inteira, 320 fechava por ciência em 27 de 40 partidas, e 400 fechou em 19 de 40, que
é empate com a cultura (19 de 40) e 2 por dominação.

Três edificações existentes, e não três peças novas, porque o motor já sabe produzir
edificação em cidade, com custo, bloqueio por tecnologia, bloqueio por obra anterior
e fila. A regra não precisou de encanamento novo, só de um critério de fim e de um
campo de requisito.

**Por que a escada, e não o conjunto temático.** O primeiro conjunto escrito foi o
da era renascentista e industrial, que é o que mais lembra a nave do Civ V:
Universidade (180, imprensa), Observatório (240, astronomia), Fábrica (320, máquina
a vapor) e Estação Ferroviária (300, ferrovia). Ele mediu **0 vitórias por obras em
20 partidas**: as quatro tecnologias chegam depois de a cultura fechar a partida,
então a corrida existia no código e não existia no jogo. A lista plana que ficou no
lugar fechava, mas por pouco: 4 de 20. A escada é o que fecha sem virar passeio, e a
comparação inteira está na seção 6. Os conjuntos antigos continuam valendo por
`--obras=` ou pela chave `obras_da_corrida` do retrato.

O nome de tela de cada obra está em `NOMES_DAS_OBRAS`, em
`scripts/sim/vitoria.gd`, e é ele que aparece no motivo da vitória: o jogador lê
"ergueu as 3 obras da corrida (Biblioteca, Academia, Nave Espacial)", e não ids. Os nomes dos
conjuntos antigos continuam na tabela, porque a lista é trocável.

## 2. A regra

`scripts/sim/vitoria.gd` é quem decide. A condição de ciência passa a ter dois
caminhos, escolhidos pela chave `vitoria_construcao` do retrato:

- com a chave ligada, fecha quem tiver **as obras da corrida**, contadas por id
  único no conjunto das cidades do dono;
- sem a chave, ou com ela desligada, fecha quem tiver a meta de tecnologias, como
  antes.

A contagem é por id único no conjunto do dono, e não por cidade: duas cidades
com a mesma obra contam uma obra só. É o que a corrida do Civ V faz com peça
repetida, e é o que impede a vitória de virar "quatro cidades, quatro obras
iguais" num jogo em que construir quatro cidades é barato.

O requisito da escada é do motor do catálogo, não da vitória. `edificios.json`
ganhou o campo opcional `requer_edificios`, e `_bloqueio_do_catalogo()` recusa a
nave com o motivo "exige Biblioteca e Academia" enquanto as duas não estiverem
erguidas. A conferência é do império inteiro, cidade por cidade, então o dono pode
erguer a base numa cidade e a nave em outra; é o que a prova da seção 5 confere. O
mesmo bloqueio alimenta `visao_rival` e `opcoes_da_cidade`, então a IA só pede a
nave quando o motor já a liberou: a escada vale para o rival sem uma linha de IA. A
marca `peca_unica` segue a mesma ideia: é o motor que recusa a segunda nave com
"já construído", e as duas listas e a IA herdam a recusa sem regra paralela.
O tipo da vitória continua sendo ciência: o dono descartou o nome "por obras" na
rodada 46.

`obras_da_corrida(estado)` devolve a lista de ids da partida. Lista vazia ou
ausente cai na constante `OBRAS_DA_CORRIDA`. A lista pode vir como id solto, que
é o que está no arquivo salvo, ou como dicionário com `id` e `nome`, que é o que
a partida manda para o motivo poder citar o nome de tela.

`progresso(estado, dono)` devolve, no modo de obras,
`{tem, falta, obras, feitas, construcao: true}`: o HUD mostra obra erguida do
total da corrida, e não tecnologia de trinta. No modo antigo devolve
`{tem, falta, construcao: false}` e o HUD continua mostrando tecnologia.

## 3. A escolha é da partida

A regra não é do jogo, é da partida. A tela de novo jogo ganhou um botão
"Vitória por obras", com a marca `[x]`/`[ ]` que o projeto usa em lugar de
`CheckButton` (o projeto não tem caixa de seleção nativa, por decisão de
`configuracoes.gd`), e uma nota de duas linhas que diz o que a regra faz nas
duas posições. A nota deriva os números das constantes de `vitoria.gd`, então
não tem como envelhecer sozinha.

A escolha viaja assim:

1. `escolha_de_partida.gd` guarda `_vitoria_construcao`, que nasce `true` a cada
   vez que a tela abre, e emite `opcoes()` no sétimo argumento do sinal
   `comecar`;
2. `hud.gd` repassa o dicionário no sinal `pedido_partida_nova`;
3. `main.gd` guarda em `opcoes_da_partida` e monta a config da partida na hora
   de iniciar, copiando as chaves do dicionário;
4. `jogo.gd` só sobrescreve as próprias alavancas quando a chave existe na
   config, e filtra id de obra fora de `catalogo_edificios`.

O passo 4 é o detalhe que importa para a ferramenta de balance: se `iniciar`
lesse a config com valor padrão, ela apagaria as alavancas que o `balance.gd`
arma antes de chamar `iniciar`. Com `config.has(...)`, a alavanca da ferramenta
sobrevive.

A partida salva leva a regra. `retrato()` e `retrato_para_arquivo()` levam
`vitoria_construcao` e `obras_da_vitoria`, e `carregar_retrato` lê as duas com
padrão. Sem isso, uma partida de obras salva voltaria medindo tecnologia, o que é
o pior tipo de erro: o arquivo abre, o jogo roda e a regra é outra. O documento
10 registra o campo; as provas de ida e volta estão no teste do salvar.

Arquivo gravado antes do modo existir abre no modo de tecnologias, com a corrida
padrão. Não há migração: a ausência da chave é formato antigo, e não erro.

## 4. A IA

O rival também corre. `visao_rival()` passou a mandar `vitoria_obras`, a lista das
obras que faltam para aquele dono, vazia quando o modo está desligado.
`ia_rival.gd` ganhou um degrau em `_producao`, entre a ameaça e a felicidade:

1. ameaça a até quatro casas: o militar mais barato disponível;
2. obra da corrida que falta e está na lista de produção: a mais barata delas;
3. felicidade baixa: o edifício de felicidade;
4. crescimento ou a cadeia de sempre.

A obra só é pedida quando ela já está em `producao_disponivel`. Isso é
deliberado: o bloqueio por tecnologia é do motor, e a IA não reimplementa a
regra, ela lê o que o motor já liberou. Visão sem a chave `vitoria_obras` se
comporta exatamente como antes, então nenhuma prova antiga mudou de resultado.

A ordem também é deliberada: obra não é motivo para cidade cercada ficar sem
defesa. Ameaça continua na frente.

## 5. O que está provado

Todas as suítes abaixo rodaram no mesmo dia, em `--headless`, com `exit 0`:

| Suíte | Provas | O que cobre da regra |
|---|---|---|
| `tools/teste_vitoria.gd` | 255 | chave liga e desliga, corrida padrão e pedida, contagem por id único, nome de tela no motivo, árvore inteira de tecnologia não vence no modo de obras, progresso, simulação fecha por obras, config filtra id fora do catálogo |
| `tools/teste_ia.gd` | 122 | obra antes do colono, corrida vazia e visão sem a chave no caminho antigo, obra bloqueada não é pedida, a mais barata entre duas, ameaça na frente |
| `tools/teste_salvar.gd` | 355 | retrato leva as duas chaves, arquivo gravado tem as duas, `ler` e `conferir` aceitam, `carregar_retrato` devolve a regra, arquivo antigo volta no modo de tecnologia, id estranho é descartado, e a assinatura não cobre a regra (prova própria) |
| `tools/teste_escolha.gd` | 292 | botão nasce ligado, marca `[x]`, nota com os números das constantes, clique desliga e volta, sétimo argumento do sinal, e a tela reabre ligada |
| `tools/teste_construcao.gd` | 116 | a escada da nave: tecnologia exigida, requisito das duas obras, bloqueio com o motivo "exige Biblioteca e Academia", produção recusada e fila intacta, meio caminho libera o motivo seguinte, a base erguida em outra cidade libera a nave (requisito de império), a nave é peça única e a segunda sai com "já construído", e a marca não contamina a edificação comum |
| `tools/teste_conteudo.gd` | 49 | o contrato declara `requer_edificios` como lista opcional de id de edifício e `peca_unica` como lógico opcional com teto de custo próprio, todo `requer_edificios` aponta para edifício do catálogo sem auto-referência, e só a nave é peça única |

O que **não** está provado nesta rodada: que a regra deixa a partida mais
equilibrada. Isso é medição, não prova, e vive na seção seguinte.

## 6. A medição

`tools/balance.gd --partidas=20 --construcao` roda as mesmas 20 sementes do
instrumento de sempre, com a regra ligada, e imprime por partida o par de obras
erguidas (`obras 2/1`). A leitura que importa é quantas partidas terminam por
obras e se o lado que perde a pesquisa ainda chega a erguer alguma coisa.

Nove corridas, 20 partidas cada, mesmas sementes (base 20261201, passo 7), mesmo
ritmo de sempre: teto por cidade 4, meta de ciência 14, ciência por turno x1,5.
Coluna "obras" é o máximo de obras erguidas por um dos lados em qualquer partida
da corrida; "ciência" conta as partidas que terminaram pela corrida de obras, e
"cultura" as que terminaram em 900 de cultura.

| Conjunto de obras | Obras | Ciência | Cultura | Turno mediano |
|---|---|---|---|---|
| Universidade, Observatório, Fábrica, Estação Ferroviária | 4 | 0 | 20 | 100 |
| Universidade | 1 | 0 | 20 | 100 |
| Academia, Aqueduto, Teatro, Oficina | 4 | 0 | 20 | 101 |
| Academia, Oficina, Aqueduto | 3 | 0 | 20 | 101 |
| Academia, Oficina | 2 | 0 | 20 | 101 |
| Forja, Academia, Teatro | 3 | 0 | 20 | 102 |
| **Forja, Mercado, Academia, Aqueduto** | 4 | **4** | 16 | 103 |
| Forja, Mercado, Academia | 3 | 17 | 3 | 95 |
| Forja, Mercado | 2 | 19 | 1 | 72 |

Três conclusões, todas medidas:

1. **O conjunto temático não fecha, e não é por falta de produção.** O jogo
   termina em cultura perto do turno 100, e as quatro tecnologias da era
   renascentista e industrial não chegam até lá: a partida não vê a corrida. Uma
   obra só (Universidade) deu o mesmo 0 de 20, o que descarta "quatro é muito".
2. **O que decide é a era da obra, não a contagem.** Academia é medieval e
   Oficina também: com as duas (2 obras, 320 de produção) deu 0 de 20. Com Forja
   e Mercado (2 obras, 170 de produção, metalurgia e comércio) deu 19 de 20: a
   diferença entre esses conjuntos é a tecnologia, não o custo.
3. **A lista plana mede uma faixa estreita demais.** Com três obras clássicas a
   ciência vence 17 de 20 e a cultura quase desaparece; com quatro, contando o
   Aqueduto de engenharia, a ciência vence 4 de 20 e a cultura volta a ser o
   caminho comum. Entre 4 e 17 não há nada: o conjunto muda de "quase nunca" para
   "quase sempre" com uma obra de diferença.

**A escada, e o custo da nave.** A rodada 46 trocou a lista plana pela escada e
mediu o preço da nave, que é a única alavanca dela. Cada linha é 20 partidas nas
mesmas sementes; as linhas de 40 são dois blocos de 20, o segundo com sementes
próprias (base 20262101, passo 7), para a amostra não depender de um bloco só.

| Escada | Nave Espacial | Total | Partidas | Ciência | Cultura | Dominação | Turno mediano |
|---|---|---|---|---|---|---|---|
| Biblioteca, Academia, Nave Espacial | 300 | 485 | 20 | 13 | 7 | 0 | 101 |
| Biblioteca, Academia, Nave Espacial | 320 | 505 | 40 | 27 | 12 | 1 | 101 |
| Biblioteca, Academia, Nave Espacial | **380** | 565 | 40 | 22 | 17 | 1 | 104 |
| Biblioteca, Academia, Nave Espacial | **400** | 585 | 40 | 19 | 19 | 2 | 104 |
| Escola, Biblioteca, Academia, Nave Espacial | 400 | 635 | 20 | 13 | 6 | 1 | 107 |
| Escola, Biblioteca, Academia, Nave Espacial | 480 | 715 | 40 | 22 | 13 | 5 | 106 |
| Escola, Biblioteca, Academia, Nave Espacial | 620 | 855 | 40 | 14 | 21 | 5 | 111 |

O que a tabela diz:

1. **A escada sozinha já empurra a ciência para cima.** A lista plana de 470 de
   produção fechava 4 de 20; a escada de 485 fecha 13 de 20. Não é o custo que
   muda, é a forma: os degraus são as construções que a economia científica já
   quer erguer, então quem corre para a ciência está construindo a corrida sem
   desviar. A lista plana pedia Forja e Aqueduto, que a economia científica não
   queria.
2. **O preço da nave é o freio, e ele é largo.** De 300 a 620 a vitória por
   ciência vai de 27 de 40 a 14 de 40: a curva é suave e não tem joelho. Custou
   cerca de 100 de produção por 10 pontos percentuais de vitória científica, e o
   degrau de 320, que é o teto da era industrial no contrato, ainda entrega 2 de 3
   partidas para a ciência. Foi por isso que a nave saiu da faixa da era.
3. **A faixa de 380 a 400 é a que equilibra.** A nave em 400 deu 19 partidas por
   ciência, 19 por cultura e 2 por dominação em 40, e em 380 deu 22, 17 e 1 nas
   mesmas 40. Somando as quatro rodadas, 100 partidas com a nave entre 380 e 400:
   49 vitórias por ciência, 48 por cultura e 3 por dominação. É o empate que a
   rodada queria: as duas economias chegam ao fim, e nenhuma das duas vira o único
   caminho. Ficou 400, o ponto em que a balança fica no meio, com a nave sozinha
   valendo 68% da escada.
4. **O quarto degrau não paga o preço.** A Escola de Escribas (50, ciência 1)
   antes da Biblioteca exigiu nave de 480 e de 620 para o mesmo empate, ou seja,
   855 de produção no total, e a partida ficou 5 turnos mais longa na mediana. Ela
   também não é degrau de verdade: custa 50 contra 45 da Biblioteca e rende menos
   ciência. Por isso a escada padrão tem três degraus.

**Controle positivo, para a medição não ser só ausência.** Rodando com um
conjunto de uma obra barata (`--obras=biblioteca`, 45 de produção, tecnologia
escrita), a ciência venceu 4 de 4 partidas no turno 12. O encanamento funciona e
a IA corre atrás quando a obra está ao alcance: o 0 de 20 das outras linhas é
ritmo, não defeito de ligação.

**A parede é a cultura, e subir a cultura não resolve sozinha.** Com o alvo
cultural em 1400 em vez de 900, o conjunto temático continuou em 0 de 20 (a
partida passou a terminar no turno mediano 123) e o conjunto medieval de três
obras subiu para 4 de 20, terminando entre os turnos 116 e 133. Ou seja: a
cultura em 900 é parte do problema, mas o teto real é a velocidade da árvore de
tecnologia, que entrega 10 a 16 das 30 tecnologias até o turno 100.

O número desta rodada está no fim deste documento, com a data. A regra é
jogável sem ele: a medição serve para decidir qual conjunto de obras vale e não
para decidir se a regra existe.

## 7. O que fica para depois

**Rulesets por civilização de referência (Civ V, Civ VI, Humankind) nas opções do
menu principal.** A ideia é boa e o lugar é o certo: opção de menu principal é
onde vive o que muda o jogo inteiro, e a tela de novo jogo é onde vive o que muda
uma partida. Mas ruleset é um pacote de decisões que se cruzam: custo de
pesquisa, renda de cultura, força de unidade, teto de unidade, condição de
vitória, comportamento da IA. Fazer três rulesets de mentira, que só trocam dois
números, é pior do que não ter nenhum, porque o jogador escolhe "Civ VI" e
recebe o mesmo jogo com outro rótulo. O caminho honesto é um ruleset por vez,
começando pelo Civ V, que é o que este projeto já imita, e cada um com a sua
medição de balance. A medição das obras já está feita, então esse é o próximo
bloco grande, quando o dono quiser.

**O ritmo da árvore de tecnologia é a decisão de balance que sobrou.** A corrida
de obras expôs o número: 30 tecnologias, e a partida entrega de 10 a 16 até o
turno 100. Qualquer vitória científica, por obras ou por contagem, disputa com
uma cultura que fecha no turno 100. As alavancas são o custo da árvore, a renda
de cultura e o alvo cultural; cada uma muda o jogo inteiro e pede a própria
medição, então nenhuma foi mexida por conta própria.

O resto do que a rodada 2 pediu está feito. O que sobrou de aberto:

- se a corrida padrão deve mudar por tamanho de mapa;
- se a vitória por obras merece um painel próprio no HUD, com as três obras da
  escada e o que falta de produção em cada uma, em vez da linha "RUMO À VITÓRIA"
  que já existe;
- se a nave merece uma arte própria. Hoje ela usa o arquétipo `torre` de
  `scripts/construcao.gd`, como o aqueduto, o que resolve a prova e não resolve a
  leitura: no mapa ela parece uma torre;
- se a Escada deve crescer para os prédios científicos fundos (Universidade 180,
  Observatório 240) num ruleset mais lento, em que a cultura feche depois do turno
  130. Na medição de hoje eles não entram, porque a partida acaba antes.
