# 80 - O turno travava na placa da cidade, não na conta da IA

Data: 12/12/2026. Frente: o clique em Próximo turno congelava a janela.

## O que o dono sentia

Clicar em Próximo turno no meio da partida e a janela parar por um instante, como se o jogo tivesse
engasgado. Não era queda de quadro por desenho: o jogo fica bem acima de 60 quadros por segundo
parado. Era o turno inteiro rodando dentro de um único quadro.

Até esta rodada todas as medidas do projeto eram feitas sem janela, medindo só a simulação. Elas
diziam 75 ms por turno. O número não batia com o que o dono via, e a diferença era justamente a
parte que a janela faz e a medida sem janela não faz.

## A ferramenta que faltava

`tools/medir_trava.gd` (novo, não rastreado até este commit) monta a partida de verdade numa janela,
com seis povos num mapa 44x30, e mede duas coisas por turno:

- **bloco**: quanto tempo o passo do turno segura o quadro, medido com `Time.get_ticks_usec` em volta
  da chamada;
- **quadro**: o intervalo real entre o quadro do turno e o quadro seguinte, medido por `process_frame`.

Quarenta quadros ociosos antes do primeiro turno dão a linha de base: 8,7 ms de p50 com vsync ligado
numa janela de 3440x1440. Um turno custa 49 vezes um quadro ocioso, e é isso que o olho vê.

Modo `--fases`: refaz o turno passo por passo, na mesma ordem do `_next_turn`, e cronometra cada passo
(`sim`, `tocar`, `avisos`, `pecas`, `nevoa`, `cenario`, `marcador`, `hud`, `placas`, `fim`,
`pesquisa`, `autosave`). Foi ele que apontou o culpado.

Comando:

```
& $godot --path . --windowed --sem-nevoa --script res://tools/medir_trava.gd -- --turnos 120 --com-nevoa
```

O `--com-nevoa` importa: a partida é montada pelo atalho da captura, que desliga a névoa para a
imagem sair igual à das provas antigas. A névoa volta antes da medida e o número passa a valer para a
partida do dono. `--pular N` começa a medir depois de N turnos, porque o turno 1 é barato e o turno 60
não é.

## O que a medida mostrou, antes

Cem turnos, mapa 44x30, seis povos, névoa ligada (a partida terminou no turno 100):

| medida | p50 | p95 | pior |
|---|---|---|---|
| bloco | 116,83 ms | 201,09 ms | 214,28 ms |
| quadro | 134,21 ms | 219,53 ms | 256,03 ms |

Repartição no turno 61 ao 90, em p50:

| passo | p50 | parte do turno |
|---|---|---|
| simulação (`jogo.executar`) | 69,37 ms | 33 % |
| sincronizar peças (total) | 61,82 ms | 29 % |
| placa da cidade (dentro do anterior) | 52,04 ms | 25 % |
| autosave | 20,58 ms | 10 % |
| HUD | 4,93 ms | 2 % |
| fim de partida, avisos, névoa, cenário, marcador, pesquisa | 2,9 ms juntos | 1 % |

Duas coisas grandes que não eram a IA: a placa de cidade e o autosave.

## O corte: a placa da cidade chamava o detalhe inteiro da cidade

`_atualizar_dados_das_placas` escreve quatro números por cidade: nome, população, defesa e se ela se
defende. Para buscar esses quatro números ela chamava `jogo.cidade_detalhe`, que monta a fila de
produção, as opções de construção, o rendimento, a felicidade parcela por parcela e a manutenção de
cada cidade, dezenas de contas que a placa não usa e que o painel da cidade usa. A cada
sincronização, em cada cidade, com sincronização acontecendo depois de cada ação e no fim do turno.

Agora a placa lê os quatro campos direto da cidade e da simulação: `c.populacao`,
`jogo.defesa_da_cidade`, `jogo.cidade_se_defende` e o nome que a cidade já tem. São exatamente os
valores que o detalhe devolvia nesses quatro campos, então a tela não muda. Custo: **52,04 ms para
0,35 ms**.

## O autosave: tentado, medido e devolvido

O segundo maior pedaço era o autosave, 20,58 ms no mesmo turno 61. Foi tentado fora do quadro do
clique, com `call_deferred`, e a medida respondeu: o bloco caiu para 64,21 ms de p50 e 89,07 de p95.
Cinco provas do autoteste leem o arquivo do autosave no mesmo passo do turno (`o fim do turno gravou
o autosave na pasta da prova`, `o autosave tem o turno da partida`), e adiar a gravação um quadro
muda o que elas provam. O ganho de 20 ms não paga mudar a garantia: o turno só é dado por terminado
quando o autosave dele existe. A chamada voltou para dentro do turno e o número desta nota é o do
corte da placa sozinho. Fica registrado como candidato para uma frente própria, junto com a
repartição da simulação.

## O que a medida mostrou, depois

Mesmo cenário, cem turnos, névoa ligada:

| medida | antes | depois | variação |
|---|---|---|---|
| bloco p50 | 116,83 ms | 83,17 ms | -33,66 ms (-28,8 %) |
| bloco p95 | 201,09 ms | 108,30 ms | -92,79 ms (-46,1 %) |
| bloco pior | 214,28 ms | 146,31 ms | -67,97 ms (-31,7 %) |
| quadro p50 | 134,21 ms | 93,04 ms | -41,17 ms (-30,7 %) |
| quadro p95 | 219,53 ms | 134,43 ms | -85,10 ms (-38,8 %) |
| quadro pior | 256,03 ms | 161,72 ms | -94,31 ms (-36,8 %) |

Quadros acima de 100 ms caíram de 67 em 100 turnos para 37. A queda do p95 é bem maior que a do p50
porque a placa custa mais quando há mais cidade na tela, e é exatamente nos turnos cheios que o
travamento aparecia.

## O que sobra

A simulação é 57,31 ms e o autosave 20,58 ms dos 83,17 ms de p50 do bloco: 94 % do que ficou, e
nenhum dos dois tem corte barato. Para derrubar mais, o turno teria de deixar de rodar inteiro num
quadro, o que é repartir a vez da IA entre quadros, mexer no `busy` e no autoteste que hoje prova o
turno de forma síncrona. É uma frente própria, com risco próprio, e não entra nesta.

O quadro de p95 em 134,43 ms ainda passa do limite de 100 ms que a própria ferramenta cobra. O limite
fica no código de propósito: enquanto o número estiver vermelho, ninguém fecha esta frente por
engano.

## Achado de brinde: o atalho de captura custa seis vezes mais

Sem névoa (o atalho que as capturas de tela usam), `--fases` mostra o turno em 382 ms de p50, com
342 ms só em `_sincronizar_pecas`. A causa é `_atualizar_cenario`: com tudo sempre visível,
`_alguma_unidade_no_cenario()` fica verdadeiro quase sempre e o cenário inteiro é repovoado a cada
sincronização, em vez de só quando a exploração muda. Não afeta quem joga com névoa e não foi mexido
aqui; fica registrado para quem usar as capturas.

## Provas

- Oito portões verdes depois do corte, com as 13.700 provas das suítes e as 748 provas de cena, entre
  elas as da placa da cidade (`_autotest_placas`), que comparam justamente população e defesa.
- Números acima medidos nesta máquina, neste dia, com a janela aberta em 3440x1440.
- A ferramenta é nova e não entra em portão: ela abre janela e mede, não prova regra.
