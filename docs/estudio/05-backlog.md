# Backlog e plano de execução

Backlog por faixa, com dependência explícita. Cada tarefa tem dono, esforço em dias de trabalho de agente e critério de pronto. Sprint de 2 a 3 dias, um sprint por vez, com integração no fim.

## Estado atual

O protótipo já entrega: mapa hexagonal 34 por 24 gerado por ruído, câmera fixa com zoom no cursor, unidade com deslocamento por caminho, fundação de cidade, fila de produção, contagem de turno e teste automático por linha de comando.

Desde 29/11/2026 a regra saiu da cena e virou simulação pura em `scripts/sim/`: mesma semente dá a mesma partida, todo comando devolve ok, motivo e eventos, e `tools/teste_sim.gd` roda a bateria de provas sem abrir janela. A pesquisa usa as 30 tecnologias do contrato, a cidade cresce por comida e rende ouro, ciência, cultura e produção, e o HUD mostra turno, recursos, progresso de pesquisa, avisos, o cartão da unidade e o painel da cidade com a fila de produção.

Na rodada de 30/11/2026 a cidade passou a gastar a produção que rende: a fila acumula por turno e conclui unidade ou edifício quando o custo fecha, pelo comando `produzir`, e o painel T04 abre na tecla `C`.

Na rodada de 01/12/2026 entraram o combate e o rival que joga sozinho. `scripts/sim/combate.gd` guarda a matemática pura (dano de ataque, retaliação, defesa, vida e dano de cidade); `scripts/sim/ia_rival.gd` decide um turno inteiro a partir só da visão que a partida monta, sem sorteio e sem relógio, produzindo, fundando cidade, marchando, atacando e pesquisando. A cena mostra barra de vida em 3D sobre cada unidade, a prévia do ataque com dano no alvo e no atacante ao passar o mouse sobre o inimigo, e o painel de fim de partida com a fase e o motivo. `tools/teste_ia.gd` prova a decisão do rival e `tools/teste_partida.gd` prova uma partida inteira de 60 turnos.

Ainda em 01/12/2026 entraram o painel da cidade por clique, o botão Cancelar com aviso de perda do acumulado, o salvar e carregar com F5 e F9, a suíte `tools/teste_cidade.gd` e o fechamento dos caminhos de entrada silenciosos do documento 13: clique e tecla durante a animação agora explicam a espera, clique fora do mapa avisa, tecla com unidade morta avisa, e a partida encerrada responde N, B, C, F5 e F9 com o motivo em vez de silêncio. O estado honesto das provas está em `07-testes.md`: 1067 provas headless em dez suítes e 112 provas de cena, todas rodando também no executável exportado. A tela de escolha de tecnologia entrou na tecla T, com as 30 tecnologias nas cinco eras do arquivo, o que cada uma destrava, confirmação antes de zerar o acumulado e o botão que devolve a escolha à simulação.

Em 02/12/2026 entrou o conteúdo da v1: os 12 edifícios e as 12 unidades da proposta viraram dado em uso (24 edifícios e 20 unidades), cada edifício ligado à tecnologia que declara, com o teto de itens de `desbloqueia` subindo de 2 para 3 no contrato e quatro custos acertados para dentro da faixa da era. A integração expôs e consertou um defeito real do rival, que planejava dois ataques para o mesmo tile no mesmo turno e tinha a segunda ordem recusada como alvo inválido. Entraram também as suítes `tools/teste_conteudo.gd` (22 provas) e `tools/validar_proposta.gd` (25 provas), e o detalhe está em `16-conteudo-integrado.md`. Maravilhas e recursos continuam fora porque o projeto não tem contrato nem código para eles.

Em 02/12/2026 entrou também a fase 5: território por cidade (`scripts/sim/territorio.gd`, com casas por
raio, melhores casas e curvas de compra e de cultura), compra de casa com ouro pelo painel da casa na
tecla `I`, expansão por cultura no fechamento do turno, fronteira 3D desenhada entre donos diferentes
(`scripts/fronteira3d.gd`) e o save na versão 2 com migração da versão 1. As suítes novas são
`tools/teste_territorio.gd` (76 provas) e `tools/teste_fronteira.gd` (58), `teste_cidade.gd` subiu para
178, `teste_sim.gd` para 220 e `teste_salvar.gd` para 183; o contrato e o registro de desvios estão em
`18-contrato-fase-5.md`.

Em 02/12/2026 fechou a fase 8: vitória por dominação, ciência e cultura com motivo na tela, pontuação
de Legado para desempate, menu inicial com nova partida, continuar, carregar, tela cheia e sair, e
tutorial de cinco passos que avança pelo que o jogador faz. As suítes novas são `tools/teste_vitoria.gd`
(168 provas) e `tools/teste_tutorial.gd` (113), a de cena subiu para 158, e o contrato com o registro de
desvios está em `19-contrato-fase-8.md`.

Em 02/12/2026 fechou a fase 9: polimento, acessibilidade, balanceamento medido e entrega. A paleta de
texto do HUD foi clareada nas três cores, com o contraste medido sobre o cartão subindo de 2,42 para 5,30
no texto fraco, de 5,66 para 7,93 no secundário e de 2,66 para 4,70 no vermelho; entraram também a fonte
mínima de 12 px, alvos de 32 a 40 px, anel de foco de 2 px, reticências
nos rótulos cortados e o motivo do fim na segunda pessoa, tudo provado por `tools/teste_acessibilidade.gd`
(188 provas, incluindo as da barra de cultura e as da tela de diplomacia). O balanceamento saiu de estimativa para medição: `tools/balance.gd` joga 20 partidas com
sementes fixas e o resultado está em `21-relatorio-balance.md`, 11 fechando por cultura, 4 por dominação
e 5 pelo Legado no limite. A medição obrigou dois consertos de regra: o placar de cultura passou a ser o
acumulado `cultura_total`, porque o saldo era gasto pela expansão e a barra andava para trás, e o limite
de turnos passou a fechar por Legado com vencedor em vez de declarar derrota sem vencedor. A entrega
ficou com `rodar_testes.cmd` (catorze suítes), `exportar.cmd`, versão na tela e o aviso do SmartScreen
escrito no `README.md`. O contrato e o registro de desvios estão em `20-contrato-fase-9.md`.

Em 02/12/2026 a fase 7 fechou a diplomacia: `scripts/sim/diplomacia.gd` com as quatro camadas do
`04-sistemas.md`, oito líderes em `data/sim/lideres.json` aprovados pelo validador, a tela de diplomacia na
tecla D com motivo escrito para cada variação de opinião, 643 provas headless e a suíte de cena de 160 para
184. O registro, com a simplificação de um rival por partida, está em `22-contrato-fase-7.md`.
Em 02/12/2026 fechou a fase 11, a economia que cobra: `scripts/sim/jogo.gd` passou a somar a manutenção de
unidade (duas por cidade saem de graça) e de edifício, transformar o que não cabe no rendimento em dívida
que corta a produção pela metade e impede a cura, cobrar a felicidade local em três faixas aplicadas só à
produção e ler a defesa da cidade do dado em vez do código, sob o contrato `data/schema/v2.json`. Entraram
`tools/teste_economia.gd` (78 provas), a suíte de conteúdo subiu de 22 para 29 e a de cena de 184 para 195,
e o painel da cidade e a barra de ouro escrevem a conta em vez de só o número. O contrato com a medição
está em `24-contrato-fase-11.md`.

Em 02/12/2026 fechou também a fase 14, a silhueta autoral: a cápsula colorida das unidades virou peça
escrita à mão em `ferramentas/forma/*.forma` e convertida para `.glb` em `assets/modelos/`, nove peças
somando 1.122 triângulos, com `scripts/modelos3d.gd` pintando face por face (tampo mais claro, lateral
média, fundo escuro, faixa na cor do dono acima de 58% da altura) sobre o mesmo material único da
cidade. O mapa ganhou cenário em `MultiMesh` (duas árvores por floresta, uma pedra por colina, duas por
montanha) e a cena abriu com 338 peças. A escala foi medida na captura: em 0,92 a unidade lia como
caroço de 20 px no hexágono de 120 px e subiu para 1,28. Entraram a suíte `tools/teste_modelos.gd`
(65 provas na entrega, 88 em 07/12/2026 e 108 em 08/12/2026) e trinta e duas provas de cena, e a bateria ficou em 2.516 provas nas dezoito suítes mais as 256
do `--autotest`. O contrato está em `27-contrato-fase-14.md`.

Em 02/12/2026 fechou a fase 15, a névoa de guerra: `scripts/sim/visao.gd` com a regra pura
da visão (raio 2 para unidade e cidade, mais 1 para batedor, mais 1 para origem em relevo de
nível 3 ou mais, teto 4), o estado da névoa em `scripts/sim/jogo.gd`, em `visivel_do_jogador`
e `explorado_do_jogador`, a vista em `scripts/nevoa3d.gd` sobre um `MultiMeshInstance3D`
chamado `Nevoa`, o save na versão 3 com a chave `explorado`, a suíte `tools/teste_visao.gd`
(150 provas), a fronteira 3D recebendo as casas já vistas para não desenhar faixa no escuro e o
argumento `--nevoa`, que liga a névoa na captura e gerou `capturas/nevoa.png`. A bateria ficou em
2.830 provas nas dezenove suítes, mais as 287 do `--autotest`, e o `--bench` mediu 165 fps com
vsync, com o bench de textura em 466 fps sem névoa e 466 com névoa, sem queda. O contrato e os
desvios estão em `28-contrato-fase-15.md`.

Pendências da fase 15, medidas e não fechadas:

- **Prévia de movimento com o mapa inteiro.** O caminho destacado e o custo ainda são calculados
  com o mapa todo conhecido, então a prévia mostra por onde passa em casa desconhecida. Clicar em
  casa desconhecida e a tecla `I` já foram fechados: avisam "Essa casa ainda não foi explorada" e
  o clique no escuro não abre painel do rival.
- **Sem exploração automática nem custo de reconhecimento.** Não existe comando que mande a
  unidade explorar sozinha, nem unidade de reconhecimento paga, nem custo por revelar casa.
- **Rival com visão total.** O rival decide com o retrato inteiro, por balanceamento: 20 partidas
  com 11 vitórias por cultura, 4 por domínio e 5 por legado. Dar névoa a ele muda essa conta e
  precisa de contrato.
- **Borda da névoa em corte seco.** A passagem de explorada para desconhecida é troca de cor, sem
  transição nem gradiente.
- **Memória por jogador.** Só o jogador humano tem visível e explorado; o rival não usa esses
  conjuntos.
- **Autoteste desliga a névoa nas provas antigas.** A flag `sem_nevoa` deixa o mapa todo visível
  durante as provas de cena que já existiam, e a prova nova liga e desliga a névoa de novo.

Em 07/12/2026, rodada 48, o catálogo cresceu para 48 tecnologias em oito eras, 34 edifícios e 26
unidades: o dono perguntou por que o jogo parava na idade industrial e mandou seguir com a moderna, a
contemporânea e o futuro. Nada no motor limitava as cinco eras, o limite era o contrato (o `enum` de
era e a faixa de custo por era no `v2.json`) e a coluna do grafo, que fechava em 1440 de largura com
cinco. As três eras novas têm seis tecnologias cada, três prédios e duas unidades por era, o grafo
ganhou rolagem horizontal e as contagens de todas as suítes acompanharam. O detalhe, com as tabelas e
a medição de balance, está em `53-eras-moderna-contemporanea-futuro.md`.

Não existe ainda: maravilhas e recursos, opções de tela além da alternância entre janela e tela
cheia, e o teste de usabilidade com uma pessoa de fora, adiado pelo autor. O plano das fases
restantes, com esforço medido em dias de agente, está em `14-fases-e-estimativa.md`, que substitui
a conta de custo do fim deste arquivo.

## Sprint 0, fundação (2 dias)

Objetivo: fechar contrato antes de escrever regra nova.

| ID | Tarefa | Faixa | Dono | Depende de | Dias | Pronto quando | Estado |
|---|---|---|---|---|---|---|---|
| E0.1 | Bíblia de arte v0.1 com paleta, orçamento e regra de consistência | R | Direção de arte | nada | 1 | `02-arte.md` publicado | feito |
| E0.2 | Seis wireframes em baixa fidelidade e biblioteca de 12 componentes | U | UX/UI | E0.1 | 2 | Wireframes anexados e componentes nomeados | feito: 6 wireframes em `03-ux-wireframes.md`, 6 imagens em `telas/` e 12 componentes em `08-componentes.md` |
| E0.3 | Schema JSON de tecnologia, edifício, unidade, líder e agenda | D | Ferramentas | E0.4 | 1 | Schema versionado em `data/schema/` | feito: 4 entidades em `v1.json`, todas com arquivo em uso e aprovadas sem aviso; agenda não virou entidade própria, é o eixo dominante do líder |
| E0.4 | Inventário de sistemas fechado, com corte e número alvo | S | Sistemas | nada | 1 | `04-sistemas.md` publicado | feito |
| E0.5 | Contratos C1 a C7 e backlog priorizado | P | Produção | E0.4 | 0,5 | `01-equipe.md` e este arquivo publicados | feito |
| E0.6 | Validador de conteúdo por linha de comando | D | Ferramentas | E0.3 | 1 | `tools/validar.gd` reprova JSON inválido e aprova o exemplo | feito: 5 defeitos plantados reprovados, `validar.cmd` na raiz |

## Sprint 1, núcleo jogável (3 dias)

| ID | Tarefa | Faixa | Dono | Depende de | Dias | Pronto quando | Estado |
|---|---|---|---|---|---|---|
| E1.1 | Estado de simulação puro, com semente e comando | S | Simulação | E0.3 | 2 | Teste roda sem Godot, mesma semente dá mesmo estado | feito: `scripts/sim/mapa.gd` e `scripts/sim/jogo.gd`, prova de determinismo e de replay |
| E1.2 | Tecnologia: 30 nós, custo por era, desbloqueio | S | Sistemas | E1.1 | 2 | Pesquisa avança e destrava item | feito: 30 nós lidos de `data/sim/tecnologias.json`, pré-requisito conferido em 60 turnos |
| E1.3 | Barra superior de HUD com 5 recursos e botão de turno | U | Apresentação | E0.2 | 1,5 | Valores atualizam a cada turno | feito: `scripts/hud.gd` com turno, ouro, ciência, cultura, cidades, cartão de pesquisa e botão |
| E1.4 | Shader de terreno com rampa de 3 bandas | R | Arte técnica | E0.1 | 2 | Mapa antigo com cara nova, sem queda de quadro | feito: `shaders/terreno.gdshader` com três bandas e função de luz própria; 60 fps em 1600 por 900 com vsync, medido em 5 segundos parados no modo `--bench` |
| E1.5 | Fila de notificação e relatório de fim de turno | U | UX/UI | E1.3 | 1 | Evento do turno aparece e some sem travar | feito: fila de quatro avisos alimentada pelos eventos da simulação; relatório completo fica para o painel de cidade |
| E1.6 | Escolher e importar um kit CC0 de construção, com decimação e crédito | R | Arte técnica | E0.1 | 1 | Kit único escolhido, listado em `CREDITOS.md` e dentro do teto de triângulo | revertido em 04/12/2026: o Kenney Castle Kit 2.0 chegou a ser importado, medido e creditado, e o dono do projeto recusou o kit comprado. O kit saiu do repositório, o crédito saiu de `CREDITOS.md` e a construção passou a ser autoral, em `ferramentas/blender/construcoes.py`, com um `.glb` por arquétipo em `assets/modelos/construcao/` e seis peças medidas de 148 a 540 triângulos |

Observação de 30/11/2026, atualizada em 02/12/2026: a textura procedural do terreno foi adiada naquele dia e ficou pronta na fase 12, gerada no fragmento do shader a partir do UV2 do vértice (camada do bioma e variação de tom do hexágono), sem nenhum arquivo de imagem; o contrato com os números e as provas é `25-contrato-fase-12.md`. Em 02/12/2026 ela foi revisada, porque o autor julgou o resultado bem ruim: o defeito principal era a normal média entre tampo e parede, que fazia cada hexágono parecer uma bolha, e o resto do ajuste está na seção 7 do mesmo contrato. A ordem de retomada ficou fechada em 02/12/2026: a altura por hex saiu na fase 13 e o kit de asset era o E1.6. Em 04/12/2026 o E1.6 foi revertido: o dono recusou o kit comprado, e a construção passou a ser modelada no estúdio, no Blender, com fonte versionada e `.glb` gerado.

## Sprint 2, a cidade produz

Objetivo: a cidade deixa de só calcular produção e passa a gastá-la numa fila, com painel para escolher o item e prova headless para cada regra.

| ID | Tarefa | Faixa | Dono | Depende de | Dias | Pronto quando | Estado |
|---|---|---|---|---|---|---|---|
| E2.1 | Fila de produção na simulação, com acumulação por turno e comando `produzir` | S | Simulação | E1.1 | 1,5 | A fila acumula a produção do turno e conclui unidade e edifício | feito: `scripts/sim/jogo.gd` |
| E2.2 | Painel T04 no HUD, aberto com `C` | U | Apresentação | E2.1 | 1 | O painel mostra item em produção, turnos restantes e rendimento da cidade | feito: `scripts/hud.gd` |
| E2.3 | Provas da fila no teste headless | Q | QA | E2.1 | 0,5 | Acumulação, conclusão de unidade e conclusão de edifício rodam sem abrir janela | feito: `tools/teste_sim.gd` |
| E2.4 | Documentação da rodada | P | Produção | E2.2, E2.3 | 0,5 | README e este backlog descrevem a fila e o painel | feito: `README.md` e `docs/estudio/05-backlog.md` |
| E2.5 | Executável Windows portátil | P | Produção | E2.1, E2.2 | 0,5 | `exportar.cmd` gera `build/CivProto.exe` que abre com duplo clique | feito: `export_presets.cfg` e `exportar.cmd` |

Ficaram fora desta rodada, e seguem pendentes: o trabalho de tile mudando o rendimento, a fronteira de território desenhada, as 24 melhorias de terreno em dados e a cidade com kit CC0 em três níveis. A textura procedural do terreno, que estava antes na ordem, ficou pronta na fase 12 (`25-contrato-fase-12.md`); o que segue na frente é a altura por hex e depois o kit de asset, conforme o Sprint 1.

## Sprint 3, unidades e combate (3 dias)

Estado em 01/12/2026: **E3.1, E3.2 e E3.3 prontas**, E3.4 e E3.5 abertas.

| ID | Tarefa | Faixa | Dono | Depende de | Dias | Pronto quando | Estado |
|---|---|---|---|---|---|---|---|
| E3.1 | Unidade: força, vida, movimento, promoção | S | Simulação | E1.1 | 2 | Combate resolve em uma rodada | feito, sem promoção |
| E3.2 | Prévia de dano e de baixa | U | UX/UI | E3.1 | 1 | Número antes do clique bate com o resultado | feito |
| E3.3 | Rival com comportamento básico de expansão e guerra | S | Sistemas | E2.1, E3.1 | 2 | Rival funda cidade e ataca em 60 turnos | feito e provado |
| E3.4 | Bárbaros por acampamento | S | Simulação | E3.1 | 1 | Acampamento gera unidade em 8 turnos | aberto |
| E3.5 | Seleção múltipla e ordem em grupo | U | Apresentação | E3.1 | 1,5 | Duas unidades recebem a mesma ordem | aberto |

O que E3.1 a E3.3 entregaram, para não ser refeito: `scripts/sim/combate.gd` com as fórmulas
puras de dano, retaliação e defesa de cidade; vida, força e alcance nas unidades e vida nas cidades;
`previsao_ataque` que devolve o número antes do clique; captura de cidade com troca de dono; fim de
partida com vitória e derrota por eliminação; `scripts/sim/ia_rival.gd` como função pura que expande,
produz e guerra; e o contrato `08-contrato-combate-ia.md`, que é a fonte da verdade dos três.

## Sprint 4, agendas e diplomacia (3 dias)

| ID | Tarefa | Faixa | Dono | Depende de | Dias | Pronto quando |
|---|---|---|---|---|---|---|
| E4.1 | Perfil de 8 eixos e cálculo de opinião | S | Sistemas | E3.3 | 2 | Opinião muda e a faixa muda a ação da IA |
| E4.2 | Memória com decaimento e diário de promessa | S | Sistemas | E4.1 | 2 | Registro envelhece e some no turno previsto |
| E4.3 | Tela de diplomacia com humor, memória e promessa | U | UX/UI | E4.1 | 2 | Toda variação de opinião tem frase de motivo |
| E4.4 | Tratado, tributo, denúncia e guerra | S | Simulação | E4.1 | 1,5 | Cada ação muda opinião e é registrada |
| E4.5 | Oito líderes com perfil, promessa e segredo | D | Sistemas | E4.1 | 1,5 | Validador aprova os oito e nenhum repete gatilho |

Status em 02/12/2026: **sprint fechado na fase 7**, com `scripts/sim/diplomacia.gd` (643 provas em
`tools/teste_diplomacia.gd`), oito líderes em `data/sim/lideres.json`, a tela de diplomacia no `hud.gd` e a
ligação com a partida em `jogo.gd`. As tarefas E4.1 a E4.5 estão todas de pé, com duas diferenças em
relação ao que está escrito aqui: a partida usa um líder por vez, sorteado pela semente, e a agenda é o
eixo dominante do líder. O registro completo está em `22-contrato-fase-7.md`.

## Sprint 5, fechamento (3 dias)

| ID | Tarefa | Faixa | Dono | Depende de | Dias | Pronto quando |
|---|---|---|---|---|---|---|
| E5.1 | Três condições de vitória e pontuação de Legado | S | Sistemas | E2.1, E3.1, E4.1 | 2 | Partida termina e mostra motivo | feito na fase 8: `scripts/sim/vitoria.gd` (168 provas em `tools/teste_vitoria.gd`), `jogo.estado_partida()` devolvendo fase, tipo, motivo, progresso e legado, painel de fim com o Legado dos dois lados |
| E5.2 | Salvar e carregar com versão de formato | S | Simulação | E1.1 | 1,5 | Salva, fecha, abre e continua igual | feito: `scripts/sim/salvar.gd` na versão 3 com a chave `explorado` e migração das versões 1 e 2, atalhos F5 e F9 na cena, 209 provas em `tools/teste_salvar.gd` |
| E5.6 | Tile, território, fronteira e painel da casa | S + U + R | Simulação, UI e render | E1.1, E2.2 | 6 | Cidade com casas próprias, compra de casa e fronteira desenhada | feito na fase 5: `scripts/sim/territorio.gd` (76 provas), `scripts/fronteira3d.gd` (58 provas), painel da casa na tecla `I`, save v2, 112 provas de cena |
| E5.3 | Tutorial em cinco passos | U | UX/UI | E1.3, E2.2 | 1,5 | Jogador novo funda cidade sem ajuda externa | feito na fase 8: `scripts/sim/tutorial.gd` (113 provas em `tools/teste_tutorial.gd`), cartão no canto inferior esquerdo na tecla `F1`, avanço pelo estado observado da partida |
| E5.7 | Menu de partida | U | UX/UI | E1.3, E5.2 | 1 | Menu com nova partida, continuar, carregar e sair | feito na fase 8: sobreposição no HUD, carregar desabilitado sem arquivo salvo, `F10` reabre, opção de tela cheia |
| E5.4 | Revisão de consistência visual em todas as telas | R + U | Direção de arte | todas | 1 | Nenhuma tela viola as cinco regras da bíblia | feito na fase 9: doze imagens de conferência em `revisao-f9/`, seis em cinza e seis em 400 px, contraste medido nas três cores de texto do cartão (5,30, 7,93 e 4,70) e a revisão escrita em `20-contrato-fase-9.md` |
| E5.5 | Relatório de balance com 20 partidas automáticas | Q | QA | E5.1 | 1,5 | Planilha com turno de vitória e gargalo por era | feito na fase 9: `tools/balance.gd` e `tools/rodar_balance.ps1` jogam 20 partidas com sementes fixas, o resultado está em `21-relatorio-balance.md` (11 por cultura entre os turnos 116 e 196, 4 por dominação entre 59 e 116, 5 pelo Legado no limite) e a saída bruta em `docs/estudio/balance-saida.txt` |

## O que roda em paralelo

```
Sprint 0:  [arte]  [ux]  [ferramentas]  [sistemas]
Sprint 1:  [sim: estado+tech]  [render: shader]  [ui: hud]  [ux: notificação]
Sprint 2:  [sim: fila]  [ui: painel T04]  [qa: provas]  [produção: docs]
Sprint 3:  [sim: combate]  [sim: rival]  [ui: prévia]  [render: modelo de cidade]
Sprint 4:  [sim: agenda]  [sim: memória]  [ui: diplomacia]  [dados: 8 líderes]
Sprint 5:  [sim: vitória]  [save]  [ux: tutorial]  [qa: balance]
```

Regra de ouro do paralelismo: **duas faixas nunca tocam o mesmo arquivo no mesmo sprint.** A faixa de dados publica o JSON antes; a de simulação consome; a de interface só lê o contrato.

## Custo estimado

**Esta conta foi refeita em 01/12/2026 e vale a de [14-fases-e-estimativa.md](14-fases-e-estimativa.md): 35 dias de agente daqui até a versão 1, faixa honesta de 29 a 42, e 45 a 55 dias de agente do zero ao fim.** O número antigo de 17 dias ficou pequeno porque foi escrito antes de o trabalho de tile, de território e de arte entrar no escopo, e antes de as rodadas de entrada consumirem tempo não previsto.

Medida nova: um dia de agente é uma rodada como as de 29/11 e 01/12, que entregaram cada uma de 60 a 200 provas com commit publicado, em 2 a 4 horas de trabalho paralelo. Aproximadamente 4 dos 35 dias são de trabalho mecânico delegável ao motor gratuito: tabela de conteúdo, variação de microtexto e QA de tela.

## Gargalos e riscos

| Risco | Impacto | Mitigação |
|---|---|---|
| Arte 3D sem artista contratado | Alto | Kit CC0 mais shader próprio mais prop procedural, conforme decisão 001. Risco residual: kit com proporção que não combina com o mapa, mitigado por escolher um kit único no Sprint 1 |
| Balanceamento de tecnologia e produção | Médio | Simulação automática de 20 partidas no Sprint 5 |
| Sistema de agenda virar caixa-preta | Alto | Frase de motivo obrigatória em toda variação de opinião |
| Escopo crescer para "Civ completo" | Alto | Lista de corte já fechada em `04-sistemas.md` |
| Interface densa demais | Médio | Teste de leitura em preto e branco e em miniatura |

## Decisões fechadas em 29/11/2026

Registradas em [decisões/001](decisoes/001-licenca-e-plataforma.md):

1. **Licença proprietária**, todos os direitos reservados, com `LICENSE` explícito e `CREDITOS.md` obrigatório. Abertura futura é possível e o caminho é trocar um arquivo.
2. **Repositório privado**, sem publicação. Revisto em 13/12/2026: o repositório passou a público para leitura, e a licença continua proprietária, sem direito de uso.
3. **Windows** como plataforma de desenvolvimento e de exportação da versão 1.
4. **Sem artista contratado.** Arte vem de fonte versionada e `.glb` gerado, shader próprio e prop procedural.

## Em aberto

1. **Nome do jogo.** O repositório segue como `civ-proto`. Renomear preserva issues, ajustes e clones.
2. **Kit de asset desenhado no mapa.** Encerrado em 04/12/2026: o kit CC0 foi escolhido, importado, decimado e creditado em 02/12/2026, mas o dono o recusou, ele saiu do repositório (seção 11.2 de `26-contrato-fase-13.md`) e a cidade passou a usar os `.glb` autorais de `assets/modelos/construcao/`. O que continua em aberto na arte da cidade é a lista da seção 11.3 daquele contrato.
3. **Registro de marca no INPI.** Opcional e independente do código. Custa taxa por classe, que eu levanto se você quiser seguir.
4. **Campo de efeito no contrato dos dados.** Resolvido em parte na fase 11: a versão 2 do schema tem
   `defesa` e `manutencao` no edifício e `manutencao` na unidade, e o validador confere os dois. Continua
   em aberto o `efeito` genérico, que serviria para qualquer campo novo sem mexer no schema outra vez.

## Estado das pendências em 08/12/2026

Escrito na madrugada de 08/12/2026 e atualizado em 09/12/2026, depois da bateria de 33 suítes com
13.412 provas e 0 falhas e do portão de fontes fechando `RESULTADO: ok` nos 37 `.glb`. O que segue é o que **depende de
decisão do dono** e o que **ainda não existe**, separado do que já está no repositório.

### Depende do dono

1. **Vitória por cultura: feita.** O dono escolheu o caminho de Civ V, com influência por rival e a obra
   Utopia fechando, e ele está ligado (`modelo: influencia_por_rival` em `data/sim/vitoria.json`): 1 rival
   para dominar, faixas Dominante 150, Influente 100, Conhecido 50, Desconhecido 0, e a Utopia de 600 de
   produção exigindo Dominante com todos. A medição que separou as faixas foi feita em 11 partidas: as 7
   derrotas ficaram entre 24 e 95 por cento de influência e as 4 vitórias entre 137 e 241 por cento. O
   requisito começou em Influente (100) e subiu para Dominante (150) porque no turno 1 os dois lados têm 1
   de cultura, 1 contra 1 dá 100, e a Utopia nascia liberada: a IA do rival afundava 600 de produção nela e
   a partida de 60 turnos terminava com o rival em uma cidade e nenhuma unidade. Detalhe em
   [59-vitoria-por-cultura](59-vitoria-por-cultura.md).
2. **Cancelar pesquisa: feita.** O dono escolheu guardar a sobra no nó, como o Civ V faz: cancelar para a
   ciência de entrar naquele nó, e o que já entrou fica esperando lá, sem sumir. É o que
   `cancelar_pesquisa` faz: guarda o `acumulado` no mapa `progresso` do dono, zera o acumulado corrente e
   deixa `atual` vazio. Voltar ao nó retoma o valor guardado, trocar de nó guarda os dois lados, e a
   tecnologia concluída apaga a entrada do mapa. O save subiu para a versão 6 por causa desse mapa
   (`scripts/sim/salvar.gd:25`), o botão Cancelar mora no rodapé do painel de tecnologia e as provas
   estão em `_conferir_cancelar()` de `tools/teste_pesquisa.gd`. Falta só o dono jogar e dizer se o
   texto do aviso está claro. Ver [58-eureka-e-desconto](58-eureka-e-desconto.md), seção 3.
3. **As treze renomeações: feitas, com o aval do dono item por item.** Ele aprovou as treze em
   08/12/2026, às 11h52, e escolheu Pompeia para a última cidade de Roma. Ficaram assim: Banca virou
   Sistema Bancário, Imprensa virou Tipografia (o edifício continua Imprensa), Telecomunicação virou
   Telecomunicações, Nave virou Nave Espacial, Usina virou Usina Termelétrica, Reator virou Reator
   Nuclear, Domo virou Domo Habitacional, Blindado virou Tanque, Jato virou Caça a Jato, Arqueiro de
   Pluma virou Atlatlista, Thomas Jefferson saiu de o Explorador para o Fundador, Dom Pedro II saiu de
   o Pacificador para o Magnânimo, e Cartago virou Pompeia na lista de Roma. São treze e não doze porque
   a contagem antiga juntava a troca de Cartago com as outras. Nenhum `id` mudou, então nenhuma delas
   mexe em save, em pré-requisito de tecnologia ou em caminho de modelo 3D. O nome de tela da Nave no
   painel de vitória (`NOMES_DAS_OBRAS`, em `scripts/sim/vitoria.gd`) acompanhou, e o nome mais largo
   agora é Usina Termelétrica, com 128 px numa linha de 324 px; o mais largo da tela de pesquisa é
   Sistema Bancário, com 142 px numa coluna de 224 px.
4. **O desconto de pesquisa: 10 por cento em todo nó com pré-requisito, decidido pelo dono.** A regra
   está ligada e provada. O ensaio anterior descontava 15 a 25 por cento em cinco nós e economizava 716
   de 26.880 (2,66 por cento); a regra do dono declara 10 por cento nos 45 nós que têm pré-requisito e
   economiza 2.690 de 26.880, ou 10,01 por cento. A opção foi apresentada a ele com 9,94 por cento, a
   diferença é de sete centésimos. A outra leitura de "10 por cento por nó de pré-requisito", que
   multiplicaria o desconto pelo número de pré-requisitos, daria 19,62 por cento e não é a que está no
   código. Ver [58-eureka-e-desconto](58-eureka-e-desconto.md), seções 2.1 e 9.
5. **Corte no plano da IA.** Desde 12/12/2026 o turno é `82%` IA: `63,1` dos `70,69` ms de média, com o
   lado do jogo em `13,3` ms depois de quatro rodadas de corte. Mexer no plano muda o que o rival decide,
   então a regra desta frente (estado congelado) não cobre. As duas peças candidatas estão medidas:
   `ia_plano` `25,23` ms por turno, recalculado por completo a cada turno embora a maior parte das
   decisões não mude, e a lista de produção da visão `10,20` ms por turno. Ver
   [77-a-casa-vira-um-numero-e-a-utopia-para-de-montar-o-retrato](77-a-casa-vira-um-numero-e-a-utopia-para-de-montar-o-retrato.md),
   seção 7.

### Ainda não existe

1. **Geometria nova das peças 3D.** As 28 peças de unidade somam, medidas em 10/12/2026 pelo
   `ferramentas/checar_fontes.py`: 15.992 triângulos e 32.529 vértices. Quinze delas, as que saem
   do Blender, já são o estilo soldadinho de brinquedo, com 776 a 1.284 triângulos cada uma e cor
   de vértice própria; as outras treze saem do texto `forma` e ficam entre 136 e 158
   triângulos, com um nó único `forma_mesh`. As 8 peças de cenário somam 724 triângulos e 2.172
   vértices, e as 6 de construção somam 1.674 e 3.314. Toda peça tem fonte versionada, e o mapa
   entre peça e fonte é conferido pelo portão: ver [60-modelos-3d](60-modelos-3d.md), seção 37. O que
   mudou em 08/12 foi a proporção, o portão de
   envelope por classe, as duas peças aéreas (jato/drone e helicóptero), o blindado, o elefante de
   guerra, o carro de guerra, o mecha, o canhão, o veleiro, o mosquete, o cavalo leve, a galera e o drone de combate, que
   tiraram a família aérea, o carro de combate, o elefante, o carro de guerra, o mecha, as duas armas
   de tubo, as duas unidades de vela, a infantaria de arma de fogo, a cavalaria e o drone da lista de
   silhueta emprestada. Depois disso a galera tirou o trirreme do barco, que saiu do catálogo, e as quatro
   peças de infantaria antiga (espadachim, batedor, fundibulário e piqueiro) tiraram o batedor, o
   fundibulário, o espadachim e o piqueiro do guerreiro, em 146, 132, 154 e 128 triângulos,
   números que hoje são história: as seis foram refeitas no Blender em 09/12/2026, com 776
   triângulos cada uma, e as fontes velhas estão aposentadas em
   `ferramentas/forma/_aposentado/`. O último empréstimo declarado acabou: nenhuma unidade do jogo
   desenha a malha de outra família. Faltam também enfeite, estado de dano e animação. Detalhe em
   [60-modelos-3d](60-modelos-3d.md), seções 24, 26 e 37.

   **A lei do braço e o medidor de silhueta, fechados em 10/12/2026.** O Opus 5.5 reprovou as catorze
   peças, e a causa era de sistema: a arma ia por coordenada fixa e o antebraço dobrava contra o peito
   para a mão chegar perto dela. A mão virou entrada do sistema e o cotovelo é resolvido por cinemática
   inversa de dois ossos, com `OSSO_BRACO` 0,100 e `OSSO_ANTEBRACO` 0,115: o construtor cobra
   `(mao - ombro).length` menor ou igual a 0,215, proíbe antebraço e mão dentro do tronco e mantém o
   punho no eixo da arma. A maior das 28 empunhaduras ficou em 0,213. O julgamento a 40 pixels também
   virou teste: `ferramentas/silhuetas.py --portao` projeta as catorze peças de infantaria em X-Z,
   normaliza a altura, e reprova peça com assinatura menor que 12 por cento da própria área ou par com
   0,80 de sobreposição em contenção e em IoU ao mesmo tempo. Ele entrou como portão **4e** do
   `build/portoes.ps1` e pegou o par legião e espadachim com 0,931 de contenção. Com o teto de 2.500
   triângulos por peça de infantaria, autorizado pelo dono no mesmo dia, as 28 peças de unidade somam
   15.992 triângulos e 32.529 vértices, o medidor fecha em 14 peças, núcleo de 96
   pixels, 0 pares de mesma peça e 0 falhas, e a suíte de modelos está em 275 provas. O que segue feio,
   medido na folha: a prancha do atlatlista lê como remo, o rolo do colono lê como barril, o guerreiro é
   marrom inteiro fora a cabeça da clava e a besta é a peça mais fraca a 40 pixels. Ver
   [60-modelos-3d](60-modelos-3d.md), seções 38 e 39, e [02-arte](02-arte.md), seção **A lei do braço e
   o medidor de silhueta**.
2. **Retrato a partir de foto para os outros 15 líderes.** Só o Vargas tem foto de referência. As outras
   quinze placas nasceram de texto e podem não lembrar a figura histórica. O caminho para corrigir já
   existe e está provado (`ferramentas/retratos/retrato_da_foto.py`), falta a foto de cada um. Ver
   [57-retrato-a-partir-de-foto](57-retrato-a-partir-de-foto.md).
3. **Quatro riscos de estabilidade medidos em 10/12/2026.** Uma auditoria de leitura, que não rodou o
   jogo, achou estes pontos em aberto depois de a gravação atômica e a gravação ao sair entrarem na
   mesma rodada (ver [10-salvar-carregar](10-salvar-carregar.md)):
   - **Turno da IA na thread principal.** `IA_RIVAL._distancias` é um Dijkstra com fila por varredura
     linear e `abertos.remove_at`, custo quadrático por chamada, e `planejar` chama uma vez por unidade
     que anda. `Jogo.avancar_turno` percorre todos os donos sem `await` e sem timeout, então no mapa
     grande com seis povos a janela congela no comando de virar turno. Correção: uma distância por dono
     em vez de uma por unidade, ou o turno fatiado com `await` entre donos.
   - **Carga que falha no meio.** `_carregar_partida` não chama `Salvar.conferir` antes de
     `jogo.carregar_retrato`, e `carregar_retrato` já trocou semente, mapa, turno, jogadores, unidades,
     cidades, explorado e melhorias quando pode devolver falso. No falso só aparece o aviso: a cena
     desenhada e a simulação ficam de partidas diferentes e cada comando age em casa que o jogador não vê.
     Correção: conferir antes de tocar em `jogo` e montar a partida num objeto novo.
   - **Tipo confiado na leitura.** `carregar_retrato` faz `var jd: Dictionary = j` em jogadores,
     unidades e cidades, então entrada que não é dicionário estoura erro de tipo no meio da carga, e
     `_dict_para_tile` devolve `Vector2i.ZERO` para casa torta, o que põe unidade na casa (0,0) sem erro
     nenhum e o F5 seguinte grava a corrupção de volta. `Salvar.conferir` não olha `jogadores`,
     `largura`, `altura` nem `semente`, então o arquivo aparece válido na lista.
   - **Sem gravação por turno.** A saída já grava (o X da janela e o Sair do menu), mas uma queda do
     processo no meio da partida ainda custa tudo desde o último F5. Fechar isto pede um slot de
     autosave separado, senão o automático passa por cima do save do jogador.

### Fechado na madrugada de 08/12/2026

O modelo de cultura que o dono escolheu fechou a tela inteira em 08/12/2026: a barra de cultura do HUD
responde por `texto_da_cultura()` (`scripts/hud.gd:4863`) e tem prova em `teste_acessibilidade`; a
Utopia está em `data/sim/edificios.json` e entra na lista de construção de quem já é Dominante com
todos os rivais (`scripts/sim/jogo.gd:2834-2841`), e a IA a produz pela mesma lista de obras; `jogo.gd`
publica o `modelo` e a lista `utopia_concluida`, que o save carrega e a tela de partida nova mostra. O
que segue em aberto é só o gosto: o dono ainda não jogou uma partida inteira com essa vitória. Detalhe
em [59-vitoria-por-cultura](59-vitoria-por-cultura.md).

Três dos ganchos que a [cobertura de prova](50-cobertura-de-prova.md) listava como pendentes passaram a
existir, cada um com prova na suíte que já existia, sem suíte nova: retrato por semente e caixa do adorno
em `teste_retrato` (150 para 165), aviso de fim de era em `teste_pesquisa` (148 para 154) e o tipo `era`
no filtro de notificação em `teste_eventos` (95 para 97).

A placa parada da `rainha_do_rio` era a única da família que nunca passou pelo img2img: saiu mais clara,
com o rosto menor e com pontilhado de papel, ao lado de três irmãs firmes. `ferramentas/retratos/
base_neutra.py` refaz só essa chapa pela receita das outras, carimba o md5 em `enquadramento.json` e fica
no repositório para as próximas. A prova de tela são as três capturas de diplomacia da mesma partida
(`capturas/cap-dip-neutra.png`, `-cordial.png`, `-guerra.png`), com o log dizendo a faixa armada e o
humor que o HUD escolheu. Detalhe em [56-retrato-enquadrado](56-retrato-enquadrado.md).

A limpeza técnica da mesma madrugada achou dez constantes de arquivo que nenhum `.gd` lia, com
`ferramentas/checar_mortos.py`, e resolveu as dez: nove eram sobra de tela que mudou de ideia e
saíram, e `DISTANCIA_MINIMA_DOS_INICIOS` era regra viva que morava no jogo e estava escrita como
literal duas vezes em `teste_sim.gd`, que agora lê o número do jogo. A limpeza não mexeu em nenhum
pixel: as três capturas de diplomacia refeitas depois dela saíram com o mesmo MD5 das commitadas.
Detalhe em [07-testes](07-testes.md), seção "O que a bateria não vê".

Ainda na mesma madrugada, o gerador dos tokens entrou no repositório. `scripts/ui/tokens.gd` se dizia
arquivo gerado e mandava rodar `python build/gerar_tokens.py`, que nunca esteve no repositório nem em
`build/`, que o git ignora: o arquivo de tokens não podia ser refeito a partir do que estava
commitado. Agora `ferramentas/paleta/gerar_tokens.py` e `ferramentas/paleta/paletas.py` são versionados;
o primeiro escreve as três direções em `build/` e, com `--instalar`, grava a direção B em
`scripts/ui/tokens.gd`. A prova é o próprio `tokens.gd`: rodar o gerador outra vez devolve o arquivo
que está commitado, e o diff da instalação muda só o cabeçalho que ensina o comando.

O gancho do retrato por semente ganhou consumidor em 08/12/2026: a tela de partida nova mostra, antes
de o jogador escolher a nação, o líder que a semente sorteia. A regra do sorteio mora numa função só,
`Jogo.povo_do_sorteio(ids, semente)`, que a tela e o motor chamam, então o cartão não pode mostrar um
líder e a partida começar com outro. O cartão é um `Panel` fora de `_botoes_lider` e fora do Tab,
porque mostra o sorteio e não é uma escolha; com a nação escolhida ele dá lugar aos cartões de líder de
verdade. A placa que ele desenha é a do catálogo; a reserva documentada, `Retrato.por_semente`, vale
quando a nação sorteada não tem líder no catálogo, caso que os 16 líderes de hoje não alcançam e que a
prova cobre com um catálogo sintético. `teste_escolha` foi de 294 para 330 provas. Ver
[50-cobertura-de-prova](50-cobertura-de-prova.md), seção 7, e [07-testes](07-testes.md).

1. **Caixa do adorno** existe em `RETRATO.caixa_do_adorno()`. A medida pegou uma regressão real: o
   penacho passava do topo da placa em quatro das oito silhuetas altas. O conserto está dentro do
   desenho, e a placa gravada cobre o busto vetorial na tela de partida nova, então a mudança não
   aparece nas 16 placas instaladas.
2. **Aviso de fim de era** está ligado no avanço do turno: quando a última tecnologia da era conclui, sai
   uma notícia `"<povo> entrou na era <nome>."`, com o nome da era como a tela escreve. O estado é
   derivado da lista de concluídas, então este gancho não mudou a versão do save, que subiu para 6
   pelo cancelar pesquisa.
3. **Peças aéreas** existem: `ferramentas/forma/aereo.forma` desenha o jato,
   `ferramentas/forma/helice.forma` desenha o helicóptero e `ferramentas/forma/drone.forma` desenha o
   drone de combate desde 08/12/2026, 156, 156 e 152 triângulos, com arquétipo próprio e tinta mais
   escura que a da infantaria. `teste_modelos` foi de 88 para 100 provas com as duas primeiras e de
   183 para 189 com o drone. Desde 08/12/2026 as duas voam na vista: 0,20 de deslocamento em y e um
   disco de sombra no tampo, porque o sol da cena não desenha sombra de peça desse tamanho. O disco
   saiu do hexágono: é um círculo de 24 lados, raio 0,34 e alfa 0,45, com a borda dissolvida por alfa de
   vértice e deslocado 0,10 no sentido do sol para sair de baixo da peça. Em 08/12/2026 descobriu-se que
   o disco quase não aparecia porque o tampo do tile também é transparente e era desenhado depois dele:
   `render_priority = 1` no material resolveu, e a suíte foi de 189 para 199 provas. O que continua
   faltando é animação de rotor e animação da hélice impulsora do drone. Ver
   [60-modelos-3d](60-modelos-3d.md), seções 9, 19, 20 e 21.
4. **Blindado** existe: `ferramentas/forma/blindado.forma` desenha o carro de combate com duas
   esteiras, casco de frente inclinada, torre e canhão, 136 triângulos, com arquétipo próprio e
   contraste de 1,99 contra o tile da cidade. `teste_modelos` foi de 100 para 108 provas com ele. O
   que continua faltando é recuo de canhão, torre girando e esteira animada. Ver
   [60-modelos-3d](60-modelos-3d.md), seção 10.
5. **Elefante de guerra** existe: `ferramentas/forma/elefante.forma` desenha o corpo, duas patas
   largas, cabeça, orelhas, tromba, presas e o howdah com torre, 152 triângulos, com arquétipo
   próprio, mais alto que o cavalo e com contraste de 2,00 contra o tile da cidade. `teste_modelos`
   foi de 108 para 117 provas com ele. O que continua faltando é tromba articulada, orelha dobrada
   e marcha animada. Ver [60-modelos-3d](60-modelos-3d.md), seção 11.
6. **Carro de guerra** existe: `ferramentas/forma/carro.forma` desenha o cavalo, a vara, o caixote,
   o condutor e as duas rodas de seis lados, 154 triângulos, com arquétipo próprio, entre o cerco e
   o soldado em altura, e contraste de 2,07 contra o tile da cidade. `teste_modelos` foi de 117 para
   125 provas com ele. O que continua faltando é raio na roda, rédea no condutor e roda girando.
   Ver [60-modelos-3d](60-modelos-3d.md), seção 12.
7. **Mecha** existe: `ferramentas/forma/mecha.forma` desenha o andarilho de quatro pernas, o corpo baixo
   de 0,52, a torre, os dois motores, a cabeça e a viseira, 158 triângulos, com arquétipo próprio, mais
   alto que o soldado e contraste de 1,99 contra o tile da cidade. `teste_modelos` foi de 125 para 132
   provas com ele. O que continua faltando é canhão, joelho nas pernas e marcha animada.
   Ver [60-modelos-3d](60-modelos-3d.md), seção 13.
8. **Canhão** existe: `ferramentas/forma/canhao.forma` desenha o tubo em 20 graus, a alma, a munição
   e as duas rodas de seis lados, 144 triângulos, com arquétipo próprio, mais largo que o cerco e
   contraste de 2,02 contra o tile da cidade. `teste_modelos` foi de 132 para 140 provas com ele. O
   que continua faltando é recuo, reparo, criados, cavalos e fumaça. Ver
   [60-modelos-3d](60-modelos-3d.md), seção 14.
9. **Veleiro** existe: `ferramentas/forma/veleiro.forma` desenha o casco de sete pontos, o castelo
   de popa, dois mastros e dois panos em alturas diferentes, 140 triângulos, com arquétipo próprio e
   contraste de 1,85 contra o tile, o mais claro do catálogo de propósito. `teste_modelos` foi de 140
   para 148 provas com ele. O que continua faltando é cordame, bandeira, escotilha e portal de
   canhão. Ver [60-modelos-3d](60-modelos-3d.md), seção 15.
10. **Mosquete** existe: `ferramentas/forma/mosquete.forma` desenha o soldado de arma de fogo, com o
   cano na diagonal cruzando o peito, o helmo largo e a mochila atrás, 144 triângulos, com arquétipo
   próprio e contraste de 1,59 contra o tile da cidade. `teste_modelos` foi de 148 para 155 provas
   com ele. O que continua faltando é baioneta, correia, fecho de pederneira e estado de tiro. Ver
   [60-modelos-3d](60-modelos-3d.md), seção 16.
11. **Cavalo leve** existe: `ferramentas/forma/cavalo_leve.forma` desenha o cavalo com o cavaleiro de
   tronco estreito, a coluna de topo reto no lugar do helmo e o sabre deitado a 40 graus, 146
   triângulos, com arquétipo próprio e escala 1,12, o que dá 0,90 de altura no jogo. `teste_modelos`
   foi de 155 para 164 provas com ele, e o hussardo e o guarda imperial deixaram de desenhar o
   guerreiro. O que continua faltando é sela, plume, mão no sabre, galope e estado de dano. Ver
   [60-modelos-3d](60-modelos-3d.md), seção 17.

12. **Galera** existe: `ferramentas/forma/galera.forma` desenha o casco de nove pontos, o esporão na
   proa, o convés de popa, um mastro e a vela latina triangular, com três remos de cada lado, 150
   triângulos, com arquétipo próprio e escala 1,20, o que dá 0,74 de altura no jogo. Ela substituiu o
   arquétipo do barco em vez de nascer ao lado, então o barco saiu do catálogo e as dezenove peças
   continuaram dezenove. `teste_modelos` foi de 164 para 167 provas com ela, e o trirreme e a galera
   deixaram de dividir a mesma peça. O que continua faltando é pá de remo, remador, cordame, leme de
   popa e estado de dano. Ver [60-modelos-3d](60-modelos-3d.md), seção 18.

### Fechado na noite de 08/12/2026

Três frentes entraram depois da madrugada, e a reforma da árvore veio junto, mudando o que o
jogador vê no mapa e na abertura. A bateria fechou em 33 suítes e 13.396 provas, com 0 falhas, e o
autoteste de cena em 682 provas ok.

1. **Inspeção da casa no ponteiro.** `scripts/tile_info.gd` classifica a casa em bioma, relevo,
   rendimento, passagem, dono, unidade e melhoria, e `scripts/ui/inspecao.gd` desenha o cartão na
   camada 4, com 280 px de largura e teto de 12 linhas (`:25`, `:27` e `:41`). O cartão tem três
   cabeçalhos, TERRENO, RENDIMENTO e OCUPAÇÃO (`:45-49`), mostra a melhoria dentro de OCUPAÇÃO
   quando ela existe, e não intercepta clique nem ponteiro. O gancho `_inspecionar` mora em
   `scripts/main.gd:3115` e é chamado por `_realce_do_ponteiro`. `tools/teste_inspecao.gd` cobre
   816 casas, sete provas por casa mais 61 fixas, 5.773 provas. Continua em aberto o gosto: o dono
   ainda não aprovou enxugar o cartão.
2. **Floresta de árvore de verdade no mapa.** `scripts/arvores.gd` monta a mata com três peças,
   de nove a dezesseis árvores por casa de floresta, uma `MultiMeshInstance3D` por peça e semente
   tirada do endereço da casa, então a mesma casa desenha a mesma mata em toda execução. A peça
   nasce dentro de 0,66 do centro do hexágono, com folga mínima de 0,145 entre troncos, e cresce
   junto com o tampo, com a altura final presa entre 0,15 e 0,70. `tools/teste_arvores.gd` cobre a montagem, a altura, a tinta e o teto, em 92
   provas. O que continua faltando é casca, galho, árvore caída e variação de copa dentro da mesma
   peça. Ver [60-modelos-3d](60-modelos-3d.md), seção 23.
3. **A reforma da árvore.** A primeira versão da frente ainda era o ovo de cinco lados com 36
   triângulos e tronco escondido, que a câmera de cima lia como pedra verde. O dono duvidou da
   captura e a peça foi refeita em três modelos com tronco à mostra: a folhosa de três lobos, com
   208 triângulos; o pinheiro de cinco camadas giradas, com 130; e a baixa, larga e achatada de
   propósito, com 134. O teto próprio é 220 triângulos por peça (`scripts/arvores.gd:28`), separado
   do teto de 60 do cenário, porque o custo do `MultiMesh` é por instância e não por chamada de
   desenho. Continua em aberto o gosto: o dono ainda não decidiu o tom de verde.
4. **Consulta de atualização na abertura.** `scripts/atualizacoes.gd` consulta um manifesto JSON
   por HTTP, com tempo limite de 5 s, e trabalha com cinco estados: ocioso, consultando, atualizado,
   disponível e falha. O endereço padrão é `https://servidor.tail056d02.ts.net/versao.json`, e o
   botão "Buscar atualizações" fica na tela de título, fora dos cinco itens do menu e dos seis
   botões contados dentro da partida. O jogo nunca se substitui: quando há versão nova, o botão só
   abre o download com `OS.shell_open`, em `scripts/main.gd:638`. `tools/teste_atualizacoes.gd`
   cobre os cinco estados, o manifesto, o endereço e o tempo limite, em 177 provas. Continua em
   aberto a publicação: falta a build nova no servidor do dono com a versão do manifesto igual à
   do jogo.

5. **As quatro peças de infantaria.** Espadachim, batedor, fundibulário e piqueiro desenhavam o
   guerreiro, então quase toda a infantaria antiga aparecia igual no mapa. As quatro ganharam `.forma`
   próprio em `ferramentas/forma/` e GLB em `assets/modelos/`, com 146, 132, 154 e 128 triângulos,
   dentro do teto de 160 por peça de unidade. `scripts/modelos3d.gd` ganhou classe, faixa, envelope,
   tinta e arquétipo para as quatro, e o catálogo foi de dezoito para vinte e dois arquétipos de
   unidade. `tools/teste_modelos.gd` foi de 220 para 239 provas e a captura `build/cap_unidades_b.png`
   mostra as silhuetas no mapa, sem HUD. Em 09/12/2026 a legião ganhou peça própria, de 154
   triângulos, com o catálogo em vinte e três arquétipos, a suíte em 243 provas e a captura
   `build/cap_unidades_c.png`. Na madrugada seguinte a legião foi refeita no Blender, com 776
   triângulos, cor autoral e teto de 800, o que levou a suíte a 246 provas e a captura a
   `build/cap_legiao3.png`. Na manhã de 09/12/2026 as 23 peças de unidade ganharam material com
   textura compartilhada, gerada em memória e projetada em triplanar, o que levou a suíte a 250
   provas e a captura a `build/compara_grao.png`. Em 10/12/2026 a legião trocou a sarissa macedônia e
   o escudo redondo pelo pilum e pelo scutum retangular romanos, que é o equipamento da única unidade
   exclusiva de Roma, e no mesmo dia a peça foi revisada no render ampliado: o umbo de oito lados, que
   lia como pedra amassada, virou calota de dezesseis lados sobre prato escuro, o aro do escudo passou
   a ter a largura do painel em vez de 10 por cento a mais, a ponta do pilum escureceu e a luva virou
   colar cônico. A peça fechou em 1.284 triângulos, caixa de 0,450 por 0,238 por 0,800 e volume de
   0,0856 sob o teto de 0,0900, e no medidor de silhueta ela tem a maior assinatura das catorze
   peças, 0,83 da área contra 0,70 do besteiro. Ver [60-modelos-3d](60-modelos-3d.md), seções 24, 26,
   28 e 40.

6. **Roteiro de publicação.** Publicar à mão era o passo que faltava entre a build e quem testa, e
   ele virou um comando: `ferramentas/distribuir.ps1 -Versao 1.0.1 -Notas "..."` sobe a versão no
   `project.godot`, exporta pelo `exportar.cmd`, empacota o zip, escreve o manifesto e envia os dois
   por `scp` para `/srv/civproto`, e no fim confere o manifesto publicado por HTTP. O manifesto sai
   escrito à mão, com fim de linha LF e escape de aspas e barra, porque é o arquivo que o jogo lê. O
   interruptor `-SemEnviar` faz a build inteira e para antes do `scp`, e foi assim que o roteiro foi
   provado em 08/12/2026: exportou 112,1 MB de executável, zipou 43,5 MB e escreveu o manifesto sem
   tocar no servidor. O servidor respondeu ao teste de leitura, com o serviço `civproto-release`
   ativo e o funnel do tailscale de pé. O que falta é só a palavra do dono para rodar sem
   `-SemEnviar`, porque o envio troca o zip que o amigo dele vai baixar.

### Fechado na tarde de 11/12/2026

Seis frentes entraram juntas, definidas a partir da análise do Opus 5.5 sobre o estado do projeto.
A bateria fechou em 34 suítes e 13.700 provas com 0 falhas, o autoteste de cena em 748 provas ok, e
os sete portões de `tools/portoes.ps1` saíram com código 0 e `RESULTADO: ok`.

1. **O turno e a IA rival.** A vez dos seis povos caía no mesmo lugar e custava caro: p50 de
   1.653,52 ms e p95 de 5.502,51 ms por turno, com total de 405.626 ms em 200 turnos num mapa 40 por
   30. Três podas, todas sem mexer no resultado: uma dívida por dono em vez de uma por unidade, um
   mapa de cidades compartilhado entre fundação e caminhada, e busca em largura com o raio declarado
   cortando a profundidade. Uma quarta poda veio depois do perfil novo: a busca de custo da marcha
   passou a cortar no raio de movimentos da peça, que era o limite que quem chamava já aplicava.
   Agora p50 393,00 ms, p95 1.385,54 ms, total 108.075 ms: 4,21 vezes no p50 e 3,75 no total, com a
   assinatura de estado idêntica byte a byte em 20 conferências em cada etapa. O critério de p95 em
   100 ms que a análise propôs **não** foi atingido, e a nota diz onde ficou o que sobrou: a grade
   da visão remontada por dono, as opções de cidade e a marcha, que ainda faz uma busca por peça.
   `tools/teste_ia.gd` em 193 provas. Ver
   [61-turno-e-ia-medidos](61-turno-e-ia-medidos.md). As duas podas seguintes, do mesmo dia, cortaram
   mais: p50 145,75 ms, p95 196,59 ms e total 27.769 ms, com as mesmas assinaturas. Ver
   [67-quinto-e-sexto-corte-do-turno](67-quinto-e-sexto-corte-do-turno.md).
2. **Gravação automática por turno.** O save por turno entra com 40 amostras medidas em 8,27 ms no
   p50, 10,38 ms no p95 e 11,96 ms no pior caso, contra orçamento de 30 ms no p95, com arquivo de
   38.053 bytes e 0 falhas. `scripts/sim/salvar.gd` subiu para a versão 6 de formato, e a prova de
   que o arquivo abre depois de o jogo morrer no meio do `taskkill` foi executada com
   `tools/prova_autosave.gd`: a cena de verdade, com janela, gravou o turno 21 em 11.596 bytes, o
   `taskkill /F` matou o processo e um segundo processo reabriu o mesmo arquivo no turno 21 com a
   assinatura `25d412a6e0d882ee` igual nas duas leituras. Ver
   [62-partida-automatica](62-partida-automatica.md).
3. **Portões com código de saída.** `tools/portoes.ps1` virou a porta única de veredito: sete
   portões, cada um com código de saída e marcador no log inteiro, espelho em `build/portoes.txt` e
   log por portão em `build/portoes_logs`. O teste de injeção foi de 26 para 28 casos, todos verdes,
   e a fixture de cada portão passou a usar a linha que o processo imprime de verdade. Foi assim que
   o 4e caiu na primeira rodada real: o marcador procurava `0 falhas` e o script escreve
   `falhas: 0`, e a fixture antiga escondia isso porque repetia o texto do comentário. Ver
   [63-portoes-com-codigo-de-saida](63-portoes-com-codigo-de-saida.md).
4. **Tela larga e cartão adaptativo.** `tools/medir_escala.gd --medir-escala` fechou com 0 falhas em
   nove resoluções, de 640 por 360 a 3840 por 2160, incluindo a janela do dono em 2410 por 1439 e a
   tela cheia em 3440 por 1440, que mede 1,8221 de escala, 282 hexágonos e barra de 102 px. Os
   cartões deixaram de ter altura fixa e a tela de tecnologia passou a rolar dentro do cartão em vez
   de esconder o rodapé. Ver
   [64-tela-larga-e-cartao-adaptativo](64-tela-larga-e-cartao-adaptativo.md).
5. **O colono e a base a 40 px.** `tools/medir_leitura.gd` mede a leitura das sete classes de base a
   40 px de altura de peça, na janela de verdade, com 38 provas e 0 falhas. A pegada do prato do
   guerreiro mede 1.531,4 px², a malha inteira 1.616,8 px² e o aro 85,4 px². O pior par de classes
   em Jaccard é corpo contra aéreo em 0,332, acima do limite de 0,25, e a pior variação de área sob
   giro é 0,65 por cento no cerco, contra teto de 2 por cento. A primeira rodada desta ferramenta
   deu 24 falhas com área 0,0 em todas as classes, e o defeito era a rasterização da máscara: o
   ponto de amostra dividia por `AMOSTRAS` duas vezes e caía fora da unidade das faces. Ver
   [65-colono-e-base-a-40-px](65-colono-e-base-a-40-px.md).
6. **A silhueta a 52 graus.** O portão 4e de `ferramentas/silhuetas.py` passou a medir duas vistas:
   a frontal de sempre e a inclinação de 52 graus, que é o `pitch_deg` da câmera do jogo. Com 14
   peças, 0 pares gêmeos, 2 pares na faixa de alerta registrada e 0 falhas. O núcleo comum, o pixel
   que as 14 peças dividem, sobe de 96 px na frontal para 209 px a 52 graus: a vista inclinada
   esconde mais do que cada peça tem de diferente, e é por isso que o limite próprio passou a valer
   nessa vista. Ver [66-silhueta-a-52-graus](66-silhueta-a-52-graus.md).

### Fechado na noite de 11/12/2026

Duas podas a mais no avanco de turno, sem mudar o que o jogo faz. A primeira deu memoria ao
rendimento das casas dentro do bloco dos donos do `avancar_turno`: a chave guarda o id da cidade, a
populacao e o raio, e a memoria so acende dentro do bloco, onde o mapa nao muda e melhoria nao e
escrita. A segunda tirou a conta repetida de TERRITORIO.melhor_conjunto, que recalculava o
rendimento de todas as casas ainda disponiveis a cada rodada da selecao. Resultado em 200 turnos no
mapa 44 por 30: p50 393,00 -> 145,75 ms, p95 1.385,54 -> 196,59 ms, maximo 1.770,60 -> 216,91 ms e
total 108.075 -> 27.769 ms, com as 20 assinaturas de estado identicas e a tabela de 540 turnos
conferida em tools/teste_ia.gd. A bateria fechou em 34 suites e 13.700 provas, autoteste em 748 e
RESULTADO: ok. O criterio de p95 em 100 ms continua nao atingido, e o que sobrou esta na visao e no
plano do rival. Ver [67-quinto-e-sexto-corte-do-turno](67-quinto-e-sexto-corte-do-turno.md).

### Fechado na tarde de 11/12/2026

O setimo corte do turno tirou a grade da visao de dentro do laco dos donos: ela nao depende de
quem pergunta, entao passou a ser montada uma vez por versao e dividida entre os seis donos do
turno, com a versao avancando nos quatro pontos em que a grade muda (melhoria erguida, casa
anexada, cidade fundada e cidade tomada). O mesmo corte deu memoria a distancia em passos do
plano do rival, que so depende da topologia do mapa e agora vale de um turno para o outro. Em
200 turnos no mapa 44 por 30, medidos em par de rodadas minutos antes e depois do mesmo minuto:
p50 170,88 -> 146,50 ms, p95 246,28 -> 214,18 ms, maximo 324,04 -> 274,04 ms e total 33.015 ->
27.436 ms, com a tabela de 540 turnos do teste_ia identica e as 20 assinaturas de estado iguais
as da base. A bateria fechou em 34 suites e 13.700 provas, autoteste em 748 e RESULTADO: ok. O
criterio de p95 em 100 ms continua nao atingido. A maquina desta tarde mede o mesmo codigo de
ontem em 170,88 ms, entao a comparacao que vale e a do par, e nao a da serie. Ver
[68-setimo-corte-da-visao](68-setimo-corte-da-visao.md).

### Fechado no fim da tarde de 11/12/2026

O oitavo corte do turno foi tentado e recusado, com medida nas duas pontas. A ideia era guardar a
lista de producao que a visao do rival monta para cada cidade, com uma versao que descartasse a
memoria quando tecnologia, obra, fundacao ou tomada mudassem. A primeira versao usava uma versao
global e por isso ficou 24 por cento mais rapida e errada: a primeira cidade recalculada depois de
um avanco carimbava a versao nova para as outras, que devolviam lista velha. O que pegou o defeito
foi o medidor de 200 turnos comparando as 20 assinaturas de estado, e nao a tabela de 540 turnos do
teste_ia, que passou verde nas duas versoes. Com a versao por cidade o estado voltou a ser identico
e o ganho sumiu, 141,10 contra 142,01 ms de mediana, porque nao existe repeticao para aproveitar:
dentro do turno cada pedido e de uma cidade diferente e de um turno para o outro o dono conclui
obra ou tecnologia quase sempre. A arvore voltou para aee7cb8, a bateria fechou em 34 suites e
13.700 provas, autoteste em 748 e RESULTADO: ok.

Com isso a T1 fecha com o numero na mao: 200 turnos no 44x30 com seis povos, p50 1.653,52 ->
142,01 ms, p95 5.502,51 -> 214,11 ms, maximo 6.744,65 -> 233,56 ms e total 405.626 -> 26.338 ms,
que e 11,6x, 25,7x, 28,9x e 15,4x contra a linha de base. O criterio de p95 em 100 ms continua nao
atingido, e o proprio escopo autoriza fixar outro alvo absoluto depois da medicao da linha de base,
com queda minima de 5 vezes: a queda e de 25,7 vezes e o maximo ficou abaixo do teto de 250 ms. O
que sobrou de gordo e o plano da IA, com 43,5 ms por turno em _marchas, que e o item 4 da ordem de
trabalho do Opus e a unica peca capaz de mover o p95 de forma grande, e a lista de producao com 16,3
ms por turno. Mesmo zerando as duas, o p95 desta maquina fica perto de 150 ms. Ver
[69-oitavo-corte-recusado](69-oitavo-corte-recusado.md).

O nono corte entrou e mexeu no p95 pela primeira vez desde o sexto. A lista de producao que a visao
do rival monta para cada cidade tem 44 itens, e cada item refazia a mesma pergunta: remontava o
conjunto de construidos da cidade, varria todas as cidades do dono procurando o edificio para
peca unica e para requer edificios, e varria a matriz de tecnologias concluidas. O nono corte monta
esses tres conjuntos uma vez por lista e passa por parametro. Nao guarda nada entre chamadas, entao
nao tem a classe de defeito que reprovou o oitavo. Par de execucoes minutos uma da outra, 200
turnos: p50 138,91 para 125,62 ms e p95 213,10 para 172,16 ms, com as 20 assinaturas de estado
identicas nas duas. Bateria verde em 34 suites e 13.700 provas, autoteste 748, RESULTADO: ok. Ver
[70-nono-corte-da-lista-de-producao](70-nono-corte-da-lista-de-producao.md).

O buraco que o oitavo corte expôs está fechado: entrou o portao 2 na bateria, o numero que estava
vago desde a T3. `ferramentas/conferir_estado.py` roda o medidor de 200 turnos e compara as 20
assinaturas de estado com `tools/assinaturas_estado.txt`, travada no commit 6ecf0b2. A prova de que
tem dentes veio dos logs antigos: contra o log do oitavo corte (estado errado) ele reprova 18 dos 20
pontos e sai com codigo 1, com a divergencia comecando no turno 30; contra o log do nono corte
(estado correto) passa nos 20. A estreia tambem pegou um erro meu de comando: sem `--` antes dos
parametros, `--oponentes 5` virou a lista `["5"]` e a partida nasceu com dois donos em vez de seis,
medindo 4 ms por turno; por isso o script agora confere o cabecalho da rodada antes de comparar
assinatura. Teste de injecao em 31 casos e bateria de oito portoes verde. Ver
[71-portao-2-estado-do-jogo](71-portao-2-estado-do-jogo.md).

As seis tarefas do escopo estão fechadas e medidas. O consolidado com antes e depois de cada uma,
o comando que reproduz a prova e o que continua sem prova está em
[72-relatorio-final-das-seis-tarefas](72-relatorio-final-das-seis-tarefas.md).

A revisão final que o escopo pedia do Opus 5.5 não foi feita por ele: a rota da API responde saldo
vazio em toda tentativa, inclusive para `deepseek-v4-pro`. Por instrução do dono, quem auditou foi
DeepSeek, e o resultado está em
[73-auditoria-final-por-outro-modelo](73-auditoria-final-por-outro-modelo.md): oito achados, cinco
deles consertados na mesma rodada, entre eles o teto de 250 ms que estourou na rodada do portão 2
(264,75 ms) e o segundo teste do medidor de escala, que media a cortina do menu em vez do painel da
cidade e não podia reprovar nada. O que ele deixou aberto está lá com critério de aceite.

As cinco pendências daquela auditoria fecharam: quatro por medição e a quinta pela aprovação do dono
nas capturas do T5, registrada em 11/12/2026 às 19h33. Uma delas valeu por um defeito novo. O T1 ganhou
alvo escrito (`p95` de no máximo 250 ms e pior turno de no máximo 250 ms em três rodadas seguidas),
linha de base na árvore de antes do T1 (`9231cbc`, p95 de 5138,30 ms) e oito rodadas seguidas do nono
corte (p95 entre 198,99 e 229,22 ms, 25,7 vezes menor), com as vinte assinaturas de estado idênticas à
base em todas as oito. Quatro das oito estouraram os 250 ms no pior turno, e isso está na tabela, com
o pico tratado como hipótese de máquina, não como medição. O prato de posse do T5 **não era desenhado
no jogo**: os triângulos saíam com o giro
ao contrário da convenção do Godot e o `CULL_BACK` descartava o prato inteiro, o que as medidas de área
e de cor não podiam ver porque rasterizam a geometria. Uma linha em `scripts/modelos3d.gd` consertou, e
o par antes e depois passou a mostrar diferença, com a folha versionada em
`docs/estudio/telas/T5-antes-depois.png`. A prova de morte brusca rodou duas vezes no mapa de produção
(turno 21, assinatura `217dfeba5e312a5f`, arquivo e cena) e foi refeita guardando o `taskkill /F` com
PID e hora, porque a primeira versão não guardava o assassinato; o automático do dono
(`user://autosave.json`) foi sobrescrito por essa prova e o slot ficou vazio depois, então o Continuar
volta a abrir o save manual dele. A prova negativa do T6 virou
`ferramentas/prova_negativa_silhuetas.py` e reprova o portão 4e em dois dos três eixos, os mesmos da
nota 66. A revisão independente pedida pelo dono rodou na rota `auto` da assinatura OpenCode Go, e não
no Opus 5.5 previsto na cláusula de escopo: ela achou cinco coisas, todas conferidas e consertadas, e
fechou o parecer dizendo que o pacote não fecha enquanto falta a
aprovação do dono nas capturas do T5. Bateria de oito portões verde, 13.700 provas e 748 no autoteste.
Ver [74-prato-invisivel-e-pendencias-fechadas](74-prato-invisivel-e-pendencias-fechadas.md).

A madrugada de 12/12/2026 foi atrás do que essa mesma nota apontou como resto de gordura, e o plano da
IA caiu pela metade em três cortes: o ataque parou de montar campo de mapa inteiro para perguntar se
havia alvo a um ou dois passos (BFS limitado pelo alcance da peça), as três buscas de "mais próximo"
pararam de varrer a grade e passaram a andar em anel a partir da peça parando no primeiro anel com
candidata, e o anel parou de alocar duas listas por nível. Os cortes B e C preservam o desempate por
`(y, x)` da varredura antiga. Par de execuções carimbadas na mesma janela: `_ataques` mais `_marchas`
de 11.148,1 para 4.794,4 ms por mil planos, BFS de `_passos` de 9.882 para 1.615, e o plano inteiro de
14.433,8 para 7.925,8 ms em 200 turnos, que é 72,17 para 39,63 ms por turno (-45,1%), com as fases do
lado do jogo 1% **mais caras** no par novo, então o ganho é todo da IA. Dez corridas seguidas em
processo novo, vinte assinaturas de estado idênticas à base `9231cbc` nas dez: p50 mediano 133,34 ms,
p95 mediano 203,84 ms, média 128,69 ms. O alvo de p95 em 100 ms **continua não atingido** (p95 entre
195,69 e 213,07 nas dez) e o teto de 250 ms no pior turno foi respeitado em oito das dez. A hipótese de
máquina da nota 74 deixou de ser hipótese: com `LoadPercentage` amostrado a cada 1,5 s em dezoito
corridas, a carga contra a média do turno dá `r` 0,765, e quatro queimadores de CPU com carga presa em
100% deixam o mesmo código 1,80 vez mais lento (média 231,47 contra 128,69 ms), com as vinte assinaturas
iguais. Média da carga sem queimador nas dezesseis corridas: 87%, com picos de 96 a 100%. A conta do
alvo, com número: mesmo zerando o plano da IA sobram uns 89 ms de média e p95 perto de 150 ms, porque
`p_renda` e `v_prod` somam uns 49 ms por turno e não são plano de rival. Ver
[75-turno-da-ia-pela-metade](75-turno-da-ia-pela-metade.md).

A madrugada seguinte foi atrás do que a IA perguntava mais de uma vez por plano, e não de função
quente: o censo de casas de obra, que rodava uma vez em `_producao` e mais uma por trabalhador,
passou a ser calculado uma vez em `planejar` e entregue pronto às fases, e o campo multi-origem de
"perto de inimigo", que a produção montava com raio 4 e a marcha remontava com raio 3, virou um campo
só com o maior dos dois raios, que é o que mantém a resposta de cada fase idêntica. O instrumento
desta rodada, `build/perfil5.py`, mostrou o censo custando 0,79 ms por chamada em 1.721 chamadas por
mil planos e o anel do mais próximo já no tamanho do problema, 58 casas andadas por chamada. Par de
execuções alternadas na mesma janela de carga: média do turno de 92,34 para 85,63 e de 108,67 para
103,20 ms, `-6,09` ms por turno na média dos dois pares, contra `5,95` previstos pela contagem de
chamadas, e o plano da IA de 6,11 para 4,93 ms por plano. Dez corridas seguidas em processo novo com
as vinte assinaturas de estado idênticas à base `9231cbc` em treze execuções: p50 mediano 107,67 ms,
p95 mediano 173,43 ms, média 100,71 ms, pior turno mediano 202,13 ms e o pior de todos em 211,94 ms,
então o teto de 250 ms foi respeitado nas dez e o alvo de p95 em 100 ms **continua não atingido**. A
tabela desta janela não se compara com a da nota 75 pela carga: 69,45% de média contra 87,65%, e a
diferença de 25,67 ms no p50 é em boa parte máquina, não código. Sobra no plano da IA 4,93 ms por
plano, 24,7 ms por turno, e mesmo zerando o plano inteiro a média ficaria perto de 76 ms e o p95 na
casa dos 140 a 150 ms, porque `p_renda` e `v_prod` somam 49 ms por turno do lado do jogo. Ver
[76-censo-e-campo-uma-vez-por-plano](76-censo-e-campo-uma-vez-por-plano.md).

A manhã de 12/12/2026 saiu do plano da IA e foi para o lado do jogo, que o perfil da madrugada tinha
deixado como maior item isolado. Três cortes: a conta das casas de uma cidade (`rendimento_da_cidade` e
`melhor_conjunto` em `scripts/sim/territorio.gd`) parou de comparar dicionário campo a campo e passou a
embalar os cinco números num inteiro só, com a mesma ordem lexicográfica; o dicionário de extras das
melhorias passou a ser montado uma vez por bloco de casas, limpo nos mesmos quatro pontos em que as casas
do bloco são limpas e também quando uma obra conclui; e a linha da Utopia, que montava o retrato de
vitória inteiro `14,3` vezes por turno só para ler a cultura acumulada de seis jogadores, passou a montar
um retrato estreito, com os mesmos cinco campos por jogador. Instrumentos `build/perfil6.py` e
`build/perfil7.py`: a conta das casas caiu de `23,05` para `6,07` ms por turno e o turno inteiro de
`91,36` para `70,70` ms no mesmo instrumento. Par de execuções alternadas na mesma janela de carga
(`build/ab4.txt`, base `5771871` numa árvore de trabalho separada): média de `90,25` para `74,27` e de
`91,38` para `69,77` ms, `-18,80` ms por turno, `-20,9%`. Dez corridas seguidas em processo novo, vinte
assinaturas de estado idênticas à base `9231cbc` nas dez: p50 mediano `75,66` ms, p95 mediano `98,41` ms,
média `70,69` ms, pior turno mediano `122,57` ms e o pior de todos em `128,47` ms. O p95 de 100 ms
**foi atingido em cinco corridas seguidas**, da r6 à r10, e em seis das dez, e o teto de 250 ms foi
respeitado nas dez; a carga média desta janela foi `57,00%`, contra `69,45%` da nota 76, então boa parte
da diferença de p95 entre as duas tabelas é máquina, não código, e o número que isola o código é o par.
Com o lado do jogo em `13,3` ms por turno, `63,1` ms dos `70,69` do turno saem da IA, `82%`: daqui para
baixo o turno é a IA, e cortar a IA muda o que ela decide. Ver
[77-a-casa-vira-um-numero-e-a-utopia-para-de-montar-o-retrato](77-a-casa-vira-um-numero-e-a-utopia-para-de-montar-o-retrato.md).

### Fechado na noite de 12/12/2026

O dono pediu as quatro pendências de uma vez, com equipe de personas e quatro frentes em paralelo. A
bateria fechou em 39 suítes e 13.777 provas, autoteste em 748, os oito portões verdes e o commit
`3fa32e9` na `main`. A segunda metade da mesma noite fechou o fatiamento do turno: quarenta suítes,
13.790 provas, autoteste em 748 e os oito portões verdes outra vez.

**O travamento do turno, medido na janela.** O instrumento novo `tools/medir_trava.gd` monta a
partida grande (44x30, seis povos) na janela de verdade e mede duas coisas por turno: o bloco (tempo
de relógio dentro do `_next_turn`, que é simulação mais sincronização mais autosave) e o quadro
(intervalo entre sinais de quadro, que é o que o dono vê). A primeira rodada apontou a placa da
cidade custando `52,04` ms por turno, dentro de `_setup_placas`/`cidade_detalhe`, e esse foi o corte:
`52,04` para `0,35` ms. O resto veio junto, na mesma árvore e na mesma janela de carga: bloco p50
`116,83` para `83,17` ms, p95 `201,09` para `108,30` (-46,1%), pior `214,28` para `146,31`; quadro p50
`134,21` para `93,04`, p95 `219,53` para `134,43`, pior `256,03` para `161,72`; quadros acima de 100 ms
de `67` para `37`; ocioso `40` quadros p50 `8,08` p95 `8,81` pior `18,45` ms. A atribuição por fase
depois do corte: `sim 57,31`, `pecas 7,67`, `placas 0,35`, `hud 4,01`, `autosave 15,97`, `fim 2,65`
ms. Cerca de 90% do travamento visível era do lado do desenho, não da simulação, e o alvo de p95 em
100 ms ainda não estava atingido (134,43 contra 100); a frente seguinte da mesma noite fechou isso,
como o último parágrafo conta. Ver
[80-o-turno-travava-na-placa-da-cidade](80-o-turno-travava-na-placa-da-cidade.md).

**A música nasce do código.** Decisão 002 proíbe arquivo de áudio, então a trilha é sintetizada em
`scripts/musica.gd` sobre um `AudioStreamGenerator`: quatro climas (dórico, pentatônica maior, menor,
frígio) escolhidos pelas oito eras da árvore de tecnologia, melodia de oito notas por compasso, baixo
com segundo harmônico e percussão, mais uma camada de tensão que liga quando o dono está em guerra
(0,8 de tensão) e desliga na paz (0,2). Um compasso de 0,5 s custa `5,61` ms, contra o limite de 10 ms
por segundo de áudio; a tentativa de trocar o `sin()` nativo por tabela de consulta foi medida em
`14,97` ms e descartada. Barramento próprio `musica` em `-12 dB`, nenhum `await`, nenhuma thread.
Quarenta provas na suíte `tools/teste_musica.gd` e onze provas na janela com placa de som
(`tools/prova_musica_jogo.gd`), com o contador de compasso subindo de 1 para 2 durante a espera, que
é a prova de que o gerador entrega som e não só existe. As referências (estrutura de melodia por era
do Civ VI, `AudioStreamGenerator` e `AudioStreamGeneratorPlayback` do Godot, composição por cadeia de
Markov) foram pesquisadas antes de escrever o código, com `busca.mjs` e `ler-url.mjs`, porque o
`web_search` está fora por saldo. Ver [79-a-musica-nasce-do-codigo](79-a-musica-nasce-do-codigo.md).

**Maravilhas e recursos ganharam contrato.** A pendência "maravilhas e recursos continuam fora porque
o projeto não tem contrato nem código para eles", de 02/12/2026, ficou metade fechada: existe
contrato, existem dados, existe validação, e **não existe consumo pela simulação**. Seis maravilhas
(`data/sim/maravilhas.json`) e doze recursos (`data/sim/recursos.json`), entidades `maravilha` e
`recurso` no `data/schema/v2.json`, regras cruzadas em `tools/validar.gd` e a suíte
`tools/teste_maravilhas.gd` com 37 provas, sendo 16 negativas que chamam as mesmas funções `static`
do validador com dado estragado de propósito. Nenhum arquivo em `scripts/` lê os dois JSON ainda: a
próxima fatia é a simulação consumir. Ver
[78-contrato-maravilhas-e-recursos](78-contrato-maravilhas-e-recursos.md).

**Quatro peças de infantaria que liam igual.** `atlatlista`, `besteiro`, `colono` e `guerreiro` foram
refeitas em `ferramentas/blender/soldadinhos/soldadinho.py` (fonte única das quatro) e reexportadas
para `assets/modelos/`: `876`, `968`, `1.064` e `1.120` triângulos, todas abaixo até do teto apertado
de 1.200. O portão 4e ficou vermelho no fim, e a causa era o medidor: o núcleo comum da medida caiu
de 96 para 87 px no frontal e de 209 para 179 px a 52 graus porque as caixas das peças mudaram. A
prova de que não era a forma foi montada antes de mexer em teto: com as 14 peças novas e o atlatlista
antigo no lugar, o par já media 0,728 no frontal. O rebaseline foi feito com número medido
(`0,770` no frontal e `0,751` a 52 graus para atlatlista com fundibulário) e o par `batedor` com
`colono` saiu da faixa de alerta de vez (`0,649` e `0,526`), então a contagem do portão caiu de 2 para
1 par registrado. O risco que sobra está escrito: a medida não é estável entre rodadas, e congelar o
núcleo no repositório é a consertação definitiva. Ver
[81-quatro-pecas-de-infantaria](81-quatro-pecas-de-infantaria.md).

**O turno parou de travar a janela.** O fatiamento que a nota 80 tinha deixado para uma frente própria
entrou: `jogo.avancar_turno` foi partido em `abrir_turno`, `jogar_rival_de` e `fechar_turno`, e a porta
do jogador (tecla N e botão de Próximo turno) espera um quadro entre um dono da IA e o seguinte. O
`_next_turn` continuou de um passo só, que é o caminho das suítes, do portão 2 e do autoteste. Medida
pareada nos turnos 49 a 60 do mapa 44x30 com seis povos, mesma semente e mesma janela de 3440x1440:
quadro p50 `97,28` para `36,71` ms, p95 `113,48` para `45,26`, pior `121,31` para `62,38`, quadros
acima de 100 ms de `6 de 12` para `0 de 12`, e o medidor passou a imprimir `RESULTADO: ok`. O turno
inteiro ficou `31,02` ms mais longo em p50 (`84,68` para `115,38`) porque agora espera o desenho entre
um dono e outro, e isso é o preço declarado. O portão 2 continuou verde com as vinte assinaturas de
estado iguais ao `baseline` `9231cbc`, e a suíte nova `tools/teste_turno_fatiado.gd` prova, com 13
provas, que o estado depois do turno fatiado é o mesmo do turno de um passo só. Ver
[82-o-turno-nao-trava-mais-a-janela](82-o-turno-nao-trava-mais-a-janela.md).