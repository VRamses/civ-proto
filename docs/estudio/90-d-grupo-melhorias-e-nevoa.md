# 90: seleção múltipla, melhorias e prévia na névoa

Fatia D das quatorze da nota [83](83-o-caminho-ate-o-fim-da-alpha.md), no dia 13/12/2026. As fatias A1, A2, B e C já estavam fechadas nas notas [85](85-a1-recursos-do-mundo.md), [86](86-a2-maravilhas-na-partida.md), [87](87-b-promocoes-politicas-e-pessoas.md) e [89](89-c-cidades-estado-barbaros-e-embarque.md).

A família tem três fatias, e esta nota é escrita em três passos, um por fatia: o que está fechado tem número e prova, o que falta está dito como falta.

## Fatia 10: seleção múltipla e ordem em grupo (fechada)

O pedido escrito era curto: hoje o jogo trabalha uma unidade por vez, e o dono quer selecionar com laço ou com Shift e mandar o grupo para o mesmo destino.

### A conta mora na simulação

Três funções novas em [jogo.gd](../../scripts/sim/jogo.gd), 86 linhas, logo depois de `previsao_de_movimento`:

- `plano_do_grupo(ids, destino, jogador)` devolve `destino`, `plano` com a casa de cada unidade, `parados` e `recusados`. Tira id repetido, ordena por id para a mesma seleção dar sempre a mesma ordem, e recusa com motivo escrito: unidade inexistente, unidade de outro jogador, já está na casa do destino, sem casa livre perto do destino.
- `_vaga_do_grupo` é a única que escolhe casa: anel de 1 até `RAIO_DO_GRUPO = 2` em volta do destino, ordenado por anel, depois linha, depois coluna. Só aceita casa que existe, que a unidade atravessa, que não está tomada por outra peça do grupo e que passa em `_avaliar_mover`. Sem casa, devolve `VAGA_NENHUMA` e a unidade entra em `recusados`.
- `mover_em_grupo(ids, destino, jogador)` executa um `mover` por unidade na ordem do plano e devolve `ok`, `feitos`, `recusados`, `parados` e o plano.

Nada foi empilhado de propósito: a primeira unidade fica com a casa clicada e as outras tomam a casa livre mais próxima, então duas peças nunca dividem a mesma casa. Quem escolhe é a simulação, nunca a cena: se a cena escolhesse, a mesma seleção poderia dar ordens diferentes em dois cliques.

### A cena só desenha

Em [main.gd](../../scripts/main.gd), 310 linhas a mais:

- estado de seleção com `selecionadas: Array[int]`, `_selecionar_varias`, `_alternar_no_grupo` e `_select` desfazendo o grupo;
- anel de cada peça do grupo por um poço de `MeshInstance3D` reaproveitado, no mesmo material do marcador de seleção;
- laço por Shift e arrasto: `_apertar_botao_esquerdo` arma o laço só com Shift, `_arrastar_laco` desenha um `Panel` com `StyleBoxFlat`, `_fechar_laco` converte o retângulo da tela em unidades, `_unidades_no_retangulo` aceita só peça do jogador que a névoa já mostrou;
- arrasto sem Shift continua sendo o que era: panorâmica do mapa;
- Shift no clique soma ou tira uma peça do grupo, com aviso no HUD dizendo quantas estão selecionadas;
- botão direito com duas ou mais peças chama `_ordenar_grupo`, que usa `mover_em_grupo` e avisa quantas receberam a ordem e quantas foram recusadas.

A ordem de grupo não anima passo a passo: a cena sincroniza as peças e desenha o que a simulação planejou. Andar animado é do clique de uma peça só.

### A prova

- [teste_grupo.gd](../../tools/teste_grupo.gd), 321 linhas, 63 provas: constantes, plano vazio, recusas, deduplicação e ordem, determinismo entre duas chamadas, peça que já está no destino, escolha de vaga, ordem de verdade e a regra de não empilhar.
- O autoteste da cena ganhou a prova `_autotest_grupo`, quinze provas: grupo de duas peças, peça do cartão sendo a de menor id, anel da segunda peça visível, Shift tirando e somando, laço pegando as duas, laço longe não pegando ninguém, ordem movendo ou agendando, nenhuma casa dividida e o grupo sumindo no clique de uma peça. Rodada fechada em 885 provas e 0 falhas.
- `rodar_testes.cmd` passou a rodar 49 suítes.

### Um defeito de prova que apareceu no caminho

A prova antiga "o clique direito andou mais de uma casa na prova da névoa" falhou na primeira rodada com o código novo. A causa não era a névoa nem o grupo: ela emprestava ao guerreiro o movimento máximo do turno, dois pontos, e o destino ficava a cinco casas; quando os dois primeiros passos custavam dois pontos cada, a peça parava na primeira casa e a conta de distância media terreno, não a ordem do clique. A prova agora só aceita destino cujos dois primeiros passos cabem no movimento, e empresta `MOVIMENTO_DA_PROVA_DA_NEVOA = 8` durante a prova, devolvendo o valor antigo no fim. A asserção não afrouxou: continua exigindo duas casas de distância.

## Fatia 11: pasto, estrada e porto (aberta)

Falta: as três melhorias no catálogo, com a estrada cortando o custo de movimento, que hoje não existe; só fazenda, mina e serraria estão no jogo. A conta entra em `custo_do_passo`, então a estrada muda o turno, e por isso o portão 2 vai precisar de rebaseline justificado quando esta fatia fechar.

## Fatia 12: a prévia de movimento respeitar a névoa (aberta)

Falta: o caminho destacado hoje é calculado com o mapa inteiro conhecido e desenha por cima de casa desconhecida. Defeito de correção, não de gosto. As outras quatro sobras da névoa ficam como estão, porque são decisão escrita na nota [84](84-decisoes-do-dono.md).

## O que esta fatia não faz

Balanceamento de grupo, teto de peças por seleção e comportamento de bárbaro com grupo ficam para o beta: a alpha entrega a mecânica, e a nota [84](84-decisoes-do-dono.md) já registra que afinar número é polimento.
