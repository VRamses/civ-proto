# 95. Referências do Civilization V para as ressalvas 4, 8 e 12

Este documento responde cinco perguntas de pesquisa sobre o Civilization V para servir de referência
às ressalvas do dono em [94-ressalvas-do-dono.md](94-ressalvas-do-dono.md): o indicador de turno
(ressalva 4), o rework da HUD (ressalva 8) e a cidade que se defende (ressalva 12). No caminho
apareceu material que também serve para a cidade estrangeira (ressalva 3), para o clique na
notificação (ressalva 7) e para pedir paz (ressalva 10), e ele entra nas seções 2 e 5.

Nada aqui foi executado no jogo, nada foi medido em tela e nenhum arquivo do projeto foi tocado. É
pesquisa de fonte escrita, para virar desenho depois.

## Como a pesquisa foi feita e o que ela não cobre

Quatro classes de fonte, todas lidas em 13/12/2026:

- **Manual oficial em PDF**, baixado dos links oficiais da Steam: Civilization V em
  <https://store.steampowered.com/manual/8930> (294 páginas) e Civilization VI em
  <https://store.steampowered.com/manual/289070> (192 páginas). É a fonte mais forte para o que a
  interface faz, porque descreve botão por botão.
- **Civilization Wiki** (a wiki de jogador da série), para números de regra: cidade, diplomacia,
  muralhas.
- **Civilization Modding Wiki** (modiki), que publica as tabelas de XML do Civ V e as assinaturas de
  Lua, inclusive a lista de eventos que o motor dispara.
- **Código do mod Enhanced User Interface (EUI)**, de bc1, em <https://github.com/vans163/ui_bc1>.
  O cabeçalho do `toppanel/toppanel.lua` diz "coded by bc1 from Civ V 1.0.3.276 code", então o mod
  reescreve a interface do jogo com o código original em mão. **Tudo que vem do EUI é mod, não é o
  jogo puro**: quando eu digo que o Civ V faz algo com base nele, está marcado como inferência.
- **Carl's Guides**, guia de jogador em
  <https://www.carlsguides.com/strategy/civilization5/diplomacy.php>, para o que só quem jogou sabe.

Limites que valem para todo o documento:

- **A busca na web estava fora do ar** nesta sessão (a ferramenta devolveu `HTTP 402: Insufficient
  Balance` em toda tentativa), então o caminho foi busca direta por URL conhecida e leitura das
  páginas que existem. Isso explica os buracos da seção 6.
- **Nenhuma imagem, vídeo ou captura de tela foi conferida.** O que é puramente visual (posição
  exata de um ícone, formato do cartão, cor) não está confirmado por fonte, e está assim marcado.
- O **thevideogamedatabase.com**, que o dono indicou na ressalva 8, **não resolve em DNS** a partir
  desta máquina (NXDOMAIN para o domínio e para `www`), então não entrou.
- O **gameuidatabase.com** responde 403 para acesso por linha de comando. A taxonomia dele já está
  registrada em [48-taxonomia-de-telas.md](48-taxonomia-de-telas.md), e é de lá que eu parto quando
  falo de camada de tela, em vez de citar o site.

## 1. O indicador de turno do Civ V (ressalva 4)

### 1.1 O turno é um de cada vez, e o manual diz a ordem

O manual oficial separa dois formatos de partida. No de um jogador só, "turn-based": "you take your
turn, move your units, conduct diplomacy, manage your cities, and so forth, then each of your
opponents take their turns, then you take another, and so on until somebody wins". No multiplayer,
"simultaneous turns", em que todos jogam ao mesmo tempo e o turno acaba quando todos terminam
([manual do Civ V](https://store.steampowered.com/manual/8930), página 18 do PDF).

Ou seja: no jogo de um jogador só, que é o caso do CivProto, os rivais jogam **em sequência, um de
cada vez**, e é justamente essa sequência que o dono lembra de ver na tela. O manual não descreve o
indicador em si: procurei "turn indicator", "whose turn", "hourglass" e "processing" no texto extraído
das 294 páginas e os quatro termos deram **zero ocorrência**; "waiting" aparece duas vezes, nenhuma
delas sobre espera de turno. Quando o assunto é o andamento da partida, o manual fala de temporizador
e de atalho, não de ícone.

### 1.2 O que o motor avisa quando o turno troca

A modiki publica a lista de eventos de Lua do Civ V, e nela existem os avisos de troca de turno
([Events (Civ5 Type)](<https://modiki.civfanatics.com/index.php?title=Events_%28Civ5_Type%29>)):

| evento | assinatura | quando dispara |
|---|---|---|
| `ActivePlayerTurnStart` | sem argumentos | começa o turno do jogador ativo |
| `ActivePlayerTurnEnd` | sem argumentos | termina o turno do jogador ativo |
| `RemotePlayerTurnStart` | `PlayerID` | começa o turno de outro jogador |
| `RemotePlayerTurnEnd` | `PlayerID` | termina o turno de outro jogador |
| `GameplaySetActivePlayer` | `(PlayerID activePlayer, int prevActivePlayer)` | o jogador ativo muda, com o anterior junto |
| `EndTurnBlockingChanged` | `(prevType, newType)` | muda o motivo que impede encerrar o turno |
| `EndTurnTimerUpdate` | `(int percentComplete)` | andamento do temporizador de turno |

`RemotePlayerTurnStart` **carrega o `PlayerID`**, e é isso que permite escrever "agora joga o
Washington" em vez de "aguarde": o dado de quem é o turno existe no motor e chega à interface por
evento. `GameplaySetActivePlayer` entrega ainda o jogador anterior, o que serve para o cartão fazer a
troca sem piscar.

### 1.3 O que a interface do jogo faz com esse aviso

No EUI, o painel de notificações registra os três eventos de turno na mesma função que reconstrói a
lista de civilizações (`notificationpanel/notificationpanel.lua`, no bloco de registros logo depois
dos eventos de multiplayer):

```lua
Events.RemotePlayerTurnStart.Add( UpdateCivList )
Events.RemotePlayerTurnEnd.Add( UpdateCivList )
Events.ActivePlayerTurnStart.Add( UpdateCivList )
```

Duas consequências práticas, e as duas são inferência a partir do mod:

1. A lista de civilizações **é reconstruída a cada troca de turno**, não só quando muda a pontuação.
2. A reconstrução **espera o motor ficar livre**: `UpdateCivListNow()` começa com
   `if IsGameCoreBusy() then return end` (mesmo arquivo, por volta da linha 1239). Existe, portanto,
   um estado global de "o motor está ocupado processando o turno", e a interface do jogo sabe
   consultá-lo. É o equivalente ao "estou processando" que falta no CivProto.

O mesmo arquivo tem, comentado com `--[[ ... --]]` e portanto **morto**, um trecho que o autor deixou
como rascunho da interface de multiplayer do jogo original: um painel de jogador com `HostIcon`,
`ConnectionStatus`, `DiploWaiting` (com dica `TXT_KEY_DIPLO_REQUEST_INCOMING`), um rótulo `Ping`
mostrando "999ms" e um aviso `HotJoinNotice`, mais `Events.AIProcessingStartedForPlayer.Add(
OnAITurnStart )`. Serve como pista de que a interface original tinha linha por jogador com estado de
conexão e de espera, mas **não é prova**: está comentado, e o evento `AIProcessingStartedForPlayer`
não tem verbete na modiki (a busca interna do site por "AIProcessingStarted" devolve "There were no
results matching the query"). Não uses esse nome de evento como se fosse API confirmada.

### 1.4 A ordem em que as civilizações aparecem

Aqui há duas ordens diferentes no jogo, e vale separar, porque a pergunta do dono mistura as duas.

**A ordem do processamento do turno** é a do motor: os eventos acima vêm um por jogador, na ordem em
que o motor chama cada um. Não achei documento que fixe essa ordem (se é por `PlayerID`, por ordem de
fundação, por iniciativa); o que existe é o evento por jogador.

**A ordem da lista permanente de civilizações** está escrita no código do EUI, em duas funções de
ordenação (`SortMajorStack` e `SortMinorStack`, no bloco "Sort Functions", logo depois da linha 786 do
`notificationpanel.lua`):

- Civilizações maiores: **pontuação da equipe, decrescente** (`Teams[...]:GetScore()`), com desempate
  pela pontuação do jogador.
- Cidade-estados: **influência do jogador ativo, decrescente**, com desempate pela **distância até a
  capital** do jogador ativo (`Map.PlotDistance`).

É uma escolha de desenho que vale copiar: a lista fixa responde "quem está na frente e quem é útil
para mim", e o indicador de espera responde "quem está jogando agora". São duas peças, com duas
ordens, e misturar as duas produz uma lista que muda de lugar debaixo do olho do jogador.

### 1.5 Onde ficam os números do turno

- O **contador de turno** fica no painel de cima: `Controls.CurrentTurn:LocalizeAndSetText(
  "TXT_KEY_TP_TURN_COUNTER", gameTurn )` (`toppanel/toppanel.lua`, linha 409). Em cima fica o número
  do turno, no centro inferior fica a espera. Não é redundância: são duas perguntas diferentes.
- O **botão de fim de turno** comunica **por que** o jogador ainda não pode encerrar, pelo evento
  `EndTurnBlockingChanged` e pela tabela `EndTurnBlockingTypes`, que o `toppanel.lua` e o
  `unitpanel/unitpanel.lua` consultam. Ou seja: o botão não é só um botão, ele é o lugar onde o jogo
  diz "falta dar ordem a uma unidade" ou "falta escolher produção".

### 1.6 O que muda com vários jogadores em sequência

O jogo tem dois modos de turno e **notifica o jogador sobre qual está valendo**: a tabela de tipos de
notificação do `notificationpanel.lua` tem `NOTIFICATION_TURN_MODE_SEQUENTIAL` e
`NOTIFICATION_TURN_MODE_SIMULTANEOUS`. Também há tratamento separado para rede e hotseat
(`Game.IsNetworkMultiPlayer()`, `PreGame.IsHotSeatGame()`), e a troca de jogador ativo limpa e
reemite as notificações (`OnSetActivePlayer()` chama `UI.RebroadcastNotifications()`). Tudo isso é
código do mod que espelha o do jogo, então leia como inferência.

**O que não se confirma**: o que aparece quando o jogador é o **último** da fila. Não encontrei, em
nenhuma das fontes escritas, um tratamento especial de "você é o último, então mostro X". A leitura
mais provável é que o jogo simplesmente não tem o que mostrar depois do último rival, porque o
controle volta para o jogador, mas isso é raciocínio, não fonte.

## 2. A tela de diplomacia do Civ V (ressalvas 3 e 10)

### 2.1 Como se abre e o que ela lista

"Click on the Diplomacy button in the upper right corner of the screen, all civilizations and
City-States you know already will appear in the list here. You can initiate contact with each of
them at will, simply by clicking on the particular entity"
([Diplomacy (Civ5)](<https://civilization.fandom.com/wiki/Diplomacy_(Civ5)>)). O manual chama essa
lista de "Diplomacy Info Panel", um botão que alterna o painel, e acrescenta que "this screen also
shows the game score" ([manual do Civ V](https://store.steampowered.com/manual/8930), página 26 do
PDF).

Detalhe que importa para a ressalva 3: **dá para chegar na diplomacia clicando na cidade alheia.**
"All known Civs can be interacted with, simply by clicking on a City or clicking the Civ in the
Diplomacy panel" ([Carl's Guides](https://www.carlsguides.com/strategy/civilization5/diplomacy.php)).
É exatamente o comportamento que o dono pediu: clicar na cidade do rival leva à diplomacia, não a um
painel com a ficha dela.

### 2.2 Os botões que existem

O guia de jogador é direto: "You have four options here, Trade, Demand, Discuss, and Declare War"
([Carl's Guides](https://www.carlsguides.com/strategy/civilization5/diplomacy.php)). O que cada um
abre, pela mesma fonte e pela wiki:

| botão | o que faz |
|---|---|
| Trade | mesa de troca, com a oferta de cada lado; recursos, ouro, cidades, tratados |
| Demand | mesa de troca de um lado só, exigindo do outro; exige força militar comparável |
| Discuss | submenu de assuntos: declarar amizade, denunciar em público, pedir para parar de espionar, pedir para não fundar cidade perto, pedir para parar de espalhar religião, convidar para guerra contra terceiro |
| Declare War | declaração, com confirmação que mostra o estado das relações e dos tratados |
| Exit | sai da conversa |

A wiki acrescenta o estado de guerra: "You can talk to leaders even if you're at war with them, but
only to try to negotiate peace"
([Diplomacy (Civ5)](<https://civilization.fandom.com/wiki/Diplomacy_(Civ5)>)). Ou seja, em guerra o
conjunto de botões encolhe para a paz e a mesa de troca.

Para comparação, o Civilization VI formaliza mais: "Declare War (Surprise War)", "Declare War (Formal
War)", "Negotiate Peace" (com a descrição "If you are at war with the civ, you can discuss peace") e
"Deal", que abre a Trade Screen com trocar, exigir e presentear ([manual do Civ
VI](https://store.steampowered.com/manual/289070), páginas 141 e 142 do PDF).

### 2.3 Como se pede paz, no código

O Civ V trata a paz como um evento de diplomacia próprio. No EUI, o clique que pede paz chama
`Game.DoFromUIDiploEvent( FromUIDiploEventTypes.FROM_UI_DIPLO_EVENT_HUMAN_NEGOTIATE_PEACE, playerID,
0, 0 )` (`notificationpanel/notificationpanel.lua`, por volta da linha 1151). E o mesmo arquivo mostra
que o jogo **avisa quando a paz ainda não é possível**: na dica do estado de guerra ele consulta
`g_activeTeam:GetNumTurnsLockedIntoWar( player:GetTeam() )` e, se o número for maior que zero,
acrescenta `TXT_KEY_DIPLO_NEGOTIATE_PEACE_BLOCKED_TT` com esse número (linhas 1019 a 1021).

Isso resolve a ressalva 10 em três decisões de desenho, e nenhuma delas é código:

1. Pedir paz é **uma ação nomeada**, não uma opção escondida dentro de tributo.
2. Quando não pode, **o botão aparece desabilitado com o motivo e a contagem de turnos**, em vez de
   sumir. Sumir faz o jogador concluir que a ação não existe, que foi o que aconteceu no CivProto.
3. A mesa de paz é a mesma mesa de troca, com a paz como um item de um lado e o preço do outro.

### 2.4 O que a paz custa e quando a IA aceita

A wiki descreve o modelo: "Peace negotiations are a lot like trading, where the two sides attempt to
reach an agreement to end the hostilities. The crucial factor is who's winning, and how badly the
other side is losing. The worse the situation, the more they'll be prepared to offer you if you're
winning and the more they'll demand from you to end the war if they're winning. Cities are often part
of peace negotiations" ([Diplomacy (Civ5)](<https://civilization.fandom.com/wiki/Diplomacy_(Civ5)>)).
A mesma página diz que a IA "will refuse any attempt at peace negotiations if they're winning the war
by a large enough margin or have yet to achieve their goals", e que o tratado de paz dura 10 turnos,
expulsa as unidades do território alheio e impede nova declaração de guerra nesse período.

Sobre o preço em si: o que circula na mesa é ouro (de uma vez só ou por turno), cidades e recursos, e
o guia de jogador registra o detalhe de que a IA olha o poder militar comparado antes de aceitar
qualquer coisa, inclusive exigências e amizades
([Carl's Guides](https://www.carlsguides.com/strategy/civilization5/diplomacy.php)). O Civilization VI
põe prazo na conta: "You cannot offer peace until 10 turns after a war was started. Also, once you
make peace, you cannot declare war with the same Civ for an additional 10 turns" ([manual do Civ
VI](https://store.steampowered.com/manual/289070), páginas 145 e 146 do PDF).

Os números de peso da IA não estão documentados: a página da modiki sobre
[GlobalDiplomacyAIDefines](https://modiki.civfanatics.com/index.php?title=GlobalDiplomacyAIDefines) é
um esboço e traz um único valor (`MC_GIFT_WEIGHT_THRESHOLD` 100). Não inventei pesos.

### 2.5 O que o jogador vê de uma cidade estrangeira

Aqui a resposta honesta é: **as fontes escritas não têm uma lista do que é público e do que é
privado numa cidade alheia**. O que elas dão é o desenho por contraste, e ele basta para decidir:

- Telas de comparação e de número são **do jogador, sobre o próprio império**: o Economic Overview
  "provides a more in-depth list of your cities, showing their population, defensive strength, output
  of food, science, gold, culture and productivity, and what it is currently building and how long"
  ([manual do Civ V](https://store.steampowered.com/manual/8930), página 27 do PDF). Produção em
  andamento é informação **sua**.
- A cidade alheia é um **ponto de contato**, não uma ficha: clicar nela abre a diplomacia
  ([Carl's Guides](https://www.carlsguides.com/strategy/civilization5/diplomacy.php)); os números
  dela entram pela mesa de troca, quando a IA aceita negociar a cidade, com a nota de que "a
  civilization will part with a city only with great reluctance"
  ([Diplomacy (Civ5)](<https://civilization.fandom.com/wiki/Diplomacy_(Civ5)>)).
- O Civilization VI formaliza a gradação: o painel do líder mostra "information about your current
  relationship, diplomatic visibility level, their agendas, gossip, and more" ([manual do Civ
  VI](https://store.steampowered.com/manual/289070), página 140 do PDF). Existe um nível de
  visibilidade diplomática que decide **quanto** você sabe do outro, em vez de tudo ou nada.

Traduzindo para o CivProto: o que é público de uma cidade alheia é o que se vê do lado de fora (nome,
dono, posição, vida, força de defesa visível, muralhas) mais o que a diplomacia revelar; o que é
privado é a produção, a fila, os edifícios e os rendimentos. A regra prática de desenho: **se a
informação serve para atacar, é pública; se serve para administrar, é privada.**

## 3. Defesa de cidade no Civ V (ressalva 12)

### 3.1 Vida, cura e captura

- A cidade saudável tem **200 pontos de vida** (HP) no Brave New World, mais o que as construções
  defensivas acrescentam
  ([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)). O manual do
  jogo original fala em **20 pontos** e captura quando chega a zero
  ([manual do Civ V](https://store.steampowered.com/manual/8930), página 61 do PDF): a escala mudou
  num patch, e as duas fontes estão certas para versões diferentes. Para o CivProto, o número que
  interessa é o do BNW, 200, porque é a versão que o dono conhece.
- **Cura**: "The amount healed is approximately 10-15% of the city's total HP"
  ([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)). O manual do
  original diz o piso: "A city heals at least one point of damage every turn, even during combat.
  Therefore to capture a city the attacker must do more than one point of damage per turn"
  ([manual do Civ V](https://store.steampowered.com/manual/8930), página 61 do PDF).
- **Captura**: a vida chega a 1, e só uma unidade de **corpo a corpo** que entre na casa captura.
  Ataque à distância não desce a cidade de 1 HP. Ao capturar, "all defensive buildings, such as Walls
  and Castles, are destroyed", uma seleção aleatória de outros edifícios também, e a população cai
  pela metade ([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)).
- **A cidade sempre luta com a força cheia**: "Lower HP doesn't affect a city's strength as it does
  for units, a city always fights at its full strength"
  ([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)). É a diferença de
  regra mais importante em relação a uma unidade.

### 3.2 De que a força da cidade é feita

Cinco fatores, na lista da wiki
([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)):

| fator | efeito |
|---|---|
| Base por era | cerca de 9 a 10 na Era Antiga, 50 a 60 na Era Moderna |
| Vantagem de terreno | cidade em colina ganha força extra |
| População | cada cidadão aumenta a força |
| Construções defensivas | cada uma aumenta a força |
| Guarnição | unidade **terrestre** estacionada soma parte da força dela |

O manual confirma os três primeiros e o das construções: "The city's Combat Strength is based upon the
city's size, its location (cities on hills are tougher), and whether its owner has constructed walls
or other defensive works"
([manual do Civ V](https://store.steampowered.com/manual/8930), página 60 do PDF).

### 3.3 O ataque à distância da cidade

Este é o coração da ressalva 12: "Every city has the ability to shoot at attacking armies. The attack
has a range of 2, complete visibility (no terrain features impede it), and is always at 40% of the
city's full Strength (60% with Oligarchy), even if the city itself is damaged. Bonus Strength gained
from defensive buildings is not applied when the city attacks. Being a ranged attack, the targets
cannot retaliate"
([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)). A política de
Oligarquia, sozinha, dobra esse percentual no jogo original e dá +50% no Gods and Kings e no Brave New
World ([Oligarchy (Civ5)](<https://civilization.fandom.com/wiki/Oligarchy_(Civ5)>)). O manual do
original diz o mesmo em uma frase: a cidade tem força de combate à distância igual à força cheia e
alcance 2 ([manual do Civ V](https://store.steampowered.com/manual/8930), página 61 do PDF), o que é
a versão de 2010 da mesma regra, antes do rebalanceamento.

Ordem de resolução, juntando as fontes:

1. A cidade é atacada. Se o ataque é **corpo a corpo**, a cidade **revida** no mesmo combate, como
   qualquer combate corpo a corpo. Se o ataque é **à distância**, não há revide imediato.
2. No turno dela, a cidade faz **um** ataque à distância, alcance 2, ignorando terreno, com 40% (ou
   60%) da força, contra qualquer unidade inimiga ao alcance.
3. A unidade atacada por esse disparo não pode retaliar.

### 3.4 Muralhas e as outras defesas

As construções defensivas somam **duas coisas**: força de combate e vida. Os números das fichas:

| construção | força de cidade | vida | requisito |
|---|---|---|---|
| Muralhas | +5 | +50 | Alvenaria, custo 75 ([Walls (Civ5)](<https://civilization.fandom.com/wiki/Walls_(Civ5)>)) |
| Castelo | +7 | +25 | Muralhas e Cavalaria, custo 160 ([Castle (Civ5)](<https://civilization.fandom.com/wiki/Castle_(Civ5)>)) |
| Arsenal | +9 | +25 | ([Arsenal (Civ5)](<https://civilization.fandom.com/wiki/Arsenal_(Civ5)>)) |
| Base Militar | +12 | +25 | ([Military Base (Civ5)](<https://civilization.fandom.com/wiki/Military_Base_(Civ5)>)) |

E a assimetria que dá caráter ao cerco: **esse bônus não vale quando a cidade ataca**, só quando ela
é atacada ([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)). Muralha
deixa a cidade mais difícil de tomar sem deixar o disparo dela mais forte.

Contra isso, o atacante tem as armas de cerco: "Certain ranged units, Catapults, Trebuchets, and so
forth, are classified as siege weapons. These units get large combat bonuses (+200%) when attacking
enemy cities"
([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)). No original elas
ainda precisavam se montar antes de atirar, e a montagem é uma ação com nome próprio e tecla própria,
"Set Up Artillery" no S
([manual do Civ V](https://store.steampowered.com/manual/8930), páginas 212 e 208 do PDF).

### 3.5 A guarnição, e o detalhe que quase ninguém implementa

- Só unidade **terrestre** conta como guarnição. Navio e avião estacionados não somam força, embora
  fiquem protegidos dentro da cidade
  ([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)).
- A unidade guarnecida **não toma dano** quando a cidade é atacada, e é destruída se a cidade cai
  ([manual do Civ V](https://store.steampowered.com/manual/8930), página 61 do PDF).
- Se a guarnição **sai da cidade para atacar**, a cidade perde o bônus naquele momento, e o manual é
  explícito: "if it does so the city loses its garrison bonus"
  ([manual do Civ V](https://store.steampowered.com/manual/8930), página 61 do PDF). A wiki
  complementa que o bônus volta se a unidade terminar o turno dentro da cidade
  ([City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>)).
- O manual resume o papel dela: "A city's owner may garrison a military unit inside the city to
  bolster its defenses. A portion of the garrisoned unit's combat strength is added to the city's
  strength" ([manual do Civ V](https://store.steampowered.com/manual/8930), página 61 do PDF).

### 3.6 Como a cidade reage ao cerco, em uma frase

A cidade não fica passiva: ela atira em quem se aproxima, continua atirando com a força cheia mesmo
quase destruída, cura todo turno e só cai para uma unidade de corpo a corpo que entre na casa. O
atacante precisa de cerco, de várias unidades e de mais dano por turno do que a cura, senão o cerco
não fecha.

## 4. Hierarquia da HUD para o rework (ressalva 8)

### 4.1 O que o Civ V deixa no mapa e o que vira tela cheia

O manual lista as telas de informação e diz que "the screens are accessible from buttons on the Main
Map, and via shortcut keys" ([manual do Civ V](https://store.steampowered.com/manual/8930), página 25
do PDF). A tabela de atalhos do mesmo manual fecha o par tela e tecla, uma por uma: F1 Civilopedia,
F2 Economic Info, F3 Military Info, F4 Diplomacy Info, F5 Social Policies, F6 Tech, F7 Notification
Log, F8 Victory Progress, F9 Demographics, F10 Strategic View, e ainda Enter para encerrar o turno e
Period para a próxima unidade (página 208 do PDF). Toda tela de consulta tem **um botão e uma tecla**,
e a tecla é a mesma para sempre: o jogador decora o caminho.

A divisão que ele descreve, item por item:

| peça | comportamento | o que ela é |
|---|---|---|
| Research Info | botão que **alterna** a tela | consulta curta, volta ao mapa |
| Unit List | botão que **alterna** um painel | lista, seleção leva a câmera à unidade |
| City List | botão que **alterna** um painel | lista, clique abre a cidade |
| Diplomacy Info Panel | botão que **alterna** um painel | lista de civs e cidade-estados, mostra também a pontuação |
| Victory Progress | tela | leitura longa de progresso |
| Demographics | tela | comparação com os outros |
| Notification History | tela | histórico com o turno de cada aviso |
| Military Overview | tela | unidades e suprimento |
| Economic Overview | tela | cidades com produção e rendimento |

Três camadas, portanto: **a faixa que nunca sai** (no Civ V, a Status Bar no topo, com cultura,
felicidade no canto superior esquerdo e o número do turno), **o painel que alterna** (listas curtas,
consulta rápida, o mapa continua visível) e **a tela cheia** (comparação, histórico, progresso). O
critério que separa a segunda da terceira é o tempo de leitura: lista que se resolve em dois segundos
é painel, tabela que se estuda é tela.

### 4.2 O mesmo desenho no Civilization VI

O manual do Civ VI descreve a hierarquia de forma ainda mais explícita
([manual do Civ VI](https://store.steampowered.com/manual/289070), páginas 28 a 37 do PDF):

- **Information Bar**: "the black stripe across the top of the game that contains important
  information like yields (Science, Culture, Faith, Gold, etc.), as well as information about
  Resources you currently possess, as well as links to the Civilopedia, the in-game Menu, and the turn
  number, date, and time". Uma faixa, sempre visível, só leitura.
- **Painéis de canto com botões que alternam telas**: no canto superior esquerdo, árvore de
  tecnologia, árvore de civismos, governo, religião, grandes pessoas, grandes obras; no canto superior
  direito, ranking mundial, cidade-estados, espionagem, rotas de comércio.
- **Diplomacy Ribbon**: a fita com os retratos dos líderes conhecidos, no topo do centro. Clicar num
  retrato abre o painel do líder.
- **Ações no painel da unidade**, embaixo, com nome de resultado: dormir, fortificar, fortificar até
  curar, atacar, fundar cidade. E o "combat preview" no rodapé mostra o resultado provável antes do
  ataque.

Compare com o CivProto: o dono reclamou de "muita informação condensada" na legenda de atalhos
(ressalva 1) e de um botão "Construir" sem dizer o que constrói (ressalva 8). Nas duas queixas o Civ
V e o Civ VI fazem a mesma coisa: **o rótulo nomeia o resultado** ("Fortify Until Healed", não
"Fortify"), e **o que é referência de consulta não mora na tela**, mora atrás de um botão com atalho.

### 4.3 Os princípios que dá para sustentar com fonte

1. **Uma faixa permanente para o que muda todo turno** (ouro, ciência, cultura, felicidade, turno):
   fonte acima, os dois manuais.
2. **Painel que alterna para o que se consulta e se fecha**, mantendo o mapa visível: as listas do
   Civ V e os painéis de canto do Civ VI.
3. **Tela cheia para o que se compara e se estuda**: progresso de vitória, demografia, histórico de
   avisos.
4. **Ação nomeada pelo resultado, com motivo quando indisponível**: os nomes de ação do Civ VI e o
   `EndTurnBlockingChanged` do Civ V, que diz por que o turno não pode acabar.
5. **O mesmo dado em uma camada só.** O Civ V repete o número do turno no topo e não no centro
   inferior, e põe a espera no centro inferior. Cada peça responde a uma pergunta.

**O que não achei**: nenhuma fonte em que um designer da Firaxis explique esses princípios em texto
próprio. O que existe é o manual descrevendo o resultado. Procurei no designer-notes.com por
"interface" e o retorno de busca veio vazio; os sites de catálogo de tela estão fora (403 e NXDOMAIN,
seção "Como a pesquisa foi feita"). Então os cinco princípios acima são **leitura minha das fontes**,
não citação de designer.

## 5. Notificações e o clique que leva a câmera (ressalva 7)

### 5.1 O que uma notificação é, em dados

A modiki publica a tabela do `notifications.xml`
([Notifications](https://modiki.civfanatics.com/index.php?title=Notifications)):

| campo | tipo | padrão | observação |
|---|---|---|---|
| `ID` | inteiro | automático | chave primária |
| `NotificationType` | texto | | único |
| `Welcomeness` | inteiro | 0 | |
| `Urgent` | booleano | falso | |

São quatro campos: tipo, boa-vindabilidade e urgência. Não há coordenada, nem alvo, nem texto no
XML. Isso é decisivo para a ressalva 7: **o alvo do aviso não é dado da notificação**, ele é resolvido
na hora do clique, pelo motor, a partir do tipo e dos argumentos que o jogo passou ao criá-la.

### 5.2 Clique esquerdo, clique direito

- Clique esquerdo: a interface chama `UI.ActivateNotification( Id )`, e o motor faz o resto
  ([UI (Civ5 Type)](<https://modiki.civfanatics.com/index.php?title=UI_%28Civ5_Type%29>)). O EUI
  registra o clique em `Mouse.eLClick` e delega para essa função
  (`notificationpanel/notificationpanel.lua`), e para um caso que o motor não cobre (missão de
  cidade-estado) ele faz o movimento de câmera na mão: `UI.LookAt( plot, 0 )` mais
  `Events.GameplayFX`. É a prova de que **o padrão do jogo é "o motor sabe para onde ir"**, e que
  quando não sabe, a saída é a interface guardar o alvo e chamar `LookAt`.
- Clique direito **remove** a notificação (`UI.RemoveNotification`), e o manual confirma o
  comportamento na prática: "If you don't wish to select a Policy that turn, you may right-click the
  notification to dismiss it. The game will not remind you again though, so this can be risky"
  ([manual do Civ V](https://store.steampowered.com/manual/8930), página 95 do PDF). Ou seja:
  dispensar é definitivo, e o jogo avisa que é.
- A câmera tem estado consultável: `UI.IsCameraMoving()`, e o movimento é pedido por
  `UI.LookAt( plot, arg )` ([UI (Civ5 Type)](<https://modiki.civfanatics.com/index.php?title=UI_%28Civ5_Type%29>)).

### 5.3 Como a lista se organiza

- Existe **histórico completo** separado da pilha da tela: a tela "Notification History" (atalho F7,
  "Notification Log") "lists all of the notifications your civilization has received over the course
  of the game, and the turns you received them" ([manual do Civ V](https://store.steampowered.com/manual/8930),
  páginas 26 e 208 do PDF). O aviso que sai da tela não desaparece do jogo.
- Na tela, o EUI trabalha com **instâncias por tipo** mais uma fila: guarda o índice de cada
  notificação ativa (`g_ActiveNotifications[Id] = index`), empilha os alertas num `AlertStack` do
  `ingame.lua` (`InstanceManager:new("AlertMessageInstance", ..., Controls.AlertStack)`) e remove por
  id quando o evento de remoção chega (`NotificationRemoved`).
- **Ao trocar o jogador ativo, a pilha é limpa e reemitida** (`OnSetActivePlayer()` chama
  `UI.RebroadcastNotifications()`), o que faz sentido num jogo com vários humanos e não faz nenhum
  sentido no CivProto, que tem um humano só.
- O texto do aviso é montado no tooltip, não no cartão: o EUI monta dicas com várias linhas
  (`tips:insert(...)`, `tips:concat("[NEWLINE]")`). O cartão na tela é curto, o detalhe está no
  passar do mouse.

### 5.4 O que não se confirma

- **Quantos cartões ficam visíveis ao mesmo tempo na versão original.** O `TETO_DE_AVISOS := 3` do
  CivProto não tem equivalente que eu tenha encontrado em fonte escrita. O EUI tem teto configurável,
  e isso é do mod.
- **A ordem exata da pilha** (mais novo em cima ou embaixo). O código do EUI empilha por instância e
  rotaciona, mas sem tela eu não afirmo qual é a ordem que o jogador vê.
- **O que o clique faz quando o alvo já não existe** (unidade morta, cidade tomada). Não achei
  tratamento documentado; o EUI tem proteções espalhadas, e isso é do mod.

## 6. O que isso vira no CivProto

Regra destas propostas: cada uma é uma fatia que dá para provar na tela, e nenhuma delas inventa
regra nova de jogo. Os nomes de arquivo e linha citados vêm de
[94-ressalvas-do-dono.md](94-ressalvas-do-dono.md); eu não reli `scripts/hud.gd` nem
`scripts/sim/jogo.gd` nesta pesquisa.

### 6.1 Ressalva 4, o indicador de turno

O que o Civ V entrega e o CivProto não tem: um aviso por evento com **quem** está jogando
(`RemotePlayerTurnStart( PlayerID )`), um estado global de "motor ocupado" (`IsGameCoreBusy` no
código da interface) e o motivo de bloqueio do fim de turno (`EndTurnBlockingChanged`). Proposta em
três fatias, nesta ordem:

1. **Sinal do simulador (uma função, sem tela).** Antes de cada iteração do laço de donos em
   `scripts/sim/jogo.gd` (as duas ocorrências por volta das linhas 5232 e 6853), publicar
   `turno_em_andamento = { dono = dono, indice = i, total = numero_de_donos() - DONO_RIVAL }`, e
   limpar no fim do laço. O HUD só lê. Sem esse sinal, qualquer indicador é mentira: hoje o HUD
   "só recebe o resultado no fim", como diz o documento 94.
2. **O cartão no centro inferior.** Conteúdo, na ordem de leitura: retrato ou ícone do dono (o mesmo
   que a HUD já usa para ele), nome curto da civilização, "Turno 2 de 5", e a fase ("jogando" ou
   "resolvendo"). Sem barra de progresso falsa, sem "pensando" animado por tempo indeterminado.
3. **Regras de aparição.** Só aparece se a espera passar de cerca de 0,4 segundo (evita piscar em
   turno instantâneo); troca de conteúdo no lugar, sem animação de entrada e saída a cada rival, para
   cinco rivais não virarem cinco flashes; não captura clique, não escurece o mapa, não bloqueia o
   fim de turno.

O que muda quando **vários jogam em sequência**: o cartão é o mesmo e o conteúdo é que anda. Uma
linha de cinco posições (ou cinco pontos) mostrando em qual dono o laço está, para o jogador saber que
falta pouco ou muito. Quando **o jogador é o último**, o cartão mostra o último rival e depois some,
porque a vez volta para ele; não existe caso especial, e isso é coerente com o que o Civ V faz (ele
não tem um "você é o último", tem a fila andando).

E a separação que vale copiar: **o contador de turno fica na faixa de cima**, como o
`TXT_KEY_TP_TURN_COUNTER` do Civ V, e o centro inferior é só da espera. Prova de turno nova, como o
documento 94 já avisa.

### 6.2 Ressalva 8, o rework da HUD em três camadas

O desenho que as duas fontes sustentam, aplicado ao que o CivProto tem hoje:

| camada | o que fica | no CivProto |
|---|---|---|
| faixa permanente | recursos que mudam todo turno, número do turno, botão de fim de turno com motivo de bloqueio | topo da tela, uma linha, só leitura fora do botão de turno |
| painel que alterna | listas: unidades, cidades, avisos | a legenda de atalhos inteira (ressalva 1) sai da tela e vira este painel, com atalho; a lista de avisos ganha teto e o histórico completo fica atrás de um botão |
| tela cheia | comparação e histórico | progresso de vitória, demografia, histórico de avisos, e a ficha de cidade estrangeira deixa de existir (ressalva 3) |

Ganhos concretos e baratos, na ordem em que eu faria:

1. **Rótulo do Construir** (a parte pequena da ressalva 8): o botão passa a nomear o resultado. Não é
   invenção de desenho: o Civ V já faz exatamente isso com o trabalhador, e a tabela de atalhos lista
   as ações pelos nomes dos resultados, uma linha para cada melhoria, "Construct a Farm", "Construct
   a Mine", "Construct a Trading Post", "Construct a Quarry", "Construct a Pasture", "Construct a
   Lumber Mill", "Construct a Road", cada uma com tecla própria
   ([manual do Civ V](https://store.steampowered.com/manual/8930), página 208 do PDF). O Civ VI faz o
   mesmo com as ações de unidade ("Fortify Until Healed", "Found City"). Então: "Construir Fazenda",
   "Construir Mina", "Construir Estrada". Quando nada cabe na casa, o botão fica desabilitado e a dica
   diz o motivo. O dado já existe (`MELHORIAS.pode_construir`, `hud.gd:2379` a `2424`).
2. **A legenda de atalhos sai da tela** e vira painel de ajuda, no modelo das telas de informação do
   Civ V: atalho abre, atalho fecha, mapa continua visível.
3. **Cada peça responde a uma pergunta só.** Se um número aparece em dois lugares, um dos dois sai.
   É o teste mais barato para medir o rework: contar quantos elementos a tela tem hoje e quantos
   respondem a uma pergunta que nenhuma outra peça responde.

O que eu **não** proponho: redesenhar por gosto. A ressalva 8 é decisão de desenho do dono, e o
documento 94 já registra que precisa de referência aprovada antes de mexer.

### 6.3 Ressalva 12, a cidade que se defende

O CivProto já tem força e vida de cidade (`defesa_de_cidade`, `vida_de_cidade`, `dano_de_cidade` em
`scripts/sim/combate.gd:22` a `30`) e só não revida porque o contra-ataque está atrás de
`not alvo_e_cidade` (`combate.gd:45`). O que o Civ V faz, e o que eu proponho em três fatias:

1. **Revide à distância, sem tocar no resto.** Quando uma unidade ataca uma cidade, a cidade
   responde com um ataque à distância de alcance 2, calculado com **40% da força de defesa dela**, e
   o atacante **não retalia** esse disparo. A cidade atira uma vez por turno de quem a possui, não a
   cada ataque recebido: no Civ V o ataque é da cidade no turno dela, e o revide imediato existe para
   corpo a corpo. Essa distinção é a que evita o efeito "cidade metralhadora" quando três unidades
   atacam no mesmo turno.
2. **Cura e piso de vida.** A cidade cura de 10 a 15% da vida máxima por turno, e ataque à distância
   não consegue baixar de 1. Captura exige corpo a corpo entrando na casa.
3. **Muralhas e guarnição.** Muralhas somam +5 de força e +50 de vida (depois castelo +7 e +25,
   arsenal +9 e +25, base militar +12 e +25), com a assimetria do Civ V: **esse bônus vale para se
   defender, não para o disparo da cidade**. Guarnição soma parte da força da unidade terrestre e
   desaparece enquanto a unidade estiver fora da cidade.

A ordem importa porque cada fatia é provável sozinha: a primeira já resolve o sintoma que o dono
sentiu ("cidade apanhada não revida"), e as outras duas são a regra completa.

### 6.4 As ressalvas vizinhas que esta pesquisa também atende

| ressalva | o que o Civ V faz | fonte | tamanho |
|---|---|---|---|
| 3, cidade estrangeira | clicar na cidade do rival leva à diplomacia; produção e fila são informação privada, do Economic Overview | [Carl's Guides](https://www.carlsguides.com/strategy/civilization5/diplomacy.php), [manual do Civ V](https://store.steampowered.com/manual/8930) p.27 | pequeno, uma tela |
| 7, clique no aviso | o motor resolve o alvo (`UI.ActivateNotification`); quando não resolve, a interface guarda a coordenada e chama `UI.LookAt` | [UI (Civ5 Type)](<https://modiki.civfanatics.com/index.php?title=UI_%28Civ5_Type%29>), [manual do Civ V](https://store.steampowered.com/manual/8930) p.95 | pequeno |
| 10, pedir paz | ação própria (`FROM_UI_DIPLO_EVENT_HUMAN_NEGOTIATE_PEACE`), botão desabilitado com motivo e contagem quando travada, mesa de troca com a paz como item | código do EUI, [Diplomacy (Civ5)](<https://civilization.fandom.com/wiki/Diplomacy_(Civ5)>) | médio |

O padrão que se repete nas três: **o jogo nunca esconde a ação nem deixa o jogador no escuro sobre o
motivo**. Ele mostra, desabilita e explica.

## 7. O que não consegui confirmar

1. **O ícone do turno em si**: formato, tamanho, posição exata e conteúdo durante a espera. Nenhuma
   fonte escrita descreve. O que confirmei é o mecanismo (evento com `PlayerID`, estado de motor
   ocupado) e a existência da lista de civilizações ordenada por pontuação. O resto da descrição do
   dono (ícone no centro inferior) fica como memória dele, que é boa fonte de comportamento, não de
   detalhe.
2. **Um tratamento especial para "o jogador é o último"**. Não existe em nenhuma das fontes.
3. **A ordem de processamento dos turnos no motor** (por `PlayerID`, por ordem de fundação ou outra).
   Existe o evento por jogador, não a regra da ordem.
4. **Números de peso da IA na paz**. A página de `GlobalDiplomacyAIDefines` na modiki é esboço, com um
   único valor.
5. **A lista do que é público e do que é privado numa cidade estrangeira**, na letra. Só achei o
   desenho por contraste (telas de administração são suas, contato é diplomacia, Civ VI tem nível de
   visibilidade).
6. **Princípios de HUD escritos por designer**. Não achei texto de designer da Firaxis sobre
   hierarquia de HUD. Os cinco princípios da seção 4.3 são leitura minha dos manuais.
7. **Teto de notificações visíveis e ordem da pilha** na versão original.
8. **thevideogamedatabase.com**: não resolve em DNS nesta máquina. O dono pediu essa fonte na
   ressalva 8, e ela continua em aberto: precisa ser aberta no navegador dele, com o add-on, ou
   testada de outra rede.
9. **Busca na web**: indisponível nesta sessão (HTTP 402 na API de busca). Toda a pesquisa foi por URL
   direta. Uma varredura com busca de verdade pode achar o que faltou nos itens 1, 2 e 6.

## Fontes

Todas lidas em 13/12/2026.

| fonte | o que ela deu | como foi lida |
|---|---|---|
| [Manual do Civilization V (PDF, 294 páginas)](https://store.steampowered.com/manual/8930) | formatos de turno, telas de informação, cidade em combate, dispensar notificação, atalhos | PDF oficial baixado e texto extraído |
| [Manual do Civilization VI (PDF, 192 páginas)](https://store.steampowered.com/manual/289070) | hierarquia da HUD, barra de informação, painéis, diplomacia, paz com prazo de 10 turnos | PDF oficial baixado e texto extraído |
| [City combat (Civ5)](<https://civilization.fandom.com/wiki/City_combat_(Civ5)>) | vida, cura, força, ataque à distância, guarnição, captura | wikitexto da wiki |
| [Diplomacy (Civ5)](<https://civilization.fandom.com/wiki/Diplomacy_(Civ5)>) | como abrir, negociar paz, preço, tratado de 10 turnos | wikitexto da wiki |
| [Walls (Civ5)](<https://civilization.fandom.com/wiki/Walls_(Civ5)>), [Castle (Civ5)](<https://civilization.fandom.com/wiki/Castle_(Civ5)>), [Arsenal (Civ5)](<https://civilization.fandom.com/wiki/Arsenal_(Civ5)>), [Military Base (Civ5)](<https://civilization.fandom.com/wiki/Military_Base_(Civ5)>) | números das defesas | fichas da wiki |
| [Oligarchy (Civ5)](<https://civilization.fandom.com/wiki/Oligarchy_(Civ5)>) | bônus de força à distância com guarnição | ficha da wiki |
| [Events (Civ5 Type)](<https://modiki.civfanatics.com/index.php?title=Events_%28Civ5_Type%29>) | assinaturas dos eventos de turno | modiki |
| [UI (Civ5 Type)](<https://modiki.civfanatics.com/index.php?title=UI_%28Civ5_Type%29>) | `ActivateNotification`, `RemoveNotification`, `LookAt`, `IsCameraMoving` | modiki |
| [Notifications](https://modiki.civfanatics.com/index.php?title=Notifications) | campos do `notifications.xml` | modiki |
| [GlobalDiplomacyAIDefines](https://modiki.civfanatics.com/index.php?title=GlobalDiplomacyAIDefines) | esboço, um valor | modiki |
| [Enhanced User Interface, repositório](https://github.com/vans163/ui_bc1) | código da interface do jogo copiado para mod | leitura de `notificationpanel/notificationpanel.lua` e `toppanel/toppanel.lua` |
| [Carl's Guides, diplomacia](https://www.carlsguides.com/strategy/civilization5/diplomacy.php) | os quatro botões, clique na cidade alheia, peso do poder militar | página lida |

Nota de licença: os dois manuais são material da Firaxis e da 2K, citados aqui em trecho curto para
pesquisa interna; a wiki da série publica sob CC-BY-SA; o EUI é mod de terceiro, e o que este
documento usa dele é descrição de comportamento, não código copiado para o projeto.
