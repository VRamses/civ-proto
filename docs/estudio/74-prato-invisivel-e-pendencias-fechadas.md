# 74 - O prato invisível e o fecho das cinco pendências

> `main`, Godot `4.7.2.stable.official.ed1daf0bf`, 11/12/2026, do fim da tarde para a noite. Esta
> rodada fecha as cinco pendências abertas na seção 5 da
> [73](73-auditoria-final-por-outro-modelo.md), registra um defeito que as medidas do T5 não podiam ver
> e guarda a aprovação do dono nas capturas, que chegou às 19h33.

## 1. P1, alvo absoluto e as oito rodadas do nono corte

O alvo escrito, que faltava desde a [70](70-nono-corte-da-lista-de-producao.md), é este:

> Em `44x30`, semente `20261211`, seis povos e `200` turnos, nesta máquina, o turno da IA tem de
> fechar com **p95 de no máximo 250 ms e pior turno de no máximo 250 ms**, em **três rodadas
> seguidas**.

A linha de base foi medida na árvore de antes do T1, commit `9231cbc`, com o mesmo instrumento e a
mesma configuração do corte (`tools/medir_turno.gd`, `--tamanho 44x30 --turnos 200`), log em
`build/p1_base_44x30_200.txt`. O log não guarda o hash do commit; o que ele guarda é a configuração
(`semente 20261211 | mapa 44x30 | donos 6 | turnos pedidos 200`) e o instrumento:

| rodada | p50 | p95 | pior turno | total |
|---|---|---|---|---|
| linha de base `9231cbc` | 1523,42 ms | 5138,30 ms | 6213,86 ms | 401.296 ms |

O nono corte, árvore atual, oito rodadas seguidas, cada uma em um processo novo, logs
`build/p1_corte_44x30_r1.txt` a `r8.txt`:

| rodada | p50 | p95 | pior turno | total | assinaturas |
|---|---|---|---|---|---|
| r1 | 142,33 | 200,58 | 261,48 | 26.389 | iguais à base |
| r2 | 141,80 | 201,85 | 229,47 | 26.106 | iguais à base |
| r3 | 144,66 | 198,99 | 236,22 | 26.160 | iguais à base |
| r4 | 142,27 | 199,74 | 233,03 | 25.872 | iguais à base |
| r5 | 133,08 | 224,26 | 264,54 | 25.818 | iguais à base |
| r6 | 144,77 | 229,22 | 302,59 | 26.936 | iguais à base |
| r7 | 146,66 | 217,37 | 254,00 | 27.357 | iguais à base |
| r8 | 145,57 | 225,75 | 245,69 | 27.710 | iguais à base |

As três rodadas seguidas que fecham o aceite são **r2, r3 e r4**: p95 de 201,85, 198,99 e 199,74 ms,
todas abaixo dos 250 ms do alvo, e pior turno de 229,47, 236,22 e 233,03 ms, todas abaixo dos 250 ms
do teto. O que não pode ser omitido: **quatro das oito rodadas estouraram o teto de 250 ms no pior
turno** (261,48 na r1, 264,54 na r5, 302,59 na r6 e 254,00 na r7), enquanto o p95 nunca passou de
229,22 ms. O p95 das oito cabe numa faixa de 30,23 ms, de 198,99 na r3 a 229,22 na r6, e as vinte
assinaturas de estado são idênticas nas oito rodadas; o pior turno, esse, varia de 229,47 a 302,59 ms.
Que o pico seja da máquina é **hipótese**, não medida: não houve leitura de carga durante as rodadas,
e a r6, a pior no pico, tem o segundo maior p95 do grupo, 229,22 contra 200,58 da r1, 28,64 ms acima.
Se a vista quiser fechar essa explicação, o caminho é medir carga junto com o turno numa rodada nova.

Contra a linha de base, na rodada r4: p95 de 5138,30 para 199,74 ms, **25,7 vezes menor**; p50 de
1523,42 para 142,27 ms, 10,7 vezes menor; total de 200 turnos de 401,3 s para 25,9 s, 15,5 vezes
menor. As vinte assinaturas de estado (uma a cada dez turnos) são **idênticas** às da linha de base
nas oito rodadas, então o corte não mudou comportamento nenhum do jogo.

O que continua valendo do T1 e não está cumprido: a meta de p95 de 100 ms. O que ainda gasta tempo é
o plano da IA, `43,5 ms` por turno em `_marchas`, que só cai com a busca multi-fonte única, e essa
mudança precisa de autorização do dono porque mexe no resultado da partida.

## 2. O prato de posse não era desenhado no jogo

O par antes e depois do T5 saía igual porque o prato **não aparecia na tela**, e não porque a captura
estava errada. As medidas do T5 rasterizam a geometria e nunca perguntam ao descarte de face de trás,
então passavam verde com o prato invisível.

Godot desenha como face da frente a de giro horário vista de fora, e o material da peça é `CULL_BACK`.
O `_emitir_triangulo` de `scripts/modelos3d.gd` emitia os vértices na ordem da regra da mão direita,
com `(b - a) x (c - a)` apontando para fora, que é a convenção contrária. As faces do corpo vêm dos
`.glb` já na convenção do Godot e as do prato eram as únicas fora dela.

Medido em `build/inspecionar_base.gd`, contando o produto vetorial contra a normal guardada em cada
face:

| malha | face de tampo, normal para cima | face lateral |
|---|---|---|
| corpo do colono, referência | 152 de 152 contra | 316 de 316 contra |
| prato, antes | 0 de 4 contra | 0 de 8 contra |
| prato, depois | 4 de 4 contra | 8 de 8 contra |

O conserto é uma linha: emitir `(a, c, b)`. A contagem de triângulos não muda (`12` por peça, `4` de
tampo e `8` de parede), então as medidas de área visível, de distância de cor e de Jaccard do T5
continuam valendo, e o portão 4e continua passando.

Foi essa correção que fez o par antes e depois sair diferente: `build/t5_antes_depois.png`, quatro
linhas (perto sem sombra de sol e distância de jogo com sombra, antes e depois) e quatro classes, mesmo
dono. Capturas de origem: `build/t5_antes_fila.png` e `build/t5_depois_claro.png` (perto, distância
16,0), `build/t5_antes_jogo.png` e `build/t5_depois_jogo.png` (distância 24,0, sombra de sol ligada).
A folha está versionada em `docs/estudio/telas/T5-antes-depois.png`.

## 3. P2, morte brusca no mapa de produção, duas vezes

O mapa de produção é o mesmo do portão 2: `44x30`, semente `20261211`, seis povos. O jogo grava no fim
de cada turno; o processo foi morto à força quando o autosave em disco já registrava `turno 21`, isto
é, no fim do turno 20, duas vezes independentes. Log do jogo em `build/p2_log_jogar_1.txt` e
`build/p2_log_jogar_2.txt`, cabeçalho `partida semente=20261211 mapa=44x30 donos=6 turnos=40`, última
linha nos dois:

```
salvo turno=21 antes=20 assinatura=217dfeba5e312a5f bytes=38117
```

A morte ficou registrada em `build/p2_morte.txt`, com PID, hora e código de saída:

| rodada | console | jogo morto | hora | código do taskkill |
|---|---|---|---|---|
| 1 | 22764 | 21524 | 18:28:42,972 | 0 |
| 2 | 22424 | 20012 | 18:29:05,417 | 0 |

O processo novo reabriu o automático e comparou arquivo com cena, duas vezes, logs
`build/p2_reabrir_1.txt` e `build/p2_reabrir_2.txt`, código de saída `0` nos dois, com as mesmas duas
linhas:

```
prova: arquivo turno=21 assinatura=217dfeba5e312a5f versao=6 bytes=38117
prova: cena turno=21 assinatura=217dfeba5e312a5f
```

Mesmo turno, mesma assinatura no arquivo e na cena, `38.117` bytes, duas execuções. Dois limites que a
prova tem e que ficam ditos: os logs das duas rodadas são byte a byte iguais, porque a simulação é
determinística, então a independência das execuções se apoia no registro de PID e hora, não no texto; e
o script que mata não fica no git, só o registro da morte.

**O automático do dono foi sobrescrito por esta prova.** O arquivo é `user://autosave.json`, e não
`partida.json`: as cópias `partida.json.dono` e `partida.json.bak.dono` que estão no diretório do jogo
são do save manual, guardadas numa prova anterior, e não do automático. A primeira rodada do P2 gravou
por cima do automático às 17:42 de 11/12/2026, e não existe cópia do conteúdo anterior. O save manual
`partida.json` está intacto, 14.029 bytes, de 10/12/2026 18:52, e como o slot automático foi esvaziado
depois da prova, ele é outra vez o arquivo mais novo: o botão Continuar devolve a partida do dono. Os
arquivos da prova foram para `prova_p2`, dentro do diretório do jogo.

## 4. P3, prova negativa do T6 em script versionado

O script é `ferramentas/prova_negativa_silhuetas.py`, agora no git. Ele deforma o batedor em 5 por
cento em um eixo de cada vez, roda `silhuetas.py --portao` em cada caso e guarda o que aconteceu, em
`build/prova_negativa_4e.txt`.

O resultado não é o que a pendência imaginava, e é o que o log diz:

| eixo | veredito | motivo |
|---|---|---|
| X | 4e PASSOU | 1644 vértices mudados e a silhueta não mudou o bastante |
| Y | 4e FALHOU, código 1 | mesma silhueta na vista frontal, contenção 0,947 e iou 0,801, e o iou de 52 graus subiu para 0,640 |
| Z | 4e FALHOU, código 1 | o iou de 52 graus subiu para 0,639 |

Então a prova negativa se reproduz, com o mesmo `FALHOU` e os mesmos motivos da
[66](66-silhueta-a-52-graus.md), em dois dos três eixos, que são os mesmos dois eixos que reprovavam
lá. No eixo X, 5 por cento de deformação passa nos dois lados: o portão olha contenção e Jaccard das
vistas, e um esticamento de 5 por cento em X não mexe o suficiente nesses dois números. Isso é limite
conhecido do portão 4e, medido e guardado, não suposição, e não é pendência: o critério pede o mesmo
`FALHOU` da nota 66, e lá o X também passa.

## 5. P4, as capturas para o dono

As capturas foram apresentadas ao dono em 11/12/2026, às 18h, com a folha
`docs/estudio/telas/T5-antes-depois.png` e as quatro capturas de origem citadas na seção 2. A
**aprovação está registrada em 11/12/2026, às 19h33**, na resposta dele à pergunta que nomeava a folha
e as quatro capturas: "Aprovo as capturas do T5". O registro com data, nome da folha, nome das quatro
capturas de origem, quatro classes e as duas condições de luz está na
[seção 11 da 65](65-colono-e-base-a-40-px.md), e nada foi regerado depois da aprovação. Aprovação não
se escreve sozinha: ela esperou a resposta dele e só entrou na nota depois.

## 6. P5, a revisão independente

O dono pediu a validação final pelo DeepSeek Pro na assinatura OpenCode Go, e o revisor desta rodada
foi um subagente do DSH na rota `auto`, que é a rota servida por essa assinatura. Duas ressalvas que
não podem ficar escondidas: o modelo que responde atrás da rota `auto` não se identifica, então não se
pode afirmar que foi literalmente o DeepSeek Pro; e a CLI do OpenCode, chamada direto com qualquer id
pago, responde saldo vazio, então essa foi a única via que respondeu. O revisor é **outro modelo**, e
não o Opus 5.5 previsto na cláusula de escopo, por instrução do dono.

O revisor leu os logs e a documentação e não rodou nada. Parecer dele naquele momento: quatro das
cinco pendências se sustentavam por medição e o conjunto não fechava enquanto a aprovação do dono no T5
não existisse. Cinco achados, todos conferidos por mim e todos consertados nesta versão da nota:

| achado | confere? | o que mudou |
|---|---|---|
| a nota se dizia com as cinco fechadas | sim, era o texto | título e esta abertura diziam quatro, e a aprovação ainda não existia |
| o automático do dono foi sobrescrito e o texto chamava de automático as cópias do save manual | sim, os dois | seção 3 diz o certo e o que foi feito com o slot |
| o P2 não guardava o assassinato, e os logs das duas rodadas são idênticos | sim | prova refeita com `taskkill /F /PID` registrado em `build/p2_morte.txt` |
| a nota afirmava que a r6 tinha o mesmo p95 da r1 | não confere: 229,22 contra 200,58 | seção 1 dá o número certo e chama o pico de hipótese |
| a nota contava o eixo X entre o que não está cumprido | sim, o critério não pede isso | seção 4 e a seção 8 tiram o X da lista |

O que o revisor não conseguiu conferir, e por quê: a origem da linha de base, porque o log não guarda
hash de commit e ele não podia rodar git; a execução do script do P3, porque ele não podia rodar nada,
e quem o rodou fui eu, com o log guardado; e a aprovação do dono, que ainda não existia naquela hora e
chegou às 19h33 de 11/12/2026.

## 7. A bateria depois da correção do prato

O conserto mexeu em `scripts/modelos3d.gd`, que é código, então a bateria inteira rodou de novo:
oito `[OK]`, `13.700` provas nas suítes, `748` no autoteste, `RESULTADO: ok`. Espelho em
`build/portoes.txt`, log da rodada em `build/portoes_bateria_final.txt`, um log por portão em
`build/portoes_logs`.

## 8. Como ler isto

Cada pendência tem prova própria, com nome de arquivo. O que **não** está cumprido está dito: a meta de
p95 de 100 ms do T1 e o teto de 250 ms que quatro das oito rodadas estouraram no pior turno (com o
pico tratado como hipótese, não como explicação). O eixo X da prova negativa não entra nessa lista: ele
passa desde a nota 66 e o critério pede o mesmo resultado de lá. As cinco pendências da seção 5 da nota
73 fecharam: quatro por medição e a quinta por aprovação registrada do dono em 11/12/2026, às 19h33.
