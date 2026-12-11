# Roteiro do jogador: primeiros 15 minutos

Documento da task-7 do estúdio. Descreve o que o jogador vê e faz do minuto 0 ao minuto 15 no protótipo CivProto, e onde a tela deixa de ensinar o próximo passo.

Método: toda afirmação sobre o jogo foi conferida lendo o código, com arquivo e linha. A cena principal não foi executada, o jogo não foi jogado e nenhum comando de git foi rodado. O que só a execução pode responder está marcado como "a conferir" na seção 3.

Arquivos lidos, com o tamanho da revisão em que cada afirmação foi conferida: `scripts/main.gd` (1316 linhas), `scripts/hud.gd` (937 linhas), `scripts/sim/jogo.gd` (1148 linhas), `scripts/sim/ia_rival.gd` (585 linhas), `scripts/sim/combate.gd` (54 linhas), `scripts/sim/mapa.gd` (152 linhas), `scripts/camera_rig.gd` (60 linhas), `scripts/hex_grid.gd` (312 linhas), `data/sim/unidades.json` (10 linhas), `data/sim/edificios.json` (14 linhas), `data/sim/tecnologias.json` (32 linhas), `project.godot` (23 linhas), `docs/estudio/06-tom-de-voz.md` (159 linhas) e `docs/estudio/08-contrato-combate-ia.md`. Leitura em 01/12/2026.

## Vocabulário usado neste roteiro

O jogador não encontra estes termos explicados na tela. Aqui eles vêm antes do primeiro uso.

| Termo | O que é | Referência no código |
|---|---|---|
| HUD | a camada de interface desenhada por cima do mapa, com barra do topo, cartões e painéis | `scripts/hud.gd:1-60` |
| Turno | a rodada do jogo: o jogador age, e o rival age no mesmo comando, antes de o turno virar | `scripts/sim/jogo.gd:805`, `scripts/sim/jogo.gd:812` |
| Hexágono | a casa do mapa; cada unidade e cada cidade ocupa uma | `scripts/sim/mapa.gd:20-22` |
| Adjacente | hexágono vizinho, a um passo de distância | `scripts/sim/mapa.gd:125-131` |
| Alcance | quantos hexágonos a unidade atinge com um ataque; o guerreiro tem 1 | `scripts/sim/jogo.gd:511`, `data/sim/unidades.json:2` |
| Produção | o esforço de construção que a cidade acumula a cada turno | `scripts/sim/jogo.gd:168-176` |
| Fila de produção | o item único que a cidade constrói, um por vez | `scripts/sim/jogo.gd:838-840` |
| Colono | unidade civil que funda cidade e não ataca | `data/sim/unidades.json:3`, `scripts/sim/jogo.gd:386-387` |
| Prévia de ataque | o cartão que mostra o dano do ataque antes do clique | `scripts/hud.gd:569-598` |
| Semente | o número que gera o mapa e o estado inicial da partida | `scripts/main.gd:49` |
| Arquivo da partida | o retrato da partida gravado em disco, com o mapa, as unidades, as cidades e a pesquisa | `scripts/main.gd:32`, `scripts/sim/jogo.gd:1046` |

## 1. Roteiro dos primeiros 15 minutos

Premissas fixas desta partida: janela de 1600 por 900 pixels (`project.godot:15-18`), mapa de 34 por 24 hexágonos (`scripts/sim/mapa.gd:20-21`), semente 20261129 (`scripts/main.gd:49`), então toda partida nova começa igual. Os tempos são estimativas de leitura calma, não medições.

### Passo 0 (antes do cronômetro): a tela de partida nova

O jogo abre no menu; `Nova partida` leva à tela de escolha, que agora tem seis linhas de jogador.
O slot 1 é você; as linhas 2 a 6 são as vagas de IA. Clicar uma linha faz dela o slot ativo, e a
coluna da esquerda senta a nação clicada ali; no slot 1 a nação é a sua. As linhas escrevem o
estado em letras pequenas à direita: `VOCÊ`, `IA`, `LIVRE` ou `FECHADO`. No mapa pequeno as vagas 5
e 6 escrevem `Fechado pelo mapa`: o mapa só suporta quatro jogadores. Fechar todas as vagas desliga
o `Começar` e a coluna diz por quê. Depois do `Começar` há uma tela de carregamento com o nome da
nação escolhida e uma barra; ela fica no ar entre 0,6 e 2,4 segundos e sai com um fade.

### Passo 1 (0:00 a 0:30): reconhecer a tela inicial

- **Olhar:** o mapa de hexágonos, com água azul-escura nas bordas, planície verde, campo amarelado, floresta verde-escura, colina marrom e montanha cinza (`scripts/hex_grid.gd:60-84`). No meio, o colono é uma cápsula na cor do jogador, mais clara que a do rival (`scripts/main.gd:241-249`).
- **Fazer:** nada, só olhar por alguns segundos.
- **Deve acontecer:** a câmera abre em cima do colono e ele já vem selecionado (`scripts/main.gd:324-328`); o cartão de baixo à esquerda mostra o nome, "Vida  100 / 100" e "Força  0   ·   2 de 2 movimentos" (`scripts/hud.gd:526-534`, nome montado em `scripts/main.gd:593`); no canto superior direito aparece o aviso "Você começa com um colono e um guerreiro." (`scripts/sim/jogo.gd:79`, entregue por `scripts/main.gd:569-570`); a barra do topo mostra "Turno 1" (`scripts/hud.gd:412`).
- **Se não acontecer:** aperte Esc uma vez, que só limpa a seleção (`scripts/main.gd:745-750`), e clique no colono (`scripts/main.gd:784-786`). Se a tela abrir sem unidade nenhuma, o problema é da cena e não do jogo: anote na seção 3.

### Passo 2 (0:30 a 1:00): ler a barra do topo

- **Olhar:** a faixa do topo, da esquerda para a direita: "Turno 1", "Ouro  20   (+2)", "Ciência  2/turno", "Cultura  1   (+1)", "Cidades  0" e, na ponta direita, "Rival   ·   0 cidades   ·   2 unidades" (`scripts/hud.gd:113-131`, `scripts/hud.gd:412-417`, `scripts/hud.gd:460-464`, valores iniciais em `scripts/sim/jogo.gd:63-64` e rendimento em `scripts/sim/jogo.gd:156`).
- **Fazer:** nada.
- **Deve acontecer:** os cinco números e o resumo do rival aparecem sem sobreposição. Ouro e Cultura crescem por turno; Ciência é taxa por turno, não estoque, então o número dela não acumula no topo (`scripts/sim/jogo.gd:751-752`).
- **Se não acontecer:** se o texto aparecer cortado, anote na seção 3. A barra usa posições fixas em pixels para 1600 por 900 (`scripts/hud.gd:22-23`).

### Passo 3 (1:00 a 1:30): andar com a câmera e aproximar

- **Olhar:** o mapa se desloca e a distância da câmera muda.
- **Fazer:** segure W, A, S, D ou as setas para andar (`scripts/main.gd:682-689`). Gire a roda do mouse para aproximar e afastar; o limite vai de 7 a 46 unidades de distância (`scripts/main.gd:723-726`, `scripts/camera_rig.gd:13-14`).
- **Deve acontecer:** o mapa anda com suavidade e o zoom para nos limites, sem girar a câmera (rotação está desligada em `scripts/camera_rig.gd:12`).
- **Se não acontecer:** clique uma vez no mapa para tirar o foco de um botão do HUD e tente de novo. Nenhum texto da tela ensina esses dois controles: ver a lacuna G1 na seção 2.

### Passo 4 (1:30 a 2:00): reconhecer as duas unidades

- **Olhar:** o colono com a marca amarela por baixo, que indica a unidade selecionada (`scripts/main.gd:163-167`, `scripts/main.gd:811-818`), e o guerreiro na casa vizinha, com a barra de vida verde acima (`scripts/sim/jogo.gd:69-77`, `scripts/main.gd:339-372`).
- **Fazer:** clique com o botão esquerdo no guerreiro e depois no colono, alternando (`scripts/main.gd:784-786`).
- **Deve acontecer:** o cartão de baixo troca: o guerreiro tem "Força  8" e o colono tem "Força  0" (`data/sim/unidades.json:2-3`). Força 0 significa que o colono não ataca (`scripts/sim/jogo.gd:507-508`).
- **Se não acontecer:** se o cartão não trocar, veja se o clique caiu sobre o HUD e não sobre o mapa: o painel da cidade consome o clique (`scripts/hud.gd:309`).

### Passo 5 (2:00 a 2:30): fundar a primeira cidade

- **Olhar:** o tile do colono e, depois, a cidade de anel verde que nasce no lugar dele (`scripts/main.gd:260-273`, cor do dono em `scripts/main.gd:12`).
- **Fazer:** com o colono selecionado, aperte B (`scripts/main.gd:735-736`) ou clique no botão "Fundar cidade  B" (`scripts/hud.gd:212`).
- **Deve acontecer:** o colono desaparece (ele é consumido: `scripts/sim/jogo.gd:402`), aparece o aviso "A cidade de Roma foi fundada." (`scripts/sim/jogo.gd:403`), a barra do topo muda para "Cidades  1" (`scripts/hud.gd:416`) e a seleção é limpa (`scripts/main.gd:877`).
- **Se não acontecer:** o aviso vermelho "Não foi possível fundar: " traz o motivo (`scripts/main.gd:873`). Os motivos possíveis são "só o colono funda cidade" (`scripts/sim/jogo.gd:387`), "terreno não permite cidade" (`:390`) e "já existe cidade aqui" (`:392`). Se B não fizer nada, não há unidade selecionada: o comando sai calado nesse caso (`scripts/main.gd:866-870`).

### Passo 6 (2:30 a 3:30): abrir o painel da cidade

- **Olhar:** o painel que abre na faixa direita da tela, com o nome da cidade, "População 1   ·   +2 produção por turno" e, no lugar da fila, "Nada em produção. Escolha uma unidade ou um edifício." (`scripts/hud.gd:626-630`, `scripts/hud.gd:367`). Abaixo, a lista "PRODUÇÃO DISPONÍVEL" (`scripts/hud.gd:1065`), agora em dois blocos com cabeçalho: "UNIDADES" primeiro, "EDIFÍCIOS" depois (`scripts/hud.gd:3610-3684`).
- **Fazer:** clique com o botão esquerdo no tile da cidade (`scripts/main.gd:776-783`) ou aperte C com o cursor sobre ela (`scripts/main.gd:628-640`).
- **Deve acontecer:** o painel abre e a lista começa pelo bloco "UNIDADES", na ordem de custo: Batedor e Guerreiro, 15 de produção cada (`scripts/sim/jogo.gd:226-230`, `data/sim/unidades.json:2`). Os edifícios vêm depois do último soldado, no bloco "EDIFÍCIOS" (`scripts/hud.gd:3641-3656`). Com o painel aberto, a pilha de avisos da direita desaparece (`scripts/hud.gd:621-622`).
- **Se não acontecer:** clicar de novo no mesmo tile fecha o painel, porque o segundo toque alterna (`scripts/main.gd:792-802`). Se C não fizer nada, o cursor não está sobre uma cidade e não há unidade selecionada sobre uma (`scripts/main.gd:634-636`).

### Passo 7 (3:30 a 4:30): enfileirar o primeiro Guerreiro

- **Olhar:** o bloco "EM PRODUÇÃO" no painel (`scripts/hud.gd:333-347`) e a linha do Guerreiro na lista.
- **Fazer:** clique na linha "Guerreiro", que mostra o custo (`scripts/hud.gd:736-784`, emissão em `scripts/hud.gd:783`, comando em `scripts/main.gd:657-665`).
- **Deve acontecer:** "EM PRODUÇÃO" passa a mostrar "Guerreiro" e a estimativa de turnos (`scripts/sim/jogo.gd:248`, `scripts/hud.gd:814-819`), a barra de progresso fica em "0 / 15" (`scripts/hud.gd:710-712`) e aparece a dica "Trocar a fila perde o acumulado" (`scripts/hud.gd:362`).
- **Se não acontecer:** se a linha estiver apagada, o item está bloqueado ou a cidade é do rival (`scripts/hud.gd:743`). O motivo do bloqueio aparece em vermelho embaixo do nome (`scripts/hud.gd:763-765`). Aviso de recusa: "Produção recusada: " (`scripts/main.gd:663`).

### Passo 8 (4:30 a 5:00): encerrar o turno

- **Olhar:** o "Turno 1" no topo, que vira "Turno 2", e a pilha de avisos na direita.
- **Fazer:** aperte N (`scripts/main.gd:733-734`) ou clique no botão "Próximo turno  N" (`scripts/hud.gd:259-267`).
- **Deve acontecer:** o turno avança, o ouro sobe, a produção entra na cidade e um aviso do rival aparece, no formato "O rival agiu: fundar 1, produzir 1, mover 2." (`scripts/sim/jogo.gd:733-736`). O rival age dentro do mesmo comando (`scripts/sim/jogo.gd:805`).
- **Se não acontecer:** N não faz nada se a cena estiver animando um movimento ou se a partida tiver acabado (`scripts/main.gd:880-882`). Espere a animação terminar e tente de novo.

### Passo 9 (5:00 a 7:00): ver a cidade crescer

- **Olhar:** o "População 1" do painel (`scripts/hud.gd:627`) e o aviso de crescimento.
- **Fazer:** siga apertando N, sem abrir outro painel.
- **Deve acontecer:** com população 1 a cidade soma 2 de comida por turno, e o primeiro crescimento custa 10 (`scripts/sim/jogo.gd:759-760`, `CUSTO_CRESCIMENTO_BASE` em `scripts/sim/jogo.gd:21-22`). Quando fecha, o aviso é "Roma cresceu para 2." (`scripts/sim/jogo.gd:764`) e o painel mostra "População 2" (`scripts/hud.gd:627`).
- **Se não acontecer:** sem fila a cidade cresce do mesmo jeito, mas não produz nada: a produção só entra com fila escolhida (`scripts/sim/jogo.gd:838-840`). Ver a lacuna G4.

### Passo 10 (7:00 a 8:00): entender a pesquisa automática

- **Olhar:** o cartão de pesquisa no canto superior esquerdo, com o nome da tecnologia e a barra de progresso (`scripts/hud.gd:147-169`, preenchimento em `scripts/hud.gd:426-433`).
- **Fazer:** nada. Não existe botão de pesquisa.
- **Deve acontecer:** na primeira partida o jogo já escolheu Agricultura, a tecnologia mais barata, com custo 22 de ciência (`scripts/sim/jogo.gd:78`, `data/sim/tecnologias.json:2`), e troca sozinho quando conclui (`scripts/sim/jogo.gd:774-778`, `scripts/sim/jogo.gd:792-795`). O aviso "Jogador concluiu a pesquisa de Agricultura." aparece em algum turno antes do minuto 10 (`scripts/sim/jogo.gd:792`).
- **Se não acontecer:** com 0 cidade e 2 de ciência por turno a primeira tecnologia fecha em 11 turnos (`scripts/sim/jogo.gd:156`, `scripts/sim/jogo.gd:162`). Se a barra ficar parada, o cartão diz "Escolha uma tecnologia" (`scripts/hud.gd:422`) e não há como obedecer: ver a lacuna G8.

### Passo 11 (8:00 a 9:00): mover o guerreiro

- **Olhar:** o cartão da unidade mostrando "2 de 2 movimentos" (`scripts/hud.gd:530`).
- **Fazer:** clique no guerreiro (`scripts/main.gd:784-786`) e clique com o botão direito numa casa vizinha livre.
- **Deve acontecer:** o guerreiro anda até a casa, o contador de movimentos cai, e a casa de planície ou campo custa 1, enquanto floresta e colina custam 2 (`scripts/sim/mapa.gd:116-122`). O caminho é calculado por busca em largura com custo (`scripts/sim/jogo.gd:353-377`), então um guerreiro com 2 movimentos alcança duas casas baratas ou uma cara.
- **Se não acontecer:** se o clique não mover, veja a mensagem no cartão: "Esta unidade não chega lá neste turno." (`scripts/main.gd:847`) ou o motivo cru da simulação, como "sem caminho no alcance" (`scripts/sim/jogo.gd:344`). Nada na tela ensina que o botão direito move: ver a lacuna G1.

### Passo 12 (9:00 a 10:00): mover de novo e ler o custo do terreno

- **Olhar:** o guerreiro na casa nova e os movimentos restantes no cartão.
- **Fazer:** clique com o botão direito numa segunda casa ao alcance (`scripts/main.gd:729-730`).
- **Deve acontecer:** o movimento acontece sem animação longa, com um deslocamento curto (`scripts/main.gd:856-859`), e o custo gasto é descontado do total (`scripts/sim/jogo.gd:345-349`). Os movimentos voltam ao máximo no começo do turno seguinte (`scripts/sim/jogo.gd:801-803`).
- **Se não acontecer:** o aviso "Movimento recusado: " traz o motivo (`scripts/main.gd:851`). Os motivos possíveis incluem "casa ocupada" (`scripts/sim/jogo.gd:335`), "unidade sem movimentos" (`:341`) e "sem caminho no alcance" (`:344`). Botão direito sem unidade selecionada não responde nada (`scripts/main.gd:822-823`).

### Passo 13 (10:00 a 11:00): encontrar o rival no mapa

- **Olhar:** as peças vermelhas. O rival começa na região oposta, a 88 por cento da largura e 72 por cento da altura (`scripts/sim/jogo.gd:88`), com um colono e um guerreiro iguais aos do jogador (`scripts/sim/jogo.gd:69-77`).
- **Fazer:** ande com a câmera até encontrar as peças vermelhas ou espere a contagem do topo crescer.
- **Deve acontecer:** a barra do topo passa a contar cidade e unidades do rival assim que a IA funda e produz (`scripts/hud.gd:460-464`, `scripts/sim/jogo.gd:712-741`). A IA tenta fundar já no primeiro turno em que o colono dela está sem vizinho e a 2 hexágonos de qualquer outra cidade (`scripts/sim/ia_rival.gd:224-247`, `scripts/sim/ia_rival.gd:261-268`). O anel da cidade rival é vermelho, a mesma cor do dono no mapa (`scripts/main.gd:270-273`, `scripts/main.gd:12`).
- **Se não acontecer:** se o rival não aparecer depois de 10 turnos, anote na seção 3. A IA funda até 4 cidades e marcha na direção do jogador (`scripts/sim/ia_rival.gd:12-18`, `scripts/sim/ia_rival.gd:33`).

### Passo 14 (11:00 a 12:00): ler a prévia de ataque

- **Olhar:** a prévia que aparece ao passar o cursor sobre uma unidade inimiga com o guerreiro selecionado (`scripts/hud.gd:224-256`).
- **Fazer:** clique no guerreiro (`scripts/main.gd:784-786`) e encoste o cursor na unidade rival, a um hexágono de distância.
- **Deve acontecer:** a casa do alvo ganha a marca vermelha (`scripts/main.gd:163-167`, `scripts/main.gd:480-488`), o cartão de prévia mostra "Alvo perde X de vida", "Sua unidade perde X de vida" ou "Sua unidade não é atingida", e o rótulo "MATA" quando o golpe derruba o alvo (`scripts/main.gd:459-477`, `scripts/hud.gd:569-598`, `scripts/hud.gd:235`). O número vem da mesma função que aplica o ataque (`scripts/sim/jogo.gd:518-528`, `scripts/sim/combate.gd:34-54`).
- **Se não acontecer:** se a prévia mostrar só um motivo, ele é um destes: "sem movimento", "unidade civil nao ataca", "alvo fora de alcance" (`scripts/sim/jogo.gd:505-514`), exibido apagado no lugar dos números (`scripts/hud.gd:582-588`).

### Passo 15 (12:00 a 13:00): atacar

- **Olhar:** a animação do golpe e a barra de vida do alvo (`scripts/main.gd:519-529`).
- **Fazer:** clique com o botão esquerdo na casa do alvo marcada (`scripts/main.gd:770-774`).
- **Deve acontecer:** o dano é aplicado, o atacante gasta 1 movimento (`scripts/sim/jogo.gd:561`) e a retaliação acontece só com alcance 1 e contra unidade, não contra cidade (`scripts/sim/combate.gd:45-46`). O dano fica entre 5 e 100 (`scripts/sim/combate.gd:8-15`). Quando o golpe mata, a pilha recebe "Guerreiro destruiu um Guerreiro." (`scripts/sim/jogo.gd:568`); quando quem morre é o atacante, recebe "Jogador perdeu um Guerreiro em combate." (`scripts/sim/jogo.gd:574`).
- **Se não acontecer:** se o clique não atacar, veja se o alvo está fora de alcance ou se o atacante está sem movimento (`scripts/sim/jogo.gd:505-512`). O cartão de prévia some quando o ataque é recusado (`scripts/hud.gd:569-598`).

### Passo 16 (13:00 a 14:00): ver a cidade se defender

- **Olhar:** a cidade rival com vida própria e defesa maior que a de uma unidade.
- **Fazer:** aproxime o guerreiro de uma cidade rival e ataque (`scripts/main.gd:770-774`).
- **Deve acontecer:** atacar cidade não sofre retaliação (`scripts/sim/combate.gd:45-46`), a defesa é 6 mais 1 por população (`scripts/sim/combate.gd:22-23`) e a cidade responde no turno dela com dano de 10 mais 2 por população (`scripts/sim/combate.gd:30-31`, `scripts/sim/jogo.gd:799`, `scripts/sim/jogo.gd:816-833`). A vida da cidade é 200 mais 50 por população, com teto de 400 (`scripts/sim/combate.gd:26-27`, `scripts/sim/jogo.gd:399`).
- **Desde 10/12/2026:** a cidade só responde quando tem Muralha construída ou uma unidade militar estacionada na casa dela. Sem nenhuma das duas ela não ataca, e a placa de nome mostra o `DEF` em âmbar para dizer isso antes de o jogador atacar (`cidade_se_defende` em `scripts/sim/jogo.gd`, `scripts/placa_cidade.gd`).
- **Se não acontecer:** a cidade defende quem está encostado nela (`scripts/sim/jogo.gd:816-833`), mas só avisa quando derruba a unidade, com "Roma derrubou um Guerreiro." (`scripts/sim/jogo.gd:831`). Dano que não mata é silencioso: só a barra de vida cai. A cidade só é tomada por quem está encostado nela, com alcance 1 (`scripts/sim/jogo.gd:553-556`).

### Passo 17 (14:00 a 14:30): receber a unidade produzida

- **Olhar:** a cidade e a casa vizinha livre, onde a unidade nasce.
- **Fazer:** aperte N até a produção fechar.
- **Deve acontecer:** o aviso "Unidade pronta em Roma." (`scripts/sim/jogo.gd:869`), a fila volta a ficar vazia (`scripts/sim/jogo.gd:876-878`) e a unidade aparece numa casa vizinha livre (`scripts/sim/jogo.gd:865-868`), com movimento vindo do catálogo (`scripts/sim/jogo.gd:866-867`).
- **Se não acontecer:** se não houver casa livre, a cidade trava e avisa "Sem espaço para a unidade de Roma." uma vez só (`scripts/sim/jogo.gd:856-864`). O edifício, quando escolhido, não avisa espaço: só entra na lista da cidade (`scripts/sim/jogo.gd:871-874`).

### Passo 18 (14:30 a 15:00): o que a tela ainda não conta

- **Olhar:** a barra do topo e o mapa, sem painel aberto.
- **Fazer:** nada. Este passo é de leitura do que falta.
- **Deve acontecer:** nada novo na tela. O jogo não diz que a vitória é eliminar o rival (`scripts/sim/jogo.gd:633-634`), não diz que existe limite de 300 turnos (`scripts/sim/jogo.gd:24`, `:637-638`) e não diz que R recomeça a partida sem confirmação (`scripts/main.gd:739-740`). Essas três informações só aparecem depois que a partida termina, no painel final (`scripts/hud.gd:650-676`), quando o teclado já está desligado (`scripts/main.gd:718-721`).
- **Se não acontecer:** se nada do que este roteiro previu aconteceu até aqui, anote na seção 3. A partida continua jogável: o rival age a cada turno e a IA funda até 4 cidades (`scripts/sim/ia_rival.gd:12-18`).

### Depois dos 15 minutos

Duas funções existem e nenhum texto da tela as apresenta: F5 salva a partida e F9 carrega (`scripts/main.gd:741-744`, gravação em `scripts/main.gd:940-946`, leitura em `scripts/main.gd:949-981`). A barra de dicas não cita nenhuma das duas (`scripts/hud.gd:142`) e o único aviso que ensina a tecla F9 só aparece depois de o jogador já ter apertado F5 (`scripts/main.gd:944`). Ver a lacuna G22.

## 2. Onde a tela não ensina

Vinte e um momentos em que o jogador fica sem instrução, cada um com o arquivo e a linha do texto que falta ou que confunde. A ordem é a da partida.

### G1. A barra de dicas esquece metade dos controles

`scripts/hud.gd:142` diz "Botão direito move   ·   B funda cidade   ·   clique na cidade   ·   N turno".

Falta o clique esquerdo, que seleciona unidade e também ataca (`scripts/main.gd:727-728`, `scripts/main.gd:770-774`), a roda do mouse, que dá zoom (`scripts/main.gd:723-726`), a tecla C (`scripts/main.gd:737-738`), o Esc (`scripts/main.gd:745-750`), a tecla R (`scripts/main.gd:739-740`) e as teclas F5 e F9 (`scripts/main.gd:741-744`). O trecho "N turno" também não tem verbo: "N turno" pode ser lido como tecla N ou como número do turno.

### G2. Comando sem alvo não responde nada

`scripts/main.gd:866-870`: B sem unidade selecionada retorna calado. `scripts/main.gd:822-823`: botão direito sem unidade selecionada retorna calado.

O jogador aperta a tecla que a barra de dicas manda e não vê reação nenhuma, nem no mapa nem na pilha de avisos.

### G3. O primeiro aviso é uma constatação, não uma instrução

`scripts/sim/jogo.gd:79`: "Você começa com um colono e um guerreiro."

Ela é a única mensagem do começo (`scripts/main.gd:569-570`) e não diz o que fazer agora. O passo mais importante da partida, fundar a cidade, não é pedido em texto nenhum.

### G4. Depois de fundar, a tela some com a seleção e não sugere o próximo passo

`scripts/sim/jogo.gd:403` diz "A cidade de Roma foi fundada." e `scripts/main.gd:877` limpa a seleção logo em seguida.

O aviso informa o fato e para. Nada diz que a cidade precisa de fila, e a primeira conta a pagar por isso é silenciosa: cidade sem fila não produz nada (`scripts/sim/jogo.gd:838-840`).

### G5. "clique na cidade" não diz o que acontece

`scripts/hud.gd:142` manda clicar na cidade, mas não diz que o clique abre o painel (`scripts/main.gd:776-783`) nem que é nesse painel que a produção se escolhe (`scripts/hud.gd:376`).

O jogador clica, vê um painel com uma lista de itens e nenhuma frase dizendo por onde começar (`scripts/sim/jogo.gd:209-231`).

### G6. Com o painel aberto, os avisos do turno desaparecem

`scripts/hud.gd:621-622`: com o painel da cidade aberto, a pilha de avisos fica invisível, e só volta quando o painel fecha (`scripts/hud.gd:640-641`).

Quem aperta N para ver a produção andar com o painel aberto perde as notícias do turno, inclusive o aviso de agressão do rival (`scripts/sim/jogo.gd:736`). Não há nenhum texto avisando que a informação foi escondida.

### G7. O botão "Fundar cidade" fica apagado sem explicar o motivo

`scripts/hud.gd:212` cria o botão "Fundar cidade  B" e `scripts/hud.gd:448` o desabilita sempre que a unidade selecionada não é colono.

Não existe tooltip em nenhum lugar do projeto: busca por "tooltip" em `scripts/` não devolve resultado, e o contrato de tom de voz exige tooltip no botão desabilitado (`docs/estudio/06-tom-de-voz.md:59`, formato em `:62-64`). O jogador vê o botão morto ao selecionar o guerreiro e não tem como saber que o colono foi consumido para sempre (`scripts/sim/jogo.gd:402`).

### G8. A tela manda escolher uma tecnologia que não existe

`scripts/hud.gd:422`: "Escolha uma tecnologia".

Não há tela, botão nem tecla de escolha: o comando "pesquisar" só é emitido pela IA (`scripts/sim/ia_rival.gd:439`) e a simulação escolhe sozinha a tecnologia mais barata (`scripts/sim/jogo.gd:774-778`). Na prática a frase quase nunca aparece, porque a pesquisa sempre tem uma tecnologia em andamento, mas quando aparece manda o jogador fazer o impossível.

### G9. "MATA" na prévia não está traduzido

`scripts/hud.gd:235` rotula a última linha da prévia de ataque como "MATA".

O cartão não explica que o rótulo marca a morte confirmada do alvo (`scripts/hud.gd:578`, `scripts/sim/jogo.gd:552`), e "MATA" não é palavra da tabela de vocabulário de `docs/estudio/06-tom-de-voz.md:20-30`.

### G10. "Ja construido" sem acento e sem dizer onde

`scripts/sim/jogo.gd:221` grava o motivo do bloqueio como "Ja construido", e o painel mostra esse texto cru embaixo do nome do edifício (`scripts/hud.gd:763-765`).

Além do acento faltando, a frase não diz que o bloqueio vale só para aquela cidade (`scripts/sim/jogo.gd:198-206`), então o jogador pode concluir que o edifício nunca mais pode ser construído em lugar nenhum.

### G11. A condição de vitória só aparece no fim

`scripts/hud.gd:460-464` mostra "Rival   ·   1 cidade   ·   2 unidades", mas nenhum texto na tela diz que a vitória é eliminar o rival (`scripts/sim/jogo.gd:633-634`) nem que existe limite de 300 turnos (`scripts/sim/jogo.gd:24`, `:637-638`).

O jogador descobre a regra quando ela já o derrotou, no painel final (`scripts/hud.gd:650-676`).

### G12. Ouro e Cultura sobem sem uso nem explicação

`scripts/hud.gd:413-415` mostra "Ouro  20   (+2)" e "Cultura  1   (+1)".

No código, ouro e cultura só acumulam: não há compra, manutenção nem gasto em lugar nenhum (`scripts/sim/jogo.gd:751-753`). A tabela de vocabulário promete outra coisa: Ouro é "dinheiro do império, gasto em manutenção e compra" (`docs/estudio/06-tom-de-voz.md:23`) e Cultura "destrava políticas" (`:25`). O jogador vê dois números subindo e nenhum uso.

### G13. C no lugar errado não responde e não explica

`scripts/main.gd:628-640`: C só funciona com o cursor sobre uma cidade (`scripts/main.gd:613-625`) ou com uma unidade selecionada sobre uma. Fora disso, retorna calado (`scripts/main.gd:634-636`).

O painel da cidade ensina que "C também fecha" (`scripts/hud.gd:394`), mas nada ensina o C de abrir.

### G14. Cidade rival abre um painel que não deixa fazer nada

`scripts/hud.gd:629` acrescenta "Rival, só leitura" ao lado da população, e todas as linhas da lista ficam apagadas (`scripts/hud.gd:743`).

O texto diz que é leitura, não diz como tomar a cidade: é preciso estar encostado nela com alcance 1 (`scripts/sim/jogo.gd:553-556`) e derrubar a vida até o fim, o que a cidade não anuncia em lugar nenhum.

### G15. Unidade rival pode ser selecionada como se fosse do jogador

`scripts/main.gd:784-786` seleciona qualquer unidade do tile, inclusive a do rival (`scripts/main.gd:776-777`), e o cartão que aparece é o mesmo do jogador, com vida, força e movimentos (`scripts/hud.gd:439-447`).

A única diferença é a cor da cápsula (`scripts/main.gd:243-249`). Quem tenta mover descobre o bloqueio por uma mensagem crua: "Movimento recusado: unidade de outro jogador" (`scripts/main.gd:851`, `scripts/sim/jogo.gd:327`).

### G16. R recomeça a partida sem confirmação e sem aviso

`scripts/main.gd:739-740` liga R a `_regenerate` (`scripts/main.gd:896-898`), que recria o mapa com a mesma semente e reinicia a partida.

A barra de dicas não cita a tecla (`scripts/hud.gd:142`), o botão equivalente só existe dentro do painel final (`scripts/hud.gd:299`) e não há pergunta de confirmação: um R apertado por engano apaga o progresso.

### G17. Depois do fim, o teclado para de responder sem dizer

`scripts/main.gd:718-721`: com `partida_encerrada` verdadeiro, todo o teclado e o mouse do mapa são ignorados.

O painel final oferece "Nova partida" (`scripts/hud.gd:299`) e recebe o foco (`scripts/hud.gd:675-676`), mas nenhum texto diz que as teclas pararam de funcionar. Quem quer apenas fechar o painel e olhar o mapa não consegue.

### G18. O aviso do rival usa nome interno de comando

`scripts/sim/jogo.gd:733-736` monta "O rival agiu: fundar 1, produzir 1, mover 2." com os nomes internos dos comandos (`scripts/sim/jogo.gd:289-306`), e `scripts/sim/jogo.gd:739` acrescenta "1 ordem(ns) recusada(s)."

O jogador recebe um relatório técnico sem tradução, e a palavra "recusada" sugere erro do jogador, não da IA. A tabela de palavras proibidas pede o efeito medido em vez do jargão (`docs/estudio/06-tom-de-voz.md:42-47`).

### G19. Cidade ociosa não tem marca no mapa

`scripts/hud.gd:416` conta "Cidades  1", mas o mapa não diferencia cidade com fila de cidade sem fila: a cidade é a mesma caixa com anel (`scripts/main.gd:260-304`), e a fila só aparece dentro do painel (`scripts/sim/jogo.gd:869`, `scripts/sim/jogo.gd:876-878`).

Quem fecha o painel e segue jogando não tem como ver, sem clicar cidade por cidade, qual delas parou de produzir.

Resolvido em 05/12/2026. A cidade do jogador com a fila vazia ganha uma marca âmbar acima do telhado mais alto (`scripts/main.gd:1137-1166`, `scripts/main.gd:1235-1253`), feita da mesma malha e do mesmo âmbar dos avisos (`COR_ESPERA`), então a marca do mapa e o cartão de aviso falam a mesma língua. A altura e o centro saem das caixas medidas das malhas da cidade (`scripts/main.gd:1183-1213`): a marca fica em cima do prédio mais alto e sobe quando a cidade cresce, em vez de ficar numa constante que só serve para a cidade inicial e num centro de praça que a jogava para o lado do telhado.

A marca mora na cena, fora do nó da cidade, e herda a visão da peça: cidade fora de visão esconde a marca junto, e a peça da cidade continua sendo praça e prédios, sem ganhar um terceiro filho. Cidade do rival sem fila não recebe marca, porque a fila do rival não é conta do jogador.

A prova de cena mede o lado em pixels pelo `unproject_position` da câmera real e reprova abaixo de 4 px, que é o tamanho em que a marca deixa de ler: a marca geométrica mede 7,5 px de lado em 1600x900, e no PNG do exe, contando pixel, o preenchimento âmbar ocupa 6 por 5 px e a borda escura fecha a peça em 11 por 9 px. Duas provas vizinhas escolhem produção e conferem que a marca some no mesmo quadro, e que a cidade do rival sem fila nunca ganha marca.

### G20. Força e movimentos aparecem com consequência

O cartão da unidade mostrava "Força  8" e "2 de 2 movimentos" sem dizer o que a força muda no dano e sem avisar quando o movimento acabava.

A conta real usa a diferença de força entre atacante e defensor, a vida do atacante e um teto de 100 de dano (`scripts/sim/combate.gd:6-15`), e cada ataque custa 1 movimento (`scripts/sim/jogo.gd:561`).

O movimento caiu primeiro, em 05/12/2026: com unidade do jogador ainda com movimento o botão do turno arma e escreve `Virar mesmo?  2` em vez de virar calado, com o aviso "2 unidades suas ainda têm movimento: clique de novo para virar." (`scripts/main.gd:3207-3227`).

O dano caiu em 05/12/2026, na mesma entrega da lista de salvamentos. A linha de detalhe do cartão passou a escrever "Força  8   ·   dano 50   ·   2 de 2 movimentos" (`scripts/hud.gd:2308-2325`): o número sai de `dano_de_referencia` (`scripts/sim/jogo.gd:427-436`), que faz a mesma conta do combate contra um alvo de força igual, então a vida baixa aparece no ataque antes de o jogador escolher o alvo. Guerreiro com a vida cheia marca 50; com 40 de vida, 35. O par de coordenadas que fechava a linha saiu para a dica do cartão, porque com o dano escrito ele empurrava o texto para fora dos 348 pixels. Duas provas de cena cobram o número escrito e a queda por vida baixa (`scripts/main.gd:7769-7783`).

### G21. O cabeçalho do grupo era a menor letra do painel, e a lombada existia em três cartões de nove

Três defeitos medidos no mesmo punhado de pixels, todos de hierarquia: o que o jogador precisa ler primeiro era o que estava menor.

O primeiro veio do dono, sobre a lista de produção da cidade: os títulos "UNIDADES" e "EDIFÍCIOS" não liam como título de bloco, liam como legenda do item seguinte. Estavam em 13 px de tinta fraca, e o nome do item logo abaixo em 15 px de tinta cheia: o cabeçalho era a menor letra do painel. Resolvido em 05/12/2026 com a medida `TEXTO_CORPO` da escala (17 px), tinta cheia, peso 600, 1 px de espaço entre letras e fio de 1 px fechando o bloco (`scripts/hud.gd:4527-4560`). As margens caíram de 12/3 para 7/2 para o par de cabeçalhos não comer um item da lista, e o ganho é medido no build: a tinta do cabeçalho mede 13 px de altura contra 11 px do nome do item em `capturas/cidade-grupos.png`, contra 9 px contra 11 px antes. A mesma medida foi para o cabeçalho de coluna de Configurações (`scripts/ui/configuracoes.gd:148-157`), que é o mesmo cromo: o jogador não pode aprender duas gramáticas para a mesma função.

O segundo é o cartão do tutorial e da vitória: era a única superfície solta sobre o mapa sem sombra dura, então flutuava ao lado de três cartões que pousam. A sombra entrou em `scripts/hud.gd:1491-1500` e agora mede 3 px de 29,32,36 sob o papel, igual à pesquisa e à unidade. O painel da cidade recebeu a mesma sombra (`scripts/hud.gd:1536-1543`).

O terceiro é a lombada de 3 px, que diz de que família o cartão é antes de qualquer palavra: ela existia em três cartões e não nos outros seis, e a leitura óbvia era dar a quarta cor ao tutorial. Foi descartada com número: não há quinta cor livre na paleta, porque o azul já é ciência e o roxo já é cultura na lista de renda da casa (`scripts/hud.gd:2581`), e o tom que sobra fica a ΔE76 14,8 do azul, abaixo do piso de 20 que o projeto usa para duas cores se distinguirem (`scripts/fronteira3d.gd:39`). A regra escrita passou a ter três famílias e não quatro (`docs/estudio/02-arte.md:362`, `docs/estudio/08-componentes.md:94`), e o cartão que não pede decisão se identifica por sombra e texto, não por cor: o tutorial não tem botão nenhum e troca de cor conforme o modo, então lombada fixa mentiria em um dos dois.

A prova que fecha os três é estrutural e olha a árvore inteira do HUD, não uma tela: `tools/teste_painel_cidade.gd:331-401` percorre todos os painéis, conta as lombadas, exige que as três cores sejam exatamente âmbar, verde e vermelho, que todo cartão com lombada tenha sombra dura de 1 px deslocada 3 px, e que o cartão do tutorial e o painel da cidade não tenham lombada. Tirar o `true` da sombra do painel da cidade reprova duas provas, e foi assim que a prova foi conferida.

O quarto item apareceu junto e é a raiz dos outros: o HUD escrevia tamanho de fonte solto em quarenta lugares, com degraus que não existem na escala (12, 14, 15, 16 e 22 px). Cada um desses números é um texto que parece de outra tela, porque a diferença entre ele e o degrau vizinho é menor que a diferença entre dois degraus de verdade. A varredura de 05/12/2026 trocou todos por `T.TEXTO_1` a `T.TEXTO_5` (`scripts/hud.gd`, 40 linhas trocadas): 12 e 13 viram 13, 14 e 15 viram 14, 16 e 17 viram 17, 22 vira 23. Onde o texto cresceu 1 px a folga foi medida no build: a dica "Trocar a fila perde o acumulado" termina em x=1555 com a borda interna do painel em 1560, e a lista da cidade segue sem corte, com o nome do item em 11 px de tinta contra 13 px do cabeçalho. A regra escrita passou a nomear os seis degraus (`docs/estudio/02-arte.md:361`), e nenhum arquivo de `scripts/` guarda tamanho de fonte fora deles.

### G22. Salvar e carregar aparecem na dica, no menu e na lista de salvamentos

F5 grava e F9 abre a lista de salvamentos (`scripts/main.gd:3069-3074`). O Esc e o F10 abrem o menu da partida, que tem "Salvar" e "Carregar jogo salvo" na coluna dos outros botões (`scripts/hud.gd:3652-3653`); sem arquivo salvo o botão de carregar fica desligado e a dica dele diz "sem partida salva" (`scripts/hud.gd:3835-3838`), o que a prova de cena confere contra a existência do arquivo (`scripts/main.gd:4818-4819`). A legenda de teclas do F1 escreve as duas teclas junto com as outras (`scripts/hud.gd:2023`), e o aviso do salvamento diz o que F9 faz (`scripts/main.gd:3509`). Os arquivos ficam em `user://partida.json` (`scripts/main.gd:70`).

Carregar deixou de ser um toque que apaga a partida em andamento: F9 abre a lista, o arquivo é escolhido na linha, e com a partida viva a linha de baixo do título avisa que abrir um arquivo troca a partida de agora pela do arquivo (`scripts/ui/salvamentos.gd:50`, decidido por `_partida_em_andamento()` em `scripts/main.gd:1785-1789` e passado em `scripts/main.gd:1813`). Fora da partida a mesma linha só explica onde ficam os arquivos, e o aviso sai em âmbar em vez de cinza. Quatro provas de cena cobram a abertura da lista por cima da partida, os dois textos e a volta ao menu (`scripts/main.gd:4837-4856`).

A coluna da civilização passou a escrever o nome do povo e não o id do arquivo: o retrato guarda `estados_unidos`, e a lista recebia esse texto com o sublinhado à mostra. O catálogo é da simulação, então ela empresta o dicionário id para nome em `_nomes_dos_povos()` (`scripts/main.gd:1779-1790`), a lista consulta em `_texto_da_civilizacao` (`scripts/ui/salvamentos.gd:247-257`) e um id fora do catálogo cai nele mesmo, para um save antigo continuar legível. Duas provas cobram os dois casos.

### G23. No turno 1 o minimapa mostra só o bairro do colono

O minimapa do canto direito inferior desenha a névoa como casa não explorada, e no primeiro turno
quase todo o mapa está na névoa. O tom estava errado e foi corrigido em 10/12/2026: a casa nunca
vista usava o quase preto da view 3D e a caixa saía com média de luminância 8, um retângulo preto; com
ardósia de 0,145/0,16/0,185 a mesma captura mede 48 e o recorte do mapa aparece, sem entregar
terreno. O que sobra é de desenho, não de tom: só a área explorada tem cor, então no turno 1 o
minimapa mostra um punhado de casas em volta do colono e o resto em ardósia, como no Civ V.

## 3. Dez verificações manuais

Cada linha é um teste de 1 minuto a 3 minutos, para rodar com a cena aberta. A coluna "Obtido" fica "a conferir" porque a cena principal não foi executada nesta task: nenhum resultado foi inventado.

| Passo | Resultado esperado | Obtido |
|---|---|---|
| 1. Abrir a cena e ficar 5 segundos sem tocar em nada | A câmera já está centrada no colono, o colono está selecionado, o cartão mostra "Vida  100 / 100" e "2 de 2 movimentos" e a pilha da direita tem o aviso "Você começa com um colono e um guerreiro." (`scripts/main.gd:324-328`, `scripts/hud.gd:526-534`, `scripts/sim/jogo.gd:79`) | a conferir |
| 2. Com o colono selecionado, apertar B | A cidade nasce no tile, o aviso "A cidade de Roma foi fundada." aparece, "Cidades  1" no topo e a seleção some. Apertar B de novo, sem selecionar nada, não mostra reação nenhuma (`scripts/sim/jogo.gd:402-403`, `scripts/hud.gd:416`, `scripts/main.gd:866-870`) | a conferir |
| 3. Clicar com o botão esquerdo no tile da cidade | O painel da direita abre com o nome da cidade, "População 1", "Nada em produção" e a lista de produção. A pilha de avisos some enquanto o painel está aberto (`scripts/hud.gd:626-630`, `scripts/hud.gd:367`, `scripts/hud.gd:621-622`) | a conferir |
| 4. Clicar na linha "Guerreiro" da lista | A linha responde ao clique, "EM PRODUÇÃO" mostra Guerreiro e a estimativa de turnos, a barra fica em "0 / 15" e aparece a dica de troca de fila (`scripts/hud.gd:736-784`, `scripts/sim/jogo.gd:248`, `scripts/hud.gd:710-712`) | a conferir |
| 5. Com o painel aberto, apertar N três vezes | O turno sobe, o painel continua aberto e nenhum aviso do turno aparece. Fechar o painel com Esc e conferir se os avisos perdidos voltam ou se ficaram só no histórico da simulação (`scripts/hud.gd:621-622`, `scripts/hud.gd:640-641`, `scripts/sim/jogo.gd:736`) | a conferir |
| 6. Levar o cursor para o meio do mapa, sem cidade e sem unidade selecionada, e apertar C | Nada acontece: nenhum painel abre, nenhum aviso aparece (`scripts/main.gd:628-640`, `scripts/main.gd:634-636`) | a conferir |
| 7. Selecionar o guerreiro e encostar o cursor numa unidade rival a 1 hexágono | A casa do alvo fica marcada, a prévia mostra os dois danos e o rótulo "MATA" quando o golpe derruba o alvo (`scripts/main.gd:459-477`, `scripts/main.gd:480-488`, `scripts/hud.gd:224-256`) | a conferir |
| 8. Selecionar o guerreiro e encostar o cursor numa unidade rival a 3 hexágonos | A prévia não mostra números: mostra o motivo apagado "alvo fora de alcance" e nenhuma marca de alvo (`scripts/sim/jogo.gd:511`, `scripts/hud.gd:582-588`, `scripts/main.gd:480-488`) | a conferir |
| 9. Ficar parado apertando N 30 vezes seguidas, sem produzir nada | O rival funda cidade e manda unidades na direção do jogador, e a partida termina em derrota por eliminação ou por limite de turnos. Medir em que turno o primeiro rival aparece perto do colono inicial (`scripts/sim/ia_rival.gd:12-18`, `scripts/sim/jogo.gd:632-639`) | a conferir |
| 10. Redimensionar a janela para 1280 por 720 e para 1920 por 1080 | A barra do topo e o painel da cidade continuam encostados nas bordas; as posições do HUD são fixas em pixels para 1600 por 900 (`scripts/hud.gd:22-23`, `scripts/hud.gd:306-311`) e o projeto não define modo de esticamento (`project.godot:15-18`) | a conferir |

Ficou fora das dez, como conferência extra sugerida: apertar F5, ver o aviso "Partida salva no turno %d. F9 carrega.", apertar N algumas vezes e apertar F9, para confirmar que a partida volta ao turno salvo sem pergunta de confirmação (`scripts/main.gd:940-981`).

### O que só a execução responde

- O turno em que o rival derruba um jogador parado. A estimativa do lead, por volta do turno 29, não tem fonte no código nem nos documentos: a IA funda até 4 cidades e marcha na direção do jogador (`scripts/sim/ia_rival.gd:12-18`, `scripts/sim/ia_rival.gd:33`), e o jogador perde quando fica sem cidade e sem unidade (`scripts/sim/jogo.gd:635-636`). A verificação 9 foi escrita para medir isso.
- Sobreposição de HUD em 1600 por 900: a barra de dicas termina por volta de 1164 pixels e o rótulo do rival começa em 1290 (`scripts/hud.gd:142-144`, `scripts/hud.gd:135-140`), o que sugere folga, mas só a captura confirma.
- Se o painel da cidade, aberto na faixa direita (`scripts/hud.gd:31-33`), cobre a pilha de avisos ou apenas a esconde: o código esconde de propósito (`scripts/hud.gd:621-622`), e a verificação 5 confirma o comportamento na tela.

### Divergência entre documento e código, fora do escopo desta task

`docs/estudio/07-testes.md:27` afirma que fundar cidade a menos de 3 casas é recusado. `scripts/sim/jogo.gd:380-404` não tem verificação de distância: os únicos bloqueios de fundação são unidade inexistente, dono errado, tipo diferente de colono, terreno não passável e cidade já existente no tile. Fica registrado para o lead decidir se o teste ou o código está errado.
