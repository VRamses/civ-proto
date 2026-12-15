# 102. Ataque encerra o turno e números na rota longa

Em 14/12/2026, às 23h21, no meio da execução das doze frentes do [doc 100](100-feedbacks-do-amigo.md), o dono trouxe duas ressalvas novas:

> "Eu notei que as unidades estão podendo atacar duas vezes no mesmo turno. Atacar encerra o turno imediatamente. Além disso, gostaria de melhorar aquela função de agendar movimentos de algumas unidades. Se eu escolher mover uma unidade para um tile que está fora da quantidade de passos restantes, o trilhado deve ser um pouco melhor. Vai marcando com um '1, 2, 3 etc etc' os pontos da rota que demandarem mais de um turno para chegar ali. Por exemplo, se eu selecionar um ponto do mapa que leve 5 turnos e minha unidade só possa se mover 2 tiles por turno, a cada 2 tiles da rota deverá ter um número que irá subindo a depender de quantos turnos isso vá levar. Civilization V faz algo semelhante."

Pela regra combinada no começo da conversa ("apenas adicione a lista de tarefas. Não execute nada até eu falar"), este documento só registra as duas frentes. Nada delas foi executado até o dono mandar. Elas entram depois das doze do doc 100.

## 1. Ataque encerra o turno da unidade

**O que o dono viu:** uma unidade ataca, ainda tem movimento e ataca de novo no mesmo turno.

**O que o código faz hoje:** o custo do ataque é `CUSTO_DO_ATAQUE := 1` em `scripts/sim/jogo.gd:76`. Em `_resolver_ataque`, o atacante perde esse custo: `u.movimentos = maxi(0, int(u.movimentos) - CUSTO_DO_ATAQUE)` (`scripts/sim/jogo.gd:4330`). As unidades nascem com 2 de movimento (`MOVIMENTOS_PADRAO := 2`, `scripts/sim/jogo.gd:73`, e o campo `movimento` de `data/sim/unidades.json`), então um guerreiro ou arqueiro com 2 de movimento ataca, fica com 1 e o mesmo comando é aceito de novo. `_comando_atacar` cancela a rota guardada (`sobrevivente.rota = []`, `scripts/sim/jogo.gd:4814-4815`), mas não zera o movimento. A prévia devolve `"custo": CUSTO_DO_ATAQUE` (`scripts/sim/jogo.gd:4177` e `:4239`), e `tools/teste_partida.gd:200` confere esse número. Atacar e capturar cidade já zera o movimento (`scripts/sim/jogo.gd:4368`), mas só nesse caso.

**O que a queixa pede:** depois de um ataque aceito, a unidade fica sem movimento e não ataca nem anda de novo naquele turno. "Encerra o turno" é o turno da unidade, não o turno do jogador: as outras unidades continuam podendo agir e o botão de próximo turno segue normal.

**Tamanho:** pequeno no código (zerar o movimento no ato, ajustar prévia e provas). Médio na prova, porque combate e cidade têm testes que hoje contam com o custo 1 e com o ataque duplo em cenários de teste.

**Decisões a tomar na execução:** o que a prévia passa a mostrar como custo; se o ataque que mata o alvo também deixa o atacante sem movimento (sim, é o caso mais comum); se o ataque do rival segue a mesma regra (sim, a regra mora na simulação); e quais provas de `teste_partida`, `teste_sim`, `teste_combate` e `teste_promocoes` precisam mudar.

## 2. Números de turno nos pontos da rota longa

**O que o dono quer:** ao agendar um destino que passa do movimento do turno, a rota mostra números (1, 2, 3, ...) nos pontos em que cada turno termina. Com 5 turnos de viagem e 2 casas por turno, aparece um número a cada 2 casas, subindo conforme os turnos. É o que o Civilization V faz.

**O que o código faz hoje:** a rota agendada é desenhada por `_atualizar_linha_rota` (`scripts/main.gd:4383`) com a classe `LinhaRota` (`scripts/main.gd:12196`), um pontilhado 3D no chão. O trecho que cabe no movimento do turno sai em âmbar claro e o resto em âmbar apagado (`divisao`, `_atualizar_linha_rota`, `scripts/main.gd:4422-4433`). Não há número, texto nem marca de turno na rota. O cálculo do custo por casa já existe em `jogo.custo_do_passo(u, casa)`, e o orçamento do turno é `u.movimentos`. `_passos_deste_turno` (`scripts/main.gd:5116`) só serve para a animação do movimento já ordenado, não para a rota futura.

**O que a queixa pede:** um número por turno ao longo da rota, começando em 1 no ponto onde a unidade para neste turno, subindo até o último. O número precisa contar o custo real de cada casa (estrada, floresta, serra e água mudam o custo), e não só dividir a quantidade de casas pelo movimento. A rota que cabe no turno atual não precisa de número nenhum, ou mostra só o 1 no destino, a decidir.

**Tamanho:** pequeno a médio. O custo da rota já é calculado; falta guardar em que casa cada turno termina, desenhar os números na tela na posição das casas e provar a conta em mapa com custos diferentes e em rota de vários turnos. O número precisa sumir junto com a rota quando ela é cancelada, trocada, a unidade morre ou muda a seleção.

**Decisões a tomar na execução:** o número fica na última casa de cada turno ou na primeira do turno seguinte; se o 1 aparece no fim do turno atual; se o destino mostra também o total de turnos; e como o número convive com o marcador da casa e com o relevo (o texto precisa ficar por cima do terreno, legível em areia e em água).

## 3. Estado

- Registrado em 14/12/2026, às 23h21.
- Nada executado.
- Ordem de execução: depois das doze frentes do doc 100, quando o dono mandar.
- As duas entram no mesmo padrão de prova das outras: suíte, tela antes e depois, teclado, oito portões e commit no `origin/main`.
