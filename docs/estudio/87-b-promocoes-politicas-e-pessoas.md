# 87: promoções, políticas, doutrinas, era dourada e grandes pessoas

Família B das quatorze fatias da nota 83, a maior delas: cinco sistemas que se cruzam, todos com
número já escrito na nota 84. A fatia A2 tinha mexido em duas travas sem querer. Esta mexeu nas duas
de propósito, e a diferença está medida aqui.

## O que passou a existir

Cinco módulos novos, cada um com a regra fechada e sem dado em JSON, decisão explicada mais abaixo.

| módulo | linhas | o que traz |
|---|---|---|
| `scripts/sim/promocoes.gd` | 279 | seis promoções, XP de 15 e 40, teto de 40, teto de 20 para o bárbaro |
| `scripts/sim/politicas.gd` | 329 | dezoito políticas, três ramos de seis, oito chaves de efeito, custo de 20 a 350 |
| `scripts/sim/doutrinas.gd` | 303 | dezesseis doutrinas, duas por era, sete ativas, teto de 30 por cento por chave |
| `scripts/sim/dourada.gd` | 113 | dez turnos de ouro a partir de felicidade 8, com quinze de intervalo |
| `scripts/sim/grandes_pessoas.gd` | 155 | cientista, general e artista, limite de cinco por tipo, limiar que dobra |

**Promoções.** Cada golpe dá experiência à peça. A primeira promoção sai com 15 de XP e a segunda com
40, e são seis: Choque (vinte por cento de força no ataque em campo aberto), Cobertura (corta o dano
recebido em um quarto), Marcha Forçada, Pioneiro, Navegação Costeira e Abordagem (vinte e cinco por
cento no ataque embarcado). O bárbaro para no teto de 20, então ele chega à primeira e nunca à
segunda, que é o que impede o bárbaro de virar um exército de elite no meio do jogo.

**Políticas sociais.** Dezoito, em três ramos de seis, Ordem, Fronteira e Armas, pagas com a cultura
acumulada do dono. A abertura de cada ramo custa de 20 a 30 e a última de 315 a 350, então a ordem de
compra é a do barateamento: a abertura de qualquer ramo antes da segunda de qualquer ramo. Oito chaves
de efeito: produção, ouro, ciência e cultura em porcentagem, felicidade, comida, movimento naval e
custo de unidade.

**Doutrinas.** Dezesseis, duas por era, liberadas quando a era chega, e sem custo de cultura: a
escolha é uma por era, no máximo sete na partida. O efeito percentual de cada chave para em trinta por
cento, aplicado na soma e não na ficha, senão sete doutrinas de dez por cento somariam setenta.

**Era dourada.** Verifica uma vez por turno, no começo do turno de cada dono. Felicidade do império em
8 abre dez turnos com vinte por cento a mais de ouro e de produção, mais um de cultura e um de
felicidade por cidade. A escalada do limiar é de três em três, de 8 a 20, e depois do fim são quinze
turnos de espera. O aviso dos últimos três turnos sai em toast.

**Grandes pessoas.** Cidade que rende cultura cria artista, cidade que rende ciência cria cientista,
um ponto a cada dois de rendimento, com piso de um. Custa 60 para a primeira do tipo e dobra a cada
nascimento, com limite de cinco por tipo. O general sai do combate. Artista abre era dourada na hora e
ignora a espera de quinze turnos, que é a exceção da regra de propósito. Cientista adianta seis turnos
de pesquisa. General para na cidade e dá quinze por cento de defesa às peças num raio de duas casas.

## Sem JSON novo, e por quê

Maravilhas e recursos viraram dado em `data/sim`, com esquema em `data/schema/v2.json` e prova em
`tools/validar.gd`. Estes cinco sistemas ficaram em constante de módulo. O motivo é o custo do
caminho: dado novo obriga a mexer no esquema, no validador, na prova de conteúdo e no portão 5, que é
o que confere a tabela contra o esquema, e nenhum dos cinco é dado que o jogador edite: promoção,
política, doutrina e grande pessoa são regra de motor, com número que o painel lê do módulo.

O preço está declarado: mudar uma política é editar código e passar pelos portões, não editar um
arquivo. Se o beta mostrar que o equilíbrio muda muito, a promoção a dado é uma fatia própria, com
esquema e validador, e não um efeito colateral desta.

## Onde cada sistema entra na conta

- **Rendimento do império** (`rendimento`): políticas e doutrinas entram por
  `bonus_das_escolhas(dono)`, um dicionário somado uma vez por dono e guardado em cache, limpo nos
  quatro pontos em que a escolha muda. Sem o cache cada cidade pagaria a soma de trinta e quatro
  fichas por turno.
- **Produção da cidade** (`producao_turno`): o percentual do dono e as parcelas planas por cidade
  entram depois do rendimento das casas. É o único ponto em que a política de produção é desviada para
  `producao_de_maravilha_pct`, porque a política `ordem_obras_publicas` é só para maravilha.
- **Felicidade da cidade**: a política soma felicidade e a era dourada soma um por cidade enquanto
  dura. `felicidade_do_imperio` devolve -1 quando alguma cidade está no negativo, e é isso que impede
  a era dourada de abrir com o império infeliz.
- **Combate** (`combate.gd`): `forca_efetiva` aplica os fatores de ataque e `dano_recebido` aplica o
  corte de Cobertura. A aura do general entra na defesa da peça, não no ataque.
- **Custo de unidade** (`custo_de_unidade`): o percentual de `fronteira_colonizacao` entra aqui.
- **Pontos de grande pessoa**: `_pontos_de_grandes_do_dono` percorre as cidades do dono, soma o
  rendimento de cultura e de ciência de cada uma pela ficha da cidade e divide por dois, com piso de
  um por chave. É o ponto mais caro da fatia, porque roda por dono em todo `abrir_turno`.
- **Assinatura de estado**: as escolhas entram como `e<id>:`, as doutrinas como `d<id>:`, as grandes
  pessoas como `g<id>:`, a era dourada como `d<dono>:<desde>:<ate>:<turnos>` e a mão de grandes
  pessoas como `g<dono>:<...>`. Partida sem nenhuma delas continua com a assinatura byte a byte igual,
  que é o que mantém as outras suítes comparáveis.

## O jogador abre as três telas por O, L e K

**O** abre as políticas sociais, **L** as doutrinas e **K** as grandes pessoas. As três usam a mesma
lista genérica do HUD, na mesma placa de políticas e doutrinas que já existia, em vez de três painéis
novos. A lista já sabia mostrar nome, efeito, custo e bloqueio com motivo escrito, e o que faltava era
o modo.

A faixa de teclas do **F1** não cresceu. Ela encolhe até 12 px e já estava cheia; a descoberta das
letras passa pelo toast de nascimento de grande pessoa, que diz o que nasceu e que **K** abre a tela,
e por `docs/como-jogar.md`, que agora tem as três linhas na tabela de controles e uma seção para cada
sistema. Redesenhar a faixa é item de beta, e está na lista do fim.

A era dourada não ganhou bloco na barra de cima: o ponteiro de turnos aparece na dica da cultura, que
já era a barra do assunto, e o começo e o fim saem em toast. Quarto bloco em faixa de quatro grupos
seria apertar três para caber um.

## O rival joga pelas mesmas regras

A IA adota no máximo uma política e uma doutrina por turno, na ordem fixa de `IDS`, e só se sobrar
cultura depois da reserva de expansão de fronteira. Sem a reserva ela pararia de fundar cidade para
comprar política, e o portão 2 mostraria um rival parado. As duas adoções passam pelo mesmo `executar`
que o comando do jogador usa, então não existe caminho de regra paralelo.

Ela também usa promoção: a escolha é por vocação da peça, defesa antes de ataque, e o XP é o mesmo.

A corrida de obras ganhou piso de guarnição. A corrida por maravilha só dispara quando o rival já tem
`maxi(3, cidades + 1)` peças militares, pela constante nova `GUARNICAO_DA_CORRIDA := 3` em
`scripts/sim/ia_rival.gd`; antes, bastava a produção não ter item escolhido. A guarnição mínima muda o
exército do rival e a produção gasta nele, e é esse o piso que aparece no motivo gravado nas duas
travas, na seção própria.

## O defeito que a medição de tempo achou

A medição de tempo do portão 2 acusou p50 de 150 ms na primeira rodada desta fatia, contra 69 ms da
A2. O número estava contaminado: um erro de execução em `_fichas_da_cidade` imprimia uma pilha de erro
por cidade com maravilha a cada turno. `MARAVILHAS.da_cidade` devolve as entradas do mundo, com id,
dono, cidade e turno, e o código tratava cada entrada como se fosse o id, então `String(<dicionário>)`
estourava em tempo de execução.

O defeito não aparecia em suíte nenhuma porque nenhuma delas chamava `_pontos_de_grandes_do_dono` numa
cidade com obra. A correção lê o campo `id` da entrada, e a prova é o grupo novo
`# ---- ponto por maravilha` de `tools/teste_dourada_e_pessoas.gd`, cinco provas: a cidade existe, a
ficha da cidade devolve uma obra, a obra tem rendimento, o dono ganha exatamente um ponto de cientista
e um `avancar_turno` inteiro deixa o ponto em zero ou mais. Sem esse grupo o mesmo erro voltaria em
silêncio.

## A prova

| suíte | provas |
|---|---|
| `tools/teste_promocoes.gd` | 84 |
| `tools/teste_politicas.gd` | 61 |
| `tools/teste_doutrinas.gd` | 46 |
| `tools/teste_dourada.gd` | 59 |
| `tools/teste_grandes_pessoas.gd` | 61 |
| `tools/teste_dourada_e_pessoas.gd` | 86 |
| `tools/teste_governo.gd` | 105 |

As sete fecham com `falhas: 0`, e as sete estão em `rodar_testes.cmd`. `teste_dourada_e_pessoas` é a
de integração: ela abre partidas de verdade e confere o efeito no rendimento, na felicidade, na
pesquisa e na assinatura, além de cobrir o caminho de retrato e recarga, com os sentinelas `-1` e `0`
para partida que nunca teve era dourada e para grande pessoa que já foi usada.

## As duas travas foram regravadas, e desta vez a dourada também mudou

A trava de estado tem vinte assinaturas de 200 turnos. A dourada é a tabela de equivalência da IA em
`build/assinaturas_base.txt`: 540 assinaturas, três sementes, três tamanhos, 60 turnos, oponente Roma.

**Estado:** as vinte mudaram, zero iguais, e a primeira divergência é o ponto do turno 10. Motivo
gravado na tabela: `B: guaricao do rival antes da corrida de obras, promocoes politicas doutrinas
dourada e grandes pessoas na partida`.
Conferência depois da regravação: 20 pontos, 20 iguais, 0 divergente, `RESULTADO: ok`.

**Dourada:** aqui está a diferença em relação à A2. A A2 mediu as 540 chaves e não mudou nenhuma,
porque 60 turnos com dois povos não pagam uma obra de 200 a 450. A família B muda o rendimento desde o
turno 2, então a tabela foi medida de novo e comparada com a antiga antes de ser aceita: **540 de 540
chaves divergentes**, em todos os nove recortes, do turno 2 ao 61. Não é ruído, é a política e a
doutrina entrando na conta do rival desde o primeiro turno em que ele acumula cultura.

O carimbo final diz isso: `# travado em: 12/12/2026, apos a fatia B e a guaricao do rival` e
`# motivo: o piso de guaricao antes da corrida de obras muda o exercito e a producao do rival`. O
motivo junta o piso de guarnição ao conteúdo de B, porque a guarnição mínima também muda o exército
do rival e a produção gasta nele, não só a política e a doutrina. A tabela não entra no git (a pasta
`build/` é ignorada), então a receita fica em `docs/estudio/85-a1-recursos-do-mundo.md`, seção da
segunda trava.

Rodada de `tools/teste_ia.gd` com a tabela nova: `equivalencia: assinatura conferida em 540 turnos de
540 da tabela, 0 divergentes` e `provas: 194 | falhas: 0`.

## Correção da assinatura e segunda regravação das duas travas

A suíte `turno_fatiado` achou um falso positivo na assinatura: o HUD materializa a entrada vazia de
grande pessoa do dono ao desenhar, então a cena emitia `g0:0,0,0:0,0,0::` e a simulação nua não
emitia a linha, e as duas assinaturas divergiam sem estado nenhum. A correção em
`scripts/sim/jogo.gd`, função `assinatura`, passou a só emitir política, doutrina, era dourada e
grande pessoa quando existe estado: algum ponto, nascido, mão, general, escolha adotada ou era em
curso. Partida vazia continua assinando como antes da fatia B.

Essa correção mudou a assinatura depois que as duas travas já estavam regravadas (o `assinatura()`
foi alterado às 21:19, as travas estavam regravadas às 21:00 e 21:01, pelos carimbos de arquivo),
então a primeira rodada do portão reprovou as duas de uma vez: 540 divergentes na tabela dourada e
20 divergentes na de estado. É a mesma disciplina da seção anterior: a assinatura é o freio, mudou
de propósito, a trava é regravada de novo com o motivo novo.

O carimbo da dourada agora diz `# travado em: 12/12/2026, apos a fatia B, a guaricao do rival e a
correcao da assinatura (turno fatiado)`. A de estado regravou com o motivo `B: promocoes, politicas,
doutrinas, era dourada e grandes pessoas na partida; guaricao do rival antes da corrida de obras;
assinatura omite politica, doutrina, era dourada e grande pessoa vazias`.

Conferência depois da regravação: os oito portões verdes. A equivalência dourada fechou 540/540 (`suites com falha: 0`, `provas: 14574`) e o estado fechou 20 pontos, 20 iguais, 0 divergente, `RESULTADO: ok`.

## O turno ficou 28 por cento mais caro, e o número está medido

A mesma configuração travada, comparada com a árvore da A2 no mesmo minuto, duas rodadas de cada lado,
usando uma cópia de trabalho do commit `cd9b650` só para isso:

| medida | A2 | B |
|---|---|---|
| cidades no fim | 8 | 9 |
| unidades no mapa no fim | 30 | 37 |
| abertura por turno | 4,57 ms | 7,27 ms |
| turno do rival | 24,49 ms | 37,37 ms |
| fechamento por turno | 1,33 ms | 1,42 ms |
| turno completo, p50 do perfil | 30,56 ms | 47,06 ms |
| turno completo, p50 do medidor do portão | 68,14 e 74,86 ms | 90,27 e 92,68 ms |

O rival é 81 por cento do turno nas duas árvores. A conta que importa: o custo por unidade subiu de
0,82 para 1,01 ms, vinte e quatro por cento, e o rival tem vinte e três por cento mais unidades porque
a política de fronteira o faz expandir mais rápido. O p95 saiu de 86 a 104 ms para 118 a 131 ms, ou
seja, passou do teto de 100 ms que a nota 86 tinha usado como referência da própria medição.

Isso não é problema de jogador: o turno do rival roda quando ele aperta **N** e 90 ms não se percebe.
Fica registrado como item de beta, com o alvo já identificado: o custo por unidade no laço de
movimento da IA, que é onde as promoções e a aura do general entraram.

O diagnóstico desta medição virou ferramenta: `tools/perfil_turno.gd` roda a mesma partida travada,
abre o turno, joga o rival e fecha o turno separados, e imprime p50, p95, o custo e a fatia de cada
fase, com contagem de cidades e unidades a cada cinquenta turnos. Ele não é portão.

## O que fica para depois

- **Equilíbrio**: nenhuma partida longa foi jogada com os cinco sistemas. Custo de política de 20 a
  350, teto de 30 por cento das doutrinas, limiar de grande pessoa que dobra e bônus de vinte por
  cento da era dourada são da proposta da nota 84. Quem decide se a conta fecha é o teste do beta.
- **`custo_de_unidade_pct` é genérico**: a política `fronteira_colonizacao` promete desconto no colono,
  mas o desconto é aplicado em `custo_de_unidade`, então vale para qualquer unidade. A suíte prova o
  caso do colono e não o resto. Desvio conhecido, de uma linha, que fica para o beta porque mexer nele
  muda o custo de tudo.
- **Cientista perde a sobra**: ao concluir a pesquisa o motor zera o acumulado, então os turnos que o
  cientista adianta além do que faltava são descartados. É o comportamento antigo do motor, e mudá-lo
  é fatia própria.
- **O general não vira peça**: nasce como aura na cidade, sem unidade no mapa. A nota 84 previa a peça;
  a aura resolve o efeito com uma fração do custo de arte e de regra. Se o beta pedir a peça, ela entra
  como unidade de verdade.
- **A faixa do F1 precisa crescer** para caber **O**, **L** e **K** com nome legível em 1280 de largura.
  É desenho de beta, não regra.
- **O custo por unidade do turno da IA** subiu vinte e quatro por cento, e o alvo é o laço de
  movimento.

## A fatia seguinte

Família C, a do mundo que reage: cidades-estado, bárbaros e embarque, com as referências já separadas
na nota 84, seções 6 e 7.
