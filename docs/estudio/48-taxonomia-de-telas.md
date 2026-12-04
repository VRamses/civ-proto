# 48. A taxonomia de telas do Game UI Database contra o CivProto

Fonte: `https://www.gameuidatabase.com/index.php`, lida no navegador em 04/12/2026, com os dez
grupos abertos. O site cataloga 2.020 jogos e 80.396 telas e organiza tudo em dez grupos, 33
subgrupos e 106 folhas. Este documento usa a lista como conferência: o que existe no CivProto,
o que existe pela metade, o que falta e o que não se aplica ao gênero.

O que cada grupo é:

- **Screen Categories**: não são telas, são os cinco filtros de navegação do próprio site (tudo de
  gameplay e HUD, mapas, itens e desbloqueios, tutoriais, botões e controles). Não entra na conta.
- **Title & System Menus**: o que existe fora da partida: tela de título, seleção de modo,
  dificuldade, carregar, tela de carregamento, créditos, menu e opções de configuração, e as
  camadas que aparecem por cima de tudo (cutscene, diálogo, tutorial guiado, modal, apresentação
  de personagem, aviso de desbloqueio).
- **Game States**: os estados do jogo: antes da partida (escolha de personagem, de fase, de
  partida), no meio (abertura de fase, pausa, troca de classe, aceitar missão, escolher
  espólio) e no fim (derrota, fase concluída, resultados, recompensas, ranking, menu final).
- **Stats and Resources**: as telas de números do jogador: menu de personagem, unidades
  desbloqueadas, resumo do time, visão geral, lista de habilidades, manutenção; inventário,
  equipar, comprar e trocar, customização; e a árvore de melhorias, desbloqueios e escolha de
  bênção.
- **Information**: conhecimento e progresso: codex e diário, tutoriais e guias, registro e
  histórico; mapa da área, missões, desafios e conquistas, perfil e totais; coleção, galeria,
  visualizador e toca-fitas.
- **Meta-Game Features**: o que vive fora da partida: notícias e atualizações, perfil, amigos,
  chat, jogo online, ranking; criação de conteúdo (modo foto, editor de fase, adesivos);
  monetização (loja, ofertas, moeda, recompensa diária, passe de temporada, caixas, próximo
  desbloqueio).
- **HUD: Info & Notifications**: o que fica na tela durante a partida: vitais do jogador, itens
  equipados, contadores de coleção, posição, vida do inimigo; mensagens, nome da área, registro
  de espólio e experiência, pontuação; relógio, objetivos, marcadores, minimapa e bússola.
- **Gameplay & Controls**: as camadas de controle: menu de item e habilidade, seleção e alvo,
  posicionamento de objeto, chat, atalhos e emotes; prompts contextuais, referência de controles,
  botões de item; e o resto (visão espectral, retícula, informação de objeto ou NPC, minigames,
  arrombamento).

## 1. Title & System Menus (15 folhas)

| folha | estado | onde |
|---|---|---|
| Title Screen | EXISTE | `scripts/ui/titulo.gd`, 863 linhas, 5 itens de menu em `titulo.gd:42` |
| Mode & Screen Select | NAO SE APLICA | o jogo tem um modo só, partida única contra rivais de IA |
| Game Difficulty | FALTA | nenhuma ocorrência de `dificuldade` em `scripts/`, medido por varredura |
| Load/Save | EXISTE | `scripts/ui/salvamentos.gd`, carregado em `main.gd:1360` |
| Loading Screen | FALTA | a geração do mapa é síncrona e não tem tela de espera |
| Credits | EXISTE | `titulo.gd:73`, lista escrita dentro da tela, conferida com `CREDITOS.md` |
| Settings Menu | EXISTE | cartão de Opções em `titulo.gd:244`, `_montar_opcoes` |
| Settings Options | EXISTE | `scripts/sim/ajustes.gd`, em construção nesta data pela frente `sim` |
| Button Layouts | FALTA | não existe remapeamento de tecla nem tela de layout de botão |
| Cutscenes & Story | NAO SE APLICA | o jogo não tem narrativa roteirizada |
| Dialogue & Speech | PARCIAL | `scripts/sim/diplomacia.gd` tem a conversa de diplomacia, sem tela própria |
| Guided Tutorial | EXISTE | `scripts/sim/tutorial.gd`, 5 passos, com a dica na tela |
| Modals & Popups | EXISTE | `_pilha_avisos` em `hud.gd:605` e as confirmações de `titulo.gd` |
| Character Intro | FALTA | não existe apresentação de líder no primeiro contato |
| Progress/Feature Unlocked | PARCIAL | aviso de tecnologia concluída em `hud.gd:1439`, sem tela de desbloqueio |

## 2. Game States (15 folhas)

| folha | estado | onde |
|---|---|---|
| Character Select | FALTA | a tela de partida nova escolhe rival, não a civilização do jogador |
| Stage/Level Select | NAO SE APLICA | não há fases |
| Game Setup | PARCIAL | T17 em `hud.gd:2970`: tamanho, semente, rival sorteado, e só |
| Pre-Game Menu | NAO SE APLICA | não há lobby nem sala |
| Stage Intro | NAO SE APLICA | não há fase com abertura |
| Pause | EXISTE | `titulo.gd:698`, `_layout_da_pausa` |
| Change Class/Party | NAO SE APLICA | não há classe nem grupo |
| Mid-Game Mission Accept | NAO SE APLICA | não há missão |
| Loot Selection | NAO SE APLICA | não há espólio |
| Failure & Game Over | PARCIAL | `scripts/sim/vitoria.gd` decide, a tela só avisa em `hud.gd:1349` |
| Level Complete | NAO SE APLICA | não há fase |
| Results Screen | FALTA | não existe tela de fim de partida com números |
| Rewards and Experience | NAO SE APLICA | não há experiência nem recompensa de fim |
| Leaderboards & Ranking | NAO SE APLICA | não há ranking, é partida local |
| Post-Game Menu | PARCIAL | o painel de pausa serve de pós-partida |

## 3. Stats and Resources (17 folhas)

| folha | estado | onde |
|---|---|---|
| Player Menus | EXISTE | painel de unidade e painel de cidade, `hud.gd:1671` e `hud.gd:3618` |
| Unlocked Units | FALTA | nada lista o que a tecnologia libera |
| Team Summary | NAO SE APLICA | não há time |
| Overview & Stats | PARCIAL | barra do topo com turno, ouro, ciência, cultura, cidades |
| Ability List | FALTA | as ações da unidade são botões, sem lista de habilidade |
| Maintenance & Management | PARCIAL | manutenção de ouro existe no modelo, sem tela própria |
| Inventory | NAO SE APLICA | não há inventário |
| Equipping | NAO SE APLICA | não há equipamento |
| Buying & Trading | FALTA | só existe comprar casa, `jogo.gd:488`; comprar produção não existe |
| Change Skin or Accessory | NAO SE APLICA | não há skin |
| Character Customization | NAO SE APLICA | não há personagem customizável |
| Sub-Equip & Tweak | NAO SE APLICA | não há equipamento |
| World Customization | PARCIAL | T17 tem tamanho de mapa e semente |
| Upgrading & Ranking Up | NAO SE APLICA | não há nível de personagem |
| Unlockable Upgrades | EXISTE | árvore de tecnologia em `hud.gd:192` (`TEC_*`) |
| Crafting | NAO SE APLICA | não há criação de item |
| Choose Boon/Upgrade | PARCIAL | a escolha de pesquisa é o análogo, e ela é obrigatória pelo portão de turno |

## 4. Information (12 folhas)

| folha | estado | onde |
|---|---|---|
| Codex & Journal | FALTA | nenhuma ocorrência de `codex` ou `civilopedia` em `scripts/` |
| Tutorials and Guides | PARCIAL | a dica de 5 passos, sem guia consultável |
| Logs and History | FALTA | o histórico de diplomacia existe no modelo (`diplomacia.gd:141`), não na tela |
| Area Map | FALTA | nenhuma ocorrência de `minimap` ou `minimapa` em `scripts/` |
| Missions and Quests | NAO SE APLICA | não há missão |
| Challenges & Achievements | NAO SE APLICA | não há conquista |
| Profile & Game Totals | FALTA | não há tela de totais da partida |
| Collection & Extras Hub | NAO SE APLICA | não há coleção |
| Collectables Menu | NAO SE APLICA | não há colecionável |
| Gallery Menu | NAO SE APLICA | não há galeria |
| Collectable Viewers | NAO SE APLICA | não há colecionável |
| Sound & Music Player | NAO SE APLICA | o jogo não tem música nem som |

## 5. Meta-Game Features (17 folhas)

Todas as dezessete são NAO SE APLICA, e o motivo é o mesmo em três blocos:

- **Service & Social** (6): notícias, perfil, amigos, chat, jogo online, ranking. O jogo é local, de
  um jogador, e não tem conta.
- **Content Creation** (4): modo foto, editor de fase, adesivos, descoberta de conteúdo. Existe
  captura de tela para prova interna (`main.gd:2946`), que não é modo foto do jogador.
- **Monetisation** (7): loja, ofertas, moeda, recompensa diária, passe, caixas, próximo
  desbloqueio. O jogo não vende nada e não tem moeda de verdade.

## 6. HUD: Info & Notifications (14 folhas)

| folha | estado | onde |
|---|---|---|
| Player Vitals | EXISTE | barra de vida sobre a unidade, desenhada em `fronteira3d.gd` |
| Equipped Items & Abilities | NAO SE APLICA | não há equipamento |
| Collection Counters | PARCIAL | cultura e ciência na barra do topo, sem contador de coleção |
| Rank & Position | NAO SE APLICA | não há posição nem ranking |
| Enemy Health & Damage | EXISTE | barra sobre a peça inimiga e prévia de ataque, `main.gd:1038` |
| Info and Notifications | EXISTE | `avisar` em `hud.gd:1439`, teto de 3, correção do botão direito em curso |
| Area/Level Name | EXISTE | nome da cidade e do dono no painel, `hud.gd:1408` |
| Loot & Exp Log | NAO SE APLICA | não há espólio nem experiência |
| Scoring & Combos | NAO SE APLICA | não há pontuação por combo |
| Clock & Timer | EXISTE | contador de turno na barra do topo |
| Objectives & Goals | FALTA | não há painel de objetivos nem de progresso de vitória |
| Waypoints and Markers | PARCIAL | a linha de rota mostra o destino, sem marcador no mapa |
| Minimap | FALTA | nada em `scripts/` |
| Compass | NAO SE APLICA | o mapa não tem norte fixo nem câmera que gire |

## 7. Gameplay & Controls (16 folhas)

| folha | estado | onde |
|---|---|---|
| Item & Ability Menus | PARCIAL | menu de ações da unidade, em construção pela frente `sim` |
| Selection & Targeting | EXISTE | seleção por clique e prévia de ataque, `main.gd:1038` |
| Object & Player Placement | EXISTE | fundar cidade e posicionar unidade pelo clique direito |
| Chat | NAO SE APLICA | não há chat |
| Shortcuts & Emotes | NAO SE APLICA | não há emote |
| Button Prompts (Contextual) | EXISTE | linha de dica com a tecla, `hud.gd:1349` |
| Weapon Pickup Prompt | NAO SE APLICA | não há arma no chão |
| Quick Time Event | NAO SE APLICA | não há evento de tempo |
| Controls Reference | EXISTE | legenda de teclas no F1, `hud.gd:313` |
| Item & Ability Buttons | PARCIAL | botões de ação da unidade, sem grade de habilidade |
| Mobile Controls | NAO SE APLICA | o jogo é de mesa |
| Spectral Vision | NAO SE APLICA | não há visão alternativa |
| Weapon Reticles | NAO SE APLICA | não há tiro em primeira pessoa |
| Object/NPC Information | EXISTE | painel da casa em `hud.gd:1760` |
| Minigames | NAO SE APLICA | não há minigame |
| Hacking and Lockpicking | NAO SE APLICA | não há arrombamento |

## Contagem

- 106 folhas na taxonomia.
- 5 são filtros do site, não telas.
- 101 telas possíveis: **20 existem**, **17 existem pela metade**, **13 faltam**, **51 não se
  aplicam** ao gênero ou ao escopo do jogo.

## O que falta, em ordem de valor

1. **Codex & Journal**, o Civilopedia do jogo. Hoje o jogador não tem onde ler o que é um terreno,
   uma unidade, um edifício ou uma tecnologia, e o catálogo já existe no modelo. Referência real:
   a Civilopedia do Civilization VI, com índice à esquerda por categoria, verbete à direita e
   busca.
2. **Minimap e Area Map**. Referência real: o minimapa de canto do Civilization VI, que abre em
   mapa grande pelo M. Sem ele o jogador não sabe onde está no mundo.
3. **Logs and History**. Registro de eventos por turno, consultável. Referência real: o Histórico
   de eventos do Civilization VI e a Crônica do Humankind.
4. **Objectives & Goals**. Painel de condições de vitória com progresso numérico. O
   `scripts/sim/vitoria.gd` já decide as condições, falta a tela.
5. **Character Intro**. Cartão de primeiro contato com o líder, usando `scripts/ui/retrato.gd` e
   `scripts/ui/emblema.gd`, que já existem. Referência real: a tela de primeiro contato do
   Civilization VI.
6. **Game Difficulty**. Três níveis que mudam o bônus da IA, não o número do jogador.
7. **Results Screen** e **Profile & Game Totals**. Fim de partida com os números da partida.
8. **Unlocked Units** e **Ability List**. O que a tecnologia libera e o que a unidade sabe fazer.
9. **Buying & Trading**. Comprar produção com ouro, que o dono pediu nesta data.
10. **Loading Screen** e **Button Layouts**. Os dois de menor valor hoje: a geração de mapa é
    rápida e o jogo ainda não tem remapeamento.

Cada tela criada a partir daqui entra com prova em suíte, captura em janela e o número medido no
relatório, como as anteriores.
