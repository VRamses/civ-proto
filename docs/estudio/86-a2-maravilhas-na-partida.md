# 86: as maravilhas entram na partida

A2 das quatorze fatias da nota 83. O dado estava pronto desde a nota 78: seis fichas em
`data/sim/maravilhas.json`, com custo, tecnologia exigida e rendimento. Faltava o jogo saber que
ele existia. Esta nota fecha a fatia e declara o preço, inclusive o das duas travas.

## O que passou a existir

Seis obras, uma por mundo. A primeira civilização que termina a obra leva; as outras perdem a fila e
o acumulado, e não podem recomeçar. O custo é produção por turno, como qualquer item da fila, e a
tecnologia é pré-requisito de verdade: sem ela a linha nem aparece como clicável.

| maravilha | custo | tecnologia | rende ao império | Legado |
|---|---|---|---|---|
| Grandes Pirâmides | 200 | alvenaria | nada além do Legado | 10 |
| Farol de Alexandria | 220 | navegação | nada além do Legado | 11 |
| Jardins Suspensos | 250 | matemática | felicidade 2 na cidade que pagou | 12 |
| Máquina de Antikythera | 350 | astronomia | ciência 2 | 17 |
| Universidade de Oxford | 400 | filosofia | ciência 2 | 20 |
| Catedral de Notre Dame | 450 | teologia | cultura 2, felicidade 2 na cidade | 23 |

Legado é `custo / 20`, arredondado para baixo, com piso de 5 (`MARAVILHAS.pontos_de_legado`). A
tabela não inventa número novo: ela é a ficha que já estava no arquivo desde a nota 78.

## Onde a maravilha entra na conta

- **Rendimento do império**, pela mesma porta do edifício (`jogo.gd`, `rendimento`): a obra é da
  civilização que a ergueu, não da cidade que pagou a conta. Ouro, ciência e cultura somam no total
  do dono.
- **Produção**, em `producao_turno`, e **felicidade** como quinta parcela `maravilhas` da cidade que
  ergueu a obra. A quinta parcela só aparece na conta quando não é zero.
- **Legado**, em `vitoria.gd`: `legado_do_dono` soma os pontos das obras do dono, então a maravilha
  pesa na condição de vitória que já existia.
- **Assinatura de estado**: a linha `maravilhas=id:dono:cidade` só entra quando existe obra, e é
  montada por partes explícitas. Partida sem maravilha continua com assinatura byte a byte igual,
  que é o que mantém as outras suítes comparáveis.
- **Retrato da partida**: a lista viaja e volta com dono, cidade e turno. `salvar.gd` não precisou de
  versão nova: `conferir` tolera chave a mais, e retrato antigo sem a chave abre com a lista vazia.

## O rival corre pela mesma obra

A IA rival não constrói maravilha cedo: a obra entra como candidata só quando a cidade já tem o teto
de unidades preenchido, não há ameaça por perto e a cidade não tem maravilha na fila. No empate, a
mais barata; nunca no lugar da defesa. Isso evita o rival parar de se defender por causa de uma obra
de 450.

Medido na configuração travada do portão 2 (semente 20261211, 44x30, seis donos, 200 turnos): cinco
das seis obras saem, e a primeira sai no turno 58.

| turno | obra | quem ergueu | Legado |
|---|---|---|---|
| 58 | grandes_piramides | portugal | 10 |
| 83 | farol_alexandria | estados_unidos | 11 |
| 106 | jardins_suspensos | estados_unidos | 12 |
| 124 | universidade_oxford | estados_unidos | 20 |
| 166 | catedral_notre_dame | portugal | 22 |

O primeiro ponto de controle que diverge da tabela antiga é o do turno 40, antes da primeira obra
ficar pronta: a escolha de produção do rival já mudou no caminho, não só o rendimento no fim. A
Antikythera não sai em 200 turnos, e isso é esperado: astronomia é das últimas da árvore.

A tabela acima sai do medidor `tools/diagnostico_maravilhas.gd`, que roda a mesma configuração
travada e imprime cada obra com turno, dono, cidade e Legado. Ele não é portão: é diagnóstico,
feito para explicar movimento de assinatura em vez de deixar a explicação no chute.

## A prova

`tools/teste_maravilhas.gd` foi de 37 para **59 provas**: as 37 de contrato de dado continuam
intocadas, e entraram 22 de integração com a partida (catálogo carregado, lista do mundo vazia na
partida nova, fila aceitando a obra, bloqueio por tecnologia e o motivo escrito, obra única no mundo
com o motivo do outro povo, corrida que derruba a fila de quem perdeu, assinatura só depois da obra,
cinco provas de rendimento e felicidade, quatro de Legado e vitória, três de retrato). Rodada:
`provas: 59 | falhas: 0`.

`tools/teste_painel_cidade.gd` foi de 119 para **136 provas**, para o painel mostrar o bloco novo.
Rodada: `provas: 136 | falhas: 0`.

Uma prova nasceu vermelha e o defeito era dela, não do jogo: a ciência do turno passa pela alavanca
de diagnóstico `multiplicador_de_ciencia` (1,5 por padrão em `jogo.gd`), então a obra de +2 de
ciência aparecia como +3 na barra. A prova zera a alavanca antes de medir, com o motivo escrito no
código. A alternativa seria aceitar uma faixa de tolerância, e prova com faixa de tolerância não
prova nada.

## A trava dourada não mudou, e isso foi medido

Há duas travas independentes. A de estado tem vinte assinaturas de 200 turnos. A outra é a tabela de
equivalência da IA rival em `build/assinaturas_base.txt`: 540 assinaturas (três sementes, três
tamanhos, 60 turnos, oponente Roma), conferida por `tools/teste_ia.gd`.

A fatia mexeu nas duas em teoria, então as duas foram medidas. A dourada **não mudou**: as 540
chaves novas saíram idênticas às da fatia A1, `0 divergentes`, e a suíte fechou em `equivalencia:
assinatura conferida em 540 turnos de 540 da tabela, 0 divergentes`. O motivo é geométrico: 60
turnos com dois povos não pagam uma obra de 200 a 450 de produção, então a corrida não chega a
existir naquela janela.

Como a tabela não mudou, o arquivo foi devolvido ao carimbo da A1 em vez de ganhar um carimbo novo.
Carimbo novo em tabela idêntica seria mentira registrada: diria que a fatia moveu a referência
quando ela não moveu. Ficou a medição, não o carimbo.

## A trava de estado foi regravada de propósito

As vinte assinaturas de `tools/assinaturas_estado.txt` mudaram, como se esperava: três pontos de
controle ainda batiam (turnos 10, 20 e 30) e dezessete não, porque o rendimento do império e a
escolha de produção do rival entram na conta desde cedo.

Motivo declarado na tabela: `A2: maravilha erguida rende ao imperio e o rival disputa a obra`.
Rodada de conferência depois da regravação: 20 pontos, 20 iguais, 0 divergente, `RESULTADO: ok`.

Tempo do turno na mesma rodada de 200 turnos: p50 69,03 ms e p95 93,76 ms, contra p50 72,34 ms e p95
89,89 ms da A1. O p95 subiu três por cento e continua dentro do teto de 100 ms; a diferença está
dentro da variação de relógio que a própria ferramenta documenta.

## O painel da cidade ganhou o terceiro bloco

`UNIDADES`, `EDIFÍCIOS` e agora `MARAVILHAS`, na mesma lista e com o mesmo cabeçalho clicável. A
linha da obra mostra `Legado +N` em âmbar e o rendimento em tinta fraca; o nome e a legenda encolhem
para não encostar nos rótulos, e a linha bloqueada continua sem clique, com o motivo escrito. Obra
já erguida não é linha: o bloco fecha com `Erguidas nesta cidade: <nomes>`, que é a única memória de
que aquela cidade pagou a conta.

A dica da linha de informação passou a aceitar a quinta parcela de felicidade, e só a escreve quando
ela não é zero. A frase de quatro parcelas fica byte a byte igual no caso comum, que é o que os 136
testes do painel conferem.

## O que fica para depois

- O equilíbrio das obras é primeira versão: nenhuma partida longa foi jogada com elas. Custo de 200
  a 450 e Legado de 10 a 23 são da proposta da nota 78, e quem decide se a corrida vale a pena é o
  teste do beta.
- O evento de maravilha só avisa quem perdeu a corrida: `maravilha` não está em `DO_IMPERIO` em
  `eventos.gd`, então a queda da própria fila aparece e a obra alheia não. No alfa passa; no beta a
  pergunta é se o jogador quer saber que o vizinho levantou um Farol.
- A IA rival não fecha as seis obras em 200 turnos, e não precisa: a corrida já existe. Se o beta
  mostrar que ela é fraca, o critério a mexer é a hora de entrar na obra, não o custo.
- `docs/estudio/12-painel-cidade.md` tem referências de linha antigas em quase todo o texto, de
  antes desta fatia, e o portão 4b não confere número de linha (ele conta zero referência desse
  tipo). Duas foram corrigidas nesta fatia, as do bloco novo; o resto é dívida de sincronização de
  doc, não de código.

## A fatia seguinte

A família B é a das promoções e do progresso social: promoção de unidade por experiência,
políticas sociais em três ramos e doutrinas por era, tudo com número já escrito na nota 84.
