# 68 - Sétimo corte do turno: grade compartilhada e distância em passos com memória

Data: 11/12/2026. Frente: T1 (turno da IA sem congelar). Medidor: `tools/medir_turno.gd`
(semente 20261211, mapa 44x30, 200 turnos, 5 rivais mais o jogador). A nota 67 fechou o sexto
corte em `145,75 ms` de mediana. Esta nota fecha o sétimo e diz, com números, onde ele entra e
onde ele não chega.

## O que mudou

Duas coisas, as duas em `scripts/sim/jogo.gd` mais uma linha em `scripts/sim/ia_rival.gd`.

**1. A grade do retrato do rival passou a ser uma por versão, dividida entre os donos.**
A grade (dono, terreno, custo, água, tipo, melhoria e centro de cada casa) não fala de quem
pergunta: ela é a mesma para os seis donos do turno. Antes, cada dono pagava a varredura das
1.320 casas. Agora ela é montada uma vez e guardada em `_visao_grade`, com `_visao_versao`
marcando a validade. Quatro pontos avançam a versão, e são os quatro em que a grade muda:
melhoria erguida (`_obra_do_turno`), casa anexada ao território (`_anexar_casa`), cidade fundada
e cidade tomada. `iniciar` e `carregar_retrato` avançam a versão e descartam a grade, porque
mapa novo é grade nova.

**2. A distância em passos do plano virou memória da partida.**
`IA_RIVAL._passos` conta passos de vizinhança a partir de uma casa de origem, e a resposta só
depende da topologia do mapa, que não muda depois de gerado. A partida agora é dona dessa
memória (`_passos_do_mapa`), entrega na visão (`"passos_do_mapa"`) e a IA devolve o que somou.
A peça parada, a cidade de sempre e o alvo de marcha repetido não pagam a busca de novo. Teto de
600 casas de origem: passando dele a memória é descartada inteira, que é seguro porque é só
memória. A memória é limpa quando o mapa nasce e quando um retrato é carregado.

## Por que a resposta da IA não muda

A grade e a distância em passos são entradas, não decisões: a IA só lê as duas. Guardar a
resposta não muda nenhum valor entregue, e a versão garante que ninguém recebe grade velha
dentro do turno. A prova disso não é argumento, é a mesma tabela de sempre:

- `tools/teste_ia.gd`: `equivalencia: assinatura conferida em 540 turnos de 540 da tabela, 0 divergentes`
- `tools/teste_ia.gd`: `provas: 193 | falhas: 0`
- `tools/medir_turno.gd` nos 200 turnos: as 20 assinaturas de conferência são as mesmas da base,
  de `10=f036bada9d3735c3` a `200=3bf087c83ffe2049`.

## Onde o tempo estava, e onde ele ficou

Perfil instrumentado, 120 turnos, marcas iguais nas duas medições (`build/perfil3.py`), soma
acumulada em milissegundos até o turno 100:

| marca | antes (nota 67) | agora | diferença |
|---|---|---|---|
| `v_grade` (grade do retrato) | 2.498,0 | 380,1 | -2.117,9 |
| `v_prep` (dono da casa, centros) | 589,3 | 3,9 | -585,4 |
| `ia_plano` (plano do rival) | 5.153,2 | 4.345,1 | -808,1 |
| `v_prod` (produção de cada cidade) | 1.993,6 | 1.626,8 | -366,8 |
| `v_cid` (cidades no retrato) | 172,9 | 132,8 | -40,1 |
| `v_unid` (unidades no retrato) | 153,1 | 90,9 | -62,2 |
| `ia_visao` (montagem fora da grade) | 83,0 | 57,7 | -25,3 |
| `ia_exec` (execução dos comandos) | 1.201,8 | 1.055,2 | -146,6 |

As marcas são tempo de parede somado, então a coluna inteira carrega a diferença de máquina entre
as duas horas, e é por isso que as linhas de baixo também caem: `v_prod`, `v_cid`, `v_unid` e
`ia_exec` não tiveram uma linha de código tocada neste corte. O que é do corte, e é maior do que
essa faixa de ruído:

- `v_grade` caiu 84%: é a grade dividida entre os donos, e é exatamente o que o corte fez.
- `v_prep` caiu 99%: a varredura de dono e centro saiu do caminho de cada dono e foi para dentro
  da montagem da grade, que agora acontece uma vez por versão.
- `ia_plano` caiu 16%: é a memória de distância em passos, que evita a busca repetida.

O total instrumentado dos 120 turnos caiu de `17.027 ms` para `12.028 ms`, e a mediana
instrumentada de `156,93 ms` para `119,37 ms`. As duas colunas saíram do mesmo gerador de
instrumento, com as mesmas marcas, separadas por uma hora de trabalho.

## O número honesto, e o aviso de que a máquina mudou

A bateria limpa de 200 turnos foi rodada em pares, uma com o código e outra sem ele, minutos
uma da outra, porque a máquina de hoje não é a mesma de quando a nota 67 mediu:

| rodada | p50 | p95 | máx | total |
|---|---|---|---|---|
| sem o sétimo corte (HEAD `23dc13d`) | 170,88 | 246,28 | 324,04 | 33.015 |
| com o sétimo corte | 146,50 | 214,18 | 274,04 | 27.436 |

O corte vale `1,17x` na mediana, `1,15x` no p95, `1,18x` no máximo e `1,20x` no total, e é essa
comparação que vale, porque as duas rodadas são do mesmo minuto. Comparar `145,75 ms` da nota 67
com `146,50 ms` de hoje seria mentira: o mesmo HEAD sem o corte mede `170,88 ms` hoje, ou seja, a
máquina está cerca de 17% mais lenta nesta hora do que estava na hora da nota 67. A série inteira,
do primeiro corte até aqui, foi medida sob condições que não são as de agora.

## O que ainda falta

O critério da T1 é p95 abaixo de `100 ms`, e o p95 de agora é `214,18 ms`. O sétimo corte não
fecha a tarefa. O que sobrou de gordo no turno do turno 100:

- `v_prod` `1.626,8 ms` em 100 turnos, que é `16,3 ms` por turno: `opcoes_da_cidade` chama
  `disponibilidade` para cada item do catálogo de cada cidade, e `disponibilidade` remonta
  `construidos` e pergunta tecnologias concluídas e edifícios do dono item por item.
- `ia_plano` `4.345,1 ms` em 100 turnos, que é `43,5 ms` por turno: a maior parte é `_marchas`,
  que faz busca em largura do mapa inteiro por peça militar.

Os dois cortes seguintes já têm alvo medido. Nenhum dos dois pode mudar decisão da IA: o de
produção guarda resposta por cidade e por turno, e o da marcha encurta a busca só onde o alvo
não muda de resposta.
