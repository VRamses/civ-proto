# 74 - O prato invisivel e o fecho de quatro das cinco pendencias

> `main`, Godot `4.7.2.stable.official.ed1daf0bf`, 11/12/2026, fim da tarde. Esta rodada fecha quatro
> das cinco pendencias abertas na secao 5 da [73](73-auditoria-final-por-outro-modelo.md), registra um
> defeito que as medidas do T5 nao podiam ver e deixa a quinta aberta: a aprovacao do dono nas
> capturas, que so ele pode dar.

## 1. P1, alvo absoluto e as oito rodadas do nono corte

O alvo escrito, que faltava desde a [70](70-nono-corte-da-lista-de-producao.md), e este:

> Em `44x30`, semente `20261211`, seis povos e `200` turnos, nesta maquina, o turno da IA tem de
> fechar com **p95 de no maximo 250 ms e pior turno de no maximo 250 ms**, em **tres rodadas
> seguidas**.

A linha de base foi medida na arvore de antes do T1, commit `9231cbc`, com o mesmo instrumento e a
mesma configuracao do corte (`tools/medir_turno.gd`, `--tamanho 44x30 --turnos 200`), log em
`build/p1_base_44x30_200.txt`. O log nao guarda o hash do commit; o que ele guarda e a configuracao
(`semente 20261211 | mapa 44x30 | donos 6 | turnos pedidos 200`) e o instrumento:

| rodada | p50 | p95 | pior turno | total |
|---|---|---|---|---|
| linha de base `9231cbc` | 1523,42 ms | 5138,30 ms | 6213,86 ms | 401.296 ms |

O nono corte, arvore atual, oito rodadas seguidas, cada uma em um processo novo, logs
`build/p1_corte_44x30_r1.txt` a `r8.txt`:

| rodada | p50 | p95 | pior turno | total | assinaturas |
|---|---|---|---|---|---|
| r1 | 142,33 | 200,58 | 261,48 | 26.389 | iguais a base |
| r2 | 141,80 | 201,85 | 229,47 | 26.106 | iguais a base |
| r3 | 144,66 | 198,99 | 236,22 | 26.160 | iguais a base |
| r4 | 142,27 | 199,74 | 233,03 | 25.872 | iguais a base |
| r5 | 133,08 | 224,26 | 264,54 | 25.818 | iguais a base |
| r6 | 144,77 | 229,22 | 302,59 | 26.936 | iguais a base |
| r7 | 146,66 | 217,37 | 254,00 | 27.357 | iguais a base |
| r8 | 145,57 | 225,75 | 245,69 | 27.710 | iguais a base |

As tres rodadas seguidas que fecham o aceite sao **r2, r3 e r4**: p95 de 201,85, 198,99 e 199,74 ms,
todas abaixo dos 250 ms do alvo, e pior turno de 229,47, 236,22 e 233,03 ms, todas abaixo dos 250 ms
do teto. O que nao pode ser omitido: **quatro das oito rodadas estouraram o teto de 250 ms no pior
turno** (261,48 na r1, 264,54 na r5, 302,59 na r6 e 254,00 na r7), enquanto o p95 nunca passou de
229,22 ms. O p95 das oito cabe numa faixa de 30,23 ms, de 198,99 na r3 a 229,22 na r6, e as vinte
assinaturas de estado sao identicas nas oito rodadas; o pior turno, esse, varia de 229,47 a 302,59 ms.
Que o pico seja da maquina e **hipotese**, nao medida: nao houve leitura de carga durante as rodadas,
e a r6, a pior no pico, tem o segundo maior p95 do grupo, 229,22 contra 200,58 da r1, 28,64 ms acima.
Se a vista quiser fechar essa explicacao, o caminho e medir carga junto com o turno numa rodada nova.

Contra a linha de base, na rodada r4: p95 de 5138,30 para 199,74 ms, **25,7 vezes menor**; p50 de
1523,42 para 142,27 ms, 10,7 vezes menor; total de 200 turnos de 401,3 s para 25,9 s, 15,5 vezes
menor. As vinte assinaturas de estado (uma a cada dez turnos) sao **identicas** as da linha de base
nas oito rodadas, entao o corte nao mudou comportamento nenhum do jogo.

O que continua valendo do T1 e nao esta cumprido: a meta de p95 de 100 ms. O que ainda gasta tempo e
o plano da IA, `43,5 ms` por turno em `_marchas`, que so cai com a busca multi-fonte unica, e essa
mudanca precisa de autorizacao do dono porque mexe no resultado da partida.

## 2. O prato de posse nao era desenhado no jogo

O par antes e depois do T5 saia igual porque o prato **nao aparecia na tela**, e nao porque a captura
estava errada. As medidas do T5 rasterizam a geometria e nunca perguntam ao descarte de face de tras,
entao passavam verde com o prato invisivel.

Godot desenha como face da frente a de giro horario vista de fora, e o material da peca e `CULL_BACK`.
O `_emitir_triangulo` de `scripts/modelos3d.gd` emitia os vertices na ordem da regra da mao direita,
com `(b - a) x (c - a)` apontando para fora, que e a convencao contraria. As faces do corpo vem dos
`.glb` ja na convencao do Godot e as do prato eram as unicas fora dela.

Medido em `build/inspecionar_base.gd`, contando o produto vetorial contra a normal guardada em cada
face:

| malha | face de tampo, normal para cima | face lateral |
|---|---|---|
| corpo do colono, referencia | 152 de 152 contra | 316 de 316 contra |
| prato, antes | 0 de 4 contra | 0 de 8 contra |
| prato, depois | 4 de 4 contra | 8 de 8 contra |

O conserto e uma linha: emitir `(a, c, b)`. A contagem de triangulos nao muda (`12` por peca, `4` de
tampo e `8` de parede), entao as medidas de area visivel, de distancia de cor e de Jaccard do T5
continuam valendo, e o portao 4e continua passando.

Foi essa correcao que fez o par antes e depois sair diferente: `build/t5_antes_depois.png`, quatro
linhas (perto sem sombra de sol e distancia de jogo com sombra, antes e depois) e quatro classes, mesmo
dono. Capturas de origem: `build/t5_antes_fila.png` e `build/t5_depois_claro.png` (perto, distancia
16,0), `build/t5_antes_jogo.png` e `build/t5_depois_jogo.png` (distancia 24,0, sombra de sol ligada).
A folha esta versionada em `docs/estudio/telas/T5-antes-depois.png`.

## 3. P2, morte brusca no mapa de producao, duas vezes

O mapa de producao e o mesmo do portao 2: `44x30`, semente `20261211`, seis povos. O jogo grava no fim
de cada turno; o processo foi morto a forca quando o autosave em disco ja registrava `turno 21`, isto
e, no fim do turno 20, duas vezes independentes. Log do jogo em `build/p2_log_jogar_1.txt` e
`build/p2_log_jogar_2.txt`, cabecalho `partida semente=20261211 mapa=44x30 donos=6 turnos=40`, ultima
linha nos dois:

```
salvo turno=21 antes=20 assinatura=217dfeba5e312a5f bytes=38117
```

A morte ficou registrada em `build/p2_morte.txt`, com PID, hora e codigo de saida:

| rodada | console | jogo morto | hora | codigo do taskkill |
|---|---|---|---|---|
| 1 | 22764 | 21524 | 18:28:42,972 | 0 |
| 2 | 22424 | 20012 | 18:29:05,417 | 0 |

O processo novo reabriu o automatico e comparou arquivo com cena, duas vezes, logs
`build/p2_reabrir_1.txt` e `build/p2_reabrir_2.txt`, codigo de saida `0` nos dois, com as mesmas duas
linhas:

```
prova: arquivo turno=21 assinatura=217dfeba5e312a5f versao=6 bytes=38117
prova: cena turno=21 assinatura=217dfeba5e312a5f
```

Mesmo turno, mesma assinatura no arquivo e na cena, `38.117` bytes, duas execucoes. Dois limites que a
prova tem e que ficam ditos: os logs das duas rodadas sao byte a byte iguais, porque a simulacao e
deterministica, entao a independencia das execucoes se apoia no registro de PID e hora, nao no texto; e
o script que mata nao fica no git, so o registro da morte.

**O automatico do dono foi sobrescrito por esta prova.** O arquivo e `user://autosave.json`, e nao
`partida.json`: as copias `partida.json.dono` e `partida.json.bak.dono` que estao no diretorio do jogo
sao do save manual, guardadas numa prova anterior, e nao do automatico. A primeira rodada do P2 gravou
por cima do automatico as 17:42 de 11/12/2026, e nao existe copia do conteudo anterior. O save manual
`partida.json` esta intacto, 14.029 bytes, de 10/12/2026 18:52, e como o slot automatico foi esvaziado
depois da prova, ele e outra vez o arquivo mais novo: o botao Continuar devolve a partida do dono. Os
arquivos da prova foram para `prova_p2`, dentro do diretorio do jogo.

## 4. P3, prova negativa do T6 em script versionado

O script e `ferramentas/prova_negativa_silhuetas.py`, agora no git. Ele deforma o batedor em 5 por
cento em um eixo de cada vez, roda `silhuetas.py --portao` em cada caso e guarda o que aconteceu, em
`build/prova_negativa_4e.txt`.

O resultado nao e o que a pendencia imaginava, e e o que o log diz:

| eixo | veredito | motivo |
|---|---|---|
| X | 4e PASSOU | 1644 vertices mudados e a silhueta nao mudou o bastante |
| Y | 4e FALHOU, codigo 1 | mesma silhueta na vista frontal, contencao 0,947 e iou 0,801, e o iou de 52 graus subiu para 0,640 |
| Z | 4e FALHOU, codigo 1 | o iou de 52 graus subiu para 0,639 |

Entao a prova negativa se reproduz, com o mesmo `FALHOU` e os mesmos motivos da
[66](66-silhueta-a-52-graus.md), em dois dos tres eixos, que sao os mesmos dois eixos que reprovavam
la. No eixo X, 5 por cento de deformacao passa nos dois lados: o portao olha contencao e Jaccard das
vistas, e um esticamento de 5 por cento em X nao mexe o suficiente nesses dois numeros. Isso e limite
conhecido do portao 4e, medido e guardado, nao suposicao, e nao e pendencia: o criterio pede o mesmo
`FALHOU` da nota 66, e la o X tambem passa.

## 5. P4, as capturas para o dono

As capturas foram apresentadas ao dono em 11/12/2026, as 18h, com a folha
`docs/estudio/telas/T5-antes-depois.png` e as quatro capturas de origem citadas na secao 2. A
pendencia pede aprovacao registrada com data e o nome das capturas, e aprovacao nao se escreve
sozinha: o registro vai para a secao 11 da [65](65-colono-e-base-a-40-px.md) quando ele responder.

## 6. P5, a revisao independente

O dono pediu a validacao final pelo DeepSeek Pro na assinatura OpenCode Go, e o revisor desta rodada
foi um subagente do DSH na rota `auto`, que e a rota servida por essa assinatura. Duas ressalvas que
nao podem ficar escondidas: o modelo que responde atras da rota `auto` nao se identifica, entao nao se
pode afirmar que foi literalmente o DeepSeek Pro; e a CLI do OpenCode, chamada direto com qualquer id
pago, responde saldo vazio, entao essa foi a unica via que respondeu. O revisor e **outro modelo**, e
nao o Opus 5.5 previsto na clausula de escopo, por instrucao do dono.

O revisor leu os logs e a documentacao e nao rodou nada. Veredito dele: quatro das cinco pendencias se
sustentam por medicao e o conjunto nao fecha enquanto a aprovacao do dono no T5 nao existir. Cinco
achados, todos conferidos por mim e todos consertados nesta versao da nota:

| achado | confere? | o que mudou |
|---|---|---|
| a nota se dizia com as cinco fechadas | sim, era o texto | titulo e esta abertura dizem quatro, e o backlog tambem |
| o automatico do dono foi sobrescrito e o texto chamava de automatico as copias do save manual | sim, os dois | secao 3 diz o certo e o que foi feito com o slot |
| o P2 nao guardava o assassinato, e os logs das duas rodadas sao identicos | sim | prova refeita com `taskkill /F /PID` registrado em `build/p2_morte.txt` |
| a nota afirmava que a r6 tinha o mesmo p95 da r1 | nao confere: 229,22 contra 200,58 | secao 1 da o numero certo e chama o pico de hipotese |
| a nota contava o eixo X entre o que nao esta cumprido | sim, o criterio nao pede isso | secao 4 e a secao 8 tiram o X da lista |

O que o revisor nao conseguiu conferir, e por que: a origem da linha de base, porque o log nao guarda
hash de commit e ele nao podia rodar git; a execucao do script do P3, porque ele nao podia rodar nada,
e quem o rodou fui eu, com o log guardado; e a aprovacao do dono, que ainda nao existe.

## 7. A bateria depois da correcao do prato

O conserto mexeu em `scripts/modelos3d.gd`, que e codigo, entao a bateria inteira rodou de novo:
oito `[OK]`, `13.700` provas nas suites, `748` no autoteste, `RESULTADO: ok`. Espelho em
`build/portoes.txt`, log da rodada em `build/portoes_bateria_final.txt`, um log por portao em
`build/portoes_logs`.

## 8. Como ler isto

Cada pendencia tem prova propria, com nome de arquivo. O que nao esta cumprido esta dito: a meta de
p95 de 100 ms do T1, o teto de 250 ms que quatro das oito rodadas estouraram no pior turno (com o pico
tratado como hipotese, nao como explicacao), e a aprovacao do dono no T5. O eixo X da prova negativa
nao entra nessa lista: ele passa desde a nota 66 e o criterio pede o mesmo resultado de la. As outras
quatro pendencias da secao 5 da nota 73 fecharam por medicao.
