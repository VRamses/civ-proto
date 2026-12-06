# A espiral de unidades em vinte partidas

> **Medição feita em 06/12/2026.** Repositório `VRamses/civ-proto`, branch `main` em
> `c957376` ("Título: Opções viram as Configurações de verdade", 06/12/2026 16:00:58 -03),
> medido no branch `medicao/espiral-de-unidades`. Motor Godot `4.7.2.stable.official.ed1daf0bf`,
> Linux, tudo `--headless`. As 20 partidas são jogadas pela própria simulação, com a mesma IA
> nos dois lados: o que se mede é a regra, não a habilidade de quem está no teclado. Tudo
> determinístico, com sementes fixas de `20261201` a `20261334`, de sete em sete.
>
> A pergunta desta medição não é "tem limite". Tem: manutenção de ouro com isenção de duas
> unidades por cidade e teto de 4 unidades por cidade já existem no jogo. A pergunta é onde
> o limite não pega, e a resposta está nos números das seções 2, 3 e 4, não na opinião de
> quem mediu.

## 1. O que foi medido

### Comandos exatos

Passo 0, versão do motor:

```
godot --version
```

Devolveu `4.7.2.stable.official.ed1daf0bf`.

Passo 1, abrir o projeto e provar a economia:

```
git clone https://github.com/VRamses/civ-proto.git
cd civ-proto
git log -1 --format=%h
godot --headless --path . --quit-after 30
godot --headless --path . --script tools/teste_economia.gd
```

O `git log -1` devolveu `c957376`, o topo esperado desta rodada.

Um detalhe de reprodução que o comando como escrito não mostra: num clone fresco, sem
a pasta `.godot/`, o primeiro `godot --headless --path . --quit-after 30` falhou com
erro de script, antes de qualquer partida:

```
SCRIPT ERROR: Parse Error: Could not find type "Som" in the current scope.
          at: GDScript::reload (res://scripts/main.gd:101)
ERROR: Failed to load script "res://scripts/main.gd" with error "Parse error".
```

A classe `Som` existe, em `scripts/som.gd`, com `class_name Som`. O que faltava era o
cache de classes globais, que só nasce na importação. Depois de um
`godot --headless --path . --import`, o mesmo `--quit-after 30` rodou limpo, com
código de saída 0 e nenhum erro de script. Na máquina do autor, onde `.godot/` já
existe, esse passo não aparece; num clone fresco, ele aparece. Não é defeito do jogo
e não foi mexido em nada para medir: só a importação que o motor faz na primeira
abertura do projeto.

A bateria da economia passou:

```
provas: 78 | falhas: 0
TESTE DA ECONOMIA OK
```

Passo 2, provar o instrumento, quatro partidas:

```
godot --headless --path . --script tools/balance.gd --partidas=4
```

Passo 3, o lote completo e a curva dentro da partida:

```
godot --headless --path . --script tools/balance.gd
godot --headless --path . --script tools/medir_espiral.gd
```

O instrumento novo é `tools/medir_espiral.gd`, arquivo novo, sem tocar em nenhum
existente. Ele copia a montagem de partida de `tools/balance.gd` (`_jogar` e
`_partida` na forma de `_aplicar` + `avancar_turno`, mapa 34x24, limite de 300
turnos) e joga uma partida só, com a semente fixa `20261201`, imprimindo uma linha
por turno com unidades, população, ouro, teto, manutenção, saldo, dívida e unidades
treinadas de cada lado. "Treinada" é contada por id: a unidade que aparece no mapa
durante o avanço do turno e não estava lá antes dele. Unidade criada e morta no
mesmo avanço não aparece na contagem, e é a única limitação do instrumento que
esta medição encontrou. A saída é repetível: duas execuções com a mesma semente
deram a mesma saída, byte a byte (`diff` sem diferença nenhuma).

Configuração do lote, lida do próprio jogo e impressa pelo `balance.gd`:

```
teto por populacao: desligado (padrao) | teto por cidade: 4 (padrao) | meta de ciencia: 14 (padrao) | ciencia por turno: x1.5 (padrao) | fim por legado sem cidade: sim (padrao)
```

### Sobre o número do turno

A curva do `medir_espiral.gd` e a linha do `balance.gd` contam o fim da partida
com um turno de diferença, e não é erro de nenhum dos dois. A curva numera o turno
pelo avanço jogado: a partida da semente `20261201` jogou 90 avanços e fecha no
turno 90 da curva. O `balance.gd` incrementa o contador antes de checar o fim,
então a mesma partida sai como turno 91 na linha dele, do mesmo jeito que a
partida que chega ao limite sai como 301 e não 300. Nesta seção e nas tabelas, o
turno é o do `balance.gd`, exceto na seção 3, onde o turno é o da curva e o texto
diz isso.

## 2. As vinte partidas

Colunas: semente, turno em que a partida fechou (contagem do `balance.gd`),
fase e condição, cidades do jogador 0 e do rival, unidades, população e Legado
dos dois lados.

| Semente | Turno | Condição | Cidades | Unidades | População | Legado |
|---|---|---|---|---|---|---|
| 20261201 | 91 | vitória cultura | 4/4 | 16/16 | 74/62 | 1557/1496 |
| 20261208 | 91 | vitória cultura | 4/3 | 16/8 | 56/50 | 1544/1243 |
| 20261215 | 92 | derrota cultura | 4/4 | 16/13 | 68/65 | 1433/1616 |
| 20261222 | 92 | derrota cultura | 4/4 | 16/16 | 71/70 | 1447/1511 |
| 20261229 | 100 | derrota cultura | 4/4 | 16/16 | 72/64 | 1629/1484 |
| 20261236 | 93 | derrota ciência | 4/4 | 16/16 | 86/71 | 1510/1645 |
| 20261243 | 87 | vitória cultura | 4/4 | 16/16 | 67/63 | 1527/1340 |
| 20261250 | 147 | vitória ciência | 1/1 | 4/4 | 23/38 | 1006/1245 |
| 20261257 | 90 | derrota cultura | 4/4 | 16/16 | 64/71 | 1504/1600 |
| 20261264 | 148 | vitória ciência | 1/1 | 4/4 | 24/33 | 1001/1236 |
| 20261271 | 148 | vitória ciência | 1/1 | 4/1 | 16/27 | 985/1177 |
| 20261278 | 99 | derrota cultura | 4/4 | 16/16 | 77/69 | 1414/1627 |
| 20261285 | 94 | vitória cultura | 4/3 | 15/12 | 72/53 | 1519/1339 |
| 20261292 | 106 | vitória cultura | 3/1 | 8/4 | 58/5 | 1540/568 |
| 20261299 | 106 | vitória cultura | 4/3 | 15/12 | 77/54 | 1656/1325 |
| 20261306 | 88 | derrota cultura | 3/4 | 11/16 | 43/63 | 1172/1499 |
| 20261313 | 106 | derrota cultura | 3/4 | 12/16 | 57/76 | 1492/1549 |
| 20261320 | 112 | derrota ciência | 4/4 | 16/16 | 94/75 | 1792/1742 |
| 20261327 | 103 | derrota cultura | 2/5 | 9/20 | 36/104 | 1048/1863 |
| 20261334 | 102 | vitória cultura | 4/1 | 16/4 | 79/10 | 1742/657 |

Resumo que o script imprime no fim:

```
turno: menor 87, mediana 100, media 104.8, maior 148
vitorias do jogador 0: 10 | do rival: 10 | partidas sem fim: 0
  vitoria/cultura: 7
  derrota/cultura: 8
  derrota/ciencia: 2
  vitoria/ciencia: 3
tempo: 441465 ms
tecnologias do jogador 0 no fim: menor 10, mediana 12, maior 14
placar de cultura do jogador 0 no fim: menor 315, mediana 838, maior 920
edificios do jogador 0 no fim: menor 0, mediana 23, maior 34
BALANCE OK
```

O lote inteiro levou 441 s nesta máquina. As quatro partidas do passo 2 saíram
iguais, linha por linha, às quatro primeiras do lote, o que é a conferência de
que o instrumento repete:

```
semente 20261201 | turno  91 | vitoria  cultura   | cidades 4/4 | unid 16/16 | ed 34/18 | pop 74/62 | tech 13/11 | placar 915/894 | legado 1557/1496
semente 20261208 | turno  91 | vitoria  cultura   | cidades 4/3 | unid 16/8 | ed 32/0 | pop 56/50 | tech 13/10 | placar 910/325 | legado 1544/1243
semente 20261215 | turno  92 | derrota  cultura   | cidades 4/4 | unid 16/13 | ed 5/32 | pop 68/65 | tech 11/13 | placar 499/911 | legado 1433/1616
semente 20261222 | turno  92 | derrota  cultura   | cidades 4/4 | unid 16/16 | ed 23/21 | pop 71/70 | tech 12/12 | placar 759/903 | legado 1447/1511
```

O que o retrato final já diz, antes da curva:

- **Nenhuma partida chega a 168 unidades.** O maior total é 32 unidades somando
  os dois lados (semente `20261201`), o maior de um lado só é 20 (o rival na
  semente `20261327`, com 5 cidades). O jogador 0 termina com 4 a 16 unidades,
  mediana 16; o rival, com 1 a 20, mediana 16. O total por partida vai de 5 a 32.
- **O teto por cidade é o número que aparece no fim.** Em 15 das 20 partidas o
  jogador 0 termina exatamente no teto (4 unidades por cidade) e em 17 das 20 o
  rival também. Com 4 cidades o teto é 16, e 16 é o número que mais se repete na
  tabela.
- **Nenhuma partida chega ao limite.** O turno maior é 148, e 15 das 20 partidas
  fecham por cultura, 5 por ciência. Dominação não acontece nenhuma vez e o
  Legado não decide nada, porque nenhuma partida chega ao turno 300.
- **O placar é 10 a 10.** Na leva de 03/12/2026, documentada em
  `21-relatorio-balance.md`, era 11 a 9; aqui é 10 a 10.

O 168 do enunciado da tarefa é um número de antes do teto: na fase 9, sem teto,
o jogador 0 terminava com até 185 unidades (ver `21-relatorio-balance.md`,
"sem teto o jogador terminava com até 185 unidades"). No jogo de hoje, com o
teto de 4 por cidade, o retrato final não mostra espiral nenhuma. A seção 3
mostra se ela existe dentro da partida, escondida pelo retrato final.

## 3. A curva dentro da partida

Partida da semente `20261201`, a primeira do lote, medida pelo
`tools/medir_espiral.gd`. Turno aqui é o da curva: 90 avanços jogados, vitória
por cultura no fim. A tabela abaixo é um recorte da saída completa, nos turnos
de virada; a saída completa é reproduzível com o comando da seção 1, e o resumo
que o instrumento imprime no fim está transcrito logo abaixo da tabela.

| Turno | Unid. 0/1 | Total | Pop. 0/1 | Ouro 0/1 | Manut. 0/1 | Saldo 0/1 | Treinadas 0/1 | Cidades 0/1 |
|---|---|---|---|---|---|---|---|---|
| 1 | 1/1 | 2 | 1/1 | 23/22 | 0/0 | 3/3 | 0/0 | 1/1 |
| 5 | 1/1 | 2 | 2/2 | 35/34 | 0/0 | 3/3 | 0/0 | 1/1 |
| 10 | 2/1 | 3 | 4/3 | 50/49 | 0/0 | 3/3 | 1/0 | 1/1 |
| 15 | 2/2 | 4 | 7/5 | 69/66 | 0/0 | 4/4 | 0/1 | 2/2 |
| 20 | 2/5 | 7 | 10/7 | 90/85 | 0/1 | 5/3 | 1/0 | 3/2 |
| 25 | 5/8 | 13 | 16/10 | 118/91 | 0/4 | 6/1 | 3/0 | 4/2 |
| 30 | 10/7 | 17 | 19/13 | 147/106 | 1/1 | 5/5 | 0/0 | 4/3 |
| 34 | 16/6 | 22 | 24/16 | 157/137 | 7/0 | -1/9 | 2/0 | 4/3 |
| 35 | 16/5 | 21 | 25/16 | 157/146 | 7/0 | -1/9 | 1/0 | 4/3 |
| 40 | 15/5 | 20 | 30/20 | 154/197 | 6/0 | 0/12 | 0/1 | 4/4 |
| 48 | 16/16 | 32 | 36/27 | 160/285 | 7/6 | 1/6 | 1/3 | 4/4 |
| 60 | 16/15 | 31 | 46/37 | 205/384 | 7/5 | 3/9 | 3/2 | 4/4 |
| 75 | 16/16 | 32 | 61/49 | 340/591 | 7/6 | 12/17 | 0/1 | 4/4 |
| 90 | 16/16 | 32 | 74/62 | 533/957 | 11/6 | 16/29 | 0/0 | 4/4 |

Resumo que o instrumento imprime no fim:

```
resumo: semente 20261201 | fim no turno 90 (vitoria/cultura) | unidades no fim 16/16 | maior total 32 no turno 48
resumo: treinadas no total 56/49 | primeiro turno com 40 unidades no total: nunca | com 80: nunca | com 120: nunca
resumo: primeiro turno no teto: jogador 0 turno 34 | rival turno 24 | turnos no teto: 25/39
resumo: turnos com saldo negativo: 7/0 | maior divida: 1/0
MEDIR_ESPIRAL OK
```

### Quando as unidades começam a subir

No turno 10. Antes disso, nada é treinado: a partida nasce com 2 unidades por
lado (colono e guerreiro), o colono vira cidade no primeiro avanço e o estoque
cai para 1 unidade por lado, onde fica até o turno 9. A primeira unidade
treinada é do jogador 0, no turno 10. O rival treina a primeira no turno 12.
Daí em diante a subida é em degraus, e cada degrau é uma cidade nova: o teto
sobe de 4 para 8 quando a segunda cidade nasce (turnos 12 e 13), para 12 com a
terceira (turno 20 do jogador 0, turno 28 do rival) e para 16 com a quarta
(turno 23 do jogador 0, turno 39 do rival). O total passa de 10 no turno 21, de
20 no turno 32 e chega ao máximo de 32 no turno 48. Depois do turno 48 o total
nunca mais passa de 32: oscila entre 26 e 32 até o fim, no turno 90.

### Quando passam de 40, de 80 e de 120

Nunca. Nem de 40. O maior total da partida é 32, no turno 48, e o maior total
de todo o lote de 20 partidas também é 32. Os três limiares do enunciado ficam
sem turno nesta medição, e é isso que a tabela acima mostra: a curva sobe até
o teto e para, não sobe sem parar.

### O que acontece com o ouro nesse mesmo trecho

O ouro em estoque dos dois lados só sobe durante a subida das unidades, com
uma exceção curta. Do turno 10 ao turno 30, o ouro do jogador 0 vai de 50 para
147 e o do rival de 49 para 106, enquanto o total de unidades vai de 3 para 17.
Do turno 30 ao turno 48, o ouro do jogador 0 quase não anda (147 para 160) e o
do rival dispara (106 para 285), enquanto o total vai de 17 para 32. É nesse
trecho que o jogador 0 entra em dívida: saldo -1 e dívida 1 nos turnos 34 a 39
e no turno 42, sete turnos no total, com a manutenção em 7 e o rendimento em 6.
O estoque dele não cai, porque a regra trava o ouro em zero e a dívida é a
diferença que não coube no rendimento; o que acontece é que ele para de
crescer, ficando entre 154 e 157 do turno 33 ao turno 44. Depois do turno 48 o
ouro dos dois lados volta a subir forte, até 533 e 957 no turno 90, com o
estoque de unidades parado no teto. O ouro, portanto, não é o que segura a
subida: ele aperta por sete turnos, no meio da subida, e depois sobra.

## 4. O diagnóstico

### A manutenção de ouro chega a ficar negativa?

O saldo, que é rendimento menos manutenção, sim, por pouco e por pouco tempo.
Na curva da semente `20261201`, o saldo do jogador 0 fica em -1 nos turnos 34,
35, 36, 37, 38, 39 e 42: 7 turnos de 90, com dívida máxima de 1. O saldo do
rival nunca fica negativo nessa partida: o menor saldo dele é 0. O ouro em
estoque nunca fica negativo em nenhum dos dois lados, em nenhum turno, porque
a regra trava o estoque em zero (`maxi(0, ...)` em `avancar_turno`); no trecho
da dívida e depois dele, do turno 34 ao 90, o menor estoque do jogador 0 é 153,
nos turnos 43 e 44. A manutenção máxima
medida na curva é 11 (jogador 0, turnos 85 a 90, com edifícios somando) e 6
(rival). Em resumo: a manutenção morde, mas morde 1 de ouro, por 7 turnos, e
depois o rendimento cresce mais rápido que ela (saldo 16 e 29 no turno 90).

### O teto por população é alcançado?

Não, e ele nem entra na conta: no padrão medido, `teto_por_populacao` é 0,
desligado. A conta que vale é a do teto por cidade, e ela é alcançada cedo e
muitas vezes: o rival bate no teto pela primeira vez no turno 24 e o jogador 0
no turno 34, e eles passam 39 e 25 turnos no teto, respectivamente, de 90
jogados. No lote, 15 das 20 partidas terminam com o jogador 0 exatamente no
teto e 17 das 20 com o rival.

Se o teto por população fosse ligado, ele quase não morderia no lote medido.
A razão unidade por habitante no fim das 20 partidas vai de 0,04 a 0,80, com
máxima de 0,80 (o rival na semente `20261292`: 4 unidades para 5 habitantes).
Na curva, a razão máxima é 1,00, e só nos três primeiros turnos, quando há 1
unidade para 1 habitante; depois do turno 3 ela cai para 0,50 e segue caindo
até 0,22 e 0,26 no fim. Um teto de 2 unidades por habitante precisaria de razão
acima de 2 para morder, e isso não acontece em nenhuma das 20 partidas nem em
nenhum turno da curva. Um teto de 1 por habitante morderia só na abertura, nos
turnos em que a razão está em 1,00 e o teto seria 1 para 1 unidade, e depois
disso também não morderia mais: a razão máxima no fim do lote é 0,80, abaixo
de 1. É o mesmo resultado que já está comentado em `scripts/sim/jogo.gd`: a
razão nunca passou de 1,23 nas medições anteriores, e o teto de 2 ou de 4 por
habitante deu o mesmo resultado do jogo sem teto.

### Quem treina unidade é o jogador simulado ou a IA, e em que turno isso muda?

Os dois lados são a mesma IA, e a diferença é onde ela roda: o jogador 0, que
aqui é simulado, é dirigido pelo `IA.planejar` aplicado antes do avanço do
turno (o `_aplicar` do `balance.gd`), e o rival é dirigido pelo mesmo
`IA.planejar` dentro do avanço do turno (`jogar_rival`). Medido em unidades
treinadas acumuladas, na semente `20261201`:

- Turnos 1 a 10: 1 a 0 para o jogador 0. Ele treina primeiro, no turno 10.
- Turnos 11 a 20: 3 a 5 para o rival. O acumulado empata no turno 12 e no
  turno 15, e o rival passa à frente no turno 17.
- Turnos 21 a 30: 11 a 4 para o jogador 0. Ele retoma a liderança acumulada
  no turno 25 e não perde mais.
- Turnos 31 a 45: 12 a 11 para o jogador 0.
- Turnos 46 a 60: 15 a 13 para o jogador 0.
- Turnos 61 a 75: 10 a 13 para o rival.
- Turnos 76 a 90: 4 a 3 para o jogador 0.

Total: 56 treinadas pelo jogador 0 e 49 pelo rival, em 90 turnos. A liderança
acumulada muda duas vezes: o rival passa à frente no turno 17 e o jogador 0
retoma no turno 25. Nenhum dos dois lados para de treinar quando o outro está
no teto: o que treina é quem perdeu unidade no combate ou na defesa da cidade,
e o teto só decide se a unidade pronta sai da fila ou fica esperando.

E o estoque não conta o treino: 56 + 49 = 105 unidades treinadas na partida,
para um estoque final de 16 + 16 = 32. A diferença é fundação e morte. Cada
lado funda 4 cidades, e cada fundação consome um colono, então, descontadas as
4 fundações de cada lado, sobram cerca de 38 unidades perdidas do jogador 0 e
31 do rival em combate e na defesa das cidades, pela conta treinadas menos
fundações menos variação do estoque (2 iniciais + treinadas - fundações -
estoque final). O instrumento não separa fundação de morte turno a turno, e
essa separação é uma das medições que faltam, na seção 5.

### A partida que termina com mais unidades é também a mais longa?

Não, é o contrário. A partida com mais unidades é a da semente `20261201`, com
32 no total, e ela fecha no turno 91, entre as mais curtas do lote. As três
partidas mais longas são as de ciência com 1 cidade por lado: turnos 147, 148
e 148, com 8, 8 e 5 unidades no total, as três menores do lote. A correlação
entre turno de fim e total de unidades nas 20 partidas é de -0,85: quanto mais
longa a partida, menos unidades ela tem no fim. A explicação está na tabela:
partida longa é partida de 1 cidade, e com 1 cidade o teto é 4 unidades por
lado; partida curta é partida de 4 cidades, com teto de 16. O que decide o
estoque final não é o tempo, é o número de cidades.

### Onde o limite não pega, então

O teto por cidade pega no estoque, e pega bem: ele é o motivo de o total parar
em 32. O que ele não pega é o fluxo: com o estoque parado no teto, as cidades
continuam treinando uma unidade nova a cada unidade perdida, 105 treinadas em
90 turnos na semente medida, e cada turno percorre o estoque inteiro. A
manutenção não pega no fluxo porque ela é 1 de ouro por unidade acima da
isenção e o rendimento cresce com a população e com os edifícios: depois do
turno 48 o saldo é positivo e crescente dos dois lados. E a cultura pega antes
de qualquer espiral longa existir: 15 das 20 partidas fecham por cultura, com
mediana de 100 turnos, e nenhuma partida do lote chega perto dos 300 turnos.
A espiral de 168 unidades, como estoque, não existe no jogo de hoje; como
fluxo de reposição, ela existe, e é ela que o tempo de partida paga.

Uma exceção registrada: o teto segura a produção, não o estoque. Na semente
`20261327` o jogador 0 termina com 9 unidades e 2 cidades, acima do teto de 8.
O teto caiu quando ele perdeu cidades, e o estoque que já existia ficou acima
dele. É um caso só, em 40 lados medidos, e não muda o diagnóstico, mas mostra
que "estar no teto" e "estar abaixo do teto" não são a mesma coisa quando a
cidade se perde.

## 5. Três alavancas candidatas

Só proposta. Nenhuma foi implementada nesta tarefa, e nenhuma das três muda
`scripts/`: cada uma é uma configuração que o `balance.gd` já aceita, ou uma
medição nova com o instrumento desta tarefa.

### 1. Deixar a partida durar: afrouxar o fim por cultura

**A proposta.** Subir a meta de cultura de 900, ou rodar uma leva com o fim
por cultura desligado, para que as partidas cheguem perto dos 300 turnos e a
curva tenha tempo de mostrar o que acontece depois do turno 150.

**O que já está medido a favor.** 15 das 20 partidas fecham por cultura, com
mediana de 100 turnos e maior de 148; nenhuma chega ao limite. Na curva, o
estoque para no teto no turno 48 e fica parado até o turno 90, então tudo o
que se sabe sobre a espiral depois do turno 90 é nada. Se a espiral existe,
ela só aparece numa partida que dure.

**O que ainda falta medir.** Uma leva de 20 sementes com a meta de cultura
maior (ou com a vitória por cultura fora), medindo turno de fim, unidades no
fim, treinadas por turno depois do turno 150 e tempo de leva. Sem essa leva,
não dá para dizer se o teto por cidade segura o estoque até o turno 300 ou se
algum outro caminho (cidade perdida e reconquistada, teto que sobe com a
quinta cidade) deixa o estoque passar de 32.

### 2. Apertar o teto que já morde: teto por cidade de 4 para 3, ou teto por população de 1 por habitante

**A proposta.** Rodar uma leva com `--teto-cidade=3` e outra com `--teto=1`,
comparando com o padrão desta medição.

**O que já está medido a favor.** O teto por cidade é o limite que decide o
estoque final: 15 e 17 das 20 partidas terminam exatamente nele, e a curva
mostra os dois lados passando 25 e 39 turnos nele. O teto por população, por
outro lado, não morderia no lote de hoje: a razão máxima é 0,80 unidade por
habitante, então 2 por habitante não morderia em partida nenhuma, e 1 por
habitante só morderia na abertura, nos turnos em que a razão está em 1,00.

**O que ainda falta medir.** As duas levas, com unidades no fim, treinadas
por turno, tempo de leva e condições de fim. A pergunta que elas respondem é
diferente para cada uma: a de teto 3 diz quanto do fluxo some quando o estoque
cai de 16 para 12 por lado, e a de teto 1 por habitante diz se o teto por
população passa a ser o limite quando a população cresce e o número de cidades
não cresce junto. Sem as levas, as duas são palpite.

### 3. Cobrar a reposição: manutenção que cresce com o estoque

**A proposta.** Rodar uma leva com a isenção menor (1 unidade por cidade em
vez de 2) ou com a manutenção por unidade acima da isenção maior que 1 de
ouro, medindo treinadas por turno e ouro no fim, não só o estoque final.

**O que já está medido a favor.** A manutenção de hoje não freia a reposição:
o saldo negativo dura 7 turnos e a dívida máxima é 1, o ouro em estoque chega
a 533 e 957 no fim da curva, e mesmo assim são 105 unidades treinadas em 90
turnos. O custo que a reposição paga hoje é tempo de máquina, não ouro: cada
unidade treinada é uma unidade a mais para a simulação percorrer no turno
seguinte, e o estoque parado no teto esconde esse custo do retrato final.

**O que ainda falta medir.** A leva com a manutenção maior, e, antes dela, a
separação que o instrumento de hoje não faz: quantas das unidades treinadas
viram cidade (fundação), quantas morrem em combate e quantas morrem na defesa
da cidade, por turno. Sem essa separação, não dá para dizer se a manutenção
maior frearia o treino ou só frearia a fundação, que é o que faz o teto subir.

## O que esta medição não cobre

- **Dificuldade para humano.** As duas pontas são a mesma IA, então o lote
  mede se o jogo fecha e por qual caminho, não se é desafiador.
- **Uma máquina, uma versão.** Os tempos (441 s o lote, 27 s a curva) são
  desta máquina com o Godot 4.7.2; o que fecha a partida é determinístico e
  não depende do hardware, mas os minutos por partida dependem.
- **Semente fixa é amostra pequena.** Vinte partidas ordenam as condições de
  fim e o teto que morde, não provam probabilidade. Para afirmar taxa seria
  preciso multiplicar o lote.
- **Uma curva só.** A seção 3 é uma partida, a da semente `20261201`. As
  outras 19 partidas têm o retrato final na seção 2, mas não a curva. A
  afirmação "o total nunca passa de 32" vale para o lote; a afirmação "o
  estoque para no turno 48 e fica parado" vale para a semente medida.
