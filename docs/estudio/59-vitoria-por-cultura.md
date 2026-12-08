# A vitória por cultura

> **Prototipado e provado em 07/12/2026**, no diretório de trabalho do repositório
> `VRamses/civ-proto`, branch `main` (as mudanças ainda não foram commitadas). Motor
> Godot `4.7.2.stable.official.ed1daf0bf`, tudo `--headless`.
>
> **O modelo ligado continua o de 900 de cultura acumulada.** O modelo novo de
> influência sobre cada rival está construído, provado e desligado por uma chave em
> `data/sim/vitoria.json`. Nada muda na partida jogada antes de o dono decidir; a
> seção 7 diz como ligar e como voltar.
>
> Esta nota foi escrita depois de o dono chamar a condição de hoje de péssima e pedir
> para olhar como o Civ V elabora a vitória por cultura. Ela mede o problema, resume o
> Civ V, mostra a proposta com os números medidos e lista o que falta para a proposta
> virar regra da partida.

## 1. O problema: 900 de cultura acumulada

Hoje a vitória por cultura é uma contagem só do jogador:
`scripts/sim/vitoria.gd` compara `cultura_total` do dono com a constante
`CULTURA_PARA_VITORIA := 900` e fecha. A cultura do rival não entra na conta, o
território dele não entra, nada entra. Quem tem 900 primeiro ganha, e a partida não
tem como ficar interessante no meio: a barra do HUD mostra "cultura / 900" e a única
informação que ela dá é quanto falta para o próprio número.

As 20 partidas medidas em
[`balance-progresso-padrao-20262101.txt`](balance-progresso-padrao-20262101.txt)
mostram o defeito. Nas quatro partidas que o jogador venceu por cultura, a cultura
dele no fim era 912, 910, 906 e 906: todas encostadas no teto, como esperado. O que
varia é o rival, de 379 a 663. Do outro lado, nas sete partidas em que o rival venceu
por cultura, o jogador terminou com 221 a 870 de cultura, e em duas delas (810 e 870)
faltaram menos de 100 pontos para o teto. O jogo sabia que a partida estava quente; a
regra não sabia, porque a regra só olha um lado.

O Civ V não faz assim. Lá a vitória por cultura é uma relação entre civilizações, e é
dela que vem a proposta da seção 3.

## 2. Como o Civ V resolve

No Civ V Brave New World há dois fluxos separados:

- **Cultura** é defesa: enche a árvore de políticas e as ideologias, e é o número que
  o adversário precisa superar.
- **Turismo** é ataque: sai de obras de arte, escritores, músicos e maravilhas
  culturais, e se acumula contra cada civilização.

A **influência sobre uma civilização** é o turismo acumulado do atacante dividido pela
cultura acumulada do alvo. O jogo corta essa razão em seis níveis:

| Nível no Civ V | Influência | O que acontece |
|---|---|---|
| Desconhecido | menos de 10% | nada |
| Exótico | 10% a 30% | pressão ideológica leve |
| Familiar | 30% a 60% | pressão ideológica |
| Popular | 60% a 100% | pressão forte, ideologia pode virar |
| Influente | 100% a 200% | o alvo pode adotar a ideologia do atacante |
| Dominante | mais de 200% | o alvo é dominado culturalmente |

A **vitória cultural** do Brave New World é ser Influente com todas as outras
civilizações. O nível Dominante não é exigido; ele é o exagero de quem já venceu.

No Civ V base e no Gods and Kings o fecho era outro: o **Projeto Utopia**, uma
maravilha mundial liberada por cinco árvores de política completas. O Brave New World
trocou o Projeto pela vitória por turismo; a Utopia saiu do jogo.

Fontes: [Tourism (Civ5), Civilization Wiki](https://civilization.fandom.com/wiki/Tourism_(Civ5))
e [Explanation of ideology pressure with examples, CivFanatics](https://forums.civfanatics.com/threads/explanation-of-ideology-pressure-with-examples.504903/).

**O que não transfere para cá.** Lá o turismo é um fluxo pequeno e lento contra uma
cultura que cresce rápido; por isso o nível mais baixo já é 10%. Aqui a partida não
tem turismo, e o número que faz o papel de ataque é a própria cultura acumulada, na
mesma moeda do rival. Nessa situação a razão tende a ficar perto de 100% durante quase
toda a partida, e os três degraus baixos do Civ V (10, 30 e 60) seriam atingidos cedo
demais para dizer alguma coisa. Por isso a escada daqui tem quatro faixas, e não seis.
Os fatores da seção 4 foram escolhidos pela medição daqui, não copiados de lá.

## 3. A proposta: influência sobre cada rival, com a Utopia fechando

Um modelo, duas peças:

1. **Influência por rival.** Para cada rival, a razão entre a cultura acumulada do
   dono e a do rival, em pontos percentuais inteiros, por divisão inteira (truncada, não
   arredondada: 499 contra 500 é 99%, e não 100%). A razão cai em uma de quatro faixas:
   **Dominante**, **Influente**, **Conhecido** e **Desconhecido**. Rival com zero de
   cultura acumulada não divide por zero: vale o piso de 1, e 1 ponto de cultura contra
   zero já é 100%.
2. **A obra Utopia.** A partida fecha quando o dono domina N rivais e conclui a
   Utopia. A Utopia pede a faixa **Dominante** com todos os rivais (150% de cada um), o
   análogo das cinco árvores de política do Civ V: a obra é o prêmio de quem é referência
   cultural em todo mundo, não de quem só acumulou números. O requisito pede Dominante, e
   não Influente, por uma medição: no turno 1 os dois lados começam com 1 ponto de cultura
   e 1 contra 1 dá 100%, então todo mundo nascia Influente e a Utopia ficava liberada
   desde a primeira cidade. A IA do rival escolhia a Utopia como obra da corrida e
   enterrava 600 de produção nela: com 3 de produção por turno, a partida de 60 turnos
   terminava com o rival em uma cidade e nenhuma unidade. O requisito em 150% fecha essa
   porta, porque igualdade não é domínio.

| | Modelo de hoje | Modelo de influência |
|---|---|---|
| O que decide | cultura acumulada do dono | cultura do dono contra a de cada rival |
| O rival conta | não | sim, um a um |
| Faixas | nenhuma | 4 (Desconhecido, Conhecido, Influente, Dominante) |
| Fecho | 900 de cultura | N rivais dominados mais a Utopia |
| Quem pode ganhar | os dois lados | os dois lados |
| Barra do HUD | cultura / 900 | rivais dominados / N mais estado da Utopia |

## 4. Os números escolhidos e por quê

**Fatores das faixas: 150%, 100%, 50% e 0%.** A escolha veio da medição das 11
partidas que terminaram por cultura nas 20 de `balance-progresso-padrao-20262101.txt`
(2 jogadores, limite de 300 turnos). A coluna de cultura acumulada é o campo
`cultura_total` do jogador e do rival, que o log do balanceador imprime como "placar";
"razão" é a cultura do jogador dividida pela do rival:

| Semente | Turno | Resultado | Cultura acumulada (jogador / rival) | Razão | Faixa a 150% | Faixa a 100% |
|---|---|---|---|---|---|---|
| 20262101 | 92 | derrota cultura | 471 / 907 | 0,52 | Desconhecido | Desconhecido |
| 20262108 | 91 | derrota cultura | 499 / 905 | 0,55 | Desconhecido | Desconhecido |
| 20262115 | 112 | derrota cultura | 647 / 903 | 0,72 | Conhecido | Conhecido |
| 20262150 | 111 | derrota cultura | 221 / 904 | 0,24 | Desconhecido | Desconhecido |
| 20262157 | 129 | derrota cultura | 607 / 906 | 0,67 | Conhecido | Conhecido |
| 20262185 | 91 | derrota cultura | 810 / 900 | 0,90 | Conhecido | Conhecido |
| 20262192 | 102 | derrota cultura | 870 / 914 | 0,95 | Conhecido | Conhecido |
| 20262129 | 93 | **vitória cultura** | 912 / 379 | 2,41 | Dominante | Dominante |
| 20262136 | 97 | **vitória cultura** | 910 / 663 | 1,37 | Influente | Influente |
| 20262206 | 85 | **vitória cultura** | 906 / 563 | 1,61 | Dominante | Dominante |
| 20262213 | 107 | **vitória cultura** | 906 / 577 | 1,57 | Dominante | Dominante |

O que a tabela diz, com escopo nestas 11 partidas:

- **A faixa Influente a 100% separa todas.** As 7 derrotas por cultura ficaram entre
  24% e 95%; as 4 vitórias ficaram entre 137% e 241%. Nenhuma derrota chegou a 100% e
  nenhuma vitória ficou abaixo.
- **A faixa Dominante a 150% separa três das quatro vitórias.** A vitória mais fraca
  (20262136, 137%) fica em Influente, um degrau abaixo: ela ainda cumpriria o requisito
  da Utopia, mas não fecharia a partida antes de passar dos 150%. É o comportamento que
  se quer de um degrau de cima: não é o mínimo para ganhar, é a marca de quem está muito
  à frente.
- **O nível de 10% do Civ V aqui não teria uso:** a menor razão entre as 11 partidas de
  cultura foi 24% (20262150), então um corte em 10% não separaria ninguém.
- **A prioridade das condições não muda:** dominação vence, depois ciência, depois
  cultura. As 6 vitórias por ciência medidas também terminaram todas acima de 100% de
  razão de cultura, mas a ciência teria fechado antes de qualquer forma. O modelo novo
  não tira vitória de ninguém por outro caminho.

**Quantos rivais: 1.** A partida medida tem dois jogadores, então N=1 é o único valor
possível hoje, e é o valor do padrão no JSON. O módulo nunca pede mais rivais do que
existem: com dois jogadores, pedir 2 continua valendo 1. Em partida de três ou quatro,
basta trocar `rivais_para_dominar` no JSON, sem tocar em código.

**A Utopia: 600 de produção e o requisito Dominante com todos.** O custo é uma vez e
meia a nave da corrida espacial (400), hoje a obra mais cara do jogo, e acima do teto
comum do catálogo (470 no `porto_espacial`). A intenção é que ela seja a última coisa que
se constrói, e não uma compra de fim de fila. O requisito é a faixa Dominante com todos os
rivais, o mesmo espírito das cinco árvores de política do Civ V. O custo não foi medido
numa partida jogada: ninguém fechou a corrida cultural jogando, então 600 é uma aposta de
desenho, não um número medido.

O bloco no JSON, que é onde estes números moram:

```json
"influencia_por_rival": {
  "nome": "Influência sobre cada rival",
  "rivais_para_dominar": 1,
  "faixas": [
    {"id": "dominante", "nome": "Dominante", "fator": 1.5},
    {"id": "influente", "nome": "Influente", "fator": 1.0},
    {"id": "conhecido", "nome": "Conhecido", "fator": 0.5},
    {"id": "desconhecido", "nome": "Desconhecido", "fator": 0.0}
  ],
  "obra": {
    "id": "utopia",
    "nome": "Utopia",
    "custo": 600,
    "requisito": "dominante_com_todos",
    "requisito_texto": "Dominante com todos os rivais",
    "requisito_faixa": "dominante"
  }
}
```

Trocar qualquer um destes números é editar dado, não código; as constantes do módulo
só valem quando o arquivo não carrega.

## 5. O que está construído, ligado e provado

**Os dados.** `data/sim/vitoria.json` guarda os dois modelos: a chave `"modelo"` diz qual
vale, hoje `"influencia_por_rival"`; o bloco `cultura_900` repete o 900; o bloco
`influencia_por_rival` traz os quatro fatores, o `rivais_para_dominar` e a obra Utopia com
custo, nome e requisito. Arquivo ausente ou quebrado não derruba nada: o módulo cai nas
constantes, que são os mesmos números. `data/sim/edificios.json` ganhou a Utopia como
peça única de 600, e `data/schema/v2.json` ganhou o campo opcional `requisito_vitoria`,
com um valor só (`dominante_com_todos`), e subiu o `teto_peca_unica` de 480 para 600.

**O módulo.** `scripts/sim/vitoria.gd` lê o JSON uma vez, escolhe o modelo (`modelo_ativo`)
e faz a matemática da influência (`influencia`, `influencias`, `rivais_dominados`,
`rivais_para_dominar`, `requisito_da_utopia`, `utopia_do_dono`, `obra_da_utopia`,
`faixas_da_influencia`). O modelo de 900 continua inteiro e continua provado: `avaliar`,
`progresso`, `legado` e os textos devolvem o que devolviam quando o retrato pede
`cultura_900`.

**O motor.** `scripts/sim/jogo.gd` prende o modelo na partida (`modelo_de_vitoria`), lê
do retrato com filtro de modelo conhecido, publica `modelo` em `estado_para_vitoria()`,
recusa a Utopia na lista de construção de quem não é Dominante com todos (o portão mora em
`_bloqueio_do_catalogo`, com o texto do requisito vindo do módulo), põe a Utopia na lista
de obras que faltam e leva o modelo para o arquivo salvo. O carregamento do catálogo
passou a copiar `requisito_vitoria`: sem essa linha o campo morria na leitura e o portão
nunca fechava, que foi o defeito medido na primeira rodada desta frente.

**O HUD.** A barra de cultura tem dois desenhos. No de 900 ela mostra o placar e a meta; no
de influência mostra rival dominado sobre o pedido (`0/1`), o ganho do turno e uma dica com
a razão de cada rival, a faixa e o estado da Utopia (`falta erguer a Utopia`). A dica é
lida por prova, não só desenhada.

**A IA.** `scripts/sim/ia_rival.gd` já perseguia as obras da corrida; a Utopia entra na
mesma lista quando o modelo é o de influência, e só aparece para quem cumpre o requisito,
porque a lista de produção da IA é a mesma lista da cidade, com o mesmo portão.

**O save.** O retrato leva `modelo_de_vitoria`. Arquivo antigo sem a chave volta no modelo
ligado no JSON, e modelo inventado cai no mesmo lugar, em vez de deixar a partida sem
régua de cultura.

**A tela de novo jogo.** `scripts/ui/escolha_de_partida.gd` entrega o modelo junto com as
outras opções, e o `main.gd` o carrega para a partida. Não existe botão para o dono
escolher o modelo de cultura: a coluna do líder tem 268 px e a caixa de nota já gasta três
linhas com a corrida científica. O modelo vem do JSON, que é dado.

**As provas.** Contagem por suíte, todas com zero falha:

| Suíte | Provas |
|---|---|
| `tools/teste_vitoria.gd` | 356 |
| `tools/teste_acessibilidade.gd` | 710 |
| `tools/teste_salvar.gd` | 390 |
| `tools/teste_escolha.gd` | 330 |
| `tools/teste_construcao.gd` | 131 |
| `tools/teste_conteudo.gd` | 55 |

O que elas cobrem, além da matemática da seção 4:

- cada borda de faixa: 49, 50, 99, 100, 149, 150, 199 e 200 por cento, sem arredondar
  para cima; rival com zero de cultura; e a lista por rival na ordem dos ids;
- a condição: dominar mais a Utopia fecha; só dominar não fecha; só a Utopia não fecha;
  149% com a Utopia não fecha; a Utopia de outro dono não vence; partida de um jogador só
  não fecha por cultura; a Utopia vale tanto na lista do retrato quanto no `edificios`;
- o requisito: 150% cumpre, 99% não cumpre, e estar Dominante com um rival e Conhecido com
  outro não cumpre; no turno 1, com 1 de cultura contra 1, o requisito **não** cumpre;
- o caminho real: `jogo.gd` inicia, funda a cidade, publica o retrato, e com 750 contra 500
  e a Utopia na cidade o retrato fecha a partida;
- o portão no catálogo: a Utopia sai da lista de construção antes do requisito, e o motivo
  do bloqueio é o texto do módulo;
- o HUD: a barra lê `0/1`, não lê `/900`, e a dica cita a influência e a Utopia;
- o save: ida e volta do modelo, arquivo antigo e modelo inventado;
- a bateria de 60 turnos em dois tamanhos de mapa continua fechando com a IA jogando, que
  é a prova que pegou a Utopia liberada cedo demais.

## 6. O que continua fora

1. **N para três ou quatro jogadores.** `rivais_para_dominar` é 1 e a partida medida é de
   dois jogadores. Pedir 2 continua valendo 1, porque o módulo nunca pede mais rivais do
   que existem. Partida de três ou quatro jogadores pede outra medição, não outra regra.
2. **Os números não foram medidos jogando.** 600 de produção e o requisito de 150% por
   rival são apostas de desenho. A corrida cultural não tem partida medida de ponta a
   ponta; o que existe medido é a separação das 11 partidas da seção 4 e a bateria de 60
   turnos.
3. **O botão do modelo na tela de novo jogo.** Hoje o modelo é dado, não escolha. Cabe um
   seletor quando a tela tiver espaço medido, e não é esta rodada.
4. **A corrida cultural no balanceador.** O balanceador de progresso ainda mede a partida
   pelo modelo que o JSON liga; com o modelo novo, o número de vitórias por cultura passa a
   depender da Utopia erguida, e essa medição não foi refeita.

## 7. Como desligar e como voltar

Desligar é trocar uma linha em `data/sim/vitoria.json`:

```json
"modelo": "cultura_900"
```

A prova acusa a troca de propósito: ela exige que o modelo ligado no JSON seja o de
influência, então desligar quebra alto e cedo em vez de mudar a regra do jogo em silêncio.
Para medir o outro modelo sem tocar na chave, o instrumento pede o modelo no retrato, que é
o que as provas fazem:

```gdscript
retrato["modelo"] = "cultura_900"
```

## 8. Decisão do dono, registrada

O dono escolheu **influência por rival mais Utopia** contra a alternativa de manter a
contagem de 900 pontos, e pediu explicitamente uma condição melhor elaborada do que a
primeira proposta. A escolha está no JSON (`"modelo": "influencia_por_rival"`), no motor,
no HUD, no save e nas provas.

O que mudou de número depois da escolha, e que vale contar a ele: o requisito da Utopia
subiu de **Influente (100%) por rival** para **Dominante (150%) por rival**. O motivo é
medido, não estético. No turno 1 os dois lados têm 1 de cultura, 1 contra 1 dá 100%, e com
o requisito em 100% a obra nascia liberada para os dois lados: a IA do rival escolhia a
Utopia, afundava 600 de produção e a partida de 60 turnos terminava com o rival em uma
cidade e zero unidade. Com 150%, igualdade não cumpre o requisito e a corrida volta a ser
uma escada.
