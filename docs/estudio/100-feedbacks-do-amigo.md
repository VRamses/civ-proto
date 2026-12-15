# 100. Os feedbacks do amigo

Em 14/12/2026 o dono trouxe uma conversa de WhatsApp em que um amigo, que jogou a build publicada, mandou três áudios de feedback depois de uma partida inteira. Às 18h30 do mesmo dia, já com as onze frentes registradas, o amigo mandou mais um pedido (WASD e setas para a câmera), e o dono respondeu "MEU DEUS SIM" e "Não me toquei disso". Em seguida o dono autorizou atacar todas as frentes: "Defina uma meta. Ataque tudo, crie subagentes e os orquestre." Cada frente só é dada por feita com prova de suíte, prova de tela antes e depois, prova de teclado e os oito portões verdes; o que o dono reservou fica fora.

Este documento é o registro. Cada item tem o que ele disse, o que o código de trabalho faz hoje, o tamanho e o que depende de decisão do dono. Onde o código já mudou depois da build que ele jogou, o texto diz.

## 1. De onde veio e o que vale como prova

- **Canal:** WhatsApp, contato Vinicius Torres, 14/12/2026, entre 12h37 e 12h50.
- **Áudios:** `WhatsApp Ptt 2026-12-14 at 12.37.39.ogg` (120 s), `12.40.05.ogg` (139 s) e `12.41.26.ogg` (78 s), 337 s no total. Transcrição automática com `faster-whisper` (modelo `small`), em `build/feedback_amigo.txt`, 122 linhas.
- **Aviso de transcrição:** é fala, não texto. Há erros de reconhecimento, e os dois maiores estão no terceiro áudio: "Hernandão Misado", que o contexto manda ler como "a Inglaterra", e "o motor dela", que é "o título dela"; não existe líder com esse nome no jogo. As citações deste documento corrigem só palavras assim, e o que importa está no sentido, não na grafia. A transcrição inteira, sem correção, está na seção 7.
- **Build:** o áudio não diz o número da versão. A build publicada é a 1.1.0, e na conversa o dono diz "vou botar o meu Frankenstein pra rodar aqui", o que indica que o amigo jogou a publicada e o dono ia rodar a de trabalho. Os dados e as regras citados aqui (líderes, edifícios, tecnologias, vitória, território) não mudaram entre a 1.1.0 e o código de hoje; a HUD e a diplomacia mudaram, e cada item avisa quando isso importa.
- **Limite:** eu li a transcrição e o código, não joguei a partida dele. Onde o áudio não diz, o texto diz "não diz" em vez de adivinhar.

## 2. O que ele elogiou

Isto também é feedback, e é o que ele quer que continue:

- "Eu achei muito massa, realmente, assim, até me surpreendeu." E: "apesar dele ser muito cru ainda, tá arrondimentado, né?", mas "tem muito, realmente, função até de qualidade de vida, assim, que tem no Civ".
- O combate: "apesar dele ser muito simples, eu achei o combate muito responsivo, muito legal"; a unidade do arqueiro "ataca duas vezes", "dá satisfação de derrotar outra unidade". Foi o elogio que ele repetiu com mais entusiasmo.
- Terrenos e elevação: "os terrenos e a elevação tá muito boa. Isso eu gostei muito, achei o estilo muito legal". A Leite olhou e disse "pô, tá bem bonito", e "curtiu também o design".
- O ritmo da partida: "eu tava total assim, comércio, não sei o que, construindo coisinha. Aí eu mandei um monte de unidade pra cima deles"; "até foi dando gosto isso"; "deu vontade de jogar".
- A árvore de tecnologias: "bem enxuta e cada coluna é uma era, sabe? Eu acho que isso lembra, sei lá, quase um Civilization 3"; "eu gosto desse design mais simples e eu achei que ficou muito intuitivo", em contraste com "aquelas jogos da Paradox", onde "existe um visual cluster tão grande" que as tecnologias saem da tela.
- Os retratos: "os designs dos líderes, eu achei muito legal também as imagens".

## 3. As doze frentes

| # | O que ele pediu | Frente | Tamanho | Depende do dono |
|---|---|---|---|---|
| 1 | Aviso claro de cidade sem produção | Cidade e produção | Médio | Formato do aviso e cor da marca |
| 2 | Felicidade e edifícios explicados | Cidade e produção | Pequeno a médio | Texto curto e onde o rendimento aparece |
| 3 | A conta da produção por casa | Cidade e produção | Grande se virar mecânica nova; pequeno se for só explicação | Manter a escolha automática ou abrir para o jogador |
| 4 | "Sem ordem" só para quem não tem ordem | Unidades e combate | Pequeno | A palavra e o caso da rota quebrada |
| 5 | De quem é cada unidade no mapa | Unidades e combate | Médio (arte) | Qual código visual vale para todas as peças |
| 6 | Alcance de ataque visível na unidade | Unidades e combate | Médio | O que mostrar na seleção |
| 7 | A nave espacial não sai na Clássica | Vitória | Pequeno no código; grande na prova | Portão de era e/ou custo |
| 8 | Avisar que o rival está perto de vencer | Vitória | Médio | O que conta como "perto" |
| 9 | Guerra o tempo todo e scout rush | Partida e diplomacia | Médio a grande (IA) | Conduta da IA e dificuldade padrão |
| 10 | Linhas da árvore que se sobrepõem | Tecnologias | Pequeno a médio | Destaque da cadeia inteira ou só da aresta |
| 11 | Nome do líder no lugar do nome do povo | Líderes | Pequeno no código; mexe em tela e provas | Trocar o dado ou só a ordem na tela |
| 12 | WASD e setas para mover a câmera | Câmera e teclado | Pequeno a médio | Nenhuma: o dono autorizou na conversa |

O dono mandou atacar tudo em 14/12/2026, às 23h21, e deu ao lead a escolha do desenho nas dez frentes que dependiam de decisão. As decisões tomadas estão no doc 101, seção 4; nenhuma delas abre mecânica nova, muda o formato de save ou mexe em preço de paz, guerra por desgaste, prévia de combate no cartão ou cartão único a 360 px.

## 4. Os itens, um por um

### 1. Cidade sem produção: o quadradinho some no mapa

**Ele disse:** "Não ficou tão claro quando as cidades não estão produzindo. Parece que tem um quadradinho vermelho, né? ... Mas eu acho que poderia ser algo que chamasse mais atenção."

**O que o código faz hoje:** a única marca é o `MarcaCidadeOciosa` de `scripts/main.gd`: um quadrado âmbar (a cor de espera, não o vermelho do áudio) sobre a cidade do jogador quando a fila está vazia. O comentário do código o descreve como 6 px na tela, e a prova do autoteste exige pelo menos 4 px. Não há lista, som nem aviso na pilha. O painel da cidade só troca o espaço da fila por "Nada em produção. Escolha uma unidade ou um edifício." (`_lbl_cid_vazio`, `scripts/hud.gd`). O aviso de fim de turno não cita cidade ociosa.

**Tamanho:** médio. Um aviso no fechamento do turno e uma linha fixa, ou uma aba com as cidades ociosas; a aba encosta na fatia 6 do doc 96.

**Depende do dono:** onde o lembrete mora (aviso único, lista sempre visível ou aba), se o clique no aviso leva à cidade, e se a marca no mapa muda de cor ou de forma. O dono já disse na conversa que está trabalhando para "centralizar nas unidades que precisam de atenção".

**Cruza com:** doc 96 (fatias 3 e 6), doc 94 ressalva 7 (aviso leva a câmera ao que o originou).

### 2. Felicidade sem explicação e construção sem descrição

**Ele disse:** "Eu não sabia como lidar com a felicidade. Eu não vi construções que faziam isso. Inclusive, não sei se tinha descrição do que as construções faziam... o monumento era alguma coisa relacionada à cultura ou era a felicidade?"

**O que o código faz hoje:** são 35 edifícios em `data/sim/edificios.json`, e nenhum tem campo `descricao`. Oito dão felicidade (templo 2, teatro 1, aqueduto 2, catedral 2, hospital 3, arranha-céu 2, domo 4, utopia 2); o monumento dá cultura 2 e felicidade 0. A lista de produção mostra tipo, custo e turnos, e só para maravilha mostra o rendimento (`_renda_da_maravilha`); edifício comum não tem linha de rendimento nem dica. O painel da cidade mostra o total de felicidade e abre a conta no tooltip (base, população, edifícios, luxos), mas não diz qual edifício contribui com quanto. Ele estava certo nas duas dúvidas: não havia como saber que o monumento não dá felicidade.

**Tamanho:** pequeno a médio. A linha de rendimento na opção é código pequeno; o texto de uma linha para 35 edifícios é escrita, não código.

**Depende do dono:** se a descrição é de uma linha por edifício e se o rendimento entra na linha da opção ou só na dica do ponteiro.

**Cruza com:** doc 97 (a lista de produção), doc 96 §14 (dica e reticências).

### 3. A conta da produção por casa não aparece

**Ele disse:** "Os hexezinhos ao redor... você sabe onde eles estão, onde se está produzindo, onde está cada população. Isso não tem... a população da minha cidade chegou em mais de 20... não tinha nem território para estar atuando em 20 hexágonos... é diferente o sistema que tu usa... poderia ficar mais explicativo, porque eu não entendi como funcionava a produção."

**O que o código faz hoje:** `rendimento_da_cidade` (`scripts/sim/territorio.gd`) não escolhe casa por população: pega as `populacao + 1` melhores casas do raio automaticamente. Não existe "casa trabalhada" para o jogador apontar, então a tela não tem o que mostrar. O painel da cidade não lista casas nem rendimento; o número aparece nas linhas de produção ("faltam N de M · X produção"), sem dizer de onde vem. Só o painel da casa, ao clicar nela, mostra o "RENDIMENTO DA CASA". A leitura dele está certa: não há como ver onde a produção está acontecendo.

**Tamanho:** grande se for o modelo do Civ V (a população escolhe a casa, e o jogador vê e muda); pequeno se for só a explicação (uma lista das melhores casas e o rendimento total). A frase dele pede a explicação, não necessariamente a mecânica nova.

**Depende do dono:** manter a escolha automática e explicar, ou abrir a escolha de casa para o jogador. A segunda muda a simulação e pede rebaseline de balanceamento.

**Cruza com:** doc 97, doc 96 (o painel da cidade).

### 4. "Sem ordem" para unidade que já tem ordem

**Ele disse:** "Aquela questão de que tem unidades que ainda não se movimentaram. Muitas vezes você bota as unidades para fazer um movimento longo... já estão com o movimento automatizado, mas ainda fica informando que as suas unidades não têm ordem... eu ficava olhando, 'meu Deus, qual é a unidade que não tem ordem?'. Quando eu vi, acho que todas tinham."

**O que o código faz hoje:** `_unidades_sem_ordem()` (`scripts/main.gd`) conta toda unidade do jogador com `movimentos > 0`, sem olhar a rota. A rota longa (`_andar_pela_rota`, `scripts/sim/jogo.gd`) para quando o próximo passo custa mais que o movimento restante e deixa a rota e `movimentos > 0`: a unidade continua na conta mesmo tendo ordem. O botão de fim de turno escreve `%d sem ordem · Próximo turno N` (`_texto_de_repouso`, `scripts/hud.gd`), e o aviso do clique diz que as unidades "ainda têm movimento". São duas frases para a mesma conta, e a primeira é falsa para quem tem rota.

**Tamanho:** pequeno no código (tirar da conta quem tem rota e trocar a palavra), mas mexe na prova de turno e no autoteste.

**Depende do dono:** "sem ordem" vira "com movimento" ou "pode agir"; e a rota que quebrou no meio do turno conta como ordem dada?

**Cruza com:** doc 96 (fatias 3 e 6), doc 94 ressalva 7.

### 5. De quem é a unidade no mapa

**Ele disse:** "As cores, elas são do seu reino e tal, da sua civilização, fica embaixo no chão e fica o capacetezinho também... mas eu ainda acho que não tá muito claro quais unidades são minhas e quais são dos adversários."

**O que o código faz hoje:** a cor do dono aparece no chão, nas bordas do território (`scripts/fronteira3d.gd`), e no alto das unidades: nos modelos autorais, só a crista e o capacete, com o corpo guardando o material. O anel no chão não é de dono: só a peça do jogador o ganha, e ele acende quando a unidade já gastou o movimento (`_criar_anel_gasto`). Ou seja, unidade sua que ainda não andou e unidade inimiga ficam as duas sem anel, e a cor embaixo que ele viu é a da fronteira ou a do próprio anel, não um código de dono. Para algumas peças a identidade está no alto, para outras no chão, e uma das marcas do chão significa outra coisa.

**Tamanho:** médio, e é decisão de arte: faixa, base, contorno, corpo inteiro ou uma marca no chão que valha para todos.

**Depende do dono:** qual código visual de dono vale para todas as peças, e se o anel de movimento muda para não competir com ele.

**Cruza com:** doc 96 (rework da HUD).

### 6. O alcance de ataque só aparece no alvo, não na unidade

**Ele disse:** "Só deixar mais claro aonde a unidade pode atacar. Porque o arqueiro ele pode atacar um tile à frente, então um raio de dois... de cara eu não tinha percebido isso, mas aí depois eu notei porque fica um highlightzinho embaixo vermelho."

**O que o código faz hoje:** o único desenho é o `alvo_marker`, um disco vermelho translúcido que aparece quando o ponteiro está sobre um alvo válido (`_marcar_alvo`, `scripts/main.gd`). Ele não mostra o alcance: mostra o alvo. Não há contorno das casas alcançáveis quando a unidade é selecionada. O amigo descobriu o raio do arqueiro por acidente, e isso é o que a tela oferece hoje.

**Tamanho:** médio: desenhar as casas alcançáveis na seleção (e talvez no ponteiro), com prova de tela e de teclado.

**Depende do dono:** quanta informação na seleção (só o alcance do ataque ou também o de movimento) e se o disco de alvo continua.

**Cruza com:** doc 96 (a prévia no cartão).

#### 7. A nave espacial na Idade Clássica

**Ele disse:** "Eles me venceram um pouquinho o tempo, porque eu não lembrava que... já na Idade Clássica... na Antiguidade, se não me engano, já dá pra fazer uma nave espacial... eles fizeram a nave espacial e eu perdi, mas só faltava uma cidade pra eu tomar deles."

**O que o código faz hoje:** a corrida é `biblioteca` (45) + `academia` (140) + `nave` (400), 585 de produção no total (`data/sim/edificios.json`, `scripts/sim/vitoria.gd`, `OBRAS_DA_CORRIDA`). O portão da nave é a tecnologia `matematica`, da era Clássica (custo 140, pede `escrita` e `alvenaria`); o campo `era: "industrial"` da nave não entra em nenhum bloqueio. A função que monta a lista e testa o bloqueio (`_bloqueio_do_catalogo`, `scripts/sim/jogo.gd`) pergunta tecnologia, obras exigidas e requisito de vitória, nunca a era. Então a corrida pode fechar na Clássica, como ele viu. O comentário do `nave` diz que os 400 passam o teto industrial e foram balanceados pelos docs 52 e 53.

**Tamanho:** pequeno em código (portão de era ou custo), grande em prova: exige partidas medidas para não trocar uma corrida por outra.

**Depende do dono:** se a nave passa a pedir era Industrial (ou Tecnológica) e/ou se o custo sobe; é balanceamento, não HUD.

**Cruza com:** doc 98 (partida inteira), docs 52 e 53 (balanceamento).

### 8. O adversário perto da vitória não avisa

**Ele disse:** "Eles fizeram a nave espacial e eu perdi, mas só faltava uma cidade pra eu tomar deles." A perda chegou sem aviso: ele não sabia que o rival estava fechando a corrida. E na conversa de texto o dono respondeu: "Talvez sinalizar que os adversários estão perto da vitória! Talvez tenha a notificação mas eu não notei."

**O que o código faz hoje:** não existe aviso de proximidade de vitória em nenhum script: a única notificação de fim é a de eliminação (`_avisar("eliminacao", ...)`, `scripts/sim/jogo.gd`). A faixa do topo mostra a cultura e o painel do fim explica quem venceu e por quê, mas nada avisa antes que o rival está completando a corrida ou acumulando influência. O cartão "RUMO À VITÓRIA" foi tirado da tela em 05/12/2026 a pedido do dono, e o dono já respondeu na conversa que vai incluir a notificação e trazer o cartão de volta como aba dedicada.

**Tamanho:** médio: a notificação na fila (o formato está na fatia 3 do doc 96), o critério de "perto" e a aba que o dono já decidiu.

**Depende do dono:** o que conta como "perto" (peça da corrida pronta? influência em tantos por cento? turnos estimados?) e se a notificação leva à tela de vitória.

**Cruza com:** doc 96 (fatias 3 e 6), doc 94 ressalva 7, doc 98 (o painel do fim).

### 9. Guerra o tempo todo, scout rush e o seletor de dificuldade

**Ele disse:** "Eu tava puto com os indianos porque só tava eu e os indianos no mapa, e eles ficaram fazendo um scout rush e ficaram spammando scout pra cima da minha cidade... Não tem diplomacia ainda, né? Então é guerra o tempo todo."

**O que o código faz hoje:** a diplomacia existe (`scripts/sim/diplomacia.gd`, tela em `scripts/hud.gd`), e o seletor de dificuldade existe na partida nova (`scripts/ui/escolha_de_partida.gd`, "DIFICULDADE DO OPONENTE", três níveis em `scripts/sim/ia_rival.gd`). Os dois entraram em 13/12/2026, depois da 1.1.0: na build que ele jogou não havia seletor, e a diplomacia não estava implementada direito, como o dono reconheceu na conversa. O número de adversárias também é escolha da tela, e o mapa pequeno comporta três; o áudio não diz se ele apagou as outras ou se só não cruzou com elas, então "só eu e os indianos" não se explica pelo tamanho do mapa. O scout rush é conduta da IA, não falta de diplomacia: `scripts/sim/ia_rival.gd` decide a produção e os ataques. As ressalvas 2, 6, 10, 11 e 12 do doc 94 (começar em paz, dificuldade, pedir paz, atacar não custar opinião, cidade se defender) foram atendidas em 13/12/2026.

**Tamanho:** o seletor já está feito e a diplomacia está no código; o que resta é a conduta da IA (scout spam) e a clareza da guerra, médio a grande, com prova de partida.

**Depende do dono:** se o scout deixa de ser unidade de ataque, se a IA declara guerra com aviso, e se a dificuldade padrão muda.

**Cruza com:** doc 94 ressalvas 2, 6, 10, 11 e 12; doc 98.

### 10. As linhas da árvore de tecnologias se sobrepõem

**Ele disse:** "Apesar de que as linhas, uma ficava sobre a outra, acho que podia ser mais simplificado, qual tecnologia vai levar a qual."

**O que o código faz hoje:** cada `requer` vira uma polilinha ortogonal (`_ligar_arestas` e `_rota`, `scripts/ui/fluxo_pesquisa.gd`), com saída e entrada distribuídas por três canais de ±4 px e um desvio de ±2 px. Quando duas tecnologias compartilham o mesmo pré-requisito e caem na mesma coluna, as linhas usam o mesmo canal e se sobrepõem. O ponteiro destaca só a caixa do nó (`_ao_entrar`); a aresta e o caminho até o pré-requisito nunca são destacados. O elogio à coluna por era e o pedido de linha mais clara são o mesmo desenho: a grade ele gostou, a fiação ele não.

**Tamanho:** pequeno a médio: destacar a cadeia no ponteiro e distribuir melhor as saídas; não muda a regra.

**Depende do dono:** se o destaque vale para o caminho inteiro (a cadeia) ou só para a aresta apontada.

**Cruza com:** doc 96 (rework da HUD), doc 95 (referências do Civ V).

### 11. O nome do líder e o nome do povo na mesma ficha

**Ele disse:** "Eu vi um bugzinho... ficava tipo assim, Inglaterra... tava a Rainha Vitória, só que no título dela ficava Inglaterra, a Rainha do não sei o que... no lugar do nome dela ficava o nome da civilização e o título dela... o jargão, assim, que ela é conhecida."

**O que o código faz hoje:** o campo `nome` do líder em `data/sim/lideres.json` guarda o povo ("Inglaterra"), e o campo `titulo` guarda o líder com o epíteto ("Vitória, a Rainha do Império"). A tela de diplomacia desenha o primeiro na linha maior do cartão (`_lbl_dip_nome`) e o segundo na linha menor abaixo (`_lbl_dip_lider`); a placa ao lado do retrato escreve o povo em caixa alta (`_lbl_do_lider` = "INGLATERRA"), e a frase que junta os dois (`texto_do_lider`) sai "Inglaterra, Vitória, a Rainha do Império", com o país no lugar do sujeito. O desenho é intencional: o comentário do código diz que "o nome da civilização é o assunto do dossiê" e que o título do líder vem abaixo porque "é a mesma pessoa e não uma segunda linha de título". É exatamente essa escolha que o amigo leu como bug. Os dados estão certos: são 16 líderes reais, e o da Inglaterra é a Rainha Vitória, como o dono explicou ("herança antiga": o jogo nasceu com líderes fictícios e o campo ficou com o povo). A prova do autoteste confere que o nome e o título aparecem, então ela passa com a ordem trocada.

**Tamanho:** pequeno em código (trocar as duas linhas e a frase), mas mexe na tela e nas provas, e a placa do retrato fica sem resposta se o nome do povo sair dali.

**Depende do dono:** se o campo `nome` do líder passa a guardar o nome do líder (e o povo vai para o campo que já existe) ou se só a tela troca a ordem. A primeira muda o JSON e as provas; a segunda deixa o dado como está e corrige só o que o jogador lê.

**Cruza com:** doc 96 (rework da HUD), doc 94.

### 12. WASD e setas para mover a câmera

**Ele disse:** na mesma conversa, depois dos áudios, o amigo pediu: "slim, implementa tbm WASD e Setas pra mover a câmera dps". O dono respondeu "MEU DEUS SIM" e "Não me toquei disso".

**O que o código faz hoje:** `_handle_camera` (`scripts/main.gd`) move a câmera só com as setas e com o arrasto do botão do meio. As quatro letras do WASD saíram do pan em 13/12/2026, quando A virou Atacar e D abriu a diplomacia: o comentário está em `_handle_camera` e no ramo do `KEY_A`, e o histórico em `docs/estudio/03-ux.md` e `38-acoes-e-consistencia.md`. As setas são bloqueadas por `_painel_usa_as_setas()` enquanto um painel está aberto, e a legenda do F1 não anuncia nem setas nem WASD.

**Tamanho:** pequeno a médio. Mexe no pan, na legenda do F1, nas provas de teclado e no texto que proíbe WASD na prova de acessibilidade.

**Decisão do dono:** implementar. Cabe ao lead a escolha do desenho que resolve o pedido sem quebrar A (Atacar) e D (Diplomacia): W e S andam a câmera; A e D andam enquanto seguradas e, no toque curto, disparam o comando que já tinham; as setas continuam andando; o pan continua bloqueado com painel aberto; a legenda do F1 passa a anunciar os dois grupos. A alternativa de mudar a diplomacia para outra tecla foi descartada porque retreina o dono e o amigo.

**Cruza com:** doc 03 (histórico da remoção do WASD), doc 38 (mapa de teclas), doc 96 (F1 e dica da barra).

## 5. O que já está atendido ou decidido

| Pedido | Estado em 15/12/2026 |
|---|---|
| Seletor de dificuldade | Feito em 13/12/2026, depois da 1.1.0; o amigo jogou uma build sem ele |
| Aviso de cidade sem produção | Feito em 15/12/2026; prova no doc 101 |
| Scout rush e guerra o tempo todo | Feito em 15/12/2026; prova no doc 101 |
| Nave espacial na Clássica | Feito em 15/12/2026; prova no doc 101 |
| Aviso de rival perto da vitória | Feito em 15/12/2026; prova no doc 101 |
| Árvore de tecnologias | Feito em 15/12/2026; prova no doc 101 |
| Nome do líder | Feito em 15/12/2026; prova no doc 101 |
| Texto que não vaza | Fatia 4 do doc 96, provada em 14/12/2026 |
| Fila de avisos no canto | Fatia 3 do doc 96, feita em 14/12/2026 |
| Câmera com WASD e setas | Feito em 15/12/2026; prova no doc 101 |
| Felicidade e edifícios explicados | Feito em 15/12/2026; prova no doc 101 |
| A conta da produção por casa | Feito em 15/12/2026; prova no doc 101 |
| "Sem ordem" só para quem não tem ordem | Feito em 15/12/2026; prova no doc 101 |
| De quem é cada unidade no mapa | Feito em 15/12/2026; prova no doc 101 |
| Alcance de ataque visível na unidade | Feito em 15/12/2026; prova no doc 101 |

## 6. A resposta do dono na conversa

O dono respondeu no mesmo fio, entre 12h37 e 12h50. As frases que decidem trabalho:

- "Notei que não tinha seletor de dificuldade; a diplomacia EXISTE, mas não estava implementado corretamente."
- "Isso da nave espacial não deveria ocorrer, é erro de balanceamento. Não tinha pegado isso ainda."
- "Isso das cidades me pegou também. Eu tava passando turno e esquecendo de produzir. Já tô trabalhando pra centralizar nas unidades que precisam de atenção."
- "Eu me inspirei em Rise of Nations sim."
- "Isso da rainha inglesa é uma herança antiga. O jogo iniciou com líderes fictícios, aí depois foi feito a mudança para líderes reais."
- "Antes tinha um card, mas eu tirei pois ele ficava muito na cara. Vou incluir a notificação e trazer o card de volta como uma aba dedicada."
- "Só são melhorias que precisa, nenhuma mecânica ficou ruim."
- "Talvez sinalizar que os adversários estão perto da vitória! Talvez tenha a notificação mas eu não notei."
- "Valeu mesmo! Vou botar o meu Frankenstein pra rodar aqui."

O "card" que o dono cita é o cartão "RUMO À VITÓRIA", tirado da tela em 05/12/2026 (o comentário está em `scripts/hud.gd` e em `scripts/main.gd`). A aba dedicada que ele promete é a mesma frente do item 8.

## 7. A transcrição dos três áudios

Transcrição automática em `build/feedback_amigo.txt`, com os carimbos de tempo. Aqui vai o texto inteiro, com as quebras de cada bloco mantidas e sem corrigir palavra nenhuma, menos duas que o contexto resolve: no terceiro áudio, "Hernandão Misado" é "a Inglaterra" e "o motor dela" é "o título dela". "Arrondimentado" no primeiro áudio é o "arredondado" falado; ficou como o reconhecimento devolveu. Os três áudios somam 120 + 139 + 78 = 337 s.

**Áudio 1, 12h37 (120 s):**

> Tá, depois eu mando um vídeo sobre o teu jogo, tipo, mas aproveitando, né?
> Pô, velho, eu achei muito massa, realmente, assim, até me surpreendeu, tá ligado? Muitas coisas.
> Tipo assim, deu vontade de jogar, sabe?
> Apesar dele ser muito ainda, muito cru ainda, tá arrondimentado, né?
> Tu ainda tá implementando as coisas.
> Mas tem muito, realmente, função até de qualidade de vida, assim, que tem no Civ.
> E que, tipo, não...
> Assim, eu não sei o que que quebrou o ritmo, tá entendendo?
> Na verdade, eu até tive vontade, sabe, de jogar.
> Eu tava puto com os indianos
> Porque só tava eu e os indianos no mapa
> E eles ficaram fazendo um scout rush
> E ficaram spamando scout pra cima da minha cidade
> Aí pronto, isso é outra coisa
> Não tem diplomacia ainda, né?
> Então é guerra o tempo todo
> Eu não tinha percebido de cara
> Aí eu fui tipo assim
> Eu tava total assim
> Comércio, não sei o que, construindo coisinha
> Aí eu mandei um monte de unidade pra cima deles
> Fui mandando, mandando
> E até foi dando gosto isso, tá ligado?
> Porque é uma coisa
> Eu achei o combate, apesar dele ser muito simples
> Eu achei o combate muito responsivo, muito legal
> Inclusive a unidade do arqueiro
> Que ela ataca duas vezes
> Eu achei muito bonzinho o ataque do arqueiro
> É um negócio que dá satisfação
> De derrotar outra unidade
> Agora, nesse ponto do combate
> Só, coisa que eu acho que tu já sabe
> Que vai implementar, inclusive
> Só deixar mais claro aonde a unidade pode atacar
> Porque o arqueiro
> Ele pode atacar um tile à frente
> Então um raio de dois
> assim, né, então, de cara
> eu não tinha percebido isso
> mas aí depois eu notei
> porque fica um highlightzinho, né, embaixo
> vermelho, aí dá pra saber também
> mas
> enfim
> tipo, eles me venceram
> um pouquinho o tempo, porque eu não lembrava que
> tipo, já na Idade Clássica, né
> na Antiguidade, se não me engano, já dá pra fazer
> uma nave espacial, né, aí
> eles fizeram a nave espacial e eu perdi, mas só faltava
> uma cidade pra eu tomar deles, tipo
> pra vencer, mas
> assim, de críticas. Aí eu vou fazer outra hora.

**Áudio 2, 12h40 (139 s):**

> Sim, aí críticas e sugestões, né?
> Não ficou tão claro quando as cidades não estão produzindo.
> Parece que tem um quadradinho vermelho, né?
> Quando elas não estão produzindo nada.
> Mas eu acho que poderia ser algo que chamasse mais atenção, sabe?
> Outra, eu estou falando coisas que eu acho que tu já sabe, né?
> Que tu vai implementar, mas assim, que me chamou mais atenção, né?
> Que impactou mais no gameplay.
> Aí outra, eu não sabia como lidar com a felicidade.
> Eu não vi construções que faziam isso.
> Inclusive, não sei se tinha descrição do que as construções faziam, tá ligado?
> Tipo, o monumento era alguma coisa relacionada à cultura ou era a felicidade?
> Eu não sei
> Aí, sim, outra coisa que tem no CIV, né?
> Que os hexezinhos ao redor, né?
> Você sabe onde que eles estão, onde que se está produzindo, onde que está cada população
> Isso não tem, né? Essa métrica, né?
> Porque, sei lá, a população da minha cidade chegou em mais de 20, assim, né?
> Então, ela não tinha nem território para estar, tipo, atuando em 20 hexágonos, né?
> Então, é diferente, né, o sistema que tu usa, né?
> Enfim, esse sistema poderia ficar mais explicativo,
> porque eu não entendi como é que funcionava a questão da produção e tal direito.
> Enfim, eu só estava nesse início de expandir as cidades,
> expandir, expandir, né, fazer colônias e tal.
> Outra, aquela questão de que tem unidades que ainda não se movimentaram.
> Muitas vezes você bota as unidades para fazer um movimento longo, né?
> Ou seja, elas já estão com o movimento automatizado ali,
> mas ainda fica informando que as suas unidades não têm ordem, tá ligado?
> Aí isso eu acho que é uma coisa para tentar,
> porque eu ficava olhando assim, meu Deus, qual é a unidade que não tem ordem?
> Quando eu vi, acho que todas tinham, tá ligado?
> Outra, as cores, elas são do seu reino e tal, da sua civilização,
> fica embaixo no chão e fica o capacetezinho também, né?
> Mas eu ainda acho que não tá muito claro, sabe?
> Podia estar mais claro quais unidades são minhas e quais são dos adversários
> Às vezes eu me confundia nisso, sabe?
> E eu acho que os terrenos e a elevação tá muito boa
> Isso eu gostei muito, achei o estilo muito legal
> Até a Leite passou assim, olhou e disse
> Pô, tá bem bonito, sabe?
> Ela curtiu também o design, a parte visual, sabe?
> Ficou muito boa
> Deixa eu ver se eu preciso fazer alguma coisa

**Áudio 3, 12h41 (78 s):**

> Sim, eu gostei que a árvore de tecnologias é bem enxuta e cada coluna é uma era, sabe?
> Eu acho que isso lembra, sei lá, quase um Civilization 3, assim, sabe?
> Que era um negocinho mais enxuto.
> E, tipo, eu gosto disso porque parece o Rise of Nations, né?
> É que cada tecnologia é uma coluna e uma era, né?
> Não sei se tu tá pensando nisso também, no Rise of Nations.
> Mas...
> Tipo, porque hoje eu acho, inclusive naquelas jogos da Paradox e tal, sabe?
> Existe um visual cluster tão grande, você tem umas tecnologias que saem da tela e você não consegue enxergar direito as coisas.
> Eu gosto desse design mais simples e eu achei que ficou muito intuitivo.
> Apesar de que as linhas, uma ficava sobre a outra, acho que podia ser mais simplificado, qual tecnologia vai levar a qual.
> Mas eu achei muito bom em geral.
> Outra coisa, os designs dos líderes, eu achei muito legal também as imagens.
> Aí, eu vi um bugzinho que, quando é o Hernandão Misado, ficava tipo assim, Inglaterra.
> Tipo assim, tava a Rainha Vitória, só que no título dela ficava Inglaterra, a Rainha do não sei o que, sabe?
> Tipo, ficava como se fosse no lugar do nome dela, ficava o nome da civilização e o motor dela, sabe?
> O jargão, assim, que ela é conhecida.

## 8. O que fica combinado

1. Em 14/12/2026 o dono autorizou a execução de todas as frentes; cada uma só fecha com prova de suíte, tela antes e depois, teclado, os oito portões verdes e commit. O que ele reservou (cartão único de 360 px no canto inferior direito, prévia de combate dentro do cartão, formato do save, desgaste de guerra e preços de paz) continua fora.
2. O que dependia de decisão do dono está marcado nos itens 1 a 11 e resumido na tabela da seção 3; o lead escolheu o menor caminho que resolve cada queixa e registrou a escolha e o porquê no doc 101.
3. Os itens 7, 8 e 9 mexem em regra de vitória, balanceamento e IA, que o dono reservou; o que foi feito neles é o mínimo que resolve a queixa, sem mudar regra além dela, e cada decisão está no doc 101.
4. O que já está no código (seletor de dificuldade, diplomacia, fila de avisos, texto que não vaza) fica registrado como feito, para a lista não pedir de novo o que já existe.
