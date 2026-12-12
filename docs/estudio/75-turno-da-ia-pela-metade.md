# 75 - O turno da IA pela metade

> `main`, Godot `4.7.2.stable.official.ed1daf0bf`, 12/12/2026, madrugada. Esta rodada ataca o resto
> de gordura que a [74](74-prato-invisivel-e-pendencias-fechadas.md) deixou apontado, corta o plano
> da IA de 72,17 para 39,63 ms por turno, faz as dez corridas seguidas que faltavam e fecha a
> hipótese de máquina com número, em vez de hipótese.

## 1. O que a madrugada mediu

Configuração fixa, a mesma do alvo escrito na [74](74-prato-invisivel-e-pendencias-fechadas.md):
`tools/medir_turno.gd`, mapa `44x30`, semente `20261211`, seis povos, `200` turnos, cada corrida em
um processo novo e um processo Godot por vez.

Dois instrumentos, os dois fora da árvore versionada:

- `build/perfil3.py` carimba as fases de `scripts/sim/jogo.gd` e imprime `p_renda`, `p_producao`,
  `v_prod`, `v_grade`, `ia_plano`, `ia_exec` e o resto por turno.
- `build/perfil4.py` carimba `scripts/sim/ia_rival.gd` e imprime o custo por fase do plano, contagem
  de BFS e contagem de chamadas, sempre por `1000` planos, que é o que `200` turnos com seis povos
  produzem (cinco planos por turno).

A árvore de base é `9231cbc`, a mesma linha de base do T1. Ela foi medida por `git stash` no mesmo
minuto da árvore nova, porque rodada de madrugada com máquina carregada não se compara com rodada de
ontem: só par de execuções dentro da mesma janela de carga vale.

## 2. Os três cortes

**Corte A, o ataque para de varrer o campo inteiro.** `_ataques` montava o campo de distâncias de
cada unidade com `_passos`, que é BFS de mapa inteiro, só para perguntar se havia alvo a um ou dois
passos de distância (`alcance`). Entrou `_passos_ate(visao, origem, raio)`, BFS limitado por anel:
para de expandir quando a distância passa do raio. A troca é exata porque `_escolher_alvo` só compara
`dist <= alcance`; nada no ataque olha distância maior que o alcance da peça. O BFS limitado continua
devolvendo `Dictionary`, que é o contrato que `tools/teste_ia.gd` cobra em três pontos.

**Corte B, a busca do mais próximo anda em anel em vez de varrer a grade.** Três perguntas faziam
varredura de grade inteira para achar a candidata mais próxima: `_mais_proximo`, `_cidade_ameacada` e
`_casa_de_obra_mais_proxima`. Todas viraram a mesma caminhada em anel a partir da peça, que para no
primeiro anel que tem candidata e desempata por `(y, x)` com `_antes`, o mesmo critério da varredura
antiga (`min` por distância e depois por posição). Resposta vazia continua virando `Vector2i(-1, -1)`
quando nenhuma candidata é alcançável.

**Corte C, o anel sem alocar lista por anel.** A caminhada do corte B criava duas listas por anel
visitado. Virou uma fila só, com o fim do anel marcado por índice: a ordem de visita é a mesma e o
empate continua resolvido no fim do anel inteiro, nunca no meio dele.

## 3. A armadilha da fase que pagava a conta da outra

O corte A sozinho parecia não ganhar nada, e o motivo importa. Números do `perfil4`, por mil planos,
árvore de base contra corte A sozinho:

| fase | base | corte A sozinho |
|---|---|---|
| `_ataques` | 7.901,9 ms | 283,3 ms |
| `_marchas` | 3.246,2 ms | 10.031,0 ms |

O ataque caía 96% e a marcha subia 209%. Não era a caminhada em anel que era lenta:
o campo que `_ataques` montava ficava no memo `passos`, compartilhado no plano, e `_marchas` reaproveitava
esse campo de graça. Tirando o BFS do ataque, a marcha passou a pagar a conta que era da outra fase.
A leitura correta é `_ataques` mais `_marchas` juntos, e é assim que a tabela da seção 4 aparece.

## 4. Antes e depois por função

Par de execuções carimbadas, uma atrás da outra, `build/pf4_base_par.txt` e `build/pf4_novo_par.txt`.
O carimbo infla o tempo de parede, então o que vale aqui é a proporção entre as linhas, não o total.

| linha | base | novo | variação |
|---|---|---|---|
| `_ataques` | 7.901,9 ms | 306,9 ms | -96,1% |
| `_marchas` | 3.246,2 ms | 4.487,5 ms | +38,2% |
| `_ataques` + `_marchas` | 11.148,1 ms | 4.794,4 ms | -57,0% |
| `_producao` | 2.887,4 ms | 2.888,7 ms | 0,0% |
| `_mapa_multi` | 1.820,6 ms | 1.818,3 ms | -0,1% |
| `_passos`, soma do tempo | 8.916,2 ms | 1.423,3 ms | -84,0% |
| `_passos`, contagem de BFS | 9.882 | 1.615 | -83,7% |
| `_distancias` | 521,3 ms | 516,8 ms | -0,9% |
| soma das fases do plano | 14.147,9 ms | 7.781,1 ms | -45,0% |
| `pl_ini`, fora das fases | 18.465,5 ms | 18.361,0 ms | -0,6% |

O ganho não vem de acelerar o que já existia, e sim de parar de perguntar o que não precisava ser
perguntado: nove mil e oitocentas e oitenta e duas BFS por mil planos viraram mil seiscentas e
quinze, quase todas do corte A. `_producao`, `_mapa_multi` e `_distancias` ficaram intactos de
propósito, para o par medir só o que mudou.

## 5. O turno inteiro, antes e depois

Par de execuções limpas, sem carimbo em `ia_rival.gd`, `build/ab2_base.txt` e `build/ab2_novo.txt`,
carimbo só nas fases de `jogo.gd`:

| medida | base | novo | variação |
|---|---|---|---|
| `ia_plano` em 200 turnos | 14.433,8 ms | 7.925,8 ms | -45,1% |
| `ia_plano` por turno | 72,17 ms | 39,63 ms | -32,54 ms |
| `p_renda` | 4.961,1 ms | 5.012,1 ms | +1,0% |
| `v_prod` | 4.779,4 ms | 4.833,9 ms | +1,1% |
| total do turno | 32.849 ms | 26.542 ms | -19,2% |
| p50 | 182,78 ms | 136,21 ms | -25,5% |
| p95 | 247,06 ms | 206,40 ms | -16,5% |
| pior turno | 319,86 ms | 263,52 ms | -17,6% |

As fases do lado do jogo ficaram **mais caras** no par novo (`p_renda` e `v_prod` subiram 1 por
cento), então o ganho de 32,54 ms por turno é todo do plano da IA e não veio de folga de máquina.

## 6. As dez corridas seguidas, cada uma em processo novo

Árvore com os três cortes, `build/p1_final_r1.txt` a `r10.txt`:

| rodada | p50 | p95 | pior turno | média |
|---|---|---|---|---|
| r1 | 124,07 | 195,69 | 226,71 | 118,24 |
| r2 | 120,14 | 196,22 | 221,15 | 115,60 |
| r3 | 135,82 | 213,07 | 240,18 | 131,48 |
| r4 | 131,85 | 205,71 | 242,35 | 128,78 |
| r5 | 134,05 | 200,27 | 220,78 | 128,29 |
| r6 | 133,73 | 198,41 | 216,80 | 128,81 |
| r7 | 140,05 | 204,74 | 226,84 | 133,83 |
| r8 | 132,96 | 205,12 | 258,17 | 128,60 |
| r9 | 138,50 | 206,88 | 637,20 | 132,13 |
| r10 | 130,81 | 202,93 | 234,64 | 123,91 |

Mediana das dez: p50 `133,34`, p95 `203,84`, média `128,69`, pior turno `230,74` ms. As vinte
assinaturas de estado são idênticas à base `9231cbc` nas dez corridas, e a conferência foi por
comparação de string inteira, não por leitura.

E o resultado que não fecha, dito sem enfeite: **o p95 de 100 ms não foi atingido**, nem perto. O
p95 das dez ficou entre 195,69 e 213,07 ms. O teto de 250 ms no pior turno foi respeitado em oito
das dez: a r8 fez 258,17 e a r9 fez 637,20, que é pico de máquina e está medido na seção 7.

## 7. A hipótese de máquina, agora com número

A [74](74-prato-invisivel-e-pendencias-fechadas.md) deixou o pico como hipótese. Agora tem medida.
Um amostrador leu `LoadPercentage` do processador a cada 1,5 segundo durante todas as corridas, e
cada corrida ficou com a carga média do seu próprio intervalo, em `build/cpu_final.txt`.

Sobre dezoito corridas, a carga média da máquina contra o tempo por turno:

| par medido | correlação `r` |
|---|---|
| carga contra média do turno | 0,765 |
| carga contra p95 | 0,767 |
| carga contra pior turno | 0,581 |

Correlação não prova causa, então entrou o experimento controlado: mesmo código, quatro processos
queimando CPU em volta, carga presa em 100% durante as duas corridas,
`build/p3_carga_r1.txt` e `r2.txt`.

| condição | p50 | p95 | pior turno | média |
|---|---|---|---|---|
| máquina como estava (mediana das dez) | 133,34 | 203,84 | 230,74 | 128,69 |
| quatro queimadores, carga 100% | 227,42 | 373,85 | 579,50 | 231,47 |

Com a máquina saturrada, o turno fica **1,80 vez mais lento** com o mesmo código e as mesmas vinte
assinaturas. E o dado que fecha a conta: nas dezesseis corridas sem queimador a carga média já era
**87%**, com picos de 96 a 100%, porque esta máquina roda assistente, navegador e
o próprio medidor junto. A rodada da noite anterior, com a mesma árvore e p95 entre 198,99 e 229,22
ms, e a linha de base de hoje, medida na mesma janela, com p95 de 232,87 a 264,33 ms, são a mesma
máquina em cargas diferentes: o total das seis corridas de base variou de 30.049 a 37.528 ms, 24,9
por cento de amplitude, sem uma linha de código diferente entre elas.

## 8. O que sobrou e a conta do p95 de 100 ms

Sobra, por mil planos, no plano da IA: `_marchas` 4.487,5 ms (22,4 ms por turno), `_producao`
2.888,7 ms (14,4), `_mapa_multi` 1.818,3 ms (9,1), `_passos` 1.423,3 ms (7,1) e `_distancias` 516,8
ms (2,6). A caminhada em anel do corte B e C é hoje o maior item isolado do plano.

A conta honesta do alvo, com `128,69` ms de média por turno e `39,63` ms deles no plano da IA: mesmo
zerando o plano inteiro, a média cairia para uns 89 ms e o p95 ficaria perto de 150 ms, porque a
largura da distribuição não vem da IA. As fases do lado do jogo somam uns 59 ms por turno
(`p_renda` 25, `v_prod` 24, `p_producao` 10). **O p95 de 100 ms não fecha só com corte de IA**: para
chegar lá é preciso cortar também `p_renda` e `v_prod`, que não são plano de rival e por isso não
entraram nesta rodada.

## 9. O que fica aberto

- **Campo multi-origem por plano.** As buscas em anel de `_marchas` respondem "qual a cidade inimiga
  mais próxima desta peça" uma peça por vez, e quase todas as peças perguntam a mesma coisa. Uma BFS
  multi-origem semeada com as cidades inimigas em ordem de `(y, x)` responde todas em uma passada, e
  o desempate por primeiro semeado coincide com o `_antes` por indução no nível. Não entrou porque a
  prova é de indução sobre ordem de fila, não de igualdade trivial, e o critério desta rodada era
  mudança com equivalência demonstrável. Candidato número um da próxima.
- **`_casas_de_obra` censo de grade inteira repetido.** É chamado uma vez em `_producao` e mais uma
  vez por civil em `_casa_de_obra_mais_proxima`. Cachear por plano é barato e não muda decisão, mas
  também não muda a ordem das candidatas, então precisa de assinatura para provar.
- **Fases do lado do jogo.** `p_renda` e `v_prod` são hoje maiores que o plano da IA inteiro.
- **Teto de 250 ms no pior turno.** Oito de dez. A r8 (258,17) e a r9 (637,20) estouraram, e a r9
  aconteceu num pico de carga de 96% medido no mesmo intervalo. Com a máquina livre, o pior
  turno desta árvore foi 216,80 ms na r6.
- **As dez corridas valem para esta árvore.** Qualquer corte novo derruba a tabela inteira: protocolo
  é dez corridas novas depois da última mudança de código, não antes.
