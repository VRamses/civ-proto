# Conteúdo integrado: 12 edifícios, 12 unidades e 4 custos ajustados

Integração da proposta validada `data/sim/propostas/conteudo-v1.json` nos dados em uso do
projeto, feita em 02/12/2026. O caminho escolhido foi "integrar de verdade e corrigir o que o
contrato exigia", não o de encolher a proposta: entram os 12 edifícios e as 12 unidades, cada
edifício é ligado à tecnologia que já declara em `requer_tecnologia`, o teto de itens de
`desbloqueia` sobe de 2 para 3 no contrato e quatro custos são acertados para caber na faixa da
era. As 6 maravilhas e os 12 recursos ficam fora porque o projeto não tem arquivo, contrato nem
código para eles. O rival recebeu uma correção real: nunca mais emite ataque para alvo que já
morreu no mesmo turno.

Estado final medido nos arquivos: 24 edifícios em `data/sim/edificios.json`, 20 unidades em
`data/sim/unidades.json`, 30 tecnologias em `data/sim/tecnologias.json`, 12 delas com um item
novo em `desbloqueia`. `validar.cmd` sai com código 0 e um único aviso, o de `lideres.json` que
já existia.

## 1. Os 12 edifícios

Todos entram com o mesmo formato compacto de uma linha por objeto usado no arquivo, na ordem da
proposta, sem o campo `requer_tecnologia` (ver seção 2). A ausência valeu até 07/12/2026: no turno
52 o dono decidiu que quatro deles passam a exigir a tecnologia, e a nota no fim da seção 2 diz
quais.

| id | era | custo | rendimento (ouro/ciência/cultura/produção/felicidade) | linha |
|---|---|---|---|---|
| granja | antiga | 30 | 0/0/0/1/0 | `data/sim/edificios.json:14` |
| mina_ouro | antiga | 50 | 2/0/0/0/0 | `data/sim/edificios.json:15` |
| olaria | antiga | 40 | 1/0/0/0/0 | `data/sim/edificios.json:16` |
| escola_escribas | antiga | 50 | 0/1/1/0/0 | `data/sim/edificios.json:17` |
| forja | classica | 80 | 0/0/0/2/0 | `data/sim/edificios.json:18` |
| porto | classica | 100 | 2/0/0/0/0 | `data/sim/edificios.json:19` |
| academia | medieval | 140 | 0/3/0/0/0 | `data/sim/edificios.json:20` |
| aqueduto | medieval | 160 | 0/0/0/0/2 | `data/sim/edificios.json:21` |
| catedral | renascentista | 200 | 0/0/4/0/2 | `data/sim/edificios.json:22` |
| imprensa | renascentista | 220 | 0/2/2/0/0 | `data/sim/edificios.json:23` |
| observatorio | renascentista | 240 | 0/5/0/0/0 | `data/sim/edificios.json:24` |
| estacao_ferroviaria | industrial | 300 | 3/0/0/2/0 | `data/sim/edificios.json:25` |

## 2. Os 12 edifícios ligados à tecnologia declarada

A ligação vive só em `data/sim/tecnologias.json`, no `desbloqueia` da tecnologia que o edifício
declara. O item novo entra no fim da lista, depois dos que já estavam, e essa ordem é provada:
`tools/teste_tecnologias.gd:348` exige a lista exata de `agricultura` como
`["celeiro", "colono", "granja"]`.

| tecnologia | item novo | lista final | linha |
|---|---|---|---|
| agricultura | granja | celeiro, colono, granja | `data/sim/tecnologias.json:2` |
| mineracao | mina_ouro | guerreiro, mina_ouro | `data/sim/tecnologias.json:3` |
| ceramica | olaria | monumento, olaria | `data/sim/tecnologias.json:5` |
| escrita | escola_escribas | biblioteca, escola_escribas | `data/sim/tecnologias.json:6` |
| metalurgia | forja | lanceiro, forja | `data/sim/tecnologias.json:9` |
| navegacao | porto | trirreme, porto | `data/sim/tecnologias.json:11` |
| filosofia | academia | templo, academia | `data/sim/tecnologias.json:12` |
| engenharia | aqueduto | catapulta, aqueduto | `data/sim/tecnologias.json:14` |
| teologia | catedral | catedral | `data/sim/tecnologias.json:19` |
| imprensa | imprensa | universidade, imprensa | `data/sim/tecnologias.json:20` |
| astronomia | observatorio | observatorio | `data/sim/tecnologias.json:24` |
| ferrovia | estacao_ferroviaria | estacao_ferroviaria | `data/sim/tecnologias.json:27` |

Três pontos que a tabela não mostra:

- **O contrato mudou em um campo só.** `data/schema/v1.json:26` passou de `max_itens: 2` para
  `max_itens: 3`, porque `agricultura` já liberava dois itens e recebeu o terceiro. O único
  consumidor dessa regra é genérico, `tools/validar.gd:123-124` compara `lista.size()` com
  `int(regra["max_itens"])`; nada no validador assume o número 2. `requer` continua com
  `max_itens: 2` (`data/schema/v1.json:25`) e não foi tocado.
- **O vínculo não foi copiado para `edificios.json`.** O contrato de edifício não tem o campo
  `requer_tecnologia` (`data/schema/v1.json:30-56`), então copiá-lo geraria 12 avisos de campo
  desconhecido no `validar.cmd`. O dado em uso fica limpo e a ligação fica no lugar que o jogo
  já lê. `tools/teste_conteudo.gd` prova a ausência do campo nos 12 edifícios novos.
- **As unidades não ganharam tecnologia inventada.** A proposta não declara
  `requer_tecnologia` para nenhuma das 12 unidades, e a regra do trabalho era usar exatamente a
  tecnologia da proposta. Elas entram nos dados sem vínculo e sem aparecer em `desbloqueia`;
  `tools/teste_conteudo.gd` e `tools/validar_proposta.gd` provam que nenhuma unidade nova
  aparece em lista de tecnologia.
- **Colisão de nome, não de id.** O edifício `imprensa` e a tecnologia `imprensa` têm o mesmo id
  em espaços diferentes (conteúdo e árvore). O validador da proposta já registra isso como nota,
  não como erro: `nota: ids de conteudo iguais a ids de tecnologia (espacos distintos): imprensa`.

> **Nota de 07/12/2026 (turno 52): o vínculo voltou para `edificios.json`.** O dono discordou da
> ausência e mandou travar quatro edifícios da era antiga pela tecnologia que já os listava:
> `mina_ouro` pede `mineracao`, `olaria` pede `ceramica`, `escola_escribas` e `biblioteca` pedem
> `escrita`. Os quatro restantes da era antiga (`monumento`, `celeiro`, `granja`, `muralha`) seguem
> liberados de largada. A consequência está assumida: cidade que bate no teto de unidades e já ergueu
> os quatro edifícios livres fica sem o que produzir até o jogador pesquisar. Depois da mudança,
> `validar.cmd` deu `RESULTADO: ok, 0 aviso(s)`; as provas vivem em `tools/teste_conteudo.gd` (os
> quatro gateados e o conjunto de largada exato) e em `tools/teste_construcao.gd` (a recusa com o
> motivo `exige a tecnologia` e o item aceito depois da tecnologia concluída). A suíte da partida
> passou a pesquisar a tecnologia mais barata a cada turno, como um jogador faria, porque sem
> pesquisa o cenário de 60 turnos não tem mais o que construir.
>
> No mesmo dia, ao ver a ficha da Cerâmica, o dono mandou tirar `monumento` da lista dela: a
> Cerâmica libera só `olaria` (`data/sim/tecnologias.json:35`). Ainda prometem edifício que já é
> construível no turno 1 o `agricultura` (celeiro e granja) e o `alvenaria` (muralha); os dois
> esperam decisão do dono entre esvaziar a lista ou travar os três edifícios.

## 3. Os 12 unidades

Mesmo formato compacto do arquivo, na ordem da proposta.

| id | era | classe | custo | força | movimento | alcance | linha |
|---|---|---|---|---|---|---|---|
| batedor | antiga | militar | 15 | 5 | 3 | 1 | `data/sim/unidades.json:10` |
| fundibulario | antiga | militar | 25 | 7 | 2 | 2 | `data/sim/unidades.json:11` |
| cavalaria_leve | classica | militar | 60 | 14 | 4 | 1 | `data/sim/unidades.json:12` |
| espadachim | classica | militar | 65 | 16 | 2 | 1 | `data/sim/unidades.json:13` |
| besteiro | medieval | militar | 80 | 18 | 2 | 2 | `data/sim/unidades.json:14` |
| piqueiro | medieval | militar | 75 | 15 | 2 | 1 | `data/sim/unidades.json:15` |
| galera | medieval | naval | 90 | 12 | 3 | 1 | `data/sim/unidades.json:16` |
| bombarda | renascentista | militar | 150 | 22 | 2 | 2 | `data/sim/unidades.json:17` |
| mosqueteiro | renascentista | militar | 130 | 20 | 2 | 1 | `data/sim/unidades.json:18` |
| caravela | renascentista | naval | 120 | 10 | 4 | 1 | `data/sim/unidades.json:19` |
| hussardo | industrial | militar | 200 | 28 | 4 | 1 | `data/sim/unidades.json:20` |
| artilharia | industrial | militar | 240 | 30 | 2 | 3 | `data/sim/unidades.json:21` |

## 4. Os quatro custos acertados no contrato

Os valores da proposta para batedor, caravela, observatório e artilharia ficavam fora da faixa
da era no contrato e o `validar.cmd` recusava os quatro. O ajuste é de contrato, não de design:
o valor novo é o mais próximo do original dentro da faixa, e o documento registra o antigo.

| item | antigo | novo | faixa da era | onde a faixa está |
|---|---|---|---|---|
| batedor | 10 | 15 | antiga 15 a 40 | `data/schema/v1.json:70` |
| caravela | 110 | 120 | renascentista 120 a 180 | `data/schema/v1.json:73` |
| observatorio | 250 | 240 | renascentista 180 a 240 | `data/schema/v1.json:44` |
| artilharia | 250 | 240 | industrial 180 a 240 | `data/schema/v1.json:74` |

Os quatro valores novos estão na proposta (`data/sim/propostas/conteudo-v1.json`, objetos de
`observatorio`, `batedor`, `caravela` e `artilharia`) e nos dados em uso nas linhas da seção 1 e
da seção 3. `tools/teste_conteudo.gd` confere os quatro valores nos dois lados.

## 5. O que ficou fora

Ficaram fora as 6 maravilhas e os 12 recursos da proposta. Não é escolha de gosto: o projeto
não tem arquivo de maravilhas nem de recursos em `data/sim/`, o contrato `data/schema/v1.json`
não define essas entidades, e nenhum script de jogo lê maravilha ou recurso (busca por
`maravilha` e `recurso` em `scripts/` e `scripts/sim/` não devolve arquivo). Integrá-los
exigiria contrato, arquivo e código novos, o que está fora desta rodada.

Maravilhas na proposta, com custo e tecnologia declarada: `grandes_piramides` 200 em alvenaria,
`jardins_suspensos` 250 em matemática, `farol_alexandria` 220 em navegação, `universidade_oxford`
400 em filosofia, `catedral_notre_dame` 450 em teologia, `maquina_antikythera` 350 em astronomia.

Recursos na proposta: bônus `trigo`, `pedra`, `peixe`; de luxo `veio_de_ouro`, `prata`, `gemas`,
`especiarias`, `marfim`; estratégicos `ferro`, `cavalos`, `carvao`, `petroleo`.

## 6. O que muda no jogo hoje

O jogo não usa `desbloqueia` para liberar produção: `_opcoes_producao_com`
(`scripts/sim/jogo.gd:235`) oferece todas as unidades e todos os edifícios construídos, e o
único portão por edifício é o bônus de defesa `BONUS_DEFESA` (`scripts/sim/jogo.gd:27`), com
muralha e quartel. Consequência prática: os 24 edifícios e as 20 unidades ficam disponíveis na
produção desde o começo, e a tecnologia nova em `desbloqueia` é dado e tela de tecnologia (o
painel lista o que cada nó destrava, ver `docs/estudio/15-painel-tecnologia.md`), sem bloquear
produção. Isso é o comportamento anterior, não uma regressão desta integração, e está provado
por `tools/teste_cidade.gd` e `tools/teste_sim.gd` verdes. A prova visual é
`capturas/cidade-conteudo.png`, capturada no turno 3 com `--shot --cidade`: a lista de produção
mostra batedor (custo 15), atirador de funda (25), granja (30) e celeiro (40) já no começo da partida,
e a lista rola dentro do próprio painel em vez de estourar a borda.

## 7. O defeito do rival que a integração expôs

Com mais unidades baratas disponíveis, o rival passou a atacar mais, e o teste de partida
apanhou um caso real: no turno 26 uma ordem `atacar` era recusada com motivo `alvo invalido`
(`scripts/sim/jogo.gd:554` e `scripts/sim/jogo.gd:558` devolvem esse motivo). A causa não era
o jogo: o plano do rival emitia dois ataques para o mesmo tile no mesmo turno. O jogo aplica as
ordens em sequência, o primeiro ataque matava o alvo e o segundo caía num tile vazio.

A correção ficou na IA, sem tocar em `scripts/sim/jogo.gd`: `_ataques` agora reserva o tile
atacado em `alvos_consumidos` (`scripts/sim/ia_rival.gd:145`) e grava o alvo depois de emitir
(`scripts/sim/ia_rival.gd:161`); `_escolher_alvo` recebe a reserva e pula candidato já consumido
(`scripts/sim/ia_rival.gd:166`, checagens em `scripts/sim/ia_rival.gd:173` e
`scripts/sim/ia_rival.gd:186`). É o mesmo padrão que `_uma_casa_por_movimento`
(`scripts/sim/ia_rival.gd:43-58`) já usava para destino de movimento, pelo mesmo motivo: ordem
recusada vira aviso na tela do jogador (`scripts/sim/jogo.gd:781-783`).

Provas do defeito e da correção:

- `tools/teste_ia.gd:479` (`_conferir_ataque_alvo_consumido`) reproduz o caso com dois militares
  do rival adjacentes ao mesmo inimigo e exige um único ataque, no alvo disputado, saindo do
  primeiro militar da visão; e prova que dois alvos distintos continuam recebendo um ataque cada.
  São 3 provas novas, e a suíte foi de 99 para 103 provas.
- `tools/teste_partida.gd:305-319` mantém a prova "nenhuma ordem do rival e recusada em 26
  turnos" exigindo zero recusas, sem afrouxar número nenhum. Antes da correção ela falhava com
  1 recusa; agora passa com 104 provas e zero falhas.
- A prova de pureza da IA continua valendo: `tools/teste_ia.gd` recusa `randi(`, `Time.`, `OS.`,
  `FileAccess`, `load(`, `execucao` e as demais palavras proibidas no código da IA, e a correção
  não usou nenhuma delas.

## 8. Regra 7 do validador da proposta, invertida

`tools/validar_proposta.gd` nasceu para conferir a proposta *antes* da integração, com uma regra
que exigia "nenhum id novo aparece em `desbloqueia`". Como a proposta está integrada, a regra foi
invertida para o estado real, em `_provar_integrada` (`tools/validar_proposta.gd:228`):

1. todo edifício novo aparece em exatamente um `desbloqueia`;
2. nenhum edifício novo aparece em mais de um;
3. cada edifício novo está no `desbloqueia` da tecnologia que ele declara em
   `requer_tecnologia`;
4. unidade sem `requer_tecnologia` não ganhou tecnologia inventada.

A prova de ids também foi invertida: `_provar_ids` (`tools/validar_proposta.gd:150`) agora exige
que todo id de edifício e unidade da proposta já esteja nos dados em uso
(`tools/validar_proposta.gd:166`), em vez de exigir que não estivesse. A suíte passou de 22 para
25 provas e termina com `PROPOSTA VALIDA OK`.

## 9. Provas desta rodada

Comandos rodados no diretório do projeto, nesta ordem, com o Godot 4.7.2 headless. Os logs ficam
em `build/final-*.log`.

| # | comando | log | resultado |
|---|---|---|---|
| 1 | `--script tools/teste_tecnologias.gd` | `build/final-01-tecnologias.log` | 60 provas, 0 falhas, exit 0 |
| 2 | `--script tools/teste_ia.gd` | `build/final-02-ia.log` | 103 provas, 0 falhas, exit 0 |
| 3 | `--script tools/teste_partida.gd` | `build/final-03-partida.log` | 104 provas, 0 falhas, exit 0 |
| 4 | `--script tools/teste_sim.gd` | `build/final-04-sim.log` | 120 provas, 0 falhas, exit 0 |
| 5 | `--script tools/teste_cidade.gd` | `build/final-05-cidade.log` | 94 provas, 0 falhas, exit 0 |
| 6 | `--script tools/teste_combate.gd` | `build/final-06-combate.log` | 63 provas, 0 falhas, exit 0 |
| 7 | `--script tools/teste_salvar.gd` | `build/final-07-salvar.log` | 68 provas, 0 falhas, exit 0 |
| 8 | `--script tools/teste_conteudo.gd` | `build/final-08-conteudo.log` | 22 provas, 0 falhas, exit 0 |
| 9 | `--script tools/validar_proposta.gd` | `build/final-09-proposta.log` | 25 provas, 0 falhas, exit 0 |
| 10 | `validar.cmd` | `build/final-10-validar.log` | ok, 1 aviso (lideres.json), exit 0 |
| 11 | `--autotest` | `build/final-11-autotest.log` | 87 provas de cena, 0 falhas, exit 0 |

Somam 659 provas de script mais 87 provas de cena, 746 no total, todas verdes. O `README.md`, o
`docs/estudio/07-testes.md` e o `docs/estudio/05-backlog.md` foram atualizados depois desta rodada
para os números novos: rival com 103 provas, oito suítes com 634, 659 de script e 746 no total.
