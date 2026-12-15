# 102. Ataque encerra o turno e números na rota longa

Em 14/12/2026, às 23h21, no meio da execução das doze frentes do [doc 100](100-feedbacks-do-amigo.md), o dono trouxe duas ressalvas novas:

> "Eu notei que as unidades estão podendo atacar duas vezes no mesmo turno. Atacar encerra o turno imediatamente. Além disso, gostaria de melhorar aquela função de agendar movimentos de algumas unidades. Se eu escolher mover uma unidade para um tile que está fora da quantidade de passos restantes, o trilhado deve ser um pouco melhor. Vai marcando com um '1, 2, 3 etc etc' os pontos da rota que demandarem mais de um turno para chegar ali. Por exemplo, se eu selecionar um ponto do mapa que leve 5 turnos e minha unidade só possa se mover 2 tiles por turno, a cada 2 tiles da rota deverá ter um número que irá subindo a depender de quantos turnos isso vá levar. Civilization V faz algo semelhante."

Pela regra combinada no começo da conversa ("apenas adicione a lista de tarefas. Não execute nada até eu falar"), este documento registrava as duas frentes sem executá-las. Em 15/12/2026 o dono autorizou: «Prossiga com o qe falta. Defina uma meta». As duas frentes foram feitas na rodada 88; o código e a tabela de estado são o commit `6f6b29f`, no `origin/main`, e o relatório de prova está em [07-testes](07-testes.md). Este documento guarda o pedido, a regra final e as decisões.

## 1. Ataque encerra o turno da unidade

**O que o dono viu:** uma unidade ataca, ainda tem movimento e ataca de novo no mesmo turno.

**O que o código fazia:** o ataque custava `CUSTO_DO_ATAQUE := 1` em `scripts/sim/jogo.gd`. Em `_resolver_ataque`, o atacante perdia esse custo: `u.movimentos = maxi(0, int(u.movimentos) - CUSTO_DO_ATAQUE)`. No catálogo, guerreiro e arqueiro têm 2 de movimento (`movimento` em `data/sim/unidades.json`; `MOVIMENTOS_PADRAO := 2` é o padrão de reserva), então um guerreiro ou arqueiro que atacava ficava com 1 e o mesmo comando era aceito de novo. `_comando_atacar` cancelava a rota guardada (`sobrevivente.rota = []`), mas não zerava o movimento. A prévia e o resultado devolviam `"custo": 1`, e `tools/teste_partida.gd` conferia esse número. Só atacar e capturar cidade zerava o movimento; o ataque comum deixava saldo.

**O que ficou:** atacar gasta todo o movimento que sobrou. `_resolver_ataque` faz `u.movimentos = 0`: a unidade que atacou não ataca nem anda de novo naquele turno, as outras unidades do jogador seguem agindo e o turno do jogador não vira sozinho. A regra mora na simulação, então vale igual para o rival e para a IA. A captura de cidade continua zerando o movimento e marcando `capturou`, como antes.

A prévia e o resultado devolvem o saldo inteiro como custo: com 2 de movimento, `"movimentos": 2, "custo": 2`; com 1, `"movimentos": 1, "custo": 1`. O cartão escreve `Custa 2 de 2 movimentos` (ou `Custa 1 de 1 movimento`). Sem movimento, `previsao_ataque` devolve `ok=false`, `motivo="sem movimento"`, `"movimentos": 0, "custo": 0`, e o cartão traduz para `Sem movimento neste turno`. `CUSTO_DO_ATAQUE` deixou de existir. A rota agendada da unidade continua sendo cancelada no ataque.

**Provas:** `teste_partida` ganhou `_conferir_ataque_encerra_so_o_turno_da_unidade` (12 provas) e mudou `_conferir_dano` para exigir custo 2 e movimento 0; `teste_promocoes` devolve o movimento depois do ataque, e `teste_acessibilidade` passou a testar a prévia com custo 2 e a recusa sem movimento com custo 0. A sonda de janela `build/sonda_itens13_14.gd` compara a árvore antiga e a nova e grava `build/fatia7b-antes/ataque-*.png` e `build/fatia7b-depois/ataque-*.png`: a prévia passa de `Custa 1 de 2 movimentos` para `Custa 2 de 2 movimentos`; no depois, o primeiro `A` real tira 80 para 30 e zera o movimento, o segundo `A` real não fere de novo (30 para 30), o turno fica em 1 e a câmera não se move; outra unidade ainda ataca no mesmo turno (80 para 30). O `--autotest` fecha 1000 provas, 0 falhas.

## 2. Números de turno nos pontos da rota longa

**O que o dono quer:** ao agendar um destino que passa do movimento do turno, a rota mostra números (1, 2, 3, ...) nos pontos em que cada turno termina. Com 5 turnos de viagem e 2 casas por turno, aparece um número a cada 2 casas, subindo conforme os turnos. É o que o Civilization V faz.

**O que o código fazia:** a rota agendada era desenhada por `_atualizar_linha_rota` (`scripts/main.gd`) com a classe `LinhaRota`, um pontilhado 3D no chão. O trecho que cabia no movimento do turno saía em âmbar claro e o resto em âmbar apagado. Não havia número, texto nem marca de turno na rota. O cálculo do custo por casa já existia em `jogo.custo_do_passo(u, casa)`, e o orçamento do turno é `u.movimentos`; `_passos_deste_turno` só servia para a animação do movimento já ordenado.

**O que ficou:** `jogo.paradas_da_rota(id)` simula a caminhada numa cópia muda da unidade e devolve uma parada por fim de turno, no formato `{turno, indice, casa}`. O `indice` é a quantidade de passos já andados até essa parada, contada da casa atual: 0 é a própria casa atual, e a consulta não mexe na unidade, na assinatura do estado nem no diário. Cada turno usa o movimento real da unidade e desconta `custo_do_passo`, então estrada, floresta, colina e água entram na conta. Com um corredor de 10 passos planos e 2 de movimento, saem 5 paradas, nos índices 2, 4, 6, 8 e 10, com turnos de 1 a 5; com floresta em três casas do corredor, saem 7 paradas, nos índices 1, 2, 3, 5, 6, 8 e 10.

**O que aparece na tela:** `scripts/rotulos_rota.gd` desenha um selo redondo de 28 px por parada, com o número em tinta clara e borda âmbar, 30 px acima do centro da casa. O selo é desenhado em coordenada de tela preso à casa, ignora o mouse e some quando a casa sai da tela ou fica sob a faixa do topo (48 px). Os selos acompanham câmera e zoom: a posição é projetada de novo a cada quadro e a lista de paradas só é refeita quando a rota, a unidade selecionada, o turno ou o movimento mudam. A linha pontilhada continua mostrando o caminho inteiro, com o trecho deste turno em âmbar claro.

**Decisões tomadas:** rota que cabe inteira no turno atual não mostra número; o número 1 fica na parada do fim do turno atual, que pode ser a casa atual quando o movimento já acabou; o último número é o destino e também o total de turnos, sem selo de total separado. A rota longa continua com a estimativa de ocupação de agora: se outra unidade bloqueia a passagem num turno futuro, a numeração para antes do bloqueio e é refeita no turno seguinte, quando a caminhada de verdade recalcula; a linha pode continuar além da última parada enquanto o bloqueio existir.

**Provas:** `teste_partida` cobre rota plana (5 paradas), turno já gasto (5), floresta em três casas (7), rota curta (nenhuma), unidade sem rota, id inexistente e rota bloqueada (nenhuma), e confere que unidade, assinatura e diário não mudam. O autoteste de `main.gd` confere a camada, a quantidade de selos, os textos 1..N, os turnos, os índices, a posição contra `unproject_position` com o deslocamento de 30 px, a ordem `rotulos < placas < hud`, o `MOUSE_FILTER_IGNORE`, a névoa, a troca de seleção, o arrasto e a ordem por `_click_move`. A sonda de janela grava `build/fatia7b-antes/rota-5-turnos.png` e `build/fatia7b-depois/rota-5-turnos.png`, além de `rota-cancelada.png`; no depois, a rota de 5 turnos em 10 passos, com os 2 primeiros já andados, mostra os selos 1 a 5 nas paradas de índice 0, 2, 4, 6 e 8 e `visiveis=5`; o `P` real cancela a rota e, no depois, os selos, sem passar o turno. No antes, `paradas=[] selos= visiveis=0`.

## 3. Estado

- Registrado em 14/12/2026, às 23h21.
- Feito em 15/12/2026, na rodada 88, depois da autorização do dono.
- Código e tabela de estado no commit `6f6b29f`, no `origin/main`; o golden local de 540 turnos fica em `build/assinaturas_base.txt`, fora do git. O relatório completo está em [07-testes](07-testes.md).
- 51 suítes, 15.696 provas, 0 falhas; `--autotest` com 1000 provas, 0 falhas; sonda de janela com 20 provas, 0 falhas; os oito portões com `RESULTADO: ok`.
- Estado: 20 de 20 pontos iguais, 0 divergente; p50 81,95 ms, p95 111,52 ms, max 134,61 ms.
- Goldens: `tools/assinaturas_estado.txt` recongelada em 15/12/2026 (17 dos 20 pontos mudaram; primeira divergência no turno 10) e o golden de 540 turnos do `teste_ia` em `build/assinaturas_base.txt` regerado (201 das 540 assinaturas mudaram; a primeira divergência na ordem do arquivo é o turno 3 da semente 20261211, mapa 24 x 18, e no turno 2 já mudam quatro dos nove blocos). O item 13 muda o estado; o item 14 é leitura pura. Motivos nos cabeçalhos; bases antigas em `build/assinaturas_base_14dez.txt` e `build/assinaturas_estado_14dez.txt`.
- Nenhuma release foi gerada; a 1.1.0 publicada continua a mesma. Os itens reservados (cartão único a 360 px, prévia de combate dentro do cartão, formato do save, desgaste de guerra e preços da paz) não foram tocados.

## 4. Atualização da release 1.2.0 (15/12/2026)

A 1.2.0 saiu em 15/12/2026 e levou estes dois itens ao amigo. O que este documento diz da rodada 88
continua verdadeiro para a época: o selo estava a 30 px, o autoteste tinha 1.000 provas e nenhuma
release tinha sido gerada. O que mudou depois está no [doc 103](103-a-release-da-versao-1-2-0.md):
o selo de casa vazia ficou a 12 px nominais do centro do tile, o de casa ocupada sobe 46 px para
não tapar a peça, a linha passou a acompanhar o relevo e o pontilhado deixou de reiniciar em cada
casa. O autoteste fechou 1.007 provas e os oito portões seguiram verdes.
