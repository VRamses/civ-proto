# Plano de teste

Duas camadas de teste, com papéis diferentes: a automática prova que a regra não quebrou, a manual descobre o que a regra não enxerga. A primeira roda a cada commit; a segunda roda uma vez por sprint, com gente de fora.

## Camada 1: regressão automática

Roda sem abrir janela, sai com código 1 quando algo falha, e é o que o agente confere antes de dizer que terminou.

### Contagem medida em 09/12/2026, com a legião do Blender na árvore

A tabela abaixo guarda a prosa de cada suíte desde a primeira rodada; as contagens de cada suíte
mudaram de novo em 10/12/2026 e a tabela já está com os números de hoje. Esta é a
contagem da bateria completa sobre o HEAD `92457a0`, medida em 09/12/2026 com a legião na árvore
e remedida sem mudança de número no `793a11e`, depois da limpeza dos travessões,
com a vitória por cultura ligada, o desconto por pré-requisito, o cancelar pesquisa, a IA rival
construindo melhoria, a inspeção da casa no ponteiro, a floresta de árvore de verdade, a consulta
de atualização na abertura, a placa do jogador no dossiê de diplomacia e a cadeia de mip da textura
das unidades provada: **33 suítes, 13.451 provas, 0 falhas**. O total sai da soma das
constantes `TOTAL_ESPERADO` de cada suíte e da soma das provas impressas na rodada de 09/12/2026: as
duas contas dão 13.451, e a bateria fecha com `suites com falha: 0`. A bateria de cena,
`--autotest`, deu **690 provas ok e 0 falhas**, contada à parte; o `validar.cmd` fechou com 0 aviso,
o `checar_mortos.py` não achou constante sem uso, o `checar_refs.py` não achou referência com número
de linha, o portão de fontes fechou `RESULTADO: ok` nos 37 `.glb`, o portão de travessões não achou
travessão em 295 arquivos de texto e o portão de constantes mediu 1207
constantes de arquivo em `.gd`. Depois desta medição o
teto de altura da serra subiu e o degrau de tom da parede da montanha entrou, e a mesma bateria passou
a medir 1208 constantes de arquivo, com a mesma contagem de suítes, de provas e de falhas.

### Contagem medida em 10/12/2026, com a placa da cidade e a casa de duas peças

Esta é a contagem que vale hoje, remedida depois de três mudanças de regra da rodada 74: a placa de
nome da cidade na camada de tela, a defesa da cidade condicionada a Muralha construída ou a unidade
militar estacionada, e a casa que aceita uma peça de combate e uma civil, nunca duas da mesma
família. O total fechou em **33 suítes, 13.467 provas, 0 falhas**, e a bateria de cena,
`--autotest`, em **706 provas ok e 0 falhas**. A soma das guardas literais das 32 suítes de número
fixo é 7.694, que mais os 5.773 da inspeção fecha os 13.467.

Cresceram cinco suítes: `teste_cidade` de 559 para 564 (a cidade só ataca com muralha ou guarnição,
e o quartel só soma defesa em cidade que já se defende), `teste_economia` de 78 para 81 (o mesmo
quartel pelo lado da conta de defesa), `teste_modelos` de 254 para 275 (as peças de brinquedo e a
faixa de time em 0,86), `teste_partida` de 182 para 184 (a guerra com cidade que se defende) e
`teste_sim` de 862 para 868 (a lei da casa: o civil entra na casa do militar, a peça da mesma
família é recusada com "casa ocupada" e a casa com peça de outro dono não é entrada nem sendo da
outra família). As outras 28 suítes têm a mesma contagem de 09/12/2026.

Os portões fecharam verdes nesta árvore: `checar_mortos.py` com 1.231 constantes de arquivo e 0 sem
uso, `checar_refs.py` com 83 arquivos e 0 referência com número de linha, `checar_fontes.py` com 42
`.glb`, 42 com fonte e 0 problema, `checar_travessoes.py` com 304 arquivos de texto e 0 achados,
`silhuetas.py --portao` com 14 peças, núcleo de 96 pixels na vista frontal e 209 a 52 graus e 0 falhas, e `validar.cmd` com 0 aviso.

| suíte | provas | suíte | provas | suíte | provas |
|---|---|---|---|---|---|
| teste_acessibilidade | 713 | teste_acoes | 207 | teste_cidade | 564 |
| teste_combate | 63 | teste_construcao | 131 | teste_conteudo | 55 |
| teste_diplomacia | 1.183 | teste_economia | 81 | teste_escolha | 330 |
| teste_eventos | 97 | teste_exclusivas | 146 | teste_fronteira | 60 |
| teste_ia | 155 | teste_melhoria | 112 | teste_modelos | 275 |
| teste_painel_cidade | 119 | teste_pesquisa | 192 | teste_partida | 184 |
| teste_salvar | 415 | teste_sim | 868 | teste_som | 35 |
| teste_tecnologias | 96 | teste_territorio | 76 | teste_textura | 109 |
| teste_titulo | 263 | teste_tutorial | 113 | teste_visao | 150 |
| teste_vitoria | 356 | teste_config | 112 | teste_retrato | 165 |
| teste_inspecao | 5.773 | teste_arvores | 92 | teste_atualizacoes | 177 |

Quatro suítes cresceram em 08/12/2026, com os ganchos que faltavam: `teste_retrato` de 150 para
165 (o retrato por semente, a caixa do adorno nos quatro tamanhos e o penacho das silhuetas
altas), `teste_pesquisa` de 148 para 154 naquele gancho (o aviso de fim de era, que só sai
quando a última tecnologia da era conclui e sai uma vez só), `teste_eventos` de 95 para 97
(o tipo `"era"` entrando na lista do império, então a era do outro povo não vira notícia na
tela do dono) e
`teste_modelos` de 85 para 199 (as três peças compridas passam a chegar de lado na tela, com
largura sobre profundidade mínima por peça, e as duas peças aéreas novas, com mapeamento das três
unidades aéreas, teto de altura, piso de largura e leitura de lado, o blindado, com arquétipo
próprio, altura de veículo e leitura de lado, o elefante de guerra, com arquétipo próprio, altura
de montaria e mais comprido que o cavalo, e o carro de guerra, com arquétipo próprio, entre o cerco
e o soldado em altura e mais comprido que o cavalo, e o mecha, com arquétipo próprio, mais alto que
o soldado e mais alto do que largo, e o canhão em arquétipo próprio, mais largo que o cerco, e o
o veleiro em arquétipo próprio, mais alto e mais estreito que a galera, e o mosquete em arquétipo
próprio, mais fundo do que largo e mais fundo que o guerreiro, e o cavalo leve, com arquétipo
próprio, mais alto que o soldado a pé e mais estreito e mais comprido em relação à própria largura
que o cavaleiro, a galera em arquétipo próprio, mais baixa e mais larga que o veleiro, e as dezesseis
últimas do voo das peças aéreas: nove do deslocamento de 0,20 na vista, sete do disco de sombra que
vai no tampo e as seis do drone de combate, com peça própria, asa reta de 0,44 e hélice impulsora).

No HEAD `ee29c93`, três suítes cresceram mais: `teste_ia` de 122 para 155 (o rival construindo
melhoria de terreno), `teste_melhoria` de 101 para 112 (a virada de turno do rival erguendo a
obra e o rendimento colhido) e `teste_modelos` de 199 para 220 (as três peças de melhoria
novas). São 65 provas a mais, que levam a bateria de 7.266 para 7.331, medido em 08/12/2026. O
desconto por pré-requisito e o cancelar pesquisa também entraram em `teste_pesquisa`, que fechou
o HEAD `ee29c93` com 192 provas.

Na madrugada de 08/12/2026, as quatro peças de infantaria da seção 24 de `60-modelos-3d.md`
levaram `teste_modelos` de 220 para 239: as quatro saem do guerreiro, a legião era o único
empréstimo que sobrava e as cinco peças de infantaria antiga se separam por pelo menos 3% numa
dimensão. O mesmo ganho aparece no `--autotest`, que cobrava dezoito arquétipos de unidade e agora
cobra vinte e dois, e a bateria inteira foi de 13.377 para 13.396 provas, sem falha.

Na madrugada de 09/12/2026 a legião fechou a conta da seção 26 de `60-modelos-3d.md`:
`teste_modelos` foi de 239 para 243, o `--autotest` passou a cobrar vinte e três arquétipos de
unidade e a bateria foi de 13.396 para 13.401 provas, sem falha. A legião entrou em `DE_UNIDADE` e
rendeu quatro provas de envelope, uma por medida; a prova de arquétipo dela trocou de lado em vez
de somar, e agora cobra `legiao` em vez de `guerreiro`.

Ainda na madrugada de 09/12/2026 a legião foi refeita no Blender, com 776 triângulos e cor própria,
e o dono subiu o teto por unidade de 160 para 800. `teste_modelos` foi de 243 para 246 provas: duas
cobram a cor autoral da peça e uma cobra que a faixa na cor do dono chegue mais perto do alto do que
do pé. A bateria foi de 13.401 para 13.404 provas, sem falha, o `--autotest` fechou em 682 provas ok
e o portão de constantes mediu 1203 constantes de arquivo. A mesma rodada mudou a régua de uma prova
de cena, contada logo abaixo.

Na manhã de 09/12/2026 as unidades ganharam material com textura compartilhada, autorizado pelo dono
na mesma decisão do teto. `teste_modelos` foi de 246 para 250 provas, com quatro de textura, e a
bateria foi para 13.410 provas sem falha. O `--autotest` repetiu 690 provas ok, o portão de
constantes mediu 1207 e o `validar.cmd` fechou sem aviso. A textura é gerada em memória, não é
arquivo: nada entra em `assets/` e a importação não muda.

As três suítes novas cobrem o que entrou na madrugada de 08/12/2026. `teste_inspecao` prova a
classificação de cada casa e o cartão do ponteiro: 816 casas de uma grade 34 por 24, sete provas
por casa mais 61 fixas, dá 5.773. `teste_arvores` prova a floresta de árvore de verdade: três
peças do `forma` de 130 a 208 triângulos, nove a dezesseis árvores por casa de floresta, altura
final entre 0,15 e 0,70 e tinta de tronco e copa, em 92 provas. `teste_atualizacoes` prova a consulta
de versão na abertura: os cinco estados, o manifesto JSON, o endereço padrão e o tempo limite de
5 s, em 177 provas. Os três ganchos também entram na contagem do autoteste, que fechou em 682
provas ok.

O disco de sombra rendeu oito provas a mais na manhã de 08/12/2026: as do deslocamento no sentido
do sol, a do contorno de 24 lados que perde menos de 1% da área da elipse e a do material com alfa
entre 0,12 e 0,40.

A quinta suíte a crescer no mesmo dia foi `teste_escolha`, de 294 para 330, quando o retrato por
semente ganhou consumidor: a tela de partida nova passou a mostrar o líder que a semente sorteia
antes de o jogador escolher a nação. As 36 provas novas conferem que a regra do sorteio é uma só
(a tela chama `Jogo.povo_do_sorteio` e a prova compara com uma partida de verdade da mesma
semente), que o cartão não escolhe nação nem líder e fica fora de `_botoes_lider` e do Tab, a
geometria dele na coluna do líder, o nome, o título e o eixo cabendo nos 180 px do rótulo, a nota
do sorteio cabendo acima da chave da regra, a troca de semente trocando o cartão, e a reserva com
catálogo sintético sem líder, onde a face sai de `Retrato.por_semente` e bate campo a campo com a
função.

Toda suíte carrega `TOTAL_ESPERADO`: se a contagem de provas mudar, ela falha mesmo com todas as
provas verdes, o que impede uma prova de sumir sem ninguém notar.

| Comando | O que prova | Estado em 07/12/2026 |
|---|---|---|
| `Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 30` | toda cena e todo script carregam sem erro de compilação | passa |
| `... --headless --path . --script tools/teste_sim.gd` | 862 provas da simulação, entre elas as da névoa (visão em jogo, filtro de casa fora do mapa, ataque só em alvo visível e peça nova como origem de visão) e as da pesquisa escolhida, da rota em vários turnos, da renomeação de cidade e do bloqueio de produção, mais as da fase 18: a unidade sem movimento que agenda a rota em vez de ser recusada, a caminhada agendada que chega ao destino, o destino impossível recusado, o `parar` que cancela a rota, a prévia que concorda com o comando e não come a rota agendada, o domínio naval do trirreme (só anda em água e só aceita casa de água na prévia), a rota revalidada a cada turno com o motivo da parada, a cidade que entra na rota e o impasse que se resolve na troca do turno, termina com `provas: 862 \| falhas: 0` e `TESTE DA SIMULAÇÃO OK` | passa |
| `... --headless --path . --script tools/teste_combate.gd` | 63 provas das fórmulas de combate, termina com `TESTE DO COMBATE OK` | passa |
| `... --headless --path . --script tools/teste_acoes.gd` | 171 provas das ações por unidade: a fileira que cada tipo desenha (Atacar, Fundar, Fortificar, Explorar, Dormir, Desbandar) contra a fileira antiga de três botões como contraprova, e a ordem de cada uma chegando à simulação: fortificar valendo 1,5x no combate e caindo ao sair da casa, dormir acordando com inimigo a duas casas, explorar revelando o escuro e desbandar tirando a peça do mapa, nenhuma delas aceitando unidade de outro jogador, termina com `TESTE DAS ACOES OK` | passa |
| `... --headless --path . --script tools/teste_ia.gd` | 193 provas da IA do rival, incluindo a que prova que obra da corrida de vitória ganha do crescimento quando falta obra e que a ameaça continua na frente dela, e a que prova que colono com guerreiro na casa vizinha ainda funda e que guerreiro do outro lado adia a fundação, incluindo a que exige que o rival nunca ataque duas vezes o mesmo alvo no mesmo turno, e a que exige que o navio não receba ordem de marcha por terra enquanto a peça de terra continua marchando, mais a de equivalência da partida inteira contra a tabela da árvore antiga que vive em `build/assinaturas_base.txt`: 60 turnos por partida em três sementes e nos três tamanhos de mapa, com a linha `equivalencia: assinatura conferida em 540 turnos de 540 da tabela, 0 divergentes`. A prova exige comparação maior que zero quando a tabela existe, para uma tabela de chave errada não passar como comparação perfeita, e avisa no log quando a tabela não está lá. Termina com `TESTE DA IA RIVAL OK` | passa |
| `... --headless --path . --script tools/teste_partida.gd` | 182 provas de partida inteira, termina com `TESTE DA PARTIDA OK` | passa |
| `... --headless --path . --script tools/teste_salvar.gd` | 355 provas de salvar e carregar: ida e volta do retrato com território e com a memória da névoa, versão 4 com a pesquisa em andamento e o bloqueio de produção, a regra da vitória por obras e a corrida pedida ida e volta pelo arquivo com as chaves `vitoria_construcao` e `obras_da_vitoria`, arquivo sem as duas voltando no modo de tecnologias, a rota agendada e o motivo da parada ida e volta pelo arquivo com a chave `motivo_parada`, arquivo v3 sem rota voltando com toda unidade parada e recusa de rota de formato torto, migração das versões 1, 2 e 3, `explorado` como lista de objetos, recusa de arquivo inválido e de versão acima da atual, termina com `TESTE DO SALVAR OK` | passa |
| `... --headless --path . --script tools/teste_territorio.gd` | 76 provas do módulo puro de território: casas por raio, ordem determinística, melhores casas, curvas de custo e ausência de estado, termina com `TESTE DO TERRITORIO OK` | passa |
| `... --headless --path . --script tools/teste_fronteira.gd` | 60 provas da fronteira pura: aresta entre donos diferentes, uma aresta por par, ordem estável sem repetida, cor por dono e propriedade do dicionário de posse | passa |
| `... --headless --path . --script tools/teste_visao.gd` | 150 provas do módulo puro de visão: distância axial, alcance por raio, bônus e teto do raio, união das origens, memória que só cresce e lista ordenada, termina com `TESTE DA VISAO OK` | passa |
| `... --headless --path . --script tools/teste_cidade.gd` | 279 provas da cidade: cancelar a fila, recusa em cidade do rival e em fila vazia, motivo de cidade travada, rendimento dos edifícios e bônus de muralha e quartel na defesa, casas trabalhadas crescendo com população, compra de casa e piso de 1 por moeda, o teto de unidade por cidade travando a cidade com o motivo escrito e destravando quando a alavanca desliga, a soma do teto por populacao, a renomeação com limite e recusa, o nome único por dono (maiúscula diferente conta como repetido, emoji e caractere fora da lista são recusados com a regra escrita e o espaço repetido é normalizado), o guerreiro e o trabalhador que não fundam cidade com a recusa não mexendo no mapa, a disponibilidade com motivo para cada item da produção e o navio que só sai em cidade com costa, termina com `TESTE DA CIDADE OK` | passa |
| `... --headless --path . --script tools/teste_painel_cidade.gd` | 85 provas de que a lista de produção do painel da cidade agrupa por tipo: unidades primeiro, edifícios depois, cada bloco com seu cabeçalho, nenhuma linha de um bloco no meio do outro, a ordem de dentro do bloco igual à que a simulação mandou e a lista recebida intocada, porque quem lê a mesma lista é a IA, mais as do cabeçalho como título (a medida `TEXTO_CORPO` da escala, a comparação contra o nome do item, as margens 14/7/2, o contraste e a legenda do topo fora do `FRACO`), as da lombada e da sombra, que percorrem a árvore inteira do HUD e exigem exatamente três lombadas nas três cores de família, sombra dura de 1 px deslocada 3 px em todo cartão com lombada e nenhuma lombada no cartão do tutorial e no painel da cidade, mais as 23 do Cancelar em dois cliques: o botão em repouso com 84 px, o primeiro clique armando sem cancelar nada e escrevendo `Cancela 12 de 20`, a cor trocada para vermelho, o Renomear escondido para o botão armado caber, a largura armada terminando antes do Fechar, a dica armada cabendo na caixa e terminando na margem interna, o segundo clique cancelando uma vez só, o `Cancela a fila` sem acumulado e o redesenho desarmando | passa |
| `... --headless --path . --script tools/teste_pesquisa.gd` | 7 provas de que o nó da árvore de pesquisa escreve custo e tempo: `Custo 22 · 5 turnos` com 5 de ciência por turno, o singular em `Custo 3 · 1 turno`, o mesmo nó encurtando para 2 turnos com 11 de ciência, o custo sozinho quando não há rendimento conhecido e quando a tecnologia já está concluída, e o rótulo mais largo do catálogo (`Custo 645 · 215 turnos`, 139 px) cabendo nos 172 px da coluna da tela real | passa |
| `... --headless --path . --script tools/teste_diplomacia.gd` | 1123 provas da diplomacia: as cinco faixas de opinião, o traço de cada eixo, o decaimento de meia-vida e o teto de dano em -40, memória cheia e ato repetido no mesmo turno, aceitação e recusa de tratado, tributo, promessa, denúncia e guerra com o motivo escrito, custo em ouro, trava de 20 turnos por quebra, promessa cumprida e quebrada, segredo revelado e sobrevivência da relação ao salvar e carregar, termina com `TESTE DA DIPLOMACIA OK` | passa |
| `... --headless --path . --script tools/teste_eventos.gd` | 97 provas do filtro de notificação: cada caso positivo é um evento de verdade tirado de `jogo.eventos` depois de o jogo rodar (guerra entre outros dois, paz, capital tomada, jogador eliminado e o que é do próprio império), com a contraprova ao lado de cada família, o tipo `"era"` na lista do império (a era fechada pelo jogador passa, a do outro povo não), e o crescimento de cidade alheia e o clique fora da área ficando de fora | passa, 08/12/2026 |
| `... --path . --autotest` | 682 provas de cena, entre elas as do som (o clique que toca, o interruptor do cartão que cala o barramento Master e o rótulo que escreve o estado, o volume em decibéis e o canal de jogo calado sem calar o da interface), as da tela de Configurações (os dez ajustes de som, tela e gráficos listados, o valor mudando pelo botão de mais e de menos, o texto do estado escrito de volta, a escolha que fica gravada e a tela que devolve o menu ao fechar), as da fita de fichas do turno (a placa de cada povo conhecido, o texto do que ele fez no turno, a sua ficha marcada como a vez de agora, o teto de três cartões com a contagem e a faixa que começa depois da dica), onze de textura do terreno (a captura passou a esconder a vegetação, a peça e a cidade antes de comparar as duas imagens e devolve o cenário à tela depois), raio de clique sobre as 275 casas visíveis, clique direito movendo pela função do mouse, teclas N e B pelo `_unhandled_input`, clique na cidade do jogador (achada pelo dono, não pelo índice da lista) abrindo, fechando e reabrindo o painel, escolha de produção entrando na fila, o primeiro clique do Cancelar armando sem tocar na fila e escrevendo o que se perde, o segundo clique limpando fila e progresso, aviso visível fora da área do painel, C sem cidade em foco avisando, o botão do turno armando com unidade sem ordem, escrevendo quantas esperam e virando só no segundo clique, e virando num clique só quando não há unidade com movimento, a marca de cidade ociosa nascendo na cidade do jogador sem fila com o lado medido na tela, flutuando acima do telhado, sumindo quando a fila recebe item e nunca nascendo na cidade do rival, a coluna das adversárias limpa antes da contagem de clique (o sorteio da semente já desmarcava a linha clicada), a lista de salvamentos abrindo por cima da partida com a linha que avisa que abrir um arquivo troca a partida em andamento, a mesma linha sem o aviso fora da partida, a coluna da civilização escrevendo o nome do povo em vez do id do arquivo e o id fora do catálogo caindo nele mesmo, a volta ao menu ao fechar a lista, o dano escrito ao lado da força no cartão da unidade a queda desse dano com a vida baixa e a prova do arrasto esperando o arrasto começar de fato em vez de cravar um quadro, guarnição do rival fora da seleção, R recomeçando só no segundo toque, dezenove provas de caminho de entrada que antes calava (clique e tecla durante a animação, clique fora do mapa, unidade morta, partida encerrada respondendo N, B, C, F5 e F9), motivo no botão Fundar apagado, a tela de tecnologia na tecla T com 30 nós, o nó escrevendo custo e tempo com a ciência do turno, o que cada nó destrava, o clique que escolhe a pesquisa pela simulação, a confirmação antes de zerar o acumulado, o rodapé que devolve a escolha à simulação, painel da casa na tecla I com rendimento, dono e compra pelo botão, malha da fronteira com seis vértices por aresta, reconstrução só quando a posse muda e sumiço quando não há território, o tutorial nascendo no passo 1 e avançando a cada ação até o cartão de vitória, F1 escondendo e mostrando o cartão, o painel de fim por cultura com motivo e Legado dos dois lados, o motivo chamando o jogador de Você e não de Jogador, o menu abrindo no início e barrando o clique no mapa, Esc e Enter fechando, F10 reabrindo e a nova partida recomeçando o tutorial, e a tela de diplomacia na tecla D com nome e título do líder, opinião em número e faixa, motivos com turno, proposta de promessa, tratado assinado pelo clique com o ouro cobrado, denúncia liberada, tributo entrando na memória, recusa sem ouro com o motivo escrito, clique com o turno em andamento e com a partida encerrada só avisando, o foco do teclado começando na primeira ação liberada, e a economia na tela com a faixa de felicidade escrita na cidade, a produção efetiva ao lado da base, o ouro líquido na barra, o aviso de manutenção que não cabe e as duas linhas da fila sem se sobrepor, e as provas da névoa pintada no terreno: nenhum nó de névoa na cena, a imagem de estado no tamanho do mapa com o byte do estado e o do tom por casa, a `ImageTexture` e as nove uniformes no material do terreno, as três tintas iguais às de `nevoa3d.gd`, a classificação da borda valendo 1,0 na aresta e o miolo em 0,985, o anel 2,6 vezes o corpo, contagem de tinta por estado, a imagem dizendo o mesmo que a regra da visão casa a casa, o clique direito a cinco casas de distância com a névoa já aberta na casa da unidade e nas seis vizinhas no mesmo quadro (a prova falha se a pintura depender da sincronização do turno seguinte), reconstrução só quando a visão muda, peça do rival escondida fora de visão, cenário só em casa explorada, o interruptor que desliga a névoa e zera `nevoa_ligada`, o interruptor que reacende cobrindo o mapa e voltando a mandar o shader pintar, a fronteira só em casa explorada, I e clique em casa coberta sem abrir painel, a dica da barra do topo medida com a legenda aberta, único estado em que ela aparece, contra o fundo da barra e, fechada de novo, contra o resumo do rival, a tecla G ligando e desligando a grade de leitura, a linha da rota em vários turnos, a linha da rota agendada com a ponta no destino e a divisão entre o trecho do turno e o resto, as quatro provas da prévia com rota agendada (há outra casa alcançável, a linha continua visível com o ponteiro em outra casa, a ponta da prévia não é o destino da rota e no destino a linha volta a ser a rota), cinco provas da vegetação (mínimo de três árvores por casa de mata, teto de árvores por casa, casa cheia com seis ou mais árvores, árvore e pedra entregues e a contagem de triângulos da vegetação), o arrasto do mapa, a cidade renomeada e a produção bloqueada com motivo; termina com `AUTOTEST OK` e código de saída 0 | passa |
| `... --path . --bench --resolution 1600x900` | cinco segundos de cena parada com a fronteira e a névoa desenhadas, um número de quadro por segundo por segundo | 165 fps com vsync, sem queda; o bench de textura dá 134 fps sem névoa e 134 com névoa, sem queda nenhuma, porque a névoa é pintada no mesmo fragmento que já existia |
| `... --headless --path . --script tools/teste_vitoria.gd` | 255 provas da vitória: dominação, ciência e cultura fechando e não fechando, a ciência por obras da corrida em vez de contagem de tecnologias (chave ligada e desligada, corrida padrão e pedida, contagem por id único, nome de tela no motivo, as 48 tecnologias não vencendo no modo de obras, o progresso por obra e a simulação fechando de verdade por obra), prioridade quando duas fecham juntas, desempate por menor id, Legado com os seis pesos, progresso por condição, estado malformado, a vitória por Legado no limite de turnos, o placar de cultura separado do saldo e as provas de integração com a simulação de verdade, a meta de ciencia vindo no retrato da partida e o fim imediato por Legado quando nenhum dos dois lados fica com cidade nem com colono, termina com `TESTE DA VITORIA OK` | passa |
| `... --headless --path . --script tools/teste_tutorial.gd` | 113 provas do tutorial: os cinco passos em ordem, evento fora de ordem não avança, evento repetido depois do fim, `progresso` em cada passo, estado malformado e ausência de estado global, termina com `TESTE DO TUTORIAL OK` | passa |
| `... --headless --path . --script tools/teste_conteudo.gd` | 52 provas do conteúdo integrado: os 12 edifícios e as 12 unidades novos existem nos dados em uso, cada um é citado no `desbloqueia` da tecnologia que declara e nenhum id se repete, todo edifício traz defesa e manutenção com os valores que a fase 11 fixou e toda unidade traz manutenção, o contrato v2 marca os três campos como obrigatórios e o v1 continua sem eles, o contrato declara `requer_edificios` como lista opcional de id de edifício e `peca_unica` como lógico opcional com teto de custo próprio, todo `requer_edificios` aponta para outro edifício do catálogo sem auto-referência, e só a nave é peça única, o edifício antigo nasce liberado e o de era continua pedindo a tecnologia, e só o navio pede costa, termina com `CONTEUDO OK` | passa, 07/12/2026 |
| `... --headless --path . --script tools/teste_acessibilidade.gd` | 651 provas de acessibilidade: contraste de cada par da paleta e de cada rótulo visível sobre o fundo real, inclusive sobre o pior caso de mapa claro, fonte mínima de 12 px em rótulo e botão, alvo mínimo de 32 px de altura em todo botão e de 40 px nos botões do menu, limites da tela de 1600 por 900, foco inicial em Continuar, setas andando para o vizinho certo com e sem jogo salvo, botão desabilitado fora da roda do teclado, estilo de foco diferente do normal, versão e build no rodapé do menu, barra de cultura mostrando o placar acumulado contra a meta e caindo no saldo quando a partida é antiga, nenhum rótulo cortado sem reticências e todo rótulo sem corte cabendo na largura que tem, `F10`, `T`, `I`, `C`, `Esc` e `N` alcançando o que o mouse alcança, a dica da barra do topo com os 12 atalhos medidos, cada promessa casando com a tecla do `main.gd` e a tecla de botão escrita no rótulo do controle, o aviso repetido que não empilha dois cartões iguais, mostra a contagem `(2x)` e `(4x)` e mantém o motivo escrito, a tela de diplomacia entrando na varredura de contraste, tamanho e alvo com os seis botões e o motivo escrito ao lado, termina com `ACESSIBILIDADE OK` | passa |
| `... --headless --path . --script tools/teste_textura.gd` | textura: material, UV2 por bioma e a textura procedural do terreno no quadro, a serra com dois ou três cumes por casa de montanha e o pé de cada cume dentro da casa, o relevo que a névoa lê, as quatro faixas de profundidade do mar com degrau de aresta clara e faixa de rocha, a vegetação em três silhuetas com árvore só em floresta, pedra só em colina e montanha, assentamento no tampo da casa e custo em triângulo, e as provas da tinta da névoa: a imagem de estado no tamanho do mapa em `FORMAT_RG8`, com o canal G de tom, nenhum nó de névoa na cena, `nevoa_estado` como `ImageTexture` e `nevoa_tamanho` batendo com a grade, as nove uniformes presentes, nenhuma cor viajando com `source_color`, o `filter_nearest` e o `repeat_disable` declarados no shader, a métrica da borda valendo 1,0 na aresta e 0,985 no miolo, o anel sendo o corpo vezes `FATOR_DO_ANEL` e a tinta mais clara, o tom por casa determinístico, `desligar` zerando `nevoa_ligada`, a tabela de `cor_do_estado`, os bytes da imagem contra `estado_da_casa`, a contagem por tinta fechando com as listas de visão e de exploração e `atualizar` idempotente, mais o `UV` de todo vértice arredondando para uma casa existente a menos de `R` do centro dela, 109 provas | passa |
| `... --headless --path . --script tools/validar_proposta.gd` | 25 provas da proposta de conteúdo contra o contrato e contra os dados em uso, termina com `PROPOSTA VALIDA OK` | passa |
| `... --headless --path . --script tools/teste_economia.gd` | 78 provas da economia que cobra: isenção das duas primeiras unidades por cidade, manutenção de edifício e de unidade pelo dono, saldo e dívida, ouro que não fica negativo, produção pela metade e cura travada na dívida, felicidade em três faixas, multiplicador e a defesa lida do dado, termina com `TESTE DA ECONOMIA OK` | passa |
| `... --headless --path . --script tools/teste_tecnologias.gd` | 94 provas da árvore de tecnologia: carga das 30, eras, requisitos, disponibilidade, caminho até um nó, custo, o que cada nó destrava (entre eles a matemática liberando a nave e a cartografia não liberando nada), a escolha da pesquisa pelo jogador e o acumulado que só anda com pesquisa escolhida | passa, 07/12/2026 |
| `... --headless --path . --script tools/teste_construcao.gd` | 128 provas da cidade desenhada: arquétipos, malhas, teto de triângulo da cidade cheia, prédios por população, cidade vazia, estabilidade, montagem, material único, praça e lugares dentro do tampo, a fileira de prédios bloqueados, as sete de 05/12/2026 que provam que as seis peças vêm do `.glb` do Blender (nenhuma cai na malha em código e o número de triângulos da cena é o do arquivo) e que o arranjo não tem prédio atravessando outro nem prédio fora da praça, as treze de 07/12/2026 que provam a escada da nave e as três que provam a peça única: tecnologia exigida, `requer_edificios` com Biblioteca e Academia, bloqueio escrito "exige Biblioteca e Academia", produção recusada sem mexer na fila, meio caminho trocando o motivo para "exige Academia", e a base erguida em outra cidade liberando a nave, porque o requisito é do império; a marca `peca_unica` no dado, a segunda nave recusada com "já construído" e a biblioteca da outra cidade seguindo livre | passa, 07/12/2026 |
| `... --headless --path . --script tools/teste_titulo.gd` | 263 provas da tela de título e do menu da HUD, que é a pausa do jogo, mais o caminho de volta da tela de partida nova nas suas duas origens (o título devolve a abertura e o painel de fim devolve o menu, sem mexer no turno): geometria da coluna de itens (384 por 46,8 px, passo 59,4, cinco botões, sobra igual em cima e embaixo), a marca de 96 por 96 no alto e a ausência de qualquer nome escrito, a transição de 240 ms medida quadro a quadro com a partida montada debaixo da cortina, e o menu da HUD com os seis itens, aberto e fechado pelo Esc | passa |
| `... --headless --path . --script tools/teste_escolha.gd` | 344 provas da tela de partida nova, a primeira suíte que instancia `scripts/ui/escolha_de_partida.gd`: catálogo de 8 nações com 2 líderes cada (16 ids), o nome de cada nação escrito na coluna das adversárias e medido contra a largura do rótulo, a caixa `[ ]`/`[x]` de cada linha, a linha do próprio jogador desabilitada com `eu`, os cartões de líder preenchendo nome, título e eixo com o marcador mudando de cartão, o epíteto separado do nome no cartão alto de 124 px, a nota das adversárias cabendo acima do divisor de 646 px tanto em zero marcada quanto no teto, as 24 provas de encaixe do cartão de 760 px (as nove linhas de nação, o bloco de dificuldade, o divisor, os botões do rodapé e a dica sem sobreposição, e a altura do cartão cabendo na altura lógica mínima de 780 px da escala), o teto do mapa (5 no normal, 3 no pequeno, linhas sobrando desabilitadas e lista cortada), o resumo cabendo na linha nas 8 nações, o resumo e todos os rótulos visíveis sem a palavra interna "rival", o botão da vitória por obras nascendo ligado com a nota tirada das constantes, o clique desligando e voltando, a tela reabrindo ligada, o pedido do sinal `comecar` mais o `voltar` no Esc, e as 36 do cartão do sorteio: a nação que a regra do motor sorteia igual à que a partida da mesma semente começa, o líder do cartão igual ao da partida, o cartão fora de `_botoes_lider` e do Tab, a geometria dele na coluna do líder terminando acima da chave da regra, nome, título e eixo cabendo nos 180 px do rótulo, a nota do sorteio cabendo em duas linhas, a semente nova trocando o cartão, e a reserva sem líder no catálogo com a face tirada de `Retrato.por_semente` e conferida campo a campo | passa |
| `... --headless --path . --script tools/teste_modelos.gd` | 254 provas das peças 3D: catálogo dos 26 ids em 23 arquétipos, com a base coberta por 20, carga de todo `.glb` de unidade, cor por normal da face, cache e material único, faixa na cor do dono, peça ausente avisando sem derrubar a cena, cenário em árvore e rocha, envelope de altura e largura, o voo das três peças aéreas (0,20 de deslocamento na vista, sem mexer na malha) e o disco de sombra no tampo (seis triângulos planos, alfa 0,26), a leitura de lado das nove peças compridas (largura sobre profundidade mínima por peça), as peças aéreas com mapeamento das unidades aéreas, teto de altura e piso de largura contra o soldado, o blindado em arquétipo próprio, baixo e comprido como veículo, o elefante de guerra em arquétipo próprio, mais alto que o soldado e mais comprido que o cavalo, e o carro de guerra em arquétipo próprio, entre o cerco e o soldado em altura, mais comprido que o cavalo e com duas rodas de perfil, e o mecha em arquétipo próprio, mais alto que o
soldado e mais alto do que largo, o canhão em arquétipo próprio, mais largo que o cerco e mais
alto que o blindado, o veleiro em arquétipo próprio, mais alto e mais estreito que a galera, e o
mosquete em arquétipo próprio, mais fundo do que largo e mais fundo que o guerreiro, e o cavalo
leve em arquétipo próprio, mais alto que o soldado a pé, mais estreito que o cavaleiro e mais
comprido em relação à própria largura, e a galera em arquétipo próprio, mais baixa e com a boca mais
larga que o veleiro, que substituiu o barco no catálogo, e o drone de combate em arquétipo próprio, com asa reta de 0,44 e hélice impulsora no lugar da asa do jato, e as cinco peças de infantaria novas em arquétipo próprio, com caixa que se separa do guerreiro e das outras quatro em pelo menos 3%, e a legião com peça própria em arquétipo próprio, termina com `TESTE DAS PEÇAS OK` | passa |
| `... --headless --path . --script tools/teste_exclusivas.gd` | 146 provas das unidades exclusivas por nação: o id com forma no modelo, a base saindo da produção de quem tem a exclusiva e continuando na dos outros povos, a exclusiva mais forte em um eixo só e mais cara, a ficha do dado fechando, o povo do jogador voltando do arquivo salvo e nenhum id colidindo com o catálogo comum | passa |
| `.\validar.cmd` | o conteúdo de `data/sim/` obedece ao contrato `v2.json`, inclusive os campos de defesa, de manutenção, o `requer_edificios` e o `peca_unica`: 48 tecnologias, 34 edifícios, 26 unidades, 16 líderes e 8 povos conferidos | passa, 0 aviso, 07/12/2026 |
| `... --headless --path . --script tools/teste_som.gd` | 35 provas do som gerado em código (decisão 002): o contrato das nove receitas, o PCM 16 bits mono a 22.050 Hz com ataque e saída, o pico normalizado e finito, duração positiva em todas, a chamada de uma receita inexistente recusada sem derrubar nada, o nó com as quatro vozes e o cache do pré-aquecimento, o pedido fora da árvore respondendo `false` em vez de erro de áudio, o mudo calando o pedido, e a varredura que falha se aparecer `.wav`, `.ogg`, `.mp3` ou `.flac` em qualquer pasta de `res://`, termina com `TESTE DO SOM OK` | passa, 05/12/2026 |

Somadas, as 33 suítes headless rodam em sequência e cada uma imprime a própria contagem.
A medição de 07/12/2026, 23h27, deu **7.011 provas em 30 suítes, 0 falhas**; a de
08/12/2026, antes da medição das 11h52, fechou em 7.132 com as duas peças aéreas, o blindado, o
elefante de guerra, o carro de guerra, o mecha, o canhão, o veleiro, o mosquete, o cavalo leve, a
galera e o voo das duas aéreas,
que levou a soma de 7.116 para 7.132, o drone de combate levou a soma para 7.138, três
provas do cartão do dossiê a levaram para 7.141 e o disco de sombra do voo para 7.149, e a segunda
rodada do disco, com a borda dissolvida, para 7.151. A medição
anterior, de 05/12/2026, tinha dado 5.718 provas em 29 suítes; o que cresceu desde então foi
o gancho do desconto (pesquisa de 7 para 148), a vitória por cultura (255 para 349), as peças 3D
(65 para 85), as melhorias de terreno (suíte nova, 101), as ações por unidade (171 para 207) e o
painel da cidade (85 para 119). O
total não fica escrito como verdade eterna, porque número somado à mão envelhece a cada suíte nova: a
soma sai das linhas `provas:` da saída do `rodar_testes.cmd`. Com as **25 provas** do validador da
proposta e o autoteste de cena, que dá mais **682 provas** no HEAD `1b15b9c`, medido em
08/12/2026, do caminho de entrada, do painel da cidade, da tela de tecnologia, do painel da casa,
da fronteira 3D, da névoa pintada no
shader do terreno, do tutorial, do painel de fim, da tela de diplomacia, do menu, da economia na
tela, da textura do terreno, das peças 3D no mapa, da vegetação, da barra do topo, da tecla da grade
e da linha da rota e do arrasto com o botão do meio, e da cobertura do ponteiro, do disco de seleção
e do disco de alvo em casa que não pode mostrar. O total de script com cena é a soma dessas três
parcelas, e não um número escrito à mão aqui.
A bateria de 05/12/2026, em `rodar_testes.cmd`, fechou com uma linha `provas:` por suíte, a linha
`suites com falha: 0` no fim e nenhum `SCRIPT ERROR`; o total de provas é a soma dessas linhas, que
o próprio script não imprime.

A bateria de 07/12/2026, depois das três eras novas, fechou igual: 29 suítes, `suites com falha: 0`,
e **6.569 provas** somadas das linhas `provas:` (a maior é diplomacia, 1.183; a menor é som, 35). A
suíte de pesquisa foi de 100 para 121 provas por causa da janela de rolagem horizontal do grafo de
oito eras, e `validar.cmd` devolveu `RESULTADO: ok, 0 aviso(s)` com 48 tecnologias, 34 edifícios, 26
unidades, 16 líderes e 8 povos conferidos.
Qualquer prova de cena que falhe derruba o código de saída do `--autotest`, então `AUTOTEST OK` só
aparece com zero falhas.

O lote inteiro roda com `rodar_testes.cmd`, que passa pelas 33 suítes e devolve o número de
suítes com falha no código de saída.

Em 08/12/2026 a bateria também foi rodada fora da pasta de trabalho, num clone novo do repositório e
sem a pasta `.godot`, para provar que o que está commitado se basta: **30 suítes, 7.011 provas,
`suites com falha: 0`**, os mesmos números da tabela do topo de então. As duas peças aéreas entraram
depois daquela cópia e subiram a soma para 7.049, o blindado levou a soma para 7.057, o elefante
de guerra para 7.066, o carro de guerra para 7.074, o mecha para 7.081, o canhão para 7.089, o
veleiro para 7.097, o mosquete para 7.104, o cavalo leve para 7.113, a galera para 7.116, o voo das
peças aéreas para 7.132 e o drone de combate para 7.138, as três provas do cartão do dossiê
para 7.141, o disco de sombra do voo para 7.149 e a segunda rodada dele para 7.151. O caminho
até lá mostrou uma armadilha que o `rodar_testes.cmd` passou a cobrir: em clone recém-criado a
primeira passada do `--import` às vezes para no meio e a suíte roda com textura sem imagem, o que
deu 68 falhas falsas na suíte de retrato, com 2 arquivos em `.godot/imported` contra 164 na passada
seguinte. Por isso o script importa duas vezes, e a segunda passada é barata porque com o cache pronto a
importação leva segundos.

Em 08/12/2026, depois de a galera entrar no lugar do barco, a prova foi repetida no commit `2792f68`:
clone novo, sem a pasta `.godot`, 30 suítes, **7.116 provas e `suites com falha: 0`**, código de saída
zero, 584 linhas de log e 186 arquivos em `.godot/imported` depois das duas passadas de `--import`. O
clone não tem `barco.glb` e tem `galera.glb`, então a peça aposentada não deixou buraco no que está
commitado. O log do clone saiu igual ao da pasta de trabalho, suíte por suíte, inclusive a linha medida
da galera (150 triângulos, 0,538/0,740/0,341) e os 34 `ERROR:` que a suíte de configuração imprime de
propósito quando o ajuste ainda não existe no `config.cfg`. A cópia ficou fora do repositório, em
`Documents\DSH\civproto-clone-verify`, e pode ser apagada sem prejuízo.

O `--autotest` também rodou na mesma cópia, em Vulkan na RX 7600: `log provas_ok=673 falhas=0`
e `AUTOTEST OK` em 15 segundos, com a prova de que os vinte e seis ids cabem em dezoito arquétipos
(eram dezessete naquela cópia, antes do drone de combate).

O `--autotest` grava o `config.cfg` do jogador, porque a tela de Configurações salva a cada mudança e as provas dela mexem nos interruptores. E três provas da tela de tecnologia, as que escolhem um nó pela lista de disponíveis e as que exigem um nó disponível para o aviso do turno em andamento, dependem da semente da partida: em 05/12/2026, ao fixar a semente da tela de partida nova em `20261205` para estabilizar outra prova, essas três passaram a falhar (`log provas_ok=619 falhas=3`) e voltaram a passar sem a semente fixa (`622` e `0`), então quem precisar de semente fixa numa prova deve fixar dentro da própria prova, não no fluxo da partida nova.

O que o teste da simulação cobre, por grupo:

1. **Determinismo.** Mesma semente gera a mesma assinatura de mapa e de partida; seis comandos recusados não alteram a assinatura em um byte; sementes diferentes geram mapas diferentes.
2. **Turno e rendimento.** Ouro acumula, ciência é taxa e não estoque, cidade cresce por comida, 60 turnos fecham pelo menos três tecnologias com o conjunto de pré-requisitos fechado.
3. **Movimento.** Vizinho aceito gasta movimento, destino inalcançável é recusado com motivo, destino já ocupado por unidade ou por cidade de outro dono é recusado com "casa ocupada" e o estado não muda, caminho respeita custo de terreno, e a unidade produzida nasce com o movimento do catálogo (trabalhador 3, trirreme e cavaleiro 4).
4. **Fundação.** Guerreiro não funda, colono é consumido, fundar sobre casa que já tem cidade é recusado com "já existe cidade aqui" (`scripts/sim/jogo.gd:421-422`) e fundar aumenta rendimento. Não existe regra de distância mínima entre cidades: `_comando_fundar` (`scripts/sim/jogo.gd:410-434`) só recusa unidade inexistente, unidade de outro jogador, unidade que não é colono, terreno não passável e cidade já na mesma casa (`scripts/sim/jogo.gd:412-422`), e a prova de `tools/teste_sim.gd:289-326` não testa distância (o "fundar de novo" recusado em `tools/teste_sim.gd:316-317` falha porque o colono saiu do mapa ao fundar).
5. **Pesquisa.** Tecnologia sem pré-requisito fica disponível, com pré-requisito fica bloqueada, troca de pesquisa zera o acumulado.
6. **Contrato entre camadas.** Tipo de terreno e altura relativa calculados pela simulação são idênticos aos do renderizador nas 816 casas.
7. **Combate** (`teste_combate.gd`). Dano sobe com a força e com a vida do atacante, fica preso entre 5 e 100, retaliação só acontece com alcance 1 e alvo que não é cidade e não morreu, vida 0 nunca aparece, e a defesa de cidade cresce com a população.
8. **IA do rival** (`teste_ia.gd`). Cidade com fila andando nunca é reenfileirada, cidade ameaçada produz militar, expansão respeita o teto de 4 cidades, colono funda e não funda nos casos previstos, militar com vida baixa não ataca alvo forte, marcha aproxima do objetivo, cada militar guarnece a cidade ameaçada mais perto dele (e não a primeira da lista), nenhuma ordem de mover do plano entra em casa ocupada nem na casa do inimigo, o civil não combatente recolhe para a cidade em vez de ficar sem ordem, e a mesma visão devolve exatamente a mesma lista de comandos, sem `rand`, relógio, `print` ou acesso ao núcleo.
9. **Partida inteira** (`teste_partida.gd`). Recusas do combate com motivo certo, morte de unidade e liberação do tile, retaliação e dano de cidade, captura de cidade inclusive contra o jogador, tiro a distância contra cidade que não captura e não promete captura na prévia, vitória e derrota por eliminação, quarenta turnos do rival sem nenhuma ordem recusada, o rival jogando 60 turnos de verdade (funda cidade e chega a pelo menos duas unidades) e duas partidas de mesma semente terminando com a mesma assinatura.
10. **Salvar e carregar** (`teste_salvar.gd`). O envelope leva versão 3 e retrato, gravar e ler
    devolve o mesmo estado, a assinatura da partida é idêntica antes e depois de recarregar, a
    memória da névoa ida e volta com o mesmo tamanho, as versões 1 e 2 do arquivo carregam por
    migração (a v1 ganha as 7 casas do raio 1, a v2 sem `explorado` fica com a visão do momento),
    arquivo sem envelope, com versão acima da atual ou truncado é recusado com motivo em vez de
    derrubar o jogo, e carregar não deixa o arquivo pela metade.
11. **Cidade e produção** (`teste_cidade.gd`). Cancelar limpa fila e progresso da cidade do jogador,
    cancelar cidade do rival devolve "cidade invalida" sem tocar na fila dele, cancelar fila vazia devolve
    "nada na fila", `cidade_detalhe` entrega `travada` e `motivo_travada` coerentes, `rendimento` soma
    ouro, ciência e cultura dos edifícios, `defesa_da_cidade` soma a defesa que vem do catálogo (muralha 3 e quartel 2) sobre a base da
    população, edifício desconhecido não quebra nenhuma das duas contas, o número de casas trabalhadas
    cresce com a população e para no tamanho do território, comprar casa cobra o preço da curva, muda o
    dono e sobe a soma do rendimento, e o piso de 1 por moeda segura cidade de terreno pobre.
12. **Território** (`teste_territorio.gd`). Raio 1, 2 e 3 dão 7, 19 e 37 casas, a lista sai em ordem
    determinística, a borda do raio não entra, `melhor_conjunto` escolhe as casas de maior rendimento sem
    repetir, a soma das escolhidas é a soma de `rendimento_da_cidade`, as curvas de compra e de cultura
    sobem com o número de casas, o módulo não tem estado nem `randi` nem relógio, e a tabela de terreno é
    a mesma que a simulação usa.
13. **Fronteira** (`teste_fronteira.gd`). Uma aresta por par de casas vizinhas de donos diferentes, ordem
    estável e sem aresta repetida, casa de dono igual não gera aresta, a borda externa do território
    entra, `posses_do_jogo` lê o território das cidades, e a cor sai por dono com alfa cheio.
14. **Vitória e Legado** (`teste_vitoria.gd`). Dominação só fecha com o rival sem cidade e sem unidade,
    ciência fecha com as 48 tecnologias e não com 47, cultura fecha em 900 e não em 899, prioridade
    dominação antes de ciência antes de cultura quando duas fecham juntas, empate no Legado desempatado
    pelo menor id, os seis pesos somados e negativos presos em zero, cidade sem lista de casas contando
    zero, pesquisa malformada contando zero tecnologia, e dezesseis provas de integração que rodam
    `jogo.estado_partida()` de verdade até fechar por cultura, por ciência e por rival zerado, mais a
    derrota quando o jogador fica sem cidade e sem unidade.
15. **Tutorial** (`teste_tutorial.gd`). Os cinco passos em ordem, evento fora de ordem não avança, evento
    repetido depois do fim não muda nada, `progresso` escrito em cada passo, `chave_atual` vazio no fim,
    texto com acento e sem travessão, e a entrada do chamador nunca é mutada pelo módulo.
16. **Economia** (`teste_economia.gd`). A manutenção soma o campo da unidade, a isenção de duas por
    cidade desconta antes de cobrar e o piso de uma cidade segura a unidade inicial sem dívida, o edifício
    cobra pelo custo, o saldo e a dívida saem do rendimento do turno, o ouro bruto maior que a manutenção deixa
    o saldo intacto e o menor para o ouro em zero, a dívida corta a produção pela metade com piso de um, a cura
    não acontece na dívida e o movimento volta igual, a felicidade da cidade é base mais edifício menos um a cada
    três de população, cada faixa devolve o multiplicador certo, a produção efetiva é a base vezes o multiplicador e
    cidade_detalhe entrega a conta que o painel escreve, e a defesa da cidade vem do dado em vez do código.
17. **Visão e névoa** (`teste_visao.gd`, mais as provas da névoa em `teste_sim.gd`). A
    distância axial fecha nas seis direções do hexágono, `alcance` devolve o centro com raio
    zero e lista vazia com raio negativo, `raio_de` soma o bônus do batedor e o da altitude e
    para no teto de 4, `raio_da_cidade` não ganha bônus de batedor, `visivel` une as origens
    sem repetir e ignora origem desligada, `fundir` não toca nas entradas e só cresce, e
    `escondidas` devolve o resto em ordem estável. No jogo, o conjunto que sai de
    `_recalcular_visao` passa por `_so_casas_do_mapa`, então peça na borda não conta casa
    inventada, `_criar_unidade` recalcula no fim e peça nova é origem na hora, e
    `_comando_atacar` recusa alvo fora de vista com o motivo exato `alvo fora de vista`,
    depois das recusas antigas e com o rival isento, porque `visivel_para` responde sempre
    verdadeiro para ele.

### A régua da prova de textura do terreno, medida em 09/12/2026

A prova compara o mesmo terreno com textura e sem ela e cobra duas coisas: que a textura mude a cor
de boa parte da faixa e que o quadro com textura tenha mais variação fina que o chapado. A segunda
conta somava a faixa inteira e media 1,49 quando a faixa era só campo e água. Depois da serra nova,
que tem relevo e sombra próprios, a mesma conta caiu para 1,04: o relevo põe variação fina nos dois
quadros e afoga o grão. A prova passou a medir a faixa do meio do quadro chapado, entre o quarto mais
liso e o quarto mais grosso, e a cobrar também o ganho absoluto de variação fina, que o dithering não
produz porque é igual nos dois quadros. Medido na rodada: razão 2,19 e ganho 0,0027, contra o piso de
1,3 e 0,001. Sem material na peça, o jogo perdia a textura do terreno sem prova nenhuma ficar vermelha,
que era o risco.

### O que a bateria não vê: código morto

A suíte prova que a regra funciona; ela não prova que o código ainda serve. Em 08/12/2026 a
varredura `ferramentas/checar_mortos.py` achou dez constantes de arquivo que nenhum `.gd` lia.
Nove eram sobra de telas que mudaram de ideia: `UNIDADE_LARGURA_DA_ACAO` e
`UNIDADE_ALTURA_SEM_ACOES` (a fileira de ações virou grade de três colunas),
`PESO_TRATADO_ROMPIDO` (o tratado rompido virou trava de 20 turnos), `DIP_LIDER_RECORTE_X`,
`DIP_LIDER_RECORTE_Y` e `DIP_LIDER_RECORTE` (o enquadramento passou a morar no PNG, e os três
valores neutros, 0, 0 e 1,0, desenhavam a folha inteira), mais `CAMERA`, `FAIXA_DO_ALTO` e
`ROTULO`, declaradas em três provas e nunca lidas. A décima, `DISTANCIA_MINIMA_DOS_INICIOS`, era
regra viva: o piso de 6 casas entre os inícios morava no jogo e o teste repetia o 6 em dois
lugares. Agora `teste_sim.gd` lê `JOGO.DISTANCIA_MINIMA_DOS_INICIOS`, então o número tem um dono
só e o teste não pode cobrar um piso diferente do que o jogo usa.

O comando é `python ferramentas/checar_mortos.py`, e com `--falhar` ele sai com código 1 quando
acha morto, que é a forma de rodar antes de commit. A varredura de 08/12/2026, no HEAD
`ee29c93`, não achou constante de arquivo sem uso. O catálogo `scripts/ui/tokens.gd` fica de fora de
propósito: é arquivo gerado, com a paleta inteira, então constante sem uso ali é vocabulário, não
sobra. A varredura conta 25 nomes nessa situação e não os reporta como defeito.

O gerador do catálogo também entrou no repositório nesta rodada: `ferramentas/paleta/gerar_tokens.py`
lê `paletas.py`, prova os 21 pares de contraste, escreve as três direções em `build/` e instala a B em
`scripts/ui/tokens.gd`. A prova é que rodar o gerador devolve o arquivo commitado, e o diff da
instalação muda só o cabeçalho que ensina o comando.

A limpeza não mudou um pixel: as três capturas de diplomacia refeitas depois dela têm o mesmo MD5
das commitadas (`cap-dip-neutra.png`, `cap-dip-cordial.png` e `cap-dip-guerra.png`), zero pixel
diferente em 3.686.400 por imagem. A bateria completa depois da limpeza ficou nos mesmos **30
suítes, 7.116 provas, 0 falhas**, a soma de então, antes do voo das peças aéreas, o que é o esperado:
código morto não tem prova para perder.

### O que a bateria não vê: referência de linha em comentário

A suíte prova o comportamento; ela não prova que o comentário ao lado aponta para o lugar certo. Em
09/12/2026 o repositório tinha trinta e três citações no formato `arquivo.gd:123` espalhadas por doze
arquivos, mais uma citação a um script descartável de `build/` que já não existia. Boa parte delas
apontava para outra coisa: o comentário do `hud.gd` mandava ver a `_rotulo` em `hud.gd:3722` e ela
morava na 5621; a prova da pesquisa citava `jogo.gd:2866` para o `custo_pesquisa`, que está na 1162;
o `main.gd` citava a 2935 como "o instante em que o mapa nasce" e a 2935 é a `_dados_da_diplomacia`.
O caso pior era o cabeçalho do `tema.gd`, que listava quatro ganchos de tema no `main.gd`: um deles
era `_abrir_pausa`, que não existe. O menu abre por `_abrir_menu` e não aplica tema nenhum, porque os
painéis se aplicam sozinhos no fim de `mostrar_cidade`, de `mostrar_tecnologia` e de
`mostrar_diplomacia`. O comentário descrevia um desenho que o código nunca teve.

As trinta e quatro citações foram trocadas por nome de símbolo: `func _rotulo em hud.gd`,
`MAX_JOGADORES em jogo.gd`, `TemaScript.aplicar em tema.gd`, `passavel em sim/mapa.gd`,
`_relevo_da_casa em hex_grid.gd`, `jogo.disponibilidade`, `hud.mostrar_cidade`, `func custo_pesquisa
em jogo.gd` e `func _contraste de tools/teste_acessibilidade.gd`. Nome de função o compilador
confere e o grep acha em qualquer revisão; número de linha não confere com nada.

O portão é `python ferramentas/checar_refs.py`, e com `--falhar` ele sai com código 1 quando acha
`arquivo.gd:123` ou `arquivo.py:123` em qualquer `.gd` de `scripts/`, `tools/` ou `ferramentas/`, e
também quando o comentário cita um `.gd` ou `.py` que não existe no repositório. Medido na rodada: 82
arquivos varridos, 0 referências com número de linha e 0 arquivo citado que não existe. A prova de
que ele reprova: um arquivo de uma linha citando `hud.gd:12` e `build/nao_existe.gd` fez o portão
sair com código 1, e apagar o arquivo devolveu o zero. A varredura só mexeu em comentário, então a
bateria continuou nos mesmos **33 suítes, 13.412 provas, 0 falhas** e o `--autotest` nos mesmos 690.

### O teto da prova por papel, 10/12/2026

O `--autotest` cobrava `todo arquétipo de unidade cabe no teto de 1200 triângulos` com o teto único
`TETO_POR_UNIDADE` para os 28 arquétipos, enquanto a suíte de modelos já cobrava o teto por papel
(`ModelosScript.teto_da_peca`, 2.500 nas peças de infantaria e 1.200 no resto) desde que o dono
aprovou o teto maior em 10/12/2026. Enquanto a legião tinha 1.192 triângulos as duas provas
concordavam; quando a revisão do umbo levou a peça a 1.284, a suíte de modelos passou e o autoteste
reprovou sozinho: `FALHOU: todo arquétipo de unidade cabe no teto de 1200 triângulos (estourou
legiao)`, `log provas_ok=689 falhas=1`.

A correção foi a prova passar a usar `ModelosScript.teto_da_peca(String(a))` e a mensagem dizer o
teto de cada papel: `todo arquétipo de unidade cabe no teto do próprio papel, 1200 fora da infantaria
e 2500 na infantaria`. Depois disso o autoteste voltou a `log provas_ok=690 falhas=0` e
`AUTOTEST OK` com código de saída 0, o mesmo total de 690 provas de antes.

**A armadilha do espelho.** O `build/portoes.txt` guarda só as doze últimas linhas do autoteste que
casam com o filtro do `portoes.ps1`, e o filtro tinha `provas_ok|FALHA|falhas|AUTOTEST|SCRIPT ERROR|
Parse Error`. A prova que falha imprime `FALHOU:`, que não casa com nenhum desses padrões, então o
espelho mostrou `1 prova(s)` sem dizer qual durante duas execuções seguidas. O filtro passou a ter
`FALHOU`, mas a correção vive só nesta máquina: a pasta `build/` está no `.gitignore` (linha 6), então
`portoes.ps1` não é versionado. Quem for ler o espelho precisa rodar o autoteste à parte com filtro em
`FALHOU`.

### O portão das fontes, 4c

`python ferramentas/checar_fontes.py --falhar` lê os 42 `.glb` do repositório e responde três perguntas
de uma vez: qual fonte versionada gerou cada peça, se o custo declarado no cabeçalho da `.forma` é o que
o `.glb` mede, e se alguma fonte aposentada voltou para a pasta viva. Fecha com `FONTES: 42 arquivo(s)
de .glb, 42 com fonte versionada, 0 sem fonte, 0 problema(s), 10 fonte(s) aposentada(s), forma presa em
0.4.1` e `RESULTADO: ok`, em menos de meio segundo, sem Godot e sem Blender. Medido em 09/12/2026: 23
peças de unidade com 7.180 triângulos e 12.066 vértices, 8 de cenário com 724 e 2.172, e 6 de construção
com 1.674 e 3.314.

A prova de que ele reprova, cada caso com o arquivo restaurado depois: um custo declarando 60 no
`arvore.forma` de 50 triângulos saiu com código 1; o `guerreiro.forma` movido de volta de
`ferramentas/forma/_aposentado/` para a pasta viva saiu com código 1; o comando de geração do `LEIA.md`
sem o `@0.4.1` saiu com código 1. O terceiro caso é o mais caro dos três: sem versão presa o `npx` pega
a última publicada, e a 0.4.6 triangula diferente da 0.4.1 em cinco das 25 peças da pasta, o que troca a
geometria de cinco peças do mapa sem erro nenhum aparecer. O detalhe está em
[60-modelos-3d](60-modelos-3d.md), seção 37.

**O `.glb` do construtor não é determinístico em bytes.** Rodar `soldadinho.py` duas vezes com o mesmo
código devolve o mesmo triângulo, a mesma caixa e o mesmo volume, mas bytes diferentes: medido em
10/12/2026 com a legião, 1.284 triângulos, `0.450 0.238 0.800` e volume `0,0856` nas duas execuções, e
hashes SHA-256 diferentes (`A142FF40` no `.glb` do repositório, `E3884CF3` numa segunda geração na
mesma máquina). Quem faz o portão 4c passar é a contagem medida contra o custo declarado, que é
estável; comparar hash de `.glb` reprovaria toda geração nova sem defeito nenhum. Efeito colateral
prático: gerar render de uma peça já commitada suja a árvore com um binário que muda de bytes sem
mudar de geometria, então `git status` limpo depois de um render exige decidir se a versão nova fica.

### O portão dos travessões, 4d

`python ferramentas/checar_travessoes.py --falhar` varre os arquivos de texto versionados e reprova
travessão (U+2014) em qualquer um deles. A lista vem do `git ls-files`, não de caminhar o disco, então
log de console e rascunho de `build/` não entram na conta: 304 arquivos de texto varridos, 0 travessão,
1 isento, 0 ilegível. Eram 295 quando o portão entrou, porque a medição de antes do commit não contava o
próprio portão, que ainda não estava versionado. O isento é `ferramentas/retratos/referencias.json`, que é metadado copiado da
Wikimedia e não texto escrito aqui.

A regra de não usar travessão já existia, e nenhum dos seis portões olhava para ela. Medido em
09/12/2026: 44 travessões em 6 arquivos, todos anteriores à regra. Dezenove em
`51-varredura-do-teto.md`, quinze em `50-cobertura-de-prova.md`, sete nos comentários de
`varredura_teto.gd` e um em cada um de `comparar_guarda.py`, `teste_config.gd` e `teste_sim.gd`. Cada um
virou dois pontos, vírgula, ponto final ou parêntese, conforme a frase pedia, e nenhum número mudou.

Duas armadilhas na troca. A primeira: `teste_sim.gd` usava o travessão como dado, na prova de que
nenhum evento do jogo usa travessão, então trocar o literal por vírgula teria apagado a prova. O
literal virou o escape `"\u2014"`, e uma sonda headless mediu `len=3 code=8212` e igualdade com
`String.chr(0x2014)`, que é o mesmo caractere. A segunda: a primeira versão do portão caminhava o disco
e trazia 93 logs de console em UTF-16 como ilegíveis, o que reprovaria por motivo errado; a lista passou
a vir do `git ls-files`.

A prova de que ele reprova: uma linha com travessão plantada no fim de `07-testes.md` fez o portão sair
com código 1 e apontar `07-testes.md:473`; restaurado o arquivo, `RESULTADO: ok` e código 0.

Limites honestos: ele reprova travessão (U+2014) e mais nada. Travessão curto (U+2013) e sinal de menos
(U+2212) seguem liberados de propósito, porque aparecem em data e conta de terceiro. Como a lista vem do
git, arquivo não versionado nunca é varrido. E ausência do caractere não prova que a frase que tomou o
lugar dele ficou boa.

### A superfície da serra: onze hipóteses medidas, nenhuma fecha a conta

O dono rejeitou a montanha duas vezes, em 08 e 09/12/2026, e a segunda rejeição veio com recorte de
532 por 572 pixels. O defeito que ele aponta tem nome: o tampo da serra lê como placa mole de líquen,
com manchas claras e escuras grandes que não são pedra nem sombra de pedra. A dúvida era se aquilo
nascia do albedo (cor escrita por vértice e padrão de bioma) ou da luz (rampas do shader). Sem saber
qual dos dois, qualquer ajuste é chute.

A régua é local e não versionada, em `build/`: `cap_serra.gd` e `cap_serra.ps1` capturam o quadro
janelado em 1600 por 900, sempre na casa 13,16 com distância 12,0 e névoa desligada; `mede_rocha.py`
lê quatro retângulos fixos e devolve média, desvio, detalhe (diferença média entre pixels vizinhos) e
bloco16, que é o desvio das médias de bloco de 16 por 16 pixels. O bloco16 é a métrica da mancha:
detalhe alto com bloco16 baixo é pedra fina, bloco16 alto é chapa grande. `escala_da_mancha.py`
quebra a energia por banda de oitava, de 1 a 128 pixels, para dizer em que tamanho a variação mora.

Linha de base em `build/rocha_antes.png`, no HEAD `d801c1d`: bloco16 de 22,89 no topo esquerdo, 14,00
no topo central, 21,14 no topo direito e 7,74 na face baixa. Onze hipóteses foram plantadas uma de
cada vez, cada uma capturada, medida e revertida antes da seguinte:

1. **Grão de albedo** (`granulado` 0,18 e `estrato` 0,16 zerados): 16,28 para 16,69 no topo central, e
   14,00 para 14,48 no bloco16. Nada mudou. Refutada.
2. **Padrão triplanar da montanha** devolvendo 0,5 fixo: 14,00 para 14,13 no bloco16, e o detalhe
   caiu de 1,380 para 1,084. O padrão não é a mancha. Refutada.
3. **Posterização da luz** (a rampa de cinco degraus trocada por rampa contínua): bloco16 de 14,00
   para 12,72, nove por cento, ao custo da separação de faceta. Refutada como causa.
4. **Grão fino do maciço** (`SERRA_BASE_VARIACAO` de 0,14 para 0): métricas idênticas byte a byte nos
   quatro retângulos, porque o `clampf` de `_massa_da_serra` satura o grão antes de ele chegar na
   altura. Refutada.
5. **Tom por hexágono** (`variacao_tom` zerado): sem mudança que o olho ou a métrica separem. Refutada.
6. **Sombra do sol** (sombras desligadas na captura): linha de base reproduzida no topo esquerdo e no
   central. Não é auto sombreamento. Refutada.
7. **Passo largo de normal** (`SERRA_NORMAL_PASSO` de 0,06 para 0,24): topo esquerdo intacto, e a face
   baixa piorou de 10,52 para 13,45. Refutada.
8. **Anéis radiais mais densos** (`SERRA_ANEIS` de 4 para 6): números iguais aos da linha de base.
   Sub amostragem radial não é a causa. Refutada.
9. **Junta de pedra mais forte** (0,30 e 0,20 no lugar de 0,20 e 0,10): o detalhe subiu de 1,378 para
   1,616 e o bloco16 ficou em 13,91. Refutada.
10. **Rampa de albedo suavizada** (de 0,34 a 1,46 com expoente 1,40 para 0,62 a 1,24 com expoente
    1,10): bloco16 caiu 27 por cento no topo esquerdo, 10 no central, 25 no direito e 8 na face baixa,
    e o desvio caiu cerca de 20 por cento. É o único termo que moveu a métrica de verdade, e no
    quadro inteiro o resultado ficou lavado, com menos volume.
11. **Normal de faceta** tirada de `dFdx` da posição de mundo, com rampa contínua: o detalhe do topo
    direito subiu de 1,689 para 2,816 e o bloco16 do topo central caiu 5 por cento. A mancha ficou.

Duas medições de atribuição fecharam o diagnóstico. O tom por altura da rocha (`ROCHA_BAIXA` e
`ROCHA_ALTA` zerados em `cor_da_serra`) derrubou o bloco16 do topo central de 14,00 para 9,61, trinta e
um por cento, e não mexeu no topo esquerdo (22,89 para 22,04): ele responde por um terço da mancha numa
das áreas e por nada na outra. E uma captura com albedo chapado (0,55 em todo terreno, luz intacta)
mostrou a mesma estrutura de placas, agora com aresta dura: a mancha é banda de luz e de forma, não cor
escrita por vértice.

Conclusão medida: nenhum termo sozinho é o culpado. Três termos fracos de escala grande se somam, o
albedo com rampa estreita, o tom por altura e a quantização da luz, e apagar os três de uma vez achata
o maciço em plástico, que foi o que a captura de albedo 0,62 a 1,24 mostrou. O que sobra depois disso
não é constante de shader, é forma: o campo de altura é um domo ondulado e liso, sem textura de pedra,
e é ele que desenha as lâminas. Mudar isso é decisão de arte, entre faceta grossa de propósito (a mesma
linguagem dos soldadinhos de brinquedo) e textura de rocha de verdade, e ficou registrada para o dono,
não decidida aqui.

Limite honesto desta seção: métrica de pixel prova que a variância caiu, nunca que a superfície lê como
pedra; e refutar onze hipóteses prova que aqueles termos não são dominantes, não que o resultado visual
esteja bom.

### Quatro hipóteses mais, e a conta que elas fecham

As onze acima foram medidas contra a hipótese de que a superfície da serra errava por sombreado ou
por albedo. Depois delas ficaram quatro, na mesma rotina de uma por vez, captura janelada, mesma
câmera (casa 13, 16, distância 12) e reversão antes da seguinte.

1. **Espinho do pico desligado** (`CUME_AGULHA` de 0,44 para 0,00) e saia mais larga
   (`CUME_QUEDA` de 1,65 para 1,15): a serra virou domo liso, leitura de chantili. Isso prova, ao
   contrário do que as onze primeiras sugeriam, que a leitura de rocha vinha da **agulha**, não do
   padrão de pedra.
2. **Padrão da pedra zerado** (`padrao_do_bioma` devolvendo 0,5 no ramo da montanha): o quadro saiu
   praticamente idêntico ao de hoje. Consequência importante: as hipóteses que mexeram no padrão
   mediram ruído, porque a amplitude de hoje (junta 0,20, filha 0,10) está **abaixo do limiar de
   visão** na distância de jogo.
3. **Fratura 3,7 vezes mais forte** (junta 0,75 e filha 0,30, expoentes 11 e 13): a malha aparece, e
   o que aparece lê como porcelana trincada, laços fechados e iguais espalhados pela encosta.
4. **Fratura agrupada e mais fraca no alto** (a mesma fratura vezes uma máscara de zona lenta e um
   enfraquecimento acima de `p.y` 15 a 25): virou pedra seca arrumada, blocos de contorno regular.

O que sobra como causa é a **forma**: campo de altura liso, sem estrato nem aresta viva. Nenhuma
constante de shader resolve, porque em uma superfície lisa o desenho por cima só troca o tipo de
mancha. A frente que resta é geométrica, terraço no campo de altura ou faceta angular, e ela mexe em
vértice, muda a contagem de faces da serra e passa pelas provas que citam `SERRA_PONTOS` e
`SERRA_FACES`.

A lição de método que ficou registrada: **antes de julgar um termo de shader, medir se ele chega a
mudar o pixel**, com captura do termo zerado e comparação lado a lado. Sem isso a conclusão é sobre
o que a tela nunca mostrou.

## A meta de 09/12/2026, item por item

A meta da madrugada pedia seis coisas. Onde cada uma está provada, no HEAD `793a11e`:

1. **Peças 3D diferenciadas.** `scripts/modelos3d.gd` liga as seis peças de soldadinho no
   `ARQUETIPO`: guerreiro, espadachim, batedor, legião, fundibulário e piqueiro, cada uma com
   776 triângulos sob o teto de 800 de `TETO_POR_UNIDADE`. `tools/teste_modelos.gd`, com 254
   provas, cobra base em y=0, envelope de combate de 0,31 por 0,63, exatamente um nó de desenho,
   altura entre 0,75 e 0,82 e separação mínima entre peças (o par mais próximo, guerreiro e
   batedor, mediu 0,0596). As dezessete peças mais antigas seguem na forma antiga, com teto de
   160, e não fazem parte desta meta.
2. **Retratos dos líderes no jogo.** `scripts/hud.gd` desenha a placa do líder em partida
   (`_pintar_placa_do_lider`), com a chapa do humor que a faixa de opinião pede, e
   `RETRATO.textura` cai no busto vetorial quando não há PNG. `tools/teste_retrato.gd`, com 165
   provas, cobra 16 líderes, um PNG por líder em `assets/retratos/`, três humores por líder sem
   duas chapas iguais e o hash combinado dos 16.
3. **Melhoria de terreno do trabalhador.** `scripts/sim/jogo.gd` aceita a ordem `melhorar` só do
   trabalhador, guarda a obra na unidade (`obra_id`, `obra_turnos`, `obra_casa`), cancela a obra
   se ele sai da casa, e o save guarda a lista `melhorias` desde a versão 5 do formato, hoje na 7.
   A peça erguida é cenário, montada no nó `Melhorias` por `scripts/main.gd` fora da escala da
   praça. `tools/teste_melhoria.gd`, com 112 provas.
4. **Os cinco hooks.** Cancelar pesquisa (`_comando_cancelar_pesquisa`), desconto por
   pré-requisito (`desconto_por_requisito` em `tecnologias.gd`, aplicado na conta da pesquisa),
   fim de era (o aviso `"<povo> entrou na era <nome>."` ligado no avanço do turno), caixa do
   ornamento (as cinco chaves do perfil e a caixa de desenho por silhueta) e a semente do retrato
   no sorteio. Cada um tem prova na suíte da sua área, e o teste de sim cobra que nenhum evento do
   jogo use travessão.
5. **Guarda `TOTAL_ESPERADO`.** As 33 suítes declaram a constante, e em cada uma ela vale
   exatamente o que a suíte imprime. Trinta e duas usam número literal; `tools/teste_inspecao.gd`
   usa conta (`CASAS * PROVAS_POR_CASA + PROVAS_FIXAS`, que dá 5773), porque varre o mapa inteiro
   e o total precisa acompanhar o tamanho dele. A soma das guardas literais é 7.694, que mais os
   5.773 da inspeção fecha os 13.467 provas da bateria.
6. **Limpeza técnica.** Os 44 travessões versionados saíram e o portão 4d passou a reprovar
   travessão novo (seção acima); `checar_mortos.py`, `checar_refs.py`, `checar_fontes.py` e
   `validar.cmd` fecham verdes, e a bateria roda em 33 suítes sem falha.

O que esta seção não prova, e continua aberto: se o dono gostou do resultado visual, e se o
briefing de cada frente chegou ao chat da Muse. Número verde de suíte não substitui o veredito de
quem joga.

## Camada 2: teste de usabilidade

### Objetivo

Descobrir se uma pessoa que nunca viu o jogo entende o que fazer no primeiro minuto, e onde ela trava. Não é para medir se ela gosta: é para achar ponto de atrito com hora e motivo.

### Quem participa

Cinco pessoas, uma sessão de 30 minutos cada. Perfil misto, sem especialista em estratégia no grupo todo: duas pessoas que jogam jogos de tela com frequência, duas que jogam pouco, uma que joga tabuleiro e não jogo digital. Ninguém do estúdio.

### Material

- O build atual para as telas que existem no jogo.
- As seis maquetes de `docs/estudio/telas/` para as telas que ainda não existem, apresentadas como protótipo de papel.
- Cronômetro, folha de observação impressa e caneta.
- Termo de consentimento curto: a sessão é gravada em tela, o nome não aparece no relatório, e a pessoa pode parar a qualquer momento.

### Roteiro, 30 minutos

| Minuto | O que acontece |
|---|---|
| 0 a 3 | Boas-vindas, consentimento, aviso de que quem está sendo testado é o jogo, não a pessoa |
| 3 a 5 | Perguntas de contexto: já jogou jogo de estratégia? Com que frequência? |
| 5 a 25 | Seis tarefas, uma de cada vez, com pausa entre elas |
| 25 a 30 | Seis perguntas de fechamento e agradecimento |

### As seis tarefas

Cada tarefa tem critério de sucesso observável, não opinião. O moderador não ensina: se a pessoa travar, espera 30 segundos antes de dar a primeira dica, e anota que precisou de dica.

| # | Tela | Tarefa | Sucesso | Tempo alvo |
|---|---|---|---|---|
| 1 | T01 mapa | "Encontre uma unidade sua e diga quantos movimentos ela tem." | seleciona uma unidade, lê o número no cartão | 20 s |
| 2 | T01 mapa | "Leve essa unidade até a casa livre mais próxima." | unidade muda de casa e o número de movimentos cai | 40 s |
| 3 | T01 mapa | "Funde uma cidade." | cidade aparece no mapa e o contador de cidades sobe | 60 s |
| 4 | T06 tecnologia | "Descubra o que sua cidade está pesquisando e quanto falta." | nomeia a tecnologia e diz o que falta em turnos | 45 s |
| 5 | T08 notificações | "Diga o que aconteceu no último turno." | cita pelo menos um evento da lista, do turno certo | 40 s |
| 6 | T15 menu | "Saia da partida sem perder o que fez." | encontra a opção de salvar e a de sair, nesta ordem | 50 s |

Tarefas 4, 5 e 6 usam maquete quando a tela ainda não existir no build. Isso é limitação declarada: resultado de maquete prova hierarquia e texto, não prova interação.

### O que se mede

| Métrica | Como se anota |
|---|---|
| Sucesso | conseguiu sozinho, conseguiu com dica, não conseguiu |
| Tempo | segundos até o sucesso, do fim da frase da tarefa |
| Erro | clique ou leitura errada que atrasou a tarefa, com o que a pessoa disse |
| Dica | quantas e quais foram dadas |
| Fala | trecho literal da pessoa, entre aspas, no momento em que travou |

### Severidade

| Nível | Significado | O que fazer |
|---|---|---|
| 4 | Impede a tarefa, sem saída | bloqueia a entrega do sprint |
| 3 | Impede por caminho errado, com saída confusa | conserta no sprint seguinte, obrigatório |
| 2 | Atrasa e gera dúvida, com saída clara | entra no backlog com prioridade média |
| 1 | Incômodo estético ou de texto | entra no backlog, sem prazo |

Regra de decisão: um achado de severidade 4 bloqueia o sprint. Dois achados de severidade 3 no mesmo componente viram um de severidade 4 e bloqueiam também.

### Script do moderador

Falas permitidas, na ordem em que aparecem:

1. "Estou testando o jogo, não você. Não existe resposta errada."
2. "Pense em voz alta enquanto faz. O que você está olhando agora?"
3. "O que você esperava que acontecesse ao clicar aí?"
4. "O que essa palavra significa para você?"
5. "Pode parar quando quiser. Quer continuar?"

O que o moderador nunca faz: elogiar a escolha, corrigir o caminho, dizer "isso", apontar com o dedo, explicar o sistema, defender o jogo. Silêncio de 30 segundos é ferramenta, não falha.

### Folha de observação

Uma linha por tarefa, com estas colunas: participante, tarefa, resultado, tempo, dicas, erro observado, fala literal. No fim da sessão, três linhas abertas: o que surpreendeu, o que a pessoa elogiou sem ser perguntada, o que ela tentou fazer que o jogo não deixa.

### Seis perguntas de fechamento

1. O que você achou que o jogo queria que você fizesse primeiro?
2. Qual tela você entendeu mais rápido? Por quê?
3. Qual tela você entendeu mais devagar? O que faltou?
4. Se pudesse mudar uma coisa só, qual seria?
5. Ficou alguma dúvida sobre número, custo ou consequência?
6. Você jogaria mais uma partida agora? O que faria nela?

### Relatório

Um arquivo por rodada, em `docs/estudio/testes/AAAA-MM-DD-usabilidade.md`, com: tabela de resultados por tarefa, lista de achados ordenada por severidade com a evidência entre aspas, o que foi corrigido na hora e o que virou tarefa no backlog com ID. Sem opinião genérica, sem "os usuários gostaram".

## Rotina por sprint

1. Antes de codar: rodar as quatro verificações automáticas e guardar a saída no relatório do sprint.
2. Durante: cada tarefa fechada ganha a prova que a cobre, no `tools/teste_sim.gd` ou no `--autotest`.
3. No fim: uma sessão de usabilidade com uma pessoa só, nas telas que mudaram, mesmo que a rodada completa de cinco fique para o fim do sprint.
4. Antes de fechar: nenhum achado de severidade 4 aberto e nenhuma prova automática falhando.

## Medição de 10/12/2026

Números remedidos depois da peça nova do colono, com os oito portões verdes e árvore limpa. O que
estiver diferente na seção anterior é a medição de 09/12/2026 e vale esta.

- 38 arquivos `.glb`, todos com fonte versionada e 10 fontes aposentadas em
  `ferramentas/forma/_aposentado/`: 24 peças de unidade, 8 de cenário e 6 de construção. As de
  unidade somam 11.980 triângulos e 24.585 vértices, as de cenário 724 e 2.172, as de construção
  1.674 e 3.314.
- A bateria fechou em 13.415 provas e 0 falhas nas 33 suítes. `tools/teste_modelos.gd` subiu de 253
  para 257 provas quando o colono entrou, e o autoteste está em 690 provas e 0 falhas.
- O mapeamento tem 24 peças para 34 unidades: 17 peças desenham uma unidade só e 7 são divididas por
  17 unidades, sendo `arqueiro` com quatro (Arqueiro, Besteiro, Atlatlista, Arqueiro Longo),
  `mosquete` com três (Mosqueteiro, Infantaria, Fuzileiro) e `montado`, `cavalo_leve`, `canhao`,
  `galera` e `veleiro` com duas cada.
- O colono deixou de repetir a peça `civil` do trabalhador em 10/12/2026, a pedido do dono: peça
  própria de 864 triângulos, pau atravessado no ombro direito com rolo de esteira atrás, túnica de
  lã crua e punhos de couro. Commit do dia: peça e mapeamento no mesmo commit, com o portão de
  fontes fechando em 38 arquivos.
- Ficou aberto só o que depende de gente: o veredito do dono sobre o resultado visual e a entrega
  dos briefings no chat da Muse, que o painel do add-on fechado bloqueia. A fila tem oito briefings
  escritos esperando o painel abrir.

## Medição de 10/12/2026, segunda passada

- 39 arquivos `.glb` (24 peças de unidade, 8 de cenário, 6 de construção e o colono, que entrou em 09/12/2026, mais o besteiro, que entrou aqui).
- Peça nova do besteiro: `assets/modelos/besteiro.glb`, 948 triângulos, 0.348 x 0.319 x 0.780, volume 0.0865 dentro do teto de 0.0900. A besta é desenhada em pé na frente do peito, com o arco transversal no alto formando um T e a corda branca em V, porque é o T que separa a besta do arco na tela de jogo.
- O colono trocou de roupa para não se confundir com o trabalhador: túnica marrom-terra, barrete de couro e fivela de bronze, contra o linho claro, a cabeça descoberta e o cajado do trabalhador. A peça foi reconstruída (928 triângulos, volume 0.0858) e o `.glb` regravado.
- Provas: 33 suítes, 13.419 provas, 0 falhas. Autoteste com 690 provas. `tools/teste_modelos.gd` passou de 257 para 261 provas, com a peça do besteiro acrescentada à lista `DE_UNIDADE` e o guarda de arquétipos de 24 para 25 em `scripts/main.gd`.
- Peças próprias: 19 unidades com modelo exclusivo (eram 17 antes do colono e do besteiro). Peças compartilhadas restantes: `arqueiro` para atirador de dardos e arqueiro longo, `mosquete` para infantaria e fuzileiro, `montado` para cavaleiro e cavalaria leve, `cavalo_leve` para hussardo e guarda imperial, `canhao` para bombarda e artilharia, `galera` para trirreme e galera, `veleiro` para caravela e nau.
## Arqueiro longo (10/12/2026, terceira passada)

- `assets/modelos/arqueiro_longo.glb`: 780 triângulos, 0.383 x 0.268 x 0.800, volume 0.0821. É a unidade exclusiva da Inglaterra, que substitui o besteiro (`data/sim/unidades-exclusivas.json`), e até aqui desenhava a peça do arqueiro comum.
- O arco longo aparece com a curva para o lado da câmera e a corda reta entre as pontas, fechando um D com 0.60 de comprimento. A primeira versão curvava para frente e a câmera do jogo via só um bastão reto; o D só aparece quando a curva fica no plano da tela.
- Duas guardas de contagem foram ajustadas com explicação no código: a de `tools/teste_modelos.gd` continua em 22 arquétipos para os 26 ids de `data/sim/unidades.json`, porque o arqueiro longo não é id dessa lista e sim unidade exclusiva, e a de `scripts/main.gd` subiu de 25 para 26, que é a contagem sobre o catálogo inteiro incluindo as exclusivas.
- Provas: 33 suítes, 13.423 provas, 0 falhas, autoteste ok, 40 `.glb` com fonte versionada.
## Atlatlista (10/12/2026, quarta passada)

- `assets/modelos/atlatlista.glb`: 864 triângulos, 0.382 x 0.263 x 0.800, volume 0.0804. O atlatlista é o nome em jogo da unidade exclusiva maia `arqueiro_de_pluma`, que substitui o arqueiro comum e até aqui desenhava o arco dele.
- Desenho: mão na altura do rosto, dardo curto de 0.20 apontando para cima e para frente, ponta de ferro acima da cabeça, duas penas vermelhas atrás da mão e a prancha do arremessador com gancho na base do dardo. Bélico de arremesso sem corda e sem curva, para não repetir a leitura do arco.
- Quatro versões até parar de ler como cajado: dardo de 0.28 atravessava o corpo inteiro, prancha comprida criava uma barra contínua do quadril à cabeça, e o conjunto encostado na cabeça escondia a ponta. O que resolveu foi subir a mão para 0.61, encurtar o dardo e afastar o eixo 0.02 do rosto.
- Provas: 33 suítes, 13.427 provas, 0 falhas, autoteste ok, 41 `.glb` com fonte versionada.
## Fuzileiro (10/12/2026, quinta passada)

- `assets/modelos/fuzileiro.glb`: 836 triângulos, 0.356 x 0.244 x 0.800, volume 0.0695. O fuzileiro é a unidade exclusiva dos Estados Unidos que substitui o mosqueteiro e até aqui desenhava o mesmo mosquete.
- Desenho: casaca azul, calça de linho clara, meia branca, cabeça descoberta com cabelo, duas correias brancas cruzadas no peito com fivela de ouro e o fuzil apoiado no ombro direito: cano escuro quase vertical ao lado da cabeça, boca de ouro e coronha de madeira afinando até o quadril. A leitura é oposta à do mosqueteiro, que carrega o fuzil atravessado no peito com baioneta.
- Primeira versão tinha a coronha como caixa gorda de 0.048 de fundura, que lia como balde ao lado do quadril; a coronha virou seção cônica de 0.030 para 0.016 e o cano afinou para 0.013.
- A prova antiga exigia que mosqueteiro, fuzileiro e infantaria desenhassem o mosquete; ela foi partida em duas, uma para os dois que continuam juntos e outra para o fuzileiro com peça própria.
- Provas: 33 suítes, 13.432 provas, 0 falhas, autoteste ok, 42 `.glb` com fonte versionada.

## Punho e fuzil apoiado (10/12/2026, sexta passada)

O dono olhou dois recortes ampliados do mosqueteiro e do fuzileiro e disse "isso não
anatomicamente correto". O defeito era real e tinha três causas, todas no mesmo ponto:
o ponto onde a mão fecha.

1. **O punho fechava no eixo do antebraço, e não no eixo da peça.** A caixa da mão era
   girada pela direção ombro-mão. Num fuzil quase vertical, o antebraço entra
   perpendicular ao cano, então a caixa cortava o cano de través: a madeira aparecia ao
   lado do punho e a mão lia como bloco encostado, sem pegada. Agora `montar` calcula o
   eixo da peça (diferença entre os dois pontos que a arma devolve, que em quase toda
   arma estão sobre ela) e passa esse eixo para o punho; a caixa ficou mais comprida
   (0.070 no eixo) e mais estreita (0.048 por 0.046), e o polegar atravessa por cima em
   vez de sair para cima.
2. **A coronha do fuzileiro flutuava na altura do quadril.** A peça lia como cacete
   pendurado com a mão apoiada em cima. O fuzil agora descansa no chão: a coronha toca o
   piso ao lado da bota direita, o cano se apoia no ombro e a mão fecha na madeira na
   altura da coxa, que é onde a mão chega com o braço caído. A madeira cobre só o terço
   de baixo, como num fuzil de verdade, e o cano escuro domina o resto.
3. **A coronha do mosquete era uma tábua atravessada no eixo.** Uma caixa de 0.050 de
   fundura girada pelo eixo virava uma tábua solta ao lado da bota, e o cano começava
   acima dela com um vão no meio. Agora é um cone ao longo do eixo, da culatra até 55%
   do comprimento, e a mão de baixo fecha na madeira.

Como a regra do punho é compartilhada, as catorze peças de infantaria foram refeitas com
o mesmo script: 42 `.glb`, 28 peças de unidade com fonte versionada, 15.428 triângulos
no total. Contagem por peça depois da passada: guerreiro 1012, espadachim 1032,
legião 1072, piqueiro 964, batedor 844, fundibulário 832, besteiro 948, atlatlista 864,
arqueiro longo 780, arqueiro 840, civil 816, colono 928, mosquete 952 (era 944),
fuzileiro 828 (era 836). Nenhuma peça passou do teto de volume 0.0900: a maior é o
guerreiro com 0.0878.

Prova: 33 suítes, 13.432 provas, 0 falhas; autoteste ok; peças de modelo 274 provas,
0 falhas; travessões 0.

### O portão da silhueta, 4e

`python ferramentas/silhuetas.py --portao` projeta as catorze peças de infantaria em duas vistas e
mede cada par nas duas. A frontal é o plano X por Y: X é a largura e Y é a altura, que é o eixo de
cima no glTF. A segunda é a inclinação de 52 graus, que é o `pitch_deg` -52 de
`scripts/camera_rig.gd` e portanto a vista que o jogador vê no mapa: a conta sai do eixo de cima
daquela câmera, `v = y * cos(52) - z * sin(52)` com `u = x`, então a profundidade entra comprimida
na vertical. Cada vista normaliza a altura para 40 pixels, apoia os pés no fundo de uma tela de 48,
rasteriza os triângulos e compara as máscaras pixel a pixel. `nucleo` é o que todas têm em comum e
`assinatura` é o que sobra de cada uma, calculados vista por vista.

Reprova com código 1 quando alguma assinatura fica abaixo de 12 % da área em qualquer das duas
vistas, porque a peça deixou de ter identidade própria; quando duas assinaturas se contêm em 0.80 ou
mais e têm IoU de 0.80 ou mais em qualquer vista, porque viram a mesma peça a 40 pixels; e quando um
par cai na faixa de alerta, que é IoU de 0.75 ou mais, sem estar na lista `EXCECOES` do script com o
valor medido. A lista é piso, não passe livre: subiu o IoU acima do valor registrado, o portão
reprova.

Os 40 pixels não são escolha: é o tamanho em que a unidade aparece na câmera de jogo, e acima disso
qualquer peça parece boa. A vista frontal é X por Y, e não X-Z: a primeira versão do medidor
projetava em Z e lia a peça deitada, porque o glTF exporta com Y para cima, e ler o plano X-Z daria
a profundidade da peça como se fosse altura.

Medido em 10/12/2026, com a vista frontal só: 14 peças, núcleo de 99 pixels, 0 pares de mesma peça,
0 falhas. O caso que ele pegou foi o legião contra o espadachim, com 0.931 de sobreposição e IoU de
0.812: os dois eram escudo à esquerda e haste fina à direita. O conserto foi a pica do legião
plantar em diagonal.

Medido em 11/12/2026, com as duas vistas e o portão novo: 14 peças, núcleo de 96 pixels na frontal
e 209 na de 52 graus, 0 pares de mesma peça nas duas vistas e 2 pares na faixa de alerta, os dois
registrados em `EXCECOES` com o valor medido: batedor e colono com IoU 0.792 na frontal e 0.631 a 52
graus, e atlatlista e fundibulario com 0.725 na frontal e 0.775 a 52 graus. A prova de que o portão
pega regressão: o batedor com 5 % de deformação em Y, num `.glb` de teste fora do repositório,
reprova com 0.947 de contenção e 0.801 de IoU na frontal, onde vira mesma peça, e com 0.640 contra
0.631 registrado a 52 graus. A mesma peça deformada 5 % em Z reprova só na inclinação, com 0.639
contra 0.631, que é o caso que a medição frontal não via.

O mesmo `soldadinho.py` imprime, a cada peça gerada, `ALCANCE OMBRO MAO` com as duas mãos,
`MAO FORA DE ALCANCE`, que tem de sair vazio, e `FORA DO VOLUME`, que tem de sair vazio. O teto de
alcance é 0.215, soma de `OSSO_BRACO` 0.100 com `OSSO_ANTEBRACO` 0.115, e o teto de volume é 0.0900
para a caixa alinhada aos eixos. Esses dois são lidos na saída do build, não são portão: quem mexe na
peça confere a tabela.

Prova da rodada: 14 peças regeradas, a maior empunhadura a 0.213, o maior volume em 0.0896, o maior
custo em 1.096 triângulos, 275 provas de modelo com 0 falhas e a silhueta em 0 falhas.

### A clava do guerreiro e a prancha do atlatlista, provas

Medido em 10/12/2026, depois da rodada da clava e da prancha: guerreiro 0.453 por 0.247 por 0.800
de caixa, volume 0.0897, 1024 triângulos; atlatlista 0.391 por 0.265 por 0.800, volume 0.0829, 864
triângulos. As 28 peças de unidade passam a somar 15.780 triângulos e 32.115 vértices.

O primeiro corte da clava deu volume 0.0901, acima do teto de 0.0900, e o próprio construtor
imprimiu FORA DO VOLUME no build, antes de qualquer suíte. Foi o raio da cabeça caindo de 0.042
para 0.040 que fechou em 0.0897. A lição é a mesma da rodada 38: a lei de volume mede a caixa
alinhada aos eixos, então qualquer peça que cresce para fora cobra a conta na hora.

O medidor de silhueta seguiu verde depois das duas peças novas: 14 peças, núcleo de 99 px, 0 pares
de mesma peça, 0 falhas.

A pose da besta, medida às 16:40 do mesmo dia: besteiro com 0.292 por 0.343 por 0.780 de caixa,
volume 0.0781 e 968 triângulos. Com o fuste em diagonal e as hastes fora da silhueta do corpo, o
núcleo do medidor caiu de 99 para 96 pixels e o portão seguiu com 0 pares de mesma peça e 0 falhas.

### A partida nova com seis slots, a cortina e o minimapa (10/12/2026, rodada 76)

Três telas mudaram no mesmo pedido, e cada uma tem prova própria:

- **`tools/teste_escolha.gd`**: 320 provas em zero falha. Cobre os seis slots, os estados
  (`VOCÊ`, `IA`, `LIVRE`, `FECHADO`), o slot ativo mandando na coluna das nações, a vaga que fecha
  pela linha do sorteio e reabre pela nação clicada, a recusa de começar sem adversária com o
  motivo escrito na coluna, o teto do mapa pequeno com os slots 5 e 6 fechados, e a nação do
  jogador saindo da vaga de IA com a vaga recomposta. O `TOTAL_ESPERADO` desceu de 330 para 320
  porque as provas do rival único saíram.
- **`--autotest` (bateria de cena, com janela)**: 744 provas em zero falha, uma a mais que as 743
  da rodada anterior, e a diferença é exatamente a prova nova da largura. As provas novas abrem
  a tela pelo menu e medem, na ordem: seis linhas, slot 1 ativo, o sorteio no slot 1, as nações e
  os `IA` das cinco vagas, a sua nação no slot 1, a vaga que fecha e reabre, a recusa sem
  adversária, o mapa pequeno com três vagas sentadas, a semente digitada, o `Começar`, a cortina
  visível por menos de 600 quadros e escondida depois, o minimapa de 280x190 a 20 pixels das duas
  bordas, com a largura igual à do botão de turno e o botão pousando 8 pixels acima dele, e o
  clique no minimapa levando a câmera para a casa `(3, 2)`. A prova da largura nasceu nesta rodada:
  compara a largura do minimapa com a do botão, e não só a caixa do minimapa com o número escrito.
  Fecha com quatro donos no mapa pequeno: o jogador e três adversárias. A contagem da rodada 76 é
  744; a de hoje é 748 provas em zero falha, medida em 11/12/2026 e registrada no fim deste arquivo.
- **`tools/teste_acessibilidade.gd`**: 713 provas em zero falha. O contrato de contagem pegou um
  defeito de montagem desta rodada: `montar()` chamava `_botao_turno(raiz)` duas vezes, e o HUD
  nascia com dois botões de próximo turno empilhados no mesmo pixel, os dois ligados em
  `pedido_turno`. A suíte contou 716 e falhou por um botão a mais, que é três provas em
  `_conferir_alvos`; tirada a chamada repetida, voltou a 713. Nenhuma captura mostraria o defeito,
  porque as duas caixas caem no mesmo lugar.
- **Capturas**: `build/escolha_slots.png`, `build/carregando.png` e `build/minimapa.png`, todas
  3440x1440 pela janela, não pelo modo headless.

O que a bateria não via do minimapa na rodada 76: a camada de recurso, o custo de movimento, a água
doce e a marca de cidade ociosa não existiam, então não havia o que provar, e não havia prova de
`sem_nevoa` porque o minimapa o ignorava. A suíte de 11/12/2026, registrada no fim deste arquivo,
cobre o custo, a cidade ociosa, o interruptor de névoa e a caixa fixa; continuam fora a camada de
recurso e a água doce, e o mapa de calor ficou de fora por decisão.

## Estabilidade e entrega (10/12/2026, rodada 73)

O dono saiu às 18h20 e pediu duas coisas para a volta: uma versão estável para jogar e um pacote para
mandar ao amigo. A frente do turno, então, não foi arte: foi o que podia perder a partida dele.

1. **A gravação truncava o único save.** `Salvar.gravar` abria `user://partida.json` em
   `FileAccess.WRITE`, que trunca o arquivo no instante da abertura, e só depois escrevia. Uma falha
   no meio (disco cheio, antivírus segurando o arquivo, processo morto) deixava o save pela metade e
   `ler` passava a recusá-lo para sempre, sem segunda via: o caminho do save é um só. Agora o texto
   nasce em `<caminho>.tmp`, é conferido por `get_error()` depois do `store_string`, e só então entra
   no lugar do save por duas renomeações, com o anterior virando `<caminho>.bak`. Se a troca falhar, o
   `.bak` volta ao lugar do save, então o pior caso é perder a gravação nova, nunca a partida que já
   estava no disco. `tools/teste_salvar.gd` passou de 397 para 415 provas provando o contrato inteiro:
   a primeira gravação não inventa cópia, a segunda deixa a cópia com o turno anterior inteiro e
   legível, a terceira troca a cópia, nenhuma deixa `.tmp` para trás, a provisória bloqueada por uma
   pasta de mesmo nome faz `gravar` responder `ok` falso com o save do jogador intacto, e `listar` não
   mostra nem `.bak` nem `.tmp`. Ver [10-salvar-carregar](10-salvar-carregar.md).
2. **Fechar a janela custava tudo desde o último F5.** O X da janela e o Sair do menu agora gravam a
   partida viva antes de fechar (`NOTIFICATION_WM_CLOSE_REQUEST` com `auto_accept_quit` desligado, e
   `_salvar_ao_sair` nos dois caminhos). Execução de prova, medição e captura não grava: a flag
   `em_prova` marca essas execuções, senão o autoteste e a captura por `--shot` passariam por cima do
   save do jogador com uma partida sintética.
3. **O pacote para o amigo.** `docs/como-jogar.md` (135 linhas) é o guia de quem vai jogar, escrito a
   partir do código e não do README velho: controles conferidos função por função, o WASD que o README
   ainda anuncia não existe (as letras são teclas de comando), as condições de vitória com o número de
   cada uma, e no fim o que o jogo não tem, para o amigo não procurar. `ferramentas/embalar.ps1` monta
   `build/pacote/CivProto-<data>/` com o executável, o guia como `LEIA-ME.md` e as licenças das fontes,
   e comprime em zip do lado de fora; recusa data fora de `aaaammdd`, avisa quando o executável está
   menor que 20 MB e não apaga pasta fora de `build/pacote`.
4. **Quatro riscos ficaram registrados, não corrigidos.** A auditoria de leitura achou o turno da IA
   quadrático na thread principal, a carga que troca a simulação antes de poder falhar, o tipo
   confiado na leitura do retrato e a falta de gravação por turno. Estão em
   [05-backlog](05-backlog.md), seção "Ainda não existe", com o caminho de correção de cada um.

Medição da rodada, com a árvore final: portões 1 a 5 verdes, **33 suítes, 13.451 provas, 0 falhas**,
`--autotest` com **690 provas ok e 0 falhas**, mortos 0, refs 82 arquivos e 0 referências quebradas,
fontes 42 de 42, travessões 303 arquivos e 0 achados, silhuetas 14 peças e 0 falhas, `validar.cmd` com
0 aviso. O executável exportado, 117.906.728 bytes (112,4 MB), abriu em janela sobre Vulkan 1.4.359 e
gravou o quadro de prova com `erro=0`. O zip do pacote ficou em 43,8 MB.

Medição da rodada 74, em 10/12/2026, com a árvore da placa da cidade: portões 1 a 5 verdes, **33
suítes, 13.467 provas, 0 falhas**, `--autotest` com **706 provas ok e 0 falhas**, mortos 0 com 1.231
constantes de arquivo, refs 83 arquivos e 0 referências quebradas, fontes 42 de 42 e 0 problema,
travessões 304 arquivos e 0 achados, silhuetas 14 peças e 0 falhas, `validar.cmd` com 0 aviso. A
única suíte que ficou vermelha no meio da rodada foi `teste_sim`, porque a prova da casa ocupada
tinha sido escrita antes da lei que deixa militar e civil dividirem a casa; ela foi reescrita para a
lei nova e a guarda subiu de 862 para 868.

## Minimapa com três camadas (11/12/2026)

- **Suíte nova.** `tools/teste_minimapa.gd` entra no `rodar_testes.cmd` com 35 provas em zero falha
  e imprime `RESULTADO: TESTE DO MINIMAPA OK`. O runner passou de 33 para **34 suítes**, todas
  verdes, e a rodada fechou com 626 linhas de log. A suíte cobre o contrato que a imagem do
  minimapa consome: a tinta de cada degrau de custo de movimento e a ordem de escurecimento entre
  os degraus, a casa intransponível com o traço da diagonal, a cidade sem fila pintada de âmbar, o
  interruptor de névoa com a contagem de imagens e a caixa fixa de 280 por 190.
- **Bateria de cena.** O `--autotest` fechou em **748 provas em zero falha**, quatro a mais que as
  744 da rodada 76. O passo novo prova que `sem_nevoa_ligado()` começa falso, que
  `definir_sem_nevoa(true)` responde verdadeiro e refaz a imagem, com a versão de 20 para 21, e que
  desligar devolve falso.
- **Onde está o desenho medido.** As bandas de custo e o quadrado âmbar não saem desta suíte, que
  não desenha pixel: saem do recorte do minimapa na captura de 3440x1440, e a conta e a imagem dos
  três painéis estão em [36-interface-estado](36-interface-estado.md) e em
  `build/minimapa_antes_depois.png`.

## Rodada 77, os medidores e os portões (11/12/2026)

Seis frentes entraram na mesma árvore e, com elas, quatro medidores novos e um portão único. O que
importa para quem lê esta nota é a diferença entre três coisas que costumam ser confundidas: prova
que passa, portão que reprova de verdade e medidor que mede o que diz medir. Esta rodada achou dois
casos em que a segunda e a terceira não valiam.

**Números da árvore final.** 34 suítes e **13.700 provas com 0 falhas** (`suites com falha: 0`,
código de saída 0), `--autotest` com **748 provas ok e 0 falhas**, e os sete portões de
`tools/portoes.ps1` com código 0 e `RESULTADO: ok`, espelho em `build/portoes.txt`.

**Os medidores.** Cada um responde uma pergunta que a bateria não responde, porque custa tempo de
relógio e precisa de janela de verdade.

| medidor | pergunta | medida de hoje | orçamento |
|---|---|---|---|
| `tools/medir_turno.gd` | quanto custa um turno com seis povos | p50 393,00 ms, p95 1.385,54 ms | p95 de 100 ms, não atingido |
| `tools/medir_salvar.gd` | quanto custa gravar o autosave | p50 8,27 ms, p95 10,38 ms | p95 de 30 ms, passou |
| `tools/medir_escala.gd` | a tela estica sem quebrar o cartão | 0 falhas em nove resoluções | 0 falhas |
| `tools/medir_leitura.gd` | a base se lê a 40 px de altura | 38 provas, 0 falhas | todas as provas |
| `tools/prova_autosave.gd` | o autosave volta depois de morte brusca | turno 21, 11.596 bytes, assinatura igual | assinatura igual |

O `medir_turno` imprime também uma assinatura de estado a cada dez turnos. É ela que autoriza dizer
que uma poda não mudou o jogo: a assinatura tem de sair igual antes e depois, e saiu nas quatro
conferências registradas na nota 61.

**O portão que reprovava por acidente.** Na primeira rodada real, o 4e caiu com código 0 do script:
o portão procurava o marcador `silhuetas:.*0 falhas` e o script escreve `falhas: 0`. O teste de
injeção não pegava porque a fixture repetia o texto do comentário em vez da linha que o processo
imprime. Duas coisas foram consertadas: o 4e passou a exigir as duas linhas reais, com o `falhas: 0`
literal e a faixa de alerta presa em 2, e o runner ganhou o `-SimularFixture`, que injeta o texto
copiado de um log de verdade. O teste de injeção foi de 26 para **28 casos, 28 verdes**. A lição
vale para todo portão futuro: fixture inventada prova a regex, não o gate.

**O medidor que media zero.** O `medir_leitura` reprovou na primeira rodada com 24 falhas e área de
0,0 px em todas as sete classes, enquanto acertava a calibração da câmera, a contagem de triângulos
e os seis donos. O defeito estava na rasterização da máscara: `px` já era índice de pixel e o ponto
de amostra dividia por `AMOSTRAS` outra vez, então a face (0 a 98 px) era comparada com um ponto de
0 a 24,5 px, e as dezesseis sub-amostras de um mesmo pixel caíam todas no mesmo lugar. Corrigido, e
com a pegada separada do aro do prato, as 38 provas fecharam: pegada do guerreiro em 1.531,4 px²,
pior Jaccard em 0,332 e pior variação de área sob giro em 0,65 por cento, contra teto de 2.

**A prova que dependia da máquina.** O `--autotest` reprovou uma vez em `o cursor vira mao durante o
arrasto`, com 747 provas ok e 1 falha, e passou na repetição com 748 e 0 falhas. A causa era a
espera de 8 quadros entre o evento de arrasto e a leitura da forma do cursor, curta demais com a
máquina ocupada. A espera passou a 40 quadros com um reenvio do movimento antes de reprovar, e a
asserção final ficou igual ou mais forte. Repetir a bateria inteira para investigar isso custou 18
minutos, e é a única repetição legítima desta nota: houve mudança de código no meio.

## Rodada 78, as treze ressalvas do dono (13/12/2026)

A rodada que atendeu às treze ressalvas de [94-ressalvas-do-dono](94-ressalvas-do-dono.md) mexeu em
regra de turno, então a nota guarda os números com que a árvore fechou, medidos no mesmo dia.

**Números da árvore final.** 50 suítes e **15.297 provas com 0 falhas** (`suites com falha: 0`,
código de saída 0), `--autotest` com **901 provas ok e 0 falhas**, e os portões de
`tools/portoes.ps1` com código 0 e `RESULTADO: ok`: 1 suítes, 2 estado, 3 autoteste, 4b refs,
4c fontes, 4d travessões, 4e silhuetas e 5 validar, com espelho em `build/portoes.txt`. Eram
15.286 na entrega das ressalvas; as dez provas a mais são da faixa nova, na madrugada de
14/12/2026 (ver [96-a-hud-depois-do-rework](96-a-hud-depois-do-rework.md), §11), e a última é a
conferência da lista de produção da IA contra a da tela, do mesmo dia (ver
[97-a-lista-de-producao-sai-pronta-por-dono](97-a-lista-de-producao-sai-pronta-por-dono.md), §3).

**As duas travas de assinatura.** As ressalvas 2, 6, 9, 11 e 12 mexem no turno, e as duas tabelas
foram regeradas na mesma rodada, cada uma com o motivo no cabeçalho: `build/assinaturas_base.txt`
(540 turnos) e `tools/assinaturas_estado.txt` (20 pontos em 200 turnos). A equivalência fechou em
540 de 540 turnos, 0 divergentes, e o portão 2 confere isso a cada rodada.

**A prova que nasceu de uma reclamação de tela.** A ressalva 10 ("não achei uma forma de pedir paz")
exigiu seis provas novas em `tools/teste_diplomacia.gd`, de 1.282 para 1.288. Elas fixam o que a
tela promete: com a opinião em 42 a branda já assina e o normal ainda recusa, e a linha de recusa
precisa citar a barra do nível (55) e não só o preço da mesa (30). A conta que sobrou em aberto está
na nota 94: no normal chegar à paz custa uns quatro tributos de 15 de ouro.

**Dois defeitos de HUD que só a captura mostrou.** A placa da vez saía com o dobro do tamanho porque
`set_anchors_preset` troca as âncoras e mantém os deslocamentos, e depois ela encostava no cartão de
ocupação. Os dois apareceram na imagem de `--shot=`, não em prova de unidade: o teste media a
posição da caixa, não o tamanho do fundo dentro dela.

**O custo do turno continua fora do orçamento.** A medição de 44x30 com semente 20261211 deu p50
101,70 ms, p95 136,76 ms e máximo 166,96 ms, contra o alvo de p95 abaixo de 100 ms. É a mesma lacuna
conhecida das rodadas anteriores. Esta rodada não refez a comparação antes e depois com a mesma
semente em duas árvores, então não afirma que o custo ficou igual: afirma só o número de hoje.

## Rodada 79, a partida inteira de ponta a ponta (14/12/2026)

A lacuna que faltava na lista conhecida era a partida inteira, do turno 1 ao painel de fim, até a
vitória e até a derrota. Entrou `tools/teste_partida_completa.gd`, 41 provas em 13 s sem tela, que
joga duas partidas de 24x18 com a IA comandando os dois lados e confere o fim pela regra de verdade
e o painel que a HUD desenha. O detalhe está em
[98-a-partida-inteira-ate-o-painel-de-fim](98-a-partida-inteira-ate-o-painel-de-fim.md).

**Números da árvore.** 51 suítes e **15.338 provas com 0 falhas**, `--autotest` com 901 provas ok e
0 falhas, e os oito portões com `RESULTADO: ok`. Eram 15.297 provas na rodada 78; as 41 a mais são
da suíte nova.

**A primeira versão da suíte provava a ordem errada do turno.** Ela dava a ordem do jogador depois
dos rivais, dentro do mesmo turno. Na ordem do jogo (jogador decide, aperta N, o rival joga no turno
seguinte) a semente 7 fecha por ciência no turno 130; na ordem errada ela fechava por cultura no
turno 105. A prova passava dos dois jeitos, e é isso que faz a diferença: uma fixação em cima da
ordem errada documentaria uma partida que o jogo não joga.

**A última linha da rodada 78 envelheceu na mesma madrugada.** O p95 do turno, 136,76 ms naquela
medição, caiu para 86,02 ms no par de execuções e 89,04 ms na mediana de dez corridas com o corte de
[97](97-a-lista-de-producao-sai-pronta-por-dono.md), abaixo do alvo de 100 ms, com 11 ms de folga.

## Rodada 80, a partida inteira no mapa grande (14/12/2026)

A rodada 79 deixou uma lacuna escrita na própria nota: a partida inteira só provava dois donos num
mapa de `24x18`. Entraram mais duas partidas em `tools/teste_partida_completa.gd`, agora no mapa
da cena (`34x24`) com os seis donos que o mapa comporta, uma até a vitória e outra até a derrota.
A suíte foi de 41 para 65 provas e de 13 s para 24 s.

As sementes foram medidas antes de virar prova: a `14` fecha em vitória do jogador no turno 89 e a
`7` em derrota no turno 88, as duas por ciência e antes do limite de 300 turnos. A semente `7`
fecha em vitória no mapa pequeno e em derrota no grande, o que é bom sinal: o tamanho do mapa muda a
partida, e a suíte não está repetindo o mesmo caminho.

A prova mais direta de que os seis jogaram é o passo por dono. Depois do `avancar_turno()` a lista
`passos_do_turno` fica com o turno recém-fechado, um passo por dono, na ordem em que o turno rodou,
e o passo do jogador entra por último. Nos quatro primeiros turnos da semente 14 a lista veio
`[1, 2, 3, 4, 5, 0]` em todos eles, o que também fecha a ordem do turno que a rodada 79 tinha
provado por outro caminho.

A captura da tela também foi refeita nessa partida, pela cena do jogo: `TURNO 90/300`, painel com
`Você venceu por ciência`, `Legado você 1822 · outro povo 591`, `Ciência 14 de 14 · Cultura 5 de
5`. A imagem ficou em `docs/estudio/telas/fim-jogado-vitoria-grande.png`, com o recorte do painel
ao lado. O detalhe da nota 98 sobre o cartão de pesquisa vazio vale para essa imagem também.

**Números da árvore.** 51 suítes e **15.362 provas com 0 falhas**, `--autotest` com 901 provas ok
e 0 falhas, e os oito portões com `RESULTADO: ok`. Eram 15.338 provas na rodada 79; as 24 a mais
são do bloco de mapa grande.

## Rodada 81, o save no meio (14/12/2026)

A última lacuna da partida inteira era o F5 e o F9: a suíte jogava do turno 1 ao fim numa sessão só,
sem passar pelo arquivo. Entrou `_conferir_save_no_meio`, que salva a partida no turno 41 pelo mesmo
`SalvarScript` do `main`, lê de volta, monta um `Jogo` novo pelo `carregar_retrato` e continua as duas
partidas, a que nunca parou e a que foi salva, até o fim. A suíte foi de 65 para 80 provas e de 24 s
para 30 s.

A prova que mais pesa é a assinatura: no instante do save, a partida carregada assina exatamente o que
a partida sem parar assinava, 5.340 caracteres cobrindo mapa, ouro, ciência e cultura de cada dono,
políticas, doutrinas, era dourada, grandes pessoas, tecnologias, melhorias, cidades, unidades e
acampamentos. Depois, as duas terminam em vitória no mesmo turno (90 turnos depois do save, 130 no
total), com o mesmo motivo e o mesmo vencedor.

O arquivo da prova é `user://teste_save_no_meio.json`, apagado no fim. Os seis arquivos do dono em
`%APPDATA%\Godot\app_userdata\Civ Proto` saíram byte por byte iguais à cópia de `build/save_backup`
depois da rodada, que é o cuidado da seção 6 da nota 98.

**Achado, e não foi consertado nesta rodada.** A lista de eventos da partida carregada ganha 3 ou 4
entradas repetidas, e perde uma: numa sonda de 106 turnos ela terminou com 690 eventos contra 687 da
que nunca parou, com três avisos de teto de unidades e uma linha de missão de cidade-estado repetidos
no turno seguinte ao save. A causa é a memória do aviso já dado, que não vai no retrato; o estado do
jogo, tirado o contador `eventos=`, sai idêntico. Consertar significa guardar essa marca no save, o
que muda o formato do arquivo, então ficou anotado para o dono decidir.

**Números da árvore.** 51 suítes e **15.377 provas com 0 falhas**, `--autotest` com 901 provas ok
e 0 falhas, e os oito portões com `RESULTADO: ok`. Eram 15.362 provas na rodada 80; as 15 a mais são
do bloco de save no meio.

## Rodada 82, um cartão por vez (14/12/2026)

A fatia 2 do doc 96: cidade, casa, cartão da unidade e prévia do combate disputavam o mesmo canto e
podiam aparecer juntos. Entrou `_conferir_um_cartao_por_vez`, que monta o HUD numa cena headless e
mede a regra nos cinco estados: só unidade, unidade e prévia, unidade e cidade, unidade e casa, e
prévia com a cidade aberta. A suíte de acessibilidade foi de 841 para 861 provas e a de título de
304 para 310, com a cadeia de teclado provando o Esc que fecha o painel e devolve o cartão.

**O erro que o portão 3 pegou, e não era do teste.** A primeira versão fez o que o §4 pede ao pé da
letra: a prévia ocupava o lugar do cartão da unidade, com o número do combate no lugar das ações. O
autoteste reprovou com 898 provas de 901, e as três que faltaram eram as da rota cancelada. A sonda
impressa no instante do clique mostrou `cartao=previa vis=false`: a prévia já estava na tela e o
cartão estava escondido, então o botão Parar não existia mais embaixo do ponteiro e a ordem nunca
saía. O `main` segura a prévia na tela depois que o ponteiro sai do inimigo, de propósito, para o
jogador levar o número até o botão; com a prévia no lugar das ações, esse mesmo comportamento tirava
as ações do mapa. A correção separou as duas coisas: a prévia é uma faixa de 380 x 150 com o mesmo
pé do cartão em 884 e 16 px à direita dele, e o cartão fica com os cinco botões. Acima do cartão não
cabia: o painel do progresso ocupa 16..376 por 468..579, medido na captura do turno 2, e uma faixa
acima do cartão (532..682) bateria nele em 47 px.

**A prova de tela.** `docs/estudio/telas/T7-previa-antes-depois.png` mostra a prévia sozinha e o
cartão escondido em cima, e os dois lado a lado com os cinco botões embaixo. A dupla da cidade,
`T7-cidade-antes-depois.png`, foi refeita com o painel aberto e o cartão atrás, e o painel sozinho
depois. As duas saem da mesma partida, do mesmo turno 2 e da mesma semente 7, pelo script
descartável `build/captura_cartao_unico.gd`.

**Os saves do dono.** As capturas e as suítes escrevem em `user://`, e desta vez o `autosave.json`
do dono voltou com 14.459 bytes no lugar dos 202.646. Os seis arquivos foram restaurados de
`build/save_backup` e conferidos por sha256: `autosave.json`, `autosave.json.bak`,
`partida.json`, `partida.json.bak`, `partida.json.dono` e `partida.json.bak.dono`, os seis
byte por byte iguais ao backup.

**Números da árvore.** 51 suítes e **15.403 provas com 0 falhas**, `--autotest` com 901 provas ok e 0
falhas, e os oito portões com `RESULTADO: ok`. Eram 15.377 provas na rodada 81; as 26 a mais são das
duas suítes do cartão único, 20 na de acessibilidade e 6 na de título.

## Rodada 83, os avisos em fila (14/12/2026)

A fatia 3 do doc 96: o teto de três avisos empurrava o quarto para fora e o jogador perdia a nota sem
saber que ela existiu. Agora a coluna guarda três na tela e o resto numa fila, com o contador «+N» em
âmbar embaixo dela. Entrou `_conferir_fila_de_avisos`, que monta o HUD headless, dispara sete avisos
no mesmo turno e mede: três cartões na tela, fila de quatro, «+4», os textos e a ordem dos dois lados,
o contador 8 px abaixo do último cartão, o relógio de cada cartão, a fila andando depois de uma
expiração, o clique direito puxando quem espera e a limpeza zerando tudo. A suíte de acessibilidade
foi de 861 para 884 provas e a de título de 310 para 317.

**A fila pelo lado errado, e o que o portão 3 pegou.** A primeira regra foi primeiro a entrar,
primeiro a sair: do quarto aviso em diante o novo ia para a fila e a tela ficava com os três mais
antigos. A suíte de acessibilidade passou inteira, porque as contagens fechavam e ninguém tinha
perguntado qual dos três estava na tela. O autoteste reprovou com `achou proibido [AUTOTEST FALHOU]`;
provas 875 < 901, e as 26 asserções eram todas a mesma queixa numa ação diferente: o aviso é a
resposta da ação que o jogador acabou de fazer, e aviso que nasce na fila deixa a ação sem resposta.
A regra que ficou: o mais novo entra na tela, o mais antigo é que espera. A fila devolve quem espera
no pé da coluna quando um dos três expira.

**A prova de tela.** `docs/estudio/telas/T8-avisos-antes-depois.png`, 424 x 488, o mesmo recorte do
canto superior direito com o antes em cima e o depois embaixo, os mesmos sete textos e nenhuma partida
rodando: só a HUD sobre o fundo do tema. As duas metades mostram as mesmas três notas, porque o teto
de três sempre mostrou as últimas que chegaram; o que a metade de baixo acrescenta é o «+4». Saiu de
`build/captura_fatia3_avisos.gd`, que desenha o HUD de `f362bcd` ao lado do de agora no mesmo processo
e na mesma janela de 1600 x 900.

**Os saves do dono.** Conferidos por sha256 contra `build/save_backup` depois dos portões, os seis
byte por byte iguais: `autosave.json` 202.646, `autosave.json.bak` 201.121, `partida.json` 202.646,
`partida.json.bak` 11.088, `partida.json.bak.dono` 13.985 e `partida.json.dono` 14.029.

**Números da árvore.** 51 suítes e **15.433 provas com 0 falhas**, `--autotest` com 901 provas ok e 0
falhas, e os oito portões com `RESULTADO: ok`. Eram 15.403 provas na rodada 82; as 30 a mais são das
duas suítes dos avisos, 23 na de acessibilidade e 7 na de título.

## Rodada 84, o texto que não vaza (14/12/2026)

A fatia 4 do doc 96: o texto dos cartões crescia sem teto e, quando o desenho cortava, a frase
sumia sem o jogador ter como lê-la. Agora o texto de cartão passa por `_por_texto`, com reticências
e a frase inteira na dica, teto de linhas por tipo de texto e teto de altura no cartão. Entraram
`_conferir_texto_que_nao_vaza`, com 49 provas, e `_conferir_dica_do_ponteiro`, com 16 provas em
execução e uma de falha para a linha de opção que não montar. A suíte de acessibilidade foi de 884
para 949 provas e a de título de 317 para 330.

**O que a prova mede.** O painel da cidade recebe um nome de 68 letras, acima do limite de 24 da
simulação e que o campo de renomear aceita porque não tem `max_length`: o texto e a dica chegam
inteiros, o corte fica só no desenho de uma linha e nenhum rótulo sai do painel. A linha de
informações, que já tinha dica e não recebia o ponteiro, passa a abri-la; o ouro em dia recupera
"Ouro no tesouro, e o saldo que sobra por turno", que o ramo `else` de `atualizar` zerava. Na linha
de opção "Universidade de Oxford", nome e detalhe seguem `IGNORE`, a dica vai para o botão que a
contém na ordem nome e detalhe, e o realce e o clique continuam valendo na linha inteira. A promessa
de 149 letras cabe em duas linhas; a de 299 quebra e mostra duas, com o bloco de baixo subindo
junto. O progresso de nove linhas mostra quatro e para em 132 px; o motivo do fim de 1.079 letras
mostra sete linhas em 148 px, dentro do cartão de 520 x 340. Casa, unidade, pesquisa, prévia, fila,
aviso do turno e diplomacia entram na mesma regra.

**A dica é a nativa do Godot.** A caixa flutuante própria da HUD, aposentada no rework, não
voltou. O que a fatia usa é o `tooltip_text` nativo, que só abre com o ponteiro parado sobre o
controle e não quebra linha. Para ele não morrer calado, o rótulo solto aceita o ponteiro e o
rótulo dentro de botão entrega a dica ao botão. A varredura confere esses rótulos em menu, cidade,
diplomacia, fim, tutorial e barra do topo, em dia e em dívida: 16 provas rodam, e a 17ª é o ramo de
falha da linha de opção que não montar. A prova de tela mostra a dica aberta só no nome da cidade.

**A prova de teclado.** `tools/teste_titulo.gd`, 330 provas, 13 novas: nenhum rótulo com dica do
painel da cidade entra na ordem do Tab; o botão da linha segue `FOCUS_ALL` e aceita o ponteiro; o
foco chega nele; Enter dá exatamente um `pedido_produzir`; a simulação responde "Produção
recusada"; F10 com o painel aberto abre o menu e o painel sai de cena; Esc fecha o menu.

**A prova de tela.** Duas duplas em `docs/estudio/telas/`, com o HUD de antes da fatia e o de agora
no mesmo processo e na mesma janela de 1600 x 900, montadas por `build/montar_t9.py`.
`T9-nome-cidade-antes-depois.png`, 820 x 768: antes o nome cortava em "Piedras Negras do Sul, a
cid..." sem dica; depois o ponteiro parado no nome abre a dica nativa, de 534 px, à esquerda dele.
`T9-fim-antes-depois.png`, 820 x 1128: antes o motivo descia até y 791, 171 px abaixo do fundo do
cartão em 620, por cima de "Nova partida"; depois para em sete linhas, com reticências, dentro dos
148 px da caixa.

**O que ficou de fora.** A dica nativa não quebra linha: a frase inteira está nela, provada por
igualdade de texto, mas um motivo de 1.079 letras abriria numa caixa muito larga; a imagem prova a
dica só no nome da cidade. Ficaram fora do corte os rótulos de tela cheia: a árvore de tecnologia,
a tela de liderança e os textos corridos da diplomacia, que não são cartão. O reflow do cartão
único em 360 px, a prévia dentro dele, o save, o desgaste de guerra e os preços da paz seguem
reservados ao dono.

**Os saves do dono.** Conferidos por sha256 contra `build/save_backup` depois dos portões, os seis
byte por byte iguais: `autosave.json` 202.646, `autosave.json.bak` 201.121, `partida.json` 202.646,
`partida.json.bak` 11.088, `partida.json.bak.dono` 13.985 e `partida.json.dono` 14.029.

**Números da árvore.** 51 suítes e **15.511 provas com 0 falhas**, `--autotest` com 901 provas ok e
0 falhas, e os oito portões com `RESULTADO: ok`. Eram 15.433 provas na rodada 83; as 78 a mais são
da fatia: 65 na suíte de acessibilidade e 13 na de título.

## Rodada 85, a busca nos atalhos (14/12/2026)

A fatia 5 do doc 96: o F1 abria um cartão fixo de 25 atalhos, sem campo, sem contador e sem aceitar
outra lista, e a régua pedia busca quando a lista passar de 30 linhas. Agora `montar_atalhos` recebe
a lista que o painel vai desenhar: até 30 linhas o cartão é o de sempre, 672 x 420 em duas colunas;
da 31ª em diante ele alarga para 980, abre o campo «Buscar por tecla ou ação», o contador «N de M»,
a frase de vazio e três colunas de linhas. Entraram 23 provas em `_conferir_busca_dos_atalhos` e 18
no autoteste, em `_autotest_atalhos_com_busca`. A suíte de acessibilidade foi de 949 para 973 provas
e a de título continua em 330.

**O que a prova mede.** O catálogo tem 25 atalhos e não muda; com eles o cartão segue 672 x 420, sem
campo, e a prova de tela confere que o recorte de antes e o de depois são o mesmo arquivo, byte por
byte. A lista de 36 é sintética (25 do catálogo mais 11 inventados): o cartão vai a 980 x 420 em
(310, 240), o campo mede 820 x 32 em (16, 52) dentro do cartão, as 36 teclas caem em três colunas de
12, a última fileira de 360 a 378 dentro dos 420, sem nenhuma tecla cruzando a outra e com as frases
dentro da própria coluna; o contador diz «36 de 36». A busca por frase acha o F5 com «salva»; a busca
sem acento acha o V com «promocao»; «esc» acha uma linha, «cidade» acha três; «zzz» não acha nada,
mostra a frase própria e conta «0 de 36»; limpar devolve os 36. A fronteira: com 30 linhas o cartão
ainda não tem campo e cresce para 672 x 454 (29 já sobe a 432; até 28 fica em 420), com as 30 teclas
dentro; na 31ª o modo busca entra e o cartão vai a 980. Com 5 linhas o cartão é 672 x 420 com as 5,
sem estourar o índice das colunas. As outras 3 provas da função são o catálogo de 25.

**A régua literal de 30 e o cartão que não cabia.** Antes do conserto, o cartão fixo de 420 recebia
30 linhas e a 16ª fileira da coluna da direita, que começa em 416 e termina em 434, ficava 14 px
abaixo do fundo. A prova nova, rodada antes do conserto, reprovou duas asserções: `com 30 linhas o
cartao cresce para caber em vez de derramar (672 x 420)` e `as 30 linhas caem dentro do cartao
crescido (caixas=30, dentro=29)`. A altura do modo sem busca passou a ser a da coluna mais longa,
86 + 22 por linha + 16, com piso de 420; os 25 de hoje não sentem, porque 14 linhas dão 410 e o piso
manda.

**A tecla que o campo engole.** O autoteste reprovou duas vezes antes de fechar. A primeira foi o
filtro: digitar «te» achava duas linhas, T Tecnologia e Z Dorme até acordar, porque «até» sem acento
casa com «te»; a prova passou a digitar «tec» e a exigir o T sozinho, com «1 de 36». A segunda foi o
Esc: com o campo focado, o `LineEdit` consome o `ui_cancel` antes de o evento chegar ao
`_unhandled_input` do main, e o cartão ficava aberto com o foco preso. A correção é a que o campo de
renomear já usa: atender a tecla no `gui_input` do campo e chamar `accept_event()`. As sondas
headless não reproduziam o defeito; quem pegou foi o autoteste, com a janela de verdade.

**A prova de teclado.** `--autotest`, 919 provas, 0 falhas: eram 901; as 18 novas são
`_autotest_atalhos_com_busca` (19 chamadas, uma é o ramo de falha de não haver HUD, e 8
`_tecla_de_prova`). Com 25 atalhos o cartão não mostra campo, mede 672 x 420 e o contador fica
vazio; com 36 o cartão alarga para 980, o campo cabe, as 36 teclas caem dentro, o contador diz «36
de 36», «salva» acha o F5, «promocao» acha o V, «zzz» mostra a frase e «0 de 36», e limpar devolve os
36. O F1 abre com o campo focado; digitar t, e, c escreve «tec» sem abrir a tecnologia, o filtro
deixa só o T com «1 de 36», e o Esc fecha o cartão e solta o foco. De volta ao catálogo, o cartão é o
de 25 em 672 x 420, sem busca. Com o cartão de 25 aberto e sem campo, o T não abre a tecnologia:
quem segura é a modalidade do F1; o Esc fecha.

**A prova de tela.** `T10-atalhos-antes-depois.png`, 1020 x 1904, em `docs/estudio/telas/`, montada
por `build/montar_t10.py` a partir de `build/captura_fatia5_atalhos.gd`: quatro faixas da HUD sozinha
sobre o fundo do tema, na mesma janela de 1600 x 900. São 25 atalhos no HUD de antes, 25 no de agora
(recortes idênticos, 54.644 bytes, sha256 `8e4fdc7d6e199311`), 36 linhas com campo e «36 de 36», e as
mesmas 36 com «tec» digitado, sobrando o T e o contador «1 de 36». Não existe faixa de antes para 36:
o HUD antigo não aceitava outra lista.

**O que ficou de fora.** O modo busca está dormindo: o catálogo tem 25 atalhos, e a prova o acorda
com listas sintéticas de 30, 31 e 36. O reflow do cartão único em 360 px, a prévia do combate dentro
dele, o save, o desgaste de guerra e os preços da paz seguem reservados ao dono.

**Os saves do dono.** Conferidos por sha256 contra `build/save_backup` depois dos portões, os seis
byte por byte iguais: `autosave.json` 202.646, `autosave.json.bak` 201.121, `partida.json` 202.646,
`partida.json.bak` 11.088, `partida.json.bak.dono` 13.985 e `partida.json.dono` 14.029.

**Números da árvore.** 51 suítes e **15.535 provas com 0 falhas**, `--autotest` com 919 provas ok e 0
falhas, e os oito portões com `RESULTADO: ok`. Eram 15.511 provas na rodada 84; as 24 a mais são
todas da suíte de acessibilidade: 23 em `_conferir_busca_dos_atalhos` e 1 que é o rótulo «Nenhum
atalho com esse texto», que a varredura de corte passou a medir (196 de texto em 196 de largura).

## Rodada 86, a divisão do hud.gd (14/12/2026)

A fatia 6 do doc 96, a que não muda nada na tela: o `scripts/hud.gd` de 7.629 linhas, 357 funções e
428 declarações virou fachada de 214 linhas, e o corpo foi para quatro arquivos em `scripts/hud/`:
`faixa.gd` (base, 2.514 linhas, 89 funções), `cartao.gd` (2.068, 87), `telas.gd` (2.520, 155) e
`atalhos.gd` (351, 24). Godot 4 não tem classe parcial (não existe «parte de uma classe» em outro
arquivo), então a divisão usa herança em cadeia: `faixa` herda de `CanvasLayer`, `cartao` de
`faixa`, `telas` de `cartao`, `atalhos` de `telas` e `hud.gd` de `atalhos`. O `main.gd` não mudou:
o `preload("res://scripts/hud.gd")` continua igual e a HUD inteira é uma instância só. A prova de
que nada mudou é a tela, o teclado e as contagens: 22 retratos antes e depois byte por byte iguais,
as 29 linhas da sonda de teclado iguais e os mesmos 973, 330, 919 e 15.535 de antes.

**O que a prova mede.** `build/fatia6_gera.py` (fora do git) regenera a divisão a partir de
`build/hud_fatia6_antes.gd`, cópia do original com sha256 `15c22757fada80f3`, e reprova se algo
divergir: 355 funções byte a byte iguais (lead e corpo), as 428 declarações todas em `faixa.gd`, e
só `mostrar_cidade` e `mostrar_casa` com corpo diferente. As duas perderam a trava de painel nulo,
as chamadas de fechamento e o comentário antigo (4 linhas líquidas cada uma) e ganharam o
comentário novo. As cinco chamadas que fechavam tela de outra camada subiram para a fachada:
`esconder_diplomacia` e `esconder_tecnologia` nas duas funções, mais `esconder_cidade` no
`mostrar_casa`. A fachada fecha e chama o `super`; a trava (`_painel_cidade == null`,
`_painel_casa == null`) também fica nela, antes de qualquer fechamento, então painel nulo continua
não fechando nada. A ordem é a de antes: cidade fecha diplomacia, tecnologia, casa e cartão; casa
fecha cidade, diplomacia, tecnologia e cartão. Os cinco arquivos passam `--check-only` sem
mensagem, e a conta de linhas não brancas fecha: 6.615 no original (4 + 6.611) e 6.649 no gerado
(25 de cabeçalho e 6.624 de itens, 6.611 menos 8 do patch mais 21 da fachada).

**A prova de tela.** `build/captura_fatia6.gd` abre a cena de verdade numa janela de 1600 x 900,
semente 7, e monta 22 estados antes e depois da divisão, em `build/fatia6-antes/` e
`build/fatia6-depois/`: unidade, prévia, cidade, renomeio, casa, tecnologia, casa sobre tecnologia,
diplomacia, cidade sobre diplomacia, escolhas políticas, escolhas doutrinas, menu, configurações,
partida nova, progresso, meta, fim, atalhos 25, atalhos 36, busca «tec», busca vazia e atalhos 31.
Os 22 pares têm o mesmo tamanho e o mesmo sha256; o menor é o 12-menu (26.652 bytes, sha256
`c7bcf6fd5cc08704`) e o maior o 04-cidade-renomeio (385.858, `4667fcb1ce5c9a64`). A tabela dos 22
está no §16 do doc 96 e o sha256 completo em `build/fatia6_retratos.sha256`. Dois pares coincidem
de propósito: 05 casa e 07 casa sobre tecnologia, 03 cidade e 09 cidade sobre diplomacia, porque o
painel cobre a tela de trás.

**A prova de teclado.** `build/teclado_fatia6.gd` abre a mesma cena e aperta 26 teclas pelo
caminho do jogador, imprimindo a cada passo o estado da HUD. O percurso cobre F1 abrir e fechar, T,
D, C com F2 e Esc, o Esc que fecha o cartão da cidade e o Esc que limpa a seleção, I para a casa,
O, L e K para as escolhas, F10 para o menu, o T bloqueado atrás do F1 aberto e o Esc que fecha o
menu. As 29 linhas
`teclado 6:` de antes e de depois são iguais, uma a uma, e as duas terminam em «26 teclas em 26
passos». Os registros ficam em `build/teclado_fatia6-antes.log` e `build/teclado_fatia6-depois.log`.

**A prova de suíte.** `tools/teste_acessibilidade.gd` foi a única suíte que precisou mudar: é ela
que lê o fonte do HUD para conferir trechos. Passou a ler os cinco arquivos por
`_ler_fonte_do_hud()` (as duas chamadas que liam `res://scripts/hud.gd`), e o total esperado ficou
em 973. Na primeira rodada, com o ajudante ainda não escrito, 28 das 973 provas falharam, todas de
texto (13 da dica da barra, 13 dos sinais de tecla e 2 do foco do menu); as 945 de comportamento
passaram. Depois do ajuste, `provas: 973 | falhas: 0`. Título ficou em 330, o autoteste em 919
(`AUTOTEST OK`), e a bateria completa em 51 suítes e 15.535 provas, os mesmos números da rodada 85.
Os oito portões fecharam `RESULTADO: ok`; o de refs varreu 130 arquivos com 0 referência com número
de linha, o de travessões 398 arquivos com 0 travessão, o de silhuetas 14 peças e 0 falhas, e o
`validar.cmd` 0 aviso.

**O que ficou de fora.** A fatia é só de arquivo: nenhum desenho, texto, tecla, medida ou regra
mudou, e por isso não há imagem nova em `docs/estudio/telas/`. O reflow do §4 (o cartão único no
canto inferior direito em 360 px, com a prévia do combate dentro dele), o formato do save, o
desgaste de guerra e os preços da paz seguem reservados ao dono.

**Os saves do dono.** As sondas de janela rodam a cena de verdade e avançam turnos pelo
`_next_turn()`; sem `--autotest`, `em_prova` fica falso e o `_salvar_automatico` grava o autosave
no `user://` do dono. A sonda de teclado deixou `autosave.json` e `autosave.json.bak` com o estado
dela (mtime 15:43:25 de 14/12/2026). Os dois foram restaurados byte a byte de `build/save_backup`
e conferidos por sha256; os seis saves voltaram a ficar iguais ao backup: `autosave.json` 202.646,
`autosave.json.bak` 201.121, `partida.json` 202.646, `partida.json.bak` 11.088,
`partida.json.bak.dono` 13.985 e `partida.json.dono` 14.029. Os outros quatro não tinham sido
tocados. Para as próximas sondas de janela: copiar os seis antes de rodar e restaurar depois.

**Números da árvore.** 51 suítes e **15.535 provas com 0 falhas**, `--autotest` com 919 provas ok e
0 falhas, e os oito portões com `RESULTADO: ok`. A fatia não acrescentou prova nova: os totais são
os mesmos da rodada 85, e a única mudança de código fora da HUD é o ajudante de leitura das cinco
fontes em `tools/teste_acessibilidade.gd`.


## Rodada 87, as doze frentes do amigo (15/12/2026)

O dono mandou atacar as doze frentes do [doc 100](100-feedbacks-do-amigo.md) depois de ouvir três
áudios do amigo e receber o pedido de WASD. As frentes de código e os pedidos que dependiam de
decisão foram fechados nesta rodada; o relatório completo, com as decisões, está no
[doc 101](101-doze-frentes-do-amigo.md). O commit das frentes é `d5865f1`, no `origin/main`. Os
itens 13 e 14, que o dono registrou às 23h21, ficaram só no [doc 102](102-ataque-e-numeros-na-rota.md):
nesta rodada nada deles foi executado; a rodada 88 os executou.

**O que entrou.** As doze frentes do doc 100 mais o Tab: aviso de cidade sem produção no fim do
turno; descrição dos 35 edifícios e dica de felicidade; a conta das casas no painel da cidade;
botão de turno sem contar unidade com rota; disco de dono em toda unidade; anéis de alcance de
ataque na seleção; Nave Espacial presa à era Industrial; aviso de rival perto de vencer e aba
Vitória; batedor da IA sem ordem de ataque e limitado a um por plano; destaque da cadeia inteira na
árvore de tecnologias; líder na linha principal da diplomacia; WASD e setas na câmera com A/D por
tempo de pressão; e o Tab que entra pela aba Vitória quando o mapa está livre.

**A prova de tela.** `build/captura_fatia7.gd` abre a cena de verdade numa janela de 1600 x 900,
semente 7, e grava 22 estados em `build/fatia7-depois/`, do painel da cidade à vitória. As imagens
que interessam a esta rodada: `fatia7-cidade-painel.png`, `fatia7-cidade-edificio.png`,
`fatia7-felicidade-dica.png`, `fatia7-cidade-casas.png`, `fatia7-cidade-sem-fila.png`,
`fatia7-turno-armado.png`, `fatia7-turno-roteada.png`, `fatia7-dono-unidades.png`,
`fatia7-alcance.png`, `fatia7-nave-classica.png`, `fatia7-nave-industrial.png`,
`fatia7-vitoria-aviso.png`, `fatia7-vitoria-aba.png`, `fatia7-batedor.png`,
`fatia7-tec-cadeia.png`, `fatia7-tec-duas-arestas.png`, `fatia7-diplomacia.png`,
`fatia7-pan-antes.png`, `fatia7-pan-depois.png` e `fatia7-atalhos.png`. O log
`build/captura_fatia7_depois.log` mostra o que a sonda mediu no mesmo estado da imagem: no item 5,
`marca_jogador=true marca_rival=true anel_gasto_jogador=presente anel_gasto_rival=ausente`; no item
6, `aneis_visiveis=18` para o arqueiro de alcance 2 e a prévia do alvo com `dano_no_alvo=54`.

A primeira versão da sonda procurava os anéis por nome de nó e o marcador por `Unidade<id>`, o que
não existe na peça rival; por isso ela acusou ausência onde a imagem já mostrava o disco e os
anéis. A correção leu `unidades_view` e `aneis_de_alcance`, que são as estruturas reais. O log que
vale é o da segunda execução, com os dois `true` e os 18 anéis.

**A prova de teclado.** `build/teclado_fatia7.gd` abre a mesma cena, aperta as teclas pelo caminho
do jogador e fecha em `provas: 24 | falhas: 0`, em `build/teclado_fatia7.log`. Passo 1: as setas
andam 8,724 em x e 8,640 em z. Passos 2 a 5: W, S, A e D segurados andam a câmera sem disparar
ataque nem diplomacia. Passo 6: A curto ataca e tira 54 de vida, câmera parada. Passo 7: D curto
abre diplomacia. Passo 8: painel aberto bloqueia setas e WASD (delta zero) e o D fecha tecnologia e
abre diplomacia. Passo 9: o F1 anuncia WASD e setas. Passo 10: unidade com rota longa fora dos
pendentes, botão com «2 podem agir  ·  Próximo turno  N». Passos 11 e 12: o primeiro clique arma o
turno e o segundo avança e mostra «1 cidade sua está sem produção». Passo 13: disco nos dois donos,
anel de gasto só no jogador. Passo 14: arqueiro com alcance 2 e realce presente. Passo 15: a nave
recusa a era Clássica e aceita a Industrial. Passo 16: o batedor do jogador ataca, a IA fica com
zero batedores e zero ataques de batedor em 12 turnos. Passo 17: «Júlio César, o Conquistador» na
linha principal e «Roma» na placa. Passo 18: o aviso real de vitória iminente, «Roma está perto de
vencer: falta 1 obra da corrida. Abra a aba Vitória.». Passos 20 a 22: o Tab alcança a aba Vitória
na primeira tentativa, Enter abre «RUMO À VITÓRIA» e Enter fecha.

**A prova de suíte.** 51 suítes e **15.654 provas com 0 falhas**, 119 a mais que as 15.535 da rodada
86. As frentes que mais provas ganharam: `teste_diplomacia` 1.298, `teste_acessibilidade` 984,
`teste_cidade` 567, `teste_vitoria` 368, `teste_ia` 289, `teste_pesquisa` 224, `teste_painel_cidade`
162, `teste_construcao` 134. O `--autotest` fechou com 980 provas ok e 0 falhas, 61 a mais que 919.
Os oito portões fecharam `RESULTADO: ok`: refs com 130 arquivos, 0 referência com número de linha e
0 arquivo citado que não existe; travessões com 402 arquivos, 0 travessão e 1 isento; silhuetas com
14 peças, 0 falha e 1 na faixa de alerta; `validar.cmd` com `RESULTADO: ok, 0 aviso(s)`. O
`descricao` dos edifícios entrou no esquema v2 (`data/schema/v2.json`) com tipo texto, obrigatório,
20 a 140 caracteres, e por isso o validador não acusa mais campo desconhecido.

**A prova de estado.** `medir_turno` rodou 200 turnos, semente 20261211, mapa 44 x 30, 6 donos:
p50 67,88 ms, p95 85,24 ms, max 114,32 ms, e 20 de 20 pontos de controle iguais, 0 divergente. As
assinaturas em `tools/assinaturas_estado.txt` foram recongeladas em 14/12/2026, depois das doze
frentes do doc 100: são 20 pontos, de 10 a 200 turnos, e a primeira divergência com a tabela
anterior aparecia no turno 20 (itens 7 e 9, motivo no cabeçalho). O golden de 540 turnos do
`teste_ia` em `build/assinaturas_base.txt`, 543 linhas com 3 de cabeçalho, também foi regerado em
14/12/2026, depois dos mesmos itens 7 e 9; a primeira divergência com a base anterior aparecia no
turno 13 da semente 20261211, mapa pequeno (24 x 18).

**O que ficou de fora.** O cartão único a 360 px, a prévia de combate dentro do cartão, o formato do
save, o desgaste de guerra e os preços da paz seguem reservados ao dono. O item 6 entregue é o
alcance de ataque, não o de movimento. O caso de três ou mais jogadores no aviso de vitória está
coberto por retrato e prova de unidade, não por partida longa gravada. Na rodada 87, os itens 13
e 14 ficaram só registrados; a rodada 88 os executou.

**Os saves do dono.** As sondas de janela rodam a cena de verdade e gravam o autosave. Antes da
captura e da prova de teclado os sete arquivos de `user://` foram copiados para
`build/save_backup_fatia7_agora` (com `hashes.txt`); depois de cada sonda foram restaurados e
conferidos por sha256. Ao fim, os sete estão iguais ao backup: `autosave.json` 16.319,
`autosave.json.bak` 14.459, `config.cfg` 238, `partida.json` 202.646, `partida.json.bak` 11.088,
`partida.json.bak.dono` 13.985 e `partida.json.dono` 14.029. O backup antigo de 14/12/2026 não foi
usado.

**Números da árvore.** 51 suítes e **15.654 provas com 0 falhas**, `--autotest` com 980 provas ok e
0 falhas, e os oito portões com `RESULTADO: ok`. As frentes do doc 100 e o WASD são o commit
`d5865f1`; nenhuma release foi gerada e a 1.1.0 publicada continua a mesma.

## Rodada 88, os itens 13 e 14 (15/12/2026)

Em 15/12/2026 o dono autorizou a execução das duas ressalvas que estavam só registradas no
[doc 102](102-ataque-e-numeros-na-rota.md): «Prossiga com o qe falta. Defina uma meta». A regra e
as decisões estão no doc 102; o código e a tabela de estado são o commit `6f6b29f`, no
`origin/main`, e o golden de 540 turnos do `teste_ia` é local, em `build/assinaturas_base.txt`.
Nenhuma release foi gerada e os itens reservados ao dono não foram tocados.

**O que entrou.** No item 13, atacar gasta todo o movimento que sobrou: `_resolver_ataque` faz
`u.movimentos = 0`, a unidade não ataca nem anda de novo naquele turno, e o turno do jogador e as
outras unidades seguem. A prévia e o resultado devolvem o saldo inteiro como custo (`movimentos` e
`custo` iguais), o cartão escreve `Custa 2 de 2 movimentos` (ou `Custa 1 de 1 movimento`), e a
recusa por falta de movimento fica `ok=false`, `motivo="sem movimento"`, `movimentos=0`, `custo=0`.
`CUSTO_DO_ATAQUE` saiu. No item 14, `jogo.paradas_da_rota(id)` simula a rota numa cópia muda da
unidade e devolve `{turno, indice, casa}` por parada de fim de turno; `scripts/rotulos_rota.gd`
desenha o selo numerado preso à casa, e `main.gd` projeta os selos a cada quadro e refaz a conta
quando a rota, a unidade selecionada, o turno ou o movimento mudam. Rota que cabe no turno
atual não ganha número; rota bloqueada: a numeração para antes do bloqueio e é refeita no turno
seguinte. O doc 102 tem a regra completa.

**A prova de tela.** `build/sonda_itens13_14.gd` (fora do git) abre a cena de verdade em janela de
1600 x 900, semente 7, mapa 34 x 24, e roda o roteiro nas duas árvores: a antiga, no worktree
temporário `CivProto_antes_item14` no HEAD `5d3266d`, já removido, e a nova. Os logs são
`build/sonda_itens13_14_antes.txt` e `build/sonda_itens13_14_depois.txt`; no depois a sonda fecha
em `provas: 20 | falhas: 0`. Ela grava seis estados em `build/fatia7b-antes/` e
`build/fatia7b-depois/`: `rota-5-turnos.png`, `rota-cancelada.png`, `ataque-antes.png`,
`ataque-depois-1.png`, `ataque-depois-2.png` e `segunda-unidade-age.png`.

Na rota, a árvore antiga não tinha parada nem selo (`paradas=[] selos= visiveis=0`); a nova mostra
`selos=1,2,3,4,5`, `visiveis=5`, e o primeiro selo fica abaixo da faixa do HUD. A tecla `P` real
cancela a rota e não passa o turno nas duas árvores; na nova, os selos somem junto. No primeiro par de ataque, a
prévia antiga dizia `Custa 1 de 2 movimentos`; o primeiro `A` real tirava 80 para 30 e deixava
`movimentos=1`, e o segundo `A` real matava o alvo (30 para 0). Na nova, a prévia diz `Custa 2 de 2
movimentos`; o primeiro `A` tira 80 para 30 e deixa `movimentos=0`, e o segundo `A` não fere de novo
(30 continuou 30). O turno do jogador fica em 1, a câmera não se move (`camera_dx=0.00`) e a
partida continua. Num segundo par limpo, outra unidade ataca no mesmo turno (80 para 30), o turno
continua 1 e a partida segue em andamento. O `segunda-unidade-age.png` da árvore antiga saiu sem o
segundo ataque (80 continuou 80) e não serve de contraste; o da árvore nova é o par limpo.

**A prova de teclado.** A mesma sonda aperta `P` e `A` pelo caminho real do jogador
(`Input.parse_input_event`, com pressionar e soltar), sem chamar o comando direto. O `P` real
cancela a rota e, na nova, os selos, sem passar o turno; o `A` real ataca, gasta o movimento e o
segundo `A` não fere de novo; `teste_partida` confere a recusa `sem movimento` e o `--autotest`
confere o movimento zerado e a segunda tecla `A` sem novo dano. A ordem da rota na sonda é dada por `_mover_selecionada(destino)`
direto, e no autoteste por `_click_move()`, a mesma função que o `_unhandled_input` chama no botão
direito; o evento de mouse do botão direito em si não é injetado em nenhuma das duas provas.

**A prova de suíte.** 51 suítes e **15.696 provas com 0 falhas**, 42 a mais que as 15.654 da rodada
87. `teste_partida` foi de 206 para 248 provas: ganhou
`_conferir_ataque_encerra_so_o_turno_da_unidade` (12 provas) e `_conferir_numeros_da_rota` (23 provas), que cobre
rota plana (5 paradas), turno já gasto (5), floresta em três casas (7), rota curta (nenhuma),
unidade sem rota, id inexistente e rota bloqueada (nenhuma), e confere que unidade, assinatura e
diário não mudam; `_conferir_dano` passou a exigir custo 2 e movimento 0. `teste_acessibilidade`
(984) confere `Custa 2 de 2 movimentos`, o singular `Custa 1 de 1 movimento` e a recusa com custo 0;
`teste_promocoes` (84) zera o movimento antes da prévia depois do ataque. `teste_ia` fechou 289,
`teste_sim` 901, `teste_combate` 104, `teste_diplomacia` 1.298 e `teste_pesquisa` 224. O
`--autotest` fechou com **1000 provas ok, 0 falhas**, 20 a mais que 980. O helper
`_conferir_selos_da_rota` mede camada, quantidade, textos, turnos, índices, posição dos selos contra
`unproject_position` com o deslocamento de 30 px, ordem `rotulos < placas < hud` e
`MOUSE_FILTER_IGNORE`; no mesmo bloco, o autoteste cobre névoa, troca de seleção, arrasto e a ordem
por `_click_move()`.

**A prova de estado e os goldens.** `medir_turno` rodou 200 turnos, semente 20261211, mapa 44 x 30,
6 donos: p50 81,95 ms, p95 111,52 ms, max 134,61 ms, total 16.146 ms, e 20 de 20 pontos de controle
iguais, 0 divergente. O item 13 mudou a assinatura porque ela inclui os movimentos da unidade: o
atacante que atacava com 2 de movimento e antes ficava com 1 agora fica com 0. `tools/assinaturas_estado.txt` foi
recongelada em 15/12/2026, depois dos itens 13 e 14; 17 dos 20 pontos mudaram (20, 70 e 140
ficaram iguais) e a primeira divergência com a tabela anterior aparece no turno 10, quando ocorre o
primeiro ataque. O golden de 540 turnos do `teste_ia` em `build/assinaturas_base.txt` (543 linhas, 3
de cabeçalho) também foi regerado em 15/12/2026: 201 das 540 assinaturas mudaram, e a primeira
divergência com a base anterior, na ordem do arquivo, é o turno 3 da semente 20261211 no mapa
24 x 18; no turno 2 já mudam quatro dos nove blocos. Os motivos estão nos
cabeçalhos dos dois arquivos; as bases antigas ficaram em `build/assinaturas_base_14dez.txt` e
`build/assinaturas_estado_14dez.txt`. O item 14 é leitura pura e não muda estado, e as provas de
`teste_partida` conferem isso.

**O que ficou de fora.** Os itens reservados ao dono seguem intactos: cartão único a 360 px, prévia
de combate dentro do cartão, formato do save, desgaste de guerra e preços da paz. A 1.1.0 publicada
continua a mesma; nenhuma release foi gerada. A rota longa continua com a estimativa de ocupação de
agora, como o doc 102 registra.

**Os saves do dono.** As sondas de janela gravam o autosave. Antes das sondas os sete arquivos de
`user://` foram copiados para `build/save_backup_fatia7_agora`, e depois de cada execução foram
restaurados e conferidos por sha256. Ao fim dos dois lados os sete estão iguais ao backup:
`autosave.json` 16.319, `autosave.json.bak` 14.459, `config.cfg` 238, `partida.json` 202.646,
`partida.json.bak` 11.088, `partida.json.bak.dono` 13.985 e `partida.json.dono` 14.029. Os saves do
dono ficaram iguais aos de antes das sondas.

**Números da árvore.** 51 suítes e **15.696 provas com 0 falhas**, `--autotest` com 1000 provas ok
e 0 falhas, e os oito portões com `RESULTADO: ok`: refs com 131 arquivos, 0 referência com número de
linha e 0 arquivo citado que não existe; travessões com 405 arquivos, 0 travessão e 1 isento;
silhuetas com 14 peças, 0 falha e 1 na faixa de alerta; fontes com 45 `.glb`, 45 com fonte
versionada, 0 sem fonte; `validar.cmd` com `RESULTADO: ok, 0 aviso(s)`. O código e a tabela de
estado são o commit `6f6b29f`, no `origin/main`; o golden local de 540 turnos ficou em
`build/assinaturas_base.txt`, fora do git. A 1.1.0 continua publicada e nenhuma release foi gerada.
