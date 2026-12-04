# 40 - Referências visuais: sete jogos medidos, tela por tela

Aberto em 03/12/2026, na fase 18, para a frente `referencias`. O pedido foi procurar quadros
reais das telas dos jogos que inspiram o CivProto, medir o que cada um faz com número e escrever
o documento de referência visual, porque sem esse material a escolha de paleta do dono vira
chute.

Dono: `referencias`. O documento é este, e o material bruto fica em `build\ref\`. O lead integra,
commita e faz o push.

## Como conferir

Tudo que este documento afirma sai de quatro arquivos:

| Arquivo | O que tem |
|---|---|
| `build\ref\medicoes.txt` | as 13 fichas de medição, 142 linhas, uma por imagem |
| `build\ref\medicoes.json` | os mesmos números em JSON, com as caixas de recorte |
| `build\ref\medicoes-nosso.json` | a mesma família de números na nossa tela de diplomacia |
| `build\ref\medir.py` | o script que produz os dois primeiros, roda em menos de um minuto |

Para refazer as medições, com as imagens já baixadas: `python build\ref\medir.py`, e o resultado
cai em `build\ref\medicoes.txt`. Para refazer a medição da nossa tela:
`python build\ref\medir_nosso.py`.

As imagens ficam em `build\ref\`, que é área de trabalho e é ignorada pelo git. Nenhuma captura
de jogo de terceiro vai para o repositório: o documento cita caminho de arquivo, não publica
imagem.

## 1. O que foi baixado

Foram baixados 52 arquivos de imagem: 11 do Game UI Database, 41 do Steam (as galerias de reserva,
até 6 por jogo). Desses, 13 foram medidos e 2 foram descartados com motivo. A tabela lista os 13
medidos.

| Jogo | Fonte e id | Arquivo em `build\ref\` | Resolução | O que a imagem mostra | Baixado em |
|---|---|---|---|---|---|
| Civilization V | Game UI Database, id 622 | `civ5-dip.jpg` | 1920x1080 | diálogo com Oda Nobunaga: caixa de fala embaixo, cinco botões de ação à direita, retrato do líder em pé na borda direita | 03/12/2026 |
| Civilization V | Game UI Database, id 622 | `civ5-overview.jpg` | 1920x1080 | modal "Your Relationships": lista de líderes com medalhão redondo e opinião | 03/12/2026 |
| Civilization VI | Game UI Database, id 639 | `civ6-dip.jpg` | 2560x1440 | tela de líder com Montezuma: coluna "INTEL REPORT" à esquerda e lista de ações embaixo à esquerda | 03/12/2026 |
| Civilization VI | Game UI Database, id 639 | `civ6-cidade.jpg` | 2560x1440 | painel de cidade na coluna esquerda, 302 px de largura | 03/12/2026 |
| Civilization VI | Game UI Database, id 639 | `civ6-hud.jpg` | 2560x1440 | faixa de tecnologia e civilização no canto superior esquerdo | 03/12/2026 |
| Old World | Steam, appid 597180 | `oldworld-s1.jpg` | 1920x1080 | modal "MARRIAGE OFFER": dois retratos quadrados e texto de corpo | 03/12/2026 |
| Old World | Steam, appid 597180 | `oldworld-s5.jpg` | 1920x1080 | coluna direita com lista de religiões e cartões de família com número de opinião | 03/12/2026 |
| Endless Legend | Steam, appid 289130 | `endless-s4.jpg` | 1920x1080 | tela de negociação: estado "COLD WAR" no topo, termos e contribuição, líder sentado à direita | 03/12/2026 |
| Humankind | Game UI Database, id 1154 | `humankind-dip.jpg` | 1920x1080 | tela de relações com abas RELATIONS, TRADE, TREATIES e CLAIMS e líder em pé à esquerda | 03/12/2026 |
| Anno 1800 | Game UI Database, id 1118 | `anno-dialogo.jpg` | 1920x1080 | diálogo com o personagem Karhant: caixa translúcida embaixo e busto grande à direita | 03/12/2026 |
| Anno 1800 | Game UI Database, id 1118 | `anno-relacoes.jpg` | 1920x1080 | roda de relações em pergaminho, com medalhões redondos dos líderes | 03/12/2026 |
| Anno 1800 | Game UI Database, id 1118 | `anno-ledger.jpg` | 1920x1080 | tela "Statistics": tabela de produção por ilha com barras e números | 03/12/2026 |
| Before We Leave | Steam, appid 1073910 | `beforeweleave-s5.jpg` | 1920x1080 | painel de prédio "Space Elevator" à direita, em azul pastel chapado | 03/12/2026 |

Descartados: `civ5-cidade.jpg`, que é uma tela "Military Overview" e não de cidade, então não
servia para painel de cidade; e `beforeweleave-s4.jpg`, que é paisagem sem interface (a folha
`build\ref\folha-beforeweleave.png` mostra os 6 quadros de Before We Leave, e só um deles, o s5, tem
painel de interface utilizável). As 41 imagens restantes do Steam são reserva não usada: ficaram em
`build\ref\` porque foram a triagem, e `build\ref\thumbs\` guarda 264 miniaturas do Game UI Database
pelo mesmo motivo.

## 2. Civilization V

Duas telas: o diálogo (`civ5-dip.jpg`) e o modal de relações (`civ5-overview.jpg`).

**(a) Retrato e identidade.** No diálogo o líder aparece em pé, na borda direita, com 550x1080 px,
ou seja 28,6 por cento da largura e 100,0 por cento da altura da tela. É o maior retrato do
conjunto e o único que ocupa a altura inteira. No modal de relações o mesmo líder vira medalhão de
45x45 px, 4,2 por cento da altura da tela: a mesma pessoa em dois formatos, um dramático e um de
lista.

**(b) Cor de civilização.** A cor mais saturada com área acima de 0,5 por cento da imagem é
`#7C953E`, saturação 0,58, 9,5 por cento da área, e é grama, não interface: dentro dos painéis ela
ocupa 0,2 por cento. Restringindo a busca ao painel, a mais saturada é o verde dos botões,
`#485E15`, saturação 0,78, 5,3 por cento do painel. A cor do jogador de verdade é o carmim do
medalhão de Japão, `#870A08`, saturação 0,94, medido em 307 px dentro do recorte de 44x64 px do
medalhão, o que dá 0,015 por cento da tela e 10,9 por cento do medalhão. Conclusão útil: em
Civilization V a cor do jogador é selo de 44 px de largura, não superfície.

**(c) Livro de relações e números.** O modal "Your Relationships" lista líderes um por linha, cada
linha com medalhão, nome e o estado da relação, sobre fundo quase preto `#05090C`. A faixa de tinta
de uma linha mede 10 px, 1,8 por cento da altura do painel de 545 px. O contraste é altíssimo:
`#FAFCC4` sobre o fundo mede 18,83:1 e `#B9BB72` mede 9,91:1. No diálogo o fundo mede `#060703` e as
duas tintas mais usadas são `#BDB890` com 10,03:1 e `#9BA470` com 7,64:1.

**(d) Tipografia.** O que se lê nos dois recortes: cabeçalho com serifa humanista e versalete
("Your Relationships"), nome do líder em versalete com contorno claro, corpo do diálogo sem serifa.
A faixa de tinta do corpo do diálogo mede 18 px, que é 23,1 por cento da altura da caixa de fala
(78 px) e 9,2 por cento da altura do bloco de botões (196 px), que é a maior proporção de texto por
painel do conjunto.

**(e) Posição na tela.** A caixa de fala fica embaixo, centralizada, em 360x78 px a partir de
(528, 956); os cinco botões (Declare War, Trade, Demand, Discuss, Goodbye) ficam numa coluna à
direita, em 192x196 px a partir de (1680, 818). Os dois painéis somam 3,2 por cento da tela: é o
arranjo mais econômico dos sete jogos, e o resto do quadro é cenário.

**(f) O que copiar e o que evitar.** Copiar: a separação entre fala e ações em dois blocos
distantes, com a fala embaixo e as ações à direita, e a economia de área (3,2 por cento da tela
para a conversa inteira). Evitar: caixa translúcida sobre cenário, que estraga a leitura de cor. A
medição provou isso de forma concreta: no primeiro passe o fundo da caixa saiu `#FDFFC9`, um creme
que não existe na imagem, porque a quantização fina fragmentou o fundo escuro translúcido e a cor
mais frequente virou a grama vista através dele; a ficha só ficou correta quando o fundo passou a
sair de uma paleta grosseira de 8 cores (`fundo_grosso` em `build\ref\medir.py`).

## 3. Civilization VI

Três telas: líder (`civ6-dip.jpg`), cidade (`civ6-cidade.jpg`) e faixa de HUD (`civ6-hud.jpg`).

**(a) Retrato e identidade.** Montezuma ocupa 1100x1340 px, 93,1 por cento da altura da tela de
1440 px, encostado na direita e sangrando fora do quadro. No painel de cidade o retrato do
governador cai para 82x88 px, 6,1 por cento da altura. É o mesmo padrão do Civilization V: um
retrato grande de cena e medalhões pequenos de lista.

**(b) Cor de civilização.** A cor mais saturada com área acima de 0,5 por cento da imagem é
`#3F2413`, saturação 0,70, 9,3 por cento da área, e é pele e manto do líder: dentro do painel ela
ocupa 0,1 por cento. Dentro do painel a mais saturada é o azul-petróleo da casa asteca, `#0D2C42`,
saturação 0,80, 2,6 por cento do painel. O painel de cidade repete o achado com `#082941`,
saturação 0,88, 3,4 por cento do painel.

**(c) Livro de relações e números.** A tela de líder tem hierarquia pobre: uma única tinta acima de
3:1, `#B8C0B6` sobre `#171917`, 9,47:1, sobre 3,87 por cento dos pixels. O painel de cidade tem
duas, `#89A290` com 4,74:1 e `#C6CDCA` com 8,06:1. A faixa de tinta mede 17 px na tela de líder,
1,2 por cento da altura do painel, e 12 px na de cidade, 0,8 por cento do painel de 1440 px.

**(d) Tipografia.** Tudo sem serifa, em caixa alta com espaçamento largo entre letras nos títulos
("INTEL REPORT", "OVERVIEW"), e texto de corpo em caixa normal. Peso regular com títulos em versão
mais clara, sem negrito pesado.

**(e) Posição na tela.** Duas colunas encostadas na borda esquerda: a coluna de informação com 340
px de largura (13,3 por cento dos 2560 px) mais a faixa inferior de ações, somando 17,1 por cento da
tela; o painel de cidade tem 302 px de largura, 11,8 por cento da tela. Nada é centralizado.

**(f) O que copiar e o que evitar.** Copiar: coluna encostada na borda com o retrato sangrando para
fora do quadro, que é o que dá cara de ficha de personagem sem gastar área; e o painel de cidade de
302 px, que é o modelo mais próximo do nosso cartão lateral. Evitar: hierarquia de uma tinta só,
que achata a leitura; e texto de 12 px em 1440p, que aqui deu 0,8 por cento da altura do painel.

## 4. Old World

Fonte Steam, porque o Game UI Database não tem Old World (a busca `search.php?t=Old+World` volta
sem linha de jogo). Duas telas: proposta de casamento (`oldworld-s1.jpg`) e coluna de religiões e
famílias (`oldworld-s5.jpg`).

**(a) Retrato e identidade.** Dois retratos quadrados de 253x260 px, 24,1 por cento da altura da
tela, lado a lado, um do príncipe Alexandre e outro de Metrodora, o Vândalo. Na coluna de famílias
o retrato cai para 70x85 px, 7,9 por cento da altura. O retrato quadrado com moldura fina é a marca
do jogo.

**(b) Cor de civilização.** A mais saturada com área acima de 0,5 por cento da imagem é `#141106`,
saturação 0,70, mas só 0,8 por cento da área e 66,6 por cento dela dentro do painel, ou seja é
sombra. No painel a mais saturada é o vinho `#622D21`, saturação 0,66, 3,8 por cento do painel. Na
coluna de religiões a mais saturada é `#4C3128`, saturação 0,47, 2,9 por cento.

**(c) Livro de relações e números.** É a referência mais próxima do que precisamos. A lista
"FAMILIES" mostra três casas com número assinado e colorido: CLAUDIUS +84, VALERIUS +58, JULIUS
-260, cada uma com uma fileira de cinco losangos verdes como medidor secundário. Acima, a lista
"RELIGIONS" mostra quatro religiões com o estado "Not yet founded", que é estado vazio escrito, não
ausência de linha. O contraste é 13,45:1 para `#E4DBC1` e 7,41:1 para `#ABA38F` sobre `#17120F`, e
na coluna de religiões a única tinta acima de 3:1 é `#A9A69E` com 7,23:1 sobre `#191919`.

**(d) Tipografia.** Serifa em tudo: título em caixa alta com espaçamento largo ("MARRIAGE OFFER"),
nomes de religião em caixa alta, nomes de família em caixa alta, corpo em serifa. É a tipografia
mais serifada do conjunto. A faixa de tinta mede 15 px no modal, 2,2 por cento da altura do painel
de 680 px, e 10 px na coluna de religiões, 0,9 por cento da altura da tela de 1080 px, que é o
menor número relativo do conjunto e o motivo de a coluna parecer apertada a 1920 px.

**(e) Posição na tela.** O modal ocupa 52,1 por cento da tela, centralizado, com 1590x680 px a
partir de (165, 50). A coluna de religiões e famílias fica à direita, 380x720 px, 19,8 por cento da
largura, encostada na borda superior e direita, mais uma tira de 206 px na borda esquerda (os
ícones de aba), somando 23,9 por cento da tela.

**(f) O que copiar e o que evitar.** Copiar: número assinado e colorido por facção com medidor
secundário de losangos, que resolve "quão amigável" em duas escalas ao mesmo tempo; e o estado
vazio escrito por extenso. Evitar: faixa de tinta de 10 px (0,9 por cento da altura da tela), que é
pequena até para 1920x1080.

## 5. Endless Legend

Fonte Steam, porque o Game UI Database não tem Endless Legend (a busca `search.php?t=Endless+Legend`
volta sem linha de jogo). Uma tela medida: `endless-s4.jpg`, a negociação.

**(a) Retrato e identidade.** Líder sentado em plano inteiro, 540x980 px, 90,7 por cento da altura
da tela, no lado direito do painel, com o corpo invadindo a área de termos.

**(b) Cor de civilização.** A mais saturada com área acima de 0,5 por cento da imagem é `#3C1E1F`,
saturação 0,50, 6,8 por cento da área, e é o manto do líder; no painel a mais saturada é `#482624`,
saturação 0,50, 4,0 por cento do painel. Saturação baixa é a assinatura do jogo: mesmo a cor de
facção fica perto de 0,5, contra 0,80 no Civilization VI.

**(c) Livro de relações e números.** O estado da relação aparece em palavra no topo, "COLD WAR", com
"TERRIFIED" logo abaixo, e o custo de cada termo é explícito no botão ("Make an offer Cost: 77").
Os números de recurso aparecem em tabela de duas colunas: FOOD STOCKPILE 14 e DUST 35, com sinal de
mais e de menos em cada linha. O contraste é o mais baixo entre os painéis escuros do conjunto:
3,93:1 para `#B8CAE3` e 3,03:1 para `#09090A` sobre `#66596A`, o segundo no limite exato da norma.

**(d) Tipografia.** Serifa em itálico nos títulos de seção ("My term options", "Contract terms") e
sem serifa nos valores numéricos. A faixa de tinta mede 15 px, 1,5 por cento da altura do painel de
990 px.

**(e) Posição na tela.** Painel à esquerda, 760x990 px a partir de (0, 90), 36,3 por cento da tela.
O painel é translúcido: o mapa aparece através dele, e por isso o fundo medido é uma média
(`#66596A`), não uma cor chapada.

**(f) O que copiar e o que evitar.** Copiar: o estado em palavra única e maiúscula no topo, que é
mais rápido de ler que uma barra; e o custo escrito no próprio botão de ação. Evitar: contraste de
3,03:1 e fundo translúcido, que foram a causa de a nossa medição precisar de paleta grosseira em
Civilization V.

## 6. Humankind

Fonte Game UI Database, id 1154. Uma tela medida: `humankind-dip.jpg`.

**(a) Retrato e identidade.** Líder em pé, 310x988 px, 91,5 por cento da altura da tela, encostado na
borda esquerda do painel.

**(b) Cor de civilização.** A mais saturada com área acima de 0,5 por cento da imagem é `#23344A`,
saturação 0,53, 8,2 por cento da área; no painel a mais saturada é `#213B56`, saturação 0,62, 4,5
por cento do painel. O painel é azul-acinzentado claro, `#4D5C79`, o mais claro dos painéis escuros.

**(c) Livro de relações e números.** Quatro abas no topo (RELATIONS, TRADE, TREATIES, CLAIMS) e o
saldo de ouro no canto ("320 / 1200 gold"). O contraste é o pior do conjunto em hierarquia
secundária: `#C6D5DC` mede 4,47:1 e a segunda tinta, `#919294`, mede 2,16:1 sobre `#4D5C79`, abaixo
do mínimo de 3:1 para texto grande. É o único caso do conjunto em que a segunda tinta reprova.

**(d) Tipografia.** Sem serifa, caixa alta, com o maior texto do conjunto: faixa de tinta de 25 px,
4,3 por cento da altura do painel de 580 px, ou 67 por cento maior que a faixa do Old World (15 px)
no mesmo tipo de tela.

**(e) Posição na tela.** Painel de 1100x580 px a partir de (320, 20), 30,8 por cento da tela. É o
único painel que não encosta em nenhuma borda: começa a 320 px da esquerda (16,7 por cento da
largura) e a 20 px do topo.

**(f) O que copiar e o que evitar.** Copiar: abas no topo do painel, que deixam quatro telas no
mesmo lugar sem duplicar moldura; e o painel deslocado da borda, que dá respiro sem centralizar.
Evitar: a segunda tinta de 2,16:1.

## 7. Anno 1800

Fonte Game UI Database, id 1118. Três telas: diálogo (`anno-dialogo.jpg`), relações
(`anno-relacoes.jpg`) e estatísticas (`anno-ledger.jpg`).

**(a) Retrato e identidade.** Busto de 450x590 px, 54,6 por cento da altura da tela, à direita da
caixa de fala, com o texto à esquerda. Na roda de relações o retrato vira medalhão redondo de
197x197 px, 18,2 por cento da altura, o maior medalhão de lista do conjunto (contra 45x45 no
Civilization V).

**(b) Cor de civilização.** No diálogo a cor mais saturada do painel é o verde-petróleo `#085457`,
saturação 0,91, 4,0 por cento do painel; é a cor do próprio diálogo, não de facção, o que mostra o
limite da métrica. Na roda de relações a mais saturada é `#A17047`, saturação 0,56, 2,7 por cento, e
nas estatísticas `#73593B`, saturação 0,49, 4,2 por cento: as cores de Anno são todas terrosas, com
saturação entre 0,47 e 0,56.

**(c) Livro de relações e números.** É a referência mais rica em número por linha. A tabela de
estatísticas mostra 13/13, 12/12, -1, 97 por cento, -30, 1.225 e 1.175, cada linha com uma barra
verde de proporção ao lado do número, e a roda de relações mostra o saldo do interlocutor no canto
("$44,658 / +1,859"). O custo disso é contraste baixo: `#73593B` sobre `#DBBB80` mede 3,55:1 e
`#6F5F51` mede 3,33:1; na roda, `#D0B381` sobre `#514631` mede 4,60:1 e `#BFA274` mede 3,80:1.

**(d) Tipografia.** Sem serifa, com pesos diferentes por função: o nome do personagem ("Karhant") em
tom mais claro e menor que o corpo da fala, os títulos das abas em caixa alta. A faixa de tinta mede
18 px no diálogo (7,8 por cento do painel de 230 px), 17 px na roda (1,6 por cento) e 24 px nas
estatísticas (2,2 por cento do painel de 1080 px).

**(e) Posição na tela.** O diálogo é uma faixa embaixo, 770x230 px a partir de (575, 835), 8,5 por
cento da tela. A roda de relações ocupa 1400x1080 px, 72,9 por cento, e a tabela de estatísticas
1340x1080 px, 69,8 por cento: quando o assunto é número, Anno toma a tela quase toda.

**(f) O que copiar e o que evitar.** Copiar: barra de proporção ao lado do número em cada linha, e a
faixa de diálogo embaixo com busto grande à direita. Evitar: pergaminho com 3,33:1, que reprova em
texto normal.

## 8. Before We Leave

Fonte Steam, appid 1073910. Uma tela medida: `beforeweleave-s5.jpg`. Entrou como referência a pedido
do dono e é a única do conjunto sem diplomacia: não tem líder, não tem retrato e não tem relação
entre facções. É referência de painel de prédio e de paleta clara.

**(a) Retrato e identidade.** Não existe retrato. A identidade do painel é o ícone do prédio
("Space Elevator") e a barra de ações com cinco botões de ícone.

**(b) Cor de civilização.** Não existe cor de facção no sentido dos outros jogos. A cor mais
saturada do painel é `#192468`, saturação 0,76, e ocupa 0,4 por cento do painel: é detalhe de ícone.
O painel é azul pastel chapado `#5180C8`, e a imagem inteira é dominada por `#517DBD` (13,8 por
cento) e `#1B1E56` (9,8 por cento), ou seja azuis e violetas claros, o oposto dos painéis escuros
dos outros seis.

**(c) Livro de relações e números.** Sem relações. Os números são de custo e produção, em lista
vertical com ícone à esquerda: 12, 24, 8, 40, 80, 12, mais bônus "3" e "+8 por cento", e três
trabalhadores com nomes embaixo. Contraste baixo por construção: `#FBFEFB` sobre `#5180C8` mede
3,92:1 e `#F3ECED` mede 3,42:1, ambos abaixo de 4,5:1 para texto normal.

**(d) Tipografia.** Sem serifa, geométrica, em caixa de frase e não caixa alta: "Offers food to the
mighty space whales." A faixa de tinta mede 14 px, 1,9 por cento da altura do painel de 743 px.

**(e) Posição na tela.** Painel à direita, 302x743 px a partir de (1618, 340), 15,9 por cento da
tela com a tira do topo. É o painel mais estreito do conjunto, com 302 px, empatado com o painel de
cidade do Civilization VI (302 px) e abaixo da coluna do Civilization VI na tela de líder (340 px).

**(f) O que copiar e o que evitar.** Copiar: caixa de frase e tom direto, que é o que o nosso texto
de diplomacia já tenta fazer; e a paleta clara como alternativa a testar contra o fundo escuro
nosso. Evitar: 3,42:1 em texto de corpo.

## 9. De onde veio cada imagem

Rastreabilidade por arquivo. O Game UI Database respondeu 403 para `Invoke-WebRequest` e 200 para
`curl.exe` com agente de navegador Chrome; o Steam respondeu 200 na API `appdetails` e no download
das capturas. A busca do site (`search.php?t=`) respondeu 200 mas sem linha de jogo para Old World,
Endless Legend e Before We Leave, e é por isso que esses três vêm do Steam.

| Arquivo | Origem | Página de onde saiu | URL da imagem |
|---|---|---|---|
| `civ5-dip.jpg` | Game UI Database | `https://www.gameuidatabase.com/gameData.php?id=622` | `https://www.gameuidatabase.com/uploads/Civilization-V03282021-035124-80432.jpg` |
| `civ5-overview.jpg` | Game UI Database | `https://www.gameuidatabase.com/gameData.php?id=622` | `https://www.gameuidatabase.com/uploads/Civilization-V03282021-035125-8954.jpg` |
| `civ6-dip.jpg` | Game UI Database | `https://www.gameuidatabase.com/gameData.php?id=639` | `https://www.gameuidatabase.com/uploads/Civilization-VI02122025-013441-19776.jpg` |
| `civ6-cidade.jpg` | Game UI Database | `https://www.gameuidatabase.com/gameData.php?id=639` | `https://www.gameuidatabase.com/uploads/Civilization-VI02122025-012612-53775.jpg` |
| `civ6-hud.jpg` | Game UI Database | `https://www.gameuidatabase.com/gameData.php?id=639` | `https://www.gameuidatabase.com/uploads/Civilization-VI02122025-013506-17358.jpg` |
| `humankind-dip.jpg` | Game UI Database | `https://www.gameuidatabase.com/gameData.php?id=1154` | `https://www.gameuidatabase.com/uploads/Humankind08292021-083726-43540.jpg` |
| `anno-dialogo.jpg` | Game UI Database | `https://www.gameuidatabase.com/gameData.php?id=1118` | `https://www.gameuidatabase.com/uploads/Anno-180008172021-101843-29830.jpg` |
| `anno-relacoes.jpg` | Game UI Database | `https://www.gameuidatabase.com/gameData.php?id=1118` | `https://www.gameuidatabase.com/uploads/Anno-180008172021-101846-10131.jpg` |
| `anno-ledger.jpg` | Game UI Database | `https://www.gameuidatabase.com/gameData.php?id=1118` | `https://www.gameuidatabase.com/uploads/Anno-180008172021-101846-68526.jpg` |
| `oldworld-s1.jpg` | Steam, Old World | `https://store.steampowered.com/app/597180/` | `https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/597180/ss_ce4d028d09bb38a9cd25601ce80ebb0d19a7f227.1920x1080.jpg` |
| `oldworld-s5.jpg` | Steam, Old World | `https://store.steampowered.com/app/597180/` | `https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/597180/ss_af3c3394ac662b0e051ddbe81f3c43737707245a.1920x1080.jpg` |
| `endless-s4.jpg` | Steam, Endless Legend | `https://store.steampowered.com/app/289130/` | `https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/289130/ss_bfbd8c33435de3ee8444a6e2e04d15a3534bf45e.1920x1080.jpg` |
| `beforeweleave-s5.jpg` | Steam, Before We Leave | `https://store.steampowered.com/app/1073910/` | `https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1073910/ss_5112aa86cdd498c254dac4db640809d780d75723.1920x1080.jpg` |

O id da imagem dentro do Game UI Database (o campo `data-imageid` da página do jogo, que abre a
página `index.php?scrn=<id>`) fica em `build\ref\origem-guidb.json`, junto com o título que o site
dá a cada uma ("Dialogue & Speech, Modal: Option & Menu" para `civ5-dip`, por exemplo). O site não
tem categoria "Diplomacy": as telas de diplomacia foram encontradas em "Dialogue & Speech",
"Dialogue Choice", "Overview & Stats" e "Maintenance & Management".

## 10. Síntese

Números lado a lado. A coluna do painel é a área declarada dos painéis medidos, em porcentagem da
tela; a da linha é a altura da faixa de tinta de uma linha de texto, em px e em porcentagem da
altura do painel mais alto da imagem; a da tinta é o contraste da tinta mais usada contra o fundo do
painel.

| Jogo | Resolução | Painel | Linha | Fundo do painel | Tinta mais usada | Cor de facção medida | Retrato | Tipografia |
|---|---|---|---|---|---|---|---|---|
| Civilization V (diálogo) | 1920x1080 | 3,2% | 18 px, 9,2% | `#060703` | `#BDB890`, 10,03:1 | `#870A08` no medalhão, 0,015% da tela | 550x1080, 100,0% da altura | serifa no título, sem serifa no corpo |
| Civilization V (relações) | 1920x1080 | 24,4% | 10 px, 1,8% | `#05090C` | `#FAFCC4`, 18,83:1 | `#826B3D`, sat 0,53 | 45x45, 4,2% | idem |
| Civilization VI (líder) | 2560x1440 | 17,1% | 17 px, 1,2% | `#171917` | `#B8C0B6`, 9,47:1 | `#0D2C42`, sat 0,80 | 1100x1340, 93,1% | sem serifa, caixa alta espaçada |
| Civilization VI (cidade) | 2560x1440 | 11,8% | 12 px, 0,8% | `#173251` | `#C6CDCA`, 8,06:1 | `#082941`, sat 0,88 | 82x88, 6,1% | idem |
| Old World | 1920x1080 | 52,1% | 15 px, 2,2% | `#17120F` | `#E4DBC1`, 13,45:1 | `#622D21`, sat 0,66 | 253x260, 24,1% | serifa em tudo |
| Old World (coluna) | 1920x1080 | 23,9% | 10 px, 0,9% | `#191919` | `#A9A69E`, 7,23:1 | `#4C3128`, sat 0,47 | 70x85, 7,9% | idem |
| Endless Legend | 1920x1080 | 36,3% | 15 px, 1,5% | `#66596A` | `#B8CAE3`, 3,93:1 | `#482624`, sat 0,50 | 540x980, 90,7% | serifa em itálico nos títulos |
| Humankind | 1920x1080 | 30,8% | 25 px, 4,3% | `#4D5C79` | `#C6D5DC`, 4,47:1 | `#213B56`, sat 0,62 | 310x988, 91,5% | sem serifa, o maior corpo do conjunto |
| Anno 1800 (diálogo) | 1920x1080 | 8,5% | 18 px, 7,8% | `#424C47` | `#FAFBFB`, 8,60:1 | `#085457`, sat 0,91 | 450x590, 54,6% | sem serifa, pesos por função |
| Anno 1800 (relações) | 1920x1080 | 72,9% | 17 px, 1,6% | `#514631` | `#D0B381`, 4,60:1 | `#A17047`, sat 0,56 | 197x197, 18,2% | idem |
| Anno 1800 (estatísticas) | 1920x1080 | 69,8% | 24 px, 2,2% | `#DBBB80` | `#73593B`, 3,55:1 | `#73593B`, sat 0,49 | sem retrato | idem |
| Before We Leave | 1920x1080 | 15,9% | 14 px, 1,9% | `#5180C8` | `#FBFEFB`, 3,92:1 | `#192468`, sat 0,76, 0,4% do painel | sem retrato | sem serifa, caixa de frase |
| **CivProto hoje** | **1600x900** | **49,5%** | **fonte padrão do Godot, sem medição de faixa** | **`#1C2025`** | **`#B9BDC2`, 8,67:1** | **não existe** | **não aparece na captura** | **fonte padrão do Godot, sem `.ttf` no repositório** |

A linha do CivProto sai de `build\ref\medicoes-nosso.json`, medido em
`build\depois-diplomacia.png` (captura de 03/12/2026, 22:03): fundo `#1C2025` em 40,3 por cento dos
pixels e `#1B1F24` em 5,5 por cento, cartão `#242A31` em 13,5 por cento mais `#242A30` em 29,5 por
cento, cartão de 1.198x595 px a partir de (201, 153), ou seja 49,5 por cento da tela. As duas tintas
do cartão são `#B9BDC2` com 8,67:1 e `#7D8188` com 4,18:1. O âmbar `#D9A441` não aparece na captura
(0,00 por cento dos pixels a mais ou menos 10 níveis de distância): é token de destaque, não cor de
área. O módulo `scripts\ui\retrato.gd` existe, com 22.194 bytes e data de 03/12/2026 22:05, mas
nenhum script o instancia, e por isso não há retrato de líder na captura.

## 11. O que isso muda na nossa decisão

1. **O nosso cartão de diplomacia é grande demais para o que mostra.** Ele ocupa 1.198x595 px, 49,5
   por cento de uma tela de 1600x900, com fundo visível em 40,3 por cento dos pixels. A referência
   mais próxima do nosso uso, o diálogo do Civilization V, ocupa 3,2 por cento da tela, e o do Anno
   1800, 8,5 por cento. Cabe encolher para uma faixa embaixo com as ações separadas.
2. **Retrato é o que dá cara à tela, e nós não temos nenhum.** Em 4 dos 7 jogos o líder ocupa de
   90,7 a 100,0 por cento da altura da tela (Civilization V 100,0, Civilization VI 93,1, Endless
   Legend 90,7, Humankind 91,5). Nas listas, o mesmo líder vira medalhão de 45x45 no Civilization V
   e de 197x197 no Anno 1800, e o Before We Leave é o único dos sete sem retrato nenhum. O módulo
   `scripts\ui\retrato.gd` já existe e desenha busto com primitivas, mas nada o instancia: a
   primeira decisão barata é ligar esse módulo no cartão.
3. **Cor de facção é selo pequeno, não superfície.** No Civilization V ela ocupa 0,015 por cento da
   tela; no Civilization VI, 2,6 por cento do painel; no Before We Leave, 0,4 por cento. Nenhum jogo
   pinta o painel inteiro com a cor do jogador. Isso resolve a dúvida de paleta: o âmbar `#D9A441`
   pode continuar sendo destaque, e a cor do povo entra em selo e fio, com 0,4 a 3 por cento de
   área.
4. **O nosso contraste já está acima da referência.** Nossa tinta principal mede 8,67:1 e a
   secundária 4,18:1. O Anno 1800 em pergaminho fica em 3,55:1 e 3,33:1, o Endless Legend em 3,93:1
   e 3,03:1, o Before We Leave em 3,92:1 e 3,42:1, o Humankind reprova a segunda tinta com 2,16:1.
   Copiar a paleta de pergaminho do Anno seria um retrocesso medido, e não uma inspiração.
5. **Hierarquia de duas tintas separa os jogos.** 2 das 13 imagens têm uma única tinta acima de 3:1
   (`civ6-dip` e `oldworld-s5`) e as outras 11 têm duas ou mais. Nós temos duas (8,67:1 e 4,18:1):
   o que falta não é contraste, é a terceira camada para número e estado, que o Old World resolve com
   +84 em verde e -260 em vermelho na mesma lista.
6. **A fonte está aberta e o número diz que não dá para adiar.** Dois dos sete jogos usam serifa de
   forma sistemática (Old World em tudo, Civilization V nos títulos), e o Old World tira 13,45:1
   disso. O repositório não tem nenhum arquivo `.ttf` nem `.otf` (conferido com
   `Get-ChildItem -Recurse -Include *.ttf,*.otf`, zero resultado), e a pasta `assets\` só tem modelo
   3D `.glb` e material importado. Hoje a nossa tela usa a fonte padrão do motor. Escolher fonte é
   decisão do dono, mas o dado de apoio é que serifa cabe em painel escuro com 13,45:1 sem perder
   leitura.
7. **Número por linha com sinal e medida secundária é o padrão dos que fazem bem.** O Anno 1800 põe
   barra de proporção ao lado de cada número em 7 linhas da tabela (13/13, 12/12, -1, 97%, -30,
   1.225, 1.175); o Old World põe +84, +58, -260 com cinco losangos de medidor. O nosso cartão de
   diplomacia não tem hoje nenhuma linha com número assinado.
8. **Piso de tamanho de texto: 15 px em 1920x1080.** O Old World usa faixa de 10 px na coluna de
   religiões, 0,9 por cento da altura da tela, e é a única do conjunto que parece apertada; o
   Humankind usa 25 px, 4,3 por cento do painel. Para o nosso cartão, que é lido de longe na tela de
   1600x900, qualquer coisa abaixo de 15 px de faixa é risco medido, não preferência.

## 12. O que não foi medido

- **Nenhuma das imagens é o jogo rodando na nossa máquina.** Todas são captura de terceiro: 9 do
  Game UI Database, 4 da galeria do Steam. O Steam não garante que a captura seja de uma partida
  real nem informa de que versão do jogo ela veio, e nenhum dos 4 arquivos de Steam traz essa
  informação no JSON da API.
- **Resolução diferente da nossa.** As imagens vão de 1920x1080 a 2560x1440; a nossa tela é
  1600x900. Os números de px não são transferíveis diretamente, só as proporções (porcentagem da
  tela e da altura do painel).
- **Tipografia julgada a olho, com zoom de 3x nos recortes.** Não houve identificação de família de
  fonte, nem medição de peso, nem de altura de caixa alta contra altura de linha. O que está no
  documento é "serifa" ou "sem serifa" e a faixa de tinta em px, que é a altura da mancha de uma
  linha e não o tamanho da fonte.
- **A área de painel é uma caixa declarada à mão, não uma segmentação automática.** Para cada
  imagem eu marquei o retângulo do painel olhando a grade de coordenadas; a heurística de UI
  (pixels de baixa saturação e baixa variação local) serve só como número de apoio e subestima
  painel colorido: no painel de cidade do Civilization VI ela marca 1,5 por cento do painel, e no
  diálogo translúcido do Civilization V, 7,2 por cento.
- **A cor de facção é uma heurística, não um cadastro.** Ela é a cor mais saturada acima de 0,5 por
  cento de área (ou 0,3 por cento dentro do painel), e nas telas com cenário ela cai em grama
  (`civ5-dip`, `#7C953E`) ou em pele (`civ6-dip`, `#3F2413`). Está no documento com esse limite
  escrito, e não como "a cor oficial do povo".
- **Não houve teste com jogador.** Nada aqui foi validado com pessoa lendo a tela; os números de
  contraste seguem a fórmula WCAG, que é norma de acessibilidade, não medida de legibilidade
  percebida em jogo.
- **Não foram medidos**: tempo de leitura, custo de arte por retrato, animação de entrada dos
  painéis, som, e o comportamento das telas com texto longo ou com muitos líderes na lista.

## 13. Recortes para olhar

Treze recortes, um por imagem medida, salvos em `build\ref\` como `recorte-<nome>.png`. Cada um é o
painel declarado, sem cenário em volta, exceto quando o painel é a tela toda. As coordenadas são as
mesmas da ficha em `build\ref\medicoes.txt`.

| Recorte | O que mostra | Caixa em px |
|---|---|---|
| `recorte-civ5-dip.png` | caixa de fala de Nobunaga e os cinco botões de ação, lado a lado | (528, 956, 888, 1034) e (1680, 818, 1872, 1014) |
| `recorte-civ5-overview.png` | lista "Your Relationships" com medalhões | (460, 245, 1390, 790) |
| `recorte-civ6-dip.png` | coluna de informação e faixa de ações da tela de líder | (0, 0, 340, 700) |
| `recorte-civ6-cidade.png` | painel de cidade de 302 px | (0, 0, 302, 1440) |
| `recorte-civ6-hud.png` | faixa de tecnologia e civilização | (0, 0, 256, 300) |
| `recorte-oldworld-s1.png` | modal "MARRIAGE OFFER" com os dois retratos | (165, 50, 1755, 730) |
| `recorte-oldworld-s5.png` | coluna de religiões e famílias com números assinados | (1540, 0, 1920, 720) |
| `recorte-endless-s4.png` | negociação com "COLD WAR", termos e contribuição | (0, 90, 760, 1080) |
| `recorte-humankind-dip.png` | abas e corpo da tela de relações | (320, 20, 1420, 600) |
| `recorte-anno-dialogo.png` | diálogo de Karhant com o busto à direita | (575, 835, 1345, 1065) |
| `recorte-anno-relacoes.png` | roda de relações em pergaminho | (0, 0, 1400, 1080) |
| `recorte-anno-ledger.png` | tabela de estatísticas com barras | (30, 0, 1370, 1080) |
| `recorte-beforeweleave-s5.png` | painel "Space Elevator" azul pastel | (1610, 330, 1920, 1083) |

Além dos 13, `build\ref\recorte-nosso-diplomacia.png` é o nosso cartão na mesma escala de recorte,
para comparar lado a lado, e `build\ref\folha-recortes-1.png`, `-2.png` e `-3.png` são as folhas de
conferência que juntam os 13 numa imagem só. As folhas de zoom com grade de coordenadas
(`zoom-civ5-dip.png`, `zoom-civ5-botoes.png`, `zoom-anno-relacoes.png`, `zoom-linhas.png`,
`grade-<nome>.png`) são instrumental de medição: serviram para achar as caixas e conferir a faixa de
tinta, e ficam em `build\ref\` para quem quiser reconferir.
