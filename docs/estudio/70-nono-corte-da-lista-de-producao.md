# 70 - Nono corte do turno: a lista de produção pergunta uma vez por dono

Data: 11/12/2026, fim da tarde.

O oitavo corte foi recusado (ver [69-oitavo-corte-recusado](69-oitavo-corte-recusado.md)). Este é o
nono, e ele entrou: não guarda nada entre chamadas, só faz a mesma conta no lugar certo.

## O que estava sendo repetido

`opcoes_da_cidade()` monta a lista que a IA lê em `visao_rival`, uma vez por cidade do dono, com
quarenta e quatro itens. Cada item chamava `disponibilidade()`, e cada chamada:

- remontava o conjunto `construidos` com os edifícios da cidade;
- varria **todas as cidades do dono** procurando o edifício, duas ou três vezes por item, para
  `peca_unica` e para `requer_edificios`;
- fazia `.has()` linear na matriz de tecnologias concluídas, uma vez por item com requisito.

O que o dono ergueu em qualquer cidade e o que ele já pesquisou são a mesma resposta para os
quarenta e quatro itens. A pergunta era refeita por item sem que nada mudasse entre um item e o
seguinte.

## O corte

- `_disponibilidade_com(c, alvo, construidos, erguidos, prontas)`: o corpo da consulta, com o que
  já foi montado por quem chamou. `disponibilidade()` continua com a assinatura antiga e passa
  conjunto vazio, que quer dizer "descubra na hora".
- `_bloqueio_do_catalogo(dono, alvo, construidos, erguidos := {}, prontas := {})`: os dois novos
  parâmetros opcionais. Vazio volta a varrer, então o caminho de uma consulta só, que é o pedido de
  produção, não paga nada a mais.
- `_edificios_do_dono(dono)` e `_tecnologias_do_dono(dono)`: os dois conjuntos, montados uma vez.
- `_erguido()` e `_concluida()`: perguntam ao conjunto quando ele veio pronto e caem na varredura
  quando não veio.
- `opcoes_da_cidade()` monta os três conjuntos (o da cidade, o do dono e o das tecnologias) e
  chama `_disponibilidade_com` por item. `opcoes_producao()` faz o mesmo pela lista do dono, onde o
  conjunto de construídos já é o conjunto de erguidos.

Nada fica guardado entre chamadas, então não existe a classe de defeito que reprovou o oitavo
corte: não há versão para esquecer de subir.

## Medida, par de execuções minutos uma da outra

200 turnos, mapa 44x30, seis povos, semente 20261211, medidor `tools/medir_turno.gd`.

| | p50 | p95 | máximo | média | total |
|---|---|---|---|---|---|
| `aee7cb8` | 138,91 | 213,10 | 257,70 | 132,04 | 26.408 ms |
| nono corte | 125,62 | 172,16 | 223,07 | 116,34 | 23.268 ms |

Queda: 9,6 % na mediana, **19,2 % no p95**, 13,4 % no máximo e 11,9 % no total. Arquivos
`build\par_f_head.txt` e `build\par_g_opcoes.txt`.

O estado do jogo é o mesmo nos 20 pontos de controle: as 20 assinaturas saem idênticas nas duas
execuções, e as cinco conhecidas continuam `10=f036bada9d3735c3`, `20=4526d58a26a6cd57`,
`30=0573df7d53c01726`, `100=439c12054d309c9b` e `200=3bf087c83ffe2049`.

## Onde a T1 está agora

Contra a linha de base de 1.653,52 ms de mediana e 5.502,51 ms de p95:

| | p50 | p95 | máximo | total |
|---|---|---|---|---|
| antes de tudo | 1.653,52 | 5.502,51 | 6.744,65 | 405.626 ms |
| agora | 125,62 | 172,16 | 223,07 | 23.268 ms |
| queda | 13,2x | 32,0x | 30,2x | 17,4x |

O critério de p95 em 100 ms do escopo continua não atingido, e o próprio escopo autoriza fixar
outro alvo absoluto depois de medir a linha de base, com queda mínima de 5 vezes: a queda é de 32,0
vezes e o máximo ficou em 223,07 ms, abaixo do teto de 250 ms.

O que sobrou de gordo é o plano da IA, medido em 43,5 ms por turno num perfil de cinco marcas por
turno feito antes deste corte, e dentro dele a busca de rota por peça em `_marchas`. É o item 4 da
ordem de trabalho do Opus, mexe em decisão da IA e por isso pede a tabela de 540 turnos e os 20
pontos de estado no mesmo dia. Mesmo zerando o plano inteiro, o p95 desta máquina não chega a 100
ms: o resto é a simulação.
