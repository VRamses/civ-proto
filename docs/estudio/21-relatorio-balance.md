# Relatório de balanceamento da fase 9

Medição feita em 02/12/2026, nesta máquina (Ryzen 5 5500, 6 núcleos, Windows), com o Godot 4.7.2
estável. As 20 partidas são jogadas pela própria simulação, com a IA do rival comandando os dois lados:
o que se mede é a regra, não a habilidade de quem está no teclado. Tudo determinístico, com sementes
fixas de `20261201` a `20261334`, de sete em sete.

## Como reproduzir

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\rodar_balance.ps1
```

O script roda `tools/balance.gd` em um processo só e grava a saída bruta em
`docs/estudio/balance-saida.txt`. Para uma amostra curta, `-Sementes "20261201,20261250"` joga só
essas sementes. O lote inteiro levou 611 s na repetição de 02/12/2026, perto de dez minutos; a partida mais
rápida (59 turnos) fecha em menos de um minuto e a mais longa (301 turnos) leva por volta de dois minutos e
meio.

## As 20 partidas

Colunas: semente, turno em que a partida fechou, fase e condição, cidades do jogador 0 e do rival,
unidades, população, tecnologias concluídas, placar de cultura acumulada dos dois lados e Legado dos
dois lados.

```
semente 20261201 | turno 146 | vitoria  cultura   | cidades 5/3 | unid 164/18  | pop 133/94  | tech 11/11 | placar 903/648 | legado 1982/1824
semente 20261208 | turno 133 | vitoria  cultura   | cidades 5/4 | unid  74/48  | pop 114/101 | tech 11/11 | placar 901/586 | legado 2014/1748
semente 20261215 | turno 184 | derrota  cultura   | cidades 4/4 | unid 154/49  | pop 149/138 | tech 13/13 | placar 845/904 | legado 2097/2630
semente 20261222 | turno 153 | derrota  cultura   | cidades 4/4 | unid 114/38  | pop 114/113 | tech 12/12 | placar 739/904 | legado 1773/2045
semente 20261229 | turno  89 | vitoria  dominacao | cidades 7/0 | unid 112/0   | pop  98/0   | tech  9/7  | placar 570/254 | legado 1842/455
semente 20261236 | turno  92 | vitoria  dominacao | cidades 9/0 | unid 168/0   | pop 141/0   | tech 10/7  | placar 557/267 | legado 2332/492
semente 20261243 | turno 194 | vitoria  cultura   | cidades 4/4 | unid 121/50  | pop 152/149 | tech 13/13 | placar 903/889 | legado 2120/2784
semente 20261250 | turno  59 | vitoria  dominacao | cidades 6/0 | unid  61/0   | pop  58/0   | tech  7/5  | placar 315/123 | legado 1359/269
semente 20261257 | turno 178 | vitoria  cultura   | cidades 4/4 | unid 163/24  | pop 137/134 | tech 13/12 | placar 901/875 | legado 2197/2488
semente 20261264 | turno 301 | vitoria  legado    | cidades 0/0 | unid   2/2   | pop   0/0   | tech 10/10 | placar 301/301 | legado 554/554
semente 20261271 | turno 117 | vitoria  cultura   | cidades 4/4 | unid 119/32  | pop  80/90  | tech 10/10 | placar 901/495 | legado 1523/1672
semente 20261278 | turno 301 | vitoria  legado    | cidades 0/0 | unid   2/2   | pop   0/0   | tech 10/10 | placar 301/301 | legado 554/554
semente 20261285 | turno 155 | vitoria  cultura   | cidades 4/4 | unid 142/27  | pop 124/111 | tech 12/12 | placar 908/709 | legado 1836/2178
semente 20261292 | turno 301 | vitoria  legado    | cidades 0/0 | unid   2/2   | pop   0/0   | tech 10/10 | placar 301/301 | legado 554/554
semente 20261299 | turno 194 | vitoria  cultura   | cidades 4/4 | unid 110/24  | pop 168/146 | tech 13/13 | placar 900/898 | legado 2343/2816
semente 20261306 | turno 158 | vitoria  cultura   | cidades 5/2 | unid  93/0   | pop 134/62  | tech 12/11 | placar 904/578 | legado 2386/1567
semente 20261313 | turno 301 | derrota  legado    | cidades 0/1 | unid   2/1   | pop   0/53  | tech 10/12 | placar 301/600 | legado 554/2595
semente 20261320 | turno 301 | vitoria  legado    | cidades 0/0 | unid   2/2   | pop   0/0   | tech 10/10 | placar 301/301 | legado 554/554
semente 20261327 | turno 116 | vitoria  dominacao | cidades 7/0 | unid 121/0   | pop 128/0   | tech 10/8  | placar 608/336 | legado 2213/629
semente 20261334 | turno 196 | vitoria  cultura   | cidades 5/2 | unid 159/2   | pop 179/83  | tech 13/12 | placar 901/728 | legado 2795/2201
```

Resumo que o script imprime no fim:

```
turno: menor 59, mediana 178, media 183.4, maior 301
vitorias do jogador 0: 17 | do rival: 3 | partidas sem fim: 0
tecnologias do jogador 0 no fim: menor 7, mediana 11, maior 13
placar de cultura do jogador 0 no fim: menor 301, mediana 845, maior 908
BALANCE OK
```

A mediana do script é o valor de índice central da lista ordenada (178). Pela média dos dois valores
centrais, 158 e 178, a mediana é 168. As duas contas estão aqui para não haver número sem origem.

## O que fecha a partida

| Condição | Partidas | Turnos | Resultado |
|---|---|---|---|
| Cultura | 11 | 116 a 196, mediana 158 | 9 vitórias do jogador 0, 2 do rival |
| Dominação | 4 | 59 a 116 | 4 vitórias do jogador 0 |
| Legado no limite | 5 | 301 | 4 vitórias do jogador 0, 1 do rival |

Todas as 20 partidas fecham: nenhuma fica em `jogando`. O jogador 0 vence 17 e o rival 3, o que é a
assimetria mais forte do lote e está discutida abaixo.

O limite de turnos é `300`: o contador termina em `301` porque a checagem acontece depois do avanço do
turno, então a partida que chega lá jogou 300 turnos de verdade.

## Gargalo por caminho

**Cultura fecha no prazo.** A meta é 900 e o caminho leva de 116 a 196 turnos, com folga de mais de cem
turnos até o limite. O rendimento medido no diagnóstico de 300 turnos foi de 262 de cultura acumulada
no turno 60, 737 no 120, 1067 no 160 e 3624 no 300, ou seja, a meta é atingida por volta do turno 148,
o que bate com a mediana de 158 do lote.

**Ciência é o gargalo real.** O jogador 0 termina com 7 a 13 tecnologias, mediana 11, de 30 possíveis.
No ritmo do fim de jogo (cerca de uma tecnologia a cada 15 turnos) chegar a 30 levaria mais de 450
turnos, muito além do limite. Nas 20 partidas a vitória por ciência não aconteceu nenhuma vez, e o
diagnóstico de 300 turnos mostrou 18 de 30 no turno 300, ainda longe. A meta de 30 está fora do
alcance do jogo como ele é hoje.

**Dominação fecha cedo quando fecha, e trava quando os dois lados se arruínam.** Nas 4 partidas de
dominação o rival foi zerado entre os turnos 59 e 116, sempre com o jogador 0 em 6 a 9 cidades. Nas 5
partidas que chegaram ao limite, 4 terminaram com os dois lados em zero cidade e 2 unidades cada, e 1
com o rival sobrevivendo com uma cidade. Nesses casos ninguém pode vencer por dominação (a condição
exige que o rival fique sem cidade e sem unidade e que o dono tenha cidade), então a partida arrasta
até o limite e o Legado decide. É um fim tecnicamente correto e narrativamente fraco.

**Unidade sem teto é o custo escondido.** O jogador 0 termina com 2 a 168 unidades, o rival com 0 a 50,
e não existe custo de manutenção nem limite por população. Isso explica boa parte da dominação (sempre
sobra unidade para cercar cidade) e também o tempo de cada partida, porque a simulação percorre todas as
unidades em todo turno.

## Ajustes aplicados nesta fase, com antes e depois

**Placar de cultura separado do saldo.** O campo `cultura` do jogador é saldo de verdade: a expansão
automática de território o gasta, então ele sobe e desce. Usá-lo como placar de vitória fazia a barra
andar para trás e a vitória cultural nunca fechar. Medido no diagnóstico de 300 turnos antes do ajuste,
o saldo oscilou 48, 30, 30, 63, 124, 125 e 99, e a partida não fechava por cultura em nenhum momento.
Depois do ajuste, `cultura_total` é o acumulado que só cresce e é ele que a vitória lê. No lote, 11 das
20 partidas fecham por cultura.

**Limite de turnos com vencedor.** Antes, passar do limite declarava derrota sem vencedor, com o motivo
"O limite de 300 turnos acabou sem vitória". Agora o limite avalia o Legado, fecha a partida com
vencedor e escreve o motivo com os dois placares, e empate no Legado vai para o dono da vez. No lote, 5
partidas usam esse caminho, todas com motivo e vencedor preenchidos.

## Propostas para a próxima fase, não aplicadas

1. **Teto ou manutenção de unidade por população.** A manutenção foi implementada na fase 11 com isenção de
   duas unidades por cidade e um de ouro por unidade paga, sem medir de novo o teto por população, que
   continua desligado. O efeito medido está na seção da fase 11.
2. **Meta de ciência de 30 para 14**, ou dobrar o rendimento por turno. Com a mediana de 11 tecnologias
   no turno 160, 14 é a meta que a árvore entrega dentro do limite. Medir as duas opções antes de fixar.
3. **Fim imediato por Legado quando os dois lados ficam sem cidade.** Hoje isso espera o turno 301; o
   estado já contém a informação para fechar na hora, e quatro partidas do lote economizariam 150 turnos
   cada uma.
4. **Compensar a segunda posição do rival.** O jogador 0 vence 17 de 20 porque joga primeiro e ataca
   primeiro. Antes de mexer no número de unidades, vale testar ordens alternadas de ataque por turno.

## Repetição depois da fase 7

O lote foi rodado de novo em 02/12/2026, com a diplomacia já no código, para conferir que a fase nova não
mexeu no balanceamento sem querer. Mesmas 20 sementes, mesma versão de motor: a tabela saiu igual, linha
por linha, e o resumo também (17 vitórias do jogador 0, 3 do rival, mediana 178, nenhuma partida sem fim).
O lote levou 611 s, perto de dez minutos.

A explicação é a regra que a fase 7 fixou: a diplomacia muda o comportamento da IA em um ponto só, o rival
não atacar com tratado em vigor, e a partida começa sem tratado. Como nenhuma das 20 sementes assina
tratado, o lote mede o mesmo jogo de antes. Se a F7 tivesse mexido na agressão do rival por outro caminho,
a repetição teria acusado.

## O que a fase 10 mediu e fixou

As três propostas desta lista que dependiam de medição foram medidas na fase 10, uma leva de 20 sementes
por configuração, e fixadas com o número medido em `scripts/sim/jogo.gd`. O padrão que ficou: teto de 4
unidades por cidade, meta de ciência de 14 tecnologias, ciência por turno em 1,5 vez o base e fim
imediato por Legado quando nenhum dos dois lados tem cidade nem colono.

Medido com esse padrão, nas mesmas 20 sementes: **16 partidas por ciência e 4 por cultura**, jogador 20 e
rival 0, turno mediano **139** (menor 117, maior 232), jogador terminando com **14 a 19 unidades** em vez
das 185 de antes, e a leva inteira em **169 s** de máquina em vez dos 840 s da linha sem alavanca. Nenhuma partida sem fim, e
nenhuma terminada no limite de 300 turnos.

Dois custos ficam registrados: a vitória por dominação não acontece mais sozinha, porque o teto impede o
cerco com trinta unidades, e o placar de 20 a 0 é artefato da ferramenta, que dirige só o lado do jogador
0. A matriz completa das sete configurações, o defeito de fundação da IA que a leva achou e as provas
novas estão no [contrato da fase 10](23-contrato-fase-10.md).
## O que a fase 11 mediu

A fase 11 cobrou ouro pela manutenção de unidade e de edifício, deu à felicidade local o papel de
multiplicador de produção e tirou a defesa da cidade do código para o dado. A medição usou a mesma leva de
20 sementes e a mesma configuração padrão da fase 10, sem alavanca nenhuma, para isolar o efeito da regra
nova: o teto por cidade continua 4, a meta de ciência continua 14, a ciência por turno continua em 1,5 vez
e o fim imediato por Legado continua ligado.

Medido: **17 vitórias do jogador 0 e 3 do rival, 16 delas por cultura e uma por ciência, e as 3 derrotas
também por cultura**. Nenhuma partida ficou sem fim. O turno mediano foi **93** (menor 84, maior 122), a
leva inteira levou **144 s**, e o jogador 0 terminou com **2 a 16 unidades** (mediana 11) em vez das 14 a 19
da fase 10.

A contagem de edifício da linha de medição é o que explica o resto. O jogador 0 fecha com **2 a 21 edifícios, mediana 10**, e o rival com 0 a 10. Antes desta fase a IA não construía nenhum edifício: o
diagnóstico de 160 turnos da fase 10 lia `ed=0` em toda amostra, porque `_producao` do rival só olhava
unidade. Corrigido o rival, que agora lê `felicidade` e `teto_unidades` e escolhe edifício quando falta
felicidade ou espaço de unidade, os dois lados passaram a construir, e com edifício de cultura na cidade a
vitória cultural fecha antes da científica.

Duas mudanças empurram o mesmo resultado e esta leva não separa as duas: o rival que passou a construir, e
os 25% a mais de produção da cidade contente, que encurtam todo custo. O custo de leitura é direto: a
**meta de ciência de 14 parou de ser alcançável na prática**, porque a mediana de tecnologias no fim é 11 e
19 das 20 partidas fecham por cultura perto do turno 90. O padrão de ciência que a fase 10 fixou foi medido
antes de a IA construir, então ele vale para outro jogo.

O que fica proposto e não aplicado: remedir o teto de cultura de 900 com a IA construindo, ou espaçar a
ordem de construção do rival para que a cultura não domine antes da era industrial. As duas opções mexem em
número que o autor escolheu, então a decisão é dele, com esta medição na mão. O placar de 17 a 3 continua
sendo artefato de a ferramenta dirigir só o jogador 0, mas some a pista de que a segunda posição era a
única explicação: o rival ganha 3 partidas fechando cultura primeiro, o que a versão anterior do lote não
mostrava.

## O que esta medição não cobre
- **Dificuldade para humano.** As duas pontas são a mesma IA, então o lote mede se o jogo fecha e por
  qual caminho, não se é desafiador. Essa resposta só o teste de usabilidade com uma pessoa de fora dá,
  e ele foi adiado pelo autor.
- **Uma máquina, uma versão.** Os tempos são desta máquina com o Godot 4.7.2; o que fecha a partida é
  determinístico e não depende do hardware, mas os minutos por partida dependem.
- **Semente fixa é amostra pequena.** Vinte partidas ordenam as condições de fim, não provam
  probabilidade. Para afirmar taxa seria preciso multiplicar o lote por dez.
