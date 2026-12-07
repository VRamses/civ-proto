# A vitória por obras

> **Decidido e construído em 07/12/2026.** Repositório `VRamses/civ-proto`,
> branch `main` a partir de `b5eae92` (merge do PR #3). Motor Godot
> `4.7.2.stable.official.ed1daf0bf`, tudo `--headless`. A regra é da partida,
> não do jogo: nasce desligada no motor e ligada na tela de novo jogo.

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

Aqui a mesma ideia foi implementada com quatro edificações que já existiam no
catálogo, em vez de peças de nave novas:

| Obra | Produção | Tecnologia |
|---|---|---|
| Forja | 80 | metalurgia |
| Mercado | 90 | comércio |
| Academia | 140 | filosofia |
| Aqueduto | 160 | engenharia |

São 470 de produção no total, em quatro ramos diferentes da árvore, e não em
um só. Quem corre para a ciência atrás das peças passa pelos quatro ramos, e
quem corre para produção precisa das mesmas quatro tecnologias: a árvore deixa
de ser o placar e passa a ser a permissão. Quatro edificações existentes, e não
quatro peças novas, porque o motor já sabe produzir edificação em cidade, com
custo, bloqueio por tecnologia e fila. A regra não precisou de encanamento
novo, só de um critério de fim.

**Por que este conjunto, e não o temático.** O primeiro conjunto escrito foi o
da era renascentista e industrial, que é o que mais lembra a nave do Civ V:
Universidade (180, imprensa), Observatório (240, astronomia), Fábrica (320,
máquina a vapor) e Estação Ferroviária (300, ferrovia). Ele mediu **0 vitórias
por obras em 20 partidas**: as quatro tecnologias chegam depois de a cultura
fechar a partida, então a corrida existia no código e não existia no jogo. O
conjunto que ficou é o que fecha dentro do ritmo de hoje. A comparação inteira
está na seção 6, e o conjunto antigo continua valendo por `--obras=` ou pela
chave `obras_da_corrida` do retrato.

O nome de tela de cada obra está em `NOMES_DAS_OBRAS`, em
`scripts/sim/vitoria.gd`, e é ele que aparece no motivo da vitória: o jogador lê
"ergueu as 4 obras da corrida (Forja, Mercado, Academia, Aqueduto)", e não ids.
Os nomes do conjunto temático continuam na tabela, porque a lista é trocável.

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

`obras_da_corrida(estado)` devolve a lista de ids da partida. Lista vazia ou
ausente cai na constante `OBRAS_DA_CORRIDA`. A lista pode vir como id solto, que
é o que está no arquivo salvo, ou como dicionário com `id` e `nome`, que é o que
a partida manda para o motivo poder citar o nome de tela.

`progresso(estado, dono)` devolve, no modo de obras,
`{tem, falta, obras, feitas, construcao: true}`: o HUD mostra obra erguida de
quatro, e não tecnologia de trinta. No modo antigo devolve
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
3. **A corrida padrão é a única faixa que não virou passeio.** Com três obras
   clássicas a ciência vence 17 de 20 e a cultura quase desaparece; com quatro,
   contando o Aqueduto de engenharia, a ciência vence 4 de 20 e a cultura
   continua sendo o caminho comum. A corrida que ficou é essa: rara, mas viva.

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
medição de balance. Fica para a rodada seguinte, depois da medição das obras.

**O ritmo da árvore de tecnologia é a decisão de balance que sobrou.** A corrida
de obras expôs o número: 30 tecnologias, e a partida entrega de 10 a 16 até o
turno 100. Qualquer vitória científica, por obras ou por contagem, disputa com
uma cultura que fecha no turno 100. As alavancas são o custo da árvore, a renda
de cultura e o alvo cultural; cada uma muda o jogo inteiro e pede a própria
medição, então nenhuma foi mexida por conta própria.

O resto do que a rodada 2 pediu está feito. O que sobrou de aberto:

- se a corrida padrão deve mudar por tamanho de mapa;
- se a vitória por obras merece um painel próprio no HUD, com as quatro obras e
  o que falta de produção em cada uma, em vez da linha "RUMO À VITÓRIA" que já
  existe;
- se o nome da vitória deixa de ser "por ciência" e passa a ser "por obras",
  já que agora se ganha erguendo Forja, Mercado, Academia e Aqueduto.
