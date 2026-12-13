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

## Fatia 11: pasto, estrada e porto (fechada)

O pedido era o que faltava na lista de melhorias: o jogo tinha fazenda, mina e serraria, e o dono quer pasto, estrada e porto, com a estrada cortando o custo de movimento.

### O catálogo passou de três para seis

[melhorias.json](../../data/sim/melhorias.json) ganhou três linhas e dois campos novos:

- `pasto`: exige `pastoreio`, 3 turnos, planície e campo, +1 produção. É a obra mais barata do catálogo, então o trabalhador novo entrega rendimento no primeiro punhado de turnos em vez de esperar os 4 da fazenda.
- `estrada`: exige `alvenaria`, 3 turnos, planície, campo, colina e floresta, `"movimento": 1`, sem rendimento. A estrada não é enfeite nem bônus de renda: ela muda o turno.
- `porto`: exige `navegacao`, 5 turnos, planície, campo e colina, `"costa": true`, +1 comida e +1 ouro. A casa do porto é de terra, encostada na água, porque quem ergue é o trabalhador da terra; casa de água não aceita obra.

A conta de onde cada uma cabe, quanto demora e o que rende continua em [melhorias.gd](../../scripts/sim/melhorias.gd), que agora lê `movimento` e `costa` e expõe `custo_de_movimento(melhorias, id)` e `exige_costa(melhorias, id)`. `pode_construir` ganhou o parâmetro `encosta_na_agua` e recusa o porto no interior com o motivo "Porto precisa de casa encostada na água". Id desconhecido continua devolvendo `0`, `false`, `""` e lista vazia.

### A estrada entra no custo do passo

`custo_do_passo` em [jogo.gd](../../scripts/sim/jogo.gd) era a única porta do custo de andar: agora ela lê a melhoria da casa e fica com o menor entre o terreno e a estrada, `mini(custo_do_terreno, 1)`. Floresta de custo 2 passa a 1, planície de custo 1 não muda, e o resto do caminho (`caminho`, `_caminho`, `previsao_de_movimento`, o orçamento da IA) usa a mesma função, então ninguém precisou ser tocado. O delta da estrada é sempre para baixo: não existe casa que a estrada encareça.

O porto dependia de uma pergunta que só o mapa sabe responder, então `jogo.gd` ganhou `encosta_na_agua(casa)`, que varre `mapa.vizinhos` procurando água. A obra de trabalhador passa a resposta em `_comando_melhorar`; o cartão do HUD passa em `_obra_sugerida`; e a IA tem a resposta própria em `ia_rival.gd`, calculada sobre a grade da visão, porque ela não enxerga o mapa do jogo.

### O espelho da IA aprendeu a costa

Em [ia_rival.gd](../../scripts/sim/ia_rival.gd), `_obra_que_cabe` passou a recusar melhoria de costa em casa do interior, e o censo `_casas_de_obra` separa as casas que aceitam obra comum das que só aceitam obra de costa: casa de planície do interior deixa de contar como lugar de obra quando o que falta é porto, e casa de colina da beira passa a contar. A ordem de escolha ficou rendimento primeiro, depois menos turnos e por fim o id: com seis melhorias no catálogo, a primeira que cabia passou a ser a estrada, que não rende nada, e o rival deixava de erguer mina e fazenda porque sempre havia uma estrada aceita. A decisão está provada em [teste_ia.gd](../../tools/teste_ia.gd), em colina com agricultura e mineração, onde a obra pedida é a mina e não a estrada.

### A prova

- [teste_melhorias.gd](../../tools/teste_melhorias.gd), 70 provas, `MELHORIAS OK`: catálogo (as seis melhorias, ordem da tabela, campos novos, id desconhecido), regras (`pode_construir` para porto de costa, porto do interior, porto sem tecnologia, estrada em água e em montanha, pasto em floresta e casa ocupada), rendimento da casa, partida de verdade (floresta de custo 2 que cai para 1 com estrada, planície que não muda, costa reconhecida nas duas direções, estrada que sobrevive ao `retrato` e ao `carregar_retrato`) e o espelho da IA, inclusive a varredura de 72 combinações de terreno, costa e tecnologia onde toda escolha da IA precisa passar em `pode_construir` e nenhuma obra aceita pela regra pode ficar de fora.
- [teste_melhoria.gd](../../tools/teste_melhoria.gd) passou de três para seis ids e continua fechando em 118 provas.
- [teste_modelos.gd](../../tools/teste_modelos.gd), 316 provas: as três peças novas entram no envelope de altura de enfeite, entre 0,15 e 0,50.
- `rodar_testes.cmd` passou a rodar 50 suítes.

### O desenho: as três peças 3D

As três melhorias novas ganharam malha em `ferramentas/forma`, com `npx -y forma-3d@0.4.1 eval --strict`:

| peça | arquivo | triângulos | altura | o que se vê na casa |
|---|---|---|---|---|
| pasto | [pasto.forma](../../ferramentas/forma/pasto.forma) | 46 | 0,160 | cercado de tábua com feno no canto |
| estrada | [estrada.forma](../../ferramentas/forma/estrada.forma) | 24 | 0,170 | faixa diagonal rasa no chão e um marco de pedra |
| porto | [porto.forma](../../ferramentas/forma/porto.forma) | 52 | 0,170 | cais sólido com galpão de telhado de duas águas |

`PECA_DA_MELHORIA` em [modelos3d.gd](../../scripts/modelos3d.gd) cobre os seis ids. A entrada da estrada é a que exigiu decisão: uma faixa de 0,016 de altura, que é o que ela mede de verdade no mapa, sumia na distância da câmera, então a peça ficou com a faixa rasa mais um marco de 0,17 para o jogador ver que a casa tem estrada. As três passam no teto de 60 triângulos por peça de cenário e no envelope de altura, e cada uma tem fonte declarada em `ferramentas/forma` (o portão 4c confere a contagem declarada contra a medida).

## Fatia 12: a prévia de movimento respeitar a névoa (fechada)

O caminho destacado era calculado com o mapa inteiro conhecido, então a linha desenhada mostrava o desvio que a busca achava por terreno que o jogador nunca tinha visto. Defeito de correção, não de gosto: o desenho entregava informação que o jogador não tinha. As outras quatro sobras da névoa ficam como estão, porque são decisão escrita na nota [84](84-decisoes-do-dono.md): o rival enxerga tudo, não há custo de manutenção de névoa, não há memória de mapa para o rival e a borda é corte seco.

### A regra: planejar só com o que se viu

`_caminho` em [jogo.gd](../../scripts/sim/jogo.gd) ganhou uma guarda de conhecimento ao lado da guarda de passagem: `_conhecida_no_caminho(unidade, casa)` consulta `explorado_por(dono, casa)` e recusa a casa que o dono não viu. Como `explorado_por` responde `true` para todo dono que não é o da vez, o rival, o bárbaro e a cidade-estado continuam planejando com o mapa inteiro, exatamente como antes: a regra só aperta o plano do jogador, e é por isso que ela não mexe em assinatura de IA.

### A ordem para o escuro não é recusada

A primeira tentativa foi recusar a ordem com o motivo "destino na névoa". Ficou errado por dois motivos: a promessa escrita do jogo é que ordem de mover é sempre aceita e a rota fica agendada, e apontar para o escuro é gesto de sempre do jogador. A ordem continua aceita e o plano é parcial: `_rota_ate_a_nevoa` faz a mesma busca de custo só por casa conhecida e para na casa conhecida que mais aproxima a peça do destino (hex primeiro, custo depois, y e x no fim). A rota guardada é toda de casa vista, a unidade anda até a borda do que você conhece e o turno seguinte, com a névoa que o próprio passo abriu, continua a marcha.

O comando de mover e a `previsao_de_movimento` passam a devolver `"parcial": true` quando a rota não termina na casa pedida. A cena usa essa prévia para a animação em vez de pedir o caminho ao mapa inteiro, e o HUD avisa "Destino na névoa: a unidade vai até a borda do que você conhece." O recorte da linha desenhada em `_atualizar_linha_rota` continua onde estava, agora como segunda defesa: a rota já não tem passo no escuro para recortar.

### A prova

- [teste_sim.gd](../../tools/teste_sim.gd), 901 provas, `TESTE DA SIMULAÇÃO OK`, com três conferências para a fatia: 32 rotas medidas do jogador, 0 passos em casa desconhecida (e a mesma peça, com dono que enxerga tudo, achando rota para a casa escura), a prévia e a ordem para casa na névoa aceitam e voltam parciais com a rota toda conhecida e a parada na borda, e o rival continua achando rota para o mapa inteiro.
- As seis provas de planejamento que apontavam para longe passaram a abrir a memória de mapa antes de medir (`_revelar_mapa`), porque a partir desta fatia a rota do jogador só pisa em casa vista: sem isso elas mediam a névoa em vez do orçamento de movimento.
- Autoteste da cena, `AUTOTEST OK` com 888 provas e nenhuma falha. A prova da névoa no clique direito passou a abrir a memória de mapa num raio de 8 casas antes de escolher o destino, e a prova da linha no escuro passou a pedir a rota parcial à simulação: sem isso as duas mediam a névoa em vez do que queriam medir.

## As duas travas de assinatura, refeitas uma vez

As fatias 11 e 12 mudam comportamento de propósito, então as duas travas de assinatura foram refeitas de uma vez, com a medição fresca e o motivo escrito no cabeçalho de cada arquivo:

- `build/assinaturas_base.txt`, tabela de 540 turnos do `teste_ia` (3 sementes x 3 tamanhos x 60 turnos, oponente Roma), regerada pelo próprio `medir_turno.gd --golden`. [teste_ia.gd](../../tools/teste_ia.gd) fecha em 196 provas e 0 falhas contra a tabela nova.
- [assinaturas_estado.txt](../../tools/assinaturas_estado.txt), 20 pontos de controle em 200 turnos na configuração travada, refeita a partir da medição fresca; `conferir_estado.py --falhar` fecha em 20 iguais e 0 divergentes.

O motivo é o mesmo nos dois arquivos: a estrada muda o custo de andar e o catálogo de melhorias, e a ordem de escolha da IA passou a olhar rendimento primeiro. A fatia 12 não entra na assinatura, porque a névoa só aperta o plano do jogador: `explorado_por` responde `true` para todo dono que não é o da vez, então rival, bárbaro e cidade-estado continuam planejando com o mapa inteiro. Medido antes de regravar, o desvio foi de 178 linhas de 540 na tabela do `teste_ia` e de 18 pontos de 20 na tabela de estado.

## O que esta fatia não faz

Balanceamento de grupo, teto de peças por seleção e comportamento de bárbaro com grupo ficam para o beta: a alpha entrega a mecânica, e a nota [84](84-decisoes-do-dono.md) já registra que afinar número é polimento.
