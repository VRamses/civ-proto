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
   Utopia. A Utopia pede, para começar, a faixa Influente com todos os rivais, que é o
   análogo das cinco árvores de política do Civ V: a obra é o prêmio de quem já é
   referência cultural em todo mundo, não de quem só acumulou números.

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

**A Utopia: 600 de produção e o requisito Influente com todos.** O custo é uma vez e
meia a nave da corrida espacial (400), hoje a obra mais cara do jogo, e acima do teto
do catálogo (470 no `porto_espacial`). A intenção é que ela seja a última coisa que se
constrói, e não uma compra de fim de fila. O requisito é a faixa Influente com todos os
rivais, o mesmo espírito das cinco árvores de política do Civ V. O custo não foi medido
numa partida jogada: a partida ainda não tem quem construa a obra (seção 6), então 600
é uma aposta de desenho, não um número medido.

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
    "requisito": "influente_com_todos",
    "requisito_texto": "Influente com todos os rivais",
    "requisito_faixa": "influente"
  }
}
```

Trocar qualquer um destes números é editar dado, não código; as constantes do módulo
só valem quando o arquivo não carrega.

## 5. O que está construído e provado

**Os dados.** `data/sim/vitoria.json` é novo e guarda os dois modelos: a chave
`"modelo"` diz qual vale, hoje `"cultura_900"`; o bloco `cultura_900` repete o 900; o
bloco `influencia_por_rival` traz os quatro fatores, o `rivais_para_dominar` e a obra
Utopia com custo, nome e requisito. Arquivo ausente ou quebrado não derruba nada: o
módulo cai nas constantes, que são os mesmos números.

**O módulo.** `scripts/sim/vitoria.gd` ganhou a leitura do JSON lida uma vez, a
escolha de modelo (`modelo_ativo`) e a matemática da influência (`influencia`,
`influencias`, `rivais_dominados`, `rivais_para_dominar`, `requisito_da_utopia`,
`utopia_do_dono`, `obra_da_utopia`, `faixas_da_influencia`). O comportamento antigo
continua igual quando o modelo ligado é o de 900: `avaliar`, `progresso`, `legado` e os
textos devolvem o que devolviam, e a suíte antiga inteira passa sem uma linha trocada.
O retrato pode pedir o modelo novo pela chave `modelo`, e é assim que a prova e o
instrumento medem o modelo novo sem ligar a partida.

**A prova.** `tools/teste_vitoria.gd` passou de 255 para **349 provas**, todas
passando. As 94 novas cobrem:

- a configuração: os dois blocos, o modelo ligado, o número 900, arquivo ausente,
  caminho que não é `.json`, e a cópia devolvida por `configuracao()` não deixar
  trocar o modelo por engano;
- cada borda de faixa: 49, 50, 99, 100, 149, 150, 199 e 200 por cento, sem arredondar
  para cima; rival com zero de cultura; e a lista por rival na ordem dos ids;
- a condição nova: dominar mais a Utopia fecha; só dominar não fecha; só a Utopia não
  fecha; 149% com a Utopia não fecha; a Utopia de outro dono não vence; partida de um
  jogador só não fecha por cultura; a Utopia vale tanto na lista do retrato quanto no
  `edificios` da cidade;
- o requisito da Utopia: 150% cumpre, 99% não cumpre, e estar Influente com um rival e
  Conhecido com outro não cumpre;
- o progresso do modelo novo contando rival em vez de ponto, e o texto do motivo
  citando a Utopia;
- o modelo antigo ainda vencendo com 900 e ainda não vencendo com 899, e o modelo novo
  não vencendo com 900 de cultura sozinho;
- o caminho real: `jogo.gd` inicia, funda a cidade, publica o retrato, e o retrato de
  900 de cultura fecha no modelo ligado e não fecha pedindo o modelo novo; com 750
  contra 500 e a Utopia na cidade do retrato, fecha.

Comando da prova, sem tela:

```
Godot --headless --path . --script res://tools/teste_vitoria.gd --quit
```

Saída da última execução:

```
== teste da vitoria ==

provas: 349 | falhas: 0
TESTE DA VITORIA OK
```

## 6. O que falta para o modelo novo valer na partida

Isto é protótipo provado em prova, não regra jogável. O que falta, e que ficou fora
desta rodada por não ser destes quatro arquivos:

1. **O HUD.** `scripts/hud.gd` mostra "cultura / 900" e lê `progresso["cultura"]["tem"]`
   como pontos. No modelo novo `tem` é rival dominado, e a barra precisa de outro
   desenho: rival dominado sobre N, faixas por rival e o estado da Utopia.
2. **A obra no catálogo.** `data/sim/edificios.json` não tem a Utopia. Sem entrada no
   catálogo não há custo, não há requisito e a IA não tem o que construir.
3. **A produção da IA.** A IA escolhe o que construir por uma lista de pesos; ela não
   sabe mirar a Utopia. Sem isso, no modelo novo o rival nunca fecha a corrida e a
   partida só termina por dominação ou ciência.
4. **O retrato da partida.** `jogo.gd.estado_para_vitoria()` não publica `modelo` nem
   `utopia_concluida`. Enquanto não publicar, a partida usa o modelo do JSON, e a
   chave existe no retrato só para prova e instrumento.
5. **O save.** Partida salva antes da troca continua legível, porque o modelo novo não
   muda o formato do retrato; mas o save não guarda o modelo, então trocar o JSON muda
   a regra de uma partida já em andamento.
6. **A tela de novo jogo.** `docs/estudio/36-interface-estado.md` já lista a regra da
   vitória por obras; a cultura precisaria da mesma entrada para o dono escolher.

Até esses seis itens, ligar o modelo novo deixaria a corrida cultural invisível no
painel e impossível de fechar pelo lado da IA. Por isso a chave está em `cultura_900`.

## 7. Como ligar e como voltar

Ligar é trocar uma linha em `data/sim/vitoria.json`:

```json
"modelo": "influencia_por_rival"
```

Voltar é trocar de volta para `"cultura_900"`. A prova acusa a troca de propósito: com
o modelo novo ligado, as provas que exigem que o modelo ligado seja o de 900 falham
(`o modelo ligado no JSON e o de 900`, `o mesmo retrato de 900 de cultura ainda fecha
no modelo ligado`), e as que montam retrato sem a chave passam a exercitar o modelo
novo. A suíte quebra alto e cedo em vez de mudar a regra do jogo em silêncio.

Para medir sem trocar a chave, o instrumento pode pedir o modelo no retrato, que é o
que a prova faz:

```gdscript
retrato["modelo"] = "influencia_por_rival"
```

## 8. Decisão pendente

O modelo ligado continua o de 900 de cultura acumulada, e a partida jogada não mudou
nada. O dono decide entre:

- **manter o de 900**, e esta nota fica como registro do protótipo;
- **ligar o de influência** e abrir as seis tarefas da seção 6, na ordem em que estão:
  HUD, catálogo, IA, retrato, save e tela de novo jogo;
- **ajustar os números antes de ligar**, que é só mexer no JSON: os fatores das
  faixas, o N e o custo da Utopia são dados, não código.

Os números para olhar de manhã: N=1 rival, faixas em 150% (Dominante), 100%
(Influente), 50% (Conhecido) e 0% (Desconhecido), Utopia de 600 de produção exigindo
Influente com todos.
