# Varredura do teto por cidade

> **Medição feita em 06/12/2026.** Repositório `VRamses/civ-proto`, branch
> `main` em `3117b04` ("Merge pull request #2 from
> VRamses/provas/config-pesquisa-retrato"), medido no branch
> `varredura/teto-por-cidade`. Motor Godot `4.7.2.stable.official.ed1daf0bf`,
> Linux, tudo `--headless`, com `--import` antes da primeira partida.
> **As rodadas rodaram no commit `62e06b1`** ("Instrumento: a marca de teto
> é `>=`, não `==`"). Nada em `scripts/` foi alterado: só leitura, e o
> instrumento novo vive em `tools/`.
>
> Parâmetros de base do `balance.gd`: `SEMENTE_BASE := 20261201`,
> `TURNO_LIMITE := 300`, 20 partidas por valor, sementes de `20261201` a
> `20261334` de sete em sete, mapa 34x24, a mesma IA nos dois lados. Nada de
> `--legado` nem `--sem-legado`: o padrão. Uma variável por vez.

## 1. Como foi medido

O instrumento é `tools/varredura_teto.gd`. Ele copia a montagem de partida
do `balance.gd`, linha por linha: as mesmas 20 sementes, o mesmo mapa, o
mesmo limite de 300 turnos, a mesma IA nos dois lados, a mesma contagem de
turno (o contador sobe antes da checagem de fim), e acrescenta, por
partida, o ouro final de cada lado e a marca de teto. O ouro é lido de
`jogo.jogador(dono).get("ouro", 0)`, a mesma leitura do `medir_espiral.gd`;
o `balance.gd` não imprime ouro. A marca de teto é `unidades >=
teto_de_unidades(dono)` com teto maior que zero.

O `>=`, e não o `==` da primeira versão, porque o teto pode ser
ultrapassado: ele é `teto_por_cidade * max(1, cidades)` e o lado perde
cidade depois de treinar. Na semente 20261327 o lado 0 termina com 2
cidades e 9 unidades, teto 8, e o `==` marcaria esse lado com `-`, que é
dizer "não encostou no teto" sobre um lado que passou dele. Com a regra
certa, o teto 4 tem 33 lados no teto em 40, e não 32. O teto é
`ISENCAO_POR_CIDADE := 2`, constante em `scripts/sim/jogo.gd:82`, e não
muda quando o teto muda: a varredura isola só o teto.

A guarda é `tools/comparar_guarda.py`. Ela carrega dentro dela as 20
linhas canônicas medidas pelo Victor em Windows, no `5f18a94`, e confere
campo a campo os dez campos de cada linha, mais o resumo e o `BALANCE OK`.
O ouro fica fora da comparação, porque é campo novo. O documento 49 não
serve como referência aqui: ele não tem as 20 linhas impressas (só 4 de
exemplo na seção 1; as 20 estão na tabela da seção 2, sem `ed`, `tech` nem
`placar`) e não existe na `main` (vive no branch do PR #1).

## 2. A guarda

A rodada da guarda, `tools/balance.gd -- --teto-cidade=4`, deu `GUARDA
OK`: as 20 linhas bateram campo a campo nos dez campos com as 20
canônicas, mais o resumo (`turno: menor 87, mediana 100, media 104.8,
maior 148`, `vitorias do jogador 0: 10 | do rival: 10 | partidas sem fim:
0`) e o `BALANCE OK`, em 452 s. Entre o `5f18a94` e o `3117b04` nada mudou
em `scripts/`, então a guarda vale no commit rebaseado.

O cruzamento do instrumento é a mesma conferência na linha do
`--teto-cidade=4` da varredura: o comparador, rodado contra o log do
instrumento, também deu `GUARDA OK`, com o mesmo resumo e o `BALANCE OK`.
O ouro da semente 20261201 no teto 4 é 533/957, o da linha 206 do
documento 49, no turno 90. A guarda foi validada por sabotagem em Windows:
campo trocado, linha retirada e `BALANCE OK` apagado deram os três
`GUARDA FALHOU` com saída 1, e o casamento é por semente, não por
contagem.

## 3. Rodada 1: o teto por cidade

Definições da tabela: unidades somadas é a soma dos dois lados por
partida; cidades por lado é a média e o máximo sobre os 40 lados, com o
total por partida ao lado; ouro é a média por lado no fim; tecnologias é a
média por lado no fim; no teto é a contagem por lado, e `-` quando o teto
está desligado. Turno médio é a média dos turnos de fim, com a mediana
entre parênteses.

| Teto por cidade | Turno médio (mediana) | Fim (vitória/cultura, derrota/cultura, derrota/ciência, vitória/ciência) | Unidades somadas (média / maior) | Cidades por lado (média / maior), e o total por partida (média / maior) | Ouro final por lado (média / maior) | Tecnologias por lado (média) | No teto (jogador 0 / rival) |
|---|---|---|---|---|---|---|---|---|
| 0* | 143,1 (129) | 10, 6, 0, 2 | 135,7 / 194 | 3,3 / 4 (6,6 / 8) | 375,6 / 5193 | 12,6 | não há |
| 2 | 102,2 (96) | 8, 6, 1, 5 | 12,8 / 20 | 3,2 / 5 (6,5 / 10) | 1235,3 / 2434 | 12,1 | 17 / 17 |
| 3 | 104,3 (98) | 7, 8, 0, 5 | 18,6 / 30 | 3,2 / 6 (6,5 / 10) | 1108,8 / 2256 | 12,2 | 16 / 16 |
| 4 | 104,8 (100) | 7, 8, 2, 3 | 25,0 / 32 | 3,2 / 5 (6,5 / 8) | 911,1 / 2285 | 12,1 | 16 / 17 |
| 5 | 109,9 (103) | 5, 8, 1, 6 | 30,6 / 40 | 3,2 / 5 (6,5 / 8) | 753,6 / 2285 | 12,2 | 15 / 14 |
| 6 | 111,0 (104) | 6, 9, 0, 5 | 37,0 / 48 | 3,2 / 4 (6,5 / 8) | 566,5 / 2314 | 12,2 | 17 / 15 |
| 8 | 119,2 (112) | 6, 10, 0, 4 | 48,8 / 64 | 3,2 / 4 (6,5 / 8) | 371,2 / 2521 | 12,3 | 12 / 12 |

\* O teto 0 é parcial: 18 das 20 partidas, sem `BALANCE OK`. Ver a seção 4.

O placar de vitórias fica equilibrado em todos os valores (10 a 13 para o
jogador 0, 7 a 10 para o rival), e a cultura decide a maioria das partidas
em todos eles. Nenhuma partida ficou sem fim nas seis rodadas completas.

## 4. O teto 0: a rodada que não coube em 30 minutos

O teto 0 não terminou. A rodada foi interrompida por um reinício do
ambiente às 20:49, com 18 das 20 partidas completas, e não seria
terminada dentro do limite de qualquer jeito: a última partida completa é
a semente 20261320, no turno 131, e o jogo 19 (semente 20261327) estava no
turno 120 quando o processo morreu. Cada partida do teto 0 leva de 50 a
190 segundos. A rodada não foi rodada de novo: é determinística: mesmas
sementes, mesmo código, e cairia no mesmo limite.

Não é travamento: o log parcial tem zero `SCRIPT ERROR` e zero `FALHOU`,
e o arquivo de progresso mostrava partida atrás de partida. O que
estourou foi o tempo, e o tempo é o achado. Sem teto, o turno médio sobe
para 143,1 (mínimo 108, máximo 234, contra 104,8 no teto 4), as unidades
somadas vão a 135,7 de média e 194 de máximo (contra 25,0 e 32 no teto 4),
e a rodada inteira passa de 30 minutos. O ouro médio cai para 375,6 por
lado, com um máximo de 5193 num lado só, e a dispersão é muito maior que
nos outros valores. As 18 partidas entram na tabela como parciais,
marcadas, e não como se fossem 20.

## 5. O `BALANCE OK` de cada rodada

Rodada sem `BALANCE OK` é rodada que não conta. O instrumento só imprime
`BALANCE OK` quando as 20 linhas estão presentes; se faltar alguma,
imprime `INCOMPLETO: N de 20` e sai com 1, porque a rodada 2 não tem
guarda canônica e a contagem é a única proteção. Os tempos são os do
próprio instrumento, em Linux.

- `--teto-cidade=2`: `BALANCE OK`, tempo 259839 ms.
- `--teto-cidade=3`: `BALANCE OK`, tempo 355247 ms.
- `--teto-cidade=4`: `BALANCE OK`, tempo 443953 ms.
- `--teto-cidade=5`: `BALANCE OK`, tempo 566802 ms.
- `--teto-cidade=6`: `BALANCE OK`, tempo 640809 ms.
- `--teto-cidade=8`: `BALANCE OK`, tempo 894984 ms.
- `--teto-cidade=0`: sem `BALANCE OK`, 18 de 20 partidas em 30 minutos.
  Ver a seção 4.

A guarda, `tools/balance.gd -- --teto-cidade=4`, também terminou com
`BALANCE OK`, em 451876 ms.

## 6. Fechamento

O que muda de forma monotônica com o teto é quase tudo que tem número.
As unidades somadas crescem perto de uma reta: 12,8, 18,6, 25,0, 30,6,
37,0 e 48,8, cerca de 6 unidades por ponto de teto, um pouco abaixo de
teto vezes 6,5 cidades por partida, porque nem todo lado termina no teto.
O ouro final cai na mesma direção, sem exceção: 1235, 1109, 911, 754, 567
e 371: cada ponto a mais de teto custa em média 144 de ouro por lado em
manutenção. O turno médio cresce junto, de 102,2 para 119,2. O que não se
mexe é a expansão e a pesquisa: cidades por lado ficam em 3,2 em todos os
valores, e tecnologias por lado entre 12,1 e 12,3. O teto muda o tamanho
do exército e o preço dele, não o mapa nem a ciência.

O joelho da curva está entre o 6 e o 8, e é na coluna do teto, não na das
unidades. Até o 6, de 72% a 85% dos lados terminam no teto, e a regra ainda
decide o estoque. No 8, só 60% terminam nele: o jogo acaba por cultura ou
ciência antes de o teto ser alcançado, e a regra passa de teto a
decoração. O outro joelho é o do ouro: a queda é constante, mas no 8 o
ouro médio é um terço do do 2, e a manutenção passa a comer quase tudo o
que entra. Do outro lado, o teto 0 mostra o extremo oposto: sem teto o
jogo não fica mais curto, fica mais longo e mais lento: 143,1 turnos de
média e uma rodada que não cabe em 30 minutos.

Eu recomendaria ao dono testar em jogo a faixa de 3 a 6, um passo para
cada lado do 4 atual. Nessa faixa o teto continua decidindo o estoque (de
72% a 82% dos lados terminam nele), o ouro varia de 1109 a 567, e a pressão
econômica aparece sem sufocar, e o turno médio fica entre 104 e 111. O 2
faz do teto o jogo inteiro, com ouro sobrando e partidas curtas, e o 8 faz
dele decoração, com ouro escasso e partidas longas. A escolha não é
minha: é do dono, e o que a curva diz é só onde a regra ainda manda e
onde ela some.
