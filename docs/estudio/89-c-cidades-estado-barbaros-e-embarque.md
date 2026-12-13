# 89: cidades-estado, bárbaros e embarque

Fatia C das quatorze da nota [83](83-o-caminho-ate-o-fim-da-alpha.md), no dia 13/12/2026. As fatias A1, A2 e B já estavam fechadas nas notas [85](85-a1-recursos-do-mundo.md), [86](86-a2-maravilhas-na-partida.md) e [87](87-b-promocoes-politicas-e-pessoas.md).

## O que passou a existir

Três módulos puros em `scripts/sim/`, no mesmo formato dos anteriores: `extends RefCounted`, constantes com nome, função estática que não mexe em estado e devolve dicionário vazio, zero ou falso para id desconhecido. Nenhum deles abre arquivo, sorteia ou lê o relógio: quem chama passa a era, o nível e as promoções.

- [cidades_estado.gd](../../scripts/sim/cidades_estado.gd), 84 linhas: oito cidades-estado na partida, três culturais, três mercantis e duas militaristas; amizade em 10 de influência e aliança em 25; decaimento de 1 por turno, reduzido em 25 por cento por política social; presente de ouro a 1 de influência por 15 de ouro com teto de 20, primeiro contato rendendo 15 de ouro, missão rendendo 8, presente de unidade rendendo 2; bônus cultural por faixa de era, felicidade para o mercantil, ritmo de unidade grátis para o militarista; território de 7 tiles na conquista.
- [barbaros.gd](../../scripts/sim/barbaros.gd), 83 linhas: um tipo por era com força, movimento, alcance e papel; acampamento nascendo na névoa com teto de 1 por 12 tiles de névoa e teto absoluto de 6; 2 unidades por acampamento a cada 8 turnos, metade disso no bárbaro furioso; força limitada em 4 abaixo da unidade militar mais forte desbloqueada; recompensa de 25 de ouro ao limpar o acampamento.
- [embarque.gd](../../scripts/sim/embarque.gd), 69 linhas: embarque liberado pela tecnologia `navegacao` a 110 de ciência e só a partir da era clássica; movimento embarcado por faixa de era; oceano só da renascentista para frente, com trirreme, galera e caravela presas à costa; defesa 5 e ataque pela metade na água, com a promoção Ampíbio anulando a metade; navio dobrando o dano contra unidade embarcada; Farol de Alexandria dando 1 de movimento.

## Sem JSON novo, e por quê

A fatia A1 pôs recursos no mapa por JSON porque são dados de conteúdo que crescem com o jogo. Aqui não: as três tabelas são pequenas, fechadas e cheias de regra derivada, e o número que muda a decisão está sempre combinado com outro (a força do bárbaro depende da era e da unidade mais forte já desbloqueada; o bônus da cidade-estado depende do tipo, do nível e da faixa de era). JSON viraria arquivo de dados com regra escondida dentro do código que lê, e a suíte continuaria testando a mesma coisa. Os arquétipos de malha dos oito tipos de bárbaro, esses sim, são dados: ficaram em `scripts/modelos3d.gd`, porque nenhuma malha nova entra no projeto e cada bárbaro veste o arquétipo da unidade da mesma função.

## Onde cada sistema entra na conta

Os três módulos aparecem em 54 linhas de `scripts/sim/jogo.gd`, dentro de 31 funções. As que mais pesam:

- geração do mapa com `_gerar_cidades_estado`, `_casa_para_cidade_estado` e `_criar_guarnicao_de_ce`, que põe guarnição em cada cidade-estado;
- turno com `_cidades_estado_do_turno` (decaimento, missões, primeiro contato), `_barbaros_do_turno` (acampamento novo, unidade nova), `_limpar_acampamentos`;
- economia e felicidade com `_bonus_de_cultura_das_ces` e `_felicidade_das_ces_mercantis`;
- movimento e combate com `_movimento_do_turno`, `custo_do_passo`, `passavel_pela_unidade`, `_resolver_ataque`, `_forca_de_defesa` e `_tem_farol`;
- comandos com `_comando_presentear_ouro` e `_comando_presentear_unidade`, que entram na mesma lista de ações que o HUD já lê;
- estado com `retrato`, `carregar_retrato` e `_conquistar_cidade_estado`, que corta rota, muda dono e recalcula visão.

O diário ganhou cinco avisos com a chave `cidade_estado`: primeiro contato com o ouro, missão cumprida, unidade recebida, presente de ouro e unidade entregue. Barbárie e embarque não ganharam chave de diário: acampamento aparece no mapa e o embarque se explica no movimento da unidade.

## O jogador vê no mapa, não em tela nova

A fatia não abriu tela. Cidade-estado é uma cidade no mapa com guarnição e bandeira própria, acampamento é uma peça na névoa, e unidade embarcada é a mesma unidade desenhada sobre a água. O painel de cidade continua o mesmo: cidade-estado conquistada vira cidade normal e perde os bônus, como manda a nota 84.

## A prova

- [teste_cidades_estado.gd](../../tools/teste_cidades_estado.gd): 52 provas.
- [teste_barbaros.gd](../../tools/teste_barbaros.gd): 30 provas.
- [teste_embarque.gd](../../tools/teste_embarque.gd): 50 provas.
- As três entraram em `rodar_testes.cmd`, que passou a rodar 46 suítes.

As suítes que já existiam precisaram mudar porque a partida mudou de conteúdo, e cada mudança ficou registrada no próprio arquivo: `teste_salvar` ganhou a gravação e a leitura dos oito tipos de cidade-estado, dos acampamentos e das unidades embarcadas; `teste_partida`, `teste_governo` e `teste_sim` ganharam as provas de convivência com guarnição, acampamento e água.

O autoteste da cena também mudou, por um motivo que a fatia criou: no turno 14, com bárbaro e cidade-estado no mapa, a peça do jogador pode ter dois inimigos ao lado, e aí o cartão do Atacar nasce apagado de propósito, porque dois alvos é ambiguidade e não escolha do jogo. O cenário passou a escolher a peça que hoje não tem alvo nenhum, julgando a candidata com o movimento que a prova vai definir e devolvendo o valor antigo em seguida. Fechou em 865 provas e 0 falhas.

## O defeito que o teste de assinatura achou: rota agendada atrás de cidade alheia

Ao entrelaçar a fatia C com a prova de salvar e carregar, a assinatura divergiu entre a partida salva e a lida. A causa: uma unidade podia ter rota agendada cuja cauda passava por cima de uma casa que virou cidade de outro jogador. Essa cauda nunca seria andada, mas ficava guardada no retrato e ia para a assinatura, então o retrato em memória e o retrato do arquivo contavam coisas diferentes.

A primeira tentativa foi cortar no carregamento, dentro de `carregar_retrato`. Ficou errada de duas formas: a assinatura continuava carregando cauda morta durante a partida, e o corte no carregamento deixava bárbaro com rota velha, o que eliminava o jogador em quatro provas condicionais. Revertido.

O conserto foi cortar na origem, no nascimento da cidade: `_cortar_rotas_na_casa` varre as unidades, acha quem tem a casa na rota e chama `_parar_com_motivo` com motivo diferente para quem perdeu o destino e para quem só perdeu a passagem. Três chamadas: fundação de cidade, captura de cidade e conquista de cidade-estado. O ganho é duplo: a rota guardada passa a ser só o que pode ser andado, e o jogador é avisado no diário no turno em que a cidade nasce, não quando a unidade chega no bloqueio.

A prova da rota cortada entrou em [teste_sim.gd](../../tools/teste_sim.gd), que fechou em 874 provas.

## As duas travas foram regravadas, com a diferença medida

A mudança de comportamento é de propósito, então as duas travas foram regravadas com a diferença medida, e não no escuro.

- `tools/assinaturas_estado.txt`, a trava dos 200 turnos do portão 2, regravada por `ferramentas/travar_estado.py`: a partida passou a ter guarnição de cidade-estado, acampamento por era, embarque, raio de caça do bárbaro e aviso de combate calado na névoa. Foram 20 pontos medidos e 23 linhas gravadas, e o portão 2 voltou verde na medição seguinte.
- `build/assinaturas_base.txt`, a tabela dourada de 3 sementes por 3 tamanhos, 60 turnos cada: regravada por último, com 540 linhas. A comparação contra a tabela anterior deu **539 linhas divergentes de 540**, nas 9 configurações. Esse tamanho de diff não se aceita no escuro, então a divergência foi separada em duas causas, cada uma com prova própria:

  1. o corte de rota na fundação da cidade, já descrito acima: 2 linhas de 540, semente 771 no mapa 44x30 no turno 18 e semente 424242 no mapa 44x30 no turno 25. Na partida da primeira, o corte registrou 10 unidades paradas com o motivo "o destino virou cidade de outro jogador";
  2. a assinatura carrega `eventos=%d`, e o aviso de combate passou a não sair quando a peça do adversário está na névoa. Menos evento é menos estado guardado, então todo turno com combate escondido muda o retrato. A prova de que essa causa é independente da primeira: com o raio de caça forçado de volta para o mapa inteiro, **50 linhas de 180** continuavam divergindo da tabela antiga (semente 20261211, três tamanhos), a partir do turno 12 no 24x18.

- O cabeçalho da tabela dourada carrega o motivo e as duas causas, porque a próxima pessoa que olhar um diff de 540 linhas precisa saber o que mudou sem refazer a conta.

A prova de equivalência fechou em 540 turnos conferidos de 540, zero divergentes.

## O turno ficou mais barato, e ainda não bate o teto

A fatia C entrou pesada e foi medida, não estimada. Na configuração travada do portão 2 (seis donos, mapa 44x30, 200 turnos, semente 20261211), o turno chegou a **p50 136,65 e p95 227,54 ms**. A instrumentação de `scripts/sim/jogo.gd` com contadores de `Time.get_ticks_usec()` achou o culpado em um turno só: `_comportamento_barbaro` custava 188,68 ms por turno, dos quais 170,35 ms vinham de `_aproximar_barbaro` chamando `_caminho`. O bárbaro escolhia alvo no mapa inteiro, e cada uma das 29 peças escondidas pagava uma busca completa.

O conserto não inventou regra: a nota [84](84-referencias-para-os-sistemas-que-faltam.md) pede acampamento com até duas unidades em raio 4 e ameaça localizada, e nunca pediu escolha de alvo no mapa inteiro. Filtrar o alvo por `ALCANCE_DE_CACA := 8` e limitar a busca é a especificação, não uma feature nova. Depois disso, mesma máquina, mesma configuração, mesma semente: **p50 76,56 / p95 107,68 / máximo 128,07 ms**. O medidor oficial, pelo portão 2, marcou p50 89,05 e p95 114,63 na última rodada dos oito portões (a medição anda com a carga da máquina: numa rodada anterior deu p50 79,19 e p95 119,63).

Duas conclusões, as duas escritas:

- o p95 caiu 53 por cento e ficou abaixo do que a família B entregou (125 ms), mas **não bate o teto de 100 ms** da seção 6 da nota [83](83-o-caminho-ate-o-fim-da-alpha.md). A regra continua aberta, e a nota não vai dizer que está cumprida;
- o degrau que falta está medido. Perfil de 120 turnos na mesma configuração, 68,63 ms por turno: `abrir_turno` 7,84; IA dos cinco donos 54,67 (dono1 7,02, dono2 9,19, dono3 14,20, dono4 13,84, dono5 10,42); `fechar_turno` 8,19. Dentro do passo da IA: `visao_rival` 19,00 ms (28 por cento, incluindo as opções de produção de cada cidade do dono), `IA_RIVAL.planejar` 18,60 ms (27 por cento) e a execução das ordens 12,23 ms (18 por cento). É aí que a próxima economia mora: opções de produção repetidas por cidade e a passada de plano que as lê, com número, não com palpite.

Na tabela dourada (dois donos, mapa 44x30) o mesmo raio de caça levou o turno de **373,61 para 5,21 ms** de p50. A diferença entre as duas medições é a grade de configurações, não a regra.

## O que fica anotado para o beta, sem consertar agora

- O volume de bárbaros pedido pela nota 84 é agressivo na prática: a partida de teste chega a 24 inimigos escondidos na névoa contra 5 na tela e 1 do jogador. Não é bug, é número a afinar no polimento. O efeito colateral já é visível: jogador passivo morre para bárbaro por volta do turno 12 no mapa 34x24, e no 24x18 o Egito toma a capital do jogador passivo antes do turno 54. As suítes passaram a codificar o fim declarado da partida em vez de exigir que o jogador sobreviva, porque exigir sobrevivência era medir balanceamento dentro de prova de sistema.
- O p95 do turno está em 107,68 ms contra o teto de 100 ms da nota 83. É o primeiro item de polimento da beta, com o perfil pronto e o ponto de partida medido aqui.
- `_luxos_da_cidade` conta luxo que a cidade não trabalha. Fica para a revisão de economia do beta.
- Cidade-estado em save antigo não aparece, porque o retrato antigo não tem a chave. Carregar save velho continua funcionando, só sem a fatia nova.

## A fatia seguinte

Família D, fatias 10, 11 e 12 da nota 83, seção 3: seleção múltipla com ordem em grupo, as melhorias que faltam (pasto, estrada e porto) e a prévia de movimento respeitando a névoa. A letra da nota 83 continua sendo a fonte, e o plano da família sai no começo do trabalho dela, não antes.
